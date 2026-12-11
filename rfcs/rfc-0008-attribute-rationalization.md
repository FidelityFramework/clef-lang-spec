# RFC 0008: Attribute Rationalization — Native Traits, First-Class Qualifiers, and `/// @tag:` Metadata

- **RFC:** 0008
- **Status:** Accepted (human-approved specification amendment; normative text landed in the affected chapters)
- **Governance:** [Change Process and Specification Management](../spec/change-process-management.md) (§5.1)
- **Affected Specification Chapters:** `lexical-analysis.md`, `basic-grammar-elements.md`, `source-documentation.md`, `special-attributes-and-types.md`, `type-definitions.md`, `namespaces-and-modules.md`, `namespace-and-module-signatures.md`, `computation-expressions.md`, `access-kinds.md`, `memory-regions.md`, `ffi-boundary.md`, `javascript-boundary.md`, `erasable-contracts.md`
- **Compatibility:** Breaking (hard cutover with targeted migration diagnostics; pre-1.0). `[<Measure>]` is intentionally left untouched for the dedicated `dimension`/`measure` RFC (RFC 0009).

---

## 1. Summary

This RFC rationalizes Clef's ~55 `[<...>]` attributes by **pruning 18 vestigial F#/CLR/OOP carryovers** (`CompilationRepresentation`, `Conditional`, `DefaultAugmentation`, `CompilerMessage`, `RequiresExplicitTypeArguments`, `GeneralizableValue`, `NoDynamicInvocation`, `ReflectedDefinition`, `CompiledName`, `Sealed`, `Abstract`, `ReferenceEquality`, `StructuralEquality`, `StructuralComparison`, `Extern`, `OptionalArgument`, `Optional`, `DefaultParameterValue`) and moving active language semantics out of bracketed attributes into three clean, idiomatic surfaces: (1) `camelCase` comma-delimited **type and module traits** (`type T : struct(...) =`, `module M : ceBuilder =`), paired with `mutable volatile` and trailing `with` field modifiers; (2) **first-class modifiers and types** for compile-time literals (`let literal`), Grade-0 purity (`let gradeZero`), inlined callbacks (`f: inline 'A -> 'B`), and access/passing discipline (`inref<'T>`, `outref<'T>`, `byref<'T>`, `ReadOnlyView<'T>`, `WriteOnlyView<'T>`, `ReadOnlyJsRef<'T>`, immutable-by-default); and (3) **structured `/// @tag:` doc directives** (`@group:`, `@deprecated:`, `@experimental:`, `@unlisted`, `@advanced`) extracted via a lightweight Pass 1a-doc side-channel into existing `.fphg` metadata while keeping prose trivia-invariant. `[<Measure>]` is deliberately left untouched here so RFC 0009 (`dimension` and `measure` with exact scale algebra) replaces it in a single cutover. Only **14 user-usable** `[<...>]` attributes (safety/entry point, CE operations, and foreign FFI/JSIR boundary wiring), `[<Measure>]` (pending RFC 0009), and **3 compiler-reserved** `Clef.Core` prelude markers remain. We explicitly evaluate and reject adopting OxCaml's `@ modes` / `@@ modalities` syntax in place of attributes.

---

## 2. Motivation

Clef inherited F#'s `[<...>]` custom-attribute syntax and accumulated ~55 recognized attributes (`clef/src/Clef.Core/Attributes.clef`, [special-attributes-and-types.md](../spec/special-attributes-and-types.md)). Across `ClefWorkspace` (`1,127` `.clef` files), `[<` appears on **`33,880` lines** and mixes four unrelated concerns under one noisy syntax:

1. **Core type/module semantics and memory representation:** `[<Struct>]`, `[<StructLayout(...)>]`, `[<StructOfArrays>]`, `[<Flags>]`, `[<Measure>]`, `[<CeBuilder>]`, `[<CeFlatYield>]`, `[<NoEquality>]`, `[<RequireQualifiedAccess>]`.
2. **Access, passing, purity, and call-site inlining:** `[<ReadOnly>]`, `[<WriteOnly>]`, `[<ByRef(WriteOnly)>]`, `[<In>]`, `[<Out>]`, `[<NoCopy>]`, `[<Volatile>]`, `[<GradeZero>]`, `[<InlineIfLambda>]`, `[<Literal>]`.
3. **Documentation, API lifecycle, and IDE discovery:** `[<DocGroup(...)>]`, `[<Obsolete(...)>]`, `[<Experimental(...)>]`, `[<Unlisted>]`, `[<Advanced>]`.
4. **External boundary & compiler wiring (payload-bearing):** `[<JsExtern(...)>]`, `[<FidelityExtern(...)>]`, `[<Abi(...)>]`, `[<CeOp(...)>]`, `[<CustomOperation(...)>]`, `[<ClefIntrinsic(...)>]`, `[<EntryPoint>]`, `[<MustUse>]`.

