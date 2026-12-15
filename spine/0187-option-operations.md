---
key: spine-0187
title: Spine 187: Option operations and Option.get
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** Clef supplies the 19 total `Option.*` operations plus proof-gated `Option.get : Option<'T> -> 'T` enforced as a `required` compile-time proof (`Option.isSome o`, set 13), and keeps the JSIR `Option` erasure soundness rule. The project owner's words: "1". The alternative considered was omitting `Option.get` under Invariant 8. Set 58 is updated the same day. The other calls in this set are proposals in their wording.

The companion to set 181 (`Result` operations), closing the remaining half of set 58 line 64 ("The functions `Option.map`, `Option.bind`, `Result.map` and the rest"). `option-operations-representation.md` specifies Clef's native **`Option` module operations** as Baker-decomposed pattern matches over inline stack-allocated tagged values (`None = 0`, `Some = 1`, zero heap allocation on native targets, and provable `undefined` erasure on JSIR only when `undefined` cannot denote a `Some` payload). Every `Option.*` operation obeys default demand and sharing (set 29): tag discrimination never forces unused callbacks, thunks (`Option.defaultWith : (unit -> 'a) -> Option<'a> -> 'a`), or unselected payloads. Under Invariant 8, F#'s CLR-interop `toNullable` and `ofNullable` are not entered (Clef has no `Nullable` or `null`). That leaves the single crisp safety question on **`Option.get : Option<'T> -> 'T`**: `option-operations-representation.md` line 66 states that `Option.get` projects the payload strictly under an established same-value `Some` premise (no unchecked absent-payload read) — should Clef **include `Option.get` as a partial operation enforced as a `required` compile-time proof** (`Option.isSome o` proved statically, per set 13), or **omit `Option.get` completely under Invariant 8** (always extracting via pattern matching, `Option.defaultValue`, or `Option.defaultWith`)?

```
Option<'T> operations (stack-allocated tagged union None=0 / Some=1; zero null)
├─ total operations              isSome, isNone, map, map2, map3, bind, flatten,
│                                defaultValue, defaultWith, orElse, orElseWith,
│                                fold, foldBack, filter, exists, forall, iter, toList, toArray
├─ demand discipline             tag-only discrimination; unused callbacks, thunks & payloads stay deferred
├─ excluded (Invariant 8)        toNullable, ofNullable (no Nullable / null in Clef)
└─ Option.get : Option<'T> -> 'T
   ├─ partial operation with required compile-time proof (Option.isSome o, set 13)   (decided)
   └─ or omitted from Clef under Invariant 8 (use match / defaultValue / defaultWith) (not chosen)
```

Where each entry comes from: `option-operations-representation.md` §§1–4; sets 13, 29, 58, and 181.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Which total `Option` module operations does Clef supply? | `isSome`, `isNone`, `map`, `map2`, `map3`, `bind`, `flatten`, `defaultValue`, `defaultWith`, `orElse`, `orElseWith`, `fold`, `foldBack`, `filter`, `exists`, `forall`, `iter`, `toList`, and `toArray` | `rule.option.operations.supplied` |
| Do `Option` operations force unused callbacks, thunks, or unselected payloads? | No: tag-only discrimination leaves unused callbacks, fallbacks, thunks, and payloads deferred (explicit `eager` operands still force at the application frontier) | `rule.option.operations.deferred-operands` |
| Is `Option.get : Option<'T> -> 'T` supplied, and how is it checked? | Yes, as a partial operation defined only where its argument is `Some`, enforced as a `required` compile-time proof (set 13; never an unchecked absent-payload read) (decided) | `rule.option.get.partial`, `rule.option.get.required` |
| May `Option<'T>` be erased to `undefined` on the JSIR target? | Only where the implementation proves at compile time that `undefined` cannot denote a `Some` payload (nested options reify any level the proof cannot discharge) | `rule.option.jsir-erasure-sound` |

**In a program.**

```clef
let safeHead (o: Option<int>) =
    if Option.isSome o then Option.get o else 0
```

