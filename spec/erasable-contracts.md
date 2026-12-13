---
title: "Erasable Contracts and Proof Obligations"
weight: 468
category: Representation
status: normative
---

> **Depends On**: [Lexical Analysis](lexical-analysis.md), [Program Hypergraph](program-hypergraph.md), [Width Inference](width-inference.md), [Access Kinds](access-kinds.md), [Fractional Permissions and Execution Lanes](fractional-permissions.md), [Obligation Elision and Bootstrap](obligation-elision-and-bootstrap.md)

This chapter specifies Clef's six first-class contract keywords (`require`, `ensure`, `prove`, `check`, `invariant`, `decreases`), their whitespace/offside-delimited syntax, compile-time erasure semantics, named reusable predicates and lemmas, purity and guarded definedness rules, discharge cascade, and signature behavioral subtyping.

## 1. Contract Forms and Runtime Erasure

All six forms are active Clef keywords ([Lexical Analysis](lexical-analysis.md)) using Clef's standard whitespace/offside-delimited expression syntax (matching `return`, `yield`, `do`, `if`, and `while`, with optional parentheses for grouping and one clause per keyword). Clef has no `assert` expression: static assertions use `prove`, and explicit runtime guards use `check P then A else B`.

| Keyword | Placement | Meaning | Runtime Form |
|---|---|---|---|
| `require P` | Function / `val` preamble; top-level `require name (params) = P` | Caller obligation; body premise (or named erasable predicate) | **None (100% erased)** |
| `ensure P` / `ensure fun r -> P` | Function / `val` preamble | Body postcondition; caller premise | **None (100% erased)** |
| `prove P` | Statement / expression; module-level `prove (P)` or `prove [rec] name (params) = ...` | Compiler-checked intermediate fact, parenthesized module-level sanity assertion (retained onward), or named erasable lemma | **None (100% erased)** |
| `check P then A else B` | Expression | Always-active expression-oriented runtime guard; assumes `P` in `A` and `not P` in `B` | **0 instructions if proved (`A`); 1 branch otherwise** |
| `invariant P` | Loop body preamble (`while`, `while!`, `for`) or nominal record/DU declaration (`invariant fun pat -> P` or record shorthand `invariant (P)`) | Holds on loop entry/step/exit, or on every constructed/updated value of a nominal record or union | **None (100% erased)** |
| `decreases E` | Function / `prove rec` / loop preamble | Well-founded non-negative termination measure | **None (100% erased)** |

## 2. Syntax, Placement, and Scoping

1. **Function contract preamble:** On `let` bindings, `require`, `ensure`, and `decreases` SHALL appear only as leading clauses before the first executable expression. Placing `require`, `ensure`, or `decreases` after executable code or inside an `if`/`match` branch is rejected with **`CCS8484`** (use `prove` inside branches).
2. **Bodyless `val` and `signature ... end` contracts:** Bodyless `val` declarations (inside `signature ... end` or paired with `[<FidelityExtern(...)>]`) MAY carry indented trailing `require` and `ensure` clauses.
3. **`ensure` return value binding:** Postconditions bind the return value via standard Clef lambda syntax (`ensure fun r -> P`, supporting full pattern destructuring such as `ensure fun (lo, hi) -> lo <= hi`). Bare `ensure P` (`P : bool`) is permitted when the postcondition does not reference the return value.
4. **Pre-state references:** Inside `ensure` on functions mutating `byref`/`array`/`View` arguments, `Contract.old expr` denotes the entry value of `expr`. Using `Contract.old` outside `ensure` is rejected (`CCS8484`).
5. **Loop preamble:** `invariant` and `decreases` on `while`, `while!`, and `for` loops SHALL appear only as leading clauses immediately after `do` (`CCS8484` otherwise).
6. **Named reusable predicates and lemmas:**
   - Top-level / module-level `require name (p1: T1) ... = P` defines a named erasable predicate obeying standard Clef module visibility and open multi-file merging. It emits zero runtime function code. Calling a named `require` predicate in ordinary runtime code is rejected (`CCS8485`); it MAY be called inside `require`, `ensure`, `prove`, `invariant`, and `check` (where the compiler inline-unfolds it if a runtime guard is needed and erases it completely if proved).
   - Top-level / module-level `prove [rec] name (p1: T1) ... = ...` defines a named erasable lemma whose erased return type is always `unit`. A `prove` lemma MAY terminate directly on a final `ensure P` or `prove P` clause without a trailing `()` literal (unlike runtime `let` functions, which still require a value-producing body expression). Recursive `prove rec` lemmas (and any recursive function invoked inside a contract) SHALL carry a well-founded `decreases` measure (`CCS8486`, `CCS8487`). Calling a named `prove` lemma outside `prove` is rejected (`CCS8485`).
   - Top-level / module-level bare `prove (P)` (SHALL be parenthesized immediately after `prove` to disambiguate cleanly in LL(1) from named `prove [rec] name ... = ...`) verifies `P` statically at its declaration site (`CCS8482` if refuted, `CCS8483` if unsettled), emits zero runtime instructions, and retains `P` as a proved module fact from that point onward.
