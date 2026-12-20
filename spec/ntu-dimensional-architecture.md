---
title: "NTU Dimensional Type Architecture"
weight: 150
category: Language
status: normative
---

> **Companion Specs**: [ntu-types.md](ntu-types.md), [platform-bindings.md](platform-bindings.md), [program-hypergraph.md](program-hypergraph.md)

## 1. Overview

A Clef program graph can span several compilation targets, including CPUs, GPUs,
FPGAs and NPUs. Each target section has its own platform context (§3).

### 1.1 Core Principle

The Native Type Universe (NTU) associates orthogonal compile-time coeffects
with types on the [Program Hypergraph](program-hypergraph.md). These include the
numeric width, range enclosure and representation, memory region, access kind,
alignment and lifetime. Clef source exposes neither width-named numeric types
nor raw pointer addresses. See [NTU Types](ntu-types.md).

---

## 2. Dimensional Axes

The NTU's type system carries orthogonal dimensional metadata through the program graph.

### 2.1 Width Dimension

A `WidthDimension` names a boundary width in bits declared by the platform
description. The implementation shall select the width of each interior
numeric value from its analysed range enclosure and the representations
declared for the section (`Selected`). It shall resolve a `WidthDimension`
only at a hardware, ABI or atomic-carrier boundary (`Resolved`). It shall not
widen an interior value to the carrier width away from that boundary.

```fsharp
/// A width dimension is a name the platform description declares.
/// CPU descriptions declare Pointer and Register. A fabric description declares port widths.
type WidthDimension = WidthDimension of name: string

/// The width coeffect on a numeric node: the width selected from the analysed
/// range or the declared width at a hardware, ABI or atomic-carrier boundary.
type NTUWidth =
    | Selected of bits: int           // from the range, among the declared representations
    | Resolved of WidthDimension      // the platform description's declared width at a boundary
```

`PlatformContext.Dimensions` maps names to bit widths. The platform
description declares the available representations in `PlatformContext.Representations`.
On CPUs and MCUs, `Pointer` and `Register` are independent dimensions.
A binding descriptor records the C ABI widths of C `int` and `long` (§5.4).
The corresponding Clef parameters have type `int`.

**EXAMPLE** An interior index with range `[0, 15]` occupies eight bits on a
CPU whose smallest covering representation is unsigned eight-bit, even when
`Register` is 64 bits. A fabric target offering the exact width uses four bits.

### 2.2 Memory Space Dimension

The memory space identifies the storage occupied by a value. GPU spaces
include `Global`, `Shared` and `Private`.

Memory-space identity follows §7.2. Region placement and target reachability are
specified in [Memory Regions](memory-regions.md).

### 2.3 Access Pattern Dimension

The access kind of a memory location is independent of its memory space.

| Access kind | Permitted operations |
|---|---|
| `Neither` | None |
| `ReadOnly` | Reads |
| `WriteOnly` | Writes |
| `ReadWrite` | Reads and writes |

