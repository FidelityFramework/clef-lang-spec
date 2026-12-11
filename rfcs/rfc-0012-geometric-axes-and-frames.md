# RFC 0012: Geometric Basis Axes, Dimensional Clifford Algebras, and Zero-FLOP Coordinate Frames

- **RFC:** 0012
- **Status:** Draft (per [Change Process and Specification Management](../spec/change-process-management.md) §5.1)
- **Track:** RFC (Language & Specification Amendment)
- **Implementation Series:** **2 of 4** — Dimensional & Axis Extension Series (ordered by implementation prerequisite and likelihood of success):
  1. **[RFC 0011](./rfc-0011-dimension-and-measure.md)**: First-Class `dimension` and `measure` Declarations with Exact Scale Algebra *(Prerequisite)*
  2. **RFC 0012** *(this document)*: Geometric Basis Axes, Dimensional Clifford Algebras, and Zero-FLOP Coordinate Frames *(High likelihood, Low–Medium cost — depends on RFC 0011)*
  3. **[RFC 0013](./rfc-0013-static-basis-symmetry-and-sparsity-packing.md)**: Static-Basis Tensor Symmetry and `QF_BV` Sparsity Packing *(High likelihood — depends on RFC 0011 & RFC 0012)*
  4. **[RFC 0014](./rfc-0014-signal-and-named-tensor-axes.md)**: Signal Axes, Named Tensor Axes, and Target-Optimal Hardware Layout *(Highest risk — depends on RFC 0011 & coordinates `basis`/`axis` split with RFC 0012)*
- **Prerequisites:** [RFC 0011](./rfc-0011-dimension-and-measure.md), [Grade Discipline](../spec/grade-discipline.md)
- **Affected Specification Chapters:** `grade-discipline.md`, `units-of-measure.md`, `lexical-analysis.md`, `namespace-and-module-signatures.md`, `rounding.md`, `ntu-dimensional-architecture.md`, `closed-set-type-constraints.md`, `error-handling.md`
- **Affected Formal Theories / Verification:** Inline Clef contracts (`require`/`ensure`/`invariant`/`decreases`/`prove`) in CCS/Baker; optional Rocq extensions in `ClefSpec.Semantics.GradeDiscipline`, `ClefSpec.Parsing.*`, `ClefSpec.Arena.ClefArenaPlan`, `ClefSpec.Phg.PhgInvariants`
- **Compatibility:** Strictly additive. Zero additions to the frozen 48 `ident-keyword` table; compilation units declaring no `basis`, `frame`, or dimensioned `algebra` are unaffected.

---

## 1. Summary

This RFC introduces first-class contextual geometric **`basis`** declarations carrying an optional physical dimension ([RFC 0011](./rfc-0011-dimension-and-measure.md)) and metric signature (`+`, `-`, `0`), ordered orthogonal coordinate **`frame`** declarations, and **`Transform<'From -> 'To>`** groupoid types. It enables dimensionally homogeneous Projective Geometric Algebra (`Cl(3,0,1)`) and Spacetime Algebra (`Cl(1,3,0)`), static orientation and handedness checking across coordinate frames (`NED`, `ENU`, `Body`), and zero-FLOP, zero-ULP frame reorientation lowered by Baker to component shuffles and sign-bit flips—while keeping Clef's `QF_LIA`, `QF_BV`, and `QF_UF` solver families strictly separate and reserving `axis` cleanly for discrete/sampled indexing coordinates in [RFC 0014](./rfc-0014-signal-and-named-tensor-axes.md).

---

## 2. Motivation

