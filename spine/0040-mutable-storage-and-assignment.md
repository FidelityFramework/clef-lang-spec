---
key: spine-0040
title: Spine 40: mutable storage and assignment
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-12:** the first value of a mutable variable is evaluated when its definition is evaluated, before the body. Mutable storage always holds a value. The rest of the set was not asked about and is treated as accepted.

The twelfth set of the expression layer. Set 31 defined an effect as storing into mutable storage or exchanging something with what is outside the program, and named no form. This set enters the first forms that have one.

```
mutable storage              something that holds a value that can be replaced
└─ mutable variable          let mutable x = e in body

expression
└─ assignment                x <- e        replaces the value that x holds
```

Where each entry comes from: `expressions.md`, "Value Definition Expressions", "Assignment Expressions", "Evaluating Value References" and "Evaluating Definition Expressions"; `width-inference.md` §2.1.

**What the set says, in order.**

| Question | Answer | Rule |
|---|---|---|
| When is the first value of a mutable variable evaluated? | When its definition is evaluated, before `body` | `rule.mutable-variable.initial-value` |
| What does `x <- e` evaluate? | `e`, and then it replaces the value `x` holds | `rule.assignment.demand` |
| What type must `e` have? | The type of the value `x` holds | `rule.assignment.same-type` (`CCS8003`) |
| What is the type of `x <- e`? | Unit | `rule.assignment.type-is-unit` |
| What does a use of `x` give? | The value `x` holds at the time that use is evaluated | `rule.mutable-storage.read` |
| When are two reads the same value? | Only where it is shown that no assignment to that storage is evaluated between them | `rule.mutable-storage.reads-same-value` |

So mutable storage always holds a value, never an expression waiting to be evaluated.

**What follows from earlier sets, with no rule here.**

| Fact | From |
|---|---|
| An assignment, and the definition of a mutable variable, are not pure, so neither is written in a contract | set 31: each stores into mutable storage (`CCS8480`) |
| `let y = x + 1 in body`, with `x` mutable, reads `x` when the definition is evaluated, and `y` keeps that value | set 63. Changed 2026-12-13 by decision: this row said `x` is read when `y` is first demanded |
| A premise from `if x > 0 then …` is about the value read by the condition. It says something about a later read of `x` only where the two reads are shown to be the same value | set 33 and `rule.mutable-storage.reads-same-value` |

**Five calls I made.**

1. **The first value of a mutable variable is evaluated when the definition is.** This is the question of the set. It is an exception to set 29, where nothing is evaluated for being bound.
2. **An assignment evaluates its right side.** Otherwise `x <- x + 1` would store "the value of `x` plus one, whenever asked", which reads the storage it was stored in.
3. **Defining a mutable variable has an effect.** It stores the first value. That is why the chapter's ban on a `mutable` binding in a contract needs no rule of its own.
4. **"Mutable storage" is the root, and a mutable variable is the first kind.** A mutable field and an element of a mutable array come with records and arrays, as further kinds.
5. **The rule about two reads is stated for values.** Set 33 made a premise a statement about a value. So nothing is "invalidated"; what has to be shown is that a later read gives the same value.

**Exceptions, recorded.** `rule.mutable-variable.initial-value` is an exception to `rule.demand.not-evaluated-for-being-bound`. `rule.mutable-storage.read` is an exception to `rule.demand.evaluated-once`.

**Left to later sets.**

- A mutable field and an element of a mutable array.
- An assignment whose left side is not mutable storage, and writing through read-only access. With access kinds (`CCS8020` to `CCS8022`). *Settled 2026-12-14 by set 145.*
- A function that uses a mutable variable from around it. *Settled 2026-12-15 by set 217 (direct capture by shared storage cell, governed by the four-point escape lattice).*
- Loops, which need assignment to do anything.
- Device registers, where a read is an effect. *Settled 2026-12-14 by set 155 (`mutable volatile`).*

**Found in the chapters, not resolved.**

