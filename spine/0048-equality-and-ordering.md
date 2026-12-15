---
key: spine-0048
title: Spine 48: equality and ordering
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** Booleans and unit have an order as well as equality. `false < true` is `true`, and `() < ()` is `false`. So every type entered so far except a function type has both equality and ordering, and a tuple of them can be a key. The rest of the set was not asked about and is treated as accepted.

The twentieth set of the expression layer. Sets 44 and 47 entered comparison for numbers. This set splits it in two and carries it to the other types entered so far. It also grounds "equal to the constant" in set 42 for a constant that is not a number.

```
comparison
├─ equality      a = b    a <> b
└─ ordering      a < b    a <= b    a > b    a >= b
```

Where each entry comes from: `type-definitions.md`, "Equality, Hashing, and Comparison" (lines 1348 to 1487).

**Which types have a comparison.**

| Static type | Equality | Ordering |
|---|---|---|
| numeric | sets 44 and 47 | sets 44 and 47 |
| Boolean | the same value | `false < true` (the question) |
| character | the same scalar value | by scalar value |
| string | the same sequence of scalar values | by the first place where the two differ; a string that ends first is the lesser |
| unit | always `true` | `() < ()` is `false` (the question) |
| tuple | every pair of elements is equal | by the first pair of elements that is not equal |
| function | none | none |

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| May a function be compared? | No. Nor may a tuple with a function in it | `rule.comparison.function-refused` |
| When is `a = b` true for a Boolean, a character, a string or unit? | Where `a` and `b` are the same value | `rule.equality.same-value` |
| When is `a = b` true for a tuple? | Where the elements in each place are equal. Comparing stops at the first pair that is not | `rule.equality.tuple` |
| How are Booleans ordered? | `false < true` | `rule.ordering.boolean` |
| How are characters ordered? | By scalar value | `rule.ordering.character` |
| How are strings ordered? | By the scalar values at the first place where they differ | `rule.ordering.string` |
| How is unit ordered? | `() < ()` is `false` | `rule.ordering.unit` |
| How are tuples ordered? | By the first pair of elements that is not equal | `rule.ordering.tuple` |

**Two entries of set 44 are widened.** Both said "numeric type":

| Entry of set 44 | Was | Is now |
|---|---|---|
| `term.comparison` | "An operation on two numbers of one numeric type that gives a Boolean" | "An operation on two values of one static type that gives a Boolean" |
| `rule.comparison.type` | "… are required to have one numeric type …" | "… are required to have one static type …" |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `(1, x) = (2, y)` evaluates neither `x` nor `y` | `rule.equality.tuple`, and set 45: an element is evaluated when it is demanded |
| `(1, 2) < (1, 3)` and `(1, 2) < (2, 1)` are `true` | `rule.ordering.tuple` |
| `"abc" < "abd"` and `"ab" < "abc"` are `true` | `rule.ordering.string` |
| A constant pattern `'a'`, `"yes"`, `true` or `()` matches where the value is equal to it by this set | set 42 |
| `"a" = 'a'` and `1 = 1.0` are refused | `rule.comparison.type` of set 44: the operands have one static type |

**Five calls I made.**

1. **Comparison is split into equality and ordering.** The two apply to different types once type definitions are entered, where a definition can have one and not the other.
2. **A function has no comparison, and is refused at compile time.** The chapter's one example of it is a union with a function in it.
3. **Strings are ordered by scalar value.** The chapter says "Ordinal UTF-8 byte comparison". For well-formed UTF-8 the two orders are the same, and set 25 defines a string by its scalar values.
4. **Booleans and unit have an order.** This is the question of the set. The chapter's list of what `compare` does names strings, tuples, reals and integers, and leaves both out.
5. **The diagnostic has a name and no code.** The catalogue has `CCS8000`, "An operator's operand is not numeric", and nothing for a type that has no comparison.

**Where the chapters differ.** Line 1485 gives reals "IEEE 754 floating-point equality and total comparison semantics". Set 47 is decided otherwise: a comparison of the real kind has the value it has on the real numbers.

**Left to later sets.**

- Equality and ordering of a type a program defines, and the traits `noEquality`, `noComparison`, `customEquality` and `customComparison`.
- Comparison of a value whose type is a type variable. *Settled 2026-12-13 by set 113: the type variable becomes a generic parameter with an equality or a comparison constraint.*
- `hash` and `compare`. *Settled 2026-12-13:* `compare` is entered with set 94; `hash` is not in the language, by the decision recorded there.
- Arrays, lists and options.

**Found in the chapters, not resolved.**

