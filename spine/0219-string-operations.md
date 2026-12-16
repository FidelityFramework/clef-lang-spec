---
key: spine-0219
title: Spine 219: String module operations and UTF-8 byte vs scalar length
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-15:** Option 1 — omit unqualified `String.length` under Invariant 8 and require explicit `String.byteLength` (O(1) UTF-8 bytes) or `String.charLength` (O(n) Unicode scalars), alongside the full `String.*` operations and snapshot byte conversions. The project owner's words: `"1"`. The alternative considered was supplying `String.length` as an alias for `String.charLength`. Sets 68 and 78 are updated the same day. The other calls in this set are proposals in their wording.

Completes the final core collection module alongside sets 157 (`Seq.*`), 181 (`Result.*`), 187 (`Option.*`), 205 (`Map.*`/`Set.*`), 208 (`List.*`), and 216 (`Array.*`/`View.*`), closing the open items in sets 68 (`0068-strings.md` line 81) and 78 (`0078-joining-strings.md` line 63). Sets 25, 68, and 78 already fixed the core `string` semantics:
- `string` is an immutable sequence of Unicode scalar values (`char`), stored as valid UTF-8 (`rule.string.well-formed-utf8`, set 25).
- Indexing `s.[i]`, slicing `s.[lo..hi]`, cons `c :: rest`, array patterns `[ a; b; c ]`, and `for c in s do ...` operate on **Unicode scalar values (`char`)**, with slices and tails producing `string` (set 68).
- `a + b` concatenates two strings (set 78).

This set enters the **`String` module operations** from `native-type-universe.md` §§2.5, 4.1 and `native-type-mappings.md` lines 407–454:
- **Explicit length & emptiness:** `String.byteLength : string -> int` (O(1) UTF-8 byte count, preserved identically on JSIR per `native-type-universe.md` line 560), `String.charLength : string -> int` (Unicode scalar count), and `String.isEmpty : string -> bool`.
- **Null-free search, slicing, transformation, and traversal:** `String.tryItem`, `String.indexOf`, `String.slice` (returning `Option<'T>`, never `-1` or exceptions), `String.chars` (`string -> seq<char>`), `String.concat`, `String.split`, `String.trim`, `String.startsWith`, `String.endsWith`, `String.contains`, `String.replace`, `String.map`, `String.iter`, `String.exists`, `String.forall`, `String.ofChars` (`array<char> -> string`), and `String.toChars` (`string -> array<char>`).
- **Snapshot UTF-8 byte conversions:** `String.toBytes : string -> array<int>` (independent mutable snapshot of UTF-8 bytes), `String.tryFromBytes : array<int> -> option<string>` (byte-range evidence `[0..255]` checked statically; UTF-8 validity checked at runtime returning `None` on malformed bytes), and `String.fromBytes : array<int> -> string` (partial: both byte-range `[0..255]` and UTF-8 validity enforced as `required` compile-time proofs per set 13; all three preserve strict snapshot isolation).

Clef follows `native-type-universe.md` §§2.5 and 4.1 by omitting unqualified `String.length` under Invariant 8 — requiring callers to choose explicitly between **`String.byteLength`** (O(1) UTF-8 byte count) and **`String.charLength`** (O(n) Unicode scalar count), preventing both the classic UTF-8 byte-vs-char indexing bug and hidden O(n) scans.

```
String module operations (building on sets 25, 68, 78)
├─ explicit lengths              String.byteLength (UTF-8 bytes, identical on native & JSIR)
│                                String.charLength (Unicode scalar values)
├─ total & Option ops            isEmpty, tryItem, indexOf, slice, chars, concat, split, trim,
│                                startsWith, endsWith, contains, replace, map, iter, exists, forall,
│                                ofChars, toChars
├─ UTF-8 byte snapshots          toBytes (independent mutable snapshot), tryFromBytes (runtime UTF-8 check),
│                                fromBytes (partial; [0..255] + valid UTF-8 required proof, set 13)
└─ unqualified String.length     omitted: callers explicitly pick String.byteLength or String.charLength (decided 2026-12-15)
```

Where each entry comes from: `native-type-universe.md` §§2.5, 4.1 (lines 185–201, 505–573); `native-type-mappings.md` lines 407–454; sets 13, 25, 32, 68, 78, and 90.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Which `String` module operations does Clef supply? | `byteLength`, `charLength`, `isEmpty`, `tryItem`, `indexOf`, `slice`, `chars`, `concat`, `split`, `trim`, `startsWith`, `endsWith`, `contains`, `replace`, `map`, `iter`, `exists`, `forall`, `ofChars`, `toChars`, `toBytes`, `tryFromBytes`, and proof-gated `fromBytes` (no unqualified `String.length`, decided 2026-12-15) | `rule.string.operations.supplied` |
| Do `String.byteLength` and `String.charLength` agree across native UTF-8 and JSIR UTF-16 host targets? | Yes: `String.byteLength` always returns the UTF-8 byte count and `String.charLength` always returns the Unicode scalar count, on every target including JSIR | `rule.string.length-semantics` |
| How do `String.toBytes`, `String.tryFromBytes`, and `String.fromBytes` protect string immutability and UTF-8 validity? | All three copy independent snapshots (no mutable aliasing of string buffers); `tryFromBytes` requires `[0..255]` byte range statically and validates UTF-8 into `Option<string>`; `fromBytes` is partial and enforces both `[0..255]` and UTF-8 validity as a `required` compile-time proof (set 13) | `rule.string.byte-conversions.snapshot`, `rule.string.from-bytes.required` |

