---
key: spine-0145
title: Spine 145: access kinds and passing types
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** narrowing between passing types (`View<'T>` to `ReadOnlyView<'T>`, `byref<'T>` to `inref<'T>`, etc.) must be written explicitly in source, with no implicit coercion. The project owner's words: "1". The alternative considered was implicit narrowing at call sites. The other calls in this set are proposals in their wording.

The hundred-and-sixteenth set of the expression layer. Sets 40, 55, 60 and 142 each left access kinds (`CCS8020` to `CCS8022`) and the reference/view passing types (`byref<'T>`, `inref<'T>`, `outref<'T>`, `ReadOnlyView<'T>`, `WriteOnlyView<'T>`). In `access-kinds.md`, access permissions form a 2-bit lattice (`Neither`, `ReadOnly`, `WriteOnly`, `ReadWrite`) where narrowing (`ReadWrite -> ReadOnly` or `WriteOnly`) is permitted, widening or switching is always refused (`CCS8022`), and `ReadOnly` propagates deeply through every projection. This set enters access kinds and settles whether narrowing at a call or binding boundary (e.g. `View<int>` to `ReadOnlyView<int>`, or `byref<Big>` to `inref<Big>`) must be written explicitly in source (`View.asReadOnly buf`), or may happen implicitly at a call site.

```
access kind                     2-bit permission lattice on storage, references and views
├─ Neither    (00)              neither reads nor writes (pure forwarding)
├─ ReadOnly   (01)              reads only; writing is CCS8020; propagates deeply through projections
├─ WriteOnly  (10)              writes only; reading is CCS8021
└─ ReadWrite  (11)              reads and writes

passing types (nominal, one type parameter)
├─ byref<'T> (ReadWrite)   inref<'T> (ReadOnly)   outref<'T> (WriteOnly)
└─ View<'T>  (ReadWrite)   ReadOnlyView<'T> (ReadOnly)   WriteOnlyView<'T> (WriteOnly)

permission handoff
├─ widening or switching (ReadOnly -> ReadWrite, WriteOnly -> ReadWrite, ReadOnly <-> WriteOnly) -> always CCS8022
└─ narrowing (ReadWrite -> ReadOnly or WriteOnly)
   ├─ explicit in source (View.asReadOnly buf, etc.; no implicit coercion, matches Set 27)       (decided)
   └─ or implicit narrowing at call sites (still an explicit narrowing node in the graph)        (not chosen)
```

Where each entry comes from: the decision; `access-kinds.md`, "The Access Lattice", "Explicit Permission Conversions for Binding and Forwarding" and "Access and Passing Types"; sets 27, 40, 55, 60 and 142.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What are the four access kinds? | `Neither` (00), `ReadOnly` (01), `WriteOnly` (10), `ReadWrite` (11) | `term.access-kind` and its four children |
| What happens on a write without `Write` permission, or a read without `Read` permission? | Refused: `CCS8020` for write, `CCS8021` for read | `rule.access-kind.write-permitted`, `rule.access-kind.read-permitted` |
| Does `ReadOnly` propagate through fields, indexing and slicing? | Yes: projected access is the intersection (`parent &&& child`) | `rule.access-kind.transitive-projection` |
| Which conversions are permitted? | Narrowing only (`ReadWrite -> ReadOnly`, `ReadWrite -> WriteOnly`); widening or switching is refused (`CCS8022`) | `rule.access-kind.narrowing-only` |
| Which passing types does Clef supply? | `byref<'T>`, `inref<'T>`, `outref<'T>`, `ReadOnlyView<'T>`, `WriteOnlyView<'T>` (beside `View<'T>` from set 60) | `rule.access-kind.passing-types` |
| Must narrowing (`View<'T>` to `ReadOnlyView<'T>`, `byref<'T>` to `inref<'T>`) be written explicitly in source? | Yes: no implicit coercion between nominal passing types (decided) | `rule.access-kind.explicit-narrowing` |

**In a program.**

