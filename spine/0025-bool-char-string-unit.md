---
key: spine-0025
title: Spine 25: the Boolean, character, string and unit types
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-12:** the four types as four static types; no term "primitive type"; and `decimal` left out until a chapter says what it is. The rules are still proposals.

The third set of the type layer. It enters the four types that are not numbers and are not built from other types.

```
static type
├─ numeric type      (decided in set 24)
├─ Boolean type      bool     two values, true and false
├─ character type    char     one Unicode scalar value
├─ string type       string   a sequence of Unicode scalar values
└─ unit type         unit     one value, ()
```

Where each entry comes from: `native-type-universe.md` §2.1, §2.2, §2.5 and §4.1.

**No term "primitive type".** The chapters use the word for two different groups:

| Chapter | What it calls primitive |
|---|---|
| `ntu-types.md` §4 | `bool`, `char`, `string`, `unit`, `decimal`: "the non-numeric primitives" |
| `native-type-universe.md` Part 2 | unit, Boolean, the integer kind, the real kind, character. String is in Part 4, "Reference Types", with arrays |

No rule in either chapter applies to "primitive types" as a group, so nothing needs the word. The four types are entered as four static types, beside the numeric type.

**`decimal` is not entered.** It is named as a type in three places: the list in `ntu-types.md`, a list of unmanaged types in `types-and-type-constraints.md`, and the `%M` format in `expressions.md`. No chapter says what its values are, how one is written, or how it is represented. The only way to write one, the suffix `M`, is refused with `CCS8018`.

**Left to later sets.**

- An octet literal. `'a'B` is a number from 0 to 255 and `"abc"B` is an array of them; they come with ranges and arrays.
- How each type is represented. The chapter gives `bool` one byte and `char` four as tables with no requirement keyword. For numbers the representation is chosen from the range; whether these two are fixed or chosen is not stated as a rule.

**Found in the chapters, not resolved.**

- A surrogate code point: "Attempting to construct such values results in a compile-time or runtime error." It does not say which, it has no requirement keyword, and it names no diagnostic.
- A character literal cannot use the eight-digit escape `\U`. The grammar entered in set 19 follows the chapter, which leaves it out of `char-char`. So a character above U+FFFF can be written directly and cannot be written as an escape. A string literal can use it.
- `native-type-universe.md` is 1 431 lines with 15 requirement keywords. Its sections on unit, Boolean and character have none. Its last 194 lines are appendices comparing Clef with OCaml, F# and Rust.

:::add{key=sec.types.bool-char-string-unit kind=section parent=ch.types after=sec.types.numeric}
# The Boolean, character, string and unit types
The four types that are not numbers and are not built from other types.
:::

:::add{key=term.type.static.boolean kind=term parent=term.type.static after=term.type.static.numeric forms="Boolean type"}
# Boolean type
The [static type][term.type.static] with exactly two values, written `true` and `false`. It is written `bool`.
:::

:::add{key=term.type.static.character kind=term parent=term.type.static after=term.type.static.boolean forms="character type"}
# character type
The [static type][term.type.static] whose values are the Unicode scalar values: the code points U+0000 to U+10FFFF without the surrogates. It is written `char`.
:::

:::add{key=term.type.static.string kind=term parent=term.type.static after=term.type.static.character forms="string type"}
# string type
The [static type][term.type.static] whose values are sequences of Unicode scalar values, held as UTF-8. The empty sequence is a value. It is written `string`.
:::

:::add{key=term.type.static.unit kind=term parent=term.type.static after=term.type.static.string forms="unit type"}
# unit type
The [static type][term.type.static] with exactly one value, written `()`. It is written `unit`.
:::

:::add{key=rule.boolean.number-is-not-boolean kind=rule parent=sec.types.bool-char-string-unit keyword="SHALL NOT" binds=term.party.program
       subject=term.type.static.boolean raises=diag.CCS8003}
A program SHALL NOT supply a value of a [numeric type][term.type.static.numeric] where a value of the [Boolean type][term.type.static.boolean] is required.
:::

:::add{key=rule.character.no-surrogate kind=rule parent=sec.types.bool-char-string-unit keyword="SHALL NOT" binds=term.party.implementation
       subject=term.type.static.character}
The implementation SHALL NOT give the [character type][term.type.static.character] a value from U+D800 to U+DFFF.
:::

:::add{key=rule.string.well-formed-utf8 kind=rule parent=sec.types.bool-char-string-unit keyword="SHALL NOT" binds=term.party.implementation
       subject=term.type.static.string}
The implementation SHALL NOT produce a value of the [string type][term.type.static.string] from bytes that are not well-formed UTF-8.
:::

:::add{key=rule.unit.no-representation kind=rule parent=sec.types.bool-char-string-unit keyword="SHALL NOT" binds=term.party.implementation
       subject=term.type.static.unit}
The implementation SHALL NOT give a value of the [unit type][term.type.static.unit] a representation in the artifact.
:::

:::add{key=rule.literal.text-type kind=rule parent=sec.types.bool-char-string-unit keyword=SHALL binds=term.party.implementation
       subject=term.type.static.string}
The implementation SHALL give a [character literal][term.lexical-element.token.literal.character] the [character type][term.type.static.character], and a [string literal][term.lexical-element.token.literal.string] the [string type][term.type.static.string].
:::
