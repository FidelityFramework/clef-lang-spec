---
title: "Clause 1: Program Structure"
weight: 10
category: Language
status: normative
description: "What a project is made of, and what each of its files supplies."
aliases:
  - /spec/draft/program-structure/
  - /spec/draft/program-structure-and-execution/
  - /spec/draft/interactive-development/
  - /spec/draft/backend-lowering-architecture/
  - /spec/draft/program-hypergraph/
  - /spec/draft/program-semantic-graph/
---

<a id="ch.program-structure"></a>
# Clause 1: Program Structure

> Live specification rendered from `spine/` (96 entries, latest Set 0221) · [Compiler Contract Matrix](https://forge.spkez.dev/FidelityFramework/clef-lang-spec/src/branch/main/matrix/01-program-structure.md) · [Diagnostics Catalog](diagnostics-catalog.md)

What a project is made of, and what each of its files supplies.

**Contents**

- [1.1 Kinds of file](#sec.structure.file-kinds) — The files of a project, grouped by what they hold.
- [1.2 Project settings](#sec.structure.settings) — Values a project file declares that requirements elsewhere depend on.
- [1.3 Entry conventions](#sec.structure.entry) — How control reaches an executable, and how the executable ends.
- [1.4 Phases](#sec.structure.phases) — When something happens to a program.
- [1.5 Positions](#sec.structure.positions) — Where in a source file a construct is written.
- [1.6 Interactive development and Proof View](#sec.program-structure.interactive) — Native `clefx` sessions, `.clefx` scripts, causal delta re-evaluation, and the versioned Proof-View protocol.

<a id="sec.structure.file-kinds"></a>
## 1.1 Kinds of file

The files of a project, grouped by what they hold.

<a id="term.file-kind"></a>
### 1.1.1 file kind

**[1.1.1/1]** What a file is for in a project. Two files with the same extension can be of different kinds.

<a id="term.file-kind.source"></a>
### 1.1.2 source

**[1.1.2/1]** A file of Clef source text. *(kind of [file kind](#term.file-kind))*

<a id="term.file-kind.source.source"></a>
### 1.1.3 source file

**[1.1.3/1]** A file of Clef source text, written by hand, that is part of a project. Its extension is `.clef`. *(kind of [source](#term.file-kind.source))*

<a id="term.file-kind.source.script"></a>
### 1.1.4 script file

**[1.1.4/1]** A file of Clef source text that is run on its own in interactive development. Its extension is `.clefx`. *(kind of [source](#term.file-kind.source))*

<a id="term.file-kind.source.binding"></a>
### 1.1.5 binding file

**[1.1.5/1]** A file of Clef source text that a binding generator produces from a foreign description. Its extension is `.clef`. *(kind of [source](#term.file-kind.source))*

<a id="term.file-kind.metadata"></a>
### 1.1.6 metadata

**[1.1.6/1]** A file that describes a project, or records what an implementation derived from it. It is not Clef source text. *(kind of [file kind](#term.file-kind))*

<a id="term.file-kind.metadata.project"></a>
### 1.1.7 project file

**[1.1.7/1]** The file that identifies a project and declares its sources, its target platform, its dependencies and its other settings. Its extension is `.fidproj` and its format is TOML. *(kind of [metadata](#term.file-kind.metadata))*

<a id="term.file-kind.metadata.interchange-descriptor"></a>
### 1.1.8 interchange descriptor

**[1.1.8/1]** A BAREWire description of the layouts a [binding file](#term.file-kind.source.binding) relies on, produced with it. *(kind of [metadata](#term.file-kind.metadata))*

<a id="term.file-kind.metadata.cache"></a>
### 1.1.9 cache

**[1.1.9/1]** A file the implementation writes so that it need not repeat work. Cache files are kept under `.clef/cache/` beside the [project file](#term.file-kind.metadata.project). *(kind of [metadata](#term.file-kind.metadata))*

<a id="term.file-kind.metadata.cache.graph"></a>
### 1.1.10 graph cache

**[1.1.10/1]** The stored program graph of a unit, with the documentation attributes of its symbols. Its extension is `.fphg`. *(kind of [cache](#term.file-kind.metadata.cache))*

<a id="term.file-kind.metadata.cache.proof"></a>
### 1.1.11 proof cache

**[1.1.11/1]** Stored results of proving, kept so that they need not be established again. Its extension is `.fnproof`. *(kind of [cache](#term.file-kind.metadata.cache))*

<a id="sec.structure.settings"></a>
## 1.2 Project settings

Values a project file declares that requirements elsewhere depend on.

<a id="term.setting"></a>
### 1.2.1 setting

**[1.2.1/1]** A named value, fixed for one compilation, that requirements in other chapters refer to. A [project file](#term.file-kind.metadata.project) declares it. Some settings can also be given as a [command-line option](#term.command-line-option).

<a id="term.setting.package"></a>
### 1.2.2 package settings

**[1.2.2/1]** What the project is called and how it is described. Declared under `[package]`. *(kind of [setting](#term.setting))*

<a id="term.setting.package.name"></a>
### 1.2.3 package name

**[1.2.3/1]** The name of the project. Declared as `name`. *(kind of [package settings](#term.setting.package))*

<a id="term.setting.package.version"></a>
### 1.2.4 package version

**[1.2.4/1]** The version of the project. Declared as `version`. *(kind of [package settings](#term.setting.package))*

<a id="term.setting.build"></a>
### 1.2.5 build settings

**[1.2.5/1]** Which files are compiled and what is produced. Declared under `[build]`. *(kind of [setting](#term.setting))*

<a id="term.setting.build.sources"></a>
### 1.2.6 sources

**[1.2.6/1]** The [source files](#term.file-kind.source.source) of the project. Declared as `sources`. *(kind of [build settings](#term.setting.build))*

<a id="term.setting.build.output-kind"></a>
### 1.2.7 output kind

**[1.2.7/1]** Whether the artifact has an entry. Declared as `output_kind`. *(kind of [build settings](#term.setting.build))*

<a id="term.setting.build.output-kind.executable"></a>
### 1.2.8 executable

**[1.2.8/1]** The artifact has an entry and can be run. *(kind of [output kind](#term.setting.build.output-kind))*

<a id="term.setting.build.output-kind.library"></a>
### 1.2.9 library

**[1.2.9/1]** The artifact has no entry and exposes its exported symbols. *(kind of [output kind](#term.setting.build.output-kind))*

<a id="term.setting.compilation"></a>
### 1.2.10 compilation settings

**[1.2.10/1]** How the project is compiled. Declared under `[compilation]`. *(kind of [setting](#term.setting))*

<a id="term.setting.compilation.target"></a>
### 1.2.11 target

**[1.2.11/1]** The class of machine the project is compiled for. Declared as `target`. *(kind of [compilation settings](#term.setting.compilation))*

<a id="rule.setting.target.on-command-line"></a>
**[1.2.11/2]** The implementation SHALL accept the [target](#term.setting.compilation.target) as a [command-line option](#term.command-line-option). *(Set 0006)*

<a id="term.setting.compilation.target.cpu"></a>
### 1.2.12 cpu

**[1.2.12/1]** A general-purpose processor. *(kind of [target](#term.setting.compilation.target))*

<a id="term.setting.compilation.target.mcu"></a>
### 1.2.13 mcu

**[1.2.13/1]** A microcontroller. *(kind of [target](#term.setting.compilation.target))*

<a id="term.setting.compilation.target.gpu"></a>
### 1.2.14 gpu

**[1.2.14/1]** A graphics processor. *(kind of [target](#term.setting.compilation.target))*

<a id="term.setting.compilation.target.fpga"></a>
### 1.2.15 fpga

**[1.2.15/1]** A field-programmable gate array. *(kind of [target](#term.setting.compilation.target))*

<a id="term.setting.compilation.target.npu"></a>
### 1.2.16 npu

**[1.2.16/1]** A neural processing unit. *(kind of [target](#term.setting.compilation.target))*

<a id="term.setting.compilation.target.jsir"></a>
### 1.2.17 jsir

**[1.2.17/1]** A JavaScript host. *(kind of [target](#term.setting.compilation.target))*

<a id="term.setting.compilation.warnings-as-errors"></a>
### 1.2.18 warnings as errors

**[1.2.18/1]** Whether a [warning](02-conformance.md#term.severity.warning) stops the artifact from being produced. Declared as `warnings_as_errors`. *(kind of [compilation settings](#term.setting.compilation))*

<a id="rule.warnings-as-errors.on-command-line"></a>
**[1.2.18/2]** The implementation SHALL accept [warnings as errors](#term.setting.compilation.warnings-as-errors) as a [command-line option](#term.command-line-option). *(Set 0006)*

<a id="term.setting.compilation.warnings-as-errors.off"></a>
### 1.2.19 off

**[1.2.19/1]** A warning does not stop the artifact. This is the value where none is given. *(kind of [warnings as errors](#term.setting.compilation.warnings-as-errors))*

<a id="term.setting.compilation.warnings-as-errors.on"></a>
### 1.2.20 on

**[1.2.20/1]** A warning stops the artifact, as an [error](02-conformance.md#term.severity.error) does. *(kind of [warnings as errors](#term.setting.compilation.warnings-as-errors))*

<a id="term.setting.compilation.defines"></a>
### 1.2.21 defines

**[1.2.21/1]** The list of [compilation symbols](05-lexical-structure.md#term.compilation-symbol) defined as `true` for a compilation. Declared as `defines` under `[compilation]` in a [project file](#term.file-kind.metadata.project). *(kind of [compilation settings](#term.setting.compilation))*

<a id="rule.setting.defines.on-command-line"></a>
**[1.2.21/2]** The implementation SHALL accept [defines](#term.setting.compilation.defines) as a [command-line option](#term.command-line-option). *(Set 0221)*

<a id="term.setting.compilation.known-defines"></a>
### 1.2.22 known_defines

**[1.2.22/1]** The declared vocabulary of [compilation symbols](05-lexical-structure.md#term.compilation-symbol) permitted in `#if` [conditional directives](05-lexical-structure.md#term.lexical-element.directive.conditional) for a project, including symbols that are currently inactive (`false`). Declared as `known_defines` under `[compilation]` in a [project file](#term.file-kind.metadata.project). *(kind of [compilation settings](#term.setting.compilation))*

<a id="term.setting.platform"></a>
### 1.2.23 platform settings

**[1.2.23/1]** What the project declares about its target. Declared under `[platform]`. *(kind of [setting](#term.setting))*

<a id="term.setting.platform.word-size"></a>
### 1.2.24 word size

**[1.2.24/1]** The width of a machine word on the target, in bits. Declared as `word_size`. *(kind of [platform settings](#term.setting.platform))*

<a id="rule.setting.word-size.agrees-with-platform"></a>
**[1.2.24/2]** The [word size](#term.setting.platform.word-size) that a [project file](#term.file-kind.metadata.project) declares SHALL agree with the [platform description](02-conformance.md#term.party.platform-description) it selects. *(Set 0006)*

<a id="term.setting.platform.description"></a>
### 1.2.25 description

**[1.2.25/1]** Which [platform description](02-conformance.md#term.party.platform-description) the project selects. Declared as `description`. *(kind of [platform settings](#term.setting.platform))*

<a id="term.setting.dependencies"></a>
### 1.2.26 dependencies

**[1.2.26/1]** The other projects and libraries this project uses. Declared under `[dependencies]`. *(kind of [setting](#term.setting))*

<a id="term.command-line-option"></a>
### 1.2.27 command-line option

**[1.2.27/1]** A value given to the implementation when it is run, outside every file.

<a id="rule.setting.command-line.only-where-permitted"></a>
**[1.2.27/2]** The implementation SHALL NOT take a [setting](#term.setting) from a [command-line option](#term.command-line-option) unless a rule names that setting as one it accepts so. *(Set 0006)*

<a id="rule.setting.command-line.fills-in"></a>
**[1.2.27/3]** Where a [command-line option](#term.command-line-option) gives a value for a [setting](#term.setting) that the [project file](#term.file-kind.metadata.project) does not declare, the implementation SHALL use that value. *(Set 0006)*

<a id="rule.setting.command-line.disagreement-diagnosed"></a>
**[1.2.27/4]** Where a [command-line option](#term.command-line-option) and the [project file](#term.file-kind.metadata.project) give different values for a [setting](#term.setting), the implementation SHALL diagnose the disagreement as an [error](02-conformance.md#term.severity.error), unless the [override](#term.command-line-option.override) is given. *(Set 0006)*

<a id="rule.setting.command-line.override-uses-option"></a>
**[1.2.27/5]** Where the two give different values and the [override](#term.command-line-option.override) is given, the implementation SHALL use the value of the [command-line option](#term.command-line-option). *(when [override](#term.command-line-option.override); Set 0006)*

<a id="rule.setting.command-line.override-is-reported"></a>
**[1.2.27/6]** Where the [override](#term.command-line-option.override) sets aside a value the project file declares, the implementation SHALL report the [setting](#term.setting), the value set aside and the value used. *(when [override](#term.command-line-option.override); Set 0006)*

<a id="term.command-line-option.override"></a>
### 1.2.28 override

**[1.2.28/1]** The command-line option that lets the value of another command-line option take the place of the value the [project file](#term.file-kind.metadata.project) declares. It is not a [setting](#term.setting) and has no place in a project file. *(kind of [command-line option](#term.command-line-option))*

### 1.2.29 Rules

<a id="rule.warnings-as-errors.no-artifact"></a>
**[1.2.29/1]** Where [warnings as errors](#term.setting.compilation.warnings-as-errors) is [on](#term.setting.compilation.warnings-as-errors.on), the implementation SHALL NOT produce an artifact from a compilation in which it issued a [warning](02-conformance.md#term.severity.warning). *(when [on](#term.setting.compilation.warnings-as-errors.on); Set 0006)*

### 1.2.30 Additional diagnostics

<a id="diag.CCS8205"></a>
- **[1.2.30/1]** [`CLEF1003`](diagnostics-catalog.md#CLEF1003) (`diag.CCS8205`): The word size a project file declares conflicts with the platform description, or a proof exceeds it.

<a id="sec.structure.entry"></a>
## 1.3 Entry conventions

How control reaches an executable, and how the executable ends.

<a id="term.entry-convention"></a>
### 1.3.1 entry convention

**[1.3.1/1]** How control reaches an [executable](#term.setting.build.output-kind.executable) and how the executable ends.

<a id="rule.entry.stated-by-platform-description"></a>
**[1.3.1/2]** For an [executable](#term.setting.build.output-kind.executable), the implementation SHALL use the [entry convention](#term.entry-convention) that the selected [platform description](02-conformance.md#term.party.platform-description) states. *(when [executable](#term.setting.build.output-kind.executable); Set 0007)*

<a id="rule.entry.mcu.reset-vector"></a>
**[1.3.1/3]** For an [executable](#term.setting.build.output-kind.executable) whose [target](#term.setting.compilation.target) is [mcu](#term.setting.compilation.target.mcu), the implementation SHALL use the [reset-vector entry](#term.entry-convention.reset-vector). *(when [executable](#term.setting.build.output-kind.executable); Set 0007)*

<a id="rule.entry.jsir.module-export"></a>
**[1.3.1/4]** For an [executable](#term.setting.build.output-kind.executable) whose [target](#term.setting.compilation.target) is [jsir](#term.setting.compilation.target.jsir), the implementation SHALL use the [module-export entry](#term.entry-convention.module-export). *(when [executable](#term.setting.build.output-kind.executable); Set 0007)*

<a id="term.entry-convention.main"></a>
### 1.3.2 main entry

**[1.3.2/1]** The C library of the platform supplies the start-up code, which calls `main`. The executable ends when `main` returns. *(kind of [entry convention](#term.entry-convention))*

<a id="term.entry-convention.start-symbol"></a>
### 1.3.3 start-symbol entry

**[1.3.3/1]** The operating system enters the executable at a start symbol that the implementation generates. The executable ends with an exit system call. *(kind of [entry convention](#term.entry-convention))*

<a id="term.entry-convention.reset-vector"></a>
### 1.3.4 reset-vector entry

**[1.3.4/1]** The processor enters the executable at the address in its reset vector. There is no operating system; the executable ends by halting. *(kind of [entry convention](#term.entry-convention))*

<a id="term.entry-convention.module-export"></a>
### 1.3.5 module-export entry

**[1.3.5/1]** The executable is a module. The host calls what the module exports, and each call is an entry. Ending belongs to the host. *(kind of [entry convention](#term.entry-convention))*

<a id="sec.structure.phases"></a>
## 1.4 Phases

When something happens to a program.

<a id="term.phase"></a>
### 1.4.1 phase

**[1.4.1/1]** A span in the handling of a program, defined by what has been fixed when it ends.

<a id="term.phase.binding-generation"></a>
### 1.4.2 binding generation

**[1.4.2/1]** The run of a tool that produces [binding files](#term.file-kind.source.binding) from a foreign description. It comes before the design time of every program that uses them. *(kind of [phase](#term.phase))*

<a id="term.phase.compile-time"></a>
### 1.4.3 compile time

**[1.4.3/1]** Design time and build time together. *(kind of [phase](#term.phase))*

<a id="rule.phase.diagnosed-at-compile-time"></a>
**[1.4.3/2]** The implementation SHALL issue the diagnostic for a violated rule at [compile time](#term.phase.compile-time), unless the rule names another [phase](#term.phase). *(Set 0008)*

<a id="term.phase.compile-time.design-time"></a>
### 1.4.4 design time

**[1.4.4/1]** Program checking: from the moment source text is presented until the checked result for a region of the program is published for lowering. Fixed at the end: types, settled facts, and whether each required property holds. It can be repeated or continuous. *(kind of [compile time](#term.phase.compile-time))*

<a id="rule.phase.design-time-fact-not-recomputed"></a>
**[1.4.4/2]** At [build time](#term.phase.compile-time.build-time) the implementation SHALL NOT work out again a fact fixed at [design time](#term.phase.compile-time.design-time). *(when [build time](#term.phase.compile-time.build-time); Set 0008)*

<a id="term.phase.compile-time.build-time"></a>
### 1.4.5 build time

**[1.4.5/1]** Lowering: from the publication of a checked region until the artifact is produced. Fixed at the end: how the program is realized for one target. *(kind of [compile time](#term.phase.compile-time))*

<a id="term.phase.compile-time.build-time.link-time"></a>
### 1.4.6 link time

**[1.4.6/1]** The part of build time in which separately lowered units are combined. *(kind of [build time](#term.phase.compile-time.build-time))*

<a id="term.phase.artifact-validation"></a>
### 1.4.7 artifact validation

**[1.4.7/1]** From the production of the artifact until it is accepted. Fixed at the end: that the artifact agrees with the declarations it was built from. *(kind of [phase](#term.phase))*

<a id="term.phase.provisioning"></a>
### 1.4.8 provisioning

**[1.4.8/1]** Fixing the storage and capacity of a deployment for a target. It comes before run time, and exists only under a [profile](02-conformance.md#term.profile) that defines it. *(kind of [phase](#term.phase))*

<a id="term.phase.run-time"></a>
### 1.4.9 run time

**[1.4.9/1]** From the moment the artifact begins executing on its target until execution ends. Nothing is fixed; values are computed. *(kind of [phase](#term.phase))*

<a id="term.phase.run-time.startup"></a>
### 1.4.10 startup

**[1.4.10/1]** The first part of run time, in which eager static initializers execute. *(kind of [run time](#term.phase.run-time))*

<a id="sec.structure.positions"></a>
## 1.5 Positions

Where in a source file a construct is written.

<a id="term.position"></a>
### 1.5.1 position

**[1.5.1/1]** Where in a [source file](#term.file-kind.source) a construct is written, by the syntax that surrounds it.

<a id="term.position.module-level"></a>
### 1.5.2 module level

**[1.5.2/1]** Directly inside a module, outside every declaration body. *(kind of [position](#term.position))*

<a id="term.position.signature"></a>
### 1.5.3 signature

**[1.5.3/1]** Inside `signature ... end`, or on a `val` declaration that has no body. *(kind of [position](#term.position))*

<a id="term.position.type-declaration"></a>
### 1.5.4 type declaration

**[1.5.4/1]** The clauses that follow the fields or cases of a record or union declaration. *(kind of [position](#term.position))*

<a id="term.position.preamble"></a>
### 1.5.5 preamble

**[1.5.5/1]** The leading clauses of a body, before its first executable expression. *(kind of [position](#term.position))*

<a id="term.position.preamble.function"></a>
### 1.5.6 function preamble

**[1.5.6/1]** The preamble of the body of a `let`-bound function. *(kind of [preamble](#term.position.preamble))*

<a id="term.position.preamble.loop"></a>
### 1.5.7 loop preamble

**[1.5.7/1]** The preamble of a loop body: the clauses immediately after `do`. *(kind of [preamble](#term.position.preamble))*

<a id="term.position.expression"></a>
### 1.5.8 expression position

**[1.5.8/1]** Anywhere an expression can be written inside a body, after the preamble. *(kind of [position](#term.position))*

<a id="term.position.pattern"></a>
### 1.5.9 pattern position

**[1.5.9/1]** Anywhere a pattern can be written. *(kind of [position](#term.position))*

<a id="term.position.type"></a>
### 1.5.10 type position

**[1.5.10/1]** Anywhere a type can be written. *(kind of [position](#term.position))*

<a id="sec.program-structure.interactive"></a>
## 1.6 Interactive development and Proof View

Native `clefx` sessions, `.clefx` scripts, causal delta re-evaluation, and the versioned Proof-View protocol.

<a id="term.interactive-session"></a>
### 1.6.1 interactive session

**[1.6.1/1]** A live `clefx` or editor session that accepts incremental Clef source and `.clefx` submissions, tracks `checkGeneration` revisions, and executes admitted code natively via LLVM JIT without a separate interpreter.

<a id="rule.interactive.one-native-pipeline"></a>
**[1.6.1/2]** The implementation SHALL compile and execute [interactive session](#term.interactive-session) submissions and `.clefx` scripts through the same CCS, Baker, Alex, and native JIT lowering contracts as ahead-of-time compilation, displaying values from compiler-known layout information without runtime reflection or re-evaluating user expressions. *(Set 0209)*

<a id="rule.interactive.utf16-and-ccs0039"></a>
**[1.6.1/3]** An editor service for an [interactive session](#term.interactive-session) SHALL encode all LSP character offsets in UTF-16 code units and anchor qualified access to a missing member of an in-scope module (`Mod.missing`) as a single `CCS0039` diagnostic on the missing member. *(Set 0209)*

<a id="term.proof-view-snapshot"></a>
### 1.6.2 proof-view snapshot

**[1.6.2/1]** An immutable, `checkGeneration`-stamped publication of resolved types, ranges, permissions, diagnostics, and six-state CCS/Baker proof verdicts exposed by a proof-aware editor server.

<a id="rule.proof-view.immutable-and-stale-rejected"></a>
**[1.6.2/2]** On every source, manifest, platform, or dependency edit, the implementation SHALL atomically increment `checkGeneration`, invalidate prior caches, publish only immutable frozen [proof-view snapshots](#term.proof-view-snapshot), and reject any request carrying a superseded `checkGeneration` with LSP `ContentModified` (`-32801`). *(Set 0209)*

<a id="rule.proof-view.single-authority-six-states"></a>
**[1.6.2/3]** An editor server or [proof-view snapshot](#term.proof-view-snapshot) adapter SHALL NOT invoke an independent SMT solver or promote `refuted`, `vacuous`, `pending`, `unknown`, or `not-dispatched` verdicts from CCS/Baker's staged discharge to `proved`. *(Set 0209)*

### 1.6.3 Rules

<a id="rule.proof-view.vacuous-refused"></a>
> **[1.6.3/1]** [`CLEF1002`](diagnostics-catalog.md#CLEF1002) A program SHALL NOT rely on a vacuous [obligation](03-operation-placement.md#term.obligation) discharge (`VacuousPremises`, `ValidWithoutPremises`, or `IgnoresParticipants`) to satisfy a required contract or proof commitment. *(Set 0209)*
> *Diagnostic `CLEF1002` (`diag.proof-view.vacuous`):* A proof obligation discharged vacuously due to unsatisfiable premises, validity independent of premises, or ignoring declared participants.

### 1.6.4 Additional diagnostics

<a id="diag.CCS0039"></a>
- **[1.6.4/1]** [`CLEF1001`](diagnostics-catalog.md#CLEF1001) (`diag.CCS0039`): A qualified name references a member that does not exist in an in-scope module (anchored on the missing member without cascading onto the module identifier).

<a id="ch.program-structure-references"></a>
## 1.7 References (Informative)

- Haynes, H. (2026). [*The Program Hypergraph*](https://arxiv.org/abs/2603.17627) — multi-participant graph structure and lowering transport.
- Haynes, H. (2026). [*Decidable By Construction*](https://arxiv.org/abs/2603.25414) — compilation targets, verification modes, and proof composition.
- Haynes, H. (2026). [*Coexponential Exploration in the Clef Programming Language*](https://arxiv.org/abs/2610.12911) — contextual refinement and differential reuse across native targets.
