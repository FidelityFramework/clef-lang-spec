---
name: clef-spec-proofs
description: Use when authoring, editing, verifying, extracting, or fuzzing Rocq proofs, compiler invariants, PHG laws, BAREWire codecs, Farscape ABI contracts, or Clef language semantics across ClefWorkspace or RelationalParsing
---

# ClefSpec Global Proof Transposition & Verification

## Overview

`C:\wk\ClefWorkspace\clef-lang-spec` is the **single global proof hub** (`ClefSpec.*`, `108` `.v` files, `0` axioms) for the entire Clef workspace (`clef`, `Fidelity.PHG`, `Alex`, `Farscape`, `BAREWire`, `Composer`, `Fidelity.Platform`, and `RelationalParsing`).

**Opt-in scope (Rocq offloaded from routine feature work):** Authoring **new** Rocq `.v` proofs is **offloaded from the default RFC/compiler implementation workflow**. The primary mechanized proof layer for the self-hosted Clef compiler is **inline Clef contracts (`require`/`ensure`/`invariant`/`decreases`/`prove`) directly on runtime functions**, verified via `--check-only --analysis --no-cache`, 3-stage fixed point, and Red-to-Green/Red-Team suites (see `clef-proofkernel-dev`). Bring this skill into active `.v` authoring **only when explicitly requested** or when modeling genuinely non-trivial meta-theory or extracted tables *before* implementation; otherwise keep existing `clef-lang-spec` CI (`.\build.ps1 ci` and `extraction-drift-gate`) green as a passive regression check.

**Core rule (when authoring or maintaining `.v` proofs):** Proofs, extraction scripts, and fuzzer invariants **may be drafted inside any workspace repository**, but they **MUST be transposed into `clef-lang-spec` and wired into `ClefSpec.*` before running, verifying, extracting, or fuzzing**. Never invoke `rocq`, `coqc`, `coqdep`, or `rocqchk` directly in the shell.

## Non-Negotiable Rules

1. **Zero direct Rocq CLI calls.** Every compilation, incremental check, kernel verification, axiom audit, extraction, and runner execution MUST route through `C:\wk\ClefWorkspace\clef-lang-spec\build.ps1` (`ClefSpec.Build.exe`, built on `Ranvier.Build`, `Ranvier.Build.Tui`, and `Ranvier.Dag`).
2. **Transpose before running or verifying.** When drafting or updating a `.v` theory or extraction script in another repo (`clef`, `Fidelity.PHG`, `RelationalParsing`, `BAREWire`, etc.):
   - Place pure theorem libraries under the matching `ClefSpec.*` layer in `clef-lang-spec/theories/` (never place `Extraction` scripts inside `theories/` — those belong in `clef-lang-spec/extract/`).
   - Rewrite any local logical prefix (e.g. `From RelationalParsing Require`) to `From ClefSpec.<Layer> Require`.
   - Wire cross-layer guarantees into `theories/EndToEnd/WorkspaceBridge.v` and import top-level pillars in `theories/SpecAudit.v`.
3. **Zero axioms, zero `Admitted`, zero `Parameter`.** `build.ps1 proofs verify` enforces `rocqchk -norec -o` fail-closed on every module.
4. **Keep `Build/` adaptive.** Never hardcode `.v` module lists or consumer runner paths in `Build/*.fs`. New theories under `theories/**/*.v` are discovered automatically via `coqdep`; external extractors and test suites are registered declaratively in `theories/runners.json`.
5. **Leverage the hot TUI bridge.** When `./build.ps1 tui` is open (`TuiBridgePolicy.AllExternal`), external CLI calls to `build.ps1 proofs ...` and `build.ps1 runners ...` automatically bridge into the running TUI process's warm in-memory `Ranvier.Dag` engine (~10 ms warm hits).

## Layer Placement (`clef-lang-spec/theories/`)

