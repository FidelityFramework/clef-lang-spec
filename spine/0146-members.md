---
key: spine-0146
title: Spine 146: members on a type definition
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** every member on one type has a distinct name (no overloading; operators can use static dispatch). The project owner's words: "1 (operators can use static dispatch)". The alternatives considered were overloading on static operator members only and general member overloading. The other calls in this set are proposals in their wording.

The hundred-and-seventeenth set of the expression layer. Sets 27, 28, 44, 75, 123 and 144 each left **members** (needed for custom operators `+`, `customEquality`, `customComparison`, member constraints `^a`, and `Dispose`). Because Clef has no classes (set 28), members belong to record definitions, union definitions, and enumerations, in two forms: **instance members** (`member this.Name ...`) and **static members** (`static member Name ...`). This set enters members and settles whether Clef allows **overloading** two members with the same name on one type (as F# does for CLR interop), or requires distinct member names on a type to preserve order-independent Hindley-Milner type inference (set 115).

```
member                           a function or computed value attached to a type definition
├─ instance member               member this.Length = ...       called as v.Length or v.Scale x
├─ static member                 static member Zero = ...       called as Vec2.Zero or via static witness
└─ two members with the same name on one type
   ├─ refused: every member on one type has a distinct name (preserves order-independent inference)   (decided)
   ├─ or allowed for operators only (e.g. Vec2 * float and float * Vec2 both named (*))               (not chosen)
   └─ or general overloading by parameter count and types (as in F#)                                  (not chosen)
```

Where each entry comes from: the decision; `type-definitions.md`, "Members in Record Types", "Members in Union Types" and "Members"; sets 27, 28, 51, 115 and 123.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is a member? | A function or computed value attached to a record, union, or enumeration definition (instance or static) | `term.member`, `term.member.instance`, `term.member.static` |
| How is an instance member called? | On a value of its type, `v.Name` (or `v.Name args`), with `this` bound to `v` | `rule.member.instance.call` |
| How is a static member called? | On its type name, `T.Name` (or `T.Name args`) | `rule.member.static.call` |
| May a member share a name with a field or case of the same type? | No | `rule.member.no-field-or-case-clash` |
| May one type define two members with the same name (overloading)? | No: every member on one type has a distinct name (decided) | `rule.member.names-differ` |

**In a program.**

```clef
type Vec2 : struct =
    { X: float; Y: float }
    member this.LengthSq = this.X * this.X + this.Y * this.Y
    member this.Scale (s: float) = { X = this.X * s; Y = this.Y * s }
    static member Zero = { X = 0.0; Y = 0.0 }
```

| Written | Gives |
|---|---|
| `Vec2.Zero` | `{ X = 0.0; Y = 0.0 }` |
| `let v = { X = 3.0; Y = 4.0 } in v.LengthSq` | `25.0` |
| `v.Scale 2.0` | `{ X = 6.0; Y = 8.0 }` |
| `type T = { X: int } with member this.X = 1` | refused: member `X` clashes with field `X` |
| `type T = { X: int } with member this.F (a: int) = a; member this.F (a: float) = a` | refused: two members named `F` on `T` |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `v.Scale x` always resolves to one member without needing `x`'s type to be known first | `rule.member.names-differ`: no overload resolution, keeping Set 115's order-independent inference intact |
| An instance member without parameters (`member this.LengthSq = ...`) is evaluated on each access, not stored in the record | `rule.member.instance.call` |
| A type abbreviation cannot declare its own members | set 28: a type abbreviation makes no new type |

**Five calls I made.**

1. **No member overloading on one type.** This was the question of the set, and it is decided so. General method overloading exists in F# mainly for .NET CLR compatibility, and it forces left-to-right type resolution at call sites (clashing with Set 115). Operators can use static dispatch (`match 'T with` / closed-set constraints) rather than member overloading.
2. **Two kinds under `term.member`: instance and static.** Property getters (`member this.LengthSq = ...`) are just zero-parameter members; mutable properties (`with get/set`) and indexed properties (`Item`) are left out unless needed.
3. **Members may not clash with fields or cases of the same type.** Prevents ambiguity between `v.X` (field access) and `v.X` (member call), or `T.C` (union case) and `T.C` (static member).
4. **No `static let` hidden mutable state inside a type definition.** Clef has no classes; module-level definitions already hold module state.
5. **Two diagnostics with names and no codes,** for duplicate member names on one type and for a member clashing with a field or case name.

**The alternatives, not chosen.**
- **Allow overloading on static operator members only** (such as `static member (*) (v: Vec2, s: float)` and `static member (*) (s: float, v: Vec2)`), while keeping ordinary named members unique per type.
- **Allow general member overloading by parameter count and types** (as in F#), accepting that overloaded calls require enough type information at the call site to pick a single overload.

**Left to later sets.**

- Type extensions (`type T with member ...`) and their visibility across modules. *Settled 2026-12-14 by set 169 (both intrinsic and optional `open`-scoped extensions).*
- Custom operators (`static member (+)`, prefix operators) on user types. *Settled 2026-12-14 by set 151.*
- `customEquality` and `customComparison` traits and their member signatures. *Settled 2026-12-14 by set 152.*
- The written form of a member constraint and `^a` (sets 27 and 123). *Settled 2026-12-14 by set 153 (written on `'a`; no `^a`).*
- Generic parameters on an individual member (`static member Id<'T> (x: 'T) = x`). *Settled 2026-12-15 by set 218 (allowed under sets 120 and 135; member arguments are positional only).*

**Found in the chapters, not resolved.**

- **The chapter's "Members" section is largely inherited F# class syntax.** `type-definitions.md` lines 878–930 uses `type MyClass()`, `static let mutable`, `[| ... |]`, and `with get/set` mutable static indexers — none of which exist in Clef's classless model (set 28).
- **Clef's own chapters rely on simple instance and static members** on records and unions (e.g. `Dispose : unit -> unit` in `expressions.md` line 2354, `static member (+)` in `types-and-type-constraints.md` line 336).

:::add{key=term.member kind=term parent=sec.types.definitions after=term.type-trait forms="member,members"}
# member
A function or computed value defined as part of a [record definition][term.type.definition.record], [union definition][term.type.definition.union], or [enumeration][term.type.definition.enumeration].
:::

:::add{key=term.member.instance kind=term parent=term.member forms="instance member,instance members"}
# instance member
A [member][term.member] written `member this.Name ...` that operates on a value of its type, called as `v.Name`.
:::

:::add{key=term.member.static kind=term parent=term.member after=term.member.instance forms="static member,static members"}
# static member
A [member][term.member] written `static member Name ...` associated with its type rather than a particular value, called as `T.Name`.
:::

:::add{key=diag.member.duplicate-name kind=diagnostic parent=sec.types.definitions after=diag.no-copy.requires-struct code=CLEF3017}
# duplicate member name
One type definition declares two members with the same name.
:::

:::add{key=diag.member.clashes-with-field-or-case kind=diagnostic parent=sec.types.definitions after=diag.member.duplicate-name code=CLEF3016}
# member name clashes with field or case
A member has the same name as a field or case of its type definition.
:::

:::add{key=rule.member.instance.call kind=rule parent=sec.types.definitions keyword=SHALL binds=term.party.implementation
       subject=term.member.instance}
Where an [instance member][term.member.instance] `member this.Name p1 ... pn = e` is called on a value `v` as `v.Name a1 ... an` (or `v.Name` where there are no parameters), the implementation SHALL evaluate `e` with `this` bound to `v` and each parameter bound to its argument.
:::

:::add{key=rule.member.static.call kind=rule parent=sec.types.definitions keyword=SHALL binds=term.party.implementation
       subject=term.member.static}
Where a [static member][term.member.static] `static member Name p1 ... pn = e` of a [type definition][term.type.definition] `T` is called as `T.Name a1 ... an` (or `T.Name` where there are no parameters), the implementation SHALL evaluate `e` with each parameter bound to its argument.
:::

:::add{key=rule.member.no-field-or-case-clash kind=rule parent=sec.types.definitions keyword="SHALL NOT" binds=term.party.program
       subject=term.member raises=diag.member.clashes-with-field-or-case}
A program SHALL NOT define a [member][term.member] on a [type definition][term.type.definition] with the same name as a [field][term.field] or [case][term.type.definition.union.case] of that type definition.
:::

:::add{key=rule.member.names-differ kind=rule parent=sec.types.definitions keyword="SHALL NOT" binds=term.party.program
       subject=term.member raises=diag.member.duplicate-name}
A program SHALL NOT define two [members][term.member] with the same name on one [type definition][term.type.definition].
:::
