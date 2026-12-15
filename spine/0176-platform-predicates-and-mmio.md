---
key: spine-0176
title: Spine 176: platform predicates, typed quotations, and static MMIO access
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** Clef keeps `<@ ... @>` strictly as compile-time typed quotation syntax for platform predicates and descriptors, refusing any runtime use with `CCS8066` (matching `platform-predicates.md` §2 and §7). The project owner's words: "1". The alternative considered was dropping `<@ ... @>` quotations from Clef and writing platform predicates as erased boolean expressions. The other calls in this set are proposals in their wording.

A follow-up to sets 16, 145, and 167 (`Peripheral` region). `platform-predicates.md` specifies static device-access contracts and compile-time platform predicates: hardware peripherals are declared cleanly through `DeviceRegion`, `DeviceRegister`, `DeviceMapping`, `DeviceGrant`, and `DeviceAccessPlan`, raw-address MMIO construction is closed when a plan is selected, and `Mmio.bind8`/`16`/`32 grantName registerName` produces an opaque register handle only after CCS establishes region containment, alignment, transaction width, register and workload permissions, full unsigned write-range coverage, byte order, image-lifetime mapping, and every grant predicate (`CCS8209` for malformed/ambiguous declarations, `CCS8210` for unestablished access evidence). Platform predicates (`ClefPredicate`) evaluate to `Established`, `Contradicted`, or `Pending` (unused declarations may remain `Pending`; any used `Pending` or `Contradicted` predicate is refused, and a runtime guard cannot substitute). A predicate's `Condition` is written as a compile-time typed quotation `<@ ... @>` (`Expr<bool>`), refused as a runtime value with `CCS8066`.

```
platform predicates & static MMIO access (Peripheral region; zero raw-address MMIO)
├─ device access plan            DeviceRegion, DeviceRegister, DeviceMapping, DeviceGrant, DeviceAccessPlan (CCS8209)
├─ static MMIO binding           Mmio.bind8/16/32 grantName registerName (immutable static string names, erased)
│  └─ mandatory CCS checks       containment, alignment, width, permissions, unsigned write range, lifetime, predicates (CCS8210)
├─ three predicate states        Established (true), Contradicted (false), Pending (missing info; refused when used; no runtime guard)
└─ syntax of ClefPredicate.Condition (compile-time expression fragment)
   ├─ typed quotation <@ ... @> (compile-time only; runtime value refused with CCS8066; matches platform-predicates.md)  (decided)
   └─ drop <@ ... @> quotations from Clef (remove <@ @> <@@ @@> from set 16) and use erased boolean expressions          (not chosen)
```

Where each entry comes from: the decision; `platform-predicates.md` §§1–8; sets 16, 145, and 167.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What are the three states of a platform predicate? | `Established` (true), `Contradicted` (false), and `Pending` (missing info or unsupported semantics); unused declarations may stay `Pending`, while any used `Pending` or `Contradicted` predicate is refused (`CCS8210`) | `term.platform-predicate`, `rule.platform-predicate.established-when-used` |
| May a runtime check substitute for an unestablished platform predicate? | No: a runtime guard never substitutes for required compile-time predicate evidence | `rule.platform-predicate.established-when-used` |
| How are MMIO registers bound under a `DeviceAccessPlan`? | Via `Mmio.bind8`, `Mmio.bind16`, or `Mmio.bind32` with immutable static grant and register names (erased from storage), closing raw-address MMIO construction | `term.mmio-binding`, `rule.mmio.plan-closes-raw-address`, `rule.mmio.access-evidence` |
| What diagnostics report malformed device-access declarations vs missing MMIO evidence? | `CCS8209` (malformed/inconsistent/ambiguous declaration or selection) and `CCS8210` (used MMIO operation lacks established access evidence or required predicate) | `rule.mmio.declaration-well-formed`, `rule.mmio.access-evidence` |
| May a `<@ ... @>` quotation be used as a runtime value? | No: typed quotations are compile-time syntax only (`CCS8066` at runtime) (decided) | `term.expression.quotation`, `rule.quotation.compile-time-only` |

**In a program.**

```clef
let pwmTicks : ClefPredicate = {
    Name = "whole-pwm-clock-ticks"
    Condition = <@ pwmInterruptHz > 0 && applicationIclkHz % pwmInterruptHz = 0 @>
    Source = "Application clock and SysTick plan"
}

let reg = Mmio.bind32 "tim2-grant" "TIM2_CR1"
```

