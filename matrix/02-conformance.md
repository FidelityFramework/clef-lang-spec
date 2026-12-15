# Clause 2: Conformance — Contract Matrix

> Live compiler contract matrix rendered from `spine/` (39 entries, latest Set 0005) · [Normative Spec](../spec/02-conformance.md) · [Diagnostics Catalog](../spec/diagnostics-catalog.md)

What the requirements of this specification bind, and what it means to meet them.

## 2.1 What a rule binds (`sec.conformance.parties`)

### Vocabulary

| Anchor | Set | Term | Key | Definition |
|---|---:|---|---|---|
| [[2.1.1/1]](../spec/02-conformance.md#term.party) | 0002 | **party** | `term.party` | What a rule binds: the thing that satisfies the rule or violates it. |
| [[2.1.2/1]](../spec/02-conformance.md#term.party.implementation) | 0002 | **implementation** | `term.party.implementation` | A compiler, with the tools supplied with it, that reads the files of a project and produces an artifact. |
| [[2.1.3/1]](../spec/02-conformance.md#term.party.program) | 0002 | **program** | `term.party.program` | The Clef source text of a project: what its source files say, taken together. |
| [[2.1.4/1]](../spec/02-conformance.md#term.party.project) | 0002 | **project** | `term.party.project` | What a project file declares. |
| [[2.1.5/1]](../spec/02-conformance.md#term.party.platform-description) | 0002 | **platform description** | `term.party.platform-description` | A description of one target: its widths, its representations, and how an executable for it is entered. A project selects one. |
| [[2.1.6/1]](../spec/02-conformance.md#term.party.specification) | 0002 | **specification** | `term.party.specification` | This document, and the process that changes and releases it. |

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[2.1.1/2]](../spec/02-conformance.md#rule.party.violation-is-diagnosed) | 0002 | `rule.party.violation-is-diagnosed` | implementation | **SHALL** | — | Where a program, a project or a platform description violates a rule that binds it, the implementation SHALL issue at least one diagnostic, unless that rule is marked as one that is not diagnosed. |

## 2.2 Profiles (`sec.conformance.profiles`)

### Vocabulary

| Anchor | Set | Term | Key | Definition |
|---|---:|---|---|---|
| [[2.2.1/1]](../spec/02-conformance.md#term.core) | 0003 | **core** | `term.core` | Every rule that belongs to no profile. |
| [[2.2.2/1]](../spec/02-conformance.md#term.profile) | 0003 | **profile** | `term.profile` | A named body of rules that binds an implementation when, and only when, the implementation claims it. |
| [[2.2.3/1]](../spec/02-conformance.md#term.profile.freestanding-substrate) | 0003 | **Freestanding Substrate** | `term.profile.freestanding-substrate` | The rules for a target that itself provides what an operating system would otherwise supply: persistent storage, the regions that back it, scheduling and memory management. |
| [[2.2.4/1]](../spec/02-conformance.md#term.profile.javascript-substrate) | 0003 | **JavaScript Substrate** | `term.profile.javascript-substrate` | The rules for an implementation that compiles for a JavaScript host. |

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[2.2.1/2]](../spec/02-conformance.md#rule.profile.core-binds-all) | 0003 | `rule.profile.core-binds-all` | implementation | **SHALL** | — | An implementation SHALL meet every rule of the core. |
| [[2.2.2/2]](../spec/02-conformance.md#rule.profile.claimed-binds) | 0003 | `rule.profile.claimed-binds` | implementation | **SHALL** | — | An implementation SHALL meet every rule of each profile it claims. |
| [[2.2.2/3]](../spec/02-conformance.md#rule.profile.unclaimed-does-not-bind) | 0003 | `rule.profile.unclaimed-does-not-bind` | specification | **SHALL NOT** | — | A rule of a profile SHALL NOT bind an implementation that does not claim that profile. |

## 2.3 Diagnostics (`sec.conformance.diagnostics`)

### Vocabulary

| Anchor | Set | Term | Key | Definition |
|---|---:|---|---|---|
| [[2.3.1/1]](../spec/02-conformance.md#term.diagnostic) | 0004 | **diagnostic** | `term.diagnostic` | A message from the implementation about one place in a program, a project or a platform description. |
| [[2.3.2/1]](../spec/02-conformance.md#term.severity) | 0004 | **severity** | `term.severity` | How serious a diagnostic is, by what it means for the artifact. |
| [[2.3.3/1]](../spec/02-conformance.md#term.severity.error) | 0004 | **error** | `term.severity.error` | A requirement or prohibition is violated. What was given to the implementation is not accepted. |
| [[2.3.4/1]](../spec/02-conformance.md#term.severity.warning) | 0004 | **warning** | `term.severity.warning` | A recommendation is not followed. What was given is still accepted. |
| [[2.3.5/1]](../spec/02-conformance.md#term.severity.info) | 0004 | **info** | `term.severity.info` | Something the implementation worked out that the reader may want to know. Nothing is violated. |

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[2.3.3/2]](../spec/02-conformance.md#rule.severity.requirement-is-error) | 0004 | `rule.severity.requirement-is-error` | implementation | **SHALL** | — | The diagnostic for a violated requirement or prohibition SHALL be an error. |
| [[2.3.4/2]](../spec/02-conformance.md#rule.severity.recommendation-is-warning) | 0004 | `rule.severity.recommendation-is-warning` | implementation | **SHALL** | — | The diagnostic for a recommendation that is not followed SHALL be a warning. |
| [[2.3.3/3]](../spec/02-conformance.md#rule.severity.error-is-not-accepted) | 0004 | `rule.severity.error-is-not-accepted` | implementation | **SHALL NOT** | — | The implementation SHALL NOT produce an artifact from a compilation in which it issued an error. |

## 2.4 Classes of behavior (`sec.conformance.behavior`)

### Vocabulary

| Anchor | Set | Term | Key | Definition |
|---|---:|---|---|---|
| [[2.4.1/1]](../spec/02-conformance.md#term.behavior) | 0005 | **behavior class** | `term.behavior` | How much freedom an implementation has in the outcome of something a program does. |
| [[2.4.2/1]](../spec/02-conformance.md#term.behavior.defined) | 0005 | **defined** | `term.behavior.defined` | This specification fixes a single outcome. |
| [[2.4.3/1]](../spec/02-conformance.md#term.behavior.open) | 0005 | **open** | `term.behavior.open` | This specification does not fix a single outcome. |
| [[2.4.4/1]](../spec/02-conformance.md#term.behavior.open.implementation-defined) | 0005 | **implementation-defined** | `term.behavior.open.implementation-defined` | The outcome can differ between implementations or targets, and each implementation documents its choice. A program can rely on it, and is then portable only to implementations that document the same choice. |
| [[2.4.5/1]](../spec/02-conformance.md#term.behavior.open.unspecified) | 0005 | **unspecified** | `term.behavior.open.unspecified` | The outcome is one of a stated set, and which one is not fixed and not documented. A program cannot rely on it. |
| [[2.4.6/1]](../spec/02-conformance.md#term.behavior.open.undefined) | 0005 | **undefined** | `term.behavior.open.undefined` | This specification places no requirement on the outcome. A program that reaches it has no defined meaning. |

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[2.4.3/2]](../spec/02-conformance.md#rule.behavior.open-is-classified) | 0005 | `rule.behavior.open-is-classified` | specification | **SHALL** | — | Where this specification leaves a behavior open, it SHALL say there which of the three open classes the behavior has. |
| [[2.4.4/2]](../spec/02-conformance.md#rule.behavior.implementation-defined.documented) | 0005 | `rule.behavior.implementation-defined.documented` | implementation | **SHALL** | — | The implementation SHALL document its choice for each implementation-defined behavior. |
| [[2.4.5/2]](../spec/02-conformance.md#rule.behavior.unspecified.no-wrong-result) | 0005 | `rule.behavior.unspecified.no-wrong-result` | implementation | **SHALL NOT** | — | The implementation SHALL NOT produce a wrong result where a diagnostic is required, on the ground that the behavior is unspecified. |
| [[2.4.5/3]](../spec/02-conformance.md#rule.behavior.unspecified.not-relied-on) | 0005 | `rule.behavior.unspecified.not-relied-on` | program | **SHALL NOT** | — | A program SHALL NOT rely on an unspecified behavior. |
| [[2.4.6/2]](../spec/02-conformance.md#rule.behavior.undefined.named) | 0005 | `rule.behavior.undefined.named` | specification | **SHALL** | — | This specification SHALL name each undefined behavior at the point where it arises. |
| [[2.4.6/3]](../spec/02-conformance.md#rule.behavior.undefined.diagnosed) | 0005 | `rule.behavior.undefined.diagnosed` | implementation | **SHALL** | — | The implementation SHALL diagnose a condition, within the meaning this specification gives a program, that would otherwise lead to undefined behavior. |
