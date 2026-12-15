---
title: "Closed-Set Type Constraints and Static Type Matching"
weight: 215
category: Language
status: normative
provisional-diagnostics: "CCS8500–CCS8514"
---

> **Depends On**: [Types and Type Constraints](types-and-type-constraints.md), [Type Definitions](type-definitions.md), [Expressions](expressions.md), [Patterns](patterns.md), [Lexical Analysis](lexical-analysis.md), [Inference and Constraint Solving](inference-constraint-solving.md), [NTU Dimensional Architecture](ntu-dimensional-architecture.md), [NTU Types](ntu-types.md), [Access Kinds](access-kinds.md), [Width Inference](width-inference.md), [Numeric Selection](numeric-selection.md), [Erasable Contracts and Proof Obligations](erasable-contracts.md), [Computation Expressions](computation-expressions.md), [Namespace and Module Signatures](namespace-and-module-signatures.md), [Program Hypergraph](program-hypergraph.md), [Intrinsics, Cryptography, and Bits](intrinsics-cryptography-bits.md), [Conformance](conformance.md)
>
> **Provenance**: Formalizes and synthesizes `RFC 0001` (Closed-Set Type Constraints & Laws) and `RFC 0002` (Multi-Variable Overlapping Closed-Set Type-Cases) from `shayanhabibi/clef-rfc-research`, adapted to Clef's Pure-NTU paradigm with compile-time type-parameter matching (`match 'T with`), standard constrained type abbreviations, rigid outer type parameters with structural non-unifiability, Tier 1–4 ProofKernel discharge, vectorized SoA `PhgBitset` hypergraph representation (zero scalar enumeration in the PHG), and CE specificity integration. Normative Clef chapter (verified across 14 independent adversarial audit passes with zero P0/P1/P2 findings).

---

## 0. Normative Prerequisites (Prelude)

A conforming implementation of this chapter **SHALL** first satisfy the following prerequisite language and PHG capabilities:

1. **Standalone `&` (`TK_AMP`) for Conjunctive Pattern Matching (CRITICAL PRELUDE):**
   - [Patterns](patterns.md#L25) specifies conjunctive value patterns (`pat '&' pat`), and §2.2 specifies conjunctive type patterns (`type-pat '&' type-pat`, e.g. `| 'A & 'B ->`).
   - The lexer **SHALL** emit a distinct `TK_AMP` token for standalone `&` (longest-match after `&&&`, `&&`, and multi-character `&`-prefixed symbolic operators).
   - The parser **SHALL** disambiguate `TK_AMP` contextually: binary conjunctive `&` in `pat` and `type-pat`, and unary prefix byref address-of `& expr` in `expr` ([Expressions](expressions.md#L197)).
2. **Constrained Type Abbreviations (`type-definitions.md`):**
   - Parsers and elaborators **SHALL** support standard transparent type abbreviations with `when` constraints (`type Alias<'T_1, ..., 'T_k when C> = rhs`), permitting a declared type variable `'U` on the LHS to be used in `C` even if `'U` does not appear syntactically on `rhs` (companion amendment to `type-definitions.md`, §10.6).
3. **Balanced `<...>` Type-Parameter & Constraint Parsing:**
   - Parsers **SHALL** parse `<... when ...>` headers using contextual grammatical scoping: inside type-expression positions (`closed-member`, `rel-member`, `<type-args>`), parsers **SHALL** track balanced `<...>` nesting and apply `>>` / `>>>` token splitting (`expectTypeGt`) whenever closing an open `<type-args>` list or the enclosing `<...>` header (regardless of enclosing `(...)` depth, enabling nested generics such as `Option<Option<'B>>`); inside `law-witness-args` (`(...)` immediately following `law-ref`), parsers **SHALL** disable angle-bracket tracking and `>>` / `>>>` splitting so symbolic operator witnesses (`Assoc(>>)`, `Shift(>>>)`, `Monotone(>)`, `Order(<)`) are consumed verbatim as `witness-op` tokens.
4. **Dedicated Typar Token Class & `char`-over-`typar` Lexical Priority:**
   - The lexer **SHALL** distinguish `TK_TYPAR` (`'ident`) from single-character literals (`'a'`, `'\n'`, `'\u0041'`, `'\067'`), giving lexical priority to character literals whenever a valid character literal terminates with `'`.
5. **Vectorized Bitset Helpers (`phgBitsetCopy`, `phgBitsetAndNot4`, `phgBitsetAnyNonZero4`):**
   - Alongside existing `phgBitsetTest`, `phgBitsetOr4 (dst) (src) (wordCount)`, `phgBitsetAnd4 (dst) (src) (wordCount)`, `phgBitsetPopcount (bits) (wordCount)`, and 4-word block `Simd.anyNonZero4`, the PHG bitset layer **SHALL** provide 4-wide vectorized `phgBitsetCopy (dst) (src) (wordCount)`, in-place `phgBitsetAndNot4 (dst) (src) (wordCount)` (`dst &= ~src`, optionally accelerated by `Simd.andNot4`, §10.10), and whole-bitset `phgBitsetAnyNonZero4 (bits) (wordCount) : bool` (scanning 4-word blocks via `Simd.anyNonZero4`).
6. **Arbitrary-Arity Fail-Closed Monomorphization & Unbounded `NK_*` Contract Walkers:**
   - Specialization keys **SHALL** support arbitrary type-parameter arity in declared `<...>` order and **SHALL** fail closed (`CCS8514`) on capacity exhaustion rather than falling back to unspecialized templates (§6.2). Contract AST walkers **SHALL NOT** rely on 64-bit single-word `1 <<< NK_*` bitmasks that overflow when new node kinds are added (§5.2.4).

---

## 1. Scope and Architectural Boundary

1. **Compile-Time Dispatch, Zero Runtime Metadata (NORMATIVE):**
   Closed-set type constraints (`'T : (T_1 | ... | T_n)`) and static type matching (`match 'T with`) form a purely compile-time dispatch mechanism:
   - Implementations **SHALL NOT** add any new type constructor to `NativeType` or the Native Type Universe (NTU).
   - A value **SHALL NOT** have a union type `(T_1 | T_2)`.
   - Implementations **SHALL NOT** emit any runtime type tag, `vptr`, `System.Type`, or indirect dispatch table.
   - CCS **SHALL** eliminate every `match 'T with` expression during saturation prior to Alex / MLIR / JSIR lowering.
2. **Replacement of Legacy `:?` / `:?>` Constructs (NORMATIVE):**
   Implementations **SHALL** reject value-level dynamic type-test patterns (`match x with | :? T as y -> ...`), expression-level dynamic type tests (`x :? T`), and runtime downcasts (`x :?> T`) in native Clef code with **`CCS8500 [LegacyRuntimeTypeTestForbidden]`**, directing authors to `match 'T with` for static polymorphism or discriminated unions for runtime heterogeneity.
