---
key: spine-0185
title: Spine 185: tan totality, constant poles, and sqrt at zero
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** `tan` is total on runtime representable floats (requiring no pole proof, while exact real constant poles like `tan (pi / 2.0)` are refused via set 134), and `sqrt` accepts every non-negative real `x >= 0.0` (`sqrt 0.0 = 0.0`, confirming sets 83 and 104). The project owner's words: "1". The alternatives considered were making `tan` partial on all floats and tightening `sqrt` to strictly `x > 0.0`. The other calls in this set are proposals in their wording.

Closes two open side-calls from sets 83 and 104 on elementary real functions:
1. **`tan` totality vs pole partiality (set 104 call 3 & set 106):** Set 104 made `tan a` **total** on `float` because its poles are odd multiples of $\pi/2$ (irrational, hence never exactly representable in any binary IEEE, posit, or fixed-point format), whereas set 106 made `tanPi a` **partial** (refusing half-integers `0.5`, `1.5`, `-0.5`, which *are* exactly representable). Under sets 107 and 134, a **real constant expression** evaluates on the exact real numbers before rounding once — so `tan (pi / 2.0)` hits an exact pole and is refused (`diag.real-constant.no-value`), while runtime `tan x` stays total.
2. **`sqrt` domain wording (set 83):** Explicitly confirms set 83's reading of `"positive"` as `"not negative"` (`x >= 0.0`, so `sqrt 0.0 = 0.0`).

```
elementary real function domains (sets 83, 104, 106, 107, 134)
├─ sqrt x
│  ├─ x >= 0.0 ("not negative"; sqrt 0.0 = 0.0)                          (decided, confirms set 83)
│  └─ x > 0.0 (strictly positive; sqrt 0.0 refused)                      (not chosen)
└─ tan x  (contrast tanPi x in set 106, which is partial at half-integers)
   ├─ total on runtime floats (no binary representation equals (k+1/2)*pi);
   │  exact real constant poles like tan (pi / 2.0) refused (set 134)     (decided)
   └─ partial on all floats (must prove x avoids (k + 1/2) * pi)          (not chosen)
```

Where each entry comes from: the decision; sets 47, 83, 104, 106, 107, and 134.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Is `tan x` total on runtime values of the real kind? | Yes: no binary floating-point, posit, or fixed-point representation holds an exact odd multiple of $\pi/2$, so runtime `tan x` requires no pole proof (contrast `tanPi x`, set 106) (decided) | `rule.elementary.tan.total-on-representations` |
| What happens to `tan (pi / 2.0)` in a real constant expression? | Refused (`diag.real-constant.no-value`, set 134): evaluated on the exact real numbers, $\pi/2$ is a pole with no real value | `rule.elementary.tan.constant-pole-refused` |
| Is `sqrt 0.0` accepted (`x >= 0.0`) or refused (`x > 0.0`)? | Accepted: `sqrt` is defined for every non-negative real (`x >= 0.0`), and `sqrt 0.0` is `0.0` (decided) | `rule.sqrt.zero-included` |

**In a program.**

| Written | Gives (Option 1) |
|---|---|
| `tan x` (for any runtime `x : float`) | accepted without a pole proof (rounded to the result representation; range-enclosure checks still apply per set 171) |
| `tan (pi / 2.0)` (a real constant expression) | refused (`diag.real-constant.no-value`): exact pole on the real numbers |
| `tan (3.0 * pi / 2.0)` (a real constant expression) | refused (`diag.real-constant.no-value`) |
| `tanPi 0.5` | still refused (set 106: `0.5` is an exact representable pole of `tanPi`) |
| `sqrt 0.0` | `0.0` (accepted under `x >= 0.0`; refused under Option 3 `x > 0.0`) |
| `if x >= 0.0 then sqrt x else 0.0` | accepted |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Even though `tan x` is total on representable inputs, an input whose range enclosure spans an odd multiple of $\pi/2$ has an unbounded output range enclosure and is still caught at representation commitment (set 171) | set 171 and `rule.elementary.tan.total-on-representations` |
| `tanPi` remains partial (set 106) because `0.5`, `1.5`, `-0.5` are exact binary values | set 106 |
| `sqrt (x * x)` is always accepted because `x * x >= 0.0` (which would fail at `x = 0.0` if `sqrt` required `x > 0.0`) | `rule.sqrt.zero-included` |

**Three calls I made.**

1. **Keep `tan` total on runtime representable reals while refusing exact constant poles (`tan (pi / 2.0)`) via set 134.** This is the main question of the set. Requiring a pole proof for runtime `tan x` on arbitrary radians would force awkward irrational-multiple inequalities (`x <> (k + 1/2) * pi`) even though no binary float equals $\pi/2$; meanwhile, set 171's range-enclosure check already refuses any interval crossing a pole, and set 134 refuses exact constant poles like `tan (pi / 2.0)`.
2. **Confirm `sqrt` includes `0.0` (`x >= 0.0`, `sqrt 0.0 = 0.0`).** Strictly `x > 0.0` would reject `sqrt (x * x + y * y)` at the origin `(0.0, 0.0)` and `sqrt (max 0.0 x)` (set 83's own examples).
3. **Reuse `diag.real-constant.no-value` (set 134),** adding no new terms or diagnostics.

**The alternatives.**
- **Make `tan` partial on all `float` values** (requiring a compile-time proof that `x` avoids odd multiples of $\pi/2$, uniform with `tanPi` in set 106), while keeping `sqrt` domain `x >= 0.0`.
- **Keep `tan` total on runtime `float` values, but tighten `sqrt` to strictly `x > 0.0`** (refusing `sqrt 0.0`).

**Left to later sets.**

- Range-enclosure transfer functions for transcendentals (`exp`, `log`, `sin`, `cos`, `tan`, `sqrt`).

**Found in the chapters, not resolved.**

- **No chapter specifies whether `tan` is total or partial,** or whether `sqrt 0.0` is permitted (sets 83 and 104 noted the chapters supply no domain rules for elementary functions).

:::add{key=rule.elementary.tan.total-on-representations kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.elementary-function.trigonometric}
On representable finite [values][term.value] of the [real kind][term.numeric-kind.real] at run time, the implementation SHALL treat `tan` as a total operation requiring no pole proof.
:::

:::add{key=rule.elementary.tan.constant-pole-refused kind=rule parent=sec.expressions.operators keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.real-constant raises=diag.real-constant.no-value}
A program SHALL NOT write a [real constant expression][term.expression.real-constant] applying `tan` to an exact odd multiple of `pi / 2.0` (which has no value on the real numbers).
:::

:::add{key=rule.sqrt.zero-included kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.numeric-kind.real}
The implementation SHALL accept `0.0` in the domain of `sqrt` (every non-negative real `x >= 0.0`) and give `sqrt 0.0` the [value][term.value] `0.0`.
:::
