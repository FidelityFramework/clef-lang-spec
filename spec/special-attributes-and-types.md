---
title: "Special Attributes and Types"
weight: 170
category: Language
status: normative
---

This chapter describes attributes and types that have special significance to the Clef compiler.

## Custom Attributes Recognized by Clef

The following custom attributes have special meanings recognized by the Clef compiler.

### Clef Language Attributes

These attributes control Clef language semantics:

| Attribute | Description |
| --- | --- |
| `[<Obsolete(...)>]` | Indicates that the construct is obsolete and gives a warning or error depending on the settings in the attribute (`CCS8902`). Automatically projected in documentation ([Source Documentation](source-documentation.md)). |
| `[<Experimental(...)>]` | Marks a public API as experimental/opt-in, emitting notice `CCS8901` on use and projecting an Experimental badge in hover, `clef doc`, and `clef.doc.v1`. |
| `[<MustUse>]` / `[<MustUse(...)>]` | Applied to a type or function; instructs CCS and `clef-lsp` to warn (`CCS8900`) if a caller silently discards the return value without binding or explicitly passing it to `ignore`. |
| `[<Unlisted>]` | Keeps a public symbol callable by name and Go-to-Definition navigable while omitting it from `clef-lsp` completion outside its defining module, `clef doc` HTML indexes, and `clef doc --llms`. |
| `[<Advanced>]` | Demotes a low-level or expert public symbol below normal completions in `clef-lsp`/`clefx` and groups it under a secondary Advanced section in `clef doc`. |
| `[<DocGroup(...)>]` | Groups related items within a module under a named documentation section in `clef doc`, `ClefPak`, and IDE outlines. |
| `[<Conditional(...)>]` | Emits code to call the function only if the corresponding conditional compilation symbol is defined. Conditional compilation uses the `FIDELITY` symbol for native compilation. |
| `[<CompiledName(...)>]` | Changes the compiled symbol name of a Clef construct. |
| `[<CompilationRepresentation(...)>]` | Adjusts the compiled representation of a type. |
| `[<CustomComparison>]` | When applied to a Clef structural type, indicates that the type supplies a user-specified comparison witness. |
| `[<CustomEquality>]` | When applied to a Clef structural type, indicates that the type supplies a user-defined equality witness. |
| `[<DefaultAugmentation(...)>]` | When applied to a discriminated union type with value `false`, suppresses generation of standard helper tester, constructor, and accessor members. |
| `[<GeneralizableValue>]` | When applied to a value, indicates that uses of the attribute can result in generic code through type inference. The value must have no observable side effects. |
| `[<Literal>]` | When applied to a value, compiles the value as a compile-time literal constant. Supports `int`, `bool`, `char`, `float` (positive, negative, and scientific notation), and `string` constants across type checking, native MLIR lowering, JSIR lowering, and `clef-lsp` hover display. |
| `[<CompilerMessage(...)>]` | When applied to a construct, instructs CCS to emit a diagnostic message when the construct is used. |
| `[<Struct>]` | Indicates that a type is a struct type with inline value semantics and deterministic stack or arena layout. |
| `[<Measure>]` | Indicates that a type or generic parameter is a unit of measure definition or annotation. Units of measure are erased at compile time. |
| `[<RequireQualifiedAccess>]` | When applied to a module, opening the module name is an error. When applied to a union or record type, field labels or union cases must be qualified with the type name. |
| `[<RequiresExplicitTypeArguments>]` | When applied to a function or member, requires explicit type arguments at call sites. |
| `[<StructuralComparison>]` | When added to a record, union, or struct type, confirms automatic generation of structural comparison. |
| `[<StructuralEquality>]` | When added to a record, union, or struct type, confirms automatic generation of structural equality. |
| `[<NoComparison>]` | When applied to a type, suppresses automatic generation of comparison operations. |
| `[<NoEquality>]` | When applied to a type, suppresses automatic generation of equality operations. |