7. **Expression-oriented `check P then A else B`:**
   - `check P then A else B` mirrors `if P then A else B` in precedence and expression position: `P : bool` is checked at `ST_IN_CONTRACT = 2`, while `A` and `B` unify to the result type `'R` and are always checked by TypeChecker, AccessKinds, Regions, and GradeZero regardless of elision.
   - If `P` is statically proved (under overflow-safe arithmetic), `check P then A else B` elides completely to `A` with 0 guard instructions. If `P` is statically refuted (under overflow-safe arithmetic), it is rejected with **`CCS8482`**. If `P` is unsettled, it emits a single runtime branch with `P` assumed in `A`, `not P` assumed in `B`, and post-branch havoc across both branches. Missing `then`/`else` or placing `check` inside a contract is rejected with **`CCS8484`**.
8. **Erased contract helpers (`require let` and `prove let`):**
   - `require let` (non-recursive value, tuple, or helper function at module, preamble, loop, or local scope) is usable in `ST_IN_CONTRACT >= 1` (including `check` via non-destructive CBV ANF inline-unfolding with anti-divergence and anti-shadowing enforcement, `CCS8484`) and rejected in runtime code (`CCS8485`); `require let rec` is rejected (`CCS8484`).
   - `prove let` (including total `prove let rec` with `decreases` and explicit return annotation) is usable strictly in `ST_IN_CONTRACT = 1` (rejected in both runtime code and `check` predicates, `CCS8485`) and erases with zero runtime symbols.
9. **Type-attached `invariant` on nominal types (`CT_TYPE_INVARIANT`):**
   - Nominal `record` (with immutable or `mutable` fields) and discriminated union declarations (both reference and `struct`-trait value types, `type T : struct = ...`) MAY carry indented trailing `invariant fun <irrefPat> -> <bool-expr>` (or bare-field record shorthand `invariant (<bool-expr>)`) clauses (`CCS8484` on refutable patterns; `CCS8489` on enums, type abbreviations, `JsValue`/`JsRef`, heap-state-dependent predicates, or polarized untrusted foreign/JS boundaries; `CCS8486` on forward or self-mentioning helpers; `CCS8485` on first-class unapplied payload DU constructors). Immutable `View<'T>` / `ReadOnlyView<'T>` / `array<'T>` fields are permitted on `struct` records (`type R : struct = { ... }`, including `struct(layout = ...)` and `structOfArrays` traits) strictly when the `invariant` references **only immutable header metadata** (`.Length` and `View.disjoint`), never reading elements (`v.[i]`); writable views on reference records or element-dependent predicates remain `CCS8489`.
   - Every introduction site (record literal, copy-and-update, DU constructor, and transitive zero-initialization via `Array.zeroCreate` / `NativeDefault.zeroed`) discharges `inv_T` (`CCS8482`/`CCS8483`, or `CCS8530` when `ZeroInhabited('T) = false`). On a record carrying `mutable` fields, one or more consecutive field assignments to that same record (`x.Lo <- 20; x.Hi <- 30`) re-discharge `inv_T` **once immediately after the last assignment in the consecutive sequence**, before any intervening expression observes or passes that record (`inv_T` is not assumed as a premise while the update sequence is open). Every elimination/observation site outside an open update sequence automatically assumes `inv_T`. Signature conformance enforces covariant `impl.inv_T => sig.inv_T` for abstract types and biconditional `impl.inv_T <=> sig.inv_T` for revealed types (`CCS8460`).

