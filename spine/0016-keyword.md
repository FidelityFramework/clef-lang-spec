---
key: spine-0016
title: Spine 16: keywords
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Changed 2026-12-15 with set 197, by decision:** the five retired symbolic tokens `'_?'`, `'??'`, `';;'`, `'<@@'`, and `'@@>'` are removed from `gram.symbolic-keyword` under Invariant 8, while `':='` is kept for ML-style `ref` cell assignment (alongside `'<@'` and `'@>'` for compile-time typed quotations, set 176). The project owner's words: "2".

**Changed 2026-12-14 with set 196, by decision:** `begin expr end` is dropped under Invariant 8 and `'begin'` is removed from `gram.ident-keyword`, leaving 46 word keywords (`'end'` stays for `signature ... end`, set 162). The project owner's words: "1".

**Changed 2026-12-14 with set 190, by decision:** `'signature'` is added to `gram.ident-keyword` as a word keyword (bringing the count to 47 word keywords, beside `module` and `type`), and the five retired F# symbolic tokens `'[|'`, `'|]'`, `':?>'`, `':?'`, and `':>'` (superseded by sets 27, 60, and 150) are removed from `gram.symbolic-keyword` under Invariant 8. The project owner's words: "2".

**Changed 2026-12-14 with set 186, by decision:** `done` is dropped under Invariant 8 and removed from `gram.ident-keyword` (the earlier 2026-12-12 decision keeping `done` is superseded). The project owner's words: "Don’t see why we need this; drop it". That leaves 46 word keywords (the chapter's 48, less `to` and `assert`, with `done` an ordinary identifier as in `lexical-analysis.md` line 182).

**Changed 2026-12-14 with set 164, by decision:** `'and!'` is added to `gram.symbolic-keyword`.

**Changed 2026-12-14 with set 147, by decision:** `'while!'` is added to `gram.symbolic-keyword`.

**Decided 2026-12-12, later:** `to` is not a keyword. Clef has no `for i = a to b` loop (set 41), and nothing else is written with `to`. `done` is kept: it closes a loop (set 41). Entering it as a word keyword is my call, not yet decided. That makes 48 word keywords: the chapter's 48, less `to`, plus `done`.

**Decided 2026-12-13:** `assert` is not a keyword. Clef has no `assert` (recorded in set 13), and nothing else is written with the word. That makes one word keyword fewer than the count given above.

**Decided 2026-12-12:** the three kinds of keyword, and contextual keyword as a kind of identifier. The rules, and a diagnostic with a name and no code, are still proposals.

A keyword is a token with a fixed spelling. This set says which kinds there are, lists the spellings as productions, and gives the three rules that decide between a keyword and an identifier.

Three kinds of keyword, and one thing that is called a keyword and is not one:

- A **word keyword** is spelt like an identifier: `let`, `match`. There are 46.
- A **symbolic keyword** is spelt with symbols: `->`, `(`, `let!`.
- A **reserved keyword** has no meaning and cannot be used: `break`, `try`.
- A **contextual keyword** is an identifier. The grammar gives it a meaning in one position, and everywhere else it is an ordinary name: `measure`, `axis`. It sits under identifier in the tree for that reason.

Where each entry comes from: `lexical-analysis.md`, "Identifiers and Keywords" and "Symbolic Keywords". The spellings are the chapter's. The names "word keyword" and "reserved keyword" are mine; the chapter writes `ident-keyword` and "reserved". "Symbolic keyword" and "contextual" are the chapter's.

Why the first rule is needed: `let` matches the production for an identifier and the production for a keyword, at the same length. The longest-match rule (`spine-0014`) cannot choose. A quoted identifier, ` ``let`` `, does not match the keyword production, so it stays an identifier.

The spellings are kept as productions, one entry per list. A keyword that is added later is an alteration of one production, and the change set that adds it shows the list before and after.

What the chapter leaves open, noted and not resolved here:

- **Is `|` a symbolic keyword?** The chapter's list begins its second line with `|`, which elsewhere in the chapter separates alternatives. It is included below, because a match arm is written with it.
- **`<@`, `@>`, `<@@` and `@@>`** are listed as symbolic keywords and also as symbolic operators.
- **No diagnostic** is named for using `break`, `continue` or `tailcall`. For `try` and `finally` the chapter names `CCS8300`, which `error-handling.md` lists as a warning. The diagnostic below has a name and no code.
- **Contextual keywords have no list.** They are introduced in four notes, by four RFCs, and one group is open: any type or module trait name. Each one belongs with the construct that uses it, and none is entered here.
- **"The 48 keywords are frozen."** That is a statement about how the specification may change. It is not entered as a rule.
- The chapter also lists eight identifiers that are "not reserved" (`atomic`, `method`, `object` and others). They are ordinary identifiers and need no entry.

