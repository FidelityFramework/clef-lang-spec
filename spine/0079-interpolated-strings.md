---
key: spine-0079
title: Spine 79: a string with holes
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Changed 2026-12-14 with set 195, by decision:** the lower plain-decimal threshold in `rule.interpolated-string.real-form` and call 1a is updated from `10^-7` to `10^-6` (`[10^-6, 10^21)`), matching ECMA-262 / JavaScript's actual `Number::toString` bounds across native and JSIR targets. The project owner's words: "1".

**Decided 2026-12-13:** the text of a real number in a hole is the shortest decimal that reads back as the same number. The project owner's words: "Shortest that reads back". Before answering, the project owner asked how it would look under a posit. Computed for a 32-bit posit with the rounding of the 2022 standard: `0.1` is `0.1`, `0.1 + 0.2` is `0.3`, `1.0 / 3.0` is `0.333333334`, and the smallest posit is 8 at the 37th decimal place. So the rule holds under a posit, and the draft needed an exponent. `rule.interpolated-string.real-form` adds one; where it starts is my call. The other calls in this set are proposals in their wording.

The fifty-first set of the expression layer. Set 78 joins two strings. This set enters the expression that writes a string with expressions inside it. The chapters have text written for Clef on it, so the construct is not in doubt; one part of it is defined nowhere, and that is the question.

```
expression
└─ interpolated string        $"N = {n}, done"
   ├─ literal part            N = , and , done         characters, as in a string literal; {{ and }} write { and }
   └─ hole                    {n}                      an expression; its text takes its place

the text of a hole, by its type
├─ string       the string itself
├─ character    the string of that one character
├─ bool         true or false
├─ integer      its decimal digits, with - before a negative one
├─ real         the shortest decimal that reads back as the same number: 0.1, 2.0, 1e30
└─ any other    refused
```

Where each entry comes from: `expressions.md`, "Interpolated String Expressions"; `lexical-analysis.md`, "Interpolated Strings"; set 78 for joining.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What type has an interpolated string? | `string` | `rule.interpolated-string.type` |
| What may a hole be? | An expression whose type is `string`, `char`, `bool` or a numeric type | `rule.interpolated-string.hole-type` |
| What does it give? | The literal parts and the texts of the holes, joined in the order written | `rule.interpolated-string.value` |
| In what order are the holes evaluated? | Left to right, all of them | the same rule |
| What is the text of a hole? | By its type, as in the tree | `rule.interpolated-string.hole-text` |
| What is the text of a real number? | The shortest decimal that reads back as the same number (decided) | `rule.interpolated-string.real-text` |
| How is that decimal written? | With a `.` and a digit on each side; with an exponent where the number is very large or very small | `rule.interpolated-string.real-form` |
| How is a brace written in a literal part? | `{{` and `}}` | `rule.interpolated-string.brace` |

**In a program.**

| Written | Gives |
|---|---|
| `$"N = {n}"`, where `n` is 12 | `"N = 12"` |
| `$"{a}{b}"`, two strings | the same as `a + b` |
| `$"{-3} {true} {'x'}"` | `"-3 true x"` |
| `$"{{{n}}}"`, where `n` is 12 | `"{12}"` |
| `$"abc"` | `"abc"` |
| `$"{s.[0]}"` | the first character of `s`, with the obligation of set 62 on the place |
| `$"{0.1}"` | `"0.1"`, in every format a real may be held in |
| `$"{1e30}"` | `"1e30"` |
| `$"{0.00001}"` | `"0.00001"` |
| `$"{0.0}"` | `"0.0"` |
| `$"{0.1 + 0.2}"` | `"0.30000000000000004"` where the type is held as a 64-bit IEEE number: the sum is not the number `0.3` gives |
| `$"{2.0}"` | `"2.0"` |
| `$"{5.0<m>}"` | `"5.0"`: the measure is not written |
| `$"{(1, 2)}"` | refused: a tuple has no text |
| `$"{Color.Red}"` | refused: an enumeration has no text. `$"{int Color.Red}"` is accepted |
| `$"{[1; 2]}"` | refused |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| An obligation of an expression in a hole stays an obligation | a hole is an expression like any other |
| A hole may contain another interpolated string | the same |
| The result is a string like any other | `rule.interpolated-string.type` |
| A hole is not evaluated twice, and none is skipped | `rule.interpolated-string.value` |
| No type gets a text without a rule saying so | `rule.interpolated-string.hole-type` |

**Six calls I made.**

1. **The text of a real number.** This was the question of the set, and the answer was the shortest that reads back.
1a. **An exponent is written where the number is at least 10^21 or less than 10^-6 in size (confirmed 2026-12-14 with set 195).** Below and above that a plain decimal is mostly zeros. The two bounds are the ones JavaScript uses; no chapter gives any.
1b. **The text depends on the format the type is held in.** `0.1 + 0.2` is `0.3` under a 32-bit posit and `0.30000000000000004` under a 64-bit IEEE format. A program whose output must be the same everywhere needs a function that takes a number of digits.
2. **"Interpolated string" is the term,** as in the chapters and elsewhere. Its parts are the "literal part" and the "hole".
3. **A measure is not written.** `$"{5.0<m>}"` is `"5.0"`. The chapter formats a number with a measure as it does one without.
4. **An integer is written in decimal, with no sign on a positive one and no leading zero.** The chapter names a function, `Format.int`, and does not say what it gives.
5. **The refusal has a name and no code.** The chapter gives `CCS0001`; the spine has used `CCS8003` for two types that differ, and this is neither.
6. **The triple-quoted form `$"""…"""` is left to the lexical layer,** with the tokens. Set 19 did not enter them.

