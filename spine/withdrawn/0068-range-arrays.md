---
key: spine-0068
title: Spine 68: a range with a step, and an array made from a range
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Withdrawn 2026-12-13.** The project owner's words: "Actually maybe lets scrap that completely for now. Just ignore `..` outside an indexer". The whole set is set aside: the range that is a function, the range with a step, and the array made from a range. The file is kept in `withdrawn/`, where the checks do not read it, so none of its entries is in the spine. The two decisions recorded below are withdrawn with it. The number 68 is free.

**Decided 2026-12-13:** a range written on its own is a function. The project owner's words, in two messages: "it creates a partial application slice right?" and "it would create a function". So `let r = 1 .. 3` makes a function, and `r a` is the slice `a.[1..3]`. The set was drafted with a range that has no meaning on its own. A term and three rules are added. The rest of the set was not asked about and is treated as accepted.

**Decided 2026-12-13:** the function of a range takes an array or a view. The set was drafted with an array only. Its type is now written with a closed-set constraint, which set 27 entered: `'C -> View<'T>`, where `'C : (array<'T> | View<'T>)`.

The fortieth set of the expression layer. Set 41 entered the range `a .. b` for a for loop, and left two things: a range with a step, and a range written in an array. This set enters both.

```
range                        a .. b              the integers from a to b, going up     (set 41)
└─ stepped range             a .. s .. b         a, a + s, a + 2s, … as far as b

expression
└─ array expression          [ e1; e2 ]                                                 (set 60)
   └─ range array expression [ a .. b ]          [ a .. s .. b ]

a range is written in three places:
   for i in a .. b do body        (set 41)       for i in a .. s .. b do body
   [ a .. b ]                                    [ a .. s .. b ]
   e.[a..b]                       (set 67: the two bounds of a slice; no step)

anywhere else it is an expression:
└─ range expression          a .. b              a function: a slice that has not yet been given its array
                             let r = 1 .. 3      r a   is   a.[1..3]
```

Where each entry comes from: `expressions.md`, "Array Expressions", the item on computed arrays; sets 41, 60 and 67.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is `a .. s .. b`? | The integers `a`, `a + s`, `a + 2s` and so on. Where `s` is greater than 0, those not greater than `b`; where `s` is less than 0, those not less than `b` | `term.range.stepped` |
| For which steps does it give anything? | A step that is not zero | `term.range.stepped`: it is partial |
| What type must the step have? | The type of the bounds | `rule.range.step-type` (`CCS8003`) |
| How is the obligation about the step enforced? | Backstopped | `rule.range.step-backstopped` |
| What type has `[ a .. b ]`? | `array<T>`, where `T` is the type of the bounds | `rule.range-array.type` |
| What does it make? | An array whose elements are the integers of the range, in their order | `rule.range-array.makes` |
| What does `for i in a .. s .. b do body` do? | It evaluates `a`, `s` and `b` once, and then `body` once for each integer of the range, in their order | `rule.for.stepped-range.demand` |
| What is `a .. b` written on its own? | A function. It is the slice with its two bounds given and its array not yet given: `(fun lo hi xs -> xs.[lo..hi]) a b` | `rule.range-expression.is-partial-application` |
| What type has it? | `'C -> View<'T>`, where `'C : (array<'T> \| View<'T>)` | `rule.range-expression.type` |
| Where is the obligation of the slice taken? | At each application of the function to an array or a view | `rule.range-expression.obligation-at-application` |

**In a program.**

