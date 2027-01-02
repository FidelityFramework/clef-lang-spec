---
title: "Reactive Signals"
weight: 420
category: Semantics
status: normative
---

This chapter specifies the **surface API** and its **desugaring**. The underlying reactive semantics are specified in [Observable Computation](observable-computation.md) and [Incremental Computation](incremental-computation.md).

## 1. Overview

Reactive Signals connects the application core to native renderers and WebView or JavaScript front ends.

> *Informative.* [Ranvier](https://ranvier-org.github.io/Ranvier/) and [Ranvier.View](https://ranvier-org.github.io/Ranvier.View/) provide reference examples of writable signals, demand-driven memos, effects, batches, dynamic read dependencies, scoped cleanup and views.

The following constructs desugar to `Observable<'T>` and `Incremental<'T>`.

- `Signal<'T>` is a settable reactive source, the graph's input leaf.
- `Memo<'T>` is a derived, cached, cutoff-bearing value, an `Incremental<'T>`.
- `Effect` is a side-effecting computation that re-runs on change, a demanded sink on the graph.

1. **Reactive callbacks are flat closures.** A `Memo` or `Effect` body is an ordinary closure that may capture signals and local state ([Closure Representation](closure-representation.md)). Captures describe its environment; tracked reads determine its reactive dependencies. These sets are not generally identical.
2. **The reactive plan is compiler-visible in the [Program Hypergraph](program-hypergraph.md).** Read and effect analysis determines static dependencies and the operations that select dynamic dependencies. Target lowering specializes proven static structure and realizes the remaining state and dynamic graph instances. No mandatory global `CurrentTracking` mechanism or generic runtime signal table is prescribed.

## 2. Mapping to the Intrinsics

| | Signals surface | Desugars to | Semantics specified in |
|---|---|---|---|
| | `Signal<'T>` (settable cell) | Settable source leaf: `set` emits invalidation (Observable side); `get` registers a dependency (Incremental side) | [Observable](observable-computation.md) / [Incremental](incremental-computation.md) |
| | `Memo<'T>` | `Incremental<'T>` node; tracked reads establish dependencies; cutoff from `'T : equality` | [Incremental Computation](incremental-computation.md) |
| | `Effect` | Always-demanded `Incremental` sink (an observer that performs effects) | [Incremental §6.3](incremental-computation.md) |
| | `Batch` | Stabilization-boundary control (coalesce to one stabilization) | [Incremental §6.2](incremental-computation.md) |
| | `Store<'T>` | Per-field signals (sugar over `Signal`) | this chapter |
| | Automatic dependency tracking | Read/effect analysis over the typed graph, including closure environments and called computations | [§8](#8-dependency-tracking-by-reads-and-effects) |

Because both ends are intrinsic, a `Signal` driving a `Memo` can lower directly through the shared reactive plan without a mandatory separate library bridge ([Incremental + Observable](incremental-computation.md#incremental--observable)). The selected target still realizes the dependency notifications and runtime state the program requires.

## 3. Signal: Settable Reactive Source

A `Signal<'T>` is a settable cell at the root of a reactive graph. Reading it inside a reactive scope creates a dependency; writing it pushes an invalidation to dependents.

```clef
type Signal<'T>

val create : 'T -> Signal<'T>
val get    : Signal<'T> -> 'T            // within a reactive scope, registers a dependency
val set    : Signal<'T> -> 'T -> unit    // emits invalidation to dependents if changed
val update : Signal<'T> -> ('T -> 'T) -> unit
```

**Desugaring.** A `Signal<'T>` is a settable source leaf. `set` performs an `Observable`-style emission (invalidation) to the dependent `Incremental` nodes; a tracked read within a `Memo`/`Effect` computation establishes a dependency represented by the PHG's reactive plan. Capturing a signal handle without reading it does not establish that dependency. Change detection on `set` uses the same `'T : equality` cutoff as `Incremental`.

**Read API.** A property access (e.g. `.Value` or `.current`) and the corresponding function call denote the same tracked read. Property access adds no runtime cost. Either form registers a dependency in a reactive scope.

```clef
let count = Signal.create 0
let name  = Signal.create "World"
```

## 4. Memo: Derived Cached Value

A `Memo<'T>` is a derived value that recomputes when its dependencies change and caches otherwise. It **is** an `Incremental<'T>`.

```clef
type Memo<'T>

val create : (unit -> 'T) -> Memo<'T>    // flat closure; tracked reads establish dependencies
val get    : Memo<'T> -> 'T               // demand
  
```

**Desugaring.** `Memo.create f` constructs an `Incremental<'T>` node whose recompute function is the flat closure `f`. The compiler analyzes tracked reads, including those reached through helper calls and captured aggregates, to represent dependencies (applicative when fixed, monadic when selected by runtime values, see [Incremental §4.1](incremental-computation.md)). Lexical captures alone do not determine the active read set. Cutoff is structural equality on `'T`, or an `[<IncrementalCutoff>]` predicate.

A runtime may choose to represent a source and its derived computations with a single node type, distinguishing them only by mutability of the write handle. A source node accepts writes; a computed node does not.

```clef
let doubled = Memo.create (fun () -> Signal.get count * 2)   // captures `count`
  
```

## 5. Effect: Reactive Side Effect

An `Effect` runs when its tracked dependencies change. It is a demanded `Incremental` sink whose output is a side effect rather than a value.

```clef
type Effect

val create            : (unit -> unit) -> Effect
val createWithCleanup : (unit -> (unit -> unit)) -> Effect   // returns a cleanup closure
val detach            : Effect -> unit    // detaches the effect from its reactive graph
```

**Desugaring.** `Effect.create f` registers `f` (a flat closure) as an always-demanded sink. Its tracked signal/memo reads determine dependencies. The effect runs initially, then re-runs when its dependencies change under the stabilization discipline. `createWithCleanup` returns a cleanup closure that runs before each re-execution and on detachment. An effect's `unit` result is not a value cutoff that permits suppressing its required side effects.

**Lifetime.** The enclosing actor or region bounds the effect's lifetime. Scope teardown shall detach every remaining registered effect and run its cleanup handlers. Prospero performs this teardown on actor retirement. `detach` permits earlier teardown. Native captured storage follows the region lifetime. On JavaScript targets, compiler-generated teardown at scope boundaries shall preserve deterministic logical cleanup of host-managed storage. `onCleanup` registers cleanup callbacks independently of effect re-execution.

Reclamation of a removed child scope shall satisfy the lifetime ordering obligations in [Memory Regions](memory-regions.md#lifetime-constraints). Allocation in an actor-lifetime arena does not establish early reclamation.

```clef
let logger = eager (
    Effect.create (fun () ->
        let c = Signal.get count          // captures `count`
        Console.writeln (sprintf "Count: %d" c)))
```

The reached eager binding activates registration even if the handle is not
otherwise used. An ordinary unused binding of the same expression would remain
deferred; becoming an always-demanded sink follows registration, not merely the
presence of `Effect.create` inside an unevaluated expression.

## 6. Batch: Stabilization Control

```clef
val run : (unit -> unit) -> unit
```

`Batch.run f` groups writes under the stabilization boundary specified in [Incremental §6.2](incremental-computation.md). Writes mark affected computations stale, while the batch defers the ordinary effect flush until it completes. The flush sees the final values of the contained writes. A memo read within the batch can be brought current using the writes so far. Its value reflects the state at the point of the read. An adapter to another reactive system shall account for any explicit early flush that system admits.

```clef
Batch.run (fun () ->
    Signal.set firstName "John"
    Signal.set lastName  "Doe")          // effects run once, after both writes
  
```

## 7. Store: Nested Reactive State

A `Store<'T>` is a single mutable record with independently observable fields. Updating one field triggers re-evaluation only of selectors that read that field.

Each field desugars to a `Signal<'T>`. A selector that reads `state.field` establishes a reactive dependency on that field. A change to the field invalidates only selectors that depend on it.

```clef
type Store<'T>

val create    : 'T -> Store<'T>
val state     : Store<'T> -> 'T
val setState  : Store<'T> -> ('T -> 'T) -> unit
val subscribe : Store<'T> -> (unit -> unit) -> (unit -> unit)   // returns an unsubscribe closure
  
```

`create` builds the store and its per-field signal structure. `state` returns the current value. `setState` applies a transformation and emits invalidation to the dependent selectors of any changed field, with change detection via `'T : equality` cutoff. `subscribe` registers an effect and returns an unsubscribe closure. Invoking the closure or releasing the owning region detaches the effect.

A selector reads a single field through `state` and establishes a reactive dependency on that field alone. The selector desugars to an `Effect` backed by a `Signal` read. A record update via `setState` invalidates only the selectors that read the changed field, not all selectors on the store. This is sugar over `Signal` and `Effect`. It introduces no mechanism beyond them.

## 8. Dependency Tracking by Reads and Effects

Capture analysis supplies environment and lifetime information; dependency analysis additionally examines tracked reads and effects:

- A closure may capture a signal only to install a later callback, capture an aggregate containing several signals, or call a helper that performs tracked reads. Captures and active read dependencies SHALL NOT be equated without establishing that relationship.
- **Applicative tracking** of a proven fixed set of read dependencies yields static edges. Analysis includes the relevant behavior of called computations and access through captured values.
- **Dynamic tracking** represents dependencies selected by runtime values, including conditional reads and runtime-selected sources. The PHG carries the plan for selection and graph construction; its runtime instances carry the active dependencies, cached values and ownership state required by that plan ([Incremental §4.1](incremental-computation.md)). Static specialization can remove this state only where its absence preserves behavior.

The dependency plan SHALL account for every observation needed to justify memo reuse; capture layout alone establishes neither purity nor the immutability of referenced storage. A supported dynamic realization SHALL preserve the required active-dependency behavior. Unsupported cases SHALL be diagnosed rather than silently treated as fixed dependencies.

For example, a view can select which of two values to display:

```clef
let showFirst = Signal.create true
let first = Signal.create "left"
let second = Signal.create "right"

let selected = Memo.create (fun () ->
    if Signal.get showFirst then Signal.get first
    else Signal.get second)
```

When `selected` is demanded with `showFirst` true, its active reads include `showFirst` and `first`. After `showFirst` changes and `selected` recomputes, its active reads include `showFirst` and `second`. A later change to `first` alone does not invalidate that active result. Clef's PHG records the plan for choosing dependencies; runtime instances represent choices that cannot be settled statically.

Fusion, cutoff reasoning and target-specific lowering shall preserve distinct runtime instances where required. The model requires no global tracking context, managed native heap or separate reactive engine.

**Dependency reconciliation.** A realization may match reads against a node's existing sources and reconcile only changes. After successful recomputation with the same dependencies, it may retain the existing edges. The computation can still allocate. An incomplete recomputation shall not publish a partially collected dependency set as a valid cache. Failure and cleanup follow the admitted native protocol in [Error Handling](error-handling.md).

## 9. UI Scaffolding: Front End ↔ Core

A shared view description can have browser and native realizations. The renderer and its [integration contract](/docs/design/user-interfaces/#ownership-and-execution) determine how changes reach the UI.

- **Native renderer.** Flat closures lower through the native target pathway (the LLVM pathway off the portable middle end, see [Closure Representation §6.3](closure-representation.md) and [Backend Lowering §4.2](backend-lowering-architecture.md)) to region-allocated closure records plus a function address. Signal writes drive view bindings through the `Incremental` stabilization model. Logical updates and frame presentation have distinct boundaries.
- **Browser / JavaScript and WebAssembly front ends.** The Clef-to-JSIR pathway realizes flat closures as JavaScript closures, while the 32-bit WebAssembly (`wasm32`) target compiles pure Clef reactive front ends directly into browser or WebView linear memory. Sharing a view model or observable behavior with another compilation path requires an explicit integration contract.
- **Native view integration.** A native view can connect to a platform renderer through its native interface, with no application JavaScript required by the Clef signal model. Its event delivery, UI-thread affinity, rendering and resource lifetime follow the selected view and platform contracts.
- **Core ↔ front-end transport.** State crossing the native-core/WebView boundary is carried by BAREWire and can update a local signal mirror. Encoding alone does not give the two sides one synchronous stabilization boundary. Ordering, resynchronization and failure behavior belong to the transport/application contract.

A UI graph's state changes and view operations shall respect its scheduler and platform thread affinity. Actor messages or queued dispatch can deliver work from concurrent components. Each graph stabilizes independently across process, window or transport boundaries. A binding promising correspondence across realizations shall account for change detection, batch visibility, effect ordering, cleanup, asynchronous delivery and failure.

EXAMPLE. Clef uses structural equality for the default incremental cutoff. A target UI adapter accounts for each target's equality policy and value representation when determining which changes are suppressed and when effects run. A JavaScript promise completion can arrive later than the corresponding native completion. The agreed observations and boundary timing determine consistency across targets.

## 10. Example: Counter Application

In this example, a pure domain transition updates the model and signals carry changes to the front end.

```clef
type Model = { count: int; name: string }
type Msg = Increment | Decrement | SetName of string
```

A pure transition produces a new model:

```clef
let update (model: Model) (msg: Msg) =
    match msg with
    | Increment -> { model with count = model.count + 1 }
    | Decrement -> { model with count = model.count - 1 }
    | SetName n -> { model with name = n }
```

Signal updates follow the domain transition:

```clef
Batch.run (fun () ->
    Signal.set countSignal resultModel.count
    Signal.set nameSignal resultModel.name)
```

An effect reads signals and produces output, re-running on any change:

```clef
let logger = eager (
    Effect.create (fun () ->
        let c = Signal.get countSignal
        let n = Signal.get nameSignal
        Console.writeln (sprintf "Count: %d, Name: %s" c n)))
```

Registration is activated by the eager binding. A batch that changes either observed projection can trigger the effect after the grouped writes; an update with no observed change need not run it. Domain transitions drive reactive signals, and signals drive updates to the subscribed front end (native, WebView, CLI, or TUI).

## 11. Normative Requirements

1. **Surface, not engine**: `Signal`, `Memo`, `Effect`, `Batch`, and `Store` SHALL desugar to `Observable<'T>` / `Incremental<'T>`; their reactive semantics SHALL be those specified in the corresponding intrinsic chapters.
2. **Closures**: Reactive callbacks SHALL be flat closures. The compiler SHALL NOT require `FnPtr` for any reactive callback, and SHALL NOT restrict effects/memos to top-level functions.
3. **Read-based tracking**: The PHG reactive plan SHALL be derived from tracked reads and effect analysis, including relevant closure environments and called computations. Lexical capture identity alone SHALL NOT establish dependency completeness. Static specialization and supported dynamic realization SHALL preserve those dependencies; no mandatory global tracking context or generic runtime signal table is prescribed.
4. **Memo is Incremental**: `Memo.create` SHALL construct an `Incremental<'T>` node, with cutoff from `'T : equality` or an `[<IncrementalCutoff>]` predicate.
5. **Signal set is invalidation**: `Signal.set` SHALL emit an invalidation to dependents per the Observable/Incremental model, subject to change detection.
6. **Batching**: `Batch.run` SHALL coalesce contained writes into a single ordinary effect-flush boundary. A memo demanded within the batch SHALL reflect the writes visible at that read.
7. **Automatic scoped cleanup**. The enclosing actor or region bounds effect and subscription lifetimes. At scope exit the runtime or compiler-generated JSIR teardown shall detach every registered effect and run its cleanup handlers independently of garbage collection or finalization. `detach` permits earlier teardown.
8. **Target parity**: The `Signal`/`Memo`/`Effect` surface SHALL compile to both the native target (the LLVM target pathway) and the JavaScript target (the JSIR target pathway) from the same source, with reactive callbacks lowering to region-allocated closures and JavaScript closures respectively. LLVM and JSIR are peer target pathways off the portable middle end (as is CIRCT for FPGA); the middle end commits to no target, and each pathway realizes the flat closure through its own mechanism.

Invalidation and flush scheduling under items 5 and 6 do not
override Incremental's demand gate: undemanded stale memos do not recompute,
whereas a registered `Effect` is an explicitly demanded sink. Observable delivery
retains every required emission unless an explicit operator changes that
contract; a batched incremental invalidation is not permission to drop events.
Ordinary bindings and arguments remain [lazy by default](expressions.md#default-demand-and-sharing);
constructing a deferred expression containing an effect registration does not
itself activate the registration. Activation, delivery, cache validation and
scheduling shall each be represented and checked at their own boundary.

**NOTE 1** A three-level propagation scheme marks direct observers of a changed source as *dirty* and their downstream observers as *check*. A node marked *check* stops propagation from an unchanged output. A depth counter can defer the ordinary effect flush to the end of the outermost batch.

**NOTE 2** Invalidating all affected nodes before compacting each affected source's observer list in one pass reduces the observer work from O(nodes × external observers) to O(external observers).
