---
key: spine-0050
title: Spine 50: bitwise operations and shifts
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Changed 2026-12-13, by decision (recorded in set 13):** every partial operation is refused unless its obligation is proved. The obligation of a shift was backstopped and is now a required proof; the rule is renamed `rule.shift.required`.

**Decided 2026-12-13:** the bitwise operations are defined on whole numbers, with no width: `~~~0` is `-1` on every platform. The alternative considered was to define them on the representation chosen. The rest of the set was not asked about and is treated as accepted.

The twenty-second set of the expression layer. Set 44 gave the arithmetic operations. This set gives the six operations that work on the bits of a whole number.

```
bit                          bit i of a whole number
bitwise operation
├─ bitwise and       a &&& b
├─ bitwise or        a ||| b
├─ exclusive or      a ^^^ b
├─ complement        ~~~a
└─ shift                           partial: n is not negative
   ├─ left shift     a <<< n
   └─ right shift    a >>> n
```

Where each entry comes from: `width-inference.md` §7 and §7.1; `numeric-selection.md` §10.5.1 item 1; `access-kinds.md` lines 50 and 60; `intrinsics-cryptography-bits.md` §3.2.5; `erasable-contracts.md` line 134. `operation-placement-rfc-draft.md` line 43 for how a shift is enforced.

**The difficulty.** An `int` has no width (set 24). A bitwise operation is usually described on a word of 8, 32 or 64 bits. So the set has to say what the bits of a whole number are, with no width to count them in.

**The answer drafted.** A whole number has a bit for every place `0`, `1`, `2` and so on, with no last one. For a number that is not negative, every bit from some place on is `0`. For a negative number, every bit from some place on is `1`. This is two's complement with no end, and it is what a two's-complement word of any width shows of the number, as far as the word reaches.

| `a` | bits, lowest place on the right |
|---|---|
| `5` | `…000101` |
| `0` | `…000000` |
| `-1` | `…111111` |
| `-6` | `…111010` |

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is bit `i` of a whole number? | `1` where the floor of the number divided by 2 to the power `i` is odd | `term.bit` |
| What type have the operands and the result? | `int` with the measure `1` | `rule.bitwise.type` |
| Which operand is evaluated first? | The left | `rule.bitwise.demand` |
| What value has `a &&& b`? | Bit `i` is `1` where it is `1` in both | `rule.bitwise.and-value` |
| What value has `a \|\|\| b`? | Bit `i` is `1` where it is `1` in either | `rule.bitwise.or-value` |
| What value has `a ^^^ b`? | Bit `i` is `1` where it is `1` in exactly one | `rule.bitwise.exclusive-or-value` |
| What value has `~~~a`? | `-a - 1`: every bit is the other one | `rule.bitwise.complement-value` |
| What value has `a <<< n`? | `a` multiplied by 2 to the power `n` | `rule.shift.left-value` |
| What value has `a >>> n`? | The floor of `a` divided by 2 to the power `n` | `rule.shift.right-value` |
| How is the obligation of a shift enforced? | It is a required proof, as that of a division is | `rule.shift.required` |

**On numbers.**

| Expression | Value |
|---|---|
| `12 &&& 10` | `8` |
| `12 \|\|\| 10` | `14` |
| `12 ^^^ 10` | `6` |
| `~~~0` | `-1` |
| `~~~5` | `-6` |
| `x &&& 255`, for any `x` | from `0` to `255` |
| `1 <<< 70` | 2 to the power 70 |
| `-7 >>> 1` | `-4` |
| `-7 / 2` | `-3` (set 44) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| The value of a bitwise operation does not depend on the platform or on the width chosen for it | each value rule is stated on whole numbers |
| No shift overflows. `1 <<< 70` is a whole number like any other, and its width is chosen from its range | `rule.shift.left-value`, with set 24 |
| `(used &&& ~~~permitted) = 0` says that no bit of `used` is outside `permitted` | `~~~permitted` has a `1` exactly where `permitted` has a `0` |
| `(a &&& mask) \|\|\| (b &&& ~~~mask)` is `a` where `mask` is `-1`, and `b` where `mask` is `0` | `-1` has every bit `1` |
| A right shift rounds toward minus infinity, where division rounds toward zero | `rule.shift.right-value`, and set 44 |
| `a <<< n` with `n` not shown to be not negative is rejected, or keeps a check | sets 13 and 32, with a shift partial |

