---
title: "Erasable Contracts and Proof Obligations"
weight: 464
category: Representation
status: normative
---

A contract associates proof obligations and premises with points in a program. The [Program Hypergraph](program-hypergraph.md) records those obligations and their supporting facts. Erasure and retention of guards follow the rules for [obligation elision](obligation-elision-and-bootstrap.md).

## 1. Contract Forms and Runtime Erasure

The six contract keywords use the whitespace and offside rules of [Lexical Analysis](lexical-analysis.md), as do `return`, `yield`, `do`, `if` and `while`. Each occurrence of a contract keyword introduces one clause. Parentheses can group expressions. Clef has no `assert` expression. A static assertion uses `prove` and an explicit runtime guard uses `check P then A else B`.

| Keyword | Placement | Meaning | Runtime Form |
|---|---|---|---|
| `require P` | Function or `val` preamble, or top-level `require name (params) = P` | Caller obligation and premise for the body, or a named erasable predicate | None |
| `ensure P` or `ensure fun r -> P` | Function or `val` preamble | Postcondition of the body and premise for the caller | None |
| `prove P` | Statement or expression, module-level `prove (P)` or `prove [rec] name (params) = ...` | Intermediate fact, module assertion in scope from its declaration, or named erasable lemma | None |
| `check P then A else B` | Expression | Guard active in every build mode. The premise is `P` in `A` and `not P` in `B` | No guard instructions if proved (`A`), one branch if unsettled |
| `invariant P` | Loop preamble (`while`, `while!`, `for`) or nominal record or union declaration (`invariant fun pat -> P` or record shorthand `invariant (P)`) | Holds at loop entry, after each iteration and at exit, or after construction or update of a nominal record or union | None |
| `decreases E` | Function, `prove rec` or loop preamble | Well-founded, non-negative termination measure | None |

## 2. Syntax, Placement, and Scoping

1. On a `let` binding, `require`, `ensure` and `decreases` shall occur only as leading clauses before the first executable expression. The implementation shall reject these clauses after executable code or within an `if` or `match` branch (`CCS8484`). A branch can contain `prove`.
2. A bodyless `val` declaration inside `signature ... end` or paired with `[<FidelityExtern(...)>]` may carry indented trailing `require` and `ensure` clauses.
3. A postcondition binds the result with a lambda, `ensure fun r -> P`. Its parameter can destructure the result, as in `ensure fun (lo, hi) -> lo <= hi`. Where the postcondition does not refer to the result, a program may use `ensure P` with `P : bool`.
4. In the `ensure` clause of a function that mutates `byref`, `array` or `View` arguments, `Contract.old expr` denotes the entry value of `expr`. The implementation shall reject `Contract.old` outside `ensure` (`CCS8484`).
5. On a `while`, `while!` or `for` loop, `invariant` and `decreases` shall occur only as leading clauses immediately after `do` (`CCS8484`).
6. The following declarations introduce reusable predicates, lemmas and facts at the top level or module level.
   - `require name (p1: T1) ... = P` defines an erasable predicate subject to module visibility and open multi-file merging. It emits no runtime function. A program may call it in `require`, `ensure`, `prove`, `invariant` or `check`. The implementation shall unfold the predicate inline for a retained runtime guard and erase it when proved. A call from ordinary executable code is an error (`CLEF5001`).
   - `prove [rec] name (p1: T1) ... = ...` defines an erasable lemma with erased result type `unit`. A lemma may end in `ensure P` or `prove P` without a trailing `()`. An executable `let` function still requires a value-producing body. Each recursive `prove rec` lemma and each recursive function invoked in a contract shall have a well-founded `decreases` measure (`CCS8486`, `CCS8487`). A call to a named lemma outside `prove` is an error (`CLEF5001`).
   - A module-level assertion `prove (P)` shall enclose `P` in parentheses immediately after `prove`. The opening parenthesis distinguishes this assertion from a declaration `prove [rec] name ... = ...`. The implementation shall verify it at its declaration, reject a refuted or unsettled assertion (`CCS8482` or `CCS8483`, respectively) and retain a proved `P` as a module fact from that point onward. The assertion emits no runtime instructions.
