---
key: spine-0217
title: Spine 217: mutable capture in closures and closure escape lattice
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-15:** Option 1 — allow closures to capture `let mutable` variables directly by reference to their shared storage cell, governed by the four-point escape lattice (`Stack` / `Arena` / `Sram`–`Flash` / heap-or-`CLEF7027`), matching `closure-representation.md` §2.2 & §3.3. The project owner's words: `"1"`. The alternative considered was forbidding `let mutable` capture in closures (like F# `FS0407`) and requiring `ref<'T>` or a mutable record field. Sets 40, 46, and 167 are updated the same day. The other calls in this set are proposals in their wording.

This set closes the deferred item in set 40 (*"A function that uses a mutable variable from around it"*), set 46 (*"Where the storage of a mutable variable has to last as long as a function that uses it. With regions."*), and set 167 (*"Four-point escape / lifetime lattice for closures"*).

In `closure-representation.md` §§2.1–2.3, §3.3, and §6.4, every capturing [function expression][term.expression.function] compiles to a **flat closure** (a code reference paired with one flat environment holding its captures, never a linked environment chain and never containing null fields), placed by compile-time escape analysis along a **four-point lifetime lattice**:
1. **Scope-bounded** → [Stack][term.region.stack]
2. **Region-bounded** → [Arena][term.region.arena] / enclosing [memory region][term.region]
3. **Program-lifetime** (constructed once, held to program end, never freed) → [Sram][term.region.sram] (mutable environment) or [Flash][term.region.flash] (immutable environment)
4. **Dynamic** (unknown extent) → heap where the target provides one, or a compile-time lifetime error (`diag.region.escapes-lifetime`, `CLEF7027`) on heap-free targets (never a silent heap allocation).

For capture modes (`closure-representation.md` §2.2), immutable bindings are captured **by value** (retaining their established value or shared deferred identity without forcing the initializer, per set 29 and set 46), and [ref cells][term.mutable-storage.ref-cell] are captured by copying the cell reference (sharing the underlying `{ mutable contents: 'T }` cell, per set 207).

Clef follows `closure-representation.md` §2.2 (and set 46 line 49), diverging from F#'s `FS0407` restriction: a closure may capture a `let mutable` variable directly by reference to its shared storage cell, governed by the four-point lifetime lattice so a dynamic escape on a heap-free target is rejected at compile time with `CLEF7027`.

```
closure (flat (fn, env) pair; no linked chain; no null capture)
├─ immutable binding capture      by value (preserves shared deferred identity without forcing)
├─ ref<'T> capture                copies cell reference (closures share mutable contents)
├─ let mutable x capture          allowed by reference to shared storage cell; lifetime checked by escape lattice (decided 2026-12-15)
└─ four-point escape / lifetime lattice (compile-time coeffect; no source lifetime syntax)
   ├─ scope-bounded               Stack
   ├─ region-bounded              Arena / enclosing region
   ├─ program-lifetime            Sram (mutable env) or Flash (immutable env)
   └─ dynamic (unknown extent)    heap if target provides one; compile-time CLEF7027 on heap-free targets
```

Where each entry comes from: `closure-representation.md` §§2.1–2.3, §3.3, §4, and §6.4; sets 29, 36, 40, 46, 55, 167, and 207.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| How is a capturing function represented? | As a flat closure `(fn, env)` with one flat environment block and no null capture fields (or host closure preserving identical observable capture semantics on `--target jsir`) | `term.closure`, `rule.closure.flat-and-non-null` |
| How are immutable bindings and `ref` cells captured? | Immutable bindings are captured by value without forcing deferred initializers (preserving shared call-by-need identity); `ref<'T>` cells preserve shared cell identity | `rule.closure.immutable-and-ref-capture` |
| May a closure capture a `let mutable` variable directly? | Yes: by reference to its shared storage cell so every closure over `x` observes the same changing storage, subject to lifetime containment (`CLEF7027` on escape) (decided 2026-12-15) | `rule.closure.mutable-capture` |
| Where is a closure's environment (and any captured mutable cell) placed? | Compile-time four-point escape lattice: `Stack` (scope-bounded), `Arena`/region (region-bounded), `Sram`/`Flash` (program-lifetime), or heap on targets that provide one — refusing dynamic escape on heap-free targets (`CLEF7027`) | `rule.closure.escape-lattice` |

**In a program.**

| Written | Outcome |
|---|---|
| `let mutable n = 0 in let inc () = n <- n + 1 in inc (); n` | `1` (scope-bounded; stack storage cell shared with non-escaping `inc`) |
| `let mk () = let mutable n = 0 in fun () -> n <- n + 1; n` on heap-free MCU | refused (`CLEF7027`): dynamic escape on a heap-free target |
| `let mk () = let mutable n = 0 in fun () -> n <- n + 1; n` on hosted/JSIR target | accepted (each call to `mk ()` returns a counter sharing its cell) |
| `let mk () = let n = ref 0 in fun () -> n := !n + 1; !n` on hosted/JSIR | accepted (`ref` cell captured, shares mutable `contents`) |
| `let x = expensive () in let f () = x in ...` | `expensive ()` is NOT forced when `f` is constructed; shared across calls |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| A function expression that captures no free bindings needs no environment and compiles as a direct function | `term.closure` and `closure-representation.md` §3.1 |
| Two closures capturing the same `let mutable x` observe each other's writes and obey set 40's `rule.mutable-storage.reads-same-value` | `rule.closure.mutable-capture` and set 40 |
| On `--target jsir`, the host closure realizes the environment with host GC placement, while still preserving shared mutable capture and non-forcing deferred immutable capture | `closure-representation.md` §6.4 |

**Four calls I made.**

1. **Allow `let mutable` capture by reference to the shared storage cell, governed by the four-point escape lattice (`closure-representation.md` §2.2 & §3.3).** Confirmed 2026-12-15. Clef already has compile-time escape/region analysis (unlike F#/.NET, where `FS0407` existed largely because IL stack locals cannot be captured without compiler heap-boxing); allowing scope-bounded and region-bounded mutable capture lets local helper closures mutate a local accumulator with zero allocation, while still refusing dynamic escape on heap-free targets (`CLEF7027`).
2. **Reuse `diag.region.escapes-lifetime` (`CLEF7027`, set 167) for dynamic closure / captured-storage escape on heap-free targets** rather than minting a duplicate lifetime diagnostic.
3. **Preserve call-by-need sharing on immutable capture (`rule.closure.immutable-and-ref-capture`)** so forming a closure over an unevaluated `let y = e` never silently forces `e` or duplicates its evaluation (`closure-representation.md` §2.2 & §4).
4. **Keep `FnPtr<'F>` (set 172) and callable aggregate slots as representation details** rather than re-specifying FFI function pointers here.

**The alternative, not chosen.** Forbid capturing `let mutable` variables inside any closure at compile time (like F# `FS0407`), requiring authors to opt into shared mutable state explicitly via `ref<'T>` (set 207) or a mutable record field (set 55).

**Left to later sets.**

- None; closes the closure items left by sets 40, 46, and 167.

**Found in the chapters, not resolved.**

- **`closure-representation.md` §2.2 vs F# `FS0407`:** `closure-representation.md` explicitly allows capturing `let mutable` bindings by `memref<1xT>` view, whereas standard F# forbids capturing `let mutable` variables in closures (`FS0407`).

:::add{key=sec.representation.closures kind=section parent=ch.representation after=sec.representation.durability}
# Closures, capture modes, and escape lattice
Flat closure representation, capture semantics for immutable and mutable bindings, and compile-time lifetime placement.
:::

:::add{key=term.closure kind=term parent=sec.representation.closures forms="closure,closures,flat closure"}
# closure
A [function expression][term.expression.function] value that captures one or more bindings from its enclosing lexical scopes, represented as a flat `(fn, env)` pair carrying its code reference and a single flat environment block (never a linked chain of environments).
:::

:::add{key=rule.closure.flat-and-non-null kind=rule parent=sec.representation.closures keyword=SHALL binds=term.party.implementation
       subject=term.closure}
The implementation SHALL represent every capturing [closure][term.closure] with a single flat environment whose capture fields are all initialized at construction with no null captures (or, on `--target jsir`, as a host function value preserving identical observable capture and initialization semantics).
:::

:::add{key=rule.closure.immutable-and-ref-capture kind=rule parent=sec.representation.closures keyword=SHALL binds=term.party.implementation
       subject=term.closure}
When a [closure][term.closure] captures an immutable binding or a [ref cell][term.mutable-storage.ref-cell], the implementation SHALL capture the immutable binding's established [value][term.value] or shared deferred computation by value without forcing an un-[demanded][term.demand] initializer, and preserve the shared cell identity of the ref cell.
:::

:::add{key=rule.closure.mutable-capture kind=rule parent=sec.representation.closures keyword=SHALL binds=term.party.implementation
       subject=term.mutable-storage.variable}
When a [closure][term.closure] captures a [mutable variable][term.mutable-storage.variable], the implementation SHALL capture it by reference to its shared storage cell so that every closure and enclosing-scope access over that binding observes the same changing storage, subject to lifetime containment.
:::

:::add{key=rule.closure.escape-lattice kind=rule parent=sec.representation.closures keyword="SHALL NOT" binds=term.party.program
       subject=term.closure raises=diag.region.escapes-lifetime}
A program SHALL NOT let a [closure][term.closure] environment or a captured [mutable variable][term.mutable-storage.variable] storage cell escape with dynamic extent on a target that provides no heap; the implementation places every closure environment according to the compile-time four-point escape lattice ([Stack][term.region.stack] for scope-bounded, [Arena][term.region.arena]/region for region-bounded, [Sram][term.region.sram]/[Flash][term.region.flash] for program-lifetime, or heap where the target provides one).
:::