- **No chapter says when the first value of a mutable variable is evaluated, or that an assignment evaluates its right side.**
- "Assignment Expressions" (lines 1752 to 1827) has no requirement keyword and is inherited: property setters, `byref`, `<-stobj`, and an example with `new(v) = { x = v }` and `val mutable x : int`, which are members of a class.
- What a read gives is stated in two places, lines 2578 to 2580 and 2695 to 2706. The second has the only requirement keywords, on an implementation that reads early.
- `width-inference.md` §2.1 states the rule about a write between two reads for integer ranges only.

:::add{key=sec.expressions.mutable-storage kind=section parent=ch.expressions after=sec.expressions.function-definitions}
# Mutable storage and assignment
Storage whose value can be replaced, and the expression that replaces it.
:::

:::add{key=term.mutable-storage kind=term parent=sec.expressions.mutable-storage forms="mutable storage"}
# mutable storage
Something that holds a [value][term.value] that can be replaced. It always holds a value.
:::

:::add{key=term.mutable-storage.variable kind=term parent=term.mutable-storage forms="mutable variable,mutable variables"}
# mutable variable
[Mutable storage][term.mutable-storage] with a name, made by `let mutable x = e in body`. Within `body`, a use of `x` reads it. Defining one has an [effect][term.effect]: it stores the first value.
:::

:::add{key=term.expression.assignment kind=term parent=term.expression after=term.expression.application forms="assignment,assignments"}
# assignment
An [expression][term.expression] that replaces the [value][term.value] that [mutable storage][term.mutable-storage] holds: `x <- e`. It has an [effect][term.effect].
:::

:::add{key=rule.mutable-variable.initial-value kind=rule parent=sec.expressions.mutable-storage keyword=SHALL binds=term.party.implementation
       subject=term.mutable-storage.variable}
Where the [value][term.value] of `let mutable x = e in body` is [demanded][term.demand], the implementation SHALL demand `e`, make the [mutable variable][term.mutable-storage.variable] `x` hold its value, and then demand `body`.
:::

:::relate{from=rule.mutable-variable.initial-value kind=exception_to to=rule.demand.not-evaluated-for-being-bound}
:::

:::add{key=rule.assignment.demand kind=rule parent=sec.expressions.mutable-storage keyword=SHALL binds=term.party.implementation
       subject=term.expression.assignment}
Where the [value][term.value] of the [assignment][term.expression.assignment] `x <- e` is [demanded][term.demand], the implementation SHALL demand `e`, and then make `x` hold its value in place of the value it held.
:::

:::add{key=rule.assignment.same-type kind=rule parent=sec.expressions.mutable-storage keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.assignment raises=diag.CCS8003}
A program SHALL NOT write an [assignment][term.expression.assignment] `x <- e` in which the [static type][term.type.static] of `e` is not the type of the value that `x` holds.
:::

:::add{key=rule.assignment.type-is-unit kind=rule parent=sec.expressions.mutable-storage keyword=SHALL binds=term.party.implementation
       subject=term.expression.assignment outcome=term.type.static.unit}
The implementation SHALL give an [assignment][term.expression.assignment] the [unit type][term.type.static.unit].
:::

:::add{key=rule.mutable-storage.read kind=rule parent=sec.expressions.mutable-storage keyword=SHALL binds=term.party.implementation
       subject=term.mutable-storage}
Each time a use of [mutable storage][term.mutable-storage] is evaluated, the implementation SHALL give the [value][term.value] that the storage holds at that time.
:::

:::relate{from=rule.mutable-storage.read kind=exception_to to=rule.demand.evaluated-once}
:::

:::add{key=rule.mutable-storage.reads-same-value kind=rule parent=sec.expressions.mutable-storage keyword="SHALL NOT" binds=term.party.implementation
       subject=term.mutable-storage outcome=term.premise}
The implementation SHALL NOT take two reads of [mutable storage][term.mutable-storage] to give the same [value][term.value] unless it has shown that no [assignment][term.expression.assignment] to that storage is evaluated between them.
:::
