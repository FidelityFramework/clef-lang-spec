---
key: spine-0159
title: Spine 159: type-attached invariants on records and unions
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** type-attached `invariant` clauses are permitted on records with `mutable` fields too, re-discharging the invariant once after the last field assignment in a consecutive sequence of field assignments to that record (so `x.Lo <- 20; x.Hi <- 30` is accepted without failing between the two assignments, and the invariant is not assumed while the update sequence is open). The project owner's words: "2 - redischarge, but only after the last field update for that particular record if it is in a sequence of record updates for that record. This means `let x = { Lo = 5; Hi = 10 }; x.Lo <- 20; x.Hi <- 30` is fine". The set was drafted refusing mutable fields (`CCS8489`) and rewritten the same day. The other calls in this set are proposals in their wording.

The hundred-and-thirtieth set of the expression layer. Set 12 entered `kw.invariant` and `term.position.type-declaration`, and Set 41 entered `invariant` on loops. In `erasable-contracts.md` §1 and §2 item 9, nominal record and union definitions may also carry trailing `invariant` clauses (`invariant fun pat -> P`, or bare-field shorthand `invariant (P)` on records), erased completely at run time: every construction site must prove the invariant, and every use/elimination site assumes it as a premise. By decision, records with `mutable` fields may also carry a type-attached invariant, re-discharged once after the last field assignment in each consecutive sequence of updates to that record.

```
type-attached invariant       type NonZero = { N : int } invariant (N <> 0)
                              type Range = { mutable Lo : int; mutable Hi : int } invariant (Lo <= Hi)
                              type Pos = Pos of int invariant fun (Pos n) -> n > 0
├─ allowed on                 record definitions (immutable or mutable fields) and union definitions
├─ refused on                 enumerations, type abbreviations, refutable patterns (CCS8484 / CCS8489)
├─ erased at run time         zero runtime check, zero stored fields
├─ construction obligation    every record literal, copy-and-update, and union constructor must prove P (required proof)
├─ elimination premise        every read/match of a value of type T assumes P holds (outside an open update sequence)
└─ record with mutable fields
   ├─ permitted: re-discharged once after the last field update in a consecutive update sequence (decided)
   └─ or refused (CCS8489): deeply immutable records/unions only                                 (not chosen)
```

Where each entry comes from: the decision; `erasable-contracts.md` §1 and §2 item 9; sets 9, 11, 12, 13, 28, 31, 33, 51, 53, and 55.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Where may a type-attached `invariant` clause appear? | On a record definition or union definition (`invariant fun pat -> P`, or `invariant (P)` on records where fields are in scope) | `rule.invariant.in-type-declaration` (set 12), `rule.invariant.type.form` |
| What is required of its pattern and body? | `pat` must be irrefutable (`CCS8484`), and `P` must be a pure, total `bool` expression in an erased contract context | `rule.invariant.type.irrefutable-and-bool` |
| Which type definitions are refused from carrying a type invariant? | Enumerations and type abbreviations (`CCS8489`) | `rule.invariant.type.nominal-only` |
| When must the invariant be proved? | At every construction site of `T`, and once after the last field assignment in any consecutive sequence of field assignments to a mutable record of `T` (required proof) | `rule.invariant.type.obligation-construct`, `rule.invariant.type.obligation-update-sequence`, `rule.invariant.type.required` |
| What is known when using a value of `T`? | That `P` holds for that value at every use/elimination site outside an open update sequence on that record | `rule.invariant.type.premise-eliminate` |

**In a program.**

```clef
type NonZero : struct = { N : int } invariant (N <> 0)
let invDiv (a: int) (d: NonZero) : int = a / d.N

type Range = { mutable Lo : int; mutable Hi : int } invariant (Lo <= Hi)
```

| Written | Gives |
|---|---|
| `let d : NonZero = { N = 5 } in invDiv 10 d` | `2`: `{ N = 5 }` proves `5 <> 0`; `invDiv` assumes `d.N <> 0` so division is proved safe |
| `let bad : NonZero = { N = 0 }` | refused: obligation `0 <> 0` refuted |
| `let x = { Lo = 5; Hi = 10 } in x.Lo <- 20; x.Hi <- 30` | accepted (decided): consecutive field updates on `x`; `Lo <= Hi` (`20 <= 30`) is discharged once after `x.Hi <- 30` |
| `let x = { Lo = 5; Hi = 10 } in x.Lo <- 20; useRange x; x.Hi <- 30` | refused: `useRange x` closes the sequence after `x.Lo <- 20`, where `20 <= 10` is refuted |
| `let x = { Lo = 5; Hi = 10 } in x.Lo <- 20; x.Hi <- 15` | refused: `20 <= 15` is refuted at the end of the sequence |
| `type Pos = Pos of int invariant fun (Pos n) -> n > 0` | accepted: `Pos 3` accepted, `Pos 0` refused |
| `type Bad = A of int \| B of int invariant fun (A n) -> n > 0` | refused (`CCS8484`): refutable pattern `A n` |
| `type BadEnum = A = 0 \| B = 1 invariant fun x -> x = A` | refused (`CCS8489`): enumerations cannot carry a type invariant |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| A type invariant costs zero bytes and zero instructions at run time | `kw.invariant` sits in an erased contract context (set 11) |
| Functions taking `d : NonZero` need not repeat `require (d.N <> 0)` on every parameter | `rule.invariant.type.premise-eliminate` |
| Calling `x` or passing `x` to another function between `x.Lo <- 20` and `x.Hi <- 30` ends the consecutive update sequence, forcing `Lo <= Hi` to be discharged before `x` is observed | `rule.invariant.type.obligation-update-sequence` and `rule.invariant.type.premise-eliminate` |
| Coupled mutable fields (`Lo <= Hi`) can be updated in place without awkward workarounds, while preserving soundness at every observation boundary | `rule.invariant.type.obligation-update-sequence` |

