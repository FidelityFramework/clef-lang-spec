---
key: spine-0020
title: Spine 20: operators
track: rfc
status: draft
---

## Summary

A change set in `clef-lang-spec/spine/` specifying symbolic operator tokens and keyword tie-breaking.

**Decided 2026-12-17:** Confirmed `rule.operator.keyword-wins` — where text matches both `symbolic-op` and a production for a keyword (e.g., `->` is a keyword, `->>` is an operator; `~` is reserved, `~~~` is an operator), the implementation forms the keyword. The project owner's words: "1".

**Changed 2026-12-15 with set 197, by decision:** `'<@@'` and `'@@>'` are removed from `gram.quote-op-left` and `gram.quote-op-right` under Invariant 8 (untyped quotations are not in Clef; set 176 keeps strictly typed `'<@ ... @>'`). The project owner's words: "2".

The form of an operator: five productions, one rule, no new term. "Operator" is decided (`spine-0014`) as a token made of operator characters that is not a keyword. This set gives the characters, and the rule that makes "not a keyword" hold.

Where each entry comes from: `lexical-analysis.md`, "Symbolic Operators". The chapter says an operator is such a sequence "except where the sequence of characters is a symbolic keyword". That exception is the rule. It is a tie-break and not an exception to longest match: `->` matches both productions at the same length and is a keyword, while `->>` is longer as an operator and is an operator.

What the chapter leaves open, noted and not resolved here:

- **`<@`, `@>`, `<@@` and `@@>`** are in the production for an operator and in the list of symbolic keywords. Under the rule below they are always keywords, so those four alternatives of `symbolic-op` can never be chosen.
- **`~`** is an operator character and also a reserved spelling. Under the rule below `~` alone is reserved, and `~~~` is an operator.
- Precedence and associativity belong to expressions.

:::add{key=sec.lexical.operators kind=section parent=ch.lexical-structure after=sec.lexical.text-literals}
# Operators
The form of an operator.
:::

:::add{key=gram.first-op-char kind=grammar parent=sec.lexical.operators}
first-op-char := [!%&*+./<=>@^|~-]
:::

:::add{key=gram.op-char kind=grammar parent=sec.lexical.operators}
op-char := first-op-char | [?:]
:::

:::add{key=gram.quote-op-left kind=grammar parent=sec.lexical.operators}
quote-op-left := '<@'
:::

:::add{key=gram.quote-op-right kind=grammar parent=sec.lexical.operators}
quote-op-right := '@>'
:::

:::add{key=gram.symbolic-op kind=grammar parent=sec.lexical.operators subject=term.lexical-element.token.operator}
symbolic-op := '?' | '?<-' | first-op-char op-char* | quote-op-left | quote-op-right
:::

:::add{key=rule.operator.keyword-wins kind=rule parent=sec.lexical.operators keyword=SHALL binds=term.party.implementation
       subject=term.lexical-element.token.operator outcome=term.lexical-element.token.keyword}
Where text matches both [`symbolic-op`][gram.symbolic-op] and a production for a [keyword][term.lexical-element.token.keyword], the implementation SHALL form the keyword.
:::
