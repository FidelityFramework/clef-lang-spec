# Clause 8: Modules — Contract Matrix

> Live compiler contract matrix rendered from `spine/` (91 entries, latest Set 0238) · [Normative Spec](../spec/08-modules.md) · [Diagnostics Catalog](../spec/diagnostics-catalog.md)

How declarations are grouped across files, imported, sealed, and given visibility.

## 8.1 Module definitions and imports (`sec.modules.definitions`)

### Grammar
```ebnf
access := 'public' | 'internal' | 'private'
trait-list := ( ident | 'struct' ) ( ',' ( ident | 'struct' ) )*
attr-list := '[<' long-ident expr? ( ';' long-ident expr? )* '>]'
field-decl := 'mutable'? ident? ident ':' type ( 'with' ident '(' expr ')' )?
union-case-decl := ident ( 'of' ( ident ':' )? type ( '*' ( ident ':' )? type )* )?
enum-case-decl := ident '=' expr
member-defn := attr-list* 'static'? 'member' access? ident typar-defns? atomic-pat* ( ':' type )? '=' expr
type-body := type | '{' field-decl ( ';' field-decl )* ';'? '}' | '|'? union-case-decl ( '|' union-case-decl )* | '|'? enum-case-decl ( '|' enum-case-decl )*
type-defn := attr-list* 'type' access? ident typar-defns? ( ':' trait-list )? '=' type-body ( 'with' member-defn+ )? | 'type' long-ident 'with' member-defn+
val-decl := attr-list* 'val' access? ident typar-defns? ':' type
sig-elem := val-decl | 'type' ident typar-defns? ( ':' trait-list )? ( '=' type-body )? | dimension-defn | measure-defn | 'module' ident ':' sig-body
sig-body := 'signature' sig-elem* 'end' | long-ident type-args?
module-elem := 'open' long-ident | 'let' 'rec'? access? let-binding ( 'and' let-binding )* | 'do' expr | val-decl | type-defn ( 'and' type-defn )* | dimension-defn | measure-defn | 'signature' ident typar-defns? '=' sig-elem* 'end' | sig-body? 'module' access? ident ( ':' ( long-ident type-args? ( ',' trait-list )? | trait-list ) )? '=' module-elem* ( 'and' ident '=' module-elem* )* | 'module' ident '=' long-ident | 'prove' 'rec'? let-binding | 'require' expr | 'invariant' expr
comp-unit := ( 'module' long-ident ( ':' trait-list )? )? module-elem*
domain-decl := basis-defn | frame-defn | algebra-defn | axis-defn
full-sig-elem := sig-elem | domain-decl | 'prove' ident ':' expr
full-module-elem := module-elem | domain-decl
```

### Vocabulary

