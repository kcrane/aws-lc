# AWS-LC s390x FIPS remediation summary (2026-03-09)

## Scope
- Repo: `k8ika0s/aws-lc-s390x`
- Branch: `k8ika0s/aws-lc-s390x-fips-remediate`
- Objective: make static FIPS (`-DFIPS=1`) build and run on s390x big-endian.

## Initial blocker sequence
1. `delocate` parser failed on valid s390 memory expressions with symbol deltas:
   - Example: `.L287-.L286(%r5)`
   - Error observed in build log:
     - `parse error near LocalSymbol ... ".L287"`
2. After first parser fix, a second parser edge appeared:
   - Example immediate expression: `56+1-1`
   - Error observed:
     - `parse error near Offset ... "-1"`
3. After parser fixes, delocate transform failed on s390 reloc section handling:
   - `Unknown section type "PLT"`
4. After adding s390 delocate rewrite path, build succeeded but runtime crashed:
   - `SIGILL` at startup in `BORINGSSL_integrity_test`
   - Root cause was unaligned synthetic `@GOTENT` slot data loaded by `lgrl`.

## Remediations implemented

### 1) Grammar and parser support
Files:
- `util/fipstools/delocate/delocate.peg`
- `util/fipstools/delocate/delocate.peg.go` (regenerated)

Changes:
- Added symbolic offset support in `SymbolRef`:
  - `SymbolOffset <- Offset / SymbolDelta`
  - `SymbolDelta <- [+-] (LocalSymbol / SymbolName)`
- Updated `SymbolRef` to consume `SymbolOffset*` after symbol and after section.
- Reordered/specified `Offset` numeric-expression forms to correctly parse chained immediates like `56+1-1`.

### 2) Delocate core updates for s390x
File:
- `util/fipstools/delocate/delocate.go`

Changes:
- Added new processor type: `s390x`.
- Added ISA detection in `detectProcessor` for s390 mnemonics (`larl`, `brasl`, `lgrl`, `stg`).
- Added instruction dispatcher case for s390x.
- Added `processS390xInstruction` handling:
  - rewrites known symbol refs to local targets,
  - rewrites `@PLT` out-calls via redirectors,
  - handles `@GOTENT` by rewriting to synthetic slots outside module hash range.
- Added synthetic GOTENT slot support in delocation state:
  - `gotEntSymbolsNeeded map[string]string`
  - slot name helper `gotEntSlotName(...)`.
- Emission updates for s390x:
  - redirector functions using `jg` tail branch,
  - BSS accessor functions using `larl %r2, ...; br %r14`,
  - synthetic GOTENT slots emitted as `.quad` entries.
- Fixed local-symbol remap in symbolic offsets by expanding `gatherOffsets` to process both `ruleOffset` and `ruleSymbolDelta`.
- Added alignment fix for synthetic GOTENT slots:
  - `.balign 8` before each slot to prevent runtime SIGILL/specification exceptions on `lgrl`.

### 3) Regression coverage
Files:
- `util/fipstools/delocate/delocate_test.go`
- `util/fipstools/delocate/testdata/s390x-Basic/in.s`
- `util/fipstools/delocate/testdata/s390x-Basic/out.s`

Coverage added:
- s390 case for:
  - symbol-delta memory reference,
  - `@PLT` call rewrite,
  - `@GOTENT` slot rewrite.

## Validation executed

### Local parser/unit validation
- `go test ./util/fipstools/delocate`
- Result: PASS

### Native s390x build validation (`kdz`)
- Build command: `cmake -S . -B build-fips-s390x -DFIPS=1 -DBUILD_TESTING=OFF`
- Build command: `cmake --build build-fips-s390x -j4`
- Result: PASS

Primary logs:
- `docs/s390x/logs/2026-03-09/aws-lc-fips-build-remediate4-20260309T165524Z.log`
- `docs/s390x/logs/2026-03-09/aws-lc-fips-runtime-validate-20260309T165537Z.log`

### Runtime sanity validation (`kdz`)
- `./build-fips-s390x/tool/bssl --help` -> PASS
- `./build-fips-s390x/tool/bssl isfips` -> output `1`, rc `0`
- `./build-fips-s390x/tool/bssl sha256sum /etc/hosts` -> PASS

## Current status
- Static FIPS build for AWS-LC now completes on s390x BE.
- Runtime binary no longer crashes on startup.
- `isfips` reports enabled.
- Existing x86_64/ppc64le/aarch64 delocate tests still pass.

## Remaining follow-up (recommended)
1. Run full AWS-LC test suite under FIPS-enabled configuration on s390x (long-run).
2. Validate downstream integration path used by proxy build with this fork SHA.
3. Split delocate work into upstream-friendly PR chunks:
   - parser/grammar generalization,
   - s390 processor and rewrite logic,
   - tests.
