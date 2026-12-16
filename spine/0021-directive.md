---
key: spine-0021
title: Spine 21: directives
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-12:** the two kinds of directive, and the term "compilation symbol". The rules, and a diagnostic with a name and no code, are still proposals.

A directive is a `#` line that tells lexical analysis what to do (`spine-0014`). There are two kinds:

- A **conditional directive** (`#if`, `#else`, `#endif`) chooses which text is kept.
- A **line directive** (`#line`) changes the file name and line number that are reported for the lines after it.

One more term arrives with the rule that needs it: a **compilation symbol** is a name that is either defined or not defined for one compilation. It is what `#if` tests.

Where each entry comes from: `lexical-analysis.md`, "Conditional Compilation" and "Line Directives".

Changes of form, and one name that is mine:

- The chapter defines "and" and "or" conditions in terms of themselves on both sides. Here they are written as repetition, accepting the same text.
- **`if-expression-text` is used and never defined.** It is the text after `#if`, which is then read as a condition. Here it is the rest of the line.
- The chapter gives six forms of line directive, each written with spaces between its parts. Here they are one production, with whitespace where the chapter shows a space.

What the chapter leaves open, noted and not resolved here:

- **How a symbol becomes defined.** The chapter says "command line options such as `--define`", and nothing else. No setting is entered for it. *Settled 2026-12-15 by set 221 (`[compilation] defines`, `[compilation] known_defines`, `--define`, and built-ins `FIDELITY` / `COMPILED`).*
- **A `#if` with no `#endif`**, or an `#else` with no `#if`. The chapter says nothing, and names no diagnostic. *Settled 2026-12-15 by set 221 (`diag.lexical.directive-unbalanced`).*
- **Whitespace inside a condition.** The grammar has none; the examples have. *Settled 2026-12-15 by set 221 (`rule.directive.conditional.eval`).*
- **What else may be on the line.** The chapter allows whitespace before the `#`, and whitespace and one line comment after a conditional directive. It does not say this for a line directive. The diagnostic below has a name and no code.
- The chapter's line-directive section says "F# supports the following line directives".
- `__LINE__`, `__SOURCE_FILE__` and `__SOURCE_DIRECTORY__` are identifiers replaced by values. They are affected by line directives, and they belong to expressions. *Settled 2026-12-16 by set 236 (`__LINE__ : int`, `__SOURCE_FILE__ : string`, `__SOURCE_DIRECTORY__ : string`).*

:::add{key=sec.lexical.directives kind=section parent=ch.lexical-structure after=sec.lexical.operators}
# Directives
Lines that tell lexical analysis what to do.
:::

:::add{key=term.lexical-element.directive.conditional kind=term parent=term.lexical-element.directive forms="conditional directive,conditional directives,conditional compilation directive"}
# conditional directive
A directive that chooses which text is kept: `#if`, `#else` or `#endif`.
:::

:::add{key=term.lexical-element.directive.line kind=term parent=term.lexical-element.directive after=term.lexical-element.directive.conditional forms="line directive,line directives"}
# line directive
A directive that changes the file name and line number reported for the lines after it.
:::

:::add{key=term.compilation-symbol kind=term parent=sec.lexical.directives forms="compilation symbol,compilation symbols,conditional compilation symbol"}
# compilation symbol
A name that is either defined or not defined for one compilation. In the condition of a [conditional directive][term.lexical-element.directive.conditional] it is true where it is defined.
:::

:::add{key=gram.if-expression-text kind=grammar parent=sec.lexical.directives}
if-expression-text := [^\n\r]*
:::

:::add{key=gram.if-directive kind=grammar parent=sec.lexical.directives subject=term.lexical-element.directive.conditional}
if-directive := '#if' whitespace if-expression-text
:::

:::add{key=gram.else-directive kind=grammar parent=sec.lexical.directives subject=term.lexical-element.directive.conditional}
else-directive := '#else'
:::

:::add{key=gram.endif-directive kind=grammar parent=sec.lexical.directives subject=term.lexical-element.directive.conditional}
endif-directive := '#endif'
:::

:::add{key=gram.if-expression-term kind=grammar parent=sec.lexical.directives subject=term.compilation-symbol}
if-expression-term := ident-text | '(' if-expression ')'
:::

:::add{key=gram.if-expression-neg kind=grammar parent=sec.lexical.directives}
if-expression-neg := if-expression-term | '!' if-expression-term
:::

:::add{key=gram.if-expression-and kind=grammar parent=sec.lexical.directives}
if-expression-and := if-expression-neg ( '&&' if-expression-neg )*
:::

:::add{key=gram.if-expression-or kind=grammar parent=sec.lexical.directives}
if-expression-or := if-expression-and ( '||' if-expression-and )*
:::

:::add{key=gram.if-expression kind=grammar parent=sec.lexical.directives}
if-expression := if-expression-or
:::

:::add{key=gram.line-directive kind=grammar parent=sec.lexical.directives subject=term.lexical-element.directive.line}
line-directive := ( '#' | '#line' ) whitespace int ( whitespace ( string | verbatim-string ) )?
:::

:::add{key=diag.lexical.directive-not-alone kind=diagnostic parent=sec.lexical.directives code=CLEF2001}
# directive shares its line
Something other than whitespace and one line comment is on the line of a conditional directive.
:::

:::add{key=rule.directive.conditional.alone-on-line kind=rule parent=sec.lexical.directives keyword="SHALL NOT" binds=term.party.program
       subject=term.lexical-element.directive.conditional raises=diag.lexical.directive-not-alone}
A program SHALL NOT put anything on the line of a [conditional directive][term.lexical-element.directive.conditional] except [whitespace][term.lexical-element.trivia.whitespace] before it, and whitespace and one line [comment][term.lexical-element.trivia.comment] after it.
:::

:::add{key=rule.directive.conditional.keeps-one-branch kind=rule parent=sec.lexical.directives keyword=SHALL binds=term.party.implementation
       subject=term.lexical-element.directive.conditional}
The implementation SHALL keep the text between an [`if-directive`][gram.if-directive] and its [`else-directive`][gram.else-directive] or [`endif-directive`][gram.endif-directive] where the condition is true, and the text between the `else-directive` and the `endif-directive` where it is false; the other text is discarded.
:::

:::add{key=rule.directive.conditional.discarded-text kind=rule parent=sec.lexical.directives keyword=SHALL binds=term.party.implementation
       subject=term.lexical-element.directive.conditional}
Inside text that a [conditional directive][term.lexical-element.directive.conditional] discards, the implementation SHALL recognize conditional directives only: a [literal][term.lexical-element.token.literal] or a [comment][term.lexical-element.trivia.comment] there hides nothing.
:::

:::add{key=rule.directive.line.applies-to-next-line kind=rule parent=sec.lexical.directives keyword=SHALL binds=term.party.implementation
       subject=term.lexical-element.directive.line}
The implementation SHALL report the line after a [line directive][term.lexical-element.directive.line] under the line number the directive gives, and under the file name where it gives one.
:::
