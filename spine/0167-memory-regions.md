---
key: spine-0167
title: Spine 167: memory regions and Arena allocation
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** keep zero-initializing `Arena.alloc` (requiring `ZeroInhabited('T)` / `CCS8530`) alongside `Arena.allocFill` and `Arena.allocInit`. The project owner's words: "1". The alternative considered was dropping `Arena.alloc` so every arena allocation explicitly initializes via `Arena.allocFill` or `Arena.allocInit`. The other calls in this set are proposals in their wording.

The first set of the representation and regions layer, opening `ch.representation`. Earlier sets left where storage lives, how long a view or storage handle may be used, and `Arena` allocation (sets 40, 55, 60, 144, 145, and 154). In `memory-regions.md`, Clef defines five memory regions — `Stack`, `Arena`, `Peripheral`, `Sram`, and `Flash` — tracked strictly as compile-time coeffects with **no ownership or lifetime annotations in source**. Every region must outlive every value placed in it, and views or storage handles cannot escape their backing region. For explicit bulk allocation, Clef supplies `Arena` backed by a bounded array (`Arena.fromArray`, `Arena.alloc`, `Arena.allocFill`, `Arena.allocInit`, `Arena.remaining`, and `Arena.reset`), with `Arena.alloc` requiring `ZeroInhabited('T)` (`CCS8530`).

```
memory region (compile-time coeffect; zero source lifetime annotations; zero GC on native targets)
├─ Stack          thread-local automatic storage bounded by lexical scope
├─ Arena          O(1) bump allocation with batch reset/deallocation; backed by stack/static/heap buffer
├─ Peripheral     volatile memory-mapped I/O bound via DeviceRegion/DeviceGrant/Mmio handles
├─ Sram           mutable program-lifetime static storage (cacheable RAM)
└─ Flash          immutable program-lifetime static storage (ReadOnly; writing is CCS8020)

lifetime containment         every region outlives every value placed in it; no view escapes its backing region
target reachability          using a region absent on the selected target (e.g. Arena/Mmio on JSIR) is refused

Arena operations             Arena.fromArray, Arena.allocFill, Arena.allocInit, Arena.remaining, Arena.reset
└─ Arena.alloc (zero-initialized bump allocation, requiring ZeroInhabited('T) / CCS8530)
   ├─ keep Arena.alloc alongside Arena.allocFill / Arena.allocInit (matches memory-regions.md)  (decided)
   └─ drop zero-initializing Arena.alloc (require explicit Arena.allocFill / Arena.allocInit)   (not chosen)
```

Where each entry comes from: `memory-regions.md` (all sections); `access-kinds.md` §"External Boundaries: Hardware MMIO and FFI"; `error-handling.md` (`CCS8530`, `CCS8534`); sets 60, 144, 145, and 155.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What are Clef's five memory regions? | `Stack`, `Arena`, `Peripheral`, `Sram`, and `Flash`, tracked as compile-time coeffects with no source lifetime syntax | `term.region` and its five children |
| May a view or storage handle outlive its backing region? | No, refused at compile time: every region must outlive every value placed in it and every use of that value | `rule.region.lifetime-containment` |
| What happens if a program uses a region not provided by the selected target (e.g. `Arena` or `Peripheral` on JSIR)? | Refused at compile time (`CCS8030` pattern) | `rule.region.target-reachability` |
| What happens on a write to `Flash`? | Refused (`CCS8020`: `Flash` has `ReadOnly` access kind) | `rule.region.flash-read-only` |
| How is an `Arena` created and allocated from? | `Arena.fromArray` (requiring sufficient backing alignment, `CCS8534` otherwise), `Arena.allocFill`, `Arena.allocInit`, `Arena.remaining`, `Arena.reset`, and (under Option 1) zero-initializing `Arena.alloc` requiring `ZeroInhabited('T)` (`CCS8530`). The `Arena.alloc` part is the question of the set | `rule.arena.supplied`, `rule.arena.backing-alignment`, `rule.arena.alloc-zero-inhabited` |

**In a program.**

```clef
let work () =
    let backing = Array.zeroCreate 4096
    let mutable arena = Arena.fromArray backing
    let buf : View<int> = Arena.allocFill &arena 256 0
    let rem = Arena.remaining arena
    Arena.reset &arena
    rem
```

