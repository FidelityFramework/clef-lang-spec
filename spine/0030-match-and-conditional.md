---
key: spine-0030
title: Spine 30: expressions that choose: match, pattern guard and conditional
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Changed 2026-12-13, by decision (recorded in set 13):** every partial operation is refused unless its obligation is proved. A match expression is accepted only where an arm is proved to be selected (set 43), so `rule.match.no-arm-selected`, which ended execution at run time, is removed.

**Decided 2026-12-12:** the five terms (match expression, conditional expression, arm, pattern, pattern guard); the conditional expression as a match expression on a Boolean; "arm" for what the chapter calls a rule; and "pattern guard", since "guard" is taken by set 10. The rules are still proposals.

The second set of the expression layer. It enters the expressions that choose: the match expression, with its arms, patterns and pattern guards, and the conditional expression as a match on a Boolean.

```
expression
├─ match expression           match e with | p when g -> body | ...
└─ conditional expression     if c then a else b       a match expression on a Boolean

arm              one alternative of a match expression: a pattern, an optional pattern guard, a body
pattern          a form that a value either matches or does not; matching can bind names to parts of the value
pattern guard    a Boolean expression after `when`; its arm is selected only where it is true
```

Where each entry comes from: `expressions.md`, "Pattern-Matching Expressions and Functions", "Conditional Expressions", "Shortcut Operator Expressions" and "Default Demand and Sharing"; `patterns.md`, the opening, "Guarded Pattern Rules" and "Exhausted Match Rules".

**Revised 2026-12-12: the first draft covered only `if`.** It had its own rules for the type of the branches and for what is evaluated. Those are true of every expression that chooses, and a match expression and a pattern guard had no entries. Now the rules are stated once, for the match expression, and the conditional expression takes them by one rule: `if c then a else b` is `match c with | true -> a | false -> b`. That is also how the chapter defines it.

**What the set says, in order.**

| Question | Answer | Rule |
|---|---|---|
| Which arm is selected? | The first, in the order written, whose pattern matches and whose pattern guard, if it has one, is true | `rule.match.first-arm-selected` |
| What type must the bodies have? | The same type as each other | `rule.match.arms-same-type` |
| What is the type of the whole? | The type of the bodies | `rule.match.type-is-arm-type` |
| What type must a pattern guard have? | The Boolean type | `rule.pattern-guard.is-boolean` |
| What is evaluated? | The matched expression, as far as the patterns tried need; then the body of the selected arm | `rule.match.demand` |
| When is a pattern guard evaluated? | Only after the pattern of its arm has matched | `rule.pattern-guard.not-before-pattern` |
| And the other arms? | No body but the selected one, and no pattern guard after the selected arm | `rule.match.other-arms-not-evaluated` |
| What if no arm is selected? | It does not happen: a match expression is accepted only where an arm is proved to be selected (set 43) | removed 2026-12-13 |
| What is `if c then a else b`? | `match c with \| true -> a \| false -> b` | `rule.conditional.is-match` |
| What type must the condition have? | The Boolean type | `rule.conditional.condition-is-boolean` |
| What if there is no `else`? | As if `else ()` were written | `rule.conditional.no-else-is-unit` |
| What is `elif`? | An `else` that is itself a conditional expression | `rule.conditional.elif` |
| What are `a && b` and `a \|\| b`? | `if a then b else false` and `if a then true else b` | `rule.shortcut.and`, `rule.shortcut.or` |

So a branch of a conditional expression is the body of an arm, and everything said of arms holds of branches: one type, and only the selected one is evaluated.

**Six calls I made.**

0. **"Pattern guard", not "guard".** Set 10 decided `term.guard` as the run-time check kept for an obligation, with its two kinds, retained and elided. The `when` expression of an arm is a different thing. The grammar in `patterns.md` already calls it `pattern-guard`. The check for duplicate keys caught the first draft, which reused the word.
1. **"Arm", where the chapter says "rule".** `patterns.md` calls `pat when expr -> expr` a "rule". In this database a rule is a requirement. The chapter itself says "arm" elsewhere: "A branch demands its condition and selected arm", and "arm" throughout the closed-set chapter.
2. **No term for the expression being matched.** The chapters call it the "pattern input", the "match value" and the "scrutinee". The entries say "the matched expression", as words.
3. **`pattern` is entered with no kinds.** The kinds of pattern (constant, wildcard, union case, record, tuple, array, …) are a set of their own. This set needs only that a pattern matches or does not, and can bind names.
4. **Flat keys for arm, pattern and pattern guard.** They are parts of a match expression, not kinds of expression, so they are not placed under it in the tree.
5. **No productions.** A production here needs `expr` and `pat`, and each has a grammar of thirty to forty forms whose order of binding has to be laid out together. Each is a set of its own.

