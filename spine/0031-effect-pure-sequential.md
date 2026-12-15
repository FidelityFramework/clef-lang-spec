---
key: spine-0031
title: Spine 31: effect, pure, and the sequential expression
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Changed 2026-12-13 with set 103, by decision:** `rule.sequential.first-is-unit` said "SHOULD NOT" and had no diagnostic. It now says "SHALL NOT" and raises `diag.sequential.value-dropped`, which is added here. The project owner's words, on whether `a; b` is refused where `a` is not of the unit type: "Yes, refused".

**Changed 2026-12-13:** call 1 below gives a match expression with no arm selected as something that ends execution. Since the decision recorded in set 13, such a match is refused, and no rule of the spine ends execution.

**Decided 2026-12-12:** failing to give a value is not an effect. Pure means no effect; whether an expression always gives a value is a separate property, total, entered in set 32. The three terms here (effect, pure, sequential expression) are treated as accepted with that answer. The rules are still proposals.

The third set of the expression layer. It enters what an expression can do besides give a value, the word for an expression that does nothing else, and the form of expression that exists for the sake of effects.

```
effect     what evaluating an expression does other than give its value:
           it stores into mutable storage, or it exchanges something with what is outside the program
pure       said of an expression where nothing it contains or calls has an effect

expression
└─ sequential expression     a; b      evaluate a for its effects, then give the value of b
```

Where each entry comes from: `expressions.md`, "Sequential Execution Expressions", "Default Demand and Sharing" and "Evaluating Sequential Execution Expressions"; `erasable-contracts.md` §3 item 1; `access-kinds.md` line 170.

**What the set says, in order.**

| Question | Answer | Rule |
|---|---|---|
| When does an effect happen? | When the expression that has it is evaluated, once for each evaluation, and not otherwise | `rule.effect.only-by-evaluation` |
| What does `a; b` evaluate? | `a`, whose value is dropped, and then `b` | `rule.sequential.demand` |
| What is the type of `a; b`? | The type of `b` | `rule.sequential.type-is-second` |
| What type must `a` have? | The unit type. Any other is refused: a value is dropped only by `ignore a` or `let _ = a` (set 103) | `rule.sequential.first-is-unit` |
| May a contract have an effect? | No. An expression in a contract context is pure | `rule.contract.pure` |

**Changed 2026-12-13 with set 64, by decision.** This paragraph said that `(fun _ -> 0) (trace 1; 42)` prints nothing, because the argument is never demanded. By set 64 an expression that is not pure is evaluated where it is written, so it prints `1`. In `let x = (trace 1; 42) in x + x` the effect still happens once: `x` is evaluated once, at its definition.

**Six calls I made.**

1. **Failing to give a value is not an effect.** An expression that never ends, or that ends execution (a match expression with no arm selected, set 30), has no effect by this definition. It is pure and not total. The chapter puts a "non-total call" under the same code as an effect, `CCS8480 ContractImpureExpression`. This is the question of the set.
2. **Pure is judged from the text.** `if false then (x <- 1) else ()` is not pure, though it never stores anything. The chapter's rule is of the same kind: a list of forms a contract does not contain.
3. **Reading mutable storage is not an effect. Reading a device register is.** A contract can read an array that a function changes; the chapter has `Contract.old` for exactly that. `access-kinds.md` says a read of a device register "may be side-effecting".
4. **The effect entry names no forms.** Assignment, a call across the foreign boundary and access to a device register each say they have an effect when they are entered.
5. **No term "predicate".** The purity rule covers every expression in a contract context, and the expression of `decreases` is not Boolean. "Predicate" stays a word until a rule needs it.
6. **No productions,** for the reason given in set 30.

**Left to later sets.**

- Whether an expression always gives a value: an expression that never ends, an operation that is not defined for every operand (`/`, `%`, indexing), recursion and `decreases`. This is `CCS8481` and half of `CCS8480`.
- Mutable storage and assignment.
- The two forms the chapter also keeps out of a contract that have no effect of their own: a `mutable` binding and a loop.
- When the `;` may be left out. It is the offside rule of set 22 applied to a block.

