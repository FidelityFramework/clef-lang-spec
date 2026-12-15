---
key: spine-0147
title: Spine 147: while! in a computation expression
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** Clef has `while!` inside computation expressions (binding the condition on each iteration, accepting `invariant`/`decreases` in its loop preamble, refused outside a computation expression). The project owner's words: "1". `'while!'` is added to `gram.symbolic-keyword` in set 16 and `while!` is marked settled in set 41 the same day. The alternative considered was dropping `while!`. The other calls in this set are proposals in their wording.

The hundred-and-eighteenth set of the expression layer. Set 41 entered `while` and `for` loops and left "`while!`, which `erasable-contracts.md` names twice and `expressions.md` does not specify". Across the chapters, `while!` sits in an exact split: `erasable-contracts.md` and `fractional-permissions.md` both list `while!` beside `while` and `for`, whereas `lexical-analysis.md`, `computation-expressions.md`, and `expressions.md` omit it completely. This set enters `while!` inside computation expressions (binding the loop condition on each iteration, as F# 8 does).

```
loop
├─ while c do body            condition c is bool; works anywhere                         (set 41)
├─ for p in xs do body        iterates over a range or collection                         (set 41, 65)
└─ while! c do body           condition c is bound on each iteration (like let! b = c)
   ├─ in computation expressions only (with invariant/decreases in loop preamble)         (decided)
   └─ or dropped (invariant 8): Clef keeps only while                                     (not chosen)
```

Where each entry comes from: the decision; `erasable-contracts.md` §1 and §2 item 5; `fractional-permissions.md` §1; `computation-expressions.md` §2.1 and §2.2; `lexical-analysis.md`, "Symbolic Keywords"; sets 16 and 41.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is `while! c do body`? | A loop inside a computation expression that binds the condition `c` on each iteration and evaluates `body` while the bound Boolean value is `true` | `term.expression.loop.while-bang` |
| May `while!` be written outside a computation expression? | No, refused | `rule.while-bang.in-ce-only` |
| How does `while! c do body` run? | On each turn it binds `c` through the enclosing computation expression to a Boolean value; if `true`, it evaluates `body` and repeats; if `false`, the loop ends | `rule.while-bang.demand-and-bind` |
| May `while!` carry `invariant` and `decreases` clauses? | Yes, in its loop preamble, immediately after `do` | `rule.while-bang.preamble` |

**In a program.** `async` is a computation expression whose `Bind` yields a `bool` from `hasNext ()`. I ran the F# column.

| Written | Gives | F# |
|---|---|---|
| `async { while! hasNext () do do! step () }` | binds `hasNext ()` on each turn; runs `step ()` while `true`, stops on `false` | accepted (F# 8+) |
| `while! hasNext () do step ()` (outside any computation expression) | refused: `while!` is allowed only inside a computation expression | refused (`FS0750`) |
| `async { while! hasNext () do invariant p; decreases d; do! step () }` | accepted: `invariant` and `decreases` sit in the loop preamble | no contracts in F# |
| `async { let mutable go = true in while go do let! b = hasNext () in if b then do! step () else go <- false }` | equivalent explicit form if `while!` is dropped | accepted |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `while!` is closed by offside indentation, with no `done` keyword | set 41, `rule.loop.offside-ends` (as changed 2026-12-14 with set 186), since `while!` is a kind of `term.expression.loop` |
| `decreases` on `while!` imposes the same non-negative and strictly-decreasing obligations as on `while` | set 41, `rule.decreases.loop.not-negative` and `rule.decreases.loop.smaller` |
| If `while!` is kept, `'while!'` is added to `gram.symbolic-keyword` in set 16 (removing it from `reserved-ident-format`) | set 16, `rule.keyword.reserved-not-used` |
| If `while!` is dropped, this set is withdrawn under Invariant 8 and `while!` stays a reserved `ident!` spelling | set 16, `gram.reserved-ident-format` |

**Four calls I made.**

1. **Keep `while!` inside computation expressions.** This was the question of the set, and it is decided so. Keeping `while!` matches F# 8 and the four mentions in `erasable-contracts.md` and `fractional-permissions.md`, and avoids the noisy `let mutable go = true` boilerplate for async/effectful poll loops.
2. **`'while!'` is added to `gram.symbolic-keyword` in set 16** following the decision.
3. **Builder desugaring (`WhileBinder` vs `Bind` + `While`) is left to the computation-expressions set.** Only the loop's source-level meaning and preamble contract placement are entered here.
4. **One diagnostic with a name and no code,** for `while!` written outside a computation expression.

**The alternative, not chosen.** Drop `while!` from Clef: keep only plain `while` (both outside and inside computation expressions). A computation expression loop with a bound condition is written with `let! b = next ()` inside `while` or as a local `let rec` loop. Under Invariant 8, this set would have been withdrawn.

**Changed in earlier sets.**

- Set 16: `'while!'` is added to `gram.symbolic-keyword`.
- Set 41: `while!` is marked settled by set 147.

**Left to later sets.**

- How computation expressions lower `while!` (`While` + `Bind` or a dedicated `WhileBinder` operation), with computation expressions.
- Loop-invariant obligations and exit premises for `while!` when binding the condition has an effect.

**Found in the chapters, not resolved.**

- **The chapters contradict each other on whether `while!` exists.**
  - `erasable-contracts.md` lines 22 and 31 name `while!` twice (`while`, `while!`, `for`) in the loop preamble table and rule.
  - `fractional-permissions.md` lines 18 and 22 name `while!` twice (`while`, `while!`, `for`) as anchoring a region to the `DCont` sequential lane.
  - `lexical-analysis.md` line 393 omits `while!` from `symbolic-keyword` (`let! use! do! yield! return! match!`), leaving it caught by `reserved-ident-format`.
  - `computation-expressions.md` lines 28, 74, and 94 omit `while!` from bang keywords (`let!`, `do!`, `use!`, `match!`, `and!`, `return!`, `yield!`), from `ce-stmt` (`'while' expr 'do' ce-body` only), and from canonical builder operations (no `WhileBinder`).
  - `expressions.md` does not mention `while!` anywhere.

:::add{key=term.expression.loop.while-bang kind=term parent=term.expression.loop after=term.expression.loop.for forms="while! loop,while! loops"}
# while! loop
A [loop][term.expression.loop] `while! c do body` written inside a computation expression, where the condition `c` is bound through the computation expression on each iteration to obtain a Boolean [value][term.value].
:::

:::add{key=diag.while-bang.outside-ce kind=diagnostic parent=sec.expressions.loops code=CLEF4028}
# while! outside a computation expression
A `while!` loop is written outside a computation expression.
:::

:::add{key=rule.while-bang.in-ce-only kind=rule parent=sec.expressions.loops keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.loop.while-bang raises=diag.while-bang.outside-ce}
A program SHALL NOT write a [while! loop][term.expression.loop.while-bang] outside a computation expression.
:::

:::add{key=rule.while-bang.demand-and-bind kind=rule parent=sec.expressions.loops keyword=SHALL binds=term.party.implementation
       subject=term.expression.loop.while-bang}
Where a [while! loop][term.expression.loop.while-bang] `while! c do body` is [demanded][term.demand] inside a computation expression, the implementation SHALL bind `c` on each iteration through the enclosing computation expression to obtain a Boolean [value][term.value], evaluate `body` and repeat while that value is `true`, and end the loop where that value is `false`.
:::

:::add{key=rule.while-bang.preamble kind=rule parent=sec.expressions.loops keyword=MAY binds=term.party.program
       subject=term.expression.loop.while-bang outcome=term.position.preamble.loop}
A [while! loop][term.expression.loop.while-bang] MAY carry `invariant` and `decreases` clauses in its [loop preamble][term.position.preamble.loop] immediately after `do`.
:::
