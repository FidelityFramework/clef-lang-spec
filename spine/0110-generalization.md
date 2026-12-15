---
key: spine-0110
title: Spine 110: generalization and instantiation
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** a definition with parameters is generic without the program writing a generic parameter. The project owner's words: "Yes, generic". The other calls in this set are proposals in their wording.

The eighty-first set of the expression layer, and the first on inference. Five sets wait on it: set 35 could not give `id` a type in `let id x = x in (id 3, id "three")`, and sets 36, 70, 103 and 109 each left the type of a function "for type parameters". Set 26 has the type variable and set 27 the generic parameter. Nothing yet says when a definition gets one.

```
one definition used at two types          let id x = x in (id 3, id "three")
├─ generalization     the definition gets a generic parameter the program did not write
│  │                  id : 'a -> 'a                                               (decided)
│  ├─ which definitions     one with parameters: let f p1 … pn = e                (this set)
│  │                        a value, such as let empty = []                       (later)
│  └─ which type variables  those in the type of f and in the type of no name in scope around it
└─ instantiation      each use of the name gets types of its own for the generic parameters
                      id 3: 'a is int          id "three": 'a is string
```

Where each entry comes from: `inference-constraint-solving.md`, "Generalization"; `types-and-type-constraints.md` lines 128 to 134; sets 26, 27, 35, 36 and 37.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Is `let id x = x` generic, though the program wrote no generic parameter? | Yes (decided) | `rule.generalization.function-definition` |
| Which type variables become generic parameters? | Those in the type of the function that are in the type of no name in scope around the definition | the same rule |
| What type has one use of the name? | The type of the definition, with a type of that use's own in place of each generic parameter | `rule.instantiation.each-use` |

**In a program.**

| Written | Gives |
|---|---|
| `let id x = x in (id 3, id "three")` | `(3, "three")`. `id` is `'a -> 'a`, used once at `int` and once at `string` |
| `let first (a, b) = a` | `'a * 'b -> 'a` |
| `let apply f x = f x` | `('a -> 'b) -> 'a -> 'b` |
| `let twice f x = f (f x)` | `('a -> 'a) -> 'a -> 'a`: one generic parameter, because `f` takes what it gives |
| `let pair x = let swap y = (y, x) in swap` | `swap` is generic in the type of `y` and not in that of `x`: the type of `x` belongs to `pair` |
| `(fun f -> (f 3, f "three")) id` | refused: `f` is a parameter and has one type. Only a definition is generalized |
| `let double x = x + x` | not settled here. `+` is on numbers only, so `x` is not of any type at all. The next set |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| A program need not write `'a` to define a function that works at every type | `rule.generalization.function-definition` |
| `ignore` is `'a -> unit` | set 103 supplies it "as the definition `let ignore _ = ()` does" |
| `>>` is `('a -> 'b) -> ('b -> 'c) -> 'a -> 'c` | set 109 supplies it as a definition |
| A parameter is never generic | the rule is on a definition. A parameter has the one type its function is applied at (set 36) |
| Two uses of a generic function do not have to agree on anything | `rule.instantiation.each-use`: "for that use alone" |

**Five calls I made.**

1. **A definition with parameters is generalized without being asked.** This was the question of the set, and the answer was yes. It is what the chapters say, and what F# and every language of its family does.
2. **Only a definition with parameters, in this set.** A value such as `let empty = []` raises its own question: whether one value may be used at two types. That is a later set.
3. **The terms are "generalization" and "instantiation",** the usual ones. The chapters also say "monomorphization", for how an instantiation is compiled. That is not entered.
4. **How the implementation finds that nothing fixes the type of `x`** is the rest of inference, and is not entered here. The rule says what happens to a type variable that is left.
5. **Numbers are left out.** `let double x = x + x` is the first thing a reader will try, and it is the next set's question.

**Left to later sets.**

- A value used at two types, `let empty = []`.
- `let double x = x + x`: what type a parameter has when only an operator on numbers is applied to it.
- Generic parameters a program writes on a function, `let id<'a> (x: 'a) = x`. *Taken up by set 120.*
- A recursive function used at another type inside its own body. *Taken up by set 121.*
- A measure as a generic parameter, as in a function that squares a `float` of any measure.
- A type variable that nothing fixes and that is not generalized. *Settled 2026-12-13 by set 117: it is the unit type.*
- The constraints a generic parameter gets, such as the one `=` needs.
- How an instantiation is compiled. The chapters: "Generic type parameters are monomorphized (specialized at each call site)", `native-type-mappings.md` line 38.

**Found in the chapters, not resolved.**

- **The chapters generalize by default.** `inference-constraint-solving.md`, "Generalization": it "is applied by default at all function, value, and member definitions, except where listed later in this section". The section reads as inherited, with paragraphs on measures added; I have not established which sentences are Clef's own.
- **A passage that is Clef's own agrees.** `types-and-type-constraints.md` lines 128 to 134: type variables take part in "Let-polymorphism (generalization at let-binding sites)", and "Monomorphization … occurs during PHG saturation".
- **The same section says a `^typar` is not generalized "unless the definition is marked `inline`".** That bears on `let double x = x + x`, and is for the next set.

:::add{key=term.generalization kind=term parent=sec.expressions.function-definitions after=term.recursive forms="generalization,generalizations"}
# generalization
Making a [type variable][term.type.static.variable] in the type of a definition a [generic parameter][term.generic-parameter] of that definition, where the program wrote none.
:::

:::add{key=term.instantiation kind=term parent=sec.expressions.function-definitions after=term.generalization forms="instantiation,instantiations"}
# instantiation
Giving each [generic parameter][term.generic-parameter] of a definition a type, at one use of the name the definition defines.
:::

:::add{key=rule.generalization.function-definition kind=rule parent=sec.expressions.function-definitions keyword=SHALL binds=term.party.implementation
       subject=term.generalization outcome=term.generic-parameter}
In a [definition expression][term.expression.definition] that has parameters, `let f p1 ... pn = e`, the implementation SHALL make each [type variable][term.type.static.variable] that is in the type of `f`, and in the type of no name that is in [scope][term.scope] where the definition is written, a [generic parameter][term.generic-parameter] of the definition, by [generalization][term.generalization].
:::

:::add{key=rule.instantiation.each-use kind=rule parent=sec.expressions.function-definitions keyword=SHALL binds=term.party.implementation
       subject=term.instantiation outcome=term.type.static}
At each use of a name whose definition has [generic parameters][term.generic-parameter], the implementation SHALL give each generic parameter a [static type][term.type.static] for that use alone, by [instantiation][term.instantiation], and give the use the type of the definition with those types in place of the generic parameters.
:::