**Seven calls I made.**

1. **A bitwise operation is defined on whole numbers, with no width.** This is the question of the set.
2. **"Bit" is entered as a term.** The value rules cannot be stated without it.
3. **A bitwise operation is not an arithmetic operation.** It is for the integer kind only. It gets its own tree beside arithmetic.
4. **The operands have no measure.** Every use in the chapters is of a plain `int`. What the bits of three metres are is not a question a program should be able to ask.
5. **`>>>` keeps the sign.** `-7 >>> 1` is `-4`. A shift that brings in zeros at the top has a meaning only for a width, so it is not this operator.
6. **A shift count has no upper limit.** One chapter folds a constant shift "with `0 <= shift < 64` guard". With no width, 64 is not special.
7. **A negative shift count has no value, and the obligation is a required proof.** `numeric-selection.md` asks the compiler to establish "valid shift counts" beside "a nonzero divisor". The RFC draft records the same enforcement for division and shift.

**Left to later sets.**

- The `Bits` functions: `Bits.ctz`, `Bits.popcount`, `Bits.shrUnsigned`, `Bits.select`. Three of them are described on "the word". *Taken up by set 140.*
- `**`. My search found it in one line, in a list of operators in the inherited expressions chapter. *Entered with set 98, by decision.*
- `sqrt` and the other functions on reals.
- Where the operators stand in precedence, with the grammar of expressions.

**Found in the chapters, not resolved.**

- **Nine chapters outside the inherited ones write a bitwise operator, and none says what one gives.**
- **`intrinsics-cryptography-bits.md` §3.2.5 depends on a width.** `Bits.ctz` "returns `64` on 64-bit targets when input is `0`". `Bits.shrUnsigned` is a "logical (zero-filling) unsigned right shift". Neither has a meaning for an `int` that has no width.
- `closed-set-type-constraints.md` line 32 speaks of "64-bit single-word `1 <<< NK_*` bitmasks that overflow". By `width-inference.md` §7, overflow "does not occur" on analysed ranges.
- `erasable-contracts.md` line 134 limits a folded shift count to less than 64.

:::add{key=sec.expressions.bitwise kind=section parent=ch.expressions after=sec.expressions.conversions}
# Bitwise operations
The bits of a whole number, and the operations that work on them.
:::

:::add{key=term.bit kind=term parent=sec.expressions.bitwise forms="bit,bits"}
# bit
Bit `i` of a whole number `a`, for a whole number `i` that is not negative, is `1` where the greatest whole number not greater than `a` divided by 2 to the power `i` is odd, and `0` otherwise. Two whole numbers that have the same bits are the same number.
:::

:::add{key=term.bitwise kind=term parent=sec.expressions.bitwise after=term.bit forms="bitwise operation,bitwise operations"}
# bitwise operation
An operation on numbers of the [integer kind][term.numeric-kind.integer] that is stated on their [bits][term.bit]. Each is written with an [operator][term.lexical-element.token.operator].
:::

:::add{key=term.bitwise.and kind=term parent=term.bitwise forms="bitwise and"}
# bitwise and
The [bitwise operation][term.bitwise] `a &&& b`.
:::

:::add{key=term.bitwise.or kind=term parent=term.bitwise after=term.bitwise.and forms="bitwise or"}
# bitwise or
The [bitwise operation][term.bitwise] `a ||| b`.
:::

:::add{key=term.bitwise.exclusive-or kind=term parent=term.bitwise after=term.bitwise.or forms="exclusive or"}
# exclusive or
The [bitwise operation][term.bitwise] `a ^^^ b`.
:::

:::add{key=term.bitwise.complement kind=term parent=term.bitwise after=term.bitwise.exclusive-or forms="complement,complements"}
# complement
The [bitwise operation][term.bitwise] `~~~a`.
:::

