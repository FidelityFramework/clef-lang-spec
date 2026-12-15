---
key: spine-0116
title: Spine 116: a field access on a type not yet known
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** in `let f r = r.dx`, where nothing else says what `r` is, `r` is of the latest record definition that has the field. The project owner's words: "The latest". The set was drafted with "the one record definition, or refused" and was rewritten the same day. The alternatives considered were that one, and "always refused".

**Confirmed 2026-12-14 with set 191, by decision:** where a definition accesses more than one field on `r`, it is the latest record definition in scope that has all of them, independent of access order. The project owner's words: "1". F# takes the latest that has the first field written, and that depends on order, which set 115 decided against. The other calls in this set are proposals in their wording.

The eighty-seventh set of the expression layer, and the seventh on inference. Set 115 left the lookup by name: in `let f r = r.dx`, unification leaves the type of `r` a type variable, and only the name `dx` says anything about it. Set 51 gave the type of `e.f` "in the static type of `e`", and left this case for inference.

```
e.f, where unification of the whole definition leaves the type of e a type variable
├─ some record definition in scope has every field accessed on it
│  ├─ one has                              that record type
│  └─ more than one has                    the one written last                        (decided)
├─ none has them all                       refused: CCS8703
└─ a field that no record definition has   refused: CCS8702

a record expression { dx = 1.0; size = 2 } where more than one fits: the one written last too     (set 51, changed)
```

Where each entry comes from: the decision; `inference-name-resolution.md`, "Field Label Resolution"; sets 51 and 115.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What type has `r` in `let f r = r.dx`, where nothing else says? | The record definition in scope that has every field accessed on `r`; of more than one, the one written last (decided) | `rule.field-access.type-from-fields` |
| And where none has them all? | Refused | `rule.field-access.one-record` |
| And a field that no record definition has? | Refused | `rule.field-access.some-record` |
| What is looked at? | The names of the fields. Not their types, and not uses after the definition | `rule.field-access.type-from-fields` |

**In a program.** Two record definitions are in scope: `A`, with the fields `dx: float` and `name: string`, and then `B`, with the fields `dx: int` and `size: int`.

| Written | Gives | F#, which I ran |
|---|---|---|
| `let g r = r.name` | `A -> string`: only `A` has `name` | the same |
| `let f r = r.dx` | `B -> int`: both have `dx`, and `B` is written last | the same |
| `let h r = (r.dx, r.name)` | `A -> float * string`: only `A` has both. This is my reading | refused: it takes `B` at `r.dx`, with a warning, and then `B` has no `name` |
| `let k r = (r.dx, r.size, r.name)` | refused: no one record has all three | refused |
| `let m r = r.colour` | refused: no record has `colour` | refused |
| `let f (r: A) = r.dx` | `A -> float`: the annotation says | the same |
| `let n r = r.dx + 1.5` | refused: `r` is a `B`, its `dx` is an integer, and an integer is not added to a real. That `A` would fit is not looked at | not run |
| `let f r = r.dx in f a`, where `a` is an `A` | refused: `f` is `B -> int`. A use after the definition does not say which | not run |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| The order of two record definitions counts | "the one written last" |
| A record definition added between another and a function can change the type of that function | the same. Uses of the function with the first record are then refused as a mismatch |
| Nothing is said to the program when a later record is taken over an earlier one | the spine has refusals and no warnings. F# gives a warning in one case |
| A program that means the earlier record writes its type: `(r: A)` | set 42, an annotated pattern |
| An anonymous record is never found from a field name | it has no definition |

**Five calls I made.**

1. **The latest that has all the fields accessed,** and not the latest that has the first one written. This is the reading flagged above.
2. **Names only.** In `let n r = r.dx + 1.5` only `A` would fit the addition. Looking at that would make the record found depend on everything else in the definition.
3. **When it is done.** After unification of the whole definition, and before generalization. So it does not depend on the order within the definition (set 115), and a use after the definition does not count, as in set 111.
4. **"Written last" is among the definitions in scope where the field access is written.** A record defined after the function is not in scope there.
5. **No warning.** F# warns in the one case where it then fails. The spine has no rule that only warns.

**Set 51 is changed.** A record expression where more than one record definition fits was refused there (`CCS8704`), as the chapter says. **Decided 2026-12-13:** it takes the latest too. The project owner's words: "Yes, the latest too". The rule and the diagnostic are removed from set 51, so `CCS8704` is no longer in the spine.

**Left to later sets.**

- A record expression where more than one record definition fits: refused, or the latest. *Settled 2026-12-13: the latest.*
- A member written after a dot, which the spine has not entered.
- A field of a record in another module, with qualified names.
- A copy-and-update expression `{ r with dx = 1.0 }` where the type of `r` is not known. *Settled 2026-12-15 by set 199: infers the latest record in scope defining all updated and accessed fields.*

**Found in the chapters, not resolved.**

- **The chapter refuses where the decision takes the latest.** `inference-name-resolution.md`, "Field Label Resolution", step 2: where more than one candidate remains, "Error CCS8704: 'Ambiguous record type. Could be: {types}. Use type annotation to disambiguate.'" The section is marked a "Clef Extension".
- **The steps are written for a record expression, and mention a field access once:** "A field projection or a partial copy-update shall not use the absence of other field definitions as evidence that those fields do not exist." The first draft of this set said no step mentions `e.f`; that was wrong.
- **The inherited tables are in order.** The same chapter, line 394: the map of names "is used throughout the processing of expressions and types in a left-to-right order".
- **F# guesses, and says so in a warning.** On `let h r = (r.dx, r.name)` it printed: "Multiple type matches were found … The type 'B' was used. Due to the overlapping field names".

:::add{key=rule.field-access.type-from-fields kind=rule parent=sec.expressions.records keyword=SHALL binds=term.party.implementation
       subject=term.expression.field-access outcome=term.type.definition.record}
Where [unification][term.unification] of a whole definition leaves a [type variable][term.type.static.variable] as the [static type][term.type.static] of `e` in a [field access][term.expression.field-access] `e.f`, the implementation SHALL make that type variable a [record type][term.type.definition.record] made of the [record definition][term.type.definition.record] that is written last among those in [scope][term.scope] that have every [field][term.field] that the definition accesses on a value of that type variable.
:::

:::add{key=rule.field-access.some-record kind=rule parent=sec.expressions.records keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.field-access raises=diag.CCS8702}
A program SHALL NOT write a [field access][term.expression.field-access] `e.f`, where [unification][term.unification] of the whole definition leaves the type of `e` a [type variable][term.type.static.variable], with a [field][term.field] `f` that no [record definition][term.type.definition.record] in [scope][term.scope] has.
:::

:::add{key=rule.field-access.one-record kind=rule parent=sec.expressions.records keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.field-access raises=diag.CCS8703}
A program SHALL NOT access, on values of one [type variable][term.type.static.variable] that [unification][term.unification] of the whole definition leaves, [fields][term.field] that no one [record definition][term.type.definition.record] in [scope][term.scope] has together.
:::
