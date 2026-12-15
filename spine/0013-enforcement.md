---
key: spine-0013
title: Spine 13: enforcement, and the disposition table
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** every partial operation is refused unless its obligation is proved, and the only check a program makes at run time is the check expression, `check p then a else b`, which says in its `else` branch what happens on failure. The project owner's words: "I think they should all be refused unless proved. A backstop is a `check ... then ... else` right? That's the only backstop I'm aware of. And that CLEARLY has a backstop execution path. So it is explicit. That is the ONLY backstop I ever approved or meant. So, I've realistically always said that they are refused if not discharged. Because a backstop does discharge within its `then` block." So the leaf that this set called "backstopped" is removed: an obligation that a compilation could choose to guard, with execution ending where the guard failed. With it go the backstop policy, its two values, its two rules and its four rows of the table. Every operation that had that leaf is now a required proof (sets 30, 43, 44, 50, 62, 67). The project owner's "backstop" is the leaf this set called "guarded".

**Decided 2026-12-13:** that leaf is named "backstopped". Asked whether the enforcement of a check expression is called "backstopped" or "guarded", the project owner said "Backstopped". The key and the four rules of the table are renamed. "Guard" stays the name of the test itself (set 10). So "backstopped" in this set no longer means what it meant before 2026-12-13.

**Decided 2026-12-13:** where the predicate of a check expression is proved, its guard is elided. The project owner's words: "Remember that a `check` condition is elided if the condition is statically held". `rule.enforcement.hybrid.proved.guard-elided` said MAY and now says SHALL.

**Decided 2026-12-13:** Clef has no `assert`. Asked whether Clef has it, the project owner said "No assert". The chapters test an `assert` only in a DEBUG build and end the program where it fails. `prove` (set 39) states a fact that must hold, and the check expression (set 34) one that is tested at run time. `assert` was the only member of the leaf "dynamic / conditional", a check made only where the build configuration enables it, so that leaf is removed. The tree now has four leaves: proof-only, required, backstopped and operation. Set 16 loses the word keyword.

**Where other texts differ from the decision of 2026-12-13, not resolved.** `expressions.md`, "Assertion Expressions", defines `assert`, and the RFC draft classes it as Conditional (line 266). `operation-placement-rfc-draft.md` has the Backstopped class (§5.1), the undecided policy with `--undecided:guard` (§5.4), and at line 43 a "Decision recorded" for division and shift. `obligation-elision-and-bootstrap.md` §1 item 3 says an obligation the solver leaves unknown "SHALL retain the runtime guard", and names theorems for it, `unmodeled_always_retains_guard` among them. Neither file was changed.

**Decided 2026-12-12:** the name "enforcement", the three branches, and the six leaves. The backstop policy, as both a setting and a command-line option. The rules are still proposals.

This replaces the flat list of six "placement classes" of `operation-placement-rfc-draft.md` §5.1 with a tree of three branches, and gives the set another name.

Why another name. "Placement" already means where a value is stored (arena placement, storage placement, static placement), and the contracts chapter uses it for where a clause is written, which is now "position" (`spine-0012`). What this set says about a check is how the requirement is enforced: by proof at compile time, by a guard at run time, or by ordinary execution. "Statically enforced" and "dynamically enforced" are the usual words for that.

Why a tree. The six classes fall into three groups by the phase in which they are decided, and the RFC draft's §5.2 table repeats itself along those groups: the proof-only and static rows are identical, and the backstopped and guarded rows agree wherever the obligation is proved or refuted. With a branch for each group, a rule is written once on the branch. The table below is 15 rules; the flat version was 22. (Eleven rules since 2026-12-13.)

Names against the RFC draft:

| Here | RFC draft §5.1 |
|---|---|
| static (branch) | — |
| static / proof-only | Proof-only |
| static / required | Static |
| hybrid (branch) | — |
| removed 2026-12-13 | Backstopped |
| hybrid / backstopped | Guarded |
| dynamic (branch) | — |
| dynamic / operation | Dynamic |
| removed 2026-12-13 | Conditional |

Two leaves are renamed because their old names are now the names of branches.

**Withdrawn 2026-12-13.** A decision of 2026-12-12 was recorded here: that the policy the RFC draft calls the undecided policy (§5.4) is a setting and a command-line option, with the values Reject and Guard. The project owner says that was never meant. The setting, its values and its rules are removed.

The section keys still say "placement", after the chapter key.

:::add{key=sec.placement.classes kind=section parent=ch.operation-placement after=sec.placement.disposition}
# Enforcement
Every check and every operation is enforced in exactly one way.
:::

:::add{key=term.enforcement kind=term parent=sec.placement.classes forms="enforcement,enforcement class"}
# enforcement
How a check or operation is decided: in which [phase][term.phase], and what it can leave in the artifact.
:::

:::add{key=term.enforcement.static kind=term parent=term.enforcement forms="static enforcement,statically enforced"}
# static
Decided at [compile time][term.phase.compile-time]. It leaves nothing in the artifact.
:::

:::add{key=term.enforcement.static.proof-only kind=term parent=term.enforcement.static forms="proof-only"}
# proof-only
A construct that exists only to be proved. It has no run-time form.
:::

:::add{key=term.enforcement.static.required kind=term parent=term.enforcement.static after=term.enforcement.static.proof-only forms="required proof"}
# required
An [obligation][term.obligation] on executable code that is accepted only when proved. No [guard][term.guard] is defined for it. A check whose enforcement is not stated is this, and so is the obligation of every partial operation.
:::

:::add{key=term.enforcement.hybrid kind=term parent=term.enforcement after=term.enforcement.static forms="hybrid enforcement"}
# hybrid
Decided at [compile time][term.phase.compile-time] where it can be, and by a [guard][term.guard] at [run time][term.phase.run-time] otherwise.
:::

