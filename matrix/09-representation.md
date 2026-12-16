# Clause 9: Representation and regions — Contract Matrix

> Live compiler contract matrix rendered from `spine/` (240 entries, latest Set 0235) · [Normative Spec](../spec/09-representation.md) · [Diagnostics Catalog](../spec/diagnostics-catalog.md)

Memory regions, lifetimes, arenas, borrowing, and physical layout contracts.

## 9.1 Memory regions and arenas (`sec.representation.regions`)

### Vocabulary

| Anchor | Set | Term | Key | Definition |
|---|---:|---|---|---|
| [[9.1.1/1]](../spec/09-representation.md#term.region) | 0167 | **memory region** | `term.region` | A compile-time storage classification (`Stack`, `Arena`, `Peripheral`, `Sram`, or `Flash`) governing allocation strategy, access semantics, and lifetime without source lifetime annotations. |
| [[9.1.2/1]](../spec/09-representation.md#term.region.stack) | 0167 | **Stack** | `term.region.stack` | The memory region for thread-local automatic storage whose lifetime is bounded by its lexical scope. |
| [[9.1.3/1]](../spec/09-representation.md#term.region.arena) | 0167 | **Arena** | `term.region.arena` | The memory region for O(1) bump-allocated bulk storage reclaimed together at arena reset or scope exit. |
| [[9.1.4/1]](../spec/09-representation.md#term.region.peripheral) | 0167 | **Peripheral** | `term.region.peripheral` | The memory region for non-cacheable volatile memory-mapped I/O accessed through declared device handles. |
| [[9.1.5/1]](../spec/09-representation.md#term.region.sram) | 0167 | **Sram** | `term.region.sram` | The memory region for cacheable general-purpose RAM and mutable program-lifetime static storage. |
| [[9.1.6/1]](../spec/09-representation.md#term.region.flash) | 0167 | **Flash** | `term.region.flash` | The memory region for read-only program memory holding immutable program-lifetime values and tables. |
| [[9.1.7/1]](../spec/09-representation.md#term.arena-floor) | 0223 | **arena floor** | `term.arena-floor` | The reserved offset-`0` read-only sentinel size of an Arena region hosting collection nodes (`List`, `Map`, or `Set`), equal to the largest hosted sentinel image size, or `0` when the arena hosts no such collection type. |

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[9.1.1/2]](../spec/09-representation.md#rule.region.lifetime-containment) | 0167 | `rule.region.lifetime-containment` | program | **SHALL NOT** | [`CLEF7027`](../spec/diagnostics-catalog.md#CLEF7027) | A program SHALL NOT let a view, reference, or value outlive the memory region that backs its storage, or use it outside that region's extent. |
| [[9.1.1/3]](../spec/09-representation.md#rule.region.target-reachability) | 0167 | `rule.region.target-reachability` | program | **SHALL NOT** | [`CLEF7028`](../spec/diagnostics-catalog.md#CLEF7028) | A program SHALL NOT use a memory region construct (such as Arena or Peripheral) that is not provided by the selected target. |
| [[9.1.6/2]](../spec/09-representation.md#rule.region.flash-read-only) | 0167 | `rule.region.flash-read-only` | program | **SHALL NOT** | [`CLEF4029`](../spec/diagnostics-catalog.md#CLEF4029) | A program SHALL NOT write to storage placed in the Flash region. |
| [[9.1.3/2]](../spec/09-representation.md#rule.arena.supplied) | 0167 | `rule.arena.supplied` | implementation | **SHALL** | — | On targets supporting the Arena region, the implementation SHALL supply `Arena.fromArray`, `Arena.alloc`, `Arena.allocFill`, `Arena.allocInit`, `Arena.remaining`, and `Arena.reset`. |
| [[9.1.3/3]](../spec/09-representation.md#rule.arena.backing-alignment) | 0167 | `rule.arena.backing-alignment` | program | **SHALL NOT** | [`CLEF7026`](../spec/diagnostics-catalog.md#CLEF7026) | A program SHALL NOT pass an external backing array to `Arena.fromArray` whose alignment is smaller than the alignment required by the Arena region's allocations. |
| [[9.1.3/4]](../spec/09-representation.md#rule.arena.alloc-zero-inhabited) | 0167 | `rule.arena.alloc-zero-inhabited` | program | **SHALL NOT** | [`CLEF7025`](../spec/diagnostics-catalog.md#CLEF7025) | A program SHALL NOT call `Arena.alloc` for an element static type that is not zero-inhabited. |
| [[9.1.1/4]](../spec/09-representation.md#rule.memory.deterministic-region-lifecycle) | 0222 | `rule.memory.deterministic-region-lifecycle` | implementation | **SHALL** | — | On native compilation targets, the implementation SHALL reclaim Stack storage automatically when its defining lexical scope exits, reclaim Arena allocations in bulk on arena reset or enclosing region exit, and instantiate Sram and Flash program-lifetime storage once without freeing it during program execution. |
| [[9.1.1/5]](../spec/09-representation.md#rule.memory.hosted-dynamic-owner-drop) | 0222 | `rule.memory.hosted-dynamic-owner-drop` | implementation | **SHALL** | — | On hosted native compilation targets that provide a heap allocator, the implementation SHALL allocate genuinely dynamic values under single static ownership (exclusive fractional permission `1`, with zero garbage collection and zero reference counting) and emit deterministic single-`free` reclamation at the unique owner's exit (allowing structured read-only sharing across `and!` joins under fractional permission splitting and recombination; host garbage-collected placement applies only on JSIR). |
| [[9.1.1/6]](../spec/09-representation.md#rule.memory.no-dynamic-on-heap-free) | 0222 | `rule.memory.no-dynamic-on-heap-free` | program | **SHALL NOT** | [`CLEF7027`](../spec/diagnostics-catalog.md#CLEF7027) | On native compilation targets that provide no heap allocator, a program SHALL NOT require dynamic-extent allocation beyond Stack, Arena, and Sram/Flash storage. |
| [[9.1.8/1]](../spec/09-representation.md#rule.memory.hosted-dynamic-ownership-recombined) | 0222 | `rule.memory.hosted-dynamic-ownership-recombined` | program | **SHALL NOT** | [`CLEF7012`](../spec/diagnostics-catalog.md#CLEF7012) | On hosted native compilation targets, a program SHALL NOT allow a dynamic-extent owned heap allocation to leak or retain an un-recombined alias or split fractional permission such that exclusive ownership (`1`) cannot be statically established at owner exit for deterministic single-`free` reclamation. |
| [[9.1.3/5]](../spec/09-representation.md#rule.arena.alloc-aligned) | 0223 | `rule.arena.alloc-aligned` | implementation | **SHALL** | — | On targets supporting the Arena region, the implementation SHALL supply `Arena.allocAligned : byref<Arena> -> int -> int -> View<'T>`, enforcing positive power-of-two byte alignment, `ZeroInhabited('T)` (as for `Arena.alloc`), and contributing the requested alignment to the arena's required backing alignment. |
| [[9.1.7/2]](../spec/09-representation.md#rule.arena.floor-sentinel) | 0223 | `rule.arena.floor-sentinel` | implementation | **SHALL** | — | The implementation SHALL initialize an Arena region's `Position` at its arena floor, protect the offset-`0` sentinel slot below the floor with read-only access kind, ensure no allocation returns an offset below the floor, and make `Arena.reset` restore `Position` to the arena floor rather than `0`. |
| [[9.1.3/6]](../spec/09-representation.md#rule.arena.reset-invalidates-views) | 0223 | `rule.arena.reset-invalidates-views` | program | **SHALL NOT** | [`CLEF7027`](../spec/diagnostics-catalog.md#CLEF7027) | A program SHALL NOT read from or write through a view or borrowed reference allocated from an Arena region after an `Arena.reset` call has reclaimed that arena's prior allocations. |
| [[9.1.8/2]](../spec/09-representation.md#rule.arena.alloc-capacity-required) | 0223 | `rule.arena.alloc-capacity-required` | implementation | **SHALL** | — | The implementation SHALL supply `Arena.alloc`, `Arena.allocFill`, `Arena.allocInit`, and `Arena.allocAligned` as partial operations whose non-negative count (`n >= 0`), positive power-of-two alignment (for `allocAligned`), and remaining-capacity (`alignUp(Position, align) + bytes <= Capacity`) obligations are enforced as required proofs, emitting no runtime exception. |
| [[9.1.3/7]](../spec/09-representation.md#rule.arena.try-alloc-supplied) | 0223 | `rule.arena.try-alloc-supplied` | implementation | **SHALL** | — | On targets supporting the Arena region, the implementation SHALL also supply total fallible allocation operations `Arena.tryAlloc`, `Arena.tryAllocFill`, `Arena.tryAllocInit`, and `Arena.tryAllocAligned` returning `Option<View<'T>>`, yielding `None` without advancing `Position` when remaining capacity is insufficient while still checking `ZeroInhabited('T)` and backing alignment statically. |
| [[9.1.8/3]](../spec/09-representation.md#rule.placement.general-four-point-lattice) | 0225 | `rule.placement.general-four-point-lattice` | implementation | **SHALL** | — | The implementation SHALL place every value (`array`, `string`, `ref`, record, union, lazy value, closure, and collection node) by compile-time escape analysis without source lifetime annotations according to the four-point lifetime lattice: Stack for scope-bounded values, Arena for region-bounded values, Sram (mutable) or Flash (immutable) for program-lifetime values, and hosted-native single-owner heap (or host garbage collection on JSIR) for dynamic-extent values. |
| [[9.1.8/4]](../spec/09-representation.md#rule.placement.inline-caller-frame-lifting) | 0225 | `rule.placement.inline-caller-frame-lifting` | implementation | **SHALL** | — | Where an inline definition is expanded transparently at a call site, the implementation SHALL place scope-bounded Stack allocations created inside its body in the caller's stack frame so any view or string returned over that storage remains within the caller's lifetime without heap allocation. |
| [[9.1.3/8]](../spec/09-representation.md#rule.placement.implicit-scoped-arena) | 0225 | `rule.placement.implicit-scoped-arena` | implementation | **SHALL** | — | Where compile-time escape analysis classifies a persistent collection (`List`, `Map`, or `Set`) or other region-bounded value without an explicit `Arena` argument as region-bounded, the implementation SHALL automatically instantiate an implicit scoped Arena region at the enclosing region boundary and reclaim it in bulk when that region exits. |

### Diagnostics Index

| Code | Set | Key | Raised By | Meaning |
|---|---:|---|---|---|
| **[`CLEF7027`](../spec/diagnostics-catalog.md#CLEF7027)** | 0167 | `diag.region.escapes-lifetime` | `rule.region.lifetime-containment`, `rule.closure.escape-lattice`, `rule.memory.no-dynamic-on-heap-free`, `rule.arena.reset-invalidates-views` | A view, reference, or storage handle outlives the memory region that backs it. |
| **[`CLEF7028`](../spec/diagnostics-catalog.md#CLEF7028)** | 0167 | `diag.region.unavailable-on-target` | `rule.region.target-reachability` | A program uses a memory region construct that the selected target does not provide. |
| **[`CLEF7025`](../spec/diagnostics-catalog.md#CLEF7025)** | 0167 | `diag.CCS8530` | `rule.arena.alloc-zero-inhabited`, `rule.array.zero-create.zero-inhabited` | Zero-initialization is requested for a type that is not zero-inhabited (`ZeroInhabited` does not hold). |
| **[`CLEF7026`](../spec/diagnostics-catalog.md#CLEF7026)** | 0167 | `diag.CCS8534` | `rule.arena.backing-alignment` | `Arena.fromArray` wraps an external backing array whose alignment cannot satisfy the arena's required allocation alignment. |

## 9.2 Actors, synchronous RPC, and the scheduler contract (`sec.representation.concurrency`)

### Vocabulary

| Anchor | Set | Term | Key | Definition |
|---|---:|---|---|---|
| [[9.2.1/1]](../spec/09-representation.md#term.actor) | 0173 | **actor** | `term.actor` | An isolated concurrent entity with a mailbox and private state that communicates by message passing and executes one actor turn at a time. |
| [[9.2.2/1]](../spec/09-representation.md#term.actor.turn) | 0173 | **actor turn** | `term.actor.turn` | The execution of an actor from one scheduling resume event to its next suspension, completion, or fault. |
| [[9.2.3/1]](../spec/09-representation.md#term.scheduler) | 0173 | **scheduler** | `term.scheduler` | The implementation component (Ariel) that dispatches ready actors for execution under the supervision of Prospero without exposing a user-addressable language API. |
| [[9.2.4/1]](../spec/09-representation.md#term.wait-class) | 0173 | **wait classification** | `term.wait-class` | The compile-time deadlock-freedom classification (`AcyclicStatic`, `OrderedCyclic`, or `Unresolved`) assigned to a synchronous inter-actor call from the program's wait-for graph. |
| [[9.2.5/1]](../spec/09-representation.md#term.delimited-continuation) | 0228 | **delimited continuation** | `term.delimited-continuation` | A flat, compiler-settled suspension frame (`DContHandle<'Yield, 'Resume, 'Result>`) carrying a bounded discriminant, static capture offsets, and atomic `cutClaim` ownership that backs `async`, `Actor.receive ()`, and synchronous RPC waits. |
| [[9.2.6/1]](../spec/09-representation.md#term.reply-token) | 0228 | **reply token** | `term.reply-token` | A linear capability `ReplyToken<'Reply>` naming one epoch-keyed `replyTable` entry for an outstanding synchronous RPC call, consumed exactly once by replying or by callee fault resolution. |
| [[9.2.7/1]](../spec/09-representation.md#term.control-plane-record) | 0203 | **control-plane event record** | `term.control-plane-record` | A bounded, wait-free, allocation-free diagnostic record (typically a ring buffer) written by the scheduler and control plane to record faults, budget exhaustions, restarts, retirements, escalations, quarantine decisions, admission-refusal counts, and reset causes without entering the actor message fabric. |
| [[9.2.8/1]](../spec/09-representation.md#term.last-words-region) | 0203 | **last-words region** | `term.last-words-region` | A no-init memory region preserved across hardware reset on a freestanding platform, read together with the hardware reset cause on next boot before the supervision tree is armed. |
| [[9.2.9/1]](../spec/09-representation.md#term.supervision-domain) | 0227 | **supervision domain** | `term.supervision-domain` | A bounded group of actors governed by Prospero's non-blocking control plane (`ControlPlane`), closed lifecycle state machine (`SlotState`), dual handles (`ActorRef<'Msg>` and `IncarnationToken`), restart strategies, and two-stage quiescence. |
| [[9.2.10/1]](../spec/09-representation.md#term.platform-async-boundary) | 0227 | **PlatformAsync boundary** | `term.platform-async-boundary` | The three-operation witness boundary (`submit`, `cancel`, `onComplete`) through which every asynchronous external operation armed by an actor (I/O, DMA, timer, or host promise) is quiesced without blocking. |
| [[9.2.11/1]](../spec/09-representation.md#term.pat-protocol) | 0229 | **Pat protocol** | `term.pat-protocol` | An optional commutative mailbox protocol over the message tags of an actor's message type, pairing `!Tag` send obligations and `?Tag` receive capabilities under compile-time finite multiplicity bounds discharged as erased `QF_LIA` ghost state. |

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[9.2.3/2]](../spec/09-representation.md#rule.scheduler.not-user-addressable) | 0173 | `rule.scheduler.not-user-addressable` | implementation | **SHALL NOT** | — | The implementation SHALL NOT expose a language-level API permitting user programs to address the scheduler directly. |
| [[9.2.2/2]](../spec/09-representation.md#rule.scheduler.turn-atomic) | 0173 | `rule.scheduler.turn-atomic` | implementation | **SHALL** | — | The implementation SHALL run each actor turn to completion without scheduler preemption, mid-turn migration, or interleaving another turn of the same actor, reporting any turn-budget exhaustion to the supervisor as a fault. |
| [[9.2.3/3]](../spec/09-representation.md#rule.scheduler.fairness) | 0173 | `rule.scheduler.fairness` | implementation | **SHALL** | — | The implementation SHALL dispatch every ready actor within a finite number of scheduling events under its declared assumption manifest. |
| [[9.2.3/4]](../spec/09-representation.md#rule.scheduler.control-plane-immunity) | 0173 | `rule.scheduler.control-plane-immunity` | implementation | **SHALL NOT** | — | The implementation SHALL NOT allow bounded data-plane exhaustion (mailboxes, envelopes, or channels) to block control-plane supervision actions, or buffer on a sender's side of a boundary to mask receiver exhaustion. |
| [[9.2.3/5]](../spec/09-representation.md#rule.scheduler.no-cross-domain-dispatch) | 0173 | `rule.scheduler.no-cross-domain-dispatch` | implementation | **SHALL NOT** | — | The implementation SHALL NOT make a turn-granularity dispatch decision across a latency domain boundary. |
| [[9.2.4/2]](../spec/09-representation.md#rule.rpc.deadlock-refused) | 0173 | `rule.rpc.deadlock-refused` | program | **SHALL NOT** | [`CLEF7009`](../spec/diagnostics-catalog.md#CLEF7009) | A program SHALL NOT write a synchronous inter-actor call proved to permit simultaneous cyclic blocking without an explicit supervised contract, or declare an explicit `[<RpcPriority>]` that contradicts required blocking dependencies. |
| [[9.2.4/3]](../spec/09-representation.md#rule.rpc.unresolved-supervised) | 0173 | `rule.rpc.unresolved-supervised` | implementation | **SHALL** | [`CLEF7010`](../spec/diagnostics-catalog.md#CLEF7010) | Where a synchronous inter-actor call has wait classification `Unresolved`, the implementation SHALL emit a diagnostic naming the missing justification and lower the call to supervised execution governed by a timeout. |
| [[9.2.7/2]](../spec/09-representation.md#rule.observability.bounded-wait-free-record) | 0203 | `rule.observability.bounded-wait-free-record` | implementation | **SHALL** | — | The implementation SHALL provide a bounded control-plane event record whose writes are wait-free, allocation-free, permitted from the control plane's own execution context (including Handler mode on freestanding targets), and lossy by overwriting the oldest entries on overflow, covering at minimum turn faults, budget exhaustions, restarts, retirements, escalations, quarantine decisions, admission-refusal counts, and entry or reset causes. |
| [[9.2.3/6]](../spec/09-representation.md#rule.observability.no-message-fabric-traffic) | 0203 | `rule.observability.no-message-fabric-traffic` | implementation | **SHALL NOT** | — | The scheduler and control plane SHALL NOT generate actor message-fabric traffic to observe themselves, nor make any control-plane action depend on the acceptance of a control-plane event record entry. |
| [[9.2.7/3]](../spec/09-representation.md#rule.observability.drain-actor-unprivileged) | 0203 | `rule.observability.drain-actor-unprivileged` | implementation | **SHALL NOT** | — | Where an implementation exposes a control-plane event record through a telemetry drain actor, that drain actor SHALL NOT hold supervision or dispatch authority, be dispatched when no consumer is registered, or affect scheduler progress if it fails. |
| [[9.2.8/2]](../spec/09-representation.md#rule.observability.last-words-reset-region) | 0203 | `rule.observability.last-words-reset-region` | implementation | **SHOULD** | — | A freestanding implementation SHOULD preserve a last-words region across reset so the previous run's control-plane event record is readable together with the reset cause at next boot before the supervision tree is armed. |
| [[9.2.9/2]](../spec/09-representation.md#rule.prospero.lifecycle-vocabulary-and-transitions) | 0227 | `rule.prospero.lifecycle-vocabulary-and-transitions` | implementation | **SHALL** | — | Within a supervision domain, the implementation SHALL supply the closed `: struct` lifecycle unions (`SlotState`, `StopSeverity`, `IncarnationFate`, `RpcFault`, `RpcOwnedFault<'Req>`, `RestartStrategy`, `SupervisorDirective`, `ControlEventKind`, and `CancelResult`, with payload-free unions `ZeroInhabited` at case `0`), enforce monotone `StopSeverity`, single atomic first-claim `IncarnationFate`, absorbing `SlotRetired`, and permit only the admitted `SlotState` transitions. |
| [[9.2.9/3]](../spec/09-representation.md#rule.prospero.dual-handles-and-epoch) | 0227 | `rule.prospero.dual-handles-and-epoch` | implementation | **SHALL** | — | The implementation SHALL distinguish slot-stable `ActorRef<'Msg>` from incarnation-pinned `IncarnationToken` (both carrying `BootEpoch >= 1` and therefore non-`ZeroInhabited`), persist and increment `BootEpoch` across reset, and check `(BootEpoch, Gen)` on every incarnation-bound delivery, reply, resumption, or completion, dropping stale tokens without effect. |
| [[9.2.9/4]](../spec/09-representation.md#rule.prospero.stale-incarnation-refused) | 0227 | `rule.prospero.stale-incarnation-refused` | program | **SHALL NOT** | [`CLEF7033`](../spec/diagnostics-catalog.md#CLEF7033) | A program SHALL NOT use an incarnation-pinned value in a supervision domain where compile-time analysis establishes that the incarnation it names has already ended. |
| [[9.2.9/5]](../spec/09-representation.md#rule.prospero.control-plane-isolation) | 0227 | `rule.prospero.control-plane-isolation` | implementation | **SHALL** | — | The implementation SHALL lay out a supervision domain's `ControlPlane` as a `noCopy`, cache-line-aligned structure-of-arrays placed outside every actor Arena region (with `BitPacked` per-slot headers and `Selected`-width `int` indices), prohibit direct user-code access to it, and advance it exclusively via a pure, non-blocking `prosperoStep` on the elevated control-plane context. |
| [[9.2.9/6]](../spec/09-representation.md#rule.prospero.no-data-plane-contention) | 0227 | `rule.prospero.no-data-plane-contention` | program | **SHALL NOT** | [`CLEF7034`](../spec/diagnostics-catalog.md#CLEF7034) | A control-plane step path in a supervision domain SHALL NOT block, allocate, send through the message fabric, or contend for bounded data-plane capacity shared with actor turns. |
| [[9.2.9/7]](../spec/09-representation.md#rule.prospero.gen-wrap-bounded) | 0227 | `rule.prospero.gen-wrap-bounded` | program | **SHALL NOT** | [`CLEF7029`](../spec/diagnostics-catalog.md#CLEF7029) | A supervision domain declaration SHALL NOT omit both a `QF_LIA` proof that `wrapHorizon` covers the deployment horizon and permanent saturation of `Gen` to `SlotRetired` (so `Gen` never wraps to a value held by a live `IncarnationToken`). |
| [[9.2.9/8]](../spec/09-representation.md#rule.prospero.two-stage-quiescence) | 0227 | `rule.prospero.two-stage-quiescence` | implementation | **SHALL** | — | Before restarting or retiring a quarantined slot in a supervision domain, the implementation SHALL complete non-blocking two-stage quiescence without waiting: Stage 1 draining the active turn and claiming suspended cuts via atomic `cutClaim`, followed by Stage 2 canceling external edges until `teardownCount = 0`, finalizing `TeardownLedger` handles, draining the mailbox, running the disjoint abort drop map, and resetting the actor's frame and arena. |
| [[9.2.9/9]](../spec/09-representation.md#rule.prospero.foreign-handle-confinement) | 0227 | `rule.prospero.foreign-handle-confinement` | program | **SHALL NOT** | [`CLEF7030`](../spec/diagnostics-catalog.md#CLEF7030) | A program SHALL NOT let a foreign handle recorded in an actor incarnation's `TeardownLedger` escape its single owning actor via a message, shared region, or another actor's frame. |
| [[9.2.10/2]](../spec/09-representation.md#rule.prospero.platform-async-quiescence) | 0227 | `rule.prospero.platform-async-quiescence` | program | **SHALL NOT** | [`CLEF7032`](../spec/diagnostics-catalog.md#CLEF7032) | A binding implementing the PlatformAsync boundary SHALL NOT block in `cancel`, nor permit `onComplete` to fire after `cancel` returned `QuiescedNow` or more than once per `submit`. |
| [[9.2.9/10]](../spec/09-representation.md#rule.prospero.reserve-commit-sends) | 0227 | `rule.prospero.reserve-commit-sends` | implementation | **SHALL** | — | The implementation SHALL realize bounded actor sends in a supervision domain as two-phase reserve/commit/release (refusing immediately with `RpcAdmissionRefused` / `EvtAdmissionRefused` when credit is exhausted without sender-side buffering, committing each reservation at most once, and freeing the slab slot strictly before returning credit) and keep at most one ready entry per actor in a dispatch queue. |
| [[9.2.2/3]](../spec/09-representation.md#rule.prospero.turn-fuel-opaque-ffi) | 0227 | `rule.prospero.turn-fuel-opaque-ffi` | program | **SHALL NOT** | [`CLEF7031`](../spec/diagnostics-catalog.md#CLEF7031) | An actor turn (whose deterministic logical fuel is checked at loop back-edges, recursive SCC entries, and pre-FFI calls and elided where `decreases` and `invariant` prove termination) SHALL NOT invoke opaque foreign code with unproved fuel unless the target profile declares a hardware or OS watchdog backstop. |
| [[9.2.5/2]](../spec/09-representation.md#rule.dcont.supplied) | 0228 | `rule.dcont.supplied` | implementation | **SHALL** | — | The implementation SHALL supply in scope the delimited continuation primitives `DCont.create`, `DCont.yieldCut`, `DCont.step`, `DCont.clone`, and `DCont.abort`, saturating to flat frames dispatched via `scf.index_switch` with zero casts. |
| [[9.2.5/3]](../spec/09-representation.md#rule.dcont.vc-state) | 0228 | `rule.dcont.vc-state` | program | **SHALL NOT** | [`CLEF7035`](../spec/diagnostics-catalog.md#CLEF7035) | A delimited continuation frame SHALL NOT write a discriminant literal outside `[0, N + 1]` (`VC-STATE`). |
| [[9.2.5/4]](../spec/09-representation.md#rule.dcont.vc-one) | 0228 | `rule.dcont.vc-one` | program | **SHALL NOT** | [`CLEF7036`](../spec/diagnostics-catalog.md#CLEF7036) | A suspended delimited continuation frame SHALL NOT be consumed more than once or touched by a competing resumption/retirement path without winning its single atomic `cutClaim` first-claim (`VC-ONE`). |
| [[9.2.5/5]](../spec/09-representation.md#rule.dcont.vc-multi) | 0228 | `rule.dcont.vc-multi` | program | **SHALL NOT** | [`CLEF7037`](../spec/diagnostics-catalog.md#CLEF7037) | A multi-shot delimited continuation frame SHALL NOT capture a slot outside the immutable `PureCopyable` whitelist (holding no linear resource, `pi = 1` region, foreign handle, or reply token), nor be declared on an actor frame (`VC-MULTI`). |
| [[9.2.5/6]](../spec/09-representation.md#rule.dcont.vc-abort-drop) | 0228 | `rule.dcont.vc-abort-drop` | program | **SHALL NOT** | [`CLEF7038`](../spec/diagnostics-catalog.md#CLEF7038) | A delimited continuation abort drop map SHALL NOT omit any live standalone `pi = 1` memory region at a cut or overlap the actor's `TeardownLedger` (`VC-ABORT-DROP`). |
| [[9.2.1/2]](../spec/09-representation.md#rule.rpc.operations-supplied) | 0228 | `rule.rpc.operations-supplied` | implementation | **SHALL** | — | The implementation SHALL supply in scope `Actor.tell` (`<!`), `Actor.receive`, `Actor.postAndReply`, `Actor.postAndReplyContract`, `Actor.postAndReplyWithPriority`, `Actor.postAndReplySupervised`, and `Actor.tryPostAndReplyOwned` (returning unconsumed linear requests in `RpcOwnedFault<'Req>`), while rejecting retired `[<RpcPriority>]` and `[<SupervisedRpc>]` attributes (`CCS0040`). |
| [[9.2.1/3]](../spec/09-representation.md#rule.rpc.dependent-reply-contracts) | 0228 | `rule.rpc.dependent-reply-contracts` | implementation | **SHALL** | — | For `Actor.postAndReplyContract` (and erased `require`/`ensure` contracts on synchronous RPC calls), the implementation SHALL require the caller to prove the request predicate, require the callee to discharge the request-reply predicate at every `ReplyToken.reply`, allow the caller to assume it in the `Ok` arm, and erase both predicates with zero runtime instructions. |
| [[9.2.6/2]](../spec/09-representation.md#rule.rpc.reply-token-consumed) | 0228 | `rule.rpc.reply-token-consumed` | program | **SHALL NOT** | [`CLEF7039`](../spec/diagnostics-catalog.md#CLEF7039) | A callee RPC handler path SHALL NOT terminate without consuming its linear reply token (by replying or via callee fault resolution). |
| [[9.2.6/3]](../spec/09-representation.md#rule.rpc.reply-token-no-double-use) | 0228 | `rule.rpc.reply-token-no-double-use` | program | **SHALL NOT** | [`CLEF7040`](../spec/diagnostics-catalog.md#CLEF7040) | A callee RPC handler SHALL NOT consume its linear reply token more than once along any execution path. |
| [[9.2.6/4]](../spec/09-representation.md#rule.rpc.exact-once-resolution) | 0228 | `rule.rpc.exact-once-resolution` | implementation | **SHALL** | — | The implementation SHALL resolve each epoch-keyed `replyTable` entry at most once via a single atomic first-claim among callee reply, timeout expiry (returning `Error RpcTimeout` / `RpcOwnedTimeout` to the caller without faulting the caller), and callee fault (routing to the callee's supervisor and returning the corresponding `RpcFault` value to the caller). |
| [[9.2.1/4]](../spec/09-representation.md#rule.actor.dynamic-spawn) | 0229 | `rule.actor.dynamic-spawn` | implementation | **SHALL** | — | The implementation SHALL supply `Actor.spawn` and `Actor.spawnState` bounded by the supervision domain's manifest `maxActors`, claiming a vacant slot via a single atomic first-claim, returning `Error RpcAdmissionRefused` immediately without blocking, retrying, growing the control plane, evicting occupied slots, or contending with reserved control-plane capacity when no slot is vacant, and exposing only `ActorRef<'Msg>` to user code. |
| [[9.2.1/5]](../spec/09-representation.md#rule.actor.arm-timer) | 0229 | `rule.actor.arm-timer` | implementation | **SHALL** | — | The implementation SHALL supply `Actor.armTimer : int<ms> -> int -> int` lowering a standalone asynchronous timer as a `TimerExpiry` resumption edge bound to the arming incarnation and governed by quiescence, dropping and counting any stale-token expiry. |
| [[9.2.11/2]](../spec/09-representation.md#rule.pat-protocol.star-free) | 0229 | `rule.pat-protocol.star-free` | program | **SHALL NOT** | [`CLEF7041`](../spec/diagnostics-catalog.md#CLEF7041) | A program SHALL NOT declare a Pat protocol containing an unbounded `*` repetition or any multiplicity domain without a compile-time finite upper bound decidable in `QF_LIA`. |
| [[9.2.11/3]](../spec/09-representation.md#rule.pat-protocol.ghost-state-erased) | 0229 | `rule.pat-protocol.ghost-state-erased` | program | **SHALL NOT** | [`CLEF5001`](../spec/diagnostics-catalog.md#CLEF5001) | A program SHALL NOT reference the `prove let` ghost state of a Pat protocol from executable code (the implementation erases protocol state completely before lowering with zero runtime storage or instructions). |
| [[9.2.11/4]](../spec/09-representation.md#rule.pat-protocol.multiset-conformance) | 0229 | `rule.pat-protocol.multiset-conformance` | program | **SHALL NOT** | [`CLEF7042`](../spec/diagnostics-catalog.md#CLEF7042) | A program SHALL NOT violate a declared Pat protocol by exceeding a `!` send bound, receiving without a matching `?` capability, ending a path with an undischarged obligation, or relying on a send advancing protocol state on its `Error RpcAdmissionRefused` branch (only the `Ok` admission branch advances protocol state). |
| [[9.2.11/5]](../spec/09-representation.md#rule.pat-protocol.selective-receive-table) | 0229 | `rule.pat-protocol.selective-receive-table` | program | **SHALL NOT** | [`CLEF7043`](../spec/diagnostics-catalog.md#CLEF7043) | A program SHALL NOT construct a selective receive over a Pat protocol whose per-tag O(1) dispatch table contains duplicate, overlapping, or out-of-range message tag discriminants. |
| [[9.2.11/6]](../spec/09-representation.md#rule.pat-protocol.control-plane-failure-only) | 0229 | `rule.pat-protocol.control-plane-failure-only` | implementation | **SHALL NOT** | — | The implementation SHALL NOT synthesize data-plane failure messages for a Pat protocol or consume mailbox capacity on peer failure (peer failure is observed strictly through the control plane). |
| [[9.2.3/7]](../spec/09-representation.md#rule.scheduler.deterministic-replay-capture) | 0231 | `rule.scheduler.deterministic-replay-capture` | implementation | **SHALL** | — | In deterministic replay mode, the implementation SHALL capture admission outcomes, dispatch order, winning `IncarnationFate` and `cutClaim` first-claims, `replyTable` resolutions, restart-intensity decisions, and external inputs (completions, interrupts, and timer expiries) so replaying that sequence reproduces execution exactly, without needing to capture deterministic logical turn fuel. |
| [[9.2.1/6]](../spec/09-representation.md#rule.runtime.internal-carrier-confinement) | 0231 | `rule.runtime.internal-carrier-confinement` | program | **SHALL NOT** | [`CLEF1001`](../spec/diagnostics-catalog.md#CLEF1001) | A program outside `Clef.Core` SHALL NOT directly reference the compiler-internal runtime carrier modules `DContRuntime`, `ActorRuntime`, or `IncrementalRuntime`. |
| [[9.2.1/7]](../spec/09-representation.md#rule.actor.run-system-boundary) | 0231 | `rule.actor.run-system-boundary` | implementation | **SHALL** | — | The implementation SHALL supply `Actor.runSystem : int -> (unit -> 'T) -> 'T` at the supervision-domain host boundary to boot a domain without granting actor turns any scheduling authority through it. |

### Diagnostics Index

| Code | Set | Key | Raised By | Meaning |
|---|---:|---|---|---|
| **[`CLEF7009`](../spec/diagnostics-catalog.md#CLEF7009)** | 0173 | `diag.rpc.deadlock-cycle` | `rule.rpc.deadlock-refused` | A synchronous inter-actor call participates in a cycle proved to permit simultaneous blocking without an explicit supervised contract, or declares an `[<RpcPriority>]` contradicting required blocking dependencies. |
| **[`CLEF7010`](../spec/diagnostics-catalog.md#CLEF7010)** | 0173 | `diag.rpc.unresolved-wait` | `rule.rpc.unresolved-supervised` | A synchronous inter-actor call has unresolved routing or an unproved candidate wait cycle and lowers to supervised timeout execution. |
| **[`CLEF7029`](../spec/diagnostics-catalog.md#CLEF7029)** | 0227 | `diag.CCS8370` | `rule.prospero.gen-wrap-bounded` | Neither the generation wrap horizon bound nor permanent saturation to `SlotRetired` is established for a supervision domain. |
| **[`CLEF7030`](../spec/diagnostics-catalog.md#CLEF7030)** | 0227 | `diag.CCS8371` | `rule.prospero.foreign-handle-confinement` | A foreign handle owned by an actor incarnation's `TeardownLedger` escapes its owning actor (sent in a message, stored in a shared region, or captured by another actor's frame). |
| **[`CLEF7031`](../spec/diagnostics-catalog.md#CLEF7031)** | 0227 | `diag.CCS8372` | `rule.prospero.turn-fuel-opaque-ffi` | An actor turn invokes opaque foreign code whose logical fuel cannot be proved with no declared hardware or OS watchdog backstop for the target profile. |
| **[`CLEF7032`](../spec/diagnostics-catalog.md#CLEF7032)** | 0227 | `diag.CCS8373` | `rule.prospero.platform-async-quiescence` | A `PlatformAsync` binding path can deliver `onComplete` after reported quiescence (`QuiescedNow`) or more than once for a single `submit`. |
| **[`CLEF7033`](../spec/diagnostics-catalog.md#CLEF7033)** | 0227 | `diag.CCS8374` | `rule.prospero.stale-incarnation-refused` | An incarnation-pinned value (such as an `IncarnationToken`) is used after the incarnation it names has ended. |
| **[`CLEF7034`](../spec/diagnostics-catalog.md#CLEF7034)** | 0227 | `diag.CCS8375` | `rule.prospero.no-data-plane-contention` | A Prospero control-plane step or spawn admission path contends for bounded data-plane capacity. |
| **[`CLEF7035`](../spec/diagnostics-catalog.md#CLEF7035)** | 0228 | `diag.CCS8364` | `rule.dcont.vc-state` | A store to a `DCont` frame discriminant writes a value outside `[0, N + 1]` (`VC-STATE`). |
| **[`CLEF7036`](../spec/diagnostics-catalog.md#CLEF7036)** | 0228 | `diag.CCS8365` | `rule.dcont.vc-one` | A suspended `DCont` frame can be resumed, or both resumed and retired, more than once without establishing the atomic `cutClaim` first-claim (`VC-ONE`). |
| **[`CLEF7037`](../spec/diagnostics-catalog.md#CLEF7037)** | 0228 | `diag.CCS8366` | `rule.dcont.vc-multi` | A declared multi-shot `DCont` frame captures a slot outside the `PureCopyable` whitelist, or multi-shot is declared on an actor frame (`VC-MULTI`). |
| **[`CLEF7038`](../spec/diagnostics-catalog.md#CLEF7038)** | 0228 | `diag.CCS8367` | `rule.dcont.vc-abort-drop` | A `DCont` `VC-ABORT-DROP` drop map omits a live standalone `pi = 1` region or overlaps the actor's `TeardownLedger`. |
| **[`CLEF7039`](../spec/diagnostics-catalog.md#CLEF7039)** | 0228 | `diag.CCS8368` | `rule.rpc.reply-token-consumed` | A callee RPC handler path terminates without consuming its linear `ReplyToken<'Reply>`. |
| **[`CLEF7040`](../spec/diagnostics-catalog.md#CLEF7040)** | 0228 | `diag.CCS8369` | `rule.rpc.reply-token-no-double-use` | A callee RPC handler consumes its linear `ReplyToken<'Reply>` more than once on some path. |
| **[`CLEF7041`](../spec/diagnostics-catalog.md#CLEF7041)** | 0229 | `diag.CCS8376` | `rule.pat-protocol.star-free` | A Pat mailbox protocol uses an unbounded `*` repetition or a non-finite multiplicity domain, leaving the decidable `QF_LIA` fragment. |
| **[`CLEF7042`](../spec/diagnostics-catalog.md#CLEF7042)** | 0229 | `diag.CCS8377` | `rule.pat-protocol.multiset-conformance` | A send or receive violates a declared bounded `!`/`?` Pat mailbox protocol multiset constraint, ends with an undischarged obligation, or assumes an un-admitted (`Error RpcAdmissionRefused`) send advanced the protocol state. |
| **[`CLEF7043`](../spec/diagnostics-catalog.md#CLEF7043)** | 0229 | `diag.CCS8378` | `rule.pat-protocol.selective-receive-table` | A Pat selective-receive tag dispatch table contains a duplicate, overlapping, or out-of-range message tag discriminant. |

## 9.3 Foreign boundaries and BAREWire interchange (`sec.representation.boundaries`)

### Vocabulary

| Anchor | Set | Term | Key | Definition |
|---|---:|---|---|---|
| [[9.3.1/1]](../spec/09-representation.md#term.ffi-boundary) | 0172 | **FFI boundary** | `term.ffi-boundary` | The interface between interior Clef code and an external C runtime or library, expressed through standard `.clef` extern declarations and checked boundary contracts. |
| [[9.3.2/1]](../spec/09-representation.md#term.ffi-boundary.c-handle) | 0172 | **C handle** | `term.ffi-boundary.c-handle` | An opaque, non-null, non-arithmetic, non-dereferenceable handle `CHandle<'T>` carrying a foreign pointer across an FFI boundary. |
| [[9.3.3/1]](../spec/09-representation.md#term.ffi-boundary.fn-ptr) | 0172 | **function pointer** | `term.ffi-boundary.fn-ptr` | A non-null typed native callable entry `FnPtr<'F>` admitted across an FFI boundary under a declared calling convention and lifetime contract. |
| [[9.3.4/1]](../spec/09-representation.md#term.barewire) | 0172 | **BAREWire** | `term.barewire` | Clef's zero-tag binary representation, framing, schema, bounded memory-view, and platform-descriptor interchange contract. |
| [[9.3.5/1]](../spec/09-representation.md#term.target-section) | 0233 | **target section** | `term.target-section` | A subgraph of a heterogeneous program graph assigned to one compilation target (such as CPU, GPU, FPGA, or NPU) whose representations, layouts, and target memory spaces are settled against that target's declared platform context. |
| [[9.3.6/1]](../spec/09-representation.md#term.transfer-fidelity) | 0233 | **transfer fidelity** | `term.transfer-fidelity` | A directional compile-time property of a cross-section numeric transfer edge measuring whether every admitted source value is exactly representable at the destination (`1.0` iff both dynamic-range coverage and exact representability hold across the admitted range; `< 1.0` when covering but lossy). |

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[9.3.1/2]](../spec/09-representation.md#rule.ffi.null-confined-to-boundary) | 0172 | `rule.ffi.null-confined-to-boundary` | implementation | **SHALL NOT** | — | The implementation SHALL NOT admit a null state inside interior Clef values (`CHandle<'T>`, `FnPtr<'F>`, `string`, `array<'T>`, or views); foreign `NULL` converts to and from `Option` strictly at the FFI boundary. |
| [[9.3.2/2]](../spec/09-representation.md#rule.ffi.handle-opaque) | 0172 | `rule.ffi.handle-opaque` | program | **SHALL NOT** | [`CLEF7008`](../spec/diagnostics-catalog.md#CLEF7008) | A program SHALL NOT perform pointer arithmetic on, dereference, or convert a C handle to an integer or view without an admitted boundary projection, even where a matching BAREWire descriptor exists. |
| [[9.3.3/2]](../spec/09-representation.md#rule.ffi.fn-ptr-requires-function) | 0172 | `rule.ffi.fn-ptr-requires-function` | program | **SHALL NOT** | [`CLEF7008`](../spec/diagnostics-catalog.md#CLEF7008) | A program SHALL NOT instantiate a function pointer `FnPtr<'F>` with a static type that is not a function type, or form one from a capturing closure without an admitted callback environment adapter. |
| [[9.3.1/3]](../spec/09-representation.md#rule.ffi.buffer-extent) | 0172 | `rule.ffi.buffer-extent` | program | **SHALL NOT** | [`CLEF7004`](../spec/diagnostics-catalog.md#CLEF7004) | A program SHALL NOT cross an FFI boundary with a buffer whose count exceeds its backing extent or whose uncounted NUL-terminated string contains an interior `0x00` byte. |
| [[9.3.1/4]](../spec/09-representation.md#rule.ffi.buffer-retention) | 0172 | `rule.ffi.buffer-retention` | program | **SHALL NOT** | [`CLEF7005`](../spec/diagnostics-catalog.md#CLEF7005) | A program SHALL NOT allow a foreign call to retain a zero-copy buffer past the lifetime of its backing memory region or use a borrowed foreign view past its owner invalidation frontier. |
| [[9.3.1/5]](../spec/09-representation.md#rule.ffi.buffer-access) | 0172 | `rule.ffi.buffer-access` | program | **SHALL NOT** | [`CLEF7006`](../spec/diagnostics-catalog.md#CLEF7006) | A program SHALL NOT cross an FFI boundary with conflicting concurrent or aliased mutation violating the buffer's access kind. |
| [[9.3.1/6]](../spec/09-representation.md#rule.ffi.buffer-absence) | 0172 | `rule.ffi.buffer-absence` | program | **SHALL NOT** | [`CLEF7007`](../spec/diagnostics-catalog.md#CLEF7007) | A program SHALL NOT pass `None` to an optional foreign buffer parameter at an FFI boundary without an admitted absence contract. |
| [[9.3.1/7]](../spec/09-representation.md#rule.ffi.uncounted-string-staging) | 0172 | `rule.ffi.uncounted-string-staging` | implementation | **SHALL** | — | Where a `string` crosses an FFI boundary to an uncounted NUL-terminated C parameter, the implementation SHALL borrow a program-lifetime static literal zero-copy and stage a dynamic string or slice in a call-scoped `len + 1` buffer with a trailing `0x00` byte. |
| [[9.3.4/2]](../spec/09-representation.md#rule.barewire.untagged-and-sticky) | 0172 | `rule.barewire.untagged-and-sticky` | implementation | **SHALL** | — | The implementation SHALL encode BAREWire payloads without compiler type or schema tags and propagate any out-of-bounds cursor fault monotonically without reading or writing out-of-bounds memory. |
| [[9.3.5/2]](../spec/09-representation.md#rule.section.per-target-context) | 0233 | `rule.section.per-target-context` | implementation | **SHALL** | — | Where a program graph spans multiple target sections, the implementation SHALL settle each section's numeric representations, layouts, and target-specific storage spaces (including GPU `Global`, `Shared`, and `Private` memory spaces) against that section's declared platform context and reconcile every cross-section data edge through a BAREWire contract. |
| [[9.3.6/2]](../spec/09-representation.md#rule.transfer-fidelity.directional-exact) | 0233 | `rule.transfer-fidelity.directional-exact` | implementation | **SHALL** | — | On every cross-section transfer edge that changes numeric representation, the implementation SHALL compute a directional transfer fidelity from the source and destination specifications, assigning fidelity `1.0` only where both range enclosure coverage and exact representability hold for every admitted source value (never from dynamic-range coverage alone). |
| [[9.3.6/3]](../spec/09-representation.md#rule.transfer-fidelity.lossy-requires-contract) | 0233 | `rule.transfer-fidelity.lossy-requires-contract` | program | **SHALL NOT** | [`CLEF3064`](../spec/diagnostics-catalog.md#CLEF3064) | A program SHALL NOT commit a cross-section transfer whose directional transfer fidelity is strictly less than `1.0` without an explicit boundary contract and a justified error bound at the transfer site. |

### Diagnostics Index

| Code | Set | Key | Raised By | Meaning |
|---|---:|---|---|---|
| **[`CLEF7004`](../spec/diagnostics-catalog.md#CLEF7004)** | 0172 | `diag.CCS8424` | `rule.ffi.buffer-extent` | An FFI buffer crossing fails its extent bound (`0 <= count <= extent`), target integer-width exactness, or exclusion of interior `0x00` bytes on an uncounted NUL-terminated string. |
| **[`CLEF7005`](../spec/diagnostics-catalog.md#CLEF7005)** | 0172 | `diag.CCS8425` | `rule.ffi.buffer-retention` | A zero-copy FFI buffer's backing storage does not dominate a declared foreign retention interval, or a borrowed foreign view is used past its owner invalidation frontier. |
| **[`CLEF7006`](../spec/diagnostics-catalog.md#CLEF7006)** | 0172 | `diag.CCS8426` | `rule.ffi.buffer-access` | Concurrent or aliased mutation conflicts with the declared `ReadOnly` or `ReadWrite` access discipline of an FFI buffer crossing. |
| **[`CLEF7007`](../spec/diagnostics-catalog.md#CLEF7007)** | 0172 | `diag.CCS8427` | `rule.ffi.buffer-absence` | `None` is passed to an optional foreign buffer parameter without an admitted absence contract. |
| **[`CLEF7008`](../spec/diagnostics-catalog.md#CLEF7008)** | 0172 | `diag.ffi.handle-misuse` | `rule.ffi.handle-opaque`, `rule.ffi.fn-ptr-requires-function` | A program attempts arithmetic, dereferencing, or unchecked conversion on `CHandle<'T>`, or instantiates or forms `FnPtr<'F>` illegally. |

## 9.4 JavaScript Substrate profile and host boundaries (`sec.representation.js-boundary`)

### Vocabulary

| Anchor | Set | Term | Key | Definition |
|---|---:|---|---|---|
| [[9.4.1/1]](../spec/09-representation.md#term.js-boundary) | 0180 | **JavaScript boundary** | `term.js-boundary` | The foreign boundary between interior Clef code and a JavaScript host environment on the JSIR compilation target. |
| [[9.4.2/1]](../spec/09-representation.md#term.js-boundary.js-value) | 0180 | **JsValue** | `term.js-boundary.js-value` | The opaque foreign type at a JavaScript boundary denoting a host value of undetermined shape, participating in no subtyping and eliminated solely by schema narrowing. |
| [[9.4.3/1]](../spec/09-representation.md#term.js-boundary.js-ref) | 0180 | **JsRef** | `term.js-boundary.js-ref` | The opaque host-object handle `JsRef<'T>` (ReadWrite) and its read-only companion `ReadOnlyJsRef<'T>` (ReadOnly) at a JavaScript boundary. |
| [[9.4.4/1]](../spec/09-representation.md#term.js-boundary.grade) | 0180 | **boundary grade** | `term.js-boundary.grade` | The compile-time capability coeffect tracking transitive contact with JsValue or JsRef across a compilation unit. |

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[9.4.1/2]](../spec/09-representation.md#rule.js-boundary.profile-scoped) | 0180 | `rule.js-boundary.profile-scoped` | implementation | **SHALL** | — | The implementation SHALL enforce the JavaScript boundary requirements when claiming the JavaScript Substrate profile on the JSIR compilation target, leaving implementations without a JavaScript pathway unaffected. |
| [[9.4.1/3]](../spec/09-representation.md#rule.js-boundary.no-interior-null-or-undefined) | 0180 | `rule.js-boundary.no-interior-null-or-undefined` | implementation | **SHALL NOT** | — | The implementation SHALL NOT admit `null` or `undefined` in interior Clef code, and emits them in JavaScript artifacts only at JavaScript boundary crossings, admitted `Option` erasure sites, and foreign code. |
| [[9.4.2/2]](../spec/09-representation.md#rule.js-boundary.no-subsumption-or-ops) | 0180 | `rule.js-boundary.no-subsumption-or-ops` | program | **SHALL NOT** | [`CLEF7015`](../spec/diagnostics-catalog.md#CLEF7015) | A program SHALL NOT apply property access, invocation, arithmetic, comparison, or implicit coercion to JsValue or JsRef, or introduce either outside a declared boundary function. |
| [[9.4.2/3]](../spec/09-representation.md#rule.js-boundary.narrowing-only) | 0180 | `rule.js-boundary.narrowing-only` | implementation | **SHALL** | — | The implementation SHALL restrict elimination of JsValue exclusively to total, schema-generated narrowing returning `Result` with the failed premise identified (including on parameters of foreign-invoked callbacks before the callback body runs). |
| [[9.4.3/2]](../spec/09-representation.md#rule.js-boundary.no-widening) | 0180 | `rule.js-boundary.no-widening` | program | **SHALL NOT** | [`CLEF4031`](../spec/diagnostics-catalog.md#CLEF4031) | A program SHALL NOT widen a ReadOnlyJsRef (`ReadOnly`) to `JsRef<'T>` (`ReadWrite`), and narrowing `JsRef<'T>` to `ReadOnlyJsRef<'T>` is explicit rather than implicit subtyping. |
| [[9.4.3/3]](../spec/09-representation.md#rule.js-boundary.read-only-write-refused) | 0180 | `rule.js-boundary.read-only-write-refused` | program | **SHALL NOT** | [`CLEF4029`](../spec/diagnostics-catalog.md#CLEF4029) | A program SHALL NOT invoke a mutating boundary operation through a ReadOnlyJsRef. |
| [[9.4.1/4]](../spec/09-representation.md#rule.js-boundary.absence-mapping) | 0180 | `rule.js-boundary.absence-mapping` | implementation | **SHALL** | — | At a JavaScript boundary, the implementation SHALL map inbound `T \| undefined` and optional properties to `Option<T>` and inbound `T \| null` to canonical `Option<Option<T>>` (`None` for absent or `undefined`, `Some None` for `null`, `Some (Some v)` for present values), eliding the outer `undefined` arm only where a Tier-0 JSIR witness proves `undefined` unreachable. |
| [[9.4.1/5]](../spec/09-representation.md#rule.js-boundary.exceptions-intercepted) | 0180 | `rule.js-boundary.exceptions-intercepted` | implementation | **SHALL NOT** | — | The implementation SHALL NOT allow a JavaScript host throw or rejected promise to propagate into interior Clef code; boundary functions intercept host throws and rejections and surface them as `Result` errors. |
| [[9.4.4/2]](../spec/09-representation.md#rule.js-boundary.grade-isolation) | 0180 | `rule.js-boundary.grade-isolation` | program | **SHALL NOT** | [`CLEF7015`](../spec/diagnostics-catalog.md#CLEF7015) | Where a project requires a boundary grade of zero outside a designated interop layer, a program SHALL NOT introduce contact with JsValue or JsRef outside that layer. |

### Diagnostics Index

| Code | Set | Key | Raised By | Meaning |
|---|---:|---|---|---|
| **[`CLEF7015`](../spec/diagnostics-catalog.md#CLEF7015)** | 0180 | `diag.js-boundary.misuse` | `rule.js-boundary.no-subsumption-or-ops`, `rule.js-boundary.grade-isolation` | A program applies an operation or implicit coercion to `JsValue` or `JsRef<'T>`, constructs a foreign value outside a declared boundary function, or violates a project's boundary-grade-zero isolation requirement. |

## 9.5 Borrowing references (`sec.representation.borrowing`)

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[9.5.1/1]](../spec/09-representation.md#rule.borrow.explicit-amp) | 0168 | `rule.borrow.explicit-amp` | implementation | **SHALL** | — | Where a parameter expects `byref<'T>`, `inref<'T>`, or `outref<'T>`, the implementation SHALL require an explicit borrow expression `&e` (or an existing reference of the same passing type) at the call site. |
| [[9.5.1/2]](../spec/09-representation.md#rule.borrow.mutable-for-write) | 0168 | `rule.borrow.mutable-for-write` | program | **SHALL NOT** | [`CLEF4029`](../spec/diagnostics-catalog.md#CLEF4029) | A program SHALL NOT form a `byref<'T>` or `outref<'T>` via a borrow expression `&e` unless `e` names mutable storage whose access kind permits writing. |
| [[9.5.1/3]](../spec/09-representation.md#rule.borrow.no-escape) | 0168 | `rule.borrow.no-escape` | program | **SHALL NOT** | [`CLEF7003`](../spec/diagnostics-catalog.md#CLEF7003) | A program SHALL NOT let a `byref<'T>`, `inref<'T>`, or `outref<'T>` produced by a borrow expression outlive the storage it borrows, be captured by a function value, or be stored in a record, union, tuple, or array. |
| [[9.5.1/4]](../spec/09-representation.md#rule.borrow.no-aliasing-write) | 0168 | `rule.borrow.no-aliasing-write` | program | **SHALL NOT** | [`CLEF7002`](../spec/diagnostics-catalog.md#CLEF7002) | A program SHALL NOT create two simultaneously active borrows of overlapping storage where at least one of those borrows has `byref<'T>` or `outref<'T>` write permission. |
| [[9.5.1/5]](../spec/09-representation.md#rule.borrow.disjoint-fields-allowed) | 0235 | `rule.borrow.disjoint-fields-allowed` | implementation | **SHALL** | — | The implementation SHALL allow simultaneous borrow expressions targeting provably distinct fields at non-overlapping storage offsets of the same mutable record or struct (such as `&p.X` and `&p.Y`) as non-overlapping borrows, while continuing to refuse overlapping paths (such as `&p.X` with `&p.X`, `&p` with `&p.X`, or overlapping explicit-offset fields) under `rule.borrow.no-aliasing-write`. |
| [[9.5.1/6]](../spec/09-representation.md#rule.borrow.ref-return-tied-to-input) | 0235 | `rule.borrow.ref-return-tied-to-input` | implementation | **SHALL** | — | Where a function returns a `byref<'T>` or `inref<'T>` derived from one or more input `byref`, `inref`, or view parameters, the implementation SHALL infer the returned borrow's lifetime as the intersection of the contributing input parameters' extents (with zero source lifetime annotations) and enforce access kind non-widening (`CCS8020`/`CCS8022`), supplying `View.itemRef` under the same bounds proof as indexing. |
| [[9.5.1/7]](../spec/09-representation.md#rule.borrow.ref-return-no-local) | 0235 | `rule.borrow.ref-return-no-local` | program | **SHALL NOT** | [`CLEF7003`](../spec/diagnostics-catalog.md#CLEF7003) | A program SHALL NOT return a `byref<'T>`, `inref<'T>`, or `outref<'T>` from a function unless every execution path returns a borrow derived solely from input `byref`, `inref`, or view storage that outlives the call (never from a local variable or temporary). |

### Diagnostics Index

| Code | Set | Key | Raised By | Meaning |
|---|---:|---|---|---|
| **[`CLEF7003`](../spec/diagnostics-catalog.md#CLEF7003)** | 0168 | `diag.borrow.escapes-scope` | `rule.borrow.no-escape`, `rule.borrow.ref-return-no-local` | A `byref`, `inref`, or `outref` reference outlives the storage it borrows, or is stored in a heap/escaping value or closure. |
| **[`CLEF7002`](../spec/diagnostics-catalog.md#CLEF7002)** | 0168 | `diag.borrow.aliasing-write` | `rule.borrow.no-aliasing-write` | Two overlapping borrows are active at once where at least one permits writing (`byref` or `outref`). |

## 9.6 Atomic operations and memory ordering (`sec.representation.atomics`)

### Vocabulary

| Anchor | Set | Term | Key | Definition |
|---|---:|---|---|---|
| [[9.6.1/1]](../spec/09-representation.md#term.atomic-operation) | 0177 | **atomic operation** | `term.atomic-operation` | A hardware-synchronized memory load, store, read-modify-write (`exchange`, `compareExchange`, `fetchAdd`, `fetchSub`, `fetchAnd`, `fetchOr`, `fetchXor`), or memory fence supplied by the `Atomic` module. |
| [[9.6.2/1]](../spec/09-representation.md#term.memory-ordering) | 0177 | **memory ordering** | `term.memory-ordering` | The visibility and reordering discipline (`Relaxed`, `Acquire`, `Release`, `AcquireRelease`, or `SeqCst`) carried by an atomic operation. |
| [[9.6.3/1]](../spec/09-representation.md#term.memory-ordering.relaxed) | 0177 | **Relaxed** | `term.memory-ordering.relaxed` | The memory ordering guaranteeing atomicity only, with no cross-operation ordering constraints. |
| [[9.6.4/1]](../spec/09-representation.md#term.memory-ordering.acquire) | 0177 | **Acquire** | `term.memory-ordering.acquire` | The memory ordering preventing subsequent memory operations from reordering before the load or read-modify-write. |
| [[9.6.5/1]](../spec/09-representation.md#term.memory-ordering.release) | 0177 | **Release** | `term.memory-ordering.release` | The memory ordering preventing prior memory operations from reordering after the store or read-modify-write. |
| [[9.6.6/1]](../spec/09-representation.md#term.memory-ordering.acquire-release) | 0177 | **AcquireRelease** | `term.memory-ordering.acquire-release` | The memory ordering combining Acquire and Release semantics on read-modify-write operations. |
| [[9.6.7/1]](../spec/09-representation.md#term.memory-ordering.seq-cst) | 0177 | **SeqCst** | `term.memory-ordering.seq-cst` | The default memory ordering enforcing a single total order across all sequentially consistent operations. |

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[9.6.1/2]](../spec/09-representation.md#rule.atomic.supplied) | 0177 | `rule.atomic.supplied` | implementation | **SHALL** | — | The implementation SHALL supply the `Atomic` module with SeqCst and Relaxed (load, store, exchange, compareExchange, fetchAdd, fetchSub, fetchAnd, fetchOr, fetchXor), Acquire (load, compareExchange), Release (store, compareExchange), AcquireRelease (exchange, compareExchange, fetch operations), and explicit fences (`fenceAcquire`, `fenceRelease`, `fenceSeqCst`). |
| [[9.6.1/3]](../spec/09-representation.md#rule.atomic.requires-read-write) | 0177 | `rule.atomic.requires-read-write` | program | **SHALL NOT** | [`CLEF4029`](../spec/diagnostics-catalog.md#CLEF4029) | A program SHALL NOT perform a mutating atomic operation on storage whose access kind does not permit writing (`byref<'T>` with ReadWrite access required). |
| [[9.6.1/4]](../spec/09-representation.md#rule.atomic.target-hardware-supported) | 0177 | `rule.atomic.target-hardware-supported` | program | **SHALL NOT** | [`CLEF7001`](../spec/diagnostics-catalog.md#CLEF7001) | A program SHALL NOT apply an atomic operation to a cell whose settled representation or alignment is not supported as a hardware atomic by the selected compilation target. |
| [[9.6.2/2]](../spec/09-representation.md#rule.atomic.portable-ordering) | 0177 | `rule.atomic.portable-ordering` | implementation | **SHALL** | — | The implementation SHALL preserve the memory ordering of every atomic operation across lowering without weakening it or substituting a non-atomic access on any compilation target. |
| [[9.6.2/3]](../spec/09-representation.md#rule.atomic.split32-seqlock) | 0231 | `rule.atomic.split32-seqlock` | implementation | **SHALL** | — | On 32-bit targets where a per-carrier control-plane event record and its sequence number exceed one atomic word, the implementation SHALL realize each SPSC telemetry ring slot with a wait-free `Split32Seqlock` where the single writer stores an odd sequence with Release ordering, writes the payload words, and stores the next even sequence with Release ordering, and the reader loads the sequence with Acquire ordering before and after reading the payload and discards the slot if either load was odd or they differ. |
| [[9.6.1/5]](../spec/09-representation.md#rule.atomic.load-accepts-inref) | 0234 | `rule.atomic.load-accepts-inref` | implementation | **SHALL** | — | The implementation SHALL allow `Atomic.load` (under SeqCst, Acquire, and Relaxed orderings) to accept either `inref<'T>` (ReadOnly) or `byref<'T>` (ReadWrite), while continuing to require `byref<'T>` for every mutating atomic operation. |
| [[9.6.1/6]](../spec/09-representation.md#rule.atomic.fetch-add-sub-modular) | 0234 | `rule.atomic.fetch-add-sub-modular` | implementation | **SHALL** | — | The implementation SHALL define `Atomic.fetchAdd` and `Atomic.fetchSub` with explicit modular two's-complement wrap-around semantics at the target cell's settled hardware atomic integer representation width, returning the cell's prior value atomically. *(exception to `rule.width-inference.no-silent-overflow`)* |

### Diagnostics Index

| Code | Set | Key | Raised By | Meaning |
|---|---:|---|---|---|
| **[`CLEF7001`](../spec/diagnostics-catalog.md#CLEF7001)** | 0177 | `diag.atomic.unsupported-representation` | `rule.atomic.target-hardware-supported` | The settled representation or alignment of the target cell's type cannot be accessed atomically on the selected compilation target. |

## 9.7 Platform predicates and static MMIO access (`sec.representation.platform-predicates`)

### Vocabulary

| Anchor | Set | Term | Key | Definition |
|---|---:|---|---|---|
| [[9.7.1/1]](../spec/09-representation.md#term.platform-predicate) | 0176 | **platform predicate** | `term.platform-predicate` | A compile-time proposition over immutable declarations whose evaluation state is `Established`, `Contradicted`, or `Pending`. |
| [[9.7.2/1]](../spec/09-representation.md#term.mmio-binding) | 0176 | **MMIO binding** | `term.mmio-binding` | An opaque register handle produced by `Mmio.bind8`, `Mmio.bind16`, or `Mmio.bind32` from immutable static grant and register names in the Peripheral region. |

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[9.7.3/1]](../spec/09-representation.md#rule.quotation.compile-time-only) | 0176 | `rule.quotation.compile-time-only` | program | **SHALL NOT** | [`CLEF7022`](../spec/diagnostics-catalog.md#CLEF7022) | A program SHALL NOT use a quotation `<@ ... @>` as a value at run time. |
| [[9.7.1/2]](../spec/09-representation.md#rule.platform-predicate.established-when-used) | 0176 | `rule.platform-predicate.established-when-used` | program | **SHALL NOT** | [`CLEF7024`](../spec/diagnostics-catalog.md#CLEF7024) | A program SHALL NOT rely on a used platform predicate whose state is `Contradicted` or `Pending`, and no runtime guard substitutes for compile-time establishment. |
| [[9.7.2/2]](../spec/09-representation.md#rule.mmio.declaration-well-formed) | 0176 | `rule.mmio.declaration-well-formed` | program | **SHALL NOT** | [`CLEF7023`](../spec/diagnostics-catalog.md#CLEF7023) | A program SHALL NOT select or declare a malformed, inconsistent, or ambiguous device-access declaration or grant for an MMIO binding. |
| [[9.7.2/3]](../spec/09-representation.md#rule.mmio.plan-closes-raw-address) | 0176 | `rule.mmio.plan-closes-raw-address` | program | **SHALL NOT** | [`CLEF7024`](../spec/diagnostics-catalog.md#CLEF7024) | Where a device-access plan is selected for a workload, a program SHALL NOT construct raw-address MMIO accesses outside declared MMIO bindings using immutable static grant and register names. |
| [[9.7.2/4]](../spec/09-representation.md#rule.mmio.access-evidence) | 0176 | `rule.mmio.access-evidence` | program | **SHALL NOT** | [`CLEF7024`](../spec/diagnostics-catalog.md#CLEF7024) | A program SHALL NOT perform an MMIO binding read or write unless CCS establishes region containment, alignment, transaction width agreement, register and workload access kinds, full unsigned write-range coverage, byte order, mapping lifetime, and every required platform predicate (none of which may be waived by `<@ true @>`). |
| [[9.7.1/3]](../spec/09-representation.md#rule.platform.capability-separation) | 0176 | `rule.platform.capability-separation` | implementation | **SHALL NOT** | — | The implementation SHALL NOT infer vector extensions, atomicity, cache behavior, or Peripheral device access solely from a word size or architecture name without an explicit capability declaration. |

### Diagnostics Index

| Code | Set | Key | Raised By | Meaning |
|---|---:|---|---|---|
| **[`CLEF7022`](../spec/diagnostics-catalog.md#CLEF7022)** | 0176 | `diag.CCS8066` | `rule.quotation.compile-time-only` | A quotation `<@ ... @>` is used as a runtime value rather than in a compile-time predicate or descriptor position. |
| **[`CLEF7023`](../spec/diagnostics-catalog.md#CLEF7023)** | 0176 | `diag.CCS8209` | `rule.mmio.declaration-well-formed` | A device-access declaration or selection (`DeviceRegion`, `DeviceRegister`, `DeviceMapping`, `DeviceGrant`, or `DeviceAccessPlan`) is malformed, inconsistent, or ambiguous. |
| **[`CLEF7024`](../spec/diagnostics-catalog.md#CLEF7024)** | 0176 | `diag.CCS8210` | `rule.platform-predicate.established-when-used`, `rule.mmio.plan-closes-raw-address`, `rule.mmio.access-evidence` | A used MMIO operation lacks established access evidence, including a required `Contradicted` or `Pending` platform predicate. |

## 9.8 Platform bindings and system intrinsics (`sec.representation.platform-bindings`)

### Vocabulary

| Anchor | Set | Term | Key | Definition |
|---|---:|---|---|---|
| [[9.8.1/1]](../spec/09-representation.md#term.platform-intrinsic) | 0201 | **platform intrinsic** | `term.platform-intrinsic` | A Layer 1 compiler-recognized system primitive (such as `Sys.write`, `Sys.read`, or `Sys.exit`) realized directly by the selected target backend without external binding declarations or raw pointers. |
| [[9.8.2/1]](../spec/09-representation.md#term.resource-descriptor) | 0201 | **resource descriptor** | `term.resource-descriptor` | A sibling compile-time quotation (`Expr<ResourceDescriptor>`) beside a foreign extern declaration that associates an owned nullable foreign return with its exact qualified Clef release declaration. |

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[9.8.1/2]](../spec/09-representation.md#rule.platform-bindings.bounded-surfaces) | 0201 | `rule.platform-bindings.bounded-surfaces` | implementation | **SHALL** | — | The implementation SHALL expose Layer 1 platform intrinsics exclusively through bounded stack-array buffers, opaque C handles, and width-typed MMIO handles, without introducing denotable raw-pointer types or raw-pointer arithmetic. |
| [[9.8.1/3]](../spec/09-representation.md#rule.platform-bindings.sys-unavailable-on-jsir) | 0201 | `rule.platform-bindings.sys-unavailable-on-jsir` | program | **SHALL NOT** | [`CLEF7020`](../spec/diagnostics-catalog.md#CLEF7020) | A program compiled for the JSIR compilation target SHALL NOT reach a Layer 1 `Sys` platform intrinsic. |
| [[9.8.2/2]](../spec/09-representation.md#rule.platform-bindings.backend-independent) | 0201 | `rule.platform-bindings.backend-independent` | implementation | **SHALL NOT** | — | The implementation SHALL NOT embed backend-specific dialect types, operations, or expansion plans in generated binding source, resource descriptors, or middle-end boundary contracts. |
| [[9.8.2/3]](../spec/09-representation.md#rule.platform-bindings.owned-nullable-conversion) | 0201 | `rule.platform-bindings.owned-nullable-conversion` | implementation | **SHALL** | — | For a foreign extern paired with a resource descriptor, the implementation SHALL convert a native null return to `None` (creating no owned resource) and a non-null return to `Some` of a non-null opaque C handle. |
| [[9.8.2/4]](../spec/09-representation.md#rule.platform-bindings.explicit-release-required) | 0201 | `rule.platform-bindings.explicit-release-required` | program | **SHALL NOT** | [`CLEF7021`](../spec/diagnostics-catalog.md#CLEF7021) | After a non-null acquisition governed by a resource descriptor, a program SHALL NOT leave an admitted exit path without explicitly invoking the declared release binding (which retires the handle and all affected aliases, with the descriptor inserting no automatic cleanup), nor use the handle after release. |

### Diagnostics Index

| Code | Set | Key | Raised By | Meaning |
|---|---:|---|---|---|
| **[`CLEF7020`](../spec/diagnostics-catalog.md#CLEF7020)** | 0201 | `diag.CCS8030` | `rule.platform-bindings.sys-unavailable-on-jsir` | A platform intrinsic is reached when compiling for a target that does not provide it (such as `Sys.*` on the JSIR pathway). |
| **[`CLEF7021`](../spec/diagnostics-catalog.md#CLEF7021)** | 0201 | `diag.resource.unpaired-exit` | `rule.platform-bindings.explicit-release-required` | An owned foreign handle acquired under a resource descriptor leaves an admitted exit path without an explicit invocation of its declared release binding, or is used after release. |

## 9.9 Freestanding durability, blob storage, and namespace ledger (`sec.representation.durability`)

### Vocabulary

| Anchor | Set | Term | Key | Definition |
|---|---:|---|---|---|
| [[9.9.1/1]](../spec/09-representation.md#term.durability-coeffect) | 0215 | **durability coeffect** | `term.durability-coeffect` | A target-committed Program Hypergraph coeffect for the Freestanding Substrate profile carrying `survives-power-loss`, `atomic-write`, `sealed`, `chained`, and `replayable` persistence obligations. |
| [[9.9.2/1]](../spec/09-representation.md#term.blob-store) | 0215 | **Modular Blob Storage** | `term.blob-store` | A fixed-slot, zero-heap Freestanding persistence substrate `MBS<'Record>` storing whole sealed records addressed strictly by opaque store-issued `Handle<'Record>` tokens with a secret-free attribute index. |
| [[9.9.3/1]](../spec/09-representation.md#term.namespace-ledger) | 0215 | **Namespace Storage** | `term.namespace-ledger` | A ledger-first Freestanding namespace layer over Modular Blob Storage whose state is the deterministic fold of a hash-chained append-only ledger of `(old, new)` change entries checkpointed into sealed MBS segments and resolved via a bounded RAM hot set. |

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[9.9.1/2]](../spec/09-representation.md#rule.durability.capability-required) | 0215 | `rule.durability.capability-required` | program | **SHALL NOT** | [`CLEF7011`](../spec/diagnostics-catalog.md#CLEF7011) | A program relying on the durability coeffect SHALL NOT commit on a target lacking the required non-volatile storage, atomic-write, digest, or 256-bit authenticated sealing capability (preventing silent key export or suite downgrade). |
| [[9.9.2/2]](../spec/09-representation.md#rule.mbs.handle-whole-atomic) | 0215 | `rule.mbs.handle-whole-atomic` | implementation | **SHALL** | — | A Freestanding implementation providing Modular Blob Storage SHALL address records strictly by opaque store-issued handles (with no path namespace), read and write records whole with atomic crash-consistent commit semantics, and keep index entries secret-free so index scans require no unseal. |
| [[9.9.2/3]](../spec/09-representation.md#rule.mbs.sealed-fixed-slots) | 0215 | `rule.mbs.sealed-fixed-slots` | implementation | **SHALL** | — | A Freestanding implementation providing Modular Blob Storage SHALL provision fixed-size slot tables with zero heap allocation (reporting exhaustion as an error) and seal every persisted record at rest using 256-bit authenticated encryption rooted in device-bound key custody, releasing plaintext only into an authorized secure memory region after authentication succeeds. |
| [[9.9.3/2]](../spec/09-representation.md#rule.nss.ledger-and-segments) | 0215 | `rule.nss.ledger-and-segments` | implementation | **SHALL** | — | A Freestanding implementation providing Namespace Storage SHALL represent namespace state strictly as the fold of a hash-chained append-only ledger of `(old, new)` Modular Blob Storage records (never a persistent mutable metadata tree), checkpointing subtrees into sealed segments swapped via one atomic root record and bounded in RAM by a provisioned hot set with zero heap allocation. |

### Diagnostics Index

| Code | Set | Key | Raised By | Meaning |
|---|---:|---|---|---|
| **[`CLEF7011`](../spec/diagnostics-catalog.md#CLEF7011)** | 0215 | `diag.durability.capability-missing` | `rule.durability.capability-required` | A program requiring the durability coeffect targets a platform lacking declared non-volatile storage, atomic commit, digest, or 256-bit authenticated sealing capability. |

## 9.10 Closures, capture modes, and escape lattice (`sec.representation.closures`)

### Vocabulary

| Anchor | Set | Term | Key | Definition |
|---|---:|---|---|---|
| [[9.10.1/1]](../spec/09-representation.md#term.closure) | 0217 | **closure** | `term.closure` | A function expression value that captures one or more bindings from its enclosing lexical scopes, represented as a flat `(fn, env)` pair carrying its code reference and a single flat environment block (never a linked chain of environments). |

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[9.10.1/2]](../spec/09-representation.md#rule.closure.flat-and-non-null) | 0217 | `rule.closure.flat-and-non-null` | implementation | **SHALL** | — | The implementation SHALL represent every capturing closure with a single flat environment whose capture fields are all initialized at construction with no null captures (or, on `--target jsir`, as a host function value preserving identical observable capture and initialization semantics). |
| [[9.10.1/3]](../spec/09-representation.md#rule.closure.immutable-and-ref-capture) | 0217 | `rule.closure.immutable-and-ref-capture` | implementation | **SHALL** | — | When a closure captures an immutable binding or a ref cell, the implementation SHALL capture the immutable binding's established value or shared deferred computation by value without forcing an un-demanded initializer, and preserve the shared cell identity of the ref cell. |
| [[9.10.2/1]](../spec/09-representation.md#rule.closure.mutable-capture) | 0217 | `rule.closure.mutable-capture` | implementation | **SHALL** | — | When a closure captures a mutable variable, the implementation SHALL capture it by reference to its shared storage cell so that every closure and enclosing-scope access over that binding observes the same changing storage, subject to lifetime containment. |
| [[9.10.1/4]](../spec/09-representation.md#rule.closure.escape-lattice) | 0217 | `rule.closure.escape-lattice` | program | **SHALL NOT** | [`CLEF7027`](../spec/diagnostics-catalog.md#CLEF7027) | A program SHALL NOT let a closure environment or a captured mutable variable storage cell escape with dynamic extent on a target that provides no heap; the implementation places every closure environment according to the compile-time four-point escape lattice (Stack for scope-bounded, Arena/region for region-bounded, Sram/Flash for program-lifetime, or heap where the target provides one). |

## 9.11 Native Type Universe (NTU) and platform dimensions (`sec.representation.ntu`)

### Vocabulary

| Anchor | Set | Term | Key | Definition |
|---|---:|---|---|---|
| [[9.11.1/1]](../spec/09-representation.md#term.ntu) | 0232 | **Native Type Universe** | `term.ntu` | Clef's multi-dimensional compile-time type substrate attaching orthogonal width and range enclosure, memory region, access kind, alignment, and lifetime coeffects to types without exposing width-named numeric types or raw pointer addresses in source. |
| [[9.11.2/1]](../spec/09-representation.md#term.width-dimension) | 0232 | **width dimension** | `term.width-dimension` | A target-declared boundary bit-width name supplied by the platform description (such as `Pointer`, `Register`, or a fabric port width), used strictly at ABI, hardware, or atomic-carrier boundaries. |
| [[9.11.3/1]](../spec/09-representation.md#term.alignment) | 0232 | **alignment** | `term.alignment` | A compile-time layout constraint resolved against the platform description: `Natural` (type's natural size-dependent alignment), `CacheLine` (target cache-line boundary), or `Page` (target memory page boundary). |

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[9.11.2/2]](../spec/09-representation.md#rule.ntu.width-dimension-boundary-only) | 0232 | `rule.ntu.width-dimension-boundary-only` | implementation | **SHALL** | — | The implementation SHALL select bit widths for interior numeric values from their analyzed range enclosure (`Selected` width), resolving a platform-declared width dimension strictly at hardware, ABI, or atomic-carrier boundaries without widening interior values away from those boundaries. |
| [[9.11.1/2]](../spec/09-representation.md#rule.ntu.coeffects-preserved) | 0232 | `rule.ntu.coeffects-preserved` | implementation | **SHALL** | — | Once Native Type Universe coeffects (width, range enclosure, alignment, memory region, access kind, and representation) are settled on the Program Hypergraph, the implementation SHALL preserve them through witness emission without erasing, weakening, or recomputing them downstream. |
| [[9.11.3/2]](../spec/09-representation.md#rule.ntu.alignment-resolution) | 0232 | `rule.ntu.alignment-resolution` | implementation | **SHALL** | — | The implementation SHALL resolve `Natural`, `CacheLine`, and `Page` alignment qualifiers from the target platform description at saturation, enforcing declared alignment on layout and Arena region backing storage (without an interior `Packed` struct modifier; packed wire layouts use explicit offsets or BAREWire). |
| [[9.11.3/3]](../spec/09-representation.md#rule.ntu.misaligned-field-no-borrow) | 0232 | `rule.ntu.misaligned-field-no-borrow` | program | **SHALL NOT** | [`CLEF7044`](../spec/diagnostics-catalog.md#CLEF7044) | A program SHALL NOT form a `byref`, `inref`, or `outref` borrow via a borrow expression, or perform an atomic operation or volatile modifier access, on a field of a `struct(layout = Explicit)` record whose statically computed alignment (`gcd` of the enclosing struct alignment and the field byte offset) is less than the field's natural or carrier alignment. |

### Diagnostics Index

| Code | Set | Key | Raised By | Meaning |
|---|---:|---|---|---|
| **[`CLEF7044`](../spec/diagnostics-catalog.md#CLEF7044)** | 0232 | `diag.ntu.misaligned-field-access` | `rule.ntu.misaligned-field-no-borrow` | A program forms a `byref`, `inref`, or `outref` borrow, or performs an atomic or `volatile` access, on a field of a `struct(layout = Explicit)` record whose statically computed alignment (`gcd` of the enclosing struct alignment and the field byte offset) is less than the field's natural or carrier alignment. |

## 9.12 Fractional permissions and execution lanes (`sec.representation.fractional-permissions`)

### Vocabulary

| Anchor | Set | Term | Key | Definition |
|---|---:|---|---|---|
| [[9.12.1/1]](../spec/09-representation.md#term.fractional-permission) | 0175 | **fractional permission** | `term.fractional-permission` | An exact rational ownership share `pi` in `(0, 1]` recorded on the Program Hypergraph outside Hindley-Milner generalization for an owned resource introduced by `use`, `use!`, or an `Owner`-scoped allocation. |
| [[9.12.2/1]](../spec/09-representation.md#term.execution-lane) | 0175 | **execution lane** | `term.execution-lane` | One of the three compile-time lowering classifications (`DCont`, `Tensor`, or `Inet`) assigned to a saturated Program Hypergraph region from its dependency and fractional-ownership structure. |
| [[9.12.3/1]](../spec/09-representation.md#term.execution-lane.dcont) | 0175 | **DCont** | `term.execution-lane.dcont` | The sequential and imperative execution lane for delimited continuations, actors, loops, mutable writes, and Layer-1 FFI or MMIO boundaries. |
| [[9.12.4/1]](../spec/09-representation.md#term.execution-lane.tensor) | 0175 | **Tensor** | `term.execution-lane.tensor` | The dense data-parallel execution lane for pure indexed computations with statically bounded ranges, disjoint write targets, and fractional read-only inputs. |
| [[9.12.5/1]](../spec/09-representation.md#term.execution-lane.inet) | 0175 | **Inet** | `term.execution-lane.inet` | The irregular parallel execution lane for pure `and!` fan-out graphs with conserved fractional shares and zero mutable aliasing. |

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[9.12.1/2]](../spec/09-representation.md#rule.fractional.implicit-in-source) | 0175 | `rule.fractional.implicit-in-source` | implementation | **SHALL** | — | The implementation SHALL infer, split, and recombine fractional permissions implicitly in interior code without requiring fractional-share annotations in source. |
| [[9.12.1/3]](../spec/09-representation.md#rule.fractional.split-and-recombine) | 0175 | `rule.fractional.split-and-recombine` | implementation | **SHALL** | — | Where `k >= 2` sibling `and!` arms of a computation expression read a resource holding fractional permission `pi`, the implementation SHALL split `pi` into `k` shares summing to `pi` with effective ReadOnly access and revoked disposal authority (`CCS8470` on write or disposal), restoring exclusive authority strictly upon balanced recombination at the structured join without weakening `AccessLattice` non-widening (`CCS8022`). |
| [[9.12.1/4]](../spec/09-representation.md#rule.fractional.no-write-only-split) | 0175 | `rule.fractional.no-write-only-split` | program | **SHALL NOT** | [`CLEF7013`](../spec/diagnostics-catalog.md#CLEF7013) | A program SHALL NOT split a WriteOnly capability across concurrent `and!` arms using fractional permissions without disjoint sub-slicing. |
| [[9.12.1/5]](../spec/09-representation.md#rule.fractional.full-share-at-exit) | 0175 | `rule.fractional.full-share-at-exit` | program | **SHALL NOT** | [`CLEF7012`](../spec/diagnostics-catalog.md#CLEF7012) | A program SHALL NOT exit a use binding or `use!` scope without all split fractional permissions of its owned resource recombining to `1`. |
| [[9.12.2/2]](../spec/09-representation.md#rule.execution-lane.parallel-constraint) | 0175 | `rule.execution-lane.parallel-constraint` | program | **SHALL NOT** | [`CLEF7014`](../spec/diagnostics-catalog.md#CLEF7014) | A program SHALL NOT place a DCont sequential-lane anchor or conflicting mutable alias inside a region constrained to the Tensor or Inet execution lane. |
| [[9.12.1/6]](../spec/09-representation.md#rule.fractional.separate-lra-query) | 0175 | `rule.fractional.separate-lra-query` | implementation | **SHALL** | — | The implementation SHALL discharge fractional permission conservation in `QF_LRA` as an independent solver query separate from `QF_BV` access kind queries and `QF_LIA` memory region lifetime queries. |

### Diagnostics Index

| Code | Set | Key | Raised By | Meaning |
|---|---:|---|---|---|
| **[`CLEF7012`](../spec/diagnostics-catalog.md#CLEF7012)** | 0175 | `diag.CCS8471` | `rule.fractional.full-share-at-exit`, `rule.memory.hosted-dynamic-ownership-recombined` | Split fractional permission shares fail to recombine to `1` before `use`/`use!` scope exit or resource disposal. |
| **[`CLEF7013`](../spec/diagnostics-catalog.md#CLEF7013)** | 0175 | `diag.CCS8472` | `rule.fractional.no-write-only-split` | A program attempts to fractionally split a `WriteOnly` capability across concurrent arms without disjoint sub-slicing. |
| **[`CLEF7014`](../spec/diagnostics-catalog.md#CLEF7014)** | 0175 | `diag.CCS8473` | `rule.execution-lane.parallel-constraint` | A region constrained to a parallel execution lane (`Tensor` or `Inet`) contains a sequential-lane anchor or conflicting mutable alias. |

## 9.13 Negative and fractional types (`sec.representation.negative-fractional`)

### Vocabulary

| Anchor | Set | Term | Key | Definition |
|---|---:|---|---|---|
| [[9.13.1/1]](../spec/09-representation.md#term.negative-type) | 0214 | **negative type** | `term.negative-type` | The optional nominal linear type `Neg<'A>` representing an additive dual / directed consumer wire paired with `'A` via `Neg.eta`, `Neg.eps`, and `Neg.adjoint`. |
| [[9.13.2/1]](../spec/09-representation.md#term.fractional-type) | 0214 | **fractional type** | `term.fractional-type` | The optional nominal value-indexed linear type `Frac<'A>` representing a multiplicative debt paired with a value `v : 'A` via `Frac.alloc` and annihilated by `Frac.discharge` when matched against an equal value. |

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[9.13.1/2]](../spec/09-representation.md#rule.negative-fractional.optional-nominal) | 0214 | `rule.negative-fractional.optional-nominal` | implementation | **SHALL** | — | The implementation SHALL keep negative types (`Neg<'A>`) and fractional types (`Frac<'A>`) zero-cost optional (leaving compilation units that do not reference them unaffected), nominal with no implicit subtyping with `'A`, and statically cancelled on direct `eta`–`eps` pairs into standard portable dialects. |
| [[9.13.1/3]](../spec/09-representation.md#rule.negative-fractional.strict-linearity) | 0214 | `rule.negative-fractional.strict-linearity` | program | **SHALL NOT** | [`CLEF7016`](../spec/diagnostics-catalog.md#CLEF7016) | A program SHALL NOT drop (multiplicity 0) or duplicate (multiplicity > 1) any value of a negative type or fractional type along any reachable control-flow path. |
| [[9.13.1/4]](../spec/09-representation.md#rule.negative-fractional.no-residual-escape) | 0214 | `rule.negative-fractional.no-residual-escape` | program | **SHALL NOT** | [`CLEF7017`](../spec/diagnostics-catalog.md#CLEF7017) | A program SHALL NOT allow an uncancelled value of a negative type or fractional type to escape `main`, an FFI boundary, or any non-reversible entry point. |
| [[9.13.2/2]](../spec/09-representation.md#rule.fractional.tiered-discharge) | 0214 | `rule.fractional.tiered-discharge` | program | **SHALL NOT** | [`CLEF7018`](../spec/diagnostics-catalog.md#CLEF7018) | A program SHALL NOT write a `Frac.discharge` over a fractional type whose value-equality obligation is refuted by a solver counterexample (`sat`); statically proved equalities elide to `Ok ()` and undecided cases retain one runtime comparison returning `Result<unit, int>`. |
| [[9.13.1/5]](../spec/09-representation.md#rule.negative.adjoint-exactness) | 0214 | `rule.negative.adjoint-exactness` | program | **SHALL NOT** | [`CLEF7019`](../spec/diagnostics-catalog.md#CLEF7019) | A program SHALL NOT invoke `Neg.adjoint` on a negative type over lossy floating-point or posit rounding without an explicit exactness or integer-state witness. |

### Diagnostics Index

| Code | Set | Key | Raised By | Meaning |
|---|---:|---|---|---|
| **[`CLEF7016`](../spec/diagnostics-catalog.md#CLEF7016)** | 0214 | `diag.CCS8475` | `rule.negative-fractional.strict-linearity` | A `Neg<'A>` or `Frac<'A>` value is dropped (multiplicity 0) or duplicated (multiplicity > 1) on a reachable path (`LinearInverseMultiplicityError`). |
| **[`CLEF7017`](../spec/diagnostics-catalog.md#CLEF7017)** | 0214 | `diag.CCS8476` | `rule.negative-fractional.no-residual-escape` | An uncancelled `Neg<'A>` or `Frac<'A>` value escapes `main`, an FFI boundary, or a non-reversible entry point (`UncancelledNegativeResidual`). |
| **[`CLEF7018`](../spec/diagnostics-catalog.md#CLEF7018)** | 0214 | `diag.CCS8477` | `rule.fractional.tiered-discharge` | A `Frac.discharge` value-equality obligation is proved unsatisfiable by a solver counterexample (`FractionalValueDischargeUnsat`). |
| **[`CLEF7019`](../spec/diagnostics-catalog.md#CLEF7019)** | 0214 | `diag.CCS8478` | `rule.negative.adjoint-exactness` | `Neg.adjoint` is applied over lossy floating-point or posit rounding without an explicit exactness witness (`NumericalReversalUnwitnessed`). |
