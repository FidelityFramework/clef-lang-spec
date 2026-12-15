---
key: spine-0183
title: Spine 183: range expressions inside seq { ... }
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** Clef allows `seq { a .. b }` and stepped `seq { a .. s .. b }` directly as lazy sequence range expressions (`s <> 0` enforced as a `required` compile-time proof per set 13, deferred on creation and independent per iteration). The project owner's words: "1". The alternative considered was omitting `seq { a .. b }` and stepped `a .. s .. b`. The other calls in this set are proposals in their wording.

A follow-up to sets 13, 41, 67, and 90 (and withdrawn set 68). Set 41 entered the integer range `a .. b` inside `for i in a .. b do body`, set 67 entered slice bounds `a.[lo..hi]`, and set 90 left **`seq { a .. b }` and stepped `seq { a .. s .. b }`** in "Left to later sets". While standalone `a .. b` and range arrays `[ a .. b ]` remain withdrawn (`withdrawn/0068-range-arrays.md`), lazy sequence range expressions `seq { a .. b }` and `seq { a .. s .. b }` are entered here with `s <> 0` enforced as a `required` compile-time proof (set 13).

```
range syntax (..) in Clef
├─ for i in a .. b do body        integers a..b in increasing order                          (set 41, decided)
├─ a.[lo..hi]                     slice of array, view, or string                            (set 67, decided)
├─ standalone a .. b / [ a .. b ] withdrawn                                                  (withdrawn/0068)
└─ seq { a .. b } and stepped seq { a .. s .. b }
   ├─ allowed as lazy sequence range expressions (s <> 0 required proof per set 13)          (decided)
   └─ not added (Invariant 8: write seq { for i in a .. b do yield i } or Seq.range)         (not chosen)
```

Where each entry comes from: the decision; `expressions.md`, "Range Expressions"; sets 13, 41, 67, 90, and `withdrawn/0068-range-arrays.md`.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is a stepped range `a .. s .. b`? | The integers `a`, `a + s`, `a + 2s`, ... not greater than `b` when `s > 0`, or not less than `b` when `s < 0` (empty when `a` is already past `b`); partial where `s <> 0` | `term.range.stepped` |
| What type must the step `s` have, and how is `s <> 0` enforced? | The same integer type as `a` and `b` (`CCS8003`); `s <> 0` is enforced as a `required` compile-time proof (matching set 13) | `rule.range.step-type`, `rule.range.step-required` |
| What type does `seq { a .. b }` or `seq { a .. s .. b }` have? | `seq<T>`, where `T` is the integer type of the bounds (including any measure on `T`) | `term.expression.sequence.range`, `rule.sequence-range.type` |
| When are the bounds and elements evaluated? | Deferred until an iteration starts; each iteration demands `a`, (`s`), and `b` once and yields each integer on demand, fresh per iteration | `rule.sequence-range.iteration` |

**In a program.**

| Written | Gives |
|---|---|
| `seq { 1 .. 4 }` | lazy `seq<int>` yielding `1`, `2`, `3`, `4` |
| `seq { 4 .. 1 }` | empty `seq<int>` |
| `seq { 1 .. 2 .. 8 }` | lazy `seq<int>` yielding `1`, `3`, `5`, `7` |
| `seq { 8 .. -2 .. 1 }` | lazy `seq<int>` yielding `8`, `6`, `4`, `2` |
| `seq { 1 .. -1 .. 8 }` | empty `seq<int>` (`1` is already less than `8` when stepping down) |
| `seq { 1 .. 0 .. 8 }` | refused at compile time (`s <> 0` required obligation refuted, set 13) |
| `seq { 1<m> .. 2<m> .. 7<m> }` | lazy `seq<int<m>>` yielding `1<m>`, `3<m>`, `5<m>`, `7<m>` |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Under Option 1, `seq { a .. b }` is lazy on creation and independent on each iteration, matching `seq { body }` | set 90 and `rule.sequence-range.iteration` |
| Under Option 1, `s <> 0` is a compile-time `required` proof rather than a runtime check (updating withdrawn set 68's old `backstopped` rule to match set 13's decision) | set 13 and `rule.range.step-required` |
| Under Option 2 (not added), `seq { for i in a .. b do yield i }` already works today with zero new syntax or rules, and this set is withdrawn under Invariant 8 | sets 41, 90, and Invariant 8 |
| Standalone `a .. b` and `[ a .. b ]` remain excluded either way (per withdrawn set 68) | `withdrawn/0068-range-arrays.md` |

