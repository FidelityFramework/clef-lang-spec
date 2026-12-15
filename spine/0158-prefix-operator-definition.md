---
key: spine-0158
title: Spine 158: prefix operators that a program defines
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Changed 2026-12-15 with set 207, by decision:** bare single `!` is reserved as the built-in prefix dereference operator `(!) : ref<'T> -> 'T` (`!r` reads `r.contents`); multi-character `!`-prefixed operators other than `!=` (such as `!!`, `!?`) and `~` repetitions other than `~`/`~~~` remain user-definable. The project owner's words: "1".

**Decided 2026-12-14:** Clef allows user-defined prefix unary operators whose spelling starts with `!` (other than `!=`) or consists of two or more `~` characters (other than built-in `~~~`), binding tighter than binary operators and adjacent application. The project owner's words: "1". Set 100 is updated the same day. The alternative considered was dropping user-defined prefix operators. The other calls in this set are proposals in their wording.

The hundred-and-twenty-ninth set of the expression layer. Set 100 entered infix operator definitions (`let (+++) a b = ...`, beginning with one of the eleven infix first characters) and left "A prefix operator that a program defines". In `basic-grammar-elements.md` (lines 237–240, inherited from F#), prefix operators are tokens beginning with `!` (other than `!=`) or repetitions of `~` (`~~`, `~~~~`, etc., excluding reserved `~` and built-in `~~~`). Because Clef has no mutable ref dereference `!x` (unlike F#), `!`-prefixed operators (`!!`, `!?`) and `~`-repeated operators (`~~`) are completely free in prefix position. This set enters them as an exception to set 100's eleven infix first characters.

```
operator definition (set 100)
├─ infix operator a program defines      let (+++) a b = ...   (starts with * / % + - ^ = < > | &)   (set 100)
└─ prefix operator a program defines     let (!!) x = ...      let (~~) x = ...
   ├─ allowed for !OP (except !=) and ~ repetitions (except reserved ~ and built-in ~~~)             (decided)
   │  └─ highest precedence (tighter than function application: f !!x is f ((!!) x))
   └─ or not in Clef (Invariant 8): keep only infix custom operators and ordinary functions          (not chosen)
```

Where each entry comes from: the decision; `basic-grammar-elements.md`, "Categorization of Symbolic Operators" (lines 230–300); sets 16, 20, 44, 99, and 100.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Which prefix operators may a program define? | Any operator token starting with `!` (other than `!=`) or two or more `~` characters (other than built-in `~~~`) | `rule.prefix-operator-definition.allowed` |
| How is one defined and applied? | Defined as `let (op) x = e`; writing `op x` applies `(op) x` | `rule.prefix-operator.is-application` |
| What precedence does a prefix operator have? | Tighter than ordinary binary operators and tighter than function application when written adjacent (`f !!x` is `f ((!!) x)`) | `rule.prefix-operator.precedence` |
| May a program redefine built-in `~~~`, unary `-`, unary `+`, or reserved `~`? | No: `~` is reserved (set 16); `~~~`, `~-`, `~+` are language operators (sets 100 and 151) | set 16 and `rule.prefix-operator-definition.allowed` |

**In a program.**

| Written | Gives |
|---|---|
| `let (!!) x = x * 2 in !!21` | `42` |
| `let (~~) s = String.trim s in ~~" hi "` | `"hi"` |
| `let (!!) x = x + 1 in f !!3` | `f 4` (prefix operator binds tighter than application) |
| `(!!) 21` | `42` (named in parentheses like any operator, set 100) |
| `let (~~~) x = x` | refused: `~~~` is a language operator |
| `let (~) x = x` | refused: `~` is a reserved keyword (set 16) |
| `let (!=) a b = a <> b` | refused: `!=` is not a prefix operator (nor one of the 11 infix starts in set 100) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `rule.prefix-operator-definition.allowed` is an exception to set 100's `rule.operator-definition.first-character` (which restricted operator definitions to the 11 infix first characters) | recorded by `exception_to` below |
| Because Clef has no `!r` dereference operator (mutable storage is read directly by name, set 40), `!` alone is also unused as a language operator; keeping `!` reserved/excluded or allowing `!!` / `!OP` is cleanly controlled by the rule | sets 40 and 100 |
| Unary `-x`, `+x`, and `~~~x` on user types continue to use `static member (~-)`, `(~+)`, `(~~~)` (set 151), not top-level `let (~-)` | set 100 and set 151 |

**Four calls I made.**

1. **Allow `!OP` (other than `!=`) and `~` repetitions (other than `~` and `~~~`) as user-defined prefix operators.** This was the question of the set, and it is decided so.
2. **Exclude `!=`** so C-style `a != b` never silently turns into a prefix operator; `!` and `!OP` otherwise work in prefix position.
3. **Exclude `~~~` (built-in bitwise NOT, set 50) and `~` (reserved keyword, set 16).**
4. **No new term and no new diagnostic.** Uses existing `term.operator-definition` (set 100) and `term.lexical-element.token.operator` (set 14).

**The alternative, not chosen.** Drop user-defined prefix operators from Clef (Invariant 8): keep set 100's rule as-is (only infix operators starting with `* / % + - ^ = < > | &` may be defined by a program; prefix operations are ordinary functions or the built-in `-`, `+`, `~~~` operators).

**Left to later sets.**

- Leading `.` on custom operators (`+.`, `.*`, left from set 100).

**Found in the chapters, not resolved.**

- **`basic-grammar-elements.md` lines 237–240 define `prefix-op` as `~ ~~ ~~~` (any repetition of `~`) and `!OP` (except `!=`),** in a section inherited from F#. No Clef-authored chapter defines a custom prefix operator.

:::add{key=rule.prefix-operator-definition.allowed kind=rule parent=sec.expressions.operators keyword=MAY binds=term.party.program
       subject=term.operator-definition}
A program MAY write an [operator definition][term.operator-definition] for a unary prefix [operator][term.lexical-element.token.operator] whose spelling begins with `!` (other than `!` and `!=`) or consists of two or more `~` characters (other than `~~~`).
:::

:::relate{from=rule.prefix-operator-definition.allowed kind=exception_to to=rule.operator-definition.first-character}
:::

:::add{key=rule.prefix-operator.is-application kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.operator-definition}
Where a program defines a prefix [operator][term.lexical-element.token.operator] `op`, the implementation SHALL treat `op e` as the [application][term.expression.application] `(op) e`.
:::

:::add{key=rule.prefix-operator.precedence kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.operator-definition}
The implementation SHALL bind a prefix [operator][term.lexical-element.token.operator] tighter than every binary operator and tighter than function [application][term.expression.application] when written adjacent to its operand (`f op e` parses as `f ((op) e)`).
:::
