---
title: "Scope"
weight: 3
category: Process
status: normative
---

## 1. Scope

This document specifies the Clef programming language and the requirements
for conforming programs and implementations. It covers

- lexical structure, syntax, types, expressions, patterns, modules and units of measure,
- program semantics, including failure, computation models, arithmetic, concurrency and memory ordering,
- representations, including the Program Hypergraph, closures, unions, collections, width inference and memory regions,
- typed expressions, inference procedures, lowering and foreign interfaces, and
- platform bindings, predicates and intrinsic modules.

## 2. Out of scope

The implementation's code organization, build system and engineering
process are outside the scope of this document. Requirements on compiler
structures apply to their specified properties and behavior.

This document defines how selection and capability checks use
[implementation-defined target facts](behavior-classification.md).
Individual target descriptions supply those facts.

The standard library is covered only to the extent required by the
language and the [compatibility requirements](change-process-management.md#6-compatibility-and-the-released-surface).
External tool implementations and registry hosting are outside the scope except
where they affect specified compiler inputs and facilities, including
[interactive development](interactive-development.md) and
[packaging, workspaces, and dependency resolution](packaging-and-dependency-resolution.md).

## 3. Relationship to the implementation

[Conformance](conformance.md) specifies the obligations of an implementation,
the conditions for a conforming program and the applicable target profiles.

## 4. The role of the design notes

Design notes and examples are informative as defined in
[Conformance §2](conformance.md#2-normative-and-informative-content).
