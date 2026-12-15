---
key: spine-0130
title: Spine 130: a conversion where a measure is a generic parameter
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** a generic function may convert its measure parameter, and the ratio is checked at each use. The project owner's words: "Yes, at each use". The alternatives considered were known measures only, and inline definitions only. The other calls in this set are proposals in their wording.

The hundred-and-first set of the expression layer. Set 129 enters `Measure.convert<V> x` where both measures are known. Set 128 enters the bound `<measure 'U : Length>`, and its use is a function over any unit of length. This set puts the two together: a function that converts whatever unit it is given.

```
Measure.convert<m> x, where x is a float<'U> and 'U is a generic parameter
├─ the dimension          known in the definition
│  ├─ 'U bounded: <measure 'U : Length>         checked there
│  └─ 'U with no bound, and no list             the bound is found: 'U : Length
└─ the ratio              not known in the definition
   ├─ checked at each use: toMetres 2.0<km> accepted, toMetres 2.0<cubit> refused   (decided)
   └─ or the conversion is refused: both measures are to be known where it is written  (not chosen)
```

Where each entry comes from: `units-of-measure.md`, "Constraint Solving", "Generalization of Measure Variables" and "Explicit Conversion (`Measure.convert`)"; sets 110, 114, 120, 128 and 129.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| May a measure in a conversion have a generic parameter in it? | Yes (decided) | `rule.measure-conversion.generic` |
| When are the rules on the ratio checked? | At each instantiation, with the measures supplied | `rule.measure-conversion.at-instantiation` |
| What dimension has a bounded generic parameter? | The one its bound names | `rule.measure-variable.dimension` |
| And a measure variable with no bound, in a conversion? | It gets the bound that makes the two dimensions the same | `rule.measure-conversion.bound-found` |

**In a program.** The definitions are `measure m : Length`, `measure km : Length = 1000 * m`, `measure ft : Length = 3048 / 10000 * m`, `measure cubit : Length` and `measure s : Time`, and then

`let toMetres<measure 'U : Length> (x: float<'U>) : float<m> = Measure.convert<m> x`

| Written | Gives |
|---|---|
| `toMetres 2.0<km>` | `2000.0<m>` |
| `toMetres 2.0<m>` | `2.0<m>` |
| `toMetres 2.0<cubit>` | refused at this use: no ratio from `cubit` to `m` |
| `toMetres 2.0<s>` | refused: the bound is not met (set 128) |
| `let f (x: float<'u>) = Measure.convert<m> x` | `float<'u> -> float<m>`, with `'u` bounded by `Length` |
| `let g<measure 'U> (x: float<'U>) : float<m> = Measure.convert<m> x` | refused: the list does not write the bound (set 120) |
| `let relay<measure 'W : Length> (x: float<'W>) : float<m> = toMetres x` | accepted. The ratio is checked where `relay` is used |
| `let whole<measure 'U : Length> (x: int<'U>) : int<m> = Measure.convert<m> x`, then `whole 2<km>` | `2000<m>` |
| `whole 2<ft>` | refused at this use: an integer, and the ratio is not whole |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| The type of `toMetres` does not say which units of length it accepts. `km` is accepted and `cubit` is not | the ratio is checked at each use |
| A use of `relay` is refused for what `toMetres` does | `rule.measure-conversion.at-instantiation`: the check is made once no generic parameter is left |
| The dimension is still checked once, in the definition | `rule.measure-variable.dimension`, and set 129 |
| Each use has its own ratio, so each has its own multiplication | set 129, `rule.measure-conversion.value` |

**Five calls I made.**

1. **The ratio is checked at each use.** This was the question of the set, and it is decided so. The chapter says so: the ratio is resolved "at monomorphic instantiation or saturation".
2. **No `inline` is needed.** Set 123 needs `inline` for an operand of any numeric type, because a definition without it fixes the type. Nothing fixes a measure, so there is nothing for `inline` to change.
3. **A bound is found only for one measure variable.** In `Measure.convert<m> x` with `x` a `float<'u 'v>`, no bound on `'u` alone or `'v` alone says that their product is a length. That is left.
4. **With a list, the bound is written.** Set 120 already says a list writes every constraint.
5. **No new diagnostic.** Each refusal is one that set 128 or set 129 already names.

**The alternative.** Both measures are known where a conversion is written. `toMetres` is then refused, and a program writes one function for each unit, or passes the factor as an argument. Every refusal is then at the conversion itself.

**A third answer.** Only in an inline definition, as set 123 does for arithmetic. I did not draft it, for the reason in call 2.

**Left to later sets.**

- A conversion in which two or more measure variables have no bound. *Taken up by set 133.*
- A parameter that stands for a dimension, `<dimension 'D, measure 'U : 'D, measure 'V : 'D>`. *Taken up by set 132.*
- How an instantiation is compiled, for the representation layer.

**Found in the chapters, not resolved.**

- **The chapter resolves the ratio late.** `units-of-measure.md`, "Explicit Conversion", step 2: "At monomorphic instantiation or saturation, CCS SHALL resolve r = scale('U → 'V) … if `'U` and `'V` lie in disconnected scale components, CCS SHALL emit `CCS8053`."
- **The chapter finds a bound from a conversion.** "Constraint Solving": dimension equalities come "from a `<measure 'U : D>` bound or a `Measure.convert` site". "Generalization of Measure Variables": "Generalization SHALL preserve dimension bounds."
- **One sentence supposes shared code.** The same section: "Each instantiated occurrence SHALL retain its dimensional identity when implementation code is shared." `native-type-mappings.md` line 38 says generic parameters "are monomorphized (specialized at each call site)". Two uses of `toMetres` with different ratios cannot share the multiplication.

:::add{key=rule.measure-conversion.generic kind=rule parent=sec.expressions.conversions keyword=MAY binds=term.party.program
       subject=term.measure.conversion cond=term.generic-parameter}
A program MAY write a [measure conversion][term.measure.conversion] `Measure.convert<V> x` in which `V`, or the measure of `x`, has in it a [generic parameter][term.generic-parameter] of a definition around it.
:::

:::relate{from=rule.measure-conversion.generic kind=exception_to to=rule.measure-conversion.ratio-exists}
:::

:::add{key=rule.measure-conversion.at-instantiation kind=rule parent=sec.expressions.conversions keyword=SHALL binds=term.party.implementation
       subject=term.measure.conversion cond=term.instantiation}
Where a measure of a [measure conversion][term.measure.conversion] has a [generic parameter][term.generic-parameter] in it, the implementation SHALL apply the rules on the [ratio][term.measure.ratio] of a measure conversion to the conversion as it is at each [instantiation][term.instantiation] that leaves no generic parameter in its measures, with each measure supplied in place of its parameter, and take the ratio of that instantiation for its [value][term.value].
:::

:::add{key=rule.measure-variable.dimension kind=rule parent=sec.types.numeric keyword=SHALL binds=term.party.implementation
       subject=term.constraint.dimension outcome=term.dimension}
The implementation SHALL take the [dimension][term.dimension] of a [generic parameter][term.generic-parameter] that has a [dimension bound][term.constraint.dimension] to be the dimension the bound names.
:::

:::add{key=rule.measure-conversion.bound-found kind=rule parent=sec.expressions.conversions keyword=SHALL binds=term.party.implementation
       subject=term.measure.conversion outcome=term.constraint.dimension}
Where exactly one [measure variable][term.measure.variable] in the measures of a [measure conversion][term.measure.conversion] has no [dimension bound][term.constraint.dimension], the implementation SHALL give that variable the dimension bound with which the two measures have the same [dimension][term.dimension].
:::
