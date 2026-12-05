---
title: "Access Kinds"
weight: 465
category: Representation
status: normative
---

Access kinds define the compile-time read/write permission coeffect on [memory regions](memory-regions.md), borrowed views (`ReadOnlyView<'T>`, `View<'T>`), arena sentinels, FFI shared buffers, and hardware device grants ([Platform Predicates §4](platform-predicates.md#4-device-access-consumer)). They are enforced statically by CCS and guide lowering without exposing raw pointer arithmetic in Clef source or portable MLIR.

## Overview

Clef has **no user-denotable raw pointer type and no `Ptr.*` pointer-arithmetic module**. Pointers exist strictly below the portable MLIR witness boundary inside target backends ([Backend Lowering Architecture](backend-lowering-architecture.md)). Instead, access discipline is carried as a compile-time coeffect on sanctioned memory abstractions:

- **Views and strings**: `ReadOnlyView<'T>` and `string` carry `ReadOnly` access; `View<'T>` and mutable `array<'T>` carry `ReadWrite` access.
- **Arena and collection sentinels**: The floor sentinel slot of `List`, `Map`, and `Set` arenas resides `ReadOnly` (`VC-RO`; see [List Operations](list-operations-representation.md), [Map Representation](map-representation.md), [Set Representation](set-representation.md)).
- **Device and MMIO grants**: Hardware registers declared under `DeviceRegister` / `DeviceGrant` and bound via opaque `Mmio.bind8/16/32` handles carry explicit `ReadOnly`, `WriteOnly`, or `ReadWrite` permissions verified against both the hardware descriptor and workload grant ([Platform Predicates §4](platform-predicates.md#4-device-access-consumer)).
- **FFI shared buffers**: Zero-copy crossings enforce `ReadOnly` vs `ReadWrite` exclusivity across `ReadOnlyBufferDescriptor`, `WritableBufferDescriptor`, and `BorrowedResultViewDescriptor` ([FFI Boundary §5.6](ffi-boundary.md#56-boundary-proof-obligations)).

Access kinds prevent:
- Writing to read-only storage (`Flash`, immutable strings, `ReadOnlyView<'T>`, arena floor sentinels, input registers).
- Reading from write-only storage (write-only hardware registers, write-only device buffers).
- Conflicting mutation across shared FFI or device-buffer intervals.

## Access Kind Values

| Kind | Read | Write | CMSIS Equivalent | Use Case |
|------|------|-------|------------------|----------|
| `ReadOnly` | Yes | No | `__I` | Input registers, `Flash`, immutable `string`, `ReadOnlyView<'T>`, arena floor sentinels |
| `WriteOnly` | No | Yes | `__O` | Output/set-reset registers, write-only device buffers |
| `ReadWrite` | Yes | Yes | `__IO` | Mutable `View<'T>`, `array<'T>`, `Sram`/`Stack`/`Arena` storage, bidirectional registers |

### ReadOnly

`ReadOnly` storage and handles permit load operations only. Any write or mutable projection targeting `ReadOnly` storage is rejected at compile time with `CCS8020`.

```fsharp
// Read-only view over immutable storage (e.g., Flash or static data)
let inspect (view: ReadOnlyView<int>) (i: int) : int =
    View.get view i              // OK: load permitted on ReadOnlyView

// Device input register bound from a ReadOnly grant
let sampleInput () =
    let idr = Mmio.bind32 "gpio" "idr"
    Mmio.read32 idr              // OK: register and grant permit read
    // Mmio.write32 idr 0        // ERROR CCS8020 / CCS8210: cannot write to ReadOnly register
```

**Lowering Guarantee**: No store operations are emitted against `ReadOnly` views, sentinels, or register grants.

### WriteOnly

`WriteOnly` handles permit store operations only. Any load targeting a `WriteOnly` register or buffer is rejected at compile time with `CCS8021`.

```fsharp
// Write-only set/reset register bound from a WriteOnly grant
let pulseOutput (mask: int) =
    let bsrr = Mmio.bind32 "gpio" "bsrr"
    Mmio.write32 bsrr mask       // OK: store permitted on WriteOnly register
    // Mmio.read32 bsrr          // ERROR CCS8021 / CCS8210: cannot read from WriteOnly register
```

**Lowering Guarantee**: No load operations are emitted against `WriteOnly` grants.

### ReadWrite

`ReadWrite` storage and handles permit both load and store operations.

```fsharp
let updateControl (mask: int) =
    let moder = Mmio.bind32 "gpio" "moder"
    let current = Mmio.read32 moder   // OK
    Mmio.write32 moder (current ||| mask) // OK
```

## Compile-Time Enforcement and Invariance

Access kinds are **invariant** in the dimensional type system ([NTU Dimensional Architecture §7.2](ntu-dimensional-architecture.md#72-dimensional-type-identity)). There is no implicit subtyping between access kinds.

Narrowing a less restrictive capability (`ReadWrite`) to a more restrictive capability (`ReadOnly`) requires an explicit graph operation (`View.asReadOnly`), while widening (`ReadOnly` → `ReadWrite`, `WriteOnly` → `ReadWrite`) or switching disjoint permissions (`ReadOnly` ↔ `WriteOnly`) is forbidden (`CCS8022`):

| From | To | Explicit Narrowing Allowed |
|------|----|----------------------------|
| `ReadWrite` | `ReadOnly` | Yes (`View.asReadOnly`, drops write capability) |
| `ReadWrite` | `WriteOnly` | Yes (at grant/descriptor projection, drops read capability) |
| `ReadOnly` | `ReadWrite` | No (`CCS8022`) |
| `WriteOnly` | `ReadWrite` | No (`CCS8022`) |
| `ReadOnly` | `WriteOnly` | No (`CCS8022`) |
| `WriteOnly` | `ReadOnly` | No (`CCS8022`) |

```fsharp
let summarize (buf: View<int>) =
    let ro : ReadOnlyView<int> = View.asReadOnly buf  // OK: explicit ReadWrite -> ReadOnly narrowing
    View.length ro
```

## Device Register Permissions

Hardware register access combines static `DeviceRegion`, `DeviceRegister`, `DeviceMapping`, and `DeviceGrant` declarations checked under [Platform Predicates §4](platform-predicates.md#4-device-access-consumer). A register's hardware `AccessKind` (`ReadOnly`, `WriteOnly`, or `ReadWrite`) and the workload's grant permission must both admit every `Mmio.read*` or `Mmio.write*` operation before lowering:

- A `ReadOnly` register (e.g., GPIO input data `IDR`) admits `Mmio.read*` only.
- A `WriteOnly` register (e.g., GPIO bit set/reset `BSRR`) admits `Mmio.write*` only.
- A `ReadWrite` register (e.g., GPIO mode/output `MODER`/`ODR`) admits reads and writes only to the extent permitted by the workload's `DeviceGrant`.

Raw numeric addresses and pointer casts are never used to construct register handles.

## Grammar

```fsgrammar
access-kind :=
    ReadOnly
    WriteOnly
    ReadWrite
```

## Diagnostics

| Code | Message |
|------|---------|
| CCS8020 | Cannot write to `ReadOnly` storage, view, sentinel, or register |
| CCS8021 | Cannot read from `WriteOnly` storage or register |
| CCS8022 | Access kind mismatch (widening or incompatible access capability) |
