---
key: spine-0041
title: Spine 41: loops, with invariant and decreases
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Changed 2026-12-14 with set 186, by decision:** `done` is dropped under Invariant 8 (the earlier 2026-12-12 decision keeping `done` is superseded). The project owner's words: "Don’t see why we need this; drop it". Clef has no `done` keyword and no `$done` inserted token: a loop body ends strictly when its offside context closes (or at an enclosing delimiter). `rule.loop.done-inserted` is replaced by `rule.loop.offside-ends`, and sets 16, 22, and 147 are updated to match.

**Changed 2026-12-13 with set 103, by decision:** `rule.for.body-is-unit` said "SHOULD NOT". It now says "SHALL NOT" and raises `diag.sequential.value-dropped` (set 31). In an array comprehension or a sequence expression nothing changes: a body that is not of the unit type is an implicit yield there (set 91).

**Decided 2026-12-12:** Clef has no `for i = a to b` loop. It gets no entry, and `to` is not a keyword (set 16 is changed to match). The counting loop is written `for i in a .. b do body`.

**Decided 2026-12-12:** `decreases` is permitted on every loop, and is optional. A loop with none is accepted and may not be known to end. The rest of the set was not asked about and is treated as accepted; `done` as a word keyword is still my call.

**Decided 2026-12-12:** Clef keeps `done` and has no `downto`. A loop may be closed with `done`: `while c do body done`, `for p in xs do body done`. (`done` was first taken out with `downto`, and put back the same day; sets 16 and 22 are changed to match.)

**Reworked 2026-12-12, twice.** After "What if we're iterating over a seq?": `decreases` is permitted on every loop, since only a loop over a range ends by its form. After "I've never seen `for a = b to c do`": the for-to loop is taken out.

The thirteenth set of the expression layer. It enters the loops that need nothing but integers and mutable storage, and says what `invariant` and `decreases` ask of a loop.

```
expression
└─ loop
   ├─ while loop       while c do body
   └─ for loop         for p in xs do body

range                  a .. b          the integers from a to b, going up

while c do
    invariant p        true before every evaluation of c
    decreases d        not negative, and smaller each time the body is evaluated again
    body
```

A for loop is entered here only where what it goes over is a range: `for i in a .. b do body`. Over an array, a list, a string or a seq, it comes with those.

A loop body ends strictly by offside indentation (or an enclosing delimiter on one line); Clef has no `done` closing keyword:

```
(while c do body)             on one line, closed by enclosing parentheses

while c do                    over several lines; ends when the offside context closes
    body
```

Where each entry comes from: `expressions.md`, "While Expressions", "Sequence Iteration Expressions" and "Evaluating While Loops"; `erasable-contracts.md` §1 (the rows for `invariant` and `decreases`), §2 item 5, §5 items 1 and 2.

**Which loops end.** "Ends" here means: where each evaluation of its parts ends.

| Loop | Does it end? |
|---|---|
| `for i in a .. b do body` | Yes, by its form: the bounds are evaluated once, and `i` cannot be assigned |
| `for p in xs do body`, `xs` an array, a list or a string | Yes, where the collection has a fixed number of elements. Entered for a list, an array and a view in set 65, where it was decided on 2026-12-13 that every list has an end. A string is still to come |
| `for p in xs do body`, `xs` a seq | Not known. A seq gives its elements on demand, and nothing says it stops giving them |
| `while c do body` | Not known |

`decreases` is how a program shows that a loop of the last two kinds ends. The body of a for loop cannot stop the loop, so a measure proved on a loop over a seq says that the seq gives no more elements than the measure allows.

**A while loop is a conditional expression.** `while c do body` is `if c then (body; while c do body)`. The chapter says the same in words: where `c` is true, `body` is evaluated and the loop "is evaluated again".

