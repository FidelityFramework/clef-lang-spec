---
title: "Lexical Analysis"
weight: 30
category: Language
status: normative
---

Lexical analysis converts an input stream of Unicode characters into a stream of tokens by iteratively
processing the stream. If more than one token can match a sequence of characters in the source file,
lexical processing always forms the longest possible lexical element. Some tokens, such as `block-comment-start`, are discarded after processing as described later in this section.

## Whitespace

Whitespace consists of spaces and newline characters.

```fsgrammar
regexp whitespace = ' '+
regexp newline = '\n' | '\r' '\n'
token whitespace-or-newline = whitespace | newline
```

Whitespace tokens `whitespace-or-newline` are discarded from the returned token stream.

## Comments

All Clef comments share the single `//` prefix with orthogonal line and nestable block forms:

```fsgrammar
token doc-block-comment-start = "///{"
token doc-block-comment-end   = "}///"
token doc-line-comment        = "///" (not ("/" | "{")) [^'\n' '\r']*
token block-comment-start     = "//{"
token block-comment-end       = "}//"
token end-of-line-comment     = "//" [^'\n' '\r']*
```

When the input stream matches `//` outside a string or character literal, longest-match dispatch selects `///{` (nestable doc block comment), `////` (ordinary line comment), `///` (doc line comment), `//{` (nestable block comment), or `//` (ordinary line comment). Inside an active block comment (`depth >= 1`), the lexer scans strictly for balanced `///{`, `//{`, `}///` (checked before `}//`), and `}//` delimiters without tokenizing embedded string or character literals; apostrophes and quotes inside block comments never trigger unclosed-string errors. Legacy `(* ... *)` and `(** ... *)` comments are retired, leaving `(*)` and `(**)` free as ordinary symbolic operators.

