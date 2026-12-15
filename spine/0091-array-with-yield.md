---
key: spine-0091
title: Spine 91: an array written with yield, and the implicit yield
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** an expression may give an element without `yield`. The project owner's words: "No, implicit yield", and then "It can do both". The first draft of this set said the opposite, that an element is always written with `yield` or `->`; its rule `rule.yield.not-implicit` is removed and `rule.yield.implicit` takes its place. I read "It can do both" as: both ways of writing are in the language.

**Decided 2026-12-13:** one body may have both a written yield and an implicit one. The project owner's words: "Yes, both in one body". How an implicit yield is recognised, and which brackets are a comprehension, are proposals in their wording.

The sixty-second set of the expression layer. Set 69 entered `[ for p in s -> e ]`, which gives one element for each turn of one loop. Set 90 entered `yield`. This set joins them, and enters the element given with no `yield`.

```
expression
└─ array expression               [ e1; e2; e3 ]                          (set 60)
   └─ array comprehension
      ├─ [ for p in s -> e ]      one element for each turn               (set 69)
      └─ [ body ]                 one element for each yield reached      (this set)

yield expression                  in seq { body } and in [ body ] alike
├─ yield e, yield! s              written                                 (set 90)
└─ implicit yield                 an expression in element position that is not of the unit type   (decided)
                                  both in one body (decided)
```

Where each entry comes from: `expressions.md`, "Array Expressions", the item on computed arrays; `computation-expressions.md` §4.5; sets 60, 69 and 90.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Which brackets are an array comprehension? | Those whose body holds a yield expression, a loop, or a conditional with no `else` | `rule.array-comprehension.which-brackets` |
| May `yield` be written in brackets? | Yes | `rule.array-comprehension.yield-allowed` |
| What type has `[ body ]`? | `array<T>`, where `seq { body }` has the type `seq<T>` | `rule.array-comprehension.yield-type` |
| What does it make? | The array of the elements that one iteration of `seq { body }` gives, in order, taken to its end | `rule.array-comprehension.yield-is-array-expression` |
| What is an element position? | The body; and, of an expression in element position, each part of a sequential expression, the body of a loop, each branch of a conditional, each arm of a match, and the body of a definition | `term.element-position` |
| What does an expression in element position give? | An element, where its type is not `unit`: it is read as `yield e`. Where its type is `unit`, it is evaluated and gives none | `rule.yield.implicit` (decided) |
| May one body have both a written and an implicit yield? | Yes | `rule.yield.implicit.with-written` (decided) |

**In a program.**

| Written | Gives |
|---|---|
| `[ for x in [1; 2; 3] do x * 2 ]` | `[2; 4; 6]` (decided) |
| `[ for x in [1; 2; 3] do yield x * 2 ]` | `[2; 4; 6]` |
| `[ for x in [1; 2; 3; 4] do if x % 2 = 0 then x ]` | `[2; 4]` |
| `[ for x in [1; 2] do for y in [10; 20] do x + y ]` | `[11; 21; 12; 22]` |
| `[ if verbose then "--verbose" ]` | `["--verbose"]` or `[]` |
| `seq { 1; 2; 3 }` | a sequence of `1`, `2`, `3` |
| `[ for x in xs do log x; x * 2 ]`, on two lines of the loop body, where `log x` has the type `unit` | `log x` is evaluated for each `x`, and `x * 2` is the element |
| `[ for x in xs do log x ]` | an empty array. The loop is evaluated for its effects |
| `[ yield 0; for x in [1; 2] do x ]` | `[0; 1; 2]` (decided) |
| `[ 1; 2; 3 ]` | an array expression, as before (set 60) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| An array comprehension is evaluated once, and an iteration of a sequence each time | an array is a value (set 29); set 90 |
| `if c then e` gives an element or none | the conditional has the branch `()` (set 30); `e` is in element position and is read as `yield e`, of the unit type (set 90) |
| A branch of a conditional with an `else` gives the same either way | each branch is in element position |
| The argument of a function, an operand, and the defining expression of a `let` are not element positions, so they give no element | `term.element-position` |
| Every implicit yield of one body has one type | it is read as `yield e` (`rule.yield.type`, set 90) |
| `[ e1; e2 ]` gives the same read as an array expression or with implicit yields, where no element is of the unit type | set 60 and `rule.yield.implicit` |
| The `e` of a yield waits until its element is first needed, unless it reads mutable storage or is not pure | the comprehension is an array expression (the decision on set 69) |
| Making the array ends only where `body` does. `[ while true do 1 ]` does not | sets 41 and 90 |

**Six calls I made.**

1. **One body may have both a written and an implicit yield.** This was the question of the set, and the answer was yes.
2. **An implicit yield is recognised by position and type.** It is an expression in element position whose type is not `unit`. No other fact about the expression is used.
3. **Brackets are a comprehension where the body holds a yield expression, a loop or a conditional with no `else`,** outside any function and any inner brackets. Otherwise they are the array expression of set 60. The two differ only for an element of the unit type: `[ (); () ]` stays an array of two.
4. **The form with `yield` is in the language.** The text written for Clef names `[ for ... do yield ... ]`, `if cond then yield e`, `yield! xs` and `while` in brackets.
5. **It is one term with two written forms,** not a second term. Set 69's term is widened.
6. **Its meaning is given through the sequence expression,** so the two cannot differ.

