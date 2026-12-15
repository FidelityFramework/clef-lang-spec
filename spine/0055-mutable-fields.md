---
key: spine-0055
title: Spine 55: mutable fields
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** a mutable field is shared. After `let d = c`, `c.Value` and `d.Value` are one field. A copy is made only where the program writes one, with `{ c }`. The project owner's words: "Copy explicit via '{ c }' which is shorthand for { c with Value = c.Value } except we do not force evaluation of c.Value". The copy expression is entered in set 56.

**Decided 2026-12-13, with set 56:** the first value of a mutable field is evaluated when the record is made, as `rule.mutable-field.initial-value` says. So a mutable field always holds a value, and reading it evaluates nothing. The alternative considered was the record chapter's, where every field is deferred until first read. The other entries of this set were not asked about and are treated as accepted.

The twenty-seventh set of the expression layer. Set 40 entered mutable storage with one kind, the mutable variable, and said a mutable field would come with records. Set 51 entered records. This set enters the second kind.

```
mutable storage                                               (set 40)
├─ mutable variable          let mutable x = e in body        (set 40)
└─ mutable field             type Counter = { mutable Value: int }

expression
└─ assignment                x <- e                           (set 40)
                             c.Value <- e                     to a mutable field
```

Where each entry comes from: `native-type-universe.md` §7.2 and §7.3; `type-definitions.md`, "Record Type Definitions" and "Field Modifiers"; `access-kinds.md` lines 22 and 50 to 53; `closure-representation.md` §2.2.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is a mutable field? | Mutable storage that is the element of a record for a field written with `mutable` | `term.mutable-storage.field` |
| When is its first value evaluated? | When the record expression is evaluated | `rule.mutable-field.initial-value` |
| After `let d = c`, are `c.Value` and `d.Value` one field or two? | One | `rule.mutable-field.not-copied` |
| What does `e1.f <- e2` evaluate? | `e1`, then `e2`, and then it replaces the value the field holds | `rule.field-assignment.demand` |
| What type must `e2` have? | The type of the field | `rule.field-assignment.same-type` (`CCS8003`) |
| Can a field not written `mutable` be assigned? | No | `rule.field-assignment.mutable-only` (`CCS8020`) |

**The question, in a program.**

```
type Counter = { mutable Value: int }

let c = { Value = 0 }
let d = c
d.Value <- 5
c.Value          // 5 as drafted; 0 if `let d = c` made a copy
```

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `c.Value` gives the value the field holds when that access is evaluated | set 40, `rule.mutable-storage.read` |
| `c.Value <- c.Value + 1` has the unit type | set 40, `rule.assignment.type-is-unit` |
| A record expression of a type with a mutable field is not pure, so it is not written in a contract | set 31: it stores a first value (`CCS8480`) |
| `{ c with Other = 1 }` makes a new record with new fields; its `Value` starts at what `c.Value` held then | set 51: a copy-and-update is a record expression, and each evaluation makes new storage |
| `c = d` compares what the fields hold when it is evaluated | set 54, and `rule.mutable-storage.read` |
| A premise about `c.Value` says something about a later read only where no assignment to that field is shown to come between | set 40, `rule.mutable-storage.reads-same-value` |
| A function that is given `c` and assigns `c.Value` changes it for its caller | `rule.mutable-field.not-copied` |

**Six calls I made.**

1. **A mutable field is not copied when its record is bound, passed, captured or made an element.** This is the question of the set. It is what set 29 already says of any value: a name stands for the one result of evaluating its expression. The record chapter says the same in its own words: records "are reference types".
2. **The first value is evaluated when the record expression is.** As for a mutable variable (set 40), and for the same reason: mutable storage always holds a value. It is an exception to set 45.
3. **Each evaluation of a record expression makes new storage.** So two evaluations of `{ Value = 0 }` give two counters.
4. **The left side of a field assignment is evaluated first.** As for an operator (set 44).
5. **Assigning a field that is not mutable is `CCS8020`.** `access-kinds.md` gives that code to a store where storing is not permitted, and names "immutable bindings". The entry here is narrow; access kinds widen it.
6. **Only a record has mutable fields.** No chapter writes `mutable` in an anonymous record type or in a case of a union.

