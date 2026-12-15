---
key: spine-0054
title: Spine 54: equality and ordering of records and unions
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** the fields of an anonymous record are compared in the order of their names, so an anonymous record has ordering as well as equality. The alternative considered was equality only. The rest of the set was not asked about and is treated as accepted.

The twenty-sixth set of the expression layer. Set 48 gave equality and ordering to every type entered then, and left the types a program defines. Sets 51 to 53 entered them. This set carries the two comparisons to records, anonymous records and unions.

```
                      compared in this order                          from
record                the fields, as written in the definition        the chapter
anonymous record      the fields, by their names                      <- the question
union                 the case, as written in the definition;         the chapter
                      then the fields of that case, as written
```

Where each entry comes from: `type-definitions.md`, "Behavior of Generated Structural Equality" and "Behavior of Generated Structural Comparison" (lines 1459 to 1473), and the example at lines 1442 to 1448.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| When are two records equal? | Where the elements for every field are equal. They are compared in the order the fields are written in the definition, and comparing stops at the first pair that is not equal | `rule.equality.record` |
| Which record is less? | The first pair that is not equal decides | `rule.ordering.record` |
| When are two anonymous records equal? | The same, with the fields taken in the order of their names | `rule.equality.anonymous-record` |
| Which anonymous record is less? | The first pair that is not equal decides | `rule.ordering.anonymous-record` |
| When are two values of a union type equal? | Where they are of the same case and the elements for every field of it are equal | `rule.equality.union` |
| Which value of a union type is less? | Of two cases, the one written first in the definition. Of one case, the first pair of elements that is not equal decides | `rule.ordering.union` |
| What if a field has a type with no comparison? | The type has none either, and comparing two values of it is refused | `rule.comparison.field-refused` |

**On values.** With `type Color = Red | Green | Blue`, `type Shape = Circle of float | Point` and `type P = { X: int; Y: int }`:

| Expression | Value |
|---|---|
| `Red < Green`, `Green < Blue` | `true` |
| `Circle 9.0 < Point` | `true`: `Circle` is written first |
| `Circle 1.0 < Circle 2.0` | `true` |
| `{ X = 1; Y = 5 } < { X = 2; Y = 0 }` | `true`: `X` is written first |
| `{\| B = 1; A = 5 \|} < {\| B = 2; A = 0 \|}` | `false`: `A` comes first by name, and `5 < 0` is `false` |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `{ X = 1; Y = a } = { X = 2; Y = b }` evaluates neither `a` nor `b` | comparing stops at the first pair that is not equal, and set 45 |
| `Circle a = Point` evaluates neither `a` nor anything else | `rule.equality.union`: the cases differ |
| Writing the cases of a union in another order changes which of its values is less | `rule.ordering.union` |
| That order does not depend on how a union is held in memory | the rule speaks of the definition, and of nothing else |
| A record and an anonymous record with the same fields are not compared with each other | set 44: the operands of a comparison have one static type |
| A record with a function in a field can still be made, passed and matched | only the comparison is refused |

**Six calls I made.**

1. **A record compares its fields in the order of the definition.** The chapter says so.
2. **A union compares the case first, in the order of the definition, and then the fields.** The chapter says so, in terms of "tags".
3. **An anonymous record compares its fields in the order of their names.** This is the question of the set. Its type has no written order (set 52), so some order has to be fixed, or which field is evaluated first would depend on where the type was first written. The order of names is the order of strings in set 48. F# does the same.
4. **The order of the cases is stated on the definition.** The representation chapters say a tag is numbered "in declaration order". The language rule does not need the tag.
5. **A type with a field that has no comparison has none.** The chapter's example is `type X = X of (int -> int)`. The diagnostic is the one set 48 entered.
6. **The traits are left out.** `noEquality`, `noComparison`, `customEquality` and `customComparison` change what this set says for a type that has them. They come with traits.

**Left to later sets.**

- The four traits, and a type whose equality the program writes.
- `hash` and `compare`. *Settled 2026-12-13:* `compare` is entered with set 94; `hash` is not in the language, by the decision recorded there.
- Comparison of a value whose type is a type variable, and the constraints `equality` and `comparison`. *Settled 2026-12-13 by set 113: the type variable becomes a generic parameter with an equality or a comparison constraint.*
- Arrays, lists and options.
- How a record and a union are held in memory.

