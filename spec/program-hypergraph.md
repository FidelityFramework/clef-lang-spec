---
title: "Program Hypergraph"
weight: 305
category: Representation
status: normative
---

The Program Hypergraph (PHG) is the [Program Semantic Graph](program-semantic-graph.md) with explicit directed relations of arbitrary source arity. A relation retains the participants of a joint requirement: buffers sharing a capacity budget, the ordered operands of a geometric operation, or mesh elements sharing a boundary. A binary graph can encode the same relation using a relation node and role-labelled links. Ordered hyperedges make that identity direct and available to the analyses that need it. Pairwise equality of locations already establishes a common location; checking whether all buffers fit there additionally requires their joint resource constraint.

The program's semantic nodes and structural/reference relationships remain its computational spine. A local fact may remain a node coeffect. When its justification depends on several participants, the PHG retains that incidence, the premises, and the applicable rule as a joint relation. Elaboration can construct operational nodes as well as analysis relations. These are different roles within one graph; an obligation edge is not an executable instruction. The lattice used by an analysis orders its information, not the graph's topology.

## 1. Structure

A directed hyperedge is a triple $f = (I_f, t_f, \lambda_f)$: an ordered sequence of source occurrences $I_f = (v_1,\ldots,v_k)$, a single target node $t_f \in V$, and a hyperedge annotation $\lambda_f$. The same node may occupy more than one input position. The PHG is the tuple $(V, F, \alpha, \beta)$ where $V$ is the node set with its vertex annotation function $\alpha$ (type, dimension, coeffect, and lifetime annotations), $F$ is the hyperedge set, and $\beta$ assigns each hyperedge its relational annotation. Write $S_f$ for the set of nodes occurring in $I_f$ when only dependency membership is needed.

1. A binary PSG edge SHALL be represented as the degenerate hyperedge with $|I_f| = 1$.
2. Every valid PSG SHALL be a valid PHG under that embedding, and every PSG discipline of this specification (saturation, coeffect carriage, node activation, enrichment) SHALL apply without modification when restricted to binary hyperedges.
3. A hyperedge's source occurrences and their roles SHALL be enumerated at elaboration before a constraint over that relation is discharged. This establishes a finite static incidence, not a bound on the number of runtime instances or on data reachable through a participant.
4. A relation SHALL preserve source order and multiplicity unless its declared interpretation justifies a permutation or identifies repeated occurrences. Dependency scheduling MAY use $S_f$ without replacing the operational input sequence $I_f$.

Finite incidence permits obligations about those participants to be generated explicitly. It does not by itself make their propositions quantifier-free, decidable, or cheap to check. Each admitted rule SHALL specify the meaning of its obligations and the inference or verification procedure that establishes them. The procedures and their composition remain subject to the owning domain contracts ([Grade Discipline §4.1](grade-discipline.md)).

