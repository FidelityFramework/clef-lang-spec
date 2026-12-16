---
key: spine-0208
title: Spine 208: List operations and List.tail on Empty
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-15:** Clef supplies the total `List.*` operations, proof-gated non-empty selectors (`head`, `last`, `reduce`, `min`, `max`, `minBy`, `maxBy`), AND proof-gated `List.tail` requiring `xs <> Empty` as a `required` compile-time proof (set 13). The project owner's words: "1". The alternative considered was making `List.tail` total with `List.tail Empty = Empty`. The other calls in this set are proposals in their wording.

Enters Clef's native **`List` module operations** from `list-operations-representation.md`, building directly on set 59 (`type List<'T> = Empty | Cons of 'T * List<'T>` and `list<'T>`). Every list HOF is Baker-decomposed at compile time into primitive operations over arena-placed cons cells (`empty`, `isEmpty`, `cons`, `head`, `tail`) with **zero null links**:
- **Zero-allocation empty sentinel:** `List.empty` is the offset-0 immutable sentinel (`tag = Empty`), matching `Map.empty` and `Set.empty`; `List.isEmpty` is the literal test `tag = Empty`.
- **Lazy-by-default demand:** Baker's decompositions (`map`, `filter`, `collect`, `fold`, `foldBack`, `exists`, `forall`, `contains`, `tryPick`, `tryFind`, `rev`, `append`, `length`, `sum`, `sumBy`, `average`) obey set 29 demand and sharing — demanding only a prefix or list structure never forces unused payloads or mapper callbacks.
- **Proof-gated non-empty selectors (`VC-GUARD`):** `List.head`, `List.last`, `List.reduce`, `List.min`, `List.max`, `List.minBy`, and `List.maxBy` are **partial operations** defined only where `xs <> Empty` (`tag = Cons`), enforced as `required` compile-time proofs (set 13; `list-operations-representation.md` lines 47 & 62: *"witnessed only where the `tag = Cons` test on the argument already dominates the application site ... No test is synthesised and no failure arm is emitted"*).

