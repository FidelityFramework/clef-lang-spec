---
key: spine-0123
title: Spine 123: arithmetic in an inline definition
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** in `let inline double x = x + x`, `x` is any type that `+` applies to. The project owner's words: "Yes, generic". The alternative considered was that `inline` changes no type. The other calls in this set are proposals in their wording.

The ninety-fourth set of the expression layer, and the fourteenth on inference. Set 111 decided that in `let double x = x + x` the operand is of the integer kind, and left "a function that is generic over numbers because the program asks for it". The chapters' way to ask is `inline`.

```
let double x = x + x                 x is of the integer kind                              (set 111, decided)
let inline double x = x + x          inline definition
├─ x is a generic parameter: any type that + applies to                                    (decided)
│  ├─ double 2           4
│  ├─ double 1.5         3.0
│  ├─ double "ab"        "abab"        + on two strings is a concatenation                 (set 78)
│  ├─ double true        refused: + does not apply to a Boolean
│  └─ the result type is found at each use, by the rules of the operation
│     └─ let inline square x = x * x        square 2.0<m> is 4.0<m^2>
└─ x is of the integer kind, as in any definition: inline changes no type                  (not chosen)
```

Where each entry comes from: `native-type-universe.md` §6.3, "Inline Semantics"; `types-and-type-constraints.md`, "Type Constraints", on member constraints; sets 27, 44, 78, 110 and 111.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is an inline definition? | A definition expression written with `inline` | `term.expression.definition.inline` |
| In one, what is an operand type that nothing fixes? | A generic parameter (decided) | `rule.inline.operand-generic` |
| What type has the operation at a use? | What the rules of the operation give for the type supplied | the same rule |
| What may be supplied? | A type that the rules of the operation accept | `rule.inline.operation-applies` |
| And where another definition passes on a type that nothing fixes? | It is as if the operation were in that definition | `rule.inline.requirement-carries` |

**In a program.** I ran the F# column.

| Written | Gives | F# |
|---|---|---|
| `let inline double x = x + x` | generic in the type of `x` | the same, written with a member constraint |
| `double 2` | `4` | the same |
| `double 1.5` | `3.0` | the same |
| `double "ab"` | `"abab"` | the same |
| `double true` | refused | refused: "The type 'bool' does not support the operator '+'" |
| `let inline square x = x * x`, and then `square 2.0<m>` | `4.0<m^2>` | the same |
| `let inline scale x = x * 2` | `int<'u> -> int<'u>`: the literal fixes the kind, and `inline` changes nothing | `int -> int` |
| `let twice x = double x` | `int<'u> -> int<'u>`: `twice` is not inline, so its `x` is of the integer kind (set 111) | `int -> int` |
| `let inline twice x = double x` | generic, as `double` is | the same |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| A definition that is not inline is never generic in a number's kind | set 111 |
| An inline definition whose operand types are all fixed has the type it would have without `inline` | `rule.inline.operand-generic` speaks only of a type that nothing fixes |
| The measure of the result is found at each use too | sets 44 and 114: a product has the product of the measures |
| Nothing about an inline definition is left to run time | set 27, `rule.constraint.member.not-left-to-run-time` |

**Six calls I made.**

1. **In an inline definition the operand is generic.** This was the question of the set, and it is decided so. Clef's own chapter says `inline` is "mandatory" for it.
2. **The set says what the constraint does, and not how it is written.** The chapters write a member constraint on a variable of the form `^a`. A member is not entered in the spine. Here the requirement is that the operation applies to the type supplied, checked at each use.
3. **The type of `double` cannot yet be written by a program.** Its result type depends on the type supplied. The written form comes with members.
4. **Only arithmetic operations.** A comparison needs no `inline`: it has its own constraint (set 113). `abs`, `min` and the elementary functions on a type that nothing fixes are left.
5. **Nothing else about `inline` is entered.** The chapter says the body is expanded where it is used. In this layer that changes nothing a program can see. The chapter's second use, a view over a buffer on the stack, belongs to the representation layer.
6. **The diagnostic is the mismatch, `CCS8003`.** The catalogue has no code for an operation that does not apply to a type supplied.

**The alternative.** `inline` changes no type: `let inline double x = x + x` is on integers. Clef then has no function that is generic over the kind of a number, and a program writes one function for each kind.

**Left to later sets.**

- Members, the written form of a member constraint, and a variable of the form `^a`. *Settled 2026-12-14 by sets 146 and 153 (members entered; member constraints use `'a`, no `^a`).*
- A list of generic parameters on an inline definition, which by set 120 would have to write the constraint.
- `abs`, `min`, `max`, the bitwise operations and the elementary functions in an inline definition. *Taken up by set 124.*
- `inline` with `rec`. *Taken up by set 137.*
- What `inline` does to how a function is compiled, and the view over a stack buffer.

**Found in the chapters, not resolved.**

- **Clef's own section makes `inline` a matter of meaning.** `native-type-universe.md` §6.3: "`inline` is a semantic tool, not an optimization hint", and "the keyword is mandatory in exactly two cases": an "SRTP-constrained definition", because "a `^typar` can only be generalized at an `inline` definition", and "Lifting a scope-bounded buffer". "Everywhere else `inline` is discouraged".
- **The form of the constraint is inherited.** `types-and-type-constraints.md` line 336: `val inline (+) : ^a -> ^b -> ^c when (^a or ^b) : (static member (+) : ^a * ^b -> ^c)`. The same passage: "Uses of overloaded operators do not result in generalized code unless definitions are marked as inline."
- **No code for an operation that does not apply.** I searched `error-handling.md` for "SRTP", "member constraint" and "witness".

:::add{key=term.expression.definition.inline kind=term parent=term.expression.definition forms="inline definition,inline definitions"}
# inline definition
A [definition expression][term.expression.definition] written with `inline`: `let inline f p1 ... pn = e`.
:::

:::add{key=rule.inline.operand-generic kind=rule parent=sec.expressions.function-definitions keyword=SHALL binds=term.party.implementation
       subject=term.expression.definition.inline outcome=term.generic-parameter}
In an [inline definition][term.expression.definition.inline], where the type of an operand of an [arithmetic operation][term.arithmetic] is a [type variable][term.type.static.variable] that nothing in the definition fixes, the implementation SHALL make that type variable a [generic parameter][term.generic-parameter] of the definition, and give the operation, at each use of the definition, the type that the rules of the operation give for the type supplied.
:::

:::relate{from=rule.inline.operand-generic kind=exception_to to=rule.arithmetic.default-integer}
:::

:::add{key=rule.inline.operation-applies kind=rule parent=sec.expressions.function-definitions keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.definition.inline raises=diag.CCS8003}
A program SHALL NOT supply, by [instantiation][term.instantiation], for a [generic parameter][term.generic-parameter] that an [inline definition][term.expression.definition.inline] has for an operand of an [arithmetic operation][term.arithmetic], a type that the rules of that operation do not accept.
:::

:::add{key=rule.inline.requirement-carries kind=rule parent=sec.expressions.function-definitions keyword=SHALL binds=term.party.implementation
       subject=term.expression.definition.inline}
Where a definition supplies, for a [generic parameter][term.generic-parameter] that an [inline definition][term.expression.definition.inline] has for an operand of an [arithmetic operation][term.arithmetic], a [type variable][term.type.static.variable] that nothing in the supplying definition fixes, the implementation SHALL treat that type variable as the type of an operand of that operation in the supplying definition.
:::
