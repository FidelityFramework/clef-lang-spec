---
key: spine-0216
title: Spine 216: Array and View module operations and Array.zeroCreate
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-15:** Clef supplies `Array.zeroCreate<'T> n` strictly gated by `ZeroInhabited('T)` (`CCS8530`) and `n >= 0` (`required` compile-time proof), uniform with `Arena.alloc` in set 167, alongside the total `Array.*`/`View.*` operations and proof-gated non-empty `Array` selectors. The project owner's words: `"1"`. The alternative considered was omitting `Array.zeroCreate` in favor of explicit `Array.create n init` / `Array.init n f`. The other calls in this set are proposals in their wording.

Completes Clef's core collection module operations alongside sets 157 (`Seq.*`), 181 (`Result.*`), 187 (`Option.*`), 205 (`Map.*`/`Set.*`), and 208 (`List.*`), entering the standard **`Array`** and **`View`** module operations over set 60's `array<'T>`, `View<'T>`, and `ReadOnlyView<'T>`:
- **Total `Array` operations:** `length`, `isEmpty`, `copy`, `map`, `mapi`, `filter`, `fold`, `foldBack`, `iter`, `iteri`, `exists`, `forall`, `contains`, `tryHead`, `tryLast`, `tryItem`, `tryFind`, `rev`, `append`, `concat`, `toList`, `toSeq`, `ofList`, `ofSeq`, plus `Array.create n init` and `Array.init n f` (requiring `n >= 0` as a `required` compile-time proof per set 13).
- **Proof-gated non-empty `Array` selectors:** `Array.head`, `Array.last`, `Array.reduce`, `Array.min`, `Array.max`, `Array.minBy`, and `Array.maxBy` are partial operations defined only where `a.Length > 0`, enforced as `required` compile-time proofs (set 13, uniform with `List.*` in set 208).
- **Total `View` operations:** `View.length`, `View.isEmpty`, `View.slice` (with bounds proof matching set 67), `View.asReadOnly` (explicit narrowing to `ReadOnlyView<'T>`, set 145), `View.copyTo` (requiring `src.Length <= dst.Length` and writable `dst`, `CCS8020` on `ReadOnlyView`), `View.fold`, `View.iter`, `View.exists`, `View.forall`.

That highlights one crisp Clef-specific safety question on F#'s **`Array.zeroCreate : int -> array<'T>`**: in F#, `Array.zeroCreate n` fills the buffer with all-zero bits (`Unchecked.defaultof<'T>`), which would forge invalid `null` handles for opaque `CHandle<'T>`, `FnPtr<'F>`, or unions with no zero-tag payloadless case. In set 167, Clef already decided to keep `Arena.alloc` strictly gated by **`ZeroInhabited('T)` (`CCS8530`)**. Should **`Array.zeroCreate n`** likewise be **supplied strictly gated by `ZeroInhabited('T)` (`CCS8530`, plus `n >= 0` `required`)** — uniform with `Arena.alloc` in set 167 — OR **omitted completely from Clef under Invariant 8** so every array is initialized explicitly via `Array.create n init` or `Array.init n f` (zero uninitialized/zero-bit-pattern allocation)?

```
Array & View module operations (over set 60 array<'T>, View<'T>, ReadOnlyView<'T>)
├─ total Array ops                length, isEmpty, copy, map, mapi, filter, fold, foldBack, iter, iteri,
│                                 exists, forall, contains, tryHead, tryLast, tryItem, tryFind, rev,
│                                 append, concat, toList, toSeq, ofList, ofSeq, create (n >= 0), init (n >= 0)
├─ proof-gated non-empty Array    head, last, reduce, min, max, minBy, maxBy  (a.Length > 0 required, set 13)
├─ View ops                       length, isEmpty, slice, asReadOnly, copyTo, fold, iter, exists, forall
└─ Array.zeroCreate : int -> array<'T>
   ├─ supplied, gated by ZeroInhabited('T) (CCS8530, uniform with Arena.alloc in set 167)  <- decided 2026-12-15
   └─ (not chosen: omitted under Invariant 8)
```

Where each entry comes from: `native-type-universe.md` §5; `memory-regions.md` (`ZeroInhabited`, `CCS8530`); sets 13, 32, 60, 67, 145, 167, and 208.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Which `Array` and `View` module operations does Clef supply? | The total `Array.*` and `View.*` operations listed above (`create`/`init` requiring `n >= 0`, `View.copyTo` requiring `src.Length <= dst.Length` and writable destination) | `rule.array.operations.supplied`, `rule.view.operations.supplied` |
| How are `Array.head`, `Array.last`, `Array.reduce`, `Array.min`, `Array.max`, `Array.minBy`, and `Array.maxBy` checked? | As partial operations defined only where `a.Length > 0`, enforced as `required` compile-time proofs (set 13; zero runtime exceptions) | `rule.array.non-empty-ops.partial`, `rule.array.non-empty-ops.required` |
| Is `Array.zeroCreate : int -> array<'T>` supplied, and how does it prevent null/invalid handles? | Yes, strictly gated by `ZeroInhabited('T)` (`CCS8530`, uniform with `Arena.alloc` in set 167) and `n >= 0` (`required`), refusing `CHandle`, `FnPtr`, and non-zero-inhabited types at compile time. The question of the set | `rule.array.zero-create.zero-inhabited` |

**In a program.**