:::add{key=term.enforcement.hybrid.backstopped kind=term parent=term.enforcement.hybrid forms="backstopped,backstop,backstops"}
# backstopped
A check for which the program supplies the behaviour on failure: the check expression, `check p then a else b`. It is the only check made at run time for an [obligation][term.obligation].
:::

:::add{key=term.enforcement.dynamic kind=term parent=term.enforcement after=term.enforcement.hybrid forms="dynamic enforcement,dynamically enforced"}
# dynamic
Decided at [run time][term.phase.run-time]. It carries no [obligation][term.obligation] and so has no [disposition][term.disposition].
:::

:::add{key=term.enforcement.dynamic.operation kind=term parent=term.enforcement.dynamic forms="dynamic operation"}
# operation
An operation whose outcome is part of the program's meaning.
:::

:::add{key=sec.placement.table kind=section parent=ch.operation-placement after=sec.placement.classes}
# Disposition by enforcement and standing
:::

:::add{key=rule.enforcement.static.proved.accepted kind=rule parent=sec.placement.table keyword=SHALL binds=term.party.implementation
       subject=term.enforcement.static cond=term.standing.proved outcome=term.disposition.accepted}
Where a [static][term.enforcement.static] [obligation][term.obligation] is [proved][term.standing.proved], the implementation SHALL accept it.
:::

:::add{key=rule.enforcement.static.refuted.rejected kind=rule parent=sec.placement.table keyword=SHALL binds=term.party.implementation
       subject=term.enforcement.static cond=term.standing.refuted outcome=term.disposition.rejected}
Where a [static][term.enforcement.static] [obligation][term.obligation] is [refuted][term.standing.refuted], the implementation SHALL reject it.
:::

:::add{key=rule.enforcement.static.falsifiable.rejected kind=rule parent=sec.placement.table keyword=SHALL binds=term.party.implementation
       subject=term.enforcement.static cond=term.standing.falsifiable outcome=term.disposition.rejected}
Where a [static][term.enforcement.static] [obligation][term.obligation] is [falsifiable][term.standing.falsifiable], the implementation SHALL reject it.
:::

:::add{key=rule.enforcement.static.unknown.rejected kind=rule parent=sec.placement.table keyword=SHALL binds=term.party.implementation
       subject=term.enforcement.static cond=term.standing.unknown outcome=term.disposition.rejected}
Where a [static][term.enforcement.static] [obligation][term.obligation] is [unknown][term.standing.unknown], the implementation SHALL reject it.
:::

:::add{key=rule.enforcement.hybrid.proved.accepted kind=rule parent=sec.placement.table keyword=SHALL binds=term.party.implementation
       subject=term.enforcement.hybrid cond=term.standing.proved outcome=term.disposition.accepted}
Where a [hybrid][term.enforcement.hybrid] [obligation][term.obligation] is [proved][term.standing.proved], the implementation SHALL accept it.
:::

:::add{key=rule.enforcement.hybrid.proved.guard-elided kind=rule parent=sec.placement.table keyword=SHALL binds=term.party.implementation
       subject=term.enforcement.hybrid cond=term.standing.proved outcome=term.guard.elided}
Where a [hybrid][term.enforcement.hybrid] [obligation][term.obligation] is [proved][term.standing.proved], the implementation SHALL elide its [guard][term.guard].
:::

:::add{key=rule.enforcement.hybrid.refuted.rejected kind=rule parent=sec.placement.table keyword=SHALL binds=term.party.implementation
       subject=term.enforcement.hybrid cond=term.standing.refuted outcome=term.disposition.rejected}
Where a [hybrid][term.enforcement.hybrid] [obligation][term.obligation] is [refuted][term.standing.refuted], the implementation SHALL reject it.
:::

:::add{key=rule.enforcement.hybrid.backstopped.falsifiable.accepted kind=rule parent=sec.placement.table keyword=SHALL binds=term.party.implementation
       subject=term.enforcement.hybrid.backstopped cond=term.standing.falsifiable outcome=term.disposition.accepted}
Where a [backstopped][term.enforcement.hybrid.backstopped] [obligation][term.obligation] is [falsifiable][term.standing.falsifiable], the implementation SHALL accept it.
:::

:::add{key=rule.enforcement.hybrid.backstopped.falsifiable.guard-retained kind=rule parent=sec.placement.table keyword=SHALL binds=term.party.implementation
       subject=term.enforcement.hybrid.backstopped cond=term.standing.falsifiable outcome=term.guard.retained}
Where a [backstopped][term.enforcement.hybrid.backstopped] [obligation][term.obligation] is [falsifiable][term.standing.falsifiable], the implementation SHALL retain its [guard][term.guard].
:::

:::add{key=rule.enforcement.hybrid.backstopped.unknown.accepted kind=rule parent=sec.placement.table keyword=SHALL binds=term.party.implementation
       subject=term.enforcement.hybrid.backstopped cond=term.standing.unknown outcome=term.disposition.accepted}
Where a [backstopped][term.enforcement.hybrid.backstopped] [obligation][term.obligation] is [unknown][term.standing.unknown], the implementation SHALL accept it.
:::

:::add{key=rule.enforcement.hybrid.backstopped.unknown.guard-retained kind=rule parent=sec.placement.table keyword=SHALL binds=term.party.implementation
       subject=term.enforcement.hybrid.backstopped cond=term.standing.unknown outcome=term.guard.retained}
Where a [backstopped][term.enforcement.hybrid.backstopped] [obligation][term.obligation] is [unknown][term.standing.unknown], the implementation SHALL retain its [guard][term.guard].
:::
