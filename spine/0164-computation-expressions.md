---
key: spine-0164
title: Spine 164: computation expressions
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** implicit yielding of bare non-`unit` expressions inside a computation expression is opt-in per builder via the `ceImplicitYield` module trait (requiring a specific matching yield overload, not an unconstrained wildcard). The project owner's words: "1". `'and!'` is added to `gram.symbolic-keyword` in set 16. The alternative considered was making implicit yielding automatic in every builder declaring `Yield` / `YieldInto`. The other calls in this set are proposals in their wording.

The hundred-and-thirty-first set of the expression layer (bridging with `ch.modules`). Sets 16, 56, 58, 90, 144, and 147 each left computation expressions (`M { ... }`). In `computation-expressions.md`, Clef provides a general, zero-overhead computation expression mechanism built on ordinary modules (`module ResultCe : ceBuilder = ...`) or record values (`recVal { ... }`) — with **no classes**, **no exceptions** (no `try ... with` / `try ... finally`), **type-directed overload selection** (`CCS8490` / `CCS8493`), **first-class erased contract passthrough** (`require`/`ensure`/`prove`/`check`/`invariant`/`decreases`), **fractional-permission checking on concurrent `and!` arms** (`CCS8470`), and **opt-in implicit yielding** via the `ceImplicitYield` module trait.

```
computation expression        builder { ce-body }    (module builder with ceBuilder, or record builder)
├─ bang statements            let!, and!, do!, use!, match!, return!, yield!, while!
├─ plain statements           use, return, yield, for, while, if/elif/else, match, let, contracts
├─ brace disambiguation       f { x = 1 } / f { r with x = 1 } is record; otherwise CE (set 56)
├─ type-directed dispatch     infer operand type first; fail closed on no match (CCS8490) or tie (CCS8493)
├─ concurrent and!            sibling arms share outer bindings read-only; conflicting write is CCS8470
├─ erased contracts           require / ensure / prove / check / invariant / decreases pass straight through
└─ implicit yield of bare non-unit expression e
   ├─ opt-in per builder via ceImplicitYield module trait (requires specificity >= 2)       (decided)
   └─ automatic in any builder that declares Yield / YieldInto                              (not chosen)
```

Where each entry comes from: `computation-expressions.md` §§1–4, 7, and 10; `fractional-permissions.md` §2; sets 16, 56, 90, 144, 147, and 160.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is a computation expression? | An expression `builder { body }` elaborated against a builder module (`ceBuilder` module trait) or record value declaring canonical operations (`Bind`, `Return`, `Yield`, `While`, `For`, `Using`, `MergeSources`, etc.) | `term.expression.computation`, `term.module-trait.ce-builder`, `rule.ce.builder-resolved` |
| How does Clef select builder operations? | Type-directed: infer the operand's type first and pick the unique most specific matching overload (`CCS8490` if none, `CCS8493` if tied) | `rule.ce.type-directed-dispatch`, `rule.ce.no-ambiguity` |
| What does `let! p1 = e1 and! p2 = e2` enforce on outer mutable storage? | Sibling `and!` arms may read shared outer storage concurrently, but a write conflicting with a sibling's read or write is refused (`CCS8470`) | `rule.ce.and-bang.no-write-conflict` |
| How do erased contracts work inside a computation expression? | `require`, `ensure`, `prove`, `check`, `invariant`, and `decreases` pass straight through into the elaborated body and erase at run time | `rule.ce.contracts-passthrough` |
| When is a bare non-`unit` expression implicitly yielded? | Only inside a builder carrying the `ceImplicitYield` module trait (with a specific `Yield`/`YieldInto` overload, not an unconstrained wildcard). The question of the set | `term.module-trait.ce-implicit-yield`, `rule.ce.implicit-yield-opt-in` |

**In a program.**

```clef
module ResultCe : ceBuilder =
    let Return x = Ok x
    let Bind m f = match m with | Ok v -> f v | Error e -> Error e

let parseAndAdd a b = ResultCe {
    let! x = parseInt a
    let! y = parseInt b
    return x + y
}
```

