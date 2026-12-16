---
key: spine-0236
title: Spine 236: source-location literals and #nowarn warning suppression
track: rfc
status: draft
---

## Summary

A change set in `clef-lang-spec/spine/`, closing the remaining lexical-directive and source-location items from sets 21 and 221.

**Decided 2026-12-16:** Option 1 — include `#nowarn` strictly for active warning-severity diagnostics (refusing error-severity, unknown, or retired codes via `diag.directive.invalid-nowarn`), accepting all four code spellings (quoted alphanumeric `"CLEF2003"`, bare alphanumeric `CLEF2003`, quoted number `"2003"`, and bare number `2003`, normalizing numeric forms to the `CLEF` prefix), alongside `__LINE__ : int`, `__SOURCE_FILE__ : string`, and `__SOURCE_DIRECTORY__ : string`. The project owner's words: `"No warn can either take the string, bare alphanumeric word, or the number in a string or bare"`. The alternative considered was omitting `#nowarn` completely under Invariant 8. Sets 21 and 221 are updated the same day. The other calls in this set are proposals in their wording.

Closes the remaining lexical-directive and identifier-replacement items left open by sets 21 (`0021-directive.md` line 36) and 221 (`0221-conditional-compilation-and-fidproj.md` line 70):
- **Compile-time source-location literals (`__LINE__`, `__SOURCE_FILE__`, `__SOURCE_DIRECTORY__`):**
  - `__LINE__` evaluates at compile time to an **`int`** literal giving the 1-based line number of the token (adjusted by any preceding `#line` directive, set 21). Note: `archive/spec/lexical-analysis.md` line 572 carried F#'s legacy `"literal string"` description for `__LINE__`, whereas Clef types `__LINE__` as `int` so line numbers work directly in arithmetic, formatting (`$"{__LINE__}"`), and telemetry records without parsing strings.
  - `__SOURCE_FILE__` evaluates at compile time to a **`string`** literal naming the current source file (adjusted by any preceding `#line` directive).
  - `__SOURCE_DIRECTORY__` evaluates at compile time to a **`string`** literal giving the directory containing the current source file.
  - All three are pure compile-time constants valid in both executable expressions and erased contracts.
- **Scoped warning suppression (`#nowarn`):** Clef includes file-scoped `#nowarn` strictly for active **warning-severity** diagnostics (such as `CLEF2002` `@experimental` and `CLEF2003` `@deprecated` in set 212) — never for `error`-severity diagnostics or unknown/retired codes (`diag.directive.invalid-nowarn`). Each diagnostic code argument may be written in any of four spellings:
  - quoted alphanumeric code: `#nowarn "CLEF2003"`
  - bare alphanumeric word: `#nowarn CLEF2003`
  - quoted number: `#nowarn "2003"` (normalizes to `CLEF2003`)
  - bare number: `#nowarn 2003` (normalizes to `CLEF2003`)

```
source-location literals & #nowarn (closing sets 21 & 221)
├─ __LINE__ : int               1-based line number (reflects #line; pure compile-time constant)
├─ __SOURCE_FILE__ : string     current source file name (reflects #line; pure compile-time constant)
├─ __SOURCE_DIRECTORY__ : string  directory of current source file (pure compile-time constant)
└─ #nowarn directive            strictly for active warning-severity codes (decided 2026-12-16):
   ├─ accepted forms            "CLEF2003" | CLEF2003 | "2003" | 2003 (numeric forms normalize to CLEFxxxx)
   └─ refused                   error-severity, unknown, or retired codes -> diag.directive.invalid-nowarn
```

Where each entry comes from: `archive/spec/lexical-analysis.md`, "Identifier Replacements" (lines 564–572); `archive/spec/program-structure-and-execution.md` lines 159–175; sets 4, 6, 21, 212, and 221.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What types and values do `__LINE__`, `__SOURCE_FILE__`, and `__SOURCE_DIRECTORY__` have? | Pure compile-time literals: `__LINE__ : int` (1-based line number), `__SOURCE_FILE__ : string`, and `__SOURCE_DIRECTORY__ : string`, reflecting any active `#line` directive | `term.source-location-literal`, `rule.source-location.literals` |
| How does `#nowarn` parse its code arguments and which codes may it suppress? | Accepts one or more code arguments written as quoted alphanumeric (`"CLEF2003"`), bare alphanumeric (`CLEF2003`), quoted number (`"2003"`), or bare number (`2003`), normalizing numeric forms to `CLEFxxxx`, and suppresses only active **warning-severity** diagnostics for the remainder of the file; error-severity, unknown, or retired codes are refused (`diag.directive.invalid-nowarn`) (decided 2026-12-16) | `term.lexical-element.directive.nowarn`, `rule.directive.nowarn.code-forms`, `rule.directive.nowarn.warnings-only` |

**In a program.**

