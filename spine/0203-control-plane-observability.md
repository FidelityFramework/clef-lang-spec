---
key: spine-0203
title: Spine 203: control-plane observability and last-words reset region
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-15:** the bounded wait-free, allocation-free control-plane event record overwrites the oldest entries on overflow (flight-recorder ring preserving the most recent window before reset/crash, matching `scheduler-contract.md` §9 line 105), with zero message-fabric traffic, an unprivileged demand-driven drain actor, and a freestanding no-init last-words region. The project owner's words: "1". The alternative considered was dropping newest entries on overflow while incrementing a counter. The other calls in this set are proposals in their wording.

A direct follow-up to decided set 173 (`0173-actors-and-scheduler.md`, which left *"control-plane observability event ring and last-words reset region"* from `scheduler-contract.md` §9). `scheduler-contract.md` §9 cleanly separates **watching-as-enforcement** (strictly outward: control plane -> hardware watchdog on freestanding or host supervisor on hosted substrates; zero software watcher above the supervisor) from **watching-as-recording** (observability with zero authority):
- **Bounded control-plane event record:** Every conforming implementation provides a bounded, wait-free, allocation-free event record (a ring buffer in the natural realization) writable from the control plane's own execution context (including Handler mode on freestanding MCUs), recording at minimum turn faults, budget exhaustions, restarts/retirements, escalations/quarantine decisions, admission-refusal counts, and entry/reset causes.
- **Observation is never load:** Neither the scheduler nor the supervisor ever sends message-fabric traffic to observe itself, and no control-plane action ever waits on or depends on acceptance of a record entry.
- **Unprivileged, demand-driven drain:** An optional telemetry drain actor holds zero supervision or dispatch authority, is not dispatched when no consumer is registered, and its failure affects visibility only (never progress).
- **Last-words reset region:** A freestanding implementation preserves a no-init memory region across hardware reset, read together with the reset cause at next boot before the supervision tree is armed.

That highlights one concrete, high-impact policy question on the bounded ring buffer when telemetry consumers cannot drain as fast as faults arrive: **what is the ring-full overflow policy** — **overwrite the oldest entries** (keeping the most recent window of events leading up to reset/crash, as `scheduler-contract.md` §9 line 105 specifies), or **drop the newest entries** (freezing the earliest root-cause fault while incrementing a dropped-event counter)?

```
control-plane observability (scheduler-contract.md §9)
├─ enforcement vs recording     outward escalation (hardware watchdog / host supervisor); zero watcher-of-watcher
├─ bounded event record         wait-free, allocation-free, Handler-mode safe, NEVER enters message fabric
│  └─ overflow policy when full:
│     ├─ overwrite oldest entries (lossy ring; preserves most recent pre-crash window)  (decided)
│     └─ or drop newest entries (preserves earliest root-cause fault + overflow count)  (not chosen)
├─ optional telemetry drain     ordinary actor, zero authority, demand-driven (idle when no consumer)
└─ freestanding last-words      no-init reset-preserved region read with reset cause before boot supervision
```

Where each entry comes from: `scheduler-contract.md` §9 (lines 101–113); set 173.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What events must the control-plane event record capture, and under what execution constraints? | Bounded, wait-free, allocation-free, callable from control-plane / Handler context, recording turn faults, budget exhaustions, restarts/retirements, escalations/quarantine, admission-refusal counts, and reset cause; overwrites oldest entries on overflow (decided) | `term.control-plane-record`, `rule.observability.bounded-wait-free-record` |
| May the scheduler or supervisor send actor messages to observe itself, or block on telemetry? | Never: observation never enters the message fabric, and no control-plane action depends on record acceptance | `rule.observability.no-message-fabric-traffic` |
| What authority does an optional telemetry drain actor hold? | None: zero supervision or dispatch authority, demand-driven (not dispatched with no consumer), supervised as an ordinary actor | `rule.observability.drain-actor-unprivileged` |
| How does a freestanding target preserve pre-crash records across reset? | By keeping a no-init last-words region across reset, readable with the reset cause at next boot before the supervision tree is armed | `term.last-words-region`, `rule.observability.last-words-reset-region` |

**In a program / runtime execution.**

