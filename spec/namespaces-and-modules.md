---
title: "Namespaces and Modules"
weight: 220
category: Language
status: normative
---

A source unit comprises declarations grouped into modules and
[type definitions](type-definitions.md). A declaration may contain other
declarations. Dotted paths (`module A.B.C`) and nested modules express
hierarchical names. Clef has no `namespace` declaration.

The implementation shall process declarations in the
[name resolution environment](inference-name-resolution.md) in project
`sources` order and from top to bottom within each file. Recursive groups
use `let rec ... and ...` for functions, `type ... and ...` for types and
`module A = ... and B = ...` for sibling modules. A program shall not
use `module rec` or [`[<AutoOpen>]`](special-attributes-and-types.md).
Module re-exports shall be explicit.

```fsgrammar
top-module-decl :=
    attributes~opt module access~opt long-ident module-traits~opt module-elems
                                            -- traits terminate at end of line

module-defns :=
    module-defn ( 'and' module-defn )*

module-defn :=
    attributes~opt inline-signature~opt module access~opt ident module-header~opt = module-defn-body

module-traits :=
    ':' trait-list                          -- trait-list: see Type Definitions

module-header :=
    ':' sig-ref ( ',' trait-list )~opt      -- named / parameterized signature, then traits
    ':' trait-list                          -- traits only

sig-ref :=
    long-ident ( '<' type-args '>' )~opt

module-defn-body :=
    begin module-elems~opt end

full-module-elem :=
    module-elem
    domain-decl

domain-decl :=
    basis-defn
    frame-defn
    algebra-defn
    axis-defn

algebra-defn :=
    'algebra' access~opt ident '=' basis-defn+

module-elem :=
    module-function-or-value-defn           -- function, value, or bodyless foreign-extern val declarations
    type-defns                              -- type definitions (`type ... and ...`)
    dimension-defn
    measure-defn
    signature-decl                          -- named signature
    module-defns                            -- nested module definitions (`module ... and ...`)
    module-abbrev                           -- module abbreviations
    import-decl                             -- import declarations
    compiler-directive-decl                 -- compiler directives
    'prove' 'rec'~opt function-or-value-defn
    'require' expr
    'invariant' expr

module-function-or-value-defn :=
    attributes~opt let binding-mod~opt function-defn
    attributes~opt let binding-mod~opt value-defn
    attributes~opt let rec binding-mod~opt function-or-value-defn ( 'and' binding-mod~opt function-or-value-defn )*
    foreign-extern-attrs val gradeZero~opt access~opt ident pat1 ... patn : type   -- bodyless callable extern
    foreign-extern-attrs val gradeZero~opt access~opt ident : type                 -- bodyless value extern
    attributes~opt do expr

binding-mod :=
    literal                                 -- compile-time literal (contextual)
    gradeZero                               -- Grade-0 purity (contextual)

import-decl := open long-ident

module-abbrev := module ident = long-ident

compiler-directive-decl :=
    nowarn-directive
    # ident string ... string

module-elems := full-module-elem ... full-module-elem

access :=
    private
    internal
    public
```

The implementation shall accept a `full-module-elem` in a top-level or nested
module body. The same `domain-decl` forms are permitted in
[module signatures](namespace-and-module-signatures.md). A dimensioned algebra
contains one or more basis declarations.

