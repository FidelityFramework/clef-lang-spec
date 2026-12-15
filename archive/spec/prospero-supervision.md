---
title: "Prospero Non-Blocking Supervision and Olivier Actor Lifecycle"
weight: 526
category: Semantics
status: normative
---

Clef actors execute under **Olivier** (the actor runtime), are dispatched by **Ariel** (the scheduler, [Scheduler Contract](scheduler-contract.md)), and are supervised by **Prospero**. This chapter specifies Prospero's lifecycle state, its control-plane layout, the handles through which actors are addressed, the two-stage quiescence that precedes every restart or retirement, the bounded-send discipline, dynamic actor-initiated spawn, count-bounded mailbox protocols, and the diagnostics `CCS8364`–`CCS8379`. Synchronous request-and-reply calls and their fault results are owned by [Synchronous RPC and Wait Classification](synchronous-rpc-liveness.md); the frame and verification conditions a suspended turn carries are owned by [DCont Representation](dcont-representation.md).

The dependency direction of [Scheduler Contract §1](scheduler-contract.md) is preserved: Prospero's guarantees are stated against the scheduler's clauses, and the scheduler is never specified against Prospero.

## 1. Scope

This chapter governs:

- the closed lifecycle vocabulary of an actor slot and of each of its incarnations (§2);
- the slot-stable and incarnation-pinned handles (§3) and the width discipline of their fields (§4);
- the control-plane structure-of-arrays and the pure step function that advances it (§5);
- generation wrap-around and permanent retirement (§6);
- non-blocking two-stage quiescence (§7);
- reserve/commit bounded sends (§8);
- restart strategies and supervisor directives (§9).

