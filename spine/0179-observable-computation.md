---
key: spine-0179
title: Spine 179: Observable<'T>
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** `Observable<'T>` and `Subscription` are compiler-known core language types (enabling observer region placement and `Incremental<'T>` fusion, with no `'T : equality` requirement, matching `observable-computation.md` §1.4). The project owner's words: "1". The alternative considered was keeping `Observable<'T>` in libraries. The other calls in this set are proposals in their wording.

A direct companion to set 149 (`Incremental<'T>`). Set 149 kept `Incremental<'T>` as a compiler-known core language type (demand-driven, dependency-tracked, cutoff-gated, requiring `'T : equality`) and dropped `Cold<'T>` (`unit -> 'T`), leaving **`Observable<'T>`** open. `observable-computation.md` defines `Observable<'T>` as the push-based counterpart to `Incremental<'T>`: a producer-driven stream whose observer callbacks are flat continuations (`val subscribe : ('T -> unit) -> Observable<'T> -> Subscription`), carrying **no `'T : equality` constraint** (no implicit caching, cutoff, or duplicate suppression), delivering every emission in subscription order, returning an owner-scoped `Subscription` handle whose release unsubscribes deterministically without GC/finalization (no `.NET IDisposable`), and refusing `=` / `compare` on `Observable<'T>` handles (matching `seq`, `Lazy`, and `Incremental`). Unlike `Incremental<'T>`, `Observable<'T>` carries no hardware-accelerator target measure; it reaches accelerators by fusing into an `Incremental<'T>` invalidation edge.

```
reactive & deferred core types
├─ Lazy<'T>          evaluates on first force; caches indefinitely; not comparable         (sets 96, 97)
├─ seq<'T>           evaluates body fresh per pull iteration; not comparable               (sets 90, 93)
├─ Incremental<'T>   demand-driven, dependency-tracked cache; requires 'T : equality       (set 149)
└─ Observable<'T>    producer-driven push stream; NO 'T : equality; no implicit cache/cutoff;
                     owner-scoped Subscription with deterministic unsubscribe; not comparable
   ├─ compiler-known core language type (region placement + fusion into Incremental)       (decided)
   └─ library type (not an intrinsic core type; built on callbacks / actors)               (not chosen)
```

Where each entry comes from: the decision; `observable-computation.md` §§1–4; sets 48, 96, 144, 149, and 167.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Is `Observable<T>` a compiler-known core language type? | Yes: a producer-driven push stream paired with an owner-scoped `Subscription` handle (decided) | `term.observable-value`, `term.subscription`, `rule.observable.supplied` |
| Does `Observable<T>` require `'T : equality`? | No: an observable performs no implicit caching or cutoff (unlike `Incremental<T>` in set 149); duplicate suppression is an explicit operator | `rule.observable.no-equality-required` |
| How are emissions delivered? | Unbounded synchronous delivery by default: every active observer continuation receives every emission in subscription order with no implicit coalescing or cutoff | `rule.observable.delivery-unbounded` |
| How does unsubscribing work? | Releasing the owner-scoped `Subscription` handle (or retiring its owning scope/region) unregisters the observer deterministically without GC or finalizers | `rule.observable.subscription-deterministic` |
| May two `Observable<T>` values be compared with `=` or `compare`? | No, refused (matching `seq<T>`, `Lazy<T>`, and `Incremental<T>`) | `rule.comparison.observable-refused` |

**In a program.**

```clef
let onClick : Observable<ClickEvent> = buttonClicks
let sub : Subscription = Observable.subscribe (fun ev -> handleClick ev) onClick
```

| Written | Outcome |
|---|---|
| `Observable<int -> int>` | accepted: `Observable<'T>` requires no `'T : equality` (contrast `Incremental<int -> int>`, refused in set 149) |
| `obs1 = obs2` (two `Observable<int>` values) | refused (`diag.comparison.not-comparable`) |
| `use sub = Observable.subscribe handler stream` | accepted: deterministic unsubscribe on scope exit without GC/finalizers |
| fusing `Observable<Reading>` into `Incremental<Decision>` | compiler fuses subscription into `Incremental`'s invalidation edge without discarding required emissions |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `Observable<'T>` carries no cache, dependency DAG, or cutoff — every emission reaches every active observer unless filtered by an explicit operator | `rule.observable.delivery-unbounded` and `rule.observable.no-equality-required` |
| Records or tuples containing an `Observable<'T>` have no structural equality | sets 48, 54, and `rule.comparison.observable-refused` |
| Observer closures follow region lifetime containment (set 167): an observer cannot stay registered after its captured storage region ends | `rule.observable.subscription-deterministic` and set 167 |
| Because `Observable<'T>` has no `.NET IDisposable` interface, deterministic teardown comes from `Subscription` and `use` (set 144) | `rule.observable.subscription-deterministic` and set 144 |

**Four calls I made.**

1. **Drafted `Observable<'T>` as a compiler-known core language type, matching `observable-computation.md` §1.4.** This is the question of the set. Unlike `Cold<'T>` (which added nothing over `unit -> 'T`), `Observable<'T>` has a full normative chapter, distinct push-continuation semantics, region-inferred flat-closure observer placement, and direct compiler fusion into `Incremental<'T>` invalidation edges.
2. **Explicitly state `rule.observable.no-equality-required`,** highlighting the clean contrast with `Incremental<'T>` (set 149): `Observable<int -> int>` is valid.
3. **Enter `term.subscription` alongside `term.observable-value`** so deterministic owner-scoped teardown is anchored without referencing `.NET IDisposable`.
4. **Reuse `diag.comparison.not-comparable` (set 48)** for comparing `Observable<'T>` handles (no new diagnostic needed).

**The alternative.** Keep `Observable<'T>` out of the core language (Invariant 8): implement push streams in a standard library on top of flat closures, collections, `use`, and actors, keeping `Incremental<'T>` as the sole compiler-intrinsic reactive type.

**Left to later sets.**

- Core `Observable` operator catalogue (`map`, `filter`, `scan`, `distinctUntilChanged`, `merge`, `switch`, `debounce`, `observable-computation.md` §5).
- `Reactive Signals` surface API (`Signal`/`Memo`/`Effect`/`Batch`/`Store` desugaring over `Observable` + `Incremental`, `reactive-signals.md`).
- Re-entrancy and unsubscribe-during-emission rules (`observable-computation.md` §4.3).

**Found in the chapters, not resolved.**

- **`observable-computation.md` §1 table still includes a `Cold<'T>` column,** which set 149 dropped from Clef.
- **`observable-computation.md` §1.1 uses `incremental { let! r = sensorEvents; return decide r }`** to illustrate fusion between `Observable<'T>` and `Incremental<'T>`.

:::add{key=term.observable-value kind=term parent=sec.expressions.lazy after=term.incremental-value forms="observable value,observable values"}
# observable value
A [value][term.value] of a type `Observable<T>`: a producer-driven push stream that invokes registered observer continuations on each emission with no implicit cache or cutoff.
:::

:::add{key=term.subscription kind=term parent=sec.expressions.lazy after=term.observable-value forms="subscription,subscriptions"}
# subscription
An owner-scoped handle returned when subscribing an observer continuation to an [observable value][term.observable-value], whose release deterministically unregisters that observer.
:::

:::add{key=rule.observable.supplied kind=rule parent=sec.expressions.lazy keyword=SHALL binds=term.party.implementation
       subject=term.observable-value outcome=term.type.definition}
The implementation SHALL supply the one-parameter [type definition][term.type.definition] `Observable<'T>` for [observable values][term.observable-value] and the [type definition][term.type.definition] `Subscription` for [subscriptions][term.subscription].
:::

:::add{key=rule.observable.no-equality-required kind=rule parent=sec.expressions.lazy keyword="SHALL NOT" binds=term.party.implementation
       subject=term.observable-value}
The implementation SHALL NOT require the element [static type][term.type.static] `'T` of an [observable value][term.observable-value] `Observable<'T>` to satisfy the [equality constraint][term.constraint.equality].
:::

:::add{key=rule.observable.delivery-unbounded kind=rule parent=sec.expressions.lazy keyword=SHALL binds=term.party.implementation
       subject=term.observable-value}
On each emission of an [observable value][term.observable-value], the implementation SHALL invoke every active observer continuation in subscription order with no implicit caching, cutoff, or coalescing.
:::

:::add{key=rule.observable.subscription-deterministic kind=rule parent=sec.expressions.lazy keyword=SHALL binds=term.party.implementation
       subject=term.subscription}
Where a [subscription][term.subscription] is released or its owning scope or [memory region][term.region] retires, the implementation SHALL unregister the observer deterministically without waiting for garbage collection or finalization.
:::

:::add{key=rule.comparison.observable-refused kind=rule parent=sec.expressions.lazy keyword="SHALL NOT" binds=term.party.program
       subject=term.comparison raises=diag.comparison.not-comparable}
A program SHALL NOT apply a [comparison][term.comparison] to operands whose [static type][term.type.static] is the type of an [observable value][term.observable-value].
:::
