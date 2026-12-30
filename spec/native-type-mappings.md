---
title: "Native Type Mappings"
weight: 130
category: Language
status: normative
---

This chapter defines how Clef source types map to native representations.

## Overview

The Clef Compiler Service (CCS) shall resolve source types to native representations at compile time according to the [NTU kind and dimension model](ntu-types.md).

## The Universal Base Type `obj` Is Not Available

The compiler shall reject any reference to `obj` or `System.Object`. Clef has no universal base type, implicit boxing, runtime type hierarchy or dynamic dispatch.

The foreign types `JsValue` and `JsRef<'T>` of [JavaScript Boundary Semantics](javascript-boundary.md) participate in no subtyping relationship. Injection into either type shall be explicit at a declared boundary function. Narrowing is the only elimination operation.

### Native Replacements for Universal-Type Patterns

| Pattern | Clef Construct |
|---------|----------------|
| Heterogeneous collection | Discriminated union with explicit cases |
| Generic formatting (`%A` / `%O`) | SRTP-based formatting with compile-time dispatch |
| Branching on value variant | Exhaustive pattern matching on discriminated unions |
| Static polymorphism | Monomorphized generics and SRTP member witnesses |

<a id="why-obj-cannot-exist-in-native-compilation"></a>
### Static resolution

Generic type parameters are monomorphized at their call sites. Statically resolved type parameters (SRTPs) support compile-time method resolution, including formatted output. A native binary carries no metadata for runtime type inspection. Lifetimes are deterministic and scope-based.

<a id="migrating-code-that-uses-obj"></a>
### Examples of static typing

**Heterogeneous collections:**
```clef
// Rejected: reference to obj
let values : obj list = [box 1; box "hello"; box 3.14]

// Explicit variants
type Value = 
    | Int of int 
    | Str of string 
    | Float of float
let values : array<Value> = [ Int 1; Str "hello"; Float 3.14 ]
```

**Polymorphic formatting:**
```clef
// Rejected: reference to obj
let show (x: obj) = sprintf "%A" x

// Closed-set constraint on 'T
let show<'T when 'T : (int | string)> (x: 'T) : string =
    match 'T with
    | int -> intToString x
    | string -> x
```

**Type-based dispatch:**
```clef
// Rejected: reference to obj
let process (x: obj) =
    match x with
    | :? int as i -> handleInt i
    | :? string as s -> handleString s
    | _ -> handleOther ()

// Exhaustive matching over a discriminated union
type Input = IntInput of int | StringInput of string
let process (x: Input) =
    match x with
    | IntInput i -> handleInt i
    | StringInput s -> handleString s
```

## Compile-Time Metaprogramming

| Construct | Compile-time role |
|---|---|
| Quotations (`Expr<'T>`) | Encode typed program fragments as inspectable data |
| Active patterns | Compose structural recognition operations |
| Computation expressions | Express continuation capture |

<a id="why-this-matters"></a>
### Type information

A typed quotation carries the type information of its program fragment through transformations.

### Quotations as Semantic Carriers

A quotation can encode constraints and metadata for inspection at compile time.

```clef
// Device-access predicate carried as a compile-time typed quotation
let pwmTicks: ClefPredicate = {
    Name = "whole-pwm-clock-ticks"
    Condition = <@ pwmInterruptHz > 0 && applicationIclkHz % pwmInterruptHz = 0 @>
    Source = "Application clock and SysTick plan"
}
```

During [PHG construction](program-hypergraph.md), the compiler extracts semantic information from quotations. A peripheral-access predicate, for example, can determine whether a load is volatile.

### Active Patterns for Structural Recognition

An active pattern can recognize a resolved operation in the graph.

```clef
// Recognize SRTP dispatch in PHG nodes
let (|SRTPDispatch|_|) (node: PSGNode) =
    match node.TypeCorrelation with
    | Some { SRTPResolution = Some srtp } -> Some srtp
    | _ -> None

// Composable usage
match currentNode with
| SRTPDispatch srtp -> emitResolvedCall srtp
| PeripheralAccess info -> emitVolatileAccess info
| _ -> emitDefault node
```

Active patterns compose with `&` and `|`.

### Computation Expressions as Continuation Capture

Each `let!` in a computation expression captures the remaining computation as a continuation.

```clef
maybe {
    let! x = someOption    // Bind(someOption, fun x -> ...)
    let! y = otherOption   // Bind(otherOption, fun y -> ...)
    return x + y
}
```

