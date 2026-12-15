# Clause 3: Operation Placement — Contract Matrix

> Live compiler contract matrix rendered from `spine/` (44 entries, latest Set 0033) · [Normative Spec](../spec/03-operation-placement.md) · [Diagnostics Catalog](../spec/diagnostics-catalog.md)

When each check is decided, and what it leaves in the artifact.

## 3.1 Standing of an obligation (`sec.placement.standing`)

### Vocabulary

| Anchor | Set | Term | Key | Definition |
|---|---:|---|---|---|
| [[3.1.1/1]](../spec/03-operation-placement.md#term.obligation) | 0009 | **obligation** | `term.obligation` | A proposition at a program point, together with the premises recorded for that point. |
| [[3.1.2/1]](../spec/03-operation-placement.md#term.premise) | 0033 | **premise** | `term.premise` | A proposition recorded as holding at a program point. An obligation at that point is proved from the premises there. |
| [[3.1.3/1]](../spec/03-operation-placement.md#term.standing) | 0009 | **standing** | `term.standing` | The result that a checking procedure assigns to an obligation. |
| [[3.1.4/1]](../spec/03-operation-placement.md#term.standing.proved) | 0009 | **proved** | `term.standing.proved` | It has been shown that the proposition holds on every execution that satisfies the premises. |
| [[3.1.5/1]](../spec/03-operation-placement.md#term.standing.refuted) | 0009 | **refuted** | `term.standing.refuted` | It has been shown that the proposition fails on every execution that satisfies the premises, and that the premises can be satisfied. |
| [[3.1.6/1]](../spec/03-operation-placement.md#term.standing.falsifiable) | 0009 | **falsifiable** | `term.standing.falsifiable` | An execution that satisfies the premises and fails the proposition has been demonstrated, and the obligation is not refuted. |
| [[3.1.7/1]](../spec/03-operation-placement.md#term.standing.unknown) | 0009 | **unknown** | `term.standing.unknown` | None of the other three has been determined. |
| [[3.1.8/1]](../spec/03-operation-placement.md#term.pending) | 0009 | **pending** | `term.pending` | Said of an obligation whose standing has not yet been taken. Pending is not a standing. |

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[3.1.3/2]](../spec/03-operation-placement.md#rule.standing.exactly-one) | 0009 | `rule.standing.exactly-one` | implementation | **SHALL** | — | The implementation SHALL assign each obligation exactly one standing, taken at the obligation's commitment boundary. |
| [[3.1.7/2]](../spec/03-operation-placement.md#rule.standing.unknown-not-reported-otherwise) | 0009 | `rule.standing.unknown-not-reported-otherwise` | implementation | **SHALL NOT** | — | The implementation SHALL NOT report an obligation as proved, refuted or falsifiable where a resource limit, an unsupported theory or a conservative over-approximation prevented a determination. |
| [[3.1.8/2]](../spec/03-operation-placement.md#rule.standing.pending-during-design) | 0009 | `rule.standing.pending-during-design` | implementation | **MAY** | — | During design time an obligation MAY be pending. |
| [[3.1.2/2]](../spec/03-operation-placement.md#rule.premise.only-what-holds) | 0033 | `rule.premise.only-what-holds` | implementation | **SHALL NOT** | — | The implementation SHALL NOT record at a program point a premise that fails to hold on some execution that reaches that point. |

## 3.2 Disposition (`sec.placement.disposition`)

### Vocabulary

| Anchor | Set | Term | Key | Definition |
|---|---:|---|---|---|
| [[3.2.1/1]](../spec/03-operation-placement.md#term.disposition) | 0010 | **disposition** | `term.disposition` | What the implementation does about an obligation once its standing is taken. |
| [[3.2.2/1]](../spec/03-operation-placement.md#term.disposition.accepted) | 0010 | **accepted** | `term.disposition.accepted` | The obligation does not make the program non-conforming. |
| [[3.2.3/1]](../spec/03-operation-placement.md#term.disposition.rejected) | 0010 | **rejected** | `term.disposition.rejected` | The obligation makes the program non-conforming. |
| [[3.2.4/1]](../spec/03-operation-placement.md#term.guard) | 0010 | **guard** | `term.guard` | An executable check whose behaviour on success and on failure is specified. |
| [[3.2.5/1]](../spec/03-operation-placement.md#term.guard.retained) | 0010 | **retained** | `term.guard.retained` | The guard is present in the artifact. |
| [[3.2.6/1]](../spec/03-operation-placement.md#term.guard.elided) | 0010 | **elided** | `term.guard.elided` | The guard is omitted from the artifact because the obligation it enforces is proved at that site. |

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[3.2.3/2]](../spec/03-operation-placement.md#rule.disposition.rejected-is-diagnosed) | 0010 | `rule.disposition.rejected-is-diagnosed` | implementation | **SHALL** | — | The implementation SHALL issue a diagnostic for each rejected obligation. |
| [[3.2.7/1]](../spec/03-operation-placement.md#rule.guard.retained-not-reported-proved) | 0010 | `rule.guard.retained-not-reported-proved` | implementation | **SHALL NOT** | — | The implementation SHALL NOT report an obligation as proved where its guard is retained. |

## 3.3 Enforcement (`sec.placement.classes`)

### Vocabulary

| Anchor | Set | Term | Key | Definition |
|---|---:|---|---|---|
| [[3.3.1/1]](../spec/03-operation-placement.md#term.enforcement) | 0013 | **enforcement** | `term.enforcement` | How a check or operation is decided: in which phase, and what it can leave in the artifact. |
| [[3.3.2/1]](../spec/03-operation-placement.md#term.enforcement.static) | 0013 | **static** | `term.enforcement.static` | Decided at compile time. It leaves nothing in the artifact. |
| [[3.3.3/1]](../spec/03-operation-placement.md#term.enforcement.static.proof-only) | 0013 | **proof-only** | `term.enforcement.static.proof-only` | A construct that exists only to be proved. It has no run-time form. |
| [[3.3.4/1]](../spec/03-operation-placement.md#term.enforcement.static.required) | 0013 | **required** | `term.enforcement.static.required` | An obligation on executable code that is accepted only when proved. No guard is defined for it. A check whose enforcement is not stated is this, and so is the obligation of every partial operation. |
| [[3.3.5/1]](../spec/03-operation-placement.md#term.enforcement.hybrid) | 0013 | **hybrid** | `term.enforcement.hybrid` | Decided at compile time where it can be, and by a guard at run time otherwise. |
| [[3.3.6/1]](../spec/03-operation-placement.md#term.enforcement.hybrid.backstopped) | 0013 | **backstopped** | `term.enforcement.hybrid.backstopped` | A check for which the program supplies the behaviour on failure: the check expression, `check p then a else b`. It is the only check made at run time for an obligation. |
| [[3.3.7/1]](../spec/03-operation-placement.md#term.enforcement.dynamic) | 0013 | **dynamic** | `term.enforcement.dynamic` | Decided at run time. It carries no obligation and so has no disposition. |
| [[3.3.8/1]](../spec/03-operation-placement.md#term.enforcement.dynamic.operation) | 0013 | **operation** | `term.enforcement.dynamic.operation` | An operation whose outcome is part of the program's meaning. |

## 3.4 Disposition by enforcement and standing (`sec.placement.table`)

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[3.4.1/1]](../spec/03-operation-placement.md#rule.enforcement.static.proved.accepted) | 0013 | `rule.enforcement.static.proved.accepted` | implementation | **SHALL** | — | Where a static obligation is proved, the implementation SHALL accept it. |
| [[3.4.1/2]](../spec/03-operation-placement.md#rule.enforcement.static.refuted.rejected) | 0013 | `rule.enforcement.static.refuted.rejected` | implementation | **SHALL** | — | Where a static obligation is refuted, the implementation SHALL reject it. |
| [[3.4.1/3]](../spec/03-operation-placement.md#rule.enforcement.static.falsifiable.rejected) | 0013 | `rule.enforcement.static.falsifiable.rejected` | implementation | **SHALL** | — | Where a static obligation is falsifiable, the implementation SHALL reject it. |
| [[3.4.1/4]](../spec/03-operation-placement.md#rule.enforcement.static.unknown.rejected) | 0013 | `rule.enforcement.static.unknown.rejected` | implementation | **SHALL** | — | Where a static obligation is unknown, the implementation SHALL reject it. |
| [[3.4.1/5]](../spec/03-operation-placement.md#rule.enforcement.hybrid.proved.accepted) | 0013 | `rule.enforcement.hybrid.proved.accepted` | implementation | **SHALL** | — | Where a hybrid obligation is proved, the implementation SHALL accept it. |
| [[3.4.1/6]](../spec/03-operation-placement.md#rule.enforcement.hybrid.proved.guard-elided) | 0013 | `rule.enforcement.hybrid.proved.guard-elided` | implementation | **SHALL** | — | Where a hybrid obligation is proved, the implementation SHALL elide its guard. |
| [[3.4.1/7]](../spec/03-operation-placement.md#rule.enforcement.hybrid.refuted.rejected) | 0013 | `rule.enforcement.hybrid.refuted.rejected` | implementation | **SHALL** | — | Where a hybrid obligation is refuted, the implementation SHALL reject it. |
| [[3.4.1/8]](../spec/03-operation-placement.md#rule.enforcement.hybrid.backstopped.falsifiable.accepted) | 0013 | `rule.enforcement.hybrid.backstopped.falsifiable.accepted` | implementation | **SHALL** | — | Where a backstopped obligation is falsifiable, the implementation SHALL accept it. |
| [[3.4.1/9]](../spec/03-operation-placement.md#rule.enforcement.hybrid.backstopped.falsifiable.guard-retained) | 0013 | `rule.enforcement.hybrid.backstopped.falsifiable.guard-retained` | implementation | **SHALL** | — | Where a backstopped obligation is falsifiable, the implementation SHALL retain its guard. |
| [[3.4.1/10]](../spec/03-operation-placement.md#rule.enforcement.hybrid.backstopped.unknown.accepted) | 0013 | `rule.enforcement.hybrid.backstopped.unknown.accepted` | implementation | **SHALL** | — | Where a backstopped obligation is unknown, the implementation SHALL accept it. |
| [[3.4.1/11]](../spec/03-operation-placement.md#rule.enforcement.hybrid.backstopped.unknown.guard-retained) | 0013 | `rule.enforcement.hybrid.backstopped.unknown.guard-retained` | implementation | **SHALL** | — | Where a backstopped obligation is unknown, the implementation SHALL retain its guard. |
