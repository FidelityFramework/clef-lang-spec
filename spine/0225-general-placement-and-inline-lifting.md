---
key: spine-0225
title: Spine 225: general four-point value placement, inline caller-frame lifting, and implicit scoped arenas
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-15:** for region-bounded persistent collections (`List`, `Map`, `Set`) and other region-bounded values without an explicit `&arena` parameter, the compiler automatically instantiates an implicit scoped `Arena` at the enclosing region boundary and bulk-releases it in O(1) on region exit (Level 1 implicit memory management, while explicit `Arena.fromArray` stays available as Level 2), alongside the general four-point placement lattice and `inline` caller-frame stack lifting. The project owner's words: "1". The alternative considered was requiring explicit `&arena` parameters only (zero compiler-synthesized arenas). The other calls in this set are proposals in their wording.

Generalizes Clef's compile-time memory placement model across **all values** — closing the final placement gap left by sets 167, 217, and 222, and aligning `memory-regions.md` line 105, `special-attributes-and-types.md` lines 151–209, `list-operations-representation.md` §5.1, `discriminated-union-representation.md` §3.1, and `lazy-representation.md` §9.2:
- **General four-point value placement lattice:** Set 217 established the compile-time four-point escape/lifetime lattice for closures, and set 222 established deterministic single-owner (`pi = 1`) heap drop on hosted native targets. This set generalizes that exact four-point placement lattice to **every value** (`array`, `string`, `ref<'T>`, records, unions, `lazy` values, and `List`/`Map`/`Set` nodes) with **zero source lifetime annotations**:
  1. **Scope-bounded** → [Stack][term.region.stack] (automatic release on frame exit)
  2. **Region-bounded** → [Arena][term.region.arena] / enclosing region (O(1) bulk release on region exit)
  3. **Program-lifetime** → [Sram][term.region.sram] (mutable) or [Flash][term.region.flash] (immutable)
  4. **Dynamic** → hosted-native `Owner`-scoped heap with deterministic single-`free` (set 222; `CLEF7027` on heap-free targets; host GC on `--target jsir`).
- **`inline` call-site stack-frame lifting (`special-attributes-and-types.md` lines 151–209):** When an `inline` function (sets 123 and 137) is expanded transparently at a call site, any scope-bounded `Stack` buffer allocated inside its body is placed in the **caller's stack frame**, allowing a helper like `let inline readln () : string` to fill a stack buffer and return a `string` or `View` over it valid throughout the caller's frame with zero heap allocation.

That leaves one crisp architectural question on **how region-bounded values and persistent collections (`List`, `Map`, `Set`) obtain their `Arena`**:
- **Option 1 (drafted): Compiler-inferred implicit scoped arenas (Level 1 implicit memory management).** When escape analysis classifies a persistent collection (`List`, `Map`, `Set`) or region-bounded escaping value as region-bounded without an explicit `Arena` parameter, the compiler automatically instantiates an implicit scoped `Arena` at the enclosing region boundary and bulk-releases it in O(1) at that region's exit — with zero source lifetime or arena-passing syntax (matching `memory-regions.md` line 105, `special-attributes-and-types.md` line 209, and `list-operations-representation.md` §5.1). Explicit `Arena.fromArray` remains available for full manual control (Level 2).
- **Option 2: Explicit `Arena` parameters only (zero hidden arenas).** The compiler never implicitly instantiates a hidden scoped arena; any `List`/`Map`/`Set` or region-bounded value that outlives a single stack frame either uses an explicit `&arena` passed by the caller or falls back to hosted-native `Owner`-scoped heap (set 222) / compile-time error on heap-free targets.

