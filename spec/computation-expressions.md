---
title: "User-Defined Computation Expressions"
weight: 205
category: Language
status: normative
---

A computation expression applies the operations of a builder to the
expressions in its body. [Expressions](expressions.md#computation-expressions)
gives the translation notation.

## 1. Scope and Architectural Boundary

The compiler shall apply the same elaboration and lowering rules to library
and user-defined builders. A builder is declared in an ordinary Clef module
or record. The compiler shall not provide a separate elaboration for a
particular builder such as `result` or `option`.

A builder shall not require classes, virtual dispatch, garbage-collected
disposal interfaces or native exceptions. The implementation shall reject
`try ... with` and `try ... finally` both inside and outside a computation
expression with [`CCS8300`](error-handling.md). Deterministic resource
release shall use `use` or `use!` through `Using`, subject to stack or
region lifetimes and [fractional permission](fractional-permissions.md)
recombination.

## 2. Lexical and Syntactic Grammar

### 2.1 Computation Expression Tokens, Module Traits, and Operation Attributes

The lexer shall recognize the following keywords.

| Form | Keywords |
|---|---|
| A keyword followed immediately by `!` | `let!`, `do!`, `use!`, `match!`, `and!`, `while!`, `return!`, `yield!` |
| A keyword without a suffix | `use`, `return`, `yield`, `try` |

`try` is reserved for diagnosing `CCS8300`. White space between a keyword
and `!` prevents recognition of the suffixed keyword.

The following [module traits](namespaces-and-modules.md#module-traits)
occupy a comma-separated list after `:` in the module header.

  - `ceBuilder` — marks a module as a computation expression builder
  - `ceFlatYield` — activates flat accumulator yield folding (§6.1)
  - `ceImplicitYield` — opts a builder into type-directed implicit yielding of bare non-`unit` expressions (§4.5)
  - `ceAsync` — activates delimited async suspension lowering (§8.1)
  - `ceSeq` — activates pull-based sequence state-machine lowering (§8.2)
  - `ceExtends(Base1, Base2, ...)` — derives a builder from one or more base builder modules (§5.1)
  - `ceExtension(TargetBuilder)` — declares a lexically scoped extension plugin for `TargetBuilder` (§5.2)
  - `interpolatedHandler` — marks a module as a structured interpolated-string handler ([Expressions](expressions.md))

  The bracketed forms (`[<CeBuilder>]`, `[<CeFlatYield>]`, `[<CeImplicitYield>]`, `[<CeAsync>]`, `[<CeSeq>]`, `[<CeExtends(...)>]`, `[<CeExtension(...)>]`, `[<InterpolatedHandler>]`) are rejected with `CLEF6003 [RemovedAttribute]` (`CCS0040`). An unknown trait name is rejected with `CLEF3012 [UnknownTrait]` (`CCS0041`).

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

Parenthesized type annotations `(expr : Type)` shall be accepted in expression position (including inside CE bodies, such as `let! _ = (None : Option<string>)`) and provide exact expected-type guidance to both type-directed overload resolution and the type checker.

### 2.3 LL(k) Brace Disambiguation (Record Literal vs. Computation Expression)

When an application prefix `builder-expr` is followed by `{` at the same line or indented beyond `minCol`:

1. If lookahead inside `{ ... }` matches a record literal (`{ ident = ... }`) or record copy-update (`{ baseExpr with ident = ... }` at nesting depth 0 before any CE keyword), `{ ... }` shall parse as an ordinary record expression (`NK_RECORD`) argument to `builder-expr`.
2. Otherwise, `{ ... }` shall parse as a computation expression (`NK_CE_EXPR`) preserving exact source token spans for every inner statement.

## 3. Builder Forms and Encapsulation

The implementation shall recognize three builder forms.

- A **module builder** (`Mod { ... }`) declares canonical operations or
  functions marked with `[<CeOp>]` or `[<CustomOperation>]`. The canonical
  names are `Bind`, `Return`, `ReturnFrom`, `Yield`, `YieldFrom`, `Zero`,
  `Combine`, `Delay`, `Run`, `For`, `While`, `Using`, `Source`, `BindReturn`,
  `MergeSources`, `MergeSources3`, `Bind2`, `Bind2Return`, `Bind3`,
  `Bind3Return`, `Init`, `YieldInto` and `YieldFromInto`.
- A **parameterized module builder** (`Mod stateArg { ... }`) passes
  `stateArg` as initial context to `Init` and threads the resulting state
  through `YieldInto`, `YieldFromInto`, `[<CustomOperation>]` and `Run`.
- A **record builder** (`recVal { ... }`) supplies operations in fields
  such as `Bind` and `Return`. For a local immutable record literal bound
  in the enclosing function, the implementation shall resolve each field
  statically and beta-inline transparent operations without heap closure
  allocation. A dynamic record parameter uses indirect field calls.

Inside a computation expression, `while! cond do body` binds `cond` via
`Bind` on each iteration. Its preamble may include `invariant` and `decreases`.
The implementation shall reject `while!` outside a computation expression.

A [signature-sealed builder](namespace-and-module-signatures.md#signature-placement-and-module-traits)
has a preceding `signature ... end` and a header such as `module M : ceBuilder =`,
or a named signature such as `module M : Sig, ceBuilder =`. The implementation
shall reject the header form `module M : signature ... end =`. It shall
register only exported `val` declarations in the operation table and keep
private helpers inaccessible outside `M` (`CLEF6012 [SignatureConformance]`).
Transparent beta-inlining shall not cross the signature boundary or expose
an abstract type's representation (`CCS8461 [AbstractTypeOpacity]`).
The implementation shall verify laws declared with `prove` in the builder or
its signature and retain them in the module's proof dossier.

## 4. Named Overload Sets, Type-Directed Resolution, and Arity Dispatch

### 4.1 Canonical Names and `[<CeOp("...")>]`

Every function in a Clef module retains a unique symbol name. A public, non-erased function joins builder `M`'s settled operation table (`SYM_CE_OP_BASE`) by:

1. `[<CustomOperation("name")>]` — custom operation bucket `("name")` (supporting 0, 1, 2, or N arguments),
2. `[<CeOp("OpName")>]` — canonical operation bucket `OpName`, or
3. Canonical function name (`Bind`, `Return`, `Source`, `MergeSources`, `Bind3Return`, `YieldInto`, etc.) — corresponding canonical bucket.

### 4.2 Type-Directed Resolution and 5-Level Specificity Lattice

The compiler shall infer the NTU type of each operand before resolving
an overload. Both concrete and generic operations (`FN_FLAG_GENERIC_TMPL`)
participate in resolution. The compiler shall first expand any
[constrained type abbreviations](closed-set-type-constraints.md) on
builder parameters.

| Match between parameter and operand | Score |
|---|---|
| Same concrete NTU type | 4 |
| Matching type constructor family, including `Result<_, _>`, `Option<_>`, `_ array`, tuple and function families | 3 |
| A closed set containing the operand type, or a unique member selected by head-directed checking | 2 |
| Unconstrained type variable (`'A` or `TY_TVAR_BASE`) or unknown type | 1 |
| Incompatible types | 0 |

A zero score for any parameter shall eliminate the candidate. For each
remaining candidate `c`, the compiler shall calculate the total score

`score(c) = 5 * (1 + sum_i paramScore(p_i, argTy_i)) + directness(c)`

where `directness(c)` is 1 for an operation declared on the builder or
supplied by an active `ceExtension`, and 0 for an operation inherited
through `ceExtends`.

The compiler shall select the candidate with the greatest score. If two
or more distinct functions share the greatest score, it shall report
`CCS8493` (`CeAmbiguousOverload`). Declaration order and `open` order
shall not resolve a tie. If there is no candidate, the compiler shall
attempt unique `Source` lifting (§4.3). If no match results, it shall
report `CCS8490` (`CeNoMatchingOverload`).

### 4.3 Zero-Cost `Source` Lifting and Arity-Aware `and!` Dispatch

1. **`Source` Lifting:** When no direct overload matches operand type `T` for target operation `Op`, the elaborator searches `Source` overloads on the builder (and active extensions) accepting `T` (concrete or polymorphic generic template) whose return type `T'` uniquely matches an `Op` overload.
2. **Applicative `let! p_1 = e_1 and! ... and! p_k = e_k` Dispatch:**
   - When immediately followed by `return expr`:
     1. Exact-arity `Bind{k}Return` (`Bind2Return`, `Bind3Return`) if present and matching `(T_1, ..., T_k)`;
     2. Otherwise `MergeSources` (or `MergeSources{k}`) combined with `BindReturn` (if present) or `Bind`.
   - Otherwise: `Bind{k}` if present, else `MergeSources` + `Bind`.
   - On the JavaScript Substrate, a `ceAsync` builder lowers each k-way `and!` to concurrent `Promise.all([e_1, ..., e_k])` (§8.1).

### 4.4 Control Flow and Mixed Operations Inside Monadic Computation Expressions

When an `if / elif / else` or `match` expression inside a monadic CE contains CE syntax (`let!`, `do!`, `use`/`use!`, `match!`, `return`/`return!`, `yield`/`yield!`, or registered `[<CustomOperation>]`s) in any branch:

1. Each branch body is elaborated recursively as a CE statement sequence.
2. For a single-armed `if cond then ce-body` without `else`, the omitted `else` branch synthesizes `Zero ()`.
3. When statements follow the `if` or `match` expression, the elaborator chains the result with the elaborated continuation via `Combine`:
   - If `Combine`'s second parameter has a function/thunk type (`unit -> ...`), the continuation is passed as a thunk (and directly beta-inlined when `Combine` is transparent).
   - Otherwise, `Combine` receives the two values directly.
4. **Mixing `let!`/`and!`, `yield`/`yield!`, and `[<CustomOperation>]`:** Inside a monadic/applicative builder, `yield`/`yield!` lowers to `Yield`/`YieldFrom` chained with the continuation via `Combine`, and `[<CustomOperation>]` supports both step-producing operations (`op(args...)`, arity `k`, chained via `Combine`) and continuation-wrapping operations (`op(cont, args...)`, arity `k + 1`). When a parameterized monadic builder (`Mod stateArg { ... }`) declares a 2-parameter `Run (stateArg, body)` or `Init stateArg`, `stateArg` is passed to `Run` or prepended via `Combine(Init stateArg, body)`.

### 4.5 Implicit Yield (`ceImplicitYield` and Built-in Comprehensions)

Built-in array comprehensions (`[ ... ]`) and sequence expressions (`seq { ... }`) allow both explicit `yield` and implicit yielding of bare element expressions. A user-defined builder shall enable implicit yielding only if its module declares or inherits `ceImplicitYield`.

1. **Statement precedence.** The elaborator shall classify statements in a `ceImplicitYield` builder in the following order.
   1. Erased contracts (`require`, `ensure`, `prove`, `invariant`, `decreases`, `check`)
   2. Local bindings and mutations (`let`, `let!`, `and!`, `use`, `use!`, `<-`)
   3. Explicit CE keywords (`yield`, `yield!`, `return`, `return!`, `do!`, `match!`)
   4. Registered `[<CustomOperation>]` calls
   5. **Implicit `yield`.** A remaining bare expression `e` is eligible if its inferred NTU type `T` is known and differs from `unit`. For `ceFlatYield`, the elaborator shall resolve `e` against `YieldInto`, then against two-argument `Yield` if no `YieldInto` matches. For monadic and applicative builders it shall resolve `e` against `Yield`. Each parameter shall have specificity `>= 2` (§4.2). An exact concrete type, a parametric constructor family or a closed-set-constrained parameter qualifies. An unconstrained `'T` wildcard does not. For a generic nested computation expression's `Run` or a generic helper, the elaborator shall infer the declared return type when the annotation resolves to a concrete record, discriminated union or enumeration.
   6. Otherwise `e` remains an ordinary statement subject to `[<MustUse>]` (`CCS8900`).
2. **Ambiguity.** If two or more qualifying `YieldInto` or `Yield` overloads tie at maximum specificity for `e`, the elaborator shall report `CCS8493 [CeAmbiguousOverload]` and reject the expression.

## 5. Builder Extension Semantics

### 5.1 Derived Builders — `ceExtends(Base1, Base2, ...)`

1. **Trait inheritance.** A derived builder inherits `ceFlatYield`, `ceAsync`, `ceSeq` and `ceImplicitYield` transitively from all listed bases. The implementation shall compute the bounded fixed point of inheritance, including for cyclic graphs.
2. **Operation inheritance and override.** Overload resolution shall follow the `ceExtends` parent edges transitively in breadth-first order.
   - A directly declared operation takes precedence over an inherited operation of identical type specificity by the `+1` directness rule (§4.2).
   - Two inherited operations from distinct bases (`Base1`, `Base2`) with equal type specificity tie and shall fail closed with **`CCS8493 [CeAmbiguousOverload]`** unless the derived builder defines an overriding operation.
   - If the number of operations or parent edges exceeds the corresponding implementation-defined capacity ([Conformance §6.1](conformance.md#61-verification-evidence-and-composition)), the implementation shall report `CCS8514 [ClosedSetResourceBudgetExceeded]`. It shall not discard operations.
3. **Unresolved Base:** Referencing an unknown module in `ceExtends(...)` shall fail with **`CCS8492 [CeBuilderNotResolved]`**.

NOTE  The reference implementation stores parent edges in `SymRegion.CeExtendsBase`. It represents the four traits by `MOD_FLAG_CE_FLAT_YIELD`, `MOD_FLAG_CE_ASYNC`, `MOD_FLAG_CE_SEQ` and `MOD_FLAG_CE_IMPLICIT_YIELD = 64`, respectively.

### 5.2 Scoped In-Place Extensions — `ceExtension(TargetBuilder)`

1. **Lexical and File-Bounded `open` Activation:** Operations declared in a `ceExtension(Target)` module `Ext` are visible inside `Target { ... }` at source byte offset `siteOff` **if and only if** an `open Ext` declaration precedes `siteOff` within the same lexical scope (`openOff < siteOff <= scopeEndOff`).
   - The scope of a top-level `open Ext` shall end at the next top-level `module` header or the end of the source file, whichever occurs first. It shall not extend into another file of the same `.fidproj` project.
   - The scope of `open Ext` inside `module Inner = ...` shall end at the end of `Inner` and shall not extend to subsequent outer declarations.
2. **No Silent Shadowing:** Active extension operations carry the same directness rank (`+1`) as `Target`'s own operations. If two opened extensions (or an extension and `Target` itself) define equally specific operations for the same `(opKind, argTypes)`, resolution shall fail closed with **`CCS8493 [CeAmbiguousOverload]`**.
3. **Encapsulation.** An extension module is external to `TargetBuilder`. If `TargetBuilder` is sealed by `signature ... end`, the extension shall use only the public signature (`CLEF6012` / `CCS8461`). It shall not weaken `TargetBuilder`'s contracts or proven laws.

NOTE  In the reference implementation, `NK_DECL_MOD_HDR` denotes a module header.

## 6. Flat Accumulator Folding, Typestate Builders, and Zero-Cost Deforestation

### 6.1 `ceFlatYield` Accumulator Lowering

When a builder carries `ceFlatYield`:

- `Init(stateArg)` produces the stack/context accumulator `acc`.
- Every `yield e`, `yield! xs`, and `[<CustomOperation>]` (0-arg, 1-arg, or multi-arg) inside arbitrarily nested `for`, `while`, `if/elif/else`, and `let` blocks lowers directly to overloaded `YieldInto(acc, e)`, `YieldFromInto(acc, xs)`, and `customOp(acc, args...)` calls with **zero `Delay` thunks, zero `Combine` calls, and zero closures**.
- Continuation-capturing bindings (`let!`, `and!`, `do!`, `use`, `use!`, `match!`) are forbidden inside `ceFlatYield` to preserve stack-accumulator lifetime soundness and shall fail closed with **`CCS8491 [CeCustomOpInvalidContext]`**.
- `Run(acc)` (if declared) finalizes the result.

### 6.2 Pure State-Threading Typestate Builders

When a builder defines `Init` (and `[<CustomOperation>]`s) without `ceFlatYield` or `Bind`, the elaborator threads builder state functionally (`st_0 = Init()`, `st_{i+1} = op_i st_i arg_i`, `Run st_n`). For an operation with a `require` or `ensure` contract, the elaborator shall retain the direct call. The implementation shall verify each state transition statically and report `CCS8482` or `CCS8483` for an invalid operation order.

### 6.3 Hygienic Beta-Inlining, Direct Pattern Fusion, and `Source`+`Bind` Deforestation

1. A concrete or generic builder operation is
   eligible for direct beta-inlining of its syntax tree if and only if
   all of the following conditions hold.
   * The operation is non-recursive and is neither external nor erased.
   * Its module is not sealed by a `signature`.
   * It has no `require` or `ensure` clause.
   * Each type parameter scrutinized by `match 'T with` is resolved at the
     call site.
   * It forwards no explicit type argument that refers to one of its own
     type parameters.
   * For a generic operation other than a continuation, the return
     annotation fixes no concrete type argument.
   * Substitution does not capture a free variable in the continuation.

   **EXAMPLE**  In `Return (x: 'T) : Result<'T, string> = Ok x`, the
   return annotation fixes the error type to `string`. The elaborator
   retains the generic call until specialization.

2. **Deep Pattern Cloning, Direct Pattern Fusion, and Span Preservation.** The following rules apply when a call is beta-inlined.
   - Each instantiation of a `match` arm shall have an independent copy of its pattern with independent type slots.
   - For a transparent `Bind` arm of the form `| Ctor pv -> f pv`, the elaborator shall fuse the `let!` binder (`x`, `_` or `(a, b)`) directly into the constructor pattern. The same rule applies to `| SrcCtor ipv -> Ctor ipv` in `Source`+`Bind` fusion. The resulting arm (`| Ctor x -> cont`, `| Ctor (a, b) -> cont` or `| SrcCtor x -> cont`) shall introduce no intermediate binding and shall not capture an outer variable.
   - A single-parameter identity operation such as `ReturnFrom m = m` shall substitute the argument directly, without an intermediate `let m = ...` binding. Substitution shall preserve the enclosing expected type across `return!`. Diagnostics shall identify the source token span of the expression.

   **EXAMPLE**  The patterns in `Result<int, string>`, `Result<bool, string>` and `Result<int array, string>` instantiations have separate type slots. On the JavaScript Substrate, direct pattern fusion avoids a self-reference such as `let [v, s] = v` in the temporal dead zone when a builder parameter and an outer variable share a name.

   **NOTE**  The reference implementation marks generic templates with `FN_FLAG_GENERIC_TMPL` and copies patterns with `ceClonePat`.
3. **Identity `Delay`/`Run` Elimination:** Transparent `Delay f = f` paired with `Run f = f ()` beta-reduces directly to the elaborated body with zero closure allocation.
4. **Commuting-Conversion `Source`+`Bind` Deforestation:** When `Bind` is inlined over a `Source`-lifted `match` whose arms construct `Ok`/`Error`/`Some` values directly matched by `Bind`, the elaborator fuses `Bind`'s arms directly into `Source`'s arms under fail-closed hygiene verification, eliminating intermediate wrapper allocations.

## 7. ProofKernel Integration and Fractional Permissions

1. **First-Class Erased Contract Passthrough:**
   `require`, `ensure`, `prove`, `check`, `invariant`, and `decreases` appearing inside a CE body shall pass directly into the elaborated continuation block without being wrapped in `Combine` or `Zero`, and shall erase to zero runtime MLIR/JSIR operations.
2. **Path-Sensitive `Result`/`Option` Postcondition Discharge:**
   - The implementation shall reduce constructor-applied `match` postconditions (`ensure (fun r -> match r with | Ok i -> P | Error _ -> true)`) statically at `Ok`/`Error`/`Some` return sites.
   - When a caller matches on a `Result`/`Option` returned by a contracted callee — including through beta-inlined `let! i = callee ...` — the implementation shall project the callee's matching arm predicate `P` into the caller's `Ok`/`Some` branch for static verification of bounds and divisors across `let!`.
3. **Fractional Permissions on `and!` ([Fractional Permissions](fractional-permissions.md)):**
   Sibling arms of `let! p_1 = e_1 and! ... and! p_k = e_k` share outer bindings under split read permissions ($\pi \mapsto \pi/k$, with $\pi = 1$ at top level).
   - Concurrent reads across sibling arms are permitted and recombine to the parent share $\pi$ at the join point, restoring exclusive `ReadWrite` permission only when $\pi = 1$.
   - Writing (`<-`) to any outer variable, array, or record field also read or written by a sibling arm shall be rejected statically with **`CCS8470 [LinearInverseMultiplicityError]`**.

NOTE  In the reference implementation, the ProofKernel verifies builder laws, state transitions and postconditions.

NOTE  [Computation expressions as delimited continuations](/docs/design/language/standing-art-clef-metaprogramming/#computation-expressions-as-delimited-continuations)
illustrates a monadic `Bind` expansion.

## 8. Dual-Target Delimited-Continuation Lowering

### 8.1 `ceAsync` Suspension Builders

Each multi-arm `let! a_1 = e_1 and! ... and! a_k = e_k` shall satisfy the fractional-permission conditions of §7 (`CCS8470`). On native targets, the implementation shall represent suspension points in accordance with [the suspension recipe](dcont-representation.md#2-the-suspension-recipe).

The following rules apply to the JavaScript Substrate profile.

- A single `let! x = e` or tuple `let! (a, b) = e` lowers to `Promise.await e`. Inside `[<JsAsync>]`, `return e` lowers directly to `e` and `return! e` lowers to `Promise.await e`.
- A multi-arm binding lowers to `await Promise.all([e_1, ..., e_k])`. The arms launch concurrently and the result is destructured as a tuple.

### 8.2 `ceSeq` Pull State-Machine Builders

A `ceSeq` builder yielding inside `for i in lo .. hi do [if cond then] yield expr` shall lower to a pull state machine.

- **Native CPU / MCU.** A consuming `for v in s do body` uses a stack-allocated frame (`memref.alloca` state, cursor and yield slots) driven by `scf.while` and `scf.index_switch`. Case 0 initializes the state, case 1 steps, filters and yields, and case 2 terminates. Consumption shall allocate no heap storage or heap closures.
- **JavaScript Substrate profile.** The JSIR realization uses an ES2022 generator `(function*() { ... yield expr; })()` (`jsir.function_expression` with `generator = true` and `jsir.yield_expression`) consumed via `.next()`.

NOTE  The reference implementation represents the state machine by a settled `NK_CE_SEQ_FOR` descriptor (`SYM_CE_SEQ_BASE`).

## 9. Incremental Interface Digest and LSP Soundness

The compiler shall include the following information for each module in
the project callable interface digest (`callableInterfaceDigest` in `clef.dossier.v1`).

* Builder and extension flags
* Registered operation kinds
* Literal name bytes of each `[<CustomOperation>]`
* Extension edges (`ceExtension(Target)`)

The digest shall exclude source byte offsets, token positions, comments and
white space. A change to a builder attribute, `[<CeOp>]`, `[<CustomOperation>]`,
`ceExtends` or `ceExtension` shall invalidate dependent entries in the
language server and compiler caches. A change confined to a body or comment
that preserves the interface shall leave the digest unchanged.

NOTE  The reference implementation uses `allIfaceDigest`, `MOD_FLAG_CE_*`, `SYM_CE_OP_BASE` and `SYM_CE_EXT_BASE` for the digest, flags, operation kinds and extension edges, respectively. The caches are `clef-lsp` and `CLEFCAC1`.

## 10. Diagnostic Code Table

| Code | Category | Trigger Condition |
|---|---|---|
| **`CCS8300`** | `NoExceptionsInClef` | Any `try ... with` / `try ... finally` expression (inside or outside a CE). |
| **`CLEF6012`** (`CCS8460`) | `SignatureConformance` | Caller or `ceExtension` accesses a private helper hidden by `signature ... end`. |
| **`CCS8461`** | `AbstractTypeOpacity` | External access to fields of an abstract type in a sealed builder module. |
| **`CCS8470`** | `LinearInverseMultiplicityError` | Write-vs-read/write conflict on a shared outer container across sibling `and!` arms. |
| **`CCS8482` / `CCS8483`** | `PreconditionRefuted` / `PreconditionUnsettled` | Violated typestate builder `require` precondition or unsettled contract inside a CE. |
| **`CCS8490`** | `CeNoMatchingOverload` | Builder (and active extensions) has no matching overload or `Source` lift for the inferred operand type. |
| **`CCS8491`** | `CeCustomOpInvalidContext` | Custom operation used outside a compatible builder context. |
| **`CCS8492`** | `CeBuilderNotResolved` | Builder expression (or `ceExtends` / `ceExtension` target) does not resolve to a valid module or record builder. |
| **`CCS8493`** | `CeAmbiguousOverload` | Two or more equally specific overloads match (same builder, diamond `ceExtends`, or colliding opened `ceExtension`s). |
| **`CCS8514`** | `ClosedSetResourceBudgetExceeded` | CE operation or `ceExtends` parent-edge table capacity exceeded (fail-closed; operations are never silently dropped). |
