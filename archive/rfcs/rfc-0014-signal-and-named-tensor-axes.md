# RFC 0014: Signal Axes, Named Tensor Axes, and Target-Optimal Hardware Layout

- **RFC:** 0014
- **Status:** Accepted (human-approved specification amendment; normative text landed in the affected chapters)
- **Track:** RFC (Language & Specification Amendment — promoted from RFD-B with two-phase delivery and strict static-deployment guardrails)
- **Implementation Series:** **4 of 4** — Dimensional & Axis Extension Series (ordered by implementation prerequisite and likelihood of success):
  1. **[RFC 0011](./rfc-0011-dimension-and-measure.md)**: First-Class `dimension` and `measure` Declarations with Exact Scale Algebra *(Prerequisite)*
  2. **[RFC 0012](./rfc-0012-geometric-axes-and-frames.md)**: Geometric Basis Axes, Dimensional Clifford Algebras, and Zero-FLOP Coordinate Frames *(Coordinates `basis` vs. `axis` split & optional spatial projection)*
  3. **[RFC 0013](./rfc-0013-static-basis-symmetry-and-sparsity-packing.md)**: Static-Basis Tensor Symmetry and `QF_BV` Sparsity Packing *(Orthogonal; Regime 1 static-basis packing)*
  4. **RFC 0014** *(this document)*: Signal Axes, Named Tensor Axes, and Target-Optimal Hardware Layout *(Highest compiler scope & risk — phased into Phase 1 Signals [Low–Medium risk] and Phase 2 Multi-Pathway Named Tensors [High ambition])*
- **Prerequisites:** [RFC 0011](./rfc-0011-dimension-and-measure.md) (required for physical sampling dimensions); [RFC 0012](./rfc-0012-geometric-axes-and-frames.md) (coordinated `basis`/`axis` split)
- **Affected Specification Chapters:** `ntu-dimensional-architecture.md`, `units-of-measure.md`, `lexical-analysis.md`, `namespace-and-module-signatures.md`, `width-inference.md`, `numeric-selection.md`, `program-hypergraph.md`, `barewire-representation.md`, `closed-set-type-constraints.md`, `error-handling.md`
- **Affected Formal Theories / Verification:** Inline Clef contracts (`require`/`ensure`/`invariant`/`decreases`/`prove`) in CCS/Baker; optional Rocq extensions in `ClefSpec.Parsing.*`, `ClefSpec.Phg.PhgInvariants`, `ClefSpec.Phg.SaturationInvariants`, `ClefSpec.Boundary.BareWireCodec`
- **Compatibility:** Strictly additive. Zero additions to the frozen 48 `ident-keyword` table; compilation units declaring no `axis` items are unaffected.

---

## 1. Summary

This RFC introduces contextual **`axis`** declarations for discrete and sampled indexing coordinates—cleanly separated from [RFC 0012](./rfc-0012-geometric-axes-and-frames.md)'s metric geometric **`basis`** declarations—and specifies a two-phase static-deployment design that eliminates positional-axis bugs and decouples logical algorithms from physical memory strides **without introducing dependent types**:
- **Phase 1 (Signal & Field Axes):** Dimension-coupled sampling axes (`axis t : Time`, `axis f : 1 / Time`) over contiguous `ReadOnlyView`/`View` storage, enforcing Fourier-domain isolation (`fft`/`ifft`) and automatic dimensional calculus (`diff`/`integrate`).
- **Phase 2 (Named Tensor Axes & Multi-Pathway Layout Selection):** Nominal Tier-1 axis identity (`QF_UF`) paired with Tier-2 linear extent coeffects (`QF_LIA`), role-tagged repeated axes (`[Query: SeqLen; Key: SeqLen]`), single-tail axis polymorphism (`[Batch; ..'Rest]`), explicit contraction/reduction/broadcast/linear-reshape primitives, Baker per-pathway layout lowering across **LLVM**, **GPU**, **MLIR-AIE**, and **CIRCT**, target-section layout pinning directives, and **BAREWire** physical stride reconciliation. Dynamic-rank research ML ergonomics and nonlinear `QF_NIA` symbolic shape solving are explicitly excluded.

