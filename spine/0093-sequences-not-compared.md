---
key: spine-0093
title: Spine 93: a sequence is not compared
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** a sequence has no equality and no ordering; comparing two is refused. The project owner's words: "No, refused".

The sixty-fourth set of the expression layer. Set 90 left open "whether a sequence may be compared". Set 48 gave every type entered then, except a function type, both equality and ordering. This set says which side a sequence is on.

```
type                 equality     ordering
numeric, bool, …     yes          yes               (set 48)
array<T>, list<T>    as T         as T              (sets 54, 66)
function             none         none              (set 48)
seq<T>               none         none              (this set, decided)
```

Where each entry comes from: sets 48, 54, 66 and 90; `seq-representation.md` §2, which makes a sequence a callable with its environment.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| May two sequences be compared? | No, by `=`, `<>` or an ordering | `rule.comparison.sequence-refused` |
| May a tuple, record, union, array or list with a sequence in it? | No | the rules of sets 48, 54 and 66, which refuse a part "that a comparison cannot be applied to" |
| How does a program compare the elements? | It makes arrays of them and compares those | follows; see below |

**In a program.**

| Written | Gives |
|---|---|
| `s1 = s2`, two sequences | refused |
| `s1 < s2` | refused |
| `(1, s1) = (1, s2)` | refused: a tuple with a part that has no comparison |
| `min s1 s2` | refused (set 82) |
| `[ yield! s1 ] = [ yield! s2 ]` | a `bool`. One iteration of each, to its end; then the arrays are compared (sets 66 and 91) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| A comparison never starts an iteration, so it never causes the effects of a sequence's body | `rule.comparison.sequence-refused` |
| A comparison of two values always ends | every type that has one is finite; a sequence may have no last element (set 90) |
| Comparing the elements is written out, so its cost and its effects are in the program's text | the last row above |

**Two calls I made.**

1. **A sequence has no equality and no ordering.** This was the question of the set, and the answer was that comparing is refused.
2. **No new diagnostic.** It is the one set 48 raises for a function.

**Left to later sets.**

- Whether a sequence may be written in a contract, where nothing is evaluated.
- The `equality` and `comparison` constraints on a type parameter, and whether `seq<T>` meets them. *Settled 2026-12-13 by set 113: the constraints are entered, and `seq<T>` meets neither.*

**Found in the chapters, not resolved.**

- **No chapter says whether a sequence may be compared.** I searched `seq-representation.md`, `seq-operations-representation.md`, `expressions.md` and `types-and-type-constraints.md` for a comparison of sequences. The inherited section on equality is about members named `Equals` and `CompareTo` (set 48).

:::add{key=rule.comparison.sequence-refused kind=rule parent=sec.expressions.sequences keyword="SHALL NOT" binds=term.party.program
       subject=term.comparison raises=diag.comparison.not-comparable}
A program SHALL NOT apply a [comparison][term.comparison] to operands whose [static type][term.type.static] is the type of a [sequence][term.sequence].
:::
