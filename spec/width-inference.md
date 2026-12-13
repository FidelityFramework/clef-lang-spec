---
title: "Width Inference"
weight: 430
category: Semantics
status: normative
---

> **Normative specification for value-range analysis, minimal-width derivation, and representation selection in Clef compilation.**

## 1. Overview

Clef infers numeric representation from the value's range, traced through the program's dataflow. For an integer, this determines the required bit width. For a real, the range and target declarations determine the posit, IEEE float, or fixed-point representation ([Numeric Selection](numeric-selection.md)).

The compiler tracks explicit arithmetic loss and derives signedness from the range (§3). Where required facts remain unresolved at representation commitment, it emits a located diagnostic (§6).

> **Lineage.** F\*'s refinement-typed machine integers informed the separation between value ranges and representations. Clef infers ranges over the [Program Hypergraph](program-hypergraph.md), including the relationships established by branch guards. Clash's hardware-width inference provides a further precedent for sizing hardware from program constraints.

## 2. Value-Range Analysis

Width inference combines interval analysis with the constraints over the PHG dataflow. An established range is recorded as `[a, b]`:

- **Literals** are point intervals: `124` has range `[124, 124]`.
- **Arithmetic** propagates intervals: `x + y` has range `[a_x + a_y, b_x + b_y]`; products, shifts, and so on follow standard interval arithmetic.
- **Parameters** join the arguments supplied at their call sites. An application's result uses the body's ranges in that application's invocation context, as specified in §2.3; sharing a formal does not make successive applications a recurrence.
- **Comparisons seed ranges**: a value compared against a `threshold` is bounded by that threshold on the relevant branch, which in turn bounds any counter that must reach it.
- **Recurrences and counters** are bounded by their modulus or termination condition: a free-running counter `mod N` has range `[0, N-1]`.

For example, in a working FPGA design a wave-chase counter is free-running `mod (defaultPeriodMs * ticksPerMs * 2)` ≈ 10⁹, giving range `[0, ~10⁹]`.

### 2.1 Relational guards and immutable values

A branch guard establishes a relationship between values. For dimensionally compatible integer expressions, `count <= length - offset` establishes `offset + count <= length` on the true branch. Replacing that relationship with independent bounds for `offset` and `count` can lose the bound the program established. The implementation SHALL preserve such integer-affine guard constraints through aliases, operand reordering, and substitution through a pure Boolean helper. Integer-affine expressions here are sums of integer constants and integer-valued terms multiplied by constant integer coefficients. Further constraint fragments remain governed by the tiered verification discipline.

A carried constraint SHALL identify its originating guard and polarity, the value identities it relates, and the dependencies on mutable storage, if any. An interval consequence used for representation selection SHALL retain this derivation provenance on the PHG. Naming the sum before testing it and recomputing the same sum from unchanged operands on the guarded branch SHALL yield the same usable constraint. A strict integer guard `total < limit` entails `total <= limit - 1`. Each branch SHALL use the constraint corresponding to its comparison and polarity.

An immutable binding preserves the identity of its value. Rebinding another name or mutating storage reachable through a different value does not invalidate a fact about that immutable scalar. For an immutable reference to mutable storage, this stability applies to the reference value. Facts about the storage's contents require separate validity tracking. A write that can change a constraint's dependencies SHALL invalidate that constraint for later reads unless the analysis establishes its preservation. This applies to writes through aliases and calls whose effects can reach that storage.

### 2.2 Deferred demand and capture

