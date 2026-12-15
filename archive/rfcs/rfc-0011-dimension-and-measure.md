# RFC 0011: First-Class `dimension` and `measure` Declarations with Exact Scale Algebra

- **RFC:** 0011
- **Status:** Accepted (human-approved specification amendment; normative text landed in the affected chapters)
- **Track:** RFC (Language & Specification Amendment)
- **Implementation Series:** **1 of 4** — Dimensional & Axis Extension Series (ordered by implementation prerequisite and likelihood of success):
  1. **RFC 0011** *(this document)*: First-Class `dimension` and `measure` Declarations with Exact Scale Algebra *(High likelihood — core prerequisite; completes RFC 0008 `[<Measure>]` cutover)*
  2. **[RFC 0012](./rfc-0012-geometric-axes-and-frames.md)**: Geometric Basis Axes, Dimensional Clifford Algebras, and Zero-FLOP Coordinate Frames *(High likelihood — depends on RFC 0011)*
  3. **[RFC 0013](./rfc-0013-static-basis-symmetry-and-sparsity-packing.md)**: Static-Basis Tensor Symmetry and `QF_BV` Sparsity Packing *(High likelihood — depends on RFC 0011 & RFC 0012; Regime 1 only)*
  4. **[RFC 0014](./rfc-0014-signal-and-named-tensor-axes.md)**: Signal Axes, Named Tensor Axes, and Target-Optimal Hardware Layout *(Highest risk / multi-pathway layout scope — depends on RFC 0011 & RFC 0012)*
- **Relationship to [RFC 0008](./rfc-0008-attribute-rationalization.md):** Completes the final deferred item from RFC 0008 by retiring the `[<Measure>]` attribute (`CCS0040 [RemovedAttribute]`). *(Note: RFC 0008 originally cited RFC 0009 as a placeholder for this proposal prior to RFD 0009 / RFD 0010 taking those slots for higher-order modal polymorphism; RFC 0011 is the canonical replacement.)*
- **Affected Specification Chapters:** `units-of-measure.md`, `lexical-analysis.md`, `basic-grammar-elements.md`, `special-attributes-and-types.md`, `type-definitions.md`, `namespace-and-module-signatures.md`, `ntu-types.md`, `ntu-dimensional-architecture.md`, `grade-discipline.md`, `closed-set-type-constraints.md`, `inference-constraint-solving.md`, `numeric-selection.md`, `rounding.md`, `error-handling.md`, `terms-and-definitions.md`
- **Affected Formal Theories / Verification:** Inline Clef contracts (`require`/`ensure`/`invariant`/`decreases`/`prove`) in CCS/Baker; optional Rocq extensions in `ClefSpec.Parsing.*`, `ClefSpec.Arena.ClefArenaPlan`, `ClefSpec.Semantics.GradeDiscipline`, `ClefSpec.Phg.PhgInvariants`
- **Compatibility:** Breaking on `[<Measure>]` (hard cutover aligned with RFC 0008 `CCS0040 [RemovedAttribute]`, pre-1.0); additive for `dimension` and exact rational scale equations; zero additions to the frozen 48 `ident-keyword` table.

---

## 1. Summary

This RFC replaces F#'s CLR-era `[<Measure>] type` attribute syntax—the sole legacy attribute intentionally deferred by [RFC 0008](./rfc-0008-attribute-rationalization.md)—with first-class contextual `dimension` and `measure` declarations and sort-qualified generic parameter syntax (`<dimension 'D>`, `<measure 'U>`, `<measure 'U : D>`). It establishes a two-tier Abelian-group algebra connected by a dimension homomorphism $\dim : \mathcal{M} \to \mathcal{D}$ with an acyclic exact rational scale graph $\mathcal{G}_S$, cleanly separates abstract physical dimensions (`Length`, `Speed`) from concrete measures (`m`, `km`, `ft`) and higher geometric/affine quantity types (`Speed<'V>`, `Velocity<'V>`, `Torque`, `Point<'L>`), and enables Baker, Numeric Selection, ProofKernel, and BAREWire to exploit exact dimensional and scale facts retained on the Program Hypergraph (PHG) while keeping every solver family (`QF_LIA`, `QF_BV`, `QF_UF`) strictly separate and preserving the frozen 48-keyword lexical budget of [lexical-analysis.md](../spec/lexical-analysis.md).

---

## 2. Motivation

### 2.1 Completing the RFC 0008 Attribute Rationalization
In F#, units of measure were encoded as `[<Measure>] type m` solely to emit erased .NET type definitions in CLR metadata. Clef has no CLR host and already specifies that measures inhabit a distinct sort (`Measure`) separate from `Type` ([units-of-measure.md](../spec/units-of-measure.md)). [RFC 0008](./rfc-0008-attribute-rationalization.md) rationalized all other core semantics (`struct`, `structOfArrays`, `flags`, `noCopy`, `literal`, `gradeZero`, `inline`, `inref`/`outref`/`byref`, `ReadOnlyView`, `/// @tag:`) out of bracketed `[<...>]` attributes and explicitly left `[<Measure>]` as the final carryover pending this RFC. Retiring `[<Measure>]` completes the clean separation between native language constructs and payload-bearing FFI/JSIR/CE/safety attributes.

