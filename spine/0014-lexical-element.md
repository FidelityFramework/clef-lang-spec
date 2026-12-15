---
key: spine-0014
title: Spine 14: lexical elements
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-12:** the tree, with token, trivia and directive under lexical element. The rules, and a diagnostic with a name and no code, are still proposals.

This is the first set about the language itself. It says what source text is cut into, and nothing more: one tree of kinds, and the three rules that hold for all of them. Each kind gets its own set later (identifiers, keywords, literals, operators, comments, directives), and the offside rule comes after those.

A lexical element has one of three fates. It is kept, it is discarded, or it is acted on during lexical analysis and then gone.

Where each entry comes from:

- `lexical-analysis.md`, opening paragraph: source text becomes "a stream of tokens", and lexical analysis "always forms the longest possible lexical element". That is the root term and the first rule.
- The same chapter calls everything a token, including what it throws away: "Whitespace tokens ... are discarded". Here a token is only what is kept, which is the usual meaning. The chapter's own word for the discarded part, "trivia", is used for it (9 uses in 4 chapters).
- "All input files must be encoded as UTF-8" is a binding sentence with no requirement keyword. It becomes the third rule.

What the chapter does not have, noted and not resolved here:

- **Diagnostics.** The chapter has 569 lines, 48 grammar blocks and 4 requirement keywords, and names no diagnostic for a lexical error. `error-handling.md` sets aside `CCS0000` to `CCS0999` for "Lexer, offside indentation, and parser diagnostics" and lists two codes in it. The diagnostic below has a name and no code.
- **Punctuation.** There is no kind for it. The chapter counts `(`, `)`, `;` and the like as symbolic keywords, and this set follows it.
- **Whitespace is discarded, but where a token starts is not.** The offside rule reads the column of each token. That belongs to the set on lexical filtering.
- **One exception to discarding comments.** A documentation comment is read for documentation and for five tags. That belongs to the set on comments.

:::add{key=ch.lexical-structure kind=chapter category=Language catalog_slot=MainBody}
# Lexical Structure
How source text is cut into the pieces that the grammar is written in.
:::

:::add{key=sec.lexical.elements kind=section parent=ch.lexical-structure}
# Lexical elements
What source text is cut into.
:::

:::add{key=term.lexical-element kind=term parent=sec.lexical.elements forms="lexical element,lexical elements"}
# lexical element
A run of characters in source text that lexical analysis recognizes as one unit.
:::

:::add{key=term.lexical-element.token kind=term parent=term.lexical-element forms="token,tokens"}
# token
A lexical element that is kept. The grammar is written in tokens.
:::

:::add{key=term.lexical-element.token.identifier kind=term parent=term.lexical-element.token forms="identifier,identifiers"}
# identifier
A token that is a name.
:::

:::add{key=term.lexical-element.token.keyword kind=term parent=term.lexical-element.token after=term.lexical-element.token.identifier forms="keyword,keywords"}
# keyword
A token with a fixed spelling that the grammar uses for itself. It is a word, such as `let`, or a sequence of symbols, such as `->`.
:::

:::add{key=term.lexical-element.token.literal kind=term parent=term.lexical-element.token after=term.lexical-element.token.keyword forms="literal,literals"}
# literal
A token that writes a value out: a number, a character or a string.
:::

:::add{key=term.lexical-element.token.operator kind=term parent=term.lexical-element.token after=term.lexical-element.token.literal forms="operator,operators,symbolic operator"}
# operator
A token made of operator characters that is not a keyword.
:::

:::add{key=term.lexical-element.trivia kind=term parent=term.lexical-element after=term.lexical-element.token forms="trivia"}
# trivia
A lexical element that is discarded.
:::

:::add{key=term.lexical-element.trivia.whitespace kind=term parent=term.lexical-element.trivia forms="whitespace"}
# whitespace
Spaces and line ends.
:::

:::add{key=term.lexical-element.trivia.comment kind=term parent=term.lexical-element.trivia after=term.lexical-element.trivia.whitespace forms="comment,comments"}
# comment
Text for a reader, beginning with `//`.
:::

:::add{key=term.lexical-element.directive kind=term parent=term.lexical-element after=term.lexical-element.trivia forms="directive,directives,preprocessing directive"}
# directive
A line beginning with `#` that tells lexical analysis what to do: which text to keep, or which line number to report. It is acted on and not kept.
:::

:::add{key=diag.lexical.not-utf8 kind=diagnostic parent=sec.lexical.elements code=CLEF2004}
# source file is not UTF-8
A source file contains bytes that are not valid UTF-8.
:::

:::add{key=rule.lexical.source-is-utf8 kind=rule parent=sec.lexical.elements keyword=SHALL binds=term.party.program
       subject=term.file-kind.source raises=diag.lexical.not-utf8}
A [source][term.file-kind.source] file SHALL be encoded as UTF-8.
:::

:::add{key=rule.lexical.longest-match kind=rule parent=sec.lexical.elements keyword=SHALL binds=term.party.implementation
       subject=term.lexical-element}
Where more than one [lexical element][term.lexical-element] matches at a place in source text, the implementation SHALL form the longest.
:::

:::add{key=rule.lexical.trivia-is-discarded kind=rule parent=sec.lexical.elements keyword="SHALL NOT" binds=term.party.implementation
       subject=term.lexical-element.trivia outcome=term.lexical-element.token}
The implementation SHALL NOT keep [trivia][term.lexical-element.trivia] as a [token][term.lexical-element.token].
:::
