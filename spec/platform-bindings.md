---
title: "Platform Bindings and System Intrinsics"
weight: 530
category: Platform
status: normative
---

Platform bindings specify the interface between Clef programs and platform operations.

## Overview

| Layer | Purpose | Examples |
|-------|---------|----------|
| 1. CCS intrinsics | Compiler-recognized system operations | `Sys.write`, `Sys.read`, `Sys.exit` |
| 2. Binding libraries | External library and operating system bindings | GTK, CMSIS, OpenGL, file and path operations |
| 3. User code | Applications and libraries | Calls to intrinsics and binding libraries |

---

## Layer 1: CCS Intrinsics

A platform intrinsic is a Layer 1 system operation recognized by CCS and
realized by the selected target backend without an external binding declaration.

### The Sys Module

The implementation shall expose these signatures for the Layer 1 `Sys`
intrinsics. The selected target determines their availability.

```clef
module Sys =
    val write : int -> ReadOnlyView<int> -> int -> int
    val read  : int -> View<int> -> int -> int
    val exit  : int -> 'T
```

For `Sys.write fd buf count` and `Sys.read fd buf count`, `fd` is the file
descriptor and `count` is the maximum number of octets to transfer. The
implementation shall require buffer elements in `[0, 255]` and establish
`0 <= count <= buf.Length`. A write reads from `buf`. A read writes into
`buf`. Each returns the number of octets transferred or a negative error
result. `Sys.exit code` terminates the process with the given code and does
not return.

Opening and closing files and path-based operating system services belong
to Layer 2.

### Buffer and Register Surfaces