It does not specify dispatch order, fairness or turn atomicity ([Scheduler Contract §§3–4](scheduler-contract.md)), wait classification ([Synchronous RPC and Wait Classification](synchronous-rpc-liveness.md)), or the concrete OS, MCU or JSIR completion adapters, which sit below the witness boundary ([Platform Bindings](platform-bindings.md#platformasync-quiescence-boundary)).

**NORMATIVE**: User code SHALL NOT address Prospero's control plane directly. Actors observe supervision only through the typed results of §§2, 8 and the RPC surface of [Synchronous RPC and Wait Classification](synchronous-rpc-liveness.md).

`DContRuntime`, `ActorRuntime` and `IncrementalRuntime` are compiler-internal carrier modules. CCS SHALL reject direct references to them from user code outside `Clef.Core` with `CCS0039`. At the supervision-domain boundary, the host boots the domain with `Actor.runSystem`, and the supervisor harness uses `Prospero.currentToken`, `Prospero.superviseFault`, `Prospero.retireToken` and `Prospero.resetFrame`. Ordinary actor logic observes the typed results described above.

## 2. Closed Lifecycle Vocabulary

Every type in this section is a closed Clef discriminated union. Each corresponds one-to-one, case for case and in declaration order, with a Rocq `Inductive` in the proof hub. None is declared as a closed enumeration; each is a `: struct` value-layout union ([Type Definitions](type-definitions.md#type-traits)) whose payload-free cases are stored inline, so that a value of the type occupies its discriminant and nothing else. Each payload-free type has its first case at discriminant `0`, so compiler-derived `ZeroInhabited('T)` holds and zero-filled control-plane storage (§5) is well-formed; a declaration that broke this would be rejected at every zero-filling introduction with `CCS8530` ([Special Attributes and Types](special-attributes-and-types.md)).

```clef
/// Lifecycle state of a supervised slot.
type SlotState : struct =
    | SlotVacant          // no incarnation; zero state
    | SlotInitializing    // incarnation constructed, first turn not yet admitted
    | SlotActive          // admitting and dispatching turns
    | SlotQuarantined     // two-stage quiescence in progress (§7)
    | SlotDown            // quiesced; awaiting a supervisor directive
    | SlotRetired         // permanent; never reused in this boot epoch

/// Requested stop severity. A monotone lattice:
/// StopUnrequested < StopGraceful < StopBudgetFault < StopEscalatedKill.
type StopSeverity : struct =
    | StopUnrequested
    | StopGraceful
    | StopBudgetFault
    | StopEscalatedKill

/// The terminal outcome of one incarnation. Write-once and exclusive.
type IncarnationFate : struct =
    | FatePending
    | FateCompleted
    | FateCrashed
    | FateBudgetFault
    | FateStopped

/// Why a synchronous call returned no reply.
type RpcFault : struct =
    | RpcTimeout
    | RpcCalleeCrashed
    | RpcCalleeStopped
    | RpcBudgetFault
    | RpcAdmissionRefused

/// As RpcFault, returning ownership of the unconsumed request to the caller.
type RpcOwnedFault<'Req> : struct =
    | RpcOwnedTimeout of 'Req
    | RpcOwnedCalleeCrashed of 'Req
    | RpcOwnedCalleeStopped of 'Req
    | RpcOwnedBudgetFault of 'Req
    | RpcOwnedAdmissionRefused of 'Req

type RestartStrategy : struct =
    | OneForOne
    | OneForAll
    | RestForOne
    | Temporary

type SupervisorDirective : struct =
    | DirRestart
    | DirStop
    | DirEscalate
    | DirRetire

/// Kinds recorded in the bounded control-plane event record (Scheduler Contract §9).
type ControlEventKind : struct =
    | EvtTurnFault
    | EvtBudgetFault
    | EvtRestart
    | EvtRetire
    | EvtEscalate
    | EvtQuarantine
    | EvtAdmissionRefused
    | EvtBootReset

/// Result of PlatformAsync.cancel (Platform Bindings).
type CancelResult : struct =
    | QuiescedNow
    | CancelPending
```

**NORMATIVE**:

1. `StopSeverity` SHALL only increase within an incarnation. A stop request of lower or equal severity than the recorded one SHALL be a no-op; a higher one SHALL replace it. The join is the maximum in declaration order.
2. `IncarnationFate` SHALL be written at most once per incarnation, from `FatePending` to exactly one terminal case. The write SHALL be a single atomic first-claim ([Atomic Operations](atomic-operations.md)); a competing writer that loses the claim observes the winner and SHALL NOT overwrite it.
3. `SlotRetired` is absorbing: no transition leaves it within a boot epoch.
4. The admitted `SlotState` transitions are exactly:

| From | To | Cause |
|---|---|---|
| `SlotVacant` | `SlotInitializing` | spawn |
| `SlotInitializing` | `SlotActive` | first turn admitted |
| `SlotActive` | `SlotQuarantined` | fate claimed, or stop severity above `StopUnrequested` |
| `SlotInitializing` | `SlotQuarantined` | initialization fault |
| `SlotQuarantined` | `SlotDown` | both quiescence stages complete (§7) |
| `SlotQuarantined` | `SlotInitializing` | both stages complete and directive `DirRestart` |
| `SlotQuarantined` | `SlotRetired` | both stages complete and directive `DirRetire`, or generation saturation (§6) |
| `SlotDown` | `SlotInitializing` | directive `DirRestart` |
| `SlotDown` | `SlotRetired` | directive `DirRetire` or `DirStop` under `Temporary` |

No other transition exists. In particular, no transition leaves `SlotQuarantined` before both stages of §7 complete.

## 3. Dual Handles

Actors are addressed through two distinct handle types:

```clef
/// Slot-stable: names a supervised position. Survives restarts.
/// Non-ZeroInhabited (`BootEpoch >= 1`): `Array.zeroCreate` is rejected with `CCS8530`.
type ActorRef<'Msg> : struct = {
    BootEpoch : int
    Slot      : int
} invariant (BootEpoch >= 1 && Slot >= 0)

/// Incarnation-pinned: names one incarnation of a slot. Invalidated by restart.
/// Non-ZeroInhabited (`BootEpoch >= 1`): `Array.zeroCreate` is rejected with `CCS8530`.
type IncarnationToken : struct = {
    BootEpoch : int
    Slot      : int
    Gen       : int
} invariant (BootEpoch >= 1 && Slot >= 0 && Gen >= 0)
```

An `ActorRef<'Msg>` is what user code holds and sends to: a send resolves the slot's current incarnation at admission. An `IncarnationToken` is what the control plane, the reply table of [Synchronous RPC and Wait Classification](synchronous-rpc-liveness.md) and the `ResumptionEdge`s of [DCont Representation](dcont-representation.md) hold: an operation carrying a token whose `Gen` differs from the slot's current generation, or whose `BootEpoch` differs from the current epoch, SHALL be refused without effect on the current incarnation.

**NORMATIVE**:

1. A delivery, reply, resumption or completion bound to an `IncarnationToken` SHALL be checked against the slot's current `(BootEpoch, Gen)` before it takes effect. A stale token SHALL be dropped and counted; it SHALL NOT resume, reply to or mutate a later incarnation.
2. Where CCS can establish statically that an incarnation-pinned value is used after the incarnation it names has ended (for example, a token captured in a frame that survives the restart it was minted before), it SHALL reject the use with `CCS8374` (`ActorRefStaleIncarnation`).
3. `BootEpoch` SHALL be strictly positive (`BootEpoch >= 1`, never `0`) and persisted across reset: in the no-init last-words region of [Scheduler Contract §9](scheduler-contract.md) on the freestanding profile, or in a monotone non-volatile counter where the platform provides one. Each boot SHALL increment it before the supervision tree is armed, and the increment SHALL be recorded as `EvtBootReset`. Because `BootEpoch >= 1` excludes logical zero, both `ActorRef<'Msg>` and `IncarnationToken` have `ZeroInhabited = false` (`CCS8530` on `Array.zeroCreate` or zero-filling `Arena.alloc`; use `Option<ActorRef<'Msg>>` or explicit initialization). This contrasts with §2's payload-free lifecycle DUs (`SlotState`, `StopSeverity`, `IncarnationFate`, etc.), which are `ZeroInhabited`.

## 4. NTU Width Discipline

`Slot`, `Gen`, every DU discriminant of §2, and every mailbox slot index are plain `int`. Their width is not declared; it is the width coeffect CCS settles as `NTUWidth.Selected` from the analysed range and the build manifest's capacities ([NTU Types §2.1](ntu-types.md), [Numeric Selection](numeric-selection.md)): typically `i4` on a CIRCT fabric target, `i8` or `i16` on an MCU, `i32` on a cloud target. Narrowing a supervision table to the bound the manifest proves is the purpose of the rule, not an optimisation of it.

`NTUWidth.Resolved (WidthDimension ...)` SHALL be used for these fields strictly at a hardware, ABI or atomic-carrier boundary: a field packed into an atomic word for a first-claim (§2, rule 2), a register-mapped peripheral status, or a BAREWire boundary. At such a boundary the carrier width is the platform's declared dimension and the field is placed inside it; the field's own width remains `Selected`. A supervision structure SHALL NOT widen `Slot` or `Gen` to a pointer- or register-named dimension away from such a boundary.

## 5. Control-Plane Layout and the Prospero Step

Prospero's state is one structure-of-arrays per supervision domain:

```clef
let literal MAX_GEN = 65535

type SlotHeader : struct(layout = BitPacked) = {
    State    : SlotState
    Severity : StopSeverity
    Fate     : IncarnationFate
    Gen      : int
} invariant (0 <= Gen && Gen <= MAX_GEN)

type ControlPlane : structOfArrays(alignment = CacheLine), noCopy = {
    Header        : View<SlotHeader>
    RestartCount  : View<int>
    WindowStart   : View<int<ms>>
    TeardownCount : View<int>
    Mailbox       : View<int>
} invariant (View.sameLength5 (View.asReadOnly Header) (View.asReadOnly RestartCount) (View.asReadOnly WindowStart) (View.asReadOnly TeardownCount) (View.asReadOnly Mailbox)
             && View.disjointAll5 (View.asReadOnly Header) (View.asReadOnly RestartCount) (View.asReadOnly WindowStart) (View.asReadOnly TeardownCount) (View.asReadOnly Mailbox))
```

**NORMATIVE**:

1. The control-plane type SHALL carry `structOfArrays(alignment = CacheLine), noCopy`. Its type `invariant` is a header-only `CT_TYPE_INVARIANT` ([Erasable Contracts §2](erasable-contracts.md)): equal column lengths (`View.sameLength5`, the fixed-arity form of `Clef.Core.StructOfArrays.View`, which admits heterogeneous column element types) and pairwise column disjointness (`View.disjointAll5`, the fixed-arity pairwise form of `View.disjoint`). It is erased; no runtime check is emitted.
2. Per-slot headers SHALL use `struct(layout = BitPacked)` wherever every field is statically bounded, which §4 and §6 guarantee for `Gen` and which §2 guarantees for every discriminant.
3. Every column type SHALL be `ZeroInhabited`, so that the control plane is zero-initialized as all-`SlotVacant` (`CCS8530` otherwise).
4. The control plane SHALL be placed outside every actor arena. A restart that resets an actor's arena SHALL NOT touch control-plane storage, and no actor-arena reference SHALL alias a control-plane column.
5. The control plane SHALL be advanced only by a pure step function, `prosperoStep : ControlEvent -> ControlPlane -> ControlPlane` in its specification form, realized in place under `noCopy`. The step runs on the elevated control-plane context of [Scheduler Contract §5](scheduler-contract.md): an elevated thread (`SCHED_FIFO` or `SCHED_DEADLINE`) on hosted Linux, a Handler-mode ISR at a reserved priority on the freestanding profile.
6. The step SHALL NOT block, allocate, send through the message fabric, or wait on data-plane capacity. Where CCS can establish that a step path contends for a bounded data-plane resource (a mailbox, envelope pool or slab shared with turns), it SHALL reject the path with `CCS8375` (`ControlPlaneDataPlaneContention`).

## 6. Generation Wrap-Around and Saturation

`Gen` is incremented on each restart. Because its width is selected (§4), it has `genBits` bits and `2^genBits` values. Restart intensity is bounded by the supervisor's window: at most `R` restarts per window `T`, where `T` is an RFC 0011 duration (`int<ms>` or `int<s>`, [Units of Measure](units-of-measure.md)). The earliest wrap occurs no sooner than

```
wrapHorizon = 2^genBits * T / R
```

**NORMATIVE**:

1. CCS SHALL discharge, in `QF_LIA` over the manifest's literals, either that `wrapHorizon` meets or exceeds the declared deployment horizon of the supervision domain, or that the slot saturates: when `Gen` reaches `2^genBits - 1`, the next restart directive SHALL instead transition the slot permanently to `SlotRetired` and record `EvtRetire`.
2. Saturation SHALL be permanent within the boot epoch. `Gen` SHALL NOT wrap to a value a live `IncarnationToken` may hold.
3. If neither the horizon bound nor saturation can be established (an unbounded `R`, a `T` without a measure, a `Gen` whose width is not settled), the supervision declaration SHALL be rejected with `CCS8370` (`ActorGenWrapUnbounded`).

## 7. Two-Stage Non-Blocking Quiescence

A slot in `SlotQuarantined` is retired from service without blocking the control plane. Quiescence proceeds in two stages, each advanced by successive `prosperoStep` events, never by waiting.

**Stage 1: execution quiescence.**

1. The active `DCont` turn, if any, runs to its next cut or completion ([Scheduler Contract §4](scheduler-contract.md)); it is never preempted.
2. Every active cut guard of the incarnation is canceled. A suspended frame is claimed for retirement through the atomic `cutClaim` of [DCont Representation §6](dcont-representation.md) (`VC-ONE`): exactly one of an arriving `ResumptionEdge` delivery and Prospero retirement wins each frame.

**Stage 2: external quiescence.**

1. Each external `ResumptionEdge` (I/O, DMA, `RpcReplyReady`) the incarnation armed is canceled through the 3-op `PlatformAsync` boundary ([Platform Bindings](platform-bindings.md#platformasync-quiescence-boundary)). `QuiescedNow` decrements the slot's `teardownCount` immediately; `CancelPending` decrements it when the post-quiescence `onComplete` arrives. Stage 2 does not advance until `teardownCount = 0`.
2. Foreign handles recorded in the incarnation's `TeardownLedger` are finalized. In this phase the ledger is single-actor-confined: a foreign handle SHALL be owned by exactly one actor's ledger, and a handle that escapes its owning actor (sent in a message, stored in a shared region, captured by another actor's frame) SHALL be rejected with `CCS8371` (`ForeignHandleEscapesActor`, [FFI Boundary](ffi-boundary.md)).
3. The mailbox is drained, and the compiler-emitted `VC-ABORT-DROP` drop map ([DCont Representation §6](dcont-representation.md)) runs over every live standalone `pi = 1` region of the incarnation. The drop map's region set and the `TeardownLedger` are strictly disjoint (`CCS8367`): no resource is finalized twice and none is finalized by neither.
4. The `DCont` frame and the actor arena are reset.
5. The slot transitions to `SlotDown`, to `SlotInitializing` (and thereafter `SlotActive`) under `DirRestart`, or to `SlotRetired` under `DirRetire` or saturation (§6).

**NORMATIVE**: An `onComplete` SHALL be delivered at most once per submission and never after the slot has left `SlotQuarantined` for the incarnation that submitted it. A `PlatformAsync` realization that can deliver a completion after quiescence was reported, or more than once, violates this chapter; where CCS can establish such a path in a binding it SHALL reject it with `CCS8373` (`PlatformAsyncQuiescenceViolation`).

## 8. Reserve/Commit Bounded Sends

Every bounded send is two-phase, realizing [Scheduler Contract §6](scheduler-contract.md):

1. **Reserve.** At the send site, one unit of receiver credit is reserved against the receiving slot's mailbox. If none is available the send fails immediately: a synchronous send returns `Error RpcAdmissionRefused` (or `RpcOwnedAdmissionRefused` returning the request); an asynchronous send increments the §6 refusal counter and records `EvtAdmissionRefused`. Nothing is buffered on the sender's side.
2. **Commit.** The message is written into the reserved slab slot and published exactly once. A reservation SHALL be committed or released; it SHALL NOT be committed twice.
3. **Release.** On consumption the receiver frees the slab slot strictly before returning the credit, so that a credit is never observable while its slot is still occupied.

A send to a slot not in `SlotActive` or `SlotInitializing` is refused at reserve. Reserved credit held by a quarantined slot's senders is released by stage 2 of §7.

### 8.1 Dynamic Actor-Initiated Spawn and Standalone Async Timer Edges (Phase B)

An actor MAY spawn another actor from within a turn:

```clef
type ActorBehavior<'Msg> = 'Msg -> unit

val Actor.spawn<'Msg> : ActorBehavior<'Msg> -> Result<ActorRef<'Msg>, RpcFault>
val Actor.spawnState<'State, 'Msg> : ('State -> 'Msg -> 'State) -> 'State -> Result<ActorRef<'Msg>, RpcFault>
```

`Actor.spawnState behavior initialState` and the two-argument overload `Actor.spawn behavior initialState` run the stateful behavior once per message, carrying its returned state into the next turn. All spawn forms follow the same admission rules.

**NORMATIVE**:

1. Dynamic spawn SHALL be bounded by the supervision domain's manifest `maxActors` ([Scheduler Contract §6](scheduler-contract.md)). A spawn claims one slot in `SlotVacant` and performs exactly the admitted `SlotVacant -> SlotInitializing` transition of §2; it introduces no new lifecycle state and no new transition.
2. When no slot of the domain is in `SlotVacant`, the spawn SHALL return `Error RpcAdmissionRefused` immediately and record `EvtAdmissionRefused`. It SHALL NOT block, retry, grow the control plane, or evict an occupied slot. A slot in `SlotRetired` is never reclaimed within the boot epoch (§2).
3. The slot claim SHALL be a single atomic first-claim on the slot header ([Atomic Operations](atomic-operations.md)) taken against the `maxActors`-sized control plane of §5. Spawn admission SHALL NOT draw on the reserved control-plane capacity of [Scheduler Contract §5](scheduler-contract.md): a domain whose data plane is saturated by spawn refusals SHALL still be able to retire, restart and escalate. A spawn path that contends for control-plane capacity is rejected with `CCS8375`.
4. The spawned incarnation is placed under the spawning actor's supervisor and its `RestartStrategy` (§9). `RestForOne` orders slots by spawn order, including dynamically spawned slots.
5. Only the returned `ActorRef<'Msg>` escapes to user code. The `IncarnationToken` of the new incarnation remains control-plane state (§3).

`val Actor.armTimer : int<ms> -> int -> int` takes a delay and an expiry tag and returns the armed tag.

A **standalone async timer** is a timer armed by a turn without an enclosing synchronous call. It lowers as an external `ResumptionEdge` delivery of [DCont Representation](dcont-representation.md) on the interrupt member, carrying the source tag `TimerExpiry` and bound to the arming incarnation's `IncarnationToken`. It is governed by the 3-op `PlatformAsync` quiescence boundary ([Platform Bindings](platform-bindings.md#platformasync-quiescence-boundary)) exactly as I/O and DMA edges are: stage 2 of §7 cancels every armed timer, `QuiescedNow` or `CancelPending` decrements `teardownCount`, and an expiry delivered after reported quiescence or more than once is rejected with `CCS8373`. A stale-token expiry is dropped and counted (§3).

### 8.2 Count-Bounded Star-Free Pat Mailbox Protocols (Phase B)

A mailbox MAY declare a **Pat protocol**: a commutative mailbox type over the message tags of `'Msg`, in which `!Tag` records a send obligation and `?Tag` a receive capability, and in which every multiplicity carries a compile-time finite upper bound.

**NORMATIVE**:

1. **Count-bounded, star-free.** A protocol SHALL be star-free: every tag's multiplicity SHALL have a compile-time finite upper bound. Settlement is a post-HM, Tier-2 PHG coeffect: each protocol state is a multiset of tag counts, and every send, receive and spawn site emits linear constraints over those counts discharged by the ProofKernel in `QF_LIA`. An unbounded `*`, or any protocol whose inclusion check leaves the decidable `QF_LIA` fragment (including the $\Pi_2^P$ inclusion problem of unrestricted commutative regular expressions), SHALL be rejected with `CCS8376` (`PatProtocolUnboundedStar`). The ProofKernel SHALL NOT be asked to decide an unbounded star.
2. **Zero-leakage ghost state.** The protocol state of a mailbox SHALL be carried as `prove let` ghost state ([Erasable Contracts §6](erasable-contracts.md)). It is erased before lowering, occupies no storage, and generates no instruction. A reference to that state from runtime code is `CCS8485`.
3. **Multiset conformance.** A send that exceeds a declared `!` bound, a receive with no matching `?` capability, or a path that ends with an undischarged obligation SHALL be rejected with `CCS8377` (`PatProtocolMultisetViolation`).
4. **Admission-sensitive transitions.** Because a bounded send can be refused at reserve (§8), a send SHALL advance the protocol state only on the `Ok` branch of its reservation. On the `Error RpcAdmissionRefused` branch the state SHALL be unchanged. A protocol whose conformance depends on a refused send having been delivered is `CCS8377`.
5. **O(1) selective receive.** A selective receive over a protocol lowers to a per-tag dispatch table indexed by the settled tag discriminant, with constant-time lookup and no scan of the mailbox. Each tag SHALL appear at most once in the table and SHALL lie within the closed tag range of `'Msg`. A duplicate, overlapping or out-of-range entry is `CCS8378` (`PatSelectiveReceiveDuplicateTag`).
6. **Control-plane peer-failure visibility.** Failure of a protocol peer SHALL be observed through the control plane only: as an `RpcFault` value at a synchronous call site (§9) or through the supervisor's directive (§9). A protocol SHALL NOT declare, and the runtime SHALL NOT synthesize, data-plane failure messages; peer failure never consumes mailbox capacity (§5, [Scheduler Contract §5](scheduler-contract.md)).

The reactor-join diagnostic `CCS8379` (`ReactorCombineNotAssociative`) is allocated beside these codes and is specified in [Incremental Computation §15](incremental-computation.md#15-deterministic-single-latency-domain-reactor-phase-b).

## 9. Restart Strategies and Directives

On a fate claim, the supervisor selects a `SupervisorDirective` under its `RestartStrategy`:

| Strategy | Scope of `DirRestart` |
|---|---|
| `OneForOne` | the faulted slot only |
| `OneForAll` | every slot of the supervision domain |
| `RestForOne` | the faulted slot and every slot spawned after it |
| `Temporary` | none; the slot is not restarted (`DirStop` leads to `SlotRetired`) |

A restart that would exceed `R` within `T` (§6) SHALL become `DirEscalate`, recording `EvtEscalate` and delivering the fault to the parent supervisor as a direct call on the control plane, never as a data-plane message. Every directive SHALL be recorded in the control-plane event record ([Scheduler Contract §9](scheduler-contract.md)) and captured by the deterministic-replay source sequence ([Scheduler Contract §7](scheduler-contract.md)).

A callee's fault routes to the callee's own supervisor. A caller blocked on that callee receives the corresponding `RpcFault` as a value ([Synchronous RPC and Wait Classification](synchronous-rpc-liveness.md)); the caller's supervisor is not involved unless the caller itself faults.

Turn budgets are logical fuel checks settled on the PHG ([Scheduler Contract §4](scheduler-contract.md)); their exhaustion claims `FateBudgetFault`. Where a turn calls opaque foreign code whose fuel cannot be proved and no hardware or OS watchdog backstop is declared for the profile, CCS SHALL reject the call with `CCS8372` (`TurnFuelUnprovedOpaqueFfi`).

## 10. Diagnostics

| Code | Severity | Name | Meaning |
|---|---|---|---|
| CCS8364 | Error | `DContStateOutOfRange` | A store to a frame discriminant writes a literal outside `[0, N+1]` ([DCont Representation §6](dcont-representation.md), `VC-STATE`) |
| CCS8365 | Error | `DContDoubleResume` | A suspended frame can be resumed, or resumed and retired, more than once; the `cutClaim` first-claim is not established (`VC-ONE`) |
| CCS8366 | Error | `DContNonCopyableMultiShot` | A multi-shot frame captures a slot outside the `PureCopyable` whitelist, or multi-shot is declared on an actor frame (`VC-MULTI`) |
| CCS8367 | Error | `DContAbortDropOverlap` | A `VC-ABORT-DROP` drop map omits a live standalone `pi = 1` region, or overlaps the `TeardownLedger` (§7) |
| CCS8368 | Error | `ReplyTokenNotConsumed` | A callee path ends without consuming its linear `ReplyToken<'Reply>` ([Synchronous RPC and Wait Classification](synchronous-rpc-liveness.md)) |
| CCS8369 | Error | `ReplyTokenDoubleUse` | A `ReplyToken<'Reply>` is consumed more than once on some path |
| CCS8370 | Error | `ActorGenWrapUnbounded` | Neither the generation wrap horizon nor saturation to `SlotRetired` is established (§6) |
| CCS8371 | Error | `ForeignHandleEscapesActor` | A foreign handle escapes the single actor whose `TeardownLedger` owns it (§7) |
| CCS8372 | Error | `TurnFuelUnprovedOpaqueFfi` | A turn calls opaque foreign code with unproved fuel and no declared watchdog backstop (§9) |
| CCS8373 | Error | `PlatformAsyncQuiescenceViolation` | A `PlatformAsync` binding can complete after reported quiescence or more than once (§7) |
| CCS8374 | Error | `ActorRefStaleIncarnation` | An incarnation-pinned value is used after the incarnation it names has ended (§3) |
| CCS8375 | Error | `ControlPlaneDataPlaneContention` | A control-plane step path contends for bounded data-plane capacity (§5) |
| CCS8376 | Error | `PatProtocolUnboundedStar` | A mailbox protocol uses an unbounded `*` or a non-finite multiplicity domain, leaving decidable `QF_LIA` (§8.2) |
| CCS8377 | Error | `PatProtocolMultisetViolation` | A send or receive violates the declared bounded `!`/`?` multiset protocol or an admission-sensitive transition (§8.2) |
| CCS8378 | Error | `PatSelectiveReceiveDuplicateTag` | A selective-receive tag table is ambiguous or out of range (§8.2) |
| CCS8379 | Error | `ReactorCombineNotAssociative` | A parallel reactor join's `combine` lacks proved associativity via `prove` + `Proof.equals`/`Proof.equalsPointwise`, or violates balanced `QF_LRA` port conservation ([Incremental Computation §15](incremental-computation.md#15-deterministic-single-latency-domain-reactor-phase-b)) |

`CCS8360`–`CCS8363` are allocated to synchronous RPC ([Synchronous RPC and Wait Classification](synchronous-rpc-liveness.md#diagnostics)). Front-end trapping of a `sat` obligation remains `CCS8350` (`ActTrapFrontend`, [Obligation Elision and Bootstrap](obligation-elision-and-bootstrap.md)), and region escape remains `CCS8102` ([Memory Regions](memory-regions.md)).

## 11. Normative Requirements

1. The types of §2 SHALL be closed `: struct` unions in one-to-one correspondence with their Rocq `Inductive`s; every payload-free union of §2 SHALL have a `ZeroInhabited` first case, `RpcOwnedFault<'Req>` SHALL be `ZeroInhabited` iff `'Req` is, and `ActorRef<'Msg>` / `IncarnationToken` SHALL carry `invariant (BootEpoch >= 1)` so `ZeroInhabited = false` (`CCS8530`).
2. `StopSeverity` SHALL be monotone, `IncarnationFate` write-once and exclusive, and `SlotRetired` absorbing (§2).
3. Every incarnation-bound effect SHALL be checked against the current `(BootEpoch, Gen)`, and `BootEpoch` SHALL persist across reset (§3).
4. Slot, generation, discriminant and mailbox fields SHALL be `Selected`-width `int`, resolved to a declared dimension only at a hardware, ABI or atomic-carrier boundary (§4).
5. The control plane SHALL be a `noCopy` cache-line-aligned structure-of-arrays outside every actor arena, advanced only by a pure, non-blocking step on the elevated control-plane context (§5).
6. Generation wrap SHALL be excluded by the `QF_LIA` horizon bound or by permanent saturation to `SlotRetired` (§6).
7. Restart and retirement SHALL pass through both quiescence stages of §7 without blocking.
8. Bounded sends SHALL reserve before commit, refuse immediately on exhausted credit, and free the slab slot before returning credit (§8).
9. Dynamic spawn SHALL be bounded by `maxActors`, SHALL return `Error RpcAdmissionRefused` when no slot is vacant, and SHALL NOT contend with control-plane capacity; standalone async timers SHALL be `TimerExpiry` resumption edges subject to `PlatformAsync` quiescence (§8.1).
10. Mailbox protocols SHALL be count-bounded and star-free, settled in `QF_LIA` as erased ghost state, advanced only on admitted sends, dispatched in O(1) per tag, and SHALL expose peer failure through the control plane only (§8.2).

## 12. Related Chapters

- [Scheduler Contract](scheduler-contract.md) — dispatch, turn discipline, control-plane immunity, admission, replay and the event record this chapter's guarantees rest on.
- [Synchronous RPC and Wait Classification](synchronous-rpc-liveness.md) — the typed RPC surface, `RpcFault`, the reply table and `ReplyToken<'Reply>`.
- [DCont Representation](dcont-representation.md) — the frame, `ResumptionEdge` and the `VC-ONE`, `VC-MULTI`, `VC-ABORT-DROP` and `VC-STATE` obligations.
- [Platform Bindings](platform-bindings.md#platformasync-quiescence-boundary) — the 3-op `PlatformAsync` quiescence boundary.
- [NTU Types](ntu-types.md) — `Selected` versus `Resolved` width.
- [Discriminated Union Representation](discriminated-union-representation.md) — inline-value layout of the §2 unions.
- [Atomic Operations](atomic-operations.md) — first-claim and the `Split32Seqlock` telemetry carrier.
- [FFI Boundary](ffi-boundary.md) and [Memory Regions](memory-regions.md) — `TeardownLedger` confinement and region reset.
- [Fractional Permissions and Execution Lanes](fractional-permissions.md) — intra-actor payload borrowing versus `pi = 1` moves.
- [Erasable Contracts](erasable-contracts.md) — `CT_TYPE_INVARIANT` and `decreases`-based fuel elision.
