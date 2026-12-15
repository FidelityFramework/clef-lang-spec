---
key: spine-0165
title: Spine 165: cyclic dimension abbreviations and infinite-type diagnostic
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** an occurs-check / infinite-type unification failure raises dedicated diagnostic `CCS8005` (`InfiniteType`), distinct from general type mismatch `CCS8003`, and cyclic dimension abbreviations are refused. The project owner's words: "1". The alternative considered was keeping occurs-check failures under `CCS8003`. The other calls in this set are proposals in their wording.

The hundred-and-thirty-second set of the expression layer (closing two open items from sets 115, 121, 128, and 132). First, Set 127 forbade cyclic measure abbreviations (`measure A = B` and `measure B = A`), while Sets 128 and 132 left cyclic dimension abbreviations (`dimension A = B` and `dimension B = A`) open. Second, Set 115 refused self-referential unification (`fun x -> x x`, requiring `'a = 'a -> 'b`) as a mismatch under `CCS8003`, while Set 121 noted that `error-handling.md` line 307 defines a dedicated code **`CCS8005`** ("Infinite type (a type variable occurs in its own solution)"). This set refuses cyclic dimension abbreviations and gives occurs-check / infinite-type failures dedicated **`CCS8005`**.

```
two cycle checks in type & dimension checking
├─ cyclic dimension abbreviation     dimension A = B; dimension B = A     refused (mirrors set 127)
└─ infinite type in unification      fun x -> x x   ('a required to equal 'a -> 'b)
   ├─ dedicated diagnostic CCS8005 (InfiniteType, per error-handling.md line 307)         (decided)
   └─ general type mismatch CCS8003 (keeps one mismatch code for all failed unification)  (not chosen)
```

Where each entry comes from: `error-handling.md` line 307 (`CCS8005`); `units-of-measure.md` ("Dimension Definitions"); sets 115, 121, 127, 128, and 132.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| May a dimension abbreviation lead back to itself (directly or mutually)? | No, refused | `rule.dimension-definition.not-cyclic` |
| May unification give a type variable a type that contains that same type variable? | No, refused with `CCS8005` (occurs check). The question of the set | `rule.unification.no-infinite-type` |

**In a program.**

| Written | Gives |
|---|---|
| `dimension X = X^2` | refused: cyclic dimension abbreviation |
| `dimension A = B` and `dimension B = A` | refused: mutually cyclic dimension abbreviations |
| `fun x -> x x` | refused with `CCS8005`: `'a` cannot unify with `'a -> 'b` (infinite type) |
| `let rec f x = f [x]` (with no parameter list) | refused with `CCS8005`: `'a` cannot unify with `array<'a>` |
| `let rec depth<'a> (x: 'a) n = if n = 0 then 0 else depth (x, x) (n - 1)` | still refused with `CCS8513` (unbounded polymorphic instantiation, sets 121 and 136) |
| `if c then 1 else "a"` | still refused with `CCS8003` (ordinary mismatch, not an infinite type) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Dimension abbreviations and measure abbreviations obey identical acyclicity rules | `rule.dimension-definition.not-cyclic` and set 127 `rule.measure-definition.not-cyclic` |
| Diagnostic messages immediately distinguish a genuine type mismatch (`int` vs `string`, `CCS8003`) from a self-referential occurs-check failure (`'a` vs `array<'a>`, `CCS8005`) | `rule.unification.no-infinite-type` |
| Set 121's `CCS8513` remains distinct: `CCS8005` is a single unification variable occurring inside its own solution, whereas `CCS8513` is an explicit polymorphic `let rec<'a>` growing across instantiations | sets 121 and 136 |

**Three calls I made.**

1. **Give infinite-type occurs-check failures their own diagnostic `CCS8005` (`error-handling.md` line 307).** This is the question of the set. Occurs-check errors (`fun x -> x x`, `let rec f x = f [x]`) are notoriously confusing when reported as generic type mismatches; a dedicated diagnostic makes the error self-explaining and matches the chapter's catalogue.
2. **Refuse cyclic dimension abbreviations with an unnamed diagnostic,** mirroring `diag.measure.cyclic-abbreviation` in set 127.
3. **No new term.** Uses existing `term.dimension.definition`, `term.unification`, and `term.type.static.variable`.

**The alternative.** Keep infinite-type unification failures under `CCS8003` (general mismatch, as in set 115) and drop `CCS8005` from the spine (keeping one fewer diagnostic code, while still entering `rule.dimension-definition.not-cyclic`).

**Left to later sets.**

- None.

**Found in the chapters, not resolved.**

- **`error-handling.md` line 307 lists `CCS8005`:** "Infinite type (a type variable occurs in its own solution)".
- **No chapter states an explicit rule for cyclic dimension abbreviations,** though `units-of-measure.md` gives `measure X = X^2` for measure abbreviations.

:::add{key=diag.dimension.cyclic-abbreviation kind=diagnostic parent=sec.types.numeric after=diag.dimension.not-in-scope code=CLEF3063}
# cyclic dimension abbreviation
A dimension abbreviation leads back to itself.
:::

:::add{key=diag.CCS8005 kind=diagnostic parent=sec.types.meanings code=CLEF3048}
# CCS8005
Unification requires a type variable to equal a type that contains that same type variable (an infinite type).
:::

:::add{key=rule.dimension-definition.not-cyclic kind=rule parent=sec.types.numeric keyword="SHALL NOT" binds=term.party.program
       subject=term.dimension.definition raises=diag.dimension.cyclic-abbreviation}
A program SHALL NOT write a [dimension definition][term.dimension.definition] `dimension D = E` whose dimension `E` contains `D` or a name whose own dimension definition leads back to `D`.
:::

:::add{key=rule.unification.no-infinite-type kind=rule parent=sec.types.meanings keyword="SHALL NOT" binds=term.party.program
       subject=term.unification raises=diag.CCS8005}
A program SHALL NOT require [unification][term.unification] to give a [type variable][term.type.static.variable] a [static type][term.type.static] that properly contains that same type variable.
:::
