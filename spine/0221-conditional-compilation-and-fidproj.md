---
key: spine-0221
title: Spine 221: conditional compilation symbols, .fidproj defines, and directive balance
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-15:** Clef refuses undeclared compilation symbol names in `#if` at compile time unless they are compiler-supplied built-ins (`FIDELITY`, `COMPILED`), defined in `[compilation] defines` / `--define`, or declared in `.fidproj`'s allowed-symbols list (`[compilation] known_defines`), preventing silent flag typos such as `#if DEUBG`. The project owner's words: "2". The alternative considered was evaluating any undefined symbol silently to `false`. Set 21's open bullets (lines 31–33) are marked settled the same day. The other calls in this set are proposals in their wording.

Closes the open conditional-compilation and `.fidproj` items left by sets 6 (`0006-setting.md`) and 21 (`0021-directive.md` lines 31–33):
- **How compilation symbols become defined and declared (`[compilation] defines`, `[compilation] known_defines`, and `--define`):** Adds `term.setting.compilation.defines` (active symbols defined for the compilation, also accepted via a command-line option under set 6) and `term.setting.compilation.known-defines` (the project's declared vocabulary of allowed compilation symbols in `.fidproj`, so inactive flags remain valid `#if` targets that evaluate to `false`), plus the two compiler-supplied built-in symbols from `program-structure-and-execution.md` line 157: `FIDELITY` (defined for native compilations, i.e., non-JSIR targets) and `COMPILED` (defined for project compilations, as opposed to standalone `.clefx` scripts).
- **Declared-symbol enforcement in `#if`:** Every symbol name tested in `#if` must be a built-in (`FIDELITY`, `COMPILED`), listed in `[compilation] known_defines`, or defined via `[compilation] defines` / command-line option — otherwise the program is refused at compile time (`diag.lexical.compilation-symbol-undeclared`), catching flag typos such as `#if DEUBG` instead of silently discarding code.
- **Nesting, balance, and condition whitespace:** Requires every `#if` directive in a source or script file to be matched by a corresponding `#endif`, with at most one `#else` between them and no stray `#else` or `#endif` (`diag.lexical.directive-unbalanced`), and allows horizontal whitespace around `(`, `)`, `!`, `&&`, and `||` inside `#if` conditions (fixing the gap noted at set 21 line 33).
- **Boolean evaluation of `#if` expressions:** `!` has highest precedence, then `&&`, then `||`, with `( ... )` overriding precedence (matching `gram.if-expression-*` in set 21).

```
conditional compilation & .fidproj defines (closing sets 6 & 21)
├─ [compilation] defines        active compilation symbols in .fidproj (also accepted via --define)
├─ [compilation] known_defines  declared vocabulary of allowed compilation symbols in .fidproj
├─ built-in symbols             FIDELITY (native targets, non-JSIR), COMPILED (project files, not .clefx)
├─ directive balance            every #if has a matching #endif, <= 1 #else, no stray #else/#endif
│                               (horizontal whitespace permitted inside #if expressions)
└─ undeclared symbol in '#if SYM':
   ├─ refused unless SYM is built-in, in known_defines, or in defines / --define   (decided)
   └─ or silently evaluates to false                                                (not chosen)
```

Where each entry comes from: `lexical-analysis.md`, "Conditional Compilation" (lines 41–86); `program-structure-and-execution.md` lines 157–175; sets 1, 6, and 21.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| How does a project declare and activate compilation symbols for `#if`? | Active symbols via `[compilation] defines` in `.fidproj` (and accepted as a command-line option under set 6); full allowed vocabulary via `[compilation] known_defines` in `.fidproj` | `term.setting.compilation.defines`, `term.setting.compilation.known-defines`, `rule.setting.defines.on-command-line` |
| Which compilation symbols does the implementation define automatically? | `FIDELITY` on native compilations (targets other than `jsir`) and `COMPILED` on project source files (not `.clefx` scripts) | `rule.compilation-symbol.builtins` |
| Must `#if`, `#else`, and `#endif` directives be balanced within each file? | Yes: every `#if` requires a matching `#endif` in the same file, with at most one `#else` and no unmatched `#else` or `#endif` (`diag.lexical.directive-unbalanced`) | `rule.directive.conditional.balanced` |
| May `#if` test an undeclared symbol name (e.g. `#if DEUBG`)? | No: every symbol in `#if` must be a built-in (`FIDELITY`, `COMPILED`), in `known_defines`, or in `defines` / command-line option (`diag.lexical.compilation-symbol-undeclared`) (decided) | `rule.directive.conditional.declared-symbol` |
| How is a `#if` boolean expression evaluated, including whitespace? | Horizontal whitespace is ignored around operators and parentheses; `!`, `&&`, `||` evaluate with standard precedence; defined symbols are `true` and declared-but-undefined symbols are `false` | `rule.directive.conditional.eval` |

**In a program.** Project `.fidproj` declares `[compilation] defines = [ "DEBUG" ]` and `known_defines = [ "DEBUG"; "TRACE" ]`, targeting `cpu`:

| Written | Outcome (Option 2: declared vocabulary required — decided) | Outcome (Option 1: undefined = `false` — not chosen) |
|---|---|---|
| `#if FIDELITY && DEBUG` ... `#endif` | kept (`FIDELITY` built-in + `DEBUG` defined) | kept |
| `#if !DEBUG \|\| TRACE` ... `#endif` | discarded (`DEBUG` true; `TRACE` declared in `known_defines` so valid and `false`) | discarded |
| `#if DEUBG` (typo for `DEBUG`) ... `#endif` | refused (`diag.lexical.compilation-symbol-undeclared`: `DEUBG` is undeclared) | silently discarded |
| `#if DEBUG` ... (end of file, no `#endif`) | refused (`diag.lexical.directive-unbalanced`) | refused (`diag.lexical.directive-unbalanced`) |
| `#else` with no enclosing `#if` | refused (`diag.lexical.directive-unbalanced`) | refused (`diag.lexical.directive-unbalanced`) |
| `#if A` ... `#else` ... `#else` ... `#endif` | refused (`diag.lexical.directive-unbalanced`) | refused (`diag.lexical.directive-unbalanced`) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Disagreement between `.fidproj` `[compilation] defines` and command-line `--define` follows set 6's general setting/override rules (`rule.setting.command-line.disagreement-diagnosed`, `rule.setting.command-line.override-uses-option`) | set 6 and `rule.setting.defines.on-command-line` |
| `#r` assembly directives are not in Clef; dependencies live in `.fidproj` `[dependencies]` | set 6 (`term.setting.dependencies`) and `program-structure-and-execution.md` line 175 |
| Target-capability branching inside typechecked code still prefers `match 'T with` and compile-time platform predicates (`<@ ... @>`) over lexical `#if` | sets 150, 166, and 176 |
| Built-in symbols `FIDELITY` and `COMPILED` are always in the declared vocabulary even when inactive (e.g. `#if FIDELITY` on `--target jsir` evaluates cleanly to `false` rather than raising undeclared-symbol) | `rule.compilation-symbol.builtins` and `rule.directive.conditional.declared-symbol` |

**Four calls I made.**

1. **Refuse undeclared compilation symbols in `#if` unless they are built-ins (`FIDELITY`, `COMPILED`), listed in `[compilation] known_defines`, or defined via `[compilation] defines` / `--define`.** This was the question of the set, and it is decided so. Aligning `#if` with Clef's zero-silent-failure discipline eliminates a whole class of silent flag-typo bugs (`#if DEUBG`) at the small cost of declaring inactive project flags in `.fidproj`.
2. **Enter both `term.setting.compilation.defines` and `term.setting.compilation.known-defines` under `term.setting.compilation` (set 6)**, binding `defines` to set 6's command-line setting mechanism (`rule.setting.defines.on-command-line`) and keeping `FIDELITY` and `COMPILED` permanently recognized as built-ins across all targets and file kinds.
3. **Enter two diagnostics (`diag.lexical.directive-unbalanced` and `diag.lexical.compilation-symbol-undeclared`)** under `sec.lexical.directives`, assigned permanent `CLEF2xxx` codes by the diagnostic registry.
4. **Clarify that built-ins (`FIDELITY`, `COMPILED`) count as declared even when currently `false`** (for example `#if FIDELITY` on `--target jsir` or `#if COMPILED` inside a `.clefx` script evaluates to `false` without error).

**The alternative, not chosen.** Let any undefined compilation symbol in `#if SYM` evaluate silently to `false` without a `[compilation] known_defines` vocabulary (matching `lexical-analysis.md` line 79 and F#).

**Left to later sets.**

- `#nowarn` warning-suppression directives (`program-structure-and-execution.md` line 173) and `__LINE__` / `__SOURCE_FILE__` / `__SOURCE_DIRECTORY__` source-location macros (set 21 line 36). *Settled 2026-12-16 by set 236 (`#nowarn` warnings-only with all 4 code spellings + `__LINE__`/`__SOURCE_FILE__`/`__SOURCE_DIRECTORY__`).*

**Found in the chapters, not resolved.**

- **`lexical-analysis.md` lines 47–68** omits whitespace inside `if-expression-neg`, `if-expression-and`, and `if-expression-or` while examples use spaces, and omits any rule or diagnostic for unbalanced `#if`/`#else`/`#endif`.
- **`lexical-analysis.md` line 79** states that any undefined symbol evaluates to `false`, which diverges from the owner's decision here requiring declared symbols (`known_defines` / `defines` / built-ins).
- **`program-structure-and-execution.md` line 157** defines `FIDELITY` and `COMPILED` in prose with no requirement keyword and does not state whether `FIDELITY` is defined under `--target jsir`.

:::add{key=term.setting.compilation.defines kind=term parent=term.setting.compilation after=term.setting.compilation.warnings-as-errors forms="defines,compilation defines"}
# defines
The list of [compilation symbols][term.compilation-symbol] defined as `true` for a compilation. Declared as `defines` under `[compilation]` in a [project file][term.file-kind.metadata.project].
:::

:::add{key=term.setting.compilation.known-defines kind=term parent=term.setting.compilation after=term.setting.compilation.defines forms="known_defines,known defines"}
# known_defines
The declared vocabulary of [compilation symbols][term.compilation-symbol] permitted in `#if` [conditional directives][term.lexical-element.directive.conditional] for a project, including symbols that are currently inactive (`false`). Declared as `known_defines` under `[compilation]` in a [project file][term.file-kind.metadata.project].
:::

:::add{key=diag.lexical.directive-unbalanced kind=diagnostic parent=sec.lexical.directives code=CLEF2011}
# unbalanced conditional directive
A `#if` directive has no matching `#endif` in the same file, has more than one `#else`, or a `#else` or `#endif` appears with no enclosing `#if`.
:::

:::add{key=diag.lexical.compilation-symbol-undeclared kind=diagnostic parent=sec.lexical.directives after=diag.lexical.directive-unbalanced code=CLEF2010}
# undeclared compilation symbol in #if
A compilation symbol tested in `#if` is neither a compiler-supplied built-in (`FIDELITY`, `COMPILED`), listed in `[compilation] known_defines`, nor defined via `[compilation] defines` or a command-line option.
:::

:::add{key=rule.setting.defines.on-command-line kind=rule parent=sec.structure.settings keyword=SHALL binds=term.party.implementation
       subject=term.setting.compilation.defines outcome=term.command-line-option}
The implementation SHALL accept [defines][term.setting.compilation.defines] as a [command-line option][term.command-line-option].
:::

:::add{key=rule.compilation-symbol.builtins kind=rule parent=sec.lexical.directives keyword=SHALL binds=term.party.implementation
       subject=term.compilation-symbol}
The implementation SHALL recognize the built-in [compilation symbols][term.compilation-symbol] `FIDELITY` (defined for every compilation whose [target][term.setting.compilation.target] is not [JSIR][term.setting.compilation.target.jsir]) and `COMPILED` (defined for every [source file][term.file-kind.source.source] compiled as part of a project, and not for a standalone [script file][term.file-kind.source.script]).
:::

:::add{key=rule.directive.conditional.balanced kind=rule parent=sec.lexical.directives keyword="SHALL NOT" binds=term.party.program
       subject=term.lexical-element.directive.conditional raises=diag.lexical.directive-unbalanced}
A program SHALL NOT contain an unclosed `#if` [conditional directive][term.lexical-element.directive.conditional], a second `#else` within one `#if`, or a `#else` or `#endif` with no matching enclosing `#if` in the same file.
:::

:::add{key=rule.directive.conditional.declared-symbol kind=rule parent=sec.lexical.directives keyword="SHALL NOT" binds=term.party.program
       subject=term.compilation-symbol raises=diag.lexical.compilation-symbol-undeclared}
A program SHALL NOT test a [compilation symbol][term.compilation-symbol] in a `#if` [conditional directive][term.lexical-element.directive.conditional] that is neither a compiler-supplied built-in (`FIDELITY`, `COMPILED`), declared in [known_defines][term.setting.compilation.known-defines], nor defined via [defines][term.setting.compilation.defines] or a [command-line option][term.command-line-option].
:::

:::add{key=rule.directive.conditional.eval kind=rule parent=sec.lexical.directives keyword=SHALL binds=term.party.implementation
       subject=term.lexical-element.directive.conditional}
The implementation SHALL evaluate the condition of a `#if` [conditional directive][term.lexical-element.directive.conditional] ignoring horizontal whitespace around `(`, `)`, `!`, `&&`, and `||`, with `!` binding tighter than `&&` and `&&` tighter than `||`, treating each allowed [compilation symbol][term.compilation-symbol] as `true` when defined for the compilation and `false` otherwise.
:::
