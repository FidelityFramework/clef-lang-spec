---
key: spine-0006
title: Spine 6: settings a project file declares
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-12:** the shape of the tree: section, then key, then value. The individual entries are still proposals.

A setting is a named value that a project file declares and that requirements in other chapters depend on. The tree follows the sections of the project file itself: `term.setting.<section>.<key>`, and for a setting with a fixed list of values, `term.setting.<section>.<key>.<value>`. A value is a term so that a rule can have it as a condition.

Where each entry comes from:

- The sections and keys are the ones found in 423 project files in the workspace on 2026-12-12. No chapter lists them.
- `output_kind`: **decided 2026-12-12: two values, executable and library.** Adopting this in `clef-lang-spec` needs an RFC. `program-structure-and-execution.md`, Entry Point Modes, gives three values (console, freestanding, library) and five modes, two of which (bare-metal and module export) it says are fixed by the target. The compiler tells library from everything else and does not read console or freestanding. Project files use library (248), console (120), executable (38), exe (3) and freestanding (2). With `target` now the class of machine, console and freestanding describe how an artifact is entered, which follows from the target and from whether a C library is present; that would be a set of its own, not yet drafted.
- `word_size` and `description`: `platform-bindings.md`, `backend-lowering-architecture.md` §6, and `error-handling.md` for `CCS8205`.
- `target`: **decided 2026-12-12: the class of machine**, with the six values below. `backend-lowering-architecture.md` §6 shows a target triple as its value. The compiler takes the class of machine from a `--target` option whose values are cpu, jsir, gpu, fpga, npu and mcu, and reads the project file's `target` only as a stand-in for `output_kind` when it says library or executable. Of 414 project files that set it, 176 give a class of machine, 233 give library or executable, and 2 give a triple. Adopting this in `clef-lang-spec` needs an RFC; nothing there or in the compiler has been changed.

Keys in use with no entry yet, because no chapter states their meaning: `[package]` description, authors, license; `[build]` output; `[platform]` runtime_model, arch, os; everything under `[link]` and `[optimization]`.

The rule binds the project, a party that `spine-0002` adds.

**Command-line options (proposed, except where marked).** Decided 2026-12-12: the backstop policy (`spine-0013`) is both a setting and a command-line option. (Withdrawn 2026-12-13: there is no backstop policy. The mechanism stays, for the target.) That needs a general mechanism, and the target needs it too, because the compiler takes the target from `--target` today. The mechanism is three rules:

- a setting is accepted as a command-line option only where a rule says so (`rule.setting.command-line.only-where-permitted`);
- each such setting has a rule saying so, with the command-line option as its outcome, so the list of them is a query (`rule.setting.target.on-command-line` is the first);
- **decided 2026-12-12:** where the two give different values, the disagreement is diagnosed as an error, unless an explicit command-line option lets the command-line value through. That option is called the override here; the project owner's words were "a force through flag". "Force" is not used as the term because the chapters use it for forcing a lazy value. No diagnostic code is assigned to the error yet.
- where only the command line gives a value, that value is used (`rule.setting.command-line.fills-in`).
- **decided 2026-12-12:** a value set aside by the override is still reported (`rule.setting.command-line.override-is-reported`).

**Warnings as errors (decided 2026-12-12, with no warning exempt).** Adopting this in `clef-lang-spec` needs an RFC, and `CCS8019` would there become either an info or a warning that a strict build stops on. `error-handling.md` says a warning "is promoted to an error under the `--warnaserror` policy". Here that is a setting with two values, off and on, and also a command-line option, on the same footing as the backstop policy. Two things differ from the chapter:

- The warning stays a warning. What changes is that the artifact is not produced. That keeps it clear of the decided rule that a recommendation not followed is reported as a warning (`spine-0004`).
- No warning is exempt. The chapter lists `CCS8019` as "not promoted by `--warnaserror`" and elsewhere says promotion is "the rule every warning in the framework follows". This draft follows the second sentence.

The chapters spell the option `--warnaserror`; the compiler accepts `--deny-warnings`. Neither spelling is fixed here.

The chapters name about a dozen command-line options (`--warnaserror`, `--target`, `--define`, and others) and define none of them as a kind of thing. "Option" alone is not usable as the term: the chapters use it 442 times, almost always for the `option` type.

