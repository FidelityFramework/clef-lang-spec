---
key: spine-0231
title: Spine 231: Split32Seqlock telemetry, deterministic replay capture, View 5-column predicates, and runtime confinement
track: rfc
status: draft
---

## Summary

A draft outside the normative `spec/` chapters; nothing here is normative until decided.

**Decided 2026-12-16:** confirmed `Split32Seqlock` 32-bit telemetry carrier, deterministic replay capture, compiler-internal confinement of `DContRuntime`/`ActorRuntime`/`IncrementalRuntime` (`CCS0039`) + host `Actor.runSystem` boundary, and fixed-arity erased `View.sameLength5` / `View.disjointAll5` contract predicates. The project owner's words: "1". The alternative considered was general variadic / record-level `View.sameLength` and `View.disjointAll` without `*5` arity names. The other calls in this set are proposals in their wording.

Closes four targeted Phase A/B additions from upstream commits `eb6149c`, `6118c26`, `3efc1ed`, and `12381c1` across four existing sections (`sec.representation.atomics`, `sec.representation.concurrency`, and `sec.expressions.arrays`):
- **`Split32Seqlock` 32-bit telemetry carrier (`archive/spec/atomic-operations.md` line 319, `archive/spec/scheduler-contract.md` line 137, `theories/Semantics/Split32Seqlock.v`):** On 32-bit targets where a control-plane telemetry entry and its sequence number exceed one atomic word, each per-carrier SPSC telemetry ring (set 203) uses `Split32Seqlock`: the single writer stores an odd sequence with `Release`, writes the payload words, and stores the next even sequence with `Release`; the reader loads the sequence with `Acquire` before and after reading the payload and discards the slot if either load was odd or they differ, keeping the ring wait-free even from Handler mode.
- **Deterministic replay capture (`archive/spec/scheduler-contract.md` §7 & §10 item 14):** Deterministic replay capture records every nondeterministic execution decision — admission outcomes, dispatch order, winning `IncarnationFate` and `cutClaim` first-claims, `replyTable` resolutions, restart-intensity decisions, and external inputs (completions, interrupts, timer expiries) — reproducing execution exactly on replay while requiring zero capture for deterministic logical turn fuel.
- **Compiler-internal runtime confinement & `Actor.runSystem` boundary (`archive/spec/prospero-supervision.md` line 28, `archive/spec/scheduler-contract.md` line 18):** `DContRuntime`, `ActorRuntime`, and `IncrementalRuntime` are compiler-internal `Clef.Core` carrier modules; direct user access outside `Clef.Core` is rejected with `CCS0039` (set 209). At the supervision-domain boundary, the host boots the domain via `Actor.runSystem : int -> (unit -> 'T) -> 'T`, and actor turns gain no scheduling authority through it.
- **Fixed-arity `View` SoA invariant predicates (`12381c1`, `archive/spec/prospero-supervision.md` lines 181–187):** `View.sameLength5` (equal length across 5 heterogeneously typed `ReadOnlyView` columns) and `View.disjointAll5` (pairwise disjointness across 5 `ReadOnlyView` columns, extending set 154's `View.disjoint`) are supplied as erased contract-only predicates usable in type `invariant`s (`CCS8485` from set 11 if referenced in executable code).

That last item raises one crisp surface-API question: **should Clef keep the explicit fixed-arity `View.sameLength5` and `View.disjointAll5` contract predicates in the core specification** (Option 1, drafted, matching `12381c1` and `prospero-supervision.md` lines 181–187 so heterogeneous column element types need no variadic polymorphism), OR **replace fixed-arity `*5` names with general compiler-checked variadic / record-level `View.sameLength` and `View.disjointAll` contract predicates** (Option 2, keeping numbered arity suffixes `*5` out of the core language under Invariant 8)?

```
targeted Phase A/B spec polish (commits eb6149c, 6118c26, 3efc1ed, 12381c1)
├─ Split32Seqlock (32-bit telemetry)   wait-free SPSC odd/even Release/Acquire seqlock for per-carrier rings (set 203)
├─ deterministic replay capture        records admission, dispatch, fate/cut claims, reply resolutions, restarts, ext inputs
│                                      (logical turn fuel is deterministic -> no capture needed)
├─ runtime module confinement          DContRuntime / ActorRuntime / IncrementalRuntime confined to Clef.Core (CCS0039);
│                                      host boots domain via Actor.runSystem : int -> (unit -> 'T) -> 'T
└─ SoA multi-column erased View predicates (for type invariants):
   ├─ fixed-arity View.sameLength5 & View.disjointAll5 (erased only -> CCS8485 in runtime code)   (decided)
   └─ or general variadic / record-level View.sameLength & View.disjointAll (drop '*5' arity names) (not chosen)
```

Where each entry comes from: `archive/spec/atomic-operations.md` line 319; `archive/spec/scheduler-contract.md` lines 18, 72–78, 137, 162; `archive/spec/prospero-supervision.md` lines 28, 181–187; `theories/Semantics/Split32Seqlock.v`; sets 11, 154, 159, 173, 177, 203, and 209.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| How do per-carrier control-plane telemetry rings remain wait-free on 32-bit targets? | Via `Split32Seqlock`: single writer publishes odd sequence (`Release`), writes payload, publishes even sequence (`Release`); reader loads sequence (`Acquire`) before and after and discards odd or mismatched slots | `rule.atomic.split32-seqlock` |
| What must deterministic replay capture record? | Admission outcomes, dispatch order, winning `IncarnationFate`/`cutClaim` first-claims, `replyTable` resolutions, restart-intensity decisions, and external inputs (not deterministic logical turn fuel) | `rule.scheduler.deterministic-replay-capture` |
| May user code outside `Clef.Core` access `DContRuntime`, `ActorRuntime`, or `IncrementalRuntime`, and how does a host boot a supervision domain? | Direct user access outside `Clef.Core` is refused (`CCS0039`, set 209); host boots a supervision domain via `Actor.runSystem : int -> (unit -> 'T) -> 'T` without granting scheduling authority to actor turns | `rule.runtime.internal-carrier-confinement`, `rule.actor.run-system-boundary` |
| How are multi-column heterogeneous `structOfArrays` type invariants expressed on `View` columns? | Via erased contract-only `View.sameLength5` and `View.disjointAll5` predicates (`CCS8485` if used in executable code). Fixed-arity `*5` vs variadic is the question of the set | `rule.view.soa5-predicates-supplied`, `rule.view.soa5-predicates-erased-only` |

**In a program.**

| Written | Outcome (Option 1: fixed-arity `*5` predicates) | Outcome (Option 2: variadic `sameLength` / `disjointAll`) |
|---|---|---|
| `open Clef.Core.ActorRuntime` in user code | refused (`CCS0039`, set 209) | refused (`CCS0039`) |
| `Actor.runSystem maxActors (fun () -> ...)` in host entry | accepted: boots supervision domain; actors get no scheduler authority | accepted |
| `invariant (View.sameLength5 c1 c2 c3 c4 c5 && View.disjointAll5 c1 c2 c3 c4 c5)` | accepted (erased `CT_TYPE_INVARIANT`, heterogeneous column types) | written without `5` suffix (`View.sameLength ...`) |
| `let b = View.disjointAll5 c1 c2 c3 c4 c5` in executable code | refused (`CCS8485`, set 11: erased contract predicate only) | refused (`CCS8485`) |
| 32-bit MCU writing a control-plane telemetry event from Handler mode | wait-free `Split32Seqlock` (`Release`/`Acquire`, zero blocking/CAS) | same |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `Split32Seqlock` safety (no torn reads observed by a reader, wait-free single writer) is mechanized in `theories/Semantics/Split32Seqlock.v` with zero axioms | commit `6118c26` |
| Reuses existing diagnostics `diag.CCS0039` (set 209) and `diag.CCS8485` (set 11) with zero new diagnostics | sets 11 and 209 |
| Replaying a recorded source sequence reproduces execution deterministically on a simulated implementation | `rule.scheduler.deterministic-replay-capture` and `archive/spec/scheduler-contract.md` §7 |

**Three calls I made.**

1. **Enter `View.sameLength5` and `View.disjointAll5` matching commit `12381c1` and `prospero-supervision.md` lines 181–187.** This was the question of the set, and it is decided so. Fixed-arity predicates over heterogeneous `'A, 'B, 'C, 'D, 'E` `ReadOnlyView` columns avoid adding variadic generics to Clef's type system, while Option 2 avoids proliferating `*2`/`*3`/`*4`/`*5` names by providing a single compiler-recognized variadic or record-level SoA invariant predicate.
2. **Place each rule in its natural existing section** (`sec.representation.atomics` for `Split32Seqlock`, `sec.representation.concurrency` for replay capture / runtime confinement / `Actor.runSystem`, and `sec.expressions.arrays` for the `View` predicates) with zero new terms or diagnostics and zero cross-references to undecided sets 226–230.
3. **Reuse `diag.CCS0039` (set 209) for `DContRuntime`/`ActorRuntime`/`IncrementalRuntime` confinement and `diag.CCS8485` (set 11) for erased-only `View` predicates**, matching `12381c1` verbatim.

**The alternative, not chosen.** Replace fixed-arity `View.sameLength5` and `View.disjointAll5` with general compiler-checked variadic (or record-level) `View.sameLength` and `View.disjointAll` erased contract predicates so arbitrary `k`-column `structOfArrays` records need no numbered `*k` helper names.

**Left to later sets.**

- None for these four targeted additions.

**Found in the chapters, not resolved.**

- **`archive/spec/prospero-supervision.md` line 187** introduces `View.sameLength5` and `View.disjointAll5` specifically for Prospero's 5-column control-plane `structOfArrays` record, without stating whether arities `2`, `3`, `4`, `6`, ... are also supplied.

:::add{key=rule.atomic.split32-seqlock kind=rule parent=sec.representation.atomics keyword=SHALL binds=term.party.implementation
       subject=term.memory-ordering}
On 32-bit targets where a per-carrier [control-plane event record][term.control-plane-record] and its sequence number exceed one atomic word, the implementation SHALL realize each SPSC telemetry ring slot with a wait-free `Split32Seqlock` where the single writer stores an odd sequence with [Release ordering][term.memory-ordering.release], writes the payload words, and stores the next even sequence with Release ordering, and the reader loads the sequence with [Acquire ordering][term.memory-ordering.acquire] before and after reading the payload and discards the slot if either load was odd or they differ.
:::

:::add{key=rule.scheduler.deterministic-replay-capture kind=rule parent=sec.representation.concurrency keyword=SHALL binds=term.party.implementation
       subject=term.scheduler}
In deterministic replay mode, the implementation SHALL capture admission outcomes, dispatch order, winning `IncarnationFate` and `cutClaim` first-claims, `replyTable` resolutions, restart-intensity decisions, and external inputs (completions, interrupts, and timer expiries) so replaying that sequence reproduces execution exactly, without needing to capture deterministic logical turn fuel.
:::

:::add{key=rule.runtime.internal-carrier-confinement kind=rule parent=sec.representation.concurrency keyword="SHALL NOT" binds=term.party.program
       subject=term.actor raises=diag.CCS0039}
A program outside `Clef.Core` SHALL NOT directly reference the compiler-internal runtime carrier modules `DContRuntime`, `ActorRuntime`, or `IncrementalRuntime`.
:::

:::add{key=rule.actor.run-system-boundary kind=rule parent=sec.representation.concurrency keyword=SHALL binds=term.party.implementation
       subject=term.actor}
The implementation SHALL supply `Actor.runSystem : int -> (unit -> 'T) -> 'T` at the supervision-domain host boundary to boot a domain without granting [actor turns][term.actor.turn] any scheduling authority through it.
:::

:::add{key=rule.view.soa5-predicates-supplied kind=rule parent=sec.expressions.arrays keyword=SHALL binds=term.party.implementation
       subject=term.view outcome=term.scope}
The implementation SHALL supply in [scope][term.scope] the erased contract predicates `View.sameLength5` and `View.disjointAll5` over five heterogeneously typed `ReadOnlyView` columns for [structOfArrays trait][term.type-trait.struct-of-arrays] type invariants (extending `View.disjoint` with zero runtime checks emitted).
:::

:::add{key=rule.view.soa5-predicates-erased-only kind=rule parent=sec.expressions.arrays keyword="SHALL NOT" binds=term.party.program
       subject=term.view raises=diag.CCS8485}
A program SHALL NOT invoke `View.sameLength5` or `View.disjointAll5` in executable code outside an erased contract context.
:::
