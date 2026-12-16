---
key: spine-0211
title: Spine 211: retained attributes, removed-attribute cutover, and inline callback parameters
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-15:** Clef keeps a strictly closed 14-attribute user-usable `[<...>]` table (refusing any unknown attribute or the 3 `Clef.Core`-reserved markers in user code), enforces hard cutover `CCS0040` on moved/pruned attributes and `CCS0041` on unknown traits, retains `[<MustUse>]` (`CCS8900`), and supplies `f: inline 'A -> 'B` inline callback parameter types. The project owner's words: "1". The alternative considered was allowing unknown custom `[<...>]` attributes as inert passthrough metadata. The other calls in this set are proposals in their wording.

Enters Clef's rationalized `[<...>]` attribute surface and `inline` callback parameter type from `special-attributes-and-types.md` (RFC 0008):
- **Retained user-usable attributes (14 total):** `[<MustUse>]`, `[<EntryPoint>]`, native FFI wiring (`[<FidelityExtern(...)>]`, `[<Abi(...)>]`, `[<NullTerminated>]`, `[<CountedBy(...)>]`, `[<Callback>]`), JSIR wiring (`[<JsExtern(...)>]`, `[<JsAsync>]`, `[<JsExportDefault>]`, `[<JsHostClass(...)>]`, `[<JsBridge(...)>]`), and CE operations (`[<CeOp("...")>]`, `[<CustomOperation("...")>]`), plus 3 `Clef.Core`-reserved markers (`ClefCorePrelude`, `ClefIntrinsic`, `ClefAttribute`, forbidden in user code).
- **Hard cutover (`CCS0040`, `CCS0041`):** Every moved F# attribute (`[<Struct>]`, `[<StructLayout>]`, `[<StructOfArrays>]`, `[<Flags>]`, `[<NoCopy>]`, `[<NoEquality>]`, `[<NoComparison>]`, `[<CustomEquality>]`, `[<CustomComparison>]`, `[<RequireQualifiedAccess>]`, `[<VolatileField>]`, `[<FieldOffset>]`, `[<Literal>]`, `[<GradeZero>]`, `[<InlineIfLambda>]`, `[<ByRef>]`, `[<ReadOnly>]`, `[<WriteOnly>]`, `[<Measure>]`, `[<Obsolete>]`, `[<Experimental>]`, `[<DocGroup>]`, `[<Unlisted>]`, `[<Advanced>]`, `[<CeBuilder>]`, `[<AutoOpen>]`) and all 18 pruned CLR/OOP attributes (`[<Sealed>]`, `[<Abstract>]`, `[<CompiledName>]`, `[<ReferenceEquality>]`, `[<ReflectedDefinition>]`, etc.) are rejected immediately with **`CCS0040 [RemovedAttribute]`** citing the native surface where one exists. An unrecognized trait name in a `type` or `module` header is rejected with **`CCS0041 [UnknownTrait]`**.
- **`[<MustUse>]` call-site check (`CCS8900`):** Applied to a type (such as `Result<'T, 'E>` or a resource handle) or function; silently discarding the returned value without binding or explicitly passing it to `ignore` warns with `CCS8900`.
- **Inline callback parameter type (`f: inline 'A -> 'B`):** Replaces F#'s `[<InlineIfLambda>]`, instructing call-site specialization/inlining of callback arguments.

That raises one crisp boundary question on **`[<MyCustomAttr>]`** (an attribute name that is neither in the 14 user-usable attributes nor in the moved/pruned list): should Clef treat the `[<...>]` attribute table as **strictly closed (refusing any unknown attribute in user code)** — matching `special-attributes-and-types.md` line 14 (*"The Clef compiler recognizes exactly the following attributes"*) — or **refuse only moved/pruned/reserved attributes (`CCS0040`), allowing unknown custom attributes** as passthrough metadata for external tools/analyzers?

```
retained [<...>] attribute surface (special-attributes-and-types.md; RFC 0008 hard cutover)
├─ 14 user-usable attributes      MustUse (CCS8900), EntryPoint, FidelityExtern/Abi/NullTerminated/CountedBy/Callback,
│                                 JsExtern/JsAsync/JsExportDefault/JsHostClass/JsBridge, CeOp/CustomOperation
├─ 3 Clef.Core-reserved markers   ClefCorePrelude, ClefIntrinsic, ClefAttribute (forbidden in user code)
├─ moved & pruned attributes      hard cutover -> CCS0040 [RemovedAttribute] citing native replacement
├─ closed type/module trait table unknown trait after ':' -> CCS0041 [UnknownTrait]
├─ inline callback parameter      f: inline 'A -> 'B  (replaces [<InlineIfLambda>])
└─ unrecognized [<MyCustomAttr>] in user code:
   ├─ strictly closed table: refuse any unknown attribute outside the 14 recognized ones   (decided)
   └─ or refuse moved/pruned/reserved only, passing unknown custom attributes through for external tools (not chosen)
```