### 2.2 Flat Measures Cannot Express Dimensions Inhabited by Multiple Units
In the current specification ([units-of-measure.md](../spec/units-of-measure.md)), `m`, `km`, and `ft` are unrelated free generators:
1. A library author cannot constrain a function to accept *any length unit* (`m`, `km`, `ft`) while rejecting `kg` or `s`.
2. There is no compiler-known exact scale relation between `km` and `m` or `hr` and `s`, forcing hand-written conversion factors that bypass range/rounding verification and cannot be fused, hoisted, or elided across boundaries.
3. Dimensionless ratios of scaled units (`km / m`, `mm / ms`) cannot be distinguished cleanly from coherent unscaled `1` without an explicit homomorphism separating dimension equality from measure equality.

### 2.3 Clef's PHG Retains Measures—So the Compiler Should Exploit Them
Unlike F# (which erases units immediately after type checking), Clef mandates that the PHG retain measured types, instantiations, and dimensional premises through lowering ([units-of-measure.md](../spec/units-of-measure.md), [conformance.md §6](../spec/conformance.md)). Pairing retained dimensions and exact rational scales with Clef's **Numeric Selection** (posits, fixed-point, quires), **Grade Discipline** (geometric algebra), **ProofKernel** (erasable contracts and parametricity), and **BAREWire** (heterogeneous CPU/GPU/FPGA/MCU boundaries) unlocks optimizations and static guarantees unavailable in mainstream languages.

---

## 3. Detailed Design

### 3.1 Three-Layer Architecture

Dimensional modeling is structured into three strictly orthogonal layers so each layer uses the simplest decidable algebra suited to its laws:

```mermaid
flowchart TD
    L1["Layer 1: dimension (Abelian Group D, QF_LIA)\nLength, Time, Mass, Speed = Length / Time, Angle"]
    L2["Layer 2: measure (Abelian Group M + Homomorphism dim: M -> D)\nm : Length, km = 1000 * m, ft = 3048/10000 * m, s : Time"]
    L3["Layer 3: Higher Quantity Types (Types + RFC 0008 Traits + Grade Discipline)\nSpeed&lt;'V&gt; : struct invariant, Velocity&lt;'V&gt; grade-1, Torque grade-2, Point&lt;'L&gt; affine"]
    PHG["PHG Coeffects &amp; Lowering (Baker / Numeric Selection / BAREWire)\nRange scaling, 2^k exact shifts, Fusion &amp; Quire hoisting, Contract verification"]

    L1 -->|"dim homomorphism"| L2
    L2 -->|"parameterizes"| L3
    L2 -->|"exact rational scales"| PHG
    L3 -->|"blade support + ranges"| PHG
```

| Layer | Mechanism | Examples | Governing Algebra / Solver |
|---|---|---|---|
| **1. Dimension** | `dimension` declaration | `Length`, `Time`, `Mass`, `Speed = Length / Time`, `Angle` | Free Abelian group $\mathcal{D}$ over $\mathbb{Z}$ (`QF_LIA`) |
| **2. Measure** | `measure` declaration | `m : Length`, `km : Length = 1000 * m`, `hr : Time = 3600 * s` | Free Abelian group $\mathcal{M}$ + homomorphism $\dim : \mathcal{M} \to \mathcal{D}$ + exact rational scale graph (`QF_LIA` + $\mathbb{Q}_{>0}$) |
| **3. Higher Quantity** | `type` + RFC 0008 traits + RFC 0006 `invariant` + [grade-discipline.md](../spec/grade-discipline.md) | `Speed<'V>` (non-negative scalar struct), `Velocity<'V>` (grade-1), `Torque` (grade-2), `Point<'L>` (affine) | Standard Hindley–Milner types + `QF_BV` blade support + ProofKernel invariants |

---

### 3.2 Lexical and Surface Syntax

#### 3.2.1 Frozen Keyword Discipline (Contextual `dimension` and `measure`)
Per [lexical-analysis.md](../spec/lexical-analysis.md) (RFC 0008 note), the 48 keywords under `ident-keyword` are frozen, and `measure` is explicitly listed among unreserved identifiers. To uphold that discipline without breaking local variables named `measure` or `dimension`:

- `dimension` and `measure` SHALL be **contextual declaration and parameter-sort keywords**, never added to `ident-keyword`:
  1. At module/signature declaration head position: `dimension ident ...` and `measure ident ...` (LL(2) unambiguous in `ClefParser.clef`, since an expression/value binding cannot begin with two adjacent bare identifiers or `dimension`/`measure` followed by an access modifier).
  2. Inside generic parameter lists `<...>`: `dimension 'D` and `measure 'U` / `measure 'U : D` (LL(2) unambiguous, since a `typar` token `TK_TYPAR` immediately follows).
- Outside those two positions, `dimension` and `measure` remain ordinary identifiers (`let measure = sensor.read ()` and record fields named `dimension` remain valid).
- `[<Measure>]` is removed from the retained attribute set in [special-attributes-and-types.md](../spec/special-attributes-and-types.md) and [basic-grammar-elements.md](../spec/basic-grammar-elements.md). Applying `[<Measure>]` SHALL be rejected at parse time with **`CCS0040 [RemovedAttribute]`** citing the exact replacement (`measure Name` or `<measure 'U>`).

#### 3.2.2 Declarations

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
    measure-expr                                      -- pure measure abbreviation (scale = 1)
    rational-scale '*' measure-expr                   -- exact positive rational scale relation
    measure-expr '/' positive-integer                 -- exact rational quotient shorthand

