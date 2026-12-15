---
key: spine-0073
title: Spine 73: a case written with its type before it
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** the name before a case may be a type abbreviation, as in `option.Some 1`. Asked whether it may be an alias or only the name of the definition, the project owner said "Yes, an alias too". That is the set as drafted. The rest of the set was not asked about and is treated as accepted.

The forty-fifth set of the expression layer. Set 53 decided that where two unions in scope each have a case of one name, the name means the case of the later definition. It left the way to reach the earlier one. Set 57 already requires it for an enumeration constant, `Access.Read`. This set enters it for a union case.

```
the name of a case:
├─ alone                     Circle             the case in scope of that name               (set 53)
└─ with its type before it   Shape.Circle       the case Circle of the union Shape           (this set)

everywhere a case is written:
   Shape.Circle 2.0          a union case expression                                          (set 53)
   Shape.Circle              a function                                                       (set 70)
   | Shape.Circle r -> …     a union case pattern                                             (set 53)
   | Shape.Rectangle (height = h) -> …   a case pattern by field name                         (set 71)
```

Where each entry comes from: sets 53 and 57; `type-definitions.md`, "Type Traits"; `inference-name-resolution.md` lines 84 to 95; `ntu-types.md` and `program-hypergraph.md` for where the chapters write it.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is `T.C`, where `T` names a union type and `C` is a case of its definition? | The case `C` of that definition, whatever the name `C` alone means there | `rule.union-case.qualified` |
| May `T.C` be written where `C` is not a case of `T`? | No | `rule.union-case.qualified.case-exists` |
| May `T` be a type abbreviation? | Yes, where it abbreviates a union type | `rule.union-case.qualified`. The question of the set |

**In a program.**

```
type Shape  = Circle of float | Point
type Target = Circle of float * float | Miss       // Circle now means Target's case

Circle (1.0, 2.0)            // Target's
Shape.Circle 2.0             // Shape's
match s with
| Shape.Circle r -> …        // Shape's
| Shape.Point -> …
Shape.Miss                   // refused: Shape has no case Miss
option.Some 1                // the case Some of Option, through the alias (the question)
```

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `Shape.Circle` may be written where `Circle` alone would mean the same | `rule.union-case.qualified` does not ask that the case be shadowed |
| `Shape.Circle` alone is a function | set 70: it is the name of a case with fields, with no argument |
| The type arguments are not written: `Option.Some 1`, and not `Option<int>.Some 1` | the name is the name of the definition |
| A case with its type before it is not a variable pattern, whatever its first letter | it is not a name alone (set 53) |

**Four calls I made.**

1. **The name before the case may be an abbreviation.** This is the question of the set.
2. **The trait `requireQualifiedAccess` is not entered here.** It makes the qualified form the only one. The traits are a set of their own, and none is entered yet.
3. **One refusal has a name and no code.**
4. **Nothing is said on what `A.B` means where `A` names both a type and a value.** `r.X` is a field of a record (set 51). Telling the two apart is for the set on names.

**Left to later sets.**

- The traits, `requireQualifiedAccess` among them.
- A name with a module before it, `M.x`, and `Option.map` beside `Option.Some`.
- A field of a record written with its type before it.

**Found in the chapters, not resolved.**

- **The chapters have it through the trait.** "Type Traits": with `requireQualifiedAccess`, "Field labels or union cases must be qualified with the type name". No passage says the qualified form may be used without the trait; `inference-name-resolution.md` only says the cases are not added to the names in scope where the type has it.
- **Two definitions written for Clef carry the trait.** `ntu-types.md` defines `NTUWidth` and `NTUKind` with it, and `clef-expr.md` defines `ClefExpr` and `NativePattern` with it.
- **One use names a case the definition does not have.** `ntu-types.md` gives `NTUWidth` the cases `Selected` and `Resolved`. `program-hypergraph.md` line 62 writes `NTUWidth.Resolved` and `NTUWidth.Fixed`. I searched every chapter for the four type names followed by a case; these two are all there is.
- No chapter writes a case after an abbreviation. I searched for `option.` and `list.` followed by `Some`, `None`, `Empty` or `Cons`.

:::add{key=diag.union.no-such-case kind=diagnostic parent=sec.expressions.unions code=CLEF4058}
# no such case in the union
A case is written after the name of a union type that has no case of that name.
:::

:::add{key=rule.union-case.qualified kind=rule parent=sec.expressions.unions keyword=SHALL binds=term.party.implementation
       subject=term.type.definition.union.case}
The implementation SHALL read `T.C`, written as an [expression][term.expression] or as a [pattern][term.pattern], as the [case][term.type.definition.union.case] `C` of a [union definition][term.type.definition.union], where `T` is the name of that definition or of a [type abbreviation][term.type.definition.abbreviation] of a type made of it, whatever the name `C` alone stands for there.
:::

:::add{key=rule.union-case.qualified.case-exists kind=rule parent=sec.expressions.unions keyword="SHALL NOT" binds=term.party.program
       subject=term.type.definition.union.case raises=diag.union.no-such-case}
A program SHALL NOT write `T.C`, where `T` names a union type, with a `C` that is not a [case][term.type.definition.union.case] of the [union definition][term.type.definition.union] that type is made of.
:::