## 3. Purity, Guarded Definedness, and Exact Arithmetic

1. **Strict purity (`CCS8480`):** Contract expressions SHALL contain no mutation (`<-`), no `mutable` bindings, no `while`/`for` loops, no FFI/MMIO/I/O calls, and no non-total function calls.
2. **Guarded left-to-right definedness (`CCS8481`):** Every partial operation inside a contract (`/`, `%`, shift, `Bits.ctz`, `Bits.popcount`, or array/view indexing) SHALL be guarded by preceding left-to-right conjuncts (`b <> 0 && a / b > 0`) or already-established facts in scope, ensuring soundness of total SMT arithmetic.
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

**Logical-fuel elision.** The turn-budget fuel checks of [Scheduler Contract §4](scheduler-contract.md) placed at loop back-edges and recursive SCC entries are elided to zero instructions where `decreases E` and the loop `invariant` let the ProofKernel prove the iteration or recursion bound within the turn budget. A check that cannot be elided remains as passively witnessed `scf`/`arith`; opaque foreign code with no provable fuel and no declared watchdog backstop is `CCS8372` ([Prospero Supervision §9](prospero-supervision.md)).

## 6. Diagnostics

| Code | Name | Condition |
|---|---|---|
| `CCS8480` | `ContractImpureExpression` | Side effect, mutation, loop, FFI/MMIO, or non-total call inside a contract |
| `CCS8481` | `ContractUndefinedOperation` | Unguarded `/`, `%`, shift, `Bits.ctz`, `Bits.popcount`, or indexing inside a contract expression |
| `CCS8482` | `ContractRefuted` | Statically refuted `require`, `ensure`, `prove`, `check`, or `invariant` |
| `CCS8483` | `ContractUnsettled` | Unsettled (`unknown`) required proof on a contract (`require`, `ensure`, `prove`, `invariant`) or unguarded partial operation |
| `CCS8484` | `ContractPlacementInvalid` | Misplaced contract clause, `Contract.old` outside `ensure`, or `check ... else` without continuation |
| `CCS8485` | `ErasedContractUsedAtRuntime` | Named `require` predicate called in runtime code or named `prove` lemma called outside `prove` |
| `CCS8486` | `LemmaNotTotal` | Recursive `prove rec` lemma or contract-called recursive function missing `decreases` |
| `CCS8487` | `DecreasesNotWellFounded` | `decreases` measure not non-negative or not strictly falling |
| `CCS8488` | `KernelProofRejected` | In-process proof kernel rejected a T3/T4 proof certificate, axiom assumption, budget overflow, or lowering-preservation violation |
| `CCS8489` | `TypeInvariantInvalidTarget` | Type-attached `invariant` on a disallowed target (enum, abbreviation, view/`JsValue`/`JsRef` type, heap-dependent predicate, or untrusted foreign boundary) |

## 7. Inline T3 & T4 Proofs, Erased Standard Combinators, and In-Process Proof Kernel

### 7.1 Grammar Freeze and Surface Forms

1. **Grammar freeze (0 new keywords):** Active contract keywords SHALL remain frozen at the 6 RFC 0004 keywords (47 active keywords total). Exactly two surface grammar forms are added for T3/T4:
   - Comprehension-style universal expression: `for <pat> in <domain> -> <bool-expr>` (e.g., `for i in 0 .. xs.Length - 2 -> xs.[i] <= xs.[i + 1]` and `for x in xs -> x > 0`).
   - Composition of `prove`: bodyless `prove` law declarations inside `signature ... end` (mirroring bodyless `val`), parenthesized module-level `prove (P)`, and local erased `prove let <pat> = <expr>` bindings inside runtime functions.
2. **Zero-leakage `prove let`:** Local `prove let` bindings emit zero runtime instructions and SHALL be referenced only in erased contract/proof sites (`require`, `ensure`, `prove`, `invariant`, `decreases`); reading a `prove let` binding in runtime code is rejected with **`CCS8485`**.

