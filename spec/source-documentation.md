---
title: "Source Documentation, Unified Comments, and Proof Projection"
weight: 35
category: Language
status: normative
---

This chapter specifies documentation comments, declaration attachment, discovery and
lifecycle tags, symbol links, projection of contracts and proofs, doctests, and the
`FileDocs` and `clef.doc.v1` data formats.

## 1. Scope and Design Principles

1. Every comment begins with `//`. [Lexical Analysis](lexical-analysis.md#comments)
   defines the ordinary and documentation forms for line and nested block comments.
   The sequences `(* ... *)` and `(** ... *)` do not delimit comments. The tokens
   `(*)`, `(**)`, `/*` and `*/` remain available for operators.
2. Documentation comments use CommonMark Markdown with GFM tables, KaTeX math
   and `@tag [target]:` directives. XML documentation elements such as `<summary>`,
   `<param>`, `<returns>` and `<cref>` have no special meaning.
3. Documentation hosts shall obtain [contracts and laws](erasable-contracts.md),
   permissions, grades, [computation expression capabilities](computation-expressions.md)
   and verification verdicts from the settled program hypergraph (PHG) and
   `clef.dossier.v1`. Comments shall not override these facts.
4. Documentation comments are trivia. Subject to
   [source-position invariance](lexical-analysis.md#semantic-invariance-of-trivia-and-source-offsets),
   documentation edits shall refresh `FileDocs` without changing type checking,
   Baker saturation, ProofKernel verdicts, `SemanticRealizationDigest` or
   `CanonicalProofSupportDigest`. [Program Hypergraph](program-hypergraph.md#51-scoped-re-evaluation-and-witness-authorization)
   specifies the conditions for re-evaluation.

   During Pass 1a-doc, `FileChecker` shall scan the contiguous `///` or
   `///{ ... }///` block [attached to each declaration](#23-declaration-attachment)
   in one pass.

   1. The scan shall inspect only normalized lines whose first non-space byte is
      `@`. It shall recognize only `@group:`, `@deprecated:`, `@experimental:`,
      `@unlisted` and `@advanced`, without parsing Markdown.
   2. The scan shall record a `DocFlag` bitmask and message slices in the
      per-symbol `DocAttr` table persisted in `.fphg`. Ordinary `clef build`
      uses these entries for `CLEF2002` and `CLEF2003`. Cross-package discovery
      takes O(1) time without loading `clef.doc.v1`.
   3. Scan results shall not affect type checking, Baker saturation, ProofKernel
      obligations or code generation. Prose, other tags, links and doctests
      remain trivia.
   4. Changes confined to the five tags shall update only `DocAttr` and `FileDocs`.
      A change confined to documentation trivia shall not alter semantic or proof
      digests.
5. [Interactive help](interactive-development.md) in `clefx`, `clef-lsp`,
   `clef doc` static sites and the `ClefPak` package registry shall use the
   same `clef.doc.v1` interchange schema.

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

When `//` occurs outside a string, character literal or block comment, the lexer
shall inspect at most two further bytes and select the first matching form.

1. `///{` — **doc block comment** (`depth = 1`).
2. `////` — **ordinary line comment** (e.g., `//// ====`, never a doc comment).
3. `///` (not followed by `/` or `{`) — **doc line comment** extending to `\n` / `\r` / EOF.
4. `//{` — **ordinary block comment** (`depth = 1`).
5. Otherwise (`//`) — **ordinary line comment** extending to `\n` / `\r` / EOF.

Within a block comment the lexer shall scan only for opening and closing delimiters.
Each `///{` (four bytes) or `//{` (three bytes) increases the depth by one.
Each `}///` (four bytes) or `}//` (three bytes) decreases the depth by one.
The lexer shall test `}///` before `}//`. The comment ends at depth zero.

The lexer shall not tokenize string or character literals inside a block comment.
Apostrophes (`don't`), quotes (`"`) and triple quotes (`"""`) in comments do not
cause unclosed-string errors. Outside a block comment, `}` followed by `//`
forms a closing brace followed by a comment. The spellings `/-` and `-/`
remain available for operators.

Neither `//!` nor `///!` introduces inner documentation. Module documentation
precedes the `module` declaration. Consecutive `doc-line-comment` lines
separated by single newlines form a logical documentation block. A blank line
or an ordinary comment ends the block.

### 2.2 Indentation and Normalization

For a line block, the implementation shall remove the leading `///` on each
line. For a block comment, it shall remove the opening `///{` and closing `}///`,
a single initial newline if present, and a final whitespace-only line if present.

For both forms, it shall then remove the minimum common leading space count
across the non-blank lines. This preserves relative indentation in Markdown
lists and fenced code blocks.

### 2.3 Declaration Attachment

The implementation shall attach a documentation block to the immediately following
documentable item. Retained attributes such as `[<MustUse>]` or `[<JsExtern(...)>]`
may intervene. A blank line or an ordinary `//` comment between the block and
the declaration detaches the block, including its structured tags.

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

Documentation immediately preceding `module A.B` attaches to `module:A.B`.
For a [sealed module](namespace-and-module-signatures.md), documentation on a
signature element (`val`, `type` or `prove`) takes precedence for external consumers.
If it is absent, tools should use the documentation of the corresponding
implementation item. They shall not expose private or hidden helpers (`CLEF6012`).

The implementation shall ignore detached documentation blocks during compilation.
`clef doc` should report `DOC0002` for each detached block.

### 2.4 Safety Ergonomic Attribute and Discovery/Lifecycle Metadata

Pass 1a-doc extracts the five [discovery and lifecycle tags](#32-extensible--tag-grammar)
into `DocAttr` as specified in [Section 1](#1-scope-and-design-principles).
The implementation shall reject `[<Unlisted>]`, `[<Advanced>]`, `[<DocGroup(...)>]`,
`[<Experimental(...)>]` and `[<Obsolete(...)>]` with
[`CLEF6003 RemovedAttribute`](special-attributes-and-types.md#removed-attribute-diagnostics).

A type or function may carry `[<MustUse>]` or `[<MustUse("reason")>]`.
If a caller discards the result without binding it or passing it explicitly to
`ignore`, CCS and the language server shall issue warning `CCS8900`. This applies to
results such as `Result<'T, 'E>`, resource handles and pure builders.
Hover text and `clef doc` shall display the attribute alongside the contracts.

```clef
/// Parses a bounded index header.
/// @group: Parsing
/// @experimental: Pre-1.0 API. The header layout can change.
[<MustUse("an unchecked parse result hides malformed input")>]
let parseIndex (bytes: ReadOnlyView<int>) : Result<IndexHeader, ParseError> = ...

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

A tag begins at the start of a normalized line outside a fenced code block.
The tag name and optional target are followed by `:`. The flag tags `@unlisted`
and `@advanced` may occur alone or with a `: <reason>` body. Both forms have
the same effect on compilation and discovery.

A tag body continues until the next top-level tag, a Markdown heading or a
blank line followed by non-indented prose. A literal `@` at the start of a
line may be escaped as `\@`. Documentation tools shall preserve syntactically
valid unknown tags in `extensions[]` of `clef.doc.v1`.

**Core Standardized Tags**

| Tag | Form | Semantics and Validation |
|---|---|---|
| `@param` | `@param <name>: <md>` | Documents parameter `<name>`. Warns (`DOC0004`) if `<name>` does not match a declared parameter. |
| `@typeparam` | `@typeparam <'T>: <md>` | Documents generic type parameter `'T` or unit-of-measure parameter. Warns (`DOC0004`) if undeclared. |
| `@returns` | `@returns: <md>` | Documents the return value. |
| `@errors` | `@errors: <md>` | Documents domain `Error` cases of a `Result<'T, 'E>` return type (`CCS8300`). |
| `@complexity` | `@complexity: <md>` | Documents time/space/allocation complexity. |
| `@example` | `` @example: [`Symbol`] `` | Embeds the verified body of a live test or example function via intra-doc link resolution. Emits `DOC0015` if the target is missing, is not a function or fails checks. |
| `@see` | `@see: <links>` | Cross-references related symbols or chapters. |
| `@since` | `@since: <version>` | Records the package/API version that introduced the item. |

**Standardized Discovery and Lifecycle Tags**

| Tag | Form | Semantics and Validation |
|---|---|---|
| `@group` | `@group: <Name>` | Replaces `[<DocGroup(...)>]`. Groups the item within its module in `clef doc`, `ClefPak` and IDE outlines. The group name is stored as `docGroup` in `clef.doc.v1`. |
| `@deprecated` | `@deprecated: <md>` | Replaces `[<Obsolete(...)>]`. A deprecated declaration (`CLEF2003`) carries a deprecation banner in hover, `clef doc`, `clef doc --llms` and `clef.doc.v1`. |
| `@experimental` | `@experimental: <md>` | Replaces `[<Experimental(...)>]`. An unstable, opt-in API (`CLEF2002`) carries an **Experimental** banner in hover, `clef doc` and `clef.doc.v1`. |
| `@unlisted` | `@unlisted` or `@unlisted: <reason>` | Replaces `[<Unlisted>]`. Omits a public item from discovery. Its `clef.doc.v1` entry retains `"visibility": "unlisted"`. |
| `@advanced` | `@advanced` or `@advanced: <reason>` | Replaces `[<Advanced>]`. Identifies an advanced API. Its `clef.doc.v1` entry retains `"visibility": "advanced"`. |

Pass 1a-doc shall read only these five tags during compilation. Other tags are
processed solely by documentation tools.

A program should not call or reference a deprecated declaration. It should not
call or reference an experimental declaration without acknowledging its
experimental status. [Section 9](#9-diagnostics-doc0001doc0015-ccs8900-clef2002-clef2003)
specifies the corresponding warnings.

An unlisted module, type, function, value or member shall remain accessible by
explicit name and through Go-to-Definition. Examples include computation expression
helpers, inline expansion helpers and generated FFI shims. `clef-lsp` shall omit
the item from completion outside its defining module. `clef doc` shall omit it
from HTML index pages and `--llms` summaries and exempt it from `DOC0003`.
The `@unlisted` tag does not restrict access. Private helpers shall be hidden
by `signature ... end` (`CLEF6012`).

`clef-lsp` and `clefx` shall rank advanced items below ordinary public items in
completion results. `clef doc` shall group them in a secondary, collapsible
**Advanced** section.

### 3.3 Legacy XML Tags

Legacy XML documentation elements (`<summary>`, `<param name="...">`, `<returns>`,
`<see cref="..."/>`) have no special meaning. `clef doc` should issue `DOC0001`
for a top-level legacy XML tag.

## 4. Intra-Doc Symbol Links

### 4.1 Syntax

Markdown links to Clef symbols use backticks around the symbol name.

- Shorthand forms include `` [`parseIndex`] `` and `` [`ResultCe.Bind`] ``.
- Aliases include `` [the bounded parser][`parseIndex`] `` and `` [the `Bind` op](`ResultCe.Bind`) ``.
- An explicit kind disambiguates a symbol, as in `` [`type:Token`] ``, `` [`module:Lexer`] ``, `` [`val:bind`] ``, `` [`law:leftIdentity`] ``, `` [`field:Acc.sum`] `` and `` [`case:Result.Ok`] ``.

### 4.2 Resolution Semantics

Links shall resolve in the lexical scope of the documented item using canonical
addresses such as `module:M/binding:f`. The scope includes parameters, type
parameters, siblings in the enclosing module or signature, opened modules and
fully qualified paths.

`clef doc` shall report `DOC0010` for an unresolved link and `DOC0011` for an
ambiguous link without a kind disambiguator. It shall report `DOC0012` for a link
from public documentation to a private item hidden by a signature (`CLEF6012`).

## 5. Proof, Contract, and Coeffect Auto-Projection

Documentation hosts (`clef doc`, `clef-lsp`, `clefx` and `ClefPak`) shall project
the following facts directly from the settled PHG and `clef.dossier.v1`.

| Facet | Source in Compiler / PHG | Default `clef doc` Rendering |
|---|---|---|
| **Signature and Units** | Settled NTU type, generic params, dimension vectors | Always rendered |
| **Preconditions (`require`)** | `NK_REQUIRE` clauses in function preamble or `signature` `val` | Always rendered verbatim |
| **Postconditions (`ensure`)** | `NK_ENSURE` clauses + ProofKernel status | Always rendered with verdict badge (`proved · T2/T3/T4`, etc.) |
| **Termination (`decreases`)** | `NK_DECREASES` on recursive functions | Always rendered with verdict badge |
| **Access and Permissions** | `AccessLattice` (`inref<'T>`, `outref<'T>`, `byref<'T>`, `ReadOnlyView<'T>`, `WriteOnlyView<'T>`, `ReadOnlyJsRef<'T>`), fractional `and!` shares, `use!` region lifetime | Always rendered when non-default |
| **Boundary, Lifecycle, Ergonomics** | `gradeZero`, `[<JsExtern>]`, `[<JsAsync>]`, `[<FidelityExtern>]`, `[<MustUse>]`, and `DocAttr` (`@experimental:`, `@deprecated:`, `@advanced`, `@unlisted`, `@group:`) | Always rendered when declared |
| **Resource, SIMD, and Target Profile** | PHG closure/escape analysis, loop vectorization (`simd4`/`scalar`), match dispatch, and target admissibility | Compact verified resource & target pill |
| **Settled Layout (`BitPacked` / `StructOfArrays`)** | PHG settled `RecLayoutBase`, `RecBitFldBase`, `ZeroInhabitedBitsBase` and `SoaMetaBase` coeffects (O(1) lookup, zero runtime cost) | Bit map, bias, target carriers and `ZeroInhabited` for `BitPacked`. Tier-1/2 `StructOfArrays (inferred)` badge. Neutral `Sequential Views` label for ordinary view structs. |
| **CE Builder Protocol** | Module traits `ceBuilder`, `ceFlatYield`, `ceAsync`, `ceSeq`, plus `[<CeOp>]`, `[<CustomOperation>]` (`SYM_CE_OP_BASE`) | Renders a **CE Syntax Capability Table** (clauses, accepted operand types & `Source` lifts, custom ops) |
| **Module Laws (`prove`)** | `NK_DECL_PROVE` inside `module` or `signature ... end` | Always rendered with statement and tier |
| **Safety Obligations** | `phgObs` and mode-shift `missingPremises` | Compact badge by default. Details appear only with `--show-pending`. |

Every projected contract or law verdict shall be one of the six states specified
in [Interactive Development](interactive-development.md) — `proved`
(`T2`, `T3` or `T4`), `refuted`, `vacuous`, `pending`, `unknown` or `not-dispatched`.

Prose and tags in documentation comments shall not suppress, alter or fabricate
a contract, permission, grade or proof verdict.

NOTE  [Reading a proof dossier](/docs/internals/verification/proof-composition-and-tooling/#reading-a-proof-dossier)
explains how to interpret the verdicts.

Generated documentation shall display **Contracts, Permissions & Proofs** in a
panel separate from author prose. For a sealed module, projected contracts and
laws shall expose only the public signature and shall omit private identifiers
(`CLEF6012`).

NOTE  [Lattice proof annotations](/docs/tooling/leveling-up-with-lattice/#proofs-while-you-write)
illustrate the presentation of proof details in an editor.

## 6. Verifiable Doctests (` ```clef `)

`clef test --doc` and `clef doc` shall process fenced `clef` code blocks in
documentation comments according to their info strings.

| Info String | Verification Behavior |
|---|---|
| `` ```clef `` | The documented module is opened automatically. The snippet compiles, ProofKernel reports zero violated or unsettled obligations, and the snippet executes. |
| `` ```clef,check `` | The snippet undergoes lexical analysis, parsing, type checking and ProofKernel verification without execution. |
| `` ```clef,prove `` | Strict proof mode requires static discharge of all `prove`, `require` and `ensure` clauses, with zero violated, unsettled, vacuous or pending obligations. |
| `` ```clef,compile_fail `` | Compilation fails. |
| `` ```clef,compile_fail(CCSxxxx) `` | Compilation fails with the exact specified diagnostic code `CCSxxxx`. |
| `` ```clef,ignore `` | Only syntax highlighting applies. The snippet is neither compiled nor executed. |

Lines beginning with `# ` (a number sign followed by a space) in a `clef` doctest block shall follow the block's verification mode and be omitted from rendered documentation and hover. Directives such as `#if`, `#else`, `#endif` and `#nowarn` do not begin with that prefix.

## 7. Incremental Compilation and `FileDocs` Architecture

During `clef build` and `clef check`, the lexer shall discard documentation
comments without allocating AST or PHG nodes. Only the Pass 1a-doc scan
specified in [Section 1](#1-scope-and-design-principles) reads the attached
tag lines and writes `DocAttr`.

`clef-lsp`, `clef doc` and `clefx` shall derive an immutable `FileDocs` table
from the source syntax. Each entry has the following form.

```text
canonicalAddress -> { rawSpan, summaryMd, bodyMd, tags, extensions, links, doctests }
```

A documentation-only edit shall refresh the affected `FileDocs` entries in place
and update `DocAttr` for changes to the five discovery and lifecycle tags. If the
[trivia conditions](lexical-analysis.md#semantic-invariance-of-trivia-and-source-offsets)
hold, the edit shall not change `SemanticRealizationDigest` or
`CanonicalProofSupportDigest` and shall not trigger a new ProofKernel run.

Hover, `clef doc` and `ClefPak` shall join `FileDocs[addr]` with `Dossier[addr]`
by canonical address `addr` to present prose with the settled contracts,
permissions and proof verdicts.

## 8. Interchange Format (`clef.doc.v1`) and Downstream Consumers

`clef doc --emit-json` emits a deterministic plain-data JSON artifact (`schema: "clef.doc.v1"`) containing `package` metadata, `modules[]` (with `address`, `summary`, `bodyMarkdown`, `laws[]`, and `items[]` carrying `address`, `kind`, `visibility`, `docGroup`, `lifecycle`, `mustUse`, `signature`, `docs`, and `projection`).

`clef doc --diff <v1.json> <v2.json>` shall compare two `clef.doc.v1` snapshots
for changes to type signatures and behavioral compatibility. The comparison
shall flag stronger `require` clauses, weaker `ensure` clauses, widened
`AccessLattice` permissions, loss of `gradeZero` and removed computation
expression overloads.

`clef doc --llms` shall produce a compact Markdown API index (`llms.txt`)
and module summaries from `clef.doc.v1`. These include exact signatures,
preconditions, postconditions, access permissions, resource indicators,
computation expression syntax tables and one-line summaries.
`ClefPak` hosts these outputs automatically.

<a id="9-diagnostics-doc0001doc0015-ccs8900ccs8902"></a>
## 9. Diagnostics (`DOC0001`–`DOC0015`, `CCS8900`, `CLEF2002`, `CLEF2003`)

Documentation diagnostics (`DOC` codes) are warnings in `clef doc` and
`clef-lsp`. The `--deny-warnings` option promotes them to errors in `clef doc`.
They shall not block an ordinary `clef build`.

An ordinary `clef build` reports `CCS8900` when a caller discards a result
marked `[<MustUse>]` without binding it or passing it to `ignore`. For a reference
to a declaration marked `@experimental:` or `@deprecated:`, the implementation
shall issue `CLEF2002` or `CLEF2003` respectively unless the warning is
suppressed by a preceding [`#nowarn` directive](lexical-analysis.md#nowarn)
in the file containing the reference. Suppression affects subsequent uses in
that file. It does not remove the tag or change the documentation of the
declaration.

**EXAMPLE**  `#nowarn 2003` suppresses the warning for subsequent references
to `sliceLegacy` in the same file. A reference to `parseIndex` still produces
`CLEF2002` if that warning is active.

| Code | Name | Condition |
|---|---|---|
| `DOC0001` | `LegacyXmlDocTag` | Legacy XML tag (`<summary>`, `<param>`, `<cref>`) found in a doc comment. |
| `DOC0002` | `DetachedDocComment` | `///` or `///{ ... }///` block does not precede a documentable item. |
| `DOC0003` | `MissingPublicDoc` | *(Opt-in lint)* Exported `signature` / public API item lacks a doc summary. |
| `DOC0004` | `UnknownDocParam` | `@param <name>:` or `@typeparam <'T>:` does not match a declared parameter of the attached item. |
| `DOC0010` | `UnresolvedDocLink` | Intra-doc link `` [`...`] `` does not resolve in the item's lexical scope. |
| `DOC0011` | `AmbiguousDocLink` | Intra-doc link matches multiple items without a kind disambiguator. |
| `DOC0012` | `PrivateDocLink` | Public documentation links to a signature-hidden (`CLEF6012`) item. |
| `DOC0013` | `DoctestFailed` | A `` ```clef ``, `` ```clef,check `` or `` ```clef,prove `` doctest failed a compilation, proof or execution step required by its mode. |
| `DOC0014` | `DoctestExpectedErrorMismatch` | A `` ```clef,compile_fail `` or `` ```clef,compile_fail(CCSxxxx) `` doctest compiled successfully, or a specified diagnostic code did not match. |
| `DOC0015` | `InvalidDocExampleTarget` | An `` @example: [`Symbol`] `` references a missing, non-function, or failing test/example target. |
| `CCS8900` | `MustUseDiscarded` | Return value of a `[<MustUse>]` function or type silently discarded without binding or explicit `ignore`. |
| `CLEF2002` | `ExperimentalApiUsed` | Reference to a symbol whose attached doc block carries `@experimental:`. |
| `CLEF2003` | `ObsoleteApiUsed` | Reference to a symbol whose attached doc block carries `@deprecated:`. |