**Found in the chapters, not resolved.**

- "Effect" is used 163 times in 34 chapters and "pure" 87 times in 29. Neither is defined anywhere.
- "Effect root" is used twice, in one paragraph, and not defined.
- "Non-total" is used three times, each time in the description of `CCS8480`. "Total function" is defined nowhere.
- What `a; b` evaluates is said in two places in `expressions.md`, lines 2458 and 2730, 272 lines apart. Its type is said in a third, line 1875. None has a requirement keyword.
- The chapter says a first expression that is not of the unit type gets "a warning rather than an error". The catalogue has no code for it.
- `CCS8480` is described two ways: "inside a contract" in `erasable-contracts.md`, and "inside an erased contract or `check` expression" in `error-handling.md`.

:::add{key=sec.expressions.effects kind=section parent=ch.expressions after=sec.expressions.choosing}
# Effects
What an expression does other than give a value, and the expression that puts effects in order.
:::

:::add{key=term.effect kind=term parent=sec.expressions.effects forms="effect,effects,side effect,side effects"}
# effect
What evaluating an [expression][term.expression] does other than give its [value][term.value]: it stores into mutable storage, or it exchanges something with what is outside the program. A form of expression that has an effect of its own says so in its entry.
:::

:::add{key=term.pure kind=term parent=sec.expressions.effects after=term.effect forms="pure"}
# pure
Said of an [expression][term.expression] where no expression that it contains, and no body of a function that it calls, has an [effect][term.effect].
:::

:::add{key=term.expression.sequential kind=term parent=term.expression after=term.expression.conditional forms="sequential expression,sequential expressions"}
# sequential expression
An [expression][term.expression] made of two, written `a; b` or as two lines of one block. `a` is evaluated for its [effects][term.effect], and the [value][term.value] of the whole is the value of `b`.
:::

:::add{key=rule.effect.only-by-evaluation kind=rule parent=sec.expressions.effects keyword="SHALL NOT" binds=term.party.implementation
       subject=term.effect}
The implementation SHALL NOT perform an [effect][term.effect] of an [expression][term.expression] that is not evaluated, or perform it more than once for one evaluation.
:::

:::add{key=rule.sequential.demand kind=rule parent=sec.expressions.effects keyword=SHALL binds=term.party.implementation
       subject=term.expression.sequential}
Where the [value][term.value] of the [sequential expression][term.expression.sequential] `a; b` is [demanded][term.demand], the implementation SHALL demand `a`, drop its value, and then demand `b`.
:::

:::add{key=rule.sequential.type-is-second kind=rule parent=sec.expressions.effects keyword=SHALL binds=term.party.implementation
       subject=term.expression.sequential outcome=term.type.static}
The implementation SHALL give the [sequential expression][term.expression.sequential] `a; b` the [static type][term.type.static] of `b`.
:::

:::add{key=diag.sequential.value-dropped kind=diagnostic parent=sec.expressions.effects code=CLEF4018}
# value dropped
The first part of a sequential expression, or the body of a loop, has a type other than the unit type, so its value would be dropped.
:::

:::add{key=rule.sequential.first-is-unit kind=rule parent=sec.expressions.effects keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.sequential raises=diag.sequential.value-dropped}
A program SHALL NOT write a [sequential expression][term.expression.sequential] `a; b` in which `a` does not have the [unit type][term.type.static.unit].
:::

:::add{key=diag.CCS8480 kind=diagnostic parent=ch.erasable-contracts code=CLEF5003}
# CCS8480
An expression in a contract is not pure.
:::

:::add{key=rule.contract.pure kind=rule parent=sec.contracts.contexts keyword="SHALL NOT" binds=term.party.program
       subject=term.pure cond=term.context.contract raises=diag.CCS8480}
A program SHALL NOT write, in a [contract context][term.context.contract], an [expression][term.expression] that is not [pure][term.pure].
:::
