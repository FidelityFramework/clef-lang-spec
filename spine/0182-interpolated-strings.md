---
key: spine-0182
title: Spine 182: interpolated string tokens, triple-quoted form, and interpolatedHandler
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** Clef includes the six lexical interpolated-string productions, the triple-quoted `$"""..."""` form with balanced `{ expr }` holes, AND target-typed `module M : interpolatedHandler` modules (`CCS8493` on ambiguity, matching `expressions.md` lines 279–297). The project owner's words: "1". The alternative considered was keeping plain `string` mode only. The other calls in this set are proposals in their wording.

A follow-up to sets 19, 79, 160, and 164. Set 79 already entered plain interpolated strings (`$"..."` of type `string`, with holes restricted to `string`, `char`, `bool`, and numeric types, and shortest-round-trip decimal formatting for reals) and left two items open (set 79 lines 90–91):
1. **The lexical tokens and triple-quoted `$"""..."""` form** (`interp-string-char`, `interp-triple-char`, `interp-string-full`/`start`/`mid`/`end`, and balanced `{ expr }` brace tracking across nested expressions and nested interpolated strings), which set 19 omitted because `lexical-analysis.md` left `interp-string-char` and `interp-triple-char` undefined.
2. **Structured handler mode (`module M : interpolatedHandler`),** which waited for modules (set 160). In `expressions.md` lines 279–297, a module carrying the `interpolatedHandler` trait exposes `Init (literalCount: int) (holeCount: int) -> 'Builder`, `AppendLiteral`, type-directed `AppendHole`, and `Run -> 'Target`. When an interpolated string appears where the expected type matches a unique `interpolatedHandler` module's `'Target`, the compiler elaborates it directly to `Init`/`AppendLiteral`/`AppendHole`/`Run` — keeping literal segments structurally separate from hole values (preventing SQL/HTML/shell injection with zero closures and zero boxing; ambiguity fails closed with `CCS8493`).

```
interpolated strings (completing set 19 and set 79)
├─ lexical tokens & $"""..."""   interp-string-char / interp-triple-char / full / start / mid / end; balanced { expr } holes
├─ Mode 1: plain string          already entered in set 79 (string | char | bool | numeric; no .ToString())
└─ Mode 2: structured handler    module M : interpolatedHandler  (Init / AppendLiteral / AppendHole / Run -> 'Target)
   ├─ keep target-typed interpolatedHandler alongside plain string mode (matches expressions.md)  (decided)
   └─ plain string mode only (drop interpolatedHandler; $"..." always has type string)            (not chosen)
```

Where each entry comes from: the decision; `lexical-analysis.md`, "Interpolated Strings" (lines 361–386); `expressions.md`, "Interpolated String Expressions and Pure-NTU `interpolatedHandler` Modules" (lines 265–298); sets 19, 79, 160, and 164.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| How are single-quoted `$"..."` and triple-quoted `$"""..."""` interpolated strings lexed? | Via `interp-string-char`, `interp-triple-char`, and the four split tokens `interp-string-full` / `start` / `mid` / `end`, with balanced `{ expr }` brace tracking across nested expressions and strings | `gram.interp-string-char`..`gram.interp-string-end`, `rule.interpolated-string.balanced-holes` |
| How does `module M : interpolatedHandler` work? | When the expected type matches a unique `interpolatedHandler` module's `Run` return type `'Target`, elaborates directly to `Init`, `AppendLiteral`, type-directed `AppendHole`, and `Run` (exception to set 79's plain-`string` rules), keeping literals structurally separate from hole values (decided) | `term.module-trait.interpolated-handler`, `rule.interpolated-string.handler-mode` |
| What if two or more `interpolatedHandler` modules in scope produce the same `'Target` type? | Refused (`CCS8493`, set 164) | `rule.interpolated-string.handler-unambiguous` |

**In a program.**

```clef
let multiline = $"""Hello "{name}", count = {n}"""
let nested = $"outer {$"inner {n + 1}"}"

// Structured handler mode (Option 1):
let q : SqlQuery = $"SELECT * FROM users WHERE id = {userId} AND name = {name}"
```

| Written | Outcome |
|---|---|
| `$"""quote "here" and {n}"""` | verbatim `"` and newlines until `"""`; interpolates `{n}` |
| `$"record={ { A = 1 }.A }"` | balanced brace tracking lexes `{ A = 1 }` inside the hole |
| `cmd $"dotnet build {proj} {flags}"` (where `cmd : CmdSpec -> ...` and one `interpolatedHandler` returns `CmdSpec`) | accepted under Option 1: lowers to `Init`/`AppendLiteral`/`AppendHole`/`Run` (`flags : array<string>` handled by `AppendHole`) |
| two `interpolatedHandler` modules in scope both returning `SqlQuery` | refused (`CCS8493`): ambiguous handler |
| `$"point={p}"` (unconstrained or expected `string`, `p : Point`) | still refused by set 79 (`diag.interpolated-string.hole-type`) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| All of set 79's plain-`string` formatting rules (shortest-round-trip reals, `{{`/`}}`, no `.ToString()`, no measure printed) remain unchanged when no `interpolatedHandler` target type applies | set 79 |
| Structured handler mode allocates zero closures, uses zero boxing, and preserves ProofKernel contract checks on `Init`, `AppendLiteral`, `AppendHole`, and `Run` | `rule.interpolated-string.handler-mode` |
| `AppendHole` can accept domain types (such as `array<string>` or records) that plain `string` mode refuses, because `rule.interpolated-string.handler-mode` is an explicit `exception_to` set 79's `rule.interpolated-string.hole-type` | `:::relate` blocks below |
| Under Option 2 (plain mode only), `term.module-trait.interpolated-handler` and its two rules are removed under Invariant 8, keeping only the six lexical productions and `rule.interpolated-string.balanced-holes` | Invariant 8 |

