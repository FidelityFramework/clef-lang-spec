---
key: spine-0213
title: Spine 213: no raw bit-cast and Cryptography intrinsic module scope
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-15:** `Cryptography.sha1`, `base64Encode`, and `base64Decode` move out of core compiler intrinsics to the `Fidelity.Cryptography` library under Invariant 8, while `rule.bits.no-raw-bit-cast` (forbidding raw float-to-integer bit-punning in favor of BAREWire) and set 140's `Bits.*` math operations stay in core. The project owner's words: "1". The alternative considered was keeping those three functions as built-in core compiler intrinsics. The other calls in this set are proposals in their wording.

Closes the remaining two parts of `intrinsics-cryptography-bits.md` after set 140 entered `Bits.ctz`, `Bits.popcount`, and `Bits.select`:
1. **No raw bit-cast / type-punning (`§1`, lines 27–35):** Reinterpreting a typed value (such as a `float` or dimensioned `float<m>`) as raw integer bits (`reinterpret_cast` / `BitConverter.DoubleToInt64Bits`) is deliberately absent from Clef — it discards type, dimension, and numeric-selection provenance. Structured binary serialization uses **BAREWire** (set 172), never bit-punning.
2. **`Cryptography` intrinsic module (`§2`, lines 37–113):** The chapter specifies a narrow 3-function intrinsic module for RFC 6455 WebSocket handshakes — `Cryptography.sha1 : array<int> -> array<int>`, `Cryptography.base64Encode : array<int> -> string`, and `Cryptography.base64Decode : string -> ...` — while §1 (lines 20–25) simultaneously states that `Fidelity.Cryptography` is the peer library for the broader algorithm portfolio, key custody, authenticated encryption, and post-quantum implementations. In addition, §2.4 line 105 specifies that `base64Decode` on invalid input *"Returns empty array (or runtime error in debug mode)"*, which conflicts with Clef's exception-free `Result`/`Option` error discipline (sets 13 and 181).

That puts one sharp Invariant 8 question squarely on the table: **should `Cryptography.sha1`, `Cryptography.base64Encode`, and `Cryptography.base64Decode` stay in the core compiler intrinsic surface (with `base64Decode` returning `Option<array<int>>` instead of silently returning empty / debug crashing), OR should all three be moved out of core compiler intrinsics into the `Fidelity.Cryptography` library** (keeping only the `no-raw-bit-cast` rule and set 140's `Bits.*` math ops in core)?

```
intrinsics-cryptography-bits.md (remainder after set 140 Bits.*)
├─ no raw bit-cast                no float<->int bit-punning; structured wire encoding uses BAREWire (set 172)
└─ Cryptography intrinsic module  sha1, base64Encode, base64Decode (RFC 6455 WebSocket handshake)
   ├─ move to Fidelity.Cryptography library (Invariant 8; core keeps only Bits.* & no-bit-cast)  (decided)
   └─ or keep sha1 / base64Encode / base64Decode as core compiler intrinsics (Option<array<int>> on decode) (not chosen)
```

Where each entry comes from: `intrinsics-cryptography-bits.md` §§1–2 (lines 8–113); sets 13, 140, 172, and 181.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Does Clef supply a raw float-to-integer bit-cast (`reinterpret_cast`) intrinsic? | No: bit-punning typed values discards representation and dimensional provenance; structured binary serialization uses BAREWire (set 172) | `rule.bits.no-raw-bit-cast` |
| Do `Cryptography.sha1`, `Cryptography.base64Encode`, and `Cryptography.base64Decode` belong in core compiler intrinsics or in `Fidelity.Cryptography`? | Moved to the `Fidelity.Cryptography` library under Invariant 8 — the core language does not bake legacy SHA-1 or RFC 4648 Base64 into compiler intrinsics, keeping only `Bits.*` math ops (set 140) and `no-raw-bit-cast` in core (decided) | `rule.bits.no-raw-bit-cast` (no `Cryptography.*` core rules) |

**In a program.**

| Written | Outcome (Option 1: `Fidelity.Cryptography` library) | Outcome (Option 2: core compiler intrinsics) |
|---|---|---|
| `open Fidelity.Cryptography` + `sha1 data` / `base64Encode data` | library call (type-safe `Result`/`Option` decoding, hardware-provider backed via set 201) | core compiler intrinsic `Cryptography.sha1` / `Cryptography.base64Encode` |
| `base64Decode "!!!not-base64!!!"` | library returns `Error ...` / `None` (zero silent empty-array or debug crash) | core intrinsic returns `None` (`Option<array<int>>`) |
| `Bits.floatToIntBits 1.0` | absent from Clef (use BAREWire, set 172) | absent from Clef (use BAREWire, set 172) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Because `float` has no fixed source-level bit width (sets 24 and 171), a raw `float -> int` bit-cast is ill-defined in Clef source and gets no entry under Invariant 8 | `rule.bits.no-raw-bit-cast` and sets 24, 171 |
| Under Option 1, the core compiler is not permanently coupled to legacy SHA-1 (WebSocket RFC 6455) or Base64, while `Fidelity.Cryptography` owns the full algorithm portfolio and hardware bindings | Invariant 8 and `intrinsics-cryptography-bits.md` lines 20–25 |
| Under Option 2, `rule.cryptography.intrinsics-supplied` is added to this set supplying pure `Cryptography.sha1`, `Cryptography.base64Encode`, and `Cryptography.base64Decode : string -> Option<array<int>>` (fixing §2.4's silent empty-array / debug-crash behavior) | sets 13 and 181 |

**Two calls I made.**

1. **Move `Cryptography.sha1`, `base64Encode`, and `base64Decode` out of core compiler intrinsics into `Fidelity.Cryptography` under Invariant 8, keeping `rule.bits.no-raw-bit-cast` in the core spine.** This was the question of the set, and it is decided so. SHA-1 is a legacy hash needed only for RFC 6455 WebSocket handshakes (not even Clef's credential or MBS crypto policy, §1 line 24), and Base64 is a standard library text codec; neither needs compiler-intrinsic status when `Fidelity.Cryptography` already exists.
2. **Enter `rule.bits.no-raw-bit-cast` explicitly** from §1 lines 27–35 so Clef's deliberate exclusion of bit-punning is recorded directly in `sec.expressions.bitwise` alongside set 140.

**The alternative, not chosen.** Keep `Cryptography.sha1`, `Cryptography.base64Encode`, and `Cryptography.base64Decode` as built-in pure compiler intrinsics in the core language (matching `intrinsics-cryptography-bits.md` §2), fixing `Cryptography.base64Decode` to return `Option<array<int>>` (or `Result`) rather than silently returning an empty array or crashing in debug mode.

**Left to later sets.**

- `Bits.bswap` / endian byte-order helpers if any are needed beyond BAREWire schema descriptors (set 172).

**Found in the chapters, not resolved.**

- **`intrinsics-cryptography-bits.md` line 105** says `Cryptography.base64Decode` on invalid characters *"Returns empty array (or runtime error in debug mode)"*, conflicting with sets 13 and 181 (no runtime exceptions/panics, explicit `Option`/`Result`), and lines 87 & 110 still write retired `[| ... |]` array literals (set 60).

:::add{key=rule.bits.no-raw-bit-cast kind=rule parent=sec.expressions.bitwise keyword="SHALL NOT" binds=term.party.implementation
       subject=term.representation}
The implementation SHALL NOT supply raw bit-cast or type-punning operations that reinterpret typed values (such as [reals][term.numeric-kind.real] or dimensioned numbers) as raw integer bit patterns, directing binary serialization exclusively through [BAREWire][term.barewire] structured descriptors.
:::
