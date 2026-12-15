---
key: spine-0042
title: Spine 42: the kinds of pattern, and irrefutable
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Changed 2026-12-13 with set 87, by decision:** the name of a literal definition is a constant pattern, where it begins with an uppercase letter or is qualified. The entry for the constant pattern says so.

**Decided 2026-12-12:** the pattern of a `let` and the pattern of a parameter are irrefutable; a refutable one is refused at compile time. The rest of the set was not asked about and is treated as accepted.

The fourteenth set of the expression layer. Set 30 entered "pattern" as one term: a form that a value either matches or does not. This set enters the kinds that need nothing but the types already in the spine, and one property.

```
pattern
├─ wildcard pattern       _
├─ variable pattern       x
├─ constant pattern       0   'a'   "s"   true   ()
├─ tuple pattern          p1, p2
├─ as pattern             p as x
├─ or pattern             p1 | p2
├─ and pattern            p1 & p2
└─ annotated pattern      p : T

irrefutable               said of a pattern at a type: every value of the type matches it
```

Where each entry comes from: `patterns.md`, "Simple Constant Patterns", "Named Patterns", "“As” Patterns", "Wildcard Patterns", "Disjunctive Patterns", "Conjunctive Patterns" and "Type-annotated Patterns"; `closed-set-type-constraints.md` lines 19 to 22, for `&`.

**Each kind says what matches it, what it names, and how much it needs.** Set 30 has the match expression demand the matched expression "as far as the patterns tried need and no further". The third column is that.

| Kind | What matches | Names it gives | What it needs evaluated |
|---|---|---|---|
| `_` | Everything | None | Nothing |
| `x` | Everything | `x`, for what it is matched against | Nothing; `x` is then as a name defined by `let` |
| constant | A value equal to the constant | None | The value |
| `p1, …, pn` | A tuple each of whose elements matches the pattern in its place | Those of the elements | What the elements need, in the order written, up to the first that does not match |
| `p as x` | What matches `p` | Those of `p`, and `x` | What `p` needs |
| `p1 \| p2` | What matches `p1`, or, that failing, `p2` | Those of the alternative that matched | What `p1` needs, and `p2` where `p1` did not match |
| `p1 & p2` | What matches `p1` and then `p2` | Those of both | What both need |
| `p : T` | What matches `p` | Those of `p` | What `p` needs |

**Which patterns are irrefutable.**

| Kind | Irrefutable? |
|---|---|
| `_`, `x` | Always |
| constant | Only `()`, since the unit type has one value |
| `p1, …, pn`, `p as x`, `p1 & p2`, `p : T` | Where every part is |
| `p1 \| p2` | Where every value of the type matches one alternative or the other |

**What follows from earlier sets, with no rule here.**

| Fact | From |
|---|---|
| `match e with \| _ -> b` does not evaluate `e` | set 30, and the wildcard pattern needs nothing |
| What `let x = e in body` does (sets 29 and 35) is what the variable pattern does | `rule.pattern.variable.binds` |
| In an arm it is known that the value matched the pattern: for a constant pattern that it is equal to the constant, for a tuple pattern that each element matched | set 33 |
| With the two rules on irrefutable patterns, an application never ends execution because a parameter did not match | sets 30 and 36 |

**Seven calls I made.**

1. **Eight kinds now, the rest with their types.** A union case pattern, a record pattern, `Empty` and `h :: t`, and the array and view patterns each need a type that is not in the spine yet.
2. **"Or pattern" and "and pattern".** The chapter says disjunctive and conjunctive. Both are kept as other forms of the term.
3. **"Irrefutable" is a property, not a kind,** and "refutable" is its absence. Like pure and total, it is not in the tree of kinds.
4. **The pattern of a `let` and the pattern of a parameter are irrefutable.** This is the question of the set. Neither has a second arm to go to. The chapter accepts a refutable one and ends execution where it does not match.
5. **A name is bound once in a pattern,** and the two alternatives of an or pattern bind the same names with the same types. The first is not stated in the chapter; without it, a name bound twice has no one value.
6. **Two diagnostics with a name and no code,** as in set 16. The catalogue has no code for a refutable pattern outside a type `invariant`, or for names bound wrongly.
7. **Which identifier is a variable pattern is left to names and scope.** The chapter decides it by the case of the first letter and by what the name resolves to.

**Not entered, because Clef does not have them:** the `null` pattern and the type-test pattern `:? T`. The chapter keeps both in its grammar "for tooling compatibility" and rejects them (`CCS8010`, `CCS8500`).

**Where the chapters differ from call 4.** `expressions.md` line 466 writes `(fun [x] -> x)` with the comment "incomplete match", and lines 493 to 496 say that an application whose parameter pattern fails follows the exhausted-match contract of `patterns.md`.

**Left to later sets.**

