---
key: spine-0204
title: Spine 204: Transform groupoid and static-basis rank-2 tensor symmetry
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-15:** both `Transform<'From -> 'To>` groupoid operations and static-basis rank-2 tensor symmetry/sparsity packing (`k <= 8`, `CCS8550`–`CCS8555`) belong in the core compiler (optional when unused, matching `grade-discipline.md` §§8.5 and 9). The project owner's words: "1". The alternatives considered were keeping only `Transform` in core and leaving both to libraries. The other calls in this set are proposals in their wording.

A direct follow-up to decided set 174 (`0174-geometric-algebra.md`, which entered `basis`, `frame`, `algebra`, torsion `parity`, `QF_BV` blade support, and `Frame.reorient`/`Frame.reflect` from `grade-discipline.md` §§1–8.4). The remaining two sections of `grade-discipline.md` specify two compiler-integrated extensions built directly on `frame` and `QF_BV`:
1. **`Transform<'From -> 'To>` groupoid (§8.5):** General transforms between frames that are not signed permutations (`Body` to `NED`) form a non-commutative groupoid (`Transform.identity`, `Transform.inverse`, `Transform.compose`, `Transform.apply`): intermediate frames must match (`CCS8540`), an endomorphism `Transform<'F -> 'F>` is never collapsed to `1`, and Baker may fuse an adjacent zero-FLOP `Frame.reorient` into `Transform.apply` by permuting/negating rows or columns.
2. **Static-basis rank-2 tensor symmetry & `QF_BV` sparsity packing (§9 / RFC 0013):** For small static-basis rank-2 tensors (`k <= 8`, i.e., `K <= 64` entries — Regime 1 physics/control/covariance matrices; large `N x N` Regime 2 matrices stay strictly in libraries), CCS/Baker tracks element-support mask + symmetry equivalence `(beta, ~)` (`Diagonal`, `Symmetric`, `Antisymmetric`, `UpperTriangular`, `LowerTriangular`) as a Tier-2 PHG coeffect:
   - Packs directly to `|beta / ~|` canonical slots (3×3 `Symmetric` -> 6 slots, 6×6 `Symmetric` -> 21 slots, `Diagonal` -> `k` slots), evaluating each equivalence class once (exact symmetry by construction, zero rounding drift between `(i, j)` and `(j, i)`).
   - Immutable-first: single-cell writes breaking the packed equivalence invariant (`S[i, j] <- v`, `i <> j`) are refused (`CCS8553`).
   - Fail-closed: unestablished symmetry fails (`CCS8550`), unresolvable support fails (`CCS8551`, never silently falling back to dense `k^2`), exceeding `k <= 8` fails (`CCS8554`), and per-slot heterogeneous-basis dimension mismatches fail in a separate `QF_LIA` query (`CCS8555`).

The scope question is architectural: should **both `Transform<'From -> 'To>` groupoid AND static-basis rank-2 tensor symmetry/sparsity packing (`k <= 8`, `CCS8550`–`CCS8555`) belong in the core compiler** (optional when unused, matching `grade-discipline.md` §§8.5 & 9), **only `Transform<'From -> 'To>` in core** (leaving packed `Symmetric`/`Diagonal` tensors to libraries), or **neither in core** (leaving both to libraries; core stops at set 174)?

```
geometric-algebra & frame extensions (grade-discipline.md §§8.5 & 9; optional when unused)
├─ Transform<'From -> 'To> groupoid        identity, inverse, compose (CCS8540), apply, zero-FLOP reorient fusion
└─ static-basis rank-2 tensor symmetry     k <= 8 (K <= 64, CCS8554); QF_BV (beta, ~) coeffect -> |beta / ~| slots
   ├─ immutable-first                      single-cell asymmetric write refused (CCS8553)
   ├─ fail-closed settlement               CCS8550 (unestablished), CCS8551 (unresolvable; no dense fallback)
   ├─ heterogeneous per-slot dimensions    separate QF_LIA query (CCS8555)
   └─ core compiler scope:
      ├─ both Transform groupoid AND static-basis rank-2 tensor packing in core         (decided)
      ├─ Transform groupoid in core only (packed Symmetric/Diagonal in libraries)       (not chosen)
      └─ leave both to libraries (withdraw set 204; core stops at set 174)              (not chosen)
```

