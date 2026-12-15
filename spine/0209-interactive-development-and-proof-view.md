---
key: spine-0209
title: Spine 209: interactive development (clefx) and the Proof-View protocol
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-15:** Option 1 (hard refusal) — consistent with set 13 (every static obligation is accepted strictly when `proved`), a `vacuous` verdict (`VacuousPremises`, `ValidWithoutPremises`, or `IgnoresParticipants`) never promotes to `proved` and blocks compilation/execution commitment. Recorded as the natural reading of the project owner's words: `"Remember there are no failures"`. The alternative considered was surfacing `vacuous` as an advisory warning while still admitting execution. The other calls in this set are proposals in their wording.

Enters Clef's native interactive execution model (`clefx`, `.clefx` script files) and mechanized editor/LSP Proof-View protocol (`experimental.clefProofs.version = 1`) from `interactive-development.md`:
- **One native pipeline (zero separate interpreter):** `clefx` and `.clefx` scripts run through the exact same CCS/Baker -> PHG -> Alex -> MLIR -> LLVM JIT pipeline as AOT compilation — zero CLR reflection, zero universal `obj`, and comparable behavior for admitted computations.
- **Causal Delta Cone (`ReachableDeltaCone`):** On edits from revision $G_0$ to $G_1$, CCS/Baker re-evaluates only `AffectedCone`, retaining valid proof certificates on `RetainedReachable` and retiring observations for `ExtinguishedNodes`.
- **Immutable snapshots & stale-generation rejection:** Every edit atomically increments `checkGeneration` and invalidates the current snapshot and proof cache; any request naming a superseded `checkGeneration` is rejected with LSP `ContentModified` (`-32801`) and never overwrites a newer snapshot.
- **Single-authority six-state Proof View:** Editor servers never invoke an independent SMT solver; every verdict comes verbatim from CCS/Baker's staged discharge (`SAT(¬C_i)` -> participant relevance -> `SAT(H)` -> `UNSAT(H ∧ ¬C)`) mapped totally into six display states: `proved`, `refuted`, `vacuous`, `pending`, `unknown`, `not-dispatched`.
- **UTF-16 LSP positions & targeted diagnostics:** All LSP offsets are UTF-16 code units; qualified access to a missing member of an in-scope module (`Mod.missing`) anchors a single `CCS0039` diagnostic on the missing member rather than cascading onto `Mod`.

That raises one concrete verification-discipline question on the **`vacuous`** verdict (`VacuousPremises`, `ValidWithoutPremises`, `IgnoresParticipants`, `interactive-development.md` lines 203–216): in the Proof View, `vacuous` never promotes to `proved`, **and when committing a program for execution (AOT or `clefx`), should a `vacuous` proof verdict be treated as a hard refusal (blocking execution just like `Refuted`/`Pending`) or as an advisory warning in the Proof View while still admitting compilation/execution?**

```
interactive development & Proof-View protocol (interactive-development.md)
├─ clefx & .clefx scripts        same CCS -> Baker -> Alex -> LLVM JIT pipeline; no separate interpreter or reflection
├─ Causal Delta Cone             re-evaluate AffectedCone only; retain valid certificates on RetainedReachable
├─ Proof-View protocol (v1)      atomic checkGeneration bump; stale requests -> LSP ContentModified (-32801)
│  ├─ single authority           editor server NEVER runs its own SMT solver; verdicts come verbatim from CCS/Baker
│  ├─ UTF-16 offsets & CCS0039   targeted diagnostic on Mod.missing without cascading onto Mod
│  └─ six-state display          proved | refuted | vacuous | pending | unknown | not-dispatched
│     └─ commitment status of a 'vacuous' discharge verdict (unsatisfiable premises / ignores participants):
│        ├─ hard refusal: vacuous NEVER promotes to proved and blocks commitment/execution   (decided)
│        └─ or advisory warning only: displayed as 'vacuous' in editor, still admits execution (not chosen)
```

