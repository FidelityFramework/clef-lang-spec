---
key: spine-0139
title: Spine 139: what the struct trait requires, and a struct record with mutable fields
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** a `struct` record with mutable fields stays flat in place and is copied by value on binding or passing; assigning a mutable field requires the `struct` itself to be in mutable storage (`CCS8020` otherwise). Asked first whether the mutable field could be a ref cell while the other fields are values ("could the mutable field be a ref cell while the other fields are values?") — which works semantically but breaks flat layout (`struct(layout = Explicit)`, `UartRegs`, zero-allocation MCU) — the project owner answered "1". The alternatives considered were forbidding mutable fields on `struct` records, and making the mutable field a shared ref cell. The other calls in this set are proposals in their wording.

The hundred-and-tenth set of the expression layer. Set 94 entered the `struct` trait ("a value of such a type is held in place, where it is used") and left two things open: what `struct` requires of a type definition (set 28 left a struct containing itself by value), and what happens to a `struct` record that has a `mutable` field (set 55 left this open: a normal record shares mutable fields on `let d = c`, whereas a `struct` is held in place).

```
type T : struct = ...
├─ allowed only on a record definition or a union definition            (set 28)
├─ may not contain itself by value                                      type Bad : struct = { Next: Bad } -> refused
│  └─ directly, mutually, or through a tuple or another struct type
└─ a struct record with a mutable field                                 type Counter : struct = { mutable Value: int }
   ├─ copied by value on binding/passing; assignable only in mutable storage             (decided)
   ├─ or mutable fields forbidden on struct records (use immutable struct + let mutable) (not chosen)
   └─ or mutable field held as a shared ref cell                                         (not chosen)
```

Where each entry comes from: `type-definitions.md`, "Type Traits", "Record Type Definitions" and "Struct Type Definitions"; sets 28, 40, 55, 56 and 94.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Which type definitions may carry the `struct` trait? | Only a record definition or a union definition | `rule.struct.records-and-unions-only` |
| May a `struct` type contain itself by value? | No (directly, mutually, or through tuples or other `struct` types) | `rule.struct.not-cyclic-by-value` |
| On a `struct` record with a `mutable` field, does `let d = c` copy or share? | Copies its fields into new storage; assigning a mutable field requires the `struct` itself to be in mutable storage (`CCS8020` otherwise, decided) | `rule.struct.copied-by-value`, `rule.struct.mutable-field-needs-mutable-owner` |

**In a program.**

| Written | Gives |
|---|---|
| `type Point : struct = { X: int; Y: int }` | accepted |
| `type Choice : struct = Left of int \| Right of string` | accepted |
| `type Alias : struct = int * int` | refused: `struct` is only on records and unions |
| `type Bad : struct = { Next: Bad }` | refused: contains itself by value |
| `type Tree : struct = Leaf \| Node of Tree * Tree` | refused: contains itself by value |
| `type A : struct = { B: B } and B : struct = { A: A }` | refused: mutual cycle by value |
| `type Ok : struct = { Children: List<Ok> }` | accepted: `List` is not a `struct` type |
| `type Counter : struct = { mutable Value: int }` then `let mutable c = { Value = 0 } in let mutable d = c in d.Value <- 5; c.Value` | `0`: `d` has its own in-place copy |
| `let c : Counter = { Value = 0 } in c.Value <- 5` | refused (`CCS8020`): `c` is not in mutable storage |
| `let mutable c : Counter = { Value = 0 } in c.Value <- 5; c.Value` | `5` |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| A non-struct record `type Counter = { mutable Value: int }` still shares mutable fields on `let d = c` | set 55, `rule.mutable-field.not-copied`: `rule.struct.copied-by-value` is an exception for `struct` only |
| Passing a `struct` record by value to a function gives the function its own copy, so assigning a field inside does not change the caller's variable | `rule.struct.copied-by-value` |
| For a `struct` record with no mutable field, copying and sharing cannot be told apart | immutable fields never change |
| `type Comparison : struct, requireQualifiedAccess = Less \| Equal \| More` (set 94) meets every rule here | it is a non-cyclic union |

**Five calls I made.**

1. **A `struct` record with mutable fields is copied by value, and field mutation requires mutable storage.** This was the question of the set, and it is decided so. A `struct` is held in place where it is used (set 94), so binding `let mutable d = c` copies its fields into `d`'s storage, and mutating `c.Value` on an immutable binding `let c = ...` would either mutate a throwaway copy or mutate immutable storage (`CCS8020`).
2. **Only records and unions carry `struct`.** Set 28 decided there is no `struct ... end` definition; enumerations are already integers/chars; type abbreviations define no new type.
3. **Self-containment by value is refused through tuples and other `struct` types as well.** A tuple `(A * int)` holds its elements in place; a `List<Ok>` or a non-struct record/union breaks the in-place cycle.
4. **Two diagnostics with names and no codes,** for `struct` on a non-record/non-union and for a `struct` type that contains itself by value. Mutating a field of an immutable `struct` reuses `CCS8020` (set 55).
5. **Forbidding `mutable` fields on `struct` records entirely is the cleanest alternative.** It avoids having two different `let d = c` rules (shared for records, copied for struct records) and keeps Set 55's rule universal without exception; in-place updates then use `let mutable p = ...` and `p <- { p with X = 5 }`.

