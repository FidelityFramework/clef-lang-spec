# RFC 0013: Static-Basis Tensor Symmetry and `QF_BV` Sparsity Packing

- **RFC:** 0013
- **Status:** Draft (per [Change Process and Specification Management](../spec/change-process-management.md) §5.1)
- **Track:** RFC (Language & Specification Amendment — promoted from RFD-C, strictly scoped to **Regime 1: Static-Basis Packing**)
- **Implementation Series:** **3 of 4** — Dimensional & Axis Extension Series (ordered by implementation prerequisite and likelihood of success):
  1. **[RFC 0011](./rfc-0011-dimension-and-measure.md)**: First-Class `dimension` and `measure` Declarations with Exact Scale Algebra *(Prerequisite)*
  2. **[RFC 0012](./rfc-0012-geometric-axes-and-frames.md)**: Geometric Basis Axes, Dimensional Clifford Algebras, and Zero-FLOP Coordinate Frames *(Prerequisite)*
  3. **RFC 0013** *(this document)*: Static-Basis Tensor Symmetry and `QF_BV` Sparsity Packing *(High likelihood, Low marginal cost — depends ONLY on RFC 0011, RFC 0012, and [Grade Discipline](../spec/grade-discipline.md); zero dependency on RFC 0014)*
  4. **[RFC 0014](./rfc-0014-signal-and-named-tensor-axes.md)**: Signal Axes, Named Tensor Axes, and Target-Optimal Hardware Layout *(Highest risk / multi-pathway layout scope)*
- **Prerequisites:** [RFC 0011](./rfc-0011-dimension-and-measure.md), [RFC 0012](./rfc-0012-geometric-axes-and-frames.md), [Grade Discipline](../spec/grade-discipline.md)
- **Affected Specification Chapters:** `grade-discipline.md`, `numeric-selection.md`, `width-inference.md`, `ntu-dimensional-architecture.md`, `program-hypergraph.md`, `closed-set-type-constraints.md`, `error-handling.md`
- **Affected Formal Theories / Verification:** Inline Clef contracts (`require`/`ensure`/`invariant`/`decreases`/`prove`) in CCS/Baker; optional Rocq extensions in `ClefSpec.Semantics.GradeDiscipline`, `ClefSpec.Phg.PhgInvariants`, `ClefSpec.Phg.SaturationInvariants`
- **Compatibility:** Strictly additive. Zero new keywords; compilation units declaring no static-basis structured tensors are unaffected.

---

## 1. Summary

This RFC extends the `QF_BV` support-coeffect and packed-slot lowering architecture of [Grade Discipline §3 & §5](../spec/grade-discipline.md) to **small, fixed-cardinality static-basis rank-2 tensors** defined over [RFC 0012](./rfc-0012-geometric-axes-and-frames.md) `frame` / `basis` spaces—such as $3\times 3$ symmetric stress/strain tensors (6 slots), $3\times 3$ diagonal inertia tensors (3 slots), $4\times 4$ symmetric metrics (10 slots), and $6\times 6$ Extended Kalman Filter (EKF) symmetric covariance matrices (21 slots). Baker packs independent equivalence classes into $|\beta / {\sim}|$ slots, evaluates each equivalence class exactly once (eliminating 1-ULP floating-point asymmetry drift that breaks Cholesky factorization), applies per-slot [Numeric Selection](../spec/numeric-selection.md) and exact quire accumulation, and fails closed when a required symmetry/sparsity contract cannot be statically established. Large runtime-extent $N\times N$ matrices ("Regime 2" from the exploratory RFD) are **explicitly excluded** from the core compiler in favor of standard-library structured matrix types.

---

## 2. Motivation

[Grade Discipline §3](../spec/grade-discipline.md) establishes a high-leverage Clef compiler pattern: **blade support $\beta$ is a `QF_BV` coeffect on the PHG**, never a Hindley–Milner type parameter, and multivectors lower to $|\beta|$ packed slots instead of dense $2^n$ arrays—with independent per-slot width/representation selection and sparse product generation in Baker.

The exact same structural redundancy recurs in fixed-basis physics, robotics, aerospace state estimation, and continuum mechanics, where geometric algebra blades alone cannot express symmetric or diagonal rank-2 tensors:

