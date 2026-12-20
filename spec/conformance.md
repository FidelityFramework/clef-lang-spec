---
title: "Conformance"
weight: 6
category: Process
status: normative
---

## 1. The role of this clause

Every language feature and contract specified in a normative chapter is part of
Clef. A conforming implementation SHALL satisfy those requirements for the core
and each profile it claims (§7).

## 2. Normative and informative content

The grammar, type rules and requirements of the normative clauses apply
to conformance. Notes, examples, rationale and chapters or annexes marked
informative impose no requirements. If an example conflicts with a
normative provision, the normative provision governs.

| Verbal form | Meaning |
| --- | --- |
| shall, shall not | Requirement or prohibition |
| should, should not | Recommendation or recommendation against a course of action |
| may | Permission |
| can | Possibility or capability |

A justified departure from a recommendation does not preclude conformance.
A violation of a requirement does.

## 3. Conforming implementation

A **conforming implementation** of Clef SHALL:

1. **Accept and correctly realize every conforming program** (§4), giving it the behavior this specification defines, within the bounds of the behavior classification of [Behavior Classification](behavior-classification.md).
2. **Diagnose every violation of a diagnosable rule** (§5). For any program that violates a diagnosable rule, a conforming implementation SHALL issue at least one diagnostic message identifying the violation, and SHALL NOT silently accept the program as though no violation occurred.
3. **Document its implementation-defined behavior.** For each aspect this specification marks implementation-defined, a conforming implementation SHALL document its choice ([Behavior Classification §2](behavior-classification.md)). The set of representations a target offers, the capabilities a target reports, and the platform facts the platform-predicate mechanism reads are the principal implementation-defined parameters.
4. **Satisfy the normative references it invokes** ([Normative References](normative-references.md)) for the requirements that invoke them.

A conforming implementation MAY provide extensions — features, intrinsics, or relaxations beyond this specification — provided that no extension alters the behavior of a conforming program that uses only the specified language. An implementation SHOULD provide a means by which a program can be checked against this specification alone, with extensions disabled, so that portability can be established.

## 4. Conforming program

A **conforming program** is a Clef program that contains no violation of any diagnosable rule of the language. A program that violates a diagnosable rule is **non-conforming**; a conforming implementation rejects it with at least one diagnostic (§3.2).

A program may rely only on:

- behavior this specification defines; and
- implementation-defined behavior, which it may rely on but which makes the program's behavior portable only across implementations that document the same choice.

A **strictly conforming program** additionally does not depend on any implementation-defined, unspecified, or extension behavior; its behavior is fixed by this specification alone and is therefore identical across all conforming implementations, modulo the behavior the specification itself leaves to the target ([Behavior Classification](behavior-classification.md)).

## 5. The diagnostic obligation

A **diagnosable rule** is a rule whose violation the implementation shall
detect. Unless specified otherwise, rules are diagnosable during program
checking or lowering. The implementation shall issue at least one
diagnostic for each violation.