| Layer Directory | Logical Prefix | Owns |
|---|---|---|
| `theories/Parsing/` | `ClefSpec.Parsing.*` | Relational grammar, witnesses, layout, incremental repair, Clef syntax, arenas, `SimdLanes` |
| `theories/Arena/` | `ClefSpec.Arena.*` | Compact 16-byte indexed AST arena plan (`ClefArenaPlan`) |
| `theories/Phg/` | `ClefSpec.Phg.*` | PHG structural/compiler invariants (`PhgInvariants`), CSR/FPHGIDX1/delta (`PhgStorageAndDelta`), S4/S5 saturation (`SaturationInvariants`), `ObligationElisionSoundness` |
| `theories/Semantics/` | `ClefSpec.Semantics.*` | Normative language semantics (`AccessLattice`, `ErasableContracts`, `Phase4Substrates`) |
| `theories/Boundary/` | `ClefSpec.Boundary.*` | C ABI & wire codecs (`FarscapeBoundary`, `BareWireCodec`) |
| `theories/EndToEnd/` | `ClefSpec.EndToEnd.*` | Cross-layer composition bridges (`WorkspaceBridge`) |
| `theories/SpecAudit.v` | `ClefSpec.SpecAudit` | Global workspace proof root importing all pillars |
| `extract/` | *(outside `theories/`)* | Rocq `Extraction` `.v` scripts (`access_lattice_extract.v`, `clef_arena_plan_extract.v`, `farscape_boundary_extract.v`) |

## Standard Commands (Always via `build.ps1`)

Run from `C:\wk\ClefWorkspace\clef-lang-spec` (or invoke `& C:\wk\ClefWorkspace\clef-lang-spec\build.ps1 ...` from any workspace repo):

```powershell
# Fast incremental check (-vos early cutoff + parallel -vok)
.\build.ps1 proofs check
.\build.ps1 proofs check --module Phg.PhgInvariants

# Full .vo + rocqchk -norec -o kernel verification (0 axioms enforced)
.\build.ps1 proofs verify
.\build.ps1 proofs verify --module EndToEnd.WorkspaceBridge

# Inspect coqdep DAG or audit verified receipts
.\build.ps1 proofs graph
.\build.ps1 proofs axioms

# Cached Rocq extraction against verified ClefSpec modules
.\build.ps1 proofs extract --script extract/clef_arena_plan_extract.v --workdir .artifacts/extracted

# Manifest-driven extractors, drift gate & pure-Clef test suites (theories/runners.json)
.\build.ps1 runners list
.\build.ps1 runners run --name extraction-drift-gate
.\build.ps1 runners run --name clef-rocq-clef-duel
.\build.ps1 runners run --name composer-selfhost-fixedpoint

# Full spec hygiene + 0-axiom proof CI gate
.\build.ps1 ci
```

## Wiring a New Extractor or Runner

Add an entry to `C:\wk\ClefWorkspace\clef-lang-spec\theories\runners.json` (zero rebuilds of `Build/`):

```json
{
  "name": "my-verified-suite",
  "description": "Verify upstream ClefSpec invariants and run pure-Clef suite",
  "enabled": true,
  "modules": ["Arena.ClefArenaPlan", "Phg.PhgInvariants"],
  "verifyMode": "verify",
  "command": "pwsh",
  "args": ["-NoProfile", "-File", "tests/run_suite.ps1"],
  "workingDir": "C:/wk/ClefWorkspace/my-repo",
  "watchPaths": ["C:/wk/ClefWorkspace/my-repo/src"]
}
```

External commands automatically receive `CLEF_SPEC_ROOT` and `CLEF_SPEC_PROOFS_DIGEST` (and `CLEF_SPEC_EXTRACT_DIGEST` when `extract` is configured).

## Transposition Checklist (Before Claiming Done)

1. Transposed `.v` theory lives under the right `clef-lang-spec/theories/<Layer>/` folder with `From ClefSpec.*` imports.
2. Any `Extraction` `.v` script lives under `clef-lang-spec/extract/` (never inside `theories/`).
3. Cross-layer properties are composed in `theories/EndToEnd/WorkspaceBridge.v` and imported in `theories/SpecAudit.v`.
4. Any new extractor or suite is registered in `theories/runners.json`.
5. Relevant `spine/NNNN-*.md` set (and rendered `spec/*.md` via `scripts/render-chapter.fsx`) reflects any normative change.
6. `& C:\wk\ClefWorkspace\clef-lang-spec\build.ps1 ci` exits `0` with `0` axioms, and `extraction-drift-gate` + affected runners pass.