- The patterns that need a type: union case, record, list, array and view. A named literal as a pattern.
- **Active patterns.** `patterns.md` gives them 118 lines, and `native-type-mappings.md` and `platform-bindings.md` use them. Until then the and pattern has little to do.
- The pattern of a for loop over a collection or a seq.
- Whether a match expression has to be shown to select an arm. The chapter's "Exhausted Match Rules" end execution, and `CCS8521` refuses a match over an array that is not shown to cover every length.
- Equality, which the constant pattern uses.
- An attribute on a pattern. *Settled 2026-12-14 by set 189: permitted on function and `val` extern parameter patterns only.*

**Found in the chapters, not resolved.**

- `patterns.md` has one requirement keyword in 687 lines, on a warning for an uppercase variable name.
- Its examples do not all check: line 349 writes `1 - > 0`; line 196 writes `match 1 00 with`; line 379 says a result "is given the value `true`" where the arm gives `Some year`; lines 393 to 398 give `m + n` in one arm and `false` in the other.
- Line 494 speaks of "a single, unique F# record type".
- Line 340 says the example "binds the identifiers `x`, `y`, and `t1`", where the name bound is `t2`.

:::add{key=sec.expressions.patterns kind=section parent=ch.expressions after=sec.expressions.loops}
# Kinds of pattern
What matches each kind of pattern, what names it gives, and how much it needs evaluated.
:::

:::add{key=term.pattern.wildcard kind=term parent=term.pattern forms="wildcard pattern,wildcard patterns,wildcard"}
# wildcard pattern
The [pattern][term.pattern] `_`. Everything matches it, and it gives no name.
:::

:::add{key=term.pattern.variable kind=term parent=term.pattern after=term.pattern.wildcard forms="variable pattern,variable patterns"}
# variable pattern
A [pattern][term.pattern] that is a name: `x`. Everything matches it, and the name stands for what was matched.
:::

:::add{key=term.pattern.constant kind=term parent=term.pattern after=term.pattern.variable forms="constant pattern,constant patterns"}
# constant pattern
A [pattern][term.pattern] that is a literal, `true`, `false` or `()`, or the name of a literal definition (set 87). A [value][term.value] equal to the constant matches it.
:::

:::add{key=term.pattern.tuple kind=term parent=term.pattern after=term.pattern.constant forms="tuple pattern,tuple patterns"}
# tuple pattern
A [pattern][term.pattern] with a pattern for each element of a tuple: `p1, …, pn`.
:::

:::add{key=term.pattern.as kind=term parent=term.pattern after=term.pattern.tuple forms="as pattern,as patterns"}
# as pattern
A [pattern][term.pattern] that also names the whole of what it matches: `p as x`.
:::

:::add{key=term.pattern.or kind=term parent=term.pattern after=term.pattern.as forms="or pattern,or patterns,disjunctive pattern,disjunctive patterns"}
# or pattern
A [pattern][term.pattern] with two alternatives: `p1 | p2`.
:::

:::add{key=term.pattern.and kind=term parent=term.pattern after=term.pattern.or forms="and pattern,and patterns,conjunctive pattern,conjunctive patterns"}
# and pattern
A [pattern][term.pattern] that matches the same thing against two patterns: `p1 & p2`.
:::

:::add{key=term.pattern.annotated kind=term parent=term.pattern after=term.pattern.and forms="annotated pattern,annotated patterns,type-annotated pattern,type-annotated patterns"}
# annotated pattern
A [pattern][term.pattern] that states the [static type][term.type.static] of what it matches: `p : T`.
:::

:::add{key=term.irrefutable kind=term parent=sec.expressions.patterns forms="irrefutable,irrefutable pattern,irrefutable patterns"}
# irrefutable
Said of a [pattern][term.pattern] at a [static type][term.type.static]: every [value][term.value] of that type matches it. A pattern that is not irrefutable is called refutable.
:::

:::add{key=diag.pattern.refutable kind=diagnostic parent=sec.expressions.patterns code=CLEF4040}
# refutable pattern where none can fail
A pattern that some value does not match is written where there is no other arm.
:::

:::add{key=diag.pattern.names kind=diagnostic parent=sec.expressions.patterns code=CLEF4039}
# names bound wrongly in a pattern
A pattern binds one name twice, or the alternatives of an or pattern do not bind the same names.
:::

:::add{key=rule.pattern.wildcard.matches kind=rule parent=sec.expressions.patterns keyword="SHALL NOT" binds=term.party.implementation
       subject=term.pattern.wildcard}
The implementation SHALL NOT [demand][term.demand] a [value][term.value] in order to match it against a [wildcard pattern][term.pattern.wildcard].
:::

:::add{key=rule.pattern.variable.binds kind=rule parent=sec.expressions.patterns keyword=SHALL binds=term.party.implementation
       subject=term.pattern.variable}
Where an expression `e` is matched against the [variable pattern][term.pattern.variable] `x`, the implementation SHALL make `x` stand for `e` as the name of a [definition expression][term.expression.definition] `let x = e` does, without [demanding][term.demand] its [value][term.value].
:::

