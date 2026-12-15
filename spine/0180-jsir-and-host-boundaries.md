---
key: spine-0180
title: Spine 180: JavaScript Substrate profile and JSIR host boundaries
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** at a JavaScript boundary (`--target jsir`), `T | null` maps canonically to `Option<Option<'T>>` (`None` = absent/`undefined`, `Some None` = `null`, `Some (Some v)` = `v`), eliding to `Option<'T>` only when a Tier-0 JSIR witness proves `undefined` unreachable (matching `javascript-boundary.md` §5.2 item 2). The project owner's words: "1". The alternative considered was collapsing `null` and `undefined` into flat `Option<'T>` by default. The other calls in this set are proposals in their wording.

The JavaScript counterpart of set 172 (`FFI boundaries and BAREWire`). `javascript-boundary.md` binds implementations strictly when claiming the **JavaScript Substrate** profile (`--target jsir`, set 6); native targets are unaffected in every respect. It enforces the same family invariant as C FFI: **`null` and `undefined` never exist inside interior Clef** (nor `obj` — zero subtyping, zero subsumption). Two foreign types carry what the host leaves dynamic or opaque: **`JsValue`** (undetermined shape; zero operations; sole elimination is total, schema-generated **narrowing** returning `Result<'T, 'E>`, also applied automatically to foreign-invoked Clef callbacks) and **`JsRef<'T>` / `ReadOnlyJsRef<'T>`** (opaque host handles obeying set 145's narrowing-only `AccessLattice`: explicit `ReadWrite -> ReadOnly` narrowing, `CCS8022` on widening, `CCS8020` on writing through `ReadOnlyJsRef<'T>`). Host throws and rejected promises are intercepted at the boundary via `jshir.try_statement` and surfaced as `Result` errors — never propagating into Clef. A compiler-computed **boundary grade** coeffect lets projects enforce grade-zero isolation outside their interop layer, and TypeScript `T | null` maps canonically to `Option<Option<'T>>` unless a Tier-0 JSIR witness proves `undefined` unreachable.

```
JavaScript Substrate profile & JSIR host boundaries (applies to --target jsir only)
├─ no interior null/undefined    occur in emitted JS only at boundary crossings, admitted Option erasure, and foreign code
├─ foreign pair (no subtyping)   JsValue (eliminated only by total schema narrowing -> Result), JsRef<'T> / ReadOnlyJsRef<'T>
├─ AccessLattice on JsRef        JsRef<'T> (ReadWrite) -> ReadOnlyJsRef<'T> (ReadOnly) explicit only (CCS8022 widen, CCS8020 write)
├─ host exceptions intercepted   synchronous throws & rejected promises caught at boundary -> Result (zero Clef exceptions)
├─ boundary grade coeffect       proves grade-0 functions transitively free of foreign contact outside interop layer
└─ TypeScript T | null boundary position (JavaScript's 3-state absence: absent / undefined / null)
   ├─ canonical Option<Option<'T>> (None=undefined, Some None=null, Some (Some v)=v; Tier-0 JSIR may elide)  (decided)
   └─ flat Option<'T> by default (collapse null & undefined; distinct 3-state union only on 'k' in o)        (not chosen)
```

Where each entry comes from: the decision; `javascript-boundary.md` §§1–9; sets 6, 55, 145, and 172.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Which implementations are bound by this section? | Only implementations claiming the JavaScript Substrate profile (`jsir` target); native implementations are unaffected | `term.js-boundary`, `rule.js-boundary.profile-scoped` |
| May `null` or `undefined` exist inside interior Clef code? | No: confined in emitted JS strictly to boundary crossings, admitted `Option` erasure sites, and foreign code | `rule.js-boundary.no-interior-null-or-undefined` |
| What operations or implicit conversions do `JsValue` and `JsRef<'T>` admit? | None: zero subtyping, zero subsumption, zero property/call/arithmetic/comparison ops; produced only by declared boundary functions | `term.js-boundary.js-value`, `term.js-boundary.js-ref`, `rule.js-boundary.no-subsumption-or-ops` |
| How does a `JsValue` become a Clef value? | Strictly through total, schema-generated narrowing returning `Result<'T, 'E>` (also applied to foreign-invoked callback parameters before the body runs) | `rule.js-boundary.narrowing-only` |
| How do `JsRef<'T>` and `ReadOnlyJsRef<'T>` obey `AccessLattice`? | Explicit `ReadWrite -> ReadOnly` narrowing only; widening `ReadOnlyJsRef<'T>` to `JsRef<'T>` is `CCS8022`, and writing through `ReadOnlyJsRef<'T>` is `CCS8020` | `rule.js-boundary.no-widening`, `rule.js-boundary.read-only-write-refused` |
| How are TypeScript `T \| undefined` and `T \| null` mapped at the boundary? | `T \| undefined` / `prop?: T` maps to `Option<T>`; `T \| null` maps canonically to `Option<Option<T>>` (elidable to `Option<T>` by a Tier-0 JSIR witness) (decided) | `rule.js-boundary.absence-mapping` |
| What happens when a host JS call throws or rejects a promise? | Intercepted at the boundary and surfaced as a `Result` error; no host exception propagates into Clef | `rule.js-boundary.exceptions-intercepted` |
| How does a project confine foreign contact to an interop layer? | Through the compiler-computed boundary grade coeffect; enforcing grade zero outside the interop layer refuses any declaration that touches `JsValue` or `JsRef<'T>` | `term.js-boundary.grade`, `rule.js-boundary.grade-isolation` |

**In a program.**

```clef
[<JsExtern("Request", "url")>]
val requestUrl (self: ReadOnlyJsRef<RequestTag>) : string

type User = { Id: int; Name: string; Email: Option<string> }
// Generated total narrowing:
val narrowUser : JsValue -> Result<User, NarrowingError>
```

| Written | Outcome |
|---|---|
| `narrowUser raw` on `{ id: 1, name: "Ada" }` | `Ok { Id = 1; Name = "Ada"; Email = None }` |
| `narrowUser raw` on `null` or `{ id: "bad" }` | `Error (...)` naming the path and failed premise (no partial value admitted) |
| `raw.name` or `raw = raw2` (direct operation on `JsValue`) | refused (`diag.js-boundary.misuse`) |
| widening `ReadOnlyJsRef<RequestTag>` to `JsRef<RequestTag>` | refused (`CCS8022`) |
| binding mutating through `ReadOnlyJsRef<RequestTag>` | refused (`CCS8020`) |
| inbound JS `null` at a `T \| null` slot (without Tier-0 `undefined`-unreachability witness) | under Option 1: `Some None : Option<Option<T>>` (distinguishes `null` from `undefined` = `None`) |
| host JS call throwing `TypeError` | intercepted at boundary, returned as `Error ...` in `Result` |
| touching `JsValue` inside a module where project requires boundary grade `0` | refused (`diag.js-boundary.misuse`) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Clef rejects `obj` unconditionally even on the JSIR target (no universal top type) | `rule.js-boundary.no-subsumption-or-ops` and set 27 |
| Generated JS bindings use bodyless `val` declarations (including value-form `val console : JsRef<Console>` for JS host singletons) | `javascript-boundary.md` §7.3 and set 172 |
| Implementation-first JSIR analysis (`jsir_gen`) traps `.d.ts` contradictions (Tier 2) rather than trusting unsound TypeScript declarations | `javascript-boundary.md` §7.2 |
| Emitted JS preserves bit-exact 64-bit integer parity via SMI/`BigInt` and lowers `ignore e` as `void (e)` | `javascript-boundary.md` §7.2 item 4 |

**Four calls I made.**

1. **Drafted with canonical `Option<Option<'T>>` for `T | null` (elidable to `Option<'T>` under a Tier-0 JSIR witness), matching `javascript-boundary.md` §5.2 item 2 verbatim.** This is the question of the set. In untyped JS reality, a `.d.ts` signature declaring `T | null` can still receive `undefined` at runtime unless the implementation is analyzed (Tier 0); `Option<Option<'T>>` makes all three states lossless by default, while Option 2 trades lossless `null`-vs-`undefined` distinction for cleaner flat `Option<'T>` signatures on common DOM/Web APIs.
2. **Reuse `CCS8020` and `CCS8022` (sets 55 and 145)** directly on `JsRef<'T>` / `ReadOnlyJsRef<'T>`, keeping JS handles unified with native `View`/`ReadOnlyView`.
3. **Enter one unnamed diagnostic (`diag.js-boundary.misuse`)** for invalid `JsValue`/`JsRef` operations and grade-zero isolation violations (`javascript-boundary.md` does not assign `CCS` codes to them).
4. **Keep `erased union` binding constructs and `Xantham` generator internals out of core rules** because §7.1 explicitly states erased unions never enter the native type universe.

**The alternative.** Map both `T | undefined` and `T | null` to flat `Option<'T>` by default at the JS boundary (collapsing `null` and `undefined` into `None`, with the binding choosing `null` vs `undefined` on outbound conversion from the `.d.ts` declaration), reserving a distinct three-case union strictly for APIs where JSIR analysis detects `'k' in o` / `Object.hasOwn` presence branching or explicit merge-patch contracts.

**Left to later sets.**

- `jsir_gen` witness tiers (Tier 0–3) and contradiction-trap diagnostics (`javascript-boundary.md` §7.2).
- `Option` erasure proof discipline on the JSIR pathway (`option-operations-representation.md`).
- Assigning `CCS` diagnostic codes to boundary-grade isolation violations and illegal `JsValue`/`JsRef` uses.

**Found in the chapters, not resolved.**

- **`javascript-boundary.md` §5.2 item 2 specifies `Option<Option<'T>>` for `T | null`** (with Tier-0 JSIR elision to `Option<'T>`), matching Option 1.
- **`javascript-boundary.md` does not assign `CCS` diagnostic codes** for `JsValue` operation misuse, `JsRef` misuse, or boundary-grade-zero violations.

:::add{key=sec.representation.js-boundary kind=section parent=ch.representation after=sec.representation.boundaries}
# JavaScript Substrate profile and host boundaries
`JsValue`, `JsRef`/`ReadOnlyJsRef`, schema narrowing, boundary grade isolation, three-state absence, and host exception interception on the JSIR target.
:::

:::add{key=term.js-boundary kind=term parent=sec.representation.js-boundary forms="JavaScript boundary,JS boundary"}
# JavaScript boundary
The foreign boundary between interior Clef code and a JavaScript host environment on the [JSIR compilation target][term.setting.compilation.target.jsir].
:::

:::add{key=term.js-boundary.js-value kind=term parent=term.js-boundary forms="JsValue"}
# JsValue
The opaque foreign type at a [JavaScript boundary][term.js-boundary] denoting a host value of undetermined shape, participating in no subtyping and eliminated solely by schema narrowing.
:::

:::add{key=term.js-boundary.js-ref kind=term parent=term.js-boundary after=term.js-boundary.js-value forms="JsRef,ReadOnlyJsRef"}
# JsRef
The opaque host-object handle `JsRef<'T>` ([ReadWrite][term.access-kind.read-write]) and its read-only companion `ReadOnlyJsRef<'T>` ([ReadOnly][term.access-kind.read-only]) at a [JavaScript boundary][term.js-boundary].
:::

:::add{key=term.js-boundary.grade kind=term parent=term.js-boundary after=term.js-boundary.js-ref forms="boundary grade"}
# boundary grade
The compile-time capability coeffect tracking transitive contact with [JsValue][term.js-boundary.js-value] or [JsRef][term.js-boundary.js-ref] across a compilation unit.
:::

:::add{key=diag.js-boundary.misuse kind=diagnostic parent=sec.representation.js-boundary code=CLEF7015}
# illegal JavaScript boundary value use or grade violation
A program applies an operation or implicit coercion to `JsValue` or `JsRef<'T>`, constructs a foreign value outside a declared boundary function, or violates a project's boundary-grade-zero isolation requirement.
:::

:::add{key=rule.js-boundary.profile-scoped kind=rule parent=sec.representation.js-boundary keyword=SHALL binds=term.party.implementation
       subject=term.js-boundary}
The implementation SHALL enforce the [JavaScript boundary][term.js-boundary] requirements when claiming the JavaScript Substrate profile on the [JSIR compilation target][term.setting.compilation.target.jsir], leaving implementations without a JavaScript pathway unaffected.
:::

:::add{key=rule.js-boundary.no-interior-null-or-undefined kind=rule parent=sec.representation.js-boundary keyword="SHALL NOT" binds=term.party.implementation
       subject=term.js-boundary}
The implementation SHALL NOT admit `null` or `undefined` in interior Clef code, and emits them in JavaScript artifacts only at [JavaScript boundary][term.js-boundary] crossings, admitted `Option` erasure sites, and foreign code.
:::

:::add{key=rule.js-boundary.no-subsumption-or-ops kind=rule parent=sec.representation.js-boundary keyword="SHALL NOT" binds=term.party.program
       subject=term.js-boundary.js-value raises=diag.js-boundary.misuse}
A program SHALL NOT apply property access, invocation, arithmetic, comparison, or implicit coercion to [JsValue][term.js-boundary.js-value] or [JsRef][term.js-boundary.js-ref], or introduce either outside a declared boundary function.
:::

:::add{key=rule.js-boundary.narrowing-only kind=rule parent=sec.representation.js-boundary keyword=SHALL binds=term.party.implementation
       subject=term.js-boundary.js-value}
The implementation SHALL restrict elimination of [JsValue][term.js-boundary.js-value] exclusively to total, schema-generated narrowing returning `Result` with the failed premise identified (including on parameters of foreign-invoked callbacks before the callback body runs).
:::

:::add{key=rule.js-boundary.no-widening kind=rule parent=sec.representation.js-boundary keyword="SHALL NOT" binds=term.party.program
       subject=term.js-boundary.js-ref raises=diag.CCS8022}
A program SHALL NOT widen a [ReadOnlyJsRef][term.js-boundary.js-ref] (`ReadOnly`) to `JsRef<'T>` (`ReadWrite`), and narrowing `JsRef<'T>` to `ReadOnlyJsRef<'T>` is explicit rather than implicit subtyping.
:::

:::add{key=rule.js-boundary.read-only-write-refused kind=rule parent=sec.representation.js-boundary keyword="SHALL NOT" binds=term.party.program
       subject=term.js-boundary.js-ref raises=diag.CCS8020}
A program SHALL NOT invoke a mutating boundary operation through a [ReadOnlyJsRef][term.js-boundary.js-ref].
:::

:::add{key=rule.js-boundary.absence-mapping kind=rule parent=sec.representation.js-boundary keyword=SHALL binds=term.party.implementation
       subject=term.js-boundary}
At a [JavaScript boundary][term.js-boundary], the implementation SHALL map inbound `T | undefined` and optional properties to `Option<T>` and inbound `T | null` to canonical `Option<Option<T>>` (`None` for absent or `undefined`, `Some None` for `null`, `Some (Some v)` for present values), eliding the outer `undefined` arm only where a Tier-0 JSIR witness proves `undefined` unreachable.
:::

:::add{key=rule.js-boundary.exceptions-intercepted kind=rule parent=sec.representation.js-boundary keyword="SHALL NOT" binds=term.party.implementation
       subject=term.js-boundary}
The implementation SHALL NOT allow a JavaScript host throw or rejected promise to propagate into interior Clef code; boundary functions intercept host throws and rejections and surface them as `Result` errors.
:::

:::add{key=rule.js-boundary.grade-isolation kind=rule parent=sec.representation.js-boundary keyword="SHALL NOT" binds=term.party.program
       subject=term.js-boundary.grade raises=diag.js-boundary.misuse}
Where a project requires a [boundary grade][term.js-boundary.grade] of zero outside a designated interop layer, a program SHALL NOT introduce contact with [JsValue][term.js-boundary.js-value] or [JsRef][term.js-boundary.js-ref] outside that layer.
:::