rational-scale :=
    positive-integer
    positive-integer '/' positive-integer
    positive-integer '^' integer-exponent             -- e.g. 10^-9, 2^10
```

*(Note: Declarations support `///` doc comments and RFC 0008 `/// @tag:` directives such as `/// @group:`, `/// @deprecated:`, and `/// @experimental:`. Bracketed `[<...>]` attributes are not needed on `dimension`/`measure` declarations.)*

**Examples:**
```clef
// 1. Dimensions (abstract physical or domain kinds)
dimension Length
dimension Time
dimension Mass
dimension Angle
dimension Speed  = Length / Time
dimension Force  = Mass * Length / Time^2
dimension Energy = Force * Length

// 2. Measures (concrete units inhabiting a dimension, with optional exact scales)
measure m   : Length
measure km  : Length = 1000 * m
measure mm  : Length = 10^-3 * m
measure nm  : Length = 10^-9 * m
measure ft  : Length = 3048 / 10000 * m

measure s   : Time
measure ms  : Time   = 10^-3 * s
measure hr  : Time   = 3600 * s

measure kg  : Mass
measure N   : Force  = kg * m / s^2          // derived measure abbreviation (scale = 1)
measure J   : Energy = N * m

// Binary information units (exact powers of 2)
dimension Information
measure bit  : Information
measure byte : Information = 8 * bit
measure KiB  : Information = 2^10 * byte

// Standalone shorthand:
// A measure declared without `: D` implicitly introduces a private canonical dimension of the same identity.
measure pixel
measure sample
```

#### 3.2.3 Sort-Qualified Generic Parameters
Replace `<[<Measure>] 'U>` across [units-of-measure.md](../spec/units-of-measure.md) and [type-definitions.md](../spec/type-definitions.md):

```fsgrammar
typar-defn :=
    typar                                             -- sort Type
    'dimension' typar                                 -- sort Dimension
    'measure' typar measure-dim-annot~opt             -- sort Measure, optionally constrained to dim('U) = D
```

**Examples:**
```clef
// Measure-polymorphic over ANY unit (unconstrained)
val sqr<measure 'U> : float<'U> -> float<'U^2>

// Measure-polymorphic bounded to specific dimensions
let travelTime<measure 'L : Length, measure 'T : Time>
    (dist: float<'L>) (speed: float<'L / 'T>) : float<'T> =
    dist / speed

// Two-tier polymorphic helper (any dimension 'D, any two measures of 'D)
let convertAndAdd<dimension 'D, measure 'U : 'D, measure 'V : 'D>
    (a: float<'U>) (b: float<'V>) : float<'V> =
    Measure.convert<'V> a + b

// Generic data structures using RFC 0008 `: struct` trait and RFC 0006 `invariant`
type Vector3<measure 'U> : struct = {
    X: float<'U>
    Y: float<'U>
    Z: float<'U>
}

type SpeedScalar<measure 'V : Speed> : struct = {
    Value: float<'V>
} invariant (Value >= 0.0)

type Velocity<measure 'V : Speed> = Vector3<'V>
```

#### 3.2.4 Inline Module Signatures (`signature ... end`)
Following [namespace-and-module-signatures.md](../spec/namespace-and-module-signatures.md) (where inline `signature ... end` blocks appear immediately before the `module` they seal, and `module M : signature ... end =` is retired per RFC 0008), extend `module-signature-element`:

```fsgrammar
module-signature-element :=
    ...
    dimension-defn                                    -- abstract or transparent dimension signature
    measure-defn                                      -- abstract or transparent measure signature
```

- `dimension Length` exposes an abstract base dimension; `dimension Speed = Length / Time` exposes a transparent dimension abbreviation.
- `measure m : Length` exposes an abstract measure belonging to `Length` (hiding any internal scale relation); `measure km : Length = 1000 * m` exposes both its dimension and exact rational scale relation.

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

---

### 3.3 Formal Algebraic Model

#### 3.3.1 Three Distinct Sorts
The static semantics maintains three disjoint parameter sorts:
- `Type` — value types (`int`, `float<'U>`, records, unions, structs, views, multivectors)
- `Dimension` — elements of the free Abelian group $\mathcal{D}$ generated by base `dimension` declarations
- `Measure` — elements of the free Abelian group $\mathcal{M}$ generated by base `measure` declarations (with scale-1 abbreviations expanded for equality)

Sort discipline is strictly enforced: `float<Length>` (using a `Dimension` where a `Measure` is required), `float<int>`, and `seq<m/s>` SHALL be rejected with existing `CCS8045` (sort mismatch).

#### 3.3.2 The Dimension Homomorphism and Exact Sequence
Every measure declaration induces a group homomorphism $\dim : \mathcal{M} \to \mathcal{D}$:
- For `measure m : D`: $\dim(m) = D$.
- For `measure m` (without `: D`): a fresh implicit base dimension $D_m \in \mathcal{D}$ is generated with $\dim(m) = D_m$.
- For `measure u : D = k * e`: CCS SHALL verify $\dim(e) = D$ (else `CCS8051`), and $\dim(u) = D$.
- Homomorphism laws: $\dim(1) = 1$, $\dim(u \cdot v) = \dim(u) \cdot \dim(v)$, $\dim(u^{-1}) = \dim(u)^{-1}$, $\dim(u^n) = \dim(u)^n$.

