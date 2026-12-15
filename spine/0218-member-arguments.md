---
key: spine-0218
title: Spine 218: member arguments and member-level generic parameters
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-15:** Option 1 — positional arguments only on type members, uniform with `let`-bound functions (omitting F#'s named `m(x = 1)` and optional `?x` member arguments under Invariant 8), plus member-level generic parameters `<'T>`. The project owner's words: `"1"`. The alternative considered was keeping F#-style named and optional member arguments. Set 146 is updated the same day. The other calls in this set are proposals in their wording.

Completes the member calling and declaration rules left open by set 146 (`0146-members.md`). Set 146 entered instance and static members on records, unions, and enumerations with no overloading on one type, and set 202 entered `gram.member-defn` with ordinary positional parameter patterns (`atomic-pat*`) and optional member-level generic parameters (`typar-defns?`, left open at set 146 line 82). Meanwhile, `type-definitions.md` lines 1082–1235 and `inference-application-resolution.md` lines 257–375 still carry F#'s inherited CLR-interop sections for **named arguments** (`c.Swap(second = 1, first = 2)`, `Form(Text = "Hello World")`) and **optional arguments** (`?arg2: int`, `?arg2 = Some 1`, caller-side default-value attributes), which exist in F# strictly for `.NET` method interop and cannot be written on `let`-bound functions.

Clef keeps member arguments strictly positional — omitting F#'s optional (`?x`) and named (`m(x = 1)`) member arguments under Invariant 8 (uniform with `let`-bound functions; optional inputs use explicit `Option<'T>` or a configuration record, with zero `?` parameter syntax and zero separate method-application-resolution phase).

```
member calls & declarations (continuing set 146 & set 202)
├─ member-level generics         static member Id<'T> (x: 'T) = x   (sets 120 & 135 rules apply)
└─ member arguments              positional only: match declared parameter patterns in order, uniform with function calls (decided 2026-12-15)
                                 (no ?x optional parameters, no m(x = 1) named arguments; use Option<'T> or a record)
```

Where each entry comes from: `type-definitions.md`, "Named Arguments to Method Members" and "Optional Arguments to Method Members" (lines 1082–1235); `inference-application-resolution.md` lines 257–375; sets 16, 36, 120, 135, 146, and 202.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| How are arguments matched when calling an instance or static member? | Strictly by position against the member's declared parameter patterns, uniform with function application (no named or optional argument omission) (decided 2026-12-15) | `rule.member.positional-arguments` |
| May an individual member declare its own generic parameter list `<'T>`? | Yes (e.g. `static member Id<'T> (x: 'T) = x`), distinct from the enclosing type's parameters and checked under sets 120 and 135 | `rule.member.generic-parameters` |

**In a program.**

```clef
type Config = { Retries: int; TimeoutMs: int }

type Client =
    { Host: string }
    member this.Connect (cfg: Config) = ...
    member this.Send (payload: string) (timeout: Option<int>) = ...
    static member Id<'T> (x: 'T) = x
```

| Written | Outcome |
|---|---|
| `client.Send "ping" None` | accepted (explicit `Option<int>`) |
| `client.Send "ping" (Some 500)` | accepted |
| `client.Connect { Retries = 3; TimeoutMs = 1000 }` | accepted (record carries named fields) |
| `Client.Id<int> 42` | accepted (member-level generic parameter) |
| `member this.Send (payload: string, ?timeout: int) = ...` | refused: no `?` optional parameter syntax in Clef |
| `client.Send(timeout = 500, payload = "ping")` | refused: no named member arguments in Clef |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `gram.member-defn` (set 202) and `gram.symbolic-keyword` (set 16) need no `?` parameter sigil and no `ident '=' expr` argument form | sets 16 and 202 |
| Member calls reuse set 36's application rules directly with zero CLR "method argument group" or settable-return-property resolution machinery | `rule.member.positional-arguments` and set 146 (no overloading) |
| A member's own generic parameters cannot shadow the enclosing type's generic parameters without obeying set 120's completeness rules | `rule.member.generic-parameters` and set 120 |

**Three calls I made.**

1. **Keep member arguments strictly positional and omit named and optional member arguments under Invariant 8.** Confirmed 2026-12-15. F# restricts named and optional arguments exclusively to CLR method members (never `let` functions) because `.NET` APIs rely on default parameters and C# named-argument interop. Clef has no classes (set 28), no member overloading (set 146), and no CLR target; keeping members on the same positional calling discipline as functions eliminates a large, asymmetric special case while records (`{ Retries = 3; TimeoutMs = 1000 }`) and `Option<'T>` already give clear, explicit named/optional inputs everywhere.
2. **Enter member-level explicit generic parameters (`rule.member.generic-parameters`) in the same set**, closing the final open bullet in set 146 (`0146-members.md` line 82) and matching `typar-defns?` already present in set 202's `gram.member-defn`.
3. **Enter zero new terms or diagnostics**, keeping absent F# features out of the spine per Invariant 8.

**The alternative, not chosen.** Keep F#-style named (`m(b = 2, a = 1)`) and optional (`?opt: int`, `?opt = Some 1`) arguments on tupled member parameters (still disallowing CLR caller-side `[<Optional; DefaultParameterValue>]` attributes and settable return properties, since Clef has no classes or CLR metadata), accepting that members carry a separate calling convention from `let`-bound functions.

**Left to later sets.**

- None for member arguments.

**Found in the chapters, not resolved.**

- **`type-definitions.md` lines 1082–1235** and **`inference-application-resolution.md` lines 257–375** are inherited F# CLR sections referencing `Console.WriteLine`, `Form(Text = "Hello World")`, `[<Optional>]`, `[<DefaultParameterValue>]`, and `abstract` class members — none of which exist in Clef.

:::add{key=rule.member.positional-arguments kind=rule parent=sec.types.definitions keyword=SHALL binds=term.party.implementation
       subject=term.member outcome=term.expression.application}
The implementation SHALL bind arguments in every call to an [instance member][term.member.instance] or [static member][term.member.static] strictly by position against the member's declared parameter patterns, uniform with [application][term.expression.application], without named-argument reordering or implicit optional-argument omission.
:::

:::add{key=rule.member.generic-parameters kind=rule parent=sec.types.definitions keyword=SHALL binds=term.party.implementation
       subject=term.member outcome=term.generic-parameter}
The implementation SHALL allow an individual [member][term.member] to declare its own explicit list of [generic parameters][term.generic-parameter] in addition to any generic parameters of its enclosing [type definition][term.type.definition], checking that list under the same completeness and purity rules as a module-level definition.
:::
