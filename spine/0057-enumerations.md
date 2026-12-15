---
key: spine-0057
title: Spine 57: enumerations
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Changed 2026-12-13 with set 88, by decision:** a value written for a constant may also name literal definitions.

**Changed 2026-12-13 with set 77, by decision:** a constant may be written with no value where a header function gives its integer, and a written value may be a constant expression that names earlier constants. The entry for the constant, `rule.enumeration.constant-value` and its diagnostic say so.

**Decided 2026-12-13:** an enumeration is open. The project owner's words: "Enumeration is distinct from unions in this sense. Any integer can be evaluated as an enumeration using `enum<_>`, so you can never assume enumeration is closed. The same is not applicable to unions." The set was drafted closed and is rewritten: `rule.enumeration.closed` is replaced by `rule.enumeration.open`, `enum<E>` is entered, and equality and ordering speak of the integers of the two values. The entry for the enumeration in set 28 is changed to match. The rest of the set was not asked about and is treated as accepted.

The twenty-ninth set of the expression layer. Set 28 entered the enumeration as the fourth kind of type definition, "whose values are named constants". This set enters the constant, how a program names one, and how two are compared.

```
enumeration                  type Access = | Read = 1 | Write = 2      (set 28)
└─ enumeration constant      Read = 1          a name for one integer

written in an expression     Access.Read       always with the type before it
written in a pattern         Access.Read       a constant pattern
from any integer             enum<Access> 7    a value of the type, named or not
```

Where each entry comes from: `type-definitions.md`, "Enum Type Definitions" and line 1486; `special-attributes-and-types.md` line 124; `error-handling.md`, `CCS8530`.

**A union with no fields and an enumeration, side by side.**

| | `type Color = Red \| Green` | `type Color = \| Red = 0 \| Green = 1` |
|---|---|---|
| Kind | union (set 53) | enumeration |
| A value is named | `Red` | `Color.Red` |
| Each value has an integer the program wrote | no | yes |
| Ordered by | the order the cases are written (set 54) | the integers |
| A value outside the names | none: a value is of exactly one case | any integer, by `enum<Color>` |
| A match with an arm for every name | always selects an arm | may select none |

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is an enumeration constant? | A name with an integer or a character, written in an enumeration | `term.type.definition.enumeration.constant` |
| Can two constants of one enumeration have one name? | No | `rule.enumeration.constant-names-differ` |
| What may a constant be given? | An integer literal or a character literal, and all constants of one enumeration the same of the two | `rule.enumeration.constant-value` |
| How is a constant named? | With the name of its enumeration before it: `Access.Read` | `rule.enumeration.constant-qualified` |
| What type has `Access.Read`? | The enumeration type `Access` | `rule.enumeration.constant-type` |
| What is `enum<Access> n`? | The value of the type `Access` whose integer is `n`, for any `n` | `rule.enumeration.from-integer` |
| What type must `n` have? | `int`, or the character type where the constants are characters | `rule.enumeration.from-integer-type` (`CCS8003`) |
| Is every value of the type one of the constants? | No, and the implementation does not take one to be unless it has shown it | `rule.enumeration.open` |
| What matches the pattern `Access.Read`? | A value equal to that constant | `rule.pattern.enumeration-constant` |
| When are two values equal? | Where their integers are equal | `rule.equality.enumeration` |
| Which is less? | The one with the lesser integer | `rule.ordering.enumeration` |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `Read` written alone is refused, `CCS8009` | set 46: nothing gives that name a meaning |
| `Access.Read = 1` is refused | set 44: the operands of a comparison have one static type |
| A match with an arm for every constant and no other arm is not exhaustive. It is a partial operation, and its obligation is a required proof | `rule.enumeration.open`, and set 43 |
| `enum<Access> 7` is a value of `Access` that no pattern naming a constant matches | `rule.enumeration.from-integer` |
| `enum<Access> 1 = Access.Read` is `true` | `rule.equality.enumeration` |
| Every value of a union type is of one of its cases, and nothing makes one that is not | set 53: a case is the only thing that makes a value of a union type |
| `type T = \| B = 2 \| A = 1` has `T.A < T.B`, though `B` is written first | `rule.ordering.enumeration` |
| An enumeration constant has no fields, and so no elements | its entry |

