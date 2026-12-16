---
key: spine-0168
title: Spine 168: borrowing references (&x, byref, inref, outref)
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** an explicit `&` borrow expression is required at every `byref<'T>`, `outref<'T>`, and `inref<'T>` call site (no implicit borrow for `inref<'T>`). The project owner's words: "1". The alternative considered was requiring `&` only for writable `byref`/`outref` while allowing implicit `inref` borrows. The other calls in this set are proposals in their wording.

The second set of the representation and regions layer. Set 145 entered the three reference passing types (`byref<'T>` as `ReadWrite`, `inref<'T>` as `ReadOnly`, `outref<'T>` as `WriteOnly`) and left "Taking a `byref`/`inref`/`outref` to a local variable (`&x` or passing a `let mutable` variable) and aliasing exclusion on overlapping borrows". Prefix `&x` takes a reference to a local binding, mutable field, or array/view element (used everywhere in `memory-regions.md` like `Arena.alloc &arena 256` and for passing `noCopy` structs to `inref<'T>` from set 142). A borrowed reference cannot escape the scope of the storage it borrows, taking a `byref` or `outref` requires mutable storage (`CCS8020` on an immutable binding), overlapping mutable borrows are excluded, and `&x` is required explicitly at every reference parameter including `inref<'T>`.

```
borrowing a reference         &x    (prefix address-of / borrow expression)
├─ &x for byref<'T>           requires mutable storage (CCS8020 on immutable x); ReadWrite
├─ &x for outref<'T>          requires mutable storage (CCS8020 on immutable x); WriteOnly
├─ &x for inref<'T>           works on immutable or mutable storage; ReadOnly
├─ no escape                  a byref / inref / outref cannot be returned, stored in a record/array, or captured in a closure
├─ aliasing exclusion         cannot pass overlapping mutable borrows (&x, &x) to two byref/outref parameters
└─ writing '&' at inref<'T> call sites (e.g. norm (p: inref<Big>))
   ├─ explicit '&' everywhere (norm &big, inc &counter): matches set 145's zero-implicit-coercion rule  (decided)
   └─ explicit '&' for byref/outref only; inref<'T> borrows big without '&' (norm big, as in F#)        (not chosen)
```

Where each entry comes from: `access-kinds.md` (§"Access and Passing Types"); `expressions.md` line 197 (unary `& expr`); `closed-set-type-constraints.md` §0 item 1 (contextual unary `&`); `memory-regions.md` lines 83–88 (`Arena.alloc &arena`); sets 40, 55, 142, and 145.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| How is a reference (`byref<'T>`, `inref<'T>`, `outref<'T>`) formed? | With prefix `&e` on a local variable, field, or array/view element | `term.expression.borrow`, `rule.borrow.explicit-amp` |
| Which targets may be borrowed as `byref<'T>` or `outref<'T>`? | Only mutable storage (`let mutable`, mutable field, writable array/view element); borrowing immutable storage as `byref` or `outref` is refused (`CCS8020`) | `rule.borrow.mutable-for-write` |
| May a `byref`, `inref`, or `outref` escape its call/scope (returned, stored in a record/array, or captured by a closure)? | No, refused at compile time | `rule.borrow.no-escape` |
| May two overlapping borrows be active at one call where either has write permission (`byref`/`outref`)? | No, refused at compile time (aliasing exclusion) | `rule.borrow.no-aliasing-write` |
| Must a caller write `&big` even when passing to `inref<Big>`? | Yes: `&` is written explicitly for `byref`, `outref`, and `inref` alike. The question of the set | `rule.borrow.explicit-amp` |

**In a program.**

```clef
let inc (r: byref<int>) = r <- r + 1
let norm (p: inref<Big>) = p.A + p.B
let swap (a: byref<int>) (b: byref<int>) = let t = a in a <- b; b <- t
```

| Written | Gives |
|---|---|
| `let mutable n = 0 in inc &n; n` | `1` |
| `let n = 0 in inc &n` | refused (`CCS8020`): `n` is immutable, cannot form `byref<int>` |
| `let big : Big = { A = 1; B = 2 } in norm &big` | `3` (zero copy, even when `Big` has `noCopy`, set 142) |
| `let big : Big = { A = 1; B = 2 } in norm big` | refused under Option 1 (`&big` required) — accepted under Option 2 (`inref` implicit borrow) |
| `let mutable n = 1 in swap &n &n` | refused: overlapping mutable borrows of `n` |
| `let bad () : byref<int> = let mutable n = 0 in &n` | refused: borrowed reference escapes `n`'s scope |
| `let bad2 () = let mutable n = 0 in let r = &n in fun () -> r` | refused: borrowed reference cannot be captured in a closure |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Two simultaneous `inref` borrows of the same value (`comparePair &big &big`) are permitted because neither has write permission | `rule.borrow.no-aliasing-write` forbids overlap only when at least one borrow permits writing |
| Writing `norm &big` makes zero-copy borrowing visible at every call site, mirroring set 145's explicit `View.asReadOnly` narrowing | `rule.borrow.explicit-amp` |
| `Arena.alloc &arena 256` and `Arena.reset &arena` work directly with `byref<Arena>` | `rule.borrow.mutable-for-write` |
| `byref`, `inref`, and `outref` never become dangling pointers at run time | `rule.borrow.no-escape` |

