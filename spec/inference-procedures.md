---
title: "Inference Procedures"
weight: 610
category: Compiler
status: normative
---

## Overview

Clef extends Hindley–Milner type inference with constraint propagation,
statically resolved type parameters (SRTP), [member constraints](types-and-type-constraints.md#member-constraints)
and resolution of candidates where a construct permits overloading.
[Method declarations](type-definitions.md#no-implicit-member-conversions-or-overloading)
on a single type have distinct names.

## Sub-Chapters

### [Name Resolution](inference-name-resolution.md)

The name environment maps module paths, identifiers, type variables and
field labels to their declarations in expression, pattern and type contexts.

### [Application Resolution](inference-application-resolution.md)

Unqualified, item-qualified and expression-qualified lookup resolve
dot projections and function or method applications.

### [Constraint Solving and Definition Checking](inference-constraint-solving.md)

The constraint solver processes equations, dimensions, measures and member
constraints. Checking elaborates functions, values, members and recursive
groups and generalizes eligible variables.

### [Supplementary Procedures](inference-supplementary.md)

Supplementary procedures determine byref safety, promotion of escaping
mutable locals and the arity of functions and members.
