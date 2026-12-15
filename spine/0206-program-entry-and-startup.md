---
key: spine-0206
title: Spine 206: program entry points, startup initializers, and anonymous files
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-15:** native executables support **both** explicit `[<EntryPoint>]` AND F#'s implicit entry point & anonymous last source file (top-level `do` / `eager` statements in the last file run as the implicit `main`, synthesizing a module name from the filename when the `module` header is omitted; declaring more than one `[<EntryPoint>]`, attaching it to a member, or declaring `[<EntryPoint>]` in `library` or `--target jsir` builds remains refused). The project owner's words: "2". The set was drafted requiring explicit `[<EntryPoint>]` and rewritten the same day; `gram.comp-unit` in set 202 is updated the same day to make the leading `module` header optional for an anonymous last file. The other calls in this set are proposals in their wording.

Enters Clef's program execution, startup initialization, and entry-point contract from `program-structure-and-execution.md` (lines 109–115 and 177–387):
- **Call-by-need module bindings vs explicit startup frontiers:** Ordinary module-level `let x = expr` bindings are **lazy by default with call-by-need sharing** (set 29) — they do NOT run at program startup (and pure initialization constant expressions need zero runtime memoization). Only explicit `let x = eager expr` bindings and top-level `do expr` declarations in active implementation units execute at startup, deterministically in strict compilation order (set 160), before the entry point runs.
- **Target-specific entry modes (`output_kind`):**
  - `console`: libc `_start` invokes `main : array<string> -> int`, returning the process exit code.
  - `freestanding` (hosted ELF): compiler synthesizes `_start` calling `main` + `Sys.exit`.
  - `freestanding` (bare-metal): processor enters at the reset vector with no `argv` and no exit syscall; returning halts or parks the core.
  - `--target jsir`: module-export mode — no `[<EntryPoint>]`, no `argv`, no exit code; host invokes exported bindings, and startup initializers run once per host instantiation.
  - `library`: retains public module-level `let` export roots (excluding `inline`, `extern`, and `let literal`) without activating startup initializers; `[<EntryPoint>]` is rejected as an output-mode conflict.
- **Explicit `[<EntryPoint>]` or implicit last-file entry:** A native executable may either annotate one module-level `let`-bound function with `[<EntryPoint>]` (last declaration in the last source file, `array<string> -> int` on hosted console/ELF) OR omit `[<EntryPoint>]` so the last file's startup frontiers (`do` / `eager`) act as the implicit entry point (and only the last file of an executable may omit its leading `module` header, synthesizing its module name from the capitalized filename).

```
program startup & entry contract (program-structure-and-execution.md)
├─ module-level bindings          lazy call-by-need by default (NOT run at startup; pure constants folded)
├─ explicit startup frontiers     ONLY 'let x = eager expr' and top-level 'do expr' in active units run before entry
├─ entry modes (output_kind)      console (main), freestanding ELF (_start), bare-metal (reset vector),
│                                 JSIR (module exports, once per instantiation), library (no EntryPoint)
└─ native executable entry form
   ├─ explicit [<EntryPoint>] OR implicit entry & anonymous last file (filename -> module)  (decided)
   └─ or explicit [<EntryPoint>] + explicit 'module' header required                        (not chosen)
```

Where each entry comes from: the decision; `program-structure-and-execution.md` lines 109–115 and 177–387; sets 6, 29, 160, 162, 163, and 202.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Do ordinary module-level `let x = expr` bindings run at program startup? | No: they obey call-by-need sharing (memoized on first demand; pure initialization constants need zero memoization). Only explicit `let x = eager expr` and top-level `do expr` in active units execute at startup in compilation order before entry | `term.startup-frontier`, `rule.startup.lazy-by-default`, `rule.startup.eager-frontiers-ordered` |
| How does a native executable declare its entry point? | Either by a single module-level `let`-bound `[<EntryPoint>]` function placed as the last declaration of the last source file (`array<string> -> int` on hosted console/ELF), OR implicitly from the startup frontiers of the last source file, which alone may omit a `module` header (synthesizing the module name from the filename) (decided) | `term.entry-point`, `rule.entry-point.implicit-or-explicit`, `rule.entry-point.placement-and-type` |
| May a `library` or `--target jsir` build declare `[<EntryPoint>]`? | No: `library` builds have no process entry (`diag.entry-point.mode-conflict`), and `--target jsir` uses host module exports (`once per instantiation`) | `rule.entry-point.library-conflict`, `rule.entry-point.jsir-module-export` |

