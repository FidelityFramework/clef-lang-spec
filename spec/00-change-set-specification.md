---
title: "Specification Change-Set Format, Integrity Formulas, and Rendering"
weight: 2
category: Process
status: normative
description: "Process-normative specification of Clef's change-set spine format, relational integrity formulas, diagnostic code registry, and dual-view rendering."
aliases:
  - /spec/draft/change-process-management/
  - /spec/draft/front-matter/
  - /spec/draft/introduction/
  - /spec/draft/normative-references/
  - /spec/draft/terms-and-definitions/
---

> **Process-normative specification.** This document specifies the authoritative change-set format (`spine/`), the relational integrity formulas verified over every change set (`spine/checks/`), the persistent compiler diagnostic registry (`spine/diagnostics-registry.json`), and the deterministic rendering pipeline into the human-readable specification (`spec/`) and internal compiler contract matrix (`matrix/`).

## 1. Repository Architecture and Single Source of Truth

The Clef language specification is maintained as a sequence of ordered, relational Markdown **change sets** in `spine/`. Every rendered chapter and verification table is deterministically derived from `spine/` — never hand-edited out of sync.

| Directory | Role | Mutability |
|---|---|---|
| `spine/` | Authoritative ordered change sets (`0001`–`NNNN`), `withdrawn/` records, `diagnostics-registry.json`, `checks/*.sql`, and this format specification (`FORMAT.md`) | Authored & reviewed |
| `spec/` | Rendered human-readable normative specification (concept-first prose with numbered clause/paragraph anchors, YAML front matter, `Catalog.json`, and anchored `diagnostics-catalog.md`) | Generated from `spine/` |
| `matrix/` | Rendered internal compiler & verification view (grammar, vocabulary tables, conformance matrices linked 1-to-1 to `spec/` anchors, bi-directional diagnostics indexes, and `diagnostics-table.json`) | Generated from `spine/` |
| `scripts/` | Verification, diagnostic synchronization, and dual-view rendering F# scripts (`SpineLib.fsx`, `check-spine.fsx`, `sync-diagnostics.fsx`, `render-chapter.fsx`) | Tooling |
| `theories/`, `extract/`, `Build/` | Mechanized Rocq 9.1 proofs, verified extraction runners, and CI verification harness (`build.ps1 ci`) | Authored & verified |
| `archive/` | Historical pre-spine specification prose (`archive/spec/`), legacy RFCs (`archive/rfcs/`), and rationale notes (`archive/rationale/`) | Read-only historical archive |

### 1.1 Absence-Is-Omission Discipline (Invariant 8)

The spine SHALL enter only constructs, terms, grammar productions, rules, and diagnostics that exist in Clef. A feature that is dropped, retired, or deliberately omitted from Clef receives **zero** term, rule, grammar production, or diagnostic in active change sets; its rejection is recorded solely in narrative prose or in `spine/withdrawn/`.

---

## 2. Change-Set Files and Lifecycle

### 2.1 File Naming and Ordering

Each active change set resides at `spine/NNNN-slug.md`, where:
- `NNNN` is a four-digit zero-padded positive decimal sequence integer (`seq`), strictly increasing in dependency order; and
- `slug` is a lowercase ASCII hyphen-separated topic identifier (`[a-z0-9-]+`).

Withdrawn change sets are moved to `spine/withdrawn/NNNN-slug.md` (preserving decision history while excluding their blocks from `spine/[0-9][0-9][0-9][0-9]-*.md` globs).

### 2.2 Front Matter and Narrative Sections

Each change-set file begins with YAML front matter:

```yaml
---
key: spine-0001
title: Spine 1: short topic description
track: rfc
status: draft
---
```