Where each entry comes from: `interactive-development.md` §§1–6 (lines 8–262); sets 1, 9, 10, and 13.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Does `clefx` / `.clefx` use a separate interpreter or CLR reflection? | No: it executes native code through the exact same CCS/Baker/Alex/LLVM-JIT pipeline without runtime reflection or universal `obj`, without re-evaluating user expressions to display values | `term.interactive-session`, `rule.interactive.one-native-pipeline` |
| How do editor snapshots handle edits and stale queries? | Every edit atomically increments `checkGeneration` and invalidates the snapshot; published snapshots are immutable, and stale queries are rejected with LSP `ContentModified` (`-32801`) | `term.proof-view-snapshot`, `rule.proof-view.immutable-and-stale-rejected` |
| May an editor/LSP server run its own SMT solver or promote `vacuous`/`pending`/`unknown` to `proved`? | Never: all verdicts come verbatim from CCS/Baker's single-authority staged discharge and map strictly into the six states (`proved`, `refuted`, `vacuous`, `pending`, `unknown`, `not-dispatched`) | `rule.proof-view.single-authority-six-states` |
| How does `vacuous` affect compilation and execution commitment? | A `vacuous` verdict (unsatisfiable premises, valid without premises, or ignoring participants) is refused at commitment rather than admitted as proved (decided) | `rule.proof-view.vacuous-refused` |
| How are LSP character offsets and `Mod.missing` errors reported? | Offsets are UTF-16 code units; `Mod.missing` on an in-scope module anchors a single `CCS0039` on the missing member | `rule.interactive.utf16-and-ccs0039` |

**In a session / editor.**

| Event / Code | Outcome (Option 1: `vacuous` refused) | Outcome (Option 2: `vacuous` warning only) |
|---|---|---|
| `require (x > 0 && x < 0); ensure (y = 42)` (unsatisfiable premise -> `VacuousPremises`) | Proof View shows `vacuous`; compilation/execution refused | Proof View shows `vacuous` warning; execution admitted |
| Edit arrives while `checkGeneration = 7` is in flight | `checkGeneration` bumps to `8`; response for `7` rejected with `ContentModified` (`-32801`) | same |
| `let x = Math.nonExistent 1` (`Math` in scope) | single `CCS0039` anchored on `nonExistent` | same |
| Submitting `let y = sideEffect ()` in `clefx` | displayed value formatted from compiler layout info without running `sideEffect ()` twice | same |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `interactive-development.md` §5.3 notes these snapshot invalidation and six-state verdict soundness laws are mechanized with zero axioms in `EditorRevision.v` and `WorkspaceBridge.v` | `interactive-development.md` lines 227–234 |
| Script files use `.clefx` (not `.fsx`) and reject F#'s assembly-loading `#r` directive (dependencies come from `.fidproj`) | `interactive-development.md` lines 21 and 107–108 |
| `phase: "source"` on Proof-View verdicts explicitly marks that design-time source discharge does not certify native lowering preservation | `interactive-development.md` lines 200–202 |

**Three calls I made.**

1. **Treat `vacuous` verdicts (`VacuousPremises`, `ValidWithoutPremises`, `IgnoresParticipants`) as a hard refusal at commitment rather than merely an editor warning.** This was the question of the set, and it is decided so. A contract whose premises are contradictory (`x > 0 && x < 0`) or that never mentions its parameters is almost always a bug in a specification, and refusing vacuous proofs matches Clef's non-vacuity discipline (`SAT(H)` + `SAT(¬C_i)`).
2. **Enter `CCS0039` directly from `interactive-development.md` line 225** for qualified access to a missing member of an in-scope module, and `diag.proof-view.vacuous` for vacuous contract refusal.
3. **Place `sec.program-structure.interactive` under `ch.program-structure` (set 1)** so file kinds (`.clef`, `.clefx`) and interactive tooling live together.

**The alternative, not chosen.** Display `vacuous` distinctly in the six-state Proof View (`never` promoted to `proved`) as an advisory warning only, while still admitting compilation and interactive execution (treating vacuous obligations as classically valid).

**Left to later sets.**

- `.clefx` script directive syntax (`#load`, package pinning) and hot-module-replacement (HMR) live-state migration rules.