| Fact about a while loop | From |
|---|---|
| `c` has the Boolean type | set 30: the condition of a conditional expression (`CCS8003`) |
| The loop has the unit type | set 30: a conditional expression with no `else` |
| `body` has the unit type, or the loop is refused | set 31: the first part of a sequential expression, as changed with set 103 |
| `c` is evaluated; where it is true, `body` is, and then the loop again; where it is false, the value is `()` | sets 30 and 31 |
| In `body`, it is known that `c` was true | set 33 |
| A premise from before the loop, about storage the body assigns, says nothing about a read in `body` or after the loop | set 40: an assignment may be evaluated between the two reads |

The last row is why a loop needs an `invariant`: it is the only thing known, in the body and after the loop, about storage the loop assigns.

**What the set adds.**

| Question | Answer | Rule |
|---|---|---|
| What is `while c do body`? | `if c then (body; while c do body)` | `rule.while.is-conditional` |
| What is known after a while loop? | That the last evaluation of `c` gave `false` | `rule.while.premise-after` |
| How does a loop end? | Strictly when the offside context of its body closes (or at an enclosing delimiter); Clef has no `done` keyword or `$done` token | `rule.loop.offside-ends` |
| What type has a for loop? | Unit | `rule.for.type-is-unit` |
| What type should its body have? | Unit | `rule.for.body-is-unit` |
| What types have the bounds of a range? | One integer type | `rule.range.bounds-one-integer-type` (`CCS8003`) |
| What does `for i in a .. b do body` evaluate? | `a`, then `b`, once each; then `body` once for each integer of the range, going up, with `i` naming that integer | `rule.for.range.demand` |
| What type has `i`? | The type of the bounds | `rule.for.range.variable-type` |
| What is known of `i` in the body? | It is not less than the value of `a` and not greater than the value of `b` | `rule.for.range.premise` |

**`invariant p` is an obligation in two places and a premise in two.**

| Loop | Obligation | Premise |
|---|---|---|
| `while` | Before the first evaluation of `c`: `p` is true. At the end of `body`: `p` is true | In `body` and after the loop: `p` was true before the most recent evaluation of `c` |
| `for`, over a range | Before the first evaluation of `body`: `p` is true with `i` naming the value of `a`. At the end of `body`, evaluated with `i` naming `n`: `p` is true with `i` naming `n + 1` | In `body`: `p` is true. After the loop: `p` is true with `i` naming the value of `a`, where that is greater than the value of `b`, and otherwise the value of `b` plus one |

**`decreases d`, on any loop.**

| Obligation | Rule |
|---|---|
| At the start of each evaluation of `body`: `d` is not negative | `rule.decreases.loop.not-negative` |
| At the start of each evaluation of `body` after the first: `d` is less than it was at the start of the evaluation before | `rule.decreases.loop.smaller` |

A loop for which both are proved evaluates its body a limited number of times. All of these obligations are proof-only (set 38).

**Eight calls I made.**

1. **A while loop is a conditional expression, by one rule.** As `if` is a match (set 30) and an application is a match (set 36).
2. **There is one for loop, and "range" is a term.** `a .. b` is also written in an array and in a slice, so the range is entered once and the loop over it is stated in its terms. A range with a step, `a .. s .. b`, is later. **Changed 2026-12-13 by decision:** `..` is written in a for loop and in an indexer and nowhere else, for now. A range with a step and an array made from a range were drafted as set 68 and withdrawn; the for loop over a range stays.
3. **In a for loop over a range, `i` names a value.** Written as a while loop over a hidden mutable variable, `i` would be read when first demanded (set 40), and a function made in the body would see a later integer.
4. **The invariant is stated around the evaluation of `c`.** So a condition that assigns is covered. Where `c` assigns nothing, "true before `c`" is "true at the start of `body`".
5. **The measure is compared from one start of `body` to the next,** for the same reason, and so that one pair of rules holds of every loop.
6. **`decreases` is permitted on every loop, and is optional.** This is the question of the set. A loop with none is accepted. Where the loop is a while loop or a for loop over a seq, it is then not known to end. On a for loop over a range a `decreases` can be proved and shows nothing new.
7. **No rule bans a loop from a contract.** A loop with an effect is not pure (set 31). A while loop with none never ends where its condition is true, so it is not total (set 32). What is left is a for loop that does nothing.
8. **`done` is dropped (superseded 2026-12-14 with set 186).** Originally drafted as a word keyword in set 16; dropped by decision so `done` is an ordinary identifier and loops end strictly by offside indentation.

