---
key: spine-0169
title: Spine 169: type extensions
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** Clef keeps both intrinsic (same-module) and optional (`open`-scoped) type extensions, with original and intrinsic members taking precedence over optional extension members. The project owner's words: "1". The alternatives considered were intrinsic extensions only and dropping type extensions altogether. The other calls in this set are proposals in their wording.

A follow-up to sets 28, 146, 160, and 162. Set 28 ruled that a **type extension** (`type T with member ...`) is not a fifth kind of type definition because it makes no new type — it only adds members to an existing record, union, or enumeration. `type-definitions.md` lines 744–864 distinguish two kinds of type extension: an **intrinsic type extension**, written in the same module as `type T` (whose members become part of `T` everywhere `T` is in scope), and an **optional type extension**, written in a different module (whose members become visible only when that module is opened, with original and intrinsic members preferred over optional extensions).

```
type extension                   type T with member ...  (adds members only; never fields or cases; not on abbreviations)
├─ intrinsic extension           in the same module as type T; part of T everywhere; no name clash with existing members/fields/cases
└─ optional extension            in a different module from type T; visible only when that module is opened
   ├─ both intrinsic and optional extensions (matches type-definitions.md; original/intrinsic win over optional)  (decided)
   ├─ intrinsic extensions only (same module as type T; member lookup never depends on open)                      (not chosen)
   └─ no type extensions at all (all members declared directly inside type T = ...)                               (not chosen)
```

Where each entry comes from: `type-definitions.md`, "Type Extensions" (lines 744–864); sets 28, 146, 160, and 162.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is a type extension? | A declaration `type T with ...` that attaches additional instance or static members to an existing record, union, or enumeration without defining a new type | `term.type-extension` |
| May a type extension declare fields or union cases? | No: members only | `rule.type-extension.members-only` |
| May a type extension extend a type abbreviation? | No: abbreviations make no new type (set 28) | `rule.type-extension.no-abbreviation` |
| What is an intrinsic type extension? | A type extension in the same module as `type T`; its members are part of `T` everywhere `T` is in scope and may not clash with existing members, fields, or cases | `term.type-extension.intrinsic`, `rule.type-extension.intrinsic.part-of-type`, `rule.type-extension.intrinsic.no-clash` |
| What is an optional type extension? | A type extension in a different module from `type T`; its members are in scope only when that module is opened (`open ExtMod`), and original or intrinsic members win over optional ones | `term.type-extension.optional`, `rule.type-extension.optional.open-required`, `rule.type-extension.optional.precedence` |
| May an optional type extension inspect hidden fields or cases of an abstract type? | No: abstract type opacity still holds (`CCS8461`, set 162) | `rule.type-extension.optional.no-abstract-internals` |

**In a program.** I verified the F# column with `dotnet fsi`.

```clef
module Geometry =
    type Point = { X: int; Y: int }

    type Point with
        member this.Norm1 = abs this.X + abs this.Y

module PointExtras =
    open Geometry
    type Point with
        member this.ManhattanTo (other: Point) = abs (this.X - other.X) + abs (this.Y - other.Y)
        member this.Norm1 = 0
```

| Written | Gives | F# |
|---|---|---|
| `open Geometry` then `p.Norm1` | `abs p.X + abs p.Y` (intrinsic extension is part of `Point`) | the same |
| `open Geometry` then `p.ManhattanTo q` (without `open PointExtras`) | refused: optional extension member not in scope | the same |
| `open Geometry; open PointExtras` then `p.ManhattanTo q` | accepted: `PointExtras` is open | the same |
| `open Geometry; open PointExtras` then `p.Norm1` | `abs p.X + abs p.Y` (intrinsic member wins over optional extension) | the same (`10`, not `20`) |
| `type Pair = int * int` then `type Pair with member this.First = ...` | refused: cannot extend a type abbreviation | refused (`FS0964`) |
| `type Point with { Z: int }` | refused: extensions add members only, never fields | refused |
| `type Resource.Handle with member this.Leak = this.Fd` (where `Handle` is abstract) | refused (`CCS8461`): cannot access hidden representation | the same |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| An intrinsic type extension splits a large type's members from its data definition without changing visibility for callers | `rule.type-extension.intrinsic.part-of-type` |
| Under set 160's strict file order, an intrinsic extension may appear later in the same module (or in a later file contributing to the same module) after the type definition, visible to code that follows it | sets 160 and `rule.type-extension.intrinsic.part-of-type` |
| Member names inside an intrinsic extension obey set 146's distinct-name rule (no overloading) | `rule.type-extension.intrinsic.no-clash` and set 146 |
| Optional extension members cannot bypass module signature sealing (`CCS8461`) | `rule.type-extension.optional.no-abstract-internals` and set 162 |

**Four calls I made.**

1. **Keep both intrinsic and optional (`open`-scoped) type extensions.** This is the question of the set, matching `type-definitions.md` lines 744–864. Intrinsic extensions let a module define a type and helper functions first, then attach members that call those functions; optional extensions let downstream libraries add dot-syntax helpers to existing types (including core types like `List<'T>` or `string`) without modifying the defining module.
2. **Original and intrinsic members take precedence over optional extension members** (`rule.type-extension.optional.precedence`), matching both `type-definitions.md` and F#.
3. **Refuse extending type abbreviations and refuse adding fields or cases,** matching set 28 and `type-definitions.md` line 774.
4. **Two diagnostics with names and no codes** (`diag.type-extension.abbreviation` and `diag.type-extension.fields-not-allowed`), reusing `diag.member.duplicate-name` (set 146) and `diag.CCS8461` (set 162) where they already apply.

