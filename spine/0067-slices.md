---
key: spine-0067
title: Spine 67: slices
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Changed 2026-12-13, by decision (recorded in set 13):** every partial operation is refused unless its obligation is proved. The obligation of a slice was backstopped and is now a required proof; the rule is renamed `rule.slice.required`. Where the text below says "refused", it is now refused only.

**Decided 2026-12-13:** where `hi` is less than `lo`, a slice is an empty view, whatever the two places are. The project owner's words: "It cant be no value. Because there is no null. So it must be an empty view". The set was drafted with the places checked even for an empty slice; the term is rewritten. This is the chapter's rule.

**"No value" does not mean null.** The first draft of this set wrote "no value" for a slice whose places are outside the array. In these sets that phrase is set 32's: the operation is partial, so the program is refused unless the place is shown to be inside the array. Nothing is ever given in place of the view. The tables below now say "refused".

**Decided 2026-12-13:** a slice that is not empty and reaches past the array, `a.[1..5]` on three elements, is refused. The project owner's words: "If the bounds has not been established, then that would have obligations that need to be established right? So refused". That is the set as drafted: the slice is partial, its obligation has to be established, and it is enforced as backstopped. The alternative considered was a view of the elements that exist. The rest of the set was not asked about and is treated as accepted.

**Decided 2026-12-13:** `..` outside an indexer is set aside for now. The project owner's words: "Just ignore `..` outside an indexer". A set that entered a range with a step, an array made from a range, and a range written on its own was drafted and withdrawn; it is kept in `withdrawn/0068-range-arrays.md`, outside the spine. This set is not changed by it: the two bounds of a slice are written in an indexer. Set 41's for loop, `for i in a .. b do body`, is the one place left where `..` is written outside an indexer; it was decided earlier and is not changed here.

**Decided 2026-12-13:** the for loop over a range stays. Asked whether `for i in 0 .. n do body` stays in set 41, the project owner said "It stays". So `..` is written in two places: in a for loop and in an indexer.

**Changed 2026-12-13 with set 68, by decision:** `rule.slice.operand-types` no longer refuses a slice expression on a string.

The thirty-ninth set of the expression layer. Set 60 entered the view, and one way to get one: the `t` of `h :: t`. This set enters the other: a slice, which gives a view of any run of an array.

```
expression
├─ index expression          a.[i]              one element                  (set 62)
└─ slice expression          a.[lo..hi]         a view of places lo to hi, both included
                             a.[lo..]           from lo to the last
                             a.[..hi]           from the first to hi
                             a.[*]              all of them
```

Where each entry comes from: `expressions.md`, "Slice Expressions"; sets 60 and 62.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is `e.[lo..hi]`? | A view of the elements of `e` at the places `lo` to `hi`, both included. Where `hi` is less than `lo`, it has no element | `term.expression.slice`, `rule.slice.demand` |
| What type has it? | `View<T>`, where `e` is an `array<T>` or a `View<T>` | `rule.slice.type` |
| What must the operands be? | An array or a view, and two of `int` with the measure `1` | `rule.slice.operand-types` (`CCS8003`) |
| What are the three shorter forms? | `e.[lo..]` is `e.[lo..n-1]`, `e.[..hi]` is `e.[0..hi]` and `e.[*]` is `e.[0..n-1]`, where `n` is the number of elements | `rule.slice.omitted-bounds` |
| For which places does it give a view? | Where `hi` is less than `lo`: always. Otherwise: where `lo` is not negative and `hi` is less than `n` | `term.expression.slice`: it is partial |
| How is that obligation enforced? | It is a required proof: refused unless proved | `rule.slice.required` |

**In a program.** With `let a = [10; 20; 30]`, so `n` is 3:

| Slice | Gives |
|---|---|
| `a.[0..1]` | a view of `10` and `20` |
| `a.[1..]` | a view of `20` and `30`: the `t` of `h :: t` |
| `a.[3..]` | a view of nothing: the `t` of the last `h :: t` |
| `a.[2..1]` | a view of nothing |
| `a.[*]` | a view of all three |
| `a.[7..1]` | a view of nothing (decided) |
| `a.[1..5]` | refused: place 5 is outside the array. Still open |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| A slice copies nothing: its elements are the array's own | set 60: `rule.view.same-elements` |
| A slice of a mutable array is a view through which an element is assigned: `s.[0] <- e` | set 62 |
| A slice of a view is a view of the same array | set 60 |
| The `t` of `h :: t` on an array `a` is `a.[1..]` | set 60, and `rule.slice.demand` |
| A slice evaluates no element, and making one is not a read | sets 45 and 63 |
| `a.[*]` turns an array into a view, so an array can be compared with a view: `a.[*] = v` | set 66 |
| A slice expression is not assigned: `a.[0..1] <- e` has no meaning | set 62 gives assignment for `e1.[e2]` only. The language has no other, so by invariant 8 none is entered |

