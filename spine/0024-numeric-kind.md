---
key: spine-0024
title: Spine 24: numeric kinds, and when two numeric types are the same
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-12:** a numeric type is a numeric kind together with a measure; the two kinds; and "measure", not "dimension", as the word for what is written in the angle brackets. The rules are still proposals.

The second set of the type layer. It says what a numeric type is made of, and so when two of them are the same type.

```
numeric kind                 which sort of number
├─ integer kind   int
└─ real kind      float

measure                      the unit: the m in float<m>; 1 when none is written

static type
└─ numeric type              a numeric kind together with a measure: int, float<m>
```

A numeric type is those two things and nothing else. How many bits a value takes, and how it is represented, are chosen later from the range of values it can have; they are not part of its type. That is the point of the set, and it is why the language has no `int32` or `float32`.

Where each entry comes from: `ntu-types.md` §1, §2.2, §3.1, §6.1 and §9.1; `units-of-measure.md`, the opening and the note "dimensionless is not unscaled".

**"Measure", where the chapter says "dimension".** `ntu-types.md` says three times that "type identity is kind and dimension". In the next paragraph it says `float<km>` and `float<m>` are different types "even where their dimensions agree". `units-of-measure.md` keeps the two apart: a dimension is a quantity such as Length; a measure is a unit such as `m` or `km`, and each measure has a dimension. What is written in the angle brackets is a measure, and it is the measure that must be the same. The entries say "measure". "Dimension" gets its entry with the measures set.

**Three things this set leaves to later sets.**

- `CCS8706`. The numeric chapter says a program that writes `int32` is `CCS8706`. The catalogue says `CCS8706` is "a type name in an annotation that resolves to nothing". So `int32` is refused because no type definition has that name, not by a rule about widths. The rule here binds the implementation: it supplies no such definition. The rule that a program names only types that exist comes with named types.
- `CCS8003` is "Type mismatch" in general. It is entered here because the chapter gives it for `int` against `float`. The general rule comes with inference.
- How a measure is declared, combined and compared belongs to the measures set (`units-of-measure.md`, 55 requirement keywords). This set needs only the word.

**Found in the chapters, not resolved.**

- `ntu-types.md` §9 states its requirements with "MUST" and "MUST NOT", nine times. The rest of the specification uses "SHALL".
- It lists `decimal` among "the non-numeric primitives". That is a question for the next set.
- Its list of related chapters describes one as "F# to native type mappings".

:::add{key=sec.types.numeric kind=section parent=ch.types after=sec.types.meanings}
# Numeric types
What a numeric type is made of, and when two are the same.
:::

:::add{key=term.numeric-kind kind=term parent=sec.types.numeric forms="numeric kind,numeric kinds"}
# numeric kind
Which sort of number a type is for. There are two.
:::

:::add{key=term.numeric-kind.integer kind=term parent=term.numeric-kind forms="integer kind"}
# integer kind
The [numeric kind][term.numeric-kind] of whole numbers. It is written `int`.
:::

:::add{key=term.numeric-kind.real kind=term parent=term.numeric-kind after=term.numeric-kind.integer forms="real kind"}
# real kind
The [numeric kind][term.numeric-kind] of numbers that can have a fraction. It is written `float`.
:::

:::add{key=term.measure kind=term parent=sec.types.numeric after=term.numeric-kind forms="measure,measures,unit of measure,units of measure"}
# measure
The unit a number is counted in, such as `m` or `m/s`. It is written in angle brackets after the numeric kind: `float<m>`. The measure `1` means no unit.
:::

:::add{key=term.type.static.numeric kind=term parent=term.type.static forms="numeric type,numeric types"}
# numeric type
A [static type][term.type.static] that is a [numeric kind][term.numeric-kind] together with a [measure][term.measure]: `int`, `float<m>`.
:::

:::add{key=diag.CCS8003 kind=diagnostic parent=sec.types.numeric code=CLEF3049}
# CCS8003
Two types that are required to be the same are not.
:::

:::add{key=diag.CCS8040 kind=diagnostic parent=sec.types.numeric after=diag.CCS8003 code=CLEF3050}
# CCS8040
Two measures that are required to be the same are not.
:::

:::add{key=rule.numeric.same-type kind=rule parent=sec.types.numeric keyword=SHALL binds=term.party.implementation
       subject=term.type.static.numeric}
The implementation SHALL treat two [numeric types][term.type.static.numeric] as the same type where, and only where, their [numeric kinds][term.numeric-kind] are the same and their [measures][term.measure] are the same.
:::

:::add{key=rule.numeric.width-not-in-type kind=rule parent=sec.types.numeric keyword="SHALL NOT" binds=term.party.implementation
       subject=term.type.static.numeric}
The implementation SHALL NOT make the width or the representation chosen for a value part of its [numeric type][term.type.static.numeric].
:::

:::add{key=rule.numeric.no-width-named-type kind=rule parent=sec.types.numeric keyword="SHALL NOT" binds=term.party.implementation
       subject=term.type.definition}
The implementation SHALL NOT supply a [type definition][term.type.definition] whose name states a width or a representation, such as `int32`, `byte` or `float32`.
:::

:::add{key=rule.numeric.unwritten-measure-is-one kind=rule parent=sec.types.numeric keyword=SHALL binds=term.party.implementation
       subject=term.measure}
The implementation SHALL read a [numeric type][term.type.static.numeric] written without a [measure][term.measure] as having the measure `1`.
:::

:::add{key=rule.numeric.literal-kind kind=rule parent=sec.types.numeric keyword=SHALL binds=term.party.implementation
       subject=term.numeric-kind}
The implementation SHALL give an [integer literal][term.lexical-element.token.literal.numeric.integer] a numeric type of the [integer kind][term.numeric-kind.integer], and a [float literal][term.lexical-element.token.literal.numeric.float] one of the [real kind][term.numeric-kind.real].
:::

:::add{key=rule.numeric.kind-mismatch kind=rule parent=sec.types.numeric keyword="SHALL NOT" binds=term.party.program
       subject=term.numeric-kind raises=diag.CCS8003}
A program SHALL NOT supply a value of one [numeric kind][term.numeric-kind] where the other is required.
:::

:::add{key=rule.numeric.measure-mismatch kind=rule parent=sec.types.numeric keyword="SHALL NOT" binds=term.party.program
       subject=term.measure raises=diag.CCS8040}
A program SHALL NOT supply a value of one [measure][term.measure] where a different measure is required.
:::
