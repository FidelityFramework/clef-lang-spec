---
key: spine-0154
title: Spine 154: the structOfArrays trait and View.disjoint
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** `structOfArrays` denotes an explicit columnar record of 2+ immutable `View` / `array` fields (implies `struct`, supports `alignment = ...`), paired with the erased `View.disjoint` predicate. The project owner's words: "1". The alternatives considered were AoS-to-SoA scalar record transformation and dropping the explicit `structOfArrays` trait. The other calls in this set are proposals in their wording.

The hundred-and-twenty-fifth set of the expression layer. Sets 139 and 145 left `structOfArrays` and `View.disjoint`. In `access-kinds.md` (§"View Disjointness (`View.disjoint`) and Two-Tier Inferred `StructOfArrays`") and `type-definitions.md` (lines 298 and 314–318), Clef supports columnar Struct-of-Arrays records made of `View` / `ReadOnlyView` / `array` column handles, paired with an erased contract predicate `View.disjoint` that proves two views do not overlap in storage without exposing raw addresses. This set enters `structOfArrays` and `View.disjoint` and settles that the explicit `structOfArrays` trait validates a columnar record of immutable `View`/`array` fields (matching `DocEntrySoA` in `type-definitions.md`).

```
View.disjoint a b              erased contract predicate (ReadOnlyView<'A> -> ReadOnlyView<'B> -> bool)
├─ usable in erased contracts  require, ensure, prove, invariant (CCS8485 in executable code)
└─ zero runtime cost           proved statically from types, regions, slices, or SoA columns

type R : structOfArrays = { ... }
├─ explicit columnar record of immutable View / ReadOnlyView / array fields (implies struct) (decided)
├─ or scalar record { X: float; Y: float } transformed into column arrays on array<R>        (not chosen)
└─ or drop the explicit structOfArrays trait (rely on inferred SoA on struct records only)   (not chosen)
```

Where each entry comes from: the decision; `access-kinds.md`, "View Disjointness (`View.disjoint`) and Two-Tier Inferred `StructOfArrays`" (lines 153–162); `type-definitions.md`, "Type Traits" (lines 298 and 314–318); `erasable-contracts.md` §2 item 9; sets 11, 60, 74, 139, and 145.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is `View.disjoint`? | An erased contract predicate `ReadOnlyView<'A> -> ReadOnlyView<'B> -> bool` stating that two views share no overlapping storage | `rule.view.disjoint.supplied`, `rule.view.disjoint.erased-only` |
| May `View.disjoint` be called in executable runtime code? | No, refused (`CCS8485`): it exists only in erased contracts (`require`, `ensure`, `prove`, `invariant`) | `rule.view.disjoint.erased-only` |
| What is the `structOfArrays` trait? | A type trait on a record definition declaring explicit columnar Struct-of-Arrays layout (with optional `alignment = Natural \| CacheLine \| Page`) | `term.type-trait.struct-of-arrays` |
| What does `structOfArrays` require of the record? | A record definition whose fields are immutable `View`, `ReadOnlyView`, `WriteOnlyView`, or `array` columns (at least two), held in place like `struct` (decided) | `rule.struct-of-arrays.columnar-record` |

**In a program.**

```clef
type DocEntrySoA : structOfArrays(alignment = CacheLine), noCopy = {
    TextOff : View<int>
    TextLen : View<int>
}
```

| Written | Gives |
|---|---|
| `type DocEntrySoA : structOfArrays = { TextOff : View<int>; TextLen : View<int> }` | accepted: immutable columnar record, value-layout like `struct` |
| `type Bad : structOfArrays = { X : float; Y : float }` | refused: fields are scalars, not column handles |
| `type Bad2 : structOfArrays = { mutable ColA : View<int>; ColB : View<int> }` | refused: column fields must be immutable |
| `type Bad3 : structOfArrays = A of int \| B of string` | refused: `structOfArrays` applies to records only |
| `require (View.disjoint (View.asReadOnly a) (View.asReadOnly b))` | accepted: erased contract obligation proved at compile time |
| `if View.disjoint (View.asReadOnly a) (View.asReadOnly b) then 1 else 0` | refused (`CCS8485`): `View.disjoint` is not permitted in executable code |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Because `structOfArrays` implies `struct` value layout, `noCopy` (set 142) can be combined with `structOfArrays` without repeating `struct` | `rule.struct-of-arrays.columnar-record` (matching `DocEntrySoA` in `type-definitions.md` line 314) |
| `View.disjoint` never exposes raw pointer addresses or runtime pointer comparison | `rule.view.disjoint.erased-only` |
| Ordinary `struct` records with immutable `View`/`array` columns can still benefit from inferred SoA optimization without writing `structOfArrays` | `access-kinds.md` line 162 |

**Five calls I made.**

