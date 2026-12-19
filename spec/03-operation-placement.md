---
title: "Clause 3: Operation Placement"
weight: 30
category: Compiler
status: normative
description: "When each check is decided, and what it leaves in the artifact."
aliases:
  - /spec/draft/obligation-elision-and-bootstrap/
---

<a id="ch.operation-placement"></a>
# Clause 3: Operation Placement

> Live specification rendered from `spine/` (58 entries, latest Set 0239) · [Compiler Contract Matrix](https://forge.spkez.dev/FidelityFramework/clef-lang-spec/src/branch/main/matrix/03-operation-placement.md) · [Diagnostics Catalog](diagnostics-catalog.md)

When each check is decided, and what it leaves in the artifact.

**Contents**

- [3.1 Standing of an obligation](#sec.placement.standing) — The result of checking an obligation, in four cases that do not overlap.
- [3.2 Disposition](#sec.placement.disposition) — What follows from an obligation's standing: for the program, and for the guard if there is one.
- [3.3 Enforcement](#sec.placement.classes) — Every check and every operation is enforced in exactly one way.
- [3.4 Disposition by enforcement and standing](#sec.placement.table) — 
- [3.5 Information saturation on the program hypergraph](#sec.placement.saturation) — Semantic analysis and proof can discover information for each other. A newly resolved call can introduce an obligation and a proved range can settle a later use. The following rules apply across these operations.

<a id="sec.placement.standing"></a>
## 3.1 Standing of an obligation

The result of checking an obligation, in four cases that do not overlap.

<a id="term.obligation"></a>
### 3.1.1 obligation

**[3.1.1/1]** A proposition at a program point, together with the premises recorded for that point.

<a id="term.premise"></a>
### 3.1.2 premise

**[3.1.2/1]** A proposition recorded as holding at a program point. An [obligation](#term.obligation) at that point is proved from the premises there.

<a id="rule.premise.only-what-holds"></a>
**[3.1.2/2]** The implementation SHALL NOT record at a program point a [premise](#term.premise) that fails to hold on some execution that reaches that point. *(Set 0033)*

<a id="term.standing"></a>
### 3.1.3 standing

**[3.1.3/1]** The result that a checking procedure assigns to an [obligation](#term.obligation).

<a id="rule.standing.exactly-one"></a>
**[3.1.3/2]** The implementation SHALL assign each [obligation](#term.obligation) exactly one [standing](#term.standing), taken at the obligation's commitment boundary. *(Set 0009)*

<a id="term.standing.proved"></a>
### 3.1.4 proved

**[3.1.4/1]** It has been shown that the proposition holds on every execution that satisfies the premises. *(kind of [standing](#term.standing))*

<a id="term.standing.refuted"></a>
### 3.1.5 refuted

**[3.1.5/1]** It has been shown that the proposition fails on every execution that satisfies the premises, and that the premises can be satisfied. *(kind of [standing](#term.standing))*

<a id="term.standing.falsifiable"></a>
### 3.1.6 falsifiable

**[3.1.6/1]** An execution that satisfies the premises and fails the proposition has been demonstrated, and the obligation is not [refuted](#term.standing.refuted). *(kind of [standing](#term.standing))*

<a id="term.standing.unknown"></a>
### 3.1.7 unknown

**[3.1.7/1]** None of the other three has been determined. *(kind of [standing](#term.standing))*

<a id="rule.standing.unknown-not-reported-otherwise"></a>
**[3.1.7/2]** The implementation SHALL NOT report an obligation as [proved](#term.standing.proved), [refuted](#term.standing.refuted) or [falsifiable](#term.standing.falsifiable) where a resource limit, an unsupported theory or a conservative over-approximation prevented a determination. *(Set 0009)*

<a id="term.pending"></a>
### 3.1.8 pending

**[3.1.8/1]** Said of an [obligation](#term.obligation) whose [standing](#term.standing) has not yet been taken. Pending is not a standing.

<a id="rule.standing.pending-during-design"></a>
**[3.1.8/2]** During [design time](01-program-structure.md#term.phase.compile-time.design-time) an obligation MAY be [pending](#term.pending). *(Set 0009)*

<a id="sec.placement.disposition"></a>
## 3.2 Disposition

What follows from an obligation's standing: for the program, and for the guard if there is one.

<a id="term.disposition"></a>
### 3.2.1 disposition

**[3.2.1/1]** What the implementation does about an [obligation](#term.obligation) once its [standing](#term.standing) is taken.

<a id="term.disposition.accepted"></a>
### 3.2.2 accepted

**[3.2.2/1]** The obligation does not make the program non-conforming. *(kind of [disposition](#term.disposition))*

<a id="term.disposition.rejected"></a>
### 3.2.3 rejected

**[3.2.3/1]** The obligation makes the program non-conforming. *(kind of [disposition](#term.disposition))*

<a id="rule.disposition.rejected-is-diagnosed"></a>
**[3.2.3/2]** The implementation SHALL issue a diagnostic for each [rejected](#term.disposition.rejected) obligation. *(Set 0010)*

<a id="term.guard"></a>
### 3.2.4 guard

**[3.2.4/1]** An executable check whose behaviour on success and on failure is specified.

<a id="term.guard.retained"></a>
### 3.2.5 retained

**[3.2.5/1]** The [guard](#term.guard) is present in the artifact. *(kind of [guard](#term.guard))*

<a id="term.guard.elided"></a>
### 3.2.6 elided

**[3.2.6/1]** The [guard](#term.guard) is omitted from the artifact because the obligation it enforces is [proved](#term.standing.proved) at that site. *(kind of [guard](#term.guard))*

### 3.2.7 Rules

<a id="rule.guard.retained-not-reported-proved"></a>
**[3.2.7/1]** The implementation SHALL NOT report an [obligation](#term.obligation) as [proved](#term.standing.proved) where its [guard](#term.guard) is [retained](#term.guard.retained). *(when [retained](#term.guard.retained); Set 0010)*

<a id="sec.placement.classes"></a>
## 3.3 Enforcement

Every check and every operation is enforced in exactly one way.

<a id="term.enforcement"></a>
### 3.3.1 enforcement

**[3.3.1/1]** How a check or operation is decided: in which [phase](01-program-structure.md#term.phase), and what it can leave in the artifact.

<a id="term.enforcement.static"></a>
### 3.3.2 static

**[3.3.2/1]** Decided at [compile time](01-program-structure.md#term.phase.compile-time). It leaves nothing in the artifact. *(kind of [enforcement](#term.enforcement))*

<a id="term.enforcement.static.proof-only"></a>
### 3.3.3 proof-only

**[3.3.3/1]** A construct that exists only to be proved. It has no run-time form. *(kind of [static](#term.enforcement.static))*

<a id="term.enforcement.static.required"></a>
### 3.3.4 required

**[3.3.4/1]** An [obligation](#term.obligation) on executable code that is accepted only when proved. No [guard](#term.guard) is defined for it. A check whose enforcement is not stated is this, and so is the obligation of every partial operation. *(kind of [static](#term.enforcement.static))*

<a id="term.enforcement.hybrid"></a>
### 3.3.5 hybrid

**[3.3.5/1]** Decided at [compile time](01-program-structure.md#term.phase.compile-time) where it can be, and by a [guard](#term.guard) at [run time](01-program-structure.md#term.phase.run-time) otherwise. *(kind of [enforcement](#term.enforcement))*

<a id="term.enforcement.hybrid.backstopped"></a>
### 3.3.6 backstopped

**[3.3.6/1]** A check for which the program supplies the behaviour on failure: the check expression, `check p then a else b`. It is the only check made at run time for an [obligation](#term.obligation). *(kind of [hybrid](#term.enforcement.hybrid))*

<a id="term.enforcement.dynamic"></a>
### 3.3.7 dynamic

**[3.3.7/1]** Decided at [run time](01-program-structure.md#term.phase.run-time). It carries no [obligation](#term.obligation) and so has no [disposition](#term.disposition). *(kind of [enforcement](#term.enforcement))*

<a id="term.enforcement.dynamic.operation"></a>
### 3.3.8 operation

**[3.3.8/1]** An operation whose outcome is part of the program's meaning. *(kind of [dynamic](#term.enforcement.dynamic))*

<a id="sec.placement.table"></a>
## 3.4 Disposition by enforcement and standing

### 3.4.1 Rules

<a id="rule.enforcement.static.proved.accepted"></a>
**[3.4.1/1]** Where a [static](#term.enforcement.static) [obligation](#term.obligation) is [proved](#term.standing.proved), the implementation SHALL accept it. *(when [proved](#term.standing.proved); Set 0013)*

<a id="rule.enforcement.static.refuted.rejected"></a>
**[3.4.1/2]** Where a [static](#term.enforcement.static) [obligation](#term.obligation) is [refuted](#term.standing.refuted), the implementation SHALL reject it. *(when [refuted](#term.standing.refuted); Set 0013)*

<a id="rule.enforcement.static.falsifiable.rejected"></a>
**[3.4.1/3]** Where a [static](#term.enforcement.static) [obligation](#term.obligation) is [falsifiable](#term.standing.falsifiable), the implementation SHALL reject it. *(when [falsifiable](#term.standing.falsifiable); Set 0013)*

<a id="rule.enforcement.static.unknown.rejected"></a>
**[3.4.1/4]** Where a [static](#term.enforcement.static) [obligation](#term.obligation) is [unknown](#term.standing.unknown), the implementation SHALL reject it. *(when [unknown](#term.standing.unknown); Set 0013)*

<a id="rule.enforcement.hybrid.proved.accepted"></a>
**[3.4.1/5]** Where a [hybrid](#term.enforcement.hybrid) [obligation](#term.obligation) is [proved](#term.standing.proved), the implementation SHALL accept it. *(when [proved](#term.standing.proved); Set 0013)*

<a id="rule.enforcement.hybrid.proved.guard-elided"></a>
**[3.4.1/6]** Where a [hybrid](#term.enforcement.hybrid) [obligation](#term.obligation) is [proved](#term.standing.proved), the implementation SHALL elide its [guard](#term.guard). *(when [proved](#term.standing.proved); Set 0013)*

<a id="rule.enforcement.hybrid.refuted.rejected"></a>
**[3.4.1/7]** Where a [hybrid](#term.enforcement.hybrid) [obligation](#term.obligation) is [refuted](#term.standing.refuted), the implementation SHALL reject it. *(when [refuted](#term.standing.refuted); Set 0013)*

<a id="rule.enforcement.hybrid.backstopped.falsifiable.accepted"></a>
**[3.4.1/8]** Where a [backstopped](#term.enforcement.hybrid.backstopped) [obligation](#term.obligation) is [falsifiable](#term.standing.falsifiable), the implementation SHALL accept it. *(when [falsifiable](#term.standing.falsifiable); Set 0013)*

<a id="rule.enforcement.hybrid.backstopped.falsifiable.guard-retained"></a>
**[3.4.1/9]** Where a [backstopped](#term.enforcement.hybrid.backstopped) [obligation](#term.obligation) is [falsifiable](#term.standing.falsifiable), the implementation SHALL retain its [guard](#term.guard). *(when [falsifiable](#term.standing.falsifiable); Set 0013)*

<a id="rule.enforcement.hybrid.backstopped.unknown.accepted"></a>
**[3.4.1/10]** Where a [backstopped](#term.enforcement.hybrid.backstopped) [obligation](#term.obligation) is [unknown](#term.standing.unknown), the implementation SHALL accept it. *(when [unknown](#term.standing.unknown); Set 0013)*

<a id="rule.enforcement.hybrid.backstopped.unknown.guard-retained"></a>
**[3.4.1/11]** Where a [backstopped](#term.enforcement.hybrid.backstopped) [obligation](#term.obligation) is [unknown](#term.standing.unknown), the implementation SHALL retain its [guard](#term.guard). *(when [unknown](#term.standing.unknown); Set 0013)*

<a id="sec.placement.saturation"></a>
## 3.5 Information saturation on the program hypergraph

Semantic analysis and proof can discover information for each other. A newly resolved call can introduce an obligation and a proved range can settle a later use. The following rules apply across these operations.

<a id="term.program-hypergraph"></a>
### 3.5.1 program hypergraph

**[3.5.1/1]** The immutable, revisioned graph of a program's resolved entities, values and relationships, abbreviated PHG. A relationship can have several participants. A revision associates semantic information, [premises](#term.premise), [obligations](#term.obligation) and their supporting dependencies with the relevant participants and contexts.

<a id="rule.saturation.authority"></a>
**[3.5.1/2]** The implementation SHALL use [information saturation](#term.information-saturation) on a common [PHG](#term.program-hypergraph) revision as the sole source of semantic conclusions for both semantic analysis and the ProofKernel, recording each conclusion with its justification and dependencies. *(Set 0239)*

<a id="rule.saturation.dependencies"></a>
**[3.5.1/3]** The implementation SHALL represent on the [PHG](#term.program-hypergraph) the enclosing structure, scope, resolved binders, definitions and uses, control paths, aliases, storage versions, effects, call targets and [obligations](#term.obligation) with dependencies discoverable in both directions, conservatively covering every possible target and write through indirect calls, callbacks and loop iterations. *(Set 0239)*

<a id="rule.saturation.revision"></a>
**[3.5.1/4]** On revision the implementation SHALL invalidate unsupported conclusions through the affected dependency closure, including removed edges and changes to configuration or context, preserve unaffected information and stable dense indices within a revision lineage by marking deleted nodes unreachable, and obtain the same semantic results as a clean analysis of the revised input. *(Set 0239)*

<a id="rule.saturation.projection"></a>
**[3.5.1/5]** The implementation SHALL project diagnostics, analysis reports, proof views, erasure decisions and lowering from the same committed [PHG](#term.program-hypergraph) results, accounting for every applicable [obligation](#term.obligation) at its site without independently inferring reachability, effects, values or standings in a consumer. *(Set 0239)*

<a id="term.information-saturation"></a>
### 3.5.2 information saturation

**[3.5.2/1]** Deriving information on the [program hypergraph](#term.program-hypergraph) in rounds. Each round propagates changes to the consumers of those changes. Closure for a query is reached when all its transitive dependencies have been accounted for and no enabled inference in that dependency set can add or change information. Rounds may overlap and need no global barrier.

<a id="rule.saturation.identity"></a>
**[3.5.2/2]** The implementation SHALL establish identity for inference and reuse by checking resolved typed values and propositions in their binding, path, [premise](#term.premise), effect and storage context, preserving distinct obligation sites and treating spelling, syntax position, allocation identity, traversal order and unchecked hash equality as insufficient evidence. *(Set 0239)*

<a id="rule.saturation.equivalence"></a>
**[3.5.2/3]** The implementation SHALL give corresponding [obligations](#term.obligation) the same [standing](#term.standing) under capture-free renaming, transparent immutable aliases, reversal of equivalent comparisons and permutation of independent total pure premises or conjuncts, preserving evaluation dependencies, short-circuit guards, numeric representation, overflow behaviour and observable effects. *(Set 0239)*

<a id="rule.saturation.delta"></a>
**[3.5.2/4]** The implementation SHALL seed each inference once per distinct semantic input, merge new information idempotently and fairly reschedule only inferences affected by a changed input or dependency, including newly discovered participants, without rescanning the program or reconstructing settled information per query, round or consumer. *(Set 0239)*

<a id="rule.saturation.closure"></a>
**[3.5.2/5]** The implementation SHALL propagate changes through mutually dependent analyses and proofs to closure before publishing a settled result, using sound joins at control merges and a justified fixed point or induction for cycles, excluding provisional conclusions as their own evidence and producing the same conclusions for every fair schedule and partition of completed work. *(Set 0239)*

<a id="rule.saturation.unbounded"></a>
**[3.5.2/6]** The implementation SHALL NOT impose a discretionary bound on analysis, propagation or proof search, including rounds, depth, steps, candidates, instantiations, conflicts, table capacity, memory or elapsed time, unless explicitly configured for that invocation through an environment variable or equivalent control. *(Set 0239)*

<a id="rule.saturation.incomplete"></a>
**[3.5.2/7]** Where an explicit bound, cancellation, physical exhaustion or inability to establish closure prevents determination, the implementation SHALL withhold dependent results from reuse as settled, identify the cause and give each affected [obligation](#term.obligation) at commitment the [unknown](#term.standing.unknown) standing with its prescribed enforcement, or abort without publishing a result if reporting is impossible. *(Set 0239)*

<a id="rule.saturation.evidence"></a>
**[3.5.2/8]** For conformance the implementation SHALL expose checkable evidence of the [PHG](#term.program-hypergraph) revision shared by analysis, proof and projections, the changed inputs and inferences of each round, remaining work, effective resource controls and reasons for stoppage, sufficient to detect repeated evaluation of unchanged inputs and premature commitment. *(Set 0239)*

<a id="ch.operation-placement-references"></a>
## 3.6 References (Informative)

- Haynes, H. (2026). [*Decidable By Construction*](https://arxiv.org/abs/2603.25414) — obligation standing, disposition, and zero-overhead static discharge.
- Haynes, H. (2026). [*The Program Hypergraph*](https://arxiv.org/abs/2603.17627) — participant relations and joint obligation placement.
