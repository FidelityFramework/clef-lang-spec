---
key: spine-0062
title: Spine 62: indexing
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Changed 2026-12-13, by decision (recorded in set 13):** every partial operation is refused unless its obligation is proved. The obligation of an index expression, and of an assignment to an element, was backstopped and is now a required proof; the rule is renamed `rule.index.required`.

**Changed 2026-12-13 with set 68, by decision:** `rule.index.operand-types` no longer refuses an index expression on a string.

**Decided 2026-12-13:** after `let old = a.[0]` and `a.[0] <- 9`, `old` is the value from before. A definition whose expression reads mutable storage reads it where the definition is written, and not when the name is first used. The alternative considered was the read on first use, which is what sets 29 and 40 gave. The rule is entered in set 63, and the row of this set and of set 40 that said otherwise is changed. The rest of the set was not asked about and is treated as accepted.

The thirty-fourth set of the expression layer. Set 61 was decided: a name from a pattern is a value, and a mutable element is assigned only through its array. This set enters the form that does it.

```
expression
├─ index expression          a.[i]              the element at place i, counted from 0
└─ assignment                x <- e             to a mutable variable        (set 40)
                             c.Value <- e       to a mutable field           (set 55)
                             a.[i] <- e         to a mutable element
```

Where each entry comes from: `expressions.md`, "Array Expressions", the item "Canonical indexing"; `native-type-universe.md` §4.2; `access-kinds.md`, the examples; sets 40, 55 and 61.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is `e1.[e2]`? | The element of the array or view `e1` at the place `e2`, counted from 0 | `term.expression.index` |
| For which places does it give a value? | From 0 up to one less than the number of elements | `term.expression.index`: it is partial |
| What type has it? | The type of the elements | `rule.index.type` |
| What must the operands be? | An array or a view, and an `int` with the measure `1` | `rule.index.operand-types` (`CCS8003`) |
| What does it evaluate? | `e1`, then `e2`, then the element | `rule.index.demand` |
| What does `e1.[e2] <- e3` evaluate? | `e1`, then `e2`, then `e3`, and then it replaces what the element holds | `rule.element-assignment.demand` |
| For which places does that give a value? | The same places | `rule.element-assignment.partial` |
| What type must `e3` have? | The type of the elements | `rule.element-assignment.same-type` (`CCS8003`) |
| Can an element of an array that is not mutable be assigned? | No | `rule.element-assignment.mutable-only` (`CCS8020`) |
| How is the obligation about the place enforced? | It is a required proof: refused unless proved | `rule.index.required` |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `a.[i]` on a mutable array gives what the element holds when the index expression is evaluated | set 40: each read of mutable storage |
| `t.[0] <- e`, where `t` is a view of a mutable array, assigns the array's element | set 60: a view's elements are the array's own |
| Where a guard for the place is kept and fails, execution ends with a report, and no value is given | set 44: `rule.guard.failure-ends-execution` |
| Inside `match a with \| h :: _ -> …`, `a.[0]` needs no guard | set 33: the arm has the premise that `a` has at least one element |
| `f [ x ]` is `f` applied to an array of one element | set 36. There is one way to write an index, and it has a dot |
| `let old = a.[0]` reads the element where the definition is written | set 63, by the decision above. As first drafted this row said the read waits until `old` is first demanded |

**In a program.**

```
let a = mutable [1; 2; 3]

a.[0] <- a.[0] + 1          // a is now [2; 2; 3]
a.[3]                       // no value: the places are 0, 1 and 2

match a with
| h :: _ ->
    a.[0] <- 5
    h > a.[0]               // false: h is 2, and a.[0] is 5     (set 61)
| [] -> false

let old = a.[0]
a.[0] <- 9
old > a.[0]                 // false: old is 5, read at its definition, and a.[0] is 9
```

**Six calls I made.**

1. **The obligation about the place is a required proof,** as for division, a shift and a match that is not exhaustive.
2. **Places are counted from 0.**
3. **The left side is evaluated before the right.** As for `e1.f <- e2` in set 55.
4. **The place is an `int` with the measure `1`.** A count of elements has no unit.
5. **An index is written `a.[i]` and no other way.** The chapter says so. The language has no `a[i]`, so by invariant 8 that form gets no entry.
6. **A list is not indexed.** No chapter indexes one.

**Left to later sets.**

