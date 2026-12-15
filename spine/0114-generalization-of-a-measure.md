---
key: spine-0114
title: Spine 114: generalization of a measure
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** a measure that nothing fixes is generalized. The project owner's words: "Any measure". The alternative considered was the measure `1`, as in F#. Set 111 was changed the same day. The other calls in this set are proposals in their wording.

The eighty-fifth set of the expression layer, and the fifth on inference. Set 111 left `let half x = x / 2.0`. The literal fixes the kind of `x`: a real. Nothing fixes its measure. A numeric type is a kind with a measure (set 24), so half of the type of `x` is known and half is not.

```
let half x = x / 2.0                 the kind of x is real; what is its measure?
├─ any measure                       half : float<'u> -> float<'u>                  (decided)
│  ├─ half 3.0<m> is 1.5<m>;  half 3.0 is 1.5
│  └─ the measure is generalized as a type is                                       (sets 110 and 112)
└─ the measure 1, as in F#           half : float -> float                          (not chosen)
   ├─ half 3.0<m> is refused
   └─ for any measure a program writes  (x: float<_>)

measure
└─ measure variable     'u     a measure not yet fixed; _ is one with no name
```

Where each entry comes from: `units-of-measure.md`, lines 101 to 111 and "Generalization of Measure Variables"; sets 24, 26, 27, 110, 111 and 112.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is the measure of a number where nothing fixes it? | A measure variable | `term.measure.variable` |
| Is a definition generic in such a measure? | Yes, as it is in a type (decided) | `rule.generalization.measure` |
| What sort has the generic parameter? | The measure sort | the same rule, an exception to set 27's rule that a generic parameter has the type sort unless declared otherwise |
| What does each use supply? | A measure of its own | `rule.instantiation.each-use` (set 110) |

**In a program.**

| Written | Gives |
|---|---|
| `let half x = x / 2.0` | `float<'u> -> float<'u>` |
| `half 3.0<m>`, `half 3.0` | `1.5<m>`, `1.5` |
| `let twice x = x * 2` | `int<'u> -> int<'u>` |
| `let sqr (x: float<_>) = x * x` | `float<'u> -> float<'u ^ 2>`, as the chapter gives it |
| `let sqr (x: float<1>) = x * x` | `float -> float`: the annotation fixes the measure |
| `let sumOfSquares x y = sqr x + sqr y` | `float<'u> -> float<'u> -> float<'u ^ 2>`: one measure, because the two operands of `+` have one type |
| `let next x = x + 1.5` | `float -> float`: the literal has the measure `1`, and `+` requires one type |
| `let ratio a b = a / b` | `int<'u> -> int<'v> -> int<'u/'v>`: the kind by set 111, the measures by this set |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `float<_>` is a real of any measure | set 26 reads an argument as a measure where the parameter has the measure sort; `_` is a variable with no name |
| A measure variable that can be reached through a name in scope is not generalized | the rule's last condition, as for a type |
| A definition that is not pure and is not a function is not generic in a measure either | the rule applies where sets 110 and 112 generalize |
| A check that two quantities have one measure is never lost | each use supplies its measures, and the operations are typed as before |

**Set 111 is changed.** Its rule made `x` in `let double x = x + x` "the integer kind with the measure `1`". The kind was decided; the measure was my call. With this set it would be odd for `let twice x = x * 2` to accept `3<m>` and `let double x = x + x` to refuse it. So set 111's rule now gives the integer kind and leaves the measure open: `double` is `int<'u> -> int<'u>`, and `double 3<m>` is `6<m>`.

**Five calls I made.**

1. **A measure that nothing fixes is generalized.** This was the question of the set, and it is decided so. The chapter says generalization of measures is "analogous to" that of types, and its example `sumOfSquares` is generic with nothing written on it.
2. **This is not F#'s answer for `half`.** I ran F# on the five definitions: `half` is `float -> float` and `twice` is `int -> int`, while `sumOfSquares` is `float<'u> -> float<'u> -> float<'u ^ 2>`. F# gives an operand with no type the type of the other operand, measure and all. The spine types a kind and a measure apart, so it has no need of that.
3. **"Measure variable" is the term,** the chapter's and the usual one, under "measure".
4. **Which measure schemes are the same is left out.** The chapter says `float<'u> -> float<1/'u>` and `float<'a 'b> -> float<1/('a 'b)>` "admit the same instances".
5. **The bound on a measure by its dimension is left out,** with dimensions.

**Left to later sets.**

- When two types with measure variables are the same type. *Taken up by set 125.*
- A measure parameter bounded by a dimension, `measure 'U : Length`. *Taken up by set 128.*
- Generic parameters of the measure sort that a program writes, `let travelTime<measure 'L, measure 'T> …`.

**Found in the chapters, not resolved.**

- **The chapter's example.** `units-of-measure.md` lines 101 to 111: `let sqr (x:float<_>) = x * x` and `let sumOfSquares x y = sqr x + sqr y`, with `val sqr : float<'u> -> float<'u ^ 2>` and `val sumOfSquares : float<'u> -> float<'u> -> float<'u ^ 2>`.
- **Its rule.** "Generalization of Measure Variables": "a generalization procedure produces measure variables over which a value, function, or member can be generalized", and "Generalization SHALL respect this equivalence and SHALL preserve constraints imposed by mutable state and the enclosing environment."
- **No chapter gives the type of a function like `half`,** where an operator and a literal fix the kind and nothing fixes the measure. I searched `units-of-measure.md` for every `let` and `val`.
- **The chapter writes `float<_>` where it wants any measure,** which is what F# needs. Under this set it is allowed and not needed.

:::add{key=term.measure.variable kind=term parent=term.measure forms="measure variable,measure variables"}
# measure variable
A [measure][term.measure] not yet fixed. It is written `'u`; `_` is one with no name.
:::

:::add{key=rule.generalization.measure kind=rule parent=sec.expressions.function-definitions keyword=SHALL binds=term.party.implementation
       subject=term.generalization outcome=term.sort.measure}
Where [generalization][term.generalization] applies to a definition, the implementation SHALL also make each [measure variable][term.measure.variable] that is in the type of a name the definition binds, and in the type of no name that is in [scope][term.scope] where the definition is written, a [generic parameter][term.generic-parameter] of the definition, with the [measure sort][term.sort.measure].
:::

:::relate{from=rule.generalization.measure kind=exception_to to=rule.generic-parameter.type-sort-unless-named}
:::
