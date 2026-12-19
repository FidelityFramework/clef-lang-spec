---
title: "Access Kinds"
weight: 465
category: Representation
status: normative
---

Access kinds define the compile-time read/write permission coeffect on [memory regions](memory-regions.md), mutable and immutable bindings, arrays and borrowed views, arena sentinels, FFI shared buffers, and hardware device grants ([Platform Predicates §4](platform-predicates.md#4-device-access-consumer)). They are inferred and checked on the [Program Hypergraph](program-hypergraph.md) without exposing raw pointer arithmetic in Clef source or portable MLIR.

## Overview

Clef has **no user-denotable raw pointer type and no `Ptr.*` pointer-arithmetic module**. Pointers exist strictly below the portable MLIR witness boundary inside target backends ([Backend Lowering Architecture](backend-lowering-architecture.md)).

Inside Clef, access discipline follows **hypergraph-inferred permissions with explicit conversions at binding and forwarding boundaries**:

1. **Ordinary source syntax in interior code.** Authors write ordinary Clef types and expressions — a non-volatile read-only scalar in `Flash`, `Stack`, or `Sram` is simply `int`, and writing a writable cell or buffer slot uses `v <- 5` or `buf.[i] <- 5` rather than manually selecting a write verb or wrapping every value in an access-kind container.
2. **Hypergraph coeffect lattice (`QF_BV`).** CCS tracks both **permitted** and **used** access masks on every PHG node (outside Hindley-Milner generalization, following the same coeffect discipline as [Width Inference §5](width-inference.md#5-width-and-representation-as-a-coeffect) and [Grade Discipline §3.6 & §4.1](grade-discipline.md#36-support-is-a-coeffect-not-a-type-parameter)), and surfaces the settled permissions live in editor tooling (Lattice / LSP).
3. **Explicit permission conversions for binding and forwarding.** Narrowing a capability when binding to a stricter permission or forwarding a restricted capability across a function or module boundary uses an explicit conversion node in the hypergraph, keeping permission handoffs auditable in both source and graph.
4. **Explicit external boundary contracts.** Opaque boundaries where the compiler cannot inspect foreign code or silicon — **Farscape / BAREWire** FFI descriptors (`ReadOnlyBufferDescriptor`, `WritableBufferDescriptor`, `BorrowedResultViewDescriptor`, `CHandle<'T>`) and **`DeviceRegion` / `DeviceRegister` / `DeviceGrant`** (`Mmio`) hardware declarations — carry explicit access contracts.

Access kinds prevent:
- Writing to read-only storage (`Flash`, immutable bindings and strings, arena floor sentinels, `ReadOnly` containers and nested mutable fields projected through them, input registers).
- Reading from write-only storage (write-only cells, buffers, or hardware registers).
- Conflicting mutation across shared FFI or device-buffer intervals.

## The Access Lattice

Access permissions form a 2-bit bounded lattice over `{Read, Write}` discharged in `QF_BV` ([Grade Discipline §4.1](grade-discipline.md#41-two-solver-calls)):

```text
        ReadWrite (11 = {R, W})
           /             \
  ReadOnly (01 = {R})   WriteOnly (10 = {W})
           \             /
           Neither (00 = ∅)
```

| Kind | Bitmask | Read | Write | CMSIS Equivalent | Use Case |
|------|---------|------|-------|------------------|----------|
| `Neither` | `00` | No | No | — | Pure pass-through / forwarding use (neither loads nor stores) |
| `ReadOnly` | `01` | Yes | No | `__I` | Input registers, `Flash`, immutable values & strings, arena floor sentinels |
| `WriteOnly` | `10` | No | Yes | `__O` | Output/set-reset registers, write-only cells & buffers |
| `ReadWrite` | `11` | Yes | Yes | `__IO` | Mutable bindings, `array<'T>`, `View<'T>`, `Sram`/`Stack`/`Arena` storage, bidirectional registers |

### Permitted vs. Used Coeffects

For every storage-backed node in the Program Hypergraph:
- **`permitted`** flows forward from the storage root (`Flash` constant → `01`, mutable `Stack`/`Sram`/`Arena` cell → `11`, `DeviceGrant` / FFI buffer contract → declared mask, or an explicit narrowing conversion).
- **`used`** flows backward by bitwise OR (`⊔`) across all actual operations on that node: a load contributes `01`, a store (`<-`) contributes `10`, and pure forwarding contributes `00`.
- At elaboration, CCS verifies the 2-bit containment check **`used ⊆ permitted`** (`(used &&& ~~~permitted) = 0`):
  - `used` contains `Write` (`10`) where `permitted` lacks `Write` → **`CCS8020`**.
  - `used` contains `Read` (`01`) where `permitted` lacks `Read` → **`CCS8021`**.
  - A binding or forwarding handoff attempts to widen or switch incompatible permissions → **`CCS8022`**.

### Transitive Read-Only Propagation and Aliasing

Every projection edge in the hypergraph (record field access, array/view indexing, subview slicing) inherits its parent's `permitted` mask transitively:

```text
child.permitted = parent.permitted &&& child.intrinsicPermitted
```

If a `ReadOnly` container holds a record containing a `mutable` field or an `array<'T>`, writes through that projection (`c.mutableField <- 5`, `c.items.[i] <- 5`) still violate `used ⊆ permitted` and are rejected with `CCS8020`. Similarly, CCS tracks record-field write sites across indexed stores, `Array.blit`, local field aliases, and mutating callees: initializing a mutated record field with a `ReadOnly` array or buffer violates permission non-widening and **SHALL** be rejected with **`CCS8022`**, and mutating a `ReadOnly` function return value (across `Block`, `If`, or `Match` return paths) **SHALL** be rejected with **`CCS8020`**. Where a `ReadOnly` view borrows from writable backing storage (`Stack`, `Sram`, `Arena`, or shared FFI buffer), the hypergraph additionally enforces aliasing exclusion so no conflicting mutable alias can write during the active read-only interval ([FFI Boundary §5.6](ffi-boundary.md#56-boundary-proof-obligations)).

## Interior Usage Semantics

### ReadOnly

Non-volatile `ReadOnly` scalars are ordinary Clef values (e.g., `int`, `string`), with `permitted = ReadOnly` recorded on the hypergraph. No store operations are emitted against `ReadOnly` storage, sentinels, or register grants.

```fsharp
// Program-lifetime immutable values live in Flash with permitted = ReadOnly
let threshold = 1024
let lookupTable = [ 0; 1; 4; 9; 16 ]
let scratchBuf = mutable [ 0; 0; 0; 0 ]

let readEntry (i: int) : int =
    lookupTable.[i]        // OK: used = Read (01) <= ReadOnly (01)
    // lookupTable.[i] <- 0 // ERROR CCS8020: used = Write (10) not in ReadOnly (01)
```

### WriteOnly

`WriteOnly` targets permit store operations (`v <- 5`, `buf.[i] <- 5`, or `Mmio.write*`) only. CCS infers `used = Write (10)` and emits no load instructions. Any read (`let x = v`, `v <- v + 1`) contributes `Read (01)` and is rejected with `CCS8021`.

```fsharp
// Writing uses ordinary assignment; CCS checks used = Write (10) <= WriteOnly (10)
let writePulse (output: outref<int>) =
    output <- 5             // OK: store only (no load emitted)
    // output <- output + 1 // ERROR CCS8021: RHS reads a WriteOnly location
```

### ReadWrite

`ReadWrite` storage permits both loads and stores (`used = ReadWrite (11) <= ReadWrite (11)`).

## Explicit Permission Conversions for Binding and Forwarding

Within a function body, CCS infers `used` automatically without source annotations. When **binding** a value to a narrower permission contract or **forwarding** a restricted capability across a function or module boundary, Clef requires an explicit permission-conversion node in the hypergraph:

| From (`permitted`) | To (`permitted`) | Explicit Conversion Allowed |
|--------------------|------------------|-----------------------------|
| `ReadWrite` (`11`) | `ReadOnly` (`01`) | Yes (drops `Write` capability) |
| `ReadWrite` (`11`) | `WriteOnly` (`10`) | Yes (drops `Read` capability) |
| `ReadOnly` (`01`) | `ReadWrite` (`11`) | No (`CCS8022`) |
| `WriteOnly` (`10`) | `ReadWrite` (`11`) | No (`CCS8022`) |
| `ReadOnly` (`01`) | `WriteOnly` (`10`) | No (`CCS8022`) |
| `WriteOnly` (`10`) | `ReadOnly` (`01`) | No (`CCS8022`) |

Explicit conversion nodes serve two roles:
1. **Auditability at boundaries:** Handoffs that narrow `ReadWrite` to `ReadOnly` or forward a `WriteOnly` capability appear as explicit graph nodes rather than silent implicit coercions ([NTU Dimensional Architecture §7.2](ntu-dimensional-architecture.md#72-dimensional-type-identity)).
2. **Zero spurious loads on `WriteOnly` forwarding:** Forwarding a `WriteOnly` location through an explicit forwarding binding preserves `used = Neither (00)` at the handoff site, so no value load is emitted until an actual read site (which is diagnosed as `CCS8021`).

```fsharp
// Explicit narrowing at binding / forwarding boundary
let summarize (buf: View<int>) =
    let ro = View.asReadOnly buf   // Explicit ReadWrite (11) -> ReadOnly (01) graph node
    View.length ro
```

## Access and Passing Types

Following [RFC 0008](../rfcs/rfc-0008-attribute-rationalization.md), access and passing discipline at parameter and handle boundaries is expressed by **nominal types**, never by attributes. Each type carries a fixed `permitted` access kind; the lattice rules above apply to them unchanged:

| Type | `permitted` | Replaces | Use |
|------|-------------|----------|-----|
| `byref<'T>` | `ReadWrite` (`11`) | `[<ByRef>]` | Mutable by-reference parameter |
| `inref<'T>` | `ReadOnly` (`01`) | `[<ByRef(ReadOnly)>]`, `[<In>]`, `[<NoCopy>]` on parameters | Read-only by-reference parameter (pass large `noCopy` structs without copying) |
| `outref<'T>` | `WriteOnly` (`10`) | `[<ByRef(WriteOnly)>]`, `[<Out>]` | Write-only by-reference out-parameter |
| `View<'T>` | `ReadWrite` (`11`) | — | Borrowed writable view |
| `ReadOnlyView<'T>` | `ReadOnly` (`01`) | `[<ReadOnly>]` on a view parameter | Borrowed read-only view |
| `WriteOnlyView<'T>` | `WriteOnly` (`10`) | `[<WriteOnly>]` on a view parameter | Borrowed write-only view |
| `JsRef<'T>` | `ReadWrite` (`11`) | — | JavaScript host handle ([JavaScript Boundary](javascript-boundary.md)) |
| `ReadOnlyJsRef<'T>` | `ReadOnly` (`01`) | `[<ReadOnly>]` on a `JsRef<'T>` parameter | Read-only JavaScript host handle |

Declaration-level `[<ReadOnly>]` on a `val` or `let` is **omitted** rather than replaced: bindings are immutable and read-only by default, and a function that exposes read-only storage returns `ReadOnlyView<'T>` or `ReadOnlyJsRef<'T>`. Applying `[<ReadOnly>]`, `[<WriteOnly>]`, `[<ByRef(...)>]`, `[<In>]`, `[<Out>]`, or `[<NoCopy>]` is rejected with `CCS0040 [RemovedAttribute]`.

**Non-widening and explicit narrowing/borrowing are preserved.** The conversions in [Explicit Permission Conversions](#explicit-permission-conversions-for-binding-and-forwarding) apply to these types exactly: `byref<'T>` narrows explicitly to `inref<'T>` or `outref<'T>`, `View<'T>` explicitly to `ReadOnlyView<'T>` or `WriteOnlyView<'T>` (`View.asReadOnly`, `View.asWriteOnly`), and `JsRef<'T>` explicitly to `ReadOnlyJsRef<'T>` — there is zero implicit coercion between passing types. Likewise, forming a reference for any `byref<'T>`, `outref<'T>`, or `inref<'T>` parameter SHALL write an explicit prefix borrow `&e` at the call site (borrowing immutable storage as `byref`/`outref` is `CCS8020`; overlapping borrows where at least one permits writing are excluded; borrowed references cannot escape their storage scope or be captured in closures). The reverse widenings (`inref<'T> -> byref<'T>`, `ReadOnlyView<'T> -> View<'T>`, `ReadOnlyJsRef<'T> -> JsRef<'T>`) are rejected with `CCS8022` (`canConvert accReadOnly accReadWrite = false`). Writing through `inref<'T>`, `ReadOnlyView<'T>`, or `ReadOnlyJsRef<'T>` is `CCS8020`; reading through `outref<'T>` or `WriteOnlyView<'T>` is `CCS8021`. Deep `ReadOnly` projection through these types blocks nested writes (`projectPerm`).

```clef
let fill (dst: WriteOnlyView<int>) (v: int) =
    for i in 0 .. dst.Length - 1 do dst.[i] <- v

let tryParse (src: ReadOnlyView<byte>) (result: outref<int>) : bool = ...

let norm (p: inref<Vec3>) : float = sqrt (p.X * p.X + p.Y * p.Y + p.Z * p.Z)

let zipMapColumns<'A, 'B, 'C>
    (a: ReadOnlyView<'A>) (b: ReadOnlyView<'B>) (dst: View<'C>)
    (f: inline 'A -> 'B -> 'C) : unit = ...
```

## View Disjointness (`View.disjoint`) and Two-Tier Inferred `StructOfArrays`

`View.disjoint : ReadOnlyView<'A> -> ReadOnlyView<'B> -> bool` is an erased ghost intrinsic proving storage non-interference between two views without exposing raw addresses. It discharges at zero runtime cost under four sound rules: (1) distinct element types `T_i <> T_j`, (2) distinct storage roots or memory regions (`Flash` vs `Arena`, distinct bindings/allocations), (3) distinct same-arena allocations or non-overlapping `View.slice` intervals `[p_1, p_1 + s_1)` and `[p_2, p_2 + s_2)` with `p_1 + s_1 <= p_2` in `QF_LIA`, or (4) projection inheritance from distinct columns of a Tier-2 `StructOfArrays` record.

An immutable `struct` record (`type R : struct = { ... }`) with `K >= 2` `View<'T>` / `ReadOnlyView<'T>` / `array<'T>` fields settles to:
- **Tier 1 (`SharedLength`)** when its header-only `invariant` proves equal column lengths (sound even when columns alias): canonical `(K + 1)`-word `{ len, bare_ptr_0..K-1 }` layout and unified bounds proof across sibling columns, retaining per-column `(AccessPerm_j, MemoryRegion_j, Lifetime_j)` coeffects.
- **Tier 2 (`DisjointColumns`)** when Tier 1 holds and `View.disjoint` is proved for every column pair where at least one column permits `Write` (two `ReadOnlyView` columns may safely alias): additionally licenses `noalias` SIMD (`DpLoopSimd4`), concurrent `and!` fractional splits, independent FPGA BRAM banks, parallel AIE DMA BDs, and single-slab aligned `Arena` fusion.
- **Ordinary `Sequential Views`** when no equal-length invariant is proved (or a column field is `mutable`).

The inferred tiers above apply without annotation. A record may additionally request the explicit Struct-of-Arrays representation with the `structOfArrays` / `structOfArrays(alignment = ...)` type trait ([Type Definitions](type-definitions.md#type-traits)).

## External Boundaries: Hardware MMIO and FFI

### Device Register Permissions (`Peripheral`)

Hardware register access combines static `DeviceRegion`, `DeviceRegister`, `DeviceMapping`, and `DeviceGrant` declarations checked under [Platform Predicates §4](platform-predicates.md#4-device-access-consumer). Unlike non-volatile `int` values in `Flash`/`Sram`, `Peripheral` accesses are **volatile bus transactions**:

- Reads may be side-effecting (clearing status flags or popping FIFOs) and SHALL NOT be deduplicated, hoisted, or elided as pure `int` values.
- Writes SHALL emit the exact `TransactionBits` declared on `DeviceRegister` (never shrunk to a narrower width even if the written literal fits in fewer bits); CCS checks range coverage of the written value against that declared transaction width.
- Both the register's hardware `AccessKind` (`ReadOnly`, `WriteOnly`, `ReadWrite`) and the workload's `DeviceGrant` permission SHALL admit every `Mmio.read*` or `Mmio.write*` operation before lowering (`CCS8020`/`CCS8021`/`CCS8210`).

Raw numeric addresses and pointer casts are never used to construct register handles.

### Farscape and BAREWire FFI Boundaries

At C FFI boundaries, CCS cannot inspect foreign implementations. Access permissions are therefore declared explicitly through Farscape and BAREWire boundary descriptors (`ReadOnlyBufferDescriptor`, `WritableBufferDescriptor`, `BorrowedResultViewDescriptor`, and opaque `CHandle<'T>`), and enforced against interior hypergraph coeffects under [FFI Boundary §5.6](ffi-boundary.md#56-boundary-proof-obligations) (`CCS8426`).

## Grammar

```fsgrammar
access-kind :=
    ReadOnly
    WriteOnly
    ReadWrite

access-passing-type :=
    byref '<' type '>'              -- ReadWrite
    inref '<' type '>'              -- ReadOnly
    outref '<' type '>'             -- WriteOnly
    View '<' type '>'               -- ReadWrite
    ReadOnlyView '<' type '>'       -- ReadOnly
    WriteOnlyView '<' type '>'      -- WriteOnly
    JsRef '<' type '>'              -- ReadWrite
    ReadOnlyJsRef '<' type '>'      -- ReadOnly
```

## Diagnostics

| Code | Message |
|------|---------|
| CCS8020 | Cannot write to `ReadOnly` storage, view, projection, sentinel, or register |
| CCS8021 | Cannot read from `WriteOnly` storage, location, or register |
| CCS8022 | Access kind mismatch (widening or incompatible permission at binding/forwarding boundary) |

## Mechanized Verification

The normative laws of this chapter are mechanized with zero axioms in the workspace proof suite and verified via `./build.ps1 proofs verify`:

- [AccessLattice.v](../theories/Semantics/AccessLattice.v) (`ClefSpec.Semantics.AccessLattice`): bounded 2-bit `QF_BV` lattice laws, deep `ReadOnly` transitive projection (`projectPerm_blocks_nested_mutable_write`), Option 3 explicit conversion safety (`convert_preserves_safety`), and operational `Load`/`Store`/`Forward` soundness (`hypergraph_access_sound`).
- [BareWireCodec.v](../theories/Boundary/BareWireCodec.v) (`ClefSpec.Boundary.BareWireCodec`): zero-copy `MemView` sub-slice bounds safety composed with `projectPerm` (`view_subslice_bounds_and_perm_safe`).
- [WorkspaceBridge.v](../theories/EndToEnd/WorkspaceBridge.v) (`ClefSpec.EndToEnd.WorkspaceBridge`): cross-layer composition linking `FarscapeBoundary.AccessKind` wire round-trips (`boundary_wire_narrow_and_ops_safe`), PHG staged discharge & SMT guard elision (`phg_staged_access_discharge_elides_guard`), and fail-closed binary emission rejection on illegal conversions or access violations (`access_violation_triggers_fail_closed_gate`).
- [Fractional Permissions and Execution Lanes](fractional-permissions.md) ([FractionalPermissions.v](../theories/Semantics/FractionalPermissions.v)): orthogonal `QF_LRA` Boyland fractional share splitting and structured join restoration for `use`/`use!` + `and!` without weakening `canConvert accReadOnly accReadWrite = false`.