This yields the short exact sequence of Abelian groups:
$$0 \longrightarrow \ker(\dim) \longrightarrow \mathcal{M} \xrightarrow{\;\dim\;} \mathcal{D} \longrightarrow 0$$

where **$\ker(\dim) = \{ u \in \mathcal{M} \mid \dim(u) = 1 \}$** is the subgroup of **dimensionless scaled ratios** (such as `km / m`, `hr / s`, `mm / ms`).

> **Normative Invariant (Dimensionless $\neq$ Unscaled):**
> An expression of type `float<km/m>` has $\dim(\text{km}/\text{m}) = 1$, but its measure is `km/m`, **not** `1`. It SHALL NOT unify with `float<1>` (`CCS8040`). Collapsing an element of $\ker(\dim)$ to `1` requires an explicit `Measure.convert<1>` (which applies the exact rational scale factor `1000`, or elides to a no-op if the factor is `1`).

#### 3.3.3 Exact Rational Scale Graph
Each declaration `measure u : D = r * e` (with $r \in \mathbb{Q}_{>0}$ exact positive rational) adds a directed weighted edge $u \xrightarrow{r} e$ in the **measure scale graph** $\mathcal{G}_S$:
- **Acyclicity & Coherence:** If a new declaration creates a cycle in $\mathcal{G}_S$ whose product of edge weights $\neq 1$ (e.g., declaring both `measure a = 10 * b` and `measure b = 10 * a`), CCS SHALL reject the declaration as an inconsistent scale cycle (`CCS8052`).
- **Derived Ratio Evaluation:** For any two measures $u, v \in \mathcal{M}$, their exact scale ratio $\text{scale}(u \to v) \in \mathbb{Q}_{>0}$ exists **iff** the formal quotient $u \cdot v^{-1}$ lies in the subgroup generated by all scale-relation quotients $a \cdot e^{-1}$ in scope—equivalently, $\mathcal{G}_S$ determines a unique product of rational weights reducing $u$ to $v$.
- **Fail-Closed Disconnected Scales:** If two modules independently declare `measure a : Length` and `measure b : Length` with no connecting scale equation, $\dim(a) = \dim(b) = \text{Length}$ holds (both satisfy `'L : Length`), **but** $\text{scale}(a \to b)$ is undefined and `Measure.convert<b> (x: float<a>)` SHALL fail closed (`CCS8053`).
- **No Transcendental or Runtime Scales in `measure` Equations:** Irrational scales (e.g., $\pi / 180$ for degrees-to-radians) and runtime-calibrated scales (`USD/EUR`, `px/in`) SHALL NOT appear in `measure` definitions (`CCS8055`). They are expressed as explicit conversion functions obeying [rounding.md](../spec/rounding.md) or explicit runtime factors (`float<USD/EUR>`).

#### 3.3.4 Torsion Segregation (Geometric Algebra `parity`)
Per [grade-discipline.md §2](../spec/grade-discipline.md), `parity` obeys $\text{parity}^2 \equiv 1$ ($\mathbb{Z}_2$). Because mixing $\mathbb{Z}_2$ torsion with integer-exponent root extraction breaks uniqueness (`'p^2 = 1` admits both `'p = 1` and `'p = parity`):
- Torsion generators SHALL belong to a dedicated torsion sub-sort (compiler-supplied by algebra declarations, not user-declared via `dimension`/`measure`).
- `grade-discipline.md §2.1`'s `[<Measure>] type parity` syntax is superseded by the compiler-supplied torsion generator `parity` and `type Multivector<'A, measure 'P>` (where `'P` is restricted to the torsion sub-sort).
- Non-unit integer powers (`'p^k` for $|k| \neq 1$) and root extraction (`sqrt`) SHALL NOT apply to torsion generators; parity unification operates strictly over linear mod-2 equations in `QF_LIA` / `GF(2)`.

---

### 3.4 Type Checking, Constraint Solving, Generalization, and Closed-Set Interaction

#### 3.4.1 Equational Unification in `QF_LIA`
Constraint solving in [inference-constraint-solving.md](../spec/inference-constraint-solving.md) is extended with two coupled `QF_LIA` equation systems:
1. **Measure equalities:** $u_1 = u_2$ in $\mathcal{M}$ (exact identity; scale equations are **never** applied during unification, so `float<km>` $\neq$ `float<m>`).
2. **Dimension equalities:** $\dim(u) = D$ and $D_1 = D_2$ in $\mathcal{D}$.

Because $\dim$ is a linear map on integer exponent vectors ($\mathbb{Z}^{|\mathcal{M}|} \to \mathbb{Z}^{|\mathcal{D}|}$), both constraint sets solve cleanly via Hermite Normal Form (HNF) over $\mathbb{Z}$ inside `QF_LIA`.

