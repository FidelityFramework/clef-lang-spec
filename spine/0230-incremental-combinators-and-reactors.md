---
key: spine-0230
title: Spine 230: Incremental prelude combinators and deterministic single-latency-domain reactors
track: rfc
status: draft
---

## Summary

A change set in `clef-lang-spec/spine/`, audited from upstream commits `b1b7850`, `3efc1ed`, and `12381c1` (`archive/spec/incremental-computation.md` §§2.1, 5.2, 6.2–6.3, 15, and 16).

**Decided 2026-12-16:** Option 1 — include both the concrete `Incremental.*` prelude (plus `[<IncrementalCutoff>]` retirement via `CCS0040`) AND Phase B Deterministic Single-Latency-Domain Reactors (`term.reactor`: compile-time SoA levelization with no pqueue/refcounts/global RTI, balanced `QF_LRA` fractional ports, `Option<'T>` port absence, per-tag scratch arena, `QF_LIA`-bounded microsteps, demand gating, native `Dsp.Signal`/`Tensor` zero-copy fan-out & federated offload, and proved-associative parallel joins with regenerated unified diagnostic code via `sync-diagnostics.fsx`). The project owner's words: `"1"`. The alternative considered was omitting Phase B reactors under Invariant 8. The other calls in this set are proposals in their wording.

Extends set 149 (`0149-cold-and-incremental.md`) with the concrete `Incremental` prelude surface and the Phase B **Deterministic Single-Latency-Domain Reactor** contract from `archive/spec/incremental-computation.md` §§2.1, 5.2, 6.2–6.3, 15, and 16 (commits `b1b7850`, `3efc1ed`, and `12381c1`):
- **Concrete `Incremental` prelude & retirement of `[<IncrementalCutoff>]`:**
  - Supplies `Incremental.var` (settable source), `Incremental.set` (update source), `Incremental.map` and `Incremental.zipWith` (1- and 2-input derivations under default structural equality cutoff), `Incremental.map1` and `Incremental.map2` (explicit typed cutoff function parameter), `Incremental.bind`, `Incremental.returnVal`, `Incremental.read`, `Incremental.stabilize`, `Incremental.observe`, and `Incremental.unobserve`.
  - Retires the legacy `[<IncrementalCutoff>]` attribute: applying it is rejected with `CCS0040` (`RemovedAttribute`, set 211); custom cutoffs use `map1`/`map2`/`withCutoff` or a `signature ... end` `cutoff` member.