1. **Wasted registers, BRAM, and DSP slices on MCU/FPGA targets:** A $6\times 6$ EKF covariance matrix $P$ has 21 independent entries, yet dense storage allocates 36 floats (42% storage and MAC overhead); a $3\times 3$ symmetric stress tensor allocates 9 slots instead of 6 (33% overhead); a $3\times 3$ diagonal inertia tensor allocates 9 slots instead of 3 (67% overhead).
2. **1-ULP symmetry drift crashes numerical solvers:** In floating-point arithmetic, $P' = F P F^\top + Q$ is mathematically symmetric, yet computing both $(i, j)$ and $(j, i)$ with different summation orders introduces 1-ULP asymmetry that breaks downstream Cholesky (`LLT`) factorization—forcing nearly every production flight EKF to add a defensive `P = 0.5 * (P + P^T)` pass that wastes cycles and adds extra rounding error.
3. **Forced uniform precision across disparate physical slots:** In a 6-state EKF covariance matrix combining position variance ($\text{m}^2$) and velocity variance ($(\text{m/s})^2$), dense `float[6,6]` matrices force every entry to the same fixed width instead of letting Baker apply per-slot [Numeric Selection](../spec/numeric-selection.md) from each slot's analyzed range and measure.
4. **Why this lands before [RFC 0014](./rfc-0014-signal-and-named-tensor-axes.md):** Because static-basis tensors live strictly on finite `frame` / `basis` declarations from [RFC 0012](./rfc-0012-geometric-axes-and-frames.md), this RFC reuses Clef's existing `QF_BV` blade-packing and quire infrastructure with **zero dependency on general runtime-extent named tensors or multi-pathway tensor tiling**.

---

## 3. Detailed Design

### 3.1 Strict Scope Boundary: Static-Basis Spaces Only (Regime 1)

