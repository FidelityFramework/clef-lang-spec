---
key: spine-0121
title: Spine 121: a recursive function used at another type in its own body
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** a recursive function that lists its generic parameters may be used at another type in its own body. The project owner's words: "Yes, with a list". The alternative considered was one type within its own `let rec`, list or no list. The other calls in this set are proposals in their wording.

The ninety-second set of the expression layer, and the twelfth on inference. Set 110 left "a recursive function used at another type inside its own body". Generalization makes a function generic once its type is found (set 110). Inside its own body, a recursive function is used before that.

```
let rec f … = … f … and g … = … f …            a use of f within the definitions of its own let rec
├─ f lists no generic parameters      f has one type there: it is not yet generic
│  ├─ let rec len xs = … len t …                    accepted; len is generic after the definition
│  └─ let rec show x = … show 1 … show "s" …        refused: an integer and a string, CCS8003
└─ f lists its generic parameters     let rec show<'a> (x: 'a) : int = … show 1 … show "s" …
   ├─ accepted: the list says what f is generic in before its body is read    (decided)
   │  └─ but not at a type that grows       let rec depth<'a> (x: 'a) … = … depth (x, x) …     refused: CCS8513
   └─ refused: a recursive function has one type in its own body, list or no list      (not chosen)
```

Where each entry comes from: `closed-set-type-constraints.md` §3.5 item 1; `inference-constraint-solving.md`, "Generalization"; sets 37, 110, 115 and 120.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Inside its own `let rec`, what type has a function that lists no generic parameters? | One type. It is not instantiated there | `rule.recursive.one-type-unless-listed` |
| And one that lists them? | It is generic there too, and each use is instantiated (decided) | set 120 and set 110. No rule here |
| May such a use supply, for a generic parameter, a larger type that contains that parameter? | No | `rule.recursive.instantiation-not-growing` |

**In a program.** I ran the F# column.

| Written | Gives | F# |
|---|---|---|
| `let rec len xs = match xs with \| Empty -> 0 \| _ :: t -> 1 + len t` | `List<'a> -> int` | the same, with F#'s list |
| `let rec show x = (if false then show 1 else 0) + (if false then show "s" else 0)` | refused: `x` would be an integer and a string | refused |
| `let rec show<'a> (x: 'a) : int = (if false then show 1 else 0) + (if false then show "s" else 0)` | `'a -> int` | the same |
| `let rec depth x n = if n = 0 then 0 else depth (x, x) (n - 1)` | refused: no type is the same as a pair of itself (set 115) | refused |
| `let rec depth<'a> (x: 'a) (n: int) : int = if n = 0 then 0 else depth (x, x) (n - 1)` | refused: `'a * 'a` is supplied for `'a` | accepted: `'a -> int -> int` |
| `let rec p x = q x and q y = (p 1, p "s")` | refused: `p` has one type within the two definitions | refused |
| `let rec p<'a> (x: 'a) : int = q x and q<'b> (y: 'b) : int = p 1 + p "s"` | accepted | the same |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| A function with a list is generic within its own `let rec` | set 120 makes each listed name a generic parameter of the definition, and set 110 instantiates at each use of a name whose definition has generic parameters |
| A function with no list is generic after its `let rec`, and not within it | set 110: generalization is of the type the definition is found to have |
| Every function of one `let rec … and …` is generalized together | set 37: each name stands for its function in every body of the group |
| `depth` with no list is refused as a mismatch | set 115: no type for `'a` makes `'a` and `'a * 'a` the same |

**Four calls I made.**

1. **A function that lists its generic parameters may be used at another type in its own body.** This was the question of the set, and it is decided so. Clef's own chapter requires it, and the list is complete (set 120), so nothing has to be found first.
2. **A growing type is refused, because every instantiation is compiled on its own.** `depth` at `'a` uses `depth` at `'a * 'a`, which uses it at a pair of pairs, without end. F# accepts it, because F# does not compile each instantiation on its own.
3. **The rule says the direct case, as the chapter does.** A type can also grow through two parameters: `let rec sw<'a, 'b> (x: 'a) (y: 'b) (n: int) : int = if n = 0 then 0 else sw y (x, x) (n - 1)`. The rule here does not refuse that, and neither does the chapter's wording. It is left open.
4. **The diagnostic is the chapter's, `CCS8513`.** The chapter marks its codes provisional.

**The alternative.** A recursive function has one type within its own `let rec`, with a list or without. The rule on growing types is then not needed, and `show<'a>` above is refused.

**Left to later sets.**

- Growth through more than one parameter, or through two functions. *Taken up by set 136.*
- The chapter's "verifying `decreases` termination across the specialized call graph", with contracts.
- A recursive value.

**Found in the chapters, not resolved.**

- **Clef's own chapter requires both halves.** `closed-set-type-constraints.md` §3.5 item 1: "CCS SHALL support finite cross-member recursion (e.g. `f<int>` calling `f<string>`)", and "CCS SHALL reject type-growing polymorphic recursion (where a recursive call instantiates an unconstrained outer parameter `'U` to a strictly larger constructed type containing `'U`, e.g. `'U ↦ Option<'U>`) with `CCS8513 [UnboundedPolymorphicRecursion]`".
- **The inherited chapter ties it to a "full signature".** `inference-constraint-solving.md` line 290: "If a definition has a full signature, early generalization applies and recursive calls at different types are permitted". Its example is `let rec f<'T> (x:'T) : 'T`. It does not say what makes a signature full.
- **F# accepts every growing case I ran,** `depth<'a>` and `sw<'a, 'b>`.
- **The catalogue has a code for a type that contains itself.** `error-handling.md` line 307: `CCS8005`, "Infinite type (a type variable occurs in its own solution)". Set 115 gives the mismatch, `CCS8003`, wherever no types make two types the same, and so does the row on `depth` with no list above. *Settled 2026-12-14 by set 165: infinite-type occurs-check failures raise dedicated `CCS8005`.*

:::add{key=diag.CCS8513 kind=diagnostic parent=sec.expressions.function-definitions code=CLEF4024}
# CCS8513
A recursive function is used, within its own definition, at a type that grows at each use.
:::

:::add{key=rule.recursive.one-type-unless-listed kind=rule parent=sec.expressions.function-definitions keyword=SHALL binds=term.party.implementation
       subject=term.recursive outcome=term.type.static}
Within the definitions of a `let rec`, the implementation SHALL give every use of a name that those definitions define, and that lists no [generic parameters][term.generic-parameter], the one [static type][term.type.static] of that name, with no [instantiation][term.instantiation].
:::

:::add{key=rule.recursive.instantiation-not-growing kind=rule parent=sec.expressions.function-definitions keyword="SHALL NOT" binds=term.party.program
       subject=term.recursive raises=diag.CCS8513}
A program SHALL NOT use a [recursive][term.recursive] function, within the definitions of its own `let rec`, at an [instantiation][term.instantiation] that supplies for a [generic parameter][term.generic-parameter] of the definition the use is in a type that contains that generic parameter and is not it.
:::
