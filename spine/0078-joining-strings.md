---
key: spine-0078
title: Spine 78: joining two strings
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** `a + b` joins two strings. The project owner's words: "Yes, + joins". The other calls in this set are proposals in their wording.

The fiftieth set of the expression layer. Set 68 says how a string is taken apart: indexed, sliced, matched and looped over. Nothing yet says how one is put together from two. This set enters it.

```
a + b
├─ on two numbers of one numeric type     addition: an arithmetic operation     (set 44)
└─ on two strings                         concatenation: the characters of a, then those of b
```

Where each entry comes from: set 44 for `+`; set 25 for the string type; `expressions.md`, "Interpolated Strings", and one example in `namespace-and-module-signatures.md`.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What type has `a + b` on two strings? | `string` | `rule.concatenation.type` |
| What does it give? | The string that has the scalar values of `a`, in their order, and then those of `b` | `rule.concatenation.value` |
| In what order are the operands evaluated? | Left, then right | the same rule |

**In a program.**

| Written | Gives |
|---|---|
| `"ab" + "cd"` | `"abcd"` |
| `"ab" + ""` | `"ab"` |
| `"a" + "b" + "c"` | `"abc"` |
| `s.[..1] + s.[3..]` | `s` without the character at place 2 |
| `"a" + 1` | refused: the operands are not two strings and not two numbers of one type |
| `"a" + 'b'` | refused: a character is not a string |
| `[1] + [2]` | refused: `+` is not given to arrays |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `(a + b) + c` and `a + (b + c)` are equal strings | `rule.concatenation.value` |
| `a + b` and `b + a` are not equal in general | the same |
| The result is a string like any other: compared, indexed, sliced and matched | sets 48 and 68 |
| Neither operand is changed | a string cannot be changed |

**Four calls I made.**

1. **`+` joins two strings.** This is the question of the set.
2. **"Concatenation" is the term.** It is not an arithmetic operation: set 44 defines those on numbers.
3. **A string and a character are not joined.** A program writes the character as a string, `"b"`.
4. **`+` is not given to arrays,** though set 68 treats a string as an array of characters. An array is joined by a function, with modules.

**Left to later sets.**

- A string with holes, `$"…{e}…"`, which the chapters define by joining.
- A string made from a number, and the functions of a string. *`String.*` functions settled 2026-12-15 by set 219; `String.ofInt` and `String.ofFloat` settled 2026-12-16 by set 237.*
- What joining costs, and where the new string is held.

**Found in the chapters, not resolved.**

- **The text written for Clef joins strings with a function.** "Interpolated Strings": the parts "concatenate left-to-right via `String.concat2`". That name appears once in the chapters and is defined nowhere.
- **`+` on strings is written once,** in `namespace-and-module-signatures.md` line 265: `string index1 + "," + string index2`. The example around it has an `abstract` member, which Clef does not have, so I take the section to be inherited.
- I searched every chapter for a string literal beside `+`, for `^` beside a string literal, and for `String.concat` and `String.append`.

:::add{key=sec.expressions.strings kind=section parent=ch.expressions after=sec.expressions.arrays}
# Strings
What makes a string from other strings.
:::

:::add{key=term.concatenation kind=term parent=sec.expressions.strings forms="concatenation,concatenations"}
# concatenation
The operation `a + b` on two values of the [string type][term.type.static.string]. It gives the string made of the characters of `a` followed by those of `b`.
:::

:::add{key=rule.concatenation.type kind=rule parent=sec.expressions.strings keyword=SHALL binds=term.party.implementation
       subject=term.concatenation outcome=term.type.static.string}
Where both operands of `a + b` have the [static type][term.type.static] `string`, the implementation SHALL read it as a [concatenation][term.concatenation] and give it the [string type][term.type.static.string].
:::

:::relate{from=rule.concatenation.type kind=exception_to to=rule.arithmetic.additive-type}
:::

:::add{key=rule.concatenation.value kind=rule parent=sec.expressions.strings keyword=SHALL binds=term.party.implementation
       subject=term.concatenation}
Where the [value][term.value] of the [concatenation][term.concatenation] `a + b` is [demanded][term.demand], the implementation SHALL demand `a`, then `b`, and give the string that has the scalar values of `a`, in their order, followed by the scalar values of `b`, in their order.
:::
