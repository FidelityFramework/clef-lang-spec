---
title: "Clef Type Universe Specification"
weight: 120
category: Language
status: normative
---

## Overview

The Native Type Universe (NTU) associates compile-time coeffects with Clef
types. The [dimensional model](ntu-dimensional-architecture.md) determines
the representation, storage and alignment for each target section.

### Core Principles

CCS shall resolve built-in names, including `string`, `option`, `int` and
`array`, directly to native types without a runtime type library or shadow
types. Clef values are non-null. The cases of `option<'T>` are `Some` and
`None`. APIs express absence with `option<'T>` and failure with
`Result<'T, 'E>`. A [foreign boundary](platform-bindings.md#owned-nullable-return-contracts)
may map a native null to `None`.

**NOTE** [From BCL to NTU](/docs/design/types/bcl-to-ntu/#the-native-type-universe)
explains the distinction between a type and its target representation.

---

## Part 1: Foundational Principles

### 1.1 Type Universe Axioms

The type constructors for composite values are products, sums and functions.
Tuples and records are products. A discriminated union is a sum.
A function maps arguments to a result.

### 1.2 Memory Guarantees

- Value types have no implicit boxing. Their placement follows the applicable lifetime and region.
- The settled representation determines layout.
- Clef types are non-nullable.

### 1.3 Type Equivalences

| Source Type | Underlying Native Representation | Notes |
|-------------|----------------------------------|-------|
| `option<'T>` | Inline tagged union (`None = 0`, `Some = 1`) | Non-null, placed according to the containing value's lifetime (§5.1) |
| `string` | UTF-8 `memref<?xi8>` | The buffer is the value; the byte length is the memref dimension |
| `int` | Integer kind with width selected from the range | A declared boundary width applies only at the boundary |

---

## Part 2: Primitive Types

### 2.1 Unit

The sole value of `unit` is `()`.

| Property | Value | Notes |
|----------|-------|-------|
| **Memory** | Zero-sized (ZST) | No runtime representation |
| **Alignment** | 1 byte | Trivially aligned |
| **MLIR** | (elided) | Not materialized in generated code |

### 2.2 Boolean

The values of `bool` are `false` and `true`.

| Property | Value | Notes |
|----------|-------|-------|
| **Memory** | 1 byte | Applies to stored values, including array elements |
| **Representation** | `i8` | `false` = 0, `true` = 1 |
| **Alignment** | 1 byte | Natural alignment |
| **MLIR** | `i1` or `i8` | Context-dependent |

The implementation shall reject an implicit conversion from `int` to
`bool`. In a conditional expression, `if 1 then ...` is ill-typed and
`if 1 <> 0 then ...` has a Boolean condition.

### 2.3 Integer Kind

The integer kind is `int`, optionally dimensioned as `int<m>`
([Units of Measure](units-of-measure.md)). The implementation shall select
the width from the analysed range and the platform's declared representations
([Width Inference §3](width-inference.md), [NTU Types](ntu-types.md),
[Platform Bindings](platform-bindings.md)). A non-negative range requires
no sign bit.

| Kind | Clef | Width | MLIR type |
|------|------|-------|-----------|
| integer | `int`, `int<dim>` | Smallest declared integer representation covering the analysed range, with the exact required width on fabric. A declared width dimension applies only at a hardware, ABI or atomic-carrier boundary. | `i<w>` from the node, or `index` for an address held by a handle |

1. **Source types.** `int8`, `int16`, `int32`, `int64`, their unsigned forms,
   `byte`, `sbyte`, `uint`, `nativeint` and `unativeint` are not Clef types.
   Width declarations occur in the platform description or at a boundary,
   such as a wire field, an MMIO register, a C ABI parameter or an endpoint.
   The binding descriptor carries the interoperation width. The corresponding
   Clef signature uses `int`.

2. **Precision.** The implementation shall use the full selected integer
   width for the value. It shall reserve no bits for a runtime type tag.

3. **Addresses.** The source language does not admit `nativeint` as a pointer
   ([FFI Boundary §1](ffi-boundary.md)). Addresses occur only in opaque handles
   (`Mmio`, `CHandle<'T>`) and views (`View<'T>`, `ReadOnlyView<'T>`).
   Their realization as `index` or backend pointers occurs below the portable
   witness boundary. A pointer-sized integer, such as an ABI size or offset,
   has type `int` and the boundary representation declared as `Pointer`.

4. **Range coverage.** The representation selected for an arithmetic result
   covers its analysed range. Explicit arithmetic can reduce or saturate the
   result, as in `x % 2^n` or `clamp lo hi x` ([Width Inference §7](width-inference.md)).
   The implementation shall reject a range that a boundary representation
   cannot cover (`CLEF3064`). Warning policy shall not authorize failed
   coverage. [Cross-section transfers](ntu-dimensional-architecture.md#33-barewire-as-reconciliation-layer)
   also have directional fidelity requirements.

The integer's natural alignment is that of its selected representation.
The target platform description declares this alignment. Arrays use the
representation selected for the element range ([Numeric Selection §5](numeric-selection.md)).

> **JSIR pathway** (JavaScript Substrate profile): the host number model is IEEE-754 binary64 with exact integers to 2⁵³. Integer realization on this pathway, including the wide-integer mechanism for widths above 53 bits, is specified in [Width Inference §8](width-inference.md).

### 2.4 Real Kind

The real kind is `float`, optionally dimensioned as `float<m>`. Its
representation depends on the analysed range and the platform declaration.
The names `float32`, `single`, `double` and `float64` do not denote Clef types.

| Kind | Clef | Representation | MLIR type |
|------|------|----------------|-----------|
| real | `float`, `float<dim>` | the argmin of [Numeric Selection §2](numeric-selection.md) over the declared real representations covering the range; unobservable ranges are refused uniformly at commitment ([Numeric Selection §6](numeric-selection.md)) | `f32`, `f64`, a posit or fixed-point format, from the node |

1. **Range commitment.** Every reachable real value, whether `float` or
   `float<m>`, shall have a bounded, observable range enclosure at representation
   commitment. The implementation shall reject an unobservable range
   (`CLEF3067`) without substituting `f64` ([Numeric Selection §6](numeric-selection.md)).

2. **Finite values.** The real kind excludes infinities and NaNs. It has
   one unsigned zero. Division requires a proof of `divisor <> 0`
   ([Numeric Selection §10](numeric-selection.md)).

3. **Conversions.** The implementation shall not implicitly convert between
   integer and real kinds. The conversion `float x` is exact where the
   selected representation holds the integer range. The conversions
   `floor`, `ceiling`, `round` and `truncate` produce integers with the
   corresponding range images ([Width Inference §7](width-inference.md)).

   ```clef
   let x : float = 42       // Error: expected float, got int
   let x : float = 42.0     // OK
   let x : float = float 42 // OK, exact: [42, 42]
   ```

### 2.5 Character

A `char` denotes one Unicode scalar value.

| Property | Value | Notes |
|----------|-------|-------|
| **Memory** | 4 bytes | Full Unicode scalar value |
| **Representation** | `i32` | UTF-32 codepoint (U+0000 to U+10FFFF, excluding surrogates) |
| **Alignment** | 4 bytes | Natural alignment |
| **MLIR** | `i32` | Direct mapping |

The implementation shall reject construction of a surrogate code point
(U+D800 through U+DFFF) as a `char` at compile time or at run time.
Iteration over a [string](#41-string) yields decoded scalar values.
`String.charAt` takes a scalar index. `String.charLength` counts scalar
values and `String.byteLength` counts UTF-8 bytes.

---

## Part 3: Structural Types

Products have contiguous fields with natural alignment unless an explicit
layout applies. A product has no implicit object header. A sum uses a
discriminant subject to the tag-elision rules of [§3.3](#33-discriminated-unions-named-sums).

The implementation shall place a scope-bounded value on the stack, a
region-bounded value in its arena and a program-lifetime value in the
target's declared static storage. Heap placement requires both a dynamic
lifetime and an available heap. Escape from a scope alone does not determine
placement ([Closure Representation §3.3](closure-representation.md#33-escape-analysis)).

### 3.1 Tuples (Anonymous Products)

```fsharp
let pair : int * string = (42, "hello")
let triple : int * string * float = (1, "x", 3.14)
```

Tuple components occur in source order. The implementation shall store
them unboxed, without an intervening reference to the product.

| Property | Value |
|----------|-------|
| **Structural typing** | `int * string` ≡ `int * string` regardless of context |
| **Allocation** | Subject to the lifetime rules in Part 3 |
| **Alignment** | Natural alignment (largest field alignment) |
| **Nesting** | `(a * b) * c` ≠ `a * (b * c)` (different memory layouts) |
| **MLIR** | `tuple<i<w>, memref<?xi8>>` for `int * string` with settled width `w` |

**EXAMPLE** For a tuple with settled component widths `i8`, `i64`, `i8`
and respective alignments of 1, 8 and 1 bytes, the second component starts
at byte 8. The tuple occupies 24 bytes including trailing padding.

```
Memory Layout (with settled field widths i8, i64, i8 and padding):
┌────────┬─────────┬──────────┬────────┬─────────┐
│ i8     │ padding │ i64      │ i8     │ padding │
└────────┴─────────┴──────────┴────────┴─────────┘
  1 byte   7 bytes   8 bytes    1 byte   7 bytes  = 24 bytes
```

### 3.2 Records (Named Products)

```fsharp
type Person = { Name: string; Age: int }
type Point = { X: float; Y: float }
```

| Property | Value |
|----------|-------|
| **Nominal typing** | `Person` ≠ `{ Name: string; Age: int }` (different types) |
| **Field order** | Declaration order for sequential layout. Explicit layouts use the declared byte offsets. |
| **Allocation** | Subject to the lifetime rules in Part 3 |
| **Alignment** | Natural alignment by default. The default record alignment is the greatest field alignment. See [alignment qualifiers](ntu-dimensional-architecture.md#24-alignment-dimension) and [explicit field offsets](type-definitions.md#field-modifiers). |
| **MLIR** | `memref<Exi8>` with field offsets settled at saturation. In `Person`, `Name` is a `memref<?xi8>` view and `Age` has its selected integer width. |

**Callable fields.** A function field or `FnPtr<'F>` field holds a
[callable component](closure-representation.md#24-callable-components-in-aggregates),
not a code address. Its data placement contains only the settled selector and
environment view where needed. A single-alternative field without an environment
needs no component storage; a captured closure still retains its environment.
Formation, contract and lifetime dependencies survive field selection and copies.
This is a Clef layout. A C structure crossing needs the separately admitted
projection described by [FFI Boundary §3.6](ffi-boundary.md#36-interior-records-and-callable-components).

A field's mutability does not affect its offset or representation. The
implementation shall reject assignment by `<-` to an immutable field.
Concurrent mutation requires synchronization.

#### Cache-line separation

The implementation shall apply `struct(alignment = CacheLine)` using the
target's declared cache-line size. A claim of separation between independently
written fields shall additionally establish object extent, separation of
adjacent allocations, alias behaviour and ownership for the relevant accesses.
[Appendix B](#appendix-b-cache-and-memory-hierarchy) specifies the conditions
for target-dependent cache optimizations.

**EXAMPLE** Each counter occupies a separate cache-line-aligned record.
The enclosing record contains two such records by value.

```clef
type CounterSlot : struct(alignment = CacheLine) = {
    mutable Value: int
}

type ThreadCounters : struct = {
    mutable Counter1: CounterSlot
    mutable Counter2: CounterSlot
}
```

### 3.3 Discriminated Unions (Named Sums)

```fsharp
type Shape =
    | Circle of radius: float
    | Rectangle of width: float * height: float
    | Point  // No payload
 
```

**EXAMPLE** A target uses an `i8` tag and an eight-byte alignment for a 16-byte payload.

```
Union: Shape (64-bit platform)
┌──────────┬─────────┬────────────────────────────────────┐
│ Tag (i8) │ padding │ Payload (size of largest variant)  │
└──────────┴─────────┴────────────────────────────────────┘
   1 byte    7 bytes              16 bytes                 = 24 bytes total
```

| Property | Value |
|----------|-------|
| **Minimum tag width** | `i8` through 256 cases and `i16` through 65 536 cases, subject to [platform tag policy](discriminated-union-representation.md#221-platform-aware-tag-width-policy) |
| **Payload size** | Size of the largest case payload |
| **Payload alignment** | Max alignment of any variant's fields |
| **Total alignment** | Max(tag alignment, payload alignment) |
| **MLIR** | `memref<Exi8>` — tag at `[0]`, payload at its literal offset ([Discriminated Union Representation](discriminated-union-representation.md)) |

A union has no block header. The implementation shall assign case indices
in declaration order starting at zero.

```fsharp
type Color = Red | Green | Blue
// Red = 0, Green = 1, Blue = 2

type Result<'T, 'E> = Ok of 'T | Error of 'E
// Ok = 0, Error = 1
 
```

**Single-Case Unions** (newtypes):

```fsharp
type UserId = UserId of int
type Email = Email of string
```

| Property | Value |
|----------|-------|
| **Optimization** | Tag elided - same representation as wrapped type |
| **Runtime size** | `sizeof(int)` for `UserId`, `sizeof(string)` for `Email` |
| **Type safety** | Compile-time distinction, zero runtime overhead |

**Recursive Unions**:

```fsharp
type List<'T> = Empty | Cons of head: 'T * tail: List<'T>
type Tree<'T> = Leaf of 'T | Node of left: Tree<'T> * value: 'T * right: Tree<'T>
```

| Property | Value |
|----------|-------|
| **Recursion** | The recursive field is an `index` (arena link): an arena-relative offset into the arena buffer the value lives in. Every link word carries VC-LINK, `0 <= i < extent(arena)` or `i` = the sentinel's index, quantifier-free (QF_LIA over literals), discharged at saturation before witnessing |
| **Nil (nullary case)** | The zero-slot sentinel: exactly one program-lifetime, immutable node per element type, tag `Nil`, links indexing itself, payload zero-initialised static data that no operation reads. It resides in the platform's declared immutable program-lifetime space, cited by name from the platform description (a `Resides` edge): rodata on an ELF target, flash on an MCU, constant memory on a GPU, initialised BRAM on an FPGA. Never a null; the emptiness test is the literal comparison `tag = Nil` |
| **Cons/Node/Leaf** | Ordinary tagged node, a flat aggregate with a settled layout, placed in an arena by the lifetime lattice of [Closure Representation §3.3](closure-representation.md#33-escape-analysis) |

**EXAMPLE** The following layout assumes an eight-byte head and an eight-byte arena link.

```
Cons cell: List<int>
┌──────────┬─────────┬──────────┬──────────────────────────┐
│ Tag (i8) │ padding │ head: T  │ tail: index (arena link) │
└──────────┴─────────┴──────────┴──────────────────────────┘
   1 byte    7 bytes   8 bytes            8 bytes           = 24 bytes
```

**Layout obligations**: VC-LINK on every link word, VC-GUARD (the discriminant test, `tag = Cons` or `height ≠ 0`, dominates every read of a payload slot on the saturated graph), and the sentinel's residence and immutability are quantifier-free at saturation over the graph's literals: QF_LIA plus a dominance check, no quantifiers. The AVL balance invariant of [§5.4](#54-map) and [§5.5](#55-set) and the list algebra of [§5.3](#53-list) are schema lemmas proven once per recipe shape, never a per-program fixpoint. Every link is always a valid node, so no algorithm over a recursive union has an absence branch: recursion terminates at the sentinel, and a link load is one `memref.load` of an `index`.

For a match on a discriminated union, the implementation shall establish
exhaustiveness at compile time. Failure to prove coverage shall cause
rejection under the [exhaustiveness rules](patterns.md#exhausted-match-rules).
[Pattern match lowering](patterns.md#pattern-match-lowering) specifies
selection and payload access.

---

## Part 4: Reference Types

A reference value is a non-null `memref` view. Its dimension gives the
buffer length. An empty value has dimension zero.

### 4.1 String

```fsharp
let greeting : string = "Hello, World!"
let empty : string = ""
```

**Memory Layout** (`memref<?xi8>`, UTF-8):
```
string = memref<?xi8>
┌────┬────┬────┬─────┬──────┐
│ b0 │ b1 │ b2 │  …  │ bn-1 │   the UTF-8 bytes: the buffer is the value
└────┴────┴────┴─────┴──────┘
  dimension n = byte length, carried by the view; there is no separate length field
```

> **Platform word**: Inside an aggregate (a tuple slot, a record field, a union payload) the view occupies two platform words, its buffer and its dimension: 16 bytes on x86-64 (8-byte word), 8 bytes on thumbv8m/M33 (4-byte word). The bytes themselves are placed by the lifetime lattice of [Closure Representation §3.3](closure-representation.md#33-escape-analysis); a string literal is program-lifetime and immutable, so it resides in the platform's declared immutable program-lifetime space (rodata on an ELF target, flash on an MCU).

| Property | Value |
|----------|-------|
| **Encoding** | UTF-8 |
| **Length semantics** | `String.byteLength` counts UTF-8 bytes (the memref dimension). `String.charLength` counts Unicode scalar values. |
| **Empty string** | A view of dimension 0 over a valid buffer; never a null. `String.isEmpty` is the literal comparison `memref.dim = 0` |
| **MLIR** | `memref<?xi8>` |

**Immutable `char` Array Semantics**: A `string` is treated uniformly as an immutable array of Unicode scalar values (`char`), so iteration (`for c in s do`), head/tail matching (`c :: rest`, where `c : char` and `rest : string`), indexing (`s.[i]`, with required bounds proof `0 <= i && i < String.charLength s`), and zero-copy slicing (`s.[lo..hi]`, returning `string`) apply to `string` by the same rules as `array<char>`. The slice bounds count scalar values and are checked against `String.charLength s`. `String.chars s` remains available as an explicit codepoint view.

```clef
// Iterating over Unicode scalar values
for c in s do
    printfn "%c" c  // c : char (UTF-32 codepoint, 4 bytes)
```

**Zero-Copy Slicing.** The scalar boundaries of a substring determine the byte offset and dimension of a `memref.subview` of the same UTF-8 buffer. No bytes are copied.

**Byte-unit conversions**: `String.fromBytes : array<int> -> string` requires
byte-range and UTF-8-validity evidence. It constructs an immutable snapshot;
`String.toBytes : string -> array<int>` returns an independent mutable snapshot
of those UTF-8 bytes. Neither direction exposes a mutable alias of string
storage. See the [conversion contract](native-type-mappings.md#integer-byte-unit-conversions).

`String.tryFromBytes : array<int> -> option<string>` is the checked conversion
for byte sequences whose text validity is not established statically. Its byte
range and snapshot authority shall still be established. The trusted runtime
validator checks the private snapshot: malformed UTF-8 yields `None`, while
valid UTF-8 yields `Some` of that immutable snapshot. The result follows
the [option storage rules](#51-option). Text validity supplies no
memory-access or bounds authority. See the same conversion contract for
snapshot lifetime and refusal rules.

**JSIR pathway** (JavaScript Substrate profile): `string` is realized as a host string, whose internal encoding is UTF-16 code units. The observable semantics of this section bind unchanged: `String.byteLength` SHALL return the UTF-8 byte count, `String.chars` SHALL yield Unicode scalar values, and indexing SHALL be by codepoint. The `memref<?xi8>` layout and its cost figures are properties of layout-realizing pathways and do not bind on this pathway ([Backend Lowering Architecture §4.5](backend-lowering-architecture.md)).

**Null-Free String Operations**:

| Operation | Clef Signature | Result |
|-----------|----------------|-----------|
| Character search | `String.indexOf c s` → `option<int>` | `None` if absent |
| Checked slice | `String.slice i len s` → `option<string>` | `None` for an invalid range |
| Indexed access | `String.tryItem i s` → `option<char>` | `None` for an invalid index |
| Split | `String.split ... s` → `array<string>` | Native array |
| Emptiness test | `String.isEmpty s` | No null possible |

### 4.2 Array

```fsharp
let numbers : array<int> = [ 1; 2; 3; 4; 5 ]         // ReadOnly (01) default
let scratch : array<int> = mutable [ 1; 2; 3; 4; 5 ] // ReadWrite (11) opt-in
let empty   : array<int> = []                        // ReadOnly dim-0 Flash sentinel
```

**Memory Layout** (`memref<?xT>`):
```
array<'T> = memref<?xT>
┌──────┬──────┬──────┬─────┬────────┐
│ e0   │ e1   │ e2   │  …  │ en-1   │   the elements: the buffer is the value, n * sizeof<'T> bytes, contiguous
└──────┴──────┴──────┴─────┴────────┘
  dimension n = length, carried by the view; there is no separate length field
```

> **Platform word**: Inside an aggregate the view occupies two platform words, its buffer and its dimension: 16 bytes on x86-64, 8 bytes on thumbv8m/M33 (4-byte word). The elements reside in the buffer, placed by the lifetime lattice of [Closure Representation §3.3](closure-representation.md#33-escape-analysis).

| Property | Value |
|----------|-------|
| **Element layout** | Contiguous, naturally aligned |
| **Bounds checking** | Every access is guarded by `0 <= i < memref.dim`; there is no source-level exemption |
| **Empty array** | A view of dimension 0 over a valid buffer; never a null. `Array.isEmpty` is the literal comparison `memref.dim = 0` |
| **MLIR** | `memref<?xT>` |

An array's length is fixed at creation. Its elements are unboxed and
contiguous. Each element of an `array<int>` has the width selected for
the element range.

**NOTE** [Array bounds inference](/docs/internals/verification/proof-composition-and-tooling/#reading-an-array-bounds-proof)
illustrates the proof required at an indexed read.

**Null-Free Array Operations**

| Operation | Clef Signature |
|-----------|----------------|
| Indexed access | `Array.tryItem i arr` → `option<'T>` |
| Predicate search | `Array.tryFind pred arr` → `option<'T>` |
| First element | `Array.tryHead arr` → `option<'T>` |

**Array Module Intrinsics (CCS Layer 1)**:

These operations are fundamental to the array type and are emitted directly by CCS. They require memory allocation and element size knowledge.

| Function | Signature | Description |
|----------|-----------|-------------|
| `Array.zeroCreate` | `int -> array<'T>` | Allocate n elements, zero-initialized |
| `Array.create` | `int -> 'T -> array<'T>` | Allocate n elements, all set to value |
| `Array.init` | `int -> (int -> 'T) -> array<'T>` | Allocate n elements, initialized by function |
| `Array.copy` | `array<'T> -> array<'T>` | Create a copy of the array |
| `Array.length` | `array<'T> -> int` | Return the length of the array (the memref dimension) |
| `Array.get` | `array<'T> -> int -> 'T` | Get element at index (bounds-checked) |
| `Array.set` | `array<'T> -> int -> 'T -> unit` | Set element at index (bounds-checked) |
| `Array.tryItem` | `int -> array<'T> -> option<'T>` | Safe indexed access returning `option<'T>` |
| `Array.isEmpty` | `array<'T> -> bool` | Return true if the dimension is zero |

**Allocation Semantics**: Arrays are allocated in the current memory region (stack arena or actor arena). The allocation strategy is determined by the memory region context, not by the Array function.

### 4.3 Span and ReadOnlySpan

```fsharp
let span : Span<int> = Span(arr, 2, 3)  // View into arr[2..4]
let roSpan : ReadOnlySpan<int> = ReadOnlySpan(bytes)
```

**Memory Layout** (region-backed view):
```
Span<'T> = memref<?xT> view with a dynamic offset
┌──────────┬──────────┬─────┬────────────┐
│ e[off]   │ e[off+1] │  …  │ e[off+n-1] │   a window into the source buffer: nothing owned, nothing copied
└──────────┴──────────┴─────┴────────────┘
  offset off and dimension n carried by the view
```

| Property | Value |
|----------|-------|
| **Ownership** | Non-owning (references backing region) |
| **Lifetime** | Shall not outlive source |
| **Stack only** | Cannot be stored in heap structures |
| **MLIR** | `memref<?xT>` with a dynamic offset, a `memref.subview` of the source (no ownership) |

A span views its source array, string or region without allocation or copying.
The implementation shall reject a span whose lifetime exceeds that of its source.

---

## Part 5: Parameterized Types

CCS shall resolve parameterized types to non-null native representations at compile time.

### 5.1 Option

```fsharp
let maybeValue : int option = Some 42
let nothing : string option = None
```

On a pathway that realizes memory layouts, an option is an inline tagged
union. A scope-bounded local option is eligible for stack storage. The implementation
shall place a retained option and its payload in storage that covers all
uses under the containing value's lifetime and storage contract
([Option Operations Representation §6](option-operations-representation.md#6-normative-requirements)).
The option wrapper shall not require a separate heap allocation.

```
option<'T>  (inline tagged union)
┌─────────────┬────────────────────┐
│ Tag (≥ i8)  │ Payload: 'T        │
└─────────────┴────────────────────┘
   ≥1 byte       sizeof<'T>         + padding
```

| Property | Value |
|----------|-------|
| **Tag values** | `None` = 0, `Some` = 1 |
| **Tag width** | Platform policy, minimum `i8` |
| **Null-freedom** | `None` has tag 0 and carries no null pointer |
| **MLIR** | `memref<Exi8>` over the inline `{tag, payload}` block |

The JSIR pathway (JavaScript Substrate profile) realizes `option<'T>` in
erased or reified form under the proof conditions of
[Option Operations Representation §2.1](option-operations-representation.md#21-jsir-pathway-realization).

**Core Operations**:

- Pattern matching (`match opt with Some x -> ... | None -> ...`)
- `Option.isSome`, `Option.isNone`
- `Option.defaultValue`, `Option.map`, `Option.bind`

### 5.2 Result

```fsharp
let success : Result<int, string> = Ok 42
let failure : Result<int, string> = Error "not found"
```

**EXAMPLE** A layout with a one-byte tag, omitting alignment padding.

```
Result<'T, 'E>
┌──────────┬────────────────────────────────────┐
│ Tag (i8) │ Payload: max(sizeof<'T>, sizeof<'E>)│
└──────────┴────────────────────────────────────┘
```

| Property | Value |
|----------|-------|
| **Tag values** | `Ok` = 0, `Error` = 1 |
| **Storage** | Placement shall cover the lifetime of the result and its retained payload under [Discriminated Union Representation §8.2](discriminated-union-representation.md#82-lifetime-constraints). |
| **MLIR** | `memref<Exi8>` — `{tag, payload}` as a two-case union |

Recoverable failure is represented by `Error`. The implementation shall
reject exception-based control flow ([Error Handling](error-handling.md)).
A `Result` crossing a foreign boundary is subject to the applicable
[BAREWire representation](barewire-representation.md).

### 5.3 List

```clef
let numbers : list<int> = List.of [ 1; 2; 3; 4; 5 ]
let empty : list<int> = Empty
```

**Memory Layout** (cons cells):
```
list<'T>  (tagged node: Empty | Cons)
┌──────────┬─────────┬────────────────────┬──────────────────────────┐
│ tag: i8  │ padding │ head: 'T           │ tail: index (arena link) │
└──────────┴─────────┴────────────────────┴──────────────────────────┘
  1 byte   to align       sizeof<'T>             platform word
                                                (8 bytes x86-64,
                                                 4 bytes thumbv8m)
```

> **Platform word**: `tail` is an `index` (arena link), an arena-relative offset into the arena buffer the list lives in: one platform word, 8 bytes on x86-64 and 4 bytes on thumbv8m/M33. It carries VC-LINK, `0 <= i < extent(arena)`, with `i = 0` the sentinel at offset 0 of that arena, discharged at saturation before witnessing. A link load is one `memref.load` of an `index`.

| Property | Value |
|----------|-------|
| **Empty list** | Index `0`: the sentinel at offset 0 of every hosting arena, a copy of one program-lifetime, immutable sentinel image per element type, tag `Empty`, `tail` = 0, payload zero-initialised static data never read (VC-GUARD: `tag = Cons` dominates every read of `head` on the saturated graph). It resides in the platform's declared immutable program-lifetime space, cited by name from the platform description (a `Resides` edge): rodata on an ELF target, flash on an MCU, constant memory on a GPU, initialised BRAM on an FPGA. No allocation per use |
| **isEmpty** | Literal comparison `tag = Empty`, one load + one compare; never a null check |
| **Immutable** | Always; structural sharing between persistent values is index aliasing within one arena. The sentinel resides `ReadOnly`: a store through it is CLEF4029 at compile time, and consing onto it produces a fresh arena node |
| **Allocation** | Arena or stack, or the platform's declared program-lifetime space for program-lifetime values (immutable or mutable, cited by name from the platform description as for the sentinel above); not GC heap |
| **MLIR** | `index` — link to an arena-placed cons cell ([List Operations](list-operations-representation.md)) |

On a heap-free target, the implementation shall issue a compile-time
lifetime error for a cons cell with a dynamic lifetime.

**NOTE** [Structural sharing](/docs/design/language/collect-yourself/#structural-sharing-immutability-without-the-cost)
illustrates how an update can reuse part of an immutable collection.

### 5.4 Map

```fsharp
let lookup : Map<string, int> = Map.ofList (List.of [("a", 1); ("b", 2)])
let empty : Map<int, string> = Map.empty
```

**Memory Layout** (AVL tree nodes):
```
Map<'K, 'V>  (AVL tree node)
┌────────────────────┬────────────────────┬───────────────────────────┬───────────────────────────┬────────────┐
│ key: 'K            │ value: 'V          │ left: index (arena link)  │ right: index (arena link) │ height: i8 │
└────────────────────┴────────────────────┴───────────────────────────┴───────────────────────────┴────────────┘
     sizeof<'K>           sizeof<'V>             platform word               platform word            1 byte
```

> **Platform word**: `left` and `right` are each an `index` (arena link), an arena-relative offset into the arena buffer the tree lives in: one platform word each, 8 bytes on x86-64 and 4 bytes on thumbv8m/M33. Each carries VC-LINK, `0 <= i < extent(arena)`, with `i = 0` the sentinel at offset 0 of that arena, discharged at saturation before witnessing. A link load is one `memref.load` of an `index`.

| Property | Value |
|----------|-------|
| **Empty map** | Index `0`: the sentinel at offset 0 of every hosting arena, a copy of one program-lifetime, immutable sentinel image per instantiation `Map<'K, 'V>`, `height = 0`, `left` and `right` = 0, `key` and `value` zero-initialised static data that no operation reads (VC-GUARD: `height ≠ 0` dominates every read of `key`/`value` on the saturated graph). It resides in the platform's declared immutable program-lifetime space, cited by name from the platform description (a `Resides` edge): rodata on an ELF target, flash on an MCU, constant memory on a GPU, initialised BRAM on an FPGA. No allocation per use |
| **isEmpty** | Literal comparison `height = 0`, one load + one compare; never a null check |
| **Structure** | Self-balancing AVL tree. Every link is a valid node; insert, lookup, rotate and rebalance read `left`/`right` unconditionally and recursion terminates at the sentinel (`height = 0`), so no operation has an absence branch |
| **Immutable** | Always; structural sharing on update is index aliasing within one arena. The sentinel resides `ReadOnly`: a store through it is CLEF4029 at compile time, and `Map.add` on the sentinel produces a fresh arena node |
| **Allocation** | Arena or stack, or the platform's declared program-lifetime space for program-lifetime values (immutable or mutable, cited by name from the platform description as for the sentinel above); not GC heap |
| **Key constraint** | `'K : comparison` |
| **MLIR** | `index` — link to an arena-placed node ([Map Representation](map-representation.md)) |

**AVL Balance Property**: Height difference between left and right subtrees is at most 1. Rebalancing occurs on `Map.add` when this property would be violated.

### 5.5 Set

```fsharp
let numbers : Set<int> = Set.ofList (List.of [1; 2; 3])
let empty : Set<string> = Set.empty
```

**Memory Layout** (AVL tree nodes):
```
Set<'T>  (AVL tree node)
┌────────────────────┬───────────────────────────┬───────────────────────────┬────────────┐
│ value: 'T          │ left: index (arena link)  │ right: index (arena link) │ height: i8 │
└────────────────────┴───────────────────────────┴───────────────────────────┴────────────┘
     sizeof<'T>             platform word               platform word            1 byte
```

> **Platform word**: `left` and `right` are each an `index` (arena link), an arena-relative offset into the arena buffer the tree lives in: one platform word each, 8 bytes on x86-64 and 4 bytes on thumbv8m/M33. Each carries VC-LINK, `0 <= i < extent(arena)`, with `i = 0` the sentinel at offset 0 of that arena, discharged at saturation before witnessing. A link load is one `memref.load` of an `index`.

| Property | Value |
|----------|-------|
| **Empty set** | Index `0`: the sentinel at offset 0 of every hosting arena, a copy of one program-lifetime, immutable sentinel image per element type, `height = 0`, `left` and `right` = 0, `value` zero-initialised static data that no operation reads (VC-GUARD: `height ≠ 0` dominates every read of `value` on the saturated graph). It resides in the platform's declared immutable program-lifetime space, cited by name from the platform description (a `Resides` edge): rodata on an ELF target, flash on an MCU, constant memory on a GPU, initialised BRAM on an FPGA. No allocation per use |
| **isEmpty** | Literal comparison `height = 0`, one load + one compare; never a null check |
| **Structure** | Self-balancing AVL tree. Every link is a valid node; insert, lookup, rotate and rebalance read `left`/`right` unconditionally and recursion terminates at the sentinel (`height = 0`), so no operation has an absence branch |
| **Immutable** | Always; structural sharing on update is index aliasing within one arena. The sentinel resides `ReadOnly`: a store through it is CLEF4029 at compile time, and `Set.add` on the sentinel produces a fresh arena node |
| **Allocation** | Arena or stack, or the platform's declared program-lifetime space for program-lifetime values (immutable or mutable, cited by name from the platform description as for the sentinel above); not GC heap |
| **Element constraint** | `'T : comparison` |
| **MLIR** | `index` — link to an arena-placed node ([Set Representation](set-representation.md)) |

**Relationship to Map**: `Set<'T>` is structurally equivalent to `Map<'T, unit>` but with optimized layout (no value field).

---

## Part 6: Function Types

Functions are first-class values. The rules for lifting a scope-bounded
buffer into the caller's frame are specified in [§6.3](#63-inline-semantics).

### 6.1 Pure Functions

```fsharp
let add : int -> int -> int = fun x y -> x + y
let apply : ('a -> 'b) -> 'a -> 'b = fun f x -> f x
```

**Representation Strategies**:

| Case | Representation |
|------|----------------|
| **Known call site** | Direct call (no indirection) |
| **Inline function** | Expanded at the call site only when explicitly marked `inline` (scope-bounded buffer lifting) |
| **First-class value** | A function value (`func.constant`) or a closure pair `(fn, env)` |
| **Captures environment** | The closure pair `(fn, env)`: `fn` a function value, `env` a `memref<Exi8>` ([Closure Representation §6.3](closure-representation.md)) |

### 6.2 Closure Representation

When a function captures variables from its environment:

```fsharp
let makeAdder n =
    fun x -> x + n  // Captures 'n'
 
```

**Form** — two SSA values, never packed ([Closure Representation §6.3](closure-representation.md)):
```
Closure = (fn, env)
fn:  a function value (func.constant), not stored as data
env: ┌─────────────────────┐
     │ captured values     │   memref<Exi8>, E = sizeof<env>, literal at saturation
     └─────────────────────┘
```

| Property | Value |
|----------|-------|
| **Environment** | `memref<Exi8>` holding the captured values at literal offsets settled at saturation |
| **Invocation** | `func.call_indirect %fn(%env, args...)`; `fn` and `env` are two SSA values, never packed ([Closure Representation §6.1](closure-representation.md)) |
| **MLIR** | `(fn, env)`: a function value `(memref<Exi8>, args...) -> ret` and `memref<Exi8>` ([Closure Representation §6.3](closure-representation.md)) |

**Closure Allocation**: The environment is allocated on stack or in an arena, or in the platform's declared program-lifetime space for program-lifetime values, cited by name from the platform description (rodata/data on an ELF target, flash/SRAM on an MCU, constant memory on a GPU, initialised BRAM on an FPGA; not GC heap); `fn` is a `func.constant` and is never stored as data. On a heap-free target a closure whose lifetime classifies as dynamic is a compile-time lifetime error, not a silent heap allocation.

### 6.3 Inline Semantics

The implementation shall expand a function body during source elaboration
only for an explicit `inline` definition. Member constraints require neither
`inline` nor a separate `^` sigil ([Types and Type Constraints](types-and-type-constraints.md#member-constraints)).
A function returning a view over its scope-bounded stack buffer shall use
`inline` to lift that buffer into the caller's frame
([Special Attributes and Types](special-attributes-and-types.md)).

The implementation shall reject a recursive `inline` definition
(`let rec inline`) at compile time. Other functions, including platform
library functions, should omit `inline`. The optimizer may inline an
ordinary call without changing its semantics.

```clef
let dot<'V when 'V : (static member Dot : 'V * 'V -> float)> (a: 'V) (b: 'V) = 'V.Dot(a, b)
let inline readln () : string = ...         // required: returns a view over a stack buffer it fills
let double x = x * 2                        // a real function; the optimizer may inline it
```

### 6.4 Partial Application

```fsharp
let add x y = x + y
let add5 = add 5  // Partial application
 
```

**Representation**: Creates a closure capturing applied arguments:
```
add5 = (fn, env)
fn:  func.constant @add_impl
env: { x = 5 } : memref<Exi8>
```

A fully applied curried call shall lower to a direct multi-argument call
without intermediate closures. Partial application creates a flat closure
capturing the supplied arguments ([ClefExpr §5.2](clef-expr.md#52-curried-call-flattening)).

---

## Part 7: Mutable State

Mutation is explicit in the type or the syntax of the operation.

### 7.1 Ref Cells

```fsharp
let counter : int ref = ref 0
counter := !counter + 1  // Mutation
let value = !counter     // Dereference
 
```

**Memory Layout**:
```
ref<'T>
┌────────────────────┐
│ contents: 'T       │
└────────────────────┘
    sizeof<'T>
```

| Property | Value |
|----------|-------|
| **Representation** | Single-field mutable record |
| **Allocation** | Stack, arena, or the platform's declared mutable program-lifetime space for program-lifetime values, cited by name from the platform description (data on an ELF target, SRAM on an MCU; not GC) |
| **MLIR** | `memref<1xT>` |

### 7.2 Mutable Bindings

```fsharp
let mutable x = 0
x <- x + 1  // Direct mutation
 
```

| Property | Value |
|----------|-------|
| **Scope** | Lexical binding; storage covers all admitted uses |
| **Representation** | One shared mutable storage cell |
| **Capture** | By reference to the original cell ([Closure Representation §2.2](closure-representation.md#22-capture-semantics)) |

All references and capturing closures SHALL retain the same mutable cell identity.
Capture SHALL NOT read the cell to substitute a snapshot of its current contents.
The cell's storage SHALL outlive every admitted reference, including references
held by closures. Placement SHALL follow the
[lifetime classification](closure-representation.md#33-escape-analysis) and the
selected target's declared storage; an uncovered lifetime SHALL produce a
compile-time lifetime diagnostic.

### 7.3 Mutable Record Fields

```fsharp
type Counter = { mutable Value: int }

let c = { Value = 0 }
c.Value <- c.Value + 1
```

| Property | Value |
|----------|-------|
| **Layout** | Same as immutable field |
| **Mutability** | Compile-time property |

Cache-line isolation for independently written fields depends on the
layout and separation conditions in [§3.2](#32-records-named-products).

---

## Part 8: Memory Region Types (UMX Integration)

Memory regions are intrinsic to Clef. They constrain storage placement,
layout, access and lifetime. The implementation shall preserve the settled
region and access facts through witness emission as specified in
[NTU Types §3.3](ntu-types.md#33-width-is-never-erased-by-the-checker).
Releasing source type information does not remove the obligation to preserve
the effects of those facts in the target representation.

### 8.1 Memory Regions

The following regions identify storage classes and their access semantics.
The available regions depend on the [platform description](platform-bindings.md#platform-descriptor).

| Region | Use Case | Volatile | Cacheable | Code Generation Effect |
|--------|----------|----------|-----------|------------------------|
| `Stack` | Thread-local automatic | No | Yes | Stack allocation, automatic cleanup |
| `Arena` | Bulk allocation, batch free | No | Yes | Arena allocator calls, scope-bounded |
| `Peripheral` | Memory-mapped I/O | Yes | No | Volatile loads/stores, no reordering |
| `Sram` | General RAM | No | Yes | Standard memory access |
| `Flash` | Read-only program memory | No | Yes | Read-only access, link-time placement |

CCS settles layout and its proof premises on the Program Hypergraph.
A region mismatch is a type error. Allocation follows the selected region.
The witness consumes the settled storage and access facts, including the
volatile semantics of `Peripheral` accesses. Target lowering preserves the
correspondence between each operation and those facts.

### 8.2 Access Kinds

Access kinds are tracked on the Program Hypergraph as a 2-bit permission lattice (`Neither = 00`, `ReadOnly = 01`, `WriteOnly = 10`, `ReadWrite = 11`, discharged via `used ⊆ permitted` in `QF_BV`) with explicit conversion nodes when binding or forwarding restricted capabilities ([Access Kinds](access-kinds.md)):

| Kind | Bitmask | Read | Write | CMSIS | Code Generation Effect |
|------|---------|------|-------|-------|------------------------|
| `Neither` | `00` | No | No | — | Forwarding only; no load or store emitted |
| `ReadOnly` | `01` | Yes | No | `__I` | No store instructions generated |
| `WriteOnly` | `10` | No | Yes | `__O` | No load instructions generated |
| `ReadWrite` | `11` | Yes | Yes | `__IO` | Both permitted |

### 8.3 Hypergraph Region and Access Coeffects

Clef does not expose raw pointers or a `Ptr.*` arithmetic module in source or portable MLIR. Interior values use ordinary Clef syntax (`int`, `array<'T>`, `v <- 5`, `buf.[i] <- 5`) while CCS tracks region and access coeffects on the hypergraph, requiring explicit permission conversions only at binding/forwarding boundaries and explicit contracts at `Mmio` / Farscape / BAREWire external boundaries:

```fsharp
// Program-lifetime immutable data lives in Flash with ReadOnly coeffect (ordinary int/array)
let lookupTable = [ 0; 1; 4; 9; 16 ]
let readFlash (i: int) : int = lookupTable.[i]  // OK: ReadOnly permits loads

// Hardware register bound from a declared Peripheral DeviceGrant (volatile bus width)
let toggleOutput (mask: int) =
    let odr = Mmio.bind32 "gpio" "odr"
    let current = Mmio.read32 odr
    Mmio.write32 odr (current ^^^ mask)
```

**Cache Behavior**: `Stack`, `Arena`, `Sram`, and `Flash` regions are cacheable with standard load/store semantics. `Peripheral` access via `Mmio` bypasses cache and uses volatile memory semantics with required ordering barriers.

### 8.4 Arena as CCS Intrinsic Type

Arena is a CCS intrinsic type.

**Schematic Type Notation**:
```text
Arena<'lifetime>
```

Here `'lifetime` denotes the arena's inferred lifetime identity in the
[coeffect domain](ntu-dimensional-architecture.md#25-temporallifetime-dimension).
This notation states the relationship used by the operation signatures below;
it does not declare source lifetime-parameter syntax. Lifetime orderings SHALL
follow [Memory Regions](memory-regions.md#lifetime-constraints), independently of
the physical-dimension algebra.

**Memory Layout** (NTUCompound 3):
```
Arena<'lifetime>
┌─────────────────┬─────────────────┬─────────────────┐
│ Base: index     │ Capacity: index │ Position: index │
└─────────────────┴─────────────────┴─────────────────┘
     8 bytes           8 bytes           8 bytes       = 24 bytes (64-bit)
```

**Platform word**: Each field is one platform word, so the struct is 3 words. The 24-byte total is the x86-64 instance; on thumbv8m/M33 (4-byte word) the struct is 12 bytes. `Base` here is an internal compiler field, never user-denotable.

| Property | Value |
|----------|-------|
| **CCS Type** | Intrinsic with NTUCompound(3) |
| **Lifetime identity** | Inferred coeffect with region and use-lifetime ordering obligations |
| **Allocation** | Stack, writable static storage or a heap where the target provides one. A writable view requires [writable backing storage](memory-regions.md#arena). |
| **MLIR** | Three-word struct over `memref` + `index` fields |

**CCS Intrinsic Operations**:

| Operation | Type Signature |
|-----------|----------------|
| `Arena.fromArray` | `array<'T> -> Arena<'lifetime>` |
| `Arena.alloc` | `Arena<'lifetime> byref -> int -> View<'T>` |
| `Arena.allocAligned` | `Arena<'lifetime> byref -> int -> int -> View<'T>` |
| `Arena.remaining` | `Arena<'lifetime> -> int` |
| `Arena.reset` | `Arena<'lifetime> byref -> unit` |

**EXAMPLE** The stack buffer has sufficient capacity and satisfies the
[alignment requirement](ntu-dimensional-architecture.md#24-alignment-dimension)
of the allocated view.

```clef
// Arena backed by a bounded array
let arenaMem : array<int> = Array.zeroCreate 4096
let mutable arena = Arena.fromArray arenaMem

// Allocate a bounded writable view from the arena
let buffer : View<int> = Arena.alloc &arena 256

// Arena freed when stack frame exits
```

**Byref Parameter**: Operations that mutate arena state (`alloc`, `reset`) take `Arena<'lifetime> byref` to enable in-place position updates without copying the three-word struct (24 bytes on x86-64, 12 bytes on thumbv8m/M33).

> **See**: [memory-regions.md](memory-regions.md#arena) for detailed Arena semantics.

### 8.5 Hardware Device Regions and Grants

Memory-mapped peripherals are declared via compile-time `DeviceRegion`, `DeviceRegister`, `DeviceMapping`, and `DeviceGrant` contracts and accessed exclusively through opaque `Mmio.bind8/16/32` handles verified against both hardware register permissions and workload grants. See [Platform Predicates §4](platform-predicates.md#4-device-access-consumer) and [Access Kinds](access-kinds.md).

---

## Part 9: Coeffects and Resource Tracking

Coeffects record the context required by a computation. Their carriage and
preservation are specified in [Program Hypergraph](program-hypergraph.md).
Resource ownership and cleanup follow the [Memory Regions](memory-regions.md)
and [Closure Representation](closure-representation.md) contracts.
An [owned nullable foreign return](platform-bindings.md#owned-nullable-return-contracts)
has an explicit release obligation on each exit after acquisition.

---

## Part 10: Interactive Development (clefx)

[Interactive Development](interactive-development.md) specifies the native session
contract. The interactive CLI is named `clefx`, matching the `.clefx` script extension.

### 10.1 Interactive Session Types

CCS shall check session-local and dependency definitions under the same
native type rules as project source. A session shall retain the revision,
compiler-generation and target identities of those judgments.

### 10.2 Lifetimes in Interactive Mode

The ordinary lifetime and memory-region contracts apply to retained interactive
values. A session shall establish storage and code lifetimes before
admitting retained values, reset or unloading.

### 10.3 Native Execution and the Compiler Host

Native interactive execution follows CCS/Baker construction, the versioned
semantic graph, Alex witnessing, admitted MLIR and LLVM JIT invocation. There
is no separate interpreter or hybrid execution mode. A bootstrap host
may execute the compiler and inspect compiler data. It shall not supply
Clef evaluation or the representation of native values
([Interactive Development](interactive-development.md)).

### 10.4 Script File Type Semantics

`.clefx` scripts use the same native type universe as `.clef` modules.
The extension does not introduce managed string, option or object types.

### 10.5 Cross-Compilation Type Considerations

Type layouts, numeric widths, `index` width and pointer-handle representation
follow the selected target's declarations and ABI. They do not inherit the
compiler host's layout. Checking or inspecting a target-dependent type is
separate from executing code for that target; native invocation requires a
compatible execution environment. Target changes invalidate dependent session
judgments and execution products.

---

## Appendix A: Type Mapping to MLIR

| Clef Type | MLIR Type |
|-----------|-----------|
| `unit` | (none - ZST) |
| `bool` | `i8` |
| `int` | `i<w>` (settled from range analysis; `index` for arena/dimension links) |
| `float` | `f32`, `f64`, posit, or fixed-point (selected per `numeric-selection.md`) |
| `string` | `memref<?xi8>` |
| `option<'T>` | `memref<Exi8>` over the inline `{tag, payload}` block, placed under [§5.1](#51-option) |
| `'a * 'b` | `tuple<A, B>` |
| Record | `memref<Exi8>` (settled layout) |
| DU | `memref<Exi8>` (`{tag, payload}`) |
| `'a -> 'b` | `(A) -> B` — a `func` value |

---

## Appendix B: Cache and memory hierarchy

### Cache Hierarchy Awareness

An implementation that applies a cache optimization shall establish the
following facts for the selected target.

| Concern | Required facts and limits |
|---------|---------------------------|
| Cache-line alignment | Use the selected target's line size and alignment; 64 bytes is one target value, not a language constant. |
| False-sharing analysis | Requires actual allocation extents, aliases, access ownership and coherence granularity. Mutable fields alone do not prove sharing or automatic prevention. |
| Footprint and working set | Settled BAREWire layouts bound represented bytes; live instance counts, demanded data and access behavior determine the active working set. |
| Cache capacity and residency | Capacity fit is a necessary candidate assessment, not a residency proof. Associativity, address mapping, competing activity and reuse can change observed misses. |
| Placement and scheduling | Region choice, thread/actor placement and batching require their own ownership, affinity and scheduling contracts; ordinary arenas do not reserve hardware cache tiers. |

### Memory Hierarchy Management

An assessment shall distinguish an established layout or extent from a
performance estimate. Capacity fit alone establishes neither residency nor
authority to bypass a cache. Capacity and optimization thresholds are
properties of the selected target profile.

Eager evaluation, fusion, prefetching and batching shall preserve demand,
effects and lifetimes. A claim of improved performance requires target-specific
evidence. Advice should identify the profile and assumptions. The absence
of an estimate is not a language error. A violation of an admission or
correctness requirement retains its specified diagnostic.

**NOTE** [Cache analysis on CPUs](/docs/internals/hardware/cache-aware-compilation-cpu/#compile-time-cache-behavior-analysis)
illustrates the difference between the bytes used and the lines fetched.
[*The Program Hypergraph*, §4](https://arxiv.org/abs/2603.17627) describes
the joint constraints on buffer extents, placement, routing and synchronization.