**The alternatives.**
- **Forbid `mutable` fields on `struct` records:** keep Set 55's rule ("mutable fields are always shared; copy is explicit via `{ c }`") with zero exceptions. A `struct` record is always immutable; a mutable variable holding a struct is updated with `p <- { p with X = 5 }`.
- **Share mutable fields on `struct` records too:** keep `c.Value = 5` even for `struct` (which forces a struct with a mutable field to hold a shared cell rather than plain in-place fields).

**Left to later sets.**

- `struct(layout = ..., alignment = ..., pack = ...)` and `structOfArrays`, with the representation layer. *`structOfArrays` settled 2026-12-14 by set 154; `alignment = Natural | CacheLine | Page` and omission of `Packed` settled 2026-12-16 by set 232.*
- `noCopy` trait and `inref<'T>` / `byref<'T>` access kinds. *Settled 2026-12-14 by sets 142 and 145.*
- `volatile` field modifier on mutable fields of a `struct` (note: `type-definitions.md` line 340 writes `type UartRegs : struct(layout = Explicit) = { mutable volatile Status : int ... }`, which relies on mutable fields in a `struct`!).

**Found in the chapters, not resolved.**

- **The chapter writes mutable fields inside a `struct` record.** `type-definitions.md` line 340: `type UartRegs : struct(layout = Explicit) = { mutable volatile Status : int with offset(0); ... }`.
- **The chapter says `struct` makes a record a value type.** `type-definitions.md` line 667 says `struct` changes a record "from a reference type to a value type".
- **No code for a cyclic `struct` or `struct` on the wrong kind of type definition.**

:::add{key=diag.struct.wrong-kind kind=diagnostic parent=sec.types.definitions after=diag.CCS0041 code=CLEF3014}
# struct trait on a type definition that is not a record or union
The `struct` trait is written on a type definition that is neither a record definition nor a union definition.
:::

:::add{key=diag.struct.cyclic-by-value kind=diagnostic parent=sec.types.definitions after=diag.struct.wrong-kind code=CLEF3013}
# struct type contains itself by value
A type definition with the `struct` trait contains itself by value, directly or through tuples or other `struct` types.
:::

:::add{key=rule.struct.records-and-unions-only kind=rule parent=sec.types.definitions keyword="SHALL NOT" binds=term.party.program
       subject=term.type-trait.struct raises=diag.struct.wrong-kind}
A program SHALL NOT write the [struct trait][term.type-trait.struct] on a [type definition][term.type.definition] that is neither a [record definition][term.type.definition.record] nor a [union definition][term.type.definition.union].
:::

:::add{key=rule.struct.not-cyclic-by-value kind=rule parent=sec.types.definitions keyword="SHALL NOT" binds=term.party.program
       subject=term.type-trait.struct raises=diag.struct.cyclic-by-value}
A program SHALL NOT write a [type definition][term.type.definition] with the [struct trait][term.type-trait.struct] whose [fields][term.field] or [cases][term.type.definition.union.case] contain that type itself directly, or through [tuple types][term.type.static.tuple] or other types whose definitions have the struct trait.
:::

:::add{key=rule.struct.copied-by-value kind=rule parent=sec.expressions.mutable-storage keyword=SHALL binds=term.party.implementation
       subject=term.type-trait.struct outcome=term.mutable-storage.field}
Where a record whose [record definition][term.type.definition.record] has the [struct trait][term.type-trait.struct] is bound to a name, passed as an argument, captured by a function or made an element of a [value][term.value], the implementation SHALL make new [mutable storage][term.mutable-storage] for each of its [mutable fields][term.mutable-storage.field] holding the value that field held at that time.
:::

:::relate{from=rule.struct.copied-by-value kind=exception_to to=rule.mutable-field.not-copied}
:::

:::add{key=rule.struct.mutable-field-needs-mutable-owner kind=rule parent=sec.expressions.mutable-storage keyword="SHALL NOT" binds=term.party.program
       subject=term.type-trait.struct raises=diag.CCS8020}
A program SHALL NOT write an [assignment][term.expression.assignment] `e1.f <- e2` to a [mutable field][term.mutable-storage.field] of a record whose [record definition][term.type.definition.record] has the [struct trait][term.type-trait.struct], unless `e1` names [mutable storage][term.mutable-storage].
:::
