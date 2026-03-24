# AWS-LC s390x FIPS local GOT `locge` remediation

Date: 2026-03-10

## Summary

The remaining AWS-LC FIPS runtime crash on s390x was not another endianness issue. It was a local `@GOT` delocate bug in the s390x FIPS assembly rewrite path.

The failing pattern was:

```asm
larl  %rX, foo@GOT
lgrl  %rY, bar@GOT
locge %rY, 0(%rX)
br    %rY
```

For local symbols, `delocate.go` rewrote `@GOT` references to synthetic slots that contain a PC-relative delta rather than a full pointer. That is correct for the existing `lgrl` and `clgrl` rewrites, which explicitly add the delta back to the slot address.

However, `larl ... @GOT` was still rewritten to the slot address directly. When the later `locge %rY, 0(%rX)` dereferenced that slot, it loaded the raw delta as though it were a function pointer. The resulting branch target was invalid and crashed in BN / RSA paths such as `BN_nnmod`.

## Root cause

Affected file:

- `/Users/kaitlyndavis/dev/github.com/k8ika0s/aws-lc-s390x/util/fipstools/delocate/delocate.go`

Observed failure shape on `kdz`:

- `crypto_test --gtest_filter=EVPTest.TestVectors` segfaulted
- GDB showed the crash under `BN_nnmod`
- generated `bcm-delocated.S` contained:

```asm
larl  %r2, .Lboringssl_gotent__LBN_add_local_target
...
locge %r1, 0(%r2)
```

with `.Lboringssl_gotent__...` holding a delta, not a full code address.

## Fix

The final fix keeps the existing local delta-slot design intact and only rewrites the consumer that was actually wrong.

Changes made:

- track registers that currently hold the address of a synthetic local s390x `@GOT` delta slot
- detect conditional memory loads that consume those slots
- rewrite `locg* ..., 0(%rX)` into the corresponding register-form conditional load
- materialize the full target address from the delta slot into a temporary register immediately before the conditional select

For the failing case that becomes:

```asm
larl   %r2, .Lboringssl_gotent__LBN_add_local_target
...
lg     %r3, 0(%r2)
lay    %r3, 0(%r2,%r3)
locgre %r1, %r3
```

This preserves all of the important invariants:

- no architecture behavior changes outside s390x
- no change to the existing local delta-slot representation
- no new unhashed pointer section
- no FIPS hash instability from moving `larl` targets outside `.text`
- no security bypass or disabled functionality

## Regression coverage

Updated fixtures:

- `/Users/kaitlyndavis/dev/github.com/k8ika0s/aws-lc-s390x/util/fipstools/delocate/testdata/s390x-Basic/in.s`
- `/Users/kaitlyndavis/dev/github.com/k8ika0s/aws-lc-s390x/util/fipstools/delocate/testdata/s390x-Basic/out.s`

The s390x fixture now includes a local `larl @GOT` plus `locge 0(%rX)` pattern and verifies the `locgre` register rewrite.

Local validation:

- `go test ./util/fipstools/delocate`

## Remote validation on `kdz`

Successful targeted AWS-LC validation:

- log: `/root/work/aws-lc-s390x/docs/s390x/logs/2026-03-10/aws-lc-fips-direct-evptest-20260310T161022Z.log`

Confirmed passing:

- `go test ./util/fipstools/delocate`
- `crypto_test --gtest_list_tests`
- `crypto_test --gtest_filter=EVPTest.TestVectors`

Additional broad validation in progress / observed passing deep into suite:

- log: `/root/work/aws-lc-s390x/docs/s390x/logs/2026-03-10/aws-lc-fips-direct-full-crypto-test-20260310T161022Z.log`

Notable suites already observed passing in the full run:

- `EndianTest`
- `BNTest`
- `EVPTest`
- `FIPSCallback`
- `ServiceIndicatorTest`

## Downstream impact

The fixed AWS-LC snapshot was promoted into:

- `/root/work/proxy-s390x/.aws-lc-local`

and downstream `proxy-s390x` AWS-LC+FIPS+QUIC revalidation was relaunched with:

- log: `/root/work/proxy-s390x/docs/s390x/logs/2026-03-10/proxy-awslc-fips-quic-docker-tests-locgefix-20260310T161743Z.log`

This is the correct boundary for the fix:

- AWS-LC owns the FIPS assembly rewrite and runtime correctness
- `proxy-s390x` consumes a corrected AWS-LC baseline without adding s390x-specific functional shortcuts
