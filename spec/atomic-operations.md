---
title: "Atomic Operations and Memory Ordering"
weight: 510
category: Semantics
status: normative
---

An atomic operation is a hardware-synchronized load, store, read-modify-write operation or memory fence supplied by the `Atomic` module.

## Concurrency interfaces

The following interfaces apply at each level of concurrency.

| Layer | Interface | Semantics | Ordering |
|-------|----------|-----------|----------|
| Application | Message passing | Actors, channels | Sequential consistency (implicit) |
| Library | Synchronization primitives | `Atomic` module | Explicit ordering |
| Runtime | Target primitives | Portable atomic encoding | Ordering preserved on each target |

## Memory Ordering Levels

The memory ordering of an atomic operation determines its visibility and the permitted reordering of other memory operations.

### Relaxed (Monotonic)

A `Relaxed` operation shall be atomic. It imposes no ordering constraint on other memory operations.

```fsharp
// Each access is atomic. The pair is not a single read-modify-write operation.
let counter = Atomic.Relaxed.load &cell
Atomic.Relaxed.store &cell (counter + 1)
```

### Acquire

An `Acquire` load or read-modify-write operation shall prevent subsequent memory operations from being reordered before it.

```fsharp
// Load the flag published by a release operation.
let value = Atomic.Acquire.load &cell
```

### Release

A `Release` store or read-modify-write operation shall prevent earlier memory operations from being reordered after it.

```fsharp
// Publish the flag after the preceding writes.
Atomic.Release.store &cell value
```

### Acquire-Release

An `AcquireRelease` read-modify-write operation shall provide both acquire and release ordering.

```fsharp
// Both acquire and release semantics
let old = Atomic.AcquireRelease.exchange &cell newValue
```

### Sequential Consistency

The implementation shall establish a single total order across all `SeqCst` operations.

```fsharp
// The load and the store are separate operations in the total order.
let value = Atomic.SeqCst.load &cell
Atomic.SeqCst.store &cell newValue
```

## The Atomic Module

The implementation shall supply the following operations. It shall reject an operation unavailable under the selected ordering.

| Ordering | Operations |
|----------|------------|
| `SeqCst`, `Relaxed` | `load`, `store`, `exchange`, `compareExchange`, `fetchAdd`, `fetchSub`, `fetchAnd`, `fetchOr`, `fetchXor` |
| `Acquire` | `load`, `compareExchange` |
| `Release` | `store`, `compareExchange` |
| `AcquireRelease` | `exchange`, `compareExchange`, `fetchAdd`, `fetchSub`, `fetchAnd`, `fetchOr`, `fetchXor` |

For `SeqCst`, `Acquire` and `Relaxed`, the implementation shall accept either `inref<'T>` (`ReadOnly`) or `byref<'T>` (`ReadWrite`) for `load`. The signature blocks below show the `byref` form. The other form for each of these orderings is `val load<'T> : cell:inref<'T> -> 'T`. Loading through an `inref` preserves its read-only access kind.