Conflating these four categories produces three concrete problems:

- **Pervasive visual clutter on ordinary Clef constructs.** Everyday definitions wrap core language concepts in CLR-era attribute brackets: `[<Measure>] type m`, `let [<Literal>] MAX = 64`, `([<InlineIfLambda>] f: 'A -> 'B)`, `([<ByRef(WriteOnly)>] ppDb: ...)`, and `CloudEdge` repeating `[<ReadOnly>]` hundreds of times per generated binding file on both `val` declarations and `JsRef<'T>` parameters.
- **Inconsistency with Clef's existing syntax philosophy.** Clef already promoted erasable contracts (`require`, `ensure`, `prove`, `check`, `invariant`, `decreases`), views (`ReadOnlyView<'T>`, `View<'T>`), and grade constraints (`'T : grade S`) to native syntax instead of `[<Requires(...)>]` or `[<Grade(...)>]`. Leaving structs, measures, literals, inline callbacks, and access permissions as `[<...>]` splits the language across two eras of syntax.
- **Misplaced documentation/discovery metadata.** `[<DocGroup>]`, `[<Obsolete>]`, `[<Experimental>]`, `[<Unlisted>]`, and `[<Advanced>]` live directly alongside `///` doc comments that already use `@`-tag directives (`@param`, `@returns`, `@errors`, `@since`), forcing authors to split API documentation across two syntaxes above the same declaration.

---

## 3. Detailed Design

### 3.1 Type and Module Traits (`: trait1, trait2(...)`)

#### Grammar

```fsgrammar
trait-arg :=
    ident '=' trait-arg-val
  | trait-arg-val

trait-arg-val :=
    long-ident
  | int-literal
  | string
  | true | false

trait-item :=
    ident ( '(' trait-arg ( ',' trait-arg )* ')' )?

trait-list :=
    trait-item ( ',' trait-item )*

type-name :=
    access? ident typar-defns? ( ':' trait-list )?

top-module-decl :=
    'module' access? long-ident ( ':' trait-list )? module-elems

module-defn :=
    'module' access? ident ( ':' module-header-clauses )? '=' module-defn-body

module-header-clauses :=
    sig-ref ( ',' trait-list )?
  | trait-list

sig-ref :=
    long-ident ( '<' type ( ',' type )* '>' )?
```

#### Normative Rules

1. **Closed `camelCase` trait vocabulary:** Trait names SHALL be `camelCase` identifiers validated against the compiler's closed built-in trait table. Unrecognized trait names SHALL be rejected at parse/check time. Trait names are contextual after `:` and SHALL NOT become reserved expression identifiers.
2. **Type traits (`type T : ... =`):**
   - `struct` and `struct(layout = Sequential | Explicit | BitPacked, alignment = Natural | CacheLine | Page, pack = 1)` replace `[<Struct>]` and `[<StructLayout(...)>]`. Invalid argument names, invalid `pack`, or unbounded `BitPacked` fields retain existing diagnostics (`CCS8531`, `CCS8532`, `CCS8533`, `CCS8535`).
   - `structOfArrays` and `structOfArrays(alignment = Natural | CacheLine | Page)` replace `[<StructOfArrays>]`.
   - `flags`, `noCopy`, `noEquality`, `noComparison`, `customEquality`, `customComparison`, `requireQualifiedAccess` replace their corresponding `[<...>]` attributes. (Structural equality and comparison remain the default on records, unions, and structs unless opted out via `noEquality`/`noComparison` or overridden via `customEquality`/`customComparison`.)
   - Generic type parameters and `when` constraints precede the type trait list: `type Map<'K, 'V when 'K : comparison> : struct = { ... }`.
   - Abstract types in `signature ... end` MAY carry compatible traits without `=` (e.g., `type Handle : noEquality`).
3. **Module traits and signature coexistence:**
   - Inline `signature ... end` blocks SHALL appear **immediately before** the `module` they seal ([namespace-and-module-signatures.md](../spec/namespace-and-module-signatures.md)). The undocumented inline form `module M : signature ... end =` in `ClefParser.clef` SHALL be retired.
   - Named/parameterized `PascalCase` signatures (e.g., `module IntAddMonoid : Monoid<int> =`) remain valid and MAY be followed by comma-delimited `camelCase` module traits (`module IntAddMonoid : Monoid<int>, gradeZero =`).
   - Top-level file modules MAY carry traits terminated by newline (`module MyLib.Builders : ceBuilder, ceFlatYield`).
   - **Module traits:** `ceBuilder`, `ceFlatYield`, `ceImplicitYield`, `ceAsync`, `ceSeq`, `ceExtends(Base1, Base2, ...)`, `ceExtension(Target)`, `interpolatedHandler`, `requireQualifiedAccess`, `gradeZero`.

