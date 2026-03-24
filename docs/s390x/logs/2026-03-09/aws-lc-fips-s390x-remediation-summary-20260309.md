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
5. When the fixed AWS-LC source was consumed through the proxy/Envoy FIPS path with clang PIC codegen, delocate hit additional real s390x relocation and emission gaps:
   - `Unknown section type "GOT"` on `lgrl %r4, free@GOT`
   - `can't process "clgrl" instruction with @GOT`
   - `can't process "larl" instruction with @GOT`
   - `Non-even PC relative offset` on synthesized helper targets reached by `brasl`
   - `Non-even PC relative offset` on `exrl` targets such as `.Ltmp19`
6. After the delocate fixes were consumed successfully downstream, the AWS-LC ACVP module wrapper still hard-failed the build on s390x with:
   - `#error "FIPS build not supported on this architecture"`
   - file: `util/fipstools/acvp/modulewrapper/main.cc`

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
- Added ISA detection in `detectProcessor` for s390 mnemonics (`larl`, `brasl`, `lgrl`, `stg`, `exrl`).
- Added instruction dispatcher case for s390x.
- Added `processS390xInstruction` handling:
  - rewrites known symbol refs to local targets,
  - rewrites `@PLT` out-calls via redirectors,
  - handles `@GOTENT`,
  - handles `@GOT` on `lgrl`, `clgrl`, and `larl` by rewriting to synthetic slots outside module hash range.
- Added synthetic GOT-value slot support in delocation state:
  - `gotValueSymbolsNeeded map[string]string`
  - slot name helper `gotValueSlotName(...)`.
- Added targeted EXRL label tracking:
  - `s390xExrlTargets map[string]struct{}`
  - `.balign 4` is emitted before local labels referenced by `exrl`
- Emission updates for s390x:
  - redirector functions using `jg` tail branch,
  - BSS accessor functions using `larl %r2, ...; br %r14`,
  - synthetic GOT-value slots emitted as `.quad` entries.
- Fixed local-symbol remap in symbolic offsets by expanding `gatherOffsets` to process both `ruleOffset` and `ruleSymbolDelta`.
- Added alignment fixes for synthesized s390x entities:
  - `.balign 8` before each synthetic GOT-value slot to prevent runtime SIGILL/specification exceptions on `lgrl`
  - `.balign 2` before synthesized redirector and BSS accessor helper functions reached by `brasl`
  - `.balign 4` before local labels referenced by `exrl` so GNU as can encode the PC-relative offset

### 3) Regression coverage
Files:
- `util/fipstools/delocate/delocate_test.go`
- `util/fipstools/delocate/testdata/s390x-Basic/in.s`
- `util/fipstools/delocate/testdata/s390x-Basic/out.s`
- `util/fipstools/delocate/testdata/s390x-BSS/in.s`
- `util/fipstools/delocate/testdata/s390x-BSS/out.s`
- `util/fipstools/delocate/testdata/s390x-EXRL/in.s`
- `util/fipstools/delocate/testdata/s390x-EXRL/out.s`
- `util/fipstools/acvp/modulewrapper/main.cc`

Coverage added:
- s390 case for:
  - symbol-delta memory reference,
  - `@PLT` call rewrite,
  - `@GOTENT` slot rewrite,
  - `@GOT` slot rewrite for `lgrl`,
  - `@GOT` compare rewrite for `clgrl`,
  - `@GOT` address rewrite for `larl`,
  - BSS accessor helper emission alignment,
  - EXRL target alignment emission,
  - ACVP modulewrapper `--version` architecture banner for `OPENSSL_S390X`.

## Validation executed

### Local parser/unit validation
- `go test ./util/fipstools/delocate`
- Result: PASS

### Native s390x FIPS validation with clang PIC codegen (`kdz`)
- Build command:
  - `CC=/usr/bin/clang CXX=/usr/bin/clang++ cmake -S . -B build-fips-s390x-got -DFIPS=1 -DBUILD_TESTING=OFF -DCMAKE_BUILD_TYPE=Release -DCMAKE_C_FLAGS="-fPIC -Wno-error=cast-align -Wno-cast-align" -DCMAKE_CXX_FLAGS="-fPIC -Wno-error=cast-align -Wno-cast-align"`
- Build command:
  - `cmake --build build-fips-s390x-got -j4`
- Result: PASS

Primary log:
- `docs/s390x/logs/2026-03-09/aws-lc-fips-got-remediate7-20260309T203944Z.log`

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
- `./build-fips-s390x-got/tool/bssl isfips` -> output `1`, rc `0`
- `./build-fips-s390x-got/tool/bssl sha256sum /etc/hosts` -> PASS

## Current status
- Static FIPS build for AWS-LC now completes on s390x BE.
- Runtime binary no longer crashes on startup.
- `isfips` reports enabled.
- Clang PIC codegen path that emits `@GOT`, `clgrl`, and `exrl` patterns now also completes natively on s390x.
- Downstream proxy/Envoy consumer validation moved past `lgrl`/`clgrl` gaps and isolated `larl ... @GOT` as the next real delocate case.
- Existing x86_64/ppc64le/aarch64 delocate tests still pass.

## Remaining follow-up (recommended)
1. Run full AWS-LC test suite under FIPS-enabled configuration on s390x (long-run).
2. Finish validating the downstream proxy/Envoy integration path with this fork SHA and the local `.aws-lc-local` snapshot.
3. Split delocate work into upstream-friendly PR chunks:
   - parser/grammar generalization,
   - s390 processor and rewrite logic,
   - s390 alignment fixes for helper and `exrl` targets,
   - tests.
