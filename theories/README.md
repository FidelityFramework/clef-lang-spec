# Clef Workspace Global Formal Theories (`theories/`)

This directory is the unified, machine-checked Rocq 9.1 proof suite for the entire Clef workspace (`clef-lang-spec`, `ClefArena`, `Fidelity.PHG`, `Farscape`, and normative Clef language semantics). Placing every layer under one `ClefSpec.*` logical namespace lets compiler internals, boundary contracts, and language semantics compose into end-to-end machine-checked proofs with **zero axioms** and **zero `Admitted`**.

> **Routing Policy**: Do **not** invoke `rocq`, `coqc`, `coqdep`, or `rocqchk` directly in the shell.
> All compilation, incremental checking, kernel verification, axiom audits, and cleanup MUST run through the repository's adaptive NativeAOT `Ranvier.Build` + `Ranvier.Dag` executable (`./build.ps1 ...`). Adding or reorganizing `.v` files under `theories/` is discovered automatically via `coqdep` without rebuilding `Build/`.

## Commands

| Command | Purpose |
|---|---|
| `./build.ps1 spec-check` | Run all 15 spec hygiene, `Catalog.json` parity, and YAML front-matter gates |
| `./build.ps1 proofs check` | Fast incremental `Ranvier.Dag` check (`-vos` content-firewall early cutoff + parallel `-vok`) |
| `./build.ps1 proofs verify` | Full `.vo` build + incremental `rocqchk -norec -o` content-addressed trust gate (zero axioms enforced) |
| `./build.ps1 proofs verify --module <Mod>` | Incrementally verify one module and its transitive closure (e.g. `EndToEnd.WorkspaceBridge`) |
| `./build.ps1 proofs extract --script <path>` | Run a Rocq extraction `.v` script against verified `ClefSpec.*` modules with content-addressed receipt caching |
| `./build.ps1 proofs graph` | Inspect the `coqdep` module dependency DAG and per-module cache state |
| `./build.ps1 proofs axioms` | Audit verified module assumptions (`Closed under the global context`) |
| `./build.ps1 proofs watch` | Live `Ranvier.Dag` watch mode re-checking edited `.v` files incrementally |
| `./build.ps1 proofs clean` | Remove compiled `.vo`/`.vos`/`.vok`/`.glob` outputs and `.artifacts/rocq-cache/` |
| `./build.ps1 runners list` | List manifest-driven external extractors and differential fuzzers from `theories/runners.json` |
| `./build.ps1 runners run [--name <name>]` | Verify declared upstream `ClefSpec.*` modules, run cached extraction if configured, and execute external fuzzer/oracle |
| `./build.ps1 runners watch [--name <name>]` | Watch `theories/**/*.v` and external `watchPaths` (e.g., parser/PHG sources) on the hot `Ranvier.Dag` engine |
| `./build.ps1 ci` | Full gate (`spec-check` + `proofs verify`) |
| `./build.ps1 tui` | Interactive `Ranvier.Build.Tui` console UI (configured with `TuiBridgePolicy.AllExternal` + shared hot `Ranvier.Dag` engine so external CLI/fuzzer calls reuse the warm in-memory engine automatically) |

## Adaptive Extractors & Differential Fuzzers (`theories/runners.json`)

Add or edit external parser/PHG fuzzers and Rocq extraction scripts declaratively in `theories/runners.json` (or point `CLEF_SPEC_RUNNERS` / `--manifest` at another file) without touching or rebuilding `Build/`:

- **`modules`**: upstream `ClefSpec.*` modules demanded via `Ranvier.Dag` before running.
- **`extract`**: optional `.v` extraction script + expected output files, cached by content-addressed SHA-256 receipts under `.artifacts/rocq-cache/extract/`.
- **`command` / `args` / `workingDir`**: external fuzzer or oracle command (receives `CLEF_SPEC_ROOT` and `CLEF_SPEC_PROOFS_DIGEST`).
- **`watchPaths`**: external source folders monitored alongside `theories/**/*.v` in `runners watch`.

## Layered Module Architecture (`89` modules, `631` theorems/lemmas, `0` axioms)

```text
  ClefSpec.Parsing.*                (83 modules — relational grammar, forest, layout, incremental repair, Clef syntax, arenas, SIMD)
         │
         ▼
  ClefSpec.Arena.ClefArenaPlan      (16-byte indexed AST arena, AVX2 pair/quad stores, 11 Clef precedence tiers, offside stack)
         │
         ▼
  ClefSpec.Phg.PhgInvariants        (20 PHG & compiler laws: reverse-postorder scopes, integrity, splice, SMT elision, fail-closed gate, extern ABI)
         │
         ├──► ClefSpec.Semantics.AccessLattice   (Option 3 hypergraph-inferred 2-bit QF_BV access lattice, narrowing, transitive ReadOnly)
         │
         ├──► ClefSpec.Boundary.FarscapeBoundary (Closed 5-primitive C ABI & BAREWire boundary calculus, handle niche, borrow/owned typestate)
         │
         ▼
  ClefSpec.EndToEnd.WorkspaceBridge (6 cross-layer E2E composition theorems linking all 5 layers)
         │
         ▼
  ClefSpec.SpecAudit                (Global workspace proof root & consolidated audit hub)
```

