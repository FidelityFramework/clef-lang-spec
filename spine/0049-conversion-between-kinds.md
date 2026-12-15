---
key: spine-0049
title: Spine 49: conversion between the numeric kinds
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** `round` breaks a tie to the even whole number: `round 2.5` is `2` and `round 3.5` is `4`. The alternative considered was away from zero. The rest of the set was not asked about and is treated as accepted.

The twenty-first set of the expression layer. Set 24 says a program does not supply a value of one numeric kind where the other is required. This set gives the five functions that take a number of one kind to the other.

```
conversion                   a function from one numeric kind to the other
├─ integer to real   float a
└─ real to integer   floor a      the greatest whole number not greater than a
                     ceiling a    the least whole number not less than a
                     truncate a   a with its fraction dropped
                     round a      the whole number nearest to a     <- the question
```

Where each entry comes from: `width-inference.md` §7, the table; `ntu-types.md` §6.2; `native-type-universe.md` §2.4 item 3; `rounding.md` §6.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Which functions go between the kinds? | `float`, `floor`, `ceiling`, `round` and `truncate`, and no others | `rule.conversion.supplied` |
| What type has `float a`? | The real kind, with the measure of `a` | `rule.conversion.to-real-type` |
| What type has `floor a` and the other three? | The integer kind, with the measure of `a` | `rule.conversion.to-integer-type` |
| What value has `float a`? | The whole number `a`, rounded to one the representation of the result holds | `rule.conversion.float-value` |
| What value has `floor a`? | The greatest whole number not greater than `a` | `rule.conversion.floor-value` |
| What value has `ceiling a`? | The least whole number not less than `a` | `rule.conversion.ceiling-value` |
| What value has `truncate a`? | `a` with its fraction dropped | `rule.conversion.truncate-value` |
| What value has `round a`? | The whole number nearest to `a`; of two equally near, the even one | `rule.conversion.round-value` |

**The five on the same numbers.**

| `a` | `floor a` | `ceiling a` | `truncate a` | `round a` |
|---|---|---|---|---|
| `3.7` | `3` | `4` | `3` | `4` |
| `-3.7` | `-4` | `-3` | `-3` | `-4` |
| `2.5` | `2` | `3` | `2` | `2` |
| `3.5` | `3` | `4` | `3` | `4` |
| `-2.5` | `-3` | `-2` | `-2` | `-2` |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `1 + 2.0` is refused, and `float 1 + 2.0` is accepted | set 24, `rule.numeric.kind-mismatch`; nothing converts unless the program writes it |
| `float a` is exact where the representation chosen holds `a` | rounding a number the representation holds gives that number |
| Every conversion is total | with no infinity and no NaN (set 47), every real number has a floor |
| `truncate` and integer division round the same way, toward zero | set 44: integer division drops the fraction |
| `round a` and `-(round (-a))` are the same whole number | the even one of `-2` and `-3` is `-2`, as the even one of `2` and `3` is `2` |
| A conversion is an application, and its argument is evaluated as any argument is | set 36 |
| A program can define its own `round`, and from there on the name means that | set 46: shadowing is permitted |

**Six calls I made.**

1. **The word is "conversion".** Three chapters have the heading or sentence "no conversion". They mean that no value changes its representation, which is true here too: a representation is not part of a type (set 24), so there is nothing to write. Going between the kinds is what every language calls a conversion.
2. **One term, and no term for each function.** The five are named in the rules by what a program writes.
3. **The four that go to the integer kind give an `int`.** That is what the chapters say. It is not what the same names do in F#, where each gives a `float`.
4. **A conversion keeps the measure.** `float` of an `int<m>` is a `float<m>`. No chapter says. A numeric type is a kind with a measure (set 24), and a conversion changes the kind.
5. **`round` breaks a tie to the even whole number.** This is the question of the set. No chapter says.
6. **`float` is a type name and a function name.** A type and a function are named in different places, so neither hides the other.

**Left to later sets.**

- `min`, `max`, `clamp` and `abs`, which `width-inference.md` §7 writes beside these. *Corrected 2026-12-13 with set 89:* that section writes `min`, `max` and `clamp`; the word `abs` is not in that chapter.
- `int` applied as a function. It is in no table of conversions. My search found it twice: `int c` on a character (`native-type-universe.md` line 192) and `int windowType` (`ffi-boundary.md` line 701).
- Whether the representation chosen for the result can hold it, as for every integer.
- `Measure.convert`, which goes between measures and not between kinds. *Taken up by set 129.*