**Five calls I made.**

1. **Allow type invariants on records with `mutable` fields, re-discharging once at the end of each consecutive sequence of field assignments to that record.** Decided directly by the project owner.
2. **Do not assume the type invariant as a premise while a consecutive update sequence on that record is still open,** and close the sequence before any other expression reads or passes that record, keeping elimination premises sound.
3. **Enforce construction and update-sequence discharge as a required proof,** matching `erasable-contracts.md` §2 item 9 (`CCS8482`/`CCS8483`).
4. **Support both `invariant fun pat -> P` (for records and unions) and bare-field record shorthand `invariant (P)`,** matching `erasable-contracts.md` §2 item 9.
5. **Add `CCS8489` from `erasable-contracts.md` (for enumerations and type abbreviations) and reuse `CCS8484` (set 12)** for refutable patterns.

**The alternative, not chosen.** Refuse type-attached invariants on any record with `mutable` fields (`CCS8489`, as in `erasable-contracts.md` §2 item 9).

**Left to later sets.**

- Aliasing interaction when a shared non-`struct` mutable record with an invariant is updated while another reference exists (regions / fractional permissions).
- Banning element reads (`v.[i]`) while allowing header metadata (`.Length`, `View.disjoint`) on immutable `View`/`array` fields inside a type invariant (`erasable-contracts.md` §2 item 9).
- First-class unapplied union constructors on a union carrying an invariant (`CCS8485`).

**Found in the chapters, not resolved.**

- **The chapter differs from the decision on mutable fields.** `erasable-contracts.md` §2 item 9 rejects `mutable` fields on types carrying `invariant` with `CCS8489`. By the decision, mutable fields are permitted with consecutive-update-sequence re-discharge.
- **The chapter agrees on syntax and other exclusions:** `invariant fun <irrefPat> -> <bool-expr>` or `invariant (<bool-expr>)`, refutable patterns `CCS8484`, enumerations and type abbreviations `CCS8489`.

:::add{key=diag.CCS8489 kind=diagnostic parent=ch.erasable-contracts after=diag.CCS8486 code=CLEF5006}
# CCS8489
A type-attached invariant is written on a type definition that does not admit one (such as an enumeration or a type abbreviation).
:::

:::add{key=rule.invariant.type.form kind=rule parent=kw.invariant keyword=SHALL binds=term.party.implementation
       subject=kw.invariant outcome=term.position.type-declaration}
In a [type-declaration position][term.position.type-declaration] on a [record definition][term.type.definition.record] or [union definition][term.type.definition.union], the implementation SHALL accept an `invariant` clause written `invariant fun pat -> P`, and on a record definition also the shorthand `invariant (P)` with the record's fields in scope.
:::

:::add{key=rule.invariant.type.irrefutable-and-bool kind=rule parent=kw.invariant keyword="SHALL NOT" binds=term.party.program
       subject=kw.invariant raises=diag.CCS8484}
A program SHALL NOT write a type-attached `invariant` clause whose pattern can fail to match or whose predicate does not have the [Boolean type][term.type.static.boolean].
:::

:::add{key=rule.invariant.type.nominal-only kind=rule parent=kw.invariant keyword="SHALL NOT" binds=term.party.program
       subject=kw.invariant raises=diag.CCS8489}
A program SHALL NOT write a type-attached `invariant` clause on an [enumeration][term.type.definition.enumeration] or a [type abbreviation][term.type.definition.abbreviation].
:::

:::add{key=rule.invariant.type.obligation-construct kind=rule parent=kw.invariant keyword=SHALL binds=term.party.implementation
       subject=kw.invariant outcome=term.obligation}
At every construction of a value of a [type definition][term.type.definition] carrying a type-attached `invariant` clause (by record expression, copy-and-update, or union constructor), the implementation SHALL take the [obligation][term.obligation] that the invariant predicate is `true` for the constructed [value][term.value].
:::

:::add{key=rule.invariant.type.obligation-update-sequence kind=rule parent=kw.invariant keyword=SHALL binds=term.party.implementation
       subject=kw.invariant outcome=term.obligation}
Where one or more consecutive [assignments][term.expression.assignment] update [mutable fields][term.mutable-storage.field] of a single record whose [record definition][term.type.definition.record] carries a type-attached `invariant` clause, the implementation SHALL take the [obligation][term.obligation] that the invariant predicate is `true` immediately after the last assignment in that consecutive sequence, before any intervening expression observes or passes that record.
:::

:::add{key=rule.invariant.type.required kind=rule parent=kw.invariant keyword=SHALL binds=term.party.implementation
       subject=kw.invariant outcome=term.enforcement.static.required}
The implementation SHALL enforce every construction and update-sequence [obligation][term.obligation] of a type-attached `invariant` clause as a [required proof][term.enforcement.static.required].
:::

:::add{key=rule.invariant.type.premise-eliminate kind=rule parent=kw.invariant keyword=SHALL binds=term.party.implementation
       subject=kw.invariant outcome=term.premise}
For every [value][term.value] of a [type definition][term.type.definition] carrying a type-attached `invariant` clause outside an open consecutive field-update sequence on that record, the implementation SHALL record as a [premise][term.premise] that the invariant predicate is `true` for that value.
:::
