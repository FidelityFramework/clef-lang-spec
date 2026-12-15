---
key: spine-0199
title: Spine 199: copy-and-update inference on an unknown record type
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-15:** copy-and-update `{ r with ... }` on an unknown record type infers the latest record definition in scope that defines all updated and accessed fields on `r`, uniform with sets 116 and 191 (`CCS8702`/`CCS8703` if none matches). The project owner's words: "1". The alternative considered was refusing copy-and-update until `r`'s record type is known from a type annotation or qualified field. Sets 116 and 191 are updated the same day. The other calls in this set are proposals in their wording.

Closes the remaining record-inference item left open by sets 116 and 191 (`0116-field-access-on-unknown-type.md` line 78; `0191-multi-field-record-inference.md` line 64). Set 51 defined copy-and-update expressions `{ r with dx = 1.0 }` when the type of `r` is already known, and sets 116 and 191 decided that bare field accesses on an unannotated parameter (`let f r = r.dx`, `let h r = (r.dx, r.name)`) infer the **latest record definition in scope** that defines all accessed fields on `r` (independent of access order, excluding `requireQualifiedAccess` records per set 138). That leaves the exact same inference case for copy-and-update on an unannotated value `r`: `let reset r = { r with dx = 0 }`. Should Clef infer the **latest record definition in scope that defines all updated (and accessed) fields on `r`** (uniform with sets 116 and 191, and matching F#), or **refuse copy-and-update on an unknown type** until `r`'s record type is fixed by an annotation `(r: Point)` or qualified field `{ r with Point.dx = 0 }`?

```
copy-and-update { r with f1 = e1; ... } where unification leaves r a type variable
├─ infer latest record definition in scope having all updated & accessed fields on r    (decided)
│  ├─ 0 records have a named field        refused: CCS8702 (set 51)
│  ├─ no single record has them all       refused: CCS8703 (set 51)
│  └─ 1 or more records have them all     the one written last (uniform with sets 116 & 191)
└─ or refuse copy-and-update on an unknown type (require '(r: B)' or '{ r with B.dx = 0 }') (not chosen)
```

Where each entry comes from: `inference-name-resolution.md`, "Field Label Resolution"; sets 51, 115, 116, 138, and 191.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What type has `r` in `let reset r = { r with dx = 0 }`, where nothing else fixes `r`? | The record definition written last among those in scope that define every field updated in `{ r with ... }` or accessed on `r` in the definition (excluding `requireQualifiedAccess` records) (decided) | `rule.copy-and-update.type-from-fields` |
| What if no record definition in scope defines one of the updated fields? | Refused (`CCS8702`) | `rule.copy-and-update.some-record` |
| What if no single record definition in scope defines all updated and accessed fields on `r` together? | Refused (`CCS8703`) | `rule.copy-and-update.one-record` |

**In a program.** Two records are in scope in order: `type A = { dx: float; name: string }` and `type B = { dx: int; size: int }`. I ran the F# column with `dotnet fsi --nologo --exec`.

| Written | Gives (Option 1: latest with all fields) | Gives (Option 2: refuse unknown `r`) | F# (ran) |
|---|---|---|---|
| `let f r = { r with name = "x" }` | `A -> A` (only `A` has `name`) | refused (`r` has unknown type) | `A -> A` |
| `let g r = { r with dx = 1 }` | `B -> B` (both have `dx`; `B` is latest) | refused | `B -> B` (with warning `FS0667`) |
| `let h r = { r with dx = r.dx + 1.0; name = "y" }` | `A -> A` (only `A` has both `dx` and `name`) | refused | refused (`B` picked early) |
| `let k (r: A) = { r with dx = 1.0 }` | `A -> A` (annotation fixes `A`) | `A -> A` | `A -> A` |
| `let q r = { r with A.dx = 1.0 }` | `A -> A` (qualified field, set 138) | `A -> A` | `A -> A` |
| `let bad r = { r with colour = 1 }` | refused (`CCS8702`) | refused (`CCS8702`) | refused |
| `let bad2 r = { r with name = "x"; size = 1 }` | refused (`CCS8703`) | refused (`CCS8703`) | refused |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Field accesses (`r.name`) and copy-and-update fields (`{ r with dx = ... }`) on the same unannotated value `r` combine into one order-independent field set before candidate lookup | `rule.copy-and-update.type-from-fields` and sets 115, 191 |
| A record with `requireQualifiedAccess` (set 138) is excluded from bare-field copy-and-update inference | set 138 (`rule.require-qualified-access.record-field`) |
| Reuses `CCS8702` and `CCS8703` (set 51) with zero new diagnostics | set 51 |

**Three calls I made.**

1. **Infer the latest record in scope defining all updated and accessed fields on `r` (Option 1), uniform with sets 51, 116, and 191.** This was the question of the set, and it is decided so. Every other bare record form — construction `{ dx = 1; size = 2 }`, single-field access `r.dx`, and multi-field access `(r.dx, r.name)` — already resolves to the latest matching record in scope; treating `{ r with dx = 1 }` identically keeps Clef's record inference completely uniform and order-independent.
2. **Combine fields accessed on `r` and fields updated in `{ r with ... }` into one field set** so `let h r = { r with dx = r.dx + 1.0; name = "y" }` infers `A` regardless of field order.
3. **Reuse `CCS8702` and `CCS8703` from set 51** rather than inventing copy-and-update-specific diagnostic codes.

**The alternative, not chosen.** Refuse copy-and-update `{ r with f1 = e1; ... }` whenever unification of the surrounding definition leaves `r` a type variable (requiring an explicit type annotation `(r: Point)` or a qualified field `{ r with Point.dx = 1 }`), because unlike full record construction `{ ... }`, copy-and-update lists only a subset of fields and could silently target an unintended newer record with overlapping field names.

**Left to later sets.**

- Copy-and-update inference on anonymous records `{| r with X = 1 |}` (which can add or overwrite fields and requires structural row/anonymous-record rules). *Settled 2026-12-15 by set 220 (refused if `r` remains unfixed after whole-definition unification and field-access inference; no row polymorphism).*

**Found in the chapters, not resolved.**

- **`inference-name-resolution.md`, "Field Label Resolution"** states *"A field projection or a partial copy-update shall not use the absence of other field definitions as evidence that those fields do not exist"* (consistent with collecting only the mentioned fields, rather than requiring exact field-set equality as in full record construction), while refusing multiple candidates with `CCS8704` (superseded for record construction and field access by sets 116 and 191).

:::add{key=rule.copy-and-update.type-from-fields kind=rule parent=sec.expressions.records keyword=SHALL binds=term.party.implementation
       subject=term.expression.record.copy-and-update outcome=term.type.definition.record}
Where [unification][term.unification] of a whole definition leaves a [type variable][term.type.static.variable] as the [static type][term.type.static] of `r` in a [copy-and-update expression][term.expression.record.copy-and-update] `{ r with f1 = e1; ... }`, the implementation SHALL make that type variable the [record type][term.type.definition.record] of the record definition written last among those in [scope][term.scope] that have every [field][term.field] updated in that expression or accessed on values of that type variable in the definition.
:::

:::add{key=rule.copy-and-update.some-record kind=rule parent=sec.expressions.records keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.record.copy-and-update raises=diag.CCS8702}
A program SHALL NOT write a [copy-and-update expression][term.expression.record.copy-and-update] `{ r with ... }`, where [unification][term.unification] of the whole definition leaves the type of `r` a [type variable][term.type.static.variable], naming a [field][term.field] that no [record definition][term.type.definition.record] in [scope][term.scope] has.
:::

:::add{key=rule.copy-and-update.one-record kind=rule parent=sec.expressions.records keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.record.copy-and-update raises=diag.CCS8703}
A program SHALL NOT write a [copy-and-update expression][term.expression.record.copy-and-update] `{ r with ... }` on a value whose [type variable][term.type.static.variable] is left by [unification][term.unification] of the whole definition where no one [record definition][term.type.definition.record] in [scope][term.scope] has together all [fields][term.field] updated in the expression and accessed on that type variable in the definition.
:::
