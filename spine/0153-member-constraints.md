---
key: spine-0153
title: Spine 153: written member constraints (and no ^a)
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** Clef has no `^a` sigil — every generic parameter `'a` is resolved at compile time (no runtime types), so member constraints are written on ordinary `'a`, called with ordinary `x.Name` / `'a.Name` syntax, do not require `inline`, and compose with closed-set constraints (`'T : (A | B)`). The project owner's words: "there is no difference between `'a` and `^a` in clef since we have no runtime types. Go with 1. We want to be able to use member constraints with type sets right?" The set was drafted with `^a` and an `inline` requirement and rewritten the same day to drop both under Invariant 8; sets 26, 27, 123, and 146 are updated to match. The other calls in this set are proposals in their wording.

The hundred-and-twenty-fourth set of the expression layer. Sets 27, 123, and 146 each left "the written form of a member constraint, and a variable of the form `^a`". Set 27 entered `term.constraint.member` ("resolved at compile time, never left to run time"), Set 123 decided that `let inline double x = x + x` generalizes `x` over any type `+` applies to, and Set 146 decided that every member on one type has a distinct name (no overloading). Because Clef monomorphizes every generic parameter `'a` at compile time and has no runtime types, there is no distinction between `'a` and F#'s `^a`: Clef drops `^a` altogether, writes member constraints on ordinary `'a`, calls them directly via `x.Name` / `'a.Name`, and lets them combine with closed-set constraints (`'T : (A | B)`).

```
member constraint (written on ordinary 'a; resolved at compile time; no ^a sigil; no inline required)
├─ constraint form                 when 'a : (member Name : T1 -> T2)
│                                  when 'a : (static member Zero : 'a)
│                                  when ('a or 'b) : (static member (+) : 'a * 'b -> 'c)
├─ calling a constrained member    x.Speak ()  and  'a.Zero  (unambiguous by set 146)      (decided)
├─ with closed-set constraints     when 'T : (Vec2 | Vec3) and 'T : (static member Zero : 'T)
│                                  checked against every member of the closed set at the definition site
└─ ^a sigil                        not in Clef (decided: removed from gram.typar in set 26; Invariant 8)
```

Where each entry comes from: the decision; `types-and-type-constraints.md`, "Member Constraints" and "Static Member Witnesses"; `closed-set-type-constraints.md` §3.1 item 4; sets 26, 27, 123, and 146.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Does Clef have `^a`? | No: every `'a` is resolved at compile time; `^ident` is removed from `gram.typar` in set 26 (decided) | none (Invariant 8) |
| Do member constraints require `inline`? | No: any generic definition (including recursive definitions) may declare a member constraint on `'a` (decided) | `rule.member-constraint.satisfied` |
| When does a concrete type meet `'a : (member Name : Sig)` or `('a or 'b) : (static member Name : Sig)`? | When the named type (or either type in `or`) declares that instance or static member with a matching signature (or is a built-in type supporting that operation) | `rule.member-constraint.satisfied`, `rule.member-constraint.required` |
| How is a constrained member called in the body? | With ordinary member call syntax (`x.Name args` or `'a.Name args`) (decided) | `rule.member-constraint.direct-call` |
| May a parameter carry both a closed-set constraint and a member constraint? | Yes: checked against every member of the closed set at the definition site (decided) | `rule.member-constraint.with-closed-set` |

**In a program.**

```clef
let zero<'a when 'a : (static member Zero : 'a)> () : 'a = 'a.Zero
let speak<'a when 'a : (member Speak : unit -> string)> (x: 'a) : string = x.Speak ()
let sumZero<'a when 'a : (static member Zero : 'a) and 'a : (static member (+) : 'a * 'a -> 'a)> (xs: array<'a>) : 'a = ...
let origin<'T when 'T : (Vec2 | Vec3) and 'T : (static member Zero : 'T)> () : 'T = 'T.Zero
```

| Written | Gives |
|---|---|
| `zero<Vec2> ()` (where `Vec2` has `static member Zero = { X = 0.0; Y = 0.0 }`) | `{ X = 0.0; Y = 0.0 }` |
| `zero<string> ()` (where `string` has no `Zero`) | refused: `string` does not satisfy `static member Zero : string` |
| `let rec repeatAdd<'a when 'a : (static member (+) : 'a * 'a -> 'a)> (n: int) (x: 'a) : 'a = ...` | accepted: recursive functions may carry member constraints without `inline` |
| `let bad<'T when 'T : (Vec2 | string) and 'T : (static member Zero : 'T)> () = 'T.Zero` | refused at the definition site: `string` in the closed set lacks `static member Zero : string` |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Every member constraint is resolved completely at compile time with zero runtime dispatch | set 27, `rule.constraint.member.not-left-to-run-time` |
| Calling `x.Speak ()` on `x : 'a` is never ambiguous once `'a` has a `member Speak` constraint | set 146, `rule.member.names-differ` (a type has at most one member per name) |
| Removing `^ident` from `gram.typar` also eliminates the `m ^u` measure-exponent ambiguity noted in set 26 | set 26, changed |
| `inline` stays purely call-site expansion (set 137) plus unannotated operator generalization (`let inline double x = x + x`, set 123); written member constraints work on ordinary functions too | `rule.member-constraint.satisfied` and set 137 |
| Inside a closed-set function without `match 'T with`, calling `'T.Zero` or `x.Speak ()` is checked uniformly across every member of the closed set | `rule.member-constraint.with-closed-set` (matching `closed-set-type-constraints.md` §3.1 item 4) |

