---
key: spine-0144
title: Spine 144: the use binding
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** a `use`-bound resource is refused at compile time if it escapes its scope. The project owner's words: "1". The alternative considered was F#'s rule (pure sugar with no escape check). The other calls in this set are proposals in their wording.

The hundred-and-fifteenth set of the expression layer. Set 35 entered `let` definition expressions and left `use`. In Clef (`expressions.md` lines 2340–2366), `use x = e1 in e2` binds a resource and runs its cleanup deterministically when control leaves `e2` — with no `try/finally` and no null checks, because Clef has neither exceptions nor null. This set enters the `use` binding and settles whether a `use`-bound resource is forbidden from escaping its scope (preventing use-after-dispose).

```
use binding                use x = e1 in e2
├─ form                    binds a single name; not generalized; has an effect
├─ evaluation              demands e1, then demands e2 to result r, then runs x's cleanup, then gives r
├─ nested use              disposed in reverse (LIFO) order: inner scope exits before outer
├─ disposable type         type of x must have a statically known cleanup (Dispose : unit -> unit)
└─ escaping x out of e2    let bad () = use f = openFile () in f
                           let bad2 () = use f = openFile () in fun () -> read f
   ├─ refused at compile time: prevents use-after-dispose                                  (decided)
   └─ or not tracked by use (F#'s rule: pure sugar for let x = e1 in let r = e2 in dispose x; r) (not chosen)
```

Where each entry comes from: the decision; `expressions.md`, "Deterministic Disposal Expressions" (lines 2340–2366); sets 29, 31, 35, 40 and 112.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is a `use` binding? | A definition expression `use x = e1 in e2` that disposes `x` deterministically when `e2` finishes | `term.expression.definition.use` |
| What order does it evaluate in? | Demands `e1`, then `e2` to `r`, then runs the cleanup of `x`, and gives `r` | `rule.use.demand-and-dispose` |
| What type must `e1` have? | A type with a statically known cleanup (`Dispose : unit -> unit` or compiler-tracked resource cleanup) | `rule.use.requires-disposable` |
| Is `x` generalized? | No | `rule.use.not-generalized` |
| May `x` escape `e2` (be returned or captured in a value/function that outlives `e2`)? | No, refused at compile time (decided) | `rule.use.no-escape` |

**In a program.**

| Written | Gives |
|---|---|
| `use f = File.openText "a.txt" in readLine f` | opens `f`, reads the line, disposes `f`, returns the line |
| `use a = openA () in use b = openB () in work a b` | opens `a`, opens `b`, runs `work a b`, disposes `b`, then disposes `a` |
| `use n = 42 in n + 1` | refused: `int` has no disposal action |
| `use f = File.openText "a.txt" in f` | refused: `f` escapes its `use` scope after disposal |
| `use f = File.openText "a.txt" in fun () -> readLine f` | refused: closure captures `f` past disposal |
| `use f = File.openText "a.txt" in let g () = readLine f in g ()` | accepted: `g` does not outlive the `use` scope |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| A `use` binding always has an effect, so it cannot appear in a contract context | disposing runs an effect (set 31) |
| `e1` is evaluated eagerly when the `use` binding is reached, even if `e2` never reads `x` | `rule.use.demand-and-dispose` (same as `let mutable` in set 40) |
| Disposal needs no `try/finally` and no null check | Clef has no exceptions and no null |
| Nested `use` bindings always dispose in reverse order of acquisition | `use a = e1 in (use b = e2 in body)` finishes the inner `use` before the outer `use` runs its cleanup |

**Five calls I made.**

1. **Forbid a `use`-bound resource from escaping its scope.** This was the question of the set, and it is decided so. Returning `f` (or a closure capturing `f`) past `f.Dispose()` is a guaranteed use-after-dispose bug. Preventing escape at compile time matches Clef's region/lifetime discipline.
2. **Eager evaluation of `e1`.** Even if `e2` never references `x` (e.g., `use _guard = acquireLock () in work ()`), `e1` must run before `e2` and its cleanup must run after `e2`.
3. **Single name only, not generalized.** Matches `expressions.md` line 2352 ("Only one value may be defined by a deterministic disposal expression, and the definition is not generalized").
4. **Keep the disposal capability abstract until members are entered.** The chapter specifies a statically known `Dispose : unit -> unit` member (or compiler-tracked region/resource cleanup hook); exact member syntax comes with the members set.
5. **Two diagnostics with names and no codes,** for a non-disposable type in `use` and for a `use`-bound resource escaping its scope.

