---
key: spine-0132
title: Spine 132: a parameter that stands for a dimension
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** Clef has the dimension sort and generic parameters that stand for a dimension, written `<dimension 'D, measure 'U : 'D>`. The project owner's words: "Yes 1.". The alternative considered was concrete dimensions only in bounds. The other calls in this set are proposals in their wording.

The hundred-and-third set of the expression layer. Sets 26, 27, 128 and 130 each left a parameter that stands for a dimension, and the dimension sort. Set 128 enters a bound by one fixed dimension, `<measure 'L : Length>`. Set 130 enters a generic function that converts its measure parameter to a fixed measure. Without a parameter that stands for a dimension, a program cannot write one function that converts between any two measures of the same dimension — `Length` at one call, `Time` at another.

```
sort                               what a parameter stands for
├─ type sort         the int in option<int>                                        (set 26)
├─ measure sort      the m in float<m>                                             (set 26)
└─ dimension sort    the Length in convertAndAdd<Length, km, m>                    (decided)
   ├─ written        <dimension 'D, measure 'U : 'D, measure 'V : 'D>
   ├─ sort mismatch  float<Length>, option<Length>, convertAndAdd<m, km, m>        refused: CCS8045
   ├─ unified        convertAndAdd 1.0<km> 500.0<m> finds 'D = Length
   ├─ generalized    let addPair (a, b) = convertAndAdd a b                        gets <dimension 'd, ...>
   └─ left over      let h<dimension 'D> (x: int) = x in h 1                       'D is the dimension 1

dimension
├─ dimension definition       dimension Length                                     (set 128)
└─ dimension variable         'D, or _ with no name                                a dimension not yet fixed
```

Where each entry comes from: `units-of-measure.md`, "Three-Sort Discipline", "Generalization of Measure Variables", "Measure Parameter Definitions" and "Explicit Conversion (`Measure.convert`)"; `inference-constraint-solving.md`, "Generalization"; `type-definitions.md`, step 1; sets 26, 27, 114, 115, 117, 119, 120, 122, 128, 129 and 130.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Has Clef a parameter that stands for a dimension, and the dimension sort? | Yes, `dimension 'D` (decided) | `term.sort.dimension`, `rule.generic-parameter.dimension-sort` |
| What sort has a dimension? | The dimension sort | `rule.generic-parameter.dimension-sort` |
| How is an argument for a dimension-sort parameter read? | As a dimension | `rule.argument.read-dimension` |
| May a parameter of another sort appear in a dimension? | No, `CCS8045` | `rule.dimension.variable-sort` |
| How does a dimension variable count in dimension equality? | By its exponent, as a name of a dimension does | `rule.dimension.same-variable` |
| When are two named types with a dimension parameter the same? | When their dimension arguments are the same dimension | `rule.type.named.same-dimension` |
| How is a dimension variable fixed? | By unification, at every place it occurs | `rule.unification.dimension` |
| What if nothing fixes it and nothing generalizes it? | The dimension `1` | `rule.unification.left-over-dimension` |
| May a definition fix a dimension variable that the program names? | No, `CCS8040` | `rule.dimension-variable.named.not-fixed` |
| Is an unfixed dimension variable generalized? | Yes, with the dimension sort | `rule.generalization.dimension` |
| May a definition with a list leave out a dimension parameter? | No | `rule.generic-parameter.list.dimension-complete` |

**In a program.** The definitions are `dimension Length`, `dimension Time`, `measure m : Length`, `measure km : Length = 1000 * m`, `measure cubit : Length`, `measure s : Time`, `measure hr : Time = 3600 * s`, `type Quantity<dimension 'D, measure 'U : 'D> = { Value: float<'U> }`, and

`let convertAndAdd<dimension 'D, measure 'U : 'D, measure 'V : 'D> (a: float<'U>) (b: float<'V>) : float<'V> = Measure.convert<'V> a + b`

