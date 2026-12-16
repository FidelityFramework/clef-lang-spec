---
key: spine-0202
title: Spine 202: module and declaration grammar, and open type
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Changed 2026-12-15 with set 206, by decision:** `gram.comp-unit` makes the leading `'module' long-ident ( ':' trait-list )?` header optional so the last source file of a native executable may be anonymous. The project owner's words: "2".

**Decided 2026-12-15:** Clef adopts all 14 formal module and declaration grammar productions (`gram.access`..`gram.comp-unit`) and keeps `open M` strictly for modules (omitting `open type T` under Invariant 8). The project owner's words: "1". The alternative considered was also allowing `open type T`. The other calls in this set are proposals in their wording.

Completes the formal EBNF grammar for Clef compilation units, modules, signatures, type definitions, members, `val` declarations, and imports (`sec.modules.definitions`), assembling every top-level and module-level declaration form decided across sets 26–196 (`gram.expr` from set 196, `gram.pat` from set 189, `gram.type` from set 26, `gram.typar-defns` from set 27, `gram.dimension-defn` and `gram.measure-defn` from set 131), with **zero retired F# forms** (no `namespace`, no `module rec`, no `[<AutoOpen>]`, no `class`/`interface`/`abstract`/`override`/`inherit`, no separate `.fsi` files). That leaves one crisp unresolved import-syntax question: in F# 5+, `open type T` imports the static members and nested cases of a type directly into unqualified scope, whereas neither `namespaces-and-modules.md` nor any Clef chapter writes `open type` (Clef modules already hold functions alongside types, and `open M` is the sole import form in set 160). Should Clef **keep `open M` strictly for modules** (no `open type T` form under Invariant 8), or **also allow `open type T`** to import static members/cases of a type into unqualified scope?

```
formal module & declaration grammar
├─ comp-unit         'module' long-ident ( ':' trait-list )? module-elem*
├─ module-elem       open, let/let rec ... and ..., do, val, type ... and ..., dimension, measure,
│                    named signature, optional-sig + nested module ... and ..., module alias,
│                    prove, require, invariant
├─ type-defn         abbreviation, record (with mutable/volatile/offset), union, enum,
│                    optional 'with member ...', and type extensions ('type T with member ...')
├─ sig-elem          val, transparent/abstract type, dimension, measure, nested module signature
└─ open declaration
   ├─ 'open' long-ident (modules only; no 'open type T', Invariant 8)                   (decided)
   └─ or also allow 'open type' long-ident (import static members & cases of a type, like F# 5+) (not chosen)
```

Where each entry comes from: `namespaces-and-modules.md` lines 35–65; `namespace-and-module-signatures.md` lines 60–110; `type-definitions.md`; sets 26, 27, 28, 37, 51, 53, 55, 74, 131, 146, 155, 160, 161, 162, 163, 169, 189, 190, and 196.

**What the set says.**

| Question | Answer | Rule / Grammar |
|---|---|---|
| What is the formal EBNF grammar for Clef compilation units, modules, signatures, type definitions, and members? | Layered productions `gram.access` through `gram.comp-unit` reusing `gram.expr` (set 196), `gram.pat` (set 189), `gram.type` (set 26), and `gram.dimension-defn` / `gram.measure-defn` (set 131), with zero retired F# constructs | `gram.access`..`gram.comp-unit` |
| Does Clef support `open type T` in addition to `open M`? | No: `open` targets modules only (`open M`), with no `open type T` declaration form (Invariant 8) (decided) | `rule.module.open-modules-only` |

**In a program.**

| Written | Gives (Option 1: `open M` only) | Gives (Option 2: allow `open type T`) |
|---|---|---|
| `module MyApp.Core` followed by `open MyApp.Math` | accepted | accepted |
| `type Color : requireQualifiedAccess = Red \| Blue` then `Color.Red` | accepted (set 74) | accepted |
| `open type Color` | refused (no `open type` syntax) | accepted (brings `Red`, `Blue`, static members into scope unless restricted) |
| `signature val create : unit -> Handle end` before `module Resource = ...` | accepted (set 162) | accepted |
| `namespace MyApp` or `module rec A = ...` | not in `gram.comp-unit` / `gram.module-elem` (excluded, sets 37 & 160) | not in grammar |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `namespace`, `module rec`, `class`, `interface`, `inherit`, `abstract`, `override`, and separate `.fsi` files are absent from the declaration grammar | Invariant 8 and sets 28, 37, 160, 162 |
| `dimension`, `measure`, `basis`, `frame`, `algebra`, and `axis` declarations sit at `module-elem` and `sig-elem` head positions (`dimension-defn` / `measure-defn` entered in set 131) | sets 131, 160, 174, 178 |
| Under Option 1, there is one uniform import mechanism (`open M`), and static members on a type are always accessed as `T.Member` (consistent with `requireQualifiedAccess` and set 146) | `rule.module.open-modules-only` and sets 146, 160 |

**Three calls I made.**

