---
key: spine-0133
title: Spine 133: a conversion with two or more unbound measure variables
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** a conversion with two or more unbound measure variables is refused; the program must declare the dimension parameter and constrain the measure parameters to that dimension. The project owner's words: "2. They also need to constrain both measures as measures of that dimension". The set was drafted to infer fresh dimension variables and rewritten for the decision. The other calls in this set are proposals in their wording.

The hundred-and-fourth set of the expression layer. Set 130 finds the dimension bound of a single unbound measure variable in `Measure.convert<V> x`, as in `let f (x: float<'u>) = Measure.convert<m> x`. It left a conversion in which two or more measure variables have no bound — such as `let addIn (a: float<'u>) (b: float<'v>) = Measure.convert<'v> a + b`, where neither `'u` nor `'v` has a known dimension. Set 132 entered `<dimension 'D, measure 'U : 'D, measure 'V : 'D>`. This set settles whether a conversion infers fresh dimension variables for two or more unbound measure variables, or requires the program to write the dimension parameter and bounds.

```
Measure.convert<V> x, with no explicit parameter list
├─ one unbound measure variable        let f (x: float<'u>) = Measure.convert<m> x           (set 130)
│  └─ 'u gets the bound Length
└─ two or more unbound variables       let addIn (a: float<'u>) (b: float<'v>) = Measure.convert<'v> a + b
   ├─ refused: the program writes <dimension 'D, measure 'U : 'D, measure 'V : 'D>           (decided)
   └─ or each gets a fresh dimension variable, and the two dimensions unify                  (not chosen)
```

Where each entry comes from: the decision; `units-of-measure.md`, "Constraint Solving" and "Generalization of Measure Variables"; sets 120, 128, 129, 130 and 132.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| May a conversion have two or more unbound measure variables? | No, refused (decided). The program writes `<dimension 'D, measure 'U : 'D, measure 'V : 'D>` (or bounds all but at most one) | `rule.measure-conversion.at-most-one-unbound` |
| Does Set 130 still infer a bound when exactly one measure variable is unbound? | Yes | set 130, `rule.measure-conversion.bound-found` |

**In a program.** The definitions are `dimension Length`, `dimension Time`, `measure m : Length`, `measure km : Length = 1000 * m`, `measure s : Time` and `measure hr : Time = 3600 * s`.

| Written | Gives |
|---|---|
| `let addIn (a: float<'u>) (b: float<'v>) = Measure.convert<'v> a + b` | refused: both `'u` and `'v` have no dimension bound |
| `let addIn<dimension 'D, measure 'U : 'D, measure 'V : 'D> (a: float<'U>) (b: float<'V>) : float<'V> = Measure.convert<'V> a + b` | accepted (set 132): both measures are constrained to `'D` |
| `let toMetresProd (x: float<'u 'v>) = Measure.convert<m> x` | refused: both `'u` and `'v` have no dimension bound |
| `let toMetresProd<dimension 'D, measure 'U : 'D, measure 'V : Length / 'D> (x: float<'U 'V>) : float<m> = Measure.convert<m> x` | accepted: both measures are bounded |
| `let f (x: float<'u>) = Measure.convert<m> x` | accepted (set 130): only `'u` is unbound, so `'u` gets `: Length` |
| `let g<measure 'U, measure 'V> (a: float<'U>) (b: float<'V>) = Measure.convert<'V> a + b` | refused: neither `'U` nor `'V` has a dimension bound (and by set 120 the list is complete) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| A conversion never invents a new dimension variable out of thin air | `rule.measure-conversion.at-most-one-unbound`: a dimension parameter is always declared by a `<dimension 'D, ...>` list (set 132), or inherited by calling a definition that already declared one (`let addPair (a, b) = convertAndAdd a b`) |
| Every measure variable in a dimension-polymorphic conversion has its dimension bound written explicitly | `rule.measure-conversion.at-most-one-unbound` and set 120 |
| `let addPair (a, b) = convertAndAdd a b` still generalizes `'d` | set 132, `rule.generalization.dimension`: `addPair` calls `convertAndAdd`, not `Measure.convert` directly |

**Three calls I made.**

1. **Refused when two or more measure variables are unbound.** This was the question of the set. I recommended inferring fresh dimension variables, and it is decided the other way: the program must declare the dimension parameter and constrain both measures to it.
2. **Applies to any `Measure.convert` with two or more unbound measure variables,** whether one on each side (`'u` to `'v`) or two on one side (`'u 'v` to `m`). In every such case, the single-variable bound rule of set 130 does not determine the bounds uniquely without inventing a dimension variable.
3. **One diagnostic with a name and no code,** for a measure conversion with two or more unbound measure variables.

**The alternative, not chosen.** Give each unbound measure variable a fresh dimension variable and unify the two dimensions, letting set 132 generalize the remaining dimension variable(s) so `let addIn (a: float<'u>) (b: float<'v>) = Measure.convert<'v> a + b` needs no explicit list.

**Left to later sets.**

- How a generalized measure and dimension scheme is written out (presentation). *Measure presentation settled 2026-12-14 by set 148.*

**Found in the chapters, not resolved.**

- **The chapter differs from the decision.** `units-of-measure.md`, "Constraint Solving" and "Generalization of Measure Variables", solves coupled dimension equalities from `Measure.convert` sites and generalizes newly introduced dimension variables `'D`. The decision refuses inferring fresh dimension variables directly from `Measure.convert` and requires explicit `<dimension 'D, measure 'U : 'D, measure 'V : 'D>` bounds.

:::add{key=diag.measure-conversion.unbound-measures kind=diagnostic parent=sec.types.numeric after=diag.measure.dimension-bound code=CLEF3062}
# two or more unbound measure variables in a conversion
A measure conversion has two or more measure variables with no dimension bound.
:::

:::add{key=rule.measure-conversion.at-most-one-unbound kind=rule parent=sec.expressions.conversions keyword="SHALL NOT" binds=term.party.program
       subject=term.measure.conversion raises=diag.measure-conversion.unbound-measures}
A program SHALL NOT write a [measure conversion][term.measure.conversion] in which two or more [measure variables][term.measure.variable] have no [dimension bound][term.constraint.dimension].
:::