**In a program.**

| Written | Outcome |
|---|---|
| `module App` + `[<EntryPoint>] let main (argv: array<string>) = 0` (last declaration of last file) | accepted (explicit entry point) |
| Last file with no `module` header and `do printfn "hi"` (no `[<EntryPoint>]`) | accepted (decided: implicit entry point; module name synthesized from filename) |
| Earlier (non-last) file omitting a `module` header | refused (`diag.entry-point.invalid`: only the last file of an executable may be anonymous) |
| Two `[<EntryPoint>]` functions in one executable | refused (`diag.entry-point.invalid`) |
| `let deferred = printfn "hi"; 42` at module level (never demanded) | never executes at startup |
| `let banner = eager (printfn "boot"; 1)` in active module | runs once at startup before entry |
| `[<EntryPoint>] let main argv = 0` in `output_kind = "library"` or `--target jsir` | refused (`diag.entry-point.mode-conflict`) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Importing a library module's declarations into scope does not activate its startup initializers unless an executable actually demands a value or function from that unit | `rule.startup.eager-frontiers-ordered` (`program-structure-and-execution.md` lines 209–216) |
| Differential interface cutoff (`program-structure-and-execution.md` lines 50–66) cuts off downstream re-elaboration when an inline `signature ... end` surface and `CallableInterfaceDigest` are unchanged | set 162 and `program-structure-and-execution.md` |
| `gram.comp-unit` in set 202 makes the leading `module` header optional so an anonymous last source file parses cleanly | set 202 (updated 2026-12-15) |

**Four calls I made.**

1. **Support both explicit `[<EntryPoint>]` and F#'s implicit entry point / anonymous last source file, matching `program-structure-and-execution.md` lines 109–115 and 203.** This was the question of the set, and it is decided so. It keeps one-file programs and quick CLI utilities concise while preserving strict placement and single-entry rules whenever `[<EntryPoint>]` is written.
2. **Capture Clef's distinctive call-by-need module initialization contract** (`program-structure-and-execution.md` lines 187–267): ordinary module-level `let` never runs at startup unless explicitly wrapped in `eager` or written as `do`.
3. **Enter two unnamed diagnostics (`diag.entry-point.invalid`, `diag.entry-point.mode-conflict`)** because `program-structure-and-execution.md` requires located errors without assigning numeric `CCS` codes.
4. **Update `gram.comp-unit` in set 202** to `( 'module' long-ident ( ':' trait-list )? )? module-elem*` so anonymous last source files parse under the formal grammar.

**The alternative, not chosen.** Require an explicit `[<EntryPoint>]` function and explicit `module` header for every native executable, dropping F#'s implicit entry point and anonymous module-less last source file under Invariant 8.

**Changed in an earlier set.**

- Set 202: `gram.comp-unit` makes the leading `'module' long-ident ( ':' trait-list )?` header optional to permit an anonymous last source file in a native executable.

**Left to later sets.**

- Bare-metal `[<EntryPoint>]` exact signature (`unit -> unit` vs `unit -> int`) and `.fidproj` manifest schema (`output_kind`, `sources`).
- Script files (`.clefx`) and interactive execution (`interactive-development.md`).

**Found in the chapters, not resolved.**