**Seven calls I made.**

1. **An enumeration is closed: its values are its constants and nothing else.** This was the question of the set, and the answer was no. An enumeration is open, and the entries below are rewritten for that.
2. **"Enumeration constant" is the term.** The chapter's section uses "case", "value", "tag" and "constant" for it. Set 28 said "named constants".
3. **A constant is always written with its type before it.** The chapter says every enumeration has the `requireQualifiedAccess` trait. So no pattern is ambiguous between a constant and a variable.
4. **Ordering is by the integers,** and not by the order written. The chapter says "natural … ordering for integral primitives and enumerations". A union is ordered by the order written.
5. **The pattern is a constant pattern,** as a literal is (set 42).
6. **A character can stand where the integer does.** The chapter says so, and requires all constants of one enumeration to be of the same kind.
7. **Two refusals have a name and no code.**

**Left to later sets.**

- Going from a value of an enumeration to its integer.
- The `flags` trait, for constants that are combined with `|||`.
- Whether two constants of one enumeration may have the same integer. With equality by the integers, two such constants would be equal.
- How wide a value of an enumeration is held, and whether that can hold the integer given to `enum<E>`. That is a capacity question, as for every integer. The chapter answers it with `CCS8012`.

**Found in the chapters, not resolved.**

- **The chapters say an enumeration is open, and say it is closed.** "Enum Type Definitions": "enumeration types are fundamentally 'incomplete'", with `enum<Color>(7)` as a `Color` that is none of its constants. That is the decision. `special-attributes-and-types.md` line 124 and the catalogue entry for `CCS8530` speak of "closed enums" and a "non-zero closed enum", which is a type with no value for zero only if it is closed. By the decision there is no such type: `enum<E> 0` is a value of every enumeration `E` whose constants are integers.
- The project owner wrote `enum<_>`, with the type left to be found from where the expression is used. This set writes `enum<E>`. Finding the type is for the set on inference.
- The open paragraph refers to "the `enum` function from the F# library", and says the definition of `unknownColor` "adds the value … to the `Color` enumeration".
- The requirement on the constants is written with "MUST". The rest of the specification uses "SHALL".
- No chapter says whether two constants may have the same integer.

:::add{key=sec.expressions.enumerations kind=section parent=ch.expressions after=sec.expressions.unions}
# Enumerations
The constants of an enumeration, how a program names one, and how two are compared.
:::

:::add{key=term.type.definition.enumeration.constant kind=term parent=term.type.definition.enumeration forms="enumeration constant,enumeration constants"}
# enumeration constant
A name with an integer or a character, written in an [enumeration][term.type.definition.enumeration]: `Read = 1`, or `Read` alone where a header function gives its integer (set 77). It names the [value][term.value] of the enumeration type that has that integer.
:::

:::add{key=diag.enumeration.constant-twice kind=diagnostic parent=sec.expressions.enumerations code=CLEF4019}
# enumeration constant named twice
Two constants of one enumeration have the same name.
:::

:::add{key=diag.enumeration.constant-value kind=diagnostic parent=sec.expressions.enumerations after=diag.enumeration.constant-twice code=CLEF4020}
# enumeration constant is given something else
A constant of an enumeration is given something that is not a constant expression over the constants written before it and literal definitions (sets 77 and 88) or a character literal, or the constants of one enumeration are not all given the same of the two.
:::

:::add{key=rule.enumeration.constant-names-differ kind=rule parent=sec.types.definitions keyword="SHALL NOT" binds=term.party.program
       subject=term.type.definition.enumeration.constant raises=diag.enumeration.constant-twice}
A program SHALL NOT give two [constants][term.type.definition.enumeration.constant] of one [enumeration][term.type.definition.enumeration] the same name.
:::

