---
key: spine-0107
title: Spine 107: real constant expressions
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** an expression made only of real constants is computed on the real numbers and rounded once. The project owner's words: "Yes, rounded once". Set 47 was changed the same day. The other calls in this set are proposals in their wording.

The seventy-eighth set of the expression layer. Set 105 decided that `pi` is not rounded until the representation of a use is chosen. That leaves an expression such as `pi / 180.0`. As the sets stand it rounds three times: `pi`, `180.0`, and the quotient. Every part of it is known when the program is read, so it could be computed on the real numbers and rounded once. Set 87 left the same matter open for literal definitions.

```
an expression of the real kind
├─ made only of constants          0.1 + 0.2      pi / 180.0      2.0 * pi
│  ├─ before this set              each literal is rounded, and each operation        (sets 47 and 105)
│  └─ decided                      computed on the real numbers; rounded once
└─ with a value from the running program in it     x * pi
   └─ each constant in it is rounded, and each operation                              (sets 47 and 105)

real constant expression: made only of
├─ float literals                  0.1   180.0
├─ pi                                                                                  (set 105)
├─ names of literal definitions of the real kind                                       (set 87)
├─ + - * / and negation, and ** with a constant integer exponent                       (sets 44, 77 and 98)
└─ parentheses
```

Where each entry comes from: sets 47, 77, 87, 88, 98 and 105. No chapter says whether a constant of the real kind is computed before it is rounded.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is a real constant expression? | One made only of the five things above | `term.expression.real-constant` |
| What value has it? | The value it has on the real numbers, rounded once, to the representation chosen for it | `rule.real-constant.value` (decided) |
| What does a literal definition's name stand for in one? | The value of its defining expression on the real numbers, not rounded | the same rule |
| May a literal definition be defined by one? | Yes | `rule.real-constant.literal-definition`. Set 87 allowed a literal or a name only |
| Which is "the" expression, where one is inside another? | The largest: one that is not part of a larger real constant expression | `rule.real-constant.value` |

**In a program.**

| Written | Gives |
|---|---|
| `0.1 + 0.2` | three tenths, rounded once |
| `0.1 + 0.2 = 0.3` | `true`, in every representation. Set 47 said it "depends on the representation chosen", and is changed |
| `pi / 180.0` | π/180, rounded once |
| `x * (pi / 180.0)` | two roundings: the constant, and the product |
| `x * pi / 180.0` | `(x * pi) / 180.0`: three roundings. No part of it but the two constants is a real constant expression |
| `1.0 / 3.0 * 3.0` | exactly `1.0` |
| `2.0 ** 10` | `1024.0` |
| `1.0 / (0.5 - 0.5)` | refused: the divisor is known to be zero |
| `let literal Tau = 2.0 * pi` | accepted. `Tau` stands for 2π, and each use of it is rounded to its own representation, as each use of `pi` is |
| `let tau = 2.0 * pi` | one number: 2π rounded once, where `tau` is made (set 105) |
| `let a = 0.1 in a + 0.2` | not a real constant expression: `a` is a value. `a` is rounded, `0.2` is rounded, and the sum is rounded |
| `sqrt 2.0 * 2.0` | not one: it has an application. `sqrt 2.0` rounds, and the product rounds |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| A literal definition of the real kind is the way to name a constant that is not yet rounded | `rule.real-constant.value` and `rule.real-constant.literal-definition` |
| Replacing a name defined by `let` with its definition can change a result in its last digit | the two `tau` rows above. That is already so for `pi` (set 105) |
| Parentheses can lower the number of roundings: `x * (pi / 180.0)` | the largest expression is taken, and precedence decides what is one (set 99) |
| A real constant expression can always be rounded correctly | call 5 |

**Five calls I made.**

1. **A real constant expression is computed on the real numbers and rounded once.** This was the question of the set, and the answer was yes. It is your decision on `pi` applied to what `pi` is written with.
2. **Only what can be computed exactly is in it.** The four operations, negation and a power with a constant integer exponent. No application: `sqrt 2.0` and `sin 0.5` are rounded where they stand.
3. **A name defined by a plain `let` is not in it.** It is a value, and it has a representation. This is the line that sets 77, 87 and 88 drew for integers.
4. **A literal definition may be defined by a real constant expression.** Set 87 said a real is defined "by a literal or a name only", because computing a real "would need its representation". Computing on the real numbers needs none.
5. **It can always be done.** Without `pi` the value is a fraction, and exact. With `pi` it is either a fraction, where `pi` cancels, or a number that is no fraction, and such a number never lies exactly half way between two numbers a representation holds. So enough digits of π always settle the rounding. That reasoning is mine.

**Set 47 is changed.** Its row "Whether `0.1 + 0.2 = 0.3` is true depends on the representation chosen" now says it is true.

**Left to later sets.**

- A real constant expression inside a constant expression of the integer kind, such as an enumeration constant's value.
- `float 3` and the other conversions in a real constant expression.

**Found in the chapters, not resolved.**

- **No chapter says whether constants of the real kind are computed before they are rounded.** I searched every chapter for "constant fold", "compile-time evaluat" and "literal" beside "rounded", and found nothing.
- **The chapters keep one kind of constant exact.** `numeric-selection.md` §10.2: an "exact positive rational scale" between measures maps a range "before representation selection".
- **Set 87 recorded the gap:** its "left to later" has "arithmetic on reals" and "which representation a real literal definition is rounded to at each use".

:::add{key=term.expression.real-constant kind=term parent=term.expression forms="real constant expression,real constant expressions"}
# real constant expression
An [expression][term.expression] of the [real kind][term.numeric-kind.real] made only of [float literals][term.lexical-element.token.literal.numeric.float], the name `pi`, names of [literal definitions][term.literal-definition] of the real kind, [additions][term.arithmetic.addition], [subtractions][term.arithmetic.subtraction], [multiplications][term.arithmetic.multiplication], [divisions][term.arithmetic.division], [negations][term.arithmetic.negation], [powers][term.arithmetic.power] whose exponent is a [constant expression][term.expression.constant] of the [integer kind][term.numeric-kind.integer], and parentheses.
:::

:::add{key=rule.real-constant.value kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.expression.real-constant outcome=term.representation}
The implementation SHALL give a [real constant expression][term.expression.real-constant] that is not part of a larger one the [value][term.value] that it has on the real numbers, where the name of a [literal definition][term.literal-definition] stands for the value on the real numbers of its defining expression, rounded once, to a value that the [representation][term.representation] chosen for the expression holds.
:::

:::relate{from=rule.real-constant.value kind=exception_to to=rule.arithmetic.real-rounded}
:::

:::relate{from=rule.real-constant.value kind=exception_to to=rule.literal.float-rounded}
:::

:::relate{from=rule.real-constant.value kind=exception_to to=rule.pi.rounded-for-each-use}
:::

:::add{key=rule.real-constant.literal-definition kind=rule parent=sec.expressions.definitions keyword=MAY binds=term.party.program
       subject=term.literal-definition}
A program MAY write a [literal definition][term.literal-definition] whose defining expression is a [real constant expression][term.expression.real-constant] that has a [value][term.value].
:::

:::relate{from=rule.real-constant.literal-definition kind=exception_to to=rule.literal-definition.constant}
:::