### 7.2 Standard Erased Proof, Trace, and Distribution Combinators

All T3 calculational and T4 relational/probabilistic proof surfaces are provided as ordinary **erased standard library modules** (`Proof`, `Trace`, `Distribution`) rather than new keywords. Every combinator below emits **zero runtime instructions** and SHALL appear only inside erased `prove` declarations; invoking any of them in runtime code is rejected with **`CCS8485`**.

#### 7.2.1 `Proof` Module (Calculational & Refinement Chains)

| Combinator | Signature | Semantics & Verification |
|---|---|---|
| `Proof.equals` | `'T -> 'T -> 'T` | Pipe-friendly calculational equality step (`lhs \|> Proof.equals rhs`). Verifies `lhs = rhs` statically via the T2/T3 kernel (linear normal form, pure function unfolding, e-graph congruence, ADT beta-reduction, and active induction hypotheses) and returns `rhs` for chaining. Refuted step → `CCS8482`; unsettled step → `CCS8488`. |
| `Proof.atMost` | `int -> int -> int` | Pipe-friendly upper-bound refinement step (`lhs \|> Proof.atMost bound`). Verifies `lhs <= bound` via linear comparison, difference/Octagon bounds, general integer triangle inequality (`abs(A) <= abs(B) + abs(C)` across all sign combinations), and additive monotonicity (`x1 <= y1 && x2 <= y2 => x1 + x2 <= y1 + y2`), returning `bound` for chaining. Whenever either operand involves `abs`, stamps `PHG_T4_NO_FASTMATH` on the enclosing PHG region. Refuted → `CCS8482`; unsettled → `CCS8488`. |
| `Proof.equalsPointwise` | `'F -> 'W -> 'F -> 'F` | Functional extensionality combinator (`g \|> Proof.equalsPointwise witness f`). Discharges `g = f` from a pointwise proof `witness` showing `g x = f x` for arbitrary `x` (returning `g` for chaining, zero runtime instructions). Refuted → `CCS8482`; unsettled → `CCS8488`. |

#### 7.2.2 `Trace` Module (Relational Product-PHG, Constant-Time, and BiKAT Loop Alignment)

Relational proofs name two executions directly via ordinary `let` bindings inside `prove` (e.g. `let t1 = Trace.of (f pub secretA)` and `let t2 = Trace.of (f pub secretB)`) and pass `(t1, t2)` through `|>` pipelines:

| Combinator | Signature | Semantics & Verification |
|---|---|---|
| `Trace.of` | `'T -> Trace<'T>` | Reifies the observable execution trace of a pure or locally stateful expression into an erased relational handle carrying control-flow branch observations, memory address observations, and final return value. |
| `Trace.ensureSameBranches` | `(Trace<'T> * Trace<'T>) -> (Trace<'T> * Trace<'T>)` | Proves constant-time control-flow non-interference: secret inputs (arguments differing between the two executions) SHALL NOT influence any branch condition (`if`, `match`, `while`, `for`, short-circuit `&&`/`\|\|`), secret-dependent divisor/dividend/modulo (`/` or `%`), or opaque external/indirect call. Pure branchless built-ins (`Bits.select`, bitwise `abs`, `Bits.ctz`, `Bits.popcount`, `Simd.*`) are admitted as non-branching. On success, stamps **`PHG_T4_BRANCHLESS`** on the witnessed PHG region. Secret branch violation → `CCS8482`; unverified/opaque call → `CCS8488`. |
| `Trace.ensureSameMemoryAddresses` | `(Trace<'T> * Trace<'T>) -> (Trace<'T> * Trace<'T>)` | Proves constant-time memory-access non-interference: secret inputs SHALL NOT flow into any array/view index, pointer/SIMD offset, or aliased record/array load address across interprocedural helper calls. On success, stamps **`PHG_T4_BRANCHLESS`**. Secret address leak → `CCS8482`; unverified → `CCS8488`. |
| `Trace.ensureSameResult` | `(Trace<'T> * Trace<'T>) -> unit` | Proves extensional result equivalence of two executions (`result(t1) = result(t2)`), either directly via Product-PHG / T2–T3 equivalence or following a verified `Trace.alignLoops` certificate (checking identical accumulator semantics, SIMD `Bits.popcount (Simd.matchEq4 ...)` vs. scalar count equivalence, and divisibility or verified remainder epilogue coverage for all bounds `n >= 0`). Refuted → `CCS8482`; unsettled → `CCS8488`. |
| `Trace.alignLoops` | `(int * int) -> (int -> int -> bool) -> (Trace<'T> * Trace<'T>) -> (Trace<'T> * Trace<'T>)` | BiKAT non-lockstep loop alignment combinator (`(t1, t2) \|> Trace.alignLoops (strideA, strideB) (fun iA iB -> relInv)`). Verifies stride-synchronized lockstep progress (`strideA * stepA = strideB * stepB`), relational loop-state invariants (including named conjunctions over loop indices and accumulators), exact array-offset bitmask coverage for unrolled/vectorized loops, and optional 2-loop unroll-and-remainder epilogue coverage for arbitrary non-divisible bounds `n >= 0`. Refuted → `CCS8482`; unsettled → `CCS8488`. |

