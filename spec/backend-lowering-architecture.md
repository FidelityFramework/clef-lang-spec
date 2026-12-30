---
title: "Backend Lowering Architecture"
weight: 660
category: Compiler
status: normative
---

## Informative References

- [*Coexponential Exploration in the Clef Programming Language*](https://arxiv.org/abs/2610.12911), §§10.2–10.7, covers contextual refinement, proof transport and differential reuse for stateful services across native targets. The proofs retain operation, scheduling and delivery obligations.
- [*Decidable by Construction*](https://arxiv.org/abs/2603.25414), §6.2, states the conditions for composing evidence across reasoning modes and lowering.
- [*The Program Hypergraph*](https://arxiv.org/abs/2603.17627), §§2.4 and 4, describes the transport of constraints on participants, capacity, routing and synchronization.

---

## 1. Overview

Baker settles source semantics and the requirements of the selected platform. Alex witnesses those facts through the Huet zipper using Elements, Patterns and Witnesses appropriate to the platform and backend. The backend realizes the resulting portable MLIR expression and preserves the required information.

## 2. Portable Middle End, Target-Committing Backend

The following sequence identifies the stage at which a construct takes its target-specific form.

```mermaid
flowchart LR
    Src["Clef Source"] --> CCS["CCS / Baker"]
    CCS --> PHG["Settled PHG"]
    PHG --> Alex["Alex"]
    Alex --> MLIR["Admitted Portable MLIR"]
    MLIR --> Target["Target Pathway"]
    Target --> Art["Artifact"]
    CCS -. "selected platform and correlated evidence" .-> Target
```

| Target | Backend pathway | Artifact |
|---|---|---|
| CPU, WebAssembly, MCU | LLVM | Target binary |
| FPGA | CIRCT | Bitstream |
| NPU tile array | MLIR-AIE | NPU binary |
| JavaScript | JSIR | JavaScript module |

The portable operations shall carry widths determined by the settled hypergraph ranges and layouts. Each pathway shall receive the complete relevant expression and its correlated graph facts. It shall not reconstruct source semantics from the operation stream. Operations such as `llvm.*` and CIRCT hardware operations belong only to the declared target pathway.

**NOTE**  The example in [Why Clef Fits MLIR](/docs/design/structure-and-performance/why-clef-fits-mlir/#what-mlir-adds) illustrates how a suspended computation retains control structure.

### 2.0 Prohibition on Opaque Backend Optimization and C Drivers

Composer may optimize its portable middle-end MLIR under proof-preservation contracts. Each transformation shall be visible to Clef and checked against the settled hypergraph facts. After handoff, the target serializer shall compile the supplied form without opaque rewriting or optimization passes. On the LLVM pathway, object emission shall run with `LLVMCodeGenLevelNone` and shall not invoke LLVM optimization pipelines (`opt`).

The toolchain shall invoke object emission and native linking directly. It shall not invoke a C compiler driver (`clang`, `gcc`, `cc` or `cl.exe`) to compile, lower or link Clef output. Target realization shall preserve all source observables and proof premises required by the applicable contracts.

### 2.1 Portable Dialects

The following dialects form the baseline vocabulary.

| Dialect | Purpose | Operations |
|---------|---------|------------|
| `func` | Function structure | `func.func`, `func.call`, `func.return` |
| `scf` | Structured control | `scf.while`, `scf.for`, `scf.if`, `scf.index_switch` |
| `arith` | Arithmetic | `arith.addi`, `arith.constant`, `arith.cmpi` |
| `memref` | Memory and layout | `memref.alloca`, `memref.global`, `memref.load`, `memref.store` |
| `index` | Index/extent arithmetic, with eventual representation governed by the selected platform | `index.constant`, `index.casts` |

Operations are admitted per expression, selected platform/backend profile and witness form under §2.1.1. Extensions to the baseline include `math`, `affine`, `vector`, `tensor`, `async` and `cf`, subject to the same admission requirements. Coverage is established per operation and pathway, including for the baseline dialects.

**NOTE**  The article on [MLIR emission patterns](/docs/internals/mlir/hello-world-goes-native/#mlir-emission-patterns) gives examples of data access, control flow and stack allocation.

Structured `scf` and explicit-block `cf` forms can suit different profiles. Alex SHALL select an admitted form using Baker-settled relationships and the selected profile's requirements. A pathway may receive structured control and lower it to `cf` later; direct `cf` witnessing requires its own admission. There is no universal requirement to give every backend an identical dialect subset.

#### 2.1.1 Operation and Pathway Admission

An admission SHALL identify the source operation family, selected platform/backend profile and exact witness form, including operations, types, attributes, regions and successor relationships. It SHALL record:

1. The governing language contract and Baker nanopasses that establish the required graph facts, joint constraints, coeffects and proof premises.
2. The target capabilities and selection rule that make the form suitable, with declaration/quotation provenance and validity conditions. BAREWire, Fidelity.Platform, applicable Fidelity.UI expressions and program declarations contribute these facts through Baker.
3. Complete typed Elements/Patterns/Witnesses and the declared downstream consumer/pass sequence. Witnessing SHALL remain a passive observation through the Huet zipper; missing semantic prerequisites SHALL be reported, not reconstructed in Alex.
4. A carrier for every fact required downstream: an operation/type/attribute or an accessible correlated graph projection, retaining graph identity and proof correspondence through rewrites. Textual MLIR alone is sufficient only where it carries all facts required by that consumer.
5. Positive and negative source, graph, witness, verifier and backend acceptance evidence for the named scope, including relevant tool versions and target configuration. A verifier result alone SHALL NOT establish semantic preservation.

Numeric selection and arithmetic construction govern the choice and composition of `arith`, `math` and other admitted operations under [Numeric Selection §§10.3–10.5](numeric-selection.md#103-arithmetic-construction-contracts). A representation's availability alone does not establish operation eligibility. Witness forms and subsequent rewrites SHALL preserve required intermediate precision, scale, rounding, capacity, exceptional behavior and permitted decomposition. The accuracy-only selection objective remains unchanged; realization-cost comparison SHALL satisfy §10.4 of that chapter.

Parallel and suspended execution SHALL retain the blocking dependencies and classification of [Synchronous RPC and Wait Classification](synchronous-rpc-liveness.md), together with the target-specific progress, admission and assumption requirements of [Scheduler Contract](scheduler-contract.md). Numeric equivalence and concurrency progress are separately required. An `async` or control-flow operation SHALL NOT substitute for those graph relationships or establish them by its presence.

The operation/profile contract SHALL identify missing or inconsistent prerequisites and preserve their source provenance for design-time projection. Changing a depended-upon target fact invalidates its form-selection and preservation evidence.

### 2.2 Constructs Whose Realization Is a Target Commitment

Some constructs are expressed portably in the middle end and take a target-specific form only in the pathway. Each has a portable carrier consumed by the pathway's standard lowerings, without a deferred cast. Function values use the multi-value encoding of §4.

| Category | Portable middle-end carrier | Committed by the target pathway |
|----------|-----------------------------|------------------------------|
| Function values | `func.constant` / `func.call_indirect`; a closure is the pair `(fn, env)` (§4.2) | `llvm.mlir.addressof` / `llvm.call` (LLVM pathway); function table index (SPIR-V, WebAssembly); host function value (JSIR pathway) |
| Struct manipulation | `memref` of the settled layout | ABI struct access (per pathway) |
| Volatile MMIO | typed `Mmio` op held to the serializer | `llvm.inttoptr` + `llvm.store volatile` (LLVM pathway) |

## 3. Where a Target Commitment Happens

### 3.1 The Middle End Emits Portable Dialects For

- Every operation with no representation dependency on the target
- Directly-called functions (`func.func`, called by name)
- Structural control flow (branches, loops, conditions)
- Arithmetic and comparison
- Function values and closures, as the two-value pair `(fn, env)` (§4.2)

### 3.2 The Target Pathway Commits For

- The memory form of a function address — at the extern boundary, where a C API receives a callback ([FFI Boundary §3.2](ffi-boundary.md))
- Realizing heterogeneous structs (records, closures, unions) under their settled Clef layouts, or a separately declared native layout at an FFI crossing
- Operations with ABI implications (memory layout, alignment)
- Target intrinsics (syscalls, atomics, volatile MMIO)

Each pathway realizes these commitments with standard lowerings for the portable dialects (§4.3), without a resolution pass or plugin.

CCS and Baker shall perform source analysis, inference and semantic repair. Neither Alex preprocessing nor an MLIR semantic pass shall perform these tasks. Target-specific lowering belongs to Composer's backend.

## 4. Function Values in the Interior

A closure with captures uses the two SSA values of [Closure Representation §6.3](closure-representation.md#63-middle-end-encoding-and-lowering), a function value and an environment buffer. Its calling convention is settled before target realization.

<a id="41-why-no-commitment-is-deferred"></a>
### 4.1 Code and captured data

The environment is a byte buffer of captured data. The code is a named `func.func` symbol. The portable dialect provides `func.constant` as a first-class SSA value and `func.call_indirect` as its consumer. The pair `(fn, env)` crosses a function boundary as two parameters. No `memref` of function type is required. [Closure Representation §7](closure-representation.md) specifies the related interior forms using `func`, `memref` and `arith`.

### 4.2 The Multi-Value Encoding

A closure value is `(%fn : (memref<Exi8>, args...) -> ret, %env : memref<Exi8>)`, where `E` is the environment extent settled at saturation. Creation is `func.constant @lifted` plus the allocation the lifetime lattice selects ([Closure Representation §3.3](closure-representation.md)) and a `memref.store` of each capture at its literal offset through a static `memref.view`. Application is `func.call_indirect %fn(%env, args...)`; where the callee is known at saturation the form degenerates to `func.call @lifted(%env, args...)` with no function value at all.

There is no cast. `builtin.unrealized_conversion_cast` SHALL NOT appear in the middle end's output for any construct, and no target pathway resolves a closure form: each pathway receives standard `func` and `memref` operations that its standard lowerings already handle. A function held by an admitted aggregate resides as its [callable component](closure-representation.md#24-callable-components-in-aggregates): its environment view where present and, where its family has several alternatives, a finite selector. The code is reconstructed through portable control flow together with its own environment; it is never stored as data or cast. The published component rows retain formation, contract, lifetime and tag dependencies. Alex witnesses that settled selection and does not infer a missing alternative, environment or contract.

### 4.3 Realization on Each Pathway

Every pathway consumes the multi-value form with its standard lowerings, and none adds a pass:

- **CPU and MCU (LLVM).** `func.constant` → `llvm.mlir.addressof`; `func.call_indirect` → `llvm.call` through the function value; the environment `memref` → the pathway's memref lowering.
- **WebAssembly.** `func.constant` → a table index consumed by `call_indirect`; the environment lives in linear memory. The pair remains two values.
- **JSIR.** Under §4.5, the environment buffer is realized by the host closure and the pair collapses to the host function value.

**EXAMPLE** A capture-free [`Lazy<int>`](lazy-representation.md) with a settled `i32` result has the environment `{computed: i1, value: i32}`. A force site with a known callee calls `func.call @thunk(%env)` directly when the flag is clear. A site with a function operand uses `func.call_indirect`. Saturation establishes which form applies.

### 4.4 Target-Pathway Lowering Composition

Within a target pathway's internal serialization stage, standard dialect-conversion passes mechanically lower portable `func`, `scf`, `cf`, `arith`, and `memref` operations into the target's representation without altering Clef's settled control flow, memory placement, or proof obligations. Target-specific operations never appear in middle-end output.

### 4.5 Carrier Realization on Pathways Without Linear Memory

A portable `memref` represents a view of a storage block. A link carried by `index` denotes a bounded arena-relative offset. Pathways with linear memory realize the specified byte layouts and use target addressing for the accesses. A pathway without linear memory uses its own value model. JSIR, for example, uses host objects and function values.

1. **Access is realized per pathway.** Structured storage is reached through the access forms the middle end emits: the generated functions of [Discriminated Union Representation §10.2](discriminated-union-representation.md), field access over the storage carrier for records and tuples, capture reads for closures. A pathway realizes each access form in its own model: a byte-offset load on the LLVM pathway, a field select on the CIRCT pathway, a property access or a host-closure capture on the JSIR pathway.

2. **A pathway MAY read the graph.** The [Program Hypergraph](program-hypergraph.md) carries the program's type structure (field names, case identities, capture sets) as codata beside the portable IR, under the same discipline that carries blade support and escape classification ([Grade Discipline §3.3.1](grade-discipline.md)): read during lowering, absent from what is emitted. A pathway whose value model needs structural identity reads it from the graph during realization; the JSIR pathway needs property names where the LLVM pathway needs byte offsets.

A realization SHALL preserve the structural requirements of the representation chapters: construction, elimination, initialization, capture modes, case identity, and every other observable the chapter states. The layout figures of those chapters (sizes, offsets, alignment, tag width) bind only pathways that realize memory layouts. Each representation chapter whose realization on the JSIR pathway requires a decision carries a JSIR-pathway realization section stating it ([Discriminated Union Representation §10.2.2](discriminated-union-representation.md), [Option Operations Representation](option-operations-representation.md), [Closure Representation §6.4](closure-representation.md)).

## 5. Entry Point Example

For a native executable, the middle end shall emit `main` as an ordinary
`func.func`. The target pathway shall supply the entry and exit code
specified in [Entry Point Modes](program-structure-and-execution.md#entry-point-modes).

A hosted pathway runs with an operating system runtime. A freestanding
program receives control without a host runtime. Neither mode determines
the word size, allocator, C library or core count.

For a freestanding ELF image loaded by an operating system, the linker
takes the address of `_start`, which calls `main`. A bare-metal Cortex-M33
instead receives control at the reset-vector entry. There are no process
arguments or system calls and exit halts the processor.

The JSIR pathway shall emit the exported bindings of a JavaScript module.
The host invokes them under its [module convention](program-structure-and-execution.md#module-export-entry-jsir-pathway).
This pathway has no `_start`.

**EXAMPLE** A hosted x86-64 Linux entry point reads `argc` and `argv` from the stack and exits by a system call. The following fragment illustrates the target-specific operations.

```mlir
// Target pathway (x86-64 hosted) — committed dialect. NOT middle-end output.
llvm.func @_start() -> i32 {
    // Read argc/argv via inline asm — target-specific glue.
    %argc = llvm.inline_asm "mov (%rsp), $0", "=r" : () -> i64
    %argv = llvm.inline_asm "lea 8(%rsp), $0", "=r" : () -> !llvm.ptr

    // Call main — func.call, since main is the portable func.func.
    %result = func.call @main(%argc, %argv) : (i64, !llvm.ptr) -> i32

    // Exit syscall — target-specific glue.
    llvm.inline_asm has_side_effects "syscall", "..." %result : ...
    llvm.unreachable
}
```

## 6. Platform Configuration

A `.fidproj` file selects the platform for hypergraph width and range proofs. Its `word_size` bounds word-width and address-width obligations. The implementation shall diagnose any proof that cannot satisfy this boundary. For example, the Cortex-M33 freestanding target has `word_size = 32` and the following x86-64 target has `word_size = 64`.

```toml
[compilation]
target = "x86_64-unknown-linux-gnu"

[platform]
word_size = 64
endianness = "little"
```

The project and platform description establish the word size. This gives four-byte words on Cortex-M33 and eight-byte words on x86-64. Layouts and width-dependent operations follow the applicable declarations and settled ranges.

1. `Fidelity.Platform` supplies the target's `PlatformDescriptor`, checked for consistency against `.fidproj` `word_size` (`CCS8205` on conflict)
2. CCS/Baker settles hypergraph ranges, widths, [type layouts](type-representation-architecture.md), and intrinsic typing against that boundary, rejecting any unproven or out-of-range obligation
3. Alex emits portable MLIR with the settled widths on width-dependent operations
4. The target pathway mechanically realizes that portable IR for the selected target

The JSIR pathway takes no `word_size`: it realizes no byte layouts (§4.5), and its integer realization is specified in [Width Inference §8](width-inference.md). Its platform configuration specifies a host environment in place of an architecture triple, described by the managed-substrate descriptor of [Platform Bindings](platform-bindings.md).

## 7. Normative Requirements

1. **Portable middle end**: The middle end SHALL emit only admitted portable dialects (`func`, `scf`, `arith`, `memref`, `index`, and admitted extensions under §2.1.1), with width-dependent operations informed by settled hypergraph ranges and layouts. The middle end SHALL NOT emit `llvm.*`, `builtin.unrealized_conversion_cast`, or target-specific operations above the declared target-realization boundary.
2. **No opaque backend optimization or rewriting**: Any optimization SHALL occur transparently in Clef's own middle-end MLIR under proof preservation. Once handed off to a backend serializer, the backend SHALL mechanically compile exactly what is handed off without opaque optimization passes (on the LLVM pathway, `LLVMCodeGenLevelNone` and zero `opt` passes).
3. **No C compiler drivers**: A conforming Clef pipeline SHALL NOT invoke C compiler drivers (`clang`, `gcc`, `cc`, `cl.exe`); object emission and linking SHALL be driven directly without opaque driver mediation.
4. **A target commitment SHALL occur only in a target pathway**: The memory form of a function address, ABI struct layout, and target intrinsics are committed mechanically by the selected pathway's standard lowerings, never in middle-end IR.
5. **Struct manipulation SHALL be carried portably and committed per pathway**: Record, [union](discriminated-union-representation.md), and closure struct access is emitted over `memref` in the middle end and realized by the target pathway under the settled Clef layout. A native structure crossing requires a separately declared and admitted projection ([FFI Boundary §3.6](ffi-boundary.md#36-interior-records-and-callable-components)); interior placement does not imply C ABI layout. A pathway without memory layouts uses its own value model (§4.5).
6. **Function values are two SSA values**: The middle end SHALL represent a closure as `(fn, env)` per §4.2 and SHALL NOT convert a function address to or from data; `builtin.unrealized_conversion_cast` SHALL NOT appear in middle-end output, and no pathway SHALL require a cast-resolution pass or plugin to consume a closure.
7. **Platform boundary flow**: `.fidproj` platform settings, including `word_size`, SHALL establish the platform boundary for hypergraph bitwidth and range proofs alongside the quotation platform descriptor; any proof that cannot satisfy the declared `word_size` SHALL be diagnosed (`CCS8205` or `CLEF3064`, alias `CCS8012`), and word width SHALL NOT be assumed to be 64-bit.
8. **Carrier realization**: A target pathway SHALL realize the portable storage carriers and their access operations in its own value model, MAY read the Program Hypergraph's type structure during that realization, and SHALL preserve every structural requirement the representation chapters state; the layout figures of the representation chapters SHALL bind only pathways that realize memory layouts (§4.5).
9. **Artifact class**: The artifact class a pathway produces is part of its commitment: a native binary on the LLVM pathway, a bitstream on the CIRCT pathway, an NPU binary on the MLIR-AIE pathway, a JavaScript module on the JSIR pathway.
10. **Complete information handoff**: Each consumer SHALL have access to the Baker-settled expression and correlated semantic/proof facts its realization requires, under §2.1.1. Target-specific realization SHALL preserve those contracts; it SHALL NOT introduce replacement source semantics or silently weaken numeric, memory, or progress requirements.
11. **Component boundaries**. The following requirements apply to the named
    components of the reference implementation. [Conformance §8](conformance.md#8-limits-of-conformance)
    permits other implementations to organize these responsibilities differently.
    - **CCS and Baker.** CCS and Baker establish elaboration, saturation, numeric selection, ABI settlement and proof premises. Pure compiler core modules (Zone A) shall not use `System.Reflection`, `Microsoft.FSharp.Reflection` or `ConditionalWeakTable`. Host I/O and process orchestration shall remain in the host-facing boundary modules (Zone B).
    - **Published graph.** `Fidelity.PHG` shall contain only immutable data declarations and field readers. It may reference only [BAREWire](barewire-representation.md). It shall not reference the compiler, perform file or process I/O, or compute semantics on read (`PHG001`–`PHG003`). Service delivery shall transmit only the source-authorized live scopes demanded and deltas against a resident base.
    - **Witnessing.** Alex shall receive a single published `Fidelity.PHG` revision as its sole input. It shall not reference CCS (`ALEX001`–`ALEX002`), rewrite MLIR, hoist declarations, load custom MLIR plugins (`ALEX003`), perform file or process I/O, use reflection or invoke serializers. It shall report an error and stop the affected emission instead of substituting zero or a default value.
    - **Linking and host tooling.** Native object emission and linking shall use the canonical backend and direct LLD invocation. The pipeline shall not invoke Clang as a driver for generated IR. Build and verification automation for the reference implementation shall use .NET tooling and shall not use Python drivers. Rocq proof verification, extraction and differential fuzzing shall use `ClefSpec.*` in `clef-lang-spec`.
