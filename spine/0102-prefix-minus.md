---
key: spine-0102
title: Spine 102: a minus sign before its operand
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** `a -b`, with space before the minus and none after, is the application of `a` to `-b`. The project owner's words: "Yes, f applied to -1". The other calls in this set are proposals in their wording.

The seventy-third set of the expression layer. Set 17 left open "a minus sign directly before a number", which "needs the precedence of expressions". Set 99 entered that. `-` is the one operator of the language that is written both between two operands and before one, so a program needs a rule for which is meant.

```
a "-" in an expression
├─ nothing it could be subtracted from stands before it       negation      -a    (-a)    x * -a    f (-a)
└─ an operand stands before it
   ├─ a - b      space on both sides                           subtraction
   ├─ a-b        no space on either side                       subtraction
   ├─ a- b       space after only                              subtraction
   └─ a -b       space before only                             negation: a is applied to -b      (decided)
```

Where each entry comes from: `lexical-analysis.md`, "Post-filtering of Adjacent Prefix Tokens"; sets 17, 36, 42, 44 and 99.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| When is `-` a negation? | Where no operand stands before it; and where an operand does, if there is space before the `-` and none after | `rule.minus.negation-where` |
| What is `f -x`? | The application `f (-x)` (decided) | follows |
| What is `f -x y`? | `f (-x) y`: such a negation takes the one operand directly after it | `rule.minus.argument-operand` |
| Is `-3` one literal? | No. It is the negation of the literal `3` | no entry: set 17 has no sign in a numeric literal |
| May a pattern be `-3`? | Yes: a constant pattern may be a `-` directly before a numeric literal | `rule.pattern.constant.negative` |

**In a program.**

| Written | Read as |
|---|---|
| `a - b`, `a-b`, `a- b` | a subtraction |
| `f -1` | `f (-1)` |
| `clamp -1 1 v` | `clamp (-1) 1 v` |
| `f -x y` | `f (-x) y` |
| `f - 1` | a subtraction, which is refused where `f` is a function |
| `i -1`, with `i` a number | `i (-1)`, which is refused: `i` is not a function (set 36) |
| `-f x` | `-(f x)` (set 99) |
| `x - -1` | `x - (-1)` |
| `x * -y` | `x * (-y)` |
| `fib (n-1)` | `fib (n - 1)` |
| `-2 ** 2` | `-(2 ** 2)`, which is `-4`, as `-x ** 2` is `-(x ** 2)` (set 99) |
| `match n with \| -1 -> a \| _ -> b` | a constant pattern that matches the value `-1` |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Reading `a -b` the wrong way is never silent: a number is not a function, and a function is not subtracted | sets 36 and 44 |
| `-3` is a constant expression, so it may be an enumeration constant's value and a literal definition | set 77: a negation is an arithmetic operation |
| `~~~` needs no such rule: it is never written between two operands | set 50 |
| A minus before a literal and a minus before a name read the same way | no merging of `-` with a literal |

**Five calls I made.**

1. **`a -b`, with space before the minus and none after, is the application of `a` to `-b`.** This was the question of the set, and the answer was yes. It is the chapter's rule.
2. **`-3` is not one token.** The chapter merges `-` and an adjacent literal into one. Then `-2 ** 2` would be `(-2) ** 2`, which is `4`, while `-x ** 2` is `-(x ** 2)`. Without merging the two read alike.
3. **A constant pattern may still be negative,** by a rule for patterns, since no operator is applied in a pattern.
4. **A negation written as an argument takes one operand:** a name, a literal or an expression in parentheses. `f -x y` gives `f` two arguments.
5. **No prefix `+`.** The chapter has one. No rule of the spine gives `+a` a meaning.

**Left to later sets.**

- A field or an element after such an operand, `f -p.X`, with the grammar of expressions.
- A negative literal with a measure, `-3<m>`.

**Found in the chapters, not resolved.**

- **The rule is in an inherited section, and Clef's own text relies on it.** `lexical-analysis.md` line 99 lists "`ADJACENT_PREFIX_OP` marking and `-` numeric-literal merging" among what an edit must leave unchanged.
- **The chapter states it on tokens:** "If the token stream contains the adjacent tokens `- token`", with an exception for `a-b`. It does not say in so many words that a space is needed before the `-`; the exception implies it.
- **No chapter writes `f -1` in a program.** I searched for a letter, digit or `)`, a space, and a `-` directly before a letter, digit or `(`. Negative numbers in programs are written `(-1)`, on seven lines in five chapters.

:::add{key=rule.minus.negation-where kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.arithmetic.negation}
The implementation SHALL read a `-` as the operator of a [negation][term.arithmetic.negation] where no operand stands before it, and where an operand stands before it, white space separates the two, and the `-` is written directly before what follows it; and as the operator of a [subtraction][term.arithmetic.subtraction] in every other place.
:::

:::add{key=rule.minus.argument-operand kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.arithmetic.negation outcome=term.expression.application}
Where a [negation][term.arithmetic.negation] is written after an operand, the implementation SHALL take as its operand the one name, literal or expression in parentheses that directly follows the `-`, and read the negation as an argument of an [application][term.expression.application] of the operand before it.
:::

:::add{key=rule.pattern.constant.negative kind=rule parent=sec.expressions.patterns keyword=SHALL binds=term.party.implementation
       subject=term.pattern.constant}
The implementation SHALL read a `-` written directly before a [numeric literal][term.lexical-element.token.literal.numeric] in a [pattern][term.pattern] as a [constant pattern][term.pattern.constant] whose constant is the [negation][term.arithmetic.negation] of the literal.
:::