#### Examples

```clef
type InterpEntryPacked : struct(layout = BitPacked) = {
    StartOff : int
    Brace    : int
    Kind     : int
} invariant (0 <= Kind && Kind <= 3 && 0 <= Brace && Brace <= 1023)

type DocEntrySoA : structOfArrays(alignment = CacheLine), noCopy = {
    TextOff : View<SourceOffset>
    TextLen : View<SourceOffset>
} invariant (TextLen.Length = TextOff.Length && View.disjoint TextOff TextLen)

type AccessBits : flags =
    | Read  = 1
    | Write = 2

module ResultCe : ceBuilder, ceFlatYield, ceExtends(BaseCe) =
    ...
```

---

### 3.2 Record and Struct Field Modifiers

Field-level `[<VolatileField>]` / `[<Volatile>]`, `[<FieldOffset(...)>]`, and `[<DefaultValue>]` are replaced by:

1. **Prefix `volatile` modifier:** `mutable volatile Field : Type` (contextual after `mutable` / `val` on record and struct fields).
2. **Trailing `with` field modifiers:** `Field : Type with field-mod (',' field-mod)*` inside `{ ... }` or `struct ... end`, supporting `offset(n)` and `defaultValue`.

```fsgrammar
record-field :=
    mutable? volatile? access? ident ':' type ( 'with' field-mod-list )?

field-mod-list :=
    field-mod ( ',' field-mod )*

field-mod :=
    'offset' '(' int-literal ')'
  | 'defaultValue'
```

`with` inside `{ ... }` is LL(1)-unambiguous because type-extension `with member ...` only occurs after the closing `}`.

```clef
type UartRegs : struct(layout = Explicit) = {
    mutable volatile Status : int with offset(0)
    Control                 : int with offset(4), defaultValue
}
```

---

### 3.3 First-Class Modifiers and Inline Function Types

*(Note: `[<Measure>]` is explicitly out of scope for RFC 0008 and remains unchanged until RFC 0009 introduces first-class `dimension` and `measure` declarations with exact scale algebra.)*

#### Compile-Time Literals (`let literal`) and Grade-0 Purity (`let gradeZero`)
- `[<Literal>]` on value bindings is replaced by the contextual binding modifier `let literal`:
  ```clef
  let literal DOC_MAX_ENTRIES = 1024
  ```
- `[<GradeZero>]` is replaced by the module trait `module M : gradeZero` and contextual binding/extern modifier `let gradeZero` / `val gradeZero`:
  ```clef
  let gradeZero pureHash (x: int) : int = x * 31
  ```

#### Inline Callback Parameters (`inline 'A -> 'B`)
- `[<InlineIfLambda>]` is replaced by `inline` in function parameter type position, mirroring `struct (int * int)`:
  ```fsgrammar
  param-type :=
      'inline' type
    | type
  ```
- `inline` binds across the entire arrow chain (`f: inline 'A -> 'B -> 'C` is equivalent to `f: inline ('A -> 'B -> 'C)`). Explicit parentheses `inline ('A -> 'B)` remain valid when nesting an inline function type inside tuples or composite types.
  ```clef
  let inline zipMapColumns<'A, 'B, 'C>
      (a: ReadOnlyView<'A>) (b: ReadOnlyView<'B>) (dst: View<'C>)
      (f: inline 'A -> 'B -> 'C) : unit = ...
  ```

---

### 3.4 Access and Passing Discipline (Eliminating `[<ReadOnly>]` et al.)

`[<ReadOnly>]`, `[<WriteOnly>]`, `[<ByRef>]`, `[<ByRef(ReadOnly|WriteOnly)>]`, `[<In>]`, `[<Out>]`, and `[<NoCopy>]` are removed as attributes:

| Former Attribute Form | Replacement Form |
| :--- | :--- |
| `([<ByRef>] x: 'T)` | `(x: byref<'T>)` |
| `([<ByRef(ReadOnly)>] x: 'T)` / `([<In>] x: 'T)` | `(x: inref<'T>)` |
| `([<ByRef(WriteOnly)>] x: 'T)` / `([<Out>] x: 'T)` | `(x: outref<'T>)` |
| `([<ReadOnly>] xs: View<'T>)` | `(xs: ReadOnlyView<'T>)` |
| `([<WriteOnly>] xs: View<'T>)` | `(xs: WriteOnlyView<'T>)` |
| `([<ReadOnly>] self: JsRef<'T>)` | `(self: ReadOnlyJsRef<'T>)` |
| `[<ReadOnly>] val f ...` / `[<ReadOnly>] let x = ...` | **Omitted** (immutable/read-only by default; return `ReadOnlyView<'T>` / `ReadOnlyJsRef<'T>` where applicable) |
| `([<NoCopy>] x: BigStruct)` | `type BigStruct : struct, noCopy = ...` + `(x: inref<BigStruct>)` |

