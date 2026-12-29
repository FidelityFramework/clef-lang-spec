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
| `Frac` | `Frac.alloc` | `'A -> 'A * Frac<'A>` | The multiplicative unit (`η×`) pairs `v : 'A` with a debt indexed by `v`; requires `'A` to support `=`, lack `noCopy`, and hold no mutable storage (`CLEF7055`) |
| `Frac` | `Frac.discharge` | `'A -> Frac<'A> -> Result<unit, Frac<'A>>` | The multiplicative counit (`ε×`) annihilates the debt (`Ok ()`) when the supplied value `w` equals `v`, or returns the live debt (`Error debt`) on mismatch |

## 3. Linearity, Cancellation, and Tiered Discharge

1. Each binding of type `Neg<'A>` or `Frac<'A>` shall be consumed exactly once on every reachable control-flow path. The front end shall reject both dropping a value (weakening) and duplicating it (contraction) with `CCS8475`.
2. A program shall not allow an uncancelled `Neg<'A>` or `Frac<'A>` value to escape `main`, an FFI boundary or a non-reversible entry point (`CCS8476`).
3. During PHG saturation Baker shall cancel direct `η`–`ε` wire pairs under the snake equations. The pairs `Neg.eta` followed by `Neg.eps` and `Frac.alloc v` followed by `Frac.discharge w` with statically proved `v = w` emit no runtime instructions.
4. For a reachable `Frac.discharge w debt` where `debt` is indexed by `v`, the verification queries test equality and disequality between `v` and `w` under the applicable premises, using `QF_LIA` for integers, `QF_LRA` for exact reals and `QF_BV` for bitvectors. The implementation shall handle the outcome as follows.
   - **Tier 0 (`v = w` proved; `v <> w` is `unsat`)** establishes `v = w` for all reachable runs. No runtime comparison is emitted; the result is `Ok ()`, and the `Error` arm is unreachable.
   - **Tier 1 (neither `v = w` nor `v <> w` proved for all reachable runs)** retains exactly one runtime equality comparison returning `Result<unit, Frac<'A>>`: `Ok ()` when `w = v`, or `Error debt` returning the live `Frac<'A>` debt on mismatch so the caller can retry or propagate it while remaining subject to `CCS8475` linearity. A mere counterexample to `v = w` where `v = w` remains satisfiable on other reachable runs stays in Tier 1 and shall not trigger `CCS8477`.
   - **Tier 2 (`v <> w` proved for all reachable runs; `v = w` is `unsat`, i.e., `Never` equal)** establishes that `v` and `w` are never equal on any reachable run. The front end shall reject the reachable discharge with `CCS8477`.
5. `Neg.adjoint` establishes structural reversal. For lossy floating-point or posit [rounding](rounding.md), the implementation shall reject its use without an explicit exactness or integer-state witness (`CCS8478`).
6. Above the witness boundary, the implementation shall represent `Neg<'A>` and `Frac<'A>` solely by saturated PHG structure and standard portable MLIR (`func`, `scf`, `arith` and `memref`). It shall not introduce a separate continuation or reversible dialect ([Delimited Continuation Representation](dcont-representation.md), [Backend Lowering Architecture §2.1](backend-lowering-architecture.md)).
7. Because a `Frac<'A>` debt retains a copy of the allocated value `v : 'A` for later comparison by `Frac.discharge`, a program shall not apply `Frac.alloc` to a type `'A` that does not support `=` (including `noEquality` types), carries the `noCopy` trait, or holds mutable storage (`CLEF7055`).

## 4. Diagnostics

| Code | Name | Condition |
|---|---|---|
| `CCS8475` | `LinearInverseMultiplicityError` | `Neg<'A>` or `Frac<'A>` value dropped (count 0) or duplicated (count > 1) |
| `CCS8476` | `UncancelledNegativeResidual` | Uncancelled `Neg<'A>` or `Frac<'A>` escapes a closed / non-reversible boundary |
| `CCS8477` | `FractionalValueDischargeUnsat` | A reachable `Frac.discharge` is proved never to satisfy `v = w` across all reachable runs (`Never`; `v = w` is `unsat`) |
| `CCS8478` | `NumericalReversalUnwitnessed` | `Neg.adjoint` applied to unwitnessed lossy floating-point/posit rounding |
| `CLEF7055` | `diag.fractional.not-comparable` | `Frac.alloc` applied to a type that lacks `=`, carries the `noCopy` trait, or holds mutable storage |

## 5. Mechanized Verification

On every reachable path the consumption count for each negative or fractional binding is one; when a Tier 1 `Frac.discharge` fails to match, `Error debt` returns the live debt so this linearity invariant is preserved. At a closed boundary the count of uncancelled values is zero. The snake equations cancel a directed split followed by its annihilation. For a debt indexed by `v`, static cancellation with `w` depends on the proof of `v = w`, while static rejection (`CCS8477`) requires proving `v <> w` for all reachable runs. Any remaining case retains the single comparison of §3, item 4. Structural cancellation alone establishes no numerical exactness under lossy rounding.
