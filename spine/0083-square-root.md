---
key: spine-0083
title: Spine 83: the square root
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Changed 2026-12-13 with set 125, by decision:** `sqrt` applies to a real of any measure, and the result has every exponent of that measure halved: `sqrt 9.0<m>` is `3.0<m^(1/2)>`. Before, the measure had to be a square. The project owner's words, on whether an exponent is a whole number only: "No, fractions too".

**Decided 2026-12-13:** `sqrt x` is refused where `x` is not proved to be in its range. The project owner's words: "Refused if it is not discharged as positive only". The set was drafted with the obligation backstopped, as that of a division is. It is now a required proof (set 13), for which no guard is defined. I read "positive" as "not negative": `sqrt 0.0` is `0.0`. That reading is mine. The other calls in this set are proposals in their wording.

The fifty-fifth set of the expression layer. Set 47 gave the real kind its four arithmetic operations. The chapters apply one more function to a real, `sqrt`, and give it a type. This set enters it.

```
sqrt x
├─ type        from a real with a measure u to a real with the measure u^(1/2)      (changed with set 125)
├─ value       the square root that is not negative, rounded to one the representation holds
└─ partial     gives a value where x is not negative
```

Where each entry comes from: `units-of-measure.md`, "Numeric Operations with Measures", for the type; `access-kinds.md` line 146 for a use; set 47 for rounding; sets 32 and 44 for a partial operation.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is `sqrt`? | A function the implementation supplies | `rule.sqrt.supplied` |
| What type has it? | From a real with a measure `u` to a real with the measure `u^(1/2)`: every exponent is halved | `rule.sqrt.type` |
| What does `sqrt x` give? | The square root that is not negative, rounded as an arithmetic operation is | `rule.sqrt.value` |
| Does it always give a value? | No. It is partial: only where `x` is not negative | `rule.sqrt.partial` |
| How is its obligation enforced? | It is a required proof: `sqrt x` is refused where `x` is not proved to be not negative. There is no guard | `rule.sqrt.required` (decided) |

**In a program.**

| Written | Gives |
|---|---|
| `sqrt 9.0` | `3.0` |
| `sqrt 2.0` | the square root of 2, rounded; which number that is depends on the representation |
| `sqrt 9.0<m^2>` | `3.0<m>` |
| `sqrt 9.0<m>` | `3.0<m^(1/2)>` (changed with set 125; it was refused) |
| `sqrt 9` | refused: an integer. `sqrt (float 9)` is accepted |
| `sqrt (x * x + y * y)` | accepted where the sum is proved not negative |
| `sqrt (0.0 - 1.0)` | refused: the argument is known to be negative |
| `sqrt x`, with nothing known of `x` | refused (decided) |
| `if x >= 0.0 then sqrt x else 0.0` | accepted: the premise of the branch proves it |
| `sqrt (max 0.0 x)` | accepted: the result of `max` is at least `0.0` (set 82) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `sqrt x` is never negative | `rule.sqrt.value` |
| `sqrt x * sqrt x = x` can be `false` | `rule.sqrt.value` and set 47: each rounds |
| `sqrt` has no effect | it is a function of its argument alone |
| No value of the real kind is "not a number" | `rule.sqrt.partial`: a negative argument gives no value, as a zero divisor gives none (set 47) |

**Four calls I made.**

1. **The obligation was drafted as backstopped,** as that of a division is. This was the question of the set, and the answer was that it is refused where not proved.
2. **Withdrawn 2026-12-13 by the decision of set 125: a measure that is not a square is accepted, and the result has half its exponents.** The call was: a measure that is not a square is refused. `units-of-measure.md` line 257 solves measures over "integer exponent vectors", so a measure has whole powers only and `sqrt 9.0<m>` has no type. No set of the spine has entered the powers of a measure yet.
3. **`sqrt` is on the real kind only.** The chapter's table writes `F`, which it says is `float`.
4. **`log`, `exp`, `sin` and the two-argument arctangent are not entered.** The chapters name them and apply none. *Entered with set 104, by decision of 2026-12-13.*

**Left to later sets.**

- The other functions on reals, when a chapter written for Clef applies one.
- `**`. It is in one list of operators in an inherited section, and applied nowhere. *Entered with set 98, by decision.*
- Which way a representation rounds.

**Found in the chapters, not resolved.**

- **`sqrt` has a type and no rule.** `units-of-measure.md` gives it `F<'U^2> -> F<'U>` in a table. No chapter says what it gives for a negative number.
- **`numeric-selection.md` §9.1 lists `sqrt`, `log`, `exp` and `sin` as work to do** for ranges of reals: "the physics use cases need them".
- **`sqrt` is applied once,** in `access-kinds.md` line 146, on a sum of three squares.
- I searched every chapter for `sqrt`, `pown`, `pow`, `exp`, `log`, `sin` and `cos` applied to an argument, and for `**` between two operands.

:::add{key=rule.sqrt.supplied kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.numeric-kind.real}
The implementation SHALL supply the function `sqrt`, on numbers of the [real kind][term.numeric-kind.real].
:::

:::add{key=rule.sqrt.type kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.numeric-kind.real outcome=term.type.static.numeric}
The argument of `sqrt` is required to have a [numeric type][term.type.static.numeric] of the [real kind][term.numeric-kind.real], and the implementation SHALL give the result the numeric type of the real kind whose [measure][term.measure] is that of the argument with every exponent halved.
:::

:::add{key=rule.sqrt.value kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.numeric-kind.real}
The implementation SHALL give `sqrt x` the square root of the [value][term.value] of `x` that is not negative, rounded to a value that the [representation][term.representation] chosen for the result holds.
:::

:::add{key=rule.sqrt.partial kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.partial}
The implementation SHALL treat `sqrt x` as a [partial][term.partial] operation that gives a [value][term.value] where `x` is not negative.
:::

:::add{key=rule.sqrt.required kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.numeric-kind.real outcome=term.enforcement.static.required}
The implementation SHALL enforce the [obligation][term.obligation] of `sqrt x` as a [required proof][term.enforcement.static.required].
:::
