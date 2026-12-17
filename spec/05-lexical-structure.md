---
title: "Clause 5: Lexical Structure"
weight: 50
category: Language
status: normative
description: "How source text is cut into the pieces that the grammar is written in."
aliases:
  - /spec/draft/lexical-analysis/
  - /spec/draft/lexical-filtering/
  - /spec/draft/basic-grammar-elements/
  - /spec/draft/source-documentation/
---

<a id="ch.lexical-structure"></a>
# Clause 5: Lexical Structure

> Live specification rendered from `spine/` (176 entries, latest Set 0236) · [Compiler Contract Matrix](https://forge.spkez.dev/FidelityFramework/clef-lang-spec/src/branch/main/matrix/05-lexical-structure.md) · [Diagnostics Catalog](diagnostics-catalog.md)

How source text is cut into the pieces that the grammar is written in.

**Contents**

- [5.1 Lexical elements](#sec.lexical.elements) — What source text is cut into.
- [5.2 Whitespace and comments](#sec.lexical.trivia) — What lexical analysis discards.
- [5.3 Source documentation and lifecycle tags](#sec.lexical.documentation) — Markdown documentation comments, declaration attachment, parse-only trivia invariance, and Pass 1a-doc lifecycle diagnostics.
- [5.4 Identifiers](#sec.lexical.identifiers) — The form of a name.
- [5.5 Keywords](#sec.lexical.keywords) — Which spellings the grammar keeps for itself.
- [5.6 Numeric literals](#sec.lexical.numeric-literals) — How a number is written.
- [5.7 Character and string literals](#sec.lexical.text-literals) — How a character, a piece of text and a sequence of octets are written.
- [5.8 Operators](#sec.lexical.operators) — The form of an operator.
- [5.9 Directives](#sec.lexical.directives) — Lines that tell lexical analysis what to do.
- [5.10 The offside rule](#sec.lexical.offside) — How indentation takes the place of written delimiters.

<a id="sec.lexical.elements"></a>
## 5.1 Lexical elements

What source text is cut into.

<a id="term.lexical-element"></a>
### 5.1.1 lexical element

**[5.1.1/1]** A run of characters in source text that lexical analysis recognizes as one unit.

<a id="rule.lexical.longest-match"></a>
**[5.1.1/2]** Where more than one [lexical element](#term.lexical-element) matches at a place in source text, the implementation SHALL form the longest. *(Set 0014)*

<a id="term.lexical-element.token"></a>
### 5.1.2 token

**[5.1.2/1]** A lexical element that is kept. The grammar is written in tokens. *(kind of [lexical element](#term.lexical-element))*

<a id="term.lexical-element.token.identifier"></a>
### 5.1.3 identifier

**[5.1.3/1]** A token that is a name. *(kind of [token](#term.lexical-element.token))*

<a id="term.lexical-element.token.identifier.contextual-keyword"></a>
### 5.1.4 contextual keyword

**[5.1.4/1]** An identifier to which the grammar gives a meaning in one [position](01-program-structure.md#term.position). Everywhere else it is an ordinary name. *(kind of [identifier](#term.lexical-element.token.identifier))*

<a id="term.lexical-element.token.keyword"></a>
### 5.1.5 keyword

**[5.1.5/1]** A token with a fixed spelling that the grammar uses for itself. It is a word, such as `let`, or a sequence of symbols, such as `->`. *(kind of [token](#term.lexical-element.token))*

<a id="term.lexical-element.token.keyword.word"></a>
### 5.1.6 word keyword

**[5.1.6/1]** A keyword that is spelt like an identifier. *(kind of [keyword](#term.lexical-element.token.keyword))*

<a id="term.lexical-element.token.keyword.symbolic"></a>
### 5.1.7 symbolic keyword

**[5.1.7/1]** A keyword that is spelt with symbols, or with a word followed by a symbol. *(kind of [keyword](#term.lexical-element.token.keyword))*

<a id="term.lexical-element.token.keyword.reserved"></a>
### 5.1.8 reserved keyword

**[5.1.8/1]** A spelling that the grammar sets aside and gives no meaning. *(kind of [keyword](#term.lexical-element.token.keyword))*

<a id="term.lexical-element.token.literal"></a>
### 5.1.9 literal

**[5.1.9/1]** A token that writes a value out: a number, a character or a string. *(kind of [token](#term.lexical-element.token))*

<a id="term.lexical-element.token.literal.numeric"></a>
### 5.1.10 numeric literal

**[5.1.10/1]** A literal that writes a number. *(kind of [literal](#term.lexical-element.token.literal))*

<a id="term.lexical-element.token.literal.numeric.integer"></a>
### 5.1.11 integer literal

**[5.1.11/1]** A numeric literal with no fraction and no exponent, written in decimal, hexadecimal, octal or binary. *(kind of [numeric literal](#term.lexical-element.token.literal.numeric))*

<a id="term.lexical-element.token.literal.numeric.float"></a>
### 5.1.12 float literal

**[5.1.12/1]** A numeric literal with a fraction, an exponent or both, written in decimal. *(kind of [numeric literal](#term.lexical-element.token.literal.numeric))*

<a id="term.lexical-element.token.literal.character"></a>
### 5.1.13 character literal

**[5.1.13/1]** A literal that writes one character, between apostrophes. *(kind of [literal](#term.lexical-element.token.literal))*

<a id="term.lexical-element.token.literal.string"></a>
### 5.1.14 string literal

**[5.1.14/1]** A literal that writes text, between quotation marks. *(kind of [literal](#term.lexical-element.token.literal))*

<a id="term.lexical-element.token.literal.octet"></a>
### 5.1.15 octet literal

**[5.1.15/1]** A character or string literal followed by `B`. It writes numbers from 0 to 255 instead of text. *(kind of [literal](#term.lexical-element.token.literal))*

<a id="term.lexical-element.token.operator"></a>
### 5.1.16 operator

**[5.1.16/1]** A token made of operator characters that is not a keyword. *(kind of [token](#term.lexical-element.token))*

<a id="term.lexical-element.trivia"></a>
### 5.1.17 trivia

**[5.1.17/1]** A lexical element that is discarded. *(kind of [lexical element](#term.lexical-element))*

<a id="rule.lexical.trivia-is-discarded"></a>
**[5.1.17/2]** The implementation SHALL NOT keep [trivia](#term.lexical-element.trivia) as a [token](#term.lexical-element.token). *(Set 0014)*

<a id="term.lexical-element.trivia.whitespace"></a>
### 5.1.18 whitespace

**[5.1.18/1]** Spaces and line ends. *(kind of [trivia](#term.lexical-element.trivia))*

<a id="term.lexical-element.trivia.comment"></a>
### 5.1.19 comment

**[5.1.19/1]** Text for a reader, beginning with `//`. *(kind of [trivia](#term.lexical-element.trivia))*

<a id="term.lexical-element.directive"></a>
### 5.1.20 directive

**[5.1.20/1]** A line beginning with `#` that tells lexical analysis what to do: which text to keep, or which line number to report. It is acted on and not kept. *(kind of [lexical element](#term.lexical-element))*

<a id="term.lexical-element.directive.conditional"></a>
### 5.1.21 conditional directive

**[5.1.21/1]** A directive that chooses which text is kept: `#if`, `#else` or `#endif`. *(kind of [directive](#term.lexical-element.directive))*

<a id="term.lexical-element.directive.line"></a>
### 5.1.22 line directive

**[5.1.22/1]** A directive that changes the file name and line number reported for the lines after it. *(kind of [directive](#term.lexical-element.directive))*

<a id="term.lexical-element.directive.nowarn"></a>
### 5.1.23 nowarn directive

**[5.1.23/1]** A file-scoped directive `#nowarn` taking one or more diagnostic code arguments (each written as a quoted alphanumeric code `"CLEF2003"`, bare alphanumeric word `CLEF2003`, quoted number `"2003"`, or bare number `2003`) to suppress active [warning](02-conformance.md#term.severity.warning)-severity diagnostics for the remainder of the source file. *(kind of [directive](#term.lexical-element.directive))*

### 5.1.24 Rules

<a id="rule.lexical.source-is-utf8"></a>
> **[5.1.24/1]** [`CLEF2004`](diagnostics-catalog.md#CLEF2004) A [source](01-program-structure.md#term.file-kind.source) file SHALL be encoded as UTF-8. *(Set 0014)*
> *Diagnostic `CLEF2004` (`diag.lexical.not-utf8`):* A source file contains bytes that are not valid UTF-8.

<a id="sec.lexical.trivia"></a>
## 5.2 Whitespace and comments

What lexical analysis discards.

### 5.2.1 Syntax

<a id="gram.whitespace"></a><a id="gram.newline"></a><a id="gram.whitespace-or-newline"></a><a id="gram.end-of-line-comment"></a><a id="gram.doc-line-comment"></a><a id="gram.block-comment-start"></a><a id="gram.block-comment-end"></a><a id="gram.doc-block-comment-start"></a><a id="gram.doc-block-comment-end"></a>
```ebnf
whitespace := ' '+
newline := [\n] | [\r] [\n]
whitespace-or-newline := whitespace | newline
end-of-line-comment := '//' [^\n\r]*
doc-line-comment := '///' ( [^/{\n\r] [^\n\r]* )?
block-comment-start := '//{'
block-comment-end := '}//'
doc-block-comment-start := '///{'
doc-block-comment-end := '}///'
```

### 5.2.2 Rules

<a id="rule.whitespace.no-tab"></a>
> **[5.2.2/1]** [`CLEF2009`](diagnostics-catalog.md#CLEF2009) A program SHALL NOT use a tab character as [whitespace](#term.lexical-element.trivia.whitespace). *(Set 0018)*
> *Diagnostic `CLEF2009` (`diag.lexical.tab-character`):* A source file uses a tab character where whitespace is expected.

<a id="rule.comment.order-of-preference"></a>
**[5.2.2/2]** Where source text outside a [literal](#term.lexical-element.token.literal) begins with `//`, the implementation SHALL form the first of these that matches: [`doc-block-comment-start`](#gram.doc-block-comment-start); a line comment that begins `////`; [`doc-line-comment`](#gram.doc-line-comment); [`block-comment-start`](#gram.block-comment-start); [`end-of-line-comment`](#gram.end-of-line-comment). *(exception to [`rule.lexical.longest-match`](#rule.lexical.longest-match); Set 0018)*

<a id="rule.comment.block-nests"></a>
**[5.2.2/3]** The implementation SHALL end a block [comment](#term.lexical-element.trivia.comment) at the [`block-comment-end`](#gram.block-comment-end) or [`doc-block-comment-end`](#gram.doc-block-comment-end) that balances the delimiter that began it, counting each block comment that begins inside it. *(Set 0018)*

<a id="rule.comment.no-literal-inside"></a>
**[5.2.2/4]** Inside a block [comment](#term.lexical-element.trivia.comment), the implementation SHALL NOT form a [literal](#term.lexical-element.token.literal). *(Set 0018)*

<a id="rule.comment.shebang"></a>
**[5.2.2/5]** Where the first line of a [source](01-program-structure.md#term.file-kind.source) file begins with `#!`, the implementation SHALL treat that line as a [comment](#term.lexical-element.trivia.comment). *(when [source](01-program-structure.md#term.file-kind.source); Set 0018)*

<a id="sec.lexical.documentation"></a>
## 5.3 Source documentation and lifecycle tags

Markdown documentation comments, declaration attachment, parse-only trivia invariance, and Pass 1a-doc lifecycle diagnostics.

<a id="term.doc-comment"></a>
### 5.3.1 documentation comment

**[5.3.1/1]** A contiguous `///` line block or `///{ ... }///` block comment formatted in CommonMark Markdown and attached to an immediately following documentable declaration.

<a id="rule.doc-comment.attachment"></a>
**[5.3.1/2]** The implementation SHALL attach a contiguous [documentation comment](#term.doc-comment) to the immediately following documentable declaration (permitting retained `[<...>]` annotations between them with zero intervening blank lines or ordinary `//` comments), giving `signature` documentation precedence on sealed [modules](08-modules.md#term.module). *(Set 0212)*

<a id="rule.doc-comment.parse-only-invariance"></a>
**[5.3.1/3]** The implementation SHALL NOT allow [documentation comment](#term.doc-comment) prose, Markdown, or [lifecycle tags](#term.doc-lifecycle-tag) to alter type checking, Baker saturation, ProofKernel verdicts, or semantic and proof digests. *(Set 0212)*

<a id="rule.doc-comment.markdown-only"></a>
**[5.3.1/4]** The implementation SHALL interpret [documentation comments](#term.doc-comment) as CommonMark Markdown with `@tag:` directives (with no XML documentation tags and no `//!`/`///!` inner-doc syntax) and auto-project contracts and verification verdicts solely from the settled program hypergraph. *(Set 0212)*

<a id="term.doc-lifecycle-tag"></a>
### 5.3.2 lifecycle tag

**[5.3.2/1]** One of the closed five `@`-tag directives (`@group:`, `@deprecated:`, `@experimental:`, `@unlisted`, `@advanced`) scanned from an attached [documentation comment](#term.doc-comment) during Pass 1a-doc without parsing Markdown.

<a id="rule.doc-tag.deprecated-warning"></a>
> **[5.3.2/2]** [`CLEF2003`](diagnostics-catalog.md#CLEF2003) A program SHOULD NOT call or reference a declaration carrying a `/// @deprecated:` [lifecycle tag](#term.doc-lifecycle-tag). *(Set 0212)*
> *Diagnostic `CLEF2003` (`diag.CCS8902`):* A program references a declaration marked with `/// @deprecated:`.

<a id="rule.doc-tag.experimental-warning"></a>
> **[5.3.2/3]** [`CLEF2002`](diagnostics-catalog.md#CLEF2002) A program SHOULD NOT call or reference a declaration carrying a `/// @experimental:` [lifecycle tag](#term.doc-lifecycle-tag) without acknowledging its experimental status. *(Set 0212)*
> *Diagnostic `CLEF2002` (`diag.CCS8901`):* A program references a declaration marked with `/// @experimental:`.

<a id="sec.lexical.identifiers"></a>
## 5.4 Identifiers

The form of a name.

### 5.4.1 Syntax

<a id="gram.digit-char"></a><a id="gram.letter-char"></a><a id="gram.connecting-char"></a><a id="gram.combining-char"></a><a id="gram.formatting-char"></a><a id="gram.ident-start-char"></a><a id="gram.ident-char"></a><a id="gram.ident-text"></a><a id="gram.quoted-ident"></a><a id="gram.ident"></a>
```ebnf
digit-char := [0-9]
letter-char := \p{Lu} | \p{Ll} | \p{Lt} | \p{Lm} | \p{Lo} | \p{Nl}
connecting-char := \p{Pc}
combining-char := \p{Mn} | \p{Mc}
formatting-char := \p{Cf}
ident-start-char := letter-char | '_'
ident-char := letter-char | digit-char | connecting-char | combining-char | formatting-char | "'" | '_'
ident-text := ident-start-char ident-char*
quoted-ident := '``' ( [^`\n\r\t] | '`' [^`\n\r\t] )+ '``'
ident := ident-text | quoted-ident
```

<a id="sec.lexical.keywords"></a>
## 5.5 Keywords

Which spellings the grammar keeps for itself.

### 5.5.1 Syntax

<a id="gram.ident-keyword"></a><a id="gram.symbolic-keyword"></a><a id="gram.reserved-ident-keyword"></a><a id="gram.reserved-symbolic-sequence"></a><a id="gram.reserved-ident-format"></a>
```ebnf
ident-keyword := 'and' | 'as' | 'check' | 'decreases' | 'do' | 'eager' | 'elif' | 'else' | 'end' | 'ensure'
               | 'false' | 'for' | 'fun' | 'function' | 'if' | 'in' | 'inline' | 'internal' | 'invariant' | 'lazy' | 'let'
               | 'match' | 'member' | 'module' | 'mutable' | 'of' | 'open' | 'or'
               | 'private' | 'prove' | 'public' | 'rec' | 'require' | 'return' | 'signature' | 'static' | 'struct' | 'then'
               | 'true' | 'type' | 'use' | 'val' | 'when' | 'while' | 'with' | 'yield'
symbolic-keyword := 'let!' | 'and!' | 'use!' | 'do!' | 'yield!' | 'return!' | 'match!' | 'while!'
                  | '|' | '->' | '<-' | '.' | ':' | '(' | ')' | '[' | ']' | '[<' | '>]' | '{' | '}'
                  | "'" | '#' | '..' | '::' | ':=' | ';' | '=' | '<@' | '@>'
reserved-ident-keyword := 'break' | 'continue' | 'finally' | 'tailcall' | 'try'
reserved-symbolic-sequence := '~' | '`'
reserved-ident-format := ident-text ( '!' | '#' )
```

### 5.5.2 Rules

<a id="rule.keyword.word-is-not-identifier"></a>
**[5.5.2/1]** Where text matches both [`ident-keyword`](#gram.ident-keyword) and [`ident`](#gram.ident), the implementation SHALL form a [word keyword](#term.lexical-element.token.keyword.word). *(Set 0016)*

<a id="rule.keyword.reserved-not-used"></a>
> **[5.5.2/2]** [`CLEF2005`](diagnostics-catalog.md#CLEF2005) A program SHALL NOT contain a [reserved keyword](#term.lexical-element.token.keyword.reserved), except where a [symbolic keyword](#term.lexical-element.token.keyword.symbolic) has the same spelling. *(Set 0016)*
> *Diagnostic `CLEF2005` (`diag.lexical.reserved-keyword`):* A program uses a spelling that the grammar sets aside.

<a id="rule.keyword.contextual-is-identifier-elsewhere"></a>
**[5.5.2/3]** Outside the [position](01-program-structure.md#term.position) where the grammar names it, the implementation SHALL treat a [contextual keyword](#term.lexical-element.token.identifier.contextual-keyword) as an ordinary [identifier](#term.lexical-element.token.identifier). *(Set 0016)*

<a id="rule.keyword.signature-word"></a>
**[5.5.2/4]** The implementation SHALL treat `signature` as a [word keyword](#term.lexical-element.token.keyword.word) (`gram.ident-keyword`) introducing [module signatures](08-modules.md#term.module-signature), never as an unquoted [identifier](#term.lexical-element.token.identifier). *(Set 0190)*

<a id="rule.keyword.legacy-symbolic-excluded"></a>
**[5.5.2/5]** The implementation SHALL recognize only `<@` and `@>` as quotation [symbolic keywords](#term.lexical-element.token.keyword.symbolic), retain `:=` as a symbolic keyword for `ref` cell assignment, and exclude the retired tokens `_?`, `??`, `;;`, `<@@`, and `@@>` from the symbolic-keyword table. *(Set 0197)*

<a id="sec.lexical.numeric-literals"></a>
## 5.6 Numeric literals

How a number is written.

### 5.6.1 Syntax

<a id="gram.hexdigit"></a><a id="gram.octaldigit"></a><a id="gram.bitdigit"></a><a id="gram.int"></a><a id="gram.hexint"></a><a id="gram.octalint"></a><a id="gram.bitint"></a><a id="gram.xint"></a><a id="gram.int-literal"></a><a id="gram.float-literal"></a><a id="gram.reserved-literal-format"></a>
```ebnf
hexdigit := digit-char | [A-F] | [a-f]
octaldigit := [0-7]
bitdigit := [0-1]
int := digit-char+ ( '_' digit-char+ )*
hexint := hexdigit+ ( '_' hexdigit+ )*
octalint := octaldigit+ ( '_' octaldigit+ )*
bitint := bitdigit+ ( '_' bitdigit+ )*
xint := '0' [xX] hexint | '0' [oO] octalint | '0' [bB] bitint
int-literal := int | xint
float-literal := int '.' int? | int ( '.' int? )? [eE] [+-]? int
reserved-literal-format := ( int-literal | float-literal ) ident-char+
```

### 5.6.2 Rules

<a id="rule.literal.numeric.no-suffix"></a>
> **[5.6.2/1]** [`CLEF2006`](diagnostics-catalog.md#CLEF2006) A program SHALL NOT contain text that matches [`reserved-literal-format`](#gram.reserved-literal-format): a [numeric literal](#term.lexical-element.token.literal.numeric) with identifier characters directly after it. *(Set 0017)*
> *Diagnostic `CLEF2006` (`diag.CCS8018`):* A numeric literal has a suffix.

<a id="rule.literal.numeric.integer-before-range"></a>
**[5.6.2/2]** Where [`int`](#gram.int) is directly followed by `..`, the implementation SHALL form an [integer literal](#term.lexical-element.token.literal.numeric.integer) and then the [symbolic keyword](#term.lexical-element.token.keyword.symbolic) `..`. *(exception to [`rule.lexical.longest-match`](#rule.lexical.longest-match); Set 0017)*

<a id="sec.lexical.text-literals"></a>
## 5.7 Character and string literals

How a character, a piece of text and a sequence of octets are written.

### 5.7.1 Syntax

<a id="gram.escape-char"></a><a id="gram.non-escape-chars"></a><a id="gram.simple-char-char"></a><a id="gram.simple-string-char"></a><a id="gram.unicodegraph-short"></a><a id="gram.unicodegraph-long"></a><a id="gram.trigraph"></a><a id="gram.char-char"></a><a id="gram.string-char"></a><a id="gram.char"></a><a id="gram.string"></a><a id="gram.verbatim-string-char"></a><a id="gram.verbatim-string"></a><a id="gram.triple-quoted-string"></a><a id="gram.simple-char"></a><a id="gram.simple-or-escape-char"></a><a id="gram.octetchar"></a><a id="gram.octetarray"></a><a id="gram.verbatim-octetarray"></a><a id="gram.interp-string-char"></a><a id="gram.interp-triple-char"></a><a id="gram.interp-string-full"></a><a id="gram.interp-string-start"></a><a id="gram.interp-string-mid"></a><a id="gram.interp-string-end"></a>
```ebnf
escape-char := '\' ["\\'ntbrafv]
non-escape-chars := '\' [^"\\'ntbrafv]
simple-char-char := [^\n\t\r\b\a\f\v'\\"]
simple-string-char := [^\n\t\r\b\a\f\v\\"]
unicodegraph-short := '\' 'u' hexdigit hexdigit hexdigit hexdigit
unicodegraph-long := '\' 'U' hexdigit hexdigit hexdigit hexdigit hexdigit hexdigit hexdigit hexdigit
trigraph := '\' digit-char digit-char digit-char
char-char := simple-char-char | escape-char | trigraph | unicodegraph-short
string-char := simple-string-char | escape-char | non-escape-chars | trigraph | unicodegraph-short | unicodegraph-long | newline
char := "'" char-char "'"
string := '"' string-char* '"'
verbatim-string-char := simple-string-char | non-escape-chars | newline | '\' | '""'
verbatim-string := '@"' verbatim-string-char* '"'
triple-quoted-string := '"""' ( '"'? '"'? [^"] )* '"""'
simple-char := [^\n\r\t\b'\\"]
simple-or-escape-char := escape-char | simple-char
octetchar := "'" (simple-or-escape-char | trigraph) "'B"
octetarray := '"' string-char* '"B'
verbatim-octetarray := '@"' verbatim-string-char* '"B'
interp-string-char := '{{' | '}}' | [^\n\t\r\b\a\f\v\\"{}] | escape-char | non-escape-chars | trigraph | unicodegraph-short | unicodegraph-long | newline
interp-triple-char := '{{' | '}}' | ( '"'? '"'? [^"{}] )
interp-string-full := '$"' interp-string-char* '"' | '$"""' interp-triple-char* '"""'
interp-string-start := '$"' interp-string-char* '{' | '$"""' interp-triple-char* '{'
interp-string-mid := '}' interp-string-char* '{' | '}' interp-triple-char* '{'
interp-string-end := '}' interp-string-char* '"' | '}' interp-triple-char* '"""'
```

### 5.7.2 Rules

<a id="rule.literal.octet.at-most-127"></a>
> **[5.7.2/1]** [`CLEF2008`](diagnostics-catalog.md#CLEF2008) An [octet literal](#term.lexical-element.token.literal.octet) SHALL NOT contain a character above 127, other than one written as a trigraph. *(Set 0019)*
> *Diagnostic `CLEF2008` (`diag.lexical.octet-above-127`):* An octet literal contains a character that does not fit in one octet.

<a id="rule.literal.string.line-continuation"></a>
**[5.7.2/2]** Where a line inside a [`string`](#gram.string) ends with `\`, the implementation SHALL NOT include in the text that line end or the [whitespace](#term.lexical-element.trivia.whitespace) that begins the next line. *(Set 0019)*

<a id="rule.literal.octet.trigraph-value"></a>
**[5.7.2/3]** In an [octet literal](#term.lexical-element.token.literal.octet), the implementation SHALL read a [trigraph](#gram.trigraph) as the integer that its three decimal digits write. *(Set 0085)*

<a id="rule.literal.octet.trigraph-at-most-255"></a>
> **[5.7.2/4]** [`CLEF2008`](diagnostics-catalog.md#CLEF2008) An [octet literal](#term.lexical-element.token.literal.octet) SHALL NOT contain a [trigraph](#gram.trigraph) that writes an integer above 255. *(Set 0085)*
> *Diagnostic `CLEF2008` (`diag.lexical.octet-above-127`):* An octet literal contains a character that does not fit in one octet.

<a id="rule.interpolated-string.balanced-holes"></a>
**[5.7.2/5]** Inside each [hole](07-expressions.md#term.expression.interpolated-string.hole) of an [interpolated string](07-expressions.md#term.expression.interpolated-string) (single-quoted `$"..."` or triple-quoted `$"""..."""`), the implementation SHALL lex arbitrary [expressions](07-expressions.md#term.expression) using balanced `{` and `}` brace tracking across nested records, computation expressions, strings, and nested interpolated strings. *(Set 0182)*

<a id="sec.lexical.operators"></a>
## 5.8 Operators

The form of an operator.

### 5.8.1 Syntax

<a id="gram.first-op-char"></a><a id="gram.op-char"></a><a id="gram.quote-op-left"></a><a id="gram.quote-op-right"></a><a id="gram.symbolic-op"></a>
```ebnf
first-op-char := [!%&*+./<=>@^|~-]
op-char := first-op-char | [?:]
quote-op-left := '<@'
quote-op-right := '@>'
symbolic-op := '?' | '?<-' | first-op-char op-char* | quote-op-left | quote-op-right
```

### 5.8.2 Rules

<a id="rule.operator.keyword-wins"></a>
**[5.8.2/1]** Where text matches both [`symbolic-op`](#gram.symbolic-op) and a production for a [keyword](#term.lexical-element.token.keyword), the implementation SHALL form the keyword. *(Set 0020)*

<a id="sec.lexical.directives"></a>
## 5.9 Directives

Lines that tell lexical analysis what to do.

### 5.9.1 Syntax

<a id="gram.if-expression-text"></a><a id="gram.if-directive"></a><a id="gram.else-directive"></a><a id="gram.endif-directive"></a><a id="gram.if-expression-term"></a><a id="gram.if-expression-neg"></a><a id="gram.if-expression-and"></a><a id="gram.if-expression-or"></a><a id="gram.if-expression"></a><a id="gram.line-directive"></a>
```ebnf
if-expression-text := [^\n\r]*
if-directive := '#if' whitespace if-expression-text
else-directive := '#else'
endif-directive := '#endif'
if-expression-term := ident-text | '(' if-expression ')'
if-expression-neg := if-expression-term | '!' if-expression-term
if-expression-and := if-expression-neg ( '&&' if-expression-neg )*
if-expression-or := if-expression-and ( '||' if-expression-and )*
if-expression := if-expression-or
line-directive := ( '#' | '#line' ) whitespace int ( whitespace ( string | verbatim-string ) )?
```

<a id="term.compilation-symbol"></a>
### 5.9.2 compilation symbol

**[5.9.2/1]** A name that is either defined or not defined for one compilation. In the condition of a [conditional directive](#term.lexical-element.directive.conditional) it is true where it is defined.

<a id="rule.compilation-symbol.builtins"></a>
**[5.9.2/2]** The implementation SHALL recognize the built-in [compilation symbols](#term.compilation-symbol) `FIDELITY` (defined for every compilation whose [target](01-program-structure.md#term.setting.compilation.target) is not [JSIR](01-program-structure.md#term.setting.compilation.target.jsir)) and `COMPILED` (defined for every [source file](01-program-structure.md#term.file-kind.source.source) compiled as part of a project, and not for a standalone [script file](01-program-structure.md#term.file-kind.source.script)). *(Set 0221)*

<a id="rule.directive.conditional.declared-symbol"></a>
> **[5.9.2/3]** [`CLEF2010`](diagnostics-catalog.md#CLEF2010) A program SHALL NOT test a [compilation symbol](#term.compilation-symbol) in a `#if` [conditional directive](#term.lexical-element.directive.conditional) that is neither a compiler-supplied built-in (`FIDELITY`, `COMPILED`), declared in [known_defines](01-program-structure.md#term.setting.compilation.known-defines), nor defined via [defines](01-program-structure.md#term.setting.compilation.defines) or a [command-line option](01-program-structure.md#term.command-line-option). *(Set 0221)*
> *Diagnostic `CLEF2010` (`diag.lexical.compilation-symbol-undeclared`):* A compilation symbol tested in `#if` is neither a compiler-supplied built-in (`FIDELITY`, `COMPILED`), listed in `[compilation] known_defines`, nor defined via `[compilation] defines` or a command-line option.

<a id="term.source-location-literal"></a>
### 5.9.3 source-location literal

**[5.9.3/1]** One of the three compile-time identifier replacements `__LINE__` (`int`), `__SOURCE_FILE__` (`string`), and `__SOURCE_DIRECTORY__` (`string`), resolved from the source position and any active [line directive](#term.lexical-element.directive.line).

<a id="rule.source-location.literals"></a>
**[5.9.3/2]** The implementation SHALL replace the [source-location literals](#term.source-location-literal) `__LINE__`, `__SOURCE_FILE__`, and `__SOURCE_DIRECTORY__` at compile time with pure constant literals of [static types](06-types.md#term.type.static) `int`, `string`, and `string` respectively, reflecting the file identity and 1-based line number adjusted by any preceding [line directive](#term.lexical-element.directive.line). *(Set 0236)*

### 5.9.4 Rules

<a id="rule.directive.conditional.alone-on-line"></a>
> **[5.9.4/1]** [`CLEF2001`](diagnostics-catalog.md#CLEF2001) A program SHALL NOT put anything on the line of a [conditional directive](#term.lexical-element.directive.conditional) except [whitespace](#term.lexical-element.trivia.whitespace) before it, and whitespace and one line [comment](#term.lexical-element.trivia.comment) after it. *(Set 0021)*
> *Diagnostic `CLEF2001` (`diag.lexical.directive-not-alone`):* Something other than whitespace and one line comment is on the line of a conditional directive.

<a id="rule.directive.conditional.keeps-one-branch"></a>
**[5.9.4/2]** The implementation SHALL keep the text between an [`if-directive`](#gram.if-directive) and its [`else-directive`](#gram.else-directive) or [`endif-directive`](#gram.endif-directive) where the condition is true, and the text between the `else-directive` and the `endif-directive` where it is false; the other text is discarded. *(Set 0021)*

<a id="rule.directive.conditional.discarded-text"></a>
**[5.9.4/3]** Inside text that a [conditional directive](#term.lexical-element.directive.conditional) discards, the implementation SHALL recognize conditional directives only: a [literal](#term.lexical-element.token.literal) or a [comment](#term.lexical-element.trivia.comment) there hides nothing. *(Set 0021)*

<a id="rule.directive.line.applies-to-next-line"></a>
**[5.9.4/4]** The implementation SHALL report the line after a [line directive](#term.lexical-element.directive.line) under the line number the directive gives, and under the file name where it gives one. *(Set 0021)*

<a id="rule.directive.conditional.balanced"></a>
> **[5.9.4/5]** [`CLEF2011`](diagnostics-catalog.md#CLEF2011) A program SHALL NOT contain an unclosed `#if` [conditional directive](#term.lexical-element.directive.conditional), a second `#else` within one `#if`, or a `#else` or `#endif` with no matching enclosing `#if` in the same file. *(Set 0221)*
> *Diagnostic `CLEF2011` (`diag.lexical.directive-unbalanced`):* A `#if` directive has no matching `#endif` in the same file, has more than one `#else`, or a `#else` or `#endif` appears with no enclosing `#if`.

<a id="rule.directive.conditional.eval"></a>
**[5.9.4/6]** The implementation SHALL evaluate the condition of a `#if` [conditional directive](#term.lexical-element.directive.conditional) ignoring horizontal whitespace around `(`, `)`, `!`, `&&`, and `||`, with `!` binding tighter than `&&` and `&&` tighter than `||`, treating each allowed [compilation symbol](#term.compilation-symbol) as `true` when defined for the compilation and `false` otherwise. *(Set 0221)*

<a id="rule.directive.nowarn.code-forms"></a>
**[5.9.4/7]** In a [nowarn directive](#term.lexical-element.directive.nowarn), the implementation SHALL accept one or more [diagnostic](02-conformance.md#term.diagnostic) code arguments each written as a string literal (`"CLEF2003"`), bare alphanumeric identifier (`CLEF2003`), quoted integer (`"2003"`), or bare integer literal (`2003`), normalizing bare and quoted numeric arguments to the `CLEF` prefix before validation. *(Set 0236)*

<a id="rule.directive.nowarn.warnings-only"></a>
> **[5.9.4/8]** [`CLEF2012`](diagnostics-catalog.md#CLEF2012) A program SHALL NOT name an [error](02-conformance.md#term.severity.error)-severity, unknown, or retired [diagnostic](02-conformance.md#term.diagnostic) code in any spelling accepted by a [nowarn directive](#term.lexical-element.directive.nowarn) (only active [warning](02-conformance.md#term.severity.warning)-severity codes are eligible for suppression). *(Set 0236)*
> *Diagnostic `CLEF2012` (`diag.directive.invalid-nowarn`):* A `#nowarn` directive names an error-severity, unknown, or retired diagnostic code.

<a id="sec.lexical.offside"></a>
## 5.10 The offside rule

How indentation takes the place of written delimiters.

### 5.10.1 Syntax

<a id="gram.inserted-token"></a>
```ebnf
inserted-token := '$in' | '$begin' | '$end' | '$sep' | '$app' | '$tyapp'
```

<a id="term.offside-line"></a>
### 5.10.2 offside line

**[5.10.2/1]** A column that later tokens are measured against. A token sets it: for example, the first token after the `=` of a `let`.

<a id="rule.offside.line-pushes-context"></a>
**[5.10.2/2]** Where a token sets an [offside line](#term.offside-line), the implementation SHALL push an [offside context](#term.offside-context) with that line. *(Set 0022)*

<a id="term.offside-context"></a>
### 5.10.3 offside context

**[5.10.3/1]** One entry on the stack that is kept while tokens are read for indentation. It has a kind and an [offside line](#term.offside-line).

<a id="term.offside-context.sequence-block"></a>
### 5.10.4 sequence block

**[5.10.4/1]** An offside context for a sequence of items that begin in the same column. *(kind of [offside context](#term.offside-context))*

<a id="rule.offside.file-starts-a-block"></a>
**[5.10.4/2]** At the start of a [source](01-program-structure.md#term.file-kind.source) file the implementation SHALL push a [sequence block](#term.offside-context.sequence-block) whose [offside line](#term.offside-line) is the column of the first [token](#term.lexical-element.token). *(when [source](01-program-structure.md#term.file-kind.source); Set 0022)*

<a id="rule.offside.sequence-block.begin"></a>
**[5.10.4/3]** Where a [sequence block](#term.offside-context.sequence-block) is pushed, other than the one at the start of the file, the implementation SHALL insert `$begin`. *(Set 0022)*

<a id="rule.offside.sequence-block.separator"></a>
**[5.10.4/4]** Where a token on the second or a later line of a [sequence block](#term.offside-context.sequence-block) is exactly on its [offside line](#term.offside-line), the implementation SHALL insert `$sep` before it. *(Set 0022)*

<a id="rule.offside.sequence-block.end"></a>
**[5.10.4/5]** Where a [sequence block](#term.offside-context.sequence-block) is closed, other than the one at the start of the file, the implementation SHALL insert `$end`. *(Set 0022)*

<a id="term.offside-limit"></a>
### 5.10.5 offside limit

**[5.10.5/1]** The rightmost [offside line](#term.offside-line) among the [offside contexts](#term.offside-context) on the stack.

<a id="rule.offside.left-of-limit-closes"></a>
**[5.10.5/2]** Where a token is to the left of the [offside limit](#term.offside-limit), the implementation SHALL close [offside contexts](#term.offside-context), innermost first, until it is not, unless a [permitted undentation](#term.permitted-undentation) applies. *(Set 0022)*

<a id="rule.offside.nothing-to-close"></a>
> **[5.10.5/3]** [`CLEF2007`](diagnostics-catalog.md#CLEF2007) A program SHALL NOT place a token to the left of the [offside limit](#term.offside-limit) where no [offside context](#term.offside-context) can be closed. *(Set 0022)*
> *Diagnostic `CLEF2007` (`diag.CCS0058`):* A token is to the left of the offside limit and no offside context can be closed.

<a id="term.permitted-undentation"></a>
### 5.10.6 permitted undentation

**[5.10.6/1]** A stated case in which a token is to the left of the [offside limit](#term.offside-limit) and no [offside context](#term.offside-context) is closed.

<a id="term.inserted-token"></a>
### 5.10.7 inserted token

**[5.10.7/1]** A [token](#term.lexical-element.token) that is added while tokens are read for indentation. It has no text in the source.

<a id="ch.lexical-structure-references"></a>
## 5.11 References (Informative)

- The Unicode Standard — character classification, scalar values, and UTF-8 lexical structure.