Above the fenced entry blocks, each change set contains a human-readable `## Summary` section recording:
1. Decision provenance line (`**Decided YYYY-MM-DD:** ...` quoting the design authority's ruling and noting the alternative considered, plus `**Changed YYYY-MM-DD:** ...` whenever a later decided set amends an earlier file).
2. Scope overview, ASCII structure tree, and source provenance.
3. Structured summary tables (`What the set says`, `In a program`, `What follows, with no rule here`).
4. Numbered judgment calls, the alternative(s) weighed, deferred items (`Left to later sets`), and any historical chapter discrepancies observed.

Narrative prose above the fenced blocks is **informative**; all normative entities live strictly inside `:::add` and `:::relate` blocks.

---

## 3. Formal Grammar of Change-Set Blocks

Every active change-set file is tokenized for top-level fenced blocks matching the line-anchored grammar:

```ebnf
block            := add-block | relate-block
add-block        := ':::add{' attr-list '}' nl body nl ':::' nl
relate-block     := ':::relate{' attr-list '}' nl ':::' nl
attr-list        := attr ( ws+ attr )*
attr             := attr-name '=' ( bare-value | '"' quoted-value '"' )
attr-name        := [a-z_]+
bare-value       := [A-Za-z0-9._\-:,]+
key              := prefix '.' segment ( '.' segment )*
segment          := [a-zA-Z0-9][a-zA-Z0-9\-]*
cross-ref        := '[' visible-text '][' key ']'
```

Parsers SHALL accept both LF (`\n`) and CRLF (`\r\n`) line endings (`(?sm)^:::(\w+)\{([^}]*)\}[ \t]*\r?\n(.*?)^:::[ \t]*\r?$`).

### 3.1 Entity Kinds and Key Namespaces (`:::add`)

| `kind` | Key Prefix | Required Attributes | Optional Attributes | Body Structure |
|---|---|---|---|---|
| `chapter` | `ch.` | `key`, `kind` | `after` | `# Title` + intro paragraph |
| `section` | `sec.` | `key`, `kind`, `parent` (`ch.*`) | `after` | `# Title` + intro paragraph |
| `term` | `term.` | `key`, `kind`, `parent` (`sec.*`, `term.*`, or `kw.*`) | `after`, `forms` | `# surface term` + definition |
| `construct` | `kw.` | `key`, `kind`, `parent` (`ch.*`) | `after` | `# syntax` + description |
| `grammar` | `gram.` | `key`, `kind`, `parent` (`sec.*`) | `after`, `subject` | `<lhs> := <rhs>` EBNF production |
| `rule` | `rule.` | `key`, `kind`, `parent`, `keyword`, `binds` | `after`, `subject`, `outcome`, `cond`, `raises`, `no_diag` | Single normative sentence containing `keyword` verbatim |
| `diagnostic` | `diag.` | `key`, `kind`, `parent` (`sec.*` or `ch.*`), `code` | `after` | `# Title` + diagnostic explanation |

### 3.2 Relation Blocks (`:::relate`)

A `:::relate` block declares a directed edge between two existing entries:

```markdown
:::relate{from=rule.specific kind=exception_to to=rule.general}
:::
```

- `from` and `to` SHALL name keys defined in sets with sequence number `<= rel.seq`.
- `kind=exception_to` records that `from` carves out a normative exception to `to`.

### 3.3 Normative Mutations

`:::alter` is not part of the active schema. When a later decision amends an earlier entry, the target change-set file is edited directly, a dated `**Changed YYYY-MM-DD:**` note citing the amending set is added, and all integrity checks are re-run.

---

## 4. Relational Integrity Formulas (11 Mandatory Checks)

Let $E$ be the set of all `:::add` entries extracted from `spine/[0-9][0-9][0-9][0-9]-*.md`, with attributes `(seq, key, kind, keyword, parent, subject, outcome, raises, binds, no_diag, conds, body)`, let $R$ be the set of all `:::relate` edges `(seq, src, kind, dst)`, and let $\text{Refs}(e)$ be the union of all `[...][k]` cross-reference targets in `e.body` together with non-empty values of `{e.parent, e.subject, e.outcome, e.raises, e.binds} ∪ e.conds`.

Every change-set suite is valid if and only if **all 11 relational formulas** (implemented in `spine/checks/10-spine-check.sql` and `spine/checks/17-enforcement-table.sql`) return **0 violation rows**:

1. **Party binding (`I1`):** Every rule binds an existing party directly under `term.party`:
   $$\forall r \in E.\ r.\text{kind} = \text{rule} \implies \exists p \in E.\ p.\text{key} = r.\text{binds} \land p.\text{parent} = \texttt{term.party}$$
2. **Diagnostic accountability (`I2`):** Every mandatory rule (`SHALL` or `SHALL NOT`) binding `program`, `project`, or `platform-description` specifies either `raises=diag.*` or an explicit `no_diag="..."` justification:
   $$\forall r \in E.\ (r.\text{kind} = \text{rule} \land r.\text{keyword} \in \{\texttt{SHALL}, \texttt{SHALL NOT}\} \land r.\text{binds} \in \{\texttt{program}, \texttt{project}, \texttt{platform-description}\}) \implies (r.\text{raises} \neq \varepsilon \lor r.\text{no\_diag} \neq \varepsilon)$$
3. **Referential closure (`I3`):** Every referenced key exists in $E$:
   $$\forall e \in E.\ \forall k \in \text{Refs}(e).\ \exists t \in E.\ t.\text{key} = k$$
4. **Acyclic sequence order / no forward references (`I4`):** No entry references a key introduced in a strictly later change set:
   $$\forall e \in E.\ \forall k \in \text{Refs}(e).\ \forall t \in E.\ (t.\text{key} = k \implies t.\text{seq} \le e.\text{seq})$$
5. **Relation endpoint existence (`I5`):** Both endpoints of every `:::relate` edge exist at or before the edge's set:
   $$\forall \rho \in R.\ (\exists a \in E.\ a.\text{key} = \rho.\text{src} \land a.\text{seq} \le \rho.\text{seq}) \land (\exists b \in E.\ b.\text{key} = \rho.\text{dst} \land b.\text{seq} \le \rho.\text{seq})$$
6. **Global key uniqueness (`I6`):** No two `:::add` blocks share a key:
   $$\forall e_1, e_2 \in E.\ e_1.\text{key} = e_2.\text{key} \implies e_1 = e_2$$
7. **RFC 2119 keyword hygiene (`I7`):** Every `rule` body contains its declared `keyword` (`SHALL`, `SHALL NOT`, `SHOULD`, `SHOULD NOT`, or `MAY`) **exact match once**, and no non-rule block body contains uppercase `SHALL`, `SHOULD`, or `MAY`:
   $$\forall e \in E.\ (e.\text{kind} = \text{rule} \implies \text{KW}(e.\text{body}) = [e.\text{keyword}]) \land (e.\text{kind} \neq \text{rule} \implies \text{KW}(e.\text{body}) = [])$$
8. **Hierarchical term parentage (`I8`):** Every sub-term whose parent is a `term.*` has `parent` equal to its `key` with the final `.segment` stripped:
   $$\forall t \in E.\ (t.\text{kind} = \text{term} \land t.\text{parent} \text{ starts with } \texttt{term.}) \implies t.\text{parent} = \text{stripLastSegment}(t.\text{key})$$
9. **Grammar key and nonterminal closure (`I9`):** Every `grammar` block has `key = 'gram.' + lhs`, and every lowercase nonterminal `nt` appearing on its RHS outside quoted literals, character classes, and Unicode classes has a defining `gram.<nt>` in a set with `seq <= g.seq`.
10. **No orphan term subtrees (`I10`):** Every top-level term tree is referenced by at least one entry outside its own subtree.
11. **Enforcement matrix consistency (`I11`):** In the derived `(enforcement class, proof standing, policy)` disposition table (`17-enforcement-table.sql`), no cell both accepts and rejects under the same policy.

---

## 5. Automated Compiler Diagnostic Code Registry

Compiler diagnostic codes are managed persistently in `spine/diagnostics-registry.json` by `scripts/sync-diagnostics.fsx`.

### 5.1 Unified Code Bands

All active diagnostics use the unified prefix **`CLEF`** followed by four digits, partitioned by owning chapter band:

| Band | Code Range | Owning Chapter(s) |
|---|---|---|
| `program` | `CLEF1001`–`CLEF1999` | Program Structure, Conformance, Operation Placement |
| `lexical` | `CLEF2001`–`CLEF2999` | Lexical Structure |
| `types` | `CLEF3001`–`CLEF3999` | Types |
| `expressions` | `CLEF4001`–`CLEF4999` | Expressions |
| `contracts` | `CLEF5001`–`CLEF5999` | Erasable Contracts and Proof Obligations |
| `modules` | `CLEF6001`–`CLEF6999` | Modules |
| `representation` | `CLEF7001`–`CLEF7999` | Representation and Regions |

### 5.2 Allocation, Retirement, and 6 Registry Invariants

1. **Monotonic allocation:** Every newly decided `kind=diagnostic` entry without a code is assigned the band's `next` free `CLEFxxxx` code, incrementing `next` monotonically and skipping any retired code. Undecided draft sets SHALL NOT trigger `--write-spine` allocation.
2. **Permanent retirement tombstones:** Whenever an active diagnostic key is removed from `spine/` (or explicitly retired via `--retire-key`), its record moves permanently into `retired[]` with `retired_at`, `retired_reason`, and optional `superseded_by`. Retired codes are **never reused**.
3. **Append-only audit log:** Every assignment and retirement appends an event to `events[]`.
4. **Six automated registry checks (`sync-diagnostics.fsx --check-only`):**
   - `R1`: Every active spine diagnostic key has a matching active registry entry.
   - `R2`: Every active registry key exists in `spine/` (no unretired zombies).
   - `R3`: Every spine `:::add{... kind=diagnostic ...}` block carries the exact `code=CLEFxxxx` recorded in the registry.
   - `R4`: Zero overlap between active codes and retired codes.
   - `R5`: Every active code lies inside its band's `[start, end]` range and is `< next`.
   - `R6`: Zero duplicate active or retired codes.

---

## 6. Dual-View Deterministic Rendering Contract

`scripts/render-chapter.fsx --all` reads all active `spine/[0-9][0-9][0-9][0-9]-*.md` files through DuckDB and produces two synchronized views with **enforced 100% entry coverage** (throwing an error if any chapter, section, term, construct, grammar, rule, or diagnostic is omitted):

### 6.1 Human-Readable Normative Specification (`spec/`)

- **Layout:** Concept-first handbook prose grouped by `subject` term with inline diagnostic callouts (Pattern B), combined with stable ISO-style hierarchical clause and paragraph anchors `[Clause.Section.Topic/Para]` (Pattern A) and HTML `<a id="<key>"></a>` anchors.
- **Cross-chapter navigation:** Every `[visible text][target.key]` reference resolves automatically to `#target.key` within the same chapter or `<NN-chapter>.md#target.key` across chapters; every `CLEFxxxx` badge links directly to `diagnostics-catalog.md#CLEFxxxx`.
- **CI metadata:** Each rendered chapter carries YAML front matter (`title`, `weight`, `category`, `status: normative`) and is indexed in `spec/Catalog.json` so all `Build/SpecChecks.fs` gates (`checkCatalogParity`, `checkFrontMatter`, and all 21 zero-hit hygiene gates) pass automatically.

### 6.2 Internal Compiler Contract Matrix (`matrix/`)

- **Layout (Pattern C):** For every clause and section, emits structured machine-scannable **Grammar**, **Vocabulary**, **Conformance Matrix** (`Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement`), and **Bi-directional Diagnostics Index** (`Code | Set | Key | Raised By | Meaning`), plus `matrix/diagnostics-table.json` for direct compiler consumption.
- **1-to-1 Anchor Parity:** Every `Anchor` cell in `matrix/<file>` links directly to the identical `[Clause.Section.Topic/Para]` paragraph anchor in `../spec/<file>#<key>`.

---

## 7. Mandatory Verification Workflow

After any change to `spine/`:

```powershell
# 1. Assign/retire codes and regenerate diagnostics catalog & compiler JSON table
dotnet fsi --exec scripts/sync-diagnostics.fsx -- --write-spine --write-catalog

# 2. Render both spec/ (human normative) and matrix/ (internal compiler view) + spec/Catalog.json
dotnet fsi --exec scripts/render-chapter.fsx -- --all

# 3. Verify all 11 DuckDB spine invariants + 6 diagnostic registry invariants
dotnet fsi --exec scripts/check-spine.fsx

# 4. Run repository CI (21 hygiene gates + Catalog.json parity + front matter + Rocq verification)
.\build.ps1 ci
```

---

## 8. Normative Standards and Foundational Research

### 8.1 Normative External Standards

Where a clause invokes an external standard, conforming implementations SHALL satisfy the referenced edition:

- **IEEE 754-2019** — *IEEE Standard for Floating-Point Arithmetic* (Clause 6 real representations and rounding).
- **IEEE 1788-2015** — *IEEE Standard for Interval Arithmetic* (Clause 6 outward-rounded interval enclosures).
- **Standard for Posit Arithmetic (2022)** — full-gamut posits and `16n`-bit quires (Clause 6).
- **Jonnalagadda, Thotli & Gustafson (2026)** — [*Closing the Gap Between Float and Posit Hardware Efficiency*](https://arxiv.org/abs/2603.01615) (bounded-regime b-posit and fixed 800-bit universal quire, Clause 6).
- **FIPS 180-4** & **RFC 4648** — SHA-1 and Base64 encodings (`Cryptography` intrinsics, Clause 7), with **RFC 6455** (WebSocket handshake context).
- **The Unicode Standard** — character scalar classification, identifiers, and UTF-8 string semantics (Clauses 5 and 7).

### 8.2 Foundational Research Preprints (Informative)

The Clef language and Fidelity compilation architecture draw on the following sequence of research preprints by Houston Haynes (informative lineage; normative requirements are owned strictly by Clauses 1–9):

1. Haynes, H. (2026). [*Dimensional Type System and Deterministic Memory Management*](https://arxiv.org/abs/2603.16437) (DTS+DMM) — dimensional type algebra, range-driven representation selection, and deterministic memory regions.
2. Haynes, H. (2026). [*The Program Hypergraph: Multi-Way Relational Structure for Geometric Algebra, Spatial Compute, and Physics-Aware Compilation*](https://arxiv.org/abs/2603.17627) (PHG) — multi-source hyperedges over the PSG spine, blade-support constraints, and constraint transport through lowering.
3. Haynes, H. (2026). [*Adaptive Domain Models*](https://arxiv.org/abs/2603.18104) (ADM) — forward-mode differentiation, dimensional domain models, and exact posit accumulation.
4. Haynes, H. (2026). [*Decidable By Construction*](https://arxiv.org/abs/2603.25414) (DBC) — principal dimensional inference, four-tier verification dispatch, and conditional composition of proof evidence across lowering.
5. Haynes, H. (2026). [*Fixed-Point Scaffolding*](https://arxiv.org/abs/2606.02854) (FPS) — Huet zipper and codata/coeffect lowering architecture preserving grade, escape, and representation facts through native compilation.
6. Haynes, H. (2026). [*Negative and Fractional Types*](https://arxiv.org/abs/2606.04352) (NFT) — compact-closed linear duals (`Neg<'A>`, `Frac<'A>`), value-indexed resource debts, and reversible-computation boundaries.
7. Haynes, H. (2026). [*Coexponential Exploration in the Clef Programming Language*](https://arxiv.org/abs/2610.12911) — stateful actor services, delimited continuations, lazy/incremental/observable demand, synchronous RPC wait-cycle exclusion, and scheduler contracts.

---

## 9. Compiler Implementation & Change-Set Impact Traceability

Compiler implementations (`clef`, `Fidelity.PHG`, `Alex`, `Composer`, `Farscape`, `BAREWire`) and conformance test suites link source functions directly to normative spine rules, unified diagnostics, and change-set numbers using Clef's parse-only `/// @tag:` documentation syntax (Clause 5 §5.3):

```clef
/// @spec-rule: rule.borrow.no-aliasing-write@0168, rule.borrow.disjoint-fields-allowed@0235
/// @spec-diag: CLEF7002@0168
let checkAliasingBorrows ...
```

### 9.1 Traceability Tag Grammar

```ebnf
spec-trace-line := '///' ws+ ('@spec-rule' | '@spec-diag' | '@spec-test' | '@spec-set') ':' ws* spec-ref (',' ws* spec-ref)*
spec-ref        := target-id ('@' set-num)?
target-id       := 'rule.' key-chars | 'CLEF' digit{4} | set-num
set-num         := digit{4}
```

- **`@spec-rule: rule.<key>@<NNNN>`** — binds the following function, type, proof, or module declaration as an implementation of `rule.<key>`, reviewed against change set `NNNN`.
- **`@spec-diag: CLEF<nnnn>@<NNNN>`** — binds the following declaration as an emitter/handler of active diagnostic `CLEF<nnnn>`, reviewed against change set `NNNN`.
- **`@spec-test: rule.<key>@<NNNN>` / `CLEF<nnnn>@<NNNN>`** — binds the following conformance test declaration as verifying that rule or diagnostic at change set `NNNN`.
- **`@spec-set: <NNNN>`** — binds the following declaration to all rules and diagnostics introduced in change set `NNNN`.
- Tags live in parse-only `///` documentation comments, so they never affect type checking, Baker saturation, ProofKernel verdicts, or semantic/proof digests, and are automatically preserved in `clef.doc.v1` `extensions[]`.

### 9.2 Change-Set Impact Propagation & Fail-Closed Checks (`scripts/trace-impl.fsx`)

`scripts/trace-impl.fsx` loads the spine through DuckDB (`SpineLib.fsx`) and computes for every rule and diagnostic its **latest impact set**:
- For a rule `r`: the maximum of `r.seq` (where `r` was added), any later amendment targeting `r`, and the `seq` of any later `:::relate` (`exception_to`, etc.) targeting `r`.
- For a diagnostic `CLEFxxxx`: the maximum of its `added_in_set` and the latest impact set of every rule raising `CLEFxxxx`.

`scripts/trace-impl.fsx` enforces six fail-closed checks:
1. **`T1` (Valid rule keys):** Every `@spec-rule` / `@spec-test` rule key MUST exist as an active `rule` entry in `spine/`.
2. **`T2` (Active unified diagnostic codes):** Every `@spec-diag` / `@spec-test` diagnostic MUST be an active `CLEF1001`–`CLEF7999` code in `spine/diagnostics-registry.json` (retired/legacy codes fail closed with their `superseded_by` code).
3. **`T3` (Valid change-set pins):** Every `@NNNN` pin MUST name an existing active change set with `added_in_set <= NNNN <= max_spine_set`.
4. **`T4` (Stale / Impacted detection):** Any annotation with `pinned_set < latest_impact_set(target)` is reported as **STALE / IMPACTED**, naming the exact file, line, declaration, pinned set, and every later impacting set (failing non-zero under `--fail-on-stale`).
5. **`T5` (Forward change-set impact query):** `--impact-set NNNN` or `--impact-range A..B` lists every rule/diagnostic touched by those change sets and every annotated compiler function and test across the workspace that must be reviewed.
6. **`T6` (Machine-readable matrix export):** `--write-matrix` writes `matrix/implementation-trace.json` and `matrix/implementation-trace.md` with per-clause coverage, function-to-rule maps, and stale-pin diagnostics.
