---
title: "Clause 2: Conformance"
weight: 20
category: Process
status: normative
description: "What the requirements of this specification bind, and what it means to meet them."
aliases:
  - /spec/draft/conformance/
  - /spec/draft/behavior-classification/
---

<a id="ch.conformance"></a>
# Clause 2: Conformance

> Live specification rendered from `spine/` (39 entries, latest Set 0005) · [Compiler Contract Matrix](https://forge.spkez.dev/FidelityFramework/clef-lang-spec/src/branch/main/matrix/02-conformance.md) · [Diagnostics Catalog](diagnostics-catalog.md)

What the requirements of this specification bind, and what it means to meet them.

**Contents**

- [2.1 What a rule binds](#sec.conformance.parties) — The parties a rule can bind.
- [2.2 Profiles](#sec.conformance.profiles) — Bodies of rules that bind an implementation only when it claims them.
- [2.3 Diagnostics](#sec.conformance.diagnostics) — What the implementation reports, and how serious it is.
- [2.4 Classes of behavior](#sec.conformance.behavior) — How far this specification fixes what a program does.

<a id="sec.conformance.parties"></a>
## 2.1 What a rule binds

The parties a rule can bind.

<a id="term.party"></a>
### 2.1.1 party

**[2.1.1/1]** What a rule binds: the thing that satisfies the rule or violates it.

<a id="rule.party.violation-is-diagnosed"></a>
**[2.1.1/2]** Where a [program](#term.party.program), a [project](#term.party.project) or a [platform description](#term.party.platform-description) violates a rule that binds it, the implementation SHALL issue at least one diagnostic, unless that rule is marked as one that is not diagnosed. *(Set 0002)*

<a id="term.party.implementation"></a>
### 2.1.2 implementation

**[2.1.2/1]** A compiler, with the tools supplied with it, that reads the files of a project and produces an artifact. *(kind of [party](#term.party))*

<a id="term.party.program"></a>
### 2.1.3 program

**[2.1.3/1]** The Clef source text of a project: what its [source files](01-program-structure.md#term.file-kind.source) say, taken together. *(kind of [party](#term.party))*

<a id="term.party.project"></a>
### 2.1.4 project

**[2.1.4/1]** What a [project file](01-program-structure.md#term.file-kind.metadata.project) declares. *(kind of [party](#term.party))*

<a id="term.party.platform-description"></a>
### 2.1.5 platform description

**[2.1.5/1]** A description of one target: its widths, its representations, and how an executable for it is entered. A project selects one. *(kind of [party](#term.party))*

<a id="term.party.specification"></a>
### 2.1.6 specification

**[2.1.6/1]** This document, and the process that changes and releases it. *(kind of [party](#term.party))*

<a id="sec.conformance.profiles"></a>
## 2.2 Profiles

Bodies of rules that bind an implementation only when it claims them.

<a id="term.core"></a>
### 2.2.1 core

**[2.2.1/1]** Every rule that belongs to no [profile](#term.profile).

<a id="rule.profile.core-binds-all"></a>
**[2.2.1/2]** An implementation SHALL meet every rule of the [core](#term.core). *(Set 0003)*

<a id="term.profile"></a>
### 2.2.2 profile

**[2.2.2/1]** A named body of rules that binds an [implementation](#term.party.implementation) when, and only when, the implementation claims it.

<a id="rule.profile.claimed-binds"></a>
**[2.2.2/2]** An implementation SHALL meet every rule of each [profile](#term.profile) it claims. *(Set 0003)*

<a id="rule.profile.unclaimed-does-not-bind"></a>
**[2.2.2/3]** A rule of a [profile](#term.profile) SHALL NOT bind an implementation that does not claim that profile. *(Set 0003)*

<a id="term.profile.freestanding-substrate"></a>
### 2.2.3 Freestanding Substrate

**[2.2.3/1]** The rules for a target that itself provides what an operating system would otherwise supply: persistent storage, the regions that back it, scheduling and memory management. *(kind of [profile](#term.profile))*

<a id="term.profile.javascript-substrate"></a>
### 2.2.4 JavaScript Substrate

**[2.2.4/1]** The rules for an implementation that compiles for a JavaScript host. *(kind of [profile](#term.profile))*

<a id="sec.conformance.diagnostics"></a>
## 2.3 Diagnostics

What the implementation reports, and how serious it is.

<a id="term.diagnostic"></a>
### 2.3.1 diagnostic

**[2.3.1/1]** A message from the [implementation](#term.party.implementation) about one place in a [program](#term.party.program), a [project](#term.party.project) or a [platform description](#term.party.platform-description).

<a id="term.severity"></a>
### 2.3.2 severity

**[2.3.2/1]** How serious a [diagnostic](#term.diagnostic) is, by what it means for the artifact.

<a id="term.severity.error"></a>
### 2.3.3 error

**[2.3.3/1]** A requirement or prohibition is violated. What was given to the implementation is not accepted. *(kind of [severity](#term.severity))*

<a id="rule.severity.requirement-is-error"></a>
**[2.3.3/2]** The [diagnostic](#term.diagnostic) for a violated requirement or prohibition SHALL be an [error](#term.severity.error). *(Set 0004)*

<a id="rule.severity.error-is-not-accepted"></a>
**[2.3.3/3]** The implementation SHALL NOT produce an artifact from a compilation in which it issued an [error](#term.severity.error). *(Set 0004)*

<a id="term.severity.warning"></a>
### 2.3.4 warning

**[2.3.4/1]** A recommendation is not followed. What was given is still accepted. *(kind of [severity](#term.severity))*

<a id="rule.severity.recommendation-is-warning"></a>
**[2.3.4/2]** The [diagnostic](#term.diagnostic) for a recommendation that is not followed SHALL be a [warning](#term.severity.warning). *(Set 0004)*

<a id="term.severity.info"></a>
### 2.3.5 info

**[2.3.5/1]** Something the implementation worked out that the reader may want to know. Nothing is violated. *(kind of [severity](#term.severity))*

<a id="sec.conformance.behavior"></a>
## 2.4 Classes of behavior

How far this specification fixes what a program does.

<a id="term.behavior"></a>
### 2.4.1 behavior class

**[2.4.1/1]** How much freedom an [implementation](#term.party.implementation) has in the outcome of something a [program](#term.party.program) does.

<a id="term.behavior.defined"></a>
### 2.4.2 defined

**[2.4.2/1]** This specification fixes a single outcome. *(kind of [behavior class](#term.behavior))*

<a id="term.behavior.open"></a>
### 2.4.3 open

**[2.4.3/1]** This specification does not fix a single outcome. *(kind of [behavior class](#term.behavior))*

<a id="rule.behavior.open-is-classified"></a>
**[2.4.3/2]** Where this specification leaves a behavior [open](#term.behavior.open), it SHALL say there which of the three open classes the behavior has. *(Set 0005)*

<a id="term.behavior.open.implementation-defined"></a>
### 2.4.4 implementation-defined

**[2.4.4/1]** The outcome can differ between implementations or targets, and each [implementation](#term.party.implementation) documents its choice. A program can rely on it, and is then portable only to implementations that document the same choice. *(kind of [open](#term.behavior.open))*

<a id="rule.behavior.implementation-defined.documented"></a>
**[2.4.4/2]** The implementation SHALL document its choice for each [implementation-defined](#term.behavior.open.implementation-defined) behavior. *(Set 0005)*

<a id="term.behavior.open.unspecified"></a>
### 2.4.5 unspecified

**[2.4.5/1]** The outcome is one of a stated set, and which one is not fixed and not documented. A program cannot rely on it. *(kind of [open](#term.behavior.open))*

<a id="rule.behavior.unspecified.no-wrong-result"></a>
**[2.4.5/2]** The implementation SHALL NOT produce a wrong result where a [diagnostic](#term.diagnostic) is required, on the ground that the behavior is [unspecified](#term.behavior.open.unspecified). *(Set 0005)*

<a id="rule.behavior.unspecified.not-relied-on"></a>
> **[2.4.5/3]** *(no diagnostic)* A [program](#term.party.program) SHALL NOT rely on an [unspecified](#term.behavior.open.unspecified) behavior. *(Set 0005)*

<a id="term.behavior.open.undefined"></a>
### 2.4.6 undefined

**[2.4.6/1]** This specification places no requirement on the outcome. A program that reaches it has no defined meaning. *(kind of [open](#term.behavior.open))*

<a id="rule.behavior.undefined.named"></a>
**[2.4.6/2]** This specification SHALL name each [undefined](#term.behavior.open.undefined) behavior at the point where it arises. *(Set 0005)*

<a id="rule.behavior.undefined.diagnosed"></a>
**[2.4.6/3]** The implementation SHALL diagnose a condition, within the meaning this specification gives a program, that would otherwise lead to [undefined](#term.behavior.open.undefined) behavior. *(Set 0005)*

<a id="ch.conformance-references"></a>
## 2.5 References (Informative)

- Haynes, H. (2026). [*Decidable By Construction*](https://arxiv.org/abs/2603.25414), §§5–6 — automatic obligation dispatch and conditional composition of evidence across reasoning modes and lowering.