**Found in the chapters, not resolved.**

- **`interactive-development.md` lines 203–216** forbid promoting `vacuous` to `proved` in the six-state display classification without explicitly stating whether a `vacuous` obligation blocks interactive/AOT execution commitment or emits a warning.

:::add{key=sec.program-structure.interactive kind=section parent=ch.program-structure}
# Interactive development and Proof View
Native `clefx` sessions, `.clefx` scripts, causal delta re-evaluation, and the versioned Proof-View protocol.
:::

:::add{key=term.interactive-session kind=term parent=sec.program-structure.interactive forms="interactive session,clefx session"}
# interactive session
A live `clefx` or editor session that accepts incremental Clef source and `.clefx` submissions, tracks `checkGeneration` revisions, and executes admitted code natively via LLVM JIT without a separate interpreter.
:::

:::add{key=term.proof-view-snapshot kind=term parent=sec.program-structure.interactive after=term.interactive-session forms="proof-view snapshot,Proof View"}
# proof-view snapshot
An immutable, `checkGeneration`-stamped publication of resolved types, ranges, permissions, diagnostics, and six-state CCS/Baker proof verdicts exposed by a proof-aware editor server.
:::

:::add{key=diag.CCS0039 kind=diagnostic parent=sec.program-structure.interactive code=CLEF1001}
# CCS0039
A qualified name references a member that does not exist in an in-scope module (anchored on the missing member without cascading onto the module identifier).
:::

:::add{key=diag.proof-view.vacuous kind=diagnostic parent=sec.program-structure.interactive after=diag.CCS0039 code=CLEF1002}
# vacuous proof obligation
A proof obligation discharged vacuously due to unsatisfiable premises, validity independent of premises, or ignoring declared participants.
:::

:::add{key=rule.interactive.one-native-pipeline kind=rule parent=sec.program-structure.interactive keyword=SHALL binds=term.party.implementation
       subject=term.interactive-session}
The implementation SHALL compile and execute [interactive session][term.interactive-session] submissions and `.clefx` scripts through the same CCS, Baker, Alex, and native JIT lowering contracts as ahead-of-time compilation, displaying values from compiler-known layout information without runtime reflection or re-evaluating user expressions.
:::

:::add{key=rule.proof-view.immutable-and-stale-rejected kind=rule parent=sec.program-structure.interactive keyword=SHALL binds=term.party.implementation
       subject=term.proof-view-snapshot}
On every source, manifest, platform, or dependency edit, the implementation SHALL atomically increment `checkGeneration`, invalidate prior caches, publish only immutable frozen [proof-view snapshots][term.proof-view-snapshot], and reject any request carrying a superseded `checkGeneration` with LSP `ContentModified` (`-32801`).
:::

:::add{key=rule.proof-view.single-authority-six-states kind=rule parent=sec.program-structure.interactive keyword="SHALL NOT" binds=term.party.implementation
       subject=term.proof-view-snapshot}
An editor server or [proof-view snapshot][term.proof-view-snapshot] adapter SHALL NOT invoke an independent SMT solver or promote `refuted`, `vacuous`, `pending`, `unknown`, or `not-dispatched` verdicts from CCS/Baker's staged discharge to `proved`.
:::

:::add{key=rule.proof-view.vacuous-refused kind=rule parent=sec.program-structure.interactive keyword="SHALL NOT" binds=term.party.program
       subject=term.obligation raises=diag.proof-view.vacuous}
A program SHALL NOT rely on a vacuous [obligation][term.obligation] discharge (`VacuousPremises`, `ValidWithoutPremises`, or `IgnoresParticipants`) to satisfy a required contract or proof commitment.
:::

:::add{key=rule.interactive.utf16-and-ccs0039 kind=rule parent=sec.program-structure.interactive keyword=SHALL binds=term.party.implementation
       subject=term.interactive-session}
An editor service for an [interactive session][term.interactive-session] SHALL encode all LSP character offsets in UTF-16 code units and anchor qualified access to a missing member of an in-scope module (`Mod.missing`) as a single `CCS0039` diagnostic on the missing member.
:::