| Written | Outcome |
|---|---|
| `let loc = $"{__SOURCE_FILE__}:{__LINE__}"` | accepted (`__SOURCE_FILE__ : string`, `__LINE__ : int`) |
| `let dir : string = __SOURCE_DIRECTORY__` | accepted |
| `#nowarn "CLEF2003"` | accepted: silences `CLEF2003` (`@deprecated`) warning for rest of file |
| `#nowarn CLEF2003` | accepted: bare alphanumeric code form |
| `#nowarn "2003"` / `#nowarn 2003` | accepted: numeric forms normalize to `CLEF2003` |
| `#nowarn "CLEF3049"` / `#nowarn 3049` | refused (`diag.directive.invalid-nowarn`: `error`-severity diagnostic cannot be suppressed) |
| `#nowarn "CCS9999"` / `#nowarn 9999` | refused (`diag.directive.invalid-nowarn`: unknown or retired code) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Suppressing a warning with `#nowarn "CLEF2003"` (or `#nowarn 2003`) prevents `--warnaserror` (set 6) from stopping on that suppressed warning, while errors can never be silenced | `rule.directive.nowarn.warnings-only` and set 6 |
| Because `__LINE__`, `__SOURCE_FILE__`, and `__SOURCE_DIRECTORY__` expand to literal constants, edits that move them onto another line are semantic edits (matching `archive/spec/lexical-analysis.md` line 94) | `rule.source-location.literals` |

**Three calls I made.**

1. **Include `#nowarn` strictly for active warning-severity codes in all four argument spellings (`"CLEF2003"`, `CLEF2003`, `"2003"`, `2003`), refusing error-severity, unknown, or retired codes (`diag.directive.invalid-nowarn`).** Confirmed 2026-12-16. Allowing targeted file-scoped suppression of deprecation (`CLEF2003`) and experimental (`CLEF2002`) warnings during incremental migrations — while making it impossible to ever silence an error — preserves Clef's zero-silent-failure contract while giving clean shorthand forms.
2. **Type `__LINE__` as `int` rather than F#'s legacy `string`**, fixing an ergonomic papercut while noting the divergence from `archive/spec/lexical-analysis.md` line 572 explicitly.
3. **Allocate a permanent `CLEFxxxx` diagnostic code for `diag.directive.invalid-nowarn` via `sync-diagnostics.fsx`.**

**The alternative, not chosen.** Omit `#nowarn` from Clef completely under Invariant 8, keeping warning configuration centralized in `.fidproj` `[compilation]` settings so source files cannot locally hide warnings.

**Left to later sets.**

- None.

**Found in the chapters, not resolved.**

- **`archive/spec/lexical-analysis.md` line 572** (inherited from F#) describes `__LINE__` as *"A literal string that specifies the line number"*, whereas Clef types `__LINE__` as `int`.
- **`archive/spec/program-structure-and-execution.md` line 173** gives the F# example `#nowarn "54"` without updating to `CLEFxxxx` codes or stating whether error codes are refused.

:::add{key=term.source-location-literal kind=term parent=sec.lexical.directives after=term.compilation-symbol forms="source-location literal,source-location literals"}
# source-location literal
One of the three compile-time identifier replacements `__LINE__` (`int`), `__SOURCE_FILE__` (`string`), and `__SOURCE_DIRECTORY__` (`string`), resolved from the source position and any active [line directive][term.lexical-element.directive.line].
:::

:::add{key=term.lexical-element.directive.nowarn kind=term parent=term.lexical-element.directive after=term.lexical-element.directive.line forms="nowarn directive,#nowarn"}
# nowarn directive
A file-scoped directive `#nowarn` taking one or more diagnostic code arguments (each written as a quoted alphanumeric code `"CLEF2003"`, bare alphanumeric word `CLEF2003`, quoted number `"2003"`, or bare number `2003`) to suppress active [warning][term.severity.warning]-severity diagnostics for the remainder of the source file.
:::

:::add{key=diag.directive.invalid-nowarn kind=diagnostic parent=sec.lexical.directives code=CLEF2012}
# invalid nowarn diagnostic code
A `#nowarn` directive names an error-severity, unknown, or retired diagnostic code.
:::

:::add{key=rule.source-location.literals kind=rule parent=sec.lexical.directives keyword=SHALL binds=term.party.implementation
       subject=term.source-location-literal}
The implementation SHALL replace the [source-location literals][term.source-location-literal] `__LINE__`, `__SOURCE_FILE__`, and `__SOURCE_DIRECTORY__` at compile time with pure constant literals of [static types][term.type.static] `int`, `string`, and `string` respectively, reflecting the file identity and 1-based line number adjusted by any preceding [line directive][term.lexical-element.directive.line].
:::

:::add{key=rule.directive.nowarn.code-forms kind=rule parent=sec.lexical.directives keyword=SHALL binds=term.party.implementation
       subject=term.lexical-element.directive.nowarn}
In a [nowarn directive][term.lexical-element.directive.nowarn], the implementation SHALL accept one or more [diagnostic][term.diagnostic] code arguments each written as a string literal (`"CLEF2003"`), bare alphanumeric identifier (`CLEF2003`), quoted integer (`"2003"`), or bare integer literal (`2003`), normalizing bare and quoted numeric arguments to the `CLEF` prefix before validation.
:::

:::add{key=rule.directive.nowarn.warnings-only kind=rule parent=sec.lexical.directives keyword="SHALL NOT" binds=term.party.program
       subject=term.lexical-element.directive.nowarn raises=diag.directive.invalid-nowarn}
A program SHALL NOT name an [error][term.severity.error]-severity, unknown, or retired [diagnostic][term.diagnostic] code in any spelling accepted by a [nowarn directive][term.lexical-element.directive.nowarn] (only active [warning][term.severity.warning]-severity codes are eligible for suppression).
:::