| Written | Gives |
|---|---|
| `let bad () = let a = [1; 2; 3] in View.ofArray a` | refused: returned `View<int>` escapes `Stack`-allocated `a` |
| `Arena.fromArray underAlignedBuf` (with an aligned allocation requiring 64-byte alignment) | refused (`CCS8534`): backing alignment insufficient |
| `Arena.alloc &arena 16` for `View<NonZero>` (where `NonZero` has `invariant (N <> 0)`) | refused (`CCS8530`): `NonZero` is not zero-inhabited |
| `Arena.allocFill &arena 16 { N = 1 }` for `View<NonZero>` | accepted: every slot initialized to valid `{ N = 1 }` |
| `Arena.fromArray ...` compiled for the JSIR target | refused: `Arena` region is not available on JSIR |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Clef has no Rust-style `'a` lifetime annotations in source code: region lifetimes are inferred and discharged as compile-time obligations | `memory-regions.md` line 185 and `rule.region.lifetime-containment` |
| Native targets need no garbage collector: `Stack`, `Arena`, `Sram`, and `Flash` account for every lifetime class | `term.region` |
| `Arena.reset &arena` invalidates views allocated before the reset (so a view cannot be used across a reset of its owning arena) | `rule.region.lifetime-containment` |
| A program-lifetime immutable array/table placed in `Flash` cannot be mutated (`CCS8020`) | `rule.region.flash-read-only` |

**Five calls I made.**

1. **Drafted keeping `Arena.alloc` (requiring `ZeroInhabited('T)`, `CCS8530`) beside `Arena.allocFill` / `Arena.allocInit`, matching `memory-regions.md` lines 96–98.** This is the question of the set. Zero-initializing bump allocation (`memset 0` / zeroed page) is very cheap for numeric/byte buffers (`int`, `float`), and `ZeroInhabited('T)` (`CCS8530`) prevents zero-initializing types with invariants or non-zero cases; alternatively, dropping `Arena.alloc` (just as set 155 dropped `defaultValue`) means every arena allocation explicitly names its initial value (`Arena.allocFill &arena n 0`) or initializer (`Arena.allocInit`).
2. **Enter `CCS8530` (`ZeroInhabited` violation) and `CCS8534` (`ArenaAlignmentInsufficient`)** directly from `memory-regions.md` lines 96 and 103.
3. **Enter two unnamed diagnostics** for a value/view escaping its backing region's lifetime and for using a region absent on the selected target (`memory-regions.md` line 195 cites "the CCS8030 pattern", without fixing one single code for all targets).
4. **Keep `Arena.allocAligned` and arena floor sentinel slots (`List`/`Map`/`Set`) for follow-up representation sets** once core `Arena` and `ZeroInhabited` are settled.
5. **`Peripheral` / `Mmio.bind*` handles are entered at the region level here**, with exact `DeviceRegion`/`DeviceGrant` contracts left to the platform-bindings set.

**The alternative.** Drop zero-initializing `Arena.alloc` from Clef (Invariant 8): require explicit initialization via `Arena.allocFill` (which lowers to single-word SIMD splat, zeroing just as fast for `0`!) or `Arena.allocInit` for every arena allocation — removing `CCS8530` from `Arena` completely.

**Left to later sets.**

- `Arena.allocAligned`, arena floor sentinel slots, and capacity-bounds obligations (`Position + n <= Capacity`). *Settled 2026-12-15 by set 223 (`Arena.allocAligned`, `arena.floor`, `Arena.reset` invalidation, proof-gated `Arena.alloc*` + fallible `Arena.tryAlloc*`).*
- `Array.zeroCreate` (and whether it follows the same decision as `Arena.alloc`).
- `DeviceRegion`, `DeviceRegister`, `DeviceGrant`, and `Mmio.read*`/`Mmio.write*` (`Peripheral` contracts).
- Four-point escape / lifetime lattice for closures and `use` resources. *Closure escape lattice settled 2026-12-15 by set 217.*

**Found in the chapters, not resolved.**

- **`memory-regions.md` lines 96–98 specify `Arena.alloc` (with `ZeroInhabited('T)` / `CCS8530`) alongside `Arena.allocFill` and `Arena.allocInit`.**
- **`memory-regions.md` line 149 uses deprecated `[| ... |]` syntax** in the `Flash` example.

:::add{key=ch.representation kind=chapter after=ch.modules}
# Representation and regions
Memory regions, lifetimes, arenas, borrowing, and physical layout contracts.
:::

:::add{key=sec.representation.regions kind=section parent=ch.representation}
# Memory regions and arenas
Where values live, lifetime containment, target reachability, and arena allocation.
:::

