---
key: spine-0140
title: Spine 140: the Bits functions
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** Clef supplies width-independent `Bits.ctz` (partial: `a <> 0`), `Bits.popcount` (partial: `a >= 0`), and `Bits.select` (total), and drops width-dependent `Bits.shrUnsigned`. The project owner's words: "1". The alternatives considered were adding an explicit width parameter and keeping `Bits.shrUnsigned` for `a >= 0` only. The other calls in this set are proposals in their wording.

The hundred-and-eleventh set of the expression layer. Set 50 defined the bitwise operators on whole numbers with no width, and left the `Bits` functions from `intrinsics-cryptography-bits.md` §3.2.5: `Bits.ctz`, `Bits.popcount`, `Bits.shrUnsigned`, and `Bits.select`. Three of them were described in the chapter on "the word" (which leaks machine width into `int`, contradicting set 24). This set gives each of them a width-independent meaning where one exists, and drops what has none.

```
Bits functions (all on plain int, measure 1; pure)
├─ Bits.ctz a              least bit index i >= 0 where bit i of a is 1
│  └─ partial: a <> 0      required proof (for a = 0, no width-independent answer exists)       (decided)
├─ Bits.popcount a         number of bit indices i >= 0 where bit i of a is 1
│  └─ partial: a >= 0      required proof (negative integers have infinitely many 1-bits)
├─ Bits.select cond a b    a if cond is true, b if cond is false; total
└─ Bits.shrUnsigned        dropped (invariant 8): on a >= 0 it is a >>> n; on a < 0 it depends on width
```

Where each entry comes from: `intrinsics-cryptography-bits.md` §3.2.5; sets 13, 24, 32, 44 and 50.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is `Bits.ctz a`? | `int -> int`; the least `i >= 0` where bit `i` of `a` is `1`. Partial (`a <> 0`), enforced as a required proof (decided) | `rule.bits.ctz.type`, `.value`, `.partial`, `.required` |
| What is `Bits.popcount a`? | `int -> int`; the count of `i >= 0` where bit `i` of `a` is `1`. Partial (`a >= 0`), enforced as a required proof (decided) | `rule.bits.popcount.type`, `.value`, `.partial`, `.required` |
| What is `Bits.select cond a b`? | `bool -> int -> int -> int`; `a` where `cond` is `true`, `b` where `cond` is `false`. Total and pure | `rule.bits.select.type`, `.value` |
| Is `Bits.shrUnsigned` in Clef? | No: on `a >= 0` it is `a >>> n` (set 50), and on `a < 0` it has no width-independent value (decided) | not entered (invariant 8) |

**In a program.**

