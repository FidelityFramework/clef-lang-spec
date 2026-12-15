---
key: spine-0044
title: Spine 44: operators, integer arithmetic and comparison
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Changed 2026-12-13 with set 98, following its decision:** the entry for an arithmetic operation notes that a power may take an integer exponent on a real base.

**Changed 2026-12-13 with set 86, by decision:** the remainder applies to the real kind too, so its entry no longer says "of the integer kind".

**Changed 2026-12-13, by decision (recorded in set 13):** every partial operation is refused unless its obligation is proved. The obligation of a division and of a remainder was backstopped and is now a required proof; the rule is renamed `rule.division.required`. The rule `rule.guard.failure-ends-execution`, which was call 5 of this set and was never asked about, is removed: no guard is kept for these obligations, so none can fail.

**Decided 2026-12-13:** the remainder `a % b` stays partial, with the obligation that `b` is not zero. The alternative considered was to define `a % 0` as `a`, which would make it total. Integer division rounds toward zero: `-7 / 2` is `-3` and `-7 % 2` is `-1`. The rest of the set was not asked about and is treated as accepted.

**Decided 2026-12-13, later:** division of the real kind is partial too (set 47). The entry for division and the rule `rule.division.required` no longer say "of the integer kind". The entry for the remainder is unchanged: whether `%` applies to the real kind is open.

**Changed 2026-12-13 with set 48, and accepted with it:** comparison is no longer for numbers only. The entry for comparison and the rule `rule.comparison.type` say "one static type" where they said "one numeric type". Which types have a comparison is in set 48.

The sixteenth set of the expression layer. Earlier sets wrote "not negative", "less than", "the next integer" and "equal to the constant" as plain words. This set enters what they stand on, and the first partial operations.

```
arithmetic operation
├─ addition          a + b
├─ subtraction       a - b
├─ multiplication    a * b
├─ division          a / b      partial: where b is not zero
├─ remainder         a % b      partial: where b is not zero
└─ negation          -a

comparison           a = b   a <> b   a < b   a <= b   a > b   a >= b
```

Where each entry comes from: `expressions.md`, "Operator Expressions"; `numeric-selection.md` §10.5.1 item 1; `width-inference.md` §2; `operation-placement-rfc-draft.md` line 43 (division is backstopped, decided 2026-12-12) and §7 question 2 (what a failed run-time check does).

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is `a op b`? | The application `(op) a b` | `rule.operator.is-application` |
| Which operand is evaluated first? | The left, then the right | `rule.arithmetic.demand` |
| What type has `a + b`, `a - b`, `a % b`? | The one numeric type of the operands | `rule.arithmetic.additive-type` |
| What type has `a * b`, `a / b`? | The one numeric kind of the operands, with the product or the quotient of their measures | `rule.arithmetic.multiplicative-type` |
| What type has `-a`? | The type of `a` | `rule.arithmetic.negation-type` |
| What value has `+`, `-`, `*` and negation on integers? | The value on the whole numbers. There is no overflow | `rule.arithmetic.integer-exact` |
| What value has `a / b` on integers? | The quotient with its fraction dropped | `rule.division.integer-value` |
| What value has `a % b` on integers? | `a - (a / b) * b` | `rule.remainder.integer-value` |
| How is the obligation "`b` is not zero" enforced? | It is a required proof: refused unless proved | `rule.division.required` |
| What does a run-time check do when it fails? | There is none here. The only check at run time is a check expression, and its `else` branch says what happens (set 34) | removed 2026-12-13 |
| What type has a comparison? | Boolean; its operands have one numeric type | `rule.comparison.type` |
| What value has a comparison on integers? | The one it has on the whole numbers | `rule.comparison.integer-value` |

**What follows from earlier sets, with no rule here.**

| Fact | From |
|---|---|
| A division takes the obligation that its divisor is not zero, in executable code and in a contract | set 32 |
| `b <> 0 && a / b > 0` is accepted: in the second operand it is known that `b <> 0` was true | sets 30 and 33 |
| `1 + 1.0` and `1<m> + 1<s>` are refused | set 24: the kinds, or the measures, differ |
| "Not negative" in sets 38 and 41 is `d >= 0`; "the next integer" is `n + 1` | this set |

