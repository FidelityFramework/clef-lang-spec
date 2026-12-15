---
key: spine-0059
title: Spine 59: lists
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** `[1; 2; 3]` is an array, and `[]` is the empty array. Neither is a list. The project owner's words: "An array, but `::` is also an active pattern that applies to any enumerable (array or list) which separates head from tail. In the case of arrays, it provides a view of the head, and a view of the tail". So the pattern `p1 :: p2` is not only the case pattern of a list. `rule.pattern.cons.is-case-pattern` now says so of a value that is a list, and set 60 says what the pattern does on an array. As an expression, `e1 :: e2` makes a list and nothing else. The rest of the set was not asked about and is treated as accepted.

**Where the chapters differ.** `native-type-universe.md` §5.3 and 7 lines in 4 chapters give a bracket form the type `list`, and `list-operations-representation.md` matches a list with `[]`.

The thirty-first set of the expression layer. The list is the third union the implementation supplies. It differs from `Option` in one thing a program can see: its second case is written between its two fields.

```
union supplied               type Option<'T> = None | Some of 'T          (set 58)
                             type Result<'T, 'E> = Ok of 'T | Error of 'E (set 58)
                             type List<'T> = Empty | (::) of 'T * List<'T>

abbreviation supplied        type option<'T> = Option<'T>                 (set 58)
                             type list<'T> = List<'T>        so: int list

expression
└─ union case expression     Some 1                                       (set 53)
   └─ cons expression        1 :: Empty

pattern
├─ union case pattern        Some x                                       (set 53)
└─ cons pattern              h :: t      on a list, the case pattern of ::
                                         on an array, set 60
```

Where each entry comes from: `expressions.md`, "List Construction Expressions"; `patterns.md`, "List Patterns"; `list-operations-representation.md` §2; set 58 for the two names.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is `List`? | A union with two cases in this order: `Empty`, with no field, and `::`, with a field of the type `'T` and a field of the type `List<'T>` | `rule.list.supplied` |
| What is `list`? | An abbreviation of it: `type list<'T> = List<'T>` | `rule.list.alias-supplied` |
| What is `e1 :: e2`? | The case expression of `::` with the fields `e1` and `e2` | `rule.cons.is-case-expression` |
| What is `a :: b :: c`? | `a :: (b :: c)` | `rule.cons.groups-right` |
| What is the pattern `p1 :: p2`? | The case pattern of `::` with the patterns `p1` and `p2` | `rule.pattern.cons.is-case-pattern` |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `1 :: 2 :: Empty` has the type `List<int>`, and `1 :: "a" :: Empty` is refused, `CCS8003` | set 53: the type of a case expression and of its arguments |
| `List<int>`, `list<int>` and `int list` are one type | sets 28 and 26 |
| A match with an arm for `Empty` and an arm for `h :: t` is exhaustive | sets 53 and 43 |
| Evaluating `e1 :: e2` evaluates neither `e1` nor `e2` | set 45: an element is not evaluated for being an element |
| Two lists are equal where they have the same length and equal elements in the same places | set 54: equality of a union |
| `Empty` is less than every other list. Two others are ordered by their first elements, and where those are equal, by the rest | set 54: the case written first is less, then the fields in order |
| A list is not changed after it is made, and `x :: xs` leaves `xs` as it was | set 53: a case has no mutable field (set 55) |

**Seven calls I made.**

1. **A list is an ordinary union.** As for `Option`, nothing a program can see sets it apart, except how the second case is written.
2. **`List` is the type and `list` the alias,** by the decision of set 58. The chapters write `list<` 30 times in 11 chapters and `List<` 5 times in 3.
3. **`[1; 2; 3]` and `[]` are not lists.** This is the question of the set.
4. **The second case has no name but `::`.** The chapters call it `Cons` in layout tables. No program in them writes `Cons x xs`.
5. **Two terms, "cons expression" and "cons pattern".** Each has a written form of its own. Changed with the decision: the cons pattern was entered as a kind of union case pattern, and is now a kind of pattern, because it also matches an array.
6. **The rule of set 53 that a case name starts with an upper-case letter binds a program.** `::` is supplied by the implementation, so the rule does not reach it.
7. **`::` groups to the right, and where it stands among the other operators is left to the grammar set.**

