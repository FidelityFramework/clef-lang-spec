---
key: spine-0155
title: Spine 155: field modifiers (volatile and offset, no defaultValue)
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** Clef keeps `mutable volatile` and `with offset(n)` as field modifiers, and drops `defaultValue` under Invariant 8 (every record literal names every field explicitly). The project owner's words: "Why do we need defaultValue? I dont like it", and after revising to drop `defaultValue`: "1". The set was drafted with `defaultValue` and rewritten the same day to remove its term, rules, and diagnostic; sets 40 and 55 are updated. The other calls in this set are proposals in their wording.

The hundred-and-twenty-sixth set of the expression layer. Sets 40, 55, and 139 left "Device registers, where a read is an effect" and "The field modifiers `volatile`, `offset(n)` and `defaultValue`". In `type-definitions.md` (lines 328–344), Clef replaces bracketed CLR field attributes (`[<VolatileField>]`, `[<FieldOffset>]`) with prefix `volatile` on mutable fields and trailing `with offset(n)` inside `{ ... }`. `volatile` makes every read and write an observable effect (never elided, hoisted, or used in contracts); `offset(n)` fixes byte offset in `struct(layout = Explicit)`. By decision, `defaultValue` is not in Clef.

```
field modifier (on a record field)
├─ mutable volatile F : T        contextual keyword after mutable; read and write are both effects
├─ F : T with offset(n)          non-negative integer byte offset; requires struct(layout = Explicit)
└─ defaultValue                  not in Clef (decided: Invariant 8; every record literal names every field)
```

Where each entry comes from: the decision; `type-definitions.md`, "Field Modifiers" (lines 328–344); `access-kinds.md` §"Device Register Permissions"; sets 31, 40, 51, 55, 63, and 139.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What does `mutable volatile F : T` mean? | A mutable field whose reads and writes are volatile memory accesses: every read is an effect (never deduplicated, hoisted, or elided, and never pure) | `term.field-modifier.volatile`, `rule.volatile.requires-mutable`, `rule.volatile.read-is-effect` |
| Is `volatile` a word keyword? | No: it is contextual after `mutable` | `term.field-modifier.volatile` |
| What does `with offset(n)` require? | A non-negative integer constant `n`, on a field of a record with `struct(layout = Explicit)` | `term.field-modifier.offset`, `rule.field-offset.explicit-struct` |
| Does Clef have `with defaultValue`? | No (decided; no entry under Invariant 8) | none |

**In a program.**

```clef
type UartRegs : struct(layout = Explicit) = {
    mutable volatile Status : int with offset(0)
    Control                 : int with offset(4)
}
```

| Written | Gives |
|---|---|
| `let a = regs.Status in let b = regs.Status in a + b` | reads `Status` twice: volatile reads are effects and cannot be coalesced |
| `require (regs.Status = 0)` | refused (`CCS8480`): reading a `volatile` field has an effect (set 31) |
| `type Bad = { volatile Status : int }` | refused: `volatile` requires `mutable` |
| `type Bad2 = { X : int with offset(0) }` | refused: `offset` requires `struct(layout = Explicit)` |
| `type Bad3 : struct(layout = Explicit) = { X : int with offset(-4) }` | refused: offset must be non-negative |
| `{ Status = 0 }` (for `UartRegs`) | refused (set 51): `Control` is missing; every field must be given explicitly |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| A `let x = regs.Status` binding evaluates `regs.Status` where written (never deferred or dropped) | `rule.volatile.read-is-effect` and set 64 (an expression with an effect is evaluated where written) |
| A premise from one read of `regs.Status` never carries to a second read of `regs.Status`, even with no assignment in between | `rule.volatile.read-is-effect`: an external device may change the register between reads |
| `volatile` remains an ordinary identifier everywhere except directly after `mutable` | `term.field-modifier.volatile` (matches set 16 contextual keywords) |
| Every record literal must still name every field explicitly | set 51, `rule.record-expression.fields` |

**Four calls I made.**

1. **Drop `defaultValue` under Invariant 8 and keep only `volatile` and `offset(n)`.** Decided directly by the project owner. Every record literal names every field explicitly (set 51), matching Clef's no-null, explicit-initialization discipline.
2. **Reading a `volatile` field is an effect.** Directly resolves set 40 line 63 ("Device registers, where a read is an effect") and `access-kinds.md` line 170 ("Reads may be side-effecting (clearing status flags or popping FIFOs) and SHALL NOT be deduplicated, hoisted, or elided").
3. **`volatile` requires `mutable`.** Matches `type-definitions.md` line 332 ("`volatile` is contextual after `mutable`"). Read-only hardware registers combine `mutable volatile` with `inref` / `ReadOnly` access kind (set 145) to block software writes while preserving volatile reads.
4. **Two diagnostics with names and no codes,** for `volatile` without `mutable` and invalid `offset(n)`.

