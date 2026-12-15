---
key: spine-0120
title: Spine 120: generic parameters a program lists
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** where a definition lists its generic parameters, the list is complete, in parameters and in constraints. The project owner's words: "Yes, complete". The alternative considered was an open list. The other calls in this set are proposals in their wording. **Confirmed 2026-12-14 with set 193, by decision:** call 2 — explicit generic parameter lists are allowed on local `let` bindings inside expressions as well as module-level definitions. The project owner's words: "1".

The ninety-first set of the expression layer, and the eleventh on inference. Sets 110, 113 and 119 left the list a program writes after the name of a function: `let id<'a> (x: 'a) = x`. Set 27 gave the form of the list, and left where it may be written. Set 113 entered the equality and the comparison constraint, and left how a program writes one.

```
let f<'a, 'b when 'a : equality> p1 ... pn = e         a definition that lists its generic parameters
├─ a listed name               belongs to this definition, and is a generic parameter of it
├─ a listed name that is fixed                    refused                                  (set 119)
├─ a generic parameter that is not listed         let f<'T> (x: 'T) y = x
│  ├─ refused: the list is complete                                                        (decided)
│  └─ accepted: the list names some, and the rest are found as in any definition
└─ a constraint that is not written               let same<'a> (a: 'a) (b: 'a) = a = b     the same question
   ├─ refused: the list is complete                                                        (decided)
   └─ accepted: the constraint is found, as in any definition

'a : equality        'a : comparison                   how a program writes the two constraints of set 113
```

Where each entry comes from: `types-and-type-constraints.md`, "Type Parameter Definitions" and "Equality and Comparison Constraints"; `inference-constraint-solving.md`, "Generalization"; sets 27, 110, 113 and 119.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is a name in the list? | A generic parameter of the definition, whether or not the definition uses it | `rule.generic-parameter.list.belongs` |
| Does a use of that name inside the definition mean it? | Yes, also in a definition inside | the same rule |
| May the definition have a generic parameter that the list leaves out? | No (decided) | `rule.generic-parameter.list.complete` |
| May a listed parameter get a constraint that the list does not write? | No (decided) | `rule.generic-parameter.list.constraints-written` |
| What does a written constraint do? | The parameter has it, whether or not the definition needs it | `rule.generic-parameter.list.constraints-given` |
| How is an equality constraint written? | `'a : equality` | `gram.equality-constraint`, in set 27 |
| How is a comparison constraint written? | `'a : comparison` | `gram.comparison-constraint`, in set 27 |

**In a program.** I ran the F# column, apart from the rows marked.

| Written | Gives | F# |
|---|---|---|
| `let id<'a> (x: 'a) = x` | `'a -> 'a` | not run; it is the chapter's example |
| `let f<'T> (x: 'T) y = x` | refused: the type of `y` would be a second generic parameter | `'T -> obj -> 'T`: `y` is made `obj`, and nothing is said |
| `let g<'T> (x: 'T) (y: 'b) = x` | refused: `'b` is not listed | `y` is made `obj`, with a warning |
| `let same<'a> (a: 'a) (b: 'a) = a = b` | refused: the equality constraint is not written | refused: "A type parameter is missing a constraint 'when 'a: equality'" |
| `let same<'a when 'a : equality> (a: 'a) (b: 'a) = a = b` | accepted | the same |
| `let k<'a when 'a : equality> (x: 'a) = x` | accepted. A use must supply a type that has an equality (set 113) | the same |
| `let h<'a, 'b> (x: 'a) = x` | accepted: `'b` is a generic parameter that the definition does not use | the same |
| `let f2<'a> (x: 'a) = x + 1` | refused: `'a` would be an integer (set 119) | refused |
| `let sqr<measure 'u> (x: float<'u>) = x * x` | `float<'u> -> float<'u^2>` | not run: F# writes the sort another way |
| `let sqr<'u> (x: float<'u>) = x * x` | refused: `'u` is listed with the type sort (set 27) and used as a measure | not run |
| `let outer () = (let id<'a> (x: 'a) = x in id 1)` | `unit -> int`. This is a call of mine, below | refused: "Explicit type parameters may only be used on module or member bindings" |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| A definition with a list has the type its list and annotations say, or it is refused | the two "complete" rules, and set 119 |
| A program that does not want to write every constraint writes no list | sets 110 and 113 |
| A listed name cannot be fixed by the body | set 119, `rule.type-variable.named.not-fixed` |
| A definition can require an equality that its body does not use | `rule.generic-parameter.list.constraints-given` |

**Six calls I made.**

