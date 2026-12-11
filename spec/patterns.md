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
    pat :: pat                          -- "cons" pattern
    pat : type                          -- pattern with type constraint
    pat , ... , pat                     -- tuple pattern
    struct (pat , ... , pat)            -- struct tuple pattern
    ( pat )                             -- parenthesized pattern
    list-pat                            -- list pattern
    array-pat                           -- array pattern
    record-pat                          -- record pattern
    :? atomic-type                      -- legacy syntax rejected in native Clef (CCS8500; see closed-set-type-constraints.md)
    :? atomic-type as ident             -- legacy syntax rejected in native Clef (CCS8500; see closed-set-type-constraints.md)
    null                                -- tooling compatibility syntax; not native Clef
    attributes pat                      -- pattern with attributes

list-pat :=
    [ ]
    [ pat ; ... ; pat ]

array-pat :=
    [| |]
    [| pat ; ... ; pat |]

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

> **Note (Static Type Matching):** Native Clef has no runtime type-test conditionals (`:?` / `:?>` are rejected with `CCS8500`). For static compile-time dispatch over finite closed-set type parameters, see [Closed-Set Type Constraints and Static Type Matching](closed-set-type-constraints.md).

## Simple Constant Patterns

The pattern `const` is a _constant pattern_ which matches values equal to the given constant. For
example:

```fsharp
let rotate3 x =
    match x with
    | 0 -> "two"
    | 1 -> "zero"
    | 2 -> "one"
    | _ -> failwith "rotate3"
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

If `long-ident` is a single identifier that does not begin with an uppercase character, it is interpreted
as a _variable pattern_. During checking, the variable is assigned the same value and type as the
pattern input.

If `long-ident` is more than one character long or begins with an uppercase Unicode character (Unicode category `Lu`), it is resolved by using _Name Resolution in Patterns_ ([§](inference-name-resolution.md#name-resolution-in-patterns)). This algorithm produces one of the following:

- A union case
- An active pattern case name
- A literal value

Otherwise, `long-ident` must be a single uppercase identifier `ident`. In this case, `pat` is a variable pattern. A conforming implementation MAY emit a warning if a variable pattern identifier is uppercase.

After name resolution, the subsequent treatment of the named pattern is described in the following
sections.

### Union Case Patterns

If `long-ident` from [§](patterns.md#named-patterns) resolves to a union case, [the pattern is a union case pattern](discriminated-union-representation.md). If `long-ident`
resolves to a union case `Case` , then `long-ident` and `long-ident pat` are patterns that match pattern
inputs that have union case label `Case`. The `long-ident` form is used if the corresponding case takes
no arguments, and the `long-ident pat` form is used if it takes arguments.

At runtime, if the pattern input is an object that has the corresponding union case label, the data
values carried by the union are matched against the given argument patterns.

For example:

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

In this case, result is given the value 5.

When a union case has named fields, these names may be referenced in a union case pattem. When
using pattern matching with multiple fields, semicolons are used to delimit the named fields. For
example

```fsharp
type Shape =
    | Rectangle of width: float * height: float
    | Square of width: float

let getArea (s: Shape) =
    match s with
    | Rectangle (width = w; height = h) -> w*h
    | Square (width = w) -> w*w
```

### Literal Patterns

If `long-ident` from [§](patterns.md#named-patterns) resolves to a literal value, the pattern is a literal pattern. The pattern is
equivalent to the corresponding constant pattern.

In the following example, the `let literal` binding modifier ([§](namespaces-and-modules.md#literal-definitions-in-modules)) is first used to define two literals, and these
literals are used as identifiers in the match expression:

```fsharp
let literal Case1 = 1

let literal Case2 = 100

let result =
    match 1 00 with
    | Case1 -> "Case1"
    | Case2 -> "Case 2 "
    | _ -> "Some other case"
