---
key: spine-0056
title: Spine 56: the copy expression
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** the first value of a mutable field is evaluated when the record is made (set 55). So what a mutable field holds is always a value, and the copy takes that value. The alternative considered was that it waits until the field is first read. The rest of the set was not asked about and is treated as accepted.

**Where the chapters differ.** `expressions.md`, "Evaluating Record Expressions": a record has "a shared deferred binding for each field expression", with no exception for a mutable field.

The twenty-eighth set of the expression layer. Set 55 was decided: a record with a mutable field is shared by every name that stands for it, and a copy is made only where the program writes one. The project owner gave the form on 2026-12-13: "Copy explicit via '{ c }' which is shorthand for { c with Value = c.Value } except we do not force evaluation of c.Value". This set enters it.

```
expression
└─ record expression             { X = 1; Y = 2 }       (set 51)
   ├─ copy-and-update expression { c with X = 3 }       (set 51)
   └─ copy expression            { c }                  a new record with every field of c;
                                                        evaluates no field
```

Where each entry comes from: the decision above. No chapter has the form. `computation-expressions.md` §2.3 bears on how it is read.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What type has `{ c }`? | The type of `c` | `rule.record-copy.type` |
| What may `c` be? | A record | `rule.record-copy.record-only` (`CCS8003`) |
| What does `{ c }` make? | A new record of that type. A field that is not mutable has the same element `c` has. A mutable field is new storage that holds what the field of `c` holds at that time | `rule.record-copy.makes-new-record` |
| What does making it evaluate? | `c`, and no field | `rule.record-copy.evaluates-no-field` |

**In a program.**

```
type Counter = { mutable Value: int; Label: string }

let c = { Value = 0; Label = expensive () }
let d = { c }
d.Value <- 5
c.Value          // 0: d has its own field
d.Label          // evaluates `expensive ()` once; c.Label then has that value too
```

**What follows, with no rule here.**

| Fact | From |
|---|---|
| After `let d = { c }`, an assignment to `d.Value` leaves `c.Value` as it was, and the other way round | the copy has new storage |
| An element that was not evaluated before the copy is still evaluated at most once, whichever record is first asked for it | set 45: the two records have the same element |
| For a record type with no mutable field, `{ c }` and `c` cannot be told apart | nothing a program does depends on which record it has |
| The copy is one level deep. A field of `c` that is itself a record with a mutable field is the same record in `c` and in `{ c }` | the copy has the element `c` has, and set 55: that record is shared |
| `{ c }` has an effect where its type has a mutable field, and none otherwise | set 31: it makes storage and stores into it |
| `{ c }` is `{ c with f = c.f }` for any field `f`, in every respect | set 51, and set 55 as drafted: reading a mutable field evaluates nothing, since it always holds a value |

**Five calls I made.**

1. **A copy expression is a kind of record expression,** beside the copy-and-update expression.
2. **"Evaluates no field" is a rule of its own.** By the last row above it already follows from the other entries. It is stated because the project owner stated it.
3. **The copy is one level deep.** That is what the shorthand `{ c with Value = c.Value }` gives. A deep copy is written by hand.
4. **Only a record is copied this way.** An anonymous record and a value of a union type have no mutable field (set 55), so a copy of one could not be told from the original.
5. **`{ c }` evaluates `c`.** It has to find the fields it copies.

**The question of the set is about set 55.** It drafted that the first value of a mutable field is evaluated when the record is made, as the first value of a mutable variable is (set 40, decided). Then a mutable field always holds a value, reading one evaluates nothing, and "we do not force evaluation of c.Value" holds with no exception.

The record chapter says otherwise, of every field: a record has "a shared deferred binding for each field expression" and "unused fields remain deferred". By that, `{ Value = expensive () }` does not evaluate `expensive ()` until `Value` is first read, and a mutable field can hold an expression that has not been evaluated. `rule.record-copy.makes-new-record` is worded for both: the copy takes "what the field holds", evaluated or not.

**Left to later sets.**

- Where a copy expression may be written. See the first finding.
- A copy of a record whose type has the `noCopy` trait. *Taken up by set 142.*

**Found in the chapters, not resolved.**

- **After a function name, `{ c }` is read as something else.** `computation-expressions.md` §2.3: where an application is followed by `{`, a brace that is not `{ ident = … }` or `{ base with ident = … }` "SHALL parse as a computation expression". So `f { c }` is a computation expression with the builder `f`, and passing a copy is written `f ({ c })`.
- No chapter writes `{ c }`. I searched for a brace around one name after `=` or inside parentheses.

:::add{key=term.expression.record.copy kind=term parent=term.expression.record after=term.expression.record.copy-and-update forms="copy expression,copy expressions"}
# copy expression
A [record expression][term.expression.record] that makes a new record with every [field][term.field] of another: `{ e }`.
:::

:::add{key=rule.record-copy.type kind=rule parent=sec.expressions.records keyword=SHALL binds=term.party.implementation
       subject=term.expression.record.copy outcome=term.type.static}
The implementation SHALL give the [copy expression][term.expression.record.copy] `{ e }` the [static type][term.type.static] of `e`.
:::

:::add{key=rule.record-copy.record-only kind=rule parent=sec.expressions.records keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.record.copy raises=diag.CCS8003}
A program SHALL NOT write a [copy expression][term.expression.record.copy] `{ e }` where the [static type][term.type.static] of `e` is not a [record type][term.type.definition.record].
:::

:::add{key=rule.record-copy.makes-new-record kind=rule parent=sec.expressions.records keyword=SHALL binds=term.party.implementation
       subject=term.expression.record.copy}
Where the [value][term.value] of the [copy expression][term.expression.record.copy] `{ e }` is [demanded][term.demand], the implementation SHALL demand `e` and make a record of its type in which each [field][term.field] that is not a [mutable field][term.mutable-storage.field] has the element that the record `e` has for it, and each mutable field is new [mutable storage][term.mutable-storage] that holds what that field of the record `e` holds at that time.
:::

:::add{key=rule.record-copy.evaluates-no-field kind=rule parent=sec.expressions.records keyword="SHALL NOT" binds=term.party.implementation
       subject=term.expression.record.copy}
The implementation SHALL NOT evaluate, in making the record of a [copy expression][term.expression.record.copy], the element of any [field][term.field] or what any [mutable field][term.mutable-storage.field] holds.
:::