#### 3.4.2 Preservation of Solver Separation
Per [grade-discipline.md §4.1](../spec/grade-discipline.md#41-two-solver-calls), the group family (`QF_LIA`), lattice family (`QF_BV`), and enumeration sorts (`QF_UF`) SHALL remain independent solver calls.
- Tier-1 (`QF_LIA`) settles measure unification, dimension constraints $\dim('U) = D$, and computes the exact rational constant $r = \text{scale}(u \to v)$ at each `Measure.convert` site.
- Only that settled concrete rational constant $r$ flows one-way into Tier-2 range propagation, width inference, and numeric selection. No joint `QF_LIA + QF_BV` query is ever issued.

#### 3.4.3 Constrained Generalization
Generalization preserves dimension bounds on generalized measure variables:
- If `'U` is free, generalizable, and constrained by $\dim('U) = D$ (where $D$ is closed or itself generalized as `'D`), the generalized scheme retains `<measure 'U : D>` (or `<dimension 'D, measure 'U : 'D>`).
- Scheme equivalence continues to follow HNF equivalence over both measure and dimension variables, respecting lexical environment sharing and mutable-storage invariants ([inference-constraint-solving.md](../spec/inference-constraint-solving.md)).

#### 3.4.4 Interaction with Closed-Set Type Constraints (`match 'T with`)
Per [closed-set-type-constraints.md §1.3](../spec/closed-set-type-constraints.md#1-scope-and-architectural-boundary):
- Measures and dimensions are Tier-1 **dimensional identity components**, so `float<m>` and `float<km>` remain distinct nominal types admissible in closed-set constraints and `match 'T with` arms.
- Conversely, Baker-selected physical widths/representations and Phase-2 internal scale-centering choices (§3.7.4) are Tier-2 PHG coeffects that survive through saturation and lowering (and are inherited without widening or erasure inside every specialized arm), but are settled after Tier-1 type checking and SHALL NOT be branched on as `match 'T with` discriminants (`CCS8503`).

---

### 3.5 Explicit Conversion Semantics (`Measure.convert`)

Clef provides one intrinsic conversion primitive (registered in `Clef.Core` via `[<ClefIntrinsic(...)>]`) for exact scale-related measures:

```clef
val Measure.convert<dimension 'D, measure 'U : 'D, measure 'V : 'D> :
    float<'U> -> float<'V>
    // (and integer overload when scale('U -> 'V) is an exact positive integer)
```

Normative requirements for `Measure.convert<'V> x` (where `x : N<'U>`):
1. **Dimension Check:** CCS SHALL prove $\dim('U) = \dim('V)$ (else `CCS8040`).
2. **Scale Resolution:** At monomorphic instantiation (or saturation), CCS SHALL resolve $r = \text{scale}('U \to 'V) \in \mathbb{Q}_{>0}$ from $\mathcal{G}_S$. If `'U` and `'V` are in disconnected scale components, CCS SHALL emit `CCS8053`.
3. **Zero-Cost Identity Elision:** If $r = 1$ (e.g., `mm/ms` $\to$ `m/s`, `N * m` $\to$ `J`, or round-trip `km` $\to$ `m` $\to$ `km`), Baker SHALL elide the conversion node on the PHG (identity transfer) so Alex witnesses zero arithmetic operations in portable MLIR and Composer's backend emits zero instructions.
4. **Integer Exactness:** For `int<'U> -> int<'V>`, conversion SHALL be permitted without explicit rounding only when $r \in \mathbb{Z}_{>0}$ (e.g., `int<km> -> int<m>` multiplies by exact `1000`, scaling range `[lo, hi]` to `[1000*lo, 1000*hi]`). Non-integer rational scales on `int` (e.g., `int<m> -> int<km>`) SHALL be rejected (`CCS8054`), directing the user to explicit integer division or `float` conversion.
5. **Exact Power-of-2 Zero-ULP Guarantee:** When $r = 2^k$ ($k \in \mathbb{Z}$), conversion of binary floating-point, posit, or binary fixed-point values within the representation's normal range SHALL be recorded in the PHG as **exact (0 ULP error)** under [rounding.md](../spec/rounding.md).
6. **Range Propagation:** Scaling `x` with range $[a, b]$ by exact positive rational $r$ produces range $[r \cdot a, r \cdot b]$ for downstream [Width Inference](../spec/width-inference.md) and [Numeric Selection](../spec/numeric-selection.md).

---

### 3.6 Higher Quantity Types (`Speed`, `Velocity`, `Torque`, `Point`)

Higher physical and mathematical quantities are **not** new measure sorts; they compose Layer 2 measures with Clef's existing type system, RFC 0008 `: struct` traits, RFC 0006 `invariant` predicates, and [grade-discipline.md](../spec/grade-discipline.md):

1. **Scalar vs. Vector vs. Bivector (Geometric Algebra):**
   - `SpeedScalar<'V>` (`'V : Speed`) is a grade-0 scalar (`type SpeedScalar<measure 'V : Speed> : struct = { Value: float<'V> } invariant (Value >= 0.0)`).
   - `Velocity<'V>` (`'V : Speed`) is a grade-1 vector (`Vector3<'V>` or grade-1 `Multivector`).
   - `Work / Energy` ($r \cdot F$, grade-0 scalar) and `Torque` ($r \wedge F$, grade-2 bivector) share `dimension Energy = Force * Length`, yet are automatically disjoint in Clef because their **blade support** ($\beta$, `QF_BV`) differs.
2. **Affine Point vs. Delta Types:**
   - Non-linear/offset quantities (`Position` vs. `Displacement`, `Timestamp` vs. `Duration`, `Temperature` in `°C`/`K` vs. `TemperatureDelta`) are modeled as standard generic `: struct` types parameterized by a measure:
     ```clef
     type Point<measure 'L : Length> : struct = { Coords: Vector3<'L> }
     type Displacement<measure 'L : Length> : struct = { Delta: Vector3<'L> }
     // Point - Point -> Displacement; Point + Displacement -> Point; Point + Point -> type error
     ```
3. **Angular & Distinct Scalar Kinds:**
   - `Angle` is a first-class base `dimension` (`measure rad : Angle`), preventing silent addition of radians to raw `float<1>`. Degree conversion (`deg -> rad`) is an explicit function applying $\pi / 180$ under [rounding.md](../spec/rounding.md).
   - Distinct same-dimension, same-grade scalar quantities (e.g., `Altitude` vs. `Radius`) use zero-cost single-field `: struct` records parameterized by `<measure 'L : Length>`.

---

### 3.7 PHG Retention, Baker Optimizations, and BAREWire Reconciliation

Because Clef retains dimensions, measures, and scale graphs on the PHG past type checking, Baker and BAREWire realize five concrete optimizations/verifications while respecting [conformance.md §6](../spec/conformance.md):

#### 3.7.1 Conversion Fusion and Quire Linearity Hoisting *(v1 Core)*
- **Fusion:** Adjacent `Measure.convert` nodes compose by multiplying exact rationals ($r_1 \cdot r_2$); when $r_1 \cdot r_2 = 1$, both nodes are eliminated.
- **Quire Hoisting:** Inside a dot product or geometric product targeted by the quire nanopass ([numeric-selection.md §10.2](../spec/numeric-selection.md)), Baker SHALL hoist uniform operand scale factors out of the sum ($\sum (r \cdot a_i) \cdot b_i = r \cdot \sum a_i \cdot b_i$), reducing $N$ per-element multiplications to one post-quire scaling step and eliminating intermediate rounding error.

#### 3.7.2 Heterogeneous BAREWire Boundary Reconciliation *(v1 Core)*
At BAREWire boundaries between heterogeneous sections (e.g., MCU `int<adc_tick>` $\to$ CPU `float<m/s>` $\to$ FPGA `float<mm/ms>` lowered to fixed-point $\to$ GPU `float<m>`):
- CCS SHALL verify both layout compatibility and dimensional equality ($\dim(u_{\text{src}}) = \dim(u_{\text{dst}})$) on both sides of the contract ([ntu-dimensional-architecture.md §7.3](../spec/ntu-dimensional-architecture.md)).
- When $\text{scale}(u_{\text{src}} \to u_{\text{dst}}) = 1$ (e.g., `mm/ms` $\leftrightarrow$ `m/s`), the boundary transfer incurs zero scaling overhead; when $r \neq 1$, the boundary descriptor records the exact rational factor and its range-coverage obligation.

#### 3.7.3 Dependency-Tracked Proof Retraction *(v1 Core)*
Per [units-of-measure.md](../spec/units-of-measure.md), every numerical range certificate, width selection, and BAREWire boundary proof records its upstream `dimension`, `measure`, and `scale` premises as PHG dependencies. Editing a measure's scale or changing a boundary unit automatically retracts dependent certificates until re-verified.

#### 3.7.4 Automatic Internal Scale Centering & Parametricity Certificates *(Phase 2 — Opt-In Policy)*
Posits achieve maximal precision near magnitude `1.0` ([terms-and-definitions.md](../spec/terms-and-definitions.md)), and CIRCT/FPGA fixed-point paths pay flip-flops for leading zero/sign bits. Likewise, by Kennedy's relational parametricity theorem, any closed function polymorphic over an unconstrained dimension or measure (`forall (measure 'U). float<'U> -> float<'U>`) is guaranteed to be scale-invariant ($f(k \cdot x) = k \cdot f(x)$ up to rounding).
- **Phase-2 Opt-In Gate:** To preserve predictable register inspection and avoid delaying v1 delivery, automatic working-scale centering ($2^k$ or exact scale unit such as `nm` for interior subgraphs with range far from `1.0`) and Buckingham-$\Pi$ preconditioning are gated behind an explicit `.fidproj` numeric optimization policy in Phase 2. When enabled, Baker SHALL rescale only once at subgraph boundaries with proven coverage/error bounds under [numeric-selection.md §10](../spec/numeric-selection.md) and retain source measure metadata in debug info.

---

### 3.8 Summary of Diagnostics

Existing codes in [error-handling.md](../spec/error-handling.md) (`CCS8040`–`CCS8050` for Units of Measure, `CCS0040` from RFC 0008) are preserved without reassignment. New exact-scale diagnostics occupy the unallocated `CCS8051`–`CCS8055` range inside the `CCS8000`–`CCS8099` block:

| Code | Name | Condition |
|---|---|---|
| `CCS0040` *(existing, RFC 0008)* | `RemovedAttribute` | `[<Measure>]` applied; cites replacement `measure Name` or `<measure 'U>` |
| `CCS8040` *(existing)* | `MeasureMismatch` | Measure or dimension mismatch (including unifying `float<km/m>` directly with `float<1>` or `float<m>` with `float<s>`) |
| `CCS8045` *(existing)* | `MeasureSortMismatch` | Sort mismatch (`Dimension` used where `Measure` expected, `Type` used as `Measure`, or `Measure` used as `Type`) |
| `CCS8051` *(new)* | `MeasureScaleDimensionMismatch` | Measure scale definition right-hand side does not match the declared dimension (`measure bad : Time = 1000 * m`) |
| `CCS8052` *(new)* | `InconsistentScaleCycle` | Inconsistent scale cycle in $\mathcal{G}_S$ (product of rational scales around cycle $\neq 1$) |
| `CCS8053` *(new)* | `DisconnectedMeasureScale` | `Measure.convert` between measures of the same dimension with no connected rational scale path |
| `CCS8054` *(new)* | `NonIntegerMeasureConversion` | Non-integer rational `Measure.convert` applied to `int<'U>` without explicit rounding or `float` conversion |
| `CCS8055` *(new)* | `NonRationalMeasureScale` | Transcendental, floating-point, or non-positive scale factor in a `measure` equation |

---

### 3.9 Value, Market Fit, and Competitor Comparison

**Verdict: High-Value Core Differentiator (v1 Core + Phase-2 Opt-In Scale Centering).**
Aerospace/GNC (DO-178C), robotics, medical/industrial instrumentation (IEC 62304), MCU/FPGA control loops, and scientific simulation routinely build custom wrapper libraries or external analyzers to prevent unit-scaling bugs. Unlike F# (units erased at compile time, no dimension polymorphism or scale graph), C++20 `mp-units` (heavy template diagnostics, fixed representation choice), or Rust `uom` (forces every length into one canonical runtime storage unit such as `f64` meters, immediately scaling `5.0 nm` to `5e-9`), Clef preserves exact scale units into range analysis and hardware numeric selection:

```clef
dimension Length
dimension Time
dimension Speed = Length / Time

measure m  : Length
measure km : Length = 1000 * m
measure nm : Length = 10^-9 * m
measure s  : Time
measure hr : Time   = 3600 * s

// Accepts ANY Length & Time units; rejects kg or mismatched length units statically:
let travelTime<measure 'L : Length, measure 'T : Time>
    (dist: float<'L>) (speed: float<'L / 'T>) : float<'T> =
    dist / speed

// Compiler-verified exact rational conversion (5/18 checked by CCS; zero instructions on mm/ms -> m/s);
// range [lo, hi] scales cleanly into width/posit/FPGA selection:
let stoppingMargin (speed: float<km/hr>) (reaction: float<s>) (clearance: float<m>) : float<m> =
    let v_ms = Measure.convert<m/s> speed
    clearance - (v_ms * reaction)

// Nanometer values remain in nm (range [1, 1000] -> tight posit or 10-bit FPGA fixed-point):
let gap : float<nm> = 5.0<nm>
```

---

## 4. Drawbacks

1. **Contextual Parsing Branches in `ClefParser.clef`:** Keeping `dimension` and `measure` contextual (preserving the frozen 48 `ident-keyword` table) requires targeted LL(2) lookahead branches at declaration head position and inside `<...>` parameter headers, each requiring ProofKernel contracts and negative tests so ordinary identifiers remain unbroken.
2. **Two-Tier Conceptual Surface:** Authors who only want simple single-unit tagging (`m`, `s`) must learn the distinction between `dimension` and `measure`—mitigated by standalone `measure pixel` shorthand (implicit private base dimension).
3. **Parameter List Width:** `<dimension 'D, measure 'U : 'D>` is wider than `<'u>`, though dramatically cleaner than `<[<Measure>] 'U>` and inferred automatically on most function definitions.
4. **Rational-Only Scale Boundary:** Authors wanting `measure deg : Angle = (pi / 180) * rad` or `measure C : Temp = K - 273.15` will hit deliberate rejections (`CCS8055`) and must use explicit conversion functions or affine `: struct` types. This is mathematically necessary to preserve exactness and group laws, requiring clear diagnostics and documentation.
5. **Implementation Scope:** Spans `Clef.Arena` (`ClefParser.clef`), `Clef.Compiler.Service` (two-tier `QF_LIA` HNF unifier + scale graph $\mathcal{G}_S$), `Fidelity.PHG` (scale/dimension metadata), Baker (`Measure.convert` fusion, identity elision, quire hoisting), and `BAREWire`.

---

## 5. Alternatives

| Alternative | Why Not Chosen |
|---|---|
| **Keep `[<Measure>] type m`** | Leaves the sole CLR-era attribute anomaly after RFC 0008, hides sort separation (`Measure` vs `Type`), and cannot express dimensions inhabited by multiple units or exact scale relations. |
| **Hard keywords `dimension` and `measure`** | Violates RFC 0008's frozen 48-keyword discipline ([lexical-analysis.md](../spec/lexical-analysis.md)) and breaks ordinary local identifiers named `measure` (common in audio/UI/physics code). Contextual recognition in declaration and `<...>` sort positions gives identical surface syntax with zero identifier collisions. |
| **Short keyword `dim` (`dim Length`, `<dim 'U>`)** | `dim` is heavily used as a local variable name in math/geometry code and carries BASIC (`Dim x As ...`) baggage. |
| **Rational ($\mathbb{Q}$) Exponents Instead of Integer ($\mathbb{Z}$)** | Allows `m^(1/2)`, but makes `sqrt` total on every dimension—silently turning real unit bugs (`sqrt(1.0<m>)`) into valid code with fractional dimensions. Better left to an opt-in future RFC if concrete domains require it. |
| **Implicit Scale Conversions (`1.0<km> + 500.0<m>`)** | Silently inserts runtime multiplications and rounding, violating Clef's zero-hidden-cost, explicit-rounding, and transparent range-provenance principles. |
| **Built-in Quantity-Kind DAG (C++ `mp-units` style)** | Introduces a subtyping-like lattice (`width < length`, `torque` vs `energy`) into type unification. [ntu-dimensional-architecture.md §7.2](../spec/ntu-dimensional-architecture.md) forbids subtyping on dimensional identity, and Clef's [grade-discipline.md](../spec/grade-discipline.md) already separates `Velocity` vs `Speed` and `Torque` vs `Energy` orthogonally. |

---

## 6. Impact and Migration

### 6.1 Specification & Formal Verification Impact
- **Normative spec amendments:** Update `units-of-measure.md`, `lexical-analysis.md`, `basic-grammar-elements.md`, `special-attributes-and-types.md` (removing `[<Measure>]` and updating the RFC 0009 placeholder note to RFC 0011), `type-definitions.md`, `namespace-and-module-signatures.md`, `ntu-types.md`, `ntu-dimensional-architecture.md`, `grade-discipline.md`, `closed-set-type-constraints.md`, `inference-constraint-solving.md`, `numeric-selection.md`, `rounding.md`, `error-handling.md`, and `terms-and-definitions.md`.
- **Proof & Gate Discipline:** Attach inline zero-cost `require`/`ensure`/`invariant`/`decreases`/`prove` contracts directly to the CCS two-tier HNF unifier and scale-graph cycle/path solver; keep `build.ps1 ci` and `extraction-drift-gate` green with zero axioms.

### 6.2 Toolchain Impact
Following [backend-lowering-architecture.md §7.11](../spec/backend-lowering-architecture.md) and [program-hypergraph.md §3.1 & §5](../spec/program-hypergraph.md):
- **`CCS` (`Clef.Arena` + `Clef.Compiler.Service`):** Parse contextual `dimension`/`measure` declarations, inline signature elements, `<dimension 'D>` / `<measure 'U : D>` headers, and exact rational scale expressions (`ClefParser.clef`); emit `CCS0040 [RemovedAttribute]` for `[<Measure>]`; run the two-tier `QF_LIA` HNF unifier, scale graph $\mathcal{G}_S$ coherence/path resolution, and `CCS8051`–`CCS8055` diagnostics; verify BAREWire dimensional compatibility across sections.
- **`Baker` (CCS/Baker Saturation & Elaboration Nanopasses):** Saturate settled scale ratios and scaled range intervals onto PHG nodes; perform `Measure.convert` fusion, $r = 1$ identity elision, $2^k$ exact-shift tagging, and quire linearity hoisting in v1 (plus Phase-2 opt-in internal scale centering); settle BAREWire boundary transfer obligations.
- **`Fidelity.PHG` (`PHG001`–`PHG003`):** Pure immutable data schema and field readers only — expose published `Dimension`/`Measure`/settled-scale metadata columns with zero compiler references, zero I/O, and zero semantic computation on read.
- **`Alex` (`ALEX001`–`ALEX003`):** Strictly passive — navigates one published `Fidelity.PHG` revision via the Huet zipper and witnesses Baker's settled scalar/vector operations, widths, and hoisted scale ops into admitted portable MLIR (`arith`, `math`, `func`, `memref`) without consulting $\mathcal{G}_S$, querying hyperedges, or emitting target-specific ops.
- **`Composer` (Orchestrator & Target-Committing Backends):** Drives the pipeline and mechanically realizes the admitted portable MLIR (including exact $2^k$ scales, fixed-point/posit carriers, and quires — or capability-gated software quires on JSIR) across LLVM (`LLVMCodeGenLevelNone` + direct LLD), CIRCT, MLIR-AIE, and JSIR without opaque backend optimization or C drivers.
- **`BAREWire` & `Clef.Core` / `Clef.SI`:** BAREWire carries inter-section dimensional/scale descriptors verified by CCS/Baker; `Clef.SI` ships canonical SI `dimension` and `measure` definitions (`m`, `kg`, `s`, `A`, `K`, `mol`, `cd`, `rad`, `bit`) rooted in one connected scale graph.

### 6.3 Compatibility & Migration Path
- **Hard Cutover on `[<Measure>]` (aligned with RFC 0008):** Upon acceptance, `[<Measure>]` emits `CCS0040 [RemovedAttribute]` with mechanical rewrite guidance:
  - `[<Measure>] type m` $\longrightarrow$ `measure m`
  - `[<Measure>] type N = kg * m / s^2` $\longrightarrow$ `measure N = kg * m / s^2`
  - `<[<Measure>] 'U>` $\longrightarrow$ `<measure 'U>`
- **Preview Gate:** Deliver the new `dimension` and exact rational scale graph features behind `--preview:dimension-measure` ([change-process-management.md §4.4](../spec/change-process-management.md)).

---

## 7. Unresolved Questions

1. **Parameter constraint shorthand:** Should `<measure 'U : Length>` also allow omitting `measure` (`<'U : Length>`) when `Length` unambiguously resolves to a `dimension` in scope, or require explicit `<measure 'U : Length>` for visual clarity alongside `'T : grade S` and `'T : (A | B)`?
2. **Standalone `measure` default:** Confirm whether `measure pixel` (without `: D`) implicitly introduces a private canonical base dimension, or whether every `measure` should explicitly name a `dimension`.
3. **Cross-module scale bridges:** Should a third module be allowed to supply a retroactive scale bridge (e.g., `scale ft = 3048 / 10000 * m`) connecting two independently declared measures of `Length`, or must scales always be declared at the measure's definition site to preserve coherence under separate compilation?
4. **Alternate base systems (CGS / Natural units):** Confirm that module-scoped measure bindings (e.g. `Clef.Physics.Natural`) suffice without special compiler support, keeping SI as the canonical default scale graph.
