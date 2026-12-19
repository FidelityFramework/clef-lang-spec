# Clef Language Specification

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

**The normative specification for the Clef programming language.**

`main` is the canonical development branch. The
[clef-lang-site](https://forge.spkez.dev/FidelityFramework/clef-lang-site)
repository imports `spec/` through Hugo Modules and publishes the
[language specification](https://clef-lang.com/spec/draft/).

---

## Repository Layout

The specification is maintained as ordered, DuckDB-checked Markdown change sets in `spine/` and deterministically rendered into two synchronized views:

| Directory | Role |
|---|---|
| **[`spine/`](spine/FORMAT.md)** | Single source of truth: ordered change sets (`0001`–`0239`, `withdrawn/`), persistent diagnostic registry (`diagnostics-registry.json`), 11 DuckDB relational checks (`checks/`), and the formal change-set specification (`FORMAT.md`) |
| **[`spec/`](spec/Catalog.json)** | Rendered human-readable normative specification (concept-first prose with stable `[Clause.Section.Topic/Para]` anchors, YAML front matter, `Catalog.json`, and anchored [`diagnostics-catalog.md`](spec/diagnostics-catalog.md)) |
| **[`matrix/`](matrix/README.md)** | Rendered internal compiler & verification view (grammar, vocabulary tables, conformance matrices linked 1-to-1 to `spec/` anchors, bi-directional diagnostics indexes, and [`diagnostics-table.json`](matrix/diagnostics-table.json)) |
| **`scripts/`** | Clean F# scripts (`.fsx`): shared library (`SpineLib.fsx`), spine checker (`check-spine.fsx`), persistent diagnostic allocator/retirer (`sync-diagnostics.fsx`), dual-view renderer (`render-chapter.fsx`), and compiler rule/change-set traceability checker (`trace-impl.fsx`) |
| **[`theories/`](theories/README.md)** | Mechanized Rocq 9.1 proof suite (zero axioms) and verified extraction runners (`extract/`, `Build/`, `build.ps1`) |
| **`archive/`** | Historical pre-spine specification prose (`archive/spec/`), legacy RFCs (`archive/rfcs/`), and rationale notes (`archive/rationale/`) |

---

## Specification Clauses (`spec/Catalog.json`)

| Clause | Document | Human Spec | Compiler Matrix |
|---:|---|---|---|
| 0 | Change-Set Format, Integrity Formulas, and Rendering | [`spec/00-change-set-specification.md`](spec/00-change-set-specification.md) | [`spine/FORMAT.md`](spine/FORMAT.md) |
| 1 | Program Structure | [`spec/01-program-structure.md`](spec/01-program-structure.md) | [`matrix/01-program-structure.md`](matrix/01-program-structure.md) |
| 2 | Conformance | [`spec/02-conformance.md`](spec/02-conformance.md) | [`matrix/02-conformance.md`](matrix/02-conformance.md) |
| 3 | Operation Placement | [`spec/03-operation-placement.md`](spec/03-operation-placement.md) | [`matrix/03-operation-placement.md`](matrix/03-operation-placement.md) |
| 4 | Erasable Contracts and Proof Obligations | [`spec/04-erasable-contracts.md`](spec/04-erasable-contracts.md) | [`matrix/04-erasable-contracts.md`](matrix/04-erasable-contracts.md) |
| 5 | Lexical Structure | [`spec/05-lexical-structure.md`](spec/05-lexical-structure.md) | [`matrix/05-lexical-structure.md`](matrix/05-lexical-structure.md) |
| 6 | Types | [`spec/06-types.md`](spec/06-types.md) | [`matrix/06-types.md`](matrix/06-types.md) |
| 7 | Expressions | [`spec/07-expressions.md`](spec/07-expressions.md) | [`matrix/07-expressions.md`](matrix/07-expressions.md) |
| 8 | Modules | [`spec/08-modules.md`](spec/08-modules.md) | [`matrix/08-modules.md`](matrix/08-modules.md) |
| 9 | Representation and Regions | [`spec/09-representation.md`](spec/09-representation.md) | [`matrix/09-representation.md`](matrix/09-representation.md) |
| — | Compiler Diagnostics Catalog (`CLEF1001`–`CLEF7999`) | [`spec/diagnostics-catalog.md`](spec/diagnostics-catalog.md) | [`matrix/diagnostics-table.json`](matrix/diagnostics-table.json) |

---

## Core Language Principles

- **Native-first & null-free:** Explicit representation for `string` (UTF-8 views), `option<'T>`, `Result<'T, 'E>`, `array<'T>` (`[ 1; 2; 3 ]`), `View<'T>`, `list<'T>`, `Map`, `Set`, and flat closures — zero `null` and zero exceptions.
- **Range-driven numeric selection:** Source `int` and `float` carry no bit-width suffixes; CCS infers exact physical widths from hypergraph range proofs bounded by the target `.fidproj` platform contract.
- **Deterministic memory lifecycle:** Five compile-time regions (`Stack`, `Arena`, `Peripheral`, `Sram`, `Flash`), compiler-inferred scoped arenas + explicit `Arena.fromArray`/`Arena.reset`, deterministic `use`/`Dispose` and `ResourceDescriptor` handles, and single-owner (`pi = 1`) hosted native dynamic reclamation with zero GC and zero ARC (host GC confined to `--target jsir`).
- **Erasable contracts:** `require`, `ensure`, `invariant`, `decreases`, `prove`, `require let`, and `prove let` discharge statically and erase completely from emitted code.
- **Unified diagnostic registry:** All active compiler diagnostics use `CLEF1001`–`CLEF7999` across seven chapter bands with permanent, non-reusable retirement tombstones in `spine/diagnostics-registry.json`.

---

## Verification & Regeneration Workflow

```powershell
# 1. Sync diagnostic codes & regenerate spec/diagnostics-catalog.md + matrix/diagnostics-table.json
dotnet fsi --exec scripts/sync-diagnostics.fsx -- --write-spine --write-catalog

# 2. Render human spec/ (Pattern B+A + Catalog.json) and internal matrix/ (Pattern C)
dotnet fsi --exec scripts/render-chapter.fsx -- --all

# 3. Verify all 11 DuckDB spine invariants + 6 diagnostic registry invariants
dotnet fsi --exec scripts/check-spine.fsx

# 4. Run full repository CI including both PHG saturation gates
.\build.ps1 ci

# 5. Run extraction drift gate
.\build.ps1 runners run --name extraction-drift-gate
```

---

## PHG saturation gates

The [set 0239](spine/0239-phg-information-saturation.md) checks run after proof verification in `ci`. Both run even when the first reports failures. Use the workspace compiler on `PATH` and the sibling `clef` checkout that produced it. Run each gate separately with

```powershell
.\build.ps1 runners run --name phg-saturation-conformance
.\build.ps1 runners run --name phg-saturation-drift
```

Conformance compiles temporary Clef programs and checks proof counts, diagnostics, cache edits, worker schedules and direct and indirect calls. Test sizes exercise particular regressions and impose no analysis budget. Drift checks the rendered rule anchors and test pins, runner configuration, exported PHG ownership, known source patterns for duplicate walks and cutoffs, and live saturation evidence. Source checks cover specific regressions and cannot establish general absence of cutoffs.

The [test adapter](tests/phg-saturation/Gates.fs) reads a top-level `saturation` object from the successful uncached `--analysis --diag-format json` probe. The `evidenceControls` fixture shows the harness format. The compiler supplies a common revision ID for `revision`, `analysis`, `proofKernel` and `projection`. With tuning unset, `limits` is empty. The successful probe ends with `stop` equal to `closure` and zero `remaining` work.

Each round lists newly available versioned input IDs in `changes` and steps in `inferences`. Each step identifies its `consumer`, stable contextual `inference` and complete set of `inputs`. IDs are stable across rounds for unchanged information. A step needs a changed input and all its inputs must be available. Missing evidence fails the live probe even when the validator's own controls pass.

## License & Contact

This project is licensed under the MIT License — see [LICENSE](LICENSE) for details.

`clef-lang-spec` is developed by [SpeakEZ Technologies](https://speakez.tech) as part of the Fidelity native compilation framework.