Where each entry comes from: `special-attributes-and-types.md` lines 10–120; sets 74, 146, 160, 164, 172, 180, 189, and 206.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Which `[<...>]` attributes may user code apply? | Strictly the 14 recognized user-usable attributes (closed table); unknown attributes and the 3 `Clef.Core`-reserved markers are refused (decided) | `term.attribute`, `rule.attribute.closed-user-set` |
| What happens when moved or pruned F#/CLR attributes (such as `[<Struct>]`, `[<Measure>]`, `[<AutoOpen>]`, `[<Obsolete>]`) are applied? | Rejected immediately with `CCS0040` (`RemovedAttribute`) citing the native surface where one exists (no dual-syntax deprecation window) | `rule.attribute.removed-hard-cutover` |
| What happens when a `type` or `module` header names an unknown trait after `:`? | Rejected with `CCS0041` (`UnknownTrait`); trait names come from a closed built-in table | `rule.trait.closed-table` |
| What does `[<MustUse>]` check at call sites? | Warns `CCS8900` if a caller discards the returned value without binding it or explicitly passing it to `ignore` | `rule.attribute.must-use` |
| How are inlined callback parameters written without `[<InlineIfLambda>]`? | With the native parameter type form `f: inline 'A -> 'B` | `term.inline-callback-parameter`, `rule.inline-callback.supplied` |

**In a program.**

| Written | Outcome (Option 1: closed 14-attribute table) | Outcome (Option 2: allow unknown custom attributes) |
|---|---|---|
| `[<MustUse("check parse error")>] let parse s = ...` | accepted (`CCS8900` if result discarded) | accepted |
| `let map (f: inline 'a -> 'b) xs = ...` | accepted (inline callback specialization) | accepted |
| `[<Struct>] type P = { X: int }` or `[<AutoOpen>] module M = ...` | refused (`CCS0040`: use `type P : struct` / explicit `open`) | refused (`CCS0040`) |
| `type P : madeUpTrait = { X: int }` | refused (`CCS0041`: unknown trait) | refused (`CCS0041`) |
| `[<MyToolMarker>] let f x = x` | refused (`diag.attribute.unknown`: not in the 14 recognized attributes) | accepted as passthrough metadata |
| `[<ClefIntrinsic("x")>] let f x = x` (outside `Clef.Core`) | refused (reserved for `Clef.Core`) | refused |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Clef has no user-defined CLR `Attribute` subclasses or runtime reflection over custom attributes | sets 28 and 189 |
| Set 103 already rejects implicitly dropped non-unit expressions in sequential expressions (`diag.sequential.value-dropped`); `[<MustUse>]` additionally flags discards across `ignore`-free or call-site boundaries (`CCS8900`) | set 103 and `rule.attribute.must-use` |
| Under Option 2, `diag.attribute.unknown` is narrowed to cover only the 3 `Clef.Core`-reserved markers in user code, and unknown custom `[<...>]` attributes pass through as non-semantic metadata | `special-attributes-and-types.md` |

**Three calls I made.**

1. **Keep the user-usable `[<...>]` attribute vocabulary strictly closed to the 14 recognized attributes (refusing any unknown `[<...>]` in user code).** This was the question of the set, and it is decided so. Because Clef has no CLR `Attribute` classes or runtime reflection, an unrecognized `[<...>]` is almost always a typo (e.g. `[<EntryPonit>]` or `[<NullTerminted>]`), and failing closed catches it immediately.
2. **Enter `CCS0040` and `CCS8900` directly from `special-attributes-and-types.md` lines 22 and 108–111** (reusing `CCS0041` already entered in set 74 for unknown type traits and extending it to module traits here), plus `diag.attribute.unknown` for unrecognized/reserved attribute names.
3. **Enter `f: inline 'A -> 'B` (`term.inline-callback-parameter`) right alongside `[<InlineIfLambda>]`'s removal** so the complete RFC 0008 surface is accounted for.

**The alternative, not chosen.** Refuse moved/pruned attributes (`CCS0040`) and the 3 `Clef.Core`-reserved markers in user code, while permitting arbitrary unknown `[<MyAttr(...)>]` attributes as inert passthrough metadata for external static analyzers or code generators.

**Left to later sets.**

