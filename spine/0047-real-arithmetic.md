---
key: spine-0047
title: Spine 47: arithmetic on the real kind
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Changed 2026-12-13 with set 107, by decision:** the row on `0.1 + 0.2 = 0.3` said it "depends on the representation chosen". A real constant expression is now computed on the real numbers and rounded once, so it is true. `rule.literal.float-rounded` and `rule.arithmetic.real-rounded` are unchanged; set 107 records its rule as an exception to both.

**Changed 2026-12-13, by decision (recorded in set 13):** every partial operation is refused unless its obligation is proved. Real division stays partial; its obligation, recorded below as backstopped, is now a required proof (`rule.division.required` in set 44).

**Decided 2026-12-13:** division of the real kind is partial where the divisor is zero, as integer division is, and its obligation is backstopped. The two entries of set 44 are changed as the table below says. `float` has no infinity and no NaN: no operation gives either, and neither gets an entry. The alternative considered was the IEEE one. The rest of the set was not asked about and is treated as accepted.

The nineteenth set of the expression layer. Set 44 gave the arithmetic operations their types for both numeric kinds, and their values for the integer kind only. This set gives the values for the real kind.

```
                 integer kind (set 44)              real kind (this set)
a + b, a - b,    the value on the whole numbers     the value on the real numbers, rounded
a * b, -a                                           to one the representation holds
a / b            the quotient, fraction dropped;    the quotient, rounded likewise;
                 partial: b is not zero             partial: b is not zero      <- the question
a < b, a = b …   as on the whole numbers            as on the real numbers
```

Where each entry comes from: `numeric-selection.md` §1, §8, §10.3 and §10.5.1 item 3; `rounding.md` §1 and §6; `native-type-universe.md` §2.4.

**What is different about the real kind.** A program writes `float`. The implementation chooses how each value is held (an IEEE format, a posit or a fixed-point format) from the range of the value, and that choice is not part of the type (set 24). A representation holds some real numbers and not others, so an operation has to round.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is a representation? | The way a value is held when a program runs. The implementation chooses it at compile time | `term.representation` |
| What value has a float literal? | The value its decimal has, rounded to one the representation holds | `rule.literal.float-rounded` |
| What value has an arithmetic operation on reals? | The value on the real numbers, rounded to one the representation of the result holds | `rule.arithmetic.real-rounded` |
| What value has a comparison on reals? | The one it has on the real numbers. Nothing is rounded | `rule.comparison.real-value` |

**Division, with no entry here.** Two entries of set 44 lose the words "of the integer kind", and nothing is added:

| Entry of set 44 | Was | Is now |
|---|---|---|
| `term.arithmetic.division` | "Of the integer kind it is partial: it gives a value where `b` is not zero." | "It is partial: it gives a value where `b` is not zero." |
| `rule.division.backstopped` | "… of a division and of a remainder of the integer kind as backstopped." | "… of a division and of a remainder as backstopped." |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `(a + b) + c` and `a + (b + c)` can be different values, and the implementation does not put one for the other | `rule.arithmetic.real-rounded`: each operation rounds, and the value of each is fixed |
| `0.1 + 0.2 = 0.3` is true in every representation. `let a = 0.1 in a + 0.2 = 0.3` depends on the representation chosen | set 107, by decision: an expression made only of real constants is rounded once. With a value in it, the rules of this set apply |
| Every value of the real kind is a real number. `x = x` is true for every `x` | division is partial, and no other operation here gives anything else |
| `1.0 / x` where `x` is not shown to be other than zero is rejected, or keeps a check, as `1 / n` is | sets 32 and 44, with division partial |

**Six calls I made.**

1. **"Representation" is entered as a term.** Sets 23 and 24 used the word plainly. The value of a real operation cannot be stated without it. How one is chosen, and what each holds, are left to a later set.
2. **An operation rounds once, to the representation of its result.** Which way it rounds belongs to the representation, and is stated with it.
3. **Real division is partial, as integer division is.** This is the question of the set.
4. **`infinity` and `nan` are not entered.** With call 3, no operation gives either. A posit has neither as a value, and a fixed-point format has no place for them, so a program that depends on them would depend on a choice it did not write.
5. **A remainder of the real kind gets no value rule.** No Clef-specific chapter writes `%` on reals. Set 44's type rule does not exclude it; whether it exists is open.
6. **Whether the result is within what the representation holds is a capacity question,** left to representations, as it is for integers.

**Where the chapters differ from calls 3 and 4.** `native-type-universe.md` line 144: where an IEEE format is selected, "all floating-point operations follow IEEE 754 semantics including NaN propagation, infinities, and signed zeros". Lines 153 to 159 write `infinity`, `-infinity`, `nan`, and `x <> x` as a test for NaN.

**Left to later sets.**

- How a representation is chosen, what it holds, and how it rounds. *Taken up by sets 170 and 171.*
- `float x`, `floor`, `ceiling`, `round` and `truncate`, which go between the kinds.
- Whether `%` applies to the real kind.
- Signed zero.

**Found in the chapters, not resolved.**

- **What real division by zero does is stated for one representation only.** The IEEE sentence above covers IEEE. For a posit and for fixed point nothing is said. `numeric-selection.md` §10.3 item 4 asks each construction to establish "the required treatment of signed zero, non-finite values, invalid values such as NaR", and no chapter says what the required treatment is. `platform-predicates.md` line 56: "Division by zero is undecided."
- **By the chapters, what a program does can depend on the representation the compiler picks.** `1.0 / 0.0` would be infinity under IEEE and NaR under a posit.
- `special-attributes-and-types.md` line 244 describes a zero divisor for "(integer)" only.

:::add{key=term.representation kind=term parent=sec.types.meanings forms="representation,representations"}
# representation
The way a [value][term.value] is held when a program runs. The implementation chooses it at [compile time][term.phase.compile-time], and it is not part of the [static type][term.type.static] of the value. A representation of a number holds some numbers of its [numeric kind][term.numeric-kind] and not others.
:::

:::add{key=rule.literal.float-rounded kind=rule parent=sec.types.numeric keyword=SHALL binds=term.party.implementation
       subject=term.lexical-element.token.literal.numeric.float cond=term.numeric-kind.real}
The implementation SHALL give a [float literal][term.lexical-element.token.literal.numeric.float] the value that its decimal has, rounded to a value that the [representation][term.representation] chosen for it holds.
:::

:::add{key=rule.arithmetic.real-rounded kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.arithmetic cond=term.numeric-kind.real}
The implementation SHALL give an [arithmetic operation][term.arithmetic] of the [real kind][term.numeric-kind.real] the value that the operation has on the real numbers, rounded to a value that the [representation][term.representation] chosen for the result holds.
:::

:::add{key=rule.comparison.real-value kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.comparison cond=term.numeric-kind.real}
The implementation SHALL give a [comparison][term.comparison] of the [real kind][term.numeric-kind.real] the [value][term.value] that the comparison has on the real numbers.
:::
