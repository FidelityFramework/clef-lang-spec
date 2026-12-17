# Clef Specification Spine — Entry Schema, Checks & Traceability Reference

Normative format authority: `clef-lang-spec/spine/FORMAT.md`.
SQL integrity queries: `clef-lang-spec/spine/checks/10-spine-check.sql` and `17-enforcement-table.sql`.
Runners: `clef-lang-spec/scripts/{check-spine,sync-diagnostics,render-chapter,trace-impl}.fsx` via `dotnet fsi --nologo --exec`.

## 1. File Naming & Front Matter

- Active change sets live at `clef-lang-spec/spine/NNNN-slug.md` (4-digit zero-padded sequence number, lowercase hyphenated slug).
- Withdrawn sets live under `clef-lang-spec/spine/withdrawn/` and are excluded from `spine/*.md` globs.

```yaml
---
key: spine-0238
title: Spine 238: short topic description
track: rfc
status: draft
---
```

## 2. Narrative Sections (Above the Blocks)

Every change set opens with concise human-readable prose:
1. `## Summary` — summary, dated `**Decided YYYY-MM-DD:**` line (quoting the owner's exact words once decided), ASCII scope tree, and `Where each entry comes from:` provenance line.
2. `**What the set says.**` — `Question | Answer | Rule` table.
3. `**In a program.**` — `Written | Outcome` table using spine-accurate native RFC 0008 syntax.
4. `**What follows, with no rule here.**` — `Fact | From` table.
5. `**Calls I made.**`, `**The alternative.**`, `**Left to later sets.**`, `**Found in the chapters, not resolved.**`.

When revising an earlier set, edit that set directly and append `**Changed YYYY-MM-DD:** <what changed and why, citing set N>.` (never use `:::alter`).

## 3. Entity & Relation Blocks

Blocks are parsed by `spine/checks/10-spine-check.sql` using `(?sm)^:::(\w+)\{([^}]*)\}[ \t]*\n(.*?)^:::[ \t]*$`.

### `:::add` Block

```markdown
:::add{key=term.example kind=term parent=sec.example after=term.prev forms="example,examples"}
# example
Body text with cross-references written as `[visible text][target.key]`.
:::
```

- **Allowed `kind` values:** `chapter`, `section`, `term`, `rule`, `diagnostic`, `grammar`, `construct`, `note`, `ref`, `view`, `list`, `thm`.
- **Key prefixes:** `ch.`, `sec.`, `term.` (nested term `parent` MUST equal `key` minus its final `.segment`), `rule.`, `gram.` (`gram.` + LHS nonterminal), `diag.`, `kw.`, `note.`, `ref.`, `view.`, `list.`, `thm.`.
- **Rule attributes (`kind=rule`):**
  - `keyword=SHALL` | `keyword="SHALL NOT"` | `keyword=SHOULD` | `keyword="SHOULD NOT"` | `keyword=MAY` — body MUST contain this exact RFC 2119 keyword once; non-rule blocks MUST NOT contain uppercase `SHALL`, `SHOULD`, or `MAY`.
  - `binds=term.party.{implementation|program|project|platform-description}`.
  - `subject=<key>` (and optional `outcome=<key>`, `cond=<k1>,<k2>`).
  - `raises=diag.<name>` OR `no_diag="<reason>"` — required for `SHALL`/`SHALL NOT` rules binding `program`, `project`, or `platform-description`.
- **Diagnostics (`kind=diagnostic`):**
  - Carry `code=CLEFxxxx` allocated/retired automatically by `scripts/sync-diagnostics.fsx -- --write-spine --write-catalog` (persistent ledger: `spine/diagnostics-registry.json`, bands `CLEF1001`–`CLEF7999`; retired codes are tombstoned forever).
- **Grammar productions (`kind=grammar`):**
  - First non-empty line starts with `<nonterminal> := ...`; `key` MUST equal `gram.<nonterminal>`; every unquoted lowercase RHS identifier is a nonterminal and MUST be defined in the same or an earlier set.

### `:::relate` Block

```markdown
:::relate{from=rule.specific kind=exception_to to=rule.general}
:::
```

Both `from` and `to` MUST exist in set `<= rel.seq`. `trace-impl.fsx` propagates `:::relate` edges automatically when computing impacted `@spec-rule:` pins.

## 4. The 11 DuckDB Integrity Checks (`scripts/check-spine.fsx`)

Every check must return **0 rows**:
1. **Rule party binding** — every `rule` binds a valid child of `term.party`.
2. **Program/project/platform diagnostic coverage** — every `SHALL`/`SHALL NOT` rule binding `program`, `project`, or `platform-description` has `raises=diag.*` or `no_diag="..."`.
3. **No dangling references** — every `[text][key]`, `parent`, `subject`, `outcome`, `raises`, `binds`, and `cond` resolves.
4. **No forward references** — no entry in set `N` references a key added in set `> N`.
5. **Valid relation endpoints** — every `:::relate` has both `from` and `to` defined in set `<= rel.seq`.
6. **Unique keys** — no duplicate `key` across `spine/*.md`.
7. **RFC 2119 keyword hygiene** — every `rule` contains its declared `keyword` exactly once; no non-rule contains uppercase `SHALL`/`SHOULD`/`MAY`.
8. **Hierarchical term parentage** — nested `term.*` has `parent == key` minus final `.segment`.
9. **Grammar key & nonterminal hygiene** — `key == 'gram.' || lhs` and every RHS nonterminal exists in set `<= current`.
10. **No unused terms** — every top-level `term` tree is referenced outside its own subtree.
11. **No enforcement accept/reject clash** — no `(enforcement class, standing, policy)` cell both accepts and rejects.

## 5. Rendering & Source Traceability (`FORMAT.md` §9)

- **Rendering (`scripts/render-chapter.fsx`):** Emits Pattern B prose with Pattern A dotted anchors (`{#rule.xxx}`, `{#sec.xxx}`, `{#term.xxx}`, `{#diag.xxx}`) into `spec/00`–`09` + `spec/diagnostics-catalog.md` (updating `spec/Catalog.json`) and Pattern C tables into `matrix/`.
- **Source Traceability (`scripts/trace-impl.fsx`):**
  - Doc-comment annotations attached directly above `let`/`val`/`type`/`module` declarations in `.clef` (and `.fs`/`.fsx`) files:
    - `/// @spec-rule: rule.foo.bar@0235, rule.baz@0168`
    - `/// @spec-diag: CLEF7003@0235, CLEF2009@0018`
    - `/// @spec-test: rule.whitespace.no-tab@0018, CLEF2009@0018`
    - `/// @spec-set: 0235`
  - Every target MUST carry a 4-digit `@NNNN` change-set pin (`--require-pins`).
  - Impact propagation flags an annotation `STALE` whenever a later change set (`> NNNN`) adds a `:::relate` edge targeting that rule or adds a new rule raising that diagnostic.
  - Run `dotnet fsi --nologo --exec scripts/trace-impl.fsx -- --write-matrix --require-pins` to refresh `matrix/implementation-trace.{json,md}`.
