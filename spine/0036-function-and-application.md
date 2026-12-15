---
key: spine-0036
title: Spine 36: the function expression and application
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-12:** a parameter pattern is matched when the application is evaluated, unlike the pattern of a definition expression, which is matched on demand (set 35). The two terms (function expression, application) are treated as accepted with that answer. The rules are still proposals in their wording.

The eighth set of the expression layer. It enters the expression that makes a function and the expression that uses one.

```
expression
├─ function expression     fun p1 ... pn -> body      each p is a pattern, most often a single name
└─ application             f a                        f is applied to the argument a
```

Where each entry comes from: `expressions.md`, "Function Expressions", "Evaluating Function Applications" and "Evaluating Function Expressions".

**What the set says, in order.**

| Question | Answer | Rule |
|---|---|---|
| What is the type of `fun p -> body`? | The function type from the type of `p` to the type of `body` | `rule.function.type` |
| Is `body` evaluated when the function expression is? | No | `rule.function.body-not-evaluated` |
| What type must `f` have in `f a`? | A function type whose parameter type is the type of `a` | `rule.application.function-type` (`CCS8003`) |
| What is the type of `f a`? | The result type of `f` | `rule.application.type-is-result` |
| What does `f a` evaluate? | `f`. Then, where `f` was made by `fun p -> body`, the match expression `match a with \| p -> body` | `rule.application.is-match` |
| And with several parameters? | Nothing is matched until every parameter has its argument | `rule.application.incomplete` |

The fifth rule carries most of the set. From set 30 it gives: `a` is evaluated only as far as `p` needs, which for a single name is not at all; and where `p` does not match, execution ends. From set 33 it gives the premise in `body` that the value of `a` matches `p`. From set 29, `a` is evaluated at most once however often `body` uses it.

**Five calls I made.**

1. **A parameter pattern is matched when the application is evaluated, not when a name is demanded.** This differs from the definition expression (set 35, decided). It is what the chapter says, in a paragraph written for Clef: with `let f = fun [x] y -> y`, "if the result of the completed application `g 3` is demanded, its parameter pattern fails", though `x` is never used. This is the question of the set.
2. **So an application is a match expression, and a definition expression is not.** `(fun p -> body) a` is `match a with | p -> body`. `let p = a in body` is something else where `p` is not a single name.
3. **`fun a b -> e` is not `fun a -> fun b -> e`.** They differ where a pattern can fail: the first fails when both arguments are supplied, the second could fail at the first. With names only there is no difference.
4. **No term "function" for the value, and none for "parameter" or "argument".** They are used as words. Set 26 has the function type.
5. **The type rule says "is the type of".** Generic functions, where the parameter type is filled in at each use, come with inference. *Settled 2026-12-13 by set 110: a definition with parameters is generalized, and each use is instantiated.*

**Left to later sets.**

- Names a function expression uses from around it, and what it keeps of them.
- Function definitions (`let f x = …`), `let rec`, `function` with arms, `inline`.
- Operators as functions: `a + b`.
- What a function asks of its arguments (`require`) and says of its result (`ensure`).
- A function whose parameter pattern can fail is partial in the sense of set 32. With the kinds of pattern.
- `f(a)` written without a space, `f<int>`, and `x |> f`. *`x |> f` is entered with set 101.*

**Found in the chapter, not resolved.**

- **The function-expression section contradicts itself.** It says a function expression with patterns elaborates "as if" written `fun v1 … vn -> let pat1 = v1 … in expr`, and then that the pattern of `fun [x] y -> y` fails when the completed application is demanded. By "Evaluating Definition Expressions" in the same chapter, `let [x] = v1 in y` does not fail, because `x` is not demanded.
- What an application evaluates is stated at line 2582. The form is introduced at line 1412 and the function expression at line 459. None of the three has a requirement keyword.
- "Application Expressions" (lines 1412 to 1496) is mostly about things Clef does not have: `Math.PI.ToString()`, `Console.WriteLine`, object constructors, property setters, optional arguments, "Simple object expression", and "F# resolves the identifier". Under invariant 8 none of it gets an entry.
- Line 496 names `MatchFailureException`, an exception type, to say it is not raised.

:::add{key=sec.expressions.functions kind=section parent=ch.expressions after=sec.expressions.definitions}
# Functions and application
The expression that makes a function, and the expression that applies one.
:::

:::add{key=term.expression.function kind=term parent=term.expression after=term.expression.definition forms="function expression,function expressions"}
# function expression
An [expression][term.expression] whose [value][term.value] is a function: `fun p1 ... pn -> body`. Each `p` is a [pattern][term.pattern], most often a single name, and is a parameter. Within `body`, each name that a parameter binds stands for a part of the argument the function is applied to.
:::

:::add{key=term.expression.application kind=term parent=term.expression after=term.expression.function forms="application,applications"}
# application
An [expression][term.expression] that applies a function to an argument: `f a`. `f a b` is `(f a) b`.
:::

:::add{key=rule.function.type kind=rule parent=sec.expressions.functions keyword=SHALL binds=term.party.implementation
       subject=term.expression.function outcome=term.type.static.function}
The implementation SHALL give the [function expression][term.expression.function] `fun p -> body` the [function type][term.type.static.function] from the type of `p` to the type of `body`, and `fun p1 ... pn -> body` the function type from the type of `p1` to the type of `fun p2 ... pn -> body`.
:::

:::add{key=rule.function.body-not-evaluated kind=rule parent=sec.expressions.functions keyword="SHALL NOT" binds=term.party.implementation
       subject=term.expression.function}
The implementation SHALL NOT evaluate the body of a [function expression][term.expression.function] when the function expression is evaluated.
:::

:::add{key=rule.application.function-type kind=rule parent=sec.expressions.functions keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.application raises=diag.CCS8003}
A program SHALL NOT write an [application][term.expression.application] `f a` in which the [static type][term.type.static] of `f` is not a [function type][term.type.static.function] whose parameter type is the type of `a`.
:::

:::add{key=rule.application.type-is-result kind=rule parent=sec.expressions.functions keyword=SHALL binds=term.party.implementation
       subject=term.expression.application outcome=term.type.static}
The implementation SHALL give the [application][term.expression.application] `f a` the result type of the [function type][term.type.static.function] of `f`.
:::

:::add{key=rule.application.is-match kind=rule parent=sec.expressions.functions keyword=SHALL binds=term.party.implementation
       subject=term.expression.application outcome=term.expression.match}
Where the [value][term.value] of the [application][term.expression.application] `f a` is [demanded][term.demand], the implementation SHALL demand `f`, and where the value of `f` was made by the [function expression][term.expression.function] `fun p -> body`, give the application the value of the [match expression][term.expression.match] `match a with | p -> body`.
:::

:::add{key=rule.application.incomplete kind=rule parent=sec.expressions.functions keyword="SHALL NOT" binds=term.party.implementation
       subject=term.expression.application}
Where a function made by `fun p1 ... pn -> body` is applied to fewer than `n` arguments, the implementation SHALL NOT match any of its [patterns][term.pattern]; once it has `n` arguments `a1` to `an`, the [application][term.expression.application] has the value of `match a1, ..., an with | p1, ..., pn -> body`.
:::
