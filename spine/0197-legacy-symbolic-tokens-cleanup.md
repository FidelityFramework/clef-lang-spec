---
key: spine-0197
title: Spine 197: cleanup of the five dead legacy symbolic tokens (keeping :=)
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-15:** drop the five dead legacy symbolic tokens (`'_?'`, `'??'`, `';;'`, `'<@@'`, `'@@>'`) from `gram.symbolic-keyword` in set 16 (and `'<@@'`, `'@@>'` from `gram.quote-op-left` and `gram.quote-op-right` in set 20) under Invariant 8, while **keeping `':='`** in `gram.symbolic-keyword` for ML-style `ref` cell assignment (`counter := !counter + 1`, `native-type-universe.md` §7.1). The project owner's words: "2". The set was drafted dropping `:=` alongside the five dead tokens and rewritten the same day; sets 16 and 20 are updated the same day. The other calls in this set are proposals in their wording.

Completes the symbolic-keyword audit left by set 190. After set 190 removed `[|`, `|]`, `:?>`, `:?`, and `:>` from `gram.symbolic-keyword` in set 16, six legacy F#/OCaml symbolic tokens remained in set 16: **`_?`**, **`??`**, **`;;`**, **`<@@`**, **`@@>`**, and **`:=`** (with `<@@` and `@@>` also in `gram.quote-op-left` / `gram.quote-op-right` of set 20). Auditing all 67 chapters of `clef-lang-spec` shows:
- **`_?` and `??`**: zero constructs anywhere in Clef (1 hit each across all 67 chapters — solely line 396 of `lexical-analysis.md`).
- **`;;`**: zero constructs in Clef — F# interactive / non-lightweight OCaml delimiter (`lexical-filtering.md` line 28); Clef has no non-lightweight syntax mode (set 22).
- **`<@@` and `@@>`**: F# untyped runtime quotations (`op_QuotationUntyped`, `expressions.md` line 2431); set 176 kept strictly `<@ ... @>` as compile-time typed quotation syntax with no runtime `Expr` values.
- **`:=`**: ML-style `ref` cell assignment (`counter := !counter + 1`, `native-type-universe.md` §7.1), retained in `gram.symbolic-keyword` by this decision. (Because `:` is not in `first-op-char` of set 20, keeping `':='` in `gram.symbolic-keyword` is what allows `:=` to lex as a single token.)

```
six remaining legacy tokens in set 16 gram.symbolic-keyword
├─ completely dead across Clef (removed from sets 16 & 20 under Invariant 8)
│  ├─ '_?' and '??'      1 hit in 67 chapters (lexical-analysis.md line 396 only)
│  ├─ ';;'               non-lightweight OCaml / FSI delimiter (no non-lightweight mode, set 22)
│  └─ '<@@' and '@@>'    untyped quotations (set 176 keeps strictly typed '<@ ... @>')
└─ ':='                  ML ref-cell assignment ('counter := !counter + 1', native-type-universe.md §7.1)
   ├─ drop the 5 dead tokens and keep ':=' for ML-style ref-cell assignment               (decided)
   └─ or drop all 6 (including ':='): use 'let mutable' / 'r.contents <- v' only          (not chosen)
```

Where each entry comes from: the decision; `lexical-analysis.md` lines 395–396; `lexical-filtering.md` lines 13–45; `expressions.md` lines 2395–2431; `native-type-universe.md` §7.1 (lines 967–991); sets 16, 20, 22, 40, 55, 176, and 190.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Which quotation delimiters and legacy symbolic tokens remain in `gram.symbolic-keyword`? | Only `<@` and `@>` remain for compile-time typed quotations (set 176), `:=` is kept for ML-style `ref` cell assignment, and the five retired tokens `_?`, `??`, `;;`, `<@@`, and `@@>` are removed from set 16 (and `<@@`, `@@>` from set 20) under Invariant 8 (decided) | `rule.keyword.legacy-symbolic-excluded` |

**In a program.**

| Written | Gives |
|---|---|
| `<@ Platform.hasAvx2 @>` | accepted (compile-time typed quotation, set 176) |
| `<@@ 1 + 1 @@>` | refused: untyped quotations are not in Clef |
| `let x = 1;;` | refused: no `;;` non-lightweight delimiter |
| `counter := !counter + 1` | lexed with `:=` symbolic keyword for `ref` cell assignment (`native-type-universe.md` §7.1) |
| `let mutable counter = 0 in counter <- counter + 1` | accepted (set 40) |
| `counter.contents <- counter.contents + 1` | accepted (mutable record field, set 55) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Removing `_?`, `??`, `;;`, `<@@`, and `@@>` leaves `gram.symbolic-keyword` in set 16 with solely live Clef tokens (the 8 CE bang keywords, delimiters/punctuation, `:=`, and `<@`/`@>`) | Invariant 8 and set 16 |
| Keeping `':='` in `gram.symbolic-keyword` makes `:=` lexable as a single token even though `:` is not in `first-op-char` (set 20) | sets 16 and 20 |
| Sets 16 (`gram.symbolic-keyword`) and 20 (`gram.quote-op-left`, `gram.quote-op-right`) are updated in the same pass | sets 16 and 20 |

**Three calls I made.**

1. **Drop the five dead tokens (`_?`, `??`, `;;`, `<@@`, `@@>`) under Invariant 8 while keeping `:=` for ML-style `ref` cell assignment.** This was the question of the set, and it is decided so, matching `native-type-universe.md` §7.1.
2. **Update `0016-keyword.md` and `0020-operator.md` in the same pass** to remove the five dead tokens cleanly.
3. **Leave the `ref<'T>` record definition and `ref` / `!` / `:=` typing/lifetime rules to a dedicated follow-up set** (building on `native-type-universe.md` §7.1 and set 167 regions).

**The alternative, not chosen.** Drop `:=` alongside the five dead tokens under Invariant 8, using only `let mutable` (set 40) and `r.contents <- v` (set 55) without ML-style `:=`.

**Changed in earlier sets.**

- Set 16: `'_?'`, `'??'`, `';;'`, `'<@@'`, and `'@@>'` are removed from `gram.symbolic-keyword`; `':='` is kept.
- Set 20: `'<@@'` and `'@@>'` are removed from `gram.quote-op-left` and `gram.quote-op-right`.

**Left to later sets.**

- `ref<'T>` (`{ mutable contents: 'T }`), `ref`, `!`, and `:=` typing, precedence, and stack/arena lifetime rules (`native-type-universe.md` §7.1).

**Found in the chapters, not resolved.**

- **`lexical-analysis.md` lines 395–396** still list `_?`, `??`, `;;`, `<@@`, and `@@>` from F#'s symbolic-keyword table; `_?` and `??` are never referenced anywhere else in all 67 chapters.

:::add{key=rule.keyword.legacy-symbolic-excluded kind=rule parent=sec.lexical.keywords keyword=SHALL binds=term.party.implementation
       subject=term.lexical-element.token.keyword.symbolic}
The implementation SHALL recognize only `<@` and `@>` as quotation [symbolic keywords][term.lexical-element.token.keyword.symbolic], retain `:=` as a symbolic keyword for `ref` cell assignment, and exclude the retired tokens `_?`, `??`, `;;`, `<@@`, and `@@>` from the symbolic-keyword table.
:::
