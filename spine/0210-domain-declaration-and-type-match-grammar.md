---
key: spine-0210
title: Spine 210: formal grammar for basis/frame/algebra/axis and match 'T with
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-15:** Clef adopts all 16 formal domain-declaration and type-match EBNF productions (`gram.basis-metric`..`gram.type-match-expr`), admitting both single (`match 'T with`) and multi-typar (`match 'T, 'U with` / `match ('T, 'U) with`) scrutinees. The project owner's words: "1". The alternative considered was single-typar `match 'T with` only. The other calls in this set are proposals in their wording.

Completes the remaining formal EBNF grammar productions deferred by sets 196 and 202:
1. **Geometric-algebra declarations (`grade-discipline.md` §8.1, set 174):** `basis-metric`, `basis-defn`, `signed-basis`, `frame-defn`, and `algebra-defn` (`basis North, East, Up : Length (+)`, `frame NED = (North, East, -Up)`, `algebra PGA = basis ...`), using contextual keywords `basis`, `frame`, and `algebra` at module/signature head position.
2. **Named axis declarations and tensor axis lists (`ntu-dimensional-architecture.md` §7.4, set 178):** `axis-defn` (`axis t : Time`, `axis gx = basis North`), `axis-slot` (`Batch`, `Query: SeqLen`, `..'Rest`), and `axis-list` (`[ Batch; Query: SeqLen; ..'Rest ]`), using contextual keyword `axis`.
3. **Static type-match expressions (`closed-set-type-constraints.md` §2.2, sets 150 and 166):** `type-scrutinee`, `type-pat-atom`, `type-pat-and`, `type-pat-tuple`, `type-pat-or`, `type-pat`, `type-rule`, and `type-match-expr` (`match 'T with | int -> ... | float when Platform.hasAvx2 -> ... | _ -> ...`).

That surfaces one crisp unresolved syntax question in `closed-set-type-constraints.md` lines 134–138 (`type-scrutinee`): set 150 entered single-parameter `match 'T with`, whereas `closed-set-type-constraints.md` §2.2 also allows **multi-typar tuple scrutinees** (`match 'T, 'U with | int, float -> ... | _, _ -> ...` and `match ('T, 'U) with`). Should Clef **include multi-typar scrutinees `match 'T, 'U with` in `gram.type-match-expr`** (matching `closed-set-type-constraints.md` §2.2), or **keep `match 'T with` strictly single-typar** (dropping comma-separated type scrutinees under Invariant 8 and writing nested `match 'T with` when dispatching on two type parameters)?

```
remaining domain & static-dispatch EBNF grammar (deferred from sets 196 & 202)
├─ geometric algebra (set 174)     basis-defn, frame-defn, algebra-defn  (contextual keywords)
├─ named axes (set 178)            axis-defn, axis-slot, axis-list       (contextual keyword)
└─ static type match (set 150)     type-match-expr, type-rule, type-pat (| < , < &)
   └─ type-scrutinee form:
      ├─ single ('T) AND multi-typar ('T, 'U / ('T, 'U)) scrutinees                      (decided)
      └─ or single-typar ('T) only (write nested 'match 'T with' for two type parameters) (not chosen)
```

Where each entry comes from: `grade-discipline.md` §8.1 (lines 279–297); `ntu-dimensional-architecture.md` §7.4 (lines 331–349); `closed-set-type-constraints.md` §2.2 (lines 131–165); sets 26, 27, 150, 166, 174, 178, 196, and 202.

**What the set says.**

