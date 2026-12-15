---
key: spine-0019
title: Spine 19: character and string literals
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Changed 2026-12-13 with set 85, by decision:** an octet literal may write 128 to 255, by a trigraph only. `rule.literal.octet.at-most-127` now leaves a trigraph out, and `gram.octetchar` takes a trigraph, which it did not.

**Decided 2026-12-12:** the three kinds of literal, and the three calls marked 1 to 3 below. The rules, and a diagnostic with a name and no code, are still proposals.

Three more kinds of literal, beside the numeric one:

- A **character literal** writes one character, between apostrophes: `'a'`.
- A **string literal** writes text, between quotation marks. It has three forms, each with its own production: plain `"..."`, verbatim `@"..."`, and triple-quoted `"""..."""`.
- An **octet literal** is a character or string literal followed by `B`: `'a'B`, `"abc"B`. It writes numbers from 0 to 255 instead of text.

The three forms of string have no terms of their own. No rule here needs to tell them apart; the productions do.

Where each entry comes from: `lexical-analysis.md`, "Strings and Characters". This is the weakest part of the chapter, and three things in it had to be settled to write anything. Each is marked.

**1. The production for a triple-quoted string refuses the chapter's own example.** The chapter writes it as `"""`, then any number of `simple-or-escape-char`, then `"""`. A `simple-or-escape-char` cannot be a quotation mark or a line end. The example directly below it is an XML document with both. The prose says the content "is interpreted verbatim". The production here follows the prose: anything up to the first `"""`.

**2. `simple-string-char` is used and never defined.** The chapter defines `simple-char-char` (for a character literal) and uses `simple-string-char` in two productions. Here it is the same set with the apostrophe allowed, since an apostrophe needs no escape inside a string.

**3. `string-elem` is defined and never used.** It describes a backslash at the end of a line. The production for a string does not mention it; the prose describes the effect. Here the production is left out and the effect is a rule.

Notation: a backslash inside quotes is itself, `'\'`. Inside a set it begins an escape, so a backslash in a set is written `\\`.

What the chapter leaves open, noted and not resolved here:

- **Interpolated strings** (`$"..."`) are not entered. Their four productions use `interp-string-char` and `interp-triple-char`, which the chapter never defines, and their holes contain expressions. *Taken up by sets 79 and 182.*
- **A string that is never closed.** The chapter says nothing, and names no diagnostic.
- **UTF-16.** Strings are UTF-8, but the prose gives a character's "Unicode UTF-16 value" and limits octet literals by "UTF-16 encodings greater than 127". The rule below says "above 127", which is the same set of characters.
- **A character literal cannot write a character above `￿` as an escape.** `char-char` has the four-digit form and not the eight-digit one.
- **Three decimal digits after a backslash** (`\067`) write the character with that number. The chapter does not say what `\999` is.
- What a literal denotes (its type and its value) belongs to the set on types.

:::add{key=sec.lexical.text-literals kind=section parent=ch.lexical-structure after=sec.lexical.numeric-literals}
# Character and string literals
How a character, a piece of text and a sequence of octets are written.
:::

:::add{key=term.lexical-element.token.literal.character kind=term parent=term.lexical-element.token.literal after=term.lexical-element.token.literal.numeric forms="character literal,character literals"}
# character literal
A literal that writes one character, between apostrophes.
:::

:::add{key=term.lexical-element.token.literal.string kind=term parent=term.lexical-element.token.literal after=term.lexical-element.token.literal.character forms="string literal,string literals"}
# string literal
A literal that writes text, between quotation marks.
:::

:::add{key=term.lexical-element.token.literal.octet kind=term parent=term.lexical-element.token.literal after=term.lexical-element.token.literal.string forms="octet literal,octet literals"}
# octet literal
A character or string literal followed by `B`. It writes numbers from 0 to 255 instead of text.
:::

:::add{key=gram.escape-char kind=grammar parent=sec.lexical.text-literals}
escape-char := '\' ["\\'ntbrafv]
:::

:::add{key=gram.non-escape-chars kind=grammar parent=sec.lexical.text-literals}
non-escape-chars := '\' [^"\\'ntbrafv]
:::

