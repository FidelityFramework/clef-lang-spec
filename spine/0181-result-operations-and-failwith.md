---
key: spine-0181
title: Spine 181: Result operations and no failwith
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** Clef has no `failwith` and no runtime panic/abort primitive (under Invariant 8, recoverable failures use `Result<'T, 'E>` and unreachable branches are eliminated by static proof); the eight native `Result.*` operations are supplied with demand-driven, tag-only discrimination. The project owner's words: "1". The alternatives considered were an uncatchable fatal `abort`/`trap` and keeping F#'s `failwith : string -> 'a` spelling as a fatal trap. The other calls in this set are proposals in their wording.

A follow-up to sets 13, 16, and 58. Set 58 entered `Option<'T>` and `Result<'T, 'E>` as supplied union definitions and left `Result.map`, `Result.bind`, and the other operations to a later set. `error-handling.md` lines 58–182 specify the eight native **`Result` module operations** (`Result.map`, `Result.mapError`, `Result.bind`, `Result.defaultValue`, `Result.defaultWith`, `Result.iter`, `Result.isOk`, `Result.isError`) with demand-driven, tag-only discrimination semantics (unused callbacks, fallbacks, and payloads remain deferred). Under Invariant 8, `failwith` and runtime panic primitives are not in Clef and get no entry.

```
error handling in Clef (zero exceptions; zero stack unwinding; errors are values)
├─ Result<'T, 'E>                supplied union (set 58): Ok of 'T | Error of 'E
├─ Result.* operations           map, mapError, bind, defaultValue, defaultWith, iter, isOk, isError
│  ├─ demand discipline          tag-only discrimination; unused callbacks, fallbacks & payloads stay deferred
│  └─ payload preservation       untouched payloads keep exact value, dimensional type, and resource identity
└─ failwith / unrecoverable runtime abort (string -> 'a)
   ├─ not in Clef at all (Invariant 8: use Result<'T, 'E> and static proofs; no entry)  (decided)
   ├─ uncatchable fatal trap/abort : string -> 'a                                       (not chosen)
   └─ F# spelling failwith : string -> 'a as an uncatchable fatal trap                  (not chosen)
```

Where each entry comes from: the decision; `error-handling.md` ("The Result Type", "Native Result Operations", "Exception Syntax Rejection"); sets 13, 16, 29, 39, 43, and 58.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Which core `Result` operations does Clef supply? | `Result.map`, `Result.mapError`, `Result.bind`, `Result.defaultValue`, `Result.defaultWith`, `Result.iter`, `Result.isOk`, and `Result.isError` with canonical signatures and explicit type-argument orders | `rule.result.operations.supplied` |
| Do `Result` operations force unused callbacks, fallbacks, or payloads? | No: demanding a `Result` operation inspects only the input's case tag and leaves unused callbacks, fallbacks, and payloads deferred (matching default demand and sharing, set 29) | `rule.result.operations.deferred-operands` |
| Does mapping one case of a `Result` alter the untouched case's payload? | No: an untouched payload retains its value, dimensional type, and resource identity without unauthorized conversion | `rule.result.operations.payload-preservation` |
| Does Clef have `failwith` (or `raise` / `try ... with`)? | No: recoverable failures use `Result<'T, 'E>` and unreachable branches are proved statically (under Invariant 8, `failwith` gets no entry) (decided) | none (Invariant 8) |

**In a program.**

```clef
let divide x y : Result<int, string> =
    if y = 0 then Error "division by zero"
    else Ok (x / y)
```

| Written | Gives |
|---|---|
| `Result.map (fun x -> x + 1) (Ok 41)` | `Ok 42` |
| `Result.map expensiveFn (Error "bad")` | `Error "bad"` (`expensiveFn` is never demanded) |
| `Result.defaultValue (expensiveFallback ()) (Ok 7)` | `7` (`expensiveFallback ()` is never demanded) |
| `Result.defaultWith (fun err -> handle err) (Error e)` | `handle e` (passes `e`, unlike `Option.defaultWith` which takes `unit`) |
| `Result.isOk (Ok (expensive ()))` | `true` (demands only the case tag, not `expensive ()`) |
| `Result.iter logOk (Error "bad")` | `()` (`logOk` is never demanded) |
| `failwith "oops"` | refused under Option 1: no `failwith` in Clef (name not in scope) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `try`, `finally`, `raise`, `reraise`, and `failwith` get no entries in the spine under Option 1 | Invariant 8 (`try` and `finally` remain reserved words in set 16) |
| Explicit `eager` arguments passed to `Result.*` still force at the application frontier as everywhere in Clef | set 29 and `error-handling.md` lines 124–126 |
| `Result.bind` keeps the error type `'e` fixed; changing the error type uses `Result.mapError` | `rule.result.operations.supplied` |
| Partial applications of `Result.*` retain their callback/fallback without forcing it at formation | `rule.result.operations.deferred-operands` |

