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

For compilation, all comment tokens are discarded from the lexical stream with zero AST or PHG allocation. The single, closed exception is the Pass 1a-doc structured-tag scan ([RFC 0008](../rfcs/rfc-0008-attribute-rationalization.md)): for a doc block attached to a declaration, CCS reads only lines whose first non-space byte is `@` and matches only the five discovery/lifecycle prefixes `@group:`, `@deprecated:`, `@experimental:`, `@unlisted`, and `@advanced`, recording them as `DocAttr` metadata. Free-form documentation prose remains non-semantic trivia and never alters `SemanticRealizationDigest` or `CanonicalProofSupportDigest` ([Source Documentation §1](source-documentation.md#1-scope-and-design-principles)). For documentation attachment, Markdown content, `@`-tags, intra-doc symbol links, ProofKernel auto-projection, and `FileDocs` / `clef.doc.v1` extraction, see [Source Documentation, Unified Comments, and Proof Projection](source-documentation.md).

## Conditional Compilation

The lexical preprocessing directives `#if ident /#else/#endif` delimit conditional compilation
sections. The following describes the grammar for such sections:

```fsgrammar
token if-directive = "#if" whitespace if-expression-text
token else-directive = "#else"
token endif-directive = "#endif"

if-expression-term =
    ident-text
    '(' if-expression ')'

if-expression-neg =
    if-expression-term
    '!' if-expression-term

if-expression-and =
    if-expression-neg
    if-expression-and && if-expression-and

if-expression-or =
    if-expression-and
    if-expression-or || if-expression-or

if-expression = if-expression-or
```

A preprocessing directive always occupies a separate line of source code and always begins with a #
character followed immediately by a preprocessing directive name, with no intervening whitespace.
However, whitespace can appear before the # character. A source line that contains the `#if`, `#else`,
or `#endif` directive can end with whitespace and a single-line comment. Multiple-line comments are
not permitted on source lines that contain preprocessing directives.

If an `if-directive` token is matched during tokenization, text is recursively tokenized until a
corresponding `else-directive` or `endif-directive`. If the evaluation of the associated
`if-expression-text` when parsed as an _if-expression_ is true in the compilation environment defines
(where each `ident-text` is evaluataed according to the values given by command line options such
as `--define`), the token stream includes the tokens between the `if-directive` and the corresponding
`else-directive` or `endif-directive`. Otherwise, the tokens are discarded. The converse applies to
the text between any corresponding `else-directive` and the `endif-directive`.

- In skipped text, `#if ident /#else/#endif` sections can be nested.
- Strings and comments are not treated as special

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
tabs, and double-backtick pairs themselves, is treated as an identifier. Note that when an identifier is
used for the name of a types, union type case, module, or namespace, the following characters are
not allowed even inside double-backtick marks:

```fsgrammar
‘.', '+', '$', '&', '[', ']', '/', '\\', '*', '\"', '`'
```

All input files must be encoded as UTF-8. See the C# specification for a list of the
Unicode characters that are accepted for the Unicode character classes \Lu, \Li, \Lt, \Lm, \Lo, \Nl,
\Pc, \Mn, \Mc, and \Cf.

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

> **Clef Note**: `try` and `finally` are reserved and explicitly rejected with `CCS8300`
> ([Error Handling](error-handling.md)). `break`, `continue`, and `tailcall` are reserved for
> continuation constructs. `exception` (`CCS8300`) and `null` (`NullLiteralDisallowed`,
> [FFI Boundary Semantics](ffi-boundary.md)) are not grammar keywords or reserved identifiers,
> but remain explicitly banned constructs diagnosed by CCS. Former F#/CLR/OOP keywords
> (`abstract`, `base`, `class`, `const`, `default`, `delegate`, `downcast`, `downto`,
> `extern`, `fixed`, `global`, `inherit`, `interface`, `namespace`, `new`, `override`, `sig`,
> `to`, `upcast`, `void`) are removed from the Clef grammar and treated as ordinary identifiers.

The following identifiers are not reserved:

```fsgrammar
token ident =
    atomic constructor functor measure method
    object recursive volatile
```

> **Clef Note (contextual modifiers and traits, RFC 0008)**: The 47 keywords listed under
> `ident-keyword` are frozen. RFC 0008 introduces no new keyword or reserved identifier. The
> binding modifiers `literal` and `gradeZero` (between `let`/`val` and the bound name), the field
> modifier `volatile` (after `mutable`), the trailing field modifier `offset`
> (after `with` in a field declaration), the top-level declaration keyword `signature`
> (`signature Name = ... end` or standalone `signature ... end`, [Namespace and Module Signatures](namespace-and-module-signatures.md)),
> and every `camelCase` type or module trait name (after `:`
> in a `type` or `module` header, for example `noCopy`, `ceBuilder`, `gradeZero`) are
> **contextual** and remain ordinary identifiers everywhere else (`let literal = "ok"`,
> `let offset = 4`, `let signature = 0`, and `let ceBuilder = true` are valid). The trait `struct` and the
> inline parameter type form `inline 'A -> 'B` reuse the existing `struct` and `inline`
> keywords. The symbolic keyword `[< >]` remains for the retained attribute set
> ([Special Attributes and Types](special-attributes-and-types.md)).

> **Clef Note (contextual `dimension` and `measure`, RFC 0011)**: [RFC 0011](../rfcs/rfc-0011-dimension-and-measure.md)
> likewise introduces **zero** additions to the frozen 47-entry `ident-keyword` table. `dimension` and
> `measure` are contextual **declaration** keywords (at module or signature declaration head position:
> `dimension Length`, `measure km : Length = 1000 * m`) and contextual **generic-parameter sort**
> keywords (inside `<...>` immediately before a `typar`: `<dimension 'D>`, `<measure 'U : 'D>`). Both are
> recognized with LL(2) lookahead and remain ordinary identifiers everywhere else
> (`let measure = sensor.read ()` and a record field named `dimension` are valid). See
> [Units of Measure](units-of-measure.md).

> **Clef Note (contextual `basis`, `frame`, and `algebra`, RFC 0012)**: [RFC 0012](../rfcs/rfc-0012-geometric-axes-and-frames.md)
> likewise introduces **zero** additions to the frozen 47-entry `ident-keyword` table. `basis` and `frame`
> are contextual **declaration** keywords (at module, `algebra`, and `signature ... end` declaration head
> position: `basis North, East, Up : Length (+)`, `frame ENU = (East, North, Up)`) and contextual
> **generic-parameter sort** keywords (inside `<...>` immediately before a `typar`: `<basis 'B>`,
> `<frame 'F>`); `algebra` is likewise a contextual declaration keyword. All three are recognized with
> LL(2) lookahead and remain ordinary identifiers everywhere else (`let frame = video.next ()` and a
> record field named `basis` are valid). See [Grade Discipline §8](grade-discipline.md#8-basis-declarations-dimensioned-algebras-and-coordinate-frames).

> **Clef Note (contextual `axis`, RFC 0014)**: [RFC 0014](../rfcs/rfc-0014-signal-and-named-tensor-axes.md) likewise introduces
> **zero** additions to the frozen 47-entry `ident-keyword` table. `axis` is a contextual **declaration**
> keyword (at module and `signature ... end` declaration head position: `axis t : Time`,
> `axis gx = basis North`) and a contextual **generic-parameter sort** keyword (inside `<...>` immediately
> before a `typar`: `<axis 'A>`). It is recognized with LL(2) lookahead and remains an ordinary identifier
> everywhere else (`let axis = -1` and a record field named `axis` are valid). See
> [NTU Dimensional Architecture §7.4](ntu-dimensional-architecture.md#74-signal-and-named-tensor-axes-rfc-0014).

The following token forms are reserved, except when they are part of a symbolic keyword ([§](lexical-analysis.md#symbolic-keywords)).

```fsgrammar
token reserved-ident-formats =
    | ident-text ( '!' | '#')
```

In the remainder of this specification, we refer to the token that is generated for a keyword simply
by using the text of the keyword itself.

## Strings and Characters

String literals may be specified for two types:

- Unicode strings, type `string` (a UTF-8 `memref<?xi8>` view per [Native Type Mappings](native-type-mappings.md))
- Octet-ranged integer arrays, type `array<int>` with element range `[0, 255]` (settled to 8-bit `i8` storage per [NTU Types §4.1](ntu-types.md))

Literals may also be specified by using C#-like verbatim forms that interpret `\` as a literal character
rather than an escape sequence. In a UTF-8-encoded file, you can directly embed the following in a
string in the same way as in C#:

- Unicode characters, such as “`\u0041bc`”
- Identifiers, as described in the previous section, such as “`abc`”
- Trigraph specifications of Unicode characters, such as “`\067`” which represents “`C`”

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
    | '\' newline whitespace * string-elem

token char = ' char-char '
token string = " string-char * "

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

token triple-quoted-string = """ simple-or-escape-char* """
```

To translate a string token to a string value, the F# parser concatenates all the Unicode characters
for the `string-char` elements within the string. Strings may include `\n` as a newline character.
However, if a line ends with `\`, the newline character and any leading whitespace elements on the
subsequent line are ignored. Thus, the following gives `s` the value `"abcdef"`:

```fsharp
let s = "abc\
    def"
```

Without the backslash, the resulting string includes the newline and whitespace characters. For
example:

```fsharp
let s = "abc
    def"
```

In this case, s has the value `abc\010    def` where `\010` is the embedded control character for `\n`,
which has Unicode UTF-16 value 10.

Verbatim strings may be specified by using the `@` symbol preceding the string as in C#. For example,
the following assigns the value `"abc\def"` to `s`.

```fsharp
let s = @"abc\def"
```

String-like and character-like literals can also be specified for octet-ranged `array<int>` (`[0, 255]`, settled to 8-bit `i8` elements per [NTU Types §4.1](ntu-types.md)).
Direct characters in octet literals SHALL have codepoint `0`–`127`; octet values `128`–`255` are written exclusively using a decimal trigraph (`\128` through `\255`, e.g., `'\255'B` or `"\255\000"B`). Non-ASCII characters above 127 written directly in an octet literal are rejected.

A triple-quoted string is specified by using three quotation marks (`"""`) to ensure that a string that
includes one or more escaped strings is interpreted verbatim. For example, a triple-quoted string can
be used to embed XML blobs:

```fsharp
let catalog = """
<?xml version="1.0"?>
<catalog>
    <book id="book">
        <author>Author</author>
        <title>F#</title>
        <genre>Computer</genre>
        <price>44.95</price>
        <publish_date>2012- 10 - 01</publish_date>
        <description>An in-depth look at creating applications in F#</description>
    </book>
</catalog>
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

> **Clef Note**: `:?>`, `:?`, and `:>` are retained in the lexer solely so legacy runtime type tests and casts are diagnosed (`CCS8500`, [Closed-Set Type Constraints](closed-set-type-constraints.md)); Clef has no subtyping or runtime type tests.

The following symbols are reserved:

```fsgrammar
token reserved-symbolic-sequence =
    ~ `
```

## Symbolic Operators

User-defined and library-defined symbolic operators are sequences of characters as shown below,
except where the sequence of characters is a symbolic keyword ([§](lexical-analysis.md#symbolic-keywords)).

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

For example, `&&&` and `|||` are valid symbolic operators. Only the operators `?` and `?<-` may start with
`?`.

The `quote-op-left` and `quote-op-right` operators are used in quoted expressions ([§](expressions.md#quoted-expressions)).

For details about the associativity and precedence of symbolic operators in expression forms, see
§4.4.

## Numeric Literals

Numeric literals denote values of the bare integer kind (`int`) or bare real kind (`float`) at dimensionless measure `1` with point range `[v, v]`. Width and representation are derived from hypergraph range analysis and platform boundaries, never written as literal suffixes ([Width Inference §7](width-inference.md), [NTU Types §2.2](ntu-types.md)); width-bearing suffixes (`y`, `uy`, `s`, `us`, `l`, `ul`, `u`, `n`, `un`, `L`, `UL`, `uL`, `f`, `F`, `lf`, `LF`, `M`, `m`, `I`, `Q`, `R`, `Z`, `N`, `G`) are rejected with `CCS8018`.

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

Negative integers are specified using the `-` token; for example, `-3`. The token steam is post-filtered
according to the following rules:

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

Line directives adjust the source code filenames and line numbers that are reported in error
messages, recorded in debugging symbols, and propagated to quoted expressions. F# supports the
following line directives:

```fsgrammar
token line-directive =
    # int
    # int string
    # int verbatim-string
    #line int
    #line int string
    #line int verbatim-string
```

A line directive applies to the line that immediately follows the directive. If no line directive is
present, the first line of a file is numbered 1.

## Hidden Tokens

Some hidden tokens are inserted by [lexical filtering](lexical-filtering.md) (§ 15 ) or are used to replace existing tokens. See
§ 15 for a full specification and for the augmented grammar rules that take these into account.

## Identifier Replacements

The following table lists identifiers that are automatically replaced by expressions.

| Identifier | Replacement |
| --- | --- |
| `__SOURCE_DIRECTORY__` | A literal verbatim string specifying the directory containing the current source file. The source filename comes from the most recent line directive, or otherwise from the source identity supplied to the compiler, resolved against the compilation's source base directory. Interactive submissions must supply an explicit source identity. |
| `__SOURCE_FILE__` | A literal verbatim string that contains the name of the current file. For example:<br>`file.clef` |
| `__LINE__`| A literal string that specifies the line number in the source file, after taking into account adjustments from line directives. |