**In a program.** With `let s = "Hello, 世界!"` (10 Unicode scalar values; 15 UTF-8 bytes):

| Written | Outcome |
|---|---|
| `String.byteLength s` | `15` (native and JSIR) |
| `String.charLength s` | `10` (native and JSIR) |
| `String.length s` | refused: choose `String.byteLength` or `String.charLength` |
| `String.tryItem 7 s` | `Some '世'` |
| `String.indexOf '世' s` | `Some 7` (no `-1` sentinel) |
| `String.ofChars [ 'a'; '世' ]` | `"a世"` |
| `String.tryFromBytes [ 0xFF ]` | `None` (valid byte range, invalid UTF-8) |
| `let b = String.toBytes s; b.[0] <- 65` | `s` is unchanged (`"Hello, 世界!"`) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `s.[i]` (set 68) is in bounds iff `0 <= i < String.charLength s` | set 68 (`rule.string.treated-as-array`) and `rule.string.length-semantics` |
| `String.isEmpty s` is equivalent to `String.byteLength s = 0` and to `String.charLength s = 0` | UTF-8 encodes every scalar in 1–4 bytes |
| `String.tryItem` unifies the two spellings found in `native-type-universe.md` (`String.charAt` at line 195 vs `String.tryItem` at line 570), matching `List.tryItem` and `Array.tryItem` | sets 208 and 216 |

**Three calls I made.**

1. **Require explicit `String.byteLength` and `String.charLength`, omitting unqualified `String.length` under Invariant 8.** Confirmed 2026-12-15. Because Clef strings are UTF-8 in memory (`byteLength` is O(1)) while indexed by Unicode scalar value (`charLength` is O(n) on UTF-8, set 68), an unqualified `String.length` is inherently ambiguous between O(1) buffer size and O(n) character count. Naming both explicitly follows `native-type-universe.md` lines 198–199 verbatim.
2. **Standardize checked indexed lookup on `String.tryItem`** (matching `native-type-universe.md` line 570 and `List.tryItem`/`Array.tryItem`), dropping the duplicate one-off `String.charAt` spelling at line 195.
3. **Enter `String.fromBytes` as `partial` with `required` enforcement (sets 13 and 32)** alongside total `String.tryFromBytes` and `String.toBytes`, preserving the exact snapshot-isolation invariant of `native-type-mappings.md` lines 450–454 with zero new terms or diagnostics.

**The alternative, not chosen.** Supply `String.length : string -> int` as an alias for `String.charLength` (Unicode scalar count) alongside `String.byteLength` and `String.charLength`, so F# idioms like `List.map String.length xs` and `0 <= i < String.length s` for `s.[i]` work directly without renaming.

**Left to later sets.**

- String-to-number parsing (`Int.tryParse`, `Float.tryParse`) and explicit numeric formatting (`String.ofInt`, etc.). *Settled 2026-12-16 by set 237 (`Int.parse`/`Float.parse` returning `Result<_, ParseError>`, plus `String.ofInt` and `String.ofFloat`).*

**Found in the chapters, not resolved.**

- **`native-type-universe.md` names checked character lookup two ways:** `String.charAt 7 s` at line 195 and `String.tryItem i s` at line 570.
- **`inference-application-resolution.md` line 267** writes `List.map String.length ["hello"; "world"]` (inherited F# example), whereas **`native-type-universe.md` lines 198–199 and 526–573** writes only `String.byteLength` and `String.charLength`.

:::add{key=rule.string.operations.supplied kind=rule parent=sec.expressions.strings keyword=SHALL binds=term.party.implementation
       subject=term.type.static.string outcome=term.scope}
The implementation SHALL supply in [scope][term.scope] the `String` module operations `byteLength`, `charLength`, `isEmpty`, `tryItem`, `indexOf`, `slice`, `chars` (yielding a [sequence][term.sequence] of [characters][term.type.static.character]), `concat`, `split`, `trim`, `startsWith`, `endsWith`, `contains`, `replace`, `map`, `iter`, `exists`, `forall`, `ofChars`, `toChars`, `toBytes`, `tryFromBytes`, and `fromBytes` over [strings][term.type.static.string].
:::

:::add{key=rule.string.length-semantics kind=rule parent=sec.expressions.strings keyword=SHALL binds=term.party.implementation
       subject=term.type.static.string}
The implementation SHALL make `String.byteLength s` return the exact count of UTF-8 bytes encoding `s` and `String.charLength s` return the exact count of Unicode scalar values in `s` on every [compilation target][term.setting.compilation.target], including [JSIR][term.setting.compilation.target.jsir].
:::

:::add{key=rule.string.byte-conversions.snapshot kind=rule parent=sec.expressions.strings keyword="SHALL NOT" binds=term.party.implementation
       subject=term.type.static.string}
The implementation SHALL NOT allow a mutation of an [array][term.array] passed to `String.fromBytes` or `String.tryFromBytes`, or returned by `String.toBytes`, to alter any [string][term.type.static.string] value (each conversion produces an independent snapshot, and `String.tryFromBytes` returns `None` for byte sequences that are not well-formed UTF-8 after static byte-range `[0..255]` evidence is established).
:::

:::add{key=rule.string.from-bytes.required kind=rule parent=sec.expressions.strings keyword=SHALL binds=term.party.implementation
       subject=term.partial outcome=term.enforcement.static.required}
The implementation SHALL supply `String.fromBytes` as a [partial][term.partial] operation whose `[0..255]` byte-range and well-formed UTF-8 [obligations][term.obligation] are enforced as [required proofs][term.enforcement.static.required], emitting no runtime exception.
:::
