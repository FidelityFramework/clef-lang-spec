---
title: "Obligation Elision Soundness and Self-Hosting Bootstrap"
weight: 710
category: Compiler
status: normative
---

> **Status: NORMATIVE** — This chapter is aligned with `program-hypergraph`, `backend-lowering-architecture`, `ffi-boundary`, and `barewire-representation`. Its formal soundness properties are mechanized with zero axioms in `ClefSpec.Phg.ObligationElisionSoundness` and audited in `ClefSpec.SpecAudit`.

---

## 1. Non-Vacuous SMT Obligation Discharge, Front-End `sat` Trapping, and Guard Elision

When the compiler emits SMT-LIB2 queries from `PhgObligationStore` for Tier-2 solver discharge (e.g. `cvc5`), obligation admission and guard elision in CCS, Alex (`SmtElisionGate`), and Composer (`ProofDispatch`) SHALL obey a strict **non-vacuity, decidability, and front-end trap boundary**:

1. **Decidable Modeled Obligation Set**: Only obligation kinds whose negated safety condition is faithfully encoded in `PhgSmtEmitter` are eligible for SMT-backed promotion to `DischargedBySmt` or front-end `sat` trapping:
   - `DivisorNonZero`
   - `ArrayIndexBounds`
   - `RangeBounds`
   - `BitwiseBounds`
   - `RealRangeBounds`
2. **Unmodeled Obligations SHALL NOT Be Discharged Vacuously**: Obligation kinds without a faithful SMT-LIB2 negation encoding (such as `MatchExhaustive` and `RegionLifetime`) SHALL NOT emit `(assert false)`, SHALL NOT be promoted to `DischargedBySmt`, and SHALL NOT trigger solver `sat` traps regardless of solver output. Their queries SHALL remain satisfiable (`(assert true)`), leaving `MatchExhaustive` and `RegionLifetime` to their dedicated structural compile-time verifiers (`CCS8521`, `CCS8101`/`CCS8102`).
3. **Verdict Disposition (Strict Front-End `sat` Trap & Explicit `check` Guards)**: For every decidably modeled obligation kind, the solver verdict on the negated safety condition `(assert (not Safety))` SHALL determine one of three mutually exclusive dispositions:
   - **`unsat`** (safety proved, no counterexample exists): MAY authorize guard elision (`ActElideGuard`), promoting the obligation to `DischargedBySolver`.
   - **`sat`** (concrete counterexample exists under the established path and domain premises): SHALL trap immediately in the front end as a hard compile-time error (`CCS8350`, `ActTrapFrontend`), refusing backend lowering so provably violated or unguarded obligations do not roll downhill into codegen.
   - **`unknown`** (solver timeout, incomplete theory, or unmodeled obligation kind): for an explicit `check P then A else B` guard, SHALL retain the explicit runtime branch (`ActRetainGuard`) rather than eliding it; for an unguarded partial operation (`/` / `%` / shift / indexing / `Bits.ctz` / `Bits.popcount`), an undischarged required proof SHALL be refused at compile time (`CCS8483` / required proof obligation; no silent runtime trap or implicit backstop is synthesized).

*Backing Rocq Theorems (`ClefSpec.Phg.ObligationElisionSoundness`):*
- `unmodeled_never_promoted`
- `non_unsat_never_promoted`
- `modeled_sat_traps_frontend`
- `only_unsat_elides_guard`
- `sat_never_reaches_codegen_guard`
- `unmodeled_always_retains_guard`

---

## 2. Signed and Unsigned `RangeBounds` Encoding

To prevent signedness erasure across integer carriers (`Int8`–`Int64` vs `UInt8`–`UInt64`, and C ABI `Sint*` vs `Uint*` carriers at FFI boundaries):

