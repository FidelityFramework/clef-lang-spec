---
key: spine-0224
title: Spine 224: use / Dispose member contract, noCopy compatibility, borrow coupling, and use!
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-15:** Option 1 — refuse manual calls to `x.Dispose ()` inside the body `e2` of `use x = e1 in e2` at compile time (`diag.use.manual-dispose`), guaranteeing single deterministic release at scope exit, alongside `Dispose` + `noCopy` in-place invocation, derived borrow/view non-escape (`CLEF4016`), and `use!` in computation expressions. The project owner's words: `"1"`. The alternative considered was permitting manual `x.Dispose ()` inside `use` (requiring idempotent `Dispose` implementations as in F#/.NET). Set 144 is updated the same day. The other calls in this set are proposals in their wording.

Closes the three deferred items in set 144 (`0144-use-binding.md` lines 72–74) by connecting deterministic `use` disposal directly to members (set 146), `noCopy` structs (set 142), borrowed references and views (sets 60 and 168), and computation expressions (set 164):
- **`Dispose` member contract & `noCopy` compatibility:** Any type definition declaring an instance member `member this.Dispose () : unit` (set 146) — or a compiler-tracked region/resource cleanup — satisfies set 144's `rule.use.requires-disposable`. At scope exit, `use` invokes `Dispose ()` in place on the bound storage without copying `x`, so `struct, noCopy` resource handles (set 142) work natively in `use x = acquire () in ...` without triggering `diag.no-copy.implicit-copy`.
- **Derived borrow & view lifetime coupling:** Any `byref`, `inref`, `outref` (set 168), or `View` (set 60) derived from a `use`-bound resource `x` is bounded by the body `e2` of `use x = e1 in e2` and cannot escape `e2` or outlive `x`'s disposal point (`diag.use.escapes-scope` / `CLEF4016`).
- **`use!` inside computation expressions:** Inside a computation expression `builder { ... }` (set 164), `use! x = e1; rest` elaborates via `builder.Bind` and `builder.Using` (passing `x` and the continuation `fun x -> rest`), running `x`'s cleanup deterministically when the continuation completes and refusing escape of `x` or views/borrows derived from `x` out of the continuation.

Clef refuses manual calls to `x.Dispose ()` inside the body `e2` of `use x = e1 in e2` at compile time (`diag.use.manual-dispose`) — preventing accidental double-disposal or use-after-dispose before deterministic scope exit, matching Clef's single-release discipline in set 201 (`PlatformDescriptor` / `ResourceDescriptor`).

```
use / Dispose contract (closing set 144 lines 72–74)
├─ Dispose member & noCopy       member this.Dispose () : unit satisfies rule.use.requires-disposable;
│                                invoked in place without copying, so struct + noCopy handles work natively
├─ derived borrow/view coupling  any byref/inref/outref/View derived from use-bound x cannot outlive e2 (CLEF4016)
├─ use! in computation exprs     elaborates via builder.Bind + builder.Using; deterministic cleanup on continuation exit
└─ manual x.Dispose () in use    refused at compile time (single deterministic release at scope exit; decided 2026-12-15)
```

Where each entry comes from: `expressions.md`, "Deterministic Disposal Expressions" (lines 2340–2366); `computation-expressions.md` §§1–4 (lines 19, 68, 94, 158); sets 60, 142, 144, 146, 164, 168, and 201.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Which user types qualify for `use x = e1 in e2`, and do `noCopy` structs work? | Any type declaring `member this.Dispose () : unit` (or compiler-tracked cleanup); `use` invokes `Dispose ()` in place without copying, so `struct, noCopy` resource handles work directly | `rule.use.dispose-member-and-no-copy` |
| May a `View`, `byref`, `inref`, or `outref` derived from a `use`-bound resource `x` escape `e2`? | No, refused at compile time (`diag.use.escapes-scope` / `CLEF4016`) | `rule.use.derived-borrow-no-escape` |
| How does `use! x = e1; rest` work inside a computation expression? | Elaborates via `builder.Bind` and `builder.Using` with deterministic cleanup when the continuation finishes (forbidding escape of `x` or derived borrows/views past the continuation) | `rule.ce.use-bang` |
| May a program manually call `x.Dispose ()` inside the body `e2` of `use x = e1 in e2`? | No, refused at compile time (`diag.use.manual-dispose`) so cleanup runs exactly once at scope exit (decided 2026-12-15) | `rule.use.no-manual-dispose` |

**In a program.**

```clef
type FileHandle : struct, noCopy =
    { Fd: int }
    member this.ReadView () : View<int> = ...
    member this.Dispose () : unit = closeFd this.Fd
```

