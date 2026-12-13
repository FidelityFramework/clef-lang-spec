---
title: "Namespace and Module Signatures"
weight: 230
category: Language
status: normative
---

A _module signature_ specifies the functionality exposed by a module: the public values, types, and
nested modules. Signatures hide implementation details.

Clef has no separate signature files. CCS does not recognize a distinct interface artifact,
and no file extension is reserved for one. A module's public surface is described in the same
source file as its implementation, using an inline `signature ... end` block placed immediately
before the `module` declaration it constrains.

Source files compile in strict project `sources` order, and declarations within each file are checked
top-to-bottom ([§](program-structure.md#compilation-pipeline)). CCS checks clients against the
preceding module implementations and their inline signatures. A signature may expose a type abstractly
while concealing its representation ([§](#abstract-type-signatures)).

```fsgrammar
signature-decl :=
    signature long-ident~opt = signature-body   -- inline module signature, placed
                                                 -- immediately before the module it constrains

signature-body :=
    begin module-signature-element ... module-signature-element end

module-signature-element :=
    val mutable~opt curried-sig     -- value signature
    val literal value-defn          -- literal value signature (`val literal NAME = const`)
    type type-signatures            -- type signature(s) revealing representation
    type type-name type-traits~opt  -- abstract (opaque) type signature, optionally with
                                    -- compatible traits (e.g. `type Handle : noEquality`)
    dimension-defn                  -- abstract or transparent dimension signature (RFC 0011)
    measure-defn                    -- abstract or transparent measure signature (RFC 0011)
    basis-defn                      -- basis identity, optional dimension and metric (RFC 0012)
    'frame' ident                   -- abstract frame: basis hidden; Transform<'A -> 'B> only (RFC 0012)
    frame-defn                      -- transparent frame: enables cross-module Frame.reorient (RFC 0012)
    axis-defn                       -- axis identity, optional sampling dimension or basis projection (RFC 0014)
    signature-decl                  -- nested submodule signature
    module-abbrev                   -- local alias for a module
    import-decl                     -- locally import contents of a module

type-signature :=
    abbrev-type-signature
    record-type-signature
    union-type-signature
    anon-type-signature
    struct-type-signature
    enum-type-signature
    type-extension-signature

type-signatures := type-signature ... and ... type-signature

type-signature-element :=
    attributes~opt member access~opt member-sig         -- member signature
    attributes~opt static member access~opt member-sig  -- static member signature

abbrev-type-signature := type-name '=' type

union-type-signature := type-name type-traits~opt '=' union-type-cases type-extension-elements-
    signature~opt

record-type-signature := type-name type-traits~opt '=' '{' record-fields '}' type-extension-
    elements-signature~opt

struct-type-signature := type-name type-traits~opt '=' struct type-elements-signature end

enum-type-signature := type-name type-traits~opt '=' enum-type-cases

type-extension-signature := type-name type-extension-elements-signature

type-extension-elements-signature := with type-elements-signature end
```

The `begin` and `end` tokens are optional when lightweight syntax is used. `type-traits` is the
`':' trait-list` production of [Type Definitions](type-definitions.md#type-traits).

### Signature Placement and Module Traits

Following [RFC 0008](../rfcs/rfc-0008-attribute-rationalization.md), the module header after `:`
distinguishes two namespaces by case:

1. **Inline anonymous signatures** (`signature ... end`) SHALL appear **immediately before** the
   `module` they seal. The inline header form `module M : signature ... end =` is retired and
   SHALL be rejected.
2. **Named or parameterized signatures** are `PascalCase` references (`Monoid<int>`, `Utilities.Part1`)
   and appear first after `:` in a nested module header. They MAY be followed by comma-delimited
   `camelCase` module traits ([Namespaces and Modules, Module Traits](namespaces-and-modules.md#module-traits)):

```clef
signature
    type Handle : noEquality
    val create : unit -> Handle
end
module Resource : requireQualifiedAccess =
    type Handle : noEquality = { fd: int; generation: int }
    let create () = ...

module IntAddMonoid : Monoid<int>, gradeZero =
    let empty : int = 0
    let combine (a: int) (b: int) : int = a + b
```

Traits declared on an abstract type signature SHALL be compatible with the implementation's traits:
an implementation may not provide equality or comparison that the signature withholds via
`noEquality` / `noComparison`, and a signature may not claim `struct` layout for an implementation
that is not a struct.

### Abstract Type Signatures

A type signature that gives a representation — `type T = { ... }`, `type T = union-cases`, or
`type T = ty` — reveals that representation to clients. A type signature that gives **only the type
name**, with no `=` and no representation, exposes the type _abstractly_:

```fsharp
signature
    type Handle                       -- abstract: name visible, representation hidden
    val create : unit -> Handle
    val close  : Handle -> unit
end
module Resource =
    type Handle = { fd: int; generation: int }
    let create () = ...
    let close h = ...
```

Clients of `Resource` may name `Handle`, hold values of it, and pass them to `create` and `close`,
but cannot observe or depend on its representation (`fd`, `generation`). This is the single most
important capability the signature mechanism provides, and it is fully expressible inline: opacity is
a property of *what a type signature reveals*, not of whether the signature lives in a separate file.

### Dimension and Measure Signatures

The `dimension-defn` and `measure-defn` elements ([Units of Measure](units-of-measure.md#measure-definitions))
may appear in a signature. `dimension Length` exposes an abstract base dimension, and
`dimension Speed = Length / Time` exposes a transparent dimension abbreviation. `measure m : Length`
exposes an abstract measure of dimension `Length`, hiding any internal scale relation;
`measure km : Length = 1000 * m` exposes both its dimension and its exact rational scale relation, so
clients may resolve `Measure.convert` between `km` and `m`. A measure exposed abstractly takes part in
no scale path visible to clients.

```clef
signature
    dimension Length
    measure m  : Length
    measure km : Length = 1000 * m
    val toMeters : float<km> -> float<m>
end
module Distance : requireQualifiedAccess =
    dimension Length
    measure m  : Length
    measure km : Length = 1000 * m
    let toMeters (d: float<km>) : float<m> = Measure.convert<m> d
```

### Basis and Frame Signatures

The `basis-defn` and `frame-defn` elements ([Grade Discipline §8](grade-discipline.md#8-basis-declarations-dimensioned-algebras-and-coordinate-frames))
may appear in a signature. `basis North, East, Up : Length (+)` exposes the identities of the basis
generators together with any declared dimension and metric. `frame ENU = (East, North, Up)` exposes a
**transparent** frame: clients see its signed basis list and may apply `Frame.reorient` or
`Frame.reflect` across module boundaries. `frame Body` exposes an **abstract** frame: its basis list is
hidden, it keeps its nominal identity, and clients may relate it to other frames only through explicit
`Transform<'A -> 'B>` values; `Frame.reorient` or `Frame.reflect` involving an abstract frame is
rejected with `CCS8542`.

```clef
signature
    basis North, East, Up : Length (+)
    frame ENU = (East, North, Up)         // transparent: clients can reorient at zero FLOPs
    frame Body                            // abstract: clients must use an explicit Transform
    val bodyToEnu : Transform<Body -> ENU>
end
module Navigation : requireQualifiedAccess =
    basis North, East, Up : Length (+)
    frame ENU = (East, North, Up)
    basis Forward, Right, Down : Length (+)
    frame Body = (Forward, Right, Down)
    let bodyToEnu : Transform<Body -> ENU> = ...
```

### Axis Signatures

The `axis-defn` element ([NTU Dimensional Architecture §7.4](ntu-dimensional-architecture.md#74-signal-and-named-tensor-axes-rfc-0014)) may appear in a
signature. It exposes the nominal identity of each axis together with any declared sampling dimension
or `= basis` projection; clients may then name the axis in `Signal<...>` and `Tensor<...>` types and in
`Tensor.contract<...>`. Extents and physical layout are never part of a signature.

```clef
signature
    axis t : Time
    axis f : 1 / Time
    val analyze : Signal<t, ms, V> -> Signal<f, kHz, Complex<V * ms>>
end
module SpectralDsp : requireQualifiedAccess =
    axis t : Time
    axis f : 1 / Time
    let analyze (audio: Signal<t, ms, V>) : Signal<f, kHz, Complex<V * ms>> =
        Signal.fft audio
```

The all-or-none rules in [§](#signature-conformance) govern partial revelation: a record or union
type is either fully abstract (name only) or fully revealed (all fields or cases, in declaration
order); it cannot expose a subset.

For an abstract signature such as `type Handle` without `=`, source type checking
SHALL conceal the implementation's constructors and fields. Native callers and
layouts SHALL nevertheless use the lowered `ValueRepresentation`, `PassBy`, and
alignment facts carried by `CallableInterfaceDigest`. A physical representation
change SHALL propagate to ABI and layout consumers without exposing source-level
implementation details, subject to `PremiseBreak = 0` in [Program Hypergraph §5.1](program-hypergraph.md#51-scoped-re-evaluation-and-witness-authorization).

Signature declarations, like module declarations, are processed in strict project `sources` order and
top-to-bottom within each file (see [Namespaces and Modules](namespaces-and-modules.md)). A type
referenced by a signature SHALL be declared earlier in compilation order (or grouped with `and` for
mutually referencing sibling modules):

```clef
signature Utilities.Part2 =
    type StorageCache
end

signature Utilities.Part1 =
    val x : Utilities.Part2.StorageCache
end
```

Outside an inline `signature ... end` block (or explicit `struct` field list), a module-level `val`
declaration is valid **only** when paired with a declared foreign-extern attribute (such as
`[<FidelityExtern(...)>]`) and SHALL NOT have a body (`= expr`)
([FFI Boundary Semantics §5.3](ffi-boundary.md#53-generated-binding-structure)).

### Differential Interface Cutoff

When an edit changes a signature-constrained module's implementation body but
preserves its immediately preceding inline `signature ... end` surface and the
`CallableInterfaceDigest` of each exposed declaration, downstream modules and
`.fidproj` packages SHALL be cut off from re-elaboration, subject to the complete
dependency and specialization requirements of [Program Hypergraph §5.1](program-hypergraph.md#51-scoped-re-evaluation-and-witness-authorization).
The digest includes `ValueRepresentation`, `PassBy`, alignment, escape and arena
boundaries, and exported contract premises. This cutoff SHALL NOT require a
separate interface file or an on-disk intermediate build artifact.

## Signature Elements

A namespace or module signature declares one or more _value signatures_ and one or more _type
definition signatures_. A type definition signature may include one or more _member signatures_ , in
addition to other elements of type definitions that are specified in the signature grammar at the
start of this chapter.

### Value Signatures

A value signature indicates that a value exists in the implementation. For example, in the signature
of a module, the following declares two value signatures:

```fsharp
module MyMap =
    val mapForward : index1: int * index2: int -> string
    val mapBackward : name: string -> (int * int)
```

The corresponding implementation file might contain the following implementation:

```fsharp
module MyMap =
    let mapForward (index1:int, index2:int) = string index1 + "," + string index2
    let mapBackward (name:string) = (0, 0)
```

### Type Definition and Member Signatures

A type definition signature indicates that a corresponding type definition appears in the
implementation. For example, in an interface type, the following declares a type definition signature
for `Forward` and `Backward`:

```fsharp
type IMap =
    interface
        abstract Forward : index1: int * index2: int -> string
        abstract Backward : name: string -> (int * int)
    end
```

A member signature indicates that a corresponding member appears on the corresponding type
definition in the implementation. Member specifications must specify argument and return types,
and can optionally specify names and attributes for parameters.

For example, the following declares a type definition signature for a type with one constructor
member, one property member `Kind` and one method member `Purr`:

```fsharp
type Cat =
    new : kind:string -> Cat
    member Kind : string
    member Purr : unit -> Cat
```

The corresponding implementation file might contain the following implementation:

```fsharp
type Cat(kind: string) =
    member x.Meow() = printfn "meow"
    member x.Purr() = printfn "purr"
    member x.Kind = kind
```

## Signature Conformance

Values, types, and members that are present in implementations can be omitted in signatures, with
the following exceptions:

- Type abbreviations may not be hidden by signatures. That is, a type abbreviation `type T = ty` in
    an implementation does not match type `T` (without an abbreviation) in a signature.
- Any type that is represented as a record or union must reveal either all or none of its fields or
    cases, in the same order as that specified in the implementation. Types that are represented as
    classes may reveal some, all, or none of their fields in a signature.
- Any type that is revealed to be an interface, or a type that is a class or struct with one or more
    constructors may not hide its `inherit` declaration, abstract dispatch slot declarations, or abstract
    interface declarations.

### Signature Conformance for Functions and Values

If both a signature and an implementation contain a function or value definition with a given name,
the signature and implementation must conform as follows:

- The declared accessibilities, `inline`, and `mutable` modifiers must be identical in both the
    signature and the implementation.
- If either the signature or the implementation declares the value with the `literal` modifier
    (`val literal` / `let literal`), both must declare it. Furthermore, the declared literal values
    must be identical. The same rule applies to the `gradeZero` modifier.
- The number of generic parameters, both inferred and explicit, must be identical.
- The types and type constraints must be identical up to renaming of inferred and/or explicit
    generic parameters. For example, assume a signature is written `val head : seq<'T> -> 'T` and
    the compiler could infer the type `val head : seq<'a> -> 'a` from the implementation. These
    are considered identical up to renaming the generic parameters.
- The arities must match, as described in the next section.

#### Arity Conformance for Functions and Values

Arities of functions and values must conform between implementation and signature. Arities of
values are implicit in module signatures. A signature that contains the following results in the arity
`[A1 ... An]` for `F`:

```fsgrammar
val F : ty11 * ... * ty1A1 - > ... -> tyn1 * ... * tynAn - > rty
```

Arities in a signature must be equal to or shorter than the corresponding arities in an
implementation, and the prefix must match. This means that F# makes a deliberate distinction
between the following two signatures:

```fsharp
val F: int -> int
```

and

```fsharp
val F: (int -> int)
```

The parentheses indicate a top-level function, which might be a first-class computed expression that
computes to a function value, rather than a compile-time function value.

The first signature can be satisfied only by a true function; that is, the implementation must be a
lambda value as in the following:

```fsharp
let F x = x + 1
```

Arity inference also permits a right-hand-side function expression:

```fsharp
let F = fun x -> x + 1
```

The second signature

```fsharp
val F: (int -> int)
```

can be satisfied by any value of the appropriate type. For example:

```fsharp
let f =
    let mutable cache = Map.empty<int,int>
    fun x ->
        match Map.tryFind x cache with
        | Some v -> v
        | None ->
            let res = x * x
            cache <- Map.add x res cache
            res
```

or

```fsharp
let f = fun x -> x + 1
```

or

```fsharp
// throw an exception as soon as the module initialization is triggered
let f : int -> int = failwith "failure"
```

For both the first and second signatures, you can still use the functions as first-class function values
from client code; the parentheses simply act as a constraint on the implementation of the value.

The reason for this interpretation of types in value and member signatures is that function arity affects compilation. F# functions with known arity compile to direct function calls, while function values require closure allocation. Signatures must contain enough information to reveal the desired arity for efficient native code generation.

> **Clef Note**: In native compilation, arity information enables direct function calls without closure overhead. Parenthesized signatures indicate that the implementation must be callable with that arity, enabling the compiler to generate efficient native calling conventions.

#### Signature Conformance for Type Functions

If a value is a type function, then its corresponding value signature must have explicit type
arguments. For example, the implementation

```fsharp
let empty<'T> : list<'T> = printfn "hello"; []
```

conforms to this signature:

```fsharp
val empty<'T> : list<'T>
```

but not to this signature:

```fsharp
val empty : list<'T>
```

The reason for this rule is that the second signature indicates that the value is, by default,
generalizable ([§](inference-constraint-solving.md#generalization)).

### Signature Conformance for Members

If both a signature and an implementation contain a member with a given name, the signature and
implementation must conform as follows:

- If one is an extension member, both must be extension members.
- If one is a constructor, then both must be constructors.
- If one is a property, then both must be properties.

- The types must be identical up to renaming of inferred or explicit type parameters (as for
    functions and values).
- The `static`, `abstract`, and `override` qualifiers must match precisely.
- Abstract members must be present in the signature if a representation is given for a type.

### Generic Module Signatures and Behavioral `prove` Laws

A module signature MAY declare explicit type parameters (`signature Monoid<'T> = ... end`) and bodyless `prove` law declarations alongside its `val` members:

```fsharp
signature Monoid<'T> =
    val empty : 'T
    val combine : 'T -> 'T -> 'T
    prove leftIdentity : x:'T -> combine empty x = x
    prove associative : a:'T -> b:'T -> c:'T -> combine (combine a b) c = combine a (combine b c)
end

module IntAdd : Monoid<int> =
    let empty : int = 0
    let combine (a: int) (b: int) : int = a + b
    prove leftIdentity (x: int) =
        ensure (combine empty x = x)
    prove associative (a: int) (b: int) (c: int) =
        ensure (combine (combine a b) c = combine a (combine b c))
```

1. **Zero-parameter value conformance:** A zero-parameter `val empty : 'T` in a signature is satisfied by a zero-parameter module value binding `let empty : T = expr` (lowered as a 0-argument direct call or constant without closure overhead).
2. **Behavioral law conformance (`CCS8460`):** Every `prove` law declared in a signature SHALL be matched by a corresponding `prove` declaration in any implementing module `module M : Sig<T1, ...> = ...`, verified statically under the instantiated type arguments (`T1, ...`) and erased completely before emission ([Erasable Contracts §5.4](erasable-contracts.md)). Missing or unproved laws SHALL be rejected with **`CCS8460`**.
