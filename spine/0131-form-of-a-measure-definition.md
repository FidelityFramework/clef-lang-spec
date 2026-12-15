---
key: spine-0131
title: Spine 131: how a measure definition is written, and its scale
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Changed 2026-12-14 with set 194, by decision:** call 2 is refined by `rule.measure-definition.circle-inherits-dimension` (exception to `rule.measure-definition.circle-writes-dimension`) — at least one scaled measure in a consistent cycle must declare `: D`, and the other measures in that cycle inherit that dimension (`CCS8051` on disagreement; completely dimension-free cycles stay refused by `diag.measure-definition.circle-needs-dimension`). The project owner's words: "1".

**Decided 2026-12-13:** scaled measures may be defined in a circle where the numbers agree; a circle is refused only where they do not. The project owner's words: "No, if they agree". The alternative considered, and drafted first, was that any circle is refused. The set was rewritten for the decision. The other calls in this set are proposals in their wording.

The hundred-and-second set of the expression layer. Sets 127, 128 and 129 enter what the three measure definitions and the dimension definition mean, and each left the grammar. This set enters it, and says what the number in a scaled measure may be.

```
measure definition, as written
├─ measure m                                  base measure                     (set 127)
├─ measure m : Length                         base measure with its dimension  (set 128)
├─ measure N = kg * m / s^2                   measure abbreviation             (set 127)
└─ measure km = 1000 * m                      scaled measure                   (set 129)
   ├─ scale        1000, 3048 / 10000, 10^-9      a whole number, a quotient of two, or a whole number to a power
   ├─ shorthand    m / 1000                       the scale 1 / 1000
   ├─ not zero     0 * m, 1 / 0 * m               refused: CCS8055
   └─ in a circle  measure a = 10 * b, measure b = a / 10
      ├─ accepted where the numbers agree, and refused where they do not         (decided)
      ├─ or refused, whatever the numbers                                        (not chosen)
      └─ each measure in the circle writes its dimension
```

Where each entry comes from: `units-of-measure.md`, "Measure Definitions" and "Exact Rational Scale Graph"; sets 26, 127, 128 and 129.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| How is a measure definition written? | `measure`, a name, an optional `:` and dimension, an optional `=` and what it is defined as | `gram.measure-defn` |
| And a dimension definition? | `dimension`, a name, an optional `=` and a dimension | `gram.dimension-defn` |
| How is a scale written? | A whole number, a quotient of two, or a whole number to a whole exponent | `gram.scale`, `rule.measure-definition.scale-value` |
| What is `measure mm = m / 1000`? | A scaled measure with the scale 1/1000 | `rule.measure-definition.scale-value` |
| What is `measure x = 1 * m`? | An abbreviation: `1 * m` is a measure as written | `rule.measure-definition.abbreviation-first` |
| May a scale be zero, or divide by zero? | No, `CCS8055` | `rule.measure-definition.scale-not-zero` |
| May scaled measures be defined in a circle? | Yes, where the numbers agree (decided). Where they do not, `CCS8052` | `rule.measure-definition.circle-agrees` |
| What dimension has a scaled measure in a circle? | The one it writes. It is required to write one | `rule.measure-definition.circle-writes-dimension` |

**In a program.**

