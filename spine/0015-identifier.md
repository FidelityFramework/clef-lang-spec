---
key: spine-0015
title: Spine 15: identifiers
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-12:** how a production is written, and that a production names the term it gives the form of.

This is the first set that is grammar. It has ten productions and no rule: the identifier section of `lexical-analysis.md` contains no requirement, only the shape of an identifier. What is proposed here is less the content than how a production is written and how it is tied to a term.

**How a production is written.** One production per entry, keyed `gram.` plus its nonterminal, as the structure draft already has it (`name := right-hand side`, terminals in quotes, `?` for optional). Added for lexical grammar, all from ordinary regular-expression notation:

| Written | Means |
|---|---|
| `a \| b` | either |
| `a*`, `a+`, `a?` | zero or more, one or more, optional |
| `( ... )` | grouping |
| `[0-9]`, `[^x]` | one character in the set, or not in it |
| `\p{Lu}` | one character of that Unicode general category |

The chapter writes `regexp` or `token` in front of each production and `'\Lu'` for a category. Here a production is the form of a token when it names the term it gives the form of (`subject=`), and a helper otherwise.

**Two checks come with it**, and both run: the key of a production is `gram.` plus its nonterminal, and every nonterminal on the right has a production, in this change set or an earlier one.

Where each entry comes from: `lexical-analysis.md`, "Identifiers and Keywords", productions unchanged in content. One name is mine: the chapter writes the double-backtick form inline, and here it is `quoted-ident` so it can be referred to.

What the chapter leaves open, noted and not resolved here:

- For which characters are in each Unicode class the chapter says "See the C# specification". The usual source is the Unicode Standard's general categories. The same sentence lists `\Li`, which is not a category; the grammar above it says `\Ll`.
- Some characters are not allowed in the name of a type, a union case or a module, even inside double backticks. That rule needs those three things defined first.
- The chapter does not say whether a quoted identifier and a plain one with the same text are the same name.
- Which identifier text is a keyword belongs to the next set.

:::add{key=sec.lexical.identifiers kind=section parent=ch.lexical-structure after=sec.lexical.elements}
# Identifiers
The form of a name.
:::

:::add{key=gram.digit-char kind=grammar parent=sec.lexical.identifiers}
digit-char := [0-9]
:::

:::add{key=gram.letter-char kind=grammar parent=sec.lexical.identifiers}
letter-char := \p{Lu} | \p{Ll} | \p{Lt} | \p{Lm} | \p{Lo} | \p{Nl}
:::

:::add{key=gram.connecting-char kind=grammar parent=sec.lexical.identifiers}
connecting-char := \p{Pc}
:::

:::add{key=gram.combining-char kind=grammar parent=sec.lexical.identifiers}
combining-char := \p{Mn} | \p{Mc}
:::

:::add{key=gram.formatting-char kind=grammar parent=sec.lexical.identifiers}
formatting-char := \p{Cf}
:::

:::add{key=gram.ident-start-char kind=grammar parent=sec.lexical.identifiers}
ident-start-char := letter-char | '_'
:::

:::add{key=gram.ident-char kind=grammar parent=sec.lexical.identifiers}
ident-char := letter-char | digit-char | connecting-char | combining-char | formatting-char | "'" | '_'
:::

:::add{key=gram.ident-text kind=grammar parent=sec.lexical.identifiers}
ident-text := ident-start-char ident-char*
:::

:::add{key=gram.quoted-ident kind=grammar parent=sec.lexical.identifiers}
quoted-ident := '``' ( [^`\n\r\t] | '`' [^`\n\r\t] )+ '``'
:::

:::add{key=gram.ident kind=grammar parent=sec.lexical.identifiers subject=term.lexical-element.token.identifier}
ident := ident-text | quoted-ident
:::