1. **`structOfArrays` denotes an explicit columnar record of immutable `View`/`array` handles (matching `type-definitions.md` line 314 and `access-kinds.md` lines 157–162).** This was the question of the set, and it is decided so. It makes the columnar representation explicit in source (`doc.TextOff.[i]`, `doc.TextLen.[i]`) with zero hidden type rewriting of `array<R>`, while letting authors require SoA layout and specify `alignment = CacheLine` or `Page`.
2. **`View.disjoint` is erased-contract-only (`CCS8485` in executable code).** Matches `access-kinds.md` line 155 ("an erased ghost intrinsic proving storage non-interference between two views without exposing raw addresses").
3. **Require at least two immutable column fields on `structOfArrays`,** matching `access-kinds.md` line 157 (`K >= 2` columns, non-`mutable`).
4. **One diagnostic with a name and no code,** for `structOfArrays` written on a non-record or a record whose fields are not immutable column handles.
5. **Exact single-slab arena fusion and `CCS8534` (`ArenaAlignmentInsufficient`) are left to the representation/memory-regions layer.**

**The alternatives, not chosen.**
- **AoS-to-SoA scalar record transformation:** `type Particle : structOfArrays = { X : float; Y : float }` writes scalar fields, and the compiler transparently stores `array<Particle>` / `View<Particle>` as separate `X` and `Y` column buffers.
- **Drop the explicit `structOfArrays` trait (Invariant 8):** keep `View.disjoint` and rely purely on inferred SoA for immutable `struct` records of `View`/`array` fields (using `struct(alignment = ...)` when alignment is needed).

**Left to later sets.**

- Type-attached `invariant` clauses on records and unions (e.g. `invariant (TextLen.Length = TextOff.Length && View.disjoint TextOff TextLen)`).
- `alignment = Natural | CacheLine | Page` and single-slab arena fusion (`CCS8534`), with memory regions and representation. *Settled 2026-12-16 by set 232 (platform-resolved `Natural`, `CacheLine`, and `Page`; no `Packed` modifier) and sets 167/223 (`CCS8534`, single-slab arena fusion).*

**Found in the chapters, not resolved.**

- **The chapters align with Option 1.** `type-definitions.md` line 314 writes `DocEntrySoA : structOfArrays(alignment = CacheLine), noCopy` with `View<SourceOffset>` fields, and `access-kinds.md` lines 155–162 define both `View.disjoint` and the two-tier SoA contract on immutable `struct` records of `View`/`array` columns.
- **Line 317 of `type-definitions.md` passes `View<SourceOffset>` directly to `View.disjoint`,** whereas `access-kinds.md` line 155 types `View.disjoint : ReadOnlyView<'A> -> ReadOnlyView<'B> -> bool` (which under set 145's explicit narrowing requires `View.asReadOnly`, unless `View.disjoint` accepts any view passing type).

:::add{key=term.type-trait.struct-of-arrays kind=term parent=term.type-trait after=term.type-trait.no-copy forms="structOfArrays trait"}
# structOfArrays trait
The [type trait][term.type-trait] `structOfArrays` (optionally with an alignment argument), written on a columnar [record definition][term.type.definition.record] whose fields are immutable [view][term.view] or [array][term.array] columns.
:::

:::add{key=diag.struct-of-arrays.invalid-shape kind=diagnostic parent=sec.types.definitions after=diag.no-copy.requires-struct code=CLEF3018}
# structOfArrays on a non-columnar type definition
The `structOfArrays` trait is written on a type definition that is not a record of two or more immutable view or array column fields.
:::

:::add{key=rule.struct-of-arrays.columnar-record kind=rule parent=sec.types.definitions keyword="SHALL NOT" binds=term.party.program
       subject=term.type-trait.struct-of-arrays raises=diag.struct-of-arrays.invalid-shape}
A program SHALL NOT write the [structOfArrays trait][term.type-trait.struct-of-arrays] on a [type definition][term.type.definition] unless it is a [record definition][term.type.definition.record] with at least two [fields][term.field], none of which is a [mutable field][term.mutable-storage.field], and each of which has a [view][term.view] or [array][term.array] type; such a record is held in place as with the [struct trait][term.type-trait.struct].
:::

:::add{key=rule.view.disjoint.supplied kind=rule parent=sec.expressions.arrays keyword=SHALL binds=term.party.implementation
       subject=term.view}
The implementation SHALL supply the erased predicate `View.disjoint`, which holds where two [views][term.view] share no overlapping storage.
:::

:::add{key=rule.view.disjoint.erased-only kind=rule parent=sec.expressions.arrays keyword="SHALL NOT" binds=term.party.program
       subject=term.view cond=term.context.executable raises=diag.CCS8485}
A program SHALL NOT call `View.disjoint` in an [executable context][term.context.executable]: it is permitted only in an [erased contract context][term.context.contract.erased].
:::