```

In this case, `result` is given the value `Case2`.

### Active Patterns

If `long-ident` from [§](patterns.md#named-patterns) resolves to an _active pattern case name `CaseNamei`_ then the pattern is an
active pattern. The rules for name resolution in patterns ([§](inference-name-resolution.md#name-resolution-in-patterns)) ensure that `CaseNamei` is
associated with an _active pattern function `f`_ in one of the following forms:

- `(| CaseName |) inp`

  Single case. The function accepts one argument (the value being matched) and can return any
type.

- `(| CaseName |_|) inp`

  Partial. The function accepts one argument (the value being matched) and must return a value
  of type `option<_>`.

- `(| CaseName1 | ...| CaseNamen |) inp`

  Multi-case. The function accepts one argument (the value being matched), and must return a
  value of type `Choice<_,...,_>` based on the number of case names (up to `n <= 7`).

- `(| CaseName |) arg1 ... argn inp`

  Single case with parameters. The function accepts `n+1` arguments, where the last argument (`inp`)
  is the value to match, and can return any type.

- `(| CaseName |_|) arg1 ... argn inp`

  Partial with parameters. The function accepts `n+1` arguments, where the last argument (`inp`) is
  the value to match, and must return a value of type `option<_>`.

Other active pattern functions are not permitted. In particular, multi-case, partial functions such as
the following are not permitted:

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

The following example shows how to define and use a partial active pattern function:

```fsharp
let (|Positive|_|) inp = if inp > 0 then Some(inp) else None
let (|Negative|_|) inp = if inp < 0 then Some(-inp) else None

match 3 with
| Positive n -> printfn "positive, n = %d" n
| Negative n -> printfn "negative, n = %d" n
| _ -> printfn "zero"
```

The following example shows how to define and use a multi-case active pattern function:

```fsharp
let (|A|B|C|) inp = if inp < 0 then A elif inp = 0 then B else C

match 3 with
| A -> "negative"
| B -> "zero"
| C - > "positive"
```

The following example shows how to define and use a parameterized active pattern function:

```fsharp
let (|MultipleOf|_|) n inp = if inp%n = 0 then Some (inp / n) else None

match 16 with
| MultipleOf 4 n -> printfn "x = 4*%d" n
| _ -> printfn "not a multiple of 4"
```

An active pattern function is executed only if a left-to-right, top-to-bottom reading of the entire
pattern indicates that execution is required. For example, consider the following active patterns:

```fsharp
let (|A|_|) x =
    if x = 2 then failwith "x is two"
    elif x = 1 then Some()
    else None

let (|B|_|) x =
    if x=3 then failwith "x is three" else None

let (|C|) x = failwith "got to C"

let f x =
    match x with
    | 0 -> 0
    | A -> 1
    | B -> 2
    | C -> 3
    | _ -> 4
```

These patterns evaluate as follows:

```fsharp
f 0 // 0
f 1 // 1
f 2 // failwith "x is two"
f 3 // failwith "x is three"
f 4 // failwith "got to C"
 
```

An active pattern function may be executed multiple times against the same pattern input during
resolution of a single overall pattern match. The precise number of times that the active pattern
function is executed against a particular pattern input is implementation-dependent.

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

This example binds the identifiers `x`, `y`, and `t1` to the values `1` , `2` , and `(1,2)`, respectively.

## Wildcard Patterns

The pattern `_` is a wildcard pattern and matches any input. For example:

```fsharp
let categorize x =
    match x with
    | 1 - > 0
    | 0 -> 1
    | _ -> 0
```

In the example, if `x` is `0`, the match returns `1`. If `x` has any other value, the match returns `0`.

## Disjunctive Patterns

A disjunctive pattern matches an input value against one or the other of two patterns:

```fsgrammar
pat | pat
```

At runtime, the pattern input is matched against the first pattern. If that fails, the pattern input is
matched against the second pattern. Both patterns must bind the same set of variables with the
same types. For example:

```fsharp
type Date = Date of int * int * int

let isYearLimit date =
    match date with
    | (Date (year, 1, 1) | Date (year, 12, 31)) -> Some year
    | _ -> None

let result = isYearLimit (Date (2010,12,31))
```

In this example, `result` is given the value `true`, because the pattern input matches the second
pattern.

## Conjunctive Patterns

A conjunctive pattern matches the pattern input against two patterns.

```fsgrammar
pat1 & pat2
```

For example:

```fsharp
let (|MultipleOf|_|) n inp = if inp%n = 0 then Some (inp / n) else None

let result =
match 56 with
    | MultipleOf 4 m & MultipleOf 7 n -> m + n
    | _ -> false
```

In this example, `result` is given the value `22` (= 16 + 8), because the pattern input match matches
both patterns.

## List Patterns

Singly-linked arena cons lists (`list<'T>`) match exclusively against the canonical empty constructor **`Empty`** (tag `0` arena sentinel) and right-associative **`pat :: pat`** (`Cons`, tag `1`):

```fsharp
let rec sumList (xs: list<int>) : int =
    match xs with
    | Empty -> 0
    | h :: t -> h + sumList t
```

