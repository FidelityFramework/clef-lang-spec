---
key: spine-0136
title: Spine 136: growth of a type, measure or dimension across recursive calls
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** a `let rec` group is refused (`CCS8513`) whenever following its recursive instantiations can produce infinitely many distinct instantiations, even if the function is proved to terminate at run time. Asked whether a termination proof removes the danger, the project owner said: "What if they prove that it is not infinite? If there's still danger, then just go with 1." There is still danger: a termination proof (`decreases n`) proves each run stops in `n` steps for a runtime `n`, not that `n` is a single compile-time constant, so compile-time monomorphization would still need infinitely many specialized functions (`depth<int>`, `depth<int * int>`, ...). The alternative considered was a simpler conservative rule refusing any compound argument containing a generic parameter. The other calls in this set are proposals in their wording.

The hundred-and-seventh set of the expression layer. Set 121 decided that a recursive function that lists its generic parameters may be called at another type in its own body, and refused direct self-growth (`depth<'a> (x: 'a) = ... depth (x, x)` with `CCS8513`). It left two holes: a type that grows across **two parameters** (`sw<'a, 'b> x y = ... sw y (x, x)`), or across **two mutually recursive functions** (`p<'a>` calling `q<'a * 'a>` calling `p<'a * 'a>`). It also spoke only of types, while a measure (`grow<measure 'u> x = ... grow (x * x)`) or dimension (`'D -> 'D^2`) can grow without bound in the same way.

```
a let rec group whose functions list generic parameters
├─ following its recursive instantiations produces only finitely many distinct instantiations
│  ├─ let rec show<'a> (x: 'a) : int = ... show 1 ... show "s" ...                     accepted (set 121)
│  ├─ let rec flip<'a, 'b> (x: 'a) (y: 'b) (n: int) : int = ... flip y x (n - 1)       accepted: 2 instantiations
│  ├─ let rec f<'a, 'b> (x: 'a) (y: 'b) (n: int) : int = ... f 1 (x, x) (n - 1)        accepted: 3 instantiations
│  └─ let rec inv<measure 'u> (x: float<'u>) (n: int) : float = ... inv (1.0 / x) ...  accepted: 2 instantiations
└─ following its recursive instantiations can produce infinitely many distinct instantiations
   ├─ direct:       depth<'a> x = ... depth (x, x)                                     refused: CCS8513 (set 121)
   ├─ two params:   sw<'a, 'b> x y = ... sw y (x, x)                                   refused: CCS8513 (decided)
   ├─ mutual:       p<'a> x = ... q (x, x) and q<'b> y = ... p y                       refused: CCS8513
   └─ measure:      grow<measure 'u> (x: float<'u>) = ... grow (x * x)                 refused: CCS8513
```

Where each entry comes from: `closed-set-type-constraints.md` §3.5 item 1; sets 120, 121, 125 and 132.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| When is recursive instantiation across multiple parameters or mutually recursive functions refused? | Whenever following the recursive instantiations of the `let rec` group can produce infinitely many distinct instantiations of a definition (`CCS8513`, decided) | `rule.recursive.finite-instantiations` |
| Does that cover measure and dimension parameters as well as type parameters? | Yes (`'u -> 'u^2`, `'u -> 'u * m`, `'D -> 'D^2`) | the same rule |
| Are finite swaps, finite inversions and non-cyclic wraps accepted? | Yes (`flip y x`, `inv (1.0 / x)`, `f 1 (x, x)`) | each generates only finitely many distinct instantiations |

**In a program.**