| Question | Answer | Rule / Grammar |
|---|---|---|
| What is the formal EBNF grammar for `basis`, `frame`, `algebra`, and `axis` declarations and named-tensor axis lists? | `gram.basis-metric`..`gram.algebra-defn` (under `sec.types.geometric-algebra`) and `gram.axis-defn`..`gram.axis-list` (under `sec.types.axes`), extending `module-elem` and `sig-elem` with contextual head keywords | `gram.basis-metric`..`gram.axis-list` |
| What is the formal EBNF grammar for static `match 'T with` expressions? | `gram.type-scrutinee`..`gram.type-match-expr` (with pattern precedence `\|` < `,` < `&`, optional static `when expr` guard per set 166, and complement wildcard `_`) | `gram.type-scrutinee`..`gram.type-match-expr` |
| May `match 'T, 'U with` scrutinize multiple generic parameters simultaneously? | Yes: `type-scrutinee` admits both single `named-typar` and comma-separated multi-typar tuples `match 'T, 'U with` / `match ('T, 'U) with`, matching `closed-set-type-constraints.md` §2.2 (decided) | `rule.type-match.multi-typar-scrutinee` |

**In a program.**

| Written | Outcome (Option 1: allow multi-typar) | Outcome (Option 2: single-typar only) |
|---|---|---|
| `basis North, East, Up : Length (+)` and `frame NED = (North, East, -Up)` | accepted (`gram.basis-defn`, `gram.frame-defn`) | accepted |
| `axis t : Time` and `axis gx = basis North` | accepted (`gram.axis-defn`) | accepted |
| `Tensor<[ Batch; Query: SeqLen; Key: SeqLen; ..'Rest ], float>` | accepted (`gram.axis-list`) | accepted |
| `match 'T, 'U with \| int, int -> ... \| float, float -> ... \| _, _ -> ...` | accepted (`gram.type-match-expr`) | refused: write nested `match 'T with` |
| `match 'T with \| (int \| float) & 'T -> ...` | accepted (`&` binds tighter than `\|`) | accepted |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `basis`, `frame`, `algebra`, and `axis` remain contextual keywords (never added to `gram.ident-keyword` in set 16) | sets 16, 174, and 178 |
| Multi-typar `match 'T, 'U with` obeys the exact same strict-subset specificity, equivalence gluing, exhaustiveness (`CCS8502`), static-guard (`CCS8503`), and nominal-identity rules as single-typar `match 'T with` over the product domain | sets 150, 166, and `rule.type-match.multi-typar-scrutinee` |
| Under Option 2 (single-typar only), `gram.type-scrutinee` simplifies to `named-typar \| '(' named-typar ')'`, `gram.type-pat-tuple` is removed, and `rule.type-match.multi-typar-scrutinee` is replaced with a single-typar rule | Invariant 8 |

**Three calls I made.**

1. **Include multi-typar scrutinees `match 'T, 'U with` (and `match ('T, 'U) with`) matching `closed-set-type-constraints.md` §2.2.** This was the question of the set, and it is decided so. Binary type dispatch (conversions, mixed-representation ops, matrix-vector products) is far clearer as one flat table `| int, float -> ...` than nested `match 'T with` inside `match 'U with`, and matches value-level `match x, y with`.
2. **Use `measure` (set 26) for dimension expressions in `gram.basis-defn` and `gram.axis-defn`,** matching set 131 (`gram.dimension-defn` and `gram.measure-defn`, which reuse `measure` grammar for dimension expressions).
3. **Enter all 16 grammar productions cleanly across their owning sections** (`sec.types.geometric-algebra`, `sec.types.axes`, and `sec.types.generic-parameters`) with zero undefined nonterminals.

**The alternative, not chosen.** Keep `match 'T with` strictly single-typar (removing comma-separated multi-typar scrutinees from `gram.type-scrutinee` and `gram.type-pat-tuple` under Invariant 8); programs dispatching on two generic parameters write nested `match 'T with` expressions.

**Left to later sets.**

- Updating `gram.expr` (set 196) and `gram.module-elem` / `gram.sig-elem` (set 202) to reference `type-match-expr` and `basis-defn`/`frame-defn`/`algebra-defn`/`axis-defn` once this set is decided (kept separate to respect no-forward-references!). *Settled 2026-12-16 by set 238 (`gram.full-expr`, `gram.domain-decl`, `gram.full-module-elem`, `gram.full-sig-elem`, and `rule.grammar.surface-closure`).*

**Found in the chapters, not resolved.**

