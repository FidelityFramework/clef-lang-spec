---
title: "Negative and Fractional Types"
weight: 463
category: Representation
status: normative
---

The optional compact-closed extension of the [Native Type Universe](native-type-universe.md) adds additive and multiplicative duals to the semiring of sums and products on the Program Hypergraph (PHG). A negative type `Neg<'A>` represents an additive adjoint. A fractional type `Frac<'A>` represents a multiplicative inverse indexed by a value. [Fractional permissions](fractional-permissions.md) govern ownership shares of storage.

**NOTE** [Negative and fractional types](/docs/design/types/negative-fractional-types/#the-two-reference-constructions) describes the underlying calculi.

## 1. Optionality and Surface Syntax

1. The extension shall have no effect on a compilation unit that references neither `Neg<'A>` nor `Frac<'A>`. For such a unit, it shall introduce no allocations, linearity passes or solver calls ([Grade Discipline §7.1](grade-discipline.md#7-normative-requirements)).
2. Both types use nominal generic constructors. They introduce no keywords and leave `/` available for [units of measure](units-of-measure.md).
   - `Neg<'A>` denotes the directed consumer in the additive duality `0 ⇄ 'A + Neg<'A>`.
   - `Frac<'A>` denotes the Chen–Sabry value-indexed inverse in the multiplicative duality `1 ⇄ 'A × Frac<'A>`.

   The implementation shall not apply implicit subtyping or subsumption between `'A` and either constructor in either direction.

## 2. Core Combinator Modules

| Module | Operation | Signature | Meaning |
|---|---|---|---|
| `Neg` | `Neg.eta` | `unit -> 'A * Neg<'A>` (directed split) | Introduces a paired producer/consumer wire inside a reversible/adjoint region |
| `Neg` | `Neg.eps` | `'A -> Neg<'A> -> unit` | Additive annihilation (`+A + (-A) -> 0`) |
| `Neg` | `Neg.adjoint` | `('A -> 'B) -> (Neg<'B> -> Neg<'A>)` | Lifts a structurally invertible function to its directed adjoint |
| `Frac` | `Frac.alloc` | `'A -> 'A * Frac<'A>` | The multiplicative unit (`η×`) pairs `v : 'A` with a debt indexed by `v` |
| `Frac` | `Frac.discharge` | `'A -> Frac<'A> -> Result<unit, int>` | The multiplicative counit (`ε×`) annihilates the debt when the supplied value `w` equals `v` |

## 3. Linearity, Cancellation, and Tiered Discharge

1. Each binding of type `Neg<'A>` or `Frac<'A>` shall be consumed exactly once on every reachable control-flow path. The front end shall reject both dropping a value (weakening) and duplicating it (contraction) with `CCS8475`.
2. A program shall not allow an uncancelled `Neg<'A>` or `Frac<'A>` value to escape `main`, an FFI boundary or a non-reversible entry point (`CCS8476`).
3. During PHG saturation Baker shall cancel direct `η`–`ε` wire pairs under the snake equations. The pairs `Neg.eta` followed by `Neg.eps` and `Frac.alloc v` followed by `Frac.discharge w` with statically proved `v = w` emit no runtime instructions.
4. For a debt indexed by `v` and a supplied value `w`, the verification query tests `v <> w` under the applicable premises. It uses `QF_LIA` for integers, `QF_LRA` for exact reals and `QF_BV` for bitvectors. The implementation shall handle the query result as follows.
   - **Tier 0 (`unsat`)** establishes `v = w`. The result is `Ok ()` with no runtime check.
   - **Tier 1 (`unknown`)** retains exactly one runtime equality comparison returning `Result<unit, int>`.
   - **Tier 2 (`sat`)** supplies a counterexample to the required equality. The front end rejects the discharge with `CCS8477`.
5. `Neg.adjoint` establishes structural reversal. For lossy floating-point or posit [rounding](rounding.md), the implementation shall reject its use without an explicit exactness or integer-state witness (`CCS8478`).
6. Above the witness boundary, the implementation shall represent `Neg<'A>` and `Frac<'A>` solely by saturated PHG structure and standard portable MLIR (`func`, `scf`, `arith` and `memref`). It shall not introduce a separate continuation or reversible dialect ([Delimited Continuation Representation](dcont-representation.md), [Backend Lowering Architecture §2.1](backend-lowering-architecture.md)).

## 4. Diagnostics

| Code | Name | Condition |
|---|---|---|
| `CCS8475` | `LinearInverseMultiplicityError` | `Neg<'A>` or `Frac<'A>` value dropped (count 0) or duplicated (count > 1) |
| `CCS8476` | `UncancelledNegativeResidual` | Uncancelled `Neg<'A>` or `Frac<'A>` escapes a closed / non-reversible boundary |
| `CCS8477` | `FractionalValueDischargeUnsat` | The disequality query for `Frac.discharge` yields a counterexample (`sat`) to the required equality |
| `CCS8478` | `NumericalReversalUnwitnessed` | `Neg.adjoint` applied to unwitnessed lossy floating-point/posit rounding |

## 5. Mechanized Verification

On every reachable path the consumption count for each negative or fractional binding is one. At a closed boundary the count of uncancelled values is zero. The snake equations cancel a directed split followed by its annihilation. For a debt indexed by `v`, static cancellation with `w` depends on the proof of `v = w`. An undecided equality retains the single comparison of §3, item 4. Structural cancellation alone establishes no numerical exactness under lossy rounding.
