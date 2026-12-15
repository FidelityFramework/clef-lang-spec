---
key: spine-0052
title: Spine 52: anonymous records
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** a copy-and-update of an anonymous record can add a field, and can change the type of one: `{| p with Z = 3 |}` has every field of `p` and also `Z`. The alternative considered was that it only replaces fields `p` already has. The rest of the set was not asked about and is treated as accepted.

The twenty-fourth set of the expression layer. Set 51 was decided with two kinds of record. This set enters the second: a record whose type is written where it is used, with no definition.

```
static type
└─ anonymous record type                  {| X: int; Y: int |}       made of fields; no definition

expression
└─ anonymous record expression            {| X = 1; Y = 2 |}         makes one; evaluates no field
   └─ anonymous copy-and-update expression {| p with Z = 3 |}        <- the question
```

Where each entry comes from: `type-representation-architecture.md` §3 and §3.2, which is the only chapter that mentions an anonymous record. It gives the type (`TAnon`, a list of names and types), the way it is written, and its identity: "two anonymous records with the same fields are the same type". Everything else here is proposed.

**The two kinds side by side.**

| | Record (set 51) | Anonymous record (this set) |
|---|---|---|
| Type written | `P`, after `type P = { X: int; Y: int }` | `{\| X: int; Y: int \|}` |
| Two types are the same | where they are made of one definition (set 26) | where they have the same fields |
| Made with | `{ X = 1; Y = 2 }` | `{\| X = 1; Y = 2 \|}` |
| Type of that expression | found from the definitions in scope | read off the expression itself |
| Field access | `p.X` | `p.X` |
| Copy-and-update | `{ p with X = 3 }`: the same type | `{\| p with Z = 3 \|}`: can be a new type |
| Pattern | `{ X = px }` | none |

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| When are two anonymous record types the same? | Where they have the same field names, and each field has the same type in both. The order written does not count | `rule.type.anonymous-record.same-type` |
| Can one name be written twice? | No | `rule.anonymous-record.field-once` |
| What type has `{\| X = 1; Y = 2 \|}`? | The anonymous record type with a field for each name, of the type of its expression | `rule.anonymous-record-expression.type` |
| What is `{\| p with Z = 3 \|}`? | The anonymous record expression with `Z = 3` and, for every other field `g` of `p`, `g = v.g`, where `v` names `p` | `rule.anonymous-copy-and-update.is-anonymous-record-expression` |
| What may `p` be there? | A record or an anonymous record | `rule.anonymous-copy-and-update.source-type` |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `{\| X = a; Y = b \|}` evaluates neither `a` nor `b` | set 45 |
| `p.X` works on an anonymous record with no new rule | set 51, as changed: the field access speaks of the static type of `e` |
| `{\| X = 1; Y = 2 \|}` is not a value of `P`, though `P` has the same fields | sets 26 and 28: `P` is made of its definition, and an anonymous record type of none |
| `{\| p with X = "a" \|}` gives `X` the type `string`, whatever type it had in `p` | the type is read off the expression |
| `{\| p with Z = 3 \|}` where `p` has no `Z` has one field more than `p` | the same |
| `{\| p with … \|}` of a record `p` is an anonymous record | the rule makes an anonymous record expression |
| An anonymous record expression is never ambiguous, and never incomplete | its type comes from its own fields |

**Seven calls I made.**

1. **Identity is by field names and types, and not by order.** The chapter says "by field set".
2. **The type is a form of static type, beside the tuple type.** It is made of types and has no definition, as a tuple type is.
3. **An anonymous copy-and-update can add a field, and can change the type of one.** This is the question of the set. It is what F# does. The chapter says nothing.
4. **Its source can be a record of either kind.** The same.
5. **There is no anonymous record pattern.** F# has none, and no chapter has one. A program reads the fields with `p.X`.
6. **`struct {| … |}` is not entered.** The chapter's compiler type has an `isStruct` flag, as its tuple type has. Set 45 decided there is one tuple.
7. **One term, "field", for both kinds.** Set 51 was changed for this.

**Left to later sets.**

