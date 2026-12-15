---
key: spine-0178
title: Spine 178: named axes, Dsp.Signal, and named tensors
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** Clef keeps both `axis` + sampled signal (Phase 1) and named `Tensor` (Phase 2) in the core language (Option 1, matching `ntu-dimensional-architecture.md` §7.4), and qualifies the DSP sampled signal type as **`Dsp.Signal`** (`Dsp.Signal<axis 'A, measure 'Step, measure 'Val>`, with `Dsp.Signal.fft` etc.) so it does not collide with reactive UI `Signal<'T>`. The project owner's words: "Dsp.Signal; both". `gram.typar-defn` in set 27 is updated to add `'axis' typar ( ':' measure )?`. The alternatives considered were keeping only `axis` + `Dsp.Signal` in core and keeping both in libraries. The other calls in this set are proposals in their wording.

An optional, strictly additive layer on top of `ch.types`: compilation units that declare no `axis`, `Dsp.Signal`, or `Tensor` are unaffected in every respect. `ntu-dimensional-architecture.md` §7.4 (RFC 0014) introduces contextual **`axis`** declarations (`axis t : Time`, `axis Batch`, not added to `ident-keyword` in set 16) and a new generic-parameter sort `Axis` (`term.sort.axis`), separating **axis identity** (Tier-1 nominal sort in `QF_UF`), **axis extents and reshape relations** (Tier-2 PHG coeffects in `QF_LIA`), and **access/escape** (`QF_BV`) into independent queries — never indexing a source type by a runtime extent. On top of `axis`, RFC 0014 defines two phases: **Phase 1 (`Dsp.Signal<axis 'A, measure 'Step, measure 'Val>`)**, a `: struct` pairing a positive sample step with contiguous `ReadOnlyView<float<'Val>>` storage where `dim('Step) = dim('A)` (enabling type-safe `Dsp.Signal.fft` from time axis `t : Time` to frequency axis `f : 1/Time`, `Dsp.Signal.diff`, and `Dsp.Signal.integrate`), and **Phase 2 (`Tensor<'E, axis-list>`)**, named tensors with role-tagged axes (`[Batch; Query: SeqLen; Key: SeqLen]`), at most one tail `..'Rest`, explicit broadcasting (`CCS8562`), linear `QF_LIA` flatten/unflatten (`CCS8564`), and logical-only axis order in source (physical layout/strides settled by Baker and `.fidproj`/BAREWire pins, `CCS8565`–`CCS8567`).

```
named axes, DSP signals & tensors (RFC 0014; strictly optional; no runtime extents in types)
├─ axis declaration & sort       contextual keyword 'axis'; nominal sort Axis (QF_UF); optional sampling dimension
├─ Phase 1: Dsp.Signal<'A,'S,'V> struct(step: float<'S>, data: ReadOnlyView<float<'V>>); dim('S) = dim('A)
│  └─ Dsp.Signal.fft / ifft / diff / integrate   time axis t <-> frequency axis f (mismatch -> CCS8560)
├─ Phase 2: Tensor<'E, axes>     named axis-list, role tags, <= 1 tail ..'Rest; element kind int<'U> | float<'U>
│  ├─ duplicate bare axis        CCS8561 (use distinct role tags: Query: SeqLen, Key: SeqLen)
│  ├─ explicit broadcasting      no implicit broadcast (CCS8562); shared extents discharged in QF_LIA (CCS8563)
│  ├─ linear flatten/unflatten   at least one factor constant (symbolic * symbolic -> CCS8564)
│  └─ logical order in source    no source layout annotations; pin conflict CCS8565; copy breach CCS8566; stride mismatch CCS8567
└─ core language vs library scope
   ├─ both axis/Dsp.Signal and named Tensor in the core language (matches ntu-dimensional-architecture.md §7.4)  (decided)
   ├─ axis + Dsp.Signal in core only; leave named Tensor to libraries                                            (not chosen)
   └─ keep both Dsp.Signal and Tensor in libraries (no Axis sort in core language)                               (not chosen)
```

