---
key: spine-0027
title: Spine 27: generic parameters and constraints
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-12:** Clef has no subtyping. There is no subtype constraint and no `#type`, and they are not entered at all. A rule that refused a subtype constraint, and one that refused a nullness constraint, were removed on 2026-12-12: neither is a concept of the language, so neither gets a rule or a diagnostic. The two terms and the two kinds of constraint were presented with that question and drew no objection; they are treated as accepted. The rules are still proposals.

What follows from the decision and is not done here: `:>` is a symbolic keyword in set 16 and now has no use in a type; the section "Subtyping and Coercion" and every mention of a base type or an interface in `types-and-type-constraints.md` describe something Clef does not have; and with no subtyping, a value fits where a type is required only if it has the same type, which is the general rule left for the inference set.

**Changed 2026-12-14 with set 178, by decision:** `gram.typar-defn` adds `'axis' typar ( ':' measure )?` for generic parameters of the `Axis` sort. Set 178 is decided.

**Changed 2026-12-14 with set 174, by decision:** `gram.typar-defn` adds `'basis' typar | 'frame' typar` for generic parameters of the `Basis` and `Frame` sorts. Set 174 is decided.

**Changed 2026-12-14 with set 153, by decision:** `gram.constraint` adds `member-constraint`, and `gram.member-constraint` and `gram.member-sig` are added below, written on ordinary `named-typar` (`'a`) with no `^a` sigil. Set 153 is decided.

**Changed 2026-12-13 with set 132:** `gram.typar-defn` adds `'dimension' typar`, for a generic parameter of the dimension sort. Set 132 is decided.

**Changed 2026-12-13 with set 128:** `gram.typar-defn` lets a measure parameter be followed by `:` and a dimension. A dimension has the form of a measure, so the production names `measure`. Set 128 is decided.

**Changed 2026-12-13 with set 120:** `gram.constraint` has two more alternatives, `equality-constraint` and `comparison-constraint`, and their two productions are added below. The two constraints themselves are entered in set 113, so the productions name no subject.

The fifth set of the type layer. Earlier sets say "the parameter of a type definition" without an entry for it. This set enters it, and enters the condition that can be put on one.

```
generic parameter            a name a definition is written over: the 'T in option<'T>

constraint                   a condition on what may be supplied for a generic parameter
├─ member constraint         the type has a member of a given name and type
└─ closed-set constraint     the type is one of a listed set:  'T : (int | string)
```

Where each entry comes from: `types-and-type-constraints.md`, "Type Constraints", "Type Parameter Definitions" and "Static Member Witnesses"; `closed-set-type-constraints.md` §1, §2.1 and §3.1; `error-handling.md` for the codes.

**"Generic parameter", not "type parameter".** A parameter can stand for a measure, so "type parameter" would be wrong for half of them. The chapters use both words: "type parameter" 62 times in 22 chapters, "generic parameter" 29 times in 10. Which sort a parameter has is already said by the sort; there is no separate term for "a generic parameter of the measure sort".

**Two kinds of constraint are entered. The chapter lists ten.** `types-and-type-constraints.md` opens its section with "F# supports the following type constraints" and lists ten. Clef's own chapter adds an eleventh. This is what the chapters say about each:

| Kind | Written | What the chapters say | Entered |
|---|---|---|---|
| closed set | `'T : (A \| B)` | Clef's own chapter, 153 requirement keywords | yes |
| member | `(^a or ^b) : (member-sig)` | How Clef resolves operations on a generic type; "SRTP" is used 55 times in 11 chapters | yes |
| equality, comparison | `'T : equality` | Met "through SRTP"; one paragraph says a type opts out with the `NoEquality` attribute, the next with the `noEquality` type trait | with the operators |
| value type | `'T : struct` | Defined by "struct types", "enum types" | with type definitions |
| reference type | `'T : not struct` | Defined by "Class types", "Interface types" | with type definitions |
| unmanaged | `'T : unmanaged` | Lists `decimal` and `nativeptr<type>` | with type definitions |
| enumeration | `'T : enum<type>` | "an F# enumeration type" | with type definitions |
| default constructor | `'T : (new : unit -> 'T)` | "supported for record and class types"; `new` is not a keyword | no |
| subtype | `'T :> type`, `#type` | Defined by "the base types and interface types" of a type. The same chapter says "Clef has no class inheritance hierarchy and no universal base type", and `class`, `interface` and `inherit` are not keywords. `:>` and `#` still are | no; see below |
| nullness | `'T : null` | Refused | no |
| delegate | `'T : delegate<…>` | "NOT SUPPORTED"; "accepted for source compatibility but produces a compile-time error", with no code | no |

