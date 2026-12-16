---
key: spine-0196
title: Spine 196: formal expression grammar and begin ... end blocks
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Changed 2026-12-16 with set 238, by decision:** `gram.assign-expr` adds the terminal `':='` beside `'<-'` (`tuple-expr ( ( '<-' | ':=' ) expr )?`), and `type-match-expr` is wired into `gram.full-expr` in set 238. The project owner's words: `"1"`.

**Changed 2026-12-15 with set 198, by decision:** the `for` alternative of `gram.expr` is extended to `'for' pat 'in' expr ( '..' expr ( '..' expr )? )? 'do' loop-preamble? expr` to admit stepped ranges (`for i in a .. s .. b do`). The project owner's words: "1".

**Decided 2026-12-14:** Clef adopts all 18 formal EBNF expression grammar productions (`gram.const-expr`..`gram.expr`) and drops OCaml's `begin expr end` block synonym (sub-expressions are grouped strictly with parentheses `( expr )` and offside indentation). The project owner's words: "1". The alternative considered was keeping `begin expr end` as an `atomic-expr` synonym. `'begin'` is removed from `gram.ident-keyword` in set 16 the same day (leaving 46 word keywords, while `'end'` stays for `signature ... end`). The other calls in this set are proposals in their wording.

Completes the formal EBNF grammar for Clef expressions (`sec.expressions.evaluation`), assembling every expression form decided across sets 29–189 into one layered grammar reusing `gram.pat` (set 189), `gram.type` (set 26), `gram.typar-defns` (set 27), and `gram.interp-string-*` (set 182), with **zero retired F# forms** (no `try`/`with`/`finally`, no `done`, no `null`, no `:?` / `:?>` / `:>`, no `[| ... |]`, no `for i = a to b`, no `<@@ ... @@>`). That leaves one genuinely open legacy syntax question noted in set 29 line 62: `expressions.md` line 1842 still lists OCaml's **`begin expr end`** block expression as a synonym for `( expr )`, and `'begin'` still sits in set 16's `gram.ident-keyword` (even though Clef's only live `... end` block is `signature ... end`, set 162, and `begin` is never needed under offside indentation). Should Clef **drop `begin expr end`** (freeing `begin` as an ordinary identifier and removing `'begin'` from set 16's word keywords once decided), or **keep `begin expr end`** as an alternate grouping syntax beside `( expr )`?

```
formal expression grammar (layered precedence, lowest to highest)
├─ expr              sequential ';', if/elif/else, check/then/else, match/match!/function,
│                    fun, let/let rec/use, while/while!/for, CE let!/and!/use!/do!/return/yield
├─ assign-expr       tuple-expr ( '<-' expr )?
├─ tuple-expr        infix-expr ( ',' infix-expr )*
├─ infix-expr        app-expr ( op app-expr )*              (precedence/assoc from set 99)
├─ app-expr          postfix-expr+  |  prefix-op app-expr   (includes eager, lazy, unary -/+, !OP)
├─ postfix-expr      atomic-expr ( '.' ident type-args? | '.' '[' slice-arg ']' )*
└─ atomic-expr       const, interp-string, long-ident<...>, record/anon-record, [ array ],
                     builder { ... }, struct (...), <@ ... @>, ( expr ), ( expr : T ), &expr
   └─ begin expr end (OCaml/F# synonym for '( expr )', expressions.md line 1842):
      ├─ dropped: use '( expr )' & offside only (removes 'begin' from set 16 -> 46 keywords)  (decided)
      └─ or kept as an atomic-expr synonym for '( expr )' (keeps 'begin' in set 16)           (not chosen)
```

Where each entry comes from: `expressions.md` lines 14 and 1838–1860; `computation-expressions.md` §2.2; sets 16, 20, 22, 26, 27, 29–41, 51, 56, 60, 67, 79, 99, 144, 147, 158, 164, 168, 176, 182, and 189.

**What the set says.**

| Question | Answer | Rule / Grammar |
|---|---|---|
| What is the formal EBNF grammar of Clef expressions? | Layered productions `gram.const-expr` through `gram.expr` covering all decided Clef expressions, reusing `gram.pat` (set 189), `gram.type` (set 26), and `gram.interp-string-*` (set 182), with zero retired F# forms | `gram.const-expr`..`gram.expr` |
| Does Clef include `begin expr end` as a synonym for `( expr )`? | No: sub-expressions are grouped strictly with parentheses `( expr )` and offside indentation, with no `begin expr end` form (`'begin'` removed from set 16) (decided) | `rule.expression.parenthesized-grouping` |

