---
key: spine-0143
title: Spine 143: asinPi, acosPi, atanPi and atan2Pi
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** Clef supplies `asinPi`, `acosPi`, `atanPi` and `atan2Pi` (with `atan2Pi` polymorphic over any single measure, matching `atan2`). The project owner's words: "1.". Set 104's count of elementary functions was updated from sixteen to twenty the same day. The alternative considered was no inverse half-turn functions. The other calls in this set are proposals in their wording.

The hundred-and-fourteenth set of the expression layer. Set 106 decided that Clef has `sinPi`, `cosPi` and `tanPi` (rounding once on angles in half-turns), and left the inverse functions that return an angle in half-turns. Both IEEE 754-2019 and the Posit Standard (2022) define `asinPi`, `acosPi`, `atanPi` and `atan2Pi`: each gives the inverse trigonometric value divided by π on the real numbers, rounded once.

```
inverse half-turn function       asinPi   acosPi   atanPi   atan2Pi          (decided)
├─ asinPi x                      arcsin(x) / π in [-0.5, 0.5]; partial: -1 <= x <= 1
├─ acosPi x                      arccos(x) / π in [0, 1];      partial: -1 <= x <= 1
├─ atanPi x                      arctan(x) / π in (-0.5, 0.5); total
└─ atan2Pi y x                   atan2(y, x) / π in (-1, 1];   two arguments of one measure; partial: not both zero
```

Where each entry comes from: IEEE 754-2019 and the Posit Standard (2022); sets 104, 105 and 106.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Has Clef `asinPi`, `acosPi`, `atanPi` and `atan2Pi`? | Yes (decided) | `rule.inverse-half-turn.supplied` |
| What type has each? | `float -> float` for the first three; `float<'u> -> float<'u> -> float` for `atan2Pi` | `rule.inverse-half-turn.type`, `rule.inverse-half-turn.atan2pi-type` |
| What value? | The inverse trigonometric value divided by π on the real numbers, rounded once | `rule.inverse-half-turn.value` |
| Which are partial? | `asinPi` and `acosPi` (argument from `-1` to `1`), and `atan2Pi` (arguments not both zero) | `rule.inverse-half-turn.partial` |
| How are those obligations enforced? | As required proofs | `rule.elementary.required` (set 104): these are elementary functions |

**In a program.**

| Written | Gives |
|---|---|
| `asinPi 1.0` | exactly `0.5` |
| `asinPi (-1.0)` | exactly `-0.5` |
| `acosPi (-1.0)` | exactly `1.0` |
| `acosPi 0.0` | exactly `0.5` |
| `atanPi 1.0` | exactly `0.25` |
| `atan2Pi 1.0<m> 0.0<m>` | exactly `0.5` |
| `atan2Pi 0.0<m> (-1.0<m>)` | exactly `1.0` |
| `atan2Pi 0.0 0.0` | refused: both arguments are zero |
| `asinPi 2.0` | refused: outside `-1` to `1` |
| `asinPi x / 1.0` vs `asin x / pi` | `asinPi 1.0` is exact `0.5` (one rounding); `asin 1.0 / pi` rounds three times |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Exact rational half-turns (`0.0`, `0.25`, `0.5`, `-0.5`, `1.0`) come out exact with no rounding error from `pi` | `rule.inverse-half-turn.value` |
| `atan2Pi` accepts two reals of any single measure (`float<m>`, `float<km>`, `float<1>`), matching `atan2` | `rule.inverse-half-turn.atan2pi-type` and set 104 |
| None of the four has an effect | each is a function of its arguments alone |

**Four calls I made.**

1. **Clef has all four (`asinPi`, `acosPi`, `atanPi`, `atan2Pi`).** This was the question of the set, and it is decided so. They are the exact duals of Set 106's `sinPi`, `cosPi`, `tanPi`, and give exact half-turn angles without dividing by rounded `pi`.
2. **`atan2Pi` accepts any single measure on both arguments,** matching `atan2` (set 104): two lengths give a dimensionless half-turn angle.
3. **Domain obligations match Set 104's `asin`, `acos`, `atan2`:** `-1 <= x <= 1` for `asinPi`/`acosPi`, not both zero for `atan2Pi`, all enforced as required proofs (`rule.elementary.required`).
4. **"Inverse half-turn function" is the term,** under `term.elementary-function`, mirroring `term.elementary-function.half-turn` (set 106). If accepted, set 104's count of elementary functions will be updated from sixteen to twenty.

**The alternative.** No inverse half-turn functions; a program writes `asin x / pi`, `acos x / pi`, `atan x / pi`, or `atan2 y x / pi` (accepting the extra roundings through `pi`).

**Left to later sets.**

- Updating set 104's count of elementary functions (from 16 to 20) once decided.
- Exact rounding requirements on posits/IEEE, with the representation layer (as in set 106).

**Found in the chapters, not resolved.**

- **No chapter names `asinPi`, `acosPi`, `atanPi` or `atan2Pi`.** As set 106 noted for `sinPi`/`cosPi`/`tanPi`, `rounding.md` line 26 cites the Posit Standard (2022), which defines them.

:::add{key=term.elementary-function.inverse-half-turn kind=term parent=term.elementary-function after=term.elementary-function.half-turn forms="inverse half-turn function,inverse half-turn functions"}
# inverse half-turn function
One of `asinPi`, `acosPi`, `atanPi` and `atan2Pi`: the inverse sine, cosine and tangent giving an angle in half turns, so that `1.0` is the angle π radians.
:::

:::add{key=rule.inverse-half-turn.supplied kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.elementary-function.inverse-half-turn outcome=term.scope}
The implementation SHALL supply the four [inverse half-turn functions][term.elementary-function.inverse-half-turn] in [scope][term.scope] throughout every program.
:::

:::add{key=rule.inverse-half-turn.type kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.elementary-function.inverse-half-turn outcome=term.type.static.numeric}
The implementation SHALL give each [inverse half-turn function][term.elementary-function.inverse-half-turn] other than `atan2Pi` the [function type][term.type.static.function] from a [numeric type][term.type.static.numeric] of the [real kind][term.numeric-kind.real] with the [measure][term.measure] `1` to that same type.
:::

:::add{key=rule.inverse-half-turn.atan2pi-type kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.elementary-function.inverse-half-turn outcome=term.type.static.numeric}
The implementation SHALL give `atan2Pi` the [function type][term.type.static.function] taking two arguments of one [numeric type][term.type.static.numeric] of the [real kind][term.numeric-kind.real], with any [measure][term.measure], to the numeric type of the real kind with the measure `1`.
:::

:::add{key=rule.inverse-half-turn.value kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.elementary-function.inverse-half-turn}
Where an [inverse half-turn function][term.elementary-function.inverse-half-turn] has a [value][term.value], the implementation SHALL give it the value on the real numbers of the corresponding [inverse trigonometric function][term.elementary-function.inverse-trigonometric] divided by π, rounded once to a value that the [representation][term.representation] chosen for the result holds.
:::

:::add{key=rule.inverse-half-turn.partial kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.partial}
The implementation SHALL treat `asinPi` and `acosPi` as [partial][term.partial] operations that give a [value][term.value] where the argument is not less than `-1` and not greater than `1`, and `atan2Pi` as a partial operation that gives a value where its two arguments are not both zero.
:::
