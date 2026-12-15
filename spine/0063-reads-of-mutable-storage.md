---
key: spine-0063
title: Spine 63: an expression that reads mutable storage
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** all three. An expression that reads mutable storage is evaluated where it is written, whether it is bound to a name, passed as an argument or made an element. The alternative considered kept the rule to `let`. The rest of the set was not asked about and is treated as accepted.

The thirty-fifth set of the expression layer. Set 62 was decided: after `let old = a.[0]` and `a.[0] <- 9`, `old` is the value from before. Until now a name waited to be evaluated until it was first used (set 29), whatever its expression was. This set enters the exception: an expression that reads mutable storage does not wait.

```
an expression
├─ that reads mutable storage     a.[0]    x + 1 (x mutable)    c.Value    count ()
│     evaluated where it is written: at the definition, the application or the making
└─ that reads none                1 + 2    expensive ()
      evaluated when its value is first demanded                              (set 29)
```

Where each entry comes from: the decision of set 62; sets 29, 40, 45 and 61.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is a read? | A use of mutable storage: the name of a mutable variable, a field access to a mutable field, an index expression on a mutable array or a view of one | `term.read` |
| When does an expression read? | Where it contains a read, or calls a function whose body reads. The body of a function expression does not count for the expression around it | `term.read` |
| `let x = e in body`, where `e` reads | `e` is evaluated when the definition is, before `body` | `rule.read.evaluated-where-bound` |
| `f e`, where `e` reads | `e` is evaluated when the application is, before the body of `f` | `rule.read.evaluated-where-passed` |
| `(e, …)`, `Some e`, `{ F = e }`, `[ e ]`, `e :: xs`, where `e` reads | `e` is evaluated when the value is made | `rule.read.evaluated-where-made-element` |

**In a program.**

```
let a = mutable [1; 2; 3]

let old = a.[0]              // read here: old is 1
let get = fun () -> a.[0]    // not read here: a function body is evaluated when it is called
let p = (a.[1], expensive ())    // a.[1] is read here; expensive () waits

a.[0] <- 9
a.[1] <- 9

old                          // 1
get ()                       // 9
match p with (x, _) -> x     // 2
```

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `let y = x + 1`, with `x` a mutable variable, reads `x` at the definition | `rule.read.evaluated-where-bound`. Set 40 said otherwise, and its row is changed |
| A name from `let` and a name from a pattern now agree: each is what the storage held where the name was made | this set, and set 61 |
| An expression that reads none still waits, and is evaluated at most once | set 29, unchanged |
| A read is still not an effect, and an expression that reads can be pure | set 31, unchanged. A contract can read mutable storage |
| Evaluating an expression that reads, where it is written, can end execution there: `let v = a.[9]` on an array of three, though `v` is never used | set 62: the index expression is partial |
| The expression is evaluated as far as its value. An element of that value that reads none still waits | set 45 |

**Five calls I made.**

1. **The rule reaches an argument and an element, and not only a definition.** You decided the definition. This is the question of the set.
2. **"Read" is a term, beside "effect".** Set 31 decided that reading mutable storage is not an effect, and that stands: a contract may read. So the two are separate properties of an expression.
3. **Reading is judged from the text,** as pure is in set 31. `if false then a.[0] else 0` reads.
4. **A function expression does not read for what is in its body.** `fun () -> a.[0]` reads each time it is called, and not where it is written.
5. **Three rules, one for each place set 29 and set 45 let an expression wait.** Each is recorded as an exception to the rule it sets aside.

**Left to later sets.**

- **A function received as a value.** Whether `f ()` reads is not known where `f` is a parameter: the type of a function does not say. Set 31 has the same gap for pure. Both are for the layer that says what a function may do.
- **An index expression on an array a function is given.** Whether it is a read depends on whether the array is mutable, which the type does not say. With the access layer.

**Found, not resolved.**

- **An expression with an effect and no read still waits.** By set 31, `let x = (trace 1; 42) in body` prints nothing until `x` is first used, and nothing at all if it never is. That was a consequence I listed in set 31, and it was not asked about. With this set, `let n = count ()` is evaluated at the definition where `count` reads, and waits where `count` only stores.
- **Where the chapter differs from the decision.** `expressions.md`, "Default Demand and Sharing": "Merely binding, passing or capturing that computation SHALL NOT force it, except at an explicit eager frontier". It makes no exception for an expression that reads mutable storage. In the chapter, the value from before is got by writing `eager`: `let old = eager a.[0]`.

:::add{key=term.read kind=term parent=sec.expressions.mutable-storage forms="read,reads,reads mutable storage"}
# read
A use of [mutable storage][term.mutable-storage]: the name of a [mutable variable][term.mutable-storage.variable], a [field access][term.expression.field-access] to a [mutable field][term.mutable-storage.field], or an [index expression][term.expression.index] on a [mutable array][term.array.mutable] or a [view][term.view] of one. An [expression][term.expression] reads where it contains a read, or calls a function whose body reads. What is in the body of a [function expression][term.expression.function] does not count for the expression around it.
:::

:::add{key=rule.read.evaluated-where-bound kind=rule parent=sec.expressions.mutable-storage keyword=SHALL binds=term.party.implementation
       subject=term.expression.definition cond=term.read}
Where the [value][term.value] of the [definition expression][term.expression.definition] `let p = e in body` is [demanded][term.demand] and `e` [reads][term.read], the implementation SHALL demand `e`, and then demand `body`.
:::

:::relate{from=rule.read.evaluated-where-bound kind=exception_to to=rule.demand.not-evaluated-for-being-bound}
:::

:::add{key=rule.read.evaluated-where-passed kind=rule parent=sec.expressions.mutable-storage keyword=SHALL binds=term.party.implementation
       subject=term.expression.application cond=term.read}
Where the [value][term.value] of an [application][term.expression.application] is [demanded][term.demand] and an argument [reads][term.read], the implementation SHALL demand that argument before it evaluates the body of the function, and demand such arguments in the order written.
:::

:::relate{from=rule.read.evaluated-where-passed kind=exception_to to=rule.demand.not-evaluated-for-being-bound}
:::

:::add{key=rule.read.evaluated-where-made-element kind=rule parent=sec.expressions.mutable-storage keyword=SHALL binds=term.party.implementation
       subject=term.read cond=term.value}
Where an [expression][term.expression] that makes a [value][term.value] with elements is evaluated and the expression given for an element [reads][term.read], the implementation SHALL demand that expression when the value is made, and demand such expressions in the order written.
:::

:::relate{from=rule.read.evaluated-where-made-element kind=exception_to to=rule.demand.not-evaluated-for-being-an-element}
:::
