---
key: spine-0037
title: Spine 37: defining a function, recursive functions, rec and and
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-12:**

- `rec` can be written on `let`, on `prove let` and on a named lemma (`prove rec name`). It cannot be written on `require let`, and it cannot be written on a module.
- `and` is allowed for types, for declarations and for modules. What follows `and` is a declaration of the same category as the one before it.

Under invariant 8, `require let rec` and `module rec` are not in the language and get no entry, no rule and no diagnostic.

The ninth set of the expression layer. It enters the usual way a function is written, what it is for a function to be recursive, and where `rec` and `and` are written.

```
recursive    said of a function where applying it can lead to applying it again:
             its body uses its own name, or uses a function whose body leads back to it

let rec f p = b1 and g q = b2 in body        f and g can be used in b1 and b2
prove let rec f p : T = b                    the same, for a helper that exists only for contracts
prove rec name (p: T) = b                    the same, for a named lemma
type A = ... and B = ...                     B is a type definition, because A is
```

Where each entry comes from: the decision above; `expressions.md`, "Function Definition Expressions" and "Recursive Definition Expressions"; `erasable-contracts.md` §2 items 6 and 8 and §5 item 2.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is `let f p1 ... pn = b in body`? | `let f = fun p1 ... pn -> b in body` | `rule.definition.function-form` |
| Where is `rec` written? | On a `let` definition, on a `prove let` definition and on a named lemma | `rule.rec.where-written` |
| What does `rec` change? | The names defined can be used in the bodies of the functions defined | `rule.rec.names-in-bodies` |
| What follows `and`? | A declaration of the same category as the one before: a type definition after a type definition, a definition after a definition, a module after a module | `rule.and.same-category` |
| May a contract use a recursive function? | Only one that has a `decreases` clause | `rule.recursive.decreases-in-contract` (`CCS8486`) |

**Five calls I made.**

1. **"The same category" carries `rec` and `prove` with it.** After `let rec f … and g …`, `g` is a `let rec` definition. After `prove let rec a … and b …`, `b` is a `prove let rec` helper. That is how I read "assumes the same category of declaration as the last".
2. **"Recursive" is defined by what the function does, not by the keyword.** `rec` is what lets a function be recursive where it is written. `rule.recursive.decreases-in-contract` is about the function, however it came to be recursive.
3. **Recursion is said of functions only.** Every recursive form in the chapters defines something with parameters. A recursive value is not entered.
4. **No term "function definition", and none for "declaration" or "category".** The first would restate one rule. The other two are words until declarations are entered with modules.
5. **`decreases` is named, not entered.** What it asks and the code `CCS8487` are the next set, with `require` and `ensure`.

**Not covered by the decision, and left open.**

- **A module-level `let` with no `rec`.** Whether a module-level function can use its own name, or a later one, with no `rec` is for the set on modules.
- **What `and` gives besides the category.** That type definitions joined by `and` can use each other's names is for the type layer.

**Left to later sets.**

- `decreases`, `require` and `ensure` at the head of a function.
- Lemmas and `prove let` helpers as forms.
- What a function keeps of the names around it.
- A loop, which has `decreases` too.

**Where the chapters differ from the decision.**

- `namespaces-and-modules.md` lines 23 to 26: "Clef has no `let rec`, no `and` for grouping mutual definitions, and no `module rec`." `program-hypergraph.md` line 233 repeats it. The decision keeps only the last of the three.
- `erasable-contracts.md` lists `require let rec` as rejected under `CCS8484`. That is a diagnostic for something the language does not have.

**Found in the chapters, not resolved.**

- `let rec` is written 61 times in 15 chapters. `set-representation.md` has six at module level.
- "Recursive Safety Analysis" in `inference-constraint-solving.md` is 155 lines with no requirement keyword, and it is inherited. Every recursive value in the chapters is in that section, apart from one layout example.
- The form of a local function definition lists `typar-defns?`, and `expressions.md` line 2160 says a local definition "may not define explicit generic parameters".
- `expressions.md` lines 2298 and 2327 use "SHALL" for capture analysis and show a "generated signature". Both bind a compiler phase, not a party of set 2.
- `CCS8486` is named `LemmaNotTotal` and also covers an ordinary function called from a contract, and "forward/cyclic helper call", which is not about recursion.

:::add{key=sec.expressions.function-definitions kind=section parent=ch.expressions after=sec.expressions.functions}
# Defining a function, and recursive functions
The usual way of writing a function, what it is for a function to be recursive, and where `rec` and `and` are written.
:::

:::add{key=term.recursive kind=term parent=sec.expressions.function-definitions forms="recursive"}
# recursive
Said of a function where applying it can lead to applying it again: its body uses its own name, or uses a function whose body leads back to it.
:::

:::add{key=rule.definition.function-form kind=rule parent=sec.expressions.function-definitions keyword=SHALL binds=term.party.implementation
       subject=term.expression.definition outcome=term.expression.function}
The implementation SHALL treat `let f p1 ... pn = b in body` as the [definition expression][term.expression.definition] `let f = fun p1 ... pn -> b in body`, whose defining expression is a [function expression][term.expression.function].
:::

:::add{key=rule.rec.where-written kind=rule parent=sec.expressions.function-definitions keyword=MAY binds=term.party.program
       subject=term.recursive}
A program MAY write `rec` on a `let` definition, on a `prove let` definition and on a named lemma, as `prove rec name`, to define functions that are [recursive][term.recursive].
:::

:::add{key=rule.rec.names-in-bodies kind=rule parent=sec.expressions.function-definitions keyword=SHALL binds=term.party.implementation
       subject=term.recursive}
Within the bodies of the functions that a definition written with `rec` defines, the implementation SHALL let each name that the definition defines, and each name defined by a definition joined to it by `and`, stand for the function it defines.
:::

:::add{key=rule.and.same-category kind=rule parent=sec.expressions.function-definitions keyword=SHALL binds=term.party.implementation
       subject=term.expression.definition}
The implementation SHALL read what follows `and` as a declaration of the same category as the one before it: a [type definition][term.type.definition] after a type definition, a definition after a definition, with `rec` and `prove` where the one before has them, and a module after a module.
:::

:::add{key=diag.CCS8486 kind=diagnostic parent=ch.erasable-contracts code=CLEF5005}
# CCS8486
A recursive function used in a contract has no `decreases` clause.
:::

:::add{key=rule.recursive.decreases-in-contract kind=rule parent=sec.contracts.contexts keyword="SHALL NOT" binds=term.party.program
       subject=term.recursive cond=term.context.contract raises=diag.CCS8486}
A program SHALL NOT use, in a [contract context][term.context.contract], a [recursive][term.recursive] function that has no `decreases` clause.
:::
