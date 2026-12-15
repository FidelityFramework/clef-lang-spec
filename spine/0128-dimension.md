---
key: spine-0128
title: Spine 128: the dimension of a measure
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** a measure has a dimension, and a measure parameter may be bounded by one. The project owner's words: "Yes, dimensions". The alternative considered was measures only. The other calls in this set are proposals in their wording.

The ninety-ninth set of the expression layer. Sets 26, 27, 114, 125 and 127 each left dimensions. A metre and a foot are different measures (set 127), and both measure a length. A dimension is how a program says that, and its first use is a bound on a measure parameter.

```
dimension                    what a measure is a unit of: Length, Time                      (decided)
├─ dimension definition
│  ├─ dimension Length                             a new dimension
│  └─ dimension Force = Mass * Length / Time^2     another name for a dimension
├─ the dimension of a measure
│  ├─ measure m : Length          Length
│  ├─ measure pixel               a dimension of its own
│  └─ m / s^2                     Length / Time^2: each name replaced by its dimension
└─ dimension bound           <measure 'L : Length>     a constraint: the measure supplied has this dimension
   ├─ m, ft                  accepted
   └─ s, pixel               refused
```

Where each entry comes from: `units-of-measure.md`, "Sorts, Dimensions, and the Dimension Homomorphism", "Measure Definitions" and "Measure Parameter Definitions"; sets 27, 120, 125 and 127.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Has a measure a dimension? | Yes, every measure has one (decided) | `term.dimension`, `rule.measure.dimension` |
| What does `dimension Length` make? | A new dimension, different from every other | `rule.dimension-definition.base-is-new` |
| And `dimension Force = Mass * Length / Time^2`? | Another name for that dimension | `rule.dimension-definition.abbreviation-is-same` |
| When are two dimensions the same? | As two measures are: every name has the same exponent in both | `rule.dimension.same` |
| What dimension has a base measure with none written? | One of its own | `rule.measure.dimension` |
| What if an abbreviation writes a dimension that its measure does not have? | Refused, `CCS8051` | `rule.measure-definition.dimension-agrees` |
| What does `<measure 'L : Length>` require? | That the measure supplied has the dimension `Length` | `term.constraint.dimension`, `rule.constraint.dimension.met` |

**In a program.** The definitions are `dimension Length`, `dimension Time`, `measure m : Length`, `measure ft : Length`, `measure s : Time` and `measure pixel`, and then

`let distance<measure 'L : Length, measure 'T : Time> (speed: float<'L / 'T>) (time: float<'T>) : float<'L> = speed * time`

| Written | Gives |
|---|---|
| `distance 2.0<m/s> 5.0<s>` | `10.0<m>` |
| `distance 2.0<ft/s> 5.0<s>` | `10.0<ft>` |
| `distance 2.0<s/s> 5.0<s>` | refused: `s` is not a length |
| `distance 2.0<pixel/s> 5.0<s>` | refused: `pixel` has a dimension of its own |
| `1.0<m> + 1.0<ft>` | refused: one dimension, two measures (set 24) |
| `measure area : Length = m * m` | refused: `m * m` has the dimension `Length^2` |
| `measure rootm = m^(1/2)` | its dimension is `Length^(1/2)` (set 125: an exponent may be a fraction) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Two measures of one dimension are still different measures | set 127. A dimension makes nothing the same |
| With no bound, a measure parameter takes a measure of any dimension | set 27 |
| A dimension is never written in the angle brackets of a numeric type | set 24: what is written there is a measure |
| The dimension of the measure `1` is the dimension `1` | `rule.measure.dimension` |

**Six calls I made.**

1. **A measure has a dimension.** This was the question of the set, and the answer was yes. The chapter's section is Clef's own. F# has measures and no dimensions.
2. **The dimension enters with its first use,** the bound. Without one, the entries here would change no program.
3. **A bound is a constraint,** by the entry of set 27: "a condition on what may be supplied for a generic parameter". The term is "dimension bound", the chapter's word, under "constraint".
4. **A bound is written in the list of generic parameters only.** By set 120 the list is complete, so a definition with a bound writes its list.
5. **The dimension sort is left out.** A parameter that stands for a dimension, `<dimension 'D, measure 'U : 'D>`, needs it.
6. **Two diagnostics with a name and no code,** for a bound that is not met and for a name of a dimension that is not defined. `CCS8051` is the chapter's.

**The alternative.** No dimensions, as in F#. A function over any unit of length is then written over any measure at all, and a conversion from metres to seconds can be refused only because no ratio between them is defined.

**Changed in an earlier set.** Set 27, `gram.typar-defn`: a measure parameter may be followed by `:` and a dimension, which has the form of a measure.

**Left to later sets.**

- A measure definition with a scale, `measure km : Length = 1000 * m`, and conversion, which requires one dimension. *Taken up by set 129.*
- The dimension sort, and a parameter that stands for a dimension. *Taken up by set 132.*
- A cyclic dimension abbreviation. *Taken up by set 165.*
- Where a dimension definition is written, with modules. *Taken up by set 160.*