7. A `check P then A else B` expression has the precedence and expression positions of `if P then A else B`.
   - The implementation shall check `P : bool` as a guard that can remain at runtime and unify the branches at result type `'R`. It shall check types, access kinds, regions and grade-zero constraints in both branches even if the guard is elided.
   - If overflow-safe arithmetic proves `P`, the implementation shall emit `A` without guard instructions. If it refutes `P`, the implementation shall reject the expression (`CCS8482`). If `P` is unsettled, the implementation shall emit one runtime branch, assume `P` in `A` and `not P` in `B`, and apply post-branch havoc for both branches. A missing `then` or `else`, or a `check` inside a contract, is an error (`CCS8484`).
8. Erased helpers have the following scopes.
   - `require let` binds a non-recursive value, tuple or helper function at module, preamble, loop or local scope. A reference shall occur only in a contract, including a `check` predicate. In a `check` predicate the implementation shall unfold it inline by non-destructive call-by-value A-normalization (CBV ANF), preventing divergence and shadowing (`CCS8484`). A reference in executable code is an error (`CLEF5001`), as is `require let rec` (`CCS8484`).
   - `prove let` is available only in erased contracts (§7.1). A total `prove let rec` binding requires `decreases` and an explicit return type. The implementation shall reject a use in executable code or a `check` predicate (`CLEF5001`). The binding emits no runtime symbols.
9. Type-attached invariants apply to nominal `record` and discriminated union declarations.
   - A declaration may carry an indented trailing `invariant fun <irrefPat> -> <bool-expr>`. A record may use the bare-field shorthand `invariant (<bool-expr>)`. These forms apply to reference types and `struct` value types (`type T : struct = ...`), including records with `mutable` fields. The implementation shall reject refutable patterns (`CCS8484`), forward or self-referential helpers (`CCS8486`) and first-class unapplied union constructors with payloads (`CLEF5001`).
   - An invariant on an enumeration, type abbreviation, `JsValue`, `JsRef` or polarized untrusted foreign or JavaScript boundary is an error (`CCS8489`). The same diagnostic applies to a heap-state-dependent predicate. A `struct` record (`type R : struct = { ... }`), including a record with `struct(layout = ...)` or `structOfArrays`, may contain immutable `View<'T>`, `ReadOnlyView<'T>` or `array<'T>` fields when its invariant refers only to immutable header metadata (`.Length` and `View.disjoint`). A writable view on a reference record or an element-dependent predicate such as one reading `v.[i]` is an error (`CCS8489`).
   - The implementation shall discharge `inv_T` at every introduction, including a record literal, copy-and-update expression, union construction or transitive zero-initialization by `Array.zeroCreate`, `Arena.alloc` or `NativeDefault.zeroed` (`CCS8482`, `CCS8483`). Zero-initialization requires `ZeroInhabited('T) = true`, meaning all-zero storage bits decode to valid field values (including lower bound `0` for every `BitPacked` field) that satisfy `inv_T`; otherwise zero-initialization is an error (`CCS8530`).
   - After one or more consecutive assignments to mutable fields of the same record (`x.Lo <- 20; x.Hi <- 30`), the implementation shall discharge `inv_T` once, immediately after the last assignment and before any expression observes or passes that record. It shall not assume `inv_T` during the open update sequence. Each elimination or observation outside such a sequence assumes `inv_T`.
   - Signature conformance shall establish `impl.inv_T => sig.inv_T` for an abstract type and `impl.inv_T <=> sig.inv_T` for a revealed type (`CLEF6012`).

NOTE  In the reference implementation, `ST_IN_CONTRACT = 2` denotes a `check` predicate, `ST_IN_CONTRACT = 1` an erased contract, and `ST_IN_CONTRACT >= 1` either context. `CT_TYPE_INVARIANT` identifies a type invariant. The corresponding checks are performed by TypeChecker, AccessKinds, Regions and GradeZero.

