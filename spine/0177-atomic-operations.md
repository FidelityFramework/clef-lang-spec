---
key: spine-0177
title: Spine 177: atomic operations and memory ordering
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** `Atomic.*` element types are constrained solely by the compile-time target hardware-atomic representation capability check (`diag.atomic.unsupported-representation`), with no `'T : unmanaged` CLR constraint added to `gram.constraint`. The project owner's words: "1". The alternative considered was adding an explicit `'T : unmanaged` or `'T : atomic` static constraint to `gram.constraint` (set 27). The other calls in this set are proposals in their wording.

A follow-up to sets 27, 145, 167, and 168. While application concurrency in Clef uses isolated actors and message passing, library authors implementing lock-free channels, reference counts, and runtime primitives need hardware atomic operations with explicit memory ordering. `atomic-operations.md` supplies the `Atomic` module intrinsics across five memory orderings (`Relaxed`, `Acquire`, `Release`, `AcquireRelease`, and default `SeqCst`) plus explicit memory fences (`fenceAcquire`, `fenceRelease`, `fenceSeqCst`), operating on mutable storage cells passed via `byref<'T>` (`CCS8020` rejects `ReadOnly` storage) with `compareExchange` returning `struct ('T * bool)`, and gated purely by the target's hardware-atomic representation capability as a compile-time check (with no `'T : unmanaged` CLR constraint).

```
atomic operations & memory ordering (library-level concurrency primitives; byref<'T> with ReadWrite)
├─ five memory orderings
│  ├─ Relaxed          atomicity only (load, store, exchange, compareExchange, fetchAdd/Sub/And/Or/Xor)
│  ├─ Acquire          load / compareExchange (prevents later reads/writes reordering before)
│  ├─ Release          store / compareExchange (prevents earlier reads/writes reordering after)
│  ├─ AcquireRelease   read-modify-write (exchange, compareExchange, fetch*)
│  └─ SeqCst           total sequentially consistent order (default; full operation set)
├─ explicit fences     Atomic.fenceAcquire, Atomic.fenceRelease, Atomic.fenceSeqCst
├─ access discipline   operates on byref<'T> (ReadWrite); ReadOnly storage refused (CCS8020)
└─ element eligibility for Atomic.* (e.g. int fits 1/2/4/8 bytes; LargeStruct refused)
   ├─ compile-time target hardware-atomic capability check (no 'T : unmanaged constraint; pure coeffect)  (decided)
   └─ add an explicit static constraint ('T : unmanaged or 'T : atomic) to gram.constraint (set 27)       (not chosen)
```

Where each entry comes from: the decision; `atomic-operations.md` (all sections); sets 6, 27, 47, 145, 167, and 168.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What memory orderings does `Atomic` provide? | `Relaxed`, `Acquire`, `Release`, `AcquireRelease`, and `SeqCst` (plus explicit `fenceAcquire`, `fenceRelease`, `fenceSeqCst`) | `term.atomic-operation`, `term.memory-ordering` (and its five children), `rule.atomic.supplied` |
| Which operations are valid under `Acquire` and `Release`? | `Acquire` provides loads and RMW (`compareExchange`), never plain `store`; `Release` provides stores and RMW (`compareExchange`), never plain `load` | `rule.atomic.supplied` |
| What storage may an atomic operation target? | A `byref<'T>` (`ReadWrite`, explicit `&cell` per set 168); atomic writes or RMW on `ReadOnly` storage are refused (`CCS8020`) | `rule.atomic.requires-read-write` |
| How does Clef decide whether `'T` can be accessed atomically? | By checking that `'T`'s settled representation and alignment are supported as a hardware atomic on the compilation target (compile-time capability check; no `'T : unmanaged` CLR constraint) (decided) | `rule.atomic.target-hardware-supported` |
| Does an atomic operation commit to a specific target ISA at the middle end? | No: the implementation preserves the memory-ordering annotation in a portable encoding realized per target pathway | `rule.atomic.portable-ordering` |

**In a program.**

```clef
type Spinlock = { mutable Locked: int }

let acquire (lock: byref<Spinlock>) =
    while Atomic.AcquireRelease.compareExchange &lock.Locked 0 1 |> snd |> not do
        ()

let release (lock: byref<Spinlock>) =
    Atomic.Release.store &lock.Locked 0
```

| Written | Outcome |
|---|---|
| `Atomic.SeqCst.load &cell` (where `cell : int` settles to `i32`/`i64` on x86-64/ARM64) | accepted |
| `Atomic.AcquireRelease.compareExchange &cell 0 1` | returns `struct (oldValue, swapped)` |
| `Atomic.Relaxed.fetchAdd &counter 1` | atomically adds `1`, returns old value |
| `Atomic.Release.store &roCell 1` (where `roCell` is immutable / `ReadOnly`) | refused (`CCS8020`) |
| `Atomic.SeqCst.load &largeStruct` (where `LargeStruct` exceeds target hardware-atomic width) | refused (`diag.atomic.unsupported-representation`) |
| `Atomic.Acquire.store &cell 1` or `Atomic.Release.load &cell` | refused: invalid operation for that ordering module |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Clef needs no CLR `'T : unmanaged` constraint (keeping `gram.constraint` in set 27 free of .NET-specific terms) | `rule.atomic.target-hardware-supported` and set 27 |
| Using `Atomic.*` requires explicit `&cell` (set 168), matching `atomic-operations.md` lines 77–78 and 233–278 | set 168 (`rule.borrow.explicit-amp`) |
| `Atomic.*` operates on `byref<'T>`, never raw `nativeptr<'T>` (fixing the stale `TNativePtr` snippet in `atomic-operations.md` lines 326–336) | `rule.atomic.requires-read-write` and Invariant 8 |
| On targets without hardware atomics of a requested width (e.g. a small MCU lacking 64-bit atomics), compilation fails closed rather than silently emitting non-atomic load/store | `rule.atomic.target-hardware-supported` |

**Four calls I made.**

1. **Gate `Atomic.*` by the target's hardware-atomic representation capability as a compile-time check rather than adding `'T : unmanaged`.** This is the question of the set. In Clef, a value's physical bit width is a compile-time coeffect (not part of the static type), so whether `int` or a small struct fits a 1/2/4/8-byte aligned hardware atomic depends on its settled representation and target — something a CLR `'T : unmanaged` type constraint cannot even express accurately (e.g. `LargeStruct` is `unmanaged` in F#, yet still too large for hardware atomics!).
2. **Require `byref<'T>` (`ReadWrite`, `CCS8020`),** matching `atomic-operations.md` line 85 and cleaning up the stale `ptr` / `TNativePtr` mentions in lines 32 and 326.
3. **Enter one unnamed diagnostic (`diag.atomic.unsupported-representation`)** for types whose settled representation/alignment is not hardware-atomic on the selected target (`atomic-operations.md` line 221 says "Compile error" without assigning a `CCS` code).
4. **Restrict `fetchAdd`/`fetchSub`/`fetchAnd`/`fetchOr`/`fetchXor` to numeric/integer representations as appropriate,** leaving floating-point atomic RMW (if any) to a follow-up set.

**The alternative.** Add an explicit static constraint (`'T : unmanaged` or `'T : atomic`) to `gram.constraint` in set 27 so generic library functions wrapping `Atomic.*` must declare the atomic requirement explicitly in their type signature rather than relying on monomorphized capability checking.

**Left to later sets.**

- Whether atomic `load` may also accept `inref<'T>` (read-only borrow of a shared atomic cell) alongside `byref<'T>`. *Settled 2026-12-16 by set 234 (`inref<'T>` admitted on `Atomic.load`).*
- Whether `fetchAdd` / `fetchSub` carry range-enclosure / non-overflow obligations or modular wrap semantics on atomic counters. *Settled 2026-12-16 by set 234 (explicit modular two's-complement wrap-around at carrier width, `exception_to` set 170).*
- Assigning a `CCS` diagnostic code to `diag.atomic.unsupported-representation`.

**Found in the chapters, not resolved.**

- **`atomic-operations.md` mixes three incompatible conventions across sections:** lines 32–66 write `ptr`, lines 85–158 write `byref<'T>` with `'T : unmanaged`, and lines 326–336 (compiler intrinsics snippet) still write retired `NativeType.TNativePtr`.
- **`atomic-operations.md` line 221 marks `Atomic.SeqCst.load<LargeStruct>` as a compile error** without assigning a `CCS` diagnostic code.

:::add{key=sec.representation.atomics kind=section parent=ch.representation after=sec.representation.borrowing}
# Atomic operations and memory ordering
Hardware atomic operations on `byref<'T>` storage cells, five memory orderings, and explicit memory fences.
:::

:::add{key=term.atomic-operation kind=term parent=sec.representation.atomics forms="atomic operation,atomic operations"}
# atomic operation
A hardware-synchronized memory load, store, read-modify-write (`exchange`, `compareExchange`, `fetchAdd`, `fetchSub`, `fetchAnd`, `fetchOr`, `fetchXor`), or memory fence supplied by the `Atomic` module.
:::

:::add{key=term.memory-ordering kind=term parent=sec.representation.atomics after=term.atomic-operation forms="memory ordering,memory orderings"}
# memory ordering
The visibility and reordering discipline (`Relaxed`, `Acquire`, `Release`, `AcquireRelease`, or `SeqCst`) carried by an [atomic operation][term.atomic-operation].
:::

:::add{key=term.memory-ordering.relaxed kind=term parent=term.memory-ordering forms="Relaxed ordering"}
# Relaxed
The [memory ordering][term.memory-ordering] guaranteeing atomicity only, with no cross-operation ordering constraints.
:::

:::add{key=term.memory-ordering.acquire kind=term parent=term.memory-ordering after=term.memory-ordering.relaxed forms="Acquire ordering"}
# Acquire
The [memory ordering][term.memory-ordering] preventing subsequent memory operations from reordering before the load or read-modify-write.
:::

:::add{key=term.memory-ordering.release kind=term parent=term.memory-ordering after=term.memory-ordering.acquire forms="Release ordering"}
# Release
The [memory ordering][term.memory-ordering] preventing prior memory operations from reordering after the store or read-modify-write.
:::

:::add{key=term.memory-ordering.acquire-release kind=term parent=term.memory-ordering after=term.memory-ordering.release forms="AcquireRelease ordering"}
# AcquireRelease
The [memory ordering][term.memory-ordering] combining [Acquire][term.memory-ordering.acquire] and [Release][term.memory-ordering.release] semantics on read-modify-write operations.
:::

:::add{key=term.memory-ordering.seq-cst kind=term parent=term.memory-ordering after=term.memory-ordering.acquire-release forms="SeqCst ordering"}
# SeqCst
The default [memory ordering][term.memory-ordering] enforcing a single total order across all sequentially consistent operations.
:::

:::add{key=diag.atomic.unsupported-representation kind=diagnostic parent=sec.representation.atomics code=CLEF7001}
# representation not supported for hardware atomic operation
The settled representation or alignment of the target cell's type cannot be accessed atomically on the selected compilation target.
:::

:::add{key=rule.atomic.supplied kind=rule parent=sec.representation.atomics keyword=SHALL binds=term.party.implementation
       subject=term.atomic-operation}
The implementation SHALL supply the `Atomic` module with [SeqCst][term.memory-ordering.seq-cst] and [Relaxed][term.memory-ordering.relaxed] (load, store, exchange, compareExchange, fetchAdd, fetchSub, fetchAnd, fetchOr, fetchXor), [Acquire][term.memory-ordering.acquire] (load, compareExchange), [Release][term.memory-ordering.release] (store, compareExchange), [AcquireRelease][term.memory-ordering.acquire-release] (exchange, compareExchange, fetch operations), and explicit fences (`fenceAcquire`, `fenceRelease`, `fenceSeqCst`).
:::

:::add{key=rule.atomic.requires-read-write kind=rule parent=sec.representation.atomics keyword="SHALL NOT" binds=term.party.program
       subject=term.atomic-operation raises=diag.CCS8020}
A program SHALL NOT perform a mutating [atomic operation][term.atomic-operation] on storage whose [access kind][term.access-kind] does not permit writing (`byref<'T>` with [ReadWrite][term.access-kind.read-write] access required).
:::

:::add{key=rule.atomic.target-hardware-supported kind=rule parent=sec.representation.atomics keyword="SHALL NOT" binds=term.party.program
       subject=term.atomic-operation raises=diag.atomic.unsupported-representation}
A program SHALL NOT apply an [atomic operation][term.atomic-operation] to a cell whose settled [representation][term.representation] or alignment is not supported as a hardware atomic by the selected [compilation target][term.setting.compilation.target].
:::

:::add{key=rule.atomic.portable-ordering kind=rule parent=sec.representation.atomics keyword=SHALL binds=term.party.implementation
       subject=term.memory-ordering}
The implementation SHALL preserve the [memory ordering][term.memory-ordering] of every [atomic operation][term.atomic-operation] across lowering without weakening it or substituting a non-atomic access on any [compilation target][term.setting.compilation.target].
:::
