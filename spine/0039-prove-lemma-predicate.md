---
key: spine-0039
title: Spine 39: prove, lemmas, and named predicates
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-12:** accepted as drafted. A lemma is used by applying it inside a `prove` clause, as in `prove (leftIdentity x)`, or as a step in the body of another lemma. The expression of a `prove` clause is Boolean or unit.

The eleventh set of the expression layer. It enters the `prove` clause, the lemma, and the named `require` predicate.

```
prove e                          a clause in a body: e holds here, and is known in what follows

prove name (p: T) =              a lemma: a function that exists only to be proved
    require r                    what a use of the lemma has to establish
    steps
    ensure e                     what the lemma establishes

require name (p: T) = e          a named predicate: a Boolean function for use in contracts
```

Where each entry comes from: `erasable-contracts.md` §1 (the row for `prove`), §2 item 6; `namespace-and-module-signatures.md` lines 467 to 473, the one lemma written out in the specification.

**A lemma is a function, and set 38 already says what it does.**

| What a lemma is for | From |
|---|---|
| Proving it: at the end of its body, `e` is true | `rule.ensure.obligation`, set 38 |
| Its `require` is known in its body | `rule.require.premise`, set 38 |
| Using it: at each application, `r` is an obligation and `e` becomes a premise | `rule.require.obligation` and `rule.ensure.premise`, set 38 |
| A lemma that uses itself has a `decreases` | set 37: its body is an erased context |
| Nothing in it executes | set 11: it is inside a `prove` |

**What the set adds.**

| Question | Answer | Rule |
|---|---|---|
| Where may a `prove` clause stand? | Wherever an expression can, in a body | `rule.prove.in-expression-position` |
| What type has its expression? | Boolean, or unit | `rule.prove.boolean-or-unit` (`CCS8003`) |
| What does a Boolean `prove e` ask? | That `e` is true there | `rule.prove.obligation` |
| What is known after a `prove` clause? | That `e` is true, where it is Boolean; and what the lemmas applied in it establish | `rule.prove.premise` |
| What type has the clause itself? | Unit | `rule.prove.type-is-unit` |
| What is `prove name p1 ... pn = body`? | A function `name` whose result has the unit type | `rule.lemma.is-function` |
| Where may a lemma be defined? | At module level | `rule.lemma.at-module-level` |
| Where may a lemma be used? | Only inside a `prove` clause or the body of a lemma | `rule.lemma.only-in-prove` (`CCS8485`) |
| May `ensure` come last in a lemma? | Yes, and the body is then as if `()` followed | `rule.ensure.last-in-lemma`, `rule.lemma.ends-in-ensure` |
| What is `require name p1 ... pn = e`? | A function `name` whose result has the Boolean type | `rule.require.predicate-is-function` |
| Where may a named predicate be used? | Not in an executable context | `rule.require.predicate-not-in-executable` (`CCS8485`) |

**Five calls I made.**

1. **A lemma is used by applying it inside a `prove` clause.** `prove (leftIdentity x)` records "`combine empty x = x`" for what follows. So the expression of a `prove` clause is Boolean, or it is unit and made of lemma applications. This is the question of the set: the chapters never show a lemma being used.
2. **"Lemma" is a term. "Named predicate" is not.** A lemma has rules of its own. A named predicate is a Boolean function with one restriction, and set 12 already calls it "a named `require` predicate" in words.
3. **`ensure` may come last in a lemma.** Set 38 puts `ensure` at the head of a function. In a lemma the proof steps come first and the conclusion last, which is how the chapter's "MAY terminate directly on a final `ensure P`" reads.
4. **A `prove` clause has the unit type.** So a lemma body that ends in one needs no `()`. The chapter states that as a special permission.
5. **"What follows" is the second part of a sequential expression.** `prove e; rest` makes `e` known in `rest` (set 31).

**Left to later sets.**

- `prove (e)` at module level, and what "from that point onward" means in a module.
- A `prove` law with no body, in a signature.
- `prove let` and `require let` as forms. Set 11 has their context rules.
- The standard modules `Proof`, `Trace` and `Distribution`.
- `for x in xs -> e` as an expression that speaks of every element.

**Found in the chapters, not resolved.**

- **The specification writes out one lemma,** in `namespace-and-module-signatures.md`, and shows none being used. It shows no named `require` predicate and no `prove` clause inside a body.
- `prove` has five roles in `erasable-contracts.md`: a clause in a body, a parenthesized clause at module level, a named lemma, a law with no body in a signature, and `prove let`. They are described in three sections.
- `CCS8485` is described two ways for a lemma: "called outside `prove`" and "used in runtime code". A lemma applied inside a `require` is outside `prove` and not in runtime code.

