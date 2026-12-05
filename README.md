# Clef Language Specification

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

**The normative specification for the Clef programming language.**

`main` is the canonical development branch. The
[clef-lang-site](https://forge.spkez.dev/FidelityFramework/clef-lang-site)
repository imports its `spec/` directory through Hugo Modules and publishes the
[language specification](https://clef-lang.com/spec/draft/). The former `fidelity` branch
has been consolidated into `main`; Git history and existing tags are retained.
The inherited MkDocs/GitHub Pages publishing path has been retired.

## Table of Contents

- [Overview](#overview)
- [The Fidelity Framework](#the-fidelity-framework)
- [Specification Flow](#specification-flow)
- [Why clef-lang-spec Defines Explicit Native Semantics](#why-clef-lang-spec-defines-explicit-native-semantics)
- [Core Native Representations](#core-native-representations)
- [Key Semantic Additions](#key-semantic-additions)
- [The Absorption Model](#the-absorption-model)
- [Document Organization](#document-organization)
- [Normative Language](#normative-language)
- [Contributing](#contributing)

## Overview

`clef-lang-spec` defines the normative language semantics for [Clef](https://forge.spkez.dev/FidelityFramework/clef) and the Clef Compiler Service (CCS). Clef is a standalone, natively compiled functional language in the ML family with explicit, deterministic definitions for type layouts, width and range inference, memory regions, lifetime verification, and portable MLIR lowering across CPUs, GPUs, NPUs, FPGAs, and freestanding substrates.

## The Fidelity Framework

`clef-lang-spec` is part of the **Fidelity** native compilation ecosystem:

| Project | Role |
|---------|------|
| **[Clef](https://forge.spkez.dev/FidelityFramework/clef)** | Clef Compiler Service (CCS): parsing, type/range inference, PSG and PHG construction |
| **[Composer](https://forge.spkez.dev/FidelityFramework/Composer)** | AOT compiler: consumes PSG/PHG → portable MLIR → target backend |
| **[Alex](https://forge.spkez.dev/FidelityFramework/Alex)** | Nanopass witness lowering and MLIR emission |
| **[BAREWire](https://forge.spkez.dev/FidelityFramework/BAREWire)** | Binary encoding, memory mapping, zero-copy IPC, and buffer contracts |
| **[Farscape](https://forge.spkez.dev/FidelityFramework/Farscape)** | C/C++ header parsing and descriptor generation for native library bindings |
| **clef-lang-spec** | Clef language specification (this repository) |

The name "Fidelity" reflects the framework's core mission: **preserving type, range, and memory safety** from source code through portable MLIR emission to native execution without opaque backend rewriting.

## Specification Flow

```
┌────────────────────────────────────────────────────────────────┐
│                      Specification Flow                         │
│                                                                 │
│   clef-lang-spec              Clef               Composer       │
│   ┌───────────┐            ┌───────────┐        ┌───────────┐  │
│   │           │  specifies │           │  feeds │           │  │
│   │ NORMATIVE │───────────▶│   CCS     │───────▶│   Alex    │  │
│   │   RULES   │            │ (PSG/PHG) │        │  (MLIR)   │  │
│   └───────────┘            └───────────┘        └───────────┘  │
│        │                         │                    │         │
│        │                         │                    │         │
│   "Strings SHALL            Implements            Emits thin    │
│    be UTF-8 views"        type/range proofs      portable MLIR  │
│                                                                 │
└────────────────────────────────────────────────────────────────┘
```

- **clef-lang-spec** (this repository): Defines WHAT Clef means.
- **Clef (CCS)**: Implements parsing, type/range/lifetime solving, and PSG/PHG construction.
- **Composer / Alex**: Lowers settled graphs into thin, generalizable portable MLIR and emits target code without opaque backend optimization or C drivers.

## Why clef-lang-spec Defines Explicit Native Semantics

Managed language specifications defer representation and lifetime semantics to a virtual machine runtime. Native compilation has no runtime to defer to, so `clef-lang-spec` defines every layer explicitly:

- **Memory Allocation and Regions**: Where values live (`Stack`, `Arena`, `Sram`, `Flash`, `Peripheral`) and when storage is reclaimed.
- **Data Layout**: Deterministic field ordering, alignment, padding, and discriminated union tag widths.
- **Range-Driven Width Selection**: Source integers (`int`) and reals (`float`) carry no fixed bit-width suffixes; CCS infers exact physical widths from hypergraph range proofs bounded by the target `.fidproj` platform contract (`word_size`).
- **Ownership and Lifetime**: Compile-time verification that views, closures, and foreign buffers never outlive their backing storage.
- **Zero-Magic Lowering**: Portable MLIR emission with transparent middle-end lowering and direct code generation (`LLVMCodeGenLevelNone`, zero C drivers).

## Core Native Representations

```fsharp
let greeting = "Hello, World!"
let maybeValue = Some 42
let numbers = [| 1; 2; 3 |]
```

| Clef Source | Native Type | Representation |
|-------------|-------------|----------------|
| `"Hello"` | `string` | Immutable UTF-8 `memref<?xi8>` view |
| `Some 42` | `option<int>` | Stack-allocated inline tagged union (`None = 0`, `Some = 1`), null-free |
| `[| 1; 2; 3 |]` | `array<int>` | `memref<?xT>` view with contiguous elements and explicit extent |
| `42` | `int` | Width-free integer kind; physical width settled from hypergraph range proofs |

## Key Semantic Additions

### Ownership and Borrowing

- Every allocation has an established lifetime class (`scope-bounded`, `region-bounded`, `program-lifetime`, or dynamic where supported).
- Borrowed views (`Span<'T>`, `ReadOnlyView<'T>`, `string`) cannot outlive their backing storage.
- Escape and lifetime discipline is verified at compile time with zero garbage collection.

### Memory Regions

| Region | Use Case | Volatile | Cacheable |
|--------|----------|----------|-----------|
| `Stack` | Thread-local, automatic lifetime | No | Yes |
| `Arena` | Bulk allocation, batch deallocation | No | Yes |
| `Peripheral` | Memory-mapped I/O | Yes | No |
| `Sram` | General-purpose RAM | No | Yes |
| `Flash` | Read-only program memory | No | Yes |

### Access Kinds

Access permissions are inferred and checked on the Program Hypergraph (`used ⊆ permitted` in 2-bit `QF_BV`, `CCS8020`–`CCS8022`), with explicit conversion nodes when narrowing or forwarding restricted capabilities at boundaries and explicit contracts for Farscape/BAREWire FFI and `Mmio` device grants:

| Kind | Read | Write | CMSIS |
|------|------|-------|-------|
| `Neither` | No | No | — |
| `ReadOnly` | Yes | No | `__I` |
| `WriteOnly` | No | Yes | `__O` |
| `ReadWrite` | Yes | Yes | `__IO` |

### Deterministic Cleanup

Resources are released deterministically at lexical or region scope exit without exceptions or garbage collection.

### Device Grants and MMIO

Hardware registers are declared via `DeviceRegion`, `DeviceRegister`, `DeviceMapping`, and `DeviceGrant` contracts and accessed through opaque `Mmio.bind8/16/32` handles — zero raw addresses and zero pointer arithmetic:

```fsharp
let status = Mmio.bind32 "gpio" "idr"    // ReadOnly grant
let control = Mmio.bind32 "gpio" "moder" // ReadWrite grant
let current = Mmio.read32 status
Mmio.write32 control (current ||| 1)
```

## The Absorption Model

Clef defines its core types (`int`, `float`, `bool`, `char`, `string`, `option<'T>`, `Result<'T, 'E>`, `array<'T>`, `list<'T>`, `seq<'T>`) **intrinsically** inside CCS rather than discovering them from external managed assemblies:

- Type resolution requires no external managed assemblies or runtime metadata.
- SRTP constraints resolve statically against built-in and declared witnesses.
- All diagnostics carry `CCS`-prefixed codes.

## Document Organization

The specification lives in the `spec/` directory. Canonical chapter ordering is defined in [`spec/Catalog.json`](spec/Catalog.json).

### Front Matter

| Document | File | Description |
|----------|------|-------------|
| Front Matter | `spec/front-matter.md` | Title, copyright, version |
| Change Process and Specification Management | `spec/change-process-management.md` | Normative change procedure |
| Scope | `spec/scope.md` | Coverage and implementation boundary |
| Normative References | `spec/normative-references.md` | Referenced requirements |
| Terms and Definitions | `spec/terms-and-definitions.md` | Specification terminology |
| Conformance | `spec/conformance.md` | Implementation and program conformance |
| Behavior Classification | `spec/behavior-classification.md` | Implementation-defined, unspecified, and undefined behavior |

### Specification Chapters (Canonical `Catalog.json` Order)

| # | Chapter | File |
|---|---------|------|
| 1 | Introduction | `spec/introduction.md` |
| 2 | Program Structure | `spec/program-structure.md` |
| 3 | Lexical Analysis | `spec/lexical-analysis.md` |
| 4 | Basic Grammar Elements | `spec/basic-grammar-elements.md` |
| 5 | Lexical Filtering | `spec/lexical-filtering.md` |
| 6 | Types and Type Constraints | `spec/types-and-type-constraints.md` |
| 7 | Type Representation Architecture | `spec/type-representation-architecture.md` |
| 8 | Clef Type Universe Specification | `spec/native-type-universe.md` |
| 9 | Native Type Mappings | `spec/native-type-mappings.md` |
| 10 | NTU Type Nomenclature Specification | `spec/ntu-types.md` |
| 11 | NTU Dimensional Type Architecture | `spec/ntu-dimensional-architecture.md` |
| 12 | Units of Measure | `spec/units-of-measure.md` |
| 13 | Grade Discipline | `spec/grade-discipline.md` |
| 14 | Special Attributes and Types | `spec/special-attributes-and-types.md` |
| 15 | Type Definitions | `spec/type-definitions.md` |
| 16 | Expressions | `spec/expressions.md` |
| 17 | Patterns | `spec/patterns.md` |
| 18 | Namespaces and Modules | `spec/namespaces-and-modules.md` |
| 19 | Namespace and Module Signatures | `spec/namespace-and-module-signatures.md` |
| 20 | Error Handling | `spec/error-handling.md` |
| 21 | Program Semantic Graph | `spec/program-semantic-graph.md` |
| 22 | Program Hypergraph | `spec/program-hypergraph.md` |
| 23 | Closure Representation | `spec/closure-representation.md` |
| 24 | Lazy Value Representation | `spec/lazy-representation.md` |
| 25 | Discriminated Union Representation | `spec/discriminated-union-representation.md` |
| 26 | Sequence Expression Representation | `spec/seq-representation.md` |
| 27 | Delimited Continuation Representation | `spec/dcont-representation.md` |
| 28 | Sequence Operations Representation | `spec/seq-operations-representation.md` |
| 29 | List Operations Representation | `spec/list-operations-representation.md` |
| 30 | Map Representation | `spec/map-representation.md` |
| 31 | Set Representation | `spec/set-representation.md` |
| 32 | Option Operations Representation | `spec/option-operations-representation.md` |
| 33 | Incremental Computation | `spec/incremental-computation.md` |
| 34 | Observable Computation | `spec/observable-computation.md` |
| 35 | Reactive Signals | `spec/reactive-signals.md` |
| 36 | Width Inference | `spec/width-inference.md` |
| 37 | Numeric Selection | `spec/numeric-selection.md` |
| 38 | Rounding and Directed Rounding | `spec/rounding.md` |
| 39 | Memory Regions | `spec/memory-regions.md` |
| 40 | Access Kinds | `spec/access-kinds.md` |
| 41 | Modular Blob Storage | `spec/modular-blob-storage.md` |
| 42 | Credential Authority | `spec/credential-authority.md` |
| 43 | Namespace Storage | `spec/namespace-storage.md` |
| 44 | Cryptography and Bits Intrinsic Modules | `spec/intrinsics-cryptography-bits.md` |
| 45 | Program Structure and Execution | `spec/program-structure-and-execution.md` |
| 46 | Atomic Operations and Memory Ordering | `spec/atomic-operations.md` |
| 47 | Synchronous RPC and Wait Classification | `spec/synchronous-rpc-liveness.md` |
| 48 | Scheduler Contract | `spec/scheduler-contract.md` |
| 49 | Platform Bindings and System Intrinsics | `spec/platform-bindings.md` |
| 50 | Platform Predicates Specification | `spec/platform-predicates.md` |
| 51 | ClefExpr: CCS Typed Expression Representation | `spec/clef-expr.md` |
| 52 | Inference Procedures | `spec/inference-procedures.md` |
| 53 | Inference: Application Resolution | `spec/inference-application-resolution.md` |
| 54 | Inference: Constraint Solving | `spec/inference-constraint-solving.md` |
| 55 | Inference: Name Resolution | `spec/inference-name-resolution.md` |
| 56 | Inference: Supplementary | `spec/inference-supplementary.md` |
| 57 | Backend Lowering Architecture | `spec/backend-lowering-architecture.md` |
| 58 | FFI Boundary Semantics | `spec/ffi-boundary.md` |
| 59 | Interactive Development | `spec/interactive-development.md` |
| 60 | JavaScript Boundary Semantics | `spec/javascript-boundary.md` |

## Normative Language

Requirements, recommendations, and permissions use the verbal forms defined in
[Conformance §2](spec/conformance.md):

- **SHALL**: Requirement
- **SHALL NOT**: Prohibition
- **SHOULD** and **SHOULD NOT**: Recommendation
- **MAY**: Permission

Example:
> NORMATIVE: String literals SHALL have type `string` (immutable UTF-8 `memref<?xi8>` view).

## Contributing

Specification changes require:
1. Discussion of semantic implications
2. Coordination with CCS implementation
3. Validation via Composer compilation

Changes to normative sections must include:
- Rationale for the change
- Impact analysis on existing code
- Implementation plan for CCS and Composer

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Contact

`clef-lang-spec` is developed by [SpeakEZ Technologies](https://speakez.tech) as part of the Fidelity native compilation framework.

---

*The rules governing Clef semantics and implementation conformance.*
