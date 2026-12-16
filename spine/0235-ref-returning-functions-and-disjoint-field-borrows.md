---
key: spine-0235
title: Spine 235: disjoint field borrows and ref-returning functions
track: rfc
status: draft
---

## Summary

A change set in `clef-lang-spec/spine/`, closing the two borrowing items left open by set 168.

**Decided 2026-12-16:** Option 1 — allow simultaneous disjoint field borrows (`swap &p.X &p.Y` on distinct fields at non-overlapping storage offsets) AND ref-returning functions (`byref<'T>` / `inref<'T>`) whose returned borrow lifetime is statically tied to contributing input `byref`/`inref`/`View` parameters with zero `'a` lifetime syntax, plus `View.itemRef`. The project owner's words: `"1"`. The alternative considered was keeping borrows strictly parameter-only. Set 168 is updated the same day. The other calls in this set are proposals in their wording.

Closes the two borrowing items left open by set 168 (`0168-byref-borrowing.md` lines 79–80):
- **Simultaneous disjoint field borrows (`swap &p.X &p.Y`):** Set 168's `rule.borrow.no-aliasing-write` (`CLEF7002`) forbids two simultaneously active borrows of *overlapping* storage where at least one permits writing. Distinct fields of the same mutable struct or record (such as `&p.X` and `&p.Y`, or `&p.A.X` and `&p.B.X`) occupy provably disjoint storage offsets and are therefore admitted simultaneously as independent `byref`/`outref`/`inref` borrows (while borrowing the same field twice, `&p.X` and `&p.X`, or a whole struct alongside one of its fields, `&p` and `&p.X`, remains refused with `diag.borrow.aliasing-write` / `CLEF7002`).
- **Ref-returning functions (`View.itemRef`, functions returning `byref<'T>` / `inref<'T>`):** In low-level systems code and `noCopy` structs (set 142), helpers like `View.itemRef : View<'T> -> int -> byref<'T>` or `let firstRef (p: byref<Pair>) : byref<int> = &p.First` return a borrowed reference directly into caller-owned storage without copying.

Clef permits ref-returning functions (`byref<'T>` / `inref<'T>` return types) whose returned borrow lifetime is inferred to be tied to contributing input `byref`/`inref`/`View` parameters (zero source `'a` lifetime syntax; returning a borrow of a local remains `CLEF7003`), alongside simultaneous disjoint field borrows at non-overlapping storage offsets.

```
borrowing extensions (closing set 168 lines 79–80)
├─ simultaneous disjoint field borrows   swap &p.X &p.Y accepted (distinct fields at non-overlapping offsets);
│                                        &p.X &p.X, &p &p.X, or overlapping Explicit offset(n) fields refused (CLEF7002)
└─ ref-returning functions               permitted when return borrow ties statically to contributing input byref/inref/View
                                         (no source 'a; local escape -> CLEF7003; View.itemRef supplied; decided 2026-12-16)
```

Where each entry comes from: `archive/spec/access-kinds.md` §"Access and Passing Types"; `archive/spec/memory-regions.md` §"Lifetime Constraints"; sets 60, 142, 145, 167, and 168.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| May a program borrow two distinct fields of the same mutable record/struct simultaneously (e.g. `swap &p.X &p.Y`)? | Yes, where the fields occupy non-overlapping storage offsets; borrowing overlapping paths (`&p.X` and `&p.X`, `&p` and `&p.X`, or overlapping `Explicit` `offset(n)` fields) remains refused (`CLEF7002`) | `rule.borrow.disjoint-fields-allowed` |
| May a function return a `byref<'T>` or `inref<'T>` (such as `View.itemRef`)? | Yes, provided every returned borrow is statically tied to contributing input `byref`, `inref`, or `View` parameters' lifetimes (with zero source lifetime annotations, preserving `AccessLattice` non-widening `CCS8020`/`CCS8022`, and still refusing local escapes with `CLEF7003`; decided 2026-12-16) | `rule.borrow.ref-return-tied-to-input`, `rule.borrow.ref-return-no-local` |

**In a program.**

```clef
type Pair : struct = { mutable First: int; mutable Second: int }

let swap (a: byref<int>) (b: byref<int>) =
    let t = a in a <- b; b <- t

let firstRef (p: byref<Pair>) : byref<int> = &p.First
```

