---
key: spine-0173
title: Spine 173: actors, synchronous RPC wait classification, and the Ariel scheduler contract
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** when a synchronous inter-actor call (`PostAndReply`) has `Unresolved` wait classification (dynamic routing or an unproved candidate cycle), the implementation accepts it with diagnostic `diag.rpc.unresolved-wait` naming the missing justification and lowers it automatically to supervised timeout execution (matching `synchronous-rpc-liveness.md` line 75). The project owner's words: "1". The alternative considered was refusing `Unresolved` sites at compile time unless explicitly annotated with `[<SupervisedRpc(timeoutMs = ...)>]`. The other calls in this set are proposals in their wording.

The third set of the representation and regions layer. Clef separates concurrent execution into three distinct roles: **Olivier** (actor turns and isolated mailbox state), **Prospero** (supervision: restart, retirement, escalation), and **Ariel** (the dispatch scheduler). `scheduler-contract.md` defines the conformance contract every Ariel implementation satisfies: **user code never addresses the scheduler**, every **actor turn** runs atomically to completion without scheduler preemption (budget exhaustion is a supervisor fault, never a scheduling event), every ready actor is dispatched within a finite number of scheduling events, control-plane supervision never contends with bounded data-plane capacity, no sender-side buffering masks receiver backpressure, and turn-granularity dispatch never crosses a latency domain. Above Ariel, `synchronous-rpc-liveness.md` statically classifies every synchronous inter-actor call (`PostAndReply`, as opposed to async `Tell` `<!`) into `AcyclicStatic`, `OrderedCyclic`, or `Unresolved`, rejecting proved simultaneous blocking cycles unless explicitly supervised and lowering `Unresolved` sites automatically to supervised timeout execution with a diagnostic.

```
actors, RPC liveness & Ariel scheduler contract
├─ actor isolation & turns       one logical turn at a time; run-to-completion without preemption; budget exhaustion -> fault
├─ Ariel scheduler contract      no user-addressable scheduler API; finite fairness; control-plane immunity; no cross-domain dispatch
├─ admission & backpressure      freestanding bounds all mailboxes/channels; never buffer on sender side to mask receiver exhaustion
├─ synchronous RPC wait class    Tell (<!) adds no wait edge; PostAndReply classified statically:
│  ├─ AcyclicStatic              sound summary, acyclic wait-for graph -> zero annotation, zero diagnostic
│  ├─ OrderedCyclic              connection cycle with proved acyclic blocking priority (inferred or [<RpcPriority(n)>])
│  ├─ proved deadlock cycle      refused unless explicitly supervised
│  └─ Unresolved                 dynamic routing or unproved candidate cycle:
│     ├─ accepted with diagnostic, lowered to supervised timeout execution (synchronous-rpc-liveness.md)  (decided)
│     └─ refused at compile time until programmer explicitly writes [<SupervisedRpc(timeoutMs = ...)>]    (not chosen)
└─ delimited continuations       a cut (let! / receive / RPC wait) captures a one-shot continuation: invocation, return point, live values, owned resources (flat frame, no dynamic prompt search)
```

Where each entry comes from: the decision; `scheduler-contract.md` §§1–10; `synchronous-rpc-liveness.md` ("Scope", "Wait Classification", "Developer Override"); `dcont-representation.md` §§1–2; set 167.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| May user code call or configure the Ariel scheduler directly? | No: the scheduler's clients are only the supervisor and the compiler; no user-addressable scheduler API exists | `term.scheduler`, `rule.scheduler.not-user-addressable` |
| May the scheduler preempt or interleave an actor's turn? | No: every turn runs atomically to completion; turn-budget exhaustion is reported to the supervisor as a fault | `term.actor`, `term.actor.turn`, `rule.scheduler.turn-atomic` |
| Does a ready actor wait forever for dispatch? | No: dispatched within a finite number of scheduling events under the implementation's assumption manifest | `rule.scheduler.fairness` |
| Can full mailboxes or channels starve supervision or cause hidden sender-side buffering? | No: control-plane supervision has reserved immunity, and senders never buffer to mask receiver backpressure | `rule.scheduler.control-plane-immunity` |
| May turn-granularity dispatch cross a latency domain (e.g. a network hop)? | No: cross-domain progress is handled by supervision deadlines and escalation | `rule.scheduler.no-cross-domain-dispatch` |
| What happens to a proved simultaneous blocking cycle or contradicting `[<RpcPriority>]`? | Refused at compile time (unless explicitly under a supervised contract for a cycle) | `term.wait-class`, `rule.rpc.deadlock-refused` |
| What happens when a synchronous RPC's wait class is `Unresolved` (dynamic routing or unproved candidate cycle)? | Emits diagnostic `diag.rpc.unresolved-wait` naming the missing justification and lowers automatically to supervised execution with a timeout (decided) | `rule.rpc.unresolved-supervised` |