Where each entry comes from: `grade-discipline.md` §§8.5 & 9 (lines 378–495); sets 166 and 174.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| How does `Transform<'From -> 'To>` compose and interact with `Frame.reorient`? | Non-commutative groupoid requiring matching intermediate frames (`CCS8540`), never collapsing `Transform<'F -> 'F>` to `1`; Baker may fuse adjacent `Frame.reorient` into `Transform.apply` at zero runtime cost | `term.frame-transform`, `rule.transform.groupoid-composition`, `rule.transform.reorient-fusion` |
| Which tensors participate in compiler element-level `QF_BV` symmetry/sparsity packing? | Strictly static-basis rank-2 tensors with `k <= 8` (`K <= 64` entries; exceeding fails with `CCS8554`); large/runtime `N x N` Regime 2 matrices stay strictly in libraries | `term.tensor-symmetry`, `rule.tensor-symmetry.scope-and-ceiling` |
| How are packed static-basis tensors lowered and checked? | To `|beta / ~|` canonical slots evaluated once each; unestablished symmetry fails (`CCS8550`) and unresolvable support fails closed (`CCS8551`, never silently falling back to dense `k^2`) | `rule.tensor-symmetry.packed-and-fail-closed`, `rule.tensor-symmetry.requirement-established` |
| May a program mutate one cell of a packed `Symmetric`/`Diagonal`/`Antisymmetric` tensor? | No: single-cell writes breaking the packed equivalence invariant (`S[i, j] <- v`, `i <> j`) are refused (`CCS8553`) | `rule.tensor-symmetry.immutable-packed` |
| How are heterogeneous-basis per-slot dimensions checked, and may `match 'T with` branch on `(beta, ~)`? | Per-slot dimensions are checked in a separate `QF_LIA` query (`CCS8555`); `(beta, ~)` is a Tier-2 PHG coeffect never branched on by `match 'T with` (`CCS8503`, set 166) | `rule.tensor-symmetry.per-slot-dimension` |

**In a program.** `frame Body` and `frame NED` are 3-axis coordinate frames; `S` is a `Symmetric<NED, m^2>` 3×3 covariance matrix (6 packed slots).

| Written | Outcome |
|---|---|
| `Transform.compose tNedToEcef tBodyToNed` | `Transform<Body -> ECEF>` (intermediate frame `NED` agrees) |
| `Transform.compose tEcefToBody tBodyToNed` | refused (`CCS8540`: intermediate frame mismatch) |
| `Transform.apply tBodyToNed (Frame.reorient<Body> v)` | Baker may fuse `Frame.reorient` into `tBodyToNed` at zero FLOPs |
| `Matrix.gram A` ($A^\top A$ on 3×3 static-basis matrix) | packs directly to 6 canonical upper-triangle slots (`Symmetric`) |
| `Matrix.doubleContract S W` (`Symmetric : Antisymmetric`) | $\beta_{\text{out}} = \emptyset$: constant `0` with zero runtime instructions |
| `S[0, 1] <- 5.0<m^2>` | refused (`CCS8553`: breaks packed symmetry invariant) |
| Requesting `QF_BV` element packing on a 10×10 basis (`k = 10 > 8`) | refused (`CCS8554`: exceeds `k <= 8` ceiling; use library `SymmetricMatrix`) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Programs declaring no `Transform` or static-basis structured tensors pay zero cost (completely optional) | `grade-discipline.md` §9.9 item 1 |
| When analysis derives a strictly tighter symmetry than declared (e.g. `Diagonal` where `Symmetric` was declared), Baker packs to the derived coeffect and CCS emits Info advisory `CCS8552` (`TighterTensorSupportDerived`, mirroring `CLEF9625` in set 174) | `grade-discipline.md` §9.6 item 3 |
| `(beta, ~)` is carried on `Fidelity.PHG`, absent from emitted MLIR, and refused as a `match 'T with` discriminant (`CCS8503`) | `grade-discipline.md` §9.8 and set 166 |
| Under Option 2, `term.tensor-symmetry`, `CCS8550`–`CCS8555`, and the tensor-symmetry rules are removed under Invariant 8; under Option 3, this set is withdrawn under Invariant 8 | Invariant 8 |