**Exceptions, recorded.** The permission to evaluate early from set 29 is an exception to both rules that say something is not evaluated.

**Left to later sets.**

- The kinds of pattern, which patterns fit which type, and the names a pattern binds.
- The grammars of expressions and of patterns.
- `function` with arms, which is a function whose body is a match expression. It comes with function expressions.
- A match on a type, `match 'T with`.
- That `&&` and `||` keep their behaviour when stored, passed or partly applied.
- Facts that hold inside an arm: its pattern matched, its pattern guard is true, and no earlier arm was selected. That is the step toward `check`.

**Found in the chapters, not resolved.**

- **Whether a match that does not cover every case is refused at compile time.** `patterns.md` says only what happens at run time: execution ends. `introduction.md` says "exhaustive pattern matching verified at compile time", and `error-handling.md` relies on "exhaustive pattern matching for recoverable failures". The catalogue has a code for two special cases, `CCS8507` for a match on a type and `CCS8521` for a match on the length of an array, and none for the general case.
- The run-time report is called a "diagnostic". Set 4 defined a diagnostic and its severities for what the implementation reports about a program. The rule below says "a report", as words.
- `patterns.md` is 688 lines with one requirement keyword. The order of guards and what follows a failed match are stated firmly and with no keyword.
- The section on the conditional expression has no requirement keyword. What it demands is said 582 lines later, in one clause.
- The grammar of patterns lists `:? atomic-type`, marked "legacy syntax rejected", and `null`, marked "tooling compatibility syntax; not native Clef". The opening sentence lists `try...with` among the constructs that use patterns. Under invariant 8 none of these gets an entry.
- The conditional form is written `if expr1a then expr1b elif expr3a then expr2b`, with the numbers out of step.

:::add{key=sec.expressions.choosing kind=section parent=ch.expressions after=sec.expressions.evaluation}
# Expressions that choose
The match expression, its arms, patterns and pattern guards, and the conditional expression.
:::

:::add{key=term.expression.match kind=term parent=term.expression forms="match expression,match expressions"}
# match expression
An [expression][term.expression] that chooses one of several expressions by the [value][term.value] of another: `match e with | p -> a | q -> b`. `e` is the matched expression. Each alternative is an [arm][term.arm].
:::

:::add{key=term.expression.conditional kind=term parent=term.expression after=term.expression.match forms="conditional expression,conditional expressions"}
# conditional expression
An [expression][term.expression] that chooses between two expressions by a Boolean: `if c then a else b`. `c` is its condition. `a` and `b` are its branches. It is a [match expression][term.expression.match] with two [arms][term.arm], and a branch is the body of an arm.
:::

:::add{key=term.arm kind=term parent=sec.expressions.choosing after=term.expression.conditional forms="arm,arms"}
# arm
One alternative of a [match expression][term.expression.match]: a [pattern][term.pattern], an optional [pattern guard][term.pattern-guard], and a body, written `p when g -> body`. The names the pattern binds can be used in the guard and in the body.
:::

:::add{key=term.pattern kind=term parent=sec.expressions.choosing after=term.arm forms="pattern,patterns"}
# pattern
A form that a [value][term.value] either matches or does not. Matching can bind names to parts of the value.
:::

:::add{key=term.pattern-guard kind=term parent=sec.expressions.choosing after=term.pattern forms="pattern guard,pattern guards"}
# pattern guard
An [expression][term.expression] written after `when` in an [arm][term.arm]. The arm is selected only where the pattern guard is `true`.
:::

:::add{key=rule.match.first-arm-selected kind=rule parent=sec.expressions.choosing keyword=SHALL binds=term.party.implementation
       subject=term.arm}
The implementation SHALL try the [arms][term.arm] of a [match expression][term.expression.match] in the order written, and select the first whose [pattern][term.pattern] matches and whose [pattern guard][term.pattern-guard], where it has one, is `true`.
:::

