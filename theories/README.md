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

## Layered Module Architecture (`93` modules, `670` theorems/lemmas, `0` axioms)

```text
  ClefSpec.Parsing.*                   (83 modules — relational grammar, forest, layout, incremental repair, Clef syntax, arenas, SIMD)
         │
         ▼
  ClefSpec.Arena.ClefArenaPlan         (16-byte indexed AST arena, AVX2 pair/quad stores, 11 Clef precedence tiers, offside stack)
         │
         ▼
  ClefSpec.Phg.*                       (4 modules: PhgInvariants, PhgStorageAndDelta [CSR/FPHGIDX1/ScopeDelta], SaturationInvariants [S4/S5], EditorRevision)
         │
         ├──► ClefSpec.Semantics.AccessLattice   (Option 3 hypergraph-inferred 2-bit QF_BV access lattice, narrowing, transitive ReadOnly)
         │
         ├──► ClefSpec.Boundary.*                (2 modules: FarscapeBoundary [5-primitive C ABI], BareWireCodec [ULEB128/ZigZag/MemView])
         │
         ▼
  ClefSpec.EndToEnd.WorkspaceBridge    (8 cross-layer E2E composition bridges linking all 5 layers)
         │
         ▼
  ClefSpec.SpecAudit                   (Global workspace proof root & consolidated audit hub)
```

### Layer Breakdown

1. **`theories/Parsing/` (`ClefSpec.Parsing.*`, 83 modules)**: Relational grammar saturation, surface grounding, packed source witnesses, layout/offside rules, incremental splice & local edit repair, parallel frontier evaluation, Clef grammar/productions/samples/rejection/tree, literal payloads, binding AST/actions/scopes/arenas, `ChainArena`, `TierArena`, `GroupArena`, `ApplicationArena`, `FSharpChain`, and `SimdLanes`.
2. **`theories/Arena/ClefArenaPlan.v` (`ClefSpec.Arena.ClefArenaPlan`)**: 16-byte (`4 x int32`) indexed AST arena layout, 256-bit SIMD pair/quad emission equivalence, N-ary child pool well-formedness (`emit_nary_preserves_wf`), all 11 Clef binary precedence tiers (`clef_tiers_canonical`), and offside layout stack monotonicity.
3. **`theories/Phg/` (`ClefSpec.Phg.*`, 3 modules)**:
   - `PhgInvariants.v`: 20 formal PHG & compiler laws (`reverse_postorder_scope_exact`, `phg_integrity_exact`, `splice_relocation_exact`, `recovery_progress_and_wf`, `simd_lane_filter_exact`, `bit_parallel_reach_exact`, `postorder_ssa_def_before_use`, `smt_elision_sound`, `fail_closed_refuses_unlowered`, `collection_tags_disjoint`, `value_restriction_sound`, `staged_discharge_and_exact_reuse_sound`, `option_chandle_null_niche_bijection`, `extern_descriptor_abi_correspondence`).
   - `PhgStorageAndDelta.v`: CSR prefix-sum disjointness (`csr_prefix_sum_exact`), `FPHGIDX1` 64-byte header + 8-byte aligned SoA framing (`fphgidx1_layout_aligned_and_disjoint`), and declaration-island scope delta exact reconstruction (`scope_delta_reconstructs_new_stamps`).
   - `SaturationInvariants.v`: S4 64-bit interval arithmetic (`iv_add_sound`, `iv_sub_sound`, `iv_neg_sound`, `iv_join_sound`), S4 carrier width-bounds guard elision (`s4_interval_elides_carrier_range_guard`), and S5 escape-to-placement monotonicity (`escape_placement_sound`).
4. **`theories/Semantics/AccessLattice.v` (`ClefSpec.Semantics.AccessLattice`)**: Normative 2-bit `QF_BV` coeffect lattice (`Neither`, `ReadOnly`, `WriteOnly`, `ReadWrite`), transitive projection inheritance, Option 3 binding/forwarding permission conversions, and operational `Load`/`Store`/`Forward` safety (`CCS8020`–`CCS8022`).
5. **`theories/Boundary/` (`ClefSpec.Boundary.*`, 2 modules)**:
   - `FarscapeBoundary.v`: Closed 5-primitive C ABI & BAREWire boundary calculus (`abi_width_valid_canonical`, `boundary_store_well_formed`, `struct_layout_wf`, `bare_boundary_roundtrip_exact`, `handle_opaque_and_niche_bijective`, `entry_callback_closed`, `borrowed_view_never_used_after_invalidation`, `owned_handle_released_exactly_once`).
   - `BareWireCodec.v`: 7-bit ULEB128 and ZigZag byte-stream round-trips (`uleb128_roundtrip_exact`, `sleb_zigzag_byte_roundtrip`), length-prefixed framing (`bare_frame_roundtrip_exact`), sticky `Cursor.Fault` propagation, and zero-copy `MemView` sub-slice bounds & permission safety (`view_subslice_bounds_and_perm_safe`).
6. **`theories/EndToEnd/WorkspaceBridge.v` (`ClefSpec.EndToEnd.WorkspaceBridge`)**: 7 cross-layer end-to-end theorems composing all 5 layers (`boundary_wire_narrow_and_ops_safe`, `phg_staged_access_discharge_elides_guard`, `phg_farscape_handle_niche_congruent`, `farscape_to_phg_extern_abi_correspondence`, `access_violation_triggers_fail_closed_gate`, `workspace_five_layer_e2e_sound`, `storage_saturation_and_barewire_e2e_sound`).
7. **`theories/SpecAudit.v` (`ClefSpec.SpecAudit`)**: Global workspace proof root importing all top-level pillars and `EndToEnd.WorkspaceBridge`.
8. **`extract/` (3 canonical extraction scripts)**: `access_lattice_extract.v`, `clef_arena_plan_extract.v`, and `farscape_boundary_extract.v` — all executed exclusively through `./build.ps1 proofs extract` / `./build.ps1 runners run`.
