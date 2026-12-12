---
title: "Synchronous RPC and Wait Classification"
weight: 520
category: Semantics
status: normative
---

Clef classifies every synchronous request-and-reply call between actors by its contribution to the program's wait-for graph. The classification is computed at compile time, governs whether deadlock freedom is statically guaranteed for that call, and is surfaced to the developer through diagnostics and typed RPC call forms. The design rationale and its relationship to the session-types literature are developed in the [Deadlock Freedom design note](https://clef-lang.com/docs/design/concurrency/deadlock-freedom-as-an-obligation/). This section specifies the normative behavior.

The research account in [*Coexponential Exploration in the Clef Programming Language*](https://arxiv.org/abs/2610.12911), §§5.1–5.3 and 8.2, supplies a finite communication-summary construction and a rank argument excluding represented wait cycles. Its finite-batch completion lemma separately requires whole-continuation termination, request-selection fairness, delivery and terminal cleanup. These are manuscript results under stated premises; this chapter remains the normative owner of wait classification.

## Scope

This section governs synchronous inter-actor calls: a call that suspends the caller's continuation until the callee replies on a reply channel. Asynchronous sends (`Tell`) do not suspend the caller, contribute no edge to the wait-for graph, and are outside this section.

| Construct | Suspends caller | Wait-for edge | Classified |
|-----------|-----------------|---------------|------------|
| `actor <! msg` (Tell) | No | None | No |
| `Actor.postAndReply` and its typed variants ([Typed RPC Surface](#typed-rpc-surface)) | Yes | caller → callee | Yes |
| Parked `Actor.receive()` on a reply | Yes | caller → completer | Yes |

## The Wait-For Relation

Let \(W\) be a directed relation over actor behaviors. An edge `caller → callee` is in \(W\) whenever the caller issues a synchronous RPC to the callee and suspends until the reply. \(W\) is a may-wait over-approximation: a call site whose callee is selected from several candidates by control flow contributes an edge to each candidate.

Acyclicity of a sound may-wait relation is sufficient to exclude circular synchronous waits represented by that relation. A cycle in the over-approximation is a candidate: its edges may come from paths that cannot be taken together. A diagnostic asserting a feasible synchronous deadlock SHALL have evidence that the participating waits can be reached simultaneously. Without such evidence or a proved ordering that excludes the candidate, the static guarantee remains unresolved.

A finite sound summary can resolve the possible callees of a value-carried reference. Classification SHALL use the established dependency information rather than treating value carriage itself as a proof of undecidability. The analysis must account for all possible blocking dependencies within the region for which it claims the static guarantee.

The relation is carried on the joint-constraint axis of the [Program Hypergraph](program-hypergraph.md): each synchronous RPC node contributes a blocking-wait hyperedge whose source is the caller's suspended continuation and whose target is the callee's reply obligation.

## Wait Classification

Every synchronous RPC call site receives one classification:

```fsharp
type WaitClass =
    /// Possible callees covered by a sound summary, W acyclic at this site.
    /// No circular wait through the represented dependencies.
    /// No annotation, no diagnostic.
    | AcyclicStatic

    /// Connection cycle with a proved acyclic ordering of blocking actions.
    /// Priority inferred from checked dependencies; no annotation required.
    | OrderedCyclic of priority: int

    /// Static ordering remains unproved, or supervision was requested.
    /// Diagnostic emitted; supervised execution uses a timeout.
    | Unresolved of reason: WaitReason

and WaitReason =
    | UnresolvedRouting of RoutingKind
    | UnprovedWaitOrder
    | RequestedSupervision

and RoutingKind =
    | SelfReferencePassed     // Actor.self() sent for the callee to reply through
    | ContentRouted           // callee chosen by message content
    | DynamicHandle           // callee handle produced by runtime spawn
 
```

`WaitClass` is a Tier-2 PHG coeffect recorded on the RPC node and carried through saturation and lowering without recomputation. Like the other coeffects of [Closed-Set Type Constraints §1](closed-set-type-constraints.md), it is not part of nominal type identity and SHALL NOT be branched on as a `match 'T with` discriminant or in a `when` guard (`CCS8503`).

### AcyclicStatic

A sound summary covers the possible callees, and the strongly-connected-component analysis of \(W\) places this site in no cycle. This excludes circular synchronous waits through the represented dependencies. No annotation is written and no diagnostic is emitted.

### OrderedCyclic

The possible callees are covered by a sound summary and the site lies on a connection cycle, while the justified action-dependency graph admits a topological order. A connection cycle records references between actors. A blocking cycle records actions waiting on one another. A strictly increasing priority along every possible blocking chain excludes the latter. The priority is inferred from checked dependencies. No annotation is written.

A developer may propose a priority with `Actor.postAndReplyWithPriority priority` or select among valid orders. The priority argument supplies an ordering obligation. The implementation SHALL check it against the possible blocking actions and the premises used to exclude candidate edges. Labeling actions with priorities cannot remove a blocking dependency. An explicit priority that contradicts a required ordering, or whose required justification cannot be established, is a compile error.

### Unresolved

The static guarantee is withheld when the possible routing lacks a sound summary or the required wait ordering remains unproved. `UnresolvedRouting` records the former. `UnprovedWaitOrder` includes a candidate cycle over known endpoints whose simultaneous feasibility remains unresolved. The compiler emits a diagnostic naming the missing justification, and the call lowers to supervised execution governed by a timeout. The program is accepted under that runtime contract.

An explicit request for supervised execution records `RequestedSupervision`. A cycle proved to permit simultaneous blocking SHALL be diagnosed as a feasible synchronous deadlock and rejected unless the relevant calls explicitly use the supervised contract. A candidate cycle without that feasibility evidence SHALL be described as a conservative finding, with the unproved sites classified `Unresolved`.

## Compile-Time Behavior

Classification runs over the resolved Program Hypergraph using sound actor-reference summaries. A strongly-connected-component pass detects candidate cycles in \(W\), and a topological ordering constructs priorities for an acyclic action-dependency graph. These are graph algorithms and do not require an SMT query. Establishing the summaries or proving that candidate blocking edges cannot occur together can require additional evidence. A completed graph check can establish a cycle in the analyzed relation while leaving its runtime feasibility unresolved. Failure to compute or validate a rank discharges no static guarantee.

The ordering obligation is a Tier 2 obligation in the verification architecture. Where it depends on a library actor property, such as a pool never calling back into its caller, an applicable library lemma can supply that fact through a mode interface. The implementation SHALL establish the lemma's premises and retain the correspondence that makes its conclusion applicable to the wait relation.

Classification is sound and conservative. `AcyclicStatic` and `OrderedCyclic` exclude circular synchronous waits through the represented dependencies under their checked premises. An execution-safe site may remain `Unresolved` when the required summary or ordering is unavailable. Scheduler progress and any blocking outside this chapter's scope require their own realization contracts.

## Typed RPC Surface

Synchronous calls are ordinary typed functions of the `Actor` module. Priority and supervision are arguments, not attributes; the timeout is an RFC 0011 duration ([Units of Measure](units-of-measure.md)), never a bare integer.

```clef
Actor.postAndReply :
    ActorRef<'Msg> -> 'Req -> Result<'Reply, RpcFault>

Actor.postAndReplyContract :
    ('Req -> bool) -> ('Req -> 'Reply -> bool) -> ActorRef<'Msg> -> 'Req -> Result<'Reply, RpcFault>

Actor.postAndReplyWithPriority :
    int -> ActorRef<'Msg> -> 'Req -> Result<'Reply, RpcFault>

Actor.postAndReplySupervised :
    int<ms> -> ActorRef<'Msg> -> 'Req -> Result<'Reply, RpcFault>

Actor.tryPostAndReplyOwned :
    int<ms> -> ActorRef<'Msg> -> 'Req -> Result<'Reply, RpcOwnedFault<'Req>>
```

`Actor.tell target message`, also written `target <! message`, returns the mailbox admission result without waiting for a reply. `Actor.receive ()` parks the current behavior until its mailbox delivers the next message.

`RpcFault` and `RpcOwnedFault<'Req>` are the closed unions of [Prospero Supervision §2](prospero-supervision.md). `Actor.tryPostAndReplyOwned` returns the unconsumed request in every fault case, so a caller holding a linear or `pi = 1` request never loses it to a failed call.

The pre-RFC-0008 attribute forms `[<RpcPriority(n)>]` and `[<SupervisedRpc(timeoutMs = ...)>]` are retired. They are not CCS attributes and SHALL be rejected with `CCS0040` (`RemovedAttribute`), whose replacements are `Actor.postAndReplyWithPriority` and `Actor.postAndReplySupervised` respectively.

### Reply Semantics

Every outstanding synchronous call has one entry in a global, epoch-keyed `replyTable`, keyed by the caller's `IncarnationToken` and a per-call sequence number ([Prospero Supervision §3](prospero-supervision.md)). The callee receives a linear `ReplyToken<'Reply>` naming that entry.

1. **Linear reply token.** On every path of the callee's handler, the `ReplyToken<'Reply>` SHALL be consumed exactly once: by replying, or by the callee's own fault, which Prospero resolves on its behalf. A path that ends without consuming it is rejected with `CCS8368` (`ReplyTokenNotConsumed`); a path that consumes it twice with `CCS8369` (`ReplyTokenDoubleUse`).
2. **Dependent reply contracts.** A call site MAY state erased `require` and `ensure` contracts relating the request to the reply ([Erasable Contracts](erasable-contracts.md)); the `ensure` is discharged at the callee's reply and assumed at the caller's `Ok` arm. The contracts are erased; they add no runtime check. In `Actor.postAndReplyContract`, the caller proves the first predicate for the request. At each `ReplyToken.reply`, the callee discharges the second predicate for that request and reply. The caller assumes it in the `Ok` arm. Both predicates erase to zero runtime instructions.
3. **Exact-once resolution.** A `replyTable` entry is resolved exactly once, by a single atomic first-claim between the callee's reply, the timeout, and the callee's fault. The winner writes the result and fires `RpcReplyReady` ([DCont Representation §2](dcont-representation.md)); a loser is dropped. A reply that arrives after the timeout won is discarded and counted; it never reaches the caller.
4. **Timeouts return to the caller.** Timeout expiry resolves the entry to `Error RpcTimeout` (or `RpcOwnedTimeout req`) and resumes the caller with that value. It is not a fault of the caller, and the caller's supervisor is not invoked.
5. **Callee faults route to the callee's supervisor.** A crash, budget fault or stop of the callee is handled by the callee's Prospero supervisor ([Prospero Supervision §9](prospero-supervision.md)); the caller receives `RpcCalleeCrashed`, `RpcBudgetFault` or `RpcCalleeStopped` as a value. Refusal at admission returns `RpcAdmissionRefused` ([Prospero Supervision §8](prospero-supervision.md)).

## Developer Override

The classification is visible and steerable at the call site. Three resolutions are available when a site is flagged:

```clef
// 1. Propose a priority whose ordering obligations the compiler checks.
let response = Actor.postAndReplyWithPriority 2 inventory (Query item)

// 2. Refactor the call to an asynchronous send, removing the wait-for edge.
inventory <! Query (item, replyTo)

// 3. Opt the call out of the static guarantee into supervised execution.
let response = Actor.postAndReplySupervised 5000<ms> router (Route msg)
```

A call through `Actor.postAndReplySupervised` or `Actor.tryPostAndReplyOwned` is classified `Unresolved RequestedSupervision` regardless of its callee resolvability, which lets a developer accept the runtime discipline deliberately for a call that would otherwise be statically guaranteed. A timeout that is not provably positive is rejected with `CCS8363`.

## Compiler Intrinsics

CCS (Clef Compiler Service) SHALL perform wait classification during graph resolution and record it on the RPC node. The following annotation and diagnostic forms specify the required association:

```fsharp
// In CCS graph annotation
type NodeAnnotation =
    // ...
    | RpcWait of WaitClass

// Diagnostic emission for the Unresolved case
| Unresolved reason ->
    diagnostic CCS8360 node.Span
        (sprintf "synchronous RPC uses supervised timeout: %s"
                 (describeWaitReason reason))
```

A cycle diagnostic SHALL report the candidate chain and whether simultaneous blocking has been established. CCS8361 reports an error for a feasible blocking cycle in the statically guaranteed path. For an unresolved candidate, the conservative finding is explained alongside CCS8360 and the supervised classification, without CCS8361:

```fsharp
| WaitCycle (path, feasibility) ->
    reportWaitCycle CCS8361 node.Span feasibility
        (renderWaitPath path)   // e.g. "A.handleFoo → B.query → A.handleBar"
 
```

CCS/Baker SHALL settle the checked wait semantics and callee reply obligations
for `AcyclicStatic` and `OrderedCyclic` calls. For an admitted `Unresolved` call,
it SHALL elaborate the supervised path that arms a timeout and resolves expiry
to `Error RpcTimeout` returned to the caller (see [Reply Semantics](#reply-semantics));
callee faults route to the callee's Prospero supervisor. Alex passively witnesses that settled control and
its premises. Composer's backend SHALL realize the target contract's
scheduling, cancellation and cleanup behavior needed for timeout recovery.
Static ordering classification alone does not establish those runtime properties.

## Diagnostics

The RPC diagnostics occupy `CCS8360`–`CCS8363`. They were previously listed as `CCS8030`–`CCS8033`, which collided with the platform-intrinsic block of [Platform Bindings](platform-bindings.md); those codes belong to Platform Bindings alone.

| Code | Severity | Name | Message |
|------|----------|------|---------|
| CCS8360 | Info (Warning where the site was not explicitly supervised) | `RpcSupervisedTimeoutInfo` | Synchronous RPC uses supervised timeout: unresolved routing, unproved wait order, or explicit supervision request |
| CCS8361 | Error | `RpcFeasibleDeadlockCycle` | Synchronous wait cycle with established simultaneous blocking on the statically guaranteed path |
| CCS8362 | Error | `RpcPriorityContradicted` | The ordering obligation of `Actor.postAndReplyWithPriority` is contradicted or remains unproved |
| CCS8363 | Error | `RpcInvalidTimeout` | The `int<ms>` timeout of a supervised call is not provably positive |

Reply-token linearity is diagnosed with `CCS8368` and `CCS8369` ([Prospero Supervision §10](prospero-supervision.md)).

## Grammar

```fsgrammar
rpc-call :=
    Actor.postAndReply actor-ref expr
    Actor.postAndReplyContract pred-expr pred-expr actor-ref expr
    Actor.postAndReplyWithPriority expr actor-ref expr
    Actor.postAndReplySupervised duration-expr actor-ref expr
    Actor.tryPostAndReplyOwned duration-expr actor-ref expr

wait-class :=
    AcyclicStatic
    OrderedCyclic
    Unresolved

wait-reason :=
    UnresolvedRouting of routing-kind
    UnprovedWaitOrder
    RequestedSupervision

routing-kind :=
    SelfReferencePassed
    ContentRouted
    DynamicHandle
```
