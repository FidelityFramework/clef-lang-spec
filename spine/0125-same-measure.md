---
key: spine-0125
title: Spine 125: when two measures are the same
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** the exponent of a measure may be a fraction, and `sqrt 9.0<m>` is accepted. The project owner's words: "No, fractions too". The set was drafted with whole exponents only, as Clef's chapter has them, and was rewritten the same day: the rule that refused an equation with no whole answer, and the diagnostic `CCS8041`, are removed. Sets 26, 83, 98 and 124 are changed to match. The other calls in this set are proposals in their wording.

The ninety-sixth set of the expression layer, and the sixteenth on inference. Set 26 gave the form of a measure and left "when two measures are the same". Sets 114 and 115 left "when two types with measure variables are the same". Set 24 refuses a value of one measure where a different one is required, and no set said when two are different.

```
measure
├─ written          1    m    m s    m * s    m / s    m^2    m^(1/2)    'u                 (set 26, changed)
├─ the same as      another measure in which every name and every variable has the same exponent
│  ├─ m s      and  s m            the same
│  ├─ m * m    and  m^2            the same
│  ├─ m / m    and  1              the same
│  ├─ m^(2/4)  and  m^(1/2)        the same
│  └─ m        and  s              different: CCS8040                                       (set 24)
└─ an exponent is   a whole number or a fraction of two whole numbers                       (decided)
   ├─ sqrt 9.0<m>                  3.0<m^(1/2)>
   └─ 'u^2 required to be m        'u is m^(1/2)
```

Where each entry comes from: the decision; `units-of-measure.md`, "Relations of Measures"; sets 24, 26, 83, 114 and 115.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| When are two measures the same? | Where every name of a measure and every measure variable has the same exponent in both | `rule.measure.same` |
| What is the exponent of a name in a measure? | The sum of the exponents it is multiplied in with, less those it is divided out with. A name alone has `1`, and `M^q` multiplies each exponent in `M` by `q` | the same rule |
| May an exponent be a fraction? | Yes (decided) | `rule.measure.fraction-exponent` |
| How is one written? | In parentheses: `m^(1/2)`, `m^(-3/2)` | set 26, `gram.exponent` |
| May the lower number be zero? | No | `rule.measure.exponent-denominator` |

**In a program.** `m` and `s` are measures. I ran the F# column.

| Written | Gives | F# |
|---|---|---|
| `1.0<m s> + 1.0<s m>` | `2.0<m s>` | the same |
| `1.0<m/m> + 1.0` | `2.0` | the same |
| `1.0<m> + 1.0<s>` | refused: `m` and `s` are different | refused |
| `let a = 2.0<m^(1/2)> in a * a` | `4.0<m>` | the same |
| `1.0<m^(2/4)> + 2.0<m^(1/2)>` | `3.0<m^(1/2)>` | the same |
| `1.0<m^(1/0)>` | refused | refused: "Denominator must not be 0 in unit-of-measure exponent" |
| `1.0<m^1/2>` | refused: after `^1` the `/` divides by a measure, and `2` is not one | refused |
| `sqrt 9.0<m^2>` | `3.0<m>` | the same |
| `sqrt 2.0<m>` | a `float<m^(1/2)>` | the same |
| `let g (x: float<'u^2>) = x`, and then `g 1.0<m>` | `1.0<m>`: `'u` is `m^(1/2)` | the same |
| `let f (x: float<'u>) (y: float<'v>) (z: float<'u 'v>) = x * y + z` | accepted: the product has the measure of `z` | the same |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| The order and the grouping of a product of measures do not count | `rule.measure.same` counts exponents only |
| `sqrt` applies to a real of any measure | set 83, changed: the result has every exponent halved |
| Two measures with one variable between them can always be made the same, unless the variable drops out | with fractions, `'u^n` required to be `M` gives `'u` the measure `M^(1/n)` |
| `float<'u^2>` stands for every measure, as `float<'u>` does | every measure is the square of one |
| A measure variable can be given a measure that has another variable in it | set 115: unification fixes nothing that is not required. In `'u 'v` required to be `m s`, `'v` is `m s / 'u` |

