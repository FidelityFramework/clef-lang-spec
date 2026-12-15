---
key: spine-0226
title: Spine 226: quire, exact fixed-point superaccumulators, and posit precision taper
track: rfc
status: draft
---

## Summary

A change set in `clef-lang-spec/spine/`, audited from upstream commit `914b5a8` (`spec: rounding and quire updates`, `archive/spec/numeric-selection.md` §§2, 10.2–10.5 and `archive/spec/rounding.md` §"The Quire").

**Decided 2026-12-16:** Option 1 — include continuous posit precision taper modeling, exact-accumulator (`16n`-bit quire, `800`-bit b-posit, and fixed-point superaccumulator) adequacy with single finalization rounding, compile-time refusal (`CLEF3068`) on missing capability or capacity evidence, and the prohibition against silent reassociation or fusion from syntactic pattern recognition alone. The project owner's words: `"1"`. The other calls in this set are proposals in their wording.

Extends set 171 (`0171-rounding-policy.md`, which established minimum-error real representation selection, coverage, and rounding policy) with the exact-accumulation and posit-taper rules added upstream in `914b5a8`:
- **Continuous posit precision taper:** Posit precision peaks around magnitude `1.0` and tapers symmetrically toward the regime extremes at very large and very small magnitudes. Selection diagnostics model this continuous taper at the actual range endpoints (never hard-coding illustrative endpoint figures or claiming posits have high tapered precision near zero; near-zero accumulation exactness comes strictly from the quire).
- **Quire & fixed-point superaccumulator adequacy:** An authorized exact accumulation (`fma`/`fold`/`reduce`-of-products) performs **no intermediate rounding**, applies the selected output format's complete rounding rule **exactly once** at finalization, preserves physical dimensions (e.g. `N * m` accumulates as `J`), and establishes finite capacity coverage for every product, partial sum, and permitted merge:
  - `16n` bits for a full-gamut posit of width `n`,
  - `800` bits for a bounded b-posit (`n > 12`), or
  - exact product scale plus `ceil(log2 N)` term headroom (or an established partial-sum envelope) for a fixed-point superaccumulator.
- **No silent fallback & no silent reassociation:** Missing target exact-accumulation capability or missing/inconsistent capacity evidence is refused at compile time (`diag.rounding.unavailable` / `CLEF3068`, never silently downgraded to lossy accumulation); pattern recognition alone never authorizes reassociation, fusion, or removal of intermediate rounding.

```
exact accumulation & posit taper (extending set 171; audited from upstream 914b5a8)
├─ continuous posit taper      peaks near 1.0, tapers symmetrically toward extremes; computed at actual endpoints
├─ exact accumulator adequacy  no intermediate rounding; single final rounding; dimensions preserved:
│  ├─ full-gamut posit (n)     16n bits
│  ├─ bounded b-posit (n > 12) 800 bits
│  └─ fixed-point superaccum   exact product scale + ceil(log2 N) term headroom (or established envelope)
├─ capability & capacity       missing target capability or unproved capacity -> compile-time refusal (CLEF3068)
└─ no silent reassociation     pattern recognition alone never removes intermediate rounding or reassociates
```

Where each entry comes from: upstream commit `914b5a8` (`archive/spec/numeric-selection.md` §§2, 10.2–10.5, 11 items 11–15; `archive/spec/rounding.md`); sets 125 and 171.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| How must selection model posit precision across `[a, b]`? | As a continuous taper peaking near `1.0` and tapering symmetrically toward large/small regime extremes, evaluated at the actual range endpoints without attributing near-zero exactness to tapered precision | `rule.real-selection.posit-taper` |
| What widths and rounding semantics govern authorized exact accumulation? | Zero intermediate rounding, single finalization rounding, preserved dimensions, and finite proved capacity (`16n` bits full-gamut posit, `800` bits b-posit `n > 12`, or exact product scale + `ceil(log2 N)` headroom for fixed-point superaccumulators) | `term.exact-accumulator`, `rule.exact-accumulation.adequacy-and-single-rounding` |
| What happens if exact-accumulation capability or capacity evidence is missing? | Refused at compile time (`diag.rounding.unavailable` / `CLEF3068`), never silently downgraded to lossy accumulation or an unlimited-capacity assumption | `rule.exact-accumulation.no-silent-fallback` |
| Does recognizing a reduction pattern authorize silent reassociation or fusion? | No: an implementation must not reassociate, fuse, or remove intermediate rounding without contract authorization | `rule.exact-accumulation.no-unproved-reassociation` |