| Written | Gives |
|---|---|
| `ResultCe { let! x = Ok 2; let! y = Ok 3; return x + y }` | `Ok 5` |
| `ResultCe { 42; return 1 }` | refused (`ResultCe` does not have `ceImplicitYield`, so `42` is a dropped non-`unit` value) |
| `HtmlCe { span { "hi" } }` (where `HtmlCe : ceBuilder, ceImplicitYield`) | accepted: bare child expression is implicitly yielded |
| `AsyncCe { let! a = (x <- 1; fetchA ()) and! b = read x; return (a, b) }` | refused (`CCS8470`): sibling `and!` write/read conflict on `x` |
| `f { X = 1 }` | record literal argument to `f`, not a computation expression (set 56) |
| `UnknownBuilder { return 1 }` | refused (`CCS8492`): builder not resolved |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `yield` and `yield!` inside a computation expression are permitted as an exception to set 90's sequence-only rule | recorded via `exception_to` below |
| `try ... with` and `try ... finally` are not in computation expressions (nor anywhere in Clef) | Invariant 8 (`use` / `use!` handles deterministic cleanup) |
| If accepted, `'and!'` is added to `gram.symbolic-keyword` in set 16 (matching `computation-expressions.md` line 28) | set 16 currently lists `let!`, `use!`, `do!`, `yield!`, `return!`, `match!`, `while!` |
| Tie-breaking never falls back to declaration order or `open` order (`CCS8493` fails closed) | `rule.ce.no-ambiguity` (`computation-expressions.md` §4.2 item 3) |

**Five calls I made.**

1. **Make implicit yielding opt-in via the `ceImplicitYield` module trait.** This is the question of the set. It matches `computation-expressions.md` §4.5 verbatim: UI/collection builders (`HtmlCe`, `ListBuilder`) opt into clean `div { span { "hi" } }` syntax, while monadic builders (`ResultCe`, `AsyncCe`) never silently swallow an accidentally forgotten non-`unit` expression.
2. **Enter the four core CE diagnostics (`CCS8490`, `CCS8492`, `CCS8493`, `CCS8470`)** straight from `computation-expressions.md` §10.
3. **Record the `exception_to` relation for `yield`/`yield!` inside computation expressions** against set 90's `rule.yield.only-in-sequence-expression`.
4. **Do not patch `'and!'` into set 16 until decided.**
5. **Leave builder composition (`ceExtends`, `ceExtension`), flat accumulator folding (`ceFlatYield`, `CCS8491`), custom operations (`[<CustomOperation>]`), and `ceAsync`/`ceSeq` lowering to follow-up sets** so this set anchors the core CE semantics cleanly.

**The alternative.** Make implicit yielding automatic in every builder that declares `Yield` or `YieldInto` (no `ceImplicitYield` module trait needed), matching F#'s `seq { ... }` / list comprehension ergonomics everywhere at the cost that a hybrid builder defining both `Bind` and `Yield` can silently yield an unintended bare expression.

**Left to later sets.**

- Adding `'and!'` to `gram.symbolic-keyword` in set 16 (once decided).
- `ceFlatYield`, `ceExtends`, `ceExtension`, `[<CeOp>]`, `[<CustomOperation>]`, and `CCS8491`.
- `ceAsync` and `ceSeq` lowering targets, with representation/lowering.
- Fractional permission splitting rules on `use` / `use!` resources across `and!` (`CCS8471`, `CCS8472`).

**Found in the chapters, not resolved.**

- **`computation-expressions.md` §2.1 lists `and!` as a bang keyword**, while `lexical-analysis.md` line 393 (and set 16) omit `and!` from `symbolic-keyword`.
- **The chapter aligns with Option 1 verbatim** (`computation-expressions.md` §4.5: "Implicit yielding of bare expressions is opt-in per builder module via `ceImplicitYield`").

:::add{key=sec.expressions.computation-expressions kind=section parent=ch.expressions after=sec.expressions.lazy}
# Computation expressions
User-defined `builder { ... }` blocks with type-directed dispatch, `let!`/`and!`, and erased contracts.
:::

:::add{key=term.expression.computation kind=term parent=term.expression after=term.expression.lazy forms="computation expression,computation expressions"}
# computation expression
An [expression][term.expression] `builder { body }` elaborated against a builder [module][term.module] or record value supplying canonical computation-expression operations.
:::

