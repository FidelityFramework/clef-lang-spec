---
title: "Type Definitions"
weight: 180
category: Language
status: normative
---

Type definitions define new named types. The grammar of type definitions is shown below.

```fsgrammar
type-defn :=
    abbrev-type-defn
    record-type-defn
    union-type-defn
    struct-type-defn
    enum-type-defn
    type-extension

type-name :=
    attributes~opt access~opt ident typar-defns~opt

type-traits :=
    ':' trait-list                -- RFC 0008 type traits (see Type Traits)

trait-list :=
    trait-item ( ',' trait-item )*

trait-item :=
    trait-name ( '(' trait-arg ( ',' trait-arg )* ')' )~opt

trait-name :=
    ident                         -- camelCase name from the closed trait table
    struct                        -- the existing `struct` keyword

trait-arg :=
    ident '=' trait-arg-val
    trait-arg-val

trait-arg-val :=
    long-ident
    int-literal
    string
    true
    false

abbrev-type-defn :=
    type-name = type                -- type abbreviations carry no traits

union-type-defn :=
    type-name type-traits~opt '=' union-type-cases type-extension-elements~opt

union-type-cases :=
    '|'~opt union-type-case '|' ... '|' union-type-case

union-type-case :=
    attributes~opt union-type-case-data

union-type-case-data :=
    ident -- null union case
    ident of union-type-field * ... * union-type-field -- n-ary union case
    ident : uncurried-sig -- n-ary union case

union-type-field :=
    type -- unnamed union field
    ident : type -- named union field

record-type-defn :=
    type-name type-traits~opt = '{' record-fields '}' type-extension-elements~opt

record-fields :=
    record-field ; ... ; record-field ;~opt

record-field :=
    attributes~opt mutable~opt volatile~opt access~opt ident : type field-mods~opt

field-mods :=
    'with' field-mod ( ',' field-mod )*

field-mod :=
    'offset' '(' int-literal ')'
    'defaultValue'

as-defn := as ident

struct-type-defn :=
    type-name primary-constr-args~opt as-defn~opt type-traits~opt '=' struct struct-type-body end

struct-type-body := type-defn-elements

enum-type-defn :=
    type-name type-traits~opt '=' enum-type-cases

enum-type-cases =
    '|'~opt enum-type-case '|' ... '|' enum-type-case

enum-type-case :=
    ident '=' const -- enum constant definition

type-extension :=
    type-name type-extension-elements

type-extension-elements := with type-defn-elements end

type-defn-element :=
    member-defn

type-defn-elements := type-defn-element ... type-defn-element

primary-constr-args :=
    attributes~opt access~opt ( simple-pat, ... , simple-pat )

simple-pat :=
    | ident
    | simple-pat : type

additional-constr-defn :=
    attributes~opt access~opt new pat as-defn = additional-constr-expr

additional-constr-expr :=
    stmt ';' additional-constr-expr -- sequence construction (after)
    additional-constr-expr then expr -- sequence construction (before)
    if expr then additional-constr-expr else additional-constr-expr
    let function-or-value-defn in additional-constr-expr
    additional-constr-init-expr

additional-constr-init-expr :=
    '{' field-initializers '}' -- explicit struct construction
    new type expr -- delegated construction

member-defn :=
    attributes~opt static~opt member access~opt method-or-prop-defn -- concrete member
    attributes~opt static~opt val mutable~opt access~opt ident : type -- value member
    additional-constr-defn -- additional struct constructor

method-or-prop-defn :=
    ident.~opt function-defn -- method definition
    ident.~opt value-defn -- property definition
    ident.~opt ident with function-or-value-defns -- property definition via get/set methods
    member ident = exp -- auto-implemented property definition
    member ident = exp with get -- auto-implemented property definition
    member ident = exp with set -- auto-implemented property definition
    member ident = exp with get,set -- auto-implemented property definition
    member ident = exp with set,get -- auto-implemented property definition

member-sig :=
    ident typar-defns~opt : curried-sig -- method or property signature
    ident typar-defns~opt : curried-sig with get -- property signature
    ident typar-defns~opt : curried-sig with set -- property signature
    ident typar-defns~opt : curried-sig with get,set -- property signature
    ident typar-defns~opt : curried-sig with set,get -- property signature

curried-sig :=
    args-spec -> ... -> args-spec -> type

uncurried-sig :=
    args-spec -> type

args-spec :=
    arg-spec * ... * arg-spec

arg-spec :=
    attributes~opt arg-name-spec~opt type

arg-name-spec :=
    ?~opt ident :
```

For example:

```fsharp
type MyInt = int
type Color = Red | Green | Blue
type Map<'T> = { entries: 'T[] }
```

Type definitions can be declared in:

- Module definitions
- Namespace declaration groups

Clef supports the following kinds of type definitions:

- Type abbreviations ([§](type-definitions.md#type-abbreviations))
- Record type definitions ([§](type-definitions.md#record-type-definitions))
- Union type definitions ([§](type-definitions.md#union-type-definitions))
- Struct type definitions ([§](type-definitions.md#struct-type-definitions))
- Enum type definitions ([§](type-definitions.md#enum-type-definitions))
- Type extension definitions ([§](type-definitions.md#type-extensions))
- Measure type definitions ([§](units-of-measure.md#measure-definitions))

With the exception of type abbreviations and type extension definitions, type definitions define
fresh, named types that are distinct from other types.

Mutual type references across type definitions in the same module or namespace are resolved
automatically by CCS's syntactic dependency analysis (see [§](program-structure.md#compilation-pipeline)):

```fsharp
type RowVector =
    { Entries: int[] }
    member x.Length = x.Entries.Length
    member x.Permute() = { ColumnVector.Entries = x.Entries }

type ColumnVector =
    { Entries: int[] }
    member x.Length = x.Entries.Length
    member x.Permute() = { RowVector.Entries = x.Entries }
```

Type definitions may contain both _static_ elements and _instance_ elements. Static
elements are accessed by using the type definition. Within a `static` definition, only the `static`
elements are in scope. Record, union, and struct definitions may contain _members_ ([§](type-definitions.md#members)).

Representation, equality, and qualification properties of a type are declared with a `camelCase` **type trait list** after the type name, its generic parameters, and any `when` constraints ([Type Traits](#type-traits)). Retained custom attributes ([Special Attributes and Types](special-attributes-and-types.md)) may still be placed immediately before a type definition:

```clef
type X1 : struct = { Value: int }

type Map<'K, 'V when 'K : comparison> : struct = { Keys: ReadOnlyView<'K>; Values: ReadOnlyView<'V> }

[<JsHostClass("Response")>]
type Response = JsRef<ResponseTag>
```

## Type Definition Group Checking and Elaboration

CCS checks a dependency-ordered strongly connected component of type definitions by determining the basic shape of the definitions and then filling in the details. In overview, a type definition group is checked as follows:

1. For each type definition:
    - Determine the generic arguments, accessibility, and kind of the type definition.
    - Determine whether the type definition supports structural equality and/or comparison.
    - Elaborate the explicit constraints for the generic parameters.
2. For each type definition:
    - Establish type abbreviations.
    - Detect any cyclic abbreviations.
    - Verify the consistency of types in fields and union cases.
3. For each type definition:
    - Determine the union cases and fields of each new type definition.
    - Check the union cases and fields as described in the corresponding sections of this chapter.
4. For each member, add items that represent the members to the environment as a recursive group.
5. Check the members, function, and value definitions in order and apply incremental generalization.

In the context in which type definitions are checked, the type definition itself is in scope, as are all
members and other accessible functionality of the type. This context enables recursive references to
the accessible static content and members of a type.

In more detail, given an initial environment `env`, a type definition group is checked as described in
the following paragraphs.

First, check the individual type definitions. For each type definition:

1. Determine the number, names, and sorts of generic arguments of the type definition.
    - For each generic argument, if a `Measure` attribute is present, mark the generic argument as a
       measure parameter. The generic arguments are initially inference parameters, and
       additional constraints may be inferred for these parameters.
    - For each type definition `T`, the subsequent steps use an environment `envT` that is produced
       by adding the type definitions themselves and the generic arguments for `T` to `env`.
2. Determine the accessibility of the type definition.
3. Determine and check the basic kind of the type definition ([§](type-definitions.md#type-kind-inference)).
4. Mark the type definition as a measure type definition if a `Measure` attribute is present.
5. If the type definition is generic, infer whether the type definition supports structural equality and/or comparison.
6. Elaborate and add the explicit constraints for the generic parameters of the type definition, and
    then generalize the generic parameters. Inference of additional constraints is not permitted.
7. If the type definition is a type abbreviation, elaborate and establish the type being abbreviated.
8. If the type definition is a type abbreviation, check that the type abbreviation is not cyclic.
9. Check whether the type definition supports zero-initialized default construction.
10. Recheck the following to ensure that constraints are consistent:
    - The type being abbreviated, if any.
    - The explicit constraints for any generic parameters, if any.
11. Determine the union cases and fields, if any, of the type definition. Check and elaborate the types that the union cases and fields include.
12. For each type definition that is a struct (including `: struct` records and unions), check that the struct-inclusion graph is not cyclic. This check ensures that a value-layout struct does not contain itself by value without indirection:

    a) Create a graph with one node for each type definition.

    b) Close the graph under edges `(T1, T2)` where `T1` is a struct and `T2` is a type that stores a value of type `T1<...>` inline for some instantiation.

    c) Check for cycles.

    A struct `S<typars>` storing a static field of type `S<typars>` is allowed.
13. Collectively add the elaborated member items that represent the members for all new type definitions to the environment as a recursive group ([§](type-definitions.md#members)).
14. If a struct type definition has a primary constructor, create a member item to represent the primary constructor.

After these steps are complete for each type definition, check the members. For each member:

1. If the member is in a generic type, create a copy of the type parameters for the generic type and add the copy to the environment for that member.
2. If the member has explicit type parameters, elaborate these type parameters and any explicit constraints.
3. If the member has syntactic parameters, assign an initial type to the elaborated member item based on the patterns that specify arguments for the members.
4. If the member is an instance member, assign a type to the instance variable.

Finally, check the function, value, and member definitions of each new type definition in order as a recursive group.

## Type Kind Inference

In Clef, every named type definition has an explicit syntactic kind:

- `{ ... }` defines a record type (or a value-layout struct record when declared `type R : struct = { ... }`).
- `| Case ...` defines a discriminated union (or a value-layout struct union when declared `type U : struct = | ...`).
- `| Name = const` defines an enumeration type.
- `struct ... end` or `type S : struct =` with `val` fields / primary constructor defines a struct type.
- `type Name = existing-type` defines a type abbreviation.

The `struct` trait may appear on explicit `struct`/`end` definitions, record definitions, and union definitions. It may not be applied to type abbreviations or enumeration types.

## Type Traits

Following [RFC 0008](../rfcs/rfc-0008-attribute-rationalization.md), type-level representation and equality properties are written as a comma-delimited `camelCase` trait list after `:` in the type header (`type T : trait1, trait2(...) =`). Trait names are drawn from a **closed** compiler table, are contextual after `:` in a type header, and **SHALL NOT** become reserved identifiers (`let flags = 2` and a record field named `offset` remain valid). An unrecognized trait name or trait argument name **SHALL** be rejected with `CCS0041 [UnknownTrait]`. Applying the former bracketed attribute form (`[<Struct>]`, `[<StructLayout(...)>]`, `[<NoEquality>]`, and so on) **SHALL** be rejected with `CCS0040 [RemovedAttribute]` ([Special Attributes and Types](special-attributes-and-types.md#removed-attribute-diagnostics)).

Generic type parameters and `when` constraints precede the trait list: `type Map<'K, 'V when 'K : comparison> : struct = { ... }`. For a struct with a primary constructor, the trait list follows the constructor arguments: `type Complex(r: float, i: float) : struct = ...`. Abstract types inside `signature ... end` may carry compatible traits without `=` (for example `type Handle : noEquality`; see [Namespace and Module Signatures](namespace-and-module-signatures.md)).

| Trait | Applies To | Meaning |
| --- | --- | --- |
| `struct` | Records, unions, `struct ... end` definitions | Value-layout representation with deterministic stack or arena layout (replaces `[<Struct>]`). |
| `struct(layout = Sequential \| Explicit \| BitPacked, alignment = Natural \| CacheLine \| Page, pack = 1)` | Same as `struct` | Pure single-struct representation metadata (replaces `[<StructLayout(...)>]`); see [Special Attributes and Types](special-attributes-and-types.md#memory-and-layout-traits). Invalid argument names or values, invalid `pack`, or unbounded `BitPacked` fields retain the existing diagnostics `CCS8531`, `CCS8532`, `CCS8533`, and `CCS8535`. |
| `structOfArrays` / `structOfArrays(alignment = Natural \| CacheLine \| Page)` | Records | Explicit Struct-of-Arrays layout (replaces `[<StructOfArrays>]`); see [Access Kinds](access-kinds.md). |
| `flags` | Enumerations | Bit-flag enumeration whose cases may be combined (replaces `[<Flags>]`). |
| `noCopy` | Struct types | Values are passed by reference (`inref<'T>`) rather than copied (replaces `[<NoCopy>]`). |
| `noEquality` | Any type | No structural equality or hashing is generated ([Equality Traits](#equality-traits)). |
| `noComparison` | Any type | No structural comparison is generated ([Comparison Traits](#comparison-traits)). |
| `customEquality` | Structural types | The type supplies its own equality witness. |
| `customComparison` | Structural types | The type supplies its own comparison witness. |
| `requireQualifiedAccess` | Records, unions, enumerations | Field labels or union cases must be qualified with the type name. |

```clef
type InterpEntryPacked : struct(layout = BitPacked) = {
    StartOff : int
    Brace    : int
    Kind     : int
} invariant (0 <= Kind && Kind <= 3 && 0 <= Brace && Brace <= 1023)

type DocEntrySoA : structOfArrays(alignment = CacheLine), noCopy = {
    TextOff : View<SourceOffset>
    TextLen : View<SourceOffset>
} invariant (TextLen.Length = TextOff.Length && View.disjoint TextOff TextLen)

type AccessBits : flags =
    | Read  = 1
    | Write = 2

type Token : noEquality, noComparison, requireQualifiedAccess =
    | Ident of int
    | Punct of int
```

### Field Modifiers

Record and struct fields carry two kinds of modifiers in place of the former `[<VolatileField>]` / `[<Volatile>]`, `[<FieldOffset(...)>]`, and `[<DefaultValue>]` attributes:

1. **Prefix `volatile`:** `mutable volatile Field : Type` marks a mutable field whose accesses use volatile memory semantics (memory-mapped I/O and peripheral access). `volatile` is contextual after `mutable` (or `val mutable`) and **SHALL NOT** become a reserved identifier.
2. **Trailing `with` field modifiers:** `Field : Type with field-mod (',' field-mod)*` inside `{ ... }` or `struct ... end`, supporting:
   - `offset(n)` — byte offset of the field from the start of a `struct(layout = Explicit)` type;
   - `defaultValue` — the field is zero-initialized, which requires compiler-derived `ZeroInhabited('T)` (`CCS8530` otherwise).

`with` inside `{ ... }` is LL(1)-unambiguous because a type-extension `with member ...` only occurs after the closing `}`. Field modifiers terminate at the end of the field's line under the offside rule; the next aligned field begins a new `record-field`.

```clef
type UartRegs : struct(layout = Explicit) = {
    mutable volatile Status : int with offset(0)
    Control                 : int with offset(4), defaultValue
}
```

## Type Abbreviations

Type abbreviations define new names for other types. For example:

```fsharp
type PairOfInt = int * int
```

Type abbreviations are expanded and erased during compilation and do not appear in the
elaborated form of Clef declarations, nor can they be referred to or accessed at runtime.

The process of repeatedly eliminating type abbreviations in favor of their equivalent types must not
result in an infinite type derivation. For example, the following are not valid type definitions:

```fsharp
type X = option<X>

type Identity<'T> = 'T
type Y = Identity<Y>
```

The constraints on a type abbreviation must satisfy any constraints that the abbreviated type
requires.

For example, assuming the following declaration:

```fsharp
type Keyed<'T when 'T : equality> = { Key: 'T; Count: int }
```

the following is permitted:

```fsharp
type KeyedEntry<'T when 'T : equality> = Keyed<'T>
```

whereas the following is not permitted:

```fsharp
type BadKeyed<'T> = Keyed<'T> // invalid: missing 'T : equality constraint
```

Type abbreviations can define additional constraints, so the following is permitted:

```fsharp
type OrderedKeyed<'T when 'T : comparison> = Keyed<'T>
```

The right side of a type abbreviation must use all the declared type variables that appear on the left
side, **except** when a declared type variable is referenced by a `when` constraint clause on the
abbreviation (for example `type StrAttr<'Inst, 'V when 'V : (string | ('Inst -> string))> = 'V`,
see [Closed-Set Type Constraints and Static Type Matching §3.3.1](closed-set-type-constraints.md)).
For this purpose, the order of type variables that are used on the right-hand side of a type
definition is determined by their left-to-right occurrence in the type.

For example, the following is not a valid type abbreviation.

```fsharp
type Drop<'T,'U> = 'T * 'T // invalid: dropped type variable
```

> Note: This restriction simplifies the process of guaranteeing a stable and consistent compilation to generic native code.

Type abbreviations may be declared `internal` or `private`.

> Note: Private type abbreviations are still, for all purposes, considered equivalent to the
abbreviated types.

## Record Type Definitions

A _record type definition_ introduces a type in which all the inputs that are used to construct a value
are accessible as properties on values of the type. For example:

```fsharp
type R1 =
    { x : int;
    y : int }
    member this.Sum = this.x + this.y
```

In this example, the integers x and y can be accessed as properties on values of type R1.

Record fields may be marked mutable. For example:

```fsharp
type R2 =
    { mutable x : int;
      mutable y : int }
    member this.Move(dx,dy) =
        this.x <- this.x + dx
        this.y <- this.y + dy
```

The `mutable` attribute on `x` and `y` makes the assignments valid.

Clef has no class inheritance, so record types are never extended by subtyping; there is no `Sealed` or abstract-class form (both former attributes are pruned and rejected with `CCS0040`).

Record types are reference types unless declared with the `struct` trait (see [§](type-definitions.md#struct-type-definitions)).

### Members in Record Types

Record types may declare members ([§](type-definitions.md#members)), overrides, and interface implementations. Like all types
with overrides and interface implementations, they are subject to _Dispatch Slot Checking_ ([§](inference-supplementary.md#dispatch-slot-checking)).

### Name Resolution and Record Field Labels

For a record type, the record field labels `field1` ... `field`_ are added to the _FieldLabels_ table of the
current name resolution environment unless the record type carries the `requireQualifiedAccess`
trait.

Record field labels in the _FieldLabels_ table play a special role in _Name Resolution for Members_
([§](inference-name-resolution.md#name-resolution)): an expression’s type may be inferred from a record label. For example:

```fsharp
type R = { dx : int; dy: int }
let f x = x.dx // x is inferred to have type R
 
```

In this example, the lookup `.dx` is resolved to be a field lookup.

### Structural Hashing, Equality, and Comparison for Record Types

Record types implicitly implement the following interfaces and dispatch slots unless they are
explicitly implemented as part of the definition of the record type:

```fsharp
interface IStructuralEquatable
interface IStructuralComparable
interface IComparable
override GetHashCode : unit -> int
override Equals : 'T -> bool  // where 'T is the record type
 
```

> **Clef Note**: In Clef, `Equals` uses the specific type rather than `obj`. Equality comparison is resolved at compile time through SRTP constraints.

The implicit implementations of these interfaces and overrides are described in [§](type-definitions.md#equality-hashing-and-comparison).

### With/End in Record Type Definitions

Record type definitions can include `with`/`end` tokens, as the following shows:

```fsharp
type R1 =
    { x : int;
      y : int }
    with
        member this.Sum = this.x + this.y
    end
```

The `with`/`end` tokens can be omitted if the type-defn-elements vertically align with the `{` in the
`record-fields`. The semicolon (`;`) tokens can be omitted if the next `record-field` vertically aligns
with the previous `record-field`.

## Union Type Definitions

A [_union type definition_](discriminated-union-representation.md) is a type definition that includes one or more _union cases_. For example:

```fsharp
type Message =
    | Result of string
    | Request of int * string
    member x.Name = match x with Result(nm) -> nm | Request(_,nm) -> nm
```

Union case names must begin with an uppercase letter, which is defined to mean any Unicode character in the "Lu" (uppercase letter) category.

The union cases `Case1` ... `CaseN` have module scope and are added to the _ExprItems_ and _PatItems_
tables in the name resolution environment. This means that their unqualified names can be used to
form both expressions and patterns, unless the union type carries the `requireQualifiedAccess`
trait.

Parentheses are significant in union definitions. Thus, the following two definitions differ:

```fsharp
type CType = C of int * int
type CType = C of (int * int)
```

The lack of parentheses in the first example indicates that the union case takes two arguments. The
parentheses in the second example indicate that the union case takes one argument that is a first-
class tuple value.

Union fields may optionally be named within each case of a union type. For example:

```fsharp
type Shape =
    | Rectangle of width: float * length: float
    | Circle of radius: float
    | Prism of width: float * float * height: float
```

The names are referenced when [pattern matching on union values](patterns.md) of this type. When using pattern
matching with multiple fields, semicolons are used to delimit the named fields, e.g. `Prism(width=w; height=h).`

The following declaration defines a type abbreviation if the named type `A` exists in the name
resolution environment. Otherwise it defines a union type.

```fsharp
type OneChoice = A
```

To disambiguate this case and declare an explicit union type, use the following:

```fsharp
type OneChoice =
    | A
```

### Members in Union Types

Union types may declare members ([§](type-definitions.md#members)), overrides, and interface implementations. As with all
types that declare overrides and interface implementations, they are subject to _Dispatch Slot
Checking_ ([§](inference-supplementary.md#dispatch-slot-checking)).

### Structural Hashing, Equality, and Comparison for Union Types

Union types implicitly implement the following interfaces and dispatch slots unless they are explicitly
implemented as part of the definition of the union type:

```fsharp
interface IStructuralEquatable
interface IStructuralComparable
interface IComparable
override GetHashCode : unit -> int
override Equals : 'T -> bool  // where 'T is the union type
 
```

> **Clef Note**: In Clef, `Equals` uses the specific type rather than `obj`. Equality comparison is resolved at compile time through SRTP constraints.

The implicit implementations of these interfaces and overrides are described in [§](type-definitions.md#equality-hashing-and-comparison).

### With/End in Union Type Definitions

Union type definitions can include `with`/`end` tokens, as the following shows:

```fsharp
type R1 =
    { x : int;
      y : int }
    with
        member this.Sum = this.x + this.y
    end
```

The `with`/`end` tokens can be omitted if the type-defn-elements vertically align with the `{` in the
record-fields. The semicolon (`;`) tokens can be omitted if the next _record-field_ vertically aligns
with the previous _record-field_.

For union types, the `with`/`end` tokens can be omitted if the type-defn-elements vertically alignwith
the first `|` in the union-type-cases. However, `with`/`end` must be present if the `|` tokens align with the
`type` token. For example:

```fsharp
/// Note: this layout is permitted
type Message =
    | Result of string
    | Request of int * string
    member x.Name = match x with Result(nm) -> nm | Request(_,nm) -> nm

/// Note: this layout is not permitted
type Message =
| Result of string
| Request of int * string
member x.Name = match x with Result(nm) -> nm | Request(_,nm) -> nm
```

## Struct Type Definitions

A _struct type definition_ is a type definition whose instances are stored inline inside the stack frame or
object of which they are a part. The type is represented as a value type with [deterministic memory layout](type-representation-architecture.md).
For example:

```fsharp
type Complex =
    struct
        val real: float;
        val imaginary: float
        member x.R = x.real
        member x.I = x.imaginary
    end
```

> Note: The `struct`/`end` tokens can be omitted when lightweight syntax is used, in which
case Type Kind Inference ([§](type-definitions.md#type-kind-inference)) is used to determine the kind of the type.

Because structs undergo type kind inference ([§](type-definitions.md#type-kind-inference)), the following is valid:

```clef
type Complex(r:float, i:float) : struct =
    member x.R = r
    member x.I = i
```

Structs may have primary constructors:

```clef
type Complex(r : float, i : float) : struct =
    member x.R = r
    member x.I = i
```

Structs that have primary constructors must accept at least one argument.

Structs may have additional constructors. For example:

```clef
type Complex(r : float, i : float) : struct =
    member x.R = r
    member x.I = i
    new(r : float) = new Complex(r, 0.0)
```

The fields in a struct may be mutable only if the struct does not have a primary constructor. For
example:

```clef
type MutableComplex : struct =
    val mutable real : float;
    val mutable imaginary : float
    member x.R = x.real
    member x.I = x.imaginary
    member x.Change(r, i) = x.real <- r; x.imaginary <- i
```

Struct types may declare instance and static members.

Structs may not have instance `let` or `do` statements. For example, the following is
not valid:

```clef
type BadStruct1(def : int) : struct =
    do () // invalid: structs cannot use instance 'do'
```

Structs may have static `let` or `do` bindings.

A struct type must be valid according to the native compilation rules for structs; in particular, recursively
constructed structs are not permitted. For example, the following type definition is not permitted,
because the size of `BadStruct2` would be infinite:

```clef
type BadStruct2 : struct =
    val data : float;
    val rest : BadStruct2
```

Likewise, the implied size of the following struct would be infinite:

```clef
type BadStruct3 (data : float, rest : BadStruct3 ) : struct =
    member s.Data = data
    member s.Rest = rest
```

If the types of all the fields in a struct type permit default initialization, the struct type has an _implicit
default constructor_, which initializes all the fields to the default value. For example, the `Complex` type
defined earlier in this section permits default initialization.

```clef
type Complex(r : float, i : float) : struct =
    member x.R = r
    member x.I = i

    new(r : float) = new Complex(r, 0.0)

let zero = Complex()
```

> Note: The existence of the implicit default constructor for structs means that all struct types can be zero-initialized. F# does not permit direct use of default constructors for F# struct types unless all field types admit default initialization.
<br>
> **Clef Note**: In Clef, struct types are always default-constructible with zero-bit initialization. Public struct types should be designed with the existence of the default zero-initializing constructor in mind.

[Record Type Definitions](#record-type-definitions) may also use the `struct` trait to change their representation from a reference type to a value type:

```clef
type Vector3 : struct = { X: float; Y: float; Z: float }
```

Struct layout, alignment, and per-field placement are declared with `struct(...)` trait arguments and [Field Modifiers](#field-modifiers):

```clef
type PacketHeader : struct(layout = Sequential, pack = 1) = {
    Tag    : byte
    Length : int
}
```

Record structs have the following limitations:

- Unlike normal F# structs you cannot call the default constructor

## Enum Type Definitions

An _enum type definition_ has values that are represented by integer constants. Enum type definitions are declared by specifying integer constants in a format that is syntactically similar to a union type definition. For example:

```fsharp
type Color =
    | Red = 0
    | Green = 1
    | Blue = 2

let rgb = (Color.Red, Color.Green, Color.Blue)

let show(colorScheme) =
    match colorScheme with
    | (Color.Red, Color.Green, Color.Blue) -> printfn "RGB in use"
    | _ -> printfn "Unknown color scheme in use"
```

The example defines the enum type `Color`, which has the values `Red`, `Green`, and `Blue`, mapped to
the constants `0`, `1`, and `2` respectively. The values are accessed by their qualified names: `Color.Red`,
`Color.Green`, and `Color.Blue`.

Each case MUST be given a compile-time constant integer (`int`) or `char` value (all cases sharing the same kind). For integral enums, the underlying bit-width and signedness are determined statically from the declared value range $[\min v_i, \max v_i]$ per [Width Inference §3](width-inference.md) and settled to the covering target carrier per [Width Inference §8](width-inference.md), with `enum<E>(n)` statically checked for carrier coverage (`CCS8012`).

The declaration of an enumeration type in an implementation file has the following effects on the
typing environment:

- Brings a named type into scope.
- Adds the named type to the inferred signature of the containing namespace or module.

Enum types satisfy the `enum<underlying-type>` constraint for their underlying type.

Each enum type declaration implicitly carries the `requireQualifiedAccess` trait and
does not add the tags of the enumeration to the name environment. An enumeration whose cases are
combinable bit flags declares the `flags` trait (`type AccessBits : flags = | Read = 1 | Write = 2`).

```fsharp
type Color =
    | Red = 0
    | Green = 1
    | Blue = 2

let red = Red // not accepted, must use Color.Red
 
```

Unlike unions, enumeration types are fundamentally "incomplete," because enumerations can
be converted to and from their underlying primitive type representation. For example, a `Color` value
that is not in the above enumeration can be generated by using the `enum` function from the F#
library:

```fsharp
let unknownColor : Color = enum<Color>(7)
```

This statement adds the value named `unknownColor`, equal to the constant `7`, to the `Color`
enumeration.

## Type Extensions

A _type extension_ associates additional members with an existing type. For example, the following
associates the additional member `IsLong` with the existing type `string`:

```fsharp
type string with
    member x.IsLong = (x.Length > 1000)
```

Type extensions may be applied to any accessible type definition except those defined by type
abbreviations. For example, to add an extension method to a list type, use `'a List` because `'a list`
is a type abbreviation of `'a List`. For example:

```fsharp
type 'a List with
    member x.GetOrDefault(n) =
        if x.Length > n then x.[n]
        else Unchecked.defaultof<'a>
let intlst = [1; 2; 3]
intlst.GetOrDefault(1) //2
intlst.GetOrDefault(4) //0
 
```

For an array type, backtick marks can be used to define an extension method to the array type:

```fsharp
type 'a ``[]`` with
    member x.GetOrDefault(n) =
        if x.Length > n then x.[n]
        else Unchecked.defaultof<'a>
let arrlist = [| 1; 2; 3 |]
arrlist.GetOrDefault(1) //2
arrlist.GetOrDefault(4) //0
 
```

A type can have any number of extensions.

If the type extension is in the same module or namespace declaration group as the original type
definition, it is called an _intrinsic extension_. Members that are defined in intrinsic extensions follow
the same name resolution and other language rules as members that are defined as part of the
original type definition.

If the type extension is not intrinsic, it must be in a module, and it is called an _extension member_.
Opening a module that contains an extension member extends the name resolution of the dot
syntax for the extended type. That is, extension members are accessible only if the module that
contains the extension is open.

Name resolution for members that are defined in type extensions behaves as follows:

- In method application resolution (see [§](inference-application-resolution.md#method-application-resolution)), regular members (that is, members that are part of
    the original definition of a type, plus intrinsic extensions) are preferred to extension members.
- Extension members that are in scope and have the correct name are included in the group of
    members considered for method application resolution (see [§](inference-application-resolution.md#method-application-resolution)).
- An intrinsic member is always preferred to an extension member. If an extension member has
    the same name and type signature as a member in the original type definition or an inherited
    member, then it will be inaccessible.

The following illustrates the definition of one intrinsic and one extension member for the same type:

```fsharp
namespace Numbers
type Complex(r : float, i : float) =
    member x.R = r
    member x.I = i

// intrinsic extension
type Complex with
    static member Create(a, b) = new Complex (a, b)
    member x.RealPart = x.R
    member x.ImaginaryPart = x.I

namespace Numbers

module ComplexExtensions =

    // extension member
    type Numbers.Complex with
        member x.Magnitude = ...
        member x.Phase = ...
```

Extensions may define both instance members and static members.

Extensions are checked as follows:

- Checking applies to the member definitions in an extension together with the members and
    other definitions in the group of type definitions of which the extension is a part.
- Two intrinsic extensions may not contain conflicting members because intrinsic extensions are
    considered part of the definition of the type.
- Extensions may not define fields.
- Extension members must be in modules.
- Extension members are compiled as static members with encoded names.
  - The elaborated form of an application of a static extension member `C.M(arg1, ..., argn)` is a call
       to this static member with arguments `arg1, ..., argn`.
  - The elaborated form of an application of an instance extension member `obj.M(arg1, ..., argn)`
       is an invocation of the static instance member where the object parameter is supplied as the
       first argument to the extension member followed by arguments `arg1 ... argn`.

### Extension Member Examples

Extension members can be combined with the `inline` feature of F# to define generic, constrained extension members:

```fsharp
module SeqExtensions =
    type seq<'T> with
        member inline xs.Sum() = Seq.sum xs
```

Such an extension member can be used as follows:

```fsharp
let listOfIntegers = [ 1 .. 100 ]
let listOfBigIntegers = [ 1I .. 100I ]
listOfIntegers.Sum()
listOfBigIntegers.Sum()
```

## Members

Member definitions describe functions that are associated with type definitions and/or values of
particular types. Member definitions can be used in type definitions. Members can be classified as
follows:

- Property members
- Method members

A _static member_ is prefixed by `static` and is associated with the type, rather than with any particular
object. Here are some examples of static members:

```fsharp
type MyClass() =
    static let mutable adjustableStaticValue = "3"
    static let staticArray = [| "A"; "B" |]
    static let staticArray2 = [|[| "A"; "B" |]; [| "A"; "B" |] |]

    static member StaticMethod(y:int) = 3 + 4 + y

    static member StaticProperty = 3 + staticArray.Length

    static member StaticProperty2
        with get() = 3 + staticArray.Length

    static member MutableStaticProperty
        with get() = adjustableStaticValue
        and set(v:string) = adjustableStaticValue <- v

    static member StaticIndexer
        with get(idx) = staticArray.[idx]

    static member StaticIndexer2
        with get(idx1,idx2) = staticArray2.[idx1].[idx2]

    static member MutableStaticIndexer
        with get (idx1) = staticArray.[idx1]
        and set (idx1) (v:string) = staticArray.[idx1] <- v
```

An _instance member_ is a member without `static`. Here are some examples of instance members:

```fsharp
type MyClass() =
    let mutable adjustableInstanceValue = "3"
    let instanceArray = [| "A"; "B" |]
    let instanceArray2 = [| [| "A"; "B" |]; [| "A"; "B" |] |]

    member x.InstanceMethod(y:int) = 3 + y + instanceArray.Length

    member x.InstanceProperty = 3 + instanceArray.Length

    member x.InstanceProperty2
        with get () = 3 + instanceArray.Length

    member x.InstanceIndexer
        with get (idx) = instanceArray.[idx]

    member x.InstanceIndexer2
        with get (idx1,idx2) = instanceArray2.[idx1].[idx2]

    member x.MutableInstanceProperty
        with get () = adjustableInstanceValue
        and set (v:string) = adjustableInstanceValue <- v

    member x.MutableInstanceIndexer
        with get (idx1) = instanceArray.[idx1]
        and set (idx1) (v:string) = instanceArray.[idx1] <- v
```

Members from a set of mutually recursive type definitions are checked as a single mutually recursive
group. As with collections of recursive functions, recursive calls to potentially-generic methods may
result in inconsistent type constraints:

```fsharp
type Test() =
    static member Id x = x
    member t.M1 (x: int) = Test.Id(x)
    member t.M2 (x: string) = Test.Id(x) // error, x has type 'string' not 'int'
 
```

A target method that has a full type annotation is eligible for early generalization ([§](inference-constraint-solving.md#generalization)).

```fsharp
type Test() =
    static member Id<'T> (x:'T) : 'T = x
    member t.M1 (x: int) = Test.Id(x)
    member t.M2 (x: string) = Test.Id(x)
```

### Property Members

A _property member_ is a `method-or-prop-defn` in one of the following forms:

```fsgrammar
static~opt member ident.~opt ident = expr
static~opt member ident.~opt ident with get pat = expr
static~opt member ident.~opt ident with set pat~opt pat = expr
static~opt member ident.~opt ident with get pat = expr and set pat~opt pat = expr
static~opt member ident.~opt ident with set pat~opt pat = expr and get pat = expr
```

A property member in the form

```fsgrammar
static~opt member ident.~opt ident with get pat1 = expr1 and set pat2a pat2b~opt = expr2
```

is equivalent to two property members of the form:

```fsgrammar
static~opt member ident.~opt ident with get pat1 = expr1
static~opt member ident.~opt ident with set pat2a pat2b~opt = expr2
```

Furthermore, the following two members are equivalent:

```fsgrammar
static~opt member ident.~opt ident = expr
static~opt member ident.~opt ident with get() = expr
```

These two are also equivalent:

```fsgrammar
static~opt member ident.~opt ident with set pat = expr
static~opt member ident.~opt ident with set() pat = expr
```

Thus, property members may be reduced to the following two forms:

```fsgrammar
static~opt member ident.~opt ident with get patidx = expr
static~opt member ident.~opt ident with set patidx pat = expr
```

The `ident.~opt` must be present if and only if the property member is an instance member. When
evaluated, the identifier `ident` is bound to the “this” or “self” object parameter that is associated
with the object within the expression `expr`.

A property member is an _indexer property_ if `patidx` is not the unit pattern `()`. Indexer properties
called `Item` are special in the sense that they are accessible via the `.[]` notation. An `Item` property
that takes one argument is accessed by using `x.[i]`; with two arguments by `x.[i,j]`, and so on.
Setter properties must return type `unit`.

The `.[]` notation for `Item` properties is available only for instance members.
A static indexer property cannot be accessed using the `.[]` notation.

Property members may be declared `abstract`. If a property has both a getter and a setter, then both
must be abstract or neither must be abstract.

Each property member has an implied property type. The property type is the type of the value that
the getter property returns or the setter property accepts. If a property member has both a getter
and a setter, and neither is an indexer property, the signatures of both the getter and the setter
must imply the same property type.

Static and instance property members are evaluated every time the member is invoked. For
example, in the following, the body of the member is evaluated each time `C.Time` is evaluated:

```fsharp
type C () =
    static member Time = Time.now()
```

Note that a static property member may also be written with an explicit `get` method:

```fsharp
static member ComputerName
    with get() = Environment.getVariable("COMPUTERNAME")
```

Property members that have the same name may not appear in the same type definition even if
their signatures are different. For example:

```fsharp
type C () =
    static member P = false // error: Duplicate property.
    member this.P = true
```

However, methods that have the same name can be overloaded when their signatures are different.

### Method Members

A _method member_ is of the form:

```fsgrammar
static~opt member ident.~opt ident pat1 ... patn = expr
```

The `ident.~opt` can be present if and only if the method member is an instance member. In this case,
the identifier `ident` corresponds to the receiver value on which the member is being invoked.

Arity analysis ([§](inference-supplementary.md#arity-inference)) applies to method members.

### Curried Method Members

Methods that take multiple arguments may be written in iterated (“curried”) form. For example:

```fsharp
static member StaticMethod2 s1 s2 =
    sprintf "In StaticMethod(%s,%s)" s1 s2
```

The rules of arity analysis ([§](inference-supplementary.md#arity-inference)) determine the compiled form of these members.

The following limitations apply to curried method members:

- Additional argument groups may not include optional or byref parameters.
- When the member is called, additional argument groups may not use named
    arguments([§](type-definitions.md#named-arguments-to-method-members)).
- Curried members may not be overloaded.

The compiled representation of a curried method member is a native method in which the arguments
are concatenated into a single argument group.

### Named Arguments to Method Members

Calls to methods, but not to let-bound functions or function values, may use named arguments.
For example:

```fsharp
Console.WriteLine(format = "Hello {0}", arg0 = "World")
Console.WriteLine("Hello {0}", arg0 = "World")
Console.WriteLine(arg0 = "World", format = "Hello {0}")
```

The argument names that are associated with a method declaration are derived from the names
that appear in the first pattern of a member definition, or from the names used in the signature for a
method member. For example:

```fsharp
type C() =
    member x.Swap(first, second) = (second, first)
let c = C()
c.Swap(first = 1,second = 2) // result is '(2,1)'
c.Swap(second = 1,first = 2) // result is '(1,2)'
 
```

Named arguments may be used only with the arguments that correspond to the arity of the
member. That is, because members have an arity only up to the first set of tupled arguments, named
arguments may not be used with subsequent curried arguments of the member.

The resolution of calls that use named arguments is specified in _Method Application Resolution_ (see
[§](inference-application-resolution.md#method-application-resolution)). The rules in that section describe how resolution matches a named argument with either a
formal parameter of the same name or a “settable” return property of the same name. For example,
the following code resolves the named argument to a settable property:

```fsharp
Form(Text = "Hello World")
```

If an ambiguity exists, assigning the named argument is assigned to a formal parameter rather than
to a settable return property.

The _Method Application Resolution_ ([§](inference-application-resolution.md#method-application-resolution)) rules ensure that:

- Named arguments must appear after all other arguments, including optional arguments that
    are matched by position.

After named arguments have been assigned, the remaining required arguments are called the
_required unnamed arguments_. The required unnamed arguments must precede the named
arguments in the argument list. The _n_ unnamed arguments are matched to the first _n_ formal
parameters; the subsequent named arguments must include only the remaining formal parameters.
In addition, the arguments must appear in the correct sequence.

For example, the following code is invalid:

```fsharp
// error: unnamed args after named
Console.WriteLine(arg0 = "World", "Hello {0}")
```

Similarly, the following code is invalid:

```fsharp
type Foo() =
    static member M (arg1, arg2, arg3) = 1
// error: arg1, arg3 not a prefix of the argument list
Foo.M(1, 2, arg2 = 3)
```

The following code is valid:

```fsharp
type Foo() =
    static member M (arg1, arg2, arg3) = 1

Foo.M (1, 2, arg 3 = 3)
```

The names of arguments to members may be listed in member signatures. For example, in a
signature file:

```fsharp
type C =
    static member ThreeArgs : arg1:int * arg2:int * arg3:int -> int
    abstract TwoArgs : arg1:int * arg2:int -> int
```

### Optional Arguments to Method Members

Method members, but not functions definitions, may have optional arguments. F# supports
two forms of optional arguments: F#-style optional arguments and caller-side optional arguments.

Caller-side optional arguments are handled on the **caller side**. When a method call omits
an optional argument, the compiler reads the default value from the method's metadata and
explicitly passes that value. This contrasts with F#-style optional arguments, which are
handled by the **callee**. With F#-style optional arguments, if an argument is omitted, the
compiler passes `None`, and the callee determines the default value to use.

From the caller's perspective both styles appear as optional arguments. However, their
underlying mechanism and primary use cases differ.

The compiled representation of members varies as additional optional arguments are added. The
addition of optional arguments to a member signature results in a compiled form that is not binary-
compatible with the previous compiled form.

#### F\#-Style Optional Arguments

F#-style optional arguments must appear at the end of the argument list. An optional argument
is marked with a `?` before its name in the method declaration. Inside the member, the argument
has the type `option<argType>`. The `option` type is used to represent a value that may or may
not exist.

The following example declares a method member that has two optional arguments:

```fsharp
let defaultArg x y = match x with None -> y | Some v -> v

type T() =
    static member OneNormalTwoOptional (arg1, ?arg2, ?arg3) =
        let arg2 = defaultArg arg2 3
        let arg3 = defaultArg arg3 10
        arg1 + arg2 + arg3
```

Optional arguments may be used in interface and abstract members. In a signature, optional
arguments appear as follows:

```fsharp
static member OneNormalTwoOptional : arg1:int * ?arg2:int * ?arg3:int -> int
```

Callers may specify values for optional arguments in the following ways:

- By name, such as `arg2 = 1`.
- By propagating an existing optional value by name, such as `?arg2=None` or `?arg2=Some(3)` or
    `?arg2=arg2`. This can be useful when building a method that passes optional arguments on to
    another method.
- By using normal, unnamed arguments that are matched by position.

For example:

```fsharp
T.OneNormalTwoOptional(3)
T.OneNormalTwoOptional(3, 2)
T.OneNormalTwoOptional(arg1 = 3)
T.OneNormalTwoOptional(arg1 = 3, arg2 = 1)
T.OneNormalTwoOptional(arg2 = 3, arg1 = 0)
T.OneNormalTwoOptional(arg2 = 3, arg1 = 0, arg3 = 11)
T.OneNormalTwoOptional(0, 3, 11)
T.OneNormalTwoOptional(0, 3, arg3 = 11)
T.OneNormalTwoOptional(arg1 = 3, ?arg2 = Some 1)
T.OneNormalTwoOptional(arg2 = 3, arg1 = 0, arg3 = 11)
T.OneNormalTwoOptional(?arg2 = Some 3, arg1 = 0, arg3 = 11)
T.OneNormalTwoOptional(0, 3, ?arg3 = Some 11)
```

The resolution of calls that use optional arguments is specified in _Method Application Resolution_ (see
[§](inference-application-resolution.md#method-application-resolution)).

Optional arguments may not be used in member constraints.

Marking an argument as optional is equivalent to adding the `OptionalArgument`
attribute ([§](special-attributes-and-types.md#custom-attributes-recognized-by-clef)) to a required argument. This attribute is added implicitly for optional arguments.
Adding the `[<OptionalArgument>]` attribute to a parameter of type `'a option` in a virtual method
signature is equivalent to using the `(?x:'a)` syntax in a method definition. If the attribute is applied
to an argument of a method, it should also be applied to all subsequent arguments of the method.
Otherwise, it has no effect and callers must provide all of the arguments.

#### Caller-Side Optional Arguments with Default Values

F# also supports optional arguments with default values using the `Optional` and `DefaultParameterValue` attributes:

```fsharp
type C() =
    static member MyMethod([<Optional; DefaultParameterValue(3)>] i: int) =
        i + 1
```

Caller-side optional arguments are not passed as values of type `Option<_>`. If the optional
argument is present, its value is passed. If the optional argument is omitted, the default
value is supplied instead. The default (zero-bit pattern) value is supplied for
optional arguments of types that have no explicit default value.

##### Allowable Default Values

The `DefaultParameterValue` attribute accepts the following types of values:

- **Primitive Types**: Constant values for `int`, `float`, `bool`, `char`, and `string`.
- **Value Types**: The only allowed default value is the default value of the struct.

##### Usage and Considerations

The value provided to `DefaultParameterValue` must match the parameter's type. A mismatch will generate a compiler warning, and both the `Optional` and `DefaultParameterValue` attributes will be ignored.

For example, the following is not allowed:

```fsharp
type Class() =
  static member Wrong([<Optional; DefaultParameterValue("string")>] i:int) = ()
```

This will be compiled as if it were written:
```fsharp
type Class() =
  static member Wrong(i:int) = ()
```

It is possible to use these attributes in the following ways, though it is not standard practice:

- Specifying `Optional` without `DefaultParameterValue`: Callers can omit the argument, and a default value will be chosen by convention (the default constructor for primitive types and structs).
- Specifying `DefaultParameterValue` without `Optional`.
- Specifying `Optional; DefaultParameterValue` on any parameter, not necessarily the last one.

### Type-directed Conversions at Member Invocations

As described in _Method Application Resolution_ (see [§](inference-application-resolution.md#method-application-resolution)), two type-directed conversions are
applied at method invocations.

#### Conversion to Reference Cells

The second type-directed conversion enables an F# reference cell to be passed where a `byref<ty>` is
expected. Given:

- A formal out parameter of type `byref<ty>`
- An actual argument that is not a byref type

Then:

- The actual parameter is interpreted as if it had type `ref<ty>`.

For example:

```fsharp
type C() =
    static member M1(arg: Action) = ()
    static member M2(arg: byref<int>) = ()

C.M1(fun () -> ()) // allowed
let f = (fun () -> ()) in C.M1(f) // not allowed

let result = ref 0
C.M2(result) // allowed
 
```

> Note: These type-directed conversions are primarily for interoperability with existing member-based libraries and do not apply at invocations of functions defined in modules or bound locally in expressions.

A value of type `ref<ty>` may be passed to a function that accepts a byref parameter. The interior
address of the heap-allocated cell that is associated with such a parameter is passed as the pointer
argument.

For example, consider the following C# code:

```csharp
public class C
{
    static public void IntegerOutParam(out int x) { x = 3; }
}
public class D
{
    virtual public void IntegerOutParam(out int x) { x = 3; }
}
```

This C# code can be called by the following F# code:

```fsharp
let res1 = ref 0
C.IntegerOutParam(res 1 )
// res1.contents now equals 3
 
```

Likewise, the abstract signature can be implemented as follows:

```fsharp
let x = {new D() with IntegerOutParam(res : byref<int>) = res <- 4}
let res2 = ref 0
x.IntegerOutParam(res2);
// res2.contents now equals 4
 
```

#### Conversion to Quotation Values

Not a Clef construct. F# quotes a method argument implicitly where the parameter carries `[<ReflectedDefinition>]` and has the core library's `Expr<_>` type; Clef has no `ReflectedDefinition`, no run-time quotation value and no implicit quotation at a call ([Special Attributes and Types](special-attributes-and-types.md)). A quotation is written `<@ expr @>` where it is meant, and is compile-time data the compiler reads ([Expressions, Quoted Expressions](expressions.md)).

### Overloading of Methods

Multiple methods that have the same name may appear in the same type definition or extension.
For example:

```fsharp
type Logger() =
    member x.Log(message: string) =
        Console.WriteLine message

    member x.Log(message: string, level: string) =
        Console.WriteLine ($"[{level}] {message}")
```

Methods must be distinct based on their name and fully inferred types, after erasure of type
abbreviations and unit-of-measure annotations.

Methods that take curried arguments may not be overloaded.

### Naming Restrictions for Members

A member in a record type may not have the same name as a record field in that type.

A member may not have the same name and signature as another method in the type. This check
ignores return types except for members that are named `op_Implicit` or `op_Explicit`.

## Equality, Hashing, and Comparison

Functional programming in F# frequently involves the use of structural equality, structural hashing,
and structural comparison. For example, the following expression evaluates to `true`, because tuple
types support structural equality:

```fsharp
(1, 1 + 1) = (1, 2)
```

Likewise, these two function calls return identical values:

```fsharp
hash (1, 1 +1 )
hash (1,2)
```

Similarly, an ordering on constituent parts of a tuple induces an ordering on tuples themselves, so all
the following evaluate to `true`:

```fsharp
(1, 2) < (1, 3)
(1, 2) < (2, 3)
(1, 2) < (2, 1)
(1, 2) > (1, 0)
```

The same applies to lists, options, arrays, and user-defined record, union, and struct types whose
constituent field types permit structural equality, hashing, and comparison. For example, given:

```fsharp
type R = R of int * int
```

then all of the following also evaluate to `true`:

```fsharp
R (1, 1 + 1) = R (1, 2)

R (1, 3) <> R (1, 2)

hash (R (1, 1 + 1)) = hash (R (1, 2))

R (1, 2) < R (1, 3)
R (1, 2) < R (2, 3)
R (1, 2) < R (2, 1)
R (1, 2) > R (1, 0)
```

To facilitate this, by default, record, union, and struct type definitions, called _structural types_,
implicitly receive compiler-generated structural equality, hashing, and comparison witnesses resolved
statically at compile time.

Enum types implicitly derive support for equality, hashing, and comparison through their underlying
integral representation.

### Equality Traits

Two type traits affect the equality behavior of types: `noEquality` and `customEquality`. Structural equality is the implicit default; the former `StructuralEquality` and `ReferenceEquality` attributes are pruned ([Special Attributes and Types](special-attributes-and-types.md#pruned-vestigial-attributes)).

The following table lists the effects of each trait on a type:

| Trait | Effect |
| --- | --- |
| `noEquality` | ▪ No structural equality or hashing is generated for the type.<br>▪ The type does not satisfy the `'T : equality` constraint. |
| `customEquality` | ▪ The type supplies explicit statically resolved equality (`Equals : 'T -> bool`) and hashing (`GetHashCode : unit -> int`) members. |
| None | ▪ For a structural type, the default is no equality if any structural field type `F` fails `F : equality`, and structural equality if all structural field types `F` satisfy `F : equality`. |

Equality inference also determines the _constraint dependencies_ of a generic structural type:

- If a structural type has a generic parameter `'T` and `'T : equality` is necessary to make the type
    default to structural equality, then the `EqualityConditionalOn` constraint dependency is
    inferred for `'T`.

### Comparison Traits

Two type traits affect the comparison behavior of types: `noComparison` and `customComparison`. Structural comparison is the implicit default; the former `StructuralComparison` attribute is pruned.

The following table lists the effects of each trait on a type:

| Trait | Effect |
| --- | --- |
| `noComparison` | ▪ No structural comparison is generated for the type.<br>▪ The type does not satisfy the `'T : comparison` constraint. |
| `customComparison` | ▪ The type supplies an explicit statically resolved `CompareTo : 'T -> int` member. |
| None | ▪ For a structural type, the default is no comparison if any structural field type `F` fails `F : comparison`, and structural comparison if all structural field types `F` satisfy `F : comparison`. |

This check also determines the _constraint dependencies_ of a generic structural type:

- If a structural type has a generic parameter `'T` and `'T : comparison` is necessary to make the type
    default to structural comparison, then the `ComparisonConditionalOn` constraint dependency is
    inferred for `'T`.

For example:

```clef
type X = X of (int -> int)

let same (a: X) (b: X) = a = b
```

results in a compile-time error because the component type `int -> int` does not satisfy the `equality` constraint, so `X` defaults to no equality.

Combinations of equality and comparison traits are restricted to:

- No equality or comparison traits (structural defaults)
- `noComparison` on any type
- `noEquality, noComparison` on any type
- `customEquality, noComparison` on a structural type
- `customEquality, customComparison` on a structural type
- `customComparison` on a structural type (with structural equality)

### Behavior of Generated Structural Equality

For a structural type `T`, compiler-generated structural equality between values `x : T` and `y : T` is statically monomorphized as follows:

1. If `T` supplies a custom `CompareTo` witness without custom equality, equality tests `CompareTo(x, y) = 0`.
2. Otherwise:
    - If `T` is a struct or record type, compare each corresponding pair of fields of `x` and `y` in declaration order using statically resolved `(=)`, short-circuiting on the first `false` result.
    - If `T` is a union type, compare the union case tags of `x` and `y` first, then compare each corresponding payload field pair for the active case in declaration order, short-circuiting on the first `false` result.

### Behavior of Generated Structural Comparison

For a structural type `T`, compiler-generated structural comparison between values `x : T` and `y : T` is statically monomorphized as follows:

- If `T` is a struct or record type, compare each corresponding pair of fields of `x` and `y` in declaration order using statically resolved `compare`, returning the first non-zero result (or `0` if all fields compare equal).
- If `T` is a union type, compare the union case tags of `x` and `y` first (ordered by declaration index), then compare each corresponding payload field pair for the active case in declaration order, returning the first non-zero result.

### Behavior of Generated Structural Hashing

For a structural type `T`, compiler-generated structural hashing deterministically combines the hashes of the active tag (for union types) and constituent fields in declaration order, using statically resolved `hash` for each field type.

### Behavior of Hash, =, and Compare

Generic `(=)`, `compare`, and `hash` are statically resolved per concrete type during monomorphization:

- Ordinal UTF-8 byte comparison for `string` values.
- Lexicographic element-wise structural equality and comparison for arrays, tuples, lists, and options.
- IEEE 754 floating-point equality and total comparison semantics for floating-point primitives.
- Natural signed or unsigned ordering for integral primitives and enumerations.
- No runtime boxing, dynamic type tests, or runtime exception throws: types that do not satisfy `'T : equality` or `'T : comparison` are rejected at compile time.
