---
key: spine-0170
title: Spine 170: integer width inference and range enclosure
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** a reachable integer whose range remains unobservable or unbounded at concrete representation commitment is refused at compile time (requiring a guard, contract, or fixed boundary); the implementation never silently guesses a default width such as `i64`. The project owner's words: "1". The alternative considered was falling back to the target's native signed word-sized integer. The other calls in this set are proposals in their wording.

Set 24 established that Clef has a single integer numeric kind (`int`) with no width-named types (`int8`, `int32`, `uint64`) and no literal width suffixes, and set 47 entered `term.representation` ("chosen by the implementation at compile time, not part of the static type") while leaving how integer representations are chosen to a later set. `width-inference.md` specifies **width inference as a compile-time coeffect**: the implementation computes a **range enclosure** `[a, b]` for every integer expression and selects signedness and bit width (`ceil(log2(b + 1))` unsigned when `a >= 0`; `1 + ceil(log2(max(|a|, b + 1)))` signed when `a < 0`) so that no operation or intermediate result silently overflows, wraps, or saturates. Crossing a fixed representation boundary (wire format, MMIO register, C ABI) whose interval does not cover `[a, b]` is a hard error (`CCS8012`), and a reachable integer whose range remains unobservable or unbounded at representation commitment is refused at compile time.

```
integer representation selection (compile-time coeffect; never part of static type)
├─ range enclosure [a, b]        derived from literals, arithmetic, guards, contracts, and fixed boundaries
├─ signedness & bit width        a >= 0 -> unsigned ceil(log2(b + 1));  a < 0 -> signed 1 + ceil(log2(max(|a|, b + 1)))
├─ zero silent overflow          no silent wrap, truncation, or saturation; intended loss written as %, clamp, etc.
├─ fixed boundary coverage       wire / MMIO / C ABI boundary must cover [a, b]  (CCS8012 if not covered)
└─ unobservable / unbounded integer range at representation commitment
   ├─ refused at compile time: require a guard, contract, or boundary (matches width-inference.md §6)  (decided)
   └─ fall back to target native signed register width (platform word size)                            (not chosen)
```

Where each entry comes from: `width-inference.md` §§1–10; `numeric-selection.md` §§2, 5; sets 6, 24, 44, and 47.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is a range enclosure? | The compile-time interval `[a, b]` enclosing every numeric value an expression can take at run time | `term.range-enclosure` |
| How are an integer's signedness and bit width chosen? | From its bounded range enclosure `[a, b]` and target capabilities: unsigned `ceil(log2(b + 1))` when `a >= 0`, signed `1 + ceil(log2(max(|a|, b + 1)))` when `a < 0` | `term.representation.integer`, `rule.width-inference.from-range` |
| May integer arithmetic silently wrap, truncate, or saturate? | No: every reachable value and intermediate result must fit its selected representation; intended loss is written as arithmetic (`%`, `clamp`) | `rule.width-inference.no-silent-overflow` |
| What happens at a fixed representation boundary (wire schema, MMIO, C ABI) whose interval does not cover `[a, b]`? | Refused at compile time (`CCS8012`) | `rule.width-inference.boundary-coverage` |
| What happens if a reachable integer's range remains unobservable / unbounded at representation commitment? | Refused at compile time: the implementation does not guess a default width. The question of the set | `rule.width-inference.unbounded-refused` |

**In a program.**

| Written | Range enclosure | Selected representation / outcome |
|---|---|---|
| `let x = 200` | `[200, 200]` | unsigned 8-bit (`u8` covers `[0, 255]`) |
| `let a = 200; let b = 200; a + b` | `[400, 400]` | unsigned 9-bit / `u16` (no silent `u8` wrap to `144`) |
| `let f (x: int) = require (0 <= x && x <= 100); x * x` | `[0, 10000]` | unsigned 14-bit / `u16` |
| `let d = a - b` (where `a, b` in `[0, 255]`) | `[-255, 255]` | signed 9-bit / `i16` |
| passing `x` with range `[0, 300]` into a `u8` wire field | `[0, 300]` not in `[0, 255]` | refused (`CCS8012`) |
| passing `clamp 0 255 x` into a `u8` wire field | `[0, 255]` in `[0, 255]` | accepted |
| exported entry `let f (x: int) = x + 1` with no bound on `x` | unbounded `[-inf, +inf]` | refused under Option 1 (`diag.integer.range-unbounded`) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Clef has no `int8`, `int32`, `uint64`, literal width suffixes, or representation-cast operators (`byte`, `int64`) | set 24 and Invariant 8 |
| The integer's width is a coeffect, not part of its static type: two integers with different analyzed widths still unify as `int` | sets 24, 47, and `rule.width-inference.from-range` |
| On a CPU target, the backend maps a minimum required width (e.g. 9-bit unsigned) to the smallest native register/storage width that covers it (e.g. `u16`), while FPGA/bit-level targets can use exact 9-bit width | `rule.width-inference.from-range` ("at least") and `term.setting.compilation.target` |
| Wrapping modular arithmetic is written explicitly as `x % 256` (or `Bits.*` on bounded non-negative values, set 140), never via silent overflow | `rule.width-inference.no-silent-overflow` |

