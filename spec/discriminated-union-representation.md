---
title: "Discriminated Union Representation"
weight: 330
category: Representation
status: normative
---

## Informative References

- Pierce, B. C. (2002). *Types and Programming Languages*. MIT Press. Sum types and case elimination.
- Tofte, M., & Talpin, J.-P. (1997). *Region-Based Memory Management*. Arena allocation.
- [BAREWire Representation](barewire-representation.md). Serialization across heterogeneous targets.

---

## 1. Overview

A discriminated union (DU) is a sum type. Each value has exactly one of the declared cases, with the payload of that case if present.

**NOTE**  [Null-free by construction](/docs/design/language/null-free-by-construction/#exclusion-not-inspection) discusses the distinction between a declared absence case and a null reference.

<a id="11-fundamental-challenge"></a>
### 1.1 Heterogeneous payloads

Cases of one union can have payloads of different types and sizes. In this example the settled carriers have sizes of 4 bytes for `int` and 8 bytes for `float`.

```fsharp
type Number =
    | IntVal of int      // 4-byte payload
    | FloatVal of float  // 8-byte payload

type Expr =
    | Const of int                    // primitive
    | Var of string                   // memref<?xi8> view (buffer + extent)
    | Add of Expr * Expr              // two index links (1 word each)
    | Lambda of string * Expr * env   // complex nested structure
 
```

The `FloatVal` eliminator interprets its eight payload bytes as `float`. The `Add` case links two nested `Expr` values. Each generic case is monomorphized before layout commitment.

### 1.2 Design Principles

1. **Case eliminators preserve type safety**: Each case has a typed accessor
2. **View-based uniformity**: a DU value is a `memref` view of its storage block, placed by the lifetime lattice of §3.1 (stack, region, static, or heap); a link to an arena-resident payload is a bounded `index`, never an address
3. **Heterogeneous storage**: Each case can have its own layout
4. **BAREWire compatibility**: Serialization-aware representation
5. **No runtime type discrimination**: All types resolved at compile time

---

## 2. Compile-Time Layout Determination via SRTP

### 2.1 Static Type Resolution

The compiler shall resolve every case payload type at compile time. For a generic union, statically resolved type parameters (SRTPs) provide the types needed for layout.

```fsharp
type Container<'T when 'T : (static member Size : int)> =
    | Empty
    | Single of 'T
    | Pair of 'T * 'T
```

At each instantiation, SRTP resolution supplies a concrete type and `Size` for `'T`. The table assumes a 4-byte `int` and a 16-byte `Point`.

| Instantiation | 'T resolved to | Single payload | Pair payload |
|---------------|----------------|----------------|--------------|
| `Container<int>` | `int` (4 bytes) | 4 bytes | 8 bytes |
| `Container<Point>` | `Point` (16 bytes) | 16 bytes | 32 bytes |
| `Container<Number>` | `Number` (`index` link) | 1 word | 2 words |

An `index` link occupies one platform word: 8 bytes on x86-64, 4 bytes on thumbv8m/M33 ([Native Type Universe §3.3](native-type-universe.md)). The `Container<Number>` row above is the x86-64 case (1 word = 8 bytes, 2 words = 16 bytes); on thumbv8m/M33 the same instantiation is 4 bytes and 8 bytes.

### 2.2 Deterministic Layout Algorithm

For a DU type `T` with cases `C₁, ..., Cₙ`:

```
LAYOUT(T, platform):
    tag_size = TAG_WIDTH(n, platform)   // Platform-aware tag width policy

    for each case Cᵢ with payload types P₁, ..., Pₘ:
        case_size[i] = tag_size + Σ SIZEOF(Pⱼ) + alignment_padding
        case_align[i] = max(tag_align, max(ALIGNOF(Pⱼ)))

    // Storage sized for largest case
    storage_size = max(case_size[i])
    storage_align = max(case_align[i])

    return (storage_size, storage_align, per_case_layouts)
```

### 2.2.1 Platform-Aware Tag Width Policy

For a union with a stored tag, the tag shall distinguish the `N` declared cases. This requires `ceil(log2(N))` bits of information. The minimum carrier is the smallest whole number of bytes admitted by §3.3 that covers the case indices. The platform policy can take alignment, padding, memory constraints and the cost of sub-word access into account.

```
TAG_WIDTH(n, platform):
    // Minimum width to represent case indices 0..n-1
    min_width = if n ≤ 256 then 1 else if n ≤ 65536 then 2 else 4

    // Platform policy MAY choose larger for alignment
    // (e.g., word-sized tags on 64-bit for cache efficiency)
    return platform.tag_width_policy(n, min_width)
```

The default policy shall use the minimum carrier. A platform may select a wider carrier for alignment where memory permits. A stored tag occupies at least one byte (`i8`), including for two-case unions such as `option`. It denotes a case index.

### 2.3 Complex Type Resolution

The following example assumes a one-byte tag, a four-byte integer carrier and a single callable alternative for `Closure`. Sizes in the comments exclude padding.

```fsharp
type Expr =
    | Const of int                           // 1 + 4 = 5 bytes
    | Var of string                          // 1 + (2 words) (memref<?xi8> view: base index + extent)
    | Add of Expr * Expr                     // 1 + (2 words) (two index links)
    | Lambda of string * Expr * Closure      // 1 + (2 words) + (1 word) + (1 word)
```

The layout computation uses the following facts.
- `Expr` links are `index` values (1 word each, uniform): arena-relative offsets carrying VC-LINK (§3.4)
- A `Closure` payload occupies 1 word: its environment view `memref<Exi8>`; the code component is fixed by the closure form at saturation and is not a field (§9.1)
- The largest case is `Lambda`; concrete byte totals depend on the platform word. On x86-64 (word = 8 bytes) `Lambda` is `1 + 16 + 8 + 8 = 33` bytes, padded to 40 for alignment; on thumbv8m/M33 (word = 4 bytes) it is `1 + 8 + 4 + 4 = 17` bytes, padded to 20.
- All layouts known at compile time via SRTP resolution of nested types

A `memref<?xi8>` view of the buffer for `Var` occupies two platform words, one for the base `index` and one for the extent (16 bytes on x86-64 and 8 bytes on thumbv8m/M33). The memref dimension gives the length ([Native Type Mappings](native-type-mappings.md)). Platform policy determines the width of an `index` link or view field and the width of a stored tag (§2.2.1).

### 2.4 SRTP Constraints for Layout Computation

Layout-relevant SRTP constraints:

```fsharp
// Size constraint - required for inline storage
type 'T when 'T : (static member Size : int)

// Alignment constraint - for struct packing
type 'T when 'T : (static member Align : int)

// BAREWire constraint - for serialization
type 'T when 'T : (static member Serialize : Writer -> 'T -> unit)
              and 'T : (static member Deserialize : Reader -> 'T)
```

These constraints ensure that any type used as a DU payload has the necessary compile-time information for layout computation.

### 2.5 No Runtime Type Discovery

Case discrimination shall not require reflection or runtime type descriptors. Eliminators shall access payloads directly at their settled types without dynamic dispatch.

---

## 3. Memory Representation

### 3.1 DU Value Representation

Except for the inline unions of §3.4 and the JSIR realization of §10.2.2, a DU value is a **`memref` view of its storage block**: `memref<Exi8>`, where `E` is the type's `storage_size` of §2.2, a literal settled at saturation. The block is placed by the four-point lifetime lattice of [Closure Representation §3.3](closure-representation.md), by the same escape analysis that places a closure environment:

1. **scope-bounded**: the block lives on the stack (`memref.alloca`), reclaimed when the scope exits (the inline stack slot of §11.4 is this case).
2. **region-bounded**: the block lives in a [region/arena](memory-regions.md) whose lifetime covers it, at an arena-relative offset that is the value's `index` link within that arena (§3.4).
3. **program-lifetime**: the block lives in the platform's declared program-lifetime space, cited by name from the platform description through a `Resides` edge ([Program Hypergraph §6](program-hypergraph.md)): its declared immutable space when the block is never written, its declared mutable space otherwise (rodata and data on an ELF target; the [`Flash`](memory-regions.md) and [`Sram`](memory-regions.md) regions on an MCU; constant memory on a GPU; initialised BRAM on an FPGA). It is emitted as a `memref.global`, constructed once and held to program end, never freed; it is a global in the same sense a fixed-address register or a linker-carved buffer is.
4. **genuinely-dynamic**: the block lives on the heap.

On a target without a heap, the available placements are the stack, static storage and any declared regions. A dynamic classification on such a target gives a compile-time lifetime error. A DU with a known program-long lifetime occupies program-lifetime storage even when it escapes its defining scope.

```
DU Value (at runtime)
┌──────────────────────────────────┐
│ %du : memref<Exi8>               │  view of the storage block, E = storage_size (§2.2);
└──────────────────────────────────┘  the block sits on the stack, in an arena, in
                                      program-lifetime space, or on the heap per the lattice above
```

No DU value is an address and no DU value is null. A link from one block to another arena-resident block is a bounded `index`, never an address (§3.4). This uniform view representation enables:
- Passing DUs by view (no copying for large payloads)
- Case-specific interpretation of the viewed bytes
- Placement in whichever storage class the lifetime lattice selects

### 3.2 DU Storage Layout

A storage block contains a stored tag, when present, followed by the case-specific payload. Its layout is independent of the storage class selected by §3.1.

```
DU Storage Block (in the storage class §3.1 selected)
┌─────────────────────────────────────────────────────────┐
│ tag: TagType (if present)          (1, 2, 4 or 8 bytes) │
├─────────────────────────────────────────────────────────┤
│ payload: case-specific              (variable size)     │
│   - Inline for small primitives and small aggregates    │
│   - A memref view for a buffer payload (string, array)  │
│   - An index link for an arena-resident payload         │
│     (a nested DU, a recursive case, a collection)       │
│   - The environment view for a closure payload (§9.1)   │
└─────────────────────────────────────────────────────────┘
```

### 3.3 Tag Encoding

Section 2.2.1 determines the width of a stored tag. Tag elision for single-case unions follows [Native Type Universe §3.3](native-type-universe.md).

| Case Count | Minimum Tag Type | Range |
|------------|------------------|-------|
| 1-256      | `i8`             | 0-255 |
| 257-65536  | `i16`            | 0-65535 |
| >65536     | `i32`            | (rare, supported) |

Tag values are assigned in declaration order, starting from 0.

Every platform shall support at least the minimum widths. A memory-constrained target such as a Cortex-M with 32 KiB of RAM can use the minimum width. A word-aligned 64-bit target may use `i64` tags.

**EXAMPLE** With a settled `i64` payload and eight-byte alignment, `option<int>` occupies 16 bytes with either `{i8, 7 padding, i64}` or `{i64, i64}`.

### 3.4 Payload Storage Strategies

Each case independently determines its payload storage:

| Payload Type | Storage Strategy | Layout |
|--------------|------------------|--------|
| Primitive (≤8 bytes) | Inline | `{tag, value}` |
| Record/Struct | Inline or Link | Based on size; a linked record is arena-resident |
| String / Array | View | `{tag, memref<?xT>}`: the buffer is the value, its length is the memref's dimension |
| Another DU | Link | `{tag, index}` |
| Closure | Environment view | `{tag, env: memref<Exi8>}`; the code component is fixed by the closure form (§9.1) |
| Generic `'T` | Monomorphized | Per-instantiation |
| Collection | Link | `{tag, index}` |

A **link** is an `index`: an arena-relative offset into the arena buffer that holds the linked block, one platform word, never an address. Every link word carries the range obligation VC-LINK, `0 <= i < extent(arena)`, quantifier-free (QF_LIA over literals) and discharged at saturation before witnessing ([Native Type Universe §3.3](native-type-universe.md)). A link load is one `memref.load` of an `index`; the linked block is viewed with `memref.view` on the arena at that offset (§4.5). Where a case links a collection, the empty collection is that collection's static sentinel node at offset 0 of the arena, whose image resides in the platform's declared immutable program-lifetime space; emptiness is the collection's literal test, never a null check ([List Operations Representation §5.2](list-operations-representation.md)). No link is ever absent.

---

**Inline-value error and lifecycle unions.** The closed `: struct` lifecycle and fault unions of [Prospero Supervision §2](prospero-supervision.md) include `SlotState`, `IncarnationFate`, `RpcFault` and `RpcOwnedFault<'Req>`. The implementation shall store these unions inline. A payload-free union consists of its discriminant alone. `RpcOwnedFault<'Req>` has a discriminant and one inline `'Req` slot shared by every case.

Each payload-free lifecycle and fault union declares its zero state first. The compiler therefore derives `ZeroInhabited('T)` for these types, permitting zero-filled control-plane columns. `RpcOwnedFault<'Req>` is `ZeroInhabited` if and only if `'Req` is. `ActorRef<'Msg>` and `IncarnationToken` exclude `BootEpoch = 0` and have `ZeroInhabited = false`. The implementation shall reject zero-initialization of a type with `ZeroInhabited = false` and report `CCS8530`.

## 4. Case Eliminators

### 4.1 Eliminator Concept

A **case eliminator** extracts the payload of a known case. Each case has its own eliminator with the corresponding return type. For a union represented by a storage block, the eliminator takes a `memref<Exi8>` view (§3.1), where `E` is the type's `storage_size` (§2.2).

EXAMPLE  The following signatures use the minimum tag width for `Number`.

```fsharp
// Conceptual eliminator signatures for Number DU
Number.IntVal.eliminate   : memref<Exi8> -> int
Number.FloatVal.eliminate : memref<Exi8> -> float
Number.tag                : memref<Exi8> -> i8
```

### 4.2 Eliminator Semantics

An eliminator receives the union value in its representation (§3.1, §3.4 or §10.2.2). In debug mode it may verify that the tag matches the case. It shall interpret the payload with the case-specific type and return the typed value.

### 4.3 Eliminator Generation

For a type `T` and case `C` of payload type `P`, the portable body loads the field at its case-specific offset. In the examples, `du.load_field`, `du.store_field`, `du.store_tag` and `du.alloc` abbreviate allocation and access over `memref`. A field access uses a static `memref.view` at the literal offset followed by `memref.load` or `memref.store`. These abbreviations introduce no `du` dialect.

```
func.func @T.C.eliminate(%du: memref<Exi8>) -> P {
    // Interpret the storage block with the case-C layout and read field 1
    %payload = du.load_field %du, case: C, field: 1 : P
    return %payload : P
}
```

Elimination interprets the same bits under the case-specific layout (transliteration). It shall not convert the payload. The LLVM pathway realizes the read by an `llvm.load` of the case-specific `!llvm.struct` followed by `llvm.extractvalue` (§10.2.1).

### 4.4 Multi-Field Case Eliminators

For cases with multiple fields:

```fsharp
type Shape =
    | Rectangle of width: float * height: float
```

The eliminator returns a tuple:

```
func.func @Shape.Rectangle.eliminate(%du: memref<Exi8>) -> (float, float) {
    // Read fields 1 and 2 under the Rectangle case layout {i8, float, float}
    %width  = du.load_field %du, case: Rectangle, field: 1 : float
    %height = du.load_field %du, case: Rectangle, field: 2 : float
    return (%width, %height)
}
```

### 4.5 Recursive Case Eliminators

For recursive DUs:

```fsharp
type Expr =
    | Add of Expr * Expr
```

The eliminator returns the two links of the nested blocks, each an `index` into the arena that holds the tree (§3.4, §8.3), carrying VC-LINK:

```
func.func @Expr.Add.eliminate(%du: memref<Exi8>) -> (index, index) {
    // Read the two nested-Expr link fields under the Add case layout
    %left  = du.load_field %du, case: Add, field: 1 : index   // left Expr link
    %right = du.load_field %du, case: Add, field: 2 : index   // right Expr link
    return (%left, %right)
}
```

The caller recovers a nested value from its link by viewing the arena at that offset; the view is the `memref<Exi8>` every eliminator of §4.1 takes:

```
%left_du = memref.view %arena[%left][] : memref<?xi8> to memref<Exi8>
%tag = func.call @Expr.tag(%left_du) : (memref<Exi8>) -> i8
```

No link is absent and no link is tested for absence: VC-LINK bounds every link word within the arena's extent at saturation, and recursion over a recursive DU terminates at a leaf case, never at a null.

---

## 5. Case Constructors

### 5.1 Constructor Concept

A **case constructor** creates a DU value by reserving storage and initializing the tag and payload. It returns the value, a `memref<Exi8>` view of the block (§3.1):

```fsharp
// Conceptual constructor signatures for Number DU (region-bounded form)
Number.IntVal.construct   : arena * int -> memref<Exi8>
Number.FloatVal.construct : arena * float -> memref<Exi8>
```

The `arena` operand shown is the **region-bounded form** of the constructor. The §3.1 lifetime lattice settles each construction site's class at saturation, and the site has exactly one form: the region-bounded form takes the covering arena; the scope-bounded and program-lifetime forms take no arena operand, because the block is a stack slot or a `memref.global` (§5.2). The signatures of this chapter show the region-bounded form throughout; the other forms are the same signature with the `arena` operand removed.

### 5.2 Constructor Semantics

A constructor:
1. Computes storage size for the case
2. Reserves the storage in the class the §3.1 lifetime lattice selected for the value (a stack slot, a region/arena, program-lifetime space, or the heap); an arena is threaded in only when the value classifies as region-bounded (§5.1)
3. Stores the tag value
4. Stores the payload with case-specific type: an inline value, a buffer view, an environment view, or an `index` link (§3.4)
5. Returns the value, a `memref<Exi8>` view of the block

When the block is placed in an arena, the arena-relative offset at which it is reserved is the value's `index` link within that arena. A recursive-case or collection payload stores that `index` (§3.4, §4.5): `Expr.Add.construct` takes the two child links as `index` operands, each carrying VC-LINK over the arena that holds the tree, and both children are placed in that same arena (§8.3).

### 5.3 Constructor Generation

The portable body reserves storage for the case and writes the tag and payload fields under the case layout. The reserved size is the case's computed `storage_size` (§2.2), not a fixed constant; for `IntVal` that is `1` tag byte plus a 4-byte `i32` payload, rounded to the case alignment:

```
func.func @Number.IntVal.construct(%arena: memref<?xi8>, %val: i32) -> memref<Exi8> {
    // Reserve storage sized for the IntVal case (tag + i32, aligned) in the arena
    %du = du.alloc %arena, case: IntVal : memref<Exi8>

    // Write the tag and payload fields under the IntVal layout
    du.store_tag   %du, 0 : i8            // tag = 0
    du.store_field %du, case: IntVal, field: 1, %val : i32

    return %du : memref<Exi8>
}
```

For a scope-bounded site `du.alloc` stands for a `memref.alloca` and the `%arena` operand is absent; for a program-lifetime site the block is a `memref.global` in the platform's declared program-lifetime space and the constructor initialises it once (§3.1). On the LLVM pathway the field writes lower to `llvm.insertvalue` into `!llvm.struct<(i8, i32)>` followed by an `llvm.store` through the `!llvm.ptr` the view became (the mirror of §10.2.1); the `insertvalue` form belongs to that pathway.

---

## 6. Pattern Matching Compilation

### 6.1 Match Expression Decomposition

A `match` expression over a DU compiles to:
1. Tag extraction
2. Tag dispatch (`scf.index_switch` over the literal case set)
3. Case eliminator calls in each branch

```fsharp
match number with
| IntVal i -> formatInt i
| FloatVal f -> formatFloat f
```

Compiles to the portable form, over `func`, `arith`, `scf`, and `memref` only:

```mlir
func.func @formatNumber(%du: memref<Exi8>) -> memref<?xi8> {
    %tag  = func.call @Number.tag(%du) : (memref<Exi8>) -> i8
    %case = arith.index_cast %tag : i8 to index
    %result = scf.index_switch %case -> memref<?xi8>
    case 0 {
        %i = func.call @Number.IntVal.eliminate(%du) : (memref<Exi8>) -> i32
        %r = func.call @formatInt(%i) : (i32) -> memref<?xi8>
        scf.yield %r : memref<?xi8>
    }
    default {
        // the last case of an exhaustive match occupies the default region scf.index_switch requires
        %f = func.call @Number.FloatVal.eliminate(%du) : (memref<Exi8>) -> f64
        %r = func.call @formatFloat(%f) : (f64) -> memref<?xi8>
        scf.yield %r : memref<?xi8>
    }
    return %result : memref<?xi8>
}
```

No block-based control flow (`cf.switch`, `cf.br`) appears above the witness boundary; the pathway's standard `scf` lowering produces the blocks ([Seq Representation §5.2](seq-representation.md)).

### 6.2 Nested Pattern Matching

For patterns that destructure nested DUs:

```fsharp
match expr with
| Add(Const a, Const b) -> a + b
| _ -> 0
```

Compiles to nested eliminator calls and tag checks.

### 6.3 Guard Expressions

Pattern guards execute after successful tag match but before committing to the branch:

```fsharp
match number with
| IntVal i when i > 0 -> "positive"
| IntVal i -> "non-positive"
| FloatVal _ -> "float"
```

---

## 7. BAREWire Integration

### 7.0 The Contract Model: BAREWire and BARE

[BAREWire](barewire-representation.md) defines the typed interchange contract between endpoints. BARE provides its external binary encoding. Sections 1 to 6 specify the native in-memory representation.

The implementation shall establish the contract at compile time. Both endpoints shall derive their read and write code from the same monomorphized union type.

1. The wire tag shall identify the transmitted case by its declaration-order index `0..n-1` (§3.3). The receiver requires no reflection or self-describing type descriptor.
2. The message fabric shall reject a message at the boundary if its case set, payload type or dimensional annotation violates the agreed contract. The receiver shall reconstruct the corresponding native union using its own lifetime classification (§3.1).
3. The endpoints exchange values using BAREWire without invoking the compiler at runtime. Only legacy interfaces may use JSON or other self-describing tags.

These requirements apply across address spaces, processes and hardware boundaries.

### 7.1 Serialization

Serialization shall write the declaration-order tag as a varint or fixed-width integer, followed by the case-specific payload using its serializer. The example uses a fixed-width byte for the tag.

```
serialize_Number(writer, du):            // du : memref<Exi8>, the DU value (§3.1)
    tag = Number.tag(du)
    write_u8(writer, tag)
    switch tag:
        case 0:
            val = Number.IntVal.eliminate(du)
            write_i32(writer, val)
        case 1:
            val = Number.FloatVal.eliminate(du)
            write_f64(writer, val)
```

### 7.2 Deserialization

```
deserialize_Number(reader, arena) -> memref<Exi8>:    // the DU value; region-bounded form of §5.1
    tag = read_u8(reader)
    switch tag:
        case 0:
            val = read_i32(reader)
            return Number.IntVal.construct(arena, val)
        case 1:
            val = read_f64(reader)
            return Number.FloatVal.construct(arena, val)
        default:
            reject_message()
```

### 7.3 Schema Evolution

BAREWire's union schema supports:
- Adding new cases (new tag values)
- Deprecating cases (tag reserved, payload ignored)
- Payload type evolution (within case)

---

## 8. Storage Placement

### 8.1 Placement Context

DU construction places the storage block in the class the lifetime lattice of §3.1 selects for the value. A region/arena is one of those four classes, used when the value is region-bounded; it is not a precondition of construction:

```fsharp
// Scope-bounded: the block is a stack slot, reclaimed at scope exit
let makeNumber (x: int) : Number = IntVal x   // consumed within the caller's scope

// Region-bounded: the arena that covers the value is threaded in
using arena = Arena.create() in
    let n = IntVal 42   // block placed in 'arena'
    consume n

// Program-lifetime: a value constructed once and held to program end
// is placed in the platform's declared immutable program-lifetime space
// (rodata on an ELF target, flash on an MCU), never freed; no arena involved
let table = Add(Const 1, Const 2)   // held by the entry point for the whole run
```

The placements available on a target without a heap are specified in §3.1.

### 8.2 Lifetime Constraints

A DU value SHALL NOT outlive the storage class that holds it. The failure mode differs by class:

```fsharp
let result =
    using arena = Arena.create() in
    let n = IntVal 42   // block placed in 'arena'
    n  // ERROR: 'n' escapes 'arena'; it is neither scope-bounded nor program-lifetime here
```

Escaping a scope does not by itself force this error. A value whose lifetime is statically known to be the whole program is placed in static storage and may be returned and held; only a value that escapes into a lifetime no covering class can satisfy is rejected (and on a no-heap target, "dynamic" is one such rejection).

A closure-valued payload adds a constraint of its own. Constructing a DU value with a closure payload SHALL be an escape point for that closure ([Closure Representation §3.3](closure-representation.md)): the block stores the closure's environment view, not a copy of the environment (§3.4, §9.1), so the closure environment's lifetime class SHALL dominate the storage class of every DU block that holds a view of it. Escape analysis SHALL place the environment in a class whose lifetime covers each such block; a construction for which no covering class exists SHALL be rejected at compile time.

### 8.3 Recursive Structure Placement

For recursive DUs, all nodes in a tree share one arena, and so one storage class: the region that covers the tree when it is region-bounded, or a static-backed arena in the platform's declared program-lifetime space when the whole tree is program-lifetime ([Memory Regions](memory-regions.md), arena backing). Each node links its children by `index` into that shared arena (§3.4, §4.5), so VC-LINK for every link in the tree ranges over one extent.

```fsharp
let expr = Add(Const 1, Add(Const 2, Const 3))
// All four nodes share the class §3.1 selected for 'expr'
```

---

## 9. Complex Payloads

### 9.1 Callable Payloads

A DU case containing an ordinary function or `FnPtr<'F>` uses the same callable
component protocol as a record field
([Closure Representation §2.4](closure-representation.md#24-callable-components-in-aggregates)).
For example:

```fsharp
type Lazy<'T> =
    | Evaluated of 'T
    | Deferred of (unit -> 'T)
```

The `Deferred` payload retains its formation and exact environment instance. Its
code is fixed by a single-alternative family or selected by the payload's finite
alternative selector. The union tag selects the case; the callable selector
selects an alternative *within that case's payload*. Neither is a code address,
and their different roles SHALL remain explicit in the graph. For a family of
`n > 0` callable alternatives the selector domain is exactly `[0, n)`.

```
Deferred storage: { tag, [alternative selector], environment components }
Eliminated ordinary payload: (selected function value, its environment view)
  selector: omitted for a single alternative; never an address
  code:     reconstructed through settled portable control flow, never a data field
  env:      the selected formation's view, retaining captured storage identity
```

Before elimination, the implementation SHALL establish the actual constructor/tag
correspondence and the selected formation's code/environment pairing, receiving
contract and residence obligations. An eliminator reconstructs the ordinary
pair for `func.call_indirect`, or permits a direct `func.call` when settled.
Native-entry payloads retain their separate contract and code lifetime without
an ordinary environment ([FFI Boundary §3.6](ffi-boundary.md#36-interior-records-and-callable-components)).
No callable payload is packed into a data word or stored as an address.

Each construction, payload projection, copy, join and read snapshot retains its
typed participants in the published dependency account. All callable aggregate
rows contribute, including case/tag and formation evidence. Missing, crossed,
duplicated or stale required evidence is rejected before witnessing; changing
support invalidates earlier selection proofs even when the payload's code and
observable result are unchanged.

Interior `Option<FnPtr<'F>>` follows this protocol. `Some` carries a native-entry
component; `None` has no payload and supplies no zeroed or default callable.
`None` is not an extra member of the `Some` payload's callable family. C-boundary
absence conversion is separately admitted under FFI §4; it is not a prerequisite
for ordinary interior construction or matching. Other optional callable values,
including `Option<unit -> 'T>`, retain the ordinary closure rules.

### 9.2 Generic DU Instantiation

Generic DUs are monomorphized:

```fsharp
type Option<'T> =
    | None
    | Some of 'T

let x : Option<int> = Some 42      // Option_int
let y : Option<string> = Some "hi" // Option_string
 
```

Each instantiation generates its own eliminators/constructors with concrete types.

### 9.3 DU Containing DU

When a DU case contains another DU:

```fsharp
type Result<'T, 'E> =
    | Ok of 'T
    | Error of 'E

type Response =
    | Success of Result<string, int>
    | Timeout
```

The `Success` eliminator returns the `index` link of the nested `Result` block (§3.4); the caller views the arena at that offset (§4.5) and eliminates the nested value further.

---

## 10. MLIR Representation

### 10.1 DU Type in MLIR

At the portable middle-end level a DU value is a `memref<Exi8>` view of its storage block, `E` the type's `storage_size` of §2.2. A link from one block to an arena-resident block is a platform-sized `index` (the arena-relative offset of §3.4; the pointer-shaped NTU kind `NTUptr` maps to `index`, not to `!llvm.ptr`, [NTU Types §8.1](ntu-types.md)). The middle end commits to no target:

```mlir
// DU value as a view of its storage block (portable)
%du : memref<Exi8>

// link to an arena-resident block (portable)
%link : index
```

The `!llvm.ptr` form appears only after a target pathway (the LLVM/CPU/MCU pathway) has been selected; it is a lowering of the portable form, not what the middle end emits. See §10.2.1 for the LLVM-pathway realization.

### 10.2 Generated Functions

For each DU type `T` with cases `C₁, ..., Cₙ`, the middle end emits `func.func` declarations over portable types (the DU value as `memref<Exi8>`, a link as `index`, the arena as `memref<?xi8>`). The constructors are shown in their region-bounded form; the scope-bounded and program-lifetime forms omit the `%arena` operand (§5.1):

```mlir
// Tag accessor
func.func @T.tag(%du: memref<Exi8>) -> TagType

// Per-case eliminators
func.func @T.C₁.eliminate(%du: memref<Exi8>) -> PayloadType₁
func.func @T.C₂.eliminate(%du: memref<Exi8>) -> PayloadType₂
...

// Per-case constructors (region-bounded form)
func.func @T.C₁.construct(%arena: memref<?xi8>, %payload: PayloadType₁) -> memref<Exi8>
func.func @T.C₂.construct(%arena: memref<?xi8>, %payload: PayloadType₂) -> memref<Exi8>
...

// BAREWire serialization (if enabled)
func.func @T.serialize(%writer: memref<?xi8>, %du: memref<Exi8>) -> i32
func.func @T.deserialize(%reader: memref<?xi8>, %arena: memref<?xi8>) -> memref<Exi8>
```

A `PayloadTypeᵢ` is the payload's portable type: an inline primitive, a buffer view `memref<?xT>`, an environment view `memref<Exi8>`, or an `index` link (§3.4).

For a callable payload, `PayloadTypeᵢ` abbreviates the separate portable
components of §9.1, not a packed data type. Constructor and eliminator operands
and results expand accordingly; their published selection keeps the code and
environment paired with the same formation and case evidence.

### 10.2.1 LLVM-Pathway Realization

After the LLVM target pathway is selected (CPU/MCU targets), the portable `memref<Exi8>` view lowers to `!llvm.ptr` and an `index` link to a machine address through the pathway's standard `memref` and `index` lowerings, and the eliminator body realizes the case-specific interpretation with LLVM ops:

```mlir
// LLVM pathway only, after target commitment
func.func @Number.FloatVal.eliminate(%du: !llvm.ptr) -> f64 {
    // opaque !llvm.ptr: load the case-specific struct directly, no ptr bitcast
    %struct = llvm.load %du : !llvm.ptr -> !llvm.struct<(i8, i64)>
    %bits = llvm.extractvalue %struct[1] : !llvm.struct<(i8, i64)>
    %f = llvm.bitcast %bits : i64 to f64
    return %f : f64
}
```

A different pathway realizes the same portable eliminator its own way (the FPGA/CIRCT pathway as a field select over a hardware struct, for instance). The `llvm.bitcast` / `!llvm.ptr` forms belong to this pathway, not to the middle end.

### 10.2.2 JSIR-Pathway Realization

> This section binds implementations claiming the **JavaScript Substrate** profile ([Conformance §7](conformance.md)).

The JSIR pathway realizes the generated-function surface of §10.2 over a host object in place of a storage block, under the carrier-realization rule of [Backend Lowering Architecture §4.5](backend-lowering-architecture.md):

1. A DU value SHALL be realized as a host object carrying a discriminant and the case payload.
2. The discriminant value SHALL be the declaration-order case index of §2.2.1. This is the same index the §7.0 wire contract serializes, so a value's in-artifact discriminant and its wire tag agree by construction.
3. `@T.tag` SHALL realize as a read of the discriminant, `@T.Cᵢ.eliminate` as reads of the payload, and `@T.Cᵢ.construct` as construction of the host object. No arena handle exists on this pathway: the host garbage collector owns placement, and every lifetime class of §3.1 has a home.
4. Where a layout-realizing pathway elides the tag of a single-case union ([Native Type Universe §3.3](native-type-universe.md)), this pathway likewise realizes the value as its payload directly.
5. The property names carrying the discriminant and the payload are implementation-defined and SHALL be documented ([Behavior Classification §2](behavior-classification.md)); the discriminant's value is fixed by item 2.
6. Requirement 4 of §12 (tag integrity) binds emitted Clef code: the discriminant is written only by constructors. It does not extend to a host object that foreign code has held. A DU-shaped value returning from foreign code is foreign, and SHALL re-enter Clef only by narrowing ([JavaScript Boundary Semantics §3.2](javascript-boundary.md)).

### 10.3 Inlining Optimization

For simple DUs (all cases primitive, small payloads), eliminators and constructors MAY be inlined at call sites. The semantic model remains the same.

---

## 11. PHG Representation

### 11.1 SemanticKind Extensions

The PHG distinguishes tag extraction, case elimination and case construction. The following declarations describe the information associated with each operation.

```fsharp
type SemanticKind =
    /// Extract the case index using the settled tag type (§3.3)
    | DUGetTag of scrutinee: NodeId * duType: NativeType

    /// Eliminate (extract payload from) a specific case
    | DUEliminate of scrutinee: NodeId * caseIndex: int * caseName: string * payloadType: NativeType

    /// Construct a DU case value (arenaHint names the region when the value is region-bounded per §3.1; None for the stack, static, and heap classes)
    | DUConstruct of caseName: string * caseIndex: int * payload: NodeId option * arenaHint: NodeId option
```

### 11.2 Match Decomposition

The implementation decomposes a `match` over a discriminated union into the following operations.
1. `DUGetTag` for tag extraction
2. Conditional branching on tag value
3. `DUEliminate` in each branch for payload extraction

### 11.3 Type Information Flow

The `DUEliminate` node carries:
- The case name and index (for code generation)
- The payload type (for type-safe extraction)
- Reference to the DU type definition (for eliminator lookup)

### 11.4 Inline Storage and Portable Bitcasting

For inline DUs (small, stack-allocated), all cases share a **fixed-size slot** whose bit width is informed by the settled hypergraph ranges and payload layouts:

```
Number = IntVal of int | FloatVal of float

Storage: { tag: i8, slot: i<W> }   // W settled from hypergraph payload ranges (e.g., 64)
```

**Construction.** For a payload and integer carrier of equal width but different types, the middle end reinterprets the bits with `arith.bitcast` and writes them through the settled slot view with `memref.store`. This requires neither `llvm.*` operations nor an `!llvm.struct` commitment.

```mlir
// FloatVal 3.14 construction — portable middle-end MLIR (width W = 64 from settled hypergraph)
%f = arith.constant 3.14 : f64
%bits = arith.bitcast %f : f64 to i64
%slot = memref.view %buf[%c8][] : memref<16xi8> to memref<1xi64>
memref.store %bits, %slot[%c0] : memref<1xi64>
```

**Elimination.** The middle end reads the slot with `memref.load` and reinterprets its bits at the case payload type with `arith.bitcast`.

```mlir
// FloatVal elimination — portable middle-end MLIR
%slot = memref.view %buf[%c8][] : memref<16xi8> to memref<1xi64>
%bits = memref.load %slot[%c0] : memref<1xi64>
%f = arith.bitcast %bits : i64 to f64
```

The implementation shall settle payload representation, bit widths, slot layout and admitted storage access before emitting portable MLIR. Each target pathway realizes the `arith.bitcast` and `memref` operations for its architecture.

---

## 12. Normative Requirements

1. **View Representation**: The closed `: struct` lifecycle and fault unions of §3.4 SHALL be stored inline. Each other DU value SHALL be a `memref` view of its storage block, whose extent is settled at saturation (§3.1). The block SHALL be placed by the §3.1 lifetime lattice in the storage class whose lifetime covers the value (stack, region, program-lifetime space, or heap). A payload that is itself arena-resident (a nested DU, a recursive case, a collection) SHALL be linked by an `index` satisfying VC-LINK (§3.4), never by an address. No DU value or link SHALL be null or tested for absence.

2. **Type-Safe Elimination**: Each case SHALL have a dedicated eliminator that returns the payload with its declared type.

3. **No Type Coercion in Eliminators**: Eliminators SHALL NOT perform type conversion; they interpret memory with the case-specific type.

4. **Tag Integrity**: The tag value SHALL be set by constructors and read by eliminators; direct tag manipulation is undefined behavior.

5. **Lattice-Driven Placement**: For unions represented by a storage block, DU construction SHALL place the storage block in the storage class the §3.1 lifetime lattice selects for the value (stack when scope-bounded, a region when region-bounded, static storage when program-lifetime, the heap only when genuinely dynamic). An arena/region SHALL be threaded into construction only for a region-bounded value; it SHALL NOT be a precondition of construction for the other classes. On a target without a heap, a DU value that classifies as dynamic SHALL be a compile-time lifetime error, not a heap allocation.

6. **Lifetime Safety**: A DU value SHALL NOT outlive the storage class that holds it. A value whose lifetime is statically known to be the whole program is placed in static storage and MAY be returned and held; a value that escapes into a lifetime no covering class can satisfy SHALL be rejected at compile time.

7. **Monomorphization**: Generic DUs SHALL be fully monomorphized; no runtime type parameters.

8. **BAREWire Compatibility**: DU serialization SHALL follow the BAREWire union contract (§7.0). The wire tag SHALL be the compile-time case index, and endpoints SHALL derive read/write code from the same union type so that conformance holds by construction and non-conforming messages are rejected at the boundary. BAREWire SHALL NOT be conflated with the external BARE encoding it builds on.

9. **Recursive Support**: DUs MAY contain cases with payloads of the same or other DU types.

10. **Inlining Permitted**: Implementations MAY inline eliminators/constructors for optimization while preserving semantics.

11. **JSIR-Pathway Realization**: On the JSIR pathway a union SHALL be realized per §10.2.2. Requirements 1 and 5 and the storage layouts of §§3, 9.1 and 10.1 apply to pathways that realize memory layouts. The remaining requirements, including the callable formation, selection and dependency semantics of requirement 12, apply on every pathway. The host garbage collector discharges placement on the JSIR pathway.

12. **Callable Payloads**: A callable payload SHALL follow [Closure Representation §2.4](closure-representation.md#24-callable-components-in-aggregates) and §9.1: code is fixed by its family or selected by its exact finite selector, never stored as data. Selection SHALL preserve the actual formation's environment, contract and lifetime together with current constructor/tag evidence. Every callable aggregate row SHALL contribute to the dependency account, and stale support SHALL invalidate the selection before witnessing. Interior `Option<FnPtr>` uses this same protocol; C-boundary absence conversion is separate.

---

## 13. Examples

### 13.1 Simple DU

```fsharp
type Color = Red | Green | Blue
```

With minimum-width tags, `Color` occupies one byte. Its three cases have no payload. Case selection uses the tag alone.

### 13.2 DU with Heterogeneous Payloads

```fsharp
type Value =
    | Int of int
    | Float of float
    | String of string
    | Pair of Value * Value
```

- Four cases with different payload sizes
- `Pair` is recursive (contains two `index` links to `Value` blocks in the same arena)
- Each case has its own layout and eliminator

### 13.3 Result Type

```fsharp
type Result<'T, 'E> =
    | Ok of 'T
    | Error of 'E
```

- Two-case generic DU
- Monomorphized per instantiation
- `Result<int, string>` → `Result_int_string`

---
