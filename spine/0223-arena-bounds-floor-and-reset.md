---
key: spine-0223
title: Spine 223: Arena aligned allocation, floor sentinels, capacity proofs, and reset invalidation
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-15:** Option 1 — keep proof-gated `Arena.alloc`, `Arena.allocFill`, `Arena.allocInit`, and `Arena.allocAligned` returning bare `View<'T>` with `required` capacity proofs (set 13), AND supply total fallible `Arena.tryAlloc`, `Arena.tryAllocFill`, `Arena.tryAllocInit`, and `Arena.tryAllocAligned` returning `Option<View<'T>>`, alongside `Arena.allocAligned`, `arena.floor`, and `Arena.reset` static view invalidation. The project owner's words: `"1"`. The alternative considered was dropping bare-`View` `Arena.alloc*` so every arena allocation returns `Option<View<'T>>`. Set 167 is updated the same day. The other calls in this set are proposals in their wording.

Closes the Arena operational contract left open by set 167 (`0167-memory-regions.md` line 86) and specified in `memory-regions.md` lines 80–116:
- **Aligned bump allocation (`Arena.allocAligned`):** `Arena.allocAligned : byref<Arena> -> int -> int -> View<'T>` allocates `n` elements aligned to a positive power-of-two byte alignment `align`, contributing to `arena.backingAlign` (`CCS8534` if `Arena.fromArray` wraps an under-aligned backing array) and requiring `ZeroInhabited('T)` (`CCS8530`, uniform with `Arena.alloc` in set 167).
- **Arena floor sentinel invariant (`arena.floor`):** An arena that hosts `List`, `Map`, or `Set` nodes reserves the offset-`0` `ReadOnly` all-zero sentinel slot (`arena.floor`, equal to the largest hosted node sentinel size; `0` when hosting no such collection). `Position` starts at `arena.floor`, no allocation ever returns an offset below `arena.floor`, and `Arena.reset &arena` restores `Position` to `arena.floor` (never `0` when `floor > 0`), preserving the collection chapters' offset-`0` sentinel invariants by construction.
- **Bulk release & static invalidation on `Arena.reset &arena`:** `Arena.reset &arena` reclaims all prior allocations in O(1) by restoring `Position` to `arena.floor`, and **statically invalidates every `View` or borrowed reference allocated from `arena` before that reset** (`diag.region.escapes-lifetime`, `CLEF7027` — zero use-after-reset).

For **arena capacity exhaustion (`alignUp(Position, align) + bytes <= Capacity`)**, because Clef has no runtime exceptions, Clef pairs proof-gated `Arena.alloc`, `Arena.allocFill`, `Arena.allocInit`, and `Arena.allocAligned` (`required` compile-time capacity proofs per set 13, uniform with `s.[i]`, `List.head`, and `Array.head`) with total fallible counterparts **`Arena.tryAlloc`, `Arena.tryAllocFill`, `Arena.tryAllocInit`, and `Arena.tryAllocAligned`** returning `Option<View<'T>>` (`None` without advancing `Position` when remaining capacity is insufficient) for dynamically sized workloads.

```
Arena operational contract (completing set 167 & memory-regions.md lines 80–116)
├─ Arena.allocAligned             byref<Arena> -> int -> int -> View<'T> (power-of-two align > 0; CCS8530 & CCS8534)
├─ arena.floor sentinel           offset-0 ReadOnly sentinel slot for List/Map/Set; Position starts & resets at floor
├─ Arena.reset &arena             O(1) bulk release to floor; statically invalidates all prior Views/borrows (CLEF7027)
└─ capacity exhaustion            proof-gated Arena.alloc* (required capacity proof, set 13) + fallible Arena.tryAlloc* -> Option<View<'T>> (decided 2026-12-15)
```