- The section has no requirement keyword in its 140 lines. It opens "Functional programming in F# frequently involves…", and speaks of struct types, enum types and members named `Equals`, `GetHashCode` and `CompareTo`.
- It never says what equality of two Booleans, two characters or two units is, or how any of them is ordered.

:::add{key=sec.expressions.comparison kind=section parent=ch.expressions after=sec.expressions.scope}
# Equality and ordering
Which values can be compared, and what comparing them gives.
:::

:::add{key=term.comparison.equality kind=term parent=term.comparison forms="equality,equalities"}
# equality
The [comparisons][term.comparison] `a = b` and `a <> b`. `a <> b` is `true` where, and only where, `a = b` is `false`.
:::

:::add{key=term.comparison.ordering kind=term parent=term.comparison after=term.comparison.equality forms="ordering,orderings"}
# ordering
The [comparisons][term.comparison] `a < b`, `a <= b`, `a > b` and `a >= b`. The last three are given by the first and by [equality][term.comparison.equality]: `a <= b` is `true` where `a < b` or `a = b` is, `a > b` where `b < a` is, and `a >= b` where `b <= a` is.
:::

:::add{key=diag.comparison.not-comparable kind=diagnostic parent=sec.expressions.comparison code=CLEF4008}
# Not comparable
A comparison is applied to operands of a type that has none.
:::

:::add{key=rule.comparison.function-refused kind=rule parent=sec.expressions.comparison keyword="SHALL NOT" binds=term.party.program
       subject=term.comparison raises=diag.comparison.not-comparable}
A program SHALL NOT apply a [comparison][term.comparison] to operands whose [static type][term.type.static] is a [function type][term.type.static.function], or a [tuple type][term.type.static.tuple] with an element that a comparison cannot be applied to.
:::

:::add{key=rule.equality.same-value kind=rule parent=sec.expressions.comparison keyword=SHALL binds=term.party.implementation
       subject=term.comparison.equality}
The implementation SHALL give `a = b`, on operands of the [Boolean type][term.type.static.boolean], the [character type][term.type.static.character], the [string type][term.type.static.string] or the [unit type][term.type.static.unit], the value `true` where, and only where, `a` and `b` are the same [value][term.value].
:::

:::add{key=rule.equality.tuple kind=rule parent=sec.expressions.comparison keyword=SHALL binds=term.party.implementation
       subject=term.comparison.equality cond=term.type.static.tuple}
To give `a = b` its value on operands of a [tuple type][term.type.static.tuple], the implementation SHALL compare the elements in each place with `=`, in order, stop at the first pair that is not equal, and give `true` where every pair is equal.
:::

:::add{key=rule.ordering.boolean kind=rule parent=sec.expressions.comparison keyword=SHALL binds=term.party.implementation
       subject=term.comparison.ordering cond=term.type.static.boolean}
The implementation SHALL give `a < b`, on operands of the [Boolean type][term.type.static.boolean], the value `true` where, and only where, `a` is `false` and `b` is `true`.
:::

:::add{key=rule.ordering.character kind=rule parent=sec.expressions.comparison keyword=SHALL binds=term.party.implementation
       subject=term.comparison.ordering cond=term.type.static.character}
The implementation SHALL give `a < b`, on operands of the [character type][term.type.static.character], the value `true` where, and only where, the scalar value of `a` is less than that of `b`.
:::

:::add{key=rule.ordering.string kind=rule parent=sec.expressions.comparison keyword=SHALL binds=term.party.implementation
       subject=term.comparison.ordering cond=term.type.static.string}
The implementation SHALL give `a < b`, on operands of the [string type][term.type.static.string], the value `true` where, and only where, at the first place where the two differ, the scalar value in `a` is less than the one in `b`, or `a` has ended and `b` has not.
:::

:::add{key=rule.ordering.unit kind=rule parent=sec.expressions.comparison keyword=SHALL binds=term.party.implementation
       subject=term.comparison.ordering cond=term.type.static.unit}
The implementation SHALL give `a < b`, on operands of the [unit type][term.type.static.unit], the value `false`.
:::

:::add{key=rule.ordering.tuple kind=rule parent=sec.expressions.comparison keyword=SHALL binds=term.party.implementation
       subject=term.comparison.ordering cond=term.type.static.tuple}
To give `a < b` its value on operands of a [tuple type][term.type.static.tuple], the implementation SHALL compare the elements in each place with `=`, in order, stop at the first pair that is not equal, and give the value that `<` has for that pair; where every pair is equal, it gives `false`.
:::
