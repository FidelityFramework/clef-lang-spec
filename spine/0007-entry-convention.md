---
key: spine-0007
title: Spine 7: how an executable is entered
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-12:** the four conventions and their names. The rules are still proposals.

An entry convention says how control reaches an executable and how the executable ends. It is not a setting.

**Decided 2026-12-12:** the platform description a project selects states the entry convention, and the implementation uses the one it states. No new setting is needed. The reasons are under "What selects the convention on a cpu" below.

Where each entry comes from:

- The four conventions are the first four rows of the Entry Point Modes table in `program-structure-and-execution.md`. The fifth row, Library, is not a convention: a library has no entry, and that is what the output kind `library` already says.
- The chapter's names are Console, Freestanding (hosted ELF), Freestanding (bare-metal) and Module export. The names here say what the platform or host does to enter the artifact. The chapter's names are kept as search forms.
- `platform-bindings.md`, Freestanding Startup, gives the same split in the platform description: `HostedElf` (an entry symbol and an exit system call) and `ResetVector`.

Two rules are written for the targets where the chapters leave no choice (mcu, jsir), and one proposed rule covers the rest.

### What selects the convention on a cpu

A cpu executable can use the main entry or the start-symbol entry. The chapter chose between them with `output_kind = "freestanding"`; that value is gone. What was found:

- **"Is the C library present" does not decide it.** For Linux the compiler always links the C start-up files and the C library, so the entry is `main`. For Windows it links the C runtime library and also sets its own entry symbol, `_clef_win_entry`, which it generates. So on Windows the library is present and the entry is still a start symbol.
- **The platform description already has a place for it.** `platform-bindings.md` gives the description a `FreestandingStartup` field: absent, or `HostedElf` (an entry symbol and an exit system call), or `ResetVector`.
- **The platform library is already divided this way.** `Fidelity.Platform/Environments` has `Linux/x86_64` and `Freestanding/x86_64` as separate environments.
- **`[platform] runtime_model`** exists in 41 project files, all in the platform library (libc 26, bare 11, win32 2, rocm 1, xdna 1). No chapter defines it, a search of the compiler found nothing that reads it, and in every file its value follows from `os`.

Still not covered: **gpu, fpga, npu.** No chapter says how an executable for these targets is entered, or whether one can exist. Under the proposal, each platform description would answer it.

:::add{key=sec.structure.entry kind=section parent=ch.program-structure after=sec.structure.settings}
# Entry conventions
How control reaches an executable, and how the executable ends.
:::

:::add{key=term.entry-convention kind=term parent=sec.structure.entry forms="entry convention,entry conventions,entry point mode,entry point modes"}
# entry convention
How control reaches an [executable][term.setting.build.output-kind.executable] and how the executable ends.
:::

:::add{key=term.entry-convention.main kind=term parent=term.entry-convention forms="console mode"}
# main entry
The C library of the platform supplies the start-up code, which calls `main`. The executable ends when `main` returns.
:::

:::add{key=term.entry-convention.start-symbol kind=term parent=term.entry-convention forms="hosted ELF,start symbol"}
# start-symbol entry
The operating system enters the executable at a start symbol that the implementation generates. The executable ends with an exit system call.
:::

:::add{key=term.entry-convention.reset-vector kind=term parent=term.entry-convention forms="reset vector,bare-metal"}
# reset-vector entry
The processor enters the executable at the address in its reset vector. There is no operating system; the executable ends by halting.
:::

:::add{key=term.entry-convention.module-export kind=term parent=term.entry-convention forms="module export,export glue"}
# module-export entry
The executable is a module. The host calls what the module exports, and each call is an entry. Ending belongs to the host.
:::

:::add{key=rule.entry.stated-by-platform-description kind=rule parent=sec.structure.entry keyword=SHALL binds=term.party.implementation
       subject=term.entry-convention cond=term.setting.build.output-kind.executable}
For an [executable][term.setting.build.output-kind.executable], the implementation SHALL use the [entry convention][term.entry-convention] that the selected [platform description][term.party.platform-description] states.
:::

:::add{key=rule.entry.mcu.reset-vector kind=rule parent=sec.structure.entry keyword=SHALL binds=term.party.implementation
       subject=term.entry-convention cond=term.setting.build.output-kind.executable,term.setting.compilation.target.mcu outcome=term.entry-convention.reset-vector}
For an [executable][term.setting.build.output-kind.executable] whose [target][term.setting.compilation.target] is [mcu][term.setting.compilation.target.mcu], the implementation SHALL use the [reset-vector entry][term.entry-convention.reset-vector].
:::

:::add{key=rule.entry.jsir.module-export kind=rule parent=sec.structure.entry keyword=SHALL binds=term.party.implementation
       subject=term.entry-convention cond=term.setting.build.output-kind.executable,term.setting.compilation.target.jsir outcome=term.entry-convention.module-export}
For an [executable][term.setting.build.output-kind.executable] whose [target][term.setting.compilation.target] is [jsir][term.setting.compilation.target.jsir], the implementation SHALL use the [module-export entry][term.entry-convention.module-export].
:::