A program shall not perform an atomic store or read-modify-write operation without a `byref<'T>` with `ReadWrite` access (`CLEF4029`). The [access and passing rules](access-kinds.md#access-and-passing-types) apply to all cell arguments. An existing reference of the required passing type can be passed directly.

For an integer cell with settled hardware atomic carrier width `w`, `fetchAdd` and `fetchSub` shall atomically return the prior value and store the sum or difference, respectively, with two's-complement wrap-around modulo `2^w`. This is an exception to the [ordinary integer overflow rule](width-inference.md#71-encoding-intermediate-capacity-and-modular-arithmetic). It applies to the atomic update only.

A `compareExchange` that does not store the desired value shall be an atomic load of the cell and not a read-modify-write operation. Under `Release`, this load shall have the ordering `Relaxed`. Under `AcquireRelease`, it shall have the ordering `Acquire`. Under `SeqCst`, `Acquire` and `Relaxed`, it shall have the selected ordering.

**EXAMPLE 1**

```clef
let readSeq (seqCell: inref<int>) =
    Atomic.Acquire.load seqCell

let bump (counter: byref<int>) =
    Atomic.Relaxed.fetchAdd counter 1
```

**EXAMPLE 2**

- With `seqCell : inref<int>`, `Atomic.Release.store seqCell 1` is rejected (`CLEF4029`).
- With all bits of `seqWord` set, `Atomic.Relaxed.fetchAdd &seqWord 1` returns the prior value and stores zero.
- With `credits = 0`, `Atomic.SeqCst.fetchSub &credits 1` returns zero and stores the bit pattern for `2^w - 1` (`-1` in signed two's complement).
- `Atomic.AcquireRelease.compareExchange &cell 0 1` returns `(oldValue, swapped)`. The cell is set to `1` if the prior value was `0`.
- `Atomic.Acquire.store &cell 1` and `Atomic.Release.load &cell` are unavailable for the selected orderings.

**NOTE** A telemetry counter advanced by `fetchAdd` cycles through its representable values. The range of the stored counter is independent of the total number of updates.

### Atomic.SeqCst (Default)

A program should select `Atomic.SeqCst` as its default ordering.
The [atomic operation grammar](#grammar) requires an explicit ordering.

```fsharp
module Atomic.SeqCst =
    /// Atomically load a value
    val load<'T> : cell:byref<'T> -> 'T

    /// Atomically store a value
    val store<'T> : cell:byref<'T> -> value:'T -> unit

    /// Atomically exchange values, return old value
    val exchange<'T> : cell:byref<'T> -> value:'T -> 'T

    /// Compare and swap, return the prior value and a success flag
    val compareExchange<'T> :
        cell:byref<'T> -> expected:'T -> desired:'T -> ('T * bool)

    /// Atomically add, return old value
    val fetchAdd<'T> : cell:byref<'T> -> value:'T -> 'T

    /// Atomically subtract, return old value
    val fetchSub<'T> : cell:byref<'T> -> value:'T -> 'T

    /// Atomically AND, return old value
    val fetchAnd<'T> : cell:byref<'T> -> value:'T -> 'T

    /// Atomically OR, return old value
    val fetchOr<'T> : cell:byref<'T> -> value:'T -> 'T

    /// Atomically XOR, return old value
    val fetchXor<'T> : cell:byref<'T> -> value:'T -> 'T
```

### Atomic.Relaxed

The relaxed operations have the same signatures as their sequentially consistent counterparts.

```fsharp
module Atomic.Relaxed =
    val load<'T> : cell:byref<'T> -> 'T
    val store<'T> : cell:byref<'T> -> value:'T -> unit
    val exchange<'T> : cell:byref<'T> -> value:'T -> 'T
    val compareExchange<'T> :
        cell:byref<'T> -> expected:'T -> desired:'T -> ('T * bool)
    val fetchAdd<'T> : cell:byref<'T> -> value:'T -> 'T
    val fetchSub<'T> : cell:byref<'T> -> value:'T -> 'T
    val fetchAnd<'T> : cell:byref<'T> -> value:'T -> 'T
    val fetchOr<'T> : cell:byref<'T> -> value:'T -> 'T
    val fetchXor<'T> : cell:byref<'T> -> value:'T -> 'T
```

### Atomic.Acquire / Atomic.Release

The following signatures apply to acquire, release and combined acquire-release ordering.

```fsharp
module Atomic.Acquire =
    val load<'T> : cell:byref<'T> -> 'T
    val compareExchange<'T> :
        cell:byref<'T> -> expected:'T -> desired:'T -> ('T * bool)

module Atomic.Release =
    val store<'T> : cell:byref<'T> -> value:'T -> unit
    val compareExchange<'T> :
        cell:byref<'T> -> expected:'T -> desired:'T -> ('T * bool)

module Atomic.AcquireRelease =
    val exchange<'T> : cell:byref<'T> -> value:'T -> 'T
    val compareExchange<'T> :
        cell:byref<'T> -> expected:'T -> desired:'T -> ('T * bool)
    val fetchAdd<'T> : cell:byref<'T> -> value:'T -> 'T
    val fetchSub<'T> : cell:byref<'T> -> value:'T -> 'T
    val fetchAnd<'T> : cell:byref<'T> -> value:'T -> 'T
    val fetchOr<'T> : cell:byref<'T> -> value:'T -> 'T
    val fetchXor<'T> : cell:byref<'T> -> value:'T -> 'T
```

## Memory Fences

The implementation shall supply the following explicit fences.

```fsharp
module Atomic =
    /// Acquire fence - prevent reordering of subsequent reads
    val fenceAcquire : unit -> unit

    /// Release fence - prevent reordering of prior writes
    val fenceRelease : unit -> unit

    /// Full fence - sequential consistency barrier
    val fenceSeqCst : unit -> unit
```

An *acquire operation* is an atomic load or read-modify-write with the ordering `Acquire`, `AcquireRelease` or `SeqCst`. A *release operation* is an atomic store or read-modify-write with the ordering `Release`, `AcquireRelease` or `SeqCst`. The *chain* of an atomic write consists of its value and of the values that read-modify-write operations write after it, each reading the value before it, without a gap.

The implementation shall preserve the following relations on every target.

1. A release operation synchronizes with an acquire operation that reads a value of its chain.
2. A `fenceRelease` stands for a release: if an atomic write comes after it on its execution stream, it synchronizes with an acquire operation that reads a value of the chain of that write.
3. A `fenceAcquire` stands for an acquire: if an atomic load or read-modify-write before it on its execution stream reads a value of the chain of a release operation, or of a write after a `fenceRelease`, then that release operation or that `fenceRelease` synchronizes with it.
4. A `fenceSeqCst` is also a `fenceRelease` and a `fenceAcquire`.

If A synchronizes with B, then A and everything before it on its execution stream happen before B and everything after it on its stream. The order is transitive. A load never reads a value older, in the order of the writes to its cell, than one that was written, or read, by an access that happens before it. A store is later than every value of its cell that was written, or read, by an access that happens before it.

All `SeqCst` operations and all `fenceSeqCst` have one total order. If one `fenceSeqCst` comes before another in it, then an atomic load after the second reads, for each cell, the value that an atomic access before the first wrote or read, or a later one; and an atomic store or read-modify-write after the second, to such a cell, writes a later one. The same holds with a `SeqCst` access in place of a fence together with the access next to it. "Before" and "after" mean the execution stream of the fence. The total order agrees with the order of each execution stream.

## Hardware Mapping

### x86-64

**EXAMPLE** Instruction mappings for x86-64 total store order (TSO) include the following.

| Clef | x86-64 |
|-----------|--------|
| Relaxed load | `mov` |
| Relaxed store | `mov` |
| Acquire load | `mov` (implicit acquire) |
| Release store | `mov` (implicit release) |
| SeqCst load | `mov` + implicit fence |
| SeqCst store | `xchg` or `mov` + `mfence` |
| compareExchange | `lock cmpxchg` |
| fetchAdd | `lock xadd` |

### ARM64

**EXAMPLE** The following ARM64 instruction mappings depend on the available instruction set.

| Clef | ARM64 |
|-----------|-------|
| Relaxed load | `ldr` |
| Relaxed store | `str` |
| Acquire load | `ldar` |
| Release store | `stlr` |
| SeqCst load | `ldar` |
| SeqCst store | `stlr` |
| compareExchange | `ldaxr`/`stlxr` loop |
| fetchAdd | `ldaddal` when the target supports this instruction |

## Type Constraints

A program shall not apply an atomic operation to a cell whose settled representation or alignment the selected compilation target does not support for that hardware atomic operation (`CLEF7001`). The implementation shall check both properties at compile time. For explicitly placed fields, the [alignment requirements for field access](type-definitions.md#field-modifiers) also apply (`CLEF7044`).

**EXAMPLE**

```fsharp
// Valid atomic types (platform-dependent)
// x86-64: 1, 2, 4, 8 byte aligned types
// ARM64: 1, 2, 4, 8 byte aligned types

// Valid
Atomic.SeqCst.load<int> &cell   // Carrier supported and aligned on the selected target

// Invalid (too large for hardware atomic)
Atomic.SeqCst.load<LargeStruct> &largeStruct  // CLEF7001 on this target
```

## Lock-Free Pattern Examples

### Spinlock

```fsharp
type Spinlock = { mutable locked: int }

let acquire (lock: byref<Spinlock>) =
    while Atomic.AcquireRelease.compareExchange &lock.locked 0 1
          |> snd |> not do
        // Spin
        ()

let release (lock: byref<Spinlock>) =
    Atomic.Release.store &lock.locked 0
```

### Reference Counting

```fsharp
type RefCounted<'T> = {
    mutable refCount: int
    value: 'T
}

let retain (entry: byref<RefCounted<'T>>) =
    Atomic.Relaxed.fetchAdd &entry.refCount 1 |> ignore

let release (entry: byref<RefCounted<'T>>) =
    let oldCount = Atomic.AcquireRelease.fetchSub &entry.refCount 1
    if oldCount = 1 then
        Atomic.fenceAcquire ()
        // Reclaim storage
```

### Single-Producer Single-Consumer Queue

```fsharp
// The buffer is a bounded array whose storage lives in its settled region
// (Stack for a scope-bounded queue, Sram for a program-lifetime one).
// No raw element pointer is exposed.
type SPSCQueue<'T> = {
    buffer: array<'T>
    mutable head: int  // Written by consumer, read by producer
    mutable tail: int  // Written by producer, read by consumer
}

let enqueue (q: byref<SPSCQueue<'T>>) (item: 'T) =
    let capacity = q.buffer.Length
    let tail = Atomic.Relaxed.load &q.tail
    let head = Atomic.Acquire.load &q.head
    if tail - head < capacity then
        q.buffer.[tail % capacity] <- item
        Atomic.Release.store &q.tail (tail + 1)
        true
    else
        false
```

## Relationship to Actor Model

The actor model provides sequentially consistent message passing without shared mutable actor state. The runtime and channel implementations use the `Atomic` module for synchronization, including lock-free channel operations where supported.

**`Split32Seqlock` telemetry carrier.** On a 32-bit target, the per-carrier SPSC telemetry rings of [Scheduler Contract §9](scheduler-contract.md) shall use `Split32Seqlock` for entries and sequence numbers exceeding one atomic word. The single writer shall store an odd sequence with `Release`, then store each payload word atomically with `Release`, then store the next even sequence with `Release`. The writer shall not wait, including in Handler mode. The reader shall load the sequence with `Acquire`, then load each payload word atomically with `Acquire`, then load the sequence again with `Acquire`, and discard the slot if either sequence is odd or the two differ. The payload words may instead be stored and loaded with `Relaxed` if the writer calls `Atomic.fenceRelease ()` between the store of the odd sequence and the first payload store, and the reader calls `Atomic.fenceAcquire ()` between the last payload load and the second load of the sequence. In both forms the protocol presumes that the reader's two loads of the sequence take their values from stores of one commit, or of two commits of which the later is fewer than $2^{31}$ commits after the earlier. The initial contents of the slot count as commit zero.

The first-claim words of [Prospero Supervision §2](prospero-supervision.md) (`IncarnationFate`) and [DCont Representation §6](dcont-representation.md) (`cutClaim`) shall use single-word `SeqCst` compare-and-swap.

**NOTE** [Scheduler telemetry](/docs/design/concurrency/ariel-under-prospero/#accountability-replaces-meta-supervision)
describes the role of the per-carrier rings.

## Compiler Intrinsics

The Clef Compiler Service (CCS) shall recognize the operations of the `Atomic` module as intrinsics with the reference parameters and result types specified in [The Atomic Module](#the-atomic-module).

The implementation shall preserve atomicity and the selected memory ordering throughout lowering on every target. It shall not weaken that ordering or substitute a non-atomic access. Alex emits a portable atomic encoding carrying the ordering. The LLVM pathway uses LLVM atomic instructions with the corresponding ordering. The thumbv8m pathway uses `ldar`, `stlr` and an exclusive-monitor loop. Other pathways use the corresponding target atomic primitives.

## Grammar

```fsgrammar
atomic-ordering :=
    Relaxed
    Acquire
    Release
    AcquireRelease
    SeqCst

atomic-operation :=
    Atomic . atomic-ordering . operation-name

operation-name :=
    load
    store
    exchange
    compareExchange
    fetchAdd
    fetchSub
    fetchAnd
    fetchOr
    fetchXor
```