**Where the chapters differ.**

- **From the decision to drop `done`.** `lexical-analysis.md` line 182 already lists `done` among the keywords "removed from the Clef grammar and treated as ordinary identifiers", and its keyword list (lines 163 to 167) does not have it; the 2026-12-14 decision (set 186) sides with `lexical-analysis.md` against `expressions.md` and `lexical-filtering.md`, which still write `done` and insert `$done`.

- **From the decision.** `expressions.md` has a section "Simple for-Loop Expressions" for `for var = expr1 to expr2 do expr3`, treats it as the primitive form, and rewrites `for var in expr1 .. expr2` to it. `lexical-analysis.md` line 166 lists `to` as a keyword. The form is written on 14 lines, all in `expressions.md` and `lexical-filtering.md`; no other Clef code in a code block of any chapter is written with `to` (the remaining uses are in MLIR listings and diagrams).
- **From call 7.** `erasable-contracts.md` §3 item 1 bans every loop from a contract by its form (`CCS8480`). Under call 7 a for loop with no effect is accepted there.

**Left to later sets.**

- **The for loop over a collection or a seq:** what the elements are and in what order; when each is asked for; what happens where `p` does not match an element; which collections have a fixed number of elements; `invariant` on it.
- The range as an expression of its own, in an array and in a slice, and with a step.
- `while!`, which `erasable-contracts.md` names twice and `expressions.md` does not specify. *Settled 2026-12-14 by set 147: Clef has `while!` inside computation expressions.*
- (Decided 2026-12-13, set 13: Clef has no `assert`, so nothing is left to enter for it.)
- `i` naming the value of `b` plus one, where `b` is the largest value of its type. With arithmetic.
- A measure that is a tuple, or the structure of a value. As in set 38.
- The codes for a rejected obligation (`CCS8482`, `CCS8483`, `CCS8487`).

**Found in the chapters, not resolved.**

- **No loop with an `invariant` or a `decreases` is written out in any chapter.**
- **No chapter says whether a seq ends.** `seq-representation.md` says a seq "produces elements on demand" and "Exhaustion returns false". None writes out a seq that does not end, and none rules one out.
- `expressions.md` says `done` is optional "when `expr2` appears on a subsequent line and is indented from the column position of the `while`". It does not say what closes a loop written on one line with no `done`.
- The for loop is defined through `GetEnumerator`, `MoveNext` and `Current` (line 1999 and the form after it), and an element that `pat` does not match is passed over with `| _ -> ()`.
- `erasable-contracts.md` §5 item 1 lists "three obligations" of a loop invariant. The third is "exit fact `P && not cond` available after the loop", which is a premise.
- The same item is written for a condition: "preservation across one iteration under `P && cond`". For a `for` loop nothing says what `cond` is, or what the invariant says about the loop's variable.
- Nothing says that the variable of a for loop over a range is known, in the body, to lie between the bounds.
- "Evaluating While Loops" (lines 2717 to 2724) has no requirement keyword.

:::add{key=sec.expressions.loops kind=section parent=ch.expressions after=sec.expressions.mutable-storage}
# Loops
Expressions that evaluate a body repeatedly, and what `invariant` and `decreases` ask of them.
:::

:::add{key=term.expression.loop kind=term parent=term.expression after=term.expression.assignment forms="loop,loops"}
# loop
An [expression][term.expression] that evaluates another expression, its body, repeatedly. Its body may begin with a [loop preamble][term.position.preamble.loop], whose clauses are not evaluated.
:::

:::add{key=term.expression.loop.while kind=term parent=term.expression.loop forms="while loop,while loops"}
# while loop
A [loop][term.expression.loop] that evaluates its body for as long as a condition is true: `while c do body`.
:::

:::add{key=term.expression.loop.for kind=term parent=term.expression.loop after=term.expression.loop.while forms="for loop,for loops"}
# for loop
A [loop][term.expression.loop] that evaluates its body once for each of a succession of [values][term.value], and gives a name to each within the body: `for p in xs do body`. What the name stands for is a value; it is not [mutable storage][term.mutable-storage].
:::

