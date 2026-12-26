---
title: "Expressions"
weight: 200
category: Language
status: normative
---

The implementation shall admit a `full-expr` in every expression position.
The grammar uses `expr` for this complete set of alternatives, including
within a parenthesized expression and in the body of a function.

```fsgrammar
expr := full-expr

full-expr :=
    assign-expr
    type-match-expr                     -- static type match
    let function-defn in expr           -- function definition expression
    let value-defn in expr              -- value definition expression
    use ident = expr in expr            -- deterministic disposal expression
    fun argument-pats -> expr           -- function expression
    function rules                      -- matching function expression
    expr ; expr                         -- sequential execution expression
    match expr with rules               -- value match
    if expr then expr elif-branches? else-branch? -- conditional expression
    while expr do expr                  -- while loop
    for pat in expr-or-range-expr do expr -- for loop (range or sequence)

assign-expr :=
    tuple-expr
    tuple-expr '<-' expr                -- assignment to mutable storage
    ref-assign-expr                     -- assignment to a reference cell

ref-assign-expr := tuple-expr ':=' expr
tuple-expr := infix-expr ( ',' infix-expr )*

infix-expr :=
    const                               -- a constant value
    ( expr )                            -- block expression
    begin expr end                      -- block expression
    long-ident-or-op                    -- lookup expression
    expr '.' long-ident-or-op           -- dot lookup expression
    expr expr                           -- application expression
    expr ( expr )                       -- high precedence application
    expr < types >                      -- type application expression
    expr infix-op expr                  -- infix application expression
    prefix-op expr                      -- prefix application expression
    expr .[ expr ]                      -- indexed lookup expression
    expr .[ slice-ranges ]              -- slice expression
    { field-initializers }              -- record expression
    { expr with field-initializers }    -- record copy-and-update expression
    { expr }                            -- record copy expression (shallow copy of mutable fields without forcing immutable ones)
    'mutable'~opt [ expr ; ... ; expr ] -- native contiguous array literal (ReadOnly by default; ReadWrite with mutable)
    'mutable'~opt [ comp-or-range-expr ] -- computed native contiguous array expression
    [| expr ; ... ; expr |]             -- deprecated array literal alias (CCS8520 warning; scheduled for removal)
    expr { comp-or-range-expr }         -- computation expression
    expr :: expr                        -- singly-linked cons list construction (`list<'T>`)
    lazy expr                           -- delayed expression
    eager expr                          -- explicit shallow-demand expression
    expr : type                         -- type annotation
    <@ expr @>                          -- quoted expression
    <@@ expr @@>                        -- quoted expression
```

The [type-match production](closed-set-type-constraints.md#22-static-type-match-grammar-match-t-with)
specifies the scrutinee, patterns and guards of `match 'T with`. The implementation
shall check the match statically and select the arm during specialization.
It shall apply the same coverage and specificity rules to the product of
the parameters in `match 'T, 'U with` and `match ('T, 'U) with`.

