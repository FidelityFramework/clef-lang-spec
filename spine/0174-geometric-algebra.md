---
key: spine-0174
title: Spine 174: geometric algebra, basis, frame, and grade discipline
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** Clef keeps the full optional geometric-algebra and coordinate-frame layer (`basis`, `frame`, `algebra`, torsion `parity`, and `QF_BV` blade support `beta`), failing closed with `CLEF9624` whenever blade support cannot be statically bounded (never silently falling back to dense `2^n`, matching `grade-discipline.md` §3.7). The project owner's words: "1". `gram.typar-defn` in set 27 is updated to add `'basis' typar` and `'frame' typar`. The alternatives considered were falling back to full `2^n` support with a warning and keeping only `basis`/`frame` reorientation in core. The other calls in this set are proposals in their wording.

An optional, strictly additive layer on top of `ch.types`: compilation units that declare no `algebra`, `basis`, or `frame` are unaffected in every respect. `grade-discipline.md` separates geometric algebra's grade structure into **two distinct compile-time disciplines** plus nominal coordinate declarations: (1) **parity** (`parity * parity ≡ 1`, `Z_2`), a compiler-supplied torsion generator in the torsion sub-sort of `Measure` (`Multivector<'A, measure 'P>`, exact equational check `CLEF9620`, erased at runtime, never user-declared via `dimension`/`measure`); (2) **blade support `beta`**, a `2^n`-bit `QF_BV` coeffect on the PHG (outside Hindley-Milner generalization) that packs a multivector to exactly `|beta|` components (failing closed on `CLEF9621`/`CLEF9622`/`CLEF9624`, with tighter-support advisory `CLEF9625`); and (3) contextual **`basis`** and **`frame`** declarations (`term.sort.basis`, `term.sort.frame`, not added to `ident-keyword`) with nominal identity (`CCS8540`), per-blade derived dimensions (`CCS8544`), and zero-FLOP static signed-permutation reorientation (`Frame.reorient` for $\det(P) = +1$, `Frame.reflect` for $\det(P) = -1$, `CCS8542`/`CCS8543`). The three constraint families (`QF_UF`, `QF_BV`, `QF_LIA`) are always discharged as separate queries.

```
geometric algebra & coordinate frames (strictly optional; zero effect on units without algebra/basis/frame)
├─ basis & frame declarations    contextual keywords & sorts (Basis, Frame); nominal identity (CCS8540); no duplicates (CCS8541)
│  ├─ metric in algebra          every basis inside algebra declares (+), (-), or (0) (CCS8545); sort mismatch is CCS8546
│  ├─ per-blade dimension        dim(e_A) = prod_{k in A} d_k; non-homogeneous blade addition refused (CCS8544)
│  └─ zero-FLOP reorientation    Frame.reorient (det = +1; CCS8543 on det = -1 -> Frame.reflect); non-reorientable is CCS8542
├─ torsion parity (measure)      parity * parity = 1 (Z_2); compiler-supplied, exact (CLEF9620), erased at runtime
└─ blade support beta (QF_BV)    2^n-bit PHG coeffect; packs to |beta| slots; mismatch CLEF9621; negative grade CLEF9622
   ├─ unresolvable support fails closed with CLEF9624 (never silently defaults to dense 2^n)   (decided)
   ├─ falls back to full 2^n blade support with an advisory warning                            (not chosen)
   └─ keep basis/frame coordinate reorientation only; defer Clifford algebra / blade support   (not chosen)
```