:::add{key=term.range kind=term parent=sec.expressions.loops forms="range,ranges"}
# range
The integers from one bound to another, going up: `a .. b`. Both bounds are included. Where the first bound is greater than the second, there are none.
:::

:::add{key=rule.loop.offside-ends kind=rule parent=sec.expressions.loops keyword=SHALL binds=term.party.implementation
       subject=term.expression.loop outcome=term.offside-context}
The implementation SHALL end the body of a [loop][term.expression.loop] where the [offside context][term.offside-context] of its body is closed (or at an enclosing delimiter), with no `done` closing keyword.
:::

:::add{key=rule.while.is-conditional kind=rule parent=sec.expressions.loops keyword=SHALL binds=term.party.implementation
       subject=term.expression.loop.while outcome=term.expression.conditional}
The implementation SHALL treat the [while loop][term.expression.loop.while] `while c do body` as the [conditional expression][term.expression.conditional] `if c then (body; while c do body)`.
:::

:::add{key=rule.while.premise-after kind=rule parent=sec.expressions.loops keyword=SHALL binds=term.party.implementation
       subject=term.expression.loop.while outcome=term.premise}
In the second part of a [sequential expression][term.expression.sequential] whose first part is a [while loop][term.expression.loop.while], the implementation SHALL record as a [premise][term.premise] that the [value][term.value] of the last evaluation of the loop's condition is `false`.
:::

:::add{key=rule.for.type-is-unit kind=rule parent=sec.expressions.loops keyword=SHALL binds=term.party.implementation
       subject=term.expression.loop.for outcome=term.type.static.unit}
The implementation SHALL give a [for loop][term.expression.loop.for] the [unit type][term.type.static.unit].
:::

:::add{key=rule.for.body-is-unit kind=rule parent=sec.expressions.loops keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.loop.for raises=diag.sequential.value-dropped}
A program SHALL NOT write a [for loop][term.expression.loop.for] whose body does not have the [unit type][term.type.static.unit].
:::

:::add{key=rule.range.bounds-one-integer-type kind=rule parent=sec.expressions.loops keyword="SHALL NOT" binds=term.party.program
       subject=term.range raises=diag.CCS8003}
A program SHALL NOT write a [range][term.range] whose two bounds do not have one [numeric type][term.type.static.numeric] that is an integer type.
:::

:::add{key=rule.for.range.demand kind=rule parent=sec.expressions.loops keyword=SHALL binds=term.party.implementation
       subject=term.expression.loop.for}
Where the [value][term.value] of the [for loop][term.expression.loop.for] `for i in a .. b do body` is [demanded][term.demand], the implementation SHALL demand `a` and then `b`, once each, then demand `body` once for each integer of the [range][term.range], in increasing order, with `i` naming that integer, and then give `()`.
:::

:::add{key=rule.for.range.variable-type kind=rule parent=sec.expressions.loops keyword=SHALL binds=term.party.implementation
       subject=term.expression.loop.for outcome=term.type.static.numeric}
The implementation SHALL give the name `i` of a [for loop][term.expression.loop.for] `for i in a .. b do body` the [static type][term.type.static] of the bounds of the [range][term.range].
:::

:::add{key=rule.for.range.premise kind=rule parent=sec.expressions.loops keyword=SHALL binds=term.party.implementation
       subject=term.expression.loop.for outcome=term.premise}
In the body of a [for loop][term.expression.loop.for] `for i in a .. b do body`, the implementation SHALL record as a [premise][term.premise] that `i` is not less than the [value][term.value] of `a` and not greater than the value of `b`.
:::

:::add{key=rule.invariant.while.obligation-entry kind=rule parent=kw.invariant keyword=SHALL binds=term.party.implementation
       subject=kw.invariant outcome=term.obligation}
For a [while loop][term.expression.loop.while] that has an `invariant` clause, the implementation SHALL take the [obligation][term.obligation] that the [value][term.value] of the `invariant` expression is `true` before the first evaluation of the loop's condition.
:::

