---
key: spine-0090
title: Spine 90: sequence expressions
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** each iteration of a sequence evaluates its body again. The project owner's words: "Yes, evaluated again". The other calls in this set are proposals in their wording.

The sixty-first set of the expression layer. Set 69 entered the array comprehension and left `seq { … }` and `yield` for later. A chapter written for Clef, `seq-representation.md`, is about nothing else. This set enters what a program writes and what it means; how a sequence is stored is for the representation layer.

```
seq { body }                    a sequence expression. Its value is a sequence, of the type seq<T>
├─ yield e                      gives e as the next element
├─ yield! s                     gives every element of s, in order
└─ anything else in body        evaluated as it is anywhere, in order

a sequence
├─ made                         nothing of body is evaluated
├─ an iteration                 body is evaluated from its start, as far as the element asked for
└─ a second iteration           body is evaluated from its start again (decided)
```

Where each entry comes from: `seq-representation.md` §1, §6, §8 and §9; sets 31, 40 and 41 for what a body is made of; set 65 for the for loop.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What type has `seq { body }`? | `seq<T>`, where `T` is the type every `yield` in it gives | `rule.sequence-expression.type` |
| What type has `yield e`? | `unit`. Every `yield e` of one sequence expression has an `e` of one type `T`; every `yield! s` has an `s` that is a sequence or an enumerable of `T` | `rule.yield.type` |
| Where may `yield` be written? | In the body of a sequence expression | `rule.yield.only-in-sequence-expression` |
| What is evaluated when the sequence is made? | Nothing of the body | `rule.sequence-expression.deferred` |
| What are its elements? | The value of `e` each time a `yield e` is reached, in order, as the body is evaluated from its start | `rule.sequence.iteration.elements` |
| How far is the body evaluated? | As far as the `yield` that gives the element asked for. It goes on from there for the next | `rule.sequence.iteration.on-demand` |
| What does a second iteration do? | It evaluates the body from its start again, sharing nothing with the first | `rule.sequence.iteration.independent` (decided) |
| What does `yield! s` do? | It evaluates `s` once and gives each of its elements, then goes on | `rule.yield.delegation` |
| What does a for loop over a sequence do? | One iteration: its body once for each element, in order | `rule.for.sequence` |

**In a program.**

```
let triangular count = seq {
    let mutable sum = 0
    let mutable i = 1
    while i <= count do
        sum <- sum + i
        yield sum
        i <- i + 1
}

let s = triangular 3
```

| Written | Gives |
|---|---|
| `let s = triangular 3` | a sequence. No part of the body has been evaluated |
| `for x in s do …` | the loop body for `1`, then `3`, then `6` |
| the same loop, a second time | `1`, `3`, `6` again: `sum` and `i` start over (decided) |
| a loop that takes one element and is not continued | `sum <- sum + i` is evaluated once, and `i <- i + 1` not at all |
| `seq { yield 1; yield! triangular 2; yield 9 }` | `1`, `1`, `3`, `9` |
| `seq { yield 1; yield "a" }` | refused: two types |
| `yield 1`, outside a sequence expression | refused |
| `seq { () }` | a sequence with no elements |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Making a sequence has no effect, whatever its body does | `rule.sequence-expression.deferred` |
| An effect in the body happens once in each iteration that reaches it | `rule.sequence.iteration.independent` |
| Mutable storage defined in the body is new in each iteration; mutable storage defined outside it is the same in all | the same rule, and set 40 |
| A sequence may have no last element | a `while true do` in its body. A for loop over it does not end |
| The element after a `yield` costs what the body does between the two | `rule.sequence.iteration.on-demand` |

**Six calls I made.**