Where each entry comes from: the decision; `grade-discipline.md` §§1–8; sets 16, 26, 27, 128, 132, and 166.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Are `basis` and `frame` reserved word keywords? | No: contextual keywords at declaration head and generic-parameter sort positions (`Basis`, `Frame`), ordinary identifiers elsewhere | `term.sort.basis`, `term.sort.frame`, `rule.basis-frame.sort-mismatch` |
| What rules govern `basis` and `frame` declarations? | `basis` inside an `algebra` requires a metric (`CCS8545`), no duplicate `basis` in one `frame`/`algebra` (`CCS8541`), sort mismatch is `CCS8546`, distinct frames never unify (`CCS8540`), per-blade dimensions must match (`CCS8544`) | `rule.basis-frame.metric-required`, `rule.basis-frame.no-duplicates`, `rule.basis-frame.nominal-identity`, `rule.algebra.blade-dimension` |
| How do `Frame.reorient` and `Frame.reflect` work? | Static zero-FLOP signed permutation with zero ULP error; non-reorientable/abstract frames are `CCS8542`, and `Frame.reorient` with $\det(P) = -1$ is `CCS8543` (requiring `Frame.reflect`) | `rule.frame.reorient-reorientable`, `rule.frame.reorient-proper` |
| How does `parity` work? | Compiler-supplied torsion measure generator (`parity * parity = 1`), exact equational check (`CLEF9620`), erased at runtime, segregated from user `dimension`/`measure` declarations | `term.parity`, `rule.parity.exact-torsion` |
| How does blade support `beta` work? | Sound `2^n`-bit `QF_BV` PHG coeffect outside HM generalization; packs layout to `\|beta\|` components; requirement mismatch is `CLEF9621`, residual negative grade is `CLEF9622`, unresolvable support fails closed (`CLEF9624`). The unresolvable-support rule is the question of the set | `term.blade-support`, `rule.blade-support.packed-and-sound`, `rule.blade-support.containment`, `rule.blade-support.no-negative-grade`, `rule.blade-support.unresolvable-refused` |
| May the implementation combine `QF_UF`, `QF_BV`, and `QF_LIA` queries? | No: identity (`QF_UF`), blade support (`QF_BV`), and parity/per-blade dimensions (`QF_LIA`) discharge as separate queries | `rule.grade-discipline.separate-queries` |

**In a program.**

```clef
basis North, East, Up : Length (+)
frame ENU = (East, North, Up)
frame NED = (North, East, -Up)

algebra PGA =
    basis e1, e2, e3 : 1 (+)
    basis e0         : 1 / Length (0)
```

