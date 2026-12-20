---
title: "Program Hypergraph"
weight: 300
category: Representation
status: normative
---

The **Program Hypergraph (PHG)** is an immutable, revisioned graph of a program's resolved entities, values and relationships. A relationship can have several participants. Each revision associates semantic information, premises, obligations and their supporting dependencies with the relevant participants and contexts. The Clef Compiler Service (CCS) and Baker use this representation for type checking, saturation and code generation.

## 0. The Program Semantic Graph

The **Program Semantic Graph (PSG)** is the single-source specialization ($|I_f| = 1$) of the PHG. The PSG comprises semantic nodes, structural containment, lexical definition-use references, resolved types and node-local codata. Directed hyperedges with $|I_f| \ge 1$ represent multi-participant relations, saturation provenance, joint constraints and causal dependencies over the same nodes.

**EXAMPLE** Co-located buffers have a common location. Their joint capacity constraint relates the sizes of all the buffers to the available space. Other multi-participant relations include the ordered operands of a geometric operation and the mesh elements sharing a boundary.

**NOTE**  [Hypergraph decomposition](/docs/internals/pipeline/hyping-hypergraphs/#the-decomposition-challenge) illustrates the role of multi-participant relationships.

### 0.1 Nanopass Heritage

A nanopass performs a single transformation. Across nanopasses the PHG shall preserve the design-time facts about types, widths, dimensions, memory regions and execution contracts required for code generation. The graph shall identify module initialization, pure definitions and entry points, including the traversal and execution structure on which they depend.

### 0.2 Construction from the CCS Native Frontend

CCS constructs the PHG from its native parser, type checker and Baker nanopasses.

| CCS Stage | PHG Contribution |
|-----------|------------------|
| Native Parser | Dense postorder structural skeleton, lexical scope boundaries, source ranges, canonical declaration addresses |
| Type Inference & Baker Nanopasses | Resolved NTU types, units of measure, width/range coeffects, SRTP witnesses, lifetime/escape classes, `ClefExpr` projections, synthetic elaborations, and directed hyperedges |

The implementation shall attach resolved types, SRTP witnesses, ranges, proof obligations and reachability to the graph and settle the facts required for each witness before publication. A local fact can be a node coeffect. When justification depends on several participants, the PHG shall record their incidence, premises and applicable rule as a joint hyperedge. Elaboration can also create operational nodes. An obligation hyperedge carries an analysis relation and has no executable effect. Each analysis lattice orders the information of its domain.

---

## 1. Structure and the Binary Embedding

A directed hyperedge is a triple $f = (I_f, t_f, \lambda_f)$: an ordered sequence of source occurrences $I_f = (v_1,\ldots,v_k)$, a single target node $t_f \in V$, and a hyperedge annotation $\lambda_f$. The same node may occupy more than one input position. The PHG is the tuple $(V, F, \alpha, \beta)$ where $V$ is the node set with its vertex annotation function $\alpha$ (kind, type, dimension, coeffect, layout, and lifetime annotations), $F$ is the hyperedge set, and $\beta$ assigns each hyperedge its relational annotation. Write $S_f$ for the set of nodes occurring in $I_f$ when only dependency membership is needed.

1. A binary PSG edge (structural containment or lexical reference) SHALL be represented as the degenerate hyperedge with $|I_f| = 1$.
2. Every valid PSG shall be a valid PHG under that embedding. The rules for type attachment, reachability, saturation, coeffect carriage and enrichment shall apply unchanged to binary hyperedges.
3. A hyperedge's source occurrences and their roles SHALL be enumerated at elaboration before a constraint over that relation is discharged. This establishes a finite static incidence, not a bound on the number of runtime instances or on data reachable through a participant.
4. A relation SHALL preserve source order and multiplicity unless its declared interpretation justifies a permutation or identifies repeated occurrences. Dependency scheduling MAY use $S_f$ without replacing the operational input sequence $I_f$.

Finite incidence permits obligations about those participants to be generated explicitly. It does not by itself make their propositions quantifier-free, decidable, or cheap to check. Each admitted rule SHALL specify the meaning of its obligations and the inference or verification procedure that establishes them. The procedures and their composition remain subject to the owning domain contracts ([Grade Discipline §4.1](grade-discipline.md)).

Principal measure inference, local arithmetic checks and reusable relational or system laws have distinct admitted domains and proof premises ([*Decidable by Construction*](https://arxiv.org/abs/2603.25414), §§2 and 5).

### 1.1 Logical Node Model and Physical Realization

Logically, each node $v \in V$ carries a unique dense `NodeId`, a `SemanticKind`, a `SourceRange` (or syntax origin for enriched nodes), its resolved `NativeType`, parent/scope/reference links, reachability state, settled layout/placement/escape/demand coeffects, and any resolved SRTP witness or structured intrinsic tag.

The logical fields admit different physical layouts. An implementation may use flat structure-of-arrays (SoA) columns, bitsets, pooled typed side-stores and compressed sparse row (CSR) adjacency indices if it preserves every invariant in §8.

CCS shall attach a resolved type to each node during PHG construction. During elaboration, each statically resolved type parameter (SRTP) call captures its resolved operator or member tag, argument type and concrete target witness ([`ClefExpr`](clef-expr.md)). Downstream consumers need no untyped member lookup.

The implementation shall identify intrinsic operations by structured tags (`Module`, `Operation`, category). It shall not dispatch by matching symbol names. Compiler-provided intrinsic modules include `Sys`, `Array`, `String`, `Math`, `Bits`, `Crypto`, `Lazy`, `Seq`, `Observable`, `Incremental`, `Option`, `Result`, `List`, `Map`, `Set`, `Region`, `Arena`, `Platform`, `Mmio` and `BorrowedView`. The [`Signal`, `Memo` and `Effect` constructs](reactive-signals.md), including batching, desugar to these intrinsic semantics without a separate reactive runtime library. The selected target manages active graph instances, cached state and owned subscriptions at runtime.

The platform context supplies declared representations and dimensions, alignment, platform predicates and freestanding startup descriptors. Interior numeric values carry `NTUWidth.Selected`. A hardware, ABI or atomic-carrier boundary can carry `NTUWidth.Resolved` for a declared dimension such as `Pointer` or `Register` ([NTU Types §2.1](ntu-types.md#21-width-dimensions-and-the-width-coeffect)). CCS and Baker settle every required width, representation, ABI layout and boundary contract on the PHG. Alex shall read those facts without calling a platform resolver or choosing widths during emission.

### 1.2 Semantic Node Taxonomy

Each syntax node in the structural part of the PHG belongs to one of the following semantic categories.

| Category | Kinds |
|----------|-------|
| **Bindings and Control** | `Binding` (let binding with mutability and entry-point flags), `Lambda` (parameters, body, captures), `PatternBinding` |
| **Core Expressions** | `Literal`, `VarRef`, `Application`, `TypeAnnotation` |
| **Control Flow** | `Match`, `IfThenElse`, `WhileLoop`, `ForLoop`, `ForEach`, `Sequential` |
| **Data Structures** | `TupleExpr`, `ArrayExpr`, `ListExpr`, `RecordExpr`, `UnionCase` |
| **Compiler Features** | `Intrinsic`, `TraitCall`, `PlatformBinding`, `LazyExpr`, `SeqExpr` |
| **Synthetic Enrichments** | Monotonically appended nodes (`ClosureEnv`, `EntryWrapper`, `DemandWitness`, `RegionScope`, `RangeProof`, `PartialAppWrapper`, `ContinuationFrame`, `LazyThunk`, `MatchDispatch`, `BoundsGuard`) linked to their syntax origin |

### 1.3 Emission Strategy and Module Classification

Every executable node has a settled **emission strategy** classifying how Alex witnesses it:

| Strategy | Semantics |
|----------|-----------|
| `Inline` | Emit inline at point of use |
| `SeparateFunction` | Emit as a separate function (lambdas, closures, state-machine step functions, non-inlined callables) |
| `MainPrologue` | Emit in the program's initialization prologue (explicit eager module-level bindings `let x = eager expr` and top-level `do` frontiers) |

Modules are classified into three structural roles derived from that contract:

| Role | Contents |
|------|----------|
| `ModuleInit` | Top-level bindings or effectful expressions with `MainPrologue` strategy |
| `Definitions` | Regular value, function, and type definitions (`Inline` or `SeparateFunction`) |
| `EntryPoint` | The module's declared entry point (`[<EntryPoint>]`), if any |

CCS and Baker shall determine emission strategy and module classification from the semantic and hyperedge structure of the PHG. They may materialize these facts as per-node columns or resolve them directly from settled callable descriptors, entry roots, demand and escape coeffects, and call-site incidence. Alex shall consume the settled classification without recomputing it.

---

## 2. Hyperedge Annotations

The annotation $\lambda_f$ SHALL carry a relational kind and a target-reachability bitvector, and MAY carry kind-specific fields:

| Field | Requirement |
|---|---|
| Relational kind | Required. Identifies the edge or multi-way relation: structural containment, lexical/binding reference, data/type/capture dependency, provenance/elaboration origin, geometric product, join, meet, co-location, transfer, synchronization barrier, or a declared relational operator |
| Participant roles and evidence | Identifies source positions, source provenance, required premises, and the obligation's current discharge status; a recorded relation alone is not a discharged proof |
| Reachability bitvector | Required. One bit per configured target, indicating on which targets the hyperedge is active |
| Grade fields | For geometric kinds: the grades or blade supports of all sources and the derived annotation of the target, per the composition rules of [Grade Discipline §3.4](grade-discipline.md) |
| Co-location fields | For spatial kinds: the co-location requirement, route topology, and synchronization structure over $S_f$ |

A kind-specific field SHALL be interpreted only by the analyses and pathways that declare that kind; an unrecognized kind on a target where the reachability bit is clear imposes no obligation.

---

## 3. Saturation and Enrichment

**Information saturation** derives information on the PHG in rounds. Each round propagates changes to their consumers. A query reaches closure when all its transitive dependencies have been accounted for and no enabled inference over those dependencies can add or change information. Rounds may overlap without a global barrier. The lifecycle labels `Fresh`, `Elaborated` and `Saturated` describe progress. They establish neither convergence nor a bound on the number of rounds.

The implementation shall use information saturation on a common PHG revision as the sole source of semantic conclusions for semantic analysis and the ProofKernel. It shall record the justification and dependencies of each conclusion.

The PHG shall represent enclosing structure, scope, resolved binders, definitions and uses, control paths, aliases, storage versions, effects, call targets and obligations. Dependencies shall be discoverable in both directions. They shall conservatively cover every possible target and write through indirect calls, callbacks and loop iterations.

For inference and reuse the implementation shall check the identity of resolved typed values and propositions in their binding, path, premise, effect and storage context. It shall preserve distinct obligation sites. Spelling, syntax position, allocation identity, traversal order and unchecked hash equality are insufficient evidence of identity.

The implementation shall assign corresponding obligations the same standing under capture-free renaming, transparent immutable aliases, reversal of equivalent comparisons and permutation of independent, total, pure premises or conjuncts. It shall preserve evaluation dependencies, short-circuit guards, numeric representation, overflow behavior and observable effects.

**EXAMPLE 1** The premises `require (0 <= x)` and `require (x <= y)` support `0 <= y` in either order. Following `let g = pos`, the call `g 0` carries the precondition of `pos`.

**EXAMPLE 2** A clause `ensure fun r -> r = x` preceding a local binding of `x` retains the original binder. If a callback writes a captured cell, its entry value alone does not justify a read after the call.

The following rules govern inference and closure.

1. Each inference shall identify the premises of its conclusion. It may derive a sound partial result while other facts remain pending. It shall not assume an unavailable premise, omit a required participant or use a provisional conclusion as its own evidence.
2. The implementation shall seed each inference once per distinct semantic input and merge new information idempotently. It shall fairly reschedule only inferences affected by a changed input or dependency, including a newly discovered participant. It shall not rescan the program or reconstruct settled information for each query, round or consumer.
3. The implementation shall propagate changes through mutually dependent analyses and proofs to closure before publishing a settled result. It shall use sound joins at control-flow merges and a justified fixed point or induction for cycles. Every fair schedule and partition of completed work shall produce the same conclusions.
4. Recursive components shall use a worklist or equivalent procedure with a sound convergence policy. A rule in a cycle shall not depend on prior global saturation of every participant. For a fixed finite collection of finite-height domains, monotone inflationary rules under fair scheduling reach a fixed point after finitely many successful updates. An analysis admitting infinite ascending chains shall supply a termination argument or sound acceleration policy, such as widening followed by admitted narrowing. Structural elaboration that generates nodes or rules shall have its own termination argument. No $O(|V|+|F|)$ iteration bound follows from lifecycle labels.
5. A multi-way constraint shall not be replaced by weaker pairwise projections. A decomposition may be used when its rule establishes the required preservation or sound implication and retains the original relation's provenance.

Constraint propagation can carry requirements from uses to definitions as well as facts from definitions to uses. Runtime cycles, delayed computation and dynamic matching remain subject to their operational contracts.

The implementation shall not impose discretionary limits on analysis, propagation or proof search unless explicitly configured for that invocation through an environment variable or equivalent control. This applies to limits on rounds, depth, steps, candidates, instantiations, conflicts, table capacity, memory and elapsed time.

The implementation shall diagnose a known contradiction under [Conformance §5](conformance.md). An unresolved obligation can remain pending during partial analysis. If an explicit limit, cancellation, physical exhaustion or inability to establish closure prevents determination, the implementation shall withhold the dependent results from reuse as settled and identify the cause. At commitment it shall give each affected obligation the standing `unknown` and apply the prescribed enforcement. The implementation shall reject a commitment that depends on an unknown static obligation. If reporting is impossible, it shall abort without publishing a result.

For conformance the implementation shall expose checkable evidence of the common PHG revision used by analysis, proof and projections, the changed inputs and inferences of each round, work remaining, effective resource controls and reasons for stopping. The evidence shall suffice to detect repeated evaluation of unchanged inputs and premature commitment.

**NOTE** Reuse of information established at design time is subject to the support and revision checks in §5.1.

### 3.1 The Saturation Principle and Layer Separation

CCS/Baker shall settle the semantic structure required for compilation, including synthetic constructs, on the PHG before emission. Code generation shall not synthesize semantic structure.

Diagnostics, analysis reports, proof views, erasure decisions and lowering shall be projections of the same committed PHG results. Each projection shall account for every applicable obligation at its site. A consumer shall not independently infer reachability, effects, values or obligation standings.

| Layer | Responsibility | NOT Responsible For |
|-------|----------------|---------------------|
| **CCS/Baker** | Source semantics, elaboration, saturation, numeric selection, declaration/ABI settlement, and proof premises | Target-specific emission |
| **Alex** | Passive Huet Element/Pattern/Witness composition; create typed emission operands from settled facts | Analysis, inference, semantic structure building, or repair |
| **Composer backend** | Target-specific lowering with required facts and proof correspondence preserved | Replacement source semantics |

The following phases identify the contributions to PHG construction and saturation. The dependency and closure rules of §3 govern their interaction.

```
Phase 1: Structural Graph       Native Parse Arena → dense postorder nodes, Structural edges, ScopeOwner
Phase 2: Reference Resolution   Lexical & cross-declaration Reference edges
Phase 3: Typing & Reachability  NTU/HM type attachment, measures, SRTP witnesses, Reachable bitset
Phase 4: Coeffect & Constraint  Range/width inference, escape/placement, mutability, multi-way hyperedges
Phase 5: Baker Saturation       Monotonic append of synthetic structures (closures, state machines, decision trees, regions, guards)
```

Baker nanopasses shall retain joint constraints, participants, scope and the intermediate rewrite record. SSA operands belong to the Alex emission accumulator and do not establish semantic facts on the graph.

**NOTE**  The [discussion of Baker nanopasses](/docs/internals/pipeline/baker-saturation-engine/#the-nanopass-infrastructure) illustrates elaboration and saturation.

### 3.2 Enrichment Categories and Provenance

**Enrichment** encompasses both **elaboration** (making implicit program structure explicit) and **saturation** (filling the PHG with all operational structure needed for lowering). Both append synthetic nodes monotonically without mutating source-node identity:

| Category | Purpose | Examples |
|----------|---------|----------|
| **Intrinsic Elaboration** | Materialize intrinsic operation contracts | Buffer/length extraction, system-call invocation descriptors |
| **Baker Saturation** | Decompose higher-order constructs into primitive structures | `seq { }` state machines, `lazy` thunks, closure environments, pattern-match decision trees, `List`/`Option`/`Result` combinator decompositions |

Every enriched node shall be distinguishable from source-based nodes and retain its syntax origin by a reference, provenance hyperedge or both. Multiple nodes from one elaboration step shall share the origin or hyperedge group.

### 3.3 Sequence and Continuation Saturation

Saturation establishes the explicit state and control structure of [sequences](seq-representation.md), [lazy values](lazy-representation.md) and [delimited continuations](dcont-representation.md).

**EXAMPLE** A `SeqExpr(body, captures)` becomes a continuation frame descriptor with a `StateTag`, an aligned `CurrentValue` and slots for captured and local state. Its control blocks include `Init`, `Check`, `Yield`, `PostYield`, `Done` and any guarded-yield condition. The corresponding source node for a lazy value is `LazyExpr`.

The PHG shall contain the settled state layout, slot alignment and block structure before publication. Alex shall witness these facts directly without synthesizing control or capture layouts during emission.

### 3.4 Soft-Delete Reachability

The implementation shall retain stable dense indices within a revision lineage. It shall mark deleted and unreachable nodes as unreachable, for example by clearing the corresponding bits in `Reachable`. It shall not physically delete those nodes. This preserves their identity for Huet zipper navigation, diagnostic reporting and design-time inspection.

Reachability propagates from entry points through structural and semantic edges.

1. Entry points are reachable.
2. Children of reachable nodes are reachable.
3. Definitions referenced by reachable `VarRef` nodes are reachable.
4. Type definitions and boundary contracts used by reachable nodes are reachable.

---

## 4. Constraint Discharge

Hyperedge constraints SHALL use the admitted procedures of the node-level annotation disciplines. Under the separate-discharge contract of [Grade Discipline §4.1](grade-discipline.md), a relation spanning families SHALL produce per-family obligation projections rather than a combined query. The projections SHALL retain their common participants, premises, and dependencies. Separate variable names or separate solver calls do not establish semantic independence: any fact exchanged between domains SHALL have a sound transfer rule, and a changed premise SHALL invalidate its dependents.

The owning obligation determines its theory. Dimensional equations, blade-support calculations, resource inequalities, and synchronization predicates need not use the same procedure. A finite wait-for acyclicity check can use integer rank constraints ([Synchronous RPC and Wait Classification](synchronous-rpc-liveness.md)); that certificate establishes program progress only under the wait-completeness and execution assumptions of its contract. A solver result SHALL justify the required proposition under its stated premises, not merely demonstrate a compatible assignment.

---

## 5. Emission Transport

A hyperedge is an analysis-time structure. It participates in saturation and constraint discharge; it is not a query target for code generation.

1. A hyperedge's consequence SHALL reach emission in exactly one of two forms: as saturated annotations on the nodes it governs, read as codata during lowering ([Backend Lowering Architecture §4.5](backend-lowering-architecture.md)), or as a reified annotation, an attribute set on emitted operations that a later pass consumes.
2. The emission traversal SHALL NOT query the hyperedge set. The zipper elides only what the graph has already saturated ([Closure Representation §11](closure-representation.md)); its context is positional, and every semantic fact it consumes is node-local codata or reified structure.
3. A backend pass that consumes a multi-way constraint (a partitioner consuming co-location constraints, a tile-assignment pass) SHALL consume the reified annotation, not the graph hyperedge.
4. The stage separation of [Grade Discipline §3.3.1](grade-discipline.md) applies to every hyperedge annotation: present on the PHG, read during lowering, absent from emitted MLIR except where reified deliberately under item 1.

**EXAMPLE 1** A sparse layout or storage placement is node-local codata. The co-location annotation on operations grouped by a partitioner is reified. For a $k$-ary geometric operation, CCS/Baker settles the joint premises and elaborates sparse arithmetic before publication ([Grade Discipline §5.3](grade-discipline.md)). Alex witnesses those operations using the settled local facts.

**EXAMPLE 2** For [signals and named tensors](ntu-dimensional-architecture.md#74-signal-and-named-tensor-axes-rfc-0014), Baker settles stride descriptors, tiling factors and validated hardware-axis pins as node-local codata. Tile-assignment, co-location and pipeline-stage annotations are reified under item 1. `Fidelity.PHG` carries them immutably. Alex witnesses them in portable MLIR and the target backend consumes the reified annotations.

The witness SHALL retain or establish the correspondence between each consumed fact and the operations that realize it. A later transformation SHALL preserve that correspondence through an admitted rule or re-establish the affected property. Copying an attribute alone does not meet this requirement. Static discharge may justify an executable dynamic check or protocol; it does not establish the outcome of an unknown runtime input.

### 5.1 Scoped re-evaluation and witness authorization

A compiler that reuses analysis or emitted artifacts across source changes SHALL identify the accepted checked revision to which each current judgment belongs. The revision identifier SHALL distinguish revisions within its compilation session. Region identity, artifact content identity, and an individual traversal's identity SHALL remain separately identifiable. A timestamp or content match alone SHALL NOT authorize a result for the accepted revision.

On revision the implementation shall invalidate unsupported conclusions throughout the affected dependency closure, including dependencies on removed edges and changes of configuration or context. It shall preserve unaffected information and the stable dense indices specified in §3.4. The resulting semantic conclusions shall agree with a clean analysis of the revised input.

The source analysis SHALL determine the affected semantic region from the changed facts and their complete dependencies by computing a **causal delta cone** (`ReachableDeltaCone`: `SeedRoots`, `NewlyLitNodes`, `ExtinguishedNodes`, `AffectedCone`, `RetainedReachable`) between the prior accepted hypergraph $G_0 = (V_0, F_0, \alpha_0, \beta_0)$ and the candidate hypergraph $G_1 = (V_1, F_1, \alpha_1, \beta_1)$:

1. **Reachability partition**: Let $R_0 \subseteq V_0$ and $R_1 \subseteq V_1$ denote the reachable node sets of $G_0$ and $G_1$. The reachability transition sets are $\text{NewlyLitNodes} = R_1 \setminus R_0$ (nodes newly activated in $G_1$, whether in application modules, libraries, or platform bindings) and $\text{ExtinguishedNodes} = R_0 \setminus R_1$ (nodes no longer reachable in $G_1$).
2. **Seed roots**: $\text{SeedRoots}$ shall include $\text{NewlyLitNodes}$, $\text{ExtinguishedNodes}$, every node $v \in V_0 \cap V_1$ whose local structural, type, or intrinsic annotation $\alpha_1(v)$ differs from $\alpha_0(v)$, every target node $v \in V_0 \cap V_1$ whose incoming hyperedge multiset $\{f \mid t_f = v\}$ in $(F_1, \beta_1)$ differs from $(F_0, \beta_0)$ (targets of added, removed, or modified hyperedges), every node $u \in V_0 \cap V_1$ whose local structural links or outgoing referenced definitions differ between $G_0$ and $G_1$, any declaration root added to or removed from the root set, and the participants affected by changes in compilation configuration or context.
3. **Directed causal closure ($\text{AffectedCone}$)**: Invalidation SHALL propagate forward from $\text{SeedRoots} \cap V_1$ through $G_1$ along directed causal dependencies:
   - for each active hyperedge $f = (I_f, t_f, \lambda_f) \in F_1$ with source set $S_f$, from every premise or input participant $s \in S_f$ to the constrained target or obligation subject $t_f$ ($s \to t_f$);
   - for each cross-declaration value, type, intrinsic, or binding reference, from the referenced definition $d$ to the referencing site $u$ ($d \to u$); and
   - within a single non-container declaration, across structural parent–child containment.

   The closure includes newly reachable subgraphs and dependencies on types, numeric carriers, ranges, escape classifications and proof premises. An unchanged shared definition or platform representation descriptor shall not propagate invalidation backward from one modified consumer into unrelated consumers.
4. **Retained reachable complement**: $\text{RetainedReachable} = R_1 \setminus \text{AffectedCone}$ comprises all reachable nodes in $G_1$ outside the causal delta cone, partitioning $R_1$ with $\text{AffectedCone}$.

These dependencies SHALL include the participants of joint constraints, consumed rule and declaration identities, and any collection membership or absence on which a judgment relies. Adding a previously absent participant SHALL invalidate dependent conclusions. Where precise support is unavailable, the compiler SHALL conservatively re-evaluate the complete owning analysis region. Dependency propagation SHALL account for effects, captures, inferred type and dimension instances, representations, layout, and proof premises whenever they support the affected judgment.

**Cutoff soundness.** Every value used as a compilation or proof cutoff shall be computed from and account for every dependency of the exact state its downstream readers consume. Cross-revision region, participant, and obligation-support identities shall use deterministic canonical declaration addresses, such as `module:M/binding:f/ordinal`; per-check `NodeId`s, elaboration identifiers, and source line or column offsets shall not serve as those identities.

The following distinct digests SHALL account for their respective consumed state:

1. `CallableInterfaceDigest` covers signature `TypeIdentity`, parameter and return `ValueRepresentation`, `PassBy` ABI and alignment, escape and arena summaries, and the callable contract boundary. Cross-declaration callers depend on this digest. A body-only edit of a non-inlined, non-specialized callee with an unchanged digest SHALL cut off downstream caller re-elaboration and re-witnessing; changes to representation, `PassBy`, escape, or contract premises SHALL propagate along $d \to u$ to their consumers.
2. `SemanticRealizationDigest` covers the region body, referenced `CallableInterfaceDigest`s, and scoped `TypeIdentity` representations. It is invariant under shifts of `SourceRange` diagnostic coordinates and documentation trivia. This invariance excludes literals or values in the region body produced by any construct whose expanded value depends on its source location (such as `__LINE__`, `__SOURCE_FILE__`, or `__SOURCE_DIRECTORY__`); changes to those expanded values are semantic edits that update this digest and, when participating in an obligation, `CanonicalProofSupportDigest`. It governs selective Baker cone saturation and Alex witnessing on every target leg.
3. `CanonicalProofSupportDigest` covers the normalized proof support described by structured `ProofSupportCoverage`. Coverage SHALL classify support as `Local`, `Shared`, `Global`, or `Unclassified`, over canonical participants and the relevant closed-world censuses, including `NumericInterface`, `PlatformLayout`, `PlatformSpace`, `BoundaryAbsence`, and `DomainUniqueness`. `Unclassified` SHALL NOT claim empty support; unavailable precise support SHALL cause conservative re-evaluation. This digest governs proof-verdict reuse across design time, build time, and artifact validation. Non-vacuity (`SAT(H)`) SHALL remain distinct from discharge (`UNSAT(H /\ not C)`).

Equal `CanonicalProofSupportDigest`s or equal `SemanticRealizationDigest`s across revisions SHALL require byte-identical normalized obligation premises, participant bindings, selected carrier representations, and solver queries (`PremiseBreak = 0`) for the corresponding consumed state. A discrepancy SHALL be diagnosed as a compiler integrity violation; stale state SHALL NOT be reused.

Mutual-reference cutoff units SHALL couple each mutually recursive declaration group (`let rec ... and ...`, `type ... and ...`, and `module ... and ...`; see [Namespaces and Modules](namespaces-and-modules.md)). Source files compile in strict project `sources` order and top-to-bottom within each file; declarations in a mutually recursive group SHALL be invalidated and evaluated together when their coupled premises change.

Differential compilation comprises compiler and language-server delta-cone propagation, region segmentation, selective witnessing, ThinLTO and backend artifact reuse, and persisted proof reuse across all backend targets. The `Incremental<'T>` intrinsic specifies runtime and host demand-driven reactive dataflow lowered into target execution plans; it does not define these compiler mechanics. Design time, build time, and artifact validation are verification **phases**, distinct from Framework **Tiers 1–4**.

PHG nodes and Baker saturation nanopasses (`Range`, `NumericCarrier`, `Escape`, `Obligation`, and `Boundary`) SHALL evaluate joint multi-source hyperedges as pure, stateless functions scoped to one revision's reachable `AffectedCone`. They SHALL NOT be wrapped in stateful per-declaration `RowCheck` or `EnvNode` reactive cells, or in cross-revision node-level `shareCache`. Cross-revision reuse SHALL occur exclusively at fingerprinted region and canonical proof-support boundaries under this section.

After the required elaboration and saturation, the source analysis SHALL supply the witness with an authorized collection of scopes. Each scope SHALL identify its checked revision, actual source occurrences and traversal context, settled boundary contracts, and the artifacts it replaces or retires. The whole checked program MAY be one such scope. A Huet zipper SHALL navigate those authorized occurrences while preserving their context. Scope selection and dependency closure remain source-analysis responsibilities; emission SHALL obey §5's transport rules within each scope.

A changed dependency structure MAY split or merge regions. The replacement account SHALL cover every affected definition, storage allocation, and activation owner, including objects removed by the new partition. Reuse SHALL require validation of the reused artifact's consumed premises and boundary contracts against the accepted revision. This requirement applies to semantic dependencies introduced by specialization, inlining, or proof discharge as well as dependencies represented by retained calls. Equal physical signatures alone SHALL NOT justify reuse of a changed semantic contract.

The compiler SHALL publish diagnostics and executable artifacts only under the revision authorization governing their claimed source state. Superseded work SHALL NOT replace the accepted result. Reused content MAY originate in an older revision when its complete support has been revalidated for the accepted one. For live execution, replacement and retirement SHALL preserve the admitted lifetime and activation contracts of code and storage still in use.

Applied elaborations and proof transformations SHALL retain the correspondence between their source participants and current results through invalidation and replacement. Historical evidence SHALL remain distinguishable from current premises and executable roots. Artifact projections MAY omit inactive material only while preserving the correspondence required for the claims they expose.

### 5.2 Design-Time Observation and Authority Revocation

Design-time and language-server hosts shall project settled PHG revisions into immutable plain-data snapshots containing diagnostics, hover views, canonical-address symbol-use intervals, and obligation summaries ([Interactive Development](interactive-development.md)). At rest, hosts shall release live PHG working buffers, union-find cells, and mutable elaboration structures. Documentation hover text from `///` comments may be projected directly from parsed syntax without semantic re-saturation.

A superseding source edit SHALL immediately revoke proof and execution authority for the superseded revision under §5.1. During an in-flight check, read-only `hover`, `definition`, and `references` queries MAY map positions across unchanged declarations only through a fail-closed `PositionMap`. It SHALL refuse mapping for any edited declaration, indentation change, module-header shift, `#if` directive change, or lexical carry-state change. Mapped navigation SHALL NOT confer proof or execution authority.

### 5.3 Traversal Patterns

CCS/Baker supports structural pre-order, structural post-order, dependency-ordered (`foldWithLambdaPreBind`: definitions before uses), and control-flow region (`foldWithSCFRegions`) traversals over the PHG to establish semantic dependencies and admitted control structure. Alex navigates the authorized settled occurrences through its Huet zipper and composes Elements, Patterns, and Witnesses in that context.

---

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
| Product bit-packing (`LayoutKind.BitPacked`) — declaration-local field enclosures, bit-slice bijection, and target carrier coverage | `QF_LIA` declaration-local field enclosures + `QF_BV` non-overlapping bit-slice bijection and carrier coverage ($W \le \text{Register}$ or exact FPGA `i<W>`); transported as node-local codata (`RecLayout`/`RecBitFld`) | [Width Inference §3.1](width-inference.md#31-compositional-product-bit-packing-layoutkindbitpacked); [Special Attributes and Types](special-attributes-and-types.md) |
| Columnar table layout (Inferred `StructOfArrays`) — immutable `View`/`ReadOnlyView`/`array` column handles of a `struct` record | Tier 1: `QF_LIA` / e-graph shared-length equivalence class (`(K + 1)`-word canonical descriptor); Tier 2: DMM storage-root / non-overlapping-interval disjointness + alignment (`arena.backingAlign`), transported as node-local codata and reified backend-leg attributes | [Access Kinds](access-kinds.md); [Memory Regions](memory-regions.md); [Type Definitions](type-definitions.md) |

---

## 7. Coeffect Analysis

**Coeffect analysis** computes node-local or graph-indexed semantic codata to inform lowering decisions without creating new syntax nodes or changing the graph of computations.

| Aspect | Enrichment | Coeffect Analysis |
|--------|------------|-------------------|
| **Creates nodes** | Yes (monotonically appended) | No |
| **Modifies graph topology** | Adds synthetic structure | No |
| **Output** | Enriched PHG | Settled node-local codata / side-stores |
| **Purpose** | Implement semantics | Inform lowering and verification |

CCS and Baker shall establish each coeffect from all required participants, including structure generated by elaboration. Nanopass recipes retain those dependencies through fan-out and fold-in and reconsider dependent facts when premises change. Elaboration and analysis may interact under their admitted convergence policies. Required unresolved facts prevent witnessing under §3.

### 7.1 Standard Coeffect Analyses

- **Binding, Demand, and Storage Identity**: Binding identity, demand class (`Pure`, `Eager`, `Deferred`, `Effectful`, `Boundary`), def-use relationships, and mutable storage identity (retained as source occurrences and joint premises — never preassigned MLIR SSA names).
- **Mutability and Access Kinds**: Identification of addressed mutable bindings, loop-modified variables, module-level mutable state, and read/write access discipline ([Access Kinds](access-kinds.md)).
- **Yield State and Pattern Binding**: Continuation state counts, yield points, captured state slots, and decision-tree match binding scopes.
- **Escape and Lifetime Classification**: Classification of every value against the lifetime/escape lattice and placement target (`Register`, `Stack`, `StaticData`, `Arena`, `Heap`) under [Closure Representation §3.3](closure-representation.md) and [Memory Regions](memory-regions.md).
- **Platform Binding Resolution**: Target symbol, calling convention, and boundary contract resolution ([Platform Bindings](platform-bindings.md), [FFI Boundary](ffi-boundary.md)), computed once before emission.

### 7.2 Carried-Property Coeffects Index

Several chapters define properties that ride the PHG as coeffects and are committed at target binding:

| Coeffect | Specified in |
|---|---|
| Region reachability | [Memory Regions](memory-regions.md), [Grade Discipline §4.1](grade-discipline.md) |
| Access discipline | [Access Kinds](access-kinds.md) |
| Width | [Width Inference](width-inference.md) |
| Representation selection and rounding | [Numeric Selection](numeric-selection.md), [Rounding](rounding.md) |
| Static-basis tensor support and symmetry $(\beta, \sim)$, packed slot layout | [Grade Discipline §9](grade-discipline.md#9-static-basis-tensor-symmetry-and-qf_bv-sparsity-packing-rfc-0013) |
| Axis extents, settled stride permutations, tiling factors, hardware-axis pins | [NTU Dimensional Architecture §7.4](ntu-dimensional-architecture.md#74-signal-and-named-tensor-axes-rfc-0014) |
| Durability (`survives-power-loss`, `atomic-write`, `sealed`) | [Modular Blob Storage §7](modular-blob-storage.md) |
| Chained, replayable | [Namespace Storage §5](namespace-storage.md) |

The graph shall retain the proof obligations for each required property carried by a coeffect ([Modular Blob Storage §5.2](modular-blob-storage.md)). [Conformance](conformance.md) governs their discharge.

Reuse of a checked theorem instance shall depend on its actual participants, semantic interpretation and surviving premises ([*Decidable by Construction*](https://arxiv.org/abs/2603.25414), §§5 and 6.5).

### 7.3 Demand-Driven Computation and the Control-Flow / Dataflow Pivot

Coeffect analyses should be demand-driven, and across differential revisions ($G_0 \to G_1$) saturation analyses shall be pure functions of the PHG and the active `ReachableDeltaCone` (§5.1). Saturation passes shall evaluate over `AffectedCone` while preserving validated facts on `RetainedReachable`, and shall not retain cross-revision mutable state that bypasses hyperedge incidence.

The implementation may realize a computation as imperative control flow, such as a `seq` state machine, or as dataflow or vectorized target operations. Each realization shall preserve the source semantics.

### 7.4 Vectorized Contract, Theorem, and Bitset Side-Stores

For a structure-of-arrays layout (§1.1), the PHG header and side-stores carry the following five structures under the immutability requirements for structure-of-arrays storage (`PHG001`–`PHG003`).

1. **O(1) contract-free fast-path flag (`PHG_HAS_CONTRACTS`):** Set during PHG construction iff the module contains any contract or proof node. When `PHG_HAS_CONTRACTS = 0` and `PHG_OB_CNT = 0`, contract checking skips in O(1) with zero heap allocations.
2. **T4 lowering-preservation bitmask (`PHG_T4_FLAGS`):** Carries `PHG_T4_BRANCHLESS` (constant-time non-interference verified via `Trace.ensureSameBranches` / `Trace.ensureSameMemoryAddresses`) and `PHG_T4_NO_FASTMATH` (numerical refinement or probabilistic privacy verified via `Proof.atMost` / `Distribution.ensureDivergenceAtMost`) as reified attributes into emission (§8, item 11).
3. **Columnar SoA theorem store (`PhgTheoremStore`):** Stores verified theorem certificates (`THM_STRIDE = 8` contiguous columns keyed by `(thmId, premiseFp, bodyFp)`), scanned via 4-wide `Simd.matchEq4` + `Bits.ctz` without per-query allocation; any premise or body fingerprint change invalidates reuse automatically.
4. **SIMD-padded bitsets and scans (`PhgBitset`, `PhgSimdScan`):** Reachability, worklist, and closed-set constraint bitsets pad word counts to multiples of 4 (`phgBitsetWords n % 4 = 0`, `phgBitsetWords n * 64 >= n`) so bulk set union/intersection/difference (`Simd.or4`, `Simd.and4`, `phgBitsetAndNot4`), bit-iteration (`Bits.ctz`), and 4-lane column matching (`Simd.matchEq4`, `Bits.popcount`) execute without scalar fallback loops while preserving dense SoA soft-delete indexing.
5. **O(1) closed-set fast-path flag and immutable side-store (`PHG_HAS_CLOSED_SETS`, `PhgClosedSetStore`):** Set during PHG construction iff the module declares closed-set constraints or static type matches ([Closed-Set Type Constraints and Static Type Matching §5.5](closed-set-type-constraints.md)), skipping closed-set saturation in O(1) when `0` while keeping ephemeral elaboration scratch bitsets released at rest (§5.2).

---

## 8. Normative Requirements and Invariants

The following invariants and requirements SHALL hold for any valid saturated PHG:

1. Every valid PSG shall be a valid PHG under the $|I_f| = 1$ embedding. The PSG rules shall apply unchanged to binary hyperedges.
2. **Node identity and structural consistency**: Each `NodeId` identifies exactly one node; parent/child structural edges are acyclic and consistent with lexical scope ownership; syntax nodes and monotonically appended enrichment nodes remain distinguishable with preserved provenance.
3. **Type and strategy completeness**: Every node SHALL have a resolved `NativeType` attached during construction, structured intrinsic metadata where applicable, and a settled emission strategy / module classification prior to witnessing.
4. **Reachability closure and soft-delete**: Unreachable nodes SHALL be marked rather than physically deleted; if node $A$ is reachable and references $B$ (value, type, or boundary contract), $B$ SHALL be reachable; entry points SHALL be consistently marked.
5. **Synthetic completeness and witness readiness**: All constructs requiring runtime structure (closures, continuations/sequences, lazy thunks, pattern-match decision trees, regions, bounds guards) SHALL be saturated prior to emission; code generators SHALL NOT synthesize semantic structure during emission.
6. **Enumerated occurrences**: A hyperedge SHALL retain the enumerated positions, roles, order, and multiplicity required by its interpretation.
7. **Sound inference**: Every conclusion SHALL have its required premises; unresolved participants SHALL NOT become assumed facts. Sound partial inference is permitted.
8. **Convergence and readiness**: Each admitted analysis and structural elaboration SHALL provide the convergence or termination policy required by §3. Pending required facts SHALL prevent the dependent compilation commitment.
9. **No weakening**: Decomposition SHALL preserve the required joint conclusion and provenance under a justified rule.
10. **Per-family discharge**: A hyperedge spanning solver families SHALL retain coherent premises through separate per-family projections; exchanges between domains SHALL obey sound transfer rules.
11. **Emission transport**: A hyperedge's consequence SHALL reach emission only as saturated node-local codata or as a reified annotation (an attribute set on emitted operations); the emission traversal SHALL NOT query the hyperedge set; a backend pass SHALL consume reified annotations only.
12. **Diagnosis**: A contradiction or a required unresolved obligation at commitment SHALL be diagnosed under [Conformance §5](conformance.md). An admitted dynamic check SHALL retain its specified runtime success and failure behavior.
13. **Scoped preservation**: Reuse, causal delta-cone invalidation, design-time snapshot projection, and scoped witnessing across source revisions SHALL obey §5's dependency, authorization, revocation, replacement, and provenance requirements.
14. **Cutoff integrity and purity**: Cutoffs, canonical addresses, digest separation, mutual-reference SCC coupling, `PremiseBreak = 0`, and the exclusion of reactive cells and cross-revision node caches SHALL obey §5.1.

---

## 9. Related Chapters

- [Grade Discipline](grade-discipline.md), the annotation disciplines whose multi-way composition rules ride hyperedges
- [Backend Lowering Architecture](backend-lowering-architecture.md), carrier realization and the target pathways
- [Closure Representation](closure-representation.md) and [Delimited Continuation Representation](dcont-representation.md), flat environment and continuation frame saturation contracts
- [Synchronous RPC and Wait Classification](synchronous-rpc-liveness.md), the wait-for relation whose tuples are hyperedge instances
- [Interactive Development](interactive-development.md), design-time snapshot projection and proof-view authorization
- [Conformance](conformance.md), the diagnostic and preservation obligations hyperedge discharge inherits

## References

- Haynes, H. (2026). [*The Program Hypergraph: Multi-Way Relational Structure for Geometric Algebra, Spatial Compute, and Physics-Aware Compilation*](https://arxiv.org/abs/2603.17627), §2 — the binary PSG ($|I_f| = 1$), ordered multi-source participants, joint obligations, saturation, and transport of established facts through lowering.
- Haynes, H. (2026). [*Decidable by Construction*](https://arxiv.org/abs/2603.25414), §§2, 5 and 6.5 — principal measure inference, separately discharged domains, and checked theorem reuse under surviving premises.
- Haynes, H. (2026). [*Coexponential Exploration in the Clef Programming Language*](https://arxiv.org/abs/2610.12911), §§1.2, 8 and 10.3–10.7 — joint invocation, endpoint, wait and storage relationships; compatible proof transport; and conditional differential reuse over a complete dependency graph.
- Haynes, H. (2026). *Dimensional Type Systems and Deterministic Memory Management.* (DTS+DMM.)
- Karypis, G., Kumar, V. (2000). Multilevel k-way hypergraph partitioning. *VLSI Design 11(3)*.
