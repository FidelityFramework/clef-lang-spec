---
key: spine-0162
title: Spine 162: module signatures and abstract types
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** a bare abstract type signature `type Handle` (with no traits written) exposes equality and comparison by default, requiring the implementing type to support them; hiding equality or comparison requires writing `type Handle : noEquality` or `noComparison` in the signature (matching `namespace-and-module-signatures.md` lines 94 and 107). The project owner's words: "2". The set was drafted with bare abstract types opaque to comparison and rewritten the same day. The other calls in this set are proposals in their wording.

The third set of the modules layer. Set 12 entered `term.position.signature`, and `namespace-and-module-signatures.md` specifies Clef's signature system: Clef has **no separate `.fsi` signature files** — instead, an inline `signature ... end` block sits immediately before the `module` it seals (and named/parameterized signatures `signature Monoid<'T> = ...` are referenced as `module IntAddMonoid : Monoid<int> = ...`). A signature controls which values, types, dimensions, measures, and submodules are visible to clients (`CCS8460` on mismatch), and an **abstract type signature** (`type Handle`, with no `=`) conceals the type's representation (`CCS8461` if a client tries to inspect or construct fields/cases directly) while exposing equality and comparison by default unless restricted by `noEquality` or `noComparison`.

```
module signature              no separate signature files; inline before module, or named signature
├─ inline signature           signature ... end  immediately before  module M = ...
├─ named signature            signature Monoid<'T> = ...  referenced by  module IntAdd : Monoid<int> = ...
├─ conformance                implementation must supply every val, type, dimension, measure, contract (CCS8460)
├─ transparent type           type Point = { X: int; Y: int }       representation visible to clients
├─ transparent/abstract unit  measure km : Length = 1000 * m (scale visible)  vs  measure m : Length (abstract)
└─ abstract type              type Handle                           representation hidden (CCS8461)
   └─ bare 'type Handle' with no traits written: does a client get '=' / '<'?
      ├─ yes: equality/comparison exposed by default unless 'noEquality'/'noComparison' is written (decided)
      └─ or no: opaque by default (clients cannot compare Handle unless explicitly exposed)        (not chosen)
```

Where each entry comes from: the decision; `namespace-and-module-signatures.md` lines 8–160; `computation-expressions.md` §3 item 4 (`CCS8460`, `CCS8461`); sets 12, 75, 127, 128, 129, and 160.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Does Clef have separate signature files (like `.fsi`)? | No: signatures are inline `signature ... end` blocks immediately before the module they seal, or named `signature Name = ...` declarations | `term.module-signature`, `rule.signature.seals-module` |
| What happens if a module does not match its signature? | Refused (`CCS8460`): every exported `val`, type, dimension, measure, and contract must match, and unlisted helpers are hidden from clients | `rule.signature.conformance`, `rule.signature.hides-unlisted` |
| What is an abstract type signature `type Handle`? | Exposes the type name to clients while hiding its fields, cases, or underlying representation (`CCS8461` if a client tries to inspect or construct it directly) | `term.module-signature.abstract-type`, `rule.signature.abstract-type.opaque` |
| What does a bare `type Handle` (with no `noEquality`/`noComparison` trait) expose for `=` and `<`? | Both equality and ordering by default, requiring the implementing type to support them (`CCS8460` if it does not); hiding them uses `type Handle : noEquality` or `type Handle : noComparison` (decided) | `rule.signature.abstract-type.default-comparison` |
| How do `dimension` and `measure` work in a signature? | `measure m : Length` hides internal scale relations; `measure km : Length = 1000 * m` exposes the scale relation to clients for `Measure.convert` | `rule.signature.measure-opacity` |

**In a program.**

```clef
signature
    type Handle : noEquality
    val create : unit -> Handle
    val close  : Handle -> unit
end
module Resource : requireQualifiedAccess =
    type Handle = { Fd: int; Gen: int }
    let create () = { Fd = 1; Gen = 0 }
    let close (h: Handle) = ()
    let internalHelper () = 0
```

| Written (by a client of `Resource`) | Gives |
|---|---|
| `let h = Resource.create () in Resource.close h` | accepted |
| `h.Fd` or `{ Resource.Handle.Fd = 1; Gen = 0 }` | refused (`CCS8461`): `Handle` is abstract |
| `Resource.internalHelper ()` | refused (`CCS8460`): not exported by the signature |
| `h1 = h2` (where signature wrote `type Handle : noEquality`) | refused: signature withholds equality (`noEquality`, set 75) |
| `h1 = h2` and `compare h1 h2` (where signature wrote bare `type Handle` and implementation has equality and ordering) | accepted (decided): bare abstract type exposes equality and ordering by default |
| signature writing bare `type Fn` where implementation defines `type Fn = { F: int -> int }` | refused (`CCS8460`): bare `type Fn` promises equality and ordering, which `int -> int` lacks |
| `signature` declaring `val f : int -> string` where `module` defines `let f (x: int) = x + 1` | refused (`CCS8460`): signature conformance mismatch |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Separate `.fsi` / `.clefi` signature files are not in Clef and get no entry | Invariant 8 (`namespace-and-module-signatures.md` line 11) |
| The retired header form `module M : signature ... end =` is not in Clef and gets no entry | Invariant 8 (`namespace-and-module-signatures.md` line 86) |
| An implementation whose type has structural equality and ordering may still be sealed behind `type Handle : noEquality` or `type Handle : noComparison` to withhold comparison from clients | `rule.signature.abstract-type.default-comparison` and set 75 |
| Traits declared on an abstract type signature (`type Handle : struct`) must match the implementation (`CCS8460` if the signature claims `struct` for a non-struct implementation) | `rule.signature.conformance` |

**Five calls I made.**

1. **Bare `type Handle` exposes equality and comparison by default unless the signature writes `noEquality` / `noComparison`, requiring the implementing type to support them (`CCS8460` otherwise).** This was the question of the set, and it is decided so, matching `namespace-and-module-signatures.md` lines 94 and 107 verbatim.
2. **Enter `CCS8460` (signature conformance) and `CCS8461` (abstract type opacity)** directly from `computation-expressions.md` §3 item 4 and `erasable-contracts.md` §2 item 9.
3. **Cover both inline anonymous `signature ... end` before `module M =` and named/parameterized signatures `module M : Sig<int> =`,** matching `namespace-and-module-signatures.md` lines 85–104.
4. **Include abstract vs transparent `measure` / `dimension` signatures** directly from `namespace-and-module-signatures.md` lines 134–156, so scale-graph encapsulation is settled cleanly alongside abstract types.
5. **Leave `signature` keyword status (`contextual` vs `word keyword` in set 16) and contract behavioral subtyping on `val` (`require`/`ensure` variance) to follow-up sets** (`signature` is not yet in set 16's 47 word keywords).

**The alternative, not chosen.** Make bare `type Handle` opaque to equality and comparison by default, exposing `=` or `<` only when explicitly declared in the signature.

**Left to later sets.**

- Whether `signature` is a word keyword (added to set 16) or a contextual keyword at module-declaration head position. *Settled 2026-12-14 by set 190: word keyword in `gram.ident-keyword`.*
- Behavioral subtyping of `require` / `ensure` / type `invariant` clauses across signature boundaries (`erasable-contracts.md` §2 item 9).
- Named parameterized signatures (`signature Monoid<'T> = ...`) and passing modules against signatures.