- **`closed-set-type-constraints.md` line 159** orders `type-pat` precedence as `|` (lowest) < `,` < `&` (highest), whereas value-level `patterns.md` / set 189 orders `|` < `&` < `,` (so `a & b, c` parses identically in both, while `a, b & c` groups `b & c` tighter in `type-pat`).

:::add{key=gram.basis-metric kind=grammar parent=sec.types.geometric-algebra subject=term.sort.basis}
basis-metric := '(' '+' ')' | '(' '-' ')' | '(' '0' ')'
:::

:::add{key=gram.basis-defn kind=grammar parent=sec.types.geometric-algebra subject=term.sort.basis}
basis-defn := 'basis' access? ident ( ',' ident )* ( ':' measure )? basis-metric?
:::

:::add{key=gram.signed-basis kind=grammar parent=sec.types.geometric-algebra subject=term.sort.frame}
signed-basis := ( '+' | '-' )? long-ident
:::

:::add{key=gram.frame-defn kind=grammar parent=sec.types.geometric-algebra subject=term.sort.frame}
frame-defn := 'frame' access? ident '=' '(' signed-basis ( ',' signed-basis )* ')'
:::

:::add{key=gram.algebra-defn kind=grammar parent=sec.types.geometric-algebra subject=term.blade-support}
algebra-defn := 'algebra' access? ident '=' basis-defn+
:::

:::add{key=gram.axis-defn kind=grammar parent=sec.types.axes subject=term.axis}
axis-defn := 'axis' access? ident ( ',' ident )* ( ':' measure )? | 'axis' access? ident '=' 'basis' long-ident
:::

:::add{key=gram.axis-slot kind=grammar parent=sec.types.axes subject=term.axis}
axis-slot := long-ident | ident ':' long-ident | '..' typar
:::

:::add{key=gram.axis-list kind=grammar parent=sec.types.axes subject=term.named-tensor}
axis-list := '[' axis-slot ( ';' axis-slot )* ';'? ']'
:::

:::add{key=gram.type-scrutinee kind=grammar parent=sec.types.generic-parameters subject=term.expression.type-match}
type-scrutinee := named-typar ( ',' named-typar )* | '(' named-typar ( ',' named-typar )* ')'
:::

:::add{key=gram.type-pat-atom kind=grammar parent=sec.types.generic-parameters subject=term.expression.type-match}
type-pat-atom := '_' | type | '(' type-pat ')'
:::

:::add{key=gram.type-pat-and kind=grammar parent=sec.types.generic-parameters subject=term.expression.type-match}
type-pat-and := type-pat-atom ( '&' type-pat-atom )*
:::

:::add{key=gram.type-pat-tuple kind=grammar parent=sec.types.generic-parameters subject=term.expression.type-match}
type-pat-tuple := type-pat-and ( ',' type-pat-and )*
:::

:::add{key=gram.type-pat-or kind=grammar parent=sec.types.generic-parameters subject=term.expression.type-match}
type-pat-or := type-pat-tuple ( '|' type-pat-tuple )*
:::

:::add{key=gram.type-pat kind=grammar parent=sec.types.generic-parameters subject=term.expression.type-match}
type-pat := type-pat-or
:::

:::add{key=gram.type-rule kind=grammar parent=sec.types.generic-parameters subject=term.expression.type-match}
type-rule := type-pat ( 'when' expr )? '->' expr
:::

:::add{key=gram.type-match-expr kind=grammar parent=sec.types.generic-parameters subject=term.expression.type-match}
type-match-expr := 'match' type-scrutinee 'with' '|'? type-rule ( '|' type-rule )*
:::

:::add{key=rule.type-match.multi-typar-scrutinee kind=rule parent=sec.types.generic-parameters keyword=SHALL binds=term.party.implementation
       subject=term.expression.type-match}
The implementation SHALL accept multi-parameter [type matches][term.expression.type-match] `match 'T1, ..., 'Tn with` (and parenthesized `match ('T1, ..., 'Tn) with`), applying strict-subset specificity, equivalence gluing, static guard evaluation, and exhaustiveness checking uniformly over the product of the scrutinized generic parameters.
:::