| Written | Gives |
|---|---|
| `[ 1 .. 4 ]` | `[1; 2; 3; 4]` |
| `[ 4 .. 1 ]` | `[]` |
| `[ 1 .. 2 .. 8 ]` | `[1; 3; 5; 7]` |
| `[ 8 .. -2 .. 1 ]` | `[8; 6; 4; 2]` |
| `[ 1 .. -1 .. 8 ]` | `[]`: 1 is already less than 8 |
| `[ 1 .. 0 .. 8 ]` | refused or stopped: the step is zero |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| The elements of a range array are values, not expressions that wait | `rule.range-array.makes`: they are the integers themselves |
| `mutable [ 1 .. 4 ]` is a mutable array of four elements | set 61: a mutable array expression is an array expression written after `mutable` |
| A range array of a type with a measure has elements with that measure: `[ 1<m> .. 3<m> ]` | set 41: the bounds have one integer type |
| A for loop over a stepped range ends by its form | the bounds and the step are evaluated once, and `i` cannot be assigned |
| `1 .. 10` alone has no obligation. `r a` has the obligation that place 10 is inside `a` | `rule.range-expression.obligation-at-application`, and set 67 |
| The bounds are bound as arguments are. A bound that reads mutable storage is read where the range is written; one that is pure and reads none is evaluated when first needed, and once | sets 29, 36, 63 and 64 |
| `r a` where the second bound is less than the first is an empty view of `a` | set 67 |
| Two range expressions are not compared, and `for i in r do …` is refused where `r` is a name | set 48: a function is not compared. Set 41: a for loop goes over a range that is written there |
| `[ 1 .. 3 ]` is the array `[1; 2; 3]`, and not an array of one function | the three places come first |

**Calls I made.**

1. **A range is not a value of its own.** This was the question of the set, and the answer was that it is a function.
1a. **The function takes an array.** This was the second question of the set, and the answer was an array or a view.
1b. **The rule says "partial application" literally:** `a .. b` is `(fun lo hi xs -> xs.[lo..hi]) a b`. Set 36 then says when the bounds are evaluated, with no rule here.
1c. **Only `a .. b` is a function.** A range with a step is not, because a slice takes no step. `1 ..`, `.. 5` and `*` on their own are not entered.
2. **A step that goes the wrong way gives no integers.** `[ 1 .. -1 .. 8 ]` is `[]`, and is not refused. The chapter's count for it is 0.
3. **A step of zero is refused or stopped, backstopped,** as division by zero is. The chapter names the same obligation for both.
4. **"Stepped range" and "range array expression" are terms.** The chapter says "computed array expressions" for these and for `[ for … -> … ]` together.
5. **The elements of a range array are evaluated when it is made.** There is nothing to wait for: each is an integer.

**Left to later sets.**

- `[ for x in xs -> e ]` and `[ for … do yield … ]`, which make an array by a loop.
- A range of a type that is not an integer type.
- **A range function passed to another function.** Inside `let apply f a = f a` it is not known that `f` has an obligation. The type of a function does not say. This is the gap that sets 63 and 64 have for reads and effects.
- How a range expression is told from the three places in the grammar, and whether `[ (1 .. 3) ]` is an array of one function.
- `invariant` on a for loop over a stepped range.

**Found in the chapters, not resolved.**

- **The chapter's section on ranges is inherited.** "Range Expressions" gives `{ e1 .. e2 }` and `seq { e1 .. e2 }` as expressions that make a `seq`, by an operator `(..)`. The text written for Clef has a range in an array, in a for loop and in a slice, and nowhere else. No chapter has a range that is a function, or a slice that has not been given its array: I searched for a range or slice type and for "partial application" near either.
- The count of elements for a stepped range is given by a formula with a division, `(hi - lo) / step + 1`. It does not say that the division is the one that rounds toward zero. For the cases it is used in, both operands have the same sign, so the two divisions agree.

:::add{key=term.range.stepped kind=term parent=term.range forms="stepped range,stepped ranges"}
# stepped range
A [range][term.range] with a step: `a .. s .. b`. It is the integers `a`, `a + s`, `a + 2s` and so on: where `s` is greater than 0, those that are not greater than `b`, and where `s` is less than 0, those that are not less than `b`. It is [partial][term.partial]: it gives them where `s` is not zero.
:::