:::add{key=term.region kind=term parent=sec.representation.regions forms="memory region,memory regions,region,regions"}
# memory region
A compile-time storage classification (`Stack`, `Arena`, `Peripheral`, `Sram`, or `Flash`) governing allocation strategy, access semantics, and lifetime without source lifetime annotations.
:::

:::add{key=term.region.stack kind=term parent=term.region forms="Stack region"}
# Stack
The [memory region][term.region] for thread-local automatic storage whose lifetime is bounded by its lexical scope.
:::

:::add{key=term.region.arena kind=term parent=term.region after=term.region.stack forms="Arena region"}
# Arena
The [memory region][term.region] for O(1) bump-allocated bulk storage reclaimed together at arena reset or scope exit.
:::

:::add{key=term.region.peripheral kind=term parent=term.region after=term.region.arena forms="Peripheral region"}
# Peripheral
The [memory region][term.region] for non-cacheable volatile memory-mapped I/O accessed through declared device handles.
:::

:::add{key=term.region.sram kind=term parent=term.region after=term.region.peripheral forms="Sram region"}
# Sram
The [memory region][term.region] for cacheable general-purpose RAM and mutable program-lifetime static storage.
:::

:::add{key=term.region.flash kind=term parent=term.region after=term.region.sram forms="Flash region"}
# Flash
The [memory region][term.region] for read-only program memory holding immutable program-lifetime values and tables.
:::

:::add{key=diag.region.escapes-lifetime kind=diagnostic parent=sec.representation.regions code=CLEF7027}
# value or view escapes its backing region
A view, reference, or storage handle outlives the memory region that backs it.
:::

:::add{key=diag.region.unavailable-on-target kind=diagnostic parent=sec.representation.regions after=diag.region.escapes-lifetime code=CLEF7028}
# memory region unavailable on target
A program uses a memory region construct that the selected target does not provide.
:::

:::add{key=diag.CCS8530 kind=diagnostic parent=sec.representation.regions after=diag.region.unavailable-on-target code=CLEF7025}
# CCS8530
Zero-initialization is requested for a type that is not zero-inhabited (`ZeroInhabited` does not hold).
:::

:::add{key=diag.CCS8534 kind=diagnostic parent=sec.representation.regions after=diag.CCS8530 code=CLEF7026}
# CCS8534
`Arena.fromArray` wraps an external backing array whose alignment cannot satisfy the arena's required allocation alignment.
:::

:::add{key=rule.region.lifetime-containment kind=rule parent=sec.representation.regions keyword="SHALL NOT" binds=term.party.program
       subject=term.region raises=diag.region.escapes-lifetime}
A program SHALL NOT let a [view][term.view], reference, or value outlive the [memory region][term.region] that backs its storage, or use it outside that region's extent.
:::

:::add{key=rule.region.target-reachability kind=rule parent=sec.representation.regions keyword="SHALL NOT" binds=term.party.program
       subject=term.region raises=diag.region.unavailable-on-target}
A program SHALL NOT use a [memory region][term.region] construct (such as [Arena][term.region.arena] or [Peripheral][term.region.peripheral]) that is not provided by the selected target.
:::

:::add{key=rule.region.flash-read-only kind=rule parent=sec.representation.regions keyword="SHALL NOT" binds=term.party.program
       subject=term.region.flash raises=diag.CCS8020}
A program SHALL NOT write to storage placed in the [Flash region][term.region.flash].
:::

:::add{key=rule.arena.supplied kind=rule parent=sec.representation.regions keyword=SHALL binds=term.party.implementation
       subject=term.region.arena}
On targets supporting the [Arena region][term.region.arena], the implementation SHALL supply `Arena.fromArray`, `Arena.alloc`, `Arena.allocFill`, `Arena.allocInit`, `Arena.remaining`, and `Arena.reset`.
:::

:::add{key=rule.arena.backing-alignment kind=rule parent=sec.representation.regions keyword="SHALL NOT" binds=term.party.program
       subject=term.region.arena raises=diag.CCS8534}
A program SHALL NOT pass an external backing array to `Arena.fromArray` whose alignment is smaller than the alignment required by the [Arena region][term.region.arena]'s allocations.
:::

:::add{key=rule.arena.alloc-zero-inhabited kind=rule parent=sec.representation.regions keyword="SHALL NOT" binds=term.party.program
       subject=term.region.arena raises=diag.CCS8530}
A program SHALL NOT call `Arena.alloc` for an element [static type][term.type.static] that is not zero-inhabited.
:::
