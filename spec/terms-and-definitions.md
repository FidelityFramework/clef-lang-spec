---
title: "Terms and Definitions"
weight: 5
category: Process
status: normative
---

For the purposes of this specification, the following terms and definitions
apply. References identify the clauses that specify the corresponding
requirements.

## Process and conformance

**conforming implementation** — an implementation that satisfies all requirements of this specification applicable to it. Defined in [Conformance §3](conformance.md).

**conforming program** — a Clef program that violates no diagnosable rule of the language. Defined in [Conformance §4](conformance.md).

**normative** — imposing a requirement. **informative** — explanatory, imposing no requirement. The distinction is defined in [Conformance §2](conformance.md) and governs every clause and note.

**implementation-defined behavior**, **unspecified behavior**, **undefined behavior** — the three classes of behavior not fully fixed by this specification, defined and distinguished in [Behavior Classification](behavior-classification.md).

## Compiler architecture

**CCS (Clef Compiler Services)** — the front end that elaborates Clef source, builds and saturates the program graph, and discharges design-time obligations. Introduced in [Introduction](introduction.md).

**Composer** — the compiler that lowers the saturated graph through its middle end to target backends. Distinct from CCS (the front end) and from any one backend.

**target pathway** — a target-committing serialization pathway off the portable middle end; the point at which a target commitment is made and an artifact class is fixed. The LLVM pathway (CPU/MCU), the CIRCT pathway (FPGA), the MLIR-AIE pathway (NPU tile arrays), and the JSIR pathway (JavaScript) are target pathways. Defined in [Backend Lowering Architecture](backend-lowering-architecture.md).

**Alex** — Composer's passive witness component: it observes CCS/Baker-settled facts through the Huet zipper and composes Elements, Patterns and Witnesses. Source analysis and settlement belong to CCS/Baker; target-specific lowering belongs to Composer's backend. Introduced in [Backend Lowering Architecture](backend-lowering-architecture.md).

**Baker** — the source-owned elaboration and saturation engine whose nanopass ingredients and recipes settle semantics, numeric representations, declarations/ABI and proof premises in the PHG, retaining joint constraints, scope and the intermediate rewrite record.

**nanopass** — a pass of small, single-purpose scope. CCS/Baker nanopasses own source analysis, elaboration and settlement; target-specific lowering passes belong to Composer's backend.

**witness** — a component that consumes an enriched graph node and emits the lowered form (e.g. an `IntrinsicWitness`); witnesses pattern-match on graph structure, not on names.

## Program structure carriage