| Written | Outcome |
|---|---|
| `Mmio.bind32 "tim2-grant" "TIM2_CR1"` with established grant, mapping, alignment, permissions, and `pwmTicks = Established` | accepted: returns opaque 32-bit MMIO handle (`"tim2-grant"` / `"TIM2_CR1"` erased) |
| `Mmio.bind32 "tim2-grant" "TIM2_CR1"` where `pwmTicks` is `Contradicted` or `Pending` | refused (`CCS8210`): unestablished access evidence |
| unused `ClefPredicate` whose condition is `Pending` | accepted while unused |
| `if runtimeCheck () then Mmio.bind32 ...` to bypass a `Pending` predicate | refused (`CCS8210`): runtime guard cannot substitute |
| duplicate or conflicting `DeviceGrant` / `DeviceRegister` declaration | refused (`CCS8209`) |
| returning or inspecting `<@ x + 1 @>` as a runtime value | refused (`CCS8066`): quotations have no runtime value |
| inferring vector/atomic/device capability solely from `64-bit` word size or architecture name | refused: capabilities require explicit capability declarations (`platform-predicates.md` §6) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Arithmetic inside `ClefPredicate.Condition` is exact mathematical integer arithmetic with no host-width truncation | `platform-predicates.md` §3 |
| Writing `<@ true @>` as an additional grant predicate never waives region containment, alignment, width, permission, or lifetime checks | `rule.mmio.access-evidence` (`platform-predicates.md` §4) |
| Hardware documentation and boot mappings are recorded separately as external premises (not proved by arithmetic alone) | `platform-predicates.md` §5 |
| Under Option 2 (dropping quotations), `<@`, `@>`, `<@@`, `@@>` are removed from `gram.symbolic-keyword` in set 16 and `CCS8066` is removed under Invariant 8 | Invariant 8 and set 16 |

**Four calls I made.**

1. **Drafted keeping `<@ ... @>` compile-time typed quotations (`CCS8066` at runtime), matching `platform-predicates.md` §2 and set 16.** This is the question of the set: quotations let `ClefPredicate` sit as an ordinary record field (`Condition: Expr<bool>`) inspected at compile time by CCS, whereas dropping quotations shrinks the lexical surface (`<@ @> <@@ @@>`) and unifies compile-time propositions with Clef's existing erased contracts.
2. **Enter `CCS8209`, `CCS8210`, and `CCS8066`** directly from `platform-predicates.md` §7.
3. **Include the capability-separation rule (`platform-predicates.md` §6):** neither a word size nor an architecture name establishes vector extensions, atomicity, cache behavior, or device access.
4. **Leave detailed `DeviceRegion` / `DeviceGrant` record field schemas to the platform-bindings set** while fixing the static MMIO binding & evidence rules here.

**The alternative.** Drop `<@ ... @>` and `<@@ ... @@>` quotations completely from Clef (Invariant 8, removing those four tokens from set 16 and dropping `CCS8066`), and express platform predicates directly with erased boolean contract syntax (`prove`/`require` clauses or predicate declarations) rather than `Expr<bool>` record fields.

**Left to later sets.**

- `PlatformDescriptor` package ownership and concrete `DeviceRegion`/`DeviceGrant` field schemas (`platform-bindings.md`).
- Dynamic/runtime-established MMIO mappings beyond static `reset-identity` and `boot-contract` mappings.

**Found in the chapters, not resolved.**

- **Set 16 noted that `<@`, `@>`, `<@@`, `@@>` appeared as both symbolic keywords and symbolic operators in `lexical-analysis.md`.** `platform-predicates.md` §2 uses `<@ ... @>` exclusively as compile-time predicate syntax (with `CCS8066` rejecting runtime use).
- **`platform-predicates.md` line 56 states "Division by zero is undecided"** inside the predicate evaluator fragment (yielding `Pending`), consistent with set 44.

:::add{key=sec.representation.platform-predicates kind=section parent=ch.representation after=sec.representation.borrowing}
# Platform predicates and static MMIO access
Compile-time platform predicates, typed quotations, capability separation, and grant-verified `Peripheral` MMIO bindings.
:::