**Left to later sets.**

- An interpolated string read by a module that has the `interpolatedHandler` trait. It waits for modules. *Settled 2026-12-14 by set 182.*
- The tokens and the grammar, and the triple-quoted form. *Settled 2026-12-14 by set 182.*
- A hole with a format after it, `{x:F2}`. No chapter written for Clef has one.
- Functions that give the text of a value of another type.

**Found in the chapters, not resolved.**

- **`Format.int` and `Format.float` are named once each and defined nowhere.** So no chapter says what text a number gets.
- **`introduction.md` puts a list in a hole,** `$"N^2 = {squares}"`, three times, and `{fibs}` once. By `expressions.md` each is refused. I take the introduction to be inherited.
- **The four token productions use `interp-string-char` and `interp-triple-char`,** which are not defined (noted in set 19).
- I read both sections in full, and searched every chapter for `$"` and for `Format.`.

:::add{key=term.expression.interpolated-string kind=term parent=term.expression forms="interpolated string,interpolated strings"}
# interpolated string
An [expression][term.expression] that writes a string with expressions inside it: `$"N = {n}"`. It is made of literal parts and [holes][term.expression.interpolated-string.hole]. A literal part is characters, written as in a [string literal][term.lexical-element.token.literal.string].
:::

:::add{key=term.expression.interpolated-string.hole kind=term parent=term.expression.interpolated-string forms="hole,holes"}
# hole
An [expression][term.expression] written between `{` and `}` in an [interpolated string][term.expression.interpolated-string]. Its text takes its place in the string.
:::

:::add{key=diag.interpolated-string.hole-type kind=diagnostic parent=sec.expressions.strings code=CLEF4052}
# hole of a type that has no text
A hole of an interpolated string has a type other than `string`, `char`, `bool` or a numeric type.
:::

:::add{key=rule.interpolated-string.type kind=rule parent=sec.expressions.strings keyword=SHALL binds=term.party.implementation
       subject=term.expression.interpolated-string outcome=term.type.static.string}
The implementation SHALL give an [interpolated string][term.expression.interpolated-string] the [string type][term.type.static.string].
:::

:::add{key=rule.interpolated-string.hole-type kind=rule parent=sec.expressions.strings keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.interpolated-string.hole raises=diag.interpolated-string.hole-type}
A program SHALL NOT write a [hole][term.expression.interpolated-string.hole] whose [static type][term.type.static] is not the [string type][term.type.static.string], the [character type][term.type.static.character], the [Boolean type][term.type.static.boolean] or a [numeric type][term.type.static.numeric].
:::

:::add{key=rule.interpolated-string.value kind=rule parent=sec.expressions.strings keyword=SHALL binds=term.party.implementation
       subject=term.expression.interpolated-string}
Where the [value][term.value] of an [interpolated string][term.expression.interpolated-string] is [demanded][term.demand], the implementation SHALL demand each of its [holes][term.expression.interpolated-string.hole] once, in the order written, and give the string that has the scalar values of its literal parts and of the texts of its holes, in the order written.
:::

:::add{key=rule.interpolated-string.hole-text kind=rule parent=sec.expressions.strings keyword=SHALL binds=term.party.implementation
       subject=term.expression.interpolated-string.hole}
The implementation SHALL treat as the text of a [hole][term.expression.interpolated-string.hole]: for a string, that string; for a character, the string of that one character; for a Boolean, `true` or `false`; and for an integer, its decimal digits with no leading zero, with `-` before them where it is negative.
:::

:::add{key=rule.interpolated-string.real-text kind=rule parent=sec.expressions.strings keyword=SHALL binds=term.party.implementation
       subject=term.expression.interpolated-string.hole}
The implementation SHALL treat as the text of a [hole][term.expression.interpolated-string.hole] of the [real kind][term.numeric-kind.real] the decimal numeral of the fewest digits that gives the same number where it is read as a number of the type of the hole, with `-` before it where the number is negative, and with nothing written for a [measure][term.measure].
:::

:::add{key=rule.interpolated-string.real-form kind=rule parent=sec.expressions.strings keyword=SHALL binds=term.party.implementation
       subject=term.expression.interpolated-string.hole}
The implementation SHALL write the numeral of a [hole][term.expression.interpolated-string.hole] of the [real kind][term.numeric-kind.real] with a `.` and at least one digit on each side of it where the number is zero or its size is at least 10^-6 and less than 10^21, and otherwise as its digits, with a `.` after the first where there is more than one, followed by `e` and the power of ten.
:::

:::add{key=rule.interpolated-string.brace kind=rule parent=sec.expressions.strings keyword=SHALL binds=term.party.implementation
       subject=term.expression.interpolated-string}
In a literal part of an [interpolated string][term.expression.interpolated-string], the implementation SHALL read `{{` as the character `{` and `}}` as the character `}`.
:::
