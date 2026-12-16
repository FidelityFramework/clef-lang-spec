---
key: spine-0232
title: Spine 232: NTU multi-dimensional substrate, WidthDimension, alignment, and coeffect preservation
track: rfc
status: draft
---

## Summary

A change set in `clef-lang-spec/spine/`, unifying Clef's existing numeric, region, access, alignment, and lifetime coeffects.

**Decided 2026-12-16:** Option 1 — omit `struct(layout = Packed)` under Invariant 8, keep `Natural`, `CacheLine`, and `Page` alongside `Auto`, `SoA`, `BitPacked`, `Explicit` + `with offset(n)`, and `BAREWire`, and guard misaligned `Explicit` fields statically (value reads/writes lower safely with explicit unaligned loads/stores, while forming a `byref`/`inref`/`outref` borrow or performing an atomic or `volatile` access on a misaligned field is refused via `diag.ntu.misaligned-field-access`). The project owner's words: `"Option 1"`. The alternative considered was admitting `struct(layout = Packed)` on interior structs. Sets 139 and 154 are updated the same day. The other calls in this set are proposals in their wording.

Unifies Clef's existing numeric, region, access, alignment, and lifetime coeffects (sets 24, 47, 145, 154, 155, 167, 170, 171, 222–225) under the **Native Type Universe (NTU)** multi-dimensional substrate specified in `archive/spec/ntu-types.md` (§§1, 2.1, 2.3, 3.3) and `archive/spec/ntu-dimensional-architecture.md` (§§1–2, 4–5):
- **NTU multi-dimensional substrate (`term.ntu`):** Types carry orthogonal compile-time coeffects — numeric width/representation, memory region/space, access kind, alignment, and temporal lifetime — resolved against platform declarations (`PlatformContext`) at saturation without exposing width-named types or raw addresses in user source.
- **Platform-declared `WidthDimension` (`Selected` vs `Resolved`):** Every interior numeric value uses `Selected` width derived from its analyzed range enclosure (sets 170–171). A platform-declared `WidthDimension` (such as `Pointer`, `Register`, or a fabric port width declared by the platform description, never hard-coded by source or FFI headers) is used **strictly at hardware, ABI, or atomic-carrier boundaries** — never widening interior `int` values away from those boundaries (`archive/spec/prospero-supervision.md` §4, `ntu-types.md` §2.1).
- **Non-erasure of width & representation coeffects through lowering (`ntu-types.md` §3.3, `ntu-dimensional-architecture.md` §§4.3, 5.2):** Once settled on the Program Hypergraph, width, range, alignment, and representation facts survive to witness emission; downstream witnesses (Alex) consume those settled annotations directly without recomputing widths or re-consulting platform context.
- **Platform-resolved alignment qualifiers (`term.alignment`) & misaligned `Explicit` field guard:** Formalizes `Natural` (type's natural size-dependent alignment), `CacheLine` (target cache-line size, e.g., 64B x86 / 128B Apple Silicon, already used in `structOfArrays(alignment = CacheLine)` in sets 154 and 227), and `Page` (target memory page boundary for DMA/mapping), omitting `struct(layout = Packed)` under Invariant 8. On `struct(layout = Explicit)` records, value reads and writes of a field whose statically computed alignment (`gcd` of enclosing struct alignment and field byte offset) is below its natural alignment remain safe (NTU lowers them with explicit unaligned loads/stores, e.g. `align 1`), while taking a `byref`/`inref`/`outref` borrow or performing an atomic or `volatile` access on that misaligned field is refused at compile time (`diag.ntu.misaligned-field-access`).

```
NTU multi-dimensional substrate (archive/spec/ntu-types.md & ntu-dimensional-architecture.md)
├─ orthogonal coeffects         width/range (170–171), region (167, 222–225), access (145), alignment, lifetime
├─ WidthDimension (boundary)    Selected (interior range-inferred) vs Resolved (platform-declared Pointer/Register/port
│                               strictly at ABI, hardware, or atomic-carrier boundaries; never widens interior int)
├─ non-erasure to witness       settled width/range/alignment/representation facts survive PHG -> Alex without recomputation
└─ platform-resolved alignment  Natural, CacheLine (platform cache line), Page (platform page boundary)
   ├─ struct(layout = Packed)   omitted under Invariant 8: use Explicit + offset(n) / BitPacked / BAREWire (decided 2026-12-16)
   └─ misaligned Explicit field value read/write safe (explicit unaligned load/store); &borrow / atomic / volatile refused
```

Where each entry comes from: `archive/spec/ntu-types.md` §§1, 2.1, 2.3, 3.3; `archive/spec/ntu-dimensional-architecture.md` §§1–2, 4–5; `archive/spec/prospero-supervision.md` §4; sets 24, 47, 145, 154, 155, 167, 168, 170, 171, 172, and 227.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is the Native Type Universe (NTU)? | Clef's multi-dimensional compile-time type substrate attaching orthogonal width/range, memory region, access kind, alignment, and lifetime coeffects to types without exposing width-named types or raw addresses in source | `term.ntu`, `rule.ntu.coeffects-preserved` |
| When is a platform-declared `WidthDimension` (`Pointer`, `Register`, port width) used vs range-inferred `Selected` width? | `Selected` width governs all interior numerics; `Resolved (WidthDimension ...)` is used strictly at ABI, hardware, or atomic-carrier boundaries, never widening interior values away from those boundaries | `term.width-dimension`, `rule.ntu.width-dimension-boundary-only` |
| May downstream lowering / witness passes recompute numeric widths or drop settled coeffects? | No: settled width, range, alignment, and representation coeffects survive PHG publication and are consumed directly by witness emission without recomputation | `rule.ntu.coeffects-preserved` |
| Which platform-resolved alignments does Clef supply? | `Natural`, `CacheLine` (target cache-line boundary), and `Page` (target memory page boundary), with no `Packed` interior struct modifier (use `Explicit` + `offset(n)`, `BitPacked`, or BAREWire for packed wire formats; decided 2026-12-16) | `term.alignment`, `rule.ntu.alignment-resolution` |
| How are misaligned fields in `struct(layout = Explicit)` guarded? | Value reads and writes remain safe (NTU lowers them with explicit unaligned loads/stores, e.g. `align 1`), while forming a `byref`/`inref`/`outref` borrow or performing an atomic or `volatile` access on a field whose `gcd(structAlign, offset)` is less than its natural or carrier alignment is refused (`diag.ntu.misaligned-field-access`) | `rule.ntu.misaligned-field-no-borrow` |

**In a program.**

| Written | Outcome |
|---|---|
| `type ControlPlane : structOfArrays(alignment = CacheLine), noCopy = { ... }` | accepted: aligned to platform cache line (64B x86 / 128B Apple Silicon) |
| `type DmaRing : struct(alignment = Page) = { ... }` | accepted: aligned to platform page size (e.g. 4KB) |
| `type WireHdr : struct(layout = Explicit) = { A: int with offset(0); B: int with offset(1) }` | accepted (set 155 explicit offsets) |
| `let v = wireHdr.B` (value read of misaligned `Explicit` field at offset `1`) | accepted: NTU lowers with explicit unaligned load (`align 1`) |
| `&wireHdr.B` (borrowing misaligned `Explicit` field at offset `1`) | refused (`diag.ntu.misaligned-field-access`): `gcd(structAlign, 1) = 1 < naturalAlign` |
| `type P : struct(layout = Packed) = { Tag: int; Payload: int }` | refused: use `struct(layout = Explicit)` + `offset(n)` or BAREWire schema |
| Interior `let idx = 0 .. 15` on 64-bit CPU | `Selected` width (`u8` / `i4` on fabric), NOT widened to `Register`/`Pointer` |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `ntu-types.md` §2.2's bare-`float` `f64` default was already superseded by set 171 (decided 2026-12-14: all unobservable reals are refused uniformly with integers) | set 171 |
| Platform descriptions (`Fidelity.Platform`) declare `WidthDimension` values (`Pointer`, `Register`, fabric port widths), `CacheLine`, and `Page` sizes; user source and FFI headers never enumerate fixed C-style type widths | `rule.ntu.width-dimension-boundary-only` and `rule.ntu.alignment-resolution` |
| Value reads and writes of a misaligned `Explicit` field (`let v = wireHdr.B`) remain completely safe because NTU lowers them with explicit unaligned loads/stores (`align 1`), whereas borrows, atomics, and volatile accesses require aligned addresses | `rule.ntu.misaligned-field-no-borrow` |

**Three calls I made.**

1. **Omit `struct(layout = Packed)` under Invariant 8, keeping `Natural`, `CacheLine`, and `Page` alignments alongside `Auto`, `SoA`, `BitPacked`, `Explicit` + `offset(n)`, and `BAREWire`, and guard misaligned `Explicit` fields statically.** Confirmed 2026-12-16. Because `struct(layout = Explicit)` allows arbitrary byte offsets such as `with offset(1)`, forbidding `&borrow`, atomic, and `volatile` accesses whenever `gcd(structAlign, offset) < fieldAlign` closes the misaligned-reference soundness hole cleanly while keeping value reads/writes safe via unaligned loads/stores.
2. **Enter `term.ntu`, `term.width-dimension`, and `term.alignment` under a dedicated section `sec.representation.ntu` in `ch.representation`** so the NTU dimensional model is first-class in Clause 9 (`Representation and regions`).
3. **Enter `diag.ntu.misaligned-field-access`** (code allocated by `sync-diagnostics.fsx` once the current batch is decided), alongside `diag.CCS8534` (`CLEF7026`) for arena backing alignment and `diag.CCS8012` (`CLEF3064`) for boundary width non-coverage.

**The alternative, not chosen.** Admit `struct(layout = Packed)` on value-layout structs (eliminating inter-field padding automatically, lowering field accesses with unaligned loads/stores where required, and statically forbidding `&x.field` `byref`/`inref`/`outref` borrows of potentially unaligned fields).

**Left to later sets.**

- Heterogeneous multi-stack compilation sections (CPU / GPU / FPGA / NPU) and cross-target transfer fidelity (set 233). *Settled 2026-12-16 by set 233 (per-target sections via BAREWire; lossy transfers `< 1.0` fail closed via `CCS8012` without an explicit error-bound contract).*

**Found in the chapters, not resolved.**

- **`archive/spec/ntu-dimensional-architecture.md` §2.4** lists `Packed` alongside `Natural`, `CacheLine`, and `Page`, whereas **`archive/spec/type-definitions.md`** specifies `struct(layout = Explicit | Sequential | Auto | BitPacked)` and never defines a `Packed` borrow restriction.

:::add{key=sec.representation.ntu kind=section parent=ch.representation after=sec.representation.closures}
# Native Type Universe (NTU) and platform dimensions
The multi-dimensional compile-time type substrate, platform-declared width dimensions, alignment qualifiers, and coeffect preservation through lowering.
:::

:::add{key=term.ntu kind=term parent=sec.representation.ntu forms="NTU,Native Type Universe"}
# Native Type Universe
Clef's multi-dimensional compile-time type substrate attaching orthogonal width and [range enclosure][term.range-enclosure], [memory region][term.region], [access kind][term.access-kind], [alignment][term.alignment], and lifetime coeffects to types without exposing width-named numeric types or raw pointer addresses in source.
:::

:::add{key=term.width-dimension kind=term parent=sec.representation.ntu after=term.ntu forms="width dimension,WidthDimension"}
# width dimension
A target-declared boundary bit-width name supplied by the [platform description][term.party.platform-description] (such as `Pointer`, `Register`, or a fabric port width), used strictly at ABI, hardware, or atomic-carrier boundaries.
:::

:::add{key=term.alignment kind=term parent=sec.representation.ntu after=term.width-dimension forms="alignment,alignment qualifier,CacheLine,Page"}
# alignment
A compile-time layout constraint resolved against the [platform description][term.party.platform-description]: `Natural` (type's natural size-dependent alignment), `CacheLine` (target cache-line boundary), or `Page` (target memory page boundary).
:::

:::add{key=rule.ntu.width-dimension-boundary-only kind=rule parent=sec.representation.ntu keyword=SHALL binds=term.party.implementation
       subject=term.width-dimension}
The implementation SHALL select bit widths for interior numeric values from their analyzed [range enclosure][term.range-enclosure] (`Selected` width), resolving a platform-declared [width dimension][term.width-dimension] strictly at hardware, ABI, or atomic-carrier boundaries without widening interior values away from those boundaries.
:::

:::add{key=rule.ntu.coeffects-preserved kind=rule parent=sec.representation.ntu keyword=SHALL binds=term.party.implementation
       subject=term.ntu}
Once [Native Type Universe][term.ntu] coeffects (width, [range enclosure][term.range-enclosure], [alignment][term.alignment], [memory region][term.region], [access kind][term.access-kind], and [representation][term.representation]) are settled on the Program Hypergraph, the implementation SHALL preserve them through witness emission without erasing, weakening, or recomputing them downstream.
:::

:::add{key=diag.ntu.misaligned-field-access kind=diagnostic parent=sec.representation.ntu code=CLEF7044}
# misaligned Explicit struct field borrow, atomic, or volatile access
A program forms a `byref`, `inref`, or `outref` borrow, or performs an atomic or `volatile` access, on a field of a `struct(layout = Explicit)` record whose statically computed alignment (`gcd` of the enclosing struct alignment and the field byte offset) is less than the field's natural or carrier alignment.
:::

:::add{key=rule.ntu.alignment-resolution kind=rule parent=sec.representation.ntu keyword=SHALL binds=term.party.implementation
       subject=term.alignment}
The implementation SHALL resolve `Natural`, `CacheLine`, and `Page` [alignment][term.alignment] qualifiers from the target [platform description][term.party.platform-description] at saturation, enforcing declared alignment on layout and [Arena region][term.region.arena] backing storage (without an interior `Packed` struct modifier; packed wire layouts use explicit offsets or [BAREWire][term.barewire]).
:::

:::add{key=rule.ntu.misaligned-field-no-borrow kind=rule parent=sec.representation.ntu keyword="SHALL NOT" binds=term.party.program
       subject=term.alignment raises=diag.ntu.misaligned-field-access}
A program SHALL NOT form a `byref`, `inref`, or `outref` borrow via a [borrow expression][term.expression.borrow], or perform an [atomic operation][term.atomic-operation] or [volatile modifier][term.field-modifier.volatile] access, on a [field][term.field] of a `struct(layout = Explicit)` record whose statically computed [alignment][term.alignment] (`gcd` of the enclosing struct alignment and the field byte offset) is less than the field's natural or carrier alignment.
:::
