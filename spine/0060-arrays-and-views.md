---
key: spine-0060
title: Spine 60: arrays, views and the cons pattern on an array
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Changed 2026-12-13 with set 68, by decision:** the term "enumerable" now names a string as well as a list, an array and a view.

**Decided 2026-12-13:** in `h :: t` on an array, `h` is the element, with the element's type. The project owner's words: "The element. Mutable if the array is a mutable array `mutable []`". The alternative considered was a view of one element. The set stands as drafted. The second sentence was entered in set 61, and then withdrawn by the project owner the same day: "I change my mind, they should be copies if the scope says that value escapes the safe read frame of the array/value. Otherwise we dont make the copy (cost free)." Set 61 is reworked for that. The rest of the set was not asked about and is treated as accepted.

The thirty-second set of the expression layer. Set 59 was decided: the bracket form is an array, and the pattern `p1 :: p2` separates a head from a tail on a list and on an array. The project owner's words on 2026-12-13: "`::` is also an active pattern that applies to any enumerable (array or list) which separates head from tail. In the case of arrays, it provides a view of the head, and a view of the tail". This set enters the array, the view, and the pattern on them.

```
enumerable                   a value the cons pattern separates into a head and a tail
├─ list                      1 :: 2 :: Empty      List<int>           (set 59)
├─ array                     [1; 2; 3]            array<int>
└─ view                      the rest of an array, without a copy     View<int>

expression
└─ array expression          [ e1; e2; e3 ]       []

pattern
├─ array pattern             [ p1; p2 ]           []
└─ cons pattern              h :: t                                   (set 59)
   on a list                 h is the first element, t the list after it
   on an array or a view     h is the first element, t a view of the rest
```

Where each entry comes from: `expressions.md`, "Array Expressions" and "Evaluating Array Expressions"; `patterns.md`, "Array and View Patterns"; `special-attributes-and-types.md`, "Sanctioned Views and Access Coeffects"; the decision above.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is an array? | A value with a fixed number of elements of one type, in order | `term.array` |
| What is a view? | A value that stands for consecutive elements of an array. Its elements are the array's own | `term.view`, `rule.view.same-elements` |
| What are their types? | `array<'T>` and `View<'T>`, which the implementation supplies | `rule.array.supplied`, `rule.view.supplied` |
| What type has `[ e1; …; en ]`? | `array<T>`, where `T` is the type of the elements | `rule.array-expression.type` |
| Must the elements have one type? | Yes | `rule.array-expression.element-type` (`CCS8003`) |
| What does it make? | An array of `n` elements, `e1` to `en` in that order | `rule.array-expression.makes` |
| What matches `[ p1; …; pn ]`? | An array or a view of exactly `n` elements, each matching its pattern | `rule.pattern.array.matches` |
| What matches `p1 :: p2` on an array or a view? | One with at least one element, whose first element matches `p1` and where a view of the rest matches `p2` | `rule.pattern.cons.on-array` |
| On what may `p1 :: p2` be written? | An enumerable | `rule.pattern.cons.enumerable-only` (`CCS8003`) |

**In a program.**

```
let rec sum (xs: View<int>) : int =
    match xs with
    | [] -> 0
    | h :: t -> h + sum t          // h is an int; t is a View<int>

let firstTwo (a: array<int>) : int =
    match a with
    | [] -> 0
    | [ x ] -> x
    | x :: y :: rest -> x + y      // rest is a View<int>
```

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Evaluating `[ e1; e2 ]` evaluates neither `e1` nor `e2` | set 45: an element is not evaluated for being an element |
| An element of an array is evaluated at most once, whether it is asked for through the array or through a view | set 45, and `rule.view.same-elements` |
| `[]` is an array expression with no element, and the pattern `[]` matches an array or view with none | their entries, with `n` of 0 |
| A match with an arm for `[]` and an arm for `h :: t` is exhaustive | set 43: every array or view has no element or at least one |
| `[1; 2] :: Empty` is a list of arrays, and `1 :: [2; 3]` is refused, `CCS8003` | set 59: as an expression, `::` is a case of `List` |
| `[1; 2; 3]` where a list is required is refused | set 26: `array<int>` and `List<int>` are different types |
| The `t` of a cons pattern on a view is a view of the same array | `rule.pattern.cons.on-array` |

