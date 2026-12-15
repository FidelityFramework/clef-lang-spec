---
key: spine-0150
title: Spine 150: static type matching (match 'T with)
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** overlapping arms in `match 'T with` use strict subset priority plus semantic-equivalence gluing on incomparable overlaps (`CCS8509` on misordered shadowing or unproved disagreement). The project owner's words: "1". Set 27 is updated to mark `match 'T with` settled the same day. The alternatives considered were top-to-bottom first-match priority everywhere and strictly disjoint arms only. The other calls in this set are proposals in their wording.

The hundred-and-twenty-first set of the expression layer. Set 27 entered closed-set constraints (`'T : (int | string)`) and left "Matching on a type, `match 'T with`, which is the other half of the closed-set chapter. It comes with expressions." In `closed-set-type-constraints.md`, `match 'T with` dispatches strictly at compile time on a closed-set-constrained generic parameter, refining `'T` across the entire enclosing environment inside each arm with zero runtime type tags and zero dynamic casts (`:?` / `:?>`). This set enters `match 'T with` and settles how overlapping arms are governed: strict subset priority plus semantic-equivalence gluing on incomparable overlaps (`npglued`, as in the chapter).

```
expression
└─ type match                match 'T with | int -> e1 | string -> e2
   ├─ compile-time only      eliminated during specialization; zero runtime type tags
   ├─ scrutinee              must be a closed-set-constrained generic parameter ('T)      CCS8512
   ├─ refinement             inside | int -> e1, 'T = int across all in-scope bindings
   ├─ exhaustiveness         every member of 'T's closed set must be covered              CCS8507
   ├─ dead arm               any unreachable arm is a compile-time error                  CCS8508
   ├─ untouchable outer ?u   cannot unify an outer inference variable inside an arm       CCS8505
   ├─ dependent return       needs an explicit expected/return type annotation            CCS8506
   └─ overlapping arms       e.g. | int -> a | _ -> b, or | 'A -> e1 | 'B -> e2
      ├─ strict subset priority + semantic equivalence proved on incomparable overlaps    (decided)
      ├─ or top-to-bottom first-match priority (same as value match, dead arms still CCS8508) (not chosen)
      └─ or strictly disjoint arms only (except a trailing wildcard '_')                  (not chosen)
```

Where each entry comes from: the decision; `closed-set-type-constraints.md` §§1, 2.2, 4.1–4.4; sets 27, 30, 115, and 120.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is `match 'T with`? | A compile-time expression that dispatches on a closed-set-constrained generic parameter `'T` (or tuple of them) and is eliminated before run time | `term.expression.type-match`, `rule.type-match.compile-time-only` |
| Which type parameters may be matched? | Only in-scope generic parameters carrying a closed-set constraint (`CCS8512` otherwise) | `rule.type-match.constrained-scrutinee` |
| How does an arm refine types? | Inside the arm, `'T` is narrowed to the arm's matched type(s) across every in-scope binding that mentions `'T` | `rule.type-match.refinement` |
| Must all members be covered, and may an arm be dead? | Every member of the closed set must be covered (`CCS8507`), and every arm must be reachable (`CCS8508`) | `rule.type-match.exhaustive`, `rule.type-match.no-dead-arm` |
| May an arm unify an outer unsolved inference variable? | No (`CCS8505`), and if arm result types depend on `'T`, an explicit expected/return type is required (`CCS8506`) | `rule.type-match.untouchable-outer`, `rule.type-match.expected-type` |
| How are overlapping arms handled? | A strictly more specific arm before a broader one takes priority; misordered shadowing is refused (`CCS8509`); incomparable overlaps must be proved equivalent on the overlap (`CCS8509` otherwise) (decided) | `rule.type-match.overlap-gluing` |

**In a program.**

```clef
let describe<'T when 'T : (int | string | bool)> (x: 'T) : string =
    match 'T with
    | int -> "number"
    | string -> x
    | bool -> if x then "yes" else "no"
```

| Written | Gives |
|---|---|
| `describe 42` | `"number"` (specialized at `int`; other arms eliminated at compile time) |
| `describe "hi"` | `"hi"` (inside `\| string -> x`, `x` already has type `string` without re-binding) |
| `describe 3.14` | refused, `CCS8502`: `float` is not in `(int \| string \| bool)` (set 27) |
| `let bad<'T> (x: 'T) = match 'T with \| int -> 1 \| _ -> 0` | refused, `CCS8512`: `'T` has no closed-set constraint |
| `let bad2<'T when 'T : (int \| string)> (x: 'T) = match 'T with \| int -> 1` | refused, `CCS8507`: `string` is not covered |
| `let bad3<'T when 'T : (int \| string)> (x: 'T) = match 'T with \| _ -> 0 \| int -> 1` | refused, `CCS8508` / `CCS8509`: `int` is unreachable / misordered |
| `let ok<'T when 'T : (int \| string \| bool)> (x: 'T) = match 'T with \| int -> 1 \| _ -> 0` | accepted: `int` is a strict subset of `_` |
| `let ov<'T when 'T : (int \| float \| string)> (x: 'T) = match 'T with \| int \| float -> 1 \| float \| string -> 2` | refused (`CCS8509`): incomparable overlap at `float` gives `1` vs `2` |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Inside `\| string -> x`, `x` needs no downcast and no new variable name | `rule.type-match.refinement` refines `'T` across the enclosing scope |
| Coeffects (chosen numeric width, stack/heap placement, access kind) cannot be branched on in `match 'T with` | a closed set lists nominal static types only (set 27) |
| `match 'T with` emits zero runtime type tags and zero dynamic dispatch | `rule.type-match.compile-time-only` |
| Dynamic runtime type tests `:?` and `:?>` are not in Clef and get no entry here | Invariant 8 (the chapter's `CCS8500` is noted as a finding only) |

**Five calls I made.**

1. **Strict-subset priority plus semantic-equivalence gluing on incomparable overlaps (`CCS8509`).** This was the question of the set, and it is decided so. It matches `closed-set-type-constraints.md` §4.4 (`npglued`) verbatim: `| int -> fast | _ -> fallback` works cleanly because `int` is strictly narrower than `_`, while overlapping arms with no subset order (which arise especially in multi-variable matches `match 'T, 'U with | 'A, _ -> ... | _, 'B -> ...`) cannot silently depend on arm order unless they agree on the overlap.
2. **Scoped whole-environment refinement, OutsideIn untouchability (`CCS8505`), and dependent expected-type annotation (`CCS8506`) follow §§4.2–4.3.** These keep type inference deterministic and order-independent (set 115).
3. **Every diagnostic code (`CCS8505`–`CCS8509`, `CCS8512`) comes directly from `closed-set-type-constraints.md`.**
4. **Legacy `:?` / `:?>` (`CCS8500`) is not entered.** By Invariant 8, Clef has no runtime type tests or downcasts, so they get no term, rule, or diagnostic in the spine (matching set 27's removal of subtype and nullness constraints).
5. **Static `when` guards, carried laws (`with law-list`), and relational multi-variable constraints are left to later sets** so this set focuses cleanly on core `match 'T with` semantics.

**The alternatives, not chosen.**
- **First-match top-to-bottom priority everywhere (same as value `match` in set 30):** arms are checked in written order; any arm that covers zero remaining members is still an error (`CCS8508`), and incomparable overlaps like `| int | float -> 1 | float | string -> 2` simply pick the first matching arm without requiring an equivalence proof (no `CCS8509`).
- **Strictly disjoint arms only (except a trailing `_` wildcard):** every non-wildcard arm must cover disjoint members of the closed set (`CCS8509` on any overlap before `_`).

**Left to later sets.**

- Multi-variable relational constraints (`'T : ('A | 'B)`), conjunctive `&` type patterns, and equation reading (`| 'A ->`).
- Static `when` guards on type-match arms (`| int when Platform.is64Bit -> ...`) and `CCS8503`. *Taken up by set 166.*
- Carried laws (`'T : S with L`, `CCS8510`) and `match 'T with` inside erased contracts. *Carried laws taken up by set 166.*
- Constrained type abbreviations (`type Tag<'T when 'T : (A | B)> = 'T`) and `CCS8511` / `CCS8514`.

**Found in the chapters, not resolved.**

- **The chapter matches Option 1 verbatim.** `closed-set-type-constraints.md` §4.4 specifies strict-subset priority, misordered-shadowing refusal (`CCS8509`), and Tier 1/Tier 4 equivalence gluing (`npglued`) on incomparable overlaps.
- **The chapter includes `CCS8500` for legacy `:?` / `:?>` runtime type tests** (§1 item 2), and set 16 still lists `:?` and `:?>` in `gram.symbolic-keyword` (just as set 27 noted `:>` is still in set 16 with no use left). Cleaning up retired symbolic keywords in set 16 remains open.

:::add{key=term.expression.type-match kind=term parent=term.expression after=term.expression.match forms="type match,type matches,type-match expression"}
# type match
An [expression][term.expression] `match 'T with | T1 -> e1 | ... | Tn -> en` that dispatches at [compile time][term.phase.compile-time] on one or more [generic parameters][term.generic-parameter] carrying [closed-set constraints][term.constraint.closed-set].
:::

:::add{key=diag.CCS8505 kind=diagnostic parent=sec.expressions.choosing code=CLEF4001}
# CCS8505
An arm of a type match attempts to unify an unsolved inference variable allocated outside the type match.
:::

:::add{key=diag.CCS8506 kind=diagnostic parent=sec.expressions.choosing after=diag.CCS8505 code=CLEF4002}
# CCS8506
A type match whose arm result types depend on the matched type parameter lacks an explicit expected or return type annotation.
:::

:::add{key=diag.CCS8507 kind=diagnostic parent=sec.expressions.choosing after=diag.CCS8506 code=CLEF4003}
# CCS8507
A type match does not cover every member of the scrutinee's closed-set constraint.
:::

:::add{key=diag.CCS8508 kind=diagnostic parent=sec.expressions.choosing after=diag.CCS8507 code=CLEF4004}
# CCS8508
An arm of a type match is unreachable because every member it could match is already covered by earlier arms.
:::

:::add{key=diag.CCS8509 kind=diagnostic parent=sec.expressions.choosing after=diag.CCS8508 code=CLEF4005}
# CCS8509
Two overlapping arms of a type match are misordered or not proved equivalent on their incomparable overlap.
:::

:::add{key=diag.CCS8512 kind=diagnostic parent=sec.expressions.choosing after=diag.CCS8509 code=CLEF4006}
# CCS8512
The scrutinee of a type match is not an in-scope generic parameter carrying a closed-set constraint.
:::

:::add{key=rule.type-match.compile-time-only kind=rule parent=sec.expressions.choosing keyword="SHALL NOT" binds=term.party.implementation
       subject=term.expression.type-match cond=term.phase.run-time}
The implementation SHALL NOT leave a [type match][term.expression.type-match] to be resolved at [run time][term.phase.run-time] or emit a runtime type tag for it: specialization eliminates every type match at [compile time][term.phase.compile-time].
:::

:::add{key=rule.type-match.constrained-scrutinee kind=rule parent=sec.expressions.choosing keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.type-match raises=diag.CCS8512}
A program SHALL NOT write a [type match][term.expression.type-match] whose scrutinee is not an in-scope [generic parameter][term.generic-parameter] carrying a [closed-set constraint][term.constraint.closed-set].
:::

:::add{key=rule.type-match.refinement kind=rule parent=sec.expressions.choosing keyword=SHALL binds=term.party.implementation
       subject=term.expression.type-match}
Within each [arm][term.arm] of a [type match][term.expression.type-match], the implementation SHALL refine the matched [generic parameter][term.generic-parameter] to the arm's matched type or narrowed [closed-set constraint][term.constraint.closed-set] across every in-scope binding whose [static type][term.type.static] mentions that parameter.
:::

:::add{key=rule.type-match.exhaustive kind=rule parent=sec.expressions.choosing keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.type-match raises=diag.CCS8507}
A program SHALL NOT write a [type match][term.expression.type-match] whose [arms][term.arm] leave any member of the scrutinee's [closed-set constraint][term.constraint.closed-set] uncovered.
:::

:::add{key=rule.type-match.no-dead-arm kind=rule parent=sec.expressions.choosing keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.type-match raises=diag.CCS8508}
A program SHALL NOT write a [type match][term.expression.type-match] containing an [arm][term.arm] whose matched members are all already covered by earlier arms.
:::

:::add{key=rule.type-match.untouchable-outer kind=rule parent=sec.expressions.choosing keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.type-match raises=diag.CCS8505}
A program SHALL NOT unify an unsolved [type variable][term.type.static.variable] introduced outside a [type match][term.expression.type-match] within an [arm][term.arm] of that type match.
:::

:::add{key=rule.type-match.expected-type kind=rule parent=sec.expressions.choosing keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.type-match raises=diag.CCS8506}
A program SHALL NOT write a [type match][term.expression.type-match] whose [arm][term.arm] result types depend on the matched [generic parameter][term.generic-parameter] without an explicit expected or return [static type][term.type.static] annotation.
:::

:::add{key=rule.type-match.overlap-gluing kind=rule parent=sec.expressions.choosing keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.type-match raises=diag.CCS8509}
A program SHALL NOT write two overlapping [arms][term.arm] in a [type match][term.expression.type-match] unless either the earlier arm matches a strict subset of the later arm's members or the two arms are proved equivalent on every member in their uncovered incomparable overlap.
:::
