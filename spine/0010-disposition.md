---
key: spine-0010
title: Spine 10: disposition of an obligation, and the fate of its guard
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-12:** accepted and rejected for the program; retained and elided for the guard.

**Decided 2026-12-12:** no terms for "residue", "erased", "discharged" and "trap". Each is an older name for something already decided: discharged is the standing proved; erased is static enforcement, an elided guard or the erased context, depending on the sentence; residue is a retained guard or dynamic enforcement. "Erased" alone does not say from what, and nothing is ever removed from the program hypergraph. What was worth keeping is `rule.guard.retained-not-reported-proved`, from `operation-placement-rfc-draft.md` §5.4 item 3.

Taken from `operation-placement-rfc-draft.md` §3 (guard, elided) and §5.2 (accept, reject). The RFC draft writes a table cell as "Accept; the guard SHALL be retained". Here that is two results on two axes: what happens to the program, and what happens to the guard. The table itself, class by standing, comes with the placement classes.

:::add{key=sec.placement.disposition kind=section parent=ch.operation-placement after=sec.placement.standing}
# Disposition
What follows from an obligation's standing: for the program, and for the guard if there is one.
:::

:::add{key=term.disposition kind=term parent=sec.placement.disposition forms="disposition,dispositions"}
# disposition
What the implementation does about an [obligation][term.obligation] once its [standing][term.standing] is taken.
:::

:::add{key=term.disposition.accepted kind=term parent=term.disposition forms="accepted"}
# accepted
The obligation does not make the program non-conforming.
:::

:::add{key=term.disposition.rejected kind=term parent=term.disposition forms="rejected"}
# rejected
The obligation makes the program non-conforming.
:::

:::add{key=term.guard kind=term parent=sec.placement.disposition forms="guard,guards"}
# guard
An executable check whose behaviour on success and on failure is specified.
:::

:::add{key=term.guard.retained kind=term parent=term.guard forms="retained"}
# retained
The [guard][term.guard] is present in the artifact.
:::

:::add{key=term.guard.elided kind=term parent=term.guard forms="elided"}
# elided
The [guard][term.guard] is omitted from the artifact because the obligation it enforces is [proved][term.standing.proved] at that site.
:::

:::add{key=rule.disposition.rejected-is-diagnosed kind=rule parent=sec.placement.disposition keyword=SHALL
       binds=term.party.implementation subject=term.disposition.rejected}
The implementation SHALL issue a diagnostic for each [rejected][term.disposition.rejected] obligation.
:::

:::add{key=rule.guard.retained-not-reported-proved kind=rule parent=sec.placement.disposition keyword="SHALL NOT"
       binds=term.party.implementation subject=term.standing.proved cond=term.guard.retained}
The implementation SHALL NOT report an [obligation][term.obligation] as [proved][term.standing.proved] where its [guard][term.guard] is [retained][term.guard.retained].
:::
