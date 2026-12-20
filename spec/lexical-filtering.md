---
title: "Lexical Filtering"
weight: 50
category: Language
status: normative
---

## Lightweight Syntax

Indentation determines block boundaries and permits omission of certain
delimiters, including `in` and `;;`. Lexical filtering shall treat comments as
whitespace and ignore their indentation. Source files shall not contain tabs.

### Basic Lightweight Syntax Rules by Example

#### ;; delimiter

A construct starting in the first column begins a new top-level declaration.
The `;;` delimiter is optional.

Lightweight Syntax

```fsharp
printf "Hello"
printf "World"
```

Explicit Delimiters

```fsharp
printf "Hello";;
printf "World";;
```

#### in keyword

The first token after `=` in a `let` definition starts a block. The pre-parser
shall insert an implicit `in` between definitions starting at that column
when the delimiter is omitted.

Lightweight Syntax

```fsharp
let SimpleSample() =
    let x = 10 + 12 - 3
    let y = x * 2 + 1
    let r1,r2 = x/3, x%3
    (x,y,r1,r2)
```

Explicit Delimiters

```clef
let SimpleSample() =
    let x = 10 + 12 - 3 in
    let y = x * 2 + 1 in
    let r1, r2 = x / 3, x % 3 in
    (x, y, r1, r2)
```

#### done keyword

Indentation determines the scope of `match`, `for`, `while` and
`if`/`then`/`else`. The loop delimiter `done` is optional.

Lightweight Syntax

```clef
let FunctionSample() =
    let tick x = printfn "tick %d" x
    let tock x = printfn "tock %d" x
    let choose f g h x =
        if f x then g x else h x
    for i in 0 .. 10 do
        choose (fun n -> n % 2 = 0) tick tock i
    printfn "done!"
```

Explicit Delimiters (`in` / `done`)

```clef
let FunctionSample() =
    let tick x = printfn "tick %d" x in
    let tock x = printfn "tock %d" x in
    let choose f g h x =
        if f x then g x else h x in
    for i in 0 .. 10 do
        choose (fun n -> n % 2 = 0) tick tock i
    done;
    printfn "done!"
```

#### if / then / else Scope

An `if`/`then`/`else` branch may also be delimited by `begin` and `end` or by parentheses.

Lightweight Syntax

```clef
let ArraySample() =
    let numLetters = 26
    let results = mutable [ for _ in 1 .. numLetters -> 0 ]
    let data = "The quick brown fox"
    for c in data do
        let c = Char.toUpper c
        if c >= 'A' && c <= 'Z' then
            let i = Char.code c - Char.code 'A'
            results.[i] <- results.[i] + 1
    printfn "done!"
```

Explicit Delimiters

```clef
let ArraySample() =
    let numLetters = 26 in
    let results = mutable [ for _ in 1 .. numLetters -> 0 ] in
    let data = "The quick brown fox" in
    for c in data do
        let c = Char.toUpper c in
        if c >= 'A' && c <= 'Z' then begin
            let i = Char.code c - Char.code 'A' in
            results.[i] <- results.[i] + 1
        end
    done;
    printfn "done!"
```

### Inserted Tokens

Lexical filtering inserts the following hidden tokens.

```fsother
token $in       // Note: also called ODECLEND
token $done     // Note: also called ODECLEND
token $begin    // Note: also called OBLOCKBEGIN
token $end      // Note: also called OEND, OBLOCKEND and ORIGHT_BLOCK_END
token $sep      // Note: also called OBLOCKSEP
token $app      // Note: also called HIGH_PRECEDENCE_APP
token $tyapp    // Note: also called HIGH_PRECEDENCE_TYAPP
 
```

### Grammar Rules Including Inserted Tokens

Additional grammar rules take into account the token transformations performed by lexical filtering:

