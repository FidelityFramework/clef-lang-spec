---
key: spine-0124
title: Spine 124: the other operations on a type that nothing fixes
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** in `let f x = abs x`, where nothing fixes the type, `x` is of the integer kind by default, as an operand of an arithmetic operation is. The project owner's words: "Yes, as arithmetic". The alternative considered was that the program is refused. The other calls in this set are proposals in their wording.

The ninety-fifth set of the expression layer, and the fifteenth on inference. Sets 111 and 123 speak of "an operand of an arithmetic operation". Set 111 left `abs`, `min`, `max` and the bitwise operations, and set 123 added the elementary functions. This set goes through every operation the spine has on numbers and says what each gives where nothing fixes the type of its argument. One of them needs a rule.

```
let f x = op x          where nothing else fixes the type of x
├─ the operation fixes the kind                       nothing to decide; the measure is found as any is
│  ├─ float x                     x is of the integer kind                                 (set 49)
│  ├─ floor x, ceiling x …        x is of the real kind                                    (set 49)
│  ├─ sqrt x                      float<'u> -> float<'u^(1/2)>                             (sets 83, 114, 125)
│  ├─ sin x, exp x …              float -> float, with the measure 1                       (set 104)
│  └─ x &&& y, x <<< n …          int, with the measure 1                                  (set 50)
├─ the operation is on any ordered type               x is generic, with a comparison constraint
│  └─ min a b, max a b, clamp lo hi x, compare a b                                         (sets 82, 94, 113)
└─ the operation is on a number of any kind
   ├─ x + x, x * x, -x, x ** n    the integer kind; generic if the definition is inline    (sets 111, 123)
   └─ abs x
      ├─ as arithmetic: the integer kind; generic if the definition is inline               (decided)
      └─ refused: the program writes the type                                               (not chosen)
```

Where each entry comes from: sets 44, 49, 50, 82, 83, 89, 98, 104, 111, 113, 114 and 123.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| In `let f x = abs x`, what is `x`? | Of the integer kind, as an operand of an arithmetic operation is (decided) | `rule.abs.argument-as-operand` |
| And in `let inline mag x = abs x`? | Generic: any numeric type | the same rule, and set 123 |

**In a program.** I ran the F# column.

| Written | Gives | F# |
|---|---|---|
| `let f x = abs x` | `int<'u> -> int<'u>` | `int -> int` |
| `let inline mag x = abs x` | generic: `mag -3` is `3`, `mag -2.5` is `2.5` | the same |
| `let n x = -x` | `int<'u> -> int<'u>` (set 111: a negation is an arithmetic operation) | `int -> int` |
| `let g a b = min a b` | `'a -> 'a -> 'a`, with a comparison constraint | the same |
| `let r x = sqrt x` | `float<'u> -> float<'u^(1/2)>` (changed with set 125) | `float -> float` |
| `let c x = float x` | `int<'u> -> float<'u>` | `int -> float` |
| `let b x y = x &&& y` | `int -> int -> int` | the same |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `min`, `max` and `clamp` are generic with no `inline` | set 113: a comparison constraint is found wherever a definition applies an ordering, and set 82 says the three choose by ordering |
| Where an operation fixes the kind, the default of set 111 is never reached | set 111 speaks of a type variable that nothing fixes |
| `sqrt` is generic in a measure with no `inline` | set 114: a measure that nothing fixes is generalized |
| A bitwise operation and an elementary function fix the measure too: it is `1` | sets 50 and 104 |
| In `let p a b = a ** b`, `a` and `b` are of the integer kind | set 98: a power is an arithmetic operation, and with an integer `a` the exponent is an integer |

**Three calls I made.**

1. **`abs` goes with arithmetic.** This was the question of the set, and it is decided so. `abs x` is a number of the kind of `x`, as `-x` is, and set 89 enters it beside negation.
2. **One rule, which hands `abs` to sets 111 and 123.** It does not say "integer" again. If the default of set 111 is ever changed, `abs` follows.
3. **Nothing else needs a rule.** I read every rule in the spine whose key ends in `supplied`, and searched every set for a rule whose argument may be of any numeric type. `abs` is the only one (set 89, `rule.abs.type`). `compare` goes with `min`: it is by ordering (set 94). `fma` is on the real kind (set 108).

**The alternative.** Refused: `let f x = abs x` needs an annotation. `abs` would then be the one operation on numbers with no default.

**Left to later sets.**

- A program's own type in an arithmetic operation, with members.
- Whether a bitwise operation should carry a measure. Set 50 gives the measure `1`.

**Found in the chapters, not resolved.**

- Nothing new. The chapter's default is stated for "unconstrained arithmetic operations" (`introduction.md` line 165), and names no function.

:::add{key=rule.abs.argument-as-operand kind=rule parent=sec.expressions.function-definitions keyword=SHALL binds=term.party.implementation
       subject=term.arithmetic outcome=term.type.static.numeric}
Where the type of the argument of `abs` is a [type variable][term.type.static.variable] that nothing in the definition fixes, the implementation SHALL treat it as the type of an operand of an [arithmetic operation][term.arithmetic].
:::