:::add{key=rule.invariant.while.obligation-step kind=rule parent=kw.invariant keyword=SHALL binds=term.party.implementation
       subject=kw.invariant outcome=term.obligation}
For a [while loop][term.expression.loop.while] that has an `invariant` clause, the implementation SHALL take the [obligation][term.obligation] that the [value][term.value] of the `invariant` expression is `true` at the end of the loop's body.
:::

:::add{key=rule.invariant.while.premise kind=rule parent=kw.invariant keyword=SHALL binds=term.party.implementation
       subject=kw.invariant outcome=term.premise}
In the body of a [while loop][term.expression.loop.while] that has an `invariant` clause, and in the second part of a [sequential expression][term.expression.sequential] whose first part is that loop, the implementation SHALL record as a [premise][term.premise] that the [value][term.value] of the `invariant` expression was `true` before the most recent evaluation of the loop's condition.
:::

:::add{key=rule.invariant.for.range.obligation-entry kind=rule parent=kw.invariant keyword=SHALL binds=term.party.implementation
       subject=kw.invariant outcome=term.obligation}
For a [for loop][term.expression.loop.for] `for i in a .. b do body` that has an `invariant` clause, the implementation SHALL take the [obligation][term.obligation] that, before the first evaluation of `body`, the [value][term.value] of the `invariant` expression is `true` with `i` naming the value of `a`.
:::

:::add{key=rule.invariant.for.range.obligation-step kind=rule parent=kw.invariant keyword=SHALL binds=term.party.implementation
       subject=kw.invariant outcome=term.obligation}
For a [for loop][term.expression.loop.for] over a [range][term.range] that has an `invariant` clause, the implementation SHALL take the [obligation][term.obligation] that, at the end of its body evaluated with `i` naming an integer, the [value][term.value] of the `invariant` expression is `true` with `i` naming the next integer.
:::

:::add{key=rule.invariant.for.range.premise-body kind=rule parent=kw.invariant keyword=SHALL binds=term.party.implementation
       subject=kw.invariant outcome=term.premise}
In the body of a [for loop][term.expression.loop.for] over a [range][term.range] that has an `invariant` clause, the implementation SHALL record as a [premise][term.premise] that the [value][term.value] of the `invariant` expression was `true` at the start of that evaluation of the body.
:::

:::add{key=rule.invariant.for.range.premise-after kind=rule parent=kw.invariant keyword=SHALL binds=term.party.implementation
       subject=kw.invariant outcome=term.premise}
In the second part of a [sequential expression][term.expression.sequential] whose first part is a [for loop][term.expression.loop.for] `for i in a .. b do body` that has an `invariant` clause, the implementation SHALL record as a [premise][term.premise] that the [value][term.value] of the `invariant` expression was `true` at the end of the loop with `i` naming the value of `a`, where that is greater than the value of `b`, and otherwise the integer after the value of `b`.
:::

:::add{key=rule.decreases.in-loop-preamble kind=rule parent=kw.decreases keyword=MAY binds=term.party.program
       subject=kw.decreases outcome=term.position.preamble.loop}
A `decreases` clause MAY appear in a [loop preamble][term.position.preamble.loop].
:::

:::add{key=rule.decreases.loop.not-negative kind=rule parent=kw.decreases keyword=SHALL binds=term.party.implementation
       subject=kw.decreases outcome=term.obligation}
For a [loop][term.expression.loop] that has a `decreases` clause, the implementation SHALL take the [obligation][term.obligation] that the [value][term.value] of the `decreases` expression is not negative at the start of each evaluation of the loop's body.
:::

:::add{key=rule.decreases.loop.smaller kind=rule parent=kw.decreases keyword=SHALL binds=term.party.implementation
       subject=kw.decreases outcome=term.obligation}
For a [loop][term.expression.loop] that has a `decreases` clause, the implementation SHALL take the [obligation][term.obligation] that, at the start of each evaluation of the loop's body after the first, the [value][term.value] of the `decreases` expression is less than it was at the start of the evaluation before.
:::