- Slices, `a.[lo..hi]`, which give a view.
- The number of elements as a function, `Array.length`, with modules.
- How it is known that an array a function is given is mutable, with the access layer.
- Arrays of more than one dimension.

**Found in the chapters, not resolved.**

- **The chapters give two answers for a place outside the array.** `native-type-universe.md` §4.2: "Every access is guarded by `0 <= i < memref.dim`; there is no source-level exemption". `special-attributes-and-types.md`: an index out of bounds "Returns `Error IndexOutOfBounds` or causes program termination depending on bounds-checking configuration". No chapter says which operation returns a `Result`.
- **A name from a pattern and a name from `let` now differ.** By set 61 (decided), `h` in `h :: _` is what the element held at the match. By sets 29 and 40, the `old` of `let old = a.[0]` is not evaluated until it is first used, so it gives what the element holds then. The row in set 40 that says so was a consequence I listed, and was not asked about.

:::add{key=term.expression.index kind=term parent=term.expression forms="index expression,index expressions"}
# index expression
An [expression][term.expression] that gives the element of an [array][term.array] or a [view][term.view] at a place: `e1.[e2]`. Places are counted from 0. It is [partial][term.partial]: it gives a [value][term.value] where the place is not negative and is less than the number of elements.
:::

:::add{key=rule.index.type kind=rule parent=sec.expressions.arrays keyword=SHALL binds=term.party.implementation
       subject=term.expression.index outcome=term.type.static}
The implementation SHALL give the [index expression][term.expression.index] `e1.[e2]` the [static type][term.type.static] `T`, where the static type of `e1` is `array<T>` or `View<T>`.
:::

:::add{key=rule.index.operand-types kind=rule parent=sec.expressions.arrays keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.index raises=diag.CCS8003}
A program SHALL NOT write an [index expression][term.expression.index] `e1.[e2]` in which the [static type][term.type.static] of `e1` is not the type of an [array][term.array] or a [view][term.view] and is not `string`, or the static type of `e2` is not `int` with the [measure][term.measure] `1`.
:::

:::add{key=rule.index.demand kind=rule parent=sec.expressions.arrays keyword=SHALL binds=term.party.implementation
       subject=term.expression.index}
Where the [value][term.value] of the [index expression][term.expression.index] `e1.[e2]` is [demanded][term.demand], the implementation SHALL demand `e1`, then demand `e2`, and then demand the element at the place that the value of `e2` gives.
:::

:::add{key=rule.index.required kind=rule parent=sec.expressions.arrays keyword=SHALL binds=term.party.implementation
       subject=term.expression.index outcome=term.enforcement.static.required}
The implementation SHALL enforce the [obligation][term.obligation] of an [index expression][term.expression.index], and of an [assignment][term.expression.assignment] to an element, as a [required proof][term.enforcement.static.required].
:::

:::add{key=rule.element-assignment.demand kind=rule parent=sec.expressions.arrays keyword=SHALL binds=term.party.implementation
       subject=term.expression.assignment}
Where the [value][term.value] of the [assignment][term.expression.assignment] `e1.[e2] <- e3` is [demanded][term.demand], the implementation SHALL demand `e1`, then `e2`, then `e3`, and then make the [mutable element][term.mutable-storage.element] at the place that the value of `e2` gives hold the value of `e3` in place of the value it held.
:::

:::add{key=rule.element-assignment.partial kind=rule parent=sec.expressions.arrays keyword=SHALL binds=term.party.implementation
       subject=term.expression.assignment outcome=term.partial}
The implementation SHALL treat the [assignment][term.expression.assignment] `e1.[e2] <- e3` as a [partial][term.partial] operation, which gives a [value][term.value] where the place is not negative and is less than the number of elements.
:::

:::add{key=rule.element-assignment.same-type kind=rule parent=sec.expressions.arrays keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.assignment raises=diag.CCS8003}
A program SHALL NOT write an [assignment][term.expression.assignment] `e1.[e2] <- e3` in which the [static type][term.type.static] of `e3` is not the type of the elements of `e1`.
:::

:::add{key=rule.element-assignment.mutable-only kind=rule parent=sec.expressions.arrays keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.assignment raises=diag.CCS8020}
A program SHALL NOT write an [assignment][term.expression.assignment] `e1.[e2] <- e3` in which `e1` is not a [mutable array][term.array.mutable] or a [view][term.view] of one.
:::
