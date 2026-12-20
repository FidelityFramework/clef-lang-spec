---
title: "Patterns"
weight: 210
category: Language
status: normative
---

Patterns are used to perform simultaneous case analysis and decomposition on values together with
the `match`, `try...with`, `function`, `fun`, and `let` expression and declaration constructs. Rules are
attempted in order from top to bottom and left to right. The syntactic forms of patterns are shown
in the subsequent table.

```fsgrammar
rule :=
    pat pattern-guard~opt -> expr       -- pattern, optional guard and action

pattern-guard := when expr

pat :=
    const                               -- constant pattern
    long-ident pat-param~opt pat~opt    -- named pattern
    _ -- wildcard pattern
    pat as ident                        -- "as" pattern
    pat '|' pat                         -- disjunctive pattern
    pat '&' pat                         -- conjunctive pattern
    pat :: pat                          -- list cons or contiguous head and tail
    pat : type                          -- pattern with type constraint
    pat , ... , pat                     -- tuple pattern
    ( pat )                             -- parenthesized pattern
    list-pat                            -- empty list
    array-pat                           -- array pattern
    record-pat                          -- record pattern
    :? atomic-type                      -- legacy syntax rejected in native Clef (CCS8500; see closed-set-type-constraints.md)
    :? atomic-type as ident             -- legacy syntax rejected in native Clef (CCS8500; see closed-set-type-constraints.md)
    null                                -- tooling compatibility syntax; not native Clef
    attributes pat                      -- pattern with attributes

list-pat :=
    Empty

array-pat :=
    '[' ']'
  | '[' pat ( (';' | newline-at-col) pat )* ';'? ']'

record-pat :=
    { field-pat ; ... ; field-pat }

atomic-pat :=
    pat : one of
            const long-ident list-pat record-pat array-pat ( pat )
            :? atomic-type
            null _

field-pat := long-ident = pat

pat-param :=
    | const
    | long-ident
    | [ pat-param ; ... ; pat-param ]
    | ( pat-param , ..., pat-param )
    | long-ident pat-param
    | pat-param : type
    | <@ expr @>
    | <@@ expr @@>
    | null

pats := pat , ... , pat
field-pats := field-pat ; ... ; field-pat
rules := '|'~opt rule '|' ... '|' rule
```

