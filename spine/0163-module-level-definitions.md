---
key: spine-0163
title: Spine 163: module-level generalization, left-over type variables, and do
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** a non-generalizable module-level `let` binding that leaves an unfixed type or measure variable after checking the enclosing module is refused and requires an explicit type annotation (Option 1). The project owner's words: "Acutally 1" (correcting an initial "2"). The alternative considered was defaulting left-over module-level type variables to `unit` (and measure variables to `1`) uniformly with set 117. The other calls in this set are proposals in their wording.

The fourth set of the modules layer. Sets 110, 112, 117, and 135 left generalization and left-over type variables at module level, and `namespaces-and-modules.md` lines 450–470 specify module-level `do` statements. Under Sets 37 and 160, module-level declarations check top-to-bottom in strict file order, using `let rec` and `and` for recursive and mutually recursive functions. Ordinary module-level `let` definitions follow the same generalization rules as local `let` definitions (functions and pure values generalize; mutable or effectful values do not), module-level `do expr` requires `unit` (refusing dropped values per set 103), and an unfixed type or measure variable left over on a non-generalizable module-level `let` binding is refused rather than silently defaulted to `unit`.

```
module-level definitions (top-to-bottom; recursive functions use let rec / and per sets 37 and 160)
├─ generalization             same rules as local let (sets 110, 112, 135): functions and pure values generalize
├─ module-level do expr       expr must have unit type (refused with value-dropped otherwise; no warning)
└─ unfixed type variable left over on a non-generalizable module-level let (e.g. let mutable top = None)
   ├─ refused at module level: require an explicit type annotation (matches F# value restriction)  (decided)
   └─ defaulted to unit (and measure 1), uniform with local expressions (set 117)                  (not chosen)
```