| Written | Gives |
|---|---|
| `measure km : Length = 1000 * m` | the scale is 1000 |
| `measure ft : Length = 3048 / 10000 * m` | the scale is 3048/10000 |
| `measure mm : Length = m / 1000` | the scale is 1/1000 |
| `measure nm : Length = 10^-9 * m` | the scale is one thousand-millionth |
| `measure KiB = 2^10 * byte` | the scale is 1024 |
| `measure x = 1 * m`, `measure y = m / 1` | abbreviations: `x` and `y` are the measure `m` |
| `measure z = 0 * m`, `measure z = 1 / 0 * m`, `measure z = m / 0` | refused |
| `measure a : Length = 10 * b` and `measure b : Length = a / 10` | accepted: the ratio from `a` to `b` is 10, whichever definition is followed |
| `measure a : Length = 10 * b` and `measure b : Length = 10 * a` | refused: round the circle, `a` comes to 100 times `a` |
| `measure a : Length = 10 * a` | refused: `a` comes to 10 times `a` |
| `measure a : Length = 2 / 2 * a` | accepted, and it says nothing: `a` is as a base measure is |
| `measure a = 10 * b` and `measure b = a / 10` | refused: in a circle, and neither writes its dimension |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| A scale is a positive fraction | `gram.scale` has no sign and no decimal point, and `rule.measure-definition.scale-not-zero` |
| `measure deg = pi / 180 * rad` and `measure h = 0.5 * m` are not measure definitions | no form of a scale has a name or a decimal point in it |
| A ratio is one number, whichever way round a circle it is worked out | `rule.measure-definition.circle-agrees` |
| A measure abbreviation still may not lead back to itself | set 127. This set changes nothing there |

**Seven calls I made.**

1. **A circle is accepted where the numbers agree.** This was the question of the set. I recommended refusing any circle, and it is decided the other way, as the chapter has it. "Agree" is entered as: following the definitions from a measure back to itself gives one times that measure.
2. **A scaled measure in a circle writes its dimension.** New with the rewrite, and to be confirmed or corrected. Set 129 gives a scaled measure the dimension of what it is defined from. In a circle that leads back to the measure itself, so nothing gives the dimension unless it is written.
3. **The shorthand `m / 1000` is kept.** The chapter has it. It is a second way to write `1 / 1000 * m`.
4. **A measure as written is an abbreviation.** `1 * m` and `m / 1` are measures by set 26's grammar, so neither is a scaled measure. The chapter's word is "scale-1 measure abbreviation".
5. **A scale that is not a fraction gets no rule.** The catalogue's `CCS8055` covers "a transcendental, floating-point, runtime or non-positive scale factor". Only zero can be written, so only zero has a rule (invariant 8).
6. **No access modifier in the grammar.** The chapter's productions have `access~opt`. Access is not entered.
7. **"Scale" is entered as a term,** under "scaled measure". Set 129 used the word without an entry.

**The alternative, not chosen.** Any circle is refused. Every scaled measure then leads, in a finite number of steps, to base measures.

**Changed in an earlier set.** Set 129, `rule.measure.ratio`: a ratio was found "once the name of every scaled measure is replaced". In a circle that never ends, so the rule now replaces "as many times as is needed".

**Left to later sets.**

- Where the two definitions are written, with modules. The chapter: "only at module or signature declaration head position".
- Whether `measure` and `dimension` are keywords. The chapter: they "remain ordinary identifiers elsewhere".
- An access modifier on a definition.

**Found in the chapters, not resolved.**

- **The chapter and the decision agree.** "Exact Rational Scale Graph": "If a declaration creates a cycle … whose product of edge weights is not `1` (for example both `measure a = 10 * b` and `measure b = 10 * a`), CCS SHALL reject it with `CCS8052` (`InconsistentScaleCycle`)."
- **The chapter's grammar has three forms after `=`.** "`measure-simp` — scale-1 measure abbreviation; `rational-scale '*' measure-simp` — exact positive rational scale relation; `measure-simp '/' positive-integer` — exact rational quotient shorthand".
- **`positive-integer` is not defined in the chapter's grammar.** The spine has `int`, which can be zero. So zero is refused by a rule here.
- **The removed form has a code.** "The former `[<Measure>] type` form SHALL be rejected with `CCS0040`". It is something the language does not have, so it gets no entry (invariant 8).

:::add{key=term.measure.definition.scaled.scale kind=term parent=term.measure.definition.scaled forms="scale,scales"}
# scale
The number written in the definition of a [scaled measure][term.measure.definition.scaled]: the 1000 in `measure km = 1000 * m`.
:::