Patterns are elaborated to expressions through a process called _pattern match compilation_. This
reduces pattern matching to _decision trees_ which operate on an input value, called the _pattern input_.
The native decision tree is composed of the following constructs. Grammar
productions retained for tooling compatibility do not by themselves admit a
native operation; in particular, see [Null Patterns](#null-patterns).

- Conditionals on integers and other constants
- Switches on union cases
- Value definitions
- An array of pattern-match targets referred to by index

The implementation shall reject runtime type tests and downcasts
(`:?` and `:?>`) with `CCS8500`. [Static type matching](closed-set-type-constraints.md)
dispatches at compile time over finite closed sets.

## Simple Constant Patterns

The pattern `const` is a _constant pattern_ which matches values equal to the given constant. For
example:

```fsharp
let rotate3 x =
    match x with
    | 0 -> Some "two"
    | 1 -> Some "zero"
    | 2 -> Some "one"
    | _ -> None
```

In this example, the constant patterns are 0, 1, and 2. A constant pattern follows
the source literal rules in [Simple Constant Expressions](expressions.md#simple-constant-expressions),
including the restrictions on representation-selecting numeric suffixes.

The constant and pattern input have the same checked type, including numeric
dimension. The pattern elaborates to Clef's ordinary typed equality operation
with the input and constant as its two arguments. It succeeds when that
operation returns `true`; otherwise selection continues with the next rule.
The hosted representation of the literal does not choose an integer width or
erase its dimension. Character patterns compare the actual character, real
patterns use real equality, string patterns compare contents rather than storage
addresses, and unit patterns retain the ordinary unit equality contract.
These rules do not depend on a managed runtime or external core library call.

## Named Patterns

Patterns in the following forms are _named patterns_ :

```fsgrammar
Long-ident
Long-ident pat
Long-ident pat-params pat
```

An unqualified identifier beginning with a character outside Unicode
category `Lu` denotes a _variable pattern_. It binds the input value and
has the input type.

For a qualified name or a name beginning with an uppercase letter,
[pattern name resolution](inference-name-resolution.md#name-resolution-in-patterns)
determines whether the name denotes a union case, active pattern case or
literal value. If the name is a single uppercase identifier and does not
resolve, it denotes a variable pattern. The implementation may issue a
warning for such a binding.

### Union Case Patterns

A [union case pattern](discriminated-union-representation.md) has the form
`long-ident` for a case with no payload and `long-ident pat` for a case
with arguments. Selection tests the case label and, if it matches,
matches the payload against the argument patterns.

```fsharp
type Data =
    | Kind1 of int * int
    | Kind2 of string * string

let data = Kind1(3, 2)

let result =
    match data with
    | Kind1 (a, b) -> a + b
    | Kind2 (s1, s2) -> s1.Length + s2.Length
```

In the example, `result` is `5`. A pattern may refer to named case fields.
Semicolons separate multiple field names.

```fsharp
type Shape =
    | Rectangle of width: float * height: float
    | Square of width: float

let getArea (s: Shape) =
    match s with
    | Rectangle (width = w; height = h) -> w*h
    | Square (width = w) -> w*w
```

If a union type carries the `requireQualifiedAccess` trait, writing the bare name of one of its cases in pattern position SHALL be refused at compile time (it does not silently bind as a pattern variable).

### Literal Patterns

If `long-ident` from [§](patterns.md#named-patterns) resolves to a `let literal` definition **and** either begins with an uppercase letter (such as `Case1`) or is written as a qualified name (such as `Limits.maxEntries`), the pattern is a literal pattern equivalent to the corresponding constant pattern. An unqualified lowercase identifier in pattern position always binds a fresh pattern variable (never matching a lowercase `let literal`).

In the following example, the `let literal` binding modifier ([§](namespaces-and-modules.md#literal-definitions-in-modules)) defines two uppercase literals used in a match expression:

```clef
let literal Case1 = 1

let literal Case2 = 100

let result =
    match 100 with
    | Case1 -> "Case1"
    | Case2 -> "Case2"
    | _ -> "Some other case"
```

The result is the string `"Case2"`.

### Active Patterns

If `long-ident` from [§](patterns.md#named-patterns) resolves to an _active pattern case name `CaseNamei`_ then the pattern is an
active pattern. The rules for name resolution in patterns ([§](inference-name-resolution.md#name-resolution-in-patterns)) ensure that `CaseNamei` is
associated with an _active pattern function `f`_ in one of the following forms:

- `(| CaseName |) inp`

  Single case. The function shall accept the value being matched as its sole argument. Its result may have any type.

- `(| CaseName |_|) inp`

  Partial. The function shall accept the value being matched as its sole argument and return a value of type `option<_>`.

- `(| CaseName1 | ...| CaseNamen |) inp`

  Multi-case. The function shall accept the value being matched as its sole argument and return a value of type `Choice<_,...,_>` with one alternative per case name (`n <= 7`).

- `(| CaseName |) arg1 ... argn inp`

  Single case with parameters. The function shall accept `n+1` arguments. The last argument (`inp`) is the value being matched. The result may have any type.

- `(| CaseName |_|) arg1 ... argn inp`

  Partial with parameters. The function shall accept `n+1` arguments and return a value of type `option<_>`. Its last argument (`inp`) is the value being matched.

No other active pattern form is permitted. The following partial multi-case form is invalid.

```fsharp
(|CaseName1| ... |CaseNamen|_|)
```

When an active pattern function takes arguments, the `pat-params` are interpreted as expressions
that are passed as arguments to the active pattern function. The `pat-params` are converted to the
syntactically identical corresponding expression forms and are passed as arguments to the active
pattern function `f`.

At runtime, the function `f` is applied to the pattern input, along with any parameters. The pattern
matches if the active pattern function returns `v` , `ChoicekOfN v` , or Some `v` , respectively, when applied
to the pattern input. If the pattern argument `pat` is present, it is then matched against `v`.

**EXAMPLE 1**  Two partial active patterns distinguish positive and negative inputs.

```fsharp
let (|Positive|_|) inp = if inp > 0 then Some(inp) else None
let (|Negative|_|) inp = if inp < 0 then Some(-inp) else None

match 3 with
| Positive n -> printfn "positive, n = %d" n
| Negative n -> printfn "negative, n = %d" n
| _ -> printfn "zero"
```

**EXAMPLE 2**  A multi-case active pattern selects one of three cases.

```fsharp
let (|A|B|C|) inp = if inp < 0 then A elif inp = 0 then B else C

match 3 with
| A -> "negative"
| B -> "zero"
| C -> "positive"
```

**EXAMPLE 3**  The parameterized pattern takes a divisor as its first argument.

```fsharp
let (|MultipleOf|_|) n inp =
    if n <> 0 && inp % n = 0 then Some (inp / n) else None

match 16 with
| MultipleOf 4 n -> printfn "x = 4*%d" n
| _ -> printfn "not a multiple of 4"
```

An active pattern function shall execute only when required by left-to-right,
top-to-bottom pattern selection. It may execute more than once for the same
input in a single match. The precise count is implementation-dependent.

**EXAMPLE 4**  For input `0` the constant pattern succeeds without either
function executing. For input `1` only `A` is needed. For input `2`, `B` is
tried after `A` fails.

```clef
let (|A|_|) x = if x = 1 then Some () else None
let (|B|_|) x = if x = 2 then Some () else None

let f x =
    match x with
    | 0 -> 0
    | A -> 1
    | B -> 2
    | _ -> 3
```

NOTE  [Active patterns for compositional recognition](/docs/design/language/standing-art-clef-metaprogramming/#active-patterns-for-compositional-recognition)
illustrates their use in a compiler traversal.

## “As” Patterns

An “as” pattern is of the following form:

```fsgrammar
pat as ident
```

The “as” pattern defines `ident` to be equal to the pattern input and matches the pattern input
against `pat`. For example:

```fsharp
let t1 = (1, 2)
let (x, y) as t2 = t1
printfn "%d-%d-%A" x y t2 // 1- 2 - (1, 2)
 
```

This pattern binds `x` to `1`, `y` to `2` and `t2` to `(1, 2)`.

## Wildcard Patterns

The pattern `_` is a wildcard pattern and matches any input. For example:

```fsharp
let categorize x =
    match x with
    | 1 -> 0
    | 0 -> 1
    | _ -> 0
```

In the example, if `x` is `0`, the match returns `1`. If `x` has any other value, the match returns `0`.

## Disjunctive Patterns

A disjunctive pattern matches an input value against one or the other of two patterns:

```fsgrammar
pat | pat
```

The implementation shall try the first pattern and, if it fails, the second pattern against the same input. Both patterns shall bind the same variables with the same types.

**EXAMPLE**

```fsharp
type Date = Date of int * int * int

let isYearLimit date =
    match date with
    | (Date (year, 1, 1) | Date (year, 12, 31)) -> Some year
    | _ -> None

let result = isYearLimit (Date (2010,12,31))
```

The second alternative matches, so `result` is `Some 2010`.

## Conjunctive Patterns

A conjunctive pattern succeeds if both subpatterns match the same input. A successful match supplies the bindings of both subpatterns.

```fsgrammar
pat1 & pat2
```

**EXAMPLE**  Both patterns match `56`. They bind `m` to `14` and `n` to `8`,
so `result` is `22`.

```clef
let (|MultipleOf|_|) n inp =
    if n <> 0 && inp % n = 0 then Some (inp / n) else None

let result =
    match 56 with
    | MultipleOf 4 m & MultipleOf 7 n -> m + n
    | _ -> 0
```

## List Patterns

Singly-linked arena cons lists (`list<'T>`) match exclusively against the canonical empty constructor **`Empty`** (tag `0` arena sentinel) and right-associative **`pat :: pat`** (`Cons`, tag `1`):

```fsharp
let rec sumList (xs: list<int>) : int =
    match xs with
    | Empty -> 0
    | h :: t -> h + sumList t
```

The empty bracket pattern `[]` does **not** match `list<'T>` (it matches contiguous buffers exclusively).

<a id="array-and-view-patterns"></a>

## Array and View Patterns (`[]`, `[ p1; ...; pn ]`, and Zero-Copy `head :: tail`)

Contiguous buffers (`array<'T>`, `View<'T>`, and `ReadOnlyView<'T>`) support both fixed-length bracket patterns and zero-copy `head :: tail` view destructuring:

```fsgrammar
array-pat :=
    '[' ']'
  | '[' pat ( (';' | newline-at-col) pat )* ';'? ']'

cons-pat :=
    pat '::' pat
```

- **Fixed-length patterns (`[]`, `[ p1; ...; pn ]`):** Match `array<'T>`, `View<'T>`, or `ReadOnlyView<'T>` when `memref.dim = n` (`0` for `[]`). All element loads `0 <= k < n` are dominated by `memref.dim = n` and discharged statically in `QF_LIA`. Deprecated `[| pat ; ... ; pat |]` emits **`CCS8520`**.
- **Zero-copy `head :: tail` lens (`p1 :: ... :: pk :: tailPat`):**
  - Coalesces `k` consecutive heads into a single `memref.dim >= k` guard, `k` bounds-elided element loads, and a single O(1) `memref.subview %xs[k][dim - k][1]` (or O(1) `{ buf, off + k, len - k }` on JSIR) with zero allocation.
  - **Tail type and access (`CCS8503`).** For `array<'T>` and `View<'T>`, the Tier 1 nominal type of `tailPat` shall be `View<'T>` regardless of access coeffects. Its effective access is the intersection of the input's permission and `ReadWrite` (`tail.permitted = projectPerm scrut.permitted ReadWrite`). A write through the tail of a `ReadOnly` array is rejected with `CLEF4029`. For `ReadOnlyView<'T>`, the tail type shall be `ReadOnlyView<'T>` with `ReadOnly` access.
  - **Termination & `QF_LIA` exhaustiveness:** ProofKernel records `tail.Length = scrut.Length - k` and `scrut.Length >= k`, discharging `decreases (View.length xs)` and `QF_LIA` exhaustiveness (`dim = 0 \/ dim >= 1`, or `dim = 0 \/ ... \/ dim = k - 1 \/ dim >= k`) without requiring a `_` catch-all. Non-exhaustive contiguous matches fail closed with **`CCS8521 [NonExhaustiveContiguousMatch]`**.
  - **Fail-closed unannotated disambiguation:** Matching an unannotated, unconstrained parameter solely against `h :: t` (with no `[]`, `Empty`, annotation, or closed-set constraint) fails closed with **`CCS8522 [AmbiguousConsPattern]`**.
  - **Transitive access propagation.** An extracted head or tail inherits the intersection of the parent's permission and the child's intrinsic permission (`parent.permitted &&& child.intrinsicPermitted`). A nested write through a `ReadOnly` container is rejected with `CLEF4029`.

```fsharp
let rec sumView (xs: ReadOnlyView<int>) : int =
    match xs with
    | [] -> 0
    | h :: t -> h + sumView t

let firstTwoOrSum (arr: array<int>) : int =
    match arr with
    | [] -> 0
    | [ a ] -> a
    | a :: b :: rest -> a + b + View.length rest
```

## Type-annotated Patterns

A _type-annotated pattern_ specifies the type of the value to match to a pattern.

```fsgrammar
pat : type
```

For example:

```fsharp
let rec sum xs =
    match xs with
    | Empty -> 0
    | (h : int) :: t -> h + sum t
```

The type annotation constrains `h` to `int` before checking the pattern. `Empty` selects a list, so `xs` and `t` have type `list<int>` and `sum` has type `list<int> -> int`.

## Record Patterns

The following is a _record pattern_ :

```fsgrammar
{ long-ident1 = pat1 ; ... ; long-identn = patn }
```

For example:

```fsharp
type Data = { Header:string; Size: int; Names: string list }

let totalSize data =
    match data with
    | { Header = "TCP"; Size = size; Names = names } -> Some (size + List.length names * 12)
    | { Header = "UDP"; Size = size } -> Some size
    | _ -> None
```

The implementation shall resolve each `long-identi` as a field label in a record expression. Together the labels shall identify a unique Clef record type. A pattern may omit fields.

## Array Patterns

See [Array and View Patterns](#array-and-view-patterns) above. Legacy `[| pat ; ... ; pat |]` is deprecated (`CCS8520`) in favor of `[ pat ; ... ; pat ]` and `[]`.

## Null Patterns

The grammar retains `null` for diagnostics. Under
[Null-Freedom](error-handling.md#null-freedom), the implementation shall
reject a null pattern with `CCS8010`. It shall not interpret the pattern
as a wildcard, constructor tag or runtime null test.

A program shall represent absence through its declared boundary contract
and an admitted optional value.

## Guarded Pattern Rules

_Guarded pattern rules_ have the following form:

```fsgrammar
pat when expr
```

For example:

```fsharp
let categorize x =
    match x with
    | _ when x < 0 -> - 1
    | _ when x > 0 -> 1
    | _ -> 0
```

The guard on a rule is demanded only after the match value matches the corresponding pattern.
Rules are considered in source order. A false guard continues with the next rule; a successful
rule prevents later guards and bodies from being evaluated. A guard's effects are therefore
neither unconditional match setup nor work that may be moved ahead of the pattern test.
For example, the following evaluates to `2` with no output.

```fsharp
match (1, 2) with
| (3, x) when (printfn "not printed"; true) -> 0
| (_, y) -> y
```

### Exhausted Match Rules

Every `match` expression carries a compile-time exhaustiveness obligation: the compiler SHALL prove that at least one arm is selected for every admitted scrutinee value (taking active `when` guards and path premises into account). A `match` expression whose exhaustiveness is not proved SHALL be refused at compile time rather than failing at run time.

Selection preserves the ordered rule semantics above. A false guard proceeds to the next rule, including another rule for the same constructor. Effects of already demanded pattern tests and guards occur in their established order; no later body is evaluated and no payload is extracted from a constructor that failed its test. A match inside an undemanded computation remains deferred under the ordinary evaluation policy.

## Pattern Match Lowering

Pattern matching is compiled through a process called _pattern match compilation_, which transforms
high-level pattern constructs into decision trees composed of conditionals and value extractions.

### Decision Tree Structure

Baker elaborates pattern tests, selected bindings, guards and fallthrough into explicit PHG
decisions. A shallow `CaseElimination` selects a constructor. A constant pattern uses
ordinary typed equality and boolean selection; source guards also use `IfThenElse`.
Nested patterns introduce further decisions inside the selected branch. The scrutinee
retains one shared identity throughout those decisions.

For example:

```fsharp
match x with
| Case1 -> body1
| Case2 -> body2
```

Has the following logical decision structure:

```
IfThenElse(
    guard: <test for Case1>,
    then: body1,
    else: IfThenElse(
        guard: <test for Case2>,
        then: body2,
        else: <match failure>
    )
)
```

This notation describes selection and failure, not a requirement to materialize tag loads or
target comparisons in Baker. Alex navigates the settled decisions at their actual Huet zipper
occurrences and composes physical operations through Elements, Patterns and Witnesses. It
does not reconstruct source pattern ordering or move guard evaluation between regions.

Because every admitted `match` expression has its exhaustiveness proved statically before lowering, Baker witnesses the proved decision tree directly with no silent runtime fallback or unguarded payload read. Alex navigates the settled decision occurrences in order, preserving pattern-test and guard order through target lowering.

### Record Pattern Extraction

Record patterns extract field values using `FieldGet` operations. For example:

```fsharp
match person with
| { Name = n; Age = a } -> ...
```

Each field binding (`n`, `a`) retains its source definition identity and receives a typed
`FieldGet` from the scrutinee. This is a projection of the existing record; it does not construct
a second record. Wildcard fields do not supply a substitute payload type: projection and
layout use the instantiated source record declaration.

### Selected Binding and Guard Order

The implementation shall extract the pattern-bound variables used by a guard after establishing the corresponding pattern facts and before evaluating the guard. Each binding belongs to the selected pattern's scope. The implementation shall not hoist a binding ahead of a refutable constructor or component test.

```fsharp
match person with
| { Age = a } when a < 18 -> "minor"
| _ -> "adult"
```

The guard `a < 18` references `a`. This record pattern is irrefutable for its record type, so its
binding precedes the guard in the reached rule:

```
Sequential [
    Binding("a", FieldGet(scrutinee, "Age"))
    IfThenElse(
        guard: a < 18,
        then: "minor",
        else: "adult"
    )
]
```

For a refutable pattern, the order is instead: test the pattern, enter the selected scope,
extract the required bindings, then evaluate the guard. A false guard follows the original
later rules, including another rule for the same constructor. Baker constructs these scopes
and continuations during saturation. A later physical traversal shall preserve them.

### Union Case Pattern Extraction

Union case patterns with payloads compile similarly:

```fsharp
match opt with
| Some x when x > 0 -> x
| Some _ -> -1
| None -> 0
```

Has the following logical structure:

```
IfThenElse(
    guard: DUGetTag(opt) == Some,
    then: Sequential [
        Binding("x", DUEliminate(opt, Some))
        IfThenElse(
            guard: x > 0,
            then: x,
            else: -1
        )
    ],
    else: 0
)
```

The `DUEliminate` operation projects the selected case's payload using its instantiated type.
The constructor test shall dominate the projection. The implementation shall not read another case's payload speculatively to prepare bindings or guards. This rule applies recursively to union patterns inside tuples, records and other union payloads.
