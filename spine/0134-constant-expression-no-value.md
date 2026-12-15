---
key: spine-0134
title: Spine 134: a constant expression that has no value
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** a real constant expression that has no value on the real numbers is refused everywhere, even inside an unreachable branch. The project owner's words: "2. Bad smells are bad smells. We will not indulge it". The set was drafted to leave unreachable branches to their partial-operation obligation and rewritten for the decision. The other calls in this set are proposals in their wording.

The hundred-and-fifth set of the expression layer. Set 126 allowed a real constant expression with no `pi` as the exponent of a power on a base with a measure (`side ** 0.5`), and left `side ** (1.0 / 0.0)`: a real constant expression that has no value on the real numbers. Set 107 defined what value a real constant expression has, and did not say what happens when it has none. Set 98 allowed an integer constant expression as the exponent (`side ** 2`), and did not say what happens to `side ** (1 / 0)`.

```
a constant expression with no value                              1.0 / 0.0   1 / 0   2.0 ** -1
├─ real constant expression with no value on the real numbers    1.0 / 0.0   1.0 / (0.5 - 0.5)   2.0 ** -1
│  ├─ refused everywhere, even in an unreachable branch          if false then 1.0 / 0.0 else 2.0     (decided)
│  └─ or governed by its obligation where it stands                                                   (not chosen)
└─ integer constant expression with no value
   ├─ enumeration constant or header function                    refused                              (set 77)
   ├─ literal definition                                         refused                              (set 87)
   └─ exponent of a power on a base with a measure               side ** (1 / 0)   refused            (this set)
```

Where each entry comes from: the decision; sets 32, 44, 47, 77, 87, 98, 107 and 126. No chapter states what happens to a real constant expression with a zero divisor or a measure-bearing power with a constant exponent that has no value.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| May a program write a real constant expression that has no value on the real numbers? | No, refused everywhere, even in an unreachable branch (decided) | `rule.real-constant.must-have-value` |
| May the exponent of `side ** b` (where `side` has a measure other than `1`) be an integer constant expression with no value? | No, refused even in an unreachable branch | `rule.power.measure-exponent-has-value` |

**In a program.** `side` is a `float<m>` proved greater than zero.

| Written | Gives |
|---|---|
| `side ** (1.0 / 0.0)` | refused: the real constant expression has no value on the real numbers |
| `side ** (1.0 / (0.5 - 0.5))` | refused: `0.5 - 0.5` is zero on the real numbers |
| `side ** (2.0 ** -1)` | refused: a negative integer exponent has no value (set 98) |
| `side ** (1 / 0)` | refused: integer division by zero has no value |
| `side ** (2 ** -1)` | refused: negative integer exponent has no value |
| `if false then 1.0 / 0.0 else 2.0` | refused: `1.0 / 0.0` is a real constant expression with no value |
| `if false then side ** (1.0 / 0.0) else side` | refused |
| `let x = 1.0 / (0.1 + 0.2 - 0.3)` | refused: `0.1 + 0.2 - 0.3` is exact zero on the real numbers (set 107) |
| `let literal Bad = 1.0 / 0.0` | refused (already refused by set 107, and by this set) |
| `if false then 1 / 0 else 2` | `2`: `1 / 0` is not a real constant expression, and is unreachable (sets 32 and 44) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Every accepted real constant expression has a value on the real numbers, so set 107's rounding rule applies to every one of them | `rule.real-constant.must-have-value` |
| Every accepted constant exponent of a power on a measured base has a value, so set 98 and set 126 always determine the measure of the result | `rule.real-constant.must-have-value` and `rule.power.measure-exponent-has-value` |
| `1.0 / (0.1 + 0.2 - 0.3)` is refused even if binary rounding of `0.1 + 0.2` would not equal `0.3` | a real constant expression is evaluated on the real numbers (set 107) |

**Three calls I made.**

1. **A real constant expression with no value is refused everywhere.** This was the question of the set. I recommended leaving unreachable branches to their partial-operation obligation, and it is decided the other way: no real constant expression with no value is accepted anywhere.
2. **An integer constant exponent with no value on a measured base is also refused.** Set 98 allowed `side ** (1 / 0)` by the letter of `rule.power.measure-needs-constant`, and `rule.power.measure-exponent-has-value` closes it cleanly.
3. **Two diagnostics with names and no codes,** one for a real constant expression with no value and one for a measure-bearing power whose integer constant exponent has no value.

**The alternative, not chosen.** Refuse a real constant expression with no value only where its value is needed at compile time (`let literal`, `side ** b`), and elsewhere govern it by its partial-operation obligation where it stands (so `if false then 1.0 / 0.0 else 2.0` would be accepted, like `if false then 1 / 0 else 2`).

**Left to later sets.**

- Whether a closed integer division by zero such as `if false then 1 / 0 else 2` should likewise be refused unconditionally (parallel to this decision on real constant expressions).

**Found in the chapters, not resolved.**

- **No chapter addresses real constant folding or division by zero in a constant exponent.** Set 107 noted that no chapter states whether real constants are computed before rounding, and set 126 noted that `**` on a measured base with a real exponent is not in `units-of-measure.md`.

:::add{key=diag.real-constant.no-value kind=diagnostic parent=sec.expressions.operators after=diag.power.measure-needs-constant code=CLEF4036}
# real constant expression with no value
A real constant expression has no value on the real numbers.
:::

:::add{key=diag.power.measure-exponent-no-value kind=diagnostic parent=sec.expressions.operators after=diag.real-constant.no-value code=CLEF4035}
# exponent with no value
The exponent of a power on a base with a measure other than `1` is a constant expression that has no value.
:::

:::add{key=rule.real-constant.must-have-value kind=rule parent=sec.expressions.operators keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.real-constant raises=diag.real-constant.no-value}
A program SHALL NOT write a [real constant expression][term.expression.real-constant] that has no [value][term.value] on the real numbers.
:::

:::add{key=rule.power.measure-exponent-has-value kind=rule parent=sec.expressions.operators keyword="SHALL NOT" binds=term.party.program
       subject=term.arithmetic.power raises=diag.power.measure-exponent-no-value}
A program SHALL NOT write a [power][term.arithmetic.power] `a ** b` in which `a` has a [measure][term.measure] other than `1` and `b` is a [constant expression][term.expression.constant] that has no [value][term.value].
:::
