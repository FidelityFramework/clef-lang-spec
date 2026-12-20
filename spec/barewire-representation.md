---
title: "BAREWire Binary Representation and Interchange"
weight: 675
category: Platform
status: normative
---

BAREWire specifies binary representation, framing, schemas, bounded memory
views and the interchange of platform descriptors.

## 1. Architectural Role

BAREWire defines how Clef components, platform descriptors and foreign interfaces interpret memory extents and byte streams.

1. **Untagged payloads.** The [Program Hypergraph](program-hypergraph.md)
   records source types, measures, layouts and proof obligations. These are
   settled before emission. The BARE payload carries the application data,
   union case indices, presence bits and declared protocol framing. It omits
   compiler reflection data and type, schema, dimension and proof tags.
2. **Interchange modes.** In source-shared interchange, one `.clef` protocol
   module is compiled for Clef/Composer, .NET and [JavaScript/JSIR](javascript-boundary.md)
   from the same source tree. Compile-time adaptations cover only UTF-8 text
   and IEEE 754 bit casts. In schema-shared interchange, a `.bare` schema
   describes the same protocol for implementations in different languages,
   including C, C++, Rust, JavaScript and .NET.
3. **Threaded offsets.** Each encoder or decoder operates on a bounded byte
   extent and passes its resulting offset to the next operation. A failed
   operation passes `Cursor.Fault`. Subsequent operations propagate that
   sentinel without raising exceptions or allocating intermediate cursors.

**NOTE** [BAREWire across memory, IPC and network](/docs/design/javascript-targeting/design-time-spec-runtime-reliability/#barewire-across-memory-ipc-and-network)
illustrates interchange across these boundaries.

## 2. Six-Tier Contract Structure

| Tier | Scope | Normative Requirements |
|---|---|---|
| **Encoding** | Primitive codecs over bounded byte extents | `uint` uses little-endian groups of seven bits (ULEB128), with at most ten bytes for a 64-bit value. `int` applies ZigZag before ULEB128. `u8` through `u64`, `i8` through `i64`, `f32` and `f64` have fixed-width little-endian encodings. `bool` uses `0x00` or `0x01`. A `uint` length precedes `string` and `data`. The `optional` tag is `0x00` or `0x01`. The `union` case tag is a `uint`. |
| **Framing** | Envelopes and stream transport | An envelope contains a one-byte kind tag, a `u32` correlation identifier and a BARE payload. A stream transport prefixes the envelope with a `uint` length. A `Hello` control frame establishes the schema epoch. |
| **Schema** | BARE type vocabulary and compatibility | Schema processing checks well-formedness and compatibility across revisions, computes exact wire-size bounds and packed offsets, and produces canonical `.bare` text. |
| **Hardware** | Peripheral and C ABI struct descriptors | Descriptors specify fixed-width register and struct layouts and ABI alignment profiles. Admission includes checking each descriptor against the selected target ABI. |
| **Memory** | `Region` and zero-copy `View` | The `(offset, length)` of a `View` lies within its backing [memory region](memory-regions.md). Permissions follow the two-bit [access-kind lattice](access-kinds.md). Sub-slicing shall not widen bounds or permissions. |
| **Platform** | Platform description, manifest and proof obligations | CCS/Baker uses the memory-map manifest, consistency checks and declarative proof obligations to verify the description against the [platform word size](platform-bindings.md#platform-descriptor) (`word_size` in `.fidproj`). |

## 3. Normative Requirements

1. **Byte-stream round-trip.** For a valid encoding `encoded` of a `uint`
   (ULEB128), an `int` (ZigZag followed by ULEB128) or a length-prefixed
   frame, decoding `encoded ++ rest` shall recover the exact value and leave
   the exact tail `rest`. Each emitted ULEB128 byte shall be in `[0, 255]`.
2. **Sticky faults.** If a read or write would exceed the backing extent,
   the cursor shall enter `Fault`. Every subsequent step shall retain
   `Fault`. The implementation shall not read or write outside the backing
   extent.
3. **Bounded zero-copy sub-slicing.** Creating a child `View` at
   `(rel_off, sub_len)` within a parent `View` at `(off, len)` shall succeed
   only if `rel_off + sub_len <= len`. The child shall satisfy both
   `off + rel_off + sub_len <= backing_len` and `perm_child <= perm_parent`.
   The implementation shall reject writes to a sub-slice of a `ReadOnly` view (`CLEF4029`, alias `CCS8020`).
4. **Layout evidence.** A matching BAREWire `StructDescriptor` or hardware
   descriptor establishes byte offsets, widths and alignment. The descriptor
   alone shall not discharge the [foreign boundary](ffi-boundary.md#56-boundary-proof-obligations)
   obligations for lifetime, extent or access.
5. **Axis and stride agreement.** The boundary descriptor for an
   [axis-carrying buffer](ntu-dimensional-architecture.md#74-signal-and-named-tensor-axes-rfc-0014)
   shall carry the logical axis signature, physical stride permutation and
   padding agreed by CCS/Baker for both sections. These facts are compile-time
   contract data and are absent from the payload. Disagreement on any of the
   three gives `CCS8567`. A descriptor pin incompatible with the section's
   platform capability gives `CCS8565`.
6. **Cross-section transfers.** A BAREWire contract governs each data edge
   between target sections. The implementation shall verify the contract
   against both platform contexts. The checks include [dimension and scale](ntu-dimensional-architecture.md#73-barewire-contract-verification)
   and, for changes of numeric representation,
   [directional fidelity and error bounds](ntu-dimensional-architecture.md#33-barewire-as-reconciliation-layer).

## 4. Mechanized Verification

The codec properties in §3 concern both the value and the unread suffix.
ULEB128 produces valid octets. Its inverse recovers the unsigned value,
and the inverse of ZigZag recovers the signed value after ULEB128 decoding.
Frame decoding consumes exactly the encoded frame. Cursor operations remain
within bounds, and `Cursor.Fault` persists through subsequent operations.

At storage saturation, the round-trip property combines with the
zero-copy `MemView` sub-slice property. Under the access lattice,
a sub-slice of a `ReadOnly` view stays within the parent extent and cannot
acquire write permission. The decoded value and unread suffix satisfy §3
within those bounds.
