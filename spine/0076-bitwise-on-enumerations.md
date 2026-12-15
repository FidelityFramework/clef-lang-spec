---
key: spine-0076
title: Spine 76: bitwise operations on an enumeration
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** every enumeration whose constants are integers takes the bitwise operations, with or without the `flags` trait. The set was drafted with the operations given only to an enumeration that has `flags`. Asked which, the project owner first said "Only with flags", and then, seeing what that refuses: "does this mean without flags, you cant do `Access.Read ||| Access.Write`? Because thats not right". The second answer is the decision. The set is rewritten: the rule no longer asks for the trait, and the entry for the trait, the rule that said where it may be written, and its diagnostic are removed. The rest of the set was not asked about and is treated as accepted.

**Decided 2026-12-13:** Clef has no `flags` trait, for now. Asked whether the trait does anything once every enumeration takes the operations, the project owner said: "I dont even know what it did in F#. So maybe yeah we just get rid of it for now." So it is never entered, and `type AccessBits : flags = …` is refused as an unknown trait (set 74, `CCS0041`).

The forty-eighth set of the expression layer. Set 50 gives the bitwise operations to `int` and to nothing else. This set gives four of them to a value of an enumeration.

```
bitwise operation                                                               (set 50)
├─ on two values of type int                                       gives an int
└─ on two values of one enumeration whose constants are integers   gives a value of that enumeration
                             a &&& b     a ||| b     a ^^^ b     ~~~a

type trait                                                                      (set 74)
├─ requireQualifiedAccess                                                       (set 74)
├─ noComparison, noEquality                                                     (set 75)
   (flags is not a trait of the language, for now)
```

Where each entry comes from: `type-definitions.md`, "Type Traits" and "Enum Type Definitions"; sets 50, 57 and 72.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What may be done with two values of one enumeration whose constants are integers? | `&&&`, `\|\|\|` and `^^^`, and `~~~` on one | `rule.enumeration.bitwise` |
| What is the result? | The value of the same enumeration whose integer is the result of the operation on the integers of the operands | the same rule |
| Does the enumeration need the `flags` trait for it? | No | the same rule |

**In a program.** With `type Access = | Read = 1 | Write = 2 | Execute = 4`:

| Written | Gives |
|---|---|
| `Access.Read \|\|\| Access.Write` | the value of `Access` whose integer is 3 |
| `(a &&& Access.Write) = Access.Write` | `true` where `a` has the bit of `Write` |
| `a &&& ~~~Access.Write` | `a` without the bit of `Write` |
| `Access.Read \|\|\| 4` | refused: the operands are not of one type |
| `Access.Read \|\|\| Color.Red` | refused: two enumerations |
| `Access.Read <<< 1` | refused: a shift is not one of the four |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| The result need not be a constant of the enumeration. `Access.Read \|\|\| Access.Write` has the integer 3, which no constant names | set 57: an enumeration is open |
| `enum<Access> 0` is the value with no bit | set 57 |
| `int (a \|\|\| b)` is `int a \|\|\| int b` | `rule.enumeration.bitwise`, and set 72 |
| The operands are demanded left and then right | set 50 |
| `~~~a` has a negative integer | set 50: the complement of a whole number `n` is `-n - 1` |
| An enumeration whose constants are characters takes none of them | the rule asks for integers |

**Three calls I made.**

1. **The `flags` trait is not entered.** This was the question of the set as rewritten, and the answer was that the language does not have it, for now.
2. **Four operations, and no shift.** A shift moves bits by a count, and the count is a number and not a value of the enumeration.
3. **The constants need not be powers of two.** A constant that names two bits, `ReadWrite = 3`, is common.

**Left to later sets.**

- How wide a value of an enumeration is held, and what `~~~a` is in that width.
- A test for one bit that does not go through `&&&` and `=`.

**Found in the chapters, not resolved.**

- **The chapters tie combining to the trait and do not say what it permits.** "Type Traits": `flags` is a "Bit-flag enumeration whose cases may be combined". "Enum Type Definitions": "An enumeration whose cases are combinable bit flags declares the `flags` trait". Neither says an enumeration without it cannot be combined. No chapter combines two constants: I searched every chapter for a qualified constant beside `|||`, `&&&`, `^^^` or `~~~`.
- **The chapters have the trait, and the decision takes it out.** "Type Traits" lists it and gives `type AccessBits : flags = …` as an example.
- **One other chapter names the trait.** `width-inference.md` §8.2 lists "closed `enum`, `flags` enums" among the fields whose bounds are taken from the declaration. I did not read what bounds it gives a `flags` enumeration.
- That passage calls an enumeration closed. Set 57 decided an enumeration is open.

:::add{key=rule.enumeration.bitwise kind=rule parent=sec.expressions.enumerations keyword=SHALL binds=term.party.implementation
       subject=term.type.definition.enumeration outcome=term.type.definition.enumeration}
Where each operand of a [bitwise and][term.bitwise.and], a [bitwise or][term.bitwise.or], an [exclusive or][term.bitwise.exclusive-or] or a [complement][term.bitwise.complement] has the type made of one [enumeration][term.type.definition.enumeration] whose [enumeration constants][term.type.definition.enumeration.constant] are integers, the implementation SHALL give the operation that type, and as its [value][term.value] the one whose integer is the result of the operation on the integers of the operands.
:::

:::relate{from=rule.enumeration.bitwise kind=exception_to to=rule.bitwise.type}
:::
