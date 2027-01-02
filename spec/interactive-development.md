---
title: "Interactive Development"
weight: 680
category: Compiler
status: normative
---

This chapter specifies native interactive Clef execution, script files, session
state, and integration with development tooling.

## Overview

Interactive development keeps the compiler available for repeated submissions,
inspection and native invocation. Clef source has the same type, effect,
lifetime and target requirements whether submitted interactively or compiled
ahead of time.

| Name | Role |
|---|---|
| `.clef` | Clef implementation source, compiled through CCS and Composer. |
| `.clefx` | Clef script file. |
| `clefx` | Clef interactive CLI. |

Clef has no separate signature-file extension. Module signatures are declared
inline ([Namespace and Module Signatures](namespace-and-module-signatures.md)).

## Semantic Requirements

1. **One semantic pipeline.** CCS and Baker perform source admission,
   construction, saturation and proof checking. Composer and Alex witness the
   resulting graph under the ordinary target and lowering contracts.
2. **Native execution.** Interactive Clef behavior comes from the admitted
   native code.
3. **Versioned observations.** Types, graphs, proofs, artifacts and execution
   results retain their source, compiler-generation and target identities.
4. **Shared authority.** Editors and other clients consume the same
   compiler-owned facts and session contract.
5. **Comparable behavior.** For an admitted computation, interactive and AOT
   execution shall agree under equivalent inputs and initialization.

## Clef Interactive (clefx)

### Invocation

The interactive CLI is named `clefx`.

### Session Model

A session identifies its source submissions, selected project and dependencies,
target, compiler generation, checked definitions, evidence and native execution
products. Session-visible results shall distinguish checking from execution.
A checked declaration alone establishes neither completed initialization nor
the existence of a native value.

- A submission and any derived result retain the revision and origin needed to
  distinguish current state from stale work.
- Changed source, dependencies, target or compiler implementation invalidate the
  products that depend on them. Reuse requires valid provenance for every
  dependency.
- Required unresolved premises remain explicit at the computation's commitment
  boundary. Native invocation requires those premises to be established.
- Shared clients shall select their session and target explicitly.

A session shall define the behavior of binding and type redefinition, references
retained by earlier code, submission commitment, and recovery after partial
execution failure for each operation it admits. It shall reject an operation
whose required session semantics it cannot provide.

### Execution Model

The native interactive pathway is:

```clef
Clef source
  -> CCS and Baker
  -> versioned semantic graph and required evidence
  -> Alex witnesses
  -> admitted MLIR
  -> LLVM JIT
  -> native invocation
```

The [backend lowering contract](backend-lowering-architecture.md) applies at the
same boundaries as in AOT compilation. The implementation shall use native code for interactive execution. It shall not substitute an interpreter or hybrid execution mode.

A .NET or FSI host may execute the compiler implementation and inspect its data.
The host's evaluation and value representations do not define Clef semantics.
The session contract does not require a particular actor or process topology.

## Script Files

### File Extension

Clef script files use the `.clefx` extension. A Clef script uses Clef source and
semantics through the native compilation pipeline.

### Script Structure

A script contains declarations and expressions. Script admission and execution
shall preserve source identity, dependency resolution and initialization order.
Repeated loading and effect replay are subject to the same checking, lifetime
and invalidation requirements as other session operations.

### Script Directives

