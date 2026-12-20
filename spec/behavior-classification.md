---
title: "Behavior Classification"
weight: 7
category: Process
status: normative
---

## 1. Classes of behavior

Where this specification permits variation, the applicable clause shall
identify the behavior as implementation-defined, unspecified or undefined.

The implementation shall diagnose violations of the range, representation,
capability and wait-for rules in [Conformance §5](conformance.md#5-the-diagnostic-obligation).
Clef provides no `unsafe` region that exempts code from these requirements.
[Foreign interfaces](ffi-boundary.md) and the [JavaScript boundary](javascript-boundary.md)
have separate contracts.

## 2. Implementation-defined behavior

An implementation shall document each choice classified as
**implementation-defined**. A program may rely on the documented choice.
Portability of that dependence is limited to implementations that make
the same choice.

The following target parameters are implementation-defined.

- Available numeric representations and accumulator formats
  ([Numeric Selection §8](numeric-selection.md)).
- Native, emulated or absent capabilities ([Numeric Selection §7](numeric-selection.md#7-performance-as-a-capability-gate)
  and [Rounding §7](rounding.md)).
- Endianness, word width and hardware features in the
  [platform declaration](platform-predicates.md).
- The `ulp_min` of each representation family
  ([Numeric Selection §2](numeric-selection.md#2-the-selection-objective)).

The selection and capability rules apply to the documented parameters.

## 3. Unspecified behavior

For **unspecified behavior**, an implementation may choose any of the
permitted outcomes without documenting its choice. The choice may vary
between executions. A program shall not depend on the choice.

**EXAMPLE** Independent, side-effect-free subcomputations may execute
in any order that preserves the specified observable result.

## 4. Undefined behavior

For **undefined behavior**, this specification imposes no requirements.
Each instance shall be identified explicitly where it arises, including
any instance confined to foreign code or its host runtime. No omission
implies undefined behavior. Within Clef, the implementation shall diagnose
a condition that would otherwise produce undefined behavior.

## 5. The relationship to saturation and explicit edges

At a representation limit the implementation shall diagnose the condition
unless the operation explicitly specifies saturation or modular wrap-around.
In that case the implementation shall apply the specified behavior
([Numeric Selection](numeric-selection.md), [Rounding §5](rounding.md#5-saturation-and-wrap)).
For example, [atomic `fetchAdd` and `fetchSub`](atomic-operations.md#the-atomic-module)
specify wrap-around modulo `2^w` for an integer carrier of width `w`.

A representation change requires a [witnessed conversion](rounding.md#6-no-conversion-form)
with a recorded fidelity. Untyped bit reinterpretation is excluded
([Cryptography and Bits §3.3](intrinsics-cryptography-bits.md)).
[BAREWire](barewire-representation.md) specifies typed binary serialization.

## 6. Behavior classification requirements

1. Every behavior this specification does not fully fix **SHALL** be classified as implementation-defined, unspecified, or undefined, at the point it arises.
2. Implementation-defined behavior **SHALL** be documented by every conforming implementation; the rule is specified and the target-specific value is the documented parameter.
3. Unspecified behavior **SHALL NOT** encompass the silent production of a wrong result where this specification requires a diagnosed one.
4. Undefined behavior **SHALL** be named explicitly wherever it is reserved; this specification reserves no general, unstated undefined behavior, and a condition within Clef's own semantics that would otherwise be undefined **SHALL** instead be a diagnosable error ([Conformance §5](conformance.md)).
5. At a representation limit the implementation shall diagnose the condition or apply the saturation or modular wrap-around explicitly specified for that operation. It shall not silently wrap or lose precision. A representation change shall be an explicit witnessed conversion. Bit reinterpretation shall not substitute for conversion.
