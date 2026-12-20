---
title: "Delimited Continuation Representation"
weight: 335
category: Representation
status: normative
---

## 1. Overview

The implementation shall represent `async { }`, actor `receive` and synchronous suspension points as delimited continuations. The suspension recipe (§2) divides the builder's region into segments and determines its frame. The builder's extent defines the delimiter. Saturation settles this structure before emission.

The [Program Hypergraph](program-hypergraph.md) carries the semantic facts and the literals used to discharge the obligations. Above the [witness boundary](backend-lowering-architecture.md) the implementation shall emit standard dialects only (§5). A backend for a target with native continuation support may introduce a `cont` vocabulary below the boundary (§5.2).

The continuation frame, closure environment and actor state cell share the environment node and fold-in placement rule of [Closure Representation](closure-representation.md). The finiteness lemma, enumerated capture set, deterministic layout and lifetime lattice apply to all three. The frame obligations quantify over this [enumerated structure](closure-representation.md).

## 2. The Suspension Recipe

Elaboration represents the continuation by a recipe in the [Program Hypergraph](program-hypergraph.md). Fan-out elaborates the region and fold-in settles its structure.

**Fan-out and segments.** A computation-expression region is split at its suspension points. Each `let!` or `do!` and each construct that lowers to one is a **cut**. These include an actor `receive` and the reply wait of a [synchronous RPC](synchronous-rpc-liveness.md). The code between two cuts is a **segment**. The final segment extends from the last cut to the builder's return. The **delimiter** is the boundary of the subgraph defined by the builder's extent. No operation shall carry the delimiter. Reset occurs at the end of the region.

