---
key: spine-0028
title: Spine 28: the kinds of type definition, and which make a new type
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-12:** four kinds of type definition. There is no struct definition: a struct is written only with the trait, `type S : struct =`, on a record or a union. A type extension is not a kind, and a dimension or measure definition is not a type definition. The rules are still proposals.

**Changed 2026-12-13 with set 57, by decision:** the entry for the enumeration said its values "are named constants". An enumeration is open, so it now says a value need not be one the definition names.

The sixth set of the type layer. It enters the kinds of type definition a program can write, and says which of them make a new type. That finishes what "the same type" means for a named type.

```
type definition
├─ type abbreviation     type Pair = int * int          a new name for a type; no new type
├─ record definition     type P = { X: int; Y: int }    named fields
├─ union definition      type C = Red | Green           cases
└─ enumeration           type A = | Read = 1            named constants
```

Where each entry comes from: `type-definitions.md`, the opening, "Type Kind Inference" and "Type Abbreviations"; `types-and-type-constraints.md`, "Expanding Abbreviations and Inference Equations".

**Revised 2026-12-12: the struct definition is removed.** The first draft had a fifth kind, written `struct ... end`, taken from the chapter. The language does not have it. What the chapter says about it describes something Clef does not have:

- the production `struct-type-defn := type-name type-traits~opt '=' struct struct-type-body end`;
- the section "Struct Type Definitions";
- in "Type Kind Inference", the line "`struct ... end` defines an explicit struct type";
- in the table of traits, "`struct ... end` definitions" as something the `struct` trait applies to.

A struct type is a record type or a union type whose definition has the `struct` trait. It gets its entry with traits.

**This set has no productions, on purpose.** The grammar of a definition needs fields, cases, traits, attributes, access and members, and none of those has entries yet. A production written now would leave them out and refuse programs that are valid. Each kind gets its form in its own set. What is entered here is the part the type layer needs: which definitions make a type of their own.

**Calls made, now decided.**

1. **A type extension is not a kind.** The chapter's opening list counts it, and its own sentence says it does not define a type: "With the exception of type abbreviations and type extension definitions, type definitions define fresh, named types". It adds members to a type that exists. It comes with members.
2. **A dimension or measure definition is not a type definition.** The same chapter says they "are declared by `dimension-defn` and `measure-defn`, not by type definitions". They come with the measures set.

**Left to later sets.**

- The form of each kind, and fields, cases and constants.
- Type traits (`: struct`, `: noEquality`, …), which the chapter states with requirement keywords and codes `CCS0040` and `CCS0041`.
- Members. The chapter gives them 483 of its 1 487 lines: properties, methods, named and optional arguments, overloading.
- A struct that contains itself by value. *Taken up by set 139.*
- That an abbreviation's constraints must be enough for the type it abbreviates.

**Found in the chapters, not resolved.**

- `type-definitions.md` is 1 487 lines with four requirement keywords, all in "Type Traits" and "Field Modifiers".
- Lists of kinds that disagree. This chapter's opening has seven. Its section "Type Kind Inference" has five. `types-and-type-constraints.md` says a type definition has a kind "which is one of" Class, Interface, Struct, Record, Union, Enum, Measure, Abstract.
- The section "Type Kind Inference" infers nothing: the kind is how the definition is written.
- No code for an abbreviation that refers to itself, or for one that declares a parameter it does not use. The two diagnostics below have names and no code.
- The record section says a record's inputs "are accessible as properties".

:::add{key=sec.types.definitions kind=section parent=ch.types after=sec.types.generic-parameters}
# Kinds of type definition
The kinds of type definition a program can write, and which of them make a new type.
:::

:::add{key=term.type.definition.abbreviation kind=term parent=term.type.definition forms="type abbreviation,type abbreviations"}
# type abbreviation
A [type definition][term.type.definition] that gives a new name to a type that already exists: `type Pair = int * int`. It makes no new type.
:::

:::add{key=term.type.definition.record kind=term parent=term.type.definition after=term.type.definition.abbreviation forms="record definition,record definitions,record type,record types"}
# record definition
A [type definition][term.type.definition] whose values are made of named fields: `type P = { X: int; Y: int }`. A record type is a [named type][term.type.static.named] made of one.
:::

:::add{key=term.type.definition.union kind=term parent=term.type.definition after=term.type.definition.record forms="union definition,union definitions,union type,union types"}
# union definition
A [type definition][term.type.definition] whose values are each one of a listed set of cases: `type C = Red | Green`. A union type is a [named type][term.type.static.named] made of one.
:::

:::add{key=term.type.definition.enumeration kind=term parent=term.type.definition after=term.type.definition.union forms="enumeration,enumerations,enumeration type,enumeration types"}
# enumeration
A [type definition][term.type.definition] that names constants: `type A = | Read = 1 | Write = 2`. A value of its type is an integer or a character, and need not be one the definition names.
:::

:::add{key=diag.type-abbreviation.cyclic kind=diagnostic parent=sec.types.definitions code=CLEF3010}
# type abbreviation refers to itself
Replacing a type abbreviation by the type it abbreviates never ends.
:::

:::add{key=diag.type-abbreviation.unused-parameter kind=diagnostic parent=sec.types.definitions after=diag.type-abbreviation.cyclic code=CLEF3011}
# generic parameter of a type abbreviation is not used
A type abbreviation declares a generic parameter that the abbreviated type does not use and no constraint on the abbreviation uses.
:::

:::add{key=rule.type-definition.makes-new-type kind=rule parent=sec.types.definitions keyword=SHALL binds=term.party.implementation
       subject=term.type.definition}
The implementation SHALL treat the type made of a [record definition][term.type.definition.record], a [union definition][term.type.definition.union] or an [enumeration][term.type.definition.enumeration] as a different type from the type made of every other [type definition][term.type.definition].
:::

:::add{key=rule.type-abbreviation.same-as-abbreviated kind=rule parent=sec.types.definitions keyword=SHALL binds=term.party.implementation
       subject=term.type.definition.abbreviation}
The implementation SHALL treat a type written with a [type abbreviation][term.type.definition.abbreviation] as the same type as the type it abbreviates.
:::

:::relate{from=rule.type-abbreviation.same-as-abbreviated kind=exception_to to=rule.type.named.same-type}
:::

:::add{key=rule.type-abbreviation.not-cyclic kind=rule parent=sec.types.definitions keyword="SHALL NOT" binds=term.party.program
       subject=term.type.definition.abbreviation raises=diag.type-abbreviation.cyclic}
A program SHALL NOT define a [type abbreviation][term.type.definition.abbreviation] that abbreviates a type written with that abbreviation, directly or through other abbreviations.
:::

:::add{key=rule.type-abbreviation.uses-every-parameter kind=rule parent=sec.types.definitions keyword="SHALL NOT" binds=term.party.program
       subject=term.type.definition.abbreviation raises=diag.type-abbreviation.unused-parameter}
A program SHALL NOT declare, on a [type abbreviation][term.type.definition.abbreviation], a [generic parameter][term.generic-parameter] that neither the abbreviated type nor a [constraint][term.constraint] on the abbreviation uses.
:::