**In a program.**

| Written | Classification / outcome |
|---|---|
| `logger <! LogEntry msg` (async `Tell`) | no wait-for edge; not classified by wait analysis |
| `inventory.PostAndReply (Query item)` where `caller -> inventory` is acyclic | `AcyclicStatic`: accepted, zero annotation, zero diagnostic |
| `[<RpcPriority(2)>] let r = svc.PostAndReply req` contradicting a checked blocking dependency | refused (`diag.rpc.deadlock-cycle`) |
| `A` and `B` proved to wait synchronously on each other simultaneously without supervision | refused (`diag.rpc.deadlock-cycle`) |
| `dynActor.PostAndReply req` (target handle routed dynamically) | `Unresolved (UnresolvedRouting DynamicHandle)`: accepted with diagnostic `diag.rpc.unresolved-wait` and lowered to supervised timeout execution |
| `[<SupervisedRpc(timeoutMs = 5000)>] let r = dynActor.PostAndReply req` | explicit `RequestedSupervision`: accepted under supervised timeout |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| An actor has no intra-actor data races because no two turns of the same actor ever interleave | `rule.scheduler.turn-atomic` |
| A simulated scheduler substituting scripted time, completion, and arrival sources yields deterministic replay (`scheduler-contract.md` §7) | `term.scheduler` and `scheduler-contract.md` §7 |
| A suspension point (`let!`, `receive`, synchronous RPC) captures a one-shot delimited continuation that retains the invocation identity, return point, live values and owned resources, including the actor's exclusive state; resumption restores all of them and consumes the completion right once. Its flat-frame representation needs no dynamic prompt search | `dcont-representation.md` §2; [Coexponential Exploration](https://arxiv.org/abs/2610.12911) §§4.1–4.2 |
| Each conforming implementation publishes an assumption manifest naming its profile (Freestanding, MicroVM, Container, Hosted, Isolate, Simulated) and authority position (Sovereign, Federated, Replicated) | `scheduler-contract.md` §§7–8 |

**Four calls I made.**

1. **Accept `Unresolved` synchronous RPC sites with a diagnostic and lower them to supervised timeout execution, matching `synchronous-rpc-liveness.md` line 75.** This was the question of the set, and it is decided so. Because dynamic actor routing (handles returned from spawn or routed by message content) is common in real actor systems, automatically falling back to supervised timeout execution with a clear diagnostic keeps programs compilable while withholding the static deadlock-freedom claim.
2. **Capture the core Ariel conformance invariants in five rules** (no user API, turn atomicity, finite fairness, control-plane immunity / no sender-side buffering, no cross-domain dispatch), matching `scheduler-contract.md` §10 items 1–8.
3. **Enter two diagnostics with names and no codes** (`diag.rpc.deadlock-cycle` and `diag.rpc.unresolved-wait`), because `synchronous-rpc-liveness.md` does not assign `CCS` codes to wait classification diagnostics yet.
4. **Leave control-plane telemetry rings (`scheduler-contract.md` §9), Prospero restart strategies, and `Atomic.*` memory-ordering intrinsics to follow-up sets** so this set focuses cleanly on the actor/scheduler/RPC contract.

**The alternative, not chosen.** Refuse `Unresolved` synchronous RPC sites at compile time (`SHALL NOT`) unless the programmer explicitly annotates the call with `[<SupervisedRpc(timeoutMs = ...)>]` (choosing an explicit timeout rather than an implicit default), `[<RpcPriority(n)>]`, or refactors it to async `Tell` (`<!`).

**Left to later sets.**

- Control-plane observability event ring and last-words reset region (`scheduler-contract.md` §9).
- Low-level `Atomic.*` memory-ordering intrinsics (`atomic-operations.md`) for library-level channel and lock-free primitives.
- Prospero supervision tree restart/escalation policies and actor mailbox capacity manifests.
- Assigning `CCS` diagnostic codes to synchronous RPC wait classification.

**Found in the chapters, not resolved.**

- **`synchronous-rpc-liveness.md` line 75 accepts `Unresolved` sites under supervised timeout execution** without specifying what default timeout value is used when `[<SupervisedRpc(timeoutMs = ...)>]` is not written.
- **No `CCS` diagnostic codes are assigned in `synchronous-rpc-liveness.md`** for proved deadlock cycles, invalid `[<RpcPriority>]`, or `Unresolved` wait sites.