| Written | Outcome |
|---|---|
| `let mutable p = { First = 1; Second = 2 } in swap &p.First &p.Second` | accepted: `p` becomes `{ First = 2; Second = 1 }` |
| `swap &p.First &p.First` | refused (`CLEF7002`: overlapping mutable borrow) |
| `let r = firstRef &p in r <- 9` | accepted: `r` tied to `p`'s lifetime; `p.First` becomes `9` |
| `let bad () : byref<int> = let mutable n = 0 in &n` | refused (`CLEF7003`: local borrow escapes) |
| `let bad2 (p: inref<Pair>) : byref<int> = &p.First` | refused (`CCS8020`: cannot widen `inref` to `byref`) |
| `let bad3 (a: byref<int>) (b: byref<int>) c : byref<int> = if c then a else b` | accepted: returned borrow bounded by intersection of `a` and `b`'s lifetimes |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `View.itemRef : View<'T> -> int -> byref<'T>` (with `0 <= i < v.Length` `required` per sets 13 and 62) gives zero-copy in-place mutation of `noCopy` struct elements inside a `View` without copying the element out and back | `rule.borrow.ref-return-tied-to-input` and sets 62, 142 |
| Returning a `byref`/`inref` never introduces Rust-style `'a` lifetime syntax: the compiler ties the returned reference's extent to the intersection of the input borrow/view parameters that can flow to the return site on the PHG | `rule.borrow.ref-return-tied-to-input` and set 167 |
| Reuses existing `diag.borrow.escapes-scope` (`CLEF7003`, set 168) and `diag.borrow.aliasing-write` (`CLEF7002`, set 168) with zero new diagnostics | set 168 |

**Three calls I made.**

1. **Allow ref-returning functions (`byref<'T>` / `inref<'T>`) whose returned lifetime is inferred from input `byref`/`inref`/`View` parameters with zero source lifetime syntax.** Confirmed 2026-12-16. For `noCopy` structs (set 142) stored inside arrays or `View<'T>`, returning a `byref<'T>` / `inref<'T>` from `View.itemRef` or a struct accessor avoids forcing callback-inversion everywhere, while keeping every lifetime check 100% static and inferred on the PHG (`CLEF7003` on any local or out-of-scope escape).
2. **State `rule.borrow.disjoint-fields-allowed` explicitly for distinct fields at non-overlapping storage offsets** so `swap &p.X &p.Y` is guaranteed across all conforming implementations while overlapping `struct(layout = Explicit)` `offset(n)` fields remain refused (`CLEF7002`).
3. **Reuse existing `diag.borrow.escapes-scope` (`CLEF7003`)** rather than creating a separate ref-return escape diagnostic.

**The alternative, not chosen.** Forbid functions from returning `byref<'T>`, `inref<'T>`, or `outref<'T>` (keeping borrows strictly parameter-only, while still admitting simultaneous disjoint field borrows `swap &p.X &p.Y`). This eliminates return-lifetime inference completely, using `v.[i]` indexing and `inline` callbacks (`f: inline byref<'T> -> 'R`, set 211) for in-place element access.

**Left to later sets.**

- None for `byref`/`inref`/`outref` borrowing.

**Found in the chapters, not resolved.**

- **`archive/spec/access-kinds.md`** defines `byref<'T>`, `inref<'T>`, and `outref<'T>` as parameter-passing types without stating whether functions may return `byref<'T>`/`inref<'T>` or whether disjoint field borrows of one struct are permitted simultaneously.

:::add{key=rule.borrow.disjoint-fields-allowed kind=rule parent=sec.representation.borrowing keyword=SHALL binds=term.party.implementation
       subject=term.expression.borrow}
The implementation SHALL allow simultaneous [borrow expressions][term.expression.borrow] targeting provably distinct [fields][term.field] at non-overlapping storage offsets of the same mutable record or struct (such as `&p.X` and `&p.Y`) as non-overlapping borrows, while continuing to refuse overlapping paths (such as `&p.X` with `&p.X`, `&p` with `&p.X`, or overlapping explicit-offset fields) under `rule.borrow.no-aliasing-write`.
:::

:::add{key=rule.borrow.ref-return-tied-to-input kind=rule parent=sec.representation.borrowing keyword=SHALL binds=term.party.implementation
       subject=term.expression.borrow}
Where a function returns a `byref<'T>` or `inref<'T>` derived from one or more input `byref`, `inref`, or [view][term.view] parameters, the implementation SHALL infer the returned borrow's lifetime as the intersection of the contributing input parameters' extents (with zero source lifetime annotations) and enforce [access kind][term.access-kind] non-widening (`CCS8020`/`CCS8022`), supplying `View.itemRef` under the same bounds proof as indexing.
:::

:::add{key=rule.borrow.ref-return-no-local kind=rule parent=sec.representation.borrowing keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.borrow raises=diag.borrow.escapes-scope}
A program SHALL NOT return a `byref<'T>`, `inref<'T>`, or `outref<'T>` from a function unless every execution path returns a borrow derived solely from input `byref`, `inref`, or [view][term.view] storage that outlives the call (never from a local variable or temporary).
:::
