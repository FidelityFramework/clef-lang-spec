---
key: spine-0220
title: Spine 220: anonymous record copy-and-update inference on an unknown source
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-15:** Option 1 — when unifying the whole definition (including field-access inference) still leaves `r` in `{| r with ... |}` as an unfixed type variable, refuse at compile time (no row polymorphism; require a concrete record or anonymous-record type). The project owner's words: `"1"`. The alternative considered was generalizing `{| r with ... |}` via monomorphized row/structural polymorphism. Set 199 is updated the same day. The other calls in this set are proposals in their wording.

Closes the exact record-inference item left open by set 199 (`0199-copy-and-update-inference.md` line 65). Set 52 already decided (2026-12-13) that when the source `p` has a known record or anonymous-record type, an anonymous copy-and-update `{| p with Z = 3 |}` may add new fields and change the types of existing fields (`rule.anonymous-copy-and-update.is-anonymous-record-expression`, `rule.anonymous-copy-and-update.source-type`). Set 199 then settled nominal copy-and-update `{ r with dx = 0 }` when `r`'s type is unknown — inferring the latest nominal record in scope defining all updated and accessed fields on `r`.

Anonymous copy-and-update `{| r with Z = 3 |}` cannot follow set 199's nominal field-lookup rule, for two reasons:
1. A field named after `with` (like `Z`) may be a **new field being added**, so `Z` need not exist on `r`'s source type at all.
2. `r` itself may be an **anonymous record**, which has no type definition in scope to look up.

However, under Clef's order-independent Hindley-Milner inference (sets 115, 116, and 191), **other** clues in the same definition — such as a field access `r.name` in `let f r = {| r with Z = r.name |}` — can still fix `r` to a concrete record type (whereas F# checks left-to-right and rejects `let f r = {| r with Z = r.name |}` with `FS3245`). When unifying the whole definition (including field-access inference from sets 116 and 191) still leaves `r` as an unfixed type variable — as in `let addZ r = {| r with Z = 1 |}` — Clef refuses it at compile time, keeping Clef free of structural row-polymorphism types and requiring `r`'s concrete record or anonymous-record type to be determined by an annotation or field accesses in the definition.

```
anonymous copy-and-update {| r with f1 = e1; ... |}
├─ unification + sets 116/191 fix r to a record or anonymous record   accepted (set 52)
│  (includes order-independent 'let f r = {| r with Z = r.name |}', where r.name fixes r : A)
└─ unification + sets 116/191 still leave r a type variable           refused at compile time (decided 2026-12-15)
                                                                      (require concrete source type; no row polymorphism)
```

Where each entry comes from: sets 52, 115, 116, 191, and 199; verified against F# with `dotnet fsi --nologo --exec`.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| May updated fields in `{| r with Z = 1 |}` be used to guess a nominal record definition for an unknown `r`? | No: because anonymous copy-and-update can add new fields, its updated fields do not constrain `r`'s source type; only unification and field accesses/nominal updates on `r` (sets 115, 116, 191, 199) determine `r` | `rule.anonymous-copy-and-update.updated-fields-do-not-infer-source` |
| What if unifying the whole definition (and resolving field accesses on `r`) still leaves `r` a type variable? | Refused at compile time (`diag.anonymous-copy-and-update.unknown-source`): the source of `{| r with ... |}` must resolve to a concrete record or anonymous-record type (decided 2026-12-15) | `rule.anonymous-copy-and-update.known-source` |

**In a program.** Two records are in scope in order: `type A = { dx: float; name: string }` and `type B = { dx: int; size: int }`. I ran the F# column with `dotnet fsi --nologo --exec`.