:::add{key=rule.match.arms-same-type kind=rule parent=sec.expressions.choosing keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.match raises=diag.CCS8003}
A program SHALL NOT write a [match expression][term.expression.match] in which the bodies of two [arms][term.arm] do not have the same [static type][term.type.static].
:::

:::add{key=rule.match.type-is-arm-type kind=rule parent=sec.expressions.choosing keyword=SHALL binds=term.party.implementation
       subject=term.expression.match outcome=term.type.static}
The implementation SHALL give a [match expression][term.expression.match] the [static type][term.type.static] of the bodies of its [arms][term.arm].
:::

:::add{key=rule.pattern-guard.is-boolean kind=rule parent=sec.expressions.choosing keyword="SHALL NOT" binds=term.party.program
       subject=term.pattern-guard raises=diag.CCS8003}
A program SHALL NOT write a [pattern guard][term.pattern-guard] that does not have the [Boolean type][term.type.static.boolean].
:::

:::add{key=rule.match.demand kind=rule parent=sec.expressions.choosing keyword=SHALL binds=term.party.implementation
       subject=term.expression.match}
Where the [value][term.value] of a [match expression][term.expression.match] is [demanded][term.demand], the implementation SHALL demand the matched expression as far as the [patterns][term.pattern] tried need and no further, and then demand the body of the selected [arm][term.arm].
:::

:::add{key=rule.pattern-guard.not-before-pattern kind=rule parent=sec.expressions.choosing keyword="SHALL NOT" binds=term.party.implementation
       subject=term.pattern-guard}
The implementation SHALL NOT evaluate a [pattern guard][term.pattern-guard] before the [pattern][term.pattern] of its [arm][term.arm] has matched.
:::

:::add{key=rule.match.other-arms-not-evaluated kind=rule parent=sec.expressions.choosing keyword="SHALL NOT" binds=term.party.implementation
       subject=term.arm}
The implementation SHALL NOT evaluate the body of an [arm][term.arm] that is not selected, or the [pattern guard][term.pattern-guard] of an arm that comes after the selected one.
:::

:::relate{from=rule.demand.early-evaluation kind=exception_to to=rule.pattern-guard.not-before-pattern}
:::

:::relate{from=rule.demand.early-evaluation kind=exception_to to=rule.match.other-arms-not-evaluated}
:::

:::add{key=rule.conditional.is-match kind=rule parent=sec.expressions.choosing keyword=SHALL binds=term.party.implementation
       subject=term.expression.conditional outcome=term.expression.match}
The implementation SHALL treat the [conditional expression][term.expression.conditional] `if c then a else b` as the [match expression][term.expression.match] `match c with | true -> a | false -> b`.
:::

:::add{key=rule.conditional.condition-is-boolean kind=rule parent=sec.expressions.choosing keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.conditional raises=diag.CCS8003}
A program SHALL NOT write a [conditional expression][term.expression.conditional] whose condition does not have the [Boolean type][term.type.static.boolean].
:::

:::add{key=rule.conditional.no-else-is-unit kind=rule parent=sec.expressions.choosing keyword=SHALL binds=term.party.implementation
       subject=term.expression.conditional}
The implementation SHALL treat a [conditional expression][term.expression.conditional] written with no `else` branch as one whose `else` branch is `()`, the value of the [unit type][term.type.static.unit].
:::

:::add{key=rule.conditional.elif kind=rule parent=sec.expressions.choosing keyword=SHALL binds=term.party.implementation
       subject=term.expression.conditional}
The implementation SHALL treat `elif c then a`, with whatever follows it, as an `else` branch that is the [conditional expression][term.expression.conditional] `if c then a` with what follows.
:::

:::add{key=rule.shortcut.and kind=rule parent=sec.expressions.choosing keyword=SHALL binds=term.party.implementation
       subject=term.expression.conditional}
The implementation SHALL treat `a && b` as the [conditional expression][term.expression.conditional] `if a then b else false`.
:::

:::add{key=rule.shortcut.or kind=rule parent=sec.expressions.choosing keyword=SHALL binds=term.party.implementation
       subject=term.expression.conditional}
The implementation SHALL treat `a || b` as the [conditional expression][term.expression.conditional] `if a then true else b`.
:::