**Five calls I made.**

1. **"Exponent", and not "power".** "Power" is the operation `a ** b` (set 98).
2. **A fraction is written in parentheses,** as F# writes it. Without them `m^1/2` would read as a division.
3. **A lower number of zero is refused, with a diagnostic that has a name and no code.**
4. **`sqrt` halves every exponent.** Set 83 is changed so. A power with a fraction as its exponent, on a number with a measure, was left here and is entered by set 126.
5. **Abbreviations and scales are left out.** A measure defined as another, `measure b = a * a`, is the same as it; one defined with a scale, `measure km = 1000 * m`, is not. Both need the definition of a measure, which is not entered.

**Changed in earlier sets.**

- Set 26: `gram.exponent` is added, and `gram.measure-power` uses it.
- Set 83: `rule.sqrt.type` takes a real of any measure and halves every exponent.
- Set 98: one row, on `side ** 0.5`, no longer says "where the measure is a square".
- Set 124: the type of `let r x = sqrt x` is `float<'u> -> float<'u^(1/2)>`.

**Left to later sets.**

- The definition of a measure, an abbreviation, a scale and a dimension. *The definition and the abbreviation are taken up by set 127.*
- How a measure that the implementation finds is written out. *Settled 2026-12-14 by set 148.*
- A measure variable bounded by a dimension.
- A power, `a ** b`, with a fraction as its exponent on a number with a measure. *Settled 2026-12-13 by set 126.*

**Found in the chapters, not resolved.**

- **Clef's own chapter has whole exponents, and the decision differs.** `units-of-measure.md`, "Constraint Solving": measure equalities "SHALL be solved by Hermite normal form over ℤ". "Sorts, Dimensions, and the Dimension Homomorphism": measures are "the free Abelian group … generated by base `measure` declarations, with integer exponents", and so are dimensions. The chapter's table gives `sqrt` the type `F<'U^2> -> F<'U>`.
- **Two codes of the catalogue now have no use.** `error-handling.md` line 324 lists, for `CCS8040` to `CCS8050`, "no integer solution" and "rational exponent". With fractions the first cannot happen and the second is not an error.
- **The catalogue has a code that set 117 leaves no use for.** The same line lists "unresolved at a non-generalisable binding". Set 117 decided that a measure variable left over is the measure `1`.
- **The laws are inherited, and agree.** "Relations of Measures" lists commutativity, associativity, identity and inverses.

:::add{key=diag.measure.exponent-zero-denominator kind=diagnostic parent=sec.types.numeric after=diag.CCS8040 code=CLEF3051}
# exponent with a lower number of zero
An exponent of a measure is written as a fraction whose lower number is zero.
:::

:::add{key=rule.measure.same kind=rule parent=sec.types.numeric keyword=SHALL binds=term.party.implementation
       subject=term.measure}
The implementation SHALL take two [measures][term.measure] to be the same measure where each name of a measure and each [measure variable][term.measure.variable] has the same exponent in both, the exponent of a name in a measure being the sum of the exponents it is multiplied in with less those it is divided out with, where a name alone has the exponent `1` and `M^q` gives each name in `M` its exponent there multiplied by `q`.
:::

:::add{key=rule.measure.fraction-exponent kind=rule parent=sec.types.numeric keyword=MAY binds=term.party.program
       subject=term.measure}
The exponent in a [measure][term.measure] that a program writes MAY be a whole number or a fraction of two whole numbers, and so may an exponent in the measure that [unification][term.unification] gives a [measure variable][term.measure.variable].
:::

:::add{key=rule.measure.exponent-denominator kind=rule parent=sec.types.numeric keyword="SHALL NOT" binds=term.party.program
       subject=term.measure raises=diag.measure.exponent-zero-denominator}
A program SHALL NOT write, as the exponent in a [measure][term.measure], a fraction whose lower number is zero.
:::
