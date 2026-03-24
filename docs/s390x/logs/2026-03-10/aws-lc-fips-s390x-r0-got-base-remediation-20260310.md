## AWS-LC s390x FIPS remediation: `%r0` local GOT base-register crash

Date: 2026-03-10

### Problem

After fixing external `@GOT`/`@GOTENT` handling with helper functions, direct AWS-LC FIPS validation linked successfully but `crypto/crypto_test --gtest_list_tests` still crashed at runtime on `kdz`.

The preserved core and matching binary showed:

- crash in `BORINGSSL_integrity_test`
- frame 0 in `assert_within` from `crypto/fipsmodule/bcm.c:204`
- `symbol` argument resolved to `NULL`

Disassembly of `BORINGSSL_integrity_test` showed the first local GOT rewrite had emitted a sequence equivalent to:

```asm
larl %r0, .Lboringssl_gotent_...
lg   %r1, 0(%r0)   ; rendered as absolute 0 because r0 cannot be a base register
lay  %r0, 0(%r1)
```

On s390x, `%r0` cannot be used as a memory base register. In base/index addressing it is interpreted as "no base", so the generated `lg` became an access from absolute address `0`, which in turn fed a null function pointer into the FIPS integrity assertions.

### Root cause

The local s390x `lgrl ... @GOT` rewrite was reusing the destination register as the base register for the synthetic literal slot. That is invalid when the destination register is `%r0`.

The local `clgrl ... @GOT` rewrite also allowed `%r0` to be selected as the temporary register, which would have the same class of bug for memory operands.

### Fix

Updated `util/fipstools/delocate/delocate.go` so local s390x GOT rewrites:

- never select `%r0` as the scratch register for memory operands
- never use the destination register as the synthetic slot base register
- always compute the slot address in a nonzero base register and the slot delta in a separate nonzero scratch register

This keeps the generated addressing valid for all destination registers, including `%r0`.

### Regression coverage

Added s390x delocate regression cases for:

- `lgrl %r0, bar@GOT`
- `clgrl %r0, bar@GOT`

### Validation

Local validation:

```sh
go test ./util/fipstools/delocate
```

Result: pass.

Remote next step:

- sync the patched delocate source and updated regression data to `kdz`
- rerun direct AWS-LC FIPS validation
- confirm `crypto_test --gtest_list_tests` no longer segfaults

### Remote validation result

Direct AWS-LC FIPS validation on `kdz` succeeded after syncing the `%r0` fix.

Command path:

- `/root/work/aws-lc-s390x/docs/s390x/logs/2026-03-10/run-aws-lc-fips-direct-debug-20260310T153137Z.sh`

Result from `/root/work/aws-lc-s390x/docs/s390x/logs/2026-03-10/aws-lc-fips-direct-debug-20260310T153137Z.log`:

- `crypto/crypto_test` linked successfully
- `crypto_test --gtest_list_tests` completed without a segfault
- final status was `rc=0`

This is the first direct confirmation in this remediation chain that:

- helper-based external `@GOT`/`@GOTENT` handling is compatible with AWS-LC FIPS on s390x
- the `%r0` local GOT rewrite bug is resolved
- AWS-LC FIPS startup and integrity checks now survive into executable runtime
