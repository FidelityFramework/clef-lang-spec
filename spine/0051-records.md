---
key: spine-0051
title: Spine 51: records: fields, making one, reading one, and matching one
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Changed 2026-12-13 with set 116, by decision:** where more than one record definition fits a record expression, the expression has the type of the one written last. The project owner's words: "Yes, the latest too". Before, it was refused: the rule `rule.record-expression.not-ambiguous` and the diagnostic `CCS8704` are removed, and `rule.record-expression.type` says "written last" where it said "the one". The chapter gives `CCS8704` here; that difference is recorded in set 116.

**Decided 2026-12-13:** Clef has both kinds of record: the one a definition names, and the anonymous record, written `{| X = 1 |}`. This set is the first kind, and set 52 enters the second. Three things here were changed to fit: "field" is a term of its own and no longer sits under the record definition, since an anonymous record type is made of fields too; and the two rules for the field access `e.f` speak of the static type of `e`, where they said its record type. Call 1 below is replaced by this decision. The rest of the set was not asked about and is treated as accepted.

The twenty-third set of the expression layer. Set 28 entered the record definition and said its values are "made of named fields". This set enters the field, and the four things a program writes with a record.

```
field                            X: int          a name and a type
record definition                type P = { X: int; Y: int }      (set 28); made of fields

expression
├─ record expression             { X = 1; Y = 2 }       makes a record; evaluates no field
│  └─ copy-and-update expression { p with X = 3 }       a record expression, by rule
└─ field access                  p.X

pattern
└─ record pattern                { X = px }             names some of the fields
```

Where each entry comes from: `inference-name-resolution.md`, "Field Label Resolution"; `expressions.md`, "Record Expressions", "Copy-and-update Record Expressions", "Evaluating Field Lookups" and "Evaluating Record Expressions"; `patterns.md`, "Record Patterns"; `type-definitions.md`, "Record Type Definitions"; `native-type-universe.md` §3.2.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is a field? | A name and a static type. A record definition has one or more, in order | `term.field` |
| Can two fields of one definition have one name? | No | `rule.record.field-names-differ` |
| What type has `{ X = 1; Y = 2 }`? | The record type required there; with none required, that of the definition in scope whose fields are exactly `X` and `Y`; of more than one, the one written last | `rule.record-expression.type` |
| What if no definition has a field `X`? | Refused, `CCS8702` | `rule.record-expression.field-exists` |
| What if no one definition has both? | Refused, `CCS8703` | `rule.record-expression.one-record` |
| What if two definitions have exactly `X` and `Y`? | The one written last, unless a record type is required there. This row said "Refused, `CCS8704`" | `rule.record-expression.type` |
| What if a field is left out? | Refused, `CCS8705` | `rule.record-expression.complete` |
| What if a field is given twice? | Refused | `rule.record-expression.field-once` |
| What type must each `e` have? | The type of its field | `rule.record-expression.field-type` |
| What type has `p.X`? | The type of the field `X` in the static type of `p` | `rule.field-access.type` |
| What does `p.X` evaluate? | `p`, and then its element for `X` | `rule.field-access.demand` |
| What is `{ p with X = 3 }`? | The record expression with `X = 3` and, for every other field `g`, `g = v.g`, where `v` names `p` | `rule.copy-and-update.is-record-expression` |
| What matches `{ X = px }`? | A record whose element for each field named matches its pattern, taken in the order written | `rule.pattern.record.matches` |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `{ X = a; Y = b }` evaluates neither `a` nor `b` | set 45: an expression is not evaluated for being made an element |
| `p.X` does not evaluate the element of `p` for `Y` | set 45, and `rule.field-access.demand` |
| `{ Y = 2; X = 1 }` and `{ X = 1; Y = 2 }` are the same value | a field is found by its name |
| `{ p with X = 3 }` does not evaluate `p` until a field other than `X` is demanded | set 35: `v` is not evaluated for being bound |
| Two definitions with the same fields make two types, so a value of one is not a value of the other | set 28, `rule.type-definition.makes-new-type` |
| A record expression of a type with no mutable field is pure and total (changed with set 55) | sets 31 and 32: making it evaluates nothing |
| A record pattern whose patterns are all irrefutable is irrefutable | set 42: every record of the type has every field |
| A record pattern does not evaluate a field it does not name | `rule.pattern.record.matches` names only those written |

**Eight calls I made.**