**source-location literal** — literal of type `int` for `__LINE__` or `string` for `__SOURCE_FILE__` and `__SOURCE_DIRECTORY__`, determined at compile time by the source position and any active line directive. See [Identifier replacements](lexical-analysis.md#identifier-replacements).

**`#nowarn` directive** — directive suppressing one or more active warning codes for the remainder of the source file. See [Warning suppression](lexical-analysis.md#nowarn).

**Program Hypergraph (PHG)** — immutable, revisioned graph of a program’s resolved entities, values and relationships. A directed hyperedge relates ordered occurrences of one or more participants. Each revision associates facts, premises, obligations and their supporting dependencies with the participants and contexts to which they apply. See [Program Hypergraph](program-hypergraph.md).

**information saturation** — derivation of information on a common graph revision by propagating changes to dependent inferences in rounds. A query reaches closure when all its transitive dependencies are accounted for and no enabled inference on them can add or change information. See [Saturation and Enrichment](program-hypergraph.md#3-saturation-and-enrichment).

**Program Semantic Graph (PSG)** — single-source restriction ($|I_f| = 1$) of the [Program Hypergraph](program-hypergraph.md), comprising nodes, structural containment, lexical references, attached types and node-local codata.

**coeffect** — context a computation requires, carried as codata on the graph beside the value (as distinct from an effect a computation produces). Representation selection, memory residency, and the quire allocation are carried as coeffects.

**codata** — data attached to a graph node and preserved through passes that do not touch it; the carriage mechanism for coeffects and inference results.

## Types and dimensions

**Native Type Universe (NTU)** — compile-time type system that associates width, range, memory region, access kind, alignment and lifetime with a type without introducing width-named numeric types or raw addresses into source. See [Native Type Universe](native-type-universe.md).

**width dimension** — name declared by a platform for the bit width of a hardware, ABI or atomic-carrier boundary. Examples include `Pointer` and `Register`. See [NTU Dimensional Architecture](ntu-dimensional-architecture.md).

**alignment** — compile-time constraint on the starting address of an object or field. `Natural` denotes the alignment of the settled type. `CacheLine` and `Page` denote the target's cache-line and page boundaries. See [Alignment dimension](ntu-dimensional-architecture.md#24-alignment-dimension).

**dimensional type** — a type carrying a dimension drawn from a finitely generated free abelian group of base dimensions with integer exponents. Defined across [Units of Measure](units-of-measure.md) and [NTU Dimensional Architecture](ntu-dimensional-architecture.md).

**dimensional type identity** versus **settled coeffects** — *dimensional type identity* covers the exact Tier-1 components of a type (physical/abstract unit of measure, memory space, and region), checked by equality during Hindley-Milner + DTS unification; *settled coeffects* are Tier-2 PHG codata carried beside the type (value ranges, derived widths, numeric representation, access permissions, bit-packed and columnar layouts, alignment, and escape class), discharged in decidable fragments (`QF_LIA`, `QF_BV`, `QF_LRA`, and DMM lattices) and transported to lowering ([Program Hypergraph §5](program-hypergraph.md#5-emission-transport)). Neither introduces dependent or value-indexed source types ([NTU Dimensional Architecture §7.2.1](ntu-dimensional-architecture.md#721-separation-from-dependent-and-refinement-type-systems)).

**dimension declaration**, **measure declaration** — the contextual `dimension` and `measure` declarations. A `dimension` names an element of the free abelian group of dimensions (`Length`, `Time`); a `measure` names a concrete unit (`m`, `km`) with a dimension given by the homomorphism $\dim$ from measures to dimensions, optionally related to another measure by an exact positive rational scale. Type, Dimension and Measure are disjoint parameter sorts. Defined in [Units of Measure](units-of-measure.md).

**scale graph** — the acyclic, coherent graph of exact positive rational scale relations between measures declared by `measure u : D = r * e`. Conversion between scale-related measures is explicit (`Measure.convert`); measures of one dimension without a connecting scale path are not convertible. Defined in [Units of Measure](units-of-measure.md#exact-rational-scale-graph).

**dimension** versus **range** — a value's *dimension* establishes its kind (e.g. *meters*); its *range* `[a, b]` establishes the concrete interval it occupies. Numeric selection takes the **range**, not the dimension, as its input. See [Numeric Selection §1](numeric-selection.md).

**grade** — the algebraic grade (scalar, vector, bivector, …) of a value in the geometric/Clifford algebra; a structural property the type system preserves.

## Foreign boundaries

**target section** — subgraph assigned to one compilation target, whose declared platform context determines the representations, layouts and memory spaces of that section. See [Platform Bindings](platform-bindings.md).

**transfer fidelity** — directional property of a numeric transfer between target sections, determined at compile time. Fidelity is `1.0` exactly when the destination covers the admitted source range and represents every admitted source value exactly. A transfer that covers the range but loses precision has fidelity below `1.0`. See [NTU Dimensional Architecture](ntu-dimensional-architecture.md).

**platform intrinsic** — system operation implemented directly by the selected target without a foreign binding declaration. See [Platform Bindings](platform-bindings.md).

**resource descriptor** — compile-time quotation of type `Expr<ResourceDescriptor>` associated with a foreign declaration, identifying the qualified release binding for an owned, nullable result. See [Platform Bindings](platform-bindings.md).

**foreign boundary** — an interface at which values enter or leave Clef's type universe. Each boundary confines its own absence sentinels to its boundary conversions and admits values inward only through declared conversions. The C instance is defined in [FFI Boundary Semantics](ffi-boundary.md); the JavaScript instance in [JavaScript Boundary Semantics](javascript-boundary.md).

**narrowing** — the sole elimination of a foreign dynamic value: a generated, schema-directed check converting the value to a declared Clef type, total over its input, returning `Result` with the failed premise identified on failure. Defined in [JavaScript Boundary Semantics §3.2](javascript-boundary.md).

**boundary grade** — the capability coeffect recording contact with the foreign pair (`JsValue`, `JsRef<'T>`), carried in signatures and composed in the lattice family; grade zero is proven freedom from foreign contact. Defined in [JavaScript Boundary Semantics §4](javascript-boundary.md). Unrelated to the algebraic **grade** above.

## Numeric representation

**`ParseError`** — closed value type representing a failure of numeric conversion from text. Its cases are `Empty`, `InvalidSyntax` and `Overflow`. See [Standard error types](error-handling.md#standard-error-types).

**representation** — the machine form chosen for a real value: a posit, an IEEE-754 float, or a fixed-point number. Selected from the value's range, per target. Defined in [Numeric Selection](numeric-selection.md).

**numeric selection** — the compile-time function choosing a real value's representation from its analyzed dimensional range. The real-valued counterpart of width inference.

**width inference** — the compile-time function sizing an integer from its value range. The integer counterpart of numeric selection. Defined in [Width Inference](width-inference.md).

**regime** — a classification of a value's range into a representation family (e.g. near-unity-taper, wide-dynamic), the categorical output of selection prior to a concrete representation.

**posit**, **b-posit** — a tapered-precision real representation (Gustafson); b-posit is the [bounded-regime variant](https://arxiv.org/abs/2603.01615). Precision is maximal near magnitude 1.0 and tapers toward the extremes.

**quire** — a wide fixed-point accumulator that holds a sum of products without per-step rounding, rounding once at final conversion; provides exact accumulation. Defined in [Numeric Selection §10.2](numeric-selection.md).

**coverage** — containment of the range of a value in the dynamic range of a representation. [Numeric Selection §2.1](numeric-selection.md) governs the exclusion of non-covering representations and the error for an empty coverage set.

## Memory and concurrency

**address-of expression** — expression `&e` that forms an `inref<'T>`, `byref<'T>` or `outref<'T>` passing reference to the storage of `e` without copying its contents. See [The AddressOf Operator](expressions.md#the-addressof-operator).

**reference cell** — record of type `ref<'T>` containing a single mutable field `contents` of type `'T`. See [Reference cells](expressions.md#reference-cells).

**atomic operation** — indivisible access to a shared storage location, subject to a specified memory ordering. See [Atomic Operations](atomic-operations.md).

**acquire operation** — an atomic load or read-modify-write with the ordering `Acquire`, `AcquireRelease` or `SeqCst`. See [Memory Fences](atomic-operations.md#memory-fences).

**release operation** — an atomic store or read-modify-write with the ordering `Release`, `AcquireRelease` or `SeqCst`. See [Memory Fences](atomic-operations.md#memory-fences).

**chain (of an atomic write)** — the value written by an atomic write together with the values written by subsequent read-modify-write operations on the same cell, each reading the immediately preceding value without a gap. See [Memory Fences](atomic-operations.md#memory-fences).

**synchronizes with** — the cross-stream ordering relation established between a release operation or `fenceRelease` and an acquire operation or `fenceAcquire` when an acquire-side read observes a value in the release-side write's chain. Defined in [Memory Fences](atomic-operations.md#memory-fences).

**happens before** — the transitive ordering relation induced by execution-stream order and the `synchronizes with` relation, constraining which values a load may observe and where a store sits in a cell's write order. Defined in [Memory Fences](atomic-operations.md#memory-fences).

**escape class** — the classification (e.g. stack-scoped, closure-capture, return-escape, by-ref-escape) of where an allocation's lifetime reaches, determining its placement. Defined in [Memory Regions](memory-regions.md) and [Access Kinds](access-kinds.md).

**arena** — a region whose entire contents are reclaimed as a unit when its owner (e.g. an actor) terminates.

**actor** — a unit of concurrency with private state, a single logical thread, and no shared mutable state; communication is by message only. The Clef actor execution is realized by **Olivier** (the actor runtime) under **Prospero** (the supervisor), with dispatch by **Ariel** (the scheduler).

**wait-for edge** — a directed edge from a caller to a possible callee whose reply the caller awaits in a synchronous call. Acyclicity of the represented relation excludes circular waits through those dependencies ([Synchronous RPC and Wait Classification](synchronous-rpc-liveness.md)).

**scheduler** — the component that selects which ready actor executes next and delivers each resume; realized by **Ariel** under the contract supervision takes as premises: fairness, turn discipline, control-plane immunity, admission, and determinism. Defined in [Scheduler Contract](scheduler-contract.md).

**turn** — the execution of an actor from one scheduling event (a resume) to its next suspension, completion, or fault; the unit of dispatch, run to completion. Defined in [Scheduler Contract](scheduler-contract.md).

## Verification

**tier** — an organizational level of the verification architecture. Tier 1 covers admitted structural inference; Tier 2 covers local analysis and supported solver fragments, including `QF_LIA`, `QF_LRA` and `QF_BV`; Tier 3 covers parameterized domain and system theorem applications, including supported concurrent, distributed, termination and probabilistic results; Tier 4 covers relational judgments about executions, distributions or realizations. Each procedure has its own admitted domain and checking requirements. A tier does not by itself establish decidability, a latency bound or a trusted computing base. Evidence composition across tiers follows [Conformance §6.1](conformance.md#61-verification-evidence-and-composition).

**boundary representation** — a concrete target numeric representation declared at an external boundary (FFI descriptor, wire schema, MMIO register, or platform description), where the selection objective acts as a coverage checker rather than a free chooser. Defined in [Numeric Selection §5](numeric-selection.md) and [NTU Types](ntu-types.md).
