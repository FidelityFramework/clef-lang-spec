---
key: spine-0064
title: Spine 64: an expression with an effect
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** yes. An expression that is not pure is evaluated where it is written, as one that reads mutable storage is. The alternative considered was the chapter's, where an effect waits until the value is first used. The two sentences of set 31's summary that said so are changed.

The thirty-sixth set of the expression layer. Set 63 was decided: an expression that reads mutable storage is evaluated where it is written. That left one case out. An expression that has an effect and reads nothing still waits until its value is first used, by a consequence listed in set 31 that was never asked about. This set proposes that it does not wait either.

```
an expression
├─ that reads mutable storage     a.[0]                         evaluated where written   (set 63)
├─ that is not pure               trace 1; 42     x <- 5        evaluated where written   (this set)
└─ that is pure and reads none    1 + 2           expensive ()  evaluated when first demanded (set 29)
```

Where each entry comes from: set 63, by the same reasoning; sets 29, 31 and 45. The chapter says the opposite, and is quoted below.

**The case, as the sets stand.**

```
let n = count ()           // count reads a mutable variable: evaluated here (set 63)
let m = bump ()            // bump only stores into one: waits until m is first used
let x = (trace 1; 42)      // prints nothing here, and nothing at all if x is never used
```

So whether a line does its work where it is written depends on whether the function it calls happens to read as well as store.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| `let x = e in body`, where `e` is not pure | `e` is evaluated when the definition is, before `body` | `rule.effect.evaluated-where-bound` |
| `f e`, where `e` is not pure | `e` is evaluated when the application is, before the body of `f` | `rule.effect.evaluated-where-passed` |
| `(e, …)`, `Some e`, `[ e ]`, where `e` is not pure | `e` is evaluated when the value is made | `rule.effect.evaluated-where-made-element` |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `let x = (trace 1; 42) in 0` prints `1`, though `x` is never used | `rule.effect.evaluated-where-bound` |
| `(fun _ -> 0) (trace 1; 42)` prints `1` | `rule.effect.evaluated-where-passed` |
| Effects happen in the order they are written | the three rules, and set 31: `a; b` |
| What still waits is an expression that is pure and reads none. Whether it has been evaluated can be seen in one way only: in whether, and when, it fails to give a value | sets 29 and 32 |
| `fun () -> trace 1` prints each time it is called, and not where it is written | set 31: pure is judged of what is evaluated, and a function body is evaluated on a call |
| `eager` still has a use: it evaluates an expression that would otherwise wait | set 29 |

**Three calls I made.**

1. **An expression that is not pure does not wait.** This is the question of the set, and my recommendation.
2. **No new term.** "Pure" is in set 31. An expression waits where it is pure and does not read.
3. **Three rules, as in set 63,** each an exception to the rule of set 29 or set 45 that it sets aside.

**If this is accepted, set 31 changes.** Its summary says the rule about effects "is what makes `(fun _ -> 0) (trace 1; 42)` print nothing". That sentence, and the one after it about `let x = (trace 1; 42) in x + x`, would be replaced. No rule of set 31 changes: an effect still happens once for each evaluation, and not otherwise.

**Left to later sets.**

- A function received as a value: whether `f ()` is pure is not known where `f` is a parameter. As for reads in set 63.

**Where the chapter differs.**

- `expressions.md`, "Default Demand and Sharing": "This rule includes effects inside an ordinary deferred argument or initializer", with the two examples above, and "A discarded ordinary binding does not become an effect root merely because its initializer contains effects". The chapter chose this on purpose, and gives `eager` for the other behaviour.

:::add{key=rule.effect.evaluated-where-bound kind=rule parent=sec.expressions.effects keyword=SHALL binds=term.party.implementation
       subject=term.expression.definition cond=term.effect}
Where the [value][term.value] of the [definition expression][term.expression.definition] `let p = e in body` is [demanded][term.demand] and `e` is not [pure][term.pure], the implementation SHALL demand `e`, and then demand `body`.
:::

:::relate{from=rule.effect.evaluated-where-bound kind=exception_to to=rule.demand.not-evaluated-for-being-bound}
:::

:::add{key=rule.effect.evaluated-where-passed kind=rule parent=sec.expressions.effects keyword=SHALL binds=term.party.implementation
       subject=term.expression.application cond=term.effect}
Where the [value][term.value] of an [application][term.expression.application] is [demanded][term.demand] and an argument is not [pure][term.pure], the implementation SHALL demand that argument before it evaluates the body of the function, and demand such arguments in the order written.
:::

:::relate{from=rule.effect.evaluated-where-passed kind=exception_to to=rule.demand.not-evaluated-for-being-bound}
:::

:::add{key=rule.effect.evaluated-where-made-element kind=rule parent=sec.expressions.effects keyword=SHALL binds=term.party.implementation
       subject=term.effect cond=term.value}
Where an [expression][term.expression] that makes a [value][term.value] with elements is evaluated and the expression given for an element is not [pure][term.pure], the implementation SHALL demand that expression when the value is made, and demand such expressions in the order written.
:::

:::relate{from=rule.effect.evaluated-where-made-element kind=exception_to to=rule.demand.not-evaluated-for-being-an-element}
:::