**Left to later sets.**

- `for p in s -> e` in a sequence expression, `seq { for x in xs -> e }`, which an inherited section writes.
- A match with an arm of the unit type in brackets that hold no loop and no `yield`.
- An expression in element position whose type is not yet known where it is read.
- How much room an array of this form is given when its length is not known before it is made: the chapter's "ambient arena inference".

**Found in the chapters, not resolved.**

- **`computation-expressions.md` §4.5 makes the implicit yield opt-in:** "Implicit yielding of bare expressions is **opt-in** per builder module via `ceImplicitYield`". It says nothing separate for brackets or for `seq`. By the decision above, both have it with nothing to opt into.
- **The same section has written and implicit yields in one body.** Its order of reading puts "Explicit CE keywords (`yield`, `yield!`, …)" third and "Implicit `yield`" fifth, for "Any remaining bare expression `e` whose inferred NTU type `T` is neither `unit` nor unknown".
- **No chapter writes the bracket form with `yield`.** `[ for ... do yield ... ]` is named once, with the dots. I searched every chapter for `[ for` and `[| for`.

:::add{key=term.element-position kind=term parent=sec.expressions.sequences forms="element position,element positions"}
# element position
A place in the body of a [sequence expression][term.expression.sequence] or of an [array comprehension][term.expression.array.comprehension]. The body is in element position. Where an expression is in element position, so is each part of it that is a part of a [sequential expression][term.expression.sequential], the body of a [loop][term.expression.loop], a branch of a [conditional expression][term.expression.conditional], an arm of a [match expression][term.expression.match], or the body of a [definition expression][term.expression.definition]. No other place is one.
:::

:::add{key=term.expression.yield.implicit kind=term parent=term.expression.yield forms="implicit yield,implicit yields"}
# implicit yield
An [expression][term.expression] that gives an element without being written with `yield`: one in [element position][term.element-position] whose type is not the unit type.
:::

:::add{key=rule.array-comprehension.which-brackets kind=rule parent=sec.expressions.arrays keyword=SHALL binds=term.party.implementation
       subject=term.expression.array.comprehension}
The implementation SHALL read brackets `[ body ]` as an [array comprehension][term.expression.array.comprehension] where `body` holds, outside any function and any inner brackets, a [yield expression][term.expression.yield], a [loop][term.expression.loop], or a [conditional expression][term.expression.conditional] with no `else` branch.
:::

:::add{key=rule.array-comprehension.yield-allowed kind=rule parent=sec.expressions.arrays keyword=MAY binds=term.party.program
       subject=term.expression.array.comprehension}
A program MAY write [yield expressions][term.expression.yield] in the body of an [array comprehension][term.expression.array.comprehension] `[ body ]`.
:::

:::relate{from=rule.array-comprehension.yield-allowed kind=exception_to to=rule.yield.only-in-sequence-expression}
:::

:::add{key=rule.array-comprehension.yield-type kind=rule parent=sec.expressions.arrays keyword=SHALL binds=term.party.implementation
       subject=term.expression.array.comprehension outcome=term.type.static}
The implementation SHALL give the [array comprehension][term.expression.array.comprehension] `[ body ]` the [static type][term.type.static] `array<T>`, where `seq<T>` is the static type of the [sequence expression][term.expression.sequence] `seq { body }`.
:::

:::add{key=rule.array-comprehension.yield-is-array-expression kind=rule parent=sec.expressions.arrays keyword=SHALL binds=term.party.implementation
       subject=term.expression.array.comprehension outcome=term.expression.array}
Where the [value][term.value] of the [array comprehension][term.expression.array.comprehension] `[ body ]` is [demanded][term.demand], the implementation SHALL go through `body` as one [iteration][term.sequence.iteration] of `seq { body }` does, to its end, and treat the comprehension as the [array expression][term.expression.array] `[ e1; …; en ]` of the elements that iteration gives, in order.
:::

:::add{key=rule.yield.implicit kind=rule parent=sec.expressions.sequences keyword=SHALL binds=term.party.implementation
       subject=term.expression.yield.implicit outcome=term.expression.yield}
The implementation SHALL treat an [expression][term.expression] `e` that is in [element position][term.element-position], has no part in element position, and has a [static type][term.type.static] other than the [unit type][term.type.static.unit], as the [yield expression][term.expression.yield] `yield e`: it is an [implicit yield][term.expression.yield.implicit].
:::

:::add{key=rule.yield.implicit.with-written kind=rule parent=sec.expressions.sequences keyword=MAY binds=term.party.program
       subject=term.expression.yield.implicit}
A program MAY write, in one body, both [yield expressions][term.expression.yield] written with `yield` and [implicit yields][term.expression.yield.implicit].
:::