**Four calls I made.**

1. **No `^a` sigil, clean `x.Name` / `'a.Name` calls, no `inline` requirement, and composition with closed-set constraints.** Decided directly by the project owner. Removing `^a` eliminates an F#/CLR artifact (where `'a` was erased to CLR generics and `^a` was statically resolved) that has no meaning in Clef.
2. **Checking a combined closed-set + member constraint at the definition site** matches `closed-set-type-constraints.md` §3.1 item 4 ("any operation/witness used on a value of type `'T : S` SHALL have a valid witness at every instantiated member ... checked at the definition site").
3. **A member signature inside a member constraint cannot itself have generic parameters,** matching `types-and-type-constraints.md` line 349.
4. **One diagnostic with a name and no code,** for a type (or member of a closed set) that lacks the member required by a member constraint.

**The alternatives, not chosen.**
- **Keep F#'s `^a` sigil and `inline` requirement.**
- **Keep F#'s explicit witness-call syntax `(^a : (member Speak : unit -> string) x)`.**
- **Drop user-written member constraints altogether.**

**Changed in earlier sets.**

- Set 26: `| '^' ident` removed from `gram.typar`.
- Set 27: `member-constraint` added to `gram.constraint` (with `gram.member-constraint` and `gram.member-sig`), using `named-typar` (`'ident`).
- Set 123 and Set 146: member constraints / `^a` marked settled by set 153.

**Found in the chapters, not resolved.**

- **`types-and-type-constraints.md` lines 325–360, `expressions.md` lines 1710–1727, and `native-type-universe.md` §6.3 assume F#'s `^a` sigil, `inline` requirement, and `(^a : (member ...) a)` call syntax.** The decision removes `^a` and the witness-call wrapper because Clef has no runtime types and no member overloading.
- **`closed-set-type-constraints.md` §3.1 item 4 aligns with `rule.member-constraint.with-closed-set`:** uniform operations/witnesses on a closed-set parameter `'T : S` must hold at every member of `S`, checked at the definition site.
- **`error-handling.md` has no diagnostic code** for a missing member on a member constraint.

:::add{key=diag.member-constraint.not-met kind=diagnostic parent=sec.types.generic-parameters after=diag.CCS8502 code=CLEF3030}
# member constraint not met
A type supplied for a generic parameter, or a member of its closed-set constraint, does not declare the member required by its member constraint.
:::

:::add{key=rule.member-constraint.satisfied kind=rule parent=sec.types.generic-parameters keyword=SHALL binds=term.party.implementation
       subject=term.constraint.member}
The implementation SHALL treat a concrete [static type][term.type.static] as meeting a [member constraint][term.constraint.member] on a [generic parameter][term.generic-parameter] where its [type definition][term.type.definition] declares a matching [instance member][term.member.instance] or [static member][term.member.static] (or where a built-in type supports that operation), and for a multi-parameter `or` constraint where at least one of the listed types declares it.
:::

:::add{key=rule.member-constraint.required kind=rule parent=sec.types.generic-parameters keyword="SHALL NOT" binds=term.party.program
       subject=term.constraint.member raises=diag.member-constraint.not-met}
A program SHALL NOT supply, for a [generic parameter][term.generic-parameter] carrying a [member constraint][term.constraint.member], a [static type][term.type.static] that does not meet that constraint.
:::

:::add{key=rule.member-constraint.direct-call kind=rule parent=sec.types.generic-parameters keyword=SHALL binds=term.party.implementation
       subject=term.constraint.member}
Within a definition whose [generic parameter][term.generic-parameter] `'a` carries a [member constraint][term.constraint.member], the implementation SHALL allow calling that constrained [instance member][term.member.instance] as `x.Name` on a value `x` of type `'a` and that constrained [static member][term.member.static] as `'a.Name`.
:::

:::add{key=rule.member-constraint.with-closed-set kind=rule parent=sec.types.generic-parameters keyword="SHALL NOT" binds=term.party.program
       subject=term.constraint.member raises=diag.member-constraint.not-met}
A program SHALL NOT place both a [closed-set constraint][term.constraint.closed-set] and a [member constraint][term.constraint.member] on a [generic parameter][term.generic-parameter] where any member of the closed set fails to meet the member constraint.
:::