| Condition | Required diagnostic |
| --- | --- |
| Unobservable range of a dimensioned real | Report the [unobservable range](numeric-selection.md#6-the-unobservable-case). |
| No target representation covers the range | Report a [coverage error](numeric-selection.md). |
| The synchronous wait-for relation has no rank | Identify the [cycle of waiting calls](synchronous-rpc-liveness.md). |
| A required capability is absent | Report the [capability failure](numeric-selection.md#7-performance-as-a-capability-gate). |
| An unbounded bare value enters a dimensioned context | Identify the [dimensioning boundary](numeric-selection.md#61-range-provenance-across-bare-and-dimensioned-seams) and the upstream source. |

A default value, softening term, fabricated bound or weaker operation shall
not substitute for a required diagnostic.

## 6. The preservation obligation through lowering

The implementation shall preserve each required design-time property
through lowering. At a step that can affect the property, the implementation
shall recheck it unless the step is certified to preserve it by construction.
The implementation shall diagnose loss of a required property.

Each observable property of the emitted artifact, including boundary
constants, buffer extents and emitted data, shall be traceable to the
source program, this specification or the selected platform declaration.
Lowering shall not introduce observable behavior without such an origin.

### 6.1 Verification evidence and composition

An implementation that reports a property as verified SHALL identify the proposition, the program region and representation to which it applies, its premises, and the checking mechanism that establishes it. The evidence SHALL refer to the checked source and target context. A source-level result SHALL NOT by itself constitute evidence of preservation by an unchecked lowering or external execution environment.

For every supported verification rule associated with a language operation or an admitted library contract, the implementation SHALL derive and dispatch the applicable obligations without requiring an application developer to restate that rule as a proof annotation. A domain-specific requirement not determined by the program or its contracts MAY require an explicit declaration. Such a declaration states an obligation; it SHALL NOT establish the obligation's truth. Optional editor presentation SHALL NOT control whether a required obligation is checked.

When evidence is reused as a lemma or transported between reasoning modes, the implementation SHALL:

1. Establish the correspondence between the original judgment and the receiving judgment, including the actual parameters, program participants, representations and applicable execution context.
2. Establish the rule's premises at the use site, or retain them as explicit hypotheses on which the reported result is conditional. A required premise SHALL NOT be hidden by importing a library or naming a theorem.
3. Preserve the resource discipline of the judgments, including restrictions on duplication, disposal and transfer of ownership evidence.
4. Retain a checked derivation or an accepted checking justification for each imported result. A solver verdict, certificate, quotation, package declaration or foreign checker's success result SHALL NOT be treated as a new axiom merely because it is supplied as evidence.
5. Document the permitted foundational axiom basis for the verification claim and check the transitive logical assumptions of imported theorems against it. Execution-environment hypotheses and dependencies on solvers, kernels, encodings and semantic adapters SHALL be recorded distinctly. The verification tier alone SHALL NOT determine those dependencies.
6. Invalidate affected results when a premise, law, semantic interpretation, program participant, relevant target fact or source snapshot changes. Evidence whose continued applicability has not been established SHALL NOT be reported as current verification.

Each supported inference, elaboration or checking procedure SHALL state its admitted domain and the scope of its termination or resource bounds. Finite obligation generation or checking a supplied derivation SHALL NOT be represented as a decision procedure for arbitrary theorem discovery. An unsupported obligation, an undecided solver query, a failed certificate check or an exhausted checking budget SHALL remain distinguishable from successful verification. At a commitment boundary requiring the property, an unresolved obligation SHALL be diagnosed according to §5.

An implementation MAY satisfy this contract using different proof systems. This clause does not require a particular solver, proof assistant, library, certificate syntax or internal tier organization.

> **Research context (informative):** [*Decidable by Construction*](https://arxiv.org/abs/2603.25414), §§5–6, develops automatic obligation dispatch and conditional composition across reasoning modes and lowering. Its composition result requires admitted transport rules, matching participants and premises, and a terminal adequacy rule for the claimed artifact. This clause states the implementation's obligations independently of that choice of proof architecture.

**NOTE** [Reading a proof dossier](/docs/internals/verification/proof-composition-and-tooling/#reading-a-proof-dossier)
illustrates how to interpret the scope and premises of a verification claim.

## 7. Profiles

A **profile** is a named set of additional requirements. A conformance
claim shall identify each claimed profile by its conformance designator.
An implementation shall conform to the core and to each profile it claims.
The core comprises all normative provisions not assigned to a profile.
Requirements specific to an unclaimed profile do not apply.

A chapter or a section assigned to a profile states that assignment. Its requirements are normative for an implementation that claims the profile and do not apply to one that does not. The **Freestanding Substrate** profile carries the requirements that apply to a target when it provides the services a hosting environment would otherwise supply — persistence ([Modular Blob Storage](modular-blob-storage.md)), the storage regions that back it ([Memory Regions](memory-regions.md)), and the scheduling and memory management the target owns in the absence of an operating system. A hosted implementation that delegates these to its environment does not claim the profile, and the profile's requirements do not bind it.

The **JavaScript Substrate** profile carries the requirements that bind an implementation providing the JSIR target pathway ([Backend Lowering Architecture](backend-lowering-architecture.md)): the foreign-boundary semantics of [JavaScript Boundary Semantics](javascript-boundary.md), the JSIR-pathway realization sections of the representation chapters, and the integer realization policy of [Width Inference §8](width-inference.md). An implementation that provides no JavaScript pathway does not claim the profile, and the profile's requirements do not bind it.

## 8. Limits of conformance

This specification does not require that a conforming implementation:

- target any particular hardware, or any minimum set of targets;
- realize the *internal structure* of the reference implementation (the specific organization of CCS, Alex, or its nanopasses), only the normative obligations those structures carry ([Scope §3](scope.md));
- achieve any particular performance, except where a normative requirement is itself stated in terms of a cost bound; or
- diagnose a non-diagnosable rule, where this specification has explicitly designated a rule as non-diagnosable.

[Behavior Classification](behavior-classification.md) governs implementation-defined,
unspecified and undefined behavior.

## 9. Conformance requirements

1. A conforming implementation **SHALL** accept and correctly realize every conforming program, within the behavior classification of [Behavior Classification](behavior-classification.md).
2. A conforming implementation **SHALL** issue at least one diagnostic for every violation of a diagnosable rule, and **SHALL NOT** silently accept a non-conforming program.
3. A conforming implementation **SHALL** document each aspect this specification marks implementation-defined.
4. A conforming implementation **SHALL** satisfy each normative reference for the requirements that invoke it.
5. A conforming implementation **SHALL NOT** discharge a required diagnostic by silent substitution, fallback, or fabrication.
6. A conforming implementation **SHALL** preserve through lowering, or re-check at lowering, every design-time property this specification requires it to establish.
7. A conforming implementation **SHALL** meet the core requirements and every requirement of each profile it claims. Requirements specific to an unclaimed profile do not apply.
8. An extension **SHALL NOT** alter the behavior of a conforming program that uses only the specified language; an implementation **SHOULD** provide a specification-only checking mode.
9. An implementation reporting verification **SHALL** meet the evidence, automatic-dispatch, composition and freshness requirements of §6.1, and **SHALL NOT** equate an unresolved obligation or unchecked imported assertion with an established property.
