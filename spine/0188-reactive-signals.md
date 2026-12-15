---
key: spine-0188
title: Spine 188: Reactive module (Reactive.Signal, Memo, Effect, Batch, Store)
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** Reactive Signals belong in the core language specification (Option 1), qualified under a **`Reactive`** module (`Reactive.Signal<'T>`, `Reactive.Memo<'T>`, `Reactive.Effect`, `Reactive.Batch`, and `Reactive.Store<'T>`). The project owner's words: `"1. Under a Reactive module"`. The alternative considered was leaving Reactive Signals strictly in a library. The other calls in this set are proposals in their wording.

A direct follow-up to sets 149 (`Incremental<'T>`), 178 (`Dsp.Signal`), and 179 (`Observable<'T>`). Now that both `Incremental<'T>` and `Observable<'T>` are decided compiler-known core language types — and set 178 qualified DSP sampled signals as `Dsp.Signal`, while this decision places reactive UI/state signals under **`Reactive`** — `reactive-signals.md` specifies a developer-facing **Reactive Signals surface** (`Reactive.Signal<'T>`, `Reactive.Memo<'T>`, `Reactive.Effect`, `Reactive.Batch`, and `Reactive.Store<'T>`) as a **thin desugaring layer** over `Observable<'T>` and `Incremental<'T>`, not a separate reactive engine:
- `Reactive.Signal<'T>` is a settable reactive source (`create`, `get`, `set`, `update`), emitting invalidations on `set` (with `'T : equality` cutoff) and registering read dependencies on `get`.
- `Reactive.Memo<'T>` is an `Incremental<'T>` derived cached value (`create`, `get`).
- `Reactive.Effect` is an always-demanded reactive sink (`create`, `createWithCleanup`, `detach`) activated when reached (e.g. `eager`), with automatic scoped cleanup on enclosing region/actor exit (zero GC/finalizers).
- `Reactive.Batch.run` coalesces contained writes into a single ordinary effect-flush boundary.
- `Reactive.Store<'T>` is sugar over per-field `Reactive.Signal`s so updating one field only invalidates selectors reading that field.
- Callbacks are ordinary flat closures (never requiring `FnPtr`), dependencies are tracked by compiler read/effect analysis (supporting both static applicative and dynamic conditional reads), and the same source compiles identically across native LLVM and JSIR targets.

```
reactive stack in Clef
├─ core primitives (already decided)
│  ├─ Incremental<'T>         demand-driven cached DAG with 'T : equality cutoff       (set 149)
│  └─ Observable<'T>          producer-driven push stream + Subscription               (set 179)
└─ Reactive module surface    Reactive.Signal<'T>, Reactive.Memo<'T>, Reactive.Effect,
                              Reactive.Batch, Reactive.Store<'T>
   ├─ compiler-recognized surface in core under Reactive (read tracking + auto teardown) (decided)
   └─ or library-only surface (core language stops at Incremental<'T> & Observable<'T>)  (not chosen)
```

Where each entry comes from: the decision; `reactive-signals.md` §§1–11; sets 6, 149, 167, 178, and 179.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What are `Reactive.Signal<'T>`, `Reactive.Memo<'T>`, `Reactive.Effect`, `Reactive.Batch`, and `Reactive.Store<'T>`? | A thin compiler-recognized reactive surface under the `Reactive` module desugaring directly to `Observable<'T>` and `Incremental<'T>` (not a separate runtime engine) (decided) | `term.reactive-signal`, `term.reactive-memo`, `term.reactive-effect`, `rule.reactive-signals.desugar-surface` |
| How are dependencies tracked inside `Reactive.Memo` and `Reactive.Effect` closures? | By read and effect analysis over flat closures (including called helpers and dynamic branches), never by equating lexical capture with active read dependencies and never requiring `FnPtr` | `rule.reactive-signals.read-tracking-and-closures` |
| What does `Reactive.Batch.run` do? | Coalesces contained signal writes into a single ordinary effect-flush boundary while letting any memo demanded inside the batch observe writes made so far | `rule.reactive-signals.batch-coalescing` |
| How are `Reactive.Effect` and `Reactive.Store` subscriptions cleaned up? | Automatically detached and cleaned up on enclosing scope, region, or actor exit with zero GC or finalizers (`detach` is only for manual early teardown) | `rule.reactive-signals.scoped-cleanup` |
| Does the same Reactive Signals source target both native LLVM and JSIR? | Yes: flat closures lower to region-allocated closures on native targets and JavaScript closures on JSIR with identical reactive semantics | `rule.reactive-signals.target-parity` |

