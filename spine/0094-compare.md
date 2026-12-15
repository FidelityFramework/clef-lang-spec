---
key: spine-0094
title: Spine 94: compare, and the Comparison union
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** `compare` gives a struct union, not an integer. The first draft of this set gave `-1`, `0` or `1`. The project owner asked "What do other languages do?", was shown three groups (an integer of which only the sign is promised; exactly -1, 0 or 1; a type with three values), and said: "Make it a struct union". 

**Decided 2026-12-13:** the union is named `Comparison`, its cases are `Less`, `Equal` and `More`, and a case is written with the type before it. The draft had `Ordering`, `Less`, `Equal`, `Greater`, with a case written alone. The project owner's words: "Can't it be Comparison.Less Comparison.Equal and Comparison.More?" I read the three written forms as the answer to how a case is written, so the union has the `requireQualifiedAccess` trait; a case written alone is not accepted.

The sixty-fifth set of the expression layer. Sets 48, 54, 66 and 75 each left "`hash` and `compare`" for later. Two chapters written for Clef apply `compare`, to walk a tree of keys. This set enters it, and the union it gives. `hash` is not in the language.

```
type Comparison : struct, requireQualifiedAccess = Less | Equal | More
                                    supplied, in scope everywhere (decided)
compare a b
├─ a < b             Comparison.Less
├─ a = b             Comparison.Equal
└─ otherwise         Comparison.More

a case is written with the type before it:  | Comparison.Less -> …     (decided)

hash                 not in the language (decided)
```

Where each entry comes from: `map-representation.md` and `set-representation.md`, which write `let cmp = compare key (mapKey map)`; `type-definitions.md`, "Behavior of Hash, =, and Compare", and its line "a value-layout struct union when declared `type U : struct = | ...`"; sets 48, 53, 54, 58, 74 and 82.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is the `struct` trait? | A type trait: a value of the type is held in place, where it is used | `term.type-trait.struct` |
| What does `compare` give? | A value of the union `Comparison`, which has the three cases `Less`, `Equal`, `More`, in that order, and the traits `struct` and `requireQualifiedAccess` | `rule.comparison-union.supplied` (decided) |
| Is there a function that orders two values in one step? | Yes: `compare` | `rule.compare.supplied` |
| What type has `compare a b`? | `Comparison`. `a` and `b` have one type | `rule.compare.type` |
| Of which types? | Those an ordering can be applied to | `rule.compare.ordered-type` |
| What value? | `Comparison.Less` where `a < b`, `Comparison.Equal` where `a = b`, and `Comparison.More` otherwise | `rule.compare.value` |
| Is a case written alone? | No. It is written `Comparison.Less` | `rule.comparison-union.supplied`: the union has the `requireQualifiedAccess` trait (set 74) (decided) |
| Is there a `hash`? | No (decided) | none |

**In a program.**

```
match compare key (mapKey map) with
| Comparison.Less  -> rebalance (setLeft map (add key value (left map)))
| Comparison.More  -> rebalance (setRight map (add key value (right map)))
| Comparison.Equal -> node key value (left map) (right map) (height map)
```

| Written | Gives |
|---|---|
| `compare 1 2` | `Comparison.Less` |
| `compare "b" "a"` | `Comparison.More` |
| `compare (1, 'x') (1, 'x')` | `Comparison.Equal` |
| `compare [1; 2; 3] [9; 9]` | `Comparison.More`: arrays are ordered by length first (the decision on set 66) |
| the match above, with its three arms | accepted, with nothing to prove: three cases, three arms (set 43) |
| the same match with the `Comparison.Equal` arm left out | refused: the match is not exhaustive |
| `compare a b = Comparison.Less` | a `bool`, the same as `a < b` |
| `\| Less -> …`, the case alone, as a pattern | refused (set 74). `Less` alone names nothing this set supplies |
| `compare a b < 0` | refused: a union is not a number |
| `compare a b + 1` | refused |
| `compare 1 2.0` | refused: two types |
| `compare s1 s2`, two sequences | refused (set 93) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `compare` is total: for two values of an ordered type, exactly one of `a < b`, `a = b`, `b < a` holds | sets 48, 54 and 66; no real is "not a number" (set 47) |
| `Comparison` has equality and an ordering of its own: `Comparison.Less < Comparison.Equal`, and `Comparison.Equal < Comparison.More` | set 54: the cases of a union are ordered as written |
| So `compare (compare a b) Comparison.Equal` is accepted | the same |
| The result cannot be used in arithmetic by mistake | a union is not a number |
| The opposite ordering is `compare b a` | `rule.compare.value` |
| `compare` on a type with `noComparison` is refused | set 75 |
| A program's own case named `Less`, `Equal` or `More` does not collide with these | set 74: a case of this union is not in scope alone |

