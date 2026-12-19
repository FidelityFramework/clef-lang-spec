---
title: "Clause 9: Representation and regions"
weight: 90
category: Representation
status: normative
description: "Memory regions, lifetimes, arenas, borrowing, and physical layout contracts."
aliases:
  - /spec/draft/memory-regions/
  - /spec/draft/scheduler-contract/
  - /spec/draft/prospero-supervision/
  - /spec/draft/dcont-representation/
  - /spec/draft/synchronous-rpc-liveness/
  - /spec/draft/ffi-boundary/
  - /spec/draft/barewire-representation/
  - /spec/draft/javascript-boundary/
  - /spec/draft/atomic-operations/
  - /spec/draft/platform-predicates/
  - /spec/draft/platform-bindings/
  - /spec/draft/modular-blob-storage/
  - /spec/draft/namespace-storage/
  - /spec/draft/credential-authority/
  - /spec/draft/closure-representation/
  - /spec/draft/ntu-types/
  - /spec/draft/ntu-dimensional-architecture/
  - /spec/draft/fractional-permissions/
  - /spec/draft/negative-and-fractional-types/
---

<a id="ch.representation"></a>
# Clause 9: Representation and regions

> Live specification rendered from `spine/` (242 entries, latest Set 0240) · [Compiler Contract Matrix](https://forge.spkez.dev/FidelityFramework/clef-lang-spec/src/branch/main/matrix/09-representation.md) · [Diagnostics Catalog](diagnostics-catalog.md)

Memory regions, lifetimes, arenas, borrowing, and physical layout contracts.

**Contents**

- [9.1 Memory regions and arenas](#sec.representation.regions) — Where values live, lifetime containment, target reachability, and arena allocation.
- [9.2 Actors, synchronous RPC, and the scheduler contract](#sec.representation.concurrency) — Actor turn atomicity, Ariel scheduler conformance invariants, and static wait classification of synchronous inter-actor calls.
- [9.3 Foreign boundaries and BAREWire interchange](#sec.representation.boundaries) — Opaque foreign handles, boundary null confinement, zero-copy buffer proof obligations, and untagged binary interchange.
- [9.4 JavaScript Substrate profile and host boundaries](#sec.representation.js-boundary) — `JsValue`, `JsRef`/`ReadOnlyJsRef`, schema narrowing, boundary grade isolation, three-state absence, and host exception interception on the JSIR target.
- [9.5 Borrowing references](#sec.representation.borrowing) — Forming `byref`, `inref`, and `outref` references, non-escape, and aliasing exclusion.
- [9.6 Atomic operations and memory ordering](#sec.representation.atomics) — Hardware atomic operations on `byref<'T>` storage cells, five memory orderings, and explicit memory fences.
- [9.7 Platform predicates and static MMIO access](#sec.representation.platform-predicates) — Compile-time platform predicates, typed quotations, capability separation, and grant-verified `Peripheral` MMIO bindings.
- [9.8 Platform bindings and system intrinsics](#sec.representation.platform-bindings) — Layer 1 `Sys` intrinsics, backend-independent binding libraries, and owned nullable foreign return contracts.
- [9.9 Freestanding durability, blob storage, and namespace ledger](#sec.representation.durability) — The Freestanding Substrate durability coeffect, Modular Blob Storage (`MBS`), and ledger-backed Namespace Storage (`NSS`).
- [9.10 Closures, capture modes, and escape lattice](#sec.representation.closures) — Flat closure representation, capture semantics for immutable and mutable bindings, and compile-time lifetime placement.
- [9.11 Native Type Universe (NTU) and platform dimensions](#sec.representation.ntu) — The multi-dimensional compile-time type substrate, platform-declared width dimensions, alignment qualifiers, and coeffect preservation through lowering.
- [9.12 Fractional permissions and execution lanes](#sec.representation.fractional-permissions) — Compile-time rational ownership shares across `and!` splits and three-lane (`DCont`, `Tensor`, `Inet`) execution classification.
- [9.13 Negative and fractional types](#sec.representation.negative-fractional) — Optional compact-closed linear duals (`Neg<'A>` and `Frac<'A>`), strict multiplicity checking, and static cancellation.

<a id="sec.representation.regions"></a>
## 9.1 Memory regions and arenas

Where values live, lifetime containment, target reachability, and arena allocation.

<a id="term.region"></a>
### 9.1.1 memory region

**[9.1.1/1]** A compile-time storage classification (`Stack`, `Arena`, `Peripheral`, `Sram`, or `Flash`) governing allocation strategy, access semantics, and lifetime without source lifetime annotations.

<a id="rule.region.lifetime-containment"></a>
> **[9.1.1/2]** [`CLEF7027`](diagnostics-catalog.md#CLEF7027) A program SHALL NOT let a [view](07-expressions.md#term.view), reference, or value outlive the [memory region](#term.region) that backs its storage, or use it outside that region's extent. *(Set 0167)*
> *Diagnostic `CLEF7027` (`diag.region.escapes-lifetime`):* A view, reference, or storage handle outlives the memory region that backs it.

<a id="rule.region.target-reachability"></a>
> **[9.1.1/3]** [`CLEF7028`](diagnostics-catalog.md#CLEF7028) A program SHALL NOT use a [memory region](#term.region) construct (such as [Arena](#term.region.arena) or [Peripheral](#term.region.peripheral)) that is not provided by the selected target. *(Set 0167)*
> *Diagnostic `CLEF7028` (`diag.region.unavailable-on-target`):* A program uses a memory region construct that the selected target does not provide.

<a id="rule.memory.deterministic-region-lifecycle"></a>
**[9.1.1/4]** On native [compilation targets](01-program-structure.md#term.setting.compilation.target), the implementation SHALL reclaim [Stack](#term.region.stack) storage automatically when its defining lexical scope exits, reclaim [Arena](#term.region.arena) allocations in bulk on arena reset or enclosing region exit, and instantiate [Sram](#term.region.sram) and [Flash](#term.region.flash) program-lifetime storage once without freeing it during program execution. *(Set 0222)*

<a id="rule.memory.hosted-dynamic-owner-drop"></a>
**[9.1.1/5]** On hosted native [compilation targets](01-program-structure.md#term.setting.compilation.target) that provide a heap allocator, the implementation SHALL allocate genuinely dynamic values under single static ownership (exclusive [fractional permission](#term.fractional-permission) `1`, with zero garbage collection and zero reference counting) and emit deterministic single-`free` reclamation at the unique owner's exit (allowing structured read-only sharing across `and!` joins under fractional permission splitting and recombination; host garbage-collected placement applies only on [JSIR](01-program-structure.md#term.setting.compilation.target.jsir)). *(Set 0222)*

<a id="rule.memory.no-dynamic-on-heap-free"></a>
> **[9.1.1/6]** [`CLEF7027`](diagnostics-catalog.md#CLEF7027) On native [compilation targets](01-program-structure.md#term.setting.compilation.target) that provide no heap allocator, a program SHALL NOT require dynamic-extent allocation beyond [Stack](#term.region.stack), [Arena](#term.region.arena), and [Sram](#term.region.sram)/[Flash](#term.region.flash) storage. *(Set 0222)*
> *Diagnostic `CLEF7027` (`diag.region.escapes-lifetime`):* A view, reference, or storage handle outlives the memory region that backs it.

<a id="term.region.stack"></a>
### 9.1.2 Stack

**[9.1.2/1]** The [memory region](#term.region) for thread-local automatic storage whose lifetime is bounded by its lexical scope. *(kind of [memory region](#term.region))*

<a id="term.region.arena"></a>
### 9.1.3 Arena

**[9.1.3/1]** The [memory region](#term.region) for O(1) bump-allocated bulk storage reclaimed together at arena reset or scope exit. *(kind of [memory region](#term.region))*

<a id="rule.arena.supplied"></a>
**[9.1.3/2]** On targets supporting the [Arena region](#term.region.arena), the implementation SHALL supply `Arena.fromArray`, `Arena.alloc`, `Arena.allocFill`, `Arena.allocInit`, `Arena.remaining`, and `Arena.reset`. *(Set 0167)*

<a id="rule.arena.backing-alignment"></a>
> **[9.1.3/3]** [`CLEF7026`](diagnostics-catalog.md#CLEF7026) A program SHALL NOT pass an external backing array to `Arena.fromArray` whose alignment is smaller than the alignment required by the [Arena region](#term.region.arena)'s allocations. *(Set 0167)*
> *Diagnostic `CLEF7026` (`diag.CCS8534`):* `Arena.fromArray` wraps an external backing array whose alignment cannot satisfy the arena's required allocation alignment.

<a id="rule.arena.alloc-zero-inhabited"></a>
> **[9.1.3/4]** [`CLEF7025`](diagnostics-catalog.md#CLEF7025) A program SHALL NOT call `Arena.alloc` for an element [static type](06-types.md#term.type.static) that is not zero-inhabited. *(Set 0167)*
> *Diagnostic `CLEF7025` (`diag.CCS8530`):* Zero-initialization is requested for a type that is not zero-inhabited (`ZeroInhabited` does not hold).

<a id="rule.arena.alloc-aligned"></a>
**[9.1.3/5]** On targets supporting the [Arena region](#term.region.arena), the implementation SHALL supply `Arena.allocAligned : byref<Arena> -> int -> int -> View<'T>`, enforcing positive power-of-two byte alignment, `ZeroInhabited('T)` (as for `Arena.alloc`), and contributing the requested alignment to the arena's required backing alignment. *(Set 0223)*

<a id="rule.arena.reset-invalidates-views"></a>
> **[9.1.3/6]** [`CLEF7027`](diagnostics-catalog.md#CLEF7027) A program SHALL NOT read from or write through a [view](07-expressions.md#term.view) or borrowed reference allocated from an [Arena region](#term.region.arena) after an `Arena.reset` call has reclaimed that arena's prior allocations. *(Set 0223)*
> *Diagnostic `CLEF7027` (`diag.region.escapes-lifetime`):* A view, reference, or storage handle outlives the memory region that backs it.

<a id="rule.arena.try-alloc-supplied"></a>
**[9.1.3/7]** On targets supporting the [Arena region](#term.region.arena), the implementation SHALL also supply total fallible allocation operations `Arena.tryAlloc`, `Arena.tryAllocFill`, `Arena.tryAllocInit`, and `Arena.tryAllocAligned` returning `Option<View<'T>>`, yielding `None` without advancing `Position` when remaining capacity is insufficient while still checking `ZeroInhabited('T)` and backing alignment statically. *(Set 0223)*

<a id="rule.placement.implicit-scoped-arena"></a>
**[9.1.3/8]** Where compile-time escape analysis classifies a persistent collection (`List`, `Map`, or `Set`) or other region-bounded [value](07-expressions.md#term.value) without an explicit `Arena` argument as region-bounded, the implementation SHALL automatically instantiate an implicit scoped [Arena region](#term.region.arena) at the enclosing region boundary and reclaim it in bulk when that region exits. *(Set 0225)*

<a id="term.region.peripheral"></a>
### 9.1.4 Peripheral

**[9.1.4/1]** The [memory region](#term.region) for non-cacheable volatile memory-mapped I/O accessed through declared device handles. *(kind of [memory region](#term.region))*

<a id="term.region.sram"></a>
### 9.1.5 Sram

**[9.1.5/1]** The [memory region](#term.region) for cacheable general-purpose RAM and mutable program-lifetime static storage. *(kind of [memory region](#term.region))*

<a id="term.region.flash"></a>
### 9.1.6 Flash

**[9.1.6/1]** The [memory region](#term.region) for read-only program memory holding immutable program-lifetime values and tables. *(kind of [memory region](#term.region))*

<a id="rule.region.flash-read-only"></a>
> **[9.1.6/2]** [`CLEF4029`](diagnostics-catalog.md#CLEF4029) A program SHALL NOT write to storage placed in the [Flash region](#term.region.flash). *(Set 0167)*

<a id="term.arena-floor"></a>
### 9.1.7 arena floor

**[9.1.7/1]** The reserved offset-`0` read-only sentinel size of an [Arena region](#term.region.arena) hosting collection nodes (`List`, `Map`, or `Set`), equal to the largest hosted sentinel image size, or `0` when the arena hosts no such collection type.

<a id="rule.arena.floor-sentinel"></a>
**[9.1.7/2]** The implementation SHALL initialize an [Arena region](#term.region.arena)'s `Position` at its [arena floor](#term.arena-floor), protect the offset-`0` sentinel slot below the floor with read-only [access kind](07-expressions.md#term.access-kind), ensure no allocation returns an offset below the floor, and make `Arena.reset` restore `Position` to the arena floor rather than `0`. *(Set 0223)*

### 9.1.8 Rules

<a id="rule.memory.hosted-dynamic-ownership-recombined"></a>
> **[9.1.8/1]** [`CLEF7012`](diagnostics-catalog.md#CLEF7012) On hosted native [compilation targets](01-program-structure.md#term.setting.compilation.target), a program SHALL NOT allow a dynamic-extent owned heap allocation to leak or retain an un-recombined alias or split [fractional permission](#term.fractional-permission) such that exclusive ownership (`1`) cannot be statically established at owner exit for deterministic single-`free` reclamation. *(Set 0222)*

<a id="rule.arena.alloc-capacity-required"></a>
**[9.1.8/2]** The implementation SHALL supply `Arena.alloc`, `Arena.allocFill`, `Arena.allocInit`, and `Arena.allocAligned` as [partial](07-expressions.md#term.partial) operations whose non-negative count (`n >= 0`), positive power-of-two alignment (for `allocAligned`), and remaining-capacity (`alignUp(Position, align) + bytes <= Capacity`) [obligations](03-operation-placement.md#term.obligation) are enforced as [required proofs](03-operation-placement.md#term.enforcement.static.required), emitting no runtime exception. *(Set 0223)*

<a id="rule.placement.general-four-point-lattice"></a>
**[9.1.8/3]** The implementation SHALL place every [value](07-expressions.md#term.value) (`array`, `string`, `ref`, record, union, [lazy value](07-expressions.md#term.lazy-value), [closure](#term.closure), and collection node) by compile-time escape analysis without source lifetime annotations according to the four-point lifetime lattice: [Stack](#term.region.stack) for scope-bounded values, [Arena](#term.region.arena) for region-bounded values, [Sram](#term.region.sram) (mutable) or [Flash](#term.region.flash) (immutable) for program-lifetime values, and hosted-native single-owner heap (or host garbage collection on [JSIR](01-program-structure.md#term.setting.compilation.target.jsir)) for dynamic-extent values. *(Set 0225)*

<a id="rule.placement.inline-caller-frame-lifting"></a>
**[9.1.8/4]** Where an [inline definition](07-expressions.md#term.expression.definition.inline) is expanded transparently at a call site, the implementation SHALL place scope-bounded [Stack](#term.region.stack) allocations created inside its body in the caller's stack frame so any [view](07-expressions.md#term.view) or [string](06-types.md#term.type.static.string) returned over that storage remains within the caller's lifetime without heap allocation. *(Set 0225)*

<a id="sec.representation.concurrency"></a>
## 9.2 Actors, synchronous RPC, and the scheduler contract

Actor turn atomicity, Ariel scheduler conformance invariants, and static wait classification of synchronous inter-actor calls.

<a id="term.actor"></a>
### 9.2.1 actor

**[9.2.1/1]** An isolated concurrent entity with a mailbox and private state that communicates by message passing and executes one [actor turn](#term.actor.turn) at a time.

<a id="rule.rpc.operations-supplied"></a>
**[9.2.1/2]** The implementation SHALL supply in [scope](07-expressions.md#term.scope) `Actor.tell` (`<!`), `Actor.receive`, `Actor.postAndReply`, `Actor.postAndReplyContract`, `Actor.postAndReplyWithPriority`, `Actor.postAndReplySupervised`, and `Actor.tryPostAndReplyOwned` (returning unconsumed linear requests in `RpcOwnedFault<'Req>`), while rejecting retired `[<RpcPriority>]` and `[<SupervisedRpc>]` attributes (`CCS0040`). *(Set 0228)*

<a id="rule.rpc.dependent-reply-contracts"></a>
**[9.2.1/3]** For `Actor.postAndReplyContract` (and erased `require`/`ensure` contracts on synchronous RPC calls), the implementation SHALL require the caller to prove the request predicate, require the callee to discharge the request-reply predicate at every `ReplyToken.reply`, allow the caller to assume it in the `Ok` arm, and erase both predicates with zero runtime instructions. *(Set 0228)*

<a id="rule.actor.dynamic-spawn"></a>
**[9.2.1/4]** The implementation SHALL supply `Actor.spawn` and `Actor.spawnState` bounded by the supervision domain's manifest `maxActors`, claiming a vacant slot via a single atomic first-claim, returning `Error RpcAdmissionRefused` immediately without blocking, retrying, growing the control plane, evicting occupied slots, or contending with reserved control-plane capacity when no slot is vacant, and exposing only `ActorRef<'Msg>` to user code. *(Set 0229)*

<a id="rule.actor.arm-timer"></a>
**[9.2.1/5]** The implementation SHALL supply `Actor.armTimer : int<ms> -> int -> int` lowering a standalone asynchronous timer as a `TimerExpiry` resumption edge bound to the arming incarnation and governed by quiescence, dropping and counting any stale-token expiry. *(Set 0229)*

<a id="rule.runtime.internal-carrier-confinement"></a>
> **[9.2.1/6]** [`CLEF1001`](diagnostics-catalog.md#CLEF1001) A program outside `Clef.Core` SHALL NOT directly reference the compiler-internal runtime carrier modules `DContRuntime`, `ActorRuntime`, or `IncrementalRuntime`. *(Set 0231)*

<a id="rule.actor.run-system-boundary"></a>
**[9.2.1/7]** The implementation SHALL supply `Actor.runSystem : int -> (unit -> 'T) -> 'T` at the supervision-domain host boundary to boot a domain without granting [actor turns](#term.actor.turn) any scheduling authority through it. *(Set 0231)*

<a id="rule.actor.duration-positive"></a>
> **[9.2.1/8]** [`CLEF7045`](diagnostics-catalog.md#CLEF7045) A program SHALL NOT pass to `Actor.postAndReplySupervised` or `Actor.tryPostAndReplyOwned` a `timeout`, or to `Actor.armTimer` a `delay`, that is not provably greater than `0<ms>` at the call site. *(Set 0240)*
> *Diagnostic `CLEF7045` (`diag.actor.duration-not-positive`):* A supervised synchronous call timeout or a timer delay is not provably greater than `0<ms>` at the call site.

<a id="term.actor.turn"></a>
### 9.2.2 actor turn

**[9.2.2/1]** The execution of an [actor](#term.actor) from one scheduling resume event to its next suspension, completion, or fault. *(kind of [actor](#term.actor))*

<a id="rule.scheduler.turn-atomic"></a>
**[9.2.2/2]** The implementation SHALL run each [actor turn](#term.actor.turn) to completion without scheduler preemption, mid-turn migration, or interleaving another turn of the same [actor](#term.actor), reporting any turn-budget exhaustion to the supervisor as a fault. *(Set 0173)*

<a id="rule.prospero.turn-fuel-opaque-ffi"></a>
> **[9.2.2/3]** [`CLEF7031`](diagnostics-catalog.md#CLEF7031) An [actor turn](#term.actor.turn) (whose deterministic logical fuel is checked at loop back-edges, recursive SCC entries, and pre-FFI calls and elided where `decreases` and `invariant` prove termination) SHALL NOT invoke opaque foreign code with unproved fuel unless the target profile declares a hardware or OS watchdog backstop. *(Set 0227)*
> *Diagnostic `CLEF7031` (`diag.CCS8372`):* An actor turn invokes opaque foreign code whose logical fuel cannot be proved with no declared hardware or OS watchdog backstop for the target profile.

<a id="term.scheduler"></a>
### 9.2.3 scheduler

**[9.2.3/1]** The implementation component (Ariel) that dispatches ready [actors](#term.actor) for execution under the supervision of Prospero without exposing a user-addressable language API.

<a id="rule.scheduler.not-user-addressable"></a>
**[9.2.3/2]** The implementation SHALL NOT expose a language-level API permitting user programs to address the [scheduler](#term.scheduler) directly. *(Set 0173)*

<a id="rule.scheduler.fairness"></a>
**[9.2.3/3]** The implementation SHALL dispatch every ready [actor](#term.actor) within a finite number of scheduling events under its declared assumption manifest. *(Set 0173)*

<a id="rule.scheduler.control-plane-immunity"></a>
**[9.2.3/4]** The implementation SHALL NOT allow bounded data-plane exhaustion (mailboxes, envelopes, or channels) to block control-plane supervision actions, or buffer on a sender's side of a boundary to mask receiver exhaustion. *(Set 0173)*

<a id="rule.scheduler.no-cross-domain-dispatch"></a>
**[9.2.3/5]** The implementation SHALL NOT make a turn-granularity dispatch decision across a latency domain boundary. *(Set 0173)*

<a id="rule.observability.no-message-fabric-traffic"></a>
**[9.2.3/6]** The [scheduler](#term.scheduler) and control plane SHALL NOT generate actor message-fabric traffic to observe themselves, nor make any control-plane action depend on the acceptance of a [control-plane event record](#term.control-plane-record) entry. *(Set 0203)*

<a id="rule.scheduler.deterministic-replay-capture"></a>
**[9.2.3/7]** In deterministic replay mode, the implementation SHALL capture admission outcomes, dispatch order, winning `IncarnationFate` and `cutClaim` first-claims, `replyTable` resolutions, restart-intensity decisions, and external inputs (completions, interrupts, and timer expiries) so replaying that sequence reproduces execution exactly, without needing to capture deterministic logical turn fuel. *(Set 0231)*

<a id="term.wait-class"></a>
### 9.2.4 wait classification

**[9.2.4/1]** The compile-time deadlock-freedom classification (`AcyclicStatic`, `OrderedCyclic`, or `Unresolved`) assigned to a synchronous inter-[actor](#term.actor) call from the program's wait-for graph.

<a id="rule.rpc.deadlock-refused"></a>
> **[9.2.4/2]** [`CLEF7009`](diagnostics-catalog.md#CLEF7009) A program SHALL NOT write a synchronous inter-[actor](#term.actor) call proved to permit simultaneous cyclic blocking without an explicit supervised contract, or declare an explicit `[<RpcPriority>]` that contradicts required blocking dependencies. *(Set 0173)*
> *Diagnostic `CLEF7009` (`diag.rpc.deadlock-cycle`):* A synchronous inter-actor call participates in a cycle proved to permit simultaneous blocking without an explicit supervised contract, or declares an `[<RpcPriority>]` contradicting required blocking dependencies.

<a id="rule.rpc.unresolved-supervised"></a>
**[9.2.4/3]** Where a synchronous inter-[actor](#term.actor) call has [wait classification](#term.wait-class) `Unresolved`, the implementation SHALL emit a diagnostic naming the missing justification and lower the call to supervised execution governed by a timeout. *(Set 0173)*

<a id="term.delimited-continuation"></a>
### 9.2.5 delimited continuation

**[9.2.5/1]** A first-class value (`DContHandle<'Yield, 'Resume, 'Result>`) holding the remainder of a computation up to its cut: the invocation identity, return point, live values and owned resources that resumption restores, with a completion right consumed at most once under atomic `cutClaim` ownership. It backs `async`, `Actor.receive ()`, and synchronous RPC waits. Its representation is a flat, compiler-settled frame whose bounded discriminant encodes the return point and whose static capture offsets locate the live values.

<a id="rule.dcont.supplied"></a>
**[9.2.5/2]** The implementation SHALL supply in [scope](07-expressions.md#term.scope) the [delimited continuation](#term.delimited-continuation) primitives `DCont.create`, `DCont.yieldCut`, `DCont.step`, `DCont.clone`, and `DCont.abort`, saturating to flat frames dispatched via `scf.index_switch` with zero casts. *(Set 0228)*

<a id="rule.dcont.vc-state"></a>
> **[9.2.5/3]** [`CLEF7035`](diagnostics-catalog.md#CLEF7035) A [delimited continuation](#term.delimited-continuation) frame SHALL NOT write a discriminant literal outside `[0, N + 1]` (`VC-STATE`). *(Set 0228)*
> *Diagnostic `CLEF7035` (`diag.CCS8364`):* A store to a `DCont` frame discriminant writes a value outside `[0, N + 1]` (`VC-STATE`).

<a id="rule.dcont.vc-one"></a>
> **[9.2.5/4]** [`CLEF7036`](diagnostics-catalog.md#CLEF7036) A suspended [delimited continuation](#term.delimited-continuation) frame SHALL NOT be consumed more than once or touched by a competing resumption/retirement path without winning its single atomic `cutClaim` first-claim (`VC-ONE`). *(Set 0228)*
> *Diagnostic `CLEF7036` (`diag.CCS8365`):* A suspended `DCont` frame can be resumed, or both resumed and retired, more than once without establishing the atomic `cutClaim` first-claim (`VC-ONE`).

<a id="rule.dcont.vc-multi"></a>
> **[9.2.5/5]** [`CLEF7037`](diagnostics-catalog.md#CLEF7037) A multi-shot [delimited continuation](#term.delimited-continuation) frame SHALL NOT capture a slot outside the immutable `PureCopyable` whitelist (holding no linear resource, `pi = 1` region, foreign handle, or [reply token](#term.reply-token)), nor be declared on an [actor](#term.actor) frame (`VC-MULTI`). *(Set 0228)*
> *Diagnostic `CLEF7037` (`diag.CCS8366`):* A declared multi-shot `DCont` frame captures a slot outside the `PureCopyable` whitelist, or multi-shot is declared on an actor frame (`VC-MULTI`).

<a id="rule.dcont.vc-abort-drop"></a>
> **[9.2.5/6]** [`CLEF7038`](diagnostics-catalog.md#CLEF7038) A [delimited continuation](#term.delimited-continuation) abort drop map SHALL NOT omit any live standalone `pi = 1` [memory region](#term.region) at a cut or overlap the actor's `TeardownLedger` (`VC-ABORT-DROP`). *(Set 0228)*
> *Diagnostic `CLEF7038` (`diag.CCS8367`):* A `DCont` `VC-ABORT-DROP` drop map omits a live standalone `pi = 1` region or overlaps the actor's `TeardownLedger`.

<a id="term.reply-token"></a>
### 9.2.6 reply token

**[9.2.6/1]** A linear capability `ReplyToken<'Reply>` naming one epoch-keyed `replyTable` entry for an outstanding synchronous RPC call, consumed exactly once by replying or by callee fault resolution.

<a id="rule.rpc.reply-token-consumed"></a>
> **[9.2.6/2]** [`CLEF7039`](diagnostics-catalog.md#CLEF7039) A callee RPC handler path SHALL NOT terminate without consuming its linear [reply token](#term.reply-token) (by replying or via callee fault resolution). *(Set 0228)*
> *Diagnostic `CLEF7039` (`diag.CCS8368`):* A callee RPC handler path terminates without consuming its linear `ReplyToken<'Reply>`.

<a id="rule.rpc.reply-token-no-double-use"></a>
> **[9.2.6/3]** [`CLEF7040`](diagnostics-catalog.md#CLEF7040) A callee RPC handler SHALL NOT consume its linear [reply token](#term.reply-token) more than once along any execution path. *(Set 0228)*
> *Diagnostic `CLEF7040` (`diag.CCS8369`):* A callee RPC handler consumes its linear `ReplyToken<'Reply>` more than once on some path.

<a id="rule.rpc.exact-once-resolution"></a>
**[9.2.6/4]** The implementation SHALL resolve each epoch-keyed `replyTable` entry at most once via a single atomic first-claim among callee reply, timeout expiry (returning `Error RpcTimeout` / `RpcOwnedTimeout` to the caller without faulting the caller), and callee fault (routing to the callee's supervisor and returning the corresponding `RpcFault` value to the caller). *(Set 0228)*

<a id="term.control-plane-record"></a>
### 9.2.7 control-plane event record

**[9.2.7/1]** A bounded, wait-free, allocation-free diagnostic record (typically a ring buffer) written by the [scheduler](#term.scheduler) and control plane to record faults, budget exhaustions, restarts, retirements, escalations, quarantine decisions, admission-refusal counts, and reset causes without entering the actor message fabric.

<a id="rule.observability.bounded-wait-free-record"></a>
**[9.2.7/2]** The implementation SHALL provide a bounded [control-plane event record](#term.control-plane-record) whose writes are wait-free, allocation-free, permitted from the control plane's own execution context (including Handler mode on freestanding targets), and lossy by overwriting the oldest entries on overflow, covering at minimum [turn](#term.actor.turn) faults, budget exhaustions, restarts, retirements, escalations, quarantine decisions, admission-refusal counts, and entry or reset causes. *(Set 0203)*

<a id="rule.observability.drain-actor-unprivileged"></a>
**[9.2.7/3]** Where an implementation exposes a [control-plane event record](#term.control-plane-record) through a telemetry drain [actor](#term.actor), that drain actor SHALL NOT hold supervision or dispatch authority, be dispatched when no consumer is registered, or affect scheduler progress if it fails. *(Set 0203)*

<a id="term.last-words-region"></a>
### 9.2.8 last-words region

**[9.2.8/1]** A no-init memory region preserved across hardware reset on a freestanding platform, read together with the hardware reset cause on next boot before the supervision tree is armed.

<a id="rule.observability.last-words-reset-region"></a>
**[9.2.8/2]** A freestanding implementation SHOULD preserve a [last-words region](#term.last-words-region) across reset so the previous run's [control-plane event record](#term.control-plane-record) is readable together with the reset cause at next boot before the supervision tree is armed. *(Set 0203)*

<a id="term.supervision-domain"></a>
### 9.2.9 supervision domain

**[9.2.9/1]** A bounded group of [actors](#term.actor) governed by Prospero's non-blocking control plane (`ControlPlane`), closed lifecycle state machine (`SlotState`), dual handles (`ActorRef<'Msg>` and `IncarnationToken`), restart strategies, and two-stage quiescence.

<a id="rule.prospero.lifecycle-vocabulary-and-transitions"></a>
**[9.2.9/2]** Within a [supervision domain](#term.supervision-domain), the implementation SHALL supply the closed `: struct` lifecycle unions (`SlotState`, `StopSeverity`, `IncarnationFate`, `RpcFault`, `RpcOwnedFault<'Req>`, `RestartStrategy`, `SupervisorDirective`, `ControlEventKind`, and `CancelResult`, with payload-free unions `ZeroInhabited` at case `0`), enforce monotone `StopSeverity`, single atomic first-claim `IncarnationFate`, absorbing `SlotRetired`, and permit only the admitted `SlotState` transitions. *(Set 0227)*

<a id="rule.prospero.dual-handles-and-epoch"></a>
**[9.2.9/3]** The implementation SHALL distinguish slot-stable `ActorRef<'Msg>` from incarnation-pinned `IncarnationToken` (both carrying `BootEpoch >= 1` and therefore non-`ZeroInhabited`), persist and increment `BootEpoch` across reset, and check `(BootEpoch, Gen)` on every incarnation-bound delivery, reply, resumption, or completion, dropping stale tokens without effect. *(Set 0227)*

<a id="rule.prospero.stale-incarnation-refused"></a>
> **[9.2.9/4]** [`CLEF7033`](diagnostics-catalog.md#CLEF7033) A program SHALL NOT use an incarnation-pinned value in a [supervision domain](#term.supervision-domain) where compile-time analysis establishes that the incarnation it names has already ended. *(Set 0227)*
> *Diagnostic `CLEF7033` (`diag.CCS8374`):* An incarnation-pinned value (such as an `IncarnationToken`) is used after the incarnation it names has ended.

<a id="rule.prospero.control-plane-isolation"></a>
**[9.2.9/5]** The implementation SHALL lay out a [supervision domain](#term.supervision-domain)'s `ControlPlane` as a `noCopy`, cache-line-aligned structure-of-arrays placed outside every actor [Arena region](#term.region.arena) (with `BitPacked` per-slot headers and `Selected`-width `int` indices), prohibit direct user-code access to it, and advance it exclusively via a pure, non-blocking `prosperoStep` on the elevated control-plane context. *(Set 0227)*

<a id="rule.prospero.no-data-plane-contention"></a>
> **[9.2.9/6]** [`CLEF7034`](diagnostics-catalog.md#CLEF7034) A control-plane step path in a [supervision domain](#term.supervision-domain) SHALL NOT block, allocate, send through the message fabric, or contend for bounded data-plane capacity shared with actor turns. *(Set 0227)*
> *Diagnostic `CLEF7034` (`diag.CCS8375`):* A Prospero control-plane step or spawn admission path contends for bounded data-plane capacity.

<a id="rule.prospero.gen-wrap-bounded"></a>
> **[9.2.9/7]** [`CLEF7029`](diagnostics-catalog.md#CLEF7029) A [supervision domain](#term.supervision-domain) declaration SHALL NOT omit both a `QF_LIA` proof that `wrapHorizon` covers the deployment horizon and permanent saturation of `Gen` to `SlotRetired` (so `Gen` never wraps to a value held by a live `IncarnationToken`). *(Set 0227)*
> *Diagnostic `CLEF7029` (`diag.CCS8370`):* Neither the generation wrap horizon bound nor permanent saturation to `SlotRetired` is established for a supervision domain.

<a id="rule.prospero.two-stage-quiescence"></a>
**[9.2.9/8]** Before restarting or retiring a quarantined slot in a [supervision domain](#term.supervision-domain), the implementation SHALL complete non-blocking two-stage quiescence without waiting: Stage 1 draining the active turn and claiming suspended cuts via atomic `cutClaim`, followed by Stage 2 canceling external edges until `teardownCount = 0`, finalizing `TeardownLedger` handles, draining the mailbox, running the disjoint abort drop map, and resetting the actor's frame and arena. *(Set 0227)*

<a id="rule.prospero.foreign-handle-confinement"></a>
> **[9.2.9/9]** [`CLEF7030`](diagnostics-catalog.md#CLEF7030) A program SHALL NOT let a foreign handle recorded in an [actor](#term.actor) incarnation's `TeardownLedger` escape its single owning actor via a message, shared region, or another actor's frame. *(Set 0227)*
> *Diagnostic `CLEF7030` (`diag.CCS8371`):* A foreign handle owned by an actor incarnation's `TeardownLedger` escapes its owning actor (sent in a message, stored in a shared region, or captured by another actor's frame).

<a id="rule.prospero.reserve-commit-sends"></a>
**[9.2.9/10]** The implementation SHALL realize bounded actor sends in a [supervision domain](#term.supervision-domain) as two-phase reserve/commit/release (refusing immediately with `RpcAdmissionRefused` / `EvtAdmissionRefused` when credit is exhausted without sender-side buffering, committing each reservation at most once, and freeing the slab slot strictly before returning credit) and keep at most one ready entry per actor in a dispatch queue. *(Set 0227)*

<a id="term.platform-async-boundary"></a>
### 9.2.10 PlatformAsync boundary

**[9.2.10/1]** The three-operation witness boundary (`submit`, `cancel`, `onComplete`) through which every asynchronous external operation armed by an [actor](#term.actor) (I/O, DMA, timer, or host promise) is quiesced without blocking.

<a id="rule.prospero.platform-async-quiescence"></a>
> **[9.2.10/2]** [`CLEF7032`](diagnostics-catalog.md#CLEF7032) A binding implementing the [PlatformAsync boundary](#term.platform-async-boundary) SHALL NOT block in `cancel`, nor permit `onComplete` to fire after `cancel` returned `QuiescedNow` or more than once per `submit`. *(Set 0227)*
> *Diagnostic `CLEF7032` (`diag.CCS8373`):* A `PlatformAsync` binding path can deliver `onComplete` after reported quiescence (`QuiescedNow`) or more than once for a single `submit`.

<a id="term.pat-protocol"></a>
### 9.2.11 Pat protocol

**[9.2.11/1]** An optional commutative mailbox protocol over the message tags of an [actor](#term.actor)'s message type, pairing `!Tag` send obligations and `?Tag` receive capabilities under compile-time finite multiplicity bounds discharged as erased `QF_LIA` ghost state.

<a id="rule.pat-protocol.star-free"></a>
> **[9.2.11/2]** [`CLEF7041`](diagnostics-catalog.md#CLEF7041) A program SHALL NOT declare a [Pat protocol](#term.pat-protocol) containing an unbounded `*` repetition or any multiplicity domain without a compile-time finite upper bound decidable in `QF_LIA`. *(Set 0229)*
> *Diagnostic `CLEF7041` (`diag.CCS8376`):* A Pat mailbox protocol uses an unbounded `*` repetition or a non-finite multiplicity domain, leaving the decidable `QF_LIA` fragment.

<a id="rule.pat-protocol.ghost-state-erased"></a>
> **[9.2.11/3]** [`CLEF5001`](diagnostics-catalog.md#CLEF5001) A program SHALL NOT reference the `prove let` ghost state of a [Pat protocol](#term.pat-protocol) from executable code (the implementation erases protocol state completely before lowering with zero runtime storage or instructions). *(Set 0229)*

<a id="rule.pat-protocol.multiset-conformance"></a>
> **[9.2.11/4]** [`CLEF7042`](diagnostics-catalog.md#CLEF7042) A program SHALL NOT violate a declared [Pat protocol](#term.pat-protocol) by exceeding a `!` send bound, receiving without a matching `?` capability, ending a path with an undischarged obligation, or relying on a send advancing protocol state on its `Error RpcAdmissionRefused` branch (only the `Ok` admission branch advances protocol state). *(Set 0229)*
> *Diagnostic `CLEF7042` (`diag.CCS8377`):* A send or receive violates a declared bounded `!`/`?` Pat mailbox protocol multiset constraint, ends with an undischarged obligation, or assumes an un-admitted (`Error RpcAdmissionRefused`) send advanced the protocol state.

<a id="rule.pat-protocol.selective-receive-table"></a>
> **[9.2.11/5]** [`CLEF7043`](diagnostics-catalog.md#CLEF7043) A program SHALL NOT construct a selective receive over a [Pat protocol](#term.pat-protocol) whose per-tag O(1) dispatch table contains duplicate, overlapping, or out-of-range message tag discriminants. *(Set 0229)*
> *Diagnostic `CLEF7043` (`diag.CCS8378`):* A Pat selective-receive tag dispatch table contains a duplicate, overlapping, or out-of-range message tag discriminant.

<a id="rule.pat-protocol.control-plane-failure-only"></a>
**[9.2.11/6]** The implementation SHALL NOT synthesize data-plane failure messages for a [Pat protocol](#term.pat-protocol) or consume mailbox capacity on peer failure (peer failure is observed strictly through the control plane). *(Set 0229)*

### 9.2.12 Additional diagnostics

<a id="diag.rpc.unresolved-wait"></a>
- **[9.2.12/1]** [`CLEF7010`](diagnostics-catalog.md#CLEF7010) (`diag.rpc.unresolved-wait`): A synchronous inter-actor call has unresolved routing or an unproved candidate wait cycle and lowers to supervised timeout execution.

<a id="sec.representation.boundaries"></a>
## 9.3 Foreign boundaries and BAREWire interchange

Opaque foreign handles, boundary null confinement, zero-copy buffer proof obligations, and untagged binary interchange.

<a id="term.ffi-boundary"></a>
### 9.3.1 FFI boundary

**[9.3.1/1]** The interface between interior Clef code and an external C runtime or library, expressed through standard `.clef` extern declarations and checked boundary contracts.

<a id="rule.ffi.null-confined-to-boundary"></a>
**[9.3.1/2]** The implementation SHALL NOT admit a null state inside interior Clef values (`CHandle<'T>`, `FnPtr<'F>`, `string`, `array<'T>`, or [views](07-expressions.md#term.view)); foreign `NULL` converts to and from `Option` strictly at the [FFI boundary](#term.ffi-boundary). *(Set 0172)*

<a id="rule.ffi.buffer-extent"></a>
> **[9.3.1/3]** [`CLEF7004`](diagnostics-catalog.md#CLEF7004) A program SHALL NOT cross an [FFI boundary](#term.ffi-boundary) with a buffer whose count exceeds its backing extent or whose uncounted NUL-terminated string contains an interior `0x00` byte. *(Set 0172)*
> *Diagnostic `CLEF7004` (`diag.CCS8424`):* An FFI buffer crossing fails its extent bound (`0 <= count <= extent`), target integer-width exactness, or exclusion of interior `0x00` bytes on an uncounted NUL-terminated string.

<a id="rule.ffi.buffer-retention"></a>
> **[9.3.1/4]** [`CLEF7005`](diagnostics-catalog.md#CLEF7005) A program SHALL NOT allow a foreign call to retain a zero-copy buffer past the lifetime of its backing [memory region](#term.region) or use a borrowed foreign [view](07-expressions.md#term.view) past its owner invalidation frontier. *(Set 0172)*
> *Diagnostic `CLEF7005` (`diag.CCS8425`):* A zero-copy FFI buffer's backing storage does not dominate a declared foreign retention interval, or a borrowed foreign view is used past its owner invalidation frontier.

<a id="rule.ffi.buffer-access"></a>
> **[9.3.1/5]** [`CLEF7006`](diagnostics-catalog.md#CLEF7006) A program SHALL NOT cross an [FFI boundary](#term.ffi-boundary) with conflicting concurrent or aliased mutation violating the buffer's [access kind](07-expressions.md#term.access-kind). *(Set 0172)*
> *Diagnostic `CLEF7006` (`diag.CCS8426`):* Concurrent or aliased mutation conflicts with the declared `ReadOnly` or `ReadWrite` access discipline of an FFI buffer crossing.

<a id="rule.ffi.buffer-absence"></a>
> **[9.3.1/6]** [`CLEF7007`](diagnostics-catalog.md#CLEF7007) A program SHALL NOT pass `None` to an optional foreign buffer parameter at an [FFI boundary](#term.ffi-boundary) without an admitted absence contract. *(Set 0172)*
> *Diagnostic `CLEF7007` (`diag.CCS8427`):* `None` is passed to an optional foreign buffer parameter without an admitted absence contract.

<a id="rule.ffi.uncounted-string-staging"></a>
**[9.3.1/7]** Where a `string` crosses an [FFI boundary](#term.ffi-boundary) to an uncounted NUL-terminated C parameter, the implementation SHALL borrow a program-lifetime static literal zero-copy and stage a dynamic string or slice in a call-scoped `len + 1` buffer with a trailing `0x00` byte. *(Set 0172)*

<a id="term.ffi-boundary.c-handle"></a>
### 9.3.2 C handle

**[9.3.2/1]** An opaque, non-null, non-arithmetic, non-dereferenceable handle `CHandle<'T>` carrying a foreign pointer across an [FFI boundary](#term.ffi-boundary). *(kind of [FFI boundary](#term.ffi-boundary))*

<a id="rule.ffi.handle-opaque"></a>
> **[9.3.2/2]** [`CLEF7008`](diagnostics-catalog.md#CLEF7008) A program SHALL NOT perform pointer arithmetic on, dereference, or convert a [C handle](#term.ffi-boundary.c-handle) to an integer or [view](07-expressions.md#term.view) without an admitted boundary projection, even where a matching [BAREWire descriptor](#term.barewire) exists. *(Set 0172)*
> *Diagnostic `CLEF7008` (`diag.ffi.handle-misuse`):* A program attempts arithmetic, dereferencing, or unchecked conversion on `CHandle<'T>`, or instantiates or forms `FnPtr<'F>` illegally.

<a id="term.ffi-boundary.fn-ptr"></a>
### 9.3.3 function pointer

**[9.3.3/1]** A non-null typed native callable entry `FnPtr<'F>` admitted across an [FFI boundary](#term.ffi-boundary) under a declared calling convention and lifetime contract. *(kind of [FFI boundary](#term.ffi-boundary))*

<a id="rule.ffi.fn-ptr-requires-function"></a>
> **[9.3.3/2]** [`CLEF7008`](diagnostics-catalog.md#CLEF7008) A program SHALL NOT instantiate a [function pointer](#term.ffi-boundary.fn-ptr) `FnPtr<'F>` with a [static type](06-types.md#term.type.static) that is not a [function type](06-types.md#term.type.static.function), or form one from a capturing closure without an admitted callback environment adapter. *(Set 0172)*
> *Diagnostic `CLEF7008` (`diag.ffi.handle-misuse`):* A program attempts arithmetic, dereferencing, or unchecked conversion on `CHandle<'T>`, or instantiates or forms `FnPtr<'F>` illegally.

<a id="term.barewire"></a>
### 9.3.4 BAREWire

**[9.3.4/1]** Clef's zero-tag binary representation, framing, schema, bounded memory-view, and platform-descriptor interchange contract.

<a id="rule.barewire.untagged-and-sticky"></a>
**[9.3.4/2]** The implementation SHALL encode [BAREWire](#term.barewire) payloads without compiler type or schema tags and propagate any out-of-bounds cursor fault monotonically without reading or writing out-of-bounds memory. *(Set 0172)*

<a id="term.target-section"></a>
### 9.3.5 target section

**[9.3.5/1]** A subgraph of a heterogeneous program graph assigned to one [compilation target](01-program-structure.md#term.setting.compilation.target) (such as CPU, GPU, FPGA, or NPU) whose representations, layouts, and target memory spaces are settled against that target's declared platform context.

<a id="rule.section.per-target-context"></a>
**[9.3.5/2]** Where a program graph spans multiple [target sections](#term.target-section), the implementation SHALL settle each section's numeric [representations](06-types.md#term.representation), layouts, and target-specific storage spaces (including GPU `Global`, `Shared`, and `Private` memory spaces) against that section's declared platform context and reconcile every cross-section data edge through a [BAREWire](#term.barewire) contract. *(Set 0233)*

<a id="term.transfer-fidelity"></a>
### 9.3.6 transfer fidelity

**[9.3.6/1]** A directional compile-time property of a cross-section numeric transfer edge measuring whether every admitted source value is exactly representable at the destination (`1.0` iff both dynamic-range coverage and exact representability hold across the admitted range; `< 1.0` when covering but lossy).

<a id="rule.transfer-fidelity.directional-exact"></a>
**[9.3.6/2]** On every cross-section transfer edge that changes numeric [representation](06-types.md#term.representation), the implementation SHALL compute a directional [transfer fidelity](#term.transfer-fidelity) from the source and destination specifications, assigning fidelity `1.0` only where both [range enclosure](06-types.md#term.range-enclosure) coverage and exact representability hold for every admitted source value (never from dynamic-range coverage alone). *(Set 0233)*

<a id="rule.transfer-fidelity.lossy-requires-contract"></a>
> **[9.3.6/3]** [`CLEF3064`](diagnostics-catalog.md#CLEF3064) A program SHALL NOT commit a cross-section transfer whose directional [transfer fidelity](#term.transfer-fidelity) is strictly less than `1.0` without an explicit boundary contract and a justified error bound at the transfer site. *(Set 0233)*

<a id="sec.representation.js-boundary"></a>
## 9.4 JavaScript Substrate profile and host boundaries

`JsValue`, `JsRef`/`ReadOnlyJsRef`, schema narrowing, boundary grade isolation, three-state absence, and host exception interception on the JSIR target.

<a id="term.js-boundary"></a>
### 9.4.1 JavaScript boundary

**[9.4.1/1]** The foreign boundary between interior Clef code and a JavaScript host environment on the [JSIR compilation target](01-program-structure.md#term.setting.compilation.target.jsir).

<a id="rule.js-boundary.profile-scoped"></a>
**[9.4.1/2]** The implementation SHALL enforce the [JavaScript boundary](#term.js-boundary) requirements when claiming the JavaScript Substrate profile on the [JSIR compilation target](01-program-structure.md#term.setting.compilation.target.jsir), leaving implementations without a JavaScript pathway unaffected. *(Set 0180)*

<a id="rule.js-boundary.no-interior-null-or-undefined"></a>
**[9.4.1/3]** The implementation SHALL NOT admit `null` or `undefined` in interior Clef code, and emits them in JavaScript artifacts only at [JavaScript boundary](#term.js-boundary) crossings, admitted `Option` erasure sites, and foreign code. *(Set 0180)*

<a id="rule.js-boundary.absence-mapping"></a>
**[9.4.1/4]** At a [JavaScript boundary](#term.js-boundary), the implementation SHALL map inbound `T | undefined` and optional properties to `Option<T>` and inbound `T | null` to canonical `Option<Option<T>>` (`None` for absent or `undefined`, `Some None` for `null`, `Some (Some v)` for present values), eliding the outer `undefined` arm only where a Tier-0 JSIR witness proves `undefined` unreachable. *(Set 0180)*

<a id="rule.js-boundary.exceptions-intercepted"></a>
**[9.4.1/5]** The implementation SHALL NOT allow a JavaScript host throw or rejected promise to propagate into interior Clef code; boundary functions intercept host throws and rejections and surface them as `Result` errors. *(Set 0180)*

<a id="term.js-boundary.js-value"></a>
### 9.4.2 JsValue

**[9.4.2/1]** The opaque foreign type at a [JavaScript boundary](#term.js-boundary) denoting a host value of undetermined shape, participating in no subtyping and eliminated solely by schema narrowing. *(kind of [JavaScript boundary](#term.js-boundary))*

<a id="rule.js-boundary.no-subsumption-or-ops"></a>
> **[9.4.2/2]** [`CLEF7015`](diagnostics-catalog.md#CLEF7015) A program SHALL NOT apply property access, invocation, arithmetic, comparison, or implicit coercion to [JsValue](#term.js-boundary.js-value) or [JsRef](#term.js-boundary.js-ref), or introduce either outside a declared boundary function. *(Set 0180)*
> *Diagnostic `CLEF7015` (`diag.js-boundary.misuse`):* A program applies an operation or implicit coercion to `JsValue` or `JsRef<'T>`, constructs a foreign value outside a declared boundary function, or violates a project's boundary-grade-zero isolation requirement.

<a id="rule.js-boundary.narrowing-only"></a>
**[9.4.2/3]** The implementation SHALL restrict elimination of [JsValue](#term.js-boundary.js-value) exclusively to total, schema-generated narrowing returning `Result` with the failed premise identified (including on parameters of foreign-invoked callbacks before the callback body runs). *(Set 0180)*

<a id="term.js-boundary.js-ref"></a>
### 9.4.3 JsRef

**[9.4.3/1]** The opaque host-object handle `JsRef<'T>` ([ReadWrite](07-expressions.md#term.access-kind.read-write)) and its read-only companion `ReadOnlyJsRef<'T>` ([ReadOnly](07-expressions.md#term.access-kind.read-only)) at a [JavaScript boundary](#term.js-boundary). *(kind of [JavaScript boundary](#term.js-boundary))*

<a id="rule.js-boundary.no-widening"></a>
> **[9.4.3/2]** [`CLEF4031`](diagnostics-catalog.md#CLEF4031) A program SHALL NOT widen a [ReadOnlyJsRef](#term.js-boundary.js-ref) (`ReadOnly`) to `JsRef<'T>` (`ReadWrite`), and narrowing `JsRef<'T>` to `ReadOnlyJsRef<'T>` is explicit rather than implicit subtyping. *(Set 0180)*

<a id="rule.js-boundary.read-only-write-refused"></a>
> **[9.4.3/3]** [`CLEF4029`](diagnostics-catalog.md#CLEF4029) A program SHALL NOT invoke a mutating boundary operation through a [ReadOnlyJsRef](#term.js-boundary.js-ref). *(Set 0180)*

<a id="term.js-boundary.grade"></a>
### 9.4.4 boundary grade

**[9.4.4/1]** The compile-time capability coeffect tracking transitive contact with [JsValue](#term.js-boundary.js-value) or [JsRef](#term.js-boundary.js-ref) across a compilation unit. *(kind of [JavaScript boundary](#term.js-boundary))*

<a id="rule.js-boundary.grade-isolation"></a>
> **[9.4.4/2]** [`CLEF7015`](diagnostics-catalog.md#CLEF7015) Where a project requires a [boundary grade](#term.js-boundary.grade) of zero outside a designated interop layer, a program SHALL NOT introduce contact with [JsValue](#term.js-boundary.js-value) or [JsRef](#term.js-boundary.js-ref) outside that layer. *(Set 0180)*
> *Diagnostic `CLEF7015` (`diag.js-boundary.misuse`):* A program applies an operation or implicit coercion to `JsValue` or `JsRef<'T>`, constructs a foreign value outside a declared boundary function, or violates a project's boundary-grade-zero isolation requirement.

<a id="sec.representation.borrowing"></a>
## 9.5 Borrowing references

Forming `byref`, `inref`, and `outref` references, non-escape, and aliasing exclusion.

### 9.5.1 Rules

<a id="rule.borrow.explicit-amp"></a>
**[9.5.1/1]** Where a parameter expects `byref<'T>`, `inref<'T>`, or `outref<'T>`, the implementation SHALL require an explicit [borrow expression](07-expressions.md#term.expression.borrow) `&e` (or an existing reference of the same passing type) at the call site. *(Set 0168)*

<a id="rule.borrow.mutable-for-write"></a>
> **[9.5.1/2]** [`CLEF4029`](diagnostics-catalog.md#CLEF4029) A program SHALL NOT form a `byref<'T>` or `outref<'T>` via a [borrow expression](07-expressions.md#term.expression.borrow) `&e` unless `e` names [mutable storage](07-expressions.md#term.mutable-storage) whose [access kind](07-expressions.md#term.access-kind) permits writing. *(Set 0168)*

<a id="rule.borrow.no-escape"></a>
> **[9.5.1/3]** [`CLEF7003`](diagnostics-catalog.md#CLEF7003) A program SHALL NOT let a `byref<'T>`, `inref<'T>`, or `outref<'T>` produced by a [borrow expression](07-expressions.md#term.expression.borrow) outlive the storage it borrows, be captured by a function value, or be stored in a record, union, tuple, or array. *(Set 0168)*
> *Diagnostic `CLEF7003` (`diag.borrow.escapes-scope`):* A `byref`, `inref`, or `outref` reference outlives the storage it borrows, or is stored in a heap/escaping value or closure.

<a id="rule.borrow.no-aliasing-write"></a>
> **[9.5.1/4]** [`CLEF7002`](diagnostics-catalog.md#CLEF7002) A program SHALL NOT create two simultaneously active borrows of overlapping storage where at least one of those borrows has `byref<'T>` or `outref<'T>` write permission. *(Set 0168)*
> *Diagnostic `CLEF7002` (`diag.borrow.aliasing-write`):* Two overlapping borrows are active at once where at least one permits writing (`byref` or `outref`).

<a id="rule.borrow.disjoint-fields-allowed"></a>
**[9.5.1/5]** The implementation SHALL allow simultaneous [borrow expressions](07-expressions.md#term.expression.borrow) targeting provably distinct [fields](07-expressions.md#term.field) at non-overlapping storage offsets of the same mutable record or struct (such as `&p.X` and `&p.Y`) as non-overlapping borrows, while continuing to refuse overlapping paths (such as `&p.X` with `&p.X`, `&p` with `&p.X`, or overlapping explicit-offset fields) under `rule.borrow.no-aliasing-write`. *(Set 0235)*

<a id="rule.borrow.ref-return-tied-to-input"></a>
**[9.5.1/6]** Where a function returns a `byref<'T>` or `inref<'T>` derived from one or more input `byref`, `inref`, or [view](07-expressions.md#term.view) parameters, the implementation SHALL infer the returned borrow's lifetime as the intersection of the contributing input parameters' extents (with zero source lifetime annotations) and enforce [access kind](07-expressions.md#term.access-kind) non-widening (`CCS8020`/`CCS8022`), supplying `View.itemRef` under the same bounds proof as indexing. *(Set 0235)*

<a id="rule.borrow.ref-return-no-local"></a>
> **[9.5.1/7]** [`CLEF7003`](diagnostics-catalog.md#CLEF7003) A program SHALL NOT return a `byref<'T>`, `inref<'T>`, or `outref<'T>` from a function unless every execution path returns a borrow derived solely from input `byref`, `inref`, or [view](07-expressions.md#term.view) storage that outlives the call (never from a local variable or temporary). *(Set 0235)*
> *Diagnostic `CLEF7003` (`diag.borrow.escapes-scope`):* A `byref`, `inref`, or `outref` reference outlives the storage it borrows, or is stored in a heap/escaping value or closure.

<a id="sec.representation.atomics"></a>
## 9.6 Atomic operations and memory ordering

Hardware atomic operations on `byref<'T>` storage cells, five memory orderings, and explicit memory fences.

<a id="term.atomic-operation"></a>
### 9.6.1 atomic operation

**[9.6.1/1]** A hardware-synchronized memory load, store, read-modify-write (`exchange`, `compareExchange`, `fetchAdd`, `fetchSub`, `fetchAnd`, `fetchOr`, `fetchXor`), or memory fence supplied by the `Atomic` module.

<a id="rule.atomic.supplied"></a>
**[9.6.1/2]** The implementation SHALL supply the `Atomic` module with [SeqCst](#term.memory-ordering.seq-cst) and [Relaxed](#term.memory-ordering.relaxed) (load, store, exchange, compareExchange, fetchAdd, fetchSub, fetchAnd, fetchOr, fetchXor), [Acquire](#term.memory-ordering.acquire) (load, compareExchange), [Release](#term.memory-ordering.release) (store, compareExchange), [AcquireRelease](#term.memory-ordering.acquire-release) (exchange, compareExchange, fetch operations), and explicit fences (`fenceAcquire`, `fenceRelease`, `fenceSeqCst`). *(Set 0177)*

<a id="rule.atomic.requires-read-write"></a>
> **[9.6.1/3]** [`CLEF4029`](diagnostics-catalog.md#CLEF4029) A program SHALL NOT perform a mutating [atomic operation](#term.atomic-operation) on storage whose [access kind](07-expressions.md#term.access-kind) does not permit writing (`byref<'T>` with [ReadWrite](07-expressions.md#term.access-kind.read-write) access required). *(Set 0177)*

<a id="rule.atomic.target-hardware-supported"></a>
> **[9.6.1/4]** [`CLEF7001`](diagnostics-catalog.md#CLEF7001) A program SHALL NOT apply an [atomic operation](#term.atomic-operation) to a cell whose settled [representation](06-types.md#term.representation) or alignment is not supported as a hardware atomic by the selected [compilation target](01-program-structure.md#term.setting.compilation.target). *(Set 0177)*
> *Diagnostic `CLEF7001` (`diag.atomic.unsupported-representation`):* The settled representation or alignment of the target cell's type cannot be accessed atomically on the selected compilation target.

<a id="rule.atomic.load-accepts-inref"></a>
**[9.6.1/5]** The implementation SHALL allow `Atomic.load` (under [SeqCst](#term.memory-ordering.seq-cst), [Acquire](#term.memory-ordering.acquire), and [Relaxed](#term.memory-ordering.relaxed) orderings) to accept either `inref<'T>` ([ReadOnly](07-expressions.md#term.access-kind.read-only)) or `byref<'T>` ([ReadWrite](07-expressions.md#term.access-kind.read-write)), while continuing to require `byref<'T>` for every mutating [atomic operation](#term.atomic-operation). *(Set 0234)*

<a id="rule.atomic.fetch-add-sub-modular"></a>
**[9.6.1/6]** The implementation SHALL define `Atomic.fetchAdd` and `Atomic.fetchSub` with explicit modular two's-complement wrap-around semantics at the target cell's settled hardware atomic [integer representation](06-types.md#term.representation.integer) width, returning the cell's prior value atomically. *(exception to [`rule.width-inference.no-silent-overflow`](06-types.md#rule.width-inference.no-silent-overflow); Set 0234)*

<a id="term.memory-ordering"></a>
### 9.6.2 memory ordering

**[9.6.2/1]** The visibility and reordering discipline (`Relaxed`, `Acquire`, `Release`, `AcquireRelease`, or `SeqCst`) carried by an [atomic operation](#term.atomic-operation).

<a id="rule.atomic.portable-ordering"></a>
**[9.6.2/2]** The implementation SHALL preserve the [memory ordering](#term.memory-ordering) of every [atomic operation](#term.atomic-operation) across lowering without weakening it or substituting a non-atomic access on any [compilation target](01-program-structure.md#term.setting.compilation.target). *(Set 0177)*

<a id="rule.atomic.split32-seqlock"></a>
**[9.6.2/3]** On 32-bit targets where a per-carrier [control-plane event record](#term.control-plane-record) and its sequence number exceed one atomic word, the implementation SHALL realize each SPSC telemetry ring slot with a wait-free `Split32Seqlock` where the single writer stores an odd sequence with [Release ordering](#term.memory-ordering.release), writes the payload words, and stores the next even sequence with Release ordering, and the reader loads the sequence with [Acquire ordering](#term.memory-ordering.acquire) before and after reading the payload and discards the slot if either load was odd or they differ. *(Set 0231)*

<a id="term.memory-ordering.relaxed"></a>
### 9.6.3 Relaxed

**[9.6.3/1]** The [memory ordering](#term.memory-ordering) guaranteeing atomicity only, with no cross-operation ordering constraints. *(kind of [memory ordering](#term.memory-ordering))*

<a id="term.memory-ordering.acquire"></a>
### 9.6.4 Acquire

**[9.6.4/1]** The [memory ordering](#term.memory-ordering) preventing subsequent memory operations from reordering before the load or read-modify-write. *(kind of [memory ordering](#term.memory-ordering))*

<a id="term.memory-ordering.release"></a>
### 9.6.5 Release

**[9.6.5/1]** The [memory ordering](#term.memory-ordering) preventing prior memory operations from reordering after the store or read-modify-write. *(kind of [memory ordering](#term.memory-ordering))*

<a id="term.memory-ordering.acquire-release"></a>
### 9.6.6 AcquireRelease

**[9.6.6/1]** The [memory ordering](#term.memory-ordering) combining [Acquire](#term.memory-ordering.acquire) and [Release](#term.memory-ordering.release) semantics on read-modify-write operations. *(kind of [memory ordering](#term.memory-ordering))*

<a id="term.memory-ordering.seq-cst"></a>
### 9.6.7 SeqCst

**[9.6.7/1]** The default [memory ordering](#term.memory-ordering) enforcing a single total order across all sequentially consistent operations. *(kind of [memory ordering](#term.memory-ordering))*

<a id="sec.representation.platform-predicates"></a>
## 9.7 Platform predicates and static MMIO access

Compile-time platform predicates, typed quotations, capability separation, and grant-verified `Peripheral` MMIO bindings.

<a id="term.platform-predicate"></a>
### 9.7.1 platform predicate

**[9.7.1/1]** A compile-time proposition over immutable declarations whose evaluation state is `Established`, `Contradicted`, or `Pending`.

<a id="rule.platform-predicate.established-when-used"></a>
> **[9.7.1/2]** [`CLEF7024`](diagnostics-catalog.md#CLEF7024) A program SHALL NOT rely on a used [platform predicate](#term.platform-predicate) whose state is `Contradicted` or `Pending`, and no runtime guard substitutes for compile-time establishment. *(Set 0176)*
> *Diagnostic `CLEF7024` (`diag.CCS8210`):* A used MMIO operation lacks established access evidence, including a required `Contradicted` or `Pending` platform predicate.

<a id="rule.platform.capability-separation"></a>
**[9.7.1/3]** The implementation SHALL NOT infer vector extensions, atomicity, cache behavior, or [Peripheral](#term.region.peripheral) device access solely from a word size or architecture name without an explicit capability declaration. *(Set 0176)*

<a id="term.mmio-binding"></a>
### 9.7.2 MMIO binding

**[9.7.2/1]** An opaque register handle produced by `Mmio.bind8`, `Mmio.bind16`, or `Mmio.bind32` from immutable static grant and register names in the [Peripheral region](#term.region.peripheral).

<a id="rule.mmio.declaration-well-formed"></a>
> **[9.7.2/2]** [`CLEF7023`](diagnostics-catalog.md#CLEF7023) A program SHALL NOT select or declare a malformed, inconsistent, or ambiguous device-access declaration or grant for an [MMIO binding](#term.mmio-binding). *(Set 0176)*
> *Diagnostic `CLEF7023` (`diag.CCS8209`):* A device-access declaration or selection (`DeviceRegion`, `DeviceRegister`, `DeviceMapping`, `DeviceGrant`, or `DeviceAccessPlan`) is malformed, inconsistent, or ambiguous.

<a id="rule.mmio.plan-closes-raw-address"></a>
> **[9.7.2/3]** [`CLEF7024`](diagnostics-catalog.md#CLEF7024) Where a device-access plan is selected for a workload, a program SHALL NOT construct raw-address MMIO accesses outside declared [MMIO bindings](#term.mmio-binding) using immutable static grant and register names. *(Set 0176)*
> *Diagnostic `CLEF7024` (`diag.CCS8210`):* A used MMIO operation lacks established access evidence, including a required `Contradicted` or `Pending` platform predicate.

<a id="rule.mmio.access-evidence"></a>
> **[9.7.2/4]** [`CLEF7024`](diagnostics-catalog.md#CLEF7024) A program SHALL NOT perform an [MMIO binding](#term.mmio-binding) read or write unless CCS establishes region containment, alignment, transaction width agreement, register and workload [access kinds](07-expressions.md#term.access-kind), full unsigned write-range coverage, byte order, mapping lifetime, and every required [platform predicate](#term.platform-predicate) (none of which may be waived by `<@ true @>`). *(Set 0176)*
> *Diagnostic `CLEF7024` (`diag.CCS8210`):* A used MMIO operation lacks established access evidence, including a required `Contradicted` or `Pending` platform predicate.

### 9.7.3 Rules

<a id="rule.quotation.compile-time-only"></a>
> **[9.7.3/1]** [`CLEF7022`](diagnostics-catalog.md#CLEF7022) A program SHALL NOT use a [quotation](07-expressions.md#term.expression.quotation) `<@ ... @>` as a value at [run time](01-program-structure.md#term.phase.run-time). *(Set 0176)*
> *Diagnostic `CLEF7022` (`diag.CCS8066`):* A quotation `<@ ... @>` is used as a runtime value rather than in a compile-time predicate or descriptor position.

<a id="sec.representation.platform-bindings"></a>
## 9.8 Platform bindings and system intrinsics

Layer 1 `Sys` intrinsics, backend-independent binding libraries, and owned nullable foreign return contracts.

<a id="term.platform-intrinsic"></a>
### 9.8.1 platform intrinsic

**[9.8.1/1]** A Layer 1 compiler-recognized system primitive (such as `Sys.write`, `Sys.read`, or `Sys.exit`) realized directly by the selected target backend without external binding declarations or raw pointers.

<a id="rule.platform-bindings.bounded-surfaces"></a>
**[9.8.1/2]** The implementation SHALL expose Layer 1 [platform intrinsics](#term.platform-intrinsic) (`Sys.write : int -> ReadOnlyView<int> -> int -> int`, `Sys.read : int -> View<int> -> int -> int`, and `Sys.exit : int -> 'T`, with octet `[0..255]` buffer elements and `0 <= count <= buf.Length`) exclusively through bounded [views](07-expressions.md#term.view), opaque [C handles](#term.ffi-boundary.c-handle), and width-typed MMIO handles, without introducing denotable raw-pointer types or raw-pointer arithmetic (leaving file opening, closing, and path-based OS services to Layer 2 binding libraries). *(Set 0201)*

<a id="rule.platform-bindings.sys-unavailable-on-jsir"></a>
> **[9.8.1/3]** [`CLEF7020`](diagnostics-catalog.md#CLEF7020) A program compiled for the [JSIR compilation target](01-program-structure.md#term.setting.compilation.target.jsir) SHALL NOT reach a Layer 1 `Sys` [platform intrinsic](#term.platform-intrinsic). *(when [jsir](01-program-structure.md#term.setting.compilation.target.jsir); Set 0201)*
> *Diagnostic `CLEF7020` (`diag.CCS8030`):* A platform intrinsic is reached when compiling for a target that does not provide it (such as `Sys.*` on the JSIR pathway).

<a id="term.resource-descriptor"></a>
### 9.8.2 resource descriptor

**[9.8.2/1]** A sibling compile-time [quotation](07-expressions.md#term.expression.quotation) (`Expr<ResourceDescriptor>`) beside a foreign extern declaration that associates an owned nullable foreign return with its exact qualified Clef release declaration.

<a id="rule.platform-bindings.backend-independent"></a>
**[9.8.2/2]** The implementation SHALL NOT embed backend-specific dialect types, operations, or expansion plans in generated binding source, [resource descriptors](#term.resource-descriptor), or middle-end boundary contracts. *(Set 0201)*

<a id="rule.platform-bindings.owned-nullable-conversion"></a>
**[9.8.2/3]** For a foreign extern paired with a [resource descriptor](#term.resource-descriptor), the implementation SHALL convert a native null return to `None` (creating no owned resource) and a non-null return to `Some` of a non-null opaque [C handle](#term.ffi-boundary.c-handle). *(Set 0201)*

<a id="rule.platform-bindings.explicit-release-required"></a>
> **[9.8.2/4]** [`CLEF7021`](diagnostics-catalog.md#CLEF7021) After a non-null acquisition governed by a [resource descriptor](#term.resource-descriptor), a program SHALL NOT leave an admitted exit path without explicitly invoking the declared release binding (which retires the handle and all affected aliases, with the descriptor inserting no automatic cleanup), nor use the handle after release. *(Set 0201)*
> *Diagnostic `CLEF7021` (`diag.resource.unpaired-exit`):* An owned foreign handle acquired under a resource descriptor leaves an admitted exit path without an explicit invocation of its declared release binding, or is used after release.

<a id="sec.representation.durability"></a>
## 9.9 Freestanding durability, blob storage, and namespace ledger

The Freestanding Substrate durability coeffect, Modular Blob Storage (`MBS`), and ledger-backed Namespace Storage (`NSS`).

<a id="term.durability-coeffect"></a>
### 9.9.1 durability coeffect

**[9.9.1/1]** A target-committed Program Hypergraph coeffect for the Freestanding Substrate profile carrying `survives-power-loss`, `atomic-write`, `sealed`, `chained`, and `replayable` persistence obligations.

<a id="rule.durability.capability-required"></a>
> **[9.9.1/2]** [`CLEF7011`](diagnostics-catalog.md#CLEF7011) A program relying on the [durability coeffect](#term.durability-coeffect) SHALL NOT commit on a target lacking the required non-volatile storage, atomic-write, digest, or 256-bit authenticated sealing capability (preventing silent key export or suite downgrade). *(Set 0215)*
> *Diagnostic `CLEF7011` (`diag.durability.capability-missing`):* A program requiring the durability coeffect targets a platform lacking declared non-volatile storage, atomic commit, digest, or 256-bit authenticated sealing capability.

<a id="term.blob-store"></a>
### 9.9.2 Modular Blob Storage

**[9.9.2/1]** A fixed-slot, zero-heap Freestanding persistence substrate `MBS<'Record>` storing whole sealed records addressed strictly by opaque store-issued `Handle<'Record>` tokens with a secret-free attribute index.

<a id="rule.mbs.handle-whole-atomic"></a>
**[9.9.2/2]** A Freestanding implementation providing [Modular Blob Storage](#term.blob-store) SHALL address records strictly by opaque store-issued handles (with no path namespace), read and write records whole with atomic crash-consistent commit semantics, and keep index entries secret-free so index scans require no unseal. *(Set 0215)*

<a id="rule.mbs.sealed-fixed-slots"></a>
**[9.9.2/3]** A Freestanding implementation providing [Modular Blob Storage](#term.blob-store) SHALL provision fixed-size slot tables with zero heap allocation (reporting exhaustion as an error) and seal every persisted record at rest using 256-bit authenticated encryption rooted in device-bound key custody, releasing plaintext only into an authorized secure [memory region](#term.region) after authentication succeeds. *(Set 0215)*

<a id="term.namespace-ledger"></a>
### 9.9.3 Namespace Storage

**[9.9.3/1]** A ledger-first Freestanding namespace layer over [Modular Blob Storage](#term.blob-store) whose state is the deterministic fold of a hash-chained append-only ledger of `(old, new)` change entries checkpointed into sealed MBS segments and resolved via a bounded RAM hot set.

<a id="rule.nss.ledger-and-segments"></a>
**[9.9.3/2]** A Freestanding implementation providing [Namespace Storage](#term.namespace-ledger) SHALL represent namespace state strictly as the fold of a hash-chained append-only ledger of `(old, new)` [Modular Blob Storage](#term.blob-store) records (never a persistent mutable metadata tree), checkpointing subtrees into sealed segments swapped via one atomic root record and bounded in RAM by a provisioned hot set with zero heap allocation. *(Set 0215)*

<a id="sec.representation.closures"></a>
## 9.10 Closures, capture modes, and escape lattice

Flat closure representation, capture semantics for immutable and mutable bindings, and compile-time lifetime placement.

<a id="term.closure"></a>
### 9.10.1 closure

**[9.10.1/1]** A [function expression](07-expressions.md#term.expression.function) value that captures one or more bindings from its enclosing lexical scopes, represented as a flat `(fn, env)` pair carrying its code reference and a single flat environment block (never a linked chain of environments).

<a id="rule.closure.flat-and-non-null"></a>
**[9.10.1/2]** The implementation SHALL represent every capturing [closure](#term.closure) with a single flat environment whose capture fields are all initialized at construction with no null captures (or, on `--target jsir`, as a host function value preserving identical observable capture and initialization semantics). *(Set 0217)*

<a id="rule.closure.immutable-and-ref-capture"></a>
**[9.10.1/3]** When a [closure](#term.closure) captures an immutable binding or a [ref cell](07-expressions.md#term.mutable-storage.ref-cell), the implementation SHALL capture the immutable binding's established [value](07-expressions.md#term.value) or shared deferred computation by value without forcing an un-[demanded](07-expressions.md#term.demand) initializer, and preserve the shared cell identity of the ref cell. *(Set 0217)*

<a id="rule.closure.escape-lattice"></a>
> **[9.10.1/4]** [`CLEF7027`](diagnostics-catalog.md#CLEF7027) A program SHALL NOT let a [closure](#term.closure) environment or a captured [mutable variable](07-expressions.md#term.mutable-storage.variable) storage cell escape with dynamic extent on a target that provides no heap; the implementation places every closure environment according to the compile-time four-point escape lattice ([Stack](#term.region.stack) for scope-bounded, [Arena](#term.region.arena)/region for region-bounded, [Sram](#term.region.sram)/[Flash](#term.region.flash) for program-lifetime, or heap where the target provides one). *(Set 0217)*

### 9.10.2 Rules

<a id="rule.closure.mutable-capture"></a>
**[9.10.2/1]** When a [closure](#term.closure) captures a [mutable variable](07-expressions.md#term.mutable-storage.variable), the implementation SHALL capture it by reference to its shared storage cell so that every closure and enclosing-scope access over that binding observes the same changing storage, subject to lifetime containment. *(Set 0217)*

<a id="sec.representation.ntu"></a>
## 9.11 Native Type Universe (NTU) and platform dimensions

The multi-dimensional compile-time type substrate, platform-declared width dimensions, alignment qualifiers, and coeffect preservation through lowering.

<a id="term.ntu"></a>
### 9.11.1 Native Type Universe

**[9.11.1/1]** Clef's multi-dimensional compile-time type substrate attaching orthogonal width and [range enclosure](06-types.md#term.range-enclosure), [memory region](#term.region), [access kind](07-expressions.md#term.access-kind), [alignment](#term.alignment), and lifetime coeffects to types without exposing width-named numeric types or raw pointer addresses in source.

<a id="rule.ntu.coeffects-preserved"></a>
**[9.11.1/2]** Once [Native Type Universe](#term.ntu) coeffects (width, [range enclosure](06-types.md#term.range-enclosure), [alignment](#term.alignment), [memory region](#term.region), [access kind](07-expressions.md#term.access-kind), and [representation](06-types.md#term.representation)) are settled on the Program Hypergraph, the implementation SHALL preserve them through witness emission without erasing, weakening, or recomputing them downstream. *(Set 0232)*

<a id="term.width-dimension"></a>
### 9.11.2 width dimension

**[9.11.2/1]** A target-declared boundary bit-width name supplied by the [platform description](02-conformance.md#term.party.platform-description) (such as `Pointer`, `Register`, or a fabric port width), used strictly at ABI, hardware, or atomic-carrier boundaries.

<a id="rule.ntu.width-dimension-boundary-only"></a>
**[9.11.2/2]** The implementation SHALL select bit widths for interior numeric values from their analyzed [range enclosure](06-types.md#term.range-enclosure) (`Selected` width), resolving a platform-declared [width dimension](#term.width-dimension) strictly at hardware, ABI, or atomic-carrier boundaries without widening interior values away from those boundaries. *(Set 0232)*

<a id="term.alignment"></a>
### 9.11.3 alignment

**[9.11.3/1]** A compile-time layout constraint resolved against the [platform description](02-conformance.md#term.party.platform-description): `Natural` (type's natural size-dependent alignment), `CacheLine` (target cache-line boundary), or `Page` (target memory page boundary).

<a id="rule.ntu.alignment-resolution"></a>
**[9.11.3/2]** The implementation SHALL resolve `Natural`, `CacheLine`, and `Page` [alignment](#term.alignment) qualifiers from the target [platform description](02-conformance.md#term.party.platform-description) at saturation, enforcing declared alignment on layout and [Arena region](#term.region.arena) backing storage (without an interior `Packed` struct modifier; packed wire layouts use explicit offsets or [BAREWire](#term.barewire)). *(Set 0232)*

<a id="rule.ntu.misaligned-field-no-borrow"></a>
> **[9.11.3/3]** [`CLEF7044`](diagnostics-catalog.md#CLEF7044) A program SHALL NOT form a `byref`, `inref`, or `outref` borrow via a [borrow expression](07-expressions.md#term.expression.borrow), or perform an [atomic operation](#term.atomic-operation) or [volatile modifier](06-types.md#term.field-modifier.volatile) access, on a [field](07-expressions.md#term.field) of a `struct(layout = Explicit)` record whose statically computed [alignment](#term.alignment) (`gcd` of the enclosing struct alignment and the field byte offset) is less than the field's natural or carrier alignment. *(Set 0232)*
> *Diagnostic `CLEF7044` (`diag.ntu.misaligned-field-access`):* A program forms a `byref`, `inref`, or `outref` borrow, or performs an atomic or `volatile` access, on a field of a `struct(layout = Explicit)` record whose statically computed alignment (`gcd` of the enclosing struct alignment and the field byte offset) is less than the field's natural or carrier alignment.

<a id="sec.representation.fractional-permissions"></a>
## 9.12 Fractional permissions and execution lanes

Compile-time rational ownership shares across `and!` splits and three-lane (`DCont`, `Tensor`, `Inet`) execution classification.

<a id="term.fractional-permission"></a>
### 9.12.1 fractional permission

**[9.12.1/1]** An exact rational ownership share `pi` in `(0, 1]` recorded on the Program Hypergraph outside Hindley-Milner generalization for an owned resource introduced by `use`, `use!`, or an `Owner`-scoped allocation.

<a id="rule.fractional.implicit-in-source"></a>
**[9.12.1/2]** The implementation SHALL infer, split, and recombine [fractional permissions](#term.fractional-permission) implicitly in interior code without requiring fractional-share annotations in source. *(Set 0175)*

<a id="rule.fractional.split-and-recombine"></a>
**[9.12.1/3]** Where `k >= 2` sibling `and!` arms of a [computation expression](07-expressions.md#term.expression.computation) read a resource holding [fractional permission](#term.fractional-permission) `pi`, the implementation SHALL split `pi` into `k` shares summing to `pi` with effective [ReadOnly](07-expressions.md#term.access-kind.read-only) access and revoked disposal authority (`CCS8470` on write or disposal), restoring exclusive authority strictly upon balanced recombination at the structured join without weakening `AccessLattice` non-widening (`CCS8022`). *(Set 0175)*

<a id="rule.fractional.no-write-only-split"></a>
> **[9.12.1/4]** [`CLEF7013`](diagnostics-catalog.md#CLEF7013) A program SHALL NOT split a [WriteOnly](07-expressions.md#term.access-kind.write-only) capability across concurrent `and!` arms using [fractional permissions](#term.fractional-permission) without disjoint sub-slicing. *(Set 0175)*
> *Diagnostic `CLEF7013` (`diag.CCS8472`):* A program attempts to fractionally split a `WriteOnly` capability across concurrent arms without disjoint sub-slicing.

<a id="rule.fractional.full-share-at-exit"></a>
> **[9.12.1/5]** [`CLEF7012`](diagnostics-catalog.md#CLEF7012) A program SHALL NOT exit a [use binding](07-expressions.md#term.expression.definition.use) or `use!` scope without all split [fractional permissions](#term.fractional-permission) of its owned resource recombining to `1`. *(Set 0175)*
> *Diagnostic `CLEF7012` (`diag.CCS8471`):* Split fractional permission shares fail to recombine to `1` before `use`/`use!` scope exit or resource disposal.

<a id="rule.fractional.separate-lra-query"></a>
**[9.12.1/6]** The implementation SHALL discharge [fractional permission](#term.fractional-permission) conservation in `QF_LRA` as an independent solver query separate from `QF_BV` [access kind](07-expressions.md#term.access-kind) queries and `QF_LIA` [memory region](#term.region) lifetime queries. *(Set 0175)*

<a id="term.execution-lane"></a>
### 9.12.2 execution lane

**[9.12.2/1]** One of the three compile-time lowering classifications (`DCont`, `Tensor`, or `Inet`) assigned to a saturated Program Hypergraph region from its dependency and fractional-ownership structure.

<a id="rule.execution-lane.parallel-constraint"></a>
> **[9.12.2/2]** [`CLEF7014`](diagnostics-catalog.md#CLEF7014) A program SHALL NOT place a [DCont](#term.execution-lane.dcont) sequential-lane anchor or conflicting mutable alias inside a region constrained to the [Tensor](#term.execution-lane.tensor) or [Inet](#term.execution-lane.inet) [execution lane](#term.execution-lane). *(Set 0175)*
> *Diagnostic `CLEF7014` (`diag.CCS8473`):* A region constrained to a parallel execution lane (`Tensor` or `Inet`) contains a sequential-lane anchor or conflicting mutable alias.

<a id="term.execution-lane.dcont"></a>
### 9.12.3 DCont

**[9.12.3/1]** The sequential and imperative [execution lane](#term.execution-lane) for delimited continuations, actors, loops, mutable writes, and Layer-1 FFI or MMIO boundaries. *(kind of [execution lane](#term.execution-lane))*

<a id="term.execution-lane.tensor"></a>
### 9.12.4 Tensor

**[9.12.4/1]** The dense data-parallel [execution lane](#term.execution-lane) for pure indexed computations with statically bounded ranges, disjoint write targets, and fractional read-only inputs. *(kind of [execution lane](#term.execution-lane))*

<a id="term.execution-lane.inet"></a>
### 9.12.5 Inet

**[9.12.5/1]** The irregular parallel [execution lane](#term.execution-lane) for pure `and!` fan-out graphs with conserved fractional shares and zero mutable aliasing. *(kind of [execution lane](#term.execution-lane))*

<a id="sec.representation.negative-fractional"></a>
## 9.13 Negative and fractional types

Optional compact-closed linear duals (`Neg<'A>` and `Frac<'A>`), strict multiplicity checking, and static cancellation.

<a id="term.negative-type"></a>
### 9.13.1 negative type

**[9.13.1/1]** The optional nominal linear type `Neg<'A>` representing an additive dual / directed consumer wire paired with `'A` via `Neg.eta`, `Neg.eps`, and `Neg.adjoint`.

<a id="rule.negative-fractional.optional-nominal"></a>
**[9.13.1/2]** The implementation SHALL keep [negative types](#term.negative-type) (`Neg<'A>`) and [fractional types](#term.fractional-type) (`Frac<'A>`) zero-cost optional (leaving compilation units that do not reference them unaffected), nominal with no implicit subtyping with `'A`, and statically cancelled on direct `eta`–`eps` pairs into standard portable dialects. *(Set 0214)*

<a id="rule.negative-fractional.strict-linearity"></a>
> **[9.13.1/3]** [`CLEF7016`](diagnostics-catalog.md#CLEF7016) A program SHALL NOT drop (multiplicity 0) or duplicate (multiplicity > 1) any value of a [negative type](#term.negative-type) or [fractional type](#term.fractional-type) along any reachable control-flow path. *(Set 0214)*
> *Diagnostic `CLEF7016` (`diag.CCS8475`):* A `Neg<'A>` or `Frac<'A>` value is dropped (multiplicity 0) or duplicated (multiplicity > 1) on a reachable path (`LinearInverseMultiplicityError`).

<a id="rule.negative-fractional.no-residual-escape"></a>
> **[9.13.1/4]** [`CLEF7017`](diagnostics-catalog.md#CLEF7017) A program SHALL NOT allow an uncancelled value of a [negative type](#term.negative-type) or [fractional type](#term.fractional-type) to escape `main`, an [FFI boundary](#term.ffi-boundary), or any non-reversible entry point. *(Set 0214)*
> *Diagnostic `CLEF7017` (`diag.CCS8476`):* An uncancelled `Neg<'A>` or `Frac<'A>` value escapes `main`, an FFI boundary, or a non-reversible entry point (`UncancelledNegativeResidual`).

<a id="rule.negative.adjoint-exactness"></a>
> **[9.13.1/5]** [`CLEF7019`](diagnostics-catalog.md#CLEF7019) A program SHALL NOT invoke `Neg.adjoint` on a [negative type](#term.negative-type) over lossy floating-point or posit rounding without an explicit exactness or integer-state witness. *(Set 0214)*
> *Diagnostic `CLEF7019` (`diag.CCS8478`):* `Neg.adjoint` is applied over lossy floating-point or posit rounding without an explicit exactness witness (`NumericalReversalUnwitnessed`).

<a id="term.fractional-type"></a>
### 9.13.2 fractional type

**[9.13.2/1]** The optional nominal value-indexed linear type `Frac<'A>` representing a multiplicative debt paired with a value `v : 'A` via `Frac.alloc` and annihilated by `Frac.discharge` when matched against an equal value.

<a id="rule.fractional.tiered-discharge"></a>
> **[9.13.2/2]** [`CLEF7018`](diagnostics-catalog.md#CLEF7018) A program SHALL NOT write a `Frac.discharge` over a [fractional type](#term.fractional-type) whose value-equality obligation is refuted by a solver counterexample (`sat`); statically proved equalities elide to `Ok ()` and undecided cases retain one runtime comparison returning `Result<unit, int>`. *(Set 0214)*
> *Diagnostic `CLEF7018` (`diag.CCS8477`):* A `Frac.discharge` value-equality obligation is proved unsatisfiable by a solver counterexample (`FractionalValueDischargeUnsat`).

<a id="ch.representation-references"></a>
## 9.14 References (Informative)

- Haynes, H. (2026). [*Dimensional Type System and Deterministic Memory Management*](https://arxiv.org/abs/2603.16437) — Native Type Universe (NTU) dimensions and deterministic memory regions.
- Haynes, H. (2026). [*The Program Hypergraph*](https://arxiv.org/abs/2603.17627) — flat closures, continuation frames, and lowering transport.
- Haynes, H. (2026). [*Decidable By Construction*](https://arxiv.org/abs/2603.25414), §6.4 — FFI boundary evidence chains and static MMIO/region proofs.
- Haynes, H. (2026). [*Fixed-Point Scaffolding*](https://arxiv.org/abs/2606.02854) — Huet zipper witnessing and coeffect preservation through lowering.
- Haynes, H. (2026). [*Negative and Fractional Types*](https://arxiv.org/abs/2606.04352) — compact-closed `Neg<'A>` / `Frac<'A>` linear duals and fractional ownership.
- Haynes, H. (2026). [*Coexponential Exploration in the Clef Programming Language*](https://arxiv.org/abs/2610.12911) — delimited continuations, Prospero supervision, synchronous RPC wait-cycle exclusion, and scheduler contracts.