**In a program.**

| Case | Outcome |
|---|---|
| `fma`/`fold`-of-products over posit32 (`n = 32`) with proved partial-sum coverage in 512-bit quire (`16 * 32`) | accepted: zero intermediate rounding, single finalization rounding, dimensions preserved |
| Fixed-point dot product of `N = 256` bounded products with exact product scale + `8` headroom bits | accepted: superaccumulator covers every partial sum and merge |
| Required exact accumulation on a target lacking the capability, or with unbounded term count `N` | refused (`CLEF3068`): never silently falls back to lossy accumulation |

**Calls I made.**

1. **Extend `sec.types.numeric` (set 171) directly** with `term.exact-accumulator` (covering both posit quires and fixed-point superaccumulators) and reuse `diag.rounding.unavailable` (`CLEF3068`, set 171) for missing exact-accumulation capability or capacity evidence — zero new diagnostics required.
2. **Keep internal Baker nanopass scheduling prose (`§10.2` active pattern implementation) out of normative rules**, stating only the observable semantic, capacity, and refusal guarantees.

**Left to later sets.**

- None; closes all semantic deltas from upstream commits `914b5a8` and `bbd8771`.

:::add{key=term.exact-accumulator kind=term parent=sec.types.numeric after=term.rounding-discipline forms="exact accumulator,quire,fixed-point superaccumulator"}
# exact accumulator
An internal compile-time-authorized accumulation carrier (a posit quire or a fixed-point superaccumulator) over a [real representation][term.representation.real] that defers rounding until a single finalization step while proving finite capacity coverage over every product, partial sum, and merge.
:::

:::add{key=rule.real-selection.posit-taper kind=rule parent=sec.types.numeric keyword=SHALL binds=term.party.implementation
       subject=term.representation.real}
Where a posit [real representation][term.representation.real] is evaluated for selection, the implementation SHALL model its continuous precision taper peaking around magnitude `1.0` and degrading symmetrically toward large and small regime extremes at the actual [range enclosure][term.range-enclosure] endpoints, attributing near-zero accumulation exactness strictly to an [exact accumulator][term.exact-accumulator].
:::

:::add{key=rule.exact-accumulation.adequacy-and-single-rounding kind=rule parent=sec.types.numeric keyword=SHALL binds=term.party.implementation
       subject=term.exact-accumulator}
For every authorized [exact accumulator][term.exact-accumulator] construction, the implementation SHALL perform zero intermediate rounding, apply the output [real representation][term.representation.real]'s complete [rounding discipline][term.rounding-discipline] exactly once at finalization while preserving [measure][term.measure] dimensions, and verify finite capacity covering every reachable product, partial sum, and merge (`16n` bits for a full-gamut posit of width `n`, `800` bits for a bounded b-posit with `n > 12`, or exact product scale plus `ceil(log2 N)` term headroom for a fixed-point superaccumulator).
:::

:::add{key=rule.exact-accumulation.no-silent-fallback kind=rule parent=sec.types.numeric keyword="SHALL NOT" binds=term.party.program
       subject=term.exact-accumulator raises=diag.rounding.unavailable}
A program SHALL NOT commit an [exact accumulator][term.exact-accumulator] construction whose required target capability is absent or whose finite capacity coverage over reachable products, partial sums, and merges cannot be established.
:::

:::add{key=rule.exact-accumulation.no-unproved-reassociation kind=rule parent=sec.types.numeric keyword="SHALL NOT" binds=term.party.implementation
       subject=term.exact-accumulator}
The implementation SHALL NOT reassociate, fuse, or eliminate intermediate rounding of an arithmetic reduction solely from syntactic pattern recognition without establishing the required [exact accumulator][term.exact-accumulator] or contract premises.
:::