**In a program.**

```clef
let count = Reactive.Signal.create 0
let doubled = Reactive.Memo.create (fun () -> Reactive.Signal.get count * 2)

let logger = eager (
    Reactive.Effect.create (fun () ->
        let d = Reactive.Memo.get doubled
        Console.writeln $"doubled={d}"))

do Reactive.Batch.run (fun () ->
    Reactive.Signal.set count 1
    Reactive.Signal.set count 2)   // logger runs once, seeing 4
```

| Written | Outcome |
|---|---|
| `Reactive.Signal.set count 2` when `count` is already `2` | cutoff suppresses invalidation (`'T : equality`) |
| `Reactive.Memo.create (fun () -> if Reactive.Signal.get cond then Reactive.Signal.get a else Reactive.Signal.get b)` | dynamic read tracking: when `cond` is `true`, changing `b` does not invalidate the memo |
| `let unused = Reactive.Effect.create f` (not reached / not `eager`) | remains deferred under Clef's lazy-by-default demand (does not activate until reached) |
| exiting the scope or retiring the actor owning `logger` | compiler/runtime detaches `logger` and runs any cleanup closure automatically |
| `Reactive.Store.create { Name = "Ada"; Score = 10 }` updating `Score` | invalidates only selectors reading `Score`, not selectors reading `Name` |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `Reactive.Signal<'T>` and `Dsp.Signal<...>` occupy distinct qualified modules (`Reactive` vs `Dsp`) with zero root-scope name collision | this decision and set 178 |
| `Reactive.Memo<'T>` inherits `Incremental<'T>`'s `'T : equality` cutoff and non-comparability | set 149 and `rule.reactive-signals.desugar-surface` |
| No mandatory process-global `CurrentTracking` context or managed heap is prescribed | `rule.reactive-signals.read-tracking-and-closures` |

**Four calls I made.**

1. **Keep Reactive Signals in the core language specification under the `Reactive` module (`Reactive.Signal`, `Reactive.Memo`, `Reactive.Effect`, `Reactive.Batch`, `Reactive.Store`).** This was the question of the set, and it is decided so. Keeping it in core gives compiler-driven read/effect dependency analysis (eliminating runtime tracking stacks for static graphs) and compiler-generated scoped teardown on both LLVM and JSIR, while qualifying under `Reactive` keeps the top-level prelude uncluttered.
2. **Enter three core terms (`term.reactive-signal`, `term.reactive-memo`, `term.reactive-effect`)** under `sec.expressions.lazy` right after `term.subscription` (set 179), treating `Reactive.Batch` and `Reactive.Store` as operations/sugar over them.
3. **Preserve Clef's lazy-by-default activation rule** (`reactive-signals.md` lines 108–111 & 244–246): constructing an unused `Reactive.Effect.create` binding does not register the effect until demanded or marked `eager`.
4. **No new diagnostic needed** (unsupported dynamic tracking diagnostics are not assigned `CCS` codes in `reactive-signals.md`).

**The alternative, not chosen.** Keep `Signal<'T>`, `Memo<'T>`, `Effect`, `Batch`, and `Store<'T>` strictly in libraries (withdrawing this set under Invariant 8), keeping the core language surface minimal with `Incremental<'T>` (set 149) and `Observable<'T>` (set 179) as the sole reactive primitives.

**Left to later sets.**

- Custom cutoff predicate syntax (`[<IncrementalCutoff>]`) on `Reactive.Memo` / `Incremental`.
- `onCleanup` helper registration outside `Reactive.Effect.createWithCleanup`.

**Found in the chapters, not resolved.**