---

## 2. Motivation

Array, DSP, and ML deployment programs suffer from two coupled failures caused by anonymous positional axes (`shape = (32, 224, 224, 3)`, `axis = -1`):

1. **Semantic blindness:**
   - A time-domain buffer (`Time`) and its frequency-domain FFT (`1 / Time`) share identical array types; applying a time-domain FIR filter to a frequency spectrum or omitting the $1/dt$ factor in finite-difference differentiation compiles silently.
   - Swapping `[Height; Width]` to `[Width; Height]`, accidentally broadcasting incompatible dimensions, or reducing the wrong integer index corrupts results with zero compiler diagnostics.
2. **Premature physical layout coupling across heterogeneous hardware:**
   - Positional indexing forces source code to hardcode one memory stride order (`NCHW` vs. `NHWC`, AoS vs. SoA), forcing teams targeting Clef's heterogeneous pathways—**LLVM** (CPU AVX/NEON), **GPU** (coalesced warps + bank-free shared memory), **MLIR-AIE** (NPU tile arrays), and **CIRCT** (FPGA streaming pipelines)—to rewrite the exact same mathematical kernel 3–4 times solely to change stride order and tiling.
3. **Why Clef cannot use dependent types:** Existing named-tensor languages (e.g., Dex) solve positional bugs using dependent or index-set types, which violates Clef's decidability contract ([ntu-dimensional-architecture.md §7.2.1](../spec/ntu-dimensional-architecture.md#721-separation-from-dependent-and-refinement-type-systems)). Splitting nominal axis identity (`QF_UF`) from linear extent coeffects (`QF_LIA`) achieves static safety and target-optimal layout lowering inside Clef's existing decidable solver separation.

---

## 3. Detailed Design

### 3.1 Hard Architectural Constraints