:::add{key=sec.lexical.keywords kind=section parent=ch.lexical-structure after=sec.lexical.identifiers}
# Keywords
Which spellings the grammar keeps for itself.
:::

:::add{key=term.lexical-element.token.keyword.word kind=term parent=term.lexical-element.token.keyword forms="word keyword,word keywords"}
# word keyword
A keyword that is spelt like an identifier.
:::

:::add{key=term.lexical-element.token.keyword.symbolic kind=term parent=term.lexical-element.token.keyword after=term.lexical-element.token.keyword.word forms="symbolic keyword,symbolic keywords"}
# symbolic keyword
A keyword that is spelt with symbols, or with a word followed by a symbol.
:::

:::add{key=term.lexical-element.token.keyword.reserved kind=term parent=term.lexical-element.token.keyword after=term.lexical-element.token.keyword.symbolic forms="reserved keyword,reserved keywords,reserved identifier,reserved word"}
# reserved keyword
A spelling that the grammar sets aside and gives no meaning.
:::

:::add{key=term.lexical-element.token.identifier.contextual-keyword kind=term parent=term.lexical-element.token.identifier forms="contextual keyword,contextual keywords"}
# contextual keyword
An identifier to which the grammar gives a meaning in one [position][term.position]. Everywhere else it is an ordinary name.
:::

:::add{key=gram.ident-keyword kind=grammar parent=sec.lexical.keywords subject=term.lexical-element.token.keyword.word}
ident-keyword := 'and' | 'as' | 'check' | 'decreases' | 'do' | 'eager' | 'elif' | 'else' | 'end' | 'ensure'
               | 'false' | 'for' | 'fun' | 'function' | 'if' | 'in' | 'inline' | 'internal' | 'invariant' | 'lazy' | 'let'
               | 'match' | 'member' | 'module' | 'mutable' | 'of' | 'open' | 'or'
               | 'private' | 'prove' | 'public' | 'rec' | 'require' | 'return' | 'signature' | 'static' | 'struct' | 'then'
               | 'true' | 'type' | 'use' | 'val' | 'when' | 'while' | 'with' | 'yield'
:::

:::add{key=gram.symbolic-keyword kind=grammar parent=sec.lexical.keywords subject=term.lexical-element.token.keyword.symbolic}
symbolic-keyword := 'let!' | 'and!' | 'use!' | 'do!' | 'yield!' | 'return!' | 'match!' | 'while!'
                  | '|' | '->' | '<-' | '.' | ':' | '(' | ')' | '[' | ']' | '[<' | '>]' | '{' | '}'
                  | "'" | '#' | '..' | '::' | ':=' | ';' | '=' | '<@' | '@>'
:::

:::add{key=gram.reserved-ident-keyword kind=grammar parent=sec.lexical.keywords subject=term.lexical-element.token.keyword.reserved}
reserved-ident-keyword := 'break' | 'continue' | 'finally' | 'tailcall' | 'try'
:::

:::add{key=gram.reserved-symbolic-sequence kind=grammar parent=sec.lexical.keywords subject=term.lexical-element.token.keyword.reserved}
reserved-symbolic-sequence := '~' | '`'
:::

:::add{key=gram.reserved-ident-format kind=grammar parent=sec.lexical.keywords subject=term.lexical-element.token.keyword.reserved}
reserved-ident-format := ident-text ( '!' | '#' )
:::

:::add{key=diag.lexical.reserved-keyword kind=diagnostic parent=sec.lexical.keywords code=CLEF2005}
# reserved keyword used
A program uses a spelling that the grammar sets aside.
:::

:::add{key=rule.keyword.word-is-not-identifier kind=rule parent=sec.lexical.keywords keyword=SHALL binds=term.party.implementation
       subject=term.lexical-element.token.keyword.word}
Where text matches both [`ident-keyword`][gram.ident-keyword] and [`ident`][gram.ident], the implementation SHALL form a [word keyword][term.lexical-element.token.keyword.word].
:::

:::add{key=rule.keyword.reserved-not-used kind=rule parent=sec.lexical.keywords keyword="SHALL NOT" binds=term.party.program
       subject=term.lexical-element.token.keyword.reserved raises=diag.lexical.reserved-keyword}
A program SHALL NOT contain a [reserved keyword][term.lexical-element.token.keyword.reserved], except where a [symbolic keyword][term.lexical-element.token.keyword.symbolic] has the same spelling.
:::

:::add{key=rule.keyword.contextual-is-identifier-elsewhere kind=rule parent=sec.lexical.keywords keyword=SHALL binds=term.party.implementation
       subject=term.lexical-element.token.identifier.contextual-keyword}
Outside the [position][term.position] where the grammar names it, the implementation SHALL treat a [contextual keyword][term.lexical-element.token.identifier.contextual-keyword] as an ordinary [identifier][term.lexical-element.token.identifier].
:::