All existing `AccessLattice.v` non-widening laws (`canConvert accReadOnly accReadWrite = false`, transitive deep `ReadOnly` projection `projectPerm_blocks_nested_mutable_write`) and diagnostics (`CCS8020`, `CCS8021`, `CCS8022`) apply unchanged.

---

### 3.5 Documentation, Lifecycle, and Discovery Tags (`/// @tag:`)

`[<DocGroup>]`, `[<Obsolete>]`, `[<Experimental>]`, `[<Unlisted>]`, and `[<Advanced>]` are removed as attributes and standardized as `///` doc tags under [source-documentation.md §3.2](../spec/source-documentation.md#32-extensible--tag-grammar):

| Former Attribute | New `///` Tag | Syntax | Compiler / Tooling Behavior |
| :--- | :--- | :--- | :--- |
| `[<DocGroup("Name")>]` | `@group:` | `/// @group: Collections` | Groups symbol in `clef doc`, `ClefPak`, IDE outlines |
| `[<Obsolete("msg")>]` | `@deprecated:` | `/// @deprecated: Use View.slice.` | Emits `CCS8902` on call/use + deprecation banner |
| `[<Experimental("msg")>]` | `@experimental:` | `/// @experimental: Pre-1.0 API.` | Emits `CCS8901` on call/use + experimental badge |
| `[<Unlisted>]` | `@unlisted` | `/// @unlisted` *(or `/// @unlisted: reason`)* | Omitted from external LSP completions, `clef doc` indexes, `--llms` |
| `[<Advanced>]` | `@advanced` | `/// @advanced` *(or `/// @advanced: reason`)* | Demoted in LSP completions and `clef doc` |

`[<MustUse>]` / `[<MustUse("reason")>]` **remains an attribute** (`CCS8900`) because discarding a `Result<'T, 'E>` or resource handle is a call-site safety/correctness check, not API documentation or discovery metadata.

#### Extraction Architecture & Trivia Invariance Amendment (Option B)
To preserve CLI `clef build` warnings (`CCS8901`/`CCS8902`) and O(1) cross-package LSP discovery without running Markdown parsing during compilation:

1. During Pass 1a-doc (`FileChecker`), CCS SHALL run a lightweight single-pass scan over the contiguous `///` / `///{ ... }///` doc block immediately preceding each documentable declaration, inspecting **only** lines whose first non-space byte is `'@'` for the 5 fixed prefixes above, and populating the existing `sym.Ext.DocAttr` table (`DocFlag` bitmask + message slices) persisted in `.fphg`.
2. **Digest invariance preserved:** Prose edits inside `///` remain strictly non-semantic trivia and SHALL NOT alter `SemanticRealizationDigest`, `CanonicalProofSupportDigest`, Baker saturation, or ProofKernel verdicts. Adding, removing, or changing one of the 5 structured `@`-tags updates only `DocAttr` metadata and `FileDocs`, never semantic or proof digests.
3. **Rule refinement:** [source-documentation.md §1.4](../spec/source-documentation.md#1-scope-and-design-principles) and [lexical-analysis.md](../spec/lexical-analysis.md) are amended to distinguish free-form documentation prose (100% ignored by compilation) from these 5 standardized `@`-tag metadata headers.

---

### 3.6 Pruned Vestigial F#/CLR/OOP Attributes

A workspace-wide audit across all `1,127` `.clef` files confirmed **`0` declaration uses** for the following 18 F#/CLR/OOP carryover attributes (8 of which were never even recognized by `ClefParser.clef` or `Clef.Core/Attributes.clef`, and `[<Extern>]` appeared only in 2 diagnostic/hover strings). The three CLR optional-parameter attributes (`[<OptionalArgument>]`, `[<Optional>]`, `[<DefaultParameterValue>]`) were likewise unimplemented in `ClefParser.clef` and `Clef.Core`, and their prose is removed from `type-definitions.md`. All 18 SHALL be removed from `special-attributes-and-types.md`, `Clef.Core/Attributes.clef`, and `ClefParser.clef`:

| Pruned Attribute | Reason for Removal |
| :--- | :--- |
| `[<CompilationRepresentation>]` | CLR static-class / `ModuleSuffix` IL artifact; Clef compiles natively without CLR module-class collisions. |
| `[<Conditional>]` | Superseded by Clef's lexical `#if` / `#else` / `#endif` conditional compilation ([lexical-analysis.md](../spec/lexical-analysis.md)). |
| `[<DefaultAugmentation>]` | CLR F# union `IsCase` property-generation suppression; Clef does not emit CLR union augmentation properties. |
| `[<CompilerMessage>]` | Superseded by `/// @deprecated:` (`CCS8902`) and `/// @experimental:` (`CCS8901`). |
| `[<RequiresExplicitTypeArguments>]` | Unused F# inference-tuning knob (0 uses, unimplemented in CCS). |
| `[<GeneralizableValue>]` | CLR F# value-restriction workaround (0 uses, unimplemented in CCS). |
| `[<NoDynamicInvocation>]` | Redundant: Clef has no dynamic invocation by construction. |
| `[<ReflectedDefinition>]` | CLR reflection-based quotation embedding; Clef has no runtime reflection (Zone A pure compiler core). |
| `[<CompiledName>]` | CLR C#-interop renaming relic; native/JS symbol naming is explicit on `[<FidelityExtern("lib", "sym")>]` and `[<JsExtern("sym")>]`. |
| `[<Sealed>]` | OOP inheritance artifact; Clef has no class inheritance. |
| `[<Abstract>]` | OOP abstract-class artifact; opaque types are declared inside `signature ... end`. |
| `[<ReferenceEquality>]` | CLR object-identity relic; Clef has no `obj` / CLR reference-identity equality. |
| `[<StructuralEquality>]`, `[<StructuralComparison>]` | Redundant: structural equality and comparison are already the implicit default unless opted out via `noEquality` / `noComparison`. |
| `[<Extern>]` | Superseded by `[<FidelityExtern(...)>]` and `[<JsExtern(...)>]` (0 declaration uses across `ClefWorkspace`). |
| `[<OptionalArgument>]`, `[<Optional>]`, `[<DefaultParameterValue>]` | CLR optional-parameter interop relics (0 uses, unimplemented in `ClefParser.clef` / `Clef.Core`); optional arguments are declared only with `?x` and received as `'a option`, with no caller-side default parameter values. |

---

### 3.7 Complete Attribute Disposition Table

| Disposition | Items |
| :--- | :--- |
| **Pruned (18 vestigial F#/CLR/OOP attrs)** | `[<CompilationRepresentation>]`, `[<Conditional>]`, `[<DefaultAugmentation>]`, `[<CompilerMessage>]`, `[<RequiresExplicitTypeArguments>]`, `[<GeneralizableValue>]`, `[<NoDynamicInvocation>]`, `[<ReflectedDefinition>]`, `[<CompiledName>]`, `[<Sealed>]`, `[<Abstract>]`, `[<ReferenceEquality>]`, `[<StructuralEquality>]`, `[<StructuralComparison>]`, `[<Extern>]`, `[<OptionalArgument>]`, `[<Optional>]`, `[<DefaultParameterValue>]` |
| **Type traits (`type T : ... =`)** | `struct(...)` *(absorbs `StructLayout`)*, `structOfArrays(...)`, `flags`, `noCopy`, `noEquality`, `noComparison`, `customEquality`, `customComparison`, `requireQualifiedAccess` |
| **Module traits (`module M : ... =`)** | `ceBuilder`, `ceFlatYield`, `ceImplicitYield`, `ceAsync`, `ceSeq`, `ceExtends(...)`, `ceExtension(...)`, `interpolatedHandler`, `requireQualifiedAccess`, `gradeZero` |
| **Field modifiers** | `mutable volatile`, trailing `with offset(n), defaultValue` |
| **First-class modifiers / types** | `let literal`, `let gradeZero` / `val gradeZero`, `inline ('A -> 'B)`, `inref<'T>`, `outref<'T>`, `byref<'T>`, `ReadOnlyView<'T>`, `WriteOnlyView<'T>`, `ReadOnlyJsRef<'T>` |
| **`/// @tag:` directives** | `@group:`, `@deprecated:`, `@experimental:`, `@unlisted`, `@advanced` |
| **Deferred to RFC 0009 (1)** | `[<Measure>]` *(untouched in RFC 0008; replaced once by `dimension`/`measure` in RFC 0009)* |
| **Retained `[<...>]` — User-usable (14)** | **Safety & Entry:** `[<MustUse>]`, `[<EntryPoint>]`<br>**Native FFI / C ABI:** `[<FidelityExtern>]`, `[<Abi>]`, `[<NullTerminated>]`, `[<CountedBy>]`, `[<Callback>]`<br>**JSIR Boundary:** `[<JsExtern>]`, `[<JsAsync>]`, `[<JsExportDefault>]`, `[<JsHostClass>]`, `[<JsBridge>]`<br>**CE Operations:** `[<CeOp>]`, `[<CustomOperation>]` |
| **Retained `[<...>]` — `Clef.Core`-reserved (`CCS0039`, 3)** | `[<ClefCorePrelude>]`, `[<ClefIntrinsic>]`, `[<ClefAttribute>]` |

---

### 3.8 Hard Cutover & Migration Diagnostics

This RFC specifies a **clean hard cutover** (no dual-syntax deprecation window). Any moved attribute (`[<Struct>]`, `[<StructLayout>]`, `[<Literal>]`, `[<ReadOnly>]`, `[<WriteOnly>]`, `[<ByRef>]`, `[<InlineIfLambda>]`, `[<DocGroup>]`, `[<Obsolete>]`, `[<Experimental>]`, `[<Unlisted>]`, `[<Advanced>]`, `[<CeBuilder>]`, etc.) SHALL be rejected at parse time with a dedicated migration diagnostic (`CCS0040 [RemovedAttribute]`) citing the exact replacement syntax (e.g., ``[<Struct>] was replaced by `type Name : struct = ...` ``), and pruned vestigial attributes (`[<Conditional>]`, `[<CompilationRepresentation>]`, `[<DefaultAugmentation>]`, `[<Extern>]`, etc.) SHALL be rejected cleanly rather than silently skipped. `[<Measure>]` remains valid until RFC 0009.

---

## 4. Drawbacks

1. **Coordinated breaking migration across 12 repositories:** Removing these attributes requires updating `clef`, `Farscape`, `CloudEdge` binding generation, `Fidelity.Platform`, `Ranvier`, `Composer`, `clef-vscode`, and `clef-lang-spec` in lockstep.
2. **Contextual modifiers in `ClefParser.clef`:** Contextual recognition of `literal`, `gradeZero`, and `volatile` adds targeted LL(k) lookahead branches in `ClefParser.clef` (each needing explicit ProofKernel contracts and negative tests so ordinary identifiers remain unbroken).
3. **Narrow relaxation of pure-comment isolation:** Having Pass 1a-doc scan 5 `@`-tag prefixes inside `///` means `clef build` is no longer 100% blind to `///` comments. Although prose remains digest-invariant and the scan is ~50–80 lines with zero Markdown parsing, the boundary must be kept strictly closed to those 5 tags so comments never creep into type checking or semantics.
4. **Two annotation mechanisms still exist:** Retaining `[<...>]` for FFI/JSIR/CE-op/wiring metadata means `[<...>]` does not disappear from the language. This is deliberate: payload-heavy external wiring is structurally distinct from core language kinds/traits.

---

## 5. Alternatives Considered

### 5.1 Why We Chose This Over OxCaml’s `@ modes` / `@@ modalities`

We specifically investigated replacing Clef attributes with [OxCaml's mode and modality syntax](https://oxcaml.org/documentation/modes/syntax/) (`@ local unique once ...` on arrow types, parameters, `let` bindings, and `(expr : @ modes)`; `@@ global portable ...` on record/constructor fields and `sig @@ portable ... end`). We rejected it for five concrete, Clef-specific reasons:

1. **OxCaml `@` / `@@` does not replace general attributes—even in OxCaml.**
   OxCaml's grammar (`modes ::= mode | mode modes`) accepts only bare space-delimited axis identifiers—zero strings, integers, enum paths, or `Key = Value` arguments. OxCaml itself retains OCaml's `[@atomic]`, `[@zero_alloc]`, `[@inline]`, `[@@deprecated]`, and `[@@deriving]` attributes alongside `@` / `@@`. In `ClefWorkspace`, **over 91% of the `33,880` `[<` lines** are payload-bearing FFI/JSIR/CE/layout attributes (`[<JsExtern("@cloudflare/actors", "...", Tier = 1)>]`, `[<FidelityExtern("m", "sin", Ret = Float64)>]`, `[<StructLayout(...)>]`, `[<CeOp("...")>]`). Extending `@` to carry arbitrary payloads would destroy OxCaml's mode grammar and collapse into Java/TypeScript decorators (§5.2).

2. **Semantic conflict with Clef's mechanized `AccessLattice` non-widening theorem.**
   In OxCaml, `@@` modalities exist primarily to **cut off or override** deep mode propagation across containers (e.g., `{ g : 'a @@ global }` lets a field escape a `local` record, and `@@ portable` overrides a `nonportable` container). In Clef, deep `ReadOnly` projection is a hard, zero-axiom mechanized invariant (`AccessLattice.v`: `projectPerm_blocks_nested_mutable_write`, `canConvert accReadOnly accReadWrite = false`). Borrowing OxCaml's `@@` syntax while forbidding widening modalities would create a deceptive false friend for anyone familiar with OxCaml.

3. **Annotation gravity vs. Clef's PHG-inferred coeffect architecture.**
   Clef's [Access Kinds](../spec/access-kinds.md), [Memory Regions](../spec/memory-regions.md), [Grade Discipline](../spec/grade-discipline.md), and [Fractional Permissions](../spec/fractional-permissions.md) are deliberately designed as **Program Hypergraph coeffects outside Hindley-Milner generalization**, discharged in disjoint SMT solver families (`QF_LIA`, `QF_BV`, `QF_LRA`, `QF_UF`) so interior Clef code stays free of mode annotations. OxCaml embeds multi-axis mode annotations directly into arrow types (`a * b @ modes -> b @ modes`) and requires 12 surface-syntax implication rules (`global => forkable unyielding`, `immutable => contended`, `@@ global => aliased`) that differ from inference rules. Introducing `@` / `@@` into Clef invites "colored function" signature boilerplate that Clef's PHG architecture was specifically built to avoid.

4. **Lexical and parser friction with Clef's grammar and offside rule.**
   - `@` is already reserved as `op_Append` / `@OP` in [basic-grammar-elements.md](../spec/basic-grammar-elements.md) and [lexical-analysis.md](../spec/lexical-analysis.md) (forcing OxCaml's awkward `(expr : @ modes)` workaround), while `<@ ... @>`, `<@@ ... @@>`, `@"..."`, and `/// @tag:` already overload `@` visually.
   - Even OxCaml's mature Menhir LR parser has well-documented limitations (`fun x y : ty @ modes ->` is unsupported; nested pattern modes `((x @ local), y)` are disallowed; arrow precedence `a -> b -> c @ m` vs `a -> (b -> c) @ m` is a frequent trap).
   - Clef uses indentation-sensitive, semicolon-free records (`type R = { x : int \n y : int }`) and indented trailing contract preambles (`require`/`ensure`) parsed by an arena-allocated LL(k) parser (`ClefParser.clef`). Postfix space-delimited mode lists interact poorly with offside termination and prefix `///` doc attachment.

5. **Our chosen design covers Clef's actual pain points without the baggage.**
   Every concrete `[<...>]` pain point we audited in `ClefWorkspace`—`[<Struct>]`/`[<StructLayout>]`, `[<Measure>]`, `[<Literal>]`, `[<InlineIfLambda>]`, `[<ReadOnly>]`/`[<ByRef>]`, `[<CeBuilder>]`, and `[<DocGroup>]`/`[<Obsolete>]`—is solved cleanly by native `:` traits, `measure`/`literal`/`gradeZero`/`inline`, nominal access/ref types (`inref`/`outref`/`byref`/`ReadOnlyView`/`ReadOnlyJsRef`), and `/// @tag:`, with zero `@` operator collisions and zero mode-system complexity.

### 5.2 Prefix `@Attr(...)` Decorators (Swift / Python / TypeScript Style)
Replacing `[<Name(args)>]` globally with `@Name(args)` shortens punctuation from 4 characters to 1, but is purely cosmetic: it preserves the exact conceptual muddle between language semantics, FFI wiring, and doc metadata, forces churn across all `27,481` `CloudEdge` `[<JsExtern>]` lines for zero semantic benefit, loses OxCaml's arrow-level expressiveness, and collides visually with `/// @tag:` doc directives and `@"..."` verbatim strings.

### 5.3 Status Quo (`[<...>]` Everywhere)
Keeps zero migration cost, but leaves core language semantics (`Struct`, `Measure`, `Literal`, `InlineIfLambda`, `ByRef`, `ReadOnly`, `CeBuilder`) trapped in verbose CLR-style attributes and splits API documentation across `[<DocGroup>]`/`[<Obsolete>]` and `/// @param:`.

### 5.4 Strict Tooling-Only `/// @tag:` Extraction (No Pass 1a-doc Side-Channel)
Keeping `clef build` 100% blind to `///` preserves strict trivia invariance in the compiler core, but drops `CCS8901` (`@experimental:`) and `CCS8902` (`@deprecated:`) from CLI builds and CI pipelines, forcing `clef-lsp` to load external `clef.doc.v1` JSON for cross-package completions. Because Option B reuses the existing `sym.Ext.DocAttr` / `.fphg` layout in ~50–80 lines without touching semantic or proof digests, Option B provides strictly better ergonomics at negligible cost.

---

## 6. Impact and Migration

### 6.1 Measured Workspace Footprint

Across `ClefWorkspace` (`1,127` `.clef` files), current `[<` usage breaks down as follows:

| Repository | `.clef` Files | Total `[<` Lines | Primary Impact of RFC 0008 |
| :--- | ---: | ---: | :--- |
| **`CloudEdge`** | 269 | 27,481 | Generator update: `[<ReadOnly>]` params → `ReadOnlyJsRef<'T>`, drop decl-level `[<ReadOnly>]`; `[<JsExtern>]` lines **unchanged** |
| **`Fidelity.Platform`** | 241 | 3,543 | `[<Literal>]` → `let literal`, `[<Flags>]` / `[<RequireQualifiedAccess>]` → traits; `[<FidelityExtern>]`/`[<Abi>]` **unchanged** |
| **`clef`** | 213 | 839 | Compiler/core/tests cutover (`[<Literal>]`, `[<Struct>]`, `[<CeBuilder>]`, `[<InlineIfLambda>]`, `[<ByRef>]`, `[<DocGroup>]`/`[<Obsolete>]`, 7 `module M : signature` tests) |
| **`Ranvier`** | 117 | 758 | CE builders (`module : ceBuilder`), `[<Struct>]`, `[<Literal>]` |
| **`Composer`** | 206 | 509 | `[<Struct>]`, `[<StructLayout>]`, `[<Literal>]`, CE builders |
| **`Fidelity.PHG`, `Clef.CommandLine`, `Farscape`, `Fidelity.Data`, `BAREWire`, `ClefPak`, `Alex`** | 78 | 750 | `[<Struct>]`, `[<Literal>]`, `Farscape` emitter update (`[<ByRef(WriteOnly)>]` → `outref<'T>`) |
| **`clef-lang-spec/spec/*.md`** | 67 chapters | 258 lines | Normative grammar + examples across the 13 affected chapters |
| **`clef-lang-spec/theories/*.v`** | 93 modules | 0 lines | Zero attribute-syntax references; `AccessLattice.v` and all 93 Rocq modules remain valid unchanged |

### 6.2 Toolchain & Verification Rollout
1. **Specification (`clef-lang-spec`):** Amend the 13 affected chapters (leaving `units-of-measure.md` and `grade-discipline.md` untouched for RFC 0009); verify via `build.ps1 ci` and `extraction-drift-gate`.
2. **Compiler & Prelude (`clef`):**
   - `Clef.Arena` (`Utf8Lexer.clef`, `ClefParser.clef`): add `: trait-list` on `type`/`module`, `mutable volatile` + trailing `with` on fields, `measure` decls + `'P : measure`, `let literal`, `let gradeZero`, `inline` param function types, retire `module M : signature ... end =`, and emit migration diagnostics for removed attributes.
   - `Clef.Compiler.Service`: add `inref<'T>`/`outref<'T>`/`ReadOnlyJsRef<'T>`/`WriteOnlyView<'T>` resolution in `TypeResolution.clef`, add Pass 1a-doc 5-tag scanner into `sym.Ext.DocAttr` in `FileChecker.clef`, update `SourceDocs.clef` for `@group:`/`@deprecated:`/`@experimental:`/`@unlisted`/`@advanced`.
   - `Clef.Core`: update `Attributes.clef`, `Collections.clef`, `StructOfArrays.clef`.
   - `Clef.LSP` & `clef-vscode`: update hover/completion rendering and `syntaxes/clef.tmLanguage.json`.
3. **Code Generators & Downstream Repos:** Update `Farscape` and `CloudEdge` binding generators and regenerate bindings; migrate remaining hand-written `.clef` files and test suites (`clef-arena-compiler-suite`, `clef-arena-syntax-suite`, `clef-arena-diff-fuzzer`, `barewire-suite`).

---

## 7. Unresolved Questions

1. **Exact migration diagnostic codes:** Confirm dedicated `CCS` error codes (`CCS0040 [RemovedAttribute]`, `CCS0041 [UnknownTrait]`) in `Diagnostics.clef` and `special-attributes-and-types.md`.
2. **Read-only foreign handle representation:** Confirm whether `CloudEdge` prefers a distinct nominal `ReadOnlyJsRef<'T>` (mirroring `ReadOnlyView<'T>`) or a two-parameter handle `JsRef<'Access, 'T>`—note that `ReadOnlyJsRef<'T>` matches `ReadOnlyView<'T>` and `inref<'T>` directly with zero access-kind type arguments.
3. **Future higher-order modal polymorphism:** Addressed separately via RFD 0009 / RFD 0010 (favoring PHG-inferred product-lattice coeffects + RFC 0008 traits/modifiers + `inline 'A -> 'B` over postfix `@` / `@@` mode syntax).