### Layer Breakdown

1. **`theories/Parsing/` (`ClefSpec.Parsing.*`, 83 modules)**: Relational grammar saturation, surface grounding, packed source witnesses, layout/offside rules, incremental splice & local edit repair, parallel frontier evaluation, Clef grammar/productions/samples/rejection/tree, literal payloads, binding AST/actions/scopes/arenas, `ChainArena`, `TierArena`, `GroupArena`, `ApplicationArena`, `FSharpChain`, and `SimdLanes`.
2. **`theories/Arena/ClefArenaPlan.v` (`ClefSpec.Arena.ClefArenaPlan`)**: 16-byte (`4 x int32`) indexed AST arena layout, 256-bit SIMD pair/quad emission equivalence, N-ary child pool well-formedness (`emit_nary_preserves_wf`), all 11 Clef binary precedence tiers (`clef_tiers_canonical`), and offside layout stack monotonicity.
3. **`theories/Phg/PhgInvariants.v` (`ClefSpec.Phg.PhgInvariants`)**: 20 formal PHG and compiler meta-theory laws including `reverse_postorder_scope_exact`, `phg_integrity_exact`, `splice_relocation_exact`, `recovery_progress_and_wf`, `simd_lane_filter_exact`, `bit_parallel_reach_exact`, `postorder_ssa_def_before_use`, `smt_elision_sound`, `fail_closed_refuses_unlowered`, `collection_tags_disjoint`, `value_restriction_sound`, `staged_discharge_and_exact_reuse_sound`, `option_chandle_null_niche_bijection`, and `extern_descriptor_abi_correspondence`.
4. **`theories/Semantics/AccessLattice.v` (`ClefSpec.Semantics.AccessLattice`)**: Normative 2-bit `QF_BV` coeffect lattice (`Neither`, `ReadOnly`, `WriteOnly`, `ReadWrite`), transitive projection inheritance, Option 3 binding/forwarding permission conversions, and operational `Load`/`Store`/`Forward` safety (`CCS8020`–`CCS8022`).
5. **`theories/Boundary/FarscapeBoundary.v` (`ClefSpec.Boundary.FarscapeBoundary`)**: Closed 5-primitive C ABI & BAREWire boundary calculus (canonical widths, dense boundary store well-formedness, struct layout, lossless BARE parameter wire round-trip, non-numeric opaque handle niche bijection, closed callback discipline `CCS8420`, and proved 4-state borrowed-view & owned-handle typestate automata).
6. **`theories/EndToEnd/WorkspaceBridge.v` (`ClefSpec.EndToEnd.WorkspaceBridge`)**: Cross-layer end-to-end theorems proving:
   - `boundary_wire_narrow_and_ops_safe`: BAREWire round-trip + Option 3 narrowing + operational safety & deep `ReadOnly` projection across `FarscapeBoundary.AccessKind` ↔ `AccessLattice.AccessMask`.
   - `phg_staged_access_discharge_elides_guard`: Instantiates PHG Tier-1→Tier-2 staged discharge and `smt_elision_sound` directly on `AccessLattice` obligations.
   - `phg_farscape_handle_niche_congruent`: Exact pointwise agreement between PHG `Option<CHandle>` and Farscape `COpaqueHandle` null-niche bijections.
   - `farscape_to_phg_extern_abi_correspondence`: Lowering non-void `BoundaryParam` lists to PHG `AbiParamPass` preserves C ABI arity and guarantees strictly positive bitwidths (`CCS8207` impossibility).
   - `access_violation_triggers_fail_closed_gate`: Any illegal Option 3 conversion or unsatisfied operation demand causes `PhgInvariants.witness_gate` to return `None`.
   - `workspace_five_layer_e2e_sound`: Single consolidated theorem chaining `SimdLanes` → `ClefArenaPlan.emit_nary` → `PhgInvariants.phg_integrity_exact` & `reverse_postorder_scope_exact` → `AccessLattice` → `FarscapeBoundary`.
7. **`theories/SpecAudit.v` (`ClefSpec.SpecAudit`)**: Global workspace proof root importing all top-level pillars and `EndToEnd.WorkspaceBridge`.