The empty bracket pattern `[]` does **not** match `list<'T>` (it matches contiguous buffers exclusively).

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
  - **Coeffect-independent tail nominal type (`CCS8503` preserved):** On `array<'T>` and `View<'T>`, `tailPat` ALWAYS has Tier 1 nominal type **`View<'T>`** with `tail.permitted = projectPerm scrut.permitted ReadWrite` (blocking writes on tails of `ReadOnly` `[ ... ]` with `CCS8020`); on `ReadOnlyView<'T>`, `tailPat` has nominal type **`ReadOnlyView<'T>`** (`ReadOnly`).
  - **Termination & `QF_LIA` exhaustiveness:** ProofKernel records `tail.Length = scrut.Length - k` and `scrut.Length >= k`, discharging `decreases (View.length xs)` and `QF_LIA` exhaustiveness (`dim = 0 \/ dim >= 1`, or `dim = 0 \/ ... \/ dim = k - 1 \/ dim >= k`) without requiring a `_` catch-all. Non-exhaustive contiguous matches fail closed with **`CCS8521 [NonExhaustiveContiguousMatch]`**.
  - **Fail-closed unannotated disambiguation:** Matching an unannotated, unconstrained parameter solely against `h :: t` (with no `[]`, `Empty`, annotation, or closed-set constraint) fails closed with **`CCS8522 [AmbiguousConsPattern]`**.
  - **Transitive access propagation:** Extracted head and tail bindings inherit `parent.permitted &&& child.intrinsicPermitted`, blocking nested writes through `ReadOnly` containers with `CCS8020`.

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
    | [] -> 0
    | (h : int) :: t -> h + sum t
```

In this example, the initial type of `h` is asserted to be equal to `int` before the pattern `h` is checked.
Through type inference, this in turn implies that `xs` and `t` have static type `int list`, and `sum` has
static type
`int list -> int`.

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
    | { Header = "TCP"; Size = size; Names = names } -> size + names.Length * 12
    | { Header = "UDP"; Size = size } -> size
    | _ -> failwith "unknown header"
```

The `long-identi` are resolved in the same way as field labels for record expressions and must
together identify a single, unique F# record type. Not all record fields for the type need to be
specified in the pattern.

## Array Patterns

See [Array and View Patterns](#array-and-view-patterns) above. Legacy `[| pat ; ... ; pat |]` is deprecated (`CCS8520`) in favor of `[ pat ; ... ; pat ]` and `[]`.

## Null Patterns

The parser retains `null` in pattern grammar for compatibility with existing
F# tooling. It is not an admitted native Clef pattern. Under
[Null-Freedom](error-handling.md#null-freedom), a native null pattern receives
the same `CCS8010` source error as an invalid null expression; it does not become
a wildcard, a constructor tag or a runtime null test.

Foreign or optional absence must be represented through its declared boundary
contract and an admitted optional value. A retained grammar production cannot
introduce a null inhabitant into the native type system.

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

When a demanded match has no rule whose pattern and guard both succeed,
execution terminates with a diagnostic identifying the failed source match.
This failure is always active, including when `DEBUG` is absent. It does not
produce a result value, synthesize `unit` or a default payload, return `Error`,
or raise a catchable language exception. The conditional compilation policy for
[`assert`](expressions.md#assertion-expressions) does not disable match failure.

Failure preserves the ordered selection rules above. A false guard proceeds to
the next rule, including another rule for the same constructor. Only exhaustion
of the rules terminates execution. Effects of already demanded pattern tests
and guards occur in their established order; no later body is evaluated and no
payload is extracted from a constructor that failed its test. A match inside an
undemanded computation remains deferred under the ordinary evaluation policy.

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

An exhausted decision uses an always-active source requirement before its
successful continuation. Baker retains the shared input identity and checked
type, the boolean pattern test or terminal guard, and the selected body in the
requirement's evidence. The internal `Require` operation has a unit result only
on success; failure terminates with its diagnostic. It is not the source
`assert` expression and is not conditional on `DEBUG`. Alex must witness the
requirement and continuation in that established occurrence order, preserving
the diagnostic through target lowering. A proven successful test may remove
redundant runtime work; it cannot authorize an unguarded payload read or invent
a result for the failure path.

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

**Critical invariant**: A guard can use its pattern-bound variables only after the corresponding
pattern facts admit their extraction. Bindings are available before that guard, within the
selected pattern's scope. They cannot be hoisted ahead of a refutable constructor or component
test merely to make an operand available to emission.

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
and continuations during saturation; a later physical traversal must preserve them.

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
The constructor test must dominate that projection. A payload belonging to another case is
never read speculatively to prepare bindings or guards. The same rule applies recursively to
union patterns inside tuples, records and other union payloads.
