---
key: spine-0061
title: Spine 61: mutable arrays
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** a name from a pattern is a value, and cannot be assigned. It stands for what the mutable storage held when the pattern was matched. The alternative considered was a name that stays assignable inside the safe read frame. The rest of the set was not asked about and is treated as accepted.

**Reworked 2026-12-13.** The first draft followed the project owner's words "Mutable if the array is a mutable array `mutable []`": a name in a pattern was a name of the element, and could be assigned. The project owner then wrote: "I change my mind, they should be copies if the scope says that value escapes the safe read frame of the array/value. Otherwise we dont make the copy (cost free). What do you think?" The set now reads those words this way, and the reading is the question of the set:

- A name in a pattern stands for a value: what the mutable storage held when the pattern was matched. It is not a name of the storage, and it cannot be assigned.
- That is what a copy gives. Where nothing can change the storage while the name is in use, a program cannot tell a copy from the element itself, so the implementation makes none.
- "Safe read frame" is the project owner's phrase for where that holds. It is not entered as a term here. It belongs to the region layer, which says how long an array lasts and who may store into it.

The thirty-third set of the expression layer. This set enters the mutable array, and what a name in a pattern is when it is matched against mutable storage.

```
mutable storage                                                        (set 40)
├─ mutable variable          let mutable x = e in body                 (set 40)
├─ mutable field             { mutable Value: int }                    (set 55)
└─ mutable element           an element of a mutable array

array                                                                  (set 60)
└─ mutable array             made by a mutable array expression

expression
└─ array expression          [ e1; e2 ]                                (set 60)
   └─ mutable array expression   mutable [ e1; e2 ]

a name in a pattern, matched against mutable storage, stands for the value it held then
                             | h :: t -> h + 1          h is not assigned
```

Where each entry comes from: `expressions.md`, "Array Expressions"; `patterns.md`, "Array and View Patterns"; sets 40 and 55; the decision above.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What type has `mutable [ e1; …; en ]`? | `array<T>`, the type the array expression without `mutable` has | `rule.mutable-array-expression.type` |
| When are its elements evaluated? | When the array is made, in the order written | `rule.mutable-array.initial-values` |
| After `let b = a`, are the elements of `a` and `b` the same storage? | Yes, and so are the elements of every view of `a` | `rule.mutable-array.not-copied` |
| What is `h` in `h :: t` on a mutable array? | The value the first element held when the pattern was matched | `rule.pattern.variable.takes-value-held` |
| Can a name that does not stand for mutable storage be assigned? | No | `rule.assignment.mutable-only` (`CCS8020`) |

**In a program.**

```
let a = mutable [1; 2; 3]

match a with
| h :: t ->
    h + 1            // 2. No copy is needed: nothing stores into a before h is used
| [] -> 0

// The project owner's situation, 2026-12-13. `a.[0]` is indexing, which is not entered yet.
match a with
| h :: _ ->
    a.[0] <- 5
    if h > a.[0] then …      // h is 1, what the element held at the match; a.[0] is 5
| [] -> …                    // here a copy is needed: an assignment to the element
                             // comes between the match and the use of h

match a with
| h :: _ -> h <- 10          // refused, CCS8020: h is not a name of mutable storage
| [] -> ()
```

**What follows, with no rule here.**

| Fact | From |
|---|---|
| A use of `h` does not see an assignment made to the element after the match | `rule.pattern.variable.takes-value-held` |
| `h <- e` is refused | `rule.assignment.mutable-only` |
| The implementation may use the element itself for `h`, with no copy, where it has shown that no assignment to that element is evaluated between the match and the last use of `h` | set 40: two reads give the same value where no assignment comes between |
| `x` and `y` in the array pattern `[ x; y ]`, and `v` in the record pattern `{ Value = v }` on a mutable field, are values in the same way | the rule is for any mutable storage |
| The `t` of `h :: t` on a mutable array is a view, and its elements are the array's own. It is not a copy, and it sees later assignments | set 60: a view's elements are the array's own |
| Where the element held a record with a mutable field, `h` is that record, shared | set 55: a record is shared, and a copy of one is written `{ c }` |
| An element is assigned only through the array | no other name of it exists. `a.[i] <- e` comes with indexing |
| Each evaluation of `mutable [ 0 ]` makes a new array | `rule.mutable-array.initial-values` |
| A mutable array expression is not pure, so it is not written in a contract | set 31: it stores |

**Eight calls I made.**