| Written | Gives |
|---|---|
| `convertAndAdd 1.0<km> 500.0<m>` | `1500.0<m>`: `'D` is found as `Length` |
| `convertAndAdd 1.0<hr> 30.0<s>` | `3630.0<s>`: `'D` is found as `Time` |
| `convertAndAdd 1.0<km> 30.0<s>` | refused: `'D` cannot be both `Length` and `Time` (dimension bound not met) |
| `convertAndAdd 1.0<cubit> 1.0<m>` | refused: both are `Length`, and no ratio is defined between them (`CCS8053`, set 130) |
| `convertAndAdd<Length, km, m> 1.0<km> 500.0<m>` | `1500.0<m>`: explicit type application with a dimension argument |
| `convertAndAdd<_, km, m> 1.0<km> 500.0<m>` | `1500.0<m>`: `_` is found as `Length` |
| `let addPair (a, b) = convertAndAdd a b` | generalized with `<dimension 'd, measure 'u : 'd, measure 'v : 'd>`: works for lengths and for times |
| `float<Length>` | refused, `CCS8045`: a dimension where a measure is required |
| `option<Length>` | refused, `CCS8045`: a dimension where a type is required |
| `convertAndAdd<m, km, m> 1.0<km> 500.0<m>` | refused, `CCS8045`: a measure where a dimension is required |
| `let bad<dimension 'D, measure 'U : 'D> (x: float<'U>) = Measure.convert<m> x` | refused, `CCS8040`: `'D` is named and would be fixed to `Length` |
| `let bad2<measure 'M, measure 'U : 'M> (x: float<'U>) = x` | refused, `CCS8045`: `'M` has the measure sort and is written in a dimension |
| `let bad3<measure 'U : 'D> (x: float<'U>) = x` | refused: `'D` is not in the list |
| `let h<dimension 'D> (x: int) = x in h 1` | `1`, and `'D` is the dimension `1` |
| `let q: Quantity<Length, km> = { Value = 2.0<km> }` | accepted |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `float<Length>`, `option<Length>` and `convertAndAdd<m, km, m>` are all `CCS8045` | `rule.generic-parameter.dimension-sort`, and set 26 `rule.argument.sort-matches` |
| A bound may combine a dimension parameter with a fixed dimension, as `<dimension 'D, measure 'U : 'D / Time>` | `gram.typar-defn` uses `measure`, and `rule.dimension.same-variable` counts exponents of `'D` |
| `Measure.convert` is still written with one argument, `Measure.convert<'V> a` | set 129: it is a form the implementation supplies, not a function with a three-parameter list |
| A program cannot tell which dimension a left-over dimension variable gets | a dimension has no value at run time, and nothing fixed it |
| A definition with a list may mention `'D` in any order in `<...>` | set 120 `rule.generic-parameter.list.belongs`: every listed name belongs to the definition |

**Six calls I made.**

1. **Clef has the dimension sort and dimension parameters.** This was the question of the set, and it is decided so. The chapter has both (`Three-Sort Discipline` and `typar-defn`), and without them no program can write a generic helper like `convertAndAdd` over any dimension.
2. **A dimension variable is entered under "dimension",** matching `measure variable` under `measure` (set 114). It covers both a listed `<dimension 'D>` and an unfixed variable found by instantiation or generalization.
3. **A named dimension variable cannot be fixed,** matching set 119 for type and measure variables. The diagnostic is `CCS8040`, the measure/dimension mismatch code used by set 129.
4. **A left-over dimension variable is the dimension `1`,** matching set 117 (`unit` for a type, `1` for a measure).
5. **Generalization looks into dimension bounds as well as types.** In `let addPair (a, b) = convertAndAdd a b`, `'d` does not appear in `float<'u> * float<'v> -> float<'v>` itself; it appears in the bounds `'u : 'd` and `'v : 'd`.
6. **No new diagnostic.** Every refusal uses an existing diagnostic: `CCS8045` (set 26), `CCS8040` (set 24), `diag.measure.dimension-bound` (set 128), and `diag.generic-parameter.not-listed` (set 120).

**The alternative.** Concrete dimensions only in bounds (no dimension sort and no `<dimension 'D>`). A bound `<measure 'L : Length>` always names a fixed dimension. `Measure.convert` remains the one built-in form that works across every dimension; a program that wants `convertAndAdd` writes one copy per dimension. The sort system stays at two sorts (`type` and `measure`).

**Changed in an earlier set.** Set 27, `gram.typar-defn`: adds `'dimension' typar`.

**Left to later sets.**

- A conversion in which two or more measure variables have no bound (`let addIn (a: float<'u>) (b: float<'v>) = Measure.convert<'v> a + b`), which can now be solved with a fresh dimension variable.
- A cyclic dimension abbreviation (`dimension A = B` and `dimension B = A`).
- Other sorts in `types-and-type-constraints.md` (`basis`, `frame`), if entered with geometric algebra.
- Whether `dimension` is a keyword, with modules.

**Found in the chapters, not resolved.**

- **The section is Clef's own.** `units-of-measure.md`, "Three-Sort Discipline": "The static semantics maintains three disjoint parameter sorts: `Type`, `Dimension`, `Measure`", and `float<Length>` "SHALL be rejected with `CCS8045` (`MeasureSortMismatch`)".
- **Generalization agrees.** `units-of-measure.md`, "Generalization of Measure Variables", and `inference-constraint-solving.md` line 470: a bound `<measure 'U : D>` is retained as `<dimension 'D, measure 'U : 'D>` when `D` is itself generalized.
- **Exponent domain differs as in set 125.** The chapter writes `Dimension` with integer exponents; in the spine (sets 125 and 128) exponents may be fractions, so `'D^2 = Length` solves to `'D = Length^(1/2)`.
- **No code for a fixed named dimension variable.** `CCS8040` is used here, as set 129 used it for a dimension mismatch in `Measure.convert`.

:::add{key=term.sort.dimension kind=term parent=term.sort after=term.sort.measure forms="dimension sort"}
# dimension sort
The [sort][term.sort] of a parameter that stands for a [dimension][term.dimension]: the `Length` in `convertAndAdd<Length, km, m>`.
:::

:::add{key=term.dimension.variable kind=term parent=term.dimension after=term.dimension.definition forms="dimension variable,dimension variables"}
# dimension variable
A [dimension][term.dimension] not yet fixed. It is written `'D`; `_` is one with no name.
:::

