---
title: "Namespaces and Modules"
weight: 220
category: Language
status: normative
---

Clef is primarily an expression-based language. Source code units are made up of _declarations_,
some of which can contain further declarations. Declarations are grouped using _module definitions_
and [_type definitions_](type-definitions.md). Clef has no `namespace` keyword or CLR namespace
construct; hierarchical names are expressed directly with dotted module paths (`module A.B.C`) and
nested `module` definitions. Types and modules may contain member, function, and value
definitions, which contain expressions.

Declaration elements are processed in the context of an _environment_. The definition of the
elements of an environment is found in [§](inference-name-resolution.md#name-resolution).

> **NORMATIVE**: Modules in Clef organize names, not compilation, and are **open across files**.
> Multiple source files — and nested `module` declarations — MAY declare and contribute into the
> same module path (for example, `module MyCompany.MyLibrary` in two files contributes declarations
> into the single `MyCompany.MyLibrary` module environment); Clef does not retain F#/CLR's
> single-file static-class restriction on modules. Duplicate value or type definitions within the
> same module path remain compile-time errors. Mutual references between modules — and between
> types or values within modules — are resolved by CCS's syntactic dependency analysis (see
> [§](program-structure.md#compilation-pipeline)), not by recursion keywords. Clef has no `let rec`,
> no `and` for grouping mutual definitions, and no `module rec`. The `[<AutoOpen>]` attribute is not
> part of Clef; module re-exports are explicit. See [§](special-attributes-and-types.md) for the
> attribute set.

```fsgrammar
top-module-decl :=
    attributes~opt module access~opt long-ident module-elems

module-defn :=
    attributes~opt module access~opt ident = module-defn-body

module-defn-body :=
    begin module-elems~opt end

module-elem :=
    module-function-or-value-defn           -- function, value, or bodyless foreign-extern val declarations
    type-defns                              -- type definitions
    module-defn                             -- nested module definitions
    module-abbrev                           -- module abbreviations
    import-decl                             -- import declarations
    compiler-directive-decl                 -- compiler directives

module-function-or-value-defn :=
    attributes~opt let function-defn
    attributes~opt let value-defn
    foreign-extern-attrs val access~opt ident pat1 ... patn : type   -- bodyless callable extern
    foreign-extern-attrs val access~opt ident : type                 -- bodyless value extern
    attributes~opt do expr

import-decl := open long-ident

module-abbrev := module ident = long-ident

compiler-directive-decl := # ident string ... string

module-elems := module-elem ... module-elem

access :=
    private
    internal
    public
```

## Top-Level and Open Multi-File Modules

Modules are the sole top-level organizational unit in Clef. A file begins with a dotted or simple
top-level `module` declaration:

```fsharp
module MyCompany.MyLibrary

let x = 1
```

Because Clef modules are not compiled to single-file CLR static classes, **any number of files may
contribute to the same module path**, and nested `module` blocks with the same path merge into the
same module environment:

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

All contributions to a module path are in mutual scope across files in any source order. CCS detects
mutual references, elaborates dependent modules in dependency order, and exposes the
strongly-connected components of the file-level reference graph through its public API.

## Module Definitions

A module definition is a named collection of declarations such as values, types, and function values.
Grouping code in modules helps keep related code together and helps avoid name conflicts in your
program. For example:

```fsharp
module MyModule =
    let x = 1
    type Foo = A | B
    module MyNestedModule =
        let f y = y + 1
        type Bar = C | D
```

When a module definition `M` is checked in an environment `env0`, the individual declarations are
checked in order and an overall _module signature_ `Msig` is inferred for the module. An entry for `M` is
then added to the _ModulesAndNamespaces_ table to environment `env0` to form the new environment
used for checking subsequent modules.

Module definitions, like namespace declaration groups, are processed in dependency order. Mutual
references between modules are supported without recursion keywords.

The following code is well-formed in Clef regardless of textual module order:

```fsharp
module Part1 =

    let x = Part2.StorageCache()

module Part2 =

    type StorageCache() =
        member cache.Clear() = ()
```

No two types or modules may have identical names in the same namespace. If a type and a module in the same assembly and namespace are given the same name, the compiler will automatically append `Module` as a suffix to the compiled name. The
`[<CompilationRepresentation(CompilationRepresentationFlags.ModuleSuffix)>]` attribute can be used to cause a module name to always be appended with `Module`.

```fsharp
type Cat(kind: string) =
    member x.Meow() = printfn "meow"
    member x.Purr() = printfn "purr"
    member x.Kind = kind

[<CompilationRepresentation(CompilationRepresentationFlags.ModuleSuffix)>]
module Cat = // Cat is explicitly compiled as CatModule

    let tabby = Cat "Tabby"
    let purr (c:Cat) = c.Purr(); c
    let purrTwice (c:Cat) = purr (purr c)

Cat.tabby |> Cat.purr |> Cat.purrTwice

type Dog(kind: string) =
    member x.Bark() = printfn "woof"
    member x.Wag() = printfn "wag"
    member x.Kind = kind

module Dog = // Dog is implicitly compiled as DogModule

    let beagle = Dog "Beagle"
    let bark (d:Dog) = d.Bark(); d
    let barkTwice (d:Dog) = bark (bark d)

Dog.beagle |> Dog.bark |> Dog.barkTwice

type Cage<'Pet>(pet: 'Pet) =
    member x.Pet = pet

module Cage = // Cage is compiled as Cage because Cage<'Pet> is a generic type so the name does not conflict
    let putInCage pet = Cage pet
    let getPet (cage: Cage<'Pet>) = cage.Pet

let catCage = Cage.putInCage Cat.tabby
let dogCage = Cage.putInCage Dog.beagle

catCage |> Cage.getPet |> Cat.purr
dogCage |> Cage.getPet |> Dog.bark
```

### Function and Value Definitions in Modules

Function and value definitionsin modules introduce named values and functions.

```fsgrammar
let function-or-value-defn
```

The following example defines value `x` and functions `id` and `fib`. Recursion is implicit; CCS
detects the self-reference in `fib` from its body:

```fsharp
module M =
    let x = 1
    let id x = x
    let fib x = if x <= 2 then 1 else fib (x - 1) + fib (x - 2)
```

Function and value definitions in modules may declare explicit type variables and type constraints:

```fsharp
let pair<'T>(x : 'T) = (x, x)
let same<'T when 'T : equality>(x : 'T) (y : 'T) = x = y
```

A value definition that has explicit type variables is called a type function ([§](namespaces-and-modules.md#type-function-definitions-in-modules)).

Function and value definitions may specify attributes:

```fsharp
// A value definition with the Obsolete attribute
[<Obsolete("Don't use this")>]
let oneTwoPair = ( 1 , 2 )

// A function definition with an attribute
[<Obsolete("Don't use this either")>]
let pear v = (v, v)
```

By the use of [pattern matching](patterns.md), a value definition can define more than one value. In such cases,
the attributes apply to each value.

```fsharp
// A value definition that defines two values, each with an attribute
[<Obsolete("Don't use this")>]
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
    ([§](namespace-and-module-signatures.md#signature-conformance)).
- Each defined value is subject to arity analysis ([§](inference-supplementary.md#arity-inference)).
- Values may have attributes.

> **Clef Note**: The `ThreadStatic` and `ContextStatic` attributes are not available in Clef. Thread-local storage uses platform-specific mechanisms.

### Literal Definitions in Modules

Value definitions in modules may have the `Literal` attribute. This attribute causes the value to be
compiled as a constant. For example:

```fsharp
[<Literal>]
let PI = 3.141592654
```

Literal values may be used in custom attributes and pattern matching. For example:

```fsharp
[<Literal>]
let StartOfWeek = DayOfWeek.Monday

[<MyAttribute(StartOfWeek)>]
let feeling(day) =
    match day with
    | StartOfWeek -> "rough"
    | _ -> "great"
```

A value that has the `Literal` attribute is subject to the following restrictions:

- It may not be marked `mutable` or `inline`.
- It may not also have the `ThreadStatic` or `ContextStatic` attributes.
- The right-hand side expression must be a _literal constant expression_ that is both a valid
    expression after checking, and is made up of either:
  - A simple constant expression, with the exception of `()`, native integer literals, unsigned native
       integer literals, byte array literals, BigInteger literals, and user-defined numeric literals.

    or

- A reference to another literal

    or

- A bitwise combination of literal constant expressions

    or

- A `+` concatenation of two literal constant expressions which are strings

    or

- `enum x` or `LanguagePrimitives.EnumOfValue x` where `x` is a literal constant expression.

### Type Function Definitions in Modules

Value definitions within modules may have explicit generic parameters. For example, `‘T` is a generic
parameter to the value `empty`:

```fsharp
let empty<'T> : (list<'T> * Set<'T>) = ([], Set.empty)
```

A value that has explicit generic parameters but has arity `[]` (that is, no explicit function parameters)
is called a _type function_. The following are some example type functions from the F# library:

```fsharp
val sizeof<'T> : int
module Set =
    val empty<'T> : Set<'T>
module Map =
    val empty<'Key,'Value> : Map<'Key,'Value>
```

> **Clef Note**: The `typeof<'T>` type function is not available in Clef because there is no runtime type system. Type information is resolved entirely at compile time. Use `sizeof<'T>` for size queries.

Type functions are rarely used in F# programming, although they are convenient in certain
situations. Type functions are typically used for:

- Pure functions that compute type-specific information based on the supplied type arguments.
- Pure functions whose result is independent of inferred type arguments, such as empty sets and
    maps.

Type functions receive special treatment during generalization ([§](inference-constraint-solving.md#generalization)) and signature conformance
([§](namespace-and-module-signatures.md#signature-conformance)). They typically have either the `RequiresExplicitTypeArguments` attribute or the
`GeneralizableValue` attribute. Type functions may not be defined inside types, expressions, or
computation expressions.

In general, type functions should be used only for computations that do not have observable side
effects. However, type functions may still perform computations. In this example, `r` is a type function
that calculates the number of times it has been called

```fsharp
let mutable count = 1
let r<'T> = (count <- count + 1); ref ([] : 'T list);;
// count = 1
let x1 = r<int>
// count = 2
let x2 = r<int>
// count = 3
let z0 = x1
// count = 3
 
```

The elaborated form of a type function is that of a function definition that takes one argument of
type `unit`. That is, the elaborated form of

```fsgrammar
let ident typar-defns = expr
```

is the same as the compiled form for the following declaration:

```fsgrammar
let ident typar-defns () = expr
```

References to type functions are elaborated to invocations of such a function.

### Active Pattern Definitions in Modules

A value definition within a module that has an `active-pattern-op-name` introduces pattern-matching
tags into the environment when the module is accessed or opened. For example,

```fsharp
let (|A|B|C|) x = if x < 0 then A elif x = 0 then B else C
```

introduces pattern tags `A`, `B`, and `C` into the _PatItems_ table in the name resolution environment.

### “do” statements in Modules

A `do` statement within a module has the following form:

```fsgrammar
do expr
```

The expression `expr` is checked with an arbitrary initial type `ty`. After checking `expr`, `ty` is asserted to
be equal to `unit`. If the assertion fails, a warning rather than an error is reported.

A `do` statement may have attributes:

```fsharp
let main() =
    Console.WriteLine "Application started"
    0

[<EntryPoint>]
do main() |> ignore
```

## Import Declarations

Namespace declaration groups and module definitions can include _import declarations_ in the
following form:

```fsgrammar
open long-ident
```

Import declarations make elements of other namespace declaration groups and modules accessible
by the use of unqualified names. For example:

```fsharp
module Geometry =
    let origin = (0.0, 0.0)

module Drawing =
    open Geometry
    let start = origin
```

Import declarations can be used in:

- Module definitions and their signatures.
- Namespace declaration groups and their signatures.

An import declaration is processed by first resolving the `long-ident` to one or more namespace
declaration groups and/or modules [ `F1`, ..., `Fn` ] by _Name Resolution in Module and Namespace Paths_
([§](inference-name-resolution.md#name-resolution-in-module-and-namespace-paths)). For example, `Collections` may resolve to one or more namespace
declaration groups, one for each source package that contributes a namespace declaration group in the
current environment. Next, each `Fi` is added to the environment successively by using the technique
specified in [§](inference-name-resolution.md#opening-modules-and-namespace-declaration-groups). An error occurs if any `Fi` is a module that has the `RequireQualifiedAccess`
attribute.

## Module Abbreviations

A module abbreviation defines a local name for a module long identifier, as follows:

```fsgrammar
module ident = long-ident
```

For example:

```fsharp
module Geometry =
    let origin = (0.0, 0.0)

module Drawing =
    module G = Geometry
    let start = G.origin
```

Module abbreviations can be used in:

- Module definitions and their signatures.
- Namespace declaration groups and their signatures.

Module abbreviations are implicitly private to the module or namespace declaration group in which
they appear.

A module abbreviation is processed by first resolving the `long-ident` to a list of modules by _Name
Resolution in Module and Namespace Paths_ (see [§](inference-name-resolution.md#name-resolution)). The list is then appended to the set of
names that are associated with `ident` in the _ModulesAndNamespaces_ table.

Module abbreviations may not be used to abbreviate namespaces.

## Accessibility Annotations

Accessibilities may be specified on declaration elements in namespace declaration groups and
modules, and on members in types. The table lists the accessibilities that can appear in user code:

| Accessibility | Description |
| --- | --- |
| `public` | No restrictions on access. |
| `private` | Access is permitted only from the enclosing type, module, or namespace declaration group. |
| `internal` | Access is permitted only from within the enclosing assembly, or from assemblies whose name is listed using the `InternalsVisibleTo` attribute in the current assembly. |

The default accessibilities are `public`. Specifically:

- Function definitions, value definitions, and type definitions in modules are public.
- Modules and type definitions in namespaces are public.
- Members in type definitions are public.

Some definitions may not be given an accessibility and, by their nature, have
restricted lexical scope. In particular:

- Module abbreviations are lexically available only within the module or namespace
    declaration group being defined, and only from their point of their definition onward.

Note that:

- `private` on a member means “private to the enclosing type or module.”
- `private` on a function or value definition in a module means “private to the module or
    namespace declaration group.”
- `private` on a type, module, or type representation in a module means “private to the module.”

Non-public entities are not accessible from outside their defining scope.

> **Clef Note**: Accessibility is enforced at compile time. Non-public symbols are not exported in the native binary's symbol table.

Accessibility modifiers can appear only in the locations summarized in the following table.

| Component | Location | Example |
| --- | --- | --- |
| Function or value <br>definition in module | Precedes identifier | `let private x = 1`<br>`let inline private f x = 1`<br>`let mutable private x = 1` |
| Module definition | Precedes identifier | `module private M =`<br>`let x = 1` |
| Type definition | Precedes identifier | `type private C = A \| B`<br>`type private C<'T> = A \| B` |
| Struct constructor | Precedes identifier | `type [<Struct>] C private(x: int) = ...` |
| Member definition | Precedes identifier (cannot appear on individual union cases) | `member private x.X = 1` |
| Explicit property get or set | Precedes identifier | `member __.Item`<br> `with private get i = 1` <br>`and private set i v = ()` |
| Type representation | Precedes identifier | `type Cases = private \| A \| B` |
