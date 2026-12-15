---
key: spine-0152
title: Spine 152: customEquality and customComparison
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** `customEquality` requires `static member (=) (a: T, b: T) : bool` (the only time `static member (=)` may be defined), `customComparison` requires `static member CompareTo (a: T, b: T) : Comparison`, and `customComparison` without `customEquality` derives `a = b` from `T.CompareTo (a, b) = Comparison.Equal`. The project owner's words: "custom equality needs to define `static member (=)` (the only time it can be defined) / custom comparison defined `static member CompareTo`, and it must return Comparison type. So 1." The set was drafted with instance `this.Equals` / `this.CompareTo` and rewritten the same day to match; sets 75, 94, 146, and 151 are updated. The other calls in this set are proposals in their wording.

The hundred-and-twenty-third set of the expression layer. Sets 75, 94, and 146 each left `customEquality` and `customComparison`. Structural equality and ordering are Clef's default on records and unions (sets 54 and 75); `noEquality` and `noComparison` opt out (set 75). To supply its own equality or ordering, a record or union carries `customEquality` (defining `static member (=) : T * T -> bool`, with no `GetHashCode` because set 94 decided Clef has no `hash`) or `customComparison` (defining `static member CompareTo : T * T -> Comparison`, returning set 94's `Comparison` union rather than an integer). The chapters contradict themselves within six lines on what `=` does when `customComparison` is written without `customEquality` (`type-definitions.md` line 1457 vs line 1463); by decision, `=` is derived from `CompareTo`.

```
type trait (comparison)
├─ (none)                  structural =, <>, <, <=, >, >=, compare                        (sets 54, 94)
├─ noComparison            structural =, <>; no ordering or compare                       (set 75)
├─ noEquality              no comparison at all                                           (set 75)
├─ customEquality          static member (=) (a: T, b: T) : bool                          (decided: only time (=) may be defined; no hash)
└─ customComparison        static member CompareTo (a: T, b: T) : Comparison              (decided)
   └─ customComparison without customEquality: how is a = b evaluated?
      ├─ derived from CompareTo: T.CompareTo (a, b) = Comparison.Equal (preserves compare/eq law) (decided)
      ├─ or refused: customComparison requires writing customEquality + (=) too                   (not chosen)
      └─ or compiler-generated structural equality (can disagree with CompareTo)                  (not chosen)
```

Where each entry comes from: the decision; `type-definitions.md`, "Equality Traits", "Comparison Traits", "Behavior of Generated Structural Equality", and "Behavior of Generated Structural Comparison" (lines 1404–1474); sets 54, 74, 75, 94, 113, 146, and 151.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What does `customEquality` require and permit? | On a record or union, requires `static member (=) (a: T, b: T) : bool` — the sole exception to set 151's ban on `static member (=)`; `a = b` calls `T.(=) (a, b)` and `a <> b` is `not (T.(=) (a, b))` (decided) | `term.type-trait.custom-equality`, `rule.custom-equality.defines-eq`, `rule.custom-equality.member-required`, `rule.custom-equality.semantics` |
| Does `customEquality` require `GetHashCode`? | No: Clef has no `hash` (set 94) | none (Invariant 8) |
| What does `customComparison` require and do? | On a record or union, requires `static member CompareTo (a: T, b: T) : Comparison`; `compare a b` calls `T.CompareTo (a, b)`, and `<`, `<=`, `>`, `>=` follow from `Comparison.Less` / `Equal` / `More` (decided) | `term.type-trait.custom-comparison`, `rule.custom-comparison.member-required`, `rule.custom-comparison.semantics` |
| What happens when `customComparison` is written without `customEquality`? | `a = b` is `T.CompareTo (a, b) = Comparison.Equal` (keeping `=` consistent with `compare`) (decided) | `rule.custom-comparison.supplies-equality` |
| Which trait combinations are refused? | Contradictory pairs (`noEquality` with `customEquality` or `customComparison`; `noComparison` with `customComparison`) and `customEquality` alone with structural ordering (`customEquality` needs `noComparison` or `customComparison`) | `rule.comparison-traits.valid-combinations` |

**In a program.**

```clef
type CaseInsensitive : customComparison =
    { Text: string }
    static member CompareTo (a: CaseInsensitive, b: CaseInsensitive) : Comparison =
        compare (String.toLower a.Text) (String.toLower b.Text)

type Id : customEquality, noComparison =
    { Raw: int; Tag: string }
    static member (=) (a: Id, b: Id) : bool = a.Raw = b.Raw
```