:::add{key=gram.scale kind=grammar parent=sec.types.numeric subject=term.measure.definition.scaled.scale}
scale := int | int '/' int | int '^' integer-exponent
:::

:::add{key=gram.measure-scale-expr kind=grammar parent=sec.types.numeric}
measure-scale-expr := measure | scale '*' measure | measure '/' int
:::

:::add{key=gram.measure-defn kind=grammar parent=sec.types.numeric subject=term.measure.definition}
measure-defn := 'measure' ident ( ':' measure )? ( '=' measure-scale-expr )?
:::

:::add{key=gram.dimension-defn kind=grammar parent=sec.types.numeric subject=term.dimension.definition}
dimension-defn := 'dimension' ident ( '=' measure )?
:::

:::add{key=diag.CCS8052 kind=diagnostic parent=sec.types.numeric after=diag.CCS8051 code=CLEF3059}
# CCS8052
Scaled measures are defined in a circle, and their scales do not agree.
:::

:::add{key=diag.CCS8055 kind=diagnostic parent=sec.types.numeric after=diag.CCS8054 code=CLEF3060}
# CCS8055
The scale of a scaled measure is zero, or divides by zero.
:::

:::add{key=rule.measure-definition.abbreviation-first kind=rule parent=sec.types.numeric keyword=SHALL binds=term.party.implementation
       subject=term.measure.definition.abbreviation}
Where what follows `=` in a [measure definition][term.measure.definition] has the form of a [measure][term.measure], the implementation SHALL take the definition to be a [measure abbreviation][term.measure.definition.abbreviation].
:::

:::add{key=rule.measure-definition.scale-value kind=rule parent=sec.types.numeric keyword=SHALL binds=term.party.implementation
       subject=term.measure.definition.scaled.scale}
The implementation SHALL take the [scale][term.measure.definition.scaled.scale] of a [scaled measure][term.measure.definition.scaled] to be, exactly: for `a * e`, the whole number `a`; for `a / b * e`, `a` divided by `b`; for `a ^ n * e`, `a` to the power `n`; and for `e / b`, one divided by `b`.
:::

:::add{key=rule.measure-definition.scale-not-zero kind=rule parent=sec.types.numeric keyword="SHALL NOT" binds=term.party.program
       subject=term.measure.definition.scaled.scale raises=diag.CCS8055}
A program SHALL NOT define a [scaled measure][term.measure.definition.scaled] whose [scale][term.measure.definition.scaled.scale] is zero, or is written with a division by zero or with zero to a negative exponent.
:::

:::add{key=diag.measure-definition.circle-needs-dimension kind=diagnostic parent=sec.types.numeric after=diag.CCS8055 code=CLEF3061}
# dimension not written in a circle
A scaled measure whose definition leads back to it does not write its dimension.
:::

:::add{key=rule.measure-definition.circle-agrees kind=rule parent=sec.types.numeric keyword="SHALL NOT" binds=term.party.program
       subject=term.measure.definition.scaled raises=diag.CCS8052}
A program SHALL NOT define a [scaled measure][term.measure.definition.scaled] `u` from a measure that leads back to `u`, through `u` itself or through a name whose own [measure definition][term.measure.definition] leads back to `u`, unless replacing each such name by what it is defined as, until `u` is the only one left, gives the number one times the [measure][term.measure] `u`.
:::

:::add{key=rule.measure-definition.circle-writes-dimension kind=rule parent=sec.types.numeric keyword="SHALL NOT" binds=term.party.program
       subject=term.measure.definition.scaled outcome=term.dimension raises=diag.measure-definition.circle-needs-dimension}
A program SHALL NOT define a [scaled measure][term.measure.definition.scaled] from a measure that leads back to it without writing the [dimension][term.dimension] of the scaled measure, as `measure u : D = k * e`.
:::
