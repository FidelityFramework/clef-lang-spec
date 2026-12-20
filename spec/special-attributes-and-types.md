---
title: "Special Attributes and Types"
weight: 175
category: Language
status: normative
---

This chapter describes attributes and types that have special significance to the Clef compiler.

Following [RFC 0008](../rfcs/rfc-0008-attribute-rationalization.md), the bracketed `[<...>]` attribute surface is reserved for **payload-bearing boundary wiring, call-site safety, entry points, and computation-expression operations**. Core type and module semantics, field modifiers, literals, purity, inlined callbacks, access discipline, and documentation/lifecycle metadata are expressed through native syntax instead (see [Moved Attributes and Their Native Surfaces](#moved-attributes-and-their-native-surfaces)).

## Custom Attributes Recognized by Clef

The Clef compiler recognizes exactly the following attributes. Any other attribute name that collides with a moved or pruned attribute is rejected (`CCS0040`); see [Removed Attribute Diagnostics](#removed-attribute-diagnostics).

### Retained User-Usable Attributes

These **14** attributes are the complete user-usable `[<...>]` vocabulary:

| Category | Attribute | Description |
| --- | --- | --- |
| Safety & Entry | `[<MustUse>]` / `[<MustUse(...)>]` | Applied to a type or function; instructs CCS and `clef-lsp` to warn (`CCS8900`) if a caller silently discards the return value without binding or explicitly passing it to `ignore`. Retained as an attribute because discarding a `Result<'T, 'E>` or resource handle is a call-site correctness check, not documentation metadata. |
| Safety & Entry | `[<EntryPoint>]` | Indicates that a function is the program's entry point. See [Entry Point Attribute](#entry-point-attribute). |
| Native FFI / C ABI | `[<FidelityExtern(...)>]` | Declares a bodyless `val` as a native foreign-extern binding naming its library and symbol ([FFI Boundary Semantics](ffi-boundary.md)). |
| Native FFI / C ABI | `[<Abi(...)>]` | Selects the C calling convention / ABI class for a foreign-extern binding ([FFI Boundary Semantics](ffi-boundary.md)). |
| Native FFI / C ABI | `[<NullTerminated>]` | Marks a foreign `string`/buffer parameter or result as NUL-terminated at the C boundary. |
| Native FFI / C ABI | `[<CountedBy(...)>]` | Ties a foreign buffer parameter to the parameter that carries its element count. |
| Native FFI / C ABI | `[<Callback>]` | Marks a flat-closure parameter as a foreign-callable callback at the C boundary. |
| JSIR Boundary | `[<JsExtern(...)>]` | Declares a bodyless `val` as a JavaScript host binding ([JavaScript Boundary Semantics](javascript-boundary.md)). |
| JSIR Boundary | `[<JsAsync>]` | Marks a JavaScript host binding as Promise-returning for async lowering. |
| JSIR Boundary | `[<JsExportDefault>]` | Exports the annotated binding as the JavaScript module's default export. |
| JSIR Boundary | `[<JsHostClass(...)>]` | Binds an opaque `JsRef<'T>` handle type to a JavaScript host class. |
| JSIR Boundary | `[<JsBridge(...)>]` | Declares a generated JavaScript bridge shim for a host binding. |
| CE Operations | `[<CeOp("...")>]` | Names a computation-expression builder operation ([Computation Expressions](computation-expressions.md)). |
| CE Operations | `[<CustomOperation("...")>]` | Declares a computation-expression custom operation keyword ([Computation Expressions](computation-expressions.md)). |

Together with the 3 `Clef.Core`-reserved markers below, the retained set comprises **14 user-usable + 3 `Clef.Core`-reserved** attributes. `[<Measure>]` is **not** retained: [RFC 0011](../rfcs/rfc-0011-dimension-and-measure.md) completed the final deferred item of RFC 0008 by replacing it with contextual `dimension` and `measure` declarations and sort-qualified generic parameters (`<dimension 'D>`, `<measure 'U>`, `<measure 'U : D>`); see [Units of Measure](units-of-measure.md) and [Moved Attributes and Their Native Surfaces](#moved-attributes-and-their-native-surfaces).

> **NORMATIVE**: The F# `[<AutoOpen>]` attribute is rejected by CCS. Module re-exports SHALL be
> explicit; an `open` declaration in the consuming file is required to bring module contents into
> scope. This eliminates implicit-scope-injection behavior that complicates name resolution and
> code review. Code that applies `[<AutoOpen>]` is not Clef-conformant; CCS reports a diagnostic
> and rejects the input.

### Compiler-Reserved Prelude Attributes (`Clef.Core`)

The compiler's installed standard prelude project (`Clef.Core`) declares documented `val`
signatures for compiler-native intrinsics and recognized attributes using these **3** markers:

| Attribute | Description |
| --- | --- |
| `[<ClefCorePrelude>]` | Marks a `Clef.Core` prelude module. |
| `[<ClefIntrinsic("...")>]` | Binds a prelude `val` signature to a compiler-native intrinsic. |
| `[<ClefAttribute("...")>]` | Declares a compiler-recognized attribute signature in the prelude. |

These three markers are reserved exclusively for `Clef.Core`; applying them in user code SHALL be
rejected by CCS (`CCS0039` `CoreRestrictedAttribute`), preserving the prohibition against
user-defined implicit scope injection.

### Moved Attributes and Their Native Surfaces

The following former attributes are **not** attributes in Clef. Each is expressed by the native surface shown; applying the bracketed form SHALL be rejected with `CCS0040 [RemovedAttribute]` citing the replacement.

| Former Attribute | Native Surface | Governing Chapter |
| --- | --- | --- |
| `Struct`, `StructLayout(...)` | Type trait `type T : struct` / `struct(layout = Sequential \| Explicit \| BitPacked, alignment = Natural \| CacheLine \| Page, pack = 1) =` | [Type Definitions](type-definitions.md#type-traits) |
| `StructOfArrays` | Type trait `structOfArrays` / `structOfArrays(alignment = ...)` | [Type Definitions](type-definitions.md#type-traits) |
| `NoCopy`, `NoEquality`, `NoComparison`, `CustomEquality`, `CustomComparison`, `RequireQualifiedAccess` | Type traits `noCopy`, `noEquality`, `noComparison`, `customEquality`, `customComparison`, `requireQualifiedAccess` (`requireQualifiedAccess` is also a module trait) | [Type Definitions](type-definitions.md#type-traits), [Namespaces and Modules](namespaces-and-modules.md) |
| `VolatileField` / `Volatile` | Field modifier `mutable volatile Field : T` | [Type Definitions](type-definitions.md#field-modifiers) |
| `FieldOffset(n)` | Trailing field modifier `Field : T with offset(n)` | [Type Definitions](type-definitions.md#field-modifiers) |
| `Flags`, `DefaultValue` | Pruned: all integer enumerations support bitwise operations directly; every record literal names every field explicitly | [Type Definitions](type-definitions.md#enum-type-definitions), [Type Definitions](type-definitions.md#field-modifiers) |
| `CeBuilder`, `CeFlatYield`, `CeImplicitYield`, `CeAsync`, `CeSeq`, `CeExtends(...)`, `CeExtension(...)`, `InterpolatedHandler` | Module traits `module M : ceBuilder, ceFlatYield, ceImplicitYield, ceAsync, ceSeq, ceExtends(...), ceExtension(...), interpolatedHandler =` | [Computation Expressions](computation-expressions.md) |
| `Literal` | Binding modifier `let literal NAME = ...` | [Namespaces and Modules](namespaces-and-modules.md) |
| `GradeZero` | Binding modifier `let gradeZero` / `val gradeZero`; module trait `gradeZero` | [Namespaces and Modules](namespaces-and-modules.md) |
| `InlineIfLambda` | Inline function parameter type `f: inline 'A -> 'B` | [Inline Callback Parameters](#inline-callback-parameters) |
| `ByRef`, `ByRef(ReadOnly)` / `In`, `ByRef(WriteOnly)` / `Out` | `byref<'T>`, `inref<'T>`, `outref<'T>` | [Access Kinds](access-kinds.md#access-and-passing-types) |
| `ReadOnly`, `WriteOnly` (on parameters) | `ReadOnlyView<'T>`, `WriteOnlyView<'T>`, `ReadOnlyJsRef<'T>`; omitted on declarations (immutable by default) | [Access Kinds](access-kinds.md#access-and-passing-types) |
| `DocGroup(...)`, `Obsolete(...)`, `Experimental(...)`, `Unlisted`, `Advanced` | `/// @group:`, `/// @deprecated:`, `/// @experimental:`, `/// @unlisted`, `/// @advanced` | [Source Documentation §3.2](source-documentation.md#32-extensible--tag-grammar) |
| `Measure` (on a type or generic parameter) | Contextual declaration `measure Name` / `measure Name : D = r * e` (with `dimension D`); sort-qualified parameter `<measure 'U>` / `<measure 'U : D>` ([RFC 0011](../rfcs/rfc-0011-dimension-and-measure.md)) | [Units of Measure](units-of-measure.md#measure-definitions) |
| `RpcPriority(n)`, `SupervisedRpc(...)` | Typed calls `Actor.postAndReplyWithPriority priority target req` and `Actor.postAndReplySupervised timeout target req` (RFC 0011 `int<ms>`) | [Synchronous RPC and Wait Classification](synchronous-rpc-liveness.md#typed-rpc-surface) |
| `IncrementalCutoff` | Typed cutoff function parameter or `signature ... end` `cutoff` member | [Incremental Computation §5.2](incremental-computation.md#52-cutoff-semantics) |

Type and module trait names are `camelCase` identifiers drawn from a **closed** compiler trait table. They are contextual after `:` in a `type` or `module` header and SHALL NOT become reserved identifiers; an unrecognized trait name SHALL be rejected with `CCS0041 [UnknownTrait]`.

### Pruned Vestigial Attributes

The following **18** F#/CLR/OOP carryover attributes have no meaning in Clef and are not recognized. Applying any of them SHALL be rejected (`CCS0040 [RemovedAttribute]`) rather than silently skipped:

| Pruned Attribute | Reason |
| --- | --- |
| `CompilationRepresentation` | CLR static-class / module-suffix IL artifact; Clef compiles natively without module-class collisions. |
| `Conditional` | Superseded by lexical `#if` / `#else` / `#endif` conditional compilation ([Lexical Analysis](lexical-analysis.md)). |
| `DefaultAugmentation` | CLR union helper-member generation switch; Clef emits no CLR augmentation members. |
| `CompilerMessage` | Superseded by `/// @deprecated:` (`CLEF2003`) and `/// @experimental:` (`CLEF2002`). |
| `RequiresExplicitTypeArguments` | Unused inference-tuning knob; unimplemented in CCS. |
| `GeneralizableValue` | CLR value-restriction workaround; unimplemented in CCS. |
| `NoDynamicInvocation` | Redundant: Clef has no dynamic invocation by construction. |
| `ReflectedDefinition` | Reflection-based quotation embedding; Clef has no runtime reflection. |
| `CompiledName` | CLR renaming relic; native and JavaScript symbol names are explicit on `[<FidelityExtern(...)>]` and `[<JsExtern(...)>]`. |
| `Sealed` | OOP inheritance artifact; Clef has no class inheritance. |
| `Abstract` | OOP abstract-class artifact; opaque types are declared inside `signature ... end`. |
| `ReferenceEquality` | Object-identity relic; Clef has no reference-identity equality. |
| `StructuralEquality`, `StructuralComparison` | Redundant: structural equality and comparison are the implicit default unless opted out via `noEquality` / `noComparison`. |
| `Extern` | Superseded by `[<FidelityExtern(...)>]` and `[<JsExtern(...)>]`. |
| `OptionalArgument`, `Optional`, `DefaultParameterValue` | CLR optional-parameter interop relics; optional arguments are declared only with `?x` and received as `'a option`, and Clef has no caller-side default parameter values. |

### Removed Attribute Diagnostics

RFC 0008 is a **hard cutover** with no dual-syntax deprecation window.

| Code | Name | Condition |
| --- | --- | --- |
| `CCS0040` | `RemovedAttribute` | A moved attribute (for example `[<Struct>]`, `[<StructLayout>]`, `[<Literal>]`, `[<ReadOnly>]`, `[<WriteOnly>]`, `[<ByRef>]`, `[<InlineIfLambda>]`, `[<Measure>]`, `[<DocGroup>]`, `[<Obsolete>]`, `[<Experimental>]`, `[<Unlisted>]`, `[<Advanced>]`, `[<CeBuilder>]`) or a pruned vestigial attribute is applied. The diagnostic SHALL cite the exact replacement syntax where one exists (for example ``[<Struct>] was replaced by `type Name : struct = ...` ``). |
| `CCS0041` | `UnknownTrait` | A `type` or `module` header names a trait (or trait argument name) outside the closed built-in trait table. |

RFC 0011 extends the same hard cutover to `[<Measure>]`: applying it SHALL be rejected with `CCS0040` citing `measure Name` (declarations) or `<measure 'U>` (generic parameters).

### Memory and Layout Traits

Memory layout for native compilation is controlled by type traits and field modifiers ([Type Definitions](type-definitions.md#type-traits)):

| Surface | Description |
| --- | --- |
| `struct(...)` trait | Pure single-struct representation metadata (SHALL NEVER add, remove, or alter public members or constructors). Supports `layout = Sequential` (default, optional `pack = 1`), `layout = Explicit` (with per-field `with offset(n)`), and `layout = BitPacked` (declaration-local MSB-first biased-unsigned packing into a legal carrier `i<C>`, disallowing per-field `byref<'T>` with `CCS8533`). Optional `alignment = Natural \| CacheLine \| Page` binds the NTU alignment dimension. Invalid arguments emit `CCS8535`; unbounded fields emit `CCS8531`; `W > platform.Register` on CPU/WASM/GPU/AIE/JSIR emits `CCS8532`. |
| `with offset(n)` | On a field within a `struct(layout = Explicit)` type, specifies the byte offset of the field from the start of the struct. |
| `mutable volatile` | On a mutable field, indicates that accesses to the field use volatile memory semantics. Essential for memory-mapped I/O and peripheral access. |

> **Clef Note**: The `struct(layout = ...)` trait and `with offset(n)` field modifier are critical for defining types that must match specific memory layouts, such as hardware register descriptors or wire protocol structures. See [Memory Regions](memory-regions.md) for memory placement semantics.

### Inline and Optimization Modifiers

| Keyword / Form | Description |
| --- | --- |
| `inline` | On a function definition, enables body expansion at call sites. See [Inline Functions and Escape Analysis](#inline-functions-and-escape-analysis). |
| `f: inline 'A -> 'B` | On a function or member parameter, requests specialization for the supplied callback. See [Inline Callback Parameters](#inline-callback-parameters). |

#### Inline Callback Parameters

```fsgrammar
inline-function-type :=
    'inline' function-type
    'inline' '(' function-type ')'
```

The implementation shall accept an `inline-function-type` in a function or member
parameter annotation, including an annotation on a parameter grouped with others in
a tuple. It shall specialize the call site when the supplied callback is known.
The annotation replaces `[<InlineIfLambda>]`. The production `function-type` is
defined in [Types and Type Constraints](types-and-type-constraints.md).
In both alternatives above, the leading `inline` supplies the modifier
for the entire function type. The nested `function-type` shall omit its
optional `inline`.

The implementation shall bind `inline` to the entire right-associative function type.
Thus `inline 'A -> 'B -> 'C` and `inline ('A -> 'B -> 'C)` denote the same annotation.

A program shall not use an `inline-function-type` in any other position, including
a return type, a stored record field or a union case field (`CLEF6014`).

**EXAMPLE 1**  The callback `f` takes two curried arguments.

```clef
let inline zipMapColumns<'A, 'B, 'C>
    (a: ReadOnlyView<'A>) (b: ReadOnlyView<'B>) (dst: View<'C>)
    (f: inline 'A -> 'B -> 'C) : unit = ...
```

**EXAMPLE 2**  Both components of the tuple parameter carry callback annotations.

```clef
let pair ((f: inline 'A -> 'B), (g: inline 'B -> 'C)) x = g (f x)
```

**EXAMPLE 3**  Each of the following declarations produces `CLEF6014`.

```clef
type Bad = { Cb: inline int -> int }
let bad () : inline int -> int = fun x -> x
```

#### Inline Functions and Escape Analysis

In Clef, the `inline` keyword has additional semantic significance beyond performance optimization. When a function is marked `inline`, CCS (Clef Compiler Service) captures its body for **transparent expansion** at call sites. This is one of the tools that keeps a scope-bounded value valid at its use site.

**Storage follows lifetime class, not the fact of escaping**: A value's storage is selected by its lifetime class, not by a binary "does it escape" test. There are four lifetime classes, and a value that outlives its defining scope does not automatically need the heap. See [Closure Representation §2.3, §3.3](closure-representation.md#33-escape-analysis) for the authoritative model.

1. **scope-bounded** rides the stack (`memref.alloca`); it is valid only while the defining frame is alive.
2. **region-bounded** lives in a region or arena and is valid for the region's extent.
3. **program-lifetime** goes to static storage: mutable in `Sram`, immutable in `Flash`, emitted as a `memref.global` (`.bss`). It is constructed once, held to program end, and never freed. This is not the heap.
4. **genuinely-dynamic** goes to the heap. On a freestanding no-heap target this class does not exist, so a value that classifies as dynamic there is a compile-time lifetime error, not a silent heap allocation.

`inline` addresses class 1. A scope-bounded stack buffer that a function returns a view into would dangle once the frame is deallocated; expanding the body at the call site lifts the buffer into the caller's frame so the view stays valid. A value that instead escapes to program lifetime does not need inlining or the heap. It classifies as program-lifetime and goes to static storage.

**The scope-bounded escape**: A function fills a scope-bounded stack buffer and
returns a `string` view over it. If the buffer remains in the callee's frame, the
returned view would outlive its storage. The compiler must establish a valid
lifetime and placement or diagnose the escape; it must not emit a dangling view.

```fsharp
// Rejected if the buffer remains scope-bounded to readln's frame
let readln () : string =
    let buffer = Array.zeroCreate<byte> 256      // scope-bounded, in readln's frame
    let len = readLineInto buffer 256
    String.ofUtf8 buffer[0 .. len - 1]           // returned view requires longer-lived storage

let hello() =
    let name = readln()  // requires an established lifetime for the returned view
    greet name
 
```

**Lifting the buffer with `inline`**: Marking the function `inline` causes CCS to expand the body at the call site, lifting the scope-bounded buffer into the caller's frame:

```fsharp
// WITH inline - the buffer is lifted to the caller's frame
let inline readln () : string =
    let buffer = Array.zeroCreate<byte> 256
    let len = readLineInto buffer 256
    String.ofUtf8 buffer[0 .. len - 1]

let hello() =
    // AFTER inline expansion, semantically becomes:
    let buffer = Array.zeroCreate<byte> 256      // Now in hello's frame!
    let len = readLineInto buffer 256
    let name = String.ofUtf8 buffer[0 .. len - 1]  // view valid through hello's scope
    greet name                                      // Safe - hello's frame is alive
 
```

**When to Use `inline` for Escape Analysis**:

`inline` applies to the scope-bounded class. Mark a function `inline` when it:
1. Fills a scope-bounded stack buffer (a bounded stack array)
2. Returns a view (like `string`, a `memref<?xi8>`) over that buffer
3. Has a caller that needs the returned value to remain valid past the call

This pattern is common in platform libraries (e.g., `Console.readln`) where the implementation detail of stack buffering should be transparent to application code. A value that instead needs to outlive every caller is not a candidate for inlining: it classifies as program-lifetime and is placed in static storage, or as region-bounded and placed in an arena.

> **Design Note**: This mechanism supports Level 1 (Implicit) memory management from the [Memory Regions](memory-regions.md) design - developers write standard F# code while the compiler places each value by its lifetime class. Inline expansion is the tool for the scope-bounded class; static storage and arenas cover values that outlive their defining scope.

### Entry Point Attribute

| Attribute | Description |
| --- | --- |
| `[<EntryPoint>]` | Indicates that a function is the program's entry point. The function must have type `array<string> -> int`. Only one function in the last compilation file may have this attribute. See [Program Structure and Execution](program-structure-and-execution.md#explicit-entry-point). |

### Platform Binding Notes

> **Clef Note**: Clef does not use `DllImport` or P/Invoke. Platform operations use **CCS intrinsics** (`Sys.write`, `Mmio.store`, etc.) which are recognized by module pattern and compiled to platform-specific code. Register access uses the width-typed `Mmio` handle; there is no user-facing raw-pointer store. External library bindings use **quotation semantic carriers**. See [Platform Bindings](platform-bindings.md).

### Device Access and Memory Region Contracts

Memory-mapped hardware registers are declared via compile-time `DeviceRegion`, `DeviceRegister`, `DeviceMapping`, and `DeviceGrant` descriptors and bound through opaque `Mmio.bind8/16/32` handles rather than pointer-typed struct attributes. See [Platform Predicates §4](platform-predicates.md#4-device-access-consumer), [Memory Regions](memory-regions.md), and [Access Kinds](access-kinds.md).

## Custom Attributes Emitted by Clef

The Clef compiler emits the following information as part of compilation:

| Information | Description |
| --- | --- |
| Debug symbols | Source location information for debugging, emitted in platform-native debug format (DWARF on Linux/macOS, PDB on Windows). |
| Compilation mapping | Metadata indicating how compiled constructs correspond to Clef source constructs. |

> **Clef Note**: Debug information is provided through native debug formats (DWARF on Linux/macOS, PDB on Windows).

## Error Conditions in Clef

> **Clef Note**: Clef uses the `Result<'T, 'E>` type for explicit error handling rather than exceptions. Operations that can fail return `Result` values. The following describes how traditional exception scenarios are handled.

### Arithmetic Errors

| Condition | Clef Handling |
| --- | --- |
| Division by zero (integer) | Partial operation with required proof obligation (`divisor <> 0`). Discharged at compile time or guarded explicitly with `check divisor <> 0 then ... else ...`; an undischarged obligation is refused at compile time (no silent trap or configuration fallback). |
| Arithmetic overflow (checked context) | Proven within the selected width range at compile time or guarded explicitly via `check ... then ... else ...`; wrapping arithmetic is explicit. |

### Array and Memory Errors

| Condition | Clef Handling |
| --- | --- |
| Index out of bounds | Partial operation with required proof obligation (`0 <= i && i < len`). Discharged at compile time or guarded explicitly with `check ... then ... else ...`; an undischarged obligation is refused at compile time (no implicit bounds-checking trap configuration). |
| Null reference | **Cannot occur** - Clef is null-free by construction. All references are valid. |
| Out of memory | Platform-dependent behavior. Stack allocation may cause stack overflow. Arena allocation failures are explicit. |

### Type Errors

| Condition | Clef Handling |
| --- | --- |
| Invalid cast | **Cannot occur** - All type conversions are verified at compile time. |
| Type mismatch | **Cannot occur** - Type system prevents type mismatches statically. |

### Stack Overflow

Stack overflow can occur with deeply recursive functions. Clef provides:
- Tail call optimization to prevent stack growth for tail-recursive functions
- Compile-time analysis to warn about potentially unbounded recursion
- Platform-specific stack size configuration

> **Clef Note**: The absence of `NullReferenceException`, `InvalidCastException`, and similar runtime type errors is a fundamental property of Clef's null-free, [statically verified type system](types-and-type-constraints.md).

## Platform-Specific Types

Platform-word integers are written as `int` values bound to the platform's `Pointer` width at FFI and platform boundaries (width-named aliases such as `nativeint` and `unativeint` are rejected per [Native Type Universe](native-type-universe.md) and `CCS8706`), alongside opaque `Mmio` register handles and `CHandle<'T>` foreign handles.

> **Clef Note**: Clef has no user-denotable raw-pointer surface and no `Ptr.*` pointer-arithmetic module. `nativeptr<'T>`, `voidptr`, `NativePtr.*`, and the `fixed`/`stackalloc`/`&&` forms are not available in Clef source, neither in interior code nor at a binding boundary. Pointers exist strictly below the portable MLIR witness boundary inside target backends. Use the sanctioned surface instead: bounded arrays and views (`array<'T>`, `View<'T>`, `ReadOnlyView<'T>`) for buffers, opaque `Mmio.bind8/16/32` handles for hardware registers, opaque `CHandle<'T>` for pointers returned from C bindings, and flat closures for callables. On a freestanding no-heap target there is no FFI boundary (no libc, no `malloc`), so no binding-boundary handle arises there at all.

### Sanctioned Views and Access Coeffects

Memory references carry region and access coeffects without exposing raw pointer arithmetic:

- `ReadOnlyView<'T>` — borrowed read-only view (`ReadOnly` access; `memref<?xT>`).
- `View<'T>` — borrowed writable view (`ReadWrite` access; `memref<?xT>`).
- `WriteOnlyView<'T>` — borrowed write-only view (`WriteOnly` access; `memref<?xT>`).
- `inref<'T>`, `outref<'T>`, `byref<'T>` — by-reference parameter passing with `ReadOnly`, `WriteOnly`, and `ReadWrite` access respectively (replacing the former `[<ByRef(...)>]`, `[<In>]`, and `[<Out>]` attributes).
- `ReadOnlyJsRef<'T>` — read-only JavaScript host handle at JSIR boundaries (`ReadOnly` narrowing of `JsRef<'T>`).
- `Mmio` handles (`Mmio.bind8/16/32`) — opaque register handles checked against `DeviceRegister` and `DeviceGrant` permissions (`ReadOnly`, `WriteOnly`, `ReadWrite`).
- `CHandle<'T>` — opaque, non-arithmetic, non-dereferenceable foreign handle at C FFI boundaries.

See [Access Kinds](access-kinds.md) and [Memory Regions](memory-regions.md) for details.