**Found in the chapters, not resolved.**

- **`namespace-and-module-signatures.md` aligns with Option 2.** Lines 94 and 106–109 write `type Handle : noEquality` to hide equality on an abstract type and require trait compatibility between signature and implementation.
- **`signature` is not listed in `lexical-analysis.md`'s 48 keywords** (nor in set 16), even though `namespace-and-module-signatures.md` uses `signature ... end` as a top-level declaration form.

:::add{key=sec.modules.signatures kind=section parent=ch.modules after=sec.modules.accessibility}
# Module signatures
Sealing a module's public surface and abstracting types, dimensions, and measures.
:::

:::add{key=term.module-signature kind=term parent=sec.modules.signatures forms="module signature,module signatures"}
# module signature
A declaration listing the public values, types, dimensions, measures, contracts, and submodules exposed by a [module][term.module], written inline as `signature ... end` immediately before the module or as a named signature referenced in the module header.
:::

:::add{key=term.module-signature.abstract-type kind=term parent=term.module-signature forms="abstract type signature,abstract type signatures,abstract type"}
# abstract type signature
A type entry `type T` in a [module signature][term.module-signature] that exposes the type name while concealing its representation.
:::

:::add{key=diag.CCS8460 kind=diagnostic parent=sec.modules.signatures code=CLEF6012}
# CCS8460
A module implementation does not conform to its module signature, or a client accesses a member not exported by the signature.
:::

:::add{key=diag.CCS8461 kind=diagnostic parent=sec.modules.signatures after=diag.CCS8460 code=CLEF6013}
# CCS8461
A client attempts to inspect or construct the hidden representation of an abstract type exposed through a module signature.
:::

:::add{key=rule.signature.seals-module kind=rule parent=sec.modules.signatures keyword=SHALL binds=term.party.implementation
       subject=term.module-signature}
Where a [module][term.module] is preceded by an inline [module signature][term.module-signature] or names a module signature in its header, the implementation SHALL seal that module behind that signature for all clients outside the module.
:::

:::add{key=rule.signature.conformance kind=rule parent=sec.modules.signatures keyword="SHALL NOT" binds=term.party.program
       subject=term.module-signature raises=diag.CCS8460}
A program SHALL NOT write a [module][term.module] sealed by a [module signature][term.module-signature] that omits a declared item, disagrees on a declared type, trait, or contract, or violates signature compatibility.
:::

:::add{key=rule.signature.hides-unlisted kind=rule parent=sec.modules.signatures keyword="SHALL NOT" binds=term.party.program
       subject=term.module-signature raises=diag.CCS8460}
A program SHALL NOT access, from outside a sealed [module][term.module], any declaration of that module not exported by its [module signature][term.module-signature].
:::

:::add{key=rule.signature.abstract-type.opaque kind=rule parent=sec.modules.signatures keyword="SHALL NOT" binds=term.party.program
       subject=term.module-signature.abstract-type raises=diag.CCS8461}
A program SHALL NOT construct, match, or access fields or cases of a type exposed by an [abstract type signature][term.module-signature.abstract-type] from outside its defining [module][term.module].
:::

:::add{key=rule.signature.abstract-type.default-comparison kind=rule parent=sec.modules.signatures keyword="SHALL NOT" binds=term.party.program
       subject=term.module-signature.abstract-type raises=diag.CCS8460}
A program SHALL NOT seal a type behind an [abstract type signature][term.module-signature.abstract-type] unless the implementing type supports [equality][term.comparison.equality] (where the signature lacks [noEquality][term.type-trait.no-equality]) and [ordering][term.comparison.ordering] (where the signature lacks [noComparison][term.type-trait.no-comparison] and noEquality), which clients may apply to the abstract type by default unless withheld by those traits.
:::

:::add{key=rule.signature.measure-opacity kind=rule parent=sec.modules.signatures keyword="SHALL NOT" binds=term.party.implementation
       subject=term.module-signature}
Where a [module signature][term.module-signature] exposes a [measure][term.measure] abstractly without its scale definition, the implementation SHALL NOT make the module's internal scale path for that measure visible to clients outside the [module][term.module].
:::