A computation's dimensional type is established independently of when its result is demanded. Deferral SHALL preserve that type and its pending constraints. At a closure, lazy value, or sequence boundary, range facts over immutable captured values remain available: Clef's [flat closures](closure-representation.md#22-capture-semantics) capture immutable bindings by value. Mutable captures share storage by reference. A guard checked before construction establishes a fact about that storage at the check, while a later read requires the fact to remain valid. Storage-dependent constraints SHALL be established for the relevant demand or invocation, or remain unresolved. For an ordinary binding whose initializer reads mutable storage, the relevant demand is the binding's first demand ([Expressions](expressions.md#evaluating-definition-expressions)); the guard facts valid at that demand, not those valid where the definition is written, bound the binding. [Memoization](lazy-representation.md) preserves the result already computed. The assumptions used to compute it SHALL hold at the relevant reads.

These rules constrain the compiler's joint analysis and every target realization, including native flat environments and host closures on the JSIR pathway. Eager traversal of a compiler graph SHALL NOT be treated as evidence that a deferred source computation has executed. A lowering may change the representation of a capture, but SHALL preserve the capture mode, dimensional identity, and the validity conditions of any range fact it uses ([Conformance §6](conformance.md#6-the-preservation-obligation-through-lowering)).

### 2.3 Application-specific range transfer

For an application with complete, known callable alternatives and established argument correspondence, range analysis SHALL derive each target body's ranges in that application's invocation context (below). The result encloses every applicable alternative. A proof selecting one alternative MAY narrow that set; the presence of one known alternative SHALL NOT justify discarding an unknown one. Parameters already supplied by a partial application use the enclosure established for that origin, which may join several partial-application sites: `add 5` and `add 7`, subsequently applied to `1`, may each yield the enclosure `[6, 8]`.

The shared range of a formal parameter remains the join over its supplying call sites. That join describes the implementation's inputs; it SHALL NOT replace the supplied argument when deriving a particular application's result. For `twice f x = f (f x)` applied to `fun v -> v * 2` at inputs `3` and `100`, each application SHALL have a finite result enclosure containing its result (`12` and `400`, respectively); the input-`3` application's enclosure SHALL exclude `400`. The second application consumes the first application's result. Reuse of the same formal and implementation does not introduce a recursive invocation. Shared implementation nodes SHALL be sized from their shared enclosures across all supplying calls. An application-specific range MAY select that application's result representation; any narrowing at the call boundary SHALL cite the established range under §8.1.

The admitted domain SHALL include acyclic scalar data paths from the supplied formals to the result, including nested applications with complete known targets. Application-specific ranges SHALL be computed by the owning range analysis's fixed point over a finite set of explicit invocation contexts. The implementation SHALL state its finite context-selection and merging policy; that policy SHALL preserve the distinctions required by the acyclic examples in this section. Each non-root context SHALL identify its application, callable target, supplying caller context or contexts, and ordered formal/actual correspondences. Contextual intermediate ranges and these relations SHALL be retained as analysis facts and as support for the resulting ranges. Recursive invocation chains, intra-body cycles and merged contexts SHALL be solved under the same fixed-point convergence policy as the shared analysis. A merged context's enclosure SHALL cover every supplying invocation it represents; merging does not establish nontermination. Loops and mutable storage remain governed by their existing recurrence and storage analyses; context-specific transfer SHALL NOT replay a stored observation under a different invocation. At saturation, an enclosure that remains unobservable is governed by §6; the traced provenance SHALL include any merged context on which that enclosure depends.

Informative examples: the shared `twice` implementation covers both calls and their intermediates. Re-entrant `apply (fun y -> apply g y) 3` with `g y = y + 1` has result `4`; a body containing a `for` loop uses its established recurrence enclosure; recursive `fact 5` has result `120`. These latter three cases can retain an unresolved fixed-point obligation.

Context-specific transfer SHALL use the same arithmetic, guard and capture rules as the shared analysis. Context-specific transfer does not establish execution, demand, or a new observation of mutable storage. Captured values retain their formation or storage-validity evidence under §2.2. Genuine recursive invocation remains subject to fixed-point analysis; an incomplete callable family, missing input, or unresolved recurrence SHALL NOT be replaced with an invented finite range.

The resulting range remains a compiler-owned fact with its application, target, argument, body and capture dependencies. A transformation or source revision that changes those dependencies SHALL preserve their correspondence or re-establish the affected fact under [Conformance §6](conformance.md#6-the-preservation-obligation-through-lowering). This requirement does not require cloning source implementations or granting a downstream witness authority to reconstruct missing premises.

## 3. Width Derivation (Integers)

From a range \([a, b]\), the minimal integer width is derived directly:

\[\mathrm{width}([a, b]) = \begin{cases} \lceil \log_2(b + 1) \rceil & a \ge 0 \quad (\text{unsigned}) \\ 1 + \lceil \log_2(\max(|a|,\, b + 1)) \rceil & a < 0 \quad (\text{signed}) \end{cases}\]

The inferred width is the minimum required by the range. The following are inferred widths from a working FPGA design (Arty A7-100T):

| Value | Range | Inferred width |
|---|---|---|
| `Counter` | free-running modulo `800 000 000`, `[0, 799 999 999]` | 30 bits, unsigned |
| `StepTick` | reset by a comparison against a threshold of at most `390 625`, `[0, 390 624]` | 19 bits, unsigned |
| `Phase` | cycles modulo `1024`, `[0, 1023]` | 10 bits, unsigned |
| `PeriodMs` | the latched period, the join of four button values and the initial `4000`, `[500, 4000]` | 12 bits, unsigned |

On the FPGA, each `seq.compreg` register is sized to the inferred width, with corresponding changes to its carry chain. No width is declared by hand. A non-negative range spends no sign bit: signedness is a fact of the range (§1), and the zero-extension or sign-extension an operand needs when it meets a wider operand follows from that fact, never from a type name. An implementation that adds a sign bit to every range, or extends by a fixed rule, does not conform to this section.

### 3.1 Compositional Product Bit-Packing (`LayoutKind.BitPacked`)

Standalone scalar integers use the unbiased width rule in §3 above. When a record is declared with the `struct(layout = BitPacked)` type trait ([Special Attributes and Types](special-attributes-and-types.md#memory-and-layout-traits)), width inference lifts compositionally to the product using **biased cardinality width** over declaration-local finite enclosures \([a_i, b_i]\) (`bool`, bounded domain structs with `invariant`, nested `BitPacked` structs, and the record's own declared `invariant` — never global call-site ranges; enumerations are open via `enum<E>` unless explicitly constrained by an `invariant`):

\[w_i = \begin{cases} 0 & a_i = b_i \\ \lceil \log_2(b_i - a_i + 1) \rceil & a_i < b_i \end{cases}, \qquad W = \sum_i w_i\]

Each field value \(f_i \in [a_i, b_i]\) is stored as the unsigned offset \(u_i = f_i - a_i \in [0, b_i - a_i]\), packed MSB-first in declaration order with upper padding bits \([W, C - 1]\) canonically zero. On FPGA (CIRCT) the carrier width is exact \(C = W\); on CPU/MCU/WASM/GPU/AIE/JSIR the carrier width is the smallest legal power-of-two byte width \(C \in \{8, 16, 32, 64\}\) covering \(W \le \mathrm{Register}\) (else `CCS8532`), and any field lacking a declaration-local finite enclosure fails closed with `CCS8531`. Because biased unsigned encoding preserves strict ordering (\(x < y \iff (x - a_i) <_u (y - a_i)\)), structural equality and declaration-order lexicographic comparison lower to single carrier `eq` / `ult` operations.

## 4. Representation Selection (Reals)

For real-valued quantities, the analyzed range selects a *representation*, not merely a width. Following the dimensional-type model, representation selection is a deterministic compile-time function of the range and the target's available formats:

\[r^* = \operatorname*{arg\,min}_{r \,\in\, R(\text{target})} \; \max_{x \,\in\, [a, b]} \; \frac{|x - \mathrm{round}_r(x)|}{|x|}\]

The objective minimizes worst-case relative error over the range. IEEE-754 has approximately uniform relative precision over its normal range (≈ \(2^{-p}\)). Posits taper precision toward magnitude 1.0, and fixed-point uses a fixed scale. The choice is per target (e.g. IEEE-754 on CPU, posit on FPGA, fixed-point on a neuromorphic core) and is surfaced at design time. See [NTU Dimensional Architecture](ntu-dimensional-architecture.md) and [Units of Measure](units-of-measure.md); the dimensional range of a value is the primary input to this function.

The objective requires a coverage constraint excluding representations whose dynamic range does not cover `[a, b]`, and a floor on the error metric where the range approaches zero. The full, sound objective and both side-conditions are specified in [Numeric Selection §2](numeric-selection.md#2-the-selection-objective); the integer-width rules are specified here.

## 5. Width and Representation as a Coeffect

The compiler settles width and representation as **coeffects** on the PHG, together with the range and declaration provenance used in selection. Later lowering passes read the settled choice and realize it in target operations. Allocation and lifetime use the same coeffect discipline ([Incremental Computation §10](incremental-computation.md)), with their constraints resolved jointly with dimensions and target reachability.

For a static-basis rank-2 tensor ([Grade Discipline §9](grade-discipline.md#9-static-basis-tensor-symmetry-and-qf_bv-sparsity-packing-rfc-0013), [RFC 0013](../rfcs/rfc-0013-static-basis-symmetry-and-sparsity-packing.md)), width and representation are settled per packed slot: one coeffect for each of the $\lvert \beta / {\sim} \rvert$ slots, selected independently from that slot's analyzed range, never one common width imposed on a dense $k^2$ array. The two-part support and symmetry coeffect $(\beta, \sim)$ rides the PHG beside these widths and is not part of the type.

For signals and named tensors ([NTU Dimensional Architecture §7.4](ntu-dimensional-architecture.md#74-signal-and-named-tensor-axes-rfc-0014), [RFC 0014](../rfcs/rfc-0014-signal-and-named-tensor-axes.md)), Baker propagates the sample step range of `Signal<'A, 'Step, 'Val>`, its element value range, and each tensor element range into this analysis. The same ranges, together with the `QF_LIA` axis extents, supply the stencil and `View` index bounds proofs. Axis identity contributes no width.

Preservation concerns the property and its evidence across each lowering edge. The implementation may carry this correspondence in compiler metadata or a checked witness without introducing runtime type inspection. When a representation of the source type has served its structural purpose, releasing it SHALL preserve or re-check the obligations still required below that edge ([Conformance §6](conformance.md#6-the-preservation-obligation-through-lowering)).

## 6. Unobservable Ranges

An unresolved range is a pending inference obligation while the graph is being elaborated and the platform context is incomplete. An implementation MAY expose that obligation in the editing environment without rejecting an otherwise consistent partial program. A missing observation, an unreachable computation, an inconsistent constraint, and a known range with no covering representation are distinct states. An implementation SHALL NOT substitute one for another.

At the boundary that commits a reachable integer value to a concrete representation, the required range and platform facts SHALL be established. If the range remains unobservable, the compiler SHALL report a located error tracing the missing provenance. It SHALL NOT guess a width or fall back to a machine-word default. The facts may come from arithmetic and guards, a checked domain law, or a platform or boundary declaration. The obligation need not be discharged by an annotation on the first line of source. If a known range has no covering representation, the hard coverage error of [Conformance §5](conformance.md#5-the-diagnostic-obligation) prevents that selection from being committed. The real-valued unobservable cases are governed uniformly by [Numeric Selection §6](numeric-selection.md#6-the-unobservable-case).

## 7. Intended Loss Is Arithmetic

There is no explicit conversion in Clef, because there is nothing to convert between: a value is `int` or `float` at a dimension, its range is analysed, and its width or representation is selected from what the platform declares (§3, §4; [NTU Types](ntu-types.md)). No width-named type exists, no literal suffix names a width, and no operator changes a representation. Where a program intends to lose information it says so in arithmetic, and the result is a value with a known range like any other:

| Intent | Written as | Range |
|---|---|---|
| reduce a nonnegative integer modulo `2^n` | `x % 2^n` or `x &&& (2^n − 1)` | `[0, 2^n − 1]` |
| saturate to `[lo, hi]` | `clamp lo hi x` (`min hi (max lo x)`) | `[lo, hi]` |
| real to integer | `floor`, `ceiling`, `round`, `truncate` | the integer image of the range |
| integer to real | `float x` | `[a, b]`, exact where the selected real representation holds it |

Because the range of each of these is known, the width follows from it as it does everywhere, and no discipline is ever named at a site: the compiler never selects wrap or saturate, and never inserts a narrowing. A platform's declared boundary semantics for a representation (wrap on a two's-complement unit, saturate on a saturating block, exact on fabric: [Platform Bindings](platform-bindings.md)) are read only to realise `%` and `clamp` cheaply where the hardware does them natively, never to give a program its meaning.

Where a value meets a **boundary**, a representation a declaration fixed rather than the range (a wire-schema field, an MMIO register, a C ABI parameter, an endpoint contract, an exported entry point at the platform's word), the obligation is coverage: the analysed range is contained in the boundary's declared range, else CCS8012, a hard error, whose remedies are to bound the value or to change the declaration ([Numeric Selection §5](numeric-selection.md)). Overflow is therefore never undefined behaviour and never a runtime discipline: on analysed ranges it does not occur, and at a boundary it is a design-time finding.

### 7.1 Encoding, intermediate capacity, and modular arithmetic

Two's-complement encoding defines how signed integers are represented. An `n`-bit modular addition produces a result modulo `2^n`; interpreting that bit pattern as signed does not make it the exact integer sum. Defined wrapping behavior SHALL NOT be treated as evidence that ordinary arithmetic cannot overflow.

Capacity SHALL cover the intermediates of the selected realization, not only its final result. For operands each in `[0, 255]`, an exact sum requires `[0, 510]`, hence nine unsigned bits. A subsequent reduction modulo 256 has range `[0, 255]`; that final bound alone SHALL NOT justify evaluating an earlier exact sum in eight bits. A narrower modular realization MAY be used when its equivalence to the complete source expression is established, including signed-remainder semantics where relevant.

For parallel reductions, bounds SHALL cover all partial sums and merge intermediates allowed by the chosen decomposition. A small final sum after cancellation does not establish those bounds. The compiler SHALL separately establish operation preconditions, including division and shift definedness. These checks are part of ordinary compilation, independent of build mode; their discharge and diagnostic boundary follow [Numeric Selection §10.5.2](numeric-selection.md#1052-automatic-analysis-and-commitment).

Integer exactness supplies the carrier-level argument for fixed-point arithmetic, but does not establish scale alignment, rescaling fidelity, or floating-point error. Those additional obligations are specified in [Numeric Selection §10.5.1](numeric-selection.md#1051-obligations-by-arithmetic-family) and [Rounding §6.1](rounding.md#61-fixed-point-scale-and-error).

## 8. Target Lowering

| Target | Effect of width inference |
|---|---|
| FPGA (e.g. Arty A7-100T) | Registers / `seq.compreg` flip-flops sized to exact inferred width; shorter carry chains, less area. Posit or fixed-point selected per range. |
| CPU | Inferred width rounded up to the nearest native integer size for arithmetic; the analyzed range still drives representation choice and overflow checking. |
| NPU / GPU | Inferred width/representation informs tile/lane packing and accumulator selection. |
| JavaScript (JSIR pathway) | Inferred widths at or below 32 bits realize as host numbers with integer semantics; widths in (32, 53] realize exactly as binary64-backed host numbers; widths above 53 require the pathway's documented wide-integer realization. Reals realize as binary64. |

The JavaScript row rests on the host number model: IEEE-754 binary64, in which every integer of magnitude at most 2⁵³ is exact. Three consequences bind an implementation claiming the **JavaScript Substrate** profile ([Conformance §7](conformance.md)). First, the wide-integer realization for widths above 53 bits (host `BigInt`, or a paired-word emulation) is implementation-defined and SHALL be documented ([Behavior Classification §2](behavior-classification.md)). Second, the no-narrowing clause of requirement 2 binds against that documented realization: a range that exceeds the exact envelope of the chosen realization SHALL be diagnosed under the coverage discipline of [Numeric Selection §2.1](numeric-selection.md), never silently realized in binary64. Third, the source arithmetic of §7, including deliberate modular operations, SHALL be preserved observably; host bitwise coercions SHALL NOT introduce unintended wrapping.

In the reference Clef JSIR backend (`--target jsir`), signed 64-bit `int` values use a **normalized SMI / `BigInt` carrier** maintaining the exact invariant `typeof v === "bigint" ⇔ |v| > 2⁵³ − 1`: values within the IEEE-754 safe-integer envelope `[-2⁵³ + 1, 2⁵³ − 1]` remain unboxed JavaScript `Number`s (preserving native array indexing, `===`/`<` comparisons, and zero-allocation fast paths), while integer literals with `|n| > 2⁵³ − 1` and arithmetic, bitwise, shift, or unary operations (`+`, `-`, `*`, `/`, `%`, `&&&`, `|||`, `^^^`, `<<<`, `>>>`, `~~~`, unary `-`) that cross 32-bit bitwise or 53-bit exact mantissa boundaries execute via `BigInt.asIntN(64, ...)` and re-normalize back to `Number` whenever the 64-bit result fits inside `[-2⁵³ + 1, 2⁵³ − 1]`. Floating-point (`float`), `string`, and foreign JavaScript values remain on native JS operations.

### 8.2 Declaration-Local `LayoutKind.BitPacked` Carriers

For a `type R : struct(layout = BitPacked)` record `R`, each field's finite bounds `[a_i, b_i]` SHALL be derived strictly from `decl(R)` alone (`bool`, single-field invariant `struct`, nested `BitPacked`, and `R`'s own `invariant` — enumerations are open via `enum<E>` unless bounded by an `invariant` — never global call-site ranges; unbounded fields fail closed with `CCS8531`). Each field is stored MSB-first as biased unsigned `u_i = f_i - a_i` in `w_i = ceil(log2(b_i - a_i + 1))` bits (`0` bits for singletons) with canonical zero upper padding `[W, C - 1]`, yielding 1-op `eq` / `ult` equality and lexicographic ordering. Target carriers settle to:
- **FPGA (CIRCT):** exact `i<W>` wires (`comb.extract` / `comb.concat`, `seq.firmem<N x W>`).
- **CPU / MCU / WASM / GPU / AIE:** `C = nextPow2Byte(W) ∈ {8, 16, 32, 64}` (`{32, 64}` on WGSL), requiring `W <= platform.Register` (else `CCS8532`). Whole-carrier `Atomic<T>` is admitted when `W <= platform.Register` on CAS-capable targets.
- **JavaScript (JSIR):** `W <= 31` realizes as unboxed SMI + `Uint8/16/32Array` (zero `>>> 0`); `W = 32` uses `Uint32Array` + `>>> 0` on pack/update; `32 < W <= 64` uses `BigUint64Array` + `BigInt` bitwise operations (never applying 32-bit JS bitwise operators to `(32, 53]` numbers).

Width inference is the *spatial* dimension of hardware lowering. It is necessary but not sufficient: a design may meet its width budget yet still violate timing through combinational depth, which a companion *pipeline* (temporal) inference addresses. The two are distinct analyses; this chapter specifies only the spatial one.

### 8.1 Preserving established arithmetic

Lowering SHALL retain or re-establish the correspondence between analyzed values and the emitted operations. A machine or IR operation that wraps MAY realize exact integer arithmetic only when coverage establishes that wrapping cannot occur, or when equivalence to deliberately modular source arithmetic is established. Any no-overflow assertion, narrowing, signedness change, or operation-specific optimization precondition SHALL have applicable justification. An optimization flag SHALL NOT serve as that justification.

For example, LLVM `nsw` and `nuw` are assertions whose violation produces poison, whereas its overflow-reporting intrinsics produce an explicit status result. Neither mechanism generates a proof. A lowering SHALL use each only in accordance with the established operation and failure contract. See the [LLVM integer addition semantics](https://llvm.org/docs/LangRef.html#add-instruction) and [overflow intrinsics](https://llvm.org/docs/LangRef.html#arithmetic-with-overflow-intrinsics).

## 9. Relationship to Other Features

- **Dimensional Type System**: the dimensional range of a value is the principal input to representation selection (§4); width inference is the value-level realization of the dimensional discipline.
- **[Native Type Universe](native-type-universe.md)**: inferred widths and representations are NTU representation choices carried through lowering.
- **Intended loss and boundaries**: range analysis of arithmetic and declared boundaries (§7) specifies representation changes.

## 10. Normative Requirements

1. **Range-driven width**: Integer representation width SHALL be derived from the value's analyzed range, not from a target type name.
2. **Exact width**: An integer value SHALL be representable in the minimal width its range admits; lowering MAY widen to a native size for arithmetic but SHALL NOT narrow below the range.
3. **Representation selection**: For real-valued quantities, representation (IEEE-754 / posit / fixed-point) SHALL be selected per target as a function of the analyzed and dimensional range.
4. **Coeffect carriage**: The inferred width/representation SHALL be recorded as a coeffect on the PHG and preserved through lowering without recomputation.
5. **No silent default**: An integer range still unobservable at representation commitment SHALL be reported as an error tracing missing provenance (§6); the compiler SHALL NOT assume a default width.
6. **No conversion, no width-named type**: There SHALL be no width-named numeric type, no width-bearing literal suffix and no conversion between representations; an intended loss SHALL be written as arithmetic (§7) whose range is analysed like any other value's.
7. **No undefined overflow**: Arithmetic on analysed ranges SHALL NOT overflow, its result's representation being selected to cover its range; a value whose range a boundary's declared representation does not cover SHALL be diagnosed (CCS8012, a hard error) and SHALL NOT be silently truncated, wrapped or saturated.
8. **JavaScript realization**: On the JSIR pathway, integer realization SHALL follow the JavaScript row of §8; the wide-integer mechanism SHALL be documented; a range exceeding the documented realization's exact envelope SHALL be diagnosed, not silently realized in binary64; the declared arithmetic boundary semantics SHALL be preserved observably.
9. **Guard validity**: Integer-affine range constraints SHALL preserve their value identities, guard polarity, and derivation provenance; facts depending on mutable storage SHALL be re-established or invalidated when those dependencies may change (§2.1).
10. **Demand boundaries**: Deferred computation SHALL preserve dimensional identity and pending obligations; immutable capture facts SHALL remain available, and a mutable capture SHALL NOT be treated as a frozen value (§2.2).
11. **Deferred inference**: An unresolved obligation during elaboration SHALL NOT be silently replaced by a bound or representation; a required unresolved fact SHALL be diagnosed before the concrete representation is committed (§6).
12. **Intermediate and lowering obligations**: Capacity and operation definedness SHALL hold for every permitted intermediate and decomposition (§7.1). Lowering SHALL justify its widths, signedness, narrowing, and no-overflow assertions (§8.1); defined machine wrapping SHALL NOT substitute for exact source arithmetic.
13. **Application-specific transfer**: Complete known applications SHALL derive range facts over explicit invocation contexts under §2.3, retaining their context and argument correspondence and preserving shared implementation enclosures, all callable alternatives and the evidence for captured or stored values.

## References

- Swamy, N., et al. *F\* — refinement-typed machine integers and verified low-level code.* https://www.fstar-lang.org
- Baaij, C., et al. *CλaSH: structural descriptions of synchronous hardware (Haskell→FPGA).*
- Gustafson, J. (2017). *Posit Arithmetic*; *Standard for Posit Arithmetic* (2022).
- Petricek, T., Orchard, D., & Mycroft, A. (2014). Coeffects: A Calculus of Context-Dependent Computation. *ICFP '14*.