**The alternatives, not chosen.**
- **Keep `with defaultValue` to allow omitting a field in a record literal (zero-initialized).**
- **Keep `with defaultValue` only to check `ZeroInhabited('T)` without allowing field omission.**

**Changed in earlier sets.**

- Set 40: "Device registers, where a read is an effect" marked settled by set 155.
- Set 55: "The field modifiers `volatile`, `offset(n)` and `defaultValue`" marked settled by set 155 (`volatile` and `offset(n)` entered; `defaultValue` dropped).

**Left to later sets.**

- `struct(layout = Sequential | Explicit | BitPacked, alignment = ..., pack = ...)` trait arguments (`CCS8531`–`CCS8535`), with representation.
- Overlapping `offset(n)` fields in `struct(layout = Explicit)`.

**Found in the chapters, not resolved.**

- **`type-definitions.md` lines 333–343 include `with defaultValue` alongside `offset(n)`.** By the decision, `defaultValue` is dropped from Clef.
- **Line 333 of `type-definitions.md` still mentions "`struct ... end`"** alongside `{ ... }`; set 28 decided Clef has no `struct ... end` definition.

:::add{key=term.field-modifier kind=term parent=sec.types.definitions after=term.type-trait forms="field modifier,field modifiers"}
# field modifier
A modifier attached to a [field][term.field] of a [record definition][term.type.definition.record]: prefix `volatile` or trailing `with offset(n)`.
:::

:::add{key=term.field-modifier.volatile kind=term parent=term.field-modifier forms="volatile modifier"}
# volatile modifier
The [field modifier][term.field-modifier] `volatile`, written as a contextual keyword directly after `mutable` on a [mutable field][term.mutable-storage.field] whose reads and writes are volatile memory transactions.
:::

:::add{key=term.field-modifier.offset kind=term parent=term.field-modifier after=term.field-modifier.volatile forms="offset modifier"}
# offset modifier
The [field modifier][term.field-modifier] `offset(n)`, fixing the byte offset `n` of a [field][term.field] from the start of a `struct(layout = Explicit)` record.
:::

:::add{key=diag.field-modifier.volatile-requires-mutable kind=diagnostic parent=sec.types.definitions after=diag.struct.cyclic-by-value code=CLEF3020}
# volatile modifier without mutable
The `volatile` modifier is written on a field that is not `mutable`.
:::

:::add{key=diag.field-modifier.invalid-offset kind=diagnostic parent=sec.types.definitions after=diag.field-modifier.volatile-requires-mutable code=CLEF3019}
# invalid field offset modifier
An `offset(n)` field modifier is written outside a `struct(layout = Explicit)` record or with a negative or non-constant offset.
:::

:::add{key=rule.volatile.requires-mutable kind=rule parent=sec.types.definitions keyword="SHALL NOT" binds=term.party.program
       subject=term.field-modifier.volatile raises=diag.field-modifier.volatile-requires-mutable}
A program SHALL NOT write the [volatile modifier][term.field-modifier.volatile] on a [field][term.field] that is not a [mutable field][term.mutable-storage.field].
:::

:::add{key=rule.volatile.read-is-effect kind=rule parent=sec.expressions.mutable-storage keyword=SHALL binds=term.party.implementation
       subject=term.field-modifier.volatile outcome=term.effect}
The implementation SHALL treat every [read][term.read] of a [field][term.field] carrying the [volatile modifier][term.field-modifier.volatile] as having an [effect][term.effect], executing each read in order without deduplicating, hoisting, or eliding it.
:::

:::add{key=rule.field-offset.explicit-struct kind=rule parent=sec.types.definitions keyword="SHALL NOT" binds=term.party.program
       subject=term.field-modifier.offset raises=diag.field-modifier.invalid-offset}
A program SHALL NOT write the [offset modifier][term.field-modifier.offset] `offset(n)` unless the enclosing [record definition][term.type.definition.record] has `struct(layout = Explicit)` and `n` is a non-negative integer constant.
:::