| Written | Gives |
|---|---|
| `Option.map (fun x -> x + 1) (Some 41)` | `Some 42` |
| `Option.map expensiveFn None` | `None` (`expensiveFn` is never demanded) |
| `Option.defaultValue (expensive ()) (Some 7)` | `7` (`expensive ()` is never demanded) |
| `Option.defaultWith (fun () -> compute ()) (Some 7)` | `7` (thunk is never invoked; contrast `Result.defaultWith` which receives the error payload) |
| `Option.isSome (Some (expensive ()))` | `true` (demands only the case tag, not `expensive ()`) |
| `if Option.isSome o then Option.get o else 0` | accepted under Option 1: branch premise proves `Some` |
| `Option.get o` (with nothing proved about `o`) | refused under Option 1 (unproved `required` obligation); refused under Option 2 (no `Option.get` in scope) |
| `Option.get None` | refused at compile time under both options |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `Option.toNullable` and `Option.ofNullable` are not in Clef and get no entry | Invariant 8 (no `null` or CLR `Nullable<'T>`) |
| `Option.forall p None` is `true` (vacuous truth) and `Option.exists p None` is `false`, without demanding `p` | `rule.option.operations.supplied` and `rule.option.operations.deferred-operands` |
| `Option.get` can never crash or throw at run time because every call is proved `Some` at compile time | `rule.option.get.required` and set 13 |
| Under Option 2 (dropping `Option.get`), `rule.option.get.partial` and `rule.option.get.required` are removed under Invariant 8 | Invariant 8 |

**Four calls I made.**

1. **Keep `Option.get` as a partial operation with a `required` compile-time proof (`Option.isSome o`), matching `option-operations-representation.md` line 66 and set 13.** This was the question of the set, and it is decided so. In F#, `Option.get` is infamous for throwing `ArgumentException` on `None`; in Clef's proof-carrying model it is 100% safe because unproved calls are rejected at compile time (just like `arr.[i]` or `x / y`).
2. **Exclude `toNullable` and `ofNullable` from `rule.option.operations.supplied` under Invariant 8** (`option-operations-representation.md` line 77 still lists them from F#).
3. **Include the JSIR `Option` erasure soundness rule** (`option-operations-representation.md` §2.1, left open by set 180).
4. **No new term or diagnostic needed:** reuses `term.partial` (set 32) and `term.enforcement.static.required` (set 13).

**The alternative, not chosen.** Omit `Option.get` completely from Clef under Invariant 8 — every payload extraction from `Option<'T>` is written via `match` (which binds the payload directly without a separate `isSome` + `get` pair), `Option.defaultValue`, or `Option.defaultWith`.

**Left to later sets.**

- `Option.count`, `Option.toSeq`, `Option.ofObj` (not listed in `option-operations-representation.md` §3.2; `ofObj` is excluded because Clef has no `null`).

**Found in the chapters, not resolved.**

- **`option-operations-representation.md` line 77 lists `toNullable` and `ofNullable`** inherited from F#'s `Option` module, even though Clef has no `Nullable<'T>` or `null` (`CCS8010`).
- **`option-operations-representation.md` line 66 specifies `Option.get` strictly under an established same-value `Some` premise,** matching Option 1.

:::add{key=rule.option.operations.supplied kind=rule parent=sec.expressions.option-and-result keyword=SHALL binds=term.party.implementation
       subject=term.type.definition.union outcome=term.scope}
The implementation SHALL supply in [scope][term.scope] the total `Option` module operations `isSome`, `isNone`, `map`, `map2`, `map3`, `bind`, `flatten`, `defaultValue`, `defaultWith`, `orElse`, `orElseWith`, `fold`, `foldBack`, `filter`, `exists`, `forall`, `iter`, `toList`, and `toArray`, decomposed over the `None` and `Some` cases of `Option<'T>`.
:::

:::add{key=rule.option.operations.deferred-operands kind=rule parent=sec.expressions.option-and-result keyword="SHALL NOT" binds=term.party.implementation
       subject=term.demand}
When any `Option` module operation is [demanded][term.demand], the implementation SHALL NOT force unused callbacks, fallback values, `defaultWith` thunks, or unselected payloads beyond inspecting the input `Option`'s case tag.
:::

:::add{key=rule.option.get.partial kind=rule parent=sec.expressions.option-and-result keyword=SHALL binds=term.party.implementation
       subject=term.partial}
The implementation SHALL supply `Option.get : Option<'T> -> 'T` as a [partial][term.partial] operation that gives the carried payload where its argument is `Some` and has no value where its argument is `None`.
:::

:::add{key=rule.option.get.required kind=rule parent=sec.expressions.option-and-result keyword=SHALL binds=term.party.implementation
       subject=term.partial outcome=term.enforcement.static.required}
The implementation SHALL enforce the `Some` [obligation][term.obligation] of `Option.get` as a [required proof][term.enforcement.static.required], permitting no unchecked read of an absent payload.
:::

:::add{key=rule.option.jsir-erasure-sound kind=rule parent=sec.expressions.option-and-result keyword="SHALL NOT" binds=term.party.implementation
       subject=term.type.definition.union cond=term.setting.compilation.target.jsir}
On the [JSIR compilation target][term.setting.compilation.target.jsir], the implementation SHALL NOT erase `Option<'T>` (`None` as `undefined`, `Some x` as `x`) unless it proves at compile time that `undefined` cannot denote a `Some` payload at that instantiation.
:::