1. **Anonymous GA basis indices break dimensional homogeneity:** [grade-discipline.md §3.1](../spec/grade-discipline.md#31-basis-indexing) indexes Clifford basis blades by subsets of $\{1..n\}$ without per-generator physical dimensions. In PGA (`Cl(3,0,1)`), a rigid motor $M = R + e_0 T$ sums a dimensionless rotor $R$ with a translation part $e_0 T$; without assigning `1 / Length` to the degenerate null basis $e_0$, unit checking rejects valid motors or forces erasing length units from rigid-body kinematics.
2. **Coordinate-frame bugs are invisible to unit checkers:** `Vector<m/s>` in `NED` (North-East-Down), `ENU` (East-North-Up), and `Body` (Forward-Right-Down) share the exact same type and measure. Swapping frames silently corrupts navigation, robotics, defense simulation, and rendering math.
3. **Axis-aligned frame conversions waste FLOPs and lose exactness:** Converting `ENU` $\leftrightarrow$ `NED` via a $3\times 3$ matrix multiply executes 9 multiplies and 6 adds and forces rounding obligations when the mathematical map is a pure signed permutation $(x, y, z) \mapsto (y, x, -z)$ with exact 0 ULP error.
4. **Foundation for static-basis tensor packing:** Establishing finite static-cardinality `frame`/`basis` spaces directly unlocks [RFC 0013](./rfc-0013-static-basis-symmetry-and-sparsity-packing.md) (`QF_BV` symmetric/diagonal packing for small physics and EKF tensors) with zero dependency on general runtime-extent named tensors ([RFC 0014](./rfc-0014-signal-and-named-tensor-axes.md)).

---

## 3. Detailed Design

### 3.1 Lexical and Surface Grammar (Frozen Keyword Discipline)

Following [lexical-analysis.md](../spec/lexical-analysis.md) (RFC 0008 frozen 48-keyword discipline), **`basis`** and **`frame`** are introduced as **contextual declaration and parameter-sort keywords**—never added to `ident-keyword`:
1. At module, `algebra`, and `signature ... end` declaration head position (`basis ...`, `frame ...`), LL(2)-unambiguous in `ClefParser.clef`.
2. Inside generic parameter lists `<...>` (`frame 'F`, `basis 'B`), LL(2)-unambiguous because a `TK_TYPAR` immediately follows.
3. Outside those positions, `basis` and `frame` remain ordinary identifiers (preserving local variables named `frame` in graphics/video/stack code!).

```fsgrammar
basis-defn :=
    'basis' access~opt ident-list basis-dim-annot~opt basis-metric~opt

basis-dim-annot :=
    ':' dimension-expr

basis-metric :=
    '(' '+' ')'                                       -- positive square: e^2 = +1
    '(' '-' ')'                                       -- negative square: e^2 = -1
    '(' '0' ')'                                       -- degenerate / null square: e^2 = 0

frame-defn :=
    'frame' access~opt ident '=' '(' signed-basis-list ')'

signed-basis :=
    '+'~opt long-ident
    '-' long-ident

typar-defn :=
    ...
    'basis' typar                                     -- sort Basis (nominal QF_UF)
    'frame' typar                                     -- sort Frame (nominal QF_UF)
```

*(Note: Declarations accept `///` doc comments and RFC 0008 `/// @tag:` directives such as `@group:`, `@deprecated:`, `@experimental:`. Using `basis` here cleanly separates signed, metric geometric directions from discrete/sampled array & signal `axis` declarations in [RFC 0014](./rfc-0014-signal-and-named-tensor-axes.md); see §5 Alternatives for comparison with a single unified `axis` keyword.)*

**Examples:**
```clef
// 1. Coordinate-frame basis directions & frames
basis North, East, Up : Length (+)
frame ENU = (East, North, Up)
frame NED = (North, East, -Up)

basis Forward, Right, Down : Length (+)
frame Body = (Forward, Right, Down)

// 2. Dimensional PGA Cl(3,0,1): dimensionless spatial unit directions + inverse-length ideal basis
algebra PGA =
    basis e1, e2, e3 : 1 (+)
    basis e0         : 1 / Length (0)

// 3. Spacetime Algebra Cl(1,3,0)
algebra STA =
    basis t          : Time (+)
    basis sx, sy, sz : Length (-)
```

#### Inline Module Signatures (`signature ... end`)
Following [namespace-and-module-signatures.md](../spec/namespace-and-module-signatures.md) (inline `signature ... end` immediately before `module`, with RFC 0008 module traits), extend `module-signature-element`:

```fsgrammar
module-signature-element :=
    ...
    basis-defn                                        -- exposes basis identity (and optional dim/metric)
    'frame' ident                                     -- abstract frame (basis hidden; Transform<'A -> 'B> allowed)
    frame-defn                                        -- transparent frame (enables cross-module Frame.reorient)
```

```clef
signature
    basis North, East, Up : Length (+)
    frame ENU = (East, North, Up)                     // transparent: clients can zero-FLOP reorient
    frame Body                                        // abstract: clients must use explicit Transform
    val bodyToEnu : Transform<Body -> ENU>
end
module Navigation : requireQualifiedAccess =
    basis North, East, Up : Length (+)
    frame ENU = (East, North, Up)
    basis Forward, Right, Down : Length (+)
    frame Body = (Forward, Right, Down)
    let bodyToEnu : Transform<Body -> ENU> = ...
```

---

### 3.2 Dimensioned Clifford Algebra Semantics

For an algebra declaring ordered basis generators $b_1, \dots, b_n$ with metric squares $s_k \in \{+1, -1, 0\}$ (required on every `algebra` generator, else `CCS8545`) and dimensions $d_k \in \mathcal{D}$ (defaulting to dimensionless `1` if omitted):

1. **Derived Blade Dimension:** Each basis blade $e_A$ ($A \subseteq \{1..n\}$) has intrinsic dimension:
   $$\dim(e_A) = \prod_{k \in A} d_k$$
2. **Multivector Component Consistency:** For a multivector `x` with overall measure `'U` and settled blade support $\beta(x) \subseteq 2^{\{1..n\}}$, the effective dimension of blade component $A \in \beta(x)$ is $\dim('U) \cdot \dim(e_A)$.
   - **Addition (`a + b`):** For every blade $A \in \beta(a) \cap \beta(b)$, the effective measures of $a_A$ and $b_A$ SHALL unify in `QF_LIA` (`CCS8544` / `CCS8040`).
   - **Geometric / Outer / Inner Product (`*`, `^`, `.|`):** Multiplying $a_A e_A$ and $b_B e_B$ produces blade $e_{A \oplus B}$ with coefficient measure `'Ua * 'Ub` multiplied by the metric-contraction factor $\prod_{k \in A \cap B} d_k^2$ (for generators where $s_k \neq 0$; pairs with $s_k = 0$ in $A \cap B$ are annihilated per [grade-discipline.md §3.1](../spec/grade-discipline.md#31-basis-indexing)).
3. **Homogeneous PGA Motors by Construction:** With `e1, e2, e3 : 1 (+)` and `e0 : 1 / Length (0)`:
   - A Euclidean rotor $R = c + s \, e_{12}$ has $\dim = 1$ on every blade.
   - A translator $T = 1 + \frac{1}{2} d \, e_{01}$ (where $d : \text{float}\langle\text{m}\rangle$) has $\dim(d \cdot e_{01}) = L \cdot L^{-1} = 1$, so $R + e_0 T$ is strictly homogeneous.
   - A point $P = e_{123} + x e_{032} + y e_{013} + z e_{021}$ (with $x, y, z : \text{float}\langle\text{m}\rangle$) preserves meters across sandwich transforms $M P \tilde{M}$.
4. **Strict Solver Separation ([grade-discipline.md §4.1](../spec/grade-discipline.md#41-two-solver-calls)):** Blade support $\beta$ is computed solely in `QF_BV`. Once $\beta$ is settled on the PHG, per-blade dimensional equations discharge in an independent `QF_LIA` query. Basis/algebra identity discharges in `QF_UF`. No combined multi-theory query is ever issued.

---

### 3.3 Coordinate Frames, Signed Permutations, and `Frame.reorient`

A `frame F = (σ_1 b_1, ..., σ_k b_k)` defines an ordered orthogonal basis of $k$ distinct `basis` generators ($b_i \neq b_j$ for $i \neq j$, else `CCS8541`) with signs $\sigma_i \in \{+1, -1\}$.

1. **Nominal Frame Identity (`QF_UF`):** Every `frame` declaration introduces a distinct nominal frame identity (`ENU ≠ NED ≠ Body`). Distinct modules declaring identically named `basis` or `frame` items never unify unless explicitly imported/aliased ([grade-discipline.md §7.8](../spec/grade-discipline.md#7-normative-requirements)). Adding `Vector<ENU, m/s> + Vector<NED, m/s>` fails at compile time (`CCS8540`).
2. **Signed Permutation Relation:** Two transparent frames $F_1, F_2$ are **reorientable** iff they span the exact same underlying set of `basis` declarations (with identical arity $k$). CCS computes statically:
   - The unique signed permutation $P : F_1 \to F_2$, where slot $j$ of $F_2$ reads slot $\pi(j)$ of $F_1$ with sign $\tau_j \in \{+1, -1\}$.
   - The static **orientation determinant** $\det(P) = \operatorname{sgn}(\pi) \prod_{j=1}^k \tau_j \in \{+1, -1\}$:
     - $\det(P) = +1$: **proper rotation** (handedness-preserving; valid for both polar vectors and axial bivectors/pseudovectors).
     - $\det(P) = -1$: **improper reflection** (handedness-reversing; flips sign on axial bivectors/pseudovectors).
3. **Zero-FLOP Lowering (`Frame.reorient` and `Frame.reflect`):**
   ```clef
   // Proper (det(P) = +1) reorientation — rejects improper reflections with CCS8543:
   val Frame.reorient<frame 'To, frame 'From, measure 'U> :
       Vector<'From, 'U> -> Vector<'To, 'U>

   // Explicit reflection (allows det(P) = -1) for polar vectors when handing handedness flips explicitly:
   val Frame.reflect<frame 'To, frame 'From, measure 'U> :
       Vector<'From, 'U> -> Vector<'To, 'U>
   ```
   - If `'From` and `'To` are not reorientable (e.g., `Body` $\to$ `NED`, or either frame is abstract), CCS rejects with `CCS8542`.
   - If `Frame.reorient` is called on frames with $\det(P) = -1$, CCS rejects with `CCS8543`, directing callers to `Frame.reflect` (or axial-aware GA transformation).
   - Baker elaborates `Frame.reorient` / `Frame.reflect` on the PHG strictly into **settled component-permutation and sign-negation operations** (zero multiplications, zero additions, proven **0 ULP rounding error** under [rounding.md](../spec/rounding.md)), which Alex passively witnesses in portable MLIR and Composer's backends mechanically realize per target pathway.
   - Adjacent reorientations fuse in Baker by composing signed permutations ($P_2 \circ P_1$); when $P_2 \circ P_1 = I$, Baker eliminates both nodes on the PHG before publication.
   - **Boundary on Curvilinear Coordinates:** Zero-FLOP reorientation applies strictly to constant orthogonal signed permutations. Polar, spherical, and curved-manifold transforms remain explicit library functions carrying full range and rounding obligations.

---

### 3.4 `Transform<'From -> 'To>` Groupoid Semantics

For general rotations/rigid transforms between frames that are *not* axis-aligned permutations (e.g., `Body` $\leftrightarrow$ `NED`), Clef models frame transforms as a **groupoid** (not an Abelian group):

```clef
type Transform<frame 'From, frame 'To>   // written ergonomically as Transform<'From -> 'To>

val Transform.identity<frame 'F> : Transform<'F -> 'F>
val Transform.inverse<frame 'A, frame 'B> : Transform<'A -> 'B> -> Transform<'B -> 'A>
val Transform.compose<frame 'A, frame 'B, frame 'C> :
    Transform<'B -> 'C> -> Transform<'A -> 'B> -> Transform<'A -> 'C>
val Transform.apply<frame 'A, frame 'B, measure 'U> :
    Transform<'A -> 'B> -> Vector<'A, 'U> -> Vector<'B, 'U>
```

* **Why a groupoid and not an Abelian quotient `'To / 'From`:**
  1. 3D rotations do not commute ($R_1 R_2 \neq R_2 R_1$).
  2. An endomorphism `Transform<NED -> NED>` (e.g., rotating a heading by $90^\circ$ inside `NED`) MUST NOT collapse to scalar `1`.
* **Composition with `Frame.reorient`:** Baker MAY fuse a `Frame.reorient` adjacent to a `Transform.apply` by permuting/negating the transform's columns or rows at zero runtime cost.
* **Interaction with Closed-Set Type Constraints (`match 'T with`):** Per [closed-set-type-constraints.md §1.3](../spec/closed-set-type-constraints.md#1-scope-and-architectural-boundary), `frame` and `algebra` identities are Tier-1 nominal dimensional identity components admissible in closed-set constraints and `match 'T with` arms; Baker's signed-permutation fusion and component width selections are Tier-2 PHG coeffects retained through saturation and lowering (inherited intact by every specialized arm), and SHALL NOT be branched on as `match 'T with` discriminants (`CCS8503`).

---

### 3.5 Summary of Diagnostics

Allocated cleanly in the unallocated `CCS8540`–`CCS8546` block inside `CCS8500`–`CCS8599` ([error-handling.md](../spec/error-handling.md)), avoiding any overlap with `CCS8040`–`CCS8055` (measures) or `CCS8500`–`CCS8535` (closed-set/views/layout):

| Code | Name | Condition |
|---|---|---|
| `CCS8540` | `FrameMismatch` | Frame mismatch (e.g., adding `Vector<ENU, m/s>` and `Vector<NED, m/s>`) |
| `CCS8541` | `DuplicateBasisInDeclaration` | Duplicate `basis` generator in a single `frame` or `algebra` declaration |
| `CCS8542` | `FramesNotReorientable` | `Frame.reorient` / `Frame.reflect` between non-reorientable or abstract frames (`Body` $\to$ `NED`) |
| `CCS8543` | `ImproperFrameReorientation` | Improper (handedness-reversing, $\det(P) = -1$) permutation passed to `Frame.reorient` (use `Frame.reflect` or axial-aware GA transform) |
| `CCS8544` | `BladeDimensionMismatch` | Non-homogeneous blade dimension in a dimensioned multivector addition or assignment |
| `CCS8545` | `MissingBasisMetric` | Metric signature (`(+)`, `(-)`, `(0)`) omitted on a `basis` generator inside an `algebra` declaration |
| `CCS8546` | `BasisSortMismatch` | Non-`basis` or non-`frame` identifier supplied where sort `Basis` or `Frame` is required |

---

### 3.6 Value, Market Fit, and Competitor Comparison

**Verdict: High-ROI Core Differentiator (Low–Medium Compiler Cost).**
Coordinate-frame errors are one of the highest-frequency defect classes in UAV/aerospace GNC, robotics (ROS2/TF2), autonomous vehicles, defense simulation, and XR/game engines (Unreal LH Z-up $\leftrightarrow$ Unity LH Y-up $\leftrightarrow$ glTF RH Y-up). C++/ROS2 TF2 resolves frame strings at runtime (throwing exceptions mid-flight and paying $3\times 3$ multiplies for axis swaps); Rust `euclid`/`nalgebra` phantom tags isolate frames statically but cannot synthesize signed permutations, verify $\det(P) = +1$, or integrate with dimensional PGA motors. Clef resolves both at zero runtime cost:

```clef
basis North, East, Up : Length (+)
frame ENU = (East, North, Up)
frame NED = (North, East, -Up)

basis Forward, Right, Down : Length (+)
frame Body = (Forward, Right, Down)

let updateNav
    (v_enu:     Vector<ENU, m/s>)
    (v_ned:     Vector<NED, m/s>)
    (a_body:    Vector<Body, m/s^2>)
    (bodyToNed: Transform<Body -> NED>)
    (dt:        float<s>) : Vector<NED, m/s> =

    // v_enu - v_ned                    // COMPILE ERROR (CCS8540): frame ENU <> NED
    // Frame.reorient<NED> a_body       // COMPILE ERROR (CCS8542): Body is not axis-reorientable to NED

    // CCS synthesizes signed permutation (Y, X, -Z), proves det(P) = +1 (proper),
    // and Baker lowers to 0 FLOPs / 0 ULP sign-bit flip:
    let v_gps_ned = Frame.reorient<NED> v_enu

    // Groupoid Transform enforces Body -> NED statically; m/s^2 * s = m/s checked in QF_LIA:
    let a_ned = Transform.apply bodyToNed a_body
    v_ned + (a_ned * dt) + 0.1 * (v_gps_ned - v_ned)
```

---

## 4. Drawbacks

1. **Two Contextual Declaration Keywords (`basis` and `frame`):** Adds LL(2) declaration/sort parsing branches in `ClefParser.clef`, though keeping both contextual preserves the frozen 48 `ident-keyword` table and avoids breaking local variables named `frame` or `basis`.
2. **Axial vs. Polar Vector Subtlety:** Under improper reflections ($\det(P) = -1$), polar vectors (`Velocity`) transform by $P$ while axial bivectors (`Torque`, `AngularVelocity`) transform by $\det(P) \cdot P$. Separating `Frame.reorient` ($\det = +1$ only) from `Frame.reflect` ($\det = -1$ opt-in) and representing axial quantities as grade-2 multivectors prevents silent sign inversions.
3. **PGA Basis Convention Split:** Some literature assigns `Length` to spatial basis vectors $e_1, e_2, e_3$ and `1` to $e_0$; this RFC recommends dimensionless spatial unit directions and `e0 : 1/Length (0)` because it makes rotors dimensionless and motors homogeneous, though both remain expressible by users.

---

## 5. Alternatives

| Alternative | Why Not Chosen |
|---|---|
| **Single unified keyword `axis` (shared with [RFC 0014](./rfc-0014-signal-and-named-tensor-axes.md))** | Conflates signed, metric vector-space basis directions (where `-Up`, `(+)`, and $\det(P)$ are meaningful) with discrete/sampled array axes like `Batch` or `Channel` (where negation and Clifford metric signatures are nonsensical). Splitting `basis` (RFC 0012/0013) from `axis` (RFC 0014) eliminates invalid `frame F = (Batch, Channel)` by sort discipline and gives [RFC 0013](./rfc-0013-static-basis-symmetry-and-sparsity-packing.md) an exact natural boundary without an arbitrary size threshold. *(An optional spatial `basis`-to-`axis` projection is provided in RFC 0014 for volumetric fields.)* |
| **Phantom `: struct` Marker Types (`type ENU : struct = { ... }`, `Vector<ENU, m>`)** | Already expressible today for frame isolation, but provides **no** compile-time signed permutation synthesis, **no** handedness determinant $\det(P)$, **no** zero-FLOP `Frame.reorient`, and **no** dimensional PGA basis integration. |
| **Full Matrix / Curvilinear Frame Conversions in Core** | Pulls floating-point rounding and runtime linear algebra into the type checker; keeping `Frame.reorient` strictly for constant orthogonal signed permutations preserves exact 0-ULP lowering and zero runtime cost while leaving runtime rotation math in standard libraries. |

---

## 6. Impact and Migration

- **Specification Impact:** Amend `grade-discipline.md`, `units-of-measure.md`, `lexical-analysis.md`, `namespace-and-module-signatures.md`, `rounding.md`, `ntu-dimensional-architecture.md`, `closed-set-type-constraints.md`, and `error-handling.md` (`CCS8540`–`CCS8546`).
- **Toolchain Impact** (following [backend-lowering-architecture.md §7.11](../spec/backend-lowering-architecture.md) and [program-hypergraph.md §3.1 & §5](../spec/program-hypergraph.md)):
  - **`CCS` (`Clef.Arena` + `Clef.Compiler.Service`):** Parse contextual `basis` / `frame` declarations, inline signature items, and `<basis 'B>` / `<frame 'F>` sort parameters (`ClefParser.clef`); enforce nominal `QF_UF` identity, compute signed permutations and $\det(P)$, check dimensioned blade-table consistency in `QF_LIA`, and emit `CCS8540`–`CCS8546`.
  - **`Baker` (CCS/Baker Saturation & Elaboration Nanopasses):** Elaborate `Frame.reorient` / `Frame.reflect` on the PHG into component permutations and sign negations (`0` FLOP / `0` ULP), fuse adjacent permutations (eliminating identities), and optionally fuse `Frame.reorient` with adjacent `Transform.apply` by permuting/negating columns or rows before PHG publication.
  - **`Fidelity.PHG` (`PHG001`–`PHG003`):** Pure immutable data schema and readers carrying published frame/basis identity metadata and Baker's elaborated permutation nodes (zero compiler references, zero computation on read).
  - **`Alex` (`ALEX001`–`ALEX003`):** Strictly passive — witnesses Baker's settled component shuffles and sign negations into admitted portable MLIR (`arith`, `memref`, `func`) without inspecting frame definitions or computing permutations.
  - **`Composer` (Orchestrator & Target-Committing Backends):** Mechanically lowers the admitted portable MLIR component shuffles and sign-bit flips per target pathway (LLVM with `LLVMCodeGenLevelNone` + direct LLD, CIRCT, MLIR-AIE, JSIR) with zero opaque backend rewriting.
- **Verification:** Inline zero-cost `require`/`ensure`/`invariant`/`decreases`/`prove` contracts on CCS signed-permutation synthesis and $\det(P)$ computation; keep `build.ps1 ci` and `extraction-drift-gate` green.
- **Compatibility & Rollout:** Strictly additive. Deliver behind `--preview:geometric-axes` ([change-process-management.md §4.4](../spec/change-process-management.md)) immediately following [RFC 0011](./rfc-0011-dimension-and-measure.md).

---

## 7. Unresolved Questions

1. **Final confirmation of `basis` vs. unified `axis`:** Confirm locking contextual `basis` (RFC 0012/0013) + contextual `axis` (RFC 0014) at Final Review; the underlying algebra and diagnostics are unaffected by the spelling.
2. **`Transform<'From -> 'To>` intrinsic vs. library recognition:** Should `Transform<'From -> 'To>` be a `Clef.Core` intrinsic (`[<ClefIntrinsic(...)>]`, enabling guaranteed Baker fusion with `Frame.reorient`), or a standard-library `: struct` parameterized over `frame 'From, frame 'To` with an opt-in fusion contract?
3. **BAREWire frame tags:** Should BAREWire inter-section buffer descriptors serialize frame identity hashes for cross-section verification (e.g., GPU rendering frame vs. CPU navigation frame) in v1, or defer frame-tagged BAREWire descriptors to a follow-up amendment?
