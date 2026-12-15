---
key: spine-0075
title: Spine 75: the traits that take equality and ordering away
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** `noEquality` alone takes away the orderings as well. Asked whether it takes both away or a program must write both traits, the project owner said "Yes, both". That is the set as drafted. The rest of the set was not asked about and is treated as accepted.

The forty-seventh set of the expression layer. Sets 48, 54 and 66 say which types are compared, and set 54 left "the four traits". Set 74 entered what a type trait is. This set enters the two traits that take a comparison away.

```
type trait                                                                      (set 74)
├─ requireQualifiedAccess                                                       (set 74)
├─ noComparison              the type has equality and no ordering:   =  <>
└─ noEquality                the type has no comparison at all

comparison                                                                      (set 48)
├─ equality                  a = b     a <> b
└─ ordering                  a < b     a <= b     a > b     a >= b
```

Where each entry comes from: `type-definitions.md`, "Equality Traits" and "Comparison Traits"; sets 48, 54, 66 and 74.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What does `noComparison` take away? | The orderings | `rule.no-comparison.ordering-refused` |
| What does `noEquality` take away? | Every comparison: the equalities and the orderings | `rule.no-equality.comparison-refused` |
| Is a value ordered that has, inside it, a value of a type with no ordering? | No | `rule.ordering.refused-through-elements` |
| Is a value compared that has, inside it, a value of a type with no equality? | No | sets 48, 54 and 66, as they stand |

**In a program.**

```
type Token  : noComparison = Ident of int | Eof
type Handle : noEquality   = { Id: int }

Ident 1 = Ident 1            // true
Ident 1 < Ident 2            // refused: Token has no ordering
(Ident 1, 2) = (Ident 1, 2)  // true
(Ident 1, 2) < (Ident 1, 3)  // refused: an element has no ordering
h1 = h2                      // refused: Handle has no equality
h1 < h2                      // refused
[h1] = [h2]                  // refused: the elements have no equality
h1.Id = h2.Id                // accepted: two integers
match t with Ident n -> …    // accepted: matching a case is not a comparison
```

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `noEquality` alone takes the orderings away too | `rule.no-equality.comparison-refused`. The question of the set |
| A program may write both, `noEquality, noComparison`, and it means what `noEquality` means | the two rules together |
| Each refusal is the one of set 48, "not comparable" | the rules raise that diagnostic |
| A value of such a type is still matched, bound, passed and made an element | none of those is a comparison |
| A function type is as if it had `noEquality` | set 48 |

**Four calls I made.**

1. **`noEquality` alone takes away the orderings as well.** This is the question of the set.
2. **The traits are entered for what they refuse, and not for what is "generated".** The chapter says no structural equality "is generated". The sets say what `a = b` gives, so a trait says where it is not accepted.
3. **A type variable is left out.** The chapter also says such a type "does not satisfy" the constraints `equality` and `comparison`. Those constraints are not entered.
4. **`customEquality` and `customComparison` are left out.** They need a member the program writes.

**Left to later sets.**

- `customEquality` and `customComparison`. *Settled 2026-12-14 by set 152.*
- The constraints `equality` and `comparison` on a type variable. *Settled 2026-12-13 by set 113: the type variable becomes a generic parameter with an equality or a comparison constraint.*
- `hash` and `compare`. *Settled 2026-12-13:* `compare` is entered with set 94; `hash` is not in the language, by the decision recorded there.

**Found in the chapters, not resolved.**

- **The chapter's list does not allow `noEquality` alone, and its own example writes it.** "Comparison Traits" restricts the combinations to six, among them "`noComparison` on any type" and "`noEquality, noComparison` on any type". `noEquality` alone is not one of them. "Type Traits" gives `type Handle : noEquality` as an example.
- The chapter gives no code for a combination outside its list.
- The chapter says a type defaults to no equality where a field has none. Sets 48, 54 and 66 say the same as a refusal at the comparison.

:::add{key=term.type-trait.no-comparison kind=term parent=term.type-trait forms="noComparison trait"}
# noComparison trait
The [type trait][term.type-trait] `noComparison`. A type whose definition has it has [equality][term.comparison.equality] and no [ordering][term.comparison.ordering].
:::

:::add{key=term.type-trait.no-equality kind=term parent=term.type-trait forms="noEquality trait"}
# noEquality trait
The [type trait][term.type-trait] `noEquality`. A type whose definition has it has no [comparison][term.comparison].
:::

:::add{key=rule.no-comparison.ordering-refused kind=rule parent=sec.expressions.comparison keyword="SHALL NOT" binds=term.party.program
       subject=term.type-trait.no-comparison raises=diag.comparison.not-comparable}
A program SHALL NOT apply an [ordering][term.comparison.ordering] to operands whose [static type][term.type.static] is made of a [type definition][term.type.definition] that has the [noComparison trait][term.type-trait.no-comparison].
:::

:::add{key=rule.no-equality.comparison-refused kind=rule parent=sec.expressions.comparison keyword="SHALL NOT" binds=term.party.program
       subject=term.type-trait.no-equality raises=diag.comparison.not-comparable}
A program SHALL NOT apply a [comparison][term.comparison] to operands whose [static type][term.type.static] is made of a [type definition][term.type.definition] that has the [noEquality trait][term.type-trait.no-equality].
:::

:::add{key=rule.ordering.refused-through-elements kind=rule parent=sec.expressions.comparison keyword="SHALL NOT" binds=term.party.program
       subject=term.comparison.ordering raises=diag.comparison.not-comparable}
A program SHALL NOT apply an [ordering][term.comparison.ordering] to operands whose [static type][term.type.static] is a [tuple type][term.type.static.tuple], a [record type][term.type.definition.record], an [anonymous record type][term.type.static.anonymous-record], a [union type][term.type.definition.union], or the type of an [array][term.array] or a [view][term.view], with an element or a [field][term.field] of a type that an ordering cannot be applied to.
:::
