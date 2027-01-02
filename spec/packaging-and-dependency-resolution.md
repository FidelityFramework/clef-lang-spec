---
title: "Packaging, Workspaces, and Dependency Resolution"
weight: 685
category: Compiler
status: normative
---

This chapter specifies source-based project manifests (`.fidproj`), multi-package
workspaces (`clef.workspace.toml`), deterministic lockfiles (`clef.lock`), local
prelude (`Clef.Core`) and package-cache pathing, `CPAK1` source archive admission,
and foreign-binding provenance for conforming Clef toolchains.

## 1. Scope and Responsibility Boundary

Clef libraries are distributed as source packages and compiled holistically for
each target profile. Packaging and dependency resolution are strictly separated
from language semantics, proof checking, and code generation:

1. **Manifest and local-store contract (normative in this chapter):** Defines
   the `.fidproj` manifest schema, `clef.workspace.toml` workspace inheritance,
   `Clef.Core` discovery, local package cache layout, deterministic compilation
   ordering, `clef.lock` verification, `CPAK1` archive grammar, and fail-closed
   `clef.dossier.v1` admission checks.
2. **Registry transport and hosting (external service):** A ClefPak registry
   (such as `clefpak.dev`) serves immutable `CPAK1` archives, `clef.dossier.v1`
   receipts, `clef.doc.v1` documentation, and catalogue metadata over HTTPS.
   Local `path`, `workspace = true`, `git`, and warm offline cache resolution
   SHALL function independently of any live public registry.
3. **Compiler authority preservation:** CCS, Baker, ProofKernel, and Alex remain
   the sole authorities for typing, elaboration, proof obligations, and lowering.
   Package metadata, feature flags, or registry records SHALL NOT waive proof
   obligations, introduce new axioms ([Conformance §4](conformance.md)), or
   inject arbitrary MLIR transformation pipelines
   ([Backend Lowering Architecture](backend-lowering-architecture.md)).

## 2. Project Manifest (`.fidproj`)

Every Clef project or source library SHALL declare a UTF-8 TOML manifest file
ending in `.fidproj` (`rule.packaging.manifest-schema@0242`). Malformed TOML or
invalid manifest structure SHALL be rejected with `CLEF1005` (transitional
compiler code `CCS8601`).

### 2.1 Required and Standard Sections

```toml
[package]
name = "Data"
version = "0.7.0"

[compilation]
target = "library"          # "library" | "executable"

[platform]
word_size = 64              # 32 | 64

[dependencies]
PHG = { workspace = true }
Math = { path = "../Math/src/Math.fidproj" }
BAREWire = { git = "https://forge.brdpt.dev/FidelityFramework/BAREWire.git", rev = "a7c4ba8" }
Time = { version = "^0.7.0" }

[build]
output_kind = "library"     # "library" | "executable"
sources = [
    "SpanScanner.clef",
    "Json.clef",
    "Toml.clef"
]
```

Normative field rules:

- **`[package].name`:** Non-empty ASCII package identifier matching
  `[A-Za-z0-9][A-Za-z0-9._-]*`. Defaults to the manifest filename stem when
  omitted only for standalone single-project invocations; published packages
  SHALL declare `[package].name` and a valid SemVer 2.0 `[package].version`
  explicitly.
- **`[build].output_kind` and `[compilation].target`:** Selects `"library"` or
  `"executable"`. When both appear, `[build].output_kind` takes precedence;
  conflicting values SHOULD be diagnosed during validation.
- **`[platform].word_size`:** Target pointer/register word width (`32` or `64`),
  governing `NTUWidth.Resolved` checks ([Platform Bindings](platform-bindings.md),
  [BAREWire Representation](barewire-representation.md)).
- **`[build].sources`:** Ordered list of relative POSIX paths to `.clef` source
  files rooted at the directory containing the `.fidproj` manifest. CCS SHALL
  preserve declared file order strictly ([Program Structure](program-structure.md)).
  Duplicate paths within the same `[build].sources` list SHALL be deduplicated
  while retaining first occurrence order.

### 2.2 Dependency Specifiers (`[dependencies]`)

Each key in `[dependencies]` identifies a required source package and SHALL use
exactly one of four canonical specifier forms:

| Form | Syntax | Resolution Source |
| :--- | :--- | :--- |
| **Path** | `Name = { path = "<rel-or-abs>" }` or `Name = "<rel>"` | Local `.fidproj` file (or directory containing a single `.fidproj`), resolved relative to the declaring `.fidproj` directory. |
| **Workspace** | `Name = { workspace = true }` | Inherited verbatim from `[workspace.dependencies]` in the nearest enclosing `clef.workspace.toml` (`rule.packaging.workspace-inheritance@0242`). |
| **Git** | `Name = { git = "<url>", rev = "<sha>" }` (or `tag = "<tag>"`) | Cloned into the local package cache and checked out at an exact verified commit (`HEAD` equals resolved `rev`). |
| **Registry** | `Name = { version = "<semver-req>" }` (optional `registry = "<url>"`) | Resolved against the configured ClefPak registry (or warm offline cache), verified via `CPAK1` + SHA-256 + `clef.dossier.v1`. |

An empty `git` URL, missing `workspace = true` backing entry, or malformed table
SHALL fail compilation with `CLEF1005` (`CCS8601`). An implementation SHALL NOT
silently guess sibling directory paths (such as probing `../../<Name>`) when a
declared dependency is missing or unreachable.

### 2.3 Target-Conditional Dependencies and Profile Binding

Multi-target libraries (such as `Platform`, `Storage`, `Transport`, and `UI`)
separate portable core modules from OS, MCU, browser, or accelerator adapters
without scattering `#if` preprocessor branches through core logic:

- A manifest MAY declare target-scoped dependency tables using
  `[target.'<profile-or-cfg>'.dependencies]` (for example, `word_size = 32`,
  `wasm32`, `linux-x86_64`, or named platform profiles matching
  `Platform/Profiles/`).
- Active target-conditional dependencies SHALL be evaluated once during manifest
  loading before DAG construction, using the resolved target profile and
  `[platform].word_size`.
- Inactive target dependency branches SHALL NOT be parsed, fetched, or included
  in the compiled source closure.
- Target-conditional selection binds source packages and profile manifests only;
  it SHALL NOT alter language typing rules or bypass ProofKernel discharge.

## 3. Workspaces (`clef.workspace.toml`)

A multi-package repository or monorepo tree MAY place a `clef.workspace.toml`
manifest at its root:

```toml
[workspace]
members = [
    "packages/ClefPak.Core/ClefPak.Core.fidproj",
]
test_members = [
    "packages/ClefPak.Core/tests/ClefPak.Core.Tests.fidproj",
]

[workspace.dependencies]
Data = { path = "../Data/clef/Data.fidproj" }
PHG = { version = "^0.7.0" }
```

Normative workspace rules (`rule.packaging.workspace-inheritance@0242`):

1. **Enclosing workspace discovery:** Starting from the directory containing a
   member `.fidproj`, the toolchain SHALL walk parent directories upward until
   it finds `clef.workspace.toml` or reaches the filesystem root.
2. **Inheritance resolution:** When a member declares `Name = { workspace = true }`,
   the entry in `[workspace.dependencies]` SHALL be resolved relative to the
   directory containing `clef.workspace.toml`. Missing enclosing workspace,
   missing `[workspace.dependencies]`, or missing key SHALL fail closed with
   `CLEF1005` (`CCS8601`).
3. **Lockfile scope:** When a project belongs to an enclosing workspace, the
   workspace root directory owns the shared `clef.lock`. Standalone projects
   outside any workspace own `clef.lock` beside their `.fidproj`.

## 4. `Clef.Core` Discovery and Local Package Store Layout

To guarantee identical behavior across Linux, macOS, and Windows installations
(system-wide FHS installs such as `/usr/local/bin/clef`, user-local installs
under `~/.local/bin/clef`, and Windows installs), every conforming toolchain
SHALL implement deterministic prelude and cache discovery.

### 4.1 `Clef.Core` Prelude Discovery (`rule.packaging.clef-core-discovery@0242`)

A directory qualifies as a valid `Clef.Core` root if and only if it contains
`Clef.Core.fidproj`. The toolchain SHALL resolve the executable's real path
using the host OS mechanism (`/proc/self/exe` on Linux via `readlink`,
`GetModuleFileName` on Windows, `_NSGetExecutablePath` on macOS) rather than
trusting a bare `PATH`-invoked `argv[0]`.

The toolchain SHALL probe candidate directories in strict priority order and
select the first valid match:

1. **`CLEF_CORE_DIR` environment variable** (when non-empty and valid).
2. **`<prefix>/share/clef/core`**, where `<prefix>` is the parent directory of
   the resolved executable's directory (for example, `/usr/local/share/clef/core`
   for `/usr/local/bin/clef`, or `$HOME/.local/share/clef/core` for
   `$HOME/.local/bin/clef`).