- Equality and ordering of two anonymous records, with records.
- How a function that takes `{| X: int |}` is given a value with more fields. By call 1 it is not: the types differ.
- How an anonymous record is laid out, with fields in no written order.

**Found in the chapters, not resolved.**

- **One chapter mentions an anonymous record, and it describes the compiler.** No chapter gives the type a form, an expression, or a rule.
- **No `.clef` file in the workspace writes one.** I searched for `{| name =` and `{| name :`. A wider search for the compiler type `TAnon` did not finish.
- The chapter's table heads the column "F# syntax".

:::add{key=term.type.static.anonymous-record kind=term parent=term.type.static after=term.type.static.variable forms="anonymous record type,anonymous record types"}
# anonymous record type
A [static type][term.type.static] made of one or more [fields][term.field], with no [type definition][term.type.definition]: `{| X: int; Y: int |}`.
:::

:::add{key=term.expression.anonymous-record kind=term parent=term.expression after=term.expression.field-access forms="anonymous record expression,anonymous record expressions"}
# anonymous record expression
An [expression][term.expression] that makes a [value][term.value] of an [anonymous record type][term.type.static.anonymous-record]: `{| f1 = e1; …; fn = en |}`. Each `e` is the element of the value for the [field][term.field] `f`.
:::

:::add{key=term.expression.anonymous-record.copy-and-update kind=term parent=term.expression.anonymous-record forms="anonymous copy-and-update expression,anonymous copy-and-update expressions"}
# anonymous copy-and-update expression
An [anonymous record expression][term.expression.anonymous-record] that takes from another record every [field][term.field] it does not name: `{| e with f1 = e1; …; fn = en |}`.
:::

:::add{key=rule.type.anonymous-record.same-type kind=rule parent=sec.types.forms keyword=SHALL binds=term.party.implementation
       subject=term.type.static.anonymous-record}
The implementation SHALL treat two [anonymous record types][term.type.static.anonymous-record] as the same type where, and only where, they have the same [field][term.field] names and each field has the same type in both, in whatever order the fields of each are written.
:::

:::add{key=rule.anonymous-record.field-once kind=rule parent=sec.expressions.records keyword="SHALL NOT" binds=term.party.program
       subject=term.type.static.anonymous-record raises=diag.record.field-twice}
A program SHALL NOT name one [field][term.field] twice in an [anonymous record type][term.type.static.anonymous-record] or in an [anonymous record expression][term.expression.anonymous-record].
:::

:::add{key=rule.anonymous-record-expression.type kind=rule parent=sec.expressions.records keyword=SHALL binds=term.party.implementation
       subject=term.expression.anonymous-record outcome=term.type.static.anonymous-record}
The implementation SHALL give the [anonymous record expression][term.expression.anonymous-record] `{| f1 = e1; …; fn = en |}` the [anonymous record type][term.type.static.anonymous-record] that has, for each `f`, a [field][term.field] of that name with the [static type][term.type.static] of its `e`.
:::

:::add{key=rule.anonymous-copy-and-update.is-anonymous-record-expression kind=rule parent=sec.expressions.records keyword=SHALL binds=term.party.implementation
       subject=term.expression.anonymous-record.copy-and-update outcome=term.expression.anonymous-record}
The implementation SHALL treat the [anonymous copy-and-update expression][term.expression.anonymous-record.copy-and-update] `{| e with f1 = e1; …; fn = en |}` as `let v = e in r`, where `v` is a name used nowhere else and `r` is the [anonymous record expression][term.expression.anonymous-record] that has `f = e` for each [field][term.field] named and `g = v.g` for every field `g` of the [static type][term.type.static] of `e` that is not named.
:::

:::add{key=rule.anonymous-copy-and-update.source-type kind=rule parent=sec.expressions.records keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.anonymous-record.copy-and-update raises=diag.CCS8003}
A program SHALL NOT write an [anonymous copy-and-update expression][term.expression.anonymous-record.copy-and-update] `{| e with … |}` where the [static type][term.type.static] of `e` is neither a [record type][term.type.definition.record] nor an [anonymous record type][term.type.static.anonymous-record].
:::