| Written | Gives |
|---|---|
| `let norm (p: inref<Big>) = p.A + p.B` | accepted: reads `Big` by reference without copying (set 142) |
| `let bad (p: inref<Counter>) = p.Value <- 5` | refused, `CCS8020`: writing through `inref` (`ReadOnly`) |
| `let bad2 (dst: outref<int>) = dst <- dst + 1` | refused, `CCS8021`: reading `dst` (`WriteOnly`) |
| `let ro = View.asReadOnly buf` (where `buf: View<int>`) | `ReadOnlyView<int>`: explicit narrowing `ReadWrite -> ReadOnly` |
| `let rw : View<int> = ro` (where `ro: ReadOnlyView<int>`) | refused, `CCS8022`: widening `ReadOnly -> ReadWrite` is forbidden |
| `let bad3 (c: inref<Holder>) = c.Items.[0] <- 5` | refused, `CCS8020`: deep `ReadOnly` projection blocks nested writes |
| `summarize buf` (where `summarize : ReadOnlyView<int> -> int` and `buf : View<int>`) | refused: write `summarize (View.asReadOnly buf)` |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Every narrowing is auditable in source, and Clef keeps zero implicit subtyping (set 27) | `rule.access-kind.explicit-narrowing` |
| A `noCopy` struct (set 142) can be passed to `norm (p: inref<Big>)` without copying | `rule.access-kind.passing-types` |
| Forwarding a `WriteOnly` value without reading or writing it uses `Neither` (00) and triggers no load | `term.access-kind.neither` and `rule.access-kind.read-permitted` |
| Deep `ReadOnly` projection prevents smuggling a mutable field or writable view out of a `ReadOnly` container | `rule.access-kind.transitive-projection` and `rule.access-kind.narrowing-only` |

**Five calls I made.**

1. **Narrowing between passing types is explicit in source (`View.asReadOnly buf`).** This was the question of the set, and it is decided so. It matches both `access-kinds.md` line 111 ("rather than silent implicit coercions") and line 117 (`let ro = View.asReadOnly buf`), and preserves Set 27 ("Clef has no subtyping").
2. **The 2-bit lattice, non-widening (`CCS8022`), `CCS8020`/`CCS8021`, and deep `ReadOnly` projection follow `access-kinds.md` verbatim.** These are normative invariants backed by `AccessLattice.v`.
3. **Enter `byref<'T>`, `inref<'T>`, `outref<'T>`, `ReadOnlyView<'T>`, `WriteOnlyView<'T>` together.** Set 60 left `ReadOnlyView` and `WriteOnlyView` for this set, and Set 142 (`noCopy`) directly needs `inref<'T>` / `byref<'T>`.
4. **Reuse `CCS8020` (from set 55) and add `CCS8021` and `CCS8022`** from `access-kinds.md`.
5. **`JsRef<'T>` / `ReadOnlyJsRef<'T>` and `View.disjoint` are left out** — they belong with FFI/JSIR boundaries and representation/SoA.

**The alternative, not chosen.** Allow implicit narrowing at function call sites (passing `View<int>` where `ReadOnlyView<int>` is expected, or `byref<T>` where `inref<T>` is expected, still recorded as an explicit narrowing node in the PHG), while continuing to refuse every widening or switch with `CCS8022`.

**Left to later sets.**

- Taking a `byref`/`inref`/`outref` to a local variable (`&x` or passing a `let mutable` variable) and aliasing exclusion on overlapping borrows. *Settled 2026-12-14 by set 168 (explicit `&` everywhere, including `inref<'T>`).*
- Exact names of the narrowing helpers (`View.asReadOnly`, `View.asWriteOnly`, `Ref.asInref`, `Ref.asOutref`).
- `JsRef<'T>` / `ReadOnlyJsRef<'T>`, `View.disjoint`, and `structOfArrays` tiers. *`View.disjoint` and `structOfArrays` taken up by set 154; `JsRef<'T>` and `ReadOnlyJsRef<'T>` taken up by set 180.*

**Found in the chapters, not resolved.**

- **The chapter aligns with Option 1.** `access-kinds.md` line 111 says narrowing handoffs "appear as explicit graph nodes rather than silent implicit coercions", and line 117 writes `let ro = View.asReadOnly buf`.
- **Line 88 of `access-kinds.md` has an inconsistency in its example:** it writes `let writePulse (output: byref<int>)` under the `WriteOnly` heading and comments `ERROR CCS8021: RHS reads a WriteOnly location` even though the table on line 127 says `byref<'T>` is `ReadWrite` and `outref<'T>` is `WriteOnly`.

:::add{key=term.access-kind kind=term parent=sec.expressions.mutable-storage after=term.mutable-storage forms="access kind,access kinds"}
# access kind
A compile-time read/write permission on storage, a reference, or a [view][term.view], drawn from the four-element lattice `Neither`, `ReadOnly`, `WriteOnly` and `ReadWrite`.
:::

