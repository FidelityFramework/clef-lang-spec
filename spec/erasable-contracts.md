---
title: "Erasable Contracts and Proof Obligations"
weight: 468
category: Representation
status: normative
---

> **Depends On**: [Lexical Analysis](lexical-analysis.md), [Program Hypergraph](program-hypergraph.md), [Width Inference](width-inference.md), [Access Kinds](access-kinds.md), [Fractional Permissions and Execution Lanes](fractional-permissions.md), [Obligation Elision and Bootstrap](obligation-elision-and-bootstrap.md)

This chapter specifies Clef's six first-class contract keywords (`require`, `ensure`, `prove`, `check`, `invariant`, `decreases`), their whitespace/offside-delimited syntax, compile-time erasure semantics, named reusable predicates and lemmas, purity and guarded definedness rules, discharge cascade, and signature behavioral subtyping.

## 1. Contract Forms and Runtime Erasure

All six forms are active Clef keywords ([Lexical Analysis](lexical-analysis.md)) using Clef's standard whitespace/offside-delimited expression syntax (matching `return`, `yield`, `do`, `if`, and `while`, with optional parentheses for grouping and one clause per keyword). `assert` remains distinct as a debug-only check.

| Keyword | Placement | Meaning | Runtime Form |
|---|---|---|---|
| `require P` | Function / `val` preamble; top-level `require name (params) = P` | Caller obligation; body premise (or named erasable predicate) | **None (100% erased)** |
| `ensure P` / `ensure fun r -> P` | Function / `val` preamble | Body postcondition; caller premise | **None (100% erased)** |
| `prove P` | Statement / expression; module-level `prove (P)` or `prove [rec] name (params) = ...` | Compiler-checked intermediate fact, parenthesized module-level sanity assertion (retained onward), or named erasable lemma | **None (100% erased)** |
| `check P` / `check P else E` | Statement / expression | Always-active runtime guard; retains `P` as a fact afterward | **0 instructions if proved; 1 test otherwise** |
| `invariant P` | Loop body preamble (`while`, `while!`, `for`) | Holds on entry, across every iteration, and at normal exit | **None (100% erased)** |
| `decreases E` | Function / `prove rec` / loop preamble | Well-founded non-negative termination measure | **None (100% erased)** |

## 2. Syntax, Placement, and Scoping

1. **Function contract preamble:** On `let` bindings, `require`, `ensure`, and `decreases` SHALL appear only as leading clauses before the first executable expression. Placing `require`, `ensure`, or `decreases` after executable code or inside an `if`/`match` branch is rejected with **`CCS8484`** (use `prove` inside branches).
2. **Bodyless `val` and `signature ... end` contracts:** Bodyless `val` declarations (inside `signature ... end` or paired with `[<FidelityExtern(...)>]`) MAY carry indented trailing `require` and `ensure` clauses.
3. **`ensure` return value binding:** Postconditions bind the return value via standard Clef lambda syntax (`ensure fun r -> P`, supporting full pattern destructuring such as `ensure fun (lo, hi) -> lo <= hi`). Bare `ensure P` (`P : bool`) is permitted when the postcondition does not reference the return value.
4. **Pre-state references:** Inside `ensure` on functions mutating `byref`/`array`/`View` arguments, `Contract.old expr` denotes the entry value of `expr`. Using `Contract.old` outside `ensure` is rejected (`CCS8484`).
5. **Loop preamble:** `invariant` and `decreases` on `while`, `while!`, and `for` loops SHALL appear only as leading clauses immediately after `do` (`CCS8484` otherwise).
6. **Named reusable predicates and lemmas:**
   - Top-level / module-level `require name (p1: T1) ... = P` defines a named erasable predicate obeying standard Clef module visibility and open multi-file merging. It emits zero runtime function code. Calling a named `require` predicate in ordinary runtime code is rejected (`CCS8485`); it MAY be called inside `require`, `ensure`, `prove`, `invariant`, and `check` (where the compiler inline-unfolds it if a runtime guard is needed and erases it completely if proved).
   - Top-level / module-level `prove [rec] name (p1: T1) ... = ...` defines a named erasable lemma. Recursive `prove rec` lemmas (and any recursive function invoked inside a contract) SHALL carry a well-founded `decreases` measure (`CCS8486`, `CCS8487`). Calling a named `prove` lemma outside `prove` is rejected (`CCS8485`).
   - Top-level / module-level bare `prove (P)` (SHALL be parenthesized immediately after `prove` to disambiguate cleanly in LL(1) from named `prove [rec] name ... = ...`) verifies `P` statically at its declaration site (`CCS8482` if refuted, `CCS8483` if unsettled), emits zero runtime instructions, and retains `P` as a proved module fact from that point onward.