| Written | Outcome |
|---|---|
| `use f = openFile "a.txt" in readHeader &f` | accepted: `f` is `struct, noCopy`; `f.Dispose ()` runs in place at scope exit |
| `use f = openFile "a.txt" in f.ReadView ()` | refused (`CLEF4016`): `View` derived from `f` escapes `f`'s disposal scope |
| `use f = openFile "a.txt" in f.Dispose (); readHeader &f` | refused (`diag.use.manual-dispose`): prevents use-after-dispose & double-dispose |
| `ResultCe { use! f = tryOpen "a.txt"; return readHeader &f }` | accepted: elaborates via `Bind` + `Using`, disposes `f` on continuation exit |
| `let f = openFile "a.txt" in let r = readHeader &f in f.Dispose (); r` | accepted: explicit `let` (not `use`) allows manual `f.Dispose ()` |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `use` owns `x`'s single deterministic release; callers who want early manual release either nest a narrower `use` block (`let r = (use f = openFile ... in readHeader &f) in ...`) or bind with `let` and call `f.Dispose ()` explicitly | `rule.use.no-manual-dispose` and set 144 |
| Passing `&f` to `inref<FileHandle>` or `byref<FileHandle>` inside `e2` works cleanly because `&f` cannot escape `e2` (set 168) and `f.Dispose ()` runs only after `e2` finishes | `rule.use.derived-borrow-no-escape` and set 168 |
| No `IDisposable` interface or virtual dispatch is needed: `Dispose` resolves statically to the concrete type's member (set 146) or static member constraint (set 153) | sets 146 and 153 |

**Three calls I made.**

1. **Refuse manual `x.Dispose ()` inside the body of `use x = e1 in e2` (`diag.use.manual-dispose`).** Confirmed 2026-12-15. In F#/.NET, `IDisposable.Dispose()` must be written idempotently (with a mutable `disposed` flag checked on every method) largely because calling `x.Dispose()` inside `use x` is allowed and triggers a second `Dispose()` at scope exit. In Clef — where `noCopy` structs and low-level handles wrap native file descriptors or hardware grants with zero hidden flag overhead — forbidding manual `x.Dispose ()` inside `use` guarantees single-release soundness statically, while narrow lexical `use` scopes cleanly handle early release.
2. **Tie `use`-derived `View` and `byref`/`inref`/`outref` escape directly to `diag.use.escapes-scope` (`CLEF4016`, set 144)** rather than adding a redundant escape diagnostic.
3. **Enter `rule.ce.use-bang` under `sec.expressions.computation-expressions` (set 164)** so `use!` is anchored alongside `let!`, `and!`, `yield`, and `while!` (`0147`, `0164`).

**The alternative, not chosen.** Allow manual `x.Dispose ()` inside `use x = e1 in e2` (removing `diag.use.manual-dispose` and `rule.use.no-manual-dispose` under Invariant 8), matching F#/.NET semantics and requiring every `Dispose ()` implementation to be idempotent when called twice.

**Left to later sets.**

- Fractional permission splitting on `use` / `use!` resources across concurrent `and!` arms (`0164-computation-expressions.md` line 88: `CCS8471`, `CCS8472`).

**Found in the chapters, not resolved.**

- **`expressions.md` lines 2340–2366** specifies deterministic `use` lowering via `Dispose : unit -> unit` without stating whether manual `x.Dispose ()` inside `e2` is permitted or forbidden.

:::add{key=diag.use.manual-dispose kind=diagnostic parent=sec.expressions.definitions code=CLEF4061}
# manual Dispose inside a use binding
A program manually invokes `Dispose` on a resource owned by an enclosing `use` binding before deterministic scope exit.
:::

:::add{key=rule.use.dispose-member-and-no-copy kind=rule parent=sec.expressions.definitions keyword=SHALL binds=term.party.implementation
       subject=term.expression.definition.use}
The implementation SHALL treat any [type definition][term.type.definition] declaring an [instance member][term.member.instance] `member this.Dispose () : unit` (as well as any compiler-tracked region or resource cleanup) as having a statically known disposal cleanup for a [use binding][term.expression.definition.use], invoking `Dispose ()` in place on the bound storage without copying so types carrying the [noCopy trait][term.type-trait.no-copy] are admitted directly.
:::

:::add{key=rule.use.derived-borrow-no-escape kind=rule parent=sec.expressions.definitions keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.definition.use raises=diag.use.escapes-scope}
A program SHALL NOT let a [view][term.view] or a `byref`, `inref`, or `outref` produced from a [borrow expression][term.expression.borrow] over a [use binding][term.expression.definition.use] `use x = e1 in e2` escape `e2` or outlive the disposal of `x`.
:::

:::add{key=rule.use.no-manual-dispose kind=rule parent=sec.expressions.definitions keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.definition.use raises=diag.use.manual-dispose}
A program SHALL NOT manually invoke `x.Dispose ()` within the body `e2` of a [use binding][term.expression.definition.use] `use x = e1 in e2`.
:::

:::add{key=rule.ce.use-bang kind=rule parent=sec.expressions.computation-expressions keyword=SHALL binds=term.party.implementation
       subject=term.expression.computation}
Where `use! x = e1; rest` appears inside a [computation expression][term.expression.computation], the implementation SHALL elaborate it through the builder's `Bind` and `Using` operations so `x`'s disposal cleanup runs deterministically when the continuation completes, forbidding `x` or any [view][term.view] or [borrow expression][term.expression.borrow] derived from `x` from escaping that continuation.
:::
