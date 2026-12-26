---
title: "Special Attributes and Types"
weight: 175
category: Language
status: normative
---

Bracketed attributes (`[<...>]`) specify boundary bindings, call-site safety,
entry points and computation-expression operations. Other properties have
[native syntax](#moved-attributes-and-their-native-surfaces).

## Custom Attributes Recognized by Clef

The compiler shall recognize only the attributes listed below.
[Removed Attribute Diagnostics](#removed-attribute-diagnostics) specifies
the diagnostics for removed forms.

### Retained User-Usable Attributes

A user program may apply the following 14 attributes.

| Category | Attribute | Description |
| --- | --- | --- |
| Safety & Entry | `[<MustUse>]` / `[<MustUse(...)>]` | On a type or function, requires CCS and `clef-lsp` to warn (`CCS8900`) if the caller discards the return value without binding it or explicitly passing it to `ignore`. |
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

CCS shall reject `[<AutoOpen>]`. Module re-exports shall be explicit.
Bringing module contents into scope requires an `open` declaration in
the consuming file.

### Compiler-Reserved Prelude Attributes (`Clef.Core`)

The compiler's installed standard prelude project (`Clef.Core`) declares documented `val`
signatures for compiler-native intrinsics and recognized attributes using these **3** markers:

| Attribute | Description |
| --- | --- |
| `[<ClefCorePrelude>]` | Marks a `Clef.Core` prelude module. |
| `[<ClefIntrinsic("...")>]` | Binds a prelude `val` signature to a compiler-native intrinsic. |
| `[<ClefAttribute("...")>]` | Declares a compiler-recognized attribute signature in the prelude. |

CCS shall reject any of these three markers outside `Clef.Core`
(`CCS0039 [CoreRestrictedAttribute]`).

### Moved Attributes and Their Native Surfaces

The implementation shall reject the bracketed form of each attribute in this
table with `CLEF6003 [RemovedAttribute]` and cite the corresponding native
syntax where available.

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
| `Measure` (on a type or generic parameter) | Contextual declaration `measure Name` / `measure Name : D = r * e` (with `dimension D`); sort-qualified parameter `<measure 'U>` / `<measure 'U : D>` | [Units of Measure](units-of-measure.md#measure-definitions) |
| `RpcPriority(n)`, `SupervisedRpc(...)` | Typed calls `Actor.postAndReplyWithPriority priority target req` and `Actor.postAndReplySupervised timeout target req` ([`int<ms>` duration](units-of-measure.md)) | [Synchronous RPC and Wait Classification](synchronous-rpc-liveness.md#typed-rpc-surface) |
| `IncrementalCutoff` | Typed cutoff function parameter or `signature ... end` `cutoff` member | [Incremental Computation §5.2](incremental-computation.md#52-cutoff-semantics) |

Type and module trait names are `camelCase` identifiers drawn from a **closed** compiler trait table. They are contextual after `:` in a `type` or `module` header and SHALL NOT become reserved identifiers; an unrecognized trait name SHALL be rejected with `CLEF3012 [UnknownTrait]`.

### Pruned Vestigial Attributes

The implementation shall reject each of the following 18 attributes with
`CLEF6003 [RemovedAttribute]`.

| Removed attributes | Corresponding language provision |
| --- | --- |
| `CompilationRepresentation`, `DefaultAugmentation`, `RequiresExplicitTypeArguments`, `GeneralizableValue` | No replacement attribute |
| `Conditional` | [Conditional compilation](lexical-analysis.md#conditional-compilation) using `#if`, `#else` and `#endif` |
| `CompilerMessage` | `/// @deprecated:` (`CLEF2003`) and `/// @experimental:` (`CLEF2002`) |
| `NoDynamicInvocation`, `ReflectedDefinition` | No dynamic invocation or runtime reflection |
| `CompiledName`, `Extern` | Explicit native and JavaScript symbol names on `[<FidelityExtern(...)>]` and `[<JsExtern(...)>]` |
| `Sealed`, `Abstract` | No class inheritance. Opaque types occur in `signature ... end`. |
| `ReferenceEquality` | No reference-identity equality |
| `StructuralEquality`, `StructuralComparison` | Structural equality and comparison by default, subject to `noEquality` and `noComparison` |
| `OptionalArgument`, `Optional`, `DefaultParameterValue` | `?x` declares an optional argument received as `'a option`. No caller-side default parameter values. |

### Removed Attribute Diagnostics

The implementation shall not accept a removed attribute as an alias.

| Code | Name | Condition |
| --- | --- | --- |
| `CLEF6003` | `RemovedAttribute` | A moved attribute (for example `[<Struct>]`, `[<StructLayout>]`, `[<Literal>]`, `[<ReadOnly>]`, `[<WriteOnly>]`, `[<ByRef>]`, `[<InlineIfLambda>]`, `[<Measure>]`, `[<DocGroup>]`, `[<Obsolete>]`, `[<Experimental>]`, `[<Unlisted>]`, `[<Advanced>]`, `[<CeBuilder>]`) or a pruned vestigial attribute is applied. The diagnostic SHALL cite the exact replacement syntax where one exists (for example ``[<Struct>] was replaced by `type Name : struct = ...` ``). |
| `CLEF3012` | `UnknownTrait` | A `type` or `module` header names a trait (or trait argument name) outside the closed built-in trait table. |

For `[<Measure>]`, `CLEF6003` shall cite `measure Name` for declarations and
`<measure 'U>` for generic parameters ([Units of Measure](units-of-measure.md)).

### Memory and Layout Traits

Memory layout for native compilation is controlled by type traits and field modifiers ([Type Definitions](type-definitions.md#type-traits)):

| Surface | Description |
| --- | --- |
| `struct(...)` trait | The trait controls the representation of a single struct and shall not add, remove or alter public members or constructors. It supports `layout = Sequential` (default, optional `pack = 1`), `layout = Explicit` (with per-field `with offset(n)`), and `layout = BitPacked` (declaration-local MSB-first biased-unsigned packing into a legal carrier `i<C>`, disallowing per-field `byref<'T>` with `CCS8533`). Optional `alignment = Natural \| CacheLine \| Page` binds the NTU alignment dimension. Invalid arguments emit `CCS8535`; unbounded fields emit `CCS8531`; `W > platform.Register`, where `W` is the total [packed width](width-inference.md), on CPU/WASM/GPU/AIE/JSIR emits `CCS8532`. |
| `with offset(n)` | On a field within a `struct(layout = Explicit)` type, specifies the byte offset of the field from the start of the struct. |
| `mutable volatile` | Accesses to the mutable field use volatile memory semantics. |

[Memory Regions](memory-regions.md) specifies placement.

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

CCS shall retain the body of an `inline` function for transparent expansion
at call sites. The implementation shall select storage by
[lifetime class](closure-representation.md#33-escape-analysis).

| Lifetime | Storage and validity |
| --- | --- |
| Scope-bounded | Stack (`memref.alloca`), valid for the defining frame |
| Region-bounded | Region or arena, valid for the extent of the region |
| Program-lifetime | Static `memref.global` storage, mutable in `Sram` or immutable in `Flash`, constructed once and retained until program termination |
| Genuinely dynamic | Heap, where available. A freestanding target without a heap shall diagnose this lifetime at compile time. |

A returned view shall remain valid for all its uses. The compiler shall
establish a covering lifetime and placement or diagnose the escape.
A view into a buffer confined to the callee's frame cannot survive the call.
Inline expansion can place a scope-bounded buffer in the caller's frame.

**EXAMPLE**  Expansion of `readln` in `hello` places the buffer in the frame
that contains the call to `greet`.

```clef
let inline readln () : string =
    let buffer = mutable [ for _ in 1 .. 256 -> 0 ]
    let len = readLineInto buffer 256
    String.ofUtf8 buffer.[0 .. len - 1]

let hello () =
    let name = readln ()
    greet name
```

A value that outlives the caller requires storage covering the longer
lifetime, such as an enclosing region or static storage.

NOTE  [Inferring Memory Lifetimes](/docs/design/memory/inferring-memory-lifetimes/)
discusses the choice of storage for escaping values.

### Entry Point Attribute

| Attribute | Description |
| --- | --- |
| `[<EntryPoint>]` | Marks the [program's entry point](program-structure-and-execution.md#explicit-entry-point). The function shall have type `array<string> -> int`. At most one function may carry the attribute. It shall be the last declaration in the last compilation file. |

### Platform Binding Notes

CCS recognizes platform intrinsics such as `Sys.write` and `Mmio.store`
by module pattern. A register operation uses a width-typed `Mmio` handle.
A program cannot perform a raw-pointer store. [Platform Bindings](platform-bindings.md)
specifies the quotation descriptors for external library bindings.
Clef supports neither `DllImport` nor P/Invoke.

### Device Access and Memory Region Contracts

Memory-mapped hardware registers are declared via compile-time `DeviceRegion`, `DeviceRegister`, `DeviceMapping`, and `DeviceGrant` descriptors and bound through opaque `Mmio.bind8/16/32` handles rather than pointer-typed struct attributes. See [Platform Predicates §4](platform-predicates.md#4-device-access-consumer), [Memory Regions](memory-regions.md), and [Access Kinds](access-kinds.md).

## Custom Attributes Emitted by Clef

The Clef compiler emits the following information as part of compilation:

| Information | Description |
| --- | --- |
| Debug symbols | Source location information for debugging, emitted in platform-native debug format (DWARF on Linux/macOS, PDB on Windows). |
| Compilation mapping | Metadata indicating how compiled constructs correspond to Clef source constructs. |

## Error Conditions in Clef

[Recoverable errors](error-handling.md) use `Result<'T, 'E>`. Partial
operations have the proof obligations given below.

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
| Out of memory | Platform-dependent behavior. Stack allocation can cause stack overflow. Arena allocation failures are explicit. |

### Type Errors

| Condition | Clef Handling |
| --- | --- |
| Invalid cast | **Cannot occur** - All type conversions are verified at compile time. |
| Type mismatch | **Cannot occur** - Type system prevents type mismatches statically. |

### Stack Overflow

Deep recursion can exhaust the stack. Tail-call optimization prevents
stack growth for tail recursion. Compile-time analysis warns of potentially
unbounded recursion. Stack size is platform-configurable.

## Platform-Specific Types

Platform-word integers are written as `int` values bound to the platform's `Pointer` width at FFI and platform boundaries (width-named aliases such as `nativeint` and `unativeint` are rejected per [Native Type Universe](native-type-universe.md) and `CLEF3024`), alongside opaque `Mmio` register handles and `CHandle<'T>` foreign handles.

A program shall not use raw pointers in source or at a binding boundary.
There is no `Ptr.*` module. The forms `nativeptr<'T>`, `voidptr`, `NativePtr.*`,
`fixed`, `stackalloc` and prefix `&&` are unavailable. Raw pointers occur only
inside target backends below the portable MLIR witness boundary.

Buffers use bounded arrays and views. Register access uses opaque `Mmio`
handles, foreign pointers returned by C bindings use `CHandle<'T>` and
callables use flat closures. A freestanding no-heap target has no FFI
boundary, libc or `malloc` and therefore has no binding-boundary handle.

### Sanctioned Views and Access Coeffects

Memory references carry region and access coeffects without exposing raw pointer arithmetic:

- `ReadOnlyView<'T>` — region-backed read-only view (`ReadOnly` access; `memref<?xT>`).
- `View<'T>` — region-backed writable view (`ReadWrite` access; `memref<?xT>`).
- `WriteOnlyView<'T>` — region-backed write-only view (`WriteOnly` access; `memref<?xT>`).
- `inref<'T>`, `outref<'T>`, `byref<'T>` — by-reference parameter passing with `ReadOnly`, `WriteOnly`, and `ReadWrite` access respectively (replacing the former `[<ByRef(...)>]`, `[<In>]`, and `[<Out>]` attributes).
- `ReadOnlyJsRef<'T>` — read-only JavaScript host handle at JSIR boundaries (`ReadOnly` narrowing of `JsRef<'T>`).
- `Mmio` handles (`Mmio.bind8/16/32`) — opaque register handles checked against `DeviceRegister` and `DeviceGrant` permissions (`ReadOnly`, `WriteOnly`, `ReadWrite`).
- `CHandle<'T>` — opaque, non-arithmetic, non-dereferenceable foreign handle at C FFI boundaries.

See [Access Kinds](access-kinds.md) and [Memory Regions](memory-regions.md) for details.