3. **`<prefix>/core`** and **`<exeDir>/core`** (portable single-folder layouts).
4. **User-local default:** `$HOME/.local/share/clef/core` on POSIX hosts, or
   `%LOCALAPPDATA%\Clef\core` on Windows.
5. **Development source-tree checkout:** `<prefix>/../clef/src/Clef.Core` or
   `./clef/src/Clef.Core`.

If no candidate contains `Clef.Core.fidproj`, compilation SHALL fail closed with
an explicit diagnostic listing the unresolved prelude requirement.

### 4.2 Local Package Cache Layout (`rule.packaging.local-cache-isolation@0242`)

Source acquisition caching is strictly separate from compiled build and proof
caches (`.clef/cache/v1/`). The local source-package cache root SHALL resolve
in priority order:

1. **`CLEF_PACKAGE_CACHE` environment variable** (when non-empty).
2. **Host default:**
   - POSIX (Linux/macOS): `$HOME/.clef/packages`
   - Windows: `%LOCALAPPDATA%\Clef\packages`

Within `<cache-root>`, acquired dependencies SHALL be partitioned by provider:

```text
<cache-root>/
├── git/
│   └── <sanitized-name>-<sha256-prefix>/    # verified commit checkout
└── registry/
    ├── <name>-<version>/                    # verified extracted CPAK1 tree
    └── <name>-<req-hash12>.pin              # offline resolution marker
```

Once a git commit or registry version is verified and cached under
`<cache-root>`, subsequent builds SHALL resolve it completely offline without
network access. Clearing the build artifact cache (`.clef/cache/v1/`) SHALL NOT
delete acquired source packages, and clearing `<cache-root>` SHALL NOT bypass
lockfile checks.

## 5. Dependency Graph Resolution and Compilation Order

Given a root `.fidproj`, the toolchain SHALL construct the complete transitive
dependency graph before type-checking:

1. **Acyclicity (`rule.packaging.acyclic-dag@0242`):** The directed graph of
   `.fidproj` manifests SHALL be acyclic. Any cycle SHALL fail closed with
   `CLEF1004` (`CCS8600`).
2. **Deterministic compilation order:** Packages SHALL be ordered in
   depth-first post-order (every dependency compiled before every package that
   depends on it), preserving `[dependencies]` declaration order at each node
   and `[build].sources` order within each package. `Clef.Core` sources precede
   all user and library packages.
3. **Canonical deduplication:** Each resolved package manifest is identified by
   its canonical normalized path (and for registry/git dependencies, its exact
   package name, version, and commit/archive SHA-256). Diamond dependencies
   resolving to the same canonical package SHALL be compiled once. Conflicting
   incompatible versions of the same package name in one closure SHALL be
   rejected rather than silently shadowed.
4. **Source visibility:** Every transitive `.fidproj` in the closure contributes
   its compiled modules to the initial name-resolution environment
   ([Program Structure](program-structure.md)). Library admission checks operate
   over the library's full exported surface independently of downstream
   application reachability pruning.

## 6. Deterministic Package Hashing and `clef.lock`

### 6.1 Canonical Package Tree Hash (`clef-pkg-v1`)

To bind local, git, and registry packages under one uniform integrity identity,
every resolved package tree has a deterministic FIPS 180-4 SHA-256 digest
computed over the exact byte sequence:

```text
clef-pkg-v1\n
fidproj:<manifest-basename>\n
<exact raw bytes of .fidproj>\n
src:<rel-path-1>:<byte-len-1>\n
<exact raw bytes of source 1>\n
...
```

where `rel-path-1 .. rel-path-k` are the normalized deduplicated paths from
`[build].sources` sorted in ascending ASCII lexicographical order. Any I/O or
manifest parse failure during hashing SHALL fail closed.

### 6.2 Lockfile Format (`clef.lock`, `version = 1`)

```toml
version = 1

[[package]]
name = "Data"
version = "0.7.0"
source = "path:../Data/clef/Data.fidproj"
rev = ""
sha256 = "<64-char-lowercase-hex>"
```

Source URI tags follow three canonical forms:

- `path:<relative-path-from-lock-dir>` for local path dependencies,
- `git:<url>#<full-commit-sha>` (with `rev = "<full-commit-sha>"`) for git
  dependencies,
- `registry:<base-url>#<name>@<semver>` (with `rev = "<semver>"`) for registry
  dependencies.

### 6.3 Fail-Closed Lock Verification (`rule.packaging.lockfile-verification@0242`)

