---
title: "BAREWire Binary Representation and Interchange"
weight: 675
category: Platform
status: normative
---

This chapter defines BAREWire: Clef's zero-tag binary representation, framing, schema, bounded memory-view, and platform-descriptor interchange contract. BAREWire connects compile-time declarations to concrete byte layouts without carrying type, schema, dimension, or proof tags in lowered payloads.

## 1. Architectural Role

BAREWire governs how participating Clef components, platform descriptors, and foreign boundaries interpret memory extents and transmitted byte streams:

1. **Untagged lowered payloads.** Source types, units of measure, layouts, and proof obligations live on the [Program Hypergraph](program-hypergraph.md) and are discharged before emission. Lowered BARE payloads carry only application union case indices, presence bits, and declared protocol framing — never compiler reflection or runtime schema tags.
2. **Dual interchange modes.** BAREWire operates in two modes:
   - *Source-shared*: one `.clef` protocol module compiled across Clef/Composer, .NET, and [JavaScript/JSIR](javascript-boundary.md) targets from a single source tree (with compile-time substrate shims only for UTF-8 text and IEEE-754 bit casts).
   - *Schema-shared*: a `.bare` schema artifact emitted for cross-language interchange (C, C++, Rust, JavaScript, .NET) where source cannot be shared.
3. **Zero-exception, threaded-offset encoding.** Every encoder and decoder primitive operates over a bounded byte extent using threaded offsets and a sticky fault sentinel (`Cursor.Fault`). A faulted offset propagates monotonically through every subsequent write or read without throwing runtime exceptions or allocating intermediate cursors.

## 2. Six-Tier Contract Structure

| Tier | Scope | Normative Requirements |
|---|---|---|
| **Encoding** | Primitive codecs over bounded byte extents | `uint` uses 7-bit little-endian ULEB128 (at most 10 bytes for 64-bit values); `int` applies ZigZag mapping before ULEB128; `u8`..`u64`, `i8`..`i64`, `f32`, `f64` are fixed-width little-endian; `bool` is `0x00` or `0x01`; `string`/`data` are `uint`-length-prefixed; `optional` uses `0x00`/`0x01` tag; `union` uses `uint` case tag. |
| **Framing** | Envelope and stream transport | An envelope carries a 1-byte kind tag, a `u32` correlation identifier, and a BARE payload; stream transports prepend a `uint` length prefix, and control `Hello` frames establish the schema epoch. |
| **Schema** | Fixed BARE type vocabulary and compatibility | Validates schema well-formedness, computes exact wire-size bounds and packed offsets, checks evolution compatibility, and emits canonical `.bare` text. |
| **Hardware** | Peripheral and C ABI struct descriptors | Declares fixed-width hardware register and struct layouts, ABI alignment profiles, and validates that every declared descriptor agrees with the selected target ABI before admission. |
| **Memory** | `Region` and zero-copy `View` | Every `View` carries `(offset, length)` bounded within its backing [Memory Region](memory-regions.md) and inherits permissions monotonically under the 2-bit [Access Kinds](access-kinds.md) lattice. Sub-slicing SHALL NOT widen bounds or permissions. |
| **Platform** | Platform description, manifest, and proof obligations | Supplies the memory-map manifest, consistency checks, and declarative proof obligations consumed by CCS/Baker and verified against `.fidproj` `word_size` ([Platform Bindings](platform-bindings.md)). |

## 3. Normative Requirements

1. **Exact byte-stream round-trip.** Decoding a valid encoded `uint` (ULEB128), `int` (ZigZag + ULEB128), or length-prefixed frame from `encoded ++ rest` SHALL recover the exact value and exact remaining tail `rest`, with every emitted ULEB128 byte strictly in `[0..255]`.
2. **Sticky fault propagation.** Once any read or write exceeds the backing extent capacity, the cursor enters `Fault` and every subsequent step SHALL remain `Fault` without reading or writing out-of-bounds memory.
3. **Bounded zero-copy sub-slicing.** Creating a child `View` at `(rel_off, sub_len)` from a parent `View` `(off, len)` over backing extent `backing_len` SHALL succeed only when `rel_off + sub_len <= len`, preserving `off + rel_off + sub_len <= backing_len` and `perm_child <= perm_parent`. Any sub-slice of a `ReadOnly` view SHALL reject write operations (`CCS8020`).
4. **Layout facts are not ownership or access proofs.** A matching BAREWire `StructDescriptor` or hardware descriptor establishes byte offsets, widths, and alignment only; it SHALL NOT by itself discharge [FFI Boundary §5.6](ffi-boundary.md#56-boundary-proof-obligations) lifetime, extent, or access obligations.
5. **Axis signature and stride reconciliation.** A boundary descriptor for an axis-carrying buffer ([NTU Dimensional Architecture §7.4](ntu-dimensional-architecture.md#74-signal-and-named-tensor-axes-rfc-0014)) SHALL carry the logical axis signature, the physical stride permutation, and the padding agreed by CCS/Baker for both sections. These facts are compile-time contract data and do not appear in lowered payloads. Disagreement between the sections on any of them is `CCS8567`. A descriptor pin that conflicts with a section's platform capability is `CCS8565`.

## 4. Mechanized Verification

The core wire-encoding, framing, sticky-cursor, and zero-copy view laws of this chapter are mechanized with zero axioms under `theories/` and verified via `./build.ps1 proofs verify` and `./build.ps1 runners run --name barewire-suite`:

- [BareWireCodec.v](../theories/Boundary/BareWireCodec.v) (`ClefSpec.Boundary.BareWireCodec`): `uleb128_bytes_valid`, `uleb128_roundtrip_exact`, `sleb_zigzag_byte_roundtrip`, `bare_frame_roundtrip_exact`, `cursor_fault_sticky`, `cursor_run_in_bounds`, and `view_subslice_bounds_and_perm_safe`.
- [WorkspaceBridge.v](../theories/EndToEnd/WorkspaceBridge.v) (`ClefSpec.EndToEnd.WorkspaceBridge`): `storage_saturation_and_barewire_e2e_sound` composing BAREWire wire round-trips and `ReadOnly` zero-copy `MemView` sub-slicing with `ClefSpec.Semantics.AccessLattice`.
