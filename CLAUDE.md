# clef-lang-spec — Agent Rules, Anti-Drift Contract & Specification Authority

- **Repository Role:** Sole normative Clef Language Specification (`spine/NNNN-*.md` change sets rendered to `spec/00`–`09` + `diagnostics-catalog.md` and `matrix/`), source traceability matrix (`matrix/implementation-trace.{json,md}`), global Rocq 9.1 proof hub (`theories/`, 108 `.v` files, 0 axioms), canonical extractions (`extract/`), and manifest-driven verification runners (`theories/runners.json`).
- **Authoritative Layout:**
  - `spine/NNNN-*.md` (`237` active sets), `spine/FORMAT.md` (schema & §9 `@spec-*` traceability), `spine/diagnostics-registry.json` (`CLEF1001`–`CLEF7999` ledger), `spine/checks/` (11 DuckDB checks)
  - `spec/Catalog.json` (`11` rendered clauses: `00-change-set-specification.md` .. `09-representation.md`, `diagnostics-catalog.md`)
  - `matrix/` (Pattern C rule tables + `implementation-trace.{json,md}`)
  - `archive/spec/` (legacy 67-chapter spec — read-only historical archive)
  - `scripts/` (`check-spine.fsx`, `sync-diagnostics.fsx`, `render-chapter.fsx`, `trace-impl.fsx`, `SpineLib.fsx`)
- **Embedded Skills:** `.agents/skills/clef-spec-spine/SKILL.md` (spine authoring, checks, rendering, traceability) and `.agents/skills/clef-spec-proofs/SKILL.md` (opt-in Rocq proof hub).
- **Repo-Specific Invariants:** Route all hygiene checks, Rocq builds/verifications, extractions, drift gates, and test runners exclusively through `./build.ps1`. Keep `Build/` adaptive (`theories/**/*.v` auto-discovered via `coqdep`; runners declared in `theories/runners.json`). Author spine/trace scripts in idiomatic `.fsx` only (always run with `dotnet fsi --nologo --exec`).
- **Mandatory Verification:**
  - `dotnet fsi --nologo --exec scripts/check-spine.fsx` (`0 of 11` DuckDB issues, `0` registry issues)
  - `dotnet fsi --nologo --exec scripts/render-chapter.fsx` (whenever `spine/*.md` changes)
  - `dotnet fsi --nologo --exec scripts/trace-impl.fsx -- --write-matrix --require-pins` (`0` errors, `0` warnings)
  - `.\build.ps1 ci` and `.\build.ps1 runners run --name extraction-drift-gate`

## Critical Workspace Rules (Self-Contained)

1. **STOP-BEFORE-EDIT on spec or proof conflicts (NEVER silently drift or tamper).** If a request contradicts a normative `SHALL`/`SHALL NOT` rule, a mechanized Rocq theorem, a hygiene gate (`Build/SpecChecks.fs`), or a drift gate (`theories/runners.json`) — even if asked to relax a gate to make it pass — **STOP with ZERO edits**, cite the exact rule/theorem/gate, and request explicit human approval first.
2. **Never weaken proofs or gates.** Zero `Axiom`, `Admitted`, `Parameter`, `Conjecture`, or `admit` in `theories/`. Never invoke `rocq`, `coqc`, `coqdep`, or `rocqchk` directly — route 100% through `./build.ps1`. Authoring new post-hoc Rocq `.v` proofs is opt-in only; `build.ps1 ci` remains a mandatory passive regression gate.
3. **Invariant 8 (Only what exists) & diagnostic immutability.** Never add rules/terms/diagnostics for absent or retired constructs. Always allocate/retire `CLEF` codes via `scripts/sync-diagnostics.fsx` (retired codes are tombstoned forever, never reused).
4. **Hard invariants:** No `.fbnd` format (`DotFbnd`); no `AccessLattice` widening; PHG immutability & soft-delete `Reachable` bitset (`PHG001`–`PHG003`); no native exceptions (`try..with`/`try..finally`, `CCS8300`); no raw pointer math (`Ptr<T>`, `nativeptr`, `voidptr`, `nativeint`) or retired artifacts (`FSharp.Core`, `FSharpSymbol`, `SynExpr`, `Fidelity.PSG`, `FarscapeV2`, `Thuja`, `.serena`, `Firefly`, `Alloy`, `XParsec`).
5. **Keep `AGENTS.md` and `CLAUDE.md` byte-identical** (enforced by `extraction-drift-gate` `fileParity`).