Under `--locked` or `clef restore --frozen`, the toolchain SHALL recompute the
live dependency closure and verify exact equality against `clef.lock`. Any of
the following mismatches SHALL fail compilation with `CLEF1006` (`CCS8602`):

- Missing, unreadable, or syntactically invalid `clef.lock`,
- Unsupported `version` (anything other than `1`),
- Missing or extra `[[package]]` entries (count or name mismatch),
- Any difference in `sha256`, `rev`, or `source` for any package in the closure.

A moved git branch, edited local path dependency, or modified cached package
SHALL NOT retain a stale lock identity under `--locked`.

### 6.4 Interactive Scripts (`.clefx`) and Lockfile Binding

Native scripts executed via `clefx` ([Interactive Development](interactive-development.md))
SHALL consume the exact same resolution, hashing, and lockfile contracts as
`.fidproj` projects (`rule.packaging.script-resolution@0242`), avoiding any
separate script-only dependency or lock format:

1. **Workspace and lockfile binding:** When running a `.clefx` script, `clefx`
   SHALL accept an explicit lockfile via `#r "lock: <rel-or-abs-clef.lock>"` or
   CLI `--lockfile <path>`. When no explicit lockfile directive is present,
   `clefx` SHALL walk parent directories upward from the script directory to
   discover an enclosing `clef.workspace.toml` and companion `clef.lock`.
2. **Canonical script directives:**
   - `#r "lock: <path>"`: Binds the session to a `clef.lock` (`version = 1`)
     file and verifies every referenced package against its locked `clef-pkg-v1`
     SHA-256 (`CLEF1006` / `CCS8602` on drift).
   - `#r "workspace: <PkgName>"`: Resolves `<PkgName>` from the bound
     `clef.lock` or enclosing `clef.workspace.toml` `[workspace.dependencies]`.
   - `#r "path: <rel-or-abs>"`: Resolves a local `.fidproj` (or directory
     containing a single `.fidproj`) relative to the script directory.
   - `#r "git: <url>, rev: <sha>"`: Resolves via the verified git cache (§4.2).
   - `#r "clefpak: <PkgName>, <semver-req>"` (optional `registry: <url>`):
     Resolves via the local registry cache and §7.2 `CPAK1` + `clef.dossier.v1`
     admission gate.
   - `#load "<rel-or-abs>"`: Loads another `.clef` or `.clefx` file in
     declaration order.
3. **Assembly directives rejected:** Managed assembly references (such as
   `#r "nuget: ..."` or `.dll` paths) SHALL be rejected with `CLEF1005`
   (`CCS8601`).
4. **Offline and workspace-first scripts:** Generating a workspace `clef.lock`
   (`version = 1`) via `clef restore` or workspace tooling makes every local,
   workspace, and cached package immediately usable from `.clefx` scripts via
   `#r "lock: ..."` and `#r "workspace: ..."` with zero registry network calls.

## 7. `CPAK1` Source Archive and ProofKernel Admission Gate

### 7.1 `CPAK1` Canonical Wire Format

Registry packages are transmitted as deterministic `CPAK1` source archives:

```text
CPAK1\n
PKG:<name>|<version>|<fileCount>\n
FILE:<relPath>|<byteLen>\n
<exact byteLen bytes>\n
...
END_CPAK1\n
```

Path validation rules (`rule.packaging.cpak1-admission@0242`):

- Every `<relPath>` SHALL be a non-empty relative POSIX path of at most `240`
  bytes.
