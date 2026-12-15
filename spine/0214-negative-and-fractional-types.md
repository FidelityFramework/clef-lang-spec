---
key: spine-0214
title: Spine 214: optional negative and fractional types (Neg<'A>, Frac<'A>)
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-15:** optional `Neg<'A>` and `Frac<'A>` (`CCS8475`–`CCS8478`) are included as a zero-cost optional core language extension (matching `negative-and-fractional-types.md` and `NegativeAndFractionalTypes.v`). The project owner's words: "1". The alternative considered was excluding/deferring them from core under Invariant 8. The other calls in this set are proposals in their wording.

Enters Clef's optional compact-closed extension of the Native Type Universe from `negative-and-fractional-types.md`: **negative types (`Neg<'A>`)** (additive adjoints / directed consumer wires, `0 <-> 'A + Neg<'A>`) and **value-indexed fractional types (`Frac<'A>`)** (Chen–Sabry multiplicative inverses, `1 <-> 'A * Frac<'A>`):
- **Zero-cost optionality & nominal syntax:** Compilation units not naming `Neg<'A>` or `Frac<'A>` pay zero cost (zero linearity passes, zero solver calls, zero new keywords; `/` stays strictly for units of measure). Neither participates in implicit subtyping with `'A`.
- **Core combinators:** `Neg.eta : unit -> 'A * Neg<'A>`, `Neg.eps : 'A -> Neg<'A> -> unit`, `Neg.adjoint : ('A -> 'B) -> (Neg<'B> -> Neg<'A>)`, `Frac.alloc : 'A -> 'A * Frac<'A>`, `Frac.discharge : 'A -> Frac<'A> -> Result<unit, int>`.
- **Strict linearity & cancellation (`CCS8475`–`CCS8478`):**
  - Every `Neg<'A>` or `Frac<'A>` binding must be consumed **exact multiplicity 1** along every reachable path (`CCS8475`).
  - No uncancelled `Neg<'A>` or `Frac<'A>` may escape `main`, an FFI boundary, or a non-reversible entry point (`CCS8476`).
  - Direct `eta`–`eps` wire pairs cancel statically on the PHG to zero runtime instructions.
  - Tiered `Frac.discharge`: Tier 0 (`unsat` for `v <> w`) elides the check to `Ok ()`; Tier 1 (`unknown`) retains one equality check returning `Result<unit, int>`; Tier 2 (`sat` counterexample) traps at compile time (`CCS8477`).
  - `Neg.adjoint` establishes structural reversal only; invoking it over lossy floating-point/posit rounding without an exactness witness fails (`CCS8478`).

The scope question is architectural: **should optional `Neg<'A>` and `Frac<'A>` (`CCS8475`–`CCS8478`) be included in the core Clef language specification** (zero-cost optional when unused, matching `negative-and-fractional-types.md` and `NegativeAndFractionalTypes.v`), or **deferred/excluded from core Clef under Invariant 8** (keeping compact-closed linear/reversible duals out of the core language)?

```
optional compact-closed type extension (negative-and-fractional-types.md; zero-cost when unused)
├─ Neg<'A>    additive dual (Neg.eta, Neg.eps, Neg.adjoint; lossy float reversal -> CCS8478)
├─ Frac<'A>   value-indexed multiplicative dual (Frac.alloc, Frac.discharge -> tiered / CCS8477)
├─ linearity  exact multiplicity 1 (CCS8475); zero residual at closed boundaries (CCS8476)
└─ core language status:
   ├─ included as zero-cost optional core extension (matching chapter & NegativeAndFractionalTypes.v) (decided)
   └─ or excluded / deferred from core Clef under Invariant 8 (withdraw set 214)                      (not chosen)
```