7. **`check P` and `check P else errExpr`:**
   - `check P` (without `else`) has type `unit`. If `P` is not statically proved, it emits a single runtime test that traps on `false`; subsequent expressions in the enclosing block assume `P`.
   - `check P else errExpr` SHALL be followed by a continuation expression `<rest>` (`CCS8484` if it is the final expression in a block). It desugars to `if P then <rest with fact P> else errExpr` (`errExpr` unifies with `<rest>`), and erases completely to `<rest>` when `P` is proved statically.
   - A statically refuted `check P` (provably `false` at compile time) is rejected in the front end with **`CCS8482`**.

## 3. Purity, Guarded Definedness, and Exact Arithmetic

1. **Strict purity (`CCS8480`):** Contract expressions SHALL contain no mutation (`<-`), no `mutable` bindings, no `while`/`for` loops, no FFI/MMIO/I/O calls, and no non-total function calls.
2. **Guarded left-to-right definedness (`CCS8481`):** Every partial operation inside a contract (`/`, `%`, array/view indexing) SHALL be guarded by preceding left-to-right conjuncts (`b <> 0 && a / b > 0`) or already-established facts in scope, ensuring soundness of total SMT arithmetic.
3. **Exact integer contract arithmetic:** Integer arithmetic inside contracts denotes exact mathematical integers ($\mathbb{Z}$ in `QF_LIA`), independent of settled target register/carrier widths, so cached verdicts remain valid across target width changes.
4. **Automatic write-invalidation frames:** Write invalidation across calls and assignments is derived automatically from [Access Kinds](access-kinds.md) and [Fractional Permissions](fractional-permissions.md); no separate `modifies` keyword is required.

## 4. Three-Stage Discharge Cascade and Strict Reject Policy

Every contract obligation passes through a cheapest-first cascade with three distinct verdicts (`Proved` / `unsat`, `Refuted` / `sat`, `Unsettled` / `unknown`):

1. **Stage 1 — Constant evaluation:** Closed/constant obligations settle immediately without invoking a solver.
2. **Stage 2 — Relational & interval fact environment:** Discharges against active `require` premises, `if`/`match` guards, prior `check` facts, loop `invariant`s, callee `ensure`s, and quantified collection facts (`List.forall` / `Array.forall` / `Seq.forall` / `View.forall` propagated across `filter`/`map`/`init`).
3. **Stage 3 — Premise-keyed SMT (`QF_LIA` / `QF_BV` / `QF_LRA`):** Discharges residual decidable obligations via cached SMT queries.

Under Clef's strict `Reject` policy:
- **`Refuted` (`sat`):** Always rejected in the front end with **`CCS8482`**.
- **`Unsettled` (`unknown`):** Rejected with **`CCS8483`** on `require`, `ensure`, `prove`, `invariant`, and `decreases`; on `check`, retains the explicit runtime test.

## 5. Loops, Recursion, Collections, and Signatures

1. **Loop invariants:** Each loop `invariant P` generates three obligations independent of iteration count: (a) initialization before loop entry, (b) preservation across one iteration under `P && cond`, and (c) exit fact `P && not cond` available after the loop.
2. **Well-founded `decreases E`:** Proves `E >= 0` on entry and `E_next < E` at every recursive call or loop back-edge (`CCS8487`).
3. **Quantified collection facts:** `List.forall`, `Array.forall`, `Seq.forall`, and `View.forall` (plus `*.exists`) are recognized structurally on the PHG as single quantified collection facts; `filter` establishes `*.forall p result` and `map` discharges element-wise function `require`s once for any collection length.
4. **Signature behavioral subtyping & FFI boundaries:** A module implementing `signature ... end` SHALL satisfy contravariant `require` (`sig.require => impl.require`) and covariant `ensure` (`impl.ensure => sig.ensure`, `CCS8460`). On `[<FidelityExtern>] val`, `require` binds Clef callers while `ensure` is recorded explicitly as a declared foreign boundary assumption.

