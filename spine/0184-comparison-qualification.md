---
key: spine-0184
title: Spine 184: Comparison case qualification
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** `Comparison` (`Less | Equal | More`) keeps `requireQualifiedAccess` — its cases must always be written qualified as `Comparison.Less`, `Comparison.Equal`, and `Comparison.More`, even when the type is already known (confirming set 94). The project owner's words: "1". The alternative considered was dropping `requireQualifiedAccess` from `Comparison` so bare `Less`, `Equal`, and `More` are in scope. The other calls in this set are proposals in their wording.

A focused confirmation set closing an open side-call from set 94. In set 94 (`0094-compare.md`), the project owner decided that `compare` returns a struct union rather than an integer and asked: *"Can't it be `Comparison.Less`, `Comparison.Equal` and `Comparison.More`?"*. Set 94 entered `type Comparison : struct, requireQualifiedAccess = Less | Equal | More`. By decision here, `requireQualifiedAccess` on `Comparison` is explicitly confirmed: bare `Less`, `Equal`, and `More` are refused everywhere, including inside `match compare a b with`.

```
type Comparison : struct, ... = Less | Equal | More           (set 94)
├─ with requireQualifiedAccess (current set 94)
│  ├─ Comparison.Less / Comparison.Equal / Comparison.More    accepted everywhere
│  ├─ bare Less / Equal / More (even in match compare a b)    refused (diag.require-qualified-access.case-alone)  (decided)
│  └─ user's own union case named Less / Equal / More         never collides with Comparison
└─ without requireQualifiedAccess
   └─ bare Less / Equal / More AND Comparison.Less ...        both accepted; user cases shadow Comparison's       (not chosen)
```

Where each entry comes from: the decision; sets 74, 94, 138, and 152.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Must `Comparison`'s cases (`Less`, `Equal`, `More`) be written qualified even when the expected or scrutinee type is already known to be `Comparison`? | Yes: `Comparison` carries `requireQualifiedAccess`, so bare `Less`, `Equal`, and `More` are refused even in `match compare a b with` (decided) | `rule.comparison-union.cases-always-qualified` |

**In a program.**

```clef
match compare a b with
| Comparison.Less  -> -1
| Comparison.Equal -> 0
| Comparison.More  -> 1
```

| Written | Gives (Option 1: `requireQualifiedAccess`) | Gives (Option 2: bare allowed) |
|---|---|---|
| `Comparison.Less` | accepted (`Comparison`) | accepted (`Comparison`) |
| `match compare a b with \| Comparison.Less -> ...` | accepted | accepted |
| `match compare a b with \| Less -> ...` | refused (`diag.require-qualified-access.case-alone`) | accepted |
| `static member CompareTo (a: T, b: T) = Equal` (set 152) | refused: must write `Comparison.Equal` | accepted |
| `type Size = Less \| More` in a user module | never collides with `Comparison` | shadows `Comparison`'s bare `Less` and `More` |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `Comparison`'s three case names are `Less`, `Equal`, and `More` (never `Greater`), ordered `Less < Equal < More` | set 94 (`rule.comparison-union.supplied`) |
| `static member CompareTo` for `customComparison` (set 152) returns `Comparison` and follows whatever qualification rule is decided here | set 152 and this set |
| Under Option 1, set 94's `rule.comparison-union.supplied` stands unchanged and is explicitly confirmed | set 94 |
| Under Option 2, `requireQualifiedAccess` is removed from `rule.comparison-union.supplied` in set 94 | set 94 |

**Two calls I made.**

1. **Drafted keeping `requireQualifiedAccess` on `Comparison` (`Comparison.Less`, `Comparison.Equal`, `Comparison.More` required everywhere, even when the type is known).** This is the question of the set. `Less`, `Equal`, and `More` are very common English words for user-defined union cases (and `Option`'s `Some`/`None` or `Result`'s `Ok`/`Error` are already bare in global scope); requiring `Comparison.` prevents accidental shadowing and keeps `match compare a b with` self-documenting.
2. **Reuse `diag.require-qualified-access.case-alone` (set 74),** adding no new term or diagnostic.

**The alternative.** Remove `requireQualifiedAccess` from `Comparison` in set 94 so bare `Less`, `Equal`, and `More` are in scope everywhere (matching `None`/`Some` and `Ok`/`Error`), while still allowing qualified `Comparison.Less`, `Comparison.Equal`, and `Comparison.More`.

**Left to later sets.**

- None.

**Found in the chapters, not resolved.**

- **`Comparison` is a Clef spine decision (set 94), not yet written into `clef-lang-spec` chapters** (which still write `compare` returning an integer `-1`/`0`/`1`, noted in set 94 line 96).

:::add{key=rule.comparison-union.cases-always-qualified kind=rule parent=sec.expressions.comparison keyword="SHALL NOT" binds=term.party.program
       subject=term.type.definition.union.case raises=diag.require-qualified-access.case-alone}
A program SHALL NOT write a [case][term.type.definition.union.case] of `Comparison` (`Less`, `Equal`, or `More`) without qualifying it as `Comparison.Less`, `Comparison.Equal`, or `Comparison.More`, even where the expected or scrutinee [static type][term.type.static] is known to be `Comparison`.
:::