**Found in the chapters, not resolved.**

- **The section never mentions an anonymous record.**
- **The chapters disagree on the width of a union's tag.** `native-type-universe.md` line 387: "`i8` for ≤256 variants, `i16` for ≤65536". `discriminated-union-representation.md` line 99: "Tag width is a platform policy, not a universal constant". None of this is entered.
- Line 1463 makes equality depend on a "custom `CompareTo` witness" where a type has one and no custom equality.
- The section speaks of "a struct or record type". Set 28 found no struct definition.

:::add{key=rule.comparison.field-refused kind=rule parent=sec.expressions.comparison keyword="SHALL NOT" binds=term.party.program
       subject=term.comparison raises=diag.comparison.not-comparable}
A program SHALL NOT apply a [comparison][term.comparison] to operands whose [static type][term.type.static] is a [record type][term.type.definition.record], an [anonymous record type][term.type.static.anonymous-record] or a [union type][term.type.definition.union] that has a [field][term.field] of a type that a comparison cannot be applied to.
:::

:::add{key=rule.equality.record kind=rule parent=sec.expressions.comparison keyword=SHALL binds=term.party.implementation
       subject=term.comparison.equality cond=term.type.definition.record}
To give `a = b` its value on operands of a [record type][term.type.definition.record], the implementation SHALL compare the elements for each [field][term.field] with `=`, in the order the fields are written in the [record definition][term.type.definition.record], stop at the first pair that is not equal, and give `true` where every pair is equal.
:::

:::add{key=rule.ordering.record kind=rule parent=sec.expressions.comparison keyword=SHALL binds=term.party.implementation
       subject=term.comparison.ordering cond=term.type.definition.record}
To give `a < b` its value on operands of a [record type][term.type.definition.record], the implementation SHALL compare the elements for each [field][term.field] with `=`, in the order the fields are written in the [record definition][term.type.definition.record], stop at the first pair that is not equal, and give the value that `<` has for that pair; where every pair is equal, it gives `false`.
:::

:::add{key=rule.equality.anonymous-record kind=rule parent=sec.expressions.comparison keyword=SHALL binds=term.party.implementation
       subject=term.comparison.equality cond=term.type.static.anonymous-record}
To give `a = b` its value on operands of an [anonymous record type][term.type.static.anonymous-record], the implementation SHALL compare the elements for each [field][term.field] with `=`, taking the fields in the order that their names have as strings, stop at the first pair that is not equal, and give `true` where every pair is equal.
:::

:::add{key=rule.ordering.anonymous-record kind=rule parent=sec.expressions.comparison keyword=SHALL binds=term.party.implementation
       subject=term.comparison.ordering cond=term.type.static.anonymous-record}
To give `a < b` its value on operands of an [anonymous record type][term.type.static.anonymous-record], the implementation SHALL compare the elements for each [field][term.field] with `=`, taking the fields in the order that their names have as strings, stop at the first pair that is not equal, and give the value that `<` has for that pair; where every pair is equal, it gives `false`.
:::

:::add{key=rule.equality.union kind=rule parent=sec.expressions.comparison keyword=SHALL binds=term.party.implementation
       subject=term.comparison.equality cond=term.type.definition.union}
To give `a = b` its value on operands of a [union type][term.type.definition.union], the implementation SHALL give `false` where `a` and `b` are of different [cases][term.type.definition.union.case], and otherwise compare the elements for each [field][term.field] of that case with `=`, in the order written, stop at the first pair that is not equal, and give `true` where every pair is equal.
:::

:::add{key=rule.ordering.union kind=rule parent=sec.expressions.comparison keyword=SHALL binds=term.party.implementation
       subject=term.comparison.ordering cond=term.type.definition.union}
To give `a < b` its value on operands of a [union type][term.type.definition.union], the implementation SHALL, where `a` and `b` are of different [cases][term.type.definition.union.case], give `true` where, and only where, the case of `a` is written before the case of `b` in the [union definition][term.type.definition.union]; and otherwise compare the elements for each [field][term.field] of that case with `=`, in the order written, stop at the first pair that is not equal, and give the value that `<` has for that pair, or `false` where every pair is equal.
:::