**Three calls I made.**

1. **`hash` is not entered.** This was the question of the set. The project owner first said "Yes, add hash"; a set was drafted for it; and then: "Actually, you're right, we dont need hash. Get rid of it". Clef has no `hash` function, and it gets no entry, no rule and no diagnostic. The draft is in `withdrawn/0095-hash.md`. The text written for Clef names it beside `compare` and says only that it "deterministically combines" the hashes of the parts. No chapter written for Clef applies it.
2. **The cases are in the order `Less`, `Equal`, `More`,** so the union's own ordering agrees with what the names say.
3. **The `struct` trait gets its entry here,** because this definition needs it. The entry says only what the word means. What it changes about how a value is stored, and its form with arguments, `struct(layout = …)`, are for the representation layer.

**Left to later sets.**

- `compare` for a type with the `customComparison` trait. *Settled 2026-12-14 by set 152.*
- What the `struct` trait requires of a definition, and what it changes for a record with mutable fields (set 55 left this open). *Taken up by set 139.*

**Found in the chapters, not resolved.**

- **The word "comparison" now has three uses.** It is the spine's term for `=`, `<` and the like (set 44). In the chapters it is a constraint on a type parameter, `'T : comparison`, written in lower case, which the spine has not entered. And it is this union, `Comparison`. The three are told apart by where they are written and by the capital letter.
- **The chapters use the result of `compare` as an integer,** six times in `map-representation.md` and `set-representation.md`: `if cmp < 0 then … elif cmp > 0 then … else …`. By the decision above each is written as a match, as shown.
- **`type-definitions.md` says a generated comparison returns** "the first non-zero result (or `0` if all fields compare equal)". No chapter says what integer `compare` gives.
- **`type-definitions.md` orders arrays "lexicographic element-wise".** By the decision on set 66 they are ordered by length first. The same line gives reals "IEEE 754 … total comparison semantics"; by set 47 no real is "not a number".

:::add{key=term.type-trait.struct kind=term parent=term.type-trait forms="struct trait"}
# struct trait
The [type trait][term.type-trait] `struct`, written on a [record definition][term.type.definition.record] or a [union definition][term.type.definition.union]: `type T : struct = …`. A [value][term.value] of such a type is held in place, where it is used.
:::

:::add{key=rule.comparison-union.supplied kind=rule parent=sec.expressions.comparison keyword=SHALL binds=term.party.implementation
       subject=term.type.definition.union outcome=term.scope}
The implementation SHALL supply, in [scope][term.scope] throughout every program, the [union][term.type.definition.union] `type Comparison : struct, requireQualifiedAccess = Less | Equal | More`, with its [cases][term.type.definition.union.case] in that order, with the [struct trait][term.type-trait.struct] and with the [requireQualifiedAccess trait][term.type-trait.require-qualified-access].
:::

:::add{key=rule.compare.supplied kind=rule parent=sec.expressions.comparison keyword=SHALL binds=term.party.implementation
       subject=term.comparison.ordering}
The implementation SHALL supply the function `compare`, which gives the [ordering][term.comparison.ordering] of its two arguments as a value of the union `Comparison`.
:::

:::add{key=rule.compare.type kind=rule parent=sec.expressions.comparison keyword=SHALL binds=term.party.implementation
       subject=term.comparison.ordering outcome=term.type.static}
The two arguments of `compare a b` are required to have one [static type][term.type.static], and the implementation SHALL give the result the static type `Comparison`.
:::

:::add{key=rule.compare.ordered-type kind=rule parent=sec.expressions.comparison keyword="SHALL NOT" binds=term.party.program
       subject=term.comparison.ordering raises=diag.comparison.not-comparable}
A program SHALL NOT apply `compare` to arguments of a [static type][term.type.static] that an [ordering][term.comparison.ordering] cannot be applied to.
:::

:::add{key=rule.compare.value kind=rule parent=sec.expressions.comparison keyword=SHALL binds=term.party.implementation
       subject=term.comparison.ordering}
The implementation SHALL give `compare a b` the [value][term.value] `Comparison.Less` where `a < b` is `true`, `Comparison.Equal` where `a = b` is `true`, and `Comparison.More` otherwise.
:::
