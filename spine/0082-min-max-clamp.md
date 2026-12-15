---
key: spine-0082
title: Spine 82: min, max and clamp
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** `clamp lo hi x` is refused where `lo` is not proved to be at most `hi`. Asked whether it is refused or gives `hi`, the project owner said "Refused". The other calls in this set are proposals in their wording.

The fifty-fourth set of the expression layer. Set 48 orders values. This set enters the three functions that choose by that order. One of them matters more in Clef than elsewhere: the chapters say a program that wants to lose part of a number says so with arithmetic, and `clamp` is how it says "saturate".

```
functions that choose by ordering
├─ min a b           the lesser of a and b
├─ max a b           the greater of a and b
└─ clamp lo hi x     x, kept between lo and hi           min hi (max lo x)
```

Where each entry comes from: set 48 for ordering; `width-inference.md` §7 and `ntu-types.md` §6.2 for `clamp` and its definition by `min` and `max`.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What are `min`, `max` and `clamp`? | Functions the implementation supplies | `rule.min-max.supplied` |
| What types do they take? | Arguments of one type, and they give that type | `rule.min-max.type` |
| May the type be any type? | Only one an ordering can be applied to | `rule.min-max.ordered-type` |
| What does `min a b` give? | `a` where `a <= b`, and otherwise `b` | `rule.min.value` |
| What does `max a b` give? | `a` where `a >= b`, and otherwise `b` | `rule.max.value` |
| What does `clamp lo hi x` give? | What `min hi (max lo x)` gives | `rule.clamp.value` |
| What if `lo` is greater than `hi`? | Refused: `clamp` is partial, and `lo <= hi` is a required proof | `rule.clamp.partial`, `rule.clamp.required` (decided) |

**In a program.**

| Written | Gives |
|---|---|
| `min 3 5` | `3` |
| `max "ab" "b"` | `"b"`: strings are ordered (set 48) |
| `clamp 0 255 v` | `v` where it is 0 to 255; `0` below; `255` above |
| `v \|> clamp 0 255` | the same: the value comes last |
| `char (clamp 0 127 n)` | accepted for any `n`: the result is at least 0 and at most 127, which is what the obligation of set 81 asks |
| `clamp 10 0 v` | refused: `lo` is greater than `hi` |
| `clamp lo hi v`, with nothing known of `lo` and `hi` | refused, by the same rule |
| `min 1 2.0` | refused: two types |
| `min f g`, two functions | refused: a function has no ordering |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `min` and `max` are total and have no effect | the two value rules |
| `min a b <= a` and `min a b <= b` | `rule.min.value` |
| `lo <= clamp lo hi x` and `clamp lo hi x <= hi` | `rule.clamp.value`, with `lo <= hi` |
| Each argument is evaluated once | set 29: a bound expression is evaluated once |
| A measure is kept: `min 3<m> 5<m>` is `3<m>` | `rule.min-max.type`: one type in, that type out |

**Four calls I made.**

1. **`clamp` with `lo` greater than `hi` is refused.** This was the question of the set, and the answer was refused.
2. **The three take any type that has an ordering,** not numbers only. The chapters use them on integers only.
3. **`clamp` takes the bounds first and the value last,** as both chapters write it.
4. **`abs` and `sign` are not entered.** I found neither applied in any chapter. *Corrected 2026-12-13 with set 89:* this was wrong for `abs`. `incremental-computation.md` applies it twice, at the start of a line and directly before `(`, two places the search below did not cover. Set 89 enters it.

**Left to later sets.**

- What is recorded as known about the result, and how a range is carried. `width-inference.md` gives `clamp lo hi x` the range `[lo, hi]`.
- `abs`, and the least and greatest of a list or an array.

**Found in the chapters, not resolved.**

- **The chapter's definition and its range disagree where `lo` is greater than `hi`.** `width-inference.md` §7 defines `clamp lo hi x` as `min hi (max lo x)`, which gives `hi`, and gives it the range `[lo, hi]`, which is then empty.
- **`min` and `max` are applied only in that definition.** `clamp` is applied once more, in `ntu-types.md` line 182. No chapter gives any of the three a type.
- I searched every chapter for each of `min`, `max`, `abs`, `clamp` and `sign` applied after `(`, `=`, `|>` or an arithmetic operator.

:::add{key=rule.min-max.supplied kind=rule parent=sec.expressions.comparison keyword=SHALL binds=term.party.implementation
       subject=term.comparison.ordering}
The implementation SHALL supply the functions `min`, `max` and `clamp`, which choose among their arguments by [ordering][term.comparison.ordering].
:::

:::add{key=rule.min-max.type kind=rule parent=sec.expressions.comparison keyword=SHALL binds=term.party.implementation
       subject=term.comparison.ordering outcome=term.type.static}
The arguments of `min a b`, of `max a b` and of `clamp lo hi x` are required to have one [static type][term.type.static], and the implementation SHALL give the result that type.
:::

:::add{key=rule.min-max.ordered-type kind=rule parent=sec.expressions.comparison keyword="SHALL NOT" binds=term.party.program
       subject=term.comparison.ordering raises=diag.comparison.not-comparable}
A program SHALL NOT apply `min`, `max` or `clamp` to arguments of a [static type][term.type.static] that an [ordering][term.comparison.ordering] cannot be applied to.
:::

:::add{key=rule.min.value kind=rule parent=sec.expressions.comparison keyword=SHALL binds=term.party.implementation
       subject=term.comparison.ordering}
The implementation SHALL give `min a b` the [value][term.value] of `a` where `a <= b` is `true`, and the value of `b` otherwise.
:::

:::add{key=rule.max.value kind=rule parent=sec.expressions.comparison keyword=SHALL binds=term.party.implementation
       subject=term.comparison.ordering}
The implementation SHALL give `max a b` the [value][term.value] of `a` where `a >= b` is `true`, and the value of `b` otherwise.
:::

:::add{key=rule.clamp.value kind=rule parent=sec.expressions.comparison keyword=SHALL binds=term.party.implementation
       subject=term.comparison.ordering}
The implementation SHALL give `clamp lo hi x` the [value][term.value] of `min hi (max lo x)`.
:::

:::add{key=rule.clamp.partial kind=rule parent=sec.expressions.comparison keyword=SHALL binds=term.party.implementation
       subject=term.partial}
The implementation SHALL treat `clamp lo hi x` as a [partial][term.partial] operation that gives a [value][term.value] where `lo <= hi` is `true`.
:::

:::add{key=rule.clamp.required kind=rule parent=sec.expressions.comparison keyword=SHALL binds=term.party.implementation
       subject=term.comparison.ordering outcome=term.enforcement.static.required}
The implementation SHALL enforce the [obligation][term.obligation] of `clamp lo hi x` as a [required proof][term.enforcement.static.required].
:::
