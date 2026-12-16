---
key: spine-0234
title: Spine 234: atomic loads on inref and modular overflow semantics for atomic counters
track: rfc
status: draft
---

## Summary

A change set in `clef-lang-spec/spine/`, closing the open items left by set 177.

**Decided 2026-12-16:** Option 1 — admit `inref<'T>` (`ReadOnly`) alongside `byref<'T>` on `Atomic.load`, and define `Atomic.fetchAdd` and `Atomic.fetchSub` with explicit modular two's-complement wrap-around semantics at the cell's settled hardware atomic carrier width (recorded as an `exception_to` set 170's `rule.width-inference.no-silent-overflow`). The project owner's words: `"1"`. The alternative considered was enforcing set 170's standard non-overflow range-enclosure proofs on `Atomic.fetchAdd` / `Atomic.fetchSub`. Set 177 is updated the same day. The other calls in this set are proposals in their wording.

Closes the two open items left by set 177 (`0177-atomic-operations.md`):
1. **Read-only `Atomic.load` on `inref<'T>`:** Set 177's `rule.atomic.requires-read-write` requires `byref<'T>` (`ReadWrite`, `CCS8020`) specifically for *mutating* atomic operations (`store`, `exchange`, `compareExchange`, `fetchAdd`, `fetchSub`, `fetchAnd`, `fetchOr`, `fetchXor`). This set explicitly admits **`inref<'T>`** (read-only borrow, sets 145 and 168) as well as `byref<'T>` for `Atomic.load` (under `SeqCst`, `Acquire`, and `Relaxed` orderings), so readers holding an `inref<'T>` or `ReadOnly` atomic view can perform synchronized atomic reads without widening permissions (`CCS8022`).
2. **Overflow semantics of `Atomic.fetchAdd` and `Atomic.fetchSub`:** Hardware atomic counters (`Split32Seqlock` sequence words in set 231, ring-buffer cursors, monotonic event counters) inherently wrap modulo $2^w$ at their settled hardware atomic carrier width $w$, whereas ordinary `int` addition in Clef (set 170) forbids silent overflow via range-enclosure proofs.

Clef defines `Atomic.fetchAdd` and `Atomic.fetchSub` with **explicit modular two's-complement wrap-around semantics at the settled hardware atomic carrier width $w$** (matching hardware `lock xadd` / `ldadd` / `Split32Seqlock` counters and avoiding unprovable upper bounds on long-running monotonic counters), recorded explicitly as an exception to ordinary `int` non-overflow width inference (set 170).

```
Atomic extensions (closing set 177 open items)
├─ Atomic.load on inref<'T>       SeqCst / Acquire / Relaxed load accepts inref<'T> or byref<'T>
│                                 (mutating store/exchange/CAS/fetch* still require byref<'T>, CCS8020)
└─ Atomic.fetchAdd / fetchSub     explicit modular two's-complement wrap-around at settled hardware carrier width w
                                  (exception to set 170; decided 2026-12-16)
```

Where each entry comes from: `archive/spec/atomic-operations.md` §§"Memory Orderings", "Atomic Operations", and "Split32Seqlock"; sets 145, 168, 170, 177, and 231.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| May `Atomic.load` (under `SeqCst`, `Acquire`, or `Relaxed`) read through an `inref<'T>`? | Yes: `Atomic.load` accepts both `inref<'T>` (`ReadOnly`) and `byref<'T>` (`ReadWrite`), while all mutating atomic operations continue to require `byref<'T>` (`CCS8020`) | `rule.atomic.load-accepts-inref` |
| What happens when `Atomic.fetchAdd` or `Atomic.fetchSub` crosses the boundary of its hardware atomic carrier width? | Explicit modular two's-complement wrap-around modulo $2^w$ at the settled carrier width $w$ (an explicit exception to set 170's non-overflow rule; decided 2026-12-16) | `rule.atomic.fetch-add-sub-modular` |

**In a program.**

```clef
let readSeq (seqCell: inref<int>) =
    Atomic.Acquire.load seqCell   // accepted: read-only atomic load through inref<'T>

let bump (counter: byref<int>) =
    Atomic.Relaxed.fetchAdd counter 1
```

