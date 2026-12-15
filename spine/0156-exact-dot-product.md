---
key: spine-0156
title: Spine 156: exact sum of products rounded once (dot)
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** Clef supplies `dot` in the core expression layer (exact single-rounded sum of products on two equal-length read-only views of reals, with polymorphic measures). The project owner's words: "1". Set 108 is updated to mark exact sum-of-products settled the same day. The alternatives considered were also supplying `sumExact` and keeping exact reductions in a math library. The other calls in this set are proposals in their wording.

The hundred-and-twenty-seventh set of the expression layer. Set 108 entered `fma` (one product plus one addend, rounded once) and left "A sum of more than one product rounded once, which is what a quire is for. It is most useful over arrays, as a dot product". In `rounding.md` §4 ("The Quire's Single-Rounding Discipline"), exact accumulation computes a sum of products with **zero intermediate rounding** and applies the result format's rounding rule **once** at the end, preserving measures ("products of newtons and meters accumulate as joules"). Because Set 108 forbade the compiler from silently fusing ordinary loops or folds into a quire, this set enters `dot` as Clef's explicit operation for guaranteed single-rounded dot products.

```
exact single-rounded real operations
├─ fma a b c            a * b + c rounded once                                            (set 108)
└─ dot a b              sum_{i=0}^{n-1} (a.[i] * b.[i]) on the real numbers, rounded once
   ├─ type              ReadOnlyView<float<'u>> -> ReadOnlyView<float<'v>> -> float<'u 'v>
   ├─ partial           requires a.Length = b.Length (enforced as a required proof)
   ├─ empty views       n = 0 gives 0.0<'u 'v>
   └─ scope in core language
      ├─ supply dot in the core language (single-rounded sum of products, quire-backed)   (decided)
      ├─ or supply both dot and sumExact (single-rounded sum of one view)                 (not chosen)
      └─ or leave exact reductions to libraries (keep only fma in the core)               (not chosen)
```

Where each entry comes from: the decision; `rounding.md` §4 ("The Quire's Single-Rounding Discipline"); `numeric-selection.md` §10.2–§10.3; sets 13, 32, 47, 108, and 145.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Does Clef supply `dot`? | Yes: a pure function on two read-only views of reals, computing their exact sum of products rounded once (decided) | `rule.dot.supplied`, `rule.dot.value` |
| What type has `dot a b`? | `ReadOnlyView<float<'u>> -> ReadOnlyView<float<'v>> -> float<'u 'v>` | `rule.dot.type` |
| What if `a` and `b` have different lengths? | `dot` is partial (`a.Length = b.Length`), enforced as a required proof | `rule.dot.partial`, `rule.dot.required` |
| What does `dot` give on two empty views? | `0.0<'u 'v>` | `rule.dot.value` |

**In a program.**

| Written | Gives |
|---|---|
| `dot (View.asReadOnly [1.0e16; 1.0; -1.0e16]) (View.asReadOnly [1.0; 1.0; 1.0])` | `1.0` (zero catastrophic cancellation; naive fold gives `0.0`) |
| `dot forces displacements` (where `forces : ReadOnlyView<float<N>>`, `displacements : ReadOnlyView<float<m>>`, equal lengths proved) | `float<N m>` (total work in joules, rounded once) |
| `dot a b` where `a.Length = b.Length` is not proved | refused: required proof of equal lengths |
| `dot (View.asReadOnly []) (View.asReadOnly [])` | `0.0` |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `dot` is pure and deterministic across targets: every target computes the exact real sum of products rounded once (quire on posits, exact accumulation on IEEE) | `rule.dot.value`, matching set 108 call 3 for `fma` |
| Ordinary loops or folds summing `a.[i] * b.[i]` are still rounded at every step and never silently turned into `dot` | set 108, `rule.arithmetic.not-fused` |
| `dot a (View.asReadOnly ones)` computes an exact sum of `a`, though `sumExact` avoids allocating/passing a ones view | `rule.dot.value` |
| `dot` works on `float<'u>` and `float<'v>` with any measures (including fractional exponents from set 125) | `rule.dot.type` |