The translation to nested lambdas depends on the computation pattern.

| Pattern | Compilation Strategy |
|---------|---------------------|
| Sequential effects (async, state) | Saturate through the suspension recipe (segments at cuts, a frame, a delimiter edge) and witness as `scf.index_switch` over a discriminant ([DCont Representation](dcont-representation.md) §2, §5, §6) |
| Parallel pure (validated, reader) | Compile to data flow (Inet regime) |

### Normative Requirements

The implementation shall not provide `System.Reflection` or reflection-based APIs. The compiler shall reject references to reflection types or methods.

The implementation shall support quotations, active patterns and computation expressions. The compiler shall resolve these constructs at compile time without introducing run-time reflection, quotation evaluation or implicit boxing.

The compiler shall inspect and transform quotations during compilation. Quotation-based metaprogramming shall not require runtime evaluation.

## Primitive Types

### Numeric Types

| Clef source | Native representation | Selection |
|-------------|-----------------------|-----------|
| `unit` | Zero-sized value | No payload storage |
| `bool` | `i8` on a CPU | Boolean storage; not an integer source type |
| `int`, `int<dim>` | `i<w>` | Analysed range and the selected platform's declared representations |

Signedness and width are storage facts. `byte`, `uint8`, `uint`, `int64`,
`nativeint` and the other width-named spellings are not Clef source types.
A byte-unit buffer has type `array<int>`. Its encoding or boundary contract supplies
the cell range and representation evidence. Addresses use the semantic types
in [NTU Types §2.3](ntu-types.md#23-pointer-and-semantic-types). An ordinary
integer cannot serve as an address.

### Floating Point Types

| Clef source | Native representation | Selection |
|-------------|-----------------------|-----------|
| `float`, `float<dim>` | The settled real representation | [Numeric Selection](numeric-selection.md) over the declared offerings and analysed range |

`float32`, `single`, `double` and other representation spellings do not select
source types. The numeric selection rules govern any unobservable-range case.

### Character and String Types

| Clef source | Native Representation | Size | Notes |
|-----------|----------------------|------|-------|
| `char` | `i32` | 4 bytes | UTF-32 codepoint (Unicode scalar value) |
| `string` | `memref<?xi8>` | Byte length is the memref's dimension | UTF-8 buffer; the buffer is the value (see [Strings](#strings)) |

## Composite Types

### Tuples

Tuples are laid out as contiguous structs with natural alignment.

**EXAMPLE** The following layout assumes settled `i64` and `f64` carriers for `int` and `float`.

```clef
let pair : int * float = (42, 3.14)
```

**Layout**:
```mermaid
flowchart LR
    subgraph Layout["Total: 16 bytes"]
        direction LR
        A["int (8)"] --- B["pad (0)"] --- C["float (8)"]
    end
```

### Records

Records are named product types with field-order layout:

```clef
type Point = { X: float; Y: float }
```

**Layout**: Same as tuple of fields in declaration order.

### Discriminated Unions

A discriminated-union value is a `memref<Exi8>` view of its `{tag, payload}` storage block, with E settled at saturation ([Discriminated Union Representation §3](discriminated-union-representation.md)). A payload that is itself arena-resident (a recursive case, a collection) is linked by a bounded `index`, never by an address:

```clef
type Option<'T> = None | Some of 'T
```

The following layout shows the minimum-width tag.
```mermaid
flowchart LR
    T["Tag (i8)"] --- P["Payload (size of 'T)"]
```

| Property | Value |
|----------|-------|
| Tag size | Minimum `i8` for up to 256 variants, subject to [platform tag width policy](discriminated-union-representation.md#221-platform-aware-tag-width-policy) |
| Tag values | 0, 1, 2... in declaration order |
| Payload | Size of largest variant; an arena-resident payload is an `index` link carrying VC-LINK (`0 <= i < extent(arena)`), never an address |

### Single-Case Unions (Newtypes)

Single-case unions have no tag overhead:

```clef
type UserId = UserId of int
```

**Layout**: Same as wrapped type (`int`).

## Struct Alignment

### Default Alignment

Structs use natural alignment based on their largest field:

| Largest Field | Default Alignment |
|---------------|-------------------|
| `i8`, `u8` | 1 byte |
| `i16`, `u16` | 2 bytes |
| `i32`, `u32`, `f32` | 4 bytes |
| `i64`, `u64`, `f64` | 8 bytes |
| `index` (arena link), `memref` descriptor word | Platform word alignment: 8 bytes on 64-bit, 4 bytes on thumbv8m/32-bit |

Word alignment follows the `Pointer` width dimension of [NTU Types §2.3](ntu-types.md#23-pointer-and-semantic-types).

### Explicit Alignment

The compiler shall resolve the [alignment qualifier](ntu-dimensional-architecture.md#24-alignment-dimension) against the target platform description. It shall honour a requested alignment that is a power of two, at least the natural alignment and at most the platform page size. It shall issue a compile-time error if it cannot satisfy a request.

**EXAMPLE** On a target with 64-byte cache lines, the following declaration requests 64-byte alignment. The field in this example has a settled `i64` carrier.

```clef
type CacheAligned : struct(alignment = CacheLine) = { Value: int }
```

### Alignment and SIMD

The following table gives recommended alignments for SIMD vectors.

| Vector Width | Recommended Alignment |
|--------------|----------------------|
| 128-bit (SSE, NEON) | 16 bytes |
| 256-bit (AVX2) | 32 bytes |
| 512-bit (AVX-512) | 64 bytes |

Depending on the instruction, a misaligned vector load can incur a performance penalty or fault.

### Stack and Arena Allocation

The implementation shall place each stack-allocated value at an address that satisfies the alignment of its type.

Arena allocators shall provide the following alignment-aware allocation function returning a bounded writable view.
```clef
Arena.allocAligned<'T> : Arena<'lifetime> byref -> alignment:int -> count:int -> View<'T>
```

## Intrinsic Operations

The middle end shall lower the following bit-level and multi-word operations at the width `W` settled by range analysis in the hypergraph. Each target pathway realizes the resulting portable MLIR operations without backend rewriting.

### Bit Manipulation Intrinsics

| Function | Portable Middle-End MLIR | Description |
|----------|--------------------------|-------------|
| `clz : int -> int` | `math.ctlz : i<W>` | Count leading zeros at settled width `W` |
| `ctz : int -> int` | `math.cttz : i<W>` | Count trailing zeros at settled width `W` |
| `popcount : int -> int` | `math.ctpop : i<W>` | Population count at settled width `W` |
| `bswap : int -> int` | Portable `arith` byte-lane shift/or at settled width `W` | Byte swap |

Each target pathway shall use native bit-manipulation instructions where supported.

### Arithmetic Intrinsics

| Function | Portable Middle-End MLIR | Description |
|----------|--------------------------|-------------|
| `mulhi : int -> int -> int` | `arith.mului_extended` / `arith.mulsi_extended` | High `W` bits of `2W`-bit product |
| `addCarry : int -> int -> int -> struct(int * int)` | `arith.addui_extended` | Add with carry in/out |

Multi-word arithmetic operations shall lower to the portable extended-arithmetic operations in the table at width `W`. The target pathway shall use carry-propagating instructions where available.

### Usage

```clef
let extractRegime (bits: int) =
    let shifted = bits <<< 1
    let leadingZeros = clz shifted  // Lowered via portable math.ctlz at settled width
    // ... regime extraction logic
 
```

### Fallback Behavior

For an intrinsic that lacks hardware support on the selected target, the compiler shall emit a software implementation with the same semantics. The compiler may warn about the fallback.

## Reference Types

### Arrays

An array is a `memref<?xT>` view: the element buffer is the value, and its length is the memref's dimension. There is no header struct and no separate length word.

```clef
let numbers : array<int> = [ 1; 2; 3 ]
```

**Layout** (the buffer; `memref<?xT>` at saturation):
```mermaid
flowchart LR
    subgraph Arr["array&lt;'T&gt; memref&lt;?xT&gt; (contiguous, naturally aligned; extent = length)"]
        direction LR
        E0["[0]"] --- E1["[1]"] --- E2["[2]"]
    end
```

| Property | Value |
|----------|-------|
| Value | The `memref<?xT>` view; `Array.length` is `memref.dim` |
| Element layout | Contiguous, naturally aligned; monomorphized, elements are never boxed |
| Placement | Stack, arena, or the platform's declared program-lifetime space, selected by the lifetime lattice of [Closure Representation §3.3](closure-representation.md) |
| Bounds checking | Every access is guarded by `0 <= i < memref.dim`; there is no source-level exemption ([Native Type Universe §4.2](native-type-universe.md)) |
| Empty array | A view of extent 0; never a null |
| Null | Not representable |

The view's descriptor (base, offset, extent, stride) is a lowering artifact of the target pathway, not a Clef value; no Clef operation observes it.

### Strings

A string is a `memref<?xi8>` view of its UTF-8 byte buffer: the buffer is the value, and its byte length is the memref's dimension. There is no separate length header.

**Layout** (the buffer; `memref<?xi8>` at saturation):
```mermaid
flowchart LR
    subgraph Str["string memref&lt;?xi8&gt; (UTF-8 bytes; extent = byte length)"]
        direction LR
        B0["b0"] --- B1["b1"] --- B2["b2"] --- Bd["..."]
    end
```

| Property | Value |
|----------|-------|
| Encoding | UTF-8 |
| Length | Byte count (not character count); `String.byteLength` is `memref.dim` |
| Slicing | A `memref.subview` of the same buffer; zero-copy |
| Placement | A literal is program-lifetime and immutable: it resides in the platform's declared immutable program-lifetime space, cited by name from the platform description (rodata on an ELF target, flash on an MCU, constant memory on a GPU, initialised BRAM on an FPGA), emitted as a `memref.global`. A constructed string is placed by the lifetime lattice of [Closure Representation §3.3](closure-representation.md) |
| Empty string | A view of extent 0; never a null |
| Null | Not representable |

The view's descriptor is a lowering artifact of the target pathway, not a Clef value; no Clef operation observes it. On the JSIR pathway `string` is a host string and this layout does not bind ([Native Type Universe §4.1](native-type-universe.md)).

#### Integer byte-unit conversions

The source signatures use dimensionless integers.

```clef
String.fromBytes : array<int> -> string
String.toBytes : string -> array<int>
```

The array elements encode byte units. Under [Native Type Universe §4.1](native-type-universe.md#41-string),
strings contain valid UTF-8 and character operations observe codepoints.

**NOTE**  [String encoding](/docs/design/types/bcl-to-ntu/#string-encoding) explains the distinction between byte counts and character counts.

`String.fromBytes` requires evidence that its input elements fit the encoding's
byte units and that the resulting sequence is valid UTF-8. An integer array's
source type alone establishes neither property. Baker retains the particular
allocation, aliases, slices, contributing writes and dependent reads in the PHG;
representation selection applies to those buffer occurrences, never to every
array with the same logical element type. The selected platform shall offer
the required unsigned byte representation.

The checked conversion is `String.tryFromBytes : array<int> -> option<string>`.
Its input requires the same established byte-unit range and source-selected
buffer representation. Missing range authority remains Pending; an incompatible
known range is refused. Neither case is tested at runtime or yields `None`.
Well-formed UTF-8 follows [RFC 3629, sections 3–4](https://www.rfc-editor.org/rfc/rfc3629.html#section-4),
including U+0000. Malformed sequences produce `None`; valid ones produce
`Some` of an independent immutable snapshot. No replacement or encoding
exception occurs. The copy uses the existing view, snapshot allocation and
lifetime authority of fromBytes; otherwise it is refused. The same private copy
is validated and returned on success, or retired under that authority on failure.
The runtime validator is an explicit trusted-base component, not a proof
certificate. Text validity grants no memory-access or bounds authority.

All three conversions establish independent snapshots. Later writes through the
input of fromBytes or tryFromBytes SHALL NOT change a returned string.
Mutating the array returned by toBytes SHALL NOT change its source string.
`toBytes` preserves the
UTF-8 byte sequence, order and length. Eliminating a copy requires ownership and
preservation evidence that establishes these observable laws; a matching
physical layout alone is insufficient.

Baker expresses the required storage, copy and final view relationships in the
graph before Alex witnesses them. Alex consumes the settled storage and width
adaptations. Its internal byte/string view requires matching physical carriers
and cannot repair a wider integer buffer by relabeling its return type.

The internal byte view carries the encoding's eight-bit storage evidence. The public
array's representation follows its complete write range, including subsequent
ordinary integer writes above 255; it is not restricted to the view's carrier.
The graph retains the selected representation declaration and copy dependencies,
and normal range analysis settles the resulting reads and writes.

**EXAMPLE** Neither a lone `255` nor a lone continuation unit `169` denotes valid UTF-8 text. Both satisfy the byte range.

## Parameterized Types

### Option

On a pathway that realizes memory layouts, [option types](option-operations-representation.md) use inline tagged unions.

```clef
let maybe : int option = Some 42
```

A scope-bounded local option is eligible for stack storage. A returned, captured or cached
option and its retained payload shall follow the containing value's lifetime
and storage contract ([Option Operations Representation §6](option-operations-representation.md#6-normative-requirements)).

| Property | Value |
|----------|-------|
| `None` tag | 0 |
| `Some` tag | 1 |
| Tag width | Platform policy, minimum `i8` |
| Separate heap allocation for the option wrapper | None |
| Null | Not representable |

### Result

A [result](native-type-universe.md#52-result) is a tagged union. On a pathway that realizes memory layouts, the implementation shall place the union and its retained payload in storage that covers their uses.

```clef
let result : Result<int, string> = Ok 42
```

**Layout**: Tag + max(sizeof Ok payload, sizeof Error payload).

### List

A list value is the `index` of its first node in the arena that holds the list. A node is a flat aggregate with a settled layout, a `memref<Exi8>` view at saturation ([List Operations Representation §5](list-operations-representation.md)):

```clef
let numbers : list<int> = List.of [ 1; 2; 3 ]
```

**Layout** (per node):
```mermaid
flowchart LR
    subgraph Node["list&lt;'T&gt; node memref&lt;Exi8&gt;"]
        direction LR
        T["tag: i8 (Empty | Cons)"] --- H["head: 'T"] --- L["tail: index (arena link)"]
    end
```

| Property | Value |
|----------|-------|
| Value | `index`: the arena-relative offset of the first node |
| Placement | Arena selected by the lifetime lattice of [Closure Representation §3.3](closure-representation.md) |
| `tail` | `index` into the arena buffer the list lives in (an arena-relative offset), never an address; a link load is one `memref.load` of an `index` |
| Link obligation | VC-LINK: `0 <= tail < extent(arena)`, quantifier-free over graph literals, discharged at saturation before witnessing; `0` is the sentinel |
| Empty list | The sentinel node at offset 0 of the arena: `tag = Empty`, `tail = 0` (its own index), `head` zero-initialised and never read. `List.empty` is the index literal `0` and allocates nothing |
| Sentinel image | Exactly one program-lifetime, immutable image per element type, copied to offset 0 of every arena that hosts the type; it resides in the platform's declared immutable program-lifetime space, cited by name from the platform description through a `Resides` edge ([Program Hypergraph §6](program-hypergraph.md)): rodata on an ELF target, flash on an MCU, constant memory on a GPU, initialised BRAM on an FPGA. Every arena that hosts `list<'T>` nodes carries a copy at offset 0, initialised when the arena is created |
| Sentinel immutability | The slot `[0, sizeof(node))` is `ReadOnly` ([Access Kinds](access-kinds.md)); a store through it is the compile-time diagnostic CLEF4029. `cons` onto the sentinel places a fresh arena node whose tail is 0; the sentinel is never mutated in place |
| `isEmpty` | The literal comparison `tag = Empty` (one load, one compare), equivalently `index = 0`; never a null check |
| Guard obligation | VC-GUARD: the `tag = Cons` test dominates every read of `head` on the saturated graph; a dominance check, no quantifiers |
| Structural sharing | Index aliasing within one arena |
| Null | Not representable |

Every `tail` is a valid node: operations read `tail` unconditionally and recursion terminates at the sentinel. Layout obligations (VC-LINK, VC-GUARD, sentinel residence and immutability) are quantifier-free at saturation over the graph's literals; the list algebra is a schema lemma proven once per recipe shape, never a per-program fixpoint.

## Function Types

### Direct Functions

Known call sites compile to direct calls:

```clef
let add x y = x + y
add 1 2  // Direct call, no closure
 
```

### Closures

Functions capturing environment use [closure representation](closure-representation.md):

```clef
let makeAdder n = fun x -> x + n
```

**Form**: two SSA values, never packed ([Closure Representation §6.3](closure-representation.md)):
```mermaid
flowchart LR
    Fn["fn: func.constant @makeAdder_lambda<br/>(memref&lt;Exi8&gt;, int) -&gt; int"]
    Env["env: memref&lt;Exi8&gt; (E literal at saturation)<br/>n: captured value"]
    Fn --- Env
```

## MLIR Type Mappings

The middle end emits these portable forms; a target pathway lowers them ([Backend Lowering Architecture](backend-lowering-architecture.md)). No row is a pointer: a buffer is a `memref` view, and a link between arena-resident nodes is a bounded `index` carrying VC-LINK.

| Clef type | MLIR type |
|---------|-----------|
| `unit` | (none - ZST) |
| `bool` | `i8` |
| `int`, `int<dim>` | `i<w>` from settled range and representation evidence |
| `float`, `float<dim>` | The settled real representation |
| `char` | `i32` |
| `string` | `memref<?xi8>`; byte length is the dimension |
| `array<'T>` | `memref<?xT>`; length is the dimension |
| `option<'T>` | `memref<Exi8>` over the inline `{tag, payload}` block, placed under the [option storage rules](#option) |
| `Result<'T, 'E>` | `memref<Exi8>`: `{tag, payload}` as a two-case union |
| `list<'T>` | `index`: arena link to the first node, itself a `memref<Exi8>` ([List](#list); [List Operations Representation §5](list-operations-representation.md)) |
| `Map<'K, 'V>` | `index`: arena link to the root node, itself a `memref<Exi8>` ([Map Representation §2](map-representation.md)) |
| `Set<'T>` | `index`: arena link to the root node, itself a `memref<Exi8>` ([Set Representation §2](set-representation.md)) |
| Tuple | `tuple<...>` |
| Record | `memref<Exi8>` (settled layout) |
| DU | `memref<Exi8>` (`{tag, payload}`); an arena-resident payload is an `index` link |
| Function | `(A) -> B`: a `func` value |
| Closure | `(fn, env)`: a `func` value `(memref<Exi8>, A) -> B` and an environment `memref<Exi8>`, never packed ([Closure Representation §6.3](closure-representation.md)) |

## Native Compilation Boundary

Clef Compiler Service (CCS) performs type checking, resolution, and inference over
native types. CCS does not emit CLR bytecode or IL operations. Alex emits portable
MLIR from the Program Hypergraph, and target pathways realize those operations
as specified in [Backend Lowering Architecture](backend-lowering-architecture.md).

### The Architecture Boundary

```mermaid
flowchart TB
    CCS["CCS / Baker<br/>Source semantics, elaboration, saturation, numeric selection<br/>Declaration/ABI settlement and proof premises<br/>Nanopass recipes, joint constraints, scope and rewrite record"]
    Alex["Alex<br/>Passive Huet Element/Pattern/Witness composition<br/>Typed operands and admitted portable operations"]
    BE["Composer Backend<br/>Target-specific lowering and admitted preserving transformations<br/>LLVM → CPU/MCU · CIRCT → bitstream · JSIR → JavaScript"]
    CCS -->|"Settled PHG publication"| Alex
    Alex -->|"Witnessed form with required facts and proof correspondence"| BE
```

Source analysis and semantic repair remain in CCS/Baker. Composer's backend
realizes the settled contracts and preserves or rechecks affected properties
through its admitted transformations. The implementation shall not depend on
custom MLIR plugins or their compatibility dependencies.

### Native Operation Lowering

| Operation | Native Representation | Location |
|-------------------|-------------------|----------|
| Arithmetic | Admitted MLIR arithmetic operations | CCS/Baker settles arithmetic and representation; Alex witnesses |
| Method calls | Portable call and settled binding contract | CCS/Baker settles demand, declaration and ABI; Alex witnesses |
| Loop transformation | Admitted preserving transform | CCS/Baker owns semantic elaboration; target realization belongs to the backend |
| String length/concat | Settled extent and copy operations | CCS/Baker settles demand, storage and capacity; Alex witnesses |
| Integer representation adaptation | Admitted MLIR extension or truncation | CCS/Baker establishes the range and boundary obligations; Alex witnesses the settled operation |

An admitted backend transformation SHALL preserve the source semantics and
required proof correspondence. It SHALL NOT infer missing source premises.

### Null Is Not Representable

Clef has no null values. Neither the `null` keyword nor null checking operations are available. An `option<'T>` represents absence explicitly. Pattern matching distinguishes the two cases.

**NOTE**  [Null-free by construction](/docs/design/language/null-free-by-construction/#exclusion-not-inspection) describes how this exclusion applies to data types.

On the JSIR pathway, `null` and `undefined` appear in the emitted JavaScript artifact only as boundary representations selected by generated code and as the proven `Option` erasure of [Option Operations Representation §2.1](option-operations-representation.md), per the confinement rule of [JavaScript Boundary Semantics §8](javascript-boundary.md). No Clef-typed value is `null` or `undefined` on any pathway.
