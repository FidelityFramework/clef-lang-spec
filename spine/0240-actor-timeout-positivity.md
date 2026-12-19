---
key: spine-0240
title: Spine 240: provably positive supervised RPC timeouts and timer delays
track: rfc
status: draft
---

## Summary

A change set in `clef-lang-spec/spine/`, raised while merging the actor synthesis cohort (`FidelityFramework/clef#231`), whose checker reported a non-positive supervised RPC timeout or timer delay under the unregistered code `CCS8363`.

**Decided 2026-12-19:** keep a dedicated diagnostic for a supervised RPC timeout or a timer delay that is not provably greater than `0<ms>`, registered in the representation band. The project owner's words: `"New catalog code"`. The alternatives considered were a `require` precondition on the `Actor.postAndReplySupervised`, `Actor.tryPostAndReplyOwned`, and `Actor.armTimer` declarations, reported through the general contract diagnostic, and omitting the check.

Extends set 173 (`0173-actors-and-scheduler.md`, supervised timeout execution for synchronous calls) and set 229 (`0229-dynamic-spawn-timers-and-pat-protocols.md`, `Actor.armTimer`):
- **Supervised RPC timeout:** the `timeout : int<ms>` argument of `Actor.postAndReplySupervised` and `Actor.tryPostAndReplyOwned` must be proved greater than `0<ms>` at the call site.
- **Timer delay:** the `delay : int<ms>` argument of `Actor.armTimer` must be proved greater than `0<ms>` at the call site.
- A zero or negative duration has no defined expiry order relative to the current turn, so a site that cannot establish positivity is refused at compile time.

```
duration positivity (extending sets 173 and 229)
├─ Actor.postAndReplySupervised timeout   proved > 0<ms> at the call site, else refused
├─ Actor.tryPostAndReplyOwned  timeout    proved > 0<ms> at the call site, else refused
└─ Actor.armTimer              delay      proved > 0<ms> at the call site, else refused
```

Where each entry comes from: sets 173 and 229; the checker in `FidelityFramework/clef#231` (`DContAndRpcChecker.clef`, `acDelayProvedPositive`).

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Which durations must be provably positive? | The `timeout` of `Actor.postAndReplySupervised` and `Actor.tryPostAndReplyOwned`, and the `delay` of `Actor.armTimer` | `rule.actor.duration-positive` |
| What happens when positivity cannot be established? | The call is refused at compile time with `diag.actor.duration-not-positive` | `rule.actor.duration-positive` |

**In a program.**

| Case | Outcome |
|---|---|
| `Actor.armTimer 50<ms> tag` | accepted |
| `Actor.postAndReplySupervised t target req` where `t` is a parameter with `require (t > 0<ms>)` | accepted |
| `Actor.armTimer 0<ms> tag` | refused (`diag.actor.duration-not-positive`) |
| `Actor.postAndReplySupervised t target req` where nothing bounds `t` | refused (`diag.actor.duration-not-positive`) |

**Calls I made.**

1. **One diagnostic for both durations.** A supervised RPC timeout and a timer delay carry the same obligation on an `int<ms>` argument, so one rule and one diagnostic cover both.
2. **A program obligation, not an implementation fallback.** The implementation does not clamp a non-positive duration to a minimum; the program supplies the proof.

**Left to later sets.**

- None.

:::add{key=diag.actor.duration-not-positive kind=diagnostic parent=sec.representation.concurrency after=diag.CCS8378 code=CLEF7045}
# duration not provably positive
A supervised synchronous call timeout or a timer delay is not provably greater than `0<ms>` at the call site.
:::

:::add{key=rule.actor.duration-positive kind=rule parent=sec.representation.concurrency keyword="SHALL NOT" binds=term.party.program
       subject=term.actor raises=diag.actor.duration-not-positive}
A program SHALL NOT pass to `Actor.postAndReplySupervised` or `Actor.tryPostAndReplyOwned` a `timeout`, or to `Actor.armTimer` a `delay`, that is not provably greater than `0<ms>` at the call site.
:::
