---
title: "Units of Measure"
weight: 160
category: Language
status: normative
---

A _unit of measure_ (_measure_) is a parameter of sort Measure that contributes
to a type's dimensional identity. A measure may occur in a numeric type, a
parameterized type or a quantified signature. Examples are `float<kg>`,
`Vector<m/s>` and `float<'U>`.

The numeric kinds are `int` and `float`, as specified by [NTU Types](ntu-types.md).
The implementation SHALL check measure compatibility using the equivalence and
inference rules in this chapter. It SHALL retain each established dimensional
judgment and its correspondence to lowered operations under
[Conformance §6](conformance.md#6-the-preservation-obligation-through-lowering).
[Width Inference](width-inference.md) and [Numeric Selection](numeric-selection.md)
specify the separate range and representation requirements.

> **Research context (informative):** [*Decidable by Construction*](https://arxiv.org/abs/2603.25414), §2, places Kennedy's principal integer-exponent measure inference beneath separately interpreted range, lifetime and capability analyses. Principality of that measure fragment does not automatically extend to their combined constraints or to the other annotation extensions in this specification.

The syntax of constants ([§](basic-grammar-elements.md#constants)) is extended to support numeric constants with units of measure. The syntax of types is extended with measure type annotations. Following [RFC 0011](../rfcs/rfc-0011-dimension-and-measure.md), dimensions and measures are introduced by the contextual `dimension` and `measure` declarations ([Measure Definitions](#measure-definitions)) and by sort-qualified generic parameters ([Measure Parameter Definitions](#measure-parameter-definitions)); the former `[<Measure>]` attribute is rejected with `CCS0040 [RemovedAttribute]` ([Special Attributes and Types](special-attributes-and-types.md#moved-attributes-and-their-native-surfaces)).

```fsgrammar
measure-literal-atom :=
    long-ident                                  -- named measure e.g. kg
    ( measure-literal-simp )                    -- parenthesized measure, such as (N m)

measure-literal-power :=
    measure-literal-atom
    measure-literal-atom ^ rational-exponent    -- rational power of measure, such as m^3 or m^(1/2)

measure-literal-seq :=
    measure-literal-power
    measure-literal-power measure-literal-seq

measure-literal-simp :=
    measure-literal-seq                         -- implicit product, such as m s^- 2
    measure-literal-simp * measure-literal-simp -- product, such as m * s^3
    measure-literal-simp / measure-literal-simp -- quotient, such as m/s^2
    / measure-literal-simp                      -- reciprocal, such as /s
    1                                           -- dimensionless

measure-literal :=
    _                                           -- anonymous measure
    measure-literal-simp                        -- simple measure, such as N m

const :=
    ...
    integer-literal < measure-literal >         -- integer quantity
    real-literal < measure-literal >            -- real quantity

measure-atom :=
    typar                                       -- variable measure, such as 'U
    long-ident                                  -- named measure, such as kg
    ( measure-simp )                            -- parenthesized measure, such as (N m)

measure-power :=
    measure-atom
    measure-atom ^ rational-exponent            -- rational power of measure, such as m^3 or m^(1/2)

measure-seq :=
    measure-power
    measure-power measure-seq

measure-simp :=
    measure-seq                                 -- implicit product, such as 'U 'V^3
    measure-simp * measure-simp                 -- product, such as 'U * 'V
    measure-simp / measure-simp                 -- quotient, such as 'U / 'V
    / measure-simp                              -- reciprocal, such as /'U
    1                                           -- dimensionless measure (no units)

measure :=
    _                                           -- anonymous measure
    measure-simp                                -- simple measure, such as 'U 'V
```

Measures are declared with the contextual `measure` declaration and classified by the contextual `dimension` declaration ([Measure Definitions](#measure-definitions)). Measure parameters use the sort-qualified generic-parameter syntax described in [Measure Parameter Definitions](#measure-parameter-definitions). Both numeric kinds have dimensionless and measured forms: `int = int<1>` and `float = float<1>`. A `rational-exponent` is either a signed decimal integer or a parenthesized exact rational fraction `(p/q)` with nonzero positive integer denominator `q` (e.g., `m^3`, `m^(1/2)`, `m^(-1/2)`).

Here is a simple example:

```clef
dimension Length
dimension Time
dimension Area = Length^2

measure m   : Length        // base measure: meters
measure s   : Time          // base measure: seconds
measure sqm : Area = m^2    // derived measure abbreviation: square meters (scale 1)

let areaOfTriangle (baseLength:float<m>, height:float<m>) : float<sqm> =
    baseLength*height/2.0

let distanceTravelled (speed:float<m/s>, time:float<s>) : float<m> = speed*time
```

As with ordinary types, Clef can infer that functions are generic in their units. For example:

```fsharp
let sqr (x:float<_>) = x * x

let sumOfSquares x y = sqr x + sqr y
```

The inferred types are:

```fsother
val sqr : float<'u> -> float<'u ^ 2>

val sumOfSquares : float<'u> -> float<'u> -> float<'u ^ 2>
```

Measures are type-like annotations such as `kg` or `m/s` or `m^2`. Their special syntax includes the use of `*` and `/` for product and quotient of measures, juxtaposition as shorthand for product, and `^` for integer powers.

## Measures

Measures are built from:

- _Atomic measures_ from long identifiers such as `SI.kg` or `FreedomUnits.feet`.
- _Product measures_ , which are written `measure measure` (juxtaposition) or `measure * measure`.
- _Quotient measures_ , which are written `measure / measure`.
- _Integer powers of measures_ , which are written `measure ^ int`.
- _Dimensionless measures_ , which are written `1`.
- _Variable measures_, which are written `'u` or `'U`. Variable measures can include anonymous measures `_`, which indicates that the compiler can infer the measure from the context.

Dimensionless measures indicate “without units,” but are rarely needed, because non-parameterized types such as `float` are aliases for the parameterized type with `1` as parameter, that is, `float = float<1>`.

The precedence of operations involving measure is similar to that for floating-point expressions:

- Products and quotients (`*` and `/`) have the same precedence, and associate to the left, but juxtaposition has higher syntactic precedence than both `*` and `/`.
- Rational powers (`^`) have higher precedence than juxtaposition.
- The `/` symbol can also be used as a unary reciprocal operator.

## Sorts, Dimensions, and the Dimension Homomorphism

### Three-Sort Discipline

The static semantics maintains three disjoint parameter sorts:

- `Type` — value types such as `int`, `float<'U>`, records, unions, structs, views and multivectors.
- `Dimension` — elements of the $\mathbb{Q}$-vector space $\mathcal{D}$ generated by base `dimension` declarations (for example `Length`, `Time`, `Mass`, `Angle`), with exact rational exponents in $\mathbb{Q}$.
- `Measure` — elements of the $\mathbb{Q}$-vector space $\mathcal{M}$ generated by base `measure` declarations, with exact rational exponents in $\mathbb{Q}$ and with scale-1 measure abbreviations expanded for equality.

Every actual argument SHALL have the sort its parameter declares. `float<Length>` (a `Dimension` where a `Measure` is required), `float<int>` (a `Type` used as a `Measure`) and `seq<m/s>` (a `Measure` used as a `Type`) SHALL be rejected with `CCS8045` (`MeasureSortMismatch`).

### Dimension Homomorphism

Every measure declaration contributes to a group homomorphism $\dim : \mathcal{M} \to \mathcal{D}$:

- For `measure u : D`, $\dim(u) = D$.
- For a standalone `measure u` without `: D`, a fresh private base dimension $D_u \in \mathcal{D}$ is introduced and $\dim(u) = D_u$.
- For `measure u : D = r * e`, CCS SHALL verify $\dim(e) = D$ and SHALL otherwise reject the declaration with `CCS8051` (`MeasureScaleDimensionMismatch`); then $\dim(u) = D$.
- $\dim(1) = 1$, $\dim(u \cdot v) = \dim(u) \cdot \dim(v)$, $\dim(u^{-1}) = \dim(u)^{-1}$ and $\dim(u^n) = \dim(u)^n$.

This yields the short exact sequence of Abelian groups

$$0 \longrightarrow \ker(\dim) \longrightarrow \mathcal{M} \xrightarrow{\;\dim\;} \mathcal{D} \longrightarrow 0$$

where $\ker(\dim) = \{ u \in \mathcal{M} \mid \dim(u) = 1 \}$ is the subgroup of **dimensionless scaled ratios** such as `km/m`, `hr/s` and `mm/ms`.

> **NORMATIVE (dimensionless is not unscaled)**: An element of $\ker(\dim)$ SHALL NOT collapse to
> `1`. A value of type `float<km/m>` has $\dim(\text{km}/\text{m}) = 1$, but its measure is `km/m`,
> not `1`, and `float<km/m>` SHALL NOT unify with `float<1>` (`CCS8040`). Collapsing such a value to
> `1` requires an explicit `Measure.convert<1>`, which applies the exact scale factor (here `1000`)
> or elides to a no-op when the factor is `1` ([Explicit Conversion](#explicit-conversion-measureconvert)).

Measure equality is exact identity in $\mathcal{M}$: scale equations are **never** applied during unification, so `float<km>` and `float<m>` are distinct types even though $\dim(\text{km}) = \dim(\text{m})$.

### Torsion Generators

The geometric-algebra `parity` generator ([Grade Discipline §2](grade-discipline.md#2-parity)) obeys $\text{parity}^2 \equiv 1$ and therefore generates $\mathbb{Z}_2$ torsion. Because mixing torsion with integer-exponent root extraction breaks uniqueness (`'p^2 = 1` admits both `'p = 1` and `'p = parity`), torsion is segregated:

- Torsion generators shall belong to a dedicated torsion sub-sort of `Measure`. They are compiler-supplied by algebra declarations ([Algebra Declarations](grade-discipline.md#8-basis-declarations-dimensioned-algebras-and-coordinate-frames)) and shall not be user-declared via `dimension` or `measure`.
- A torsion generator SHALL NOT participate in the scale graph and SHALL NOT be the argument of a non-unit integer power (`'p^k` with $|k| \neq 1$) or of root extraction (`sqrt`).
- Unification over torsion generators operates strictly over linear mod-2 equations, which remain inside the `QF_LIA` family ([Constraint Solving](inference-constraint-solving.md#constraint-solving)).

### Bases, Frames, and Dimensioned Algebras

A `basis` generator may carry a dimension from $\mathcal{D}$ ([Grade Discipline §8](grade-discipline.md#8-basis-declarations-dimensioned-algebras-and-coordinate-frames), [RFC 0012](../rfcs/rfc-0012-geometric-axes-and-frames.md)), and in a dimensioned algebra the blade $e_A$ carries $\dim(e_A) = \prod_{k \in A} d_k$. Per-blade dimensional equations discharge in `QF_LIA` like every other measure equation, after blade support is settled in `QF_BV`. Frames and algebras are Tier-1 nominal dimensional identity components discharged in `QF_UF`: `float<m>`-valued vectors in `ENU` and in `NED` are distinct types (`CCS8540`) even though their measures agree. Basis and frame identities are not measures: they do not enter $\mathcal{M}$ or the scale graph, and they erase with the other dimensional components ([Measure Parameter Erasure](#measure-parameter-erasure)). Baker's signed-permutation fusion and component width selections are Tier-2 PHG coeffects retained through saturation and lowering, and are not observable in `match 'T with` (`CCS8503`).

### Sampling Axes and Signals

An `axis` may carry a sampling dimension from $\mathcal{D}$ ([NTU Dimensional Architecture §7.4](ntu-dimensional-architecture.md#74-signal-and-named-tensor-axes-rfc-0014), [RFC 0014](../rfcs/rfc-0014-signal-and-named-tensor-axes.md)): `axis t : Time`, `axis f : 1 / Time`, `axis x, y : Length`. In `Signal<'A, 'Step, 'Val>` the step measure SHALL satisfy $\dim(\texttt{'Step}) = \dim(\texttt{'A})$, discharged in `QF_LIA`. The `Clef.Signal` operations couple axis and measure algebra. `Signal.fft` maps a signal on `t` with step `'T` and values `'V` to a signal on `f` with step `1 / 'T` and values `Complex<'V * 'T>`, and `Signal.ifft` inverts it. `Signal.diff` maps values `'V` to `'V / 'S`, so differentiating a position `float<m>` twice yields `float<m/s^2>`. `Signal.integrate` yields `float<'V * 'S>`. Axis identities are not measures: they do not enter $\mathcal{M}$ or the scale graph and they erase with the other dimensional components ([Measure Parameter Erasure](#measure-parameter-erasure)).

## Constants Annotated by Measures

A numeric constant can be annotated with its measure in angle brackets following the constant. An integer literal remains `int`; a real literal remains `float`. Its representation SHALL be selected from its justified range and target declarations, separately from its measure identity.

Measure annotations on constants may not include measure variables.

Here are some examples of annotated constants:

```fsharp
let earthGravity = 9.81<m/s^2>
let atmosphere = 101325.0<N m^-2>
let zero: float<m> = 0.0<_>
```

Constants SHALL receive the indicated numeric kind and measure. Here `earthGravity` has type `float<m/s^2>`, `atmosphere` has type `float<N/m^2>`, and the anonymous measure of `zero` is inferred as `m` from its annotation. An anonymous measure SHALL participate in the same constraint solving as an explicit measure variable.

## Relations of Measures

After measures are parsed and checked, they are maintained in the following normalized form:

```fsgrammar
measure-int := 1 | long-ident | measure-par | measure-int measure-int | / measure-int
```

Powers of measures are expanded. For example, `kg^3` is equivalent to `kg` `kg` `kg`.

Two measures are indistinguishable if they can be made equivalent by repeated application of the following rules:

- _Commutativity_. `measure-int1 measure-int2` is equivalent to `measure-int2 measure-int1`.
- _Associativity_. It does not matter what grouping is used for juxtaposition (product) of measures, so parentheses are not required. For example, `kg m s` can be split as the product of `kg m` and `s`, or as the product of `kg` and `m s`.
- _Identity_. 1 `measure-int` is equivalent to `measure-int`.
- _Inverses_. `measure-int / measure-int` is equivalent to `1`.
- _Abbreviation_. `long-ident` is equivalent to `measure` if a scale-1 measure abbreviation of the form `measure long-ident = measure` (or `measure long-ident : D = measure`) is currently in scope. A scaled declaration `measure long-ident : D = r * measure` with $r \neq 1$ is **not** an abbreviation: it introduces a distinct measure related to `measure` only through the [scale graph](#exact-rational-scale-graph).

Note that these are the [laws of Abelian groups](https://arxiv.org/abs/2603.16437) together with expansion of abbreviations.

For example, `kg m / s^2` is the same as `m kg / s^2`.

For presentation purposes (for example, in error messages), measures are presented in the normalized form that appears at the beginning of this section, but with the following restrictions:

- Powers are positive and greater than 1. This splits the measure into positive powers and negative powers, separated by `/`.
- Atomic measures are ordered as follows: measure parameters first, ordered alphabetically, followed by measure identifiers, ordered alphabetically.

For example, the measure expression `m^1 kg s^-1` would be normalized to `kg m / s`.

This normalized form provides a convenient way to check the equality of measures: given two measure expressions `measure-int1` and `measure-int2` , reduce each to normalized form by using the rules of commutativity, associativity, identity, inverses, and abbreviation, and then compare the syntax.

To check the equality of two measures, abbreviations are expanded to compare their normalized forms. However, abbreviations are not expanded for presentation. For example, consider the following definitions:

```clef
measure a
measure b = a * a
let x = 1<b> / 1<a>
```

The inferred type is presented as `int<b/a>`, not `int<a>`. If a measure is equivalent to `1`, however, abbreviations are expanded to cancel each other and are presented without units:

```fsharp
let y = 1<b> / 1<a a> // val y : int = 1
 
```

### Constraint Solving

The mechanism described in [§](inference-constraint-solving.md#constraint-solving) is extended to support equational constraints between measure expressions and between dimension expressions. Such expressions arise from equations between parameterized types, that is, when `type<tyarg11 , ..., tyarg1n> = type<tyarg21, ..., tyarg2n>` is reduced to a series of constraints `tyarg1i = tyarg2i`. For the arguments that are measures, rather than types, the rules listed in [§](units-of-measure.md#relations-of-measures) are applied to obtain primitive equations of the form `'U = measure-int` where `'U` is a measure variable and `measure-int` is a measure expression in internal form. The variable `'U` is then replaced by `measure-int` wherever else it occurs. For example, the equation `float<m^2/s^2> = float<'U^2>` would be reduced to the `constraint m^2/s^2 = 'U^2`, which would be further reduced to the primitive equation `'U = m/s`.

Two coupled linear equation systems are solved over $\mathbb{Q}$ (`QF_LRA`):

1. **Measure equalities** $u_1 = u_2$ in $\mathcal{M}$ (exact identity; no scale equation is applied). Fractional exponents are permitted, so `'U^2 = m` solves to `'U = m^(1/2)` and `sqrt 9.0<m>` has type `float<m^(1/2)>`.
2. **Dimension equalities** $\dim(u) = D$ (from a `<measure 'U : D>` bound or a `Measure.convert` site) and $D_1 = D_2$ in $\mathcal{D}$.

Because $\dim$ is a linear map on rational exponent vectors ($\mathbb{Q}^{|\mathcal{M}|} \to \mathbb{Q}^{|\mathcal{D}|}$), both systems SHALL be solved by exact linear reduction over $\mathbb{Q}$. These solves remain independent of the `QF_BV` lattice family and the `QF_UF` enumeration family ([Grade Discipline §4.1](grade-discipline.md#41-two-solver-calls)): only a settled exact rational scale constant flows one way into range propagation, width inference and numeric selection, and no joint query is issued.

If constraints cannot be solved, a type error occurs. For example, the following expression

```fsharp
fun (x : float<m^2>, y : float<s>) -> x + y
```

would eventually result in the constraint `m^2 = s`, which cannot be solved, indicating a type error.

### Generalization of Measure Variables

Analogous to the process of generalization of type variables described in [§](inference-constraint-solving.md#generalization), a generalization procedure produces measure variables over which a value, function, or member can be generalized.

Two measure schemes are equivalent when they admit the same instances under the
unit equations. Generalization SHALL respect this equivalence and SHALL preserve
constraints imposed by mutable state and the enclosing environment. For example,
`forall 'u. float<'u> -> float<1/'u>` and
`forall 'a 'b. float<'a*'b> -> float<1/('a*'b)>` admit the same instances.

Generalization SHALL preserve dimension bounds. If a generalizable measure
variable `'U` is constrained by $\dim('U) = D$, where $D$ is closed or itself
generalized as `'D`, the generalized scheme SHALL retain `<measure 'U : D>` (or
`<dimension 'D, measure 'U : 'D>`). Scheme equivalence follows Hermite-normal-form
equivalence over both measure and dimension variables.

Each use of a generalized scheme SHALL retain its actual measure substitution.
A callable's public signature, arguments, result, captures and body SHALL be
consistent under that substitution. Each instantiated occurrence SHALL retain
its dimensional identity when implementation code is shared. Instantiation SHALL
preserve the identity, evaluation multiplicity and sharing of retained
environments and deferred computations.

> NOTE — Kennedy, *Types for Units-of-Measure: Theory and Practice*, §§3.8–3.10,
> describes scheme equivalence and a scheme normal form based on Hermite
> normalization. Normalizing an entire quantified scheme involves relations
> among its variables as well as the normal form of each unit expression.

## Measure Definitions

Dimensions and measures are declared with the contextual `dimension` and `measure` declarations. `dimension` and `measure` are recognized only at module or signature declaration head position and as generic-parameter sorts; they remain ordinary identifiers elsewhere ([Lexical Analysis](lexical-analysis.md)). The former `[<Measure>] type` form SHALL be rejected with `CCS0040 [RemovedAttribute]` citing `measure Name`.

```fsgrammar
dimension-defn :=
    'dimension' access~opt ident
    'dimension' access~opt ident '=' dimension-expr

measure-defn :=
    'measure' access~opt ident measure-dim-annot~opt
    'measure' access~opt ident measure-dim-annot~opt '=' measure-scale-expr

measure-dim-annot :=
    ':' dimension-expr

measure-scale-expr :=
    measure-simp                                -- scale-1 measure abbreviation
    rational-scale '*' measure-simp             -- exact positive rational scale relation
    measure-simp '/' positive-integer           -- exact rational quotient shorthand

rational-scale :=
    positive-integer
    positive-integer '/' positive-integer
    positive-integer '^' integer-exponent       -- such as 10^-9 or 2^10
```

`dimension-expr` has the shape of `measure-simp` over dimension names and `Dimension`-sort parameters. Declarations accept `///` documentation and `/// @tag:` directives ([Source Documentation](source-documentation.md)); bracketed attributes are not used on them. For example:

```clef
dimension Length
dimension Time
dimension Mass
dimension Force = Mass * Length / Time^2

measure m  : Length
measure km : Length = 1000 * m
measure mm : Length = 10^-3 * m
measure ft : Length = 3048 / 10000 * m
measure s  : Time
measure hr : Time   = 3600 * s
measure kg : Mass
measure N  : Force  = kg * m / s^2              // scale-1 derived measure abbreviation

dimension Information
measure bit  : Information
measure byte : Information = 8 * bit
measure KiB  : Information = 2^10 * byte

measure pixel                                   // standalone: private base dimension
```

A base dimension introduces a fresh generator of $\mathcal{D}$; `dimension D = dimension-expr` is a transparent dimension abbreviation. A primitive measure definition introduces a fresh, named generator of $\mathcal{M}$ distinct from other measures. A scale-1 measure abbreviation defines a new name for an existing measure. Repeatedly eliminating dimension or measure abbreviations must not result in an infinite expression. For example, the following definition is invalid:

```clef
measure X = X^2
```

Dimension and measure definitions and abbreviations may not have type, dimension or measure parameters.

### Exact Rational Scale Graph

Each declaration `measure u : D = r * e`, with $r \in \mathbb{Q}_{>0}$ an exact positive rational, adds a directed weighted edge $u \xrightarrow{r} e$ to the **measure scale graph** $\mathcal{G}_S$:

- **Acyclicity and coherence.** If a declaration creates a cycle in $\mathcal{G}_S$ whose product of edge weights is not `1` (for example both `measure a = 10 * b` and `measure b = 10 * a`), CCS SHALL reject it with `CCS8052` (`InconsistentScaleCycle`).
- **Derived ratios.** For measures $u, v \in \mathcal{M}$, the exact ratio $\text{scale}(u \to v) \in \mathbb{Q}_{>0}$ exists **iff** $u \cdot v^{-1}$ lies in the subgroup generated by the scale-relation quotients $a \cdot e^{-1}$ in scope; $\mathcal{G}_S$ then determines it uniquely as a product of rational weights.
- **Fail-closed disconnected scales.** Two measures of the same dimension with no connecting scale path (for example `measure a : Length` and `measure b : Length` declared independently) both satisfy a `Length` bound, but $\text{scale}(a \to b)$ is undefined and a conversion between them SHALL be rejected with `CCS8053` (`DisconnectedMeasureScale`).
- **No transcendental or runtime scales.** A `measure` equation SHALL contain only exact positive rational scales. Irrational factors (such as $\pi / 180$ for degrees to radians), floating-point factors, non-positive factors and runtime-calibrated factors (such as `USD/EUR` or `px/in`) SHALL be rejected with `CCS8055` (`NonRationalMeasureScale`). Such relations are expressed as explicit conversion functions under [Rounding](rounding.md) or as explicit runtime factors (`float<USD/EUR>`).

### Measure Signatures

In an inline `signature ... end` block, `dimension D` exposes an abstract base dimension and `dimension D = dimension-expr` a transparent abbreviation; `measure u : D` exposes an abstract measure of dimension `D` (hiding any internal scale relation) and `measure u : D = r * e` exposes its exact scale relation ([Namespace and Module Signatures](namespace-and-module-signatures.md)).

## Measure Parameter Definitions

Dimension and measure parameter definitions can appear wherever ordinary type parameter definitions can (see [§](types-and-type-constraints.md#unmanaged-constraints)). An explicit parameter definition is prefixed by its contextual sort keyword:

```fsgrammar
typar-defn :=
    typar                                       -- sort Type
    'dimension' typar                           -- sort Dimension
    'measure' typar measure-dim-annot~opt       -- sort Measure, optionally bounded by dim('U) = D
```

For example:

```clef
val sqr<measure 'U> : float<'U> -> float<'U^2>

let travelTime<measure 'L : Length, measure 'T : Time>
    (dist: float<'L>) (speed: float<'L / 'T>) : float<'T> =
    dist / speed

type Vector<measure 'U> : struct = {
    X: float<'U>
    Y: float<'U>
    Z: float<'U>
}

type Sphere<measure 'U> = {
    Center: Vector<'U>
    Radius: float<'U>
}

type Disc<measure 'U> = {
    Center: Vector<'U>
    Radius: float<'U>
    Norm: Vector<1>
}

type SceneObject<measure 'U> =
    | Sphere of Sphere<'U>
    | Disc of Disc<'U>
```

A bound `<measure 'U : D>` constrains $\dim('U) = D$; a bound naming a `Dimension`-sort parameter (`<dimension 'D, measure 'U : 'D>`) is dimension-polymorphic. Higher quantity types (non-negative speeds, grade-1 velocities, affine points) are ordinary types parameterized by measures, using `: struct` traits, `invariant` predicates and [Grade Discipline](grade-discipline.md); they are not additional measure sorts.

The type checker distinguishes ordinary type parameters from dimension and measure parameters by their _sorts_ (Type, Dimension or Measure). Actual arguments must have the declared sort. For example, `float<int>` is ill-formed because `int` is a type, and `seq<m/s>` is ill-formed because a sequence element requires a type. `seq<float<m/s>>` has a properly typed element.

## Measure Parameters Past the Checker

The program graph SHALL retain the measure of each value after checking.
Application resolution SHALL use the measured type and its actual scheme
instantiation. Lowering SHALL preserve those facts beside the selected
representation of the numeric kind ([Width Inference](width-inference.md),
[Numeric Selection](numeric-selection.md)).

Each lowering consumer SHALL have access to the measured types, instantiations
and proof premises its contract requires. A lowering step MAY release source
type structure after those consumers are satisfied, provided the resulting
operation retains the required correspondence and preservation evidence under
[Conformance §6](conformance.md#6-the-preservation-obligation-through-lowering).
Source associations required by emitted debug metadata SHALL also be retained.

### Measure Parameter Erasure

Dimensions, measures and torsion generators have no runtime representation: they
SHALL NOT affect value layout, calling convention or emitted instructions, and
are absent from generated code except as debug metadata. Erasure from generated
code does not release the PHG retention obligations above; settled scale ratios
appear in lowered code only as the explicit arithmetic of
[`Measure.convert`](#explicit-conversion-measureconvert).

A graph relation that supplies a numerical enclosure or recurrence certificate
SHALL validate the dimensional compatibility of its operands, state updates and
results independently of the numerical proof. The relation SHALL retain those
typed premises as dependencies. A change to a dimensional premise SHALL retract
the dependent proof until the relation has been revalidated. Range certificates,
width selections and boundary proofs SHALL record their upstream `dimension`,
`measure` and scale premises as such dependencies, so editing a measure's scale
or a boundary unit retracts the dependent certificates.

## Numeric Operations with Measures

The following signatures define dimensional constraints on native operations.
`N` is consistently either `int` or `float` within an operation; `F` is `float`.

| Operation                                         | Measure Type                  |
| ------------------------------------------------- | ----------------------------- |
| Square root                                       | `F<'U> -> F<'U^(1/2)>`        |
| Two-argument arctangent                            | `F<'U> -> F<'U> -> F<1>`      |
| Addition, subtraction, remainder                   | `N<'U> -> N<'U> -> N<'U>`     |
| Multiplication                                    | `N<'U> -> N<'V> -> N<'U 'V>`  |
| Division                                          | `N<'U> -> N<'V> -> N<'U/'V>`  |
| Absolute value, unary negation, unary plus         | `N<'U> -> N<'U>`              |
| Sign                                              | `N<'U> -> int`                |

Addition, subtraction, remainder and comparison require matching measures.
Multiplication composes them by product; division composes them by quotient.
Assignment must preserve the target's measured type. Thus repeatedly multiplying
an `int<m>` state by a dimensionless `int` preserves its dimension, while
assigning an `int<m*s>` product back to that state is a type error.

Arithmetic SHALL also satisfy its domain, intermediate-capacity, rounding and
reassociation requirements under [Numeric Selection §10](numeric-selection.md#10-the-preservation-chain-and-arithmetic-construction)
and [Width Inference](width-inference.md). A real constant expression that has no value on the real numbers (such as division by zero or an undefined constant power) SHALL be refused at compile time everywhere it occurs, even inside an unreachable branch.

## Explicit Conversion (`Measure.convert`)

Scale-related measures are never converted implicitly: `1.0<km> + 500.0<m>` is a type error (`CCS8040`). `Clef.Core` provides one intrinsic conversion primitive:

```clef
val Measure.convert<dimension 'D, measure 'U : 'D, measure 'V : 'D> :
    float<'U> -> float<'V>
    // with an int overload when scale('U -> 'V) is an exact positive integer
```

For `Measure.convert<'V> x` with `x : N<'U>`:

1. **Dimension check.** CCS SHALL establish $\dim('U) = \dim('V)$, else `CCS8040`. When a conversion involves two or more unbound measure variables, CCS SHALL NOT infer a fresh dimension variable; the enclosing declaration SHALL declare the dimension parameter and bound both measure parameters explicitly (`<dimension 'D, measure 'U : 'D, measure 'V : 'D>`).
2. **Scale resolution.** At monomorphic instantiation or saturation, CCS SHALL resolve $r = \text{scale}('U \to 'V) \in \mathbb{Q}_{>0}$ from $\mathcal{G}_S$; if `'U` and `'V` lie in disconnected scale components, CCS SHALL emit `CCS8053`.
3. **Identity elision.** If $r = 1$ (for example `mm/ms` to `m/s`, `N * m` to `J`, or a round trip `km` to `m` to `km`), Baker SHALL elide the conversion node on the PHG as an identity transfer, so no arithmetic operation is witnessed in portable MLIR and no instruction is emitted.
4. **Integer exactness.** `int<'U> -> int<'V>` SHALL be permitted without explicit rounding only when $r \in \mathbb{Z}_{>0}$ (for example `int<km> -> int<m>` multiplies by exactly `1000`). A non-integer rational scale on `int` (for example `int<m> -> int<km>`) SHALL be rejected with `CCS8054` (`NonIntegerMeasureConversion`), directing the user to explicit integer division or `float` conversion.
5. **Power-of-two exactness.** When $r = 2^k$ with $k \in \mathbb{Z}$, conversion of a binary floating-point, posit or binary fixed-point value within the representation's normal range SHALL be recorded on the PHG as exact (0 ULP error) under [Rounding](rounding.md).
6. **Range propagation.** Scaling `x` with range $[a, b]$ by $r$ yields range $[r \cdot a, r \cdot b]$ for [Width Inference](width-inference.md) and [Numeric Selection](numeric-selection.md).

```clef
let stoppingMargin (speed: float<km/hr>) (reaction: float<s>) (clearance: float<m>) : float<m> =
    let vMs = Measure.convert<m/s> speed       // exact r = 5/18 resolved by CCS
    clearance - vMs * reaction
```

### Conversion Fusion and Quire Linearity Hoisting

Baker SHALL compose adjacent `Measure.convert` nodes by multiplying their exact rationals ($r_1 \cdot r_2$) and SHALL eliminate both nodes when $r_1 \cdot r_2 = 1$. Inside a dot product or geometric product targeted by the quire pass ([Numeric Selection §10.2](numeric-selection.md#102-the-quire-pass)), Baker SHALL hoist a uniform operand scale factor out of the sum ($\sum (r \cdot a_i) \cdot b_i = r \cdot \sum a_i \cdot b_i$), replacing per-element scaling with one post-quire scaling step.

At a BAREWire boundary between heterogeneous sections, CCS SHALL verify dimensional equality $\dim(u_{\text{src}}) = \dim(u_{\text{dst}})$ as well as layout compatibility ([NTU Dimensional Architecture §7.3](ntu-dimensional-architecture.md)). When the boundary scale is `1` the transfer incurs no scaling; otherwise the boundary descriptor records the exact rational factor and its range-coverage obligation.

### Scale Centering (Phase 2, Opt-In)

Automatic internal working-scale centering (rescaling an interior subgraph by $2^k$ or by an exact scale unit such as `nm` so that its range lies near magnitude `1.0`) and dimensionless preconditioning SHALL NOT be applied by default. They are permitted only when enabled by an explicit `.fidproj` numeric optimization policy. When enabled, Baker SHALL rescale only at subgraph boundaries with proven coverage and error bounds under [Numeric Selection §10](numeric-selection.md#10-the-preservation-chain-and-arithmetic-construction), and SHALL retain the source measures in debug metadata. A selected centering is a Tier-2 PHG coeffect and does not change any measured type.

## Restrictions

Measures can be used in range expressions but a properly measured step is required. For example, these are not allowed:

```clef
measure s : Time
[1<s> .. 5<s>] // error: The type 'int<s>' does not match the type 'int'
[1<s> .. 1 .. 5<s>] // error: The type 'int<s>' does not match the type 'int'
 
```

However, the following range expression is valid:

```clef
[1<s> .. 1<s> .. 5<s>] // array<int<s>> = [1<s>; 2<s>; 3<s>; 4<s>; 5<s>]
```