Where each entry comes from: the decision; `ntu-dimensional-architecture.md` §7.4; `units-of-measure.md` ("Sampling Axes and Signals"); sets 16, 24, 26, 27, 128, 132, 145, and 172.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Is `axis` a reserved word keyword? | No: a contextual keyword at declaration head and generic-parameter sort positions (`term.sort.axis`), ordinary identifier elsewhere | `term.sort.axis`, `term.axis`, `rule.axis.sort-and-identity` |
| How does `Dsp.Signal<axis 'A, measure 'Step, measure 'Val>` check units and domains? | `dim('Step)` must equal `dim('A)`, and distinct axes (`t` vs `f`) never unify (`CCS8560`); qualified as `Dsp.Signal` to stay distinct from reactive UI `Signal<'T>` (decided) | `term.signal`, `rule.signal.dimension-match` |
| May one bare axis appear twice in a `Tensor` axis list? | No (`CCS8561`): repeated axes must carry distinct role tags (`Query: SeqLen`, `Key: SeqLen`) that share one extent | `term.named-tensor`, `rule.named-tensor.no-duplicate-bare-axis` |
| Does `Tensor` broadcast implicitly on element-wise operations? | No: logical axis sets must match (`CCS8562`); broadcasting is explicit (`Tensor.broadcast<A>`) | `rule.named-tensor.explicit-broadcast` |
| How are shared axis extents and `Tensor.flatten`/`unflatten` checked? | Shared extents discharge in `QF_LIA` (`CCS8563` if unprovable under static-proof policy); `flatten`/`unflatten` requires at least one constant factor (`CCS8564` on symbolic-by-symbolic) | `rule.named-tensor.shared-extent`, `rule.named-tensor.flatten-linear` |
| May Clef source types carry physical memory layout annotations on `Tensor`? | No: source axis order is strictly logical; physical layout and hardware-axis pins live in `.fidproj` / BAREWire (`CCS8565` pin conflict, `CCS8566` copy where zero-copy required, `CCS8567` cross-section stride disagreement) | `rule.named-tensor.no-source-layout`, `rule.named-tensor.zero-copy-contract`, `rule.named-tensor.stride-agreement` |

**In a program.**

```clef
axis t : Time
axis f : 1 / Time
axis Batch, SeqLen, Hidden

let spectrum (x: Dsp.Signal<t, ms, V>) : Dsp.Signal<f, 1 / ms, Complex<V * ms>> =
    Dsp.Signal.fft x
```

| Written | Outcome |
|---|---|
| passing `Dsp.Signal<f, ...>` where `Dsp.Signal<t, ...>` is expected | refused (`CCS8560`): distinct nominal axes `f` and `t` |
| `Dsp.Signal<t, m, V>` where `axis t : Time` and `m : Length` | refused (`CCS8560`): `dim(m) <> dim(t)` |
| `Tensor<float, [Batch; SeqLen; SeqLen]>` (bare `SeqLen` repeated) | refused (`CCS8561`): must use role tags `[Batch; Query: SeqLen; Key: SeqLen]` |
| adding `Tensor<float, [Batch; Hidden]>` and `Tensor<float, [Hidden]>` without `Tensor.broadcast<Batch>` | refused (`CCS8562`): no implicit broadcasting |
| `Tensor.flatten<A, B, C>` where both `len(A)` and `len(B)` are runtime symbolic extents | refused (`CCS8564`): non-linear product leaves `QF_LIA` |
| logical axis reorder (`Tensor.transpose`) under a zero-copy contract | accepted: zero-copy stride relabeling |
| conflicting hardware-axis pin in `.fidproj` vs platform capability | refused (`CCS8565`) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Programs declaring no `axis`, `Dsp.Signal`, or `Tensor` see zero new keywords and zero solver overhead | contextual `axis` and optionality of §7.4 |
| Source types never contain runtime extents (no dependent array/tensor lengths like `Tensor<float, 3, N>`) | `ntu-dimensional-architecture.md` §7.2.1 & §7.4 |
| `Tensor<'E, axes>` element types use `int<'U>` or `float<'U>`, never width-named types (`i32`, `f32`) | set 24 and `ntu-dimensional-architecture.md` §7.4 item 3 |
| Identity (`QF_UF`), extents (`QF_LIA`), and access/escape (`QF_BV`) discharge as three independent solver queries | `ntu-dimensional-architecture.md` §7.4 |
| `Dsp.Signal` never collides with reactive UI `Signal<'T>` | the decision ("Dsp.Signal; both") |

**Four calls I made.**

