---
title: "User-Defined Computation Expressions"
weight: 205
category: Language
status: normative
---

> **Depends On**: [Expressions](expressions.md), [Patterns](patterns.md), [Namespaces and Modules](namespaces-and-modules.md), [Namespace and Module Signatures](namespace-and-module-signatures.md), [Error Handling](error-handling.md), [Native Type Mappings](native-type-mappings.md), [Program Hypergraph](program-hypergraph.md), [Fractional Permissions and Execution Lanes](fractional-permissions.md), [Erasable Contracts and Proof Obligations](erasable-contracts.md), [Delimited Continuation Representation](dcont-representation.md)

This chapter specifies Clef's Pure-NTU user-defined computation expression (CE) mechanism: builder declaration forms, named overload sets and type-directed specificity resolution, `ceExtends` derived builders, lexically scoped `ceExtension` plugins, `ceFlatYield` accumulator folding, typestate builders, hygienic AST beta-inlining and `Source`+`Bind` deforestation, ProofKernel contract/postcondition integration, fractional-permission `and!` checking, dual-target `ceAsync` and `ceSeq` lowering, and incremental LSP/cache interface digest semantics.

## 1. Scope and Architectural Boundary

1. **Compiler Mechanism vs. Library Builders (NORMATIVE):**
   The Clef compiler **SHALL** implement the general, zero-overhead computation expression elaboration and lowering mechanism specified in this chapter. The compiler **SHALL NOT** hardcode domain-specific monad builders (such as `result { }`, `option { }`, or UI builders); standard libraries and user packages define all builders in ordinary `.clef` modules or records using these mechanisms.
2. **Pure-NTU Discipline (NORMATIVE):**
   Computation expression builders **SHALL NOT** require object-oriented classes, virtual dispatch, GC-backed disposal interfaces, or native exceptions.
   - `try ... with` and `try ... finally` inside or outside computation expressions **SHALL** be rejected with **`CCS8300 [NoExceptionsInClef]`** ([Error Handling](error-handling.md)).
   - Deterministic resource teardown **SHALL** use `use` / `use!` (`Using`) backed by stack/region lifetimes and fractional-permission recombination.

## 2. Lexical and Syntactic Grammar

### 2.1 Computation Expression Tokens, Module Traits, and Operation Attributes

The lexer recognizes:

- **Bang keywords** (suffix `!` immediately adjacent to keyword with no intervening whitespace):
  `let!`, `do!`, `use!`, `match!`, `and!`, `while!`, `return!`, `yield!`
- **Plain CE keywords:**
  `use`, `return`, `yield`, and `try` (reserved solely to diagnose `CCS8300`)