**Seven calls I made.**

1. **An operator expression is an application, and gets no term.** `a && b` and `a || b` are the exceptions, already conditional expressions by set 30.
2. **Integer arithmetic is exact.** `+`, `-` and `*` give the value they have on the whole numbers, so they are total. Whether the representation chosen for a value can hold it is something the implementation has to establish (`numeric-selection.md` §10.5.1), and belongs with representations.
3. **The left operand is evaluated first.** No chapter says which.
4. **Integer division drops the fraction, which rounds toward zero.** This is the question of the set. No chapter says how it rounds. The remainder follows from it, and takes the sign of `a`.
5. **Withdrawn 2026-12-13.** This call said that a run-time check that fails ends execution with a report, in one rule for every backstopped obligation. It is what set 30 already says of a match expression, and what the RFC draft proposes for its question 2.
6. **The real kind is left out of the value rules.** What a real operation rounds to, and what real division by zero gives, are later.
7. **Comparison is entered for numbers only.** Equality of other values is later.

**Left to later sets.**

- The real kind: rounding, and division by zero.
- Whether the chosen representation can hold a value, and deliberate wrapping or clamping.
- Shifts, the bitwise operators and `**`. A shift is partial in its count. *`**` is entered with set 98.*
- Equality and ordering of values that are not numbers.
- An operator the program defines, and the name of an operator in prefix position. *Decided 2026-12-13 that Clef has operators a program defines; set 99 gives them a precedence, and set 100 says how one is defined.*
- The codes for a rejected obligation.

**Found in the chapters, not resolved.**

- **No chapter says how integer division rounds, or what sign a remainder has.**
- **No chapter says in what order the operands of an operator are evaluated.**
- A zero divisor is described three ways (recorded in set 32): to be established by the compiler, returning `Error DivisionByZero` or trapping, and "undecided".
- "Operator Expressions" (lines 1498 to 1558) has no requirement keyword. It says an operator not otherwise defined resolves to "a static member … on the type of one of the operands", speaks of "the F# library", and gives an example with a class and `static member`.

:::add{key=sec.expressions.operators kind=section parent=ch.expressions after=sec.expressions.exhaustive}
# Operators and arithmetic
What an expression written with an operator is, and the arithmetic operations and comparisons on numbers.
:::

:::add{key=term.arithmetic kind=term parent=sec.expressions.operators forms="arithmetic operation,arithmetic operations"}
# arithmetic operation
An operation on numbers of one [numeric kind][term.numeric-kind] that gives a number of that kind. Each is written with an [operator][term.lexical-element.token.operator]. The exponent of a power (set 98) may be of the integer kind whatever the kind of its base.
:::

:::add{key=term.arithmetic.addition kind=term parent=term.arithmetic forms="addition,additions"}
# addition
The [arithmetic operation][term.arithmetic] `a + b`.
:::

:::add{key=term.arithmetic.subtraction kind=term parent=term.arithmetic after=term.arithmetic.addition forms="subtraction,subtractions"}
# subtraction
The [arithmetic operation][term.arithmetic] `a - b`.
:::

:::add{key=term.arithmetic.multiplication kind=term parent=term.arithmetic after=term.arithmetic.subtraction forms="multiplication,multiplications"}
# multiplication
The [arithmetic operation][term.arithmetic] `a * b`.
:::

:::add{key=term.arithmetic.division kind=term parent=term.arithmetic after=term.arithmetic.multiplication forms="division,divisions"}
# division
The [arithmetic operation][term.arithmetic] `a / b`. It is [partial][term.partial]: it gives a [value][term.value] where `b` is not zero.
:::

:::add{key=term.arithmetic.remainder kind=term parent=term.arithmetic after=term.arithmetic.division forms="remainder,remainders"}
# remainder
The [arithmetic operation][term.arithmetic] `a % b`. It is [partial][term.partial]: it gives a [value][term.value] where `b` is not zero.
:::

