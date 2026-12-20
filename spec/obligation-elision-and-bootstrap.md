---
title: "Obligation Elision Soundness and Self-Hosting Bootstrap"
weight: 710
category: Compiler
status: normative
---

This chapter specifies when a solver result permits omission of a run-time
guard, how the compiler distinguishes obligations at the same site and how
a self-hosted toolchain establishes a bootstrap fixed point.

---

## 1. Non-Vacuous SMT Obligation Discharge, Front-End `sat` Trapping, and Guard Elision

The compiler emits SMT-LIB2 from `PhgObligationStore` for Tier-2 solvers
such as `cvc5`. The following rules govern admission in CCS and guard
elision in Alex (`SmtElisionGate`) and Composer (`ProofDispatch`).

1. **Eligible obligations.** Only the following obligation kinds are
   eligible for promotion to `DischargedBySmt` or front-end `sat` trapping.
   For either action, `PhgSmtEmitter` shall faithfully encode the negation
   of the safety condition.

   - `DivisorNonZero`
   - `ArrayIndexBounds`
   - `RangeBounds`
   - `BitwiseBounds`
   - `RealRangeBounds`

2. **Unmodeled obligations.** For a kind without a faithful encoding of the
   negated condition, the emitter shall emit `(assert true)` as its
   placeholder. It shall not emit `(assert false)`. Regardless of the
   solver result, the implementation shall not promote the obligation to
   `DischargedBySmt`, trigger a front-end `sat` trap or elide an explicit
   guard on that basis. The solver disposition remains `unknown`.
   The structural compile-time verifiers handle `MatchExhaustive` (`CCS8521`)
   and `RegionLifetime` (`CCS8101`, `CCS8102`).

3. **Solver verdict.** For an eligible obligation the query asserts
   `(assert (not Safety))` under the established path and domain premises.
   The implementation shall apply the corresponding disposition.

   - `unsat` establishes safety under the premises. Only in this case may
     the implementation promote the obligation to `DischargedBySolver`
     and elide the guard (`ActElideGuard`).
   - `sat` establishes a counterexample under the premises. The front end
     shall report a compile-time error immediately (`CCS8350`,
     `ActTrapFrontend`) and shall not pass the operation to backend lowering.
   - `unknown`, including a timeout or incomplete theory, leaves the
     obligation undischarged. For `check P then A else B` the implementation
     shall retain the explicit run-time branch (`ActRetainGuard`). For an
     unguarded partial operation requiring proof, including `/`, `%`, a
     shift, indexing, `Bits.ctz` or `Bits.popcount`, it shall refuse the
     operation at compile time (`CCS8483`). It shall not synthesize a
     run-time trap or an implicit guard in place of the proof.

**NOTE** [Reading an array bounds proof](/docs/internals/verification/proof-composition-and-tooling/#reading-an-array-bounds-proof) illustrates the distinction between a bound on a representation and a bound on an access.

---

## 2. Signed and Unsigned `RangeBounds` Encoding

The carrier determines the width and signedness of a `RangeBounds` check.
The encoding applies to `Int8` through `Int64`, `UInt8` through `UInt64` and
the `Sint*` and `Uint*` C ABI carriers at a [foreign boundary](ffi-boundary.md).

1. **`AuxBits`.** The implementation shall encode the width $w$ in bits
   `0..7` ($w < 256$) and the signedness in bit `8` (mask `0x100`). Bit `8`
   is set for a signed carrier and clear for an unsigned carrier. Decoding
   recovers both the encoded width and signedness.
2. **Carrier intervals.** For $w \ge 1$ the signed interval is
   $[-2^{w-1}, 2^{w-1}-1]$ and the unsigned interval is $[0, 2^w-1]$.
3. **Containment.** The implementation shall accept a value interval
   $[lo, hi]$ as fitting a carrier only if both bounds lie in that carrier's
   interval. It shall not infer that an interval fits a signed carrier
   solely from a check for the unsigned carrier of the same width, or
   conversely.

**EXAMPLE** The interval $[0, 200]$ fits `UInt8` and exceeds the upper bound
of `Int8`. The interval $[-100, 100]$ fits `Int8` and falls below the lower
bound of `UInt8`.

---

## 3. Per-Kind Site-Mask Disjointness

A [Program Hypergraph](program-hypergraph.md) `NodeId` may carry obligations
of distinct kinds.

1. **Site masks.** `SmtElisionResult` shall record each SMT discharge in a
   distinct site mask for the matching obligation kind (§1, item 1), queried
   through `isSiteKindSmtDischarged`. These masks include `DivisorSiteMask`,
   `ArrayBoundsSiteMask` and `RangeSiteMask`. Discharges of `BitwiseBounds`
   and `RealRangeBounds` are subject to the same independence rule. An
   unmodeled obligation leaves the masks unchanged.
2. **Independence.** Discharging an obligation of kind $k_1$ at site $s$
   shall not mark an obligation of kind $k_2 \ne k_1$ at $s$ as discharged.

**EXAMPLE** An array access and a range check share a `NodeId`. Discharging
the array bounds obligation records the site in `ArrayBoundsSiteMask` and
leaves its entry in `RangeSiteMask` unchanged.

---

## 4. Self-Hosting Bootstrap Architecture

The self-hosted toolchain compiles pure Clef source without exceptions,
`null` or raw pointer arithmetic. It uses Farscape bindings for POSIX and
other platform operations and lowers through portable MLIR.

1. **Stage 0 — Wire representation and configuration.** The pure Clef
   [BAREWire codec](barewire-representation.md) uses the persistent fault
   sentinel `Cursor.Fault = -1`, ULEB128, ZigZag and IEEE 754 bit casts
   through `Bits.*`. The TOML and JSON parsers are deterministic. The codec
   and parser results shall agree byte for byte with the reference implementation.
2. **Stage 1 — Relational lexer and parse arena.** The UTF-8 lexer and flat
   structure-of-arrays parse arena are written in Clef. The token stream
   and line table shall agree with `Clef.Arena` at every entry.
3. **Stage 2 — PHG core and Farscape emitter.** The compiler builds the
   compressed sparse row (CSR) adjacency index in two passes and computes
   deltas within each publication island. The `FPHGIDX1` binary encoder
   writes a 64-byte header followed by structure-of-arrays (SoA) data aligned
   to eight bytes. The encoding shall be bit-for-bit compatible with
   `PhgBinary.openZeroCopy`. The Farscape emitter translates `.farscape.toml`
   declarations into `.clef` source.
4. **Stage 3 — Self-compilation and fixed point.** The three compilations
   use the same pure Clef compiler source.

   - The reference compiler produces portable MLIR, which is lowered to
     the native executable `clefc1`.
   - `clefc1` produces `mlir2`, which is lowered to `clefc2`.
   - `clefc2` produces `mlir3`, which is lowered to `clefc3`.

   The two final compilations shall satisfy `SHA-256(mlir2) == SHA-256(mlir3)`
   and `SHA-256(clefc2) == SHA-256(clefc3)`. Execution on the differential
   benchmark programs shall agree with that of the reference compiler.
