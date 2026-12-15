---
key: spine-0033
title: Spine 33: premises, and what an arm makes known
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-12:** "premise" is the one word, and no term is entered for "fact"; recording what an arm makes known is required of the implementation, including that the earlier arms were not selected. The rules are still proposals in their wording.

The fifth set of the expression layer. Set 9 defined an obligation as "a proposition at a program point, together with the premises recorded for that point", and used "premise" as a word. This set makes it a term and enters the first source of premises: being inside an arm.

```
premise    a proposition recorded as holding at a program point;
           an obligation at that point is proved from the premises there
```

Where each entry comes from: `erasable-contracts.md` §1 (the row for `check`) and §4 stage 2; `width-inference.md` §2.1; `patterns.md`, "Selected Binding and Guard Order".

**What an arm makes known.** In `match e with | p when g -> x | q -> y`:

| Place | Premises recorded there | Rule |
|---|---|---|
| the pattern guard `g` | the value of `e` matches `p` | `rule.premise.arm.pattern-matched` |
| the body `x` | the value of `e` matches `p`; the value of `g` is `true` | the same, and `rule.premise.arm.guard-true` |
| the body `y` | the value of `e` matches `q`; and it did not match `p`, or the value of `g` was `false` | the same, and `rule.premise.arm.earlier-not-selected` |

**What follows for the other forms, with no further rule.** Set 30 made each of these a match expression.

| Written | Premise |
|---|---|
| `if c then a else b` | in `a`, the value of `c` is `true`; in `b`, it is `false` |
| `a && b` | in `b`, the value of `a` is `true` |
| `a \|\| b` | in `b`, the value of `a` is `false` |

So in `b <> 0 && a / b > 0` the division stands at a point where "the value of `b <> 0` is `true`" is a premise, and the obligation that set 32 gives it, that the divisor is not zero, is proved from it. That is the whole of what the chapter calls "guarded left-to-right definedness".

**Five calls I made.**

1. **One word, "premise".** The chapters say "premise" 153 times, "fact" 199 times and "assume" or "assumption" 84 times, for the same role. Set 9 already says "premise". No term is entered for "fact".
2. **A premise is about a value, not about an expression.** "The value of `c` is `true`" stays true whatever happens afterwards. Whether a later read of mutable storage gives the same value again is a question for the set on mutable storage. Where every name is bound once, there is no such question: by set 29 a bound expression is evaluated once, so the premise holds in the arm even when the body is evaluated later.
3. **Recording these premises is required, not permitted.** If one implementation records them and another does not, the same program is accepted by one and refused by the other.
4. **An arm knows the earlier arms were not selected.** Without it, the last arm of `| _ when x < 0 -> a | _ when x > 0 -> b | _ -> c` knows nothing about `x`.
5. **A rule that a premise must hold.** `rule.premise.only-what-holds` is what makes "proved" in set 9 mean something.

**Left to later sets.**

- The other sources of premises: `require` in the body of its function, `ensure` after a call, a loop `invariant`, a passed `check`, a binding (`let x = e` makes "x is the value of e" known).
- When a premise about mutable storage stops being usable: a write, or a call that can reach the storage.
- What a pattern makes known about the parts it binds, with the kinds of pattern.
- That `term.obligation` should link to this term. The check script does not read `:::alter`.

**Found in the chapters, not resolved.**

- Neither "premise" nor "fact" is defined in any chapter.
- What a condition makes known is stated for integers only, in `width-inference.md` §2.1: "A branch guard establishes a relationship between values." For contracts it is one item in a list (`erasable-contracts.md` §4: "`if`/`match` guards"). For patterns it is the phrase "pattern facts" in `patterns.md`, with no requirement keyword.
- For a match on a value, I found no statement that an arm knows the earlier arms were not selected. For a match on a type, `closed-set-type-constraints.md` tracks what the earlier arms left over (line 357, "Dead Arms").
- "Guard" now has three meanings in the chapters: a run-time check (set 10), the `when` expression of an arm (set 30), and the condition of an `if` ("branch guard", "`if`/`match` guards").

:::add{key=sec.expressions.premises kind=section parent=ch.expressions after=sec.expressions.totality}
# What an arm makes known
The premises recorded inside an arm.
:::

:::add{key=term.premise kind=term parent=sec.placement.standing after=term.obligation forms="premise,premises"}
# premise
A proposition recorded as holding at a program point. An [obligation][term.obligation] at that point is proved from the premises there.
:::

:::add{key=rule.premise.only-what-holds kind=rule parent=sec.placement.standing keyword="SHALL NOT" binds=term.party.implementation
       subject=term.premise}
The implementation SHALL NOT record at a program point a [premise][term.premise] that fails to hold on some execution that reaches that point.
:::

:::add{key=rule.premise.arm.pattern-matched kind=rule parent=sec.expressions.premises keyword=SHALL binds=term.party.implementation
       subject=term.arm outcome=term.premise}
In the [pattern guard][term.pattern-guard] and in the body of an [arm][term.arm], the implementation SHALL record as a [premise][term.premise] that the [value][term.value] of the matched expression matches the [pattern][term.pattern] of the arm.
:::

:::add{key=rule.premise.arm.guard-true kind=rule parent=sec.expressions.premises keyword=SHALL binds=term.party.implementation
       subject=term.pattern-guard outcome=term.premise}
In the body of an [arm][term.arm] that has a [pattern guard][term.pattern-guard], the implementation SHALL record as a [premise][term.premise] that the [value][term.value] of the pattern guard is `true`.
:::

:::add{key=rule.premise.arm.earlier-not-selected kind=rule parent=sec.expressions.premises keyword=SHALL binds=term.party.implementation
       subject=term.arm outcome=term.premise}
In the [pattern guard][term.pattern-guard] and in the body of an [arm][term.arm], the implementation SHALL record as a [premise][term.premise], for each earlier arm of the same [match expression][term.expression.match], that the [value][term.value] of the matched expression did not match the [pattern][term.pattern] of that arm or that the value of its pattern guard was `false`.
:::
