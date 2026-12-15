---
key: spine-0149
title: Spine 149: Incremental<'T> (and no Cold<'T>)
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** Clef keeps `Incremental<'T>` as a compiler-known language type and drops `Cold<'T>` (under Invariant 8, `Cold<'T>` gets no entry, rule, or diagnostic; a program uses `unit -> 'T`). The project owner's words: "Yeah I dont get how that is different from a unit -> 'T. It doesnt earn its place if that's all it is. Keep incremental". The set was drafted with both `Cold<'T>` and `Incremental<'T>` and rewritten the same day to remove `Cold<'T>`. Set 96 is updated to match. The other calls in this set are proposals in their wording.

The hundred-and-twentieth set of the expression layer. Set 96 entered `Lazy<'T>` and left "`Cold<'T>` and `Incremental<'T>`, which `expressions.md` names beside `Lazy<'T>`". Across `expressions.md` (line 2490) and `incremental-computation.md`, Clef contrasts deferred-computation contracts along separate axes: `Lazy<'T>` (memoized first force), `seq<'T>` (fresh pull iteration), and `Incremental<'T>` (dependency-tracked, demand-driven, cutoff-gated recomputation). In the chapters, `Incremental<'T>` has a full normative specification while `Cold<'T>` had no chapter, no constructor syntax, and no API distinct from `unit -> 'T`. By decision, `Incremental<'T>` is entered as a compiler-known language type and `Cold<'T>` is not in Clef.

```
deferred computation contracts
├─ Lazy<'T>          evaluates on first force; caches indefinitely; not comparable         (sets 96, 97)
├─ seq<'T>           evaluates body fresh per iteration; not comparable                    (sets 90, 93)
├─ Incremental<'T>   dependency-tracked, demand-driven cache; requires 'T : equality (or cutoff);
│                    stabilizes demanded stale nodes in dependency-height order; not comparable (decided)
└─ Cold<'T>          not in Clef (decided: use unit -> 'T; no entry under Invariant 8)
```

Where each entry comes from: the decision; `expressions.md` lines 2489–2493; `incremental-computation.md` §§1, 2.1, 4–6, 15; sets 96, 97, and 113.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Is `Incremental<T>` a compiler-known language type? | Yes: a dependency-tracked, demand-driven cached computation whose element type `T` supports equality (decided) | `term.incremental-value`, `rule.incremental.supplied`, `rule.incremental.equality-required` |
| Is `Cold<T>` in Clef? | No: deferred non-cached activation is just `unit -> 'T` (decided; no entry under Invariant 8) | none |
| When does an `Incremental<T>` recompute? | Only when it is both stale (a dependency changed) and demanded (observed downstream), in ascending dependency-height order | `rule.incremental.demand-and-order` |
| What does cutoff do? | If a recomputed value equals the cached value under the cutoff predicate, output-change propagation from that node stops (without erasing independent invalidations on shared dependents) | `rule.incremental.cutoff` |
| May two `Incremental<T>` values be compared with `=` or `compare`? | No, refused (matching `Lazy<T>` in set 97 and `seq<T>` in set 93) | `rule.comparison.incremental-refused` |

**In a program.**

| Written | Gives |
|---|---|
| `Incremental<int>` | accepted: `int` has equality (default structural cutoff) |
| `Incremental<int -> int>` | refused: a function type has no equality (set 48) |
| `inc1 = inc2` (two `Incremental<int>` values) | refused: comparing reactive handles is refused (`'T : equality` governs internal cutoff, not handle equality) |
| `fun () -> buildSubgraph ()` | deferred non-cached activation (`unit -> Incremental<int>`), with no separate `Cold<'T>` type |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| An unobserved `Incremental<T>` node does zero stabilization work even when its inputs change | `rule.incremental.demand-and-order` |
| In `A = X % 2`, `B = Y`, `C = A + B`, changing `X` from `0` to `2` and `Y` from `0` to `1` hits cutoff at `A` without skipping `C`'s update from `B` | `rule.incremental.cutoff` (`incremental-computation.md` §6.1) |
| Records or tuples holding an `Incremental<T>` have no structural equality | sets 48, 54, and `rule.comparison.incremental-refused` |

**Five calls I made.**

