---
title: "Program Structure"
weight: 20
category: Language
status: normative
---

## Compilation Inputs

Project compilation through the Clef Compiler Service (CCS) and Composer uses
the following inputs:

- **Implementation files**, with extension `.clef`. These conform to grammar element `implementation-file` in [§](program-structure-and-execution.md#implementation-files).
- **Library dependencies** specified in the project file (`.fidproj`) and resolved at compile time from source packages or pre-compiled native libraries.
- **Compiler directives** such as `#nowarn`.

Clef scripts use the `.clefx` extension and the `clefx` interactive CLI, as
specified in [Interactive Development](interactive-development.md).

> **NORMATIVE**: Clef does not recognize separate signature files, including F# `.fsi` files. Module signatures, when present, are declared inline within the implementation file using `signature ... end` blocks (see [§](namespace-and-module-signatures.md)).

The `FIDELITY` compilation symbol is defined for input that CCS has processed.

## Compilation Pipeline

CCS processes source files through the following pipeline:

1. **Decoding**. Each file is decoded into a stream of UTF-8 Unicode characters.
2. **Tokenization**. The character stream is broken into a token stream by the lexical analysis described in [§](lexical-analysis.md#lexical-analysis).
3. **Lexical Filtering**. The token stream is filtered by the offside-rule state machine described in [§](lexical-filtering.md#lexical-filtering). Indentation determines structure.
4. **Parsing**. The augmented token stream is parsed according to the grammar specification in this document.
5. **Project Ordering**. Source files are compiled in strict project `sources` order as declared in `.fidproj`, and declarations within each file are checked top-to-bottom. Mutually recursive functions, types, and sibling modules use `let rec ... and ...`, `type ... and ...`, and `module ... and ...` ([Namespaces and Modules](namespaces-and-modules.md)).

   > **NORMATIVE**: Source files SHALL be compiled in strict project `sources` order and declarations within each file SHALL be checked top-to-bottom.

6. **Importing**. Library dependencies are resolved from source packages or pre-compiled native libraries and added to the initial name resolution environment ([§](inference-name-resolution.md#name-resolution)).

   > **Clef Note**: Clef does not use CLI assemblies. Type providers are not available in native compilation.
7. **Checking**. The ordered source files are type-checked in sequence. Checking involves Name Resolution, Constraint Solving ([§](inference-constraint-solving.md#generalization)), and Generalization, as well as the application of other rules described in this specification. After processing of all source files is complete, all type-inference variables have been either generalized or resolved.
8. **Elaboration**. One result of checking is an elaborated program graph that contains elaborated declarations, expressions, and types. The elaborated graph is the Program Hypergraph (PHG, [§](program-hypergraph.md)) handed to downstream stages of the Composer pipeline for native code generation.

   > **Clef Note**: Clef does not support runtime reflection. Elaborated forms are used for native code generation, not CLI metadata emission.
9. **Execution**. The native AOT pathway produces a binary whose explicit eager static initializers (`let x = eager expr` and top-level `do`) run at startup in project `sources` order, while ordinary module-level bindings evaluate lazily with call-by-need sharing on first demand ([§](program-structure-and-execution.md#module-level-bindings-and-execution-of-static-initializers)). Native interactive execution uses the same semantic and lowering contracts before LLVM JIT invocation ([§](interactive-development.md#execution-model)).
