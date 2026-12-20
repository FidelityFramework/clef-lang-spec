---
title: "Normative References"
weight: 4
category: Process
status: normative
---

Where this specification invokes a provision of a referenced document,
the implementation shall satisfy that provision. For dated references,
only the cited edition applies. For undated references, the latest edition
of the referenced document applies.

## Numeric representation and arithmetic

- **IEEE 754-2019** — *IEEE Standard for Floating-Point Arithmetic.* Governs the IEEE-754 representations selectable by [Numeric Selection](numeric-selection.md), their error model, and the rounding-direction attributes required by [Rounding](rounding.md).
- **IEEE 1788-2015** — *IEEE Standard for Interval Arithmetic.* Governs the soundness obligation for interval enclosures (the outward-rounding requirement) referenced by [Rounding](rounding.md) and the real interval domain of [Numeric Selection §9.1](numeric-selection.md).
- **Standard for Posit Arithmetic (2022)** — Governs the full-gamut posit representations and their quire (the `16n`-bit accumulator width and its exact-accumulation semantics) referenced by [Numeric Selection](numeric-selection.md) and [Rounding](rounding.md).
- **Jonnalagadda, Thotli & Gustafson (2026), arXiv:2603.01615, *Closing the Gap Between Float and Posit Hardware Efficiency*** — Governs the bounded-regime b-posit representation and its fixed 800-bit universal quire referenced by [Numeric Selection §10.2](numeric-selection.md) and [Rounding §4](rounding.md).

## Cryptographic operations

- **FIPS 180-4** — *Secure Hash Standard.* Governs the SHA-1 digest required of the `Cryptography.sha1` intrinsic ([Cryptography and Bits Intrinsic Modules](intrinsics-cryptography-bits.md)).
- **RFC 4648** — *The Base16, Base32, and Base64 Data Encodings.* Governs the Base64 encoding and decoding required of the `Cryptography.base64Encode` / `Cryptography.base64Decode` intrinsics.

## Text

- **The Unicode Standard** — Governs character classification, identifiers, and string semantics throughout [Lexical Analysis](lexical-analysis.md) and the text-handling chapters. The undated reference applies: the latest edition of The Unicode Standard governs unless a specific chapter cites a fixed version.
- **[RFC 3629](https://www.rfc-editor.org/rfc/rfc3629.html#section-3)** — *UTF-8, a transformation format of ISO 10646.* Sections 3 and 4 define well-formed UTF-8 for [byte-unit conversions](native-type-mappings.md#integer-byte-unit-conversions).

<a id="note-on-the-relationship-to-this-specification"></a>

## Precedence of normative references

If a restatement conflicts with a provision of a normative reference
invoked by this specification, the referenced provision governs.

**NOTE** The opening handshake in RFC 6455, *The WebSocket Protocol*, uses SHA-1 and Base64. Its framing applies network byte order.
