---
key: spine-0045
title: Spine 45: the tuple expression, and what making a value evaluates
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** there is one tuple, written `a, b`, with the type `A * B`. `struct (a, b)` and `struct (A * B)` are not part of Clef and get no entry. Checked before deciding: the boundary chapters give a struct tuple no role, and every tuple is already a value with no heap object. The rest of the set was not asked about and is treated as accepted.

The seventeenth set of the expression layer. Set 26 has the tuple type and set 42 the tuple pattern. This set enters the expression that makes a tuple, and with it the rule that the tuple pattern stands on: making a value does not evaluate what it is made of.

```
expression
└─ tuple expression       e1, …, en        makes a tuple; evaluates none of e1 … en
```

Where each entry comes from: `expressions.md`, "Tuple Expressions", "Default Demand and Sharing" (lines 2463 to 2468), the table of "Eager Expressions" (line 550), and "Evaluating Union Cases", "Evaluating Array Expressions" and "Evaluating Record Expressions", which each say the same of their own kind of value.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What type has `e1, …, en`? | The tuple type whose elements are the types of `e1` … `en`, in order | `rule.tuple.type` |
| Does making a value evaluate its elements? | No | `rule.demand.not-evaluated-for-being-an-element` |
| When is an element evaluated? | When its value is first demanded, and once | `rule.demand.element-evaluated-once` |

The second and third rules are stated for every value that has elements, not for the tuple alone. The tuple is the first such value in the spine. A record, a union case and an array come under them when they are entered.

**What follows from earlier sets, with no rule here.**

| Fact | From |
|---|---|
| `let (x, y) = (a, b) in x` evaluates `a` and does not evaluate `b` | sets 35 and 42 |
| `match (a, b) with \| (0, _) -> …` evaluates `a` and does not evaluate `b` | set 42: the constant pattern needs its value, the wildcard pattern nothing |
| `(eager a, b)` evaluates `a` when the tuple is made | set 29: an `eager` expression is evaluated when it is reached |
| A tuple expression is pure and total, whatever its elements are | sets 31 and 32: making it evaluates nothing |
| There is no tuple of one element, and `()` is not a tuple | set 26: a tuple type has two or more elements |

**Four calls I made.**

1. **The rule is general, and sits with the demand rules of set 29.** It is the fourth case beside "bound to a name, passed as an argument or captured by a function". Stated for the tuple alone, it would be stated again for each kind of value.
2. **"Element" is the word,** as in the tuple type of set 26. Set 42 said "part" for the same thing in the tuple pattern; its wording is changed to match.
3. **No term for "outer value".** The chapter uses it for what `eager` demands of a value that has elements. The two rules here say the same without it.
4. **`struct (e1, …, en)` is not entered.** This is the question of the set. The chapter says there is "no distinction" between it and a tuple, and that it is "accepted for source compatibility with managed F#".

**Where the chapters differ from call 4.** A struct tuple or a struct tuple type is written on 21 lines in 9 chapters. `atomic-operations.md` gives five signatures a result of `struct ('T * bool)`, and `discriminated-union-representation.md` writes it on five lines.

**Left to later sets.**

- Records, union cases and arrays, as further values with elements.
- Equality of two tuples.
- How a tuple is laid out, which the chapter's note describes.

**Found in the chapters, not resolved.**

- "Tuple Expressions" has no requirement keyword. It types a tuple with a "pseudo-type `S`" for "structness" that defaults to a reference tuple, and its note then says the two are the same.
- That making a value does not evaluate its elements is said four times, once per kind of value, in the sections on evaluation. It is not said of the tuple.

:::add{key=sec.expressions.tuples kind=section parent=ch.expressions after=sec.expressions.operators}
# Tuples
The expression that makes a tuple, and what making a value evaluates.
:::

:::add{key=term.expression.tuple kind=term parent=term.expression after=term.expression.loop forms="tuple expression,tuple expressions"}
# tuple expression
An [expression][term.expression] that makes a [value][term.value] of a [tuple type][term.type.static.tuple]: `e1, …, en`. Each of `e1` … `en` is an element of the value.
:::

:::add{key=rule.tuple.type kind=rule parent=sec.expressions.tuples keyword=SHALL binds=term.party.implementation
       subject=term.expression.tuple outcome=term.type.static.tuple}
The implementation SHALL give the [tuple expression][term.expression.tuple] `e1, …, en` the [tuple type][term.type.static.tuple] whose elements are the [static types][term.type.static] of `e1` … `en`, in order.
:::

:::add{key=rule.demand.not-evaluated-for-being-an-element kind=rule parent=sec.expressions.evaluation keyword="SHALL NOT" binds=term.party.implementation
       subject=term.demand}
The implementation SHALL NOT evaluate an [expression][term.expression] because it is made an element of a [value][term.value], as each `e` of a [tuple expression][term.expression.tuple] is.
:::

:::add{key=rule.demand.element-evaluated-once kind=rule parent=sec.expressions.evaluation keyword=SHALL binds=term.party.implementation
       subject=term.demand}
The implementation SHALL evaluate an [expression][term.expression] that is an element of a [value][term.value] when the value of that element is first [demanded][term.demand], and use that one result for every later demand of the element.
:::
