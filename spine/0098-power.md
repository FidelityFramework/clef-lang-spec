---
key: spine-0098
title: Spine 98: the power operator
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** Clef has the power operator `**`. The project owner's words: "Yes, add **". What it means is proposed here; no chapter says.

**Decided 2026-12-13:** a base with a measure may be raised to a constant integer power, and the result has that power of the measure. The project owner's words: "Yes, constant exponent". The other calls in this set are proposals in their wording.

**Changed 2026-12-13 with set 126, by decision:** a base with a measure may also have an exponent that is a real constant expression with no `pi` in it: `side ** 0.5` is a `float<m^(1/2)>`. The rule is in set 126, as an exception to `rule.power.measure-needs-constant`. The project owner's words: "Yes, accepted". Here one row and the text of the diagnostic are changed.

The sixty-ninth set of the expression layer. Sets 44, 50 and 83 each left `**` for later.

```
a ** b                               a is the base, b the exponent
├─ b of the integer kind             a multiplied by itself b times. a is of either kind
│  └─ no value where                 b is negative
└─ b of the real kind                a to the power b on the real numbers. a is of the real kind
   └─ no value where                 a is negative; or a is zero and b is negative

measure
├─ the exponent                      always 1
├─ a base with the measure 1         the result has the measure 1
└─ a base with a measure u           the exponent is a constant expression, n; the result has u to the power n     (decided)
```

Where each entry comes from: sets 44, 47, 77, 83 and 88. The chapters name the operator twice, in inherited lists, and apply it nowhere.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What are the operands? | A base of either kind with an exponent of the integer kind, or a base and an exponent both of the real kind. The result has the kind of the base | `rule.power.type` |
| What measure has the result? | The exponent has the measure `1`. Where the base has `1`, so has the result. Where the base has a measure `u`, the result has `u` to the power `n` | `rule.power.measure` (decided) |
| How is `n` known? | The exponent is then required to be a constant expression of the integer kind, or, by set 126, a real constant expression with no `pi` | `rule.power.measure-needs-constant` (decided) |
| What value has it with an integer exponent? | The product of `b` operands that are each `a`, and `1` where `b` is `0`. Exact for an integer base; rounded once for a real base | `rule.power.integer-exponent-value` |
| What value with a real exponent? | `a` to the power `b` on the real numbers, rounded once | `rule.power.real-exponent-value` |
| Where has it no value? | An integer exponent that is negative. With a real exponent, a negative base, or a zero base with a negative exponent | `rule.power.partial` |
| How is that enforced? | A required proof | `rule.power.required` |

**In a program.**

| Written | Gives |
|---|---|
| `2 ** 10` | `1024` |
| `0 ** 0` | `1` |
| `2.5 ** 2` | `6.25` |
| `side ** 2`, where `side` is a `float<m>` | a `float<m^2>` |
| `sqrt (side ** 2)` | a `float<m>`, equal to `abs side` up to rounding |
| `side ** n`, with `n` a variable | refused: the measure of the result would depend on a value |
| `side ** N`, with `let literal N = 3` | a `float<m^3>` |
| `side ** 0.5` | a `float<m^(1/2)>` (changed with set 126; it was refused) |
| `x ** 0.5`, with `x` a `float` proved not negative | its square root |
| `(-8.0) ** 2.0` | refused: a negative base with a real exponent. `(-8.0) ** 2` is `64.0` |
| `2 ** n`, with nothing known of `n` | refused: `n` may be negative |
| `2.0 ** 3.0` | `8.0` |
| `2 ** 3.0` | refused: an integer base with a real exponent |
| `type Flag = fun i -> 2 ** i`, then three constants | `1`, `2`, `4`: a power is an arithmetic operation, so a constant expression may have one (set 77) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| A reciprocal power is written out: `1.0 / x ** n` | a negative integer exponent has no value; division carries its own obligation |
| `x ** 2` and `x * x` have one type, measure included | `rule.power.measure`; the product of measures (set 44) |
| An integer power is exact, however large | an integer type names no width (set 24) |
| A power in a constant expression is settled by computing it; `2 ** (0 - 1)` refuses the definition | set 77 |
| `0.0 ** 0.0` is `1.0` | `rule.power.real-exponent-value`, by the usual convention; `rule.power.partial` excludes only a negative exponent on zero |

**Seven calls I made.**

1. **A base with a measure needs a constant integer exponent, and the result has that power of the measure.** This was the question of the set, and the answer was yes.
2. **Two forms, told apart by the kind of the exponent.** An integer exponent is repeated multiplication and needs no other function. A real exponent needs the real numbers.
3. **An integer exponent may be applied to a real base.** Every other arithmetic operation has operands of one kind. Without this, `x ** 2` on a real would have to be written `x ** 2.0`, and could carry no measure.
4. **A negative integer exponent has no value,** for either kind of base. On integers `2 ** -1` is not a whole number. On reals the program writes the division, and its obligation with it.
5. **A negative base with a real exponent has no value,** even where the exponent is a whole number such as `2.0`. Whether a real is whole is a fact about a value, so it cannot decide what is accepted. The integer exponent covers that case.
6. **`0 ** 0` and `0.0 ** 0.0` are `1`.**
7. **"Power", "base" and "exponent" are the words.** Only the first is a term; the other two are used in its entry.

