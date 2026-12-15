---
key: spine-0081
title: Spine 81: a character and its integer
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** Clef has `char n`, and it is refused where the integer is not proved to be a scalar value. The project owner's words: "refused if integer does not discharge range within bounds". The set was drafted with the obligation backstopped, and one row said a `char n` with nothing known of `n` is accepted with a guard. Both are changed: the obligation is a required proof (set 13), for which no guard is defined. By the decision of the same day recorded in set 13, every partial operation is now enforced this way. The other calls in this set are proposals in their wording.

The fifty-third set of the expression layer. Set 25 says a character is a Unicode scalar value. Set 72 writes the integer of an enumeration value `int e`. Nothing yet goes between a character and its scalar value. This set enters both ways.

```
between a character and an integer
├─ int c       from a character to its scalar value       total
└─ char n      from an integer to the character           partial: n is a scalar value
               that has that scalar value                 (0 to 0x10FFFF, without 0xD800 to 0xDFFF)
```

Where each entry comes from: set 25 for the character type; sets 32 and 44 for a partial operation and its obligation; `native-type-universe.md` line 192 for `int c`. No chapter has `char n`.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is `int c`, where `c` is a character? | Its scalar value, of type `int` with the measure `1` | `rule.character.to-integer` |
| What is `char n`, where `n` is an integer? | The character that has that scalar value | `rule.character.from-integer`. The question of the set |
| Does `char n` always give a character? | No. It is partial: only where `n` is a scalar value | `rule.character.from-integer.partial` |
| How is its obligation enforced? | It is a required proof: `char n` is refused where `n` is not proved to be a scalar value. There is no guard | `rule.character.from-integer.required` |

**In a program.**

| Written | Gives |
|---|---|
| `int 'A'` | `65` |
| `char 65` | `'A'` |
| `int c - int 'a'` | the place of a lower-case letter in the alphabet |
| `char (int '0' + d)` | the digit `d` as a character; the obligation is proved where `d` is known to be 0 to 9 |
| `char 0xD800` | refused: a surrogate is not a scalar value, and the argument is known |
| `char (0 - 1)` | refused |
| `char n`, with nothing known of `n` | refused (decided) |
| `if 0 <= n && n < 128 then char n else '?'` | accepted: the premises of the branch prove it |
| `'a' + 1` | refused, as before: a character is not a number. `char (int 'a' + 1)` is `'b'` |
| `int 3.5` | still not entered: a real goes to an integer by `floor`, `ceiling`, `round` or `truncate` (set 49) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `char (int c)` is equal to `c` | the two rules |
| `int (char n)` is equal to `n`, where `char n` has a value | the same |
| `c < d` is `int c < int d` | set 48 orders characters by scalar value |
| `int c` is never negative and never more than 0x10FFFF | set 25 |
| `int` is now entered for an enumeration value and for a character, and for nothing else | sets 72 and this one |

**Four calls I made.**

1. **Clef has `char n`.** This was the question of the set, and the answer was yes. No chapter writes it.
2. **`char n` is partial.** A surrogate, a negative integer and one above 0x10FFFF have no character. By decision the obligation is a required proof, not backstopped as drafted.
3. **The argument of `char` has the measure `1`,** and the result of `int c` has it. A scalar value is a plain number.
4. **These two are not "conversions".** Set 49 uses that word for a function between the two numeric kinds, and supplies five of them. A character is not a number.

**Left to later sets.**

- A function that gives `None` where the integer is not a scalar value.
- An octet and its integer.
- Upper case and lower case, and the other functions of a character.
- What is recorded as known about `int c`: that it is a scalar value.

**Found in the chapters, not resolved.**

- **`int c` is written once,** `native-type-universe.md` line 192. `int` is in no table of functions.
- **The integer of a character has a second name.** `lexical-filtering.md` writes `Char.code c` twice, beside `Char.ToUpper(c)`, which is not Clef naming. I take that section to be inherited.
- **No chapter makes a character from an integer.** I searched every chapter for `char` followed by a digit, a name or a parenthesis, and for `Char.` followed by a name.

:::add{key=rule.character.to-integer kind=rule parent=sec.expressions.conversions keyword=SHALL binds=term.party.implementation
       subject=term.type.static.character outcome=term.type.static.numeric}
The implementation SHALL give `int c`, where the [static type][term.type.static] of `c` is the [character type][term.type.static.character], the [value][term.value] of the type `int` with the [measure][term.measure] `1` that is the scalar value of `c`.
:::

:::add{key=rule.character.from-integer kind=rule parent=sec.expressions.conversions keyword=SHALL binds=term.party.implementation
       subject=term.type.static.character outcome=term.type.static.character}
The argument of `char` is required to have a [numeric type][term.type.static.numeric] of the [integer kind][term.numeric-kind.integer] with the [measure][term.measure] `1`, and the implementation SHALL give `char n` the [value][term.value] of the [character type][term.type.static.character] whose scalar value is the value of `n`.
:::

:::add{key=rule.character.from-integer.partial kind=rule parent=sec.expressions.conversions keyword=SHALL binds=term.party.implementation
       subject=term.partial}
The implementation SHALL treat `char n` as a [partial][term.partial] operation that gives a [value][term.value] where `n` is at least 0 and at most 0x10FFFF and is not from 0xD800 to 0xDFFF.
:::

:::add{key=rule.character.from-integer.required kind=rule parent=sec.expressions.conversions keyword=SHALL binds=term.party.implementation
       subject=term.type.static.character outcome=term.enforcement.static.required}
The implementation SHALL enforce the [obligation][term.obligation] of `char n` as a [required proof][term.enforcement.static.required].
:::
