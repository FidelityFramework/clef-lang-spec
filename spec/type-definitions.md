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

typar-defn :=
    typar                                 -- sort Type
    'dimension' typar                     -- sort Dimension
    'measure' typar measure-dim-annot~opt -- sort Measure (see Units of Measure)
    'basis' typar                         -- sort Basis (see Grade Discipline §8)
    'frame' typar                         -- sort Frame (see Grade Discipline §8)
    'axis' typar axis-dim-annot~opt       -- sort Axis (see NTU Dimensional Architecture §7.4)

type-traits :=
    ':' trait-list                -- see Type Traits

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

as-defn := as ident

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

member-defn :=
    attributes~opt static~opt member access~opt method-or-prop-defn -- concrete member
    attributes~opt static~opt val mutable~opt access~opt ident : type -- value member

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

Type definitions are declared inside module definitions.

Clef supports four kinds of named type definitions:

- Type abbreviations ([§](type-definitions.md#type-abbreviations))
- Record type definitions ([§](type-definitions.md#record-type-definitions)) (including `: struct` records)
- Union type definitions ([§](type-definitions.md#union-type-definitions)) (including `: struct` unions)
- Enum type definitions ([§](type-definitions.md#enum-type-definitions))

Type extensions ([§](type-definitions.md#type-extensions)) add members to existing types, and dimension/measure declarations (`dimension D`, `measure u : D = r * e`; [§](units-of-measure.md#measure-definitions)) declare dimensional sorts rather than value types. Clef has no classes, no primary constructors (`type C(...)`), and no `struct ... end` blocks.

With the exception of type abbreviations and type extension definitions, type definitions define
fresh, named types that are distinct from other types.

Mutual type references between type definitions in the same module are grouped explicitly with `and`
(see [Namespaces and Modules](namespaces-and-modules.md)):

```clef
type RowVector =
    { Entries: array<int> }
    member x.Length = x.Entries.Length
    member x.Permute() = { ColumnVector.Entries = x.Entries }

and ColumnVector =
    { Entries: array<int> }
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
    - For each generic argument, if it is introduced by the contextual sort keyword `measure`
       (`<measure 'U>` or `<measure 'U : D>`), mark it as a measure parameter and record its dimension
       bound; if it is introduced by `dimension` (`<dimension 'D>`), mark it as a dimension parameter. The generic arguments are initially inference parameters, and
       additional constraints may be inferred for these parameters.
    - For each type definition `T`, the subsequent steps use an environment `envT` that is produced
       by adding the type definitions themselves and the generic arguments for `T` to `env`.
2. Determine the accessibility of the type definition.
3. Determine and check the basic kind of the type definition ([§](type-definitions.md#type-kind-inference)).
4. Check that no `[<Measure>]` attribute is applied (`CCS0040`); dimensions and measures are declared by `dimension-defn` and `measure-defn`, not by type definitions.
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
- `type Name = existing-type` defines a type abbreviation.

A program shall not apply the `struct` trait to a type other than a record
or union (`CLEF3014`). This excludes type abbreviations and enumerations.

## Type Traits

A type header expresses representation and equality properties in a
comma-separated trait list after `:`, as in `type T : trait1, trait2(...) =`.
Trait names are contextual. The implementation shall not reserve them as
identifiers. It shall reject an unrecognized trait or trait argument name
(`CLEF3012`) and a removed bracketed attribute such as `[<Struct>]`,
`[<StructLayout(...)>]` or `[<NoEquality>]` (`CLEF6003`). See
[Special Attributes and Types](special-attributes-and-types.md#removed-attribute-diagnostics).

Generic type parameters and `when` constraints precede the trait list: `type Map<'K, 'V when 'K : comparison> : struct = { ... }`. Abstract types inside `signature ... end` may carry compatible traits without `=` (for example `type Handle : noEquality`; see [Namespace and Module Signatures](namespace-and-module-signatures.md)).

| Trait | Applies To | Meaning |
| --- | --- | --- |
| `struct` | Records, unions | Inline value layout. |
| `struct(layout = Sequential \| Explicit \| BitPacked, alignment = Natural \| CacheLine \| Page, pack = 1)` | Same as `struct` | Single-struct layout. See [Special Attributes and Types](special-attributes-and-types.md#memory-and-layout-traits) for argument, packing and field-bound diagnostics `CCS8531`, `CCS8532`, `CCS8533` and `CCS8535`. |
| `structOfArrays` / `structOfArrays(alignment = Natural \| CacheLine \| Page)` | Records | Explicit columnar layout with the value layout of `struct`. See [Access Kinds](access-kinds.md). |
| `noCopy` | Struct types | Values cannot be copied by value; callers pass an explicit `&x` borrow (`inref<'T>`) (replaces `[<NoCopy>]`). |
| `noEquality` | Any type | No structural equality or ordering is generated; implies `noComparison` ([Equality Traits](#equality-traits)). |
| `noComparison` | Any type | No structural comparison is generated ([Comparison Traits](#comparison-traits)). |
| `customEquality` | Structural types | The type supplies its own `static member (=)` equality witness. |
| `customComparison` | Structural types | The type supplies its own `static member CompareTo` comparison witness returning `Comparison`. |
| `requireQualifiedAccess` | Records, unions, enumerations | Union cases and enum constants must be qualified with the type name; on a record, bare field names alone never select the record (once the record type is known from an annotation, typed value, or one qualified field `Point.X`, remaining fields may be written bare). |

A program shall not declare `structOfArrays` unless the type is a record
with at least two fields, all immutable and each of view or array type
(`CLEF3018`). Each field holds a column. The implementation shall hold the
record in place as for `struct` and resolve the alignment of either trait
as specified in [NTU Dimensional Architecture §2.4](ntu-dimensional-architecture.md#24-alignment-dimension).

The implementation shall supply `View.disjoint` as an erased predicate.
It holds when the two views have no overlapping storage. A program shall not
call it in executable code (`CLEF5001`).

**EXAMPLE**  `InterpEntryPacked` stores three integer fields in a bit-packed
record. `DocEntrySoA` has two equally long columns. Its invariant checks
disjointness using read-only views. `AccessBits` gives explicit values to
the cases of an enumeration.

```clef
type InterpEntryPacked : struct(layout = BitPacked) = {
    StartOff : int
    Brace    : int
    Kind     : int
} invariant (0 <= Kind && Kind <= 3 && 0 <= Brace && Brace <= 1023)

type DocEntrySoA : structOfArrays(alignment = CacheLine), noCopy = {
    TextOff : View<SourceOffset>
    TextLen : View<SourceOffset>
} invariant (TextLen.Length = TextOff.Length && View.disjoint (View.asReadOnly TextOff) (View.asReadOnly TextLen))

type AccessBits =
    | Read  = 1
    | Write = 2

type Token : noEquality, noComparison, requireQualifiedAccess =
    | Ident of int
    | Punct of int
```

### Field Modifiers

The `volatile` modifier in `mutable volatile Field : Type` specifies
volatile accesses to a mutable field. The implementation shall treat
`volatile` as contextual after `mutable` and shall not reserve it in other
positions.

The trailing modifier `with offset(n)` gives the byte offset from the start
of a `struct(layout = Explicit)` record. The offset is a non-negative integer
constant. Under the offside rule the next aligned field starts a new
`record-field`. A type extension begins after the closing `}`. A record
literal names every field explicitly. There is no `defaultValue` modifier.

For a field at byte offset `n` in a `struct(layout = Explicit)` record,
let `A` be the alignment of the enclosing record in bytes. The statically
established field alignment is `gcd(A, n)`. The field is misaligned when
this value is less than the field's natural alignment or the alignment
required by its carrier.

For a misaligned field, the implementation shall use unaligned accesses for
ordinary value reads and writes. A program shall not form a `byref`, `inref`
or `outref` borrow of a misaligned field or perform an atomic or `volatile`
access to it (`CLEF7044`).

**EXAMPLE 1** The record and field representations below have four-byte
alignment. Both offsets preserve the required alignment.

```clef
type UartRegs : struct(layout = Explicit) = {
    mutable volatile Status : int with offset(0)
    Control                 : int with offset(4)
}
```

**EXAMPLE 2** In the following wire header, the tag occupies one byte.
The payload has a natural alignment of four bytes. At offset 1 its
established alignment is one byte. Reading `header.Payload` by value uses
an unaligned load. The borrow `&header.Payload` is rejected with `CLEF7044`.

```clef
type WireHdr : struct(layout = Explicit) = {
    Tag     : int with offset(0)
    Payload : int with offset(1)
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
([§](inference-name-resolution.md)): an expression’s type may be inferred from a record label. For example:

```fsharp
type R = { dx : int; dy: int }
let f x = x.dx // x is inferred to have type R
 
```

In this example, the lookup `.dx` is resolved to be a field lookup.

### Structural Equality and Comparison for Record Types

Record types implicitly receive compiler-generated structural equality and comparison witnesses resolved statically at compile time, unless opted out via `noEquality` / `noComparison` or overridden via `customEquality` / `customComparison`. See [§](type-definitions.md#equality-and-comparison).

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

Union types may declare instance and static members ([§](type-definitions.md#members)).

### Structural Equality and Comparison for Union Types

Union types implicitly receive compiler-generated structural equality and comparison witnesses resolved statically at compile time, unless opted out via `noEquality` / `noComparison` or overridden via `customEquality` / `customComparison`. See [§](type-definitions.md#equality-and-comparison).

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

A _struct type definition_ is a record or union type carrying the `struct` trait whose instances are stored inline inside the stack frame or enclosing aggregate of which they are a part, with [deterministic memory layout](type-representation-architecture.md). Clef has no `struct ... end` block, no OOP primary constructors (`type T(...)`), and no `new(...)` constructors.

```clef
type Complex : struct = {
    Real: float
    Imaginary: float
}
```

A `struct` record can declare mutable fields and instance or static members.
When such a record is bound to a name, passed by value, captured by a
function or made an element of a value, the implementation shall allocate
distinct mutable storage for each mutable field, initialized to that field's
value at the time of the copy. This rule concerns copies permitted by the
type's traits. A program shall not assign `e.f <- v` to a mutable field of
a `struct` record unless `e` names mutable storage (`CLEF4029`).

**EXAMPLE 1** A mutable binding, a writable `byref` or a mutable container
element provides storage for a `MutableComplex` whose fields can be updated.

```clef
type MutableComplex : struct = {
    mutable Real: float
    mutable Imaginary: float
}
with
    member x.R = x.Real
    member x.I = x.Imaginary
```

A program shall not define a `struct` whose fields or union cases contain
the same type by value, directly or through tuples or other `struct` types
(`CLEF3013`).

**EXAMPLE 2** The field `Rest` of `BadStruct` creates a direct cycle by value.

```clef
type BadStruct : struct = {
    Data: float
    Rest: BadStruct
}
```

**EXAMPLE 3** The [record definition](#record-type-definitions) of `Vector3`
specifies inline value layout.

```clef
type Vector3 : struct = { X: float; Y: float; Z: float }
```

**EXAMPLE 4** `PacketHeader` specifies sequential layout with `pack = 1`.
The tag has the octet range `[0, 255]`. For explicit placement of individual
fields see [Field Modifiers](#field-modifiers).

```clef
type PacketHeader : struct(layout = Sequential, pack = 1) = {
    Tag    : int
    Length : int
}
```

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

Each case SHALL evaluate to a compile-time constant integer (`int`) or `char` value (all cases sharing the same kind). An integer enumeration MAY declare a pure header function (such as `fun idx -> idx` or `fun idx -> 1 <<< idx`) computing each case's value from its zero-based index until an explicit value is written (after which every subsequent case writes its own constant expression). Constant expressions may use literals, operators, `if`/`match` branches, earlier cases of the same enumeration, and `let literal` definitions, provided every integer expression is total (e.g., no division by zero); duplicate integer values across cases are permitted. For integral enums, the underlying bit-width and signedness are determined statically from the declared value range $[\min v_i, \max v_i]$ per [Width Inference §3](width-inference.md) and settled to the covering target carrier per [Width Inference §8](width-inference.md), with `enum<E>(n)` statically checked for carrier coverage (`CCS8012`).

The declaration of an enumeration type in an implementation file has the following effects on the
typing environment:

- Brings a named type into scope.
- Adds the named type to the inferred signature of the containing module.

Enum types satisfy the `enum<underlying-type>` constraint for their underlying type.

Each enum type declaration implicitly carries the `requireQualifiedAccess` trait and
does not add the tags of the enumeration to the name environment. Every enumeration whose constants are integers supports bitwise operations (`|||`, `&&&`, `^^^`, `~~~`) directly without requiring a separate trait.

```clef
type Color =
    | Red = 0
    | Green = 1
    | Blue = 2

let red = Red // not accepted, must use Color.Red
```

Unlike unions, enumeration types are open: any integer of the underlying representation can be converted to an enumeration value via `enum<E>`, so a match over an enumeration SHALL include a catch-all arm (`_`) unless path premises establish the value lies within the matched cases (enumerations do not admit type-attached `invariant`, `CCS8489`):

```clef
let unknownColor : Color = enum<Color>(7)
```

This expression constructs a `Color` value with underlying integer `7` without modifying the `Color` type definition.

## Type Extensions

A _type extension_ associates additional members with an existing type. For example, the following
associates the additional member `IsLong` with the existing type `string`:

```fsharp
type string with
    member x.IsLong = (x.Length > 1000)
```

Type extensions may be applied to any accessible type definition except those defined by type
abbreviations. For example, to add an extension member to `array<'a>`:

```clef
type 'a array with
    member x.TryGet(n) =
        if n >= 0 && n < x.Length then Some x.[n]
        else None

let arr = [ 1; 2; 3 ]
arr.TryGet(1) // Some 2
arr.TryGet(4) // None
```

A type can have any number of extensions.

If the type extension is in the same module as the original type
definition, it is called an _intrinsic extension_. Members that are defined in intrinsic extensions follow
the same name resolution and other language rules as members that are defined as part of the
original type definition.

If the type extension is not intrinsic, it must be in a module, and it is called an _optional extension member_.
Opening a module that contains an optional extension member extends the name resolution of the dot
syntax for the extended type. That is, optional extension members are accessible only if the module that
contains the extension is open.

Name resolution for members that are defined in type extensions behaves as follows:

- In method application resolution (see [§](inference-application-resolution.md#method-application-resolution)), regular members (that is, members that are part of
    the original definition of a type, plus intrinsic extensions) are preferred to optional extension members.
- Optional extension members that are in scope and have the correct name are included in the group of
    members considered for method application resolution (see [§](inference-application-resolution.md#method-application-resolution)).
- An intrinsic member is always preferred to an optional extension member. If an optional extension member has
    the same name and type signature as a member in the original type definition, then it is inaccessible.
- Member constraints ([Types and Type Constraints](types-and-type-constraints.md#member-constraints)) resolve against original and intrinsic members only, not optional extension members.

The following illustrates the definition of one intrinsic and one extension member for the same type:

```clef
module Numbers

type Complex : struct = {
    Real: float
    Imaginary: float
}

// intrinsic extension
type Complex with
    static member Create(a, b) = { Real = a; Imaginary = b }
    member x.RealPart = x.Real
    member x.ImaginaryPart = x.Imaginary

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

Member definitions associate functions and computed properties with a record, union, or enumeration type (either in the type definition itself or in a type extension). Clef has no classes, primary constructors, or OOP inheritance.

- A _static member_ is prefixed by `static` and is associated with the type rather than a receiver value.
- An _instance member_ omits `static` and binds a receiver identifier (`member x.Name ...`).

```clef
type Vec2 : struct = { X: float; Y: float }
with
    static member Zero = { X = 0.0; Y = 0.0 }
    static member (+) (a: Vec2, b: Vec2) = { X = a.X + b.X; Y = a.Y + b.Y }
    member v.LengthSq = v.X * v.X + v.Y * v.Y
    member v.Scale(k: float) = { X = v.X * k; Y = v.Y * k }
```

Members from a mutually recursive `type ... and ...` group are checked together; a member with an explicit generic parameter list and full type annotation is eligible for early generalization ([§](inference-constraint-solving.md#generalization)).

### Property Members

A _property member_ has one of the forms:

```fsgrammar
static~opt member ident.~opt ident = expr
static~opt member ident.~opt ident with get pat = expr
static~opt member ident.~opt ident with set pat~opt pat = expr
static~opt member ident.~opt ident with get pat = expr and set pat~opt pat = expr
```

The receiver `ident.` SHALL be present if and only if the member is an instance member. An instance property named `Item` is an indexer property accessible via `x.[i]` (and `x.[i] <- v` when a setter is defined); setters SHALL return `unit`. Property bodies are evaluated each time the property is accessed.

### Method Members

A _method member_ has the form:

```fsgrammar
static~opt member ident.~opt ident pat1 ... patn = expr
```

Method members may take tupled or curried arguments. Arity analysis ([§](inference-supplementary.md#arity-inference)) determines the native multi-argument calling convention.

### Named Arguments to Method Members

Calls to tupled method members may pass arguments by formal parameter name after any positional arguments:

```clef
type Pair : struct = { First: int; Second: int }
with
    static member Create(first: int, second: int) = { First = first; Second = second }

let p = Pair.Create(second = 2, first = 1)
```

Named arguments may appear in member signatures inside inline `signature ... end` blocks (`static member Create : first:int * second:int -> Pair`).

### Optional Arguments to Method Members

Trailing tupled parameters of a method member may be marked optional with `?` (`?arg2`). Inside the member body, an optional parameter has type `Option<argType>`. Callers may omit optional arguments, supply them by position or name (`arg2 = 1`), or propagate an existing `Option` via `?arg2 = optVal`.

Optional arguments may not be used in member constraints. The `?x` parameter syntax is the only way to declare an optional argument; caller-side default values and the former CLR optional-parameter attributes (`[<OptionalArgument>]`, `[<Optional>]`, `[<DefaultParameterValue(...)>]`) are pruned (`CCS0040`).

### No Implicit Member Conversions or Overloading

- **Explicit borrows (`&x`) only:** Clef performs no implicit conversion from `ref<T>` or ordinary values to `byref<T>`, `inref<T>`, or `outref<T>` at member calls; callers SHALL write explicit `&x` borrows ([Access Kinds](access-kinds.md)).
- **No implicit quotation:** Clef has no `[<ReflectedDefinition>]` and no implicit quotation conversion; quotations are written `<@ expr @>` explicitly and exist only as compile-time data ([Expressions](expressions.md)).
- **No method overloading:** Every member on a single type definition SHALL have a distinct name (no overloading by arity or parameter type; operators use static member dispatch). A member in a record type SHALL NOT share a name with a field of that record.

## Equality and Comparison

Functional programming in Clef frequently involves the use of structural equality and structural
comparison. For example, the following expression evaluates to `true`, because tuple types support
structural equality:

```clef
(1, 1 + 1) = (1, 2)
```

Similarly, an ordering on constituent parts of a tuple induces an ordering on tuples themselves, so all
the following evaluate to `true`:

```clef
(1, 2) < (1, 3)
(1, 2) < (2, 3)
(1, 2) < (2, 1)
(1, 2) > (1, 0)
```

The same applies to lists, options, arrays, and user-defined record, union, and struct types whose
constituent field types permit structural equality and comparison. For example, given:

```clef
type R = R of int * int
```

then all of the following also evaluate to `true`:

```clef
R (1, 1 + 1) = R (1, 2)

R (1, 3) <> R (1, 2)

R (1, 2) < R (1, 3)
R (1, 2) < R (2, 3)
R (1, 2) < R (2, 1)
R (1, 2) > R (1, 0)
```

To facilitate this, by default, record, union, and struct type definitions, called _structural types_,
implicitly receive compiler-generated structural equality and comparison witnesses resolved
statically at compile time.

Enum types implicitly derive support for equality and comparison through their underlying
integral representation.

### Equality Traits

Two type traits affect the equality behavior of types: `noEquality` and `customEquality`. Structural equality is the implicit default; the former `StructuralEquality` and `ReferenceEquality` attributes are pruned ([Special Attributes and Types](special-attributes-and-types.md#pruned-vestigial-attributes)).

The following table lists the effects of each trait on a type:

| Trait | Effect |
| --- | --- |
| `noEquality` | ▪ No structural equality is generated for the type.<br>▪ The type does not satisfy the `'T : equality` constraint. |
| `customEquality` | ▪ The type SHALL define `static member (=) (a: T, b: T) : bool`. This is the sole context in which `static member (=)` may be defined. |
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
| `customComparison` | ▪ The type SHALL define `static member CompareTo (a: T, b: T) : Comparison`. |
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
- `noComparison` on any type (keeps `=` / `<>`, removes `<` / `<=` / `>` / `>=` / `compare`)
- `noEquality` on any type (implies `noComparison`; removes all equality and ordering — writing `noEquality, noComparison` is also accepted)
- `customEquality, noComparison` on a structural type
- `customEquality, customComparison` on a structural type
- `customComparison` on a structural type (equality is derived from `T.CompareTo (a, b) = Comparison.Equal`)

### Behavior of Generated Structural Equality

For a structural type `T`, compiler-generated structural equality between values `x : T` and `y : T` is statically monomorphized as follows:

1. If `T` declares `customEquality`, equality invokes `T.(=)(x, y)`.
2. If `T` declares `customComparison` without `customEquality`, equality tests `T.CompareTo(x, y) = Comparison.Equal`.
3. Otherwise:
    - If `T` is a struct or record type, compare each corresponding pair of fields of `x` and `y` in declaration order using statically resolved `(=)`, short-circuiting on the first `false` result.
    - If `T` is a union type, compare the union case tags of `x` and `y` first, then compare each corresponding payload field pair for the active case in declaration order, short-circuiting on the first `false` result.

### Behavior of Generated Structural Comparison

For a structural type `T`, compiler-generated structural comparison between values `x : T` and `y : T` is statically monomorphized as follows:

- If `T` declares `customComparison`, comparison invokes `T.CompareTo(x, y)` returning `Comparison`.
- Otherwise, if `T` is a struct or record type, compare each corresponding pair of fields of `x` and `y` in declaration order using statically resolved `compare`, returning the first non-`Comparison.Equal` result (or `Comparison.Equal` if all fields compare equal).
- Otherwise, if `T` is a union type, compare the union case tags of `x` and `y` first (ordered by declaration index), then compare each corresponding payload field pair for the active case in declaration order, returning the first non-`Comparison.Equal` result.

### Behavior of `=` and `compare`

Generic `(=)` and `compare` are statically resolved per concrete type during monomorphization (Clef has no built-in generic `hash` function):

- Ordinal UTF-8 byte comparison for `string` values.
- Length-first comparison for `array<'T>`, `View<'T>`, and `ReadOnlyView<'T>` (shorter compares less; equal lengths compare element-wise from index `0`).
- Lexicographic element-first structural equality and comparison for `list<'T>`, tuples, and `option<'T>`.
- IEEE 754 floating-point equality and total comparison semantics for floating-point primitives.
- Natural signed or unsigned ordering for integral primitives and enumerations (by underlying integer value).
- No runtime boxing, dynamic type tests, or runtime exception throws: types that do not satisfy `'T : equality` or `'T : comparison` are rejected at compile time.