Script directives (`#r` and `#load`) are subject to the ordinary compiler,
project, lockfile, and lifetime contracts defined in
[Packaging, Workspaces, and Dependency Resolution §6.4](packaging-and-dependency-resolution.md#64-interactive-scripts-clefx-and-lockfile-binding).
Scripts resolve source packages through the same `clef.workspace.toml`,
`clef.lock` (`version = 1`), local path, verified git, and ClefPak admission
pipeline used by `.fidproj` projects (`#r "lock: ..."`, `#r "workspace: ..."`,
`#r "path: ..."`, `#r "git: ..."`, `#r "clefpak: ..."`). Managed assembly-loading
directives (such as `#r "nuget: ..."` or `.dll` references) are rejected and do
not resolve Clef dependencies.

### Shebang Support

The lexer treats a leading shebang as a comment, as described in
[Lexical Analysis](lexical-analysis.md#shebang).

## Memory Model in Interactive Mode

Native interactive values follow the ordinary
[lifetime](closure-representation.md) and
[memory-region](memory-regions.md) contracts, including ownership, region,
representation and target-admission requirements.

Retained values require an explicit storage lifetime and an admitted host/native
boundary. Reset, unloading or replacing code shall account for live values,
closures and external references that depend on that code or storage. The
session shall not expose invalidated native storage as a valid value.

## Platform Targeting

Types, widths, layouts, extern bindings and evidence come from the selected
target's declarations. The host's .NET types and ABI do not choose Clef layouts.
Native invocation requires a compatible, explicitly selected execution
environment and its admitted boundary contracts.

Changing target invalidates target-dependent compiler, proof and execution
products.

## Value Display Without Runtime Reflection

Native value presentation shall use compiler-known type and layout information
and an admitted representation/lifetime boundary. Clef does not provide a
universal [`obj` container](native-type-mappings.md#the-universal-base-type-obj-is-not-available) or runtime reflection. The ordinary [formatting contracts](expressions.md#printf-formats) apply.

Formatting shall not require repeated evaluation of the computation.

## Tooling Architecture

Composer provides the compiler/execution service. CCS supplies semantic facts.
Lattice and other clients present those facts through [versioned projections](/docs/tooling/clef-editor-integration/#versioned-editor-results)
with the source, compiler-generation and target identities of the underlying
observations.

When a source edit advances an interactive or design-time session from accepted
revision $G_0$ to candidate revision $G_1$:

1. **Causal Delta Cone**: The compiler SHALL determine the `ReachableDeltaCone`
   ([Program Hypergraph §5.1](program-hypergraph.md#51-scoped-re-evaluation-and-witness-authorization)),
   identifying `SeedRoots`, `NewlyLitNodes`, `ExtinguishedNodes`, `AffectedCone`,
   and `RetainedReachable`.
2. **Cone-Scoped Re-evaluation**: Saturation and proof-discharge analyses SHALL
   re-evaluate affected judgments over `AffectedCone`, retaining previously
   established judgments and proof certificates on `RetainedReachable` only
   where their complete support remains valid in $G_1$.
3. **Revision-Authorized Projections**: Client and execution projections SHALL
   publish updated semantic facts, diagnostics, proof statuses, and executable
   replacements for `AffectedCone` and retire observations for `ExtinguishedNodes`
   under the revision identity of $G_1$.

**NOTE**  In the Fidelity toolchain, edits settled across a debounce interval trigger `PhgScopeDelta` in CCS and Baker. Hover, [access-kind](access-kinds.md) permissions and proof projections update over `AffectedCone`. When execution or hot module replacement is demanded, Alex witnesses the affected scopes and Composer links them against retained realization segments.

### Editor Snapshot & Proof-View Protocol (`experimental.clefProofs.version = 1`)

Any editor service or LSP adapter presenting Clef semantic facts and proof
evidence shall implement the following protocol.

1. **Immutable Frozen Snapshots & Immediate Invalidation.** An edit to any open
   source file, `.fidproj` manifest, platform declaration, or transitive
   dependency atomically increments the session-local `checkGeneration` and
   immediately invalidates the current snapshot and proof cache. Published
   snapshots SHALL freeze display values (UTF-16 positions, resolved ranges,
   inferred dimensions, settled access masks, and effective vs. original
   diagnostic severities) and SHALL NOT expose mutable compiler cells or
   invent source positions by parsing error text.
2. **Stale-Generation Rejection (`ContentModified`).** Any request referencing a
   superseded `checkGeneration` SHALL be rejected with LSP `ContentModified`
   (`-32801`) and SHALL NOT overwrite a newer snapshot or update displayed
   proof evidence. Caller cancellation remains cancellation, never a verdict.
3. **Single-Authority Proof Discharge.** Editor servers SHALL NOT invoke an
   independent SMT solver or synthesize verdicts. Every proof verdict SHALL come
   verbatim from CCS/Baker's staged discharge (`SAT(¬C_i)` → participant
   relevance → `SAT(H)` → `UNSAT(H ∧ ¬C)`) and carry its explicit stage receipts
   (`premiseChecks`, `nonVacuity`, `evidence`) alongside the compiler assembly
   SHA-256 `compilerIdentity`, nullable `smtLib`/`queryHash` (null when
   `missingPremises` is non-empty), and `phase: "source"` (explicitly stating
   that design-time source discharge does not certify native lowering
   preservation).
4. **Six-State Display Classification.** Editor clients SHALL classify CCS's
   typed discharge verdict strictly via the following total mapping (vacuous,
   pending, undecided, or error-blocked obligations SHALL NOT promote to
   `proved`):

| Display State | CCS Typed Verdict |
|---|---|
| `proved` | `Proved`: every clause is falsifiable, premises are satisfiable, and `H ∧ ¬C` is `unsat` |
| `refuted` | `Refuted`: counterexample exists (`sat`) |
| `vacuous` | `VacuousPremises`, `ValidWithoutPremises`, or `IgnoresParticipants` |
| `pending` | `Pending`: missing source premises named in `blockers` |
| `unknown` | `Undecided`: solver failed, returned unexpected output, or exceeded budget |
| `not-dispatched` | Compiler errors prevented discharge for the current snapshot |

5. **Versioned Protocol Endpoints.** Conforming proof-aware editor servers
   expose:
   - `clef/proofs`: returns `{ textDocument, checkGeneration, compilerIdentity, obligations }` for an open document at its current version.
   - `clef/proofsChanged`: notifies clients on invalidation (check start) and refresh (check completion).
   - `clef/programInitialization`: read-only versioned query over startup graph projections, keeping declared storage intent and proved writable authority as distinct fields.
6. **UTF-16 Positions, `Clef.Core` Documentation Projection, and Targeted Diagnostics.**
   - All LSP character offsets (`publishDiagnostics`, `hover`, `definition`, `documentSymbol`, `semanticTokens`, `signatureHelp`, `codeAction`) **SHALL** be encoded in UTF-16 code units (BMP = 1, supplementary UTF-8 scalar = 2).
   - The service shall include standard prelude signatures and documentation from the installed `Clef.Core` package alongside user declarations in hover, dot-completion and `textDocument/signatureHelp`. The structured hover payload `clefDoc` shall include parameter documentation only for parameters tagged `@param`. For `let literal`, hover shall display constant values of types `int`, `bool`, `char`, `float` and `string`.
   - Qualified access to a non-existent member of an in-scope module (`Mod.missing`) **SHALL** anchor a single `CCS0039` diagnostic on the missing member rather than cascading onto the module identifier.

### Mechanized Verification

`ClefSpec.Phg.EditorRevision` relates snapshot invalidation to generation changes (`on_edit_bumps_gen_and_invalidates`, `edit_invalidates_old_and_new_queries`). Committing a check preserves well-formedness (`commit_check_preserves_wf`). A superseded commit is rejected (`superseded_commit_rejected`) and a stale query returns `ContentModified` (`stale_query_returns_content_modified`). The six-state display classification preserves the compiler's proof verdict (`editor_proof_verdict_sound`). `ClefSpec.EndToEnd.WorkspaceBridge` combines the revision and proof-view properties in `editor_revision_and_proof_view_sound`.

## Package Management Integration

Interactive dependencies shall participate in the ordinary project/dependency
identity, checking and invalidation contracts. A package-loading directive shall
not bypass those contracts.

## Tooling Integration

Editor evaluation and shared client observations use the same session
authority. Clients shall distinguish source diagnostics from execution results.

## Interoperability

Native interactive calls retain the ordinary
[FFI boundary](ffi-boundary.md) requirements, including source declarations,
target ABI, ownership and lifetime. JIT linking shall preserve these requirements
and the evidence on which admission depends.

## Diagnostics

Interactive clients shall distinguish source diagnostics, unresolved premises,
unsupported session operations, stale observations, target incompatibility and
execution failures.

## Grammar

Clef source within submissions follows the ordinary language grammar.