1. **Keep `Incremental<'T>` as a compiler-known language type and drop `Cold<'T>` under Invariant 8.** This was the question of the set, and it is decided so. `Incremental<'T>` has a full normative chapter justifying its intrinsic status (static applicative graph extraction, automatic structural cutoff, hardware-targeted lowering), whereas `Cold<'T>` had no chapter, no construction syntax, and no semantics beyond `unit -> 'T`.
2. **`Incremental<'T>` requires `'T : equality` by default** (`incremental-computation.md` §2.1 and §15 item 2), with custom cutoff hooks left to a later set.
3. **Two `Incremental<'T>` values cannot be compared with `=` or `compare`,** matching set 93 (`seq<'T>`) and set 97 (`Lazy<'T>`): comparing reactive handles would either force hidden work or expose handle identity.
4. **No construction syntax (`incremental { ... }`) or hardware target measure (`Incremental<'T, 'Target>`) is entered yet.** Those depend on computation expressions and the representation/lowering layer.
5. **No new diagnostic is added:** comparing `Incremental<'T>` and forming `Incremental<T>` on a non-equality `T` both reuse `diag.comparison.not-comparable` (set 48).

**The alternatives, not chosen.**
- **Keep both `Cold<'T>` and `Incremental<'T>` as compiler-known language types.**
- **Keep both in libraries, not in the core language.**

**Changed in an earlier set.**

- Set 96: `Cold<'T>` and `Incremental<'T>` marked settled by set 149.

**Left to later sets.**

- `incremental { ... }` computation expression, `Reactive Signals` surface (`Signal`/`Memo`/`Effect`/`Batch`), and custom cutoff predicates (`[<IncrementalCutoff>]`).
- Hardware-targeted `Incremental<'T, measure 'Target>` and arena/region lifetimes, with representation and lowering.
- `Observable<'T>`. *Settled 2026-12-14 by set 179 (compiler-known core language type).*

**Found in the chapters, not resolved.**

- **`Cold<'T>` has no specification chapter or API.** Searching all 67 chapters for `Cold<` and `\bCold\b` found only 5 substantive references (`expressions.md` line 2490, the comparison table in `incremental-computation.md` §1 and `observable-computation.md` §1, and two 2-line composition notes). By the decision, `Cold<'T>` is dropped from Clef.
- **`incremental-computation.md` mixes Clef and inherited F# class syntax.** §7.1 writes `type IncrementalBuilder() =` and §12.3 writes `type Router() = inherit Actor<SensorInput>() override this.Receive ...`, which use classes and inheritance that Clef does not have (sets 27 and 28).
- **`incremental-computation.md` §2.1 requires `'T : equality` on the type itself** (`type Incremental<'T when 'T : equality> = intrinsic`), even though §5.2 allows a custom `[<IncrementalCutoff>]` predicate.

:::add{key=term.incremental-value kind=term parent=sec.expressions.lazy after=term.lazy-value forms="incremental value,incremental values"}
# incremental value
A [value][term.value] of a type `Incremental<T>`: a dependency-tracked, demand-driven computation of the type `T` that caches its result and selectively recomputes only when both stale and demanded.
:::

:::add{key=rule.incremental.supplied kind=rule parent=sec.expressions.lazy keyword=SHALL binds=term.party.implementation
       subject=term.incremental-value outcome=term.type.definition}
The implementation SHALL supply the one-parameter [type definition][term.type.definition] `Incremental<'T>` for [incremental values][term.incremental-value].
:::

:::add{key=rule.incremental.equality-required kind=rule parent=sec.expressions.lazy keyword="SHALL NOT" binds=term.party.program
       subject=term.incremental-value raises=diag.comparison.not-comparable}
A program SHALL NOT form an [incremental value][term.incremental-value] type `Incremental<T>` where `T` does not satisfy the [equality constraint][term.constraint.equality].
:::

:::add{key=rule.incremental.demand-and-order kind=rule parent=sec.expressions.lazy keyword=SHALL binds=term.party.implementation
       subject=term.incremental-value}
During stabilization, the implementation SHALL recompute only [incremental values][term.incremental-value] that are both stale and demanded by a downstream observer, processing them in ascending dependency-height order.
:::

:::add{key=rule.incremental.cutoff kind=rule parent=sec.expressions.lazy keyword=SHALL binds=term.party.implementation
       subject=term.incremental-value}
Where a recomputed [incremental value][term.incremental-value] equals its cached [value][term.value] under its cutoff predicate, the implementation SHALL keep the cached value and stop propagating change from that node without clearing independent invalidations on shared dependents.
:::

:::add{key=rule.comparison.incremental-refused kind=rule parent=sec.expressions.lazy keyword="SHALL NOT" binds=term.party.program
       subject=term.comparison raises=diag.comparison.not-comparable}
A program SHALL NOT apply a [comparison][term.comparison] to operands whose [static type][term.type.static] is the type of an [incremental value][term.incremental-value].
:::