| Written | Gives |
|---|---|
| `{ Text = "Abc" } = { Text = "abc" }` | `true` (derived from `CaseInsensitive.CompareTo` giving `Comparison.Equal`) |
| `compare { Text = "a" } { Text = "B" }` | `Comparison.Less` |
| `{ Text = "a" } < { Text = "B" }` | `true` |
| `{ Raw = 1; Tag = "a" } = { Raw = 1; Tag = "b" }` | `true` (calls `Id.(=)`) |
| `type Bad : customEquality = { Raw: int } with static member (=) (a: Bad, b: Bad) = a.Raw = b.Raw` | refused: `customEquality` without `noComparison` or `customComparison` would leave structural `<` inconsistent with custom `=` |
| `type Bad2 : customEquality, noComparison = { Raw: int }` | refused: missing `static member (=) : Bad2 * Bad2 -> bool` |
| `type Bad3 = { Raw: int } with static member (=) (a: Bad3, b: Bad3) = a.Raw = b.Raw` | refused (set 151): `static member (=)` is permitted only with `customEquality` |
| `type Bad4 : noEquality, customComparison = ...` | refused: contradictory traits |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| A type with `customEquality` satisfies `'T : equality`, even if one of its fields has no equality (e.g., a function field ignored by `(=)`) | `rule.custom-equality.semantics`: the custom static member supplies equality |
| A type with `customComparison` satisfies `'T : comparison` and `'T : equality` | `rule.custom-comparison.semantics` and `rule.custom-comparison.supplies-equality` |
| `compare a b = Comparison.Equal` always agrees with `a = b` when `customComparison` is written alone | `rule.custom-comparison.supplies-equality` preserves set 94 `rule.compare.value` |
| A type with both `customEquality` and `customComparison` may supply a faster `static member (=)` alongside `static member CompareTo` | both rules apply (`(=)` for `=`, `CompareTo` for `compare` and orderings) |
| Both `static member (=)` and `static member CompareTo` are symmetric static members on `T`, matching binary operator members (set 151) | `rule.custom-equality.member-required`, `rule.custom-comparison.member-required` |

**Five calls I made.**

