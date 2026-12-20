---
title: "Lazy Value Representation"
weight: 320
category: Representation
status: normative
---

## 1. Overview

A value of type `Lazy<'T>` defers computation until its first force and retains the result for subsequent forces. This chapter specifies its representation, captures, calling convention and memoization.

For the research connection to stateful services, see [*Coexponential Exploration in the Clef Programming Language*](https://arxiv.org/abs/2610.12911), §4.4. It distinguishes deferred work from a suspended invocation and states the value, effect, sharing, storage, lifetime and termination conditions needed to justify early evaluation or thunk elimination.

## 2. Relationship to Closures

The `lazy` keyword creates a thunk, a nullary closure with a source function of type `unit -> 'T`. The environment extends the [flat closure](closure-representation.md) with a computed flag and a slot for the result.

## 3. Memory Layout Specification

### 3.1 Lazy Structure

The pair `(thunk, env)` follows [Closure Representation §6.3](closure-representation.md#63-middle-end-encoding-and-lowering). Its function value is `func.constant @thunk`. The environment has the following layout.

```
Lazy<T> with captures [c₁: T₁, ..., cₘ: Tₘ]
┌─────────────────────────────────────────────────────────────────────────┐
│ computed: i1              (1 byte, padded to alignment)                  │
├─────────────────────────────────────────────────────────────────────────┤
│ value: T                  (sizeof(T) bytes, aligned)                     │
├─────────────────────────────────────────────────────────────────────────┤
│ c₁: T₁                    (sizeof(T₁) bytes, aligned)                    │
├─────────────────────────────────────────────────────────────────────────┤
│ ...                                                                      │
├─────────────────────────────────────────────────────────────────────────┤
│ cₘ: Tₘ                    (sizeof(Tₘ) bytes, aligned)                    │
└─────────────────────────────────────────────────────────────────────────┘

Field Indices:
  [0] = computed flag
  [1] = memoized value
  [2..N+1] = captured values
```

The thunk symbol occupies no field in the environment. Where the force site knows the thunk, the implementation elides the function operand and calls the thunk directly.

### 3.2 Field Semantics

| Field | Type | Initial Value | Purpose |
|-------|------|---------------|---------|
| `computed` | `i1` | `false` | Tracks whether thunk has been evaluated |
| `value` | `T` | `undef` | Stores result after first evaluation |
| `captures` | `T₁, ..., Tₘ` | captured values | Environment for thunk execution |

### 3.3 Size Formula

For result type `T` and `N` captures of types `T₁, ..., Tₙ`, `padding` is the sum of all inter-field padding and the trailing padding required for alignment of the complete environment.

```
size(Lazy<T, [T₁...Tₙ]>) = 1 + padding + sizeof(T) + Σᵢ sizeof(Tᵢ)
```

**EXAMPLE** The following layouts assume a settled 8-byte `int` carrier on x86-64 and a 4-byte carrier on thumbv8m (M33). The byte totals exclude the separately carried thunk.

- `lazy 42` (no captures):
  - x86-64: 1 + 7 + 8 = 16 bytes
  - thumbv8m (M33), with `int` as a 4-byte value: 1 + 3 + 4 = 8 bytes
- `lazy (a + b)` with `a, b: int`:
  - x86-64: 1 + 7 + 8 + 8 + 8 = 32 bytes
  - thumbv8m (M33): 1 + 3 + 4 + 4 + 4 = 16 bytes

## 4. Thunk Calling Convention

<a id="41-struct-pointer-passing"></a>
### 4.1 Environment passing

The thunk receives the environment of §3.1 as its sole parameter. The capture layout determines the extent `E`. The parameter count is independent of the number of captures.

```
thunk_fn: (memref<Exi8>) -> T      // E = the environment extent of §3.3, a literal at saturation
```

A force requiring evaluation invokes `func.call_indirect %thunk(%env)` or, at a site with a known thunk, `func.call @thunk(%env)`.

**NOTE**  [The thunk calling convention](/docs/design/structure-and-performance/why-lazy-is-hard/#the-thunk-calling-convention) illustrates the two paths through a force operation.

### 4.2 Thunk Implementation

The thunk receives the environment as its first argument, extracts captures from logical indices `[2..N+1]`, executes the deferred computation and returns its result. The middle end emits a portable `func.func` with `memref` accesses ([Function Values in the Interior](backend-lowering-architecture.md#4-function-values-in-the-interior)).

**EXAMPLE** The 32-byte environment of §3.3 holds two `i64` captures at byte offsets 16 and 24. The arithmetic in this example has a settled `i64` result.

```mlir
func.func private @thunk_lazyAdd_body(%env: memref<32xi8>) -> i64 {
    %zero = arith.constant 0 : index
    %offA = arith.constant 16 : index
    %offB = arith.constant 24 : index
    %slotA = memref.view %env[%offA][] : memref<32xi8> to memref<1xi64>
    %slotB = memref.view %env[%offB][] : memref<32xi8> to memref<1xi64>
    %a = memref.load %slotA[%zero] : memref<1xi64>
    %b = memref.load %slotB[%zero] : memref<1xi64>
    %result = arith.addi %a, %b : i64
    func.return %result : i64
}
```

A thunk without captures, such as `lazy 42`, has the same function form and reads no captures from the environment. Its symbol is a function value. No cast is involved ([Backend Lowering Architecture §4](backend-lowering-architecture.md)).

On the LLVM pathway, the function lowers to `llvm.func`, `func.constant` to `llvm.mlir.addressof` and a capture read to `getelementptr` followed by `load` under the target ABI. No cast-resolution pass runs. CIRCT, SPIR-V and WebAssembly pathways realize the same portable form.

<a id="43-alternative-considered-parameter-passing"></a>
### 4.3 Excluded parameter form

The following signature would make the force site depend on the number and types of captures. It violates §4.1.

```
thunk_fn: (cap₁, cap₂, ..., capₙ) -> T
```

## 5. Capture Analysis

### 5.1 Binding Classification

Capture analysis shall distinguish the following binding classes.

| Binding Kind | Location | Capture? | Reference Mode |
|--------------|----------|----------|----------------|
| Function parameter | Enclosing function | Yes | By value (immutable) or by reference (mutable) |
| Local let binding | Enclosing scope | Yes | By value or by reference |
| Module-level binding | Global | **No** | Direct address reference |
| Intrinsic | Compiler | **No** | Inline expansion |

Generated code shall refer directly to the stable addresses of module-level bindings and shall not capture those bindings.

### 5.2 IsModuleLevel Tracking

**EXAMPLE** The `IsModuleLevel` field of `ResolvedBinding` records binding scope in CCS (Clef Compiler Service).

```fsharp
type ResolvedBinding = {
    QualifiedName: string
    Type: NativeType
    IsMutable: bool
    NodeId: NodeId option
    IsModuleLevel: bool  // True if defined at module scope
    // ...
}
```

The capture analysis uses this field to exclude module-level bindings.

```fsharp
let computeCaptures env bodyNodeId excludeNames =
    bodyVarRefs
    |> List.choose (fun name ->
        match tryLookupBinding name env with
        | Some binding ->
            if binding.IsModuleLevel then
                None  // Not captured - reference by address
            else
                Some { Name = name; Type = binding.Type; ... }
        | None -> None)
```

### 5.3 Example: Correct vs Incorrect Capture

```fsharp
// Module level
let sideEffect msg = Console.writeln msg

// Function with lazy returning body
let lazyAdd a b = lazy (sideEffect "Computing..."; a + b)
```

The captures of `lazyAdd` are `[a, b]`. The list `[a, b, sideEffect]` is invalid because `sideEffect` is a module-level function called through its global address.

## 6. LazyExpr in the PHG

### 6.1 SemanticKind.LazyExpr

```fsharp
type SemanticKind =
    // ...
    | LazyExpr of bodyNodeId: NodeId * captures: CaptureInfo list
```

The [PHG node](program-hypergraph.md) contains:
- `bodyNodeId`: Reference to the thunk Lambda node
- `captures`: Pre-computed capture list (same as thunk's captures)

### 6.2 Lambda with LazyThunk Context

The thunk is represented as a Lambda with special context:

```fsharp
type LambdaContext =
    | RegularClosure
    | LazyThunk
    // ...

SemanticKind.Lambda(
    parameters = [("_unit", UnitType, <unitFormalId>)],
    bodyNodeId = <computation body>,
    captures = [...],
    enclosingFunction = ...,
    context = LambdaContext.LazyThunk
)
```

## 7. Coeffect Model

The [closure pipeline](closure-representation.md#9-compilation-pipeline)
governs lazy representation as well. CCS identifies captures and their source
types. Baker elaboration and saturation settle the storage, layout, initialization
and force relationships before Alex witnesses them. These semantic facts refer
to graph participants; they contain neither MLIR types nor preassigned SSA values.

### 7.1 Settled lazy layout

The settled reading identifies the lazy formation and thunk, the result type,
and the ordered fields for `computed`, `value` and captures. Each field retains
its selected representation, extent, alignment and source identity. Capture
slots also retain their actual formation initializer and value or shared-cell
mode. The environment has no code-pointer field.

The graph relates that layout to the backing allocation, its covering lifetime,
and the force sites. Moving or forwarding a lazy descriptor preserves the actual
memoization state and every captured storage reference. Equal thunk code does
not identify a unique lazy instance.

### 7.2 Witness operands

Alex pulls the settled reading through its actual Huet position. Its
Element/Pattern/Witness composition creates typed SSA operands as it emits the
admitted operations. The thunk and environment remain separate values; a known
force site may elide the thunk operand under §8's convention.

There is no language-level SSA cost formula. Emission bookkeeping, temporary
operands and selected physical operations do not establish layout or lifetime
facts. Missing semantic premises shall be settled by their owning graph pass.

### 7.3 Thunk and force obligations

The `LazyThunk` context preserves the deferred computation boundary. The thunk
receives the actual environment instance, and capture access uses the settled
fields beginning at logical index 2. The result field is read only after its
initializing force has completed. The computed flag and cached value belong to
that same lazy instance.

The graph retains the participants needed to establish §11's memoization and
single-forcer rules. A finite field list bounds direct layout checks; it does
not by itself prove the lifetime of captured references or ownership across
threads and actor boundaries. Changes to a formation, capture, force site or
ownership premise invalidate the dependent conclusions before renewed witnessing.

## 8. MLIR Generation

The middle end emits the thunk with `func.constant` and the environment as a `memref`. It initializes the fields at their settled offsets with `memref.store`. The target pathway supplies the ABI.

### 8.1 Lazy Value Creation

**EXAMPLE** The following fragment creates a scope-bounded `lazy (a + b)` with the layout and thunk of §4.2.

```mlir
%lazy = memref.alloca() {alignment = 8 : i64} : memref<32xi8>
%c0 = arith.constant 0 : index
%c16 = arith.constant 16 : index
%c24 = arith.constant 24 : index
%flagSlot = memref.view %lazy[%c0][] : memref<32xi8> to memref<1xi1>
%aSlot = memref.view %lazy[%c16][] : memref<32xi8> to memref<1xi64>
%bSlot = memref.view %lazy[%c24][] : memref<32xi8> to memref<1xi64>
%false = arith.constant 0 : i1
memref.store %false, %flagSlot[%c0] : memref<1xi1>
memref.store %a, %aSlot[%c0] : memref<1xi64>
memref.store %b, %bSlot[%c0] : memref<1xi64>
%thunk = func.constant @thunk_lazyAdd_body : (memref<32xi8>) -> i64
// (%thunk, %lazy) is the lazy value.
```

The LLVM pathway lowers the buffer to target storage and the field writes to stores at the same offsets. The function constant lowers to `llvm.mlir.addressof` without a cast.

### 8.2 Force Operation

Force reads `computed`. If set, force returns the cached value. Otherwise it calls the thunk with the environment, stores the result, sets the flag and returns the result.

**EXAMPLE** The following sequential force continues the fragment in §8.1. The result occupies byte offset 8.

```mlir
%c8 = arith.constant 8 : index
%valueSlot = memref.view %lazy[%c8][] : memref<32xi8> to memref<1xi64>
%computed = memref.load %flagSlot[%c0] : memref<1xi1>
%value = scf.if %computed -> (i64) {
    %cached = memref.load %valueSlot[%c0] : memref<1xi64>
    scf.yield %cached : i64
} else {
    %result = func.call_indirect %thunk(%lazy) : (memref<32xi8>) -> i64
    memref.store %result, %valueSlot[%c0] : memref<1xi64>
    %true = arith.constant 1 : i1
    memref.store %true, %flagSlot[%c0] : memref<1xi1>
    scf.yield %result : i64
}
```

A site with a known thunk uses `func.call @thunk_lazyAdd_body(%lazy)`. On the LLVM pathway a buffer read lowers to a load and `func.call_indirect` lowers to an indirect `llvm.call`.

## 9. Memoization Strategy

### 9.1 Memoization Semantics

The first force evaluates the computation and stores its result. Subsequent
forces return the stored result without evaluating the computation again.

```fsharp
let expensive = lazy (printfn "Computing..."; 42)
Lazy.force expensive  // Prints, returns 42
Lazy.force expensive  // Returns the cached 42 without printing
 
```

### 9.2 Storage Placement

A lazy value is a flat closure, so its storage is placed by the same four-point lifetime lattice that governs closures (see [Closure Representation §2.3, §3.3](closure-representation.md#23-allocation-strategy)). Escape analysis classifies the lazy value by how long it must live and places it in the storage whose lifetime covers it:

1. **Scope-bounded**: on the stack (`memref.alloca`), reclaimed when the enclosing scope exits.
2. **Region-bounded**: in a [region](memory-regions.md) whose lifetime covers it, when it escapes the scope but lives within a region's lifetime.
3. **Program-lifetime**: in static storage, emitted as a `memref.global`, when it is constructed once and held for the life of the program with no free: the platform's declared mutable program-lifetime space for a mutable lazy value, or its declared immutable program-lifetime space only for one proved never to require a write, including a memoization write on first force (on an MCU the [`Sram`](memory-regions.md) and [`Flash`](memory-regions.md) regions; the data and rodata sections on an ELF target; constant memory on a GPU).
4. **Dynamic**: on the heap, when its extent is genuinely dynamic.

A lazy value returned from a function and retained for the life of the program has static placement. On a target without an allocator or declared region mechanism, only scope-bounded and program-lifetime placements are available. A dynamic classification on a target without a heap gives a compile-time lifetime error.

In-place memoization requires a stable, writable address for the result and computed flag. For example, the `alloca` slot of a scope-bounded value and the mutable `memref.global` of a program-lifetime value provide such addresses. Force writes `value` at logical index `[1]` before setting `computed` at `[0]`.

### 9.3 Thread Safety Considerations

For concurrent access to a program-lifetime lazy value, the implementation shall establish the single semantic forcer at compile time under §11. The compare-and-swap (CAS) and visibility barrier in the table realize that protocol. They do not discharge the ownership obligation.

| Scenario | Behavior |
|----------|----------|
| Single force, single thread | Simple memoization |
| Multiple forces, single thread | Return cached value |
| Concurrent forces, multiple threads | The single semantic forcer stores the result and publishes it by CAS on `computed` (§11, item 8) |
| Concurrent reads after memo | Memory barrier ensures visibility |

## 10. Type System Integration

### 10.1 Lazy Type Constructor

```fsharp
type NativeType =
    // ...
    | TLazy of elementType: NativeType
```

At the source level:
```fsharp
let x: Lazy<int> = lazy 42
```

For a settled `i64` carrier the following logical environment types illustrate the capture fields.
```fsharp
// No captures
TStruct [TInt I1; TInt I64]

// With captures [a: int; b: int]
TStruct [TInt I1; TInt I64; TInt I64; TInt I64]
```

### 10.2 Lazy.create and Lazy.force

The `Lazy` module provides two intrinsic operations:

```fsharp
module Lazy =
    /// Create a lazy value from a thunk
    val create: (unit -> 'T) -> Lazy<'T>
    
    /// Force evaluation of a lazy value
    val force: Lazy<'T> -> 'T
```

The `lazy expr` syntax desugars to:
```fsharp
Lazy.create (fun () -> expr)
```

## 11. Normative Requirements

1. **Flat Representation**: Lazy values SHALL use flat closure representation with captures inlined
2. **Struct Layout**: Field order SHALL be: computed, value, captures; no code pointer SHALL be stored in the environment
3. **Capture Indices**: Captures SHALL begin at index 2
4. **Module-Level Exclusion**: Module-level bindings SHALL NOT be captured
5. **Thunk Convention**: Thunks SHALL receive their environment as the sole environment parameter; a lazy value SHALL be the two-value pair `(thunk, env)` of [Closure Representation §6.3](closure-representation.md), with the thunk elided where the force site knows it
6. **Lifetime-Driven Placement**: A lazy value's storage SHALL be placed by escape analysis in the storage whose lifetime covers it, per the four-point lattice of [Closure Representation §3.3](closure-representation.md#33-escape-analysis): the stack when scope-bounded, a region when region-bounded, static storage (`memref.global`) when its lifetime is the whole program, and the heap only when its extent is genuinely dynamic. On a target without a heap, a lazy value that classifies as dynamic SHALL be a compile-time lifetime error, not a heap allocation. Lazy values SHALL NOT be placed on a GC-managed heap.
7. **Memoization**: The first force SHALL evaluate the computation and store its result. Subsequent forces SHALL return the stored result without evaluating the computation again.
8. **Single-Forcer Memoization**: A memoizing lazy value SHALL be forced under a single-forcer discipline: for each lazy value, exactly one semantic forcer performs the transition from unevaluated to computed. A lazy value whose force sites span threads or actor boundaries SHALL carry an ownership obligation discharged at compile time by establishing that single semantic forcer. This discipline keeps the write-once conditions on `computed` at `[0]` and `value` at `[1]` quantifier-free: each slot is written at one statically identified site, so the verification conditions quantify over enumerated structure only ([Closure Representation §11](closure-representation.md#11-proof-extraction-at-closure-sites)).

## 12. Implementation in CCS/Composer Pipeline

### 12.1 CCS Phase

CCS checks the body and result type, records exact lexical capture identities
and modes, and constructs the lazy expression and deferred thunk relationship.
The thunk's own formal parameter and admitted module-level references are
excluded from its lexical captures under §5. Parameters of an enclosing function,
such as `a` and `b` in `lazyAdd`, are captures when the thunk uses them. Their
established values or shared deferred identities are retained without forcing
them; mutable captures retain the original cells. Source checking does not
execute the deferred body.

### 12.2 Baker Elaboration and Saturation

Baker retains the actual formation initializers, thunk and environment
relationship, force sites and memoization protocol. Owning nanopasses settle
the target-dependent fields and storage together with initialization, lifetime
and single-forcer obligations. Recipes carry their participants and provenance
through fan-out/fold-in; a cached fact cannot substitute for missing or changed
premises. Result destinations, when required, participate in that settlement
without moving source effects across their formation or force boundaries.

### 12.3 Witness Phase

Alex observes the admitted lazy formation, thunk, fields and force protocol at
their actual graph occurrences. Patterns compose the corresponding Elements;
the emission accumulator tracks operands separately from the immutable zipper.
Bindings, calls and returned values preserve the settled thunk/environment
carrier and actual state instance. They do not reconstruct a layout from source
syntax or infer an environment from code identity.

Target realization lowers the emitted physical form and preserves or rechecks
its affected properties. Circuit scheduling and target memory realization
belong to that backend boundary, while §11's source semantics remain unchanged.

## References

- Tofte, M., & Talpin, J.-P. (1997). *Region-Based Memory Management*. Information and Computation.
- Elsman, M. (2021). *Programming with Regions in the MLKit*. IT University of Copenhagen.
- Appel, A. W. (1992). *Compiling with Continuations*. Cambridge University Press.
- Shao, Z., & Appel, A. W. (1994). *Space-Efficient Closure Representations*. LFP '94.
- Peyton Jones, S. L. (1987). *The Implementation of Functional Programming Languages*. Prentice Hall. (Chapter on lazy evaluation)