:::add{key=gram.simple-char-char kind=grammar parent=sec.lexical.text-literals}
simple-char-char := [^\n\t\r\b\a\f\v'\\"]
:::

:::add{key=gram.simple-string-char kind=grammar parent=sec.lexical.text-literals}
simple-string-char := [^\n\t\r\b\a\f\v\\"]
:::

:::add{key=gram.unicodegraph-short kind=grammar parent=sec.lexical.text-literals}
unicodegraph-short := '\' 'u' hexdigit hexdigit hexdigit hexdigit
:::

:::add{key=gram.unicodegraph-long kind=grammar parent=sec.lexical.text-literals}
unicodegraph-long := '\' 'U' hexdigit hexdigit hexdigit hexdigit hexdigit hexdigit hexdigit hexdigit
:::

:::add{key=gram.trigraph kind=grammar parent=sec.lexical.text-literals}
trigraph := '\' digit-char digit-char digit-char
:::

:::add{key=gram.char-char kind=grammar parent=sec.lexical.text-literals}
char-char := simple-char-char | escape-char | trigraph | unicodegraph-short
:::

:::add{key=gram.string-char kind=grammar parent=sec.lexical.text-literals}
string-char := simple-string-char | escape-char | non-escape-chars | trigraph | unicodegraph-short | unicodegraph-long | newline
:::

:::add{key=gram.char kind=grammar parent=sec.lexical.text-literals subject=term.lexical-element.token.literal.character}
char := "'" char-char "'"
:::

:::add{key=gram.string kind=grammar parent=sec.lexical.text-literals subject=term.lexical-element.token.literal.string}
string := '"' string-char* '"'
:::

:::add{key=gram.verbatim-string-char kind=grammar parent=sec.lexical.text-literals}
verbatim-string-char := simple-string-char | non-escape-chars | newline | '\' | '""'
:::

:::add{key=gram.verbatim-string kind=grammar parent=sec.lexical.text-literals subject=term.lexical-element.token.literal.string}
verbatim-string := '@"' verbatim-string-char* '"'
:::

:::add{key=gram.triple-quoted-string kind=grammar parent=sec.lexical.text-literals subject=term.lexical-element.token.literal.string}
triple-quoted-string := '"""' ( '"'? '"'? [^"] )* '"""'
:::

:::add{key=gram.simple-char kind=grammar parent=sec.lexical.text-literals}
simple-char := [^\n\r\t\b'\\"]
:::

:::add{key=gram.simple-or-escape-char kind=grammar parent=sec.lexical.text-literals}
simple-or-escape-char := escape-char | simple-char
:::

:::add{key=gram.octetchar kind=grammar parent=sec.lexical.text-literals subject=term.lexical-element.token.literal.octet}
octetchar := "'" (simple-or-escape-char | trigraph) "'B"
:::

:::add{key=gram.octetarray kind=grammar parent=sec.lexical.text-literals subject=term.lexical-element.token.literal.octet}
octetarray := '"' string-char* '"B'
:::

:::add{key=gram.verbatim-octetarray kind=grammar parent=sec.lexical.text-literals subject=term.lexical-element.token.literal.octet}
verbatim-octetarray := '@"' verbatim-string-char* '"B'
:::

:::add{key=diag.lexical.octet-above-127 kind=diagnostic parent=sec.lexical.text-literals code=CLEF2008}
# character above 127 in an octet literal
An octet literal contains a character that does not fit in one octet.
:::

:::add{key=rule.literal.octet.at-most-127 kind=rule parent=sec.lexical.text-literals keyword="SHALL NOT" binds=term.party.program
       subject=term.lexical-element.token.literal.octet raises=diag.lexical.octet-above-127}
An [octet literal][term.lexical-element.token.literal.octet] SHALL NOT contain a character above 127, other than one written as a trigraph.
:::

:::add{key=rule.literal.string.line-continuation kind=rule parent=sec.lexical.text-literals keyword="SHALL NOT" binds=term.party.implementation
       subject=term.lexical-element.token.literal.string}
Where a line inside a [`string`][gram.string] ends with `\`, the implementation SHALL NOT include in the text that line end or the [whitespace][term.lexical-element.trivia.whitespace] that begins the next line.
:::