| Written | Gives |
|---|---|
| `let rec flip<'a, 'b> (x: 'a) (y: 'b) (n: int) : int = if n = 0 then 0 else flip y x (n - 1)` | accepted: `'a -> 'b -> 'a` returns to `'a` itself (2 instantiations) |
| `let rec f<'a, 'b> (x: 'a) (y: 'b) (n: int) : int = if n = 0 then 0 else f 1 (x, x) (n - 1)` | accepted: `'a -> int` and `'b -> 'a * 'a -> int * int`, no parameter returns to itself (at most 3 instantiations) |
| `let rec sw<'a, 'b> (x: 'a) (y: 'b) (n: int) : int = if n = 0 then 0 else sw y (x, x) (n - 1)` | refused, `CCS8513`: two steps map `'a` to `'a * 'a` |
| `let rec p<'a> (x: 'a) (n: int) : int = if n = 0 then 0 else q (x, x) (n - 1)` and `q<'b> (y: 'b) (n: int) : int = if n = 0 then 0 else p y (n - 1)` | refused, `CCS8513`: `p -> q -> p` maps `'a` to `'a * 'a` |
| `let rec grow<measure 'u> (x: float<'u>) (n: int) : float = if n = 0 then 1.0 else grow (x * x) (n - 1)` | refused, `CCS8513`: `'u` maps to `'u^2`, which contains `'u` and is not the same measure as `'u` |
| `let rec step<measure 'u> (x: float<'u>) (n: int) : float = if n = 0 then 1.0 else step (x * 1.0<m>) (n - 1)` | refused, `CCS8513`: `'u` maps to `'u * m` |
| `let rec inv<measure 'u> (x: float<'u>) (n: int) : float = if n = 0 then 1.0 else inv (1.0 / x) (n - 1)` | accepted: `'u -> 1/'u -> 'u` returns to `'u` itself (2 instantiations) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Every accepted `let rec` group has a finite number of instantiations reachable from any call | if no cycle maps a parameter to a strictly different expression containing it, repeated substitution along cycles can only permute parameters or replace them by closed arguments, both finite |
| `inv<m>` (`'u -> 1/'u -> 'u`) is accepted, while `grow<m>` (`'u -> 'u^2`) is refused | composing `'u -> 1/'u` twice gives `'u`, which IS the same measure as `'u` (set 125); composing `'u -> 'u^2` gives `'u^2`, which is not |
| Set 121's direct rule is the 1-step case of this rule | composing one step is the call itself |

**Four calls I made.**

1. **Check composed cycles across the whole `let rec` group, not just direct self-calls.** This was the question of the set, and it is decided so. Set 121 left `sw<'a, 'b>` and mutual `p`/`q` unrefused, even though both produce infinite monomorphizations just as `depth<'a>` does, even when a runtime `decreases n` proves each call terminates.
2. **Include measures and dimensions, not only types.** In Clef every instantiation of a generic measure or dimension parameter can specialize conversions and types, and `'u -> 'u^2` or `'u -> 'u * m` generates infinitely many distinct measures just as `'a -> 'a * 'a` generates infinitely many types. Notice `'u -> 1/'u` is finite (period 2) and is accepted because the 2-step cycle returns to `'u` itself!
3. **Allow non-cyclic wrapping (`f 1 (x, x)`).** Checking cycles rather than forbidding any compound argument in a recursive call accepts finite programs whose arguments stabilize in a fixed number of steps.
4. **Reuse `CCS8513`.** No new diagnostic is needed; the failure is the same unbounded polymorphic recursion as in set 121.

**The alternative.** Simpler conservative check: inside a `let rec` group, refuse **any** recursive call that passes a compound type, measure or dimension containing a generic parameter of the group (not just along a cycle). That is slightly easier to explain and implement, and catches `sw`, `p`/`q`, `grow`, and `step`, at the cost of also refusing finite cases like `f 1 (x, x)` and `inv (1.0 / x)`.

**Left to later sets.**

- Which diagnostic code an infinite type from unification without a list has (`fun x -> x x` or `let rec depth x n = depth (x, x) (n - 1)`): `CCS8005` or `CCS8003`.

**Found in the chapters, not resolved.**

- **The chapter states only the single-parameter case.** `closed-set-type-constraints.md` §3.5 item 1 describes `CCS8513` as "where a recursive call instantiates an unconstrained outer parameter `'U` to a strictly larger constructed type containing `'U`, e.g. `'U ↦ Option<'U>`", and does not mention multi-parameter swaps, mutual recursion, or measure/dimension growth.

:::add{key=rule.recursive.finite-instantiations kind=rule parent=sec.expressions.function-definitions keyword="SHALL NOT" binds=term.party.program
       subject=term.recursive raises=diag.CCS8513}
A program SHALL NOT write a `let rec` group in which following the [instantiations][term.instantiation] of its [recursive][term.recursive] functions from a call can produce infinitely many distinct instantiations of a definition in the group.
:::