[Grade Discipline](grade-discipline.md#81-declarations) defines `basis-defn` and
`frame-defn`. [NTU Dimensional Architecture](ntu-dimensional-architecture.md#74-signal-and-named-tensor-axes-rfc-0014)
defines `axis-defn`. [Units of Measure](units-of-measure.md#measure-definitions)
defines `dimension-defn` and `measure-defn`.
[Lexical Analysis](lexical-analysis.md#nowarn) specifies `nowarn-directive`.

**EXAMPLE**  The module declares a basis, a frame, an axis and a dimensioned algebra.

```clef
module Coordinates =
    basis North, East, Up : Length (+)
    frame NED = (North, East, -Up)
    axis gx = basis North
    algebra Plane =
        basis e1, e2 : 1 (+)
```

## Top-Level and Open Multi-File Modules

A named implementation file begins with a simple or dotted `module`
declaration. [Implementation Files](program-structure-and-execution.md#implementation-files)
specifies the conditions for an anonymous file.

Any number of source files may contribute to a module path. The implementation
shall merge nested `module` blocks with the same path into one environment
and reject duplicate value or type definitions at that path.

**EXAMPLE**  When file A precedes file B in `sources`, the declaration
of `y` sees `x`.

```fsharp
// File A
module MyCompany.MyLibrary

let x = 1
```

```fsharp
// File B
module MyCompany.MyLibrary

let y = x + 1
```

## Module Definitions

A module definition names a collection of declarations. In this example,
`MyModule` includes a nested module with its own function and type.

```fsharp
module MyModule =
    let x = 1
    type Foo = A | B
    module MyNestedModule =
        let f y = y + 1
        type Bar = C | D
```

When a module definition `M` is checked in an environment `env0`, the individual declarations are
checked in top-to-bottom order and an overall _module signature_ `Msig` is inferred for the module. An entry for `M` is
then added to the _ModulesAndNamespaces_ table to environment `env0` to form the new environment
used for checking subsequent modules.

Mutually referencing sibling modules are written with `and` (`module A = ... and B = ...`); Clef has no `module rec`.

### Module Traits

Module-level semantics are
declared with a comma-delimited `camelCase` trait list after `:` in the module header rather than
with bracketed attributes. Trait names are drawn from a closed compiler table, are contextual after
`:`, and **SHALL NOT** become reserved identifiers. Unrecognized names are rejected with
`CLEF3012 [UnknownTrait]`. Bracketed attributes expressing these traits are rejected with `CLEF6003 [RemovedAttribute]`.

| Module Trait | Meaning |
| --- | --- |
| `ceBuilder`, `ceFlatYield`, `ceImplicitYield`, `ceAsync`, `ceSeq`, `ceExtends(Base1, ...)`, `ceExtension(Target)`, `interpolatedHandler` | Computation-expression builder capabilities ([Computation Expressions](computation-expressions.md)). |
| `requireQualifiedAccess` | Opening the module with `open` is an error. Members shall be accessed by qualified names. |
| `gradeZero` | Every binding in the module is Grade-0 pure, equivalent to marking each `let` / `val` with `gradeZero`. |

- **Top-level file modules** carry traits terminated by the end of the header line; the next line
  begins the module elements:

  ```clef
  module MyLib.Builders : ceBuilder, ceFlatYield

  let x = 1
  ```

- **Nested modules** may name a `PascalCase` signature (optionally parameterized) followed by
  `camelCase` traits, or traits alone:

  ```clef
  module ResultCe : ceBuilder, ceFlatYield, ceExtends(BaseCe) =
      ...

  module IntAddMonoid : Monoid<int>, gradeZero =
      let zero = 0
      let combine a b = a + b
  ```

- Inline `signature ... end` blocks shall appear **immediately before** the module they seal.
  The inline header form `module M : signature ... end =` is invalid
  ([Namespace and Module Signatures](namespace-and-module-signatures.md)).

Mutually referencing sibling modules use `and` (`module A = ... and B = ...`):

```clef
module Part1 =
    let emptyCache () : Part2.StorageCache = { Entries = 0 }

and Part2 =
    type StorageCache : struct = { Entries: int }
```

Within one enclosing module, two types shall not have the same name, and two modules shall not have the same name. A type and its companion module may share a name. The compiler disambiguates the module's compiled symbol automatically. The `CompilationRepresentation` attribute is unavailable ([Special Attributes and Types](special-attributes-and-types.md#pruned-vestigial-attributes)).

```clef
type Cat : struct = { Kind: string }
    with
        member _.Meow () = printfn "meow"
        member _.Purr () = printfn "purr"

module Cat =
    let tabby : Cat = { Kind = "Tabby" }
    let purr (c: Cat) = c.Purr (); c
    let purrTwice (c: Cat) = purr (purr c)

Cat.tabby |> Cat.purr |> Cat.purrTwice

type Dog : struct = { Kind: string }
    with
        member _.Bark () = printfn "woof"
        member _.Wag () = printfn "wag"

module Dog =
    let beagle : Dog = { Kind = "Beagle" }
    let bark (d: Dog) = d.Bark (); d
    let barkTwice (d: Dog) = bark (bark d)

Dog.beagle |> Dog.bark |> Dog.barkTwice

type Cage<'Pet> = { Pet: 'Pet }

module Cage =
    let putInCage pet = { Pet = pet }
    let getPet (c: Cage<'Pet>) = c.Pet

let catCage = Cage.putInCage Cat.tabby
let dogCage = Cage.putInCage Dog.beagle

catCage |> Cage.getPet |> Cat.purr
dogCage |> Cage.getPet |> Dog.bark
```

### Function and Value Definitions in Modules

Function and value definitions in modules introduce named functions and values.

```fsgrammar
let function-or-value-defn
```

The following example defines value `x`, function `id`, and recursive function `fib` (recursive
functions declare `let rec`):

```clef
module M =
    let x = 1
    let id x = x
    let rec fib x = if x <= 2 then 1 else fib (x - 1) + fib (x - 2)
```

Function and value definitions in modules may declare explicit type variables and type constraints:

```clef
let pair<'T>(x : 'T) = (x, x)
let same<'T when 'T : equality>(x : 'T) (y : 'T) = x = y
```

A module-level value definition with explicit type parameters SHALL have a pure or function body ([§](namespaces-and-modules.md#type-function-definitions-in-modules)). A non-generalizable module-level `let` binding that leaves an unfixed type or measure variable after checking the enclosing module SHALL be refused and requires an explicit type annotation ([§](inference-constraint-solving.md#generalization)).

Function and value definitions may specify retained attributes ([Special Attributes and Types](special-attributes-and-types.md))
and carry lifecycle metadata through standardized `///` tags ([Source Documentation §3.2](source-documentation.md#32-extensible--tag-grammar)):

```clef
/// @deprecated: Replaced by pair 1 2.
let oneTwoPair = ( 1 , 2 )

/// @deprecated: Replaced by pair.
let pear v = (v, v)

[<MustUse("the parsed header must be checked")>]
let parseHeader (bytes: ReadOnlyView<int>) : Result<int, string> = ...
```

By the use of [pattern matching](patterns.md), a value definition can define more than one value. In such cases,
attributes and documentation tags apply to each value.

```clef
// A value definition that defines two values, each deprecated
/// @deprecated: Replaced by the named constants.
let (a, b) = (1, 2)
```

Values may be declared mutable:

```fsharp
// A value definition that defines a mutable value
let mutable count = 1
let freshName() = (count <- count + 1; count)
```

Function and value definitions in modules are processed in the same way as function and value
definitions in expressions ([§](inference-constraint-solving.md#checking-and-elaborating-function-value-and-member-definitions)), with the following adjustments:

- Each defined value may have an accessibility annotation ([§](namespaces-and-modules.md#accessibility-annotations)). By default, the accessibility
    annotation of a function or value definition in a module is `public`.
- Each defined value is _externally accessible_ if its accessibility annotation is `public` and it is not
    hidden by an explicit signature. Externally accessible values are guaranteed to have compiled
    representations in the output binary.
- Each defined value can be used to satisfy the requirements of any signature for the module
    ([Signature Conformance](namespace-and-module-signatures.md#signature-conformance)).
- Each defined value is subject to arity analysis ([Arity Inference](inference-supplementary.md#arity-inference)).
- Values may have attributes.

The `ThreadStatic` and `ContextStatic` attributes shall not appear in Clef programs. Thread-local storage uses platform-specific mechanisms.

### Literal Definitions in Modules

Value definitions in modules may carry the contextual `literal` binding modifier (`let literal`).
It declares a compile-time constant. Supported constants include `int`, `bool`, `char`,
`float` (positive, negative and scientific notation), `string` and enumeration values.
The `[<Literal>]` attribute is unavailable.

```clef
let literal PI = 3.141592654
let literal DOC_MAX_ENTRIES = 1024
```

Literal values may be used in retained attribute arguments and in pattern matching. For example:

```clef
let literal StartOfWeek = DayOfWeek.Monday

let feeling(day) =
    match day with
    | StartOfWeek -> "rough"
    | _ -> "great"
```

`literal` is contextual: it is a binding modifier only between `let` and the bound identifier, and
**SHALL NOT** become a reserved identifier (`let literal = "ok"` binds an ordinary value named
`literal`).

A value declared with `let literal` is subject to the following restrictions:

- It shall not be marked `mutable` or `inline`.
- The right-hand side shall be a well-typed _literal constant expression_ in one of the following forms.
  - A simple constant expression other than `()` or an octet-array literal.
  - A reference to another literal.
  - A bitwise combination of literal constant expressions.
  - A `+` concatenation of two string literal constant expressions.
  - `enum x` or `LanguagePrimitives.EnumOfValue x` where `x` is a literal constant expression.

### Grade-0 Definitions in Modules

The contextual binding modifier `gradeZero` (`let gradeZero f ...`, or `val gradeZero` on a bodyless
foreign-extern declaration) declares the binding
Grade-0 pure ([Grade Discipline](grade-discipline.md)). The module trait `gradeZero`
([Module Traits](#module-traits)) applies the same modifier to every binding in a module. The `[<GradeZero>]` attribute is unavailable.

```clef
let gradeZero pureHash (x: int) : int = x * 31
```

Like `literal`, `gradeZero` is contextual and **SHALL NOT** become a reserved identifier
(`let gradeZero = 0` binds an ordinary value).

### Type Function Definitions in Modules

Value definitions within modules may have explicit generic parameters. For example, `‘T` is a generic
parameter to the value `empty`:

```fsharp
let empty<'T> : List<'T> = Empty
```

A module-level value with explicit generic parameters and no explicit
value parameters, such as `sizeof<'T>`, `Set.empty<'T>` or
`Map.empty<'Key, 'Value>`, shall be a pure expression or a function
expression. An effectful polymorphic operation shall take an explicit
`unit` parameter, as in `let next<'T> () = ...`.

Type information is resolved at compile time. The size query is
`sizeof<'T>`. The operation `typeof<'T>` is unavailable.

A pure generic value definition shall not occur inside a type, expression
or computation expression.

### Active Pattern Definitions in Modules

A value definition within a module that has an `active-pattern-op-name` introduces pattern-matching
tags into the environment when the module is accessed or opened. For example,

```clef
let (|A|B|C|) x = if x < 0 then A elif x = 0 then B else C
```

introduces pattern tags `A`, `B`, and `C` into the _PatItems_ table in the name resolution environment.

### “do” statements in Modules

A `do` statement within a module has the following form:

```fsgrammar
do expr
```

The expression `expr` SHALL have type `unit`. If `expr` has a non-`unit` type, it is a compile-time error (discarding a non-`unit` value requires an explicit `ignore expr`).

## Import Declarations

Module definitions and their signatures can include _import declarations_ in the
following form:

```fsgrammar
open long-ident
```

Import declarations make elements of other modules accessible
by the use of unqualified names. For example:

```clef
module Geometry =
    let origin = (0.0, 0.0)

module Drawing =
    open Geometry
    let start = origin
```

An import declaration resolves `long-ident` to its module environment and adds its accessible declarations into scope ([§](inference-name-resolution.md#name-resolution-in-module-and-namespace-paths)). Opening a module that carries the `requireQualifiedAccess` trait is a compile-time error.

## Module Abbreviations

A module abbreviation defines a local name for a module long identifier, as follows:

```fsgrammar
module ident = long-ident
```

For example:

```clef
module Geometry =
    let origin = (0.0, 0.0)

module Drawing =
    module G = Geometry
    let start = G.origin
```

Module abbreviations can be used in module definitions and their signatures, and are implicitly private to the enclosing module.

## Accessibility Annotations

Accessibilities may be specified on declaration elements in modules and on members in types. The table lists the accessibilities that can appear in user code:

| Accessibility | Description |
| --- | --- |
| `public` | No restrictions on access. |
| `private` | Access is permitted only from the enclosing type or module. |
| `internal` | Access is permitted only from within the enclosing package or project. |

The default accessibilities are `public`. Specifically:

- Function definitions, value definitions, nested modules, and type definitions in modules are public.
- Members in type definitions are public.

A module abbreviation shall not carry an accessibility modifier. It is available only in its enclosing module from its point of definition onward.

- `private` on a member means “private to the enclosing type or module.”
- `private` on a function, value, type, or nested module definition means “private to the enclosing module.”

Non-public entities are not accessible from outside their defining scope.

The implementation shall enforce accessibility at compile time and shall not export non-public symbols in the native binary's symbol table.

Accessibility modifiers shall appear only in the locations summarized in the following table.

| Component | Location | Example |
| --- | --- | --- |
| Function or value <br>definition in module | Precedes identifier | `let private x = 1`<br>`let inline private f x = 1`<br>`let mutable private x = 1` |
| Module definition | Precedes identifier | `module private M =`<br>`let x = 1` |
| Type definition | Precedes identifier | `type private C = A \| B`<br>`type private C<'T> = A \| B` |
| Struct constructor | Precedes constructor arguments | `type C private(x: int) : struct = ...` |
| Member definition | Precedes identifier (cannot appear on individual union cases) | `member private x.X = 1` |
| Explicit property get or set | Precedes identifier | `member __.Item`<br> `with private get i = 1` <br>`and private set i v = ()` |
| Type representation | Precedes identifier | `type Cases = private \| A \| B` |
