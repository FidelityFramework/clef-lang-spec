---
key: spine-0129
title: Spine 129: a measure defined with a scale, and conversion
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** Clef has a measure defined with a scale, `measure km = 1000 * m`, and the conversion `Measure.convert`. The project owner's words: "Yes, scaled measures". The alternative considered was base measures only. The other calls in this set are proposals in their wording; call 3, on a ratio that is not a fraction, was put as one to confirm or correct and is not answered.

**Changed 2026-12-14 with set 192, by decision:** irrational measure conversion ratios on reals (such as `km^(1/2)` to `m^(1/2)`, ratio $\sqrt{1000}$) are accepted and evaluated on the real numbers, rounded once to the result representation (integers still require a whole-number ratio via `CCS8054`). The project owner's words: "What is the cost of 2? That seems like the best option" / "2". `rule.measure-conversion.ratio-fraction` and `diag.measure-conversion.ratio-not-fraction` are removed from this set under Invariant 8.

**Changed 2026-12-13 with set 131, by decision:** scaled measures may be defined in a circle where the numbers agree, so `rule.measure.ratio` no longer replaces every name once: it replaces as many times as is needed. The project owner's words: "No, if they agree".

The hundredth set of the expression layer. Sets 49, 127 and 128 left a measure defined with a scale, and conversion between measures. A kilometre is not a metre (set 24), and one kilometre is exactly a thousand metres. This set is how a program says the second, and how it uses it.

```
measure definition
├─ base measure            measure m : Length                                              (set 127)
├─ measure abbreviation    measure N = kg * m / s^2            the same measure            (set 127)
└─ scaled measure          measure km : Length = 1000 * m      a new measure               (decided)
   └─ ratio                one km is exactly 1000 m; km/hr to m/s is 5/18

measure conversion         Measure.convert<m> 2.0<km>          2000.0<m>
├─ written by the program, always: 1.0<km> + 500.0<m> is refused                           (set 24)
├─ one dimension           Measure.convert<s> 2.0<km>          refused: CCS8040
├─ a ratio exists          Measure.convert<cubit> 2.0<m>       refused where none is defined: CCS8053
├─ on an integer           the ratio is a whole number, or refused: CCS8054
└─ value                   the number times the ratio; a real is rounded once
```

Where each entry comes from: `units-of-measure.md`, "Measure Definitions", "Exact Rational Scale Graph" and "Explicit Conversion (`Measure.convert`)"; sets 24, 47, 125, 127 and 128.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Has Clef a measure defined with a scale? | Yes (decided) | `term.measure.definition.scaled` |
| What does `measure km : Length = 1000 * m` make? | A new measure, with the dimension of `m` | `rule.measure-definition.scaled-is-new` |
| What is the ratio from one measure to another? | The number that makes them equal once every scaled measure is replaced by its scale times what it is defined from | `rule.measure.ratio` |
| How does a program convert? | `Measure.convert<V> x`. The result has the kind of `x` and the measure `V` | `rule.measure-conversion.type` |
| What value? | `x` times the ratio. Exact on an integer; rounded once on a real | `rule.measure-conversion.value` |
| Between which measures? | Of one dimension, with a defined ratio (real conversions accept irrational ratios per set 192; integer conversions require a whole-number ratio) | `rule.measure-conversion.same-dimension`, `.ratio-exists`, `.integer-whole` |
| And on an integer? | The ratio is a whole number | `rule.measure-conversion.integer-whole` |

**In a program.** The definitions are `measure m : Length`, `measure km : Length = 1000 * m`, `measure ft : Length = 3048 / 10000 * m`, `measure cubit : Length`, `measure s : Time` and `measure hr : Time = 3600 * s`.