:::add{key=term.access-kind.neither kind=term parent=term.access-kind forms="Neither"}
# Neither
The [access kind][term.access-kind] (`00`) that permits neither reading nor writing, used for pure pass-through forwarding.
:::

:::add{key=term.access-kind.read-only kind=term parent=term.access-kind after=term.access-kind.neither forms="ReadOnly"}
# ReadOnly
The [access kind][term.access-kind] (`01`) that permits reading and forbids writing.
:::

:::add{key=term.access-kind.write-only kind=term parent=term.access-kind after=term.access-kind.read-only forms="WriteOnly"}
# WriteOnly
The [access kind][term.access-kind] (`10`) that permits writing and forbids reading.
:::

:::add{key=term.access-kind.read-write kind=term parent=term.access-kind after=term.access-kind.write-only forms="ReadWrite"}
# ReadWrite
The [access kind][term.access-kind] (`11`) that permits both reading and writing.
:::

:::add{key=diag.CCS8021 kind=diagnostic parent=sec.expressions.mutable-storage after=diag.CCS8020 code=CLEF4030}
# CCS8021
A read is performed on storage, a reference, or a view whose access kind does not permit reading.
:::

:::add{key=diag.CCS8022 kind=diagnostic parent=sec.expressions.mutable-storage after=diag.CCS8021 code=CLEF4031}
# CCS8022
A permission conversion attempts to widen an access kind or switch between `ReadOnly` and `WriteOnly`.
:::

:::add{key=rule.access-kind.write-permitted kind=rule parent=sec.expressions.mutable-storage keyword="SHALL NOT" binds=term.party.program
       subject=term.access-kind raises=diag.CCS8020}
A program SHALL NOT write through storage, a reference, or a [view][term.view] whose [access kind][term.access-kind] is [ReadOnly][term.access-kind.read-only] or [Neither][term.access-kind.neither].
:::

:::add{key=rule.access-kind.read-permitted kind=rule parent=sec.expressions.mutable-storage keyword="SHALL NOT" binds=term.party.program
       subject=term.access-kind raises=diag.CCS8021}
A program SHALL NOT read through storage, a reference, or a [view][term.view] whose [access kind][term.access-kind] is [WriteOnly][term.access-kind.write-only] or [Neither][term.access-kind.neither].
:::

:::add{key=rule.access-kind.transitive-projection kind=rule parent=sec.expressions.mutable-storage keyword=SHALL binds=term.party.implementation
       subject=term.access-kind outcome=term.access-kind}
Where a [field access][term.expression.field-access], indexing, or slicing projects through a container, reference, or [view][term.view], the implementation SHALL give the projection the [access kind][term.access-kind] that permits only the operations permitted by both the parent and the projected member, so [ReadOnly][term.access-kind.read-only] propagates deeply and blocks nested writes.
:::

:::add{key=rule.access-kind.narrowing-only kind=rule parent=sec.expressions.mutable-storage keyword="SHALL NOT" binds=term.party.program
       subject=term.access-kind raises=diag.CCS8022}
A program SHALL NOT convert an [access kind][term.access-kind] from [ReadOnly][term.access-kind.read-only] to [ReadWrite][term.access-kind.read-write], from [WriteOnly][term.access-kind.write-only] to ReadWrite, or between ReadOnly and WriteOnly: only narrowing from ReadWrite to ReadOnly or WriteOnly is permitted.
:::

:::add{key=rule.access-kind.passing-types kind=rule parent=sec.expressions.mutable-storage keyword=SHALL binds=term.party.implementation
       subject=term.access-kind outcome=term.type.definition}
The implementation SHALL supply the one-parameter [type definitions][term.type.definition] `byref<'T>` ([ReadWrite][term.access-kind.read-write]), `inref<'T>` ([ReadOnly][term.access-kind.read-only]), `outref<'T>` ([WriteOnly][term.access-kind.write-only]), `ReadOnlyView<'T>` (ReadOnly), and `WriteOnlyView<'T>` (WriteOnly), beside `View<'T>` (ReadWrite).
:::

:::add{key=rule.access-kind.explicit-narrowing kind=rule parent=sec.expressions.mutable-storage keyword="SHALL NOT" binds=term.party.implementation
       subject=term.access-kind}
The implementation SHALL NOT implicitly coerce a `View<'T>` or `byref<'T>` to a narrower passing type (`ReadOnlyView<'T>`, `WriteOnlyView<'T>`, `inref<'T>`, `outref<'T>`): narrowing between passing types requires an explicit conversion written by the program.
:::
