---
key: spine-0141
title: Spine 141: active patterns
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** the body of an active pattern function must be pure; an active pattern with an effect is refused. The project owner's words: "1". The alternative considered was allowing effects in active patterns (as in F#). The other calls in this set are proposals in their wording.

The hundred-and-twelfth set of the expression layer. Active patterns are a normative Clef feature (`native-type-mappings.md` line 171: "active patterns ... SHALL be fully supported") for compositional pattern recognition without runtime type inspection. In F# (`patterns.md` lines 318–320), an active pattern function may have side effects and may be executed an implementation-dependent number of times during a single `match`. In Clef, `pure` is already a first-class property (set 31), and this set requires an active pattern function to be pure.

```
active pattern                                         a function whose cases are matched as patterns
├─ single-case            let (|Abs|) x = abs x        always matches; irrefutable (may take parameters)
├─ partial                let (|Even|_|) x = ...       returns Option<'T>; matches on Some v (may take parameters)
├─ multi-case             let (|Neg|Zero|Pos|) x = ... partitions every input across its cases; exhaustive if all covered
├─ multi-case partial     (|A|B|_|)                    not permitted
└─ purity                 must the body of an active pattern be pure?
   ├─ yes, pure: how many times a match runs it cannot be observed; no hidden effects in patterns    (decided)
   └─ or effects allowed, as in F# (number of calls implementation-dependent)                         (not chosen)
```