```fsgrammar
expr +:=
    | let function-defn $in expr
    | let value-defn $in expr
    | let rec function-or-value-defns $in expr
    | while expr do expr $done
    | if expr then $begin expr $end
    | for pat in expr do expr $done

    | expr $app expr            // equivalent to " expr ( expr )"
    | expr $sep expr            // equivalent to " expr ; expr "
    | expr $tyapp < types >     // equivalent to " expr < types >"
    | $begin expr $end          // equivalent to “ expr ”

elif-branch +:=
    | elif expr then $begin expr $end

else-branch +:=
    | else $begin expr $end

module-elems +:=
    | $begin full-module-elem ... full-module-elem $end

module-abbrev +:=
    | module ident = $begin long-ident $end

module-defn +:=
    | inline-signature~opt module ident = $begin module-defn-body $end

module-signature-elements +:=
    | $begin full-sig-elem ... full-sig-elem $end

module-signature +:=
    | module ident = $begin module-signature-body $end
```

### Offside Lines

An _offside line_ is a column position used to determine the extent of a
construct. In a `let` binding, `=` introduces an offside line at the column
of the first non-whitespace token after `=`. Other offside lines occur at
the following positions.

- The column of the first token after `then` in an `if`/`then`/`else` construct.
- The column of the first token after `else`, `->`, `with` (in a `match`/`with`), or `with` (in a
    type extension).
- The column of the first token of a `(`, `{` or `begin` token.
- The start of a `let`, `if` or `module` token.

Module-level `let` and `type` declarations shall align. The example illustrates
the warning for a misaligned declaration.

```fsharp
// "let" and "type" declarations in
// modules must be precisely aligned.
let x = 1
 let y = 2   // unmatched 'let'
let z = 3    // warning CCS0058: possible
             // incorrect indentation: this token is offside of
             // context at position (2:1)
 
```

The `|` markers of match clauses shall align.

```fsharp
let f () =
    match 1+1 with
    | 2 -> printf "ok"
  | _ -> printf "no"            // syntax error
 
```

### The Pre-Parse Stack