- **`reactive-signals.md` §11 requires compiler read/effect analysis and compiler-generated scoped teardown on JSIR,** which is why the chapter treats the surface as compiler-visible rather than a pure user library.
- **`reactive-signals.md` writes bare `Signal`, `Memo`, `Effect`, `Batch`, and `Store`,** whereas the 2026-12-14 decision qualifies the entire surface under the `Reactive` module (`Reactive.Signal`, etc.).
- **`reactive-signals.md` line 55 mentions `.Value` or `.current` as optional zero-cost read syntax** beside `Signal.get`, without picking one canonical property name.

:::add{key=term.reactive-signal kind=term parent=sec.expressions.lazy after=term.subscription forms="reactive signal,reactive signals,Reactive.Signal"}
# reactive signal
A settable reactive source `Reactive.Signal<'T>` under the `Reactive` module, desugaring to an [observable][term.observable-value] invalidation emitter on `set` (with equality cutoff) and a tracked read dependency on `get`.
:::

:::add{key=term.reactive-memo kind=term parent=sec.expressions.lazy after=term.reactive-signal forms="reactive memo,Reactive.Memo"}
# reactive memo
A derived cached reactive computation `Reactive.Memo<'T>` under the `Reactive` module, desugaring to an [incremental value][term.incremental-value] driven by tracked reads.
:::

:::add{key=term.reactive-effect kind=term parent=sec.expressions.lazy after=term.reactive-memo forms="reactive effect,Reactive.Effect"}
# reactive effect
An always-demanded reactive sink `Reactive.Effect` under the `Reactive` module, desugaring to a demanded [incremental][term.incremental-value] observer that re-runs side effects when its tracked dependencies change.
:::

:::add{key=rule.reactive-signals.desugar-surface kind=rule parent=sec.expressions.lazy keyword=SHALL binds=term.party.implementation
       subject=term.reactive-signal outcome=term.type.definition}
The implementation SHALL supply `Reactive.Signal<'T>`, `Reactive.Memo<'T>`, `Reactive.Effect`, `Reactive.Batch`, and `Reactive.Store<'T>` under the `Reactive` module as a surface layer desugaring directly to [observable values][term.observable-value] and [incremental values][term.incremental-value], with `Reactive.Store<'T>` desugaring to per-field [reactive signals][term.reactive-signal].
:::

:::add{key=rule.reactive-signals.read-tracking-and-closures kind=rule parent=sec.expressions.lazy keyword=SHALL binds=term.party.implementation
       subject=term.reactive-memo}
The implementation SHALL accept ordinary flat closures for [reactive memos][term.reactive-memo] and [reactive effects][term.reactive-effect] (never requiring `FnPtr`) and derive their reactive dependency plan from tracked reads and effect analysis rather than equating lexical captures with active dependencies.
:::

:::add{key=rule.reactive-signals.batch-coalescing kind=rule parent=sec.expressions.lazy keyword=SHALL binds=term.party.implementation
       subject=term.reactive-signal}
Where signal writes execute inside `Reactive.Batch.run`, the implementation SHALL coalesce contained invalidations into a single ordinary [reactive effect][term.reactive-effect] flush at batch completion while allowing any [reactive memo][term.reactive-memo] demanded inside the batch to observe writes made so far.
:::

:::add{key=rule.reactive-signals.scoped-cleanup kind=rule parent=sec.expressions.lazy keyword=SHALL binds=term.party.implementation
       subject=term.reactive-effect}
When the enclosing scope, [memory region][term.region], or actor owning a registered [reactive effect][term.reactive-effect] or `Reactive.Store` [subscription][term.subscription] exits or retires, the implementation SHALL automatically detach the registration and run its cleanup handlers without relying on garbage collection or finalizers.
:::

:::add{key=rule.reactive-signals.target-parity kind=rule parent=sec.expressions.lazy keyword=SHALL binds=term.party.implementation
       subject=term.reactive-signal}
The implementation SHALL compile the [reactive signal][term.reactive-signal], [reactive memo][term.reactive-memo], and [reactive effect][term.reactive-effect] surface identically from the same source across native targets and the [JSIR compilation target][term.setting.compilation.target.jsir].
:::