:::add{key=kw.prove kind=construct parent=ch.erasable-contracts}
# prove
States something that holds where it is written: `prove e`. Also defines a [lemma][term.lemma]: `prove name (p: T) = body`.
:::

:::add{key=term.lemma kind=term parent=kw.prove forms="lemma,lemmas,named lemma"}
# lemma
A function defined with `prove name (p: T) = body`, which exists only to be proved. Its result has the [unit type][term.type.static.unit]. Its `ensure` clause says what it establishes, and applying it makes that known.
:::

:::add{key=rule.prove.in-expression-position kind=rule parent=kw.prove keyword=MAY binds=term.party.program
       subject=kw.prove outcome=term.position.expression}
A `prove` clause MAY appear in [expression position][term.position.expression].
:::

:::add{key=rule.prove.boolean-or-unit kind=rule parent=kw.prove keyword="SHALL NOT" binds=term.party.program
       subject=kw.prove raises=diag.CCS8003}
A program SHALL NOT write a `prove` clause whose expression has neither the [Boolean type][term.type.static.boolean] nor the [unit type][term.type.static.unit].
:::

:::add{key=rule.prove.obligation kind=rule parent=kw.prove keyword=SHALL binds=term.party.implementation
       subject=kw.prove outcome=term.obligation}
At a `prove` clause whose expression has the [Boolean type][term.type.static.boolean], the implementation SHALL take the [obligation][term.obligation] that the [value][term.value] of the expression is `true`.
:::

:::add{key=rule.prove.premise kind=rule parent=kw.prove keyword=SHALL binds=term.party.implementation
       subject=kw.prove outcome=term.premise}
In the second part of a [sequential expression][term.expression.sequential] whose first part is a `prove` clause, the implementation SHALL record as [premises][term.premise] that the [value][term.value] of the clause's expression is `true`, where it has the Boolean type, and the premises recorded at each [application][term.expression.application] of a [lemma][term.lemma] in the clause.
:::

:::add{key=rule.prove.type-is-unit kind=rule parent=kw.prove keyword=SHALL binds=term.party.implementation
       subject=kw.prove outcome=term.type.static.unit}
The implementation SHALL give a `prove` clause the [unit type][term.type.static.unit].
:::

:::add{key=rule.lemma.is-function kind=rule parent=kw.prove keyword=SHALL binds=term.party.implementation
       subject=term.lemma outcome=term.expression.function}
The implementation SHALL treat `prove name p1 ... pn = body` as defining `name` to be the function `fun p1 ... pn -> body`, whose result has the [unit type][term.type.static.unit].
:::

:::add{key=rule.lemma.at-module-level kind=rule parent=kw.prove keyword=MAY binds=term.party.program
       subject=term.lemma outcome=term.position.module-level}
A [lemma][term.lemma] MAY be defined at [module level][term.position.module-level].
:::

:::add{key=rule.lemma.only-in-prove kind=rule parent=kw.prove keyword="SHALL NOT" binds=term.party.program
       subject=term.lemma raises=diag.CCS8485}
A program SHALL NOT use a [lemma][term.lemma] anywhere but inside a `prove` clause or the body of a lemma.
:::

:::add{key=rule.ensure.last-in-lemma kind=rule parent=kw.ensure keyword=MAY binds=term.party.program
       subject=kw.ensure}
An `ensure` clause MAY be the last clause of the body of a [lemma][term.lemma].
:::

:::add{key=rule.lemma.ends-in-ensure kind=rule parent=kw.prove keyword=SHALL binds=term.party.implementation
       subject=term.lemma}
The implementation SHALL treat the body of a [lemma][term.lemma] whose last clause is an `ensure` clause as if `()` followed that clause.
:::

:::add{key=rule.require.predicate-is-function kind=rule parent=kw.require keyword=SHALL binds=term.party.implementation
       subject=kw.require outcome=term.expression.function}
The implementation SHALL treat `require name p1 ... pn = e` as defining `name` to be the function `fun p1 ... pn -> e`, whose result has the [Boolean type][term.type.static.boolean].
:::

:::add{key=rule.require.predicate-not-in-executable kind=rule parent=kw.require keyword="SHALL NOT" binds=term.party.program
       subject=kw.require cond=term.context.executable raises=diag.CCS8485}
A program SHALL NOT use a named `require` predicate in an [executable context][term.context.executable].
:::
