---
title: "Change Process and Specification Management"
weight: 720
category: Process
status: normative
---

This chapter specifies how changes to the Clef language and specification
are proposed, reviewed, adopted and recorded. Its requirements govern the
change process.

## 1. Governing principle

1. **No silent normative change.** A requirement in a released specification is added, altered, or removed only through a recorded process step. The provenance of each such requirement is recoverable from that record.
2. **Requirements are stated directly.** Normative chapters state adopted requirements. Proposals, unresolved design questions, and implementation progress belong in separate change records (§2).
3. **Completion.** A change is complete when the specification, implementation and conformance expectation agree.

## 2. Specification content

Normative text SHALL state the requirements of the language independently of
implementation progress. A requirement has the same normative force whether it
originates in an external standard or a Clef design decision.

Every feature and contract specified in a normative chapter SHALL be treated as
an adopted requirement of the core or its assigned profile. Changes to those
requirements SHALL follow the recorded change process defined in this chapter.

Proposals, unresolved design questions, implementation milestones, and change
history SHALL be recorded in suggestions, RFCs, RFDs, or implementation records.
They SHALL NOT appear as qualifications on normative requirements. Informative
notes and examples MAY explain a requirement without changing its force.

## 3. Change lifecycle

A change proceeds through suggestion, approval in principle, formal design,
preview, and release. RFC acceptance requires a final-review window and a
recorded disposition. Suggestions and RFDs retain unresolved design questions
until a concrete change can be specified in an RFC.

## 4. Stages of a change

### 4.1 Suggestion (idea intake)

A suggestion shall identify the desired capability or the problem observed.
It may include a design. The design authority may approve it in principle,
decline it with recorded reasons or keep it open for further discussion.

### 4.2 Approval in principle (the gate)

Approval in principle authorizes formal design. It does not commit the
language to a particular solution or to release of the feature.

### 4.3 RFC and RFD (committed design)

A concrete proposal proceeds as an RFC. An open design question proceeds
as an RFD. Section 5 specifies the two procedures.

### 4.4 Preview and release (delivery)

An implementation of an accepted RFC shall require explicit opt-in during
preview. Release requires validation that the specification, implementation
and conformance expectation agree. Any subsequent change to the released
feature requires a new RFC.

## 5. The two committed-design tracks

### 5.1 RFC (Request for Comments)

An RFC proposes a **concrete change** to the Clef language or specification. It is the appropriate track when the shape of the change is clear enough to write down. An RFC is required for a change to a released specification when:

- a new language feature is proposed;
- an existing feature's semantics need revision;
- a normative section of the specification requires amendment; or
- an unresolved design question has a concrete proposed resolution.

**Required content.** Each RFC SHALL include:

1. **Summary** — a one-paragraph statement of the change.
2. **Motivation** — the problem solved and why the status quo is insufficient.
3. **Detailed design** — the precise normative text proposed, including each new or altered requirement.
4. **Drawbacks** — the costs and risks the change introduces.
5. **Alternatives** — the design options weighed and why the proposed one was chosen. (An RFC descended from an RFD inherits this from the RFD's exploration.)
6. **Impact and migration** — the effect on existing Clef code, on other specification chapters, and on the toolchain; whether the change is backward-compatible, and the migration path if it is not.
7. **Unresolved questions** — what the RFC deliberately leaves open, to be settled in implementation or a follow-up RFC.

**Lifecycle.** An RFC proceeds through explicit stages:

| Stage | Meaning |
|---|---|
| **Draft** | Authored and open to revision by its author; not yet under formal review. |
| **Review** | Under formal review by the language design authority; feedback gathered, design refined. |
| **Final review** | A bounded review window with a proposed **disposition** — *accept*, *reject*, or *postpone* — opened only when the tradeoffs have been sufficiently discussed for a decision. Entering final review requires the design authority to have reviewed the RFC in full. The window is advertised so that any final objection can be lodged before a decision is reached; a substantial new objection cancels final review and returns the RFC to **Review**. |
| **Accepted** | Approved at the close of final review. The proposed normative text is scheduled for implementation behind the preview gate (§4.4); the specification incorporates the adopted requirements on release. |
| **Rejected** | Declined; the RFC is retained as a record of the decision and its reasoning. |
| **Postponed** | The decision is deferred and the proposal remains on record. |
| **Superseded** | Replaced by a later RFC; the record points forward to its replacement. |

An accepted-and-released RFC is the mechanism by which requirements in a released specification are added, altered, or removed.

### 5.2 RFD (Request for Discussion)

An RFD opens a **broader design discussion** without committing to a specific proposal. It is the appropriate track when:

- a problem area is identified but the solution space is not yet clear;
- multiple competing approaches exist and review would inform the direction; or
- a cross-cutting concern affects several areas of the language or toolchain at once.

**Required content.** An RFD shall identify the problem, the constraints on a
solution and, where known, the candidate approaches and their tradeoffs.
It may identify unresolved limits on feasible solutions. It need not
recommend a single solution.

**Outcome.** An RFD concludes, with the conclusion recorded, in one of three ways:

- **Spawns RFC(s)** — the discussion converges on one or more concrete proposals, which proceed on the RFC track.
- **No change needed** — the status quo is found correct; the RFD is retained as the record of *why*.
- **Deferred** — the RFD retains the unresolved question in the change records.

### 5.3 Choosing the track

The choice of procedure depends on whether a concrete change can be
specified. An RFD may lead to one or more RFCs. A question requiring
further exploration should remain at the earlier stage.

## 6. Compatibility and the released surface

Conforming programs shall continue to compile with the same semantics
across compiler versions unless a subsequent RFC explicitly changes the
released contract and specifies a migration path. This requirement
also applies to the released standard library.

## 7. Change records

Each change record SHALL identify the affected requirements, the proposed
normative text, and the decision reached. Implementation progress and unresolved
design questions SHALL remain in those records. The specification SHALL contain
the resulting requirements without drafting notes or implementation-status
qualifications.

## 8. Process-normative requirements

1. **Normative content.** Requirements SHALL be stated directly as specified in §2; proposals and implementation status SHALL be maintained in separate change records.
2. **Funnel.** A change to a released language feature or specification requirement SHALL pass the approval-in-principle gate (§4.2) before entering committed design (RFC or RFD), and an accepted RFC SHALL be delivered through the preview gate (§4.4) before its requirements are treated as released.
3. **Recorded change.** A change to a requirement in a released specification SHALL proceed through an accepted-and-released RFC. Proposals MAY originate from a suggestion or an RFD.
4. **Recorded disposition.** An RFC SHALL NOT be accepted except at the close of a final-review window with a recorded disposition (§5.1).
5. **Retention.** Declined suggestions and rejected, postponed, deferred, and superseded proposals SHALL be retained as records, not deleted, so that resolved questions are not silently reopened.
6. **No silent normative change.** A requirement in a released specification SHALL NOT be added, altered, or removed by an unannounced edit.
7. **Released-surface compatibility.** A breaking change to a released language or standard-library surface SHALL be governed by an RFC with a stated migration path (§6).