1. **Keep both `axis` + `Dsp.Signal` (Phase 1) and named `Tensor` (Phase 2) in the core language, qualifying the DSP type as `Dsp.Signal`.** This was the question of the set, and it is decided so — resolving the DSP vs reactive UI `Signal` name collision directly.
2. **Enter `term.sort.axis` under `term.sort` (set 26 / set 132)** while keeping `axis` as a contextual keyword (no change to `ident-keyword` in set 16) and updating `gram.typar-defn` in set 27.
3. **Enter all eight chapter diagnostic codes (`CCS8560`–`CCS8567`)** directly from `ntu-dimensional-architecture.md` §7.4.
4. **Keep `axis gx = basis North` (projection from RFC 0012 `basis`) in "Left to later sets".**

**The alternatives, not chosen.**
- **Keep `axis` and `Dsp.Signal` in the core language (Phase 1), while leaving named `Tensor<'E, axis-list>` (Phase 2) to libraries.**
- **Keep both `Dsp.Signal` and `Tensor` in libraries** (no `Axis` sort, no contextual `axis` keyword).

**Left to later sets.**

- `axis gx = basis North` projection linking `axis` declarations to geometric-algebra `basis` generators (set 174).
- Concrete `Dsp.Signal` and `Tensor` operation catalogues (`Tensor.contract`, `Tensor.broadcast`, `Tensor.materialize`, `Tensor.mean`).

**Found in the chapters, not resolved.**

- **`ntu-dimensional-architecture.md` §7.4 item 6 ships `Signal` and `Tensor` under preview flags** (`--preview:signal-axes`, `--preview:named-tensors`), while listing `CCS8560`–`CCS8567` in a normative chapter.
- **`ntu-dimensional-architecture.md` §7.4 writes `Clef.Signal` / unqualified `Signal<'A, 'Step, 'Val>`:** by decision here, the DSP type is qualified as `Dsp.Signal` so it stays distinct from reactive UI `Signal<'T>` (`reactive-signals.md`).

:::add{key=sec.types.axes kind=section parent=ch.types after=sec.types.definitions}
# Named axes, Dsp.Signal, and named tensors
Contextual `axis` declarations, the `Axis` sort, sampled `Dsp.Signal`, and logical-order `Tensor` types.
:::

:::add{key=term.sort.axis kind=term parent=term.sort after=term.sort.dimension forms="axis sort"}
# axis sort
The [sort][term.sort] of a [generic parameter][term.generic-parameter] standing for a declared indexing coordinate, introduced by the [contextual keyword][term.lexical-element.token.identifier.contextual-keyword] `axis`.
:::

:::add{key=term.axis kind=term parent=sec.types.axes forms="axis,axes,named axis,named axes"}
# axis
A nominal discrete or sampled indexing coordinate declared with the [contextual keyword][term.lexical-element.token.identifier.contextual-keyword] `axis` and an optional sampling [dimension][term.dimension], belonging to the [axis sort][term.sort.axis].
:::

:::add{key=term.signal kind=term parent=sec.types.axes after=term.axis forms="DSP signal,DSP signals,Dsp.Signal"}
# DSP signal
A `struct` type `Dsp.Signal<axis 'A, measure 'Step, measure 'Val>` pairing a positive sample step `float<'Step>` with contiguous `ReadOnlyView<float<'Val>>` storage along a [named axis][term.axis] `'A`.
:::

:::add{key=term.named-tensor kind=term parent=sec.types.axes after=term.signal forms="named tensor,named tensors"}
# named tensor
A type `Tensor<'E, axis-list>` indexing elements of a [numeric kind][term.numeric-kind] `'E` by a statically fixed or single-tail-polymorphic logical list of [named axes][term.axis] and role-tagged slots.
:::

:::add{key=diag.CCS8560 kind=diagnostic parent=sec.types.axes code=CLEF3002}
# CCS8560
An axis identity mismatches, is absent from an operand, fails its sampling-dimension check, or a non-axis identifier appears in an `Axis` sort position.
:::

:::add{key=diag.CCS8561 kind=diagnostic parent=sec.types.axes after=diag.CCS8560 code=CLEF3003}
# CCS8561
A bare axis appears more than once in a tensor axis list without distinct role tags.
:::

:::add{key=diag.CCS8562 kind=diagnostic parent=sec.types.axes after=diag.CCS8561 code=CLEF3004}
# CCS8562
An element-wise tensor operation receives operands whose logical axis sets do not match (broadcasting must be explicit).
:::

:::add{key=diag.CCS8563 kind=diagnostic parent=sec.types.axes after=diag.CCS8562 code=CLEF3005}
# CCS8563
A required shared-extent relation between matching tensor axes cannot be proved under the static-proof policy.
:::

