---
key: spine-0092
title: Spine 92: the arrow in a sequence expression
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** `for p in s -> e` may be written in a sequence expression. The project owner's words: "Yes, in seq too".

The sixty-third set of the expression layer. Set 69 entered `for p in s -> e` in brackets. Set 91 left the same form in a sequence expression for later. This set gives the arrow one meaning wherever an element can be given.

```
for p in s -> e          in element position
├─ in [ … ]              one element for each turn                      (set 69)
└─ in seq { … }          the same, read as for p in s do yield e        (this set, decided)
```

Where each entry comes from: sets 69, 90 and 91; `expressions.md`, "Sequence Expressions", an inherited section, which writes `seq { for x in [ 1; 2; 3 ] -> x + x }`.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is `for p in s -> e` in element position? | The for loop `for p in s do yield e` | `rule.yield.arrow` |
| Does that hold in `seq { … }`? | Yes (decided) | the same rule |
| Does it change what set 69 says for brackets? | No. Both give one element for each turn, in order | follows |

**In a program.**

| Written | Gives |
|---|---|
| `seq { for x in [1; 2; 3] -> x * 2 }` | a sequence of `2`, `4`, `6` |
| `seq { for x in [1; 2; 3] do x * 2 }` | the same, by an implicit yield (set 91) |
| `[ for x in [1; 2] do for y in [10; 20] -> x + y ]` | `[11; 21; 12; 22]` |
| `seq { for x in xs -> log x }`, where `log x` has the type `unit` | a sequence of `()`, one for each `x`: `->` is a written yield |
| `seq { for x in xs do log x }` | a sequence with no elements: an implicit yield is never of the unit type |
| `for x in xs -> e`, outside a sequence expression and brackets | not a form of the language. No entry |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `->` and `do` differ only where `e` has the unit type | `rule.yield.arrow`; `rule.yield.implicit` (set 91) |
| The arrow may be on an inner loop | a loop body is in element position (set 91) |
| The `e` after an arrow in a sequence expression is evaluated in each iteration | the decision on set 90 |

**Two calls I made.**

1. **The arrow is in sequence expressions too.** This was the question of the set, and the answer was yes. No chapter written for Clef writes it there; an inherited section does.
2. **One rule gives the arrow its meaning,** in terms of `yield`. Set 69's rule for brackets stays, and agrees with it.

**Found in the chapters, not resolved.**

- **The arrow in `seq { … }` is written only in an inherited section,** `expressions.md` line 1251. I searched `seq-representation.md`, `seq-operations-representation.md`, `computation-expressions.md`, `incremental-computation.md`, `observable-computation.md` and `lazy-representation.md` for a for loop with an arrow, and found none.

:::add{key=rule.yield.arrow kind=rule parent=sec.expressions.sequences keyword=SHALL binds=term.party.implementation
       subject=term.expression.loop.for outcome=term.expression.yield}
The implementation SHALL treat `for p in s -> e`, written in [element position][term.element-position], as the [for loop][term.expression.loop.for] `for p in s do yield e`, whose body is a [yield expression][term.expression.yield].
:::