```
general value placement (all values: array, string, ref, record, union, lazy, List/Map/Set)
├─ four-point escape/lifetime lattice (zero source lifetime annotations; generalizes set 217 & set 222)
│  ├─ scope-bounded               Stack (frame exit)
│  ├─ region-bounded              Arena (O(1) bulk release at region exit)
│  ├─ program-lifetime            Sram (mutable) / Flash (immutable)
│  └─ dynamic                     hosted Owner-scoped single-free heap (set 222) / CLEF7027 on MCU / JSIR GC
├─ inline caller-frame lifting    inline expansion lifts callee Stack buffers into caller frame (zero heap for returned View/string)
└─ region-bounded collections (List / Map / Set) & escaping values without explicit &arena:
   ├─ compiler-inferred implicit scoped Arena (O(1) bulk release at enclosing region exit; Level 1)   (decided)
   └─ or explicit &arena parameters only (zero compiler-synthesized arenas; Level 2 explicit only)     (not chosen)
```

Where each entry comes from: `special-attributes-and-types.md` lines 151–209 ("Inline Functions and Escape Analysis"); `memory-regions.md` lines 105–116; `list-operations-representation.md` §5.1; `closure-representation.md` §3.3; sets 123, 137, 167, 205, 208, 217, and 222.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| How does Clef choose storage placement for `array`, `string`, `ref`, records, unions, `lazy`, and collection nodes? | By compile-time escape analysis over the same four-point lifetime lattice as closures (`Stack`, `Arena`, `Sram`/`Flash`, or hosted-native `Owner`-scoped heap / JSIR GC), with no source lifetime annotations | `rule.placement.general-four-point-lattice` |
| Why does marking a stack-buffering helper `inline` allow returning a `string` or `View` without heap allocation? | Transparent call-site expansion of an `inline` definition lifts its scope-bounded `Stack` allocations into the caller's stack frame so returned views remain within the caller's lifetime | `rule.placement.inline-caller-frame-lifting` |
| How are region-bounded persistent collections (`List`, `Map`, `Set`) and region-bounded escaping values backed when no explicit `Arena` is passed? | The implementation automatically instantiates and O(1) bulk-releases an implicit scoped `Arena` at the enclosing region boundary (matching `memory-regions.md` line 105) (decided) | `rule.placement.implicit-scoped-arena` |

**In a program.**

```clef
// inline caller-frame lifting (zero heap allocation, valid on MCU and hosted CPU alike)
let inline readToken (src: ReadOnlyView<int>) : View<int> =
    let buf = Array.zeroCreate<int> 64   // lifted into caller's Stack frame!
    copyToken src buf
    View.slice 0 16 buf

let handle (src: ReadOnlyView<int>) =
    let tok = readToken src              // tok valid for handle's frame
    tok.[0]
```

| Written | Outcome (Option 1: implicit scoped arenas) | Outcome (Option 2: explicit `Arena` only) |
|---|---|---|
| `let inline readToken ...` returning `View` over local `buf` | accepted on all targets: `buf` lifted into caller's `Stack` frame | accepted (same `inline` lifting rule) |
| `let sumList xs = let ys = List.map (fun x -> x + 1) xs in List.fold (+) 0 ys` | accepted on MCU & hosted CPU: `ys` nodes placed in compiler-inferred scoped `Arena`, bulk-freed when `sumList` exits | requires explicit `&arena` on MCU (or `Owner`-scoped heap on hosted CPU) |
| `let table = [ 0; 1; 4; 9; 16 ]` at module level (immutable) | placed in `Flash` (`ReadOnly`, program-lifetime) | same |
| `let mutable counter = 0` at module level | placed in `Sram` (program-lifetime) | same |
| `let bad () = let a = [ 1; 2; 3 ] in View.ofArray a` (non-`inline`) | refused (`CLEF7027`): `View` escapes `bad`'s `Stack` frame | refused (`CLEF7027`) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Standard idiomatic F#-style `List.map` / `Map.add` / `Set.union` code runs with zero GC and zero manual arena plumbing on both hosted and freestanding targets under Option 1 | `rule.placement.implicit-scoped-arena` and sets 205, 208 |
| Explicit `Arena.fromArray` (set 167) remains the Level-2 tool when a programmer wants exact fixed byte budgets, custom alignment, or manual `Arena.reset` inside loops | set 167 and `memory-regions.md` line 105 |
| Under Option 2, `rule.placement.implicit-scoped-arena` is removed under Invariant 8 and `List`/`Map`/`Set` allocation either takes an explicit arena or uses set 222's hosted `Owner`-scoped heap | Invariant 8 and set 222 |

