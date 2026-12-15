---
key: spine-0103
title: Spine 103: ignore, and a value that is dropped
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** `a; b` is refused where `a` is not of the unit type. The project owner's words: "Yes, refused". Sets 31 and 41 were changed the same day. The other calls in this set are proposals in their wording.

The seventy-fourth set of the expression layer. The chapters write `ignore` to drop a value, most often as `e |> ignore`, which set 101 made readable. Set 31 says the first part of `a; b` "should" have the unit type, and has no way for a program to make it so. This set enters `ignore`, and asks whether "should" is strong enough.

```
a value the program does not use
├─ a; b       a has the unit type               nothing is dropped                        (set 31)
├─ a; b       a has another type                its value is dropped
│  └─ is that accepted?                         no: refused (decided; set 31 is changed)
├─ ignore a; b                                  dropped on purpose: ignore a is ()        (this set)
└─ let _ = a in b                               dropped on purpose, by a wildcard         (set 42)
```

Where each entry comes from: `native-type-universe.md` line 71; `inference-constraint-solving.md` line 617; `source-documentation.md`, on `CCS8900`; sets 29, 31, 41, 64 and 101.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is `ignore`? | A function that takes a value of any type and gives `()` | `rule.ignore.supplied` |
| Is its argument evaluated? | As any argument is: where it has an effect or reads, yes; where it is pure and reads nothing, never | follows: sets 29, 63 and 64 |
| May `a; b` drop a value that is not `()`? | No: it is refused (decided) | `rule.sequential.first-is-unit` (set 31, changed) and `rule.for.body-is-unit` (set 41, changed), with `diag.sequential.value-dropped` |

**In a program.**

| Written | Gives |
|---|---|
| `ignore 42` | `()` |
| `write s \|> ignore`, where `write s` gives a count | `write s` is evaluated, because it has an effect (set 64). The count is dropped |
| `ignore (expensive ())`, with `expensive` pure | `()`. `expensive ()` is never evaluated |
| `bump (); next`, where `bump ()` gives an `int` | refused |
| `ignore (bump ()); next` | accepted |
| `bump () \|> ignore; next` | accepted |
| `save order; next`, where `save` gives a `Result` | refused. An error would have been lost |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `ignore a` evaluates an `a` that has an effect, once, before giving `()` | set 64: an argument that is not pure is evaluated before the body |
| `ignore` cannot be used to force a pure expression. `eager` does that | sets 29 and 64 |
| A program could define `ignore` itself: `let ignore _ = ()` | sets 37 and 42 |
| In an array comprehension or a sequence expression, a part that is not of the unit type is not dropped: it is an implicit yield | set 91 |
| No rule of the spine now says "should" | sets 31 and 41 held the only two |

**Four calls I made.**

1. **A value that is not `()` is not dropped without saying so.** This was the question of the set, and the answer was yes. `rule.sequential.first-is-unit` of set 31 is now "SHALL NOT" with a diagnostic, and so is the rule for the body of a for loop (set 41). A while loop follows from set 31.
2. **`ignore` is supplied by the implementation.** Three of Clef's own chapters write it and none defines it for Clef.
3. **No rule for whether `ignore` evaluates its argument.** It is a function, and the rules for an argument decide.
4. **No term.** "Ignore" is the name of a function. "Dropped" is the word set 31 uses.

**Left to later sets.**

- The type of `ignore` written as a type, `'a -> unit`, with type parameters. *Settled 2026-12-13 by set 110: generalization of the definition gives it that type.*
- `[<MustUse>]` and `CCS8900`, which mark a type or a function whose value is not to be dropped. By the decision every value is such a value, and the mark has no use.
- A match arm or a branch of a conditional that drops a value.

**Found in the chapters, not resolved.**

- **The chapters disagree on whether `ignore e` evaluates `e`.** `expressions.md` line 562: "an unused argument in `ignore (g (eager work()))` does not activate `g`". But `platform-bindings.md` lines 652 and 657 write `Sys.write … |> ignore`, and `atomic-operations.md` line 251 writes `Atomic.Relaxed.fetchAdd … |> ignore`, each for its effect. `javascript-boundary.md` line 225 says "`ignore e` SHALL lower as an expression (`void (e)`) so side effects execute". By your decision on set 64 the effect happens, which is what the last three expect.
- **A dropped value is a warning in the chapters, in two places.** Set 31 recorded "a warning rather than an error" for `a; b`, with no code. `source-documentation.md` has `CCS8900`, `MustUseDiscarded`, for a value of a marked function or type "silently discarded without binding or explicit `ignore`".
- **`ignore` is defined once, in an inherited example:** `let ignore x = ()`, `inference-constraint-solving.md` line 617, about the types of arguments. `native-type-universe.md` line 71 has `let ignoredResult = ignore 42  // : unit`.

:::add{key=rule.ignore.supplied kind=rule parent=sec.expressions.effects keyword=SHALL binds=term.party.implementation
       subject=term.type.static.unit}
The implementation SHALL supply the function `ignore`, which takes an argument of any [static type][term.type.static] and gives `()`, the value of the [unit type][term.type.static.unit], as the definition `let ignore _ = ()` does.
:::
