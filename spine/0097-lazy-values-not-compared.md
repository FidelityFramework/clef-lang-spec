---
key: spine-0097
title: Spine 97: a lazy value is not compared
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** a lazy value has no equality and no ordering; comparing two is refused. The project owner's words: "No, refused".

The sixty-eighth set of the expression layer. Set 96 left open whether two lazy values may be compared. Set 93 answered the same question for a sequence.

```
type                 equality     ordering
numeric, bool, …     yes          yes               (set 48)
function             none         none              (set 48)
seq<T>               none         none              (set 93, decided)
Lazy<T>              none         none              (this set, decided)
```

Where each entry comes from: sets 48, 93, 94 and 96.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| May two lazy values be compared? | No, by `=`, `<>`, an ordering or `compare` | `rule.comparison.lazy-refused` |
| May a tuple, record, union or array with a lazy value in it? | No | the rules of sets 48, 54 and 66, which refuse a part "that a comparison cannot be applied to" |
| How does a program compare what they give? | It forces both and compares the values | follows |

**In a program.**

| Written | Gives |
|---|---|
| `v1 = v2`, two lazy values | refused |
| `compare v1 v2` | refused (set 94) |
| `Lazy.force v1 = Lazy.force v2` | a `bool`. Both are forced, in that order, and the values compared |
| `(1, v1) = (1, v2)` | refused: a tuple with a part that has no comparison |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| A comparison never forces, so `=` never causes the effect of a lazy expression | `rule.comparison.lazy-refused` |
| Where a comparison does force, the program's text says so, and in which order | `Lazy.force` is written |
| A record that holds a lazy value has no equality | set 54 |

**One call I made.**

1. **A lazy value has no equality and no ordering.** This was the question of the set, and the answer was that comparing is refused. It is the answer set 93 has for a sequence, for the same reason: comparing would evaluate something the program did not ask to evaluate.

**Found in the chapters, not resolved.**

- **No chapter says whether a lazy value may be compared.** I searched `lazy-representation.md` for "equal" and "compar". Its one use of "Equal" is about two thunks with the same code not being one lazy value.

:::add{key=rule.comparison.lazy-refused kind=rule parent=sec.expressions.lazy keyword="SHALL NOT" binds=term.party.program
       subject=term.comparison raises=diag.comparison.not-comparable}
A program SHALL NOT apply a [comparison][term.comparison] to operands whose [static type][term.type.static] is the type of a [lazy value][term.lazy-value].
:::