Where each entry comes from: `patterns.md`, "Active Patterns"; `namespaces-and-modules.md`, "Active Pattern Definitions in Modules"; `native-type-mappings.md` lines 128–171; sets 30, 31, 42, 43 and 53.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is an active pattern? | A function named `(|Case1|...|)` whose case names may be written as patterns | `term.pattern.active` |
| Which forms exist? | Single-case (total), partial (returns `Option<'T>`), multi-case (total across its cases), and parameterized single-case or partial | `rule.active-pattern.single-case`, `.partial`, `.multi-case`, `.parameterized` |
| Is multi-case partial `(|A|B|_|)` permitted? | No | `rule.active-pattern.no-multi-case-partial` |
| Does covering every case of a multi-case active pattern make a `match` exhaustive? | Yes (where the nested patterns cover each case's payload) | `rule.active-pattern.multi-case-exhaustive` |
| Must an active pattern function be pure? | Yes, refused if its body has an effect (decided) | `rule.active-pattern.must-be-pure` |

**In a program.**

```clef
let (|Neg|Zero|Pos|) x = if x < 0 then Neg elif x = 0 then Zero else Pos
let (|MultipleOf|_|) n x = if x % n = 0 then Some (x / n) else None
let (|Pair|) x = (x, x)
```

| Written | Gives |
|---|---|
| `match -3 with \| Neg -> -1 \| Zero -> 0 \| Pos -> 1` | `-1`; exhaustive (no wildcard arm needed) |
| `match 12 with \| MultipleOf 4 q -> q \| _ -> 0` | `3` (requires `4 <> 0` by set 44) |
| `match 5 with \| Pair (a, b) -> a + b` | `10`; irrefutable |
| `let (|A|B|_|) x = ...` | refused: multi-case partial active pattern is not permitted |
| `let (|Counted|_|) x = (count <- count + 1; Some x)` | refused: an active pattern function must be pure |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| How many times an implementation calls an active pattern during a `match` cannot be observed | `rule.active-pattern.must-be-pure`: its body is pure (set 31), so repeated calls on the same input give the same result |
| A single-case active pattern with an irrefutable inner pattern is irrefutable, so it may be used in `let (Pair (a, b)) = 5` | `rule.active-pattern.single-case` always matches (set 42) |
| A multi-case active pattern has no 7-case cap | no `Choice1Of7` CLR type is involved; any number of cases `>= 2` works |
| A partial active pattern can be combined with `&` (`MultipleOf 4 m & MultipleOf 7 n`) | set 42/patterns: both patterns match against the same value |

**Five calls I made.**

1. **An active pattern function must be pure.** This was the question of the set, and it is decided so. Allowing effects in active patterns makes pattern matching depend on how the compiler compiles decision trees (as `patterns.md` line 318 admits: "The precise number of times ... is implementation-dependent"). Requiring purity eliminates that ambiguity and matches sets 112 and 135.
2. **No 7-case cap on multi-case active patterns.** F#'s `n <= 7` cap is an artifact of .NET's `Choice<...>` types (`Choice1Of7`). Clef has no CLR host, so a multi-case active pattern simply returns one of its own declared cases, for any `n >= 2`.
3. **Multi-case partial `(|A|B|_|)` is still refused,** matching `patterns.md` line 235 (use separate partial active patterns, or a multi-case active pattern with an explicit fallback case such as `(|A|B|Other|)`).
4. **Parameter arguments in a pattern are evaluated as expressions,** left-to-right when that arm is reached, as `patterns.md` lines 242–245 state.
5. **Two diagnostics with names and no codes,** for a multi-case partial active pattern and for an active pattern whose body has an effect.

**The alternative.** Allow effects in active patterns (as F# does), either leaving the number of calls implementation-dependent (as `patterns.md` line 318 says) or fixing evaluation strictly to left-to-right, top-to-bottom once per arm tested.

**Left to later sets.**

- Grammar of `active-pattern-op-name` and `pat-params`, with the grammar of expressions and patterns.
- Whether an active pattern can be defined locally inside an expression as well as in a module.
- An active pattern with a generic parameter list (`let (|Tag|)<'T> ...`).

**Found in the chapters, not resolved.**

- **Clef's own chapter mandates active patterns with zero runtime overhead.** `native-type-mappings.md` line 171: "NORMATIVE: Quotations, active patterns, and computation expressions SHALL be fully supported. These features operate at compile time and impose no runtime overhead."
- **The inherited chapter ties multi-case active patterns to `Choice<..., ...>` with `n <= 7`** (`patterns.md` line 223) and leaves repeated side effects implementation-dependent (line 318).

:::add{key=term.pattern.active kind=term parent=term.pattern after=term.pattern.record forms="active pattern,active patterns"}
# active pattern
A [pattern][term.pattern] that names a case of a function defined with `(|...|)`, applying that function to the value being matched to test whether the pattern matches and produce any payload for an inner pattern.
:::

:::add{key=diag.active-pattern.multi-case-partial kind=diagnostic parent=sec.expressions.patterns code=CLEF4041}
# multi-case partial active pattern
An active pattern defines more than one case and also ends with `_`.
:::

:::add{key=diag.active-pattern.not-pure kind=diagnostic parent=sec.expressions.patterns after=diag.active-pattern.multi-case-partial code=CLEF4042}
# active pattern with an effect
The body of an active pattern function is not pure.
:::

:::add{key=rule.active-pattern.single-case kind=rule parent=sec.expressions.patterns keyword=SHALL binds=term.party.implementation
       subject=term.pattern.active}
Where a single-case [active pattern][term.pattern.active] `(|C|) inp` is matched against a value `v`, the implementation SHALL apply the function to `v` and match any inner [pattern][term.pattern] against the result; the active pattern itself always matches.
:::

:::add{key=rule.active-pattern.partial kind=rule parent=sec.expressions.patterns keyword=SHALL binds=term.party.implementation
       subject=term.pattern.active}
Where a partial [active pattern][term.pattern.active] `(|C|_|) inp` returns an `Option` value, the implementation SHALL take the pattern to match where the result is `Some u` (matching any inner [pattern][term.pattern] against `u`), and not to match where the result is `None`.
:::

:::add{key=rule.active-pattern.multi-case kind=rule parent=sec.expressions.patterns keyword=SHALL binds=term.party.implementation
       subject=term.pattern.active}
Where a multi-case [active pattern][term.pattern.active] `(|C1|...|Cn|) inp` (`n >= 2`) is matched against a value `v`, the implementation SHALL take `Ci` to match where applying the function to `v` gives case `Ci` (matching any inner [pattern][term.pattern] against its payload), and not to match where it gives another case.
:::

:::add{key=rule.active-pattern.parameterized kind=rule parent=sec.expressions.patterns keyword=SHALL binds=term.party.implementation
       subject=term.pattern.active}
Where a single-case or partial [active pattern][term.pattern.active] takes additional parameters before the matched input, the implementation SHALL pass the expressions written after its case name in the [pattern][term.pattern] as those arguments in order, followed by the value being matched.
:::

:::add{key=rule.active-pattern.multi-case-exhaustive kind=rule parent=sec.expressions.patterns keyword=SHALL binds=term.party.implementation
       subject=term.pattern.active}
The implementation SHALL treat a [match expression][term.expression.match] whose arms cover every case of one multi-case [active pattern][term.pattern.active] (each with patterns covering that case's payload) as covering every value of the matched type.
:::

:::add{key=rule.active-pattern.no-multi-case-partial kind=rule parent=sec.expressions.patterns keyword="SHALL NOT" binds=term.party.program
       subject=term.pattern.active raises=diag.active-pattern.multi-case-partial}
A program SHALL NOT define an [active pattern][term.pattern.active] with more than one case name that also ends with `_`.
:::

:::add{key=rule.active-pattern.must-be-pure kind=rule parent=sec.expressions.patterns keyword="SHALL NOT" binds=term.party.program
       subject=term.pattern.active raises=diag.active-pattern.not-pure}
A program SHALL NOT define an [active pattern][term.pattern.active] whose body is not [pure][term.pure].
:::
