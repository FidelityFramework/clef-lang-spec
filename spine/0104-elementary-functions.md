---
key: spine-0104
title: Spine 104: the elementary functions
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** Clef has the thirteen elementary functions that `inference-constraint-solving.md` lists and the spine had not entered. The project owner's words: "Yes, all thirteen". What each means is proposed here; no chapter says.

**Decided 2026-12-13:** `atan2 y x` is refused unless `x` and `y` are proved not both zero. The project owner's words: "Yes, refused". The other calls in this set are proposals in their wording.

**Changed 2026-12-14 with set 143, by decision:** the entry for an elementary function now counts twenty, adding `asinPi`, `acosPi`, `atanPi` and `atan2Pi` (set 143).

**Changed 2026-12-13 with set 106, by decision:** the entry for an elementary function counts sixteen, with `sinPi`, `cosPi` and `tanPi`. `rule.elementary.supplied` says "the thirteen of this set"; set 106 supplies the other three. `rule.elementary.type` still excepts only `atan2`, and set 106 gives the three the same type.

The seventy-fifth set of the expression layer. Sets 83 and 98 left `exp`, `log`, `sin` and `cos`. They are functions on numbers of the real kind, as `sqrt` is.

```
elementary function                       argument and result: the real kind, measure 1
├─ exponential      exp   log   log10     log, log10: a value where the argument is greater than zero
├─ trigonometric    sin   cos   tan       the argument is an angle in radians. Total
├─ inverse          asin  acos            a value where the argument is from -1 to 1
│                   atan                  total
│                   atan2 y x             the two arguments have one measure, whatever it is
│                                         a value where x and y are not both zero        (decided)
└─ hyperbolic       sinh  cosh  tanh      total
```

Where each entry comes from: `inference-constraint-solving.md` lines 105 to 107, for the names; sets 32, 47, 83 and 98, for the form of the rules.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Which functions? | The thirteen above, with names in lower case | `rule.elementary.supplied` |
| What type has each? | From a real with the measure `1` to a real with the measure `1` | `rule.elementary.type` |
| And `atan2`? | Two reals of one numeric type, with any measure, to a real with the measure `1` | `rule.elementary.atan2-type` |
| What value? | The value of the function on the real numbers, rounded as an arithmetic operation is | four rules, one for each branch of the tree |
| Which are partial? | `log`, `log10`, `asin`, `acos` and `atan2` | `rule.elementary.partial` |
| How are the obligations enforced? | Each is a required proof, as for `sqrt` | `rule.elementary.required` |

**In a program.**

| Written | Gives |
|---|---|
| `exp 0.0` | `1.0` |
| `log 1.0` | `0.0` |
| `log10 1000.0` | `3.0` |
| `log x`, with nothing known of `x` | refused |
| `if x > 0.0 then log x else 0.0` | accepted: the premise of the branch proves it |
| `sin 0.0`, `cos 0.0` | `0.0`, `1.0` |
| `sin 30.0` | the sine of 30 radians |
| `sin side`, where `side` is a `float<m>` | refused: the argument has a measure |
| `exp 1` | refused: an integer. `exp 1.0` is accepted |
| `asin 2.0` | refused: known to be outside `-1` to `1` |
| `atan 1.0 * 4.0` | π, rounded twice |
| `atan2 dy dx`, both `float<m>` | a `float`: the angle of the point `(dx, dy)` |
| `atan2 dy seconds`, a `float<m>` and a `float<s>` | refused: two measures |
| `atan2 0.0 0.0` | refused: known to be both zero |
| `atan2 y x`, with nothing known of either | refused: both may be zero |
| `if x > 0.0 then atan2 y x else 0.0` | accepted |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| None of the thirteen has an effect | each is a function of its arguments alone |
| `log (exp x) = x` can be `false` | each rounds (set 47) |
| An angle is a number with no measure | `rule.elementary.type` |
| A ratio of two lengths may be given to `sin`, and a length may not | the quotient of measures (set 44) |
| `tan x` is `sin x / cos x` on the real numbers, and yet needs no proof that `cos x` is not zero | call 3 |

**Seven calls I made.**

1. **`atan2 y x` has no value where both arguments are zero, and that is a required proof.** This was the question of the set, and the answer was yes.
2. **`atan2` takes two arguments of one measure, whatever it is.** Its commonest use is on two lengths, and their ratio has no measure. The other twelve take the measure `1`.
3. **`tan` is total.** On the real numbers it has no value at the odd multiples of π/2. Those are irrational, and I have assumed that no representation holds an irrational number. If one can, `tan` is partial.
4. **Angles are in radians and have no measure.** `units-of-measure.md` rules out a measure for it by conversion: a scale between measures "SHALL contain only exact positive rational scales", and it names "π / 180 for degrees to radians" as excluded.
5. **Lower-case names,** as `sqrt` and `abs` have. The table writes `Sin` and `Log10`, as names of members.
6. **How near the rounded value is to the true one is not said here.** Sets 47 and 83 say "rounded to a value that the representation holds" and no more. For these functions the nearest value is hard to compute, so the representation layer has a decision to make. *Noted 2026-12-13:* `rounding.md` line 26 says a posit follows the one rounding algorithm of the Posit Standard (2022). That standard defines each of these functions as its value "rounded", and has a section, 5.9, on "functions that do not round correctly for all arguments", which I have not read.
7. **"Elementary function" is the term,** with four terms under it for the branches of the tree.

**Left to later sets.**

- A name for π. No chapter of Clef's own has one; `Math.PI` is in an inherited section.
- A result too large for its representation, such as `exp 1000.0`. With the range of a power (set 98), for the representation layer.
- Which of two near values a function gives, and whether it is the same on every target.