**The subtype constraint is the one that needs a decision from the language, not from me.** Everything the chapter says about it rests on base types and interfaces, which the same chapter says Clef does not have. Its example is `'T :> ICloseable`, glossed "(or trait, resolved via SRTP in Clef)". If Clef has no subtyping, then `:>`, `#type` and the whole section "Subtyping and Coercion" go, and two symbolic keywords with them. I have left it out and not written a rule that refuses it.

**Left to later sets.**

- Where a list of generic parameters may be written: on a type definition, on a function. Those come with type definitions and with declarations. The productions here give the list itself.
- The form of a member constraint. It needs `member-sig`, which the chapter gives as "see Section 10". *Settled 2026-12-14 by set 153.*
- A closed set "with" laws, and a constraint that relates several parameters (`closed-set-type-constraints.md` §3.2, §5.2). They need contracts.
- A parameter of the dimension, basis or frame sort, and the bound on a measure parameter. *Settled by sets 128, 132, and 174.*
- Matching on a type, `match 'T with`, which is the other half of the closed-set chapter. It comes with expressions. *Settled 2026-12-14 by set 150.*

**Found in the chapters, not resolved.**

- Two codes for a nullness constraint. The types chapter says `'T : null` is `CCS8010`. The catalogue gives `CCS8010` as "The `null` keyword is not permitted" and `CCS8710` as "Null constraint is not a Clef constraint". Both are diagnostics for something the language does not have. `null` is in none of the keyword lists entered in set 16.
- `CCS8711` is "Unsupported constraint". Nothing says which constraints are unsupported.
- No code for a constraint that is not met in general. The closed-set chapter has `CCS8502`; its fifteen codes, `CCS8500` to `CCS8514`, are marked provisional.
- A member constraint may be put only on a variable of the form `^ident`. The chapter says so with "must" and names no diagnostic.
- `CCS8006` is "Tuple mismatch (length or struct kind)". So a struct tuple and a tuple are different types to the catalogue, which the note in the types chapter does not say. This bears on what set 26 left out.
- The section's examples use `raise`, `exn`, `obj`, `EventArgs` and `new EventHandler(...)`.

:::add{key=sec.types.generic-parameters kind=section parent=ch.types after=sec.types.arguments}
# Generic parameters and constraints
The names a definition is written over, and the conditions on what may be supplied for them.
:::

:::add{key=term.generic-parameter kind=term parent=sec.types.generic-parameters forms="generic parameter,generic parameters"}
# generic parameter
A name that a definition is written over, so that the definition can be used with different arguments: the `'T` in `option<'T>`. It has a [sort][term.sort]. Inside the definition it is used as a [type variable][term.type.static.variable] or as a [measure][term.measure].
:::

:::add{key=term.constraint kind=term parent=sec.types.generic-parameters after=term.generic-parameter forms="constraint,constraints,type constraint,type constraints"}
# constraint
A condition on a [generic parameter][term.generic-parameter] that limits what may be supplied for it.
:::

:::add{key=term.constraint.member kind=term parent=term.constraint forms="member constraint,member constraints"}
# member constraint
A [constraint][term.constraint] that the type supplied has a member of a given name and type.
:::

:::add{key=term.constraint.closed-set kind=term parent=term.constraint after=term.constraint.member forms="closed-set constraint,closed-set constraints,closed set"}
# closed-set constraint
A [constraint][term.constraint] that the type supplied is one of a listed set of types, its members: `'T : (int | string)`.
:::

:::add{key=gram.typar-defn kind=grammar parent=sec.types.generic-parameters subject=term.generic-parameter}
typar-defn := typar | 'dimension' typar | 'basis' typar | 'frame' typar | 'axis' typar ( ':' measure )? | 'measure' typar ( ':' measure )?
:::

