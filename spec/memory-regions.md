---
title: "Memory Regions"
weight: 460
category: Representation
status: normative
---

Memory region types define where memory lives and how it behaves. They are intrinsic to Clef and guide code generation throughout the compilation pipeline.

## Overview

Clef extends the type system and Program Hypergraph with memory region coeffects. Every allocated buffer, view, and device grant carries region semantics that determine:

- Allocation strategy
- Access patterns (volatile, cached)
- Lifetime constraints
- Code generation decisions

## Region Types

The following memory regions are defined:

| Region | Use Case | Volatile | Cacheable |
|--------|----------|----------|-----------|
| `Stack` | Thread-local automatic storage | No | Yes |
| `Arena` | Bulk allocation with batch deallocation | No | Yes |
| `Peripheral` | Memory-mapped I/O | Yes | No |
| `Sram` | General-purpose RAM; static storage for mutable program-lifetime values | No | Yes |
| `Flash` | Read-only program memory; static storage for immutable program-lifetime values | No | Yes |

`Sram` and `Flash` are also the *static storage* of the [lifetime lattice](closure-representation.md): a value whose lifetime is the whole program (constructed once, held to program end, never freed) is placed in `Sram` when mutable or `Flash` when immutable, as a program-lifetime global rather than a heap allocation. A fixed-address `Peripheral` register is already a program-lifetime global of this kind; a program-lifetime closure, list, or record is the same, and lives in the same static storage. This is what lets a target without a heap still hold a value that outlives its constructing scope.

The lattice extends one rung past the process on targets that claim the Freestanding Substrate profile: [Modular Blob Storage](modular-blob-storage.md) persists values that outlive a program run, and [Namespace Storage](namespace-storage.md) layers names and history above it. Both are placed through the regions of this chapter — sealed records in non-volatile storage, working sets in bounded RAM — and both carry their durability as a coeffect committed at target binding.

### Stack

Stack-allocated values have automatic lifetime bounded by their lexical scope.

```fsharp
let example () =
    // Fixed-size stack array; storage is allocated in the Stack region
    let buffer : array<int> = Array.zeroCreate 1024
    // Borrowed writable view into the stack buffer, valid until the function returns
    let view : View<int> = View.ofArray buffer
    View.length view
```

**Properties**:
- Thread-local storage
- Automatic cleanup at scope exit
- Size limits enforced by platform

### Arena

Arena-allocated values are bulk-allocated and freed together.

Arena is a CCS (Clef Compiler Service) intrinsic type with compiler-provided operations.

**Schematic Type and Layout**:
```text
// Arena<'lifetime> - CCS intrinsic with an inferred lifetime identity
// Layout: NTUCompound(3) = { Base: index, Capacity: index, Position: index }
//   Base and Capacity are the arena's buffer as a memref<?xi8> view (base index into the declared
//   space, extent); Position is the bump cursor. No field is an address.
 
```