Where each entry comes from: `namespaces-and-modules.md`, "Function and Value Definitions in Modules" and "`do` statements in Modules" (lines 235–260 and 450–470); `inference-constraint-solving.md`, "Generalization"; sets 31, 37, 103, 110, 112, 117, 135, and 160.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| How are module-level `let` definitions generalized? | By the same generalization rules as local `let` definitions (sets 110, 112, 135): functions and pure values generalize; mutable or effectful values do not | `rule.module.let.generalization` |
| What type must a module-level `do expr` have? | `unit`; a non-`unit` expression is refused (`diag.sequential.value-dropped`, matching sets 31 and 103) | `rule.module.do.unit-type` |
| What happens to an unfixed type variable left over on a non-generalizable module-level `let` (such as `let mutable top = None`)? | Refused at module level: the program must write an explicit type annotation (exception to set 117's local `unit` defaulting). The question of the set | `rule.module.let.no-left-over-type` |

**In a program.** I ran the F# column for the left-over variable cases (also recorded in set 117).

| Written (at module level) | Gives | F# |
|---|---|---|
| `let id x = x` | generalized to `'a -> 'a` | the same |
| `let empty = Empty` | generalized to `List<'a>` (pure value, set 112) | the same |
| `let empty<'T> : List<'T> = Empty` | accepted (pure value with explicit list, set 135) | the same |
| `let mutable top : Option<int> = None` | accepted: type is fixed to `Option<int>` | the same |
| `let mutable top = None` (nothing in the module fixes `'a`) | refused under Option 1: unfixed type variable at module level | refused ("Value restriction") |
| `let mutable top = None` then `do (top <- Some 42)` in the same module | accepted: later use in the same module fixes `top` to `Option<int>` | accepted |
| `do init ()` (where `init : unit -> unit`) | accepted | accepted |
| `do 42` | refused (`diag.sequential.value-dropped`) | warning (`FS0020`) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Inside a function body, `let mutable last = None in ()` still defaults to `Option<unit>` because nothing outside the function can ever observe `last` | set 117, `rule.unification.left-over` |
| At module level under Option 1, a later file can never trip over a silently-defaulted `Option<unit>` exported from an earlier file | `rule.module.let.no-left-over-type` (recorded as an exception to `rule.unification.left-over`) |
| Recursive and mutually recursive module-level functions use `let rec` and `and` in strict top-to-bottom order | sets 37 and 160 |
| Pure module-level `let` bindings (`let empty = Empty`, `let id x = x`) are generalized and never hit `rule.module.let.no-left-over-type` | `rule.module.let.generalization` and sets 110 and 112 |

**Four calls I made.**

1. **Refuse left-over unfixed type variables on non-generalizable module-level `let` bindings (`let mutable top = None`).** This is the question of the set (left open by set 117 line 68). Set 117 justified defaulting `let mutable last = None in ()` to `unit` because "no program can tell which type was taken". At module level, later files *can* use `top` — silently fixing `top` to `Option<unit>` in File A would cause a baffling `unit` vs `int` mismatch when File B writes `top <- Some 42`.
2. **Require `unit` as an error on module-level `do expr` (`diag.sequential.value-dropped`),** rather than F#'s warning (`namespaces-and-modules.md` line 459), staying consistent with set 103.
3. **Reuse expression-level generalization rules unchanged at module level** (sets 110, 112, 135): no separate F# "type function" exception for effectful module-level `let f<'T> = ...` (already refused in set 135).
4. **One diagnostic with a name and no code,** for a left-over unfixed type or measure variable on a non-generalizable module-level `let` binding.

**The alternative.** Keep Set 117 uniform everywhere (including at module level): `let mutable top = None` silently becomes `Option<unit>` (and a left-over measure variable becomes `1`), with zero exception to `rule.unification.left-over`.

**Left to later sets.**

- Initialization order of module-level `do` statements and effectful module-level `let` bindings across files in `sources` order (startup phase, set 8).
- Whether `let literal` (`binding-mod` in `namespaces-and-modules.md` line 67) is entered as a module-level constant binding form.

**Found in the chapters, not resolved.**

- **`namespaces-and-modules.md` line 459 makes non-`unit` `do expr` a warning** (inherited F# rule), conflicting with set 103's decision that dropped non-`unit` values are errors.
- **`namespaces-and-modules.md` line 260 still mentions F# "type functions"** (effectful value definitions with explicit type parameters), which set 135 already refused.
- **`inference-constraint-solving.md` lines 643–668 describe the value restriction at module level** ("Computed functions such as `Seq.map id >> Seq.length` are not generalizable"), matching Option 1.

:::add{key=diag.module.unresolved-type-variable kind=diagnostic parent=sec.modules.definitions after=diag.module.measure-or-dimension-position code=CLEF6009}
# unresolved type or measure variable at module level
A non-generalizable module-level `let` binding leaves a type or measure variable unfixed after checking the enclosing module.
:::

:::add{key=rule.module.let.generalization kind=rule parent=sec.modules.definitions keyword=SHALL binds=term.party.implementation
       subject=term.generalization}
For a `let` definition in a [module][term.module], the implementation SHALL apply the same [generalization][term.generalization] rules as for a local [definition expression][term.expression.definition].
:::

:::add{key=rule.module.do.unit-type kind=rule parent=sec.modules.definitions keyword="SHALL NOT" binds=term.party.program
       subject=term.module raises=diag.sequential.value-dropped}
A program SHALL NOT write a module-level `do` statement whose expression does not have the [unit type][term.type.static.unit].
:::

:::add{key=rule.module.let.no-left-over-type kind=rule parent=sec.modules.definitions keyword="SHALL NOT" binds=term.party.program
       subject=term.module raises=diag.module.unresolved-type-variable}
A program SHALL NOT leave an unfixed [type variable][term.type.static.variable] or [measure variable][term.measure.variable] on a non-generalizable [module-level][term.position.module-level] `let` binding after checking the enclosing [module][term.module].
:::

:::relate{from=rule.module.let.no-left-over-type kind=exception_to to=rule.unification.left-over}
:::
