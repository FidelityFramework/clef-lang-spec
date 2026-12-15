---
key: spine-0148
title: Spine 148: how a measure is written out
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** keep scale-1 measure abbreviations when writing out a non-`1` measure, expand to cancel and omit when equivalent to `1`, and order factors canonically. The project owner's words: "1". Sets 125, 127, and 133 are updated to mark presentation settled the same day. The alternatives considered were always expanding abbreviations to base measures and leaving presentation implementation-defined. The other calls in this set are proposals in their wording.

The hundred-and-nineteenth set of the expression layer. Sets 125, 127, and 133 each left how a measure that the implementation finds is written out in diagnostics, inferred signatures, and tooling. Two measures with the same exponents are the same measure (set 125), and a scale-1 measure abbreviation `measure b = a * a` is the same measure as `a^2` (set 127). This set settles how the implementation displays an inferred measure such as `1<b> / 1<a>`: preserving scale-1 abbreviations unless the whole measure cancels to `1` (`int<b/a>`, as `units-of-measure.md` and F# do).

```
displaying a measure found by the implementation
├─ canonical order          variables alphabetically, then measure names alphabetically;
│                           positive exponents before '/', negative exponents after '/'
│                           m^1 kg s^-1     ->   kg m / s
│                           m^(1/2) s^(-1/2) ->  m^(1/2) / s^(1/2)
├─ measure equal to 1       omitted: float<1> displays as float, int<b/a^2> as int
└─ scale-1 abbreviations    measure b = a * a; let x = 1<b> / 1<a>
   ├─ preserved unless the measure equals 1: int<b/a> (and int<N> stays int<N>)           (decided)
   ├─ or always expanded to base measures:   int<a>   (and int<N> becomes int<kg m / s^2>) (not chosen)
   └─ or implementation-defined (any equivalent measure may be displayed)                 (not chosen)
```

Where each entry comes from: the decision; `units-of-measure.md`, "Relations of Measures" (lines 224–246); sets 125, 127, 128, 129, 132, and 133.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| In what order are the factors of a displayed measure written? | Positive exponents before `/` and negative exponents after `/` (written positive; exponent `1` omitted); within each side, measure variables alphabetically, then measure names alphabetically | `rule.measure.presentation.canonical-order` |
| How is a measure equivalent to `1` displayed? | Omitted (the plain numeric type, e.g. `float`, `int`), expanding abbreviations where needed so cancellations to `1` disappear | `rule.measure.presentation.one-omitted` |
| Are scale-1 measure abbreviations kept or expanded when displaying a non-`1` measure? | Kept as written (not expanded to base measures), unless the whole measure is equivalent to `1` (decided) | `rule.measure.presentation.abbreviations-kept` |
| How are fractional exponents displayed? | As reduced fractions in parentheses (`m^(1/2)`, `1 / s^(3/2)`), with positive denominator | `rule.measure.presentation.fractional-exponent` |

**In a program.** The definitions are `measure m`, `measure s`, `measure kg`, `measure N = kg * m / s^2`, `measure a`, `measure b = a * a`, `measure km = 1000 * m`. I ran the F# column for the integer-exponent rows.

| Expression | Displayed type | F# |
|---|---|---|
| `1.0<m^1 kg s^-1>` | `float<kg m / s>` | `float<kg m/s>` |
| `1.0<N>` | `float<N>` | `float<N>` |
| `1<b> / 1<a>` | `int<b / a>` (abbreviations kept) | `int<b/a>` |
| `1<b> / 1<a * a>` | `int` (equivalent to `1`, so expanded and omitted) | `int` |
| `1.0<km> / 1.0<m>` | `float<km / m>` (scaled measure is not an abbreviation, set 129) | no scaled measures in F# |
| `sqrt 2.0<m>` | `float<m^(1/2)>` | `float<m^(1/2)>` |
| `1.0 / sqrt 2.0<s>` | `float<1 / s^(1/2)>` | `float<1/s^(1/2)>` |
| `fun (x: float<'v>) (y: float<'u>) -> x * y * 1.0<m>` | `float<'v> -> float<'u> -> float<'u 'v m>` | variables before names, alphabetical |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `1.0<N>` and `1.0<kg m / s^2>` remain the same measure for type checking even though they display differently | set 127, `rule.measure-definition.abbreviation-is-same`; presentation never changes measure equality |
| A scaled measure `km` never cancels against `m` in presentation (`float<km / m>`) | set 129: a scaled measure is a distinct measure, not an abbreviation |
| Generalized dimension bounds display in `<dimension 'D, measure 'U : 'D>` form, with dimensions ordered by the same rule | sets 128 and 132 |
| `float<m^(2/4)>` displays as `float<m^(1/2)>`, and `float<m^(2/2)>` as `float<m>` | `rule.measure.presentation.fractional-exponent` and `rule.measure.presentation.canonical-order` |

**Five calls I made.**

1. **Keep scale-1 abbreviations when displaying non-`1` measures, and expand to cancel when equivalent to `1`.** This was the question of the set, and it is decided so. It matches both `units-of-measure.md` lines 233–246 and F# verbatim, and keeps domain units like `float<N>`, `float<Pa>`, and `float<J>` readable in errors and tooltips instead of exploding them into `float<kg m / s^2>`. The tradeoff is that `1<b> / 1<a>` displays as `int<b / a>` rather than `int<a>`.
2. **Require canonical ordering of factors (`SHOULD` vs `SHALL`).** Drafted as `SHALL` so diagnostics and tooling signatures are deterministic across implementations, matching `units-of-measure.md` lines 224–230.
3. **Extend the chapter's integer-exponent rule cleanly to set 125's fractional exponents:** lowest terms, positive denominator, parenthesized; numerator `1` with denominator `1` omitted.
4. **No new term and no new diagnostic.** Presentation rules bind `term.party.implementation` on existing `term.measure`, `term.measure.variable`, `term.measure.definition.abbreviation`, and `term.diagnostic`.
5. **Spacing around `/` is not legislated** (`kg m / s` and `kg m/s` both follow the factor order).

**The alternatives, not chosen.**
- **Always expand scale-1 abbreviations to base measures in canonical order.** Every equal measure has one unique display string (`1<b> / 1<a>` displays as `int<a>`), at the cost of displaying `float<N>` as `float<kg m / s^2>`.
- **Leave measure presentation implementation-defined** (requiring only that any displayed measure be equivalent to the inferred measure and that `1` be omitted), so compilers and IDEs can experiment with heuristic abbreviation folding (like displaying `float<kg m / s^2>` as `float<N>` when `N` is in scope).

**Left to later sets.**

- Whether a compiler or IDE may fold base products back into an in-scope abbreviation (e.g. displaying `kg m / s^2` as `N`).
- Formatting of full generalized schemes with multiple constraints in signatures, with modules and signatures.

**Found in the chapters, not resolved.**

- **The chapter matches Option 1 verbatim.** `units-of-measure.md` lines 224–246 specify the exact factor ordering (measure parameters alphabetically, then measure identifiers alphabetically; positive powers before `/`, negative powers after `/`) and give the exact `1<b> / 1<a>` (`int<b/a>`) and `1<b> / 1<a a>` (`int`) examples, inherited from F#.
- **The chapter's presentation wording assumes integer exponents** ("Powers are positive and greater than 1"), which set 125 generalized to rational fractions (`m^(1/2)`).

:::add{key=rule.measure.presentation.canonical-order kind=rule parent=sec.types.numeric keyword=SHALL binds=term.party.implementation
       subject=term.measure}
Where the implementation writes out a [measure][term.measure] in a [diagnostic][term.diagnostic] or inferred type, it SHALL write factors with positive exponents before `/` and factors with negative exponents after `/` (with positive exponents written after `/`, an exponent of `1` omitted, and `1` written before `/` where no factor has a positive exponent), ordering [measure variables][term.measure.variable] alphabetically before measure names ordered alphabetically on each side.
:::

:::add{key=rule.measure.presentation.one-omitted kind=rule parent=sec.types.numeric keyword=SHALL binds=term.party.implementation
       subject=term.measure}
Where a [measure][term.measure] is the same measure as `1` (including after expanding [measure abbreviations][term.measure.definition.abbreviation]), the implementation SHALL omit the measure when writing out the numeric type in a [diagnostic][term.diagnostic] or inferred type.
:::

:::add{key=rule.measure.presentation.abbreviations-kept kind=rule parent=sec.types.numeric keyword="SHALL NOT" binds=term.party.implementation
       subject=term.measure.definition.abbreviation}
Where a [measure][term.measure] is not the same measure as `1`, the implementation SHALL NOT expand [measure abbreviations][term.measure.definition.abbreviation] when writing out that measure in a [diagnostic][term.diagnostic] or inferred type.
:::

:::add{key=rule.measure.presentation.fractional-exponent kind=rule parent=sec.types.numeric keyword=SHALL binds=term.party.implementation
       subject=term.measure}
Where a factor of a [measure][term.measure] written out by the implementation has a non-whole fractional exponent, the implementation SHALL write that exponent in lowest terms with a positive denominator in parentheses, as `m^(1/2)`.
:::
