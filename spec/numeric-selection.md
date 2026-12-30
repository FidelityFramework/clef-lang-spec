---
title: "Numeric Selection"
weight: 440
category: Semantics
status: normative
---

## 1. Overview

The implementation shall select a representation for each real value
from the target's declared formats. The [dimension](units-of-measure.md)
determines the kind of quantity. The justified range and the target facts
determine the representation. The [Program Hypergraph](program-hypergraph.md)
carries this information as specified in [NTU Dimensional Architecture](ntu-dimensional-architecture.md).
[Width Inference](width-inference.md) specifies the corresponding integer rules.

Selection shall be deterministic at compile time. Among eligible formats
covering the range, the implementation shall minimize the worst-case
relative error as defined in §2. Section 10 specifies the subsequent
arithmetic construction requirements.

The range shall cover all evolution permitted by the computation's contract.
An expected distribution alone does not establish a bound. The implementation
shall diagnose an unresolved range at commitment (§6) or a failure of
coverage, including at a boundary with a prescribed representation (§5).
It shall not reselect a representation at run time. Explicit arithmetic
may constrain the result ([Width Inference §7](width-inference.md#7-intended-loss-is-arithmetic)).

## 2. The Selection Objective

For a real value with range `[a, b]` on target `T` offering representation set `R(T)`:

\[r^* = \operatorname*{arg\,min}_{r \,\in\, R_{\mathrm{cov}}(T,\, [a, b])} \; \max_{x \,\in\, [a, b]} \; \mathrm{err}_r(x)\]

Three properties define this objective:

- **Accuracy-only objective.** The score is worst-case error over the range. There is no cost, latency, or area term. Performance is handled by *filtering the candidate set* (§7), never by perturbing the score.
- **Deterministic and compile-time computable** once `[a, b]` is fixed.
- **Per-target.** Both `R(T)` and the winner vary by target; the range does not.

The error model for each representation family depends on the location of the range.

- **IEEE-754** distributes relative error approximately uniformly (≈ `2⁻ᵖ`) across its normal range.
- **Posits** have maximal precision near magnitude `1.0`. Precision decreases toward the regime extremes.
- **Fixed-point** fixes a scale, trading dynamic range for uniform absolute spacing.

The domain of the minimum is the set of feasible candidates `R_cov` (§2.1).
The error function `err_r(x)` includes the ULP floor defined in §2.2.

### 2.1 The feasibility (coverage) constraint

A non-covering representation can have a finite error score. For example, if `round_r(x)` saturates beyond the maximum representable magnitude, the relative error approaches `1.0` as the magnitude of `x` increases. The implementation shall filter the candidate set for coverage before evaluating the argmin.

\[R_{\mathrm{cov}}(T, [a, b]) = \{\, r \in R(T) \;:\; \mathrm{dynrange}(r) \supseteq [a, b] \,\}\]

If `R_cov = ∅` for a known range, the implementation shall report [`CLEF3064`](error-handling.md#diagnostic-code-table) under [Conformance §5](conformance.md#5-the-diagnostic-obligation) and shall not select a representation. The diagnostic identifies the range, the target's offered representations, and the boundary declaration where applicable. Remedies are to establish a tighter valid range, express intended loss in arithmetic, or change the platform or boundary declaration. Warning policy cannot authorize a non-covering representation. The boundary check (§5) applies the same coverage check to a singleton `R`; no source seal or conversion is introduced. The coverage constraint is part of the objective, not a post-hoc warning.

A range or platform context that is still unresolved during elaboration is a pending obligation, not an empty coverage set. Selection waits for its required facts, with the diagnostic boundary specified in [Width Inference §6](width-inference.md#6-unobservable-ranges). Once a concrete range and offered set establish that coverage is impossible, deferred inference does not permit a fallback.

### 2.2 The zero-crossing error metric

The relative-error term `|x − round_r(x)| / |x|` is undefined at `x = 0`. A signed dimensioned range such as `[−80, +40] mV` includes zero. Near zero, the spacing of IEEE subnormals sets the precision floor.

The selection metric combines absolute and relative error using a ULP floor.

\[\mathrm{err}_r(x) = \frac{|x - \mathrm{round}_r(x)|}{\max(|x|,\, \mathrm{ulp}_{\min}(r))}\]

where `ulp_min(r)` is the magnitude of `r`'s smallest representable positive normal (IEEE) or smallest representable magnitude in the regime covering the range (posit / fixed-point). Equivalently, set `δ = ulp_min(r)` and evaluate relative error for `|x| > δ` and absolute error divided by `δ` for `|x| ≤ δ`. The score is the maximum over both parts of the range, omitting any empty part.

Posit precision peaks around magnitude `1.0` and tapers symmetrically toward the regime extremes at very large and very small magnitudes. Selection diagnostics SHALL model this continuous taper directly and SHALL attribute near-zero accumulation exactness to the quire (§8, §10.2).

For posit32 with `es = 2`, the implementation shall compute the precision
taper at the actual range endpoints. It shall not substitute fixed error
values for those endpoints.

<a id="3-the-tiered-authority-model"></a>

## 3. Range Evidence and Boundary Constraints

The selector consumes a justified range and the target's available or required representations. Evidence about a value and constraints on its representation have different roles in the PHG's joint constraints:

| Source | Contribution | Condition for use |
|---|---|---|
| Dataflow, literals, and guards | A sound enclosure of the value | The analysis follows the value and the applicable control-flow path |
| A checked domain or library law | A derived enclosure or relation | The law's justification is accepted and its premises hold at this use |
| An input contract | A bound on admitted inputs | The boundary establishes it, or records it as an explicit assumption under its contract |
| A platform or boundary declaration | Available or required representations and their capacities | The value shall satisfy coverage and any transfer obligations |

These sources do not form an authority ranking. Their provenance records why a fact applies; it does not let one source override another. They are also distinct from the verification tiers in [Terms and Definitions](terms-and-definitions.md): a proof's tier depends on the obligation and its admitted proof method, not on whether a library or a compiler analysis supplied it.

### 3.1 Dataflow evidence

The compiler propagates ranges through the PHG together with dimensional information. Real quantities require the real/dimensional interval domain of §9. A bounded expression can yield a range directly; division requires suitable bounds on its denominator. For gravitation, dimensional inference alone cannot establish `r ≥ r_min > 0`. A bounded force range depends on establishing that premise from applicable input evidence, a guard or another justified fact.

Profiling observations can inform analysis and suggestions, but observed extrema alone do not establish bounds on every admitted execution. Any use as a hard range requires a justified contract, validation, or other evidence establishing that bound for the executions to which it applies.

### 3.2 Domain and library laws

A domain library supplies laws and their premises, from which a range can be derived. For example, a membrane-potential model may establish `[−80, +40] mV` under stated conditions. Importing the library does not establish those conditions for an arbitrary value. The compiler checks the law's applicability and carries its justification with the derived range before running the selector against the target's formats. Quoted range laws satisfy §4.

### 3.3 Input contracts and boundary declarations

A wire-schema field, MMIO register, ABI binding descriptor, or platform entry point can fix the representation required at a boundary. The compiler then checks coverage against that singleton candidate set (§5). **The destination's capacity is a constraint to satisfy, not evidence that the value fits.** An unresolved value range cannot be replaced by that capacity.

A contract about input values is a separate fact. The implementation shall establish its bounds at entry or retain them as explicit assumptions on which the downstream result depends. A decoding operation may itself establish a bound through its checked semantics; merely naming the destination representation does not. Boundary representation vocabulary does not introduce width-named source types or seals ([NTU Types](ntu-types.md); [Width Inference §7](width-inference.md)).

### 3.4 Composing evidence and discharging constraints

Range evidence SHALL compose according to its logical meaning and scope:

1. Each fact retains its value identity, dimension and scale, applicable path or context, premises, and justification. Facts about different values or incompatible contexts SHALL NOT be combined as facts about one value. Facts depending on mutable state require revalidation after a relevant change; an immutable capture retains the identity of the captured value.
2. Sound enclosures established for the same value in the same context may refine one another by intersection. Bounds from alternative control-flow paths require a join that covers those alternatives, rather than an intersection. A library result participates only when its premises and parameter correspondence are established; a missing premise remains an obligation.
3. A conservative enclosure is not a list of reachable values. An inferred `[0, 100]` and an independently justified `[0, 10]` can refine to `[0, 10]`: the first analysis did not prove that `100` occurs. Noncontainment of the first enclosure in the second is therefore not, by itself, a counterexample or a contradictory fact.
4. Contradictory premises require a diagnostic unless the applicable path is established to be unreachable. An empty intersection SHALL NOT silently authorize representation commitment for a reachable value. The PHG shall justify each exclusion of an unreachable path. The implementation shall not discard a contradictory fact solely on the basis of its source.
5. Selection uses the resulting sound enclosure. A required representation fixes the candidate, while coverage and transfer fidelity remain obligations. If the available evidence cannot establish them, the compiler may seek refinement or retain a pending obligation during elaboration. At commitment it SHALL diagnose an unresolved obligation or a known coverage failure, as applicable (§2.1, §5, §6); it SHALL NOT fabricate a bound or select an uncovered representation.

Each analysis and proof dispatch shall satisfy its own admitted-domain and termination requirements. Measurement and rounding uncertainty allowances SHALL be reflected in sound bounds before consistency and coverage are checked; they SHALL NOT permit a value outside the committed representation's range ([Conformance §5](conformance.md#5-the-diagnostic-obligation)).

Imported numerical laws and results used by another reasoning discipline SHALL satisfy [Conformance §6.1](conformance.md#61-verification-evidence-and-composition). Their checked evidence is used as lemma justification, not as an extension of the foundational axiom basis. Automatic instantiation SHALL preserve the identities of the values, partitions, representations and execution contexts on which the numerical result depends.

## 4. Quoted Range Laws

A quoted range *law* carries an expression from which the compiler derives a range by evaluation over justified input bounds.

The native Clef quotation shall retain the law's numeric kinds, dimensional parameters, and value-level premises. PHG elaboration checks that structure and evaluates the admitted law over justified input ranges. The result includes a sound enclosure and its provenance, which remain available when a representation is selected.

A hosted library can transport a quotation through an unmeasured `Expr<float -> ... -> float>` plus companion metadata where its host requires that encoding. This is a transport convention. Before using the law, the implementation shall reconstruct and validate the dimensional correspondence from the supplied metadata. Missing or contradictory dimensions are diagnostics. The hosted encoding does not define the type of a native Clef quotation or permit erasure of its source-level measure identity.

**Bound evaluation and selection.** The selected representation is a member of the target's finite candidate set. That finite result does not establish decidability or cost bounds for every upstream obligation. The compiler retains the sound input enclosure, the selected format's declared properties, and the justification for coverage. Product and partial-sum adequacy for a quire require the numerical obligations of §10.2.1. Any regime classifier used to reduce the search shall preserve the covering candidates needed by the specified objective. A representation catalogue need not form a lattice under a single order.

The bound computation is subject to the following requirements.

- It shall be **total and terminating**. The quotation range-law is restricted to a **total, terminating, closed-form sub-language**, and its bound `[a, b]` is obtained by **directly evaluating the expression in the outward-rounded interval domain of §9.1 — an image computation, not a satisfiability query handed to a decision procedure.** Algebraic operations (`+`, `−`, `×`, reciprocal, `sqrt`) evaluate to image intervals by the standard outward-rounded rules (including the sign-crossing reciprocal split); the `r²`-in-denominator case (§3.1) is bounded here when the law's premise `r ≥ r_min > 0` is established at the use site, so `r²`'s interval excludes zero. Transcendentals (`exp`, `log`, `sin`) evaluate on **pre-split non-oscillatory segments** where each is monotone (for `sin`, split at the half-period extrema), so the image interval is read from the endpoint images. They are deliberately *not* admitted as a logical theory — the first-order theory of the reals with `sin` is undecidable, so the evaluator uses the monotone segments. The bound computation forms no logical formula at all; it is an image computation in the interval domain. Each downstream obligation dispatched as a formula shall identify its supported theory and encoding. Finite output categories alone do not establish that every source law translates to linear integer arithmetic or bitvectors.
- The **method** used to compute the bound (interval arithmetic, affine forms, or any other sound image method) is an implementation detail of one terminating evaluation. Its safety obligation is **sound enclosure**: the interval shall contain every result permitted by the stated premises. **Tightness** additionally bears on completeness and selection quality. An over-estimated bound remains sound, but an interval over-estimate where a variable recurs (e.g. `r` in `r·r`, the dependency problem) can push the bound across a regime boundary, change the selected representation or cause a spurious `R_cov = ∅` error where a tighter method would have found a covering element. Refining that bound can resolve the error; accepting an under-covering representation cannot. The bound computation shall preserve sound enclosure when refining a range.

## 5. Boundaries and Reverse Selection

A boundary declaration fixes a representation at a site (§3.3). The compiler checks its eligibility using the §2.1 coverage check on the singleton candidate set. Any transfer additionally satisfies the directional fidelity and error-bound requirements of §10.1:

- If the declared representation covers the value's range and satisfies the transfer requirements of §10.1, selection SHALL honor it. Coverage alone does not establish exact representability or authorize an implicit conversion. A covering-but-suboptimal declaration that satisfies those requirements compiles and SHALL be witnessed at design time with the representation the open argmin would have chosen (CCS8014, information).
- If it does *not* cover the range, that is the §2.1 hard coverage error, CLEF3064; the remedies are to bound the value in arithmetic (`%`, `clamp`, a guard) or to change the declaration. The compiler never inserts a conversion and never selects a wrap or saturate discipline ([Width Inference §7](width-inference.md)).

Concrete representation names (`Posit32`, `f64`, `int` at 32 bits) are the codomain of selection and the vocabulary of platform declarations, never types in the language (§8).

## 6. The Unobservable Case

Numeric selection distinguishes pending inference during elaboration from the boundary that commits a concrete representation ([Width Inference §6](width-inference.md#6-unobservable-ranges)). At representation commitment, **every reachable real value — both bare `float` and dimensioned `float<m>` — SHALL have a bounded, observable range enclosure**:

If a reachable real has no observable bounded range at representation commitment, the implementation shall report [`CLEF3067`](error-handling.md#diagnostic-code-table) at the affected site and identify the missing provenance. This requirement applies to bare `float` and dimensioned values such as `float<newtons>`. A dimension alone establishes no magnitude bound. The implementation shall not assume IEEE `f64` or any other representation to complete a missing range. Guards, contracts (`require`), literals and declared domain or platform boundaries can establish bounds.

### 6.1 Range provenance across bare and dimensioned seams

Ranges are composition-dependent, so provenance across bare and dimensioned bindings is tracked explicitly.

**EXAMPLE** The range of `y` depends on that of `x`.

```clef
let x : float = bareInput in
let y : float<newtons> = x * oneNewton
```

At representation commitment the implementation shall establish bounded range enclosures for both bindings. The following rules apply across all such bindings.

- **All reals carry interval analysis.** There is no second analysis to switch off; the same real interval domain (§9) runs on every real value, bare or dimensioned.
- **Provenance tracing:** When an unobservable bare value flows into a dimensioned context and remains unresolved at representation commitment, the diagnostic names both the site and the upstream unbounded bare source (e.g., "`y : float<newtons>` requires a bounded range; its range derives from `x` (bare `float`, unresolved at <site>); establish a bound on the input or an applicable domain or boundary declaration"). An editing environment may surface the pending obligation earlier without rejecting a consistent partial program ([Width Inference §6](width-inference.md#6-unobservable-ranges)).

There is one source real kind, `float` ([NTU Types §2.2](ntu-types.md#22-the-numeric-kinds)). `f32` and `f64` are representation choices, never additional source types, and neither is assumed as an unobservable-range fallback.

## 7. Performance as a Capability Gate

Performance never enters the *score*. It enters as a **capability-coeffect filter on the candidate set**, with a three-valued capability per format: *native*, *emulated*, or *unavailable*.

```
R(T)      = { r : capability(T, r) ≠ unavailable }            -- the target's offered formats
R_cov     = { r in R(T)  : dynrange(r) ⊇ [a, b] }             -- §2.1 feasibility
R_eff(T)  = R_cov filtered by the per-build emulation policy:
  native-only         → { r in R_cov : capability = native }
  allow-emulated      → R_cov                                 (default)
  allow-emulated-warn → R_cov, with a perf diagnostic if r* is emulated
r* = argmin (over r in R_eff)  max (over x in [a, b])  err_r(x)   -- §2.2 metric
```

The relationship to the bare objective is explicit: `R(T)` is the *offered* set (capability not *unavailable*); `R_cov` and the emulation policy are filters layered above it. The argmin score is untouched.

The score uses worst-case error and excludes any microarchitectural cost or delay term. Capability evidence determines membership in `R_eff`. When the selected policy requires a diagnostic for an emulated selection, the compiler shall report it and retain the accuracy-optimal choice. Lack of required quire support gives a capability-coeffect failure (§8) and shall not result in lossy accumulation.

For b-posit arithmetic the capability is native where the target provides
the required operation in hardware. An emulated operation is ineligible
under `native-only`. Capability filtering does not alter the accuracy
objective.

Under `allow-emulated-warn`, emulation affects only the diagnostic. Section 10.4 specifies the comparison of implementations that preserve the selected representation and the required numerical contract.

## 8. Source Kinds and Representations

The source kind and its selected representation have distinct roles:

1. **Source kind: `float<dim>`.** A range is a coeffect on the node; no posit width appears in the source type. A boundary declaration uses the platform vocabulary (§5), never a source `Posit32` type or seal ([NTU Types §2.2](ntu-types.md#22-the-numeric-kinds)).
2. **Lowering codomain on fixed-ISA targets (CPU / SIMD / RISC-V).** Selection chooses among the offered concrete representations: `Posit8`, `Posit16`, `Posit32`, `Posit64`, IEEE and fixed-point. A concrete posit format fixes its layout, dispatch, hardware mapping and quire pairing; a `Quire32.fma` takes `Posit32` operands. Concrete representation names belong to the codomain of selection.

A precision-floor finding concerns accuracy; failure to cover the value's dynamic range is the hard coverage error of §2.1. The two findings SHALL NOT be conflated.

**Signals and named tensors.** The element of a `Signal` or `Tensor` is a source kind `int<'U>` or `float<'U>` ([NTU Dimensional Architecture §7.4](ntu-dimensional-architecture.md#74-signal-and-named-tensor-axes-rfc-0014)), and its representation is a Baker coeffect selected by this chapter from the propagated range. Hardware-axis pins (`SimdLane`, `WarpLane`, `NpuTile`, `FpgaPipelineStage`) in `.fidproj` target sections or BAREWire descriptors constrain layout only. They SHALL NOT enter the selection score; a pin unrealizable under the selected representation and platform capability is `CCS8565`.

## 9. Carriage and the Real Interval Domain

Numeric selection uses the same Program Hypergraph coeffect frame that width inference uses for integers:

1. **PHG coeffect computed pre-emission.** Interval analysis runs once per graph before transfer; the result is carried as a coeffect. Numeric selection adds a peer `RepresentationSelection` coeffect beside the width-inference coeffect, computed in the same coeffect pass: range propagation runs in Elaboration wherever no platform fact is needed and is closed, together with selection, at Saturation against the platform description of the section ([NTU Dimensional Architecture §4.3](ntu-dimensional-architecture.md)).
2. **Abstract sentinel at type lowering.** Reals lower to an abstract real/float sentinel.
3. **Single resolver.** `selectRepresentation` resolves the sentinel to `posit<n, es, bias>`, IEEE `f32`/`f64` or fixed-point.
4. **Unobservability.** At representation commitment an unobservable range is an error for both bare and dimensioned reals (§6).
5. **Check-time diagnostics.** Numeric selection uses the diagnostic fields specified in §11.
6. **Platform capability facts.** The platform declares support for native posit hardware, extended posit instructions and quires (§7). The **boundary semantics** of each offered representation specify what an operation does when its result leaves the representation's dynamic range (wrap on a two's-complement integer unit, saturation on a posit unit or a saturating DSP block, exact on fabric where the width is the range's). The range coeffect checks whether the operation's interval image fits the declared boundary. A possible crossing is the hard coverage error of §2.1, resolved by a tighter established bound, a covering boundary declaration, or arithmetic that explicitly expresses the intended loss. Hardware wrap or saturation behavior is used only to realize the program's declared arithmetic semantics; it never supplies an implicit conversion or licenses a non-covering representation.

### 9.1 Real Interval Analysis

The integer interval domain is the five-case lattice of `ValueRange` (empty, bounded, a half-line above or below, unbounded) with exact transfer functions that saturate an endpoint to its infinity, and a width derived from the range by [Width Inference §3](width-inference.md) on read. A real/dimensional interval domain reuses the PHG **traversal skeleton, the coeffect-carriage discipline, the sentinel/resolver pattern, and the diagnostic plumbing** — but it does **not** reuse the transfer functions, which operate over a continuous interval domain. It requires:

- **Outward-rounded floating-point interval arithmetic** (sound interval endpoints round outward to remain a superset).
- **Reciprocal/division with sign-crossing**: `1/[lo, hi]` where the interval contains zero splits into two unbounded pieces — the `r²`-in-denominator case requires an established positive lower bound to avoid an unbounded result (§3.1). This is one instance of the general rule that a nonlinear interval operation is a sign-case analysis (interval multiplication is the bounded case; see [Rounding §4.3](rounding.md)); reciprocal is the case whose pieces are unbounded.
- **Elementary functions** (`sqrt`, `log`, `exp`, `sin`) with the interval rules of §4.
- **A terminating widening over a continuous lattice** — the integer monotone-widening fixpoint does not transfer; real interval widening needs an explicit **widening-with-thresholds** operator (`∇`) to guarantee termination. The thresholds SHALL be the dynamic-range boundaries `±dynrange(r)` of the target's concrete format set: when an interval loop variable expands past a threshold, the widening snaps it to that format boundary, so the analysis terminates in a number of steps bounded by the (finite) count of format boundaries rather than ascending a continuous chain. For integers the thresholds are the declared representations' range boundaries of the sign-selected family, then the program's settled constants, then the infinity; for reals they are the dynamic-range boundaries `±dynrange(r)` of the target's concrete format set.

The shared traversal supplies graph traversal and carriage; each abstract domain supplies its own transfer functions.

<a id="92-the-third-reading-of-one-phg-traversal"></a>

### 9.2 Shared PHG traversal

Width inference determines bits per value. Pipeline and combinational-depth inference determine the number of chained operations per register boundary. Numeric selection consumes the dimensional range to select a representation. These analyses share graph traversal and coeffect carriage. Each uses its own transfer functions (§9.1).

<a id="10-the-preservation-chain-and-the-quire-pass"></a>

## 10. The Preservation Chain and Arithmetic Construction

### 10.1 Preservation chain

Representation selection occupies the second arrow of the lowering preservation chain:

```
Dimension --(range)--> Representation --(width)--> Footprint --(escape)--> Allocation
   DTS      range evidence   selection coeffect      quire pass        escape analysis
                              (argmin / boundary)
```

Each step consumes the preceding inference's output; the chain is verified during elaboration and surfaced at design time. These coeffects settle in the PHG when their required source and platform facts are available ([NTU Dimensional Architecture §4.3](ntu-dimensional-architecture.md#43-dimension-resolution-flow)). Deferral preserves pending obligations; it does not delegate semantic decisions to a witness that lacks their premises. The representation choice is recorded as **codata on the PHG beside the dimension, the grade, and the escape class** — a lowering pass that does not touch representation leaves the annotation as it found it. Certified proof-transformer passes preserve it by construction; uncertified passes receive a per-edge re-check ([Conformance §6](conformance.md#6-the-preservation-obligation-through-lowering)).

**Cast fidelity.** A `posit32 → f64` widening is labeled **cast fidelity 1.0 (one-way widen)**: posit32's significand near `1.0` fits within f64's mantissa, so the widening is lossless. The round-trip `f64 → posit32 → f64` is **< 1.0**. The fidelity label applies to the one-way widening cast only and SHALL NOT be read as implying a posit32 value is f64-accurate.

**Cross-target transfer fidelity.** A transfer edge that changes representation SHALL record whether every admitted source value is exactly representable at the destination. A fidelity annotation of **1.0** requires coverage and exact representability, including the precision needed across the admitted range. Dynamic-range coverage alone is insufficient. A lossy transfer SHALL carry a justified error bound and satisfy the declared boundary contract. The annotation is directional and derived from the source and destination specifications.

<a id="102-the-quire-pass"></a>

### 10.2 The quire and exact-superaccumulator pass

The quire pass is a CCS/Baker nanopass, **downstream of numeric selection**
(it depends on the selected posit or fixed-point representation) and **before
settled publication to Alex**. Its recipe identifies eligible accumulation,
settles the accumulator's size, storage, and arithmetic obligations, and
retains their joint participants, premises, and rewrite correspondence in the
PHG. Alex passively witnesses the admitted construction; Composer's backend
owns target-specific lowering. This is one instance of arithmetic construction
under §10.3.

- **Recognition.** An active pattern over PHG nodes identifies `fma`/`fold`/`reduce`-of-products over a selected posit or fixed-point representation as candidates. Recognition alone SHALL NOT authorize fusion. A sequential fold whose contract specifies rounded multiplication and addition at each step SHALL retain those semantics unless equivalence is established for the admitted inputs. A contract permitting exact products and accumulation with one final rounding MAY be realized by a posit quire or fixed-point exact superaccumulator once its obligations are established (§10.3).
- **Sizing.** The accumulator width `Q` follows the selected representation and admitted term count:
  - A b-posit (arXiv:2603.01615) uses a fixed universal quire of 800 bits (25 32-bit integers) for any width `n > 12`, independent of `n`.
  - A full-gamut posit (Posit Standard 2022) uses `16n` bits (512 bits for `posit32`, 256 bits for `posit16`).
  - A fixed-point exact superaccumulator sizes its signed integer carrier from the exact product fractional width `f + g`, the maximum product integer width, and `⌈log₂ N⌉` guard bits for `N` admitted terms (or an established partial-sum bound), rounded up to the target's native limb granularity (for example, 192–256 bits / 24–32 bytes for `32.64` or `64.64` inner products on a 32-bit integer MCU).
- **Coeffect carriage.** The construction records *allocation* (100 B of state for a b-posit quire; 64 B for a full-gamut posit32 quire; 24–32 B for a 192–256-bit fixed-point superaccumulator, before alignment and implementation overhead), *lifetime*, *capability*, and *dimension*, together with the arithmetic contract and discharged obligations of §10.3. Storage residency and any private partial accumulators are properties of the selected realization. An accumulation of `newtons × meters` carries dimension `joules`; finalization SHALL preserve that dimension.
- **Scale hoisting and exact range propagation.** Where every product operand carries a uniform exact `Measure.convert` scale factor $r$, Baker SHALL hoist it out of the accumulation ($\sum (r \cdot a_i) \cdot b_i = r \cdot \sum a_i \cdot b_i$), applying one post-quire scaling step instead of per-element scaling ([Units of Measure](units-of-measure.md#conversion-fusion-and-quire-linearity-hoisting)). In general, an exact positive rational scale $r$ maps an operand range $[a, b]$ to $[r \cdot a, r \cdot b]$ before representation selection; the settled $r$ enters this analysis as a constant and requires no joint solver query.
- **Per-capability lowering at the fork.** A target realization SHALL establish the operation-specific requirements of §10.4. A common accumulator width does not establish common instruction semantics, resource availability, or cost. The following table illustrates possible placements under those requirements.

| Target | b-posit 800-bit quire residency | Local cost character |
|---|---|---|
| x86_64 (AVX-512) | two 512-bit `zmm` registers (1024 bits, 224 bits slack); 25 32-bit lanes | possible vectorized shift-add, subject to register pressure, carry propagation, and the declared memory-coherence contract |
| Xilinx FPGA | a fabric accumulator (fixed-point shift-add tree); many quires bank in parallel across the LUT budget | fabric implementation with latency and throughput established by synthesis for the selected target |
| RISC-V + extended posit | an architectural quire register | latency and throughput supplied by the declared extension |
| Target without a permitted realization | unavailable | capability failure when the operation requires exact accumulation |

**Static-basis tensors.** For a static-basis rank-2 tensor ([Grade Discipline §9](grade-discipline.md#9-static-basis-tensor-symmetry-and-qf_bv-sparsity-packing-rfc-0013)), selection and the quire pass operate on the $\lvert \beta / {\sim} \rvert$ packed slots: each slot receives its own representation from its own analyzed range and dimension, and each canonical $i \le j$ contraction of `Matrix.congruence` or `Matrix.gram` is one accumulation eligible for this pass. A `Symmetric` result is therefore accumulated once per equivalence class, never separately for $(i, j)$ and $(j, i)$.

Placement MAY use one local accumulator or private partial accumulators with a merge satisfying §10.3.2. The cost comparison SHALL account for the selected realization's operand transfers, partial-state transfers, final-result transfers, and required coordination (§10.4); accumulator width alone does not determine placement. For a full-gamut posit, state size scales with `16n`.

#### 10.2.1 The quire-adequacy invariant

The quire width `Q` is fixed by the selected format. The state size of each quire is independent of the number of products; the number of private quires depends on the realization. Capacity is finite, so exact accumulation requires bounds on the products and on every partial sum in every permitted evaluation order, partition, and merge tree.

**Quire adequacy.** The allocated accumulator SHALL match the selected format's field layout. Each product SHALL be exactly representable, and every reachable local partial sum and merge result SHALL remain within the finite quire range. The compiler SHALL establish these obligations for the complete set of decompositions the implementation permits before committing an exact-accumulation lowering.

An accumulation-length bound together with operand bounds can establish partial-sum coverage. A checked invariant can establish it without a fixed length bound, for example when every reachable partial sum stays in a bounded interval. The expression `k · bits-per-product ≤ Q` is not the capacity law for addition. Repeated positive products eventually exceed any fixed accumulator unless their number or accumulated magnitude is bounded.

A full-gamut posit quire has `16n` bits under the [Posit Standard (2022), §§3.1–3.4](https://posithub.org/docs/posit_standard-2.pdf); the b-posit design specifies an 800-bit quire for `n > 12` (arXiv:2603.01615); a fixed-point exact superaccumulator derives its width from the product scale and the admitted term-count or partial-sum bound (§10.2). Every fixed width has a finite capacity envelope. Missing partial-sum evidence MAY remain a pending obligation during elaboration, and SHALL produce a located diagnostic if unresolved when committing the accumulation. Rounding intermediate blocks alters the exactness contract and SHALL NOT be introduced as a silent fallback.

#### 10.2.2 Scope of exact accumulation

A quire preserves exact sums of products of its represented inputs while the adequacy conditions hold. This prevents rounding during accumulation, including cancellation between those products, until the final conversion. It does not undo errors already introduced into the inputs or guarantee exact algebraic identities throughout a larger computation. A dimensional or grade proof and a numerical error bound remain separate obligations.

### 10.3 Arithmetic construction contracts

An *arithmetic construction* realizes a source operation or computation region using a specified representation, intermediate state, primitive operations, and finalization. Representation selection alone SHALL NOT authorize a change to the operation's arithmetic semantics. A construction SHALL retain the committed input and output representations and satisfy the applicable source and boundary contracts.

Before committing a construction, the compiler SHALL establish:

1. **Operands and terms.** The admitted input values, their dimensions and representations, and the operation that forms each term. An exact sum of rounded products and an exact sum of exact products of represented operands are different contracts. Neither recovers information lost before those operands were represented.
2. **Accumulation and finalization.** The initial value, accumulator interpretation, permitted intermediate rounding, and final result representation and format-defined rounding rule. The required initial value SHALL contribute exactly once to the complete reduction. Finalization SHALL occur only at boundaries permitted by the contract.
3. **Decomposition.** The permitted term order, partitions, merge operations, and merge trees. A transformation SHALL preserve the required terms and their multiplicities. It SHALL preserve a specified sequential rounded fold or fixed reduction tree unless equivalence is established over the admitted inputs.
4. **Observable behavior.** The required treatment of signed zero, non-finite values, invalid values such as NaR, exceptional conditions, and any observable arithmetic status. An implementation MAY exclude a case only when the admitted input and intermediate-value contracts justify that exclusion.
5. **Evidence.** The premises, capacity and error bounds, operation identities, and preservation evidence on which the construction depends. Unresolved premises MAY remain pending during elaboration but SHALL be diagnosed before the construction is committed.

The source or library contract MAY permit an exact reduction, a particular rounded evaluation structure, or a stated error bound. Where a contract binds discrete rounding boundaries or a statistical distribution (such as a cryptographic Rényi-divergence sampling bound), the construction SHALL preserve that distribution contract; a smaller ULP error bound alone SHALL NOT establish equivalence to an operation with specified intermediate rounding.

#### 10.3.1 Compensated, reproducible, and exact accumulation

A construction using IEEE arithmetic MAY carry multiple components, compensation terms, bins, or an integer accumulator. Eligibility SHALL depend on the complete construction's established contract, including initialization, accumulation, merge, and finalization. The presence of a compensation term, an error-free primitive, or a wide accumulator SHALL NOT by itself establish an exact or order-independent reduction.

An error-bounded result, a result reproducible for a fixed decomposition, a result independent of all permitted decompositions, and a correctly rounded exact reduction are distinct properties. A claimed property SHALL state the inputs, arithmetic environment, decomposition scope, and result observables to which it applies. A guarantee for one target configuration SHALL NOT imply agreement across targets with different operand formation, rounding, or special-value semantics.

#### 10.3.2 Exact accumulation and merge

For finite terms, let `D(a)` denote the exact value represented by accumulator state `a`. An exact construction SHALL establish, for every reachable state and admitted term `t`:

- `D(initialize(v)) = v` for the specified initial value;
- `D(accumulate(a, t)) = D(a) + t`;
- `D(merge(a, b)) = D(a) + D(b)` for every permitted merge;
- `finalize(a)` produces the result prescribed by the contract from `D(a)`.

Capacity and primitive-operation obligations SHALL hold for every permitted intermediate state, including merge intermediates. A bound on the final sum alone is insufficient. A capacity proof for one evaluation order SHALL NOT authorize additional orders or partitions without establishing their capacity obligations.

The resulting associativity and commutativity concern the accumulator's denotation. Internal encodings need not be identical. A claim of bit-identical final results additionally requires deterministic finalization and preservation of all result observables specified by the contract (§10.3). Rounding private partial sums to the output representation before merging SHALL NOT be used to realize an exact reduction unless the compiler establishes that those intermediate conversions are exact for every admitted partial sum.

These arithmetic obligations do not establish race freedom, safe publication of partial states, lifetime safety, or liveness. The realization SHALL separately satisfy the applicable memory and concurrency contracts.

### 10.4 Target eligibility and realization cost

The target context supplied through the platform description SHALL provide the facts needed to validate each construction. A format's `native`, `emulated`, or `unavailable` classification (§7) SHALL NOT substitute for operation-specific evidence. Required facts include, where applicable:

- primitive input, intermediate, and output precision; rounding and subnormal behavior; overflow and exceptional behavior; and permitted contraction or reassociation;
- accumulator capacities, supported vector or matrix operations, and carry or normalization requirements;
- register, local-memory, and other storage requirements, including alignment and permitted placement;
- memory visibility, publication, synchronization, and transfer requirements at execution and transport boundaries.

Lowering SHALL preserve the construction's requirements through the emitted operations and their arithmetic modes. Unsupported requirements SHALL exclude that realization; they SHALL NOT authorize weaker arithmetic. An operation that requires a construction for which no permitted realization is available SHALL produce a capability diagnostic before commitment.

The implementation MAY compare execution cost among realizations that preserve the selected representation and required numerical contract. This comparison SHALL NOT alter the representation-selection objective of §2 and §7, admit a non-covering representation, or weaken the numerical contract.

Cost analysis SHALL evaluate the complete construction region (including operand widths, storage and register footprint, defensive rescaling or compensation code, data movement, coordination, and loop operations) as a whole. Changing the construction can change work, span, operand sizing, and storage requirements. Estimates, measured results, and established bounds SHALL be distinguished and associated with the target configuration to which they apply. No cost estimate SHALL serve as proof of arithmetic eligibility or numerical accuracy.

### 10.5 Capacity, error, and decomposition obligations

Representation coverage, numerical error, and reproducibility SHALL be established as separate properties. The selection score of §2 characterizes representation error over a range; it SHALL NOT be reported as an error bound for a computation composed of operations. A covering representation SHALL NOT, by itself, establish exactness, a sound enclosure, or permission to regroup the computation.

#### 10.5.1 Obligations by arithmetic family

1. **Integer arithmetic.** The compiler SHALL establish capacity for the operations and intermediates of each permitted realization, together with operation preconditions such as a nonzero divisor and valid shift counts. Two's-complement encoding or defined modular machine arithmetic SHALL NOT discharge a no-overflow obligation. Deliberate modular or clamped arithmetic SHALL retain its source meaning under [Width Inference §7](width-inference.md#7-intended-loss-is-arithmetic).
2. **Fixed-point arithmetic.** The construction SHALL record the integer carrier, scale, and dimension of each value and intermediate. For binary scales, `x = X · 2^(-f)` and `y = Y · 2^(-g)` have exact product `(X · Y) · 2^(-(f+g))`. Aligning scales, multiplying, dividing, or rescaling SHALL establish intermediate capacity and whether information is discarded. An exactness claim requires exact representability at each such step; otherwise the permitted rounding and its justified error contribution SHALL be recorded. Same-scale addition MAY use integer exactness, subject to coverage of every permitted partial sum and merge. It SHALL NOT establish exactness of a surrounding calculation containing lossy rescaling.
3. **Floating-point arithmetic.** Range coverage SHALL NOT substitute for an error analysis. A construction's claimed error bound SHALL account for its rounding points, intermediate precision, relevant dependencies and cancellation, and admitted underflow or exceptional behavior. Posit and IEEE rounded operations SHALL NOT be assumed associative. A fixed-tree result, an error-bounded result, and an order-independent result SHALL retain the distinct scopes of §10.3.1.
4. **Exact accumulation.** Exact integer, fixed-point, superaccumulator, and quire reductions SHALL establish term formation, capacity, merge, and finalization under §10.3.2. Exact accumulation of represented terms SHALL NOT be reported as elimination of input quantization, term-formation error, or numerical-method error.

An error claim SHALL identify its reference quantity, metric, admitted input domain, and assumptions. Error relative to exact operations on represented inputs is distinct from error relative to an ideal model or physical quantity. Input uncertainty, arithmetic error, and numerical-method error SHALL remain distinguishable when composing an application-level bound. Deterministic results SHALL NOT be reported as accurate solely because they repeat.

#### 10.5.2 Automatic analysis and commitment

Applicable numeric obligations SHALL be generated and checked as part of ordinary compilation, independently of optimization level or debug assertions. A developer SHALL NOT need an opt-in wrapper or per-operation annotation to activate these checks. Source and boundary contracts still determine the required arithmetic and admitted inputs; automatic analysis SHALL NOT invent missing premises or numerical goals.

The implementation MAY combine sound interval and relational analysis, scale and congruence facts, loop invariants, error propagation, and proof procedures for supported theories. Facts SHALL retain the provenance and validity conditions of §3.4. The analysis itself SHALL preserve sound bounds; overflow or inward rounding in the bound computation SHALL NOT invalidate the claimed enclosure. Automatic generation of an obligation SHALL NOT be reported as successful discharge.

Established, refuted, and unresolved obligations SHALL remain distinguishable. During elaboration an unresolved obligation MAY remain pending. Before commitment, an unresolved required obligation SHALL produce a located diagnostic identifying the property, missing evidence, and affected operation or boundary. An unsupported proof theory, resource limit, or conservative over-approximation SHALL NOT be reported as proof of safety or as a demonstrated failing execution. No default representation fallback is permitted to discharge an unresolved range, capacity, accuracy, or decomposition obligation (§6).

A runtime check MAY establish a fact on a successful path only where the source or boundary contract permits that check and defines its failure behavior. It SHALL NOT be substituted silently for a required static guarantee. Checks permitted by such a contract MAY be eliminated when their conditions are established; emitting fewer checks SHALL NOT weaken the obligation.

Arithmetic eligibility SHALL remain separate from memory ownership, publication, lifetime, and progress requirements (§10.3.2). Parallel realization requires both sets of obligations. Cost analysis MAY choose among eligible realizations (§10.4); it SHALL NOT waive either set.

## 11. Design-Time Surfacing and Accuracy Preservation

The compiler can display each candidate representation's worst-case error over the value's analyzed range before execution. The comparison is computed per target using the coverage constraint and error metric of §2.

Numeric selection emits check-time diagnostics during continuous Lattice elaboration. Each diagnostic gives the severity, source range, related nodes and reachability.

**EXAMPLE 1** A target comparison for a checked range. The posit error depends on the actual range endpoints (§2.2).

```mermaid
flowchart LR
    F["force: float&lt;newtons&gt;<br/>Dimensional range: [1e-11, 1e30]"]
    X86["x86_64: f64<br/>worst-case rel error: 1.11e-16<br/>[WideDynamic → IEEE]"]
    XIL["xilinx: posit&lt;32, es=2&gt;<br/>precision tapers away from 1.0<br/>[NearUnityTaper]"]
    F --> X86
    F --> XIL
```

**EXAMPLE 2** A boundary coverage diagnostic.

```
Error CLEF3064: the declared posit<32, es=2> does not cover
  the full range [1e-11, 1e72] of astronomicalDistance<meters>
  Change the boundary to an offered covering representation, such as IEEE f64,
  or establish a valid tighter range before this boundary.
```

A rescaling suggestion is valid only if the compiler establishes the transformed range and checks coverage again. Changing units to AU does not by itself make the illustrated range fit a posit. Numeric-selection diagnostics form a family (peers of the width-inference and FPGA codes) and SHALL include at least: **coverage-empty** (`R_cov = ∅`), **near-zero degeneracy** (a range straddling zero with no representation resolving it under the ULP floor), **bare-source-unbounded-at-the-dimensioning-seam** (§6.1), **inconsistent range evidence** and **unresolved range or coverage obligations** (§3.4), **suboptimal boundary representation** (§5), and **quire capability failure** (§10.2).

## 12. Relationship to Other Features

- **Width Inference** — numeric selection is the **real-valued counterpart**: width inference sizes integers from their value range; numeric selection chooses the representation of reals from their dimensional range, via the same coeffect frame. The unified objective is stated in both chapters; see [Width Inference §4](width-inference.md).
- **Dimensional Type System** — the dimensional range is the principal input; see [Units of Measure](units-of-measure.md) and [NTU Dimensional Architecture](ntu-dimensional-architecture.md). The dimension establishes the *kind*; the range establishes the *representation*.
- **Native Type Universe** — the source has one real kind, `float`; IEEE `f32` and `f64` are representation choices, and neither is assumed as an unobservable-range fallback (§6); see [NTU Types](ntu-types.md).
- **Incremental Computation** — its inferred, bounded, and explicit levels describe developer involvement. They do not rank the truth of range evidence or determine verification tiers; see [Incremental Computation §12](incremental-computation.md).
- **Parallel execution** — arithmetic construction specifies which decompositions preserve the numerical contract (§10.3). Memory safety, publication, lifetime, scheduling, and liveness obligations remain separate. Satisfying one group of obligations SHALL NOT discharge the other.

## 13. Normative Requirements

1. **Range-driven representation.** For a real-valued quantity, the representation (IEEE-754 / posit / fixed-point) SHALL be selected per target as a function of the analyzed and dimensional range, not from a target type name.
2. **Feasibility constraint.** Selection SHALL be over the coverage-filtered candidate set `R_cov`; if it is empty, the implementation SHALL emit a hard coverage error (CLEF3064) identifying the uncovered range and offered representations, and SHALL NOT select a non-covering representation.
3. **Zero-crossing soundness.** The error metric SHALL be the ULP-floored form of §2.2 (or its equivalent neighborhood-exclusion form); a range straddling zero SHALL NOT yield an undefined argmin.
4. **Accuracy-only objective.** The representation-selection score SHALL be worst-case error over the range and SHALL NOT include a cost, latency, or area term; performance SHALL be expressed only as a candidate-set filter (§7). Cost comparison of realizations SHALL preserve that representation choice and the required numerical contract (§10.4).
5. **Evidence composition.** Range facts SHALL retain their value identity, dimensional correspondence, context, premises, and justification. Applicable sound enclosures MAY refine jointly as specified in §3.4; provenance SHALL NOT grant override priority. A declared representation's capacity SHALL NOT substitute for evidence of the value's range. Inconsistent evidence and unresolved obligations SHALL be distinguished from established unreachability and diagnosed before commitment where applicable.
6. **Unobservable range, uniform across bare and dimensioned reals.** An unresolved range obligation MAY remain pending during elaboration. If any reachable real value — bare `float` or dimensioned `float<m>` — still has an unobservable or unbounded range enclosure at concrete representation commitment, the implementation SHALL emit a located error tracing the missing provenance and SHALL NOT silently default to IEEE `f64` or assume any representation ([Width Inference §6](width-inference.md#6-unobservable-ranges)).
7. **Range propagation.** Bare and dimensioned reals SHALL carry range propagation uniformly, and known bounded ranges SHALL be checked under §2.1 without waiving coverage.
8. **Dimensioning seam.** When an unresolved bare value flows into a dimensioned context, the range obligation SHALL attach to the dimensioning site. If still unresolved at representation commitment, its diagnostic SHALL identify that origin and the upstream bare source.
9. **Boundaries.** A declared boundary representation SHALL be honored when coverage and the transfer requirements of §10.1 are established; a covering-but-suboptimal declaration that satisfies those requirements SHALL compile and SHALL be witnessed at design time with the representation the open argmin would have selected (§5); a non-covering one SHALL be the hard coverage error of requirement 2, never a conversion.
10. **Coeffect carriage.** The selected representation SHALL be recorded as a coeffect (codata) on the PHG beside the dimension and preserved through lowering without recomputation.
11. **Capability gating.** A representation unavailable on the target SHALL NOT be selected; an accuracy-optimal but emulated choice under an emulation-permitting policy SHALL be selected and MAY be accompanied by a performance diagnostic; a required exact-accumulation capability that the target lacks SHALL be a capability failure, never a silent fallback to lossy accumulation.
12. **Quire and exact-superaccumulator adequacy.** An exact accumulation construction authorized under §10.3 SHALL use the required accumulator width for its representation: 800 bits for a b-posit of width `n > 12` (arXiv:2603.01615), `16n` bits for a full-gamut posit of width `n` (Posit Standard 2022), or the signed integer width covering exact product scale plus `⌈log₂ N⌉` term headroom (or an established partial-sum bound) for fixed-point superaccumulators (§10.2). The compiler SHALL establish exact per-product representation and coverage of every reachable local partial sum and merge result in every permitted decomposition before committing exact accumulation (§10.2.1). Missing or inconsistent capacity evidence SHALL be diagnosed, never replaced by an unlimited-capacity assumption.
13. **Arithmetic semantics.** A construction SHALL preserve the admitted operands, term formation, accumulation, finalization, and observable behavior required by its contract (§10.3). Recognition of a reduction pattern SHALL NOT authorize reassociation, fusion, or removal of intermediate rounding.
14. **Decomposition guarantees.** Claims of accuracy, reproducibility, and exactness SHALL identify their scope and required premises. Exact accumulation and merge SHALL satisfy §10.3.2 for all permitted decompositions; compensation or accumulator width alone SHALL NOT establish those properties.
15. **Target realization.** Operation-specific arithmetic, resource, memory, and transfer requirements SHALL be established before committing a realization (§10.4). Lowering SHALL preserve those requirements; an unsupported requirement SHALL NOT be replaced by weaker arithmetic or an unproved memory assumption.
16. **Separate numeric guarantees.** Capacity, arithmetic error, exactness, and reproducibility SHALL be justified independently under §10.5.1. Fixed-point scale changes and floating-point rounding SHALL retain their own obligations; integer width inference SHALL NOT be treated as sufficient verification of either family.
17. **Automatic obligation checking.** Applicable numeric obligations SHALL be generated and checked without opt-in wrappers and independently of build mode (§10.5.2). Unresolved required obligations SHALL be diagnosed before commitment; a runtime check, assumed bound, or changed arithmetic SHALL NOT silently replace a required proof.

## Informative References

- [*Decidable by Construction*](https://arxiv.org/abs/2603.25414), §§3.1, 5.2, 6.3 and 7.3, connects justified ranges to representation selection, distinguishes bound synthesis from arithmetic checking, and develops exact distributed accumulation with one final rounding. Its numerical and probability budgets remain separate from deterministic storage-coverage obligations.
- [Arithmetic Construction and Placement](/docs/internals/numerics/arithmetic-construction-and-placement/) describes the target requirements for each construction.
- [Posit arithmetic](/docs/design/types/posit-arithmetic/#the-quire-exact-accumulation) illustrates exact accumulation and final rounding.
- [Pondering Fearless Parallelism](/blog/pondering-fearless-parallelism/) discusses parallel execution.

## References

- Swamy, N., et al. *F\* — refinement-typed machine integers and verified low-level code.* https://www.fstar-lang.org
- Kennedy, A. (1996). *Programming Languages and Dimensions.* PhD thesis, University of Cambridge. (Units of measure; later realized in F#.)
- Syme, D. (2006). Leveraging .NET Meta-programming Components from F#. *ML Workshop '06.* (Quotations.)
- Syme, D., Neverov, G., & Margetson, J. (2007). Extensible Pattern Matching via a Lightweight Language Extension. *ICFP '07.* (Active patterns.)
- Gustafson, J. L. (2017). *Posit Arithmetic.* (Tapered-precision real representation.)
- *Standard for Posit Arithmetic* (2022). (Quire, `16n` accumulator width.)
- Jonnalagadda, A. A., Thotli, R., & Gustafson, J. L. (2026). *Closing the Gap Between Float and Posit Hardware Efficiency.* arXiv:2603.01615. (Bounded-regime b-posit; a 6-bit regime cap and five-way decode MUX shared across widths; fixed 800-bit quire; the source for this chapter's b-posit hardware figures and quire sizing.)
- Cousot, P., & Cousot, R. (1977). Abstract Interpretation: A Unified Lattice Model for Static Analysis of Programs by Construction or Approximation of Fixpoints. *POPL '77.* (Interval domains, widening.)
- Moore, R. E. (1966). *Interval Analysis.* Prentice-Hall. (Outward-rounded interval arithmetic.)
- Petricek, T., Orchard, D., & Mycroft, A. (2014). Coeffects: A Calculus of Context-Dependent Computation. *ICFP '14.*
- Baaij, C., et al. *CλaSH: structural descriptions of synchronous hardware (Haskell→FPGA).* (Sizing hardware to inferred representations.)
- IEEE Standard for Floating-Point Arithmetic, IEEE 754-2019.