- **`program-structure-and-execution.md` lines 10, 41, and 48** still claim order-independent compilation with no declared compilation order (superseded by set 160's strict `sources` file order decision), and lines 13–14 & 68–107 still include inherited F# `namespace` syntax (excluded by set 160).
- **`program-structure-and-execution.md` lines 293–294** still write `Unchecked.defaultof<int>` and `Unchecked.defaultof<string>` in an inherited F# example block.

:::add{key=sec.modules.execution kind=section parent=ch.modules after=sec.modules.signatures}
# Program entry and startup initialization
Call-by-need module bindings, explicit eager startup frontiers, entry-point modes, and executable/library boundaries.
:::

:::add{key=term.startup-frontier kind=term parent=sec.modules.execution forms="startup frontier,startup frontiers,static initializer"}
# startup frontier
An explicit module-level `let x = eager expr` binding or top-level `do expr` declaration in an active implementation unit that executes deterministically in compilation order before program entry.
:::

:::add{key=term.entry-point kind=term parent=sec.modules.execution after=term.startup-frontier forms="entry point,entry points"}
# entry point
The entry of a native executable: either a single module-level `let`-bound function annotated with `[<EntryPoint>]` or, where none is written, the implicit entry formed by the [startup frontiers][term.startup-frontier] of the last source file.
:::

:::add{key=diag.entry-point.invalid kind=diagnostic parent=sec.modules.execution code=CLEF6010}
# invalid entry point or anonymous file
A native executable declares more than one `[<EntryPoint>]` function, places `[<EntryPoint>]` outside the last declaration of the last source file, attaches it to a member, gives it an incompatible signature, or omits a `module` header on a file other than the last source file of an executable.
:::

:::add{key=diag.entry-point.mode-conflict kind=diagnostic parent=sec.modules.execution after=diag.entry-point.invalid code=CLEF6011}
# entry point output-mode conflict
A program declares `[<EntryPoint>]` in a `library` or `--target jsir` module-export build where no single process entry point exists.
:::

:::add{key=rule.startup.lazy-by-default kind=rule parent=sec.modules.execution keyword="SHALL NOT" binds=term.party.implementation
       subject=term.demand}
The implementation SHALL NOT force an ordinary module-level `let x = expr` binding (without explicit `eager`) at program startup or module load; it evaluates at most once on first [demand][term.demand] with call-by-need sharing (pure initialization constants requiring no runtime memoization).
:::

:::add{key=rule.startup.eager-frontiers-ordered kind=rule parent=sec.modules.execution keyword=SHALL binds=term.party.implementation
       subject=term.startup-frontier}
Before transferring control to an explicit [entry point][term.entry-point], the implementation SHALL execute every explicit [startup frontier][term.startup-frontier] (`let x = eager expr` and top-level `do expr`) of each active implementation unit deterministically in strict compilation order, activating dependency units only when demanded by executable code.
:::

:::add{key=rule.entry-point.implicit-or-explicit kind=rule parent=sec.modules.execution keyword=SHALL binds=term.party.implementation
       subject=term.entry-point}
For a native executable with no `[<EntryPoint>]` function, the implementation SHALL treat the [startup frontiers][term.startup-frontier] of the last [source file][term.file-kind.source.source] as the implicit [entry point][term.entry-point] and allow that last file alone to omit its leading `module` header (synthesizing the module name from the capitalized filename).
:::

:::add{key=rule.entry-point.placement-and-type kind=rule parent=sec.modules.execution keyword="SHALL NOT" binds=term.party.program
       subject=term.entry-point raises=diag.entry-point.invalid}
A program SHALL NOT declare more than one `[<EntryPoint>]`, attach `[<EntryPoint>]` to anything other than a module-level `let`-bound function appearing as the last declaration of the last [source file][term.file-kind.source.source] (with type `array<string> -> int` on hosted console and hosted ELF targets), or omit a `module` header on any file other than the last file of a native executable.
:::

:::add{key=rule.entry-point.library-conflict kind=rule parent=sec.modules.execution keyword="SHALL NOT" binds=term.party.program
       subject=term.entry-point raises=diag.entry-point.mode-conflict}
A program compiled in `library` mode SHALL NOT declare `[<EntryPoint>]`, and a binding merely named `main` in a library is exported as an ordinary binding without invoking startup initializers.
:::

:::add{key=rule.entry-point.jsir-module-export kind=rule parent=sec.modules.execution keyword="SHALL NOT" binds=term.party.program
       subject=term.entry-point cond=term.setting.compilation.target.jsir raises=diag.entry-point.mode-conflict}
A program compiled for the [JSIR compilation target][term.setting.compilation.target.jsir] SHALL NOT declare a process `[<EntryPoint>]`; its entry surface is host-invoked module exports and its [startup frontiers][term.startup-frontier] execute once per host module instantiation.
:::
