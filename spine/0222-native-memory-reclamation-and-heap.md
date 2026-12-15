---
key: spine-0222
title: Spine 222: native memory instantiation, reclamation, and dynamic heap policy
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-15:** Option 2 — compiler-managed deterministic single-owner (`Owner`-scoped, `pi = 1`, zero GC, zero reference counting) native heap allocation and single-`free` reclamation on hosted native targets with an allocator (aligning with `fractional-permissions.md` lines 26 & 33 and set 175's `CCS8471`); heap-free native targets still refuse dynamic extent with `diag.region.escapes-lifetime` (`CLEF7027`), and `--target jsir` uses host GC. The project owner's words: `"I guess 2 is the real engineers choice"`. The alternatives considered were forbidding all implicit native heap allocation (Option 1) and native atomic reference counting (Option 3). The other calls in this set are proposals in their wording.

Specifies the complete instantiation and reclamation lifecycle of memory across all native and JSIR targets, resolving a gap left open in both `clef-lang-spec` and the spine. Across `memory-regions.md`, `closure-representation.md` §3.3, `special-attributes-and-types.md` line 160, and set 217, four lifetime classes appear (`Stack`, `Arena`, `Sram`/`Flash`, and "dynamic → heap"), while `fractional-permissions.md` lines 26 and 33 already point to `Owner`-scoped allocations with fractional permission `pi = 1` and deterministic single-`free` cleanup.

Every lifetime class now has a completely deterministic instantiation and release rule:
- **[Stack][term.region.stack]:** instantiated upon entering its lexical scope/frame and reclaimed automatically upon leaving that scope.
- **[Arena][term.region.arena]:** instantiated explicitly (`Arena.fromArray`, optionally backed by stack, static `Sram`, or an OS buffer held via `use` / `ResourceDescriptor`) or as a scoped compiler region, and reclaimed in O(1) bulk at `Arena.reset` or region exit.
- **[Sram][term.region.sram] / [Flash][term.region.flash]:** instantiated once at program startup / link time and held for the whole program (never freed during execution).
- **Dynamic extent on hosted native targets (with an allocator):** allocated on the native heap under **single static ownership (`Owner`-scoped, `pi = 1`, zero GC and zero reference counting)** and released deterministically by a single compiler-emitted `free` at the unique owner's exit. Concurrent read-only sharing across structured `and!` joins follows set 175's fractional permissions (`1 -> (1/k, ..., 1/k) -> 1`); any dynamic allocation whose ownership share escapes or fails to recombine to `pi = 1` for single-`free` is refused at compile time (`CCS8471` / `CLEF7012`).
- **Dynamic extent on heap-free native targets (freestanding / MCU):** refused at compile time (`diag.region.escapes-lifetime` / `CLEF7027`).
- **External / OS memory:** acquired and released deterministically via `use` (set 144) or paired `ResourceDescriptor` release calls (set 201).
- **On [JSIR][term.setting.compilation.target.jsir]:** the host garbage collector owns all object placement and reclamation (sets 180 and 217).

```
memory instantiation & release lifecycle
├─ Stack (scope-bounded)          instantiated on scope entry; released automatically on scope exit
├─ Arena (region-bounded)         instantiated via Arena.fromArray / scoped region; released in O(1) at reset/exit
├─ Sram / Flash (program-long)    instantiated once at startup/link; held to program end (never freed)
├─ External / OS handles          acquired & released deterministically via 'use' (set 144) or ResourceDescriptor (set 201)
├─ JSIR target                    host garbage collector owns allocation & reclamation (sets 180, 217)
└─ dynamic (unbounded extent) on native targets (decided 2026-12-15: Option 2)
   ├─ hosted target with heap     Owner-scoped single ownership (pi = 1), deterministic single-free at owner exit
   │                              (zero GC, zero ARC; structured and! read sharing via set 175; un-recombined share -> CCS8471)
   └─ heap-free target (MCU)      refused at compile time (diag.region.escapes-lifetime / CLEF7027)
```

Where each entry comes from: `memory-regions.md` §§"Region Types", "Lifetime Constraints", "Target Reachability"; `fractional-permissions.md` §§2–4 (lines 26–33); `closure-representation.md` §§2.3, 3.3, 6.4; `special-attributes-and-types.md` lines 155–162; sets 144, 167, 175, 180, 201, and 217.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| How are `Stack`, `Arena`, and `Sram`/`Flash` allocations instantiated and released on native targets? | `Stack` is instantiated on scope entry and released on scope exit; `Arena` is bulk-released on reset or region exit; `Sram`/`Flash` is instantiated once at startup/link and never freed | `rule.memory.deterministic-region-lifecycle` |
| How are dynamically escaping values instantiated and released on hosted native targets? | Allocated on the native heap under single static ownership (`pi = 1`, zero GC and zero reference counting) and released by compiler-inserted deterministic single-`free` at owner exit, with structured `and!` read sharing governed by set 175's fractional permissions (decided 2026-12-15) | `rule.memory.hosted-dynamic-owner-drop` |
| What happens on dynamic extent on a heap-free target, or when a hosted dynamic allocation cannot recombine to `pi = 1`? | Heap-free native targets refuse dynamic extent at compile time (`CLEF7027`); hosted native targets refuse un-recombined/aliased ownership shares at compile time (`CCS8471` / `CLEF7012`) | `rule.memory.no-dynamic-on-heap-free`, `rule.memory.hosted-dynamic-ownership-recombined` |

**In a program.**

| Written | Native hosted CPU (decided) | Heap-free MCU | `--target jsir` |
|---|---|---|---|
| `let f () = let a = Array.zeroCreate 64 in a.[0]` | `Stack`, released when `f` returns | `Stack` | host GC |
| `use buf = OsMem.alloc 65536 in let mutable a = Arena.fromArray buf in ...` | explicit OS-backed `Arena`; freed when `use` exits | explicit static/stack-backed `Arena` | refused (`Arena` unavailable on JSIR) |
| `let mk () = let mutable n = 0 in fun () -> n <- n + 1; n` (single unique owner in caller) | `Owner`-scoped heap; deterministic single `free` when caller drops owner | refused (`CLEF7027`) | accepted (host GC) |
| Hosted dynamic value read across two `and!` arms and returned after join | accepted: `1 -> (1/2, 1/2) -> 1` (set 175), single `free` at owner exit | refused (`CLEF7027`) | accepted (host GC) |
| Hosted dynamic value leaking an un-recombined shared alias past owner exit | refused (`CCS8471` / `CLEF7012`): cannot prove single `free` (use `Arena`) | refused (`CLEF7027`) | accepted (host GC) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Clef has zero garbage collection and zero hidden reference counting on every native target (both hosted and freestanding) | `rule.memory.deterministic-region-lifecycle` and `rule.memory.hosted-dynamic-owner-drop` |
| Shared/graph-aliased dynamic allocations on hosted native targets naturally use a scoped or explicit `Arena` (O(1) bulk release, zero per-node refcounts) | `rule.memory.hosted-dynamic-ownership-recombined` and set 167 |
| Directly unifies `closure-representation.md` §3.3's dynamic rung with `fractional-permissions.md` lines 26 and 33 (`Owner`-scoped `pi = 1` single-`free`) | set 175 and set 217 |

**Three calls I made.**

1. **Adopt Option 2 — deterministic single-owner (`Owner`-scoped, `pi = 1`) native heap allocation and compiler-inserted single-`free` reclamation on hosted native targets, with zero GC and zero reference counting.** Confirmed 2026-12-15 (`"I guess 2 is the real engineers choice"`). This closes the release-semantics gap on hosted targets while directly aligning with `fractional-permissions.md` lines 26 and 33 (`use`, `use!`, or `Owner`-scoped allocations exiting at `pi = 1` for deterministic single-`free`).
2. **State the instantiation and release rule for `Stack`, `Arena`, and `Sram`/`Flash` explicitly** (`rule.memory.deterministic-region-lifecycle`), since set 167 named the five regions without stating their release/reclamation guarantees normatively.
3. **Reuse existing `diag.region.escapes-lifetime` (`CLEF7027`, set 167) and `diag.CCS8471` (`CLEF7012`, set 175)** with zero new diagnostic codes minted.

**The alternatives, not chosen.**
- **Option 1:** Forbid all implicit native heap allocation even on hosted OS targets (refusing unbounded dynamic escape with `CLEF7027` on every native target and requiring explicit `Arena` / `use` OS handles).
- **Option 3:** Compiler-managed atomic reference counting (ARC) on hosted native targets (hidden retain/release counts, freed at refcount 0).

**Left to later sets.**

- Arena `allocAligned`, floor sentinels, capacity bounds, and `Arena.reset` bulk release invalidation (set 223).
- `use` / `Dispose` member contract, `noCopy` compatibility, and borrow lifetime coupling (set 224).
- General value placement across regions, implicit scoped arenas, and `inline` caller-frame lifting (set 225).

**Found in the chapters, not resolved.**

- **`closure-representation.md` §3.3, `special-attributes-and-types.md` line 160, and `memory-regions.md` line 112** name "the heap" for dynamic-extent values on targets that provide one, while **`fractional-permissions.md` lines 26 and 33** name `Owner`-scoped deterministic single-`free` reclamation — this set joins both into one explicit hosted-native contract.

:::add{key=rule.memory.deterministic-region-lifecycle kind=rule parent=sec.representation.regions keyword=SHALL binds=term.party.implementation
       subject=term.region}
On native [compilation targets][term.setting.compilation.target], the implementation SHALL reclaim [Stack][term.region.stack] storage automatically when its defining lexical scope exits, reclaim [Arena][term.region.arena] allocations in bulk on arena reset or enclosing region exit, and instantiate [Sram][term.region.sram] and [Flash][term.region.flash] program-lifetime storage once without freeing it during program execution.
:::

:::add{key=rule.memory.hosted-dynamic-owner-drop kind=rule parent=sec.representation.regions keyword=SHALL binds=term.party.implementation
       subject=term.region}
On hosted native [compilation targets][term.setting.compilation.target] that provide a heap allocator, the implementation SHALL allocate genuinely dynamic values under single static ownership (exclusive [fractional permission][term.fractional-permission] `1`, with zero garbage collection and zero reference counting) and emit deterministic single-`free` reclamation at the unique owner's exit (allowing structured read-only sharing across `and!` joins under fractional permission splitting and recombination; host garbage-collected placement applies only on [JSIR][term.setting.compilation.target.jsir]).
:::

:::add{key=rule.memory.no-dynamic-on-heap-free kind=rule parent=sec.representation.regions keyword="SHALL NOT" binds=term.party.program
       subject=term.region raises=diag.region.escapes-lifetime}
On native [compilation targets][term.setting.compilation.target] that provide no heap allocator, a program SHALL NOT require dynamic-extent allocation beyond [Stack][term.region.stack], [Arena][term.region.arena], and [Sram][term.region.sram]/[Flash][term.region.flash] storage.
:::

:::add{key=rule.memory.hosted-dynamic-ownership-recombined kind=rule parent=sec.representation.regions keyword="SHALL NOT" binds=term.party.program
       subject=term.fractional-permission raises=diag.CCS8471}
On hosted native [compilation targets][term.setting.compilation.target], a program SHALL NOT allow a dynamic-extent owned heap allocation to leak or retain an un-recombined alias or split [fractional permission][term.fractional-permission] such that exclusive ownership (`1`) cannot be statically established at owner exit for deterministic single-`free` reclamation.
:::
