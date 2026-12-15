---
key: spine-0109
title: Spine 109: function composition
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** Clef supplies both composition operators, `>>` and `<<`. The project owner's words: "Yes, both". Sets 100 and 101 were changed the same day. The other calls in this set are proposals in their wording.

The eightieth set of the expression layer. Set 101 made the four pipe operators the language's and left open whether the implementation supplies `>>`. As the sets stand, `>>` and `<<` are operators a program may define, and each program that wants them defines its own.

```
joining two functions into one
├─ fun x -> g (f x)        written out                                        (set 36)
├─ f >> g                  forward composition: f first, then g               (decided)
└─ g << f                  backward composition: the same function

f >> g and f << g
├─ what       an application, as any operator is: (>>) f g                    (set 44)
├─ supplied   as  let (>>) f g = fun x -> g (f x)   and   let (<<) f g = fun x -> f (g x)
├─ level      with the comparisons, grouping to the left, by first character  (set 99)
└─ defined by a program?   no, as for every operator of the language          (set 100)
```

Where each entry comes from: `basic-grammar-elements.md` lines 101 and 102, which name the two operators; `inference-constraint-solving.md` lines 643 to 668, which write `>>`; sets 36, 44, 99 and 100.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Has Clef `>>` and `<<`? | Yes, both (decided) | `rule.composition.supplied` |
| What is `f >> g`? | The function that applies `f` and then `g` to the result | the same rule |
| What is `f << g`? | The function that applies `g` and then `f` to the result | the same rule |
| May a program define either? | No | `rule.composition.not-definable` |

**In a program.** `double` and `square` are functions from an integer to an integer.

| Written | Gives |
|---|---|
| `(double >> square) 3` | `square (double 3)`: `36` |
| `(double << square) 3` | `double (square 3)`: `18` |
| `f >> g >> h` | `(f >> g) >> h`: `f`, then `g`, then `h` |
| `3 \|> (double >> square)` | `36` |
| `3 \|> double >> square` | `(3 \|> double) >> square`, and refused: `6` is not a function. A pipe and a composition are on one level and group to the left |
| `not >> double` | refused: `double` does not take a Boolean |
| `let (>>) f g = fun x -> g (f x)` | refused: `>>` is an operator of the language |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `f >> g` and `g << f` are the same function | the two definitions |
| `(f >> g) >> h` and `f >> (g >> h)` give the same results | each applies `f`, then `g`, then `h` |
| `f` and `g` are evaluated as the arguments of any application are. Neither is applied until the composition is | sets 36 and 44 |
| Making a composition has no effect. Applying it has the effects of `f` and then of `g` | the definitions |
| `>>` and `<<` are written as names: `(>>)` | `rule.operator.name-in-parentheses` (set 100) |

**Five calls I made.**

1. **Clef has both.** This was the question of the set, and the answer was yes. The usual argument for them is that every library otherwise defines its own, and a reader has to check each one.
2. **They are ordinary functions, and not sugar.** The chapter says a pipe is "syntactic sugar", and set 101 followed it. No chapter says that of a composition, so `f >> g` is the application `(>>) f g`, as set 44 says of every operator.
3. **Their level is the one their first character gives,** with the comparisons, grouping to the left. That is F#'s, and it is what you decided for the backward pipes.
4. **A program does not define them,** as you decided for every operator the language has.
5. **`<<` comes with `>>`.** No chapter writes `<<`. One without the other would be odd, and they can be decided apart.

**Sets 100 and 101 are changed.** Set 100's example defined `>>` and now defines `>=>`. Set 100 and set 101 each said a program may define `>>` and `<<`, and no longer do.

**Left to later sets.**

- The type of `>>`, which needs type parameters. *Settled 2026-12-13 by set 110: `('a -> 'b) -> ('b -> 'c) -> 'a -> 'c`, by generalization of the definition.*
- `(|>)`, a pipe written as a name.

**Found in the chapters, not resolved.**

- **`>>` is written on three lines and `<<` on none.** `inference-constraint-solving.md` lines 643, 649 and 668, in an example about generalization: `Seq.map id >> Seq.length`. I searched every chapter for both operators. I have not established whether that passage is Clef's own or inherited.
- **Both are named.** `basic-grammar-elements.md` lines 101 and 102: `op_ComposeRight` and `op_ComposeLeft`, in an inherited table.
- **No chapter defines either.** Set 100 recorded the search for `let (>>)` and `let (<<)`.

:::add{key=term.expression.application.composition kind=term parent=term.expression.application after=term.expression.application.pipe forms="composition,compositions"}
# composition
An [application][term.expression.application] of `>>` or of `<<` to two functions. Its [value][term.value] is the function that applies one of the two and then the other to the result. `f >> g` is a forward composition, and `f << g` a backward one.
:::

:::add{key=rule.composition.supplied kind=rule parent=sec.expressions.functions keyword=SHALL binds=term.party.implementation
       subject=term.expression.application.composition outcome=term.expression.function}
The implementation SHALL supply the two operators of a [composition][term.expression.application.composition], `>>` and `<<`, as the definitions `let (>>) f g = fun x -> g (f x)` and `let (<<) f g = fun x -> f (g x)` do, each giving the [function expression][term.expression.function] on its right.
:::

:::add{key=rule.composition.not-definable kind=rule parent=sec.expressions.functions keyword="SHALL NOT" binds=term.party.program
       subject=term.operator-definition raises=diag.operator-definition.language-operator}
A program SHALL NOT write an [operator definition][term.operator-definition] of `>>` or `<<`, the operators of a [composition][term.expression.application.composition].
:::