1. **The list is complete, in parameters and in constraints.** This was the question of the set, and it is decided so. The reason to write a list is to state what the definition is generic in. A list that may be added to states nothing certain.
2. **A list may be written on any definition expression that has parameters.** The inherited chapter and F# allow it only at module level. The spine has no rule that makes a definition inside an expression differ from another, and modules are not entered. To be confirmed or corrected.
3. **F# makes an unlisted variable `obj`.** Clef has no such type, so the choice is to refuse or to add a parameter.
4. **An unused listed parameter is accepted.** F# accepts it. Where a use does not fix it, it is the unit type (set 117).
5. **Two diagnostics with a name and no code.** The chapters name no code for a parameter or a constraint that is not listed.
6. **`equality` and `comparison` are not made keywords.** They are words in one place of the grammar, as `measure` is in set 27.

**The alternative.** The list is open: it names the parameters a program wants to name, in an order, with the constraints it wants to state, and the rest is found. `let f<'T> (x: 'T) y = x` is then `'T -> 'b -> 'T`.

**Changed in an earlier set.** Set 27: `gram.constraint` has two more alternatives, and the productions `gram.equality-constraint` and `gram.comparison-constraint` are added there. They are in set 27 and not here because a production may not use a nonterminal that a later set defines.

**Left to later sets.**

- A list on a definition with no parameters: `let empty<'T> : List<'T> = Empty`. *Taken up by set 135.*
- Type arguments written at a use, `id<int> 3`, which is where the order of the list counts. *Taken up by set 122.*
- The grammar of a definition expression, where the list stands.
- A member constraint and a closed-set constraint in a list.

**Found in the chapters, not resolved.**

- **The inherited chapter refuses a list inside an expression.** `expressions.md` line 2160: "Function and value definitions in expressions may not define explicit generic parameters", with the example `let f<'T> (x:'T) = x in f 3`. No Clef chapter says so.
- **Clef's own chapters write lists on functions.** `access-kinds.md` line 148, `let zipMapColumns<'A, 'B, 'C>`; `closed-set-type-constraints.md` lines 410 to 435; `namespaces-and-modules.md` line 257, `let same<'T when 'T : equality>(x : 'T) (y : 'T) = x = y`.
- **The inherited chapter says a list closes generalization.** `inference-constraint-solving.md` line 539: "a declaration that includes explicit generic parameters will not be generalized beyond those generic parameters". Its example leaves the type of `y` "a type inference variable that is yet to be resolved", and does not say what becomes of it.
- **No code for a missing constraint or an unlisted parameter.** I searched every chapter for "missing a constraint", "MissingConstraint" and "undeclared" beside a type parameter. `CCS8711` is "Unsupported constraint".

:::add{key=diag.generic-parameter.not-listed kind=diagnostic parent=sec.types.generic-parameters code=CLEF3028}
# generic parameter not listed
A definition that lists its generic parameters would have one that the list leaves out.
:::

:::add{key=diag.generic-parameter.constraint-not-written kind=diagnostic parent=sec.types.generic-parameters after=diag.generic-parameter.not-listed code=CLEF3027}
# constraint not written
A definition that lists its generic parameters needs, for one of them, a constraint that the list does not write.
:::

:::add{key=rule.generic-parameter.list.belongs kind=rule parent=sec.types.generic-parameters keyword=SHALL binds=term.party.implementation
       subject=term.generic-parameter}
The implementation SHALL make each name that a [definition expression][term.expression.definition] lists, as in `let f<'a, 'b> p1 ... pn = e`, a [generic parameter][term.generic-parameter] of that definition, and take every use of the name within the definition as that generic parameter.
:::

:::relate{from=rule.generic-parameter.list.belongs kind=exception_to to=rule.type-variable.named.one-variable}
:::

:::add{key=rule.generic-parameter.list.complete kind=rule parent=sec.types.generic-parameters keyword="SHALL NOT" binds=term.party.program
       subject=term.generic-parameter raises=diag.generic-parameter.not-listed}
A program SHALL NOT write a [definition expression][term.expression.definition] that lists [generic parameters][term.generic-parameter], where [generalization][term.generalization] would make a [type variable][term.type.static.variable] or a [measure variable][term.measure.variable] that the list does not name a generic parameter of the definition.
:::

:::add{key=rule.generic-parameter.list.constraints-written kind=rule parent=sec.types.generic-parameters keyword="SHALL NOT" binds=term.party.program
       subject=term.constraint raises=diag.generic-parameter.constraint-not-written}
A program SHALL NOT write a [definition expression][term.expression.definition] that lists [generic parameters][term.generic-parameter], where a rule gives a listed generic parameter a [constraint][term.constraint] that the list does not write for it.
:::

:::add{key=rule.generic-parameter.list.constraints-given kind=rule parent=sec.types.generic-parameters keyword=SHALL binds=term.party.implementation
       subject=term.constraint outcome=term.generic-parameter}
The implementation SHALL give a listed [generic parameter][term.generic-parameter] each [constraint][term.constraint] that the list writes for it.
:::
