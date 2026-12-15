---
key: spine-0115
title: Spine 115: unification
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** the type that unification finds does not depend on the order a definition is written in. The project owner's words: "any order".

**Asked first, 2026-12-13:** "If we dont do it in order, then its just confusing or can become exttremely problematic right?" My answer: not for plain types, where order is what confuses, since swapping two lines can change whether a program is accepted. It is a fair worry for a lookup by name, such as `r.dx`, for an operator on a program's own type, and for where a mismatch is reported. The rule here is on the type unification gives, and on none of those three. A lookup by name is set 116. The other calls in this set are proposals in their wording.

The eighty-sixth set of the expression layer, and the sixth on inference. Sets 110 to 114 each say "a type variable that nothing in the definition fixes", and no set says what fixing is. Twenty-four rules require two types to be the same and refuse a mismatch (`CCS8003`). Sets 24 and 26 say when two types are the same, and left "types that become the same through inference". This set is that.

```
a rule requires two types to be the same            if c then a else b: the types of a and b
├─ neither has a variable       they are the same, or it is a mismatch       (sets 24 and 26)
└─ one has a type variable or a measure variable
   └─ unification               each variable gets a type or a measure that makes the two the same
      ├─ no more than that      what the requirement leaves open stays a variable
      ├─ one for every place    a variable has one type wherever it occurs
      ├─ in any order           the types found do not depend on the order written    (decided)
      └─ none exists            it is a mismatch, by the rule that required it
```

Where each entry comes from: `types-and-type-constraints.md` lines 119 to 134; `inference-constraint-solving.md` line 44; sets 24, 26, 30, 36 and 110 to 114.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is fixing a type variable? | Giving it a type, so that two types a rule requires to be the same are the same | `term.unification`, `rule.unification.makes-same` |
| How much is fixed? | No more than the requirement needs | the same rule |
| May one variable have two types? | No | `rule.unification.one-for-every-place` |
| May the types found depend on the order a definition is written in? | No (decided) | `rule.unification.any-order` |
| What if nothing makes the two types the same? | A mismatch, by the rule that required it | no rule here: each of the twenty-four has its own |

**In a program.**

| Written | Gives |
|---|---|
| `fun x -> x + 1.5` | `float -> float`: the two operands of `+` have one type (set 44), so the variable of `x` is `float` |
| `let pick c a b = if c then a else b` | `bool -> 'a -> 'a -> 'a`: the condition is Boolean, and the branches have one type (set 30) |
| `let apply f x = f x` | `('a -> 'b) -> 'a -> 'b`: `f` is a function from the type of `x` (set 36). Nothing fixes more |
| `let f x = (x, x + 1.5)` and `let f x = (x + 1.5, x)` | both `float -> float * float` |
| `let g x = let y = x in y + 1.5` | `float -> float`: the variable of `x` is fixed by a use of `y`, written later |
| `if c then 1 else "a"` | refused: no type is both `int` and `string` |
| `fun x -> x x` | refused: no type is a function type from itself |
| `1.0<m> + 1.0<s>` | refused: two measures, and no variable to fix |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| A definition has one most general type | `rule.unification.makes-same`: "no more than that requires" |
| An annotation is never needed because of where something is written | `rule.unification.any-order` |
| "Nothing in the definition fixes it" (sets 110 to 114) means that unification of the whole definition leaves it a variable | this set |
| A generic parameter is not fixed by a use: each use has variables of its own | set 110, instantiation |

**Five calls I made.**

1. **The order written does not count.** This was the question of the set, and it is decided so. `types-and-type-constraints.md`, in Clef's own words, says the design "maintains principal types throughout type inference". A principal type is one that does not depend on order.
2. **This is not F#.** I ran it: `["ab"] |> List.map (fun s -> s.Length)` is accepted, and `List.map (fun s -> s.Length) ["ab"]` is refused, because F# has to know the type of `s` before it reaches `s.Length`. That is one of the reasons F# programs are written with pipes.
3. **"Unification" is the term,** the usual one, and the chapters use it.
4. **Mismatch stays with each construct.** The spine has twenty-four rules that raise `CCS8003`, each naming what must be the same. This set adds none.
5. **Which record type a field name gives is left out.** In `let f r = r.dx`, nothing but the name `dx` says what `r` is. Set 51 left it, and it is a question about names.

**Left to later sets.**

- `let f r = r.dx`: the type of a record from one field name.
- A type variable that unification of the whole definition leaves, and that is not generalized.
- When two types with measure variables are the same: the chapter's measure equations. *Taken up by set 125.*
- Checking against a type that is already known, which the closed-set chapter calls "bidirectional".

**Found in the chapters, not resolved.**

- **Clef's own passage names unification and principal types.** `types-and-type-constraints.md` lines 128 to 134: type variables take part in "Unification during type checking", and the timing of monomorphization "maintains principal types throughout type inference".
- **The inherited chapters work in order.** `inference-name-resolution.md` line 394: the map of names "is used throughout the processing of expressions and types in a left-to-right order". I have not gone through the four inference chapters for every place where order counts.
- **Measures unify by their equations.** `inference-constraint-solving.md` line 44: "`float<km>` and `float<m>` do not unify".

:::add{key=term.unification kind=term parent=sec.types.meanings forms="unification,unifications"}
# unification
Finding, for the [type variables][term.type.static.variable] and [measure variables][term.measure.variable] in two [static types][term.type.static], types and measures that make the two the same type.
:::

:::add{key=rule.unification.makes-same kind=rule parent=sec.types.meanings keyword=SHALL binds=term.party.implementation
       subject=term.unification outcome=term.type.static}
Where a rule requires two [static types][term.type.static] to be the same type, and a [type variable][term.type.static.variable] or a [measure variable][term.measure.variable] is in either, the implementation SHALL give each such variable a type or a measure that makes the two the same type, by [unification][term.unification], and fix nothing that this does not require.
:::

:::add{key=rule.unification.one-for-every-place kind=rule parent=sec.types.meanings keyword=SHALL binds=term.party.implementation
       subject=term.unification}
The implementation SHALL give a [type variable][term.type.static.variable] or a [measure variable][term.measure.variable] that [unification][term.unification] fixes the same type or measure at every place where the variable occurs.
:::

:::add{key=rule.unification.any-order kind=rule parent=sec.types.meanings keyword="SHALL NOT" binds=term.party.implementation
       subject=term.unification}
The implementation SHALL NOT let the [static type][term.type.static] that [unification][term.unification] gives a name or an [expression][term.expression] depend on the order in which the parts of a definition are written.
:::
