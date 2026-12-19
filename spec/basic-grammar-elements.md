---
title: "Basic Grammar Elements"
weight: 40
category: Language
status: normative
---

This section defines grammar elements that are used repeatedly in later sections.

## Operator Names

Several places in the grammar refer to an `ident-or-op` rather than an `ident` :

```fsgrammar
ident-or-op :=
    | ident
    | ( op-name )
    | (*)
op-name :=
    | symbolic-op
    | range-op-name
    | active-pattern-op-name
range-op-name :=
    | ..
    | .. ..
active-pattern-op-name :=
    | | ident | ... | ident |
    | | ident | ... | ident | _ |
```

In operator definitions, the operator name is placed in parentheses. For example:

```fsgrammar
let (+++) x y = (x, y)
```

This example defines the binary operator `+++`. The text `(+++)` is an `ident-or-op` that acts as an
identifier with associated text `+++`. Likewise, for active pattern definitions (§ 7), the active pattern
case names are placed in parentheses, as in the following example:

```fsgrammar
let (|A|B|C|) x = if x < 0 then A elif x = 0 then B else C
```

Because an `ident-or-op` acts as an identifier, such names can be used in expressions. For example:

```fsgrammar
List.map ((+) 1) [ 1; 2; 3 ]
```

A program SHALL NOT redefine any built-in language operator (such as `+`, `-`, `*`, `/`, `|>`, `<|`, `||>`, `<||`, `>>`, `<<`, `::`, `=`, `<<<`, `>>>`, `&&&`, `^^^`, `|||`, `~~~`); attempting to bind a built-in operator as a `let` definition is refused at compile time. Programs MAY define custom symbolic operators that do not collide with built-in operators. To define a custom operator that begins with `*`, whitespace must follow the opening parenthesis; otherwise `(*` is interpreted as the start of a comment:

```clef
let ( *+* ) x y = (x + y)
let (>=>) f g x = Result.bind g (f x)
```

Symbolic operators and some symbolic keywords have a compiled name that is visible in the
compiled form of F# programs. The compiled names are shown below.

```fsgrammar
[]    op_Nil
::    op_ColonColon
+     op_Addition
-     op_Subtraction
*     op_Multiply
/     op_Division
**    op_Exponentiation
@     op_Append
^     op_Concatenate
%     op_Modulus
&&&   op_BitwiseAnd
|||   op_BitwiseOr
^^^   op_ExclusiveOr
<<<   op_LeftShift
~~~   op_LogicalNot
>>>   op_RightShift
~+    op_UnaryPlus
~-    op_UnaryNegation
=     op_Equality
<>    op_Inequality
<=    op_LessThanOrEqual
>=    op_GreaterThanOrEqual
<     op_LessThan
>     op_GreaterThan
?     op_Dynamic
?<-   op_DynamicAssignment
|>    op_PipeRight
||>   op_PipeRight2
|||>  op_PipeRight3
<|    op_PipeLeft
<||   op_PipeLeft2
<|||  op_PipeLeft3
!     op_Dereference
>>    op_ComposeRight
<<    op_ComposeLeft
<@ @> op_Quotation
<@@ @@> op_QuotationUntyped
~%    op_Splice
~%%   op_SpliceUntyped
~&    op_AddressOf
~&&   op_IntegerAddressOf
||    op_BooleanOr
&&    op_BooleanAnd
+=    op_AdditionAssignment
- =   op_SubtractionAssignment
*=    op_MultiplyAssignment
/=    op_DivisionAssignment
..    op_Range
.. .. op_RangeStep
```

Compiled names for other symbolic operators are `op_N1` ... `Nn` where `N1` to `Nn` are the names for the
characters as shown in the table below. For example, the symbolic identifier `<*` has the compiled
name `op_LessMultiply`:

```fsgrammar
>   Greater
<   Less
+   Plus
-   Minus
*   Multiply
=   Equals
~   Twiddle
%   Percent
.   Dot
&   Amp
|   Bar
@   At
#   Hash
^   Hat
!   Bang
?   Qmark
/   Divide
.   Dot
:   Colon
(   LParen
,   Comma
)   RParen
[   LBrack
]   RBrack
```

## Long Identifiers

Long identifiers `long-ident` are sequences of identifiers that are separated by ‘`.`’ and optional
whitespace. Long identifiers `long-ident-or-op` are long identifiers that may terminate with an
operator name.

```fsgrammar
long-ident := ident '.' ... '.' ident
long-ident-or-op :=
    | long-ident '.' ident-or-op
    | ident-or-op
```