**Three calls I made.**

1. **Allow compiler-inferred implicit scoped arenas for region-bounded collections (`List`/`Map`/`Set`) and region-bounded escaping values, matching `memory-regions.md` line 105 and `special-attributes-and-types.md` line 209 ("Level 1 Implicit memory management").** This was the question of the set, and it is decided so. Without implicit scoped arenas, writing ordinary functional `List.map`/`Map.add` code on a heap-free target (or with shared structural tails on a hosted target where single-owner `free` cannot share tail pointers across two lists!) would require threading `&arena` through every helper function; with implicit scoped arenas, persistent structural sharing works automatically in O(1) bulk-freed scoped regions.
2. **Enter `rule.placement.inline-caller-frame-lifting` explicitly**, connecting set 123/137's `inline` definitions to stack-frame lifetime lifting (`special-attributes-and-types.md` lines 151–209).
3. **Enter zero new terms or diagnostics**, reusing `term.region`, `term.region.stack`, `term.region.arena`, `term.region.sram`, `term.region.flash`, `term.expression.definition.inline`, and set 222's hosted-native single-owner heap contract.

**The alternative, not chosen.** Require explicit `Arena` parameters whenever a persistent collection or escaping value needs arena placement (removing `rule.placement.implicit-scoped-arena` under Invariant 8): zero hidden arena instantiation, so every arena allocation budget is visible in source code (with single-owner dynamic values on hosted targets handled by set 222's `Owner`-scoped heap).

**Left to later sets.**

- None; closes the general value-placement and `inline` lifting contract across `ch.representation`.

**Found in the chapters, not resolved.**

- **`memory-regions.md` line 105** states *"Allocation can be explicit through `Arena.fromArray` and `Arena.alloc &arena`, or inferred through escape analysis"*, and **`special-attributes-and-types.md` line 209** calls this *"Level 1 (Implicit) memory management"*, without stating a standalone normative `SHALL` rule for implicit scoped arena instantiation and release.

:::add{key=rule.placement.general-four-point-lattice kind=rule parent=sec.representation.regions keyword=SHALL binds=term.party.implementation
       subject=term.value outcome=term.region}
The implementation SHALL place every [value][term.value] (`array`, `string`, `ref`, record, union, [lazy value][term.lazy-value], [closure][term.closure], and collection node) by compile-time escape analysis without source lifetime annotations according to the four-point lifetime lattice: [Stack][term.region.stack] for scope-bounded values, [Arena][term.region.arena] for region-bounded values, [Sram][term.region.sram] (mutable) or [Flash][term.region.flash] (immutable) for program-lifetime values, and hosted-native single-owner heap (or host garbage collection on [JSIR][term.setting.compilation.target.jsir]) for dynamic-extent values.
:::

:::add{key=rule.placement.inline-caller-frame-lifting kind=rule parent=sec.representation.regions keyword=SHALL binds=term.party.implementation
       subject=term.expression.definition.inline outcome=term.region.stack}
Where an [inline definition][term.expression.definition.inline] is expanded transparently at a call site, the implementation SHALL place scope-bounded [Stack][term.region.stack] allocations created inside its body in the caller's stack frame so any [view][term.view] or [string][term.type.static.string] returned over that storage remains within the caller's lifetime without heap allocation.
:::

:::add{key=rule.placement.implicit-scoped-arena kind=rule parent=sec.representation.regions keyword=SHALL binds=term.party.implementation
       subject=term.region.arena}
Where compile-time escape analysis classifies a persistent collection (`List`, `Map`, or `Set`) or other region-bounded [value][term.value] without an explicit `Arena` argument as region-bounded, the implementation SHALL automatically instantiate an implicit scoped [Arena region][term.region.arena] at the enclosing region boundary and reclaim it in bulk when that region exits.
:::