That exposes one striking surprise in `list-operations-representation.md` line 48: unlike `List.head` (and unlike F#, where `List.tail []` throws `ArgumentException`), the chapter makes **`List.tail`** **total** with `List.tail Empty = Empty` (because the offset-0 sentinel's tail link points back to index `0`, itself). Should **`List.tail`** be **partial requiring a `required` compile-time proof `xs <> Empty`** (uniform with `List.head`, `List.last`, `List.reduce`, `List.min`, `List.max` — catching accidental empty-list tail bugs at compile time), or **total with `List.tail Empty = Empty`** (matching `list-operations-representation.md` line 48's self-linked offset-0 sentinel)?

```
List<'T> operations (list-operations-representation.md; arena-placed Empty | Cons, offset-0 sentinel)
├─ total operations               empty, isEmpty, cons, map, filter, collect, fold, foldBack,
│                                 exists, forall, contains, tryPick, tryFind, rev, append, length,
│                                 sum, sumBy, average
├─ proof-gated non-empty (xs <> Empty, required per set 13)
│                                 head, last, reduce, min, max, minBy, maxBy
└─ List.tail : 'T list -> 'T list
   ├─ partial with required compile-time proof (xs <> Empty, uniform with List.head)   (decided)
   └─ or total with List.tail Empty = Empty (self-linked sentinel, chapter line 48)    (not chosen)
```

Where each entry comes from: `list-operations-representation.md` §§1–5 (lines 10–160); sets 13, 29, 32, and 59.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Which total `List` module operations does Clef supply? | `empty`, `isEmpty`, `cons`, `map`, `filter`, `collect`, `fold`, `foldBack`, `exists`, `forall`, `contains`, `tryPick`, `tryFind`, `rev`, `append`, `length`, `sum`, `sumBy`, and `average`, obeying lazy-by-default demand and sharing | `rule.list.operations.supplied`, `rule.list.operations.deferred-operands` |
| How are `List.head`, `List.last`, `List.reduce`, `List.min`, `List.max`, `List.minBy`, and `List.maxBy` checked? | As partial operations defined only where their list argument is non-empty (`xs <> Empty`), enforced as `required` compile-time proofs (set 13; zero runtime checks or exceptions) | `rule.list.non-empty-ops.partial`, `rule.list.non-empty-ops.required` |
| Is `List.tail` partial (`xs <> Empty` required) or total (`List.tail Empty = Empty`)? | Partial requiring `xs <> Empty` as a `required` compile-time proof, uniform with `List.head` and catching empty-list bugs statically (decided) | `rule.list.tail.partial` |

**In a program.**

| Written | Outcome (Option 1: `List.tail` partial) | Outcome (Option 2: `List.tail Empty = Empty`) | F# |
|---|---|---|---|
| `if not (List.isEmpty xs) then List.head xs else 0` | accepted (`xs <> Empty` proved) | accepted | accepted |
| `List.head Empty` | refused at compile time (`required` refuted) | refused at compile time | throws `ArgumentException` |
| `List.tail Empty` | refused at compile time (`required` refuted) | `Empty` (total) | throws `ArgumentException` |
| `if not (List.isEmpty xs) then List.tail xs else Empty` | accepted (`xs <> Empty` proved) | accepted | accepted |
| `List.exists p (a :: b :: Empty)` when `p a = true` | `true` (`p b` and `b` are never demanded) | same | short-circuits |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `List.head`, `List.last`, `List.reduce`, `List.min`, `List.max`, `List.minBy`, `List.maxBy`, and (under Option 1) `List.tail` never emit runtime guards or throw exceptions because every call is statically proved non-empty | `rule.list.non-empty-ops.required`, `rule.list.tail.partial`, and set 13 |
| `List.min`, `List.max` require `'T : comparison`; `List.contains` requires `'T : equality` | sets 75 and 113 |
| Under Option 1, the offset-0 sentinel layout stays identical (tail link = 0), while `List.tail` still catches accidental empty-list tail calls at compile time instead of silently looping forever on `while not done -> xs <- List.tail xs` | `rule.list.tail.partial` |
| Under Option 2, `rule.list.tail.partial` is rewritten to state `List.tail` is total and gives `Empty` on `Empty` | `list-operations-representation.md` line 48 |

**Three calls I made.**

1. **Make `List.tail` partial requiring a compile-time `xs <> Empty` proof (`required`, set 13), uniform with `List.head`, `List.last`, `List.reduce`, `List.min`, and `List.max`.** This was the question of the set, and it is decided so. Making `List.tail Empty = Empty` silently turns a missing empty-check in a recursive function (`let rec loop xs = loop (List.tail xs)`) into an infinite loop on `Empty`, whereas requiring `xs <> Empty` catches it statically at zero runtime cost (and `match xs with | Empty -> Empty | _ :: t -> t` is trivial when total empty-preserving tail is actually wanted).
2. **Preserve lazy-by-default demand across Baker decompositions (`list-operations-representation.md` line 12):** demanding only a prefix of `List.map f xs` does not force elements beyond the prefix.
3. **No new terms or diagnostics needed:** reuses `sec.expressions.lists` (set 59), `term.partial` (set 32), and `term.enforcement.static.required` (set 13).

**The alternative, not chosen.** Keep `List.tail` total with `List.tail Empty = Empty` (matching `list-operations-representation.md` line 48's self-linked offset-0 sentinel), requiring no non-empty proof for `List.tail` while keeping `List.head`, `List.last`, `List.reduce`, `List.min`, `List.max`, `List.minBy`, and `List.maxBy` proof-gated.

**Left to later sets.**

- `List.tryHead`, `List.tryLast`, `List.tryItem`, `List.zip`, `List.map2`, `List.fold2`, `List.sort`, `List.sortBy` (and equal-length proof obligations for `zip`/`map2`/`fold2`). *Settled 2026-12-16 by set 237.*
- `Array.*` and `View.*` module operations. *Settled 2026-12-15 by set 216 and 2026-12-16 by set 237.*

**Found in the chapters, not resolved.**

- **`list-operations-representation.md` line 48** makes `List.tail` unguarded and total (`List.tail Empty = Empty`) via the self-linked sentinel, whereas lines 47 and 62 make `List.head`, `List.last`, `List.reduce`, `List.min`, `List.max`, `List.minBy`, and `List.maxBy` proof-gated (`VC-GUARD`).
- **`list-operations-representation.md` lines 32, 80, 99, 117, 139, 157** still write `[]` for the empty list in `fsharp`-fenced examples, whereas set 59 decided `Empty` (and set 60 assigned `[]` to empty arrays).

:::add{key=rule.list.operations.supplied kind=rule parent=sec.expressions.lists keyword=SHALL binds=term.party.implementation
       subject=term.type.definition.union outcome=term.scope}
The implementation SHALL supply in [scope][term.scope] the total `List` module operations `empty`, `isEmpty`, `cons`, `map`, `filter`, `collect`, `fold`, `foldBack`, `exists`, `forall`, `contains`, `tryPick`, `tryFind`, `rev`, `append`, `length`, `sum`, `sumBy`, and `average` over `List<'T>` (`Empty | Cons`).
:::

:::add{key=rule.list.operations.deferred-operands kind=rule parent=sec.expressions.lists keyword="SHALL NOT" binds=term.party.implementation
       subject=term.demand}
When any `List` module operation is [demanded][term.demand], the implementation SHALL NOT force unused arguments, payloads, mapper callbacks, or list tails beyond what the demanded result requires unless a valid strictness proof preserves all observable behavior.
:::

:::add{key=rule.list.non-empty-ops.partial kind=rule parent=sec.expressions.lists keyword=SHALL binds=term.party.implementation
       subject=term.partial}
The implementation SHALL supply `List.head`, `List.last`, `List.reduce`, `List.min`, `List.max`, `List.minBy`, and `List.maxBy` as [partial][term.partial] operations defined only where their list argument is non-empty (`xs <> Empty`).
:::

:::add{key=rule.list.non-empty-ops.required kind=rule parent=sec.expressions.lists keyword=SHALL binds=term.party.implementation
       subject=term.partial outcome=term.enforcement.static.required}
The implementation SHALL enforce the non-empty list [obligation][term.obligation] of `List.head`, `List.last`, `List.reduce`, `List.min`, `List.max`, `List.minBy`, and `List.maxBy` as a [required proof][term.enforcement.static.required], emitting no runtime failure arm.
:::

:::add{key=rule.list.tail.partial kind=rule parent=sec.expressions.lists keyword=SHALL binds=term.party.implementation
       subject=term.partial outcome=term.enforcement.static.required}
The implementation SHALL supply `List.tail : 'T list -> 'T list` as a [partial][term.partial] operation defined only where its list argument is non-empty (`xs <> Empty`), enforcing that [obligation][term.obligation] as a [required proof][term.enforcement.static.required].
:::
