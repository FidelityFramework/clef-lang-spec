---
key: spine-0022
title: Spine 22: the offside rule, mechanism only
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Changed 2026-12-14 with set 186, by decision:** `done` is dropped under Invariant 8 (the earlier 2026-12-12 decision keeping `done` and `$done` is superseded). The project owner's words: "Don’t see why we need this; drop it". `$done` is removed from `gram.inserted-token`; a loop body ends strictly when its offside context closes (set 41).

**Decided 2026-12-12, later:** Clef keeps `done` and has no `downto`. `$done` stays among the inserted tokens (it was taken out and put back the same day). When it is inserted is stated with the loop, in set 41.

**Decided 2026-12-12:** the mechanism and its six terms; and that what a keyword does to the stack is stated with that keyword's construct, not in a table here. The rules are still proposals.

The offside rule is how indentation takes the place of written delimiters. After lexical analysis, the tokens are read once more with their columns, and tokens with no text in the source are inserted where the indentation says a construct begins, continues or ends.

This set is the mechanism only: what is measured, what is kept on the stack, and when a token is inserted. It names one kind of context, the sequence block, because the mechanism cannot be stated without it. Every other kind belongs to a keyword (`let`, `if`, `match` and so on), and is not entered here.

**Why the rest is not entered.** `lexical-filtering.md` is 775 lines with no requirement keyword, written by example. More important, its tables are about another language's keywords. Checked against the keyword list in `spine-0016`:

- It gives a context or a balancing rule to `done`, `namespace`, `interface`, `class`, `sig`, `abstract`, `default`, `override` and `new`. `lexical-analysis.md` says these were removed from the grammar and are ordinary identifiers.
- It gives grammar rules for `try ... with` and `try ... finally`. `try` and `finally` are reserved and rejected.
- It speaks of "the lightweight syntax option" being enabled. No chapter says there is another option.
- It says "F#" 7 times.

So the tables cannot be converted as they stand. What a keyword does to the stack is better stated with that keyword, when its construct is specified, than in one table here.

Where each entry comes from: `lexical-filtering.md`, "Inserted Tokens", "Offside Lines", "The Pre-Parse Stack" and "Offside Tokens, Token Insertions, and Closing Contexts". Every rule below is a sentence of the chapter reworded with a requirement keyword; the chapter has none.

Names:

- **Offside context**, never "context" alone. "Context" is decided as the executable and contract contexts (`spine-0011`). The chapter uses the bare word 61 times for this other thing.
- **Sequence block** is the chapter's `SeqBlock`.
- **Inserted token** is the chapter's "hidden token". It is not a lexical element, because it has no text in the source.

What the chapter leaves open, noted and not resolved here:

- **"On or before the offside limit."** The chapter says a token on or before the limit closes contexts, and then that a token exactly on the line of a sequence block gets a separator and closes nothing. The rules below read "offside" as to the left of the limit.
- **"A warning or error is issued"** when a token is offside and nothing can be closed. The chapter's example shows `CCS0058` as a warning. The rule below is a prohibition, so under `spine-0004` it is an error.
- The permitted undentations are a list of cases by construct. The term is entered because the closing rule needs it; the cases are not.
- `$app` and `$tyapp` are inserted by a different rule, about a name directly followed by `(` or `<`. They are listed and have no rule here.

:::add{key=sec.lexical.offside kind=section parent=ch.lexical-structure after=sec.lexical.directives}
# The offside rule
How indentation takes the place of written delimiters.
:::

:::add{key=term.offside-line kind=term parent=sec.lexical.offside forms="offside line,offside lines"}
# offside line
A column that later tokens are measured against. A token sets it: for example, the first token after the `=` of a `let`.
:::

:::add{key=term.offside-context kind=term parent=sec.lexical.offside forms="offside context,offside contexts"}
# offside context
One entry on the stack that is kept while tokens are read for indentation. It has a kind and an [offside line][term.offside-line].
:::