:::add{key=term.arithmetic.negation kind=term parent=term.arithmetic after=term.arithmetic.remainder forms="negation,negations"}
# negation
The [arithmetic operation][term.arithmetic] `-a`.
:::

:::add{key=term.comparison kind=term parent=sec.expressions.operators after=term.arithmetic forms="comparison,comparisons"}
# comparison
An operation on two [values][term.value] of one [static type][term.type.static] that gives a Boolean: `a = b`, `a <> b`, `a < b`, `a <= b`, `a > b`, `a >= b`.
:::

:::add{key=rule.operator.is-application kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.lexical-element.token.operator outcome=term.expression.application}
The implementation SHALL treat `a op b`, where `op` is an [operator][term.lexical-element.token.operator], as the [application][term.expression.application] `(op) a b`, and `op a` as the application to `a` of the function that `op` names in prefix position.
:::

:::relate{from=rule.shortcut.and kind=exception_to to=rule.operator.is-application}
:::

:::relate{from=rule.shortcut.or kind=exception_to to=rule.operator.is-application}
:::

:::add{key=rule.arithmetic.demand kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.arithmetic}
Where the [value][term.value] of an [arithmetic operation][term.arithmetic] or a [comparison][term.comparison] is [demanded][term.demand], the implementation SHALL demand its left operand and then its right.
:::

:::add{key=rule.arithmetic.additive-type kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.arithmetic outcome=term.type.static.numeric}
The two operands of an [addition][term.arithmetic.addition], a [subtraction][term.arithmetic.subtraction] or a [remainder][term.arithmetic.remainder] are required to have one [numeric type][term.type.static.numeric], and the implementation SHALL give the result that type.
:::

:::add{key=rule.arithmetic.multiplicative-type kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.arithmetic outcome=term.type.static.numeric}
The two operands of a [multiplication][term.arithmetic.multiplication] or a [division][term.arithmetic.division] are required to have one [numeric kind][term.numeric-kind], and the implementation SHALL give the result that kind, with the product of their [measures][term.measure] for a multiplication and the quotient for a division.
:::

:::add{key=rule.arithmetic.negation-type kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.arithmetic.negation outcome=term.type.static.numeric}
The implementation SHALL give a [negation][term.arithmetic.negation] the [numeric type][term.type.static.numeric] of its operand.
:::

:::add{key=rule.arithmetic.integer-exact kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.arithmetic cond=term.numeric-kind.integer}
The implementation SHALL give an addition, a subtraction, a multiplication or a negation of the [integer kind][term.numeric-kind.integer] the [value][term.value] that the operation has on the whole numbers.
:::

:::add{key=rule.division.integer-value kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.arithmetic.division cond=term.numeric-kind.integer}
Where `b` is not zero, the implementation SHALL give the [division][term.arithmetic.division] `a / b` of the [integer kind][term.numeric-kind.integer] the quotient of `a` by `b` with its fraction dropped.
:::

:::add{key=rule.remainder.integer-value kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.arithmetic.remainder cond=term.numeric-kind.integer}
Where `b` is not zero, the implementation SHALL give the [remainder][term.arithmetic.remainder] `a % b` of the [integer kind][term.numeric-kind.integer] the value of `a - (a / b) * b`.
:::

:::add{key=rule.division.required kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.arithmetic.division outcome=term.enforcement.static.required}
The implementation SHALL enforce the [obligation][term.obligation] of a [division][term.arithmetic.division] and of a [remainder][term.arithmetic.remainder] as a [required proof][term.enforcement.static.required].
:::

:::add{key=rule.comparison.type kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.comparison outcome=term.type.static.boolean}
The two operands of a [comparison][term.comparison] are required to have one [static type][term.type.static], and the implementation SHALL give the result the [Boolean type][term.type.static.boolean].
:::

:::add{key=rule.comparison.integer-value kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.comparison cond=term.numeric-kind.integer}
The implementation SHALL give a [comparison][term.comparison] of the [integer kind][term.numeric-kind.integer] the [value][term.value] that the comparison has on the whole numbers.
:::
