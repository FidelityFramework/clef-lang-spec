---
key: spine-0035
title: Spine 35: the definition expression
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-12:** a pattern on the left of `let` is matched on demand: not before one of the names it binds is demanded. The term (definition expression) is treated as accepted with that answer. The rules are still proposals in their wording.

The seventh set of the expression layer. Set 29 said what happens to an expression "bound to a name". This set enters the form that binds one.

```
expression
└─ definition expression     let p = e in body
                             p is a pattern, most often a single name
                             e is the defining expression; body is where the names can be used
```

Where each entry comes from: `expressions.md`, "Definition Expressions" and "Value Definition Expressions".

**What the set says, in order.**

| Question | Answer | Rule |
|---|---|---|
| What is the type of `let p = e in body`? | The type of `body` | `rule.definition.type-is-body-type` |
| What is evaluated? | `body`. The defining expression is evaluated only when a name is first demanded, and once (set 29) | `rule.definition.demand` |
| When is a pattern on the left matched? | Not before one of the names it binds is demanded | `rule.definition.pattern-matched-on-demand` |
| What is known in `body`? | For each name, that its value is the part of the value of `e` that the pattern gives it. For a single name, that is the whole value | `rule.premise.definition` |

So in `let y = x + 1 in check y > x then a else b`, "the value of `y` is the value of `x + 1`" is a premise at the check.

**Five calls I made.**

1. **"Definition expression", the chapter's name.** This set covers a value. A function, `let rec`, `let mutable` and `use` are other sets.
2. **Not a match expression.** `match e with | p -> body` evaluates `e` as far as `p` needs when the match is reached (set 30). A definition expression does not evaluate `e` when it is reached. So it is stated directly.
3. **A pattern on the left is matched on demand.** This is the question of the set. It is what set 29 gives for a single name, and what the chapter's own rewriting gives for a pattern: `let tmp = e in let a = … in let b = … in body`, where each `let` is deferred like any other.
4. **The premise is about each name, not about the pattern.** "The value of `e` matches `p`" can be false in `body` under call 3: where `p` can fail to match and no name is demanded, `body` is evaluated and the pattern was never tried. "The value of `a` is that part of the value of `e`" holds whenever `a` has a value.
5. **No terms for "name" or "scope" yet.** Both are used as words. They become terms with the rules about which name a use refers to.

**Exceptions, recorded.** `eager` and the permission to evaluate early, both from set 29, are exceptions to the rule that a pattern is not matched before a name is demanded.

**Left to later sets.**

- The type of the name. `let id x = x in (id 3, id "Three")` uses `id` at two types, so the name does not simply have the type of the defining expression. With inference. *Settled 2026-12-13 by set 110: a definition with parameters is generalized, and each use is instantiated.*
- A pattern on the left that can fail to match, as in `let (Some x) = e`. With the kinds of pattern.
- Function definitions, `let rec`, `let mutable`, `use`. *Settled: function definitions and `let rec` by set 37, `let mutable` by set 40, and `use` on 2026-12-14 by set 144.*
- Which name a use refers to, and a name defined twice.
- When `in` may be left out. It is the offside rule of set 22.

**Found in the chapter, not resolved.**

- Lines 2106 to 2254 have no requirement keyword.
- The section itself never says when the defining expression is evaluated or when a pattern is matched. Both are said 576 lines later, in "Evaluating Definition Expressions" (lines 2684 to 2693), with no requirement keyword: "A simple named pattern does not force an ordinary initializer", and "Demanding an ordinary binding forces only the initializer and pattern structure needed to obtain that binding". That agrees with the decision above. (Corrected 2026-12-12: the first draft of this set said the chapter did not state it.)
- Lines 2165 to 2167 say custom attributes on a local definition are ignored with a warning, "as a result" of which a definition "may not have the `ThreadStatic` or `ContextStatic` attribute". No code is given for the warning.
- Line 2163 says local definitions "are not public and are not subject to arity analysis", with no statement of what that changes.

:::add{key=sec.expressions.definitions kind=section parent=ch.expressions after=sec.expressions.check}
# Definition expressions
The expression that gives a name to another expression.
:::

:::add{key=term.expression.definition kind=term parent=term.expression after=term.expression.check forms="definition expression,definition expressions"}
# definition expression
An [expression][term.expression] that gives names to another expression for use in a body: `let p = e in body`. `p` is a [pattern][term.pattern], most often a single name. `e` is the defining expression. Within `body`, each name that `p` binds stands for the part of the [value][term.value] of `e` that `p` gives it.
:::

:::add{key=rule.definition.type-is-body-type kind=rule parent=sec.expressions.definitions keyword=SHALL binds=term.party.implementation
       subject=term.expression.definition outcome=term.type.static}
The implementation SHALL give the [definition expression][term.expression.definition] `let p = e in body` the [static type][term.type.static] of `body`.
:::

:::add{key=rule.definition.demand kind=rule parent=sec.expressions.definitions keyword=SHALL binds=term.party.implementation
       subject=term.expression.definition}
Where the [value][term.value] of the [definition expression][term.expression.definition] `let p = e in body` is [demanded][term.demand], the implementation SHALL demand `body`.
:::

:::add{key=rule.definition.pattern-matched-on-demand kind=rule parent=sec.expressions.definitions keyword="SHALL NOT" binds=term.party.implementation
       subject=term.expression.definition}
The implementation SHALL NOT match the [pattern][term.pattern] of a [definition expression][term.expression.definition] against its defining expression before the [value][term.value] of a name that the pattern binds is [demanded][term.demand].
:::

:::relate{from=rule.demand.eager kind=exception_to to=rule.definition.pattern-matched-on-demand}
:::

:::relate{from=rule.demand.early-evaluation kind=exception_to to=rule.definition.pattern-matched-on-demand}
:::

:::add{key=rule.premise.definition kind=rule parent=sec.expressions.definitions keyword=SHALL binds=term.party.implementation
       subject=term.expression.definition outcome=term.premise}
In the body of a [definition expression][term.expression.definition], the implementation SHALL record as a [premise][term.premise], for each name that its [pattern][term.pattern] binds, that the [value][term.value] of the name is the part of the value of the defining expression that the pattern gives it.
:::