:::add{key=rule.enumeration.constant-value kind=rule parent=sec.types.definitions keyword="SHALL NOT" binds=term.party.program
       subject=term.type.definition.enumeration.constant raises=diag.enumeration.constant-value}
A program SHALL NOT give an [enumeration constant][term.type.definition.enumeration.constant] anything other than a character literal or a constant expression (set 77) that names only constants written before it in the same enumeration and literal definitions (set 87), an [integer literal][term.lexical-element.token.literal.numeric.integer] being the simplest, or give the constants of one [enumeration][term.type.definition.enumeration] integers for some and characters for others.
:::

:::add{key=rule.enumeration.constant-qualified kind=rule parent=sec.expressions.enumerations keyword=SHALL binds=term.party.implementation
       subject=term.type.definition.enumeration.constant}
The implementation SHALL let an [enumeration constant][term.type.definition.enumeration.constant] be named, as an [expression][term.expression] and as a [pattern][term.pattern], only with the name of its [enumeration][term.type.definition.enumeration] before it, as in `Access.Read`.
:::

:::add{key=rule.enumeration.constant-type kind=rule parent=sec.expressions.enumerations keyword=SHALL binds=term.party.implementation
       subject=term.type.definition.enumeration.constant outcome=term.type.definition.enumeration}
The implementation SHALL give an [enumeration constant][term.type.definition.enumeration.constant] written as an [expression][term.expression] the type made of its [enumeration][term.type.definition.enumeration].
:::

:::add{key=rule.enumeration.from-integer kind=rule parent=sec.expressions.enumerations keyword=SHALL binds=term.party.implementation
       subject=term.type.definition.enumeration}
The implementation SHALL give `enum<E> n`, where `E` is an [enumeration][term.type.definition.enumeration], the [value][term.value] of the type made of `E` whose integer is the value of `n`, whether or not an [enumeration constant][term.type.definition.enumeration.constant] names it.
:::

:::add{key=rule.enumeration.from-integer-type kind=rule parent=sec.expressions.enumerations keyword="SHALL NOT" binds=term.party.program
       subject=term.type.definition.enumeration raises=diag.CCS8003}
A program SHALL NOT apply `enum<E>` to an argument whose [static type][term.type.static] is neither `int` with the [measure][term.measure] `1`, where the constants of `E` are integers, nor the [character type][term.type.static.character], where they are characters.
:::

:::add{key=rule.enumeration.open kind=rule parent=sec.expressions.enumerations keyword="SHALL NOT" binds=term.party.implementation
       subject=term.type.definition.enumeration}
The implementation SHALL NOT take a [value][term.value] of a type made of an [enumeration][term.type.definition.enumeration] to be one of its [enumeration constants][term.type.definition.enumeration.constant] unless it has shown that it is.
:::

:::add{key=rule.pattern.enumeration-constant kind=rule parent=sec.expressions.enumerations keyword=SHALL binds=term.party.implementation
       subject=term.pattern.constant}
The implementation SHALL read an [enumeration constant][term.type.definition.enumeration.constant] written as a [pattern][term.pattern] as a [constant pattern][term.pattern.constant], which a [value][term.value] equal to that constant matches.
:::

:::add{key=rule.equality.enumeration kind=rule parent=sec.expressions.comparison keyword=SHALL binds=term.party.implementation
       subject=term.comparison.equality cond=term.type.definition.enumeration}
The implementation SHALL give `a = b`, on operands of a type made of an [enumeration][term.type.definition.enumeration], the value `true` where, and only where, the integers of `a` and `b` are equal; a character counts as its scalar value.
:::

:::add{key=rule.ordering.enumeration kind=rule parent=sec.expressions.comparison keyword=SHALL binds=term.party.implementation
       subject=term.comparison.ordering cond=term.type.definition.enumeration}
The implementation SHALL give `a < b`, on operands of a type made of an [enumeration][term.type.definition.enumeration], the value `true` where, and only where, the integer of `a` is less than that of `b`; a character counts as its scalar value.
:::
