---
key: spine-0171
title: Spine 171: real representation selection and rounding discipline
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** every reachable real value whose range is unobservable at concrete representation commitment is refused uniformly — both bare `float` and dimensioned `float<m>` require a guard, contract, or boundary, uniform with set 170 on integers. The project owner's words: "2". The set was drafted with `numeric-selection.md` §6's bare-`float` IEEE `f64` default exception and rewritten the same day; the chapter's bare-`float` exception differs from this decision. The other calls in this set are proposals in their wording.

Set 47 entered `term.representation` and stated that every real literal and arithmetic operation rounds to the representation chosen for it, leaving how that representation is chosen and how it rounds to a later set. `numeric-selection.md` and `rounding.md` specify both as **compile-time coeffects**: among the real representations offered by the compilation target (IEEE-754 formats, posits, fixed-point) whose representable interval covers the expression's analyzed [range enclosure][term.range-enclosure] `[a, b]`, the implementation deterministically selects the format minimizing **worst-case ULP-floored relative error** over `[a, b]`; an empty covering set is a hard error (`CCS8012`, shared with set 170), while a fixed boundary that covers `[a, b]` suboptimally is accepted with an informational `CCS8014` witness. Rounding modes are classified per target as *native*, *emulated*, or *unavailable* (refusing an unavailable required mode rather than silently substituting), exact power-of-two `Measure.convert` scalings (`2^k`) are 0-ULP exact, and any reachable real value (bare `float` or dimensioned `float<m>`) whose range remains unobservable at representation commitment is refused at compile time.

```
real representation & rounding (compile-time coeffects; never part of static type)
├─ target offers R(T)            IEEE-754, posit, fixed-point formats permitted by compilation target
├─ deterministic selection       among covering formats R_cov, pick minimum worst-case ULP-floored relative error
├─ boundary coverage             empty R_cov -> CCS8012; covering-but-suboptimal boundary -> accepted + CCS8014 witness
├─ rounding discipline           target capability is native / emulated / unavailable (unavailable -> hard error, no silent substitution)
├─ exact power-of-two scaling    Measure.convert by 2^k on reals is 0-ULP exact within representable range
└─ unobservable real range at representation commitment
   ├─ every unobservable real (bare float or dimensioned float<m>) is refused uniformly (matches set 170)  (decided)
   ├─ bare float defaults to IEEE f64 (when permitted); dimensioned float<m> is refused                    (not chosen)
   └─ every unobservable real (bare or dimensioned) defaults to IEEE f64 when permitted by target          (not chosen)
```

Where each entry comes from: the decision; `numeric-selection.md` §§1–5; `rounding.md` §§1–10; sets 6, 24, 47, 107, 129, and 170.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| How is a real representation selected from a target's offered formats? | Among covering formats offered by the target, pick the one minimizing worst-case ULP-floored relative error over the analyzed range enclosure `[a, b]` | `term.representation.real`, `rule.real-selection.minimum-error` |
| What if no permitted real representation covers `[a, b]`? | Refused at compile time (`CCS8012`, no silent saturation or overflow) | `rule.real-selection.coverage-required` |
| What if a fixed boundary covers `[a, b]` but a more accurate target representation exists? | Accepted, with informational witness `CCS8014` | `rule.real-selection.suboptimal-boundary-witness` |
| What happens when a real value's range is unobservable at commitment? | Refused uniformly for every reachable real — both bare `float` and dimensioned `float<m>` require a guard, contract, or boundary (decided) | `rule.real-selection.unobservable-refused` |
| What if a required rounding discipline is unavailable on the target? | Refused at compile time: the implementation never silently substitutes another rounding mode | `term.rounding-discipline`, `rule.rounding.unavailable-refused` |
| Does `Measure.convert` by an exact power of two (`2^k`) introduce rounding error on reals? | No: 0-ULP exact whenever the scaled value remains in representable range | `rule.rounding.power-of-two-convert-exact` |

**In a program.**

