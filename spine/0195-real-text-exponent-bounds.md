---
key: spine-0195
title: Spine 195: scientific-notation exponent bounds for real text formatting
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** default real-to-text formatting in `$"{x}"` uses plain decimal notation for zero and nonzero magnitudes in `[10^-6, 10^21)`, and lowercase `e` scientific notation outside that interval, identically across native targets and JSIR (matching ECMA-262 / JavaScript). The project owner's words: "1". The alternatives considered were keeping set 79's literal `[10^-7, 10^21)` wording and using tighter F# / .NET-style `[10^-4, 10^15]` thresholds. Set 79 (`rule.interpolated-string.real-form` and call 1a) is updated the same day. The other calls in this set are proposals in their wording.

Closes the open "exponent bounds" item from set 79 (`0079-interpolated-strings.md`, lines 12, 80, and 144). Set 79 decided that formatting a real number in an interpolated string hole (`$"{x}"`) produces the shortest decimal numeral that reads back to the same value in the hole's representation, and added `rule.interpolated-string.real-form` specifying when default formatting switches from plain decimal notation (`0.00001`) to scientific notation (`1e-7`, `1e30`), flagging *"where it starts is my call"*. Set 79 call 1a wrote *"at least 10^21 or less than 10^-7 in size ... The two bounds are the ones JavaScript uses"* — however, **ECMA-262 / JavaScript (`Number::toString`) actually uses `[10^-6, 10^21)`** (switching to scientific notation strictly below `10^-6`, so `1e-6` formats as `"0.000001"` and `1e-7` formats as `"1e-7"`), whereas set 79's prose wrote `[10^-7, 10^21)` (one power of ten lower at the bottom end), and **F# / .NET (`$"{x}"`) uses `[10^-4, 10^15]`** (switching at `1e-5` -> `"1E-05"` and above 15 significant digits). Because Clef compiles identically to native LLVM and JSIR, locking the exact threshold settles cross-target string parity.

```
default real-to-text formatting in $"{x}"  (shortest round-trip decimal, set 79)
├─ plain decimal notation   (with '.' and >= 1 digit each side, e.g. "0.0", "2.0", "0.000001")
└─ scientific notation      (lowercase 'e', e.g. "1e-7", "1e21")
   └─ threshold interval for plain decimal (for nonzero |x|):
      ├─ [10^-6, 10^21)     matches ECMA-262 / JavaScript exactly (zero JSIR drift)      (decided)
      ├─ [10^-7, 10^21)     keeps set 79's literal drafted wording as-is                 (not chosen)
      └─ [10^-4, 10^15]     matches F# / .NET general format thresholds (lowercase 'e')  (not chosen)
```

Where each entry comes from: set 79 (`rule.interpolated-string.real-form` and call 1a); ECMA-262 `Number::toString`; empirical `dotnet fsi` check for F# / .NET; set 6 (JSIR target).

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Over what magnitude interval does default real formatting (`$"{x}"`) use plain decimal notation rather than `e` scientific notation? | Zero and nonzero magnitudes in `[10^-6, 10^21)`, switching to lowercase `e` scientific notation for `0 < \|x\| < 10^-6` or `\|x\| >= 10^21`, identically on native and JSIR targets (decided) | `rule.interpolated-string.real-exponent-bounds` |

**In a program.** I ran the F# column with `dotnet fsi --nologo --exec`.