**Four calls I made.**

1. **Drafted allowing `seq { a .. b }` and `seq { a .. s .. b }` as lazy sequence range expressions, while explicitly flagging withdrawn set 68 (`"Just ignore .. outside an indexer"`).** This is the question of the set. Because `seq { for i in a .. b do yield i }` already works under sets 41 and 90, Option 2 (declining `seq { a .. b }` under Invariant 8) is a completely clean zero-cost alternative if `..` is meant to stay strictly in `for` loops and indexers.
2. **Enforce `s <> 0` as `required` (`term.enforcement.static.required`, set 13),** not `backstopped` (as old withdrawn set 68 had before set 13 decided all partial operations are `required`).
3. **Restrict bounds and step to one integer type (with optional measure),** matching set 41 (`rule.range.bounds-one-integer-type`); float ranges are not entered (rounding accumulation makes stepped float ranges imprecise).
4. **No bare `{ a .. b }` shorthand without `seq`:** bare braces `{ ... }` in Clef are records and computation expressions (set 56), never F# shorthand sequence ranges.

**The alternative.** Do not add `seq { a .. b }` or stepped `a .. s .. b` to Clef (withdraw this set under Invariant 8, consistent with withdrawn set 68): keep `..` strictly in `for i in a .. b do` (set 41) and slice indexers `a.[lo..hi]` (set 67); write lazy ranges as `seq { for i in a .. b do yield i }` or via library helpers (`Seq.range`, `Seq.rangeStep`).

**Left to later sets.**

- Whether stepped `for i in a .. s .. b do body` is also allowed (if Option 1 enters `term.range.stepped`). *Settled 2026-12-15 by set 198: allowed.*
- `Seq.toArray` / `Seq.toList` materialization helpers (left from set 157).

**Found in the chapters, not resolved.**

- **`expressions.md` "Range Expressions" uses F#'s bare `{ e1 .. e2 }` and `(..)` operator,** which conflict with Clef's record/CE brace rules (set 56) and withdrawn set 68.

:::add{key=term.range.stepped kind=term parent=term.range forms="stepped range,stepped ranges"}
# stepped range
A [range][term.range] with a step: `a .. s .. b`. It is the integers `a`, `a + s`, `a + 2s`, and so on: where `s > 0`, those not greater than `b`, and where `s < 0`, those not less than `b`. It is [partial][term.partial]: it gives them where `s` is not zero.
:::

:::add{key=term.expression.sequence.range kind=term parent=term.expression.sequence forms="sequence range expression,sequence range expressions"}
# sequence range expression
A [sequence expression][term.expression.sequence] of the form `seq { a .. b }` or `seq { a .. s .. b }` whose elements are the integers of a [range][term.range] or [stepped range][term.range.stepped].
:::

:::add{key=rule.range.step-type kind=rule parent=sec.expressions.loops keyword="SHALL NOT" binds=term.party.program
       subject=term.range.stepped raises=diag.CCS8003}
A program SHALL NOT write a [stepped range][term.range.stepped] whose step does not have the [static type][term.type.static] of its bounds.
:::

:::add{key=rule.range.step-required kind=rule parent=sec.expressions.loops keyword=SHALL binds=term.party.implementation
       subject=term.range.stepped outcome=term.enforcement.static.required}
The implementation SHALL enforce the non-zero step [obligation][term.obligation] of a [stepped range][term.range.stepped] as [required][term.enforcement.static.required].
:::

:::add{key=rule.sequence-range.type kind=rule parent=sec.expressions.sequences keyword=SHALL binds=term.party.implementation
       subject=term.expression.sequence.range outcome=term.type.static}
The implementation SHALL give a [sequence range expression][term.expression.sequence.range] the [static type][term.type.static] `seq<T>`, where `T` is the integer static type of the bounds of its [range][term.range].
:::

:::add{key=rule.sequence-range.iteration kind=rule parent=sec.expressions.sequences keyword=SHALL binds=term.party.implementation
       subject=term.expression.sequence.range}
A [sequence range expression][term.expression.sequence.range] is deferred on creation, and on each [iteration][term.sequence.iteration] the implementation SHALL [demand][term.demand] the first bound, the step where written, and the second bound once each, then yield each integer of the [range][term.range] or [stepped range][term.range.stepped] in order on demand.
:::
