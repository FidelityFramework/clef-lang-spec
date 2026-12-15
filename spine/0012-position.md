---
key: spine-0012
title: Spine 12: the position a construct is written in
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-12:** the position set, the word "position", and stating allowed positions as `MAY` rules with one closing rule. The worked example is still a proposal.

A position says where in a source file a construct is written. It is a different question from the context (`spine-0011`): a context is about whether the surrounding code executes; a position is about the surrounding syntax.

Where each entry comes from:

- `erasable-contracts.md` §1 has a column, headed "Placement", that lists these for each contract keyword: function or `val` preamble, loop preamble, module level, type declaration, expression. §2 item 8 lists "module, preamble, loop, or local scope".
- Other chapters already say "position" for the same idea: "expression position" (9 uses), "type position" (6), "pattern position", "argument position", "parameter position". `closed-set-type-constraints.md` also has a "value-type position" with six named kinds (parameter, return, array element, record field, union payload, type argument); that finer level is not drafted here.
- "Module level" and "top level" are used 70 times between them in 17 chapters for the same thing. "Top level" is kept as a search form.

Why "position" and not "placement": outside the contracts chapter, the chapters use "placement" for where a value is stored (arena placement, storage placement, static placement, actor placement). "Position" is the word they already use for syntax.

How a rule says where a construct is allowed. A construct often has more than one allowed position, so one `SHALL` per position would contradict itself. Instead:

- one `MAY` rule for each position a construct is allowed in, with the position as its outcome;
- one closing rule: a construct SHALL NOT appear in a position that no rule permits for it.

A table of constructs against positions then draws itself from the `MAY` rules. The chapter already words it this way in places ("`val` declarations MAY carry indented trailing `require` and `ensure` clauses").

The two constructs, the diagnostic and the five rules at the end are one worked example, not an import of the chapter.

:::add{key=sec.structure.positions kind=section parent=ch.program-structure after=sec.structure.phases}
# Positions
Where in a source file a construct is written.
:::

:::add{key=term.position kind=term parent=sec.structure.positions forms="position,positions"}
# position
Where in a [source file][term.file-kind.source] a construct is written, by the syntax that surrounds it.
:::

:::add{key=term.position.module-level kind=term parent=term.position forms="module level,module-level,top level,top-level"}
# module level
Directly inside a module, outside every declaration body.
:::

:::add{key=term.position.signature kind=term parent=term.position after=term.position.module-level forms="signature position"}
# signature
Inside `signature ... end`, or on a `val` declaration that has no body.
:::

:::add{key=term.position.type-declaration kind=term parent=term.position after=term.position.signature forms="type declaration"}
# type declaration
The clauses that follow the fields or cases of a record or union declaration.
:::

:::add{key=term.position.preamble kind=term parent=term.position after=term.position.type-declaration forms="preamble"}
# preamble
The leading clauses of a body, before its first executable expression.
:::

:::add{key=term.position.preamble.function kind=term parent=term.position.preamble forms="function preamble,function contract preamble"}
# function preamble
The preamble of the body of a `let`-bound function.
:::

:::add{key=term.position.preamble.loop kind=term parent=term.position.preamble after=term.position.preamble.function forms="loop preamble,loop body preamble"}
# loop preamble
The preamble of a loop body: the clauses immediately after `do`.
:::

:::add{key=term.position.expression kind=term parent=term.position after=term.position.preamble forms="expression position"}
# expression position
Anywhere an expression can be written inside a body, after the preamble.
:::

:::add{key=term.position.pattern kind=term parent=term.position after=term.position.expression forms="pattern position"}
# pattern position
Anywhere a pattern can be written.
:::

:::add{key=term.position.type kind=term parent=term.position after=term.position.pattern forms="type position,type-expression position"}
# type position
Anywhere a type can be written.
:::

:::add{key=kw.require kind=construct parent=ch.erasable-contracts}
# require
States what a caller has to establish before a call.
:::

:::add{key=kw.invariant kind=construct parent=ch.erasable-contracts}
# invariant
States what holds at every step of a loop, or for every value of a type.
:::

:::add{key=diag.CCS8484 kind=diagnostic parent=ch.erasable-contracts code=CLEF5002}
# CCS8484
A contract clause is written in a position that does not permit it.
:::

:::add{key=rule.require.in-function-preamble kind=rule parent=kw.require keyword=MAY binds=term.party.program
       subject=kw.require outcome=term.position.preamble.function}
A `require` clause MAY appear in a [function preamble][term.position.preamble.function].
:::

:::add{key=rule.require.at-module-level kind=rule parent=kw.require keyword=MAY binds=term.party.program
       subject=kw.require outcome=term.position.module-level}
A named `require` predicate MAY be defined at [module level][term.position.module-level].
:::

:::add{key=rule.invariant.in-loop-preamble kind=rule parent=kw.invariant keyword=MAY binds=term.party.program
       subject=kw.invariant outcome=term.position.preamble.loop}
An `invariant` clause MAY appear in a [loop preamble][term.position.preamble.loop].
:::

:::add{key=rule.invariant.in-type-declaration kind=rule parent=kw.invariant keyword=MAY binds=term.party.program
       subject=kw.invariant outcome=term.position.type-declaration}
An `invariant` clause MAY appear in a [type declaration][term.position.type-declaration].
:::

:::add{key=rule.contracts.position-permitted kind=rule parent=ch.erasable-contracts keyword="SHALL NOT" binds=term.party.program
       subject=term.position raises=diag.CCS8484}
A contract clause SHALL NOT appear in a [position][term.position] that no rule permits for it.
:::