:::add{key=sec.representation.concurrency kind=section parent=ch.representation after=sec.representation.regions}
# Actors, synchronous RPC, and the scheduler contract
Actor turn atomicity, Ariel scheduler conformance invariants, and static wait classification of synchronous inter-actor calls.
:::

:::add{key=term.actor kind=term parent=sec.representation.concurrency forms="actor,actors"}
# actor
An isolated concurrent entity with a mailbox and private state that communicates by message passing and executes one [actor turn][term.actor.turn] at a time.
:::

:::add{key=term.actor.turn kind=term parent=term.actor forms="actor turn,actor turns,turn,turns"}
# actor turn
The execution of an [actor][term.actor] from one scheduling resume event to its next suspension, completion, or fault.
:::

:::add{key=term.scheduler kind=term parent=sec.representation.concurrency after=term.actor forms="scheduler,Ariel scheduler"}
# scheduler
The implementation component (Ariel) that dispatches ready [actors][term.actor] for execution under the supervision of Prospero without exposing a user-addressable language API.
:::

:::add{key=term.wait-class kind=term parent=sec.representation.concurrency after=term.scheduler forms="wait classification,wait class"}
# wait classification
The compile-time deadlock-freedom classification (`AcyclicStatic`, `OrderedCyclic`, or `Unresolved`) assigned to a synchronous inter-[actor][term.actor] call from the program's wait-for graph.
:::

:::add{key=diag.rpc.deadlock-cycle kind=diagnostic parent=sec.representation.concurrency code=CLEF7009}
# feasible synchronous RPC deadlock or invalid priority
A synchronous inter-actor call participates in a cycle proved to permit simultaneous blocking without an explicit supervised contract, or declares an `[<RpcPriority>]` contradicting required blocking dependencies.
:::

:::add{key=diag.rpc.unresolved-wait kind=diagnostic parent=sec.representation.concurrency after=diag.rpc.deadlock-cycle code=CLEF7010}
# unresolved synchronous RPC wait classification
A synchronous inter-actor call has unresolved routing or an unproved candidate wait cycle and lowers to supervised timeout execution.
:::

:::add{key=rule.scheduler.not-user-addressable kind=rule parent=sec.representation.concurrency keyword="SHALL NOT" binds=term.party.implementation
       subject=term.scheduler}
The implementation SHALL NOT expose a language-level API permitting user programs to address the [scheduler][term.scheduler] directly.
:::

:::add{key=rule.scheduler.turn-atomic kind=rule parent=sec.representation.concurrency keyword=SHALL binds=term.party.implementation
       subject=term.actor.turn}
The implementation SHALL run each [actor turn][term.actor.turn] to completion without scheduler preemption, mid-turn migration, or interleaving another turn of the same [actor][term.actor], reporting any turn-budget exhaustion to the supervisor as a fault.
:::

:::add{key=rule.scheduler.fairness kind=rule parent=sec.representation.concurrency keyword=SHALL binds=term.party.implementation
       subject=term.scheduler}
The implementation SHALL dispatch every ready [actor][term.actor] within a finite number of scheduling events under its declared assumption manifest.
:::

:::add{key=rule.scheduler.control-plane-immunity kind=rule parent=sec.representation.concurrency keyword="SHALL NOT" binds=term.party.implementation
       subject=term.scheduler}
The implementation SHALL NOT allow bounded data-plane exhaustion (mailboxes, envelopes, or channels) to block control-plane supervision actions, or buffer on a sender's side of a boundary to mask receiver exhaustion.
:::

:::add{key=rule.scheduler.no-cross-domain-dispatch kind=rule parent=sec.representation.concurrency keyword="SHALL NOT" binds=term.party.implementation
       subject=term.scheduler}
The implementation SHALL NOT make a turn-granularity dispatch decision across a latency domain boundary.
:::

:::add{key=rule.rpc.deadlock-refused kind=rule parent=sec.representation.concurrency keyword="SHALL NOT" binds=term.party.program
       subject=term.wait-class raises=diag.rpc.deadlock-cycle}
A program SHALL NOT write a synchronous inter-[actor][term.actor] call proved to permit simultaneous cyclic blocking without an explicit supervised contract, or declare an explicit `[<RpcPriority>]` that contradicts required blocking dependencies.
:::

:::add{key=rule.rpc.unresolved-supervised kind=rule parent=sec.representation.concurrency keyword=SHALL binds=term.party.implementation
       subject=term.wait-class raises=diag.rpc.unresolved-wait}
Where a synchronous inter-[actor][term.actor] call has [wait classification][term.wait-class] `Unresolved`, the implementation SHALL emit a diagnostic naming the missing justification and lower the call to supervised execution governed by a timeout.
:::
