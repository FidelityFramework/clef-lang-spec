# Clause 1: Program Structure — Contract Matrix

> Live compiler contract matrix rendered from `spine/` (96 entries, latest Set 0221) · [Normative Spec](../spec/01-program-structure.md) · [Diagnostics Catalog](../spec/diagnostics-catalog.md)

What a project is made of, and what each of its files supplies.

## 1.1 Kinds of file (`sec.structure.file-kinds`)

### Vocabulary

| Anchor | Set | Term | Key | Definition |
|---|---:|---|---|---|
| [[1.1.1/1]](../spec/01-program-structure.md#term.file-kind) | 0001 | **file kind** | `term.file-kind` | What a file is for in a project. Two files with the same extension can be of different kinds. |
| [[1.1.2/1]](../spec/01-program-structure.md#term.file-kind.source) | 0001 | **source** | `term.file-kind.source` | A file of Clef source text. |
| [[1.1.3/1]](../spec/01-program-structure.md#term.file-kind.source.source) | 0001 | **source file** | `term.file-kind.source.source` | A file of Clef source text, written by hand, that is part of a project. Its extension is `.clef`. |
| [[1.1.4/1]](../spec/01-program-structure.md#term.file-kind.source.script) | 0001 | **script file** | `term.file-kind.source.script` | A file of Clef source text that is run on its own in interactive development. Its extension is `.clefx`. |
| [[1.1.5/1]](../spec/01-program-structure.md#term.file-kind.source.binding) | 0001 | **binding file** | `term.file-kind.source.binding` | A file of Clef source text that a binding generator produces from a foreign description. Its extension is `.clef`. |
| [[1.1.6/1]](../spec/01-program-structure.md#term.file-kind.metadata) | 0001 | **metadata** | `term.file-kind.metadata` | A file that describes a project, or records what an implementation derived from it. It is not Clef source text. |
| [[1.1.7/1]](../spec/01-program-structure.md#term.file-kind.metadata.project) | 0001 | **project file** | `term.file-kind.metadata.project` | The file that identifies a project and declares its sources, its target platform, its dependencies and its other settings. Its extension is `.fidproj` and its format is TOML. |
| [[1.1.8/1]](../spec/01-program-structure.md#term.file-kind.metadata.interchange-descriptor) | 0001 | **interchange descriptor** | `term.file-kind.metadata.interchange-descriptor` | A BAREWire description of the layouts a binding file relies on, produced with it. |
| [[1.1.9/1]](../spec/01-program-structure.md#term.file-kind.metadata.cache) | 0001 | **cache** | `term.file-kind.metadata.cache` | A file the implementation writes so that it need not repeat work. Cache files are kept under `.clef/cache/` beside the project file. |
| [[1.1.10/1]](../spec/01-program-structure.md#term.file-kind.metadata.cache.graph) | 0001 | **graph cache** | `term.file-kind.metadata.cache.graph` | The stored program graph of a unit, with the documentation attributes of its symbols. Its extension is `.fphg`. |
| [[1.1.11/1]](../spec/01-program-structure.md#term.file-kind.metadata.cache.proof) | 0001 | **proof cache** | `term.file-kind.metadata.cache.proof` | Stored results of proving, kept so that they need not be established again. Its extension is `.fnproof`. |

## 1.2 Project settings (`sec.structure.settings`)

### Vocabulary

| Anchor | Set | Term | Key | Definition |
|---|---:|---|---|---|
| [[1.2.1/1]](../spec/01-program-structure.md#term.setting) | 0006 | **setting** | `term.setting` | A named value, fixed for one compilation, that requirements in other chapters refer to. A project file declares it. Some settings can also be given as a command-line option. |
| [[1.2.2/1]](../spec/01-program-structure.md#term.setting.package) | 0006 | **package settings** | `term.setting.package` | What the project is called and how it is described. Declared under `[package]`. |
| [[1.2.3/1]](../spec/01-program-structure.md#term.setting.package.name) | 0006 | **package name** | `term.setting.package.name` | The name of the project. Declared as `name`. |
| [[1.2.4/1]](../spec/01-program-structure.md#term.setting.package.version) | 0006 | **package version** | `term.setting.package.version` | The version of the project. Declared as `version`. |
| [[1.2.5/1]](../spec/01-program-structure.md#term.setting.build) | 0006 | **build settings** | `term.setting.build` | Which files are compiled and what is produced. Declared under `[build]`. |
| [[1.2.6/1]](../spec/01-program-structure.md#term.setting.build.sources) | 0006 | **sources** | `term.setting.build.sources` | The source files of the project. Declared as `sources`. |
| [[1.2.7/1]](../spec/01-program-structure.md#term.setting.build.output-kind) | 0006 | **output kind** | `term.setting.build.output-kind` | Whether the artifact has an entry. Declared as `output_kind`. |
| [[1.2.8/1]](../spec/01-program-structure.md#term.setting.build.output-kind.executable) | 0006 | **executable** | `term.setting.build.output-kind.executable` | The artifact has an entry and can be run. |
| [[1.2.9/1]](../spec/01-program-structure.md#term.setting.build.output-kind.library) | 0006 | **library** | `term.setting.build.output-kind.library` | The artifact has no entry and exposes its exported symbols. |
| [[1.2.10/1]](../spec/01-program-structure.md#term.setting.compilation) | 0006 | **compilation settings** | `term.setting.compilation` | How the project is compiled. Declared under `[compilation]`. |
| [[1.2.11/1]](../spec/01-program-structure.md#term.setting.compilation.target) | 0006 | **target** | `term.setting.compilation.target` | The class of machine the project is compiled for. Declared as `target`. |
| [[1.2.12/1]](../spec/01-program-structure.md#term.setting.compilation.target.cpu) | 0006 | **cpu** | `term.setting.compilation.target.cpu` | A general-purpose processor. |
| [[1.2.13/1]](../spec/01-program-structure.md#term.setting.compilation.target.mcu) | 0006 | **mcu** | `term.setting.compilation.target.mcu` | A microcontroller. |
| [[1.2.14/1]](../spec/01-program-structure.md#term.setting.compilation.target.gpu) | 0006 | **gpu** | `term.setting.compilation.target.gpu` | A graphics processor. |
| [[1.2.15/1]](../spec/01-program-structure.md#term.setting.compilation.target.fpga) | 0006 | **fpga** | `term.setting.compilation.target.fpga` | A field-programmable gate array. |
| [[1.2.16/1]](../spec/01-program-structure.md#term.setting.compilation.target.npu) | 0006 | **npu** | `term.setting.compilation.target.npu` | A neural processing unit. |
| [[1.2.17/1]](../spec/01-program-structure.md#term.setting.compilation.target.jsir) | 0006 | **jsir** | `term.setting.compilation.target.jsir` | A JavaScript host. |
| [[1.2.18/1]](../spec/01-program-structure.md#term.setting.compilation.warnings-as-errors) | 0006 | **warnings as errors** | `term.setting.compilation.warnings-as-errors` | Whether a warning stops the artifact from being produced. Declared as `warnings_as_errors`. |
| [[1.2.19/1]](../spec/01-program-structure.md#term.setting.compilation.warnings-as-errors.off) | 0006 | **off** | `term.setting.compilation.warnings-as-errors.off` | A warning does not stop the artifact. This is the value where none is given. |
| [[1.2.20/1]](../spec/01-program-structure.md#term.setting.compilation.warnings-as-errors.on) | 0006 | **on** | `term.setting.compilation.warnings-as-errors.on` | A warning stops the artifact, as an error does. |
| [[1.2.21/1]](../spec/01-program-structure.md#term.setting.compilation.defines) | 0221 | **defines** | `term.setting.compilation.defines` | The list of compilation symbols defined as `true` for a compilation. Declared as `defines` under `[compilation]` in a project file. |
| [[1.2.22/1]](../spec/01-program-structure.md#term.setting.compilation.known-defines) | 0221 | **known_defines** | `term.setting.compilation.known-defines` | The declared vocabulary of compilation symbols permitted in `#if` conditional directives for a project, including symbols that are currently inactive (`false`). Declared as `known_defines` under `[compilation]` in a project file. |
| [[1.2.23/1]](../spec/01-program-structure.md#term.setting.platform) | 0006 | **platform settings** | `term.setting.platform` | What the project declares about its target. Declared under `[platform]`. |
| [[1.2.24/1]](../spec/01-program-structure.md#term.setting.platform.word-size) | 0006 | **word size** | `term.setting.platform.word-size` | The width of a machine word on the target, in bits. Declared as `word_size`. |
| [[1.2.25/1]](../spec/01-program-structure.md#term.setting.platform.description) | 0006 | **description** | `term.setting.platform.description` | Which platform description the project selects. Declared as `description`. |
| [[1.2.26/1]](../spec/01-program-structure.md#term.setting.dependencies) | 0006 | **dependencies** | `term.setting.dependencies` | The other projects and libraries this project uses. Declared under `[dependencies]`. |
| [[1.2.27/1]](../spec/01-program-structure.md#term.command-line-option) | 0006 | **command-line option** | `term.command-line-option` | A value given to the implementation when it is run, outside every file. |
| [[1.2.28/1]](../spec/01-program-structure.md#term.command-line-option.override) | 0006 | **override** | `term.command-line-option.override` | The command-line option that lets the value of another command-line option take the place of the value the project file declares. It is not a setting and has no place in a project file. |

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[1.2.29/1]](../spec/01-program-structure.md#rule.warnings-as-errors.no-artifact) | 0006 | `rule.warnings-as-errors.no-artifact` | implementation | **SHALL NOT** | — | Where warnings as errors is on, the implementation SHALL NOT produce an artifact from a compilation in which it issued a warning. |
| [[1.2.18/2]](../spec/01-program-structure.md#rule.warnings-as-errors.on-command-line) | 0006 | `rule.warnings-as-errors.on-command-line` | implementation | **SHALL** | — | The implementation SHALL accept warnings as errors as a command-line option. |
| [[1.2.24/2]](../spec/01-program-structure.md#rule.setting.word-size.agrees-with-platform) | 0006 | `rule.setting.word-size.agrees-with-platform` | project | **SHALL** | [`CLEF1003`](../spec/diagnostics-catalog.md#CLEF1003) | The word size that a project file declares SHALL agree with the platform description it selects. |
| [[1.2.27/2]](../spec/01-program-structure.md#rule.setting.command-line.only-where-permitted) | 0006 | `rule.setting.command-line.only-where-permitted` | implementation | **SHALL NOT** | — | The implementation SHALL NOT take a setting from a command-line option unless a rule names that setting as one it accepts so. |
| [[1.2.27/3]](../spec/01-program-structure.md#rule.setting.command-line.fills-in) | 0006 | `rule.setting.command-line.fills-in` | implementation | **SHALL** | — | Where a command-line option gives a value for a setting that the project file does not declare, the implementation SHALL use that value. |
| [[1.2.27/4]](../spec/01-program-structure.md#rule.setting.command-line.disagreement-diagnosed) | 0006 | `rule.setting.command-line.disagreement-diagnosed` | implementation | **SHALL** | — | Where a command-line option and the project file give different values for a setting, the implementation SHALL diagnose the disagreement as an error, unless the override is given. |
| [[1.2.27/5]](../spec/01-program-structure.md#rule.setting.command-line.override-uses-option) | 0006 | `rule.setting.command-line.override-uses-option` | implementation | **SHALL** | — | Where the two give different values and the override is given, the implementation SHALL use the value of the command-line option. |
| [[1.2.27/6]](../spec/01-program-structure.md#rule.setting.command-line.override-is-reported) | 0006 | `rule.setting.command-line.override-is-reported` | implementation | **SHALL** | — | Where the override sets aside a value the project file declares, the implementation SHALL report the setting, the value set aside and the value used. |
| [[1.2.11/2]](../spec/01-program-structure.md#rule.setting.target.on-command-line) | 0006 | `rule.setting.target.on-command-line` | implementation | **SHALL** | — | The implementation SHALL accept the target as a command-line option. |
| [[1.2.21/2]](../spec/01-program-structure.md#rule.setting.defines.on-command-line) | 0221 | `rule.setting.defines.on-command-line` | implementation | **SHALL** | — | The implementation SHALL accept defines as a command-line option. |

### Diagnostics Index

| Code | Set | Key | Raised By | Meaning |
|---|---:|---|---|---|
| **[`CLEF1003`](../spec/diagnostics-catalog.md#CLEF1003)** | 0006 | `diag.CCS8205` | `rule.setting.word-size.agrees-with-platform` | The word size a project file declares conflicts with the platform description, or a proof exceeds it. |

## 1.3 Entry conventions (`sec.structure.entry`)

### Vocabulary

| Anchor | Set | Term | Key | Definition |
|---|---:|---|---|---|
| [[1.3.1/1]](../spec/01-program-structure.md#term.entry-convention) | 0007 | **entry convention** | `term.entry-convention` | How control reaches an executable and how the executable ends. |
| [[1.3.2/1]](../spec/01-program-structure.md#term.entry-convention.main) | 0007 | **main entry** | `term.entry-convention.main` | The C library of the platform supplies the start-up code, which calls `main`. The executable ends when `main` returns. |
| [[1.3.3/1]](../spec/01-program-structure.md#term.entry-convention.start-symbol) | 0007 | **start-symbol entry** | `term.entry-convention.start-symbol` | The operating system enters the executable at a start symbol that the implementation generates. The executable ends with an exit system call. |
| [[1.3.4/1]](../spec/01-program-structure.md#term.entry-convention.reset-vector) | 0007 | **reset-vector entry** | `term.entry-convention.reset-vector` | The processor enters the executable at the address in its reset vector. There is no operating system; the executable ends by halting. |
| [[1.3.5/1]](../spec/01-program-structure.md#term.entry-convention.module-export) | 0007 | **module-export entry** | `term.entry-convention.module-export` | The executable is a module. The host calls what the module exports, and each call is an entry. Ending belongs to the host. |

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[1.3.1/2]](../spec/01-program-structure.md#rule.entry.stated-by-platform-description) | 0007 | `rule.entry.stated-by-platform-description` | implementation | **SHALL** | — | For an executable, the implementation SHALL use the entry convention that the selected platform description states. |
| [[1.3.1/3]](../spec/01-program-structure.md#rule.entry.mcu.reset-vector) | 0007 | `rule.entry.mcu.reset-vector` | implementation | **SHALL** | — | For an executable whose target is mcu, the implementation SHALL use the reset-vector entry. |
| [[1.3.1/4]](../spec/01-program-structure.md#rule.entry.jsir.module-export) | 0007 | `rule.entry.jsir.module-export` | implementation | **SHALL** | — | For an executable whose target is jsir, the implementation SHALL use the module-export entry. |

## 1.4 Phases (`sec.structure.phases`)

### Vocabulary

| Anchor | Set | Term | Key | Definition |
|---|---:|---|---|---|
| [[1.4.1/1]](../spec/01-program-structure.md#term.phase) | 0008 | **phase** | `term.phase` | A span in the handling of a program, defined by what has been fixed when it ends. |
| [[1.4.2/1]](../spec/01-program-structure.md#term.phase.binding-generation) | 0008 | **binding generation** | `term.phase.binding-generation` | The run of a tool that produces binding files from a foreign description. It comes before the design time of every program that uses them. |
| [[1.4.3/1]](../spec/01-program-structure.md#term.phase.compile-time) | 0008 | **compile time** | `term.phase.compile-time` | Design time and build time together. |
| [[1.4.4/1]](../spec/01-program-structure.md#term.phase.compile-time.design-time) | 0008 | **design time** | `term.phase.compile-time.design-time` | Program checking: from the moment source text is presented until the checked result for a region of the program is published for lowering. Fixed at the end: types, settled facts, and whether each required property holds. It can be repeated or continuous. |
| [[1.4.5/1]](../spec/01-program-structure.md#term.phase.compile-time.build-time) | 0008 | **build time** | `term.phase.compile-time.build-time` | Lowering: from the publication of a checked region until the artifact is produced. Fixed at the end: how the program is realized for one target. |
| [[1.4.6/1]](../spec/01-program-structure.md#term.phase.compile-time.build-time.link-time) | 0008 | **link time** | `term.phase.compile-time.build-time.link-time` | The part of build time in which separately lowered units are combined. |
| [[1.4.7/1]](../spec/01-program-structure.md#term.phase.artifact-validation) | 0008 | **artifact validation** | `term.phase.artifact-validation` | From the production of the artifact until it is accepted. Fixed at the end: that the artifact agrees with the declarations it was built from. |
| [[1.4.8/1]](../spec/01-program-structure.md#term.phase.provisioning) | 0008 | **provisioning** | `term.phase.provisioning` | Fixing the storage and capacity of a deployment for a target. It comes before run time, and exists only under a profile that defines it. |
| [[1.4.9/1]](../spec/01-program-structure.md#term.phase.run-time) | 0008 | **run time** | `term.phase.run-time` | From the moment the artifact begins executing on its target until execution ends. Nothing is fixed; values are computed. |
| [[1.4.10/1]](../spec/01-program-structure.md#term.phase.run-time.startup) | 0008 | **startup** | `term.phase.run-time.startup` | The first part of run time, in which eager static initializers execute. |

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[1.4.3/2]](../spec/01-program-structure.md#rule.phase.diagnosed-at-compile-time) | 0008 | `rule.phase.diagnosed-at-compile-time` | implementation | **SHALL** | — | The implementation SHALL issue the diagnostic for a violated rule at compile time, unless the rule names another phase. |
| [[1.4.4/2]](../spec/01-program-structure.md#rule.phase.design-time-fact-not-recomputed) | 0008 | `rule.phase.design-time-fact-not-recomputed` | implementation | **SHALL NOT** | — | At build time the implementation SHALL NOT work out again a fact fixed at design time. |

## 1.5 Positions (`sec.structure.positions`)

### Vocabulary

| Anchor | Set | Term | Key | Definition |
|---|---:|---|---|---|
| [[1.5.1/1]](../spec/01-program-structure.md#term.position) | 0012 | **position** | `term.position` | Where in a source file a construct is written, by the syntax that surrounds it. |
| [[1.5.2/1]](../spec/01-program-structure.md#term.position.module-level) | 0012 | **module level** | `term.position.module-level` | Directly inside a module, outside every declaration body. |
| [[1.5.3/1]](../spec/01-program-structure.md#term.position.signature) | 0012 | **signature** | `term.position.signature` | Inside `signature ... end`, or on a `val` declaration that has no body. |
| [[1.5.4/1]](../spec/01-program-structure.md#term.position.type-declaration) | 0012 | **type declaration** | `term.position.type-declaration` | The clauses that follow the fields or cases of a record or union declaration. |
| [[1.5.5/1]](../spec/01-program-structure.md#term.position.preamble) | 0012 | **preamble** | `term.position.preamble` | The leading clauses of a body, before its first executable expression. |
| [[1.5.6/1]](../spec/01-program-structure.md#term.position.preamble.function) | 0012 | **function preamble** | `term.position.preamble.function` | The preamble of the body of a `let`-bound function. |
| [[1.5.7/1]](../spec/01-program-structure.md#term.position.preamble.loop) | 0012 | **loop preamble** | `term.position.preamble.loop` | The preamble of a loop body: the clauses immediately after `do`. |
| [[1.5.8/1]](../spec/01-program-structure.md#term.position.expression) | 0012 | **expression position** | `term.position.expression` | Anywhere an expression can be written inside a body, after the preamble. |
| [[1.5.9/1]](../spec/01-program-structure.md#term.position.pattern) | 0012 | **pattern position** | `term.position.pattern` | Anywhere a pattern can be written. |
| [[1.5.10/1]](../spec/01-program-structure.md#term.position.type) | 0012 | **type position** | `term.position.type` | Anywhere a type can be written. |

## 1.6 Interactive development and Proof View (`sec.program-structure.interactive`)

### Vocabulary

| Anchor | Set | Term | Key | Definition |
|---|---:|---|---|---|
| [[1.6.1/1]](../spec/01-program-structure.md#term.interactive-session) | 0209 | **interactive session** | `term.interactive-session` | A live `clefx` or editor session that accepts incremental Clef source and `.clefx` submissions, tracks `checkGeneration` revisions, and executes admitted code natively via LLVM JIT without a separate interpreter. |
| [[1.6.2/1]](../spec/01-program-structure.md#term.proof-view-snapshot) | 0209 | **proof-view snapshot** | `term.proof-view-snapshot` | An immutable, `checkGeneration`-stamped publication of resolved types, ranges, permissions, diagnostics, and six-state CCS/Baker proof verdicts exposed by a proof-aware editor server. |

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[1.6.1/2]](../spec/01-program-structure.md#rule.interactive.one-native-pipeline) | 0209 | `rule.interactive.one-native-pipeline` | implementation | **SHALL** | — | The implementation SHALL compile and execute interactive session submissions and `.clefx` scripts through the same CCS, Baker, Alex, and native JIT lowering contracts as ahead-of-time compilation, displaying values from compiler-known layout information without runtime reflection or re-evaluating user expressions. |
| [[1.6.2/2]](../spec/01-program-structure.md#rule.proof-view.immutable-and-stale-rejected) | 0209 | `rule.proof-view.immutable-and-stale-rejected` | implementation | **SHALL** | — | On every source, manifest, platform, or dependency edit, the implementation SHALL atomically increment `checkGeneration`, invalidate prior caches, publish only immutable frozen proof-view snapshots, and reject any request carrying a superseded `checkGeneration` with LSP `ContentModified` (`-32801`). |
| [[1.6.2/3]](../spec/01-program-structure.md#rule.proof-view.single-authority-six-states) | 0209 | `rule.proof-view.single-authority-six-states` | implementation | **SHALL NOT** | — | An editor server or proof-view snapshot adapter SHALL NOT invoke an independent SMT solver or promote `refuted`, `vacuous`, `pending`, `unknown`, or `not-dispatched` verdicts from CCS/Baker's staged discharge to `proved`. |
| [[1.6.3/1]](../spec/01-program-structure.md#rule.proof-view.vacuous-refused) | 0209 | `rule.proof-view.vacuous-refused` | program | **SHALL NOT** | [`CLEF1002`](../spec/diagnostics-catalog.md#CLEF1002) | A program SHALL NOT rely on a vacuous obligation discharge (`VacuousPremises`, `ValidWithoutPremises`, or `IgnoresParticipants`) to satisfy a required contract or proof commitment. |
| [[1.6.1/3]](../spec/01-program-structure.md#rule.interactive.utf16-and-ccs0039) | 0209 | `rule.interactive.utf16-and-ccs0039` | implementation | **SHALL** | — | An editor service for an interactive session SHALL encode all LSP character offsets in UTF-16 code units and anchor qualified access to a missing member of an in-scope module (`Mod.missing`) as a single `CCS0039` diagnostic on the missing member. |

### Diagnostics Index

| Code | Set | Key | Raised By | Meaning |
|---|---:|---|---|---|
| **[`CLEF1001`](../spec/diagnostics-catalog.md#CLEF1001)** | 0209 | `diag.CCS0039` | `rule.runtime.internal-carrier-confinement` | A qualified name references a member that does not exist in an in-scope module (anchored on the missing member without cascading onto the module identifier). |
| **[`CLEF1002`](../spec/diagnostics-catalog.md#CLEF1002)** | 0209 | `diag.proof-view.vacuous` | `rule.proof-view.vacuous-refused` | A proof obligation discharged vacuously due to unsatisfiable premises, validity independent of premises, or ignoring declared participants. |