:::add{key=sec.structure.settings kind=section parent=ch.program-structure after=sec.structure.file-kinds}
# Project settings
Values a project file declares that requirements elsewhere depend on.
:::

:::add{key=term.setting kind=term parent=sec.structure.settings forms="setting,settings"}
# setting
A named value, fixed for one compilation, that requirements in other chapters refer to. A [project file][term.file-kind.metadata.project] declares it. Some settings can also be given as a [command-line option][term.command-line-option].
:::

:::add{key=term.command-line-option kind=term parent=sec.structure.settings forms="command-line option,command-line options,command line"}
# command-line option
A value given to the implementation when it is run, outside every file.
:::

:::add{key=term.setting.package kind=term parent=term.setting forms="[package]"}
# package settings
What the project is called and how it is described. Declared under `[package]`.
:::

:::add{key=term.setting.package.name kind=term parent=term.setting.package forms="package name"}
# package name
The name of the project. Declared as `name`.
:::

:::add{key=term.setting.package.version kind=term parent=term.setting.package forms="package version"}
# package version
The version of the project. Declared as `version`.
:::

:::add{key=term.setting.build kind=term parent=term.setting forms="[build]"}
# build settings
Which files are compiled and what is produced. Declared under `[build]`.
:::

:::add{key=term.setting.build.sources kind=term parent=term.setting.build forms="sources"}
# sources
The [source files][term.file-kind.source.source] of the project. Declared as `sources`.
:::

:::add{key=term.setting.build.output-kind kind=term parent=term.setting.build forms="output kind,output_kind"}
# output kind
Whether the artifact has an entry. Declared as `output_kind`.
:::

:::add{key=term.setting.build.output-kind.executable kind=term parent=term.setting.build.output-kind forms="executable"}
# executable
The artifact has an entry and can be run.
:::

:::add{key=term.setting.build.output-kind.library kind=term parent=term.setting.build.output-kind forms="library"}
# library
The artifact has no entry and exposes its exported symbols.
:::

:::add{key=term.setting.compilation kind=term parent=term.setting forms="[compilation]"}
# compilation settings
How the project is compiled. Declared under `[compilation]`.
:::

:::add{key=term.setting.compilation.target kind=term parent=term.setting.compilation forms="compilation target"}
# target
The class of machine the project is compiled for. Declared as `target`.
:::

:::add{key=term.setting.compilation.target.cpu kind=term parent=term.setting.compilation.target forms="cpu"}
# cpu
A general-purpose processor.
:::

:::add{key=term.setting.compilation.target.mcu kind=term parent=term.setting.compilation.target forms="mcu"}
# mcu
A microcontroller.
:::

:::add{key=term.setting.compilation.target.gpu kind=term parent=term.setting.compilation.target forms="gpu"}
# gpu
A graphics processor.
:::

:::add{key=term.setting.compilation.target.fpga kind=term parent=term.setting.compilation.target forms="fpga"}
# fpga
A field-programmable gate array.
:::

:::add{key=term.setting.compilation.target.npu kind=term parent=term.setting.compilation.target forms="npu"}
# npu
A neural processing unit.
:::

:::add{key=term.setting.compilation.target.jsir kind=term parent=term.setting.compilation.target forms="jsir"}
# jsir
A JavaScript host.
:::

:::add{key=term.setting.platform kind=term parent=term.setting forms="[platform]"}
# platform settings
What the project declares about its target. Declared under `[platform]`.
:::

:::add{key=term.setting.platform.word-size kind=term parent=term.setting.platform forms="word size,word_size"}
# word size
The width of a machine word on the target, in bits. Declared as `word_size`.
:::

:::add{key=term.setting.platform.description kind=term parent=term.setting.platform forms="description setting"}
# description
Which [platform description][term.party.platform-description] the project selects. Declared as `description`.
:::

:::add{key=term.setting.compilation.warnings-as-errors kind=term parent=term.setting.compilation after=term.setting.compilation.target forms="warnings as errors"}
# warnings as errors
Whether a [warning][term.severity.warning] stops the artifact from being produced. Declared as `warnings_as_errors`.
:::

:::add{key=term.setting.compilation.warnings-as-errors.off kind=term parent=term.setting.compilation.warnings-as-errors forms="warnings as errors off"}
# off
A warning does not stop the artifact. This is the value where none is given.
:::

