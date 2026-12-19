---
title: "Source Documentation, Unified Comments, and Proof Projection"
weight: 35
category: Language
status: normative
---

> **Depends On**: [Lexical Analysis](lexical-analysis.md), [Special Attributes and Types](special-attributes-and-types.md), [Program Hypergraph](program-hypergraph.md), [Interactive Development](interactive-development.md), [Erasable Contracts and Proof Obligations](erasable-contracts.md), [Namespace and Module Signatures](namespace-and-module-signatures.md), [User-Defined Computation Expressions](computation-expressions.md)

This chapter specifies Clef's unified `//` comment family (`//`, `///`, `//{ ... }//`, `///{ ... }///`), declaration attachment rules, the `[<MustUse>]` safety attribute, standardized discovery/lifecycle `@`-tags ([RFC 0008](../rfcs/rfc-0008-attribute-rationalization.md)), CommonMark Markdown content model, extensible `@tag [target]:` directives, compiler-resolved intra-doc symbol links, **automatic proof & contract projection**, verifiable doctests, parse-only `FileDocs` incremental caching, and the `clef.doc.v1` interchange format.

## 1. Scope and Design Principles

Five normative principles govern source documentation in Clef:

1. **One Universal Comment Prefix (`//`), Orthogonal Block and Doc Forms.** Every comment in Clef begins with `//`:
   - `//` = comment, `///` = documentation comment;
   - bare = line comment, `{ ... }` = nestable block comment (`//{ ... }//` and `///{ ... }///`).
   Legacy ML `(* ... *)` and `(** ... *)` comments are retired, leaving `(*)`, `(**)`, `/*`, `*/`, and all symbolic operator forms completely unencumbered.
