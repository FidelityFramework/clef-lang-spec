---
key: spine-0111
title: Spine 111: a number of no known kind is an integer
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** in `let double x = x + x`, `x` is `int`. The project owner's words: "int, by default". The alternatives considered were every numeric type, and none. The other calls in this set are proposals in their wording.

**Changed 2026-12-13 with set 114, by decision:** the rule gave the operand "the integer kind with the measure `1`". It now gives the integer kind and leaves the measure to be found: by set 114 a measure that nothing fixes is generalized. So `double` is `int<'u> -> int<'u>`, and `double 3<m>` is `6<m>`. The rows and calls below are changed to match.

The eighty-second set of the expression layer, and the second on inference. Set 110 made `let id x = x` generic, and left `let double x = x + x`. There `x` cannot be of every type: `+` is on numbers and on strings only (sets 44 and 78). So the type variable of `x` cannot simply become a generic parameter, and something has to be said about it.

```
let double x = x + x          what type has x?
├─ int, of any measure        the kind as the chapter says, and as in F#          (decided; the measure by set 114)
│  └─ double 2 is 4;  double 3<m> is 6<m>;  double 2.0 is refused;  for reals a program writes (x: float<_>)
├─ every numeric type         double 2, double 2.0 and double 3<m> all accepted   (not chosen)
│  └─ needs a constraint on a generic parameter, which the spine cannot yet write for x * x
└─ none                       refused until the program writes the type           (not chosen)

where the rule applies        an operand of an arithmetic operation whose type nothing in the definition fixes
where it does not             the kind is fixed by another operand, a literal, an annotation or a use inside the definition
```

Where each entry comes from: `introduction.md` line 165; `native-type-universe.md` §6.3; `closed-set-type-constraints.md` §3.5 item 3; sets 24, 44, 78 and 110.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What type has `x` in `let double x = x + x`? | The integer kind (decided), with a measure that is found as any measure is (set 114) | `rule.arithmetic.default-integer` |
| Is `double` generic? | Not in its type: the type variable is made of the integer kind, and not a generic parameter. In its measure, yes (set 114) | the same rule, an exception to set 110's |
| What fixes the type first? | Anything in the definition: another operand, a literal, an annotation, an application | the same rule: "that nothing in the definition fixes" |
| Does a use after the definition fix it? | No | the same rule: the type is settled when the definition is generalized |

**In a program.**

| Written | Gives |
|---|---|
| `let double x = x + x` | `int<'u> -> int<'u>` |
| `double 2` | `4` |
| `double 2.0` | refused: a real where an integer is required (set 24) |
| `double 3<m>` | `6<m>` |
| `let double (x: float<_>) = x + x` | `float<'u> -> float<'u>` |
| `let next x = x + 1.5` | `float -> float`: the literal fixes the type |
| `let join (x: string) y = x + y` | `string -> string -> string`: the annotation fixes it, and `+` is a concatenation (set 78) |
| `let add x y = x + y in add 1.5 2.5` | refused: `add` is `int<'u> -> int<'u> -> int<'u>`. A use after the definition does not fix the kind |
| `(fun x -> x + x) 2.5` | `5.0`: the argument fixes the type, and a function expression is not a definition |
| `let apply f x = f x in apply (fun a -> a + a) 2.5` | `5.0`, for the same reason |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| A function on reals needs one annotation, or one real literal | `rule.arithmetic.default-integer` |
| The type of a definition does not depend on how it is used later | the same rule |
| `let square x = x * x` is `int<'u> -> int<'u ^ 2>` | the same rule, and set 114. It is the example the chapter gives |
| Nothing is said here about width: `int` has none (set 24) | the default is a kind |

**Five calls I made.**

1. **The type is `int`.** This was the question of the set, and it is decided so. The chapter says so in a sentence written for Clef, and it is F#'s rule.
2. **The measure is not part of the default.** This call was first "the measure is `1`", as F# gives it. Set 114 changed it by decision.
3. **Only where the kind is not fixed.** In `let half x = x / 2.0` the kind is fixed by the literal, and the measure of `x` is not. Whether `half` is then generic in that measure is a later set. *Settled 2026-12-13 by set 114: it is.*
4. **No term.** F# calls this a "default type". One rule does not need a word of its own.
5. **Comparisons are not covered.** `let smaller a b = a < b` puts no kind on `a`: strings and characters are ordered too. That needs a constraint, and is a later set.

**What the other answers would need.** "Every numeric type" needs a way to write the type of `let square x = x * x`: the result has the kind of `x` and the square of its measure, and the spine has no generic parameter that stands for a kind. The chapters reach it another way, with `inline` and a member constraint. "Refused" needs a diagnostic and nothing else.

**Left to later sets.**

- A parameter whose kind is fixed and whose measure is not, `let half x = x / 2.0`. *Settled 2026-12-13 by set 114.*
- A function that is generic over numbers because the program asks for it. The chapters: "a `^typar` can only be generalized at an `inline` definition", with `let inline dot (a: ^V) (b: ^V) = ...`, `native-type-universe.md` lines 931 and 937. *Taken up by set 123.*
- `abs`, `min`, `max` and a comparison on a parameter whose type nothing fixes. *Taken up by sets 113 and 124.*
- The bitwise operations on such a parameter. Their kind is fixed, and their measure is not.

**Found in the chapters, not resolved.**

- **The chapter says `int`.** `introduction.md` line 165, on `let square x = x * x`: "Both numeric kinds (`int` and `float`) support the multiplication (`*`) operator; for unconstrained arithmetic operations, Clef infers the integer kind `int` by default." The paragraph is inherited, and this sentence is in Clef's words.
- **Clef's own chapter refuses a default in another place.** `closed-set-type-constraints.md` §3.5 item 3: "CCS SHALL NOT silently default unsolved closed-set type parameters to `int`." That is about a generic parameter with a closed-set constraint, and not about an operator.
- **The same example is written four times** in `introduction.md`, and `let double x = x * 2` once in `native-type-universe.md` line 939, glossed "a real function".
- **The chapter's next example is the string one:** `let concat (x : string) y = x + y  // string -> string -> string`, `introduction.md` line 172.

:::add{key=rule.arithmetic.default-integer kind=rule parent=sec.expressions.function-definitions keyword=SHALL binds=term.party.implementation
       subject=term.arithmetic outcome=term.type.static.numeric}
Where the type of an operand of an [arithmetic operation][term.arithmetic] is a [type variable][term.type.static.variable] that nothing in the definition fixes, the implementation SHALL make that type variable a [numeric type][term.type.static.numeric] of the [integer kind][term.numeric-kind.integer], whose [measure][term.measure] is found as any measure is, and not a [generic parameter][term.generic-parameter].
:::

:::relate{from=rule.arithmetic.default-integer kind=exception_to to=rule.generalization.function-definition}
:::
