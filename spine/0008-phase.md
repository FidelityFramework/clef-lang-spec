---
key: spine-0008
title: Spine 8: phases
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-12:** the phase tree, with compile time as the parent of design time and build time. The rules are still proposals.

**Decided 2026-12-12:** no terms for "settled" and "carried". A fact that is settled is one fixed at design time, and a thing that is carried is one still on the program hypergraph at build time; the phases say both. What was worth keeping is `rule.phase.design-time-fact-not-recomputed`, from `operation-placement-rfc-draft.md` §6 item 5.

A phase says when something happens to a program. The set is an ordered tree. Every level is a term, so a rule can say "at compile time" (a branch) or "at design time" (a leaf under it).

Where each entry comes from:

- The four main phases, their boundaries, and the derived and outside phases are §2 of `operation-placement-rfc-draft.md`, reworded as definitions.
- The one change from that draft: there, "compile time" is a derived term for design time and build time together. Here it is their parent in the tree. The meaning is the same.
- `conformance.md` §5 already uses two of them: rules are "diagnosable at design time (during program checking) or at build time (during lowering)". The rule below is that sentence.

How the chapters word the phases today: "compile time" 212 uses in 46 chapters, "design time" 44 in 20, "build time" 6 in 4, "run time" 14 in 7, "artifact validation" 3, "link time" 2. No chapter defines any of them. "runtime" appears 309 times, but mostly as a noun for a runtime library or system ("no runtime"), so it is not a search form for the run-time phase.

Left out: "first demand" of a lazily evaluated binding. The RFC draft says it is an event within run time, not a phase. "Statically" and "dynamically" are also left out as search forms, because "static" has other meanings (static storage).

:::add{key=sec.structure.phases kind=section parent=ch.program-structure after=sec.structure.entry}
# Phases
When something happens to a program.
:::

:::add{key=term.phase kind=term parent=sec.structure.phases forms="phase,phases"}
# phase
A span in the handling of a program, defined by what has been fixed when it ends.
:::

:::add{key=term.phase.binding-generation kind=term parent=term.phase forms="binding generation"}
# binding generation
The run of a tool that produces [binding files][term.file-kind.source.binding] from a foreign description. It comes before the design time of every program that uses them.
:::

:::add{key=term.phase.compile-time kind=term parent=term.phase after=term.phase.binding-generation forms="compile time,compile-time"}
# compile time
Design time and build time together.
:::

:::add{key=term.phase.compile-time.design-time kind=term parent=term.phase.compile-time forms="design time,design-time"}
# design time
Program checking: from the moment source text is presented until the checked result for a region of the program is published for lowering. Fixed at the end: types, settled facts, and whether each required property holds. It can be repeated or continuous.
:::

:::add{key=term.phase.compile-time.build-time kind=term parent=term.phase.compile-time after=term.phase.compile-time.design-time forms="build time,build-time"}
# build time
Lowering: from the publication of a checked region until the artifact is produced. Fixed at the end: how the program is realized for one target.
:::

:::add{key=term.phase.compile-time.build-time.link-time kind=term parent=term.phase.compile-time.build-time forms="link time,link-time"}
# link time
The part of build time in which separately lowered units are combined.
:::

:::add{key=term.phase.artifact-validation kind=term parent=term.phase after=term.phase.compile-time forms="artifact validation"}
# artifact validation
From the production of the artifact until it is accepted. Fixed at the end: that the artifact agrees with the declarations it was built from.
:::

:::add{key=term.phase.provisioning kind=term parent=term.phase after=term.phase.artifact-validation forms="provisioning"}
# provisioning
Fixing the storage and capacity of a deployment for a target. It comes before run time, and exists only under a [profile][term.profile] that defines it.
:::

:::add{key=term.phase.run-time kind=term parent=term.phase after=term.phase.provisioning forms="run time,run-time"}
# run time
From the moment the artifact begins executing on its target until execution ends. Nothing is fixed; values are computed.
:::

:::add{key=term.phase.run-time.startup kind=term parent=term.phase.run-time forms="startup,start-up"}
# startup
The first part of run time, in which eager static initializers execute.
:::

:::add{key=rule.phase.diagnosed-at-compile-time kind=rule parent=sec.structure.phases keyword=SHALL binds=term.party.implementation
       subject=term.phase.compile-time}
The implementation SHALL issue the diagnostic for a violated rule at [compile time][term.phase.compile-time], unless the rule names another [phase][term.phase].
:::

:::add{key=rule.phase.design-time-fact-not-recomputed kind=rule parent=sec.structure.phases keyword="SHALL NOT" binds=term.party.implementation
       subject=term.phase.compile-time.design-time cond=term.phase.compile-time.build-time}
At [build time][term.phase.compile-time.build-time] the implementation SHALL NOT work out again a fact fixed at [design time][term.phase.compile-time.design-time].
:::
