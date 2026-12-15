---
key: spine-0186
title: Spine 186: the done keyword and keyword-table reconciliation
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Withdrawn 2026-12-14 (Decided 2026-12-14):** `done` is dropped from Clef under Invariant 8 (Option 2). The project owner's words: "Don’t see why we need this; drop it". Clef has no `done` loop-closing keyword and no `$done` inserted token: `'done'` is removed from `gram.ident-keyword` in set 16 (leaving 46 word keywords, matching `lexical-analysis.md` line 182), `'$done'` is removed from `gram.inserted-token` in set 22, `rule.loop.done-inserted` is replaced by `rule.loop.offside-ends` in set 41, and set 147 is updated to match. This file is kept in `withdrawn/`, where the checks do not read it, so none of its entries is in the spine.

Closes the unconfirmed keyword call left by sets 16 and 41 and reconciles set 16's keyword counts. On 2026-12-12, set 41 decided that Clef keeps `done` to close loops (`while c do body done`, `for p in xs do body done`) while noting that entering `done` as a **word keyword** (rather than dropping it under offside-only syntax or making it contextual) was still an unconfirmed call (set 16 line 14; set 41 line 16). Meanwhile, `lexical-analysis.md` line 182 lists `done` as removed from the Clef grammar and treated as an ordinary identifier — so keeping `done` as a word keyword forbids `let done = true` everywhere, whereas dropping `done` frees `done` as an identifier and relies strictly on offside indentation (or parentheses) to end loops. Separately, set 16's prose still says `"There are 48"` word keywords even though `gram.ident-keyword` currently holds **47** word keywords (48 minus `to` plus `done` minus `assert`), and `gram.symbolic-keyword` still holds five retired F# tokens (`[|`, `|]`, `:?>`, `:?`, `:>`) superseded by sets 27, 60, and 150 (while `'while!'` and `'and!'` were added by sets 147 and 164).

```
done keyword & set 16 keyword-table reconciliation
├─ gram.ident-keyword (currently 47 word keywords; prose in set 16 still says 48)
│  └─ status of 'done' (closes while/for loops; set 41 kept it, lexical-analysis.md removed it)
│     ├─ keep 'done' as a word keyword (47 word keywords; 'while c do f x done' unambiguous; 'let done = ...' refused)  <- the question
│     ├─ or drop 'done' under offside-only loop syntax (46 word keywords; 'let done = true' allowed; matches lexical-analysis.md)
│     └─ or make 'done' contextual (ambiguous in 'while c do f x done' if 'done' is also a value identifier)
└─ gram.symbolic-keyword cleanup (once decided)
   └─ five retired tokens still in set 16: '[|', '|]', ':?>', ':?', ':>' (sets 27, 60, 150)
```

Where each entry comes from: `lexical-analysis.md` lines 163–185 and 392–396; sets 16, 22, 27, 41, 60, 147, 150, and 164.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is the lexical status of `done`? | A word keyword (`gram.ident-keyword`) that explicitly closes a `while` or `for` loop body without ambiguity (`let done = true` is not permitted unless quoted as `` ``done`` ``). The question of the set | `rule.keyword.done-closes-loop` |
| How many word keywords are in `gram.ident-keyword`? | 47 with `done` kept (46 if `done` is dropped), reconciling set 16's stale `"48"` prose count | `rule.keyword.done-closes-loop` (prose update to set 16 once decided) |

**In a program.**

| Written | Gives (Option 1: `done` word keyword) | Gives (Option 2: `done` dropped) |
|---|---|---|
| `while c do step () done` | accepted (explicit loop closer) | refused: no `done` closer |
| `while c do` + indented `step ()` | accepted (`$done` inserted by offside, set 41) | accepted (closed by offside) |
| `let done = true` | refused (`done` is a word keyword; write `` ``done`` `` or another name) | accepted (`done` is an ordinary identifier) |
| `while c do f x done` | unambiguous: `done` closes the loop, never an argument to `f` | `done` is a second argument to `f` |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Keeping `done` as a word keyword avoids any parse ambiguity in `while c do f x done` (set 41 call 8) | `rule.keyword.done-closes-loop` and set 16 (`rule.keyword.word-is-not-identifier`) |
| Under Option 1, set 16's prose count is reconciled from `"48"` to `"47"` word keywords (with `done`, `'while!'`, and `'and!'` all accounted for) | set 16 |
| Under Option 2 (drop `done`), `'done'` is removed from `gram.ident-keyword` in set 16 (46 word keywords) and `rule.loop.done-inserted` / loop-closing prose in set 41 is updated to offside-only | sets 16, 41, and Invariant 8 |
| The five retired symbolic keywords `[|`, `|]`, `:?>`, `:?`, `:>` still sitting in set 16's `gram.symbolic-keyword` are noted for removal alongside set 16's reconciliation | sets 27, 60, and 150 |

**Three calls I made.**

1. **Drafted keeping `done` as a word keyword, matching set 41's 2026-12-12 decision and set 16's current `gram.ident-keyword`.** This is the question of the set. Note that `done` is one of the most common boolean variable names in real programs (`let mutable done = false`), and `lexical-analysis.md` line 182 already removed `done` from Clef's keywords — so Option 2 (dropping `done` under offside-only syntax) is a very real simplification worth explicitly confirming or rejecting.
2. **Do not touch `0016-keyword.md` until this set is decided,** so whichever option is chosen updates set 16's word-keyword count (47 vs 46) cleanly in one pass.
3. **Flag the five retired symbolic keywords (`[|`, `|]`, `:?>`, `:?`, `:>`) in set 16** for follow-up cleanup rather than bundling two unrelated decisions into one question.

**The alternatives.**
- **Drop `done` completely under offside-only loop syntax** (Invariant 8, matching `lexical-analysis.md` line 182): removes `'done'` from `gram.ident-keyword` (leaving 46 word keywords), frees `let mutable done = false` as an ordinary identifier, and closes loops strictly by indentation (or parentheses on one line: `(while c do step ())`).
- **Keep `done` as a contextual keyword only:** usable as a variable name outside loop-closing position, accepting grammar ambiguity in one-line `while c do f x done`.

**Left to later sets.**

- Removing the five retired symbolic keywords (`[|`, `|]`, `:?>`, `:?`, `:>`) from `gram.symbolic-keyword` in set 16 (left from sets 27, 60, and 150).
- Whether `signature` (set 162) is a word keyword or contextual keyword.

**Found in the chapters, not resolved.**

- **`lexical-analysis.md` line 182 removes `done` from Clef's keywords** ("treated as ordinary identifiers"), whereas `expressions.md` and `lexical-filtering.md` still write `done` and `$done` (already noted in set 41 line 118).
- **Set 16 line 24 still reads `"There are 48"` word keywords**, whereas `gram.ident-keyword` currently contains 47 (`to` and `assert` removed, `done` added).

:::add{key=rule.keyword.done-closes-loop kind=rule parent=sec.lexical.keywords keyword=SHALL binds=term.party.implementation
       subject=term.lexical-element.token.keyword.word}
The implementation SHALL treat `done` as a [word keyword][term.lexical-element.token.keyword.word] (`gram.ident-keyword`) that explicitly terminates the body of a [loop][term.expression.loop] (`while` or `for`) wherever written, and is never parsed as an ordinary [identifier][term.lexical-element.token.identifier].
:::