- Every `<relPath>` SHALL be rejected if it begins with `/`, `\`, or `.`, or
  contains `..`, `\`, `:`, `|`, NUL (`0x00`), CR (`0x0D`), or LF (`0x0A`).
- The decoded file count SHALL match `<fileCount>` exactly, every entry SHALL
  terminate with `\n`, and the archive SHALL end at `END_CPAK1\n` with zero
  trailing garbage.

### 7.2 Mandatory Admission Gate

Before publishing to a ClefPak registry or extracting an acquired archive into
`<cache-root>/registry/`, the toolchain SHALL execute all four checks fail-closed
(`CLEF1008` / `CCS8604`):

1. **Identity & SemVer 2.0:** Package name and version are syntactically valid.
2. **Archive integrity:** Full `CPAK1` structural and path-safety validation.
3. **Content address:** Computed FIPS 180-4 SHA-256 of the raw `CPAK1` bytes
   matches the expected digest advertised by the index or lockfile.
4. **ProofKernel dossier verification (`clef.dossier.v1`):** The accompanying
   Composer-generated dossier JSON parses cleanly, declares
   `"schema": "clef.dossier.v1"`, declares `"admissionVerdict"` equal to
   `"admitted"` or `"admitted_with_assumptions"` (never `"rejected"`), and
   reports `"obligations.violated" = 0` and `"contracts.refuted" = 0`.

A SHA-256 digest binds content bytes only; publisher authentication and release
authorization are enforced separately by the registry management plane.

### 7.3 ClefPak Registry HTTP Contract (v1)

A conforming ClefPak registry service exposes the following read and publish
routes (default base URL overridable via `CLEF_REGISTRY_URL` or per-dependency
`registry = "..."`):

| Method | Route | Payload / Purpose |
| :--- | :--- | :--- |
| `GET` | `/health` | Service health and protocol identity (`"protocol": "cpak1"`). |
| `GET` | `/api/v1/search?q=<term>` | Package discovery query. |
| `GET` | `/api/v1/packages/<name>` | Package index JSON containing `latest`, `verdict`, and `versions[]` (`version`, `sha256`). |
| `GET` | `/api/v1/packages/<name>/<ver>/download` | Immutable `CPAK1` source archive bytes. |
| `GET` | `/api/v1/packages/<name>/<ver>/dossier` | Composer-issued `clef.dossier.v1` JSON receipt. |
| `GET` | `/api/v1/packages/<name>/<ver>/docs.json` | Generated `clef.doc.v1` JSON ([Source Documentation](source-documentation.md)). |
| `GET` | `/api/v1/packages/<name>/<ver>/llms.txt` | Plain-text API summary for documentation and tooling. |
| `PUT` / `POST` | `/api/v1/packages/<name>/<ver>` | Authenticated publication endpoint running the §7.2 admission gate before storing immutable version artifacts. |

Fetch failures, HTTP errors, or unsatisfied SemVer ranges SHALL fail closed
with `CLEF1007` (`CCS8603`).

## 8. Foreign and Interop Package Provenance (Farscape)

Packages wrapping native C libraries via `[<FidelityExtern>]` declarations
([FFI Boundary Semantics](ffi-boundary.md)) or carrying prebuilt native objects
or archives SHALL satisfy additional ABI provenance rules
(`rule.packaging.foreign-abi-provenance@0242`):

1. **Explicit target and ABI declaration:** A foreign package SHALL declare its
   target triple, pointer word size, calling convention, and required native
   library ABI explicitly in manifest metadata rather than inferring
   compatibility from filenames or ambient host headers.
2. **Sysroot and header provenance:** Binding generation (`farscape`, which may
   use `libclang` on a binding-generation host) SHALL record the source header
   set, preprocessor configuration, and target sysroot identity. Normal Clef
   compilation (`clef compile`) consumes the generated Clef source bindings and
   links declared prebuilt libraries via `ld.lld` without requiring `clang` on
   build or consumer hosts.
3. **Cross-distribution safety:** Because Linux distributions differ in header
   multiarch layout and C library versions (for example, Debian/Ubuntu multiarch
   `/usr/include/x86_64-linux-gnu` and glibc `2.39` versus rolling Arch flat
   `/usr/include` and newer glibc), bindings generated against one host sysroot
   SHALL NOT be assumed ABI-identical on another without matching target
   provenance and BAREWire layout verification
   ([BAREWire Representation](barewire-representation.md)).

## 9. Diagnostics

All packaging and resolution diagnostics are fail-closed errors registered in
[Annex A: Diagnostics Catalogue](annex-a-diagnostics.md):

| Spec Code | Transitional Code | Key | Condition |
| :--- | :--- | :--- | :--- |
| `CLEF1004` | `CCS8600` | `diag.packaging.dependency-cycle` | Cyclic `.fidproj` or workspace dependency graph. |
| `CLEF1005` | `CCS8601` | `diag.packaging.manifest-invalid` | Malformed `.fidproj` / `clef.workspace.toml`, missing `[workspace.dependencies]` entry, or empty dependency specifier. |
| `CLEF1006` | `CCS8602` | `diag.packaging.lockfile-mismatch` | Missing, malformed, or drifted `clef.lock` under `--locked` or `--frozen`. |
| `CLEF1007` | `CCS8603` | `diag.packaging.dependency-fetch-failed` | Git clone/checkout failure, registry HTTP/index failure, or unsatisfied SemVer requirement. |
| `CLEF1008` | `CCS8604` | `diag.packaging.admission-failed` | `CPAK1` validation/extraction failure, SHA-256 mismatch, or `clef.dossier.v1` ProofKernel admission rejection. |
