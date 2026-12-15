---
key: spine-0135
title: Spine 135: a list of generic parameters on a value with no parameters
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** a definition with no parameters may write a list of generic parameters only where its defining expression is pure or is a function expression; an effectful body is refused. The project owner's words: "Allowed only when pure or a function expression". The alternatives considered were F#'s effectful "type function" and functions only. The other calls in this set are proposals in their wording.

The hundred-and-sixth set of the expression layer. Set 112 decided that a value with no parameters (`let empty = Empty`) is generalized wherever its defining expression is pure or is a function expression. Set 120 entered an explicit list of generic parameters (`let id<'a> (x: 'a) = x`), and left a list on a definition with no parameters: `let empty<'T> : List<'T> = Empty`. In F#, `let r<'T> = e` is allowed even when `e` has side effects, because F# silently turns it into a function taking `unit` and re-runs `e` on every reference. This set follows set 112's purity rule instead.

```
let x<'T> = e                                        a definition with no parameters that lists generic parameters
├─ e is pure, or a function expression               let empty<'T> : List<'T> = Empty
│  │                                                 let zero<measure 'U> : float<'U> = 0.0<_>
│  └─ accepted; type application empty<int> works    (decided; sets 120 and 122)
└─ e has an effect                                   let r<'T> = (count <- count + 1; Empty : List<'T>)
   ├─ refused: matches set 112 (write let r<'T> () = ... if it runs on each call)       (decided)
   └─ or accepted as a hidden unit function, re-run at each use (F#'s "type function")  (not chosen)
```

Where each entry comes from: `namespaces-and-modules.md`, "Type Function Definitions in Modules"; `namespace-and-module-signatures.md`, "Signature Conformance for Type Functions"; sets 31, 112, 120 and 122.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| May a definition with no parameters write a list of generic parameters? | Yes, where it binds a single name and its defining expression is pure or is a function expression (decided) | `rule.generic-parameter.list.on-pure-value` |
| May it do so where its defining expression has an effect? | No, refused (decided) | `rule.generic-parameter.list.value-must-be-pure` |
| Do the list and type-application rules apply to it? | Yes: complete list, written constraints, and `empty<int>` | sets 120 and 122 |

**In a program.**

| Written | Gives |
|---|---|
| `let empty<'T> : List<'T> = Empty` | accepted. `empty<int>` is `Empty` of type `List<int>`, and `1 :: empty` works with `'T` found as `int` |
| `let zero<measure 'U> : float<'U> = 0.0<_>` | accepted. `zero<m>` is `0.0<m>`, `zero<km>` is `0.0<km>` |
| `let idFn<'T> : 'T -> 'T = fun x -> x` | accepted: a function expression. `idFn<int> 3` is `3` |
| `let eqEmpty<'T when 'T : equality> : List<'T> = Empty` | accepted. `eqEmpty<int>` accepted; `eqEmpty<int -> int>` refused (set 113) |
| `let both<'T> : 'T -> 'T = id >> id` | accepted: `id >> id` is pure (set 112) |
| `let r<'T> = (count <- count + 1; Empty : List<'T>)` | refused: the defining expression has an effect (write `let r<'T> () = ...`) |
| `let mutable bad<'T> : Option<'T> = None` | refused: making mutable storage is an effect (sets 40 and 112) |
| `let bad2<'T> = (Empty : List<'T>, Empty : List<'U>)` | refused: `'U` is not listed (set 120) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Mentioning a value's name never runs hidden side effects | `rule.generic-parameter.list.value-must-be-pure`: only pure expressions and function expressions are allowed |
| Whether `empty<int>` is evaluated once or at each use cannot be observed | its defining expression is pure (set 31), just as in set 112 |
| `empty<int>` and `zero<m>` are valid type applications | set 122: `empty` and `zero` list their generic parameters |
| A program that wants a fresh effectful computation per call writes `let r<'T> () = ...` | that is a function definition with a `unit` parameter, covered by set 120 |

**Five calls I made.**

1. **Allowed only where the defining expression is pure or is a function expression.** This was the question of the set, and it is decided so. Set 112 already chose purity as the boundary for generalizing values. Allowing effects here (F#'s "type function") would mean `let x1 = r<int>` silently runs side effects on a bare value reference, breaking the rule that evaluating a value name has no effect.
2. **No new term ("type function").** Under the purity rule, `let empty<'T> = Empty` is just a generic value that writes its parameter list — not a hidden `unit -> ...` function. By invariant 8, a concept Clef does not have gets no term.
3. **Single-name binding only.** `let empty<'T> = Empty` names one binding; a tuple pattern like `let (a, b)<'T> = ...` has no place for the list.
4. **Same scope rule as set 120.** Set 120's open call (whether a list may appear inside an expression as well as at module level) applies equally here.
5. **One diagnostic with a name and no code,** for a value with a parameter list whose defining expression has an effect.

**The alternatives.**
- **F#'s "type function" (the inherited chapter's rule):** allow `let r<'T> = e` even when `e` has effects, elaborating it as `let r<'T> () = e` and re-running `e` at every use.
- **Functions only:** refuse a generic parameter list on any definition with no parameters (`let empty<'T> = Empty` refused; write `let empty<'T> () = Empty` or omit `<'T>`).

**Left to later sets.**

- `sizeof<'T>`, which the chapter lists as an example of a value with a type parameter.
- Where a definition with a generic parameter list may appear (module level only vs inside expressions, carried from set 120).

**Found in the chapters, not resolved.**

- **The inherited section allows effects and elaborates to a `unit` function.** `namespaces-and-modules.md`, "Type Function Definitions in Modules", lines 407–437: "However, type functions may still perform computations" with the example `let r<'T> = (count <- count + 1); ref ([] : 'T list)` where each reference increments `count`, and "The elaborated form of a type function is that of a function definition that takes one argument of type `unit`."
- **The same section has a Clef note** (line 394): "`typeof<'T>` is not available in Clef because there is no runtime type system. ... Use `sizeof<'T>` for size queries."
- **The inherited section forbids local type functions** (line 404): "Type functions may not be defined inside types, expressions, or computation expressions."

:::add{key=diag.generic-parameter.value-not-pure kind=diagnostic parent=sec.types.generic-parameters after=diag.generic-parameter.constraint-not-written code=CLEF3029}
# listed generic parameters on a value with an effect
A definition with no parameters lists generic parameters, and its defining expression is neither pure nor a function expression.
:::

:::add{key=rule.generic-parameter.list.on-pure-value kind=rule parent=sec.types.generic-parameters keyword=MAY binds=term.party.program
       subject=term.generic-parameter cond=term.pure}
A program MAY write a list of [generic parameters][term.generic-parameter] on a [definition expression][term.expression.definition] that binds a single name with no parameters, `let x<'T> = e`, where `e` is [pure][term.pure] or is a [function expression][term.expression.function].
:::

:::add{key=rule.generic-parameter.list.value-must-be-pure kind=rule parent=sec.types.generic-parameters keyword="SHALL NOT" binds=term.party.program
       subject=term.generic-parameter raises=diag.generic-parameter.value-not-pure}
A program SHALL NOT write a list of [generic parameters][term.generic-parameter] on a [definition expression][term.expression.definition] with no parameters whose defining expression is neither [pure][term.pure] nor a [function expression][term.expression.function].
:::
