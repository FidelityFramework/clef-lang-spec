---
key: spine-0212
title: Spine 212: source documentation comments and @-tag lifecycle diagnostics
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-15:** Pass 1a-doc extracts the closed five `@`-tags (`@group:`, `@deprecated:` -> `CCS8902`, `@experimental:` -> `CCS8901`, `@unlisted`, `@advanced`) from attached `///` / `///{ ... }///` CommonMark documentation blocks while keeping documentation comments strictly inert to type checking, Baker saturation, ProofKernel verdicts, and semantic/proof digests. The project owner's words: "1". The alternative considered was moving deprecation and experimental warnings to `[<Deprecated>]` / `[<Experimental>]` attributes so comments emit zero compiler diagnostics. The other calls in this set are proposals in their wording.

Enters Clef's Markdown-first source documentation system and structured lifecycle tags from `source-documentation.md`, complementing set 18 (unified `//`, `///`, `//{ ... }//`, `///{ ... }///` comment lexer) and RFC 0008:
- **Zero XML ceremony, zero inner-doc prefix:** Documentation blocks use CommonMark Markdown plus extensible `@tag [target]:` directives (no XML `<summary>`/`<param>`/`<cref>`, no `//!`/`///!` inner-doc syntax).
- **Declaration attachment:** A contiguous `///` line block or `///{ ... }///` block immediately preceding a documentable item (with optional `[<...>]` attributes between and zero blank lines) attaches to that item; a blank line or ordinary `//` comment detaches it. On a sealed module, `signature` documentation is authoritative for external consumers (falling back to implementation documentation when omitted, never exposing hidden helpers).
- **Single-authority proof & contract auto-projection:** `require`, `ensure`, `decreases`, `prove`, access kinds, and verification verdicts are projected directly from the settled PHG — never hand-duplicated or overridden by comments.
- **Parse-only trivia invariance & Pass 1a-doc structured tags:** Editing documentation prose never alters type checking, Baker saturation, ProofKernel verdicts, or semantic/proof digests. The sole closed exception is **Pass 1a-doc**, which scans only normalized lines starting with `@` for five fixed discovery/lifecycle tags — `@group:`, `@deprecated:`, `@experimental:`, `@unlisted`, and `@advanced` — emitting **`CCS8902`** on uses of `@deprecated:` items and **`CCS8901`** on uses of `@experimental:` items without parsing Markdown.

That surfaces one classic language-design trade-off: **should compiler-emitted lifecycle diagnostics (`@deprecated:` -> `CCS8902`, `@experimental:` -> `CCS8901`) come from `///` documentation comments (Pass 1a-doc, matching `source-documentation.md` & RFC 0008), OR should deprecation/experimental warnings live on bracketed attributes (`[<Deprecated(...)>]`, `[<Experimental(...)>]`) so comments are 100% pure trivia that never emit compiler diagnostics?**

```
source documentation & lifecycle tags (source-documentation.md)
├─ unified // comments            /// line blocks & ///{ ... }/// block docs; CommonMark Markdown; zero XML
├─ declaration attachment         immediately before item (zero blank lines; [<...>] allowed between); signature wins
├─ proof/contract auto-projection require/ensure/decreases/prove projected from PHG, never overridden by comments
└─ lifecycle warnings (@deprecated: CCS8902, @experimental: CCS8901, plus @group:/@unlisted/@advanced)
   ├─ Pass 1a-doc extracts the closed 5 @-tags from /// blocks (comments stay inert to types/proofs)  (decided)
   └─ or move deprecated/experimental to [<Deprecated>] / [<Experimental>] attributes (comments 100% pure trivia) (not chosen)
```