The BAREWire `DeviceRegister` and `MemorySpace` descriptors carry access
qualifiers. Volatility is a separate constraint on access ordering and
elimination. See [Access Kinds](access-kinds.md) and
[Field Modifiers](type-definitions.md#field-modifiers).

### 2.4 Alignment Dimension

At saturation, the implementation shall resolve alignment qualifiers against
the target section's platform description. It shall enforce the resolved
alignment on the layout and on the backing storage of an [arena](memory-regions.md).
Insufficient arena backing alignment is diagnosed with `CLEF7026`.

| Qualifier | Alignment |
|---|---|
| `Natural` | The natural alignment of the type for its settled size and representation (default) |
| `CacheLine` | The target's cache-line boundary |
| `Page` | The target's memory page boundary |

The same qualifiers apply to `struct` and `structOfArrays`. The implementation
shall reject `Packed` as an interior struct layout or alignment qualifier.
Packed wire layouts use explicit byte offsets or a
[BAREWire](barewire-representation.md) schema. The rules for access to
misaligned fields appear in [Field Modifiers](type-definitions.md#field-modifiers).

**EXAMPLE** On a target declaring 64-byte cache lines and 4 096-byte pages,
`structOfArrays(alignment = CacheLine)` gives 64-byte alignment and
`struct(alignment = Page)` gives 4 096-byte alignment. A target declaring
128-byte cache lines gives the same columnar record 128-byte alignment.

### 2.5 Temporal/Lifetime Dimension

The lifetime of a value constrains its permitted storage regions. Ownership
constrains the access kinds available during that lifetime. See
[Memory Regions](memory-regions.md) and [Access Kinds](access-kinds.md).

---

## 3. Multi-Stack Compilation Model

### 3.1 Program Graph Sections

A target section is the subgraph assigned to one compilation target.

**EXAMPLE** A program with CPU, GPU and FPGA sections has two BAREWire contracts.

```
┌─────────────────────────────────────────────────────┐
│                 Clef Source Program                  │
│                                                     │
│  ┌──────────┐  ┌──────────┐  ┌──────────┐          │
│  │ CPU      │  │ GPU      │  │ FPGA     │          │
│  │ Section  │  │ Section  │  │ Section  │          │
│  │          │  │          │  │          │          │
│  │ LP64     │  │ CUDA/    │  │ Dataflow │          │
│  │ Cache:64B│  │ SPIR-V   │  │ HLS      │          │
│  │ LLVM IR  │  │ Warp:32  │  │ Custom   │          │
│  │          │  │ Shared:  │  │ widths   │          │
│  │          │  │ 48KB/SM  │  │          │          │
│  └────┬─────┘  └────┬─────┘  └────┬─────┘          │
│       │             │             │                  │
│       └──────┬──────┘             │                  │
│              │                    │                  │
│       ┌──────┴──────┐     ┌──────┴──────┐           │
│       │  BAREWire   │     │  BAREWire   │           │
│       │  Contract   │     │  Contract   │           │
│       │  (CPU↔GPU)  │     │  (CPU↔FPGA) │           │
│       └─────────────┘     └─────────────┘           │
└─────────────────────────────────────────────────────┘
```

The platform contexts in this example have the following values. Widths
are in bits and storage sizes are in bytes.

- CPU section: `Register → 64`, `Pointer → 64`, `CacheLine → 64`
- GPU section: `Register → 32`, `Pointer → 64`, `Warp → 32`, `SharedMemory → 49152`
- FPGA section: `Register → 24` (synthesis parameter), `Pointer → 32`

The example uses the same numeric kinds and measures in every section.
The applicable boundary checks are specified in §3.3.

### 3.2 Section Compilation

For each target section the implementation shall settle the numeric
representations, layouts and target-specific storage spaces against that
section's declared platform context. These spaces include `Global`, `Shared`
and `Private` on GPU targets.

1. CCS shall establish the section's target assignment and dimensional types
   on the program graph.
2. CCS shall verify the dimensional compatibility, coverage, alignment and
   access semantics of each cross-section contract against both platform contexts.
3. Witness emission and target lowering shall preserve the settled contracts
   in accordance with [Conformance](conformance.md#6-the-preservation-obligation-through-lowering).

### 3.3 BAREWire as Reconciliation Layer

The implementation shall reconcile every data edge between target sections
through a [BAREWire contract](barewire-representation.md). The contract
specifies the binary encoding, layout, alignment and access semantics at the
boundary. Section 7.3 specifies the checks on both sides.

**NOTE**  [Heterogeneous computing](/docs/design/types/bcl-to-ntu/#heterogeneous-computing) describes the role of these contracts across targets.

For every such edge that changes numeric representation, the implementation
shall compute the directional transfer fidelity from the source and
destination specifications. Fidelity is `1.0` if and only if the destination
covers the source range enclosure and represents every admitted source
value exactly. A covering transfer that loses precision has fidelity below `1.0`.

A program shall not commit a transfer with fidelity below `1.0` unless the
transfer site has both an explicit boundary contract and a justified error
bound. If either is missing the implementation shall reject the lossy
transfer with `CLEF3064`. It shall also reject a transfer whose destination
fails to cover the source range (`CLEF3064`), even with an error bound.
See [Numeric Selection §10.1](numeric-selection.md).

**EXAMPLE 1** If the CPU's `f64` representation covers and exactly represents
all admitted FPGA `posit32` values, the FPGA-to-CPU transfer has fidelity
`1.0`. The result concerns this direction only.

**EXAMPLE 2** A CPU `f64` to GPU `f32` transfer covers the range `[0, 1]`
but loses precision on some admitted values. Without an error-bound contract
the result is `CLEF3064`. With an explicit contract and a justified absolute
error bound of `1e-6`, the transfer satisfies the fidelity condition. The
range `[1e-11, 1e72]` exceeds `f32` coverage and the result is `CLEF3064`.

---

## 4. PlatformContext

### 4.1 Width Context

**EXAMPLE** A platform context can use the declared width names as keys.

```fsharp
type PlatformContext = {
    PlatformId: string
    Dimensions: Map<WidthDimension, int>  // Pointer → 64, Register → 64
    Representations: Map<string, NumericRepresentation>
    PointerAlign: int
    PlatformLibraryPath: string option
    Predicates: Map<PlatformPredicate, bool>
    FreestandingStartup: FreestandingStartup option
}
```

### 4.2 Platform Authority

Fidelity.Platform declarations SHALL supply the target's dimensions, available
representations, storage spaces and boundary constraints. CCS SHALL derive each
section's platform context from the applicable declarations and SHALL retain
their provenance in dependent graph facts. Project configuration selects the
applicable declarations.

### 4.3 Dimension Resolution Flow

```
project selection → platform declarations → CCS saturation (per section)
                                                      ↓
                                          resolved widths, layouts and spaces
                                          as literal annotations on the PHG
                                                      ↓
                                          Alex reads them and witnesses MLIR
                                          with concrete widths, aligned layouts,
                                          space-appropriate ops
```

CCS shall resolve required target facts during saturation against each section's
platform declaration. Facts awaiting a declaration may remain pending during
elaboration. At representation commitment, CCS shall issue a located diagnostic
for any required fact that remains unresolved. Alex shall consume the settled
annotations through the witness contract.

---

## 5. Relationship to Ecosystem Components

### 5.1 CCS (Clef Compiler Service)

CCS shall check native kind and dimensional identity and retain that information
through elaboration. Arithmetic typing shall follow the unit equations.
Representation selection shall follow the justified operand, intermediate and
result ranges and the applicable declarations. Each value crossing a boundary
shall satisfy that boundary's coverage, dimensional and transfer requirements.

### 5.2 Composer / Alex (Code Generation)

Alex shall consume the settled [Program Hypergraph](program-hypergraph.md)
annotations directly when emitting witnesses. The
[preservation requirement](ntu-types.md#33-width-is-never-erased-by-the-checker)
applies to each target section.

### 5.3 Fidelity.Platform

Project configuration selects the Fidelity.Platform declarations from which
CCS derives `PlatformContext` (§4.2). These declarations include target-specific
dimensions for FPGA and NPU targets.

### 5.4 Farscape (C/C++ Binding Generator)

A generated Clef binding SHALL represent numeric values using `int` or `float`
with their applicable dimensions. Its binding descriptor SHALL record C ABI
widths, signedness and boundary behavior, including integer-valued `size_t` and
`intptr_t` boundaries. Address values SHALL use typed foreign references under
[FFI Boundary](ffi-boundary.md).

CCS SHALL check the value's justified range against the descriptor's required
representation and SHALL retain the applicable transfer obligations. The binding
descriptor and the evidence establishing the value's range SHALL remain distinct
participants in that check.

### 5.5 BAREWire

[BAREWire](barewire-representation.md) specifies deterministic memory layouts,
peripheral register descriptions and binary encodings for data exchange.
Cross-section contracts are subject to §§3.3 and 7.3.

---

## 7. Dimensional Identity and Boundaries

### 7.1 WidthDimension Extensibility

The platform description declares the names in `PlatformContext.Dimensions`.
A CPU can declare `Pointer` and `Register`, a fabric target a width for each
port and an NPU widths for lanes and accumulators. The boundary restrictions
in §2.1 apply to every declared name. The width of an interior value follows
[Width Inference](width-inference.md).

### 7.2 Dimensional Type Identity

Numeric type identity requires exact agreement on kind and measure. Where a storage location is required, the memory space and region shall also agree exactly. No dimensional component admits subtyping. Width, representation and access permissions are coeffects ([NTU Types §1](ntu-types.md), [Width Inference §5](width-inference.md), [Access Kinds](access-kinds.md), [Grade Discipline §4.1](grade-discipline.md#41-two-solver-calls)).

- Two integer operands of different selected widths have the same kind. The result range determines the result width. No seal or conversion site arises.
- `int` at `Stack` and `int` at `Global` occupy different storage spaces. A value shall cross memory spaces only through an explicit transfer.
- The Program Hypergraph tracks access permissions (`Neither`, `ReadOnly`, `WriteOnly`, `ReadWrite`) in a 2-bit `QF_BV` lattice (`used ⊆ permitted`). Ordinary interior values have no wrapper type parameters for permissions. Narrowing or forwarding a restricted capability across a binding or call boundary requires an explicit permission-conversion node in the graph ([Access Kinds](access-kinds.md)). Widening or mismatching permissions gives `CLEF4031`.

Checks on the enumeration sort use only equality ([DTS/DMM §2.5](https://arxiv.org/abs/2603.16437)).

Coordinate frames and dimensioned algebras ([Grade Discipline §8](grade-discipline.md#8-basis-declarations-dimensioned-algebras-and-coordinate-frames)) are Tier-1 nominal dimensional identity components discharged in `QF_UF`: a vector in `ENU` and a vector in `NED` with the same measure are distinct types (`CCS8540`), and no frame is subtyped. Baker's signed-permutation fusion for `Frame.reorient` / `Frame.reflect` and the per-component width selections of the resulting values are Tier-2 PHG coeffects beside the type, retained through saturation and lowering.

Static-basis tensor symmetry and sparsity ([Grade Discipline §9](grade-discipline.md#9-static-basis-tensor-symmetry-and-qf_bv-sparsity-packing-rfc-0013)) add no Tier-1 identity component: `Symmetric<'F, 'U>` and the other structural contract types are ordinary library types, while the inferred element-support mask and symmetry quotient $(\beta, \sim)$, the $\lvert \beta / {\sim} \rvert$ packed layout, and the per-slot widths are Tier-2 PHG coeffects retained through saturation and lowering. Per-slot dimensions $\dim(b_i) \cdot \dim(b_j)$ of a heterogeneous-basis tensor are checked in `QF_LIA` after `QF_BV` settlement (`CCS8555`).

Signal and tensor axes (§7.4) are Tier-1 nominal dimensional identity components discharged in `QF_UF`: `Signal<t, ms, V>` and `Signal<f, kHz, V>` are distinct types, as are tensors over different logical axis lists (`CCS8560`). Axis extents, stride permutations, tiling factors, and hardware-axis pins are Tier-2 PHG coeffects beside the type.

#### 7.2.1 Separation from Dependent and Refinement Type Systems

The source type system extends Hindley-Milner with the Dimensional Type System (DTS) ([DBC §2](https://arxiv.org/abs/2603.25414), [DTS/DMM §5.2](https://arxiv.org/abs/2603.16437)). Nominal types shall not be indexed by runtime values or arbitrary term-level propositions. Unification excludes value-indexed $\Pi$ and $\Sigma$ types.

Value ranges, bit-packed field layouts, shared-length equalities and storage disjointness are Program Hypergraph relations and settled coeffects. Their discharge uses decidable fragments (`QF_LIA`, `QF_BV`, `QF_LRA` and DMM region/access lattices). Declared domain boundaries, including record `invariant` predicates where admitted, supply Tier-2 premises to PHG analyses and coeffect settlement. They shall not alter Hindley-Milner type equality or introduce runtime proof witnesses.

### 7.3 BAREWire Contract Verification

CCS SHALL verify that both sides of a BAREWire contract are dimensionally
consistent. The layout description SHALL be interpretable from both platform contexts.

Dimensional consistency requires $\dim(u_{\text{src}}) = \dim(u_{\text{dst}})$ for the
measures on each side ([Units of Measure](units-of-measure.md#dimension-homomorphism)).
When the exact scale between them is `1` (for example `mm/ms` and `m/s`), the transfer
incurs no scaling; otherwise the boundary descriptor SHALL record the exact rational
factor and its range-coverage obligation, and a boundary between measures with no
connected scale path SHALL be rejected (`CCS8053`).

For an axis-carrying buffer (§7.4), the contract additionally carries the logical axis
signature and the agreed physical stride permutation and padding. Both sides SHALL agree on
all three; any disagreement is rejected at compile time (`CCS8567`).

### 7.4 Signal and Named Tensor Axes (RFC 0014)

The contextual keyword `axis` declares a discrete or sampled indexing
coordinate. A metric [basis](grade-discipline.md#8-basis-declarations-dimensioned-algebras-and-coordinate-frames)
generator and an indexing coordinate have distinct sorts. Axis identity is a
Tier-1 nominal sort checked in `QF_UF`. Axis extents, shared-extent relations
and linear reshape relations are Tier-2 PHG coeffects checked in `QF_LIA`.
Access and escape classes are checked in `QF_BV`. These are independent queries
([Grade Discipline §4.1](grade-discipline.md#41-two-solver-calls)).
Source types do not contain extents or other runtime values (§7.2.1).

```fsgrammar
axis-defn :=
    'axis' access~opt ident ( ',' ident )* axis-dim-annot~opt
    'axis' access~opt ident '=' 'basis' long-ident

axis-dim-annot :=
    ':' dimension-expr                                -- optional sampling dimension

axis-slot :=
    long-ident                                        -- bare axis (Batch)
    ident ':' long-ident                              -- role-tagged axis (Query: SeqLen)
    '..' typar                                        -- single tail row variable

axis-list :=
    '[' axis-slot ( ';' axis-slot )* ';'~opt ']'       -- at most one '..' typar slot

typar-defn :=
    ...
    'axis' typar axis-dim-annot~opt                   -- sort Axis
```

1. **Axis sort.** `axis t : Time` declares the nominal axis `t` with sampling dimension `Time` ([Units of Measure](units-of-measure.md#sampling-axes-and-signals)). `axis gx = basis North` projects a basis generator and inherits its dimension, but not its metric signature or handedness. `<axis 'A>` and `<axis 'A : D>` bind a type parameter of sort `Axis`. Axes are not subtyped. Supplying a different axis, or a non-axis identifier where sort `Axis` is required, is `CCS8560`.
2. **Signals.** `Signal<axis 'A, measure 'Step, measure 'Val>` is a `: struct` pairing a sample step `float<'Step>` (invariant `Step > 0.0`) with contiguous `ReadOnlyView<float<'Val>>` storage. `dim('Step)` SHALL equal the dimension of `'A` (`QF_LIA`). `Clef.Signal` provides:

   ```clef
   val Signal.fft<measure 'T : Time, measure 'V>       : Signal<t, 'T, 'V> -> Signal<f, 1 / 'T, Complex<'V * 'T>>
   val Signal.ifft<measure 'T : Time, measure 'V>      : Signal<f, 1 / 'T, Complex<'V * 'T>> -> Signal<t, 'T, 'V>
   val Signal.diff<axis 'A, measure 'S, measure 'V>      : Signal<'A, 'S, 'V> -> Signal<'A, 'S, 'V / 'S>
   val Signal.integrate<axis 'A, measure 'S, measure 'V> : Signal<'A, 'S, 'V> -> float<'V * 'S>
   ```

   where `axis t : Time` and `axis f : 1 / Time`. Passing a frequency-domain signal where a time-domain signal is expected is `CCS8560`.
3. **Named tensors.** In `Tensor<'E, axis-list>` the first argument denotes an element type `int<'U>` or `float<'U>`. The second argument lists the axes. For example, `Tensor<float, [Batch; Query: SeqLen; Key: SeqLen;]>` has three axis slots. Element width and representation are settled coeffects ([Numeric Selection](numeric-selection.md)). Rank is statically fixed or single-tail polymorphic.
   - A bare axis SHALL appear at most once in an axis list (`CCS8561`). Repeated occurrences of one axis kind SHALL carry distinct role tags (`[Batch; Query: SeqLen; Key: SeqLen]`); role-tagged slots of one kind share one extent (`len(Query) = len(Key)`, `QF_LIA`).
   - An axis list holds at most one tail `..'Rest`. Tier-1 unification matches the fixed slots and binds the tail to the remainder; there are no multi-tail or set-difference row equations.
   - `Tensor.contract<A>` and reductions such as `Tensor.mean<A>` name a role or bare axis. Contraction requires `A` in both operands and removes it from the result; a reduction requires `A` in its operand. Roles match by name: a role-tagged slot never matches a bare slot implicitly, and there is no pairing form. An absent or mismatched axis is `CCS8560`.
   - Element-wise operations require identical logical axis sets. Broadcasting is explicit (`Tensor.broadcast<A>`); a mismatched axis set is `CCS8562`.
   - Each contraction and element-wise operation emits shared-extent hyperedges (`len(x, A) = len(y, A)`) discharged statically or checked once at the dynamic entry boundary. A relation unprovable under the static-proof policy is `CCS8563`.
   - `Tensor.flatten<A, B, C>` establishes `len(C) = len(A) * len(B)`, and `Tensor.unflatten` is its inverse. At least one of `len(A)`, `len(B)` SHALL be a compile-time constant. A symbolic-by-symbolic product leaves `QF_LIA` and is rejected with `CCS8564`. Such a reshape needs a constant bound or an explicit checked runtime boundary. Dynamic-rank data remains a contiguous `View<'T>`.
4. **Logical versus physical layout.** Source axis order is logical. A logical reordering is a zero-copy relabeling of the stride descriptor. Physical rearrangement occurs only at an explicit `Tensor.materialize` or where a downstream SIMD, DMA, or BAREWire contract requires contiguity along a different innermost axis. An operation that requires a copy where a zero-copy contract applies is `CCS8566`.
5. **Layout settlement.** For each section, Baker settles the contiguous innermost axis, stride permutation, and tiling factors against the section's `PlatformContext` and any pins. Baker attaches them before publication as node-local codata and deliberately reified annotations ([Program Hypergraph §5](program-hypergraph.md#5-emission-transport)). `.fidproj` target sections and BAREWire boundary descriptors MAY pin a logical axis to a hardware axis (`SimdLane`, `WarpLane`, `NpuTile`, `FpgaPipelineStage`) or fix the innermost axis. Clef source types SHALL NOT carry layout annotations. A pin that conflicts with another pin or with platform capability is `CCS8565`.
6. **Target support.** The CPU/SIMD target uses the portable admitted-MLIR and BAREWire stride contract. GPU, MLIR-AIE and CIRCT sections validate pins (`CCS8565`) and stride contracts (`CCS8567`) at saturation.

**NOTE** The compiler options for signal axes and named tensors are `--preview:signal-axes` and `--preview:named-tensors`, respectively.

---

## 8. References

- "Doubling Down on DMM and DTS." SpeakEZ Technologies blog, January 2026.
- "Hyping Hypergraphs." SpeakEZ Technologies blog, August 2025.
- "Cache-Conscious Memory Management: CPU Edition." SpeakEZ Technologies blog, September 2025.
- "GPU Cache-Aware Compilation." SpeakEZ Technologies blog, September 2025.
- "Getting the Signal with BAREWire." SpeakEZ Technologies blog, December 2025.
- [ntu-types.md](ntu-types.md), NTU Type Nomenclature Specification.
- [platform-bindings.md](platform-bindings.md), Platform Bindings Specification.
- [program-hypergraph.md](program-hypergraph.md), PHG Architecture.