Where each entry comes from: `negative-and-fractional-types.md` §§1–5 (lines 1–53); sets 167, 171, and 175.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| How are negative and fractional types written, and what do they cost when unused? | Nominal generic constructors `Neg<'A>` and `Frac<'A>` (zero new keywords, zero implicit subtyping); compilation units not referencing them pay zero linearity or solver cost (decided) | `term.negative-type`, `term.fractional-type`, `rule.negative-fractional.optional-nominal` |
| What linearity and boundary rules govern `Neg<'A>` and `Frac<'A>`? | Exact multiplicity 1 along every reachable path (`CCS8475`) and zero uncancelled residual escaping `main`, an FFI boundary, or a non-reversible entry (`CCS8476`) | `rule.negative-fractional.strict-linearity`, `rule.negative-fractional.no-residual-escape` |
| How is `Frac.discharge` verified and what does `Neg.adjoint` require over reals? | Tiered discharge (Tier 0 elided, Tier 1 single equality check returning `Result<unit, int>`, Tier 2 compile-time trap `CCS8477`); `Neg.adjoint` over lossy floating-point/posit rounding without an exactness witness is refused (`CCS8478`) | `rule.fractional.tiered-discharge`, `rule.negative.adjoint-exactness` |

**In a program.**

| Written | Outcome (Option 1: included in core) | Outcome (Option 2: excluded) |
|---|---|---|
| `let x, debt = Frac.alloc 42 in Frac.discharge 42 debt` | Tier 0 proves `42 = 42`; cancels to `Ok ()` with zero instructions | not in Clef |
| `let x, debt = Frac.alloc 42 in Frac.discharge 99 debt` | refused (`CCS8477`: counterexample proves `42 <> 99`) | not in Clef |
| `let x, debt = Frac.alloc 42 in x` (drops `debt`) | refused (`CCS8475`: multiplicity 0) | not in Clef |
| `let x, n = Neg.eta () in (n, n)` (duplicates `n`) | refused (`CCS8475`: multiplicity 2) | not in Clef |
| `Neg.adjoint (fun (x: float) -> x * 0.1)` (lossy rounding) | refused (`CCS8478`: unwitnessed numerical reversal) | not in Clef |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Above the witness boundary, `Neg<'A>` and `Frac<'A>` lower solely to saturated PHG structure and standard portable MLIR (`func`/`scf`/`arith`/`memref`), never a custom reversible dialect | `negative-and-fractional-types.md` §3 item 6 |
| The laws of this chapter are mechanized with zero axioms in `NegativeAndFractionalTypes.v` | `negative-and-fractional-types.md` §5 |
| Under Option 2, this set is withdrawn under Invariant 8 and `Neg<'A>`, `Frac<'A>`, and `CCS8475`–`CCS8478` are not in the core spine | Invariant 8 |

**Two calls I made.**

1. **Include `Neg<'A>` and `Frac<'A>` (`CCS8475`–`CCS8478`) as a zero-cost optional core extension, matching `negative-and-fractional-types.md` and its mechanized Rocq theory `NegativeAndFractionalTypes.v`.** This was the question of the set, and it is decided so: zero impact on ordinary code that does not name `Neg`/`Frac`, while enabling statically verified reversible/adjoint dataflows and value-indexed resource accounting.
2. **Enter `CCS8475`–`CCS8478` directly from `negative-and-fractional-types.md` §4** under a new section `sec.representation.negative-fractional` right after `sec.representation.fractional-permissions` (set 175).

**The alternative, not chosen.** Exclude / defer `Neg<'A>` and `Frac<'A>` from core Clef under Invariant 8 (withdrawing this set), keeping Clef's core type system focused on standard algebraic types, ownership/regions, and fractional permissions without compact-closed linear duals.

**Left to later sets.**

- Integration of `Neg.adjoint` with reverse-mode automatic differentiation (`AD`) combinators if added.

**Found in the chapters, not resolved.**

- **`negative-and-fractional-types.md` §3 item 4** permits a Tier 1 dynamic equality fallback for `Frac.discharge` returning `Result<unit, int>` (which is total via `Result`, compatible with set 181, while Tier 2 traps at compile time with `CCS8477`).

:::add{key=sec.representation.negative-fractional kind=section parent=ch.representation after=sec.representation.fractional-permissions}
# Negative and fractional types
Optional compact-closed linear duals (`Neg<'A>` and `Frac<'A>`), strict multiplicity checking, and static cancellation.
:::

