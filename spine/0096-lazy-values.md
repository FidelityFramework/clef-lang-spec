---
key: spine-0096
title: Spine 96: lazy values
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** `lazy e` holds `e` back until the lazy value is forced, whatever `e` does. The project owner's words: "Yes, until forced". The other calls in this set are proposals in their wording.

The sixty-seventh set of the expression layer. Set 29 left "`lazy expr`, `Lazy<'T>`" for later. Since then two decisions have said what does not wait: an expression that reads mutable storage (set 63), and one that is not pure (set 64). Each is evaluated where it is written. This set enters the form that makes such an expression wait.

```
when is e evaluated?
├─ let x = e, e pure               when x is first needed, once                 (set 29)
├─ let x = e, e has an effect      where it is written                          (set 64)
├─ let v = lazy e                  when v is first forced, once                 (this set, decided)
└─ let s = seq { e }               in each iteration                            (set 90)
```

Where each entry comes from: `lazy-representation.md` §1, §9.1, §10 and §11 item 7; `expressions.md` line 506, which calls `lazy expr` a "delayed expression"; sets 29, 63, 64 and 90.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What type has `lazy e`? | `Lazy<T>`, where `T` is the type of `e` | `rule.lazy-expression.type` |
| What is evaluated when the lazy value is made? | Nothing of `e`, whatever `e` does | `rule.lazy-expression.deferred` (decided) |
| How does a program get the value? | `Lazy.force v` | `rule.lazy.force.supplied` |
| What type has `Lazy.force v`? | `T`, where `v` has the type `Lazy<T>` | `rule.lazy.force.type` |
| What does forcing do? | The first force evaluates `e` and keeps its value. Every later force gives that value and evaluates nothing | `rule.lazy.force.once` |

**In a program.**

| Written | Gives |
|---|---|
| `let v = lazy (trace 1; 42)` | a lazy value. `trace 1` is not evaluated |
| `Lazy.force v` | `trace 1` is evaluated; the value is `42` |
| `Lazy.force v`, a second time | `42`. Nothing is evaluated |
| `let x = (trace 1; 42)`, with no `lazy` | `trace 1` is evaluated here, where it is written (set 64) |
| a `v` that is never forced | `trace 1` is never evaluated |
| `let v = lazy c.Value`, then `c.Value <- 9`, then `Lazy.force v` | `9`: the field is read at the first force. A later assignment does not change what `v` gives |
| `v + 1`, with `v` of the type `Lazy<int>` | refused: a lazy value is not a number. `Lazy.force v + 1` is accepted |
| `lazy 42` | a `Lazy<int>`. Nothing waits that would not have waited anyway |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Making a lazy value has no effect | `rule.lazy-expression.deferred` |
| An effect in `e` happens once at most, however often the value is forced | `rule.lazy.force.once` |
| A lazy value differs from a sequence in exactly this: its expression is evaluated once, and a sequence's body in each iteration | this set and the decision on set 90 |
| A lazy value differs from a function of `()` in the same way: a function's body is evaluated at each application | set 36 |
| `Lazy.force v` is not pure where `e` is not, at the first force | the effect happens then |
| Passing a lazy value to a function, or storing it, forces nothing | it is a value. Only `Lazy.force` forces |

**Five calls I made.**

1. **`lazy e` holds `e` back even where `e` has an effect or reads mutable storage.** This was the question of the set, and the answer was yes. It is what gives the form a use: a pure `e` waits without it.
2. **"Lazy expression", "lazy value" and "force" are the terms.** The inherited section says "delayed expression"; the chapter written for Clef says "lazy value" and "force".
3. **Forcing is written `Lazy.force v`,** as the chapter writes it. Names with a module before them are entered with modules; this one is entered whole.
4. **`Lazy.create` is not entered.** The chapter says `lazy expr` "desugars to" `Lazy.create (fun () -> expr)`. A program has no need to write it.
5. **The value is kept after the first force.** The chapter requires it, and it agrees with set 29: an expression is evaluated once.