1. **`customEquality` uses `static member (=)` (sole exception to set 151), `customComparison` uses `static member CompareTo : T * T -> Comparison`, and `customComparison` alone derives `=` from `CompareTo`.** This was decided directly by the project owner, making equality and comparison symmetric static members with no CLR `Equals`/`GetHashCode` baggage.
2. **No `GetHashCode` on `customEquality`** (set 94: Clef has no `hash`).
3. **Refuse `customEquality` alone without `noComparison` or `customComparison`.** Allowing structural `<` beside custom `=` would immediately break `a = b <=> compare a b = Comparison.Equal` (matching `type-definitions.md` lines 1455–1456 and F# `FS0342`).
4. **Allowed on records and unions only.** Enumerations already compare by their underlying integer/char (set 57).
5. **Two diagnostics with names and no codes,** for missing/ill-typed `static member (=)` or `static member CompareTo` and for an invalid combination of equality/comparison traits.

**The alternatives, not chosen.**
- **Instance `this.Equals` / `this.CompareTo` members** (as in the first draft and CLR/F#).
- **Require `customEquality` alongside `customComparison`** (refusing `customComparison` alone).
- **Keep structural equality when `customComparison` is written alone** (matching `type-definitions.md` line 1457, though contradicting line 1463).

**Changed in earlier sets.**

- Set 75, set 94, and set 146: `customEquality` and `customComparison` marked settled by set 152.
- Set 151: noted that `customEquality` is the sole exception permitting `static member (=)` (recorded via `exception_to` below).

**Left to later sets.**

- Contract obligations that a custom `(=)` is an equivalence relation and a custom `CompareTo` is a strict weak/total order consistent with `(=)` (with contracts / laws).
- Purity of `(=)` and `CompareTo` in contract contexts.

**Found in the chapters, not resolved.**

- **`type-definitions.md` contradicts itself on `customComparison` alone.** Line 1457 lists "`customComparison` on a structural type (with structural equality)", whereas line 1463 says: "If `T` supplies a custom `CompareTo` witness without custom equality, equality tests `CompareTo(x, y) = 0`."
- **The chapter retains F#/CLR signatures that conflict with set 94 and this decision:** line 1413 requires instance `Equals : 'T -> bool` and `GetHashCode : unit -> int` (Clef has no `hash` and uses `static member (=)`), and line 1431 requires instance `CompareTo : 'T -> int` (Clef uses `static member CompareTo : T * T -> Comparison`).

:::add{key=term.type-trait.custom-equality kind=term parent=term.type-trait after=term.type-trait.no-equality forms="customEquality trait"}
# customEquality trait
The [type trait][term.type-trait] `customEquality`, written on a [record definition][term.type.definition.record] or [union definition][term.type.definition.union] that supplies its own [equality][term.comparison.equality] via a `static member (=)`.
:::

:::add{key=term.type-trait.custom-comparison kind=term parent=term.type-trait after=term.type-trait.custom-equality forms="customComparison trait"}
# customComparison trait
The [type trait][term.type-trait] `customComparison`, written on a [record definition][term.type.definition.record] or [union definition][term.type.definition.union] that supplies its own [ordering][term.comparison.ordering] via a `static member CompareTo`.
:::

:::add{key=diag.custom-comparison.missing-member kind=diagnostic parent=sec.expressions.comparison after=diag.comparison.not-comparable code=CLEF4010}
# missing custom equality or comparison member
A type definition with `customEquality` or `customComparison` does not declare the required `static member (=)` or `static member CompareTo` with the required signature.
:::

:::add{key=diag.comparison-traits.invalid-combination kind=diagnostic parent=sec.expressions.comparison after=diag.custom-comparison.missing-member code=CLEF4009}
# invalid combination of comparison traits
A type definition combines equality or comparison traits in a contradictory or incomplete way.
:::

:::add{key=rule.custom-equality.defines-eq kind=rule parent=sec.expressions.comparison keyword=MAY binds=term.party.program
       subject=term.type-trait.custom-equality}
A [record definition][term.type.definition.record] or [union definition][term.type.definition.union] carrying the [customEquality trait][term.type-trait.custom-equality] MAY declare a [static member][term.member.static] named `(=)` of type `T * T -> bool`, and this is the sole case where `static member (=)` is permitted.
:::

:::relate{from=rule.custom-equality.defines-eq kind=exception_to to=rule.operator-member.excluded}
:::

:::add{key=rule.custom-equality.member-required kind=rule parent=sec.expressions.comparison keyword="SHALL NOT" binds=term.party.program
       subject=term.type-trait.custom-equality raises=diag.custom-comparison.missing-member}
A program SHALL NOT write the [customEquality trait][term.type-trait.custom-equality] on a [type definition][term.type.definition] `T` unless `T` is a [record definition][term.type.definition.record] or [union definition][term.type.definition.union] declaring a [static member][term.member.static] `(=)` of type `T * T -> bool`.
:::

:::add{key=rule.custom-equality.semantics kind=rule parent=sec.expressions.comparison keyword=SHALL binds=term.party.implementation
       subject=term.type-trait.custom-equality outcome=term.comparison.equality}
For operands `a` and `b` of a type `T` with the [customEquality trait][term.type-trait.custom-equality], the implementation SHALL evaluate `a = b` as `T.(=) (a, b)` and `a <> b` as `not (T.(=) (a, b))`.
:::

:::add{key=rule.custom-comparison.member-required kind=rule parent=sec.expressions.comparison keyword="SHALL NOT" binds=term.party.program
       subject=term.type-trait.custom-comparison raises=diag.custom-comparison.missing-member}
A program SHALL NOT write the [customComparison trait][term.type-trait.custom-comparison] on a [type definition][term.type.definition] `T` unless `T` is a [record definition][term.type.definition.record] or [union definition][term.type.definition.union] declaring a [static member][term.member.static] `CompareTo` of type `T * T -> Comparison`.
:::

:::add{key=rule.custom-comparison.semantics kind=rule parent=sec.expressions.comparison keyword=SHALL binds=term.party.implementation
       subject=term.type-trait.custom-comparison outcome=term.comparison.ordering}
For operands `a` and `b` of a type `T` with the [customComparison trait][term.type-trait.custom-comparison], the implementation SHALL evaluate `compare a b` as `T.CompareTo (a, b)`, `a < b` as `T.CompareTo (a, b) = Comparison.Less`, `a <= b` as `T.CompareTo (a, b) <> Comparison.More`, `a > b` as `T.CompareTo (a, b) = Comparison.More`, and `a >= b` as `T.CompareTo (a, b) <> Comparison.Less`.
:::

:::add{key=rule.custom-comparison.supplies-equality kind=rule parent=sec.expressions.comparison keyword=SHALL binds=term.party.implementation
       subject=term.type-trait.custom-comparison outcome=term.comparison.equality}
For operands `a` and `b` of a type `T` with the [customComparison trait][term.type-trait.custom-comparison] and without the [customEquality trait][term.type-trait.custom-equality], the implementation SHALL evaluate `a = b` as `T.CompareTo (a, b) = Comparison.Equal` and `a <> b` as `T.CompareTo (a, b) <> Comparison.Equal`.
:::

:::add{key=rule.comparison-traits.valid-combinations kind=rule parent=sec.expressions.comparison keyword="SHALL NOT" binds=term.party.program
       subject=term.type-trait raises=diag.comparison-traits.invalid-combination}
A program SHALL NOT combine [noEquality][term.type-trait.no-equality] with [customEquality][term.type-trait.custom-equality] or [customComparison][term.type-trait.custom-comparison], combine [noComparison][term.type-trait.no-comparison] with customComparison, or write customEquality without either noComparison or customComparison.
:::
