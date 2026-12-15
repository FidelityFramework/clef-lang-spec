---
key: spine-0189
title: Spine 189: formal pattern grammar and pattern attributes
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** Clef adopts the layered unambiguous pattern grammar (`gram.pat`..`gram.const-pat`) with `[<Attr>]` attributes permitted on function and `val` extern parameter patterns only (refused inside `match` arms and nested sub-patterns via `diag.pattern.attribute-not-allowed`). The project owner's words: "1". The alternative considered was allowing `attributes pat` on any pattern. Set 42 is updated the same day. The other calls in this set are proposals in their wording.

Completes the formal EBNF grammar for Clef patterns (`sec.expressions.patterns`), assembling every pattern form decided across sets 30, 42, 51, 53, 59, 60, 71, 87, and 141 into one clean layered grammar with **zero legacy F# constructs**:
- **Included (exact Clef forms):** wildcard `_`, variable `ident`, constant `const-pat` (literals, negative numeric literals, `true`, `false`, `()`), tuple `p1, ..., pn` and `struct (p1, ..., pn)`, `as` (`p as x`), `or` (`p1 | p2`), `and` (`p1 & p2`), type-annotated `p : T`, record `{ F1 = p1; ... }`, union case & active pattern `long-ident pat-param? pat?` and by-field-name `Case (F1 = p1; F2 = p2)` (set 71), cons `p1 :: p2` (for lists, arrays, views, strings), and native array pattern `[]` / `[ p1; ...; pn ]` (set 60).
- **Excluded (Invariant 8):** no `:? T` runtime type-test pattern (sets 27, 42, 150), no `null` pattern (sets 42, 58), no `[| ... |]` bracketed array pattern (set 60 — `[ ... ]` is the array pattern, and lists use `Empty` and `h :: t` per set 59).

That leaves the one open syntax question noted in set 42 line 86 ("An attribute on a pattern") and `patterns.md` line 37 (`attributes pat`): in F#, `[<Attr>]` may be written on *any* pattern anywhere (including inside `match` arms and nested sub-patterns), whereas Clef uses attributes on patterns only at **function and `val` extern parameter positions** (such as `[<CountedBy("n")>] buf: ReadOnlyView<byte>` in `ffi-boundary.md` §5.3). Should attributes (`[<Attr>]`) be permitted **only on function and extern parameter patterns** (refused inside `match` arms and nested sub-patterns), or **on any pattern (`attributes pat`)** as in F#?

```
formal pattern grammar (lowest to highest precedence; F#-verified for | and as)
├─ pat            := pat-or ( 'as' ident )? | pat ':' type
├─ pat-or         := pat-and ( '|' pat-and )*
├─ pat-and        := pat-tuple ( '&' pat-tuple )*
├─ pat-tuple      := pat-cons ( ',' pat-cons )*
├─ pat-cons       := pat-app ( '::' pat-cons )?          (right-associative)
├─ pat-app        := long-ident pat-param* atomic-pat | atomic-pat
├─ atomic-pat     := '_' | const-pat | long-ident | array-pat | record-pat
│                    | 'struct' '(' pat ( ',' pat )+ ')' | '(' pat ')'
└─ attributes ([<Attr>]) on patterns (left from set 42 line 86)
   ├─ permitted on function and extern parameter patterns only (refused in match arms)  (decided)
   └─ or permitted on any pattern (attributes pat, matching patterns.md line 37)         (not chosen)
```

Where each entry comes from: `patterns.md` lines 13–72; `ffi-boundary.md` §5.3; sets 30, 42, 51, 53, 59, 60, 71, 87, and 141.

**What the set says.**

| Question | Answer | Rule / Grammar |
|---|---|---|
| What is the EBNF grammar and precedence of Clef patterns? | Layered precedence from loosest to tightest: `pat` (`as` / `: type`) < `\|` < `&` < `,` < `::` (right-assoc) < constructor/active-pattern application < `atomic-pat`, with `[ ... ]` for arrays (`[]` empty), `{ F = p }` for records, and no `:?`, `null`, or `[| |]` | `gram.pat`..`gram.const-pat` |
| Where may `[<Attr>]` attributes be attached to a pattern? | On function and `val` extern parameter patterns only; attaching attributes to patterns inside `match` arms or nested sub-patterns is refused (decided) | `rule.pattern.attributes-parameters-only` |

**In a program.** I verified the `|` vs `as` precedence in F# with `dotnet fsi`.

| Written | Parses as / outcome | F# |
|---|---|---|
| `(1, 2) \| (3, 4) as p` | `((1, 2) \| (3, 4)) as p` (`as` binds looser than `\|`) | the same |
| `h :: t, x` | `(h :: t), x` (`::` binds tighter than `,`) | the same |
| `[]` and `[a; b]` | array patterns (set 60); lists use `Empty` and `h :: t` (set 59) | `[ ]` is list; `[| |]` is array |
| `Case (X = a; Y = b)` | by-field-name union case pattern (set 71) | the same |
| `val cWrite (fd: int) ([<CountedBy("n")>] buf: ReadOnlyView<byte>) (n: int) : int` | accepted: attribute on parameter pattern | accepted |
| `match x with \| [<Foo>] y -> y` | refused under Option 1 (`diag.pattern.attribute-not-allowed`) | accepted by grammar |
| `:? int` or `null` or `[| x |]` | not in `gram.pat` (rejected as syntax error; Invariant 8) | accepted in F# |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `:? T`, `null`, and `[| ... |]` are absent from `gram.pat` (and get no grammar alternative) | Invariant 8 and sets 42, 58, 60, 150 |
| `a :: b :: c` parses right-associatively as `a :: (b :: c)` | `gram.pat-cons` |
| Parentheses `( pat )` override precedence anywhere, including around `(p : T)` in function parameters | `gram.atomic-pat` |
| Under Option 2 (`attributes pat` everywhere), `gram.pat` adds an `attributes pat` alternative and `diag.pattern.attribute-not-allowed` + `rule.pattern.attributes-parameters-only` are removed | `patterns.md` line 37 |

