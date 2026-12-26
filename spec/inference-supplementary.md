---
title: "Supplementary Inference Procedures"
weight: 650
category: Compiler
status: normative
---

## Dispatch Slot Inference

Clef [type definitions](types-and-type-constraints.md#characteristics-of-type-definitions)
exclude classes, interfaces and inheritance. A native member call is resolved
[statically](inference-name-resolution.md#name-resolution-for-members).
The dispatch-slot model below applies only to representations containing
abstract slots. It introduces no source syntax or runtime dispatch.

_Dispatch slot inference_ precedes member processing for a representation
that carries abstract slots. In this section, `override`, `abstract`,
interface types and the member patterns below describe that representation's
metadata. The inputs are as follows.

- A type `ty0` that is being implemented.
- A set of members `override x.M(arg1 ... argN)`.
- A set of additional interface types `ty1 ... tyn`.
- A further set of members `override x.M(arg1 ... argN)` for each `tyi`.

Dispatch slot inference associates each member with a unique abstract member or interface
member that the collected types `tyi` define or inherit.

The types `ty0 ... tyn` together imply a collection of _required types_ R, each of which has a set of
_required dispatch slots_ SlotsR of the form `abstract M : aty1 ... atyN -> atyrty`. Each dispatch slot is
placed under the _most-specific_ `tyi` relevant to that dispatch slot. If there is no most-specific type for
a dispatch slot, an error occurs.

For example, if the implementing types for a slot declared in `IA` have
a unique most-specific type `IB`, the mapping belongs to `IB`. Two
incomparable candidates give an ambiguous mapping unless the declaring
interface is implemented explicitly.

The association of a member with a slot uses its name and argument count.

- For each `member x.M(arg1 ... argN)` in type `tyi`, attempt to find a single dispatch slot in the form

    ```fsgrammar
    abstract M : aty1 ... atyN -> rty
    ```

    with name `M`, argument count `N`, and most-specific implementing type `tyi`.

- Argument counts depend on the tuple and unit patterns recorded for the
  member. In the following metadata examples, each member has one argument
  of type `unit`.

    ```fsgrammar
    member obj.ToString(() | ()) = ...
    member obj.ToString(():unit) = ...
    member obj.ToString(_:unit) = ...
    ```

- A recorded return type does not contribute to the argument count.

    ```fsother
    member obj.ToString() : string = ...
    ```

The slot signature determines the types of implementing parameters.
For a comparison slot with argument types `int * int`, for example,
both parameters have type `int`.

## Dispatch Slot Checking

For a representation with dispatch slots, checking follows method body
checking. There shall be a one-to-one mapping between slots and implementing
members by exact signature. Each key in the _dispatch map_ includes the
declaring type. Slots `I.m()` and `I2.m()` can therefore have different
implementations. An interface implementation contributes an entry for
each member. A default or override implementation contributes the entry
for its associated abstract slot.

[Static member witnesses](types-and-type-constraints.md#static-member-witnesses)
govern generic calls in Clef.

## Byref Safety Analysis

A `byref<'T>`, `inref<'T>` or `outref<'T>` passing reference refers to storage whose lifetime is resolved on the [Program Hypergraph](program-hypergraph.md) and confined to a call or enclosing storage extent without source lifetime annotations. The implementation shall enforce the following restrictions (`CLEF7003`).

- A passing-reference type (`byref<'T>`, `inref<'T>` or `outref<'T>`) shall not be a generic argument, a field type of a record, union, tuple or array, or the type of a module-bound value.
- A passing-reference value shall not be captured in a function expression or closure, nor occur in the signature or body of a locally `let`-bound function that outlives its backing storage. This restriction includes functions introduced when elaborating sequence expressions, computation expressions and partial applications of module functions.

A passing-reference expression may occur as an argument to a function, on the right side of a local reference binding, or as the return value of a function when every return path derives the reference solely from input references or views whose backing region outlives the call, subject to [access and passing types](access-kinds.md#access-and-passing-types) and [lifetime constraints](memory-regions.md#lifetime-constraints). The prefix `&&` form is excluded by the [raw-pointer restrictions](special-attributes-and-types.md#platform-specific-types).

<a id="promotion-of-escaping-mutable-locals-to-objects"></a>

## Promotion of Escaping Mutable Locals to Region-Backed Cells

Where a mutable local binding is captured by a flat closure whose lifetime would exceed a stack-confined passing reference under [byref safety](#byref-safety-analysis), the Program Hypergraph shall resolve its storage in a covering [memory region](memory-regions.md) as a shared mutable cell ([reference cells](expressions.md#reference-cells)), preventing a stack reference from escaping its frame.

**EXAMPLE**  The callback captures `total`. The Program Hypergraph places `total` in a covering region without requiring explicit lifetime annotations or raw pointers.

```clef
let sumSquares n =
    let mutable total = 0
    [ 1 .. n ] |> Array.iter (fun x -> total <- total + x*x)
    total
```

Returning the address of a stack local still violates passing-reference safety (`CLEF7003`), because `&total` forms an explicit passing reference to frame-local storage.

```clef
let badRef () : byref<int> =
    let mutable total = 0
    &total
```

## Arity Inference

During checking, members within types and function definitions within modules are inferred to have
an _arity_. An arity includes both of the following:

- The number of iterated (curried) arguments `n`
- A tuple length for these arguments `[A1; ...; An]`. A tuple length of zero indicates that the
    corresponding argument is of type `unit`.

Arities are inferred as follows. A function definition of the following form is given arity `[A1; ...; An]`,
where each `Ai` is derived from the tuple length for the final inferred types of the patterns:

```fsother
let ident pat 1 ... patn = ...
```

For example, the following is given arity [1; 2]:

```fsharp
let f x (y,z) = x + y + z
```

Arities are also inferred from function expressions that appear on the immediate right of a value
definition. For example, the following has an arity of [1]:

```fsharp
let f = fun x -> x + 1
```

Similarly, the following has an arity of [1;1]:

```fsharp
let f x = fun y -> x + y
```

The arity determines the following elaborated signatures.

- A function value `F` in a module that has arity `[A1 ; ...; An]` and the type
    `ty1,1 * ... * ty1,A1 -> ... -> tyn,1 * ... * tyn,An -> rty`
    elaborates to a static function with signature
    `rty F(ty1,1, ..., ty1,A1, ..., tyn,1 , ..., tyn,An)`.
- Instance and static methods with arity `[A1 ; ...; An]` and type
    `ty1,1 * ... * ty1,A1 -> ... -> tyn,1 * ... * tyn,An -> rty`
    elaborate to an instance (respectively static) method definition with signature
    `rty F(ty1,1, ..., ty1,A1)`, subject to the syntactic restrictions that result from the patterns that
    define the member, as described later in this section.

**EXAMPLE**  `let AddThemUp x (y, z) = x + y + z` has arity `[1; 2]` and
the elaborated signature `int AddThemUp(int x, int y, int z)`.

NOTE  [Arity in the PSG](/docs/design/structure-and-performance/arity-on-the-side-of-caution/#arity-in-the-psg)
discusses the effect of these signatures on native call sites.

Function arity is type-directed. Member arity also depends on parentheses
and the argument patterns. Each function in `Foo` below has three
arguments. `Bar.Test1` has three arguments and `Bar.Test2` through
`Bar.Test5` each have one tuple argument.

```fsharp
module Foo =
    let test1 (a1: int, a2: float, a3: string) = ()
    let test2 (aTuple : int * float * string) = ()
    let test3 ( (aTuple : int * float * string) ) = ()
    let test4 ( (a1: int, a2: float, a3: string) ) = ()
    let test5 (a1, a2, a3 : int * float * string) = ()

type Bar = { Value: int }
with
    static member Test1 (a1: int, a2: float, a3: string) = ()
    static member Test2 (aTuple : int * float * string) = ()
    static member Test3 ( (aTuple : int * float * string) ) = ()
    static member Test4 ( (a1: int, a2: float, a3: string) ) = ()
    static member Test5 (a1, a2, a3 : int * float * string) = ()
```

## Additional Constraints on Common Methods

For `x.Equals(yobj)` and `x.GetHashCode()`, the equality constraint,
where applicable, is `ty : equality` for the static receiver type `ty`.
These constraints do not imply a universal base type or implicit boxing.

The native library requires `'Key : comparison` for `Map<'Key,'Value>` and
`'T : comparison` for `Set<'T>`. The compiler shall enforce these constraints
at compile time, including for `Map.empty<A,B>` and `Set.empty<A>`, both of
which require `A : comparison`.
