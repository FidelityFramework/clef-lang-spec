---
key: spine-0191
title: Spine 191: multi-field record inference on an unknown type
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** multi-field record inference on an unknown type selects the latest record definition in scope that defines all accessed fields, independent of access order (confirming set 116). The project owner's words: "1". The alternative considered was refusing multi-field ambiguity with `CCS8704`. Set 116 is updated the same day. The other calls in this set are proposals in their wording.

Closes the unconfirmed side-call left in set 116 (`0116-field-access-on-unknown-type.md`, line 14). On 2026-12-13, set 116 decided that for a single field access on an unannotated parameter (`let f r = r.dx`), Clef resolves `r` to the **latest record definition in scope** that has `dx`, and resolved record expressions `{ dx = 1.0; size = 2 }` the same way (removing `CCS8704` from set 51). Set 116 then made an unconfirmed call for the multi-field case (`let h r = (r.dx, r.name)` where `A` has `dx, name` and later `B` has `dx, size`, or where both `A` and `B` share both `dx` and `name`): taking the **latest record in scope that has all accessed fields**, independent of the order in which the accesses are written (unlike F#, which commits to the latest record having the *first* field and fails on the second). This set confirms that order-independent multi-field rule or switches multi-field ambiguity back to an explicit refusal.

```
unannotated parameter r with multiple field accesses (e.g. r.dx and r.name)
├─ 0 records in scope have all accessed fields             refused: CCS8703 (set 116)
├─ exactly 1 record in scope has all accessed fields (A)   inferred as A, independent of field order
│  (even when a later record B also has dx, unlike F#)
└─ 2 or more records in scope have all accessed fields
   ├─ infer the latest record in scope that has all accessed fields                   (decided)
   │  (confirms set 116; matches single-field 'let f r = r.dx' and '{ dx = ... }')
   └─ or refuse as ambiguous (CCS8704): require '(r: Point)' or qualified 'Point.dx'  (not chosen)
```

Where each entry comes from: `inference-name-resolution.md`, "Field Label Resolution"; sets 51, 115, 116, and 138.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| When a definition accesses multiple fields on an unannotated value `r`, how are candidate records filtered? | Every accessed field on `r` in the definition is collected before lookup, independent of written order; only records defining all of them are candidates | `rule.field-access.multi-field-order-independent` |
| When more than one record in scope defines all accessed fields on `r`, which one is chosen? | The one written last in scope (confirming set 116 and matching single-field access and record construction) (decided) | `rule.field-access.multi-field-order-independent` |

**In a program.** Three records are in scope in order: `type A = { dx: float; name: string }`, `type B = { dx: int; size: int }`, `type C = { dx: int; size: int; tag: string }`.

| Written | Gives (Option 1: latest with all fields) | Gives (Option 2: refuse multi-field ambiguity) | F# |
|---|---|---|---|
| `let h r = (r.dx, r.name)` | `A -> float * string` (only `A` has both) | `A -> float * string` (unique match) | refused (`B` picked at `r.dx`, no `name`) |
| `let h2 r = (r.name, r.dx)` | `A -> string * float` (same record, order-independent) | `A -> string * float` (same record) | `A -> string * float` |
| `let p r = (r.dx, r.size)` | `C -> int * int` (`B` and `C` both have `dx, size`; `C` is latest) | refused (`CCS8704`: ambiguous between `B` and `C`) | `C -> int * int` (with warning) |
| `let p (r: B) = (r.dx, r.size)` | `B -> int * int` | `B -> int * int` | `B -> int * int` |
| `let q r = (r.B.dx, r.size)` | `B -> int * int` (qualified field, set 138) | `B -> int * int` (qualified field, set 138) | `B -> int * int` |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Swapping `(r.dx, r.name)` and `(r.name, r.dx)` always infers the same record type | `rule.field-access.multi-field-order-independent` and set 115 |
| A record with `requireQualifiedAccess` (set 138) is never a candidate for bare-field inference | set 138 (`rule.require-qualified-access.record-field`) |
| Single-field `let f r = r.dx` and record construction `{ dx = 1; size = 2 }` already take the latest matching record in scope | set 116 (decided 2026-12-13) |

**Three calls I made.**

1. **Confirm set 116's rule: take the latest record in scope that defines all accessed fields, independent of access order.** This was the question of the set, and it is decided so. It stays consistent with set 115 (order independence), set 116's decided single-field rule (`"The latest"`), and set 116's decided record-construction rule (`"Yes, the latest too"`), while eliminating F#'s notorious order-dependent error on `(r.dx, r.name)`.
2. **Keep field-name-only filtering (not field types).** Consistent with set 116 call 2, `let n r = r.dx + 1.5` does not use the type of `+ 1.5` to reject `B` in favor of `A`.
3. **Do not reintroduce `CCS8704` unless Option 2 is chosen.** Under Option 1, set 116's `rule.field-access.type-from-fields` stands confirmed with zero new diagnostics.

**The alternative, not chosen.** Refuse as ambiguous (`CCS8704`, matching `inference-name-resolution.md`) whenever two or more records in scope define all fields accessed on an unannotated parameter `r` (while still resolving uniquely to `A` in `let h r = (r.dx, r.name)` where only `A` has both fields). A programmer would then disambiguate `let p r = (r.dx, r.size)` with `(r: B)` or a qualified field `r.B.dx` (set 138), preventing a newly added record `C` from silently changing `p`'s inferred type.

**Left to later sets.**

- Copy-and-update `{ r with dx = 1.0 }` when the type of `r` is unknown (left from set 116). *Settled 2026-12-15 by set 199: infers the latest record in scope defining all updated and accessed fields.*

**Found in the chapters, not resolved.**

- **`inference-name-resolution.md`, "Field Label Resolution" step 2** refuses any ambiguous candidate set with `CCS8704` (already noted in set 116), whereas set 116 decided `"The latest"` for single-field access and record expressions.

:::add{key=rule.field-access.multi-field-order-independent kind=rule parent=sec.expressions.records keyword=SHALL binds=term.party.implementation
       subject=term.expression.field-access outcome=term.type.definition.record}
Where a definition accesses two or more [fields][term.field] on values of one [type variable][term.type.static.variable] left by [unification][term.unification] of the whole definition, the implementation SHALL select the [record definition][term.type.definition.record] written last among those in [scope][term.scope] that define all of those fields together, regardless of the order in which the [field accesses][term.expression.field-access] are written.
:::