This RFC applies **exclusively** to fixed-cardinality rank-2 tensors indexed by finite [RFC 0012](./rfc-0012-geometric-axes-and-frames.md) `frame` / `basis` declarations of cardinality $k$ (with total dense entry count $K = k^2 \le K_{\max}$, e.g. $k \le 8$, $K \le 64$, fitting in a single 64-bit `QF_BV` bitvector mask per [grade-discipline.md §3.3.2](../spec/grade-discipline.md#332-host-representation)):

- **No arbitrary size heuristic needed:** Because [RFC 0012](./rfc-0012-geometric-axes-and-frames.md) separates geometric `frame`/`basis` spaces (compile-time fixed small $k$) from [RFC 0014](./rfc-0014-signal-and-named-tensor-axes.md)'s discrete/runtime-extent `axis` tensors, static-basis packing applies naturally and unambiguously to `frame`-indexed tensors.
- **Large $N\times N$ matrices are out of scope:** Runtime-extent or large matrices ($k > K_{\max}$ or arbitrary `axis` tensors) SHALL NOT participate in element-level `QF_BV` bitvector packing (`CCS8554`) and instead use standard-library container types (`SymmetricMatrix`, `TriangularView`, `CsrMatrix`) with BAREWire descriptors (§5).

---

### 3.2 `QF_BV` Element-Support Mask and Symmetry Quotient

Directly mirroring [grade-discipline.md §3.2–§3.4](../spec/grade-discipline.md#32-definition), CCS/Baker tracks a two-part `QF_BV` coeffect on every static-basis rank-2 tensor node on the PHG:

1. **Element-Support Mask ($\beta \subseteq \{0..k-1\}^2$, $k^2$ bits):** Sound over-approximation of potentially non-zero entries. Excluded entries are identically zero by construction.
2. **Symmetry Equivalence Relation ($\sim$):** A compact fixed-width symmetry tag drawn from the finite bounded lattice:

| Symmetry Class | Equivalence Invariant | Packed Slot Count ($k \times k$) | Example ($3\times 3$ / $6\times 6$) |
|---|---|---|---|
| `Zero` | $T_{ij} = 0$ | $0$ | 0 / 0 |
| `Diagonal` | $T_{ij} = 0$ for $i \neq j$ | $k$ | 3 / 6 |
| `UpperTriangular` | $T_{ij} = 0$ for $i > j$ | $k(k+1)/2$ | 6 / 21 |
| `LowerTriangular` | $T_{ij} = 0$ for $i < j$ | $k(k+1)/2$ | 6 / 21 |
| `Symmetric` | $(i, j) \sim +(j, i)$ | $k(k+1)/2$ | 6 / 21 |
| `Antisymmetric` | $(i, j) \sim -(j, i)$, $T_{ii} = 0$ | $k(k-1)/2$ | 3 / 15 |
| `Dense` | No equivalence constraint | $k^2$ | 9 / 36 |

**Packed Slot Formula:** A tensor node lowers to exactly $|\beta / {\sim}|$ independent physical slots—taking the intersection of the element-support mask $\beta$ with the canonical upper-triangle / diagonal representatives of $\sim$. For example, a `Symmetric` $6\times 6$ block-diagonal covariance matrix whose off-block entries are proven zero in $\beta$ packs even further than 21 slots!

---

### 3.3 Algebraic Propagation & Exact Symmetry by Construction

Baker propagates $(\beta, \sim)$ across algebraic tensor operations strictly inside `QF_BV`:

| Operation | Derived Symmetry / Support Rule | Exactness & Performance Win |
|---|---|---|
| `A + B` | $\beta_{\text{out}} = \beta_A \cup \beta_B$; $\sim_{\text{out}} = \text{join}(\sim_A, \sim_B)$ | Preserves `Diagonal`, `Symmetric`, `Antisymmetric`, `UpperTriangular`, `LowerTriangular` |
| `s * A` (scalar scale) | $\beta_{\text{out}} = \beta_A$; $\sim_{\text{out}} = \sim_A$ | Preserves exact support and symmetry |
| `Matrix.transpose A` | Permutes bits $(i,j) \mapsto (j,i)$; `Symmetric` $\to$ identity (0 ops); `Antisymmetric` $\to$ sign flip; `UpperTriangular` $\leftrightarrow$ `LowerTriangular` | Zero-copy for `Symmetric`; exact bit permutation otherwise |
| `A + Matrix.transpose A` | Tightens $\sim_{\text{out}}$ to `Symmetric` | Automatically proves symmetry |
| `A - Matrix.transpose A` | Tightens $\sim_{\text{out}}$ to `Antisymmetric` (clears diagonal bits in $\beta$) | Automatically proves antisymmetry |
| `Matrix.congruence F P` ($F P F^\top$, where `P` is `Symmetric`) | Proves result is `Symmetric`; Baker elaborates **only upper-triangle $(i \le j)$ contractions** | **Exact symmetry by construction** (0-ULP drift between $(i,j)$ and $(j,i)$); ~42% fewer MACs on $6\times 6$ EKF! |
| `Matrix.gram A` ($A^\top A$) | Proves result is `Symmetric`; evaluates only $i \le j$ | Exact symmetry + 50% compute savings |
| `Matrix.doubleContract S Omega` (`Symmetric` : `Antisymmetric`) | $\beta_{\text{out}} = \emptyset$ (identically `0`) | Zero runtime instructions, exact `0` |
| `Frame.reorient<'To> T` (from [RFC 0012](./rfc-0012-geometric-axes-and-frames.md)) | Applies signed permutation $P T P^\top$; preserves `Symmetric`, `Diagonal`, `Antisymmetric` | 0 FLOPs, 0 ULP, packed-slot permutation only |

> **Per-Component Dimension & Measure Consistency (RFC 0011 + RFC 0012):**
> When a static-basis frame carries heterogeneous axis dimensions (e.g., a 6-state EKF basis `State6` with 3 `Length` axes and 3 `Speed` axes), slot $(i, j)$ of a matrix or covariance tensor carries effective dimension $\dim(b_i) \cdot \dim(b_j)$ (checked independently in `QF_LIA` once $\beta / {\sim}$ is settled in `QF_BV`), preserving strict solver separation ([grade-discipline.md §4.1](../spec/grade-discipline.md#41-two-solver-calls)).

---

### 3.4 Surface API, Coeffect Discipline, and Fail-Closed Rules

Following [grade-discipline.md §3.6–§3.7](../spec/grade-discipline.md#36-support-is-a-coeffect-not-a-type-parameter) and [RFC 0008](./rfc-0008-attribute-rationalization.md) (zero new keywords, zero `[<...>]` attributes):

1. **Coeffect, not a Tier-1 type explosion:**
   - Element support $\beta$ and symmetry quotient $\sim$ are **PHG coeffects** outside Hindley–Milner generalization. A generic function over `Matrix<'F, 'F, 'U>` inherits the join of its call-site masks without duplicating Tier-1 types.
   - Public APIs, BAREWire contracts, and domain-critical signatures MAY state explicit structural symmetry requirements using the standard-library contract types (`Symmetric<'F, 'U>`, `Diagonal<'F, 'U>`, `UpperTriangular<'F, 'U>`, `LowerTriangular<'F, 'U>`, `Antisymmetric<'F, 'U>`) or structural constraints (`'M : symmetric`, `'M : diagonal`, mirroring `'T : grade S` in [grade-discipline.md §3.5](../spec/grade-discipline.md#35-the-grade-view)).
2. **Immutable-First Functional Semantics (`AccessLattice.v` Alignment):**
   - Packed symmetric/antisymmetric/diagonal static-basis tensors are **immutable values** constructed from pure constructors and contractions (`Matrix.congruence`, `Matrix.gram`, `Symmetric.ofUpper`, `Diagonal.ofVector`).
   - Single-cell asymmetric mutation (`S[i, j] <- v` for $i \neq j$) is disallowed on packed symmetric/diagonal representations (`CCS8553`), eliminating aliasing hazards and aligning cleanly with `AccessLattice.v`.
3. **Fail-Closed Settlement (No Silent Dense Fallback):**
   - Where a declared symmetry/sparsity requirement cannot be proven by Baker's `QF_BV` analysis, CCS SHALL emit **`CCS8550`** (required symmetry not established) or **`CCS8551`** (unresolvable support mask) rather than silently allocating a dense $k^2$ buffer.
   - Where analysis derives a *strictly tighter* support or symmetry than declared (e.g., `Diagonal` where `Symmetric` was declared), Baker SHALL pack to the tighter derived support and emit advisory **`CCS8552`** (mirroring `CLEF9625`).
4. **Stage Separation, Per-Slot Numeric Selection, and Pathway Realization:**
   - $(\beta, \sim)$ lives strictly on the PHG during CCS/Baker elaboration and is absent from emitted MLIR ([grade-discipline.md §3.3.1](../spec/grade-discipline.md#331-which-stage-this-width-belongs-to), [program-hypergraph.md §5](../spec/program-hypergraph.md)).
   - Baker settles each of the $|\beta / {\sim}|$ packed slots with independent width/representation selection from its analyzed range ([numeric-selection.md](../spec/numeric-selection.md)) and elaborates sparse upper-triangle contractions and quire premises onto the PHG ([numeric-selection.md §10.2](../spec/numeric-selection.md)).
   - Alex passively witnesses those $|\beta / {\sim}|$ settled values in admitted portable MLIR; Composer's target-committing backends realize per-slot widths mechanically per [grade-discipline.md §5.5](../spec/grade-discipline.md#55-pathway-realization): **LLVM** native sizes (MCU/CPU register savings, `LLVMCodeGenLevelNone`), **CIRCT** exact $w$-bit flip-flops per independent slot, **MLIR-AIE** packed tile lanes, and **JSIR** binary64/wide-int with capability-gated quires. Component count $|\beta / {\sim}|$ is pathway-invariant.
5. **Closed-Set Type Constraints (`match 'T with`):** Per [closed-set-type-constraints.md §1.3](../spec/closed-set-type-constraints.md#1-scope-and-architectural-boundary), derived `QF_BV` element-support and symmetry-quotient coeffects are Tier-2 PHG coeffects retained through saturation and lowering (inherited without widening or erasure by every specialized arm), and SHALL NOT be branched on as `match 'T with` discriminants (`CCS8503`).

---

### 3.5 Summary of Diagnostics

Allocated cleanly in the unallocated `CCS8550`–`CCS8555` block inside `CCS8500`–`CCS8599` ([error-handling.md](../spec/error-handling.md)):

| Code | Severity | Name | Condition |
|---|---|---|---|
| `CCS8550` | Error | `SymmetryRequirementNotEstablished` | Required symmetry/sparsity contract (`Symmetric`, `Diagonal`, `UpperTriangular`, etc.) exceeded by inferred $(\beta, \sim)$ at elaboration |
| `CCS8551` | Error | `UnresolvableTensorSupport` | Static-basis tensor support mask cannot be bounded statically (fail-closed; no silent dense fallback) |
| `CCS8552` | Info | `TighterTensorSupportDerived` | Analysis derived a strictly tighter support/symmetry than declared; Baker packs to the derived support (mirrors `CLEF9625`) |
| `CCS8553` | Error | `AsymmetricPackedMutationDisallowed` | Attempted single-cell mutation on an immutable packed symmetric/antisymmetric/diagonal static-basis tensor |
| `CCS8554` | Error | `StaticBasisCardinalityExceeded` | Element-level `QF_BV` packing requested on a space exceeding static-basis cardinality ceiling $K_{\max}$ (use standard-library structured matrix types) |
| `CCS8555` | Error | `IncompatibleBasisTensorDimensions` | Per-slot dimensional mismatch in a heterogeneous-basis tensor contraction or addition (`QF_LIA`) |

---

### 3.6 Value, Market Fit, and Competitor Comparison

**Verdict: High-ROI Specialist Win at Low Marginal Compiler Cost.**
Aerospace/UAV **EKF/UKF state estimation** ($6\times 6$ symmetric covariance on flight MCUs and FPGAs), **rigid-body dynamics** (3-slot diagonal / 6-slot symmetric inertia tensors), and **FEA / continuum mechanics** (6-component Voigt stress/strain tensors) pay severe register/DSP/BRAM penalties and suffer chronic 1-ULP Cholesky crashes in C++ Eigen / embedded flight code. Because Clef already implements `QF_BV` support packing, per-slot Numeric Selection, and quire accumulation for [grade-discipline.md](../spec/grade-discipline.md), extending that exact pass to static-basis rank-2 tensors delivers outsized value at minimal incremental cost:

```clef
// 6-state EKF basis (3 position axes + 3 velocity axes) over NED frame:
basis Px, Py, Pz : Length (+)
basis Vx, Vy, Vz : Speed  (+)
frame State6 = (Px, Py, Pz, Vx, Vy, Vz)

// Baker guarantees:
// - P and Q lower to 21 packed slots (not 36 -> 42% less RAM / FPGA flip-flops)
// - Matrix.congruence elaborates only the 21 upper-triangle contractions (i <= j) -> 42% fewer MACs
// - Exact symmetry by construction: zero 1-ULP drift, NO `0.5 * (P + P^T)` Cholesky hack needed
// - Per-slot Numeric Selection chooses optimal widths independently for m^2, m^2/s, and m^2/s^2 slots
//   with exact quire accumulation on each inner product:
let predictCovariance
    (F: Matrix<State6, State6>)
    (P: Symmetric<State6>)
    (Q: Symmetric<State6>)
  : Symmetric<State6> =
    Matrix.congruence F P + Q
```

---

## 4. Drawbacks

1. **Fixed Static-Basis Cardinality Ceiling ($K_{\max}$):** Element-level `QF_BV` bitvector packing only scales cleanly to small static-basis spaces (up to $k \le 8$, $K = 64$ bits). Developers working on $50\times 50$ or $4096\times 4096$ matrices must use standard-library structured matrix containers instead, requiring clear diagnostics (`CCS8554`) explaining the boundary.
2. **Overlap with Grade-2 Bivectors for $3\times 3$ Antisymmetric Tensors:** In 3D Euclidean space, an antisymmetric $3\times 3$ matrix (3 slots) is isomorphic to a grade-2 Clifford bivector. Documentation should guide authors toward Clifford multivectors for 3D rotations/angular velocity and toward RFC 0013 primarily for `Symmetric`, `Diagonal`, and `Triangular` tensors (which GA blades cannot express natively).
3. **Immutable-Only Ergonomics:** Disallowing in-place single-cell writes (`S[i,j] <- v`) prevents imperative element-by-element mutation loops; authors construct packed tensors via functional constructors (`Symmetric.ofUpper`, `Diagonal.ofVector`) or algebraic operations.

---

## 5. Alternatives

| Alternative | Why Not Chosen |
|---|---|
| **Include "Regime 2" (Compiler-Inferred Symmetry Lattice for Large Runtime-Extent $N\times N$ Matrices)** | **Explicitly rejected as wasted architectural energy.** In large-scale numerical linear algebra (`BLAS`/`LAPACK`, sparse FEM, ML), engineers already use explicit library container types (`SymmetricMatrix`, `TriangularView`, `CsrMatrix`) backed by cache-blocked microkernels and BAREWire descriptors. Building an interprocedural compiler symmetry-inference lattice for arbitrary $N\times N$ runtime matrices adds high CCS/Baker maintenance and brittle diagnostics for negligible gain over explicit library types. |
| **Hand-Packed Voigt / Upper-Triangle Structs in User Code** | Works for a single $3\times 3$ stress tensor, but forces re-implementing every matrix multiply, congruence transform $F P F^\top$, and frame reorientation by hand—reintroducing manual index errors and losing automatic per-slot range/width/quire propagation. |
| **Dense Lowering with Backend Dead-Code Elimination** | Cannot guarantee exact symmetry by construction (LLVM/MLIR may associate $(i,j)$ and $(j,i)$ differently), cannot shrink struct/BAREWire/FPGA storage footprints from 36 to 21 slots, and fails to eliminate 1-ULP Cholesky drift. |

---

## 6. Impact and Migration

- **Specification Impact:** Amend `grade-discipline.md` (generalize §3/§5 packed-slot coeffect sharing), `numeric-selection.md`, `width-inference.md`, `ntu-dimensional-architecture.md`, `program-hypergraph.md`, `closed-set-type-constraints.md`, and `error-handling.md` (`CCS8550`–`CCS8555`).
- **Toolchain Impact** (following [backend-lowering-architecture.md §7.11](../spec/backend-lowering-architecture.md) and [program-hypergraph.md §3.1 & §5](../spec/program-hypergraph.md)):
  - **`CCS` (`Clef.Arena` + `Clef.Compiler.Service`):** Zero parser/lexer changes required if using standard-library contract types (`Symmetric<'F>`, `Diagonal<'F>`, etc.; minimal constraint branch if `'M : symmetric` syntax is adopted); type-check contract types, enforce immutability (`CCS8553`), verify cardinality cap (`CCS8554`) and per-slot `QF_LIA` dimensions (`CCS8555`), and run `QF_BV` support/symmetry coeffect checks (`CCS8550`–`CCS8552`).
  - **`Baker` (CCS/Baker Saturation & Elaboration Nanopasses):** Extend the existing `grade-discipline.md` `QF_BV` packed-slot and sparse-product elaborator to settle $(\beta, \sim)$, compute canonical $|\beta / {\sim}|$ packed slot layouts, select per-slot widths/representations, and elaborate upper-triangle contractions and quire premises onto the PHG prior to publication.
  - **`Fidelity.PHG` (`PHG001`–`PHG003`):** Pure immutable data schema and field readers exposing settled packed-slot layout descriptors and elaborated contraction nodes (zero compiler references, zero computation on read).
  - **`Alex` (`ALEX001`–`ALEX003`):** Strictly passive — witnesses Baker's $|\beta / {\sim}|$ settled scalar values, packed `memref`/aggregate carriers, and quire operations into admitted portable MLIR without reading $(\beta, \sim)$ masks or querying hyperedges.
  - **`Composer` (Orchestrator & Target-Committing Backends):** Mechanically lowers the admitted portable MLIR per-slot widths and quires across LLVM (`LLVMCodeGenLevelNone` + direct LLD), CIRCT (exact $w$-bit flip-flops), MLIR-AIE, and JSIR (capability-gated quires) without opaque backend optimization.
  - **`BAREWire`:** Deterministic canonical packed ordering (row-major upper triangle for `Symmetric`/`UpperTriangular`, diagonal vector for `Diagonal`) for zero-copy MCU/FPGA/CPU transfer, verified by CCS/Baker.
- **Verification:** Attach inline zero-cost `require`/`ensure`/`invariant`/`decreases`/`prove` contracts directly to Baker's equivalence-class canonicalizer and upper-triangle contraction generator (verifying exact $|\beta / {\sim}|$ bounds and symmetry preservation); keep `build.ps1 ci` and `extraction-drift-gate` green.
- **Compatibility & Rollout:** Strictly additive. Deliver behind `--preview:static-basis-sparsity` immediately following [RFC 0012](./rfc-0012-geometric-axes-and-frames.md).

---

## 7. Unresolved Questions

1. **Surface requirement syntax:** Should symmetry requirements be expressed exclusively via standard-library contract types (`Symmetric<'F>`, `Diagonal<'F>`, `UpperTriangular<'F>`) with zero grammar additions, or also allow constraint annotations (`'M : symmetric`) mirroring `'T : grade S`?
2. **Exact cardinality cap $K_{\max}$:** Confirm whether the default element-level `QF_BV` cap is $k \le 8$ ($K \le 64$ bits, covering 6-state EKF and 8-state guidance filters in one 64-bit word) or $k \le 12$ ($K \le 144$ bits, covering 12-state strapdown INS/EKF in three 64-bit words via `PhgBitset`).
3. **Antisymmetric tensor inclusion:** Confirm whether `Antisymmetric<'F>` should ship in v1 alongside `Symmetric`/`Diagonal`/`UpperTriangular`/`LowerTriangular`, or defer to Clifford grade-2 bivectors for 3D and include `Antisymmetric` only for $k \ge 4$.
