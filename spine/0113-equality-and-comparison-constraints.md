---
key: spine-0113
title: Spine 113: the equality and comparison constraints
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** `let same a b = a = b` is generic, with an equality constraint. The project owner's words: "Yes, with a constraint". The alternative considered was that the program writes the type. The other calls in this set are proposals in their wording.

The eighty-fourth set of the expression layer, and the fourth on inference. Four sets left "comparison of a value whose type is a type variable" (sets 48, 54, 75 and 93). In `let same a b = a = b` the type of `a` cannot be every type, because a function, a sequence and a lazy value are not compared (sets 48, 93 and 97). It need not be one type either: unlike `+`, an equality puts no kind on its operands, so there is nothing to choose as set 111 chose `int`.

```
let same a b = a = b                    what type has a?
├─ a generic parameter with a constraint          'a -> 'a -> bool   when 'a : equality    (decided)
│  ├─ same 1 1, same "a" "b"                       accepted
│  └─ same f g, for two functions                  refused, where same is used
└─ none: refused until the program writes the type

constraint                                                                       (set 27)
├─ member constraint
├─ closed-set constraint
├─ equality constraint       'T : equality        met by a type that an equality can be applied to
└─ comparison constraint     'T : comparison      met by a type that an ordering can be applied to
```

Where each entry comes from: `types-and-type-constraints.md`, "Equality and Comparison Constraints"; `incremental-computation.md` line 100 and `map-representation.md` line 369, for the two constraints in Clef's own chapters; sets 27, 48, 75, 82, 94 and 110.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Is `let same a b = a = b` generic? | Yes, with an equality constraint (decided) | `rule.constraint.equality.inferred` |
| And `let smaller a b = if a < b then a else b`? | Yes, with a comparison constraint | `rule.constraint.comparison.inferred` |
| What may be supplied for a generic parameter with an equality constraint? | A type that an equality can be applied to | `rule.constraint.equality.met` |
| And with a comparison constraint? | A type that an ordering can be applied to | `rule.constraint.comparison.met` |
| What if the type supplied is itself a generic parameter? | It gets the constraint too | the two "inferred" rules |

**In a program.**

| Written | Gives |
|---|---|
| `let same a b = a = b` | `'a -> 'a -> bool`, where `'a` has an equality constraint |
| `same 1 1`, `same "a" "b"` | `true`, `false` |
| `same (fun x -> x) (fun x -> x)` | refused: a function type has no equality (set 48) |
| `same (lazy 1) (lazy 1)` | refused (set 97) |
| `let smaller a b = if a < b then a else b` | `'a -> 'a -> 'a`, where `'a` has a comparison constraint |
| `smaller 3 5`, `smaller "ab" "b"` | `3`, `"ab"` |
| `let sameFirst (a, _) (b, _) = a = b` | the constraint is on the type of the first element only |
| `let sameBoth x y = same x y && same y x` | generic, with an equality constraint: `same` passes its own on |
| `let positive x = x > 0` | `int -> bool`: the literal fixes the type, and nothing is generic |
| `let lessOrSum a b = if a < b then a else a + b` | `int -> int -> int`: the addition makes it `int` (set 111) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `min` and `max` are `'a -> 'a -> 'a`, and `compare` is `'a -> 'a -> Comparison`, each with a comparison constraint | sets 82 and 94 refuse them on a type that has no ordering. That is this constraint |
| A type that meets a comparison constraint meets an equality constraint | set 75: a type with no equality has no ordering |
| `seq<T>`, a lazy value and a function meet neither | sets 93, 97 and 48 |
| A type with the `noComparison` trait meets the equality constraint and not the comparison one | set 75 |
| The refusal is where the generic definition is used, and not inside it | `rule.constraint.equality.met` is on what is supplied |

**Five calls I made.**

1. **The definition is generic, with a constraint.** This was the question of the set, and it is decided so. Nothing else fits: every type is too many, and there is no one type to choose.
2. **The names are the chapters':** "equality constraint" and "comparison constraint". The second is about ordering, and set 94 noted that "comparison" then has three uses. I kept the chapters' word because a program writes `'T : comparison`.
3. **The refusal uses the diagnostic the spine has,** `diag.comparison.not-comparable`. It is the same fault found one step later.
4. **The constraint is entered as the implementation finds it.** How a program writes one, `let same<'T when 'T : equality> …`, comes with generic parameters a program writes on a function.
5. **How it is met is not entered.** The chapter says it is "resolved through SRTP … against the native witness hierarchy". That is the representation layer's.