| Written | Outcome (Option 1: `ZeroInhabited` `Array.zeroCreate`) | Outcome (Option 2: omit `Array.zeroCreate`) |
|---|---|---|
| `Array.zeroCreate<int> 1024` | accepted (`int` is `ZeroInhabited`, `1024 >= 0`) | refused (write `Array.create 1024 0`) |
| `Array.zeroCreate<CHandle<File>> 16` | refused (`CCS8530`: `CHandle` is not `ZeroInhabited`) | refused (no `Array.zeroCreate`) |
| `Array.zeroCreate<int> n` (nothing known of `n`) | refused at compile time (`n >= 0` `required` proof unproved) | refused |
| `Array.create 1024 0` / `Array.init 1024 (fun i -> i * 2)` | accepted (`1024 >= 0`) | accepted |
| `if a.Length > 0 then Array.head a else 0` | accepted (`a.Length > 0` proved) | accepted |
| `View.copyTo src dst` where `dst` is `ReadOnlyView<int>` | refused (`CCS8020`, set 145) | refused (`CCS8020`) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `Array.zeroCreate<int> 1024` lowers to fast zeroed memory (`memset` / `.bss` / OS zero pages) without forging null handles or violating type invariants (set 159: a record with a type `invariant` not satisfied by all-zeros is not `ZeroInhabited`) | `rule.array.zero-create.zero-inhabited` and sets 159, 167 |
| `Array.min`/`Array.max` require `'T : comparison`; `Array.contains` requires `'T : equality` | sets 75 and 113 |
| Under Option 2 (omitting `Array.zeroCreate`), `rule.array.zero-create.zero-inhabited` is removed under Invariant 8 and `Array.create n 0` (which the backend can still lower to `memset 0` when `init = 0`!) replaces `Array.zeroCreate` | Invariant 8 |

**Three calls I made.**

1. **Draft Option 1 — keep `Array.zeroCreate` strictly gated by `ZeroInhabited('T)` (`CCS8530`) and `n >= 0` (`required`), matching set 167's decision on `Arena.alloc`.** This is the question of the set. Note that Option 2 is genuinely compelling too: `Array.create n 0` already lets the optimizer emit `memset 0` for numeric zeros while eliminating `ZeroInhabited` special cases from array APIs entirely!
2. **Keep non-empty `Array` selectors (`head`, `last`, `reduce`, `min`, `max`, `minBy`, `maxBy`) uniform with `List.*` (set 208)** as `required` compile-time proofs (`a.Length > 0`, set 13).
3. **Reuse `CCS8530` (set 167), `CCS8020` (set 145), `term.partial` (set 32), and `term.enforcement.static.required` (set 13)** with zero new terms or diagnostics.

**The alternative.** Omit `Array.zeroCreate` completely from Clef under Invariant 8: every array is initialized with an explicit value or initializer via `Array.create n init` or `Array.init n f` (letting the backend still lower constant-zero `Array.create n 0` to `memset 0` transparently).

**Left to later sets.**

- Equal-length two-array operations (`Array.map2`, `Array.iter2`, `Array.zip`, requiring `a.Length = b.Length`) and in-place `Array.sortInPlace`. *Settled 2026-12-16 by set 237.*

**Found in the chapters, not resolved.**

- **No chapter in `clef-lang-spec` writes a dedicated `Array.*` / `View.*` operations table** analogous to `list-operations-representation.md`, `seq-operations-representation.md`, or `option-operations-representation.md`.

:::add{key=rule.array.operations.supplied kind=rule parent=sec.expressions.arrays keyword=SHALL binds=term.party.implementation
       subject=term.array outcome=term.scope}
The implementation SHALL supply in [scope][term.scope] the `Array` module operations `length`, `isEmpty`, `copy`, `map`, `mapi`, `filter`, `fold`, `foldBack`, `iter`, `iteri`, `exists`, `forall`, `contains`, `tryHead`, `tryLast`, `tryItem`, `tryFind`, `rev`, `append`, `concat`, `toList`, `toSeq`, `ofList`, `ofSeq`, `create`, and `init` over [arrays][term.array] (with `create` and `init` enforcing `n >= 0` as a [required proof][term.enforcement.static.required]).
:::

:::add{key=rule.array.non-empty-ops.partial kind=rule parent=sec.expressions.arrays keyword=SHALL binds=term.party.implementation
       subject=term.partial}
The implementation SHALL supply `Array.head`, `Array.last`, `Array.reduce`, `Array.min`, `Array.max`, `Array.minBy`, and `Array.maxBy` as [partial][term.partial] operations defined only where their [array][term.array] argument is non-empty (`a.Length > 0`).
:::

:::add{key=rule.array.non-empty-ops.required kind=rule parent=sec.expressions.arrays keyword=SHALL binds=term.party.implementation
       subject=term.partial outcome=term.enforcement.static.required}
The implementation SHALL enforce the non-empty [array][term.array] [obligation][term.obligation] of `Array.head`, `Array.last`, `Array.reduce`, `Array.min`, `Array.max`, `Array.minBy`, and `Array.maxBy` as a [required proof][term.enforcement.static.required], emitting no runtime exception.
:::

:::add{key=rule.array.zero-create.zero-inhabited kind=rule parent=sec.expressions.arrays keyword="SHALL NOT" binds=term.party.program
       subject=term.array raises=diag.CCS8530}
A program SHALL NOT call `Array.zeroCreate<'T> n` on an element type `'T` that is not `ZeroInhabited('T)` (and `n >= 0` is enforced as a [required proof][term.enforcement.static.required]).
:::

:::add{key=rule.view.operations.supplied kind=rule parent=sec.expressions.arrays keyword=SHALL binds=term.party.implementation
       subject=term.view outcome=term.scope}
The implementation SHALL supply in [scope][term.scope] the `View` module operations `length`, `isEmpty`, `slice`, `asReadOnly`, `copyTo` (requiring `src.Length <= dst.Length` and writable destination under [access kinds][term.access-kind]), `fold`, `iter`, `exists`, and `forall` over [views][term.view].
:::
