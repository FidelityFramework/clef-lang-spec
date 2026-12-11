---
title: "Program Hypergraph"
weight: 300
category: Representation
status: normative
---

The **Program Hypergraph (PHG)** is the unified intermediate representation produced by CCS (Clef Compiler Service) and Baker. It carries semantic structure, resolved types, coeffects, and multi-way relational constraints from type checking and saturation through to code generation, preserving the meaning of Clef programs in a form suitable for native compilation.

## 0. Architectural Heritage and the PSG Spine

The PHG generalizes the binary **Program Semantic Graph (PSG)** with explicit directed hyperedges of arbitrary source arity. A relation retains the participants of a joint requirement: buffers sharing a capacity budget, the ordered operands of a geometric operation, or mesh elements sharing a boundary. A binary graph can encode the same relation using a relation node and role-labelled links; ordered hyperedges make that identity direct and available to the analyses that need it. Pairwise equality of locations already establishes a common location; checking whether all buffers fit there additionally requires their joint resource constraint.

> **Why the PSG terminology and arXiv paper are not vestigial.** Readers encountering [*The Program Hypergraph*](https://arxiv.org/abs/2603.17627) or earlier references to the **Program Semantic Graph (PSG)** may misinterpret the binary PSG as a retired predecessor replaced by a separate graph format. It is not. The PSG is the **structural and semantic spine** of the PHG — specifically, the single-source specialization ($|I_f| = 1$) consisting of semantic nodes, structural containment, lexical def-use references, resolved types, and node-local codata. The hypergraph does not discard that spine; it extends it directly with directed multi-source hyperedges ($|I_f| \ge 1$) that express multi-participant relations, saturation provenance, joint constraints, and causal dependency cones over the same node universe. Every valid binary PSG is a valid PHG under the $|I_f| = 1$ embedding, and every discipline of the spine applies unchanged to binary hyperedges.

### 0.1 Nanopass Heritage

The PHG draws on the **nanopass** tradition established in Standard ML and Scheme compiler research. Where traditional compilers make large, monolithic transformations between representations, nanopass architecture decomposes compilation into many small, single-purpose passes, each doing one thing well.

This heritage distinguishes Clef from legacy managed-runtime compiler architectures built around CLR reflection and runtime metadata. The PHG preserves semantic information directly through to native code generation, carrying design-time facts about types, widths, dimensions, memory regions, and execution contracts that a managed runtime would otherwise defer to runtime checks.

**Key insight**: Traversal and execution structure are themselves semantic facts. What executes during module initialization, what constitutes a pure definition, and what serves as an entry point flow through the pipeline as first-class semantic data on the graph.

### 0.2 Construction from the CCS Native Frontend

CCS constructs the PHG directly from its own native parser, type checker, and Baker nanopasses:

| CCS Stage | PHG Contribution |
|-----------|------------------|
| Native Parser | Dense postorder structural skeleton, lexical scope boundaries, source ranges, canonical declaration addresses |
| Type Inference & Baker Nanopasses | Resolved NTU types, units of measure, width/range coeffects, SRTP witnesses, lifetime/escape classes, `ClefExpr` projections, synthetic elaborations, and directed hyperedges |

All semantic facts — including SRTP resolution, range intervals, proof obligations, and reachability — are attached directly to the graph and settled prior to witnessing. A local fact may remain a node coeffect; when its justification depends on several participants, the PHG retains that incidence, the premises, and the applicable rule as a joint hyperedge. Elaboration can construct operational nodes as well as analysis relations — these are different roles within one graph (an obligation hyperedge is not an executable instruction). The lattice used by an analysis orders its information, not the graph's topology.

---

## 1. Structure and the Binary Spine

A directed hyperedge is a triple $f = (I_f, t_f, \lambda_f)$: an ordered sequence of source occurrences $I_f = (v_1,\ldots,v_k)$, a single target node $t_f \in V$, and a hyperedge annotation $\lambda_f$. The same node may occupy more than one input position. The PHG is the tuple $(V, F, \alpha, \beta)$ where $V$ is the node set with its vertex annotation function $\alpha$ (kind, type, dimension, coeffect, layout, and lifetime annotations), $F$ is the hyperedge set, and $\beta$ assigns each hyperedge its relational annotation. Write $S_f$ for the set of nodes occurring in $I_f$ when only dependency membership is needed.

1. A binary PSG edge (structural containment or lexical reference) SHALL be represented as the degenerate hyperedge with $|I_f| = 1$.
2. Every valid binary semantic graph (PSG spine) SHALL be a valid PHG under that embedding, and every spine discipline of this specification (type attachment, reachability, saturation, coeffect carriage, enrichment) SHALL apply without modification when restricted to binary hyperedges.
3. A hyperedge's source occurrences and their roles SHALL be enumerated at elaboration before a constraint over that relation is discharged. This establishes a finite static incidence, not a bound on the number of runtime instances or on data reachable through a participant.
4. A relation SHALL preserve source order and multiplicity unless its declared interpretation justifies a permutation or identifies repeated occurrences. Dependency scheduling MAY use $S_f$ without replacing the operational input sequence $I_f$.

Finite incidence permits obligations about those participants to be generated explicitly. It does not by itself make their propositions quantifier-free, decidable, or cheap to check. Each admitted rule SHALL specify the meaning of its obligations and the inference or verification procedure that establishes them. The procedures and their composition remain subject to the owning domain contracts ([Grade Discipline §4.1](grade-discipline.md)).

[*Decidable by Construction*](https://arxiv.org/abs/2603.25414), §§2 and 5, develops the research distinction behind this requirement: principal measure inference, local arithmetic checks and reusable relational or system laws have different admitted domains and proof premises. Recording their participants together supports composition without supplying a universal decision procedure.

### 1.1 Logical Node Model and Physical Realization

Logically, each node $v \in V$ carries a unique dense `NodeId`, a `SemanticKind`, a `SourceRange` (or syntax origin for enriched nodes), its resolved `NativeType`, parent/scope/reference links, reachability state, settled layout/placement/escape/demand coeffects, and any resolved SRTP witness or structured intrinsic tag.

This specification defines the **normative logical contract** of those fields, not a mandatory heap object layout. A conforming implementation MAY realize the PHG as flat Struct-of-Arrays (SoA) dense columns, bitsets, pooled typed side-stores, and Compressed Sparse Row (CSR) adjacency indices rather than boxed records or hash maps, provided every logical invariant in §8 holds.

**Type attachment (NORMATIVE):** Resolved types SHALL be attached to nodes during PHG construction, not post-hoc, so every downstream pass observes complete type information from node creation.

**SRTP witness resolution:** Statically resolved type parameter (SRTP) calls capture their resolved operator/member tag, argument type, and concrete target witness during CCS elaboration ([`ClefExpr`](clef-expr.md)), eliminating untyped member lookup downstream.

**Structured intrinsic dispatch (NORMATIVE):** Intrinsic operations SHALL be identified by structured intrinsic tags (`Module`, `Operation`, category) rather than string matching on symbol names. Compiler-provided intrinsic modules include `Sys`, `Array`, `String`, `Math`, `Bits`, `Crypto`, `Lazy`, `Seq`, `Observable`, `Incremental`, `Option`, `Result`, `List`, `Map`, `Set`, `Region`, `Arena`, `Platform`, `Mmio`, and `BorrowedView`. The [`Signal`/`Memo`/`Effect` surface](reactive-signals.md), including batching, desugars to these intrinsic semantics rather than dispatching to a separate reactive runtime library; active graph instances, cached state, and owned subscriptions remain runtime responsibilities of the selected target.

**Platform context:** Target-dependent widths (`NTUWidth.Fixed` vs `NTUWidth.Resolved` over `WidthDimension.Pointer`, `WidthDimension.Register`, etc. — see [NTU Types](ntu-types.md)), alignment, platform predicates, and freestanding startup descriptors are supplied by the platform context. CCS/Baker resolves the selected platform's declared dimensions and settles every required width, representation, ABI layout, and boundary contract on the PHG; Alex reads those settled facts without calling a platform resolver or choosing widths during emission.

### 1.2 Semantic Node Taxonomy

Each syntax node in the PHG spine belongs to one of the following semantic categories:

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

**NORMATIVE:** Emission strategy and module classification SHALL be determined upstream by CCS/Baker from the PHG's semantic and hyperedge structure (whether materialized as explicit per-node columns or resolved directly from settled callable descriptors, entry roots, demand/escape coeffects, and call-site incidence). Alex SHALL observe the settled classification passively without recomputing it.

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

Saturation applies admitted elaboration and analysis rules until the facts required by a demanded compilation boundary are established. Each analysis has its own information domain and transfer rules. Lifecycle labels such as Fresh, Elaborated, and Saturated summarize progress; they do not supply the domain's convergence proof or a complexity bound.

1. An inference rule SHALL identify the premises required for each conclusion. It MAY derive a sound partial result while other facts remain pending, but SHALL NOT assume an unavailable premise or omit a participant required by that conclusion. Changed premises SHALL cause dependent conclusions to be reconsidered or invalidated.
2. Recursive analysis components SHALL use a worklist or an equivalent procedure with a sound convergence policy for their domains. Requiring every participant to be globally saturated before any rule can run SHALL NOT substitute for handling an inference cycle.
3. For a fixed finite collection of finite-height annotation domains, monotone inflationary rules with fair scheduling reach a fixed point after finitely many successful updates. An analysis with an infinite ascending chain SHALL provide a separate termination argument or sound acceleration policy, such as widening followed by an admitted narrowing procedure. Structural elaboration that generates further nodes or rules also requires its own termination argument. No $O(|V|+|F|)$ iteration bound follows from lifecycle labels alone.
4. A known contradiction SHALL be diagnosed under [Conformance §5](conformance.md). An unsupported, cancelled, timed-out, or otherwise unresolved required obligation SHALL remain pending during partial analysis and SHALL prevent the commitment that relies on it. Quiescence of an incomplete graph is not witness readiness.
5. A multi-way constraint SHALL NOT be replaced by weaker pairwise projections. A decomposition is permitted when its declared rule establishes the required preservation or sound implication and retains the original relation's provenance.

Constraint propagation may carry requirements from uses toward definitions as well as facts toward uses. This analysis-time direction does not reverse runtime effects or solve an arbitrary recursively defined value. Any admitted runtime cycle, delayed computation, or dynamic matching operation requires its own operational contract and realization.

### 3.1 The Saturation Principle and Layer Separation

**NORMATIVE:** CCS/Baker SHALL saturate the PHG with all semantic structure required for compilation, including synthetic constructs not directly expressed in source code, so that code generation performs no structure synthesis during emission.

| Layer | Responsibility | NOT Responsible For |
|-------|----------------|---------------------|
| **CCS/Baker** | Source semantics, elaboration, saturation, numeric selection, declaration/ABI settlement, and proof premises | Target-specific emission |
| **Alex** | Passive Huet Element/Pattern/Witness composition; create typed emission operands from settled facts | Analysis, inference, semantic structure building, or repair |
| **Composer backend** | Target-specific lowering with required facts and proof correspondence preserved | Replacement source semantics |

PHG construction and saturation proceed through clean nanopass phases:

```
Phase 1: Structural Spine       Native Parse Arena → dense postorder nodes, Structural edges, ScopeOwner
Phase 2: Reference Resolution   Lexical & cross-declaration Reference edges
Phase 3: Typing & Reachability  NTU/HM type attachment, measures, SRTP witnesses, Reachable bitset
Phase 4: Coeffect & Constraint  Range/width inference, escape/placement, mutability, multi-way hyperedges
Phase 5: Baker Saturation       Monotonic append of synthetic structures (closures, state machines, decision trees, regions, guards)
```

Baker nanopass ingredients and recipes retain joint constraints, participants, scope, and the intermediate rewrite record. SSA operands belong to Alex's emission accumulator and do not establish semantic facts on the graph.

### 3.2 Enrichment Categories and Provenance

**Enrichment** encompasses both **elaboration** (making implicit program structure explicit) and **saturation** (filling the PHG with all operational structure needed for lowering). Both append synthetic nodes monotonically without mutating source-node identity:

| Category | Purpose | Examples |
|----------|---------|----------|
| **Intrinsic Elaboration** | Materialize intrinsic operation contracts | Buffer/length extraction, system-call invocation descriptors |
| **Baker Saturation** | Decompose higher-order constructs into primitive structures | `seq { }` state machines, `lazy` thunks, closure environments, pattern-match decision trees, `List`/`Option`/`Result` combinator decompositions |

**NORMATIVE:** Every enriched node SHALL be distinguishable from source-based nodes and SHALL retain provenance linking it to its triggering syntax origin (via a syntax-origin reference and/or provenance hyperedge). Multiple nodes produced by the same elaboration step SHALL share that origin or hyperedge group so tooling can group synthetic expansions, support source-vs-synthesized debugging, and verify semantic preservation.

### 3.3 Sequence and Continuation Saturation

For `seq { }` expressions (and related continuation-bearing constructs such as `lazy` and delimited continuations), saturation transforms high-level expressions into explicit [state machine and continuation frame structures](seq-representation.md):

- **Pre-saturation**: `SeqExpr(body, captures)` (or `LazyExpr`)
- **Post-saturation**: Explicit continuation frame descriptor (`StateTag`, aligned `CurrentValue` and captured/local slots) and explicit control blocks (`Init`, `Check`, `Yield`, `PostYield`, `Done`, and any guarded-yield condition).

Because state layout, slot alignment, and block structure are settled on the PHG before publication, Alex witnesses the continuation directly without synthesizing control or capture layouts during emission.

### 3.4 Soft-Delete Reachability

**NORMATIVE:** Unreachable nodes SHALL be marked unreachable (e.g. cleared in the `Reachable` bitset), not physically deleted from the PHG.

Preserving unreachable nodes keeps node identities stable for Huet zipper navigation, diagnostic reporting, and design-time inspection. Reachability flows from entry points through structural and semantic edges:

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

> **Clef Note**: The two forms of item 1 are one rule with two carriers. Node-local codata carries settled consequences such as a sparse layout or storage placement. Reification carries an annotation a backend pass must still consume, such as the co-location annotation on the operations a partitioner groups. CCS/Baker elaborates a $k$-ary geometric operation's sparse arithmetic and settles its joint premises before publication ([Grade Discipline §5.3](grade-discipline.md)). Alex witnesses the resulting operations and reads their settled local facts. It does not enumerate the hyperedge's participants or derive a layout or arithmetic construction during emission.

> **Clef Note (axis layout, RFC 0014)**: For signals and named tensors ([NTU Dimensional Architecture §7.4](ntu-dimensional-architecture.md#74-signal-and-named-tensor-axes-rfc-0014)), Baker settles stride descriptors, tiling factors, and validated hardware-axis pins before publication. It attaches them as node-local codata, with tile-assignment, co-location, and pipeline-stage annotations reified deliberately under item 1. `Fidelity.PHG` carries them immutably. Alex witnesses them into admitted portable MLIR without deriving a layout, and target backends consume the reified annotations, not the hyperedges.

The witness SHALL retain or establish the correspondence between each consumed fact and the operations that realize it. A later transformation SHALL preserve that correspondence through an admitted rule or re-establish the affected property. Copying an attribute alone does not meet this requirement. Static discharge may justify an executable dynamic check or protocol; it does not establish the outcome of an unknown runtime input.

### 5.1 Scoped re-evaluation and witness authorization

A compiler that reuses analysis or emitted artifacts across source changes SHALL identify the accepted checked revision to which each current judgment belongs. The revision identifier SHALL distinguish revisions within its compilation session. Region identity, artifact content identity, and an individual traversal's identity SHALL remain separately identifiable. A timestamp or content match alone SHALL NOT authorize a result for the accepted revision.

The source analysis SHALL determine the affected semantic region from the changed facts and their complete dependencies by computing a **causal delta cone** (`ReachableDeltaCone`: `SeedRoots`, `NewlyLitNodes`, `ExtinguishedNodes`, `AffectedCone`, `RetainedReachable`) between the prior accepted hypergraph $G_0 = (V_0, F_0, \alpha_0, \beta_0)$ and the candidate hypergraph $G_1 = (V_1, F_1, \alpha_1, \beta_1)$:

1. **Reachability partition**: Let $R_0 \subseteq V_0$ and $R_1 \subseteq V_1$ denote the reachable node sets of $G_0$ and $G_1$. The reachability transition sets are $\text{NewlyLitNodes} = R_1 \setminus R_0$ (nodes newly activated in $G_1$, whether in application modules, libraries, or platform bindings) and $\text{ExtinguishedNodes} = R_0 \setminus R_1$ (nodes no longer reachable in $G_1$).
2. **Seed roots**: $\text{SeedRoots}$ SHALL include $\text{NewlyLitNodes}$, $\text{ExtinguishedNodes}$, every node $v \in V_0 \cap V_1$ whose local structural, type, or intrinsic annotation $\alpha_1(v)$ differs from $\alpha_0(v)$, every target node $v \in V_0 \cap V_1$ whose incoming hyperedge multiset $\{f \mid t_f = v\}$ in $(F_1, \beta_1)$ differs from $(F_0, \beta_0)$ (targets of added, removed, or modified hyperedges), every node $u \in V_0 \cap V_1$ whose local structural links or outgoing referenced definitions differ between $G_0$ and $G_1$, and any declaration root added to or removed from the root set.
3. **Directed causal closure ($\text{AffectedCone}$)**: Invalidation SHALL propagate forward from $\text{SeedRoots} \cap V_1$ through $G_1$ along directed causal dependencies:
   - for each active hyperedge $f = (I_f, t_f, \lambda_f) \in F_1$ with source set $S_f$, from every premise or input participant $s \in S_f$ to the constrained target or obligation subject $t_f$ ($s \to t_f$);
   - for each cross-declaration value, type, intrinsic, or binding reference, from the referenced definition $d$ to the referencing site $u$ ($d \to u$); and
   - within a single non-container declaration, across structural parent–child containment.

   This directed closure captures type and numeric-carrier cascades (for example, changing a binding's type from an integer to a floating-point representation invalidating its `NumericCarrier` edge and cascading into downstream arithmetic and conversion sites), range and escape cascades, proof-premise invalidation, and newly reachable subgraphs ($\text{NewlyLitNodes}$). Because causal propagation is directed ($s \to t_f$ and $d \to u$), an unchanged shared definition or platform representation descriptor SHALL NOT propagate invalidation backward from one modified consumer into unrelated consumers.
4. **Retained reachable complement**: $\text{RetainedReachable} = R_1 \setminus \text{AffectedCone}$ comprises all reachable nodes in $G_1$ outside the causal delta cone, partitioning $R_1$ with $\text{AffectedCone}$.

These dependencies SHALL include the participants of joint constraints, consumed rule and declaration identities, and any collection membership or absence on which a judgment relies. Adding a previously absent participant SHALL invalidate dependent conclusions. Where precise support is unavailable, the compiler SHALL conservatively re-evaluate the complete owning analysis region. Dependency propagation SHALL account for effects, captures, inferred type and dimension instances, representations, layout, and proof premises whenever they support the affected judgment.

**Cutoff soundness (`CUTOFF-SOUNDNESS-D1`).** Every value used as a compilation or proof cutoff SHALL be computed from and account for every dependency of the exact state its downstream readers consume. Cross-revision region, participant, and obligation-support identities SHALL use deterministic canonical declaration addresses, such as `module:M/binding:f/ordinal`; per-check `NodeId`s, elaboration identifiers, and source line or column offsets SHALL NOT serve as those identities.

The following distinct digests SHALL account for their respective consumed state:

1. `CallableInterfaceDigest` covers signature `TypeIdentity`, parameter and return `ValueRepresentation`, `PassBy` ABI and alignment, escape and arena summaries, and the callable contract boundary. Cross-declaration callers depend on this digest. A body-only edit of a non-inlined, non-specialized callee with an unchanged digest SHALL cut off downstream caller re-elaboration and re-witnessing; changes to representation, `PassBy`, escape, or contract premises SHALL propagate along $d \to u$ to their consumers.
2. `SemanticRealizationDigest` covers the region body, referenced `CallableInterfaceDigest`s, and scoped `TypeIdentity` representations. It is invariant under shifts of `SourceRange` diagnostic coordinates and documentation trivia. This invariance excludes literals or values in the region body produced by any construct whose expanded value depends on its source location (such as `__LINE__`, `__SOURCE_FILE__`, or `__SOURCE_DIRECTORY__`); changes to those expanded values are semantic edits that update this digest and, when participating in an obligation, `CanonicalProofSupportDigest`. It governs selective Baker cone saturation and Alex witnessing on every target leg (`DIFFERENTIAL-EVERY-TARGET`).
3. `CanonicalProofSupportDigest` covers the normalized proof support described by structured `ProofSupportCoverage`. Coverage SHALL classify support as `Local`, `Shared`, `Global`, or `Unclassified`, over canonical participants and the relevant closed-world censuses, including `NumericInterface`, `PlatformLayout`, `PlatformSpace`, `BoundaryAbsence`, and `DomainUniqueness`. `Unclassified` SHALL NOT claim empty support; unavailable precise support SHALL cause conservative re-evaluation. This digest governs proof-verdict reuse across design time, build time, and artifact validation. Non-vacuity (`SAT(H)`) SHALL remain distinct from discharge (`UNSAT(H /\ not C)`).

Equal `CanonicalProofSupportDigest`s or equal `SemanticRealizationDigest`s across revisions SHALL require byte-identical normalized obligation premises, participant bindings, selected carrier representations, and solver queries (`PremiseBreak = 0`) for the corresponding consumed state. A discrepancy SHALL be diagnosed as a compiler integrity violation; stale state SHALL NOT be reused.

Mutual-reference cutoff units SHALL couple each strongly connected component (SCC) of mutually referencing module, type, or value declarations resolved by CCS's syntactic dependency analysis. As specified in [Namespaces and Modules](namespaces-and-modules.md), this analysis requires no `let rec`, `and`, `module rec`, or `namespace rec` keywords. The declarations in such a component SHALL be invalidated and evaluated together when their coupled premises change.

Under `TERMS-DIFFERENTIAL-INCREMENTAL`, differential compilation comprises compiler and language-server delta-cone propagation, region segmentation, selective witnessing, ThinLTO and backend artifact reuse, and persisted proof reuse across all backend targets. The `Incremental<'T>` intrinsic specifies runtime and host demand-driven reactive dataflow lowered into target execution plans; it does not define these compiler mechanics. Design time, build time, and artifact validation are verification **phases**, distinct from Framework **Tiers 1–4**.

PHG nodes and Baker saturation nanopasses (`Range`, `NumericCarrier`, `Escape`, `Obligation`, and `Boundary`) SHALL evaluate joint multi-source hyperedges as pure, stateless functions scoped to one revision's reachable `AffectedCone`. They SHALL NOT be wrapped in stateful per-declaration `RowCheck` or `EnvNode` reactive cells, or in cross-revision node-level `shareCache`. Cross-revision reuse SHALL occur exclusively at fingerprinted region and canonical proof-support boundaries under this section.

After the required elaboration and saturation, the source analysis SHALL supply the witness with an authorized collection of scopes. Each scope SHALL identify its checked revision, actual source occurrences and traversal context, settled boundary contracts, and the artifacts it replaces or retires. The whole checked program MAY be one such scope. A Huet zipper SHALL navigate those authorized occurrences while preserving their context. Scope selection and dependency closure remain source-analysis responsibilities; emission SHALL obey §5's transport rules within each scope.

A changed dependency structure MAY split or merge regions. The replacement account SHALL cover every affected definition, storage allocation, and activation owner, including objects removed by the new partition. Reuse SHALL require validation of the reused artifact's consumed premises and boundary contracts against the accepted revision. This requirement applies to semantic dependencies introduced by specialization, inlining, or proof discharge as well as dependencies represented by retained calls. Equal physical signatures alone SHALL NOT justify reuse of a changed semantic contract.

The compiler SHALL publish diagnostics and executable artifacts only under the revision authorization governing their claimed source state. Superseded work SHALL NOT replace the accepted result. Reused content MAY originate in an older revision when its complete support has been revalidated for the accepted one. For live execution, replacement and retirement SHALL preserve the admitted lifetime and activation contracts of code and storage still in use.

Applied elaborations and proof transformations SHALL retain the correspondence between their source participants and current results through invalidation and replacement. Historical evidence SHALL remain distinguishable from current premises and executable roots. Artifact projections MAY omit inactive material only while preserving the correspondence required for the claims they expose.

### 5.2 Design-Time Observation and Authority Revocation

Under `EDITOR-PLAIN-SNAPSHOT`, design-time and language-server hosts SHALL project settled PHG revisions into immutable plain-data snapshots containing diagnostics, hover views, canonical-address symbol-use intervals, and obligation summaries ([Interactive Development](interactive-development.md)). At rest, hosts SHALL release live PHG working buffers, union-find cells, and mutable elaboration structures. Documentation hover text from `///` comments MAY be projected directly from parsed syntax without semantic re-saturation.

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

**Coeffect analysis** computes node-local or graph-indexed semantic codata to inform lowering decisions without creating new syntax nodes or mutating the computational spine:

| Aspect | Enrichment | Coeffect Analysis |
|--------|------------|-------------------|
| **Creates nodes** | Yes (monotonically appended) | No |
| **Modifies spine topology** | Adds synthetic structure | No |
| **Output** | Enriched PHG | Settled node-local codata / side-stores |
| **Purpose** | Implement semantics | Inform lowering and verification |

**NORMATIVE:** CCS/Baker SHALL establish each coeffect from all of its required participants, including structure generated by elaboration. Nanopass recipes retain those dependencies through fan-out/fold-in and reconsider dependent facts when their premises change. Elaboration and analysis may interact under their admitted convergence policies; required unresolved facts prevent witnessing under §3.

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

Where a coeffect carries a property this specification requires, proof obligations over that property ride the graph with it ([Modular Blob Storage §5.2](modular-blob-storage.md)), and discharge is governed by [Conformance](conformance.md).

The research account in [*Decidable by Construction*](https://arxiv.org/abs/2603.25414), §§5 and 6.5, connects these carried facts to automatic procedure dispatch and reuse of checked theorem instances. Reuse depends on the actual participants, semantic interpretation, and surviving premises; a stored result does not establish its applicability to a changed graph.

### 7.3 Demand-Driven Computation and the Control-Flow / Dataflow Pivot

**NORMATIVE:** Coeffect analyses SHOULD be demand-driven ("only pay for what you use"), and across differential revisions ($G_0 \to G_1$) saturation analyses SHALL be pure functions of the PHG and the active `ReachableDeltaCone` (§5.1). Saturation passes SHALL evaluate over `AffectedCone` while preserving validated facts on `RetainedReachable`, and SHALL NOT retain cross-revision mutable state that bypasses hyperedge incidence.

Coeffect analysis enables the **control-flow / dataflow pivot**: declarative, compositional Clef source lowers cleanly to either imperative control-flow (e.g. a `seq` state machine) or dataflow/vectorized target operations while preserving exact source semantics.

### 7.4 Vectorized Contract, Theorem, and Bitset Side-Stores

To keep contract verification zero-overhead on contract-free modules and vectorized on proof-heavy modules while preserving pure SoA immutability (`PHG001`–`PHG003`), the PHG header and side-stores carry four canonical structures:

1. **O(1) contract-free fast-path flag (`PHG_HAS_CONTRACTS`):** Set during PHG construction iff the module contains any contract or proof node. When `PHG_HAS_CONTRACTS = 0` and `PHG_OB_CNT = 0`, contract checking skips in O(1) with zero heap allocations.
2. **T4 lowering-preservation bitmask (`PHG_T4_FLAGS`):** Carries `PHG_T4_BRANCHLESS` (constant-time non-interference verified via `Trace.ensureSameBranches` / `Trace.ensureSameMemoryAddresses`) and `PHG_T4_NO_FASTMATH` (numerical refinement or probabilistic privacy verified via `Proof.atMost` / `Distribution.ensureDivergenceAtMost`) as reified attributes into emission (§8.11).
3. **Columnar SoA theorem store (`PhgTheoremStore`):** Stores verified theorem certificates (`THM_STRIDE = 8` contiguous columns keyed by `(thmId, premiseFp, bodyFp)`), scanned via 4-wide `Simd.matchEq4` + `Bits.ctz` without per-query allocation; any premise or body fingerprint change invalidates reuse automatically.
4. **SIMD-padded bitsets and scans (`PhgBitset`, `PhgSimdScan`):** Reachability, worklist, and closed-set constraint bitsets pad word counts to multiples of 4 (`phgBitsetWords n % 4 = 0`, `phgBitsetWords n * 64 >= n`) so bulk set union/intersection/difference (`Simd.or4`, `Simd.and4`, `phgBitsetAndNot4`), bit-iteration (`Bits.ctz`), and 4-lane column matching (`Simd.matchEq4`, `Bits.popcount`) execute without scalar fallback loops while preserving dense SoA soft-delete indexing.
5. **O(1) closed-set fast-path flag and immutable side-store (`PHG_HAS_CLOSED_SETS`, `PhgClosedSetStore`):** Set during PHG construction iff the module declares closed-set constraints or static type matches ([Closed-Set Type Constraints and Static Type Matching §5.5](closed-set-type-constraints.md)), skipping closed-set saturation in O(1) when `0` while keeping ephemeral elaboration scratch bitsets released at rest (§5.2).

---

## 8. Normative Requirements and Invariants

The following invariants and requirements SHALL hold for any valid saturated PHG:

1. **Spine embedding**: Every valid binary PSG spine SHALL be a valid PHG under the $|I_f| = 1$ embedding, with all spine disciplines applying unchanged to binary hyperedges.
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

- Haynes, H. (2026). [*The Program Hypergraph: Multi-Way Relational Structure for Geometric Algebra, Spatial Compute, and Physics-Aware Compilation*](https://arxiv.org/abs/2603.17627), §2 — the PSG binary spine ($|I_f| = 1$), ordered multi-source participants, joint obligations, saturation, and transport of established facts through lowering.
- Haynes, H. (2026). [*Decidable by Construction*](https://arxiv.org/abs/2603.25414), §§2, 5 and 6.5 — principal measure inference, separately discharged domains, and checked theorem reuse under surviving premises.
- Haynes, H. (2026). [*Coexponential Exploration in the Clef Programming Language*](https://arxiv.org/abs/2610.12911), §§1.2, 8 and 10.3–10.7 — joint invocation, endpoint, wait and storage relationships; compatible proof transport; and conditional differential reuse over a complete dependency graph.
- Haynes, H. (2026). *Dimensional Type Systems and Deterministic Memory Management.* (DTS+DMM.)
- Karypis, G., Kumar, V. (2000). Multilevel k-way hypergraph partitioning. *VLSI Design 11(3)*.
