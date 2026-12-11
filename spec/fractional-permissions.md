---
title: "Fractional Permissions and Execution Lanes"
weight: 466
category: Representation
status: normative
---

> **Depends On**: [Access Kinds](access-kinds.md), [Memory Regions](memory-regions.md), [Delimited Continuation Representation](dcont-representation.md), [Grade Discipline §4.1](grade-discipline.md#41-two-solver-calls)

Fractional permissions govern compile-time ownership splitting and recombination for `use` / `use!` resources and `Owner`-backed buffers across concurrent `and!` branches, while three-lane execution classification routes saturated [Program Hypergraph](program-hypergraph.md) regions across Clef's **DCont** (sequential/imperative), **Tensor** (dense data-parallel), and **Inet** (irregular parallel reduction) lowering lanes.

## 1. Concurrency-First Design Principle

Clef's organizing principle is **concurrency**. Computation expressions split across three lowering lanes determined by dependency structure and fractional-ownership proofs on the Program Hypergraph:

| Lane | Role | Anchors / Eligibility |
|---|---|---|
| **`DCont` (Sequential)** | Delimited continuations, actors, Layer-1 FFI marshaling | `while`, `while!`, `for`, `mutable` writes, sequential `let!` chains, actor `receive`, FFI/MMIO calls |
| **`Tensor` (Dense Parallel)** | Regular array/index data parallelism | Pure indexed work with statically bounded ranges, disjoint write targets, and fractional read-only inputs |
| **`Inet` (Irregular Parallel)** | Higher-order graph reduction | Pure `and!` parallel fan-out whose shared captures obey fractional/linear conservation ($\sum \pi_i = 1$) with zero mutable aliasing |

Imperative `while`, `while!`, `for`, and `mutable` remain active as deliberate Layer-1 boundary enablers (for FFI marshaling and low-level runtime edges) and anchor their enclosing region to the `DCont` sequential lane. `break`, `continue`, and `tailcall` remain reserved ([Lexical Analysis](lexical-analysis.md)).

## 2. Fractional Permission Coeffect (`QF_LRA`)

Each owned resource binding introduced by `use`, `use!`, or an `Owner`-scoped allocation carries an exact rational share $\pi \in (0, 1]$ recorded on the Program Hypergraph outside Hindley-Milner generalization ([Width Inference §5](width-inference.md#5-width-and-representation-as-a-coeffect)):

1. **Exclusive ownership ($\pi = 1$):** Grants full `ReadWrite` (`11`) permission (subject to intrinsic [Access Kinds](access-kinds.md)) and exclusive disposal authority at the lexical scope boundary.
2. **Fractional share ($0 < \pi < 1$):** Projects effective access to `ReadOnly` (`01`) and revokes disposal authority. Any write or premature disposal while holding $0 < \pi < 1$ is rejected with **`CCS8470`**.
3. **Splitting at `and!`:** When $k \ge 2$ independent `and!` arms read an owned resource holding share $\pi$, the compiler splits $\pi \mapsto (\frac{\pi}{k}, \dots, \frac{\pi}{k})$ implicitly in interior code (no source annotation required). Splitting a `WriteOnly` (`10`) resource without disjoint `MemView` sub-slicing is rejected with **`CCS8472`**.
4. **Structured join restoration:** At the `and!` join hyperedge — after all $k$ sibling arms originating from the same split root have terminated — summing the returned shares $\sum_{i=1}^k \pi_i = \pi$ restores $\pi = 1$ and exclusive `ReadWrite` + disposal authority with zero live aliases and zero runtime locks.
5. **Orthogonality to `AccessLattice`:** Arbitrary narrowing-to-widening casts (`ReadOnly -> ReadWrite`) remain unconditionally forbidden (`CCS8022`, [Access Kinds](access-kinds.md)). Exclusive authority is restored strictly by balanced fractional recombination at a structured PHG join hyperedge.
6. **Deterministic scope-exit reclamation:** Every `use` / `use!` scope SHALL exit with $\pi = 1$ on its owned resource (`CCS8471` if a share escapes or fails to recombine), licensing deterministic single-free cleanup with zero reference counting and zero garbage collection.

**Actor payloads: borrow versus move.** Within one actor, a message payload MAY be borrowed at a fraction `0 < pi < 1` across the cuts of a turn, discharged in `QF_LRA` as above. Crossing an actor boundary is a move at `pi = 1`: a payload sent to another actor, or returned in `RpcOwnedFault<'Req>`, carries full ownership. A live standalone `pi = 1` region at an abort site or cut is released by the `VC-ABORT-DROP` drop map ([DCont Representation §6](dcont-representation.md), [Prospero Supervision §7](prospero-supervision.md)).

## 3. Separate Solver Discharge

Under [Grade Discipline §4.1](grade-discipline.md#41-two-solver-calls), fractional share conservation ($\sum_{i=1}^k \pi_i = 1$) discharges in **`QF_LRA`** as an independent solver query, separate from `QF_BV` `AccessLattice` containment queries and `QF_LIA` region-lifetime queries.

## 4. Diagnostics

| Code | Name | Condition |
|---|---|---|
| `CCS8470` | `FractionalShareWriteForbidden` | Mutation or disposal attempted while holding a fractional share $0 < \pi < 1$ |
| `CCS8471` | `FractionalShareLeakOrImbalance` | Split shares fail to recombine to $\pi = 1$ before `use`/`use!` exit or disposal |
| `CCS8472` | `WriteOnlySplitForbidden` | Attempted fractional split of a `WriteOnly` capability without disjoint sub-slicing |
| `CCS8473` | `SequentialLaneConstraintViolation` | Region constrained to a parallel lane (`Tensor`/`Inet`) contains a sequential-lane anchor or conflicting mutable alias |

## 5. Normative Requirements

1. **Optionality:** Compilation units without `use`/`use!`/`and!` fractional splits SHALL incur zero fractional-permission solver queries.
2. **Conservation:** Every `and!` split SHALL conserve total share ($\sum_{i=1}^k \pi_i = \pi$).
3. **Read-only split projection:** Any arm holding $0 < \pi < 1$ SHALL have effective write and disposal authority revoked (`CCS8470`).
4. **No `AccessLattice` weakening:** `canConvert ReadOnly ReadWrite` SHALL remain `false`; only balanced sibling join restores exclusive ownership.
5. **Deterministic cleanup:** A `use`/`use!` scope with restored $\pi = 1$ SHALL reclaim its resource deterministically at scope exit without leaking (`CCS8471`).
6. **Separate solver family:** Fractional conservation SHALL discharge in `QF_LRA` independently of `QF_BV` access queries.

## 6. Mechanized Verification

The laws of this chapter are mechanized with zero axioms in [FractionalPermissions.v](../theories/Semantics/FractionalPermissions.v) (`ClefSpec.Semantics.FractionalPermissions`) and audited in [SpecAudit.v](../theories/SpecAudit.v).