**Four calls I made.**

1. **Refuse an unobservable / unbounded integer range at representation commitment** (`rule.width-inference.unbounded-refused`). This is the question of the set, matching `width-inference.md` §6 ("The compiler SHALL NOT silently pick a default width (e.g., `i64`) when the range is unobservable") and §10 item 5. A silent fallback to `i64` would reintroduce silent overflow at `2^63` and undermine zero-silent-overflow.
2. **Enter `CCS8012` for boundary / capacity non-coverage** directly from `width-inference.md` §7 and `numeric-selection.md` §5.
3. **State the minimum required width ("at least `ceil(log2(b+1))` ..."),** rather than forcing exact non-power-of-two widths on CPU targets, so CPU/MCU/GPU/FPGA targets all satisfy the same rule by choosing their tightest covering native width.
4. **One diagnostic with a name and no code (`diag.integer.range-unbounded`),** because `width-inference.md` §6 requires a compile-time error for unobservable integer ranges without assigning a `CCS` code to it.

**The alternative.** Fall back to the target's native signed word-sized integer (`term.setting.platform.word-size`, e.g. `i64` on 64-bit CPU, `i32` on 32-bit MCU) when an integer's range is unobservable at representation commitment — trading strict zero-silent-overflow on unbounded inputs for frictionless prototyping of unconstrained `let f (x: int) = x + 1` entry points (parallel to bare `float` defaulting to `f64` in `numeric-selection.md` §6).

**Left to later sets.**

- Fixed-width boundary declaration syntax (BAREWire schemas, MMIO register structs, C ABI extern declarations).
- Loop-invariant and recursive range widening strategies in the range analyzer.
- Whether `CCS8012` is also shared by real representation non-coverage (or gets a separate code).

**Found in the chapters, not resolved.**

- **`width-inference.md` §6 forbids guessing a default integer width (`i64`) on unobservable ranges,** whereas `numeric-selection.md` §6 permits bare `float` (though not dimensioned `float<m>`) to default to IEEE `f64` when its range is unobservable.
- **`width-inference.md` §6 requires a compile-time error for unobservable integer ranges** without assigning a diagnostic code (unlike §7's `CCS8012`).

:::add{key=term.range-enclosure kind=term parent=sec.types.numeric after=term.numeric-kind forms="range enclosure,range enclosures"}
# range enclosure
The [compile-time][term.phase.compile-time] interval `[a, b]` computed by the implementation that encloses every value an expression of a [numeric kind][term.numeric-kind] can take at run time.
:::

:::add{key=term.representation.integer kind=term parent=term.representation forms="integer representation,integer representations"}
# integer representation
A [representation][term.representation] for the [integer kind][term.numeric-kind.integer], consisting of a signedness and a bit width selected at [compile time][term.phase.compile-time] from the value's [range enclosure][term.range-enclosure] and the [compilation target][term.setting.compilation.target].
:::

:::add{key=diag.CCS8012 kind=diagnostic parent=sec.types.numeric after=diag.CCS8055 code=CLEF3064}
# CCS8012
A fixed representation boundary or available target representations cannot cover the analyzed range enclosure of a numeric expression.
:::

:::add{key=diag.integer.range-unbounded kind=diagnostic parent=sec.types.numeric after=diag.CCS8012 code=CLEF3065}
# unobservable integer range
A reachable integer value has no bounded range enclosure when its concrete representation is committed.
:::

:::add{key=rule.width-inference.from-range kind=rule parent=sec.types.numeric keyword=SHALL binds=term.party.implementation
       subject=term.representation.integer}
For each reachable value of the [integer kind][term.numeric-kind.integer] with a bounded [range enclosure][term.range-enclosure] `[a, b]`, the implementation SHALL select an [integer representation][term.representation.integer] whose representable interval covers `[a, b]`, unsigned when `a >= 0` with bit width at least `ceil(log2(b + 1))` and signed when `a < 0` with bit width at least `1 + ceil(log2(max(|a|, b + 1)))`.
:::

:::add{key=rule.width-inference.no-silent-overflow kind=rule parent=sec.types.numeric keyword="SHALL NOT" binds=term.party.implementation
       subject=term.representation.integer}
The implementation SHALL NOT select an [integer representation][term.representation.integer] that silently wraps, truncates, or saturates any value or intermediate result within the analyzed [range enclosure][term.range-enclosure].
:::

:::add{key=rule.width-inference.boundary-coverage kind=rule parent=sec.types.numeric keyword="SHALL NOT" binds=term.party.program
       subject=term.representation.integer raises=diag.CCS8012}
A program SHALL NOT pass an expression of the [integer kind][term.numeric-kind.integer] across a fixed representation boundary whose representable interval does not contain its [range enclosure][term.range-enclosure].
:::

:::add{key=rule.width-inference.unbounded-refused kind=rule parent=sec.types.numeric keyword="SHALL NOT" binds=term.party.program
       subject=term.representation.integer raises=diag.integer.range-unbounded}
A program SHALL NOT leave a reachable value of the [integer kind][term.numeric-kind.integer] with an unbounded [range enclosure][term.range-enclosure] at [compile-time][term.phase.compile-time] representation commitment.
:::