**Left to later sets.**

- Where `**` stands in precedence, and that it groups to the right, with the grammar of expressions. Until then the examples use parentheses.
- `exp`, `log`, `sin`, `cos`, which no chapter applies. *Entered with set 104, by decision.*
- The range of a power, for the representation layer.

**Found in the chapters, not resolved.**

- **The chapters name `**` and say nothing about it.** `expressions.md` line 1535 lists it among "intrinsic arithmetic, bitwise, and comparison operators"; `basic-grammar-elements.md` gives it the name `op_Exponentiation`. Both are inherited sections. I searched every chapter for `**` between two operands and for `pown` and `pow`, and found no use.
- **`units-of-measure.md` types `sqrt` and no power.** Set 83 recorded its type for `sqrt`, `F<'U^2> -> F<'U>`.

:::add{key=term.arithmetic.power kind=term parent=term.arithmetic after=term.arithmetic.negation forms="power,powers"}
# power
The [arithmetic operation][term.arithmetic] `a ** b`, where `a` is the base and `b` the exponent. It is [partial][term.partial]: with an exponent of the [integer kind][term.numeric-kind.integer] it gives a [value][term.value] where `b` is not negative; with an exponent of the [real kind][term.numeric-kind.real] it gives a value where `a` is greater than zero, or `a` is zero and `b` is not negative.
:::

:::add{key=diag.power.measure-needs-constant kind=diagnostic parent=sec.expressions.operators code=CLEF4032}
# power of a measure with an exponent that is not constant
The base of a power has a measure other than `1`, and its exponent is not one whose value is known when the program is compiled.
:::

:::add{key=rule.power.type kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.arithmetic.power outcome=term.type.static.numeric}
The operands of a [power][term.arithmetic.power] `a ** b` are required to be either an `a` of a [numeric type][term.type.static.numeric] and a `b` of the [integer kind][term.numeric-kind.integer], or an `a` and a `b` both of the [real kind][term.numeric-kind.real], and the implementation SHALL give the result the [numeric kind][term.numeric-kind] of `a`.
:::

:::add{key=rule.power.measure kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.arithmetic.power outcome=term.measure}
The exponent of a [power][term.arithmetic.power] `a ** b` is required to have the [measure][term.measure] `1`, and the implementation SHALL give the result the measure `1` where `a` has the measure `1`, and otherwise the measure of `a` to the power of the value of `b`.
:::

:::add{key=rule.power.measure-needs-constant kind=rule parent=sec.expressions.operators keyword="SHALL NOT" binds=term.party.program
       subject=term.arithmetic.power raises=diag.power.measure-needs-constant}
A program SHALL NOT write a [power][term.arithmetic.power] `a ** b` in which `a` has a [measure][term.measure] other than `1`, unless `b` is a [constant expression][term.expression.constant] of the [integer kind][term.numeric-kind.integer].
:::

:::add{key=rule.power.integer-exponent-value kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.arithmetic.power cond=term.numeric-kind.integer}
Where `b` is of the [integer kind][term.numeric-kind.integer] and is not negative, the implementation SHALL give the [power][term.arithmetic.power] `a ** b` the [value][term.value] of the product of `b` operands that are each `a`, which is `1` where `b` is `0`: on the whole numbers where `a` is of the integer kind, and on the real numbers, rounded to a value that the [representation][term.representation] chosen for the result holds, where `a` is of the [real kind][term.numeric-kind.real].
:::

:::add{key=rule.power.real-exponent-value kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.arithmetic.power cond=term.numeric-kind.real}
Where `b` is of the [real kind][term.numeric-kind.real] and the [power][term.arithmetic.power] `a ** b` has a [value][term.value], the implementation SHALL give it the value of `a` to the power `b` on the real numbers, which is `1` where `b` is zero, rounded to a value that the [representation][term.representation] chosen for the result holds.
:::

:::add{key=rule.power.partial kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.partial}
The implementation SHALL treat a [power][term.arithmetic.power] `a ** b` as a [partial][term.partial] operation that gives a [value][term.value], with a `b` of the [integer kind][term.numeric-kind.integer], where `b` is not negative, and with a `b` of the [real kind][term.numeric-kind.real], where `a` is greater than zero, or `a` is zero and `b` is not negative.
:::

:::add{key=rule.power.required kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.arithmetic.power outcome=term.enforcement.static.required}
The implementation SHALL enforce the [obligation][term.obligation] of a [power][term.arithmetic.power] as a [required proof][term.enforcement.static.required].
:::