**Four calls I made.**

1. **Drafted keeping target-typed `module M : interpolatedHandler`, matching `expressions.md` lines 279–297 verbatim.** This is the question of the set. `interpolatedHandler` gives zero-allocation structural injection safety for SQL, HTML, and shell commands, at the cost of making `$"..."` elaboration depend on expected type (an exception to set 79's unconditional `string` type and set 115's order-independent inference).
2. **Define `gram.interp-string-char` and `gram.interp-triple-char` explicitly,** closing the undefined-nonterminal gap noted in set 19 line 36 and set 79 line 99.
3. **Reuse `CCS8493` (decided in set 164)** for ambiguous `interpolatedHandler` modules, matching `expressions.md` line 297.
4. **Record explicit `exception_to` relations from `rule.interpolated-string.handler-mode` to set 79's `rule.interpolated-string.type`, `rule.interpolated-string.hole-type`, and `rule.interpolated-string.value`** so the spine's exception table stays 100% consistent.

**The alternative.** Keep only Set 79's plain `string` mode (plus the six lexical productions and `$"""..."""` from this set), dropping `module M : interpolatedHandler` under Invariant 8 — so every interpolated string unconditionally has static type `string` and never depends on expected type.

**Left to later sets.**

- Whether `$@"..."` verbatim interpolated strings exist (not listed in `lexical-analysis.md` lines 366–380).
- Whether format specifiers inside holes (`{x:F2}`) are ever added (set 79 line 92 noted none exists in Clef chapters).

**Found in the chapters, not resolved.**

- **`lexical-analysis.md` lines 366–380 use `interp-string-char` and `interp-triple-char` without defining either production** (noted in sets 19 and 79; defined below).
- **`expressions.md` line 276 cites `CCS0001 [TypeMismatch]`** for unsupported plain hole types (already noted in set 79).

:::add{key=gram.interp-string-char kind=grammar parent=sec.lexical.text-literals}
interp-string-char := '{{' | '}}' | [^\n\t\r\b\a\f\v\\"{}] | escape-char | non-escape-chars | trigraph | unicodegraph-short | unicodegraph-long | newline
:::

:::add{key=gram.interp-triple-char kind=grammar parent=sec.lexical.text-literals}
interp-triple-char := '{{' | '}}' | ( '"'? '"'? [^"{}] )
:::

:::add{key=gram.interp-string-full kind=grammar parent=sec.lexical.text-literals}
interp-string-full := '$"' interp-string-char* '"' | '$"""' interp-triple-char* '"""'
:::

:::add{key=gram.interp-string-start kind=grammar parent=sec.lexical.text-literals}
interp-string-start := '$"' interp-string-char* '{' | '$"""' interp-triple-char* '{'
:::

:::add{key=gram.interp-string-mid kind=grammar parent=sec.lexical.text-literals}
interp-string-mid := '}' interp-string-char* '{' | '}' interp-triple-char* '{'
:::

:::add{key=gram.interp-string-end kind=grammar parent=sec.lexical.text-literals}
interp-string-end := '}' interp-string-char* '"' | '}' interp-triple-char* '"""'
:::

:::add{key=term.module-trait.interpolated-handler kind=term parent=term.module-trait after=term.module-trait.ce-implicit-yield forms="interpolatedHandler module trait"}
# interpolatedHandler module trait
The [module trait][term.module-trait] `interpolatedHandler`, marking a [module][term.module] as a structured template builder (`Init`, `AppendLiteral`, `AppendHole`, `Run`) for target-typed [interpolated strings][term.expression.interpolated-string].
:::

:::add{key=rule.interpolated-string.balanced-holes kind=rule parent=sec.lexical.text-literals keyword=SHALL binds=term.party.implementation
       subject=term.expression.interpolated-string.hole}
Inside each [hole][term.expression.interpolated-string.hole] of an [interpolated string][term.expression.interpolated-string] (single-quoted `$"..."` or triple-quoted `$"""..."""`), the implementation SHALL lex arbitrary [expressions][term.expression] using balanced `{` and `}` brace tracking across nested records, computation expressions, strings, and nested interpolated strings.
:::

:::add{key=rule.interpolated-string.handler-mode kind=rule parent=sec.expressions.strings keyword=SHALL binds=term.party.implementation
       subject=term.module-trait.interpolated-handler}
Where the expected [static type][term.type.static] of an [interpolated string][term.expression.interpolated-string] matches the `Run` return type of a unique [module][term.module] in [scope][term.scope] carrying the [interpolatedHandler module trait][term.module-trait.interpolated-handler], the implementation SHALL elaborate the expression directly to `Init`, `AppendLiteral`, type-directed `AppendHole`, and `Run` calls keeping literal segments structurally separate from hole values.
:::

:::relate{from=rule.interpolated-string.handler-mode kind=exception_to to=rule.interpolated-string.type}
:::

:::relate{from=rule.interpolated-string.handler-mode kind=exception_to to=rule.interpolated-string.hole-type}
:::

:::relate{from=rule.interpolated-string.handler-mode kind=exception_to to=rule.interpolated-string.value}
:::

:::add{key=rule.interpolated-string.handler-unambiguous kind=rule parent=sec.expressions.strings keyword="SHALL NOT" binds=term.party.program
       subject=term.module-trait.interpolated-handler raises=diag.CCS8493}
A program SHALL NOT write an [interpolated string][term.expression.interpolated-string] at a site where two or more [modules][term.module] carrying the [interpolatedHandler module trait][term.module-trait.interpolated-handler] match the expected target type.
:::
