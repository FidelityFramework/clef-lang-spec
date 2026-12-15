---
key: spine-0017
title: Spine 17: numeric literals
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-12:** integer literal and float literal as the two kinds of numeric literal. The rules are still proposals.

Literals are taken in two sets. This one is numbers, which the chapter states cleanly. Characters and strings come next; that part of the chapter uses several helpers it never defines.

This set says how a number is written. It does not say what the number means. The chapter does: a literal is of kind `int` or `float`, at the dimensionless measure, with a range of exactly its own value, and its width is worked out later and never written. Kinds, measures and ranges are not defined yet, so that sentence waits for the set on types.

Two kinds of numeric literal:

- An **integer literal** has no fraction and no exponent. It can be written in decimal, hexadecimal, octal or binary.
- A **float literal** has a fraction, an exponent, or both. It is written in decimal only.

"Float" follows the chapter's nonterminal `float-literal` and the kind `float`. The kind is the real numbers, and the representation chosen for it need not be floating point.

Where each entry comes from: `lexical-analysis.md`, "Numeric Literals" and the three subsections after it; `error-handling.md` for `CCS8018`.

Changes of form, with the same strings accepted:

- The chapter defines `digit` and `digit-char`, both as `[0-9]`. One is kept: `digit-char`, from `spine-0015`.
- The chapter writes `int := digit+ | int _ int`, which defines an integer in terms of itself on both sides. Here it is groups of digits with single underscores between them.

What the chapter leaves open, noted and not resolved here:

- **A suffix is an error and a warning.** `5u` is `CCS8018`, an error, in this chapter, in `ntu-types.md` and in the table of `error-handling.md`. The next row of that table, `CCS8019`, lists "a width suffix on a literal (`0L`, `5u`, `1.0f`)" as a warning. The rule below follows the three.
- **Which suffixes.** This chapter lists 24. `error-handling.md` says "every width suffix, `I`, and any suffix the language does not have". The language has none, so the rule says any.
- **A minus sign directly before a number** is joined to it in some places and not in others, depending on what comes before. That needs the precedence of expressions and is not entered here. *Entered with set 102, by decision.*

:::add{key=sec.lexical.numeric-literals kind=section parent=ch.lexical-structure after=sec.lexical.keywords}
# Numeric literals
How a number is written.
:::

:::add{key=term.lexical-element.token.literal.numeric kind=term parent=term.lexical-element.token.literal forms="numeric literal,numeric literals"}
# numeric literal
A literal that writes a number.
:::

:::add{key=term.lexical-element.token.literal.numeric.integer kind=term parent=term.lexical-element.token.literal.numeric forms="integer literal,integer literals"}
# integer literal
A numeric literal with no fraction and no exponent, written in decimal, hexadecimal, octal or binary.
:::

:::add{key=term.lexical-element.token.literal.numeric.float kind=term parent=term.lexical-element.token.literal.numeric after=term.lexical-element.token.literal.numeric.integer forms="float literal,float literals,floating-point literal"}
# float literal
A numeric literal with a fraction, an exponent or both, written in decimal.
:::

:::add{key=gram.hexdigit kind=grammar parent=sec.lexical.numeric-literals}
hexdigit := digit-char | [A-F] | [a-f]
:::

:::add{key=gram.octaldigit kind=grammar parent=sec.lexical.numeric-literals}
octaldigit := [0-7]
:::

:::add{key=gram.bitdigit kind=grammar parent=sec.lexical.numeric-literals}
bitdigit := [0-1]
:::

:::add{key=gram.int kind=grammar parent=sec.lexical.numeric-literals}
int := digit-char+ ( '_' digit-char+ )*
:::

:::add{key=gram.hexint kind=grammar parent=sec.lexical.numeric-literals}
hexint := hexdigit+ ( '_' hexdigit+ )*
:::

:::add{key=gram.octalint kind=grammar parent=sec.lexical.numeric-literals}
octalint := octaldigit+ ( '_' octaldigit+ )*
:::

:::add{key=gram.bitint kind=grammar parent=sec.lexical.numeric-literals}
bitint := bitdigit+ ( '_' bitdigit+ )*
:::

:::add{key=gram.xint kind=grammar parent=sec.lexical.numeric-literals}
xint := '0' [xX] hexint | '0' [oO] octalint | '0' [bB] bitint
:::

:::add{key=gram.int-literal kind=grammar parent=sec.lexical.numeric-literals subject=term.lexical-element.token.literal.numeric.integer}
int-literal := int | xint
:::

:::add{key=gram.float-literal kind=grammar parent=sec.lexical.numeric-literals subject=term.lexical-element.token.literal.numeric.float}
float-literal := int '.' int? | int ( '.' int? )? [eE] [+-]? int
:::

:::add{key=gram.reserved-literal-format kind=grammar parent=sec.lexical.numeric-literals}
reserved-literal-format := ( int-literal | float-literal ) ident-char+
:::

:::add{key=diag.CCS8018 kind=diagnostic parent=sec.lexical.numeric-literals code=CLEF2006}
# CCS8018
A numeric literal has a suffix.
:::

:::add{key=rule.literal.numeric.no-suffix kind=rule parent=sec.lexical.numeric-literals keyword="SHALL NOT" binds=term.party.program
       subject=term.lexical-element.token.literal.numeric raises=diag.CCS8018}
A program SHALL NOT contain text that matches [`reserved-literal-format`][gram.reserved-literal-format]: a [numeric literal][term.lexical-element.token.literal.numeric] with identifier characters directly after it.
:::

:::add{key=rule.literal.numeric.integer-before-range kind=rule parent=sec.lexical.numeric-literals keyword=SHALL binds=term.party.implementation
       subject=term.lexical-element.token.literal.numeric.integer outcome=term.lexical-element.token.keyword.symbolic}
Where [`int`][gram.int] is directly followed by `..`, the implementation SHALL form an [integer literal][term.lexical-element.token.literal.numeric.integer] and then the [symbolic keyword][term.lexical-element.token.keyword.symbolic] `..`.
:::

:::relate{from=rule.literal.numeric.integer-before-range kind=exception_to to=rule.lexical.longest-match}
:::