Where each entry comes from: `memory-regions.md` lines 80–116; `list-operations-representation.md` §5.2; `map-representation.md` §2.2; `set-representation.md` §2.2; sets 13, 32, 60, 145, 167, 168, and 205.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| How does `Arena.allocAligned` work? | Allocates `n` zero-inhabited elements aligned to a positive power-of-two alignment `align`, contributing to `arena.backingAlign` (`CCS8534`) and requiring `ZeroInhabited('T)` (`CCS8530`) | `rule.arena.alloc-aligned` |
| How does an arena protect the offset-`0` `List`/`Map`/`Set` sentinel slot? | Reserves `arena.floor` bytes at offset `0` as `ReadOnly`; `Position` starts at `arena.floor`, allocations never return offsets below `arena.floor`, and `Arena.reset` restores `Position` to `arena.floor` | `term.arena-floor`, `rule.arena.floor-sentinel` |
| May a `View` or borrow allocated from `arena` be used after `Arena.reset &arena`? | No, refused at compile time (`diag.region.escapes-lifetime` / `CLEF7027`): `Arena.reset` statically invalidates all prior allocations from `arena` | `rule.arena.reset-invalidates-views` |
| How is arena capacity exhaustion checked without exceptions? | `Arena.alloc*` enforces remaining capacity (`alignUp(Position, align) + bytes <= Capacity`, `n >= 0`) as a `required` compile-time proof (set 13), paired with total fallible `Arena.tryAlloc*` returning `Option<View<'T>>` (decided 2026-12-15) | `rule.arena.alloc-capacity-required`, `rule.arena.try-alloc-supplied` |

**In a program.**

```clef
let scratchWork () =
    let backing = Array.zeroCreate<int> 1024
    let mutable arena = Arena.fromArray backing
    let v : View<int> = Arena.allocAligned &arena 64 16
    let first = v.[0]
    Arena.reset &arena
    first
```

| Written | Outcome |
|---|---|
| `let v = Arena.allocAligned &arena 64 16` (capacity `>= 64` proved) | accepted: bare `View<int>`, zero branch at run time |
| `let v = Arena.alloc &arena n` (nothing known about `n` vs `remaining`) | refused at compile time (`required` capacity proof unproved) |
| `match Arena.tryAlloc &arena n with \| Some v -> ... \| None -> ...` | accepted: `None` without advancing `Position` when out of space |
| `let v = Arena.alloc &arena 4 in Arena.reset &arena; v.[0]` | refused (`CLEF7027`): `v` invalidated by `Arena.reset &arena` |
| `Arena.reset &arena` on an arena hosting `Map` nodes | restores `Position` to `arena.floor` (sentinel at offset `0` intact) |
| `Arena.allocAligned &arena 16 3` (alignment `3` not power of two) | refused (`required` proof: `align > 0` and power of two) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Single-slab `StructOfArrays` fusion (`memory-regions.md` line 103) preserves `arena.floor <= Position <= p_0` and fuses consecutive same-arena allocations into one capacity proof and bump | `term.arena-floor`, `rule.arena.alloc-capacity-required`, and set 154 |
| `Arena.tryAlloc` and `Arena.tryAllocAligned` still check `ZeroInhabited('T)` (`CCS8530`) and `arena.backingAlign` (`CCS8534`) statically — only the capacity check moves to `Option` | `rule.arena.try-alloc-supplied` and set 167 |
| No runtime exception or trap is ever emitted on arena exhaustion | `rule.arena.alloc-capacity-required` and set 181 |

**Three calls I made.**

1. **Pair proof-gated `Arena.alloc*` (`required` capacity proof, set 13) with total fallible `Arena.tryAlloc*` returning `Option<View<'T>>`.** Confirmed 2026-12-15. `memory-regions.md` lines 96–99 already give `Arena.alloc`, `Arena.allocFill`, `Arena.allocInit`, and `Arena.allocAligned` bare `View<'T>` return types, and line 114 states *"Position never exceeds Capacity"* as a checkable fact — matching Clef's `required` proof discipline in sets 13, 62 (`s.[i]`), 208 (`List.head`), and 216 (`Array.head`). Adding `Arena.tryAlloc*` gives dynamic/runtime-sized callers an explicit, exception-free `Option` path without weakening `Arena.alloc*`.
2. **Reuse `diag.region.escapes-lifetime` (`CLEF7027`, set 167) for use-after-`Arena.reset`** rather than minting a separate diagnostic, since `Arena.reset` ends the extent of all views allocated before the reset (`0167-memory-regions.md` line 71 already observed this consequence).
3. **Enter `term.arena-floor` under `sec.representation.regions`** so collection representation sets (`List`/`Map`/`Set`, sets 205 and 208) and `Arena.reset` share one named concept for the offset-`0` sentinel boundary.

