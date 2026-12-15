---
key: spine-0160
title: Spine 160: modules, strict file order, and open
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** source files compile in strict project `sources` order and top-to-bottom within each file; mutual references between sibling modules use `and` (`module A = ... and B = ...`), and `module rec` is not in the language (already settled on 2026-12-12 in set 37 under Invariant 8). The project owner's words: "I dont get it, didnt we already settle on this? We compile in a strict file order. We can use `and` to allow recursive refs. I dont remember if we allowed module rec or not." The set was first drafted with order-independent dependency analysis (from `namespaces-and-modules.md`) and rewritten the same day to match strict file order and set 37. The other calls in this set are proposals in their wording.

The first set of the modules layer, opening `ch.modules`. Earlier sets left module-level structure, `open`, module traits (`requireQualifiedAccess`), and where `measure` and `dimension` definitions live. Clef drops CLR `namespace` and `[<AutoOpen>]` completely: modules are the sole top-level organizational unit (`module A.B.C` and nested `module M = ...`). Source files compile in strict project `sources` order (and top-to-bottom within each file); multiple files in that order may contribute to the same module path (later files seeing earlier files' contributions), sibling modules in a file may reference each other via `module A = ... and B = ...` (set 37), `open M` imports an earlier module's accessible names explicitly (refused if `M` carries `requireQualifiedAccess`), and `module G = Geometry` defines a local private alias.

```
module                       sole top-level organizational unit (no namespace, no AutoOpen, no module rec)
├─ strict file order         source files compile in project sources order, top-to-bottom in each file (decided)
├─ sibling mutual modules    module A = ... and B = ...        (set 37 + decided)
├─ top-level file module     module A.B.C                      later files may contribute to the same module path
├─ nested module             module M = ...                    may carry module traits after ':'
├─ import declaration        open M                            imports accessible names; refused if M has requireQualifiedAccess
├─ module abbreviation       module G = Geometry               local private alias for a module
└─ module-level items        let, let rec ... and ..., type ... and ..., dimension, measure, require, prove, nested module, open
```

Where each entry comes from: the decision and set 37; `namespaces-and-modules.md` lines 8–190 and 472–538 (where compatible); `units-of-measure.md` ("Measure Definitions"); sets 1, 12, 28, 37, 46, 74, 127, and 128.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is the top-level organizational unit in Clef? | A module (`module A.B.C` or nested `module M = ...`); Clef has no `namespace`, no `[<AutoOpen>]`, and no `module rec` (set 37) | `term.module` |
| In what order are source files and declarations checked? | Strict project `sources` file order and top-to-bottom within each file; later files and declarations see earlier ones (decided) | `rule.module.strict-file-order` |
| How do sibling modules refer to each other mutually? | Joined by `and`: `module A = ... and B = ...` (set 37, decided) | `rule.module.and-mutual` |
| May a later source file contribute declarations to the same module path? | Yes: contributions to the same module path merge in file order; duplicate value, function, type, or nested-module names in one module path are refused | `rule.module.open-across-files`, `rule.module.no-duplicate-declaration` |
| How are another module's names brought into unqualified scope? | Explicitly via `open M` (`term.module.import`); refused if `M` carries the `requireQualifiedAccess` module trait | `rule.module.open.imports`, `rule.module.require-qualified-access.no-open` |
| What does `module G = Geometry` do? | Defines a local private alias `G` for `Geometry` within the enclosing module | `term.module.abbreviation`, `rule.module.abbreviation.local-alias` |
| Where may `dimension` and `measure` definitions be written? | At module-level declaration position (and in signatures) | `rule.module.dimension-and-measure-placement` |

**In a program.** File A precedes File B, which precedes File C, in the project's `sources` order.

```clef
// File A
module MyCompany.Math
dimension Length
measure m : Length
let origin = 0.0<m>

// File B (after File A in sources)
module MyCompany.Math
let shift (x: float<m>) = x + origin   // sees File A's m and origin

// File C (after File B in sources)
module MyCompany.App
module M = MyCompany.Math
let p = M.shift 3.0<m>
```

| Written | Gives |
|---|---|
| File B (after File A) declaring `module MyCompany.Math` and using File A's `origin` | accepted: merged in strict `sources` file order |
| File A using `shift` defined later in File B | refused: strict file order (File A precedes File B) |
| `module Part1 = let f () = Part2.g () and Part2 = let g () = 1` | accepted: sibling modules joined by `and` (set 37) |
| `module Part1 = let f () = Part2.g ()` followed by separate `module Part2 = ...` (no `and`) | refused: `Part2` is not yet in scope |
| Two files in `module MyCompany.Math` both defining `let x = 1` | refused: duplicate declaration `x` in `MyCompany.Math` |
| `module M : requireQualifiedAccess = ...` followed by `open M` | refused: `M` carries `requireQualifiedAccess` |
| `let f x = dimension D in x` | refused: `dimension` and `measure` definitions belong at module level, not inside expressions |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `namespace`, `[<AutoOpen>]`, and `module rec` are not in Clef and get no term, rule, or diagnostic | Invariant 8 and set 37 |
| `dimension` and `measure` remain contextual keywords recognized only at module/signature declaration head position and in `<...>` generic parameter lists (sets 127, 128, 132) | `rule.module.dimension-and-measure-placement` |
| `let rec ... and ...`, `type ... and ...`, and `module ... and ...` all follow one uniform mechanism for mutual recursion within a file | set 37 `rule.and.same-category` and `rule.module.and-mutual` |
| `requireQualifiedAccess` works as both a type trait (sets 74 and 138) and a module trait (this set) | `term.module-trait.require-qualified-access` |

**Five calls I made.**

1. **Strict project `sources` file order, top-to-bottom within each file, `and` for mutually recursive sibling modules, and no `module rec`.** Settled by the project owner and set 37.
2. **Keep open multi-file module contributions in strict file order:** a later file may contribute to `module MyCompany.Math` and see earlier files' contributions (while never reaching forward into later files).
3. **Enter `dimension` and `measure` module-level placement here,** resolving the open item left by sets 127, 128, and 132.
4. **Enter `term.module-trait` and `term.module-trait.require-qualified-access` here,** paralleling `term.type-trait` (set 74).
5. **Three diagnostics with names and no codes,** for duplicate declarations in one module path, opening a `requireQualifiedAccess` module, and writing a `dimension`/`measure` definition outside module/signature position.

**The alternative, not chosen.** Order-independent mutual visibility across files and modules by syntactic dependency analysis without a file-order list or `and` (as in `namespaces-and-modules.md`).

**Left to later sets.**

- Generalization and left-over type variables at module level, and module-level `do` statements.
- Remaining module traits (`ceBuilder`, `ceFlatYield`, `ceImplicitYield`, `ceAsync`, `ceSeq`, `ceExtends`, `ceExtension`, `interpolatedHandler`, `gradeZero`), with computation expressions and grades.
- Qualified name resolution when a type and a module share a name in the same parent module.

**Found in the chapters, not resolved.**

- **`namespaces-and-modules.md` differs from set 37 and this decision.** Lines 18–26 and 113–115 claim order-independent cross-file and cross-module resolution with "no `let rec`, no `and` for grouping mutual definitions, and no `module rec`". By set 37 and this decision, Clef compiles in strict file order, keeps `let rec` and `and` (including `module A = ... and B = ...`), and has no `module rec`.
- **Lines 474–504 still mention "namespace declaration groups" in inherited F# prose**, contradicting line 10 ("Clef has no `namespace` keyword or CLR namespace construct").

:::add{key=ch.modules kind=chapter after=ch.expressions}
# Modules
How declarations are grouped across files, imported, sealed, and given visibility.
:::

:::add{key=sec.modules.definitions kind=section parent=ch.modules}
# Module definitions and imports
Modules, strict file order, `open`, module abbreviations, and module traits.
:::

:::add{key=term.module kind=term parent=sec.modules.definitions forms="module,modules"}
# module
A named collection of declarations (values, functions, types, dimensions, measures, contracts, and nested modules), declared at the top of a [source file][term.file-kind.source.source] as `module A.B.C` or nested as `module M = ...`.
:::

:::add{key=term.module.import kind=term parent=term.module forms="import declaration,import declarations"}
# import declaration
A declaration `open M` inside a [module][term.module] that brings the accessible names of `M` into unqualified [scope][term.scope].
:::

:::add{key=term.module.abbreviation kind=term parent=term.module after=term.module.import forms="module abbreviation,module abbreviations"}
# module abbreviation
A local private alias `module G = A.B` inside a [module][term.module] that names another module without re-exporting it.
:::

:::add{key=term.module-trait kind=term parent=sec.modules.definitions after=term.module forms="module trait,module traits"}
# module trait
A `camelCase` name written after `:` in the header of a [module][term.module] stating a property of that module.
:::

:::add{key=term.module-trait.require-qualified-access kind=term parent=term.module-trait forms="requireQualifiedAccess module trait"}
# requireQualifiedAccess module trait
The [module trait][term.module-trait] `requireQualifiedAccess`, forbidding [import declarations][term.module.import] (`open`) targeting that [module][term.module].
:::

:::add{key=diag.module.duplicate-declaration kind=diagnostic parent=sec.modules.definitions code=CLEF6006}
# duplicate declaration in a module
Two declarations in the same module path define the same value, function, type, or nested module name.
:::

:::add{key=diag.module.open-require-qualified kind=diagnostic parent=sec.modules.definitions after=diag.module.duplicate-declaration code=CLEF6008}
# open on a requireQualifiedAccess module
An `open` import declaration names a module carrying the `requireQualifiedAccess` module trait.
:::

:::add{key=diag.module.measure-or-dimension-position kind=diagnostic parent=sec.modules.definitions after=diag.module.open-require-qualified code=CLEF6007}
# dimension or measure definition outside module level
A `dimension` or `measure` definition appears outside module-level or signature declaration position.
:::

:::add{key=rule.module.strict-file-order kind=rule parent=sec.modules.definitions keyword=SHALL binds=term.party.implementation
       subject=term.module outcome=term.scope}
The implementation SHALL check [source files][term.file-kind.source.source] in the strict order listed by the [project][term.party.project] and check declarations top-to-bottom within each file, placing only earlier declarations (and declarations joined by `and`) in [scope][term.scope].
:::

:::add{key=rule.module.and-mutual kind=rule parent=sec.modules.definitions keyword=SHALL binds=term.party.implementation
       subject=term.module outcome=term.scope}
Where sibling [modules][term.module] are joined by `and` (`module A = ... and B = ...`), the implementation SHALL place those modules in mutual [scope][term.scope] within each other's bodies.
:::

:::add{key=rule.module.open-across-files kind=rule parent=sec.modules.definitions keyword=SHALL binds=term.party.implementation
       subject=term.module}
Where a later [source file][term.file-kind.source.source] names the same [module][term.module] path as an earlier source file, the implementation SHALL merge its contributions into that module environment in file order.
:::

:::add{key=rule.module.no-duplicate-declaration kind=rule parent=sec.modules.definitions keyword="SHALL NOT" binds=term.party.program
       subject=term.module raises=diag.module.duplicate-declaration}
A program SHALL NOT define two values, functions, [type definitions][term.type.definition], or nested modules with the same name in one [module][term.module] path.
:::

:::add{key=rule.module.open.imports kind=rule parent=sec.modules.definitions keyword=SHALL binds=term.party.implementation
       subject=term.module.import outcome=term.scope}
Where an [import declaration][term.module.import] `open M` appears in a [module][term.module], the implementation SHALL bring the accessible declarations of `M` into unqualified [scope][term.scope] from that point onward within the enclosing module.
:::

:::add{key=rule.module.require-qualified-access.no-open kind=rule parent=sec.modules.definitions keyword="SHALL NOT" binds=term.party.program
       subject=term.module-trait.require-qualified-access raises=diag.module.open-require-qualified}
A program SHALL NOT write an [import declaration][term.module.import] `open M` naming a [module][term.module] that carries the [requireQualifiedAccess module trait][term.module-trait.require-qualified-access].
:::

:::add{key=rule.module.abbreviation.local-alias kind=rule parent=sec.modules.definitions keyword=SHALL binds=term.party.implementation
       subject=term.module.abbreviation outcome=term.scope}
Where a [module abbreviation][term.module.abbreviation] `module G = M` appears in a [module][term.module], the implementation SHALL bind `G` as a local private alias for `M` visible only inside that enclosing module from that point onward.
:::

:::add{key=rule.module.dimension-and-measure-placement kind=rule parent=sec.modules.definitions keyword="SHALL NOT" binds=term.party.program
       subject=term.module raises=diag.module.measure-or-dimension-position}
A program SHALL NOT write a [dimension definition][term.dimension.definition] or [measure definition][term.measure.definition] outside [module-level][term.position.module-level] or [signature][term.position.signature] declaration position.
:::