Every capability in both phases SHALL uphold five invariants:
1. **Zero dependent or value-indexed source types:** Axis *identity* (`Batch`, `Height`, `Width`, `Channel`, `t`, `f`) is a Tier-1 nominal sort (`QF_UF`); axis *extent/length* is a Tier-2 PHG coeffect (`QF_LIA`), checked identically to RFC 0005 contiguous `View` length relations.
2. **Strict solver separation ([grade-discipline.md §4.1](../spec/grade-discipline.md#41-two-solver-calls)):** Axis identity (`QF_UF`), physical measure/dimension & linear extent relations (`QF_LIA`), and memory-access/escape classes (`QF_BV`) discharge as independent queries.
3. **Zero hidden copies:** Logical axis reordering on the PHG is a zero-copy stride-descriptor relabeling. Physical memory rearrangement is emitted only when an explicit materialization or a downstream SIMD/DMA/BAREWire contract requires contiguity along a different innermost axis (never silently hidden behind a pure view operation; `CCS8566` if a zero-copy contract is violated).
4. **Clef-native element kinds and access discipline:** Elements remain `int<'U>` or `float<'U>` (never width-named types); element widths/representations remain Baker coeffects; read/write access discipline uses `ReadOnlyView<'T>`, `View<'T>`, and `inref<'T>` (RFC 0008 / `AccessLattice.v`).
5. **No dynamic-rank or `QF_NIA` scope creep:** Rank is statically fixed (or single-tail polymorphic `[Batch; ..'Rest]`); extent proofs remain strictly linear in `QF_LIA`.

---

### 3.2 Lexical and Surface Grammar (Frozen Keyword Discipline)

Following [lexical-analysis.md](../spec/lexical-analysis.md) (RFC 0008 frozen 48-keyword discipline), **`axis`** is introduced as a **contextual declaration and parameter-sort keyword**—never added to `ident-keyword`:
1. At module and inline `signature ... end` declaration head position (`axis ...`), LL(2)-unambiguous in `ClefParser.clef`.
2. Inside generic parameter lists `<...>` (`axis 'A`), LL(2)-unambiguous because a `TK_TYPAR` immediately follows.
3. Outside those positions, `axis` remains an ordinary identifier.

```fsgrammar
axis-defn :=
    'axis' access~opt ident-list axis-dim-annot~opt
    'axis' access~opt ident '=' 'basis' long-ident    -- optional spatial projection from RFC 0012 basis

axis-dim-annot :=
    ':' dimension-expr                                -- optional physical sampling dimension (RFC 0011)

axis-slot :=
    long-ident                                        -- bare logical axis (e.g., Batch, Height)
    ident ':' long-ident                              -- role-tagged repeated axis (e.g., Query: SeqLen)
    '..' typar                                        -- single-tail axis row variable (at most one per list)

axis-list :=
    '[' axis-slot ( ';' axis-slot )* ']'

typar-defn :=
    ...
    'axis' typar axis-dim-annot~opt                   -- sort Axis (nominal QF_UF, optional dimension bound)
```

#### Inline Module Signatures (`signature ... end`)
Extend `module-signature-element` ([namespace-and-module-signatures.md](../spec/namespace-and-module-signatures.md)):

```fsgrammar
module-signature-element :=
    ...
    axis-defn                                         -- exposes nominal axis identity (and optional dim)
```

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

*(Note on `basis` vs. `axis` interoperability: A volumetric field wanting to index along the spatial directions of an [RFC 0012](./rfc-0012-geometric-axes-and-frames.md) geometric basis writes `axis gx = basis North`, inheriting `Length` cleanly without conflating metric signs or handedness with discrete tensor indexing.)*

---

### 3.3 Phase 1: Dimension-Coupled Signal and Field Axes *(Low–Medium Risk, Ship First)*

A sampled 1D signal or $k$-D physical field couples a nominal sampling `axis` carrying a physical `dimension` ([RFC 0011](./rfc-0011-dimension-and-measure.md)) with its sample-spacing measure and element measure over contiguous `ReadOnlyView`/`View` storage:

```clef
axis t : Time
axis f : 1 / Time
axis x, y : Length

type Signal<axis 'A, measure 'Step, measure 'Val> : struct = {
    Step: float<'Step>
    Data: ReadOnlyView<float<'Val>>
} invariant (Step > 0.0)

// Fourier duality: flips sampling axis t -> f (Time -> 1/Time) and scales value measure by 'T
val Signal.fft<measure 'T : Time, measure 'V> :
    Signal<t, 'T, 'V> -> Signal<f, 1 / 'T, Complex<'V * 'T>>

val Signal.ifft<measure 'T : Time, measure 'V> :
    Signal<f, 1 / 'T, Complex<'V * 'T>> -> Signal<t, 'T, 'V>

// Finite-difference derivative divides element measure by step measure
val Signal.diff<axis 'A, measure 'S, measure 'V> :
    Signal<'A, 'S, 'V> -> Signal<'A, 'S, 'V / 'S>

// Numerical integration multiplies element measure by step measure
val Signal.integrate<axis 'A, measure 'S, measure 'V> :
    Signal<'A, 'S, 'V> -> float<'V * 'S>
```

**Static guarantees:**
- Passing an FFT output (`Signal<f, kHz, ...>`) to a time-domain filter expecting `Signal<t, ms, ...>` fails in Tier-1 `QF_UF` unification (`CCS8560`).
- Repeated differentiation `position |> Signal.diff |> Signal.diff` automatically infers `float<m>` $\to$ `float<m/s>` $\to$ `float<m/s^2>`.
- Baker propagates both sample step `'Step` and element value ranges into [Width Inference](../spec/width-inference.md), [Numeric Selection](../spec/numeric-selection.md), and stencil bounds proofs (`View` index safety).

---

### 3.4 Phase 2: Named Tensor Axes & Target-Optimal Hardware Layout *(High Ambition)*

#### 3.4.1 Nominal Axis Lists, Role-Tagged Repeated Axes, and Single-Tail Polymorphism

To handle repeated axes of the same kind (such as square attention `SeqLen` $\times$ `SeqLen`, Jacobians, or rank-3+ tensors like Christoffel symbols $\Gamma^i_{jk}$) cleanly without Abelian auto-cancellation traps:
- **Bare slots (`[Batch; Height; Width; Channel]`):** Each bare axis name SHALL appear at most once in an axis list (`CCS8561`).
- **Role-tagged repeated axes (`[Batch; Query: SeqLen; Key: SeqLen]`):** When the same underlying axis kind appears multiple times on one tensor, each repeated occurrence carries a distinct local role tag (`Query`, `Key`) bound to the underlying axis kind (`SeqLen`), sharing the Tier-2 `QF_LIA` extent identity (`len(Query) = len(Key)`). Contraction and reduction target the unambiguous role or bare axis name (`Tensor.contract<Key>`, `Tensor.mean<Height>`).
- **Single-tail axis polymorphism (`[Batch; ..'Rest]`):** Functions polymorphic over arbitrary outer/inner axes MAY include at most one tail variable `..'Rest` (never general set-difference or multi-tail row equations), keeping Tier-1 unification simple and decidable.

```clef
axis Batch
axis Height : Length
axis Width  : Length
axis Channel
axis Hidden
axis SeqLen

// Explicit contraction eliminates the named axis statically — no `axis = -1` bugs
let projectAndPool
    (img: Tensor<float<1>, [Batch; Height; Width; Channel]>)
    (w:   Tensor<float<1>, [Channel; Hidden]>)
  : Tensor<float<1>, [Batch; Hidden]> =
    Tensor.contract<Channel> img w
    |> Tensor.mean<Height>
    |> Tensor.mean<Width>

// Role-tagged repeated axis: unambiguous attention contraction over Key vs. Query
let attend
    (scores: Tensor<float<1>, [Batch; Query: SeqLen; Key: SeqLen]>)
    (values: Tensor<float<1>, [Batch; Key: SeqLen; Hidden]>)
  : Tensor<float<1>, [Batch; Query: SeqLen; Hidden]> =
    Tensor.contract<Key> scores values
```

**How Tier-1 and Tier-2 cooperate without dependent types:**
1. **Tier-1 (`QF_UF`):** Verifies axis-set / role membership:
   - `Tensor.contract<Channel> img w` checks `Channel` is present in both operands and absent from the output.
   - Element-wise `a + b` requires identical logical axis sets; broadcasting MUST be explicit via `Tensor.broadcast<Batch>` (`CCS8562` on mismatched axis sets—zero silent broadcasting).
2. **Tier-2 (`QF_LIA` on PHG):** Emits linear shared-extent hyperedge relations (`len(img, Channel) = len(w, Channel)`), discharged statically when extents are known or checked once at the dynamic entry boundary (`CCS8563` if unprovable under static-proof policy).
3. **Linear Compound Reshape (`Tensor.flatten` / `Tensor.unflatten`):**
   - Merging two axes (`[Height; Width] -> [Pixels]`) is modeled as an explicit compound-axis isomorphism `Tensor.flatten<Height, Width, Pixels>` establishing `len(Pixels) = len(Height) * len(Width)`.
   - **Strict `QF_LIA` Boundary:** If at least one of `len(Height)` or `len(Width)` is a compile-time constant, the product is linear in `QF_LIA` and discharged automatically. If *both* are symbolic runtime extents, the equation leaves `QF_LIA` for `QF_NIA`; CCS SHALL fail closed with **`CCS8564`**, requiring either a constant bound or an explicit checked runtime reshape boundary. Truly dynamic-rank arrays remain ordinary contiguous `View<'T>` buffers behind explicit narrowing.

---

#### 3.4.2 CCS/Baker Layout Settlement, Portable Witnessing (`Alex`), and `Composer` Target Realization

Because Clef source specifies **logical** axes rather than hardcoded stride order, physical layout selection and target lowering follow the strict pipeline of [backend-lowering-architecture.md §2 & §7.11](../spec/backend-lowering-architecture.md) and [program-hypergraph.md §5](../spec/program-hypergraph.md):

1. **CCS/Baker Saturation (against each section's `PlatformContext`):** Baker selects the optimal contiguous innermost axis, stride permutation, and tiling factors from the section's `PlatformContext` and `.fidproj`/BAREWire layout pins, attaching settled stride descriptors as node-local codata and deliberately reified annotations (e.g., tile-assignment / co-location / pipeline-stage annotations per [program-hypergraph.md §5](../spec/program-hypergraph.md)) on the PHG prior to publication.
2. **Published Graph Contract (`Fidelity.PHG`, `PHG001`–`PHG003`):** Carries the immutable settled stride/tiling metadata and elaborated views with zero computation on read.
3. **Passive Witnessing (`Alex`, `ALEX001`–`ALEX003`):** Navigates the published PHG via the Huet zipper and emits **admitted portable MLIR** (`memref`, `scf`/`affine`, `arith`, `vector`/`tensor` per [backend-lowering-architecture.md §2.1.1](../spec/backend-lowering-architecture.md#211-operation-and-pathway-admission)) carrying Baker's settled strides and reified annotations — zero hyperedge querying, zero layout derivation, and zero target-specific dialect ops.
4. **Target-Committing Backends (`Composer`):** Each target backend mechanically consumes the admitted portable MLIR and reified annotations (never querying the hyperedge set) to commit target-specific realization with zero opaque backend optimization:

```mermaid
flowchart LR
    SRC["Clef Source\nTensor&lt;float&lt;1&gt;, [Batch; Height; Width; Channel]&gt;\n(Logical axes only)"]
    BAKER["CCS / Baker Saturation\n(Settles strides, tiling &amp; reified annotations\nagainst section PlatformContext)"]
    PHG["Fidelity.PHG\n(Immutable published contract)"]
    ALEX["Alex (Passive Huet Witness)\nAdmitted portable MLIR\n(memref / scf / arith / vector + reified attrs)"]
    CPU["Composer LLVM Backend\nSoA / Channel -&gt; SimdLane\nOuter tile -&gt; CacheLine"]
    GPU["Composer GPU Backend\nWidth -&gt; WarpLane (coalesced)\nTile -&gt; Shared memory"]
    NPU["Composer MLIR-AIE Backend\nNHWC blocked -&gt; NpuTile\nAccumulation -&gt; Quire / Acc lane"]
    FPGA["Composer CIRCT Backend\nHeight/Width -&gt; FpgaPipelineStage\nChannel -&gt; unrolled parallel lanes"]

    SRC --> BAKER --> PHG --> ALEX
    ALEX --> CPU
    ALEX --> GPU
    ALEX --> NPU
    ALEX --> FPGA
```

- **Target-Section Layout Pinning (Performance Determinism Without Source Pollution):**
  - Source function signatures remain layout-agnostic across targets.
  - For deterministic real-time DSP, GPU, NPU, and FPGA timing budgets, `.fidproj` target sections and BAREWire boundary descriptors MAY pin a logical axis to a hardware execution/memory axis (e.g., `Channel -> SimdLane`, `Width -> WarpLane`, `Height -> FpgaPipelineStage`) or fix a contiguous innermost axis. Conflicting or unrealizable pins fail closed at saturation (`CCS8565`).
  - Integrates directly with RFC 0008's `: structOfArrays(alignment = CacheLine)` layout discipline on LLVM/CPU sections.
- **BAREWire Layout Reconciliation:**
  - At CPU $\leftrightarrow$ GPU $\leftrightarrow$ NPU $\leftrightarrow$ FPGA boundaries, BAREWire contracts carry both the logical axis signature and the agreed physical stride permutation and padding ([ntu-dimensional-architecture.md §3.3 & §7.3](../spec/ntu-dimensional-architecture.md)). Incompatible physical stride contracts are diagnosed at compile time (`CCS8567`).
- **Closed-Set Type Constraints (`match 'T with`):**
  - Per [closed-set-type-constraints.md §1.3](../spec/closed-set-type-constraints.md#1-scope-and-architectural-boundary), logical named axis lists are part of Tier-1 nominal dimensional identity; Baker-selected physical strides, tiling factors, and hardware-axis mappings are Tier-2 PHG coeffects retained through saturation and lowering (inherited intact by every specialized arm), and SHALL NOT be branched on as `match 'T with` discriminants (`CCS8503`).

---

### 3.5 Summary of Diagnostics

Allocated cleanly in the unallocated `CCS8560`–`CCS8567` block inside `CCS8500`–`CCS8599` ([error-handling.md](../spec/error-handling.md)):

| Code | Name | Condition |
|---|---|---|
| `CCS8560` | `AxisMismatch` | Sampling or tensor axis mismatch (e.g., passing `Signal<f, ...>` to a function expecting `Signal<t, ...>`, or reducing an axis not present in the tensor) |
| `CCS8561` | `DuplicateBareAxis` | Same bare axis appears more than once in an axis list without distinct role tags (`[SeqLen; SeqLen]` instead of `[Query: SeqLen; Key: SeqLen]`) |
| `CCS8562` | `ImplicitBroadcastDisallowed` | Element-wise tensor operation with mismatched logical axis sets without explicit `Tensor.broadcast<...>` |
| `CCS8563` | `AxisExtentProofFailed` | Required shared-extent or stencil-bounds relation could not be discharged in Tier-2 `QF_LIA` |
| `CCS8564` | `NonlinearAxisReshape` | Symbolic `Tensor.flatten`/`unflatten` product leaves `QF_LIA` (`len(A) * len(B)` with both symbolic); requires constant bound or explicit runtime check |
| `CCS8565` | `InvalidHardwareAxisPin` | Target-section hardware-axis pin (`SimdLane`, `WarpLane`, `NpuTile`, `FpgaPipelineStage`) conflicts with platform capabilities or another pin |
| `CCS8566` | `ImplicitLayoutCopyDisallowed` | Operation requires contiguous memory along an axis not contiguous in the current stride view where zero-copy transfer is required |
| `CCS8567` | `BareWireAxisStrideMismatch` | BAREWire inter-section contract disagrees on logical axis set, physical stride permutation, or padding |

---

### 3.6 Value, Cost, Market Fit, and Competitor Comparison

**Verdict: Highest Commercial Ceiling — *and* Highest Compiler Cost (De-Risked via Two Phases + Strict Static-Deployment Guardrails).**
- **Phase 1 (Signals & Fields):** Real-time DSP, audio synthesis, radar/RF, lidar, sonar, and medical imaging teams (MATLAB/C++/FFTW/Rust) routinely suffer sample-rate mismatches, wrong-domain FFT filtering, and dropped $dt$/$dx$ derivative factors. Phase 1 delivers immediate, high-ROI value at Low–Medium cost right on top of [RFC 0011](./rfc-0011-dimension-and-measure.md).
- **Phase 2 (Named Tensors & Multi-Pathway Layout):** Edge AI, embedded vision, NPU (MLIR-AIE), GPU, and FPGA (CIRCT) teams currently maintain 3–4 diverging C++/CUDA/HLS rewrites of the exact same kernel solely for `NCHW` vs. `NHWC`, warp coalescing, and HLS array partitioning. Phase 2 is justified *specifically* because multi-stack heterogeneous lowering is Clef's core mission—while explicitly refusing to chase PyTorch/JAX dynamic-rank research ML ergonomics.

```clef
// Phase 1: Signal domain isolation & dimensional calculus (impossible in raw C++ FFTW buffers)
axis t : Time
axis f : 1 / Time

let velocity (pos: Signal<t, s, m>) : Signal<t, s, m/s> =
    Signal.diff pos                   // divides by Step and updates measure m -> m/s

// Phase 2: One logical kernel lowered to target-optimal strides across CPU/GPU/NPU/FPGA
axis Batch
axis Height : Length
axis Width  : Length
axis Channel
axis Hidden

let convPool
    (img: Tensor<float<1>, [Batch; Height; Width; Channel]>)
    (w:   Tensor<float<1>, [Channel; Hidden]>)
  : Tensor<float<1>, [Batch; Hidden]> =
    Tensor.contract<Channel> img w
    |> Tensor.mean<Height>
    |> Tensor.mean<Width>
```

---

## 4. Drawbacks

1. **Highest Engineering & Maintenance Cost in the Series (Phase 2):** Multi-pathway layout/tiling cost modeling across LLVM, GPU, MLIR-AIE, and CIRCT plus BAREWire stride negotiation is substantially larger than RFCs 0011–0013—which is why this RFC is sequenced **last** and split into independently shippable Phase 1 (Signals) and Phase 2 (Named Tensors).
2. **Role-Tag Verbosity on Simple Square Matrices:** Writing `[Query: SeqLen; Key: SeqLen]` is slightly more verbose than positional `(N, N)` or variance tags `[SeqLen; /SeqLen]`, though far safer and strictly more general (supporting rank-3+ repeated axes without ambiguity).
3. **Not a Drop-In Replacement for Dynamic Research ML:** Deliberately excluding dynamic-rank reshapes, multi-variable row polymorphism, and nonlinear `QF_NIA` shape solving means Clef targets deterministic edge/accelerator/DSP/physics deployment rather than ad-hoc Python notebook experimentation.
4. **Stride-View Complexity vs. Hidden Copies:** Zero-copy logical transposes can degrade cache locality if chains of non-contiguous views accumulate without an explicit `Tensor.materialize` boundary; profiling/tooling diagnostics must surface non-contiguous views clearly.

---

## 5. Alternatives

| Alternative | Why Not Chosen |
|---|---|
| **Dependent / Value-Indexed Tensor Types (Dex / Idris / Agda style)** | Violates [ntu-dimensional-architecture.md §7.2.1](../spec/ntu-dimensional-architecture.md#721-separation-from-dependent-and-refinement-type-systems) ($\Pi$/$\Sigma$ value-indexed types in Hindley–Milner unification) and breaks decidable solver separation. |
| **Variance / Dual Tags (`[SeqLen; /SeqLen]`) for Repeated Axes** | Works for rank-2 matrices, but breaks on rank-3+ tensors carrying three or more occurrences of the same axis (e.g., $\Gamma^i_{jk}$) and visually collides with measure reciprocal syntax (`/s`). Role tags (`[Query: SeqLen; Key: SeqLen]`) handle arbitrary rank uniformly. |
| **Distinct Nominal Axes for Every Matrix Slot (`axis QuerySeq`, `axis KeySeq`)** | Forces boilerplate re-declarations and manual extent-equality constraints for every square matrix and self-attention layer. |
| **Unified `axis` Keyword Shared with [RFC 0012](./rfc-0012-geometric-axes-and-frames.md)** | Conflates discrete/sampled indexing coordinates (`Batch`, `Channel`, `t`) with metric signed geometric basis directions (`North : Length (+)`). Keeping `basis` (RFC 0012/0013) separate from `axis` (RFC 0014) with an explicit `axis gx = basis North` bridge keeps both grammars and diagnostics clean. |
| **Purely Automatic Baker Layout Policy (Zero Pinning Directives)** | Breaks timing determinism on hard real-time DSP, GPU, and FPGA synthesis targets where a layout heuristic change violates latency or initiation-interval budgets. Allowing `.fidproj` / BAREWire target-section pins preserves source portability while guaranteeing deterministic hardware layouts. |

---

## 6. Impact and Migration

- **Specification Impact:** Amend `ntu-dimensional-architecture.md`, `units-of-measure.md`, `lexical-analysis.md`, `namespace-and-module-signatures.md`, `width-inference.md`, `numeric-selection.md`, `program-hypergraph.md`, `barewire-representation.md`, `closed-set-type-constraints.md`, and `error-handling.md` (`CCS8560`–`CCS8567`).
- **Staged Toolchain Rollout** (following [backend-lowering-architecture.md §7.11](../spec/backend-lowering-architecture.md) and [program-hypergraph.md §3.1 & §5](../spec/program-hypergraph.md)):
  - **Phase 1 (`--preview:signal-axes`):**
    - **`CCS` (`Clef.Arena` + `Clef.Compiler.Service`):** Parse contextual `axis` declarations, optional `: dimension-expr` and `= basis ...` projections, inline signature items, and `<axis 'A>` parameters (`ClefParser.clef`); enforce nominal `QF_UF` axis identity, `Signal<'A, 'Step, 'Val>` checking, `CCS8560`, and ship `Clef.Signal` (`fft`, `ifft`, `diff`, `integrate`).
    - **`Baker` / `Fidelity.PHG` / `Alex` / `Composer`:** Baker propagates sample-step and element ranges into existing `View` bounds and Numeric Selection; `Fidelity.PHG` publishes settled `Signal` views; `Alex` passively witnesses portable `memref`/`arith`/`scf` ops; `Composer` backends lower unchanged.
  - **Phase 2 (`--preview:named-tensors`):**
    - **`CCS` (`Clef.Arena` + `Clef.Compiler.Service`):** Parse role-tagged axis lists and single-tail `[Batch; ..'Rest]`; check Tier-1 nominal axis/role unification and Tier-2 `QF_LIA` shared-extent & linear-reshape relations; emit `CCS8561`–`CCS8567`.
    - **`Baker` (CCS/Baker Saturation & Elaboration Nanopasses):** Elaborate zero-copy stride-descriptor views and explicit `Tensor.materialize`; settle physical stride permutations, tiling factors, and target-section pin validation against each section's `PlatformContext` and BAREWire contracts; attach settled node-local codata and deliberately reified backend annotations ([program-hypergraph.md §5](../spec/program-hypergraph.md)) onto the PHG.
    - **`Fidelity.PHG` (`PHG001`–`PHG003`):** Pure immutable data schema and field readers carrying published logical axis signatures, settled stride descriptors, and reified tiling annotations (zero compiler references, zero computation on read).
    - **`Alex` (`ALEX001`–`ALEX003`):** Strictly passive — witnesses Baker's settled stride views, contractions, and reified annotations into admitted portable MLIR (`memref`, `scf`/`affine`, `arith`, `vector`/`tensor`) without querying hyperedges, deriving layouts, or emitting target-specific ops.
    - **`Composer` (Orchestrator & Target-Committing Backends):** Runs any transparent proof-preserving middle-end passes and mechanically lowers the admitted portable MLIR + reified annotations into target pathways (**LLVM** with `LLVMCodeGenLevelNone` + direct LLD, **GPU**, **MLIR-AIE**, **CIRCT**) with zero opaque backend optimization or C drivers.
    - **`BAREWire`:** Carries inter-section logical axis signatures, physical stride permutations, and padding descriptors verified by CCS/Baker.
- **Verification:** Attach inline zero-cost `require`/`ensure`/`invariant`/`decreases`/`prove` contracts directly to CCS single-tail axis unification, stride-permutation composition, and linear-reshape `QF_LIA` guards; keep `build.ps1 ci` and `extraction-drift-gate` green.
- **Compatibility:** Strictly additive. Zero breaking changes to existing Clef code.

---

## 7. Unresolved Questions

All questions are resolved for acceptance:

1. **Phase 2 ship criteria & target-pathway priority — Resolved:** Phase 1 ships first. Phase 2 is delivered first on the **LLVM (CPU/SIMD)** pathway together with the portable admitted-MLIR and BAREWire stride contract. **GPU**, **MLIR-AIE**, and **CIRCT** sections validate hardware-axis pins (`CCS8565`) and BAREWire stride contracts (`CCS8567`) at saturation from the first release; their layout cost models are added incrementally without any change to source semantics.
2. **Role-tag sugar on contractions — Resolved:** Matching roles. `Tensor.contract<Key>` pairs the slot named `Key` (role or bare name) in both operands; there is no `Tensor.contract<Key = SeqLen>` pairing form, and a role-tagged slot never matches a bare slot implicitly (`CCS8560`).
3. **Single-tail polymorphism in Phase 2 v1 — Resolved:** Included. At most one `..'Rest` tail per axis list (`[Batch; ..'Rest]`), never multi-tail or set-difference rows.
4. **Target-section layout pinning surface — Resolved:** Pins live only in `.fidproj` target sections and BAREWire boundary descriptors, mapping a logical axis to `SimdLane`, `WarpLane`, `NpuTile`, or `FpgaPipelineStage` or fixing the contiguous innermost axis; Clef source types carry no layout annotation. Baker validates pins against each section's `PlatformContext` and reconciles BAREWire stride permutations and padding before PHG publication ([NTU Dimensional Architecture §7.4](../spec/ntu-dimensional-architecture.md#74-signal-and-named-tensor-axes-rfc-0014)).