**The alternatives.**
- **Intrinsic type extensions only** (same module as `type T`, dropping optional extensions under Invariant 8): member lookup `x.Foo` is 100% determined by `x`'s type and never changes when a module is opened or closed; downstream libraries write ordinary module functions (`PointExtras.manhattanTo p q`) and pipes (`p |> PointExtras.manhattanTo q`).
- **Drop type extensions altogether** (under Invariant 8): all members of `T` are written directly inside `type T = ...`; everything else is a module function.

**Left to later sets.**

- Whether two opened modules declaring optional extension members with the same name on the same type shadow by `open` order (as in F#) or are refused as ambiguous (if optional extensions are kept).
- Whether optional extension members can satisfy a member constraint (set 153) or only original/intrinsic members satisfy member constraints (matching F# SRTP rules).

**Found in the chapters, not resolved.**

- **`type-definitions.md` lines 787–803 describe optional extension resolution** using F# wording ("if both an original member and an extension member match, the original member is preferred") and mention CLR extension-method interop, which Clef does not have.
- **`type-definitions.md` does not state whether optional extension members satisfy member constraints** (in F#, SRTP member constraints only see intrinsic members, never optional extensions).

:::add{key=term.type-extension kind=term parent=sec.types.definitions after=term.member forms="type extension,type extensions"}
# type extension
A declaration `type T with ...` that adds [instance members][term.member.instance] or [static members][term.member.static] to an existing [record definition][term.type.definition.record], [union definition][term.type.definition.union], or [enumeration][term.type.definition.enumeration] without defining a new type.
:::

:::add{key=term.type-extension.intrinsic kind=term parent=term.type-extension forms="intrinsic type extension,intrinsic type extensions,intrinsic extension,intrinsic extensions"}
# intrinsic type extension
A [type extension][term.type-extension] declared in the same [module][term.module] as the [type definition][term.type.definition] it extends.
:::

:::add{key=term.type-extension.optional kind=term parent=term.type-extension after=term.type-extension.intrinsic forms="optional type extension,optional type extensions,optional extension,optional extensions"}
# optional type extension
A [type extension][term.type-extension] declared in a different [module][term.module] from the [type definition][term.type.definition] it extends.
:::

:::add{key=diag.type-extension.abbreviation kind=diagnostic parent=sec.types.definitions after=diag.member.clashes-with-field-or-case code=CLEF3021}
# type extension on a type abbreviation
A type extension names a type abbreviation rather than a record, union, or enumeration definition.
:::

:::add{key=diag.type-extension.fields-not-allowed kind=diagnostic parent=sec.types.definitions after=diag.type-extension.abbreviation code=CLEF3022}
# fields or cases in a type extension
A type extension attempts to add fields or union cases rather than members.
:::

:::add{key=rule.type-extension.members-only kind=rule parent=sec.types.definitions keyword="SHALL NOT" binds=term.party.program
       subject=term.type-extension raises=diag.type-extension.fields-not-allowed}
A program SHALL NOT declare [fields][term.field] or [cases][term.type.definition.union.case] in a [type extension][term.type-extension].
:::

:::add{key=rule.type-extension.no-abbreviation kind=rule parent=sec.types.definitions keyword="SHALL NOT" binds=term.party.program
       subject=term.type-extension raises=diag.type-extension.abbreviation}
A program SHALL NOT write a [type extension][term.type-extension] on a [type abbreviation][term.type.definition.abbreviation].
:::

:::add{key=rule.type-extension.intrinsic.part-of-type kind=rule parent=sec.types.definitions keyword=SHALL binds=term.party.implementation
       subject=term.type-extension.intrinsic}
Where a [type extension][term.type-extension] is declared in the same [module][term.module] as the [type definition][term.type.definition] it extends, the implementation SHALL treat it as an [intrinsic type extension][term.type-extension.intrinsic] whose [members][term.member] belong to that type everywhere the type is in scope.
:::

:::add{key=rule.type-extension.intrinsic.no-clash kind=rule parent=sec.types.definitions keyword="SHALL NOT" binds=term.party.program
       subject=term.type-extension.intrinsic raises=diag.member.duplicate-name}
A program SHALL NOT declare a [member][term.member] in an [intrinsic type extension][term.type-extension.intrinsic] with the same name as an existing member, [field][term.field], or [case][term.type.definition.union.case] of that [type definition][term.type.definition].
:::

:::add{key=rule.type-extension.optional.open-required kind=rule parent=sec.types.definitions keyword=SHALL binds=term.party.implementation
       subject=term.type-extension.optional}
Where a [type extension][term.type-extension] is declared in a different [module][term.module] from the [type definition][term.type.definition] it extends, the implementation SHALL treat it as an [optional type extension][term.type-extension.optional] whose [members][term.member] are in scope only where that module is opened by a [module import][term.module.import].
:::

:::add{key=rule.type-extension.optional.precedence kind=rule parent=sec.types.definitions keyword=SHALL binds=term.party.implementation
       subject=term.type-extension.optional}
Where a [type definition][term.type.definition] has an original or [intrinsic][term.type-extension.intrinsic] [member][term.member] with the same name as an [optional type extension][term.type-extension.optional] member in scope, the implementation SHALL resolve to the original or intrinsic member.
:::

:::add{key=rule.type-extension.optional.no-abstract-internals kind=rule parent=sec.types.definitions keyword="SHALL NOT" binds=term.party.program
       subject=term.type-extension.optional raises=diag.CCS8461}
A program SHALL NOT access hidden fields or cases of an [abstract type][term.module-signature.abstract-type] inside an [optional type extension][term.type-extension.optional].
:::
