---
key: spine-0095
title: Spine 95: zero has no sign
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** a program sees one zero of the real kind, with no sign. The project owner's words: "Yes, one zero".

The sixty-sixth set of the expression layer. The number 95 was first used for a set on `hash`, which was withdrawn. Set 47 left "signed zero" for later, and set 89 left what `abs` gives for a negative zero. Some representations of a real have two zeros, one of each sign, and some have one. This set says what a program sees.

```
representation        zeros it holds
IEEE formats          two: +0 and -0
posit                 one
fixed point           one

a program             one zero, with no sign (decided)
```

Where each entry comes from: sets 47, 79 and 89; `native-type-universe.md` line 144 and `numeric-selection.md` §10.3 item 4, which name signed zeros.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| How many zeros has the real kind? | One (decided) | `rule.real.one-zero` |
| What if the representation chosen holds two? | The implementation lets no difference between them reach the program | the same rule |

**In a program.**

| Written | Gives |
|---|---|
| `-0.0 = 0.0` | `true` |
| `compare (-0.0) 0.0` | `Comparison.Equal` |
| `$"{-0.0}"` | `"0.0"`, whatever representation is chosen |
| `$"{0.0 * -1.0}"` | `"0.0"` |
| `abs (-0.0)` | `0.0` |
| `sqrt (-0.0)` | `0.0`: the argument is zero, which is not negative |
| `1.0 / -0.0` | refused: the divisor is zero (set 47) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| No operation tells the two zeros of an IEEE format apart | comparison is on the real numbers (set 47); division by zero has no value (set 47); the text of a real is that of its value (set 79) |
| What a program does cannot depend, through zero, on the representation chosen | `rule.real.one-zero` |
| Set 47 already nearly said this: every real operation gives "the value that the operation has on the real numbers", which have one zero | `rule.arithmetic.real-rounded` |
| A real has no infinity, no "not a number" and no sign on zero: every value of the real kind is a real number | sets 47 and 83, and this set |

**Two calls I made.**

1. **A program sees one zero.** This was the question of the set, and the answer was yes. It follows the reasoning of set 47 for infinity: a posit has no negative zero, so a program that saw one would depend on a choice it did not write.
2. **One rule, stated as what the implementation keeps from the program.** Where the only representation is an IEEE format, the implementation writes `0.0` for either zero; nothing else in the spine can tell them apart.

**Left to later sets.**

- What crosses a boundary to code not written in Clef, where a negative zero may arrive or be expected.
- The functions that read the stored form of a real (`Bits`), if any applies to a real.

**Found in the chapters, not resolved.**

- **`native-type-universe.md` line 144 says the opposite for IEEE:** where an IEEE format is selected, "all floating-point operations follow IEEE 754 semantics including NaN propagation, infinities, and signed zeros". Set 47 recorded the same sentence against its own calls.
- **`numeric-selection.md` §10.3 item 4 leaves it to each construction:** "The required treatment of signed zero, non-finite values, invalid values such as NaR".
- I searched every chapter for "signed zero", "negative zero", "minus zero" and `-0.0`. Those two lines are all there is.

:::add{key=rule.real.one-zero kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.numeric-kind.real}
The implementation SHALL treat zero of the [real kind][term.numeric-kind.real] as one [value][term.value], with no sign: where the [representation][term.representation] chosen holds more than one zero, no [expression][term.expression] gives a different value for one than for another.
:::
