---
key: spine-0157
title: Spine 157: sequence operations (Seq.*)
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** `Seq.take n s` is total (`n <= 0` yields an empty sequence without pulling `s`, and short sequences complete normally without throwing), alongside the twelve core `Seq.*` producers and consumers. The project owner's words: "1". Set 90 is updated the same day. The alternative considered was making `Seq.take` partial on `n >= 0`. The other calls in this set are proposals in their wording.

The hundred-and-twenty-eighth set of the expression layer. Set 90 entered `seq<'T>` and `seq { ... }` and left "The functions on a sequence (`Seq.map` and the rest)". In `seq-operations-representation.md` (§2–§5) and `seq-representation.md` (§3.1), Clef specifies twelve core operations split into deferred producers (`Seq.empty`, `Seq.map`, `Seq.filter`, `Seq.append`, `Seq.collect`, `Seq.take`) and demanded consumers (`Seq.fold`, `Seq.iter`, `Seq.exists`, `Seq.forall`, `Seq.tryHead`, `Seq.tryPick`), with no exception-throwing `Seq.head` or `Seq.pick`. Unlike F#, where `Seq.take n s` throws on `n < 0` or a short sequence, `Seq.take n s` yields *at most* `n` elements and yields empty on `n <= 0`.

```
Seq.* operations
├─ deferred producers (evaluate nothing when formed; each iteration independent)
│  ├─ Seq.empty    : seq<'T>
│  ├─ Seq.map      : ('T -> 'U) -> seq<'T> -> seq<'U>
│  ├─ Seq.filter   : ('T -> bool) -> seq<'T> -> seq<'T>
│  ├─ Seq.append   : seq<'T> -> seq<'T> -> seq<'T>
│  ├─ Seq.collect  : ('T -> seq<'U>) -> seq<'T> -> seq<'U>
│  └─ Seq.take     : int -> seq<'T> -> seq<'T>       (yields at most n elements; never throws on short input)
│     ├─ n <= 0 yields empty sequence (total, matches seq-operations-representation.md §4.5)  (decided)
│     └─ or partial: requires n >= 0 as a required proof (short input still yields all it has) (not chosen)
└─ demanded consumers (pull only as far as needed; no throwing Seq.head / Seq.pick)
   ├─ Seq.fold     : ('S -> 'T -> 'S) -> 'S -> seq<'T> -> 'S
   ├─ Seq.iter     : ('T -> unit) -> seq<'T> -> unit
   ├─ Seq.exists   : ('T -> bool) -> seq<'T> -> bool               (short-circuits on true)
   ├─ Seq.forall   : ('T -> bool) -> seq<'T> -> bool               (short-circuits on false)
   ├─ Seq.tryHead  : seq<'T> -> Option<'T>                         (pulls at most 1 element)
   └─ Seq.tryPick  : ('T -> Option<'U>) -> seq<'T> -> Option<'U>   (short-circuits on Some)
```

Where each entry comes from: the decision; `seq-operations-representation.md` §§1–5; `seq-representation.md` §3.1; sets 13, 32, 58, 90, and 93.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Which deferred `Seq.` producers does Clef supply? | `Seq.empty`, `Seq.map`, `Seq.filter`, `Seq.append`, `Seq.collect`, and `Seq.take` | `rule.seq.producers.supplied`, `rule.seq.producers.deferred` |
| Which demanded `Seq.` consumers does Clef supply? | `Seq.fold`, `Seq.iter`, `Seq.exists`, `Seq.forall`, `Seq.tryHead`, and `Seq.tryPick` (with no throwing `Seq.head` / `Seq.pick`) | `rule.seq.consumers.supplied`, `rule.seq.consumers.short-circuit` |
| Does forming `Seq.map f s`, `Seq.filter p s`, etc. pull from `s` or call `f`? | No: deferred until an iteration demands an element; each iteration runs independently (set 90) | `rule.seq.producers.deferred` |
| What does `Seq.take n s` do on a short sequence or `n <= 0`? | Yields at most `n` elements (completing normally if `s` has fewer); for `n <= 0`, yields no elements and does not pull `s` (decided) | `rule.seq.take.at-most` |

**In a program.**

