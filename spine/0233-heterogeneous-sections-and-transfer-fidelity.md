---
key: spine-0233
title: Spine 233: heterogeneous target sections and cross-target transfer fidelity
track: rfc
status: draft
---

## Summary

A change set in `clef-lang-spec/spine/`, audited from `archive/spec/ntu-dimensional-architecture.md` §3 and `archive/spec/numeric-selection.md` §10.1.

**Decided 2026-12-16:** Option 1 — fail closed via `diag.CCS8012` (`CLEF3064`) whenever a cross-section transfer has directional transfer fidelity `< 1.0` without an explicit boundary contract and justified error bound, alongside per-target compilation sections (CPU, GPU, FPGA, NPU) reconciled via `BAREWire` and directional exact-representability transfer fidelity. The project owner's words: `"1"`. The alternative considered was permitting implicit narrowing on covering transfers with an informational `CCS8014` witness. Set 232 is updated the same day. The other calls in this set are proposals in their wording.

Enters the **heterogeneous multi-stack compilation** and **directional cross-target transfer fidelity** contracts from `archive/spec/ntu-dimensional-architecture.md` §3 and `archive/spec/numeric-selection.md` §10.1:
- **Per-target compilation sections (`term.target-section`):** A single Clef program graph may be partitioned into target sections (CPU, GPU, FPGA, NPU), each resolving its numeric representations, layouts, and target-specific storage spaces (including GPU `Global`, `Shared`, and `Private` memory spaces) against its own declared platform context. Data flowing between sections is reconciled exclusively through [BAREWire][term.barewire] contracts (set 172), where each side verifies dimensional compatibility, coverage, alignment, and access semantics against its own platform context.
- **Directional cross-target transfer fidelity (`term.transfer-fidelity`):** Every cross-section transfer edge that changes numeric representation records a directional fidelity value derived from the source and destination specifications. A fidelity of **`1.0`** requires **both** dynamic-range coverage **and** exact representability of every admitted source value at the destination (for example, one-way `posit32 -> f64` widening is `1.0`, while `f64 -> posit32` or `f64 -> f32` is `< 1.0`). Dynamic-range coverage alone never establishes fidelity `1.0`.

For **lossy cross-section transfers (coverage holds, but fidelity `< 1.0`, e.g., CPU `f64` → GPU `f32`)**, Clef fails closed at compile time (`diag.CCS8012` / `CLEF3064`, set 170) unless the transfer site declares an explicit boundary contract and justified error bound — preventing silent precision loss across CPU/GPU/FPGA/NPU boundaries (matching `archive/spec/numeric-selection.md` §10.1 line 236).

```
heterogeneous target sections & transfer fidelity (ntu-dimensional-architecture.md §3; numeric-selection.md §10.1)
├─ target sections                CPU / GPU / FPGA / NPU subgraphs in one PHG; per-section PlatformContext
│                                 (GPU Global / Shared / Private spaces); reconciled via BAREWire (set 172)
├─ directional transfer fidelity  fidelity 1.0 requires BOTH dynamic-range coverage AND exact representability
│                                 (e.g. posit32 -> f64 is 1.0; f64 -> f32 or f64 -> posit32 is < 1.0)
└─ covering transfer with fidelity < 1.0   fail closed unless explicit boundary contract & justified error bound declared (CCS8012; decided 2026-12-16)
```

Where each entry comes from: `archive/spec/ntu-dimensional-architecture.md` §§3.1–3.3, 4.1–4.3 (lines 120–230); `archive/spec/numeric-selection.md` §10.1 (lines 234–237), §13 items 9 & 15; sets 170, 171, and 172.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| How is a heterogeneous Clef program targeting multiple accelerators compiled? | Partitioned into per-target sections (CPU, GPU, FPGA, NPU), each settling representations, layouts, and storage spaces (such as GPU `Global`/`Shared`/`Private`) against its own platform context and reconciled across sections via `BAREWire` contracts | `term.target-section`, `rule.section.per-target-context` |
| When does a cross-section numeric transfer have fidelity `1.0`? | Only when the destination both covers the admitted range AND represents every admitted source value exactly (directional; dynamic-range coverage alone is insufficient) | `term.transfer-fidelity`, `rule.transfer-fidelity.directional-exact` |
| May a program commit a cross-section transfer whose fidelity is `< 1.0` without an explicit error-bound contract? | No, refused at compile time (`CCS8012` / `CLEF3064`): a lossy transfer requires a declared boundary contract and justified error bound (decided 2026-12-16) | `rule.transfer-fidelity.lossy-requires-contract` |

**In a program.**

