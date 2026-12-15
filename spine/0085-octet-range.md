---
key: spine-0085
title: Spine 85: the range of an octet literal
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** an octet literal may write 128 to 255, by a trigraph only. The project owner's words: "Yes, by a trigraph". The other calls in this set are proposals in their wording.

A set of the lexical layer, made while working on the expression layer. Set 84 gave the octet literal its type and found that set 19 states two bounds for it: its entry says it "writes numbers from 0 to 255", and its one rule refuses a character above 127. This set settles which.

```
what an octet literal may contain
├─ a character written as itself, or by \n, \t and the like     0 to 127
├─ \uXXXX and \UXXXXXXXX                                        0 to 127
└─ a trigraph, \DDD                                             0 to 255     (decided)
```

Where each entry comes from: set 19; `lexical-analysis.md`, "Strings and Characters"; `expressions.md`, "Simple Constant Expressions", which gives `"ASCII"B` the range "[0, 255]".

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is a trigraph in an octet literal? | The integer its three decimal digits write | `rule.literal.octet.trigraph-value` |
| How large may that integer be? | 255 | `rule.literal.octet.trigraph-at-most-255` |
| May any other character be above 127? | No, as before | `rule.literal.octet.at-most-127`, changed in set 19 |
| May the one-octet form have a trigraph? | Yes | `gram.octetchar`, changed in set 19 |

**In a program.**

| Written | Gives |
|---|---|
| `"\137PNG"B` | `[137; 80; 78; 71]` |
| `'\255'B` | `255` |
| `"\000"B` | `[0]` |
| `"\256"B` | refused: more than one octet holds |
| `"é"B` | refused, as before: a character above 127 written as itself |
| `"é"B` | refused, as before |
| `"\137"`, with no `B` | a string of one character, U+0089. Not changed here |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Every element of `"…"B` is at least 0 and at most 255 | the two rules, and set 19 |
| An octet literal can write any sequence of octets | a trigraph for each one above 127 |
| A character from 0 to 127 has one integer whichever way it is written | its scalar value (set 81) |

**Three calls I made.**

1. **An octet literal may write 128 to 255, by a trigraph only.** This was the question of the set, and the answer was yes.
2. **The one-octet form takes a trigraph.** The chapter's production for it has none, so `'\255'B` is not a token there while `"\255"B` is.
3. **No new escape.** Other languages write an octet in hexadecimal, `\xFF`. The chapter has no such escape, and none is entered.

**Left to later sets.**

- What a trigraph above 255 is in a string literal that is not an octet literal. Set 19 notes that the chapter does not say what `\999` is.

**Found in the chapters, not resolved.**

- **The chapter gives the rule in terms of UTF-16:** an octet literal may not contain characters with "UTF-16 encodings greater than 127". It says nothing separate about a trigraph.
- **Its note on `"ASCII"B` says "octet-ranged [0, 255]".** With every character at most 127, nothing above 127 could be written.

:::add{key=rule.literal.octet.trigraph-value kind=rule parent=sec.lexical.text-literals keyword=SHALL binds=term.party.implementation
       subject=term.lexical-element.token.literal.octet}
In an [octet literal][term.lexical-element.token.literal.octet], the implementation SHALL read a [trigraph][gram.trigraph] as the integer that its three decimal digits write.
:::

:::add{key=rule.literal.octet.trigraph-at-most-255 kind=rule parent=sec.lexical.text-literals keyword="SHALL NOT" binds=term.party.program
       subject=term.lexical-element.token.literal.octet raises=diag.lexical.octet-above-127}
An [octet literal][term.lexical-element.token.literal.octet] SHALL NOT contain a [trigraph][gram.trigraph] that writes an integer above 255.
:::