3. **Nominal Type Identity vs. Unobservable Coeffects (NORMATIVE):**
   Closed-set membership and `match 'T with` arm selection **SHALL** operate strictly on **nominal Clef type identity**:
   - **Unobservable Coeffects (`CCS8503`):** Compiler-selected numeric width and representation (`i16` vs `i64`, `f32` vs `f64`), interior escape-analysis allocation placement (stack promotion `PLC_STACK` vs heap), and `AccessLattice` permissions (`ReadOnly` vs `WriteOnly` vs `ReadWrite`) are PHG coeffects beside the type ([NTU Dimensional Architecture §7.2](ntu-dimensional-architecture.md#72-dimensional-type-identity)) and **SHALL NOT** be observable as `match 'T with` discriminants (**`CCS8503 [CoeffectNotObservableInTypeMatch]`**).
   - **Width-Named Numeric Spellings:** Spellings such as `int8`, `int16`, `int32`, `int64`, `float32`, `float64` are not Clef types; CCS **SHALL** reject them with **`CCS8706`** inside closed-set constraints and `match 'T with` arms ([NTU Types](ntu-types.md)).
   - **Dimensional Identity Components:** Units of measure, memory spaces, and regions are dimensional identity components rather than coeffects ([§7.2](ntu-dimensional-architecture.md#72-dimensional-type-identity)) and are governed explicitly by §3.3.2.
   - **Dimensions and Measures (RFC 0011):** `dimension` and `measure` arguments ([Units of Measure](units-of-measure.md)) are Tier-1 dimensional identity components settled by `QF_LIA` unification, so `float<m>` and `float<km>` are distinct nominal types; their admissibility as closed-set members remains governed by §3.3.2. Baker-selected physical widths and representations, settled `Measure.convert` scale factors, and Phase-2 opt-in scale-centering choices are Tier-2 PHG coeffects settled after Tier-1 checking: they are inherited without widening or erasure in every specialized arm and **SHALL NOT** be branched on as `match 'T with` discriminants (**`CCS8503`**).
   - **Frames and Algebras (RFC 0012):** `frame` and `algebra` identities ([Grade Discipline §8](grade-discipline.md#8-basis-declarations-dimensioned-algebras-and-coordinate-frames)) are Tier-1 nominal dimensional identity components settled in `QF_UF` and are admissible in closed-set constraints and `match 'T with` arms under §3.3.2. Baker's signed-permutation fusion for `Frame.reorient` / `Frame.reflect` and component width selections are Tier-2 PHG coeffects retained through saturation and lowering, inherited intact by every specialized arm, and **SHALL NOT** be branched on as `match 'T with` discriminants (**`CCS8503`**).
   - **Static-Basis Tensor Symmetry and Sparsity (RFC 0013):** The element-support mask and symmetry quotient $(\beta, \sim)$ of a static-basis rank-2 tensor ([Grade Discipline §9](grade-discipline.md#9-static-basis-tensor-symmetry-and-qf_bv-sparsity-packing-rfc-0013)), its $\lvert \beta / {\sim} \rvert$ packed slot layout, and its per-slot width selections are Tier-2 PHG coeffects retained through saturation and lowering, inherited without widening or erasure by every specialized arm, and **SHALL NOT** be branched on as `match 'T with` discriminants (**`CCS8503`**).
   - **Signal and Named Tensor Axes (RFC 0014):** Signal axes and logical named-tensor axis lists ([NTU Dimensional Architecture §7.4](ntu-dimensional-architecture.md#74-signal-and-named-tensor-axes-rfc-0014)) are Tier-1 nominal dimensional identity components settled in `QF_UF` and are admissible in `match 'T with` arms under §3.3.2. Axis extents, Baker-selected physical strides, tiling factors, and hardware-axis pins are Tier-2 PHG coeffects retained through saturation and lowering, inherited intact by every specialized arm, and **SHALL NOT** be branched on as `match 'T with` discriminants (**`CCS8503`**).
   - **Wait Classes and Turn Fuel:** The `WaitClass` of a synchronous RPC site ([Synchronous RPC and Wait Classification](synchronous-rpc-liveness.md)) and the logical turn-fuel bounds of [Scheduler Contract §4](scheduler-contract.md) are Tier-2 PHG coeffects retained through saturation and lowering. They are not nominal type identity and **SHALL NOT** be branched on as `match 'T with` discriminants or in `when` guards (**`CCS8503`**).
   - **Mailbox Protocols and Reactor Coeffects (Phase B):** The `prove let` ghost protocol state of a count-bounded Pat mailbox protocol ([Prospero Supervision §8.2](prospero-supervision.md)) and the APG level and fractional port permissions of a deterministic reactor ([Incremental Computation §15](incremental-computation.md#15-deterministic-single-latency-domain-reactor-phase-b)) are Tier-2 PHG coeffects settled in `QF_LIA` and `QF_LRA` respectively. They are not nominal type identity and **SHALL NOT** be branched on as `match 'T with` discriminants or in `when` guards (**`CCS8503`**).
   - **Coeffect Inheritance:** Any refined binding inside an arm **SHALL** inherit its exact PHG-computed range, width, length, escape, and `AccessLattice` coeffects at every specialization without widening or erasure.
4. **ProofKernel Admissibility vs. Explicit Resource Budgets (NORMATIVE):**
   Implementations **SHALL NOT** impose arbitrary fixed semantic caps (such as hard-coding a small closed-set cardinality ceiling or prohibiting Tier 4 relational gluing) solely due to worst-case specialization or solver cost; authors budget their own verification complexity. In accordance with [Conformance §6.1](conformance.md#61-verification-evidence-and-composition), implementations **SHALL** declare explicit, configurable termination and resource budgets (instantiation-space size, specialization capacity, solver step limit), **SHALL** fail closed with **`CCS8514 [ClosedSetResourceBudgetExceeded]`** if a budget is exceeded, and **SHALL NOT** silently fall back to unspecialized code or unchecked assumptions.

---

## 2. Lexical and Syntactic Grammar

### 2.1 Constraint Grammar Extensions (`types-and-type-constraints.md`)

Extend `constraint` with zero new keywords and zero dedicated alias syntax (reusable closed-set names use standard constrained type abbreviations, §2.1.2 & §3.3.1):

```fsgrammar
named-typar :=
    '\'' ident                                   -- named rigid type variable (`TK_TYPAR`; excludes `_` and `^ident`)

constraint :=
    ...                                          -- existing Clef constraints
    named-typar : ( closed-set-members )         -- unary closed-set constraint
    named-typar : ( closed-set-members ) with law-list -- closed-set with carried laws (strictly inside <...>)
    named-typar : ( rel-typar-members )          -- relational multi-variable constraint (declared only)

closed-set-members :=
    closed-member ( '|' closed-member )*

closed-member :=
    nominal-ground-type                          -- e.g. int, float, string, ButtonTag, Option<int>
    rigid-outer-constructed-type                 -- e.g. ('Inst -> string), Option<'Inst>, Part<ButtonTag, 'Inst>

rel-typar-members :=
    rel-member '|' rel-member ( '|' rel-member )*

rel-member :=
    named-typar                                  -- constrained typar in same declaration scope
    closed-member                                -- mixed variable + nominal member

law-list :=
    law-ref ( ',' law-ref )*

law-ref :=
    long-ident                                   -- named `prove` law parameterized by `'T`
    long-ident '(' law-witness-args ')'          -- law with explicit operator witness(es), e.g. Assoc(+), Refl(=)

law-witness-args :=
    law-witness ( ',' law-witness )*

law-witness :=
    long-ident-or-op                             -- e.g. add, Mod.(+)
    witness-op                                   -- e.g. +, *, >, =
    '(' witness-op ')'                           -- optional parenthesized operator form

witness-op :=
    symbolic-op | '='
```

**Syntactic & Well-Formedness Rules:**
1. **Not a Value Type Form:** `(T_1 | T_2)` **SHALL** appear only inside a `when` constraint clause or a `type-pat` of `match 'T with` (§2.2). CCS **SHALL** reject `(T_1 | T_2)` in any value-type position (parameter, return, array element, record field, DU payload, or type argument) with **`CCS8501 [ClosedSetNotAType]`**.
2. **Standard Constrained Type Abbreviations:** Authors **MAY** factor reusable closed-set constraints using standard Clef constrained type abbreviations (with zero new keywords or declaration forms):
   ```fsharp
   type FormControlTag<'T when 'T : (ButtonTag | InputTag | SelectTag | TextareaTag | FieldsetTag)> = 'T
   type StrAttr<'Inst, 'V when 'V : (string | Option<string> | ('Inst -> string) | Signal<string>)> = 'V
   ```
   Instantiation and header-first promotion rules are specified in §3.3.1.
3. **Acyclic Constraint Dependency DAG, Rigid Outer Type Parameters, & Exact Non-Unifiability:** After expanding all type abbreviations, every `closed-set-members` and `rel-typar-members` constraint in scope **SHALL** satisfy all of the following (otherwise CCS **SHALL** reject with **`CCS8511 [InvalidClosedSetMember]`**):
   - **Acyclic Constraint Dependency DAG:** Define the constraint dependency graph over all constrained typars in scope with a directed edge `'A -> 'T` whenever constrained typar `'A` occurs anywhere in `'T`'s `closed-set-members` (e.g. `Option<'A>`) or `rel-typar-members` (bare `'A` or constructed `Option<'A>`). This graph **SHALL** be strictly acyclic (a DAG), rejecting self-references (`'A : ('A | int)`) and mutual cycles (`'A : ('B | int) and 'B : ('A | string)`, `'A : (Option<'B> | int) and 'B : (Option<'A> | string)`) with **`CCS8511`**. For any constrained typar (or set of typars/patterns), let $\mathcal{I}_{\text{outer}}$ denote the finite joint instantiation space over all in-scope constrained parameters reachable as transitive predecessors in this DAG (both enclosing-declaration and same-header predecessors), evaluated inductively in topological order.
   - **Rigid Outer Parameters & Bare-Typar Rule:** Every type variable `'U` appearing in any `closed-member` $M_i$ **SHALL** be a rigid `named-typar` bound in an enclosing or same-declaration `<...>` list (never the constrained typar `'T` itself, never an anonymous wildcard `_`, never an SRTP `^ident`, and never a fresh unbound pattern variable); `'U` **SHALL NOT** appear bare (unwrapped by a type constructor) as a `closed-member` (use `rel-typar-members` when `'U` is a constrained typar in the same declaration scope).
   - **Pairwise Non-Unifiability of `closed-set-members`:** Every pair of syntactic entries $M_i, M_j$ ($i \neq j$) in `closed-set-members` **SHALL** remain pairwise distinct and non-colliding across all valid outer instantiations: no joint assignment $\rho \in \mathcal{I}_{\text{outer}}$ and substitution $\theta$ for unconstrained rigid outer parameters satisfies $\theta(\rho(M_i)) = \theta(\rho(M_j))$.
     *(Fast path: if $M_i$ and $M_j$ do not unify when all rigid outer parameters are treated as metavariables, they are unconditionally disjoint; otherwise CCS checks image disjointness across $\rho \in \mathcal{I}_{\text{outer}}$ via `PhgBitset`, rejecting any collision — including post-expansion alias duplicates such as `Option<'U> | OptAlias<'U>` or nested collisions such as `Option<'A> | Option<Option<'B>>` where `'A : (int | Option<int>)` — with `CCS8511`.)*
4. **Admissibility on Generic Declarations:** Closed-set constraints are admissible on generic `let` functions, `val` signature declarations, `prove` theorems, `member` methods, constrained type abbreviations, and generic `record`, `struct`, and `DU` type declarations (checked at every instantiation site with `CCS8502`). Non-generic `enum` declarations remain non-generic per [Type Definitions](type-definitions.md).
5. **Balanced `<...>` Type-Parameter Parsing:** Parsers **SHALL** parse `<... when ...>` headers using contextual grammatical scoping (§0.3): splitting `>>` / `>>>` whenever closing open `<type-args>` or the enclosing `<...>` header in type positions (regardless of `(...)` depth), while disabling angle-bracket tracking and `>>` / `>>>` splitting inside `law-witness-args`.

### 2.2 Static Type-Match Grammar (`match 'T with`)

Extend `expr` with static type-parameter matching:

```fsgrammar
type-match-expr :=
    'match' type-scrutinee 'with' type-rules

type-scrutinee :=
    named-typar                                  -- e.g. match 'T with
    '(' named-typar ')'                          -- parenthesized single typar
    named-typar ( ',' named-typar )+             -- e.g. match 'T, 'U with
    '(' named-typar ( ',' named-typar )+ ')'     -- e.g. match ('T, 'U) with

type-rules :=
    '|'~opt type-rule ( '|' type-rule )*

type-rule :=
    type-pat type-guard~opt '->' expr

type-guard :=
    'when' static-pred-expr                      -- Tier 2 specialization-invariant static guard (§5.3)

type-pat :=
    type-pat-or

type-pat-or :=
    type-pat-tuple ( '|' type-pat-tuple )*       -- lowest precedence: disjunctive narrowing

type-pat-tuple :=
    type-pat-and ( ',' type-pat-and )*           -- comma tuple pattern for multi-typar scrutinee

type-pat-and :=
    type-pat-atom ( '&' type-pat-atom )*         -- highest precedence: conjunctive intersection (RFC 0002)

type-pat-atom :=
    '_'                                          -- complement wildcard (remaining uncovered region)
    type-pat-nominal                             -- nominal, named-typar, postfix array/option, tuple, struct tuple, or parenthesized type
    '(' type-pat ')'                             -- pattern-level grouping containing |, &, ,, or _ (e.g. ('A | 'B) & 'C)

type-pat-nominal :=
    type-pat-nom-elem ( '*' type-pat-nom-elem )* -- nominal or reference tuple type (e.g. 'U * string, int * ('Inst -> string))

type-pat-nom-elem :=
    type-pat-nom-base type-pat-postfix*          -- allows (int * string) array, ('Inst -> string) array, 'U[], struct (int * int) array

type-pat-nom-base :=
    long-ident ( '<' type-args '>' )~opt         -- named nominal or generic type (e.g. int, Option<string>)
    named-typar                                  -- constrained typar in scope (equation test 'T = 'A), or rigid outer typar inside constructed forms such as 'U array / 'U * int
    'struct' '(' type-pat-nom-elem ( '*' type-pat-nom-elem )+ ')' -- struct tuple type (e.g. struct ('U * int))
    '(' type ')'                                 -- parenthesized type, required for function types ('Inst -> string) and nested tuples

type-pat-postfix :=
    '[' ( ',' )* ']'                             -- array type suffix, e.g. int[], (int * string)[]
    long-ident                                   -- postfix generic constructor, e.g. string array, 'U option
```

**Lexical & Parser Rules (NORMATIVE):**
1. **Char Literal vs. Typar Priority:** In the lexer (`lexical-analysis.md`), valid character literals (`'a'`, `'\n'`, `'\u0041'`, `'\067'`) **SHALL** take lexical priority over `TK_TYPAR` (`'ident`). A `typar` token (`TK_TYPAR`) **SHALL NOT** begin a value expression.
2. **Single `&` Token:** The lexer **SHALL** emit a distinct `TK_AMP` token for standalone `&` (§0.1).
3. **Unambiguous LL(3) Separation from Value `match`:** `match` followed by `TK_TYPAR` (LL(2)) or `'(' TK_TYPAR` (LL(3)) **SHALL** parse unambiguously as `type-match-expr`; all other `match` expressions **SHALL** parse as value matches.
4. **Type-Grammar Parsing of Arm Patterns:** Inside `type-match-expr`, every arm pattern **SHALL** parse under `type-pat`. Lowercase nominal types (`int`, `float`, `string`, `bool`) parse as nominal types, not variable binders. Function types in pattern position **SHALL** be parenthesized (`| ('Inst -> string) -> body`). Inside `'(' ... ')'`, if `|`, `&`, `,`, or `_` appears outside any nested `<...>`, `[...]`, or `'(' type ')'` type argument (including doubly parenthesized groupings such as `(('A | 'B))`), the parenthesized form **SHALL** parse as pattern grouping `'(' type-pat ')'`; otherwise it **SHALL** parse as `'(' type ')'` and **MAY** take trailing `type-pat-postfix*` (such as `(int * string) array`).
5. **Tuple Scrutinee Arity:** If `type-scrutinee` has arity $k \ge 2$, every arm pattern (`type-pat-tuple` or `_`) **SHALL** have matching arity $k$; CCS **SHALL** reject any arity mismatch with **`CCS8511`**.
6. **Offside / Layout Rule for `|`:** A leading `|` at column `outerArmCol >= matchCol` starts a new `type-rule` except when the current rule has not yet seen `->` (and is not inside `when`), in which case `|` continues `type-pat-or` (supporting both inline `| int | float -> ...` and multi-line `| int\n| float -> ...`). If `when static-pred-expr` contains a nested `match`, the nested `match` **SHALL** be parenthesized (`when (match ...)`) or placed on a subsequent line at `innerMatchCol > outerArmCol >= matchCol`, with the outer `->` placed at column `< innerMatchCol` and subsequent outer `|` arms placed at `matchCol <= col < innerMatchCol` on a following line.

---

## 3. Static Semantics: Closed-Set Constraint Lattice (Tier 1)

### 3.1 Unary Closed Sets (RFC 0001)

Let $\mathcal{M}$ denote the set of admissible nominal member types (ground nominal types and non-colliding rigid-outer constructed types in the active scope, post alias expansion). A unary closed-set constraint `'T : S` assigns to `'T` a finite non-empty set $S \subseteq \mathcal{M}$.

1. **Satisfaction (`sat_decidable`):** A concrete instantiation $\tau$ satisfies `'T : S` iff $\tau \in \theta(S)$ under nominal type equality, where $\theta$ substitutes enclosing rigid outer parameters.
2. **Entailment (`entails_iff_sat`):** `'T : S_1` entails `'T : S_2` iff $\forall \rho \in \hat{R}_{\text{active}},\, \rho('T) \in \rho(S_2)$ (`call_through_entailment`, reducing to $S_1 \subseteq S_2$ when $S_1$ and $S_2$ have no constrained-typar dependencies).
3. **Unification / Meet (`meet_sat`, `meet_greatest`):** When `'T_1 : S_1` and `'T_2 : S_2` unify, their merged equivalence class receives the row-wise intersection $\rho(S_1) \cap \rho(S_2)$ over $\rho \in \hat{R}_{\text{active}}$ under nominal equality (treating unconstrained rigid outer parameters as rigid distinct symbols, so `Option<'U> ≠ Option<int>`):
   - For expression-position metavariables, if $\exists \rho \in \hat{R}_{\text{active}},\, \rho(S_1) \cap \rho(S_2) = \emptyset$, CCS **SHALL** fail at Tier 1 with **`CCS8502 [EmptyClosedSetIntersection]`** (`meet_empty`); in declaration-header position, conjoined constraints filter the joint space $\mathcal{I}$ per §3.2.2 and CCS **SHALL** emit **`CCS8502`** iff $\mathcal{I} = \emptyset$.
   - If $\bigcup_{\rho \in \hat{R}_{\text{active}}} (\rho(S_1) \cap \rho(S_2)) = \{\tau\}$ is a single constant type across all $\rho$, CCS **SHALL** collapse `'T` immediately to $\tau$ (`meet_singleton`).
   - Unifying `'T : S` with a concrete or constructed type $A$ succeeds iff $\forall \rho \in \hat{R}_{\text{active}},\, \rho(A) \in \rho(S)$ under nominal equality (treating unconstrained rigid outer parameters as rigid distinct symbols); otherwise CCS **SHALL** emit **`CCS8502`**.
4. **Uniform Operations Without `match 'T with` (`shared_operation`):** Outside a refining arm, any operation/witness used on a value of type `'T : S` **SHALL** have a valid witness at every instantiated member $\tau \in S_{\text{inst}} = \bigcup_{\rho \in \mathcal{I}_{\text{outer}}} \rho(S)$, checked at the definition site (`derived_satisfaction`, `check_complete`).
5. **Distinct Nominal Types:** Distinct nominal declarations (`int`, `bool`, `string`, user-defined records/structs/DUs such as `ButtonTag` vs `InputTag`) are distinct elements of $S$.

### 3.2 Relational Multi-Variable Constraints (RFC 0002)

A relational constraint `'T : (R_1 | ... | R_k)` where one or more $R_i$ is a constrained typar in the same declaration scope constrains `'T` to equal one of the instantiated types $R_i$.

1. **Declared-Only Rule (NORMATIVE):** Relational constraints **SHALL** be explicitly declared in a `<... when ...>` signature (or a constrained type abbreviation explicitly applied in a declaration header, §3.3.1) and **SHALL NOT** be synthesized by type inference (**`CCS8504 [RelationalConstraintMustBeDeclared]`**), preserving deterministic principal typing.
2. **Finite Instantiation Space (`PhgBitset`):** A declaration with coupled constrained parameters $\vec{\alpha}$ (forming an acyclic dependency DAG per §2.1.3) defines a finite instantiation space $\mathcal{I} \subseteq \prod_i S_i$ of all joint assignments satisfying every unary and relational constraint, represented in the PHG as a SIMD-padded `PhgBitset` mask (or factorized per-parameter `PhgBitset`s for independent parameters, §5.5). Across all coupled parameters $\vec{\alpha}$ in a relational cluster, every pair of member forms $M_1, M_2$ in their combined member universes **SHALL** satisfy outer-parametric invariance — for every $\rho \in \mathcal{I}_{\text{outer}}$ (ranging over all transitive DAG predecessors of $\vec{\alpha}$ per §2.1.3), either $\rho(M_1) = \rho(M_2)$ identically under all substitutions $\theta$ for unconstrained rigid outer parameters, or no such $\theta$ satisfies $\theta(\rho(M_1)) = \theta(\rho(M_2))$ (otherwise CCS **SHALL** reject with **`CCS8511`**). If $\mathcal{I} = \emptyset$, CCS **SHALL** reject the signature with **`CCS8502`**.

### 3.3 Constrained Type Abbreviations and Dimensional Identity Components

1. **Header-First Constrained Type Abbreviation Elaboration (NORMATIVE):**
   - CCS **SHALL** expand all type abbreviations prior to §2.1.3 non-unifiability/duplicate checking and nominal equality checks.
   - **No Cyclic Constraint Clauses:** A constrained type abbreviation **SHALL NOT** reference itself directly or mutually through its RHS or its `when` constraint clause (`type Bad<'T when 'T : (int | Bad<'T>)> = 'T`); CCS **SHALL** reject cyclic constraint abbreviations with **`CCS8511`**.
   - **Complete Scope of Constraint Promotion:** CCS **SHALL** expand constrained type abbreviations and promote their instantiated constraints `C[A_i/'T_i]` (including carried `with law-list` clauses) in **all** type-expression positions:
     - **Declaration headers (`let`, `val`, `prove`, `member`, `record`/`struct` fields, `DU` case payloads):** Expanded header-first across all parameter types, return types, field types, and payloads, promoting constraints onto the declaration's canonical `<... when ...>` set **before** checking parameter/field bodies, function bodies (`match 'T with`), explicit type applications, `CallableInterfaceDigest`, or signature conformance.
     - **Non-function `let` value annotations, expression type ascriptions `(e : T)`, and explicit type arguments (`f<...>`):** Expanded and checked immediately at the annotation/application site.
     - For each instantiated argument $A_i$ against each promoted constraint on `'T_i` — unary `'T_i : S [with L]` or relational `'T_i : (R_1 | ... | R_k)` (with instantiated right-hand sides $R'_j = R_j[A_m/'T_m]$) — if an unsolved inference metavariable `?u` occurs on **either** side of an instantiated relational constraint (as $A_i$ or within any $R'_j$), CCS **SHALL** reject with **`CCS8504`** (§3.2.1 declared-only rule); otherwise:
       - **Own-header typar (`'X` bound by the current declaration's header, in header position):** CCS **SHALL** intersect `'X`'s header constraint with $S$ via `meet` (§3.1.3, `CCS8502` on empty intersection), union $L$ into `'X`'s carried laws, and attach any instantiated relational constraints `'X : (R'_1 | ... | R'_k)` to the declaration's header constraint set (verifying $\mathcal{I} \neq \emptyset$, else `CCS8502`).
       - **Already-bound enclosing rigid typar (`'X` from an enclosing declaration, in a body, local `let` annotation, `(e : T)` ascription, explicit type argument, or nested declaration):** CCS **SHALL NOT** mutate `'X`'s enclosing header constraint; CCS **SHALL** instead verify row-wise entailment against `'X`'s active (possibly `match 'X with`-narrowed) constraint over the active reachable instantiation space $\hat{R}_{\text{active}}$ of enclosing constrained parameters — $\forall \rho \in \hat{R}_{\text{active}},\, \rho('X) \in \rho(S)$ for unary constraints, and $\forall \rho \in \hat{R}_{\text{active}},\, \rho('X) \in \{\rho(R'_1), \dots, \rho(R'_k)\}$ for relational constraints (`CCS8502` if `'X` is unconstrained or entailment fails) — and verify that $L$ holds at every $\rho('X)$ for $\rho \in \hat{R}_{\text{active}}$ (`CCS8510` on failure).
       - **Unsolved inference metavariable (`?u` in expression position):** For unary constraints, CCS **SHALL** intersect `?u` with $S$ via `meet` (`CCS8502` on empty intersection), subject to §4.3.1 strict untouchability (`CCS8505`), and attach carried laws $L$ to `?u` for discharge upon resolution (or verification on the generalized constraint set, `CCS8510` on failure); relational constraints involving `?u` on either side are rejected with **`CCS8504`** above.
       - **Non-typar type ($A_i$ concrete $\tau$ or constructed type such as `('Inst -> string)`, `Option<'U>`, or `Option<'A>`):** CCS **SHALL** verify unary nominal membership $\forall \rho \in \hat{R}_{\text{active}},\, \rho(A_i) \in \rho(S)$ (treating unconstrained rigid outer parameters as rigid distinct symbols), verify relational satisfaction $\forall \rho \in \hat{R}_{\text{active}},\, \rho(A_i) \in \{\rho(R'_1), \dots, \rho(R'_k)\}$ (`CCS8502` on failure), and discharge $L$ at every $\rho(A_i)$ immediately (`CCS8510` on failure).
   - **Inside `closed-member`:** Expanding a constrained type abbreviation inside a `closed-member` **SHALL NOT** attach or mutate constraints on an enclosing or same-header rigid outer parameter `'U`, and **SHALL** instead verify row-wise entailment over $\hat{R}_{\text{active}}$ against `'U`'s active (possibly `match 'U with`-narrowed) header/enclosing constraint ($\forall \rho \in \hat{R}_{\text{active}},\, \rho('U) \in \rho(S)$ and relational/law obligations at every $\rho('U)$: **`CCS8502`** if `'U` is unconstrained or entailment fails; **`CCS8510`** if carried laws fail; **`CCS8504`** if an instantiated relational constraint references an unsolved `?u`). Post-expansion bare unconstrained `'U` (and any bare `'U` not admissible as a `rel-member` in `rel-typar-members`) **SHALL** be rejected with **`CCS8511`**, whereas post-expansion bare constrained `'U` in the same declaration scope is classified as a `rel-member` subject to §2.1.3 and §3.2.2.
2. **Dimensional Identity Components (Measures, Memory Spaces, Regions):**
   - Units of measure, memory spaces (`Stack`/`Flash`/`Global`/`Arena`), and regions are dimensional identity components ([NTU Dimensional Architecture §7.2](ntu-dimensional-architecture.md#72-dimensional-type-identity)).
   - Until measure-parameter specialization (`RFC 0003`) is integrated into CCS specialization keys, all members of a closed set **SHALL** carry dimensionless (or identical rigid) measures and identical default memory space/region; violations (including concrete measured members such as `float<m> | int` or attempting to distinguish nominal types solely by measure, memory space, or region) **SHALL** be rejected with **`CCS8511`**.

### 3.4 Bidirectional Head-Directed Checking Against Closed Sets (NORMATIVE)

To check unannotated lambdas and polymorphic constructors against closed-set parameters (e.g. `disabled (fun c -> c.Locked)` where `disabled` takes `BoolAttr<'Inst, 'V>`):

1. **Return-First Expected-Type Propagation:** When checking a generic call `f a_1 ... a_n` against an expected result type `expectedTy`, CCS **SHALL** unify `expectedTy` with `f`'s declared return type *before* checking deferred unannotated lambda arguments (`NK_LAMBDA`), solving enclosing rigid outer parameters (`'Inst = Counter`) prior to checking the lambda body.
2. **Syntactic Head Filtering on `'V : S`:** When checking an unannotated lambda (`fun ...`), `None`, tuple literal, or constructed literal against an expected type `'V` carrying closed-set constraint $S$:
   - CCS **SHALL** filter $S$ to the subset $S_{\text{head}} \subseteq S$ whose outermost constructor matches the expression's syntactic head (`_ -> _` for `NK_LAMBDA`, `Option<_>` for `None`/`Some`, etc.).
   - If $|S_{\text{head}}| = 0$, CCS **SHALL** reject with **`CCS8502`**.
   - If $|S_{\text{head}}| = 1$ (say $\{M\}$), CCS **SHALL** check the expression bidirectionally against $M$ (pushing parameter types into `fun c -> ...`) and unify `'V = M`.
   - If $|S_{\text{head}}| > 1$, CCS **SHALL** require an explicit type annotation (**`CCS8506`**).

### 3.5 Recursion, First-Class Values, and Generalization

1. **Cross-Member Recursion vs. Polymorphic Recursion:**
   - CCS **SHALL** support finite cross-member recursion (e.g. `f<int>` calling `f<string>`) by memoizing `(tmpl, concreteArgs)` prior to body specialization and verifying `decreases` termination across the specialized call graph.
   - CCS **SHALL** reject type-growing polymorphic recursion (where a recursive call instantiates an unconstrained outer parameter `'U` to a strictly larger constructed type containing `'U`, e.g. `'U ↦ Option<'U>`) with **`CCS8513 [UnboundedPolymorphicRecursion]`**.
2. **Uninstantiated Escaping Closed-Set Function Values:** CCS **SHALL** reject passing or storing a closed-set-constrained function as a first-class value without resolving its closed-set type parameters (e.g. `let g = id` with unsolved `'V`) with **`CCS8506`**.
3. **Pure-Value Generalization & No Silent `TY_INT` Defaulting (Companion Amendment to `inference-constraint-solving.md`):**
   - CCS **SHALL NOT** silently default unsolved closed-set type parameters to `int`.
   - For a `let` binding whose RHS is pure with no escaping mutable storage (including `ReadOnly` array literals and pure constructor calls such as `Part.batch [| name "email"; disabled false |]`), CCS **SHALL** generalize all remaining free type parameters — both closed-set-constrained parameters (`'Tag : (ButtonTag | InputTag | SelectTag | TextareaTag)`) and remaining unconstrained phantom parameters (`'Inst`) — under the companion amendment to [Inference and Constraint Solving §Generalization](inference-constraint-solving.md) (§10.9).
   - If value restriction prevents generalization of a mutable binding leaving an unsolved closed-set typar, CCS **SHALL** reject with **`CCS8506`**.

---

## 4. Static Semantics: `match 'T with` Refinement, Coverage, and Gluing

### 4.1 Scrutinee Admissibility and Equation Reading (NORMATIVE)

1. **Constrained Scrutinee Requirement:** Every typar in `type-scrutinee` **SHALL** be in scope and carry a closed-set or relational constraint (including constraints promoted via §3.3.1); CCS **SHALL** reject an unconstrained or out-of-scope scrutinee typar unconditionally with **`CCS8512 [TypeMatchScrutineeNotConstrainedTypar]`**.
2. **Rigid-Outer Parametric Invariance & Pattern Restrictions:** Every arm pattern atom (post alias expansion) matching a scrutinee typar `'T_i` with active nominal universe $S_{'T_i}$ **SHALL** satisfy all of the following (otherwise CCS **SHALL** reject with **`CCS8511`**):
   - **Constrained Bare Typar:** Any bare `named-typar` atom `'A` **SHALL** be a closed-set- or relational-constrained typar in scope (and **SHALL NOT** be an unconstrained rigid outer parameter `'U`); moreover, every member form $C \in S_{'A}$ and every member form $M \in S_{'T_i}$ **SHALL** satisfy **outer-parametric invariance**: for every $\rho \in \mathcal{I}_{\text{outer}}$ (ranging over all constrained typars occurring directly in the pattern atom together with all transitive DAG predecessors of the involved parameters and pattern atoms per §2.1.3), either $\rho(C) = \rho(M)$ identically under all substitutions $\theta$ for unconstrained rigid outer parameters, or no such $\theta$ satisfies $\theta(\rho(C)) = \theta(\rho(M))$.
   - **Symmetric Non-Unifiability of Nominal/Constructed Atoms:** Every nominal or rigid-outer constructed pattern atom $C$ (e.g. `Option<int>`, `Option<'U>`, `('Inst -> string)`, `'U array`) and every member form $M \in S_{'T_i}$ **SHALL** satisfy the same outer-parametric invariance condition (symmetrically rejecting `| Option<int> ->` against `Option<'U>`, `| Option<'U> ->` against `Option<int>`, and `| Option<'V> ->` against `Option<'U>`).
   - **No Anonymous/SRTP Type Arguments:** Pattern atoms **SHALL NOT** contain anonymous `_` or SRTP `^ident` inside `<type-args>` or `'(' type ')'` (e.g. `| Option<_> ->`).
3. **Equation Reading (`equation_refines`, `checked_match_runs`):** At instantiation row $\rho \in \mathcal{I}$:
   - `| C ->` succeeds iff $\rho('T) = \rho(C)$.
   - `| 'A ->` succeeds iff $\rho('T) = \rho('A)$ (**equation reading**; implementations **SHALL NOT** use the set-membership reading, per `membership_binding_falsified`).
   - `| P_1 | P_2 ->` succeeds iff $P_1$ or $P_2$ succeeds; `| P_1 & P_2 ->` iff both succeed; `| _ ->` on every reaching $\rho$; tuple patterns componentwise.

### 4.2 Scoped Whole-Environment Refinement (Zero Value Re-Binding)

Given each arm's effective guarded domain $\hat{M}(r) \subseteq \hat{R}_{\text{in}}$ (§4.4), define the **uncovered incomparable overlap** $\Delta(r_1, r_2)$ for $r_1 < r_2$ with $\hat{M}(r_1) \parallel \hat{M}(r_2)$ (i.e. $\hat{M}(r_1) \not\subseteq \hat{M}(r_2)$ and $\hat{M}(r_2) \not\subseteq \hat{M}(r_1)$) and arm $r$'s **active guarded checking region** $\hat{R}_r \subseteq \hat{M}(r) \subseteq \hat{R}_{\text{in}}$ as:
$$\Delta(r_1, r_2) = (\hat{M}(r_1) \cap \hat{M}(r_2)) \setminus \Big(\bigcup_{i < r_1} \hat{M}(i) \cup \bigcup_{\substack{m < r_2 \\ \hat{M}(m) \subsetneq \hat{M}(r_2)}} \hat{M}(m)\Big)$$
$$\hat{R}_r^{\text{sel}} = \hat{M}(r) \setminus \bigcup_{i < r} \hat{M}(i), \qquad \Delta_{\text{incomp}}(r) = \bigcup_{\substack{r_1 < r \\ \hat{M}(r_1) \parallel \hat{M}(r)}} \Delta(r_1, r), \qquad \hat{R}_r = \hat{R}_r^{\text{sel}} \cup \Delta_{\text{incomp}}(r)$$
Entering arm $r$ with active guarded checking region $\hat{R}_r$ (and passing $\hat{R}_r$ unchanged as $\hat{R}_{\text{in}}$ to any nested `match` inside arm $r$):
1. CCS **SHALL** push a scoped local refinement frame for arm $r$ and pop it upon exit:
   - **Coupled Parameter Projection:** For **every** parameter `'X` in the coupled space of $\hat{R}_r$ (both each scrutinee `'T_i` and every coupled parameter `'A`, `'B`, ... — accounting for unguarded vs guarded prior arms, §5.3), narrow `'X`'s active constraint to its projection $S'_{'X} = \{\rho('X) \mid (\rho, \sigma) \in \hat{R}_r\}$ (`check_narrowing`), pushing local equation `'X = \tau` whenever $S'_{'X} = \{\tau\}$ is a singleton.
   - **Parameter & Constructed Equations:** For every pair of coupled parameters `'X`, `'Y` satisfying $\rho('X) = \rho('Y)$ across all $(\rho, \sigma) \in \hat{R}_r$ (including `| 'A ->`, conjunctive `| 'A & 'B ->`, and tuple patterns equating components), push local equation `'X = 'Y`; and for every coupled parameter `'X` and any dependent constructed form $C$ (such as `Option<'A>`, `('A -> string)`, or `'A * int`) occurring either in `'X`'s active universe or as a pattern atom of the current or an enclosing `match` (for example `| Option<'A> ->` against `'T : (Option<int> | Option<string>)`) satisfying $\rho('X) = \rho(C)$ across all $(\rho, \sigma) \in \hat{R}_r$, push local equation `'X = C`.
   - **Guard Path Conditions:** Arm $r$'s own guard $P_r(\rho, \sigma)$ holds across all of $\hat{R}_r$ (since $\hat{R}_r \subseteq \hat{M}(r)$). A prior guarded arm $r_i < r$ contributes $\neg P_{r_i}(\rho, \sigma)$ at a nominal row $\rho$ iff $\rho \in M(r_i)$ and $\hat{M}(r_i) \cap \hat{R}_r$ contains no element at row $\rho$ (which holds unconditionally for every strict-priority predecessor $\hat{M}(r_i) \subsetneq \hat{M}(r)$, and for an incomparable predecessor $\hat{M}(r_i) \parallel \hat{M}(r)$ only when $\hat{M}(r_i)$ is disjoint from **all** of $\Delta_{\text{incomp}}(r)$ at $\rho$, not merely when $\Delta(r_i, r) = \emptyset$). More generally, the exact path condition at any nominal row $\rho$ occurring in $\hat{R}_r$ is the defining predicate of $\hat{R}_r = \hat{R}_r^{\text{sel}} \cup \Delta_{\text{incomp}}(r)$ restricted to $\rho$. At the arm-wide frame level (across all rows of $\hat{R}_r$), CCS **SHALL** assume $\neg P_{r_i}$ unconditionally only when $\neg P_{r_i}$ holds for every $(\rho, \sigma) \in \hat{R}_r$ (for example, `| int when P -> fast | int -> fallback` assumes $\neg P$ across all of `fallback`, whereas `| int when P -> fast | int | float -> fallback` assumes $\neg P$ only row-conditionally at $\rho = \text{int}$ and not at $\rho = \text{float}$).
2. Every in-scope binding whose type mentions any refined parameter (`'T` or any coupled parameter narrowed or equated in the frame — parameters, `let`, `let mutable`, arrays, records/structs/DUs, closures, expected return type) reflects the pushed refinement transparently.
3. CCS **SHALL** type-check and verify arm $r$'s body at the definition site over $\hat{R}_r$ (simultaneously covering its priority-selected region $\hat{R}_r^{\text{sel}}$ and every uncovered incomparable overlap $\Delta_{\text{incomp}}(r)$ required for `npglued` reordering invariance, §4.4).

### 4.3 Strict OutsideIn(X) Touchability and Expected Result Type

1. **Strict Untouchability:** Every unification variable `?u` allocated *outside* a `match 'T with` expression is untouchable inside all arms of that match. CCS **SHALL** reject any attempt to unify an unsolved outer `?u` with any type (including ground types such as `int`) inside an arm with **`CCS8505 [UntouchableInferenceVarInTypeMatch]`**.
2. **Expected Result Type:**
   - If all arms produce the same concrete type $U$ independent of `'T`, CCS **SHALL** infer $U$ directly.
   - If arm result types depend on `'T`, an explicit expected/return type annotation **SHALL** be provided; otherwise CCS **SHALL** reject with **`CCS8506 [TypeMatchRequiresExpectedType]`**.

### 4.4 Exhaustiveness, Dead Arms, and Guard-Aware Priority-Kept Gluing (`npglued`)

For every `match 'T with` (including nested matches checked over their exact reachable region $\hat{R}_{\text{in}}$, inherited from the enclosing arm's $\hat{R}_r$ per §4.2 and `reach_is_where_the_arm_is_selected`), define each arm's **effective guarded domain** over static environments $\sigma$ as:
$$\hat{M}(r) = \{(\rho, \sigma) \in \hat{R}_{\text{in}} \mid \rho \in M(r) \land P_r(\rho, \sigma)\}$$
(where $P_r \equiv \text{true}$ for unguarded arms, so $\hat{M}(r)$ collapses to the nominal bitset mask $M(r) \cap R_{\text{in}}$ when no guards are present):

1. **Exhaustiveness (`coverage_total`):** Every $(\rho, \sigma) \in \hat{R}_{\text{in}}$ **SHALL** belong to $\bigcup_r \hat{M}(r)$; otherwise CCS **SHALL** reject with **`CCS8507 [NonExhaustiveTypeMatch]`**.
2. **Dead / Unreachable Arms (`nlive`):** Any arm $r$ for which $\hat{M}(r) \setminus \bigcup_{i < r} \hat{M}(i) = \emptyset$ **SHALL** be rejected as a compile-time error with **`CCS8508 [UnreachableTypeMatchArm]`**.
3. **Guard-Aware Priority-Kept Gluing (`npglued`, `priority_kept_body_means_the_same_reordered`):** For any two distinct arms $r_1$ written before $r_2$ whose nominal masks intersect ($M(r_1) \cap M(r_2) \cap R_{\text{in}} \neq \emptyset$):
   - **Disjoint ($\hat{M}(r_1) \cap \hat{M}(r_2) = \emptyset$):** Accepted (e.g. `| int when P -> a | int when not P -> b`).
   - **Strict Priority ($\hat{M}(r_1) \subsetneq \hat{M}(r_2)$):** CCS **SHALL** accept the overlap ($r_1$ takes priority — e.g. `| int when Platform.is64Bit -> fast64 | int -> fallback`).
   - **Misordered Shadowing ($\hat{M}(r_2) \subsetneq \hat{M}(r_1)$):** CCS **SHALL** reject with **`CCS8509 [AmbiguousOrMisorderedTypeMatchOverlap]`** (which also triggers `CCS8508` since $r_2$ is completely shadowed).
   - **Identical ($\hat{M}(r_1) = \hat{M}(r_2)$):** CCS **SHALL** reject $r_2$ with **`CCS8508`**.
   - **Incomparable Overlap ($\hat{M}(r_1) \not\subseteq \hat{M}(r_2)$ and $\hat{M}(r_2) \not\subseteq \hat{M}(r_1)$):** Let $\Delta = \Delta(r_1, r_2) = (\hat{M}(r_1) \cap \hat{M}(r_2)) \setminus \big(\bigcup_{i < r_1} \hat{M}(i) \cup \bigcup_{m < r_2,\; \hat{M}(m) \subsetneq \hat{M}(r_2)} \hat{M}(m)\big)$ denote the overlap not already covered prior to $r_1$ or preempted by a strict-priority predecessor of $r_2$ (§4.2). CCS **SHALL** accept iff $\Delta = \emptyset$ OR $r_1$ and $r_2$ agree on $\Delta$ via **Tier 1 structural identity** (or shared `| 'A | 'B ->`) OR **Tier 4 ProofKernel relational equivalence** (fail-closed on unsettled/refuted → **`CCS8509`**).

---

## 5. PHG, Coeffects, ProofKernel, Contracts, and Verification Tiers

### 5.1 PHG Node Identity & Coeffect Inheritance

1. **Single-Node Preservation:** `x: 'T` retains one PHG node across all arms (no re-binding alias).
2. **NTU Width & Range Inheritance:** Inside `| int -> ...`, `x` **SHALL** inherit its exact call-site justified range `[lo, hi]` and select target widths via [Width Inference](width-inference.md) without artificial widening.
3. **Per-Arm Tier 2 Coeffects & `AccessLattice`:** Escape analysis (`PLC_STACK` vs heap, interprocedural closure escape), ProofKernel bounds/contract obligations, and `AccessLattice` `used` bitmasks **SHALL** be aggregated strictly over the **surviving specialized arm** (not eliminated dead arms), preserving all explicit permission-conversion nodes (`CCS8020`–`CCS8022`).

### 5.2 Carried Laws, Library Theorems, and Erased Contracts (`Laws.v` — Tiers 2 & 3)

1. **In-Process ProofKernel Primary:** In compliance with [Erasable Contracts §7.3](erasable-contracts.md), CCS **SHALL** discharge all Tier 2/3/4 obligations via the **in-process zero-axiom ProofKernel** (with optional external SMT elision strictly per `obligation-elision-and-bootstrap.md` and `conformance.md §6.1`, without introducing solver axioms).
2. **Finite Per-Member Law Obligations (`obligations_exact`):** `'T : S with L_1, ..., L_k` generates $|S_{\text{inst}}| \times k$ obligations over the instantiated member set $S_{\text{inst}} = \bigcup_{\rho \in \mathcal{I}_{\text{outer}}} \rho(S)$ (which equals $S$ when $S$ has no constrained-typar dependencies, treating unconstrained rigid outer parameters as rigid distinct symbols), each split into Tier 1 type neutrality (`type_neutral_dec`) and Tier 2 semantic validity (`carries`) on each $\tau \in S_{\text{inst}}$. CCS **SHALL** fail closed with **`CCS8510 [ClosedSetLawObligationFailed]`** if any carried law obligation is refuted or unsettled.
3. **Monotone Transport (`law_narrowing`, `meet_carries`):** Discharged law evidence transports automatically to subsets and intersections under §3.1.2–§3.1.3.
4. **Tier 3 Library Theorems & `match 'T with` Inside Erased Contracts:** `match 'T with` **SHALL** be admissible inside all six erased contract forms (`require`, `ensure`, `prove`, `invariant`, `decreases`, `check`). Contract-level `match 'T with` reduces during specialization prior to per-member ProofKernel discharge, enabling member-dependent postconditions and finite Tier 3 `prove` theorems (`theorem_per_member`; refuted/unsettled `prove` theorems emit existing contract diagnostics **`CCS8482`/`CCS8483`**, while carried `with law-list` failures emit **`CCS8510`**).

### 5.3 Static Guarded Arms (`when` — Tier 2)

An arm `| T when P -> body` **MAY** attach a **specialization-invariant static predicate** `P` (over `PlatformPredicate`s, `let literal` constants, static type/const parameters, or a nested `match 'U with` over another constrained typar returning a static `bool`), checked with `'T` already refined to `T`:
- `P` **SHALL NOT** depend on runtime parameter values or call-site value ranges (use an ordinary value `if`/`match` inside the selected nominal arm instead, where ProofKernel dead-branch elision still applies). CCS **SHALL** reject impure or runtime-dependent `when` guards with **`CCS8503`**.
- **Row-Restricted Guard-Aware Remainder Tracking:** For each active nominal row $u \in R_{\text{in}}$, define its row-restricted input domain $\hat{R}_{\text{in}}|_u = \{\sigma \mid (u, \sigma) \in \hat{R}_{\text{in}}\}$ (instantiating typars to row $u$ and conditioning on row $u$'s enclosing path condition from $\hat{R}_{\text{in}}$, with $R_{\text{in}} = \{u \mid \hat{R}_{\text{in}}|_u \neq \emptyset\}$). When a guarded arm matches active bit $u \in R_{\text{in}}$ with static predicate $P$, CCS **SHALL NOT** clear bit $u$ from the uncovered remainder bitset `R_rem` unless $P$ is proved valid on $\hat{R}_{\text{in}}|_u$; instead, CCS **SHALL** accumulate per-member guard disjunction $G[u] \leftarrow G[u] \lor P$ and clear bit $u$ from `R_rem` only once the Tier 2 ProofKernel proves $G[u]$ valid on $\hat{R}_{\text{in}}|_u$.
- Per-row coverage ($\forall u \in R_{\text{in}},\, \bigvee_{i:\, u \in M(i)} P_i$ valid on $\hat{R}_{\text{in}}|_u$), dead-arm reachability (arm $j$ live iff $\exists u \in M(j) \cap R_{\text{in}}$ with $P_j \land \bigwedge_{i < j,\, u \in M(i)} \neg P_i$ satisfiable on $\hat{R}_{\text{in}}|_u$), overlap ($\hat{M}(i) \cap \hat{M}(j) \neq \emptyset$ iff $\exists u \in M(i) \cap M(j) \cap R_{\text{in}}$ with $P_i \land P_j$ satisfiable on $\hat{R}_{\text{in}}|_u$), and priority ($\hat{M}(i) \subseteq \hat{M}(j)$ iff $\forall u \in M(i) \cap R_{\text{in}}$, either $u \in M(j)$ with $P_i \implies P_j$ valid on $\hat{R}_{\text{in}}|_u$ or $u \notin M(j)$ with $\neg P_i$ valid on $\hat{R}_{\text{in}}|_u$; strictness $\hat{M}(i) \subsetneq \hat{M}(j)$ additionally requiring $\exists u \in M(j) \cap R_{\text{in}}$ where $P_j \land (\text{if } u \in M(i) \text{ then } \neg P_i \text{ else } \text{true})$ is satisfiable on $\hat{R}_{\text{in}}|_u$) **SHALL** be discharged at Tier 2 by the ProofKernel under §4.4, fail-closed (`CCS8507` / `CCS8508` / `CCS8509`).

### 5.4 Verification Tier Placement Summary

| Mechanism | Tier | Discharge |
|---|---|---|
| Unary membership, entailment, meet, rigid-outer non-unifiability | **Tier 1** | Vectorized `PhgBitset` operations (`phgBitsetAnd4`, `phgBitsetAndNot4`, `phgBitsetPopcount`, `phgBitsetAnyNonZero4`, `Bits.ctz`) & structural unification check |
| Equation-reading refinement, OutsideIn touchability, head-directed bidirectional check | **Tier 1** | Scoped local substitution & constructor head filter |
| Instantiation space, `nordered`, `nlive`, syntactic gluing, law `type_neutral` | **Tier 1** | Vectorized `PhgBitset` mask algebra (§5.5) & type equality |
| Per-member laws (`carries`), per-arm bounds/access/escape, static `when` guards | **Tier 2** | In-process ProofKernel (`QF_LIA`/`QF_LRA`/`QF_BV`) + PHG coeffects |
| Parameterized `prove` theorems over `'T : S` (`theorem_per_member`) | **Tier 3** | Finite per-member `PhgTheoremStore` instantiation (4-wide `Simd.matchEq4`) |
| Semantic arm-agreement gluing (`npglued`) & cross-arm parametricity | **Tier 4** | Relational equivalence proof (fail-closed) |

### 5.5 PHG Columnar SoA & Vectorized Bitset Representation (Zero Scalar Enumeration)

In accordance with [Program Hypergraph §7.4](program-hypergraph.md#74-vectorized-contract-theorem-and-bitset-side-stores) (`PHG001`–`PHG003`), implementations **SHALL NOT** materialize scalar per-row enumeration objects, AoS row tables, scalar enum discriminant structs, or scalar dense-scan loops for closed-set constraints or `match 'T with` analyses in the PHG:

1. **O(1) Closed-Set-Free Fast-Path Flag (`PHG_HAS_CLOSED_SETS`):** The PHG header **SHALL** carry an O(1) flag `PHG_HAS_CLOSED_SETS` (paralleling `PHG_HAS_CONTRACTS`, and tracked by a corresponding feature bit in the PHG binary index). When `PHG_HAS_CLOSED_SETS = 0`, closed-set saturation and `match 'T with` passes **SHALL** skip in O(1) with zero allocations.
2. **Immutable Published Side-Store (`PhgClosedSetStore`) vs. Ephemeral Scratch Buffers:**
   - **Published Immutable PHG (`PHG001`–`PHG003`):** Each distinct admissible member type in a compilation unit's closed-set universe **SHALL** be assigned a dense SoA universe index $u \in [0, U)$ in immutable columnar arrays (canonical fully-qualified type hash, rigid-outer parameter bitmap, arity, and structural fingerprint). Every declared unary constraint `'T : S` and settled relational space $\mathcal{I}$ **SHALL** be stored as an immutable SIMD-padded **`PhgBitset`** (`phgBitsetWords n % 4 = 0`, `phgBitsetWords n * 64 >= n`).
   - **Relational Hyperedges (Analysis-Time Only):** Relational multi-variable constraints `'T : (R_1 | ... | R_k)` **SHALL** be encoded as directed multi-source PHG hyperedges ($I_f = (\alpha_1, \dots, \alpha_k)$, target $t_f = 'T$). In compliance with [Program Hypergraph §8.11](program-hypergraph.md#8-normative-requirements-and-invariants), these hyperedges are strictly analysis-time relations and **SHALL NOT** be queried during Alex / MLIR / JSIR emission.
   - **Factorization of Independent Parameters:** In the published `PhgClosedSetStore`, constrained parameters uncoupled by any constraint dependency DAG edge (neither relational hyperedge nor dependent `closed-member` occurrence such as `Option<'A>`) **SHALL** remain stored as factorized per-parameter `PhgBitset`s rather than materializing a Cartesian bitset product. During `match 'T with` analysis, CCS **SHALL** form an ephemeral coupled `PhgBitset` product strictly over the minimal set of parameters coupled to that match — via constraint dependency DAG edges, joint tuple scrutinees (`match 'T, 'U with`), cross-typar arm patterns (`| 'A ->`, `| Option<'A> ->`, or nominal patterns matching a dependent member), or cross-typar static `when` guards — leaving all remaining independent parameters (such as phantom `'Tag` in `disabled<'Tag, 'Inst, 'V>`) factorized without Cartesian materialization. For coupled parameters $(S_1, \dots, S_k)$, row index $\rho$ maps via mixed-radix stride indexing within the declared resource budget (`CCS8514`).
   - **Ephemeral Scratch Bitsets (`EDITOR-PLAIN-SNAPSHOT`):** Working masks mutated during region checking (`R_rem`, `selected`, `scratch`, `overlap`) **SHALL** reside in ephemeral elaboration scratch buffers distinct from the immutable published PHG and **SHALL** be released at rest per [Program Hypergraph §5.2](program-hypergraph.md).
3. **Vectorized Set & Region Operations (Exact 2-Array In-Place Buffer Semantics):**
   All bulk bitset operations operate over 4-word (`256`-bit) aligned buffers (`wc = phgBitsetWords n`, `wc % 4 = 0`) using the canonical `PhgBitset` helpers (`phgBitsetTest`, `phgBitsetCopy dst src wc`, `phgBitsetOr4 dst src wc`, `phgBitsetAnd4 dst src wc`, `phgBitsetAndNot4 dst src wc`, `phgBitsetPopcount bits wc`, and whole-bitset `phgBitsetAnyNonZero4 bits wc` iterating 4-word blocks via `Simd.anyNonZero4`) with zero scalar dense scans:
   - **Membership (`sat`):** O(1) `phgBitsetTest mask u`.
   - **Entailment ($S_1 \subseteq S_2$):** `phgBitsetCopy scratch S_1 wc; phgBitsetAndNot4 scratch S_2 wc`; entails iff `phgBitsetAnyNonZero4 scratch wc = false`.
   - **Meet ($S_1 \cap S_2$):** `phgBitsetCopy dst S_1 wc; phgBitsetAnd4 dst S_2 wc`; empty iff `phgBitsetAnyNonZero4 dst wc = false` (`CCS8502`); singleton iff `phgBitsetPopcount dst wc = 1`, extracting the unique index by 4-word block skipping via `Simd.anyNonZero4` followed by `Bits.ctz`.
   - **Coverage (`coverage_total`, `CCS8507`):** Define each arm's guard-valid bitmask `M_valid(r)` as `M(r)` when arm $r$ is unguarded, or the subset of bits $u \in M(r) \cap R_{\text{in}}$ whose accumulated disjunction $G[u]$ (after updating $G[u] \leftarrow G[u] \lor P_r$) is proved valid on $\hat{R}_{\text{in}}|_u$ per §5.3 when guarded. Accumulate `phgBitsetOr4 covered M_valid(r) wc`; check `phgBitsetCopy scratch R_in wc; phgBitsetAndNot4 scratch covered wc; phgBitsetAnyNonZero4 scratch wc = false`.
   - **Dead Arms (`nlive`, `CCS8508`):** `phgBitsetCopy selected R_rem wc; phgBitsetAnd4 selected M(r) wc`; unreachable iff `phgBitsetAnyNonZero4 selected wc = false` OR (when arm $r$ is guarded or any active bit $u \in \text{selected}$ carries a prior guard $G[u] \not\equiv \text{false}$) $P_r \land \neg G[u]$ is unsatisfiable on $\hat{R}_{\text{in}}|_u$ — or unsettled, fail-closed per §5.3 — for every active bit $u \in \text{selected}$ (where $P_r \equiv \text{true}$ for unguarded arms). After checking reachability, update $G[u] \leftarrow G[u] \lor P_r$ on active bits of `selected` (for guarded arms) and clear newly covered bits via `phgBitsetAndNot4 R_rem M_valid(r) wc`.
   - **Overlap & Priority (`nordered`, `CCS8509`):** `phgBitsetCopy overlap M(r_1) wc; phgBitsetAnd4 overlap M(r_2) wc; phgBitsetAnd4 overlap R_in wc`, with strict nominal subset checks via `phgBitsetCopy` + `phgBitsetAndNot4` + `phgBitsetAnyNonZero4` combined with per-row Tier 2 guard checks on $\hat{R}_{\text{in}}|_u$ per §4.4 and §5.3 (for a guarded arm $r_1$, any active bit $u \in (M(r_1) \cap R_{\text{in}}) \setminus M(r_2)$ refutes $\hat{M}(r_1) \subseteq \hat{M}(r_2)$ iff $P_{r_1}$ is satisfiable — or unsettled, fail-closed — on $\hat{R}_{\text{in}}|_u$).
   - **Sparse Active-Bit Extraction:** Whenever specialization or per-member law discharge iterates over active bits in a bitset, implementations **SHALL** skip empty 4-word blocks via `Simd.anyNonZero4` and extract set bits strictly via `Bits.ctz` and `w <- w &&& (w - 1)` (never performing scalar dense loops over zero words/bits).
4. **Immutable SoA & Soft-Delete Preservation (`PHG001`–`PHG003`):** Eliminated dead `match 'T with` arms and unused specializations **SHALL** be excluded via the PHG `Reachable` bitset (soft-delete); implementations **SHALL NOT** physically compact or mutate live SoA arrays. Verified per-member law certificates **SHALL** be stored in the columnar `PhgTheoremStore` (`THM_STRIDE = 8`, queried via 4-wide `Simd.matchEq4` + `Bits.ctz`).

---

## 6. Erasure, Specialization, Signatures, and Incremental Caching

1. **Saturation Erasure (`specialization_preserves_meaning`, `nested_specialization_preserves_meaning`):** CCS **SHALL** reduce every `match 'T with` (to arbitrary nesting depth, in both value and contract positions) to its unique selected arm during saturation, and **SHALL NOT** emit any `NK_TYPE_MATCH` node to `Alex`, MLIR, LLVM, or JSIR.
2. **Specialization Keys, Factorized Checking, & Fail-Closed Capacity (NORMATIVE):**
   - Declared `<...>` parameter order (including phantom closed-set parameters such as `'Tag`) is authoritative for explicit type applications and specialization keys.
   - Specialization keys **SHALL** support arbitrary parameter arity (and **SHALL NOT** truncate to 3 type arguments).
   - Exceeding any specialization table, instantiation-space, or substitution-stack capacity **SHALL** fail closed with **`CCS8514 [ClosedSetResourceBudgetExceeded]`** and **SHALL NOT** return an unspecialized template function.
   - **Factorized Definition-Site Checking:** Definition-site verification **SHALL** iterate via sparse 4-wide `Simd.anyNonZero4` + `Bits.ctz` only over coupled or scrutinized closed-set components (independent unscrutinized phantom parameters such as `'Tag` in `disabled<'Tag, 'Inst, 'V>` require only constraint/witness checks, not Cartesian expansion across all tags), paired with rigid opaque witnesses for unconstrained outer parameters.
3. **Incremental Digests (`CLEFCAC1` / `program-hypergraph.md §5.1` / `conformance.md §6.1`):**
   - **`CallableInterfaceDigest`** **SHALL** mix canonical sorted **fully-qualified nominal type names** (or structural content hashes) for every declared closed-set constraint (after header-first abbreviation promotion, §3.3.1), relational hyperedge, and carried law ID, and **SHALL NOT** depend on mutable arena slot indices.
   - **`SemanticRealizationDigest`** **SHALL** include per-specialization `ValueRepresentation`, `PassBy`, and escape summaries for exported specialized callables.
   - **`CanonicalProofSupportDigest`** **SHALL** mix per-member carried-law and Tier 4 gluing witness hashes so unrelated changes preserve cached evidence (`evidence_survives_unrelated_change`).
4. **Signatures and Encapsulation (`namespace-and-module-signatures.md`):**
   - **Conformance (`CCS8460`):** A module implementing `val f<'T when 'T : S_sig with L_sig>` **SHALL** satisfy signature conformance iff its implementation admits every valid signature instantiation ($\mathcal{I}_{\text{sig}} \subseteq \mathcal{I}_{\text{impl}}$, reducing to contravariant widening $S_{\text{sig}} \subseteq S_{\text{impl}}$ for independent unary constraints) and discharges at least $L_{\text{sig}}$ across $S_{\text{sig,inst}}$. Constrained type abbreviations in a `signature` follow transparent type-abbreviation conformance.
   - **Abstract Type Opacity (`CCS8461`):** An abstract type `type Handle` exported by a sealed `signature ... end` has distinct nominal identity from all other types and **SHALL** remain opaque inside caller `| M.Handle ->` arms.
   - **Sealed-Module Specialization:** A sealed module **SHALL** eagerly specialize ground closed-set exported `val`s across its finite $\mathcal{I}$ behind the signature boundary without exposing private helpers (`CCS8460`). Exported `val`s carrying both closed-set parameters and unconstrained outer parameters (`'Inst`) **SHALL** preserve signature opacity without inlining private bodies across the boundary.

---

## 7. Interaction with Computation Expressions (Ranvier UI Pattern)

### 7.1 Companion Amendment to `computation-expressions.md §4.2, §4.5 & §6.3`

1. **5-Level Specificity Lattice:** Extend Clef's CE per-parameter specificity lattice from 4 levels to **5 levels** (after expanding constrained type abbreviations on builder parameters, §3.3.1):

| Score | Parameter / Argument Match | Admitted by `ceImplicitYield` (`>= 2`)? |
|---|---|---|
| **`4`** | Exact concrete NTU type match (`string` vs `string`) | Yes |
| **`3`** | Parametric constructor family (`Option<'A>` vs `Option<string>`) | Yes |
| **`2`** | Closed-set-constrained typar (`'Child : S`) where `argTy ∈ S` or head-directed check (§3.4) selects a unique member $M \in S$ | **Yes** |
| **`1`** | Unconstrained polymorphic typar (`'A`) | No (preserves `CCS8900`) |
| **`0`** | Incompatible (`argTy ∉ S` or mismatch; candidate eliminated) | No |

Total candidate score scales to `5 * (1 + sum_i paramScore) + directness`. Concrete overloads beat closed-set overloads; overlapping closed-set overloads at equal specificity **SHALL** fail closed with **`CCS8493`**.
2. **CE Expression Inference & Head-Directed Lambdas:** `CeElaborator`'s type inference **SHALL** recognize `NK_LAMBDA` (dispatching via §3.4 head-directed filtering against closed-set `YieldInto` parameters so unannotated `{ fun c -> Format.int (Signal.get c.Count) }` scores `2`) and `NK_TYPE_MATCH` (using its expected/inferred result type).
3. **Beta-Inlining Quarantine for Generic CE Operations (`computation-expressions.md §6.3`):** The CE elaborator **SHALL NOT** AST-beta-inline a generic builder operation prior to monomorphization when (a) its body contains `match 'T with` whose scrutinee `'T` is not already resolved at the call site (otherwise `'T` would escape its binder scope and trigger `CCS8512`), (b) its body forwards explicit `<...>` type arguments referencing its own type parameters to another generic callee, or (c) it is a non-continuation operation whose return annotation fixes concrete type arguments (such as `Return (x: 'T) : Result<'T, string>`); instead, it emits a direct generic call that CCS saturates and inlines during monomorphization (§6.1).

### 7.2 Reference Pure-NTU Ranvier Usage

```fsharp
// Reusable closed-set constraints expressed as standard constrained type abbreviations (zero new syntax!)
type FormControlTag<'T when 'T : (ButtonTag | InputTag | SelectTag | TextareaTag | FieldsetTag)> = 'T
type NamedTag<'T       when 'T : (ButtonTag | InputTag | SelectTag | TextareaTag | FormTag | MetaTag)> = 'T
type StrAttr<'Inst, 'V when 'V : (string | Option<string> | ('Inst -> string) | Signal<string>)> = 'V
type BoolAttr<'Inst, 'V when 'V : (bool | ('Inst -> bool) | Signal<bool>)> = 'V

let id<'Tag, 'Inst, 'V> (v: StrAttr<'Inst, 'V>) : Part<'Tag, 'Inst> =
    match 'V with
    | string            -> Part.staticAttr "id" v
    | Option<string>    -> Part.optionalAttr "id" v
    | ('Inst -> string) -> Part.readAttr "id" v
    | Signal<string>    -> Part.signalAttr "id" v

let disabled<'Tag, 'Inst, 'V> (v: BoolAttr<'Inst, 'V>) : Part<FormControlTag<'Tag>, 'Inst> =
    match 'V with
    | bool            -> Part.staticBool "disabled" v
    | ('Inst -> bool) -> Part.readBool "disabled" v
    | Signal<bool>    -> Part.signalBool "disabled" v

let name<'Tag, 'Inst, 'V> (v: StrAttr<'Inst, 'V>) : Part<NamedTag<'Tag>, 'Inst> =
    match 'V with
    | string            -> Part.staticAttr "name" v
    | Option<string>    -> Part.optionalAttr "name" v
    | ('Inst -> string) -> Part.readAttr "name" v
    | Signal<string>    -> Part.signalAttr "name" v

// Generalized via §3.5.3; header-first promotion of FormControlTag<'Tag> & NamedTag<'Tag> intersects `'Tag`
// via `meet_greatest` to (ButtonTag | InputTag | SelectTag | TextareaTag) and generalizes phantom `'Inst`.
let fieldAttrs = Part.batch [| name "email"; disabled false |]

module ElementBase : ceBuilder, ceFlatYield, ceImplicitYield =
    let YieldInto<'Child, 'Inst
        when 'Child : (TemplateView<'Inst> | VoidView<'Inst> | string | ('Inst -> string) | Signal<string>)>
        (acc: ElAcc<'Inst>) (child: 'Child) : unit =
        match 'Child with
        | TemplateView<'Inst> -> elAppendView acc child
        | VoidView<'Inst>     -> elAppendVoid acc child
        | string              -> elAppendStaticText acc child
        | ('Inst -> string)   -> elAppendDynText acc child
        | Signal<string>      -> elAppendSigText acc child
```

---

## 8. Provisional Diagnostic Code Table

| Code | Category | Trigger Condition |
|---|---|---|
| **`CCS8500`** | `LegacyRuntimeTypeTestForbidden` | Use of legacy `:?` pattern/expression or `:?>` downcast in native Clef. |
| **`CCS8501`** | `ClosedSetNotAType` | `(T_1 \| T_2)` used in a value-type position instead of a `when` constraint or `type-pat`. |
| **`CCS8502`** | `EmptyClosedSetIntersection` | Empty closed-set intersection (`meet_empty`), vacuous space $\mathcal{I}$, head-directed filter mismatch, or concrete/constructed type outside set. |
| **`CCS8503`** | `CoeffectNotObservableInTypeMatch` | `match 'T with` or `when` guard observes unobservable coeffects or runtime values. |
| **`CCS8504`** | `RelationalConstraintMustBeDeclared` | Inference would require synthesizing an undeclared relational constraint `'T : ('A \| 'B)`. |
| **`CCS8505`** | `UntouchableInferenceVarInTypeMatch` | Unsolved outer metavariable `?u` unified with any type inside a `match 'T with` arm. |
| **`CCS8506`** | `TypeMatchRequiresExpectedType` | Non-uniform arm result types lack expected type, ambiguous head-directed check, uninstantiated escaping closed-set function value, or value-restriction-blocked unsolved closed-set typar. |
| **`CCS8507`** | `NonExhaustiveTypeMatch` | Uncovered instantiation(s) or non-valid guard disjunction in reachable region $\hat{R}_{\text{in}}$. |
| **`CCS8508`** | `UnreachableTypeMatchArm` | Arm never selected by any $(\rho, \sigma) \in \hat{R}_{\text{in}}$ (`nlive`) or unsatisfiable guard given prior arms (compile-time error). |
| **`CCS8509`** | `AmbiguousOrMisorderedTypeMatchOverlap` | More specific guarded/nominal arm shadowed by general arm, or incomparable overlap lacking earlier coverage and valid Tier 1/Tier 4 gluing. |
| **`CCS8510`** | `ClosedSetLawObligationFailed` | Carried `with law-list` Tier 2 obligation refuted or unsettled for one or more members. |
| **`CCS8511`** | `InvalidClosedSetMember` | Self-referential member, cyclic `when` abbreviation, cyclic constraint dependency across type parameters, post-expansion duplicate member, unbound variable, colliding rigid-outer pair, bare unconstrained `'U`, measure/space/region violation, bare unconstrained typar or rigid-outer-colliding arm pattern, or tuple pattern arity mismatch. |
| **`CCS8512`** | `TypeMatchScrutineeNotConstrainedTypar` | `match 'T with` scrutinizes an unconstrained or out-of-scope typar. |
| **`CCS8513`** | `UnboundedPolymorphicRecursion` | Recursive call grows an outer type parameter across closed-set specializations without bound. |
| **`CCS8514`** | `ClosedSetResourceBudgetExceeded` | Declared instantiation-space, specialization-table, substitution-stack, or solver resource budget exceeded (fail-closed). |

---

## 9. Mechanization & Proof Traceability

| Normative Requirement | Backing Theorem Status |
|---|---|
| Unary satisfaction, entailment, meet, empty/singleton collapse (§3.1) | **Proved (0 axioms)** (`ClefSpec.Semantics.ClosedSetTypeConstraints.{cs_meet_comm,cs_meet_assoc,cs_meet_idem,cs_entails_refl,cs_entails_antisym,cs_entails_trans,cs_meet_entails_left,cs_meet_entails_right,cs_meet_glb,cs_empty_meet_rejected}`, wired into `SpecAudit.v`) |
| Contravariant signature narrowing & carried-law inclusion (§5.1, §6.4) | **Proved (0 axioms)** (`ClefSpec.Semantics.ClosedSetTypeConstraints.{cs_sig_widening_sound,cs_sig_widening_rejected_witness}`, `SpecAudit.v`) |
| Whole-environment refinement (`match 'T with`) & contract erasure (§4.2, §5.2) | **Proved (0 axioms)** (`ClefSpec.Semantics.ClosedSetTypeConstraints.match_typar_refines_env_sound`, `SpecAudit.v`) |
| Structural non-unifiability over $\mathcal{I}_{\text{outer}}$, rigid outer parameters & relational acyclicity (§2.1.3, §3.4) | **Proved (0 axioms)** (`ClefSpec.Semantics.ClosedSetTypeConstraints.{rigid_outer_non_unifiable_sound,outer_param_collision_cases,rel_self_cycle_rejected}`, `SpecAudit.v`) |
| Strict OutsideIn(X) touchability & bidirectional head filtering (§3.4, §4.3) | **Proved (0 axioms)** (`ClefSpec.Semantics.ClosedSetTypeConstraints.outsidein_closed_set_sound`, `SpecAudit.v`) |
| Vectorized 4-word `PhgBitset` closed-set / guard-aware equivalence (§4.4, §5.3, §5.5) | **Proved (0 axioms)** (`ClefSpec.Semantics.ClosedSetTypeConstraints.{phg_bitset_closed_set_equiv,phg_bitset_andnot_monotone}`, `SpecAudit.v`) |
| Static two-world guard tri-state logic, integer comparisons, depth fail-closed, exhaustiveness & `npglued` (§4.4, §5.3) | **Proved (0 axioms)** (`ClefSpec.Semantics.ClosedSetTypeConstraints.{guard_not_domain,guard_and_domain,guard_or_domain,guard_and_false_absorbs,guard_or_true_absorbs,guard_unsettled_propagates_not,guard_cmp_eq_fail_closed,guard_cmp_eq_exact,guard_depth_cap_fail_closed,world_consume_monotone,world_full_cover_exhaustive,npglued_mismatch_rejected}`, `SpecAudit.v`) |
| 5-level CE specificity lattice & beta-inlining quarantine (§7.1) | **Proved (0 axioms)** (`ClefSpec.Semantics.ClosedSetTypeConstraints.ce_closed_set_specificity_sound`, `SpecAudit.v`) |
| Witness token bounds, arbitrary-arity mono args, resource budgets & abbrev slot disjointness (§0.3, §5.2, §6.2) | **Proved (0 axioms)** (`ClefSpec.Semantics.ClosedSetTypeConstraints.{wit_tok_bounds_safe,mono_arity_gt3_bounds_safe,cs_tp_budget_exceeded_rejected,cs_abbrev_cyclic_flag_boolean}`, `SpecAudit.v`) |

---

## 10. Required Companion Spec Amendments (Upon Approval)

1. **`spec/types-and-type-constraints.md`:** Add §2.1 constraint productions; replace lines 14 & 793–809 permitting `:?`/`:?>` with `CCS8500`.
2. **`spec/expressions.md`:** Add `type-match-expr` (`match 'T with`) to expression grammar; update lines 283 & 602 from "4-level" to "5-level" CE specificity lattice.
3. **`spec/patterns.md`:** Remove `:? atomic-type` (lines 34–35, 53) and *"Conditionals on runtime types"* (line 82) from native decision trees; cross-reference `match 'T with`.
4. **`spec/lexical-analysis.md`:** Reserve `:?` / `:?>` solely for `CCS8500`; add standalone `&` (`TK_AMP`); codify `char`-over-`typar` priority for all character literals (`'a'`, `'\n'`, `'\u0041'`, `'\067'`).
5. **`spec/computation-expressions.md`:** Amend §4.2, §4.5, and §6.3 for the 5-level specificity lattice, abbreviation expansion before scoring, and `match 'T with` beta-inlining quarantine (§7.1).
6. **`spec/type-definitions.md`:** Amend lines 317–325 (dropped type variable rule on type abbreviations) to admit LHS type variables referenced in a `when` constraint clause, and forbid cyclic references through `when` clauses (§3.3.1).
7. **`spec/program-hypergraph.md`:** Add `PHG_HAS_CLOSED_SETS` (header slot + binary index feature flag), `PhgClosedSetStore`, `phgBitsetCopy`, `phgBitsetAndNot4`, and `phgBitsetAnyNonZero4` to §7.4.
8. **`spec/error-handling.md`:** Extend the documented CCS diagnostic range from `CCS8000–CCS8499` to `CCS8000–CCS8599`.
9. **`spec/inference-constraint-solving.md`:** Amend §Generalization (lines 502–520) for §3.5.3 pure-value generalization of closed-set-constrained and unconstrained phantom type parameters on pure expressions with no escaping mutable storage.
10. **`spec/intrinsics-cryptography-bits.md` (Optional Acceleration):** Add `Simd.andNot4` (`CK_SIMD_ANDNOT4`) alongside `Simd.and4` and `Simd.or4` for hardware-accelerated 4-wide bitset difference.
11. **`spec/Catalog.json`:** Register the new normative chapter entry so `SpecChecks.fs` (`checkCatalogParity`) passes CI.

---

## Appendix A. Informative Implementation Notes (Current `clef` Codebase)

*(Non-normative checklist for landing this specification in `C:\wk\ClefWorkspace\{clef,Fidelity.PHG}`):*
1. **`Lexer.clef`:** Add `TK_AMP` (standalone ASCII `38` after `&&&`/`&&`), add `TK_TYPAR`, and extend `isCharLit` to cover `\uXXXX` and `\ddd` escapes.
2. **`Parser.clef`:** Implement `pat '&' pat` (value patterns) and `type-pat` (§2.2); add `NK_DECL_ABBREV` in `parseTypeDecl` (`1457–1600`); replace `while curKind <> TK_GT` loops (`1328, 1354, 1407, 1490, 1626, 1932, 1976, 2028, 2056, 2109`) with contextual balanced `<...>` + `expectTypeGt` `>>`/`>>>` splitting in type positions (disabled inside `law-witness-args`).
3. **`Fidelity.PHG/src/{PhgIrContract,PhgStore}.clef`:** Add `phgBitsetCopy`, `phgBitsetAndNot4`, `phgBitsetAnyNonZero4`, `PHG_HAS_CLOSED_SETS = 30`, `FPHG4_FLAG_CLOSED_SETS`, and `PhgClosedSetStore` SoA columns.
4. **`TypeChecker.clef` & `ContractChecker.clef`:** Replace 3-arg `packMonoFnKey` / `packMonoTypeKey` and fail-open `mCnt >= 1024 || subTop > 28 -> tmplFi` (`2536–2537`) with arbitrary-arity keys + `CCS8514`; unify `expectedTy` with return type before deferred `NK_LAMBDA` args (`3778–3802`); preserve declared `<...>` typar order including phantoms; remove silent `TY_INT` defaulting (`3812`) for closed-set typars; replace `ContractChecker.clef:206–215` 64-bit `1 <<< NK_*` mask with a 2-word mask.
5. **`CeElaborator.clef`:** Update `ceParamScore`/`ceTyNodeScore` to 5-level scoring (expanding constrained abbreviations first), update `ceCanBetaInline` (`413–430`) to quarantine `match 'T with` bodies, and add `NK_LAMBDA` + `NK_TYPE_MATCH` support to `ceInferExprTy` (`1478–1608`).