:::add{key=term.module-trait.ce-builder kind=term parent=term.module-trait after=term.module-trait.require-qualified-access forms="ceBuilder module trait"}
# ceBuilder module trait
The [module trait][term.module-trait] `ceBuilder`, marking a [module][term.module] as a builder for [computation expressions][term.expression.computation].
:::

:::add{key=term.module-trait.ce-implicit-yield kind=term parent=term.module-trait after=term.module-trait.ce-builder forms="ceImplicitYield module trait"}
# ceImplicitYield module trait
The [module trait][term.module-trait] `ceImplicitYield`, opting a [computation expression][term.expression.computation] builder into implicit yielding of bare non-`unit` expressions.
:::

:::add{key=diag.CCS8470 kind=diagnostic parent=sec.expressions.computation-expressions code=CLEF4011}
# CCS8470
A sibling `and!` arm writes to outer mutable storage that another sibling `and!` arm reads or writes.
:::

:::add{key=diag.CCS8490 kind=diagnostic parent=sec.expressions.computation-expressions after=diag.CCS8470 code=CLEF4012}
# CCS8490
A computation expression builder has no matching overload or `Source` lift for the inferred operand type.
:::

:::add{key=diag.CCS8492 kind=diagnostic parent=sec.expressions.computation-expressions after=diag.CCS8490 code=CLEF4013}
# CCS8492
A computation expression builder expression does not resolve to a valid module or record builder.
:::

:::add{key=diag.CCS8493 kind=diagnostic parent=sec.expressions.computation-expressions after=diag.CCS8492 code=CLEF4014}
# CCS8493
Two or more equally specific builder overloads match a computation expression operation.
:::

:::add{key=rule.ce.builder-resolved kind=rule parent=sec.expressions.computation-expressions keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.computation raises=diag.CCS8492}
A program SHALL NOT write a [computation expression][term.expression.computation] `builder { body }` whose `builder` does not resolve to a builder [module][term.module] or record value supplying computation-expression operations.
:::

:::add{key=rule.ce.type-directed-dispatch kind=rule parent=sec.expressions.computation-expressions keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.computation raises=diag.CCS8490}
A program SHALL NOT write a statement in a [computation expression][term.expression.computation] for which the builder has no matching operation overload (directly or via a unique `Source` lift) for the inferred [static type][term.type.static] of its operand.
:::

:::add{key=rule.ce.no-ambiguity kind=rule parent=sec.expressions.computation-expressions keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.computation raises=diag.CCS8493}
A program SHALL NOT write a statement in a [computation expression][term.expression.computation] where two or more distinct builder overloads tie as equally specific matches.
:::

:::add{key=rule.ce.yield-allowed kind=rule parent=sec.expressions.computation-expressions keyword=MAY binds=term.party.program
       subject=term.expression.yield}
A [yield expression][term.expression.yield] (`yield e` or `yield! s`) MAY appear inside a [computation expression][term.expression.computation] whose builder supplies a matching yield operation.
:::

:::relate{from=rule.ce.yield-allowed kind=exception_to to=rule.yield.only-in-sequence-expression}
:::

:::add{key=rule.ce.and-bang.no-write-conflict kind=rule parent=sec.expressions.computation-expressions keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.computation raises=diag.CCS8470}
A program SHALL NOT write a `let! ... and! ...` group in a [computation expression][term.expression.computation] where one sibling arm writes to outer [mutable storage][term.mutable-storage] that another sibling arm reads or writes.
:::

:::add{key=rule.ce.contracts-passthrough kind=rule parent=sec.expressions.computation-expressions keyword=SHALL binds=term.party.implementation
       subject=term.expression.computation}
Where a contract clause (`require`, `ensure`, `prove`, `check`, `invariant`, or `decreases`) appears inside a [computation expression][term.expression.computation], the implementation SHALL pass it directly into the elaborated continuation without wrapping it in `Combine` or `Zero`.
:::

:::add{key=rule.ce.implicit-yield-opt-in kind=rule parent=sec.expressions.computation-expressions keyword=SHALL binds=term.party.implementation
       subject=term.module-trait.ce-implicit-yield}
The implementation SHALL implicitly yield a bare non-[unit][term.type.static.unit] expression inside a [computation expression][term.expression.computation] only where the builder carries the [ceImplicitYield module trait][term.module-trait.ce-implicit-yield] and supplies a specific matching yield overload (not an unconstrained wildcard).
:::