The implementation shall expose buffers through bounded views, foreign
handles through opaque [`CHandle<'T>`](ffi-boundary.md) values and
memory-mapped registers through width-typed [`Mmio`](platform-predicates.md#4-device-access-consumer)
handles. It shall not expose raw pointer types or pointer arithmetic to
Clef source. This excludes `nativeptr<'T>`, `voidptr`, `nativeint` as a pointer
and operations of `NativePtr`. A C handle permits neither arithmetic nor
dereference.

### Intrinsic Recognition

CCS identifies an intrinsic by module path and member name during type
checking. It assigns the intrinsic signature and records
`SemanticKind.Intrinsic` on the [Program Hypergraph](program-hypergraph.md).
The implementation shall settle the demand, platform, storage and ABI
obligations before witness emission. The selected backend realizes the
admitted portable operation.

---

## Platform-Specific Implementation

Composer's backend realizes Sys intrinsics for each target platform from the
declaration and ABI facts settled by CCS/Baker.

### Linux x86-64

| Intrinsic | Implementation |
|-----------|---------------|
| `Sys.write` | `syscall(1, fd, buffer, count)` |
| `Sys.read` | `syscall(0, fd, buffer, count)` |
| `Sys.exit` | `syscall(60, code)` |

Syscall convention: `rax`=syscall number, `rdi`=arg1, `rsi`=arg2, `rdx`=arg3

### Linux ARM64

| Intrinsic | Implementation |
|-----------|---------------|
| `Sys.write` | `svc #0` with `x8=64` |
| `Sys.read` | `svc #0` with `x8=63` |
| `Sys.exit` | `svc #0` with `x8=93` |

### macOS x86-64

| Intrinsic | Implementation |
|-----------|---------------|
| `Sys.write` | `syscall(0x2000004, fd, buffer, count)` |
| `Sys.read` | `syscall(0x2000003, fd, buffer, count)` |
| `Sys.exit` | `syscall(0x2000001, code)` |

Note: macOS x86-64 uses BSD syscall numbers with `0x2000000` offset.

### macOS ARM64

| Intrinsic | Implementation |
|-----------|---------------|
| `Sys.write` | `svc #0x80` with `x16=4` |
| `Sys.read` | `svc #0x80` with `x16=3` |
| `Sys.exit` | `svc #0x80` with `x16=1` |

### Windows x86-64

| Intrinsic | Implementation |
|-----------|---------------|
| `Sys.write` | `WriteFile` via ntdll |
| `Sys.read` | `ReadFile` via ntdll |
| `Sys.exit` | `NtTerminateProcess` |

### Freestanding

For bare-metal targets, intrinsics may:
- Map to hardware registers
- Generate inline assembly
- Require target-specific configuration

### JavaScript (JSIR Pathway)

A program compiled for the JSIR target shall not reach a Layer 1 `Sys`
intrinsic (`CLEF7020`). Host services, including console output, are
available through generated [JavaScript bindings](javascript-boundary.md).
The host controls termination.

**EXAMPLE** Even with a valid bounded buffer and count, reaching
`Sys.write 1 buf n` on JSIR gives `CLEF7020`.

---

## Layer 2: Binding Libraries

A Layer 2 [binding library](/docs/design/interop/library-binding/#the-hybrid-approach) supplies the memory layout, alignment,
ownership, volatility, calling convention, callback and register-mapping
information applicable to its external declarations.

### The Quotation Solution

Binding metadata takes the form of [quotations](expressions.md) (`<@ ... @>`)
in Clef source files (`.clef`). Farscape generates these declarations from
C and C++ headers. The implementation shall inspect the quoted data
structurally at compile time by type and field name. The quotation has
no run-time value. A program shall not reference it as an executable value
(`CLEF7022`).

### Backend Independence

The implementation shall not embed backend-specific dialect types, operations
or expansion plans in generated binding source, resource descriptors or
middle-end boundary contracts. This restriction covers opaque carriers,
absence conversions, ABI declarations, resource obligations and source
correspondence. The selected backend alone realizes the admitted contract.
Bindings for HIP or MLIR-AIE, for example, require no LLVM representation.

An MMIO declaration specifies access semantics. It shall not select LLVM.
The selected backend shall realize the admitted access or refuse it.
MCU and virtio unikernel targets can use different target vocabularies for
the same access.

Alex shall retain structured, source-bound intent where target realization
is needed. If the portable MLIR form cannot be rendered as text, Alex shall report that condition
without inventing text, omitting an operation or reinterpreting a carrier.
Only the backend produces target-specific text. If a commitment to the generated
code content is unavailable, the implementation shall not use an empty or
constant key to authorize [code reuse](program-hypergraph.md#51-scoped-re-evaluation-and-witness-authorization).
A backend name in a quoted string, foreign symbol or comment is data.

### Owned Nullable Return Contracts

A resource descriptor is a compile-time quotation declared beside its
foreign extern in the same module. A binding library may associate an
owned nullable return with its exact qualified Clef release declaration by
declaring `<name>ResourceDescriptor : Expr<ResourceDescriptor>` for extern
`<name>`. The implementation shall associate the quotation with that sibling
declaration and its body. It shall distinguish declarations even if they
share a C symbol, ABI or handle type. The resource quotation contains no
acquisition name or C symbol. A `FunctionDescriptor` with `CallerOwns` or
`CalleeOwns` alone establishes no resource protocol.

```clef
type ResourceRelease = { Binding: string; Parameter: int }
type ResourceProtocol = OwnedNullableReturn of ResourceRelease
type ResourceDescriptor = {
    Resource: ResourceProtocol
    Hypothesis: ExternalExecutionHypothesis
}

let mallocFirstResourceDescriptor : Expr<ResourceDescriptor> = <@
    { Resource = OwnedNullableReturn
          { Binding = "Storage.freeFirst"; Parameter = 0 }
      Hypothesis =
          { Identity = "storage-first"; Version = "1"; Source = "Storage" } }
@>
```

`Binding` identifies the fully qualified Clef release declaration.
`Parameter` is its zero-based native receiving ordinal. For
`OwnedNullableReturn` the release shall take exactly one matching non-null
handle at ordinal zero. Its native result shall be `Void` or a signed
32-bit `int` status. The protocol authorizes only the declared release as
a foreign operation on the acquired handle. It grants no spatial access,
loading, foreign retention, transfer of ownership or borrowed or static
classification.

For an extern paired with this descriptor, the implementation shall convert
a native null return to `None`. No resource is acquired and no release is
permitted on that path. It shall convert a non-null return to `Some h`,
where `h` is a non-null opaque `CHandle<'T>`. These boundary conversions
use the target's pointer width and preserve the interior
[option representation](ffi-boundary.md#23-memory-layout).

After a non-null acquisition, a program shall not leave any admitted exit
path, including a later failure path, without explicitly invoking the
declared release binding. The descriptor shall not insert automatic cleanup.
The implementation shall retire the handle and every affected alias upon
release. A program shall not use the handle or any such alias after release.
Missing release and use after release are diagnosed with `CLEF7021`.

For an unconditionally retiring operation, including `close`, `fclose`,
`dlclose`, `sqlite3_close_v2` and `sqlite3_finalize`, retirement takes effect
on invocation. A status result crosses as an ordinary scalar and does not
restore ownership. For a fallible close that leaves the handle open on
error, the program shall retire dependent child resources before closing
or explicitly preserve ownership on failure for a subsequent retry.
For example, `sqlite3_close` can return `SQLITE_BUSY` when statements remain
unfinalized.

The identified, versioned external hypothesis states the foreign behaviour.
The implementation shall establish conversion, release and retirement
obligations for the actual declarations and uses through elaboration and
saturation. It shall refuse commitment with missing contracts or unresolved
obligations. A change to the descriptor, hypothesis, target ABI or release
support shall invalidate dependent evidence and code.

**EXAMPLE** In module `Storage`, `mallocFirstResourceDescriptor` identifies
`Storage.freeFirst` as the release for `Storage.mallocFirst`. Here `useBuf`
is a local operation with no foreign calls or escaping aliases, and the
release returns `unit`.

```clef
match Storage.mallocFirst () with
| None -> ()
| Some h ->
    useBuf h
    Storage.freeFirst h
```

Omitting `Storage.freeFirst h` or invoking it twice gives `CLEF7021`.
The first invocation retires `h`.

### How Quotation Binding Works

#### Step 1: Farscape Generates Binding Library

Farscape generates a Clef binding library from the foreign declarations.

```clef
// Binding declarations for gtk.h
module Gtk.Bindings

open BAREWire.Descriptors
open Memory

/// Type descriptor - quotation carries layout and semantics
let gtkWindowDescriptor: Expr<TypeDescriptor> = <@
    { TypeName = "GtkWindow"
      CName = "GtkWindow"
      Layout = { Size = 24; Alignment = 8 }
      Ownership = Unmanaged
      RefCounted = true
      Destructor = Some "gtk_widget_destroy" }
@>

/// Function descriptor - quotation carries calling convention
let windowNewDescriptor: Expr<FunctionDescriptor> = <@
    { CName = "gtk_window_new"
      Parameters = [
          { Name = "windowType"; Type = I32; PassBy = Value }
      ]
      ReturnType = Handle gtkWindowDescriptor
      CallingConvention = CDecl
      OwnershipTransfer = CallerOwns }
@>

[<FidelityExtern("gtk", "gtk_window_new")>]
val windowNew (windowType: int) : CHandle<GtkWindow>
```

#### Step 2: CCS Inspects Quotations at Compile Time

The implementation associates the generated function descriptor with its
exact sibling declaration by graph identity. It reads the quotation
structurally and records the boundary metadata on the call node.

**EXAMPLE** For `Gtk.Bindings.windowNew 0`, the associated descriptor
identifies the C symbol `gtk_window_new`, the `CDecl` calling convention,
`CallerOwns` and the `Unmanaged` memory region.

#### Step 3: Alex Uses Metadata for Code Generation

The witness consumes the admitted call and its settled metadata. The
target backend realizes the call with the specified ABI and ownership
obligations.

### Active Patterns for Recognition

Binding libraries also provide active patterns for PHG traversal:

```fsharp
/// Active pattern for matching GTK window creation
let (|GtkWindowCreate|_|) (node: SemanticNode) =
    match node.Kind with
    | Application(funcNode, args) when
        funcNode.Symbol = Some "Gtk.Bindings.windowNew" ->
        Some { WindowType = extractArg args 0 }
    | _ -> None

/// Active pattern for matching GTK signal connection
let (|GtkSignalConnect|_|) (node: SemanticNode) =
    match node.Kind with
    | Application(funcNode, args) when
        funcNode.Symbol = Some "Gtk.Bindings.signalConnect" ->
        let widget = extractArg args 0
        let signal = extractArg args 1
        let callback = extractArg args 2
        Some { Widget = widget; Signal = signal; Callback = callback }
    | _ -> None
```

CCS/Baker uses these patterns while elaborating binding declarations and calls.
It publishes the resolved binding identity, operands and boundary contract.
Alex consumes those settled facts without recognizing library names or
reconstructing a binding contract during emission.

### Quotation Structure Requirements

Binding quotations have the following structures.

```clef
/// Type descriptor quotation
type TypeDescriptor = {
    TypeName: string          // Clef type name
    CName: string             // C/C++ type name
    Layout: LayoutInfo        // Size, alignment
    Ownership: OwnershipKind  // Managed | Unmanaged | RefCounted
    RefCounted: bool          // Uses reference counting
    Destructor: string option // Cleanup function name
}

/// Function descriptor quotation
type FunctionDescriptor = {
    CName: string                 // C function name
    Parameters: ParameterInfo[]   // Parameter types and passing
    ReturnType: TypeRef           // Return type reference
    CallingConvention: CallConv   // CDecl | StdCall | FastCall
    OwnershipTransfer: Transfer   // CallerOwns | CalleeOwns | Borrowed
}

/// Hardware register descriptor (for embedded)
type RegisterDescriptor = {
    Name: string              // Register name
    Address: int              // Memory-mapped address (platform Pointer-width integer, as the Mmio handle carries it)
    AccessKind: AccessKind    // ReadOnly | WriteOnly | ReadWrite | Volatile
    ResetValue: int           // Value after reset (settled to register width)
    Fields: FieldInfo[]       // Bit field definitions
}

/// Scoped callback declaration: the named operation invokes this parameter
/// within its own call and retires every use of it before returning
type ScopedCallbackDescriptor = {
    Binding: string           // Fully qualified binding whose operation takes the callback
    Parameter: string         // Its function-valued parameter
}
```

A binding whose operation invokes a supplied callback only within the
operation's own activation and retires every use and capture of it before
returning MAY declare that contract with a `ScopedCallbackDescriptor`. The
declaration states the binding's obligation; CCS/Baker reads it structurally,
records reliance on it as a library premise, checks the program's uses of the
callback and of the values the callback receives against the declared scope,
and does not prove that the binding honours it
([Conformance §6.1](conformance.md); [Program Structure and Execution](program-structure-and-execution.md),
Execution of Static Initializers).

### Optional Callback Absence Contracts

An explicit promise that an extern parameter accepts absence of a callable
entry MAY be declared by a sibling quoted `CallbackAbsenceContract`:

```fsharp
type CallbackAbsenceContract = {
    Binding: string
    Parameter: int
    Hypothesis: ExternalExecutionHypothesis
}
```

`Binding` identifies the exact fully qualified Clef extern declaration;
`Parameter` is its original zero-based native receiving ordinal. Neither the
C symbol nor the generated quotation's value name establishes that identity.
This promise is separate from callback activation. Its hypothesis SHALL have
nonempty identity, version and source, with an identity distinct from the
activation hypothesis at that ordinal. It is an external execution hypothesis,
not a proof of foreign behavior, purity, functionhood or invocation count.

The explicit-promise profile requires exactly one current
`CallbackInvocationContract` at that declaration and ordinal, with a
`ScopedCallbackDescriptor` limiting activation and retirement to the receiving
call. This profile restriction does not change the meaning of absence. The
absence promise supplies no lifetime, calling convention or target-conversion
authority of its own.

Farscape expresses the promise through the optional
`absence_hypothesis = { identity, version, source }` table on an existing
`callback_invocations` item with `scope = "during_call"`. There is no Boolean
or default promise. Both header nonnull evidence and nonnull declarations in a [pilot or overlay](ffi-boundary.md#53-generated-binding-structure)
conflict with this promise and SHALL be diagnosed. For this explicit-promise
profile, a header `_Nullable` alone does not supply the promise. When it is
missing, acceptance of `None` remains `Pending`; `Some` gains no additional
premise from absence-only evidence.

CCS/Baker shall identify the quotation during its module-level descriptor census
of the retained source graph by the resolved declaration identity of
`BAREWire.Descriptors.CallbackAbsenceContract`. It shall not introduce a second
discovery traversal or recognize an unrelated record by name alone. The
declaration does not extend the captured source closure. The implementation
shall diagnose malformed, stray, duplicate or mismatched recognized quotations.
A fresh rename of the quotation's value binding remains admissible.

The exact quotation identity, content and versioned hypothesis SHALL
participate in each dependent `None` conversion's account. Changing or
withdrawing that support invalidates the dependent evidence. Absence-only
support SHALL remain separate from the `Some` conversion account. A fresh
valid quotation does not authorize replay of evidence issued for an earlier
quotation. This contract establishes no durable proof-reuse mechanism.

Native absence conversion still requires its own source and selected-target
obligation under [FFI Boundary §4](ffi-boundary.md#4-optionnull-marshalling).
An inhabited interior `FnPtr` is never null, and the interior `Option` remains
an ordinary tagged value.

### Buffer Parameter Contracts

Foreign C operations that read or write fat-pointer data (`string`,
`array<'T>`, `ReadOnlyView<'T>`, `View<'T>`) cross Layer 2 via canonical
positional `BAREWire.Descriptors` contracts rather than hardcoded parameter
positions or NUL-only C-string assumptions:

```fsharp
type BorrowedContent =
    | Utf8Text
    | RawBytes

type RetentionRelease =
    | Redefinition of key: int array
    | OwnerRelease of ResourceRelease

type ReadOnlyBufferExtent =
    | ExplicitCount of countParameter: int
    | UncountedNulTerminated

type BufferRetention =
    | DuringCall
    | RetainedUntil of owner: int * releases: RetentionRelease array

type ReadOnlyBufferDescriptor = {
    Binding: string
    Parameter: int
    Extent: ReadOnlyBufferExtent
    Content: BorrowedContent
    Retention: BufferRetention
    Hypothesis: ExternalExecutionHypothesis
}

type WritableBufferDescriptor = {
    Binding: string
    Parameter: int
    CountParameter: int
    Hypothesis: ExternalExecutionHypothesis
}
```

1. **Positional generalization.** `ReadOnlyBufferDescriptor` (when
   `Extent = ExplicitCount c`) and `WritableBufferDescriptor` identify the
   buffer pointer ordinal `Parameter` and companion integer extent ordinal `c`
   or `CountParameter` by zero-based native signature position (`0 <= Parameter,
   c < Parameters.Length`, with `Parameter <> c`). Bindings SHALL NOT hardcode
   fixed two- or three-parameter shapes.
2. **Zero-copy split `(ptr, count)` mode.** Both `ReadOnlyBufferDescriptor` with
   `Extent = ExplicitCount c` (such as `write`, `send`, `sendto`,
   `sqlite3_prepare_v2`, `sqlite3_prepare_v3`, `sqlite3_bind_text`,
   `sqlite3_bind_blob`, `sqlite3_result_text`, `sqlite3_result_blob`) and
   `WritableBufferDescriptor` with `CountParameter = c` (always split
   `(ptr, count)`, such as `read` and `recv`) SHALL cross zero-copy
   (`copies = 0`) from an interior fat pointer, SHALL NOT scan for or append a
   `0x00` byte, and SHALL preserve embedded `0x00` bytes. CCS/Baker SHALL
   discharge `0 <= count <= extent`, target integer-width compatibility
   (`CCS8424`, `BUF-EXTENT`), retention domination (`CCS8425`, `BUF-RETENTION`),
   and `ReadOnly` vs `ReadWrite` exclusivity (`CCS8426`, `BUF-ACCESS`) under
   non-vacuous `SAT(H)` and `UNSAT(H ∧ ¬C)`, covering BAREWire shared-buffer
   solver obligations under `CCS8424`–`CCS8427`.
3. **Uncounted legacy C path mode.** When `Extent = UncountedNulTerminated`
   (such as `open`, `fopen`, `sqlite3_open_v2`), static `StaticStringPool`
   (`rodata`/`Flash`) literals proven free of interior `0x00` and emitted with
   a trailing `0x00` byte immediately beyond `memref.dim` SHALL borrow their
   base pointer zero-copy; dynamic strings and `memref.subview` slices SHALL
   stage a call-scoped stack or region buffer of capacity `len + 1` with
   trailing `0x00`, refusing any interior `0x00` (`CCS8424`).

### Borrowed Result Views and Counted Entry Arrays

A C binding that returns a borrowed foreign byte span or NUL-terminated text, or
that passes a counted pointer-to-pointer array to a callback entry, MAY project
zero-copy into an interior `Option<ReadOnlyView<'T>>`, `Option<string>`, or
callback view via the canonical quoted `BorrowedResultViewDescriptor` or
`CountedEntryArrayDescriptor` records in `BAREWire.Descriptors`:

```fsharp
type BorrowedExtent =
    | CompanionCall of binding: string * arguments: int array
    | NulTerminated

type BorrowInvalidation =
    | OwnerCall of ResourceRelease
    | AnyOwnerCall

type BorrowedResultViewDescriptor = {
    Binding: string
    Content: BorrowedContent
    Extent: BorrowedExtent
    Owner: int
    InvalidatedBy: BorrowInvalidation array
    Hypothesis: ExternalExecutionHypothesis
}

type CountedElement =
    | Text
    | NullableText
    | Handle of marker: string
    | NullableHandle of marker: string

type CountedEntryArrayDescriptor = {
    Binding: string
    Parameter: int
    Argument: int
    CountArgument: int
    Element: CountedElement
}
```

Native `NULL` SHALL convert to `None` strictly at the foreign boundary (`copies = 0`
for `Some`), never exposing a nullable handle or raw pointer to interior Clef.
On `BorrowedResultViewDescriptor`, CCS/Baker SHALL enforce every declared
`InvalidatedBy` frontier (`OwnerCall` or `AnyOwnerCall` on `Owner`) so that all
reads or uses of the derived view strictly precede any invalidating call on that
owning handle (`CCS8425`, `BUF-RETENTION`). On `CountedEntryArrayDescriptor`,
`Parameter` identifies the receiving extern's callback function-pointer ordinal
and `Argument` and `CountArgument` identify the zero-based callback entry
ordinals (such as `sqlite3_exec` row values and column names or `sqlite3_value`
argument vectors); every element and the outer array are strictly borrowed until
that callback entry returns, never written and never retained past entry return.

### Entry Sentinel Retention Contracts

A function-pointer parameter fixed by `PassBy = Fixed (EntrySentinel (name, value))`
(such as SQLite's destructor parameter `xDel` on `sqlite3_bind_text` or
`sqlite3_bind_blob`) participates in `ReadOnlyBufferDescriptor.Retention`
governance:

1. Zero-copy bindings SHALL NOT hardcode heap-copying `SQLITE_TRANSIENT`
   (`-1`) where `SQLITE_STATIC` (`0`) zero-copy retention applies.
2. When a binding fixes `EntrySentinel ("SQLITE_STATIC", 0)`, its companion
   `ReadOnlyBufferDescriptor` SHALL declare `Retention = RetainedUntil (owner, releases)`.
   For `stmt`, an example is `owner = 0`, with `Redefinition [| 0; 1 |]` for rebinding
   `(stmt, index)` and `OwnerRelease` naming `sqlite3_clear_bindings` and
   `sqlite3_finalize`.

   `sqlite3_reset` preserves parameter bindings and shall not retire
   `SQLITE_STATIC` retention. CCS/Baker SHALL require the
   backing storage lifetime (`StaticStringPool` `rodata`/`Flash`, dominating
   `Stack` frame, `Arena`, or BAREWire `Region`/`mmap`) to dominate every
   retained interval until an admitted `RetentionRelease`, diagnosing
   insufficient lifetime or missing retirement with `CCS8425` (`BUF-RETENTION`).

### Buffer Absence Contracts

Parallel to `CallbackAbsenceContract`, an explicit promise that a foreign
buffer or string parameter permits `None` (`0` / `NULL`) MAY be declared by a
sibling quoted `BufferAbsenceContract`:

```fsharp
type BufferAbsenceContract = {
    Binding: string
    Parameter: int
    Hypothesis: ExternalExecutionHypothesis
}
```

`Binding` identifies the fully qualified Clef extern declaration and `Parameter`
is its zero-based native ordinal. Passing `None` at an optional buffer parameter
without an admitted `BufferAbsenceContract`, or conflicting with declared nonnull
evidence, SHALL remain unresolved and be diagnosed with `CCS8427` (`BUF-ABSENCE`).
When admitted, `None` SHALL lower to `0` (`NULL`) strictly at the foreign call
site; `Some` gains no extent or retention premise from absence-only evidence.

### Why Quotations, Not Attributes?

A quotation can contain nested layouts, references to type descriptors
and expressions for computed offsets or conditional layouts. Its contents
are available for structural inspection without run-time dispatch or
reflection.

---

## Layer 3: User Code

Layer 3 calls intrinsics and binding libraries. It contains no platform
binding declarations.

### Correct Usage Pattern

**EXAMPLE** The count for a string is its UTF-8 byte count. The string
snapshot and line feed are passed as read-only views.

```clef
module Console

let write (s: string) : unit =
    let bytes = String.toBytes s
    if bytes.Length > 0 then
        let buf = View.asReadOnly bytes.[0..bytes.Length - 1]
        Sys.write 1 buf buf.Length |> ignore

let writeln (s: string) : unit =
    write s
    let nl = [0x0A]
    Sys.write 1 (View.asReadOnly nl.[0..0]) 1 |> ignore
```

### Invalid Binding Stubs

A platform binding shall not use a BCL stub.

**EXAMPLE** The following definition supplies no binding contract.

```clef
module BadBindings =
    let writeBytes fd buffer count : int =
        Unchecked.defaultof<int>
```

---

## Standard File Descriptors

Standard file descriptors on Unix-like systems:

| Descriptor | Value | Purpose |
|------------|-------|---------|
| `stdin` | 0 | Standard input |
| `stdout` | 1 | Standard output |
| `stderr` | 2 | Standard error |

---

## Intrinsic Constraints

1. An intrinsic shall not capture an environment.
2. Its arguments and results shall be primitive values, bounded views,
   width-typed `Mmio` handles or opaque `CHandle<'T>` values.
3. An intrinsic shall report errors through results without raising exceptions.
4. An intrinsic shall not allocate on the heap. Its buffer storage shall
   remain live throughout the operation under the
   [lifetime rules](closure-representation.md).
5. A program shall supply all arguments at the call site.

---

## PlatformAsync Quiescence Boundary

For each asynchronous external operation armed by an actor (I/O, DMA, timer or host promise), the witness boundary shall expose exactly three operations. These form the complete Olivier and [Prospero Supervision §7](prospero-supervision.md) interface for completion and quiescence.

| Operation | Contract |
|---|---|
| `submit` | Arms the operation, bound to the submitting actor's `IncarnationToken`. Increments that slot's `teardownCount`. |
| `cancel` | Requests cancellation and returns `CancelResult`: `QuiescedNow` if the operation is guaranteed never to complete or touch its buffers again (the count is decremented at once), or `CancelPending` if a completion is still in flight. `cancel` SHALL NOT block. |
| `onComplete` | Delivers the completion as a `ResumptionEdge` ([DCont Representation §2](dcont-representation.md)) and decrements `teardownCount`. It is delivered **at most once** per `submit`. After `cancel` returned `QuiescedNow` it SHALL NOT be delivered; after `CancelPending` it is delivered exactly once, as the post-quiescence completion that ends the operation's use of its buffers. |

Adapters shall realize all three operations below the witness boundary and shall not expose further completion operations above it. Examples include `io_uring` or `epoll` on Linux, completion ports on Windows, DMA and peripheral interrupts on an MCU, and promises on JSIR. An adapter shall not deliver `onComplete` twice or after reporting `QuiescedNow`. If CCS establishes such a path in a binding, it shall reject the binding with `CCS8373` (`PlatformAsyncQuiescenceViolation`).

---

## Diagnostics

This table covers platform intrinsic calls and owned resource release. Quotation,
quiescence and buffer diagnostics are specified with their respective contracts.

| Code | Message |
|------|---------|
| `CLEF7020` | Platform intrinsic unavailable for the selected target |
| `CLEF7021` | Owned foreign resource left unreleased on an admitted exit path or used after release |
| CCS8031 | Invalid intrinsic signature |
| CCS8032 | Intrinsic argument or result outside the permitted types |
| CCS8033 | Intrinsic called with partial application |

---

## Platform Descriptor

The [platform descriptor](/docs/internals/hardware/bring-up-beyond-the-cpu/#the-board-as-a-value) records target characteristics. At saturation
CCS shall inspect the quoted record structurally by type and field name
without evaluating it. CCS shall derive the section's width dimensions,
available representations and boundary constraints from the selected
`Fidelity.Platform` declarations. The [NTU alignment qualifiers](ntu-dimensional-architecture.md#24-alignment-dimension)
use the target's type layouts, cache-line size and page size. These facts
are settled on the Program Hypergraph before witness emission.

Where `.fidproj` declares `word_size`, that value shall agree with the
platform description (`CCS8205`). It constrains the platform word-width
boundary. It does not set the width of an interior value. The implementation
shall reject a failure to establish the declared word-width constraint and
shall not substitute a default width or representation.

The boundary representation is the offered representation of the required
family at the declared width. A reference to a missing width dimension
(`CCS8203`) or unavailable representation (`CCS8204`) is diagnosed at its
use. A defect in the description is diagnosed at its declaration.

| Code | Defect in the description |
|---|---|
| `CCS8206` | An element cannot be read structurally. |
| `CCS8207` | An unknown tag, zero bit width, duplicate name or `Register` width inconsistent with the word size. |
| `CCS8208` | More than one description of the same form in the sources of a binding. |

See [Error Handling](error-handling.md).

### Structure

```fsharp
type PlatformDescriptor = {
    Architecture: Architecture          // X86_64, ARM64, RISCV64, etc.
    OperatingSystem: OperatingSystem    // Linux, Windows, MacOS, BareMetal
    Widths: WidthDeclaration list         // { Name = "Pointer"; Bits = 64 }, { Name = "Register"; Bits = 64 }, ...
    Representations: Representation list  // every numeric representation the target offers
    Endianness: Endianness              // Little or Big
    TypeLayouts: Map<string, TypeLayout>  // Type sizes and alignments
    SyscallConvention: SyscallConvention  // Syscall ABI
    MemoryRegions: MemoryRegion list      // Per-target; e.g. Stack, Text, Data, and Heap only where the target has an allocator
    FreestandingStartup: FreestandingStartup option  // Entry point for freestanding mode
}
```

```fsharp
/// A width dimension the target declares by name; the language's `WidthDimension of name: string`
/// ([NTU Types](ntu-types.md)) names it, and the compiler's context keys the declared bits by that name.
type WidthDeclaration = { Name: string; Bits: int }

/// A numeric representation the target offers ([Numeric Selection §7, §9.6](numeric-selection.md)).
type Representation = {
    Name: string           // "int32", "float64", "posit32", ...
    Capability: Capability // native | emulated | unavailable
    Family: Family         // int | uint | ieee | posit | fixed
    Bits: int
    MinMagnitude: string   // least finite value, exact decimal text
    MaxMagnitude: string   // greatest finite value, exact decimal text
    Boundary: Boundary     // wrap | saturate | exact
}
```

`MemoryRegions` is per-target. A hosted target lists `Stack`, `Heap`, `Text`, `Data`. A freestanding target with no allocator has no `Heap`: it lists `Stack` for scope-bounded values and static storage (`.bss`-class `Sram`/`Flash`) for program-lifetime values. A value that would classify as genuinely dynamic on such a target is a compile-time lifetime error, not a silent heap allocation. See the four-point lifetime lattice in [closure-representation.md §3.3](closure-representation.md).

### Freestanding Startup

For freestanding builds (no libc), the platform descriptor includes startup information:

```fsharp
type FreestandingStartup =
    /// Hosted freestanding ELF (Linux, no libc): a named entry symbol the linker
    /// points at, and a numbered exit syscall. "_start"/60 is this convention, not
    /// a universal freestanding one.
    | HostedElf of EntrySymbol: string * ExitSyscall: int
    /// Bare-metal M33: control arrives at the reset vector, there is no
    /// _start symbol, no linker entry flag, no argv, and no syscall. Exit is a halt.
    | ResetVector of ResetHandler: string
```

The startup shape is per-target. `_start` plus a numbered exit syscall is the hosted-ELF freestanding convention; a bare-metal target has neither.

For a freestanding hosted-ELF target, the `_start` wrapper creates an empty
string array, calls the Clef `main` and passes its result to `Sys.exit`.
The linker entry point is `_start` (`-Wl,-e,_start`).

The bare-metal M33 reset vector selects a reset handler. It calls `main`
without arguments and halts when `main` returns. This startup has no
`_start` symbol or linker entry flag.

### Console Mode

For a console build, libc provides `_start`, initializes the runtime and
calls `main`. The Clef entry point `array<string> -> int` uses the platform
C ABI.

### Linux x86-64 Example (hosted ELF)

The `SyscallConvention` and `FreestandingStartup` below are the hosted-ELF freestanding shape: SysV argument registers, a `_start` entry symbol, and a numbered exit syscall. These belong to this target, not to freestanding mode in general (the M33 example that follows has none of them).

```fsharp
let platform: Expr<PlatformDescriptor> = <@
    { Architecture = X86_64
      OperatingSystem = Linux
      Widths = [ { Name = "Pointer"; Bits = 64 }; { Name = "Register"; Bits = 64 } ]
      Representations =
        [ { Name = "int32"; Capability = Native; Family = Int; Bits = 32
            MinMagnitude = "-2147483648"; MaxMagnitude = "2147483647"; Boundary = Wrap }
          { Name = "int64"; Capability = Native; Family = Int; Bits = 64
            MinMagnitude = "-9223372036854775808"; MaxMagnitude = "9223372036854775807"; Boundary = Wrap }
          { Name = "posit32"; Capability = Emulated; Family = Posit; Bits = 32
            MinMagnitude = "-1329227995784915872903807060280344576"; MaxMagnitude = "1329227995784915872903807060280344576"; Boundary = Saturate }
          (* every other representation the target offers, each with its capability, exact range and boundary *) ]
      Endianness = Little
      TypeLayouts = (* ... *)
      SyscallConvention =
        { CallingConvention = SysV_AMD64
          ArgRegisters = [| RDI; RSI; RDX; R10; R8; R9 |]
          ReturnRegister = RAX
          SyscallNumberRegister = RAX
          SyscallInstruction = Syscall }
      MemoryRegions = (* ... *)
      FreestandingStartup = Some (HostedElf ("_start", 60))
    }
@>
```

### Bare-Metal M33 Example (reset-vector entry)

The bare-metal Cortex-M33 target has no syscall ABI and no `_start`. `Pointer` is the 4-byte platform word, there is no `Heap` region, and startup is the reset vector.

```fsharp
let platform: Expr<PlatformDescriptor> = <@
    { Architecture = ARM_Thumbv8m
      OperatingSystem = BareMetal
      Widths = [ { Name = "Pointer"; Bits = 32 }; { Name = "Register"; Bits = 32 } ]
      Representations =
        [ { Name = "int32"; Capability = Native; Family = Int; Bits = 32
            MinMagnitude = "-2147483648"; MaxMagnitude = "2147483647"; Boundary = Wrap }
          (* the integer representations the core offers; a float only where the FPU is declared *) ]
      Endianness = Little
      TypeLayouts = (* ... *)
      SyscallConvention = NoSyscalls
      MemoryRegions = (* Stack + static Flash/Sram; no Heap *)
      FreestandingStartup = Some (ResetVector "Reset_Handler")
    }
@>
```

### Managed-Substrate Descriptor (JSIR Pathway)

This subsection applies to implementations claiming the **JavaScript Substrate** profile ([Conformance §7](conformance.md)).

The instruction-set architecture, syscall convention, memory regions and startup symbol of `PlatformDescriptor` have no corresponding values for a JavaScript isolate. The implementation shall not fabricate such values. The JSIR managed-substrate descriptor shall record at least the following facts.

1. the host environment class (a service-worker isolate, a browser, a server-side JavaScript runtime);
2. the module system and export conventions that form the entry contract (the entry-point modes of [Program Structure and Execution](program-structure-and-execution.md));
3. the host API surface that bindings are generated against, and its version ([JavaScript Boundary Semantics §7](javascript-boundary.md)); and
4. the wide-integer realization ([Width Inference §8](width-inference.md)).

The managed-substrate capability requirements in [Platform Predicates §6](platform-predicates.md) require a consumer of these descriptor facts.

### Compile-Time Resolution

CCS reads the selected `Fidelity.Platform` descriptor at compile time.
For freestanding hosted ELF, the generated `_start` wrapper uses
`Sys.emptyStringArray` and `Sys.exit`. Bare-metal M33 uses the reset
handler described under [Freestanding Startup](#freestanding-startup).

Alex emits portable dialects (`func`, `scf`, `arith`, `memref` and `index`).
The target backend realizes the entry point specified by the selected
platform and output mode.

---

### Program-Lifetime Spaces

For each numeric representation it offers, a `PlatformDescriptor` SHALL declare its capability (native, emulated, or unavailable; [Numeric Selection §7](numeric-selection.md)) and its boundary semantics (wrap, saturate, or exact; [Numeric Selection §9](numeric-selection.md)); the compiler reads both and declares neither. Among its `MemoryRegions`, a `PlatformDescriptor` SHALL designate by name exactly one **immutable program-lifetime space** and at most one **mutable program-lifetime space**. These are the spaces the representation chapters cite when a value is placed at the program-lifetime point of the lifetime lattice ([Closure Representation §3.3](closure-representation.md)): the sentinel image of an empty collection, a string literal, a program-lifetime closure environment. On an ELF target they are the rodata and data sections; on an MCU the flash and SRAM regions; on a GPU constant memory (and, where the target has one, a writable global segment); on an FPGA initialised BRAM. The role is declared, not inferred: the descriptor names the region, and a `Resides` edge ([Program Hypergraph §6](program-hypergraph.md)) cites that name as the obligation's authority.

An implementation SHALL NOT fabricate a space the descriptor does not declare; this is the two-sided preservation obligation of [Conformance §6](conformance.md). A program-lifetime value whose required space the selected descriptor does not declare is a compile-time error, not a fallback placement. A managed-substrate descriptor (the JavaScript Substrate profile) declares no memory spaces; there, program-lifetime values are realised by the host value model under the carrier-realisation rule of [Backend Lowering Architecture §4.5](backend-lowering-architecture.md), and the `Resides` obligation is discharged by that profile's declaration.

### Platform Package Ownership and Selection

Platform declarations separate hardware facts, execution environments, communication protocols, and workload profiles into distinct single-owner layers:

| Layer | Responsibility |
|-------|----------------|
| **Contracts** | Shared MMIO, admission-evidence, region, mapping, transaction, grant, and predicate contracts; BAREWire supplies memory-layout vocabulary |
| **Abstract Machines** | Instruction semantics and widths independent of host CPU and OS admission policy |
| **Silicon** | Architecture, compute-block capabilities, peripheral interfaces, and concrete part/package facts |
| **Products** | Physical assembly: component selection, memory configuration, wiring, clocks, and connectors |
| **Virtual Machines** | Guest-machine memory, resource, boot, and discovery descriptions |
| **Environments** | Execution ABI, runtime services, native bindings, and host admission contracts |
| **Protocols** | Wire/communication layouts, negotiation, sequencing, and transports independent of host sockets |
| **Profiles** | Selected hardware/environment composition and image or workload budgets |

The following ownership and selection rules SHALL hold:

1. **Single-owner reuse without double-counting**: Shared silicon declarations compose into products and profiles through explicit package dependencies and immutable references rather than duplicating region declarations. Shared physical memory across multi-block silicon SHALL be accounted once; accessible views SHALL NOT create additional capacity or establish implicit device mappings.
2. **Explicit grant and target discipline**: Hardware availability in a silicon or product package SHALL NOT implicitly grant application register or MMIO access, nor implicitly select multiple compilation targets from a multi-compute-block product. Applications own their register mappings, device grants, and timing predicates.
3. **Authoritative transitive selection**: A deployable profile selects exactly one fully qualified `[platform] description` export in its `.fidproj` manifest. CCS SHALL resolve that description strictly within the selected package's transitive source closure without merging unrelated catalogue descriptions. Reference-only catalogues SHALL NOT export a selectable `[platform] description`.
4. **No implicit inference from descriptive categories**: Descriptive hardware categories (desktop, mobile, SBC, development board, server) SHALL NOT select bit widths, runtime services, or permissions. Hardware revision distinctions require applicability evidence; a schematic document issue number alone does not establish physical PCB artwork or component population.
