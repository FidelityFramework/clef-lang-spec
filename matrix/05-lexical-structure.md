# Clause 5: Lexical Structure — Contract Matrix

> Live compiler contract matrix rendered from `spine/` (176 entries, latest Set 0236) · [Normative Spec](../spec/05-lexical-structure.md) · [Diagnostics Catalog](../spec/diagnostics-catalog.md)

How source text is cut into the pieces that the grammar is written in.

## 5.1 Lexical elements (`sec.lexical.elements`)

### Vocabulary

| Anchor | Set | Term | Key | Definition |
|---|---:|---|---|---|
| [[5.1.1/1]](../spec/05-lexical-structure.md#term.lexical-element) | 0014 | **lexical element** | `term.lexical-element` | A run of characters in source text that lexical analysis recognizes as one unit. |
| [[5.1.2/1]](../spec/05-lexical-structure.md#term.lexical-element.token) | 0014 | **token** | `term.lexical-element.token` | A lexical element that is kept. The grammar is written in tokens. |
| [[5.1.3/1]](../spec/05-lexical-structure.md#term.lexical-element.token.identifier) | 0014 | **identifier** | `term.lexical-element.token.identifier` | A token that is a name. |
| [[5.1.4/1]](../spec/05-lexical-structure.md#term.lexical-element.token.identifier.contextual-keyword) | 0016 | **contextual keyword** | `term.lexical-element.token.identifier.contextual-keyword` | An identifier to which the grammar gives a meaning in one position. Everywhere else it is an ordinary name. |
| [[5.1.5/1]](../spec/05-lexical-structure.md#term.lexical-element.token.keyword) | 0014 | **keyword** | `term.lexical-element.token.keyword` | A token with a fixed spelling that the grammar uses for itself. It is a word, such as `let`, or a sequence of symbols, such as `->`. |
| [[5.1.6/1]](../spec/05-lexical-structure.md#term.lexical-element.token.keyword.word) | 0016 | **word keyword** | `term.lexical-element.token.keyword.word` | A keyword that is spelt like an identifier. |
| [[5.1.7/1]](../spec/05-lexical-structure.md#term.lexical-element.token.keyword.symbolic) | 0016 | **symbolic keyword** | `term.lexical-element.token.keyword.symbolic` | A keyword that is spelt with symbols, or with a word followed by a symbol. |
| [[5.1.8/1]](../spec/05-lexical-structure.md#term.lexical-element.token.keyword.reserved) | 0016 | **reserved keyword** | `term.lexical-element.token.keyword.reserved` | A spelling that the grammar sets aside and gives no meaning. |
| [[5.1.9/1]](../spec/05-lexical-structure.md#term.lexical-element.token.literal) | 0014 | **literal** | `term.lexical-element.token.literal` | A token that writes a value out: a number, a character or a string. |
| [[5.1.10/1]](../spec/05-lexical-structure.md#term.lexical-element.token.literal.numeric) | 0017 | **numeric literal** | `term.lexical-element.token.literal.numeric` | A literal that writes a number. |
| [[5.1.11/1]](../spec/05-lexical-structure.md#term.lexical-element.token.literal.numeric.integer) | 0017 | **integer literal** | `term.lexical-element.token.literal.numeric.integer` | A numeric literal with no fraction and no exponent, written in decimal, hexadecimal, octal or binary. |
| [[5.1.12/1]](../spec/05-lexical-structure.md#term.lexical-element.token.literal.numeric.float) | 0017 | **float literal** | `term.lexical-element.token.literal.numeric.float` | A numeric literal with a fraction, an exponent or both, written in decimal. |
| [[5.1.13/1]](../spec/05-lexical-structure.md#term.lexical-element.token.literal.character) | 0019 | **character literal** | `term.lexical-element.token.literal.character` | A literal that writes one character, between apostrophes. |
| [[5.1.14/1]](../spec/05-lexical-structure.md#term.lexical-element.token.literal.string) | 0019 | **string literal** | `term.lexical-element.token.literal.string` | A literal that writes text, between quotation marks. |
| [[5.1.15/1]](../spec/05-lexical-structure.md#term.lexical-element.token.literal.octet) | 0019 | **octet literal** | `term.lexical-element.token.literal.octet` | A character or string literal followed by `B`. It writes numbers from 0 to 255 instead of text. |
| [[5.1.16/1]](../spec/05-lexical-structure.md#term.lexical-element.token.operator) | 0014 | **operator** | `term.lexical-element.token.operator` | A token made of operator characters that is not a keyword. |
| [[5.1.17/1]](../spec/05-lexical-structure.md#term.lexical-element.trivia) | 0014 | **trivia** | `term.lexical-element.trivia` | A lexical element that is discarded. |
| [[5.1.18/1]](../spec/05-lexical-structure.md#term.lexical-element.trivia.whitespace) | 0014 | **whitespace** | `term.lexical-element.trivia.whitespace` | Spaces and line ends. |
| [[5.1.19/1]](../spec/05-lexical-structure.md#term.lexical-element.trivia.comment) | 0014 | **comment** | `term.lexical-element.trivia.comment` | Text for a reader, beginning with `//`. |
| [[5.1.20/1]](../spec/05-lexical-structure.md#term.lexical-element.directive) | 0014 | **directive** | `term.lexical-element.directive` | A line beginning with `#` that tells lexical analysis what to do: which text to keep, or which line number to report. It is acted on and not kept. |
| [[5.1.21/1]](../spec/05-lexical-structure.md#term.lexical-element.directive.conditional) | 0021 | **conditional directive** | `term.lexical-element.directive.conditional` | A directive that chooses which text is kept: `#if`, `#else` or `#endif`. |
| [[5.1.22/1]](../spec/05-lexical-structure.md#term.lexical-element.directive.line) | 0021 | **line directive** | `term.lexical-element.directive.line` | A directive that changes the file name and line number reported for the lines after it. |
| [[5.1.23/1]](../spec/05-lexical-structure.md#term.lexical-element.directive.nowarn) | 0236 | **nowarn directive** | `term.lexical-element.directive.nowarn` | A file-scoped directive `#nowarn` taking one or more diagnostic code arguments (each written as a quoted alphanumeric code `"CLEF2003"`, bare alphanumeric word `CLEF2003`, quoted number `"2003"`, or bare number `2003`) to suppress active warning-severity diagnostics for the remainder of the source file. |

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[5.1.24/1]](../spec/05-lexical-structure.md#rule.lexical.source-is-utf8) | 0014 | `rule.lexical.source-is-utf8` | program | **SHALL** | [`CLEF2004`](../spec/diagnostics-catalog.md#CLEF2004) | A source file SHALL be encoded as UTF-8. |
| [[5.1.1/2]](../spec/05-lexical-structure.md#rule.lexical.longest-match) | 0014 | `rule.lexical.longest-match` | implementation | **SHALL** | — | Where more than one lexical element matches at a place in source text, the implementation SHALL form the longest. |
| [[5.1.17/2]](../spec/05-lexical-structure.md#rule.lexical.trivia-is-discarded) | 0014 | `rule.lexical.trivia-is-discarded` | implementation | **SHALL NOT** | — | The implementation SHALL NOT keep trivia as a token. |

### Diagnostics Index

| Code | Set | Key | Raised By | Meaning |
|---|---:|---|---|---|
| **[`CLEF2004`](../spec/diagnostics-catalog.md#CLEF2004)** | 0014 | `diag.lexical.not-utf8` | `rule.lexical.source-is-utf8` | A source file contains bytes that are not valid UTF-8. |

## 5.2 Whitespace and comments (`sec.lexical.trivia`)

### Grammar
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

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[5.2.2/1]](../spec/05-lexical-structure.md#rule.whitespace.no-tab) | 0018 | `rule.whitespace.no-tab` | program | **SHALL NOT** | [`CLEF2009`](../spec/diagnostics-catalog.md#CLEF2009) | A program SHALL NOT use a tab character as whitespace. |
| [[5.2.2/2]](../spec/05-lexical-structure.md#rule.comment.order-of-preference) | 0018 | `rule.comment.order-of-preference` | implementation | **SHALL** | — | Where source text outside a literal begins with `//`, the implementation SHALL form the first of these that matches: `doc-block-comment-start`; a line comment that begins `////`; `doc-line-comment`; `block-comment-start`; `end-of-line-comment`. *(exception to `rule.lexical.longest-match`)* |
| [[5.2.2/3]](../spec/05-lexical-structure.md#rule.comment.block-nests) | 0018 | `rule.comment.block-nests` | implementation | **SHALL** | — | The implementation SHALL end a block comment at the `block-comment-end` or `doc-block-comment-end` that balances the delimiter that began it, counting each block comment that begins inside it. |
| [[5.2.2/4]](../spec/05-lexical-structure.md#rule.comment.no-literal-inside) | 0018 | `rule.comment.no-literal-inside` | implementation | **SHALL NOT** | — | Inside a block comment, the implementation SHALL NOT form a literal. |
| [[5.2.2/5]](../spec/05-lexical-structure.md#rule.comment.shebang) | 0018 | `rule.comment.shebang` | implementation | **SHALL** | — | Where the first line of a source file begins with `#!`, the implementation SHALL treat that line as a comment. |

### Diagnostics Index

| Code | Set | Key | Raised By | Meaning |
|---|---:|---|---|---|
| **[`CLEF2009`](../spec/diagnostics-catalog.md#CLEF2009)** | 0018 | `diag.lexical.tab-character` | `rule.whitespace.no-tab` | A source file uses a tab character where whitespace is expected. |

## 5.3 Source documentation and lifecycle tags (`sec.lexical.documentation`)

### Vocabulary

| Anchor | Set | Term | Key | Definition |
|---|---:|---|---|---|
| [[5.3.1/1]](../spec/05-lexical-structure.md#term.doc-comment) | 0212 | **documentation comment** | `term.doc-comment` | A contiguous `///` line block or `///{ ... }///` block comment formatted in CommonMark Markdown and attached to an immediately following documentable declaration. |
| [[5.3.2/1]](../spec/05-lexical-structure.md#term.doc-lifecycle-tag) | 0212 | **lifecycle tag** | `term.doc-lifecycle-tag` | One of the closed five `@`-tag directives (`@group:`, `@deprecated:`, `@experimental:`, `@unlisted`, `@advanced`) scanned from an attached documentation comment during Pass 1a-doc without parsing Markdown. |

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[5.3.1/2]](../spec/05-lexical-structure.md#rule.doc-comment.attachment) | 0212 | `rule.doc-comment.attachment` | implementation | **SHALL** | — | The implementation SHALL attach a contiguous documentation comment to the immediately following documentable declaration (permitting retained `[<...>]` annotations between them with zero intervening blank lines or ordinary `//` comments), giving `signature` documentation precedence on sealed modules. |
| [[5.3.1/3]](../spec/05-lexical-structure.md#rule.doc-comment.parse-only-invariance) | 0212 | `rule.doc-comment.parse-only-invariance` | implementation | **SHALL NOT** | — | The implementation SHALL NOT allow documentation comment prose, Markdown, or lifecycle tags to alter type checking, Baker saturation, ProofKernel verdicts, or semantic and proof digests. |
| [[5.3.1/4]](../spec/05-lexical-structure.md#rule.doc-comment.markdown-only) | 0212 | `rule.doc-comment.markdown-only` | implementation | **SHALL** | — | The implementation SHALL interpret documentation comments as CommonMark Markdown with `@tag:` directives (with no XML documentation tags and no `//!`/`///!` inner-doc syntax) and auto-project contracts and verification verdicts solely from the settled program hypergraph. |
| [[5.3.2/2]](../spec/05-lexical-structure.md#rule.doc-tag.deprecated-warning) | 0212 | `rule.doc-tag.deprecated-warning` | program | **SHOULD NOT** | [`CLEF2003`](../spec/diagnostics-catalog.md#CLEF2003) | A program SHOULD NOT call or reference a declaration carrying a `/// @deprecated:` lifecycle tag. |
| [[5.3.2/3]](../spec/05-lexical-structure.md#rule.doc-tag.experimental-warning) | 0212 | `rule.doc-tag.experimental-warning` | program | **SHOULD NOT** | [`CLEF2002`](../spec/diagnostics-catalog.md#CLEF2002) | A program SHOULD NOT call or reference a declaration carrying a `/// @experimental:` lifecycle tag without acknowledging its experimental status. |

### Diagnostics Index

| Code | Set | Key | Raised By | Meaning |
|---|---:|---|---|---|
| **[`CLEF2002`](../spec/diagnostics-catalog.md#CLEF2002)** | 0212 | `diag.CCS8901` | `rule.doc-tag.experimental-warning` | A program references a declaration marked with `/// @experimental:`. |
| **[`CLEF2003`](../spec/diagnostics-catalog.md#CLEF2003)** | 0212 | `diag.CCS8902` | `rule.doc-tag.deprecated-warning` | A program references a declaration marked with `/// @deprecated:`. |

## 5.4 Identifiers (`sec.lexical.identifiers`)

### Grammar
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

## 5.5 Keywords (`sec.lexical.keywords`)

### Grammar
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

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[5.5.2/1]](../spec/05-lexical-structure.md#rule.keyword.word-is-not-identifier) | 0016 | `rule.keyword.word-is-not-identifier` | implementation | **SHALL** | — | Where text matches both `ident-keyword` and `ident`, the implementation SHALL form a word keyword. |
| [[5.5.2/2]](../spec/05-lexical-structure.md#rule.keyword.reserved-not-used) | 0016 | `rule.keyword.reserved-not-used` | program | **SHALL NOT** | [`CLEF2005`](../spec/diagnostics-catalog.md#CLEF2005) | A program SHALL NOT contain a reserved keyword, except where a symbolic keyword has the same spelling. |
| [[5.5.2/3]](../spec/05-lexical-structure.md#rule.keyword.contextual-is-identifier-elsewhere) | 0016 | `rule.keyword.contextual-is-identifier-elsewhere` | implementation | **SHALL** | — | Outside the position where the grammar names it, the implementation SHALL treat a contextual keyword as an ordinary identifier. |
| [[5.5.2/4]](../spec/05-lexical-structure.md#rule.keyword.signature-word) | 0190 | `rule.keyword.signature-word` | implementation | **SHALL** | — | The implementation SHALL treat `signature` as a word keyword (`gram.ident-keyword`) introducing module signatures, never as an unquoted identifier. |
| [[5.5.2/5]](../spec/05-lexical-structure.md#rule.keyword.legacy-symbolic-excluded) | 0197 | `rule.keyword.legacy-symbolic-excluded` | implementation | **SHALL** | — | The implementation SHALL recognize only `<@` and `@>` as quotation symbolic keywords, retain `:=` as a symbolic keyword for `ref` cell assignment, and exclude the retired tokens `_?`, `??`, `;;`, `<@@`, and `@@>` from the symbolic-keyword table. |

### Diagnostics Index

| Code | Set | Key | Raised By | Meaning |
|---|---:|---|---|---|
| **[`CLEF2005`](../spec/diagnostics-catalog.md#CLEF2005)** | 0016 | `diag.lexical.reserved-keyword` | `rule.keyword.reserved-not-used` | A program uses a spelling that the grammar sets aside. |

## 5.6 Numeric literals (`sec.lexical.numeric-literals`)

### Grammar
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

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[5.6.2/1]](../spec/05-lexical-structure.md#rule.literal.numeric.no-suffix) | 0017 | `rule.literal.numeric.no-suffix` | program | **SHALL NOT** | [`CLEF2006`](../spec/diagnostics-catalog.md#CLEF2006) | A program SHALL NOT contain text that matches `reserved-literal-format`: a numeric literal with identifier characters directly after it. |
| [[5.6.2/2]](../spec/05-lexical-structure.md#rule.literal.numeric.integer-before-range) | 0017 | `rule.literal.numeric.integer-before-range` | implementation | **SHALL** | — | Where `int` is directly followed by `..`, the implementation SHALL form an integer literal and then the symbolic keyword `..`. *(exception to `rule.lexical.longest-match`)* |

### Diagnostics Index

| Code | Set | Key | Raised By | Meaning |
|---|---:|---|---|---|
| **[`CLEF2006`](../spec/diagnostics-catalog.md#CLEF2006)** | 0017 | `diag.CCS8018` | `rule.literal.numeric.no-suffix` | A numeric literal has a suffix. |

## 5.7 Character and string literals (`sec.lexical.text-literals`)

### Grammar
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

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[5.7.2/1]](../spec/05-lexical-structure.md#rule.literal.octet.at-most-127) | 0019 | `rule.literal.octet.at-most-127` | program | **SHALL NOT** | [`CLEF2008`](../spec/diagnostics-catalog.md#CLEF2008) | An octet literal SHALL NOT contain a character above 127, other than one written as a trigraph. |
| [[5.7.2/2]](../spec/05-lexical-structure.md#rule.literal.string.line-continuation) | 0019 | `rule.literal.string.line-continuation` | implementation | **SHALL NOT** | — | Where a line inside a `string` ends with `\`, the implementation SHALL NOT include in the text that line end or the whitespace that begins the next line. |
| [[5.7.2/3]](../spec/05-lexical-structure.md#rule.literal.octet.trigraph-value) | 0085 | `rule.literal.octet.trigraph-value` | implementation | **SHALL** | — | In an octet literal, the implementation SHALL read a trigraph as the integer that its three decimal digits write. |
| [[5.7.2/4]](../spec/05-lexical-structure.md#rule.literal.octet.trigraph-at-most-255) | 0085 | `rule.literal.octet.trigraph-at-most-255` | program | **SHALL NOT** | [`CLEF2008`](../spec/diagnostics-catalog.md#CLEF2008) | An octet literal SHALL NOT contain a trigraph that writes an integer above 255. |
| [[5.7.2/5]](../spec/05-lexical-structure.md#rule.interpolated-string.balanced-holes) | 0182 | `rule.interpolated-string.balanced-holes` | implementation | **SHALL** | — | Inside each hole of an interpolated string (single-quoted `$"..."` or triple-quoted `$"""..."""`), the implementation SHALL lex arbitrary expressions using balanced `{` and `}` brace tracking across nested records, computation expressions, strings, and nested interpolated strings. |

### Diagnostics Index

| Code | Set | Key | Raised By | Meaning |
|---|---:|---|---|---|
| **[`CLEF2008`](../spec/diagnostics-catalog.md#CLEF2008)** | 0019 | `diag.lexical.octet-above-127` | `rule.literal.octet.at-most-127`, `rule.literal.octet.trigraph-at-most-255` | An octet literal contains a character that does not fit in one octet. |

## 5.8 Operators (`sec.lexical.operators`)

### Grammar
```ebnf
first-op-char := [!%&*+./<=>@^|~-]
op-char := first-op-char | [?:]
quote-op-left := '<@'
quote-op-right := '@>'
symbolic-op := '?' | '?<-' | first-op-char op-char* | quote-op-left | quote-op-right
```

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[5.8.2/1]](../spec/05-lexical-structure.md#rule.operator.keyword-wins) | 0020 | `rule.operator.keyword-wins` | implementation | **SHALL** | — | Where text matches both `symbolic-op` and a production for a keyword, the implementation SHALL form the keyword. |

## 5.9 Directives (`sec.lexical.directives`)

### Grammar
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

### Vocabulary

| Anchor | Set | Term | Key | Definition |
|---|---:|---|---|---|
| [[5.9.2/1]](../spec/05-lexical-structure.md#term.compilation-symbol) | 0021 | **compilation symbol** | `term.compilation-symbol` | A name that is either defined or not defined for one compilation. In the condition of a conditional directive it is true where it is defined. |
| [[5.9.3/1]](../spec/05-lexical-structure.md#term.source-location-literal) | 0236 | **source-location literal** | `term.source-location-literal` | One of the three compile-time identifier replacements `__LINE__` (`int`), `__SOURCE_FILE__` (`string`), and `__SOURCE_DIRECTORY__` (`string`), resolved from the source position and any active line directive. |

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[5.9.4/1]](../spec/05-lexical-structure.md#rule.directive.conditional.alone-on-line) | 0021 | `rule.directive.conditional.alone-on-line` | program | **SHALL NOT** | [`CLEF2001`](../spec/diagnostics-catalog.md#CLEF2001) | A program SHALL NOT put anything on the line of a conditional directive except whitespace before it, and whitespace and one line comment after it. |
| [[5.9.4/2]](../spec/05-lexical-structure.md#rule.directive.conditional.keeps-one-branch) | 0021 | `rule.directive.conditional.keeps-one-branch` | implementation | **SHALL** | — | The implementation SHALL keep the text between an `if-directive` and its `else-directive` or `endif-directive` where the condition is true, and the text between the `else-directive` and the `endif-directive` where it is false; the other text is discarded. |
| [[5.9.4/3]](../spec/05-lexical-structure.md#rule.directive.conditional.discarded-text) | 0021 | `rule.directive.conditional.discarded-text` | implementation | **SHALL** | — | Inside text that a conditional directive discards, the implementation SHALL recognize conditional directives only: a literal or a comment there hides nothing. |
| [[5.9.4/4]](../spec/05-lexical-structure.md#rule.directive.line.applies-to-next-line) | 0021 | `rule.directive.line.applies-to-next-line` | implementation | **SHALL** | — | The implementation SHALL report the line after a line directive under the line number the directive gives, and under the file name where it gives one. |
| [[5.9.2/2]](../spec/05-lexical-structure.md#rule.compilation-symbol.builtins) | 0221 | `rule.compilation-symbol.builtins` | implementation | **SHALL** | — | The implementation SHALL recognize the built-in compilation symbols `FIDELITY` (defined for every compilation whose target is not JSIR) and `COMPILED` (defined for every source file compiled as part of a project, and not for a standalone script file). |
| [[5.9.4/5]](../spec/05-lexical-structure.md#rule.directive.conditional.balanced) | 0221 | `rule.directive.conditional.balanced` | program | **SHALL NOT** | [`CLEF2011`](../spec/diagnostics-catalog.md#CLEF2011) | A program SHALL NOT contain an unclosed `#if` conditional directive, a second `#else` within one `#if`, or a `#else` or `#endif` with no matching enclosing `#if` in the same file. |
| [[5.9.2/3]](../spec/05-lexical-structure.md#rule.directive.conditional.declared-symbol) | 0221 | `rule.directive.conditional.declared-symbol` | program | **SHALL NOT** | [`CLEF2010`](../spec/diagnostics-catalog.md#CLEF2010) | A program SHALL NOT test a compilation symbol in a `#if` conditional directive that is neither a compiler-supplied built-in (`FIDELITY`, `COMPILED`), declared in known_defines, nor defined via defines or a command-line option. |
| [[5.9.4/6]](../spec/05-lexical-structure.md#rule.directive.conditional.eval) | 0221 | `rule.directive.conditional.eval` | implementation | **SHALL** | — | The implementation SHALL evaluate the condition of a `#if` conditional directive ignoring horizontal whitespace around `(`, `)`, `!`, `&&`, and `\|\|`, with `!` binding tighter than `&&` and `&&` tighter than `\|\|`, treating each allowed compilation symbol as `true` when defined for the compilation and `false` otherwise. |
| [[5.9.3/2]](../spec/05-lexical-structure.md#rule.source-location.literals) | 0236 | `rule.source-location.literals` | implementation | **SHALL** | — | The implementation SHALL replace the source-location literals `__LINE__`, `__SOURCE_FILE__`, and `__SOURCE_DIRECTORY__` at compile time with pure constant literals of static types `int`, `string`, and `string` respectively, reflecting the file identity and 1-based line number adjusted by any preceding line directive. |
| [[5.9.4/7]](../spec/05-lexical-structure.md#rule.directive.nowarn.code-forms) | 0236 | `rule.directive.nowarn.code-forms` | implementation | **SHALL** | — | In a nowarn directive, the implementation SHALL accept one or more diagnostic code arguments each written as a string literal (`"CLEF2003"`), bare alphanumeric identifier (`CLEF2003`), quoted integer (`"2003"`), or bare integer literal (`2003`), normalizing bare and quoted numeric arguments to the `CLEF` prefix before validation. |
| [[5.9.4/8]](../spec/05-lexical-structure.md#rule.directive.nowarn.warnings-only) | 0236 | `rule.directive.nowarn.warnings-only` | program | **SHALL NOT** | [`CLEF2012`](../spec/diagnostics-catalog.md#CLEF2012) | A program SHALL NOT name an error-severity, unknown, or retired diagnostic code in any spelling accepted by a nowarn directive (only active warning-severity codes are eligible for suppression). |

### Diagnostics Index

| Code | Set | Key | Raised By | Meaning |
|---|---:|---|---|---|
| **[`CLEF2001`](../spec/diagnostics-catalog.md#CLEF2001)** | 0021 | `diag.lexical.directive-not-alone` | `rule.directive.conditional.alone-on-line` | Something other than whitespace and one line comment is on the line of a conditional directive. |
| **[`CLEF2011`](../spec/diagnostics-catalog.md#CLEF2011)** | 0221 | `diag.lexical.directive-unbalanced` | `rule.directive.conditional.balanced` | A `#if` directive has no matching `#endif` in the same file, has more than one `#else`, or a `#else` or `#endif` appears with no enclosing `#if`. |
| **[`CLEF2010`](../spec/diagnostics-catalog.md#CLEF2010)** | 0221 | `diag.lexical.compilation-symbol-undeclared` | `rule.directive.conditional.declared-symbol` | A compilation symbol tested in `#if` is neither a compiler-supplied built-in (`FIDELITY`, `COMPILED`), listed in `[compilation] known_defines`, nor defined via `[compilation] defines` or a command-line option. |
| **[`CLEF2012`](../spec/diagnostics-catalog.md#CLEF2012)** | 0236 | `diag.directive.invalid-nowarn` | `rule.directive.nowarn.warnings-only` | A `#nowarn` directive names an error-severity, unknown, or retired diagnostic code. |

## 5.10 The offside rule (`sec.lexical.offside`)

### Grammar
```ebnf
inserted-token := '$in' | '$begin' | '$end' | '$sep' | '$app' | '$tyapp'
```

### Vocabulary

| Anchor | Set | Term | Key | Definition |
|---|---:|---|---|---|
| [[5.10.2/1]](../spec/05-lexical-structure.md#term.offside-line) | 0022 | **offside line** | `term.offside-line` | A column that later tokens are measured against. A token sets it: for example, the first token after the `=` of a `let`. |
| [[5.10.3/1]](../spec/05-lexical-structure.md#term.offside-context) | 0022 | **offside context** | `term.offside-context` | One entry on the stack that is kept while tokens are read for indentation. It has a kind and an offside line. |
| [[5.10.4/1]](../spec/05-lexical-structure.md#term.offside-context.sequence-block) | 0022 | **sequence block** | `term.offside-context.sequence-block` | An offside context for a sequence of items that begin in the same column. |
| [[5.10.5/1]](../spec/05-lexical-structure.md#term.offside-limit) | 0022 | **offside limit** | `term.offside-limit` | The rightmost offside line among the offside contexts on the stack. |
| [[5.10.6/1]](../spec/05-lexical-structure.md#term.permitted-undentation) | 0022 | **permitted undentation** | `term.permitted-undentation` | A stated case in which a token is to the left of the offside limit and no offside context is closed. |
| [[5.10.7/1]](../spec/05-lexical-structure.md#term.inserted-token) | 0022 | **inserted token** | `term.inserted-token` | A token that is added while tokens are read for indentation. It has no text in the source. |

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[5.10.4/2]](../spec/05-lexical-structure.md#rule.offside.file-starts-a-block) | 0022 | `rule.offside.file-starts-a-block` | implementation | **SHALL** | — | At the start of a source file the implementation SHALL push a sequence block whose offside line is the column of the first token. |
| [[5.10.2/2]](../spec/05-lexical-structure.md#rule.offside.line-pushes-context) | 0022 | `rule.offside.line-pushes-context` | implementation | **SHALL** | — | Where a token sets an offside line, the implementation SHALL push an offside context with that line. |
| [[5.10.5/2]](../spec/05-lexical-structure.md#rule.offside.left-of-limit-closes) | 0022 | `rule.offside.left-of-limit-closes` | implementation | **SHALL** | — | Where a token is to the left of the offside limit, the implementation SHALL close offside contexts, innermost first, until it is not, unless a permitted undentation applies. |
| [[5.10.4/3]](../spec/05-lexical-structure.md#rule.offside.sequence-block.begin) | 0022 | `rule.offside.sequence-block.begin` | implementation | **SHALL** | — | Where a sequence block is pushed, other than the one at the start of the file, the implementation SHALL insert `$begin`. |
| [[5.10.4/4]](../spec/05-lexical-structure.md#rule.offside.sequence-block.separator) | 0022 | `rule.offside.sequence-block.separator` | implementation | **SHALL** | — | Where a token on the second or a later line of a sequence block is exactly on its offside line, the implementation SHALL insert `$sep` before it. |
| [[5.10.4/5]](../spec/05-lexical-structure.md#rule.offside.sequence-block.end) | 0022 | `rule.offside.sequence-block.end` | implementation | **SHALL** | — | Where a sequence block is closed, other than the one at the start of the file, the implementation SHALL insert `$end`. |
| [[5.10.5/3]](../spec/05-lexical-structure.md#rule.offside.nothing-to-close) | 0022 | `rule.offside.nothing-to-close` | program | **SHALL NOT** | [`CLEF2007`](../spec/diagnostics-catalog.md#CLEF2007) | A program SHALL NOT place a token to the left of the offside limit where no offside context can be closed. |

### Diagnostics Index

| Code | Set | Key | Raised By | Meaning |
|---|---:|---|---|---|
| **[`CLEF2007`](../spec/diagnostics-catalog.md#CLEF2007)** | 0022 | `diag.CCS0058` | `rule.offside.nothing-to-close` | A token is to the left of the offside limit and no offside context can be closed. |