The [precedence and associativity rules](basic-grammar-elements.md#precedence-of-symbolic-operators-and-patternexpression-constructs)
govern the operands of `infix-expr`. Only operators that bind more tightly
than the comma occur as `infix-op` at this level. Both `<-` and `:=` take
a `tuple-expr` on the left and associate to the right. A semicolon ends
an unparenthesized assignment.

```fsgrammar
exprs := expr ',' ... ',' expr

expr-or-range-expr :=
    expr
    range-expr

elif-branches := elif-branch ... elif-branch

elif-branch := elif expr then expr

else-branch := else expr

function-or-value-defn :=
    function-defn
    value-defn

function-defn :=
    inline? access? ident-or-op typar-defns? argument-pats return-type? = expr

value-defn :=
    mutable? access? pat typar-defns? return-type? = expr

return-type :=
    : type

argument-pats := atomic-pat ... atomic-pat

field-initializer :=
    long-ident = expr -- field initialization

field-initializers := field-initializer ; ... ; field-initializer

member-defns := member-defn ... member-defn
```

Computation and range expressions are defined in terms of the following productions:

```fsgrammar
comp-or-range-expr :=
    comp-expr
    short-comp-expr
    range-expr

comp-expr :=
    let! pat = expr in comp-expr    -- binding computation
    let pat = expr in comp-expr
    do! expr in comp-expr           -- sequential computation
    do expr in comp-expr
    use! pat = expr in comp-expr    -- auto cleanup computation
    use pat = expr in comp-expr
    yield! expr                     -- yield computation
    yield expr                      -- yield result
    return! expr                    -- return computation
    return expr                     -- return result
    if expr then comp-expr          -- control flow or imperative action
    if expr then expr else comp-expr
    match! expr with pat -> comp-expr | ... | pat -> comp-expr
    match expr with pat -> comp-expr | ... | pat -> comp-expr
    while expr do comp-expr
    while! expr do comp-expr
    for pat in expr-or-range-expr do comp-expr
    comp-expr ; comp-expr
    expr

short-comp-expr :=
    for pat in expr-or-range-expr -> expr -- yield result

range-expr :=
    expr .. expr                    -- range sequence
    expr .. expr .. expr            -- range sequence with skip

slice-ranges := slice-range , ... , slice-range

slice-range :=
    expr                            -- slice of one element of dimension
    expr ..                         -- slice from index to end
    .. expr                         -- slice from start to index
    expr .. expr                    -- slice from index to index
    '*'                             -- slice from start to end
```

## Some Checking and Inference Terminology

[Name resolution](inference-name-resolution.md) and
[constraint solving](inference-constraint-solving.md#constraint-solving)
assign each expression a static type. Each expression is checked against
an _initial type_, which provides information for overload resolution
and other type-directed choices.

- The phrase “the type `ty1` is asserted to be equal to the type `ty2`” or simply “`ty1 = ty2` is asserted”
    indicates that the constraint “`ty1 = ty2`” is added to the current inference constraints.
- The phrase “type `ty` is known to ...” indicates that the initial type satisfies the given property
    given the current inference constraints.
- The phrase “the expression `expr` has type `ty`” means the initial type of the expression is asserted
    to be equal to `ty`.

Adding a constraint that makes the current set inconsistent fails.
The implementation shall report an error or, for a trial assertion,
leave the inference state unchanged and return failure.

## Elaboration and Elaborated Expressions

Checking an expression generates an _elaborated expression_ in a simpler, reduced language that
effectively contains a fully resolved and annotated form of the expression. The elaborated
expression provides more explicit information than the source form, resolving all overloaded calls,
field accesses, and static member witnesses.
Except for this extra resolution information, elaborated forms are syntactically a subset of syntactic
expressions, and in some cases (such as constants) the elaborated form is the same as the source
form. This specification uses the following elaborated forms:

- Constants
- Resolved value references: `path`
- Lambda expressions: `(fun ident -> expr)`
- Data expressions (tuples, union cases, array creation, record creation, struct creation)
- Default initialization expressions
- Local definitions of values and functions: `let ident = expr in expr`
- Applications of methods and functions (with static overloading resolved)
- For-loops: `for var in expr1 .. expr2 do expr`
- While-loops: `while expr do expr`
- Sequencing: `expr; expr`
- The constructs required for the elaboration of pattern matching ([§](patterns.md)):
  - Switches on integers and other scalar types
  - Switches on union cases

The following constructs are used in the elaborated forms of expressions that make direct
assignments to local variables and arrays and generate “byref” pointer values. These are low-level
operations for pointer manipulation:

- Assigning to a byref-pointer: `expr <-stobj expr`
- Generating a byref-pointer by taking the address of a mutable value: `&path`
- Generating a byref-pointer by taking the address of a record field: `&(expr.field)`
- Generating a byref-pointer by taking the address of an array element: `&(expr.[expr])`

Elaborated expressions form the basis for evaluation (see [§](expressions.md#evaluation-of-elaborated-forms)) and for compile-time
_quoted expressions_ (see [§](expressions.md#quoted-expressions)).

The elaboration of a compound expression includes recursive elaboration
of its subexpressions, even where the notation omits that step.

## Data Expressions

This section describes the following data expressions:

- Simple constant expressions
- Interpolated string expressions (`$"..."`, `$"""..."""`, and `interpolatedHandler` modules)
- Tuple expressions
- List expressions
- Array expressions
- Record expressions
- Copy-and-update record expressions
- Function expressions
- Delayed expressions
- Computation expressions
- Sequence expressions
- Range expressions
- Array comprehensions
- 'printf' formats

### Simple Constant Expressions

Simple constant expressions are numeric, string, Boolean and unit constants. For example:

```fsgrammar
3               // int, point range [3, 3]
86              // int, point range [86, 86]
99999999        // int, point range [99999999, 99999999]
1.              // float (representation selected per numeric-selection.md)
1.01            // float
1.01e10         // float
'a'             // char         (Unicode scalar value)
"3"             // string       (UTF-8 string)
"c:\\home"      // string       (UTF-8 string)
@"c:\home"      // string       (Verbatim, UTF-8 string)
"ASCII"B        // array<int>   (octet-ranged [0, 255], settled to i8)
()              // unit         (zero-sized type)
false           // bool         (8-bit boolean)
true            // bool         (8-bit boolean)
 
```

Simple constant expressions have the corresponding simple type and elaborate to the corresponding
simple constant value.

Clef has one source integer kind, `int`, with a dimension. An unsuffixed integer literal
denotes its exact mathematical value `v` and has the point range `[v, v]`. Its dimension
is `1` unless it carries a [unit-of-measure annotation](units-of-measure.md).

The analysed range and the platform's declared representations determine storage width
and representation. Literal spelling does not select a signedness, width or overflow
discipline. Integer suffixes such as `L`, `u`, `UL`, `n` and `I` are refused; Clef does
not translate custom integer suffixes into `NumericLiteral` module calls.

A hosted compiler that cannot retain an integer literal's exact value shall report that
limitation. It shall not truncate, wrap or change the value to fit its internal storage.
That implementation limit does not introduce another source integer kind.

### Interpolated String Expressions and Pure-NTU `interpolatedHandler` Modules

The expected type determines the elaboration of an interpolated string, including
a triple-quoted interpolated string. The implementation shall resolve formatting
at compile time without boxing, runtime type inspection or runtime parsing of a
format string.

1. **Plain `string` Mode (Default):**
   When the expected type is `string` or unconstrained, each hole `e_i` is type-checked in left-to-right evaluation order and formatted via static compile-time NTU dispatch:
   - `string` — used directly without allocation
   - `int` (and settled fixed-width integers) — formatted via `Format.int`
   - `float` (including dimensioned floats) — formatted via `Format.float`
   - `bool` — `"true"` or `"false"`
   - `char` — single-character UTF-8 string
   - Any other aggregate, DU, record, or function type — **SHALL** fail closed at compile time with **`CCS0001 [TypeMismatch]`** (Clef has no implicit universal `.ToString()`).
   All non-empty literal chunks and formatted holes concatenate left-to-right via `String.concat2`. All ProofKernel contracts and bounds obligations inside hole expressions (e.g., `$"val={arr.[i]}"`) are preserved and verified statically.

2. **Structured Handler Mode (`module M : interpolatedHandler`):**
   A module with the `interpolatedHandler` trait shall provide the following operations.

   - `Init (literalCount: int) (holeCount: int) -> 'Builder`
   - `AppendLiteral (b: 'Builder) (lit: string) -> unit`
   - `AppendHole (b: 'Builder) (value: <T>) -> unit` (overloaded per NTU type using the 5-level specificity lattice of [User-Defined Computation Expressions §4.2](computation-expressions.md), supporting distinct hole types such as `string`, `int`, and `string array`)
   - `Run (b: 'Builder) -> 'Target`

   When an interpolated string appears where the expected type matches a unique `interpolatedHandler` module's `Run` return type `'Target` (for example, `cmd $"dotnet build {project} {flags}"` where `cmd : CmdSpec -> ...`), the compiler **SHALL** lower the expression directly to:

   ```clef
   let __h = Handler.Init litCount holeCount
   Handler.AppendLiteral __h lit_0
   Handler.AppendHole __h e_0
   ...
   Handler.AppendLiteral __h lit_k
   Handler.Run __h
   ```

   The implementation shall keep literal segments separate from hole values,
   allocate no closures for this translation and check the contracts of all four
   operations. If more than one handler has the required result type, the
   implementation shall report `CCS8493`.

#### Numeric text conversion

The implementation shall provide the following functions in scope.

```clef
val String.ofInt   : int -> string
val String.ofFloat : float -> string
val Int.parse      : string -> Result<int, ParseError>
val Float.parse    : string -> Result<float, ParseError>
```

`String.ofInt` shall produce base-10 text. `String.ofFloat` shall produce the
shortest decimal representation that rounds back to the input value. For zero
and for `10^-6 ≤ |x| < 10^21` the representation shall use ordinary decimal
notation. For other nonzero magnitudes it shall use scientific notation with
a lower-case `e`. The same rules apply to unqualified numeric interpolation
on native and JavaScript targets.

`Int.parse` and `Float.parse` are total. On success they shall return `Ok` with
the parsed value. On failure they shall return `Error` with the applicable
[`ParseError` case](error-handling.md#standard-error-types). Neither operation
raises an exception.

**EXAMPLE**  `String.ofFloat 0.000001` gives `"0.000001"` and `String.ofFloat 0.0000001`
gives `"1e-7"`. `Int.parse "42"` gives `Ok 42` and `Int.parse ""` gives `Error Empty`.

### Tuple Expressions

An expression of the form `expr1 , ..., exprn` is a _tuple expression_. For example:

```fsharp
let three = (1,2,"3")
let blastoff = (10,9,8,7,6,5,4,3,2,1,0)
```

The expression has the product type `ty1 * ... * tyn` for fresh types `ty1 ... tyn`; each individual expression `expri` is checked using initial type `tyi`. Clef has one tuple form (`a, b` with type `A * B`); there is no `struct (a, b)` syntax because every tuple in Clef is already an unboxed value type with sequential field layout and natural alignment. There is no limit on tuple arity in Clef.

### Array Expressions (`[ ... ]`, `mutable [ ... ]`, and Computed Arrays)

An expression of the form `[ expr1 ; ... ; exprn ]` (or newline-separated elements with optional trailing `;`) is a **native contiguous array literal** of nominal Tier 1 type `array<'T>` (synonymous with `'T array` and `'T[]`, backed by `memref<?xT>`) and default access coeffect **`permitted = ReadOnly (01)`** ([Access Kinds](access-kinds.md)). Prefixing the bracket with `mutable` (`mutable [ expr1 ; ... ; exprn ]`) produces the exact same nominal type `array<'T>` with **`permitted = ReadWrite (11)`** (`Stack`, `Arena`, or `Heap`; never `Flash`).

- **No implicit `list<'T>` coercion:** `[ ... ]` and `mutable [ ... ]` elaborate uniquely to `array<'T>` (syntactic head `array<_>`); passing `[ ... ]` where `list<'T>` is expected is rejected with `CCS0001`.
- **Element unification & closed-set `meet`:** All `expri` unify against a single element type `'T` under exact nominal NTU identity (intersecting closed-set constraints via `meet`, `CCS8502` on empty intersection).
- **Invariance.** Array types are invariant. The implementation shall reject covariant array assignment at compile time.
- **Pure-value generalization:** Plain `ReadOnly` `[ ... ]` literals carry no escaping mutable storage and generalize free closed-set and phantom parameters when pure; `mutable [ ... ]` allocates writable storage and enforces value restriction (`CCS8506`).
- **Static length & `Flash` placement:** `[ e1; ...; en ]` attaches the exact ProofKernel length fact `Array.length arr = n` (`0` for `[]`). Constant `ReadOnly` scalar integer-backed literals and empty `[]` qualify as initialization constant expressions placed in `Flash` (`memref.global constant`, zero call-by-need memo cell); dynamic `[ ... ]`, `mutable [ ... ]`, and non-scalar module-level arrays are call-by-need by default (running at startup only under explicit `eager`).
- **Computed array expressions (`[ lo .. hi ]`, `[ lo .. step .. hi ]`, `[ for ... -> ... ]`, `[ for ... do yield ... ]`):** Known-exact-extent comprehensions allocate a single buffer of extent `N` upfront and seal `permitted = ReadOnly (01)` unless prefixed with `mutable`. Both explicit `yield` and implicit bare element expressions are permitted. An element of an array comprehension waits until first needed unless it reads mutable storage or is not pure. Stepped ranges `[ lo .. step .. hi ]` require `step <> 0` (`OB_DIV_NONZERO`, `CCS8350`), computing `N = if lo <= hi then (hi - lo) / step + 1 else 0` for `step > 0` and `N = if lo >= hi then (lo - hi) / (-step) + 1 else 0` for `step < 0`. Dynamic-extent comprehensions (`if cond then yield e`, `yield! xs`, `while`) **SHALL** support automatic ambient arena inference and ProofKernel `QF_LIA` upper bounds unconditionally, with `Arena.array &arena [ for ... ]` standardized strictly as an opt-in explicit form.
- **Canonical indexing:** `arr.[i]` and `arr.[i] <- v` are the sole canonical indexed access forms; dotless `arr[i]` is rejected so `f [ x ]` is unambiguous.
- **Deprecated `[| ... |]` delimiter.** The implementation shall issue warning `CCS8520 [DeprecatedArrayPipeSyntax]` for the deprecated `[| ... |]` syntax.

#### Operations on arrays

```clef
val Array.sortInPlace : 'T array -> unit
val Array.zip         : 'T array -> 'U array -> ('T * 'U) array
val Array.map2        : ('T -> 'U -> 'V) -> 'T array -> 'U array -> 'V array
val Array.iter2       : ('T -> 'U -> unit) -> 'T array -> 'U array -> unit
```

The implementation shall provide `Array.sortInPlace` for `ReadWrite` arrays
whose element type satisfies `'T : comparison`. The operation shall sort
the elements in ascending order in the same array. An attempt to sort a
`ReadOnly` array in place shall be rejected with `CLEF4029`.

The implementation shall provide `Array.zip`, `Array.map2` and `Array.iter2`
as partial operations on two arrays of equal length. `Array.zip` shall pair
elements at corresponding indices. For inputs `a` and `b`, the element at
index `i` of `Array.map2 f a b` shall be `f a.[i] b.[i]`. `Array.iter2 f a b`
shall apply `f` to the two elements at each index.

For each of these three operations, the implementation shall require
proof of length equality and shall reject an unproved call at compile
time. A length mismatch does not raise a run-time exception.

**EXAMPLE**  In `if a.Length = b.Length then Array.map2 (+) a b else []` the
branch condition establishes the length requirement at the call. Without
information about the lengths, `Array.zip a b` fails the same requirement.

### List Construction Expressions (`Empty`, `::`, `List.of`)

Singly-linked persistent cons lists (`list<'T>`) are constructed explicitly via the tag-0 sentinel `Empty`, right-associative infix cons `head :: tail` (`'T -> list<'T> -> list<'T>`), or explicit conversion `List.of [ e1; ...; en ]`. In expression position, `::` constructs `list<'T>` exclusively (never `array<'T>` or `View<'T>`).

The [list operations](list-operations-representation.md#3-operation-classification)
include optional lookup, sorting and operations on pairs of equal-length lists.

### Record Expressions

An expression of the form `{field-initializer1; ... ; field-initializern}` is a _record
construction expression_. For example:

```fsharp
type Data = { Count : int; Name : string }
let data1 = { Count = 3; Name = "Hello"; }
let data2 = { Name = "Hello"; Count= 3 }
```

In the following example, `data4` uses a long identifier to indicate the relevant field:

```fsharp
module M =
    type Data = { Age : int; Name : string; Height : float }

let data3 = { M.Age = 17; M.Name = "John"; M.Height = 186.0 }
let data4 = { data3 with M.Name = "Bill"; M.Height = 176.0 }
```

Fields may also be referenced by using the name of the containing type:

```fsharp
module M2 =
    type Data = { Age : int; Name : string; Height : float }

let data5 = { M2.Data.Age = 17; M2.Data.Name = "John"; M2.Data.Height = 186.0 }
let data6 = { data5 with M2.Data.Name = "Bill"; M2.Data.Height=176.0 }

open M2
let data7 = { Data.Age = 17; Data.Name = "John"; Data.Height = 186.0 }
let data8 = { data5 with Data.Name = "Bill"; Data.Height=176.0 }
```

Each `field-initializeri` has the form `field-labeli = expri`. Each `field-labeli` is a `long-ident`,
which shall resolve to a field `Fi` in a unique record type `R` by the following rules.

- If `field-labeli` is a single identifier `fld` and the initial type is known to be a record type
    `R<_, ..., _>` that has field `Fi` with name `fld`, then the field label resolves to `Fi`.
- If `field-labeli` is not a single identifier or if the initial type is a variable type, then the field label
    is resolved by performing _Field Label Resolution_ (see [§](inference-name-resolution.md)) on `field-labeli`. This procedure
    results in a set of fields `FSeti`. Each element of this set has a corresponding record type, thus
    resulting in a set of record types `RSeti`. The intersection of all `RSeti` shall be non-empty. If
    more than one admissible record type remains, the latest record definition in scope is selected as `R`,
    and each field then resolves to the corresponding field in `R`.

Each field in `R` shall have exactly one field definition. The type `R` and each referenced field shall be [accessible](namespaces-and-modules.md#accessibility-annotations).

After all field labels are resolved, the overall record expression is asserted to be of type
`R<ty1, ..., tyN>` for fresh types `ty1, ..., tyN`. Each `expri` is then checked in turn with initial type `ftyi`, the instantiated type of field `Fi` in `R<ty1, ..., tyN>` (Clef has no subtyping).

Primitive record constructions are an elaborated form in which the fields appear in the same order
as in the record type definition. Record expressions themselves elaborate to a form that may
introduce local value definitions to ensure that expressions are evaluated in the same order that the
field definitions appear in the original expression. For example:

```clef
type R = { b : int; a : int }
{ a = 1 + 1; b = 2 }
```

The expression on the last line elaborates to `let v = 1 + 1 in { b = 2; a = v }`.

### Copy-and-update Record Expressions

A _copy-and-update record expression_ has the following form:

```fsgrammar
{ expr with field-initializers }
```

where `field-initializers` is of the following form:

```fsgrammar
field-label1 = expr1; ...; field-labeln = exprn
```

Each `field-labeli` is a `long-ident`. In the following example, `data2` is defined by using such an
expression:

```fsharp
type Data = { Age : int; Name : string; Height : float }
let data1 = { Age = 17; Name = "John"; Height = 186.0 }
let data2 = { data1 with Name = "Bill"; Height = 176.0 }
```

The expression `expr` is first checked with the same initial type as the overall expression. Next, the
field definitions are resolved by using the same technique as for record expressions. Each field label
shall resolve to a field `Fi` in a single record type `R`, all of whose fields are accessible. After all field
labels are resolved, the overall record expression is asserted to be of type `R<ty1, ..., tyN>` for fresh
types `ty1, ..., tyN`. Each `expri` is then checked in turn with initial type `ftyi`, the instantiated type of field `Fi` in `R<ty1, ..., tyN>` (Clef has no subtyping).

A copy-and-update record expression elaborates as if it were a record expression written as follows:

`let v = expr in { field-label1 = expr1; ...; field-labeln = exprn; F1 = v.F1; ...; FM = v.FM }`
where `F1 ... FM` are the fields of `R` that are not defined in `field-initializers` and `v` is a fresh
variable.

### Function Expressions

An expression of the form `fun pat1 ... patn -> expr` is a _function expression_. For example:

```clef
(fun x -> x + 1)
(fun x y -> x + y)
(fun (x, y) (z, w) -> x + y + z + w)
```

An unparenthesized function expression `fun pat1 ... patn -> expr` is also admitted directly as the right-hand operand of the forward pipe operator (`lhs |> fun x -> expr`). When `fun` starts mid-line (such as after `|>`), its body offside floor is bounded by the enclosing statement's minimum column (`minCol + 1`), allowing chained multi-line piped lambdas without redundant parentheses. The polymorphic prelude intrinsic `id<'T> (value: 'T) : 'T` (declared in `Clef.Core`) serves as the zero-cost identity pass-through in pipelines (`lhs |> id`).

Every parameter pattern `pat1 ... patn` of a function expression (like every `let` binding pattern) SHALL be irrefutable; a refutable parameter pattern (such as `fun [x] -> x` or `fun (Some x) -> x`) SHALL be refused at compile time. Function expressions that involve only variable patterns are a primitive elaborated form; irrefutable destructuring patterns (tuples, records, single-case unions) elaborate to corresponding local bindings inside the body.

### Delayed Expressions

The delayed expression `lazy expr` elaborates to `Lazy.create (fun () -> expr)`.
A call to `Lazy.force` demands the value of `expr`.

```clef
lazy (printfn "hello world")
```

[Lazy Value Representation](lazy-representation.md) specifies the pair
`(thunk, env)`. The environment holds a computed flag, a value slot and
inline captures. It contains no function address. Forcing calls the thunk
with the environment. Binding classification determines captures at compile
time. Module-level bindings are referenced directly. No garbage collector
is involved.

NOTE  [Why Lazy Is Hard](/docs/design/structure-and-performance/why-lazy-is-hard/)
discusses the implementation of deferred evaluation.

### Eager Expressions

An expression of the form `eager expr` specifies an explicit, local demand
boundary. Its type is the type of `expr`; it is syntax, not a function call,
attribute, new wrapper type or whole-program evaluation mode. It has the same
operand extent as the prefix `lazy expr` form; parentheses can delimit the
operand when it appears inside an application.

`eager expr` demands `expr` to its **outer value** once at the applicable active
frontier. A scalar result is obtained; an aggregate's constructor/tag and identity
are established; a callable, lazy value or sequence is formed. It does not
recursively force ordinary fields, elements, captures or bodies. In particular,
`eager (lazy work())` constructs a lazy value without forcing its body;
`eager (Lazy.force value)` explicitly demands that force. Similarly, demanding a
sequence's outer value does not enumerate it.

The frontiers are:

| Context | Explicit demand and order |
|---|---|
| Reached ordinary binding `let x = eager expr` | Demand `expr` before continuing beyond the binding, even if `x` is never used. Bind its shared result; later uses do not replay it. |
| Activated application `f (eager expr)` | First resolve the demanded callee; then demand explicit eager actuals belonging to this declared application boundary in source order, before entering its body or returning its residual callable. Ordinary actuals remain deferred. |
| Activated aggregate constructor with a direct eager field, element or payload | Demand those explicitly marked components in source order as the constructor forms them. Other components follow [Default Demand and Sharing](#default-demand-and-sharing). |
| Other activated expression position | Demand the marked operand when control reaches that expression, preserving surrounding sequencing and selected control flow. |

Parentheses, `begin`/`end` grouping and type annotations around a direct eager
expression are transparent to these frontiers: `let x = (eager expr : T)` has
the same activation as `let x = eager expr`. An ordinary alias, helper function,
conditional or nested computation is not such a transparent wrapper.

There is **no recursive search or hoisting** for eager markers. If an enclosing
ordinary initializer or argument remains deferred, an eager marker inside its
nested application or branch is not reached. For example, an unused argument
`(if p then eager work() else value)` does not force `p` or `work()`.
For `ignore e`, when `e` is effectful (not pure) its effect is evaluated and the
result is discarded (returning `unit`); when `e` is pure, `ignore e` does not
force evaluation of `e` (write `ignore (eager e)` to force a pure expression
deliberately). An unselected branch, uncalled function body, unforced lazy
computation or unpulled sequence body does not execute its contained eager marker.

Partial applications retain both completed eager values and ordinary deferred
identities. An eager actual is demanded when that partial formation is itself
activated, once for that dynamic formation; supplying remaining operands later
does not replay it. For a function-valued result, later actuals belong to the
subsequent callable's application boundary. They SHALL NOT be hoisted before
the earlier body has produced that callable. Bare aliases and pipelines retain
the same boundaries and the source order of explicit eager operands.

One dynamic marker instance demands its operand at most once. If the operand
already refers to a computed shared binding, demand reuses that result; `eager`
does not mean “recompute.” Repeated dynamic executions, such as distinct loop
iterations or factory calls, remain distinct instances unless source sharing or
a valid transformation proves otherwise.

For an ordinary deferred argument, `eager` can change whether and when effects
or nontermination occur. The compiler SHALL retain the demand, order, sharing
and lifetime contract. It may optimize the representation only with preservation
evidence. An unused eager result alone does not warrant a warning.
Optional informational cost advice shall distinguish proven demand and layout
facts from target or profile estimates. It shall not classify a marker as
redundant without proving preservation of effects, termination and ordering. Violated admission
or correctness requirements retain their required diagnostics.

### Computation Expressions

[Computation Expressions](computation-expressions.md) specifies builder selection,
overload resolution, extension lookup and the preservation of contracts and
permissions. The [closed-set rules](closed-set-type-constraints.md) apply when
a candidate has a constrained type parameter.

The following forms denote computation expressions.

```fsgrammar
expr { for ... }
expr { let ... }
expr { let! ... }
expr { use ... }
expr { while ... }
expr { while! ... }
expr { yield ... }
expr { yield! ... }
expr { return ... }
expr { return! ... }
expr { match! ... }
```

The general form is

```fsgrammar
builder-expr { cexpr }
```

Here `cexpr` denotes the expression grammar extended by `comp-expr`.
The translation uses a fresh name `b` for the selected builder.

```fsgrammar
let b = builder-expr in {| cexpr |}C
```

In this notation, `b.Op(...)` denotes an operation on a
[module or record builder](computation-expressions.md#3-builder-forms-and-encapsulation).
For a builder value, the type of `b` shall be a named type after checking
`builder-expr`. The subscript `C` permits custom operations.

The enclosing translation depends on the operations available to the builder.
With `Run`, `Delay` and `Quote` it takes the following form.

```fsgrammar
let b = builder-expr in b.Run (<@ b.Delay(fun () -> {| cexpr |}C) @>)
```

The translation omits `Run` if it is absent. It omits `Delay` and its lambda
if `Delay` is absent. The quotation delimiters apply only when `Quote` is
present and enclose the delayed expression when `Delay` is also present.
[Quoted expressions](#quoted-expressions) have no runtime representation.

The translation to core expressions is recursive.

`{| cexpr |}C = T (cexpr, [], fun v -> v, true)`

The subscript `0` denotes translation without custom operations.

`{| cexpr |}0 = T (cexpr, [], fun v -> v, false)`

```fsgrammar
T (e, V , C , q) where e : the computation expression being translated
                       V : a set of scoped variables
                       C : continuation (or context where “e” occurs,
                           up to a hole to be filled by the result of translating “e”)
                       q : Boolean that indicates whether a custom operator is allowed
```

The following equations define `T`.

**T** (let p = e in ce, **V** , **C** , q) = **T** (ce, **V** ⊕ `var` (p), λv. **C** (let p = e in v), q)

**T** (let! p = e in ce, **V** , **C** , q) = **T** (ce, **V** ⊕ `var` (p), λv. **C** (b.Bind( `src` (e),fun p -> v)), q)

**T** (yield e, **V** , **C** , q) = **C** (b.Yield(e))

**T** (yield! e, **V** , **C** , q) = **C** (b.YieldFrom( `src` (e)))

**T** (return e, **V** , **C** , q) = **C** (b.Return(e))

**T** (return! e, **V** , **C** , q) = **C** (b.ReturnFrom( `src` (e)))

**T** (use p = e in ce, **V** , **C** , q) = **C** (b.Using(e, fun p -> {| `ce` |} 0 ))

**T** (use! p = e in ce, **V** , **C** , q) = **C** (b.Bind( `src` (e), fun p -> b.Using(p, fun p -> {| `ce` |} 0 )))

**T** (match e with pi -> cei, **V** , **C** , q) = **C** (match e with pi -> {| `ce` i |} 0 )

**T** (match! e with pi -> cei, **V** , **C** , q) = **C** (let! p = e in match p with pi -> {| `ce` i |} 0 )

**T** (while e do ce, **V** , **C** , q) = **T** (ce, **V** , λv. **C** (b.While(fun () -> e, b.Delay(fun () -> v))), q)

For **T** (while! e do ce, **V** , **C** , q), the condition `e` is bound by `Bind` on each iteration under [Computation Expressions §3](computation-expressions.md#3-builder-forms-and-encapsulation).

**T** (if e then ce, **V** , **C** , q) = **T** (ce, **V** , λv. **C** (if e then v else b.Zero()), q)

**T** (if e then ce1 else ce2 , **V** , **C** , q) = Assert(not q); **C** (if e then {| `ce` 1 |} 0 else {| `ce` 2 |} 0 )

**T** (for p1 in e1 do joinOp p2 in e2 onWord (e3 `eop` e4 ) ce, **V** , **C** , q) =
Assert(q); **T** (for `pat` ( **V** ) in b.Join( `src` (e1 ), `src` (e2 ), λp1 .e3 , λp2 .e4 ,
λp1. λp2 .(p1 ,p2 )) do ce, **V** , **C** , q)

**T** (for p1 in e1 do groupJoinOp p2 in e2 onWord (e3 `eop` e4) into p3 ce, **V** , **C** , q) =
Assert(q); **T** (for `pat` ( **V** ) in b.GroupJoin( `src` (e1),
`src` (e2), λp1.e3, λp2.e4, λp1. λp3.(p1,p3)) do ce, **V** , **C** , q)

**T** (for x in e do ce, **V** , **C** , q) = **T** (ce, **V** ⊕ {x}, λv. **C** (b.For( `src` (e), fun x -> v)), q)

**T** (do e in ce, **V** , **C** , q) = **T** (ce, **V** , λv. **C** (e; v), q)

**T** (do! e in ce, **V** , **C** , q) = **T** (let! () = e in ce, **V** , **C** , q)

**T** (joinOp p2 in e2 onWord (e3 `eop` e4) ce, **V** , **C** , q) =
**T** (for `pat` ( **V** ) in **C** ({| yield `exp` ( **V** ) |}0) do joinOp p2 in e2 onWord (e3 `eop` e4) ce, **V** , λv.v, q)

**T** (groupJoinOp p2 in e2 onWord (e3 `eop` e4) into p3 ce, **V** , **C** , q) =
**T** (for `pat` ( **V** ) in **C** ({| yield `exp` ( **V** ) |}0) do groupJoinOp p2 in e2 onWord (e3 `eop` e4) into p3 ce,
**V** , λv.v, q)

**T** ([<CustomOperator("Cop")>]cop arg, **V** , **C** , q) = Assert (q); [| cop arg, **C** (b.Yield `exp` ( **V** )) |] **V**

**T** ([<CustomOperator("Cop", MaintainsVariableSpaceUsingBind=true)>]cop arg; e, **V** , **C** , q) =
Assert (q); **CL** (cop arg; e, **V** , **C** (b.Return `exp` ( **V** )), false)

**T** ([<CustomOperator("Cop")>]cop arg; e, **V** , **C** , q) =
Assert (q); **CL** (cop arg; e, **V** , **C** (b.Yield `exp` ( **V** )), false)

**T** (ce1; ce2, **V** , **C** , q) = **C** (b.Combine({| ce1 |}0, b.Delay(fun () -> {| ce2 |}0)))

**T** (do! e;, **V** , **C** , q) = **T** (let! () = e in return (), **V** , **C** , q)

**T** (e;, **V** , **C** , q) = **C** (e;b.Zero())

In these equations, `CustomOperator` and its property labels denote
translation metadata. [Computation Expressions](computation-expressions.md)
defines the source grammar, including registered `[<CustomOperation>]`
functions and mixed operations in monadic builders.

- A lambda expression `fun x -> b` is written `λx.b`.
- `var(p)` denotes the variables introduced by `p`. For example,
  `var(x) = {x}` and `var((x,y)) = var(S (x,y)) = {x,y}` for a constructor `S`.
- `V ⊕ var(p)` extends the variable space, replacing any previous bindings
  of the same names. In `{x,y} ⊕ var((x,z)) = {x,y,z}` the second `x` replaces
  the first.
- `pat(V)` and `exp(V)` denote the pattern tuple and expression tuple,
  respectively, for the variables in `V`. Both are written `(x,y)` for `{x,y}`.
- `src(e)` denotes `b.Source(e)` when resolution selects a unique `Source` lift for the operand under [Computation Expressions §4.3](computation-expressions.md#43-zero-cost-source-lifting-and-arity-aware-and-dispatch). Otherwise `src(e)` denotes `e`.
- `Assert` reports an error if the indicated condition is false. The
  translation with `q = false` excludes custom operators in conditional,
  `use`, `match` and sequential subexpressions. The rule for branches
  containing registered operations in a monadic builder is given in
  [Control Flow and Mixed Operations](computation-expressions.md#44-control-flow-and-mixed-operations-inside-monadic-computation-expressions).
- `eop` denotes `=`, `?=`, `=?` or `?=?`.
- `joinOp`, `groupJoinOp` and `onWord` denote the join, group join and
  correlation keywords, for example `join`, `groupJoin` and `on`.
- The auxiliary translation **CL** is defined as follows:

```fsgrammar
CL (e1, V, e2, bind) where e1: the computation expression being translated
V : a set of scoped variables
e2 : the expression that will be translated after e1 is done
bind: indicator if it is for Bind (true) or iterator (false).
```

The equations for `CL` are as follows.

```fsgrammar
CL (cop arg, V , e’, bind) = [| cop arg, e’ |] V
CL ([<MaintainsVariableSpaceUsingBind=true>]cop arg into p; e, V , e’, bind) =
T (let! p = e’ in e, [], λv.v, true)
CL (cop arg into p; e, V , e’, bind) = T (for p in e’ do e, [], λv.v, true)
CL ([<MaintainsVariableSpace=true>]cop arg; e, V , e’, bind) =
CL (e, V , [| cop arg, e’ |] V , true)
CL ([<MaintainsVariableSpaceUsingBind=true>]cop arg; e, V , e’, bind) =
CL (e, V , [| cop arg, e’ |] V , true)
CL (cop arg; e, V , e’, bind) = CL (e, [], [| cop arg, e’ |] V , false)
CL (e, V , e’, true) = T (let! pat ( V ) = e’ in e, V , λv.v, true)
CL (e, V , e’, false) = T (for pat ( V ) in e’ do e, V , λv.v, true)
```

In the auxiliary translation `[| e1, e2 |]V`, `e1` is the custom operation
available on the builder, `e2` is its context argument and `V` lists the bound
variables.

```fsgrammar
[|[<CustomOperator(" Cop")>] cop [<ProjectionParameter>] arg, e |] V =
b.Cop (e, fun pat ( V) -> arg)
[|[<CustomOperator("Cop")>] cop arg, e |] V = b.Cop (e, arg)
```

The last two rules for `T`, for `do! e;` and `e;`, apply only to the final
expression. The final semicolon is optional.

The translation uses the following properties of a named custom operation.

| Property | Effect |
| --- | --- |
| `MaintainsVariableSpace` | Retains the current variables through `For` and `Yield`. |
| `MaintainsVariableSpaceUsingBind` | Retains the current variables through `Bind` and `Return`. |
| `AllowIntoPattern` | Permits an immediately following `into` pattern to consume the result. The word `into` is fixed. |
| `IsLikeJoin` | Combines two inputs subject to a correlation condition. |
| `IsLikeGroupJoin` | Combines two inputs subject to a correlation condition and produces a group. |
| `JoinConditionWord` | Specifies the word introducing the correlation condition. |
| `ProjectionParameter` | Abstracts a parameter over the current variables. |

**EXAMPLE 1**  A builder with `For` and `Yield` translates the body
`for i in 1 .. 10 do yield i*i` to `b.For([1..10], fun i -> b.Yield(i*i))`.

**EXAMPLE 2**  The following translation fragments illustrate projection
and variable scope for a custom operation named `where`.

| Body fragment | Translation |
| --- | --- |
| `where (fun x -> x > 5)` | The operation receives the explicit predicate. |
| `where (i > 5)` with a projection parameter | The predicate is `fun i -> i > 5`. |
| `let j = i * i` followed by `where (i > 5 && j < 49)` | Projection over both variables gives `fun (i,j) -> i > 5 && j < 49`. |
| `where (i > 5)` followed by `where (j < 49)` | With `MaintainsVariableSpace`, the second predicate still has both `i` and `j` in scope. |
| `where (i > 5) into j` followed by `where (j*j < 49)` | The `into` pattern supplies `j` alone to the second predicate. |

For `AllowIntoPattern`, the latter translation binds `j` through `For` and
`Yield`. With `MaintainsVariableSpaceUsingBind`, `Bind` captures `j` and the
preceding computation uses `Return`.

**EXAMPLE 3**  A join operation named `merge` with condition word `whenever`
uses two key projections and a result selector.

```fsgrammar
myseq {
    for i in 1 .. 10 do
    merge j in [5 .. 15] whenever (i = j)
    yield j
}

b.For(
    b.Merge([1..10], [5..15],
            fun i -> i, fun j -> j,
            fun i -> fun j -> (i,j)),
    fun (i,j) -> b.Yield(j))
```

The translation constrains the types of the builder operations it invokes.
The following signatures illustrate the constraints for a builder over
`Async<'T>`.

```fsgrammar
type AsyncBuilder with
    member For: seq<'T> * ('T -> Async<unit>) -> Async<unit>
    member Zero : unit -> Async<unit>
    member Combine : Async<unit> * Async<'T> -> Async<'T>
    member While : (unit -> bool) * Async<unit> -> Async<unit>
    member Return : 'T -> Async<'T>
    member Delay : (unit -> Async<'T>) -> Async<'T>
    member Bind: Async<'T> * ('T -> Async<'U>) -> Async<'U>
```

**EXAMPLE 4**  The two cases of `Eventually<'T>` distinguish a result
from a suspended computation. Each call to `step` resumes at most one
continuation.

```clef
type Eventually<'T> =
    | Done of 'T
    | NotYetDone of (unit -> Eventually<'T>)

module Eventually : ceBuilder =
    let rec Bind e k =
        match e with
        | Done x -> NotYetDone (fun () -> k x)
        | NotYetDone work -> NotYetDone (fun () -> Bind (work ()) k)

    let Return x = Done x
    let ReturnFrom e = e
    let Delay f = NotYetDone f
    let Zero () = Done ()
    let Combine e1 e2 = Bind e1 (fun () -> e2)

    let step c =
        match c with
        | Done _ -> c
        | NotYetDone f -> f ()

let comp = Eventually {
    let! x = Done 3
    return x + 4
}
```

NOTE  [Computation expressions as delimited continuations](/docs/design/language/standing-art-clef-metaprogramming/#computation-expressions-as-delimited-continuations)
illustrates the role of `Bind` in a monadic builder.

### Sequence Expressions

An expression in one of the following forms is a _sequence expression_ :

```fsgrammar
seq { comp-expr }
seq { short-comp-expr }
```

For example:

```fsharp
seq { for x in [ 1; 2; 3 ] do for y in [5; 6] do yield x + y }
seq { for x in [ 1; 2; 3 ] do yield x + x }
seq { for x in [ 1; 2; 3 ] -> x + x }
```

Sequence expressions elaborate directly. The following equations specify
the equivalent operations. They do not introduce a library builder type.

```fsgrammar
Yield(v)              = Seq.singleton v
YieldFrom(s)          = s
Return(())            = Seq.empty
Combine(xs1, xs2)     = Seq.append xs1 xs2
For(xs, g)            = Seq.collect g xs
While(guard, body)    = SequenceExpressionHelpers.EnumerateWhile guard body
Using(resource, xs)   = SequenceExpressionHelpers.EnumerateUsing resource xs
```

### Range Expressions

Expressions of the following forms are _range expressions_.

```fsgrammar
{ e1 .. e2 }
{ e1 .. e2 .. e3 }
seq { e1 .. e2 }
seq { e1 .. e2 .. e3 }
```

Range expressions generate sequences over a specified range. For example:

```fsgrammar
seq { 1 .. 10 } // 1; 2; 3; 4; 5; 6; 7; 8; 9; 10
seq { 1 .. 2 .. 10 } // 1; 3; 5; 7; 9
 
```

Range expressions involving `expr1 .. expr2` are translated to uses of the `(..)` operator, and those
involving `expr1 .. expr1 .. expr3` are translated to uses of the `(.. ..)` operator:

```fsgrammar
seq { e1 .. e2 } → ( .. ) e1 e2
seq { e1 .. e2 .. e3 } → ( .. .. ) e1 e2 e3
```

The `(..)` operator generates a sequence (`seq<'T>`) for the range of values between the start (`expr1`) and finish (`expr2`) values, using an increment of `1`. The `(.. ..)` operator generates a sequence for the range of values between the start (`expr1`) and finish (`expr3`) values, using an increment of `expr2`.

The `seq` keyword, which denotes the type of computation expression, can be omitted for simple
range expressions.

Range expressions also occur as part of the translated form of expressions, including the following:

- `[ expr1 .. expr2 ]`
- `for var in expr1 .. expr2 do expr3`

A sequence iteration expression of the form `for var in expr1 .. expr2 do expr3` is elaborated as a simple for loop-expression ([§](expressions.md#simple-for-loop-expressions)).

### Array Comprehensions

An expression in one of the following forms is an _array comprehension_ producing `array<'T>` (or mutable `array<'T>` when prefixed with `mutable`):

```fsgrammar
[ comp-expr ]
[ short-comp-expr ]
[ range-expr ]
```

Both explicit `yield` and implicit bare element expressions are supported without opt-in. An element of an array comprehension waits until first needed unless it reads mutable storage or is not pure:

```clef
let x2 = [ yield 1; yield 2 ]
let x3 = [
    1
    if isMonday () then
        2
]
```

Legacy `[| cexpr |]` is deprecated (`CCS8520`) in favor of `[ cexpr ]`. To construct a persistent `list<'T>`, use `Empty`, `::`, or `List.of [ ... ]`.

### 'printf' Formats

Format strings are strings with `%` markers as format placeholders. Format strings are analyzed at
compile time and statically typed as a result of that analysis.
They are typically used with `printf`, `printfn`, `fprintf`, or `sprintf`. Format strings receive special treatment in order to type check uses of
these functions precisely at compile time.

A constant string with expected type `PrintfFormat<'Printer,'State,'Residue,'Result,'Tuple>`
is a printf-style format string. Static analysis of the string resolves the type parameters.

- `'Printer` is the function type obtained by applying a printf-like function to the format string.
- `'Tuple` is the type of the tuple of values produced when the format string is used as a generator.

A format placeholder has the following shape:

`%[flags][width][.precision][type]`

where:

`flags` are 0 , -, +, and the space character. The # flag is invalid and results in a compile-time error.

`width` is an integer that specifies the minimum number of characters in the result.

`precision` is the number of digits to the right of the decimal point for a floating-point type..

`type` is as shown in the following table.

| Placeholder string | Type |
| --- | --- |
| `%b` | `bool` |
| `%s` | `string` |
| `%c` | `char` |
| `%d, %i` | `int` (or `enum`), optionally with a unit of measure |
| `%u` | `int` (or `enum`) formatted as an unsigned integer |
| `%x` | `int` (or `enum`) formatted as an unsigned hexadecimal integer with lowercase letters a through f. |
| `%X` | `int` (or `enum`) formatted as an unsigned hexadecimal integer with uppercase letters A through F. |
| `%o` | `int` (or `enum`) formatted as an unsigned octal integer. |
| `%e, %E, %f, %F, %g, %G` | `float`, optionally with a unit of measure |
| `%M` | `decimal`, possibly with a unit of measure |
| `%O` | Any type with compile-time resolved `ToString` member |
| `%A` | Any type with compile-time resolved formatting |
| `%a` | Formatter of type `'State -> 'T -> 'Residue` for a fresh variable type `'T` |
| `%t` | Formatter of type `'State -> 'Residue` |

For `%O` and `%A` the implementation shall resolve formatting members statically, without runtime type inspection. See [Native Type Mappings](native-type-mappings.md#the-universal-base-type-obj-is-not-available).

For example, the format string "`%s %d %s`" is given the type `PrintfFormat<(string -> int -> string -> 'd), 'b, 'c, 'd, (string * int * string)>` for fresh variable types `'b`, `'c`, `'d`. Applying `printf`
to it yields a function of type `string -> int -> string -> unit`.

## Application Expressions

### Basic Application Expressions

Application expressions involve variable names, dot-notation lookups, function applications, method
applications, type applications, and item lookups, as shown in the following table.

| Expression | Description |
| --- | --- |
| `long-ident-or-op` | Long-ident lookup expression |
| `expr '.' long-ident-or-op` | Dot lookup expression |
| `expr expr` | Function or member application expression |
| `expr(expr)` | High precedence function or member application expression |
| `expr<types>` | Type application expression |

**EXAMPLE**  The following expressions illustrate qualified lookup,
application and explicit type arguments.

```clef
Array.length [ 1; 2; 3 ]
String.length("abc")
Map.empty<int, int>
```

Clef has no classes, object constructors (`new T(...)`), object expressions
(`{ new ... }`) or `global` pseudo-identifier. Record literals and union
constructors construct records, structs and unions.

[Application resolution](inference-application-resolution.md#resolving-application-expressions)
decomposes an expression into a leading expression `expr` and a list of
projections `projs`. The resulting elaborated expression may include the
following forms.

- Uses of named values
- Uses of union cases
- Record constructions
- Applications of functions
- Applications of methods (including methods that access properties)
- Uses of fields, both static and instance
- Uses of active pattern result elements

Additional constructs may be inserted when resolving method calls into simpler primitives:

- The use of a method or value as a first-class function may result in a function expression.

    For example, `String.length` elaborates to `fun v -> String.length v`
    for a fresh variable `v`.

- The use of optional arguments results in the insertion of `Some(_)` and `None` data constructions in
    the elaborated expression.

For uses of active pattern results (see [§](namespaces-and-modules.md#active-pattern-definitions-in-modules)), for result `i` in an active pattern that has `N` possible
results of types `types`, the elaborated expression form is a native union case `ChoiceiOfN` of type
`Choice<types>`.

### Operator Expressions

Operator expressions are specified in terms of their shallow syntactic translation to other constructs.
The following translations are applied in order:

```fsgrammar
infix-or-prefix-op e1 → (~infix-or-prefix-op) e1
prefix-op e1 → (prefix-op) e1
e1 infix-op e2 → (infix-op) e1 e2
```

> Note: When an operator that may be used as either an infix or prefix operator is used in
prefix position, a tilde character `~` is added to the name of the operator during the
translation process.

The parenthesized operator name is then treated as an identifier and the standard rules for
unqualified name resolution ([§](inference-name-resolution.md)) in expressions are applied. The expression may resolve to a
specific definition of a user-defined or intrinsic operator. For example:

```fsharp
let (+++) a b = (a,b)
3 +++ 4
```

In the absence of an explicit local definition of `(+)`,

```fsharp
3 + 4
```

resolves to the built-in infix operator `(+)`.

Some intrinsic operators receive special treatment in this specification. In
particular:

- The reference-cell operators [`!` and `:=`](#reference-cells)
- The `&expr` address-of operator ([§](expressions.md#the-addressof-operator))
- The `expr && expr` and `expr || expr` shortcut control flow operators ([§](expressions.md#shortcut-operator-expressions))
- The intrinsic arithmetic, bitwise, and comparison operators, such as `+`, `-`, `*`, `/`, `%`, `**`, `<<<`, `>>>`, `&&&`, `|||`, and `^^^`.

If no user or library definition applies, [name resolution](inference-name-resolution.md)
requires a static member with the operator's name on the type of an
operand. The following operators resolve to static members of `Receiver`
by [member constraint invocation](#member-constraint-invocation-expressions).

```clef
type Receiver = { LatestMessage: string }
with
    static member (<--) (receiver: Receiver, message: string) =
        { receiver with LatestMessage = message }

    static member (-->) (message: string, receiver: Receiver) =
        { receiver with LatestMessage = message }

let r = { LatestMessage = "no message" }

r <-- "Message One"

"Message Two" --> r
```

### The AddressOf Operator

An address-of expression `&e` denotes a passing reference to the storage of `e`. It does
not copy the stored value. The expected passing type determines whether the
reference is an `inref<'T>`, `byref<'T>` or `outref<'T>`.

A caller shall supply `&e` or an existing reference of the required passing
type for a writable reference parameter (`byref<'T>` or `outref<'T>`); for an
`inref<'T>` parameter, the Program Hypergraph also resolves a value expression
directly without copying. The storage may be a local variable, an
argument, a field, an array element or a mutable global. Its access kind
shall admit the requested operations. These restrictions apply to the
prefix address-of intrinsic `(~&)`.

The implementation shall apply the [aliasing and access rules](access-kinds.md#access-and-passing-types)
to the storage denoted by each path. It shall infer the lifetime of a
returned reference from the [contributing inputs](memory-regions.md#lifetime-constraints).
A program shall not store a passing reference in a tuple, heap object or
escaping closure. A function parameter or result of reference type does
not itself store a reference in a closure.

**EXAMPLE**  For a mutable record `p` whose fields `X` and `Y` occupy disjoint
storage, `swap &p.X &p.Y` forms passing references to two distinct locations. `swap &p.X &p.X`
attempts two writable passing references to the same location.

### Lookup Expressions

Lookup expressions are specified by syntactic translation:

`e1.[eargs]` → `e1.get_Item(eargs)`

`e1.[eargs] <- e3` → `e .set_Item(eargs, e3)`

In addition, for the purposes of resolving expressions of this form, array types of rank 1, 2, 3, and 4
are assumed to support a type extension that defines an `Item` property that has the following
signatures:

```fsharp
type 'T[] with
    member arr.Item : int -> 'T

type 'T[,] with
    member arr.Item : int * int -> 'T

type 'T[,,] with
    member arr.Item : int * int * int -> 'T

type 'T[,,,] with
    member arr.Item : int * int * int * int -> 'T
```

In addition, if type checking determines that the type of `e1` is a named type that supports the
`DefaultMember` attribute, then the member name identified by the `DefaultMember` attribute is used
instead of Item.

### Slice Expressions

For native contiguous containers (`array<'T>`, `View<'T>`, `ReadOnlyView<'T>`, and `string` as an immutable array of `char`), 1-D slice expressions `arr.[lo..hi]`, `arr.[lo..]`, `arr.[..hi]`, and `arr.[*]` **SHALL** return a **zero-copy region-backed view** lowered directly to `memref.subview` (and O(1) `{ buf, off, len }` on JSIR), never copying elements:

- Slicing `array<'T>` or `View<'T>` produces nominal Tier 1 type **`View<'T>`** (coeffect-independent) with `slice.permitted = projectPerm parent.permitted ReadWrite` (blocking writes on slices of `ReadOnly` `[ ... ]` with `CLEF4029`, alias `CCS8020`).
- Slicing `ReadOnlyView<'T>` produces nominal Tier 1 type **`ReadOnlyView<'T>`** (`permitted = ReadOnly (01)`), and slicing `string` produces `string` (immutable zero-copy codepoint slice).
- When `hi < lo`, a slice produces an empty view of length `0` regardless of `lo` and `hi` (there is no `null`). When `lo <= hi`, ProofKernel discharges `0 <= lo /\ hi + 1 <= dim` (with `View.length slice = hi - lo + 1`) in `QF_LIA` (`CCS8350` on static out-of-bounds). Slices are not l-values (`arr.[lo..hi] <- v` is rejected).
- Callers requiring a fresh owned `array<'T>` copy use explicit library functions: `Array.slice lo hi arr` (inclusive `lo..hi`, matching `arr.[lo..hi]` and `View.slice lo hi v`), `Array.take n arr`, `Array.skip n arr`, `Array.copy arr`, or `View.toArray slice`.

For user-defined sliceable types, multi-dimensional slice expressions translate as:

`e1.[sliceArg1, ..., sliceArgN]` → `e1.GetSlice(args1, ..., argsN)`

`e1.[sliceArg1, ..., sliceArgN] <- expr` → `e1.SetSlice(args1, ..., argsN, expr)`

where each `sliceArgN` is one of the following and translated to `argsN` (giving one or two args) as
indicated:

`*` → `None, None`

`e1..` → `Some e1, None`

`..e2` → `None, Some e2`

`e1..e2` → `Some e1, Some e2`

`idx` → `idx`

Because this is a shallow syntactic translation, the `GetSlice` and `SetSlice` name may be resolved by
any of the relevant _Name Resolution_ ([§](inference-name-resolution.md)) techniques, including defining the method as a type
extension for an existing type.

For example, if a matrix type defines the appropriate `GetSlice` member:

```clef
matrix.[1..,*]     // rows 1.. from a matrix
matrix.[1..3,*]    // rows 1..3 from a matrix
matrix.[*,1..3]    // columns 1..3 from a matrix
matrix.[1..3,1..3] // 3x3 sub-matrix
matrix.[3,*]       // row 3 as a vector
matrix.[*,3]       // column 3 as a vector
```

### Member Constraint Invocation Expressions

Because Clef resolves every generic parameter `'a` statically at compile time with no `^a` sigil and no witness-call wrapper, members required by a member constraint ([§](types-and-type-constraints.md#member-constraints)) are invoked directly with ordinary member-call syntax (`x.Name(...)` for instance members, `'a.Name(...)` for static members), without requiring `inline`:

```clef
type Duck : struct = { Name: string }
    with
        member _.Speak() = "I'm a duck"
        member _.MakeNoise() = "quack"

type Dog : struct = { Name: string }
    with
        member _.Speak() = "I'm a dog"
        member _.MakeNoise() = "grrrr"

let speak<'a when 'a : (member Speak : unit -> string)
              and 'a : (member MakeNoise : unit -> string)> (a: 'a) =
    printfn "It said: %s" (a.Speak())
    printfn "Then it went: %s" (a.MakeNoise())

speak { Duck.Name = "Daffy" }
speak { Dog.Name = "Rex" }
```

Outputs:

```fsother
It said: I'm a duck
Then it went: quack
It said: I'm a dog
Then it went: grrrr
```

### Assignment Expressions

The operators `<-` and `:=` have equal precedence. Both bind less tightly
than `,` and `||` and more tightly than `;`.

**EXAMPLE**  `r := e1, e2` assigns the pair `(e1, e2)` to `r`. In
`(r := e1), e2` the assignment is the first component of the pair.

#### Reference cells

The implementation shall provide the following type and operations in scope.

```clef
type ref<'T> = { mutable contents: 'T }
val ref  : 'T -> ref<'T>
val (!)  : ref<'T> -> 'T
val (:=) : ref<'T> -> 'T -> unit
```

Demand for `ref e` shall demand `e` to initialize the cell. The implementation
shall place the cell on the stack, in a memory region or in mutable storage
of program lifetime. A heap-free target shall not allocate the cell on a heap.

`!r` reads `r.contents`. The operator `!` is reserved. Longer operator names
beginning with `!`, except `!=`, are available for user definitions.

`r := v` has the effect and result of `r.contents <- v`. A program shall
not assign through a read-only reference to the cell (`CLEF4029`).

#### Assignment to a storage location

Assignment to a storage location has the following form.

```fsharp
expr1 <- expr2
```

A modified version of _Unqualified Lookup_ ([§](inference-application-resolution.md#unqualified-lookup)) is applied to the expression `expr1` using a fresh
expected result type `ty`, producing an elaborated expression `expr1`. The last qualification for `expr1`
shall resolve to one of the following constructs.

- An invocation of a property with a setter method. The property may be an indexer.

    Type checking incorporates `expr2` as the last argument in the method application resolution for
    the setter method. The overall elaborated expression is a method call to this setter property and
    includes the last argument.

- A mutable value `path` of type `ty`.

    Type checking of `expr2` uses the expected result type `ty` and generates an elaborated expression
    `expr2`. The overall elaborated expression is an assignment to a value reference `&path <-stobj expr2`.

- A reference to a value `path` of type `byref<ty>`.

    Type checking of `expr2` uses the expected result type `ty` and generates an elaborated expression
    `expr2`. The overall elaborated expression is an assignment to a value reference `path <-stobj expr2`.

- A reference to a mutable field `expr1a.field` with the actual result type `ty`.

    Type checking of `expr2` uses the expected result type `ty` and generates an elaborated expression
    `expr2`. The overall elaborated expression is an assignment to a field (see [§](expressions.md#taking-the-address-of-an-elaborated-expression)):

    `AddressOf(expr1a.field, DefinitelyMutates) <-stobj expr2`

- An array lookup `expr1a.[expr1b]` where `expr1a` has type `ty[]`.

    Type checking of `expr2` uses the expected result type `ty`. The elaborated expression assigns to the array element ([AddressOf](#taking-the-address-of-an-elaborated-expression)).

    `AddressOf(expr1a.[expr1b], DefinitelyMutates) <-stobj expr2`

A local binding of a value type shall be mutable for an assignment to modify
its immediate contents, including the fields of a nested value type.

**EXAMPLE**

```clef
type SA : struct = { mutable x : int }
type SB : struct = { mutable sa : SA }

let s1 = { x = 0 }
let mutable s2 = { x = 0 }
let s3 = { sa = { x = 0 } }
let mutable s4 = { sa = { x = 0 } }

s1.x <- 3       // Rejected, s1 is immutable
s3.sa.x <- 3    // Rejected, s3 is immutable

s2.x <- 3
s4.sa.x <- 3
s4.sa <- { x = 2 }
```

## Control Flow Expressions

### Parenthesized and Block Expressions

A _parenthesized expression_ has the following form:

```fsgrammar
(expr)
```

A _block expression_ has the following form:

```fsgrammar
begin expr end
```

The expression `expr` is checked with the same initial type as the overall expression.

The elaborated form of the expression is simply the elaborated form of `expr`.

### Sequential Execution Expressions

A _sequential execution expression_ has the following form:

```fsgrammar
expr1 ; expr2
```

For example:

```fsharp
printfn "Hello"; printfn "World"; 3
```

The `;` token is optional when both of the following are true:

- The expression `expr2` occurs on a subsequent line that starts in the same column as `expr1`.

- The current pre-parse context that results from the syntax analysis of the program text is a
    `SeqBlock` ([§](lexical-filtering.md)).

When the semicolon is optional, parsing inserts a `$sep` token automatically and applies an additional
syntax rule for lightweight syntax ([§](lexical-filtering.md#basic-lightweight-syntax-rules-by-example)). The `;` token may be omitted
for sequential execution expressions that implement functions or immediately follow tokens such as
`begin` and `(`.

The expression `expr1` SHALL have type `unit`. If `expr1` has a non-`unit` type, it is a compile-time error (discarding a non-`unit` value requires an explicit `ignore expr1`). The expression `expr2` is then checked with the same initial type as the overall expression.

Sequential execution expressions are a primitive elaborated form.

### Conditional Expressions

A _conditional expression_ has the following forms

```fsgrammar
if expr1a then expr1b
elif expr3a then expr2b
...
elif exprna then exprnb
else exprlast
```

The `elif` and `else` branches may be omitted. For example:

```fsharp
if (1 + 1 = 2) then "ok" else "not ok"
if (1 + 1 = 2) then printfn "ok"
```

Conditional expressions are equivalent to pattern matching on Boolean values. For example, the
following expression forms are equivalent:

```fsgrammar
if expr1 then expr2 else expr3
match (expr1: bool) with true -> expr2 | false -> expr3
```

If the `else` branch is omitted, the expression is a _sequential conditional expression_ and is equivalent
to:

```fsgrammar
match (expr1: bool) with true -> expr2 | false -> ()
```

with the exception that the initial type of the overall expression is first asserted to be `unit`.

### Shortcut Operator Expressions

Under default definitions, expressions of the following form are respectively an _shortcut and expression_ and a _shortcut or expression_ :

```fsgrammar
expr && expr
expr || expr
```

These expressions are defined by their syntactic translation:

```fsgrammar
expr1 && expr2 → if expr1 then expr2 else false
expr1 || expr2 → if expr1 then true else expr2
```

These are the demand laws of the Clef intrinsic operators, including stored,
aliased and partially applied uses. Such uses SHALL retain the shared deferred
right operand and the same short-circuit behavior. Source lexical resolution
distinguishes a user-defined operator from these intrinsics; application shape
does not silently select a strict two-argument variant.

### Pattern-Matching Expressions and Functions

A _pattern-matching expression_ has the following form:

```fsgrammar
match expr with rules
```

Pattern matching is used to evaluate the given expression and select a rule ([§](patterns.md)). For example:

```fsharp
match (3, 2) with
| 1, j -> printfn "j = %d" j
| i, 2 -> printfn "i = %d" i
| _ -> printfn "no match"
```

A _pattern-matching function_ is an expression of the following form:

```fsgrammar
function rules
```

A pattern-matching function is syntactic sugar for a single-argument function expression that is
followed by immediate matches on the argument. For example:

```fsharp
function
| 1, j -> printfn "j = %d" j
| _ -> printfn "no match"
```

is syntactic sugar for the following, where x is a fresh variable:

```fsharp
fun x ->
    match x with
    | 1, j -> printfn "j = %d" j
    | _ -> printfn "no match"
```

### Sequence Iteration Expressions

An expression of the following form is a _sequence iteration expression_ :

```fsgrammar
for pat in expr1 do expr2 done
```

The done token is optional if `expr2` appears on a later line and is indented from the column position
of the for token. In this case, parsing inserts a `$done` token automatically and applies an additional
syntax rule for lightweight syntax ([§](lexical-filtering.md#basic-lightweight-syntax-rules-by-example)).

For example:

```fsharp
for x, y in [(1, 2); (3, 4)] do
    printfn "x = %d, y = %d" x y
```

The expression `expr1` is checked with a fresh initial type `tyexpr`. If `tyexpr` is a built-in iterable type (`array<'T>`, `list<'T>`, `seq<'T>`, `string`) or a static type satisfying the iteration protocol (an accessible `GetEnumerator : unit -> 'E` member whose return type `'E` provides `MoveNext : unit -> bool` and `Current : 'T`), the loop iterates deterministically without boxing or dynamic type tests:

```fsharp
let v = expr1.GetEnumerator()
while v.MoveNext() do
    match v.Current with
    | pat -> expr2
    | _ -> ()
```

If `'E` exposes a statically resolved `Dispose : unit -> unit` member, the compiler emits a deterministic call to `v.Dispose()` upon loop exit.

A sequence iteration of the form

```fsgrammar
for var in expr1 .. expr2 do expr3
```

where the type of `expr1` or `expr2` is equivalent to `int`, is elaborated as a simple for-loop expression
([§](expressions.md#simple-for-loop-expressions))

### Simple for-Loop Expressions

Clef has no `for var = expr1 to expr2` loop form (`to` is not a keyword); integer range loops are written with `in` and `..`:

```fsgrammar
for var in expr1 .. expr2 do expr3
```

For example:

```clef
for x in 1 .. 30 do
    printfn "x = %d, x^2 = %d" x (x * x)
```

The bounds `expr1` and `expr2` are checked with initial type `int`. The overall type of the expression is
`unit`, and the body `expr3` SHALL have static type `unit`.

The identifier introduced by an integer for-loop SHALL be an immutable source binding,
established afresh for each execution of the body with that iteration's value. Assignment
to it is a compile-time error. Closures retain that iteration's value under
[Closure Representation §2.2](closure-representation.md#22-capture-semantics); later
induction updates SHALL NOT change an earlier capture. An internal mutable counter
used in elaboration is distinct from the source binding and inaccessible through it.
Nested loops introduce distinct bindings even when their identifiers have the same
spelling. Existing closure placement and lifetime obligations still apply.

The following shows the elaborated form of a simple integer range for-loop expression for fresh variables `start`
and `finish`:

```clef
let start = expr1 in
let finish = expr2 in
for var in start .. finish do expr3
```

For-loops over integer ranges that are specified by variables are a primitive elaborated form. When
executed, the iterated range includes both the starting and ending values in the range, with an
increment of 1.

### While Expressions

A _while loop expression_ has the following form:

```fsgrammar
while expr1 do expr2 done
```

The `done` token is optional when `expr2` appears on a subsequent line and is indented from the
column position of the `while`. In this case, a `$done` token is automatically inserted, and an additional
syntax rule for lightweight syntax applies ([§](lexical-filtering.md#basic-lightweight-syntax-rules-by-example)).

For example:

```fsharp
while hasInput () do
    processNext ()
```

The overall type of the expression is `unit`. The expression `expr1` is checked with initial type `bool`. The body `expr2` of the while loop SHALL have type `unit`.

## Definition Expressions

A _definition expression_ has one of the following forms:

```fsgrammar
let function-defn in expr
let value-defn in expr
let rec function-or-value-defns in expr
use ident = expr1 in expr
```

Such an expression establishes a local function or value definition within the lexical scope of `expr`
and has the same overall type as `expr`.

In each case, the `in` token is optional if `expr` appears on a subsequent line and is aligned with the
token `let`. In this case, a `$in` token is automatically inserted, and an additional syntax rule for
lightweight syntax applies ([§](lexical-filtering.md#basic-lightweight-syntax-rules-by-example))

For example:

```fsharp
let x = 1
x + x
```

and

```fsharp
let x, y = ("One", 1)
x.Length + y
```

and

```fsharp
let id x = x in (id 3, id "Three")
```

and

```fsharp
let swap (x, y) = (y,x)
Array.map swap [ (1, 2); (3, 4) ]
```

and

```fsharp
let K x y = x in Array.map (K 3) [ 1; 2; 3; 4 ]
```

Function and value definitions in expressions are similar to function and value definitions in modules ([§](namespaces-and-modules.md#function-and-value-definitions-in-modules)) and computation expressions ([§](expressions.md#computation-expressions)), with the following
exceptions:

- A function or value definition in an expression shall not declare [explicit generic parameters](types-and-type-constraints.md#type-parameter-definitions).

    **EXAMPLE**  The expression `let f<'T> (x:'T) = x in f 3` is rejected.
- Function and value definitions in expressions are not public and are not subject to arity analysis
    ([§](inference-supplementary.md#arity-inference)).
- The implementation shall ignore custom attributes on the declaration, its parameters or its return arguments and issue a warning.

### Value Definition Expressions

A value definition expression has the following form:

```fsgrammar
let value-defn in expr
```

where _value-defn_ has the form:

```fsgrammar
mutable? access? pat typar-defns? return-type? = rhs-expr
```

Checking proceeds as follows:

1. Check the _value-defn_ ([§](inference-constraint-solving.md#checking-and-elaborating-function-value-and-member-definitions)), which defines a group of identifiers `identj` with inferred types `tyj`

2. Add the identifiers `identj` to the name resolution environment, each with corresponding type
    `tyj`.
3. Check the body `expr` against the initial type of the overall expression.

In this case, the following rules apply:

- If `pat` is a single value pattern `ident`, the resulting elaborated form of the entire expression is

    ```fsgrammar
    let ident1 <typars1> = expr1 in
    body-expr
    ```

    where ident1 , typars1 and expr1 are defined in [§](inference-constraint-solving.md#checking-and-elaborating-function-value-and-member-definitions).

- Otherwise, the resulting elaborated form of the entire expression is

    ```fsgrammar
    let tmp <typars1 ... typars n> = expr in
    let ident1 <typars1> = expr1 in
    ...
    let identn <typarsn> = exprn in
    body-expr
    ```

    where `tmp` is a fresh identifier and `identi`, `typarsi`, and `expri` all result from the compilation of
    the pattern `pat` ([§](patterns.md)) against the input `tmp`.

Value definitions in expressions may be marked as `mutable`. For example:

```fsharp
let mutable v = 0
while v < 10 do
    v <- v + 1
    printfn "v = %d" v
```

Such variables are implicitly dereferenced each time they are used.

### Function Definition Expressions

A function definition expression has the form:

```fsgrammar
let function-defn in expr
```

where `function-defn` has the form:

```fsgrammar
inline? access? ident-or-op typar-defns? pat1 ... patn return-type? = rhs-expr
```

Checking proceeds as follows:

1. Check the `function-defn` ([§](inference-constraint-solving.md#checking-and-elaborating-function-value-and-member-definitions)), which defines `ident1`, `ty1`, `typars1` and `expr1`
2. Add the identifier `ident1` to the name resolution environment, each with corresponding type `ty1`.
3. Check the body `expr` against the initial type of the overall expression.

The resulting elaborated form of the entire expression is

```fsgrammar
let ident1 < typars1 > = expr1 in
expr
```

where `ident1` , `typars1` and `expr1` are as defined in [§](inference-constraint-solving.md#checking-and-elaborating-function-value-and-member-definitions).

### Recursive Definition Expressions

An expression of the following form is a _recursive definition expression_:

```fsgrammar
let rec function-or-value-defns in expr
```

The defined functions and values are available for use within their own definitions; that is, they can be
used within any of the expressions on the right-hand side of `function-or-value-defns`. Multiple
functions or values may be defined by using `let rec ... and ...`. For example:

```fsharp
let test() =
    let rec twoForward count =
        printfn "at %d, taking two steps forward" count
        if count = 1000 then "got there!"
        else oneBack (count + 2)
    and oneBack count =
        printfn "at %d, taking one step back " count
        twoForward (count - 1)

    twoForward 1

test()
```

In the example, the expression defines a set of recursive functions. A recursive definition SHALL NOT be marked `inline`: `let rec inline` is refused at compile time. If one or more recursive values
are defined, the recursive expressions are analyzed for safety ([§](inference-constraint-solving.md#recursive-safety-analysis)). This may result in compile-time errors.

#### Nested Recursive Functions and Captures

The implementation shall identify and propagate captures of nested
named functions, including recursive functions, during
[capture analysis](closure-representation.md#32-capture-analysis).
Top-level functions have no enclosing scope to capture.

```fsharp
let sumTo (n: int) : int =
    let rec loop acc i =
        if i > n then acc    // 'n' is captured from enclosing scope
        else loop (acc + i) (i + 1)
    loop 0 1
```

Here `loop` captures `n` from `sumTo`. In the next example, its own
parameter `n` shadows the outer binding.

```fsharp
let factorialTail (n: int) : int =
    let rec loop acc n =     // 'n' is a parameter, shadows outer 'n'
        if n <= 1 then acc
        else loop (acc * n) (n - 1)
    loop 1 n
```

The [calling convention for nested named functions](closure-representation.md#8-nested-named-functions-vs-escaping-closures)
prepends captures to the explicit parameters. In `sumTo`, `loop 0 1`
therefore calls `loop(n, 0, 1)` with generated signature
`loop(n: int, acc: int, i: int) -> int`. In `factorialTail`, `loop` has no
capture parameter.

### Deterministic Disposal Expressions

A _deterministic disposal expression_ has the form:

```fsgrammar
use ident = expr1 in expr2
```

For example:

```fsharp
use inStream = File.openText "input.txt"
let line1 = inStream.ReadLine()
let line2 = inStream.ReadLine()
(line1,line2)
```

The expression is first checked as an expression of form `let ident = expr1 in expr2` ([§](expressions.md#value-definition-expressions)), which results in an elaborated expression of the following form:

```fsgrammar
let ident1 : ty1 = expr1 in expr2.
```

Only one value may be defined by a deterministic disposal expression, and the definition is not
generalized ([§](inference-constraint-solving.md#generalization)). The type `ty1` shall resolve to a
statically known `Dispose : unit -> unit` member (or compiler-tracked region/resource cleanup hook).
When control exits the lexical scope of `expr2`, the cleanup action is emitted deterministically along
every scope exit path without exception unwinding or null checks:

```fsgrammar
let ident1 : ty1 = expr1
let result = expr2
ident1.Dispose()
result
```

> **Clef Note**: In Clef, `use` bindings provide deterministic, compile-time-verified resource cleanup. Clef has no exceptions and is null-free by construction, so disposal requires neither `try/finally` unwinding nor null checks.

## Type-related Expressions

### Type-Annotated Expressions

A _type-annotated expression_ has the following form, where `ty` indicates the static type of `expr`:

```fsgrammar
expr : ty
```

For example:

```fsharp
(1 : int)
let f x = (x : string) + x
```

When checked, the initial type of the overall expression is asserted to be equal to `ty`. Expression `expr`
is then checked with initial type `ty`. The expression elaborates to the elaborated form of `expr`. This
ensures that information from the annotation is used during the analysis of `expr` itself.

## Quoted Expressions

Clef has quoted expressions of two forms:

```fsgrammar
<@ expr @>

<@@ expr @@>
```

The first form is _strongly typed_, the second _weakly typed_.
The compiler supplies the intrinsic type constructor `Expr<ty>`.
There is no `Expr` module, `ReflectedDefinition` attribute or quotations
namespace. A reference to the library quotations namespace shall be
rejected with `CCS8080`.

The compiler shall type-check the body in place and elaborate it into the
same program graph nodes as other expressions. It shall inspect those
nodes as compile-time data. Executed code cannot hold, pass or evaluate a
quotation. The implementation shall report `CLEF7022` (`CCS8066`) at a reference to a
quotation from executed code or at a quotation in an executed expression.

A quotation binding is a declaration. Module initialization and reachability
shall exclude it. It emits no runtime definition, including when unused.
A quotation may refer to another quotation binding.

The compiler reads two kinds of data from the program graph.

- **Declarations** are read structurally by type and field names, including
  [platform descriptors](platform-bindings.md), generated bindings
  (`Expr<TypeDescriptor>` and `Expr<FunctionDescriptor>`) and
  [peripheral descriptors](native-type-mappings.md). A quoted record is
  read as a plain record value. For [platform predicates](platform-predicates.md),
  the implementation shall decide the supported closed Boolean fragment at the required boundary.
- **Laws** use a total, terminating, closed-form sublanguage. The range law
  in [Numeric Selection §4](numeric-selection.md) computes an image in the
  outward-rounded interval domain at compile time.

Neither operation requires a runtime expression tree or library reader.

NOTE  [Quotations as semantic carriers](/docs/design/language/standing-art-clef-metaprogramming/#quotations-as-semantic-carriers)
illustrates a peripheral descriptor.

### Strongly Typed Quoted Expressions

```fsgrammar
<@ expr @>
```

For example:

```fsharp
<@ 1 + 1 @>

<@ (fun x -> x + 1) @>
```

The type of the first is `Expr<int>`, of the second `Expr<int -> int>`. When checked, the initial type of `<@ expr @>` is asserted to be of the form `Expr<ty>` for a fresh type `ty`, and `expr` is checked with initial type `ty`.

### Weakly Typed Quoted Expressions

```fsgrammar
<@@ expr @@>
```

A weakly typed quotation omits the type argument: `<@@ 1 + 1 @@>` has type `Expr<ty>` for a fresh `ty` constrained only by the body. In a type annotation the bare name `Expr` denotes `Expr<_>`.

### Expression Splices

The implementation shall reject `%expr` and `%%expr` with `CCS8065`.
One descriptor may reference another quotation binding through ordinary
record construction.

## Evaluation of Elaborated Forms

### Default Demand and Sharing

Clef is **lazy by default for pure expressions that read no mutable storage**, with call-by-need sharing. A pure binding, argument, or element that reads no mutable storage denotes a deferred computation whose identity exists before its result: merely binding, passing, or capturing it SHALL NOT force it unless marked `eager`. Its first demand evaluates it once; later demands through the same binding share that result rather than replaying it.

When a local value definition or aggregate constructor is reached, it shall evaluate each initializer that reads mutable storage or has an observable effect. A supplied **ordinary argument** remains deferred, including an effectful argument or a read of mutable storage ([Evaluating Function Applications](#evaluating-function-applications)). Primitive and intrinsic operations have their own demand rules. Module-level bindings follow [Program Structure and Execution](program-structure-and-execution.md).

- `let old = a.[0]` followed by `a.[0] <- 9` binds `old` to the element's value before the mutation.
- `let x = (trace 1; 42)` executes `trace 1` where the binding is reached, even if `x` is never used.
- A pure expression with no mutable reads (`let y = expensive ()`) waits until `y` is first demanded (or forced via `eager`).
- In a sequential expression `expr1; expr2`, `expr1` (type `unit`) executes before `expr2`. Entry, startup, resource, subscription, and foreign-call contracts specify their activation boundaries separately.

Demand is operation-specific. A branch demands its condition and selected arm;
an arithmetic operation demands the operands needed for its result; a case test
demands a union's tag without thereby demanding every payload. Application syntax,
a type annotation, compiler traversal or a physical layout choice is not proof
that every written operand executes. The operation's declared argument
boundary remains distinct from a later application of a function-valued result.

Demand of a selected arm is demand of the arm's value. Within a selected arm, or
within a reached loop iteration or activated callable body, the definition,
sequencing and operator demand rules of this section apply exactly as at the
start of a function body. A demand that the arm's own value requires, with no
further branch, loop, callable boundary or ordinary argument position between the
definition and that demand, is unconditional relative to that arm: selection of
the arm is its only condition. Demand that occurs only within a nested unselected
arm, a later loop iteration, a deferred body or an undemanded argument remains
conditional. Implementations SHALL classify a binding's first demand relative to
the innermost activation that contains both the definition and the demand.

An implementation may evaluate earlier or eliminate a suspension only when it
proves preservation of required results, termination, observable effects, sharing,
storage identity and lifetime. In particular, earlier evaluation cannot execute
an otherwise undemanded effect or divergent computation. Flat closures and thunks
provide representations for deferred values; their layout alone is not that
proof. The implementation SHALL preserve source demand and effect relationships
through elaboration, admission, witnessing and target lowering.

Explicit `Lazy<'T>` exposes a memoized force operation; `seq<'T>` exposes fresh
enumeration state; `Incremental<'T>` adds tracked invalidation and cache validation
(a deferred start boundary is an ordinary function `unit -> 'T`). Clef provides all
four pipe operators (`|>`, `<|`, `||>`, `<||`), which preserve demand and eager
boundaries. They refine the default and are
not interchangeable cache or scheduling policies. See [Lazy Representation](lazy-representation.md),
[Sequence Representation](seq-representation.md) and [Incremental Computation](incremental-computation.md).

### Values and Execution Context

The execution of demanded elaborated Clef expressions results in values. Values include:

- Primitive constant values
- Values for value types, containing a value for each field in the value type
- Function values with associated closure environments
- References to record and union instances
- Pointers to mutable locations (including static mutable locations, mutable fields and array elements)

Evaluation assumes the following evaluation context:

- A global environment that maps module-qualified names to values
- A local environment mapping names of variables to values
- The scoped cleanup obligations established by resource-management constructs

Native recoverable failures are explicit `Result` values under
[Error Handling](error-handling.md#application-runtime-error-handling).
There is no native exception-handler stack. Always-active invariant failure,
including an [exhausted match](patterns.md#exhausted-match-rules), terminates
with a diagnostic. Scoped cleanup has its own ordering obligations; it is not
an implicit conversion of a failure into a recoverable result.

### Parallel Execution and Memory Model

In a concurrent environment, evaluation may involve both multiple active computations (multiple
concurrent and parallel threads of execution) and multiple pending computations (pending
callbacks, such as those activated in response to an I/O event).

If multiple active computations concurrently access mutable locations, atomicity guarantees depend on the size and alignment of the values:

- Reads and writes of sizes less than or equal to one machine word are atomic when properly aligned.
- Larger values require explicit synchronization for atomic access.

The [`mutable volatile` field modifier](type-definitions.md#field-modifiers)
specifies volatile access and memory ordering for a mutable location.

### Zero Values

A _zero value_ is the default value of a type that permits
[default initialization](types-and-type-constraints.md#default-initialization).
For an eligible struct, each field has its own type's zero value.
A reference type has no null zero value. The implementation shall reject
`Unchecked.defaultof<ty>` (`CCS8083`).

### Taking the Address of an Elaborated Expression

The internal operation `AddressOf(expr, mutation)` denotes a reference
to `expr` during elaboration of address-of expressions, assignments and
method or property calls on receivers of variable and value types.

The following rules specify the internal `AddressOf` operation used during
elaboration. A temporary introduced by this operation does not extend the
lifetime of an explicit [address-of reference](#the-addressof-operator) and shall not be
returned as a reference.

- If `path` names a mutable value, the elaborated form is `&path`. If `path` is already a reference of type `byref<ty>`, the elaborated form is `path`.
- An explicit [address-of reference](#the-addressof-operator) of immutable storage as `inref<'T>` denotes the original storage.
- For a mutable field `expra.field`, the elaborated form is `&(AddressOf(expra, mutation).field)`.
- For an array lookup `expra.[exprb]`, the elaborated form is `&(AddressOf(expra, mutation).[exprb])`.
- For other forms requiring a temporary, the elaborated form is `&v`, where `v` is a fresh mutable local
    initialized by adding `let mutable v = expr` to the overall elaborated expression.
    This initialization is a _defensive copy_ of an immutable value. If `expr` is a
    struct, `expr` is copied each time the `AddressOf` operation is applied, which results in a different
    address each time. To keep the struct in place, the field that contains it should be marked as
    mutable.

The `AddressOf` operation is computed with respect to `mutation`, which indicates whether the
relevant elaborated form uses the resulting pointer to change the contents of memory. This
assumption changes the errors and warnings reported.

- If `mutation` is `DefinitelyMutates`, the implementation shall reject a required defensive copy.
- If `mutation` is `PossiblyMutates`, then a warning is given if a defensive copy arises.

A compiler may upgrade `PossiblyMutates` to `DefinitelyMutates` for property setters and for methods known to mutate their receiver.

### Evaluating Value References

At runtime, an elaborated value reference `v` refers to its binding in the local
environment. A demand for its result forces an unevaluated binding once and
shares that result with subsequent references. Merely forwarding the binding's
deferred identity does not force its contents. Mutable references retain their
specified storage identity; call-by-need does not turn successive explicit
mutable reads into one immutable snapshot.

### Evaluating Function Applications

When the result of an elaborated application `f e1 ... en` is demanded:

- Demand `f` sufficiently to identify the callable. Preserve its actual code and
  captured environment rather than reconstructing its initializer.
- Associate each supplied expression with one shared deferred argument in its
  lexical environment. Supplying an ordinary argument does not force it,
  including when the expression has effects or reads mutable storage. At this activated application
  boundary, demand direct explicit eager actuals in source order under
  [Eager Expressions](#eager-expressions). A body that never demands an ordinary
  argument leaves it unevaluated; repeated demands share its result.
- If the callable declares `m <= n` arguments, extend its environment with the
  first `m` argument bindings and demand its body as required by the application.
  Any remaining arguments apply to the resulting callable at the subsequent
  application boundary; they are not forced in advance.
- If fewer than the declared arguments are supplied, produce a residual callable
  retaining the already supplied deferred identities. Later completion neither
  replays their expressions nor forces an operand merely because the operation
  has become fully supplied.

Each primitive or intrinsic establishes which arguments it demands and their
required effect order. Proven strictness can remove thunks while preserving this
behavior. Source argument position alone does not establish strictness.

### Evaluating Method Applications

The elaborated form is `e0.M(e1, ..., en)` for an instance method or
`M(e1, ..., en)` for a static method. Clef-defined methods follow the same
demand and sharing rules as function applications. The receiver is demanded to
the extent required for the selected member; it does not make every supplied
argument strict. Member resolution follows the admitted dispatch contract
([dispatch slot checking](inference-supplementary.md#dispatch-slot-checking)).
There is no null-reference exception path.

A foreign or platform method may require materialized arguments at its declared
call boundary. The boundary contract shall establish that demand and its effect
order. Ordinary Clef methods follow the function application rules.

### Evaluating Union Cases

At runtime, an elaborated use of a union case `Case(e1 , ..., en)` for a union type `ty` is evaluated as
follows:

- The constructor establishes the case label and a shared binding for each
  payload. It demands direct `eager` payloads, effectful payloads and payloads
  that read mutable storage at construction under [Default Demand and Sharing](#default-demand-and-sharing).
  Demanding the tag does not demand a deferred payload.
- Payload projections demand their corresponding bindings and share the results.
  Representation specialization may remove suspensions only under the default
  demand and sharing proof obligations above.
- Native union cases retain their admitted tag/payload representation; a case
  without a payload does not introduce a null inhabitant. Target-specific
  encodings shall preserve [Null-Freedom](error-handling.md#null-freedom) and the
  [discriminated-union contract](discriminated-union-representation.md).

### Evaluating Field Lookups

At runtime, an elaborated lookup of a Clef record or struct field is evaluated as follows:

- The elaborated form is `expr.F`.
- Evaluation of `expr` identifies the record or struct. The field is read at its compile-time offset. The first demand for a deferred immutable field evaluates its initializer and shares the result with subsequent demands.

> **Clef Note**: In Clef, there is no null reference check since all references are valid by construction.

### Evaluating Array Expressions

At runtime, an elaborated array expression `[ e1; ...; en ]` (or `mutable [ e1; ...; en ]`) is evaluated as follows:

- The array has the declared element order and retains one shared initialization
  computation per element. Its activated constructor demands direct `eager`
  elements, effectful elements and elements that read mutable storage in source
  order. Demanding shape alone does not demand deferred elements.
- Element access, mutation and external materialization shall preserve the
  admitted array storage and demand contract. A strict realization is valid only
  where it preserves the default demand and sharing rules, including effects.

### Evaluating Record Expressions

At runtime, an elaborated record construction `{ field1 = e1; ... ; fieldn = en }ty` is evaluated as
follows:

- Initializers for `mutable` fields, effectful field initializers, field initializers that read mutable storage, and direct `eager` field initializers are evaluated in source order when the record is constructed (so every `mutable` field always holds a concrete value and reading it evaluates nothing).
- Pure immutable field initializers that read no mutable storage retain a shared deferred binding and are evaluated on first field demand; unused pure fields remain deferred.
- Mutable fields of a non-`struct` record are shared across bindings (`let d = c` shares `c`'s mutable fields); copying a record explicitly uses `{ c }` (which copies mutable field values without forcing deferred immutable fields) or copy-and-update `{ c with ... }`.

### Evaluating Function Expressions

At runtime, an elaborated function expression `(fun v1 ... vn -> expr)` is evaluated as follows:

- The expression produces the callable for `expr` and its required captures; it
  does not execute the body.
- Immutable captures preserve their binding's value or shared deferred identity
  without forcing an unevaluated pure initializer. Mutable captures preserve the
  original storage cell. Already established values and references are retained,
  not reconstructed by replaying their initializers. Physical representation
  follows [Closure Representation](closure-representation.md).

### Evaluating Definition Expressions

A local value definition `pat = expr` (where `pat` is irrefutable) evaluates `expr` where the definition is reached whenever `expr` reads mutable storage, is not pure (has an observable effect), or is marked `eager`. Otherwise (a pure expression reading no mutable storage), `pat = expr` establishes one shared deferred initializer and the bindings introduced by `pat` in the local environment; demanding any binding forces the initializer once and shares its result across all bindings extracted from `pat`.

### Evaluating Integer For Loops

At runtime, an integer range for loop `for var in expr1 .. expr2 do expr3` is evaluated as follows:

- Expressions `expr1` and `expr2` are evaluated once, in that order, to values `v1` and `v2`.
- The expression `expr3` is evaluated repeatedly with a fresh immutable binding for `var`
    at each successive value in the inclusive range from `v1` to `v2`.
- If `v1` is greater than `v2` , then `expr3` is never evaluated.

### Evaluating While Loops

At runtime, while-loops `while expr1 do expr2` are evaluated as follows:

- Expression `expr1` is evaluated to a value `v1`.
- If `v1` is `true`, expression `expr2` is evaluated, and the expression `while expr1 do expr2` is
    evaluated again.
- If `v1` is `false`, the loop terminates and the result is the unit value `()`.

### Evaluating Sequential Execution Expressions

At runtime, elaborated sequential expressions `expr1 ; expr2` are evaluated as follows:

- The expression `expr1` is evaluated for its side effects and the result is discarded.
- The expression `expr2` is evaluated to a value `v2` and the result of the overall expression is `v2`.

### Evaluating AddressOf Expressions

The elaborated forms `&path`, `&(expr.field)`, `&(expra.[exprb])` and `&v`
evaluate to references to the corresponding storage locations, including
static fields, instance fields, array elements, arguments and local variables.
An `inref<'T>` can denote immutable storage. A `byref<'T>` or `outref<'T>`
shall denote writable storage in accordance with [Access Kinds](access-kinds.md#access-and-passing-types).

### Values with Underspecified Object Identity

Physical identity is not guaranteed for values of the following types:

- Function types
- Tuple types
- Immutable record types
- Union types

For two values of such types, the compiler may produce semantically equivalent
but physically distinct values. Equality and hashing are resolved statically at
compile time through the `=` operator and `'T : equality` constraint.