**In a program.**

| Written | Gives (Option 1: drop `begin ... end`) | Gives (Option 2: keep `begin ... end`) |
|---|---|---|
| `(let x = 1 in x + 2)` | accepted: parenthesized expression | accepted |
| `begin let x = 1 in x + 2 end` | refused: no `begin ... end` block expression | accepted (synonym for `( ... )`) |
| `let begin = 0` | accepted (`begin` is an ordinary identifier once removed from set 16) | refused (`begin` is a word keyword) |
| `signature val f : int -> int end` | accepted (`end` remains a word keyword for signatures, set 162) | accepted |
| `try x with _ -> 0` or `while c do f () done` | not in `gram.expr` (excluded, sets 16 and 186) | not in `gram.expr` |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Exact operator precedence and associativity among binary and prefix operators inside `infix-expr` and `app-expr` are governed by set 99 and set 158 | sets 99 and 158 |
| Offside indentation inserts `$in`, `$begin`, `$end`, and `$sep` so multi-line `let`, `use`, and sequential expressions omit explicit `in` and `;` | set 22 |
| `gram.match-rule` and `gram.pattern-guard` (deferred from set 189 until `gram.expr` existed) are now entered cleanly here | set 189 |
| Under Option 1, `'begin'` is removed from `gram.ident-keyword` in set 16 upon decision (bringing word keywords back from 47 to 46, matching `done` in set 186); `'end'` stays for `signature ... end` | set 16 and Invariant 8 |

**Four calls I made.**

1. **Drop `begin expr end` from Clef's expression grammar (freeing `begin` as an ordinary identifier).** This was the question of the set, and it is decided so. `begin ... end` is a vestige of OCaml's non-lightweight syntax (already flagged in set 29 line 62), redundant with `( ... )` and offside indentation, and `begin` is a useful variable/parameter name (`let begin = 0`).
2. **Remove `'begin'` from `gram.ident-keyword` in `0016-keyword.md` in the same pass** (bringing the word-keyword count from 47 back to 46, while keeping `'end'` for `signature ... end`).
3. **Keep `gram.for` in `gram.expr` at unit-step `expr ( '..' expr )?` for now** so this set remains independent of whether stepped `for` loops are added separately; if stepped `for` loops are added, one optional `( '..' expr )?` extends it cleanly.
4. **Do not duplicate operator precedence tables into 15 grammar layers:** `gram.infix-expr` captures syntactic form while set 99 (`0099-precedence.md`) governs exact operator precedence and associativity.