| Written | Option 1: `[10^-6, 10^21)` (JS / JSIR) | Option 2: `[10^-7, 10^21)` (set 79 text) | Option 3: `[10^-4, 10^15]` (F# thresholds) | F# (ran) |
|---|---|---|---|---|
| `$"{0.0}"` | `"0.0"` | `"0.0"` | `"0.0"` | `"0"` |
| `$"{0.0001}"` (`1e-4`) | `"0.0001"` | `"0.0001"` | `"0.0001"` | `"0.0001"` |
| `$"{0.00001}"` (`1e-5`) | `"0.00001"` | `"0.00001"` | `"1e-5"` | `"1E-05"` |
| `$"{0.000001}"` (`1e-6`) | `"0.000001"` | `"0.000001"` | `"1e-6"` | `"1E-06"` |
| `$"{1e-7}"` | `"1e-7"` | `"0.0000001"` | `"1e-7"` | `"1E-07"` |
| `$"{1e-8}"` | `"1e-8"` | `"1e-8"` | `"1e-8"` | `"1E-08"` |
| `$"{1e15}"` | `"1000000000000000.0"` | `"1000000000000000.0"` | `"1000000000000000.0"` | `"1000000000000000"` |
| `$"{1e20}"` | `"100000000000000000000.0"` | `"100000000000000000000.0"` | `"1e20"` | `"1E+20"` |
| `$"{1e21}"` | `"1e21"` | `"1e21"` | `"1e21"` | `"1E+21"` |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| On `--target jsir`, matching ECMA-262's `[10^-6, 10^21)` threshold eliminates a hidden off-by-one-decade discrepancy at `1e-7` between native LLVM and JSIR | `rule.interpolated-string.real-exponent-bounds` |
| Lowercase `e` (without a mandatory `+` or leading zero on exponents) stays uniform with set 79 (`"1e30"`, `"1e-7"`) | set 79 (`rule.interpolated-string.real-form`) |
| Upon decision, set 79's `rule.interpolated-string.real-form` and call 1a are updated in one pass to agree with the chosen interval | set 79 |

**Two calls I made.**

1. **Use `[10^-6, 10^21)` (Option 1), correcting set 79's off-by-one-decade lower bound to match ECMA-262 / JavaScript's actual threshold.** This was the question of the set, and it is decided so. Set 79 explicitly intended JavaScript's bounds (*"The two bounds are the ones JavaScript uses"*), where `1e-6` is the smallest plain decimal (`"0.000001"`) and `1e-7` switches to `"1e-7"`. Keeping the exact ECMA-262 interval gives clean native/JSIR parity.
2. **Update `0079-interpolated-strings.md` (`rule.interpolated-string.real-form` and call 1a) in the same pass** to `[10^-6, 10^21)`.

**The alternatives, not chosen.**
- **Option 2 (`[10^-7, 10^21)`):** Confirm set 79's literal drafted text (`1e-7` prints `"0.0000001"`, `1e-8` prints `"1e-8"`).
- **Option 3 (`[10^-4, 10^15]`):** Use tighter F# / .NET-style thresholds (`1e-5` prints `"1e-5"`, `1e16` prints `"1e16"`), keeping plain decimals shorter at the cost of differing from JS `Number.prototype.toString`.

**Left to later sets.**

- Explicit formatting functions (`Format.fixed`, `Format.scientific`, or `{x:F2}` format specifiers if added).

**Found in the chapters, not resolved.**

- **No chapter in `clef-lang-spec` defines `Format.float` or gives scientific-notation exponent thresholds** (already noted in set 79).
- **Set 79 call 1a attributed `10^-7` to JavaScript,** whereas ECMA-262 `Number::toString` switches at `10^-6` (`1e-6 -> "0.000001"`, `1e-7 -> "1e-7"`).

:::add{key=rule.interpolated-string.real-exponent-bounds kind=rule parent=sec.expressions.strings keyword=SHALL binds=term.party.implementation
       subject=term.expression.interpolated-string.hole}
For a [hole][term.expression.interpolated-string.hole] of the [real kind][term.numeric-kind.real] formatted by default real-to-text conversion, the implementation SHALL use plain decimal notation where the number is zero or its magnitude lies in the interval `[10^-6, 10^21)`, and lowercase `e` scientific notation outside that interval, identically across native targets and the [JSIR compilation target][term.setting.compilation.target.jsir].
:::
