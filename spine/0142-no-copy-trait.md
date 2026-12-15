---
key: spine-0142
title: Spine 142: the noCopy trait
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** `noCopy` refuses implicit copies of a `struct` value (binding, passing by value, capturing, or placing as an element), while explicit `{ b }` and `{ b with ... }` remain allowed. The project owner's words: "1". The alternative considered was refusing explicit `{ b }` and `{ b with ... }` as well. The other calls in this set are proposals in their wording.

The hundred-and-thirteenth set of the expression layer. Set 139 decided that a `struct` value is held flat in place and copied by value on binding or passing. For large `struct` values (or `struct` records holding mutable state), silent copying on binding or passing can be a costly mistake. Set 56 and Set 74 left the `noCopy` trait: `type Big : struct, noCopy = { ... }`. This set enters `noCopy`, refusing implicit copies while keeping explicit `{ c }` and `{ c with ... }` allowed.

```
type Big : struct, noCopy = { A: int; B: int }
├─ requires the struct trait (non-struct records are already shared, not copied by value)
├─ implicit copy (binding a copy let d = b, passing by value f b, placing in a tuple/record)  -> refused
└─ explicit copy ({ b } and { b with A = 9 })
   ├─ allowed: noCopy stops accidental implicit copies; { b } is an explicit request          (decided)
   └─ or refused too: a noCopy type can never be duplicated at all                            (not chosen)
```

Where each entry comes from: `type-definitions.md`, "Type Traits"; `access-kinds.md`, "Access and Passing Types"; sets 51, 56, 74 and 139.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is the `noCopy` trait? | A type trait on a `struct` type whose values are not implicitly copied | `term.type-trait.no-copy` |
| Which type definitions may carry `noCopy`? | Only those that also have the `struct` trait | `rule.no-copy.requires-struct` |
| May a `noCopy` value be implicitly copied (bound to a second name, passed by value, captured, or placed as an element)? | No, refused | `rule.no-copy.no-implicit-copy` |
| May a program still write an explicit `{ c }` or `{ c with A = 1 }` on a `noCopy` record? | Yes, allowed (decided) | `rule.no-copy.explicit-copy-allowed` |

**In a program.** The definition is `type Big : struct, noCopy = { A: int; B: int }`.

| Written | Gives |
|---|---|
| `let b : Big = { A = 1; B = 2 }` | accepted: making a `Big` directly in its own binding makes no copy |
| `let d = b` | refused: implicitly copies `b` |
| `let f (x: Big) = x.A` then `f b` | refused: passing `b` by value implicitly copies `b` (pass by reference with `inref<Big>` instead) |
| `b.A` | `1`: reading a field of `b` does not copy `b` |
| `let c = { b }` | accepted: explicit copy expression (set 56) |
| `let c2 = { b with A = 9 }` | accepted: explicit copy-and-update expression (set 51) |
| `type Bad : noCopy = { X: int }` | refused: `Bad` does not have the `struct` trait |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `noCopy` prevents silent copies of large structs while still letting a program duplicate one when it explicitly writes `{ b }` or `{ b with ... }` | `rule.no-copy.no-implicit-copy` and `rule.no-copy.explicit-copy-allowed` |
| A `noCopy` struct is passed to functions via `inref<'T>` or `byref<'T>` (not by value) | `access-kinds.md` line 128; those types come with the access-kinds set |
| Returning a freshly constructed `{ A = 1; B = 2 }` makes the value in place and is not copying an existing `Big` | `rule.no-copy.no-implicit-copy` forbids copying an existing value |

**Four calls I made.**

