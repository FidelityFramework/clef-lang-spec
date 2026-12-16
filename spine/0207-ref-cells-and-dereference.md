---
key: spine-0207
title: Spine 207: ref cells, := assignment, and ! dereference
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-15:** Clef supplies `ref<'T>` (`{ mutable contents: 'T }`), `ref x`, `r := v`, `r.contents`, AND the built-in prefix dereference operator `(!) : ref<'T> -> 'T` (`!r` reads `r.contents`, reserving bare single `!` as a language operator while multi-character `!OP` such as `!!` and `!?` remain user-definable under set 158). The project owner's words: "1". The alternative considered was reading ref cells solely via `r.contents` without built-in `!r`. Set 158 is updated the same day. The other calls in this set are proposals in their wording.

A direct follow-up to decided set 197 (which retained `':='` in `gram.symbolic-keyword` of set 16 specifically for ML-style `ref` cell assignment, matching `native-type-universe.md` §7.1). `native-type-universe.md` §7.1 specifies Clef's **`ref<'T>`** cell as a single-field mutable record (`{ mutable contents: 'T }`) allocated deterministically in the stack, an arena, or mutable program-lifetime storage (never a silent GC heap allocation on heap-free targets — a dynamic lifetime escape is a compile-time lifetime error per set 167). Because `ref<'T>` is an ordinary single-field mutable record:
- `ref x` constructs a cell `{ contents = x }`, eagerly evaluating `x` when the cell is constructed (just like `let mutable`, set 40).
- `r := v` mutates the cell (`r.contents <- v`), returning `unit`, obeying `AccessLattice` (refused with `CCS8020` through a `ReadOnly` reference, set 145) and recording an effect (set 31).

That leaves one crisp syntax interaction with decided set 158 (`0158-prefix-operator-definition.md`, which allowed user-defined prefix operators beginning with `!` other than `!=`, assuming at the time that Clef had no built-in `!r` dereference): **should Clef also supply the built-in ML prefix dereference operator `!r` (`val (!) : ref<'T> -> 'T`, reserving bare single `!` while leaving multi-character `!!`, `!?`, etc. user-definable under set 158), or read `ref<'T>` via `r.contents` only (without a built-in `!r` prefix operator)?**

```
ref<'T> cell (native-type-universe.md §7.1; single-field mutable record { mutable contents: 'T })
├─ construction        ref x                eagerly evaluates x; stack / arena / static (never silent heap)
├─ mutation            r := v               replaces r.contents with v; type unit; CCS8020 if ReadOnly (set 197)
└─ reading the cell    r.contents           always valid (field read on mutable record, set 55)
   └─ built-in prefix '!r' dereference (native-type-universe.md §7.1: 'counter := !counter + 1'):
      ├─ supplied: 'val (!) : ref<'T> -> 'T' (reserves bare '!'; '!!'/'!?' stay user-definable)  (decided)
      └─ or not added: read via 'r.contents' only (bare '!' stays untouched by ref cells)         (not chosen)
```

Where each entry comes from: `native-type-universe.md` §7.1 (lines 967–991); sets 31, 40, 55, 145, 158, 167, and 197.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is `ref<'T>` and how is it constructed and stored? | The supplied single-field mutable record `type ref<'T> = { mutable contents: 'T }` constructed by `ref : 'T -> ref<'T>` (eagerly evaluating its initial value, placed in stack, arena, or mutable program-lifetime storage per set 167; never a silent heap allocation) | `term.mutable-storage.ref-cell`, `rule.ref-cell.supplied`, `rule.ref-cell.initial-value` |
| What does `r := v` do? | Demands `r` then `v`, replaces `r.contents` with `v` (subject to `AccessLattice`, `CCS8020` on `ReadOnly`), and gives `()` | `rule.ref-cell.assign` |
| Is built-in prefix `!r` (`ref<'T> -> 'T`) supplied to read a ref cell? | Yes: `!r` reads `r.contents` (reserving bare single `!` as a language operator while multi-character `!OP` such as `!!` and `!?` remain user-definable prefix operators under set 158) (decided) | `rule.ref-cell.deref` |

**In a program.**

| Written | Outcome (Option 1: supply `!r` + `:=`) | Outcome (Option 2: `r.contents` + `:=` only) |
|---|---|---|
| `let counter = ref 0 in counter := !counter + 1; !counter` | `1` (matches `native-type-universe.md` §7.1) | refused (`!` is not defined; write `counter.contents`) |
| `let counter = ref 0 in counter := counter.contents + 1; counter.contents` | `1` | `1` |
| `let (!!) x = x * 2 in !!21` | `42` (multi-character `!OP` stays user-definable, set 158) | `42` |
| `let (!) x = x + 1` | refused: bare `!` is a language operator (set 100) | accepted under set 158 |
| `r := v` where `r` is accessed through `ReadOnly` | refused (`CCS8020`, set 145) | refused (`CCS8020`) |
| `let escape () = ref 0` on a heap-free MCU target | compile-time lifetime error (dynamic escape, set 167) | same |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `ref<'T>` has no `null`, no raw pointer, and no special GC heap representation — it is simply `{ mutable contents: 'T }` governed by Clef's region/lifetime lattice | `rule.ref-cell.supplied` and set 167 |
| Reading `!r` or `r.contents` obeys set 40's `rule.mutable-storage.reads-same-value` (two reads are known equal only when no assignment intervenes) and `r := v` has an effect (forbidden in contracts, `CCS8480`) | sets 31, 40, and 55 |
| Under Option 1, set 158's prose note (line 14: *"Because Clef has no mutable ref dereference `!x`"*) is updated to exclude bare single `!` (keeping `!!`, `!?`, etc. user-definable) | set 158 and `rule.ref-cell.deref` |
| Under Option 2, `rule.ref-cell.deref` is removed under Invariant 8 and `r.contents` is the sole read form | Invariant 8 |

**Three calls I made.**

1. **Supply built-in prefix `!r` (`val (!) : ref<'T> -> 'T`) alongside `ref x`, `r := v`, and `r.contents`, matching `native-type-universe.md` §7.1 verbatim (`counter := !counter + 1`).** This was the question of the set, and it is decided so. Since set 197 explicitly chose to keep ML's `:=` token for ref cells, pairing `:=` with `!r` completes the classic ML ref-cell pair while keeping multi-character `!OP` (`!!`, `!?`) user-definable under set 158.
2. **Make `ref x` eagerly evaluate `x` on construction,** matching `let mutable x = e` (set 40, `rule.mutable-variable.initial-value`) so mutable storage always holds a value rather than an unevaluated thunk.
3. **Enter `term.mutable-storage.ref-cell` under `term.mutable-storage` (set 40)** with zero new diagnostics (`CCS8020` and region lifetime rules already cover write permissions and escapes).

**The alternative, not chosen.** Keep `ref<'T>`, `ref x`, and `r := v`, but do NOT add built-in prefix `!r` (remove `rule.ref-cell.deref` under Invariant 8) — read ref cells via ordinary field access `r.contents`, leaving bare `!` untouched by `ref` cells under set 158.

**Left to later sets.**

- Precedence of `:=` relative to `<-` and `;` (in `0099-precedence.md`, `:=` sits at assignment precedence alongside `<-`). *Settled 2026-12-16 by set 238 (`gram.ref-assign-expr`, `rule.precedence.ref-assign`, and `gram.assign-expr` in set 196).*

**Found in the chapters, not resolved.**

- **`native-type-universe.md` §7.1 (lines 970–973)** uses both `:=` and prefix `!counter` (`counter := !counter + 1; let value = !counter`), whereas set 158 line 14 had noted Clef had no `!r` dereference before set 197 decided to keep `:=`.

:::add{key=term.mutable-storage.ref-cell kind=term parent=term.mutable-storage forms="ref cell,ref cells,ref"}
# ref cell
[Mutable storage][term.mutable-storage] represented as the supplied single-field mutable record `type ref<'T> = { mutable contents: 'T }`, allocated deterministically in a stack frame, [memory region][term.region], or mutable program-lifetime space.
:::

:::add{key=rule.ref-cell.supplied kind=rule parent=sec.expressions.mutable-storage keyword=SHALL binds=term.party.implementation
       subject=term.mutable-storage.ref-cell outcome=term.scope}
The implementation SHALL supply in [scope][term.scope] the [ref cell][term.mutable-storage.ref-cell] record `type ref<'T> = { mutable contents: 'T }` and the constructor `ref : 'T -> ref<'T>`, placing each cell in stack, [memory region][term.region], or mutable program-lifetime storage without silent heap allocation on heap-free targets.
:::

:::add{key=rule.ref-cell.initial-value kind=rule parent=sec.expressions.mutable-storage keyword=SHALL binds=term.party.implementation
       subject=term.mutable-storage.ref-cell}
Where `ref e` is [demanded][term.demand], the implementation SHALL demand `e` to store its initial [value][term.value] in the [ref cell][term.mutable-storage.ref-cell] so the cell always holds a value.
:::

:::add{key=rule.ref-cell.assign kind=rule parent=sec.expressions.mutable-storage keyword=SHALL binds=term.party.implementation
       subject=term.mutable-storage.ref-cell outcome=term.expression.assignment}
The implementation SHALL supply `(:=) : ref<'T> -> 'T -> unit` such that `r := v` treats `r.contents <- v` as an [assignment][term.expression.assignment] to the [ref cell][term.mutable-storage.ref-cell], obeying [access kinds][term.access-kind] (`CCS8020` on [ReadOnly][term.access-kind.read-only]).
:::

:::add{key=rule.ref-cell.deref kind=rule parent=sec.expressions.mutable-storage keyword=SHALL binds=term.party.implementation
       subject=term.mutable-storage.ref-cell}
The implementation SHALL supply the prefix dereference operator `(!) : ref<'T> -> 'T` such that `!r` reads `r.contents` of the [ref cell][term.mutable-storage.ref-cell], reserving bare single `!` as a language operator while keeping multi-character `!`-prefixed operators (other than `!=`) user-definable.
:::