**Found in the chapters, not resolved.**

- **The five functions are named on six lines of four chapters, and defined on none.** No chapter says what `floor`, `ceiling`, `truncate` or `round` gives.
- **No chapter says what `round` gives for a number halfway between two whole numbers.**
- **No chapter says whether a conversion keeps the measure.** Every example is of a number with none.
- `width-inference.md` §7 opens "There is no explicit conversion in Clef", and its table four lines later has a row "real to integer" and a row "integer to real".

:::add{key=sec.expressions.conversions kind=section parent=ch.expressions after=sec.expressions.comparison}
# Conversion between the numeric kinds
The functions that take a number of one numeric kind and give a number of the other.
:::

:::add{key=term.conversion kind=term parent=sec.expressions.conversions forms="conversion,conversions"}
# conversion
A function that takes a number of one [numeric kind][term.numeric-kind] and gives a number of the other. A conversion gives a [value][term.value] for every number of the kind it takes.
:::

:::add{key=rule.conversion.supplied kind=rule parent=sec.expressions.conversions keyword=SHALL binds=term.party.implementation
       subject=term.conversion}
The implementation SHALL supply five [conversions][term.conversion] and no others: `float`, from the [integer kind][term.numeric-kind.integer] to the [real kind][term.numeric-kind.real]; and `floor`, `ceiling`, `round` and `truncate`, from the real kind to the integer kind.
:::

:::add{key=rule.conversion.to-real-type kind=rule parent=sec.expressions.conversions keyword=SHALL binds=term.party.implementation
       subject=term.conversion outcome=term.type.static.numeric}
The argument of `float` is required to have a [numeric type][term.type.static.numeric] of the [integer kind][term.numeric-kind.integer], and the implementation SHALL give the result the numeric type of the [real kind][term.numeric-kind.real] that has the [measure][term.measure] of the argument.
:::

:::add{key=rule.conversion.to-integer-type kind=rule parent=sec.expressions.conversions keyword=SHALL binds=term.party.implementation
       subject=term.conversion outcome=term.type.static.numeric}
The argument of `floor`, `ceiling`, `round` or `truncate` is required to have a [numeric type][term.type.static.numeric] of the [real kind][term.numeric-kind.real], and the implementation SHALL give the result the numeric type of the [integer kind][term.numeric-kind.integer] that has the [measure][term.measure] of the argument.
:::

:::add{key=rule.conversion.float-value kind=rule parent=sec.expressions.conversions keyword=SHALL binds=term.party.implementation
       subject=term.conversion cond=term.numeric-kind.integer}
The implementation SHALL give `float a` the whole number that is the [value][term.value] of `a`, rounded to a value that the [representation][term.representation] chosen for the result holds.
:::

:::add{key=rule.conversion.floor-value kind=rule parent=sec.expressions.conversions keyword=SHALL binds=term.party.implementation
       subject=term.conversion cond=term.numeric-kind.real}
The implementation SHALL give `floor a` the greatest whole number that is not greater than the [value][term.value] of `a`.
:::

:::add{key=rule.conversion.ceiling-value kind=rule parent=sec.expressions.conversions keyword=SHALL binds=term.party.implementation
       subject=term.conversion cond=term.numeric-kind.real}
The implementation SHALL give `ceiling a` the least whole number that is not less than the [value][term.value] of `a`.
:::

:::add{key=rule.conversion.truncate-value kind=rule parent=sec.expressions.conversions keyword=SHALL binds=term.party.implementation
       subject=term.conversion cond=term.numeric-kind.real}
The implementation SHALL give `truncate a` the [value][term.value] of `a` with its fraction dropped.
:::

:::add{key=rule.conversion.round-value kind=rule parent=sec.expressions.conversions keyword=SHALL binds=term.party.implementation
       subject=term.conversion cond=term.numeric-kind.real}
The implementation SHALL give `round a` the whole number nearest to the [value][term.value] of `a`, and, where two whole numbers are equally near, the even one of the two.
:::
