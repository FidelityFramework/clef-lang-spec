---
title: "Observable Computation"
weight: 410
category: Semantics
status: normative
---

## 1. Overview

`Observable<'T>` is an intrinsic type for producer-driven observation. The [Program Hypergraph](program-hypergraph.md) shall preserve the subscription and delivery plan through lowering. Active subscriptions, observer closures and dynamically created sources retain their owned state under specialization and fusion.

`Observable<'T>` specifies producer-driven delivery within the independent
activation, delivery and reuse contracts also listed in
[Incremental Computation §1](incremental-computation.md):

| Property | Observable&lt;'T&gt; | Lazy&lt;'T&gt; | Incremental&lt;'T&gt; |
|---|---|---|---|
| Activation / demand | Producer/subscription contract; `unit -> Observable<'T>` defers connection | First force | Demand registration; stale nodes recompute at stabilization |
| Delivery once active | Producer pushes each emission | Force returns the shared result | Demanded consumers observe a validated cached result |
| Intrinsic result cache | None | Once, retained indefinitely | Retained until dependency validation requires recomputation |
| Dependency invalidation | No implicit dependency cache | None | Conservative staleness propagates to dependents |
| Change suppression | Explicit operator only | No recomputation after first force | Cutoff suppresses only the unchanged output's propagation |
| Work guarantee | Preserve every required emission | Preserve single computation and sharing | Selective work; no fixed graph-size or execution-time bound |

Clef's [lazy-by-default evaluation](expressions.md#default-demand-and-sharing)
applies to ordinary bindings and arguments. These intrinsic contracts refine
activation, delivery and cache behavior independently. Push delivery does not
force an otherwise undemanded producer expression or activate a deferred `unit -> 'T` source.
Cutoff can reduce recomputation; it does not establish a fixed work or time
bound for an arbitrary graph.

An `Observable<'T>` is **opaque**. The producer determines when values arrive. The compiler shall preserve each emission unless an explicit operator changes delivery (§5). The intrinsic defines no cache, dependency graph or cutoff.

### 1.1 Relationship to Incremental

`Observable<'T>` supplies producer-driven delivery. [`Incremental<'T>`](incremental-computation.md) propagates invalidation from changed inputs and gates cache validation and recomputation on demand.

```fsharp
// An event source (push) driving a cached derivation (demand)
let sensorEvents : Observable<Reading> = sensorStream
let fused        : Incremental<Decision> =
    incremental {
        let! r = sensorEvents          // subscription becomes an invalidation edge
        return decide r
    }
```