## Constants

The constants in the following table may be used in patterns and expressions. The individual lexical
formats for the different constants are defined in [§](lexical-analysis.md#lexical-analysis)

```fsgrammar
const :=
    | int-literal           -- Exact integer literal of type "int" with point range [v, v] (see width-inference.md)
    | float-literal         -- Exact real literal of type "float" (see numeric-selection.md)
    | char                  -- Unicode character of type "char"
    | string                -- String of type "string" (UTF-8)
    | verbatim-string       -- String of type "string" (UTF-8)
    | triple-quoted-string  -- String of type "string" (UTF-8)
    | false | true          -- Boolean constant of type "bool"
    | '(' ')'               -- unit constant of type "unit"
```

## Attributes, Traits, and Modifiers

The `attributes~opt` element used throughout the grammar denotes zero or more bracketed attribute
lists. Following [RFC 0008](../rfcs/rfc-0008-attribute-rationalization.md), an attribute name SHALL
be drawn from the closed retained set of [Special Attributes and Types](special-attributes-and-types.md)
(14 user-usable attributes and the 3 `Clef.Core`-reserved markers); moved or pruned attribute names,
including `[<Measure>]` (retired by [RFC 0011](../rfcs/rfc-0011-dimension-and-measure.md) in favor of
contextual `measure Name` declarations and `<measure 'U>` parameters), are rejected with
`CCS0040 [RemovedAttribute]`.

```fsgrammar
attributes :=
    attribute-list ... attribute-list

attribute-list :=
    '[<' attribute ( ';' attribute )* '>]'

attribute :=
    long-ident ( '(' attribute-args ')' )~opt   -- retained attribute names only

param-type :=
    'inline' type                               -- inlined callback parameter (`f: inline 'A -> 'B`)
    type
```

Language semantics that were formerly attributes use native grammar elements defined in their
governing chapters:

| Element | Form | Defined In |
| --- | --- | --- |
| Type traits | `type T : struct(layout = Explicit), noEquality =` | [Type Definitions](type-definitions.md#type-traits) |
| Module traits | `module M : Sig<int>, ceBuilder, gradeZero =` | [Namespaces and Modules](namespaces-and-modules.md#module-traits) |
| Field modifiers | `mutable volatile F : int with offset(0)` | [Type Definitions](type-definitions.md#field-modifiers) |
| Binding modifiers | `let literal N = 64`, `let gradeZero f x = ...`, `val gradeZero ...` | [Namespaces and Modules](namespaces-and-modules.md) |
| Inline parameter types | `(f: inline 'A -> 'B -> 'C)` | this section |
| Access and passing types | `inref<'T>`, `outref<'T>`, `byref<'T>`, `ReadOnlyView<'T>`, `WriteOnlyView<'T>`, `ReadOnlyJsRef<'T>` | [Access Kinds](access-kinds.md#access-and-passing-types) |
| Documentation tags | `/// @deprecated: ...`, `/// @group: ...`, `/// @unlisted` | [Source Documentation](source-documentation.md) |

In `param-type`, `inline` binds across the entire arrow chain: `f: inline 'A -> 'B -> 'C` is
equivalent to `f: inline ('A -> 'B -> 'C)`. Explicit parentheses remain valid when nesting an inline
function type inside a tuple or composite type.

The `@` character in a documentation tag (`/// @deprecated:`) occurs only inside comment trivia and
never lexes as the `op_Append` operator; attribute, trait, and modifier syntax introduces no new use of
`@` in expressions.

## Operators and Precedence

### Categorization of Symbolic Operators

The following `symbolic-op` tokens can be used to form prefix and infix expressions. The marker `OP`
represents all `symbolic-op` tokens that begin with the indicated prefix, except for tokens that appear
elsewhere in the table.

```fsgrammar
infix-or-prefix-op :=
    +, -, +., -., %, %%, &, &&, ?+, ?-
prefix-op :=
    infix-or-prefix-op
    ~~ ~~~ ...  (two or more repetitions of ~; ~~~ is built-in bitwise NOT)
    !OP         (except !=)
infix-op :=
    infix-or-prefix-op
    -OP +OP |OP <OP >OP =OP &OP ^OP *OP /OP %OP @OP !=OP
                (or any of these preceded by one or more '.' or '?')
    :=
    ::
    $
    or
    ?
```

The operators `+`, `-`, `+.`, `-.`, `%`, `%%`, `&`, `&&`, `?+`, `?-` can be used as both prefix and infix operators. User-defined prefix unary operators have spellings starting with `!` (other than `!=`) or consisting of two or more `~` characters (other than built-in `~~~`), binding tighter than binary operators and adjacent application. When a built-in operator is supplied on a user-defined record or union type, it is defined as a `static member` on that type (redefining a built-in operator as a top-level `let` binding is refused; `static member (=)` is permitted only on types carrying `customEquality`):

```clef
type Mod7 : struct = { N: int }
with
    static member (~-) (x: Mod7) = { N = (7 - (x.N % 7)) % 7 }
    static member (+) (x1: Mod7, x2: Mod7) = { N = (x1.N + x2.N) % 7 }
    static member (-) (x1: Mod7, x2: Mod7) = { N = (x1.N - x2.N + 7) % 7 }
```

The `::` operator constructs a `list<'T>` cons node in expression position (and matches lists or contiguous views in pattern position) and cannot be redefined.

### Precedence of Symbolic Operators and Pattern/Expression Constructs

Rules of precedence control the order of evaluation for ambiguous expression and pattern
constructs. Higher precedence items are evaluated before lower precedence items.

The following table shows the order of precedence, from highest to lowest, and indicates whether
the operator or expression is associated with the token to its left or right. The `OP` marker represents
the `symbolic-op` tokens that begin with the specified prefix, except those listed elsewhere in the
table. Bitwise operators (`<<<`/`>>>`, `&&&`, `^^^`, `|||`) occupy four dedicated precedence levels above comparisons:

| Operator or expression | Associativity | Comments |
| --- | --- | --- |
| `f<types>` | Left | High-precedence type application; see [§](lexical-filtering.md#lexical-analysis-of-type-applications) |
| `f(x)` | Left | High-precedence application; see [§](lexical-filtering.md#high-precedence-application) |
| `.` `?` | Left |  |
| _prefix-op_ (`-a`, `~~~a`, custom `!OP` / `~~...`) | Left | Applies to prefix uses of these symbols |
| `\| rule` | Right | Pattern matching rules |
| `f x` `lazy x` | Left | |
| `**OP` | Right | |
| `*OP` `/OP` `%OP` | Left |  |
| `-OP` `+OP` | Left | Applies to infix uses of these symbols |
| `<<<` `>>>` | Left | Bitwise shifts (above comparison) |
| `&&&` | Left | Bitwise AND (above comparison) |
| `^^^` | Left | Bitwise XOR (above comparison) |
| `\|\|\|` | Left | Bitwise OR (above comparison) |
| `::` | Right | |
| `^OP` `@OP` | Right | |
| `!=OP` `<OP` `>OP` `=OP` `\|OP` `&OP` `$` | Left | Comparisons, pipes (`\|>`, `<\|`, `\|\|>`, `<\|\|`), and custom operators |
| `&` `&&` | Left |  |
| `or` `\|\|` | Left |  |
| `,` | Not associative |  |
| `:=` | Right |  |
| `->` | Right |  |
| `if` | Not associative |  |
| `function`, `fun`, `match` | Not associative |  |
| `let` | Not associative |  |
| `;` | Right |  |
| `\|` | Left |  |
| `when` | Right |  |
| `as` | Right |  |

If ambiguous grammar rules (such as the rules from §6) involve tokens in the table, a construct that
appears earlier in the table has higher precedence than a construct that appears later in the table.

The associativity indicates whether the operator or construct applies to the item to the left or the
right of the operator.

For example, consider the following token stream:

```fsharp
a + b * c
```

In this expression, the `expr infix-op expr` rule for `b * c` takes precedence over the
`expr infix-op expr` rule for `a + b`, because the `*` operator has higher precedence than the `+` operator. Thus, this
expression can be pictured as follows:

```fsharp
   a + b * c
// _________
//     _____
 
```

rather than

```fsharp
   a + b * c
// _________
// _____
 
```

Likewise, given the tokens

```fsharp
a * b * c
```

the left associativity of `*` means we can picture the resolution of the ambiguity as:

```fsharp
   a * b * c
// _____
 
```

In the preceding table, leading `.` characters are ignored when determining precedence for infix
operators. For example, `.*` has the same precedence as `*.` This rule ensures that operators such as
`.*`, which is frequently used for pointwise-operation on matrices, have the expected precedence.

The table entries marked as “High-precedence application” and “High-precedence type application”
are the result of the augmentation of the lexical token stream, as described in [§](lexical-filtering.md#inserted-tokens) and [§](lexical-filtering.md#lexical-analysis-of-type-applications).