:::add{key=term.negative-type kind=term parent=sec.representation.negative-fractional forms="negative type,negative types,Neg"}
# negative type
The optional nominal linear type `Neg<'A>` representing an additive dual / directed consumer wire paired with `'A` via `Neg.eta`, `Neg.eps`, and `Neg.adjoint`.
:::

:::add{key=term.fractional-type kind=term parent=sec.representation.negative-fractional after=term.negative-type forms="fractional type,fractional types,Frac"}
# fractional type
The optional nominal value-indexed linear type `Frac<'A>` representing a multiplicative debt paired with a value `v : 'A` via `Frac.alloc` and annihilated by `Frac.discharge` when matched against an equal value.
:::

:::add{key=diag.CCS8475 kind=diagnostic parent=sec.representation.negative-fractional code=CLEF7016}
# CCS8475
A `Neg<'A>` or `Frac<'A>` value is dropped (multiplicity 0) or duplicated (multiplicity > 1) on a reachable path (`LinearInverseMultiplicityError`).
:::

:::add{key=diag.CCS8476 kind=diagnostic parent=sec.representation.negative-fractional after=diag.CCS8475 code=CLEF7017}
# CCS8476
An uncancelled `Neg<'A>` or `Frac<'A>` value escapes `main`, an FFI boundary, or a non-reversible entry point (`UncancelledNegativeResidual`).
:::

:::add{key=diag.CCS8477 kind=diagnostic parent=sec.representation.negative-fractional after=diag.CCS8476 code=CLEF7018}
# CCS8477
A `Frac.discharge` value-equality obligation is proved unsatisfiable by a solver counterexample (`FractionalValueDischargeUnsat`).
:::

:::add{key=diag.CCS8478 kind=diagnostic parent=sec.representation.negative-fractional after=diag.CCS8477 code=CLEF7019}
# CCS8478
`Neg.adjoint` is applied over lossy floating-point or posit rounding without an explicit exactness witness (`NumericalReversalUnwitnessed`).
:::

:::add{key=rule.negative-fractional.optional-nominal kind=rule parent=sec.representation.negative-fractional keyword=SHALL binds=term.party.implementation
       subject=term.negative-type}
The implementation SHALL keep [negative types][term.negative-type] (`Neg<'A>`) and [fractional types][term.fractional-type] (`Frac<'A>`) zero-cost optional (leaving compilation units that do not reference them unaffected), nominal with no implicit subtyping with `'A`, and statically cancelled on direct `eta`–`eps` pairs into standard portable dialects.
:::

:::add{key=rule.negative-fractional.strict-linearity kind=rule parent=sec.representation.negative-fractional keyword="SHALL NOT" binds=term.party.program
       subject=term.negative-type raises=diag.CCS8475}
A program SHALL NOT drop (multiplicity 0) or duplicate (multiplicity > 1) any value of a [negative type][term.negative-type] or [fractional type][term.fractional-type] along any reachable control-flow path.
:::

:::add{key=rule.negative-fractional.no-residual-escape kind=rule parent=sec.representation.negative-fractional keyword="SHALL NOT" binds=term.party.program
       subject=term.negative-type raises=diag.CCS8476}
A program SHALL NOT allow an uncancelled value of a [negative type][term.negative-type] or [fractional type][term.fractional-type] to escape `main`, an [FFI boundary][term.ffi-boundary], or any non-reversible entry point.
:::

:::add{key=rule.fractional.tiered-discharge kind=rule parent=sec.representation.negative-fractional keyword="SHALL NOT" binds=term.party.program
       subject=term.fractional-type raises=diag.CCS8477}
A program SHALL NOT write a `Frac.discharge` over a [fractional type][term.fractional-type] whose value-equality obligation is refuted by a solver counterexample (`sat`); statically proved equalities elide to `Ok ()` and undecided cases retain one runtime comparison returning `Result<unit, int>`.
:::

:::add{key=rule.negative.adjoint-exactness kind=rule parent=sec.representation.negative-fractional keyword="SHALL NOT" binds=term.party.program
       subject=term.negative-type raises=diag.CCS8478}
A program SHALL NOT invoke `Neg.adjoint` on a [negative type][term.negative-type] over lossy floating-point or posit rounding without an explicit exactness or integer-state witness.
:::
