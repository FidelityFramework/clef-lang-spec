---
key: spine-0122
title: Spine 122: type arguments written at a use
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** Clef has the type application, `id<int> 3`. The project owner's words: "Yes, add it". The alternative considered was annotations only. The other calls in this set are proposals in their wording.

The ninety-third set of the expression layer, and the thirteenth on inference. Sets 36 and 120 left type arguments written at a use: `id<int> 3`. At a use, instantiation finds a type for each generic parameter (set 110). Here the program writes them.

```
instantiation                at a use of a name whose definition has generic parameters      (set 110)
├─ found                     id 3              the implementation finds int for 'a
└─ written                   id<int> 3         type application                               (decided)
   ├─ on a name whose definition lists its generic parameters, and on no other
   ├─ one argument for each listed parameter, in the order listed
   ├─ an argument may be _                     pr<int, _> 1 "s"     that one is found
   └─ no trivia between the name and <         id <int> 3 is not a type application
```

Where each entry comes from: `expressions.md`, the form `expr < types >`; `lexical-filtering.md`, "Lexical Analysis of Type Applications"; `closed-set-type-constraints.md` §3.3 and §6 item 2; sets 26, 110, 113 and 120.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Has Clef `id<int> 3`? | Yes (decided) | `term.expression.type-application` |
| What type has `f<T1, …, Tn>`? | The type of the definition of `f`, with each `Ti` in place of the parameter listed in place `i` | `rule.type-application.type` |
| On which names? | Those whose definition lists its generic parameters | `rule.type-application.listed-only` |
| How many arguments? | One for each listed parameter | `rule.type-application.argument-count` |
| When is a `<` after a name the start of type arguments? | Where no trivia comes between, and what follows up to a `>` has the form of type arguments | `rule.type-application.adjacent` |

**In a program.** The definitions are `let id<'a> (x: 'a) = x`, `let id2 x = x`, `let pr<'a, 'b> (x: 'a) (y: 'b) = (x, y)`, `let h<'a, 'b> (x: 'a) = x` and `let k<'a when 'a : equality> (x: 'a) = x`. I ran the F# column.

| Written | Gives | F# |
|---|---|---|
| `id<int> 3` | `3` | the same |
| `id<string> 3` | refused: an integer where a string is required | refused |
| `id<_> 3` | `3`: the argument is found | the same |
| `id2<int> 3` | refused: `id2` lists no generic parameters | accepted, with a warning that it "should not be given explicit type argument(s) because it does not declare its type parameters explicitly" |
| `pr<int> 1 "s"` | refused: one argument for two parameters | refused |
| `pr<int, _> 1 "s"` | `(1, "s")` | the same |
| `h<int, string> 1` | `1`, and `'b` is `string` | the same |
| `h 1` | `1`, and `'b` is the unit type (set 117) | accepted |
| `k<int -> int> (fun x -> x)` | refused: a function has no equality (set 113) | refused |
| `id <int> 3` | not a type application. It is read as comparisons, and refused | refused, as a comparison |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| An argument must have the sort of its parameter | set 26, `rule.argument.sort-matches` |
| An argument must meet the constraints of its parameter | set 113: a type application is an instantiation |
| A type application is the only way to say what an unused parameter is | `h<int, string> 1`. With none written it is the unit type |
| A program can write its arguments because the list has an order | set 120. A definition with no list has generic parameters in no order |
| Inside its own body, a recursive function with a list can be written `show<int> 1` | set 121 |

**Six calls I made.**

1. **Clef has the type application.** This was the question of the set, and the answer was yes. Clef's own chapter relies on it: the listed order "is authoritative for explicit type applications".
2. **The term is "type application",** the usual one, and the chapter's.
3. **Only on a name whose definition lists its parameters.** A definition with no list has its generic parameters found, in no order a program can see. F# accepts and warns.
4. **All or none, with `_` for one to be found.** F# does the same.
5. **On a name only.** The chapter's form is `expr < types >`. Every use in the chapters is on a name.
6. **Two diagnostics with a name and no code.** The catalogue's `CCS8004` is "Type constructor arity mismatch", which is of a type and not of a function.

**The alternative.** No type application. A program then says a type at a use with an annotation: `(id : int -> int) 3`. An unused parameter, as the `'b` of `h`, could then never be said.

**Left to later sets.**

- A type application on a case of a union or on a member.
- A type application with an empty list, `f< >`, which the chapter has.
- `>>` after type arguments, as in `List<List<int>>`, read as two `>`.

**Found in the chapters, not resolved.**

- **Clef's own chapter names it twice.** `closed-set-type-constraints.md` §3.3: "explicit type arguments (`f<...>`)" are "checked immediately at the annotation/application site". §6 item 2: "Declared `<...>` parameter order (including phantom closed-set parameters such as `'Tag`) is authoritative for explicit type applications and specialization keys."
- **How it is recognised is inherited.** `lexical-filtering.md`, "Lexical Analysis of Type Applications": an identifier "followed immediately by a `<` symbol" and a sequence of listed tokens up to "a final `>` token". It has no requirement keyword.
- **No code for type arguments on a function with no list, or for a wrong number of them.**

:::add{key=term.expression.type-application kind=term parent=term.expression forms="type application,type applications"}
# type application
An [expression][term.expression] that writes the types of an [instantiation][term.instantiation]: `f<T1, ..., Tn>`.
:::

:::add{key=diag.type-application.no-list kind=diagnostic parent=sec.expressions.function-definitions code=CLEF4026}
# type arguments with no list
Type arguments are written on a name whose definition lists no generic parameters.
:::

:::add{key=diag.type-application.argument-count kind=diagnostic parent=sec.expressions.function-definitions after=diag.type-application.no-list code=CLEF4025}
# number of type arguments
A type application has a number of arguments different from the number of generic parameters its definition lists.
:::

:::add{key=rule.type-application.type kind=rule parent=sec.expressions.function-definitions keyword=SHALL binds=term.party.implementation
       subject=term.expression.type-application outcome=term.type.static}
The implementation SHALL give the [type application][term.expression.type-application] `f<T1, ..., Tn>` the [static type][term.type.static] of the definition of `f` with each `Ti` in place of the [generic parameter][term.generic-parameter] that the definition lists in place `i`, by [instantiation][term.instantiation].
:::

:::add{key=rule.type-application.listed-only kind=rule parent=sec.expressions.function-definitions keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.type-application raises=diag.type-application.no-list}
A program SHALL NOT write a [type application][term.expression.type-application] on a name whose definition lists no [generic parameters][term.generic-parameter].
:::

:::add{key=rule.type-application.argument-count kind=rule parent=sec.expressions.function-definitions keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.type-application raises=diag.type-application.argument-count}
A program SHALL NOT write a [type application][term.expression.type-application] with a number of arguments different from the number of [generic parameters][term.generic-parameter] that the definition lists.
:::

:::add{key=rule.type-application.adjacent kind=rule parent=sec.expressions.function-definitions keyword=SHALL binds=term.party.implementation
       subject=term.expression.type-application}
In an [expression][term.expression], the implementation SHALL read a `<` after a name as the start of a [type application][term.expression.type-application] only where no [trivia][term.lexical-element.trivia] comes between the two and what follows, up to a `>`, has the form of type arguments.
:::
