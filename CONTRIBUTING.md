# Contributing to the Clef Language Specification

The files in `spec/` are the specification. Change the language by editing them directly, on a branch from `main`, and run the check before proposing the change:

```sh
dotnet fsi --nologo --exec scripts/check-spec.fsx
```

## Verbal forms

Write in lowercase, following ISO/IEC Directives, Part 2, clause 7:

| Form | Meaning |
|---|---|
| *shall*, *shall not* | requirement |
| *should*, *should not* | recommendation |
| *may* | permission |
| *can*, *cannot* | possibility or capability |

Do not write *must*. Notes, examples and rationale are informative and do not state requirements.

## Structure

- **Clause 3** holds every defined term. A term entry gives the term, an anchor `term.<name>`, and a definition that can replace the term in a sentence. A definition states no requirement; requirements on a term go in the clause that specifies it.
- **Clauses 4 to 12** hold the requirements. Each requirement is one paragraph, preceded by its anchor:

  ```
  <a id="rule.region.lifetime-containment"></a>
  **[12.1.1/1]** A program shall not let a view, reference, or value outlive the memory region that backs its storage ... Diagnostic: [`CLEF7027`](annex-a-diagnostics.md#CLEF7027).
  ```

  A requirement on a program names the diagnostic an implementation reports when the program does not meet it, or states "No diagnostic is required" with the reason.
- **Grammar** is written in `ebnf` blocks under a *Syntax* subclause. Each production `name := ...` has the anchor `gram.<name>`, and every nonterminal it uses has a production.
- **Annex A** lists every active diagnostic code, in code order, with the anchors `CLEFnnnn` and `diag.<name>` and links to the requirements that raise it.

Anchors are permanent: implementations cite them. Renumbering a subclause does not change an anchor. Removing a requirement removes its anchor; do not reuse it for a different requirement.

Links between clauses use the file name and anchor, for example `[region](03-terms-and-definitions.md#term.region)`, so they work in the source and on the website.

## Revisions

A change to the text of a requirement, or a new or removed requirement, is recorded as a revision:

```sh
dotnet fsi --nologo --exec scripts/check-spec.fsx -- --revise "Short subject of the change"
```

This assigns the next revision number, records it in `registry/revisions.json` against each changed, added or removed requirement, and adds a row to Annex B. Commit the revision with the text it records.

## Diagnostic codes

Assign a new code with:

```sh
dotnet fsi --nologo --exec scripts/check-spec.fsx -- --new-diagnostic <band> diag.<name>
```

The bands are listed at the start of Annex A. Then add the diagnostic's entry to Annex A and name its code in the requirement that raises it. A retired code is never assigned again.

## Viewing the result

The rendered specification is published at [clef-lang.com/spec/draft/](https://clef-lang.com/spec/draft/) by [clef-lang-site](https://forge.spkez.dev/FidelityFramework/clef-lang-site), whose Hugo module mounts this repository's `spec/` directory. For a local preview of uncommitted edits, follow the site's instructions for a local module replacement.