#### 7.2.3 `Distribution` Module (Probabilistic Coupling & Differential Privacy)

| Combinator | Signature | Semantics & Verification |
|---|---|---|
| `Distribution.of` | `'T -> Distribution<'T>` | Reifies a randomized mechanism expression into an erased probabilistic distribution handle for relational coupling proofs. |
| `Distribution.laplace` | `int -> int -> int` | Erased Laplace noise mechanism model (`Distribution.laplace center scale`) parameterized by query value `center` and noise scale `scale > 0`. |
| `Distribution.compose` | `(Distribution<'A> * Distribution<'A>) -> (Distribution<'B> * Distribution<'B>) -> (Distribution<'A * 'B> * Distribution<'A * 'B>)` | Sequential composition of two independent differentially private mechanism pairs. Rejects correlated noise reuse (identical distribution bindings passed to both slots, `CCS8482`) and decomposes total privacy budget `eps1 + eps2` additively across the two independent pairs. |
| `Distribution.ensureDivergenceAtMost` | `int -> (Distribution<'T> * Distribution<'T>) -> unit` | Proves $\varepsilon$-differential privacy ($D_\infty(\mu_1 \,\|\, \mu_2) \le \varepsilon$) for both concrete and symbolic `(eps, scale)` parameters (`scale > 0 && eps >= 0 && abs(x - y) <= eps * scale`) and for sequentially composed mechanisms (`Distribution.compose`). On success, stamps **`PHG_T4_NO_FASTMATH`** on the witnessed PHG region. Violated sensitivity/budget or correlated reuse → `CCS8482`; unverified → `CCS8488`. |

### 7.3 In-Process T2, T3, and T4 Proof Kernel Architecture

1. **In-process zero-axiom proof kernel:** Clef verifies T2, T3, and T4 certificates **in-process** via a small, self-contained, zero-axiom proof kernel inside `ClefCompilerService` (zero external SAT/SMT solver subprocesses required for Clef proofs). The kernel enforces strict `Proved` / `Refuted` / `Unsettled` tri-state semantics, never promotes `Unsettled` to `Proved`, and rejects unchecked axioms (`CCS8488`).
2. **T2 arithmetic, bitvector, and fact-environment depth:**
   - GCD-tightened bounded integer Fourier-Motzkin (`QF_LIA`) with overflow-safe constant scaling up to $\pm 10^{15}$ (supporting full `i32`/`u32` multi-variable arithmetic while failing closed on near-`Int64.MaxValue` overflow).
   - `Bits.ctz`-worklist Octagon difference closure (`x - y <= c`).
   - Modular `tnum` `(value, mask)` reduced product and bit-slice symbolic recovery (`QF_BV`), plus top-level constant bitwise folding (`~~~`, `&&&`, `|||`, `^^^`, `<<<`, `>>>` with `0 <= shift < 64` guard).
   - Sound nonlinear monotonicity (`nia`), general disequality table (`x <> c`, `x <> y + d`) with sound mutation invalidation, unit propagation on `not (A && B)` and `A || B`, depth-1 quantified-fact instantiation (`qFacts`), closed boolean `=`/`<>` evaluation in bounded `for` comprehensions, symmetric `(a - b) + r` / `r + (a - b)` non-overflow discharge (when `a >= 0 && 0 <= r <= b`, including under negated `elif` guards), and both lower and upper relational-bound joins across `if`/`elif`/`else` expression values on `let` bindings and mutable assignments.
   - **Complete expression traversal across callee-position lambdas:** Contract verification (`require`/`ensure`/`prove`/type-attached `invariant`), guarded definedness (division/modulo and array/view bounds), `Contract.old` collection, and loop-mutation monotonicity analysis **SHALL** traverse both the callee expression and argument expressions of every `Call` node — including directly applied or piped lambdas (`x |> fun y -> ...`, `(fun y -> ...) x`) — so callee-position lambdas never bypass verification.
