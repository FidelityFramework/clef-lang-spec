---
key: spine-0127
title: Spine 127: the definition of a measure
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** `measure N = kg * m / s^2` is another name for the same measure as `kg m / s^2`. The project owner's words: "Yes, the same". The alternative considered was that every definition makes a new measure. The other calls in this set are proposals in their wording.

The ninety-eighth set of the expression layer. Every example since set 24 writes `m` and `s` and says "where `m` is a measure". Sets 26 and 125 left how a measure is defined. Set 28 decided that a measure definition is not a type definition.

```
measure definition
├─ base measure            measure m                      a new measure, different from every other
├─ measure abbreviation    measure N = kg * m / s^2       another name for a measure
│  ├─ the same measure as what it is defined as: 1.0<N> + 1.0<kg m / s^2> is accepted          (decided)
│  └─ or a new measure, as a type definition makes a new type                                 (not chosen)
└─ with a scale            measure km = 1000 * m          a new measure with an exact ratio to another; a later set
```

Where each entry comes from: `units-of-measure.md`, "Measure Definitions" and "Relations of Measures"; sets 24, 26, 28 and 125.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What does `measure m` make? | A new measure, different from every other | `rule.measure-definition.base-is-new` |
| What does `measure N = kg * m / s^2` make? | Another name for `kg m / s^2` (decided) | `rule.measure-definition.abbreviation-is-same` |
| May an abbreviation lead back to itself? | No | `rule.measure-definition.not-cyclic` |
| May a measure name something that is not defined? | No | `rule.measure.name-defined` |

**In a program.** The definitions are `measure m`, `measure s`, `measure kg` and `measure N = kg * m / s^2`.

| Written | Gives |
|---|---|
| `1.0<m> + 1.0<s>` | refused: two base measures are different (set 24) |
| `1.0<N> + 1.0<kg m / s^2>` | `2.0<N>`, which is `2.0<kg m / s^2>` |
| `2.0<kg> * 3.0<m> / 1.0<s^2>` where a `float<N>` is required | accepted |
| `measure rootHz = Hz^(1/2)`, with `measure Hz` | accepted: an exponent may be a fraction (set 125) |
| `measure X = X^2` | refused: it leads back to itself |
| `measure A = B` and `measure B = A` | refused, the same |
| `1.0<furlong>`, with no definition of `furlong` | refused |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Two base measures are never the same, whatever they are called | `rule.measure-definition.base-is-new` |
| Whether two measures are the same is found after every abbreviation is replaced by what it is defined as | `rule.measure-definition.abbreviation-is-same`, and set 125 |
| A measure definition has no generic parameters | it is written with none. The chapter: definitions "may not have type, dimension or measure parameters" |
| A measure definition is not a type definition, and makes no type | set 28 |

**Five calls I made.**

1. **An abbreviation is the same measure.** This was the question of the set, and it is decided so. The chapter says so: "A scale-1 measure abbreviation defines a new name for an existing measure." F# does the same.
2. **The terms are "base measure" and "measure abbreviation".** The chapter says "base `measure` declarations", "primitive measure definition" and "measure abbreviation".
3. **A definition with a scale is left out.** `measure km = 1000 * m` makes a new measure and records an exact ratio. What the ratio is for is conversion, which is not entered.
4. **Dimensions are left out.** The chapter writes `measure m : Length`. A dimension is a sort of its own (set 26) and needs its own set.
5. **Two diagnostics with a name and no code.** The catalogue lists "not in scope" and "cyclic abbreviation" among `CCS8040` to `CCS8050` and gives neither a number of its own.

**The alternative.** Every definition makes a new measure. `measure N = kg * m / s^2` would then be different from `kg m / s^2`, and a program would convert between them.

**Left to later sets.**

- Where a measure definition is written. The chapter: "only at module or signature declaration head position". Modules are not entered.
- A definition with a scale, and conversion between measures. *Taken up by set 129.*
- Dimensions, and the dimension of a measure. *Taken up by set 128.*
- The grammar of a measure definition, which has the scale and the dimension in it. *Taken up by set 131.*
- How a measure that the implementation finds is written out: with the abbreviation, or without. *Settled 2026-12-14 by set 148: kept unless equivalent to `1`.*

**Found in the chapters, not resolved.**

- **The section is Clef's own.** `units-of-measure.md`, "Measure Definitions": "A primitive measure definition introduces a fresh, named generator … distinct from other measures. A scale-1 measure abbreviation defines a new name for an existing measure." Its example of a refused definition is `measure X = X^2`.
- **`measure` is not a keyword.** The same section: "`dimension` and `measure` are recognized only at module or signature declaration head position and as generic-parameter sorts; they remain ordinary identifiers elsewhere."
- **An abbreviation and a scaled definition differ by a number.** `measure N : Force = kg * m / s^2` is an abbreviation. `measure km : Length = 1000 * m` is "**not** an abbreviation: it introduces a distinct measure".
- **The catalogue has a code for something the language does not have.** It lists "parameterised definition". A measure definition is written with no parameters, so by invariant 8 that gets no diagnostic.

:::add{key=term.measure.definition kind=term parent=term.measure forms="measure definition,measure definitions"}
# measure definition
A definition that gives a name to a [measure][term.measure]: `measure m`.
:::

:::add{key=term.measure.definition.base kind=term parent=term.measure.definition forms="base measure,base measures"}
# base measure
A [measure][term.measure] made by a [measure definition][term.measure.definition] that says nothing more than its name: `measure m`.
:::

:::add{key=term.measure.definition.abbreviation kind=term parent=term.measure.definition after=term.measure.definition.base forms="measure abbreviation,measure abbreviations"}
# measure abbreviation
A [measure definition][term.measure.definition] that gives a name to a measure written out: `measure N = kg * m / s^2`.
:::

:::add{key=diag.measure.not-in-scope kind=diagnostic parent=sec.types.numeric after=diag.measure.exponent-zero-denominator code=CLEF3053}
# measure not in scope
A measure has in it a name that no measure definition in scope defines.
:::

:::add{key=diag.measure.cyclic-abbreviation kind=diagnostic parent=sec.types.numeric after=diag.measure.not-in-scope code=CLEF3052}
# cyclic measure abbreviation
A measure abbreviation leads back to itself.
:::

:::add{key=rule.measure-definition.base-is-new kind=rule parent=sec.types.numeric keyword=SHALL binds=term.party.implementation
       subject=term.measure.definition.base}
The implementation SHALL take each [base measure][term.measure.definition.base] to be a [measure][term.measure] different from every other base measure.
:::

:::add{key=rule.measure-definition.abbreviation-is-same kind=rule parent=sec.types.numeric keyword=SHALL binds=term.party.implementation
       subject=term.measure.definition.abbreviation}
The implementation SHALL take the name that a [measure abbreviation][term.measure.definition.abbreviation] `measure n = M` defines to be the same [measure][term.measure] as `M`.
:::

:::add{key=rule.measure-definition.not-cyclic kind=rule parent=sec.types.numeric keyword="SHALL NOT" binds=term.party.program
       subject=term.measure.definition.abbreviation raises=diag.measure.cyclic-abbreviation}
A program SHALL NOT write a [measure abbreviation][term.measure.definition.abbreviation] whose measure has in it the name being defined, or a name whose own abbreviation leads back to it.
:::

:::add{key=rule.measure.name-defined kind=rule parent=sec.types.numeric keyword="SHALL NOT" binds=term.party.program
       subject=term.measure raises=diag.measure.not-in-scope}
A program SHALL NOT write, in a [measure][term.measure], a name that no [measure definition][term.measure.definition] in [scope][term.scope] defines.
:::
