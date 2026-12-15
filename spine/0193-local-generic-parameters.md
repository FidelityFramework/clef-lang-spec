---
key: spine-0193
title: Spine 193: explicit generic parameter lists on local let bindings
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** explicit generic parameter lists (`let id<'a> (x: 'a) = x`) are allowed on local `let` bindings inside expressions, under the same completeness (set 120) and purity (set 135) rules as module-level definitions. The project owner's words: "1". The alternative considered was restricting explicit generic parameter lists to module-level and member definitions only. Set 120 is updated the same day. The other calls in this set are proposals in their wording.

Closes the unconfirmed side-call left in set 120 (`0120-listed-generic-parameters.md`, line 12 and call 2). Set 120 decided that whenever a definition writes an explicit generic parameter list (`let id<'a> (x: 'a) = x`), the list is complete in both parameters and constraints, and set 135 decided that an explicit list on a parameterless value (`let empty<'T> = Empty`) is allowed when pure or a function expression. Set 120 call 2 then allowed explicit `<'T>` parameter lists on **any** `let` definition — including local `let` bindings inside expressions (`let outer () = let id<'a> (x: 'a) = x in id 1`) — whereas F# (`FS0670`) and the inherited `expressions.md` line 2160 restrict explicit generic parameter lists to module-level and member definitions only.

```
explicit generic parameter list  let f<'a, ...> ... = e
├─ at module level / on a member                    accepted (sets 120, 135, 146, 163)
└─ on a local 'let' inside an expression            let outer () = let id<'a> (x: 'a) = x in id 1
   ├─ allowed, under the same completeness & purity rules as module-level 'let'        (decided)
   │  (confirms set 120 call 2; no artificial split between local and module-level 'let')
   └─ or refused (module-level & member bindings only; matches F# FS0670 & expressions.md line 2160) (not chosen)
```

Where each entry comes from: `expressions.md` line 2160; sets 27, 35, 110, 120, 135, 146, and 163.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| May a local `let` binding inside an expression write an explicit generic parameter list (`let id<'a> (x: 'a) = x`)? | Yes, under the exact same completeness (set 120), purity (set 135), and generalization (set 110) rules as a module-level definition (decided) | `rule.generic-parameter.list.local-allowed` |

**In a program.** I verified the F# column against set 120's recorded run (`FS0670`).

| Written | Gives (Option 1: allowed locally) | Gives (Option 2: module/member only) | F# |
|---|---|---|---|
| `let outer () = let id<'a> (x: 'a) = x in (id 1, id "hi")` | `unit -> int * string` | refused (explicit generic list on local `let`) | refused (`FS0670`) |
| `let outer () = let sqr<measure 'u> (x: float<'u>) = x * x in sqr 3.0<m>` | `unit -> float<m^2>` | refused | refused (`FS0670`) |
| `let outer () = let id (x: 'a) = x in (id 1, id "hi")` | `unit -> int * string` (implicit generalization, set 110) | `unit -> int * string` | accepted |
| `let outer () = let empty<'T> : List<'T> = Empty in empty` | accepted (pure value, set 135) | refused | refused (`FS0670`) |
| `let outer () = let f<'T> (x: 'T) y = x in f 1 2` | refused (`y` is an unlisted generic parameter, set 120) | refused | refused (`FS0670`) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| A local `let` with an explicit generic list still obeys completeness in parameters and constraints (set 120) and purity for parameterless bindings (set 135) | `rule.generic-parameter.list.local-allowed` and sets 120, 135 |
| Local `let` bindings can state explicit dimension/measure/closed-set bounds (e.g. `let helper<measure 'L : Length> ...`) without hoisting helpers to module scope | `rule.generic-parameter.list.local-allowed` and sets 128, 132, 150 |
| Clef's monomorphization compiles local generic bindings identically to module-level generic bindings (no CLR IL local-method limitation) | Clef has no CLR runtime generics |

**Two calls I made.**

1. **Confirm set 120 call 2: allow explicit generic parameter lists on local `let` bindings inside expressions.** This was the question of the set, and it is decided so. F#'s restriction (`FS0670`) exists because CLR IL cannot emit generic local closures directly; Clef monomorphizes all generics at compile time and already allows implicit local polymorphism (set 110), so banning `<'a>` locally would be an arbitrary syntactic cliff that forces programmers to hoist local helpers with explicit measure or closed-set bounds to module level.
2. **No new diagnostic needed under Option 1.** If Option 2 is chosen, this set is rewritten as a `program` `SHALL NOT` rule with a diagnostic refusing explicit generic parameter lists on local `let` bindings.

**The alternative, not chosen.** Restrict explicit generic parameter lists (`let f<'a> ...`) to module-level definitions and type members only (matching F# `FS0670` and inherited `expressions.md` line 2160). Local `let` bindings inside expressions would still generalize implicitly (set 110), but any binding needing explicit parameter order, dimension bounds, or closed-set constraints would have to be written at module level.

**Left to later sets.**

- Formal grammar production for `let` bindings showing where `<typar-defns>` sits (with the full expression grammar).

**Found in the chapters, not resolved.**

- **Inherited `expressions.md` line 2160** states "Function and value definitions in expressions may not define explicit generic parameters" with the F# example `let f<'T> (x:'T) = x in f 3`, whereas no Clef-authored chapter gives a reason to impose that CLR-inherited restriction.

:::add{key=rule.generic-parameter.list.local-allowed kind=rule parent=sec.types.generic-parameters keyword=MAY binds=term.party.program
       subject=term.generic-parameter outcome=term.expression.definition}
A program MAY write an explicit list of [generic parameters][term.generic-parameter] on a local [definition expression][term.expression.definition] inside an expression, subject to the same completeness, purity, and [generalization][term.generalization] rules as a module-level definition.
:::