For compilation, all comment tokens are discarded from the lexical stream with zero AST or PHG allocation. The single, closed exception is the Pass 1a-doc structured-tag scan ([Source Documentation](source-documentation.md)): for a doc block attached to a declaration, CCS reads only lines whose first non-space byte is `@` and matches only the five discovery/lifecycle prefixes `@group:`, `@deprecated:`, `@experimental:`, `@unlisted`, and `@advanced`, recording them as `DocAttr` metadata. Free-form documentation prose remains non-semantic trivia and never alters `SemanticRealizationDigest` or `CanonicalProofSupportDigest` ([Source Documentation §1](source-documentation.md#1-scope-and-design-principles)). For documentation attachment, Markdown content, `@`-tags, intra-doc symbol links, ProofKernel auto-projection, and `FileDocs` / `clef.doc.v1` extraction, see [Source Documentation, Unified Comments, and Proof Projection](source-documentation.md).

## Conditional Compilation

The conditional directives `#if`, `#else` and `#endif` select source text for a compilation.

```fsgrammar
regexp if-expression-text = [^\n\r]*
token if-directive = "#if" whitespace if-expression-text
token else-directive = "#else"
token endif-directive = "#endif"

if-expression-term =
    ident-text
    '(' if-expression ')'

if-expression-neg =
    if-expression-term
    '!' if-expression-term

if-expression-and = if-expression-neg ( '&&' if-expression-neg )*
if-expression-or = if-expression-and ( '||' if-expression-and )*
if-expression = if-expression-or
```

A conditional directive shall occupy a separate line. Only whitespace may precede the `#`.
The directive name shall immediately follow the `#`. Only whitespace and at most one
single-line comment may follow the directive (`CLEF2001`).

Each `#if` shall have a matching `#endif` in the same file and at most one `#else`.
A program shall not contain an unmatched `#else` or `#endif` (`CLEF2011`).
Conditional directives may nest.

The implementation shall recognize two built-in compilation symbols.
`FIDELITY` is defined for every target except `jsir`. `COMPILED` is defined for
source files compiled as part of a project and is undefined for a standalone
`.clefx` script.

In the `[compilation]` section of the `.fidproj` file, `known_defines` declares
symbols and `defines` defines symbols for the compilation. The implementation
shall also accept definitions supplied by `--define`.

A program shall not test a symbol in `#if` unless it is a built-in symbol, is listed in
`known_defines` or is defined by `defines` or `--define` (`CLEF2010`).
The implementation shall evaluate a defined symbol as `true` and any other declared
symbol as `false`. Both built-in symbols remain declared when undefined.

The implementation shall parse the condition as an `if-expression`, ignoring horizontal
whitespace around `(`, `)`, `!`, `&&` and `||`. Negation binds more tightly than conjunction,
which binds more tightly than disjunction. Parentheses override this precedence.

The implementation shall retain only the branch selected by the condition.
A true condition selects the text from `#if` to its `#else` or `#endif`. A false
condition selects the text from the corresponding `#else` to `#endif`, or no text
if there is no `#else`. In discarded text the implementation shall recognize only
conditional directives. Strings and comments in that text do not hide nested
directives.

**EXAMPLE 1**  For a `cpu` project with `DEBUG` defined and `TRACE` declared but undefined,
`#if FIDELITY && DEBUG` selects its first branch and `#if !DEBUG || TRACE` does not.
If `DEUBG` is undeclared, `#if DEUBG` produces `CLEF2010`.

<a id="nowarn"></a>
**Warning suppression**

```fsgrammar
token nowarn-directive = "#nowarn" whitespace nowarn-code ( whitespace nowarn-code )*
nowarn-code = string | ident-text | int-literal
```

The implementation shall accept one or more diagnostic codes in a `#nowarn`
directive. Each argument may be a quoted alphanumeric code, a bare alphanumeric
identifier, a quoted integer or a bare integer literal. The implementation shall
prefix quoted and bare numeric codes with `CLEF` before validation.

A program shall name only active warning codes in `#nowarn`. The implementation
shall reject an error code, an unknown code or a retired code in any of the four
forms (`CLEF2012`). It shall suppress each named warning from the directive to the
end of the current source file. A suppressed warning does not stop compilation
when `--warnaserror` is in effect.

**EXAMPLE 2**  The following four directives are equivalent. Each suppresses the
deprecation warning for the rest of its file.

```clef
#nowarn "CLEF2003"
#nowarn CLEF2003
#nowarn "2003"
#nowarn 2003
```

**EXAMPLE 3**  `#nowarn "CLEF2002" 2003` suppresses the experimental and deprecation
warnings. `#nowarn 3049` produces `CLEF2012` because `CLEF3049` is an error.
`#nowarn "CLEF9999"` produces `CLEF2012` because that code is unknown.

## Semantic Invariance of Trivia and Source Offsets

Edits to `whitespace-or-newline` and comment tokens between tokens, outside
string, character, and byte-array literals, are non-semantic trivia when they
leave indentation structure, enclosing module headers, `#if` evaluations, and
multi-line string and comment lexical carry states unchanged, leave the token
stream produced by lexical filtering unchanged apart from source positions, and
do not change the expanded value of any construct whose expanded value depends on
its source location (such as `__LINE__`, `__SOURCE_FILE__`, or `__SOURCE_DIRECTORY__`).
The token stream condition includes high-precedence application `$app` and
type-application `$tyapp` insertion (see [Lexical Filtering](lexical-filtering.md#high-precedence-application)
and [type applications](lexical-filtering.md#lexical-analysis-of-type-applications)),
`ADJACENT_PREFIX_OP` marking and `-` numeric-literal merging (see
[post-filtering of adjacent prefix tokens](#post-filtering-of-adjacent-prefix-tokens)),
and offside-rule token insertion. Any edit that alters the post-filtering token
stream apart from source positions is a semantic edit. Such trivia edits MAY
shift `SourceRange` diagnostic coordinates and SHALL update syntax-derived
documentation projections as applicable. They SHALL NOT change resolved types,
Baker semantic elaboration, `SemanticRealizationDigest`, or
`CanonicalProofSupportDigest` (see [Program Hypergraph §5.1](program-hypergraph.md#51-scoped-re-evaluation-and-witness-authorization)).

An edit that changes the expanded value of any construct whose expanded value
depends on its source location (such as `__LINE__`, `__SOURCE_FILE__`, or
`__SOURCE_DIRECTORY__`) changes the expanded literal or value in the region body
and is therefore a semantic edit.
It SHALL update `SemanticRealizationDigest` and, when that value participates in
an obligation, `CanonicalProofSupportDigest`.

## Identifiers and Keywords

Identifiers follow the specification in this section.

```fsgrammar
regexp digit-char = [0-9]
regexp letter-char = '\Lu' | '\Ll' | '\Lt' | '\Lm' | '\Lo' | '\Nl'
regexp connecting-char = '\Pc'
regexp combining-char = '\Mn' | '\Mc'
regexp formatting-char = '\Cf'

regexp ident-start-char =
    | letter-char
    | _

regexp ident-char =
    | letter-char
    | digit-char
    | connecting-char
    | combining-char
    | formatting-char
    | '
    | _

regexp ident-text = ident-start-char ident-char *
token ident =
    | ident-text For example, myName1
    | `` ( [^'`' '\n' '\r' '\t'] | '`' [^ '`' '\n' '\r' '\t'] )+ ``
         example, ``value.with odd#name``
```

Any sequence of characters that is enclosed in double-backtick marks (` `` `` `), excluding newlines,
tabs, and double-backtick pairs themselves, is treated as an identifier. An identifier naming a type,
union type case, module or namespace shall not contain any of the following characters, even inside
double-backtick marks.

```fsgrammar
'.', '+', '$', '&', '[', ']', '/', '\\', '*', '\"', '`'
```

Input files shall be encoded as UTF-8. The character classes `\Lu`, `\Ll`, `\Lt`,
`\Lm`, `\Lo`, `\Nl`, `\Pc`, `\Mn`, `\Mc` and `\Cf` denote the corresponding
Unicode general categories.

The following identifiers are treated as keywords of the Clef language:

```fsgrammar
token ident-keyword =
    and as begin check decreases do done eager elif else end ensure
    false for fun function if in inline internal invariant lazy let
    match member module mutable of open or
    private prove public rec require return static struct then
    true type use val when while with yield
```

The following identifiers are reserved:

```fsgrammar
token reserved-ident-keyword =
    break continue finally tailcall try
```

CCS shall reject `try`, `finally` and `exception` with `CCS8300`
([Error Handling](error-handling.md)) and `null` with `NullLiteralDisallowed`
([FFI Boundary Semantics](ffi-boundary.md)). Neither `exception` nor `null` is a
keyword or a reserved identifier. The identifiers `break`, `continue` and
`tailcall` are reserved for continuation constructs.

The implementation shall treat `abstract`, `base`, `class`, `const`, `default`,
`delegate`, `downcast`, `downto`, `extern`, `fixed`, `global`, `inherit`, `interface`,
`namespace`, `new`, `override`, `sig`, `to`, `upcast` and `void` as ordinary identifiers.

The following identifiers are not reserved:

```fsgrammar
token ident =
    atomic constructor functor measure method
    object recursive volatile
```

**Contextual modifiers and traits.** The 47 keywords in `ident-keyword`
are unchanged. The binding modifiers `literal` and `gradeZero` (between `let`/`val` and the bound name), the field
modifier `volatile` (after `mutable`), the trailing field modifier `offset`
(after `with` in a field declaration), the top-level declaration keyword `signature`
(`signature Name = ... end` or standalone `signature ... end`, [Namespace and Module Signatures](namespace-and-module-signatures.md)),
and every `camelCase` type or module trait name (after `:`
in a `type` or `module` header, for example `noCopy`, `ceBuilder`, `gradeZero`) are
**contextual** and remain ordinary identifiers everywhere else (`let literal = "ok"`,
`let offset = 4`, `let signature = 0`, and `let ceBuilder = true` are valid). The trait `struct` and the
inline parameter type form `inline 'A -> 'B` reuse the existing `struct` and `inline`
keywords. The symbolic keyword `[< >]` remains for the retained attribute set
([Special Attributes and Types](special-attributes-and-types.md)).

**Dimensions and measures.** `dimension` and
`measure` are contextual **declaration** keywords (at module or signature declaration head position:
`dimension Length`, `measure km : Length = 1000 * m`) and contextual **generic-parameter sort**
keywords (inside `<...>` immediately before a `typar`: `<dimension 'D>`, `<measure 'U : 'D>`). Both are
recognized with LL(2) lookahead and remain ordinary identifiers everywhere else
(`let measure = sensor.read ()` and a record field named `dimension` are valid). See
[Units of Measure](units-of-measure.md).

**Basis and frame declarations.** `basis` and `frame`
are contextual **declaration** keywords (at module, `algebra`, and `signature ... end` declaration head
position: `basis North, East, Up : Length (+)`, `frame ENU = (East, North, Up)`) and contextual
**generic-parameter sort** keywords (inside `<...>` immediately before a `typar`: `<basis 'B>`,
`<frame 'F>`); `algebra` is likewise a contextual declaration keyword. All three are recognized with
LL(2) lookahead and remain ordinary identifiers everywhere else (`let frame = video.next ()` and a
record field named `basis` are valid). See [Grade Discipline §8](grade-discipline.md#8-basis-declarations-dimensioned-algebras-and-coordinate-frames).

**Axis declarations.** `axis` is a contextual **declaration**
keyword (at module and `signature ... end` declaration head position: `axis t : Time`,
`axis gx = basis North`) and a contextual **generic-parameter sort** keyword (inside `<...>` immediately
before a `typar`: `<axis 'A>`). It is recognized with LL(2) lookahead and remains an ordinary identifier
everywhere else (`let axis = -1` and a record field named `axis` are valid). See
[NTU Dimensional Architecture §7.4](ntu-dimensional-architecture.md#74-signal-and-named-tensor-axes-rfc-0014).

The following token forms are reserved, except when they are part of a symbolic keyword ([§](lexical-analysis.md#symbolic-keywords)).

```fsgrammar
token reserved-ident-formats =
    | ident-text ( '!' | '#')
```

In grammar productions, the spelling of a keyword denotes its token.

## Strings and Characters

String literals may be specified for two types:

- Unicode strings, type `string` (a UTF-8 `memref<?xi8>` view per [Native Type Mappings](native-type-mappings.md))
- Octet-ranged integer arrays, type `array<int>` with element range `[0, 255]` (settled to 8-bit `i8` storage per [NTU Types §4.1](ntu-types.md))

A verbatim string treats `\` as a literal character. An ordinary string may
contain Unicode characters directly, including identifiers such as `abc`,
or use escapes such as `\u0041bc` (`Abc`) and decimal trigraphs such as `\067` (`C`).

```fsgrammar
regexp escape-char = '\' ["\'ntbrafv]
regexp non-escape-chars = '\' [^"\'ntbrafv]
regexp simple-char-char =
    | (any char except '\n' '\t' '\r' '\b' '\a' '\f' '\v' ' \ ")

regexp unicodegraph-short = '\' 'u' hexdigit hexdigit hexdigit hexdigit
regexp unicodegraph-long =  '\' 'U' hexdigit hexdigit hexdigit hexdigit
                                    hexdigit hexdigit hexdigit hexdigit

regexp trigraph = '\' digit-char digit-char digit-char

regexp char-char =
    | simple-char-char
    | escape-char
    | trigraph
    | unicodegraph-short

regexp simple-string-char = any char except '\n', '\r', '\' and '"'

regexp string-char =
    | simple-string-char
    | escape-char
    | non-escape-chars
    | trigraph
    | unicodegraph-short
    | unicodegraph-long
    | newline

regexp string-elem =
    | string-char
    | '\' newline whitespace *

token char = ' char-char '
token string = " string-elem * "

regexp verbatim-string-char =
    | simple-string-char
    | non-escape-chars
    | newline
    | \
    | ""

token verbatim-string = @" verbatim-string-char * "

token octetchar = ' ( simple-or-escape-char | trigraph ) 'B
token octetarray = " ( string-char | trigraph ) * "B
token verbatim-octetarray = @" verbatim-string-char * "B
token simple-or-escape-char = escape-char | simple-char
token simple-char = any char except newline,return,tab,backspace,',\,"

regexp triple-quoted-string-char = any char that does not start the delimiter """
token triple-quoted-string = """ triple-quoted-string-char * """
```

The value of a string token is the concatenation of the Unicode characters
denoted by its `string-elem` elements. The escape `\n` denotes a newline.
A backslash at the end of a line suppresses the newline and any leading
whitespace on the next line. The following binding gives `s` the value `"abcdef"`.

```fsharp
let s = "abc\
    def"
```

Without the backslash, the newline and indentation are part of the string.

```fsharp
let s = "abc
    def"
```

Here `s` has the value `"abc\010    def"`, where `\010` denotes U+000A.

The prefix `@` introduces a verbatim string. In this example the backslash
between `abc` and `def` is part of the value.

```fsharp
let s = @"abc\def"
```

String-like and character-like literals can also be specified for octet-ranged `array<int>` (`[0, 255]`, settled to 8-bit `i8` elements per [NTU Types §4.1](ntu-types.md)).
Direct characters in octet literals SHALL have codepoint `0`–`127`; octet values `128`–`255` are written exclusively using a decimal trigraph (`\128` through `\255`, e.g., `'\255'B` or `"\255\000"B`). Non-ASCII characters above 127 written directly in an octet literal are rejected.

Triple quotation marks (`"""`) delimit a verbatim string that can contain
embedded quotation marks, as in this XML fragment.

```fsharp
let catalog = """
<book id="book">
    <title>Clef</title>
</book>
"""
```

### Interpolated Strings

Interpolated strings embed Clef expressions directly inside single-quoted (`$"..."`) or triple-quoted (`$"""..."""`) string literals:

```fsgrammar
token interp-string-full =
    $" interp-string-char* "
  | $""" interp-triple-char* """

token interp-string-start =
    $" interp-string-char* {
  | $""" interp-triple-char* {

token interp-string-mid =
    } interp-string-char* {
  | } interp-triple-char* {

token interp-string-end =
    } interp-string-char* "
  | } interp-triple-char* """
```

1. **Escaped Braces:** Inside interpolated string literal segments, `{{` denotes a literal `{` character and `}}` denotes a literal `}` character.
2. **Balanced Hole Expressions:** Each `{ expr }` hole lexes arbitrary Clef expressions using balanced `{ ... }` brace tracking (supporting nested record literals `{ a = 1 }`, nested computation expressions, nested strings, and nested interpolated strings `$"outer {$"inner {x}"}"`).
3. **Triple-Quoted Interpolated Strings (`$"""..."""`):** Interpret literal `"` quotes and newlines verbatim without requiring `\"` escapes, terminating only at three consecutive `"""` quotes outside a hole.

## Symbolic Keywords

The following symbolic or partially symbolic character sequences are treated as keywords:

```fsgrammar
token symbolic-keyword =
    let! and! use! do! yield! return! match! while!
    | -> <- . : ( ) [ ] [< >] [| |] { }
    ' # :?> :? :> .. :: := ;; ; =
    _? ?? <@ @> <@@ @@>
```

The lexer recognizes `:?>`, `:?` and `:>` solely for diagnosis. The implementation shall diagnose runtime type tests and casts using these tokens (`CCS8500`, [Closed-Set Type Constraints](closed-set-type-constraints.md)). Clef has no subtyping or runtime type tests.

The following symbols are reserved:

```fsgrammar
token reserved-symbolic-sequence =
    ~ `
```

## Symbolic Operators

The implementation shall select the longest matching lexical element. If the same
text matches both `symbolic-op` and a [keyword](#symbolic-keywords), including a
reserved keyword, it shall form the keyword.

```fsgrammar
regexp first-op-char = !%&*+-./<=>@^|~
regexp op-char = first-op-char | [?:]

token quote-op-left =
    | <@ <@@

token quote-op-right =
    | @> @@>

token symbolic-op =
    | ?
    | ?<-
    | first-op-char op-char *
    | quote-op-left
    | quote-op-right
```

Only `?` and `?<-` start with `?`. The delimiters `quote-op-left` and `quote-op-right`
occur in [quoted expressions](expressions.md#quoted-expressions).

**EXAMPLE**  `->` is a keyword and `->>` is an operator. The spelling `~` is reserved,
whereas `~~~`, `&&&` and `|||` are operators.

[Basic Grammar Elements](basic-grammar-elements.md#precedence-of-symbolic-operators-and-patternexpression-constructs)
specifies operator precedence and associativity.

## Numeric Literals

Numeric literals denote values of the bare integer kind (`int`) or bare real kind (`float`) at dimensionless measure `1` with point range `[v, v]`. Width and representation are derived from hypergraph range analysis and platform boundaries, never written as literal suffixes ([Width Inference §7](width-inference.md), [NTU Types §2.2](ntu-types.md)); width-bearing suffixes (`y`, `uy`, `s`, `us`, `l`, `ul`, `u`, `n`, `un`, `L`, `UL`, `uL`, `f`, `F`, `lf`, `LF`, `M`, `m`, `I`, `Q`, `R`, `Z`, `N`, `G`) are rejected with `CLEF2006`.

The lexical specification of numeric literals is as follows:

```fsgrammar
regexp digit = [0-9]
regexp hexdigit = digit | [A-F] | [a-f]
regexp octaldigit = [0-7]
regexp bitdigit = [0-1]

regexp int =
    | digit+                                     For example, 34
    | int _ int                                  For example, 123_456_789

regexp hexint =
    | hexdigit+                                  For example, 1f
    | hexint _ hexint                            For example, abc_456_78

regexp octalint =
    | octaldigit+                                For example, 34
    | octalint _ octalint                        For example, 123_4_711

regexp bitint =
    | bitdigit+                                  For example, 11
    | bitint _ bitint                            For example, 1110_0101_0100

regexp xint =
    | 0 (x|X) hexint                             For example, 0x22_1f
    | 0 (o|O) octalint                           For example, 0o42
    | 0 (b|B) bitint                             For example, 0b10010

token int-literal = int | xint

token float-literal =
    | int . int?
    | int (. int?)? (e|E) (+|-)? int
```

### Post-filtering of Adjacent Prefix Tokens

The `-` token introduces a negative integer such as `-3`. The following rules apply to post-filtering of the token stream.

- If the token stream contains the adjacent tokens `- token`:

  If `token` is a constant numeric literal, the pair of tokens is merged. For example, adjacent tokens
  `-` and `3` becomes the single token `-3`. Otherwise, the tokens remain separate. However the `-`
  token is marked as an `ADJACENT_PREFIX_OP` token.

  This rule does not apply to the sequence `token1 - token2`, if all three tokens are adjacent and
  `token1` is a terminating token from expression forms that have lower precedence than the
  grammar production `expr = MINUS expr`.

  For example, the `-` and `b` tokens in the following sequence are not merged if all three tokens
  are adjacent:

```fsharp
    a-b
```

- Otherwise, the usual grammar rules apply to the uses of `-` and `+`, with an addition for
  `ADJACENT_PREFIX_OP`:

```fsgrammar
  expr = expr MINUS expr
      | MINUS expr
      | ADJACENT_PREFIX_OP expr
```

### Post-filtering of Integers Followed by Adjacent “..”

Tokens of the form

```fsgrammar
token intdotdot = int..
```

such as `34..` are post-filtered to two tokens: one `int` and one `symbolic-keyword` , “`..`”.

This rule allows “`..`” to immediately follow an integer. This construction is used in expressions of the
form `[for x in 1..2 -> x + x ]`. Without this rule, the longest-match rule would consider this
sequence to be a floating-point number followed by a “`.`”.

### Reserved Numeric Literal Forms

The following numeric literal token forms are reserved:

```fsgrammar
token reserved-literal-formats =
    | (int-literal | float-literal) ident-char+
```

### Shebang

A shebang (`#!`) may appear at the beginning of a Clef source file and is treated
as a comment by the lexer. Under the Unix convention, the operating system uses
such a line to select a program when executing a script.

## Line Directives

Line directives set the source positions used in diagnostics, debugging symbols,
quoted expressions and [source-location literals](#identifier-replacements).

```fsgrammar
token line-directive =
    ( '#' | '#line' ) whitespace int ( whitespace ( string | verbatim-string ) )~opt
```

The implementation shall number the first line of a file 1. It shall apply the
line number and any file name in a line directive to the line immediately following
the directive. Line numbers increase by one on each subsequent line unless reset
by another line directive.

## Hidden Tokens

[Lexical filtering](lexical-filtering.md) specifies the insertion of hidden tokens, the replacement of existing tokens and the augmented grammar rules that account for these tokens.

## Identifier Replacements

The implementation shall replace each source-location identifier at compile time
with a pure constant literal of the indicated type. These literals are valid in
executable expressions and erased contracts.

| Identifier | Static type | Value |
| --- | --- | --- |
| `__SOURCE_DIRECTORY__` | `string` | Directory containing the current source file, as a verbatim string. |
| `__SOURCE_FILE__` | `string` | Name of the current source file, as a verbatim string. |
| `__LINE__` | `int` | One-based line number of the identifier. |

The implementation shall apply any preceding [line directive](#line-directives)
when determining the file identity and line number. In the absence of a file name
from a directive, the source identity supplied to the compiler applies. Relative
source names are resolved against the compilation's source base directory.
Interactive submissions shall supply an explicit source identity.

**EXAMPLE**  The value of `loc` is `"file.clef:42"`. The type of `dir` is `string`.

```clef
#line 42 "file.clef"
let loc = $"{__SOURCE_FILE__}:{__LINE__}"
let dir : string = __SOURCE_DIRECTORY__
```