A compiler may [fuse the subscription](incremental-computation.md#113-incremental--observable) into an incremental node's invalidation trigger without a separate bridge. Fusion shall preserve required event delivery and effects. Marking a cache stale does not authorize discarding emissions. Neither fusion nor cutoff establishes a fixed work or time bound.

In [Reactive Signals](reactive-signals.md), a `Signal` is a settable source, a `Memo` is an `Incremental` and an `Effect` is a demanded sink.

### 1.2 Relationship to Continuations

An observer is a continuation. Subscription installs the consumer's continuation with the producer. Each emission invokes the continuation. The registered observer is a [flat closure](closure-representation.md) whose captured environment holds the resumed consumer state. `Observable<'T>`, `MailboxProcessor<'Msg>` and `Incremental<'T>` share the same [delimited-continuation model](/docs/design/concurrency/delimited-continuations/#integration-across-the-framework).

### 1.3 Relationship to Actors

The table relates observation to the Olivier/Prospero actor model. The correspondence imposes no one-to-one mapping at run time.

| Observable Concept | Actor Concept |
|---|---|
| Producer / source | Event source within an actor, or an actor emitting messages |
| Observer (registered continuation) | Local continuation; receive handler when delivered across actors |
| Subscription | Local registration; supervised link where actor integration requires it |
| Emission | Local continuation dispatch; message send across admitted actor boundaries |
| Subscription lifetime | Bounded by its owner; may end before that owner retires |
| Unsubscribe / teardown | Logical registration removal, followed by safe resource reclamation |

An owner may contain many sources and subscriptions without an actor or mailbox per observer. Non-actor ownership is also admitted. Owner retirement releases remaining subscriptions, but an individual subscription may end earlier. Logical unsubscribe is distinct from reclaiming closure storage or shared captured resources; native regions and JavaScript-managed storage realize that lifetime differently (§3.2).

Local delivery follows §4.2. Actor message admission adds a delivery boundary; it does not itself establish a shared synchronous clock or distributed incremental stabilization. Cross-actor ordering and failure handling require an explicit protocol.

### 1.4 Rationale for Intrinsic Status

The intrinsic contract permits the compiler to perform the following operations.

1. Place native observer storage in an inferred or explicit owning region.
2. Fuse an observable into an `Incremental<'T>` invalidation trigger when event and effect semantics are preserved.
3. Lower emission as flat-closure dispatch on native targets, or target-appropriate closure dispatch elsewhere.
4. Track subscription lifetime so logical unsubscribe does not depend on finalization or garbage collection.

## 2. Type Definition

### 2.1 Core Type

```fsharp
type Observable<'T> = intrinsic
```

`Observable<'T>` imposes no `equality` constraint. It performs no implicit comparison or cutoff. Duplicate suppression requires an explicit [operator](#5-operators).

### 2.2 Hardware Targeting

`Observable<'T>` carries no hardware-target measure or static emission schedule. Event sources lower at the CPU or event boundary. Accelerator computation requires fusion into an `Incremental<'T>` that carries the target measure and bounded schedule ([§7](#7-target-specific-lowering)).

### 2.3 NativeType Representation

```fsharp
type NativeType =
    // ...
    | TObservable of elementType: NativeType
```

## 3. Node Structure

### 3.1 Logical Fields

Each `Observable<'T>` node in the PHG describes the following logical roles. These are a compile-time plan, not a complete enumeration of every active runtime registration or a fixed runtime struct. Dynamic source instances and subscription changes require corresponding runtime state, represented by the selected target.

| Field | Type | Semantics |
|-------|------|-----------|
| `source` | producer reference | The origin of emissions (event source, upstream operator, or actor) |
| `observers` | continuation list | Registered observer closures, invoked on each emission |

An observable node carries no `value`, `stale`, `height` or `cutoff` field. The intrinsic has no result cache, dependency graph or cutoff (§1).

### 3.2 Arena Allocation

A subscription owner bounds the observer's logical lifetime. Under [Memory Regions](memory-regions.md), native closure storage shall outlive every permitted invocation. Registration shall end no later than release.

- **Level 1 (inferred):** An observer that escapes the `subscribe` call requires storage beyond that call frame; inference determines an admissible owning region.
- **Level 2 (bounded)**. The enclosing actor or other owner bounds the inferred placement of a subscription.
- **Level 3 (explicit)**. The declaration specifies the native subscription's region.

On JavaScript targets, closures may reside in host-managed storage. Logical unsubscribe and owned resource cleanup remain deterministic and do not wait for host garbage collection. On native targets, removing a subscription does not imply that an individual allocation can immediately be reclaimed from a longer-lived bump arena.

Physical reclamation shall account for pending invocations and shared captured resources, including when subscription changes or retirement occur during an active emission.

### 3.3 Memory Layout on CPU Target

The following CPU layout illustrates the source reference and a flat list of `N` observer closures. Dynamic registration, safe removal and active delivery require additional bookkeeping:

```
Observable<T>
┌──────────────────────────────────────────────────────────────────┐
│ source_ptr: ptr         (1 platform word)                       │
├──────────────────────────────────────────────────────────────────┤
│ observer_count: i32     (4 bytes)                               │
├──────────────────────────────────────────────────────────────────┤
│ observer_ptrs: ptr[N]   (N platform words; flat closures)       │
└──────────────────────────────────────────────────────────────────┘
```

A `ptr` here is the platform word: `sizeof(ptr)` is 4 bytes on thumbv8m/M33 and 8 bytes on x86-64. So a source reference plus `N` observer pointers occupy `(N + 1)` platform words plus the 4-byte count. Each observer pointer references a flat closure (function pointer plus captured environment) laid out per [Closure Representation](closure-representation.md).

## 4. Subscription and Emission

### 4.1 Subscription

`subscribe` installs an observer continuation with the producer and returns a subscription handle. The [owner](/docs/design/user-interfaces/#ownership-and-execution) bounds its lifetime (§3.2).

```fsharp
val subscribe : ('T -> unit) -> Observable<'T> -> Subscription
```

The observer (`'T -> unit`) is the consumer's continuation. The returned `Subscription` is an owner-scoped handle; its release unsubscribes the observer deterministically, with remaining handles released when the owner retires. This language-level lifetime contract does not require a .NET `IDisposable` interface. Physical reclamation follows §3.2.

### 4.2 Emission

On emission, the producer invokes each registered observer continuation with the emitted value, in subscription order:

1. The source produces a value `v : 'T`.
2. For each active observer `k`, the producer applies `k v`.
3. Delivery is **unbounded**: every active observer receives every emission. There is no implicit cutoff and no implicit coalescing.

Emission is synchronous by default — the producer's clock determines timing. Asynchronous and buffered delivery disciplines, where required, are properties of the producer or of an explicit operator (§5), not of the bare intrinsic.

### 4.3 Activation, Fan-Out and Cancellation

Activation, producer sharing and recipient topology are independent contracts.
A cold source defers activation; this does not determine whether its eventual
emissions have one recipient or many. Multiple subscriptions do not by themselves
specify multiple producer instances: instance creation and sharing follow the
source's activation contract (§1, §8.2).

The delivery in §4.2 is **broadcast**: one emission reaches every active observer.
This delivery fan-out is distinct from starting separate computations for those
observers. Unicast or work-sharing composition SHALL specify single-consumer
admission or recipient selection explicitly. Routing an input to one destination
does not permit dropping deliveries to active observers of that destination's
observable output. Preserving every required emission does not imply infinite
buffer capacity; buffering and backpressure belong to the delivery contract.

Cancelling an observation or releasing a subscription withdraws that consumer's
participation. It SHALL NOT, solely for that reason, cancel work still required
by other consumers. Shared-work cancellation SHALL follow the owner's demand and
lifetime contract, including whether withdrawal of the final demand requests
cancellation. An externally owned hot producer need not stop when a subscriber
leaves. Pending invocations and shared captures remain subject to §3.2 even
after logical unsubscribe.

## 5. Operators

Observables compose through combinators that transform emissions. Each operator composes the **coeffects** of its inputs (the same coeffect algebra used for async and incremental analysis; see [§9](#9-coeffect-model)):

```
source @ R₁ ⊢ Observable<'A>     f @ R₂ ⊢ 'A -> 'B
─────────────────────────────────────────────────
map f source @ R₁ ⊔ R₂ ⊢ Observable<'B>
```

The push-side analogue of incremental cutoff is an explicit operator, `distinctUntilChanged`, which suppresses an emission when it equals the previous one:

```fsharp
val distinctUntilChanged : Observable<'T> -> Observable<'T>   // requires 'T : equality
 
```

`distinctUntilChanged` suppresses *emission* when its output is unchanged. Incremental cutoff suppresses change propagation along the unchanged node's path; a dependent with another changed input may still need recomputation. Cutoff is intrinsic to `Incremental<'T>`; duplicate suppression is optional for `Observable<'T>` (the default observable delivers every emission).

### 5.1 Join Contracts

An operator that starts independent work or joins inputs composes their existing
activation, delivery, dependency and ownership contracts. Merely constructing
the composition does not activate cold inputs; activation follows demand and
the selected start contract. Independent work may execute concurrently where
dependencies and coeffects permit. Composition adds no implicit observable
replay. Each such operator SHALL specify:

1. **Membership and correlation:** which input instances, emissions or work
   invocations belong together, and when membership closes. A finite join over
   an ongoing source needs an explicit grouping or completion boundary; source
   quiescence alone is not completion.
2. **Result selection:** which inputs permit an output, how failures are
   reported, and whether remaining work is still required. Pairing successive
   emissions, combining latest values and awaiting all members are different
   contracts. Result order and reduction order SHALL follow the selected
   contract, not accidentally depend on completion order.
3. **Ownership and cancellation:** which work the operator owns and which shared
   work it merely observes. Withdrawing an input observation follows §4.3.
   Cancelling a waiter does not revoke another consumer's demand or necessarily
   cancel the group; cancellation of the group requires its own authority.
4. **Completion and draining:** selecting a result or requesting cancellation
   does not discharge outstanding owned work. Before reporting the owning scope
   drained or reclaiming its resources, the owner SHALL account for every
   admitted invocation and join its execution, cancellation callbacks and
   cleanup. Early result delivery MAY precede draining only while a live owner
   retains those obligations. Failure reporting SHALL account for cleanup
   failures; cancellation SHALL NOT silently erase them.
5. **Acceptance:** late or duplicate completions SHALL NOT publish into a
   retired group or another invocation. Where a group promises one terminal
   outcome, selection SHALL consume its completion authority at most once.
   Observing a retained result again does not repeat that completion or authorize
   duplicating a consumable resource.
6. **Delivery discipline:** buffering, capacity, backpressure and any admitted
   asynchronous delivery SHALL preserve the operator's required emissions and
   ordering. A join SHALL NOT infer permission to coalesce events from incremental
   cutoff or from the absence of demand for a different consumer.

When a join needs an incremental input's current value, a validated cached value
can satisfy that dependency. The join SHALL NOT require an unchanged input to
recompute merely to signal readiness. Reuse still requires validation of all
relevant dependencies under
[Incremental Computation §6.1](incremental-computation.md#61-algorithm).
This does not satisfy an operator explicitly waiting for a future emission or
change. For example, a current-value join may combine a reused input with a
recomputed input once both are validated for the required dependency context.

These rules refine composition rather than prescribe new source syntax or a
generic task carrier. Existing direct subscriptions retain §4.2 delivery.
The operator contract and its PHG realization shall specify selection and lifetime behavior for each join. These obligations require no additional source annotations. No particular join operator is prescribed.

## 6. SemanticKind in the PHG

```fsharp
type SemanticKind =
    // ...
    | ObservableExpr of
        sourceNodeId: NodeId *
        observerEdges: ObserverEdge list

and ObserverEdge = {
    ObservableNodeId: NodeId      // the producer
    ObserverNodeId: NodeId        // the registered continuation (Lambda node)
}
```

The PHG node references the producer and observer-registration plan. Repeated or conditional execution can realize multiple instances or different active registrations. When an `ObservableExpr` feeds an `IncrementalExpr`, fusion (§7) can realize the corresponding `ObserverEdge` as an incremental invalidation edge where delivery and effect semantics are preserved.

## 7. Target-Specific Lowering

### 7.1 CPU Target

The CPU pathway is one of several backend pathways, alongside CIRCT/FPGA and
JSIR. Baker establishes the subscription, delivery order, observer ownership and
callable storage plan. Alex witnesses the admitted iteration, loads and calls
through its Elements, Patterns and Witnesses at the current Huet-zipper
occurrence, using portable `scf`, `memref` and `func` operations.

For composition under §5.1, CCS preserves the chosen operator contract and Baker
settles its correlation, result selection and ownership obligations in that
plan. Target lowering shall preserve these obligations through draining. Baker's nanopass fan-out and fold-in do not introduce an observable operator.

Each actual observer is the distinct function value and environment specified
by [Closure Representation §6.3](closure-representation.md#63-middle-end-encoding-and-lowering).
The call supplies the actual environment first when one is required, followed by
the emission argument under the settled signature. A capture-free observer needs
no dummy environment. A stored callback requires admitted storage for both
components and their identities; an untyped `!closure` value or function address
inside the environment is not a substitute.

The portable indirect call uses `func.call_indirect`. Backend conversion realizes the call and its storage under the target contract, including LLVM pointer calls, CIRCT circuits and JSIR closure objects. The settled graph, admitted witness and transformed artifact shall preserve source delivery and effects.

### 7.2 Fusion into Incremental (Accelerator Path)

An `Observable<'T>` has no standalone NPU or GPU lowering. When an observable feeds an `Incremental<'T>`, fusion can realize the subscription as an invalidation trigger, subject to preservation of event delivery and effects. The incremental node's lowering (CPU inline, AIE tile activation, or HSA dispatch, per [Incremental Computation §8](incremental-computation.md)) then carries the computation schedule. Neither fusion nor cutoff alone supplies a fixed resource or execution-time bound.

## 8. Interaction with Other Intrinsics

### 8.1 Observable + Incremental

The canonical composition (§1.1, §7.2): an event source drives a cached derived computation; subscription can fuse into invalidation while preserving required event delivery. See [Incremental + Observable](incremental-computation.md#incremental--observable).

<a id="82-observable--cold-frosty"></a>
<a id="observable--cold"></a>

### 8.2 Observable + Deferred Start

A `unit -> Observable<'T>` represents a deferred subscription: the producer is not connected and no observer is registered until the function is invoked. This expresses a reactive source whose side effects (opening a device, joining a stream) are withheld until demand arrives.

### 8.3 Observable + BAREWire

Emissions delivered to an observer on a different hardware target or address space use BAREWire descriptors for zero-copy transport. The observer edge's element type drives descriptor generation, exactly as dependency edges do for cross-target incremental nodes.

### 8.4 Observable + Lifetime Inference

An observer closure can outlive the `subscribe` call frame because it is invoked on later emissions. Lifetime inference shall assign storage and ownership that cover those invocations. Logical unsubscribe is deterministic. Target-specific physical reclamation follows §3.2.

## 9. Coeffect Model

Subscription and operators participate in the standard coeffect algebra. The recompute-free observer of an observable carries:

| Coeffect | Description |
|---|---|
| Read | Read capability on the producer/source |
| Capture | Capture capability on the observer's environment (subscription-scoped) |
| Thread | Thread/affinity constraint of the delivery context |

Operators compose coeffects as in §5. These are resolved by the standard coeffect resolution pipeline specified in [Inference Procedures](inference-procedures.md).

## 10. Inference Levels

`Observable<'T>` supports explicit, bounded and inferred subscriptions.

### 10.1 Level 3: Explicit

```fsharp
let sub = eager (source |> subscribe (fun reading -> handle reading))
// `sub` release (scope exit / actor retirement) unsubscribes
 
```

The reached eager binding activates subscription. An ordinary unused binding
of the subscription expression remains deferred; its syntax alone does not
install an observer.

### 10.2 Level 2: Bounded

An explicit reactive derivation permits the compiler to infer subscription placement and lifetime and to fuse a consuming `Incremental<'T>` where event and effect semantics permit.

### 10.3 Level 1: Inferred

The compiler recognizes that an actor emits on each receive and exposes its output as an `Observable<'T>`, inferring the subscription and delivery edges from the actor's structure.

## 11. What Disappears

The following operations are compiler responsibilities.

| Library Construct | Compiler Equivalent |
|---|---|
| `IObservable<'T>` / `IObserver<'T>` interfaces | Intrinsic type; emission is flat-closure dispatch |
| `Subject` producer state | Intrinsic source and subscription plan; retained current state belongs to the Signal/Incremental surface |
| `IDisposable` / manual `Dispose` on subscriptions | Region-scoped `Subscription`; deterministic unsubscribe |
| `ObserveOn` / `SubscribeOn` scheduling | Thread coeffect on the delivery context |
| Manual bridge from events to derived state | Fusion of `Observable<'T>` into `Incremental<'T>` |

## 12. Normative Requirements

1. **Intrinsic Status**: `Observable<'T>` SHALL be a compiler-known intrinsic type, not a library type.
2. **No Equality Constraint**: `Observable<'T>` SHALL NOT require `'T : equality`. Emission comparison SHALL occur only via an explicit operator (e.g. `distinctUntilChanged`).
3. **Broadcast Delivery**: Every active observer SHALL receive every emission of its observable source. The compiler SHALL NOT assume emissions may be dropped or coalesced absent an explicit operator. Explicit routing SHALL preserve delivery to active observers of each resulting observable output (§4.3).
4. **Target-Appropriate Storage**: Native observer closures SHALL reside in inferred or explicit owning regions, without requiring a GC-managed heap. JavaScript lowering MAY use host-managed closure storage; logical lifetime requirements SHALL remain the same.
5. **Deterministic Unsubscribe**: A subscription's lifetime SHALL be bounded by its owner, with deterministic release; no finalizer or GC SHALL be required to unsubscribe. Physical reclamation SHALL account for permitted pending invocations and resource ownership.
6. **Fusion Availability**: An `Observable<'T>` feeding an `Incremental<'T>` SHALL admit fusion into the incremental node's invalidation trigger without a mandatory separately allocated bridge. Fusion SHALL preserve required event delivery and effects; it SHALL NOT authorize implicit event dropping or coalescing.
7. **Opacity**: The compiler SHALL treat an observable as opaque for scheduling purposes and SHALL NOT elide or reorder emissions.
8. **Independent Participation**: Activation, producer sharing and delivery topology SHALL follow their respective contracts. Withdrawal of one consumer SHALL preserve other consumers' demand and pending resource obligations (§4.3).
9. **Join Preservation**: Operators that start independent work or join inputs SHALL specify and preserve the contracts in §5.1, including result selection, completion authority and ownership through draining.

## References

- Haynes, H. (2026). [*Coexponential Exploration in the Clef Programming Language*](https://arxiv.org/abs/2610.12911), §4.4 — activation and delivery as separate contracts, retained observer environments, and the distinction between a reusable subscription and each invocation's single-use completion right.
- Elliott, C., & Hudak, P. (1997). Functional Reactive Animation. *ICFP '97*.
- Elliott, C. (2009). Push-Pull Functional Reactive Programming. *Haskell Symposium '09*.
- Meijer, E. (2012). Your Mouse Is a Database. *Communications of the ACM, 55(5)*.
- Hagino, T. (1987). A Categorical Programming Language. PhD thesis, University of Edinburgh. *(codata / final coalgebras)*
- Tofte, M., & Talpin, J.-P. (1997). Region-Based Memory Management. *Information and Computation*.
- Syme, D. (2006). Leveraging .NET Meta-programming Components from F#. *ML Workshop '06*.