1. **There is one kind of record, the one a definition names.** This was the question of the set, and the answer was no: there are two kinds. The anonymous record is in set 52.
2. **"Field" is a term of its own.** A record definition has one or more fields.
3. **The four codes are taken from `inference-name-resolution.md`.** Its procedure is Clef-specific and already refuses an ambiguous record expression. The entries state its outcome and not its steps.
4. **"Field access" is the name for `p.X`.** The expressions chapter says "field lookup"; `type-representation-architecture.md` §8.1 says "field access".
5. **A copy-and-update expression is a record expression by rule,** as `if` is a match expression (set 30). It needs no rule of its own for its type or its evaluation.
6. **A record pattern need not name every field.** The chapter says so.
7. **Two refusals have a name and no code:** a field named twice, and a field the record type does not have. The chapters give no code for either.
8. **The fields of a record are its elements.** So the two demand rules of set 45 apply as written.

**Left to later sets.**

- A `mutable` field and assignment to it, as a kind of mutable storage (set 40).
- Members of a record, `with … end`, and the traits.
- Equality and ordering of two records.
- A field written with a module or type name before it, `M.X`, and what the scope of a type definition is.
- How `let f x = x.dx` gives `x` a record type from the field alone. That is inference.
- `{ }` with no field, which the chapter refuses with `CCS8701`. It comes with the grammar.
- How a record is laid out.

**Found in the chapters, not resolved.**

