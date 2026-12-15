---
key: spine-0038
title: Spine 38: require, ensure and decreases at the head of a function
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-12:** accepted as drafted: `ensure` and `decreases` as constructs; each clause an obligation in one place and a premise in another; all five erased clauses proof-only; the `require` obligation at the application that supplies every parameter; measures compared across functions defined together.

The tenth set of the expression layer, and the second place where it meets sets 9 to 13. Set 12 entered `require` and where it may stand. This set enters `ensure` and `decreases`, and says what all three ask and what they make known.

```
let f p1 ... pn =
    require r            what an application of f has to establish
    ensure e             what f establishes about its result      (also: ensure fun res -> e)
    decreases d          a measure that is smaller each time f is applied again
    body
```

Where each entry comes from: `erasable-contracts.md` §1, §2 items 1 and 3, §5 item 2; `operation-placement-rfc-draft.md` §5, which makes these clauses proof-only.

**Each clause is an obligation in one place and a premise in another.**

| Clause | Obligation | Premise |
|---|---|---|
| `require r` | At each application of `f` that supplies every parameter: `r` is true of the arguments | In `body`: `r` is true |
| `ensure e` | At the end of `body`: `e` is true of the value of `body` | At each such application: `e` is true of the arguments and of the value of the application |
| `decreases d` | In `body`: `d` is not negative. At each application, in the bodies of functions defined together with `rec`, of one of them that has a `decreases`: its `d`, for the arguments, is less than the `d` of the function whose body the application is in | none |

All of these obligations are proof-only (set 13): accepted only when proved, and nothing is left in the artifact.

**What follows from earlier sets, with no rule here.**

| Fact | From |
|---|---|
| `r`, `e` and `d` are pure, and total where they stand | sets 31 and 32: each is a contract context (set 11) |
| A partial operation in `r` has its own obligation, proved there | set 32 |
| A recursive function used in a contract has a `decreases` | set 37 |
| The obligation of `ensure` is proved with "`r` is true" among its premises | the premise of `require` is recorded in `body`, and the end of `body` is in `body` |
| An application that supplies fewer arguments than parameters asks nothing | set 36: nothing happens until every parameter has its argument |

**Five calls I made.**

1. **The obligation of `require` is at the application that supplies every parameter.** The same place where set 36 matches the parameter patterns.
2. **One rule makes all five erased clauses proof-only.** `require`, `ensure`, `prove`, `invariant` and `decreases`, the list of set 11. The obligations of `prove` and `invariant` are entered later; the rule is right for them when they are.
3. **With several functions defined together, the measures are compared across them.** Where `f` applies `g`, the measure of `g` for those arguments is less than the measure of `f`. The chapter says "`E_next < E` at every recursive call" and does not say whose `E`.
4. **The measure is an integer here.** "Not negative" and "less than" are words until arithmetic is entered. A tuple compared in order, and a measure by the structure of a value, are later.
5. **No codes for a rejected obligation.** `CCS8482`, `CCS8483` and `CCS8487` belong with how a rejected obligation is reported, as noted in set 34.

**Left to later sets.**

- `prove`, a named lemma, a named `require` predicate, and `invariant`.
- `ensure` on a function that changes storage, and `Contract.old`.
- `require` and `ensure` on a `val` with no body, where `ensure` is a premise with no obligation behind it.
- That a recursive function whose `decreases` obligations are proved ends. It needs the other two ways of failing to be total as well.
- A loop, which has `invariant` and `decreases`.
- The codes for a rejected obligation.

**Found in the chapters, not resolved.**

- What `require` and `ensure` mean is given in a table cell each: "Caller obligation; body premise" and "Body postcondition; caller premise". Nothing says at which application, or that the one is proved under the other.
- The form `ensure fun r -> P` is described as binding "the return value via standard Clef lambda syntax". A bare `ensure P` is "permitted when the postcondition does not reference the return value".
- `decreases` is described as a "well-founded non-negative termination measure". "Well-founded" is not defined.

:::add{key=kw.ensure kind=construct parent=ch.erasable-contracts}
# ensure
States what a function establishes about its result. Written `ensure e`, or `ensure fun res -> e` where `e` speaks of the result.
:::

:::add{key=kw.decreases kind=construct parent=ch.erasable-contracts}
# decreases
States a measure that is smaller each time a recursive function is applied again.
:::

:::add{key=rule.ensure.in-function-preamble kind=rule parent=kw.ensure keyword=MAY binds=term.party.program
       subject=kw.ensure outcome=term.position.preamble.function}
An `ensure` clause MAY appear in a [function preamble][term.position.preamble.function].
:::

:::add{key=rule.decreases.in-function-preamble kind=rule parent=kw.decreases keyword=MAY binds=term.party.program
       subject=kw.decreases outcome=term.position.preamble.function}
A `decreases` clause MAY appear in a [function preamble][term.position.preamble.function].
:::

:::add{key=rule.contracts.erased-clauses-proof-only kind=rule parent=ch.erasable-contracts keyword=SHALL binds=term.party.implementation
       subject=term.context.contract.erased outcome=term.enforcement.static.proof-only}
The implementation SHALL enforce each [obligation][term.obligation] of a `require`, `ensure`, `prove`, `invariant` or `decreases` clause as [proof-only][term.enforcement.static.proof-only].
:::

:::add{key=rule.require.obligation kind=rule parent=kw.require keyword=SHALL binds=term.party.implementation
       subject=kw.require outcome=term.obligation}
At each [application][term.expression.application] that supplies every parameter of a function that has a `require` clause, the implementation SHALL take the [obligation][term.obligation] that the [value][term.value] of the `require` expression is `true` for the arguments.
:::

:::add{key=rule.require.premise kind=rule parent=kw.require keyword=SHALL binds=term.party.implementation
       subject=kw.require outcome=term.premise}
In the body of a function that has a `require` clause, the implementation SHALL record as a [premise][term.premise] that the [value][term.value] of the `require` expression is `true`.
:::

:::add{key=rule.ensure.obligation kind=rule parent=kw.ensure keyword=SHALL binds=term.party.implementation
       subject=kw.ensure outcome=term.obligation}
For a function that has an `ensure` clause, the implementation SHALL take the [obligation][term.obligation], at the end of its body, that the [value][term.value] of the `ensure` expression is `true` for the value of the body.
:::

:::add{key=rule.ensure.premise kind=rule parent=kw.ensure keyword=SHALL binds=term.party.implementation
       subject=kw.ensure outcome=term.premise}
At each [application][term.expression.application] that supplies every parameter of a function that has an `ensure` clause, the implementation SHALL record as a [premise][term.premise] that the [value][term.value] of the `ensure` expression is `true` for the arguments and for the value of the application.
:::

:::add{key=rule.decreases.not-negative kind=rule parent=kw.decreases keyword=SHALL binds=term.party.implementation
       subject=kw.decreases outcome=term.obligation}
For a function that has a `decreases` clause, the implementation SHALL take the [obligation][term.obligation], in its body, that the [value][term.value] of the `decreases` expression is not negative.
:::

:::add{key=rule.decreases.smaller kind=rule parent=kw.decreases keyword=SHALL binds=term.party.implementation
       subject=kw.decreases outcome=term.obligation}
At each [application][term.expression.application], within the bodies of functions defined together with `rec`, of one of those functions that has a `decreases` clause, the implementation SHALL take the [obligation][term.obligation] that the [value][term.value] of its `decreases` expression for the arguments is less than the value of the `decreases` expression of the function whose body the application is in.
:::
