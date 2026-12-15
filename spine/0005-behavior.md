---
key: spine-0005
title: Spine 5: classes of behavior
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-12:** the four classes, with "open" grouping the last three. The rules are still proposals.

A behavior class answers one question: when the specification describes something a program does, how much freedom does the implementation have in the outcome? The three open classes are those of `behavior-classification.md` §1, which are the usual ones for a language standard. The tree adds one level so that "every behavior has exactly one class" can be said: a behavior is either defined or left open, and an open one is one of the three.

Where each entry comes from:

- `behavior-classification.md` §1 to §4 for the three open classes, almost word for word. "Open" is that chapter's own word: "which behavior it leaves open and how it labels it".
- "Defined" is used in the chapters without a definition: "defined behavior" and "well-defined" appear 25 times in 8 chapters.
- The five rules are §6 items 1 to 4 of that chapter, split so that each rule has one keyword and binds one party.

Counts in the chapters: "implementation-defined" 29 uses in 7 chapters, "unspecified" 14 in 4, "undefined behavior" 14 in 4.

Spelling: the chapters write "behavior" and the keys follow them. The RFC draft and some other spine files write "behaviour"; both are search forms.

Not carried over, and why:

- (Carried over. The `no_diag` mark with a required reason was decided 2026-12-12.) §3 says "a program SHALL NOT rely on" unspecified behavior. That rule binds the program and no diagnostic can be named for it. `conformance.md` §8 allows a rule to be marked as one the implementation need not diagnose. The proposed mark is `no_diag="reason"` on the rule, and `rule.behavior.unspecified.not-relied-on` below is the first rule to carry it.
- §6 item 5 (representation edges and conversions) is about numbers, not about classifying behavior. It belongs with numeric selection.

:::add{key=sec.conformance.behavior kind=section parent=ch.conformance after=sec.conformance.diagnostics}
# Classes of behavior
How far this specification fixes what a program does.
:::

:::add{key=term.behavior kind=term parent=sec.conformance.behavior forms="behavior class,behavior classes,behaviour class,behaviour classes"}
# behavior class
How much freedom an [implementation][term.party.implementation] has in the outcome of something a [program][term.party.program] does.
:::

:::add{key=term.behavior.defined kind=term parent=term.behavior forms="defined behavior,defined behaviour,well-defined"}
# defined
This specification fixes a single outcome.
:::

:::add{key=term.behavior.open kind=term parent=term.behavior after=term.behavior.defined forms="open behavior,open behaviour"}
# open
This specification does not fix a single outcome.
:::

:::add{key=term.behavior.open.implementation-defined kind=term parent=term.behavior.open forms="implementation-defined,implementation defined"}
# implementation-defined
The outcome can differ between implementations or targets, and each [implementation][term.party.implementation] documents its choice. A program can rely on it, and is then portable only to implementations that document the same choice.
:::

:::add{key=term.behavior.open.unspecified kind=term parent=term.behavior.open after=term.behavior.open.implementation-defined forms="unspecified"}
# unspecified
The outcome is one of a stated set, and which one is not fixed and not documented. A program cannot rely on it.
:::

:::add{key=term.behavior.open.undefined kind=term parent=term.behavior.open after=term.behavior.open.unspecified forms="undefined behavior,undefined behaviour"}
# undefined
This specification places no requirement on the outcome. A program that reaches it has no defined meaning.
:::

:::add{key=rule.behavior.open-is-classified kind=rule parent=sec.conformance.behavior keyword=SHALL binds=term.party.specification
       subject=term.behavior.open}
Where this specification leaves a behavior [open][term.behavior.open], it SHALL say there which of the three open classes the behavior has.
:::

:::add{key=rule.behavior.implementation-defined.documented kind=rule parent=sec.conformance.behavior keyword=SHALL binds=term.party.implementation
       subject=term.behavior.open.implementation-defined}
The implementation SHALL document its choice for each [implementation-defined][term.behavior.open.implementation-defined] behavior.
:::

:::add{key=rule.behavior.unspecified.no-wrong-result kind=rule parent=sec.conformance.behavior keyword="SHALL NOT" binds=term.party.implementation
       subject=term.behavior.open.unspecified}
The implementation SHALL NOT produce a wrong result where a [diagnostic][term.diagnostic] is required, on the ground that the behavior is [unspecified][term.behavior.open.unspecified].
:::

:::add{key=rule.behavior.unspecified.not-relied-on kind=rule parent=sec.conformance.behavior keyword="SHALL NOT" binds=term.party.program
       subject=term.behavior.open.unspecified no_diag="every permitted outcome is equivalent, so nothing a program does can show which was chosen"}
A [program][term.party.program] SHALL NOT rely on an [unspecified][term.behavior.open.unspecified] behavior.
:::

:::add{key=rule.behavior.undefined.named kind=rule parent=sec.conformance.behavior keyword=SHALL binds=term.party.specification
       subject=term.behavior.open.undefined}
This specification SHALL name each [undefined][term.behavior.open.undefined] behavior at the point where it arises.
:::

:::add{key=rule.behavior.undefined.diagnosed kind=rule parent=sec.conformance.behavior keyword=SHALL binds=term.party.implementation
       subject=term.behavior.open.undefined}
The implementation SHALL diagnose a condition, within the meaning this specification gives a program, that would otherwise lead to [undefined][term.behavior.open.undefined] behavior.
:::