:::add{key=gram.typar-defns kind=grammar parent=sec.types.generic-parameters}
typar-defns := '<' typar-defn ( ',' typar-defn )* typar-constraints? '>'
:::

:::add{key=gram.typar-constraints kind=grammar parent=sec.types.generic-parameters}
typar-constraints := 'when' constraint ( 'and' constraint )*
:::

:::add{key=gram.constraint kind=grammar parent=sec.types.generic-parameters subject=term.constraint}
constraint := closed-set-constraint | member-constraint | equality-constraint | comparison-constraint
:::

:::add{key=gram.member-sig kind=grammar parent=sec.types.generic-parameters}
member-sig := 'static'? 'member' ( ident | '(' symbolic-op ')' ) ':' type
:::

:::add{key=gram.member-constraint kind=grammar parent=sec.types.generic-parameters subject=term.constraint.member}
member-constraint := ( named-typar | '(' named-typar ( 'or' named-typar )+ ')' ) ':' '(' member-sig ')'
:::

:::add{key=gram.named-typar kind=grammar parent=sec.types.generic-parameters}
named-typar := "'" ident
:::

:::add{key=gram.closed-member kind=grammar parent=sec.types.generic-parameters}
closed-member := type
:::

:::add{key=gram.closed-set-members kind=grammar parent=sec.types.generic-parameters}
closed-set-members := closed-member ( '|' closed-member )*
:::

:::add{key=gram.closed-set-constraint kind=grammar parent=sec.types.generic-parameters subject=term.constraint.closed-set}
closed-set-constraint := named-typar ':' '(' closed-set-members ')'
:::

:::add{key=gram.equality-constraint kind=grammar parent=sec.types.generic-parameters}
equality-constraint := named-typar ':' 'equality'
:::

:::add{key=gram.comparison-constraint kind=grammar parent=sec.types.generic-parameters}
comparison-constraint := named-typar ':' 'comparison'
:::

:::add{key=diag.CCS8501 kind=diagnostic parent=sec.types.generic-parameters code=CLEF3025}
# CCS8501
A closed set of types is written where a type is required.
:::

:::add{key=diag.CCS8502 kind=diagnostic parent=sec.types.generic-parameters after=diag.CCS8501 code=CLEF3026}
# CCS8502
No member of a closed set is the type supplied.
:::

:::add{key=rule.generic-parameter.type-sort-unless-named kind=rule parent=sec.types.generic-parameters keyword=SHALL binds=term.party.implementation
       subject=term.generic-parameter}
The implementation SHALL give a [generic parameter][term.generic-parameter] the [type sort][term.sort.type] unless its declaration names another [sort][term.sort].
:::

:::add{key=rule.constraint.closed-set.same-type-decides kind=rule parent=sec.types.generic-parameters keyword=SHALL binds=term.party.implementation
       subject=term.constraint.closed-set}
The implementation SHALL treat a type as meeting a [closed-set constraint][term.constraint.closed-set] where, and only where, it is the same type as one of the members.
:::

:::add{key=rule.constraint.closed-set.member-required kind=rule parent=sec.types.generic-parameters keyword="SHALL NOT" binds=term.party.program
       subject=term.constraint.closed-set raises=diag.CCS8502}
A program SHALL NOT supply, for a [generic parameter][term.generic-parameter] that has a [closed-set constraint][term.constraint.closed-set], a type that does not meet it.
:::

:::add{key=rule.constraint.closed-set.not-a-type kind=rule parent=sec.types.generic-parameters keyword="SHALL NOT" binds=term.party.program
       subject=term.constraint.closed-set raises=diag.CCS8501}
A program SHALL NOT write a closed set of types, `(A | B)`, where a type is required.
:::

:::add{key=rule.constraint.member.not-left-to-run-time kind=rule parent=sec.types.generic-parameters keyword="SHALL NOT" binds=term.party.implementation
       subject=term.constraint.member cond=term.phase.run-time}
The implementation SHALL NOT leave a [member constraint][term.constraint.member] to be resolved at [run time][term.phase.run-time].
:::

