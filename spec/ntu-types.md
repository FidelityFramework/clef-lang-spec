---
title: "NTU Type Nomenclature Specification"
weight: 140
category: Language
status: normative
---

## 1. Overview

The Native Type Universe (NTU) associates each value with compile-time facts
about width, range, representation, memory region, access kind, alignment
and lifetime. These facts are settled at saturation for each
[target section](ntu-dimensional-architecture.md#31-program-graph-sections).

The identity of a numeric type is its kind (`int` or `float`) and its exact
[measure](units-of-measure.md). Its width and representation are coeffects
selected from the target's declared representations using the value's
analysed range enclosure. See [Width Inference](width-inference.md) and
[Numeric Selection](numeric-selection.md).

### 1.1 Core Principle

CCS checks type identity, propagates ranges and checks boundary coverage
against the [platform declarations](platform-bindings.md#platform-descriptor).
The witness consumes the settled facts (§3.3).

## 2. NTU Type Categories

### 2.1 Width Dimensions and the Width Coeffect

A `WidthDimension` names a bit width declared by the target platform.
The implementation shall use `Selected` widths for interior numeric values.
It shall use `Resolved` dimensions only at hardware, ABI and atomic-carrier
boundaries, as specified in [NTU Dimensional Architecture §2.1](ntu-dimensional-architecture.md#21-width-dimension).

**NOTE**  [Width and representation inference](/docs/design/types/bcl-to-ntu/#from-erased-width-to-inferred-width-and-representation) describes how the target's offerings affect the result.

```clef
/// A width dimension is a name the platform description declares
/// (ntu-dimensional-architecture.md §7.1). CPU descriptions declare
/// Pointer and Register; a fabric binding declares its port widths.
type WidthDimension = WidthDimension of name: string

/// The width coeffect on a numeric node. Never written in source.
type NTUWidth =
    | Selected of bits: int           // from the analysed range, among the declared representations
    | Resolved of WidthDimension      // hardware, ABI or atomic-carrier boundary
```

**Supervision fields.** The slot, generation, discriminant and mailbox-index fields of [Prospero Supervision §4](prospero-supervision.md) are plain `int` whose width is the `Selected` coeffect settled from the build manifest's capacities (`i4` on a fabric target through `i32` on a cloud target). `Resolved (WidthDimension ...)` applies to them only where they are placed inside an atomic, ABI or hardware carrier word; the carrier has the declared dimension, and the field keeps its selected width inside it.

### 2.2 The Numeric Kinds

| Kind | Clef | Dimension | Width / representation | MLIR type |
|------|------|-----------|------------------------|-----------|
| integer | `int` | `int<m>` | the smallest declared integer representation covering the analysed range; exactly the range's width on fabric; signed only when the range is negative somewhere | `i<w>` from the node |
| real | `float` | `float<m>` | the argmin of [Numeric Selection §2](numeric-selection.md) over the declared real representations covering the range; unobservable ranges are refused uniformly at commitment ([Numeric Selection §6](numeric-selection.md)) | `f32`, `f64`, a posit or fixed-point format, from the node |

The spellings `int8`, `int16`, `int32`, `int64`, `uint8`, `uint16`, `uint32`,
`uint64`, `byte`, `sbyte`, `uint`, `nativeint`, `unativeint`, `float32`,
`single`, `double`, `float64` and `Posit8`…`Posit64` do not name Clef types
(`CLEF3024`). The suffixes `L`, `u`, `uy`, `s`, `n` and `f` give `CLEF2006`.
An unannotated numeric literal `v` has type `int` or `float` at measure `1`
and point range `[v, v]`.

### 2.3 Pointer and Semantic Types

| NTU Type | Semantic Meaning | Resolution |
|----------|------------------|------------|
| `NTUptr` | Native pointer to type T, held by a handle | Pointer dimension |
| `NTUfnptr` | Native entry with no ordinary closure environment | Portable function type from its settled contract; code-address width only at admitted target-boundary realization |
| `NTUsize` | Size type (unsigned, pointer-width) | Pointer dimension |
| `NTUdiff` | Pointer difference (signed, pointer-width) | Pointer dimension |

An address is not an integer the program does arithmetic on ([FFI Boundary §1](ffi-boundary.md)): it exists only behind opaque handles (`Mmio`, `CHandle<'T>`) and `memref`-backed views (`View<'T>`, `ReadOnlyView<'T>`), with raw pointers materializing strictly below the portable witness boundary in target backends. An integer of the platform's pointer width crossing an ABI is `int` at a boundary whose declared representation is the description's `Pointer` width.

## 3. Type Identity, Range and Width

### 3.1 Type Identity (CCS)

Numeric type identity requires equal kind and equal measure.

```
int<1>     = int<1>          // same kind, same dimension
float<m>   ≠ float<s>        // dimension mismatch, CCS8040
int<1>     ≠ float<1>        // kind mismatch, CLEF3049
```

Identity in the [measure group](units-of-measure.md#dimension-homomorphism) is exact.
For example, `float<km>` ≠ `float<m>` and `float<km/m>` ≠ `float<1>`
(`CCS8040`) even where the dimensions agree. Changing scale requires an explicit
`Measure.convert`. Its exact rational factor scales the propagated range.
Neither selected width nor representation contributes to type identity.

Integers of different analysed ranges have the same kind. At an arithmetic
operation the result range determines the result width.

```clef
let add (x: int) (y: int) = x + y          // one kind; the result's width is the result range's
let a = 1 + 100000                         // range [100001, 100001]
```

### 3.2 The Range (CCS propagates; Alex reads)

CCS assigns each numeric node a range enclosure. Literals give point ranges,
arithmetic propagates intervals, comparisons bound branches, and declared
input bounds constrain parameters. Loops use widening. A parameter's range
includes the join over its call sites. See [Width Inference §2](width-inference.md)
and [Numeric Selection §2](numeric-selection.md). The diagnostics for an
unbounded integer range and an unobservable real range are specified in §9.1.

### 3.3 Width Is Never Erased by the Checker

At saturation the implementation shall publish the width, range enclosure,
alignment, memory region, access kind and representation on the Program
Hypergraph (PHG) with their value identities, context and premises. Once
settled, the implementation shall preserve these coeffects through witness
emission. It shall not erase, weaken or recompute them downstream.

Each subsequent transformation shall preserve the correspondence of those
facts to the resulting operations or recheck the affected property under
[Conformance §6](conformance.md#6-the-preservation-obligation-through-lowering).
A recheck does not authorize a new choice of representation. The implementation
may release source type structure after its consumers are satisfied and the
required correspondence and preservation evidence have been retained.
It shall retain source associations required for emitted debug metadata.

## 4. Mapping to Clef Source Types

| Clef source | CCS internal (NTUKind) |
|-------------|-------------------------|
| `int`, `int<m>` | `NTUint` with width selected from the range |
| `float`, `float<m>` | `NTUfloat`; representation selected from the range |
| `Mmio`, `CHandle<'T>` | `NTUptr` (opaque handle; no pointer arithmetic) |
| `bool`, `char`, `string`, `unit`, `decimal` | the non-numeric primitives |

Raw pointer types and pointer arithmetic are unavailable in Clef source.
The `NTUptr` representation is internal to the implementation.

<a id="41-developer-experience"></a>
### 4.1 Octet buffers

An octet buffer has an element range of `[0, 255]`. At the
[`Sys.write` boundary](platform-bindings.md#the-sys-module) it is a bounded
read-only view.

**EXAMPLE** For an octet buffer, the following call writes up to its full length.

```clef
let x = 42                                  // int, range [42, 42]
let arr = [1; 2; 3]                         // array<int>, element range [1, 3]
let write (fd: int) (buf: ReadOnlyView<int>) : int =
    Sys.write fd buf buf.Length
```

## 5. NTUKind Implementation

```clef
/// A width dimension is a name the platform description declares; the
/// well-known CPU names are Pointer and Register (ntu-dimensional-architecture.md §7.1).
type WidthDimension = WidthDimension of name: string

/// The width coeffect; never written in source.
type NTUWidth : requireQualifiedAccess =
    | Selected of bits: int
    | Resolved of WidthDimension

/// NTU (Native Type Universe) kinds.
type NTUKind : requireQualifiedAccess =
    | NTUint                  // the integer kind; width from the range
    | NTUfloat                // the real kind; representation from the range
    // Pointer types (width = Pointer, implicit)
    | NTUptr | NTUfnptr | NTUsize | NTUdiff
    // Special types
    | NTUstring | NTUbool | NTUchar | NTUunit | NTUdecimal
    | NTUlazy | NTUseq
    // Collection types
    | NTUarray | NTUlist | NTUmap | NTUset
    // Compound value types
    | NTUuuid | NTUdatetime | NTUtimespan
```

### 5.1 PlatformContext

**EXAMPLE** This platform context uses the declared width names as keys, as in [NTU Dimensional Architecture §4.1](ntu-dimensional-architecture.md#41-width-context).

```clef
type PlatformContext = {
    PlatformId: string
    /// The width dimensions the description declares, by declared name (bits)
    Dimensions: Map<WidthDimension, int>
    /// The representations the description offers, by name: family, bits, exact range,
    /// capability (native | emulated | unavailable), boundary semantics (wrap | saturate | exact)
    Representations: Map<string, NumericRepresentation>
    PointerAlign: int
    PlatformLibraryPath: string option
    Predicates: Map<PlatformPredicate, bool>
    FreestandingStartup: FreestandingStartup option
}
```

Both maps are filled once, at saturation, from the platform description compiled into the graph (a quotation or a plain record, read structurally: [Platform Bindings](platform-bindings.md)).
If the platform description omits a required width dimension, CCS shall report
`CCS8203` at the site of use. If the platform does not offer a declared
boundary representation, CCS shall report `CCS8204` at that site. In either
case, CCS shall not supply a default (see the [diagnostic code table](error-handling.md#diagnostic-code-table)).

## 6. Unification Rules

### 6.1 Kind and Dimension Unify; Range Is Propagated

```
unify(int<1>, int<1>)                 = Success
unify(float<m s^-1>, float<'u>)       = Success, 'u := m s^-1
unify(float<m>, float<s>)             = Error(CCS8040)
unify(int<1>, float<1>)               = Error(CLEF3049)
unify(NTUptr<int>, NTUptr<float>)     = Error(TypeMismatch)
```

The range is independent of `unify`. CCS propagates it forward to a least fixed point and checks containment at each range declaration ([Numeric Selection §3.4](numeric-selection.md)).

### 6.2 No Conversion

Representation selection uses the range at each use. Explicit arithmetic can
reduce the range or change the numeric kind ([Width Inference §7](width-inference.md)).

**EXAMPLE** For a non-negative integer `x` and an integer `v`, the following
expressions have the indicated ranges.

```clef
let lo = x % 256              // range [0, 255]: an 8-bit representation is selected
let s  = clamp 0 255 v        // range [0, 255], saturating by construction
let n  = truncate 3.7         // real to integer, range [3, 3]
let r  = float n              // integer to real, exact
```

A boundary whose declared representation does not cover the range gives
`CLEF3064`. The implementation shall not silently truncate, wrap or saturate a
value to satisfy the boundary. Warning policy cannot authorize failed coverage.
Cross-section transfers also satisfy the [directional fidelity requirements](ntu-dimensional-architecture.md#33-barewire-as-reconciliation-layer).
[Numeric Selection §10.5](numeric-selection.md#105-capacity-error-and-decomposition-obligations)
specifies the separate obligations for real transfers and fixed-point rescaling.

## 7. Platform Description Resolution

### 7.1 Resolution Flow

```mermaid
flowchart TB
    Src["Clef source (int, float&lt;m&gt;, int&lt;m&gt;)"]
    Elab["CCS Elaboration<br/>kind and dimension inferred and unified; literals seed point ranges"]
    Sat["CCS Saturation (per section)<br/>ranges propagated to fixed point; widths/representations selected<br/>from PlatformContext; boundaries coverage-checked"]
    PHG["PHG<br/>kind, dimension, range, width, and representation as coeffects"]
    Alex["Alex<br/>reads width and representation from the node, emits MLIR type"]
    MLIR["MLIR<br/>i30 (fabric counter), i64 (x86_64 word boundary), i32 (ARM32)"]
    Src --> Elab --> Sat --> PHG --> Alex --> MLIR
```

### 7.2 The Declaration

The description declares its widths by name and its representations with family, bits, exact range, capability and boundary semantics, inside a quotation or a plain record ([Platform Bindings, Platform Descriptor](platform-bindings.md)):

```clef
let platform: Expr<PlatformDescriptor> = <@
    { ...
      Widths = [ { Name = "Pointer"; Bits = 64 }; { Name = "Register"; Bits = 64 } ]
      Representations = [ //{ each offered representation }// ] }
@>
```

## 8. MLIR Mapping

The middle end (Alex) emits only portable dialect types (`func`, `scf`, `arith`, `memref`, `index`) and commits to no target. A width in MLIR is a statement of what the computation requires, read from the node; it is not a claim about what any device provides.

| NTU form on the node | MLIR type |
|---|---|
| `NTUint`, width `w` selected from the range | `i<w>` |
| `NTUint`, `Resolved d` at a boundary | `i<Dimensions[d]>` of the section |
| `NTUfloat`, a selected representation | the format numeric selection recorded (`f32`, `f64`, a posit width, a fixed-point format) |
| `NTUptr`, `NTUsize`, `NTUdiff` | `index` |
| `NTUfnptr` | The settled native signature's portable function type; an address only through admitted target realization at the boundary ([FFI Boundary §3](ffi-boundary.md)) |

The backend legs realise that intent differently and neither the annotation nor this chapter records the difference: the LLVM leg holds an `i<w>` in the register the selected representation occupies; the CIRCT leg realises exactly `w` flip-flops. Before emission, CCS settles the extension of an operand to a wider representation on the PHG. The extension is `extui` for a non-negative range and `extsi` otherwise. `index` is platform-sized on every leg.

## 9. Conformance Requirements

### 9.1 CCS Requirements

1. CCS shall determine numeric type identity from kind and measure alone.
2. CCS shall derive interior width and signedness from the analysed range and
   declared representations (§2.1).
3. CCS shall reject a width-named numeric type (`CLEF3024`) or a width-bearing
   literal suffix (`CLEF2006`).
4. CCS shall check every declared boundary for coverage and report `CLEF3064`
   where coverage fails.
5. At representation commitment CCS shall reject a reachable integer with an
   unbounded range (`CLEF3065`) or a reachable real with an unobservable range
   (`CLEF3067`). It shall not substitute a default representation.
6. CCS shall preserve the settled coeffects specified in §3.3.

### 9.2 Alex Requirements

Alex shall read the settled coeffects and emit the corresponding MLIR type
consistently at each occurrence. It shall not compute a width, choose an
extension, insert a conversion or consult a platform context during emission.

## 10. Related Specifications

- [Platform predicate semantics](platform-predicates.md)
- [Native type mappings](native-type-mappings.md)
- [Native type universe](native-type-universe.md)
- [Width inference](width-inference.md), [numeric selection](numeric-selection.md) and [rounding](rounding.md)