**Left to later sets.**

- `List.of [ … ]`, with arrays.
- `h :: t` as a pattern for an array or a view, which the chapters also give, and `CCS8522` for a pattern that could be either. With arrays.
- The functions `List.map`, `List.head` and the rest. They are definitions in a module.
- Where a list is held: the arena, the cell that every empty list is, and what a heap-free target refuses. That is the representation layer.

**Found in the chapters, not resolved.**

- **The chapters write a list both ways.** `expressions.md`: a list is made "explicitly via … `Empty`, … `head :: tail` …, or explicit conversion `List.of [ e1; ...; en ]`". `patterns.md`: "The empty bracket pattern `[]` does **not** match `list<'T>`". Against that, `native-type-universe.md` §5.3 opens with `let numbers : int list = [1; 2; 3; 4; 5]` and `let empty : int list = []`, and 7 lines in 4 chapters give a bracket form the type `list`. `list-operations-representation.md` matches a list with `| [] -> []` in its model, and its §4 says "the `[]` arm is the `tag = Empty` test".
- `List.of [` is written once in the whole specification, in the sentence that defines it.
- `List.tail` of the empty list "is the empty list" in `list-operations-representation.md` §3.1. `List.head` is refused unless a test for a non-empty list comes before it. Both are for the set that enters those functions.

:::add{key=sec.expressions.lists kind=section parent=ch.expressions after=sec.expressions.option-and-result}
# Lists
The union definition for a list, and the two forms written with `::`.
:::

:::add{key=term.expression.union-case.cons kind=term parent=term.expression.union-case forms="cons expression,cons expressions"}
# cons expression
A [union case expression][term.expression.union-case] of the second case of `List`, written with the case between its two fields: `e1 :: e2`.
:::

:::add{key=term.pattern.cons kind=term parent=term.pattern forms="cons pattern,cons patterns"}
# cons pattern
A [pattern][term.pattern] that separates a first element from the rest: `p1 :: p2`. On a list it is the [union case pattern][term.pattern.union-case] of the case `::`.
:::

:::add{key=rule.list.supplied kind=rule parent=sec.expressions.lists keyword=SHALL binds=term.party.implementation
       subject=term.type.definition.union outcome=term.scope}
The implementation SHALL supply, in [scope][term.scope] throughout every program, the [union][term.type.definition.union] `List<'T>` with two [cases][term.type.definition.union.case] in this order: `Empty`, with no field, and `::`, with a first field of the type `'T` and a second field of the type `List<'T>`.
:::

:::add{key=rule.list.alias-supplied kind=rule parent=sec.expressions.lists keyword=SHALL binds=term.party.implementation
       subject=term.type.definition.abbreviation outcome=term.scope}
The implementation SHALL supply, in [scope][term.scope] throughout every program, the [abbreviation][term.type.definition.abbreviation] `type list<'T> = List<'T>`.
:::

:::add{key=rule.cons.is-case-expression kind=rule parent=sec.expressions.lists keyword=SHALL binds=term.party.implementation
       subject=term.expression.union-case.cons outcome=term.expression.union-case}
The implementation SHALL read the [cons expression][term.expression.union-case.cons] `e1 :: e2` as the [union case expression][term.expression.union-case] of the case `::` whose first field is `e1` and whose second field is `e2`.
:::

:::add{key=rule.cons.groups-right kind=rule parent=sec.expressions.lists keyword=SHALL binds=term.party.implementation
       subject=term.expression.union-case.cons}
The implementation SHALL read `a :: b :: c`, as a [cons expression][term.expression.union-case.cons] and as a [cons pattern][term.pattern.cons], as `a :: (b :: c)`.
:::

:::add{key=rule.pattern.cons.is-case-pattern kind=rule parent=sec.expressions.lists keyword=SHALL binds=term.party.implementation
       subject=term.pattern.cons outcome=term.pattern.union-case}
Where the [static type][term.type.static] of the value matched is made of `List`, the implementation SHALL read the [cons pattern][term.pattern.cons] `p1 :: p2` as the [union case pattern][term.pattern.union-case] of the case `::` whose first pattern is `p1` and whose second pattern is `p2`.
:::
