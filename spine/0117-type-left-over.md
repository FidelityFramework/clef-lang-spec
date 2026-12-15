---
key: spine-0117
title: Spine 117: a type that nothing fixes
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** a type that nothing fixes and nothing generalizes is the unit type. The project owner's words: "Yes, the unit type". The alternative considered was that the program is refused. The other calls in this set are proposals in their wording.

The eighty-eighth set of the expression layer, and the eighth on inference. Sets 110 and 112 each left "a type variable that nothing fixes and that is not generalized". In `ignore Empty` the list has an element type, and nothing in the program says what it is. It is not a generic parameter of anything either: `ignore Empty` is a use, and not a definition.

```
a type variable after unification of everything around it
├─ fixed                                 it has that type                                  (set 115)
├─ made a generic parameter              by generalization of a definition                 (sets 110, 112, 114)
├─ made int, or a record type            by the two rules that say so                      (sets 111, 116)
└─ left over                             ignore Empty      None = None      let mutable last = None in ()
   ├─ accepted: it is the unit type, and a measure left over is 1                          (decided)
   │  └─ why that is safe               no program can tell which type was taken
   └─ refused: the program writes the type                                                 (not chosen)
```

Where each entry comes from: sets 110, 112 and 115. No chapter says what a plain type variable that is left over becomes.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is a type variable that nothing fixes and nothing generalizes? | The unit type (decided) | `rule.unification.left-over` |
| And a measure variable so left? | The measure `1` | the same rule |
| Can a program tell? | No | what follows, below |

**In a program.**

| Written | Gives |
|---|---|
| `ignore Empty` | `()`. The list is a `List<unit>` |
| `None = None` | `true`. Each is an `Option<unit>` |
| `let mutable last = None in ()` | `()`. `last` is an `Option<unit>` |
| `let mutable last = None in (last <- Some 3; last)` | `Some 3`: the assignment fixes the type, and nothing is left over (set 112) |
| `let empty = Empty in ()` | `()`. Nothing is left over: `empty` is generic (set 112), and it is never used |
| `let f x = x + x in ()` | nothing is left over: `x` is of the integer kind (set 111) and its measure is generic (set 114) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| No program can tell which type was taken | a value of the left-over type is never made, compared with one of a known type, or passed where a type is required: any of those would fix it |
| The unit type meets the equality and the comparison constraint | set 48: unit has an equality and an ordering. So `None = None` and `min None None` are accepted |
| No annotation is ever needed for a value that is not used at a type | `rule.unification.left-over` |

**Five calls I made.**

1. **Accepted, as the unit type.** This was the question of the set, and it is decided so. The spine refuses where a choice could change what a program does. Here it cannot.
2. **Unit, and not "any type the implementation likes".** One answer for every implementation costs nothing. Unit is the type with one value, and it meets both constraints.
3. **F# does both.** I ran it: inside a function, `let mutable last = None in ()` and `None = None` are accepted, and F# takes `obj`, a type Clef does not have. At the top of a file, `let mutable top = None` is refused, with the fault it calls "Value restriction".
4. **Clef's own chapters refuse in two nearby cases,** and both are cases where the choice matters: a cons pattern that could be on a list or on an array (`CCS8522`), and a generic parameter with a closed-set constraint (`CCS8506`).
5. **If a later set gives a type variable something a program can observe,** such as a member constraint, that set will have to refuse a left-over variable that has one.

**The alternative.** Refused, as Rust does: the program writes the type, `ignore (Empty: List<int>)` or the like. It catches the odd program in which a value is made and never used at any type.

**Left to later sets.**

- A type variable left over at module level (taken up in set 163: refused on non-generalizable module-level `let` bindings).
- A left-over type variable that has a member constraint or a closed-set constraint. The closed-set chapter refuses the second (`CCS8506`).

**Found in the chapters, not resolved.**

- **No chapter says what a plain type variable that is left over becomes.** I searched every chapter for "could not be inferred", "cannot be inferred", "unresolved type", "unsolved" beside a type variable, and "ambiguous type".
- **The chapters fail closed where the type matters.** `patterns.md` line 435: an unannotated parameter matched only against `h :: t` "fails closed with `CCS8522 [AmbiguousConsPattern]`". `closed-set-type-constraints.md` §3.5: an unsolved closed-set parameter is rejected with `CCS8506`, and "CCS SHALL NOT silently default unsolved closed-set type parameters to `int`".

:::add{key=rule.unification.left-over kind=rule parent=sec.types.meanings keyword=SHALL binds=term.party.implementation
       subject=term.unification outcome=term.type.static.unit}
Where [unification][term.unification] fixes a [type variable][term.type.static.variable] or a [measure variable][term.measure.variable] nowhere, [generalization][term.generalization] makes it a [generic parameter][term.generic-parameter] of no definition, and no other rule gives it a type, the implementation SHALL make the type variable the [unit type][term.type.static.unit] and the measure variable the [measure][term.measure] `1`.
:::