Where each entry comes from: `source-documentation.md` §§1–3 (lines 10–140); sets 18, 160, and 162.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| How do `///` and `///{ ... }///` blocks attach to declarations? | A contiguous doc block immediately preceding a documentable item (optional `[<...>]` attributes allowed between, zero blank lines) attaches to it; a blank line or `//` comment detaches it; on a sealed module, `signature` docs take precedence | `term.doc-comment`, `rule.doc-comment.attachment` |
| May documentation comments affect types, proofs, or semantic digests? | Never: free-form prose, Markdown, and non-lifecycle `@`-tags are strictly parse-only trivia that cannot alter type checking, Baker saturation, ProofKernel verdicts, or semantic/proof digests | `rule.doc-comment.parse-only-invariance` |
| Does Clef support XML doc tags (`<summary>`) or inner-doc (`//!`) comments? | No: CommonMark Markdown + `@tag:` directives only, with no XML doc schema and no inner-doc prefix | `rule.doc-comment.markdown-only` |
| How are `@deprecated:` (`CCS8902`) and `@experimental:` (`CCS8901`) lifecycle diagnostics declared? | Via the closed five-tag set (`@group:`, `@deprecated:`, `@experimental:`, `@unlisted`, `@advanced`) scanned from attached `///` blocks in Pass 1a-doc without parsing Markdown (decided) | `term.doc-lifecycle-tag`, `rule.doc-tag.deprecated-warning`, `rule.doc-tag.experimental-warning` |

**In a program.**

```clef
/// @deprecated: Use `View.slice`.
let sliceLegacy (v: View<int>) lo hi = ...
```

| Event | Outcome (Option 1: Pass 1a-doc `@`-tags) | Outcome (Option 2: `[<Deprecated>]` / `[<Experimental>]` attributes) |
|---|---|---|
| Calling `sliceLegacy v 0 4` | emits `CCS8902` warning naming `"Use View.slice."` | no compiler warning from `///`; requires `[<Deprecated("...")>]` |
| Editing prose in `///` above a function (leaving `@`-tags unchanged) | zero change to semantic/proof digests or ProofKernel cache | same |
| Putting a blank line between `/// @deprecated: ...` and `let f x = x` | detaches the doc block (no `CCS8902` attached to `f`) | n/a |
| Calling an item marked `/// @experimental: Pre-1.0` | emits `CCS8901` warning | requires `[<Experimental("...")>]` |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `CCS8901` (`@experimental:`) and `CCS8902` (`@deprecated:`) are lightweight metadata diagnostics that never alter type inference, Baker saturation, or ProofKernel verdicts | `rule.doc-comment.parse-only-invariance` and `rule.doc-tag.lifecycle-diagnostics` |
| Adding, removing, or editing any of the 5 structured tags updates only `DocAttr` metadata and `FileDocs`, never `SemanticRealizationDigest` or `CanonicalProofSupportDigest` | `source-documentation.md` §1 item 4 |
| Under Option 2, `///` comments are 100% pure trivia with zero compiler diagnostics, while `[<Deprecated>]` / `[<Experimental>]` move back into the retained attribute set | Option 2 |

**Three calls I made.**

1. **Keep Pass 1a-doc extraction of the closed 5 `@`-tags (`@group:`, `@deprecated:` -> `CCS8902`, `@experimental:` -> `CCS8901`, `@unlisted`, `@advanced`) from attached `///` blocks, matching `source-documentation.md` §§1–2.** This was the question of the set, and it is decided so: it keeps deprecation and experimental status right beside the Markdown prose explaining the migration without adding attributes, while keeping comments strictly inert to types and proofs.
2. **Enter `CCS8901` and `CCS8902` directly from `source-documentation.md` line 27** as `SHOULD NOT` program rules (`raises=diag.CCS8901`, `raises=diag.CCS8902`).
3. **Enter `sec.lexical.documentation` under `ch.lexical-structure` right after `sec.lexical.trivia` (set 18).**

**The alternative, not chosen.** Keep `///` and `///{ ... }///` comments 100% pure non-diagnostic trivia (for `clef doc` and editor hover only), and declare deprecation/experimental compiler warnings through attributes (`[<Deprecated("...")>]` / `[<Experimental("...")>]`) instead of comment tags.