:::add{key=term.offside-context.sequence-block kind=term parent=term.offside-context forms="sequence block,sequence blocks,SeqBlock"}
# sequence block
An offside context for a sequence of items that begin in the same column.
:::

:::add{key=term.offside-limit kind=term parent=sec.lexical.offside forms="offside limit"}
# offside limit
The rightmost [offside line][term.offside-line] among the [offside contexts][term.offside-context] on the stack.
:::

:::add{key=term.permitted-undentation kind=term parent=sec.lexical.offside forms="permitted undentation,permitted undentations"}
# permitted undentation
A stated case in which a token is to the left of the [offside limit][term.offside-limit] and no [offside context][term.offside-context] is closed.
:::

:::add{key=term.inserted-token kind=term parent=sec.lexical.offside forms="inserted token,inserted tokens,hidden token,hidden tokens"}
# inserted token
A [token][term.lexical-element.token] that is added while tokens are read for indentation. It has no text in the source.
:::

:::add{key=gram.inserted-token kind=grammar parent=sec.lexical.offside subject=term.inserted-token}
inserted-token := '$in' | '$begin' | '$end' | '$sep' | '$app' | '$tyapp'
:::

:::add{key=diag.CCS0058 kind=diagnostic parent=sec.lexical.offside code=CLEF2007}
# CCS0058
A token is to the left of the offside limit and no offside context can be closed.
:::

:::add{key=rule.offside.file-starts-a-block kind=rule parent=sec.lexical.offside keyword=SHALL binds=term.party.implementation
       subject=term.offside-context.sequence-block cond=term.file-kind.source}
At the start of a [source][term.file-kind.source] file the implementation SHALL push a [sequence block][term.offside-context.sequence-block] whose [offside line][term.offside-line] is the column of the first [token][term.lexical-element.token].
:::

:::add{key=rule.offside.line-pushes-context kind=rule parent=sec.lexical.offside keyword=SHALL binds=term.party.implementation
       subject=term.offside-line outcome=term.offside-context}
Where a token sets an [offside line][term.offside-line], the implementation SHALL push an [offside context][term.offside-context] with that line.
:::

:::add{key=rule.offside.left-of-limit-closes kind=rule parent=sec.lexical.offside keyword=SHALL binds=term.party.implementation
       subject=term.offside-limit outcome=term.offside-context}
Where a token is to the left of the [offside limit][term.offside-limit], the implementation SHALL close [offside contexts][term.offside-context], innermost first, until it is not, unless a [permitted undentation][term.permitted-undentation] applies.
:::

:::add{key=rule.offside.sequence-block.begin kind=rule parent=sec.lexical.offside keyword=SHALL binds=term.party.implementation
       subject=term.offside-context.sequence-block outcome=term.inserted-token}
Where a [sequence block][term.offside-context.sequence-block] is pushed, other than the one at the start of the file, the implementation SHALL insert `$begin`.
:::

:::add{key=rule.offside.sequence-block.separator kind=rule parent=sec.lexical.offside keyword=SHALL binds=term.party.implementation
       subject=term.offside-context.sequence-block outcome=term.inserted-token}
Where a token on the second or a later line of a [sequence block][term.offside-context.sequence-block] is exactly on its [offside line][term.offside-line], the implementation SHALL insert `$sep` before it.
:::

:::add{key=rule.offside.sequence-block.end kind=rule parent=sec.lexical.offside keyword=SHALL binds=term.party.implementation
       subject=term.offside-context.sequence-block outcome=term.inserted-token}
Where a [sequence block][term.offside-context.sequence-block] is closed, other than the one at the start of the file, the implementation SHALL insert `$end`.
:::

:::add{key=rule.offside.nothing-to-close kind=rule parent=sec.lexical.offside keyword="SHALL NOT" binds=term.party.program
       subject=term.offside-limit raises=diag.CCS0058}
A program SHALL NOT place a token to the left of the [offside limit][term.offside-limit] where no [offside context][term.offside-context] can be closed.
:::