**Found in the chapters, not resolved.**

- **The section is Clef's own, and written with whole exponents.** `units-of-measure.md`: a dimension is an element "of the free Abelian group … generated by base `dimension` declarations … with integer exponents". Set 125 decided that an exponent may be a fraction, and the dimension of `m^(1/2)` follows it.
- **"Dimensionless is not unscaled".** The chapter: `float<km/m>` "SHALL NOT unify with `float<1>`". In the spine that already follows: `km` and `m` are different names (sets 125 and 127).
- **No code for a bound that is not met.** The catalogue's line for `CCS8040` to `CCS8050` lists "no dimension", with no number of its own and no text.
- **Set 26 made a call that this set does not change:** "Two sorts now, not five." The chapter has a dimension sort.

:::add{key=term.dimension kind=term parent=sec.types.numeric after=term.measure forms="dimension,dimensions"}
# dimension
What a [measure][term.measure] is a unit of, such as length or time. Every measure has one dimension, and many measures can have the same one.
:::

:::add{key=term.dimension.definition kind=term parent=term.dimension forms="dimension definition,dimension definitions"}
# dimension definition
A definition that gives a name to a [dimension][term.dimension]: `dimension Length` makes a new one, and `dimension Force = Mass * Length / Time^2` names one written out.
:::

:::add{key=term.constraint.dimension kind=term parent=term.constraint after=term.constraint.closed-set forms="dimension bound,dimension bounds"}
# dimension bound
A [constraint][term.constraint] that the [measure][term.measure] supplied has a given [dimension][term.dimension]: `measure 'L : Length`.
:::

:::add{key=diag.CCS8051 kind=diagnostic parent=sec.types.numeric after=diag.measure.cyclic-abbreviation code=CLEF3054}
# CCS8051
A measure definition writes a dimension that the measure it is defined as does not have.
:::

:::add{key=diag.dimension.not-in-scope kind=diagnostic parent=sec.types.numeric after=diag.CCS8051 code=CLEF3055}
# dimension not in scope
A dimension has in it a name that no dimension definition in scope defines.
:::

:::add{key=diag.measure.dimension-bound kind=diagnostic parent=sec.types.numeric after=diag.dimension.not-in-scope code=CLEF3056}
# dimension bound not met
A measure supplied for a generic parameter does not have the dimension that the parameter is bounded by.
:::

:::add{key=rule.dimension-definition.base-is-new kind=rule parent=sec.types.numeric keyword=SHALL binds=term.party.implementation
       subject=term.dimension.definition}
The implementation SHALL take the [dimension][term.dimension] that a [dimension definition][term.dimension.definition] of the form `dimension D` makes to be different from every other dimension so made.
:::

:::add{key=rule.dimension-definition.abbreviation-is-same kind=rule parent=sec.types.numeric keyword=SHALL binds=term.party.implementation
       subject=term.dimension.definition}
The implementation SHALL take the name that a [dimension definition][term.dimension.definition] of the form `dimension D = E` defines to be the same [dimension][term.dimension] as `E`.
:::

:::add{key=rule.dimension.same kind=rule parent=sec.types.numeric keyword=SHALL binds=term.party.implementation
       subject=term.dimension}
The implementation SHALL take two [dimensions][term.dimension] to be the same dimension where each name of a dimension has the same exponent in both, an exponent being counted as it is in a [measure][term.measure].
:::

:::add{key=rule.dimension.name-defined kind=rule parent=sec.types.numeric keyword="SHALL NOT" binds=term.party.program
       subject=term.dimension raises=diag.dimension.not-in-scope}
A program SHALL NOT write, in a [dimension][term.dimension], a name that no [dimension definition][term.dimension.definition] in [scope][term.scope] defines.
:::

:::add{key=rule.measure.dimension kind=rule parent=sec.types.numeric keyword=SHALL binds=term.party.implementation
       subject=term.measure outcome=term.dimension}
The implementation SHALL give every [measure][term.measure] a [dimension][term.dimension]: a [base measure][term.measure.definition.base] defined as `measure u : D` has `D`; a base measure defined with no dimension has one of its own, different from every other; the measure `1` has the dimension `1`; and any other measure has the dimension written as that measure is, with the dimension of each name in place of the name.
:::

:::add{key=rule.measure-definition.dimension-agrees kind=rule parent=sec.types.numeric keyword="SHALL NOT" binds=term.party.program
       subject=term.measure.definition.abbreviation raises=diag.CCS8051}
A program SHALL NOT write a [measure abbreviation][term.measure.definition.abbreviation] `measure n : D = M` in which the [dimension][term.dimension] of `M` is not `D`.
:::

:::add{key=rule.constraint.dimension.met kind=rule parent=sec.types.numeric keyword="SHALL NOT" binds=term.party.program
       subject=term.constraint.dimension raises=diag.measure.dimension-bound}
A program SHALL NOT supply, for a [generic parameter][term.generic-parameter] that has a [dimension bound][term.constraint.dimension], a [measure][term.measure] whose [dimension][term.dimension] is not the one the bound names.
:::