**Three calls I made.**

1. **Include both `Transform<'From -> 'To>` groupoid and static-basis rank-2 tensor symmetry/sparsity packing (`k <= 8`, `CCS8550`–`CCS8555`) in the core compiler, matching `grade-discipline.md` §§8.5 & 9.** This was the question of the set, and it is decided so. Both are 100% opt-in (zero cost when unused), directly reuse set 174's `frame` sort and `QF_BV` solver infrastructure, and keep Regime 2 large matrices cleanly out of the compiler.
2. **Enter `CCS8550`, `CCS8551`, `CCS8553`, `CCS8554`, and `CCS8555` directly from `grade-discipline.md` §§9.1–9.7,** noting Info advisory `CCS8552` in prose (paralleling `CLEF9625` in set 174).
3. **Reuse `CCS8540` (set 174) for `Transform.compose` intermediate-frame mismatch** and `CCS8503` (set 166) for forbidding `match 'T with` coeffect dispatch.

**The alternatives, not chosen.**
- **Option 2 (`Transform` groupoid in core only):** Keep `Transform<'From -> 'To>` (lightweight frame-indexed groupoid + `Frame.reorient` fusion) in core, and leave `Symmetric`/`Diagonal` packed rank-2 tensors to standard libraries.
- **Option 3 (both in libraries):** Withdraw this set under Invariant 8; core stops at set 174 (`basis`, `frame`, `algebra`, `parity`, `QF_BV` blade support, `Frame.reorient`/`Frame.reflect`).

**Left to later sets.**

- BAREWire canonical upper-triangle / diagonal wire-ordering descriptors for packed tensors.

**Found in the chapters, not resolved.**

- **`grade-discipline.md` §9.6 item 3** specifies `CCS8552` (`TighterTensorSupportDerived`) as an Info advisory (like `CLEF9625`), whereas the spine enters refusal diagnostics rather than Info advisories.

:::add{key=term.frame-transform kind=term parent=sec.types.geometric-algebra after=term.blade-support forms="frame transform,Transform"}
# frame transform
A groupoid value `Transform<'From -> 'To>` mapping geometric objects from source [frame][term.sort.frame] `'From` to target frame `'To` where the frames are not related by a signed axis permutation.
:::

:::add{key=term.tensor-symmetry kind=term parent=sec.types.geometric-algebra after=term.frame-transform forms="tensor symmetry,static-basis tensor symmetry"}
# tensor symmetry
A Tier-2 `QF_BV` coeffect `(beta, ~)` over a static-basis rank-2 tensor (`k <= 8`) recording its non-zero element support mask `beta` and structural equivalence relation `~` (`Diagonal`, `Symmetric`, `Antisymmetric`, `UpperTriangular`, or `LowerTriangular`) so the tensor lowers to `|beta / ~|` canonical packed slots.
:::

:::add{key=diag.CCS8550 kind=diagnostic parent=sec.types.geometric-algebra after=diag.CCS8546 code=CLEF3043}
# CCS8550
A declared static-basis tensor symmetry or sparsity requirement is not established by the inferred `(beta, ~)` coeffect (`SymmetryRequirementNotEstablished`).
:::

:::add{key=diag.CCS8551 kind=diagnostic parent=sec.types.geometric-algebra after=diag.CCS8550 code=CLEF3044}
# CCS8551
The element-support mask of a static-basis rank-2 tensor cannot be bounded statically (`UnresolvableTensorSupport`).
:::

:::add{key=diag.CCS8553 kind=diagnostic parent=sec.types.geometric-algebra after=diag.CCS8551 code=CLEF3045}
# CCS8553
A program attempts a single-cell mutation that would violate a packed tensor symmetry invariant (`AsymmetricPackedMutationDisallowed`).
:::