**Left to later sets.**

- Intra-doc symbol link resolution (`[Foo.bar]`) and verifiable Markdown doctest runner rules (`source-documentation.md` §§4–6).

**Found in the chapters, not resolved.**

- **`source-documentation.md` line 101** specifies `DOC0002` for detached doc comments under `clef doc` (tool-level lint, not a core compilation error).

:::add{key=sec.lexical.documentation kind=section parent=ch.lexical-structure after=sec.lexical.trivia}
# Source documentation and lifecycle tags
Markdown documentation comments, declaration attachment, parse-only trivia invariance, and Pass 1a-doc lifecycle diagnostics.
:::

:::add{key=term.doc-comment kind=term parent=sec.lexical.documentation forms="documentation comment,documentation comments,doc block"}
# documentation comment
A contiguous `///` line block or `///{ ... }///` block comment formatted in CommonMark Markdown and attached to an immediately following documentable declaration.
:::

:::add{key=term.doc-lifecycle-tag kind=term parent=sec.lexical.documentation after=term.doc-comment forms="lifecycle tag,lifecycle tags,structured doc tag"}
# lifecycle tag
One of the closed five `@`-tag directives (`@group:`, `@deprecated:`, `@experimental:`, `@unlisted`, `@advanced`) scanned from an attached [documentation comment][term.doc-comment] during Pass 1a-doc without parsing Markdown.
:::

:::add{key=diag.CCS8901 kind=diagnostic parent=sec.lexical.documentation code=CLEF2002}
# CCS8901
A program references a declaration marked with `/// @experimental:`.
:::

:::add{key=diag.CCS8902 kind=diagnostic parent=sec.lexical.documentation after=diag.CCS8901 code=CLEF2003}
# CCS8902
A program references a declaration marked with `/// @deprecated:`.
:::

:::add{key=rule.doc-comment.attachment kind=rule parent=sec.lexical.documentation keyword=SHALL binds=term.party.implementation
       subject=term.doc-comment}
The implementation SHALL attach a contiguous [documentation comment][term.doc-comment] to the immediately following documentable declaration (permitting retained `[<...>]` annotations between them with zero intervening blank lines or ordinary `//` comments), giving `signature` documentation precedence on sealed [modules][term.module].
:::

:::add{key=rule.doc-comment.parse-only-invariance kind=rule parent=sec.lexical.documentation keyword="SHALL NOT" binds=term.party.implementation
       subject=term.doc-comment}
The implementation SHALL NOT allow [documentation comment][term.doc-comment] prose, Markdown, or [lifecycle tags][term.doc-lifecycle-tag] to alter type checking, Baker saturation, ProofKernel verdicts, or semantic and proof digests.
:::

:::add{key=rule.doc-comment.markdown-only kind=rule parent=sec.lexical.documentation keyword=SHALL binds=term.party.implementation
       subject=term.doc-comment}
The implementation SHALL interpret [documentation comments][term.doc-comment] as CommonMark Markdown with `@tag:` directives (with no XML documentation tags and no `//!`/`///!` inner-doc syntax) and auto-project contracts and verification verdicts solely from the settled program hypergraph.
:::

:::add{key=rule.doc-tag.deprecated-warning kind=rule parent=sec.lexical.documentation keyword="SHOULD NOT" binds=term.party.program
       subject=term.doc-lifecycle-tag raises=diag.CCS8902}
A program SHOULD NOT call or reference a declaration carrying a `/// @deprecated:` [lifecycle tag][term.doc-lifecycle-tag].
:::

:::add{key=rule.doc-tag.experimental-warning kind=rule parent=sec.lexical.documentation keyword="SHOULD NOT" binds=term.party.program
       subject=term.doc-lifecycle-tag raises=diag.CCS8901}
A program SHOULD NOT call or reference a declaration carrying a `/// @experimental:` [lifecycle tag][term.doc-lifecycle-tag] without acknowledging its experimental status.
:::