| Cross-section transfer | Outcome |
|---|---|
| FPGA `posit32` → CPU `f64` (one-way widen, fidelity `1.0`) | accepted: lossless directional transfer |
| CPU `f64` → GPU `f32` (range covered, fidelity `< 1.0`, no error-bound contract) | refused (`CCS8012`): declare boundary contract & error bound |
| CPU `f64` → GPU `f32` with declared boundary contract and justified error bound `<= 1e-6` | accepted: precision loss explicitly authorized |
| CPU `f64` (`[1e-11, 1e72]`) → GPU `f32` (range not covered) | refused (`CCS8012`, set 171 coverage requirement) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| A `posit32 -> f64` transfer labeled fidelity `1.0` certifies only that the one-way widening loses no bits of the `posit32` value, not that the value is `f64`-accurate | `rule.transfer-fidelity.directional-exact` and `archive/spec/numeric-selection.md` line 234 |
| Single-target programs (one CPU or MCU section) have zero cross-section edges and pay zero transfer-fidelity overhead | `term.target-section` |
| Reuses `diag.CCS8012` (`CLEF3064`, set 170) with zero new diagnostics minted | set 170 |

**Three calls I made.**

1. **Require an explicit boundary contract and justified error bound for any cross-section transfer with fidelity `< 1.0`, matching `archive/spec/numeric-selection.md` §10.1 line 236 verbatim** (*"A lossy transfer SHALL carry a justified error bound and satisfy the declared boundary contract"*). Confirmed 2026-12-16.
2. **Parent `term.target-section`, `term.transfer-fidelity`, and all three rules under `sec.representation.boundaries` (set 172)** alongside `term.barewire`.
3. **Reuse existing `diag.CCS8012` (`CLEF3064`, set 170)** for unsatisfied cross-section transfer fidelity/contract obligations rather than inventing a duplicate boundary-coverage diagnostic.

**The alternative, not chosen.** Allow covering cross-section transfers with fidelity `< 1.0` implicitly without requiring a declared error-bound contract, recording only an informational `CCS8014` witness (`CLEF3066`, set 171) showing the precision delta at design time.

**Left to later sets.**

- None for heterogeneous section partitioning and transfer fidelity.

**Found in the chapters, not resolved.**

- **`archive/spec/numeric-selection.md` §10.1 (line 236)** requires a justified error bound and boundary contract on lossy transfers without naming a dedicated diagnostic code separate from `CCS8012`.

:::add{key=term.target-section kind=term parent=sec.representation.boundaries after=term.barewire forms="target section,target sections,compilation section"}
# target section
A subgraph of a heterogeneous program graph assigned to one [compilation target][term.setting.compilation.target] (such as CPU, GPU, FPGA, or NPU) whose representations, layouts, and target memory spaces are settled against that target's declared platform context.
:::

:::add{key=term.transfer-fidelity kind=term parent=sec.representation.boundaries after=term.target-section forms="transfer fidelity,cast fidelity"}
# transfer fidelity
A directional compile-time property of a cross-section numeric transfer edge measuring whether every admitted source value is exactly representable at the destination (`1.0` iff both dynamic-range coverage and exact representability hold across the admitted range; `< 1.0` when covering but lossy).
:::

:::add{key=rule.section.per-target-context kind=rule parent=sec.representation.boundaries keyword=SHALL binds=term.party.implementation
       subject=term.target-section}
Where a program graph spans multiple [target sections][term.target-section], the implementation SHALL settle each section's numeric [representations][term.representation], layouts, and target-specific storage spaces (including GPU `Global`, `Shared`, and `Private` memory spaces) against that section's declared platform context and reconcile every cross-section data edge through a [BAREWire][term.barewire] contract.
:::

:::add{key=rule.transfer-fidelity.directional-exact kind=rule parent=sec.representation.boundaries keyword=SHALL binds=term.party.implementation
       subject=term.transfer-fidelity}
On every cross-section transfer edge that changes numeric [representation][term.representation], the implementation SHALL compute a directional [transfer fidelity][term.transfer-fidelity] from the source and destination specifications, assigning fidelity `1.0` only where both [range enclosure][term.range-enclosure] coverage and exact representability hold for every admitted source value (never from dynamic-range coverage alone).
:::

:::add{key=rule.transfer-fidelity.lossy-requires-contract kind=rule parent=sec.representation.boundaries keyword="SHALL NOT" binds=term.party.program
       subject=term.transfer-fidelity raises=diag.CCS8012}
A program SHALL NOT commit a cross-section transfer whose directional [transfer fidelity][term.transfer-fidelity] is strictly less than `1.0` without an explicit boundary contract and a justified error bound at the transfer site.
:::