:::add{key=diag.CCS8554 kind=diagnostic parent=sec.types.geometric-algebra after=diag.CCS8553 code=CLEF3046}
# CCS8554
A program requests compiler element-level `QF_BV` tensor packing on a basis whose dimension exceeds `k <= 8` (`K <= 64`) (`StaticBasisCardinalityExceeded`).
:::

:::add{key=diag.CCS8555 kind=diagnostic parent=sec.types.geometric-algebra after=diag.CCS8554 code=CLEF3047}
# CCS8555
A per-slot dimension mismatch occurs in an operation on heterogeneous-basis static tensors (`IncompatibleBasisTensorDimensions`).
:::

:::add{key=rule.transform.groupoid-composition kind=rule parent=sec.types.geometric-algebra keyword="SHALL NOT" binds=term.party.program
       subject=term.frame-transform raises=diag.CCS8540}
A program SHALL NOT compose two [frame transforms][term.frame-transform] `Transform<'B -> 'C>` and `Transform<'A -> 'B>` whose intermediate [frames][term.sort.frame] disagree; composition is non-commutative and an endomorphism `Transform<'F -> 'F>` is never collapsed to `1`.
:::

:::add{key=rule.transform.reorient-fusion kind=rule parent=sec.types.geometric-algebra keyword=MAY binds=term.party.implementation
       subject=term.frame-transform}
The implementation MAY fuse a `Frame.reorient` adjacent to `Transform.apply` on a [frame transform][term.frame-transform] by permuting and negating rows or columns at zero runtime cost.
:::

:::add{key=rule.tensor-symmetry.scope-and-ceiling kind=rule parent=sec.types.geometric-algebra keyword="SHALL NOT" binds=term.party.program
       subject=term.tensor-symmetry raises=diag.CCS8554}
A program SHALL NOT request compiler element-level `QF_BV` [tensor symmetry][term.tensor-symmetry] packing on a static basis with dimension `k > 8` (`K > 64`), and large or runtime-extent `N x N` matrices remain outside compiler element-level packing.
:::

:::add{key=rule.tensor-symmetry.requirement-established kind=rule parent=sec.types.geometric-algebra keyword="SHALL NOT" binds=term.party.program
       subject=term.tensor-symmetry raises=diag.CCS8550}
A program SHALL NOT declare a static-basis [tensor symmetry][term.tensor-symmetry] requirement (`Symmetric`, `Diagonal`, `Antisymmetric`, `UpperTriangular`, or `LowerTriangular`) that is not established by the inferred `(beta, ~)` coeffect at elaboration.
:::

:::add{key=rule.tensor-symmetry.packed-and-fail-closed kind=rule parent=sec.types.geometric-algebra keyword="SHALL NOT" binds=term.party.program
       subject=term.tensor-symmetry raises=diag.CCS8551}
A program SHALL NOT rely on a static-basis rank-2 [tensor symmetry][term.tensor-symmetry] expression whose element-support mask cannot be bounded statically; the compiler lowers every settled tensor to exactly `|beta / ~|` canonical slots and never falls back silently to a dense `k^2` layout.
:::

:::add{key=rule.tensor-symmetry.immutable-packed kind=rule parent=sec.types.geometric-algebra keyword="SHALL NOT" binds=term.party.program
       subject=term.tensor-symmetry raises=diag.CCS8553}
A program SHALL NOT perform a single-cell mutation on a packed [tensor symmetry][term.tensor-symmetry] value that would break its equivalence invariant (such as `S[i, j] <- v` with `i <> j`).
:::

:::add{key=rule.tensor-symmetry.per-slot-dimension kind=rule parent=sec.types.geometric-algebra keyword="SHALL NOT" binds=term.party.program
       subject=term.tensor-symmetry raises=diag.CCS8555}
A program SHALL NOT add or contract heterogeneous-basis static tensors whose per-slot [dimensions][term.dimension] disagree, checked in a `QF_LIA` query independent of `QF_BV` [tensor symmetry][term.tensor-symmetry] settlement.
:::
