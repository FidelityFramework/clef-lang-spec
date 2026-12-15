---
key: spine-0106
title: Spine 106: sinPi, cosPi and tanPi
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** Clef has `sinPi`, `cosPi` and `tanPi`. The project owner's words: "Yes, all three". Set 104's entry for an elementary function was changed the same day. The other calls in this set are proposals in their wording.

The seventy-seventh set of the expression layer. Set 105 decided that each use of `pi` is rounded to its own representation. So `sin (x * pi)` rounds three times: π, the product, and the sine. The Standard for Posit Arithmetic (2022) lists three functions that round once, because π never becomes a number in the argument. No chapter has them, so this set asks whether Clef does.

```
the sine of an angle
├─ sin a          a is in radians                                                (set 104)
│  └─ sin (x * pi)      three roundings: pi, the product, the sine
└─ sinPi x        x is in half turns: the sine of π times x                      (decided)
   └─ one rounding, of the result.   sinPi 1.0 is exactly 0.0

half-turn function            sinPi   cosPi   tanPi
├─ sinPi, cosPi               total
└─ tanPi x                    a value where x is not a whole number and a half:   0.5, 1.5, -0.5, …
```

Where each entry comes from: the Standard for Posit Arithmetic (2022), which lists `sinPi`, `cosPi` and `tanPi` and defines each as the function of π times its argument, "rounded"; sets 104 and 105.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Has Clef `sinPi`, `cosPi` and `tanPi`? | Yes (decided) | `rule.half-turn.supplied` |
| What type has each? | From a real with the measure `1` to a real with the measure `1` | `rule.half-turn.type` |
| What value? | The sine, cosine or tangent of π times the argument, on the real numbers, rounded once | `rule.half-turn.value` |
| Which is partial? | `tanPi`: it has no value where the argument is a whole number and a half | `rule.half-turn.partial` |
| How is that enforced? | As a required proof | `rule.elementary.required` (set 104): these are elementary functions |

**In a program.**

| Written | Gives |
|---|---|
| `sinPi 1.0` | exactly `0.0` |
| `sin pi` | a number near `0.0` (set 105) |
| `sinPi 0.5` | exactly `1.0` |
| `cosPi 1.0` | exactly `-1.0` |
| `cosPi 0.5` | exactly `0.0` |
| `sinPi (degrees / 180.0)` | the sine of an angle in degrees: two roundings, where `sin (degrees * pi / 180.0)` has four |
| `sinPi 0.25` | the square root of one half, rounded once |
| `tanPi 0.25` | exactly `1.0` |
| `tanPi 0.5` | refused: known to have no value |
| `tanPi x`, with nothing known of `x` | refused |
| `if -0.5 < x && x < 0.5 then tanPi x else 0.0` | accepted |
| `sinPi side`, where `side` is a `float<m>` | refused: the argument has a measure |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| A whole number of half turns gives an exact result: `sinPi` of a whole number is `0.0` | `rule.half-turn.value`: the value on the real numbers is zero, and zero needs no rounding |
| `tanPi` is partial where `tan` is total | `0.5` is a number a representation holds; π/2 is not (call 3 of set 104) |
| None of the three has an effect | each is a function of its argument alone |

**Five calls I made.**

1. **Clef has the three.** This was the question of the set, and the answer was yes. They follow from your decision on `pi`: a program that wants one rounding has no other way to get it.
2. **`tanPi` is partial, and its obligation is a required proof,** as you decided for `sqrt`, `log` and `atan2`.
3. **The names are those of the posit standard,** with a capital `P`. Sets 74 and 94 already have names in that form, such as `requireQualifiedAccess`.
4. **"Half-turn function" is the term,** under "elementary function", beside "trigonometric function". I did not find a usual name; the standards give the three functions no common one.
5. **The inverse functions are not entered.** I believe the same standard has functions that give an angle in half turns, but I have not checked it.

**Set 104 is changed.** Its entry for "elementary function" said there are thirteen and listed them. It now says sixteen.

**Left to later sets.**

- The inverse functions that give an angle in half turns. *Taken up by set 143.*
- What the posit standard requires of the rounding of these functions. Its section 5.9 is on "functions that do not round correctly for all arguments", which I have not read.

**Found in the chapters, not resolved.**

- **No chapter names `sinPi`, `cosPi` or `tanPi`.** I searched every chapter for `sinpi` and `cospi` in any case. The table of `inference-constraint-solving.md` has `Sin`, `Cos` and `Tan` only.
- **The chapters cite the standard that lists them.** `rounding.md` line 26: a posit follows "the Posit Standard 2022".

:::add{key=term.elementary-function.half-turn kind=term parent=term.elementary-function after=term.elementary-function.hyperbolic forms="half-turn function,half-turn functions"}
# half-turn function
One of `sinPi`, `cosPi` and `tanPi`: the sine, the cosine and the tangent of an angle that is given in half turns, so that `1.0` is the angle π radians.
:::

:::add{key=rule.half-turn.supplied kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.elementary-function.half-turn}
The implementation SHALL supply the three [half-turn functions][term.elementary-function.half-turn], on numbers of the [real kind][term.numeric-kind.real].
:::

:::add{key=rule.half-turn.type kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.elementary-function.half-turn outcome=term.type.static.numeric}
The argument of a [half-turn function][term.elementary-function.half-turn] is required to have the [numeric type][term.type.static.numeric] of the [real kind][term.numeric-kind.real] with the [measure][term.measure] `1`, and the implementation SHALL give the result that type.
:::

:::add{key=rule.half-turn.value kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.elementary-function.half-turn}
The implementation SHALL give `sinPi a`, `cosPi a` and `tanPi a`, each a [half-turn function][term.elementary-function.half-turn], the sine, the cosine and the tangent of the angle of π times `a` radians, computed on the real numbers from the [value][term.value] of `a`, and rounded once, to a value that the [representation][term.representation] chosen for the result holds.
:::

:::add{key=rule.half-turn.partial kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.partial}
The implementation SHALL treat `tanPi a` as a [partial][term.partial] operation that gives a [value][term.value] where `a` is not the sum of a whole number and one half.
:::