**Left to later sets.**

- The grammar of the two constraints, and generic parameters a program writes on a function. *Taken up by set 120.*
- A type definition with a constrained generic parameter, such as `Incremental<'T when 'T : equality>`.
- `hash`, which the chapters tie to the equality constraint. Set 95 on `hash` was withdrawn.

**Found in the chapters, not resolved.**

- **Clef's own chapters write both constraints.** `incremental-computation.md` line 100: `type Incremental<'T when 'T : equality> = intrinsic`. `map-representation.md` line 369: "Key comparison SHALL use `compare` function from `'K : comparison` constraint". `observable-computation.md` line 400: "`Observable<'T>` SHALL NOT require `'T : equality`".
- **The chapters write the example of this set with the parameter written out.** `namespaces-and-modules.md` line 257: `let same<'T when 'T : equality>(x : 'T) (y : 'T) = x = y`.
- **The section's two paragraphs disagree on how a type opts out,** as set 27 recorded: one says the `NoEquality` attribute, the next the `noEquality` type trait. The spine has the trait (set 75).
- **The section says the equality constraint is satisfied by "All primitive types (`int`, `float`, `bool`, `string`, etc.)".** The spine agrees, set by set.

:::add{key=term.constraint.equality kind=term parent=term.constraint after=term.constraint.closed-set forms="equality constraint,equality constraints"}
# equality constraint
A [constraint][term.constraint] that is met by a type that an [equality][term.comparison.equality] can be applied to. It is written `'T : equality`.
:::

:::add{key=term.constraint.comparison kind=term parent=term.constraint after=term.constraint.equality forms="comparison constraint,comparison constraints"}
# comparison constraint
A [constraint][term.constraint] that is met by a type that an [ordering][term.comparison.ordering] can be applied to. It is written `'T : comparison`.
:::

:::add{key=rule.constraint.equality.inferred kind=rule parent=sec.expressions.function-definitions keyword=SHALL binds=term.party.implementation
       subject=term.constraint.equality outcome=term.generic-parameter}
Where a [type variable][term.type.static.variable] that [generalization][term.generalization] makes a [generic parameter][term.generic-parameter] is in a type that the definition applies an [equality][term.comparison.equality] to, or supplies for a generic parameter that has an [equality constraint][term.constraint.equality], the implementation SHALL give that generic parameter an equality constraint.
:::

:::add{key=rule.constraint.comparison.inferred kind=rule parent=sec.expressions.function-definitions keyword=SHALL binds=term.party.implementation
       subject=term.constraint.comparison outcome=term.generic-parameter}
Where a [type variable][term.type.static.variable] that [generalization][term.generalization] makes a [generic parameter][term.generic-parameter] is in a type that the definition applies an [ordering][term.comparison.ordering] to, or supplies for a generic parameter that has a [comparison constraint][term.constraint.comparison], the implementation SHALL give that generic parameter a comparison constraint.
:::

:::add{key=rule.constraint.equality.met kind=rule parent=sec.expressions.function-definitions keyword="SHALL NOT" binds=term.party.program
       subject=term.constraint.equality raises=diag.comparison.not-comparable}
A program SHALL NOT supply, by [instantiation][term.instantiation], for a [generic parameter][term.generic-parameter] that has an [equality constraint][term.constraint.equality], a type that an [equality][term.comparison.equality] cannot be applied to.
:::

:::add{key=rule.constraint.comparison.met kind=rule parent=sec.expressions.function-definitions keyword="SHALL NOT" binds=term.party.program
       subject=term.constraint.comparison raises=diag.comparison.not-comparable}
A program SHALL NOT supply, by [instantiation][term.instantiation], for a [generic parameter][term.generic-parameter] that has a [comparison constraint][term.constraint.comparison], a type that an [ordering][term.comparison.ordering] cannot be applied to.
:::
