---
title: "Fractional Permissions and Execution Lanes"
weight: 462
category: Representation
status: normative
---

Fractional permissions govern ownership of `use` and `use!` resources and `Owner`-backed buffers shared by concurrent `and!` arms. The [Program Hypergraph](program-hypergraph.md) records the shares and their recombination at compile time. The [access kind](access-kinds.md) and [lifetime of the backing region](memory-regions.md) constrain the use of each share.

**NOTE** [Access and ownership](/docs/internals/verification/memory-coeffect-algebra/#a-sister-sheaf-access-as-coeffect)
illustrates the interaction of sharing, permissions and lifetime.

## 1. Execution lane selection

The dependencies and fractional ownership proofs of each saturated computation-expression region determine its execution lane.

| Lane | Role | Anchors or eligibility conditions |
|---|---|---|
| **`DCont` (sequential)** | [Delimited continuations](dcont-representation.md), actors, Layer 1 FFI marshaling | `while`, `while!`, `for`, writes to `mutable` storage, sequential `let!` chains, actor `receive`, FFI and MMIO calls |
| **`Tensor` (dense parallel)** | Regular data parallelism over indexed arrays | Pure indexed work with statically bounded ranges, disjoint write targets and fractional read-only inputs |
| **`Inet` (irregular parallel)** | Higher-order graph reduction | Pure parallel `and!` arms whose shared captures conserve the enclosing share ($\sum \pi_i = \pi$, with $\pi = 1$ at top level) and have no mutable aliases |

The imperative forms `while`, `while!` and `for` and writes to `mutable` storage anchor the enclosing region to `DCont`, including at Layer 1 FFI and runtime boundaries. A region constrained to `Tensor` or `Inet` shall not contain any of the sequential anchors listed in the `DCont` row or a conflicting mutable alias (`CCS8473`). The words `break`, `continue` and `tailcall` are reserved ([Lexical Analysis](lexical-analysis.md)).

## 2. Fractional Permission Coeffect (`QF_LRA`)

The implementation shall record an exact rational share $\pi \in (0, 1]$ on the Program Hypergraph for each resource binding introduced by `use`, `use!` or an `Owner`-scoped allocation. The share is a coeffect outside Hindley-Milner generalization ([Width Inference §5](width-inference.md#5-width-and-representation-as-a-coeffect)).

1. **Exclusive ownership ($\pi = 1$)** grants `ReadWrite` (`11`) access subject to the resource's intrinsic access kind and grants exclusive disposal authority at the lexical scope boundary.
2. **A fractional share ($0 < \pi < 1$)** restricts effective access to `ReadOnly` (`01`) and confers no disposal authority. The implementation shall reject a write or premature disposal through this share (`CCS8470`).
3. **Splitting at `and!`** occurs when $k \ge 2$ independent arms read a resource with share $\pi$. The implementation shall divide the share equally, $\pi \mapsto (\frac{\pi}{k}, \dots, \frac{\pi}{k})$, without a source annotation. It shall reject a split of a `WriteOnly` (`10`) resource without disjoint `MemView` sub-slices (`CCS8472`). A write to a disjoint sub-slice requires an exclusive share ($\pi = 1$) of that sub-slice and an access kind that permits writing.
4. **A structured join** recombines the returned shares after all $k$ sibling arms of the same split have terminated. The join hyperedge restores the enclosing parent share $\sum_{i=1}^k \pi_i = \pi$, not unconditionally `ReadWrite`. When the join occurs inside a partial-share `and!` arm ($0 < \pi < 1$), the restored share remains $\pi < 1$, effective access remains `ReadOnly` (`01`), and any write or disposal attempt is rejected (`CCS8470`). Exclusive `ReadWrite` access (subject to the resource's intrinsic access kind) and disposal authority are restored only when the recombined parent share is $\pi = 1$, with no live aliases and no runtime locks.
5. **The `AccessLattice` conversion rules** apply independently of the share. A program shall not widen `ReadOnly` to `ReadWrite` by a cast (`CLEF4031`, `CCS8022`). Only balanced recombination to $\pi = 1$ at a structured join restores exclusive ownership.
6. **Scope exit** requires $\pi = 1$ for each resource owned by a `use` or `use!` scope. The implementation shall reject a share that escapes or fails to recombine (`CCS8471`). The resource is reclaimed once, without reference counting or garbage collection.

**Actor payloads**. Within one actor a message payload may be shared with fractional share $0 < \pi < 1$ across the cuts of a turn. The corresponding obligation shall be discharged in `QF_LRA`. A payload sent to another actor or returned in `RpcOwnedFault<'Req>` shall move with full ownership ($\pi = 1$). The `VC-ABORT-DROP` drop map releases each live standalone region with $\pi = 1$ at an abort site or cut ([DCont Representation §6](dcont-representation.md), [Prospero Supervision §7](prospero-supervision.md)).

## 3. Separate Solver Discharge

For a split of a parent share $\pi \in (0, 1]$, the conservation obligation is $\sum_{i=1}^k \pi_i = \pi$ (so $\sum_{i=1}^k \pi_i = 1$ at a top-level split of the full share). The implementation shall discharge fractional conservation in a separate `QF_LRA` query, independently of `QF_BV` queries for `AccessLattice` containment and `QF_LIA` queries for region lifetimes ([Grade Discipline §4.1](grade-discipline.md#41-two-solver-calls)).

## 4. Diagnostics

| Code | Name | Condition |
|---|---|---|
| `CCS8470` | `FractionalShareWriteForbidden` | Mutation or disposal attempted while holding a fractional share $0 < \pi < 1$ |
| `CCS8471` | `FractionalShareLeakOrImbalance` | Split shares fail to recombine to $\pi = 1$ before `use`/`use!` exit or disposal |
| `CCS8472` | `WriteOnlySplitForbidden` | Attempted fractional split of a `WriteOnly` capability without disjoint sub-slicing |
| `CCS8473` | `SequentialLaneConstraintViolation` | Region constrained to a parallel lane (`Tensor`/`Inet`) contains a sequential-lane anchor or conflicting mutable alias |

## 5. Normative Requirements

1. The implementation shall issue no fractional-permission solver queries for a compilation unit with no `use` or `use!` resources, `Owner`-scoped allocations, fractional `and!` splits or fractional actor payloads (§2).
2. Each `and!` split shall conserve the parent share ($\sum_{i=1}^k \pi_i = \pi$), and its structured join shall restore that enclosing parent share $\pi$ rather than unconditionally restoring `ReadWrite`. A nested join inside an arm holding $0 < \pi < 1$ shall remain `ReadOnly` with no write or disposal authority (`CCS8470`); exclusive `ReadWrite` access and disposal authority shall be restored only when $\pi = 1$.
3. An arm holding $0 < \pi < 1$ shall have neither write nor disposal authority (`CCS8470`).
4. The predicate `canConvert source target` denotes permission for an [explicit access conversion](access-kinds.md#explicit-permission-conversions-for-binding-and-forwarding). The value of `canConvert ReadOnly ReadWrite` shall remain `false`. Only a balanced sibling join that recombines to $\pi = 1$ restores exclusive ownership.
5. A `use` or `use!` scope shall regain $\pi = 1$ and reclaim its owned resource deterministically at exit. A failure to recover the full share is an error (`CCS8471`).
6. The implementation shall discharge fractional conservation in `QF_LRA` independently of `QF_BV` access queries.

## 6. Mechanized Verification

**NOTE**  For $0 < \pi \le 1$ and $k \ge 2$, each share $\pi_i = \pi/k$ satisfies $0 < \pi_i < 1$. Hence no arm has write or disposal authority. The sum of all returned shares is $k(\pi/k) = \pi$. A proper subset of these shares sums to less than $\pi$. When a nested split occurs inside a partial-share arm ($0 < \pi < 1$), summing its $k$ child shares recovers $\pi < 1$, which remains `ReadOnly` until the enclosing split also recombines to $1$. Recombination therefore restores exclusive ownership only when the original share was $1$ and every share has returned. This result leaves `canConvert ReadOnly ReadWrite = false` unchanged.
