---
key: spine-0086
title: Spine 86: the remainder of two reals
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** `%` applies to two reals. The project owner's words: "Yes, it applies". The other calls in this set are proposals in their wording.

The fifty-seventh set of the expression layer. Set 44 gave `a % b` its value on integers. Set 47 gave the real kind its other four operations and left this one open: "whether it exists is open". This set closes it.

```
a % b
├─ integer kind     a - (a / b) * b, where a / b drops its fraction          (set 44)
└─ real kind        a - q * b, where q is the quotient with its fraction     (this set)
                    dropped; rounded to one the representation holds
both                partial: b is not zero. Refused unless proved
```

Where each entry comes from: sets 44 and 47; `units-of-measure.md`, "Numeric Operations with Measures", which types the remainder for both kinds.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Does `%` apply to two reals? | Yes | the type rule of set 44 already allows it (decided) |
| What value has it? | `a - q * b`, where `q` is the quotient of `a` by `b` with its fraction dropped; rounded as every real operation is | `rule.remainder.real-value` |
| Is it partial? | Yes: `b` is not zero | `term.arithmetic.remainder`, changed in set 44 |
| How is that enforced? | A required proof, as for a division | `rule.division.required`, which already names the remainder |

**In a program.**

| Written | Gives |
|---|---|
| `7.5 % 2.0` | `1.5` |
| `-7.5 % 2.0` | `-1.5`: the sign of `a`, as on integers |
| `7.5 % -2.0` | `1.5` |
| `angle % 360.0<deg>`, where `angle` is a `float<deg>` | a `float<deg>` between `-360.0<deg>` and `360.0<deg>` |
| `x % 0.0` | refused |
| `x % y`, with nothing known of `y` | refused |
| `7.5 % 2` | refused: two types |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| The result is smaller in size than `b`, and has the sign of `a` or is zero | `rule.remainder.real-value` |
| Both operands have one type, measure included, and the result has it | `rule.arithmetic.additive-type` (set 44) |
| The two kinds agree where both apply: `7.0 % 2.0` is `1.0` and `7 % 2` is `1` | the two value rules |

**Three calls I made.**

1. **`%` applies to reals.** This was the question of the set, and the answer was yes.
2. **The quotient drops its fraction, which rounds toward zero,** as integer division does by the decision on set 44. The other choice rounds toward negative infinity and gives the result the sign of `b`.
3. **The result is rounded once,** like every other real operation (set 47).

**Found in the chapters, not resolved.**

- **The chapter types it and never writes it.** `units-of-measure.md` gives "Addition, subtraction, remainder" the type `N<'U> -> N<'U> -> N<'U>`, where `N` is "either `int` or `float`". Every `%` written in a chapter has integer operands.
- I searched every chapter for `%` between two operands.

:::add{key=rule.remainder.real-value kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.arithmetic.remainder cond=term.numeric-kind.real}
Where `b` is not zero, the implementation SHALL give the [remainder][term.arithmetic.remainder] `a % b` of the [real kind][term.numeric-kind.real] the value of `a - q * b` on the real numbers, where `q` is the quotient of `a` by `b` with its fraction dropped, rounded to a value that the [representation][term.representation] chosen for the result holds.
:::
