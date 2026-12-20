---
title: "Closure Representation"
weight: 310
category: Representation
status: normative
---

## 1. Overview

A closure is a function value with an environment of variables captured from its defining scope. A **flat closure** has one block of captures. Section 3.3 determines the placement of that block.

[Lazy values](lazy-representation.md), [sequences](seq-representation.md), [reactive callbacks](reactive-signals.md) and [observer continuations](observable-computation.md) extend this representation (§7). A [discriminated union case](discriminated-union-representation.md) holding a function uses the callable component of §2.4.

**NOTE**  The [MLKit tradition](/docs/design/memory/gaining-closure/#the-mlkit-heritage) provides the basis for the flat representation. Section 11 gives the references for region soundness and closure conversion.

## 2. Memory Layout Specification

### 2.1 Closure Structure

The pair `(fn, env)` comprises a function value naming the implementation and a flat structure containing its captures.

```
Closure with captures [c₁: T₁, ..., cₘ: Tₘ]  =  (fn, env)

fn:  a function value (func.constant @lifted), never stored in env
env:
┌─────────────────────────────────────────────────────────┐
│ c₁: T₁  (sizeof(T₁) bytes, aligned)                     │
├─────────────────────────────────────────────────────────┤
│ c₂: T₂  (sizeof(T₂) bytes, aligned)                     │
├─────────────────────────────────────────────────────────┤
│ ...                                                     │
├─────────────────────────────────────────────────────────┤
│ cₘ: Tₘ  (sizeof(Tₘ) bytes, aligned)                     │
└─────────────────────────────────────────────────────────┘

Field Indices:
  [0..m-1] = captured values
```

Each capture is accessible directly in the environment. Section 10 prohibits linked environment chains. In the portable middle end, the function value and the environment `memref` are separate SSA values (§6.3). The function value occupies no field in the environment.

### 2.2 Capture Semantics

The mutability of the source binding determines the capture mode.

| Variable Kind | Capture Mode | Entry Type | Semantics |
|---------------|--------------|------------|-----------|
| Immutable binding | By Value | `T` | Retain established value or shared deferred identity |
| Mutable binding | By Reference | `memref<1xT>` | A view of the binding's storage cell (stack slot or arena slot), never a raw pointer |
| Ref cell | By Value | `ref<T>` | Retain the reference to the same cell |

Copying a value that contains a reference preserves the reference and its sharing. The referenced storage can remain mutable. All closures over a mutable binding shall observe the same storage cell. The implementation shall retain the [mutability classification](access-kinds.md) of each capture from type checking through emission.

**NOTE**  The section on [ByValue and ByRef capture semantics](/docs/design/memory/gaining-closure/#byvalue-and-byref-capture-semantics) discusses shared bindings.

Capturing an unevaluated immutable binding preserves its shared deferred
computation; it does not force its initializer. Call-by-need sharing and demand
follow [expression evaluation](expressions.md#default-demand-and-sharing).
Already computed values are retained without replay, and mutable cells keep
their identity. A direct scalar capture layout is valid only when the value's
demand and representation facts justify it; capture enumeration alone is not a
strictness proof.

### 2.3 Allocation Strategy

The four lifetime classes in §3.3 determine the placement of the environment.

1. **[On the stack](memory-regions.md)**, when its lifetime is bounded by the enclosing scope.
2. **In a region**, when it escapes the enclosing scope but lives within a region's lifetime.
3. **In static storage**, when its lifetime is the whole program (constructed once, held to program end, never freed): the platform's declared mutable program-lifetime space for a mutable environment, or its declared immutable program-lifetime space for an immutable one, each cited by name from the platform description (on an MCU the [`Sram`](memory-regions.md) and [`Flash`](memory-regions.md) regions; rodata and data sections on an ELF target; constant memory on a GPU; initialised BRAM on an FPGA).
4. **On the heap**, when its extent is genuinely dynamic.

Escape analysis determines placement at compile time. A target without a heap admits the stack, static storage and explicitly available regions. A dynamic lifetime on such a target is a compile-time error.

### 2.4 Callable Components in Aggregates

A function value held by a record field, union payload or other admitted
aggregate slot resides as a **callable component**. A slot is identified by its
instantiated aggregate type, declaration and resolved field or case/payload
path, including nested paths; field text alone supplies no identity. The
component retains the information needed to reconstruct its function value:

- an **alternative selector**, when its settled family has several alternatives;
- the selected formation's **environment view**, when that formation has captures;
- the calling contract, formation identity and lifetime evidence in the PHG.

The code itself is never stored in a data slot. For a family of `n > 0`
alternatives, selector values correspond one-to-one to its alternatives and the
logical selector domain is exactly `[0, n)`. Its physical integer carrier may
have a wider range, but that does not admit additional selector values. A
single-alternative slot may omit selector storage. A slot without an environment
and with one alternative occupies no component storage. A missing union payload
has neither an alternative nor a selector.

CCS/Baker settles the family over every construction, copy and write that can
reach the slot. Each alternative retains its actual formation and environment
instance. Two formations of one implementation can have different environments.
Equal implementation symbols or layouts SHALL NOT erase that distinction.
Mutable captures retain the identity of their shared storage cells. Every
construction, copy and selected read shall establish the lifetime obligations
for the environment it retains, under §3.3. Missing ownership or residence
evidence is not a lifetime proof.

For an inherited record field, Baker SHALL retain an ordered formation-input
path from the copy operand, through its immutable value transports and inherited
copies, to the constructor that supplied the field, followed by the actual
stored callable. Each adjacent source edge and its instantiated aggregate type
shall remain current. The supplying constructor’s same-slot component row,
including its selection, formation, environment, contract and placement, SHALL
remain in the dependency account and agree with the inherited component.
Readers validate the authored path; they do not recover an origin from equal
function symbols. An explicit replacement is checked against its own operand.
Tuple callable components use their declared element ordinal.

At a read, portable control flow selects the function value and its associated
environment together. The ordinary calling contract preserves the arguments,
result and environment convention; each alternative conforms to the slot's one
receiving contract or a source-settled adapter. The selected code SHALL NOT be
paired with an environment from another formation. A retained read snapshot
keeps its pair across later writes, while a subsequent read observes the new
selection. Union payload selection additionally requires current constructor
and tag evidence. Unsupported families or storage forms SHALL be diagnosed at
commitment, never repaired through function/data casts.

All callable aggregate rows and their formation, environment, slot, contract,
construction, write/read-frontier and tag participants SHALL be part of the
published dependency account. The account retains typed relation identities,
roles, ordinals and operand order and multiplicity. Every representation rewrite
preserves or recomputes the support it changes. Missing, duplicated or stale
required evidence is rejected. A changed account invalidates the dependent
selection and previous proof before witnessing, even when the selected code,
numeric result or observable output is unchanged. Publication and the witness
consume source-settled relationships; they do not reconstruct missing semantics.

A native entry (`FnPtr<'F>`) follows
[FFI Boundary §3.6](ffi-boundary.md#36-interior-records-and-callable-components):
it carries its native contract and code-lifetime premises with explicit absence
of an ordinary closure environment. A closed ordinary function and a native
entry remain distinct kinds even when both have no environment. The component
protocol alone admits neither a native table projection nor a nullable native
carrier. On the JSIR pathway, host function realization follows §6.4 while
preserving formation, sharing, selection and lifetime semantics.

## 3. Capture, Escape, and the Type System

### 3.1 Function Type Representation

```
Type ::= ...
       | TFun(argTypes: Type list, retType: Type)
       | TClosure(argTypes: Type list, retType: Type, captures: CaptureInfo list)
```

The Clef Compiler Service (CCS) distinguishes a direct function without captures (`TFun`) from a closure with a captured environment (`TClosure`). A lambda without captures needs no environment. Its callers can reference the function directly.

### 3.2 Capture Analysis

During type checking, CCS computes the capture set for each closure:

```fsharp
type CaptureInfo = {
    Name: string              // Variable name
    SourceNodeId: NodeId      // PHG node where defined
    Type: NativeType          // Type of captured variable
    IsMutable: bool           // Determines capture mode
}
```

The capture set determines the struct's layout: one field per captured variable, in a determined order, with the mode taken from `IsMutable`. The finite capture set determines the layout obligations. Offsets and extent become concrete when the captured types and target representation facts are settled (§5).

### 3.3 Escape Analysis

The storage of a mutable binding captured by reference shall remain valid throughout the lifetime of every closure that references it. Escape analysis classifies each closure by the lifetime required of its environment.

| Lifetime classification | Escapes scope? | Allocation |
|-------------------------|----------------|------------|
| Scope-bounded | No | Stack (`alloca`) |
| Region-bounded | Yes, within a region's lifetime | [Region](memory-regions.md) |
| **Program-lifetime** | Yes, for the whole program | Static storage (declared program-lifetime space under §2.3, `memref.global`) |
| Dynamic | Yes, unknown extent | Heap |

The stack releases a scope-bounded environment on scope exit. A region can retain a captured cell after the defining scope returns. On a target without an allocator or declared region mechanism, only the scope-bounded and program-lifetime placements are available.

**EXAMPLE** A capability record assembled once at startup and held by the entry point has program lifetime. Its closure environment can occupy static storage such as `.bss` even if the constructing function returns the record.

The witness shall use the escape classification carried as a coeffect when emitting the allocation. The [preservation obligation through lowering](conformance.md) applies to that classification.

## 4. Initialization

The implementation shall initialize every environment field at construction. Each field shall retain the established value, shared deferred identity or original storage view required by its capture mode. Initialization shall not force a deferred computation. Its representation and lifetime shall cover later demand. A copy of the initializer expression cannot establish shared identity.

The function value shall name a defined function. No capture shall be null. Absence is represented by [`Option`](option-operations-representation.md).

**NOTE**  [Null-free by construction](/docs/design/language/null-free-by-construction/#exclusion-not-inspection) discusses initialization of captured values.

## 5. Representation Properties

**Deterministic layout.** A closure's size and field offsets are fixed before layout commitment from its capture types, capture modes, and the target's declared layout facts. A generic closure can retain a symbolic layout until those facts are available.

**Static self-description.** A settled closure is interpretable from its static type and selected layout, with no run-time header, descriptor, or tag.

**Transfer obligations.** A flat environment is one block of capture slots. Captured references can point outside that block, and the code named by the function value shall be available at the destination. Transfer between memory spaces SHALL establish representation compatibility, reference validity or relocation, preservation of required sharing, and destination code availability. A byte copy alone is sufficient only when these obligations have been discharged. BAREWire's memory-layout, IPC, and network contracts supply relevant boundary facts ([Memory Regions](memory-regions.md)).

Each backend shall preserve these properties when realizing the portable `(fn, env)` pair (§6.3, [Backend Lowering Architecture §4](backend-lowering-architecture.md)).

## 6. Calling Convention

### 6.1 Closure Invocation

To invoke a closure `(fn, env)`, the caller calls the function value with the environment as the first argument, followed by the explicit arguments:

```
call_closure((fn, env), arg1, arg2):
    call fn(env, arg1, arg2)
```

Where the callee is known at saturation — a non-escaping lambda, a known-callee form of §7 — `fn` is not materialized at all and the call is direct.

### 6.2 Capture Access

The closure body receives its environment and reads captures by field index:

```
closure_body(env, arg1, arg2):
    cap1 = env[0]    // First capture
    cap2 = env[1]    // Second capture
    // use captures and arguments
```

Capture access is a load at a known offset.

### 6.3 Middle-End Encoding and Lowering

A closure value in the middle end is two SSA values: the function symbol and the environment buffer. The conceptual forms of §6.1–6.2 correspond to the witnessed form one-to-one:

| Conceptual | Witnessed form |
|---|---|
| `fn`, the function value | `func.constant @lifted : (memref<Exi8>, args...) -> ret` — or no value at all when the callee is known at saturation |
| the closure's environment | `%env : memref<Exi8>`, with `E` a literal settled at saturation |
| capture at `offset_i` | `memref.view %env[%c_off_i][] : memref<Exi8> to memref<1xT_i>`, then `memref.load` |
| `call fn(env, args)` | `func.call_indirect %fn(%env, args...)` |

The pair is never packed into one value and never cast. `unrealized_conversion_cast` SHALL NOT appear in the witnessed form for any closure construct ([Backend Lowering Architecture §4](backend-lowering-architecture.md)). Each target pathway consumes `func.constant`, `func.call_indirect`, and `memref` with its standard lowerings.

### 6.4 JSIR-Pathway Realization

> This section binds implementations claiming the **JavaScript Substrate** profile ([Conformance §7](conformance.md)).

The JSIR pathway realizes `(fn, env)` as one host function under the carrier-realization rule of [Backend Lowering Architecture §4.5](backend-lowering-architecture.md). The host function carries the code and captured environment together. Invocation applies that function directly.

The capture semantics of §2.2 SHALL be preserved observably. A mutable capture SHALL be realized so that every closure over the binding observes the same changing storage, which the host closure's captured binding provides directly. An immutable capture retains its established value or the same shared deferred computation; it SHALL NOT duplicate evaluation or force that computation merely to build a host closure. Copying an established reference preserves its referent's identity rather than cloning the referred storage. The classification of §8 (escaping closures against nested named functions) applies unchanged: a nested named function that does not escape SHALL pass its captures as parameters on this pathway as on any other.

The layout requirements of this chapter (deterministic offsets, cache alignment, the §3.3 allocation lattice) are requirements on layout-realizing pathways and do not bind on this pathway: the host garbage collector owns placement, and the environment's shape is the host closure's captured scope. The structural requirements (full initialization, no null or undefined capture, capture modes, classification) bind unchanged.

## 7. The Representation Family

The following representations extend the flat closure layout and inherit its properties.

| Representation | Extends the flat closure with | Specified in |
|----------------|-------------------------------|--------------|
| Lazy value | A computed flag and a memoized value slot | [Lazy Value Representation](lazy-representation.md) |
| Sequence expression | Resumable state-machine state | [Seq Representation](seq-representation.md) |
| Reactive callback | Tracked read dependencies established by read/effect analysis | [Reactive Signals](reactive-signals.md) |
| Observer continuation | The consumer state a continuation resumes into | [Observable Computation](observable-computation.md) |

Each representation shall settle its additional slots before layout commitment. Lazy values inherit the initialization and transfer obligations of closures.

Each slot class has a transition discipline given by a finite monotone automaton with statically identified transition points. The environment's mutation obligations are the product of these automata. They range only over finite enumerated structure and remain quantifier-free (§11).

| Slot class | Transition discipline | Specified in |
|------------|-----------------------|--------------|
| Memoization slots (`computed`, `value`) | Write-once at force | [Lazy Value Representation](lazy-representation.md) |
| State-machine slots (`state`, `current`, internal state) | Captures read-only in MoveNext; internal state read-modify-write between yields; `current` written at yield; `state` written at yield and at exhaustion | [Seq Representation](seq-representation.md) |
| Dependency references | Written only by the owning cell's emission | [Reactive Signals](reactive-signals.md), [Incremental Computation](incremental-computation.md) |
| DU tag | Set by constructors, read by eliminators | [Discriminated Union Representation](discriminated-union-representation.md) |

Every extension shall apply the transition discipline of each slot class it adds.

## 8. Nested Named Functions vs Escaping Closures

Clef distinguishes two categories of functions that capture variables. Only one needs a closure struct.

### 8.1 Escaping Closures (Closure Struct Model)

[Anonymous lambdas and function values](expressions.md) that can escape
their defining scope use the flat closure representation.

**EXAMPLE** The returned lambda captures `n`.

```fsharp
let makeAdder n =
    fun x -> x + n  // Anonymous lambda, can escape
```

The lambda is a first-class value that can be returned, stored, passed to a higher-order function, or carried as a discriminated-union payload; DU payload storage is an escape point for the closure ([Discriminated Union Representation §8.2](discriminated-union-representation.md)). CCS creates the pair for it: the lifted function `fn` and an environment `{ n }`.

### 8.2 Nested Named Functions (Parameter-Passing Model)

A nested named function that does not escape shall receive its captures
as ordinary parameters.

**EXAMPLE** The call to `loop` passes `n` as an additional parameter.

```fsharp
let sumTo n =
    let rec loop acc i =
        if i > n then acc     // 'n' captured from enclosing scope
        else loop (acc + i) (i + 1)
    loop 0 1
```

Here `loop` is called directly from `sumTo` and never escapes. Its capture becomes a leading parameter:

```
Generated signature:  loop: (n: int, acc: int, i: int) -> int
                              ↑ capture   ↑ explicit params
Call site:            loop(n, 0, 1)
```

This form requires no closure allocation. Its use depends on the non-escape classification in §8.3.

### 8.3 Classification

| Criterion | Escaping Closure | Non-Escaping Nested Named Function |
|-----------|-----------------|----------------------|
| Definition form | `fun x -> ...` or an escaping `let [rec] name ...` | `let [rec] name ...` |
| PHG parent | Application, sequential expression or binding, among others | Binding node |
| Can escape scope | Yes | No |
| Representation | `(fn, {cap₁, ...})` pair | Direct function |
| Capture passing | Via environment extraction | As explicit parameters |
| Allocation | Stack, region, static storage or heap under §3.3 | None |

A lambda bound by a nested `Binding` is a candidate for direct capture passing. The compiler SHALL establish that its uses permit this form. A named function that is returned, stored, or otherwise used as an escaping value requires the corresponding closure and lifetime treatment. Syntax alone does not establish non-escape.

## 9. Compilation Pipeline

**CCS** constructs the [PHG](program-hypergraph.md) with complete lambda information: `SemanticKind.Lambda(parameters, body, captures)`, with captures computed during scope analysis and mutability tracked in `CaptureInfo.IsMutable`.

**Saturation** settles each closure's form and its environment layout on the graph as the consequence of the closure hyperedge — captures ∪ site as the source set — before emission ([Program Hypergraph §6](program-hypergraph.md)).

**Witnessing** reads the settled form and layout. For a closure it emits the environment and the `(fn, env)` pair. For a lambda without captures it emits a named function without an environment.

## 10. Normative Requirements

1. **Flat representation.** A closure with captures shall have one function value and one flat environment holding its captures. In the portable middle end these are two SSA values (§6.3). A call whose callee is known at saturation omits the function value (§6.1). Non-escaping nested named functions use direct capture passing under item 11. The environment shall not contain a function address as data or link to enclosing environments.
2. **No Linked Environment Chain**: A closure's environment SHALL be a single flat block, not a chain of enclosing environments; a closure SHALL NOT traverse a linked chain of environment pointers to reach a capture.
3. **Full Initialization**: Every field of a closure SHALL be assigned at construction.
4. **No Null State**: A closure field SHALL NOT admit a null value; absence, where required, SHALL be modeled with `Option`.
5. **Deterministic Layout**: A closure's size and field offsets SHALL be determined at compile time from its capture set, independent of run-time state.
6. **No Runtime Metadata**: A closure SHALL be interpretable from its static type alone, without a run-time header, descriptor, or tag. An aggregate slot's alternative selector (§2.4) is a settled finite discriminator of that slot, not a closure header, descriptor or tag.
7. **Capture Mode**: A mutable binding SHALL be captured by reference; an immutable binding SHALL be captured by value.
8. **Lifetime-Driven Allocation**: A closure's environment SHALL be placed by escape analysis in the storage whose lifetime covers the closure, per the §3.3 lattice: the stack when scope-bounded, a region when region-bounded, static storage when its lifetime is the whole program, and the heap only when its extent is genuinely dynamic. The environment holding a by-reference capture SHALL be placed with a lifetime that covers every closure capturing it. On a target without a heap, a closure that classifies as dynamic SHALL be a compile-time lifetime error, not a heap allocation.
9. **Allocation Site**: A closure's environment SHALL be placed on the stack, in a region, in static storage, or on the heap, as determined by the §3.3 lifetime classification from escape analysis.
10. **Cache Alignment**: Cache alignment SHOULD follow the target's declared cache-line and memory-layout facts. An implementation SHALL NOT infer a 64-byte cache line from the flat representation.
11. **Nested Functions**: A named function defined within another function that does not escape SHALL pass its captures as parameters rather than building a closure struct.
12. **Classification**: A nested binding SHALL use direct capture passing only when its uses establish the non-escaping form of §8.2. Binding-node parentage alone SHALL NOT establish non-escape.
13. **Pathway scope.** Requirements 5, 8, 9 and 10 and the storage figures of requirement 14 apply to pathways that realize memory layouts. Under §6.4, JSIR shall realize the function and captures of requirement 1 as one host function. Requirements 2 and 6 constrain the Clef representation and access to captures. They do not prescribe the host's internal representation. Requirements 3, 4, 7, 11 and 12 and the formation, selection and dependency semantics of requirement 14 apply unchanged.
14. **Aggregate Slots**: A held function SHALL use its callable component (§2.4), preserving its exact code/environment pairing, receiving contract and lifetime premises. No interior aggregate data slot SHALL hold a function address. Its finite selector SHALL cover exactly the settled alternatives. Every callable aggregate row SHALL contribute to the published dependency account; stale formation, environment or tag evidence SHALL invalidate the dependent selection before witnessing.

## 11. Proof Extraction at Closure Sites

A closure's finite capture set determines a finite set of slot-layout and direct lifetime obligations. These can be derived from the typed graph without requiring an annotation at each closure site. The compiler SHALL derive them during elaboration and retain unresolved premises until the relevant commitment boundary. A slot containing a reference can denote storage beyond the flat environment. The finiteness of the capture list does not establish finiteness of arbitrary transitive heap reachability or discharge that storage's ownership and lifetime obligations.

For a settled environment, bounds on slot offsets and extents can be expressed in the standing arithmetic fragment. Captured storage requires its own lifetime and sharing evidence. These judgments enter the joint constraint mechanism described in [*The Program Hypergraph*](https://arxiv.org/abs/2603.17627), §§1.4, 2 and 6.4, and are preserved or rechecked at the relevant lowering edges. Recording a proposition does not establish its proof.

The emitted MLIR shall preserve the enumerated frontier. The zipper may elide only structure already saturated on the [Program Hypergraph](program-hypergraph.md). The environment and callable-component realization shall preserve the recorded obligations without a closure cast ([Backend Lowering Architecture §4.2](backend-lowering-architecture.md)). The [preservation obligation through lowering](conformance.md) applies.

**NOTE**  For region soundness and safe-for-space closure conversion, see Tofte and Talpin, *Region-Based Memory Management* (Information and Computation, 1997), and Shao and Appel, *Space-Efficient Closure Representations* (LFP '94).

For the concurrent-service application of these obligations, see [*Coexponential Exploration in the Clef Programming Language*](https://arxiv.org/abs/2610.12911), §§4.4 and 10.4. The manuscript connects flat environments to demand, observer delivery and suspended invocations, retaining the association between code, captures, resource permissions and lifetime through native realization.

## 12. Related Chapters

- [Lazy Value Representation](lazy-representation.md), [Seq Representation](seq-representation.md) - representations that extend the flat closure
- [Reactive Signals](reactive-signals.md), [Observable Computation](observable-computation.md) - callbacks and continuations as flat closures
- [Discriminated Union Representation](discriminated-union-representation.md) - DU cases that hold closures
- [Memory Regions](memory-regions.md), [Access Kinds](access-kinds.md) - allocation and mutability that govern capture
- [Backend Lowering Architecture](backend-lowering-architecture.md) - how backends realize the representation
- [Native Type Universe](native-type-universe.md), [Types and Type Constraints](types-and-type-constraints.md) - where function types resolve to closures
