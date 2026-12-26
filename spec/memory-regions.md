---
title: "Memory Regions"
weight: 460
category: Representation
status: normative
---

A memory region determines the placement, access properties and lifetime of storage.

## Overview

The implementation shall record a region coeffect on the [Program Hypergraph](program-hypergraph.md) for every allocated buffer, view and device grant. The region determines the following properties.

- Allocation strategy
- Access patterns (volatile, cached)
- Lifetime constraints
- Code generation decisions

**NOTE** [Built-in memory regions](/docs/design/types/bcl-to-ntu/#built-in-memory-regions) illustrates the effect of placement on memory operations.

## Region Types

The following memory regions are defined:

| Region | Use Case | Volatile | Cacheable |
|--------|----------|----------|-----------|
| `Stack` | Thread-local automatic storage | No | Yes |
| `Arena` | Bulk allocation with batch deallocation | No | Yes |
| `Peripheral` | Memory-mapped I/O | Yes | No |
| `Sram` | General-purpose RAM; static storage for mutable program-lifetime values | No | Yes |
| `Flash` | Read-only program memory; static storage for immutable program-lifetime values | No | Yes |

`Sram` and `Flash` provide the static storage of the [lifetime lattice](closure-representation.md). The implementation shall place a mutable program-lifetime value in `Sram` and an immutable program-lifetime value in `Flash`. A program-lifetime closure, list or record occupies static storage, including on a target without a heap. A fixed-address `Peripheral` register also has program lifetime.

On targets that implement the Freestanding Substrate profile, [Modular Blob Storage](modular-blob-storage.md) persists values across program runs. [Namespace Storage](namespace-storage.md) assigns names and retains history for those values. Sealed records occupy non-volatile storage and working sets occupy bounded RAM. The implementation shall commit the durability coeffect at target binding.

### Stack

Stack-allocated values have automatic lifetime bounded by their lexical scope. The following example assumes the array fits the target's stack budget.

```fsharp
let example () =
    // Fixed-size stack array; storage is allocated in the Stack region
    let buffer : array<int> = Array.zeroCreate 1024
    // Region-backed writable view into the stack buffer, valid until the function returns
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
| `allocFill` | `byref<Arena<'lifetime>> -> int -> 'T -> View<'T>` | Atomic bump allocation and initialization of every element to the validated `initVal` (admits non-`ZeroInhabited` types) |
| `allocInit` | `byref<Arena<'lifetime>> -> int -> (inline int -> 'T) -> View<'T>` | Atomic bump allocation + inlined element initializer (admits non-`ZeroInhabited` types) |
| `allocAligned` | `byref<Arena<'lifetime>> -> int -> int -> View<'T>` | Aligned bump allocation returning a `View<'T>` |
| `remaining` | `Arena<'lifetime> -> int` | Query remaining capacity |
| `reset` | `byref<Arena<'lifetime>> -> unit` | Reset position to the arena's floor (see Floor below) |

**NOTE** A target supporting a single-word SIMD splat can use it for `allocFill` when it reproduces every element's representation.

**Backing Alignment & Single-Slab SoA Fusion.** CCS settles `arena.backingAlign = max(naturalAlign, max_{alloc} align(alloc))` alongside `arena.floor` (`CLEF7026` if `Arena.fromArray` wraps an under-aligned external array). Consecutive same-arena allocations with identical pure capacity `cap` for a Tier-2 `StructOfArrays` record fuse into one capacity check and bump ($p_0 = \mathrm{alignUp}(\text{Position}, A_0)$, $p_{j+1} = \mathrm{alignUp}(p_j + \mathrm{cap} \cdot \mathrm{stride}(T_j), A_{j+1})$, $p_{\text{next}} = \mathrm{alignUp}(p_K, A_{\text{struct}})$), preserving `arena.floor <= Position <= p_0`, per-column alignment, trailing false-sharing padding, and automatic pairwise `View.disjoint` discharge.

Allocation can be explicit through `Arena.fromArray` and `Arena.alloc &arena`. While an arena created by `Arena.fromArray mem`, or any view allocated from it, remains live, a program shall not read, write, or form another view of `mem` through another name. For inferred allocation, the implementation selects storage according to the [lifetime constraints](#lifetime-constraints) and [escape analysis](special-attributes-and-types.md#inline-functions-and-escape-analysis).

**Properties**:
- No individual deallocation
- O(1) bump allocation
- Allocation addresses follow `Position`, alignment and element stride. Locality depends on the [cache hierarchy conditions](native-type-universe.md#appendix-b-cache-and-memory-hierarchy).
- Lifetime bounded by the admitted backing region and allocation/use obligations
- An arena that supplies writable views shall have writable backing storage. The implementation may use the stack, writable static storage such as `Sram`, or a heap where the target provides one. Read-only `Flash` shall not back a writable allocation.

Each allocation shall advance `Position` by the aligned size. The implementation shall establish that `Position` never exceeds `Capacity` and preserve both properties through emission under [Conformance](conformance.md).

**Floor.** An arena that hosts nodes of a collection type ([List Operations §5.2](list-operations-representation.md), [Map Representation §2.2](map-representation.md), [Set Representation §2.2](set-representation.md)) shall reserve offset 0 for the sentinel. On creation the arena copies the program-lifetime sentinel image. Each image is all-zero, including the `Empty` tag, height, links and payload slots. The arena's **floor** is the size of the largest sentinel slot among the node types it hosts, or zero if it hosts none.

`Position` shall start at the floor. `Arena.alloc` shall not return an index below the floor. `Arena.reset` shall restore `Position` to the floor and invalidate the views and passing references to the reclaimed allocations. These layout properties establish the collection store lower bound for `VC-RO`.

### Peripheral

Peripheral regions represent memory-mapped I/O with volatile semantics, bound exclusively through declared `DeviceRegion` / `DeviceGrant` contracts and opaque `Mmio` handles ([Platform Predicates §4](platform-predicates.md#4-device-access-consumer)):

```fsharp
let gpioModer = Mmio.bind32 "gpio" "moder"
let current = Mmio.read32 gpioModer
Mmio.write32 gpioModer (current ||| 1)
```

The `mutable volatile` modifier specifies volatile field access. Wire and register images use `struct(layout = Explicit)` with `with offset(n)` for explicit placement ([Type Definitions, Field Modifiers](type-definitions.md#field-modifiers)). The attributes `[<VolatileField>]`, `[<StructLayout(...)>]` and `[<FieldOffset(...)>]` are unavailable. The implementation shall enforce the field alignment restrictions on passing references, atomic operations and volatile access (`CLEF7044`). A layout declaration does not authorize a hardware access. A program shall use `Mmio` handles for that access.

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
let lookupTable : array<int> = [ 0; 1; 4; 9; 16; 25 ]  // Program-lifetime immutable -> Flash (ReadOnly)
```

**Properties**:
- Read-only access enforced (`CLEF4029` on any write)
- Link-time placement in `.rodata` / `Flash`
- Cacheable

## Region and Access Coeffects

Storage regions and [access kinds](access-kinds.md) are tracked as compile-time coeffects on the Program Hypergraph — ordinary interior bindings (`int`, `array<'T>`, `string`) require no pointer wrappers, while binding/forwarding a narrower permission uses an explicit conversion node and external hardware/FFI boundaries use declared `Mmio` / BAREWire contracts:

| Construct | Region Coeffect | Access Coeffect (`permitted`) |
|-----------|-----------------|-------------------------------|
| `Mmio.bind*` handle | `Peripheral` | Register & grant `AccessKind` (`ReadOnly` / `WriteOnly` / `ReadWrite`) |
| Immutable program-lifetime value / table / `string` | `Flash` | `ReadOnly` (`01`, propagated transitively through projections) |
| Stack-allocated value or array, or `View<'T>` over that storage | `Stack` | `ReadWrite` (`11`; explicit conversion to `ReadOnly` at binding/forwarding) |
| Arena-allocated `View<'T>` | `Arena` | `ReadWrite` (`11`; floor sentinel slot is `ReadOnly`) |
| Mutable program-lifetime state | `Sram` | `ReadWrite` (`11`) |

## Compile-Time Enforcement

The implementation shall diagnose a view or storage handle that escapes the lifetime of its backing region, a write to a `ReadOnly` region or view (`CLEF4029`), or a cross-space transfer without an explicit copy or admitted boundary contract. These violations are compile-time errors.

## Code Generation Effects

| Region | Generated Code |
|--------|---------------|
| `Stack` | `memref.alloca` in current frame |
| `Arena` | Bump-allocated `memref.subview` from arena buffer |
| `Peripheral` | Typed volatile `Mmio` ops lowered at target serialization |
| `Sram` | Mutable `memref.global` / standard memory access |
| `Flash` | Immutable `memref.global constant` / read-only access |

## Lifetime Constraints

The implementation shall infer the required lifetime of each value by [escape analysis](closure-representation.md#33-escape-analysis) under the four-point lifetime lattice and record that coeffect on the Program Hypergraph. It shall select storage that provides the required lifetime on the [selected target](#target-reachability). If the target supplies no such storage, the implementation shall issue a compile-time diagnostic. The preservation and introduction obligations of [Conformance §6](conformance.md) apply to the classification.

A non-escaping buffer is eligible for stack placement only if its statically bounded extent fits the target's stack budget. The implementation can infer a scoped arena for allocations with a common lifetime. A target without a heap shall reject heap placement at compile time.

On a hosted native target, the implementation shall reclaim a uniquely owned dynamic allocation (`pi = 1`) exactly once, on exit from the final owner's scope after all active views and passing references have ended. A transfer of ownership shall transfer the reclamation obligation to the receiving owner. The former owner shall not reclaim the transferred allocation.

**NOTE** [Escape classification and placement](/docs/internals/verification/memory-coeffect-algebra/#escape-classification) illustrates the lifetime of a region-backed slice and the effect of returning its owner.

A region shall outlive every value placed in it. Each use of a value shall fall within the extent of its backing region. The implementation shall discharge these lifetime orderings as proof obligations on the [Program Hypergraph §7.1](program-hypergraph.md#71-standard-coeffect-analyses).

A program shall not return a `byref<'T>`, `inref<'T>` or `outref<'T>` unless every return path derives the reference solely from input `byref`, `inref` or view storage that outlives the call. A reference to a local variable or temporary fails this condition (`CLEF7003`).

For a returned `byref<'T>` or `inref<'T>`, the implementation shall infer the lifetime as the intersection of the extents of all input parameters that can contribute to the result. Clef has no source lifetime annotations. The implementation shall preserve [access permissions](access-kinds.md#access-and-passing-types) without widening them (`CLEF4029`, `CLEF4031`). The same lifetime and access restrictions apply to `View.itemRef`.

**EXAMPLE**

```clef
let choose (a: byref<int>) (b: byref<int>) c : byref<int> =
    if c then a else b
```

The reference returned by `choose` is usable only while both contributing inputs remain live. In `let bad () : byref<int> = let mutable n = 0 in &n` the local storage expires on return (`CLEF7003`). In `let badCapture () = let mutable n = 0 in let r = &n in fun () -> r` the closure captures a passing reference (`CLEF7003`). For a record `Pair` with mutable field `First`, `let badWrite (p: inref<Pair>) : byref<int> = &p.First` attempts a writable reference through read-only storage (`CLEF4029`).

**NOTE** During live replacement, active and candidate versions can coexist. Layout and capacity evidence for the candidate alone does not establish that every permitted use of retired storage has ended ([*Decidable by Construction*](https://arxiv.org/abs/2603.25414), §§3.1 and 4.4).

## Target Reachability

The region types of this chapter name storage a target provides, and the platform descriptor lists the regions each target has ([Platform Bindings](platform-bindings.md)). A construct whose region the selected target does not provide SHALL be diagnosed at compile time when compiled for that target; reachability is carried as a lattice-family coeffect alongside escape classification ([Grade Discipline §4.1](grade-discipline.md)).

On the JSIR pathway, no region of this chapter exists: the host garbage collector owns placement, every lifetime class of the [lifetime lattice](closure-representation.md) has a home, and `Arena`, `Mmio`, and every region-typed storage construct SHALL be diagnosed as unavailable for the target (the CLEF7020 pattern of [Platform Bindings](platform-bindings.md)). The lifetime lattice itself still classifies every value at design time on that pathway; only the storage classes of this chapter are absent.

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

The implementation shall establish proper nesting of region intervals and the validity of closure capture layouts. Placement shall preserve the lifetime ordering. A value escaping its frame shall not occupy transient stack or register storage of that frame. Each zero-copy subview shall remain within the bounds and lifetime of its backing region.