2. **Markdown-First, Zero XML Ceremony.** Documentation comments use CommonMark Markdown (with GFM tables and KaTeX math) plus a minimal, extensible `@tag [target]:` syntax. Legacy XML documentation tags (`<summary>`, `<param>`, `<returns>`, `<cref>`) are not part of Clef.
3. **Single-Authority Proof and Contract Auto-Projection.** Preconditions (`require`), postconditions (`ensure`), termination measures (`decreases`), algebraic laws (`prove`), access permissions (`inref<'T>`, `ReadOnlyView<'T>`, `WriteOnlyView<'T>` / `AccessLattice`), grades (`gradeZero`), CE capabilities, and verification verdicts are projected directly from the settled PHG and `clef.dossier.v1` — never duplicated by hand in prose and never overridable by comments.
4. **Parse-Only Trivia Invariance.** Consistent with [Lexical Analysis](lexical-analysis.md) and [Program Hypergraph §5.1](program-hypergraph.md#51-scoped-re-evaluation-and-witness-authorization), documentation comments are non-semantic trivia. Editing documentation text **SHALL** refresh syntax-derived `FileDocs` projections without altering `SemanticRealizationDigest`, `CanonicalProofSupportDigest`, Baker saturation, or ProofKernel verdicts. The single, closed exception is the **Pass 1a-doc structured-tag extraction** below.

   **Pass 1a-doc Structured-Tag Extraction (RFC 0008).** During Pass 1a-doc (`FileChecker`), CCS **SHALL** run a lightweight single-pass scan over the contiguous `///` / `///{ ... }///` documentation block immediately preceding each documentable item (§2.3). The scan:

   1. Inspects **only** normalized lines whose first non-space byte is `@`, and recognizes **only** the five fixed discovery/lifecycle prefixes `@group:`, `@deprecated:`, `@experimental:`, `@unlisted`, and `@advanced` (§3.2). It performs zero Markdown parsing.
   2. Populates the existing per-symbol `DocAttr` table (`DocFlag` bitmask plus message slices) persisted in `.fphg`, so `CCS8901` / `CCS8902` are emitted by ordinary `clef build` and cross-package IDE discovery remains O(1) without loading `clef.doc.v1`.
   3. **SHALL NOT** feed type checking, Baker saturation, ProofKernel obligations, or code generation. Free-form prose, every other `@`-tag, intra-doc links, and doctests remain strictly non-semantic trivia.
   4. **Digest invariance:** Editing free-form prose **SHALL NOT** alter `SemanticRealizationDigest` or `CanonicalProofSupportDigest`. Adding, removing, or changing one of the five structured tags updates only `DocAttr` metadata and `FileDocs`, never semantic or proof digests.

   The recognized prefix set is closed; extending it requires a specification amendment.
5. **One Projection Across Every Consumer.** `clef-lsp`, `clefx` interactive help, `clef doc` static sites, and the `ClefPak` package registry consume one plain-data interchange schema (`clef.doc.v1`).

## 2. Unified `//` Lexical Comment Grammar and Attachment Rules

### 2.1 Lexical Forms

| | Line | Block (nestable) |
|---|---|---|
| **Comment** | `// ...` | `//{ ... }//` |
| **Doc Comment** | `/// ...` | `///{ ... }///` |

```fsgrammar
doc-block-comment-start := "///{"
doc-block-comment-end   := "}///"
doc-line-comment        := "///" (not ("/" | "{")) [^ '\n' '\r']*

block-comment-start     := "//{"
block-comment-end       := "}//"
line-comment            := "//" [^ '\n' '\r']*
```

**Deterministic Longest-Match Dispatch (at `//`):**
When the lexer encounters `//` outside a string/char literal or active block comment, it inspects at most 2 lookahead bytes:

1. `///{` — **doc block comment** (`depth = 1`).
2. `////` — **ordinary line comment** (e.g., `//// ====`, never a doc comment).
3. `///` (not followed by `/` or `{`) — **doc line comment** extending to `\n` / `\r` / EOF.
4. `//{` — **ordinary block comment** (`depth = 1`).
5. Otherwise (`//`) — **ordinary line comment** extending to `\n` / `\r` / EOF.

**Nesting Rules (Pure Balanced Delimiters):**

- Inside any active block comment (`depth >= 1`), the lexer scans strictly for nested delimiters using longest-match precedence:
  - `///{` (4 bytes) or `//{` (3 bytes) increments `depth` by 1.
  - `}///` (4 bytes, checked before 3-byte `}//` so no stray `/` remains) or `}//` (3 bytes) decrements `depth` by 1.
  - When `depth` reaches `0`, the block comment terminates.
- **No String/Char Tokenization Inside Comments:** The lexer **SHALL NOT** parse string or character literals inside block comments. Apostrophes (`don't`), quotes (`"`), and triple quotes (`"""`) in prose or Markdown snippets inside `//{ ... }//` / `///{ ... }///` **SHALL NEVER** cause unclosed-string syntax errors.
- **No Inner-Doc Prefix:** Clef defines no inner-doc syntax (no `//!` or `///!`). Module documentation is placed directly above the `module` declaration.
- **Zero Operator Collisions:** Because `//` is already reserved as a comment prefix, `(*)`, `(**)`, `/*`, `*/`, `/-`, `-/` and all other symbolic operator forms remain available. Outside an active block comment, `}` followed by `//` lexes normally as `}` then a comment.
- **Contiguous Line Blocks:** Consecutive `doc-line-comment` lines separated only by single newlines (with no blank lines or ordinary `//` comments intervening) form one logical documentation block.

### 2.2 Indentation and Normalization

Given a logical documentation block:

- **Line blocks (`///`):** Strip the leading `///` from each line, then strip the minimum common leading space count across all non-blank lines (preserving relative indentation inside Markdown lists and fenced code blocks).
- **Block comments (`///{ ... }///`):** Strip opening `///{` and closing `}///`, trim an optional single leading newline immediately after `///{` and optional trailing whitespace-only line before `}///`, then strip the minimum common leading space count across all non-blank lines.

### 2.3 Declaration Attachment

A `///` or `///{ ... }///` documentation block attaches to the **immediately following documentable item** (with optional retained attributes `[<...>]`, such as `[<MustUse>]` or `[<JsExtern(...)>]`, permitted between the doc block and the item keyword, and zero blank lines between the doc block and the item or its first attribute). A blank line or an ordinary `//` comment between the doc block and the item detaches the block, including any structured `@`-tags it carries (§1.4):

| Documentable Item | Canonical Address Key (`FileDocs`) |
|---|---|
| Top-level `module A.B [: traits]` or nested `module M [: Sig, traits] =` | `module:A.B` / `module:A.B.M` |
| `signature S = ... end` or inline `signature ... end` preceding a `module` | `sig:A.B.S` |
| `let [rec] f ...` / `val f ...` / `let literal C` / `let gradeZero f` | `module:A.B/binding:f` |
| `prove [rec] law ...` / `require pred ...` | `module:A.B/law:law` |
| `type T [: traits] = ...` (record, DU, enum, measure, abstract) | `module:A.B/type:T` |
| Record field `Field: Ty` | `module:A.B/type:T/field:Field` |
| DU case `\| Case of ...` / Enum case `\| Member = k` | `module:A.B/type:T/case:Case` |
| Type `member` / CE `[<CustomOperation>]` | `module:A.B/type:T/member:m` or `module:A.B/binding:op` |

**Module-Level and Signature Rules:**

- A `///` or `///{ ... }///` block placed immediately above `module A.B` attaches to `module:A.B`.
- When a module is sealed with `signature ... end`:
  - Documentation written on a `signature` element (`val`, `type`, `prove`) is authoritative for external consumers.
  - If a `signature` element omits documentation, tooling **SHOULD** fall back to the implementing item's documentation inside the sealed module, and **SHALL NOT** expose private/hidden (`CCS8460`) helpers.
- Any `///` or `///{ ... }///` block not immediately preceding a documentable item is ignored during compilation and **SHOULD** emit lint diagnostic `DOC0002` under `clef doc`.

### 2.4 Safety Ergonomic Attribute and Discovery/Lifecycle Metadata

Discovery and lifecycle metadata are declared with the standardized `@`-tags `@unlisted`, `@advanced`, `@group:`, `@experimental:`, and `@deprecated:` (§3.2), extracted at Pass 1a-doc (§1.4) into compact `DocAttr` flags/metadata in `.fphg` so IDEs and doc tools consume them in O(1) without parsing Markdown. The former attributes `[<Unlisted>]`, `[<Advanced>]`, `[<DocGroup(...)>]`, `[<Experimental(...)>]`, and `[<Obsolete(...)>]` are removed and rejected with `CCS0040 [RemovedAttribute]` ([Special Attributes and Types](special-attributes-and-types.md#removed-attribute-diagnostics)).

Call-site safety remains an attribute:

1. **`[<MustUse>]` / `[<MustUse("reason")>]` (Safety Ergonomics):**
   - Applied to types (such as `Result<'T, 'E>`, resource handles, or pure builders) or functions in Clef's exception-free model (`CCS8300`): instructs CCS/LSP to warn (`CCS8900`) if a caller silently discards the returned value without binding or explicitly passing it to `ignore`. Automatically projected in hover and `clef doc` alongside contracts.
   - `[<MustUse>]` is retained as an attribute because discarding a `Result<'T, 'E>` or resource handle is a call-site correctness check, not documentation or discovery metadata.

```clef
/// Parses a bounded index header.
/// @group: Parsing
/// @experimental: Pre-1.0 API; the header layout may change.
[<MustUse("an unchecked parse result hides malformed input")>]
let parseIndex (bytes: ReadOnlyView<byte>) : Result<IndexHeader, ParseError> = ...

/// Expansion helper for the `ResultCe` builder.
/// @unlisted
let bindHelper x f = ...

/// @deprecated: Use `View.slice`.
let sliceLegacy (v: View<int>) lo hi = View.slice v lo hi
```

## 3. Markdown Content Model and `@`-Tag Directives

### 3.1 Supported Markdown Dialect

Documentation bodies are parsed as **CommonMark 0.31** plus GFM tables and strikethrough, fenced code blocks with Clef doctest modifiers (§6), inline/display math (`$...$` / `$$...$$`), and intra-doc symbol links (§4). The **first paragraph** (up to the first blank line, heading, or `@`-tag) is the item's **summary**.

### 3.2 Extensible `@`-Tag Grammar

```fsgrammar
doc-tag-line  := "@" tag-name (whitespace+ tag-target)? ":" whitespace* markdown-body
                 | "@" flag-tag-name (":" whitespace* markdown-body)?
flag-tag-name := "unlisted" | "advanced"
tag-name      := [a-z][a-z0-9_-]*
tag-target    := "'"? [A-Za-z_][A-Za-z0-9_']*
```

**Parsing Rules:**

1. A tag begins at the start of a normalized line (outside fenced code blocks) with `@<tag-name>`, an optional `<tag-target>`, and a mandatory colon delimiter `:`. The two flag tags `@unlisted` and `@advanced` MAY appear bare or with an optional `: <reason>` body; both forms are equivalent for compilation and discovery.
2. Multi-line tag bodies continue on subsequent lines until the next top-level `@tag`, a Markdown heading (`#`), or a blank line followed by non-indented prose.
3. A literal `@` at the start of a line may be escaped as `\@`.
4. **Extensibility Rule:** Any syntactically valid `@<unknown-tag> [target]: <body>` not in the core table below **SHALL** be preserved as structured extension metadata in `clef.doc.v1` (`extensions[]`) rather than failing parsing.

**Core Standardized Tags:**

| Tag | Form | Semantics and Validation |
|---|---|---|
| `@param` | `@param <name>: <md>` | Documents parameter `<name>`. Warns (`DOC0004`) if `<name>` does not match a declared parameter. |
| `@typeparam` | `@typeparam <'T>: <md>` | Documents generic type parameter `'T` or unit-of-measure parameter. Warns (`DOC0004`) if undeclared. |
| `@returns` | `@returns: <md>` | Documents the return value. |
| `@errors` | `@errors: <md>` | Documents domain `Error` cases of a `Result<'T, 'E>` return type (`CCS8300`). |
| `@complexity` | `@complexity: <md>` | Documents time/space/allocation complexity. |
| `@example` | `@example: [`Symbol`]` | Embeds the verified body of a live test or example function via intra-doc link resolution. Emits `DOC0015` if the target is not a function or fails checks. |
| `@see` | `@see: <links>` | Cross-references related symbols or chapters. |
| `@since` | `@since: <version>` | Records the package/API version that introduced the item. |

**Standardized Discovery and Lifecycle Tags (Pass 1a-doc extracted, §1.4):**

| Tag | Form | Semantics and Validation |
|---|---|---|
| `@group` | `@group: <Name>` | Groups the item within its module under a named section in `clef doc`, `ClefPak`, and IDE outlines (replaces `[<DocGroup(...)>]`). Projected as `docGroup` in `clef.doc.v1`. |
| `@deprecated` | `@deprecated: <md>` | Single source of truth for deprecation (replaces `[<Obsolete(...)>]`). Emits `CCS8902` on use and projects a structured deprecation banner in hover, `clef doc`, `clef doc --llms`, and `clef.doc.v1`. |
| `@experimental` | `@experimental: <md>` | Marks an unstable / opt-in API (replaces `[<Experimental(...)>]`); completes the lifecycle `@experimental:` -> stable -> `@deprecated:`. Emits `CCS8901` on use and projects an **Experimental** banner in hover, `clef doc`, and `clef.doc.v1`. |
| `@unlisted` | `@unlisted` or `@unlisted: <reason>` | Publicly callable but omitted from discovery (replaces `[<Unlisted>]`). Applies to modules, types, functions, values, or members that must remain publicly callable (e.g., CE/inline expansion helpers, generated FFI shims). **SHALL** remain callable when named explicitly and navigable via Go-to-Definition; **SHALL** be omitted from `clef-lsp` completion outside its defining module, from `clef doc` HTML index pages and `clef doc --llms` summaries, and exempt from `DOC0003`. Retained in `clef.doc.v1` with `"visibility": "unlisted"`. Truly private helpers **SHALL** use `signature ... end` (`CCS8460`), not `@unlisted`. |
| `@advanced` | `@advanced` or `@advanced: <reason>` | Demoted low-level / expert API (replaces `[<Advanced>]`). **SHALL** be ranked below normal public items in `clef-lsp` / `clefx` completions and grouped into a secondary/collapsible **Advanced** section in `clef doc`. Retained in `clef.doc.v1` with `"visibility": "advanced"`. |

These five tags are the only `@`-tags read during compilation (§1.4); all other tags are consumed solely by documentation tooling.

### 3.3 Legacy XML Tags

Legacy XML documentation tags (`<summary>`, `<param name="...">`, `<returns>`, `<see cref="..."/>`) are not interpreted. Under `clef doc`, top-level legacy XML tags **SHOULD** emit warning `DOC0001`.

## 4. Intra-Doc Symbol Links

### 4.1 Syntax

Authors reference Clef symbols inside Markdown using backtick-wrapped link syntax:

- Shorthand link: `` [`parseIndex`] `` or `` [`ResultCe.Bind`] ``
- Aliased link: `` [the bounded parser][`parseIndex`] `` or `` [the `Bind` op](`ResultCe.Bind`) ``
- Explicit kind disambiguator: `` [`type:Token`] ``, `` [`module:Lexer`] ``, `` [`val:bind`] ``, `` [`law:leftIdentity`] ``, `` [`field:Acc.sum`] ``, `` [`case:Result.Ok`] ``.

### 4.2 Resolution Semantics

1. Links resolve in the **lexical scope of the documented item** (parameters/type params, enclosing module/signature siblings, `open`ed modules, and fully qualified paths), backed by canonical addresses (`module:M/binding:f`).
2. **Fail-Closed Link Checking (`clef doc`):**
   - Unresolved symbol link -> `DOC0010 [UnresolvedDocLink]`.
   - Ambiguous link without disambiguator -> `DOC0011 [AmbiguousDocLink]`.
   - Link from public documentation to a signature-hidden (`CCS8460`) private item -> `DOC0012 [PrivateDocLink]`.

## 5. Proof, Contract, and Coeffect Auto-Projection

Documentation hosts (`clef doc`, `clef-lsp`, `clefx`, `ClefPak`) **SHALL** project machine-checked semantic facts directly from the settled PHG and `clef.dossier.v1`:

| Facet | Source in Compiler / PHG | Default `clef doc` Rendering |
|---|---|---|
| **Signature and Units** | Settled NTU type, generic params, dimension vectors | Always rendered |
| **Preconditions (`require`)** | `NK_REQUIRE` clauses in function preamble or `signature` `val` | Always rendered verbatim |
| **Postconditions (`ensure`)** | `NK_ENSURE` clauses + ProofKernel status | Always rendered with verdict badge (`proved · T2/T3/T4`, etc.) |
| **Termination (`decreases`)** | `NK_DECREASES` on recursive functions | Always rendered with verdict badge |
| **Access and Permissions** | `AccessLattice` (`inref<'T>`, `outref<'T>`, `byref<'T>`, `ReadOnlyView<'T>`, `WriteOnlyView<'T>`, `ReadOnlyJsRef<'T>`), fractional `and!` shares, `use!` region lifetime | Always rendered when non-default |
| **Boundary, Lifecycle, Ergonomics** | `gradeZero`, `[<JsExtern>]`, `[<JsAsync>]`, `[<FidelityExtern>]`, `[<MustUse>]`, and `DocAttr` (`@experimental:`, `@deprecated:`, `@advanced`, `@unlisted`, `@group:`) | Always rendered when declared |
| **Resource, SIMD, and Target Profile** | PHG closure/escape analysis, loop vectorization (`simd4`/`scalar`), match dispatch, and target admissibility | Compact verified resource & target pill |
| **Settled Layout (`BitPacked` / `StructOfArrays`)** | PHG settled `RecLayoutBase`, `RecBitFldBase`, `ZeroInhabitedBitsBase`, and `SoaMetaBase` coeffects (O(1) lookup, zero runtime cost) | Bit map, bias, target carriers & `ZeroInhabited` for `BitPacked`; Tier-1/2 `StructOfArrays (inferred)` badge; strictly neutral `Sequential Views` for ordinary view structs |
| **CE Builder Protocol** | Module traits `ceBuilder`, `ceFlatYield`, `ceAsync`, `ceSeq`, plus `[<CeOp>]`, `[<CustomOperation>]` (`SYM_CE_OP_BASE`) | Renders a **CE Syntax Capability Table** (clauses, accepted operand types & `Source` lifts, custom ops) |
| **Module Laws (`prove`)** | `NK_DECL_PROVE` inside `module` or `signature ... end` | Always rendered with statement and tier |
| **Safety Obligations** | `phgObs` & mode-shift `missingPremises` | Compact badge by default; detailed breakdown gated behind `--show-pending` |

**Verdict Integrity and Non-Overridability:**

1. Every projected contract or law verdict **SHALL** use the six-state taxonomy from [Interactive Development](interactive-development.md): `proved` (`T2`/`T3`/`T4`), `refuted`, `vacuous`, `pending`, `unknown`, or `not-dispatched`.
2. Prose or `@`-tags inside `///` or `///{ ... }///` **SHALL NOT** suppress, alter, or fabricate any projected contract, access permission, grade, or proof verdict.
3. Generated documentation **SHALL** render compiler-projected **Contracts, Permissions & Proofs** in a structurally distinct panel separate from author prose.
4. For `signature ... end`-sealed modules, projected contracts and laws **SHALL** reflect only the public signature surface without leaking private (`CCS8460`) identifiers.

## 6. Verifiable Doctests (` ```clef `)

Fenced code blocks labeled `clef` inside doc comments are verifiable via `clef test --doc` and `clef doc`:

| Info String | Verification Behavior |
|---|---|
| `` ```clef `` | Compile (auto-opening the documented module), run ProofKernel (`0` violated/unsettled), and execute. |
| `` ```clef,check `` | Lex, parse, type-check, and run ProofKernel without executing. |
| `` ```clef,prove `` | Compile in strict non-vacuous proof mode asserting all `prove`/`require`/`ensure` clauses discharge statically with `0` violated, `0` unsettled, `0` vacuous, and `0` pending obligations in the snippet. |
| `` ```clef,compile_fail `` | Assert compilation fails. |
| `` ```clef,compile_fail(CCSxxxx) `` | Assert compilation fails and emits exact diagnostic code `CCSxxxx`. |
| `` ```clef,ignore `` | Syntax-highlighted only; never compiled or executed. |

Lines inside a `clef` doctest block beginning with `# ` (excluding `#if`/`#else`/`#endif`) are compiled and executed during verification but omitted from rendered documentation and hover.

## 7. Incremental Compilation and `FileDocs` Architecture

1. **Near-Zero Compile Hot-Path Cost:** During ordinary `clef build` / `clef check`, the lexer discards `///` and `///{ ... }///` comments with zero AST/PHG allocation; the only compile-time read is the Pass 1a-doc structured-tag scan (§1.4), which touches `@`-prefixed lines of attached doc blocks and writes only `DocAttr` metadata.
2. **Parse-Only `FileDocs` Table:** Tooling (`clef-lsp`, `clef doc`, `clefx`) builds an immutable plain-data `FileDocs` projection (`canonicalAddress -> { rawSpan, summaryMd, bodyMd, tags, extensions, links, doctests }`) directly from source syntax.
3. **Zero Re-Saturation on Doc Edits:** Comment-only edits (including edits to the five structured `@`-tags, which refresh `DocAttr`) update `FileDocs` in place and **SHALL NOT** alter `SemanticRealizationDigest`, `CanonicalProofSupportDigest`, or re-run ProofKernel.
4. **Joined Query View:** Hover, `clef doc`, and `ClefPak` join `FileDocs[addr]` (parse-only prose) with `Dossier[addr]` (settled contracts, permissions, and proof verdicts) by canonical address `addr`.

## 8. Interchange Format (`clef.doc.v1`) and Downstream Consumers

`clef doc --emit-json` emits a deterministic plain-data JSON artifact (`schema: "clef.doc.v1"`) containing `package` metadata, `modules[]` (with `address`, `summary`, `bodyMarkdown`, `laws[]`, and `items[]` carrying `address`, `kind`, `visibility`, `docGroup`, `lifecycle`, `mustUse`, `signature`, `docs`, and `projection`).

Downstream consumers built directly on `clef.doc.v1`:

1. **Contract-Aware Semantic Diff (`clef doc --diff <v1.json> <v2.json>`):** Compares two `clef.doc.v1` snapshots to flag behavioral breaking changes (strengthened `require`, weakened `ensure`, widened `AccessLattice`, lost `gradeZero`, removed CE overloads) alongside type-signature breaks.
2. **Agent / LLM Compact Surface (`clef doc --llms`):** Emits a token-minimal Markdown API index (`llms.txt` + module summaries) containing exact signatures, preconditions/postconditions, access permissions, resource pills, CE syntax tables, and 1-line summaries (hosted automatically by `ClefPak`).

## 9. Diagnostics (`DOC0001`–`DOC0015`, `CCS8900`–`CCS8902`)

Documentation lints are warnings under `clef doc` / `clef-lsp` (promoted to errors via `clef doc --deny-warnings`, never blocking normal `clef build`). `CCS8900`–`CCS8902` are compiler notices emitted by ordinary `clef build`:

| Code | Name | Condition |
|---|---|---|
| `DOC0001` | `LegacyXmlDocTag` | Legacy XML tag (`<summary>`, `<param>`, `<cref>`) found in a doc comment. |
| `DOC0002` | `DetachedDocComment` | `///` or `///{ ... }///` block does not precede a documentable item. |
| `DOC0003` | `MissingPublicDoc` | *(Opt-in lint)* Exported `signature` / public API item lacks a doc summary. |
| `DOC0004` | `UnknownDocParam` | `@param <name>:` or `@typeparam <'T>:` does not match a declared parameter of the attached item. |
| `DOC0010` | `UnresolvedDocLink` | Intra-doc link `` [`...`] `` does not resolve in the item's lexical scope. |
| `DOC0011` | `AmbiguousDocLink` | Intra-doc link matches multiple items without a kind disambiguator. |
| `DOC0012` | `PrivateDocLink` | Public documentation links to a signature-hidden (`CCS8460`) item. |
| `DOC0013` | `DoctestFailed` | A `` ```clef `` / `` ```clef,prove `` doctest failed compilation, proof checking, or execution. |
| `DOC0014` | `DoctestExpectedErrorMismatch` | A `` ```clef,compile_fail(CCSxxxx) `` doctest compiled cleanly or failed with a different code. |
| `DOC0015` | `InvalidDocExampleTarget` | An `@example: [`Symbol`]` references a missing, non-function, or failing test/example target. |
| `CCS8900` | `MustUseDiscarded` | Return value of a `[<MustUse>]` function or type silently discarded without binding or explicit `ignore`. |
| `CCS8901` | `ExperimentalApiUsed` | Reference to a symbol whose attached doc block carries `@experimental:`. |
| `CCS8902` | `ObsoleteApiUsed` | Reference to a symbol whose attached doc block carries `@deprecated:`. |
