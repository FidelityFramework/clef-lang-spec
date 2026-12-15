---
key: spine-0112
title: Spine 112: generalization of a value
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** a value with no parameters is generic wherever its defining expression is pure. The project owner's words: "Yes, where pure". The alternatives considered were F#'s list of forms, and functions only. The other calls in this set are proposals in their wording.

The eighty-third set of the expression layer, and the third on inference. Set 110 generalized a definition that has parameters, and left a value: `let empty = Empty in (1 :: empty, "a" :: empty)` uses one name as a list of integers and as a list of strings. The chapters give two answers, one inherited and one of Clef's own.

```
a definition with no parameters        let p = e in body
├─ e is pure                           generalized, as a function definition is     (decided)
│  │                                   let empty = Empty        let nothing = None
│  │                                   let both = id >> id      (F# refuses this one)
│  └─ why purity                       evaluating e again for another type cannot be observed
├─ e is a function expression          generalized: making a function has no effect, whatever its body does
└─ e has an effect                     not generalized: each name has one type
   │                                   let mutable last = None
   └─ its type is fixed by what the body does with it:   last <- Some 3
```

Where each entry comes from: `closed-set-type-constraints.md` §3.5 item 3; `inference-constraint-solving.md`, "Generalization" and "Generalization, immutable sharing, and deferred computation"; sets 31, 35, 40 and 110.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Is `let empty = Empty` generic? | Yes, because `Empty` is pure (decided) | `rule.generalization.pure-value` |
| Which values are generalized? | Those whose defining expression is pure, or is a function expression | the same rule |
| Which type variables? | As in set 110: those in the type of a name the definition binds, and in the type of no name in scope around it | the same rule |
| And a value whose defining expression has an effect? | Not generalized. Each name it binds has one type | no rule: nothing generalizes it |

**In a program.** `id` is `let id x = x`.

| Written | Gives |
|---|---|
| `let empty = Empty in (1 :: empty, "a" :: empty)` | accepted. `empty` is `List<'a>`, used at `int` and at `string` |
| `let pairOf = fun x -> (x, x) in (pairOf 1, pairOf "a")` | accepted: a function expression |
| `let both = id >> id in (both 1, both "a")` | accepted: an application of `>>` to two functions is pure. F# refuses this one |
| `let (a, b) = (Empty, None) in (1 :: a, b = Some "x")` | accepted: each name the pattern binds is generic |
| `let n = 3` | nothing to generalize |
| `let mutable last = None in (last <- Some 3; last)` | `Some 3`. `last` is not generic: making mutable storage is an effect (set 40). The assignment fixes its type |
| `let mutable last = None in (last <- Some 3; last <- Some "x")` | refused: `last` has one type |
| `let xs = (trace 1; Empty) in (1 :: xs, "a" :: xs)` | refused: the defining expression has an effect, so `xs` has one type |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| One piece of mutable storage never holds values of two types | making it is an effect (sets 40, 55 and 61), so its definition is not generalized |
| Whether a generic value is evaluated once, or once for each type it is used at, cannot be observed | it is pure (set 31) |
| A type variable that is not generalized can be fixed by a use after the definition | it stays a type variable of the enclosing definition. Set 111's default is different: it is applied when a definition is generalized |
| Set 110's rule is a case of this one | a definition with parameters defines a function |

**Five calls I made.**

1. **The test is purity.** This was the question of the set, and it is decided so. It is the rule in Clef's own chapter, and the spine already has the word (set 31).
2. **Not F#'s list of forms.** The inherited section lists which expressions are "generalizable": a function expression, a tuple, a record, a union case, and no application. Under it `let both = id >> id` is not generic, and the chapter gives an example like it. Purity accepts it.
3. **A function expression is named apart,** because set 31 calls an expression pure only if nothing it contains has an effect. Making a function has no effect, whatever its body does.
4. **Reading mutable storage does not stop generalization.** A type variable that can be reached through a name already in scope is not generalized, by the rule's last condition. That is enough.
5. **A value with an effect gets no rule.** Nothing generalizes it, so it has one type.

**The alternatives.** F#'s list is narrower and needs no notion of purity; a program then writes `let both x = (id >> id) x`. "Functions only" refuses `let empty = Empty` used at two types.

**Left to later sets.**

- A type variable that nothing fixes and that is not generalized: `let mutable last = None in ()`. *Settled 2026-12-13 by set 117: it is the unit type.*
- Whether a generic value is evaluated once or once for each instantiation. It is a cost, and belongs with how an instantiation is compiled.
- Generalization at module level.

**Found in the chapters, not resolved.**

- **Clef's own chapter uses purity.** `closed-set-type-constraints.md` §3.5 item 3: "For a `let` binding whose RHS is pure with no escaping mutable storage … CCS SHALL generalize all remaining free type parameters". It is written for bindings with closed-set constraints, and is called a "Companion Amendment" to the inference chapter.
- **The inference chapter has the inherited list,** under "Generalization": "generalizable expressions represent a subset of expressions that can be freely copied and instantiated at multiple types", and at line 649: "Computed functions such as `Seq.map id >> Seq.length` are not generalizable."
- **The same chapter has a paragraph in Clef's words that points the other way from the list:** "Deferring evaluation does not discharge a typing constraint and does not, by itself, prohibit generalization. The implementation SHALL use the value's sharing and effect properties, together with its lexical constraints, to establish whether independent instantiations are sound."
- **So the chapter holds both rules.** The amendment the closed-set chapter names has not been made to the list.

:::add{key=rule.generalization.pure-value kind=rule parent=sec.expressions.function-definitions keyword=SHALL binds=term.party.implementation
       subject=term.generalization cond=term.pure outcome=term.generic-parameter}
In a [definition expression][term.expression.definition] `let p = e in body` whose defining expression `e` is [pure][term.pure] or is a [function expression][term.expression.function], the implementation SHALL make each [type variable][term.type.static.variable] that is in the type of a name that `p` binds, and in the type of no name that is in [scope][term.scope] where the definition is written, a [generic parameter][term.generic-parameter] of the definition of that name, by [generalization][term.generalization].
:::
