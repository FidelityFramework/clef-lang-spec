---
name: clef-spec-proofs
description: Use when authoring, editing, verifying, extracting, or fuzzing Rocq proofs, compiler invariants, PHG laws, BAREWire codecs, Farscape ABI contracts, or Clef language semantics across ClefWorkspace or RelationalParsing
---

# ClefSpec Global Proof Transposition & Verification

## Overview

`C:\wk\ClefWorkspace\clef-lang-spec` is the **single global proof hub** (`ClefSpec.*`) for the entire Clef workspace (`clef`, `Fidelity.PHG`, `Alex`, `Farscape`, `BAREWire`, `Composer`, `Fidelity.Platform`, and `RelationalParsing`).

**Core rule:** Proofs, extraction scripts, and fuzzer invariants **may be drafted inside any workspace repository**, but they **MUST be transposed into `clef-lang-spec` and wired into `ClefSpec.*` before running, verifying, extracting, or fuzzing**. Never invoke `rocq`, `coqc`, `coqdep`, or `rocqchk` directly in the shell.

## Non-Negotiable Rules

1. **Zero direct Rocq CLI calls.** Every compilation, incremental check, kernel verification, axiom audit, extraction, and fuzzer run MUST route through `C:\wk\ClefWorkspace\clef-lang-spec\build.ps1` (`ClefSpec.Build.exe`, built on `Ranvier.Build`, `Ranvier.Build.Tui`, and `Ranvier.Dag`).
2. **Transpose before running or fuzzing.** When drafting or updating a `.v` theory or extraction script in another repo (`clef`, `Fidelity.PHG`, `RelationalParsing`, `BAREWire`, etc.):
   - Place pure theorem libraries under the matching `ClefSpec.*` layer in `clef-lang-spec/theories/` (never place `Extraction` scripts inside `theories/` — those belong in `clef-lang-spec/extract/`).
   - Rewrite any local logical prefix (e.g. `From RelationalParsing Require`) to `From ClefSpec.<Layer> Require`.
   - Wire cross-layer guarantees into `theories/EndToEnd/WorkspaceBridge.v` and import top-level pillars in `theories/SpecAudit.v`.
3. **Zero axioms, zero `Admitted`, zero `Parameter`.** `build.ps1 proofs verify` enforces `rocqchk -norec -o` fail-closed on every module.
4. **Keep `Build/` adaptive.** Never hardcode `.v` module lists or consumer fuzzer paths in `Build/*.fs`. New theories under `theories/**/*.v` are discovered automatically via `coqdep`; external extractors and fuzzers are registered declaratively in `theories/runners.json`.
5. **Leverage the hot TUI bridge.** When `./build.ps1 tui` is open (`TuiBridgePolicy.AllExternal`), external CLI calls to `build.ps1 proofs ...` and `build.ps1 runners ...` automatically bridge into the running TUI process's warm in-memory `Ranvier.Dag` engine (~10 ms warm hits).

## Layer Placement (`clef-lang-spec/theories/`)

| Layer Directory | Logical Prefix | Owns |
|---|---|---|
| `theories/Parsing/` | `ClefSpec.Parsing.*` | Relational grammar, witnesses, layout, incremental repair, Clef syntax, arenas, `SimdLanes` |
| `theories/Arena/` | `ClefSpec.Arena.*` | Compact 16-byte indexed AST arena plan (`ClefArenaPlan`) |
| `theories/Phg/` | `ClefSpec.Phg.*` | PHG structural/compiler invariants (`PhgInvariants`), CSR/FPHGIDX1/delta (`PhgStorageAndDelta`), S4/S5 saturation (`SaturationInvariants`) |
| `theories/Semantics/` | `ClefSpec.Semantics.*` | Normative language semantics (e.g. `AccessLattice`) |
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

# Manifest-driven extractors & differential fuzzers (theories/runners.json)
.\build.ps1 runners list
.\build.ps1 runners run --name clef-arena-diff-fuzzer
.\build.ps1 runners watch --name clef-arena-diff-fuzzer

# Full spec hygiene + 0-axiom proof CI gate
.\build.ps1 ci
```

## Wiring a New Extractor or Fuzzer

Add an entry to `C:\wk\ClefWorkspace\clef-lang-spec\theories\runners.json` (zero rebuilds of `Build/`):

```json
{
  "name": "my-parser-fuzzer",
  "description": "Verify upstream ClefSpec invariants, extract oracle, and fuzz parser",
  "enabled": true,
  "modules": ["Arena.ClefArenaPlan", "Phg.PhgInvariants"],
  "verifyMode": "verify",
  "extract": {
    "script": "extract/clef_arena_plan_extract.v",
    "workingDir": ".artifacts/extracted",
    "outputs": ["plan_desc.ml", "plan_desc.mli"]
  },
  "command": "dotnet",
  "args": ["run", "-c", "Release", "--project", "path/to/Fuzzer.fsproj", "--", "--fuzz", "200"],
  "workingDir": "C:/wk/ClefWorkspace/my-repo",
  "watchPaths": ["C:/wk/ClefWorkspace/my-repo/src"]
}
```

External commands automatically receive `CLEF_SPEC_ROOT` and `CLEF_SPEC_PROOFS_DIGEST` (and `CLEF_SPEC_EXTRACT_DIGEST` when `extract` is configured).

## Transposition Checklist (Before Claiming Done)

1. Transposed `.v` theory lives under the right `clef-lang-spec/theories/<Layer>/` folder with `From ClefSpec.*` imports.
2. Any `Extraction` `.v` script lives under `clef-lang-spec/extract/` (never inside `theories/`).
3. Cross-layer properties are composed in `theories/EndToEnd/WorkspaceBridge.v` and imported in `theories/SpecAudit.v`.
4. Any new fuzzer or oracle is registered in `theories/runners.json`.
5. Relevant `spec/*.md` chapter links to the new verified `ClefSpec.*` theorem(s).
6. `& C:\wk\ClefWorkspace\clef-lang-spec\build.ps1 ci` exits `0` with `0` axioms, and the relevant `runners run --name <name>` passes.

## Red Flags — Stop Immediately If You Catch Yourself Thinking:

| Rationalization | Reality |
|---|---|
| "Let me quickly run `coqc` or `rocqchk` in this repo just to test my proof." | Forbidden. Transpose into `clef-lang-spec/theories/` and run `build.ps1 proofs check --module <Mod>`. With the hot TUI bridge, it is faster than raw `coqc`. |
| "I'll leave this `.v` file only in `clef/theories/` or `Fidelity.PHG/theories/`." | Isolated proofs cannot compose into `EndToEnd.WorkspaceBridge`. Transpose into `clef-lang-spec/theories/` so downstream layers can depend on it. |
| "I'll put `plan_extract.v` inside `theories/`." | `theories/**/*.v` is auto-discovered for `rocqchk` theorem verification; put `Extraction` scripts in `extract/` and invoke via `proofs extract` or `runners.json`. |
| "I'll edit `Build/Program.fs` to add a new fuzzer subcommand." | Never hardcode per-consumer commands in `Build/`. Add a JSON entry to `theories/runners.json` instead. |