- Formal grammar addition of `'inline' type` inside `gram.function-type` (set 26) for `f: inline 'A -> 'B`. *Settled 2026-12-16 by set 238 (`gram.inline-function-type`, `'inline'?` in `gram.function-type` of set 26, and parameter-only restriction).*

**Found in the chapters, not resolved.**

- **`special-attributes-and-types.md` line 70 still lists `defaultValue` beside `offset(n)`** in the moved-attributes table, whereas set 155 dropped `defaultValue` from Clef under Invariant 8.

:::add{key=sec.modules.attributes kind=section parent=ch.modules after=sec.modules.execution}
# Special attributes and inline callback parameters
The closed user-usable `[<...>]` attribute table, removed-attribute cutover, closed trait table, and `inline` callback parameter types.
:::

:::add{key=term.attribute kind=term parent=sec.modules.attributes forms="attribute,attributes"}
# attribute
A bracketed compile-time annotation `[<Name>]` or `[<Name(...)>]` drawn from Clef's retained attribute vocabulary for boundary wiring, call-site safety (`[<MustUse>]`), entry points (`[<EntryPoint>]`), or computation-expression operations.
:::

:::add{key=term.inline-callback-parameter kind=term parent=sec.modules.attributes after=term.attribute forms="inline callback parameter,inline callback parameters"}
# inline callback parameter
A function parameter annotated with an `inline` function type (`f: inline 'A -> 'B`) requesting call-site specialization and inlining of callback arguments without `[<InlineIfLambda>]`.
:::

:::add{key=diag.CCS0040 kind=diagnostic parent=sec.modules.attributes code=CLEF6003}
# CCS0040
A program applies a moved or pruned F#/CLR attribute (`RemovedAttribute`), citing the native Clef surface where one exists.
:::

:::add{key=diag.CCS8900 kind=diagnostic parent=sec.modules.attributes after=diag.CCS0040 code=CLEF6004}
# CCS8900
A caller discards a return value marked `[<MustUse>]` without binding it or explicitly passing it to `ignore`.
:::

:::add{key=diag.attribute.unknown kind=diagnostic parent=sec.modules.attributes after=diag.CCS8900 code=CLEF6005}
# unrecognized or prelude-reserved attribute
User code applies an attribute outside the 14 recognized user-usable attributes, or applies one of the 3 `Clef.Core`-reserved prelude markers.
:::

:::add{key=rule.attribute.closed-user-set kind=rule parent=sec.modules.attributes keyword="SHALL NOT" binds=term.party.program
       subject=term.attribute raises=diag.attribute.unknown}
User code SHALL NOT apply any [attribute][term.attribute] outside the 14 recognized user-usable attributes (`MustUse`, `EntryPoint`, `FidelityExtern`, `Abi`, `NullTerminated`, `CountedBy`, `Callback`, `JsExtern`, `JsAsync`, `JsExportDefault`, `JsHostClass`, `JsBridge`, `CeOp`, `CustomOperation`), nor apply the 3 `Clef.Core`-reserved markers (`ClefCorePrelude`, `ClefIntrinsic`, `ClefAttribute`).
:::

:::add{key=rule.attribute.removed-hard-cutover kind=rule parent=sec.modules.attributes keyword="SHALL NOT" binds=term.party.program
       subject=term.attribute raises=diag.CCS0040}
A program SHALL NOT apply a moved or pruned F#/CLR [attribute][term.attribute] (such as `[<Struct>]`, `[<Literal>]`, `[<Measure>]`, `[<AutoOpen>]`, `[<Obsolete>]`, `[<InlineIfLambda>]`, or OOP/reflection attributes); Clef enforces a hard cutover with no dual-syntax window.
:::

:::add{key=rule.trait.closed-table kind=rule parent=sec.modules.attributes keyword="SHALL NOT" binds=term.party.program
       subject=term.type-trait raises=diag.CCS0041}
A program SHALL NOT write a [type trait][term.type-trait] or [module trait][term.module-trait] name outside Clef's closed built-in trait table.
:::

:::add{key=rule.attribute.must-use kind=rule parent=sec.modules.attributes keyword="SHOULD NOT" binds=term.party.program
       subject=term.attribute raises=diag.CCS8900}
A program SHOULD NOT discard a value returned from a function or type marked `[<MustUse>]` without binding it or explicitly passing it to `ignore`.
:::

:::add{key=rule.inline-callback.supplied kind=rule parent=sec.modules.attributes keyword=SHALL binds=term.party.implementation
       subject=term.inline-callback-parameter}
The implementation SHALL accept the [inline callback parameter][term.inline-callback-parameter] form `f: inline 'A -> 'B` and specialize call sites with known callback arguments without requiring `[<InlineIfLambda>]`.
:::