**Found in the chapters, not resolved.**

- **The table is the only place that lists them.** `inference-constraint-solving.md` lines 105 to 107: "intrinsic static operations" of the real kind. It has no types, values or ranges.
- **`numeric-selection.md` line 211 names four** as work its analysis needs: "Transcendentals (`sqrt`, `log`, `exp`, `sin`) — the physics use cases need them." Set 83 recorded that line.
- **No chapter applies any of the thirteen to an argument.** I searched every chapter for each name in lower case followed by an argument. `exp (` and `log n` occur, as a helper of a translation and as a measure of cost.
- **No chapter says "radians"** apart from the sentence on measures quoted in call 4.

:::add{key=term.elementary-function kind=term parent=sec.expressions.operators after=term.operator-definition forms="elementary function,elementary functions"}
# elementary function
One of twenty functions on numbers of the [real kind][term.numeric-kind.real] that the implementation supplies: `exp`, `log`, `log10`, `sin`, `cos`, `tan`, `asin`, `acos`, `atan`, `atan2`, `sinh`, `cosh` and `tanh`, `sinPi`, `cosPi` and `tanPi` (set 106), and `asinPi`, `acosPi`, `atanPi` and `atan2Pi` (set 143).
:::

:::add{key=term.elementary-function.exponential kind=term parent=term.elementary-function forms="exponential function,exponential functions"}
# exponential function
One of `exp`, `log` and `log10`: the exponential, the natural logarithm, and the logarithm to the base ten.
:::

:::add{key=term.elementary-function.trigonometric kind=term parent=term.elementary-function after=term.elementary-function.exponential forms="trigonometric function,trigonometric functions"}
# trigonometric function
One of `sin`, `cos` and `tan`. Its argument is an angle in radians.
:::

:::add{key=term.elementary-function.inverse-trigonometric kind=term parent=term.elementary-function after=term.elementary-function.trigonometric forms="inverse trigonometric function,inverse trigonometric functions"}
# inverse trigonometric function
One of `asin`, `acos`, `atan` and `atan2`. Its result is an angle in radians.
:::

:::add{key=term.elementary-function.hyperbolic kind=term parent=term.elementary-function after=term.elementary-function.inverse-trigonometric forms="hyperbolic function,hyperbolic functions"}
# hyperbolic function
One of `sinh`, `cosh` and `tanh`.
:::

:::add{key=rule.elementary.supplied kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.elementary-function}
The implementation SHALL supply the thirteen [elementary functions][term.elementary-function] of this set, on numbers of the [real kind][term.numeric-kind.real].
:::

:::add{key=rule.elementary.type kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.elementary-function outcome=term.type.static.numeric}
The argument of an [elementary function][term.elementary-function] other than `atan2` is required to have the [numeric type][term.type.static.numeric] of the [real kind][term.numeric-kind.real] with the [measure][term.measure] `1`, and the implementation SHALL give the result that type.
:::

:::add{key=rule.elementary.atan2-type kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.elementary-function.inverse-trigonometric outcome=term.type.static.numeric}
The two arguments of `atan2` are required to have one [numeric type][term.type.static.numeric] of the [real kind][term.numeric-kind.real], and the implementation SHALL give the result the numeric type of the real kind with the [measure][term.measure] `1`.
:::

:::add{key=rule.elementary.exponential-value kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.elementary-function.exponential}
The implementation SHALL give an [exponential function][term.elementary-function.exponential] its [value][term.value] on the real numbers, rounded to a value that the [representation][term.representation] chosen for the result holds: for `exp a`, the number e to the power `a`; for `log a`, the power to which e is raised to give `a`; for `log10 a`, the power to which ten is raised to give `a`.
:::

:::add{key=rule.elementary.trigonometric-value kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.elementary-function.trigonometric}
The implementation SHALL give `sin a`, `cos a` and `tan a` the sine, the cosine and the tangent of the angle of `a` radians, each a [trigonometric function][term.elementary-function.trigonometric], rounded to a value that the [representation][term.representation] chosen for the result holds.
:::

:::add{key=rule.elementary.inverse-value kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.elementary-function.inverse-trigonometric}
The implementation SHALL give an [inverse trigonometric function][term.elementary-function.inverse-trigonometric] an angle in radians, rounded to a value that the [representation][term.representation] chosen for the result holds: for `asin a`, the angle from -π/2 to π/2 whose sine is `a`; for `acos a`, the angle from 0 to π whose cosine is `a`; for `atan a`, the angle between -π/2 and π/2 whose tangent is `a`; and for `atan2 y x`, the angle, greater than -π and at most π, from the positive x axis to the point `(x, y)`.
:::

:::add{key=rule.elementary.hyperbolic-value kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.elementary-function.hyperbolic}
The implementation SHALL give `sinh a`, `cosh a` and `tanh a` the hyperbolic sine, cosine and tangent of `a`, each a [hyperbolic function][term.elementary-function.hyperbolic], rounded to a value that the [representation][term.representation] chosen for the result holds.
:::

:::add{key=rule.elementary.partial kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.partial}
The implementation SHALL treat as [partial][term.partial] operations `log a` and `log10 a`, which give a [value][term.value] where `a` is greater than zero; `asin a` and `acos a`, which give a value where `a` is not less than `-1` and not greater than `1`; and `atan2 y x`, which gives a value where `x` and `y` are not both zero.
:::

:::add{key=rule.elementary.required kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.elementary-function outcome=term.enforcement.static.required}
The implementation SHALL enforce the [obligation][term.obligation] of an [elementary function][term.elementary-function] that is [partial][term.partial] as a [required proof][term.enforcement.static.required].
:::
