---
title: "Access Kinds"
weight: 461
category: Representation
status: normative
---

Access kinds define the compile-time read/write permission coeffect on [memory regions](memory-regions.md), mutable and immutable bindings, arrays and region-backed views, arena sentinels, FFI shared buffers, and hardware device grants ([Platform Predicates §4](platform-predicates.md#4-device-access-consumer)). They are inferred and checked on the [Program Hypergraph](program-hypergraph.md) without exposing raw pointer arithmetic or source lifetime annotations in Clef source or portable MLIR.

## Overview

Clef has **no user-denotable raw pointer type and no `Ptr.*` pointer-arithmetic module**. Pointers exist strictly below the portable MLIR witness boundary inside target backends ([Backend Lowering Architecture](backend-lowering-architecture.md)).

The implementation shall infer interior access permissions on the Program Hypergraph and represent permission conversions at binding and forwarding boundaries.

**NOTE** [Access kinds](/docs/design/types/bcl-to-ntu/#access-kinds) relates these permissions to device registers.

1. **Interior expressions.** Non-volatile read-only scalars in `Flash`, `Stack` and `Sram` retain their ordinary value types, such as `int`. Assignments to writable cells and buffer slots use `v <- 5` and `buf.[i] <- 5`, respectively.
2. **Hypergraph coeffect lattice (`QF_BV`).** The implementation shall track both **permitted** and **used** access masks on every PHG node (outside Hindley-Milner generalization, following the same coeffect discipline as [Width Inference §5](width-inference.md#5-width-and-representation-as-a-coeffect) and [Grade Discipline §3.6 & §4.1](grade-discipline.md#36-support-is-a-coeffect-not-a-type-parameter)).
3. **Binding and forwarding.** Narrowing a capability or forwarding a restricted capability across a function or module boundary requires an explicit conversion node.
4. **Explicit external boundary contracts.** Opaque boundaries where the compiler cannot inspect foreign code or silicon — **Farscape / BAREWire** FFI descriptors (`ReadOnlyBufferDescriptor`, `WritableBufferDescriptor`, `ResultViewDescriptor`, `CHandle<'T>`) and **`DeviceRegion` / `DeviceRegister` / `DeviceGrant`** (`Mmio`) hardware declarations — carry explicit access contracts.

**NOTE** Lattice displays the settled access permissions through the language server.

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
  - `used` contains `Write` (`10`) where `permitted` lacks `Write` → **`CLEF4029`**.
  - `used` contains `Read` (`01`) where `permitted` lacks `Read` → **`CLEF4030`**.
  - A binding or forwarding handoff attempts to widen or switch incompatible permissions → **`CLEF4031`**.

### Transitive Read-Only Propagation and Aliasing

Every projection edge in the hypergraph (record field access, array/view indexing, subview slicing) inherits its parent's `permitted` mask transitively:

```text
child.permitted = parent.permitted &&& child.intrinsicPermitted
```

For a `ReadOnly` container, writes through nested projections such as `c.mutableField <- 5` and `c.items.[i] <- 5` violate `used ⊆ permitted` (`CLEF4029`). The implementation shall track record-field writes through indexed stores, `Array.blit`, local field aliases and mutating callees. It shall reject initialization of a mutated record field with a `ReadOnly` array or buffer (`CLEF4031`) and mutation of a `ReadOnly` function result on any `Block`, `If` or `Match` return path (`CLEF4029`).

While a `ReadOnly` view references writable backing storage (`Stack`, `Sram`, `Arena` or a shared FFI buffer), a program shall not write through a conflicting mutable alias ([FFI Boundary §5.6](ffi-boundary.md#56-boundary-proof-obligations)).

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
    // lookupTable.[i] <- 0 // ERROR CLEF4029: used = Write (10) not in ReadOnly (01)
```

### WriteOnly

`WriteOnly` targets permit store operations (`v <- 5`, `buf.[i] <- 5`, or `Mmio.write*`) only. CCS infers `used = Write (10)` and emits no load instructions. Any read (`let x = v`, `v <- v + 1`) contributes `Read (01)` and is rejected with `CLEF4030`.

```fsharp
// Writing uses ordinary assignment; CCS checks used = Write (10) <= WriteOnly (10)
let writePulse (output: outref<int>) =
    output <- 5             // OK: store only (no load emitted)
    // output <- output + 1 // ERROR CLEF4030: RHS reads a WriteOnly location
```

### ReadWrite

`ReadWrite` storage permits both loads and stores (`used = ReadWrite (11) <= ReadWrite (11)`).

## Explicit Permission Conversions for Binding and Forwarding

Within a function body, CCS infers `used` automatically without source annotations. When **binding** a value to a narrower permission contract or **forwarding** a restricted capability across a function or module boundary, Clef requires an explicit permission-conversion node in the hypergraph:

| From (`permitted`) | To (`permitted`) | Explicit Conversion Allowed |
|--------------------|------------------|-----------------------------|
| `ReadWrite` (`11`) | `ReadOnly` (`01`) | Yes (drops `Write` capability) |
| `ReadWrite` (`11`) | `WriteOnly` (`10`) | Yes (drops `Read` capability) |
| `ReadOnly` (`01`) | `ReadWrite` (`11`) | No (`CLEF4031`) |
| `WriteOnly` (`10`) | `ReadWrite` (`11`) | No (`CLEF4031`) |
| `ReadOnly` (`01`) | `WriteOnly` (`10`) | No (`CLEF4031`) |
| `WriteOnly` (`10`) | `ReadOnly` (`01`) | No (`CLEF4031`) |

The implementation shall represent narrowing and forwarding explicitly in the graph ([NTU Dimensional Architecture §7.2](ntu-dimensional-architecture.md#72-dimensional-type-identity)). Forwarding a `WriteOnly` location shall preserve `used = Neither (00)` at the forwarding site and shall not emit a load. An actual read violates the permission (`CLEF4030`).

```fsharp
// Explicit narrowing at binding / forwarding boundary
let summarize (buf: View<int>) =
    let ro = View.asReadOnly buf   // Explicit ReadWrite (11) -> ReadOnly (01) graph node
    View.length ro
```

## Access and Passing Types

At parameter and handle boundaries, each nominal passing type specifies a fixed `permitted` access kind. The access lattice applies to these types.

| Type | `permitted` | Rejected attribute form | Use |
|------|-------------|----------|-----|
| `byref<'T>` | `ReadWrite` (`11`) | `[<ByRef>]` | Mutable by-reference parameter |
| `inref<'T>` | `ReadOnly` (`01`) | `[<ByRef(ReadOnly)>]`, `[<In>]`, `[<NoCopy>]` on parameters | Read-only by-reference parameter (pass large `noCopy` structs without copying) |
| `outref<'T>` | `WriteOnly` (`10`) | `[<ByRef(WriteOnly)>]`, `[<Out>]` | Write-only by-reference out-parameter |
| `View<'T>` | `ReadWrite` (`11`) | — | Region-backed writable view |
| `ReadOnlyView<'T>` | `ReadOnly` (`01`) | `[<ReadOnly>]` on a view parameter | Region-backed read-only view |
| `WriteOnlyView<'T>` | `WriteOnly` (`10`) | `[<WriteOnly>]` on a view parameter | Region-backed write-only view |
| `JsRef<'T>` | `ReadWrite` (`11`) | — | JavaScript host handle ([JavaScript Boundary](javascript-boundary.md)) |
| `ReadOnlyJsRef<'T>` | `ReadOnly` (`01`) | `[<ReadOnly>]` on a `JsRef<'T>` parameter | Read-only JavaScript host handle |

Bindings are immutable and read-only by default. A function can expose a read-only view or JavaScript handle as `ReadOnlyView<'T>` or `ReadOnlyJsRef<'T>`, respectively. The implementation shall reject `[<ReadOnly>]`, `[<WriteOnly>]`, `[<ByRef(...)>]`, `[<In>]`, `[<Out>]` and `[<NoCopy>]` (`CLEF6003`).

The implementation shall apply the [explicit permission conversions](#explicit-permission-conversions-for-binding-and-forwarding) to passing types. It shall not coerce one passing type to another implicitly. A program may narrow `byref<'T>` to `inref<'T>` or `outref<'T>`, `View<'T>` to `ReadOnlyView<'T>` or `WriteOnlyView<'T>` (`View.asReadOnly`, `View.asWriteOnly`), and `JsRef<'T>` to `ReadOnlyJsRef<'T>`. The implementation shall reject reverse conversions (`CLEF4031`), writes through read-only references, views or their projections (`CLEF4029`) and reads through write-only references or views (`CLEF4030`).

Clef separates explicit call-boundary passing references from escaping storage. The types `byref<'T>`, `inref<'T>` and `outref<'T>` are call-boundary passing types whose lifetimes and aliasing are resolved on the Program Hypergraph without source lifetime annotations; escaping mutable captures, arenas, views and concurrent shares are resolved through [Memory Regions](memory-regions.md), [Promotion of Escaping Mutable Locals](inference-supplementary.md#promotion-of-escaping-mutable-locals-to-objects) and [Fractional Permissions](fractional-permissions.md).

An address-of expression `&e` forms a passing reference to the storage of `e` without copying its value. For each `byref<'T>` or `outref<'T>` parameter, the implementation shall require an explicit `&e` at the call site or an existing reference of the same passing type, and `e` shall name mutable storage whose access kind permits writing (`CLEF4029`). For an `inref<'T>` parameter, the implementation shall accept an existing `inref<'T>`, an explicit `&e`, or a value expression whose storage the Program Hypergraph resolves directly without copying.

The Program Hypergraph resolves aliasing among active passing references at Clef call sites. A program shall not hold overlapping active passing references simultaneously if either one permits writing (`CLEF7002`). The implementation shall treat simultaneous references to provably distinct fields at non-overlapping storage offsets of the same mutable record or struct as disjoint. A field and its enclosing record overlap, as do two fields whose explicit storage intervals intersect. The [alignment restrictions on explicitly placed fields](type-definitions.md#field-modifiers) apply even to disjoint field references (`CLEF7044`). At an exported or foreign-callable boundary, the implementation shall not assume that two writable `byref<'T>` or `outref<'T>` parameters are disjoint unless an explicit boundary contract establishes non-aliasing.

A program shall not let a passing reference (`byref<'T>`, `inref<'T>` or `outref<'T>`) outlive its storage, capture it in a function value or store it in a record, union, tuple or array (`CLEF7003`). The [lifetime constraints](memory-regions.md#lifetime-constraints) govern references returned from a function.

The implementation shall supply `View.itemRef : View<'T> -> int -> byref<'T>` under the same required bounds proof as indexing. For `View.itemRef v i` the obligation is `0 <= i < v.Length`. The reference denotes the element in place, including an element whose type has the `noCopy` trait.

**EXAMPLE 1**

```clef
let fill (dst: WriteOnlyView<int>) (v: int) =
    for i in 0 .. dst.Length - 1 do dst.[i] <- v

let tryParse (src: ReadOnlyView<byte>) (result: outref<int>) : bool = ...

let norm (p: inref<Vec3>) : float = sqrt (p.X * p.X + p.Y * p.Y + p.Z * p.Z)

let zipMapColumns<'A, 'B, 'C>
    (a: ReadOnlyView<'A>) (b: ReadOnlyView<'B>) (dst: View<'C>)
    (f: inline 'A -> 'B -> 'C) : unit = ...
```

**EXAMPLE 2**

```clef
type Pair : struct = { mutable First: int; mutable Second: int }

let inc (r: byref<int>) = r <- r + 1
let swap (a: byref<int>) (b: byref<int>) =
    let t = a in a <- b; b <- t

let firstRef (p: byref<Pair>) : byref<int> = &p.First

let update () =
    let mutable p = { First = 1; Second = 2 }
    swap &p.First &p.Second
    let r = firstRef &p
    r <- 9
```

The swap exchanges the fields. The final assignment sets `p.First` to `9`. With `let mutable n = 0`, `inc &n` sets `n` to `1`. The calls `swap &n &n` and `swap &p.First &p.First` each overlap two writable passing references (`CLEF7002`). With `let n = 0`, `inc &n` attempts a writable reference to immutable storage (`CLEF4029`).

**EXAMPLE 3**

```clef
type Big : struct, noCopy = { A: int; B: int }
let sum (v: inref<Big>) = v.A + v.B
let big : Big = { A = 1; B = 2 }
let total1 = sum big
let total2 = sum &big
```

Both `total1` and `total2` evaluate to `3` without copying `big`: the Program Hypergraph resolves read-only storage access for `inref<Big>` directly from `big`, and explicit `&big` remains accepted. Two simultaneous `inref` references to `big` can share its storage.

## View Disjointness (`View.disjoint`) and Two-Tier Inferred `StructOfArrays`

`View.disjoint : ReadOnlyView<'A> -> ReadOnlyView<'B> -> bool` is an erased ghost intrinsic proving storage non-interference between two views without exposing raw addresses. It discharges at zero runtime cost under four sound rules: (1) distinct element types `T_i <> T_j` where neither type can be reinterpreted in place as the other (excluding compatible pairs such as an enumeration and its underlying integer or `char` carrier, [Types and Type Constraints](types-and-type-constraints.md#type-conversions)), (2) distinct storage roots or memory regions (`Flash` vs `Arena`, distinct bindings/allocations, subject to arena backing-array exclusivity in [Memory Regions](memory-regions.md#arena)), (3) distinct same-arena allocations or non-overlapping `View.slice` intervals `[p_1, p_1 + s_1)` and `[p_2, p_2 + s_2)` with `p_1 + s_1 <= p_2` in `QF_LIA`, or (4) projection inheritance from distinct columns of a Tier-2 `StructOfArrays` record.

An immutable `struct` record (`type R : struct = { ... }`) with `K >= 2` `View<'T>` / `ReadOnlyView<'T>` / `array<'T>` fields settles to:
- **Tier 1 (`SharedLength`)** when its header-only `invariant` proves equal column lengths (sound even when columns alias): canonical `(K + 1)`-word `{ len, bare_ptr_0..K-1 }` layout and unified bounds proof across sibling columns, retaining per-column `(AccessPerm_j, MemoryRegion_j, Lifetime_j)` coeffects.
- **Tier 2 (`DisjointColumns`)** when Tier 1 holds and `View.disjoint` is proved for every column pair where at least one column permits `Write` (two `ReadOnlyView` columns may safely alias): additionally permits SIMD execution with non-aliasing column accesses (`noalias`), concurrent `and!` fractional splits, independent FPGA BRAM banks, parallel AIE DMA BDs, and single-slab aligned `Arena` fusion.
- **Ordinary `Sequential Views`** when no equal-length invariant is proved (or a column field is `mutable`).

**NOTE** The compiler identifies the four-lane SIMD loop form as `DpLoopSimd4`.

The inferred tiers above apply without annotation. A record may additionally request the explicit Struct-of-Arrays representation with the `structOfArrays` / `structOfArrays(alignment = ...)` type trait ([Type Definitions](type-definitions.md#type-traits)).

## External Boundaries: Hardware MMIO and FFI

### Device Register Permissions (`Peripheral`)

The implementation shall check `DeviceRegion`, `DeviceRegister`, `DeviceMapping`
and `DeviceGrant` declarations under [Platform Predicates §4](platform-predicates.md#4-device-access-consumer).
Each `Peripheral` access is a volatile bus transaction.

- A read can clear status flags or remove a FIFO element. The implementation shall not deduplicate, hoist or elide such reads.
- Writes SHALL emit the exact `TransactionBits` declared on `DeviceRegister` (never shrunk to a narrower width even if the written literal fits in fewer bits); CCS checks range coverage of the written value against that declared transaction width.
- Both the register's hardware `AccessKind` (`ReadOnly`, `WriteOnly`, `ReadWrite`) and the workload's `DeviceGrant` permission shall admit every `Mmio.read*` or `Mmio.write*` operation before lowering (`CLEF4029`/`CLEF4030`/`CLEF7024`).

Raw numeric addresses and pointer casts are never used to construct register handles.

### Farscape and BAREWire FFI Boundaries

At C FFI boundaries, CCS cannot inspect foreign implementations. Access permissions are therefore declared explicitly through Farscape and BAREWire boundary descriptors (`ReadOnlyBufferDescriptor`, `WritableBufferDescriptor`, `ResultViewDescriptor`, and opaque `CHandle<'T>`), and enforced against interior hypergraph coeffects under [FFI Boundary §5.6](ffi-boundary.md#56-boundary-proof-obligations) (`CCS8426`).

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
| CLEF4029 | Write through storage lacking write permission, or formation of a writable reference to immutable or read-only storage |
| CLEF4030 | Read through storage, a reference or a view lacking read permission |
| CLEF4031 | Widening or incompatible conversion of an access kind |
| CLEF7002 | Simultaneous overlapping passing references where at least one permits writing |
| CLEF7003 | Passing reference escapes its storage or is captured or stored in an aggregate |

## Mechanized Verification

The implementation shall establish `used ⊆ permitted` for loads, stores and forwarding on the Program Hypergraph. Projection and explicit narrowing shall preserve that inclusion. A zero-copy subview shall remain within the bounds of its backing view and retain the applicable access restrictions.

At a BAREWire boundary the encoded and decoded access permissions shall agree. A guard may be elided only when its obligation is discharged. An illegal permission conversion or access violation shall prevent binary emission.

The splitting and restoration of fractional shares in `use`, `use!` and `and!` ([Fractional Permissions and Execution Lanes](fractional-permissions.md)) shall preserve the access restrictions. Recombination of shares does not widen `ReadOnly` to `ReadWrite`.
