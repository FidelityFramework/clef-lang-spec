---
title: "Introduction"
weight: 2
category: Process
status: informative
---

[Clef](front-matter.md) is a concurrent, natively compiled language in the ML family. Its targets
include CPUs, GPUs, NPUs, FPGAs and other accelerators. Its type system resolves
native representations at compile time. The language supports actors,
[`Incremental<'T>`](incremental-computation.md), delimited continuations and
interaction nets.

[Getting Started](/docs/guides/getting-started/) describes the project and
toolchain. The examples below illustrate the [language rules](conformance.md).

## Clef Compiler Service (CCS)

The Clef Compiler Service (CCS) is the front end of Composer. It constructs the
[Program Hypergraph](program-hypergraph.md) (PHG) used by the rest of the compiler.

### What CCS Provides

| Capability | Description |
|------------|-------------|
| **Parsing** | Clef syntax analysis producing syntax trees |
| **Type Checking** | Type inference with native type resolution |
| **SRTP Resolution** | Statically resolved type parameters against native witnesses |
| **PHG Construction** | Program Hypergraph with fully resolved types and concurrency annotations |

### Native type resolution

CCS resolves built-in types against the [Native Type Universe](native-type-universe.md).

### Architectural Principles

Primitive types such as `int`, `string` and `bool` are intrinsic. Generic functions
and statically resolved type parameters (SRTP) provide polymorphism. The
[typed representation](clef-expr.md) carries resolved types, constraints,
selected witnesses and concurrency annotations into the PHG.

### Layer Separation

| Component | Responsibility |
|-----------|---------------|
| **CCS** | Type universe, literal typing, type inference, SRTP resolution, PHG construction, editor services |
| **Composer** | PHG consumption, nanopass transformations, platform-aware MLIR generation, native code output |

<a id="normative-requirements"></a>

### Normative Cross-References

