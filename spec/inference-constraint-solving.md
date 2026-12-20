---
title: "Constraint Solving and Definition Checking"
weight: 630
category: Compiler
status: normative
---

## Constraint Solving

Each time type checking adds a constraint, the implementation shall reduce
non-primitive constraints to normalized primitive constraints on type
variables. For a given inference environment, the _normalized form_ is a
list of the following constraints, where `typar` is an inference variable.

```fsother
( type or ... or type ) : ( member-sig )
typar : struct
typar : unmanaged
typar : comparison
typar : equality
typar : not struct
typar : enum< type >
```

The implementation shall reject null constraints with `CCS8010`. It shall
reject delegate constraints and runtime subtype coercions at compile time.

### Solving Equational Constraints

New equational constraints in the form `typar = type` or `type = typar` , where `typar` is a type
inference variable, cause `type` to replace `typar` in the constraint problem; `typar` is eliminated. Other
constraints that are associated with `typar` are then no longer primitive and are solved again.

New equational constraints of the form `type<tyarg11,..., tyarg1n> = type<tyarg21, ..., tyarg2n>`
are reduced to a series of constraints `tyarg1i = tyarg2i` on identical named types and solved again.

Arguments of sort `Measure` or `Dimension` are solved as two coupled `QF_LRA` equation systems
([Units of Measure §Constraint Solving](units-of-measure.md#constraint-solving)): measure
equalities in the measure vector space over $\mathbb{Q}$ (exact identity; scale equations are never applied, so
`float<km>` and `float<m>` do not unify) and dimension equalities, including the bounds
$\dim('U) = D$ introduced by `<measure 'U : D>`. Because the dimension homomorphism is linear on
rational exponent vectors ($\mathbb{Q}^{|\mathcal{M}|} \to \mathbb{Q}^{|\mathcal{D}|}$), both systems are solved by exact linear reduction over $\mathbb{Q}$. They
remain independent solver calls from the `QF_BV` and `QF_UF` families
([Grade Discipline §4.1](grade-discipline.md#41-two-solver-calls)).

### Solving Invariant Type Application Constraints

Clef generic types are invariant during constraint solving: array, record, union, and struct type
constructors do not carry runtime covariance or contravariance. Constraints of the form
`type<tyarg11, ..., tyarg1n> = type<tyarg21, ..., tyarg2n>` reduce directly to equational constraints
`tyarg1i = tyarg2i`.

### Solving Struct, Comparison, Equality, and Simple Constraints

New constraints in any of the following forms, where `type` is not a variable type, are checked
directly against the resolved type definition:

```fsother
type : struct
type : not struct
type : comparison
type : equality
type : enum< type >
type : unmanaged
```

The compiler resolves them according to the requirements listed in
[§](types-and-type-constraints.md#type-constraints).

### Solving Member Constraints

New constraints in the following form are solved as _member constraints_ ([§](types-and-type-constraints.md#member-constraints)):

```fsother
(type1 or ... or typen) : (member-sig)
```

A member constraint is satisfied if one of the types in the _support set_ `type1 ... typen` satisfies the
member constraint. A static type `type` satisfies a member constraint in the form
`(static~opt member ident : arg-type1 * ... * arg-typen -> ret-type)`
if all of the following are true:

- `type` is a named type whose type definition contains the following member, which takes `n`
    arguments:
    `static~opt member ident : formal-arg-type1 * ... * formal-arg-typen -> ret-type`
- The `type` and the constraint are both marked `static` or neither is marked `static`.
- The assertion of type inference constraints on the arguments and return types does not result in
    a type inference error.

A type variable shall occur in the support set of at most one distinct
[member constraint](types-and-type-constraints.md#member-constraints) with
a given name, staticness, argument arity and support set. If several such
constraints occur, their corresponding argument and return types are
constrained to be equal.

#### Simulation of Solutions for Member Constraints

The intrinsic numeric kinds (`int`, `float`) and `string` provide built-in static operator witnesses resolved directly by CCS under [NTU Types](ntu-types.md) and [Width Inference](width-inference.md). There are no width-named numeric types (`CLEF3024`) and no `op_Explicit` width conversions (`CCS8017` retired). The following table lists the intrinsic static operations resolved for each primitive kind:

| Kind | Intrinsic static operations |
| --- | --- |
| Integer kind: `int` (and dimensioned `int<'u>`) | `op_BitwiseAnd`, `op_BitwiseOr`, `op_ExclusiveOr`, `op_LeftShift`, `op_RightShift`, `op_UnaryPlus`, `op_UnaryNegation`, `op_LogicalNot`, `op_OnesComplement`, `op_Addition`, `op_Subtraction`, `op_Multiply`, `op_Division`, `op_Modulus`, `Abs` |
| Real kind: `float` (and dimensioned `float<'u>`) | `Sin`, `Cos`, `Tan`, `Sinh`, `Cosh`, `Tanh`, `Atan`, `Acos`, `Asin`, `Exp`, `Ceiling`, `Floor`, `Round`, `Log10`, `Log`, `Sqrt`, `Atan2`, `Pow`, `op_Addition`, `op_Subtraction`, `op_Multiply`, `op_Division`, `op_Modulus`, `op_UnaryPlus`, `op_UnaryNegation`, `Abs` |
| String type: `string` | `op_Addition` |

### Over-constrained User Type Annotations

A conforming Clef implementation SHALL emit a warning if a type inference variable resulting from a user type annotation is constrained to a concrete type other than another type inference variable. For example, the following produces a warning because `'T` is constrained to `string`:

```fsharp
let f (x:'T) = (x:string)
```

During the resolution of overloaded methods, resolutions that do not give such a warning are
preferred over resolutions that do give such a warning.

## Checking and Elaborating Function, Value, and Member Definitions

Function, value and member definitions occur in modules, expressions
and computation expressions. Each context permits recursion. Members of
a mutually recursive group of type declarations are implicitly recursive.

Each definition is one of the following:

- A function definition :

    ```fsgrammar
    inline~opt ident1 pat1 ... patn :~opt return-type~opt = rhs-expr
    ```

- A value definition, which defines one or more values by matching a pattern against an expression:

    ```fsgrammar
    mutable~opt pat :~opt type~opt = rhs-expr
    ```

- A member definition:

    ```fsgrammar
    static~opt member ident~opt ident pat1 ... patn = expr
    ```

For a member definition on a record, union, or enumeration type:

1. If the definition is an instance member, checking uses an environment containing the receiver parameter and all previous members of the type.
2. If the definition is a static member, checking uses an environment containing all previous static members of the type.

### Ambiguities in Function and Value Definitions

The form `ident pat = expr` is ambiguous when `ident` also names a union case.

```fsharp
type OneInteger = Id of int

let Id x = x
```

The implementation shall interpret `let Id x = x` as a function definition.
Parenthesizing the pattern gives a value definition, as in this alternative
using the same union type.

```fsharp
let v = if 3 = 4 then Id 1 else Id 0
let (Id answer) = v
```

### Mutable Value Definitions

Value definitions may be marked as mutable. For example:

```fsharp
let mutable v = 0
while v < 10 do
    v <- v + 1
    printfn "v = %d" v
```

These variables are implicitly dereferenced when used.

### Processing Value Definitions

A value definition `pat = rhs-expr` with optional pattern type `type` is processed as follows:

1. The pattern `pat` is checked against a fresh initial type `ty` (or `type` if such a type is present). This
    check results in zero or more identifiers `ident1 ... identm`, each of type `ty1` ... `tym`.
2. The expression `rhs-expr` is checked against initial type `ty`, resulting in an elaborated form `expr`.
3. Each `identi` (of type `tyi`) is then generalized ([§](inference-constraint-solving.md#generalization)) and yields generic parameters `<typarsj>`.
4. The following rules are checked:
    - All `identj` shall be distinct.
    - Value definitions shall not be `inline`.
5. If `pat` is a single value pattern, the resulting elaborated definition is:

    ```fsgrammar
    ident<typars1> = expr
    body-expr
    ```

6. Otherwise, the resulting elaborated definitions are the following, where `tmp` is a fresh identifier
    and each `expri` results from the compilation of the pattern `pat` ([§](patterns.md)) against input `tmp`.

    ```fsgrammar
    tmp<typars1 ... typarsn> = expr
    ident1<typars1> = expr1
    ...
    identn<typarsn> = exprn
    ```

### Processing Function Definitions

A function definition `ident1 pat1 ... patn = rhs-expr` is processed as follows:

1. If `ident1` is an active pattern identifier then active pattern result tags are added to the
    environment ([§](namespaces-and-modules.md#active-pattern-definitions-in-modules)).
2. The expression `(fun pat1 ... patn : return-type -> rhs-expr)` is checked against a fresh initial
    type `ty1` and reduced to an elaborated form `expr1`. The return type is omitted if the definition
    does not specify it.
3. The `ident1` (of type `ty1`) is then generalized ([§](inference-constraint-solving.md#generalization)) and yields generic parameters `<typars1>`.
4. The following rules are checked:
    - Function definitions shall not be `mutable`. The following example binds a mutable value of function type.

    ```fsother
    let mutable f = (fun args -> ...)
    ```

    - Function patterns shall not include [optional arguments](type-definitions.md#optional-arguments-to-method-members).
5. The resulting elaborated definition is:

    ```fsgrammar
    ident1<typars1> = expr1
    ```

### Processing Recursive Groups of Definitions

A group of functions and values may be declared recursive through the use of `let rec`. Groups of
members in a recursive set of type definitions are also implicitly recursive. In this case, the defined
values are available for use within their own definitions, that is, within all the expressions on the
right-hand side of the definitions.

For example:

```fsharp
let rec twoForward count =
    printfn "at %d, taking two steps forward" count
    if count = 1000 then "got there!"
    else oneBack (count + 2)
and oneBack count =
    printfn "at %d, taking one step back " count
    twoForward (count - 1)
```

When one or more definitions specifies a value, the recursive expressions are analyzed for safety
([§](inference-constraint-solving.md#recursive-safety-analysis)). This analysis may result in warnings, including some reported at compile time, and
runtime checks.

Within recursive groups, each definition in the group is checked ([§](inference-constraint-solving.md#generalization)) and then the definitions
are generalized incrementally. In addition, any use of an ungeneralized recursive definition results in
immediate constraints on the recursively defined construct. For example, consider the following
declaration:

```fsharp
let rec countDown count x =
    if count > 0 then
        let a = countDown (count - 1) 1 // constrains "x" to be of type int
        let b = countDown (count - 1) "Hello" // constrains "x" to be of type string
        a + b
    else
        1
```

The recursive calls to `countDown` constrain `x` to both `int` and `string`. These constraints are inconsistent.

If a definition has a full signature, early generalization applies and recursive calls at different types
are permitted ([§](inference-constraint-solving.md#generalization)). For example:

```fsharp
module M =
    let rec f<'T> (x:'T) : 'T =
        let a = f 1
        let b = f "Hello"
        x
```

In this example, the definition is valid because `f` is subject to early generalization, and so the
recursive uses of `f` do not result in inconsistent constraints on `x`.

### Recursive Safety Analysis

A set of recursive definitions may include value definitions. For example:

```fsharp
type Reactor = React of (int -> Reactor) * int

let rec zero = React((fun c -> zero), 0)

let constant n =
    let rec r = React((fun c -> r), n)
    r
```

Recursive value definitions may result in invalid recursive cycles, such as the following:

```fsharp
let rec x = x + 1
```

Recursive safety analysis checks for definite cycles and introduces lazy
initialization and runtime checks for dependencies that may be delayed.

A right-hand side expression is _safe_ if it is any of the following:

- A function expression, including those whose bodies include references to variables that are
    defined recursively.
- A `lazy` delayed expression.
- A record, tuple, list, or data construction expression whose field initialization expressions are all
    safe.
- A value that is not being recursively bound.
- A value that is being recursively bound and appears in one of the following positions:
  - As a field initializer for a field of a record type where the field is marked `mutable`.
  - As the initializer of an immutable field of a record defined in the
    current compilation unit. Fields containing references to recursively
    bound values shall be initialized in declaration order.

- Any expression that refers only to earlier variables defined by the sequence of recursive
    definitions.

For any other right-hand side `u = expr`, the implementation shall introduce
a fresh binding `v = lazy expr`, replace references to `u` in the right-hand
sides by `Lazy.force v` and append `u = Lazy.force v` to the definitions.

These delayed computations form an initialization graph. The implementation
shall warn when a recursive definition can require a runtime initialization
check. A runtime check shall detect self-reference during initialization.

**EXAMPLE**  The reference to `node` occurs inside a callback.

```fsharp
let rec node : TreeNode =
    { Value = 42
      OnVisit = fun () -> printfn "Visiting node with value %d" node.Value
      Children = [] }
```

The callback may refer to `node` without forcing it during record
construction. A possible call during initialization can require a warning.

The implementation shall construct a graph of definite references and reject
a cycle of immediate dependencies. References inside function expressions
and delayed expressions are indefinite. This check excludes value definitions
made generic by generalization. A generic value is represented by a generic
function and is not executed at declaration time.

**EXAMPLE 1**  The following immediate dependency cycle is an error.

```fsharp
let rec A = B + 1
and B = A + 1
```

**EXAMPLE 2**  Both right-hand sides are generalizable.

```fsharp
let rec a = b
and b = a
```

The corresponding generic functions are equivalent to the following.

```fsharp
let rec a<'T>() = b<'T>()
and b<'T>() = a<'T>()
```

Calling either function recurses indefinitely. With explicit `int`
annotations the definitions are monomorphic and subject to immediate
dependency analysis.

```fsharp
let rec a : int = b
and b : int = a
```

The cycle is now a compile-time error.

**EXAMPLE**  The following recursive records initialize fields in declaration order.

```fsharp
type Foo = {
    x: int
    y: int
    parent: Foo option
    children: Foo list
}

let rec parent = { x = 0; y = 0; parent = None; children = children }
and children = { x = 1; y = 1; parent = Some parent; children = Empty } :: Empty

printf "%A" parent
```

Interchanging the initializers for `x` and `y` is a type-checking error.

### Generalization

Generalization is the process of inferring a generic type for a definition where possible, thereby
making the construct reusable with multiple different types. Generalization is applied by default at
all function, pure value, and member definitions, except where listed later in this section.

Generalization is applied incrementally to items in a recursive group after each item is checked.

Generalization of measure variables is constrained: a generalizable measure variable `'U` bounded by
$\dim('U) = D$ is generalized together with its bound, so the scheme retains `<measure 'U : D>`
(or `<dimension 'D, measure 'U : 'D>` when `D` is itself generalized). Scheme equivalence follows
exact linear reduction over $\mathbb{Q}$ for both measure and dimension variables
([Units of Measure §Generalization of Measure Variables](units-of-measure.md#generalization-of-measure-variables)).

Generalization takes a set of ungeneralized but type-checked definitions _checked-defns_ that form
part of a recursive group, plus a set of unchecked definitions _unchecked-defns_ that have not yet been
checked in the recursive group, and an environment _env_. Generalization involves the following steps:

1. Choose a subset `generalizable-defns` of `checked-defns` to generalize.

    A definition can be generalized if its inferred type is closed with respect to any inference
    variables that are present in the types of the `unchecked-defns` that are in the recursive group and
    that are not yet checked or which, in turn, cannot be generalized. A greatest-fixed-point
    computation repeatedly removes definitions from the set of `checked-defns` until a stable set of
    generalizable definitions remains.
2. Generalize all type inference variables that are not otherwise ungeneralizable and for which any
    of the following is true:
    - The variable is present in the inferred types of one or more of `generalizable-defns`.
    - The variable is a type parameter copied from the enclosing type definition (for members on a type).
    - The variable is explicitly declared as a generic parameter on an item.

The following type inference variables cannot be generalized:

- A type inference variable in an inferred type in the _ExprItems_ or _PatItems_ tables of `env` , or in
    an inferred type of a module in the _ModulesAndNamespaces_ table in `env`.
- A type inference variable that is part of the inferred or declared type of a definition in which
    the elaborated right-hand side of the definition is not a generalizable expression, as
    described later in this section.
- A type inference variable that appears in a constraint that itself refers to an ungeneralizable
    type variable.

Generalizable type variables are computed by a greatest-fixed-point computation, as follows:

1. Start with all variables that are candidates for generalization.

2. Determine a set of variables `U` that cannot be generalized because they are free in the
environment or present in ungeneralizable definitions.

3. Remove the variables in _U_ from consideration.

4. Add to `U` any inference variables that have a constraint that involves a variable in `U`.

5. Repeat steps 2 through 4.

In Clef, a value definition with no explicit parameters is generalizable wherever its defining expression is **pure** (reads no mutable storage and allocates no escaping mutable storage) — for example `let empty = Empty`, pure `ReadOnly` array literals, or pure calls/constructors. Mutable bindings (`let mutable`), mutable arrays (`mutable [ ... ]`), records with mutable fields, and effectful expressions are not generalizable.

For a pure value with no escaping mutable storage, the implementation
shall generalize each eligible free parameter, including a parameter with
a [closed-set constraint](closed-set-type-constraints.md) and a phantom
parameter absent from the value representation. The exclusions for variables
shared with the lexical environment also apply to these parameters.

Where a definition writes an explicit generic parameter list (`let f<'T> ...`), that list is **complete** in both parameters and constraints: the definition SHALL NOT generalize additional inferred generic parameters or add inferred constraints beyond those explicitly listed. For example:

```clef
let f<'T, 'U> (x: 'T) (y: 'U) = x
```

### Generalization, immutable sharing, and deferred computation

The type and measure variables free in the lexical environment SHALL remain shared with that environment. Generalization SHALL preserve each declared parameter's kind and declaration order, including parameters that are repeated, reordered, or absent from a value's representation. A nested or recursive function SHALL NOT lose measure polymorphism merely because its closure has captures; only variables established to be generalizable may be instantiated independently.

Immutability of a binding and immutability of the storage reachable from its value are distinct. An immutable tuple or union may contain a shared mutable cell. An immutable lazy value may memoize a result containing such a cell. Neither case permits the cell's type or measure variables to be instantiated independently by its different users. Mutation SHALL preserve the established dimensional identity of the shared storage.

Deferring evaluation does not discharge a typing constraint and does not, by itself, prohibit generalization. The implementation SHALL use the value's sharing and effect properties, together with its lexical constraints, to establish whether independent instantiations are sound. A flat closure's immutable captures retain their values; its mutable captures retain shared storage ([Closure Representation §2.2](closure-representation.md#22-capture-semantics)). Range facts carried into deferred bodies obey the validity rules of [Width Inference §2.2](width-inference.md#22-deferred-demand-and-capture). These are Clef semantic requirements across native and JSIR lowering; the host compiler's allocation and evaluation mechanisms are not a substitute for them.

Clef has no subtyping or subtype-coercion condensation; generalized type parameters remain invariant across function and member types. Non-generalizable bindings (such as computed function compositions) retain their unsolved inference variables rather than generalizing them; at module level, leaving an unfixed type or measure variable after checking the enclosing module is refused and requires an explicit annotation.
