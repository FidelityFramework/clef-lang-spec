---
key: spine-0137
title: Spine 137: inline on a recursive definition
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** a recursive definition may not be written with `inline`; `let rec inline` is refused. Asked first whether `inline` should be a call-site paste ("But inline SHOULD be a paste. That's what it's SUPPOSED to be. Isnt it?"), and then given the revised recommendation to refuse `let rec inline`, the project owner answered "1". The set was drafted to allow `let rec inline` and rewritten for the decision. The other calls in this set are proposals in their wording.

The hundred-and-eighth set of the expression layer. Set 123 decided that in `let inline double x = x + x`, `x` is generic over any type that `+` applies to, and left `inline` with `rec`. In Clef (`native-type-universe.md` §6.3), `inline` means guaranteed call-site expansion — the body is expanded at every call site, which is also how `let inline readln ()` lifts a stack buffer into the caller's frame. Expanding a recursive definition at its own call site never ends, so `let rec inline` is refused (as in F#, `FS3890`), while a local `let rec` loop inside a non-recursive `let inline` wrapper remains valid.

```
let rec inline sumTo n acc x = if n = 0 then acc else sumTo (n - 1) (acc + x) x
├─ refused: inline expands at the call site, so a recursive definition cannot be inline     (decided)
└─ write a local let rec inside a non-recursive let inline wrapper:
   let inline sumWrap n acc x =
       let rec loop k a = if k = 0 then a else loop (k - 1) (a + x)
       loop n acc
```

Where each entry comes from: the decision; `native-type-universe.md` §6.3, "Inline Semantics"; sets 37, 121, 123 and 124. No chapter states whether `let rec inline` is permitted.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| May a recursive definition be written with `inline`, as `let rec inline f ...`? | No, refused (decided) | `rule.inline.not-recursive` |
| May a non-recursive `let inline` contain a local `let rec` loop? | Yes: the outer `inline` expands at each call site with a normal specialized local `let rec` | sets 37, 123 and 124 (no extra rule needed) |

**In a program.** I ran the F# column.

| Written | Gives | F# |
|---|---|---|
| `let rec inline sumTo n acc x = if n = 0 then acc else sumTo (n - 1) (acc + x) x` | refused: `inline` on a recursive definition | refused: `FS3890`, "F# does not support recursive 'inline' values" |
| `let rec inline even n x = ... and odd n x = ...` | refused: `even` is recursive and marked `inline` | refused: `FS3890` |
| `let inline sumWrap n acc x = let rec loop k a = if k = 0 then a else loop (k - 1) (a + x) in loop n acc` | accepted: `sumWrap 3 0 2` is `6`, `sumWrap 3 0.0 1.5` is `4.5`, `sumWrap 3 "" "ab"` is `"ababab"` | accepted: `wrap int=6 float=4.5` |
| `sumWrap 3 true true` | refused: `+` does not apply to `bool` (set 123) | refused |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Every `inline` definition can be expanded at its call site without looping | `rule.inline.not-recursive`: no `inline` definition is recursive |
| A recursive helper generic over `+` is still writable via a local `let rec` inside a non-recursive `let inline` | `loop` is not marked `inline`; `x` gets its generic operation constraint from the enclosing `let inline` (set 123) |
| Both uses of `inline` in `native-type-universe.md` §6.3 (generic operations and lifting a caller-stack buffer) share one consistent meaning: call-site expansion | `rule.inline.not-recursive` |

**Three calls I made.**

1. **`let rec inline` is refused.** This was the question of the set. I first drafted allowing it, then reversed the recommendation after checking `native-type-universe.md` §6.3 ("CCS expands a body at its call sites only when the definition is explicitly marked `inline`"), and it is decided to refuse it.
2. **Applies to any binding in a `let rec ... and ...` group.** Every binding in a `let rec` group is recursive (set 37), so marking any of them `inline` is refused.
3. **One diagnostic with a name and no code,** for `inline` on a recursive definition.

**The alternative, not chosen.** Allow `let rec inline` and specialize it as a normal recursive function at each type used (splitting `inline` into call-site paste for non-recursive functions and specialization for recursive ones).

**Left to later sets.**

- Call-site expansion and lifting a caller-stack buffer view, with the representation layer.

**Found in the chapters, not resolved.**

- **No chapter states a rule for `let rec inline`.** I searched all chapters for `rec inline`, `inline rec`, and `recursive` beside `inline`. Only `require let rec` inside contracts is mentioned (`erasable-contracts.md` line 40, rejected with `CCS8484`).
- **`native-type-universe.md` §6.3 states that `inline` means call-site expansion** (lines 894 and 925–934), which agrees with refusing `let rec inline`.

:::add{key=diag.inline.recursive kind=diagnostic parent=sec.expressions.function-definitions after=diag.CCS8513 code=CLEF4027}
# inline on a recursive definition
A recursive definition is written with `inline`.
:::

:::add{key=rule.inline.not-recursive kind=rule parent=sec.expressions.function-definitions keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.definition.inline cond=term.recursive raises=diag.inline.recursive}
A program SHALL NOT write an [inline definition][term.expression.definition.inline] that is [recursive][term.recursive].
:::