| Written | Outcome |
|---|---|
| `Vector<ENU, m/s> + Vector<NED, m/s>` | refused (`CCS8540`): distinct nominal frames do not unify |
| `Frame.reorient<ENU, NED, m/s> v` | accepted (zero FLOPs: swaps components 0/1 and negates component 2; $\det(P) = +1$) |
| `Frame.reorient<LeftHanded, ENU, m> v` ($\det(P) = -1$) | refused (`CCS8543`): requires explicit `Frame.reflect` |
| `frame Bad = (East, East, Up)` | refused (`CCS8541`): duplicate `basis` in declaration |
| `algebra Bad = basis e1 : Length` (omitted metric) | refused (`CCS8545`): metric required inside `algebra` |
| adding an even rotor (`1`) and an odd vector (`parity`) | refused (`CLEF9620`): parity mismatch at point of violation |
| multivector with blade support `{e12, e13}` in `Cl(3,0,0)` | packed to 2 slots (not dense 8 slots, not grade-2's 3 slots) |
| multivector whose blade support cannot be bounded statically | refused under Option 1 (`CLEF9624`): never silently defaults to dense `2^n` |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Programs that declare no `algebra`, `basis`, or `frame` pay zero compile-time or runtime cost and see no new keywords | `grade-discipline.md` §§1, 8.1 |
| Where `parity` and `beta` disagree, the compiler silently narrows `beta` to blades matching `parity` | `grade-discipline.md` §4 |
| Blade support `beta` is a PHG coeffect, never emitted to MLIR, and never branchable in `match 'T with` (`CCS8503`, set 166) | `grade-discipline.md` §§3.3.1, 3.6 and set 166 |
| Distinct `algebra` declarations never unify even if they have the same metric signature | `rule.basis-frame.sort-and-identity` (`grade-discipline.md` §7 item 8) |

**Four calls I made.**

1. **Fail closed on unresolvable blade support (`CLEF9624`) rather than falling back to full dense `2^n` support.** This is the question of the set, matching `grade-discipline.md` §3.7 verbatim: silently widening to `2^n` (e.g. 32 components in CGA) would silently destroy sparse layout and geometric-product sparsity.
2. **Enter `term.sort.basis` and `term.sort.frame` under `term.sort` (set 26 / set 132)** while keeping `basis` and `frame` as contextual keywords (zero additions to `ident-keyword` in set 16).
3. **Enter the exact chapter diagnostic codes** (`CCS8540`–`CCS8546`, `CLEF9620`–`CLEF9622`, `CLEF9624`) directly from `grade-discipline.md`.
4. **Leave RFC 0013 static-basis rank-2 tensor symmetry packing (`Symmetric`/`Diagonal`, `k <= 8`, `CCS8550`–`CCS8555`) and `Transform<'From -> 'To>` groupoid operations to a follow-up set** so this set anchors `basis`/`frame`/`algebra`/parity/blade-support cleanly.

**The alternatives.**
- **Fall back to full `2^n` blade support with an advisory warning** when support cannot be statically bounded (trading strict sparsity guarantee for accepting dynamic/recursive multivector loops without annotations).
- **Keep `basis`, `frame`, and zero-FLOP `Frame.reorient`/`Frame.reflect` in the core language, while omitting Clifford `algebra`, `parity`, and `QF_BV` blade support** from the core spine (leaving geometric algebra to libraries).

**Left to later sets.**

- `Transform<'From -> 'To>` groupoid operations and fusion with `Frame.reorient`.
- Static-basis rank-2 tensor symmetry & `QF_BV` sparsity packing (`k <= 8`, `CCS8550`–`CCS8555`, `grade-discipline.md` §9).
- Advisory `CLEF9625` (declared support wider than derived support) and `basis`/`frame` entries in `signature ... end`.
- Unifying the `CLEF96xx` vs `CCS85xx` diagnostic code prefix across `grade-discipline.md`.

**Found in the chapters, not resolved.**

- **`grade-discipline.md` uses two diagnostic prefixes in the same chapter:** `CLEF9620`–`CLEF9625` in §§2–6 and `CCS8540`–`CCS8555` in §§8–9.
- **`grade-discipline.md` §1 links to `algebra-declarations.md` and `annotation-disciplines.md`,** which do not currently exist as separate files in `clef-lang-spec/spec/`.

:::add{key=sec.types.geometric-algebra kind=section parent=ch.types after=sec.types.definitions}
# Geometric algebra, basis, frame, and grade discipline
Optional `basis`, `frame`, and `algebra` declarations, torsion parity, and `QF_BV` blade-support coeffects.
:::

:::add{key=term.sort.basis kind=term parent=term.sort after=term.sort.dimension forms="basis sort"}
# basis sort
The [sort][term.sort] of a [generic parameter][term.generic-parameter] standing for a declared `basis` generator, introduced by the [contextual keyword][term.lexical-element.token.identifier.contextual-keyword] `basis`.
:::

:::add{key=term.sort.frame kind=term parent=term.sort after=term.sort.basis forms="frame sort"}
# frame sort
The [sort][term.sort] of a [generic parameter][term.generic-parameter] standing for a declared coordinate `frame`, introduced by the [contextual keyword][term.lexical-element.token.identifier.contextual-keyword] `frame`.
:::

:::add{key=term.parity kind=term parent=sec.types.geometric-algebra forms="parity,torsion parity"}
# parity
The compiler-supplied `Z_2` torsion generator (`parity * parity = 1`) in the torsion sub-sort of [measure][term.measure], tracking the exact even/odd grade parity of a multivector and erased at run time.
:::

:::add{key=term.blade-support kind=term parent=sec.types.geometric-algebra after=term.parity forms="blade support"}
# blade support
The compile-time `2^n`-bit `QF_BV` coeffect on the Program Hypergraph giving a sound over-approximation of the basis blades at which a multivector may have a non-zero coefficient.
:::

:::add{key=diag.CLEF9620 kind=diagnostic parent=sec.types.geometric-algebra code=CLEF3039}
# CLEF9620
An exact parity constraint is violated between multivector operands.
:::

:::add{key=diag.CLEF9621 kind=diagnostic parent=sec.types.geometric-algebra after=diag.CLEF9620 code=CLEF3040}
# CLEF9621
A required blade support is not contained in the inferred blade support at elaboration.
:::

:::add{key=diag.CLEF9622 kind=diagnostic parent=sec.types.geometric-algebra after=diag.CLEF9621 code=CLEF3041}
# CLEF9622
A formal negative grade fails to cancel before elaboration completes.
:::

:::add{key=diag.CLEF9624 kind=diagnostic parent=sec.types.geometric-algebra after=diag.CLEF9622 code=CLEF3042}
# CLEF9624
The blade support of a multivector cannot be bounded statically and requires an annotation.
:::

:::add{key=diag.CCS8540 kind=diagnostic parent=sec.types.geometric-algebra after=diag.CLEF9624 code=CLEF3032}
# CCS8540
Two distinct nominal coordinate frames or algebras are required to unify.
:::

:::add{key=diag.CCS8541 kind=diagnostic parent=sec.types.geometric-algebra after=diag.CCS8540 code=CLEF3033}
# CCS8541
A `frame` or `algebra` declaration names the same `basis` generator more than once.
:::

:::add{key=diag.CCS8542 kind=diagnostic parent=sec.types.geometric-algebra after=diag.CCS8541 code=CLEF3034}
# CCS8542
`Frame.reorient` or `Frame.reflect` is applied between frames that are not reorientable or where either frame is abstract.
:::

:::add{key=diag.CCS8543 kind=diagnostic parent=sec.types.geometric-algebra after=diag.CCS8542 code=CLEF3035}
# CCS8543
`Frame.reorient` is applied between frames whose synthesized signed permutation has determinant `-1` (requiring `Frame.reflect`).
:::

:::add{key=diag.CCS8544 kind=diagnostic parent=sec.types.geometric-algebra after=diag.CCS8543 code=CLEF3036}
# CCS8544
A dimensioned multivector addition or assignment has incompatible effective blade dimensions.
:::

:::add{key=diag.CCS8545 kind=diagnostic parent=sec.types.geometric-algebra after=diag.CCS8544 code=CLEF3037}
# CCS8545
A `basis` generator declared inside an `algebra` omits its metric signature `(+)`, `(-)`, or `(0)`.
:::

:::add{key=diag.CCS8546 kind=diagnostic parent=sec.types.geometric-algebra after=diag.CCS8545 code=CLEF3038}
# CCS8546
An argument supplied for a `Basis` or `Frame` parameter or `frame` list entry does not have the required sort.
:::

:::add{key=rule.parity.exact-torsion kind=rule parent=sec.types.geometric-algebra keyword="SHALL NOT" binds=term.party.program
       subject=term.parity raises=diag.CLEF9620}
A program SHALL NOT violate an exact [parity][term.parity] equation between multivectors (where `parity * parity` equals `1`), and parity is erased at run time with other [measures][term.measure].
:::

:::add{key=rule.blade-support.packed-and-sound kind=rule parent=sec.types.geometric-algebra keyword=SHALL binds=term.party.implementation
       subject=term.blade-support}
For every multivector, the implementation SHALL compute a sound [blade support][term.blade-support] coeffect on the Program Hypergraph outside Hindley-Milner generalization and lower the multivector to exactly `|beta|` packed components rather than a dense `2^n` or grade-padded layout.
:::

:::add{key=rule.blade-support.containment kind=rule parent=sec.types.geometric-algebra keyword="SHALL NOT" binds=term.party.program
       subject=term.blade-support raises=diag.CLEF9621}
A program SHALL NOT supply a multivector whose inferred [blade support][term.blade-support] exceeds the blade support required at an elaboration boundary.
:::

:::add{key=rule.blade-support.no-negative-grade kind=rule parent=sec.types.geometric-algebra keyword="SHALL NOT" binds=term.party.program
       subject=term.blade-support raises=diag.CLEF9622}
A program SHALL NOT leave an uncancelled formal negative grade at the elaboration boundary of a [blade support][term.blade-support] constraint.
:::

:::add{key=rule.blade-support.unresolvable-refused kind=rule parent=sec.types.geometric-algebra keyword="SHALL NOT" binds=term.party.program
       subject=term.blade-support raises=diag.CLEF9624}
A program SHALL NOT leave a multivector with an unresolvable [blade support][term.blade-support] at elaboration; the implementation does not fall back to the full `2^n` support.
:::

:::add{key=rule.basis-frame.metric-required kind=rule parent=sec.types.geometric-algebra keyword="SHALL NOT" binds=term.party.program
       subject=term.sort.basis raises=diag.CCS8545}
A program SHALL NOT declare a [basis][term.sort.basis] generator inside an `algebra` without specifying its metric signature `(+)`, `(-)`, or `(0)`.
:::

:::add{key=rule.basis-frame.no-duplicates kind=rule parent=sec.types.geometric-algebra keyword="SHALL NOT" binds=term.party.program
       subject=term.sort.frame raises=diag.CCS8541}
A program SHALL NOT name the same [basis][term.sort.basis] generator more than once in a single [frame][term.sort.frame] or `algebra` declaration.
:::

:::add{key=rule.basis-frame.sort-mismatch kind=rule parent=sec.types.geometric-algebra keyword="SHALL NOT" binds=term.party.program
       subject=term.sort.basis raises=diag.CCS8546}
A program SHALL NOT supply an identifier outside the [basis sort][term.sort.basis] or [frame sort][term.sort.frame] where a `basis` or `frame` identity is required.
:::

:::add{key=rule.basis-frame.nominal-identity kind=rule parent=sec.types.geometric-algebra keyword="SHALL NOT" binds=term.party.program
       subject=term.sort.frame raises=diag.CCS8540}
A program SHALL NOT unify types carrying distinct nominal [frame][term.sort.frame] or `algebra` identities.
:::

:::add{key=rule.algebra.blade-dimension kind=rule parent=sec.types.geometric-algebra keyword="SHALL NOT" binds=term.party.program
       subject=term.blade-support raises=diag.CCS8544}
A program SHALL NOT add or assign dimensioned multivectors whose shared blades in their [blade support][term.blade-support] carry incompatible derived [dimensions][term.dimension].
:::

:::add{key=rule.frame.reorient-reorientable kind=rule parent=sec.types.geometric-algebra keyword="SHALL NOT" binds=term.party.program
       subject=term.sort.frame raises=diag.CCS8542}
A program SHALL NOT apply `Frame.reorient` or `Frame.reflect` between [frames][term.sort.frame] that do not span the same set of [basis][term.sort.basis] generators or where either frame is abstract.
:::

:::add{key=rule.frame.reorient-proper kind=rule parent=sec.types.geometric-algebra keyword="SHALL NOT" binds=term.party.program
       subject=term.sort.frame raises=diag.CCS8543}
A program SHALL NOT apply `Frame.reorient` between [frames][term.sort.frame] whose synthesized signed permutation has determinant `-1` (requiring `Frame.reflect`), and valid reorientations and reflections lower to zero-FLOP component permutations and sign negations.
:::

:::add{key=rule.grade-discipline.separate-queries kind=rule parent=sec.types.geometric-algebra keyword="SHALL NOT" binds=term.party.implementation
       subject=term.blade-support}
The implementation SHALL NOT combine nominal identity (`QF_UF`), [blade support][term.blade-support] (`QF_BV`), and [parity][term.parity] or per-blade [dimension][term.dimension] (`QF_LIA`) constraints into a single solver query.
:::