1. **`AuxBits` Bit Layout**: `RangeBounds` obligations SHALL encode target bit width in bits `0..7` (`bits < 256`) and target signedness in bit `8` (`0x100` set for signed carriers, clear for unsigned carriers).
2. **Exact Carrier Intervals**:
   - Signed $w$-bit carrier ($w \ge 1$): $[-2^{w-1}, 2^{w-1}-1]$.
   - Unsigned $w$-bit carrier: $[0, 2^w - 1]$.
3. **Non-Aliasing of Signed and Unsigned Ranges**: A value interval $[lo, hi]$ fitting an unsigned $w$-bit carrier (e.g. $[0, 200]$ for `UInt8`) SHALL NOT be accepted as fitting a signed $w$-bit carrier (`Int8`), and a signed interval containing negative values (e.g. $[-100, 100]$ for `Int8`) SHALL NOT be accepted as fitting an unsigned carrier (`UInt8`).

*Backing Rocq Theorems (`ClefSpec.Phg.ObligationElisionSoundness`):*
- `range_aux_roundtrip`
- `range_fits_b_sound`
- `signed_unsigned_range_distinguished`

---

## 3. Per-Kind Site-Mask Disjointness

A single PHG `NodeId` MAY carry multiple obligations of distinct kinds (for example, both an array-index bounds obligation and a range-bounds or divisor obligation within the same lowered site).

1. **Separate Per-Kind Masks**: `SmtElisionResult` SHALL track SMT-discharged sites using distinct per-kind masks (`DivisorSiteMask`, `ArrayBoundsSiteMask`, `RangeSiteMask`), queried via `isSiteKindSmtDischarged`.
2. **No Cross-Kind Aliasing**: Discharging an obligation of kind $k_1$ at site $s$ SHALL NOT mark kind $k_2 \ne k_1$ as discharged at site $s$.

*Backing Rocq Theorems (`ClefSpec.Phg.ObligationElisionSoundness`):*
- `site_mask_non_aliasing`
- `site_mask_records_matching_kind`
- `site_mask_unmodeled_noop`

---

## 4. Self-Hosting Bootstrap Architecture

A conforming self-hosted Clef toolchain compiles from pure Clef sources (zero exceptions, zero `null`, zero raw pointer arithmetic, using Farscape POSIX/platform FFI primitives and portable MLIR lowering) across four verifiable stages:

1. **Stage 0 — Wire & Configuration Substrate**: Pure-Clef `BAREWire` codec (sticky `Cursor.Fault = -1`, ULEB128/ZigZag, IEEE-754 bit casts via `Bits.*`) and deterministic TOML/JSON parsers, differentially verified byte-for-byte against the reference implementation.
2. **Stage 1 — Relational Lexer & Parse Arena**: Pure-Clef UTF-8 lexer and flat Struct-of-Arrays parse arena, differentially verified token-for-token and line-table-for-line-table against `Clef.Arena`.
3. **Stage 2 — PHG Core & Farscape Emitter**: Pure-Clef 2-pass CSR adjacency index, scoped publication island delta diff, `FPHGIDX1` 64-byte header + 8-byte aligned SoA binary encoder (bit-for-bit compatible with zero-copy `PhgBinary.openZeroCopy`), and `.farscape.toml` -> `.clef` emitter.
4. **Stage 3 — Self-Compiling Compiler & 3-Stage Fixed Point**:
   - **Stage 1 Binary (`clefc1`)**: Reference compiler compiles the pure-Clef compiler source to portable MLIR and lowers it to a native executable.
   - **Stage 2 Artifact (`mlir2`, `clefc2`)**: `clefc1` compiles the pure-Clef compiler source to `mlir2`, lowered to `clefc2`.
   - **Stage 3 Artifact (`mlir3`, `clefc3`)**: `clefc2` compiles the pure-Clef compiler source to `mlir3`, lowered to `clefc3`.
   - **Bootstrap Fixed-Point Criterion**: `SHA-256(mlir2) == SHA-256(mlir3)` and `SHA-256(clefc2) == SHA-256(clefc3)`, plus execution parity against the reference compiler on differential benchmark programs.
