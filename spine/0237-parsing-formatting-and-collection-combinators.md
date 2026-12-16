---
key: spine-0237
title: Spine 237: numeric formatting and parsing, ParseError, and remaining collection combinators
track: rfc
status: draft
---

## Summary

A change set in `clef-lang-spec/spine/`, closing the remaining standard formatting, parsing, and collection-combinator items across sets 78, 157, 195, 205, 208, 216, and 219.

**Decided 2026-12-16:** Option 1 — adopt the semantic split between `parse` and `try*`: `Int.parse : string -> Result<int, ParseError>` and `Float.parse : string -> Result<float, ParseError>` return a closed value-layout core union `ParseError = | Empty | InvalidSyntax | Overflow` (zero runtime cost over `Option`, no throwing `parse`, distinguishes empty input, malformed syntax, and numeric overflow), while `try*` operations remain strictly `Option`-returning for single-cause absence (`List.tryHead`, `List.tryLast`, `List.tryItem`, `Array.tryItem`, `String.tryItem`, `Map.tryFind`, `Seq.tryHead`, `Seq.tryPick`, `Arena.tryAlloc*`), alongside `String.ofInt`, `String.ofFloat`, and the remaining total and proof-gated collection combinators. The project owner's words: `"1"`. The alternative considered was `Int.tryParse` / `Float.tryParse` returning `Option<int>` / `Option<float>` without a structured error union. Sets 78, 157, 205, 208, 216, and 219 are updated the same day. The other calls in this set are proposals in their wording.

Closes the remaining standard formatting, parsing, and collection-combinator bullets left open across sets 78 (`0078-joining-strings.md`), 157 (`0157-seq-operations.md`), 181 (`0181-result-operations-and-failwith.md`), 195 (`0195-real-text-exponent-bounds.md`), 205 (`0205-map-and-set-collections.md`), 208 (`0208-list-operations.md`), 216 (`0216-array-and-view-operations.md`), and 219 (`0219-string-operations.md`):
- **Total numeric formatting (`String.ofInt`, `String.ofFloat`):** `String.ofInt : int -> string` formats an integer in base 10; `String.ofFloat : float -> string` formats a real using the exact same ECMA-262 shortest-round-trip decimal/scientific rules (`[10^-6, 10^21)` plain decimal, lowercase `e` outside) established by set 195 identically on native and JSIR targets.
- **Structured exception-free numeric parsing (`Int.parse`, `Float.parse`, `ParseError`):** `Int.parse : string -> Result<int, ParseError>` and `Float.parse : string -> Result<float, ParseError>` return a closed value-layout union `type ParseError : struct = | Empty | InvalidSyntax | Overflow`, distinguishing empty text, malformed syntax, and out-of-range/non-finite overflow with zero runtime exceptions and zero allocation overhead over `Option`. Single-cause absence lookups (`List.tryHead`, `List.tryLast`, `List.tryItem`, `Array.tryItem`, `String.tryItem`, `Map.tryFind`, `Seq.tryHead`, `Seq.tryPick`, `Arena.tryAlloc*`) stay cleanly on the `try*` -> `Option<'T>` convention.
- **Remaining total & proof-gated collection combinators:**
  - `Seq.toArray` and `Seq.toList` (materializing a finite sequence, completing set 157).
  - `Map.map`, `Map.filter`, `Map.change`, `Map.count`, and `Set.count`, plus proof-gated `Set.minElement` and `Set.maxElement` (`partial`, non-empty `Set.count s > 0` enforced as a `required` compile-time proof per set 13, completing set 205).
  - `List.tryHead`, `List.tryLast`, `List.tryItem`, `List.sort`, and `List.sortBy` (`'T : comparison`, completing set 208), plus `Array.sortInPlace` (requiring writable `ReadWrite` array, `CCS8020` on `ReadOnly`, completing set 216).
  - **Equal-length two-collection combinators:** `List.zip`, `List.map2`, `List.fold2`, `Array.zip`, `Array.map2`, and `Array.iter2` are supplied as `partial` operations defined only where both input collections have equal length (`a.Length = b.Length`), enforced as `required` compile-time proofs per set 13 (zero runtime exceptions).