**The alternative, not chosen.** Drop bare-`View` `Arena.alloc`, `Arena.allocFill`, `Arena.allocInit`, and `Arena.allocAligned` under Invariant 8 so every arena allocation returns `Option<View<'T>>`: callers always match `Some v | None` explicitly, eliminating compile-time arena capacity proofs altogether.

**Left to later sets.**

- None for core `Arena` allocation and bulk release.

**Found in the chapters, not resolved.**

- **`memory-regions.md` lines 96–99 and 114** state that `Arena.alloc*` returns `View<'T>` and `Position` never exceeds `Capacity`, without explicitly stating whether dynamic-size callers use `Arena.tryAlloc*` or whether `Arena.alloc*` requires a static capacity proof.

:::add{key=term.arena-floor kind=term parent=sec.representation.regions after=term.region forms="arena floor,floor"}
# arena floor
The reserved offset-`0` read-only sentinel size of an [Arena region][term.region.arena] hosting collection nodes (`List`, `Map`, or `Set`), equal to the largest hosted sentinel image size, or `0` when the arena hosts no such collection type.
:::

:::add{key=rule.arena.alloc-aligned kind=rule parent=sec.representation.regions keyword=SHALL binds=term.party.implementation
       subject=term.region.arena}
On targets supporting the [Arena region][term.region.arena], the implementation SHALL supply `Arena.allocAligned : byref<Arena> -> int -> int -> View<'T>`, enforcing positive power-of-two byte alignment, `ZeroInhabited('T)` (as for `Arena.alloc`), and contributing the requested alignment to the arena's required backing alignment.
:::

:::add{key=rule.arena.floor-sentinel kind=rule parent=sec.representation.regions keyword=SHALL binds=term.party.implementation
       subject=term.arena-floor}
The implementation SHALL initialize an [Arena region][term.region.arena]'s `Position` at its [arena floor][term.arena-floor], protect the offset-`0` sentinel slot below the floor with read-only [access kind][term.access-kind], ensure no allocation returns an offset below the floor, and make `Arena.reset` restore `Position` to the arena floor rather than `0`.
:::

:::add{key=rule.arena.reset-invalidates-views kind=rule parent=sec.representation.regions keyword="SHALL NOT" binds=term.party.program
       subject=term.region.arena raises=diag.region.escapes-lifetime}
A program SHALL NOT read from or write through a [view][term.view] or borrowed reference allocated from an [Arena region][term.region.arena] after an `Arena.reset` call has reclaimed that arena's prior allocations.
:::

:::add{key=rule.arena.alloc-capacity-required kind=rule parent=sec.representation.regions keyword=SHALL binds=term.party.implementation
       subject=term.partial outcome=term.enforcement.static.required}
The implementation SHALL supply `Arena.alloc`, `Arena.allocFill`, `Arena.allocInit`, and `Arena.allocAligned` as [partial][term.partial] operations whose non-negative count (`n >= 0`), positive power-of-two alignment (for `allocAligned`), and remaining-capacity (`alignUp(Position, align) + bytes <= Capacity`) [obligations][term.obligation] are enforced as [required proofs][term.enforcement.static.required], emitting no runtime exception.
:::

:::add{key=rule.arena.try-alloc-supplied kind=rule parent=sec.representation.regions keyword=SHALL binds=term.party.implementation
       subject=term.region.arena}
On targets supporting the [Arena region][term.region.arena], the implementation SHALL also supply total fallible allocation operations `Arena.tryAlloc`, `Arena.tryAllocFill`, `Arena.tryAllocInit`, and `Arena.tryAllocAligned` returning `Option<View<'T>>`, yielding `None` without advancing `Position` when remaining capacity is insufficient while still checking `ZeroInhabited('T)` and backing alignment statically.
:::
