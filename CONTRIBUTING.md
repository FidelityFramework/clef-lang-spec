# Contributing to the Clef Language Specification

The files in `spec/` are the specification. Edit them directly and run the check before proposing a change.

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

Do not write *must*. Use **NOTE** for derived facts and **EXAMPLE** for illustrations. Neither contains requirements, recommendations or permissions. Number each kind independently within its subclause only when it occurs more than once.

## Structure

- **Clause 3** holds every defined term. Each numbered entry gives the term, an anchor `term.<name>`, and a definition that can replace the term in a sentence. A definition states no requirement; requirements on a term go in the clause that specifies it.
- **Clauses 4 to 12** hold the requirements. Each requirement is one paragraph, preceded by its anchor:

  ```
  <a id="rule.region.lifetime-containment"></a>
  **[12.1.1/1]** A program shall not let a view, reference, or value outlive the memory region that backs its storage ... Diagnostic: [`CLEF7027`](annex-a-diagnostics.md#CLEF7027).
  ```

  A requirement on a program names the diagnostic an implementation reports when the program does not meet it, or states "No diagnostic is required" with the reason.
- **Grammar** is written in `ebnf` blocks in Annex C, referenced from the corresponding syntax subclause. Each production `name := ...` has the anchor `gram.<name>`, and every nonterminal it uses has a production.
- **Annex A** lists every active diagnostic code in code order with the anchors `CLEFnnnn` and `diag.<name>`, its description and its severity. “Required by” identifies explicit diagnostic assignments. “Cited in” identifies additional references in rule paragraphs.

The checker reports differences between the catalogue severity and the severity specified by Clause 4 for a violation. Both values and their governing rules are shown together in Annex A while a difference remains unresolved.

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

The bands are listed at the start of Annex A. Set the severity, summary and raising rules in the registry. Add the same information to Annex A and link the code from each rule that raises it. A retired code is never assigned again.

## Viewing the result

The rendered specification is published at [clef-lang.com/spec/draft/](https://clef-lang.com/spec/draft/) by [clef-lang-site](https://forge.spkez.dev/FidelityFramework/clef-lang-site), whose Hugo module mounts this repository's `spec/` directory. For a local preview of uncommitted edits, follow the site's instructions for a local module replacement.