```
formatting, parsing & remaining collection combinators (closing sets 78, 157, 195, 205, 208, 216, 219)
├─ formatting                  String.ofInt : int -> string; String.ofFloat : float -> string (set 195 bounds)
├─ numeric parsing (decided)   Int.parse : string -> Result<int, ParseError>
│                              Float.parse : string -> Result<float, ParseError>
│                              type ParseError : struct = | Empty | InvalidSyntax | Overflow
│                              (try* stays Option-returning for single-cause absence ops)
└─ Seq / Map / Set / List / Array
   ├─ total ops                Seq.toArray, Seq.toList; Map.{map,filter,change,count}; Set.count;
   │                           List.{tryHead,tryLast,tryItem,sort,sortBy}; Array.sortInPlace (ReadWrite)
   ├─ proof-gated non-empty    Set.minElement, Set.maxElement (Set.count s > 0 required, set 13)
   └─ proof-gated equal-len    List.{zip,map2,fold2}, Array.{zip,map2,iter2} (a.Length = b.Length required, set 13)
```

Where each entry comes from: `archive/spec/introduction.md` line 246 (`String.ofInt`); sets 13, 32, 58, 75, 78, 145, 157, 181, 195, 205, 208, 216, and 219.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| How are integers and reals formatted to `string` outside interpolation? | `String.ofInt : int -> string` (base 10) and `String.ofFloat : float -> string` (obeying set 195's ECMA-262 `[10^-6, 10^21)` bounds identically on native and JSIR) | `rule.string.numeric-format-supplied` |
| How are `Int.parse` and `Float.parse` typed, and what error union do they return? | `Int.parse : string -> Result<int, ParseError>` and `Float.parse : string -> Result<float, ParseError>` returning the closed value-layout union `ParseError` (`Empty \| InvalidSyntax \| Overflow`), with zero runtime exceptions; single-cause absence ops keep `try* -> Option` (decided 2026-12-16) | `term.parse-error`, `rule.numeric.parse-supplied` |
| Which remaining total operations are added to `Seq`, `Map`, `Set`, `List`, and `Array`? | `Seq.{toArray, toList}`, `Map.{map, filter, change, count}`, `Set.count`, `List.{tryHead, tryLast, tryItem, sort, sortBy}`, and `Array.sortInPlace` (requiring writable array, `CCS8020` on `ReadOnly`) | `rule.collections.additional-ops-supplied` |
| How are `Set.minElement`, `Set.maxElement`, and equal-length `zip`/`map2`/`fold2`/`iter2` checked without exceptions? | As `partial` operations whose non-empty (`Set.count s > 0`) or equal-length (`a.Length = b.Length`) obligations are enforced as `required` compile-time proofs (set 13) | `rule.collections.equal-length-and-set-extremes-required` |

**In a program.**

| Written | Outcome |
|---|---|
| `String.ofInt (-42)` | `"-42"` |
| `String.ofFloat 0.000001` | `"0.000001"` (set 195 `[10^-6, 10^21)`) |
| `Int.parse "42"` | `Ok 42` |
| `Int.parse ""` | `Error Empty` |
| `Int.parse "abc"` | `Error InvalidSyntax` |
| `Float.parse "1e99999"` | `Error Overflow` |
| `if a.Length = b.Length then Array.map2 (+) a b else []` | accepted (`a.Length = b.Length` proved) |
| `Array.zip a b` (nothing known about lengths) | refused at compile time (`required` equal-length proof unproved) |
| `if Set.count s > 0 then Set.minElement s else 0` | accepted (`Set.count s > 0` proved) |
| `Array.sortInPlace roArr` (immutable `ReadOnly` array) | refused (`CCS8020`, set 145) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `List.sort` and `Array.sortInPlace` require `'T : comparison` (set 75); `List.sortBy` requires the key type `'K : comparison` | set 75 |
| `String.ofInt x` and `String.ofFloat x` produce the exact same text as `$"{x}"` (sets 79 and 195) | `rule.string.numeric-format-supplied` and set 195 |
| Because `ParseError` is a 3-case payload-free `: struct` union, `Result<int, ParseError>` has the exact same flat value-layout cost as `Option<int>` while distinguishing `Empty`, `InvalidSyntax`, and `Overflow` | `term.parse-error` and set 58 |
| Single-cause absence lookups (`List.tryHead`, `List.tryLast`, `List.tryItem`, `Array.tryItem`, `String.tryItem`, `Map.tryFind`, `Seq.tryHead`, `Seq.tryPick`, `Arena.tryAlloc*`) remain cleanly `Option`-returning under `try*`, while multi-cause parsing uses `parse` returning `Result<_, ParseError>` | `rule.numeric.parse-supplied` and sets 157, 205, 208, 216, 219, 223 |

**Three calls I made.**

1. **Adopt the clean `parse` (`Result<_, ParseError>`) vs `try*` (`Option<_>`) semantic split.** Confirmed 2026-12-16. Multi-cause text parsing (`Int.parse`, `Float.parse`) returns `Result<_, ParseError>` with a closed value-layout union (`Empty | InvalidSyntax | Overflow`) at zero runtime cost over `Option`, avoiding any throwing `parse` function while letting callers distinguish bad syntax from overflow; single-cause absence operations keep `try* -> Option<'T>`.
2. **Enforce equal-length preconditions on `List.{zip,map2,fold2}` and `Array.{zip,map2,iter2}` and non-empty preconditions on `Set.{minElement,maxElement}` as `required` compile-time proofs (set 13)**, completely eliminating F#'s `ArgumentException` / `InvalidOperationException` on mismatched lengths or empty sets.
3. **Enter `term.parse-error` under `sec.expressions.strings` with zero new diagnostics**, reusing `term.partial`, `term.enforcement.static.required`, `term.scope`, and `CCS8020`.

**The alternative, not chosen.** Supply `Int.tryParse : string -> Option<int>` and `Float.tryParse : string -> Option<float>` without a core `ParseError` union (collapsing empty input, malformed syntax, and overflow into `None`).

**Left to later sets.**

- None; closes the remaining core prelude combinators left by sets 78, 157, 195, 205, 208, 216, and 219.

**Found in the chapters, not resolved.**

- **`archive/spec/introduction.md` line 246** writes `String.ofInt x`, while no chapter in `clef-lang-spec` previously wrote a full signature table for `String.ofFloat`, `Int.parse`, `Float.parse`, `ParseError`, or two-collection `zip`/`map2` preconditions.

:::add{key=term.parse-error kind=term parent=sec.expressions.strings after=term.concatenation forms="ParseError,parse error"}
# ParseError
The closed value-layout (`: struct`) core union `type ParseError : struct = | Empty | InvalidSyntax | Overflow` reporting why text parsing failed.
:::

:::add{key=rule.string.numeric-format-supplied kind=rule parent=sec.expressions.strings keyword=SHALL binds=term.party.implementation
       subject=term.type.static.string outcome=term.scope}
The implementation SHALL supply in [scope][term.scope] `String.ofInt : int -> string` (base-10 formatting) and `String.ofFloat : float -> string` (using the exact shortest-round-trip decimal and scientific exponent bounds of interpolated real formatting identically on native and [JSIR][term.setting.compilation.target.jsir] targets).
:::

:::add{key=rule.numeric.parse-supplied kind=rule parent=sec.expressions.strings keyword=SHALL binds=term.party.implementation
       subject=term.parse-error outcome=term.scope}
The implementation SHALL supply in [scope][term.scope] total, exception-free numeric parsing operations `Int.parse : string -> Result<int, ParseError>` and `Float.parse : string -> Result<float, ParseError>` over the flat value-layout [ParseError][term.parse-error] union (`Empty`, `InvalidSyntax`, `Overflow`), keeping `try*` for single-cause `Option`-returning absence operations.
:::

:::add{key=rule.collections.additional-ops-supplied kind=rule parent=sec.expressions.arrays keyword=SHALL binds=term.party.implementation
       subject=term.enumerable outcome=term.scope}
The implementation SHALL supply in [scope][term.scope] `Seq.toArray` and `Seq.toList` over [sequences][term.sequence], `Map.map`, `Map.filter`, `Map.change`, and `Map.count` over [maps][term.map], `Set.count` over [sets][term.set], `List.tryHead`, `List.tryLast`, `List.tryItem`, `List.sort`, and `List.sortBy` over lists, and `Array.sortInPlace` over writable [arrays][term.array] (`CCS8020` on read-only arrays).
:::

:::add{key=rule.collections.equal-length-and-set-extremes-required kind=rule parent=sec.expressions.arrays keyword=SHALL binds=term.party.implementation
       subject=term.partial outcome=term.enforcement.static.required}
The implementation SHALL supply `Set.minElement` and `Set.maxElement` (defined only where `Set.count s > 0`) and `List.zip`, `List.map2`, `List.fold2`, `Array.zip`, `Array.map2`, and `Array.iter2` (defined only where both input collections have equal length) as [partial][term.partial] operations whose [obligations][term.obligation] are enforced as [required proofs][term.enforcement.static.required], emitting no runtime exception.
:::
