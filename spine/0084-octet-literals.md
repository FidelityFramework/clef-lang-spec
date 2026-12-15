---
key: spine-0084
title: Spine 84: the type of an octet literal
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** Clef keeps the one-octet literal `'a'B`. The project owner's words: "Yes, keep it". The other calls in this set are proposals in their wording.

The fifty-sixth set of the expression layer. Set 19 entered the octet literal as a token, and set 25 gave every other literal of text its type. The octet literal has had none. This set gives it one.

```
octet literal
├─ "abc"B     array<int>     the integers of its characters, in order: [97; 98; 99]
└─ 'a'B       int            the integer of its character: 97     <- the question
```

Where each entry comes from: set 19 for the token; `expressions.md`, "Simple Constant Expressions", for the type of `"ASCII"B`; set 60 for the array; set 81 for the integer of a character.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What type has `"abc"B`? | `array<int>`, and the array is not a mutable array | `rule.literal.octet.string-type` |
| What value has it? | The array of the integers of its characters, in the order written | the same rule |
| What type has `'a'B`? | `int`, with the measure `1` | `rule.literal.octet.character-type` (decided) |
| What value has it? | The integer of its character | the same rule |

**In a program.**

| Written | Gives |
|---|---|
| `"abc"B` | the same as `[97; 98; 99]` |
| `""B` | the empty array of `int` |
| `"abc"B.[0]` | `97`, with the obligation of set 62 on the place |
| `'a'B` | `97`, the same as `int 'a'` |
| `match b with \| 'a'B -> x \| _ -> y` | accepted: a literal is a constant pattern (set 42). `int 'a'` is an application and cannot be a pattern |
| `"abc"B = [97; 98; 99]` | `true` |
| `"abc"B + "d"B` | refused: `+` is not given to arrays (set 78) |
| `"é"B` | refused: a character above 127 (set 19) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| An octet literal is not text. Nothing of set 68 applies to it | its type is `array<int>`, not `string` |
| It is indexed, sliced, matched and looped over as any array is | sets 60 to 67 |
| Each element is at least 0 | the integer of a character is never negative (set 81) |
| There is no type for one octet | `rule.numeric.no-width-named-type` (set 24). An octet is an `int` whose range is known |

**Three calls I made.**

1. **Clef keeps the one-octet literal `'a'B`.** This was the question of the set, and the answer was yes.
2. **The array of an octet literal is not a mutable array.** It is a constant, as a string literal is.
3. **How the elements are held is not said here.** The chapter adds "settled to i8". That is a representation, and it is chosen from the range.

**Left to later sets.**

- What is recorded as known about the elements: that each is in the range of an octet.
- An array of integers read as text, and text as its octets.

**Found in the chapters, not resolved.**

- **The chapter types only the string form.** "Simple Constant Expressions" lists `"ASCII"B` as `array<int>`. `'a'B` is a token in `lexical-analysis.md` and appears in no table of types and in no example.
- **The chapter's note says "octet-ranged [0, 255], settled to i8".** A signed 8-bit number does not hold 255.
- **Set 19 has both bounds.** Its entry says an octet literal "writes numbers from 0 to 255", and its rule refuses a character above 127. Whether an escape may write 128 to 255 is not said there or in the chapter.
- I searched every chapter for a quoted character or string followed by `B`.

:::add{key=rule.literal.octet.string-type kind=rule parent=sec.types.bool-char-string-unit keyword=SHALL binds=term.party.implementation
       subject=term.lexical-element.token.literal.octet outcome=term.type.static}
The implementation SHALL give an [octet literal][term.lexical-element.token.literal.octet] written from a [string literal][term.lexical-element.token.literal.string], as in `"abc"B`, the [static type][term.type.static] `array<int>`, and as its [value][term.value] the [array][term.array], not a mutable array, of the integers of its characters in the order written.
:::

:::add{key=rule.literal.octet.character-type kind=rule parent=sec.types.bool-char-string-unit keyword=SHALL binds=term.party.implementation
       subject=term.lexical-element.token.literal.octet outcome=term.type.static.numeric}
The implementation SHALL give an [octet literal][term.lexical-element.token.literal.octet] written from a [character literal][term.lexical-element.token.literal.character], as in `'a'B`, the type `int` with the [measure][term.measure] `1`, and as its [value][term.value] the integer of its character.
:::
