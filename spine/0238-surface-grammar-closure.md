---
key: spine-0238
title: Spine 238: surface grammar closure (type-match, domain declarations, := precedence, and inline function types)
track: rfc
status: draft
---

## Summary

A change set in `clef-lang-spec/spine/`, closing the remaining surface-grammar wiring items across sets 26, 196, 202, 207, 210, and 211.

**Decided 2026-12-16:** Option 1 — restrict `inline` function type annotations strictly to function and member parameter type annotations (including tuple-packaged parameters), refusing return types and stored record/union fields via `diag.inline-callback.non-parameter-position`, alongside wiring `type-match-expr`, `domain-decl` (`basis`/`frame`/`algebra`/`axis`), signature `prove` laws, and `:=` assignment precedence beside `<-`. The project owner's words: `"1"`. The alternative considered was allowing `inline` function types anywhere in `gram.type`. Sets 26, 196, 202, 207, 210, and 211 are updated the same day. The other calls in this set are proposals in their wording.

Closes the four remaining surface-grammar wiring items left open across earlier decided sets (`0196-expression-grammar.md` line 74, `0202-module-and-declaration-grammar.md` line 69, `0207-ref-cells-and-dereference.md` line 70, `0210-domain-declaration-and-type-match-grammar.md` line 69, and `0211-special-attributes-and-inline-callbacks.md` line 76) without breaking strict forward-reference ordering in earlier change sets:
1. **`match 'T with` wired into expressions (`gram.full-expr`):** Admits `type-match-expr` (set 210) alongside `expr` (set 196) and `ref-assign-expr` in every expression position.
2. **`basis`, `frame`, `algebra`, `axis`, and signature `prove` laws wired into modules & signatures (`gram.domain-decl`, `gram.full-module-elem`, `gram.full-sig-elem`):** Admits the four domain declarations from set 210 in both module bodies (`module-elem`) and signature bodies (`sig-elem`), and admits `prove ident : expr` laws inside `signature ... end` (supporting associative join signatures such as set 230's `SumJoin`).
3. **Assignment precedence of `:=` (`gram.ref-assign-expr`, `rule.precedence.ref-assign`):** Places `:=` (set 207) at the exact assignment layer beside `<-` (`tuple-expr ':=' expr` — looser than `,` and `||`, tighter than `;`, so `r := 1, 2` parses as `r := (1, 2)`, verified against F# with `dotnet fsi --nologo --exec`).
4. **Formal `inline` function-type grammar (`gram.inline-function-type`, `rule.inline-callback.arrow-chain-binding`):** Enters `inline-function-type := 'inline' ( function-type | '(' function-type ')' )` for set 211's `f: inline 'A -> 'B`, binding across the entire right-associative arrow chain (`inline 'A -> 'B -> 'C` = `inline ('A -> 'B -> 'C)`, matching `archive/spec/special-attributes-and-types.md` line 143).

Clef restricts `inline` function type annotations strictly to **function and member parameter type annotations** (including tuple-packaged parameters such as `(f: inline 'A -> 'B, g: inline 'B -> 'C)`), refusing `inline` function types in return types or stored record/union fields (`diag.inline-callback.non-parameter-position`), where there is no caller-supplied callback argument to specialize at a call site (matching set 211's `term.inline-callback-parameter`).

```
surface grammar closure (closing sets 196, 202, 207, 210, 211)
├─ full-expr             expr | ref-assign-expr | type-match-expr
├─ ref-assign-expr       tuple-expr ':=' expr   (same precedence as '<-': looser than ',', tighter than ';')
├─ domain-decl           basis-defn | frame-defn | algebra-defn | axis-defn
├─ full-module-elem      module-elem | domain-decl
├─ full-sig-elem         sig-elem | domain-decl | 'prove' ident ':' expr
└─ inline-function-type  'inline' ( function-type | '(' function-type ')' )   (binds whole arrow chain;
                         function/member parameter type annotations only, decided 2026-12-16)
```

Where each entry comes from: `archive/spec/special-attributes-and-types.md` lines 135–149; `archive/spec/incremental-computation.md` §15.4; sets 26, 99, 196, 202, 207, 210, 211, and 230; `:=` precedence verified with `dotnet fsi --nologo --exec`.

**What the set says.**

| Question | Answer | Rule / Grammar |
|---|---|---|
| How do `match 'T with`, `basis`/`frame`/`algebra`/`axis`, and signature `prove` laws connect to `expr`, `module-elem`, and `sig-elem`? | Through the closure productions `gram.full-expr`, `gram.domain-decl`, `gram.full-module-elem`, and `gram.full-sig-elem` (respecting strict non-forward-reference ordering across earlier sets) | `gram.full-expr`, `gram.domain-decl`, `gram.full-module-elem`, `gram.full-sig-elem`, `rule.grammar.surface-closure` |
| What is the precedence of `:=` relative to `<-`, `,`, `||`, and `;`? | Identical to `<-` (`assign-expr` layer): looser than `,` and `||`, tighter than `;`, so `r := 1, 2` parses as `r := (1, 2)` (matching F#) | `gram.ref-assign-expr`, `rule.precedence.ref-assign` |
| How does `inline` bind in `f: inline 'A -> 'B -> 'C`? | Across the entire right-associative arrow chain: equivalent to `inline ('A -> 'B -> 'C)` | `gram.inline-function-type`, `rule.inline-callback.arrow-chain-binding` |
| May `inline 'A -> 'B` appear in a return type or a record/union field? | No — refused (`diag.inline-callback.non-parameter-position`); permitted strictly in function and member parameter type annotations, including tuple-packaged parameters (decided 2026-12-16) | `rule.inline-callback.parameter-only` |

**In a program.** I verified the `:=` F# column with `dotnet fsi --nologo --exec`.

| Written | Clef | F# (ran) |
|---|---|---|
| `r := 1, 2` (for `r: ref<int * int>`) | accepted: parses as `r := (1, 2)` | `r := (1, 2)` |
| `(r := 1, 2)` (for `r: ref<int>`) | refused (`:=` looser than `,`; write `(r := 1), 2`) | refused (`FS0001`) |
| `let map (f: inline 'A -> 'B -> 'C) ...` | accepted: `inline ('A -> 'B -> 'C)` | `[<InlineIfLambda>]` on param |
| `let pair ((f: inline 'A -> 'B), (g: inline 'B -> 'C)) = ...` | accepted (tuple-packaged parameter) | `[<InlineIfLambda>]` on tuple param |
| `type Bad = { Cb: inline int -> int }` | refused (`diag.inline-callback.non-parameter-position`) | refused (`InlineIfLambda` param-only) |
| `let bad () : inline int -> int = fun x -> x` | refused (`diag.inline-callback.non-parameter-position`) | refused |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `gram.full-expr`, `gram.full-module-elem`, and `gram.full-sig-elem` close the grammar cleanly without violating Check #9 (no earlier change set may name a nonterminal introduced in a later change set) | `spine/FORMAT.md` §4 Check #9 |
| The pure terminal `':='` is also added beside `'<-'` in `0196-expression-grammar.md`'s `gram.assign-expr` and the pure terminal `'inline'?` in `0026-form-of-type.md`'s `gram.function-type`, and the deferred bullets in sets 196, 202, 207, 210, and 211 are marked settled | sets 26, 196, 202, 207, 210, 211 |

**Three calls I made.**

1. **Restrict `inline` function types strictly to function and member parameter type annotations (including tuple-packaged parameters), refusing `inline` in return types and stored record/union fields (`diag.inline-callback.non-parameter-position`).** Confirmed 2026-12-16. It matches set 211's `term.inline-callback-parameter`, matches F#'s `[<InlineIfLambda>]` parameter-only semantics, and avoids misleading annotations on stored fields where no call-site specialization occurs.
2. **Place `:=` at assignment precedence beside `<-` (`tuple-expr ':=' expr`)**, matching F# (verified with `dotnet fsi`) and set 207 line 70.
3. **Include `'prove' ident ':' expr` inside `gram.full-sig-elem`** so inline module-signature proof laws (such as set 230's `signature SumJoin ... prove assoc : ... end`) have a formal grammar production.

**The alternative, not chosen.** Allow `inline` function types anywhere in `gram.type` (return types, record/union fields, type abbreviations), treating `inline` outside parameter position as a no-op or specialization hint without refusing it.

**Left to later sets.**

- None.

**Found in the chapters, not resolved.**

- **`archive/spec/special-attributes-and-types.md` lines 135–143** places `inline` inside the `type` grammar production while illustrating it exclusively on function parameters (`f: inline 'A -> 'B -> 'C`), without stating whether `inline` in a return type or record field is an error or ignored.

:::add{key=gram.inline-function-type kind=grammar parent=sec.types.forms subject=term.inline-callback-parameter}
inline-function-type := 'inline' ( function-type | '(' function-type ')' )
:::

:::add{key=gram.ref-assign-expr kind=grammar parent=sec.expressions.evaluation subject=term.mutable-storage.ref-cell}
ref-assign-expr := tuple-expr ':=' expr
:::

:::add{key=gram.full-expr kind=grammar parent=sec.expressions.evaluation subject=term.expression}
full-expr := expr | ref-assign-expr | type-match-expr
:::

:::add{key=gram.domain-decl kind=grammar parent=sec.modules.definitions}
domain-decl := basis-defn | frame-defn | algebra-defn | axis-defn
:::

:::add{key=gram.full-sig-elem kind=grammar parent=sec.modules.definitions subject=term.module-signature}
full-sig-elem := sig-elem | domain-decl | 'prove' ident ':' expr
:::

:::add{key=gram.full-module-elem kind=grammar parent=sec.modules.definitions subject=term.module}
full-module-elem := module-elem | domain-decl
:::

:::add{key=diag.inline-callback.non-parameter-position kind=diagnostic parent=sec.modules.attributes code=CLEF6014}
# inline function type outside parameter position
An `inline` function type annotation is written in a return type, stored record/union field, or other non-parameter position.
:::

:::add{key=rule.grammar.surface-closure kind=rule parent=sec.modules.definitions keyword=SHALL binds=term.party.implementation
       subject=term.module}
The implementation SHALL admit [`full-expr`][gram.full-expr] (including [`ref-assign-expr`][gram.ref-assign-expr] and [`type-match-expr`][gram.type-match-expr]) in every expression position, [`full-module-elem`][gram.full-module-elem] (including [`domain-decl`][gram.domain-decl]) in [module][term.module] bodies, and [`full-sig-elem`][gram.full-sig-elem] (including domain declarations and `prove` laws) in [module signatures][term.module-signature].
:::

:::add{key=rule.precedence.ref-assign kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.precedence}
The implementation SHALL give the ref-cell assignment operator `:=` the same [precedence][term.precedence] as `<-` (looser than `,` and `||`, tighter than `;`), parsing `r := e1, e2` as `r := (e1, e2)`.
:::

:::add{key=rule.inline-callback.arrow-chain-binding kind=rule parent=sec.modules.attributes keyword=SHALL binds=term.party.implementation
       subject=term.inline-callback-parameter}
In an [`inline-function-type`][gram.inline-function-type] for an [inline callback parameter][term.inline-callback-parameter], the implementation SHALL bind `inline` across the entire right-associative arrow chain so `inline 'A -> 'B -> 'C` is equivalent to `inline ('A -> 'B -> 'C)`.
:::

:::add{key=rule.inline-callback.parameter-only kind=rule parent=sec.modules.attributes keyword="SHALL NOT" binds=term.party.program
       subject=term.inline-callback-parameter raises=diag.inline-callback.non-parameter-position}
A program SHALL NOT write an [`inline-function-type`][gram.inline-function-type] outside a function or [member][term.member] parameter type annotation (including tuple-packaged parameter types).
:::