**Eight calls I made.**

1. **On an array, `h` is the first element, with the element's type.** This is the question of the set. Your words are "a view of the head".
2. **"Enumerable" is entered as a term, with three members:** list, array and view. You named list and array. A view is added because the `t` of an array is one, and the pattern has to work on `t`.
3. **"Active pattern" is not entered here.** You called `::` one. The set says directly what `::` matches. When active patterns are entered, `::` is to be stated as one of them.
4. **The type is `array`, in lower case, with no second name.** The chapters write `array<` 91 times in 18 chapters and `Array<` never. This differs from `Option` and `List`.
5. **The type of a view is `View`.** The chapters write `View<` 49 times and `view<` never.
6. **One view type.** The chapters have three: `View`, `ReadOnlyView` and `WriteOnlyView`, which differ in what may be done through them. That is the access layer.
7. **The `t` of a cons pattern on an array is a view and not an array.** So `h :: t` on an array makes no new array.
8. **A view is not a copy,** stated as a rule, because with evaluation at most once a program can see the difference.

**Left to later sets.**

- `mutable [ … ]`, an element of a mutable array as mutable storage, and `a.[i] <- e`.
- Indexing, `a.[i]`, and its obligation; the length of an array as a function; slices.
- Computed arrays: `[ lo .. hi ]` and `[ for … -> … ]`.
- Equality and ordering of arrays and views.
- `List.of`, and `'T[]` and `'T array` as other ways to write the type.
- Read-only and write-only views, and what may be stored through a view (`CCS8020`). *Settled 2026-12-14 by set 145.*
- A cons pattern on a value whose type is not yet known (`CCS8522`), with inference.
- How long a view may be used: an array that goes away while a view of it remains. That is the region layer.

**Found in the chapters, not resolved.**

- **The chapters give `h` the type of the element.** `patterns.md` writes `| h :: t -> h + sumView t` on a `ReadOnlyView<int>`, and describes the head as an element load and the tail as a view.
- "Enumerable" is written once in the specification, in `javascript-boundary.md`. The chapters name the three types each time: "`array<'T>`, `View<'T>`, and `ReadOnlyView<'T>`".
- `expressions.md` says `[ … ]` is `array<'T>` "synonymous with `'T array` and `'T[]`". Set 26 left the bracket form of the type out.
- "Evaluating Array Expressions" writes the expression as `[| e1; ...; en |]`, the delimiter that "Array Expressions" says is deprecated.
- Passing `[ … ]` where a list is expected is "rejected with `CCS0001`" in `expressions.md`. A wrong type is `CCS8003` everywhere else.

:::add{key=sec.expressions.arrays kind=section parent=ch.expressions after=sec.expressions.lists}
# Arrays and views
The array, the view of part of one, and the patterns that match them.
:::

:::add{key=term.enumerable kind=term parent=sec.expressions.arrays forms="enumerable,enumerables"}
# enumerable
A [value][term.value] that a [cons pattern][term.pattern.cons] separates into a first element and the rest: a list, an [array][term.array], a [view][term.view] or a value of the [string type][term.type.static.string].
:::

:::add{key=term.array kind=term parent=sec.expressions.arrays after=term.enumerable forms="array,arrays"}
# array
A [value][term.value] with a fixed number of elements of one type, in order.
:::

:::add{key=term.view kind=term parent=sec.expressions.arrays after=term.array forms="view,views"}
# view
A [value][term.value] that stands for consecutive elements of an [array][term.array]. It is not a copy: its elements are elements of the array.
:::