| Written | Outcome |
|---|---|
| `Atomic.Acquire.load (seqCell: inref<int>)` | accepted (`ReadOnly` synchronized load) |
| `Atomic.Release.store (seqCell: inref<int>) 1` | refused (`CCS8020`, set 177) |
| `Atomic.Relaxed.fetchAdd &seqWord 1` in a long-running seqlock / telemetry ring | accepted: wraps modulo $2^w$ cleanly |
| `Atomic.SeqCst.fetchSub &credits 1` where `credits = 0` | wraps to $-1$ (or $2^w - 1$) modulo $2^w$ |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `Split32Seqlock` sequence words (set 231) can advance monotonically across the lifetime of an embedded system without requiring a compile-time cap on total events emitted | `rule.atomic.fetch-add-sub-modular` |
| `Atomic.load` on `inref<'T>` respects set 145's narrowing-only `AccessLattice` (never widens `ReadOnly` to `ReadWrite`) | `rule.atomic.load-accepts-inref` and set 145 |
| Zero new terms or diagnostics are introduced | reuses `term.atomic-operation` (set 177) and `rule.width-inference.no-silent-overflow` (set 170) |

**Three calls I made.**

1. **Give `Atomic.fetchAdd` and `Atomic.fetchSub` explicit modular two's-complement wrap-around semantics at the cell's settled hardware carrier width $w$, recorded via `exception_to` against set 170's `rule.width-inference.no-silent-overflow`.** Confirmed 2026-12-16. In systems code, atomic counters (seqlock epochs, ring head/tail indices, telemetry counters) are intentionally unbounded in lifetime and rely on modular arithmetic (`head - tail`), whereas proving a non-overflow bound over an infinite event stream is impossible without resetting the counter.
2. **Admit `inref<'T>` for all `Atomic.load` orderings (`SeqCst`, `Acquire`, `Relaxed`)** while leaving `rule.atomic.requires-read-write` (set 177) untouched for mutating operations.
3. **Enter zero new terms or diagnostics**, keeping `sec.representation.atomics` compact and consistent with set 177.

**The alternative, not chosen.** Enforce set 170's standard non-overflow range-enclosure proofs on `Atomic.fetchAdd` and `Atomic.fetchSub` (no silent wrap-around on atomic arithmetic), adding an explicit `Atomic.fetchAddWrapping` / `Atomic.fetchSubWrapping` pair only if modular wrap-around counters are explicitly requested at the call site.

**Left to later sets.**

- None for core atomic operations.

**Found in the chapters, not resolved.**

- **`archive/spec/atomic-operations.md`** specifies `Atomic.fetchAdd` / `Atomic.fetchSub` on `byref<'T>` without explicitly stating whether they wrap modulo $2^w$ or require set 170's non-overflow range proofs, and writes `byref<'T>` on `Atomic.load` rather than admitting `inref<'T>`.

:::add{key=rule.atomic.load-accepts-inref kind=rule parent=sec.representation.atomics keyword=SHALL binds=term.party.implementation
       subject=term.atomic-operation}
The implementation SHALL allow `Atomic.load` (under [SeqCst][term.memory-ordering.seq-cst], [Acquire][term.memory-ordering.acquire], and [Relaxed][term.memory-ordering.relaxed] orderings) to accept either `inref<'T>` ([ReadOnly][term.access-kind.read-only]) or `byref<'T>` ([ReadWrite][term.access-kind.read-write]), while continuing to require `byref<'T>` for every mutating [atomic operation][term.atomic-operation].
:::

:::add{key=rule.atomic.fetch-add-sub-modular kind=rule parent=sec.representation.atomics keyword=SHALL binds=term.party.implementation
       subject=term.atomic-operation}
The implementation SHALL define `Atomic.fetchAdd` and `Atomic.fetchSub` with explicit modular two's-complement wrap-around semantics at the target cell's settled hardware atomic [integer representation][term.representation.integer] width, returning the cell's prior value atomically.
:::

:::relate{from=rule.atomic.fetch-add-sub-modular kind=exception_to to=rule.width-inference.no-silent-overflow}
:::
