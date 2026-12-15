---
key: spine-0002
title: Spine 2: what a rule binds
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-12:** the five parties. The rule is still a proposal.

Every rule binds exactly one party: the thing that satisfies the rule or violates it. A rule names its party with `binds=`, and the value is one of the terms below, so a rule cannot bind something that has no definition.

Where each entry comes from:

- `conformance.md` §1 says its purpose is to define what the requirements bind, and names two things: an implementation (§3) and a program (§4).
- The chapters also state requirements on what a project file declares (the word size, `CCS8205`) and on a platform description (`CCS8206` to `CCS8208`, reported "at the declaration, never at a program site"). Neither is an implementation or a program, so each gets an entry.
- A few requirements bind the specification itself: how it is changed and released.

How the chapters word the party today, counted over requirement sentences with a plain subject: "implementation" 60, "compiler" 33, "conforming implementation" 14, "binding generator" 4, "middle end" 4, "backend" 3, "pathway" 3, "project" 2, "program" 2. `conformance.md` §8 says the internal structure of the reference implementation is not required, so "compiler", "middle end", "backend" and "pathway" are all the implementation here, not parties of their own.

Not settled:

- **The binding generator.** It is a separate tool that writes binding files. Here it is part of the implementation ("the tools supplied with it"). It could be a party of its own.
- **Profiles.** A profile limits which implementations a rule binds. That is a condition on a rule, not a party, and is a set of its own, not yet drafted.

The rule below extends the diagnostic obligation of `conformance.md` §3 and §5, which is stated for programs, to projects and platform descriptions. That extension is a proposal.

:::add{key=ch.conformance kind=chapter}
# Conformance
What the requirements of this specification bind, and what it means to meet them.
:::

:::add{key=sec.conformance.parties kind=section parent=ch.conformance}
# What a rule binds
The parties a rule can bind.
:::

:::add{key=term.party kind=term parent=sec.conformance.parties forms="party,parties,bound party"}
# party
What a rule binds: the thing that satisfies the rule or violates it.
:::

:::add{key=term.party.implementation kind=term parent=term.party forms="implementation,implementations,conforming implementation,compiler"}
# implementation
A compiler, with the tools supplied with it, that reads the files of a project and produces an artifact.
:::

:::add{key=term.party.program kind=term parent=term.party forms="program,programs,conforming program"}
# program
The Clef source text of a project: what its [source files][term.file-kind.source] say, taken together.
:::

:::add{key=term.party.project kind=term parent=term.party forms="project,projects"}
# project
What a [project file][term.file-kind.metadata.project] declares.
:::

:::add{key=term.party.platform-description kind=term parent=term.party forms="platform description,platform descriptions,platform descriptor,platform declaration"}
# platform description
A description of one target: its widths, its representations, and how an executable for it is entered. A project selects one.
:::

:::add{key=term.party.specification kind=term parent=term.party forms="specification,this specification"}
# specification
This document, and the process that changes and releases it.
:::

:::add{key=rule.party.violation-is-diagnosed kind=rule parent=sec.conformance.parties keyword=SHALL binds=term.party.implementation
       subject=term.party}
Where a [program][term.party.program], a [project][term.party.project] or a [platform description][term.party.platform-description] violates a rule that binds it, the implementation SHALL issue at least one diagnostic, unless that rule is marked as one that is not diagnosed.
:::