The pre-parser shall process the [token stream](lexical-analysis.md) with
a stack of _contexts_ and apply the [inserted-token rules](#grammar-rules-including-inserted-tokens).

- When a column position becomes an offside line, a context is pushed.
- The closing bracketing tokens `)`, `}`, and `end` terminate offside contexts up to and including the
    context that the corresponding opening token introduced.

### Full List of Offside Contexts

The pre-parse stack contains the following offside contexts.

The _SeqBlock_ context is the primary context of the analysis. It indicates a sequence of items that
shall be column-aligned. Where necessary for parsing, the compiler automatically inserts a delimiter
that replaces the regular `in` and `;` tokens between the syntax elements. The _SeqBlock_ context is
pushed at the following times:

- Immediately after the start of a file, excluding lexical directives such as `#if`.
- Immediately after an = token is encountered in a _Let_ or _Member_ context.
- Immediately after a _Paren_, _Then_, _Else_, _WithAugment_, or _Do_ context is pushed.
- Immediately after an infix token is encountered.
- Immediately after a `->` token is encountered in a _MatchClauses_ context.
- Immediately after an `=` token is encountered in a [record expression](expressions.md) when the subsequent token
    either (a) occurs on the next line or (b) is one of `match`, `if`, `let`, `for`, `while`, or `use`.
- Immediately after a `<-` token is encountered when the subsequent token either (a) does not occur
    on the same line or (b) is one of `match`, `if`, `let`, `for`, `while`, or `use`.

Here “immediately after” refers to the fact that the column position associated with the _SeqBlock_ is
the first token following the significant token.

In the last two rules, a new line is significant. For example, the following do not start a SeqBlock on
the right-hand side of the “<-“ token, so it does not parse correctly:

```fsharp
let mutable x = 1
// The subsequent token occurs on the same line.
X <- printfn "hello"
    2 + 2
```

Parentheses or a newline introduce a SeqBlock on the right.

```fsharp
// The subsequent token does not occur on the same line, so a SeqBlock is pushed.
X <-
    printfn "hello"
    2 + 2
```

The following contexts are associated with nested constructs that are introduced by the specified
keywords:

| Context | Pushed when the token stream contains... |
| --- | --- |
| _Let_ | The `let` keyword |
| _If_ | The `if` or `elif` keyword |
| _Lazy_ | The `lazy` keyword |
| _Fun_ | The `fun` keyword |
| _Function_ | The `function` keyword |
| _WithLet_ | The `with` keyword in a record copy-and-update expression `{ e with f = v }` |
| _WithAugment_ | The `with` keyword introducing members on a type definition or type extension |
| _Match_ | The `match` keyword |
| _For_ | The `for` keyword |
| _While_ | The `while` keyword |
| _Then_ | The `then` keyword |
| _Else_ | The `else` keyword |
| _Do_ | The `do` keyword |
| _Type_ | The `type` keyword |
| _Module_ | The `module` keyword |
| _Signature_ | The `signature` declaration keyword |
| _Member_ | The `member` keyword, if the _Member_ context is not already active |
| _Paren(token)_ | `(`, `begin`, `{`, `[`, or `quote-op-left` |
| _MatchClauses_ | The `with` keyword in a _Match_ context or immediately after a `function` keyword. |
| _Vanilla_ | An otherwise unprocessed keyword in a _SeqBlock_ context. |

### Balancing Rules

When the compiler processes certain tokens, it pops contexts off the offside stack until the stack
reaches a particular condition. When it pops a context, the compiler may insert extra tokens to
indicate the end of the construct. This procedure is called balancing the stack.

The following table lists the contexts that the compiler pops and the balancing condition for each:

| Token | Contexts Popped and Balancing Conditions: |
| --- | --- |
| `end` | Enclosing context is `WithAugment`, `Signature`, or `Paren(begin)` |
| `;;` | Pop all contexts from stack |
| `else` | `If` |
| `elif` | `If` |
| `done` | `Do` |
| `in` | `For` or `Let` |
| `with` | `Match`, `Member`, `Type` |
| `)` | `Paren(()` |
| `}` | `Paren({)` |
| `]` | `Paren([)` |
| `quote-op-right` | `Paren(quote-op-left)` |

### Offside Tokens, Token Insertions, and Closing Contexts

The _offside limit_ for the current offside stack is the rightmost offside line for the offside contexts on
the context stack. The following example shows the offside limits:

```clef
let FunctionSample() =
    let tick x = printfn "tick %d" x
    let tock x = printfn "tock %d" x
    let choose f g h x =
        if f x then g x else h x
    for i in 0 .. 10 do
        choose (fun n -> n % 2 = 0) tick tock i
    printfn "done!"
//      ^ Offside limit for inner `let` and `for` contexts
//  ^ Offside limit for outer `let` context
```

When a token occurs on or before the _offside limit_ for the current offside stack, and a _permitted
undentation_ does not apply, enclosing contexts are _closed_ until the token is no longer offside. This
may result in the insertion of extra delimiting tokens.

Contexts are closed as follows:

- When a _Fun_ context is closed, the `$end` token is inserted.
- When a _SeqBlock_ , _MatchClauses_ , _Let_ , or _Do_ context is closed, the `$end` token is inserted, with the
    exception of the first _SeqBlock_ pushed for the start of the file.
- When a _While_ or _For_ context is closed, and the offside token that forced the close is not `done`,
    the `$done` token is inserted.
- When a _Member_ context is closed, the `$end` token is inserted.
- When a _WithAugment_ context is closed, the `$end` token is inserted.

If a token is offside and a context cannot be closed, then an “undentation” warning or error is issued
to indicate that the construct is badly formatted.

Tokens are also inserted in the following situations:

- When a _SeqBlock_ context is pushed, the `$begin` token is inserted, with the exception of the first
    _SeqBlock_ pushed for the start of the file.
- When a token other than `and` appears directly on the offside line of _Let_ context, and the next
    surrounding context is a _SeqBlock_ , the `$in` token is inserted.
- When a token occurs directly on the offside line of a _SeqBlock_ on the second or subsequent lines
    of the block, the `$sep` token is inserted. This token plays the same role as `;` in the grammar rules.
    For example, consider this source text:

    ```fsharp
       let x = 1
       x
    ```

The raw token stream contains `let`, `x`, `=`, `1`, `x` and the end-of-file marker `eof`. An initial _SeqBlock_ is
pushed immediately after the start of the file, at the first token in the file, with an offside line on
column 0. The `let` token pushes a _Let_ context. The `=` token in a _Let_ context pushes a _SeqBlock_
context and inserts a `$begin` token. The `1` pushes a _Vanilla_ context. The final token, `x`, is offside
from the _Vanilla_ context, which pops that context. It is also offside from the _SeqBlock_ context,
which pops the context and inserts `$end`. The final `x` aligns with the _Let_ context inside
an enclosing _SeqBlock_, so the `$in` rule applies. The separator for successive expressions
aligned directly in a _SeqBlock_ is `$sep`.

### Exceptions to the Offside Rules

The compiler makes some exceptions to the offside rules when it analyzes a token to determine
whether it is offside from the current context.

- In a _SeqBlock_ context, an infix token may be offside by the
size of the token plus one.

    ```fsharp
    let x =
            expr + expr
          + expr + expr
    let x =
            expr
         |> f expr
         |> f expr
    ```

- In a _SeqBlock_ context, an infix token may align precisely with the offside line of the _SeqBlock_.

    In the following example, the infix `|>` token that begins the last
line is not considered as a new
element in the sequence block on the
right-hand side of the definition. The
same also applies to `end`, `and`, `with`,
`then`, and `right-parenthesis`
operators.

    ```fsharp
    let someFunction(someCollection) =
        someCollection
        |> List.map (fun x -> x + 1)
    ```

    The first `)` below aligns with the start of the argument list. It
    does not introduce another item in the sequence.

    ```fsharp
    menuItem("Open",
             onClick(fun () ->
                 openFile ()
             ))
    ```

- In a _Let_ context, the `and` token may align precisely with the `let` keyword.

    ```fsharp
    let rec x = 1
    and y = 2
    x + y
    ```

- In a _Type_ context, the `}`, `end`, `and`, and `|` tokens may align precisely with the `type` keyword.

    ```fsharp
    type X =
    | A
    | B
    with
        member x.Seven = 21 / 3
    end
    and Y = {
        x : int
    }
    ```

- In a _For_ context, the `done` token may align precisely with the `for` keyword.

    ```clef
    for i in 1 .. 3 do
        expr
    done
    ```

- In a _Match_ context, on the right-hand side of an arrow for
a match expression, a token may align
precisely with the `match` keyword.
This exception allows the last
expression to align with the `match`, so
that a long series of matches does not
increase indentation.

    ```clef
    match x with
    | Some(_) -> 1
    | None ->
    match y with
    | Some(_) -> 2
    | None ->
    3
    ```

- In an _If_ context, the `then`, `elif`, and `else` tokens may align precisely with the `if` keyword.

    ```clef
    if big
    then callSomeFunction()
    elif small
    then callSomeOtherFunction()
    else doSomeCleanup()
    ```

- In a _Do_ context, the `done` token may align precisely with the `do` keyword.

    ```clef
    for i in 1 .. 3
        do
            expr
        done
    ```

### Permitted Undentations

As a general rule, incremental indentation requires that nested expressions occur at increasing
column positions in indentation-aware code. Warnings or syntax errors are issued when this is not
the case. However, undentation is permitted for the following constructs:

- Bodies of function expressions
- Branches of if/then/else expressions
- Bodies of modules and module types

#### Undentation of Bodies of Function Expressions

The incremental indentation check ignores `fun` and `function` when checking
the indentation of the body. The `printfn` call below starts to the left of `fun`.

```fsharp
let printEntries entries =
    Array.iter (fun (k, v) ->
        printfn "Entry (%d,%d)" k v) entries
```

A block shall not extend to the left of any other offside line. The second
line below violates the offside line established by `=`.

```fsharp
let x = (function (s, n) ->
    (fun z ->
        s+n+z))
```

Constructs enclosed in brackets may be undented.

#### Undentation of Branches of If/Then/Else Expressions

The body of a `(` ... `)` or `begin` ... `end` block in an `if`/`then`/`else` expression may be undented when the
body of the block follows the `then` or `else` keyword but shall not undent further than the `if`
keyword. In this example, the parenthesized block follows `then`, so the body can be undented to the
offside line established by `if`:

```fsharp
let ifSample day =
    if day = "Monday" then (
        printf "Monday"
    )
```

#### Undentation of Bodies of Modules and Module Types

The bodies of modules and module types delimited by `begin` and `end`
may be undented from `=`.

```fsharp
module MyNestedModule = begin
    let one = 1
    let two = 2
end
```

Similarly, the bodies of record types delimited by `{` ... `}` and inline signatures delimited by `signature` ... `end` may be undented to the offside line established by the `type` or `signature` keyword. For example:

```clef
type Point : struct = {
    X: float
    Y: float
}
```

#### Undentation of Bodies of Collection and Computation Expressions

The bodies of collection and computation expressions delimited by `[` ... `]`,  `[|` ... `|]`, `seq {` ... `}`, `anyBuilder {` ... `}` may be undented to the offside line established by the enclosing expression, specifically ignoring the _SeqBlock_ introduced by `(` or `=`.

```clef
consume(seq {
    yield 1
})

consume(Array.ofSeq (seq {
    yield 1
}))

consume [
    1
]

consume([|
    1
|])

consume(arg1, arg2, [
    1
])
```

In each example, the offside line of `consume` determines the permitted undentation.

## High Precedence Application

In the [precedence table](basic-grammar-elements.md#precedence-of-symbolic-operators-and-patternexpression-constructs),
`f x` denotes application with whitespace separating the function and argument.
In expressions and patterns, an identifier immediately followed by `(` forms
a high-precedence application. It binds more tightly than prefix and
dot-notation operators. Lexical filtering inserts `$app` between the identifier
and the opening parenthesis. The source notation elsewhere omits this token.

| Source | Parse |
|---|---|
| `B(e).C` | `(B(e)).C` |
| `B (e).C` | `B ((e).C)` |

A chain may contain method applications, property, indexer (`.[]`) and field
lookups, and function applications. Each method argument list shall be
parenthesized and immediately follow the method name without whitespace.

```fsharp
e.Meth1(arg1,arg2).Prop1.[3].Prop2.Meth2()
```

A high-precedence application used directly as an argument shall be
parenthesized. The first expression below is invalid.

```fsharp
f e.Meth1(arg1,arg2) e.Meth2(arg1,arg2)
```

The parenthesized form is valid.

```fsharp
f (e.Meth1(arg1,arg2)) (e.Meth2(arg1,arg2))
```

However, indexer, field, and property dot-notation lookups may be used as arguments without
adding parentheses. For example:

```fsharp
f e.Prop1 e.Prop2.[3]
```

## Lexical Analysis of Type Applications

The entry `f<types> x` in the precedence table ([§](basic-grammar-elements.md#precedence-of-symbolic-operators-and-patternexpression-constructs)) refers to any identifier that is followed
immediately by a `<` symbol and a sequence of all of the following:

- `_`, `,`, `*`, `'`, `[`, `]`, whitespace, or identifier tokens.
- A parentheses `(` or `<` token followed by any tokens until a matching parentheses `)` or `>` is
    encountered.
- A final `>` token.

During this analysis, any token that is composed only of the `>` character (such as `>`, `>>`, or `>>>`) is
treated as a series of individual `>` tokens. Likewise, any token composed only of `>` characters
followed by a period (such as `>.`, `>>.`, or `>>>.`) is treated as a series of individual > tokens followed by
a period.

Lexical filtering shall mark such a sequence as a _high-precedence type
application_ using the hidden token `$tyapp`. The parser shall interpret
the enclosed text as a type.

**EXAMPLE**  The token stream for `B<int>.C<int>(e).C` includes the application markers shown below.

```fsgrammar
B $tyapp <int> .C $tyapp <int> $app (e).C
```

The sequence `<>` does not denote a type application. An empty generic
argument list is written `< >` with intervening whitespace.
