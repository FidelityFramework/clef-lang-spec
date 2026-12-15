---
key: spine-0198
title: Spine 198: stepped ranges in for loops
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-15:** Clef allows stepped `for i in a .. s .. b do body` loops, reusing set 183's `term.range.stepped` (`s <> 0` `required` compile-time proof per set 13), providing downward and strided counting loops with static bounds premises and termination by form. The project owner's words: "1". The alternative considered was keeping `for` loops unit-step (`a .. b`) only. Sets 183 and 196 (`gram.expr`) are updated the same day. The other calls in this set are proposals in their wording.

A direct follow-up to decided sets 41 (`for i in a .. b do body`) and 183 (`term.range.stepped`: `a .. s .. b` inside `seq { a .. s .. b }`, which left *"Whether stepped `for i in a .. s .. b do body` is also allowed"* on line 69). Set 41 dropped F#'s `for i = a to b do` and `for i = a downto b do` loops under Invariant 8, leaving `for i in a .. b do body` for ascending unit-step loops only. Now that set 183 has entered **`term.range.stepped`** (`a .. s .. b`, where `s` has the integer type of the bounds and `s <> 0` is enforced as a `required` compile-time proof per set 13), allowing **`for i in a .. s .. b do body`** gives Clef clean downward (`for i in n .. -1 .. 0 do`) and strided (`for i in 0 .. 2 .. n do`) counting loops that terminate by form, with zero new syntax beyond the stepped range already in the language.

```
for loop over a range
├─ for i in a .. b do body          unit-step ascending integers a..b                     (set 41, decided)
└─ for i in a .. s .. b do body     stepped range a .. s .. b (s <> 0 required, set 183)
   ├─ allowed: downward (n .. -1 .. 0) & strided (0 .. 2 .. n) counting loops             (decided)
   │  (reuses term.range.stepped from set 183; terminates by form; i is a value, not mutable)
   └─ or not added: keep 'for' over unit-step 'a .. b' only (use 'for i in seq { a .. s .. b }' or 'while') (not chosen)
```

Where each entry comes from: `expressions.md`, "Sequence Iteration Expressions"; sets 13, 41, and 183.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| May a `for` loop iterate directly over a stepped range `for i in a .. s .. b do body`? | Yes: `a`, `s`, and `b` are demanded once each, then `body` is demanded once for each integer of the stepped range `a .. s .. b` with `i` naming that value, giving `()` (decided) | `rule.for.stepped-range.demand` |
| What type has the loop variable `i`? | The integer static type of the bounds and step (including any measure) | `rule.for.stepped-range.variable-type` |
| What premise is known about `i` inside `body`? | Where `s > 0`, `a <= i <= b` (and `i - a` is a multiple of `s`); where `s < 0`, `b <= i <= a` (and `a - i` is a multiple of `-s`) | `rule.for.stepped-range.premise` |

**In a program.**

| Written | Gives (Option 1: stepped `for` allowed) | Gives (Option 2: unit-step only) |
|---|---|---|
| `for i in 10 .. -1 .. 0 do visit i` | visits `10, 9, ..., 0`; terminates by form | refused: write `for i in seq { 10 .. -1 .. 0 } do` or `while` |
| `for i in 0 .. 2 .. 8 do visit i` | visits `0, 2, 4, 6, 8` (`0 <= i <= 8` and `i` even known in body) | refused |
| `for i in 1 .. -1 .. 8 do visit i` | 0 iterations, gives `()` | refused |
| `for i in 0 .. 0 .. 8 do visit i` | refused at compile time (`s <> 0` required obligation refuted, set 183) | refused |
| `for i in 0 .. step .. n do visit i` (nothing known of `step`) | refused at compile time (`step <> 0` unproved `required` obligation, set 183) | refused |
| `if step <> 0 then for i in 0 .. step .. n do visit i` | accepted: branch premise proves `step <> 0` | refused |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `s` must have the same integer type as `a` and `b` (`CCS8003`), and `s <> 0` is enforced as a `required` compile-time proof | set 183 (`rule.range.step-type`, `rule.range.step-required`) |
| The loop has type `unit` and its body must have type `unit` (`diag.sequential.value-dropped`) | set 41 (`rule.for.type-is-unit`, `rule.for.body-is-unit`) |
| `for i in a .. s .. b do body` always terminates (once `s <> 0` is proved), because `a`, `s`, and `b` are fixed before the first iteration and `i` cannot be reassigned | `rule.for.stepped-range.demand` and set 41 |
| Under Option 2 (unit-step only), this set is withdrawn under Invariant 8 and stepped iteration uses `for i in seq { a .. s .. b } do body` (set 183) | Invariant 8 and set 183 |