**Left to later sets.**

- Whether two lazy values may be compared. *Settled 2026-12-13 by set 97:* no.
- A lazy value forced from more than one thread: the chapter's "single-forcer discipline", §11 item 8.
- Where a lazy value is stored and how long it lives: §11 items 1 to 6.
- `eager` applied to a lazy value, and a lazy value in a contract.
- `Cold<'T>` and `Incremental<'T>`, which `expressions.md` names beside `Lazy<'T>`. *Settled 2026-12-14 by set 149: `Incremental<'T>` is kept, `Cold<'T>` is dropped.*

**Found in the chapters, not resolved.**

- **By the chapters an effect waits anyway.** `expressions.md`, "Default Demand and Sharing", defers an effect in an ordinary definition; the decision on set 64 does not. So in the chapters `lazy` adds a type and a function to an expression that would have waited; here it is the only way to make an effect wait.
- **The chapter's example is the one in the table:** `lazy (printfn "Computing..."; 42)`, with "Prints, returns 42" at the first force and "Returns the cached 42 without printing" at the second.

:::add{key=sec.expressions.lazy kind=section parent=ch.expressions after=sec.expressions.sequences}
# Lazy values
An expression kept unevaluated until a program asks for its value, and then evaluated once.
:::

:::add{key=term.lazy-value kind=term parent=sec.expressions.lazy forms="lazy value,lazy values"}
# lazy value
A [value][term.value] of a type `Lazy<T>`: an [expression][term.expression] of the type `T` that has not been evaluated, or, once it has been [forced][term.lazy-value.force], the value it gave.
:::

:::add{key=term.lazy-value.force kind=term parent=term.lazy-value forms="force,forces,forced,forcing"}
# force
To ask a [lazy value][term.lazy-value] for the [value][term.value] of its expression: `Lazy.force v`.
:::

:::add{key=term.expression.lazy kind=term parent=term.expression forms="lazy expression,lazy expressions"}
# lazy expression
An [expression][term.expression] that makes a [lazy value][term.lazy-value] from another expression without evaluating it: `lazy e`.
:::

:::add{key=rule.lazy-expression.type kind=rule parent=sec.expressions.lazy keyword=SHALL binds=term.party.implementation
       subject=term.expression.lazy outcome=term.type.static}
The implementation SHALL give the [lazy expression][term.expression.lazy] `lazy e` the [static type][term.type.static] `Lazy<T>`, where `T` is the static type of `e`.
:::

:::add{key=rule.lazy-expression.deferred kind=rule parent=sec.expressions.lazy keyword="SHALL NOT" binds=term.party.implementation
       subject=term.expression.lazy}
Where the [value][term.value] of the [lazy expression][term.expression.lazy] `lazy e` is [demanded][term.demand], the implementation SHALL NOT demand `e`, whether or not `e` is [pure][term.pure] and whether or not it [reads][term.read].
:::

:::add{key=rule.lazy.force.supplied kind=rule parent=sec.expressions.lazy keyword=SHALL binds=term.party.implementation
       subject=term.lazy-value.force}
The implementation SHALL supply the function `Lazy.force`, which [forces][term.lazy-value.force] a [lazy value][term.lazy-value].
:::

:::add{key=rule.lazy.force.type kind=rule parent=sec.expressions.lazy keyword=SHALL binds=term.party.implementation
       subject=term.lazy-value.force outcome=term.type.static}
The argument of `Lazy.force` is required to have a [static type][term.type.static] `Lazy<T>`, and the implementation SHALL give the result the type `T`.
:::

:::add{key=rule.lazy.force.once kind=rule parent=sec.expressions.lazy keyword=SHALL binds=term.party.implementation
       subject=term.lazy-value.force}
The first time the [lazy value][term.lazy-value] that `lazy e` made is [forced][term.lazy-value.force], the implementation SHALL [demand][term.demand] `e`, keep its [value][term.value] and give it; at every later force of that lazy value it gives the kept value and evaluates nothing of `e`.
:::
