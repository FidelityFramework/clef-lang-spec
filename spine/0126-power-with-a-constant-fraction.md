---
key: spine-0126
title: Spine 126: a power with a constant real exponent on a number with a measure
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** `side ** 0.5`, on a `float<m>`, is accepted as a `float<m^(1/2)>`. The project owner's words: "Yes, accepted". The alternative considered was that only `sqrt` does this. The question followed from set 125, where an exponent of a measure may be a fraction. The other calls in this set are proposals in their wording.

The ninety-seventh set of the expression layer. Set 98 requires, where the base of a power has a measure, an exponent that is a constant expression of the integer kind. This set adds a second exponent that is known when the program is compiled: a real constant expression (set 107).

```
a ** b, where a has a measure u other than 1
├─ b a constant expression of the integer kind, n          the result has u^n                 (set 98)
├─ b a real constant expression that names pi nowhere      the result has u^q                 (decided)
│  └─ q is the value of b on the real numbers, not rounded      side ** 0.5 is a float<m^(1/2)>
└─ any other b                                             refused                            (set 98)
```

Where each entry comes from: the decision; sets 98, 107 and 125.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| May a base with a measure have a real exponent? | Yes, where the exponent is a real constant expression that names `pi` nowhere (decided) | `rule.power.measure-real-constant` |
| What exponent has the measure of the result? | The value of the exponent on the real numbers, with no rounding | `rule.power.measure-exact-exponent` |

**In a program.** `side` is a `float<m>` proved greater than zero.

| Written | Gives |
|---|---|
| `side ** 0.5` | a `float<m^(1/2)>` |
| `side ** 1.5` | a `float<m^(3/2)>` |
| `side ** 0.1` | a `float<m^(1/10)>`: the exponent of the measure is one tenth exactly, whatever `0.1` rounds to |
| `side ** (1.0 / 3.0)` | a `float<m^(1/3)>` |
| `side ** 2.0` | a `float<m^2>`, the type of `side ** 2` |
| `side ** 0.0` | a `float` |
| `side ** pi` | refused: π is not a fraction |
| `side ** x`, with `x` a variable | refused, as in set 98 |
| `(side ** 0.5) * (side ** 0.5)` | a `float<m>` |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| The exponent of the measure is always a fraction | a real constant expression with no `pi` is made of decimal literals, the four operations, negation and whole powers |
| `side ** 0.5` and `sqrt side` have one type | set 83, as changed by set 125 |
| The obligation is that of any real exponent: the base is greater than zero, or zero with an exponent that is not negative | set 98, `rule.power.partial`. `sqrt` asks only that its argument is not negative |
| The value of the power is computed with the exponent rounded as usual | set 107: the exponent is a real constant expression that is not part of a larger one |

**Three calls I made.**

1. **`pi` is excluded by how the exponent is written, and not by its value.** `side ** (pi / pi)` is refused, though its exponent is `1`. Whether an expression with π in it comes to a fraction is not always something an implementation can decide.
2. **The measure takes the exact value.** `0.1` has no exact binary form, and the measure is still `m^(1/10)`.
3. **Set 98's two rules are not reworded.** This set adds an exception to one of them. Set 98's prose and the text of its diagnostic are changed.

**Left to later sets.**

- A division by zero inside the exponent, `side ** (1.0 / 0.0)`: what a real constant expression with no value is. *Taken up by set 134.*

:::add{key=rule.power.measure-real-constant kind=rule parent=sec.expressions.operators keyword=MAY binds=term.party.program
       subject=term.arithmetic.power outcome=term.measure}
A program MAY write a [power][term.arithmetic.power] `a ** b` in which `a` has a [measure][term.measure] other than `1`, where `b` is a [real constant expression][term.expression.real-constant] in which the name `pi` occurs nowhere, neither in it nor in the defining expression of a [literal definition][term.literal-definition] it names.
:::

:::relate{from=rule.power.measure-real-constant kind=exception_to to=rule.power.measure-needs-constant}
:::

:::add{key=rule.power.measure-exact-exponent kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.arithmetic.power outcome=term.measure}
Where the exponent of a [power][term.arithmetic.power] on a base with a [measure][term.measure] other than `1` is a [real constant expression][term.expression.real-constant], the implementation SHALL take, as the exponent of the measure of the result, the [value][term.value] that the exponent of the power has on the real numbers, with no rounding.
:::