## 3. Purity, Guarded Definedness, and Exact Arithmetic

1. A contract expression shall not contain mutation (`<-`), `mutable` bindings, `while` or `for` loops, FFI, MMIO or I/O calls, or calls to non-total functions (`CCS8480`).
2. For each partial operation (`/`, `%`, a shift, `Bits.ctz`, `Bits.popcount` or array or view indexing), preceding conjuncts evaluated from left to right or established facts in scope shall establish definedness (`CCS8481`). In `b <> 0 && a / b > 0`, the first conjunct establishes that the divisor is nonzero.
3. Integer contract arithmetic denotes exact mathematical integers ($\mathbb{Z}$ in `QF_LIA`), independently of the register and carrier widths selected by [width inference](width-inference.md). Changes in those widths alone leave exact integer verdicts unchanged.
4. The implementation shall derive write invalidation across calls and assignments from [Access Kinds](access-kinds.md) and [Fractional Permissions](fractional-permissions.md). No separate `modifies` keyword is required.

## 4. Three-Stage Discharge Cascade and Strict Reject Policy

The implementation shall apply the following stages in order to each contract obligation, passing only unsettled obligations to the next stage.

1. Constant evaluation settles closed and constant obligations without a solver.
2. The relational and interval fact environment uses active `require` premises, `if` and `match` guards, prior `check` facts, loop invariants, callee postconditions and quantified collection facts. The latter include `List.forall`, `Array.forall`, `Seq.forall` and `View.forall` propagated across `filter`, `map` and `init`.
3. Premise-keyed SMT queries in `QF_LIA`, `QF_BV` and `QF_LRA` discharge residual decidable obligations. Query results are cached by premise.

The strict `Reject` policy distinguishes three verdicts for the counterexample query.

- `Proved` (`unsat`) discharges the obligation.
- The front end shall reject a `Refuted` (`sat`) obligation with `CCS8482`.
- For `Unsettled` (`unknown`), the implementation shall reject `require`, `ensure`, `prove`, `invariant` and `decreases` obligations with `CCS8483`. For `check` it shall retain the explicit runtime test.

## 5. Loops, Recursion, Collections, and Signatures

1. Each loop `invariant P` generates three obligations independent of the iteration count. The implementation shall establish `P` before entry, its preservation over one iteration under `P && cond` and the exit fact `P && not cond` after the loop.
2. For `decreases E` the implementation shall establish `E >= 0` on entry and `E_next < E` at each recursive call or loop back-edge (`CCS8487`).
3. The PHG represents each `List.forall`, `Array.forall`, `Seq.forall`, `View.forall` or corresponding `*.exists` as one quantified collection fact. A `filter` establishes `*.forall p result`. A `map` discharges the element function's `require` clauses once, independently of the collection length.
4. A module implementing `signature ... end` shall satisfy contravariant preconditions (`sig.require => impl.require`) and covariant postconditions (`impl.ensure => sig.ensure`) or incur `CLEF6012` (`CCS8460`). On a `[<FidelityExtern>] val` declaration, `require` binds Clef callers and `ensure` records a declared foreign boundary assumption.

The implementation shall elide turn-budget fuel checks at loop back-edges and recursive strongly connected component entries when `decreases E` and the loop invariant establish the iteration or recursion bound within the turn budget ([Scheduler Contract §4](scheduler-contract.md)). Such checks emit no instructions. A retained check is witnessed as `scf` and `arith` operations. Opaque foreign code with unprovable fuel and no declared watchdog backstop is an error (`CCS8372`, [Prospero Supervision §9](prospero-supervision.md)).

## 6. Diagnostics

