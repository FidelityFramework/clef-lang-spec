---
key: spine-0066
title: Spine 66: equality and ordering of arrays and views
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** arrays and views are ordered by length first. The one with fewer elements is less; two with the same number are ordered by the first pair of elements that is not equal. The set was drafted with the order of a dictionary, and `rule.ordering.array` is rewritten. So an array and a list of the same elements are ordered differently: a list is ordered by its elements first (set 54). The rest of the set was not asked about and is treated as accepted.

The thirty-eighth set of the expression layer. Sets 48 and 54 say how numbers, strings, tuples, records and unions are compared. A list is a union, so set 54 covers it. An array and a view are not unions, and nothing yet says how two are compared.

```
comparison                                                    (set 48)
├─ equality        [1; 2] = [1; 2]         the same number of elements, and each pair equal
└─ ordering        [2] < [1; 1]            the one with fewer elements is less;
                   [1; 2] < [1; 3]         with the same number, the first pair that differs decides
```

Where each entry comes from: `type-definitions.md` line 1484; sets 48, 54, 60 and 61.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| When are two arrays, or two views, equal? | Where they have the same number of elements and each element of one equals the element at the same place in the other | `rule.equality.array` |
| Which of two is less? | The one with fewer elements. Where they have the same number, the pairs are compared in order and the first pair that is not equal decides | `rule.ordering.array` |
| Can arrays be compared whatever their elements are? | No: the elements must be of a type that can be compared | `rule.comparison.element-refused` |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| An array and a list are ordered differently: `[2] < [1; 1]` is `true`, and `2 :: Empty < 1 :: 1 :: Empty` is `false` | this set, and set 54 for a list |
| Whether one array is less than another of a different length is known without evaluating any element | `rule.ordering.array` |
| `[] < a` for every array `a` that has an element | `rule.ordering.array` |
| An array is not compared with a view, or with a list | set 44: the operands of a comparison have one static type |
| Two mutable arrays are compared by what their elements hold when the comparison is evaluated. They can be equal now and not later | set 40: each read of mutable storage |
| A comparison of mutable arrays reads, so it is evaluated where it is written | set 63 |
| `>`, `<=`, `>=` and `<>` need no rule | set 48: each is written with `<` and `=` |
| An element is evaluated only as far as the comparison needs it: `[1; e] < [2; f]` evaluates neither `e` nor `f`, where both are pure and read none | the rules stop at the first pair that is not equal |

**Four calls I made.**

1. **Ordering is by the elements first, as in a dictionary.** This was the question of the set, and the answer was length first.
2. **Equality compares the number of elements before any element.** No program can tell, except that two arrays of different lengths are known to differ without any element being evaluated.
3. **A mutable array is compared by what it holds.** Nothing asks whether two names stand for the same array. For a record with a mutable field, set 54 says the same.
4. **A view is compared as an array is.** A view compared with a view of another array is equal where their elements are.

**Left to later sets.**

- Comparing an array with a view of the same element type.
- `hash` and `compare`. *Settled 2026-12-13:* `compare` is entered with set 94; `hash` is not in the language, by the decision recorded there.

**Found in the chapters, not resolved.**

- One line covers this, in a list in `type-definitions.md`: "Lexicographic element-wise structural equality and comparison for arrays, tuples, lists, and options." No chapter says what is done where one array is the start of another.
- In F#, which that section is derived from, two arrays of different lengths are ordered by length before any element is compared, and two lists are not. The line above gives one order for both. The decision is F#'s order.

:::add{key=rule.comparison.element-refused kind=rule parent=sec.expressions.comparison keyword="SHALL NOT" binds=term.party.program
       subject=term.comparison raises=diag.comparison.not-comparable}
A program SHALL NOT apply a [comparison][term.comparison] to operands whose [static type][term.type.static] is the type of an [array][term.array] or a [view][term.view] with elements of a type that a comparison cannot be applied to.
:::

:::add{key=rule.equality.array kind=rule parent=sec.expressions.comparison keyword=SHALL binds=term.party.implementation
       subject=term.comparison.equality cond=term.array}
To give `a = b` its value on two [arrays][term.array] or two [views][term.view], the implementation SHALL give `false` where they have different numbers of elements, and otherwise compare the elements at each place with `=`, in order from the first, stop at the first pair that is not equal, and give `true` where every pair is equal.
:::

:::add{key=rule.ordering.array kind=rule parent=sec.expressions.comparison keyword=SHALL binds=term.party.implementation
       subject=term.comparison.ordering cond=term.array}
To give `a < b` its value on two [arrays][term.array] or two [views][term.view], the implementation SHALL give `true` where `a` has fewer elements than `b` and `false` where it has more, and otherwise compare the elements at each place with `=`, in order from the first, stop at the first pair that is not equal, and give the value that `<` has for that pair; where every pair is equal, it gives `false`.
:::
