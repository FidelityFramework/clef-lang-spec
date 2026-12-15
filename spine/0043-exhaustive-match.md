---
key: spine-0043
title: Spine 43: the exhaustive match, and function with arms
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Changed 2026-12-13, by decision (recorded in set 13):** every partial operation is refused unless its obligation is proved. The decision of 2026-12-12 below treats a match "as division is". Division is now a required proof, and so is this; the rule is renamed `rule.match.required`. There is no run-time check, and the rule of set 30 for a match with no arm selected is removed.

**Decided 2026-12-12:** a match expression that is not shown to select an arm is treated as division is: its obligation is backstopped. This answers question 5 of the RFC draft for `MatchExhaustive`. The rest of the set was not asked about and is treated as accepted.

The fifteenth set of the expression layer. Set 42 made the one pattern of a `let` and of a parameter irrefutable. This set takes the same question for a match expression, which has several arms: what if no arm is selected?

```
exhaustive      said of a match expression: every value of the matched expression's type
                matches the pattern of an arm that has no pattern guard

function | p1 -> b1 | … | pn -> bn        is        fun x -> match x with | p1 -> b1 | … | pn -> bn
```

Where each entry comes from: `patterns.md`, "Exhausted Match Rules" and lines 599 to 608; `expressions.md`, "Pattern-Matching Expressions and Functions"; `obligation-elision-and-bootstrap.md` line 22; `operation-placement-rfc-draft.md` §7 question 5, which leaves the class of `MatchExhaustive` open.

**A match expression that is not exhaustive is a partial operation.** It gives a value where an arm is selected. Set 32 then takes the obligation, with no rule here: the value matched is one for which an arm is selected.

| Match expression | Exhaustive? | What happens |
|---|---|---|
| `match b with \| true -> x \| false -> y` | Yes | No obligation |
| `match n with \| 0 -> x \| _ -> y` | Yes | No obligation |
| `match n with \| 0 -> x \| 1 -> y` | No | Obligation: `n` is 0 or 1. Proved where a premise says so |
| `match n with \| k when k >= 0 -> x \| k when k < 0 -> y` | No: both arms have a pattern guard | Obligation: one of the guards is true. Proved by arithmetic |

**The obligation is a required proof.** The table of set 13 then gives every outcome:

| Standing of the obligation | Outcome |
|---|---|
| Proved | Accepted |
| Refuted, falsifiable or unknown | Rejected |

There is no run-time check. A program that cannot prove the obligation writes one more arm.

**What follows from earlier sets, with no rule here.**

| Fact | From |
|---|---|
| `if c then a else b`, `&&`, `\|\|` and a while loop are exhaustive | set 30: each is a match on a Boolean with an arm for `true` and one for `false` |
| An application is exhaustive | sets 36 and 42: one arm, whose pattern is irrefutable |
| A pattern is irrefutable exactly where a match expression with that one arm is exhaustive | the two definitions |
| The refutable patterns that set 42 keeps out of `fun` are written in the arms of `function` or of `match` | `rule.function.arms` |

**Five calls I made.**

1. **"Exhaustive" is judged from the patterns, and an arm with a pattern guard does not count.** That makes it something a reader can check by eye. A match that depends on its guards is not exhaustive, takes the obligation, and is accepted where the obligation is proved.
2. **Not exhaustive means partial, and nothing more.** No rule about the obligation is needed; set 32 has it for every partial operation.
3. **The treatment of every other partial operation in executable code.** This was the question of the set. That treatment was backstopped and is now a required proof.
4. **No code for the rejection.** `CCS8521` is for a match over an array, and `CCS8507` for a match on a type. The general code goes with how a rejected obligation is reported.
5. **`function` with arms is a function expression by one rule,** and gets no term. The name the rule introduces cannot be written by the program.

**Where the chapters differ from call 3.**

- `patterns.md`, "Exhausted Match Rules": a match with no arm selected ends execution, and "This failure is always active". Nothing is refused at compile time.
- `obligation-elision-and-bootstrap.md` line 22 puts `MatchExhaustive` among the obligations that are never discharged by the solver, whose "structural or runtime checks SHALL remain enforced".
- The RFC draft's proposed theorem has `MatchExhaustive` accepted with its check under the default policy, and its §7 question 5 says the class is not decided.
- `native-type-universe.md` line 495 says the opposite of the first: "Pattern matching is verified exhaustive at compile time. Missing cases produce warnings/errors."

**Left to later sets.**

- How it is shown that every value matches some pattern, for each kind of pattern.
- An arm that can never be selected.
- The code for a match expression that is rejected.
- A match on a type (`closed-set-type-constraints.md`), which has its own rule of coverage and its own code.

:::add{key=sec.expressions.exhaustive kind=section parent=ch.expressions after=sec.expressions.patterns}
# Exhaustive matches
What is asked of a match expression that may select no arm.
:::

:::add{key=term.exhaustive kind=term parent=sec.expressions.exhaustive forms="exhaustive,exhaustive match,exhaustive matches"}
# exhaustive
Said of a [match expression][term.expression.match]: every [value][term.value] of the [static type][term.type.static] of the matched expression matches the [pattern][term.pattern] of an [arm][term.arm] that has no [pattern guard][term.pattern-guard].
:::

:::add{key=rule.match.partial-unless-exhaustive kind=rule parent=sec.expressions.exhaustive keyword=SHALL binds=term.party.implementation
       subject=term.expression.match outcome=term.partial}
The implementation SHALL treat a [match expression][term.expression.match] that is not [exhaustive][term.exhaustive] as a [partial][term.partial] operation, which gives a [value][term.value] where an [arm][term.arm] is selected.
:::

:::add{key=rule.match.required kind=rule parent=sec.expressions.exhaustive keyword=SHALL binds=term.party.implementation
       subject=term.expression.match outcome=term.enforcement.static.required}
The implementation SHALL enforce the [obligation][term.obligation] of a [match expression][term.expression.match] that is not [exhaustive][term.exhaustive] as a [required proof][term.enforcement.static.required].
:::

:::add{key=rule.function.arms kind=rule parent=sec.expressions.exhaustive keyword=SHALL binds=term.party.implementation
       subject=term.expression.function outcome=term.expression.match}
The implementation SHALL treat `function | p1 -> b1 | … | pn -> bn` as the [function expression][term.expression.function] `fun x -> match x with | p1 -> b1 | … | pn -> bn`, where `x` is a name the program cannot write.
:::
