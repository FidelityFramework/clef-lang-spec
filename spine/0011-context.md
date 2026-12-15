---
key: spine-0011
title: Spine 11: the context a construct appears in
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-12:** the context tree and the name "context". The worked example is still a proposal.

Taken up at the project owner's suggestion ("you can only use a `prove let` declaration within a require/ensure"). A context says what kind of code a construct sits in, by whether that code can execute. It is a tree, so a rule can name every contract context at once or only one of the two.

Where each entry comes from:

- `erasable-contracts.md` §2 items 7 and 8 tell the cases apart with `ST_IN_CONTRACT`: 0 for what the chapter calls "runtime code", 1 for an erased contract, 2 for the predicate of a `check`. The chapter writes rules against "`>= 1`" and against "`= 1`"; those are the branch and a leaf here.
- The name of the set. The chapters use "scope" 209 times, almost always for name visibility (lexical scope, in scope, enclosing scope, module scope). Verification languages call this a context: Dafny has a "ghost context" and a "compiled context". So the set is "context", and "scope" keeps its visibility meaning.
- The name of the first member. The chapter says "runtime code". "Run time" is now a phase (`spine-0008`), so the member is "executable context".
- The chapters use "erased" 49 times and "ghost" once, so the member for a contract that never executes is "erased context", not "ghost context".

The two constructs, the diagnostic and the three rules at the end are one worked example, not an import of the chapter. They show what the project owner's sentence looks like as rules.

Not in this set: where in a file a construct may be written (module level, function preamble, loop preamble, type declaration, signature). The chapter's keyword table calls that "Placement". It is a different question and a set of its own, not yet drafted.

:::add{key=ch.erasable-contracts kind=chapter category=Representation catalog_slot=MainBody}
# Erasable Contracts and Proof Obligations
Contract keywords, what they require, and what they leave in the artifact.
:::

:::add{key=sec.contracts.contexts kind=section parent=ch.erasable-contracts}
# Contexts
The kinds of code a construct can appear in, told apart by whether the code can execute.
:::

:::add{key=term.context kind=term parent=sec.contracts.contexts forms="context,contexts"}
# context
The kind of code a construct appears in, by whether that code can execute.
:::

:::add{key=term.context.executable kind=term parent=term.context forms="executable context,runtime code"}
# executable context
Code that executes in the artifact. Everything outside a contract clause.
:::

:::add{key=term.context.contract kind=term parent=term.context after=term.context.executable forms="contract context,inside a contract"}
# contract context
The inside of a contract clause.
:::

:::add{key=term.context.contract.erased kind=term parent=term.context.contract forms="erased context,erased contract"}
# erased context
The inside of a `require`, `ensure`, `prove`, `invariant` or `decreases` clause. Nothing in it executes.
:::

:::add{key=term.context.contract.check-predicate kind=term parent=term.context.contract after=term.context.contract.erased forms="check predicate"}
# check predicate
The predicate of a `check`. It executes only where its [guard][term.guard] is [retained][term.guard.retained].
:::

:::add{key=kw.require-let kind=construct parent=ch.erasable-contracts}
# require let
A helper value or function that exists only for contracts.
:::

:::add{key=kw.prove-let kind=construct parent=ch.erasable-contracts}
# prove let
A helper value or function that exists only for erased contracts.
:::

:::add{key=diag.CCS8485 kind=diagnostic parent=ch.erasable-contracts code=CLEF5001}
# CCS8485
A name that exists only for contracts is used in a context that does not permit it.
:::

:::add{key=rule.require-let.not-in-executable kind=rule parent=kw.require-let keyword="SHALL NOT" binds=term.party.program
       subject=kw.require-let cond=term.context.executable raises=diag.CCS8485}
A name bound by `require let` SHALL NOT be used in an [executable context][term.context.executable].
:::

:::add{key=rule.prove-let.not-in-executable kind=rule parent=kw.prove-let keyword="SHALL NOT" binds=term.party.program
       subject=kw.prove-let cond=term.context.executable raises=diag.CCS8485}
A name bound by `prove let` SHALL NOT be used in an [executable context][term.context.executable].
:::

:::add{key=rule.prove-let.not-in-check-predicate kind=rule parent=kw.prove-let keyword="SHALL NOT" binds=term.party.program
       subject=kw.prove-let cond=term.context.contract.check-predicate raises=diag.CCS8485}
A name bound by `prove let` SHALL NOT be used in a [check predicate][term.context.contract.check-predicate].
:::