NOTE  [Actor continuations](/docs/design/concurrency/delimited-continuations/#actors-as-sugared-continuations) and [sequential patterns](/docs/design/concurrency/dcont-inet-duality/#sequential-patterns-the-dcont-path) illustrate the segmentation.

**Per-segment liveness.** For each cut, the **live-across set** is the set of bindings live on the path from that suspension point to the region's end. These become frame slots. The frame is not a new object: it is the environment node of [Closure Representation](closure-representation.md), carrying the state-machine slot class fixed in [Closure Representation §7](closure-representation.md) — captures read-only across resumptions, internal state read-modify-write between cuts, the in-flight value and the discriminant written at each cut.

**Resumption sources are an edge class.** The frame's awaited delivery is one edge, the `ResumptionEdge`, with six members: I/O completion, mailbox delivery, interrupt, DMA completion, `RpcReplyReady` (the reply-table entry of a [synchronous RPC](synchronous-rpc-liveness.md) becoming resolved, by reply or by timeout), and `ControlPlaneLifecycle` (a Prospero lifecycle event — cancellation of a cut guard or retirement of the frame — delivered from the control plane of [Prospero Supervision](prospero-supervision.md)). The constructs of §1 differ only in that edge. One recipe serves all of them. Every member is bound to an `IncarnationToken`, and a delivery whose token is stale is dropped ([Prospero Supervision §3](prospero-supervision.md)).

Fold-in fixes the following values as literals at saturation.

| Settled | Rule |
|---|---|
| **State count** | the number of cuts, literally: a region with *N* cuts folds to a discriminant over *N*+2 values — not-started, one per cut, done |
| **Frame layout** | slot assignment by interference colouring over segment liveness: two live-across values whose lifetimes do not overlap share a slot; the result is a byte frame with literal extent and literal offsets |
| **Placement** | by the lifetime lattice of [Closure Representation §3.3](closure-representation.md): a continuation that does not escape its delimiter lives on the stack; one that does (a mailbox holding suspended receives, a stored future) lives in a region whose lifetime covers it; the escape class is read at fold-in, the same read the closure forms make |

**Nested delimiters resolve statically.** Each cut in the saturated graph shall have an edge to the delimiter of the builder extent in which it occurs. An inner `async` inside an actor `receive` gives two extents. Each cut belongs to exactly one extent. On every target, including those using §5.2, the compiled program shall contain no prompt tag and shall perform no dynamic search for a matching reset.

## 3. Relationship to Sequence Expressions and Closures

The continuation frame joins the family of resumable-computation representations, each an instance of the environment node of [Closure Representation §7](closure-representation.md):

| Form | Suspends to | Captured state | Resumed by |
|------|-------------|----------------|------------|
| `seq { }` ([seq](seq-representation.md)) | yield a value outward | loop-local internal state | the caller's pull |
| **delimited continuation** (this chapter) | await a value inward | the delimited remainder | delivery on the resumption edge |
| `Observable` / `Incremental` | (opaque, push-driven) | subscriber closure | emission / staleness |

`seq { }` is the **degenerate case** of this recipe: every resumption source is the caller's pull, and `yield` is the cut. Its form — the pair `(moveNext, {state, current, captures, internal_state})` — is a compiled one-shot delimited continuation: `state` is the discriminant, `current` the in-flight value, the captures and internal state the live-across slots, and `MoveNext` is resume with a narrowed signature. The suspension recipe generalizes the resumption edge and keeps the representation ([Sequence Expression Representation §5](seq-representation.md)).

## 4. Suspended-Continuation State

Independent of any target, a suspended continuation carries the state the recipe of §2 implies. A conforming implementation SHALL realize this state as the frame; §5 gives its witnessed form.

- **Suspension index** — the discriminant: which cut the continuation paused at (`0` = not yet started; `1..N` = paused at the *N*th cut; done = ran to its origin).
- **In-flight value** — the value delivered on the resumption edge (read inward) or passed outward at the cut.
- **Live-across set** — the bindings live on the path from a cut to the continuation's origin, per cut. This is the delimited remainder; it is what distinguishes a continuation from a `seq`, whose captured state is loop-local.
- **Internal state** — `let mutable` bindings threaded across cuts.

The live-across computation is the one analysis this chapter adds over `seq`. It is computed per cut at elaboration and consumed, never recomputed, at fold-in and at the witness.

## 5. The Witnessed Form and the Target Legs

`DCont.create` returns a `DContHandle<'Yield, 'Resume, 'Result>` for a flat frame in its initial state. `DCont.yieldCut` yields a value at a numbered cut and receives the value delivered on resumption. `DCont.step` starts or resumes the frame and returns a `DContStep<'Yield, 'Result>` recording suspension, completion or abort. These intrinsics saturate to the same frame and segments that back `async`, a parked `Actor.receive ()` and a synchronous RPC reply wait. The witness dispatches on the frame discriminant with `scf.index_switch` and zero casts.

What crosses the witness boundary is standard dialects only: a discriminant, a byte frame with static `memref.view`s at literal offsets, function values, and `scf.index_switch` over the discriminant. No continuation dialect, no `llvm` dialect, no new op. The correspondence table of [Closure Representation §6.3](closure-representation.md) covers every constituent; the suspension form adds the discriminant switch and nothing else.

```mlir
// resume: load the discriminant, dispatch to the segment, run to the next cut
func.func private @region_resume(%frame: memref<Exi8>, %delivered: T) -> i1 {
  %c0 = arith.constant 0 : index
  %sv = memref.view %frame[%c0][] : memref<Exi8> to memref<1xindex>
  %s  = memref.load %sv[%c0] : memref<1xindex>
  %again = scf.index_switch %s -> i1
    case 0 { ... segment 0 ... store in-flight, store 1, scf.yield %true }
    case 1 { ... segment 1 ... }
    default { ... store done, scf.yield %false }
  return %again : i1
}
```

`E`, every slot offset, and every discriminant literal are fixed at saturation (§2). The frame is the same 1-D `i8` buffer with identity layout that `memref.view` requires as its source, which is why the standard dialect already contains the elaborated form.

Below the boundary, each target leg realizes the same saturated structure in its own shape. The realizations are stated with the profile conditions that select them; none changes what the witness emits.

### 5.1 CPU and MCU: the state-machine form

The witnessed form runs as written: `scf.index_switch` dispatches on the discriminant, each case is a segment, and resume is a call that loads the frame, switches, and runs to the next cut. On a freestanding target the frame is stack- or region-placed with no heap involvement (§2, placement), and resume has the `MoveNext` shape of [seq §5.1](seq-representation.md):

```
resume: (memref<Exi8>, T) -> i1   // true if it suspended again, false at the origin
```

### 5.2 Stack switching

A backend MAY translate the settled frame and discriminant to a target's native suspension and resumption primitives below the [witness boundary](backend-lowering-architecture.md). The witnessed form of §5 remains unchanged.

### 5.3 Host coroutines (JSIR pathway)

This subsection applies to implementations claiming the **JavaScript Substrate** profile ([Conformance §7](conformance.md)).

On the JSIR pathway the host's suspendable functions are the suspend/resume primitive: each cut is realized by the host's async-function or generator mechanism, and the §4 state is carried by the host coroutine's own frame under the carrier-realization rule of [Backend Lowering Architecture §4.5](backend-lowering-architecture.md). Resume is delivery by the host event loop; the run-to-completion guarantee between cuts is supplied by the single-threaded host and is the substrate-discharged form of the discipline in §7 (see the isolate row of [Scheduler Contract §7](scheduler-contract.md)). A rejection delivered at a cut that a boundary operation awaited is intercepted per [JavaScript Boundary Semantics §6](javascript-boundary.md). The structure of §2 and the state of §4 are unchanged; only the realization differs.

## 6. PHG Structure and Verification Conditions

A continuation region saturates to a frame node — the environment node of [Closure Representation](closure-representation.md) in its second instance — with these constituents settled:

```
Frame (environment node, state-machine slot class) {
    Delimiter:        edge to the builder extent that owns this region
    Cuts:             (NodeId * int) list      // each suspension point and its discriminant value
    LiveAcross:       per cut, the enumerated slot set
    InternalState:    NodeId list              // let mutable across cuts
    Segments:         NodeId list              // per-cut resume code
    ResumptionEdge:   the edge class member (I/O, mailbox, interrupt, DMA,
                      RpcReplyReady, ControlPlaneLifecycle)
    CutClaim:         per suspended cut, the atomic first-claim word (VC-ONE)
    AbortDrops:       per abort site and per cut, the drop map (VC-ABORT-DROP)
}
```

The front end fixes the frame discriminants, slot offsets and extent as literals during saturation. The witness reads these [node annotations](program-hypergraph.md). Code generation SHALL NOT recompute or assign them.

Every obligation the suspension form generates is quantifier-free, in the discharge regime of [Closure Representation §11](closure-representation.md): at saturation, over the graph's literals, before witnessing. For a frame with slots *s*₀..*s*ₙ₋₁, offsets *off*ᵢ, sizes *size*ᵢ, extent *E*, and cut count *N*:

| VC | Obligation | Fragment | Discharge |
|---|---|---|---|
| VC-EXT | *size*₀ + … + *size*ₙ₋₁ + pad = *E* | QF_LIA | ground arithmetic over literals |
| VC-STATE | every store to the discriminant writes a literal in [0, *N*+1], where 0 is not-started, 1..*N* the cuts, and *N*+1 done | QF_LIA | finite conjunction over literals; `CCS8364` |
| VC-ACC | for each state *k*, the slots read by segment *k* are within live(*k*) | none; sets | per-state check against segment liveness, enumerated |
| VC-DOM | the delimiter node dominates every cut it encloses | none; graph | dominance check on the saturated graph |
| VC-ONE | each suspended frame is resumed at most once, and the resumption and a Prospero retirement of the same cut are mutually exclusive | none; affine | affine obligation on the frame value, realized by the atomic `cutClaim`; `CCS8365` |
| VC-MULTI | every slot of a multi-shot frame has a type in the `PureCopyable` whitelist, and the frame is not an actor frame | quantifier-free; enumerated | per-slot membership check over the enumerated capture set; `CCS8366` |
| VC-ABORT-DROP | at every abort site and every cut, the drop map covers exactly the live standalone `pi = 1` regions, and is strictly disjoint from the `TeardownLedger` | none; sets | per-site set equality and disjointness, enumerated; `CCS8367` |

`DCont.clone` copies a declared multi-shot frame admitted by VC-MULTI and gives the copy its own VC-ONE claim. `DCont.abort` retires a suspended frame only if it wins that cut’s claim. The winning abort releases the resources in the VC-ABORT-DROP map.

**VC-ONE is affine and claimed.** A suspended frame is consumed at most once. Two parties can race for it: delivery on its `ResumptionEdge` and Prospero retiring the incarnation ([Prospero Supervision §7](prospero-supervision.md)). Each suspended cut carries a `cutClaim` word, and both parties SHALL take it by a single atomic first-claim ([Atomic Operations](atomic-operations.md)) before touching the frame. The winner proceeds; the loser observes the claim and SHALL NOT resume, retire or finalize the frame. A path on which two parties can consume one frame without the claim is rejected with `CCS8365`.

**VC-MULTI is quantifier-free.** Multi-shot is well-defined only where it is declared: a frame copy is a byte copy of *E* bytes, legitimate because the frame is flat with literal extent, and each copy carries its own VC-ONE. The obligation is a finite membership check: every live-across slot SHALL have a type in the `PureCopyable` whitelist (immutable values whose byte copy is a semantic copy, holding no linear resource, `pi = 1` region, foreign handle or `ReplyToken`). Multi-shot SHALL NOT be declared on an actor frame, whose exclusive state and reply obligations are single-owner by construction. Violations are rejected with `CCS8366`. Multi-shot is never the silent default.

**VC-ABORT-DROP.** At each site where a suspended or running continuation can be abandoned, the implementation shall emit a drop map naming the live standalone `pi = 1` regions to release ([Fractional Permissions and Execution Lanes](fractional-permissions.md)). These sites include each abort site in a segment and each cut at which retirement can claim the frame. Foreign handles are finalized by the incarnation's `TeardownLedger`. The two sets shall be disjoint. The implementation shall reject a drop map that omits a live region or overlaps the ledger with `CCS8367`.

<a id="7-normative-single-core-cooperative-scheduling"></a>

## 7. Single-Core Cooperative Scheduling

On a single-core target, suspension and resumption of continuation frames implement cooperative scheduling for every realization in §5. No separate task queue or preemption mechanism is introduced. The condition is the number of cores. A [freestanding target](backend-lowering-architecture.md) can have more than one core, in which case coordination between cores lies outside this section.

A conforming single-core implementation SHALL observe:

1. **Continuations are tasks.** A suspended frame is a runnable unit. There is no task object distinct from the frame itself.

2. **Resume is the scheduling event.** A continuation runs only when resumed by delivery on its resumption edge. On a bare-metal freestanding target the delivery source is a peripheral interrupt (or a completion the interrupt records); the interrupt-to-continuation binding is the scheduler's dispatch.

3. **Run-to-completion until the next cut (non-preemption).** Once resumed, a continuation runs its segment until it reaches its next cut or its origin. It is never preempted mid-segment. This is the cooperative guarantee: a continuation yields the core only at a cut, never involuntarily.

4. **Quiescence to low power.** When no continuation is runnable — every frame is suspended awaiting delivery — the implementation SHALL return the core to a wait state (e.g. `WFI` on Arm) until the next interrupt. The interrupt resumes the awaiting continuation, and the cycle repeats.

The interrupt handler that delivers a value SHALL be a captureless top-level handler bound directly to the vector-table slot (hardware vectors carry no environment pointer); it reaches the frame through the resume entry point, not through a captured closure. The progress guarantee under this discipline is that every continuation whose awaited value has been delivered is eventually resumed; on a single core with one interrupt source per suspension class this reduces to "the handler resumes the awaiting continuation," and no fairness policy beyond interrupt priority is required.

A cut that starts an awaited computation retains the remainder of the computation in the frame and receives the result on resumption. On a single core this defines an event loop.

## 8. SSA Cost

The resume state machine of §5.1 shall have the SSA cost profile of [seq §5](seq-representation.md). Entry requires one discriminant load and switch. Each cut requires an in-flight store and a discriminant store, with loads of live-across values on resumption. A scope-bounded frame on the stack or in a region shall add no allocation-site cost. The zero-heap requirement applies on freestanding targets.

## 9. Normative Requirements

1. **Graph structure, not an operation surface.** A delimited continuation SHALL be expressed on the Program Hypergraph by the suspension recipe of §2 — segments at cuts, a frame, and a delimiter edge from every cut to the builder extent that owns it. An implementation SHALL NOT express continuations as a continuation operation surface or continuation dialect above the witness boundary.
2. **Suspended state.** The frame SHALL realize the state of §4: the discriminant, the in-flight value, the live-across set per cut, and internal state.
3. **Live-across set.** The live-across set of a cut SHALL be the bindings live on the path from that cut to the continuation's origin — the delimited remainder — computed at elaboration and consumed, not recomputed, thereafter.
4. **Witnessed form.** The witness SHALL emit the form of §5: a discriminant, a byte frame of literal extent with static `memref.view`s at literal offsets, function values, and `scf.index_switch` over the discriminant, in the portable dialects of [Backend Lowering Architecture §2.1](backend-lowering-architecture.md) and no other.
5. **Target legs below the boundary.** A target that natively hosts continuations MAY transliterate the witnessed frame and discriminant into its own primitive in a backend leg (§5.2). Such a leg SHALL consume the witnessed form; it SHALL NOT be a change to what the witness emits.
6. **Verification conditions.** The obligations of §6 SHALL be discharged at saturation, over the graph's literals, before witnessing; VC-ONE SHALL be stated on the frame value and realized by the atomic `cutClaim`; VC-STATE SHALL range over [0, *N*+1]; VC-MULTI and VC-ABORT-DROP SHALL be checked wherever multi-shot is declared and at every abort site and cut, respectively.
7. **Cooperative discipline.** A single-core implementation SHALL observe the scheduling discipline of §7 (continuations-as-tasks, resume-as-dispatch, run-to-completion, quiescence-to-wait).

## 10. Related Chapters

- [Sequence Expression Representation](seq-representation.md) — the degenerate case: the caller's pull as the only resumption edge, `yield` as the cut.
- [Closure Representation](closure-representation.md) — the environment node this frame is an instance of; the finiteness lemma; the lifetime lattice; the discharge regime.
- [Program Hypergraph](program-hypergraph.md) — the hyperedge formalism the delimiter edge and the frame's obligations reside in, the saturation/state-machine node vocabulary this chapter generalizes, and the emission-transport rule the witness follows.
- [Synchronous RPC and Liveness](synchronous-rpc-liveness.md) — one specified cut (the actor reply wait) whose wait-for edge is rank-checked, resumed on `RpcReplyReady`.
- [Prospero Supervision](prospero-supervision.md) — the `ControlPlaneLifecycle` edge, the `cutClaim` race with retirement, and the two-stage quiescence that runs `VC-ABORT-DROP`.
- [Native Type Mappings](native-type-mappings.md) — which computation-expression regions saturate through this recipe and which compile to data flow.
- [Fractional Permissions and Execution Lanes](fractional-permissions.md) — three-lane `DCont` / `Tensor` / `Inet` routing and fractional share splitting across `and!`.
- [Negative and Fractional Types](negative-and-fractional-types.md) — optional compact-closed `Neg<'A>` / `Frac<'A>` duals over the PHG.

## References

- Haynes, H. (2026). [*The Program Hypergraph*](https://arxiv.org/abs/2603.17627), §§1.4 and 2 — continuation frame and slot identities, ordered participant relations, and the transport of settled obligations into the witnessed state machine.
- Haynes, H. (2026). [*Coexponential Exploration in the Clef Programming Language*](https://arxiv.org/abs/2610.12911), §§4.1–4.3 and 10.4–10.6 — the manuscript's conditional actor-to-continuation correspondence, retaining invocation identity, exclusive state and completion rights across suspension, with storage and target-realization obligations.
- Danvy, O., Filinski, A. *Abstracting Control* (1990) — shift/reset, the control operators whose semantics the recipe of §2 carries as graph structure.
- Dybvig, R. K., Peyton Jones, S., Sabry, A. *A Monadic Framework for Delimited Continuations* (JFP 2007).
- Kang, B., Desai, H., Jia, L., Lucia, B. *WAMI: Compilation to WebAssembly through MLIR without Losing Abstraction* (2025), arXiv:2506.16048 — prior art for a dialect-level encoding of delimited continuations.
- Appel, A. W. *SSA is Functional Programming* (1998) — the state-machine/CFG equivalence the resume form rests on.
