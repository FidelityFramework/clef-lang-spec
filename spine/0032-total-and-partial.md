---
key: spine-0032
title: Spine 32: total and partial
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-12:** what a partial operation asks of its operands is an obligation everywhere, in executable code as well as in a contract. The two terms (total, partial) are treated as accepted with that answer. The rules are still proposals.

The fourth set of the expression layer. Set 31 decided that failing to give a value is not an effect. This set enters the property that is about giving a value.

```
total      said of an expression at a place in a program:
           every time it is evaluated there, its evaluation ends and gives a value
partial    said of an operation that gives no value for some operands      a / b, a % b, xs.[i]
```

Where each entry comes from: `erasable-contracts.md` §3 items 1 and 2; `numeric-selection.md` §10.5.1 item 1; `patterns.md`, "Exhausted Match Rules".

**Three ways an expression fails to be total.**

| Way | Example | Where it is entered |
|---|---|---|
| A partial operation meets operands it gives no value for | `a / b` where `b` is zero | The notion here. Each operation says it is partial in its own entry, with arithmetic and arrays |
| A match expression has no arm selected | `match n with \| 0 -> a` where `n` is one | Set 30 says what happens at run time. Whether it is refused at compile time is open |
| The evaluation does not end | a function that calls itself for ever | With functions and `decreases` |

**What the set says, in order.**

| Question | Answer | Rule |
|---|---|---|
| What does a partial operation ask of the program? | That its operands are ones it gives a value for. That is an obligation, taken at each use | `rule.partial.obligation` |
| Must a contract be total? | Yes. Every expression in a contract context is total where it stands | `rule.contract.total` |
| What of a partial operation in a contract? | Its obligation is proved, or the program is refused | `rule.contract.partial-proved` (`CCS8481`) |

**Five calls I made.**

1. **Total is said of an expression where it stands.** `a / b` is not total by itself. In the `then` branch of `if b <> 0` it is, because it is never evaluated there with `b` zero. This is what the chapter calls "guarded by preceding conjuncts": `b <> 0 && a / b > 0` is `if b <> 0 then a / b > 0 else false` by set 30.
2. **What a partial operation asks is an obligation, and nothing new.** Set 9 defined an obligation as a proposition at a program point with the premises recorded there. "The divisor is not zero" at a division is one. Standing, disposition and enforcement (sets 9, 10 and 13) then say what follows, and by set 13 an obligation whose enforcement is not stated is accepted only when proved. This is the question of the set.
3. **"Partial", the usual word.** `erasable-contracts.md` says "partial operation"; `numeric-selection.md` says "operation preconditions".
4. **The rule that a contract is total has no code of its own.** Each way of failing to be total is reported by its own rule: `CCS8481` for a partial operation here; recursion and calls come with functions.
5. **No operation is named in an entry.** As with effects in set 31, an operation that is partial says so when it is entered.

**Left to later sets.**

- Each partial operation, the operands it gives a value for, and how its obligation is enforced: `/`, `%` and shifts with arithmetic; indexing with arrays.
- An evaluation that does not end: recursion, loops, `decreases`, and the codes `CCS8486` and `CCS8487`.
- Calls: what a function asks of its arguments (`require`) is the same thing as what a partial operation asks of its operands.
- Whether a match expression that does not cover every case is refused.
- Facts that hold in an arm, which is how an obligation inside a branch gets proved.

**Found in the chapters, not resolved.**

- **A zero divisor in executable code is described three ways.** `numeric-selection.md` §10.5.1: "The compiler SHALL establish … operation preconditions such as a nonzero divisor and valid shift counts." `special-attributes-and-types.md` line 244: "Returns `Error DivisionByZero` or causes hardware trap depending on platform configuration", with no requirement keyword. `platform-predicates.md` line 56: "Division by zero is undecided." The set follows the first, which is the only one with a requirement keyword.
- An index out of bounds "returns `Error IndexOutOfBounds` or causes program termination depending on bounds-checking configuration" (`special-attributes-and-types.md` line 251). No setting of that name is specified.
- `CCS8481` covers "`/`, `%`, or indexing" in `erasable-contracts.md` and "`/`, `%`, shift, or indexing" in `error-handling.md`.
- The catalogue has no code for a partial operation in executable code whose obligation is not proved.
- `operation-placement-rfc-draft.md` line 43 records a decision of 2026-12-12 on division and shift: reject by default, with a compilation option. That was the backstopped enforcement of set 13, which was removed on 2026-12-13: the obligation of a partial operation is a required proof. It is stated with arithmetic, in the entry for each operation.
- "Total", as a property of a function or an expression, is used in four chapters and defined in none. "Partial operation" is used once.

:::add{key=sec.expressions.totality kind=section parent=ch.expressions after=sec.expressions.effects}
# Whether an expression gives a value
Total expressions and partial operations.
:::

:::add{key=term.total kind=term parent=sec.expressions.totality forms="total"}
# total
Said of an [expression][term.expression] at a place in a program: every time it is evaluated there, its evaluation ends and gives a [value][term.value].
:::

:::add{key=term.partial kind=term parent=sec.expressions.totality after=term.total forms="partial,partial operation,partial operations"}
# partial
Said of an operation that gives no [value][term.value] for some operands. An operation that is partial says so in its entry, and says which operands it gives a value for.
:::

:::add{key=rule.partial.obligation kind=rule parent=sec.expressions.totality keyword=SHALL binds=term.party.implementation
       subject=term.partial outcome=term.obligation}
For each use of a [partial][term.partial] operation, the implementation SHALL take the [obligation][term.obligation] that its operands are ones it gives a value for.
:::

:::add{key=rule.contract.total kind=rule parent=sec.contracts.contexts keyword="SHALL NOT" binds=term.party.program
       subject=term.total cond=term.context.contract
       no_diag="Each way an expression fails to be total is reported by its own rule: CCS8481 for a partial operation; recursion and calls are entered with functions."}
A program SHALL NOT write, in a [contract context][term.context.contract], an [expression][term.expression] that is not [total][term.total] where it stands.
:::

:::add{key=diag.CCS8481 kind=diagnostic parent=ch.erasable-contracts code=CLEF5004}
# CCS8481
A partial operation in a contract is not proved to have operands it gives a value for.
:::

:::add{key=rule.contract.partial-proved kind=rule parent=sec.contracts.contexts keyword="SHALL NOT" binds=term.party.program
       subject=term.partial cond=term.context.contract raises=diag.CCS8481}
A program SHALL NOT write, in a [contract context][term.context.contract], a [partial][term.partial] operation whose [obligation][term.obligation] is not [proved][term.standing.proved].
:::