**The alternative, not chosen.** Keep `begin expr end` as an `atomic-expr` synonym for `( expr )` (matching F# and `expressions.md` line 1842), keeping `'begin'` in set 16's 47 word keywords.

**Left to later sets.**

- Formal module and declaration grammar (`gram.module-elem`, `gram.type-defn`, `gram.signature-elem`). *Settled 2026-12-15 by set 202 and closed 2026-12-16 by set 238.*
- Formal `match 'T with` type-match grammar production (set 150) alongside `gram.expr`. *Settled 2026-12-15 by set 210 and wired into `gram.full-expr` 2026-12-16 by set 238.*

**Found in the chapters, not resolved.**

- **`expressions.md` lines 14 and 1842** still list `begin expr end`, `try ... with`, `try ... finally`, `for i = a to b`, `[| ... |]`, `null`, `:?`, `:?>`, `:>`, and `<@@ ... @@>`, all of which are retired or excluded in decided Clef sets.

:::add{key=gram.const-expr kind=grammar parent=sec.expressions.evaluation}
const-expr := int-literal | float-literal | char | string | verbatim-string | triple-quoted-string | octetchar | octetarray | verbatim-octetarray | 'true' | 'false' | '(' ')'
:::

:::add{key=gram.interp-string-expr kind=grammar parent=sec.expressions.evaluation subject=term.expression.interpolated-string}
interp-string-expr := interp-string-full | interp-string-start expr ( interp-string-mid expr )* interp-string-end
:::

:::add{key=gram.field-init kind=grammar parent=sec.expressions.evaluation}
field-init := long-ident '=' expr
:::

:::add{key=gram.record-expr kind=grammar parent=sec.expressions.evaluation}
record-expr := '{' field-init ( ';' field-init )* ';'? '}' | '{' expr 'with' field-init ( ';' field-init )* ';'? '}' | '{' expr '}' | '{|' field-init ( ';' field-init )* ';'? '|}' | '{|' expr 'with' field-init ( ';' field-init )* ';'? '|}'
:::

:::add{key=gram.array-expr kind=grammar parent=sec.expressions.evaluation}
array-expr := '[' ']' | '[' expr ( ';' expr )* ';'? ']'
:::

:::add{key=gram.ce-expr kind=grammar parent=sec.expressions.evaluation}
ce-expr := long-ident '{' expr '}'
:::

:::add{key=gram.slice-arg kind=grammar parent=sec.expressions.evaluation}
slice-arg := expr | expr? '..' expr?
:::

:::add{key=gram.atomic-expr kind=grammar parent=sec.expressions.evaluation}
atomic-expr := const-expr | interp-string-expr | long-ident type-args? | record-expr | array-expr | ce-expr | 'struct' '(' expr ( ',' expr )+ ')' | '<@' expr '@>' | '(' expr ')' | '(' expr ':' type ')' | '&' atomic-expr
:::

:::add{key=gram.postfix-expr kind=grammar parent=sec.expressions.evaluation}
postfix-expr := atomic-expr ( '.' ident type-args? | '.' '[' slice-arg ']' )*
:::

:::add{key=gram.app-expr kind=grammar parent=sec.expressions.evaluation}
app-expr := postfix-expr+ | ( '-' | '+' | 'eager' | 'lazy' | symbolic-op ) app-expr
:::

:::add{key=gram.infix-expr kind=grammar parent=sec.expressions.evaluation}
infix-expr := app-expr ( ( symbolic-op | '=' | '|' | '&' ) app-expr )*
:::

:::add{key=gram.tuple-expr kind=grammar parent=sec.expressions.evaluation}
tuple-expr := infix-expr ( ',' infix-expr )*
:::

:::add{key=gram.assign-expr kind=grammar parent=sec.expressions.evaluation subject=term.expression.assignment}
assign-expr := tuple-expr ( ( '<-' | ':=' ) expr )?
:::

:::add{key=gram.pattern-guard kind=grammar parent=sec.expressions.evaluation}
pattern-guard := 'when' expr
:::

:::add{key=gram.match-rule kind=grammar parent=sec.expressions.evaluation}
match-rule := pat pattern-guard? '->' expr
:::

:::add{key=gram.let-binding kind=grammar parent=sec.expressions.evaluation}
let-binding := 'mutable'? pat ( ':' type )? '=' expr | ident typar-defns? atomic-pat+ ( ':' type )? '=' expr
:::

:::add{key=gram.loop-preamble kind=grammar parent=sec.expressions.evaluation subject=term.position.preamble.loop}
loop-preamble := ( 'invariant' expr | 'decreases' expr )+
:::

:::add{key=gram.expr kind=grammar parent=sec.expressions.evaluation subject=term.expression}
expr := assign-expr | expr ';' expr | 'if' expr 'then' expr ( 'elif' expr 'then' expr )* ( 'else' expr )? | 'check' expr 'then' expr 'else' expr | 'match' expr 'with' '|'? match-rule ( '|' match-rule )* | 'match!' expr 'with' '|'? match-rule ( '|' match-rule )* | 'function' '|'? match-rule ( '|' match-rule )* | 'fun' atomic-pat+ '->' expr | 'let' 'rec'? let-binding ( 'and' let-binding )* 'in' expr | 'use' pat '=' expr 'in' expr | 'while' expr 'do' loop-preamble? expr | 'while!' expr 'do' loop-preamble? expr | 'for' pat 'in' expr ( '..' expr ( '..' expr )? )? 'do' loop-preamble? expr | 'let!' pat '=' expr ( 'and!' pat '=' expr )* 'in' expr | 'use!' pat '=' expr 'in' expr | 'do!' expr | 'return' expr | 'return!' expr | 'yield' expr | 'yield!' expr
:::

:::add{key=rule.expression.parenthesized-grouping kind=rule parent=sec.expressions.evaluation keyword=SHALL binds=term.party.implementation
       subject=term.expression}
The implementation SHALL group sub-[expressions][term.expression] strictly with parentheses `( expr )` and offside indentation, with no `begin expr end` block expression form.
:::