3. **T3 algebraic, inductive, and congruence-closure depth:**
   - Generic `signature S<'T> ... end` and parameterized module conformance with behavioral `prove` laws (`CCS8460`).
   - Pooled columnar SoA e-graph with 4-wide `Simd.matchEq4` + `Bits.ctz` hash-consing and congruence rebuilding, trail-logged union-by-rank (`egMark`/`egRollback`), discriminated-union constructor disjointness and injectivity (strictly never applied to general user functions), fuel-bounded acyclic pure ADT beta-reduction, sole non-false arm inversion for boolean `match` hypotheses, and Nelson-Oppen T2↔T3 equality sharing.
   - Structural ADT subterm and lexicographic tuple `decreases (a, b)` termination verification (`CCS8487`).
4. **T4 lowering-preservation constraints:** T4-witnessed PHG regions stamp mandatory MLIR lowering constraints (`PHG_T4_NO_FASTMATH` for numerical refinement and probabilistic privacy; `PHG_T4_BRANCHLESS` for constant-time `branches`/`memoryAddresses`, where `Bits.select` and `abs` lower to pure bitwise masking with zero branches and zero `arith.select`).

### 7.4 Dual-Audit Verification Model (Inlined Compiler Proofs + External Rocq Auditor)

To provide continuous base-level assurance directly inside the compiler toolchain without weakening formal rigor, all mechanized invariants from the external Rocq corpus MAY be inlined as localized zero-runtime-overhead `prove` declarations directly beside their implementing Clef definitions (tagged `[DIRECT]` for universal/exhaustive symbolic proofs or `[DECIDABLE-MODEL]` for decidable finite-model counterparts of higher-order `Prop` meta-theorems). Inlined `prove` declarations SHALL erase completely to **0 runtime bytes**, while the external zero-axiom Rocq suite (`rocqchk -norec -o`) remains the independent normative auditor.

## 8. Mechanized Verification

The laws of this chapter — RFC 0004 Phases 1–2, RFC 0006 (`check_then_else_proved_elision_sound`, `check_then_else_refuted_rejected`, `check_then_else_dynamic_branch_sound`, `require_let_anf_unfold_sound`, `prove_let_erasure_noninterference`, `type_invariant_intro_elim_sound`), tri-state discharge cascade, `for..in..->`, `prove let`, lexicographic and structural ADT termination, constant-time non-interference, `tnum` bitwise transfer soundness (`tnum_and_wf`, `tnum_and_sound`, `tnum_or_sound`, `tnum_xor_sound`), congruence closure and constructor injectivity/disjointness (`congruence_closure_and_ctor_laws`), BiKAT unroll-and-remainder loop equivalence (`bikat_unroll_and_remainder_sound`), 4-lane SIMD `popcount(matchEq4)` equivalence (`simd_popcount_match4_eq_scalar4`), integer triangle inequality (`triangle_inequality_Z_sound`), sequential Laplace differential privacy composition (`sequential_laplace_composition_sound`), and T4 lowering preservation — are mechanized with zero axioms in [ErasableContracts.v](../theories/Semantics/ErasableContracts.v) (`ClefSpec.Semantics.ErasableContracts`) and audited as Pillar 18 in [SpecAudit.v](../theories/SpecAudit.v).
