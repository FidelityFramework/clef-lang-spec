---
title: "Types and Type Constraints"
weight: 100
category: Language
status: normative
---

The notion of _type_ is central to the static checking of Clef programs. The word is used with three distinct but related meanings:

- **Type definitions**, such as the definitions of `string`, `option<_>`, or `Map<_,_>`. In Clef, all types have explicit memory representations defined at compile time.
- **Syntactic types**, such as the text `option<_>` that might occur in a program text. Syntactic types are converted to static types during the process of type checking and inference.
- **Static types**, which result from type checking and inference, either by the translation of syntactic types that appear in the source text, or by the application of constraints that are related to particular language constructs. For example, `option<int>` is the fully processed static type that is inferred for an expression `Some(1+1)`. Static types may contain `type variables` as described later in this section.

The implementation shall resolve type parameters statically. A value-level
runtime type test or downcast is invalid (`CCS8500`). A
[static type match](closed-set-type-constraints.md) selects an arm using
the alternatives admitted by a constrained type parameter.

The following describes the syntactic forms of types as they appear in programs:

```fsgrammar
type :=
    function-type
    'inline' '(' function-type ')'
    product-type
    type typar-constraints         -- type with constraints

function-type := 'inline'? product-type '->' type
product-type := tuple-type | applied-type
tuple-type := applied-type ( '*' applied-type )+

applied-type :=
    atomic-type
    applied-type long-ident        -- postfix application, such as int list
    applied-type [ , ... , ]       -- array type

atomic-type :=
    typar
    ( type )
    long-ident                     -- named type, such as int
    long-ident <type-args>         -- instantiation, such as list<int>
    Tensor < type , axis-list >    -- named tensor

type-args := type-arg , ..., type-arg

type-arg :=
    type                           -- type argument
    measure                        -- unit of measure argument

typar :=
    _                              -- anonymous variable type
    ' ident                        -- type variable (always statically resolved)

constraint :=
    typars : ( member-sig )        -- member constraint
    closed-set-constraint          -- closed-set type constraint
    typar : struct                 -- value type constraint
    typar : not struct             -- reference type constraint
    typar : enum< type >           -- enum decomposition constraint
    typar : unmanaged              -- unmanaged constraint
    typar : equality
    typar : comparison

typar-defn :=
    typar                                 -- sort Type
    'dimension' typar                     -- sort Dimension (RFC 0011)
    'measure' typar measure-dim-annot~opt -- sort Measure, optionally bounded by dim('U) = D
    'basis' typar                         -- sort Basis (nominal QF_UF, RFC 0012)
    'frame' typar                         -- sort Frame (nominal QF_UF, RFC 0012)
    'axis' typar axis-dim-annot~opt       -- sort Axis (see NTU Dimensional Architecture §7.4)

typar-defns := < typar-defn, ..., typar-defn typar-constraints opt >

typar-constraints := when constraint and ... and constraint

typars :=
    typar
    ( typar or ... or typar )

member-sig := <see member-sig in Type Definitions>
```