[*Decidable by Construction*](https://arxiv.org/abs/2603.25414), §§2 and 5, develops the research distinction behind this requirement: principal measure inference, local arithmetic checks and reusable relational or system laws have different admitted domains and proof premises. Recording their participants together supports composition without supplying a universal decision procedure.

## 2. Hyperedge Annotations

The annotation $\lambda_f$ SHALL carry a relational kind and a target-reachability bitvector, and MAY carry kind-specific fields:

| Field | Requirement |
|---|---|
| Relational kind | Required. Identifies the multi-way relation: geometric product, join, meet, co-location, transfer, synchronization barrier, or a declared relational operator |
| Participant roles and evidence | Identifies source positions, source provenance, required premises, and the obligation's current discharge status; a recorded relation alone is not a discharged proof |
| Reachability bitvector | Required. One bit per configured target, indicating on which targets the hyperedge is active |
| Grade fields | For geometric kinds: the grades or blade supports of all sources and the derived annotation of the target, per the composition rules of [Grade Discipline §3.4](grade-discipline.md) |
| Co-location fields | For spatial kinds: the co-location requirement, route topology, and synchronization structure over $S_f$ |

A kind-specific field SHALL be interpreted only by the analyses and pathways that declare that kind; an unrecognized kind on a target where the reachability bit is clear imposes no obligation.

## 3. Saturation

Saturation applies admitted elaboration and analysis rules until the facts required by a demanded compilation boundary are established. Each analysis has its own information domain and transfer rules. Lifecycle labels such as Fresh, Elaborated, and Saturated summarize progress; they do not supply the domain's convergence proof or a complexity bound.

1. An inference rule SHALL identify the premises required for each conclusion. It MAY derive a sound partial result while other facts remain pending, but SHALL NOT assume an unavailable premise or omit a participant required by that conclusion. Changed premises SHALL cause dependent conclusions to be reconsidered or invalidated.
2. Recursive analysis components SHALL use a worklist or an equivalent procedure with a sound convergence policy for their domains. Requiring every participant to be globally saturated before any rule can run SHALL NOT substitute for handling an inference cycle.
3. For a fixed finite collection of finite-height annotation domains, monotone inflationary rules with fair scheduling reach a fixed point after finitely many successful updates. An analysis with an infinite ascending chain SHALL provide a separate termination argument or sound acceleration policy, such as widening followed by an admitted narrowing procedure. Structural elaboration that generates further nodes or rules also requires its own termination argument. No $O(|V|+|F|)$ iteration bound follows from lifecycle labels alone.
4. A known contradiction SHALL be diagnosed under [Conformance §5](conformance.md). An unsupported, cancelled, timed-out, or otherwise unresolved required obligation SHALL remain pending during partial analysis and SHALL prevent the commitment that relies on it. Quiescence of an incomplete graph is not witness readiness.
5. A multi-way constraint SHALL NOT be replaced by weaker pairwise projections. A decomposition is permitted when its declared rule establishes the required preservation or sound implication and retains the original relation's provenance.

Constraint propagation may carry requirements from uses toward definitions as well as facts toward uses. This analysis-time direction does not reverse runtime effects or solve an arbitrary recursively defined value. Any admitted runtime cycle, delayed computation, or dynamic matching operation requires its own operational contract and realization.

## 4. Constraint Discharge

Hyperedge constraints SHALL use the admitted procedures of the node-level annotation disciplines. Under the separate-discharge contract of [Grade Discipline §4.1](grade-discipline.md), a relation spanning families SHALL produce per-family obligation projections rather than a combined query. The projections SHALL retain their common participants, premises, and dependencies. Separate variable names or separate solver calls do not establish semantic independence: any fact exchanged between domains SHALL have a sound transfer rule, and a changed premise SHALL invalidate its dependents.

The owning obligation determines its theory. Dimensional equations, blade-support calculations, resource inequalities, and synchronization predicates need not use the same procedure. A finite wait-for acyclicity check can use integer rank constraints ([Synchronous RPC and Wait Classification](synchronous-rpc-liveness.md)); that certificate establishes program progress only under the wait-completeness and execution assumptions of its contract. A solver result SHALL justify the required proposition under its stated premises, not merely demonstrate a compatible assignment.

## 5. Emission Transport

A hyperedge is an analysis-time structure. It participates in saturation and constraint discharge; it is not a query target for code generation.

1. A hyperedge's consequence SHALL reach emission in exactly one of two forms: as saturated annotations on the nodes it governs, read as codata during lowering ([Backend Lowering Architecture §4.5](backend-lowering-architecture.md)), or as a reified annotation, an attribute set on emitted operations that a later pass consumes.
2. The emission traversal SHALL NOT query the hyperedge set. The zipper elides only what the graph has already saturated ([Closure Representation §11](closure-representation.md)); its context is positional, and every semantic fact it consumes is node-local codata or reified structure.
3. A backend pass that consumes a multi-way constraint (a partitioner consuming co-location constraints, a tile-assignment pass) SHALL consume the reified annotation, not the graph hyperedge.
4. The stage separation of [Grade Discipline §3.3.1](grade-discipline.md) applies to every hyperedge annotation: present on the PHG, read during lowering, absent from emitted MLIR except where reified deliberately under item 1.

> **Clef Note**: The two forms of item 1 are one rule with two carriers. Node-local codata carries settled consequences such as a sparse layout or storage placement. Reification carries an annotation a backend pass must still consume, such as the co-location annotation on the operations a partitioner groups. CCS/Baker elaborates a $k$-ary geometric operation's sparse arithmetic and settles its joint premises before publication ([Grade Discipline §5.3](grade-discipline.md)). Alex witnesses the resulting operations and reads their settled local facts. It does not enumerate the hyperedge's participants or derive a layout or arithmetic construction during emission.

The witness SHALL retain or establish the correspondence between each consumed fact and the operations that realize it. A later transformation SHALL preserve that correspondence through an admitted rule or re-establish the affected property. Copying an attribute alone does not meet this requirement. Static discharge may justify an executable dynamic check or protocol; it does not establish the outcome of an unknown runtime input.

### 5.1 Scoped re-evaluation and witness authorization

A compiler that reuses analysis or emitted artifacts across source changes SHALL
identify the accepted checked revision to which each current judgment belongs.
The revision identifier SHALL distinguish revisions within its compilation
session. Region identity, artifact content identity and an individual traversal's
identity SHALL remain separately identifiable. A timestamp or content match
alone SHALL NOT authorize a result for the accepted revision.

The source analysis SHALL determine the affected semantic region from the
changed facts and their complete dependencies by computing a **causal delta
cone** between the prior accepted hypergraph $G_0 = (V_0, F_0, \alpha_0, \beta_0)$
and the candidate hypergraph $G_1 = (V_1, F_1, \alpha_1, \beta_1)$:

1. **Reachability partition**: Let $R_0 \subseteq V_0$ and $R_1 \subseteq V_1$ denote
   the reachable node sets of $G_0$ and $G_1$. The reachability transition sets are
   $\text{NewlyLitNodes} = R_1 \setminus R_0$ (nodes newly activated in $G_1$,
   whether in application modules, libraries, or platform bindings) and
   $\text{ExtinguishedNodes} = R_0 \setminus R_1$ (nodes no longer reachable in $G_1$).
2. **Seed roots**: $\text{SeedRoots}$ SHALL include $\text{NewlyLitNodes}$,
   $\text{ExtinguishedNodes}$, every node $v \in V_0 \cap V_1$ whose local
   structural, type, or intrinsic annotation $\alpha_1(v)$ differs from $\alpha_0(v)$,
   every target node $v \in V_0 \cap V_1$ whose incoming hyperedge multiset
   $\{f \mid t_f = v\}$ in $(F_1, \beta_1)$ differs from $(F_0, \beta_0)$ (targets of
   added, removed, or modified hyperedges), every node $u \in V_0 \cap V_1$ whose
   local structural links or outgoing referenced definitions differ between $G_0$
   and $G_1$, and any declaration root added to or removed from the root set.
3. **Directed causal closure ($\text{AffectedCone}$)**: Invalidation SHALL propagate
   forward from $\text{SeedRoots} \cap V_1$ through $G_1$ along directed causal
   dependencies:
   - for each active hyperedge $f = (I_f, t_f, \lambda_f) \in F_1$ with source set
     $S_f$, from every premise or input participant $s \in S_f$ to the constrained
     target or obligation subject $t_f$ ($s \to t_f$);
   - for each cross-declaration value, type, intrinsic, or binding reference, from
     the referenced definition $d$ to the referencing site $u$ ($d \to u$); and
   - within a single non-container declaration, across structural parent–child
     containment.
   This directed closure captures type and numeric-carrier cascades (for example,
   changing a binding's type from an integer to a floating-point representation
   invalidating its `NumericCarrier` edge and cascading into downstream arithmetic
   and conversion sites), range and escape cascades, proof-premise invalidation,
   and newly reachable subgraphs ($\text{NewlyLitNodes}$). Because causal
   propagation is directed ($s \to t_f$ and $d \to u$), an unchanged shared
   definition or platform representation descriptor SHALL NOT propagate invalidation
   backward from one modified consumer into unrelated consumers.
4. **Retained reachable complement**: $\text{RetainedReachable} = R_1 \setminus \text{AffectedCone}$
   comprises all reachable nodes in $G_1$ outside the causal delta cone.

These dependencies SHALL include the participants of joint constraints, consumed
rule and declaration identities, and any collection membership or absence on
which a judgment relies. Adding a previously absent participant SHALL invalidate
dependent conclusions. Where precise support is unavailable, the compiler SHALL
conservatively re-evaluate the complete owning analysis region. Dependency
propagation SHALL account for effects, captures, inferred type and dimension
instances, representations, layout and proof premises whenever they support the
affected judgment.

**Cutoff soundness (`CUTOFF-SOUNDNESS-D1`).** Every value used as a compilation
or proof cutoff SHALL be computed from and account for every dependency of the
exact state its downstream readers consume. Cross-revision region, participant,
and obligation-support identities SHALL use deterministic canonical declaration
addresses, such as `module:M/binding:f/ordinal`; per-check `NodeId`s, elaboration
identifiers, and source line or column offsets SHALL NOT serve as those identities.

The following distinct digests SHALL account for their respective consumed state:

1. `CallableInterfaceDigest` covers signature `TypeIdentity`, parameter and return
   `ValueRepresentation`, `PassBy` ABI and alignment, escape and arena summaries,
   and the callable contract boundary. Cross-declaration callers depend on this
   digest. A body-only edit of a non-inlined, non-specialized callee with an
   unchanged digest SHALL cut off downstream caller re-elaboration and
   re-witnessing; changes to representation, `PassBy`, escape, or contract premises
   SHALL propagate along $d \to u$ to their consumers.
2. `SemanticRealizationDigest` covers the region body, referenced
   `CallableInterfaceDigest`s, and scoped `TypeIdentity` representations. It is
   invariant under shifts of `SourceRange` diagnostic coordinates and documentation
   trivia. This invariance excludes literals or values in the region body produced
   by any construct whose expanded value depends on its source location (such as
   `__LINE__`, `__SOURCE_FILE__`, or `__SOURCE_DIRECTORY__`); changes to those
   expanded values are semantic edits
   that update this digest and, when participating in an obligation,
   `CanonicalProofSupportDigest`. It governs selective Baker cone saturation and
   Alex witnessing on every target leg
   (`DIFFERENTIAL-EVERY-TARGET`).
3. `CanonicalProofSupportDigest` covers the normalized proof support described by
   structured `ProofSupportCoverage`. Coverage SHALL classify support as `Local`,
   `Shared`, `Global`, or `Unclassified`, over canonical participants and the
   relevant closed-world censuses, including `NumericInterface`, `PlatformLayout`,
   `PlatformSpace`, `BoundaryAbsence`, and `DomainUniqueness`. `Unclassified`
   SHALL NOT claim empty support; unavailable precise support SHALL cause
   conservative re-evaluation. This digest governs proof-verdict reuse across
   design time, build time, and artifact validation. Non-vacuity (`SAT(H)`) SHALL
   remain distinct from discharge (`UNSAT(H /\ not C)`).

Equal `CanonicalProofSupportDigest`s or equal `SemanticRealizationDigest`s across
revisions SHALL require byte-identical normalized obligation premises, participant
bindings, selected carrier representations, and solver queries (`PremiseBreak = 0`)
for the corresponding consumed state. A discrepancy SHALL be diagnosed as a
compiler integrity violation; stale state SHALL NOT be reused.

Mutual-reference cutoff units SHALL couple each strongly connected component (SCC)
of mutually referencing module, type, or value declarations resolved by CCS's
syntactic dependency analysis. As specified in [Namespaces and Modules](namespaces-and-modules.md),
this analysis requires no `let rec`, `and`, `module rec`, or `namespace rec`
keywords. The declarations in such a component SHALL be invalidated and evaluated
together when their coupled premises change.

Under `TERMS-DIFFERENTIAL-INCREMENTAL`, differential compilation comprises compiler
and language-server delta-cone propagation, region segmentation, selective witnessing, ThinLTO and backend
artifact reuse, and persisted proof reuse across all backend targets. The
`Incremental<'T>` intrinsic specifies runtime and host demand-driven reactive
dataflow lowered into target execution plans; it does not define these compiler
mechanics. Design time, build time, and artifact validation are verification
**phases**, distinct from Framework **Tiers 1–4**.

`SemanticNode`s and Baker saturation nanopasses (`EdgeClass.Range`,
`NumericCarrier`, `Escape`, `Obligation`, and `Boundary`) SHALL evaluate joint
multi-source hyperedges as pure, stateless functions scoped to one revision's
reachable `AffectedCone`. They SHALL NOT be wrapped in stateful per-declaration
`RowCheck` or `EnvNode` reactive cells, or in cross-revision node-level
`shareCache`. Cross-revision reuse SHALL occur exclusively at fingerprinted region
and canonical proof-support boundaries under this section.

After the required elaboration and saturation, the source analysis SHALL supply
the witness with an authorized collection of scopes. Each scope SHALL identify
its checked revision, actual source occurrences and traversal context, settled
boundary contracts, and the artifacts it replaces or retires. The whole checked
program MAY be one such scope. A Huet zipper SHALL navigate those authorized
occurrences while preserving their context. Scope selection and dependency
closure remain source-analysis responsibilities; emission SHALL obey §5's
transport rules within each scope.

A changed dependency structure MAY split or merge regions. The replacement
account SHALL cover every affected definition, storage allocation and activation
owner, including objects removed by the new partition. Reuse SHALL require
validation of the reused artifact's consumed premises and boundary contracts
against the accepted revision. This requirement applies to semantic dependencies
introduced by specialization, inlining or proof discharge as well as dependencies
represented by retained calls. Equal physical signatures alone SHALL NOT justify
reuse of a changed semantic contract.

The compiler SHALL publish diagnostics and executable artifacts only under the
revision authorization governing their claimed source state. Superseded work
SHALL NOT replace the accepted result. Reused content MAY originate in an older
revision when its complete support has been revalidated for the accepted one.
For live execution, replacement and retirement SHALL preserve the admitted
lifetime and activation contracts of code and storage still in use.

Applied elaborations and proof transformations SHALL retain the correspondence
between their source participants and current results through invalidation and
replacement. Historical evidence SHALL remain distinguishable from current
premises and executable roots. Artifact projections MAY omit inactive material
only while preserving the correspondence required for the claims they expose.

## 6. Domain Instances

The rows below identify hyperedge kinds and the chapters that define their requirements.

| Hyperedge kind | Discharge | Owning treatment |
|---|---|---|
| $k$-ary join, meet, geometric product | Lattice family (QF_BV) over blade masks | [Grade Discipline §3.4](grade-discipline.md) |
| Co-location, route, synchronization | Lattice family over resources and reachability | Target pathway lowerings ([Backend Lowering Architecture](backend-lowering-architecture.md)); partitioning is pathway work |
| Mesh boundary sharing | Saturation equality over shared boundary nodes | Saturation and constraint discharge (§3–§4) |
| Wait-for tuples, dependency width | Rank constraints (QF_LIA) | [Synchronous RPC and Wait Classification](synchronous-rpc-liveness.md) |
| Accumulation exactness (quire targeting) | Numeric representation, product and reachable partial-sum capacity obligations; blade masks can constrain the contributing terms | [Grade Discipline §5.3](grade-discipline.md), [Numeric Selection §10.2](numeric-selection.md) |
| Obligation residence — storage reservation, view containment, NUL sentinel, consecutive layout, capacity, input bounds | QF_LIA / QF_BV over graph literals at saturation; the same anchors re-derived from the artifact at build time and twin-paired | §5 of this chapter; [Conformance §6](conformance.md) |
| Platform residence — a node `Resides` in, or is `Constrained` by, a declared space or buffer | No solver: the declaration is cited by name as the obligation's authority | The platform description as declared authority ([Platform Bindings § Platform Descriptor](platform-bindings.md#platform-descriptor), whose `MemoryRegions` are the declared spaces; region kinds in [Memory Regions](memory-regions.md)) |
| Closure capture and continuation frame — ordered capture occurrences and site, or live-across participants and delimiter | VC-EXT/DIS/REG/REL/APP and VC-EXT/STATE/ACC/DOM/ONE under the owning representation contract; finite layout checks alone do not prove all usage or lifetime properties | [Closure Representation §11](closure-representation.md); [Delimited Continuation Representation §6](dcont-representation.md) |

## 7. Normative Requirements

1. **Embedding**: Every valid PSG SHALL be a valid PHG under the $|I_f| = 1$ embedding, with all PSG disciplines applying unchanged to binary hyperedges.
2. **Enumerated occurrences**: A hyperedge SHALL retain the enumerated positions, roles, order, and multiplicity required by its interpretation.
3. **Sound inference**: Every conclusion SHALL have its required premises; unresolved participants SHALL NOT become assumed facts. Sound partial inference is permitted.
4. **Convergence and readiness**: Each admitted analysis and structural elaboration SHALL provide the convergence or termination policy required by §3. Pending required facts SHALL prevent the dependent compilation commitment.
5. **No weakening**: Decomposition SHALL preserve the required joint conclusion and provenance under a justified rule.
6. **Per-family discharge**: A hyperedge spanning solver families SHALL retain coherent premises through separate per-family projections; exchanges between domains SHALL obey sound transfer rules.
7. **Emission transport**: A hyperedge's consequence SHALL reach emission only as saturated node-local codata or as a reified annotation (an attribute set on emitted operations); the emission traversal SHALL NOT query the hyperedge set; a backend pass SHALL consume reified annotations only.
8. **Diagnosis**: A contradiction or a required unresolved obligation at commitment SHALL be diagnosed under [Conformance §5](conformance.md). An admitted dynamic check SHALL retain its specified runtime success and failure behavior.
9. **Scoped preservation**: Reuse and scoped witnessing across source revisions SHALL obey §5.1's dependency, authorization, replacement and provenance requirements.
10. **Cutoff integrity and purity**: Cutoffs, canonical addresses, digest separation, mutual-reference SCC coupling, `PremiseBreak = 0`, and the exclusion of reactive cells and cross-revision node caches SHALL obey §5.1.

## 8. Related Chapters

- [Program Semantic Graph](program-semantic-graph.md), the binary structure this chapter generalizes
- [Grade Discipline](grade-discipline.md), the annotation disciplines whose multi-way composition rules ride hyperedges
- [Backend Lowering Architecture](backend-lowering-architecture.md), carrier realization and the target pathways
- [Synchronous RPC and Wait Classification](synchronous-rpc-liveness.md), the wait-for relation whose tuples are hyperedge instances
- [Conformance](conformance.md), the diagnostic obligation hyperedge discharge inherits

## References

- Haynes, H. (2026). [*Coexponential Exploration in the Clef Programming Language*](https://arxiv.org/abs/2610.12911), §§1.2, 8 and 10.3–10.7 — joint invocation, endpoint, wait and storage relationships; compatible proof transport; and conditional differential reuse over a complete dependency graph.
- Haynes, H. (2026). [*The Program Hypergraph: Multi-Way Relational Structure for Geometric Algebra, Spatial Compute, and Physics-Aware Compilation*](https://arxiv.org/abs/2603.17627), §2 — ordered participants, joint obligations, saturation and transport of established facts through lowering.
- Haynes, H. (2026). *Dimensional Type Systems and Deterministic Memory Management.* (DTS+DMM.)
- Karypis, G., Kumar, V. (2000). Multilevel k-way hypergraph partitioning. *VLSI Design 11(3)*.