- **The five codes `CCS8701` to `CCS8705` are in `inference-name-resolution.md` and not in the catalogue of `error-handling.md`.**
- **An anonymous record is described in one chapter only.** `type-representation-architecture.md` gives it a row in two tables of compiler types, under the column heading "F# syntax". No chapter writes one in a program, and the type chapter has no form for its type.
- "Record Type Definitions" has no requirement keyword. It says a record's inputs are "accessible as properties", lists `interface IStructuralEquatable` and `override GetHashCode`, and refers to "Dispatch Slot Checking".
- "Record Expressions" gives each field's expression a constraint `fty'i :> ftyi`. The record chapter says "Clef has no class inheritance". Its last example is a struct with `val x : int` and `new(x, y) = …`, a form set 28 found Clef does not have.
- "Evaluating Field Lookups" reads a field "from either the global field table or the local field table associated with the object".
- `patterns.md` line 494: the fields "must together identify a single, unique F# record type".

:::add{key=sec.expressions.records kind=section parent=ch.expressions after=sec.expressions.bitwise}
# Records
The fields of a record, and the expressions and the pattern written with them.
:::

:::add{key=term.field kind=term parent=sec.expressions.records forms="field,fields"}
# field
A name together with a [static type][term.type.static]: `X: int`. A [record definition][term.type.definition.record] is made of one or more fields, in the order written. A [value][term.value] of a type made of fields has one element for each field.
:::

:::add{key=term.expression.record kind=term parent=term.expression after=term.expression.tuple forms="record expression,record expressions"}
# record expression
An [expression][term.expression] that makes a [value][term.value] of a [record type][term.type.definition.record]: `{ f1 = e1; …; fn = en }`. Each `e` is the element of the value for the [field][term.field] `f`.
:::

:::add{key=term.expression.record.copy-and-update kind=term parent=term.expression.record forms="copy-and-update expression,copy-and-update expressions"}
# copy-and-update expression
A [record expression][term.expression.record] that takes from another record every [field][term.field] it does not name: `{ e with f1 = e1; …; fn = en }`.
:::

:::add{key=term.expression.field-access kind=term parent=term.expression after=term.expression.record forms="field access,field accesses"}
# field access
An [expression][term.expression] whose [value][term.value] is the element that a record has for one [field][term.field]: `e.f`.
:::

:::add{key=term.pattern.record kind=term parent=term.pattern after=term.pattern.annotated forms="record pattern,record patterns"}
# record pattern
A [pattern][term.pattern] with a pattern for some of the [fields][term.field] of a record: `{ f1 = p1; …; fn = pn }`.
:::

:::add{key=diag.CCS8702 kind=diagnostic parent=sec.expressions.records code=CLEF4044}
# CCS8702
A field is named that no record definition in scope has.
:::

:::add{key=diag.CCS8703 kind=diagnostic parent=sec.expressions.records after=diag.CCS8702 code=CLEF4045}
# CCS8703
No one record definition in scope has every field named.
:::

:::add{key=diag.CCS8705 kind=diagnostic parent=sec.expressions.records after=diag.CCS8703 code=CLEF4046}
# CCS8705
A record expression leaves out a field of its record type.
:::

:::add{key=diag.record.field-twice kind=diagnostic parent=sec.expressions.records after=diag.CCS8705 code=CLEF4047}
# field named twice
One field name is written twice in a record definition, a record expression or a record pattern.
:::

:::add{key=diag.record.no-such-field kind=diagnostic parent=sec.expressions.records after=diag.record.field-twice code=CLEF4048}
# no such field
A field is named that the type it is asked of does not have, or that type is not a record type.
:::

:::add{key=rule.record.field-names-differ kind=rule parent=sec.types.definitions keyword="SHALL NOT" binds=term.party.program
       subject=term.field raises=diag.record.field-twice}
A program SHALL NOT give two [fields][term.field] of one [record definition][term.type.definition.record] the same name.
:::

:::add{key=rule.record-expression.type kind=rule parent=sec.expressions.records keyword=SHALL binds=term.party.implementation
       subject=term.expression.record outcome=term.type.definition.record}
The implementation SHALL give a [record expression][term.expression.record] the [record type][term.type.definition.record] that is required where it stands, where one is required, and otherwise the record type made of the [record definition][term.type.definition.record] that is written last among those in [scope][term.scope] whose [fields][term.field] are exactly those the expression names.
:::

:::add{key=rule.record-expression.field-exists kind=rule parent=sec.expressions.records keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.record raises=diag.CCS8702}
A program SHALL NOT name, in a [record expression][term.expression.record], a [field][term.field] that no [record definition][term.type.definition.record] in [scope][term.scope] has.
:::

:::add{key=rule.record-expression.one-record kind=rule parent=sec.expressions.records keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.record raises=diag.CCS8703}
A program SHALL NOT name, in one [record expression][term.expression.record], [fields][term.field] that no one [record definition][term.type.definition.record] in [scope][term.scope] has together.
:::

:::add{key=rule.record-expression.complete kind=rule parent=sec.expressions.records keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.record raises=diag.CCS8705}
A program SHALL NOT leave out, in a [record expression][term.expression.record] that is not a [copy-and-update expression][term.expression.record.copy-and-update], a [field][term.field] of its record type.
:::

:::add{key=rule.record-expression.field-once kind=rule parent=sec.expressions.records keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.record raises=diag.record.field-twice}
A program SHALL NOT name one [field][term.field] twice in a [record expression][term.expression.record] or in a [record pattern][term.pattern.record].
:::

:::add{key=rule.record-expression.field-type kind=rule parent=sec.expressions.records keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.record raises=diag.CCS8003}
A program SHALL NOT give, for a [field][term.field] in a [record expression][term.expression.record], an expression whose [static type][term.type.static] is not the type that field has in the record type.
:::

:::add{key=rule.field-access.type kind=rule parent=sec.expressions.records keyword=SHALL binds=term.party.implementation
       subject=term.expression.field-access outcome=term.type.static}
The implementation SHALL give the [field access][term.expression.field-access] `e.f` the [static type][term.type.static] that the [field][term.field] `f` has in the static type of `e`.
:::

:::add{key=rule.field-access.field-exists kind=rule parent=sec.expressions.records keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.field-access raises=diag.record.no-such-field}
A program SHALL NOT write a [field access][term.expression.field-access] `e.f` where the [static type][term.type.static] of `e` has no [field][term.field] `f`, or name `f` in a [copy-and-update expression][term.expression.record.copy-and-update] `{ e with f = … }` where the static type of `e` is not a record type that has a field `f`.
:::

:::add{key=rule.field-access.demand kind=rule parent=sec.expressions.records keyword=SHALL binds=term.party.implementation
       subject=term.expression.field-access}
Where the [value][term.value] of the [field access][term.expression.field-access] `e.f` is [demanded][term.demand], the implementation SHALL demand the value of `e` and then the value of its element for the [field][term.field] `f`.
:::

:::add{key=rule.copy-and-update.is-record-expression kind=rule parent=sec.expressions.records keyword=SHALL binds=term.party.implementation
       subject=term.expression.record.copy-and-update outcome=term.expression.record}
The implementation SHALL treat the [copy-and-update expression][term.expression.record.copy-and-update] `{ e with f1 = e1; …; fn = en }` as `let v = e in r`, where `v` is a name used nowhere else and `r` is the [record expression][term.expression.record] of the record type of `e` that has `f = e` for each [field][term.field] named and `g = v.g` for every other field `g` of that type.
:::

:::add{key=rule.pattern.record.matches kind=rule parent=sec.expressions.records keyword=SHALL binds=term.party.implementation
       subject=term.pattern.record}
To match against the [record pattern][term.pattern.record] `{ f1 = p1; …; fn = pn }`, the implementation SHALL match the element of the record for each [field][term.field] named against the pattern written for it, in the order written, stop at the first that does not match, and take the record to match where every one does.
:::

:::add{key=rule.pattern.record.type kind=rule parent=sec.expressions.records keyword="SHALL NOT" binds=term.party.program
       subject=term.pattern.record raises=diag.record.no-such-field}
A program SHALL NOT match a [record pattern][term.pattern.record] against something whose [static type][term.type.static] is not a record type that has every [field][term.field] the pattern names.
:::