| Written | Gives |
|---|---|
| `1.0<km> + 500.0<m>` | refused: two measures. Nothing is converted unless the program says |
| `Measure.convert<m> 2.0<km>` | `2000.0<m>` |
| `Measure.convert<km> 500.0<m>` | `0.5<km>` |
| `Measure.convert<m/s> 90.0<km/hr>` | `25.0<m/s>`: the ratio is 5/18 |
| `Measure.convert<ft> 1.0<m>` | 10000/3048 feet, rounded once |
| `Measure.convert<m> 2<km>` | `2000<m>` |
| `Measure.convert<km> 500<m>` | refused: an integer, and the ratio is 1/1000 |
| `Measure.convert<s> 2.0<km>` | refused: a length to a time |
| `Measure.convert<cubit> 2.0<m>` | refused: one dimension, and no ratio is defined |
| `Measure.convert<m^(1/2)> 4.0<km^(1/2)>` | accepted (changed 2026-12-14 with set 192): $4 \cdot \sqrt{1000}$ rounded once to the result representation |
| `Measure.convert<km> (Measure.convert<m> 2.0<km>)` | `2.0<km>` up to rounding |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| A scaled measure is never the same measure as the one it is defined from | `rule.measure-definition.scaled-is-new`, and set 24 |
| `float<km/m>` is not `float`: the measure `km/m` is not `1`, though its dimension is | sets 125 and 128. The chapter's "dimensionless is not unscaled" |
| A conversion gives a value for every number, and is pure | `rule.measure-conversion.value` |
| A scale is a positive fraction | it is written as one: a whole number, a quotient of two, or a whole number to a whole exponent |
| A conversion with the ratio 1 changes no value | `rule.measure-conversion.value` |

**Six calls I made.**

1. **Clef has scaled measures and one conversion.** This was the question of the set, and the answer was yes. The section is Clef's own.
2. **`Measure.convert` takes one written argument, the measure wanted.** That is how the chapter writes every use. The chapter's own signature lists three parameters, which set 122 would not allow a program's function to be used with one argument for. So it is entered as a form the implementation supplies, and not as a function with a list.
3. **A ratio that is not a fraction (superseded 2026-12-14 with set 192).** Originally drafted as refused; settled by set 192 to accept irrational conversion ratios on reals, rounded once to the result representation (integers still require a whole-number ratio via `CCS8054`).
4. **"Ratio", where the chapter says "scale".** A scale is the number written in one definition. A ratio is between any two measures.
5. **"Measure conversion", under "measure".** "Conversion" is already the entry for a function between the two numeric kinds (set 49).
6. **The codes are the chapter's.** The diagnostic for a ratio that is not a fraction has a name and no code.

**The alternative.** No scaled measure. `km` and `m` are then two base measures, and a program multiplies by `1000.0<m/km>` itself. The factor is then a number in the program that nothing checks.

**Left to later sets.**

- Two scaled definitions that contradict each other, `measure a = 10 * b` and `measure b = 10 * a`: the chapter's `CCS8052`. *Taken up by set 131.*
- The grammar of a measure definition. *Taken up by set 131.*
- The range of a converted number, for the representation layer.
- A conversion where a measure is a generic parameter. *Taken up by set 130.*
- Whether an integer may be converted where the ratio is not whole, by a division the program writes.

**Found in the chapters, not resolved.**

- **The section is Clef's own.** "Scale-related measures are never converted implicitly: `1.0<km> + 500.0<m>` is a type error (`CCS8040`). `Clef.Core` provides one intrinsic conversion primitive".
- **The signature and the uses differ.** The signature is `val Measure.convert<dimension 'D, measure 'U : 'D, measure 'V : 'D> : float<'U> -> float<'V>`. Every use writes one argument: `Measure.convert<m/s> speed`.
- **A different dimension is given the mismatch code.** Step 1: "CCS SHALL establish dim('U) = dim('V), else `CCS8040`." Set 24 has `CCS8040` as "Two measures that are required to be the same are not".
- **"Exact" was written for whole exponents.** The chapter resolves a ratio "∈ ℚ>0", a positive fraction. With set 125 a ratio can be a root.

:::add{key=term.measure.definition.scaled kind=term parent=term.measure.definition after=term.measure.definition.abbreviation forms="scaled measure,scaled measures"}
# scaled measure
A [measure][term.measure] made by a [measure definition][term.measure.definition] that gives a number of another measure: `measure km = 1000 * m`.
:::

:::add{key=term.measure.ratio kind=term parent=term.measure after=term.measure.definition forms="ratio,ratios"}
# ratio
The exact number of one [measure][term.measure] in one of another: the ratio from `km` to `m` is 1000.
:::

:::add{key=term.measure.conversion kind=term parent=term.measure after=term.measure.ratio forms="measure conversion,measure conversions"}
# measure conversion
The expression `Measure.convert<V> x`, which gives the number `x` in the [measure][term.measure] `V`.
:::

