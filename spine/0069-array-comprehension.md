---
key: spine-0069
title: Spine 69: an array made by a loop
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Changed 2026-12-13 with set 91, following its decision:** the term also covers the form `[ body ]`, whose elements are given by yields, written or implicit.

**Decided 2026-12-13:** an element of an array comprehension waits until it is first needed, unless it reads mutable storage or is not pure. The project owner's words: "It waitst unless it reads mutable storage or is not pure". That is the set as drafted: the comprehension is an array expression, so sets 45, 63 and 64 apply to its elements. The alternative considered was to evaluate every element when the array is made. The rest of the set was not asked about and is treated as accepted.

The forty-first set of the expression layer. Set 60 entered the array expression `[ e1; e2 ]` and left "computed arrays" for later. This set enters the one that is written with a for loop and `->`.

```
expression
└─ array expression          [ e1; e2; e3 ]                                    (set 60)
   ├─ mutable array expression   mutable [ e1; e2 ]                            (set 61)
   └─ array comprehension    [ for p in s -> e ]       one element for each turn of the loop
                             s is what a for loop goes over: a range (set 41) or an enumerable (set 65)
```

Where each entry comes from: `expressions.md`, "Array Expressions", the item on computed arrays; sets 41, 60 and 65.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What type has `[ for p in s -> e ]`? | `array<T>`, where `T` is the type of `e` | `rule.array-comprehension.type` |
| What does it make? | The array `[ e1; …; en ]`, with one element for each time the loop `for p in s do body` would evaluate `body`, in that order. Each element is `e`, with the names of `p` standing for what they would stand for in `body` | `rule.array-comprehension.is-array-expression` |
| When is `s` gone through? | When the array is made | the same rule |

**In a program.**

| Written | Gives |
|---|---|
| `[ for x in [1; 2; 3] -> x * 2 ]` | `[2; 4; 6]` |
| `[ for i in 0 .. 3 -> i * i ]` | `[0; 1; 4; 9]` |
| `[ for (a, b) in [(1, 2); (3, 4)] -> a + b ]` | `[3; 7]` |
| `[ for Some x in [Some 1; None; Some 3] -> x ]` | `[1; 3]` |
| `[ for c in "hi" -> c ]` | `['h'; 'i']`, of type `array<char>` |
| `[ for x in [] -> x ]` | `[]` |
| `mutable [ for i in 0 .. 3 -> 0 ]` | a mutable array of four elements that hold 0 |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `e` is not evaluated because it is an element. `[ for x in xs -> f x ]` evaluates `f x` for an element when that element is first needed, and once | set 45, as for `[ f a; f b ]`. The question of the set |
| An `e` that reads mutable storage, or is not pure, is evaluated when the array is made, in order | sets 63 and 64 |
| `mutable [ for … -> e ]` evaluates every `e` when it is made | set 61: the first values of a mutable array are stored |
| An element that does not match `p` gives no element | set 65: the loop skips it |
| Making the array ends | sets 41 and 65: a range and an enumerable have an end |
| The names of `p` are values, and are not assigned | set 61 |

**Four calls I made.**

1. **An element waits, as in any array expression.** This is the question of the set.
2. **"Array comprehension" is the term.** The chapter says "computed array expressions" and "comprehensions" in one sentence.
3. **The loop may be over a range.** `[ for i in 0 .. 3 -> e ]` has `..` in a for loop, which stays; `[ 0 .. 3 ]` stays withdrawn.
4. **Only the form with `->` is entered.** It gives one element for each turn. The forms with `yield` give any number, and are written as in a computation expression.

**Left to later sets.**

- `[ for … do yield … ]`, `if c then yield e`, `yield! xs` and `while` inside the brackets.
- A loop inside a loop: `[ for x in xs for y in ys -> e ]`.
- `seq { … }`.

**Found in the chapters, not resolved.**

- **The text written for Clef names the forms and gives no rule for what they make.** "Array Expressions" lists `[ for ... -> ... ]` and `[ for ... do yield ... ]` in one item, and says an array whose length is known is given all its room at once.
- **The inherited sections make a list.** "Lists via Sequence Expressions" says `[ cexpr ]` "elaborates to `Seq.toList (seq { cexpr })`". "Array Expressions" says `[ ... ]` is always an array. "Arrays Sequence Expressions" writes `[| … |]`, which "Array Expressions" calls deprecated, with `CCS8520`.
- `[ for` is written three times in the chapters, once each in `expressions.md`, `introduction.md` and `lexical-analysis.md`. I searched every chapter for `[ for` and `[| for`, with and without the space.

:::add{key=term.expression.array.comprehension kind=term parent=term.expression.array forms="array comprehension,array comprehensions"}
# array comprehension
An [array expression][term.expression.array] whose elements are given by a loop: `[ for p in s -> e ]`, where `s` is a [range][term.range] or an [enumerable][term.enumerable] and `p` is a [pattern][term.pattern]. It is also written `[ body ]`, where `body` gives the elements by yield expressions (set 91).
:::

:::add{key=rule.array-comprehension.type kind=rule parent=sec.expressions.arrays keyword=SHALL binds=term.party.implementation
       subject=term.expression.array.comprehension outcome=term.type.static}
The implementation SHALL give the [array comprehension][term.expression.array.comprehension] `[ for p in s -> e ]` the [static type][term.type.static] `array<T>`, where `T` is the static type of `e`.
:::

:::add{key=rule.array-comprehension.is-array-expression kind=rule parent=sec.expressions.arrays keyword=SHALL binds=term.party.implementation
       subject=term.expression.array.comprehension outcome=term.expression.array}
Where the [value][term.value] of the [array comprehension][term.expression.array.comprehension] `[ for p in s -> e ]` is [demanded][term.demand], the implementation SHALL go through `s` as the [for loop][term.expression.loop.for] `for p in s do body` does, and treat the comprehension as the [array expression][term.expression.array] `[ e1; …; en ]` that has one element for each time that loop would demand `body`, in that order, where each element is `e` with the names of `p` standing for what they would stand for in `body` that time.
:::
