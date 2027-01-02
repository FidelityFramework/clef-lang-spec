# Contributing to the Clef Language Specification

All work lands on `main`. Do not leave long-lived branches in this repository.

## Single source of truth

The repository separates human-authored chapters from machine-checked registries so prose edits and compiler traceability never conflict:

1. **Prose chapters (`spec/*.md`, weights `1`..`720`)** are the authoritative specification text and are edited directly. Every chapter carries Hugo YAML front matter (`title`, unique `weight`, `category`, `status`) so [clef-lang-site](https://forge.brdpt.dev/FidelityFramework/clef-lang-site) mounts `spec/` directly.
2. **Registries (`registry/diagnostics.json`, `registry/revisions.json`)** are the machine source of truth for `CLEF1001`..`CLEF7999` diagnostic codes, permanent retirement tombstones, revision history, and stable `rule.*` identifiers referenced by compiler `/// @spec-rule:` and `/// @spec-diag:` pins.
3. **Generated annexes (`spec/annex-a-diagnostics.md`, `spec/annex-b-revision-history.md`)** are rendered deterministically from `registry/` and checked byte-for-byte. Never edit them by hand.

## Mandatory check and pre-commit hook

Enable the tracked pre-commit hook once per clone:

```sh
git config core.hooksPath .githooks
```

Or run the checker directly:

```sh
dotnet fsi --nologo --exec scripts/check-spec.fsx
```

## Common tasks

### Editing specification prose

Edit the relevant chapter in `spec/*.md` directly. Keep links relative to `spec/` (for example `[Memory Regions](memory-regions.md)` or `[Incremental + Observable](incremental-computation.md#113-incremental--observable)`), keep front matter weights unique, and run `scripts/check-spec.fsx`.

### Recording a specification revision

When a normative rule changes or a new compiler-traced `rule.*` key is added:

```sh
dotnet fsi --nologo --exec scripts/check-spec.fsx -- \
  --record-revision "Short subject of the change" \
  --rule rule.existing.changed-rule \
  --add-rule rule.new.rule-id:program
```

This increments `latest` in `registry/revisions.json`, records the revision and rule impacts, and refreshes `spec/annex-b-revision-history.md`.

### Allocating a new diagnostic code

Allocate the next free code in a band rather than picking a number by hand:

```sh
dotnet fsi --nologo --exec scripts/check-spec.fsx -- \
  --new-diagnostic types diag.types.example-error \
  --severity error \
  --summary "One-sentence description of the rejected condition." \
  --rule rule.types.example-rule
```

This allocates the next free `CLEFnnnn` code in `registry/diagnostics.json`, verifies it cannot collide with any active or retired code, marks the raising rule's `diagnostic` flag in `registry/revisions.json`, and refreshes `spec/annex-a-diagnostics.md`. Retired codes are never reassigned.

### Regenerating Annex A and Annex B

If you edit `registry/diagnostics.json` or `registry/revisions.json` directly, sync the generated annexes before committing:

```sh
dotnet fsi --nologo --exec scripts/check-spec.fsx -- --sync-annexes
```

### Checking compiler trace pins

Verify every `/// @spec-rule:` and `/// @spec-diag:` pin in a sibling `clef` checkout against the current registries (pass `--verbose` to list stale pins or `--strict-stale` to fail on them):

```sh
dotnet fsi --nologo --exec scripts/check-spec.fsx -- --check-trace ../clef
```

## Viewing the published result

The rendered specification is published at [clef-lang.com/spec/](https://clef-lang.com/spec/) by `clef-lang-site`, whose Hugo module mounts `spec/`.