:::add{key=term.expression.array kind=term parent=term.expression forms="array expression,array expressions"}
# array expression
An [expression][term.expression] that makes an [array][term.array] from its elements: `[ e1; e2; e3 ]`. With no element it is `[]`.
:::

:::add{key=term.pattern.array kind=term parent=term.pattern forms="array pattern,array patterns"}
# array pattern
A [pattern][term.pattern] with one pattern for each element of an [array][term.array] or a [view][term.view]: `[ p1; p2 ]`. With no pattern it is `[]`.
:::

:::add{key=rule.array.supplied kind=rule parent=sec.expressions.arrays keyword=SHALL binds=term.party.implementation
       subject=term.array outcome=term.scope}
The implementation SHALL supply, in [scope][term.scope] throughout every program, a [type definition][term.type.definition] `array<'T>`, whose values are the [arrays][term.array] with elements of the type `'T`.
:::

:::add{key=rule.view.supplied kind=rule parent=sec.expressions.arrays keyword=SHALL binds=term.party.implementation
       subject=term.view outcome=term.scope}
The implementation SHALL supply, in [scope][term.scope] throughout every program, a [type definition][term.type.definition] `View<'T>`, whose values are the [views][term.view] of arrays with elements of the type `'T`.
:::

:::add{key=rule.view.same-elements kind=rule parent=sec.expressions.arrays keyword="SHALL NOT" binds=term.party.implementation
       subject=term.view}
The implementation SHALL NOT make new elements for a [view][term.view]: each element of a view is the element of the [array][term.array] that it stands for.
:::

:::add{key=rule.array-expression.type kind=rule parent=sec.expressions.arrays keyword=SHALL binds=term.party.implementation
       subject=term.expression.array outcome=term.type.static}
The implementation SHALL give the [array expression][term.expression.array] `[ e1; …; en ]` the [static type][term.type.static] `array<T>`, where `T` is the static type of its elements.
:::

:::add{key=rule.array-expression.element-type kind=rule parent=sec.expressions.arrays keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.array raises=diag.CCS8003}
A program SHALL NOT write an [array expression][term.expression.array] with two elements of different [static types][term.type.static].
:::

:::add{key=rule.array-expression.makes kind=rule parent=sec.expressions.arrays keyword=SHALL binds=term.party.implementation
       subject=term.expression.array outcome=term.array}
Where the [value][term.value] of the [array expression][term.expression.array] `[ e1; …; en ]` is [demanded][term.demand], the implementation SHALL give an [array][term.array] of `n` elements, which are `e1` to `en` in that order.
:::

:::add{key=rule.pattern.array.matches kind=rule parent=sec.expressions.arrays keyword=SHALL binds=term.party.implementation
       subject=term.pattern.array}
The implementation SHALL treat the [array pattern][term.pattern.array] `[ p1; …; pn ]` as matched by an [array][term.array] or a [view][term.view] that has exactly `n` elements, each of which matches the pattern in its place.
:::

:::add{key=rule.pattern.cons.on-array kind=rule parent=sec.expressions.arrays keyword=SHALL binds=term.party.implementation
       subject=term.pattern.cons cond=term.array}
Where the [static type][term.type.static] of the value matched is `array<T>` or `View<T>`, the implementation SHALL treat the [cons pattern][term.pattern.cons] `p1 :: p2` as matched by a value that has at least one element, whose first element matches `p1`, and for which a [view][term.view] of its other elements, in their order, matches `p2`.
:::

:::add{key=rule.pattern.cons.enumerable-only kind=rule parent=sec.expressions.arrays keyword="SHALL NOT" binds=term.party.program
       subject=term.pattern.cons raises=diag.CCS8003}
A program SHALL NOT write a [cons pattern][term.pattern.cons] where the [static type][term.type.static] of the value matched is not the type of an [enumerable][term.enumerable].
:::