:::add{key=term.expression.quotation kind=term parent=term.expression after=term.expression.borrow forms="quotation,quotations,typed quotation"}
# quotation
A compile-time expression `<@ e @>` carrying syntax of type `Expr<'T>` solely for compile-time predicate or descriptor evaluation, with no value at [run time][term.phase.run-time].
:::

:::add{key=term.platform-predicate kind=term parent=sec.representation.platform-predicates forms="platform predicate,platform predicates,ClefPredicate"}
# platform predicate
A compile-time proposition over immutable declarations whose evaluation state is `Established`, `Contradicted`, or `Pending`.
:::

:::add{key=term.mmio-binding kind=term parent=sec.representation.platform-predicates after=term.platform-predicate forms="MMIO binding,MMIO bindings"}
# MMIO binding
An opaque register handle produced by `Mmio.bind8`, `Mmio.bind16`, or `Mmio.bind32` from immutable static grant and register names in the [Peripheral region][term.region.peripheral].
:::

:::add{key=diag.CCS8066 kind=diagnostic parent=sec.representation.platform-predicates code=CLEF7022}
# CCS8066
A quotation `<@ ... @>` is used as a runtime value rather than in a compile-time predicate or descriptor position.
:::

:::add{key=diag.CCS8209 kind=diagnostic parent=sec.representation.platform-predicates after=diag.CCS8066 code=CLEF7023}
# CCS8209
A device-access declaration or selection (`DeviceRegion`, `DeviceRegister`, `DeviceMapping`, `DeviceGrant`, or `DeviceAccessPlan`) is malformed, inconsistent, or ambiguous.
:::

:::add{key=diag.CCS8210 kind=diagnostic parent=sec.representation.platform-predicates after=diag.CCS8209 code=CLEF7024}
# CCS8210
A used MMIO operation lacks established access evidence, including a required `Contradicted` or `Pending` platform predicate.
:::

:::add{key=rule.quotation.compile-time-only kind=rule parent=sec.representation.platform-predicates keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.quotation raises=diag.CCS8066}
A program SHALL NOT use a [quotation][term.expression.quotation] `<@ ... @>` as a value at [run time][term.phase.run-time].
:::

:::add{key=rule.platform-predicate.established-when-used kind=rule parent=sec.representation.platform-predicates keyword="SHALL NOT" binds=term.party.program
       subject=term.platform-predicate raises=diag.CCS8210}
A program SHALL NOT rely on a used [platform predicate][term.platform-predicate] whose state is `Contradicted` or `Pending`, and no runtime guard substitutes for compile-time establishment.
:::

:::add{key=rule.mmio.declaration-well-formed kind=rule parent=sec.representation.platform-predicates keyword="SHALL NOT" binds=term.party.program
       subject=term.mmio-binding raises=diag.CCS8209}
A program SHALL NOT select or declare a malformed, inconsistent, or ambiguous device-access declaration or grant for an [MMIO binding][term.mmio-binding].
:::

:::add{key=rule.mmio.plan-closes-raw-address kind=rule parent=sec.representation.platform-predicates keyword="SHALL NOT" binds=term.party.program
       subject=term.mmio-binding raises=diag.CCS8210}
Where a device-access plan is selected for a workload, a program SHALL NOT construct raw-address MMIO accesses outside declared [MMIO bindings][term.mmio-binding] using immutable static grant and register names.
:::

:::add{key=rule.mmio.access-evidence kind=rule parent=sec.representation.platform-predicates keyword="SHALL NOT" binds=term.party.program
       subject=term.mmio-binding raises=diag.CCS8210}
A program SHALL NOT perform an [MMIO binding][term.mmio-binding] read or write unless CCS establishes region containment, alignment, transaction width agreement, register and workload [access kinds][term.access-kind], full unsigned write-range coverage, byte order, mapping lifetime, and every required [platform predicate][term.platform-predicate] (none of which may be waived by `<@ true @>`).
:::

:::add{key=rule.platform.capability-separation kind=rule parent=sec.representation.platform-predicates keyword="SHALL NOT" binds=term.party.implementation
       subject=term.platform-predicate}
The implementation SHALL NOT infer vector extensions, atomicity, cache behavior, or [Peripheral][term.region.peripheral] device access solely from a word size or architecture name without an explicit capability declaration.
:::