:::add{key=term.setting.compilation.warnings-as-errors.on kind=term parent=term.setting.compilation.warnings-as-errors after=term.setting.compilation.warnings-as-errors.off forms="warnings as errors on"}
# on
A warning stops the artifact, as an [error][term.severity.error] does.
:::

:::add{key=rule.warnings-as-errors.no-artifact kind=rule parent=sec.structure.settings keyword="SHALL NOT" binds=term.party.implementation
       subject=term.severity.warning cond=term.setting.compilation.warnings-as-errors.on}
Where [warnings as errors][term.setting.compilation.warnings-as-errors] is [on][term.setting.compilation.warnings-as-errors.on], the implementation SHALL NOT produce an artifact from a compilation in which it issued a [warning][term.severity.warning].
:::

:::add{key=rule.warnings-as-errors.on-command-line kind=rule parent=sec.structure.settings keyword=SHALL binds=term.party.implementation
       subject=term.setting.compilation.warnings-as-errors outcome=term.command-line-option}
The implementation SHALL accept [warnings as errors][term.setting.compilation.warnings-as-errors] as a [command-line option][term.command-line-option].
:::

:::add{key=term.setting.dependencies kind=term parent=term.setting forms="[dependencies]"}
# dependencies
The other projects and libraries this project uses. Declared under `[dependencies]`.
:::

:::add{key=diag.CCS8205 kind=diagnostic parent=sec.structure.settings code=CLEF1003}
# CCS8205
The word size a project file declares conflicts with the platform description, or a proof exceeds it.
:::

:::add{key=rule.setting.word-size.agrees-with-platform kind=rule parent=sec.structure.settings keyword=SHALL
       binds=term.party.project subject=term.setting.platform.word-size raises=diag.CCS8205}
The [word size][term.setting.platform.word-size] that a [project file][term.file-kind.metadata.project] declares SHALL agree with the [platform description][term.party.platform-description] it selects.
:::

:::add{key=rule.setting.command-line.only-where-permitted kind=rule parent=sec.structure.settings keyword="SHALL NOT" binds=term.party.implementation
       subject=term.command-line-option}
The implementation SHALL NOT take a [setting][term.setting] from a [command-line option][term.command-line-option] unless a rule names that setting as one it accepts so.
:::

:::add{key=term.command-line-option.override kind=term parent=term.command-line-option forms="override,forced override"}
# override
The command-line option that lets the value of another command-line option take the place of the value the [project file][term.file-kind.metadata.project] declares. It is not a [setting][term.setting] and has no place in a project file.
:::

:::add{key=rule.setting.command-line.fills-in kind=rule parent=sec.structure.settings keyword=SHALL binds=term.party.implementation
       subject=term.command-line-option}
Where a [command-line option][term.command-line-option] gives a value for a [setting][term.setting] that the [project file][term.file-kind.metadata.project] does not declare, the implementation SHALL use that value.
:::

:::add{key=rule.setting.command-line.disagreement-diagnosed kind=rule parent=sec.structure.settings keyword=SHALL binds=term.party.implementation
       subject=term.command-line-option}
Where a [command-line option][term.command-line-option] and the [project file][term.file-kind.metadata.project] give different values for a [setting][term.setting], the implementation SHALL diagnose the disagreement as an [error][term.severity.error], unless the [override][term.command-line-option.override] is given.
:::

:::add{key=rule.setting.command-line.override-uses-option kind=rule parent=sec.structure.settings keyword=SHALL binds=term.party.implementation
       subject=term.command-line-option cond=term.command-line-option.override}
Where the two give different values and the [override][term.command-line-option.override] is given, the implementation SHALL use the value of the [command-line option][term.command-line-option].
:::

:::add{key=rule.setting.command-line.override-is-reported kind=rule parent=sec.structure.settings keyword=SHALL binds=term.party.implementation
       subject=term.command-line-option cond=term.command-line-option.override}
Where the [override][term.command-line-option.override] sets aside a value the project file declares, the implementation SHALL report the [setting][term.setting], the value set aside and the value used.
:::

:::add{key=rule.setting.target.on-command-line kind=rule parent=sec.structure.settings keyword=SHALL binds=term.party.implementation
       subject=term.setting.compilation.target outcome=term.command-line-option}
The implementation SHALL accept the [target][term.setting.compilation.target] as a [command-line option][term.command-line-option].
:::