**Changed in an earlier set.** Set 51 said "a record expression is pure and total". It now says so of a record type with no mutable field.

**Left to later sets.**

- The `struct` trait. `type-definitions.md` line 667 says it changes a record "from a reference type to a value type". With mutable fields that is a difference a program can see, so it is a language question and not only a layout.
- The field modifiers `volatile`, `offset(n)` and `defaultValue`. *Settled 2026-12-14 by set 155 (`volatile` and `offset(n)` entered; `defaultValue` dropped).*
- How long the storage of a mutable field lasts, and where it is held.
- Assignment through read-only or write-only access (`CCS8020` to `CCS8022` in full). *Settled 2026-12-14 by set 145.*
- An element of a mutable array.

**Found in the chapters, not resolved.**

- **No Clef-specific text says whether `let d = c` shares or copies a record with a mutable field.** `native-type-universe.md` §7.3 gives a mutable field two properties: "Layout: same as immutable field" and "Mutability: compile-time property". The sentence that records "are reference types" is in the inherited record section.
- §7.2 states the rule for a mutable variable with five requirement keywords, among them: "All references and capturing closures SHALL retain the same mutable cell identity." §7.3 has none.
- "Field Modifiers" speaks of "record and struct fields" and of `struct ... end`. Set 28 found no struct definition.

:::add{key=term.mutable-storage.field kind=term parent=term.mutable-storage after=term.mutable-storage.variable forms="mutable field,mutable fields"}
# mutable field
[Mutable storage][term.mutable-storage] that is the element of a record for a [field][term.field] written with `mutable` in the [record definition][term.type.definition.record]: `{ mutable Value: int }`. Making a record that has one has an [effect][term.effect]: it stores the first value.
:::

:::add{key=diag.CCS8020 kind=diagnostic parent=sec.expressions.mutable-storage code=CLEF4029}
# CCS8020
Something is stored where storing is not permitted.
:::

:::add{key=rule.mutable-field.initial-value kind=rule parent=sec.expressions.mutable-storage keyword=SHALL binds=term.party.implementation
       subject=term.mutable-storage.field}
Where the [value][term.value] of a [record expression][term.expression.record] is [demanded][term.demand], the implementation SHALL, for each [mutable field][term.mutable-storage.field] of its record type, in the order written in the expression, demand the expression given for that field and make new [mutable storage][term.mutable-storage] that holds its value.
:::

:::relate{from=rule.mutable-field.initial-value kind=exception_to to=rule.demand.not-evaluated-for-being-an-element}
:::

:::add{key=rule.mutable-field.not-copied kind=rule parent=sec.expressions.mutable-storage keyword="SHALL NOT" binds=term.party.implementation
       subject=term.mutable-storage.field}
The implementation SHALL NOT make new [mutable storage][term.mutable-storage] for a [mutable field][term.mutable-storage.field] where the record it belongs to is bound to a name, passed as an argument, captured by a function or made an element of a [value][term.value]: every use of that record reads and assigns the one field.
:::

:::add{key=rule.field-assignment.demand kind=rule parent=sec.expressions.mutable-storage keyword=SHALL binds=term.party.implementation
       subject=term.expression.assignment}
Where the [value][term.value] of the [assignment][term.expression.assignment] `e1.f <- e2` is [demanded][term.demand], the implementation SHALL demand `e1`, then demand `e2`, and then make the [mutable field][term.mutable-storage.field] `f` of the record hold the value of `e2` in place of the value it held.
:::

:::add{key=rule.field-assignment.same-type kind=rule parent=sec.expressions.mutable-storage keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.assignment raises=diag.CCS8003}
A program SHALL NOT write an [assignment][term.expression.assignment] `e1.f <- e2` in which the [static type][term.type.static] of `e2` is not the type that the [field][term.field] `f` has in the static type of `e1`.
:::

:::add{key=rule.field-assignment.mutable-only kind=rule parent=sec.expressions.mutable-storage keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.assignment raises=diag.CCS8020}
A program SHALL NOT write an [assignment][term.expression.assignment] `e1.f <- e2` in which `f` is not a [mutable field][term.mutable-storage.field] of the [static type][term.type.static] of `e1`.
:::
