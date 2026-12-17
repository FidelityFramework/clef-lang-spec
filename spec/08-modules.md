---
title: "Clause 8: Modules"
weight: 80
category: Language
status: normative
description: "How declarations are grouped across files, imported, sealed, and given visibility."
aliases:
  - /spec/draft/namespaces-and-modules/
  - /spec/draft/namespace-and-module-signatures/
  - /spec/draft/special-attributes-and-types/
---

<a id="ch.modules"></a>
# Clause 8: Modules

> Live specification rendered from `spine/` (91 entries, latest Set 0238) · [Compiler Contract Matrix](https://forge.spkez.dev/FidelityFramework/clef-lang-spec/src/branch/main/matrix/08-modules.md) · [Diagnostics Catalog](diagnostics-catalog.md)

How declarations are grouped across files, imported, sealed, and given visibility.

**Contents**

- [8.1 Module definitions and imports](#sec.modules.definitions) — Modules, strict file order, `open`, module abbreviations, and module traits.
- [8.2 Accessibility](#sec.modules.accessibility) — Visibility modifiers on module declarations and type members.
- [8.3 Module signatures](#sec.modules.signatures) — Sealing a module's public surface and abstracting types, dimensions, and measures.
- [8.4 Program entry and startup initialization](#sec.modules.execution) — Call-by-need module bindings, explicit eager startup frontiers, entry-point modes, and executable/library boundaries.
- [8.5 Special attributes and inline callback parameters](#sec.modules.attributes) — The closed user-usable `[<...>]` attribute table, removed-attribute cutover, closed trait table, and `inline` callback parameter types.

<a id="sec.modules.definitions"></a>
## 8.1 Module definitions and imports

Modules, strict file order, `open`, module abbreviations, and module traits.

### 8.1.1 Syntax

<a id="gram.access"></a><a id="gram.trait-list"></a><a id="gram.attr-list"></a><a id="gram.field-decl"></a><a id="gram.union-case-decl"></a><a id="gram.enum-case-decl"></a><a id="gram.member-defn"></a><a id="gram.type-body"></a><a id="gram.type-defn"></a><a id="gram.val-decl"></a><a id="gram.sig-elem"></a><a id="gram.sig-body"></a><a id="gram.module-elem"></a><a id="gram.comp-unit"></a><a id="gram.domain-decl"></a><a id="gram.full-sig-elem"></a><a id="gram.full-module-elem"></a>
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

<a id="term.module"></a>
### 8.1.2 module

**[8.1.2/1]** A named collection of declarations (values, functions, types, dimensions, measures, contracts, and nested modules), declared at the top of a [source file](01-program-structure.md#term.file-kind.source.source) as `module A.B.C` or nested as `module M = ...`.

<a id="rule.module.strict-file-order"></a>
**[8.1.2/2]** The implementation SHALL check [source files](01-program-structure.md#term.file-kind.source.source) in the strict order listed by the [project](02-conformance.md#term.party.project) and check declarations top-to-bottom within each file, placing only earlier declarations (and declarations joined by `and`) in [scope](07-expressions.md#term.scope). *(Set 0160)*

<a id="rule.module.and-mutual"></a>
**[8.1.2/3]** Where sibling [modules](#term.module) are joined by `and` (`module A = ... and B = ...`), the implementation SHALL place those modules in mutual [scope](07-expressions.md#term.scope) within each other's bodies. *(Set 0160)*

<a id="rule.module.open-across-files"></a>
**[8.1.2/4]** Where a later [source file](01-program-structure.md#term.file-kind.source.source) names the same [module](#term.module) path as an earlier source file, the implementation SHALL merge its contributions into that module environment in file order. *(Set 0160)*

<a id="rule.module.no-duplicate-declaration"></a>
> **[8.1.2/5]** [`CLEF6006`](diagnostics-catalog.md#CLEF6006) A program SHALL NOT define two values, functions, [type definitions](06-types.md#term.type.definition), or nested modules with the same name in one [module](#term.module) path. *(Set 0160)*
> *Diagnostic `CLEF6006` (`diag.module.duplicate-declaration`):* Two declarations in the same module path define the same value, function, type, or nested module name.

<a id="rule.module.dimension-and-measure-placement"></a>
> **[8.1.2/6]** [`CLEF6007`](diagnostics-catalog.md#CLEF6007) A program SHALL NOT write a [dimension definition](06-types.md#term.dimension.definition) or [measure definition](06-types.md#term.measure.definition) outside [module-level](01-program-structure.md#term.position.module-level) or [signature](01-program-structure.md#term.position.signature) declaration position. *(Set 0160)*
> *Diagnostic `CLEF6007` (`diag.module.measure-or-dimension-position`):* A `dimension` or `measure` definition appears outside module-level or signature declaration position.

<a id="rule.module.do.unit-type"></a>
> **[8.1.2/7]** [`CLEF4018`](diagnostics-catalog.md#CLEF4018) A program SHALL NOT write a module-level `do` statement whose expression does not have the [unit type](06-types.md#term.type.static.unit). *(Set 0163)*

<a id="rule.module.let.no-left-over-type"></a>
> **[8.1.2/8]** [`CLEF6009`](diagnostics-catalog.md#CLEF6009) A program SHALL NOT leave an unfixed [type variable](06-types.md#term.type.static.variable) or [measure variable](06-types.md#term.measure.variable) on a non-generalizable [module-level](01-program-structure.md#term.position.module-level) `let` binding after checking the enclosing [module](#term.module). *(exception to [`rule.unification.left-over`](06-types.md#rule.unification.left-over); Set 0163)*
> *Diagnostic `CLEF6009` (`diag.module.unresolved-type-variable`):* A non-generalizable module-level `let` binding leaves a type or measure variable unfixed after checking the enclosing module.

<a id="rule.grammar.surface-closure"></a>
**[8.1.2/9]** The implementation SHALL admit [`full-expr`](07-expressions.md#gram.full-expr) (including [`ref-assign-expr`](07-expressions.md#gram.ref-assign-expr) and [`type-match-expr`](06-types.md#gram.type-match-expr)) in every expression position, [`full-module-elem`](#gram.full-module-elem) (including [`domain-decl`](#gram.domain-decl)) in [module](#term.module) bodies, and [`full-sig-elem`](#gram.full-sig-elem) (including domain declarations and `prove` laws) in [module signatures](#term.module-signature). *(Set 0238)*

<a id="term.module.import"></a>
### 8.1.3 import declaration

**[8.1.3/1]** A declaration `open M` inside a [module](#term.module) that brings the accessible names of `M` into unqualified [scope](07-expressions.md#term.scope). *(kind of [module](#term.module))*

<a id="rule.module.open.imports"></a>
**[8.1.3/2]** Where an [import declaration](#term.module.import) `open M` appears in a [module](#term.module), the implementation SHALL bring the accessible declarations of `M` into unqualified [scope](07-expressions.md#term.scope) from that point onward within the enclosing module. *(Set 0160)*

<a id="rule.module.open-modules-only"></a>
**[8.1.3/3]** The implementation SHALL accept [import declarations](#term.module.import) targeting [modules](#term.module) only (`open M`), with no `open type T` declaration form. *(Set 0202)*

<a id="term.module.abbreviation"></a>
### 8.1.4 module abbreviation

**[8.1.4/1]** A local private alias `module G = A.B` inside a [module](#term.module) that names another module without re-exporting it. *(kind of [module](#term.module))*

<a id="rule.module.abbreviation.local-alias"></a>
**[8.1.4/2]** Where a [module abbreviation](#term.module.abbreviation) `module G = M` appears in a [module](#term.module), the implementation SHALL bind `G` as a local private alias for `M` visible only inside that enclosing module from that point onward. *(Set 0160)*

<a id="term.module-trait"></a>
### 8.1.5 module trait

**[8.1.5/1]** A `camelCase` name written after `:` in the header of a [module](#term.module) stating a property of that module.

<a id="term.module-trait.require-qualified-access"></a>
### 8.1.6 requireQualifiedAccess module trait

**[8.1.6/1]** The [module trait](#term.module-trait) `requireQualifiedAccess`, forbidding [import declarations](#term.module.import) (`open`) targeting that [module](#term.module). *(kind of [module trait](#term.module-trait))*

<a id="rule.module.require-qualified-access.no-open"></a>
> **[8.1.6/2]** [`CLEF6008`](diagnostics-catalog.md#CLEF6008) A program SHALL NOT write an [import declaration](#term.module.import) `open M` naming a [module](#term.module) that carries the [requireQualifiedAccess module trait](#term.module-trait.require-qualified-access). *(Set 0160)*
> *Diagnostic `CLEF6008` (`diag.module.open-require-qualified`):* An `open` import declaration names a module carrying the `requireQualifiedAccess` module trait.

<a id="term.module-trait.ce-builder"></a>
### 8.1.7 ceBuilder module trait

**[8.1.7/1]** The [module trait](#term.module-trait) `ceBuilder`, marking a [module](#term.module) as a builder for [computation expressions](07-expressions.md#term.expression.computation). *(kind of [module trait](#term.module-trait))*

<a id="term.module-trait.ce-implicit-yield"></a>
### 8.1.8 ceImplicitYield module trait

**[8.1.8/1]** The [module trait](#term.module-trait) `ceImplicitYield`, opting a [computation expression](07-expressions.md#term.expression.computation) builder into implicit yielding of bare non-`unit` expressions. *(kind of [module trait](#term.module-trait))*

<a id="term.module-trait.interpolated-handler"></a>
### 8.1.9 interpolatedHandler module trait

**[8.1.9/1]** The [module trait](#term.module-trait) `interpolatedHandler`, marking a [module](#term.module) as a structured template builder (`Init`, `AppendLiteral`, `AppendHole`, `Run`) for target-typed [interpolated strings](07-expressions.md#term.expression.interpolated-string). *(kind of [module trait](#term.module-trait))*

### 8.1.10 Rules

<a id="rule.module.let.generalization"></a>
**[8.1.10/1]** For a `let` definition in a [module](#term.module), the implementation SHALL apply the same [generalization](07-expressions.md#term.generalization) rules as for a local [definition expression](07-expressions.md#term.expression.definition). *(Set 0163)*

<a id="sec.modules.accessibility"></a>
## 8.2 Accessibility

Visibility modifiers on module declarations and type members.

<a id="term.accessibility"></a>
### 8.2.1 accessibility

**[8.2.1/1]** The compile-time visibility of a declaration in a [module](#term.module) or a [member](06-types.md#term.member) on a [type definition](06-types.md#term.type.definition): `public`, `internal`, or `private`.

<a id="rule.accessibility.default-public"></a>
**[8.2.1/2]** Where a declaration in a [module](#term.module) or a [member](06-types.md#term.member) on a [type definition](06-types.md#term.type.definition) writes no [accessibility](#term.accessibility) modifier, the implementation SHALL give it [public accessibility](#term.accessibility.public). *(Set 0161)*

<a id="rule.accessibility.enforced"></a>
> **[8.2.1/3]** [`CLEF6002`](diagnostics-catalog.md#CLEF6002) A program SHALL NOT refer to an [internal](#term.accessibility.internal) declaration from outside its enclosing [project](02-conformance.md#term.party.project), or to a [private](#term.accessibility.private) declaration or [member](06-types.md#term.member) from outside its private scope. *(Set 0161)*
> *Diagnostic `CLEF6002` (`diag.accessibility.not-accessible`):* A program refers to a declaration or member whose accessibility does not permit access from that location.

<a id="rule.accessibility.no-leak"></a>
> **[8.2.1/4]** [`CLEF6001`](diagnostics-catalog.md#CLEF6001) A program SHALL NOT expose a type of narrower [accessibility](#term.accessibility) in the signature of a more accessible declaration or [member](06-types.md#term.member). *(Set 0161)*
> *Diagnostic `CLEF6001` (`diag.accessibility.less-accessible-type`):* A declaration exposes a type that is less accessible than the declaration itself.

<a id="term.accessibility.public"></a>
### 8.2.2 public

**[8.2.2/1]** The [accessibility](#term.accessibility) that places no visibility restriction on a declaration. *(kind of [accessibility](#term.accessibility))*

<a id="term.accessibility.internal"></a>
### 8.2.3 internal

**[8.2.3/1]** The [accessibility](#term.accessibility) restricting visibility of a declaration to the enclosing [project](02-conformance.md#term.party.project). *(kind of [accessibility](#term.accessibility))*

<a id="term.accessibility.private"></a>
### 8.2.4 private

**[8.2.4/1]** The [accessibility](#term.accessibility) restricting visibility of a declaration to its local defining scope. *(kind of [accessibility](#term.accessibility))*

<a id="rule.accessibility.private-file-or-block"></a>
**[8.2.4/2]** For a [private](#term.accessibility.private) declaration in a [module](#term.module), the implementation SHALL limit its private scope to the declaring [source file](01-program-structure.md#term.file-kind.source.source) (for a top-level file module) or the declaring nested module block (for a nested module), not other files contributing to the same module path. *(Set 0161)*

<a id="sec.modules.signatures"></a>
## 8.3 Module signatures

Sealing a module's public surface and abstracting types, dimensions, and measures.

<a id="term.module-signature"></a>
### 8.3.1 module signature

**[8.3.1/1]** A declaration listing the public values, types, dimensions, measures, contracts, and submodules exposed by a [module](#term.module), written inline as `signature ... end` immediately before the module or as a named signature referenced in the module header.

<a id="rule.signature.seals-module"></a>
**[8.3.1/2]** Where a [module](#term.module) is preceded by an inline [module signature](#term.module-signature) or names a module signature in its header, the implementation SHALL seal that module behind that signature for all clients outside the module. *(Set 0162)*

<a id="rule.signature.conformance"></a>
> **[8.3.1/3]** [`CLEF6012`](diagnostics-catalog.md#CLEF6012) A program SHALL NOT write a [module](#term.module) sealed by a [module signature](#term.module-signature) that omits a declared item, disagrees on a declared type, trait, or contract, or violates signature compatibility. *(Set 0162)*
> *Diagnostic `CLEF6012` (`diag.CCS8460`):* A module implementation does not conform to its module signature, or a client accesses a member not exported by the signature.

<a id="rule.signature.hides-unlisted"></a>
> **[8.3.1/4]** [`CLEF6012`](diagnostics-catalog.md#CLEF6012) A program SHALL NOT access, from outside a sealed [module](#term.module), any declaration of that module not exported by its [module signature](#term.module-signature). *(Set 0162)*
> *Diagnostic `CLEF6012` (`diag.CCS8460`):* A module implementation does not conform to its module signature, or a client accesses a member not exported by the signature.

<a id="rule.signature.measure-opacity"></a>
**[8.3.1/5]** Where a [module signature](#term.module-signature) exposes a [measure](06-types.md#term.measure) abstractly without its scale definition, the implementation SHALL NOT make the module's internal scale path for that measure visible to clients outside the [module](#term.module). *(Set 0162)*

<a id="term.module-signature.abstract-type"></a>
### 8.3.2 abstract type signature

**[8.3.2/1]** A type entry `type T` in a [module signature](#term.module-signature) that exposes the type name while concealing its representation. *(kind of [module signature](#term.module-signature))*

<a id="rule.signature.abstract-type.opaque"></a>
> **[8.3.2/2]** [`CLEF6013`](diagnostics-catalog.md#CLEF6013) A program SHALL NOT construct, match, or access fields or cases of a type exposed by an [abstract type signature](#term.module-signature.abstract-type) from outside its defining [module](#term.module). *(Set 0162)*
> *Diagnostic `CLEF6013` (`diag.CCS8461`):* A client attempts to inspect or construct the hidden representation of an abstract type exposed through a module signature.

<a id="rule.signature.abstract-type.default-comparison"></a>
> **[8.3.2/3]** [`CLEF6012`](diagnostics-catalog.md#CLEF6012) A program SHALL NOT seal a type behind an [abstract type signature](#term.module-signature.abstract-type) unless the implementing type supports [equality](07-expressions.md#term.comparison.equality) (where the signature lacks [noEquality](06-types.md#term.type-trait.no-equality)) and [ordering](07-expressions.md#term.comparison.ordering) (where the signature lacks [noComparison](06-types.md#term.type-trait.no-comparison) and noEquality), which clients may apply to the abstract type by default unless withheld by those traits. *(Set 0162)*
> *Diagnostic `CLEF6012` (`diag.CCS8460`):* A module implementation does not conform to its module signature, or a client accesses a member not exported by the signature.

<a id="sec.modules.execution"></a>
## 8.4 Program entry and startup initialization

Call-by-need module bindings, explicit eager startup frontiers, entry-point modes, and executable/library boundaries.

<a id="term.startup-frontier"></a>
### 8.4.1 startup frontier

**[8.4.1/1]** An explicit module-level `let x = eager expr` binding or top-level `do expr` declaration in an active implementation unit that executes deterministically in compilation order before program entry.

<a id="rule.startup.eager-frontiers-ordered"></a>
**[8.4.1/2]** Before transferring control to an explicit [entry point](#term.entry-point), the implementation SHALL execute every explicit [startup frontier](#term.startup-frontier) (`let x = eager expr` and top-level `do expr`) of each active implementation unit deterministically in strict compilation order, activating dependency units only when demanded by executable code. *(Set 0206)*

<a id="term.entry-point"></a>
### 8.4.2 entry point

**[8.4.2/1]** The entry of a native executable: either a single module-level `let`-bound function annotated with `[<EntryPoint>]` or, where none is written, the implicit entry formed by the [startup frontiers](#term.startup-frontier) of the last source file.

<a id="rule.entry-point.implicit-or-explicit"></a>
**[8.4.2/2]** For a native executable with no `[<EntryPoint>]` function, the implementation SHALL treat the [startup frontiers](#term.startup-frontier) of the last [source file](01-program-structure.md#term.file-kind.source.source) as the implicit [entry point](#term.entry-point) and allow that last file alone to omit its leading `module` header (synthesizing the module name from the capitalized filename). *(Set 0206)*

<a id="rule.entry-point.placement-and-type"></a>
> **[8.4.2/3]** [`CLEF6010`](diagnostics-catalog.md#CLEF6010) A program SHALL NOT declare more than one `[<EntryPoint>]`, attach `[<EntryPoint>]` to anything other than a module-level `let`-bound function appearing as the last declaration of the last [source file](01-program-structure.md#term.file-kind.source.source) (with type `array<string> -> int` on hosted console and hosted ELF targets), or omit a `module` header on any file other than the last file of a native executable. *(Set 0206)*
> *Diagnostic `CLEF6010` (`diag.entry-point.invalid`):* A native executable declares more than one `[<EntryPoint>]` function, places `[<EntryPoint>]` outside the last declaration of the last source file, attaches it to a member, gives it an incompatible signature, or omits a `module` header on a file other than the last source file of an executable.

<a id="rule.entry-point.library-conflict"></a>
> **[8.4.2/4]** [`CLEF6011`](diagnostics-catalog.md#CLEF6011) A program compiled in `library` mode SHALL NOT declare `[<EntryPoint>]`, and a binding merely named `main` in a library is exported as an ordinary binding without invoking startup initializers. *(Set 0206)*
> *Diagnostic `CLEF6011` (`diag.entry-point.mode-conflict`):* A program declares `[<EntryPoint>]` in a `library` or `--target jsir` module-export build where no single process entry point exists.

<a id="rule.entry-point.jsir-module-export"></a>
> **[8.4.2/5]** [`CLEF6011`](diagnostics-catalog.md#CLEF6011) A program compiled for the [JSIR compilation target](01-program-structure.md#term.setting.compilation.target.jsir) SHALL NOT declare a process `[<EntryPoint>]`; its entry surface is host-invoked module exports and its [startup frontiers](#term.startup-frontier) execute once per host module instantiation. *(when [jsir](01-program-structure.md#term.setting.compilation.target.jsir); Set 0206)*
> *Diagnostic `CLEF6011` (`diag.entry-point.mode-conflict`):* A program declares `[<EntryPoint>]` in a `library` or `--target jsir` module-export build where no single process entry point exists.

### 8.4.3 Rules

<a id="rule.startup.lazy-by-default"></a>
**[8.4.3/1]** The implementation SHALL NOT force an ordinary module-level `let x = expr` binding (without explicit `eager`) at program startup or module load; it evaluates at most once on first [demand](07-expressions.md#term.demand) with call-by-need sharing (pure initialization constants requiring no runtime memoization). *(Set 0206)*

<a id="sec.modules.attributes"></a>
## 8.5 Special attributes and inline callback parameters

The closed user-usable `[<...>]` attribute table, removed-attribute cutover, closed trait table, and `inline` callback parameter types.

<a id="term.attribute"></a>
### 8.5.1 attribute

**[8.5.1/1]** A bracketed compile-time annotation `[<Name>]` or `[<Name(...)>]` drawn from Clef's retained attribute vocabulary for boundary wiring, call-site safety (`[<MustUse>]`), entry points (`[<EntryPoint>]`), or computation-expression operations.

<a id="rule.attribute.closed-user-set"></a>
> **[8.5.1/2]** [`CLEF6005`](diagnostics-catalog.md#CLEF6005) User code SHALL NOT apply any [attribute](#term.attribute) outside the 14 recognized user-usable attributes (`MustUse`, `EntryPoint`, `FidelityExtern`, `Abi`, `NullTerminated`, `CountedBy`, `Callback`, `JsExtern`, `JsAsync`, `JsExportDefault`, `JsHostClass`, `JsBridge`, `CeOp`, `CustomOperation`), nor apply the 3 `Clef.Core`-reserved markers (`ClefCorePrelude`, `ClefIntrinsic`, `ClefAttribute`). *(Set 0211)*
> *Diagnostic `CLEF6005` (`diag.attribute.unknown`):* User code applies an attribute outside the 14 recognized user-usable attributes, or applies one of the 3 `Clef.Core`-reserved prelude markers.

<a id="rule.attribute.removed-hard-cutover"></a>
> **[8.5.1/3]** [`CLEF6003`](diagnostics-catalog.md#CLEF6003) A program SHALL NOT apply a moved or pruned F#/CLR [attribute](#term.attribute) (such as `[<Struct>]`, `[<Literal>]`, `[<Measure>]`, `[<AutoOpen>]`, `[<Obsolete>]`, `[<InlineIfLambda>]`, or OOP/reflection attributes); Clef enforces a hard cutover with no dual-syntax window. *(Set 0211)*
> *Diagnostic `CLEF6003` (`diag.CCS0040`):* A program applies a moved or pruned F#/CLR attribute (`RemovedAttribute`), citing the native Clef surface where one exists.

<a id="rule.attribute.must-use"></a>
> **[8.5.1/4]** [`CLEF6004`](diagnostics-catalog.md#CLEF6004) A program SHOULD NOT discard a value returned from a function or type marked `[<MustUse>]` without binding it or explicitly passing it to `ignore`. *(Set 0211)*
> *Diagnostic `CLEF6004` (`diag.CCS8900`):* A caller discards a return value marked `[<MustUse>]` without binding it or explicitly passing it to `ignore`.

<a id="term.inline-callback-parameter"></a>
### 8.5.2 inline callback parameter

**[8.5.2/1]** A function parameter annotated with an `inline` function type (`f: inline 'A -> 'B`) requesting call-site specialization and inlining of callback arguments without `[<InlineIfLambda>]`.

<a id="rule.inline-callback.supplied"></a>
**[8.5.2/2]** The implementation SHALL accept the [inline callback parameter](#term.inline-callback-parameter) form `f: inline 'A -> 'B` and specialize call sites with known callback arguments without requiring `[<InlineIfLambda>]`. *(Set 0211)*

<a id="rule.inline-callback.arrow-chain-binding"></a>
**[8.5.2/3]** In an [`inline-function-type`](06-types.md#gram.inline-function-type) for an [inline callback parameter](#term.inline-callback-parameter), the implementation SHALL bind `inline` across the entire right-associative arrow chain so `inline 'A -> 'B -> 'C` is equivalent to `inline ('A -> 'B -> 'C)`. *(Set 0238)*

<a id="rule.inline-callback.parameter-only"></a>
> **[8.5.2/4]** [`CLEF6014`](diagnostics-catalog.md#CLEF6014) A program SHALL NOT write an [`inline-function-type`](06-types.md#gram.inline-function-type) outside a function or [member](06-types.md#term.member) parameter type annotation (including tuple-packaged parameter types). *(Set 0238)*
> *Diagnostic `CLEF6014` (`diag.inline-callback.non-parameter-position`):* An `inline` function type annotation is written in a return type, stored record/union field, or other non-parameter position.

### 8.5.3 Rules

<a id="rule.trait.closed-table"></a>
> **[8.5.3/1]** [`CLEF3012`](diagnostics-catalog.md#CLEF3012) A program SHALL NOT write a [type trait](06-types.md#term.type-trait) or [module trait](#term.module-trait) name outside Clef's closed built-in trait table. *(Set 0211)*

<a id="ch.modules-references"></a>
## 8.6 References (Informative)

- Haynes, H. (2026). [*The Program Hypergraph*](https://arxiv.org/abs/2603.17627) — module boundaries and cross-module constraint transport.
- Haynes, H. (2026). [*Decidable By Construction*](https://arxiv.org/abs/2603.25414) — signature proof laws and verified interface contracts.