| Written | Analyzed range / context | Outcome |
|---|---|---|
| `let x = 0.5; x * x` on a CPU offering IEEE `f32`/`f64` | `[0.25, 0.25]` | selects format minimizing worst-case ULP-floored relative error (`f64`) |
| `let temp : float<K>` with `[250.0, 350.0]` on MCU offering fixed-point & `f32` | `[250.0, 350.0]` | selects format with lowest worst-case relative error over `[250.0, 350.0]` |
| `let f (x: float) = x + 1.0` (bare `float`, unobservable range, exported entry) | unobservable | refused (`diag.real.unobservable-range`): uniform with set 170 |
| `let f (x: float<m>) = x + 1.0<m>` (dimensioned, unobservable range) | unobservable | refused (`diag.real.unobservable-range`) |
| `let f (x: float) = require (-1000.0 <= x && x <= 1000.0); x + 1.0` | `[-999.0, 1001.0]` | accepted: bounded range enclosure selects best covering format |
| passing `float` with range `[0.0, 100.0]` to an `f32` wire boundary when `f64` is offered | `[0.0, 100.0]` covered by `f32` | accepted with `CCS8014` informational witness |
| passing `float` with range `[0.0, 1e50]` to an `f32` wire boundary (max ~`3.4e38`) | not covered by `f32` | refused (`CCS8012`) |
| requesting toward-`+inf` directed rounding on a GPU/MCU marking it *unavailable* | unavailable capability | refused (`diag.rounding.unavailable`) |
| `Measure.convert<kB, B> x` where `measure kB = 1024 * B` (`2^10`) | exact power-of-two scale | 0-ULP exact (exponent adjustment only) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Clef has no `float32`/`float64` type names, no rounding-cast syntax, no silent `f64` fallback on unobservable inputs, and no silent fallback when a required rounding mode is unavailable | sets 24, 47, `rule.real-selection.unobservable-refused`, and `rule.rounding.unavailable-refused` |
| Integer width inference (set 170) and real representation selection (this set) follow one uniform discipline: every concrete numeric value must have an observable bounded range enclosure at commitment, and coverage failure raises `CCS8012` | set 170 and this set |
| Changing the target (e.g. from CPU with `f64` to an MCU with fixed-point and `f32`) changes the selected representation deterministically without editing source types | `rule.real-selection.minimum-error` |
| Real constant expressions (set 107) still evaluate on the real numbers and round once to the selected result representation | sets 47 and 107 |

**Five calls I made.**

1. **Refuse every unobservable real uniformly (both bare `float` and dimensioned `float<m>`).** This was the question of the set, and it is decided so — eliminating any special case for IEEE `f64` and keeping integer and real representation commitment 100% uniform (sets 170 and 171).
2. **Reuse `CCS8012` (decided in set 170) for real coverage failure and enter `CCS8014` as an informational witness,** matching `numeric-selection.md` §5.
3. **Reuse `term.range-enclosure` (decided in set 170)** so both numeric kinds refer to the same compile-time range-enclosure concept.
4. **Capture the three-valued target rounding capability (native / emulated / unavailable)** through `rule.rounding.unavailable-refused`, guaranteeing that unavailable modes fail closed rather than silently substituting round-to-nearest-even.
5. **Include 0-ULP exact power-of-two `Measure.convert` scaling** from `rounding.md` §7 so binary unit conversions (`kB` <-> `B`) are guaranteed lossless within range.

**The alternatives, not chosen.**
- **Default bare `float` with an unobservable range to IEEE `f64` (when permitted by the target) while refusing dimensioned `float<m>`** (`numeric-selection.md` §6).
- **Default every unobservable real (bare or dimensioned) to IEEE `f64`** when permitted by the target.

**Left to later sets.**

- Opt-in scale centering / affine offset (`rounding.md` §8) for narrow non-zero intervals (e.g. `[299.5, 300.5]`).
- Directed-rounding syntax or scoped rounding-mode annotations (if exposed in source).
- Rounding tie-break semantics for `round`, `floor`, `ceiling`, and `truncate` (left from set 47).

**Found in the chapters, not resolved.**

- **`numeric-selection.md` §6 differs from the decision here:** the chapter permits bare `float` with an unobservable range to default to IEEE `f64` while refusing dimensioned `float<m>`; by decision, both bare and dimensioned unobservable reals are refused uniformly (matching `width-inference.md` §6 on integers).
- **`rounding.md` §5 classifies target rounding capabilities as native, emulated, or unavailable** without assigning a `CCS` diagnostic code to unavailable rounding modes.

