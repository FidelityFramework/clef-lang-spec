---
key: spine-0118
title: Spine 118: a type written on an expression
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** Clef has the annotated expression, `(e : T)`. The project owner's words: "Yes, add it". The alternative considered was a type on patterns and definitions only. The other calls in this set are proposals in their wording.

The eighty-ninth set of the expression layer, and the ninth on inference. Sets 111, 116 and 117 each end with "the program writes the type". The spine lets a program write a type on a pattern, `(x: float)` (set 42). It has no entry for a type written on an expression, `(e : T)`, or after the parameters of a definition, `let f x : T = e`, though set 60 writes the second in two examples.

```
where a program writes a type
├─ on a pattern          let f (x: float) = …           annotated pattern                 (set 42)
├─ on an expression      (e : T)                        annotated expression              (decided)
│  ├─ its type           T
│  ├─ required           the type of e is T, by unification; if none makes it so, CCS8003
│  └─ everything else    as e: the same value, the same effects
└─ on a definition       let f x : T = e                is  let f x = (e : T)             (this set)
```

Where each entry comes from: `expressions.md`, "Type-Annotated Expressions"; `closed-set-type-constraints.md` §3.3, which names "expression type ascriptions `(e : T)`"; sets 42, 60 and 115.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Has Clef `(e : T)`? | Yes (decided) | `term.expression.annotated` |
| What type has it? | `T` | `rule.annotated-expression.type` |
| What must the type of `e` be? | `T` | `rule.annotated-expression.same-type` |
| What does it evaluate to? | What `e` does: an annotation changes nothing but types | `rule.annotated-expression.is-its-expression` |
| What is `let f x : T = e`? | `let f x = (e : T)` | `rule.definition.result-annotation` |

**In a program.**

| Written | Gives |
|---|---|
| `(1 : int)` | `1` |
| `(1 : float)` | refused: an integer where a real is required |
| `let f x = (x : string) + x` | `string -> string`, the chapter's example. The annotation fixes the type of `x`, and `+` is a concatenation (set 78) |
| `let double x = (x : float<_>) + x` | `float<'u> -> float<'u>`: without the annotation `x` is of the integer kind (set 111) |
| `let f r = (r : A).dx` | `A -> float`, with the records of set 116: the annotation says which record |
| `ignore (Empty : List<int>)` | `()`. The list is a `List<int>`, and nothing is left over (set 117) |
| `let area (w: float<m>) (h: float<m>) : float<m^2> = w * h` | accepted: the result annotation agrees with the product |
| `let area (w: float<m>) (h: float<m>) : float<m> = w * h` | refused: the product is a `float<m^2>` |
| `((trace 1; 2) : int)` | prints, and gives `2`: the annotation changes nothing that is evaluated |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| An annotation never converts: `(1 : float)` is refused, and `float 1` is the conversion | `rule.annotated-expression.same-type`, and set 49 |
| An annotation may leave part of a type open: `(x : float<_>)`, `(xs : List<_>)` | set 26: `_` is a variable with no name, and unification fixes it (set 115) |
| Where an annotation is written in a definition does not matter | set 115: any order |
| An annotated expression is pure, total and a constant expression where `e` is | `rule.annotated-expression.is-its-expression` |

**Five calls I made.**

1. **Clef has the annotated expression.** This was the question of the set, and the answer was yes. The sets before this one promise a program a way to write the type, and for an expression that is not a parameter this is the only way.
2. **The term is "annotated expression",** beside set 42's "annotated pattern". The chapter says "type-annotated expression"; Clef's closed-set chapter says "ascription".
3. **A result annotation is the same thing written elsewhere.** It gets one rule, which rewrites it.
4. **Where it may be written without parentheses is left to the grammar of expressions.** Every example in the chapters has them.
5. **A type variable with a name in an annotation, `(x : 'a)`, is left out.** What such a name means belongs with generic parameters a program writes.

**The alternative.** No annotated expression: a type is written on patterns and definitions only, as in Rust. `ignore (Empty : List<int>)` then becomes `let (e: List<int>) = Empty in ignore e`.

**Left to later sets.**

- A named type variable in an annotation. *Taken up by set 119.*
- The grammar: where `e : T` needs parentheses.
- An annotation on a `let` with no parameters, `let zero : float<m> = 0.0<_>`, which is an annotated pattern (set 42) and needs nothing new.

**Found in the chapters, not resolved.**

- **The section is inherited and short.** `expressions.md`, "Type-Annotated Expressions": "the initial type of the overall expression is asserted to be equal to `ty`", with the examples `(1 : int)` and `let f x = (x : string) + x`.
- **Clef's own chapter relies on it.** `closed-set-type-constraints.md` §3.3 lists "Non-function `let` value annotations, expression type ascriptions `(e : T)`, and explicit type arguments (`f<...>`)" as places where a constraint is checked.
- **The chapters write a result annotation often.** For example `units-of-measure.md` line 92: `let areaOfTriangle (baseLength:float<m>, height:float<m>) : float<sqm> =`.

:::add{key=term.expression.annotated kind=term parent=term.expression forms="annotated expression,annotated expressions,type-annotated expression,type-annotated expressions"}
# annotated expression
An [expression][term.expression] that states its own [static type][term.type.static]: `e : T`.
:::

:::add{key=rule.annotated-expression.type kind=rule parent=sec.expressions.function-definitions keyword=SHALL binds=term.party.implementation
       subject=term.expression.annotated outcome=term.type.static}
The implementation SHALL give the [annotated expression][term.expression.annotated] `e : T` the [static type][term.type.static] `T`.
:::

:::add{key=rule.annotated-expression.same-type kind=rule parent=sec.expressions.function-definitions keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.annotated raises=diag.CCS8003}
A program SHALL NOT write an [annotated expression][term.expression.annotated] `e : T` where the [static type][term.type.static] of `e` is not `T`.
:::

:::add{key=rule.annotated-expression.is-its-expression kind=rule parent=sec.expressions.function-definitions keyword=SHALL binds=term.party.implementation
       subject=term.expression.annotated}
In every respect but its [static type][term.type.static], the implementation SHALL treat the [annotated expression][term.expression.annotated] `e : T` as the [expression][term.expression] `e`.
:::

:::add{key=rule.definition.result-annotation kind=rule parent=sec.expressions.function-definitions keyword=SHALL binds=term.party.implementation
       subject=term.expression.definition outcome=term.expression.annotated}
The implementation SHALL treat the [definition expression][term.expression.definition] `let f p1 ... pn : T = e in body` as `let f p1 ... pn = (e : T) in body`, with an [annotated expression][term.expression.annotated] as its defining expression.
:::