| Anchor | Set | Term | Key | Definition |
|---|---:|---|---|---|
| [[8.1.2/1]](../spec/08-modules.md#term.module) | 0160 | **module** | `term.module` | A named collection of declarations (values, functions, types, dimensions, measures, contracts, and nested modules), declared at the top of a source file as `module A.B.C` or nested as `module M = ...`. |
| [[8.1.3/1]](../spec/08-modules.md#term.module.import) | 0160 | **import declaration** | `term.module.import` | A declaration `open M` inside a module that brings the accessible names of `M` into unqualified scope. |
| [[8.1.4/1]](../spec/08-modules.md#term.module.abbreviation) | 0160 | **module abbreviation** | `term.module.abbreviation` | A local private alias `module G = A.B` inside a module that names another module without re-exporting it. |
| [[8.1.5/1]](../spec/08-modules.md#term.module-trait) | 0160 | **module trait** | `term.module-trait` | A `camelCase` name written after `:` in the header of a module stating a property of that module. |
| [[8.1.6/1]](../spec/08-modules.md#term.module-trait.require-qualified-access) | 0160 | **requireQualifiedAccess module trait** | `term.module-trait.require-qualified-access` | The module trait `requireQualifiedAccess`, forbidding import declarations (`open`) targeting that module. |
| [[8.1.7/1]](../spec/08-modules.md#term.module-trait.ce-builder) | 0164 | **ceBuilder module trait** | `term.module-trait.ce-builder` | The module trait `ceBuilder`, marking a module as a builder for computation expressions. |
| [[8.1.8/1]](../spec/08-modules.md#term.module-trait.ce-implicit-yield) | 0164 | **ceImplicitYield module trait** | `term.module-trait.ce-implicit-yield` | The module trait `ceImplicitYield`, opting a computation expression builder into implicit yielding of bare non-`unit` expressions. |
| [[8.1.9/1]](../spec/08-modules.md#term.module-trait.interpolated-handler) | 0182 | **interpolatedHandler module trait** | `term.module-trait.interpolated-handler` | The module trait `interpolatedHandler`, marking a module as a structured template builder (`Init`, `AppendLiteral`, `AppendHole`, `Run`) for target-typed interpolated strings. |

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[8.1.2/2]](../spec/08-modules.md#rule.module.strict-file-order) | 0160 | `rule.module.strict-file-order` | implementation | **SHALL** | — | The implementation SHALL check source files in the strict order listed by the project and check declarations top-to-bottom within each file, placing only earlier declarations (and declarations joined by `and`) in scope. |
| [[8.1.2/3]](../spec/08-modules.md#rule.module.and-mutual) | 0160 | `rule.module.and-mutual` | implementation | **SHALL** | — | Where sibling modules are joined by `and` (`module A = ... and B = ...`), the implementation SHALL place those modules in mutual scope within each other's bodies. |
| [[8.1.2/4]](../spec/08-modules.md#rule.module.open-across-files) | 0160 | `rule.module.open-across-files` | implementation | **SHALL** | — | Where a later source file names the same module path as an earlier source file, the implementation SHALL merge its contributions into that module environment in file order. |
| [[8.1.2/5]](../spec/08-modules.md#rule.module.no-duplicate-declaration) | 0160 | `rule.module.no-duplicate-declaration` | program | **SHALL NOT** | [`CLEF6006`](../spec/diagnostics-catalog.md#CLEF6006) | A program SHALL NOT define two values, functions, type definitions, or nested modules with the same name in one module path. |
| [[8.1.3/2]](../spec/08-modules.md#rule.module.open.imports) | 0160 | `rule.module.open.imports` | implementation | **SHALL** | — | Where an import declaration `open M` appears in a module, the implementation SHALL bring the accessible declarations of `M` into unqualified scope from that point onward within the enclosing module. |
| [[8.1.6/2]](../spec/08-modules.md#rule.module.require-qualified-access.no-open) | 0160 | `rule.module.require-qualified-access.no-open` | program | **SHALL NOT** | [`CLEF6008`](../spec/diagnostics-catalog.md#CLEF6008) | A program SHALL NOT write an import declaration `open M` naming a module that carries the requireQualifiedAccess module trait. |
| [[8.1.4/2]](../spec/08-modules.md#rule.module.abbreviation.local-alias) | 0160 | `rule.module.abbreviation.local-alias` | implementation | **SHALL** | — | Where a module abbreviation `module G = M` appears in a module, the implementation SHALL bind `G` as a local private alias for `M` visible only inside that enclosing module from that point onward. |
| [[8.1.2/6]](../spec/08-modules.md#rule.module.dimension-and-measure-placement) | 0160 | `rule.module.dimension-and-measure-placement` | program | **SHALL NOT** | [`CLEF6007`](../spec/diagnostics-catalog.md#CLEF6007) | A program SHALL NOT write a dimension definition or measure definition outside module-level or signature declaration position. |
| [[8.1.10/1]](../spec/08-modules.md#rule.module.let.generalization) | 0163 | `rule.module.let.generalization` | implementation | **SHALL** | — | For a `let` definition in a module, the implementation SHALL apply the same generalization rules as for a local definition expression. |
| [[8.1.2/7]](../spec/08-modules.md#rule.module.do.unit-type) | 0163 | `rule.module.do.unit-type` | program | **SHALL NOT** | [`CLEF4018`](../spec/diagnostics-catalog.md#CLEF4018) | A program SHALL NOT write a module-level `do` statement whose expression does not have the unit type. |
| [[8.1.2/8]](../spec/08-modules.md#rule.module.let.no-left-over-type) | 0163 | `rule.module.let.no-left-over-type` | program | **SHALL NOT** | [`CLEF6009`](../spec/diagnostics-catalog.md#CLEF6009) | A program SHALL NOT leave an unfixed type variable or measure variable on a non-generalizable module-level `let` binding after checking the enclosing module. *(exception to `rule.unification.left-over`)* |
| [[8.1.3/3]](../spec/08-modules.md#rule.module.open-modules-only) | 0202 | `rule.module.open-modules-only` | implementation | **SHALL** | — | The implementation SHALL accept import declarations targeting modules only (`open M`), with no `open type T` declaration form. |
| [[8.1.2/9]](../spec/08-modules.md#rule.grammar.surface-closure) | 0238 | `rule.grammar.surface-closure` | implementation | **SHALL** | — | The implementation SHALL admit `full-expr` (including `ref-assign-expr` and `type-match-expr`) in every expression position, `full-module-elem` (including `domain-decl`) in module bodies, and `full-sig-elem` (including domain declarations and `prove` laws) in module signatures. |

### Diagnostics Index

| Code | Set | Key | Raised By | Meaning |
|---|---:|---|---|---|
| **[`CLEF6006`](../spec/diagnostics-catalog.md#CLEF6006)** | 0160 | `diag.module.duplicate-declaration` | `rule.module.no-duplicate-declaration` | Two declarations in the same module path define the same value, function, type, or nested module name. |
| **[`CLEF6008`](../spec/diagnostics-catalog.md#CLEF6008)** | 0160 | `diag.module.open-require-qualified` | `rule.module.require-qualified-access.no-open` | An `open` import declaration names a module carrying the `requireQualifiedAccess` module trait. |
| **[`CLEF6007`](../spec/diagnostics-catalog.md#CLEF6007)** | 0160 | `diag.module.measure-or-dimension-position` | `rule.module.dimension-and-measure-placement` | A `dimension` or `measure` definition appears outside module-level or signature declaration position. |
| **[`CLEF6009`](../spec/diagnostics-catalog.md#CLEF6009)** | 0163 | `diag.module.unresolved-type-variable` | `rule.module.let.no-left-over-type` | A non-generalizable module-level `let` binding leaves a type or measure variable unfixed after checking the enclosing module. |

## 8.2 Accessibility (`sec.modules.accessibility`)

### Vocabulary

| Anchor | Set | Term | Key | Definition |
|---|---:|---|---|---|
| [[8.2.1/1]](../spec/08-modules.md#term.accessibility) | 0161 | **accessibility** | `term.accessibility` | The compile-time visibility of a declaration in a module or a member on a type definition: `public`, `internal`, or `private`. |
| [[8.2.2/1]](../spec/08-modules.md#term.accessibility.public) | 0161 | **public** | `term.accessibility.public` | The accessibility that places no visibility restriction on a declaration. |
| [[8.2.3/1]](../spec/08-modules.md#term.accessibility.internal) | 0161 | **internal** | `term.accessibility.internal` | The accessibility restricting visibility of a declaration to the enclosing project. |
| [[8.2.4/1]](../spec/08-modules.md#term.accessibility.private) | 0161 | **private** | `term.accessibility.private` | The accessibility restricting visibility of a declaration to its local defining scope. |

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[8.2.1/2]](../spec/08-modules.md#rule.accessibility.default-public) | 0161 | `rule.accessibility.default-public` | implementation | **SHALL** | — | Where a declaration in a module or a member on a type definition writes no accessibility modifier, the implementation SHALL give it public accessibility. |
| [[8.2.1/3]](../spec/08-modules.md#rule.accessibility.enforced) | 0161 | `rule.accessibility.enforced` | program | **SHALL NOT** | [`CLEF6002`](../spec/diagnostics-catalog.md#CLEF6002) | A program SHALL NOT refer to an internal declaration from outside its enclosing project, or to a private declaration or member from outside its private scope. |
| [[8.2.1/4]](../spec/08-modules.md#rule.accessibility.no-leak) | 0161 | `rule.accessibility.no-leak` | program | **SHALL NOT** | [`CLEF6001`](../spec/diagnostics-catalog.md#CLEF6001) | A program SHALL NOT expose a type of narrower accessibility in the signature of a more accessible declaration or member. |
| [[8.2.4/2]](../spec/08-modules.md#rule.accessibility.private-file-or-block) | 0161 | `rule.accessibility.private-file-or-block` | implementation | **SHALL** | — | For a private declaration in a module, the implementation SHALL limit its private scope to the declaring source file (for a top-level file module) or the declaring nested module block (for a nested module), not other files contributing to the same module path. |

### Diagnostics Index

| Code | Set | Key | Raised By | Meaning |
|---|---:|---|---|---|
| **[`CLEF6002`](../spec/diagnostics-catalog.md#CLEF6002)** | 0161 | `diag.accessibility.not-accessible` | `rule.accessibility.enforced` | A program refers to a declaration or member whose accessibility does not permit access from that location. |
| **[`CLEF6001`](../spec/diagnostics-catalog.md#CLEF6001)** | 0161 | `diag.accessibility.less-accessible-type` | `rule.accessibility.no-leak` | A declaration exposes a type that is less accessible than the declaration itself. |

## 8.3 Module signatures (`sec.modules.signatures`)

### Vocabulary

| Anchor | Set | Term | Key | Definition |
|---|---:|---|---|---|
| [[8.3.1/1]](../spec/08-modules.md#term.module-signature) | 0162 | **module signature** | `term.module-signature` | A declaration listing the public values, types, dimensions, measures, contracts, and submodules exposed by a module, written inline as `signature ... end` immediately before the module or as a named signature referenced in the module header. |
| [[8.3.2/1]](../spec/08-modules.md#term.module-signature.abstract-type) | 0162 | **abstract type signature** | `term.module-signature.abstract-type` | A type entry `type T` in a module signature that exposes the type name while concealing its representation. |

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[8.3.1/2]](../spec/08-modules.md#rule.signature.seals-module) | 0162 | `rule.signature.seals-module` | implementation | **SHALL** | — | Where a module is preceded by an inline module signature or names a module signature in its header, the implementation SHALL seal that module behind that signature for all clients outside the module. |
| [[8.3.1/3]](../spec/08-modules.md#rule.signature.conformance) | 0162 | `rule.signature.conformance` | program | **SHALL NOT** | [`CLEF6012`](../spec/diagnostics-catalog.md#CLEF6012) | A program SHALL NOT write a module sealed by a module signature that omits a declared item, disagrees on a declared type, trait, or contract, or violates signature compatibility. |
| [[8.3.1/4]](../spec/08-modules.md#rule.signature.hides-unlisted) | 0162 | `rule.signature.hides-unlisted` | program | **SHALL NOT** | [`CLEF6012`](../spec/diagnostics-catalog.md#CLEF6012) | A program SHALL NOT access, from outside a sealed module, any declaration of that module not exported by its module signature. |
| [[8.3.2/2]](../spec/08-modules.md#rule.signature.abstract-type.opaque) | 0162 | `rule.signature.abstract-type.opaque` | program | **SHALL NOT** | [`CLEF6013`](../spec/diagnostics-catalog.md#CLEF6013) | A program SHALL NOT construct, match, or access fields or cases of a type exposed by an abstract type signature from outside its defining module. |
| [[8.3.2/3]](../spec/08-modules.md#rule.signature.abstract-type.default-comparison) | 0162 | `rule.signature.abstract-type.default-comparison` | program | **SHALL NOT** | [`CLEF6012`](../spec/diagnostics-catalog.md#CLEF6012) | A program SHALL NOT seal a type behind an abstract type signature unless the implementing type supports equality (where the signature lacks noEquality) and ordering (where the signature lacks noComparison and noEquality), which clients may apply to the abstract type by default unless withheld by those traits. |
| [[8.3.1/5]](../spec/08-modules.md#rule.signature.measure-opacity) | 0162 | `rule.signature.measure-opacity` | implementation | **SHALL NOT** | — | Where a module signature exposes a measure abstractly without its scale definition, the implementation SHALL NOT make the module's internal scale path for that measure visible to clients outside the module. |

### Diagnostics Index

| Code | Set | Key | Raised By | Meaning |
|---|---:|---|---|---|
| **[`CLEF6012`](../spec/diagnostics-catalog.md#CLEF6012)** | 0162 | `diag.CCS8460` | `rule.signature.conformance`, `rule.signature.hides-unlisted`, `rule.signature.abstract-type.default-comparison` | A module implementation does not conform to its module signature, or a client accesses a member not exported by the signature. |
| **[`CLEF6013`](../spec/diagnostics-catalog.md#CLEF6013)** | 0162 | `diag.CCS8461` | `rule.signature.abstract-type.opaque`, `rule.type-extension.optional.no-abstract-internals` | A client attempts to inspect or construct the hidden representation of an abstract type exposed through a module signature. |

## 8.4 Program entry and startup initialization (`sec.modules.execution`)

### Vocabulary

| Anchor | Set | Term | Key | Definition |
|---|---:|---|---|---|
| [[8.4.1/1]](../spec/08-modules.md#term.startup-frontier) | 0206 | **startup frontier** | `term.startup-frontier` | An explicit module-level `let x = eager expr` binding or top-level `do expr` declaration in an active implementation unit that executes deterministically in compilation order before program entry. |
| [[8.4.2/1]](../spec/08-modules.md#term.entry-point) | 0206 | **entry point** | `term.entry-point` | The entry of a native executable: either a single module-level `let`-bound function annotated with `[<EntryPoint>]` or, where none is written, the implicit entry formed by the startup frontiers of the last source file. |

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[8.4.3/1]](../spec/08-modules.md#rule.startup.lazy-by-default) | 0206 | `rule.startup.lazy-by-default` | implementation | **SHALL NOT** | — | The implementation SHALL NOT force an ordinary module-level `let x = expr` binding (without explicit `eager`) at program startup or module load; it evaluates at most once on first demand with call-by-need sharing (pure initialization constants requiring no runtime memoization). |
| [[8.4.1/2]](../spec/08-modules.md#rule.startup.eager-frontiers-ordered) | 0206 | `rule.startup.eager-frontiers-ordered` | implementation | **SHALL** | — | Before transferring control to an explicit entry point, the implementation SHALL execute every explicit startup frontier (`let x = eager expr` and top-level `do expr`) of each active implementation unit deterministically in strict compilation order, activating dependency units only when demanded by executable code. |
| [[8.4.2/2]](../spec/08-modules.md#rule.entry-point.implicit-or-explicit) | 0206 | `rule.entry-point.implicit-or-explicit` | implementation | **SHALL** | — | For a native executable with no `[<EntryPoint>]` function, the implementation SHALL treat the startup frontiers of the last source file as the implicit entry point and allow that last file alone to omit its leading `module` header (synthesizing the module name from the capitalized filename). |
| [[8.4.2/3]](../spec/08-modules.md#rule.entry-point.placement-and-type) | 0206 | `rule.entry-point.placement-and-type` | program | **SHALL NOT** | [`CLEF6010`](../spec/diagnostics-catalog.md#CLEF6010) | A program SHALL NOT declare more than one `[<EntryPoint>]`, attach `[<EntryPoint>]` to anything other than a module-level `let`-bound function appearing as the last declaration of the last source file (with type `array<string> -> int` on hosted console and hosted ELF targets), or omit a `module` header on any file other than the last file of a native executable. |
| [[8.4.2/4]](../spec/08-modules.md#rule.entry-point.library-conflict) | 0206 | `rule.entry-point.library-conflict` | program | **SHALL NOT** | [`CLEF6011`](../spec/diagnostics-catalog.md#CLEF6011) | A program compiled in `library` mode SHALL NOT declare `[<EntryPoint>]`, and a binding merely named `main` in a library is exported as an ordinary binding without invoking startup initializers. |
| [[8.4.2/5]](../spec/08-modules.md#rule.entry-point.jsir-module-export) | 0206 | `rule.entry-point.jsir-module-export` | program | **SHALL NOT** | [`CLEF6011`](../spec/diagnostics-catalog.md#CLEF6011) | A program compiled for the JSIR compilation target SHALL NOT declare a process `[<EntryPoint>]`; its entry surface is host-invoked module exports and its startup frontiers execute once per host module instantiation. |

### Diagnostics Index

| Code | Set | Key | Raised By | Meaning |
|---|---:|---|---|---|
| **[`CLEF6010`](../spec/diagnostics-catalog.md#CLEF6010)** | 0206 | `diag.entry-point.invalid` | `rule.entry-point.placement-and-type` | A native executable declares more than one `[<EntryPoint>]` function, places `[<EntryPoint>]` outside the last declaration of the last source file, attaches it to a member, gives it an incompatible signature, or omits a `module` header on a file other than the last source file of an executable. |
| **[`CLEF6011`](../spec/diagnostics-catalog.md#CLEF6011)** | 0206 | `diag.entry-point.mode-conflict` | `rule.entry-point.library-conflict`, `rule.entry-point.jsir-module-export` | A program declares `[<EntryPoint>]` in a `library` or `--target jsir` module-export build where no single process entry point exists. |

## 8.5 Special attributes and inline callback parameters (`sec.modules.attributes`)

### Vocabulary

| Anchor | Set | Term | Key | Definition |
|---|---:|---|---|---|
| [[8.5.1/1]](../spec/08-modules.md#term.attribute) | 0211 | **attribute** | `term.attribute` | A bracketed compile-time annotation `[<Name>]` or `[<Name(...)>]` drawn from Clef's retained attribute vocabulary for boundary wiring, call-site safety (`[<MustUse>]`), entry points (`[<EntryPoint>]`), or computation-expression operations. |
| [[8.5.2/1]](../spec/08-modules.md#term.inline-callback-parameter) | 0211 | **inline callback parameter** | `term.inline-callback-parameter` | A function parameter annotated with an `inline` function type (`f: inline 'A -> 'B`) requesting call-site specialization and inlining of callback arguments without `[<InlineIfLambda>]`. |

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[8.5.1/2]](../spec/08-modules.md#rule.attribute.closed-user-set) | 0211 | `rule.attribute.closed-user-set` | program | **SHALL NOT** | [`CLEF6005`](../spec/diagnostics-catalog.md#CLEF6005) | User code SHALL NOT apply any attribute outside the 14 recognized user-usable attributes (`MustUse`, `EntryPoint`, `FidelityExtern`, `Abi`, `NullTerminated`, `CountedBy`, `Callback`, `JsExtern`, `JsAsync`, `JsExportDefault`, `JsHostClass`, `JsBridge`, `CeOp`, `CustomOperation`), nor apply the 3 `Clef.Core`-reserved markers (`ClefCorePrelude`, `ClefIntrinsic`, `ClefAttribute`). |
| [[8.5.1/3]](../spec/08-modules.md#rule.attribute.removed-hard-cutover) | 0211 | `rule.attribute.removed-hard-cutover` | program | **SHALL NOT** | [`CLEF6003`](../spec/diagnostics-catalog.md#CLEF6003) | A program SHALL NOT apply a moved or pruned F#/CLR attribute (such as `[<Struct>]`, `[<Literal>]`, `[<Measure>]`, `[<AutoOpen>]`, `[<Obsolete>]`, `[<InlineIfLambda>]`, or OOP/reflection attributes); Clef enforces a hard cutover with no dual-syntax window. |
| [[8.5.3/1]](../spec/08-modules.md#rule.trait.closed-table) | 0211 | `rule.trait.closed-table` | program | **SHALL NOT** | [`CLEF3012`](../spec/diagnostics-catalog.md#CLEF3012) | A program SHALL NOT write a type trait or module trait name outside Clef's closed built-in trait table. |
| [[8.5.1/4]](../spec/08-modules.md#rule.attribute.must-use) | 0211 | `rule.attribute.must-use` | program | **SHOULD NOT** | [`CLEF6004`](../spec/diagnostics-catalog.md#CLEF6004) | A program SHOULD NOT discard a value returned from a function or type marked `[<MustUse>]` without binding it or explicitly passing it to `ignore`. |
| [[8.5.2/2]](../spec/08-modules.md#rule.inline-callback.supplied) | 0211 | `rule.inline-callback.supplied` | implementation | **SHALL** | — | The implementation SHALL accept the inline callback parameter form `f: inline 'A -> 'B` and specialize call sites with known callback arguments without requiring `[<InlineIfLambda>]`. |
| [[8.5.2/3]](../spec/08-modules.md#rule.inline-callback.arrow-chain-binding) | 0238 | `rule.inline-callback.arrow-chain-binding` | implementation | **SHALL** | — | In an `inline-function-type` for an inline callback parameter, the implementation SHALL bind `inline` across the entire right-associative arrow chain so `inline 'A -> 'B -> 'C` is equivalent to `inline ('A -> 'B -> 'C)`. |
| [[8.5.2/4]](../spec/08-modules.md#rule.inline-callback.parameter-only) | 0238 | `rule.inline-callback.parameter-only` | program | **SHALL NOT** | [`CLEF6014`](../spec/diagnostics-catalog.md#CLEF6014) | A program SHALL NOT write an `inline-function-type` outside a function or member parameter type annotation (including tuple-packaged parameter types). |

### Diagnostics Index

| Code | Set | Key | Raised By | Meaning |
|---|---:|---|---|---|
| **[`CLEF6003`](../spec/diagnostics-catalog.md#CLEF6003)** | 0211 | `diag.CCS0040` | `rule.attribute.removed-hard-cutover`, `rule.incremental.cutoff-attribute-retired` | A program applies a moved or pruned F#/CLR attribute (`RemovedAttribute`), citing the native Clef surface where one exists. |
| **[`CLEF6004`](../spec/diagnostics-catalog.md#CLEF6004)** | 0211 | `diag.CCS8900` | `rule.attribute.must-use` | A caller discards a return value marked `[<MustUse>]` without binding it or explicitly passing it to `ignore`. |
| **[`CLEF6005`](../spec/diagnostics-catalog.md#CLEF6005)** | 0211 | `diag.attribute.unknown` | `rule.attribute.closed-user-set` | User code applies an attribute outside the 14 recognized user-usable attributes, or applies one of the 3 `Clef.Core`-reserved prelude markers. |
| **[`CLEF6014`](../spec/diagnostics-catalog.md#CLEF6014)** | 0238 | `diag.inline-callback.non-parameter-position` | `rule.inline-callback.parameter-only` | An `inline` function type annotation is written in a return type, stored record/union field, or other non-parameter position. |