In `function-type`, `product-type` denotes a tuple type or a single type at
higher precedence than `->`. The arrow associates to the right. A function
or member parameter annotation may specify an
[inline callback](special-attributes-and-types.md#inline-callback-parameters).
In either spelling, `inline` modifies the entire arrow chain and shall
occur only once on that callback. A program shall use the modifier only
on a parameter, including a component of a parameter tuple. A result or
stored field shall not carry the modifier (`CLEF6014`).

In `Tensor<'E, axis-list>`, the first argument denotes the element type and
the second denotes the [logical axes](ntu-dimensional-architecture.md#74-signal-and-named-tensor-axes-rfc-0014).

In a type instantiation, the type name and opening angle bracket shall be adjacent, with no intervening whitespace ([Lexical Filtering](lexical-filtering.md)).

**EXAMPLE** The following form is valid.

```fsharp
array<int>
```

The following form is invalid.

```fsharp
array < int >
```

## Checking Syntactic Types

Syntactic types are checked and converted to _static types_ as they are encountered. Static types are a
specification device used to describe

- The process of type checking and inference.
- The connection between syntactic types and the execution of Clef programs.

Every expression in a Clef program is given a unique inferred static type, possibly involving one or
more explicit or implicit generic parameters.

The same notation denotes syntactic types and static types. For example,
`int * int` denotes both the source type and the static type used in checking.

The conversion from syntactic types to static types happens in the context of a _name resolution
environment_ (see [§](inference-name-resolution.md)), a _floating type variable environment_, which is a mapping from names to type
variables, and a _type inference environment_ (see [§](inference-constraint-solving.md#constraint-solving)).

The phrase “fresh type” means a static type that is formed from a _fresh type inference variable_. Type
inference variables are either solved or generalized by _type inference_ ([§](inference-constraint-solving.md#constraint-solving)). During conversion and
throughout the checking of types, expressions, declarations, and entire files, a set of _current
inference constraints_ is maintained. That is, each static type is processed under input constraints `Χ` ,
and results in output constraints `Χ’`. Type inference variables and constraints are progressively
_simplified_ and _eliminated_ based on these equations through _constraint solving_ ([§](inference-constraint-solving.md#constraint-solving)).

### Unified Type Representation

CCS uses a unified type representation throughout type checking and inference. Type constructors from the [Native Type Universe (NTU)](native-type-universe.md) are recognized during construction, producing `NativeType` values directly with type variables preserved.

When CCS encounters a type expression such as `array<'T>`:

1. The type constructor `array` is recognized as part of the NTU
2. A `NativeType.TArray` value is produced
3. The type variable `'T` is preserved as `NativeType.TVar`
4. Hindley-Milner type inference proceeds with full polymorphism

Type variables participate fully in:
- Unification during type checking
- Constraint propagation
- Let-polymorphism (generalization at let-binding sites)
- Static member-constraint collection and resolution

Monomorphization, the instantiation of polymorphic types with concrete types, [occurs during PHG saturation](program-hypergraph.md) when code generation requires concrete representations. This timing preserves optimization opportunities and maintains principal types throughout type inference.

### Named Types

_Named types_ have several forms, as listed in the following table.

| **Form**                   | **Description**                                                                                                                                                                                                      |
|----------------------------|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| `long-ident <ty1, ..., tyn>` | Named type with one or more suffixed type arguments.                                                                                                                                                                 |
| `long-ident`               | Named type with no type arguments                                                                                                                                                                                    |
| `type long-ident`          | Named type with one type argument; processed the same as `long-ident<type>`                                                                                                                                          |
| `ty1 -> ty2`               | A function type, where: <br> ▪ ty1 is the domain of the function values associated with the type<br> ▪ ty2 is the range.<br>In Clef, function types compile to native closures (see [Closure Representation](closure-representation.md)). |

Named types are converted to static types as follows:

- _Name Resolution for Types_ (see [§](inference-name-resolution.md)) resolves `long-ident` to a type definition with formal generic
  parameters `<typar1, ..., typarn>` and formal constraints `C`. The number of type arguments `n` is
  used during the name resolution process to distinguish between similarly named types that take
  different numbers of type arguments.
- Fresh type inference variables `<ty'1, ..., ty'n>` are generated for each formal type parameter. The
  formal constraints `C` are added to the current inference constraints for the new type inference
  variables; and constraints `tyi = ty'i` are added to the current inference constraints.

### Variable Types

A type of the form `'ident` is a _variable_ type. For example, the following are all variable types:

```fsharp
'a
'T
'Key
```

During checking, _Name Resolution_ (see [§](inference-name-resolution.md)) is applied to the identifier.

- If name resolution succeeds, the result is a variable type that refers to an existing declared type
  parameter.
- If name resolution fails, the current _floating type variable environment_ is consulted, although
  only in the context of a syntactic type that is embedded in an expression or pattern. If the type
  variable name is assigned a type in that environment, Clef uses that mapping. Otherwise, a fresh

type inference variable is created (see [§](inference-constraint-solving.md#constraint-solving)) and added to both the type inference environment
and the floating type variable environment.

A type of the form `_` is an _anonymous variable_ type. A fresh type inference variable is created and
added to the type inference environment (see [§](inference-constraint-solving.md#constraint-solving)) for such a type.

Every type variable `'ident` in Clef is resolved statically at compile time; Clef has no runtime type objects and no separate `^ident` sigil.

**NOTE** This specification generally denotes declared type parameters by uppercase identifiers such as `'T` or `'Key`, and inferred parameters by lowercase identifiers such as `'a` or `'b`.

### Tuple Types

A _tuple type_ has the following form:

```fsgrammar
ty 1 * ... * tyn
```

Tuple types in Clef represent anonymous product types with a direct, unboxed memory layout. Fields are laid out contiguously with natural alignment (see [§](expressions.md#tuple-expressions)).

Tuples are unboxed products. A tuple shall be allocated on the stack by
default and in an arena if it escapes its scope. The sole tuple form is
`A * B`. There is no separate `struct (A * B)` form.

**EXAMPLE**  A tuple of type `int * string` contains the integer value
followed by the pointer and length of the string view.

### Array Types

Array types have the following forms:

```fsgrammar
ty []
ty [ , ... , ]
```

A type of the form `ty []` is a _single-dimensional array_ type, and a type of the form `ty[ , ... , ]` is a _multidimensional array type_. For example, `int[,,]` is an array of integers of rank 3.

An array is a `memref<?xT>` view. In an aggregate, its two words hold a base
`index` into the buffer and an `index` extent. An array of length `len` has
`len * sizeof<'T>` bytes of contiguous, naturally aligned element storage.
The implementation shall guard every access with `0 <= i < memref.dim`.
An empty array has extent zero over a valid buffer. Arrays are non-null.

Array constructors apply in postfix order. For example, `int[][,]` is a
two-dimensional array of one-dimensional integer arrays. The maximum rank
of a multidimensional array is four.

### Constrained Types

A _type with constraints_ has the following form:

```fsgrammar
type typar-constraints
```

During checking, `type` is first checked and converted to a static type, then `typar-constraints` are checked
and added to the current inference constraints. The various forms of constraints are described
in [§](types-and-type-constraints.md#type-constraints).

## Type Constraints

A _type constraint_ limits the types that can be used to create an instance of a type parameter or type
variable. Clef has no subtyping, no nullness constraints, and no delegate constraints. Clef supports the following type constraints:

- Closed-set type constraints ([Closed-Set Type Constraints](closed-set-type-constraints.md))
- Member constraints
- Value type (`struct`) and reference type (`not struct`) constraints
- Enumeration constraints (`enum<underlying-type>`)
- Unmanaged constraints
- Equality and comparison constraints

### Null-Freedom

All types are [non-nullable](#nullness). Optional values shall use `option<'T>`.

### Member Constraints

An _explicit member constraint_ has the following form:

```fsgrammar
typar : ( member-sig )
( typar or ... or typar ) : ( member-sig )
```

Because Clef has no runtime types and resolves every generic parameter `'a` statically at compile time, member constraints attach to ordinary `'a` type variables, do not require `inline`, are invoked with ordinary `x.Name` or `'a.Name` syntax (no witness-call wrapper), and compose with closed-set constraints (`'T : (A | B)`):

```clef
let area<'T when 'T : (member Area : unit -> float)> (shape: 'T) : float =
    shape.Area()

val (+) : 'a -> 'b -> 'c
    when ('a or 'b) : (static member (+) : 'a * 'b -> 'c)
```

In addition:

- Member constraints resolve against original and intrinsic members of the concrete type, never optional extension members.
- When combined with a closed-set constraint (`'T : (A | B)`), every member of the closed set SHALL satisfy the member constraint at the definition site ([Closed-Set Type Constraints](closed-set-type-constraints.md)).
- The `member-sig` shall not declare its own generic type parameters.
- The conditions that govern when a type satisfies a member constraint are specified in [§](inference-constraint-solving.md#solving-member-constraints).

A type variable shall occur in the support set of at most one member constraint with a given name, staticness, argument arity and support set. If two such constraints arise, the implementation shall constrain their corresponding argument and return types to be equal ([Solving Member Constraints](inference-constraint-solving.md#solving-member-constraints)).

### Default Constructor Constraints

An _explicit default constructor constraint_ has the following form:

```fsgrammar
typar : (new : unit -> 'T)
```

The [constraint solver](inference-constraint-solving.md#constraint-solving)
shall check the type definition for a parameterless constructor. A record
with such a constructor satisfies `type : (new : unit -> 'T)`. The constraint
does not introduce a class type (see [Characteristics of Type Definitions](#characteristics-of-type-definitions)).

### Value Type Constraints

An _explicit value type constraint_ has the following form:

```fsgrammar
typar : struct
```

During constraint solving (see [§](inference-constraint-solving.md#constraint-solving)), the constraint `type : struct` is met if `type` is a value type - that is, a type with direct (non-pointer) representation including:

- Primitive types (`int`, `float`, `bool`, etc.)
- Tuples
- Struct types (types declared with the `struct` type trait, `type T : struct = ...`)
- Enum types
- Single-case discriminated unions (which are optimized to their payload representation)

The native `option<'T>` type may wrap any type, including another option.
Its representation follows the retained NTU, layout and residence facts.
There is no `System.Nullable<_>` type.

### Reference Type Constraints

An _explicit reference type constraint_ has the following form:

```fsgrammar
typar : not struct
```

During constraint solving (see [§](inference-constraint-solving.md#constraint-solving)), the constraint `type : not struct` is met if `type` is a reference type - that is, a type whose values are represented by pointers:

- Records (unless declared with the `struct` type trait)
- [Discriminated unions](discriminated-union-representation.md) (unless declared with the `struct` type trait or single-case)
- Function types
- List types

The constraint concerns indirection. Reference types may be stack- or
arena-allocated (see [Characteristics of Type Definitions](#characteristics-of-type-definitions)).

### Enumeration Constraints

An _explicit enumeration constraint_ has the following form:

```fsgrammar
typar : enum<underlying-type>
```

The [constraint solver](inference-constraint-solving.md#constraint-solving)
shall regard `type : enum<underlying-type>` as satisfied if `type` is an
enumeration whose literal constants have integral type `underlying-type`.

### Delegate Constraints

The implementation shall reject delegate constraints.

```fsgrammar
typar : delegate< tupled-arg-type , return-type>    -- NOT SUPPORTED
```

Clef uses function types directly for callbacks and event handling:

```clef
let handler : SensorId -> SensorReading -> unit = fun sender reading -> ...
```

### Unmanaged Constraints

An _unmanaged constraint_ has the following form:

```fsgrammar
typar : unmanaged
```

During constraint solving (see [§](inference-constraint-solving.md#constraint-solving)), the constraint `type : unmanaged` is met if `type` is unmanaged as
specified below:

- Primitive value types `int`, `float`, `bool`, `char`, `decimal`, and all `enum` types are unmanaged.
- The internal type `TNativePtr` (`nativeptr<type>`) is unmanaged.
- A non-generic struct type whose fields are all unmanaged types is unmanaged.

A program shall not name `nativeptr<_>`. Buffers use bounded arrays and
views (`View<'T>`, `ReadOnlyView<'T>`), hardware registers use opaque `Mmio`
handles bound from declared device grants, and pointers returned from C
bindings use opaque `CHandle<'T>` values.

### Equality and Comparison Constraints

_Equality constraints_ and _comparison constraints_ have the following forms, respectively:

```fsgrammar
typar : equality
typar : comparison
```

During constraint solving (see [§](inference-constraint-solving.md#constraint-solving)), the constraint `type : equality` is met if both of the following conditions are true:

- The type is a named type, and the type definition does not have, and is not inferred to have, the `noEquality` trait.
- The type has `equality` dependencies `ty1,..., tyn`, each of which satisfies `tyi: equality`.

The constraint `type : comparison` is a `comparison constraint`. Such a constraint is met if all the following conditions hold:

- If the type is a named type, then the type definition does not have, and is not inferred to have, the `noComparison` or `noEquality` trait (`noEquality` implies `noComparison`), and the type supports ordering operations.
- For each comparison dependency `tyi` of the type, `tyi : comparison` shall hold.

CCS resolves equality and comparison statically against the native witness hierarchy, checking the applicable `(=)` and `compare` operations for the types.

For structural types, the [equality and comparison traits](type-definitions.md#equality-and-comparison), component types and inferred dependencies determine the available witnesses. Absence of an explicit `noEquality` or `noComparison` declaration alone does not establish the corresponding constraint.

## Type Parameter Definitions

Type parameter definitions can occur in the following locations:

- Value definitions in modules
- Member definitions
- Type definitions
- Corresponding specifications in signatures

**EXAMPLE** A function definition declares type parameter `'T`.

```fsharp
let id<'T> (x:'T) = x
```

Likewise, in a type definition:

```fsharp
type Funcs<'T1,'T2> =
    { Forward: 'T1 -> 'T2
      Backward : 'T2 -> 'T2 }
```

The corresponding declaration in an [inline signature](program-structure-and-execution.md#inline-module-signatures) has the following form.

```fsharp
val id<'T> : 'T -> 'T
```

Explicit type parameters may carry constraints. Clef uses member constraints to express capabilities and has no subtyping.

```clef
let closeResources<'T when 'T : (member Close : unit -> unit)> (x: 'T, y: 'T) =
    x.Close()
    y.Close()
```

Multiple explicit constraint declarations use `and`:

```clef
let processOrdered<'T when 'T : comparison and 'T : (member Close : unit -> unit)> (x: 'T, y: 'T) =
    if compare x y = Comparison.Less then x.Close() else y.Close()
```

Member constraints on ordinary `'T` parameters resolve capabilities such as deterministic cleanup statically. Explicit type parameter definitions may carry [custom attributes](special-attributes-and-types.md).

## Logical Properties of Types

During type checking and elaboration, syntactic types and constraints are processed into a reduced
form composed of:

- Named types `op<types>`, where each `op` consists of a specific type definition, an operator to form
  function types, an operator to form array types of a specific rank, or an operator to form specific
  `n-tuple` types.
- Type variables `'ident`.

### Characteristics of Type Definitions

Type definitions include native types (such as `string`, `int`, `array`) and types defined in Clef modules (see [§](type-definitions.md)). The following terms are used to describe type definitions:

- Type definitions may be _generic_, with one or more type, dimension, measure, basis, frame, or axis parameters; for example, `Map<'Key, 'Value>`.
- The generic parameters of type definitions may have associated _formal type constraints_.
- Type definitions may carry type traits (`struct`, `structOfArrays`, `noCopy`, `noEquality`, `noComparison`, `customEquality`, `customComparison`, `requireQualifiedAccess`).
- Type definitions may be _type abbreviations_ (see [§](type-definitions.md#type-abbreviations)). These are eliminated for the purposes of checking and inference (see [§](types-and-type-constraints.md#expanding-abbreviations-and-inference-equations)).
- Type definitions have one of four nominal kinds: `Record`, `Union`, `Enum`, or `Abbreviation` (plus `Abstract` inside inline `signature ... end` blocks). Records and unions with the `struct` trait have inline value layout; Clef has no classes, no interfaces, no base-type inheritance, and no delegates.

Records and unions without `: struct` are _reference_ type definitions (indirected when heap/arena-placed). `: struct` records and unions, tuples, primitives, and enumerations are _value types_ with direct inline representation.

Escape analysis determines whether the storage for a value or a reference
is stack- or arena-allocated.

### Expanding Abbreviations and Inference Equations

Two static types are considered equivalent and indistinguishable if they are equivalent after taking into account both of the following:

- The inference equations that are inferred from the current inference constraints (see [§](inference-constraint-solving.md#constraint-solving)).
- The expansion of type abbreviations (see [§](type-definitions.md#type-abbreviations)).

CCS shall resolve `int`, `string` and `option` directly to native representations.
The [width of an integer](width-inference.md) depends on its range and
target boundaries, defaulting to the platform word when unconstrained.
The aliases `int8` through `int64`, `uint8` through `uint64`, `sbyte`,
`byte`, `nativeint` and `unativeint` are not user-denotable (`CLEF3024`).

All relations on static types apply after elimination of equational
inference constraints and type abbreviations. Implementations should
preserve type abbreviations in displayed types and diagnostics.

**EXAMPLE**  Equality propagates the type annotation on `x` to `y`.

```fsharp
let checkString (x: string) y =
    (x = y), String.contains "Hello" y
```

For fresh types `ty1` and `ty2` of `x` and `y`, the annotation imposes
`ty1 = string` and `=` imposes `ty1 = ty2`. Solving gives `ty2 = string`.

### Type Variables and Definition Sites

Static types may be type variables. During type inference, static types may be _partial_, in that they
contain type inference variables that have not been solved or generalized. Type variables may also
refer to explicit type parameter definitions, in which case the type variable is said to be _rigid_ and
have a _definition site_.

For example, in the following, the definition site of the type parameter 'T is the type definition of C:

```fsharp
type C<'T> = 'T * 'T
```

Type variables that do not have a binding site are _inference variables_. If an expression is composed
of multiple sub-expressions, the resulting constraint set is normally the union of the constraints that
result from checking all the sub-expressions. However, for some constructs (notably function, value
and member definitions), the checking process applies _generalization_ (see [§](inference-constraint-solving.md#generalization)). Consequently, some
intermediate inference variables and constraints are factored out of the intermediate constraint sets
and new implicit definition site(s) are assigned for these variables.

For example, given the following declaration, the type inference variable that is associated with the
value `x` is generalized and has an implicit definition site at the definition of function `id`:

```fsharp
let id x = x
```

An explicit annotation can show the inferred parameter and its definition site.

```fsharp
let id<'a> (x: 'a) = x
```

The parameter `'a` corresponds to the variable introduced by [generalization](inference-constraint-solving.md#generalization).

### Structural Category of a Type

Clef has no class inheritance hierarchy and no universal base type. Every type belongs to a compile-time _structural category_ that determines its memory layout and permitted operations:

| **Static Type** | **Structural Category** | **Notes** |
|-----------------|------------------------|-----------|
| Array types     | `memref<?xT>` view | Buffer and extent; no runtime header |
| Enum types      | Integral | Underlying integer representation |
| Record types    | Product | Contiguous field layout |
| Struct types    | Value | Direct (non-pointer) representation |
| Union types     | Sum | Tagged payload layout |
| Variable types  | Polymorphic | Monomorphized at instantiation |

### Static Member Witnesses

Polymorphic operations across types are resolved statically at compile time through member constraints on ordinary generic parameters and closed-set constraints rather than runtime interface dispatch tables.

### Type Equivalence

Two static types `ty1` and `ty2` are _definitely equivalent_ (with respect to a set of current inference
constraints) if either of the following is true:

- `ty1` has form `op<ty11, ..., ty1n>`, `ty2` has form `op<ty21, ..., ty2n>` and each `ty1i` is
  definitely equivalent to `ty2i` for all `1` <= `i` <= `n`.

**OR**

- `ty1` and `ty2` are both variable types, and they both refer to the same definition site or are the
  same type inference variable.

Further constraints may establish definite equivalence. For example, under
`Χ = { 'a = int }`, `list<int>` and `list<'a>` are definitely equivalent.

Two static types `ty1` and `ty2` are _feasibly equivalent_ if `ty1` and `ty2` may become definitely equivalent if
further constraints are added to the current inference constraints. Thus `list<int>` and `list<'a>` are
feasibly equivalent for the empty constraint set.

### Nullness

Every Clef type is non-nullable. A program shall not construct or observe
a null value. The implementation shall reject the `null` literal and the
`typar : null` constraint at compile time (`CCS8010`). No type satisfies
a nullness constraint. There is no `AllowNullLiteral` attribute.

Every Clef-typed value has a valid non-null representation. On the JSIR
pathway, `null` and `undefined` may occur in generated code only at boundary
and proven-erasure sites specified in [JavaScript Boundary Semantics §8](javascript-boundary.md)
and [Option Operations Representation §2.1](option-operations-representation.md).

**EXAMPLE**  `None` denotes absence and `Some` carries a present value.

```clef
let maybeString : string = null         // CCS8010
let maybeString : string option = None
```

The [native union contract](discriminated-union-representation.md) governs
case discrimination, payload layout and allocation residence. The following
standard library operations return an option on lookup or search.

| Operation | Clef Signature |
|-----------|----------------|
| Substring / character search | `String.indexOf c s : option<int>` |
| Map lookup | `Map.tryFind k m : option<'V>` |
| Sequence head | `Seq.tryHead xs : option<'T>` |

### Default Initialization

Default initialization shall be permitted only for types with an explicit
zero representation. The following types permit default initialization.

- **Primitive value types**: `int`, `float`, `bool`, etc. (zero, 0.0, false)
- **Struct types**: Where all field types permit default initialization
- **Enum types**: Zero of the underlying type, subject to `ZeroInhabited`
- **Arrays**: Initialized with default values for element type

The implementation shall reject zero-initialization of the following types (`CCS8530` on `Array.zeroCreate`, `NativeDefault.zeroed`, or zero-filling `Arena.alloc`).

- **Non-zero-inhabited types**: Types where all-zero storage bits do not decode to a valid logical zero satisfying every field constraint and attached `invariant` (`ZeroInhabited('T) = false`). For a `BitPacked` field storing offset `f - a`, all-zero bits decode to the lower bound `a`; a `BitPacked` type therefore satisfies `ZeroInhabited('T)` only when every packed field has lower bound `0` and the resulting zero value satisfies any attached `invariant`.
- **Function types**: No default function value

`Unchecked.defaultof<'T>` is not available in Clef (`CCS8083`). `Array.zeroCreate` and `Arena.alloc` require compiler-derived `ZeroInhabited('T)` (`CCS8530` otherwise; use `Array.create`, `Arena.allocFill`, or `Arena.allocInit`).

### Type Conversions

Conversions shall be explicit and verified at compile time. Clef provides
no subtyping, boxing, `System.Type` or runtime type discovery.

**Array Type Conversions**:

Arrays of compatible element types can be reinterpreted, verified at compile time:

- `enum[]` and `int[]` (or `char[]`) where both arrays share the same settled underlying carrier width and signedness (zero-cost reinterpret cast at the memory level).

**No Dynamic Type Tests (`CCS8500`):**

The implementation shall reject dynamic type tests and downcasts (`:?`,
`:?>` and `match x with | :? T as y -> ...`) with
`CCS8500 [LegacyRuntimeTypeTestForbidden]`. [Static type matching](closed-set-type-constraints.md)
uses `match 'T with` over a closed set such as `'T : (T_1 | ... | T_n)`.
Discriminated unions may carry runtime alternatives.
