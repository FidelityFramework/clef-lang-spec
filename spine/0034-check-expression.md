---
key: spine-0034
title: Spine 34: the check expression
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13 (recorded in set 13):** the check expression is the only check a program makes at run time for an obligation, and the project owner's word for it is a backstop: "a backstop does discharge within its `then` block". That is the premise of set 33: in `a`, the value of `p` is `true`. Also decided: where `p` is proved, the guard is elided. Set 13 said MAY and now says SHALL. Its enforcement, called "guarded" until 2026-12-13, is named "backstopped" by decision; the rule is renamed `rule.check.backstopped`.

**Decided 2026-12-12:** a check expression is a conditional expression plus one guarded obligation, and nothing else, on the condition that its predicate cannot have a side effect. That is covered: set 11 makes the predicate of a `check` a contract context (`term.context.contract.check-predicate`), and `rule.contract.pure` of set 31 refuses an expression in a contract context that is not pure, with `CCS8480`. The rules are still proposals in their wording.

The sixth set of the expression layer, and the place where it meets sets 9 to 13. Every piece a check expression needs is now entered, so the set is short.

```
expression
└─ check expression     check p then a else b
                        a conditional expression whose condition is also an obligation
```

Where each entry comes from: `erasable-contracts.md` §1 (the row for `check`) and §2 item 7; `operation-placement-rfc-draft.md` §5, which makes `check` guarded.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is `check p then a else b`? | The conditional expression `if p then a else b` | `rule.check.is-conditional` |
| What does it add? | One obligation: that the value of `p` is `true` | `rule.check.obligation` |
| How is that obligation enforced? | Backstopped. Its guard is the test of `p`, and the program supplies what happens on failure: `b` | `rule.check.backstopped` |
| What if the guard is elided? | The value is the value of `a`, and `p` is not evaluated | `rule.check.elided-gives-then-branch` |
| May a contract contain one? | No | `rule.check.not-in-contract` (`CCS8484`) |

**What follows from earlier sets, with no rule here.**

| Fact about `check p then a else b` | From |
|---|---|
| `p` has the Boolean type; `a` and `b` have the same type, which is the type of the whole | set 30, through `if` |
| Only the selected branch is evaluated | set 30 |
| In `a`, "the value of `p` is `true`" is a premise; in `b`, that it is `false` | set 33 |
| `p` is pure | set 31: the predicate of a `check` is a contract context (set 11) |
| `p` is total where it stands, and a partial operation in it has its obligation proved | set 32 |
| A name bound by `prove let` is not used in `p` | set 11 |
| Proved: accepted, and the guard is elided | set 13, backstopped row |
| Refuted: rejected | set 13 |
| Falsifiable or unknown: accepted, and the guard is retained | set 13 |

**Four calls I made.**

1. **A check expression is a conditional expression and one obligation. Nothing else.** The chapter restates the typing, the branch premises and the elision for `check`. Here they are consequences.
2. **A sibling of the conditional expression, not a kind of it.** The same shape as set 30, where `if` is a match expression by a rule. The rules about `elif` and a missing `else` are about how `if` is written.
3. **No rule for a `check` with no `else`.** It is not in the grammar, and invariant 8 says nothing is entered for it. The catalogue lists "malformed `check P then A else B`" under `CCS8484`.
4. **Eliding the guard is required** (changed 2026-12-13; set 13 had decided "MAY"). The chapter says a proved check "elides completely … with 0 guard instructions", as a statement of fact.

**Left to later sets.**

- The codes for a rejected obligation, `CCS8482` and `CCS8483`. They belong with how a rejected obligation is reported, for every contract clause.
- "Under overflow-safe arithmetic", which the chapter attaches to proving and refuting `p`. With arithmetic.
- What is known after a check expression about mutable storage. The chapter says "post-branch havoc across both branches" and does not define it.
- The production. It needs the grammar of expressions.

**Found in the chapters, not resolved.**

- `CCS8484` is described two ways: "`check ... else` without continuation" in `erasable-contracts.md`, and "malformed `check P then A else B`" in `error-handling.md`.
- The chapter says the branches "are always checked by TypeChecker, AccessKinds, Regions, and GradeZero regardless of elision". Here that needs no rule: an elided guard does not remove the expression from the program.
- "Havoc" is used once in the specification.

:::add{key=sec.expressions.check kind=section parent=ch.expressions after=sec.expressions.premises}
# The check expression
A conditional expression whose condition is also an obligation.
:::

:::add{key=term.expression.check kind=term parent=term.expression after=term.expression.sequential forms="check expression,check expressions"}
# check expression
An [expression][term.expression] that chooses between two expressions by a Boolean that is also an [obligation][term.obligation]: `check p then a else b`. `p` is its [check predicate][term.context.contract.check-predicate].
:::

:::add{key=rule.check.is-conditional kind=rule parent=sec.expressions.check keyword=SHALL binds=term.party.implementation
       subject=term.expression.check outcome=term.expression.conditional}
The implementation SHALL treat the [check expression][term.expression.check] `check p then a else b` as the [conditional expression][term.expression.conditional] `if p then a else b`.
:::

:::add{key=rule.check.obligation kind=rule parent=sec.expressions.check keyword=SHALL binds=term.party.implementation
       subject=term.expression.check outcome=term.obligation}
For each [check expression][term.expression.check], the implementation SHALL take the [obligation][term.obligation] that the [value][term.value] of its [check predicate][term.context.contract.check-predicate] is `true`.
:::

:::add{key=rule.check.backstopped kind=rule parent=sec.expressions.check keyword=SHALL binds=term.party.implementation
       subject=term.expression.check outcome=term.enforcement.hybrid.backstopped}
The implementation SHALL enforce the [obligation][term.obligation] of a [check expression][term.expression.check] as [backstopped][term.enforcement.hybrid.backstopped], with the evaluation of its [check predicate][term.context.contract.check-predicate] as the [guard][term.guard].
:::

:::add{key=rule.check.elided-gives-then-branch kind=rule parent=sec.expressions.check keyword=SHALL binds=term.party.implementation
       subject=term.expression.check cond=term.guard.elided}
Where the [guard][term.guard] of a [check expression][term.expression.check] is [elided][term.guard.elided], the implementation SHALL give the check expression the [value][term.value] of its `then` branch without evaluating its [check predicate][term.context.contract.check-predicate].
:::

:::add{key=rule.check.not-in-contract kind=rule parent=sec.expressions.check keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.check cond=term.context.contract raises=diag.CCS8484}
A program SHALL NOT write a [check expression][term.expression.check] in a [contract context][term.context.contract].
:::