1. **A name in a pattern is a value, and cannot be assigned.** This is my reading of the change of mind, and the question of the set. The rule is worded for any mutable storage, so it covers an array pattern and a record pattern on a mutable field too.
2. **The elements of a mutable array are evaluated when it is made.** As for a mutable variable and a mutable field (decided in sets 40 and 55), because mutable storage always holds a value. It is recorded as an exception to set 45.
3. **A mutable array and an array have one type.** The chapter says "the exact same nominal type `array<'T>`".
4. **A mutable array is shared, and a copy is made only where the program writes one.** As decided for a mutable field in set 55. How a copy of an array is written is not entered.
5. **`rule.assignment.mutable-only` closes an item set 40 left open** for a name. Set 55 has the same rule for a field.
6. **"Mutable element" is the term,** beside "mutable variable" and "mutable field".
7. **"No copy" is not a rule here.** The set says what the name means. Leaving the copy out where no program can tell is then allowed by set 40 as it stands. A guarantee that no copy is made needs the safe read frame to be defined, and that is for the region layer.
8. **A view is never copied for this.** The `t` of `h :: t` stays a view. A view that outlasts its array is for the region layer to refuse, not for a silent copy of every element to repair.

**Left to later sets.**

- **How it is known that an array a function is given is mutable.** The type does not say. The chapters carry it beside the type, as what is permitted through the value. That is the access layer, and until it is entered `rule.assignment.mutable-only` can be checked only where the array expression is in sight.
- **The safe read frame:** where a name from a pattern needs no copy, as a guarantee. With regions.
- `a.[i]` and `a.[i] <- e`, with indexing.
- How a copy of an array is written.
- A mutable array at module level, and what a platform refuses for one.

**Found in the chapters, not resolved.**

- `patterns.md` says the tail of a cons pattern on a read-only array blocks "writes on tails" with `CCS8020`, and that "extracted head and tail bindings inherit" what is permitted. It does not say that the head binding can be assigned. A search of `patterns.md`, `access-kinds.md` and `expressions.md` for an assignment to a one-letter name or to `head` found none; the other chapters were not searched.
- Set 42 says a name in a pattern stands for what was matched "as the name of a definition expression `let x = e` does", without demanding it. For mutable storage that would leave the read until the name is first used. The new rule fixes the read at the match, and is recorded as an exception to that one.

:::add{key=term.array.mutable kind=term parent=term.array forms="mutable array,mutable arrays"}
# mutable array
An [array][term.array] made by a [mutable array expression][term.expression.array.mutable]. Each of its elements is a [mutable element][term.mutable-storage.element].
:::

:::add{key=term.mutable-storage.element kind=term parent=term.mutable-storage after=term.mutable-storage.field forms="mutable element,mutable elements"}
# mutable element
[Mutable storage][term.mutable-storage] that is an element of a [mutable array][term.array.mutable].
:::

:::add{key=term.expression.array.mutable kind=term parent=term.expression.array forms="mutable array expression,mutable array expressions"}
# mutable array expression
An [array expression][term.expression.array] written after `mutable`: `mutable [ e1; e2 ]`. It makes a [mutable array][term.array.mutable], and has an [effect][term.effect]: it stores the first values.
:::

:::add{key=rule.mutable-array-expression.type kind=rule parent=sec.expressions.arrays keyword=SHALL binds=term.party.implementation
       subject=term.expression.array.mutable outcome=term.type.static}
The implementation SHALL give the [mutable array expression][term.expression.array.mutable] `mutable [ e1; …; en ]` the [static type][term.type.static] that the [array expression][term.expression.array] `[ e1; …; en ]` has.
:::

:::add{key=rule.mutable-array.initial-values kind=rule parent=sec.expressions.arrays keyword=SHALL binds=term.party.implementation
       subject=term.expression.array.mutable}
Where the [value][term.value] of the [mutable array expression][term.expression.array.mutable] `mutable [ e1; …; en ]` is [demanded][term.demand], the implementation SHALL demand `e1` to `en` in that order and make an array of `n` new [mutable elements][term.mutable-storage.element] that hold their values.
:::

:::relate{from=rule.mutable-array.initial-values kind=exception_to to=rule.demand.not-evaluated-for-being-an-element}
:::

:::add{key=rule.mutable-array.not-copied kind=rule parent=sec.expressions.arrays keyword="SHALL NOT" binds=term.party.implementation
       subject=term.array.mutable}
The implementation SHALL NOT make new [mutable storage][term.mutable-storage] for an element of a [mutable array][term.array.mutable] where the array is bound to a name, passed as an argument, captured by a function, made an element of a [value][term.value] or stood for by a [view][term.view]: every use of that array, and of a view of it, reads and assigns the one element.
:::

:::add{key=rule.pattern.variable.takes-value-held kind=rule parent=sec.expressions.mutable-storage keyword=SHALL binds=term.party.implementation
       subject=term.pattern.variable cond=term.mutable-storage}
Where what is matched against the [variable pattern][term.pattern.variable] `x` is [mutable storage][term.mutable-storage], the implementation SHALL make `x` stand for the [value][term.value] that the storage holds when the pattern is matched.
:::

:::relate{from=rule.pattern.variable.takes-value-held kind=exception_to to=rule.pattern.variable.binds}
:::

:::add{key=rule.assignment.mutable-only kind=rule parent=sec.expressions.mutable-storage keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.assignment raises=diag.CCS8020}
A program SHALL NOT write an [assignment][term.expression.assignment] `x <- e` in which the name `x` is not a name of [mutable storage][term.mutable-storage].
:::