:::add{key=rule.pattern.constant.matches kind=rule parent=sec.expressions.patterns keyword=SHALL binds=term.party.implementation
       subject=term.pattern.constant}
To match against a [constant pattern][term.pattern.constant], the implementation SHALL [demand][term.demand] the [value][term.value] matched, and take it to match where it is equal to the constant.
:::

:::add{key=rule.pattern.tuple.matches kind=rule parent=sec.expressions.patterns keyword=SHALL binds=term.party.implementation
       subject=term.pattern.tuple}
To match against the [tuple pattern][term.pattern.tuple] `p1, …, pn`, the implementation SHALL match each element of the tuple against the pattern in the same place, in the order written, stop at the first that does not match, and take the tuple to match where every element does.
:::

:::add{key=rule.pattern.as.matches kind=rule parent=sec.expressions.patterns keyword=SHALL binds=term.party.implementation
       subject=term.pattern.as}
To match against the [as pattern][term.pattern.as] `p as x`, the implementation SHALL match against `p`, and where that matches make `x` stand for what was matched, as a [variable pattern][term.pattern.variable] does.
:::

:::add{key=rule.pattern.or.matches kind=rule parent=sec.expressions.patterns keyword=SHALL binds=term.party.implementation
       subject=term.pattern.or}
To match against the [or pattern][term.pattern.or] `p1 | p2`, the implementation SHALL match against `p1`, and only where that does not match, against `p2`.
:::

:::add{key=rule.pattern.and.matches kind=rule parent=sec.expressions.patterns keyword=SHALL binds=term.party.implementation
       subject=term.pattern.and}
To match against the [and pattern][term.pattern.and] `p1 & p2`, the implementation SHALL match against `p1`, and only where that matches, against `p2`, and take it to match where both do.
:::

:::add{key=rule.pattern.annotated.matches kind=rule parent=sec.expressions.patterns keyword=SHALL binds=term.party.implementation
       subject=term.pattern.annotated}
To match against the [annotated pattern][term.pattern.annotated] `p : T`, the implementation SHALL match against `p`.
:::

:::add{key=rule.pattern.name-type kind=rule parent=sec.expressions.patterns keyword=SHALL binds=term.party.implementation
       subject=term.pattern.variable outcome=term.type.static}
The implementation SHALL give a name bound by a [variable pattern][term.pattern.variable] or an [as pattern][term.pattern.as] the [static type][term.type.static] of what it is matched against.
:::

:::add{key=rule.pattern.constant.type kind=rule parent=sec.expressions.patterns keyword="SHALL NOT" binds=term.party.program
       subject=term.pattern.constant raises=diag.CCS8003}
A program SHALL NOT match a [constant pattern][term.pattern.constant] against something whose [static type][term.type.static] is not the type of the constant.
:::

:::add{key=rule.pattern.tuple.type kind=rule parent=sec.expressions.patterns keyword="SHALL NOT" binds=term.party.program
       subject=term.pattern.tuple raises=diag.CCS8003}
A program SHALL NOT match a [tuple pattern][term.pattern.tuple] `p1, …, pn` against something whose [static type][term.type.static] is not a [tuple type][term.type.static.tuple] of n elements.
:::

:::add{key=rule.pattern.annotated.type kind=rule parent=sec.expressions.patterns keyword="SHALL NOT" binds=term.party.program
       subject=term.pattern.annotated raises=diag.CCS8003}
A program SHALL NOT match an [annotated pattern][term.pattern.annotated] `p : T` against something whose [static type][term.type.static] is not `T`.
:::

:::add{key=rule.pattern.name-once kind=rule parent=sec.expressions.patterns keyword="SHALL NOT" binds=term.party.program
       subject=term.pattern raises=diag.pattern.names}
A program SHALL NOT bind one name twice in a [pattern][term.pattern], other than once in each alternative of an [or pattern][term.pattern.or].
:::

:::add{key=rule.pattern.or.same-names kind=rule parent=sec.expressions.patterns keyword="SHALL NOT" binds=term.party.program
       subject=term.pattern.or raises=diag.pattern.names}
A program SHALL NOT write an [or pattern][term.pattern.or] whose two alternatives do not bind the same names with the same [static types][term.type.static].
:::

:::add{key=rule.definition.pattern-irrefutable kind=rule parent=sec.expressions.patterns keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.definition raises=diag.pattern.refutable}
A program SHALL NOT write a [definition expression][term.expression.definition] whose [pattern][term.pattern] is not [irrefutable][term.irrefutable].
:::

:::add{key=rule.function.pattern-irrefutable kind=rule parent=sec.expressions.patterns keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.function raises=diag.pattern.refutable}
A program SHALL NOT write a [function expression][term.expression.function] with a parameter [pattern][term.pattern] that is not [irrefutable][term.irrefutable].
:::
