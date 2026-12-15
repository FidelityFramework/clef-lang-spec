---
key: spine-0190
title: Spine 190: signature as a word keyword and symbolic-keyword cleanup
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** `signature` is a **word keyword** added to `gram.ident-keyword` in set 16 (bringing the count to 47 word keywords, beside `module` and `type`; using `signature` as an identifier requires backtick quoting `` ``signature`` ``), and the five retired F# symbolic tokens (`'[|'`, `'|]'`, `':?>'`, `':?'`, `':>'`) are removed from `gram.symbolic-keyword` in set 16 under Invariant 8. The project owner's words: "2". The set was drafted with `signature` contextual and rewritten the same day; sets 16 and 162 are updated the same day. The other calls in this set are proposals in their wording.

Closes two lexical housekeeping items left by sets 16, 27, 60, 150, and 162. First, set 162 entered `signature ... end` and `signature Name = ...` for module signatures and left whether `signature` is a **word keyword** in `gram.ident-keyword` or a contextual keyword. `lexical-analysis.md` omits `signature` from both `ident-keyword` and its contextual-keyword notes. Second, `gram.symbolic-keyword` in set 16 still contained five retired F# tokens superseded by earlier decisions: `'[|'` and `'|]'` (arrays use `[ ... ]`, set 60), `':?>'` and `':?'` (no runtime type tests or downcasts, set 150), and `':>'` (no subtyping or upcasts, set 27). Under Invariant 8, those five tokens have no construct left in Clef and are removed from set 16.

```
lexical keyword reconciliation (set 16)
├─ 'signature' (set 162: inline 'signature ... end' before module, or 'signature Name = ...')
│  ├─ word keyword in gram.ident-keyword (47 word keywords; 'let signature = ...' refused) (decided)
│  └─ or contextual keyword at signature declaration head position only                    (not chosen)
└─ five retired F# tokens removed from gram.symbolic-keyword in set 16 (Invariant 8)
   ├─ '[|' and '|]'      superseded by set 60 (arrays are '[ ... ]')
   ├─ ':?>' and ':?'     superseded by set 150 (no runtime type tests)
   └─ ':>'               superseded by set 27 (no subtyping)
```

Where each entry comes from: the decision; `lexical-analysis.md` lines 161–215 and 387–397; `namespace-and-module-signatures.md` lines 80–104; sets 16, 27, 60, 150, and 162.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is the lexical status of `signature`? | A word keyword (`gram.ident-keyword`, set 16) introducing module signatures beside `module` and `type`; using `signature` as an identifier requires backtick quoting `` ``signature`` `` (decided) | `rule.keyword.signature-word` |
| What happens to `'[|'`, `'|]'`, `':?>'`, `':?'`, and `':>'` in set 16? | Removed from `gram.symbolic-keyword` in set 16 under Invariant 8 (superseded by sets 27, 60, and 150) | set 16 updated |

**In a program.**

| Written | Gives |
|---|---|
| `signature val create : unit -> Handle end` before `module Resource =` | accepted: module signature |
| `signature Monoid<'T> = ...` | accepted: named module signature |
| `let signature = sign payload` | refused: `signature` is a word keyword |
| ``let ``signature`` = sign payload`` | accepted: quoted identifier (set 15) |
| `[| 1; 2 |]` or `x :?> int` or `x :> obj` | refused: retired tokens removed from `gram.symbolic-keyword` |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Adding `'signature'` to `gram.ident-keyword` brings set 16's word-keyword count from 46 (after set 186 dropped `done`) to **47** | set 16 (`gram.ident-keyword`) |
| By `rule.keyword.word-is-not-identifier` (set 16), unquoted `signature` is always lexed as a word keyword and never an ordinary identifier | set 16 and `rule.keyword.signature-word` |
| Removing `'[|'`, `'|]'`, `':?>'`, `':?'`, and `':>'` from `gram.symbolic-keyword` eliminates five dead F# tokens that no Clef grammar production uses | Invariant 8 and sets 27, 60, and 150 |

**Three calls I made.**

1. **Make `signature` a word keyword in `gram.ident-keyword` (beside `module` and `type`) and remove the five retired symbolic tokens from `gram.symbolic-keyword`.** This was the question of the set, and it is decided so. Treating `signature` uniformly with `module` and `type` avoids context-sensitive lexer/parser lookahead for signature declarations.
2. **Update `0016-keyword.md` and `0162-module-signatures.md` in the same pass,** bringing `gram.ident-keyword` to 47 exact word keywords.
3. **Keep the other symbolic tokens (`:=`, `;;`, `_?`, `??`, `<@@`, `@@>`) untouched here** until their respective constructs (if any) are reviewed in dedicated sets.

**The alternative, not chosen.** Make `signature` a contextual keyword recognized only at module-signature declaration head position (matching `dimension`, `measure`, `basis`, `frame`, `algebra`, and `axis`), leaving `let signature = ...` valid as an ordinary identifier.

**Changed in earlier sets.**

- Set 16: `'signature'` is added to `gram.ident-keyword` (count reconciled to 47); `'[|'`, `'|]'`, `':?>'`, `':?'`, and `':>'` are removed from `gram.symbolic-keyword`.
- Set 162: `signature` keyword status is marked settled by set 190.

**Left to later sets.**

- Reviewing the remaining legacy symbolic tokens in set 16 (`:=`, `;;`, `_?`, `??`, `<@@`, `@@>`) under Invariant 8.

**Found in the chapters, not resolved.**

- **`lexical-analysis.md` omits `signature` completely** — it is neither in `ident-keyword` (lines 162–167) nor in any contextual-keyword note (lines 194–225), even though `namespace-and-module-signatures.md` lines 85–104 define `signature ... end` and `signature Name = ...`.
- **`lexical-analysis.md` lines 394–395 still list `[|`, `|]`, `:?>`, `:?`, and `:>`** as symbolic keywords even though Clef has no `[| |]` arrays, no runtime type tests, and no subtyping.

:::add{key=rule.keyword.signature-word kind=rule parent=sec.lexical.keywords keyword=SHALL binds=term.party.implementation
       subject=term.lexical-element.token.keyword.word}
The implementation SHALL treat `signature` as a [word keyword][term.lexical-element.token.keyword.word] (`gram.ident-keyword`) introducing [module signatures][term.module-signature], never as an unquoted [identifier][term.lexical-element.token.identifier].
:::