**Four calls I made.**

1. **Drop `failwith` (and enter no runtime panic/abort primitive) under Invariant 8.** This is the question of the set. Clef has already dropped `try`/`with`/`finally`, `raise`, and `assert` (sets 13 and 16), and every partial operation is `required` (discharged at compile time, set 13). Keeping `failwith : string -> 'a` would reintroduce an unchecked escape hatch that lets any function claim any return type `'a` without proving unreachability.
2. **Enter all eight native `Result.*` operations and their exact demand-driven/deferred rules** directly from `error-handling.md` lines 58–182, closing the open item left by set 58 line 64.
3. **Do not enter `CCS8300` as a spine diagnostic,** because under Invariant 8 Clef has no exception constructs (set 16 already refuses `try` and `finally` as reserved words).
4. **Leave `Option.*` operations (`Option.map`, `Option.bind`, `Option.defaultValue`, `Option.defaultWith`, etc.) to a companion set** so this set focuses cleanly on `Result.*` and `failwith`.

**The alternatives.**
- **Supply an uncatchable fatal `abort` / `trap` (`string -> 'a`)** for unrecoverable hardware/invariant faults (which terminates the current actor turn as a Prospero supervisor fault or halts a bare-metal image, and can never be caught in Clef code).
- **Keep the F# spelling `failwith : string -> 'a`** as an uncatchable fatal trap (no exception object, no stack unwinding) for developer familiarity on fatal exits.

**Left to later sets.**

- `Option.*` module operations (`option-operations-representation.md`).
- Standard error union types (`ArithmeticError`, `IndexError`, `ParseError`, `IOError` in `error-handling.md` lines 183–204).

**Found in the chapters, not resolved.**

- **Three chapters still write `failwith "..."` in illustrative snippets:** `introduction.md` line 218, `lexical-filtering.md` line 247, and `namespace-and-module-signatures.md` line 407, while `error-handling.md` lines 249–251 forbid all exceptions and stack unwinding (`CCS8300`) and never define `failwith`.
- **`error-handling.md` line 231 writes `let result { ... }` (missing `=`)** in its illustrative `Result` computation expression snippet.

:::add{key=rule.result.operations.supplied kind=rule parent=sec.expressions.option-and-result keyword=SHALL binds=term.party.implementation
       subject=term.type.definition.union outcome=term.scope}
The implementation SHALL supply in [scope][term.scope] the `Result` module operations `Result.map<'a, 'b, 'e> : ('a -> 'b) -> Result<'a, 'e> -> Result<'b, 'e>`, `Result.mapError<'a, 'e, 'f> : ('e -> 'f) -> Result<'a, 'e> -> Result<'a, 'f>`, `Result.bind<'a, 'b, 'e> : ('a -> Result<'b, 'e>) -> Result<'a, 'e> -> Result<'b, 'e>`, `Result.defaultValue<'a, 'e> : 'a -> Result<'a, 'e> -> 'a`, `Result.defaultWith<'a, 'e> : ('e -> 'a) -> Result<'a, 'e> -> 'a`, `Result.iter<'a, 'e> : ('a -> unit) -> Result<'a, 'e> -> unit`, `Result.isOk<'a, 'e> : Result<'a, 'e> -> bool`, and `Result.isError<'a, 'e> : Result<'a, 'e> -> bool`.
:::

:::add{key=rule.result.operations.deferred-operands kind=rule parent=sec.expressions.option-and-result keyword="SHALL NOT" binds=term.party.implementation
       subject=term.demand}
When any `Result` module operation is [demanded][term.demand], the implementation SHALL NOT force unused callbacks, fallbacks, or payloads beyond inspecting the input `Result`'s case tag and evaluating only the branch selected by that case.
:::

:::add{key=rule.result.operations.payload-preservation kind=rule parent=sec.expressions.option-and-result keyword=SHALL binds=term.party.implementation
       subject=term.type.definition.union}
Where a `Result` module operation preserves an untouched `Ok` or `Error` payload (as in `Result.map`, `Result.mapError`, and `Result.bind`), the implementation SHALL retain that payload's exact value, dimensional [static type][term.type.static], and resource identity without unauthorized conversion.
:::
