---
key: spine-0161
title: Spine 161: access modifiers (public, internal, private)
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** `private` on a module declaration is file/block-scoped (visible only in the declaring source file for top-level file modules, or the declaring nested module block for nested modules, not in other files contributing to the same module path). The project owner's words: "1". The alternative considered was module-path-scoped `private`. The other calls in this set are proposals in their wording.

The second set of the modules layer. `public`, `internal`, and `private` are already word keywords (set 16), and `namespaces-and-modules.md` lines 539–583 specify accessibility modifiers on module declarations (values, functions, types, nested modules) and type members, with `public` as the default. This set enters `public`, `internal`, and `private` and settles that in a multi-file module `module A.B`, `private` is scoped strictly to the declaring file or nested `module M = ...` block.

```
accessibility modifier       default is public (on module declarations and type members)
├─ public                    accessible everywhere
├─ internal                  accessible only within the enclosing project
└─ private                   accessible only within its private scope
   ├─ on a type member       private to the enclosing type definition (or its enclosing module)
   └─ on a module declaration in a multi-file module A.B
      ├─ file/block-scoped: visible only in the declaring file or nested module block      (decided)
      └─ or module-path-scoped: visible across every file contributing to module A.B       (not chosen)
```

Where each entry comes from: the decision; `namespaces-and-modules.md`, "Accessibility Annotations" (lines 539–583); sets 2, 16, 28, 146, and 160.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What are the three accessibilities? | `public` (no restriction), `internal` (enclosing project only), and `private` (local encapsulation) | `term.accessibility`, `.public`, `.internal`, `.private` |
| What is the default accessibility when none is written? | `public` | `rule.accessibility.default-public` |
| May a program access an `internal` declaration from another project, or a `private` declaration from outside its private scope? | No, refused at compile time | `rule.accessibility.enforced` |
| May a `public` declaration expose a less-accessible (`internal` or `private`) type in its public signature? | No, refused | `rule.accessibility.no-leak` |
| In a multi-file module `module A.B`, what is the scope of `private`? | The declaring source file (or nested `module M = ...` block), not other files contributing to `A.B` (decided) | `rule.accessibility.private-file-or-block` |

**In a program.**

```clef
// File A
module MyLib.Core
let private secret = 42
let internal helper x = x + secret
let public api x = helper x

// File B (same project, after File A in sources order, same module path)
module MyLib.Core
let ok = helper 1         // accepted: internal is visible across the project
let bad = secret          // refused: secret is private to File A
```

| Written | Gives |
|---|---|
| `let x = 1` in a module | `public` by default |
| `let private x = 1` used inside the same file/block | accepted |
| `let private x = 1` used in another file contributing to the same module path | refused |
| `let internal x = 1` used in another module of the same project | accepted |
| `let internal x = 1` used from a different project | refused |
| `type private Hidden = { A: int }` then `let public expose () : Hidden = { A = 1 }` | refused: public signature exposes a `private` type |
| `type Counter = { Value: int } with member private this.Raw = this.Value` | `Raw` is accessible only within `Counter`'s enclosing module/file |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Every non-public declaration is checked at compile time and omitted from exported binary symbol tables | `namespaces-and-modules.md` line 571 |
| `internal` gives project-wide sharing across files contributing to a multi-file module even when `private` is file-scoped | `term.accessibility.internal` and `rule.accessibility.private-file-or-block` |
| No `InternalsVisibleTo` CLR attribute is entered | Clef has no CLR assemblies (and `InternalsVisibleTo` is inherited .NET prose on line 548) |

**Five calls I made.**

1. **Make `private` file/block-scoped in multi-file modules.** This was the question of the set, and it is decided so. In a language with open multi-file modules (set 160), if `private` meant "every file declaring `module A.B`", any other file could reopen `module A.B` and read its `private` helpers. File/block scoping gives clean three-level encapsulation: `private` (this file/nested block), `internal` (this project), `public` (everywhere).
2. **Enforce no-accessibility-leak (`rule.accessibility.no-leak`):** a `public` function or type cannot expose a `private` or `internal` type in its signature (and an `internal` declaration cannot expose a `private` type).
3. **Allow `private` on type representations (`type Cases = private | A | B`) as left to later sets** (signatures already cover abstract types cleanly in set 162, so whether `type T = private ...` is kept can be decided separately).
4. **Drop `InternalsVisibleTo` (CLR assembly attribute)** under Invariant 8.
5. **Two diagnostics with names and no codes,** for accessing an inaccessible declaration and for exposing a less-accessible type in a more-accessible signature.