| Written | Gives |
|---|---|
| `Bits.ctz 1` | `0` |
| `Bits.ctz 12` | `2` (`12` is `1100` in binary) |
| `Bits.ctz (-8)` | `3` (bit `3` is the least `1`-bit of `-8` in two's complement, independent of width) |
| `Bits.ctz 0` | refused: `0` has no `1`-bit (obligation `a <> 0` refuted) |
| `Bits.ctz x` (nothing known of `x`) | refused: `x` may be `0` |
| `Bits.popcount 0` | `0` |
| `Bits.popcount 7` | `3` |
| `Bits.popcount (-1)` | refused: `-1` has infinitely many `1`-bits (obligation `a >= 0` refuted) |
| `Bits.select true 10 20` | `10` |
| `Bits.select false 10 20` | `20` |
| `(a &&& ((1 <<< 32) - 1)) >>> n` | explicit 32-bit unsigned right shift, with no width-dependent `Bits.shrUnsigned` |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| None of the three `Bits` functions depends on the target's word size or on the width chosen for `int` | every value rule is stated on whole numbers and `term.bit` (set 50) |
| `Bits.ctz a` works on negative integers too (as long as `a <> 0`) | by set 50 `term.bit`, every non-zero integer — positive or negative — has a unique least `i >= 0` with bit `i = 1` |
| `Bits.ctz`, `Bits.popcount` and `Bits.select` are pure and take measure `1` only | `int` in the type rules means `int<1>` (set 24), matching set 50 |
| `Bits.ctz` lowers cleanly to `llvm.intr.cttz` with `is_zero_poison = true` (no extra zero-branch) | `a <> 0` is already proved at compile time |

**Five calls I made.**

1. **Make `Bits.ctz` (`a <> 0`) and `Bits.popcount` (`a >= 0`) partial, and drop `Bits.shrUnsigned`.** This was the question of the set, and it is decided so. Set 24 decided that width is not part of `int`, and Set 50 defined bitwise operations independently of width. Making `Bits.ctz 0` return `64` on 64-bit targets (as the chapter writes) would leak the compiler's representation/target width into pure integer values.
2. **Enforce `Bits.ctz` and `Bits.popcount` as required proofs,** matching division, remainder, shifts, `sqrt`, and `**` (sets 13, 44, 50, 83, 98).
3. **`Bits.select` stays `bool -> int -> int -> int` here,** as the chapter gives it. Whether it also accepts measures or other types (or is constant-time branchless in lowering) belongs to later sets / the representation layer.
4. **No new term and no new diagnostic.** `term.bit` and `term.bitwise` are already in set 50; partial-operation obligations are enforced by set 13 and set 32.
5. **Byte-order functions (`Bits.htons`, `Bits.ntohs`, `Bits.htonl`, `Bits.ntohl`) are left out.** They are explicitly 16-bit and 32-bit wire-format boundary operations and belong with BAREWire / representation.

**The alternatives.**
- **Add an explicit width parameter** to width-dependent bit operations (`Bits.shrUnsigned width a n`, or `Bits.ctz width a` returning `width` on `0`).
- **Keep `Bits.shrUnsigned` only for `a >= 0`** (where it is identical to `a >>> n`, adding no new capability).

**Left to later sets.**

- Constant-time / branchless lowering of `Bits.select` (`PHG_T4_BRANCHLESS`), with the representation layer.
- `Bits.htons`, `Bits.ntohs`, `Bits.htonl`, `Bits.ntohl`, with representation / BAREWire.
- Whether `Bits.ctz`, `Bits.popcount` or `Bits.select` apply to `int<'u>` or other types.

**Found in the chapters, not resolved.**

- **The chapter's `Bits.ctz` and `Bits.shrUnsigned` depend on machine width.** `intrinsics-cryptography-bits.md` §3.2.5: `Bits.ctz` "returns `64` on 64-bit targets when input is `0`", and `Bits.shrUnsigned` is "Logical (zero-filling) unsigned right shift (`arith.shrui`)". Both conflict with set 24 (width is not part of `int`) and set 50 (bitwise operations are width-independent).
- **The chapter gives `Bits.popcount` on "the word"** without saying what it returns on negative integers.

:::add{key=rule.bits.ctz.type kind=rule parent=sec.expressions.bitwise keyword=SHALL binds=term.party.implementation
       subject=term.bit outcome=term.type.static.numeric}
The implementation SHALL supply `Bits.ctz` with the [static type][term.type.static] `int -> int`.
:::

:::add{key=rule.bits.ctz.value kind=rule parent=sec.expressions.bitwise keyword=SHALL binds=term.party.implementation
       subject=term.bit}
Where `a` is not zero, the implementation SHALL give `Bits.ctz a` the least whole number `i` not less than zero for which [bit][term.bit] `i` of `a` is `1`.
:::

:::add{key=rule.bits.ctz.partial kind=rule parent=sec.expressions.bitwise keyword=SHALL binds=term.party.implementation
       subject=term.partial}
The implementation SHALL treat `Bits.ctz a` as a [partial][term.partial] operation that gives a [value][term.value] where `a` is not zero.
:::

:::add{key=rule.bits.ctz.required kind=rule parent=sec.expressions.bitwise keyword=SHALL binds=term.party.implementation
       subject=term.bit outcome=term.enforcement.static.required}
The implementation SHALL enforce the [obligation][term.obligation] of `Bits.ctz` as a [required proof][term.enforcement.static.required].
:::

:::add{key=rule.bits.popcount.type kind=rule parent=sec.expressions.bitwise keyword=SHALL binds=term.party.implementation
       subject=term.bit outcome=term.type.static.numeric}
The implementation SHALL supply `Bits.popcount` with the [static type][term.type.static] `int -> int`.
:::

:::add{key=rule.bits.popcount.value kind=rule parent=sec.expressions.bitwise keyword=SHALL binds=term.party.implementation
       subject=term.bit}
Where `a` is not negative, the implementation SHALL give `Bits.popcount a` the number of whole numbers `i` not less than zero for which [bit][term.bit] `i` of `a` is `1`.
:::

:::add{key=rule.bits.popcount.partial kind=rule parent=sec.expressions.bitwise keyword=SHALL binds=term.party.implementation
       subject=term.partial}
The implementation SHALL treat `Bits.popcount a` as a [partial][term.partial] operation that gives a [value][term.value] where `a` is not negative.
:::

:::add{key=rule.bits.popcount.required kind=rule parent=sec.expressions.bitwise keyword=SHALL binds=term.party.implementation
       subject=term.bit outcome=term.enforcement.static.required}
The implementation SHALL enforce the [obligation][term.obligation] of `Bits.popcount` as a [required proof][term.enforcement.static.required].
:::

:::add{key=rule.bits.select.type kind=rule parent=sec.expressions.bitwise keyword=SHALL binds=term.party.implementation
       subject=term.bit outcome=term.type.static.numeric}
The implementation SHALL supply `Bits.select` with the [static type][term.type.static] `bool -> int -> int -> int`.
:::

:::add{key=rule.bits.select.value kind=rule parent=sec.expressions.bitwise keyword=SHALL binds=term.party.implementation
       subject=term.bit}
The implementation SHALL give `Bits.select cond a b` the [value][term.value] of `a` where `cond` is `true`, and the value of `b` where `cond` is `false`.
:::