**Five calls I made.**

1. **Require explicit `&` at every `byref`, `outref`, and `inref` call site (`norm &big`, `inc &n`).** This is the question of the set. It matches set 145's decision ("no implicit coercion between passing types") and makes pass-by-reference vs pass-by-value 100% explicit at call sites; the alternative (Option 2) lets `norm big` pass `Big` to `inref<Big>` implicitly (as F# does), which is smoother for `noCopy` structs while keeping `&` mandatory for mutating `byref`/`outref`.
2. **Enforce exclusive mutable borrowing (`rule.borrow.no-aliasing-write`):** forbids `swap &n &n` or passing `&x` as `byref` alongside `&x` as `inref` in the same call, preventing mutable aliasing bugs and enabling `noalias` LLVM optimization.
3. **Forbid `byref`/`inref`/`outref` escape** (no returning local borrows, no storing references inside records/unions/arrays, no closure capture).
4. **Reuse `CCS8020` (set 55 / set 145)** for borrowing immutable storage as `byref`/`outref`, and add two unnamed diagnostics for escaping a borrowed reference and for overlapping mutable borrows.
5. **Note on `&` tokenization:** `closed-set-type-constraints.md` §0 item 1 already specifies that standalone `&` is contextually unary borrow in expressions and conjunctive `&` in patterns.

**The alternative.** Require `&` only for writable references (`byref<'T>` and `outref<'T>`), and allow `inref<'T>` to borrow a value automatically without writing `&` (`norm big`, matching F#): call sites still flag every possible mutation with `&`, while read-only zero-copy `inref` parameters (especially on `noCopy` structs) read like ordinary function calls.

**Left to later sets.**

- Returning a `byref` / `inref` whose lifetime is tied to an input `byref` / `inref` / `View` parameter (ref-returning functions like `View.itemRef`). *Settled 2026-12-16 by set 235 (allowed with inferred input-intersection lifetime and zero `'a` syntax, plus `View.itemRef`).*
- Borrowing distinct fields of the same mutable struct simultaneously (`swap &p.X &p.Y`). *Settled 2026-12-16 by set 235 (allowed for distinct fields at non-overlapping storage offsets).*

**Found in the chapters, not resolved.**

- **`memory-regions.md` lines 83–88 write explicit `&arena` for `byref<Arena>`** (`Arena.alloc &arena 256`, `Arena.reset &arena`).
- **`expressions.md` line 197 lists unary `& expr`,** and `closed-set-type-constraints.md` §0 item 1 specifies contextual disambiguation of standalone `&`. Neither chapter explicitly states whether `inref<'T>` requires `&` at call sites.

:::add{key=sec.representation.borrowing kind=section parent=ch.representation after=sec.representation.regions}
# Borrowing references
Forming `byref`, `inref`, and `outref` references, non-escape, and aliasing exclusion.
:::

:::add{key=term.expression.borrow kind=term parent=term.expression after=term.expression.type-match forms="borrow expression,borrow expressions"}
# borrow expression
An [expression][term.expression] `&e` that forms a `byref<'T>`, `inref<'T>`, or `outref<'T>` reference to the storage of `e` without copying it.
:::

:::add{key=diag.borrow.escapes-scope kind=diagnostic parent=sec.representation.borrowing code=CLEF7003}
# borrowed reference escapes its scope
A `byref`, `inref`, or `outref` reference outlives the storage it borrows, or is stored in a heap/escaping value or closure.
:::

:::add{key=diag.borrow.aliasing-write kind=diagnostic parent=sec.representation.borrowing after=diag.borrow.escapes-scope code=CLEF7002}
# overlapping mutable borrow
Two overlapping borrows are active at once where at least one permits writing (`byref` or `outref`).
:::

:::add{key=rule.borrow.explicit-amp kind=rule parent=sec.representation.borrowing keyword=SHALL binds=term.party.implementation
       subject=term.expression.borrow}
Where a parameter expects `byref<'T>`, `inref<'T>`, or `outref<'T>`, the implementation SHALL require an explicit [borrow expression][term.expression.borrow] `&e` (or an existing reference of the same passing type) at the call site.
:::

:::add{key=rule.borrow.mutable-for-write kind=rule parent=sec.representation.borrowing keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.borrow raises=diag.CCS8020}
A program SHALL NOT form a `byref<'T>` or `outref<'T>` via a [borrow expression][term.expression.borrow] `&e` unless `e` names [mutable storage][term.mutable-storage] whose [access kind][term.access-kind] permits writing.
:::

:::add{key=rule.borrow.no-escape kind=rule parent=sec.representation.borrowing keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.borrow raises=diag.borrow.escapes-scope}
A program SHALL NOT let a `byref<'T>`, `inref<'T>`, or `outref<'T>` produced by a [borrow expression][term.expression.borrow] outlive the storage it borrows, be captured by a function value, or be stored in a record, union, tuple, or array.
:::

:::add{key=rule.borrow.no-aliasing-write kind=rule parent=sec.representation.borrowing keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.borrow raises=diag.borrow.aliasing-write}
A program SHALL NOT create two simultaneously active borrows of overlapping storage where at least one of those borrows has `byref<'T>` or `outref<'T>` write permission.
:::