:::add{key=term.bitwise.shift kind=term parent=term.bitwise after=term.bitwise.complement forms="shift,shifts"}
# shift
A [bitwise operation][term.bitwise] that moves the [bits][term.bit] of `a` by `n` places. It is [partial][term.partial]: it gives a [value][term.value] where `n` is not negative.
:::

:::add{key=term.bitwise.shift.left kind=term parent=term.bitwise.shift forms="left shift,left shifts"}
# left shift
The [shift][term.bitwise.shift] `a <<< n`, toward the higher places.
:::

:::add{key=term.bitwise.shift.right kind=term parent=term.bitwise.shift after=term.bitwise.shift.left forms="right shift,right shifts"}
# right shift
The [shift][term.bitwise.shift] `a >>> n`, toward the lower places.
:::

:::add{key=rule.bitwise.type kind=rule parent=sec.expressions.bitwise keyword=SHALL binds=term.party.implementation
       subject=term.bitwise outcome=term.type.static.numeric}
The operands of a [bitwise operation][term.bitwise] are required to have the [numeric type][term.type.static.numeric] `int` with the [measure][term.measure] `1`, and the implementation SHALL give the result that type.
:::

:::add{key=rule.bitwise.demand kind=rule parent=sec.expressions.bitwise keyword=SHALL binds=term.party.implementation
       subject=term.bitwise}
Where the [value][term.value] of a [bitwise operation][term.bitwise] that has two operands is [demanded][term.demand], the implementation SHALL demand its left operand and then its right.
:::

:::add{key=rule.bitwise.and-value kind=rule parent=sec.expressions.bitwise keyword=SHALL binds=term.party.implementation
       subject=term.bitwise.and}
The implementation SHALL give the [bitwise and][term.bitwise.and] `a &&& b` the whole number in which each [bit][term.bit] is `1` where that bit is `1` in both `a` and `b`, and `0` otherwise.
:::

:::add{key=rule.bitwise.or-value kind=rule parent=sec.expressions.bitwise keyword=SHALL binds=term.party.implementation
       subject=term.bitwise.or}
The implementation SHALL give the [bitwise or][term.bitwise.or] `a ||| b` the whole number in which each [bit][term.bit] is `1` where that bit is `1` in `a` or in `b` or in both, and `0` otherwise.
:::

:::add{key=rule.bitwise.exclusive-or-value kind=rule parent=sec.expressions.bitwise keyword=SHALL binds=term.party.implementation
       subject=term.bitwise.exclusive-or}
The implementation SHALL give the [exclusive or][term.bitwise.exclusive-or] `a ^^^ b` the whole number in which each [bit][term.bit] is `1` where that bit is `1` in exactly one of `a` and `b`, and `0` otherwise.
:::

:::add{key=rule.bitwise.complement-value kind=rule parent=sec.expressions.bitwise keyword=SHALL binds=term.party.implementation
       subject=term.bitwise.complement}
The implementation SHALL give the [complement][term.bitwise.complement] `~~~a` the [value][term.value] of `-a - 1`, which is the whole number in which each [bit][term.bit] is `1` where that bit is `0` in `a`.
:::

:::add{key=rule.shift.left-value kind=rule parent=sec.expressions.bitwise keyword=SHALL binds=term.party.implementation
       subject=term.bitwise.shift.left}
Where `n` is not negative, the implementation SHALL give the [left shift][term.bitwise.shift.left] `a <<< n` the [value][term.value] of `a` multiplied by 2 to the power `n`.
:::

:::add{key=rule.shift.right-value kind=rule parent=sec.expressions.bitwise keyword=SHALL binds=term.party.implementation
       subject=term.bitwise.shift.right}
Where `n` is not negative, the implementation SHALL give the [right shift][term.bitwise.shift.right] `a >>> n` the greatest whole number that is not greater than `a` divided by 2 to the power `n`.
:::

:::add{key=rule.shift.required kind=rule parent=sec.expressions.bitwise keyword=SHALL binds=term.party.implementation
       subject=term.bitwise.shift outcome=term.enforcement.static.required}
The implementation SHALL enforce the [obligation][term.obligation] of a [shift][term.bitwise.shift] as a [required proof][term.enforcement.static.required].
:::
