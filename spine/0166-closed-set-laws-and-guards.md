---
key: spine-0166
title: Spine 166: carried laws on closed sets and static when guards on type match
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** static `when` guards are allowed on `match 'T with` arms for pure specialization-invariant compile-time and platform predicates, refusing runtime-dependent or impure guards (and coeffect dispatch) with `CCS8503`. The project owner's words: "1". The alternative considered was keeping `match 'T with` purely nominal with no `when` guards. The other calls in this set are proposals in their wording.

The hundred-and-thirty-third set of the expression layer. Sets 27 and 150 entered closed-set constraints (`'T : (A | B)`) and static type matching (`match 'T with`), leaving **carried laws** (`'T : (A | B) with Law1, Law2`) and **static `when` guards** on `match 'T with` arms (`| int when Platform.is64Bit -> fast64 | int -> fallback`). In `closed-set-type-constraints.md` §§5.2–5.3, carried laws attach named `prove` theorems to a closed-set constraint and discharge them across every member of the closed set at compile time (`CCS8510` on failure), while static `when` guards allow branching on specialization-invariant compile-time predicates (`CCS8503` if the guard depends on runtime values or unobservable coeffects).

```
closed-set constraint extensions (compile-time only)
├─ carried laws        'T : (int | float) with Assoc(+), Comm(+)
│  ├─ discharges       each named prove law across every member of the closed set       CCS8510
│  └─ transport        discharged laws carry automatically to subsets and intersections
└─ static when guard   match 'T with | int when Platform.is64Bit -> fast64 | int -> fallback
   ├─ allowed for compile-time / platform predicates (runtime values refused: CCS8503)  (decided)
   └─ omitted (Invariant 8): match 'T with matches nominal types only; use if in arm    (not chosen)
```

Where each entry comes from: `closed-set-type-constraints.md` §§1 item 3, 2.1, 2.2, 5.2, and 5.3; sets 27, 39, and 150.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is `'T : (A \| B) with L1, L2`? | A closed-set constraint carrying named `prove` laws (optionally with operator witnesses such as `Assoc(+)`) | `rule.closed-set.carried-laws.discharged` |
| When are carried laws checked? | At compile time across every member of the closed set; any refuted or unsettled law is refused (`CCS8510`) | `rule.closed-set.carried-laws.discharged` |
| Do carried laws hold inside narrowed arms and intersections? | Yes: proved laws transport automatically to any subset of the closed set | `rule.closed-set.carried-laws.transport` |
| May a `match 'T with` arm carry a `when P` guard? | Yes, where `P` is a specialization-invariant compile-time predicate (platform predicates, compile-time constants, or nested type match); runtime values or unobservable coeffects are refused (`CCS8503`). The question of the set | `rule.type-match.static-guard` |
| May `match 'T with` branch on unobservable coeffects (chosen integer width, stack/heap placement, access kind)? | No, refused (`CCS8503`) | `rule.type-match.no-coeffect-dispatch` |

**In a program.**

```clef
let foldMonoid<'T when 'T : (int | float) with Assoc(+)> (z: 'T) (xs: array<'T>) : 'T = ...

let fastHash<'T when 'T : (int | string)> (x: 'T) : int =
    match 'T with
    | int when Platform.is64Bit -> hash64 x
    | int -> hash32 x
    | string -> hashStr x
```

| Written | Gives |
|---|---|
| `'T : (int \| float) with Assoc(+)` | checks `Assoc(+)` for `int` and `float` at compile time (`CCS8510` if any member fails) |
| `'T : (int \| string) with Comm(+)` | refused (`CCS8510`): string `+` is not commutative |
| `\| int when Platform.is64Bit -> fast64 \| int -> fallback` | accepted under Option 1 (`int when Platform.is64Bit` is strictly narrower than `int`, set 150) |
| `\| int when x > 0 -> ...` | refused (`CCS8503`): `x > 0` depends on a runtime value, not a compile-time predicate |
| `\| i32 -> ...` (branching on inferred width) | refused (`CCS8503` / `CCS8706`): physical width is an unobservable coeffect, not a nominal type |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Carried laws cost zero bytes and zero instructions at run time | laws are named `prove` lemmas discharged at compile time (set 39) |
| Calling a function requiring `'T : (int \| float) with Assoc(+)` from an arm already narrowed to `int` succeeds without re-proving | `rule.closed-set.carried-laws.transport` |
| Under Option 1, guard-aware exhaustiveness (`CCS8507`), dead-arm checking (`CCS8508`), and priority/gluing (`CCS8509`, set 150) account for the static guard predicates | `rule.type-match.static-guard` and set 150 |
| Under Option 2, writing `\| int -> if Platform.is64Bit then fast64 else fallback` still eliminates the dead branch at compile time with zero extra `match 'T with` guard machinery | constant folding / ProofKernel elision |

