---
key: spine-0200
title: Spine 200: zero to the power zero
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-15:** `0 ** 0 = 1` on integers and `0.0 ** 0.0 = 1.0` (`0.0 ** 0 = 1.0`) on reals, matching IEEE 754 `pow(0, 0) = 1`, JSIR, F#, and set 98's empty-product convention. The project owner's words: "1". The alternatives considered were making real-exponent `0.0 ** 0.0` partial and making both `0 ** 0` and `0.0 ** 0.0` partial. The other calls in this set are proposals in their wording.

Explicitly confirms or revises set 98's unasked call 6 (`0098-power.md`, lines 74 and 83). Set 98 decided that Clef has the power operator `**` and allows constant exponents on measured bases, while leaving call 6 — that **`0 ** 0 = 1`** and **`0.0 ** 0.0 = 1.0`** — unasked. That matches IEEE 754 `pow(0, 0) = 1`, F# (`0.0 ** 0.0 = 1.0`, `pown 0 0 = 1`), and discrete/polynomial identities ($\sum a_k x^k$ at $x = 0$). However, on the real numbers $0^0$ is an indeterminate limit form ($\lim_{y \to 0^+} 0^y = 0$ whereas $\lim_{x \to 0^+} x^0 = 1$), and set 104 explicitly decided that `atan2 0.0 0.0` is refused as a `required` compile-time proof (`not (x = 0.0 && y = 0.0)`). This set settles whether Clef keeps `0 ** 0 = 1` and `0.0 ** 0.0 = 1.0`, splits integer (`1`) from real (partial, requiring `a > 0.0 || b > 0.0`), or refuses both as partial.

```
a ** b when a = 0 and b = 0
├─ integer 0 ** 0  and  real 0.0 ** 0.0  both give 1 / 1.0 (IEEE 754 pow & set 98)       (decided)
├─ integer 0 ** 0 = 1, but real 0.0 ** 0.0 is partial (requires a > 0.0 || b > 0.0)      (not chosen)
└─ both 0 ** 0 and 0.0 ** 0.0 are partial (requires not (a = 0 && b = 0))                (not chosen)
```

Where each entry comes from: IEEE 754-2019 `pow` / `pown`; sets 13, 98, and 104.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What are the values of `0 ** 0` and `0.0 ** 0.0`? | `1` on integers and `1.0` on reals, matching IEEE 754 `pow(0, 0) = 1`, F#, and the empty-product convention (confirming set 98) (decided) | `rule.power.zero-to-zero` |

**In a program.** I ran the F# column with `dotnet fsi --nologo --exec`.

| Written | Option 1 (both `1` / `1.0`) | Option 2 (int `1`, real partial) | Option 3 (both partial) | F# (ran) |
|---|---|---|---|---|
| `0 ** 0` | `1` | `1` | refused (indeterminate `0 ** 0`) | `pown 0 0 = 1` |
| `0.0 ** 0` (real base, integer exponent `0`) | `1.0` | `1.0` | refused | `pown 0.0 0 = 1.0` |
| `0.0 ** 0.0` (real exponent) | `1.0` | refused (`required` proof `a > 0.0 \|\| b > 0.0`) | refused | `1.0` |
| `x ** 0` (any `x`) | `1` (total for `b >= 0`) | `1` | refused unless `x <> 0` proved | `1` |
| `x ** y` with `x >= 0.0` and `y >= 0.0` proved | accepted | refused unless `x > 0.0 \|\| y > 0.0` proved | refused unless `x > 0.0 \|\| y > 0.0` proved | accepted (`1.0` at `0, 0`) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Under Option 1, polynomial evaluation `c * (x ** k)` works seamlessly at `x = 0.0`, `k = 0` without a special-case branch, and real `a ** b` needs only `a > 0.0 || (a = 0.0 && b >= 0.0)` | `rule.power.zero-to-zero` and set 98 (`rule.power.partial`) |
| Under Option 1, native hardware/libm `pow(0.0, 0.0)` and JS `0 ** 0` (`Math.pow(0, 0)`) both already return `1.0` with zero extra guard | IEEE 754 and ECMA-262 |
| Under Option 2, real `a ** b` (with a real exponent `b`) strengthens set 98's `rule.power.partial` to `a > 0.0 || (a = 0.0 && b > 0.0)`, catching accidental `0.0 ** 0.0` limit singularities at compile time just as `atan2 0.0 0.0` does in set 104 | set 98 and set 104 |

**Two calls I made.**

1. **Confirm Option 1 (`0 ** 0 = 1` and `0.0 ** 0.0 = 1.0`), matching set 98, IEEE 754 `pow`, ECMA-262, and F#.** This was the question of the set, and it is decided so. Unlike `atan2 0.0 0.0` (where a zero vector truly has no angle, and returning `0.0` silently invents an arbitrary direction), `x ** 0 = 1` is the universal empty-product identity in algebra, IEEE 754, and JSIR.
2. **Keep `0.0 ** n` (with an integer exponent `n >= 0`) grouped with integer exponents:** `0.0 ** 0` is an empty product of 0 factors (`1.0`).

**The alternatives, not chosen.**
- **Option 2 (split integer vs real exponent):** Keep `0 ** 0 = 1` and `0.0 ** 0 = 1.0` for integer exponents, but make real-exponent `a ** b` partial at `(0.0, 0.0)` (requiring `a > 0.0 || b > 0.0` as a `required` proof, updating set 98 `rule.power.partial`).
- **Option 3 (refuse both):** Require `not (a = 0 && b = 0)` as a `required` proof for both integer and real exponents (updating set 98 `rule.power.partial` and `term.arithmetic.power`).

**Left to later sets.**

- Representation overflow bounds for `a ** b` and `exp a` (left from sets 98 and 104; governed by sets 170 and 171's range-enclosure discipline).

**Found in the chapters, not resolved.**

- **No chapter in `clef-lang-spec` defines `**` or states a rule for `0 ** 0` / `0.0 ** 0.0`** (already noted in set 98).

:::add{key=rule.power.zero-to-zero kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.arithmetic.power}
The implementation SHALL evaluate the [power][term.arithmetic.power] `a ** b` where both `a` and `b` are zero to `1` on the [integer kind][term.numeric-kind.integer] (`0 ** 0 = 1`) and to `1.0` on the [real kind][term.numeric-kind.real] (`0.0 ** 0.0 = 1.0`, `0.0 ** 0 = 1.0`), matching IEEE 754 `pow(0, 0) = 1` and the empty-product convention.
:::
