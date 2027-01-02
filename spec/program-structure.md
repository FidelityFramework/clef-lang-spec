---
title: "Program Structure"
weight: 20
category: Language
status: normative
---

## Compilation Inputs

The Clef Compiler Service (CCS) and Composer shall accept the following project inputs.

- [Implementation files](program-structure-and-execution.md#implementation-files) (`.clef`) conforming to `implementation-file`.
- Library dependencies specified in the project file (`.fidproj`) as defined in
  [Packaging, Workspaces, and Dependency Resolution](packaging-and-dependency-resolution.md).
- [Compiler directives](program-structure-and-execution.md), including `#nowarn`.

Clef scripts use the `.clefx` extension and the `clefx` interactive CLI, as
specified in [Interactive Development](interactive-development.md).

A module signature, if present, shall occur in an inline `signature ... end`
block in the [implementation file](namespace-and-module-signatures.md).
CCS shall reject separate signature files, including `.fsi` files.

[Conditional compilation](lexical-analysis.md#conditional-compilation) defines
the availability of `FIDELITY` and `COMPILED` for each input and target.

NOTE  [Getting Started](/docs/guides/getting-started/) describes project setup.

## Compilation Pipeline

CCS shall decode each file as UTF-8 and apply [lexical analysis](lexical-analysis.md)
and [lexical filtering](lexical-filtering.md) in that order. It shall parse the
resulting token stream according to the grammar of this specification.

CCS shall compile files in project `sources` order and check declarations within
each file from top to bottom. Mutually recursive functions, types and sibling
modules use `let rec ... and ...`, `type ... and ...` and `module ... and ...`,
respectively ([Namespaces and Modules](namespaces-and-modules.md)).

CCS shall resolve library dependencies at compile time from source packages or
precompiled native libraries and add them to the initial
[name resolution environment](inference-name-resolution.md). Native compilation
does not support CLI assemblies, type providers or runtime reflection.

Checking comprises [name resolution, constraint solving and generalization](inference-procedures.md).
On completion of checking, each type-inference variable shall be generalized or
resolved. CCS shall apply the [native type mappings](native-type-mappings.md)
without reference to Base Class Library types. In particular, CCS shall

- resolve `string` to a UTF-8 `memref<?xi8>` view whose dimension is its length,
- resolve `option<'T>` to a non-nullable [option value](option-operations-representation.md) whose storage follows the containing lifetime,
- reject references to `obj` and `System.Object` and operations that box or unbox values,
- resolve statically resolved type parameter (SRTP) constraints against the native
  witness hierarchy and include the resolved witnesses in the typed tree for direct calls.

CCS shall supply the [Program Hypergraph](program-hypergraph.md) (PHG) containing
the elaborated declarations, expressions and types to Composer for native code
generation. The PHG retains symbol information for design-time tools.

In a native ahead-of-time binary, explicit eager static initializers
(`let x = eager expr` and top-level `do`) shall run at startup in project
`sources` order. Ordinary module bindings shall evaluate on first demand with
[call-by-need sharing](program-structure-and-execution.md#module-level-bindings-and-execution-of-static-initializers).
[Native interactive execution](interactive-development.md#execution-model) shall
apply the same semantic and lowering rules before LLVM JIT invocation.
