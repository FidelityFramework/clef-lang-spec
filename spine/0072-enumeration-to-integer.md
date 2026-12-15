---
key: spine-0072
title: Spine 72: from a value of an enumeration to its integer
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** the integer of a value of an enumeration is written `int e`. Asked whether it is written `int e` or another way, the project owner said "Yes, int e". That is the set as drafted. The rest of the set was not asked about and is treated as accepted.

The forty-fourth set of the expression layer. Set 57 says how a value of an enumeration is made from an integer, `enum<E> n`, and left the other direction for later. This set enters it.

```
between an enumeration E and its integers:
   enum<E> n                 from an integer to a value of E          (set 57)
   int e                     from a value of E to its integer         (this set)
```

Where each entry comes from: set 57; `type-definitions.md`, "Enum Type Definitions"; `ffi-boundary.md` line 701 for the one place a chapter writes it.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is `int e`, where `e` is a value of an enumeration? | The integer of that value, of type `int` with the measure `1` | `rule.enumeration.to-integer` |
| And where the constants of the enumeration are characters? | The scalar value of the character | the same rule |

**In a program.** With `type Color = | Red = 0 | Green = 1 | Blue = 2`:

| Written | Gives |
|---|---|
| `int Color.Green` | `1` |
| `int (enum<Color> 7)` | `7` |
| `enum<Color> (int c) = c`, for any `c` of type `Color` | `true` |
| `int Color.Green + 1` | `2` |
| `Color.Green + 1` | not accepted: a value of an enumeration is not a number. I did not look up which rule and code refuse it |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `int e` gives an integer for every value of the enumeration, also one that no constant names | set 57: an enumeration is open, and every value has an integer |
| Going to the integer and back gives an equal value | set 57: two values of an enumeration are equal where their integers are |
| `int a = int b` is `true` where, and only where, `a = b` is | the same |
| The result is used as any `int` is | its type is `int` with the measure `1` |

**Four calls I made.**

1. **It is written `int e`.** This is the question of the set.
2. **This is not a conversion in the sense of set 49.** A conversion there goes from one numeric kind to the other, and there are five and no others. An enumeration is not a number, so set 49 is not changed.
3. **`int` is entered only for a value of an enumeration.** `int 3.5` and `int 'a'` are still not entered: set 49 left `int` as a function for later.
4. **For an enumeration of characters, `int e` gives the scalar value.** That is how set 57 words equality. Going from that integer back to a character is not entered.

**Left to later sets.**

- `int` applied to a number or a character, and a character made from an integer.
- Whether two constants of one enumeration may have the same integer.
- The `flags` trait, and how wide a value of an enumeration is held.

**Found in the chapters, not resolved.**

- **The chapter says it can be done and does not say how.** "Enum Type Definitions": "enumerations can be converted to and from their underlying primitive type representation". It then shows only `enum<Color>(7)`.
- **One chapter writes it.** `ffi-boundary.md` line 701: `FnPtr.invoke gtk_window_new_ptr (int windowType)`, where `windowType` has the type `GtkWindowType`. That type is not defined in the chapter, so it is my reading that it is an enumeration.
- `int` applied as a function is in no table of conversions (recorded in set 49).

:::add{key=rule.enumeration.to-integer kind=rule parent=sec.expressions.enumerations keyword=SHALL binds=term.party.implementation
       subject=term.type.definition.enumeration outcome=term.type.static}
The implementation SHALL give `int e`, where the [static type][term.type.static] of `e` is made of an [enumeration][term.type.definition.enumeration], the [value][term.value] of the type `int` with the [measure][term.measure] `1` that is the integer of the value of `e`; a character counts as its scalar value.
:::