- **Builder module traits** ([RFC 0008](../rfcs/rfc-0008-attribute-rationalization.md); comma-delimited `camelCase` traits after `:` in the module header, see [Namespaces and Modules, Module Traits](namespaces-and-modules.md#module-traits)):
  - `ceBuilder` — marks a module as a computation expression builder
  - `ceFlatYield` — activates flat accumulator yield folding (§6.1)
  - `ceImplicitYield` — opts a builder into type-directed implicit yielding of bare non-`unit` expressions (§4.5)
  - `ceAsync` — activates delimited async suspension lowering (§8.1)
  - `ceSeq` — activates pull-based sequence state-machine lowering (§8.2)
  - `ceExtends(Base1, Base2, ...)` — derives a builder from one or more base builder modules (§5.1)
  - `ceExtension(TargetBuilder)` — declares a lexically scoped extension plugin for `TargetBuilder` (§5.2)
  - `interpolatedHandler` — marks a module as a structured interpolated-string handler ([Expressions](expressions.md))

  The former bracketed forms (`[<CeBuilder>]`, `[<CeFlatYield>]`, `[<CeImplicitYield>]`, `[<CeAsync>]`, `[<CeSeq>]`, `[<CeExtends(...)>]`, `[<CeExtension(...)>]`, `[<InterpolatedHandler>]`) are rejected with `CCS0040 [RemovedAttribute]`; an unknown trait name is rejected with `CCS0041 [UnknownTrait]`.

  ```clef
  module ResultCe : ceBuilder, ceFlatYield, ceExtends(BaseCe) =
      let Return x = Ok x
      let Bind m f = match m with Ok v -> f v | Error e -> Error e

      [<CustomOperation("where")>]
      let whereOp acc pred = ...
  ```

- **Operation-level attributes** inside a builder or extension module (retained as attributes, supporting `;`-separated attribute lists inside `[< ... >]`):
    - `[<CeOp("OpName")>]` — registers a uniquely named function into the named overload set for canonical operation `OpName` (§4.1)
    - `[<CustomOperation("opName")>]` — registers a uniquely named function into the custom operation overload set `opName` (§4.1, §6)

### 2.2 Expression and Statement Grammar

```ebnf
ce-expr       ::= builder-expr '{' ce-body '}'
builder-expr  ::= mod-ident
                | mod-ident arg-expr
                | value-expr                     (* record / struct builder value *)

ce-body       ::= ce-stmt ( (';' | newline-at-block-col) ce-stmt )*
ce-pat        ::= ident | '_' | '(' (ident | '_') (',' (ident | '_'))+ ')'
ce-stmt       ::= 'let!' ce-pat '=' expr ( 'and!' ce-pat '=' expr )*
                | 'do!' expr
                | ('use' | 'use!') (ident | '_') '=' expr
                | 'match!' expr 'with' match-arm+
                | ('return' | 'return!') expr
                | ('yield' | 'yield!') expr
                | 'for' ident 'in' expr '..' expr 'do' ce-body
                | 'for' ident 'in' expr 'do' ce-body
                | 'while' expr 'do' ce-body
                | 'while!' expr 'do' ce-body     (* binds condition each iteration; accepts invariant/decreases *)
                | 'if' expr 'then' ce-body ('elif' expr 'then' ce-body)* ('else' ce-body)?
                | 'match' expr 'with' match-arm+
                | contract-stmt                  (* require | ensure | prove | check | invariant | decreases *)
                | custom-op-ident arg-expr*
                | core-stmt                      (* let, assignment, expression *)
```

Parenthesized type annotations `(expr : Type)` **SHALL** be accepted in expression position (including inside CE bodies, such as `let! _ = (None : Option<string>)`) and provide exact expected-type guidance to both type-directed overload resolution and the type checker.

### 2.3 LL(k) Brace Disambiguation (Record Literal vs. Computation Expression)

When an application prefix `builder-expr` is followed by `{` at the same line or indented beyond `minCol`:

1. If lookahead inside `{ ... }` matches a record literal (`{ ident = ... }`) or record copy-update (`{ baseExpr with ident = ... }` at nesting depth 0 before any CE keyword), `{ ... }` **SHALL** parse as an ordinary record expression (`NK_RECORD`) argument to `builder-expr`.
2. Otherwise, `{ ... }` **SHALL** parse as a computation expression (`NK_CE_EXPR`) preserving exact source token spans for every inner statement.

## 3. Builder Forms and Encapsulation

1. **Module Builder (`Mod { ... }`):**
   Any module declaring canonical CE operations (`Bind`, `Return`, `ReturnFrom`, `Yield`, `YieldFrom`, `Zero`, `Combine`, `Delay`, `Run`, `For`, `While`, `Using`, `Source`, `BindReturn`, `MergeSources`, `MergeSources3`, `Bind2`, `Bind2Return`, `Bind3`, `Bind3Return`, `Init`, `YieldInto`, `YieldFromInto`) or `[<CeOp>]` / `[<CustomOperation>]` functions may serve as a builder. Inside a computation expression, `while! cond do body` binds the monadic condition `cond` on each iteration via `Bind` and accepts `invariant`/`decreases` loop contracts in its preamble; `while!` is refused outside a computation expression.
2. **Parameterized Module Builder (`Mod stateArg { ... }`):**
   Passes `stateArg` as the initial context argument to `Init` and threads the resulting accumulator/state through `YieldInto`, `YieldFromInto`, `[<CustomOperation>]`, and `Run`.
3. **First-Class Record Builder (`recVal { ... }`):**
   A record value whose fields supply builder functions (`{ Bind = ...; Return = ... }`). When `recVal` is bound to a local immutable record literal within the enclosing function, the compiler **SHALL** resolve each field statically so transparent operations beta-inline with zero heap closure allocation; dynamic record parameters fall back to indirect field calls.
4. **Signature-Sealed Builders (`signature ... end` immediately preceding `module M : ceBuilder =`, or `module M : Sig, ceBuilder =`):**
   - The inline header form `module M : signature ... end =` is retired ([Namespace and Module Signatures](namespace-and-module-signatures.md#signature-placement-and-module-traits)).
   - Only `val` members exported by the signature are registered into `M`'s CE operation table; hidden helper functions remain inaccessible outside `M` (**`CCS8460 [SignatureConformance]`**).
   - Transparent beta-inlining **SHALL NOT** inline a signature-sealed module's body across its encapsulation boundary, guaranteeing that private helpers and abstract types (**`CCS8461 [AbstractTypeOpacity]`**) cannot leak into callers.
   - Algebraic laws declared via `prove` inside a builder module or signature are verified by the ProofKernel and retained in the module's proof dossier.

## 4. Named Overload Sets, Type-Directed Resolution, and Arity Dispatch

### 4.1 Canonical Names and `[<CeOp("...")>]`

Every function in a Clef module retains a unique symbol name. A public, non-erased function joins builder `M`'s settled operation table (`SYM_CE_OP_BASE`) by:

1. `[<CustomOperation("name")>]` — custom operation bucket `("name")` (supporting 0, 1, 2, or N arguments),
2. `[<CeOp("OpName")>]` — canonical operation bucket `OpName`, or
3. Canonical function name (`Bind`, `Return`, `Source`, `MergeSources`, `Bind3Return`, `YieldInto`, etc.) — corresponding canonical bucket.

### 4.2 Type-Directed Resolution and 5-Level Specificity Lattice

Unlike syntactic-first desugaring, Clef **SHALL** infer the operand's NTU type *prior* to selecting a builder operation overload. Both concrete functions and polymorphic generic template operations (`FN_FLAG_GENERIC_TMPL`, such as `Bind (m: Result<'A, 'E>) ...` or closed-set `YieldInto<'Child when 'Child : (...)>`) participate in type-directed dispatch under a strict 5-level specificity lattice (after expanding constrained type abbreviations on builder parameters, [Closed-Set Type Constraints and Static Type Matching §7.1](closed-set-type-constraints.md)):

1. **Per-Parameter Match Score:**
   - **Exact concrete NTU type match** (`paramTy = argTy`): score **`4`**
   - **Parametric type-constructor family match** (generic template parameter matching `Result<_, _>`, `Option<_>`, `_ array`, tuple, or function family): score **`3`**
   - **Closed-set-constrained type parameter** (`'Child : S` where `argTy ∈ S` or head-directed filtering selects a unique member $M \in S$): score **`2`**
   - **Unconstrained polymorphic type variable** (`'A`, `TY_TVAR_BASE`, or unknown): score **`1`**
   - **Incompatible type:** score **`0`** (candidate eliminated)
2. **Total Candidate Score:**
   `score(c) = 5 * (1 + sum_i paramScore(p_i, argTy_i)) + directness(c)`, where `directness(c) = 1` if `c` is declared directly on the builder or comes from an active `ceExtension`, and `0` if `c` is inherited via `ceExtends`.
3. **Fail-Closed Selection:**
   - If 0 candidates match, attempt unique `Source` lifting (§4.3); if still 0 matches, **SHALL** fail with **`CCS8490 [CeNoMatchingOverload]`**.
   - If two or more distinct functions tie for the maximum score, **SHALL** fail closed with **`CCS8493 [CeAmbiguousOverload]`**. The compiler **SHALL NOT** disambiguate ties by declaration order or `open` order.

### 4.3 Zero-Cost `Source` Lifting and Arity-Aware `and!` Dispatch

1. **`Source` Lifting:** When no direct overload matches operand type `T` for target operation `Op`, the elaborator searches `Source` overloads on the builder (and active extensions) accepting `T` (concrete or polymorphic generic template) whose return type `T'` uniquely matches an `Op` overload.
2. **Applicative `let! p_1 = e_1 and! ... and! p_k = e_k` Dispatch:**
   - When immediately followed by `return expr`:
     1. Exact-arity `Bind{k}Return` (`Bind2Return`, `Bind3Return`) if present and matching `(T_1, ..., T_k)`;
     2. Otherwise `MergeSources` (or `MergeSources{k}`) combined with `BindReturn` (if present) or `Bind`.
   - Otherwise: `Bind{k}` if present, else `MergeSources` + `Bind`.
   - For `ceAsync` builders, any k-way `and!` lowers directly to concurrent `Promise.all([e_1, ..., e_k])` (§8.1).

### 4.4 Control Flow and Mixed Operations Inside Monadic Computation Expressions

When an `if / elif / else` or `match` expression inside a monadic CE contains CE syntax (`let!`, `do!`, `use`/`use!`, `match!`, `return`/`return!`, `yield`/`yield!`, or registered `[<CustomOperation>]`s) in any branch:

1. Each branch body is elaborated recursively as a CE statement sequence.
2. For a single-armed `if cond then ce-body` without `else`, the omitted `else` branch synthesizes `Zero ()`.
3. When statements follow the `if` or `match` expression, the elaborator chains the result with the elaborated continuation via `Combine`:
   - If `Combine`'s second parameter has a function/thunk type (`unit -> ...`), the continuation is passed as a thunk (and directly beta-inlined when `Combine` is transparent).
   - Otherwise, `Combine` receives the two values directly.
4. **Mixing `let!`/`and!`, `yield`/`yield!`, and `[<CustomOperation>]`:** Inside a monadic/applicative builder, `yield`/`yield!` lowers to `Yield`/`YieldFrom` chained with the continuation via `Combine`, and `[<CustomOperation>]` supports both step-producing operations (`op(args...)`, arity `k`, chained via `Combine`) and continuation-wrapping operations (`op(cont, args...)`, arity `k + 1`). When a parameterized monadic builder (`Mod stateArg { ... }`) declares a 2-parameter `Run (stateArg, body)` or `Init stateArg`, `stateArg` is passed to `Run` or prepended via `Combine(Init stateArg, body)`.

### 4.5 Implicit Yield (`ceImplicitYield` and Built-in Comprehensions)

Built-in array comprehensions (`[ ... ]`) and sequence expressions (`seq { ... }`) allow both explicit `yield` and implicit yielding of bare element expressions without requiring any opt-in trait. For user-defined computation expression builders, implicit yielding of bare expressions is **opt-in** per builder module via `ceImplicitYield` (`MOD_FLAG_CE_IMPLICIT_YIELD = 64`):

1. **Strict Statement Precedence:** Inside a `ceImplicitYield` builder, statements are classified in exact order:
   1. Erased contracts (`require`, `ensure`, `prove`, `invariant`, `decreases`, `check`)
   2. Local bindings and mutations (`let`, `let!`, `and!`, `use`, `use!`, `<-`)
   3. Explicit CE keywords (`yield`, `yield!`, `return`, `return!`, `do!`, `match!`)
   4. Registered `[<CustomOperation>]` calls
   5. **Implicit `yield`:** Any remaining bare expression `e` whose inferred NTU type `T` is neither `unit` nor unknown, and which resolves against `YieldInto` (or a 2-argument `Yield` fallback under `ceFlatYield`) or `Yield` (under monadic/applicative builders) with per-parameter specificity score **`>= 2`** (exact concrete type, parametric constructor family, or closed-set-constrained parameter; an unconstrained `'T` wildcard **SHALL NOT** match implicitly). When a nested CE's `Run` or a bare helper function is a generic template (`FN_FLAG_GENERIC_TMPL`) whose declared return annotation resolves to a concrete nominal type (record, DU, or enum), the elaborator **SHALL** infer that concrete return type from the declaration's return annotation so nested CEs and generic helpers implicitly yield cleanly.
   6. Otherwise `e` remains an ordinary statement so `[<MustUse>]` (**`CCS8900`**) continues to diagnose accidentally discarded values.
2. **Fail-Closed Ambiguity:** If two or more `YieldInto`/`Yield` overloads tie at maximum specificity (`>= 2`) for `e`, elaboration **SHALL** fail closed with **`CCS8493 [CeAmbiguousOverload]`**.

## 5. Builder Extension Semantics

### 5.1 Derived Builders — `ceExtends(Base1, Base2, ...)`

1. **Flag Inheritance:** A derived builder inherits flavor flags (`MOD_FLAG_CE_FLAT_YIELD`, `MOD_FLAG_CE_ASYNC`, `MOD_FLAG_CE_SEQ`, `MOD_FLAG_CE_IMPLICIT_YIELD`) transitively from all listed base builders under a bounded fixed-point (guarding cyclic graphs from non-termination).
2. **Operation Inheritance and Override (Parent-Edge Graph Lookup):** `ceExtends` edges are stored in a dedicated builder parent-edge table (`SymRegion.CeExtendsBase`) and walked transitively (BFS) during overload resolution rather than eagerly duplicating every base operation row per derived builder.
   - An operation declared directly on the derived builder beats an inherited operation of identical type specificity via the `+1` directness tie-breaker (explicit override).
   - Two inherited operations from distinct bases (`Base1`, `Base2`) with equal type specificity tie and **SHALL** fail closed with **`CCS8493 [CeAmbiguousOverload]`** unless the derived builder defines an overriding operation.
   - Exceeding CE operation or parent-edge table capacity **SHALL** fail closed with **`CCS8514 [ClosedSetResourceBudgetExceeded]`** rather than silently dropping operations.
3. **Unresolved Base:** Referencing an unknown module in `ceExtends(...)` **SHALL** fail with **`CCS8492 [CeBuilderNotResolved]`**.

### 5.2 Scoped In-Place Extensions — `ceExtension(TargetBuilder)`

1. **Lexical and File-Bounded `open` Activation:** Operations declared in a `ceExtension(Target)` module `Ext` are visible inside `Target { ... }` at source byte offset `siteOff` **if and only if** an `open Ext` declaration precedes `siteOff` within the same lexical scope (`openOff < siteOff <= scopeEndOff`).
   - Top-level `open Ext` declarations **SHALL** be clamped to the start of the next top-level `module` header (`NK_DECL_MOD_HDR`) so multi-file `.fidproj` builds **NEVER** leak an `open` from one source file into another.
   - `open Ext` declarations inside a nested `module Inner = ...` **SHALL** be clamped to the end of `Inner` so nested opens **NEVER** leak into subsequent outer declarations.
2. **No Silent Shadowing:** Active extension operations carry the same directness rank (`+1`) as `Target`'s own operations. If two opened extensions (or an extension and `Target` itself) define equally specific operations for the same `(opKind, argTypes)`, resolution **SHALL** fail closed with **`CCS8493 [CeAmbiguousOverload]`**.
3. **Encapsulation Preservation:** An extension module resides outside `TargetBuilder`; if `TargetBuilder` is sealed by `signature ... end`, the extension **SHALL** be restricted to `TargetBuilder`'s public signature (`CCS8460` / `CCS8461`) and cannot weaken `TargetBuilder`'s contracts or proven laws.

## 6. Flat Accumulator Folding, Typestate Builders, and Zero-Cost Deforestation

### 6.1 `ceFlatYield` Accumulator Lowering

When a builder carries `ceFlatYield`:

- `Init(stateArg)` produces the stack/context accumulator `acc`.
- Every `yield e`, `yield! xs`, and `[<CustomOperation>]` (0-arg, 1-arg, or multi-arg) inside arbitrarily nested `for`, `while`, `if/elif/else`, and `let` blocks lowers directly to overloaded `YieldInto(acc, e)`, `YieldFromInto(acc, xs)`, and `customOp(acc, args...)` calls with **zero `Delay` thunks, zero `Combine` calls, and zero closures**.
- Continuation-capturing bindings (`let!`, `and!`, `do!`, `use`, `use!`, `match!`) are forbidden inside `ceFlatYield` to preserve stack-accumulator lifetime soundness and **SHALL** fail closed with **`CCS8491 [CeCustomOpInvalidContext]`**.
- `Run(acc)` (if declared) finalizes the result.

### 6.2 Pure State-Threading Typestate Builders

When a builder defines `Init` (and `[<CustomOperation>]`s) without `ceFlatYield` or `Bind`, the elaborator threads builder state functionally (`st_0 = Init()`, `st_{i+1} = op_i st_i arg_i`, `Run st_n`). Operations carrying `require` / `ensure` contracts preserve their direct calls so the ProofKernel verifies every state transition statically (**`CCS8482` / `CCS8483`** on invalid DSL operation order).

### 6.3 Hygienic Beta-Inlining, Direct Pattern Fusion, and `Source`+`Bind` Deforestation

1. **Transparency Criterion:** A builder operation `fi` (concrete or polymorphic generic template `FN_FLAG_GENERIC_TMPL`) is eligible for direct AST beta-inlining iff it is non-extern, non-recursive, non-erased, not owned by a `signature`-sealed module, contains no `require`/`ensure` contract clauses, contains no unresolved `match 'T with` whose scrutinee `'T` is not already resolved at the call site ([Closed-Set Type Constraints and Static Type Matching §7.1](closed-set-type-constraints.md)), does not forward explicit `<...>` type arguments referencing its own type parameters, is not a non-continuation generic operation whose return annotation fixes concrete type arguments (such as `Return (x: 'T) : Result<'T, string> = Ok x`, whose concrete `string` error type must be preserved), and introduces no free-variable capture collision with the continuation body.
2. **Deep Pattern Cloning, Direct Pattern Fusion, and Span Preservation:**
   - Every beta-inlined `match` arm **SHALL** deep-clone its pattern AST nodes (`ceClonePat`) so multiple polymorphic instantiations in the same CE (`Result<int, string>`, `Result<bool, string>`, `Result<int array, string>`) receive independent type slots.
   - When a transparent `Bind` arm has the canonical shape `| Ctor pv -> f pv` (and in `Source`+`Bind` fusion, `| SrcCtor ipv -> Ctor ipv`), the elaborator **SHALL** fuse the user's `let!` binder (`x`, `_`, or `(a, b)`) directly into the constructor pattern (`| Ctor x -> cont`, `| Ctor (a, b) -> cont`, `| SrcCtor x -> cont`), eliminating intermediate bindings, preventing JavaScript Temporal Dead Zone self-shadowing (`let [v, s] = v`), and guaranteeing zero capture of outer user variables sharing the builder's internal parameter names (`v`, `m`).
   - Single-parameter identity operations such as `ReturnFrom m = m` **SHALL** substitute the argument directly without hoisting an unannotated intermediate `let m = ...` binding, preserving the enclosing expected type across `return!` and anchoring diagnostics on the real source token span (never a phantom `1:1` span on synthetic block nodes).
3. **Identity `Delay`/`Run` Elimination:** Transparent `Delay f = f` paired with `Run f = f ()` beta-reduces directly to the elaborated body with zero closure allocation.
4. **Commuting-Conversion `Source`+`Bind` Deforestation:** When `Bind` is inlined over a `Source`-lifted `match` whose arms construct `Ok`/`Error`/`Some` values directly matched by `Bind`, the elaborator fuses `Bind`'s arms directly into `Source`'s arms under fail-closed hygiene verification, eliminating intermediate wrapper allocations.

## 7. ProofKernel Integration and Fractional Permissions

1. **First-Class Erased Contract Passthrough (NORMATIVE):**
   `require`, `ensure`, `prove`, `check`, `invariant`, and `decreases` appearing inside a CE body **SHALL** pass directly into the elaborated continuation block without being wrapped in `Combine` or `Zero`, and **SHALL** erase to zero runtime MLIR/JSIR operations.
2. **Path-Sensitive `Result`/`Option` Postcondition Discharge:**
   - The ProofKernel reduces constructor-applied `match` postconditions (`ensure (fun r -> match r with | Ok i -> P | Error _ -> true)`) statically at `Ok`/`Error`/`Some` return sites.
   - When a caller matches on a `Result`/`Option` returned by a contracted callee — including through beta-inlined `let! i = callee ...` — the ProofKernel projects the callee's matching arm predicate `P` into the caller's `Ok`/`Some` branch, enabling full static bounds and division-by-zero discharge across `let!`.
3. **Fractional Permissions on `and!` ([Fractional Permissions](fractional-permissions.md)):**
   Sibling arms of `let! p_1 = e_1 and! ... and! p_k = e_k` share outer bindings under split read permissions (`1 -> 1/k`).
   - Concurrent reads across sibling arms are permitted and recombine to full permission at the join point.
   - Writing (`<-`) to any outer variable, array, or record field also read or written by a sibling arm **SHALL** be rejected statically with **`CCS8470 [LinearInverseMultiplicityError]`**.

## 8. Dual-Target Delimited-Continuation Lowering

### 8.1 `ceAsync` Suspension Builders

- Single `let! x = e` (or tuple `let! (a, b) = e`) lowers to `Promise.await e`; `return e` lowers directly to `e` inside `[<JsAsync>]`; `return! e` lowers to `Promise.await e`.
- Multi-arm `let! a_1 = e_1 and! ... and! a_k = e_k` verifies fractional-permission disjointness (`CCS8470`) and lowers on JSIR to `await Promise.all([e_1, ..., e_k])` with arms launched concurrently followed by tuple destructuring.

### 8.2 `ceSeq` Pull State-Machine Builders

A `ceSeq` builder yielding inside `for i in lo .. hi do [if cond then] yield expr` lowers to a settled `NK_CE_SEQ_FOR` descriptor (`SYM_CE_SEQ_BASE`):

- **Native CPU / MCU:** Consumed by `for v in s do body` via a zero-heap stack-allocated frame (`memref.alloca` state/cursor/yield slots) driven by `scf.while` + `scf.index_switch` (`case 0` init, `case 1` step/filter/yield, `case 2` done) — zero `malloc`, zero heap closures.
- **JSIR:** Emits a native ES2022 generator `(function*() { ... yield expr; })()` (`jsir.function_expression` with `generator = true`, `jsir.yield_expression`) consumed via `.next()`.

## 9. Incremental Interface Digest and LSP Soundness

To preserve sound cross-project incremental invalidation in `clef-lsp` and `CLEFCAC1` build caches without spurious cache churn:

1. The compiler's project callable interface digest (`allIfaceDigest` / `clef.dossier.v1` `callableInterfaceDigest`) **SHALL** mix the semantic CE metadata of every module: builder flavor/extension flags (`MOD_FLAG_CE_*`), registered CE operation kinds (`SYM_CE_OP_BASE`), `[<CustomOperation>]` literal name bytes, and `ceExtension(Target)` edges (`SYM_CE_EXT_BASE`).
2. The digest **SHALL NOT** depend on source byte offsets, token positions, comments, or whitespace, ensuring body-only or comment edits preserve cache stability while any change to a builder attribute, `[<CeOp>]`, `[<CustomOperation>]`, `ceExtends`, or `ceExtension` immediately invalidates downstream dependents.

## 10. Diagnostic Code Table

| Code | Category | Trigger Condition |
|---|---|---|
| **`CCS8300`** | `NoExceptionsInClef` | Any `try ... with` / `try ... finally` expression (inside or outside a CE). |
| **`CCS8460`** | `SignatureConformance` | Caller or `ceExtension` accesses a private helper hidden by `signature ... end`. |
| **`CCS8461`** | `AbstractTypeOpacity` | External access to fields of an abstract type in a sealed builder module. |
| **`CCS8470`** | `LinearInverseMultiplicityError` | Write-vs-read/write conflict on a shared outer container across sibling `and!` arms. |
| **`CCS8482` / `CCS8483`** | `PreconditionRefuted` / `PreconditionUnsettled` | Violated typestate builder `require` precondition or unsettled contract inside a CE. |
| **`CCS8490`** | `CeNoMatchingOverload` | Builder (and active extensions) has no matching overload or `Source` lift for the inferred operand type. |
| **`CCS8491`** | `CeCustomOpInvalidContext` | Custom operation used outside a compatible builder context. |
| **`CCS8492`** | `CeBuilderNotResolved` | Builder expression (or `ceExtends` / `ceExtension` target) does not resolve to a valid module or record builder. |
| **`CCS8493`** | `CeAmbiguousOverload` | Two or more equally specific overloads match (same builder, diamond `ceExtends`, or colliding opened `ceExtension`s). |
| **`CCS8514`** | `ClosedSetResourceBudgetExceeded` | CE operation or `ceExtends` parent-edge table capacity exceeded (fail-closed; operations are never silently dropped). |