**The alternative, not chosen.** Make `private` module-path-scoped: visible across every file contributing to the same module path `module A.B`, and hidden from all other module paths (matching the literal wording "private to the module" when multi-file modules merge into one environment).

**Left to later sets.**

- `private` / `internal` type representation modifiers (`type Cases = private | A | B`) vs abstract types in signatures.
- Interaction between `public`/`internal`/`private` and an explicit module signature.

**Found in the chapters, not resolved.**

- **`namespaces-and-modules.md` lines 547–548 are inherited F#/CLR text** referencing "enclosing assembly" and `InternalsVisibleTo`, and do not address how `private` behaves across Clef's open multi-file modules (lines 18–22).
- **Line 580 references "Struct constructor `type C private(x: int) : struct`" and line 582 references "Explicit property get or set",** neither of which exists in Clef's classless record/union model (set 28).

:::add{key=sec.modules.accessibility kind=section parent=ch.modules after=sec.modules.definitions}
# Accessibility
Visibility modifiers on module declarations and type members.
:::

:::add{key=term.accessibility kind=term parent=sec.modules.accessibility forms="accessibility,accessibilities,access modifier,access modifiers"}
# accessibility
The compile-time visibility of a declaration in a [module][term.module] or a [member][term.member] on a [type definition][term.type.definition]: `public`, `internal`, or `private`.
:::

:::add{key=term.accessibility.public kind=term parent=term.accessibility forms="public accessibility"}
# public
The [accessibility][term.accessibility] that places no visibility restriction on a declaration.
:::

:::add{key=term.accessibility.internal kind=term parent=term.accessibility after=term.accessibility.public forms="internal accessibility"}
# internal
The [accessibility][term.accessibility] restricting visibility of a declaration to the enclosing [project][term.party.project].
:::

:::add{key=term.accessibility.private kind=term parent=term.accessibility after=term.accessibility.internal forms="private accessibility"}
# private
The [accessibility][term.accessibility] restricting visibility of a declaration to its local defining scope.
:::

:::add{key=diag.accessibility.not-accessible kind=diagnostic parent=sec.modules.accessibility code=CLEF6002}
# inaccessible declaration
A program refers to a declaration or member whose accessibility does not permit access from that location.
:::

:::add{key=diag.accessibility.less-accessible-type kind=diagnostic parent=sec.modules.accessibility after=diag.accessibility.not-accessible code=CLEF6001}
# signature exposes a less-accessible type
A declaration exposes a type that is less accessible than the declaration itself.
:::

:::add{key=rule.accessibility.default-public kind=rule parent=sec.modules.accessibility keyword=SHALL binds=term.party.implementation
       subject=term.accessibility outcome=term.accessibility.public}
Where a declaration in a [module][term.module] or a [member][term.member] on a [type definition][term.type.definition] writes no [accessibility][term.accessibility] modifier, the implementation SHALL give it [public accessibility][term.accessibility.public].
:::

:::add{key=rule.accessibility.enforced kind=rule parent=sec.modules.accessibility keyword="SHALL NOT" binds=term.party.program
       subject=term.accessibility raises=diag.accessibility.not-accessible}
A program SHALL NOT refer to an [internal][term.accessibility.internal] declaration from outside its enclosing [project][term.party.project], or to a [private][term.accessibility.private] declaration or [member][term.member] from outside its private scope.
:::

:::add{key=rule.accessibility.no-leak kind=rule parent=sec.modules.accessibility keyword="SHALL NOT" binds=term.party.program
       subject=term.accessibility raises=diag.accessibility.less-accessible-type}
A program SHALL NOT expose a type of narrower [accessibility][term.accessibility] in the signature of a more accessible declaration or [member][term.member].
:::

:::add{key=rule.accessibility.private-file-or-block kind=rule parent=sec.modules.accessibility keyword=SHALL binds=term.party.implementation
       subject=term.accessibility.private}
For a [private][term.accessibility.private] declaration in a [module][term.module], the implementation SHALL limit its private scope to the declaring [source file][term.file-kind.source.source] (for a top-level file module) or the declaring nested module block (for a nested module), not other files contributing to the same module path.
:::