| Written | Clef | F# (ran) |
|---|---|---|
| `let f1 (p: A) = {\| p with Z = 3 \|}` | `A -> {\| dx: float; name: string; Z: int \|}` | accepted |
| `let f2 (p: {\| X: int \|}) = {\| p with Y = "hi" \|}` | `{\| X: int \|} -> {\| X: int; Y: string \|}` | accepted |
| `let f3 r = {\| r with Z = r.name \|}` | `A -> {\| dx: float; name: string; Z: string \|}` (order-independent: `r.name` fixes `r : A`) | refused (`FS3245`: left-to-right) |
| `let f3b r = let _ = r.name in {\| r with Z = 1 \|}` | `A -> {\| dx: float; name: string; Z: int \|}` | accepted |
| `let f4 r = {\| r with Z = 1 \|}` | refused (`diag.anonymous-copy-and-update.unknown-source`) | refused (`FS3245`) |
| `let f5 r = {\| r with dx = 1 \|}` | refused (`dx` does not infer `B` because `{\| ... \|}` can add/retype fields) | refused (`FS3245`) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `let f3 r = {\| r with Z = r.name \|}` is accepted cleanly because Clef unifies the whole definition (set 115) and resolves `r.name` to `A` (set 116) before checking `{\| r with ... \|}` | sets 115, 116, and `rule.anonymous-copy-and-update.known-source` |
| Clef's static type language stays free of row variables and structural subtyping constraints | set 52 call 1 ("two anonymous records are the same type iff they have the exact same fields") |
| Re-validates `rule.anonymous-copy-and-update.source-type` (set 52) when `r` resolves to a non-record type like `int` (`CCS8003`) | set 52 |

**Three calls I made.**

1. **Refuse `{| r with ... |}` when whole-definition unification and field-access inference still leave `r` a type variable (no row polymorphism).** Confirmed 2026-12-15. Introducing row-polymorphic record extension would add a brand-new kind of constraint and type-variable sort to Clef's type system, signatures (`0162`), and proof checker, even though anonymous records are explicitly non-subtyped in set 52 (`0052-anonymous-records.md` line 74). Meanwhile, Clef's order-independent inference still improves on F# by accepting `let f r = {| r with Z = r.name |}`.
2. **Explicitly prohibit using the updated field names of `{| r with ... |}` as nominal record-lookup clues** (`rule.anonymous-copy-and-update.updated-fields-do-not-infer-source`), because `let f5 r = {| r with dx = 1 |}` could equally be adding `dx` to a record that never had `dx` (matching F#'s `FS3245` on `f5`).
3. **Enter one dedicated diagnostic (`diag.anonymous-copy-and-update.unknown-source`)** separate from `CCS8003` (which fires in set 52 when `r` IS known to be a non-record like `int`), so the error tells the programmer directly to annotate `r`'s record or anonymous-record type.

**The alternative, not chosen.** Allow `let addZ r = {| r with Z = 1 |}` to generalize over a monomorphized record-extension constraint (since Clef monomorphizes every generic function at compile time, set 153), instantiating a concrete anonymous record type at each call site `addZ p` where `p` has a known record or anonymous-record type.

**Left to later sets.**

- None; diagnostic code assigned by the persistent diagnostic registry (`sync-diagnostics.ps1`).

**Found in the chapters, not resolved.**

- **`type-representation-architecture.md` §3.2** is the only chapter mentioning anonymous records (`TAnon`) and defines neither copy-and-update inference nor row polymorphism.

:::add{key=diag.anonymous-copy-and-update.unknown-source kind=diagnostic parent=sec.expressions.records code=CLEF4060}
# anonymous copy-and-update source type unknown
Unification of a definition leaves the source expression of an anonymous copy-and-update expression as an unfixed type variable rather than a concrete record or anonymous record type.
:::

:::add{key=rule.anonymous-copy-and-update.updated-fields-do-not-infer-source kind=rule parent=sec.expressions.records keyword="SHALL NOT" binds=term.party.implementation
       subject=term.expression.anonymous-record.copy-and-update}
The implementation SHALL NOT use the [field][term.field] names written after `with` in an [anonymous copy-and-update expression][term.expression.anonymous-record.copy-and-update] `{| r with f1 = e1; ... |}` to infer a [record type][term.type.definition.record] for `r`.
:::

:::add{key=rule.anonymous-copy-and-update.known-source kind=rule parent=sec.expressions.records keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.anonymous-record.copy-and-update raises=diag.anonymous-copy-and-update.unknown-source}
A program SHALL NOT write an [anonymous copy-and-update expression][term.expression.anonymous-record.copy-and-update] `{| r with ... |}` where [unification][term.unification] of the whole definition (including resolution of field accesses and nominal updates on `r`) still leaves the [static type][term.type.static] of `r` as an unfixed [type variable][term.type.static.variable].
:::