:::add{key=diag.CCS8053 kind=diagnostic parent=sec.types.numeric after=diag.CCS8051 code=CLEF3057}
# CCS8053
A measure conversion is between two measures of one dimension that no ratio is defined between.
:::

:::add{key=diag.CCS8054 kind=diagnostic parent=sec.types.numeric after=diag.CCS8053 code=CLEF3058}
# CCS8054
A measure conversion of an integer has a ratio that is not a whole number.
:::

:::add{key=rule.measure-definition.scaled-is-new kind=rule parent=sec.types.numeric keyword=SHALL binds=term.party.implementation
       subject=term.measure.definition.scaled outcome=term.dimension}
The implementation SHALL take each [scaled measure][term.measure.definition.scaled] `measure u = k * e` to be a [measure][term.measure] different from every [base measure][term.measure.definition.base] and every other scaled measure, and give it the [dimension][term.dimension] of `e`.
:::

:::add{key=rule.measure-definition.scaled-dimension-agrees kind=rule parent=sec.types.numeric keyword="SHALL NOT" binds=term.party.program
       subject=term.measure.definition.scaled raises=diag.CCS8051}
A program SHALL NOT define a [scaled measure][term.measure.definition.scaled] `measure u : D = k * e` in which the [dimension][term.dimension] of `e` is not `D`.
:::

:::add{key=rule.measure.ratio kind=rule parent=sec.types.numeric keyword=SHALL binds=term.party.implementation
       subject=term.measure.ratio}
The implementation SHALL take the [ratio][term.measure.ratio] from a [measure][term.measure] `U` to a measure `V` to be the number `r` for which `U` and `r` times `V` can be brought to the same number times the same measure by replacing the name of a [scaled measure][term.measure.definition.scaled] `measure u = k * e` by `k` times `e`, as many times as is needed, a number under an exponent being raised to it; where there is no such number, `U` has no ratio to `V`.
:::

:::add{key=rule.measure-conversion.type kind=rule parent=sec.expressions.conversions keyword=SHALL binds=term.party.implementation
       subject=term.measure.conversion outcome=term.type.static.numeric}
The implementation SHALL supply the [measure conversion][term.measure.conversion] `Measure.convert<V> x`, where `V` is a [measure][term.measure] and `x` has a [numeric type][term.type.static.numeric], and give it the numeric type that has the [numeric kind][term.numeric-kind] of `x` and the measure `V`.
:::

:::add{key=rule.measure-conversion.value kind=rule parent=sec.expressions.conversions keyword=SHALL binds=term.party.implementation
       subject=term.measure.conversion}
The implementation SHALL give the [measure conversion][term.measure.conversion] `Measure.convert<V> x` the [value][term.value] of `x` multiplied by the [ratio][term.measure.ratio] from the measure of `x` to `V`: on the whole numbers where `x` is of the [integer kind][term.numeric-kind.integer], and on the real numbers, rounded to a value that the [representation][term.representation] chosen for the result holds, where `x` is of the [real kind][term.numeric-kind.real].
:::

:::add{key=rule.measure-conversion.same-dimension kind=rule parent=sec.expressions.conversions keyword="SHALL NOT" binds=term.party.program
       subject=term.measure.conversion raises=diag.CCS8040}
A program SHALL NOT write a [measure conversion][term.measure.conversion] `Measure.convert<V> x` in which the [dimension][term.dimension] of `V` is not that of the measure of `x`.
:::

:::add{key=rule.measure-conversion.ratio-exists kind=rule parent=sec.expressions.conversions keyword="SHALL NOT" binds=term.party.program
       subject=term.measure.conversion raises=diag.CCS8053}
A program SHALL NOT write a [measure conversion][term.measure.conversion] `Measure.convert<V> x` in which the measure of `x` has the [dimension][term.dimension] of `V` and no [ratio][term.measure.ratio] to it.
:::

:::add{key=rule.measure-conversion.integer-whole kind=rule parent=sec.expressions.conversions keyword="SHALL NOT" binds=term.party.program
       subject=term.measure.conversion cond=term.numeric-kind.integer raises=diag.CCS8054}
A program SHALL NOT write a [measure conversion][term.measure.conversion] `Measure.convert<V> x`, where `x` is of the [integer kind][term.numeric-kind.integer], whose [ratio][term.measure.ratio] is not a whole number.
:::
