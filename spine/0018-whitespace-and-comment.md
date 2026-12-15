---
key: spine-0018
title: Spine 18: whitespace and comments
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-12:** comments are chosen by the order of preference, as an exception to longest match. The exception is recorded as a relation at the end of this file, so a query can list every exception to a rule. The other rules are still proposals.

The two kinds of trivia. This set comes before strings because a string can contain a line end, and the production for a line end belongs here.

No new term. The terms "whitespace" and "comment" are decided (`spine-0014`). The chapter also distinguishes an ordinary comment from a documentation comment, but the one rule that needs the difference (a documentation comment is read for five tags) depends on declarations, which are not defined yet. Those two terms arrive with that rule.

Where each entry comes from: `lexical-analysis.md`, "Whitespace", "Comments" and "Shebang"; `lexical-filtering.md` for tabs.

**The main finding: comments are not chosen by longest match.** The chapter opens by saying lexical analysis "always forms the longest possible lexical element". An ordinary line comment is `//` and then everything to the end of the line, so on any line that begins `//{` or `///{` it is the longest match, and a block comment could never start. The chapter's comment section in fact gives an order of preference: `///{`, then `////`, then `///`, then `//{`, then `//`. That order is entered as a rule, and it is an exception to `rule.lexical.longest-match`.

Changes of form:

- The chapter writes the documentation line comment as `"///" (not ("/" | "{"))` and the rest of the line. The notation here has no "not followed by", so it is `///` and then, optionally, one character that is neither `/` nor `{` and the rest of the line. Together with the order of preference this accepts the same text.
- A line end is written `[\n]`, since an escape is only written inside a set.

What the chapters leave open, noted and not resolved here:

- **Tabs.** The only statement is in `lexical-filtering.md`: "Tab characters cannot be used in F# files". It says F#, names no diagnostic, and does not say whether a tab may appear in a comment. The grammar agrees as far as it goes: whitespace is spaces only. The diagnostic below has a name and no code.
- **A block comment that is never closed.** The chapter says nothing.
- **What a comment may change.** The chapter has a long rule that edits to trivia do not change the meaning of a program, with conditions about indentation and digests. It needs the offside rule and the program hypergraph, and is not entered here.
- The block comment as a whole has no production, because nesting cannot be written with repetition alone. Its four delimiters have productions, and the nesting is a rule.

:::add{key=sec.lexical.trivia kind=section parent=ch.lexical-structure after=sec.lexical.elements}
# Whitespace and comments
What lexical analysis discards.
:::

:::add{key=gram.whitespace kind=grammar parent=sec.lexical.trivia}
whitespace := ' '+
:::

:::add{key=gram.newline kind=grammar parent=sec.lexical.trivia}
newline := [\n] | [\r] [\n]
:::

:::add{key=gram.whitespace-or-newline kind=grammar parent=sec.lexical.trivia subject=term.lexical-element.trivia.whitespace}
whitespace-or-newline := whitespace | newline
:::

:::add{key=gram.end-of-line-comment kind=grammar parent=sec.lexical.trivia subject=term.lexical-element.trivia.comment}
end-of-line-comment := '//' [^\n\r]*
:::

:::add{key=gram.doc-line-comment kind=grammar parent=sec.lexical.trivia subject=term.lexical-element.trivia.comment}
doc-line-comment := '///' ( [^/{\n\r] [^\n\r]* )?
:::

:::add{key=gram.block-comment-start kind=grammar parent=sec.lexical.trivia}
block-comment-start := '//{'
:::

:::add{key=gram.block-comment-end kind=grammar parent=sec.lexical.trivia}
block-comment-end := '}//'
:::

:::add{key=gram.doc-block-comment-start kind=grammar parent=sec.lexical.trivia}
doc-block-comment-start := '///{'
:::

:::add{key=gram.doc-block-comment-end kind=grammar parent=sec.lexical.trivia}
doc-block-comment-end := '}///'
:::

:::add{key=diag.lexical.tab-character kind=diagnostic parent=sec.lexical.trivia code=CLEF2009}
# tab character
A source file uses a tab character where whitespace is expected.
:::

:::add{key=rule.whitespace.no-tab kind=rule parent=sec.lexical.trivia keyword="SHALL NOT" binds=term.party.program
       subject=term.lexical-element.trivia.whitespace raises=diag.lexical.tab-character}
A program SHALL NOT use a tab character as [whitespace][term.lexical-element.trivia.whitespace].
:::

:::add{key=rule.comment.order-of-preference kind=rule parent=sec.lexical.trivia keyword=SHALL binds=term.party.implementation
       subject=term.lexical-element.trivia.comment}
Where source text outside a [literal][term.lexical-element.token.literal] begins with `//`, the implementation SHALL form the first of these that matches: [`doc-block-comment-start`][gram.doc-block-comment-start]; a line comment that begins `////`; [`doc-line-comment`][gram.doc-line-comment]; [`block-comment-start`][gram.block-comment-start]; [`end-of-line-comment`][gram.end-of-line-comment].
:::

:::add{key=rule.comment.block-nests kind=rule parent=sec.lexical.trivia keyword=SHALL binds=term.party.implementation
       subject=term.lexical-element.trivia.comment}
The implementation SHALL end a block [comment][term.lexical-element.trivia.comment] at the [`block-comment-end`][gram.block-comment-end] or [`doc-block-comment-end`][gram.doc-block-comment-end] that balances the delimiter that began it, counting each block comment that begins inside it.
:::

:::add{key=rule.comment.no-literal-inside kind=rule parent=sec.lexical.trivia keyword="SHALL NOT" binds=term.party.implementation
       subject=term.lexical-element.trivia.comment outcome=term.lexical-element.token.literal}
Inside a block [comment][term.lexical-element.trivia.comment], the implementation SHALL NOT form a [literal][term.lexical-element.token.literal].
:::

:::add{key=rule.comment.shebang kind=rule parent=sec.lexical.trivia keyword=SHALL binds=term.party.implementation
       subject=term.lexical-element.trivia.comment cond=term.file-kind.source}
Where the first line of a [source][term.file-kind.source] file begins with `#!`, the implementation SHALL treat that line as a [comment][term.lexical-element.trivia.comment].
:::

:::relate{from=rule.comment.order-of-preference kind=exception_to to=rule.lexical.longest-match}
:::