:::add{key=rule.generic-parameter.dimension-sort kind=rule parent=sec.types.arguments keyword=SHALL binds=term.party.implementation
       subject=term.sort.dimension}
The implementation SHALL give a [generic parameter][term.generic-parameter] declared as `dimension 'D` the [dimension sort][term.sort.dimension], and give every [dimension][term.dimension] the dimension sort.
:::

:::add{key=rule.argument.read-dimension kind=rule parent=sec.types.arguments keyword=SHALL binds=term.party.implementation
       subject=term.sort.dimension}
The implementation SHALL read an argument as a [dimension][term.dimension] where the parameter it fills has the [dimension sort][term.sort.dimension].
:::

:::add{key=rule.dimension.variable-sort kind=rule parent=sec.types.arguments keyword="SHALL NOT" binds=term.party.program
       subject=term.sort.dimension raises=diag.CCS8045}
A program SHALL NOT write, in a [dimension][term.dimension], a [generic parameter][term.generic-parameter] whose [sort][term.sort] is not the [dimension sort][term.sort.dimension].
:::

:::add{key=rule.dimension.same-variable kind=rule parent=sec.types.numeric keyword=SHALL binds=term.party.implementation
       subject=term.dimension.variable}
In taking two [dimensions][term.dimension] to be the same dimension, the implementation SHALL count each [dimension variable][term.dimension.variable] by its exponent, as it counts each name of a dimension.
:::

:::add{key=rule.type.named.same-dimension kind=rule parent=sec.types.forms keyword=SHALL binds=term.party.implementation
       subject=term.type.static.named}
Where a parameter of a [type definition][term.type.definition] has the [dimension sort][term.sort.dimension], the implementation SHALL treat two [named types][term.type.static.named] made of that definition as the same type only where the [dimensions][term.dimension] in that place are the same dimension.
:::

:::relate{from=rule.type.named.same-dimension kind=exception_to to=rule.type.named.same-type}
:::

:::add{key=rule.unification.dimension kind=rule parent=sec.types.meanings keyword=SHALL binds=term.party.implementation
       subject=term.unification outcome=term.dimension.variable}
Where a rule requires two [dimensions][term.dimension] to be the same dimension, and a [dimension variable][term.dimension.variable] is in either, the implementation SHALL give each such variable a dimension that makes the two the same dimension, by [unification][term.unification], give it the same dimension at every place where it occurs, and fix nothing that this does not require.
:::

:::add{key=rule.unification.left-over-dimension kind=rule parent=sec.types.meanings keyword=SHALL binds=term.party.implementation
       subject=term.unification outcome=term.dimension.variable}
Where [unification][term.unification] fixes a [dimension variable][term.dimension.variable] nowhere, [generalization][term.generalization] makes it a [generic parameter][term.generic-parameter] of no definition, and no other rule gives it a [dimension][term.dimension], the implementation SHALL make it the dimension `1`.
:::

:::add{key=rule.dimension-variable.named.one-variable kind=rule parent=sec.types.generic-parameters keyword=SHALL binds=term.party.implementation
       subject=term.dimension.variable}
The implementation SHALL take every use of one name for a [dimension variable][term.dimension.variable], within the [definition expression][term.expression.definition] that the name belongs to, as the same variable, a name belonging to a definition by the same rule as a [type variable][term.type.static.variable].
:::

:::add{key=rule.dimension-variable.named.not-fixed kind=rule parent=sec.types.generic-parameters keyword="SHALL NOT" binds=term.party.program
       subject=term.dimension.variable raises=diag.CCS8040}
A program SHALL NOT write a definition in which a rule requires a [dimension variable][term.dimension.variable] that the program writes with a name to be the same as any [dimension][term.dimension] but itself.
:::

:::relate{from=rule.dimension-variable.named.not-fixed kind=exception_to to=rule.unification.dimension}
:::

:::add{key=rule.generalization.dimension kind=rule parent=sec.expressions.function-definitions keyword=SHALL binds=term.party.implementation
       subject=term.generalization outcome=term.sort.dimension}
Where [generalization][term.generalization] applies to a definition, the implementation SHALL also make each [dimension variable][term.dimension.variable] that is in the [static type][term.type.static] of a name the definition binds or in a [dimension bound][term.constraint.dimension] of one of its [generic parameters][term.generic-parameter], and in no type or bound of a name that is in [scope][term.scope] where the definition is written, a generic parameter of the definition, with the [dimension sort][term.sort.dimension].
:::

:::relate{from=rule.generalization.dimension kind=exception_to to=rule.generic-parameter.type-sort-unless-named}
:::

:::add{key=rule.generic-parameter.list.dimension-complete kind=rule parent=sec.types.generic-parameters keyword="SHALL NOT" binds=term.party.program
       subject=term.dimension.variable raises=diag.generic-parameter.not-listed}
A program SHALL NOT write a [definition expression][term.expression.definition] that lists [generic parameters][term.generic-parameter], where [generalization][term.generalization] would make a [dimension variable][term.dimension.variable] that the list does not name a generic parameter of the definition.
:::