## 6. Diagnostics

| Code | Name | Condition |
|---|---|---|
| `CCS8480` | `ContractImpureExpression` | Side effect, mutation, loop, FFI/MMIO, or non-total call inside a contract |
| `CCS8481` | `ContractUndefinedOperation` | Unguarded `/`, `%`, or indexing inside a contract expression |
| `CCS8482` | `ContractRefuted` | Statically refuted `require`, `ensure`, `prove`, `check`, or `invariant` |
| `CCS8483` | `ContractUnsettled` | Unsettled (`unknown`) `require`, `ensure`, `prove`, or `invariant` under strict `Reject` policy |
| `CCS8484` | `ContractPlacementInvalid` | Misplaced contract clause, `Contract.old` outside `ensure`, or `check ... else` without continuation |
| `CCS8485` | `ErasedContractUsedAtRuntime` | Named `require` predicate called in runtime code or named `prove` lemma called outside `prove` |
| `CCS8486` | `LemmaNotTotal` | Recursive `prove rec` lemma or contract-called recursive function missing `decreases` |
| `CCS8487` | `DecreasesNotWellFounded` | `decreases` measure not non-negative or not strictly falling |
| `CCS8488` | `KernelProofRejected` | In-process proof kernel rejected a T3/T4 proof certificate, axiom assumption, or lowering-preservation violation |

## 7. Inline T3 & T4 Proofs and In-Process Proof Kernel

1. **Grammar freeze (0 new keywords):** Active contract keywords SHALL remain frozen at the 6 RFC 0004 keywords (48 active keywords total). Exactly two surface grammar forms are added for T3/T4:
   - Comprehension-style universal expression: `for <pat> in <domain> -> <bool-expr>` (e.g., `for i in 0 .. xs.Length - 2 -> xs.[i] <= xs.[i + 1]` and `for x in xs -> x > 0`).
   - Composition of `prove`: bodyless `prove` law declarations inside `signature ... end` (mirroring bodyless `val`), and local erased `prove let <pat> = <expr>` bindings inside runtime functions.
2. **Zero-leakage `prove let`:** Local `prove let` bindings emit zero runtime instructions and SHALL be referenced only in erased contract/proof sites (`require`, `ensure`, `prove`, `invariant`, `decreases`); reading a `prove let` binding in runtime code is rejected with **`CCS8485`**.
3. **In-process zero-axiom proof kernel:** Clef verifies T3 and T4 certificates **in-process** via a small, self-contained, zero-axiom proof kernel inside `ClefCompilerService` (zero external proof-checker subprocesses required for Clef proofs). The kernel enforces strict `Proved` / `Refuted` / `Unsettled` tri-state semantics, never promotes `Unsettled` to `Proved`, and rejects unchecked axioms (`CCS8488`).
4. **Calculational pipelines and lexicographic `decreases`:** Calculational chains compose ordinary erased library combinators (`Proof.equals`, `Proof.atMost`) over `|>` pipelines. Recursive `prove rec` lemmas support structural subterm and lexicographic tuple `decreases (a, b)` measures (`CCS8487`).
5. **T4 relational proofs and lowering preservation:** Relational judgments name executions directly via ordinary `let` bindings inside `prove`, with erased `Trace.of` / `Distribution.of` combinators for observable traces and probabilistic coupling. T4-witnessed PHG regions stamp mandatory MLIR lowering constraints (`no-fastmath` for numerical refinement; branchless `arith.select` for constant-time `branches`/`memoryAddresses`).

## 8. Mechanized Verification

The laws of this chapter (RFC 0004 Phases 1–2 and T3/T4 in-process kernel, lexicographic termination, `for..in..->`, `prove let`, and T4 lowering preservation) are mechanized with zero axioms in [ErasableContracts.v](../theories/Semantics/ErasableContracts.v) (`ClefSpec.Semantics.ErasableContracts`) and audited as Pillar 18 in [SpecAudit.v](../theories/SpecAudit.v).