**Five calls I made.**

1. **Supply `dot` as a built-in pure operation with exact single-rounding semantics.** This was the question of the set, and it is decided so. Set 108 established that the compiler never fuses `a * b + c` or a fold silently; without a source-level operation, the quire discipline in `rounding.md` §4 has no portable way for a Clef program to invoke it.
2. **Take `ReadOnlyView<float<'u>>` and `ReadOnlyView<float<'v>>` with polymorphic measures `'u` and `'v` -> `'u 'v`.** Matches `rounding.md` §4 line 57 ("products of newtons and meters accumulate as joules") and set 145 (`ReadOnlyView`).
3. **Require `a.Length = b.Length` as a required proof,** matching all other partial math operations (`sqrt`, `log`, `atan2`, `Bits.ctz`, `Bits.popcount`).
4. **Target-independent exact semantics:** just as `fma` in set 108 works on every target (using hardware FMA when present or exact software evaluation otherwise), `dot` lowers to a hardware/software quire on posit targets or exact accumulation (e.g. Kulisch / Shewchuk) on IEEE targets.
5. **No new term and no new diagnostic:** uses existing `term.numeric-kind.real`, `term.view`, `term.measure`, `term.partial`, and `term.enforcement.static.required`.

**The alternatives, not chosen.**
- **Supply both `dot` and `sumExact : ReadOnlyView<float<'u>> -> float<'u>`** (exact single-rounded sum of one view, total with empty view giving `0.0<'u>`), so programs needing exact summation don't have to pass a ones vector.
- **Keep exact multi-term reductions out of the core language (Invariant 8):** leave only `fma` (set 108) in the core expression layer and supply `dot` / `sumExact` via a standard math library module instead; withdraw this set.

**Left to later sets.**

- Quire capacity bounds (`16n` bits for posit width `n`, 800 bits for b-posit) and overflow/capacity obligations (`rounding.md` §4), with the representation layer.
- Whether `dot` also accepts `array<float<'u>>` directly (via closed-set constraint) or only `ReadOnlyView<float<'u>>` (matching set 145's explicit narrowing).

**Found in the chapters, not resolved.**

- **`rounding.md` §4 specifies the exact single-rounding quire discipline** ("no intermediate rounding ... Finalization SHALL apply the selected output format's complete rounding rule exactly once. Product and result dimensions SHALL be preserved; products of newtons and meters accumulate as joules"), and `numeric-selection.md` §10.2–§10.3 note that recognition alone cannot authorize fusion — yet neither chapter names a source-level function (`dot` or `sumExact`) for requesting it.

:::add{key=rule.dot.supplied kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.numeric-kind.real}
The implementation SHALL supply the function `dot`, on [views][term.view] of numbers of the [real kind][term.numeric-kind.real].
:::

:::add{key=rule.dot.type kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.numeric-kind.real outcome=term.type.static.numeric}
In `dot a b`, `a` is required to have the [static type][term.type.static] `ReadOnlyView<float<'u>>` and `b` the static type `ReadOnlyView<float<'v>>` for any [measures][term.measure] `'u` and `'v`, and the implementation SHALL give the result the static type `float<'u 'v>`.
:::

:::add{key=rule.dot.value kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.numeric-kind.real outcome=term.representation}
Where `a` and `b` have the same length `n`, the implementation SHALL give `dot a b` the [value][term.value] of the sum of `a.[i] * b.[i]` for `0 <= i < n` on the real numbers (or `0.0` where `n = 0`), rounded once, to a value that the [representation][term.representation] chosen for the result holds.
:::

:::add{key=rule.dot.partial kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.partial}
The implementation SHALL treat `dot a b` as a [partial][term.partial] operation that gives a [value][term.value] where `a` and `b` have the same length.
:::

:::add{key=rule.dot.required kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.numeric-kind.real outcome=term.enforcement.static.required}
The implementation SHALL enforce the [obligation][term.obligation] of `dot` as a [required proof][term.enforcement.static.required].
:::
