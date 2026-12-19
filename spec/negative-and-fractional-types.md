---
title: "Negative and Fractional Types"
weight: 467
category: Representation
status: normative
---

> **Depends On**: [Native Type Universe](native-type-universe.md), [Fractional Permissions and Execution Lanes](fractional-permissions.md), [Delimited Continuation Representation](dcont-representation.md), [Rounding](rounding.md)

This chapter specifies Clef's optional compact-closed extension of the Native Type Universe with **negative types (`Neg<'A>`)** and **value-indexed fractional types (`Frac<'A>`)**, extending the semiring of sums and products with additive and multiplicative duals over the Program Hypergraph.

## 1. Optionality and Surface Syntax

1. **Zero-cost optionality:** Compilation units that do not reference `Neg<'A>` or `Frac<'A>` SHALL be completely unaffected by this chapter (zero allocations, zero linearity passes, zero solver calls), matching [Grade Discipline §7.1](grade-discipline.md#7-normative-requirements).
2. **Nominal generic syntax:** To preserve `/` unambiguously for [Units of Measure](units-of-measure.md) and introduce zero new keywords, negative and fractional types use nominal generic constructors:
   - `Neg<'A>` — additive adjoint / directed consumer (`0 ⇄ 'A + Neg<'A>`).
   - `Frac<'A>` — Chen–Sabry value-indexed multiplicative inverse (`1 ⇄ 'A × Frac<'A>`).
   Neither `Neg<'A>` nor `Frac<'A>` participates in implicit subtyping or subsumption to or from `'A`.

## 2. Core Combinator Modules

| Module | Operation | Signature | Meaning |
|---|---|---|---|
| `Neg` | `Neg.eta` | `unit -> 'A * Neg<'A>` (directed split) | Introduces a paired producer/consumer wire inside a reversible/adjoint region |
| `Neg` | `Neg.eps` | `'A -> Neg<'A> -> unit` | Additive annihilation (`+A + (-A) -> 0`) |
| `Neg` | `Neg.adjoint` | `('A -> 'B) -> (Neg<'B> -> Neg<'A>)` | Lifts a structurally invertible function to its directed adjoint |
| `Frac` | `Frac.alloc` | `'A -> 'A * Frac<'A>` | Multiplicative unit (`η×`): pairs value `v : 'A` with a debt indexed by `v` |
| `Frac` | `Frac.discharge` | `'A -> Frac<'A> -> Result<unit, int>` | Multiplicative counit (`ε×`): annihilates debt when `w = v` |

## 3. Linearity, Cancellation, and Tiered Discharge

1. **Strict linearity (`CCS8475`):** Every binding of type `Neg<'A>` or `Frac<'A>` SHALL be consumed **exact multiplicity 1** along every reachable control-flow path. Dropping (weakening) or duplicating (contraction) a `Neg<'A>` or `Frac<'A>` value is a front-end error (`CCS8475`).
2. **Zero residual at closed boundaries (`CCS8476`):** No uncancelled `Neg<'A>` or `Frac<'A>` value may escape `main`, an FFI boundary, or a non-reversible entry point (`CCS8476`).
3. **Baker snake-equation saturation:** Direct `η`–`ε` wire pairs (`Neg.eta` → `Neg.eps`, or `Frac.alloc v` → `Frac.discharge w` with statically proven `v = w`) cancel statically on the Program Hypergraph and erase to zero runtime instructions.
4. **Tiered `Frac.discharge` verification (Option A strict SAT trapping):**
   - **Tier 0 (`unsat`):** Solver proves `v <> w` is `unsat` (in `QF_LIA` for integers, `QF_LRA` for exact reals, `QF_BV` for bitvectors) → runtime check elided completely (`Ok ()`).
   - **Tier 1 (`unknown`):** Dynamic value matching retained as a single equality comparison returning `Result<unit, int>`.
   - **Tier 2 (`sat`):** Solver exhibits a counterexample proving `v = w` cannot hold → front-end trap **`CCS8477`**.
5. **Structural vs. numerical reversal ([Rounding](rounding.md)):** `Neg.adjoint` establishes structural reversal only; invoking `Neg.adjoint` over lossy floating-point or posit rounding without an explicit exactness/integer-state witness SHALL be rejected with **`CCS8478`**.
6. **Portable witness boundary:** Above the witness boundary, `Neg<'A>` and `Frac<'A>` exist solely as saturated PHG graph structure and standard portable MLIR (`func`/`scf`/`arith`/`memref`), never as a bespoke continuation or reversible dialect ([Backend Lowering Architecture §2.1](backend-lowering-architecture.md)).

## 4. Diagnostics

| Code | Name | Condition |
|---|---|---|
| `CCS8475` | `LinearInverseMultiplicityError` | `Neg<'A>` or `Frac<'A>` value dropped (count 0) or duplicated (count > 1) |
| `CCS8476` | `UncancelledNegativeResidual` | Uncancelled `Neg<'A>` or `Frac<'A>` escapes a closed / non-reversible boundary |
| `CCS8477` | `FractionalValueDischargeUnsat` | `Frac.discharge` value-equality obligation proved unsatisfiable (`sat` front-end trap) |
| `CCS8478` | `NumericalReversalUnwitnessed` | `Neg.adjoint` applied to unwitnessed lossy floating-point/posit rounding |

## 5. Mechanized Verification

The laws of this chapter are mechanized with zero axioms in [NegativeAndFractionalTypes.v](../theories/Semantics/NegativeAndFractionalTypes.v) (`ClefSpec.Semantics.NegativeAndFractionalTypes`) and audited in [SpecAudit.v](../theories/SpecAudit.v).