The implementation shall report the codes specified in [Error Handling](error-handling.md#the-ccs-code-table).

| Code | Name | Condition |
|---|---|---|
| `CCS8480` | `ContractImpureExpression` | Side effect, mutation, loop, FFI/MMIO, or non-total call inside a contract |
| `CCS8481` | `ContractUndefinedOperation` | Unguarded `/`, `%`, shift, `Bits.ctz`, `Bits.popcount`, or indexing inside a contract expression |
| `CCS8482` | `ContractRefuted` | Statically refuted `require`, `ensure`, `prove`, `check`, or `invariant` |
| `CCS8483` | `ContractUnsettled` | An unsettled required proof of `require`, `ensure`, `prove`, `invariant` or `decreases` (§4). For an unsettled proof combinator step, see §7.2. |
| `CCS8484` | `ContractPlacementInvalid` | Misplaced clause, `Contract.old` outside `ensure`, `check` inside a contract or with a missing branch, invalid recursive or shadowing `require let`, failure to prevent divergence in `require let` expansion, or refutable type-invariant pattern |
| `CLEF5001` (`CCS8485`) | `ErasedContractUsedAtRuntime` | Executable use of an erased predicate, helper, lemma or combinator, a named lemma outside `prove`, `prove let` in `check` or an unapplied payload constructor of an invariant-bearing union |
| `CCS8486` | `LemmaNotTotal` | A recursive lemma, recursive `prove let` or recursive function used in a contract lacks `decreases`, or an erased helper or type invariant contains a forward or cyclic helper call |
| `CCS8487` | `DecreasesNotWellFounded` | `decreases` measure not non-negative or not strictly falling |
| `CCS8488` | `KernelProofRejected` | Unsettled combinator step under §7.2, or rejection by the in-process proof kernel of a T3/T4 proof certificate, axiom assumption, budget overflow, or lowering-preservation violation |
| `CCS8489` | `TypeInvariantInvalidTarget` | Type-attached `invariant` on a disallowed target (enum, abbreviation, view/`JsValue`/`JsRef` type, heap-dependent predicate, or untrusted foreign boundary) |

## 7. Inline T3 & T4 Proofs, Erased Standard Combinators, and In-Process Proof Kernel

### 7.1 Grammar Freeze and Surface Forms

1. T3 and T4 proofs shall use the six contract keywords of §1. The grammar provides two additional surface forms.
   - The universal comprehension `for <pat> in <domain> -> <bool-expr>` ranges over a domain, as in `for i in 0 .. xs.Length - 2 -> xs.[i] <= xs.[i + 1]` and `for x in xs -> x > 0`.
   - Composition of `prove` includes bodyless law declarations within `signature ... end`, parenthesized module-level assertions `prove (P)` and local erased bindings `prove let <pat> = <expr>` within executable functions.
2. A local `prove let` binding shall emit no runtime instructions. Its references shall occur only in erased `require`, `ensure`, `prove`, `invariant` or `decreases` contexts. A reference in executable code is an error (`CLEF5001`).

### 7.2 Standard Erased Proof, Trace, and Distribution Combinators

The erased standard library modules `Proof`, `Trace` and `Distribution` supply the T3 calculational and T4 relational and probabilistic proof combinators. A program shall use these combinators only in erased `prove` declarations. The implementation shall emit no runtime instructions for them and reject calls in executable code (`CLEF5001`).

#### 7.2.1 `Proof` Module (Calculational & Refinement Chains)

| Combinator | Signature | Semantics & Verification |
|---|---|---|
| `Proof.equals` | `'T -> 'T -> 'T` | `lhs \|> Proof.equals rhs` verifies `lhs = rhs` and returns `rhs` for chaining. The T2/T3 kernel uses linear normal form, pure function unfolding, e-graph congruence, algebraic data type (ADT) beta-reduction and active induction hypotheses. Refuted steps give `CCS8482` and unsettled steps give `CCS8488`. |
| `Proof.atMost` | `int -> int -> int` | `lhs \|> Proof.atMost bound` verifies `lhs <= bound` and returns `bound` for chaining. The kernel uses linear comparison, difference and Octagon bounds, the integer triangle inequality (`abs(A) <= abs(B) + abs(C)` for a sum `A` of `B` and `C`, for all signs) and additive monotonicity (`x1 <= y1 && x2 <= y2 => x1 + x2 <= y1 + y2`). An occurrence of `abs` in either operand marks the enclosing PHG region with `PHG_T4_NO_FASTMATH`. Refutation gives `CCS8482` and an unsettled step gives `CCS8488`. |
| `Proof.equalsPointwise` | `'F -> 'W -> 'F -> 'F` | `g \|> Proof.equalsPointwise witness f` establishes `g = f` by functional extensionality from a `witness` proving `g x = f x` for arbitrary `x`. It returns `g` for chaining. Refutation gives `CCS8482` and an unsettled step gives `CCS8488`. |

#### 7.2.2 `Trace` Module (Relational Product-PHG, Constant-Time, and BiKAT Loop Alignment)

Relational proofs name two executions through `let` bindings inside `prove`. In `let t1 = Trace.of (f pub secretA)` and `let t2 = Trace.of (f pub secretB)` the executions share `pub`. The pair `(t1, t2)` is the input to a `|>` pipeline.

| Combinator | Signature | Semantics & Verification |
|---|---|---|
| `Trace.of` | `'T -> Trace<'T>` | Reifies the observable execution trace of a pure or locally stateful expression into an erased relational handle carrying control-flow branch observations, memory address observations, and final return value. |
| `Trace.ensureSameBranches` | `(Trace<'T> * Trace<'T>) -> (Trace<'T> * Trace<'T>)` | Secret inputs (arguments differing between executions) shall not affect branch conditions (`if`, `match`, `while`, `for`, short-circuit `&&` or `\|\|`), either operand of `/` or `%`, or an opaque external or indirect call. The branchless built-ins `Bits.select`, bitwise `abs`, `Bits.ctz`, `Bits.popcount` and `Simd.*` count as non-branching. A successful proof marks the PHG region with `PHG_T4_BRANCHLESS`. A secret-dependent branch gives `CCS8482` and an unverified or opaque call gives `CCS8488`. |
| `Trace.ensureSameMemoryAddresses` | `(Trace<'T> * Trace<'T>) -> (Trace<'T> * Trace<'T>)` | Secret inputs shall not affect any array or view index, pointer or SIMD offset, or aliased record or array load address, including through helper calls. A successful proof marks the region with `PHG_T4_BRANCHLESS`. A secret-dependent address gives `CCS8482` and an unverified access gives `CCS8488`. |
| `Trace.ensureSameResult` | `(Trace<'T> * Trace<'T>) -> unit` | Establishes `result(t1) = result(t2)` by Product-PHG and T2–T3 equivalence or by a verified `Trace.alignLoops` certificate. Checks cover identical accumulator semantics, equivalence of `Bits.popcount (Simd.matchEq4 ...)` and scalar counting, and divisibility or verified remainder coverage for all `n >= 0`. Refutation gives `CCS8482` and an unsettled proof gives `CCS8488`. |
| `Trace.alignLoops` | `(int * int) -> (int -> int -> bool) -> (Trace<'T> * Trace<'T>) -> (Trace<'T> * Trace<'T>)` | `(t1, t2) \|> Trace.alignLoops (strideA, strideB) (fun iA iB -> relInv)` aligns loops with different strides using BiKAT. It verifies synchronized progress (`strideA * stepA = strideB * stepB`), relational invariants including named conjunctions over indices and accumulators, and exact array-offset bitmask coverage for unrolled or vectorized loops. It also verifies optional two-loop unrolling with a remainder epilogue for non-divisible bounds `n >= 0`. Refutation gives `CCS8482` and an unsettled proof gives `CCS8488`. |

#### 7.2.3 `Distribution` Module (Probabilistic Coupling & Differential Privacy)

| Combinator | Signature | Semantics & Verification |
|---|---|---|
| `Distribution.of` | `'T -> Distribution<'T>` | Reifies a randomized mechanism expression into an erased probabilistic distribution handle for relational coupling proofs. |
| `Distribution.laplace` | `int -> int -> int` | Erased Laplace noise mechanism model (`Distribution.laplace center scale`) parameterized by query value `center` and noise scale `scale > 0`. |
| `Distribution.compose` | `(Distribution<'A> * Distribution<'A>) -> (Distribution<'B> * Distribution<'B>) -> (Distribution<'A * 'B> * Distribution<'A * 'B>)` | Sequential composition of two independent differentially private mechanism pairs. Rejects correlated noise reuse (identical distribution bindings passed to both slots, `CCS8482`) and decomposes total privacy budget `eps1 + eps2` additively across the two independent pairs. |
| `Distribution.ensureDivergenceAtMost` | `int -> (Distribution<'T> * Distribution<'T>) -> unit` | Establishes $\varepsilon$-differential privacy ($D_\infty(\mu_1 \,\|\, \mu_2) \le \varepsilon$) for concrete and symbolic `(eps, scale)` satisfying `scale > 0 && eps >= 0 && abs(x - y) <= eps * scale` and for sequential compositions (`Distribution.compose`). A successful proof marks the region with `PHG_T4_NO_FASTMATH`. A sensitivity or budget violation or correlated reuse gives `CCS8482` and an unverified claim gives `CCS8488`. |

### 7.3 In-Process T2, T3, and T4 Proof Kernel Architecture

1. The self-contained, zero-axiom proof kernel shall verify T2, T3 and T4 certificates in process. Verification requires no external SAT or SMT solver subprocess. The kernel shall preserve the `Proved`, `Refuted` and `Unsettled` verdicts, reject unchecked axioms (`CCS8488`) and never promote `Unsettled` to `Proved`.
2. T2 covers arithmetic, bitvectors and the fact environment.
   - Bounded integer Fourier–Motzkin elimination in `QF_LIA` uses GCD tightening and overflow-safe constant scaling up to $\pm 10^{15}$. It covers multivariable `i32` and `u32` arithmetic. An overflow near `Int64.MaxValue` cannot establish a proof.
   - T2 includes Octagon difference closure (`x - y <= c`).
   - The `QF_BV` analysis uses the modular `tnum` reduced product `(value, mask)` and symbolic bit-slice recovery. Top-level constant folding covers `~~~`, `&&&`, `|||`, `^^^`, `<<<` and `>>>`. Shifts require `0 <= shift < 64`.
   - The fact environment supports sound nonlinear monotonicity, a disequality table (`x <> c`, `x <> y + d`) with invalidation on mutation, unit propagation on `not (A && B)` and `A || B`, depth-1 quantified-fact instantiation and evaluation of closed Boolean `=` and `<>` expressions in bounded `for` comprehensions.
   - Under `a >= 0 && 0 <= r <= b`, including facts obtained from negated `elif` guards, non-overflow discharge treats `(a - b) + r` and `r + (a - b)` symmetrically. Relational joins of `if`, `elif` and `else` expression values retain lower and upper bounds at `let` bindings and mutable assignments.
   - Contract verification (`require`, `ensure`, `prove` and type-attached `invariant`), guarded definedness checks for division, modulo and array or view bounds, `Contract.old` collection and loop-mutation monotonicity analysis shall cover both the callee and the arguments of every call. This includes directly applied and piped lambdas such as `(fun y -> ...) x` and `x |> fun y -> ...`.
3. T3 covers algebraic reasoning, induction and congruence closure.
   - Conformance of generic `signature S<'T> ... end` declarations and parameterized modules includes the behavioral laws declared by `prove` (`CLEF6012`).
   - The e-graph supports hash-consing, congruence rebuilding and rollback of union-by-rank changes.
   - Constructor disjointness and injectivity apply to discriminated unions. The kernel shall not assume them for general user functions. T3 uses fuel-bounded beta-reduction of acyclic pure algebraic data types, inversion of the sole non-false arm in Boolean `match` hypotheses and Nelson–Oppen equality sharing between T2 and T3.
   - Termination verification covers structural subterms of algebraic data types and lexicographic tuple measures `decreases (a, b)` (`CCS8487`).
4. T4 witnesses shall impose MLIR lowering constraints on the verified PHG regions. Numerical refinement and probabilistic privacy carry `PHG_T4_NO_FASTMATH`. Constant-time `branches` and `memoryAddresses` carry `PHG_T4_BRANCHLESS`. In those branchless regions `Bits.select` and `abs` shall lower to bitwise masking without branches or `arith.select`.

NOTE  In the reference implementation, the ProofKernel in `ClefCompilerService` uses a `Bits.ctz` worklist for Octagon closure, `nia` for nonlinear monotonicity and `qFacts` for quantified facts. The pooled columnar structure-of-arrays e-graph uses four-lane `Simd.matchEq4` and `Bits.ctz` for hash-consing and congruence rebuilding. It records union-by-rank changes on a trail (`egMark`, `egRollback`).

### 7.4 Dual-Audit Verification Model (Inlined Compiler Proofs + External Rocq Auditor)

An invariant from the external Rocq corpus may also be expressed by a local `prove` declaration beside the corresponding Clef definition. An inlined `prove` declaration shall contribute zero bytes to the executable.

**NOTE**  The external zero-axiom Rocq suite provides an independent audit. The tag `[DIRECT]` identifies a universal or exhaustive symbolic proof. The tag `[DECIDABLE-MODEL]` identifies a decidable finite model of a higher-order `Prop` meta-theorem.

**NOTE** [The in-process proof kernel](/docs/internals/verification/proof-composition-and-tooling/#the-in-process-proof-kernel) illustrates the use of relational bounds and the effect of mutation.

## 8. Mechanized Verification

The verification laws for RFC 0004 Phases 1–2 and RFC 0006 cover the following properties.

- **Guard discharge.** A proved guard selects the success branch without a test (`check_then_else_proved_elision_sound`). A refuted guard causes rejection (`check_then_else_refuted_rejected`). For an unsettled guard the runtime branch preserves both alternatives and their respective premises (`check_then_else_dynamic_branch_sound`).
- **Erasure and invariants.** Unfolding `require let` in A-normal form preserves the predicate (`require_let_anf_unfold_sound`). Erasing `prove let` leaves executable behavior unchanged (`prove_let_erasure_noninterference`). An invariant established at introduction or after an update sequence is available at elimination (`type_invariant_intro_elim_sound`).
- **Quantification and termination.** A `for..in..->` proposition ranges over all elements of its domain. Structural recursion descends to a proper subterm. Lexicographic descent decreases the first differing component of the measure.
- **Bitvectors.** The `tnum` transfer for bitwise AND preserves well-formedness (`tnum_and_wf`). The abstract results of AND, OR and XOR include the corresponding concrete results (`tnum_and_sound`, `tnum_or_sound`, `tnum_xor_sound`).
- **Congruence.** Equal arguments yield equal applications. Distinct union constructors are disjoint and equality of applications of the same union constructor implies equality of corresponding fields (`congruence_closure_and_ctor_laws`).
- **Loop equivalence.** A verified BiKAT unrolling with remainder covers the original iterations (`bikat_unroll_and_remainder_sound`). The four-lane `popcount(matchEq4)` counts the same matches as four scalar comparisons (`simd_popcount_match4_eq_scalar4`).
- **Refinement and privacy.** The integer triangle inequality bounds the absolute value of a sum by the sum of the absolute values (`triangle_inequality_Z_sound`). Independent sequential Laplace mechanisms compose with the sum of their privacy budgets (`sequential_laplace_composition_sound`).
- **Lowering.** The T4 constraints in §7.3 preserve the verified numerical and privacy properties and the non-interference of secret inputs with branches and memory addresses.