**Four calls I made.**

1. **Restrict pattern attributes (`[<Attr>]`) to function and `val` extern parameter positions only, refusing them inside `match` arms and nested sub-patterns.** This was the question of the set, and it is decided so. Clef has no meaning for attributes inside `match` arms (`| [<Foo>] x -> ...`), while parameter attributes (`[<CountedBy("n")>]`, `[<NullTerminated>]`, `[<Abi(...)>]`) are a real part of FFI/extern parameter declarations (`ffi-boundary.md` §5.3).
2. **Make the pattern grammar unambiguous by layering precedence explicitly** (`pat` > `pat-or` > `pat-and` > `pat-tuple` > `pat-cons` > `pat-app` > `atomic-pat`), fixing `patterns.md` lines 19–37 which wrote a flat ambiguous list of alternatives.
3. **Allow optional trailing `;` in `array-pat` and `record-pat` and signed numeric literals in `const-pat` (`-1`, `-3.5`),** matching everyday Clef/F# code.
4. **One diagnostic with a name and no code (`diag.pattern.attribute-not-allowed`),** for attributes attached to a non-parameter pattern.

**The alternative, not chosen.** Allow `attributes pat` on any pattern anywhere in `gram.pat` (matching `patterns.md` line 37 and F#), leaving unrecognized attributes to attribute checking rather than refusing attributes in `match` arms syntactically.

**Left to later sets.**

- Full expression grammar (`gram.expr`, including `match-rule := pat pattern-guard? '->' expr` and `pattern-guard := 'when' expr`) and declaration grammar (`gram.module-elem`).
- Active pattern parameter grammar (`pat-param`) exact restriction (expressions vs constants/literals).

**Found in the chapters, not resolved.**

- **`patterns.md` lines 19–45 still list `list-pat := [ ] | [ pat ; ... ]`, `array-pat := [| |] | [| pat ; ... |]`, `:? atomic-type`, and `null`,** all of which differ from decided Clef (sets 42, 58, 59, 60, 150).
- **`patterns.md` lines 19–37 do not specify operator precedence among `as`, `|`, `&`, `,`, `::`, and `: type`.**

:::add{key=gram.const-pat kind=grammar parent=sec.expressions.patterns subject=term.pattern.constant}
const-pat := int-literal | '-' int-literal | float-literal | '-' float-literal | char | string | verbatim-string | triple-quoted-string | octetchar | octetarray | verbatim-octetarray | 'true' | 'false' | '(' ')'
:::

:::add{key=gram.field-pat kind=grammar parent=sec.expressions.patterns}
field-pat := long-ident '=' pat
:::

:::add{key=gram.record-pat kind=grammar parent=sec.expressions.patterns subject=term.pattern.record}
record-pat := '{' field-pat ( ';' field-pat )* ';'? '}'
:::

:::add{key=gram.array-pat kind=grammar parent=sec.expressions.patterns subject=term.pattern.array}
array-pat := '[' ']' | '[' pat ( ';' pat )* ';'? ']'
:::

:::add{key=gram.atomic-pat kind=grammar parent=sec.expressions.patterns}
atomic-pat := '_' | const-pat | long-ident | array-pat | record-pat | 'struct' '(' pat ( ',' pat )+ ')' | '(' pat ')'
:::

:::add{key=gram.pat-app kind=grammar parent=sec.expressions.patterns}
pat-app := long-ident '(' field-pat ( ';' field-pat )* ';'? ')' | long-ident atomic-pat+ | atomic-pat
:::

:::add{key=gram.pat-cons kind=grammar parent=sec.expressions.patterns subject=term.pattern.cons}
pat-cons := pat-app ( '::' pat-cons )?
:::

:::add{key=gram.pat-tuple kind=grammar parent=sec.expressions.patterns subject=term.pattern.tuple}
pat-tuple := pat-cons ( ',' pat-cons )*
:::

:::add{key=gram.pat-and kind=grammar parent=sec.expressions.patterns subject=term.pattern.and}
pat-and := pat-tuple ( '&' pat-tuple )*
:::

:::add{key=gram.pat-or kind=grammar parent=sec.expressions.patterns subject=term.pattern.or}
pat-or := pat-and ( '|' pat-and )*
:::

:::add{key=gram.pat kind=grammar parent=sec.expressions.patterns subject=term.pattern}
pat := pat-or ( 'as' ident )? ( ':' type )?
:::

:::add{key=diag.pattern.attribute-not-allowed kind=diagnostic parent=sec.expressions.patterns after=diag.pattern.names code=CLEF4043}
# attribute on non-parameter pattern
An attribute (`[<Attr>]`) is attached to a pattern outside a function or extern parameter position.
:::

:::add{key=rule.pattern.attributes-parameters-only kind=rule parent=sec.expressions.patterns keyword="SHALL NOT" binds=term.party.program
       subject=term.pattern raises=diag.pattern.attribute-not-allowed}
A program SHALL NOT attach attributes (`[<Attr>]`) to a [pattern][term.pattern] outside a [function][term.expression.function] or `val` extern parameter position.
:::