:::add{key=term.expression.array.range kind=term parent=term.expression.array forms="range array expression,range array expressions"}
# range array expression
An [array expression][term.expression.array] whose elements are the integers of a [range][term.range]: `[ a .. b ]`, `[ a .. s .. b ]`.
:::

:::add{key=term.expression.range kind=term parent=term.expression forms="range expression,range expressions"}
# range expression
An [expression][term.expression] that is a [range][term.range] written on its own, and not in a [for loop][term.expression.loop.for], an [array expression][term.expression.array] or a [slice expression][term.expression.slice]: `a .. b`. Its [value][term.value] is a function that gives the slice from `a` to `b` of the [array][term.array] or [view][term.view] it is applied to.
:::

:::add{key=rule.range-expression.is-partial-application kind=rule parent=sec.expressions.arrays keyword=SHALL binds=term.party.implementation
       subject=term.expression.range outcome=term.expression.application}
The implementation SHALL treat the [range expression][term.expression.range] `a .. b` as the [application][term.expression.application] `(fun lo hi xs -> xs.[lo..hi]) a b`, where `lo`, `hi` and `xs` are names the program cannot write.
:::

:::add{key=rule.range-expression.type kind=rule parent=sec.expressions.arrays keyword=SHALL binds=term.party.implementation
       subject=term.expression.range outcome=term.type.static.function}
The implementation SHALL give the [range expression][term.expression.range] `a .. b` the [function type][term.type.static.function] `'C -> View<'T>`, with the [closed-set constraint][term.constraint.closed-set] `'C : (array<'T> | View<'T>)`.
:::

:::add{key=rule.range-expression.obligation-at-application kind=rule parent=sec.expressions.arrays keyword=SHALL binds=term.party.implementation
       subject=term.expression.range outcome=term.obligation}
At each [application][term.expression.application] of the function of a [range expression][term.expression.range] to an [array][term.array] or a [view][term.view], the implementation SHALL take the [obligation][term.obligation] of the [slice expression][term.expression.slice] of that argument from the first bound to the second.
:::

:::add{key=rule.range.step-type kind=rule parent=sec.expressions.loops keyword="SHALL NOT" binds=term.party.program
       subject=term.range.stepped raises=diag.CCS8003}
A program SHALL NOT write a [stepped range][term.range.stepped] whose step does not have the [static type][term.type.static] of its bounds.
:::

:::add{key=rule.range.step-backstopped kind=rule parent=sec.expressions.loops keyword=SHALL binds=term.party.implementation
       subject=term.range.stepped outcome=term.enforcement.hybrid.backstopped}
The implementation SHALL enforce the [obligation][term.obligation] of a [stepped range][term.range.stepped] as [backstopped][term.enforcement.hybrid.backstopped].
:::

:::add{key=rule.range-array.type kind=rule parent=sec.expressions.arrays keyword=SHALL binds=term.party.implementation
       subject=term.expression.array.range outcome=term.type.static}
The implementation SHALL give a [range array expression][term.expression.array.range] the [static type][term.type.static] `array<T>`, where `T` is the static type of the bounds of its [range][term.range].
:::

:::add{key=rule.range-array.makes kind=rule parent=sec.expressions.arrays keyword=SHALL binds=term.party.implementation
       subject=term.expression.array.range outcome=term.array}
Where the [value][term.value] of a [range array expression][term.expression.array.range] is [demanded][term.demand], the implementation SHALL demand the first bound, then the step where one is written, then the second bound, and give an [array][term.array] whose elements are the integers of the [range][term.range], in their order.
:::

:::add{key=rule.for.stepped-range.demand kind=rule parent=sec.expressions.loops keyword=SHALL binds=term.party.implementation
       subject=term.expression.loop.for cond=term.range.stepped}
Where the [value][term.value] of the [for loop][term.expression.loop.for] `for i in a .. s .. b do body` is [demanded][term.demand], the implementation SHALL demand `a`, then `s`, then `b`, once each, then demand `body` once for each integer of the [stepped range][term.range.stepped], in their order, with `i` naming that integer, and then give `()`.
:::