**Four calls I made.**

1. **Drafted with static `when` guards on `match 'T with` arms (`CCS8503` on runtime-dependent guards), matching `closed-set-type-constraints.md` §5.3.** This is the question of the set. Static `when` guards let a single `match 'T with` specialize on both type and target platform (`| int when Platform.is64Bit -> ...`), at the cost of coupling `match 'T with` exhaustiveness, dead-arm, and gluing checks to ProofKernel guard reasoning.
2. **Always include `rule.type-match.no-coeffect-dispatch` (`CCS8503`),** even if static `when` guards are dropped: `match 'T with` never observes Baker-selected widths, placement, or access kinds.
3. **Enter `CCS8503` and `CCS8510` directly from `closed-set-type-constraints.md`.**
4. **Leave multi-variable relational constraints (`'T : ('A | 'B)`), conjunctive `&` type patterns, and constrained type abbreviations to a follow-up set.**

**The alternative.** Drop `when` guards from `match 'T with` (Invariant 8): keep carried laws (`with Law1, Law2`, `CCS8510`) and `CCS8503` (no coeffect dispatch), and keep `match 'T with` purely nominal — authors branch on `Platform.is64Bit` with ordinary `if` inside the nominal arm, keeping `match 'T with` exhaustiveness and overlap checking purely bitset-based.

**Left to later sets.**

- Relational multi-variable closed-set constraints (`'T : ('A | 'B)`, `CCS8504`) and conjunctive `&` type patterns.
- Constrained type abbreviations (`type Tag<'T when 'T : (A | B)> = 'T`) and `CCS8511` / `CCS8514`.
- `match 'T with` inside erased contract bodies (`require`, `ensure`, `prove`).

**Found in the chapters, not resolved.**

- **The chapter specifies both carried laws (`§5.2`, `CCS8510`) and static `when` guards (`§5.3`, `CCS8503`)** with full row-restricted guard remainder tracking.

:::add{key=diag.CCS8503 kind=diagnostic parent=sec.expressions.choosing after=diag.CCS8512 code=CLEF4007}
# CCS8503
A type match attempts to branch on an unobservable coeffect (such as numeric width, placement, or access kind) or uses an impure or runtime-dependent `when` guard.
:::

:::add{key=diag.CCS8510 kind=diagnostic parent=sec.types.generic-parameters after=diag.member-constraint.not-met code=CLEF3031}
# CCS8510
A carried law attached to a closed-set constraint failed or could not be proved for one or more members of the closed set.
:::

:::add{key=rule.closed-set.carried-laws.discharged kind=rule parent=sec.types.generic-parameters keyword="SHALL NOT" binds=term.party.program
       subject=term.constraint.closed-set raises=diag.CCS8510}
A program SHALL NOT attach a carried law (`with Law`) to a [closed-set constraint][term.constraint.closed-set] where that law is refuted or unsettled for any member of the closed set at [compile time][term.phase.compile-time].
:::

:::add{key=rule.closed-set.carried-laws.transport kind=rule parent=sec.types.generic-parameters keyword=SHALL binds=term.party.implementation
       subject=term.constraint.closed-set}
Where carried laws on a [closed-set constraint][term.constraint.closed-set] are discharged, the implementation SHALL transport that evidence automatically to every subset and intersection of that closed set without re-proving it.
:::

:::add{key=rule.type-match.no-coeffect-dispatch kind=rule parent=sec.expressions.choosing keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.type-match raises=diag.CCS8503}
A program SHALL NOT branch in a [type match][term.expression.type-match] on an unobservable coeffect such as compiler-selected numeric width, memory placement, or [access kind][term.access-kind].
:::

:::add{key=rule.type-match.static-guard kind=rule parent=sec.expressions.choosing keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.type-match raises=diag.CCS8503}
A program SHALL NOT write a `when` guard on an [arm][term.arm] of a [type match][term.expression.type-match] whose predicate depends on runtime values or is not a [pure][term.pure] specialization-invariant compile-time predicate.
:::