**The alternative, not chosen.** Follow F#'s rule: `use x = e1 in e2` is purely syntactic sugar for `let x = e1 in let r = e2 in x.Dispose (); r`, with no escape check in `use` itself (leaving lifetime/escape safety to region analysis in the representation layer, or permitting returning a disposed handle).

**Left to later sets.**

- `Dispose : unit -> unit` member syntax, with members. *Settled 2026-12-15 by set 224 (instance `member this.Dispose () : unit` invoked in place without copying, admitting `noCopy` structs; manual `x.Dispose ()` inside `use` refused).*
- `use!` inside computation expressions. *Settled 2026-12-15 by set 224 (`Bind` + `Using` with deterministic continuation-exit cleanup).*
- Region/lifetime interaction when a `use` resource is lent via `inref` or `View`. *Settled 2026-12-15 by set 224 (derived borrows/views bounded by `e2`, `CLEF4016` on escape).*

**Found in the chapters, not resolved.**

- **The chapter gives the exact deterministic lowering without `try/finally`.** `expressions.md` lines 2352–2365: "When control exits the lexical scope of `expr2`, the cleanup action is emitted deterministically along every scope exit path without exception unwinding or null checks."
- **The chapter does not state an explicit escape rule for `use`,** though `memory-regions.md` forbids values from outliving their owning region.

:::add{key=term.expression.definition.use kind=term parent=term.expression.definition after=term.expression.definition.inline forms="use binding,use bindings"}
# use binding
A [definition expression][term.expression.definition] `use x = e1 in e2` that binds `x` to a resource and runs its cleanup deterministically when `e2` finishes.
:::

:::add{key=diag.use.not-disposable kind=diagnostic parent=sec.expressions.definitions code=CLEF4017}
# type in a use binding has no cleanup
The defining expression of a `use` binding has a type with no statically known disposal cleanup.
:::

:::add{key=diag.use.escapes-scope kind=diagnostic parent=sec.expressions.definitions after=diag.use.not-disposable code=CLEF4016}
# use-bound resource escapes its scope
A name bound by `use` escapes the body of the `use` binding, outliving its disposal.
:::

:::add{key=rule.use.demand-and-dispose kind=rule parent=sec.expressions.definitions keyword=SHALL binds=term.party.implementation
       subject=term.expression.definition.use}
Where the [value][term.value] of a [use binding][term.expression.definition.use] `use x = e1 in e2` is [demanded][term.demand], the implementation SHALL demand `e1`, then demand `e2` with `x` naming that value, then run the disposal cleanup of `x`, and then give the value of `e2`.
:::

:::relate{from=rule.use.demand-and-dispose kind=exception_to to=rule.demand.not-evaluated-for-being-bound}
:::

:::add{key=rule.use.requires-disposable kind=rule parent=sec.expressions.definitions keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.definition.use raises=diag.use.not-disposable}
A program SHALL NOT write a [use binding][term.expression.definition.use] `use x = e1 in e2` where the [static type][term.type.static] of `e1` has no statically known disposal cleanup.
:::

:::add{key=rule.use.not-generalized kind=rule parent=sec.expressions.definitions keyword="SHALL NOT" binds=term.party.implementation
       subject=term.expression.definition.use}
The implementation SHALL NOT apply [generalization][term.generalization] to a [use binding][term.expression.definition.use].
:::

:::add{key=rule.use.no-escape kind=rule parent=sec.expressions.definitions keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.definition.use raises=diag.use.escapes-scope}
A program SHALL NOT let the name bound by a [use binding][term.expression.definition.use] `use x = e1 in e2` escape `e2` as its result, inside a value returned from `e2`, or captured in a function that outlives `e2`.
:::
