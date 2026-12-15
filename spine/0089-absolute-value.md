---
key: spine-0089
title: Spine 89: the absolute value
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** Clef has no `sign` function. The project owner's words: "No sign". It gets no entry, no rule and no diagnostic. The rules for `abs` are proposals in their wording.

The sixtieth set of the expression layer. Set 82 entered `min`, `max` and `clamp` and left `abs` out, saying no chapter applies it. That was wrong: a Clef-specific chapter applies it twice. This set enters it.

```
abs a
├─ type      the numeric type of a, measure included
├─ value     a where a >= 0, and -a otherwise
└─ total     every number has one. No obligation

sign a       not in the language (decided)
```

Where each entry comes from: `incremental-computation.md` §5.2 and §5.3, which write `abs (a - b) < 0.01<celsius>`; set 44 for negation; set 82 for the form of the rules.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Is there a function for the absolute value? | Yes: `abs` | `rule.abs.supplied` |
| What type has `abs a`? | The numeric type of `a`, with its measure | `rule.abs.type` |
| What value? | `a` where `a >= 0` is `true`, and `-a` otherwise | `rule.abs.value` |
| Is it partial? | No | follows; see below |
| Is there a `sign`? | No (decided) | none |

**In a program.**

| Written | Gives |
|---|---|
| `abs (-7)` | `7` |
| `abs 7` | `7` |
| `abs (a - b) < 0.01<celsius>`, with `a` and `b` of the type `float<celsius>` | a `bool`: the two are closer than a hundredth of a degree |
| `abs (a - b) < 0.01`, with the same `a` and `b` | refused: `float<celsius>` is compared with `float` |
| `abs 'a'` | refused: a character is not a number |
| `abs x`, whatever integer `x` is | accepted, with nothing to prove: see below |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `abs` is total on integers. No integer is "too negative" | an integer type names no width (set 24), and the result of an integer operation is exact (`rule.arithmetic.integer-exact`, set 44). The representation of the result is chosen from its range |
| `abs` is total on reals, and exact: nothing is rounded | the negative of a value that a representation holds is held by it too, for both the posit and the IEEE forms |
| `abs a` is never negative | `rule.abs.value` |
| `abs` may be written in a contract | it is pure and total |

**Three calls I made.**

1. **`abs` is entered because a Clef-specific chapter applies it.** It is not in the chapter's table of functions with known ranges, where `min`, `max` and `clamp` are.
2. **It is a function, like `min` and `sqrt`,** and so cannot be applied in a constant expression (set 77 allows only `not`).
3. **`sign` is not entered.** This was the question of the set, and the answer was that Clef has none. No chapter applies it or names it as a function.

**Left to later sets.**

- The range of `abs a`: where `a` is in `[lo, hi]`, what the result is in. This is a fact for the representation layer.
- What `abs` gives for a negative zero, where a representation has one. Signed zero is not entered. *Settled 2026-12-13 by set 95:* a program sees one zero, so `abs` of it is zero.

**Found in the chapters, not resolved.**

- **`abs` is written twice and defined nowhere.** Both are in `incremental-computation.md`, in listings marked `fsharp`. I searched every chapter for the word.
- **Two earlier sets said something false about it,** and are corrected: set 82 said no chapter applies it, and set 49 said `width-inference.md` §7 writes it.

:::add{key=rule.abs.supplied kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.arithmetic.negation}
The implementation SHALL supply the function `abs`, which gives the absolute value of a number.
:::

:::add{key=rule.abs.type kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.arithmetic.negation outcome=term.type.static.numeric}
The argument of `abs` is required to have a [numeric type][term.type.static.numeric], and the implementation SHALL give the result that type.
:::

:::add{key=rule.abs.value kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.arithmetic.negation}
The implementation SHALL give `abs a` the [value][term.value] of `a` where `a >= 0` is `true`, and the value of the [negation][term.arithmetic.negation] `-a` otherwise.
:::