**Three calls I made.**

1. **Allow `for i in a .. s .. b do body` directly as a counting loop.** This was the question of the set, and it is decided so. Since set 41 dropped `for i = a downto b` and set 183 already entered `term.range.stepped`, letting `for` iterate directly over `a .. s .. b` avoids forcing a lazy `seq` wrapper (and losing the direct termination/bounds premises) just to count downward or by stride 2.
2. **Preserve the exact `i` bounds premise for both `s > 0` and `s < 0`,** enabling bounds-check elimination on `arr.[i]` in reverse array loops (`for i in arr.Length - 1 .. -1 .. 0 do ... arr.[i] ...`).
3. **Reuse all typing and `s <> 0` proof rules from set 183 with zero new terms or diagnostics.**

**The alternative, not chosen.** Keep `for` loops over unit-step `a .. b` only (withdrawing this set under Invariant 8). Programmers needing downward or strided iteration write `for i in seq { n .. -1 .. 0 } do body` (using set 183) or an explicit `while` loop with `decreases`.

**Left to later sets.**

- Loop `invariant` entry/step/exit premises generalized to a stepped range `a .. s .. b` (mirroring set 41's `i + 1` rule with `i + s`).

**Found in the chapters, not resolved.**

- **`expressions.md` "Sequence Iteration Expressions"** treats `for p in e1 .. s .. e2 do` by desugaring through an enumerator on a range expression, without giving static bounds premises for reverse or strided array indexing.

:::add{key=rule.for.stepped-range.demand kind=rule parent=sec.expressions.loops keyword=SHALL binds=term.party.implementation
       subject=term.expression.loop.for}
Where the [value][term.value] of the [for loop][term.expression.loop.for] `for i in a .. s .. b do body` is [demanded][term.demand], the implementation SHALL demand `a`, `s`, and `b` once each in order, then demand `body` once for each integer of the [stepped range][term.range.stepped] `a .. s .. b`, in order, with `i` naming that integer, and then give `()`.
:::

:::add{key=rule.for.stepped-range.variable-type kind=rule parent=sec.expressions.loops keyword=SHALL binds=term.party.implementation
       subject=term.expression.loop.for outcome=term.type.static.numeric}
The implementation SHALL give the name `i` of a [for loop][term.expression.loop.for] `for i in a .. s .. b do body` the [static type][term.type.static] of the bounds and step of the [stepped range][term.range.stepped].
:::

:::add{key=rule.for.stepped-range.premise kind=rule parent=sec.expressions.loops keyword=SHALL binds=term.party.implementation
       subject=term.expression.loop.for outcome=term.premise}
In the body of a [for loop][term.expression.loop.for] `for i in a .. s .. b do body`, the implementation SHALL record as a [premise][term.premise] that where the [value][term.value] of `s` is greater than zero, `i` lies between `a` and `b` inclusive (`a <= i <= b`) and `i - a` is a multiple of `s`, and where `s` is less than zero, `i` lies between `b` and `a` inclusive (`b <= i <= a`) and `a - i` is a multiple of `-s`.
:::