:::add{key=term.representation.real kind=term parent=term.representation forms="real representation,real representations"}
# real representation
A [representation][term.representation] for the [real kind][term.numeric-kind.real] offered by the [compilation target][term.setting.compilation.target], such as an IEEE-754 floating-point format, a posit format, or a fixed-point format.
:::

:::add{key=term.rounding-discipline kind=term parent=sec.types.numeric after=term.measure forms="rounding discipline,rounding disciplines"}
# rounding discipline
The rounding rule carried at [compile time][term.phase.compile-time] for operations and boundary conversions of the [real kind][term.numeric-kind.real], such as round-to-nearest-even, toward zero, toward positive infinity, or toward negative infinity.
:::

:::add{key=diag.CCS8014 kind=diagnostic parent=sec.types.numeric after=diag.integer.range-unbounded code=CLEF3066}
# CCS8014
Informational witness reporting that a fixed boundary declaration covers the analyzed range enclosure of a real expression but achieves worse accuracy than another real representation permitted by the compilation target.
:::

:::add{key=diag.real.unobservable-range kind=diagnostic parent=sec.types.numeric after=diag.CCS8014 code=CLEF3067}
# unobservable real range
A reachable real value (bare or dimensioned) has no observable bounded range enclosure when its concrete representation is committed.
:::

:::add{key=diag.rounding.unavailable kind=diagnostic parent=sec.types.numeric after=diag.real.unobservable-range code=CLEF3068}
# rounding discipline unavailable on target
A required rounding discipline is classified as unavailable by the compilation target.
:::

:::add{key=rule.real-selection.minimum-error kind=rule parent=sec.types.numeric keyword=SHALL binds=term.party.implementation
       subject=term.representation.real}
For each reachable value of the [real kind][term.numeric-kind.real] with a bounded [range enclosure][term.range-enclosure] `[a, b]`, the implementation SHALL select from the covering [real representations][term.representation.real] offered by the [compilation target][term.setting.compilation.target] the representation that minimizes worst-case ULP-floored relative error over `[a, b]`.
:::

:::add{key=rule.real-selection.coverage-required kind=rule parent=sec.types.numeric keyword="SHALL NOT" binds=term.party.program
       subject=term.representation.real raises=diag.CCS8012}
A program SHALL NOT commit a value of the [real kind][term.numeric-kind.real] whose [range enclosure][term.range-enclosure] is covered by no [real representation][term.representation.real] permitted by the [compilation target][term.setting.compilation.target] or fixed boundary.
:::

:::add{key=rule.real-selection.unobservable-refused kind=rule parent=sec.types.numeric keyword="SHALL NOT" binds=term.party.program
       subject=term.representation.real raises=diag.real.unobservable-range}
A program SHALL NOT leave a reachable value of the [real kind][term.numeric-kind.real] (bare or carrying a [measure][term.measure]) with an unobservable or unbounded [range enclosure][term.range-enclosure] at [compile-time][term.phase.compile-time] representation commitment.
:::

:::add{key=rule.real-selection.suboptimal-boundary-witness kind=rule parent=sec.types.numeric keyword=SHALL binds=term.party.implementation
       subject=term.representation.real raises=diag.CCS8014}
Where a fixed boundary declaration covers the analyzed [range enclosure][term.range-enclosure] of a value of the [real kind][term.numeric-kind.real] but achieves strictly worse worst-case ULP-floored relative error than another permitted [real representation][term.representation.real], the implementation SHALL accept the boundary and emit the `CCS8014` informational witness.
:::

:::add{key=rule.rounding.unavailable-refused kind=rule parent=sec.types.numeric keyword="SHALL NOT" binds=term.party.program
       subject=term.rounding-discipline raises=diag.rounding.unavailable}
A program SHALL NOT require a [rounding discipline][term.rounding-discipline] that the [compilation target][term.setting.compilation.target] classifies as unavailable.
:::

:::add{key=rule.rounding.power-of-two-convert-exact kind=rule parent=sec.types.numeric keyword=SHALL binds=term.party.implementation
       subject=term.measure.conversion}
Where a [measure conversion][term.measure.conversion] on the [real kind][term.numeric-kind.real] multiplies by an exact power of two `2^k` and the scaled value remains within the representable range, the implementation SHALL perform the conversion with zero rounding error.
:::