| Scenario | Behavior (Option 1: overwrite oldest) | Behavior (Option 2: drop newest) |
|---|---|---|
| Storm of 500 admission refusals fills a 64-entry ring, followed by watchdog reset | ring holds the 64 most recent events immediately preceding reset (plus refusal count) | ring holds the first 64 events (root cause) plus an overflow counter |
| Data-plane mailbox pool is 100% exhausted and an actor faults | control plane writes fault to event record wait-free without touching message fabric | same |
| No telemetry subscriber is registered | drain actor is never dispatched (zero scheduling overhead) | same |
| Telemetry drain actor crashes | ordinary supervision handles it; scheduler progress and control plane are unaffected | same |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Because writes are wait-free and allocation-free, observability cannot deadlock, starve, or fail under data-plane memory exhaustion (preserving set 173 `rule.scheduler.control-plane-immunity`) | `rule.observability.bounded-wait-free-record` and set 173 |
| Durable long-term fault storage (flash/disk/blob store) is explicitly outside the scheduler contract | `scheduler-contract.md` line 111 |
| Deterministic replay mode (§7) and the telemetry record may share one underlying event mechanism | `scheduler-contract.md` line 113 |

**Three calls I made.**

1. **Keep `scheduler-contract.md` §9's overwrite-oldest ring overflow policy (Option 1).** This was the question of the set, and it is decided so. Overwriting oldest entries gives continuous flight-recorder behavior ("last N events before watchdog reset") in fixed memory with zero reset/re-arm latch needed.
2. **Keep `rule.observability.last-words-reset-region` at `SHOULD` (matching `scheduler-contract.md` line 111),** because not every MCU or freestanding simulator provides hardware-preserved no-init SRAM across every reset class.
3. **Enter two terms (`term.control-plane-record`, `term.last-words-region`) under `sec.representation.concurrency` (set 173),** with zero new program diagnostics (all four rules bind `term.party.implementation`).

**The alternative, not chosen.** On ring overflow, **drop newest entries** while incrementing an atomic overflow counter (preserving the earliest root-cause fault sequence until drained, rather than overwriting it with subsequent cascading faults).

**Left to later sets.**

- Prospero supervision restart strategies, escalation budgets, and quarantine state transitions.
- Deterministic replay mode (`scheduler-contract.md` §7) and per-implementation assumption manifests (§8).

**Found in the chapters, not resolved.**

- **`scheduler-contract.md` §9** specifies overwrite-oldest ring semantics (`"on overflow, the oldest entries are overwritten"`) while leaving the exact ring capacity and wire encoding to each platform implementation.

:::add{key=term.control-plane-record kind=term parent=sec.representation.concurrency after=term.wait-class forms="control-plane event record,control-plane record"}
# control-plane event record
A bounded, wait-free, allocation-free diagnostic record (typically a ring buffer) written by the [scheduler][term.scheduler] and control plane to record faults, budget exhaustions, restarts, retirements, escalations, quarantine decisions, admission-refusal counts, and reset causes without entering the actor message fabric.
:::

:::add{key=term.last-words-region kind=term parent=sec.representation.concurrency after=term.control-plane-record forms="last-words region,last-words reset region"}
# last-words region
A no-init memory region preserved across hardware reset on a freestanding platform, read together with the hardware reset cause on next boot before the supervision tree is armed.
:::

:::add{key=rule.observability.bounded-wait-free-record kind=rule parent=sec.representation.concurrency keyword=SHALL binds=term.party.implementation
       subject=term.control-plane-record}
The implementation SHALL provide a bounded [control-plane event record][term.control-plane-record] whose writes are wait-free, allocation-free, permitted from the control plane's own execution context (including Handler mode on freestanding targets), and lossy by overwriting the oldest entries on overflow, covering at minimum [turn][term.actor.turn] faults, budget exhaustions, restarts, retirements, escalations, quarantine decisions, admission-refusal counts, and entry or reset causes.
:::

:::add{key=rule.observability.no-message-fabric-traffic kind=rule parent=sec.representation.concurrency keyword="SHALL NOT" binds=term.party.implementation
       subject=term.scheduler}
The [scheduler][term.scheduler] and control plane SHALL NOT generate actor message-fabric traffic to observe themselves, nor make any control-plane action depend on the acceptance of a [control-plane event record][term.control-plane-record] entry.
:::

:::add{key=rule.observability.drain-actor-unprivileged kind=rule parent=sec.representation.concurrency keyword="SHALL NOT" binds=term.party.implementation
       subject=term.control-plane-record}
Where an implementation exposes a [control-plane event record][term.control-plane-record] through a telemetry drain [actor][term.actor], that drain actor SHALL NOT hold supervision or dispatch authority, be dispatched when no consumer is registered, or affect scheduler progress if it fails.
:::

:::add{key=rule.observability.last-words-reset-region kind=rule parent=sec.representation.concurrency keyword=SHOULD binds=term.party.implementation
       subject=term.last-words-region}
A freestanding implementation SHOULD preserve a [last-words region][term.last-words-region] across reset so the previous run's [control-plane event record][term.control-plane-record] is readable together with the reset cause at next boot before the supervision tree is armed.
:::
