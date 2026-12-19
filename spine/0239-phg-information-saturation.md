---
key: spine-0239
title: Spine 239: Information saturation on the program hypergraph
track: rfc
status: draft
---

## Summary

**Decided 2026-12-18:** The project owner's words were “Proceed with hardening this in the specification spine, making PHG-based information saturation the foundation of semantic analysis and the ProofKernel, with executable conformance and drift gates. Ensure any bounds are non existent by default so that we can tune this later with environment variables or other.”

```
immutable program hypergraph (PHG) revision
  + resolved uses, control, storage versions and dependency edges
  + semantic analysis <-> ProofKernel through changed information
  + stable results -> diagnostics, proof views and lowering
```

Where each entry comes from

Sets 8, 9, 13, 33, 38–40, 46, 170 and 232 supply the phase boundary, standings, enforcement, premises, obligations, storage, scope and numeric constraints. The decision above supplies the common mechanism and its resource policy. The existing Phg.PhgInvariants, Phg.PhgStorageAndDelta and Phg.SaturationInvariants theories cover parts of its representation and transfer operations. They do not establish closure of the compiler.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Who owns a conclusion? | One PHG revision shared by analysis, proof and consumers | `rule.saturation.authority`, `rule.saturation.projection` |
| What makes two queries the same? | Resolved values and equivalent premises at the same state | `rule.saturation.identity`, `rule.saturation.equivalence` |
| What runs again? | Dependents of changed inputs through closure, including across calls and cycles | `rule.saturation.dependencies`, `rule.saturation.delta`, `rule.saturation.closure`, `rule.saturation.revision` |
| When can work stop? | At closure or with explicit evidence of incompleteness | `rule.saturation.unbounded`, `rule.saturation.incomplete`, `rule.saturation.evidence` |

**In a program.**

| Written | Outcome |
|---|---|
| `require (0 <= x)` and `require (x <= y)` in either order | The same premises support `0 <= y`. |
| `let g = pos` followed by `g 0` | The call owes the requirement of `pos` even through the alias. |
| `ensure fun r -> r = x` before a local binding of `x` | The contract still names the original binder. |
| A callback writes a captured cell | Its entry value alone cannot justify a read after the call. |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| A static obligation still unknown at commitment causes rejection | `rule.enforcement.static.unknown.rejected@0013` |
| Build time reuses information fixed at design time | `rule.phase.design-time-fact-not-recomputed@0008` |

**Calls I made.**

1. Specify observable dependencies and closure while leaving the work queue, indexing and parallel schedule open.
2. Require a sound account of cycles and an auditable reason for incomplete work. A structural termination argument or a carrier's range is independent of a discretionary search budget.
3. Test the compiler through the two PHG saturation runners in `theories/runners.json`. Their evidence format belongs to the test harness.

**The alternative.** Reconstructing premises separately per operation allows two consumers of the same value to disagree and loses the dependencies needed to propagate later information.

**Left to later sets.** Names and units of optional tuning controls, additional equivalences and specific proof procedures.

**Found in the chapters, not resolved.** None.

## Entries

:::add{key=sec.placement.saturation kind=section parent=ch.operation-placement after=sec.placement.table}
# Information saturation on the program hypergraph
Semantic analysis and proof can discover information for each other. A newly resolved call can introduce an obligation and a proved range can settle a later use. The following rules apply across these operations.
:::

:::add{key=term.program-hypergraph kind=term parent=sec.placement.saturation forms="program hypergraph,PHG"}
# program hypergraph
The immutable, revisioned graph of a program's resolved entities, values and relationships, abbreviated PHG. A relationship can have several participants. A revision associates semantic information, [premises][term.premise], [obligations][term.obligation] and their supporting dependencies with the relevant participants and contexts.
:::

:::add{key=term.information-saturation kind=term parent=sec.placement.saturation forms="information saturation"}
# information saturation
Deriving information on the [program hypergraph][term.program-hypergraph] in rounds. Each round propagates changes to the consumers of those changes. Closure for a query is reached when all its transitive dependencies have been accounted for and no enabled inference in that dependency set can add or change information. Rounds may overlap and need no global barrier.
:::

:::add{key=rule.saturation.authority kind=rule parent=sec.placement.saturation keyword=SHALL binds=term.party.implementation subject=term.program-hypergraph}
The implementation SHALL use [information saturation][term.information-saturation] on a common [PHG][term.program-hypergraph] revision as the sole source of semantic conclusions for both semantic analysis and the ProofKernel, recording each conclusion with its justification and dependencies.
:::