1. **Refuse implicit copies only; allow explicit `{ c }` and `{ c with ... }`.** This was the question of the set, and it is decided so. In Clef, `{ c }` (set 56) was specifically introduced so copying is *explicit*. Letting `{ c }` work on a `noCopy` record matches that design (like Rust's `!Copy` + explicit `.clone()`), whereas forbidding `{ c }` turns `noCopy` into a strict non-duplicable/linear type.
2. **`noCopy` requires the `struct` trait.** Matches `type-definitions.md` line 300 ("Applies To: Struct types"). Non-struct records already share rather than copy on `let d = c` (set 55). (Once `structOfArrays` is entered, it can be added alongside `struct`, as in `type-definitions.md` line 314.)
3. **Reading a field (`b.A`) does not copy `b`.** Only binding/passing/capturing/placing `b` itself by value counts as copying `b`.
4. **Two diagnostics with names and no codes,** for `noCopy` without `struct` and for implicitly copying a `noCopy` value.

**The alternative.** Refuse **all** copies of a `noCopy` type — including explicit `{ c }` and `{ c with A = 1 }`. A `noCopy` struct can then never be duplicated at all (useful for hardware register blocks like `UartRegs` or unique resources, at the cost of not being able to clone a large data struct with `{ c }`).

**Left to later sets.**

- `inref<'T>`, `byref<'T>`, and `outref<'T>`, with access kinds. *Settled 2026-12-14 by set 145.*
- `structOfArrays` with `noCopy` (`type DocEntrySoA : structOfArrays(...), noCopy = ...`). *Settled 2026-12-14 by set 154 (`structOfArrays` implies `struct`).*
- Passing a freshly constructed `{ A = 1; B = 2 }` (rvalue) directly to a parameter, and moving ownership vs copying.

**Found in the chapters, not resolved.**

- **The chapter describes `noCopy` as passing by `inref<'T>` rather than copying.** `type-definitions.md` line 300: "`noCopy` | Struct types | Values are passed by reference (`inref<'T>`) rather than copied (replaces `[<NoCopy>]`)." `access-kinds.md` line 128: "`inref<'T>` — pass large `noCopy` structs without copying." Neither chapter states whether `{ c }` or `{ c with ... }` is allowed on a `noCopy` struct.
- **No diagnostic code is assigned for copying a `noCopy` value** in `error-handling.md`.

:::add{key=term.type-trait.no-copy kind=term parent=term.type-trait after=term.type-trait.struct forms="noCopy trait"}
# noCopy trait
The [type trait][term.type-trait] `noCopy`, written on a [type definition][term.type.definition] with the [struct trait][term.type-trait.struct]: `type T : struct, noCopy = …`. A [value][term.value] of such a type is not implicitly copied.
:::

:::add{key=diag.no-copy.requires-struct kind=diagnostic parent=sec.types.definitions after=diag.struct.cyclic-by-value code=CLEF3015}
# noCopy trait without struct
The `noCopy` trait is written on a type definition that does not have the `struct` trait.
:::

:::add{key=diag.no-copy.implicit-copy kind=diagnostic parent=sec.expressions.records after=diag.record.no-such-field code=CLEF4049}
# implicit copy of a noCopy value
A value of a type with the `noCopy` trait is implicitly copied by binding, passing, capturing, or placing it as an element.
:::

:::add{key=rule.no-copy.requires-struct kind=rule parent=sec.types.definitions keyword="SHALL NOT" binds=term.party.program
       subject=term.type-trait.no-copy raises=diag.no-copy.requires-struct}
A program SHALL NOT write the [noCopy trait][term.type-trait.no-copy] on a [type definition][term.type.definition] that does not also have the [struct trait][term.type-trait.struct].
:::

:::add{key=rule.no-copy.no-implicit-copy kind=rule parent=sec.expressions.records keyword="SHALL NOT" binds=term.party.program
       subject=term.type-trait.no-copy raises=diag.no-copy.implicit-copy}
A program SHALL NOT copy a [value][term.value] whose [static type][term.type.static] is made of a [type definition][term.type.definition] with the [noCopy trait][term.type-trait.no-copy] implicitly, by binding an existing name to another name, passing it by value as an argument, capturing it by value in a function, or making it an element of another value.
:::

:::add{key=rule.no-copy.explicit-copy-allowed kind=rule parent=sec.expressions.records keyword=MAY binds=term.party.program
       subject=term.type-trait.no-copy}
A program MAY write an explicit [copy expression][term.expression.record.copy] `{ e }` or [copy-and-update expression][term.expression.record.copy-and-update] `{ e with … }` on a record whose [record definition][term.type.definition.record] has the [noCopy trait][term.type-trait.no-copy].
:::

:::relate{from=rule.no-copy.explicit-copy-allowed kind=exception_to to=rule.no-copy.no-implicit-copy}
:::
