---
key: spine-0205
title: Spine 205: persistent Map and Set collections and Map.find
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-15:** Clef supplies persistent immutable AVL `Map<'K, 'V>` and `Set<'T>` with the offset-`0` immutable sentinel, and supplies `Map.find : 'K -> Map<'K, 'V> -> 'V` strictly as a partial operation enforced as a `required` compile-time proof (`Map.containsKey k m`, set 13, parallel to `Option.get` in set 187). The project owner's words: "1". The alternative considered was omitting `Map.find` under Invariant 8. The other calls in this set are proposals in their wording.

Enters Clef's built-in persistent immutable associative collections **`Map<'K, 'V>`** and **`Set<'T>`** from `map-representation.md` and `set-representation.md`. Both are self-balancing immutable AVL trees placed in a region/arena chosen by the lifetime lattice (set 167), using plain arena-relative `index` links with **zero null links and zero raw pointers**:
- **`Map<'K, 'V>`** requires `'K : comparison` (set 75); **`Set<'T>`** requires `'T : comparison` and omits the value slot (saving `sizeof<'V>` per node relative to `Map<'T, unit>`).
- **Zero-allocation empty sentinel (`index = 0`):** Every hosting arena places a single immutable all-zero sentinel image at offset `0` (the arena's **floor**, `ReadOnly`, with `height = 0`, `left = 0`, `right = 0`, never mutated — writes to it fail with `CCS8020`). `Map.empty` and `Set.empty` are the literal index `0` with zero allocation; `isEmpty` is the literal test `height = 0` (`index = 0`), never a null check.
- **Total operations:** Baker decomposes `tryFind`, `containsKey`, `add`, `remove`, `toList`, `toSeq`, `keys`, `values`, `fold`, `iter`, `forall`, `exists`, `ofList`, `ofSeq`, `ofArray` on `Map` and `singleton`, `contains`, `isSubset`, `isSuperset`, `add`, `remove`, `union`, `intersect`, `difference`, `toList`, `toSeq`, `toArray`, `fold`, `iter`, `forall`, `exists`, `ofList`, `ofSeq`, `ofArray` on `Set`, with quantifier-free layout obligations (`VC-LINK`, `VC-GUARD`, `VC-RES`, `VC-RO`) discharged statically.

That brings forward one direct contradiction between `map-representation.md` line 224 and Clef's core safety decisions (sets 13 and 181): `map-representation.md` lists **`Map.find : 'K -> Map<'K, 'V> -> 'V`** and says its `None` arm is a runtime precondition failure (*"not a design-time obligation"*), even though Clef has **zero exceptions** (set 181, no `failwith`) and enforces every partial operation as a **`required` compile-time proof** (set 13, parallel to `Option.get` in set 187). Should Clef **supply `Map.find` strictly as a partial operation enforced as a `required` compile-time proof (`Map.containsKey k m`)**, or **omit `Map.find` from Clef under Invariant 8** so callers always use total `Map.tryFind : 'K -> Map<'K, 'V> -> Option<'V>`?

```
persistent immutable AVL collections (arena-placed, zero null links, sentinel at offset 0)
├─ Map<'K, 'V> ('K : comparison)   empty, isEmpty, tryFind, containsKey, add, remove,
│                                  toList, toSeq, keys, values, fold, iter, forall, exists,
│                                  ofList, ofSeq, ofArray
├─ Set<'T>     ('T : comparison)   empty, isEmpty, singleton, contains, isSubset, isSuperset,
│                                  add, remove, union, intersect, difference, toList, toSeq,
│                                  toArray, fold, iter, forall, exists, ofList, ofSeq, ofArray
└─ Map.find : 'K -> Map<'K, 'V> -> 'V
   ├─ partial operation with required compile-time proof (Map.containsKey k m, set 13)  (decided)
   └─ or omitted from Clef under Invariant 8 (always use total Map.tryFind)             (not chosen)
```

Where each entry comes from: `map-representation.md` §§1–5; `set-representation.md` §§1–5; sets 13, 32, 75, 145, 167, 181, and 187.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Which persistent associative collections and total operations does Clef supply? | Immutable AVL `Map<'K, 'V>` (`'K : comparison`) and `Set<'T>` (`'T : comparison`) with the total operations listed above | `term.map`, `term.set`, `rule.map.supplied`, `rule.set.supplied` |
| How are empty maps and empty sets represented without `null`? | As the zero-allocation immutable sentinel at arena offset `0` (the arena floor, `ReadOnly`, `CCS8020` on store); `isEmpty` tests `height = 0` (`index = 0`) | `rule.map-and-set.sentinel-zero` |
| Is `Map.find : 'K -> Map<'K, 'V> -> 'V` supplied, and how is it checked? | Yes, strictly as a partial operation defined only where `Map.containsKey k m` holds, enforced as a `required` compile-time proof (set 13; never a runtime exception or unchecked absent read) (decided) | `rule.map.find.partial`, `rule.map.find.required` |

**In a program.**

| Written | Outcome (Option 1: proof-gated `Map.find`) | Outcome (Option 2: omit `Map.find`) |
|---|---|---|
| `let m = Map.add "a" 1 Map.empty in Map.tryFind "a" m` | `Some 1` | `Some 1` |
| `let s = Set.union (Set.singleton 1) (Set.singleton 2)` | `Set<int>` containing `1` and `2` | same |
| `if Map.containsKey k m then Map.find k m else 0` | accepted: branch premise proves `Map.containsKey k m` | refused (no `Map.find`; write `match Map.tryFind k m with ...`) |
| `Map.find k m` (with nothing proved about `k` in `m`) | refused at compile time (`required` obligation unproved) | refused (no `Map.find` in scope) |
| `Map.empty<int -> int, int>` | refused: `int -> int` lacks `'K : comparison` (set 75) | refused |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `Map<'K, 'V>` and `Set<'T>` updates are persistent (path-copying fresh arena nodes); existing nodes and the offset-`0` sentinel are never mutated in place | `rule.map.supplied`, `rule.set.supplied`, and `rule.map-and-set.sentinel-zero` |
| Both `Map.empty` and `Set.empty` share the same all-zero arena floor sentinel at offset `0` (`VC-RO`, `CCS8020`) | `rule.map-and-set.sentinel-zero` and set 145 |
| Under Option 2 (omitting `Map.find`), `rule.map.find.partial` and `rule.map.find.required` are removed under Invariant 8 | Invariant 8 |

**Four calls I made.**

1. **Keep `Map.find` strictly as a `required` proof-gated partial operation (`Map.containsKey k m`), resolving `map-representation.md` line 224's clash with sets 13 and 181.** This was the question of the set, and it is decided so, mirroring set 187's decision on `Option.get` (`if Option.isSome o then Option.get o`).
2. **Require `'K : comparison` on `Map<'K, 'V>` and `'T : comparison` on `Set<'T>`** (set 75), matching the AVL ordering invariants of both chapters.
3. **Enter `term.map` and `term.set` under a new section `sec.expressions.map-and-set`** in `ch.expressions` right after `sec.expressions.sequences`.
4. **No new diagnostics needed:** reuses `term.partial` (set 32), `term.enforcement.static.required` (set 13), and `CCS8020` (set 145).

**The alternative, not chosen.** Omit `Map.find` completely from Clef under Invariant 8, keeping `Map.tryFind : 'K -> Map<'K, 'V> -> Option<'V>` as the sole key-lookup operation (avoiding both runtime failure and double-traversal `if Map.containsKey k m then Map.find k m` patterns).

**Left to later sets.**

- `Map.map`, `Map.filter`, `Map.change`, `Map.count`, `Set.count`, `Set.minElement`, `Set.maxElement`, and `Map.[k]` indexer syntax (if desired). *`Map.{map,filter,change,count}` and `Set.{count,minElement,maxElement}` settled 2026-12-16 by set 237.*
- Structural equality and lexicographical ordering of `Map<'K, 'V>` and `Set<'T>` values.

**Found in the chapters, not resolved.**

- **`map-representation.md` line 224 describes `Map.find`'s `None` arm as a runtime precondition failure ("not a design-time obligation"),** conflicting with set 13 (all partial operations are `required` compile-time proofs) and set 181 (no runtime panic/exception primitive).
- **Both `map-representation.md` §3.1 and `set-representation.md` §3.1 list `empty` with signature `unit -> Map<'K, 'V>` / `unit -> Set<'T>`**, whereas F# defines `Map.empty` and `Set.empty` as generic values (pure under set 135).

:::add{key=sec.expressions.map-and-set kind=section parent=ch.expressions after=sec.expressions.sequences}
# Maps and sets
Persistent immutable arena-backed AVL `Map<'K, 'V>` and `Set<'T>` collections.
:::

:::add{key=term.map kind=term parent=sec.expressions.map-and-set forms="map,maps,Map"}
# map
A persistent immutable key-value collection `Map<'K, 'V>` backed by an arena-placed AVL tree ordered by [ordering][term.comparison.ordering] on `'K`, with structural sharing and zero null links.
:::

:::add{key=term.set kind=term parent=sec.expressions.map-and-set after=term.map forms="set,sets,Set"}
# set
A persistent immutable element collection `Set<'T>` backed by an arena-placed AVL tree ordered by [ordering][term.comparison.ordering] on `'T`, omitting the map value slot, with structural sharing and zero null links.
:::

:::add{key=rule.map.supplied kind=rule parent=sec.expressions.map-and-set keyword=SHALL binds=term.party.implementation
       subject=term.map outcome=term.scope}
The implementation SHALL supply in [scope][term.scope] the persistent immutable [map][term.map] type `Map<'K, 'V>` requiring `'K : comparison` together with the total `Map` module operations `empty`, `isEmpty`, `tryFind`, `containsKey`, `add`, `remove`, `toList`, `toSeq`, `keys`, `values`, `fold`, `iter`, `forall`, `exists`, `ofList`, `ofSeq`, and `ofArray`.
:::

:::add{key=rule.set.supplied kind=rule parent=sec.expressions.map-and-set keyword=SHALL binds=term.party.implementation
       subject=term.set outcome=term.scope}
The implementation SHALL supply in [scope][term.scope] the persistent immutable [set][term.set] type `Set<'T>` requiring `'T : comparison` together with the total `Set` module operations `empty`, `isEmpty`, `singleton`, `contains`, `isSubset`, `isSuperset`, `add`, `remove`, `union`, `intersect`, `difference`, `toList`, `toSeq`, `toArray`, `fold`, `iter`, `forall`, `exists`, `ofList`, `ofSeq`, and `ofArray`.
:::

:::add{key=rule.map-and-set.sentinel-zero kind=rule parent=sec.expressions.map-and-set keyword=SHALL binds=term.party.implementation
       subject=term.map outcome=term.region}
The implementation SHALL represent `Map.empty` and `Set.empty` as the zero-allocation, [ReadOnly][term.access-kind.read-only] immutable sentinel at offset `0` (the arena floor) of any hosting [memory region][term.region] with `height = 0` and no null links, testing emptiness by `height = 0` (`index = 0`) and never mutating the sentinel in place.
:::

:::add{key=rule.map.find.partial kind=rule parent=sec.expressions.map-and-set keyword=SHALL binds=term.party.implementation
       subject=term.partial}
The implementation SHALL supply `Map.find : 'K -> Map<'K, 'V> -> 'V` as a [partial][term.partial] operation that gives the associated value where `Map.containsKey k m` holds and has no value where `k` is absent from `m`.
:::

:::add{key=rule.map.find.required kind=rule parent=sec.expressions.map-and-set keyword=SHALL binds=term.party.implementation
       subject=term.partial outcome=term.enforcement.static.required}
The implementation SHALL enforce the key-presence [obligation][term.obligation] of `Map.find` as a [required proof][term.enforcement.static.required], permitting no unchecked absent-key lookup or runtime exception.
:::