:::add{key=diag.CCS8564 kind=diagnostic parent=sec.types.axes after=diag.CCS8563 code=CLEF3006}
# CCS8564
A `Tensor.flatten` or `Tensor.unflatten` reshape multiplies two symbolic runtime extents, leaving linear `QF_LIA` reasoning.
:::

:::add{key=diag.CCS8565 kind=diagnostic parent=sec.types.axes after=diag.CCS8564 code=CLEF3007}
# CCS8565
A hardware-axis or innermost-axis layout pin conflicts with another pin or with the target platform's capabilities.
:::

:::add{key=diag.CCS8566 kind=diagnostic parent=sec.types.axes after=diag.CCS8565 code=CLEF3008}
# CCS8566
A tensor operation requires a physical memory copy where a zero-copy contract applies.
:::

:::add{key=diag.CCS8567 kind=diagnostic parent=sec.types.axes after=diag.CCS8566 code=CLEF3009}
# CCS8567
Two sections disagree on the logical axis signature, physical stride permutation, or padding of a BAREWire axis-carrying buffer descriptor.
:::

:::add{key=rule.axis.sort-and-identity kind=rule parent=sec.types.axes keyword="SHALL NOT" binds=term.party.program
       subject=term.axis raises=diag.CCS8560}
A program SHALL NOT unify distinct nominal [axes][term.axis], supply a non-axis identifier in an [axis sort][term.sort.axis] position, or refer to an axis absent from an operand.
:::

:::add{key=rule.signal.dimension-match kind=rule parent=sec.types.axes keyword="SHALL NOT" binds=term.party.program
       subject=term.signal raises=diag.CCS8560}
A program SHALL NOT form a [DSP signal][term.signal] `Dsp.Signal<'A, 'Step, 'Val>` whose step [measure][term.measure] `'Step` does not have the sampling [dimension][term.dimension] of `'A`.
:::

:::add{key=rule.named-tensor.no-duplicate-bare-axis kind=rule parent=sec.types.axes keyword="SHALL NOT" binds=term.party.program
       subject=term.named-tensor raises=diag.CCS8561}
A program SHALL NOT repeat a bare [axis][term.axis] in the axis list of a [named tensor][term.named-tensor] without assigning distinct role tags.
:::

:::add{key=rule.named-tensor.explicit-broadcast kind=rule parent=sec.types.axes keyword="SHALL NOT" binds=term.party.program
       subject=term.named-tensor raises=diag.CCS8562}
A program SHALL NOT apply an element-wise operation to [named tensors][term.named-tensor] whose logical [axis][term.axis] sets differ without an explicit `Tensor.broadcast`.
:::

:::add{key=rule.named-tensor.shared-extent kind=rule parent=sec.types.axes keyword="SHALL NOT" binds=term.party.program
       subject=term.named-tensor raises=diag.CCS8563}
Under the static-proof policy, a program SHALL NOT perform a [named tensor][term.named-tensor] contraction or element-wise operation whose shared-extent relation `len(x, A) = len(y, A)` cannot be established.
:::

:::add{key=rule.named-tensor.flatten-linear kind=rule parent=sec.types.axes keyword="SHALL NOT" binds=term.party.program
       subject=term.named-tensor raises=diag.CCS8564}
A program SHALL NOT apply `Tensor.flatten` or `Tensor.unflatten` to a [named tensor][term.named-tensor] where neither factor extent is a compile-time constant.
:::

:::add{key=rule.named-tensor.no-source-layout kind=rule parent=sec.types.axes keyword="SHALL NOT" binds=term.party.program
       subject=term.named-tensor raises=diag.CCS8565}
A program SHALL NOT attach physical layout annotations to a [named tensor][term.named-tensor] source type or declare conflicting `.fidproj` or [BAREWire][term.barewire] hardware-axis pins.
:::

:::add{key=rule.named-tensor.zero-copy-contract kind=rule parent=sec.types.axes keyword="SHALL NOT" binds=term.party.program
       subject=term.named-tensor raises=diag.CCS8566}
A program SHALL NOT perform an operation on a [named tensor][term.named-tensor] that requires a physical memory copy where a zero-copy contract applies.
:::

:::add{key=rule.named-tensor.stride-agreement kind=rule parent=sec.types.axes keyword="SHALL NOT" binds=term.party.program
       subject=term.named-tensor raises=diag.CCS8567}
A program SHALL NOT cross a [BAREWire][term.barewire] boundary between sections that disagree on a [named tensor][term.named-tensor] buffer's logical axis signature, physical stride permutation, or padding.
:::
