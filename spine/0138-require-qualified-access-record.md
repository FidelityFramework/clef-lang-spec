---
key: spine-0138
title: Spine 138: qualified field names and requireQualifiedAccess on a record
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** on a record with `requireQualifiedAccess`, bare field names alone never select the record, and once the record type is already known (from an annotation, a typed value, or one qualified field `Point.X`), the remaining field labels may be written bare. The project owner's words: "1". The alternative considered was requiring `Point.X` on every field label in every record expression and pattern. The other calls in this set are proposals in their wording.

The hundred-and-ninth set of the expression layer. Set 74 entered `requireQualifiedAccess` for unions only, and left records because no set had entered a field written with its type before it (`Point.X`). Set 51 and Set 116 also left qualified field names in record expressions and patterns. With Set 116 picking the latest record definition that has the named fields, `requireQualifiedAccess` on a record is how a program keeps a record's field names from shadowing an earlier record's fields.

```
type Point : requireQualifiedAccess = { X: int; Y: int }
├─ qualified field name           { Point.X = 1; Y = 2 }            selects Point; works on any record
├─ bare names, type unknown       { X = 1; Y = 2 }   let f r = r.X  does not select Point (cannot shadow earlier records)
└─ bare names, type already Point
   ├─ accepted: let p : Point = { X = 1; Y = 2 }, { Point.X = 1; Y = 2 }, { p with X = 3 }, p.X, match p with | { X = x } -> x   (decided)
   └─ or refused in record expressions and patterns: every field label must be written Point.X                                   (not chosen)
```

Where each entry comes from: `type-definitions.md`, "Type Traits" and "Record Type Definitions"; `inference-name-resolution.md`, "Field Label Resolution"; sets 51, 74 and 116.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| May a field in a record expression or pattern be written with its record type before it, `T.X`? | Yes, and it selects the record type made of `T` | `rule.record.qualified-field` |
| Does `requireQualifiedAccess` stop a record from being selected by bare field names alone? | Yes: `{ X = 1; Y = 2 }` and `let f r = r.X` do not select `Point` | `rule.require-qualified-access.record-not-inferred` |
| Once the type `Point` is already known (by annotation, `Point.X`, or `p.X`), may the remaining field names be written bare? | Yes (decided) | `rule.record.qualified-field`, `rule.require-qualified-access.record-not-inferred` |

**In a program.** The definitions are `type Old = { X: int; Y: int }` and then `type Point : requireQualifiedAccess = { X: int; Y: int }`. I ran the F# column on `Point` alone.

| Written | Gives | F# (on `Point` alone) |
|---|---|---|
| `{ X = 1; Y = 2 }` | `Old`: `Point` does not shadow `Old` (with no `Old`, refused `CCS8702`) | refused: `FS0039`, `X` is not defined |
| `let f r = r.X` | `Old -> int`: `Point` is not selected from bare `X` | not run |
| `let p1 = { Point.X = 1; Point.Y = 2 }` | `Point` | accepted |
| `let p2 = { Point.X = 1; Y = 2 }` | `Point`: `Point.X` fixes the record type as `Point` | refused: `FS0039`, `Y` is not defined |
| `let p3 : Point = { X = 1; Y = 2 }` | `Point`: the required type is already `Point` | accepted |
| `let p4 = { p1 with X = 3 }` | `Point`: `p1` is already `Point` | not run |
| `let g (p: Point) = p.X` | `Point -> int` | accepted |
| `let h (p: Point) = match p with \| { X = x } -> x` | `Point -> int` | accepted |
| `let h2 p = match p with \| { Point.X = x } -> x` | `Point -> int`: `Point.X` selects `Point` | accepted |
| `{ Old.X = 1; Y = 2 }` | `Old`: qualified fields work on any record, not only those with the trait | accepted |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `type Point : requireQualifiedAccess = { X: int; Y: int }` never breaks existing bare `{ X = 1; Y = 2 }` or `r.X` on an earlier record | `rule.require-qualified-access.record-not-inferred` |
| `{ Point.X = 1; Old.Y = 2 }` is refused | `rule.record.qualified-field` requires the expression to be both `Point` and `Old` (`CCS8003`) |
| `Point.X` on a field that `Point` does not have is refused | set 51, `rule.record-expression.field-exists` / `rule.pattern.record.type` |
| A record without the trait can still be disambiguated with `{ Old.X = 1; Y = 2 }` | `rule.record.qualified-field` applies to every record definition |

**Four calls I made.**

1. **Once the record type is known, bare field names are accepted.** This was the question of the set, and it is decided so. It matches F# on `let p : Point = { X = 1; Y = 2 }`, `p.X`, and `match p with | { X = x } -> x`, and goes one step cleaner by also accepting `{ Point.X = 1; Y = 2 }` once `Point.X` has fixed the type as `Point` (where F# unexpectedly refuses `Y`).
2. **Qualified field names (`T.X`) work on any record, with or without the trait.** That settles set 51's open item and gives a lightweight way to disambiguate when two records share field names (set 116).
3. **No new term and no new diagnostic.** `term.type-trait.require-qualified-access` is already in set 74; if no other record matches bare `{ X = 1; Y = 2 }`, set 51's `CCS8702` fires.
4. **Refusing bare field labels everywhere in a record expression or pattern** is the strict alternative if `requireQualifiedAccess` on a record should mirror unions (`Point.X` required on every field label in `{ ... }`, even when the type is annotated).

**The alternative.** Require every field label of a `requireQualifiedAccess` record to be written `Point.X` in every record expression and record pattern, even when the type is known from an annotation or another field (`let p : Point = { X = 1; Y = 2 }`, `{ Point.X = 1; Y = 2 }`, and `{ p with X = 3 }` are all refused; only `p.X` stays bare).

**Left to later sets.**

- `requireQualifiedAccess` on a module, with modules.
- A field qualified by a module name (`M.Point.X`), with qualified names and modules.

**Found in the chapters, not resolved.**

- **The chapter's table and prose disagree slightly on strictness.** `type-definitions.md` line 305 says: "Field labels or union cases must be qualified with the type name." Line 453 says field labels are omitted from the "current name resolution environment unless the record type carries the `requireQualifiedAccess`", which is the F# rule where known-type contexts still resolve bare labels.

:::add{key=rule.record.qualified-field kind=rule parent=sec.expressions.records keyword=SHALL binds=term.party.implementation
       subject=term.field outcome=term.type.definition.record}
Where a [record expression][term.expression.record] or a [record pattern][term.pattern.record] writes a [field][term.field] with the name of a [record definition][term.type.definition.record] before it, as `T.X`, the implementation SHALL take that expression or pattern to be of a [record type][term.type.definition.record] made of `T`.
:::

:::add{key=rule.require-qualified-access.record-not-inferred kind=rule parent=sec.expressions.records keyword="SHALL NOT" binds=term.party.implementation
       subject=term.type-trait.require-qualified-access}
The implementation SHALL NOT select a [record definition][term.type.definition.record] that has the [requireQualifiedAccess trait][term.type-trait.require-qualified-access] from bare [field][term.field] names alone, in a [record expression][term.expression.record], a [record pattern][term.pattern.record], or a [field access][term.expression.field-access] on a type not yet known, where neither a required type nor a qualified field `T.X` names that definition.
:::

:::relate{from=rule.require-qualified-access.record-not-inferred kind=exception_to to=rule.record-expression.type}
:::

:::relate{from=rule.require-qualified-access.record-not-inferred kind=exception_to to=rule.field-access.type-from-fields}
:::