In this section, `'lifetime` denotes the arena's inferred lifetime identity in
the [coeffect domain](ntu-dimensional-architecture.md#25-temporallifetime-dimension).
The operation signatures use this schematic notation without declaring source
lifetime-parameter syntax. Lifetime orderings SHALL be established by the
[lifetime constraints](#lifetime-constraints), independently of physical units
of measure. Every allocation and use SHALL retain its relationship to the
actual backing region and its admitted lifetime.

**Explicit Allocation**:
```fsharp
// Create arena from a bounded stack array as backing memory
let arenaMem : array<int> = Array.zeroCreate 4096
let mutable arena = Arena.fromArray arenaMem  // capacity taken from the array bound

// Allocate a bounded writable view from the arena (byref parameter updates position in place)
let buffer : View<int> = Arena.alloc &arena 256
let aligned : View<int> = Arena.allocAligned &arena 64 16  // 64 elements, 16-byte aligned

// Query and reset
let remaining = Arena.remaining arena
Arena.reset &arena  // Position back to the arena's floor (0, or the sentinel slot; see Floor below)
```

**Arena Operations** (CCS Intrinsics):

| Operation | Type | Description |
|-----------|------|-------------|
| `fromArray` | `array<'T> -> Arena<'lifetime>` | Create arena from a bounded backing array |
| `alloc` | `byref<Arena<'lifetime>> -> int -> View<'T>` | Bump allocate a bounded writable view in the `Arena` region (requires `ZeroInhabited('T)`, else `CCS8530`) |
| `allocFill` | `byref<Arena<'lifetime>> -> int -> 'T -> View<'T>` | Atomic bump allocation + single-word SIMD splat of validated `initVal` (admits non-`ZeroInhabited` types) |
| `allocInit` | `byref<Arena<'lifetime>> -> int -> (inline int -> 'T) -> View<'T>` | Atomic bump allocation + inlined element initializer (admits non-`ZeroInhabited` types) |
| `allocAligned` | `byref<Arena<'lifetime>> -> int -> int -> View<'T>` | Aligned bump allocation returning a `View<'T>` |
| `remaining` | `Arena<'lifetime> -> int` | Query remaining capacity |
| `reset` | `byref<Arena<'lifetime>> -> unit` | Reset position to the arena's floor (see Floor below) |

**Backing Alignment & Single-Slab SoA Fusion.** CCS settles `arena.backingAlign = max(naturalAlign, max_{alloc} align(alloc))` alongside `arena.floor` via single-pass bitwise OR over aligned allocations (`CCS8534` if `Arena.fromArray` wraps an under-aligned external array). Consecutive same-arena allocations with identical pure capacity `cap` for a Tier-2 `StructOfArrays` record fuse into one capacity check and bump ($p_0 = \mathrm{alignUp}(\text{Position}, A_0)$, $p_{j+1} = \mathrm{alignUp}(p_j + \mathrm{cap} \cdot \mathrm{stride}(T_j), A_{j+1})$, $p_{\text{next}} = \mathrm{alignUp}(p_K, A_{\text{struct}})$), preserving `arena.floor <= Position <= p_0`, per-column alignment, trailing false-sharing padding, and automatic pairwise `View.disjoint` discharge.

Allocation can be explicit through `Arena.fromArray` and `Arena.alloc &arena`, or inferred through escape analysis; see [Inline Functions and Escape Analysis](special-attributes-and-types.md#inline-functions-and-escape-analysis).

**Properties**:
- No individual deallocation
- O(1) bump allocation
- Cache-friendly locality
- Lifetime bounded by the admitted backing region and allocation/use obligations
- Backing memory comes from the stack, from static storage (`Sram`/`Flash`), or, where the target has one, from the heap. A target without a heap backs arenas with stack or static storage only.

The `{ Base, Capacity, Position }` layout states the allocation discipline as checkable facts: every allocation advances `Position` by the requested (aligned) size, and `Position` never exceeds `Capacity`. An implementation's allocation emission is subject to the [preservation and diagnostic obligations](conformance.md) over exactly these facts.

**Floor.** An arena that hosts nodes of a collection type ([List Operations §5.2](list-operations-representation.md), [Map Representation §2.2](map-representation.md), [Set Representation §2.2](set-representation.md)) carries the sentinel of that type at offset 0, copied from the type's program-lifetime sentinel image when the arena is created. The arena's **floor** is the size of that slot, taken as the largest sentinel slot among the node types the arena hosts; every sentinel image is all-zero (tag `Empty` is case 0, `height` is 0, links are 0, payload slots are zero), so one slot at offset 0 serves every hosted type. `Position` begins at the floor, `alloc` never returns an index below it, and `reset` returns `Position` to the floor, never to 0. These are literal facts of the arena's saturated layout, and they are what the collection chapters' VC-RO obligations rest on: every store into a node lies at or above the floor by construction, and no runtime index value need be reasoned about. An arena that hosts no such type has floor 0.

### Peripheral

Peripheral regions represent memory-mapped I/O with volatile semantics, bound exclusively through declared `DeviceRegion` / `DeviceGrant` contracts and opaque `Mmio` handles ([Platform Predicates §4](platform-predicates.md#4-device-access-consumer)):

```fsharp
let gpioModer = Mmio.bind32 "gpio" "moder"
let current = Mmio.read32 gpioModer
Mmio.write32 gpioModer (current ||| 1)
```

Wire- or register-image structs whose fields must use volatile access declare them with the `mutable volatile` field modifier and explicit placement via `struct(layout = Explicit)` plus `with offset(n)` ([Type Definitions, Field Modifiers](type-definitions.md#field-modifiers)); the former `[<VolatileField>]`, `[<StructLayout(...)>]`, and `[<FieldOffset(...)>]` attributes are removed. Such structs describe layout only; hardware access still goes through `Mmio` handles.

**Properties**:
- Volatile loads and stores
- No reordering by compiler or CPU
- Memory barriers as required
- Not cacheable

### Sram

General-purpose RAM with standard memory semantics.

**Properties**:
- Cacheable
- Standard load/store semantics

### Flash

Read-only program memory, typically for embedded systems and immutable program-lifetime constants (`ReadOnly` access coeffect):

```fsharp
let lookupTable : array<int> = [| 0; 1; 4; 9; 16; 25 |]  // Program-lifetime immutable -> Flash (ReadOnly)
```

**Properties**:
- Read-only access enforced (`CCS8020` on any write)
- Link-time placement in `.rodata` / `Flash`
- Cacheable

## Region and Access Coeffects

Storage regions and [access kinds](access-kinds.md) are tracked as compile-time coeffects on the Program Hypergraph — ordinary interior bindings (`int`, `array<'T>`, `string`) require no pointer wrappers, while binding/forwarding a narrower permission uses an explicit conversion node and external hardware/FFI boundaries use declared `Mmio` / BAREWire contracts:

| Construct | Region Coeffect | Access Coeffect (`permitted`) |
|-----------|-----------------|-------------------------------|
| `Mmio.bind*` handle | `Peripheral` | Register & grant `AccessKind` (`ReadOnly` / `WriteOnly` / `ReadWrite`) |
| Immutable program-lifetime value / table / `string` | `Flash` | `ReadOnly` (`01`, propagated transitively through projections) |
| Scope-bounded value / array / `View<'T>` | `Stack` | `ReadWrite` (`11`; explicit conversion to `ReadOnly` at binding/forwarding) |
| Arena-allocated `View<'T>` | `Arena` | `ReadWrite` (`11`; floor sentinel slot is `ReadOnly`) |
| Mutable program-lifetime state | `Sram` | `ReadWrite` (`11`) |

## Compile-Time Enforcement

Region and access mismatches are compile-time errors: a view or storage handle cannot escape its backing region's lifetime, a `ReadOnly` region or view rejects writes (`CCS8020`), and a cross-space transfer requires an explicit copy or admitted boundary contract.

## Code Generation Effects

| Region | Generated Code |
|--------|---------------|
| `Stack` | `memref.alloca` in current frame |
| `Arena` | Bump-allocated `memref.subview` from arena buffer |
| `Peripheral` | Typed volatile `Mmio` ops lowered at target serialization |
| `Sram` | Mutable `memref.global` / standard memory access |
| `Flash` | Immutable `memref.global constant` / read-only access |

## Lifetime Constraints

Lifetime verification in Clef is coeffect discipline carried on the Program Hypergraph, with no ownership or borrowing annotations in the source language. Every value is classified against the four-point lifetime lattice by escape analysis ([Closure Representation §3.3](closure-representation.md)), placement follows the classification, a classification with no home on the selected target is diagnosed at compile time, and the classification is subject to the preservation and introduction obligations of [Conformance §6](conformance.md).

A region SHALL outlive every value placed in it, and every use of a value SHALL fall within its region's extent. These **lifetime orderings** are discharged as proof obligations carried on the PHG with the escape coeffect ([Program Hypergraph §7.1](program-hypergraph.md)).

> **Research context (informative):** [*Decidable by Construction*](https://arxiv.org/abs/2603.25414), §§3.1 and 4.4, applies these lifetime obligations to retained captures and live replacement. Active and candidate versions can coexist; reclamation requires evidence that every permitted use of the retired storage has ended, in addition to establishing the candidate's layout and capacity.

## Target Reachability

The region types of this chapter name storage a target provides, and the platform descriptor lists the regions each target has ([Platform Bindings](platform-bindings.md)). A construct whose region the selected target does not provide SHALL be diagnosed at compile time when compiled for that target; reachability is carried as a lattice-family coeffect alongside escape classification ([Grade Discipline §4.1](grade-discipline.md)).

On the JSIR pathway, no region of this chapter exists: the host garbage collector owns placement, every lifetime class of the [lifetime lattice](closure-representation.md) has a home, and `Arena`, `Mmio`, and every region-typed storage construct SHALL be diagnosed as unavailable for the target (the CCS8030 pattern of [Platform Bindings](platform-bindings.md)). The lifetime lattice itself still classifies every value at design time on that pathway; only the storage classes of this chapter are absent.

**Actor arenas and supervision.** A Prospero restart resets the actor's `Arena` and its `DCont` frame ([Prospero Supervision §7](prospero-supervision.md)) after the `VC-ABORT-DROP` drop map has released every live standalone `pi = 1` region; foreign handles are finalized separately through the single-actor `TeardownLedger` (`CCS8371`), and the two sets are disjoint (`CCS8367`). Prospero's control plane is placed outside every actor arena, so an arena reset never touches supervision state. A reference that would survive its arena's reset is region escape, `CCS8102`.

## Grammar

```fsgrammar
region-type :=
    Stack
    Arena
    Peripheral
    Sram
    Flash
```

## Mechanized Verification

Region nesting, escape-to-placement monotonicity, and zero-copy view bounds safety are mechanized with zero axioms under `theories/` and verified via `./build.ps1 proofs verify`:

- [PhgInvariants.v](../theories/Phg/PhgInvariants.v) (`ClefSpec.Phg.PhgInvariants`): well-nested region intervals (`region_interval_well_nested`) and closure capture layout soundness (`closure_capture_layout_sound`).
- [SaturationInvariants.v](../theories/Phg/SaturationInvariants.v) (`ClefSpec.Phg.SaturationInvariants`): S5 escape-to-placement monotonicity guaranteeing frame-escaping values are never placed in ephemeral stack/register storage (`escape_placement_sound`).
- [BareWireCodec.v](../theories/Boundary/BareWireCodec.v) (`ClefSpec.Boundary.BareWireCodec`): zero-copy `MemView` sub-slice bounds preservation within its backing region (`view_subslice_bounds_and_perm_safe`).
