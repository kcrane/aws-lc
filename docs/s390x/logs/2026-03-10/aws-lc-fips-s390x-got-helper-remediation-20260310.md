# AWS-LC s390x FIPS GOT Helper Remediation

Date: 2026-03-10

## Problem

After the earlier s390x FIPS integrity remediation, the direct AWS-LC FIPS build moved past the hash mismatch and failed later while linking `crypto/crypto_test`:

```text
/usr/bin/ld: crypto/libcrypto.a(bcm.o): `free@@GLIBC_2.2' non-PLT reloc for symbol defined in shared library and accessed from executable
```

The failing pattern came from the current s390x delocate rewrite strategy:

- synthetic `@GOT` / `@GOTENT` slots were emitted as `.quad target-slot`
- this works for local/internal symbols
- it is not valid for external shared-library symbols like `free` or `stderr`

At the same time, the current `larl ... @GOT` rewrite had a semantic bug:

- original `larl reg, sym@GOT` yields the address of the GOT entry
- the existing rewrite dereferenced the synthetic slot, turning it into the final target address

## Evidence

### Direct AWS-LC failure

Direct validation log before this remediation:

- `/root/work/aws-lc-s390x/docs/s390x/logs/2026-03-10/aws-lc-fips-direct-deltafix-20260310T145122Z.log`

Observed failure:

- `free@@GLIBC_2.2` non-PLT relocation from `crypto/libcrypto.a(bcm.o)`

### Generated delocated assembly

Real generated slot examples showed both local and external targets:

- `.Lboringssl_gotent_free: .quad free-.Lboringssl_gotent_free`
- `.Lboringssl_gotent_stderr: .quad stderr-.Lboringssl_gotent_stderr`
- local entries like `.Lboringssl_gotent__LBN_add_local_target`

This confirmed the rewrite needed to split local/internal references from external shared-library references.

### s390x relocation probes on `kdz`

Assembler/link probes established the usable boundary:

- `.quad free@GOT` is rejected by the assembler on s390x:
  - `Only PC-relative GOT accesses are supported for now`
- direct instruction relocations are valid:
  - `larl %r2, free@GOT`
  - `lgrl %r2, free@GOT`
  - both assemble as `R_390_GOTENT`
- a helper function outside the hashed region that performs:
  - `lgrl %r2, free@GOT`
  - or `larl %r2, stderr@GOT`
  links cleanly in executable-style tests against dynamic libc

That is the correct mechanism for external symbols:

- keep the hashed body free of link-time-changing external GOT relocations
- move the real `R_390_GOTENT` instruction into helper code emitted after `BORINGSSL_bcm_text_end`

## Remediation

Files changed:

- `/Users/kaitlyndavis/dev/github.com/k8ika0s/aws-lc-s390x/util/fipstools/delocate/delocate.go`
- `/Users/kaitlyndavis/dev/github.com/k8ika0s/aws-lc-s390x/util/fipstools/delocate/testdata/s390x-Basic/in.s`
- `/Users/kaitlyndavis/dev/github.com/k8ika0s/aws-lc-s390x/util/fipstools/delocate/testdata/s390x-Basic/out.s`

Implemented changes:

1. Split s390x `@GOT` / `@GOTENT` handling into two paths.

- Local/internal/synthesized symbols:
  - still use synthetic literal slots in `.text`
  - slots remain delta-encoded as `.quad target-slot`
- External shared-library symbols:
  - now use synthesized helper functions emitted after `BORINGSSL_bcm_text_end`
  - helpers perform the real `larl` / `lgrl` with `@GOT` or `@GOTENT`

2. Corrected `larl ... @GOT` semantics.

- Local `larl reg, sym@GOT` now becomes:
  - `larl reg, slot`
- It no longer dereferences the slot.

3. Preserved executable-link compatibility for external symbols.

- External `lgrl` / `clgrl` / `larl` rewrites now call helpers via `brasl %r1, helper`
- The rewritten sequences save and restore `%r1` / `%r2` as needed so the transformation preserves register semantics

4. Added regression coverage for both paths.

- External helper-based cases:
  - `OPENSSL_cleanse@GOTENT`
  - `free@GOT`
- Local slot-based cases:
  - `bar@GOT`

## Local validation

Passed:

```text
cd /Users/kaitlyndavis/dev/github.com/k8ika0s/aws-lc-s390x
go test ./util/fipstools/delocate
```

## Active remote validation

Current direct AWS-LC FIPS rerun:

- tmux session: `cilium-0`
- window: `awslc-151630`
- log: `/root/work/aws-lc-s390x/docs/s390x/logs/2026-03-10/aws-lc-fips-direct-gothelpers-20260310T151630Z.log`

Goal of this rerun:

- verify the previous `free@@GLIBC_2.2` non-PLT relocation failure is gone
- verify `crypto_test` links
- verify process startup survives far enough to list gtest cases, which exercises FIPS initialization