| Written | Gives |
|---|---|
| `Seq.tryHead Seq.empty` | `None` |
| `Seq.take 5 (seq { yield 1; yield 2 })` | yields `1`, `2`, then completes normally (no F# short-input error) |
| `Seq.take 0 s` | yields nothing and never pulls `s` |
| `Seq.take (-1) s` | yields nothing and never pulls `s` |
| `Seq.exists (fun x -> x > 0) (seq { yield 1; while true do yield 2 })` | `true`: stops after the first element without pulling again |
| `Seq.forall (fun x -> x > 0) (seq { yield -1; while true do yield 1 })` | `false`: stops after the first element |
| `Seq.tryPick (fun x -> if x % 2 = 0 then Some (x / 2) else None) s` | `Some (x / 2)` for the first even element, or `None` if exhausted |
| `Seq.fold (fun acc x -> acc + x) 0 (seq { yield 1; yield 2; yield 3 })` | `6` |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `Seq.take n s` never pulls an extra element after the `n`-th element is yielded | `rule.seq.take.at-most` (`seq-operations-representation.md` §4.5) |
| `Seq.append a b` does not pull `b` if a downstream consumer stops inside `a` | `rule.seq.producers.deferred` |
| `Seq.map` and `Seq.fold` preserve measures on elements and accumulator independently (e.g. folding `int<m>` into `int<s>`) | polymorphic types in `rule.seq.producers.supplied` and `rule.seq.consumers.supplied` |
| No `Seq.head` or `Seq.pick` is entered because Clef has no exceptions (use `Seq.tryHead` / `Seq.tryPick`) | Invariant 8 and `seq-operations-representation.md` §2 |

**Five calls I made.**

1. **`Seq.take n s` is total (`n <= 0` yields empty, short input completes normally), matching `seq-operations-representation.md` §4.5 verbatim.** This was the question of the set, and it is decided so.
2. **Enter exactly the twelve operations in `seq-representation.md` §3.1 and `seq-operations-representation.md` §2.** Notice the chapter explicitly cautions (§2 line 56): "These contracts do not register other search or materialization operations by analogy."
3. **Omit throwing `Seq.head`, `Seq.last`, `Seq.item`, `Seq.pick`, and `Seq.reduce`** (under Invariant 8, only total `Option`-returning `Seq.tryHead` and `Seq.tryPick` are entered here).
4. **Leave materialization (`Seq.toArray`, `Seq.toList`, `Seq.length`) to a later set,** since `seq-operations-representation.md` §2 explicitly leaves them out and they require finite-sequence / allocation contracts.
5. **No new term and no new diagnostic.** Uses existing `term.sequence`, `term.sequence.iteration`, `term.demand`, and `term.type.static`.

**The alternative, not chosen.** Make `Seq.take n s` partial on `n >= 0`, enforced as a required proof (matching `Bits.popcount` and shifts, so negative counts are rejected at compile time), while still letting short sequences complete normally without throwing.

**Left to later sets.**

- Materializing a sequence into an array or list (`Seq.toArray`, `Seq.toList`) and `Seq.length`. *`Seq.toArray` and `Seq.toList` settled 2026-12-16 by set 237.*
- Quantified collection facts (`Seq.forall` / `Seq.exists`) propagated across `Seq.filter` and `Seq.map` in contracts (`erasable-contracts.md` line 58).

**Found in the chapters, not resolved.**

- **The chapter aligns with Option 1 verbatim.** `seq-operations-representation.md` §4.5: "`Seq.take count input` yields at most `count` elements. A zero or negative count causes neither input formation demand nor an input pull... Exhaustion before the requested count completes normally... No F#/CLR short-input exception behavior is imported into this law."
- **`seq-operations-representation.md` §2 writes `option<'T>` in lowercase** (whereas set 58 entered `Option<'T>` in PascalCase).

:::add{key=rule.seq.producers.supplied kind=rule parent=sec.expressions.sequences keyword=SHALL binds=term.party.implementation
       subject=term.sequence outcome=term.type.static}
The implementation SHALL supply the deferred [sequence][term.sequence] producers `Seq.empty : seq<'T>`, `Seq.map : ('T -> 'U) -> seq<'T> -> seq<'U>`, `Seq.filter : ('T -> bool) -> seq<'T> -> seq<'T>`, `Seq.append : seq<'T> -> seq<'T> -> seq<'T>`, `Seq.collect : ('T -> seq<'U>) -> seq<'T> -> seq<'U>`, and `Seq.take : int -> seq<'T> -> seq<'T>`.
:::

:::add{key=rule.seq.producers.deferred kind=rule parent=sec.expressions.sequences keyword="SHALL NOT" binds=term.party.implementation
       subject=term.sequence}
Forming a [sequence][term.sequence] with `Seq.map`, `Seq.filter`, `Seq.append`, `Seq.collect`, or `Seq.take` SHALL NOT pull elements from any input sequence or invoke any callback until an [iteration][term.sequence.iteration] of the resulting sequence demands them, and each iteration runs independently from its start.
:::

:::add{key=rule.seq.take.at-most kind=rule parent=sec.expressions.sequences keyword=SHALL binds=term.party.implementation
       subject=term.sequence}
In each [iteration][term.sequence.iteration] of `Seq.take count input`, the implementation SHALL yield at most `count` elements in order, pulling nothing from `input` where `count <= 0`, making no further pull once `count` elements have been yielded, and completing normally if `input` exhausts earlier.
:::

:::add{key=rule.seq.consumers.supplied kind=rule parent=sec.expressions.sequences keyword=SHALL binds=term.party.implementation
       subject=term.sequence outcome=term.type.static}
The implementation SHALL supply the [sequence][term.sequence] consumers `Seq.fold : ('S -> 'T -> 'S) -> 'S -> seq<'T> -> 'S`, `Seq.iter : ('T -> unit) -> seq<'T> -> unit`, `Seq.exists : ('T -> bool) -> seq<'T> -> bool`, `Seq.forall : ('T -> bool) -> seq<'T> -> bool`, `Seq.tryHead : seq<'T> -> Option<'T>`, and `Seq.tryPick : ('T -> Option<'U>) -> seq<'T> -> Option<'U>`.
:::

:::add{key=rule.seq.consumers.short-circuit kind=rule parent=sec.expressions.sequences keyword=SHALL binds=term.party.implementation
       subject=term.sequence}
Where a consumer result is [demanded][term.demand], the implementation SHALL pull elements in order and stop pulling immediately once `Seq.exists` sees `true`, `Seq.forall` sees `false`, `Seq.tryHead` obtains one element, or `Seq.tryPick` sees `Some v`.
:::