- **Deterministic Single-Latency-Domain Reactors (`term.reactor`, Phase B):** A closed, applicative `Incremental<'T>` subgraph whose nodes and edges are fixed at compile time and confined to one latency domain (cross-domain composition uses ordinary actors, set 173; dynamic `bind` subgraphs remain ordinary `Incremental<'T>`):
  1. **Compile-time APG levelization:** Levelized by height into flat structure-of-arrays level tables iterated in ascending order — **no priority queue, no reference-counted tokens, and no global run-time infrastructure (RTI)**.
  2. **Balanced fractional ports, `Option` absence, per-tag scratch arena, bounded microsteps, and demand gating:** Ports written at level $L_k$ hold `ReadWrite` share $\pi = 1$, split into `ReadOnly` shares across downstream levels, and rejoin to $\pi = 1$ in `QF_LRA` (set 175, narrowing-only `AccessLattice` per set 145); absent ports are values of `Option<'T>`; intermediates live in a per-tag scratch arena reset at tag end; same-tag microsteps carry a compile-time `QF_LIA` finite bound with canonical deterministic tie-break; unobserved nodes do not execute.
  3. **RFC 0014 payloads & federated offload:** Reactor ports natively carry **`Dsp.Signal`** (per owner's set 178 module qualification — note upstream `archive/spec/incremental-computation.md` §15.3 wrote `Clef.Signal.Signal`, whereas set 178 decided `Dsp.Signal` and set 188 decided `Reactive.Signal`!) and **`Tensor<elem, [axes...]>`** with zero-copy `ReadOnly` fan-out (`CCS8566` on contiguity violation, set 178), plus federated offload reusing RFC 0014 hardware-axis pins (`CCS8565`) and BAREWire physical stride reconciliation (`CCS8567`).
  4. **Associative parallel joins (`CCS8379`):** Any parallel join merging branches at one level through a `combine` function must declare `combine` in a `signature ... end` with an inline associativity law discharged via `prove` and `Proof.equals` / `Proof.equalsPointwise`, and balanced $\pi = 1$ port rejoin in `QF_LRA`; omitting the proof or breaking share balance is rejected with `CCS8379` (`ReactorCombineNotAssociative`).

Clef includes **Phase B Deterministic Single-Latency-Domain Reactors (`term.reactor`)** in the core specification alongside the concrete `Incremental.*` prelude and `[<IncrementalCutoff>]` retirement, matching `archive/spec/incremental-computation.md` §§2.1 & 15–16.

```
Incremental prelude & Phase B Reactors (archive/spec/incremental-computation.md §§2.1, 5.2, 15, 16)
├─ Incremental.* prelude         var, set, map, zipWith (structural cutoff), map1, map2 (explicit cutoff),
│                                bind, returnVal, read, stabilize, observe, unobserve
├─ [<IncrementalCutoff>]         retired -> CCS0040 (set 211); replaced by typed cutoff param or signature cutoff
└─ Phase B Deterministic Single-Latency-Domain Reactors   included in core spec: compile-time SoA levelization (no pqueue/RC/RTI),
                                                          QF_LRA ports, per-tag arena, QF_LIA microsteps, Dsp.Signal/Tensor zero-copy
                                                          fan-out (CCS8565–8567), proved-associative joins (decided 2026-12-16)
```

Where each entry comes from: `archive/spec/incremental-computation.md` §§2.1, 5.2, 6.2–6.3, 15, and 16 (commits `b1b7850`, `3efc1ed`, `12381c1`); sets 145, 149, 162, 167, 173, 175, 178, 188, and 211.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Which concrete `Incremental` prelude operations does Clef supply? | `var`, `set`, `map`, `zipWith` (default structural equality cutoff), `map1`, `map2` (explicit cutoff function), `bind`, `returnVal`, `read`, `stabilize`, `observe`, and `unobserve` | `rule.incremental.prelude-supplied` |
| What happens if a program applies the legacy `[<IncrementalCutoff>]` attribute? | Refused with `CCS0040` (`RemovedAttribute`, set 211) | `rule.incremental.cutoff-attribute-retired` |
| How is a Phase B reactor lowered and scoped? | Compile-time levelized into flat SoA level tables with no priority queue, reference-counted tokens, or global RTI, confined to one latency domain | `term.reactor`, `rule.reactor.levelization-and-domain` |
| How do reactor ports, absence, scratch storage, microsteps, and demand gating work? | Balanced `QF_LRA` fractional port shares, `Option<'T>` for port absence, per-tag scratch arena reset at tag end, compile-time `QF_LIA`-bounded microsteps with canonical deterministic tie-break, and demand gating | `rule.reactor.ports-arena-and-microsteps` |
| How do `Dsp.Signal` and `Tensor` payloads fan out and offload inside a reactor? | Zero-copy `ReadOnly` stride-descriptor fan-out (`CCS8566` on contiguity violation), with federated offload reusing RFC 0014 hardware-axis pins (`CCS8565`) and BAREWire stride reconciliation (`CCS8567`) | `rule.reactor.signal-tensor-fanout-and-offload` |
| What must a parallel reactor join's `combine` function prove? | Declared in a `signature ... end` with a discharged associativity law via `prove` + `Proof.equals`/`Proof.equalsPointwise` and balanced `pi = 1` port rejoin in `QF_LRA`, else `CCS8379` | `rule.reactor.associative-join` |

**In a program.**

```clef
signature SumJoin =
    val combine : Tensor<float<V>, [Batch; ..'Rest]> -> Tensor<float<V>, [Batch; ..'Rest]> -> Tensor<float<V>, [Batch; ..'Rest]>
    prove assoc : forall a b c.
        combine a (combine b c) |> Proof.equalsPointwise (combine (combine a b) c)
end
```

| Written | Outcome |
|---|---|
| `Incremental.zipWith (+) a b` | accepted (default structural equality cutoff) |
| `Incremental.map1 epsEqual f x` | accepted (explicit cutoff predicate `epsEqual`) |
| `[<IncrementalCutoff>]` on a definition | refused (`CCS0040`, set 211) |
| Closed applicative `Dsp.Signal`/`Tensor` reactor in one latency domain | levelized to flat SoA tables, zero-copy `ReadOnly` fan-out, per-tag arena |
| Parallel reactor join whose `combine` lacks a discharged `prove` associativity law | refused (`diag.CCS8379`: `ReactorCombineNotAssociative`) |
| Reactor offload with conflicting hardware-axis pin / stride mismatch | refused (`CCS8565` / `CCS8567`, set 178) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `Dsp.Signal` (decided in set 178) is the sampled axis-indexed payload type on reactor ports, cleanly distinct from `Reactive.Signal` (decided in set 188), which is a settable surface over `Incremental<'T>` | sets 178 and 188 |
| Dynamic `Incremental.bind` subgraphs remain governed by set 149's general `Incremental<'T>` rules rather than reactor levelization | `term.reactor` (closed applicative fragment only) |

**Three calls I made.**

1. **Enter both the concrete `Incremental.*` prelude (plus `[<IncrementalCutoff>]` retirement) and Phase B deterministic single-latency-domain reactors (`term.reactor`, `diag.CCS8379`).** Confirmed 2026-12-16. Reactors unify `Incremental<'T>` (set 149), fractional permissions (set 175), `Dsp.Signal`/`Tensor` (set 178), and `signature ... end` proofs (set 162) into a zero-overhead, zero-pqueue deterministic dataflow lowering without adding a new surface type.
2. **Use `Dsp.Signal` (owner's set 178 decision) rather than upstream's `Clef.Signal.Signal`** and record the naming divergence explicitly under *"Found in the chapters, not resolved."*
3. **Reuse existing diagnostics `diag.CCS0040` (set 211) and `diag.CCS8565`–`diag.CCS8567` (set 178)**, regenerating a permanent unified `CLEFxxxx` code for `diag.CCS8379` via `sync-diagnostics.fsx`.

**The alternative, not chosen.** Enter only the concrete `Incremental.*` prelude operations and `[<IncrementalCutoff>]` retirement (`CCS0040`), omitting Phase B deterministic reactors (`term.reactor`, `diag.CCS8379`) under Invariant 8.

**Left to later sets.**

- None.

**Found in the chapters, not resolved.**

- **`archive/spec/incremental-computation.md` §15.3 (line 687)** writes `Clef.Signal.Signal<t, 'Step, 'Val>` for the RFC 0014 sampled signal type, whereas set 178 (`0178-named-axes-and-signals.md`, decided 2026-12-14) qualified it as **`Dsp.Signal`** (and set 188 qualified reactive signals as **`Reactive.Signal`**).

:::add{key=term.reactor kind=term parent=sec.expressions.lazy after=term.incremental-value forms="reactor,reactors,deterministic reactor"}
# reactor
A closed, applicative subgraph of [incremental values][term.incremental-value] whose nodes and edges are fixed at compile time and confined to a single latency domain, levelized into flat structure-of-arrays tables with no runtime priority queue or global runtime infrastructure.
:::

:::add{key=diag.CCS8379 kind=diagnostic parent=sec.expressions.lazy code=CLEF4062}
# CCS8379
A parallel reactor join's `combine` function lacks a discharged associativity law via `prove` and `Proof.equals`/`Proof.equalsPointwise`, or its port fractional permissions fail to rejoin to `1` in `QF_LRA`.
:::

:::add{key=rule.incremental.prelude-supplied kind=rule parent=sec.expressions.lazy keyword=SHALL binds=term.party.implementation
       subject=term.incremental-value outcome=term.scope}
The implementation SHALL supply in [scope][term.scope] the `Incremental` module operations `var`, `set`, `map` and `zipWith` (under the default structural equality cutoff), `map1` and `map2` (accepting an explicit cutoff function), `bind`, `returnVal`, `read`, `stabilize`, `observe`, and `unobserve` over [incremental values][term.incremental-value].
:::

:::add{key=rule.incremental.cutoff-attribute-retired kind=rule parent=sec.expressions.lazy keyword="SHALL NOT" binds=term.party.program
       subject=term.incremental-value raises=diag.CCS0040}
A program SHALL NOT apply the retired `[<IncrementalCutoff>]` attribute (custom cutoffs on [incremental values][term.incremental-value] use explicit cutoff function parameters such as `Incremental.map1`/`Incremental.map2` or a `signature ... end` `cutoff` member).
:::

:::add{key=rule.reactor.levelization-and-domain kind=rule parent=sec.expressions.lazy keyword=SHALL binds=term.party.implementation
       subject=term.reactor}
The implementation SHALL levelize every [reactor][term.reactor] at compile time by node height into flat structure-of-arrays level tables iterated in ascending order within a single latency domain, using no runtime priority queue, no reference-counted tokens, and no global run-time infrastructure.
:::

:::add{key=rule.reactor.ports-arena-and-microsteps kind=rule parent=sec.expressions.lazy keyword=SHALL binds=term.party.implementation
       subject=term.reactor}
For every [reactor][term.reactor], the implementation SHALL enforce balanced `QF_LRA` [fractional permissions][term.fractional-permission] on ports (narrowing-only `ReadOnly` fan-out), represent absent ports as `Option<'T>`, place tag intermediates in a per-tag scratch [Arena region][term.region.arena] reset at tag end, enforce a compile-time `QF_LIA` finite bound with canonical deterministic tie-break on same-tag microsteps, and skip execution of nodes with no downstream observer.
:::

:::add{key=rule.reactor.signal-tensor-fanout-and-offload kind=rule parent=sec.expressions.lazy keyword=SHALL binds=term.party.implementation
       subject=term.reactor}
Where a [reactor][term.reactor] carries [DSP signal][term.signal] or [named tensor][term.named-tensor] port payloads, the implementation SHALL realize `ReadOnly` fan-out as zero-copy stride-descriptor relabeling (`CCS8566` on contiguity violations) and, under federated offload, enforce the RFC 0014 hardware-axis pins (`CCS8565`) and BAREWire physical stride reconciliation (`CCS8567`) without altering levelization, tag order, or port fractions.
:::

:::add{key=rule.reactor.associative-join kind=rule parent=sec.expressions.lazy keyword="SHALL NOT" binds=term.party.program
       subject=term.reactor raises=diag.CCS8379}
A program SHALL NOT form a parallel [reactor][term.reactor] join whose `combine` function is not declared in a [module signature][term.module-signature] with a discharged associativity law (`prove` using `Proof.equals` or `Proof.equalsPointwise`) or whose port [fractional permissions][term.fractional-permission] fail to rejoin to `1` in `QF_LRA`.
:::