1. **Keep `open M` strictly for modules and omit `open type T` under Invariant 8.** This was the question of the set, and it is decided so. Clef puts functions in modules rather than CLR static utility classes (`System.Math`), and zero chapters in `clef-lang-spec` use `open type`.
2. **Enter all 14 declaration grammar productions (`gram.access`..`gram.comp-unit`) cleanly under `sec.modules.definitions`,** covering records (including `mutable volatile` and `with offset(n)` from set 155), unions, enums, members, intrinsic/optional type extensions (set 169), inline and named signatures (set 162), mutual `and` groups (set 37), and module-level `prove`/`require`/`invariant`.
3. **Leave contextual `basis` / `frame` / `algebra` / `axis` concrete declaration EBNF** (`gram.basis-defn`, etc.) as a compact follow-up extension to `module-elem` if needed, rather than bloating this core declaration set.

**The alternative, not chosen.** Allow `open type long-ident` in `gram.module-elem` (matching F# 5+) to import static members and union/enum cases of a type into unqualified scope (still refusing `open type T` where `T` carries `requireQualifiedAccess`).

**Left to later sets.**

- Formal EBNF productions for `basis`, `frame`, `algebra`, and `axis` declarations (sets 174 and 178) and `match 'T with` type-match arms (set 150). *Settled 2026-12-15 by set 210 and wired into `gram.full-module-elem`, `gram.full-sig-elem`, and `gram.full-expr` 2026-12-16 by set 238.*

**Found in the chapters, not resolved.**

- **`namespaces-and-modules.md` lines 35–58** write a compact `module-defn` grammar that still uses legacy `namespace-decl-group` prose further down (lines 474–504, already noted in set 160) and omits `open type` completely.

:::add{key=gram.access kind=grammar parent=sec.modules.definitions subject=term.accessibility}
access := 'public' | 'internal' | 'private'
:::

:::add{key=gram.trait-list kind=grammar parent=sec.modules.definitions}
trait-list := ( ident | 'struct' ) ( ',' ( ident | 'struct' ) )*
:::

:::add{key=gram.attr-list kind=grammar parent=sec.modules.definitions}
attr-list := '[<' long-ident expr? ( ';' long-ident expr? )* '>]'
:::

:::add{key=gram.field-decl kind=grammar parent=sec.modules.definitions subject=term.field}
field-decl := 'mutable'? ident? ident ':' type ( 'with' ident '(' expr ')' )?
:::

:::add{key=gram.union-case-decl kind=grammar parent=sec.modules.definitions subject=term.type.definition.union.case}
union-case-decl := ident ( 'of' ( ident ':' )? type ( '*' ( ident ':' )? type )* )?
:::

:::add{key=gram.enum-case-decl kind=grammar parent=sec.modules.definitions subject=term.type.definition.enumeration}
enum-case-decl := ident '=' expr
:::

:::add{key=gram.member-defn kind=grammar parent=sec.modules.definitions subject=term.member}
member-defn := attr-list* 'static'? 'member' access? ident typar-defns? atomic-pat* ( ':' type )? '=' expr
:::

:::add{key=gram.type-body kind=grammar parent=sec.modules.definitions}
type-body := type | '{' field-decl ( ';' field-decl )* ';'? '}' | '|'? union-case-decl ( '|' union-case-decl )* | '|'? enum-case-decl ( '|' enum-case-decl )*
:::

:::add{key=gram.type-defn kind=grammar parent=sec.modules.definitions subject=term.type.definition}
type-defn := attr-list* 'type' access? ident typar-defns? ( ':' trait-list )? '=' type-body ( 'with' member-defn+ )? | 'type' long-ident 'with' member-defn+
:::

:::add{key=gram.val-decl kind=grammar parent=sec.modules.definitions}
val-decl := attr-list* 'val' access? ident typar-defns? ':' type
:::

:::add{key=gram.sig-elem kind=grammar parent=sec.modules.definitions subject=term.module-signature}
sig-elem := val-decl | 'type' ident typar-defns? ( ':' trait-list )? ( '=' type-body )? | dimension-defn | measure-defn | 'module' ident ':' sig-body
:::

:::add{key=gram.sig-body kind=grammar parent=sec.modules.definitions subject=term.module-signature}
sig-body := 'signature' sig-elem* 'end' | long-ident type-args?
:::

:::add{key=gram.module-elem kind=grammar parent=sec.modules.definitions subject=term.module}
module-elem := 'open' long-ident | 'let' 'rec'? access? let-binding ( 'and' let-binding )* | 'do' expr | val-decl | type-defn ( 'and' type-defn )* | dimension-defn | measure-defn | 'signature' ident typar-defns? '=' sig-elem* 'end' | sig-body? 'module' access? ident ( ':' ( long-ident type-args? ( ',' trait-list )? | trait-list ) )? '=' module-elem* ( 'and' ident '=' module-elem* )* | 'module' ident '=' long-ident | 'prove' 'rec'? let-binding | 'require' expr | 'invariant' expr
:::

:::add{key=gram.comp-unit kind=grammar parent=sec.modules.definitions subject=term.module}
comp-unit := ( 'module' long-ident ( ':' trait-list )? )? module-elem*
:::

:::add{key=rule.module.open-modules-only kind=rule parent=sec.modules.definitions keyword=SHALL binds=term.party.implementation
       subject=term.module.import}
The implementation SHALL accept [import declarations][term.module.import] targeting [modules][term.module] only (`open M`), with no `open type T` declaration form.
:::
