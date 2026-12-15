---
key: spine-0074
title: Spine 74: type traits, and the one that requires a qualified name
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** on a union with `requireQualifiedAccess`, the bare name of one of its cases, written as a pattern, is refused. Asked whether it is refused or a variable, the project owner said "Yes, refused". That is the set as drafted. The rest of the set was not asked about and is treated as accepted.

The forty-sixth set of the expression layer. Twelve earlier sets mention a trait, and none enters one. This set enters what a type trait is, and the first of them, which set 73 left.

```
type trait                     a name after ':' in the head of a type definition
                               type T : trait1, trait2 = …
└─ requireQualifiedAccess      a case of the union is named only with its type before it

not entered yet, each with the set its subject belongs to:
   struct, structOfArrays, noCopy                                      how a value is held (struct: entered with set 94)
   flags                                                               withdrawn with set 76: not in the language, for now
   noEquality, noComparison, customEquality, customComparison          comparison
```

Where each entry comes from: `type-definitions.md`, "Type Traits"; sets 53 and 73; `ntu-types.md` and `clef-expr.md` for definitions that carry the trait.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What may be written as a type trait? | Only the name of a type trait | `rule.type-trait.known` (`CCS0041`) |
| Is the name of a trait a keyword? | No. Anywhere else it is an identifier like any other | `rule.type-trait.name-not-reserved` |
| What does `requireQualifiedAccess` do on a union? | The name of a case of it has no scope. The case is named only as `T.C` | `rule.require-qualified-access.case-not-in-scope` |
| What is such a case's name, written alone as a pattern on a value of that union? | Refused | `rule.require-qualified-access.case-alone-in-pattern`. The question of the set |

**In a program.**

```
type Token : requireQualifiedAccess =
    | Ident of int
    | Eof

Token.Ident 3                // accepted
Token.Eof                    // accepted
let requireQualifiedAccess = 2   // accepted: the name of a trait is not a keyword

match t with
| Token.Ident n -> …
| Eof -> …                   // refused as drafted. Without the rule, Eof is a variable that matches every token
```

**What follows, with no rule here.**

| Fact | From |
|---|---|
| The set of traits is closed | a trait is a term under "type trait", and `rule.type-trait.known` refuses any other name |
| A union with the trait does not shadow a case of the same name in an earlier union | its cases have no scope (set 46) |
| `Ident 3`, written alone, means whatever `Ident` means there, and is refused where it means nothing | the name is not in scope |
| The trait changes nothing for an enumeration | set 57: a constant is always named with its enumeration before it |
| Several traits are written with commas: `type T : noEquality, requireQualifiedAccess = …` | `term.type-trait` |

**Five calls I made.**

1. **A case's name alone, as a pattern on that union, is refused.** This is the question of the set. By set 53 a name that is not a case in scope is a variable pattern, which matches anything.
2. **The table of traits is the tree, and not a list in a rule.** The chapter has a table of ten. Each of the others is entered with its subject, so the specification never names a trait it gives no meaning to.
3. **The trait is entered for a union only.** The chapter gives it to a record as well, for its field names. No set has a field written with its type before it.
4. **Where the list of traits is written in the grammar is left.** The chapter puts it after the generic parameters and their constraints.
5. **The new refusal has a name and no code.**

**Left to later sets.**

- The other nine traits, and a trait that takes arguments, `struct(layout = …)`.
- The trait on a record (*taken up by set 138*), and on a module.
- The removed bracketed form, `[<Struct>]`, and its code `CCS0040`.

**Found in the chapters, not resolved.**

- **`CCS0041` is not in the catalogue.** "Type Traits" says an unrecognized trait name "SHALL be rejected with `CCS0041 [UnknownTrait]`". The code is in four chapters and not in `error-handling.md`, which has `CCS0040`.
- **The chapter has no code for a trait on the wrong kind of definition.** The table has a column "Applies To" and no rule that refuses anything else.
- The trap of call 1 is known to the inherited text. `patterns.md` has one requirement keyword in 687 lines, on a warning for an uppercase variable name (recorded in set 42).

:::add{key=term.type-trait kind=term parent=sec.types.definitions forms="type trait,type traits,trait,traits"}
# type trait
A name written after `:` in the head of a [type definition][term.type.definition] that states a property of the type: `type T : trait1, trait2 = …`. Several are separated by commas.
:::

:::add{key=term.type-trait.require-qualified-access kind=term parent=term.type-trait forms="requireQualifiedAccess trait"}
# requireQualifiedAccess trait
The [type trait][term.type-trait] `requireQualifiedAccess`. On a [union definition][term.type.definition.union] it leaves each [case][term.type.definition.union.case] to be named only with its type before it.
:::

:::add{key=diag.CCS0041 kind=diagnostic parent=sec.types.definitions code=CLEF3012}
# CCS0041
`UnknownTrait`: a name written as a type trait is not the name of one.
:::

:::add{key=diag.require-qualified-access.case-alone kind=diagnostic parent=sec.expressions.unions code=CLEF4059}
# case that requires its type written alone
A pattern is the name alone of a case of a union that has the `requireQualifiedAccess` trait, on a value of that union.
:::

:::add{key=rule.type-trait.known kind=rule parent=sec.types.definitions keyword="SHALL NOT" binds=term.party.program
       subject=term.type-trait raises=diag.CCS0041}
A program SHALL NOT write, as a [type trait][term.type-trait], a name that is not the name of a type trait.
:::

:::add{key=rule.type-trait.name-not-reserved kind=rule parent=sec.types.definitions keyword="SHALL NOT" binds=term.party.implementation
       subject=term.type-trait}
The implementation SHALL NOT treat the name of a [type trait][term.type-trait] as a keyword: written anywhere but as a type trait, it is an identifier like any other.
:::

:::add{key=rule.require-qualified-access.case-not-in-scope kind=rule parent=sec.expressions.unions keyword="SHALL NOT" binds=term.party.implementation
       subject=term.type-trait.require-qualified-access}
The implementation SHALL NOT give the name of a [case][term.type.definition.union.case] a [scope][term.scope] where its [union definition][term.type.definition.union] has the [requireQualifiedAccess trait][term.type-trait.require-qualified-access].
:::

:::relate{from=rule.require-qualified-access.case-not-in-scope kind=exception_to to=rule.union.case-scope}
:::

:::add{key=rule.require-qualified-access.case-alone-in-pattern kind=rule parent=sec.expressions.unions keyword="SHALL NOT" binds=term.party.program
       subject=term.type-trait.require-qualified-access raises=diag.require-qualified-access.case-alone}
A program SHALL NOT write, as a [pattern][term.pattern] on a value of a union type whose definition has the [requireQualifiedAccess trait][term.type-trait.require-qualified-access], a name alone that is the name of a [case][term.type.definition.union.case] of that definition.
:::

:::relate{from=rule.require-qualified-access.case-alone-in-pattern kind=exception_to to=rule.pattern.name-is-case}
:::