:::add{key=rule.saturation.dependencies kind=rule parent=sec.placement.saturation keyword=SHALL binds=term.party.implementation subject=term.program-hypergraph}
The implementation SHALL represent on the [PHG][term.program-hypergraph] the enclosing structure, scope, resolved binders, definitions and uses, control paths, aliases, storage versions, effects, call targets and [obligations][term.obligation] with dependencies discoverable in both directions, conservatively covering every possible target and write through indirect calls, callbacks and loop iterations.
:::

:::add{key=rule.saturation.identity kind=rule parent=sec.placement.saturation keyword=SHALL binds=term.party.implementation subject=term.information-saturation}
The implementation SHALL establish identity for inference and reuse by checking resolved typed values and propositions in their binding, path, [premise][term.premise], effect and storage context, preserving distinct obligation sites and treating spelling, syntax position, allocation identity, traversal order and unchecked hash equality as insufficient evidence.
:::

:::add{key=rule.saturation.equivalence kind=rule parent=sec.placement.saturation keyword=SHALL binds=term.party.implementation subject=term.information-saturation}
The implementation SHALL give corresponding [obligations][term.obligation] the same [standing][term.standing] under capture-free renaming, transparent immutable aliases, reversal of equivalent comparisons and permutation of independent total pure premises or conjuncts, preserving evaluation dependencies, short-circuit guards, numeric representation, overflow behaviour and observable effects.
:::

:::add{key=rule.saturation.delta kind=rule parent=sec.placement.saturation keyword=SHALL binds=term.party.implementation subject=term.information-saturation}
The implementation SHALL seed each inference once per distinct semantic input, merge new information idempotently and fairly reschedule only inferences affected by a changed input or dependency, including newly discovered participants, without rescanning the program or reconstructing settled information per query, round or consumer.
:::

:::add{key=rule.saturation.closure kind=rule parent=sec.placement.saturation keyword=SHALL binds=term.party.implementation subject=term.information-saturation}
The implementation SHALL propagate changes through mutually dependent analyses and proofs to closure before publishing a settled result, using sound joins at control merges and a justified fixed point or induction for cycles, excluding provisional conclusions as their own evidence and producing the same conclusions for every fair schedule and partition of completed work.
:::

:::add{key=rule.saturation.revision kind=rule parent=sec.placement.saturation keyword=SHALL binds=term.party.implementation subject=term.program-hypergraph}
On revision the implementation SHALL invalidate unsupported conclusions through the affected dependency closure, including removed edges and changes to configuration or context, preserve unaffected information and stable dense indices within a revision lineage by marking deleted nodes unreachable, and obtain the same semantic results as a clean analysis of the revised input.
:::

:::add{key=rule.saturation.projection kind=rule parent=sec.placement.saturation keyword=SHALL binds=term.party.implementation subject=term.program-hypergraph}
The implementation SHALL project diagnostics, analysis reports, proof views, erasure decisions and lowering from the same committed [PHG][term.program-hypergraph] results, accounting for every applicable [obligation][term.obligation] at its site without independently inferring reachability, effects, values or standings in a consumer.
:::

:::add{key=rule.saturation.unbounded kind=rule parent=sec.placement.saturation keyword="SHALL NOT" binds=term.party.implementation subject=term.information-saturation}
The implementation SHALL NOT impose a discretionary bound on analysis, propagation or proof search, including rounds, depth, steps, candidates, instantiations, conflicts, table capacity, memory or elapsed time, unless explicitly configured for that invocation through an environment variable or equivalent control.
:::

:::add{key=rule.saturation.incomplete kind=rule parent=sec.placement.saturation keyword=SHALL binds=term.party.implementation subject=term.information-saturation}
Where an explicit bound, cancellation, physical exhaustion or inability to establish closure prevents determination, the implementation SHALL withhold dependent results from reuse as settled, identify the cause and give each affected [obligation][term.obligation] at commitment the [unknown][term.standing.unknown] standing with its prescribed enforcement, or abort without publishing a result if reporting is impossible.
:::

:::add{key=rule.saturation.evidence kind=rule parent=sec.placement.saturation keyword=SHALL binds=term.party.implementation subject=term.information-saturation}
For conformance the implementation SHALL expose checkable evidence of the [PHG][term.program-hypergraph] revision shared by analysis, proof and projections, the changed inputs and inferences of each round, remaining work, effective resource controls and reasons for stoppage, sufficient to detect repeated evaluation of unchanged inputs and premature commitment.
:::