> **NORMATIVE**: The F# `[<AutoOpen>]` attribute is rejected by CCS. Module re-exports SHALL be
> explicit; an `open` declaration in the consuming file is required to bring module contents into
> scope. This eliminates implicit-scope-injection behavior that complicates name resolution and
> code review. Code that applies `[<AutoOpen>]` is not Clef-conformant; CCS reports a diagnostic
> and rejects the input.
>
> **Compiler-Reserved Prelude Attributes (`Clef.Core`)**: The compiler's installed standard
> prelude project (`Clef.Core`) declares documented `val` signatures for compiler-native
> intrinsics and recognized attributes using `[<ClefCorePrelude>]`, `[<ClefIntrinsic("...")>]`,
> and `[<ClefAttribute("...")>]`. These three markers are reserved exclusively for `Clef.Core`;
> applying them in user code SHALL be rejected by CCS (`CCS0039` `CoreRestrictedAttribute`),
> preserving the prohibition against user-defined implicit scope injection.

### Memory and Layout Attributes

These attributes control memory layout for native compilation:

| Attribute | Description |
| --- | --- |
| `[<StructLayout(...)>]` | Pure single-struct representation metadata (SHALL NEVER add, remove, or alter public members or constructors). Supports `LayoutKind.Sequential` (default, optional `Pack = 1`), `LayoutKind.Explicit` (with `[<FieldOffset(...)>]`), and `LayoutKind.BitPacked` (declaration-local MSB-first biased-unsigned packing into a legal carrier `i<C>`, disallowing per-field `byref` with `CCS8533`). Optional `Alignment = AlignmentKind.Natural \| CacheLine \| Page` binds the NTU alignment dimension. Invalid arguments emit `CCS8535`; unbounded fields emit `CCS8531`; `W > platform.Register` on CPU/WASM/GPU/AIE/JSIR emits `CCS8532`. |
| `[<FieldOffset(...)>]` | When applied to a field within a struct with explicit layout, specifies the byte offset of the field from the start of the struct. |
| `[<VolatileField>]` | When applied to a mutable field, indicates that accesses to the field should use volatile memory semantics. Essential for memory-mapped I/O and peripheral access. |
| `[<DefaultValue(...)>]` | When added to a field declaration, specifies that the field should be zero-initialized. Requires compiler-derived `ZeroInhabited('T)` (checking logical zero across all fields, closed enums, `BitPacked` biased ranges, and attached invariants); otherwise rejected with `CCS8530`. |

> **Clef Note**: The `StructLayout` and `FieldOffset` attributes are critical for defining types that must match specific memory layouts, such as hardware register descriptors or wire protocol structures. See [Memory Regions](memory-regions.md) for memory placement semantics.

### Inline and Optimization Attributes

| Attribute/Keyword | Description |
| --- | --- |
| `inline` | The `inline` keyword on function definitions enables body expansion at call sites. See below for escape analysis semantics. |
| `[<InlineIfLambda>]` | Indicates that a lambda argument should be inlined at call sites for performance. |
| `[<NoDynamicInvocation>]` | When applied to an inline function or member definition, indicates that the function cannot be invoked dynamically. In Clef, this is the default behavior since there is no dynamic invocation. |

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
| Division by zero (integer) | Returns `Error DivisionByZero` or causes hardware trap depending on platform configuration. |
| Arithmetic overflow (checked context) | Returns `Error Overflow` in checked arithmetic operations. Unchecked operations wrap. |

### Array and Memory Errors

| Condition | Clef Handling |
| --- | --- |
| Index out of bounds | Returns `Error IndexOutOfBounds` or causes program termination depending on bounds-checking configuration. |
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
- `Mmio` handles (`Mmio.bind8/16/32`) — opaque register handles checked against `DeviceRegister` and `DeviceGrant` permissions (`ReadOnly`, `WriteOnly`, `ReadWrite`).
- `CHandle<'T>` — opaque, non-arithmetic, non-dereferenceable foreign handle at C FFI boundaries.

See [Access Kinds](access-kinds.md) and [Memory Regions](memory-regions.md) for details.