**Five calls I made.**

1. **The places of a slice are checked even where the slice is empty.** This was the question of the set, and the answer was no: an empty slice is an empty view.
2. **`a.[n..]` is the tail after the last element.** It is `a.[n..n-1]`, where `hi` is less than `lo`.
3. **Both ends are included.** The chapter says so, and F# does the same.
4. **A slice gives a view and never an array.** The chapter says so. A copy is made by a function, and functions come with modules.
5. **A required proof,** as for an index.

**Left to later sets.**

- `Array.slice`, `Array.copy` and `View.toArray`, which make a new array. With modules.
- Slices of more than one dimension, and a slice of a type that a program defines.
- A slice of a string: entered by set 68.

**Found in the chapters, not resolved.**

- **The chapter checks the places only where the slice is not empty.** "Slice Expressions": the obligation `0 <= lo /\ hi + 1 <= dim` holds "when `lo <= hi`", and the length is `max(0, hi - lo + 1)`. So `a.[7..1]` on an array of three is a view of nothing, with no check. The decision agrees with it.
- The chapter says a slice that is out of bounds is `CCS8350` where it is known statically. `expressions.md` also gives `CCS8350` to the step of a range that may be zero. The code is not in the catalogue of `error-handling.md`.

:::add{key=term.expression.slice kind=term parent=term.expression forms="slice expression,slice expressions,slice,slices"}
# slice expression
An [expression][term.expression] that gives a [view][term.view] of a run of the elements of an [array][term.array] or a view: `e.[lo..hi]`, for the places `lo` to `hi`, both included. It is [partial][term.partial]: it gives a [value][term.value] where `hi` is less than `lo`, and otherwise where `lo` is not negative and `hi` is less than the number of elements.
:::

:::add{key=rule.slice.type kind=rule parent=sec.expressions.arrays keyword=SHALL binds=term.party.implementation
       subject=term.expression.slice outcome=term.type.static}
The implementation SHALL give the [slice expression][term.expression.slice] `e.[lo..hi]` the [static type][term.type.static] `View<T>`, where the static type of `e` is `array<T>` or `View<T>`.
:::

:::add{key=rule.slice.operand-types kind=rule parent=sec.expressions.arrays keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.slice raises=diag.CCS8003}
A program SHALL NOT write a [slice expression][term.expression.slice] `e.[lo..hi]` in which the [static type][term.type.static] of `e` is not the type of an [array][term.array] or a [view][term.view] and is not `string`, or the static type of `lo` or of `hi` is not `int` with the [measure][term.measure] `1`.
:::

:::add{key=rule.slice.demand kind=rule parent=sec.expressions.arrays keyword=SHALL binds=term.party.implementation
       subject=term.expression.slice outcome=term.view}
Where the [value][term.value] of the [slice expression][term.expression.slice] `e.[lo..hi]` is [demanded][term.demand], the implementation SHALL demand `e`, then `lo`, then `hi`, and give a [view][term.view] of the elements of `e` at the places from the value of `lo` to the value of `hi`, both included and in their order, which has no element where `hi` is less than `lo`.
:::

:::add{key=rule.slice.omitted-bounds kind=rule parent=sec.expressions.arrays keyword=SHALL binds=term.party.implementation
       subject=term.expression.slice}
The implementation SHALL treat `e.[lo..]` as `e.[lo..n-1]`, `e.[..hi]` as `e.[0..hi]` and `e.[*]` as `e.[0..n-1]`, where `n` is the number of elements of `e`.
:::

:::add{key=rule.slice.required kind=rule parent=sec.expressions.arrays keyword=SHALL binds=term.party.implementation
       subject=term.expression.slice outcome=term.enforcement.static.required}
The implementation SHALL enforce the [obligation][term.obligation] of a [slice expression][term.expression.slice] as a [required proof][term.enforcement.static.required].
:::