1. **Each iteration evaluates the body again.** This was the question of the set, and the answer was yes. Everywhere else in the spine an expression is evaluated once and its value kept (`rule.demand.evaluated-once`, set 29), so this rule is entered as an exception to that one.
2. **"Sequence expression", "sequence" and "iteration" are the terms.** The chapter says "enumeration" for the last; the spine already uses that word for a type (set 57).
3. **A sequence is not an enumerable.** A cons pattern does not separate one, so the for loop gets its own rule here. Set 65 found that the chapter's list for a for loop includes `seq<'T>`.
4. **`yield! s` takes a sequence or an enumerable.** The chapter says "input" and "its iterator".
5. **`yield` outside a sequence expression is refused.** The array forms with `yield` (set 69) and computation expressions are not entered; each will be an exception to this rule when it is.
6. **A for loop passes over an element its pattern does not match,** as set 65 has it for an enumerable.

**Left to later sets.**

- `seq { a .. b }`, and a range as a sequence. *Settled 2026-12-14 by set 183 (`seq { a .. b }` and `seq { a .. s .. b }` allowed as lazy sequence range expressions).*
- The functions on a sequence (`Seq.map` and the rest), and turning one into an array or a list. *Core twelve `Seq.*` operations settled 2026-12-14 by set 157; materialization (`toArray`/`toList`) still open.*
- `[ for … do yield … ]`, `if c then yield e` in brackets, and computation expressions.
- Whether a sequence may be compared, or written in a contract.
- How a sequence is stored, and how long it lives: `seq-representation.md` §2 to §7.

**Found in the chapters, not resolved.**

- **The chapter's examples are marked `fsharp`.** Its rules are stated for the compiler's parts by name ("Baker SHALL establish …", "Alex SHALL pull …"); §9 says its examples "state required behavior, not completed test results".
- **The source rule for iterations is in §8 item 3 and §9.3:** "Each enumeration SHALL have independent iteration state", and "A no-yield effectful body still executes once per enumeration".

:::add{key=sec.expressions.sequences kind=section parent=ch.expressions after=sec.expressions.boolean}
# Sequences
Values whose elements are computed as they are asked for, and the expression that makes one.
:::

:::add{key=term.sequence kind=term parent=sec.expressions.sequences forms="sequence,sequences"}
# sequence
A [value][term.value] of a type `seq<T>`: elements of the type `T`, in an order, each computed when it is asked for.
:::

:::add{key=term.sequence.iteration kind=term parent=term.sequence forms="iteration,iterations"}
# iteration
One going through a [sequence][term.sequence], from its first element onward. It need not reach a last element.
:::

:::add{key=term.expression.sequence kind=term parent=term.expression forms="sequence expression,sequence expressions"}
# sequence expression
An [expression][term.expression] that makes a [sequence][term.sequence]: `seq { body }`. The body is an expression, and the elements are what its [yield expressions][term.expression.yield] give.
:::

:::add{key=term.expression.yield kind=term parent=term.expression after=term.expression.sequence forms="yield expression,yield expressions"}
# yield expression
An [expression][term.expression] in the body of a [sequence expression][term.expression.sequence] that gives elements to the [sequence][term.sequence]: `yield e` gives one, and `yield! s` gives every element of `s`.
:::

:::add{key=diag.yield.outside-sequence-expression kind=diagnostic parent=sec.expressions.sequences code=CLEF4051}
# yield outside a sequence expression
A yield expression is written where no sequence expression encloses it.
:::

:::add{key=rule.sequence-expression.type kind=rule parent=sec.expressions.sequences keyword=SHALL binds=term.party.implementation
       subject=term.expression.sequence outcome=term.type.static}
The implementation SHALL give the [sequence expression][term.expression.sequence] `seq { body }` the [static type][term.type.static] `seq<T>`, where `T` is the static type of the elements that the [yield expressions][term.expression.yield] of `body` give.
:::

:::add{key=rule.yield.type kind=rule parent=sec.expressions.sequences keyword=SHALL binds=term.party.implementation
       subject=term.expression.yield outcome=term.type.static.unit}
In the body of one [sequence expression][term.expression.sequence], the `e` of every `yield e` is required to have one [static type][term.type.static] `T`, and the `s` of every `yield! s` is required to be a [sequence][term.sequence] or an [enumerable][term.enumerable] whose elements have the type `T`; the implementation SHALL give each [yield expression][term.expression.yield] the [unit type][term.type.static.unit].
:::

:::add{key=rule.yield.only-in-sequence-expression kind=rule parent=sec.expressions.sequences keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.yield raises=diag.yield.outside-sequence-expression}
A program SHALL NOT write a [yield expression][term.expression.yield] anywhere but in the body of a [sequence expression][term.expression.sequence].
:::

:::add{key=rule.sequence-expression.deferred kind=rule parent=sec.expressions.sequences keyword="SHALL NOT" binds=term.party.implementation
       subject=term.expression.sequence}
Where the [value][term.value] of the [sequence expression][term.expression.sequence] `seq { body }` is [demanded][term.demand], the implementation SHALL NOT demand `body` or any part of it.
:::

:::add{key=rule.sequence.iteration.elements kind=rule parent=sec.expressions.sequences keyword=SHALL binds=term.party.implementation
       subject=term.sequence.iteration}
In an [iteration][term.sequence.iteration] of the [sequence][term.sequence] that `seq { body }` gives, the implementation SHALL [demand][term.demand] `body` from its start, and give as the elements, in order, the [value][term.value] of `e` each time a [yield expression][term.expression.yield] `yield e` is demanded.
:::

:::add{key=rule.sequence.iteration.on-demand kind=rule parent=sec.expressions.sequences keyword="SHALL NOT" binds=term.party.implementation
       subject=term.sequence.iteration}
In an [iteration][term.sequence.iteration], the implementation SHALL NOT [demand][term.demand] more of the body than reaches the [yield expression][term.expression.yield] that gives the element asked for; for the next element it goes on from that place.
:::

:::add{key=rule.sequence.iteration.independent kind=rule parent=sec.expressions.sequences keyword=SHALL binds=term.party.implementation
       subject=term.sequence.iteration}
The implementation SHALL begin each [iteration][term.sequence.iteration] of a [sequence][term.sequence] at the start of the body, with nothing kept from another iteration: every [expression][term.expression] of the body is evaluated again, and [mutable storage][term.mutable-storage] defined in the body is new.
:::

:::relate{from=rule.sequence.iteration.independent kind=exception_to to=rule.demand.evaluated-once}
:::

:::add{key=rule.yield.delegation kind=rule parent=sec.expressions.sequences keyword=SHALL binds=term.party.implementation
       subject=term.expression.yield}
Where the [yield expression][term.expression.yield] `yield! s` is [demanded][term.demand], the implementation SHALL demand `s` once, and give each element of `s`, in order, as an element of the [sequence][term.sequence], before it goes on with the body.
:::

:::add{key=rule.for.sequence kind=rule parent=sec.expressions.sequences keyword=SHALL binds=term.party.implementation
       subject=term.expression.loop.for cond=term.sequence}
Where `s` is a [sequence][term.sequence], the implementation SHALL treat the [for loop][term.expression.loop.for] `for p in s do body` as one [iteration][term.sequence.iteration] of `s` that [demands][term.demand] `body` once for each element that the [pattern][term.pattern] `p` matches, in order.
:::
