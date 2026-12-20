---
title: "Namespace and Module Signatures"
weight: 230
category: Language
status: normative
---

A _module signature_ specifies the public values, types, dimensions, measures,
domain declarations, contracts and submodules exposed by a module.
If a module has a signature, the implementation shall check it against the inline
`signature ... end` immediately preceding the module declaration or the named
signature referenced in its header. Clef has no separate signature file,
interface artifact or file extension reserved for signatures.

Source files compile in strict project `sources` order, and declarations within each file are checked
top-to-bottom ([compilation pipeline](program-structure.md#compilation-pipeline)).
The implementation shall check clients against the declarations exposed by
preceding modules. A signature may [expose a type abstractly](#abstract-type-signatures)
while concealing its representation.

```fsgrammar
signature-decl :=
    'signature' long-ident typar-defns~opt '=' module-signature-elements 'end'

inline-signature :=
    'signature' module-signature-elements 'end'

signature-body :=
    inline-signature
    sig-ref

module-signature-elements := full-sig-elem*

full-sig-elem :=
    module-signature-element
    domain-decl
    'prove' ident ':' expr

module-signature-element :=
    val mutable~opt curried-sig     -- value signature
    val literal value-defn          -- literal value signature (`val literal NAME = const`)
    type type-signatures            -- type signature(s) revealing representation
    type type-name type-traits~opt  -- abstract type signature
    dimension-defn
    measure-defn
    'frame' ident                   -- abstract frame with hidden basis
    'module' ident ':' signature-body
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

enum-type-signature := type-name type-traits~opt '=' enum-type-cases

type-extension-signature := type-name type-extension-elements-signature

type-extension-elements-signature := with type-elements-signature end
```

The implementation shall accept a `full-sig-elem` in a named or inline module
signature. The [module grammar](namespaces-and-modules.md) defines `sig-ref` and
`domain-decl`. A `domain-decl` may declare a basis, frame, algebra or axis.
A `prove` element declares a [behavioral law](#generic-module-signatures-and-behavioral-prove-laws).
The `type-traits` production is `':' trait-list` as defined in
[Type Definitions](type-definitions.md#type-traits).

### Signature Placement and Module Traits

Signature placement depends on whether the signature is anonymous or named.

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
an implementation shall not provide equality or comparison that the signature withholds via
`noEquality` / `noComparison`, and a signature shall not claim `struct` layout for an implementation
that is not a struct.

### Abstract Type Signatures

A type signature that gives a representation — `type T = { ... }`, `type T = union-cases`, or
`type T = ty` — reveals that representation to clients. A type signature that gives **only the type
name**, with no `=` and no representation, exposes the type _abstractly_:

```fsharp
signature
    type Handle                       // name visible, representation hidden
    val create : unit -> Handle
    val close  : Handle -> unit
end
module Resource =
    type Handle = { fd: int; generation: int }
    let create () = ...
    let close h = ...
```

Clients may name `Handle`, receive values from `create` and pass them to
`close`. They shall not depend on the representation (`fd`, `generation`).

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

The all-or-none rules in [Signature Conformance](#signature-conformance) govern partial revelation: a record or union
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

A module signature may contain any sequence of the elements in `full-sig-elem`.
A type definition signature may include member signatures.

### Value Signatures

Each value signature declares a value provided by the implementation.

```clef
signature
    val mapForward : index1: int * index2: int -> string
    val mapBackward : name: string -> (int * int)
end
module MyMap =
    let mapForward (index1:int, index2:int) = string index1 + "," + string index2
    let mapBackward (name:string) = (0, 0)
```

### Type Definition and Member Signatures

A type definition signature requires a corresponding type definition in
the implementation. A member signature requires a corresponding member
of that type. It shall specify the argument and return types and may
specify parameter names and attributes.

**EXAMPLE**  The signature exposes a record representation, a property
and a method. It omits the method `Meow`.

```clef
signature
    type Cat = { Breed: string }
    with
        member Kind : string
        member Purr : unit -> string
    end
end
module Cats =
    type Cat = { Breed: string }
    with
        member x.Meow() = "meow"
        member x.Purr() = "purr"
        member x.Kind = x.Breed
```

## Signature Conformance

A signature may omit values, types and members subject to the following
restrictions.

- A type abbreviation shall not be hidden. An implementation abbreviation
  `type T = ty` does not match an abstract signature `type T`.
- A record or union signature shall reveal all fields or cases in
  implementation order or conceal all of them.

The [permitted kinds of type definitions](types-and-type-constraints.md#characteristics-of-type-definitions)
exclude class and interface declarations. A signature does not introduce
inheritance or abstract dispatch slots.

### Signature Conformance for Functions and Values

If both a signature and an implementation contain a function or value definition with a given name,
the signature and implementation shall satisfy the following conditions.

- The declared accessibilities, `inline`, and `mutable` modifiers shall be identical in both the
    signature and the implementation.
- If either the signature or the implementation declares the value with the `literal` modifier
    (`val literal` / `let literal`), both shall declare it. Furthermore, the declared literal values
    shall be identical. The same rule applies to the `gradeZero` modifier.
- The number of generic parameters, both inferred and explicit, shall be identical.
- The types and type constraints shall be identical up to renaming of inferred and/or explicit
    generic parameters.
- The arities shall match, as described in the next section.

**EXAMPLE** A signature `val head : seq<'T> -> 'T` and an inferred implementation type
`val head : seq<'a> -> 'a` are identical up to renaming the generic parameters.

#### Arity Conformance for Functions and Values

A module signature determines the arity of each value. The following
declaration gives `F` arity `[A1 ... An]`.

```fsgrammar
val F : ty11 * ... * ty1A1 -> ... -> tyn1 * ... * tynAn -> rty
```

The signature arity shall be a prefix of the implementation arity,
possibly equal to it. Parentheses around the entire function type
distinguish two forms.

| Signature | Permitted implementation |
| --- | --- |
| `val F : int -> int` | A function binding such as `let F x = x + 1` or a right-hand side such as `let F = fun x -> x + 1` |
| `val F : (int -> int)` | Any value of the indicated type, including either preceding binding or a computed function value |

**EXAMPLE**  This binding satisfies the parenthesized signature.

```clef
let F =
    let mutable cache = Map.empty<int,int>
    fun x ->
        match Map.tryFind x cache with
        | Some v -> v
        | None ->
            let res = x * x
            cache <- Map.add x res cache
            res
```

Clients may use either form as a first-class function value. The arity
constrains the implementation and is determined by
[arity inference](inference-supplementary.md#arity-inference).

NOTE  [Arity in the PSG](/docs/design/structure-and-performance/arity-on-the-side-of-caution/#arity-in-the-psg)
explains how application stages affect native calls.

#### Signature Conformance for Generic Value Definitions

A [module-level generic value](namespaces-and-modules.md#type-function-definitions-in-modules)
shall be a pure expression or a function expression. The corresponding
signature shall include the explicit generic parameters.

```clef
let empty<'T> : list<'T> = Empty
```

The signature for this definition is

```clef
val empty<'T> : list<'T>
```

### Signature Conformance for Members

For a member common to a signature and its implementation, the
implementation shall check the following conditions.

- Both declarations shall agree on whether the member is an extension
  member, constructor or property.
- Types shall be identical up to renaming of inferred or explicit type
  parameters, as for functions and values.
- The `static` qualifier shall match. The [member signature grammar](#signature-elements)
  provides no `abstract` or `override` qualifier.

### Generic Module Signatures and Behavioral `prove` Laws

A module signature may declare explicit type parameters (`signature Monoid<'T> = ... end`)
and bodyless `prove` laws alongside its `val` declarations.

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

A zero-parameter value declaration `val empty : 'T` is satisfied by a zero-parameter
binding `let empty : T = expr` for the instantiated type `T`. The implementation
lowers the binding to a zero-argument direct call or a constant without a closure.

For every `prove` law in the signature, the implementing module shall supply a
corresponding `prove` declaration. The implementation shall verify each law
statically under the instantiated type arguments and erase it before emission
([Erasable Contracts](erasable-contracts.md)). It shall reject a missing or
unproved law (`CLEF6012`).
