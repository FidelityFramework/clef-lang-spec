---
key: spine-0119
title: Spine 119: a type variable a program names
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** in `let f (x: 'a) = x + 1`, where the body makes `'a` an integer, the program is refused. The project owner's words: "Yes, refused". The alternative considered was that it is accepted as `int -> int`. The other calls in this set are proposals in their wording.

The ninetieth set of the expression layer, and the tenth on inference. Set 118 left a type variable with a name in an annotation: `let f (x: 'a) = …`. Set 26 says how one is written, and no set says what the program has said by writing it.

```
a type variable or measure variable that a program writes
├─ with no name     _       a type not yet fixed; unification fixes it, or it is generalized      (sets 26, 115)
└─ with a name      'a      every use of the name in one definition is the same variable
   ├─ let pair (x: 'a) (y: 'a) = (x, y)      'a -> 'a -> 'a * 'a
   └─ let f (x: 'a) = x + 1                  the body makes 'a an integer
      ├─ refused: a name says "any type", and nothing may fix it                  (decided)
      └─ accepted as int -> int: a name is only a name for a type not yet fixed   (not chosen; F#, with a warning)
```

Where each entry comes from: `types-and-type-constraints.md`, "Type Variables and Definition Sites"; `closed-set-type-constraints.md` §2.1, which calls `'ident` a "named rigid type variable"; sets 26, 110, 113, 114 and 115.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Are two uses of `'a` in one definition the same type? | Yes | `rule.type-variable.named.one-variable` |
| Which definition does a name belong to? | The outermost that writes it in its own parameters or result annotation; where none does, the innermost around it | the same rule |
| May the rest of the definition fix a named variable? | No. The program is refused (decided) | `rule.type-variable.named.not-fixed` |
| What does a named variable become? | A generic parameter, by the rules that make any type variable one | sets 110, 112 and 114. No rule here |

**In a program.** I ran the F# column, apart from the rows marked.

| Written | Gives | F# |
|---|---|---|
| `let pair (x: 'a) (y: 'a) = (x, y)` | `'a -> 'a -> 'a * 'a` | the same |
| `let f (x: 'a) = x + 1` | refused: `'a` would be an integer | `int -> int`, with the warning "This construct causes code to be less generic than indicated by the type annotations" |
| `let two (x: 'a) (y: 'b) = (x = y)` | refused: `'a` and `'b` would be one type | `'b -> 'b -> bool`, with the same warning |
| `let same (a: 'a) (b: 'a) = a = b` | accepted. `'a` has an equality constraint, found as any is (set 113) | the same |
| `let nest (x: 'a) = (let g (y: 'a) = (x, y) in g x)` | `'a -> 'a * 'a`: the `'a` of `g` is that of `nest` | the same |
| `let outer () = (let id1 (x: 'a) = x in let id2 (y: 'a) = y in (id1 1, id2 "s"))` | `unit -> int * string`: `id1` and `id2` each have their own | the same |
| `let ann x = (x : 'a)` | `'a -> 'a` | the same |
| `let sqr (x: float<'u>) = x * x` | `float<'u> -> float<'u^2>` | not run with a name |
| `let double (x: 'a) = x + x` | refused: set 111 would make `'a` of the integer kind | not run |
| `let f (x: float<'u>) = x + 1.0<m>` | refused: `'u` would be `m` | not run |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| A program can require that a definition is generic, and is told where it is not | `rule.type-variable.named.not-fixed` |
| A name ties two types together only where they may be any type | the same. `_` ties nothing: each `_` is its own variable (set 26) |
| A constraint on a named variable is still found by the implementation | set 113 speaks of any type variable that generalization makes a generic parameter |
| A named variable is instantiated at each use of the definition, as any generic parameter is | set 110 |

**Five calls I made.**

1. **Refused.** This was the question of the set, and it is decided so. F# accepts, and has to warn, because the program wrote "any type" and got one type. The spine has refusals and no warnings.
2. **No new term.** A named variable that nothing may fix, and that generalization makes a generic parameter, is what the chapters call "rigid". The set needs the two rules and not the word.
3. **Which definition a name belongs to** is given as one sentence of the first rule. It gives what F# gave on the five rows I ran that turn on it.
4. **Constraints are still found.** In `same` the program writes `'a` and no constraint, and the equality constraint is inferred. F# does the same for a name in an annotation.
5. **The mismatch diagnostic, `CCS8003`.** The chapters name no code for a named variable that is fixed.

**The alternative.** Accepted: a name is only a name, as `_` is, but two uses of it are one type. `let f (x: 'a) = x + 1` is then `int -> int`, and nothing is said. That is OCaml's rule.

**Left to later sets.**

- Generic parameters a program lists on a function, `let id<'a> (x: 'a) = x`, and how a program writes a constraint there.
- A named variable that is not in the type of the definition it belongs to: `let f () = ignore (Empty : List<'a>)`.
- A named variable in a definition that is not generalized, such as one whose defining expression is not pure (set 112).
- A named variable written where no definition is around it.

**Found in the chapters, not resolved.**

- **Clef's own chapter calls a named variable rigid.** `closed-set-type-constraints.md` line 69, in its grammar: "`'\'' ident` -- named rigid type variable". Line 120 requires one in a closed-set constraint to be "bound in an enclosing or same-declaration `<...>` list".
- **The inherited chapter calls a variable rigid only where it is listed.** `types-and-type-constraints.md`, "Type Variables and Definition Sites": "Type variables may also refer to explicit type parameter definitions, in which case the type variable is said to be _rigid_".
- **F# has both behaviours.** A name in an annotation alone may be fixed, with a warning. A name listed in `<...>` may not: `let f2<'a> (x: 'a) = x + 1` is an error. There even a constraint must be written: `let same2<'a> (a: 'a) (b: 'a) = a = b` is the error "A type parameter is missing a constraint 'when 'a: equality'". I ran both.
- **No chapter says which definition a name in an annotation belongs to.** I searched every chapter for "scope of" beside "type variable", "implicitly scoped" and "less generic".

:::add{key=rule.type-variable.named.one-variable kind=rule parent=sec.types.generic-parameters keyword=SHALL binds=term.party.implementation
       subject=term.type.static.variable}
The implementation SHALL take every use of one name for a [type variable][term.type.static.variable] or a [measure variable][term.measure.variable], within the [definition expression][term.expression.definition] that the name belongs to, as the same variable; a name belongs to the outermost definition expression that writes it in its own parameters or result annotation and, where none does, to the innermost definition expression around it.
:::

:::add{key=rule.type-variable.named.not-fixed kind=rule parent=sec.types.generic-parameters keyword="SHALL NOT" binds=term.party.program
       subject=term.type.static.variable raises=diag.CCS8003}
A program SHALL NOT write a definition in which a rule requires a [type variable][term.type.static.variable] or a [measure variable][term.measure.variable] that the program writes with a name to be the same as any type or measure but itself.
:::

:::relate{from=rule.type-variable.named.not-fixed kind=exception_to to=rule.unification.makes-same}
:::
