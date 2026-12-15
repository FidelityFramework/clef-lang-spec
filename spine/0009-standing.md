---
key: spine-0009
title: Spine 9: the standing of an obligation
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-12:** the four standings are named proved, refuted, falsifiable and unknown, the conventional set. `operation-placement-rfc-draft.md` §4 calls them established, contradicted, falsifiable and undecided; that draft has not been changed.

The definitions follow the RFC draft's §4, reworded to say what has been shown, since a standing is a result of checking. The rule wording is restated from §4 and §10 item 2 so that each rule carries one requirement keyword.

:::add{key=ch.operation-placement kind=chapter category=Semantics catalog_slot=MainBody}
# Operation Placement
When each check is decided, and what it leaves in the artifact.
:::

:::add{key=sec.placement.standing kind=section parent=ch.operation-placement}
# Standing of an obligation
The result of checking an obligation, in four cases that do not overlap.
:::

:::add{key=term.obligation kind=term parent=sec.placement.standing forms="obligation,obligations"}
# obligation
A proposition at a program point, together with the premises recorded for that point.
:::

:::add{key=term.standing kind=term parent=sec.placement.standing forms="standing,standings"}
# standing
The result that a checking procedure assigns to an [obligation][term.obligation].
:::

:::add{key=term.standing.proved kind=term parent=term.standing forms="proved"}
# proved
It has been shown that the proposition holds on every execution that satisfies the premises.
:::

:::add{key=term.standing.refuted kind=term parent=term.standing forms="refuted"}
# refuted
It has been shown that the proposition fails on every execution that satisfies the premises, and that the premises can be satisfied.
:::

:::add{key=term.standing.falsifiable kind=term parent=term.standing forms="falsifiable"}
# falsifiable
An execution that satisfies the premises and fails the proposition has been demonstrated, and the obligation is not [refuted][term.standing.refuted].
:::

:::add{key=term.standing.unknown kind=term parent=term.standing forms="unknown"}
# unknown
None of the other three has been determined.
:::

:::add{key=term.pending kind=term parent=sec.placement.standing forms="pending"}
# pending
Said of an [obligation][term.obligation] whose [standing][term.standing] has not yet been taken. Pending is not a standing.
:::

:::add{key=rule.standing.exactly-one kind=rule parent=sec.placement.standing keyword=SHALL
       binds=term.party.implementation subject=term.standing}
The implementation SHALL assign each [obligation][term.obligation] exactly one [standing][term.standing], taken at the obligation's commitment boundary.
:::

:::add{key=rule.standing.unknown-not-reported-otherwise kind=rule parent=sec.placement.standing
       keyword="SHALL NOT" binds=term.party.implementation subject=term.standing.unknown}
The implementation SHALL NOT report an obligation as [proved][term.standing.proved], [refuted][term.standing.refuted] or [falsifiable][term.standing.falsifiable] where a resource limit, an unsupported theory or a conservative over-approximation prevented a determination.
:::

:::add{key=rule.standing.pending-during-design kind=rule parent=sec.placement.standing keyword=MAY
       binds=term.party.implementation subject=term.pending}
During [design time][term.phase.compile-time.design-time] an obligation MAY be [pending][term.pending].
:::