[Program Structure](program-structure.md#compilation-pipeline) specifies type and
witness resolution. [Native Type Mappings](native-type-mappings.md) specifies
string and option representations and the exclusion of `obj` and boxing.

## A First Program

A module binding can apply a function to each element of a list. In this
example `[ 1 .. 10 ]` constructs an array. `List.of` converts it to a list.

```clef
module Squares

let numbers = List.of [ 1 .. 10 ]
let square x = x * x
let squares = List.map square numbers
do printfn "N^2 = %A" squares
```

### Lightweight Syntax

[Lexical Filtering](lexical-filtering.md) uses indentation to group declarations
and expressions. The last expression in the first definition below is indented
as a continuation of the second binding. This leaves the function body incomplete.

```clef
let computeDerivative f x =
    let p1 = f (x - 0.05)
    let p2 = f (x + 0.05)
        (p2 - p1) / 0.1
```

In the second definition it is the result of the function.

```clef
let computeDerivative f x =
    let p1 = f (x - 0.05)
    let p2 = f (x + 0.05)
    (p2 - p1) / 0.1
```

Lightweight syntax is the default for Clef implementation files (`.clef`) and
script files (`.clefx`). See [Interactive Development](interactive-development.md).

<a id="making-data-simple"></a>

### Lists and Tuples

The [list constructors](expressions.md#data-expressions) `Empty` and `::`
construct persistent lists. The operator `@` concatenates two lists.

```clef
let vowels = List.of ['e'; 'i'; 'o'; 'u']
let withA = 'a' :: vowels
let withY = vowels @ ('y' :: Empty)
```

Commas separate the components of a [tuple](expressions.md#tuple-expressions).

```clef
let tuple = (1, false, "text")            // int * bool * string
let getNumberInfo (x : int) = (x, x * x)  // int -> int * int
let info = getNumberInfo 42               // (42, 1764)
```

<a id="making-types-simple"></a>

### Type Inference and Generalization

In `let square x = x * x`, multiplication is defined on both `int` and `float`.
For unconstrained arithmetic the inferred kind defaults to `int`.
[Width Inference](width-inference.md) determines the width from the value
range and target. An unconstrained width defaults to the platform word,
for example 32 bits on a 32-bit target or 64 bits on x86-64.

An annotation on `x` selects string concatenation and fixes the type of `y`.

```clef
let concat (x : string) y = x + y  // string -> string -> string
```

[Generalization](inference-constraint-solving.md#generalization) gives `swap`
two independent type parameters.

```clef
let swap (x, y) = (y, x)       // 'a * 'b -> 'b * 'a
let swapped1 = swap (1, 2)     // (2, 1)
let swapped2 = swap ("text", true)  // (true, "text")
```

### Functional Programming

The function passed to `List.map` can be a named function, as in `Squares`,
or a [function expression](expressions.md#function-expressions).

```clef
let isEven = List.map (fun x -> x % 2 = 0) (List.of [1 .. 5])
```

[Patterns](patterns.md#array-and-view-patterns) distinguish arrays by length.

```clef
let classifyLength (values: int array) =
    match values with
    | [] -> Some 0
    | [_] -> Some 1
    | [_; _] -> Some 2
    | [_; _; _] -> Some 3
    | _ -> None
```

A match on a [discriminated union](discriminated-union-representation.md)
selects an arm by case and covers every case.

```clef
type Value =
    | StrVal of string
    | IntVal of int
    | Other

let describeValue (x : Value) =
    match x with
    | StrVal _ -> "x is a string"
    | IntVal _ -> "x is an int"
    | Other -> "x is something else"
```

The pipeline operator `|>` supplies the value on its left to the function on its right.

```clef
let square x = x * x
let toStr (x : int) = String.ofInt x
let reverse (x : string) = String.reverse x
let result = 32 |> square |> toStr |> reverse  // "4201"
```

### Imperative Programming

A call to `printfn` has an observable effect. The following
[interpolated string](expressions.md#data-expressions) includes a computed value.

```clef
printfn "%s" $"{5} * {0.75} = {5.0 * 0.75}"
// 5 * 0.75 = 3.75
```

The [format specifier](expressions.md#printf-formats) `%A` in `printfn` formats values
including lists.

### Native Compilation and System Intrinsics

The following signatures describe [system intrinsics](platform-bindings.md).

```fsgrammar
module Sys =
    val write : int -> array<int> -> int -> int   // octet-ranged [0, 255] buf, count; syscall on Unix
    val read  : int -> array<int> -> int -> int   // octet-ranged [0, 255] buf, count; syscall on Unix
    val exit  : int -> 'T                         // never returns
```

CCS recognizes `Sys.*` and `Mmio.*`. CCS and Baker settle the semantic,
platform and ABI contracts in the PHG. Alex witnesses the admitted operations
and Composer generates target code.

### Parallel and Asynchronous Programming

Sibling bindings in a [computation expression](computation-expressions.md)
can express independent operations. For an asynchronous builder, `and!` groups
the two computations for a joint result.

```clef
async {
    let! left = readLeft ()
    and! right = readRight ()
    return left, right
}
```

### Strong Typing for Numerical Code

[Units of measure](units-of-measure.md) distinguish quantities with different
dimensions. For constant acceleration, the square root below has units of speed.

```clef
dimension Mass
dimension Length
dimension Time

measure kg : Mass
measure m  : Length
measure s  : Time

let gravityOnEarth = 9.81<m/s^2>
let heightOfTowerOfPisa = 55.86<m>
let speedOfImpact = sqrt(2.0 * gravityOnEarth * heightOfTowerOfPisa)
```

The inferred type of `speedOfImpact` is `float<m/s>`. The declarations classify
`kg`, `m` and `s` by dimension. The former `[<Measure>]` form produces `CLEF6003`.

### Modules and Code Organization

[Modules](namespaces-and-modules.md) group related declarations. Several files
can contribute to the same module path. A [signature](namespace-and-module-signatures.md)
specifies the exported declarations and can hide a type representation.

```clef
module ApplicationLogic =
    let numbers n = List.of [1 .. n]
    let square x = x * x
    let squares n = numbers n |> List.map square
```

### Native Type Semantics

[Native Type Mappings](native-type-mappings.md) defines the representations
of source types.

| Clef Syntax | Native Representation |
|-------------|-----------------------|
| `string` | UTF-8 `memref<?xi8>` view |
| `option<'T>` | Stack-allocated tagged union (`None`/`Some`), non-nullable |
| `array<'T>` | `memref<?xT>` view (buffer and extent) |
| `int` | Integer kind with width resolved from range inference and the platform boundary |

### Null-Free Semantics

The `None` case of [`option`](native-type-mappings.md#option) represents absence.

```clef
let s: string = null               // rejected
let maybeValue: int option = None
```

### Memory Regions and Access Kinds

The PHG records memory regions and access kinds as compile-time coeffects.
Interior code uses ordinary `int` values and `<-`. Binding and forwarding
boundaries can require explicit permission conversions. External operations
such as `Mmio` use declared contracts.

```clef
// Immutable program-lifetime table -> Flash region, ReadOnly access coeffect
let lookupTable = [ 0; 1; 4; 9; 16 ]

// Memory-mapped I/O bound from a declared Peripheral DeviceGrant
let gpioModer = Mmio.bind32 "gpio" "moder"
let current = Mmio.read32 gpioModer
```

See [Memory Regions](memory-regions.md) and [Access Kinds](access-kinds.md).

## Notational Conventions in This Specification

Examples use lightweight syntax unless otherwise specified. Regular expressions
use the following notation.

| Notation          | Meaning                                  |
| ----------------- | ---------------------------------------- |
| regexp+           | One or more occurrences                  |
| regexp*           | Zero or more occurrences                 |
| regexp?           | Zero or one occurrences                  |
| [ char - char ]   | Range of ASCII characters                |
| [ ^ char - char ] | Any characters except those in the range |

Unicode character classes are abbreviated. For example, `\Lu` denotes an uppercase
letter. The following table gives the notation for control characters.

| Character | Name      | Notation                          |
| --------- | --------- | --------------------------------- |
| \b        | backspace | ASCII/UTF-8/UTF-32 code 08        |
| \n        | newline   | ASCII/UTF-8/UTF-32 code 10        |
| \r        | return    | ASCII/UTF-8/UTF-32 code 13        |
| \t        | tab       | ASCII/UTF-8/UTF-32 code 09        |

The encodings are UTF-8 and UTF-32 as specified in
[Native Type Mappings](native-type-mappings.md#strings).

Literal text such as `abstract` matches that exact sequence of characters.
Apostrophes or quotation marks delimit grammar symbols such as `'<'` and `'|'`.
The following expression matches `(+)` or `(-)`.

```fsgrammar
'(' (+|-) ')'
```

This regular expression matches precisely the characters `#if`:

```fsgrammar
"#if"
```

Regular expressions are typically used to specify tokens.

```fsgrammar
token token-name = regexp
```

In the grammar rules, the notation `element-name?` indicates an optional element. The notation `...` indicates repetition of the preceding non-terminal construct and the separator token. For example, `expr ',' ... ',' expr` means a sequence of one or more `expr` elements separated by commas.
