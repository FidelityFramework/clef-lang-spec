---
title: "Basic Grammar Elements"
weight: 40
category: Language
status: normative
---

## Operator Names

An `ident-or-op` denotes an identifier or a parenthesized operator name.

```fsgrammar
ident-or-op :=
    | ident
    | ( op-name )
    | (*)
op-name :=
    | symbolic-op
    | ':='
    | range-op-name
    | active-pattern-op-name
range-op-name :=
    | ..
    | .. ..
active-pattern-op-name :=
    | | ident | ... | ident |
    | | ident | ... | ident | _ |
```

An operator definition shall enclose the operator name in parentheses.

```fsgrammar
let (+++) x y = (x, y)
```

In this definition, `(+++)` acts as an identifier whose text is `+++`.
An [active pattern definition](namespaces-and-modules.md#active-pattern-definitions-in-modules)
encloses the sequence of case names in parentheses.

```fsgrammar
let (|A|B|C|) x = if x < 0 then A elif x = 0 then B else C
```

An `ident-or-op` may occur in an expression.

```fsgrammar
List.map ((+) 1) (List.of [ 1; 2; 3 ])
```

A program shall not redefine a built-in language operator in a `let` binding (`CLEF4034`).
The built-in operators include `+`, `-`, `*`, `/`, `|>`, `<|`, `||>`, `<||`, `>>`, `<<`,
`::`, `=`, `<<<`, `>>>`, `&&&`, `^^^`, `|||`, `~~~`, `!` and `:=`.
A program may define other symbolic operators subject to the rules for
[prefix and infix operators](#categorization-of-symbolic-operators).

```clef
let ( *+* ) x y = (x + y)
let (>=>) f g x = Result.bind g (f x)
```

The following table gives the compiled names associated with symbolic
operators and symbolic keywords.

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
-=    op_SubtractionAssignment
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
formats for the different constants are defined in [§](lexical-analysis.md)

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

The grammar element `attributes~opt` denotes zero or more bracketed
attribute lists. An attribute name shall be one of the 14 user attributes
or three `Clef.Core` markers specified in [Special Attributes and Types](special-attributes-and-types.md).
The implementation shall reject a name listed under
[Removed Attribute Diagnostics](special-attributes-and-types.md#removed-attribute-diagnostics),
including `[<Measure>]`, with `CLEF6003 [RemovedAttribute]` (`CCS0040`).
Measure declarations and parameters use `measure Name` and `<measure 'U>`.

```fsgrammar
attributes :=
    attribute-list ... attribute-list

attribute-list :=
    '[<' attribute ( ';' attribute )* '>]'

attribute :=
    long-ident ( '(' attribute-args ')' )~opt   -- recognized attribute names only

param-type :=
    inline-function-type
    type                          -- without a leading inline modifier
```

The following grammar elements specify properties of declarations.

| Element | Form | Defined In |
| --- | --- | --- |
| Type traits | `type T : struct(layout = Explicit), noEquality =` | [Type Definitions](type-definitions.md#type-traits) |
| Module traits | `module M : Sig<int>, ceBuilder, gradeZero =` | [Namespaces and Modules](namespaces-and-modules.md#module-traits) |
| Field modifiers | `mutable volatile F : int with offset(0)` | [Type Definitions](type-definitions.md#field-modifiers) |
| Binding modifiers | `let literal N = 64`, `let gradeZero f x = ...`, `val gradeZero ...` | [Namespaces and Modules](namespaces-and-modules.md) |
| Inline parameter types | `(f: inline 'A -> 'B -> 'C)` | [Inline Callback Parameters](special-attributes-and-types.md#inline-callback-parameters) |
| Access and passing types | `inref<'T>`, `outref<'T>`, `byref<'T>`, `ReadOnlyView<'T>`, `WriteOnlyView<'T>`, `ReadOnlyJsRef<'T>` | [Access Kinds](access-kinds.md#access-and-passing-types) |
| Documentation tags | `/// @deprecated: ...`, `/// @group: ...`, `/// @unlisted` | [Source Documentation](source-documentation.md) |

The `inline-function-type` alternative is confined to function and member parameter
annotations, including annotations on individual parameters grouped in a tuple.
[Inline Callback Parameters](special-attributes-and-types.md#inline-callback-parameters)
defines the production and the binding of `inline`.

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
    !           (ref cell dereference)
    !OP         (multi-character prefix operator, except !=)
infix-op :=
    infix-or-prefix-op
    -OP +OP |OP <OP >OP =OP &OP ^OP *OP /OP %OP @OP !=OP
                (or any of these preceded by one or more '.' or '?')
    <- :=
    ::
    $
    or
    ?
```

The operators `+`, `-`, `+.`, `-.`, `%`, `%%`, `&`, `&&`, `?+` and `?-` can be used as
both prefix and infix operators. The implementation shall reserve the single `!`
for ref cell dereference. A user-defined prefix operator may start with `!` followed
by one or more operator characters, except for `!=`, or consist of two or more
`~` characters, except for the built-in `~~~`. For example, `!!` and `!?` are
user-definable. Prefix operators bind more tightly than binary operators.

An implementation of a built-in operator on a user-defined record or union type
shall be a `static member` of that type. A program shall define `static member (=)`
only on a type with the `customEquality` trait.

```clef
type Mod7 : struct = { N: int }
with
    static member (~-) (x: Mod7) = { N = (7 - (x.N % 7)) % 7 }
    static member (+) (x1: Mod7, x2: Mod7) = { N = (x1.N + x2.N) % 7 }
    static member (-) (x1: Mod7, x2: Mod7) = { N = (x1.N - x2.N + 7) % 7 }
```

The `::` operator constructs a `list<'T>` cons node in expression position (and matches lists or contiguous views in pattern position) and cannot be redefined.

### Precedence of Symbolic Operators and Pattern/Expression Constructs

Precedence determines the grouping of operands in an expression or pattern.
An operator of higher precedence binds more tightly to an intervening operand.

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
| `<-` `:=` | Right | Assignment to mutable storage or a ref cell |
| `->` | Right |  |
| `if` | Not associative |  |
| `function`, `fun`, `match` | Not associative |  |
| `let` | Not associative |  |
| `;` | Right |  |
| `\|` | Left |  |
| `when` | Right |  |
| `as` | Right |  |

The implementation shall give `:=` and `<-` the same precedence. Both bind
less tightly than `,` and `||`, and more tightly than `;`. The implementation
shall ignore leading `.` characters when determining infix operator precedence.

**EXAMPLE 1**  For `r: ref<int * int>`, `r := 1, 2` groups as `r := (1, 2)`.
For `r: ref<int>`, the same expression has a type mismatch. The expression
`(r := 1), 2` assigns `1` and yields the pair `((), 2)`.

**EXAMPLE 2**  `a + b * c` groups as `a + (b * c)`. Left associativity groups
`a * b * c` as `(a * b) * c`. The operators `.*` and `*.` have equal precedence.

The table entries marked as “High-precedence application” and “High-precedence type application”
are the result of the augmentation of the lexical token stream, as described in [§](lexical-filtering.md#inserted-tokens) and [§](lexical-filtering.md#lexical-analysis-of-type-applications).
