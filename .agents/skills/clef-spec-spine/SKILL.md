---
name: clef-spec-spine
description: >-
  Use when authoring, revising, checking, rendering, or tracing the Clef
  specification spine (`clef-lang-spec/spine/NNNN-*.md`), running the DuckDB
  spine integrity checks (`scripts/check-spine.fsx`), syncing diagnostic codes
  (`scripts/sync-diagnostics.fsx`), rendering `spec/` and `matrix/`
  (`scripts/render-chapter.fsx`), or updating source traceability pins
  (`scripts/trace-impl.fsx`).
---

# Clef Specification Spine

## Overview

The normative Clef Language Specification lives inside **`clef-lang-spec/spine/`** as ordered Markdown change sets (`spine/NNNN-slug.md`, `237` active sets) governed by `clef-lang-spec/spine/FORMAT.md`. From `spine/`, idiomatic `.fsx` tooling validates integrity via 11 DuckDB checks, assigns persistent `CLEF1001`–`CLEF7999` diagnostic codes, renders the 11-clause human specification (`spec/00`–`09` + `diagnostics-catalog.md`) and rule matrices (`matrix/`), and verifies source-to-spec traceability (`matrix/implementation-trace.{json,md}`).

The legacy 67-chapter specification is preserved read-only under `clef-lang-spec/archive/spec/` for historical provenance only.

## Hard Invariants (Never Violate)

1. **Author in `clef-lang-spec/spine/`, never hand-edit rendered outputs.** Edit `spine/NNNN-slug.md` (and `spine/FORMAT.md` when amending the format), then regenerate `spec/` and `matrix/` via `scripts/render-chapter.fsx`. Never modify `archive/spec/`.
2. **STOP-BEFORE-EDIT on normative conflicts.** Never silently alter an existing owner decision, relax a hygiene gate in `Build/SpecChecks.fs`, or invoke `rocq`/`coqc`/`coqdep`/`rocqchk` directly (always use `.\build.ps1`).
3. **Invariant 8 (Only what exists).** Anything Clef drops or does not have gets **zero** term, rule, grammar production, or diagnostic. Do not add "forbids X" entries for retired/absent constructs.
4. **The owner's decision is the normative spec.** Never argue from `archive/spec/` against an owner decision. Quote the owner's exact words in `**Decided YYYY-MM-DD:** …`.
5. **No forward references & no `:::alter`.** An entry or grammar production in set `N` must never reference a key or nonterminal first added in set `> N`. To revise an earlier set, edit that earlier file directly and append `**Changed YYYY-MM-DD:** …`.
6. **Idiomatic `.fsx` / `.clefx` scripts only.** Never add `.ps1` spine scripts. Always run `.fsx` tools with `dotnet fsi --nologo --exec`.

## Interactive Spine Authoring Workflow

When working through new specification sets with the owner:

1. **Search the spine first:** Check `spine/*.md` for existing terms, rules, and earlier `**Decided**` lines before drafting; read `archive/spec/` read-only for provenance.
2. **Use a single persistent `Spine Drafter & Checker` subagent** (if pipelining multiple independent sets) so the owner has near-zero wait between sets; never spawn a new drafter per set.
3. **Follow the Remote-Control-friendly presentation contract:** open with `ETA: <n>s`, include a concise `> **Insight**` block, ASCII hierarchy tree, concrete-examples table, clickable `file:///` links, and end with **one crisp question and numbered plain-text choices**.
4. **Keep examples spine-accurate:** use native RFC 0008 syntax (`type ... : struct`, `let literal`, `[]` empty array, `Empty` empty list, `byref`/`inref`/`outref`/`ReadOnlyView`, `/// @deprecated:`). Never use retired attributes or dropped syntax (`^a`, `module rec`, `Cold<'T>`, `defaultValue`).

## Change-Set Schema & Checks

Read [references/entry-schema-and-checks.md](./references/entry-schema-and-checks.md) and `clef-lang-spec/spine/FORMAT.md` for the exact `:::add` / `:::relate` block schema, all 11 DuckDB checks (`spine/checks/10-spine-check.sql`, `17-enforcement-table.sql`), and §9 source traceability annotations (`@spec-rule:`, `@spec-diag:`, `@spec-test:`, `@spec-set:` with `@NNNN` pins).

## Standard Verification & Rendering Commands

Run from `clef-lang-spec/` (always passing `--nologo --exec` to `dotnet fsi`):

```powershell
# 1. Run all 11 DuckDB integrity checks + diagnostic registry verification
dotnet fsi --nologo --exec scripts/check-spine.fsx

# 2. Allocate/retire CLEF1001..CLEF7999 diagnostic codes (persistent tombstones in spine/diagnostics-registry.json)
dotnet fsi --nologo --exec scripts/sync-diagnostics.fsx -- --write-spine --write-catalog

# 3. Render human specification (spec/00..09 + diagnostics-catalog.md, Pattern B + Pattern A anchors) and matrix/ (Pattern C)
dotnet fsi --nologo --exec scripts/render-chapter.fsx -- --all

# 4. Scan compiler/library/test @spec-* pins, propagate :::relate/diagnostic impact, and update matrix/implementation-trace.{json,md}
dotnet fsi --nologo --exec scripts/trace-impl.fsx -- --write-matrix --require-pins

# 5. Mandatory CI & drift gates
.\build.ps1 ci
.\build.ps1 runners run --name extraction-drift-gate
```

Expected clean output:
- `check-spine.fsx`: `checks with rows: 0 of 11`, `diagnostic registry checks: 0 issues`
- `trace-impl.fsx`: `warnings=0, errors=0` (review any newly surfaced `STALE:` pins honestly — never bump a pin without verifying or updating the implementing code!)
- `.\build.ps1 ci` & `extraction-drift-gate`: `exitCode: 0`

## Common Pitfalls

| Pitfall | Fix |
|---|---|
| DuckDB prints box tables and check parser reports false failures | Always pass `-markdown` to `duckdb.exe` (`scripts/check-spine.fsx` handles this automatically). |
| `dotnet fsi` hangs waiting on stdin | Always pass `dotnet fsi --nologo --exec`. |
| Editing `spec/*.md` directly instead of `spine/NNNN-*.md` | Hand edits to `spec/*.md` are overwritten on next render — always edit `spine/*.md` and run `scripts/render-chapter.fsx`. |
| Referencing a key added in a later set | DuckDB check #4 rejects forward links; keep queued draft sets independent and link only to earlier sets. |
| Bumping `@NNNN` pins without fixing the underlying compiler gap | Only bump an `@NNNN` pin after verifying the implementation satisfies the impacting change set (or fixing the gap with R2G tests). |
| Forgetting `clef-lang-site` after pushing spec changes | When publishing spec updates to the website, update `hugo/go.mod` + `hugo/go.sum` pin in `clef-lang-site` and run `cli/tests/GraphTests.fsx`. |
