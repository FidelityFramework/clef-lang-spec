---
key: spine-0192
title: Spine 192: irrational measure conversion ratios
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** Clef **accepts irrational measure conversion ratios on reals** as exact real constant factors computed on the real numbers and rounded once to the result representation (integers still require a whole-number ratio via `CCS8054`, and declared measure scales in `measure km = 1000 * m` still stay exact positive rationals in $\mathbb{Q}_{>0}$). The project owner's words: `"What is the cost of 2? That seems like the best option"` and `"2"`. The set was drafted refusing irrational ratios and rewritten the same day; `rule.measure-conversion.ratio-fraction` and `diag.measure-conversion.ratio-not-fraction` are removed from set 129 under Invariant 8 the same day. The other calls in this set are proposals in their wording.

Closes the unconfirmed side-call left in set 129 (`0129-scaled-measure-and-conversion.md`, line 12 and call 3). Set 125 allowed rational measure exponents such as `m^(1/2)`, and set 129 entered scaled measures (`measure km : Length = 1000 * m`) and `Measure.convert<V> x`. When fractional exponents combine with a scaled measure whose scale is not an exact power — for example `Measure.convert<m^(1/2)> 4.0<km^(1/2)>` — the exact mathematical ratio is $\sqrt{1000}$, which is irrational. Because declared scale definitions remain exact positive rationals in $\mathbb{Q}_{>0}$ (set 131), the exact ratio of any conversion is a positive algebraic real $r = \prod k_i^{p_i/q_i}$ known at compile time; on reals, `Measure.convert<V> x` multiplies `x` by that exact real factor and rounds once to the result representation (consistent with sets 107 and 126), while on integers any non-whole ratio (rational or irrational) continues to fail with `CCS8054`.

```
Measure.convert<V> x  where fractional measure exponents yield ratio r = k^(p/q)
├─ r is a whole number (e.g. km -> m, ratio 1000)                accepted on integers and reals (set 129)
├─ r is a positive fraction (e.g. km/hr -> m/s, ratio 5/18)      accepted on reals; refused on integers (CCS8054)
└─ r is irrational (e.g. km^(1/2) -> m^(1/2), ratio sqrt(1000))
   ├─ accepted on reals as an exact real factor rounded once to the result representation (decided)
   │  (consistent with sets 107 & 126; still refused on integers via CCS8054)
   └─ or refused: diag.measure-conversion.ratio-not-fraction                              (not chosen)
```

Where each entry comes from: the decision; `units-of-measure.md`, "Exact Rational Scale Graph" and "Explicit Conversion (`Measure.convert`)"; sets 107, 125, 126, 129, and 131.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| May `Measure.convert<V> x` on a real convert between fractional-exponent measures whose exact ratio is irrational (such as `km^(1/2)` to `m^(1/2)`)? | Yes: the implementation computes the exact positive real ratio on the real numbers and rounds the converted result once to the representation chosen for the result (decided) | `rule.measure-conversion.real-ratio` |
| Do declared measure scales (`measure km = 1000 * m`) stay exact positive rationals, and do integer conversions still require whole ratios? | Yes: scale definitions stay in $\mathbb{Q}_{>0}$ (set 131) and integer conversions with any non-whole ratio remain refused by `CCS8054` (set 129) | sets 129 and 131 |

**In a program.** `measure m : Length`, `measure km : Length = 1000 * m`, `measure Mm : Length = 1000000 * m`.

| Written | Gives |
|---|---|
| `Measure.convert<m> 2.0<km>` | `2000.0<m>` (ratio `1000`) |
| `Measure.convert<m^(1/2)> 4.0<Mm^(1/2)>` | `4000.0<m^(1/2)>` (ratio `1000000^(1/2) = 1000`) |
| `Measure.convert<m^(1/2)> 4.0<km^(1/2)>` | accepted (decided): $4 \cdot \sqrt{1000}$ rounded once to the result representation |
| `Measure.convert<m^(1/2)> 4<km^(1/2)>` (integer) | refused (`CCS8054`: ratio $\sqrt{1000}$ is not a whole number) |
| `Measure.convert<m^(1/2)> (Measure.convert<km^(1/2)> x)` | `x` up to rounding |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Cycle consistency (`CCS8052`, set 131) and scale-graph definitions (`gram.scale`) stay purely in exact rational arithmetic $\mathbb{Q}_{>0}$; irrational factors appear only when taking rational powers of rational scales during real `Measure.convert` | sets 129, 131, and `rule.measure-conversion.real-ratio` |
| Every fractional-exponent real conversion between scale-related measures succeeds uniformly, matching `side ** 0.5` (set 126) and exact real constant evaluation (set 107) | sets 107, 126, and `rule.measure-conversion.real-ratio` |
| `rule.measure-conversion.ratio-fraction` and `diag.measure-conversion.ratio-not-fraction` are removed from set 129 under Invariant 8 | Invariant 8 and set 129 |

**Two calls I made.**

1. **Accept irrational conversion ratios on reals, evaluated on the real numbers and rounded once to the result representation.** This was the question of the set, and it is decided so. It aligns fractional-exponent measure conversions seamlessly with sets 107 and 126 at zero complexity cost to the rational scale graph (declared scales remain strictly in $\mathbb{Q}_{>0}$).
2. **Remove `rule.measure-conversion.ratio-fraction` and `diag.measure-conversion.ratio-not-fraction` from set 129** under Invariant 8 in the same pass.

**The alternative, not chosen.** Refuse any `Measure.convert` whose exact ratio is not a positive rational fraction (`diag.measure-conversion.ratio-not-fraction`), forcing programmers to multiply manually by `(1000.0 ** 0.5)<m^(1/2)/km^(1/2)>`.

**Changed in an earlier set.**

- Set 129: `rule.measure-conversion.ratio-fraction` and `diag.measure-conversion.ratio-not-fraction` are removed under Invariant 8, and the `km^(1/2) -> m^(1/2)` example is updated to accepted.

**Found in the chapters, not resolved.**

- **`units-of-measure.md` ("Exact Rational Scale Graph")** states that scale-graph resolution yields a ratio in $\mathbb{Q}_{>0}$ without addressing fractional measure exponents (set 125) whose exact scale ratio is an algebraic irrational such as $\sqrt{1000}$.

:::add{key=rule.measure-conversion.real-ratio kind=rule parent=sec.expressions.conversions keyword=SHALL binds=term.party.implementation
       subject=term.measure.conversion cond=term.numeric-kind.real}
Where a [measure conversion][term.measure.conversion] `Measure.convert<V> x` on a number of the [real kind][term.numeric-kind.real] has a defined [ratio][term.measure.ratio] — whether rational or an irrational real arising from fractional exponents on rational [scales][term.measure.definition.scaled.scale] — the implementation SHALL accept it and give the exact product of `x` and that ratio on the real numbers, rounded once to a value that the [representation][term.representation] chosen for the result holds.
:::
