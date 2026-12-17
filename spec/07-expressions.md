---
title: "Clause 7: Expressions"
weight: 70
category: Semantics
status: normative
description: "What an expression is, when it is evaluated, and what each form of expression means."
aliases:
  - /spec/draft/expressions/
  - /spec/draft/patterns/
  - /spec/draft/scope/
  - /spec/draft/clef-expr/
  - /spec/draft/access-kinds/
  - /spec/draft/error-handling/
  - /spec/draft/option-operations-representation/
  - /spec/draft/list-operations-representation/
  - /spec/draft/seq-representation/
  - /spec/draft/seq-operations-representation/
  - /spec/draft/map-representation/
  - /spec/draft/set-representation/
  - /spec/draft/discriminated-union-representation/
  - /spec/draft/lazy-representation/
  - /spec/draft/incremental-computation/
  - /spec/draft/observable-computation/
  - /spec/draft/reactive-signals/
  - /spec/draft/computation-expressions/
  - /spec/draft/intrinsics-cryptography-bits/
---

<a id="ch.expressions"></a>
# Clause 7: Expressions

> Live specification rendered from `spine/` (841 entries, latest Set 0238) · [Compiler Contract Matrix](https://forge.spkez.dev/FidelityFramework/clef-lang-spec/src/branch/main/matrix/07-expressions.md) · [Diagnostics Catalog](diagnostics-catalog.md)

What an expression is, when it is evaluated, and what each form of expression means.

**Contents**

- [7.1 Expressions, values and demand](#sec.expressions.evaluation) — What an expression is, what it gives, and when it is evaluated.
- [7.2 Expressions that choose](#sec.expressions.choosing) — The match expression, its arms, patterns and pattern guards, and the conditional expression.
- [7.3 Effects](#sec.expressions.effects) — What an expression does other than give a value, and the expression that puts effects in order.
- [7.4 Whether an expression gives a value](#sec.expressions.totality) — Total expressions and partial operations.
- [7.5 What an arm makes known](#sec.expressions.premises) — The premises recorded inside an arm.
- [7.6 The check expression](#sec.expressions.check) — A conditional expression whose condition is also an obligation.
- [7.7 Definition expressions](#sec.expressions.definitions) — The expression that gives a name to another expression.
- [7.8 Functions and application](#sec.expressions.functions) — The expression that makes a function, and the expression that applies one.
- [7.9 Defining a function, and recursive functions](#sec.expressions.function-definitions) — The usual way of writing a function, what it is for a function to be recursive, and where `rec` and `and` are written.
- [7.10 Mutable storage and assignment](#sec.expressions.mutable-storage) — Storage whose value can be replaced, and the expression that replaces it.
- [7.11 Loops](#sec.expressions.loops) — Expressions that evaluate a body repeatedly, and what `invariant` and `decreases` ask of them.
- [7.12 Kinds of pattern](#sec.expressions.patterns) — What matches each kind of pattern, what names it gives, and how much it needs evaluated.
- [7.13 Exhaustive matches](#sec.expressions.exhaustive) — What is asked of a match expression that may select no arm.
- [7.14 Operators and arithmetic](#sec.expressions.operators) — What an expression written with an operator is, and the arithmetic operations and comparisons on numbers.
- [7.15 Tuples](#sec.expressions.tuples) — The expression that makes a tuple, and what making a value evaluates.
- [7.16 Scope](#sec.expressions.scope) — Where a name can be used, and what it stands for there.
- [7.17 Equality and ordering](#sec.expressions.comparison) — Which values can be compared, and what comparing them gives.
- [7.18 Conversion between the numeric kinds](#sec.expressions.conversions) — The functions that take a number of one numeric kind and give a number of the other.
- [7.19 Bitwise operations](#sec.expressions.bitwise) — The bits of a whole number, and the operations that work on them.
- [7.20 Records](#sec.expressions.records) — The fields of a record, and the expressions and the pattern written with them.
- [7.21 Unions](#sec.expressions.unions) — The cases of a union, and the expression and the pattern written with them.
- [7.22 Enumerations](#sec.expressions.enumerations) — The constants of an enumeration, how a program names one, and how two are compared.
- [7.23 Option and result](#sec.expressions.option-and-result) — The two union definitions that are in scope in every program.
- [7.24 Lists](#sec.expressions.lists) — The union definition for a list, and the two forms written with `::`.
- [7.25 Arrays and views](#sec.expressions.arrays) — The array, the view of part of one, and the patterns that match them.
- [7.26 Strings](#sec.expressions.strings) — What makes a string from other strings.
- [7.27 Boolean operations](#sec.expressions.boolean) — The operations on the two values of the Boolean type.
- [7.28 Sequences](#sec.expressions.sequences) — Values whose elements are computed as they are asked for, and the expression that makes one.
- [7.29 Maps and sets](#sec.expressions.map-and-set) — Persistent immutable arena-backed AVL `Map<'K, 'V>` and `Set<'T>` collections.
- [7.30 Lazy values](#sec.expressions.lazy) — An expression kept unevaluated until a program asks for its value, and then evaluated once.
- [7.31 Computation expressions](#sec.expressions.computation-expressions) — User-defined `builder { ... }` blocks with type-directed dispatch, `let!`/`and!`, and erased contracts.

<a id="sec.expressions.evaluation"></a>
## 7.1 Expressions, values and demand

What an expression is, what it gives, and when it is evaluated.

### 7.1.1 Syntax

<a id="gram.const-expr"></a><a id="gram.interp-string-expr"></a><a id="gram.field-init"></a><a id="gram.record-expr"></a><a id="gram.array-expr"></a><a id="gram.ce-expr"></a><a id="gram.slice-arg"></a><a id="gram.atomic-expr"></a><a id="gram.postfix-expr"></a><a id="gram.app-expr"></a><a id="gram.infix-expr"></a><a id="gram.tuple-expr"></a><a id="gram.assign-expr"></a><a id="gram.pattern-guard"></a><a id="gram.match-rule"></a><a id="gram.let-binding"></a><a id="gram.loop-preamble"></a><a id="gram.expr"></a><a id="gram.ref-assign-expr"></a><a id="gram.full-expr"></a>
```ebnf
const-expr := int-literal | float-literal | char | string | verbatim-string | triple-quoted-string | octetchar | octetarray | verbatim-octetarray | 'true' | 'false' | '(' ')'
interp-string-expr := interp-string-full | interp-string-start expr ( interp-string-mid expr )* interp-string-end
field-init := long-ident '=' expr
record-expr := '{' field-init ( ';' field-init )* ';'? '}' | '{' expr 'with' field-init ( ';' field-init )* ';'? '}' | '{' expr '}' | '{|' field-init ( ';' field-init )* ';'? '|}' | '{|' expr 'with' field-init ( ';' field-init )* ';'? '|}'
array-expr := '[' ']' | '[' expr ( ';' expr )* ';'? ']'
ce-expr := long-ident '{' expr '}'
slice-arg := expr | expr? '..' expr?
atomic-expr := const-expr | interp-string-expr | long-ident type-args? | record-expr | array-expr | ce-expr | 'struct' '(' expr ( ',' expr )+ ')' | '<@' expr '@>' | '(' expr ')' | '(' expr ':' type ')' | '&' atomic-expr
postfix-expr := atomic-expr ( '.' ident type-args? | '.' '[' slice-arg ']' )*
app-expr := postfix-expr+ | ( '-' | '+' | 'eager' | 'lazy' | symbolic-op ) app-expr
infix-expr := app-expr ( ( symbolic-op | '=' | '|' | '&' ) app-expr )*
tuple-expr := infix-expr ( ',' infix-expr )*
assign-expr := tuple-expr ( ( '<-' | ':=' ) expr )?
pattern-guard := 'when' expr
match-rule := pat pattern-guard? '->' expr
let-binding := 'mutable'? pat ( ':' type )? '=' expr | ident typar-defns? atomic-pat+ ( ':' type )? '=' expr
loop-preamble := ( 'invariant' expr | 'decreases' expr )+
expr := assign-expr | expr ';' expr | 'if' expr 'then' expr ( 'elif' expr 'then' expr )* ( 'else' expr )? | 'check' expr 'then' expr 'else' expr | 'match' expr 'with' '|'? match-rule ( '|' match-rule )* | 'match!' expr 'with' '|'? match-rule ( '|' match-rule )* | 'function' '|'? match-rule ( '|' match-rule )* | 'fun' atomic-pat+ '->' expr | 'let' 'rec'? let-binding ( 'and' let-binding )* 'in' expr | 'use' pat '=' expr 'in' expr | 'while' expr 'do' loop-preamble? expr | 'while!' expr 'do' loop-preamble? expr | 'for' pat 'in' expr ( '..' expr ( '..' expr )? )? 'do' loop-preamble? expr | 'let!' pat '=' expr ( 'and!' pat '=' expr )* 'in' expr | 'use!' pat '=' expr 'in' expr | 'do!' expr | 'return' expr | 'return!' expr | 'yield' expr | 'yield!' expr
ref-assign-expr := tuple-expr ':=' expr
full-expr := expr | ref-assign-expr | type-match-expr
```

<a id="term.expression"></a>
### 7.1.2 expression

**[7.1.2/1]** A part of a program that stands for a [value](#term.value). It has exactly one [static type](06-types.md#term.type.static).

<a id="rule.expression.parenthesized-grouping"></a>
**[7.1.2/2]** The implementation SHALL group sub-[expressions](#term.expression) strictly with parentheses `( expr )` and offside indentation, with no `begin expr end` block expression form. *(Set 0196)*

<a id="term.expression.match"></a>
### 7.1.3 match expression

**[7.1.3/1]** An [expression](#term.expression) that chooses one of several expressions by the [value](#term.value) of another: `match e with | p -> a | q -> b`. `e` is the matched expression. Each alternative is an [arm](#term.arm). *(kind of [expression](#term.expression))*

<a id="term.expression.type-match"></a>
### 7.1.4 type match

**[7.1.4/1]** An [expression](#term.expression) `match 'T with | T1 -> e1 | ... | Tn -> en` that dispatches at [compile time](01-program-structure.md#term.phase.compile-time) on one or more [generic parameters](06-types.md#term.generic-parameter) carrying [closed-set constraints](06-types.md#term.constraint.closed-set). *(kind of [expression](#term.expression))*

<a id="term.expression.borrow"></a>
### 7.1.5 borrow expression

**[7.1.5/1]** An [expression](#term.expression) `&e` that forms a `byref<'T>`, `inref<'T>`, or `outref<'T>` reference to the storage of `e` without copying it. *(kind of [expression](#term.expression))*

<a id="term.expression.quotation"></a>
### 7.1.6 quotation

**[7.1.6/1]** A compile-time expression `<@ e @>` carrying syntax of type `Expr<'T>` solely for compile-time predicate or descriptor evaluation, with no value at [run time](01-program-structure.md#term.phase.run-time). *(kind of [expression](#term.expression))*

<a id="term.expression.conditional"></a>
### 7.1.7 conditional expression

**[7.1.7/1]** An [expression](#term.expression) that chooses between two expressions by a Boolean: `if c then a else b`. `c` is its condition. `a` and `b` are its branches. It is a [match expression](#term.expression.match) with two [arms](#term.arm), and a branch is the body of an arm. *(kind of [expression](#term.expression))*

<a id="term.expression.sequential"></a>
### 7.1.8 sequential expression

**[7.1.8/1]** An [expression](#term.expression) made of two, written `a; b` or as two lines of one block. `a` is evaluated for its [effects](#term.effect), and the [value](#term.value) of the whole is the value of `b`. *(kind of [expression](#term.expression))*

<a id="term.expression.check"></a>
### 7.1.9 check expression

**[7.1.9/1]** An [expression](#term.expression) that chooses between two expressions by a Boolean that is also an [obligation](03-operation-placement.md#term.obligation): `check p then a else b`. `p` is its [check predicate](04-erasable-contracts.md#term.context.contract.check-predicate). *(kind of [expression](#term.expression))*

<a id="term.expression.definition"></a>
### 7.1.10 definition expression

**[7.1.10/1]** An [expression](#term.expression) that gives names to another expression for use in a body: `let p = e in body`. `p` is a [pattern](#term.pattern), most often a single name. `e` is the defining expression. Within `body`, each name that `p` binds stands for the part of the [value](#term.value) of `e` that `p` gives it. *(kind of [expression](#term.expression))*

<a id="term.expression.definition.inline"></a>
### 7.1.11 inline definition

**[7.1.11/1]** A [definition expression](#term.expression.definition) written with `inline`: `let inline f p1 ... pn = e`. *(kind of [definition expression](#term.expression.definition))*

<a id="term.expression.definition.use"></a>
### 7.1.12 use binding

**[7.1.12/1]** A [definition expression](#term.expression.definition) `use x = e1 in e2` that binds `x` to a resource and runs its cleanup deterministically when `e2` finishes. *(kind of [definition expression](#term.expression.definition))*

<a id="term.expression.function"></a>
### 7.1.13 function expression

**[7.1.13/1]** An [expression](#term.expression) whose [value](#term.value) is a function: `fun p1 ... pn -> body`. Each `p` is a [pattern](#term.pattern), most often a single name, and is a parameter. Within `body`, each name that a parameter binds stands for a part of the argument the function is applied to. *(kind of [expression](#term.expression))*

<a id="term.expression.application"></a>
### 7.1.14 application

**[7.1.14/1]** An [expression](#term.expression) that applies a function to an argument: `f a`. `f a b` is `(f a) b`. *(kind of [expression](#term.expression))*

<a id="term.expression.application.pipe"></a>
### 7.1.15 pipe

**[7.1.15/1]** An [application](#term.expression.application) written with an operator between the function and its argument. There are four pipe operators: `|>`, `||>`, `<|` and `<||`. *(kind of [application](#term.expression.application))*

<a id="term.expression.application.pipe.forward"></a>
### 7.1.16 forward pipe

**[7.1.16/1]** A [pipe](#term.expression.application.pipe) written with its argument first: `x |> f`, and `p ||> f` for a pair of arguments. *(kind of [pipe](#term.expression.application.pipe))*

<a id="term.expression.application.pipe.backward"></a>
### 7.1.17 backward pipe

**[7.1.17/1]** A [pipe](#term.expression.application.pipe) written with its function first: `f <| x`, and `f <|| p` for a pair of arguments. *(kind of [pipe](#term.expression.application.pipe))*

<a id="term.expression.application.composition"></a>
### 7.1.18 composition

**[7.1.18/1]** An [application](#term.expression.application) of `>>` or of `<<` to two functions. Its [value](#term.value) is the function that applies one of the two and then the other to the result. `f >> g` is a forward composition, and `f << g` a backward one. *(kind of [application](#term.expression.application))*

<a id="term.expression.assignment"></a>
### 7.1.19 assignment

**[7.1.19/1]** An [expression](#term.expression) that replaces the [value](#term.value) that [mutable storage](#term.mutable-storage) holds: `x <- e`. It has an [effect](#term.effect). *(kind of [expression](#term.expression))*

<a id="term.expression.loop"></a>
### 7.1.20 loop

**[7.1.20/1]** An [expression](#term.expression) that evaluates another expression, its body, repeatedly. Its body may begin with a [loop preamble](01-program-structure.md#term.position.preamble.loop), whose clauses are not evaluated. *(kind of [expression](#term.expression))*

<a id="term.expression.loop.while"></a>
### 7.1.21 while loop

**[7.1.21/1]** A [loop](#term.expression.loop) that evaluates its body for as long as a condition is true: `while c do body`. *(kind of [loop](#term.expression.loop))*

<a id="term.expression.loop.for"></a>
### 7.1.22 for loop

**[7.1.22/1]** A [loop](#term.expression.loop) that evaluates its body once for each of a succession of [values](#term.value), and gives a name to each within the body: `for p in xs do body`. What the name stands for is a value; it is not [mutable storage](#term.mutable-storage). *(kind of [loop](#term.expression.loop))*

<a id="term.expression.loop.while-bang"></a>
### 7.1.23 while! loop

**[7.1.23/1]** A [loop](#term.expression.loop) `while! c do body` written inside a computation expression, where the condition `c` is bound through the computation expression on each iteration to obtain a Boolean [value](#term.value). *(kind of [loop](#term.expression.loop))*

<a id="term.expression.tuple"></a>
### 7.1.24 tuple expression

**[7.1.24/1]** An [expression](#term.expression) that makes a [value](#term.value) of a [tuple type](06-types.md#term.type.static.tuple): `e1, …, en`. Each of `e1` … `en` is an element of the value. *(kind of [expression](#term.expression))*

<a id="term.expression.record"></a>
### 7.1.25 record expression

**[7.1.25/1]** An [expression](#term.expression) that makes a [value](#term.value) of a [record type](06-types.md#term.type.definition.record): `{ f1 = e1; …; fn = en }`. Each `e` is the element of the value for the [field](#term.field) `f`. *(kind of [expression](#term.expression))*

<a id="term.expression.record.copy-and-update"></a>
### 7.1.26 copy-and-update expression

**[7.1.26/1]** A [record expression](#term.expression.record) that takes from another record every [field](#term.field) it does not name: `{ e with f1 = e1; …; fn = en }`. *(kind of [record expression](#term.expression.record))*

<a id="term.expression.record.copy"></a>
### 7.1.27 copy expression

**[7.1.27/1]** A [record expression](#term.expression.record) that makes a new record with every [field](#term.field) of another: `{ e }`. *(kind of [record expression](#term.expression.record))*

<a id="term.expression.field-access"></a>
### 7.1.28 field access

**[7.1.28/1]** An [expression](#term.expression) whose [value](#term.value) is the element that a record has for one [field](#term.field): `e.f`. *(kind of [expression](#term.expression))*

<a id="term.expression.anonymous-record"></a>
### 7.1.29 anonymous record expression

**[7.1.29/1]** An [expression](#term.expression) that makes a [value](#term.value) of an [anonymous record type](06-types.md#term.type.static.anonymous-record): `{| f1 = e1; …; fn = en |}`. Each `e` is the element of the value for the [field](#term.field) `f`. *(kind of [expression](#term.expression))*

<a id="term.expression.anonymous-record.copy-and-update"></a>
### 7.1.30 anonymous copy-and-update expression

**[7.1.30/1]** An [anonymous record expression](#term.expression.anonymous-record) that takes from another record every [field](#term.field) it does not name: `{| e with f1 = e1; …; fn = en |}`. *(kind of [anonymous record expression](#term.expression.anonymous-record))*

<a id="term.expression.union-case"></a>
### 7.1.31 union case expression

**[7.1.31/1]** An [expression](#term.expression) that makes a [value](#term.value) of one [case](06-types.md#term.type.definition.union.case): the name alone, `Point`, for a case with no field, and `C (e1, …, en)` otherwise. Each `e` is the element of the value for the [field](#term.field) in the same place. *(kind of [expression](#term.expression))*

<a id="term.expression.union-case.cons"></a>
### 7.1.32 cons expression

**[7.1.32/1]** A [union case expression](#term.expression.union-case) of the second case of `List`, written with the case between its two fields: `e1 :: e2`. *(kind of [union case expression](#term.expression.union-case))*

<a id="term.expression.array"></a>
### 7.1.33 array expression

**[7.1.33/1]** An [expression](#term.expression) that makes an [array](#term.array) from its elements: `[ e1; e2; e3 ]`. With no element it is `[]`. *(kind of [expression](#term.expression))*

<a id="term.expression.array.mutable"></a>
### 7.1.34 mutable array expression

**[7.1.34/1]** An [array expression](#term.expression.array) written after `mutable`: `mutable [ e1; e2 ]`. It makes a [mutable array](#term.array.mutable), and has an [effect](#term.effect): it stores the first values. *(kind of [array expression](#term.expression.array))*

<a id="term.expression.array.comprehension"></a>
### 7.1.35 array comprehension

**[7.1.35/1]** An [array expression](#term.expression.array) whose elements are given by a loop: `[ for p in s -> e ]`, where `s` is a [range](#term.range) or an [enumerable](#term.enumerable) and `p` is a [pattern](#term.pattern). It is also written `[ body ]`, where `body` gives the elements by yield expressions (set 91). *(kind of [array expression](#term.expression.array))*

<a id="term.expression.index"></a>
### 7.1.36 index expression

**[7.1.36/1]** An [expression](#term.expression) that gives the element of an [array](#term.array) or a [view](#term.view) at a place: `e1.[e2]`. Places are counted from 0. It is [partial](#term.partial): it gives a [value](#term.value) where the place is not negative and is less than the number of elements. *(kind of [expression](#term.expression))*

<a id="term.expression.slice"></a>
### 7.1.37 slice expression

**[7.1.37/1]** An [expression](#term.expression) that gives a [view](#term.view) of a run of the elements of an [array](#term.array) or a view: `e.[lo..hi]`, for the places `lo` to `hi`, both included. It is [partial](#term.partial): it gives a [value](#term.value) where `hi` is less than `lo`, and otherwise where `lo` is not negative and `hi` is less than the number of elements. *(kind of [expression](#term.expression))*

<a id="term.expression.constant"></a>
### 7.1.38 constant expression

**[7.1.38/1]** An [expression](#term.expression) made only of [integer literals](05-lexical-structure.md#term.lexical-element.token.literal.numeric.integer), `true` and `false`, [arithmetic operations](#term.arithmetic), [bitwise operations](#term.bitwise), [comparisons](#term.comparison), [conditional expressions](#term.expression.conditional), [match expressions](#term.expression.match) with no [guard](#term.pattern-guard), parentheses, and the names that the place it is written in allows. It has no [application](#term.expression.application) but that of `not` (set 80), so it has no effect and its computation ends. The implementation computes its [value](#term.value) when it reads the program. *(kind of [expression](#term.expression))*

<a id="term.expression.interpolated-string"></a>
### 7.1.39 interpolated string

**[7.1.39/1]** An [expression](#term.expression) that writes a string with expressions inside it: `$"N = {n}"`. It is made of literal parts and [holes](#term.expression.interpolated-string.hole). A literal part is characters, written as in a [string literal](05-lexical-structure.md#term.lexical-element.token.literal.string). *(kind of [expression](#term.expression))*

<a id="term.expression.interpolated-string.hole"></a>
### 7.1.40 hole

**[7.1.40/1]** An [expression](#term.expression) written between `{` and `}` in an [interpolated string](#term.expression.interpolated-string). Its text takes its place in the string. *(kind of [interpolated string](#term.expression.interpolated-string))*

<a id="term.expression.sequence"></a>
### 7.1.41 sequence expression

**[7.1.41/1]** An [expression](#term.expression) that makes a [sequence](#term.sequence): `seq { body }`. The body is an expression, and the elements are what its [yield expressions](#term.expression.yield) give. *(kind of [expression](#term.expression))*

<a id="term.expression.sequence.range"></a>
### 7.1.42 sequence range expression

**[7.1.42/1]** A [sequence expression](#term.expression.sequence) of the form `seq { a .. b }` or `seq { a .. s .. b }` whose elements are the integers of a [range](#term.range) or [stepped range](#term.range.stepped). *(kind of [sequence expression](#term.expression.sequence))*

<a id="term.expression.yield"></a>
### 7.1.43 yield expression

**[7.1.43/1]** An [expression](#term.expression) in the body of a [sequence expression](#term.expression.sequence) that gives elements to the [sequence](#term.sequence): `yield e` gives one, and `yield! s` gives every element of `s`. *(kind of [expression](#term.expression))*

<a id="term.expression.yield.implicit"></a>
### 7.1.44 implicit yield

**[7.1.44/1]** An [expression](#term.expression) that gives an element without being written with `yield`: one in [element position](#term.element-position) whose type is not the unit type. *(kind of [yield expression](#term.expression.yield))*

<a id="term.expression.lazy"></a>
### 7.1.45 lazy expression

**[7.1.45/1]** An [expression](#term.expression) that makes a [lazy value](#term.lazy-value) from another expression without evaluating it: `lazy e`. *(kind of [expression](#term.expression))*

<a id="term.expression.computation"></a>
### 7.1.46 computation expression

**[7.1.46/1]** An [expression](#term.expression) `builder { body }` elaborated against a builder [module](08-modules.md#term.module) or record value supplying canonical computation-expression operations. *(kind of [expression](#term.expression))*

<a id="term.expression.real-constant"></a>
### 7.1.47 real constant expression

**[7.1.47/1]** An [expression](#term.expression) of the [real kind](06-types.md#term.numeric-kind.real) made only of [float literals](05-lexical-structure.md#term.lexical-element.token.literal.numeric.float), the name `pi`, names of [literal definitions](#term.literal-definition) of the real kind, [additions](#term.arithmetic.addition), [subtractions](#term.arithmetic.subtraction), [multiplications](#term.arithmetic.multiplication), [divisions](#term.arithmetic.division), [negations](#term.arithmetic.negation), [powers](#term.arithmetic.power) whose exponent is a [constant expression](#term.expression.constant) of the [integer kind](06-types.md#term.numeric-kind.integer), and parentheses. *(kind of [expression](#term.expression))*

<a id="term.expression.annotated"></a>
### 7.1.48 annotated expression

**[7.1.48/1]** An [expression](#term.expression) that states its own [static type](06-types.md#term.type.static): `e : T`. *(kind of [expression](#term.expression))*

<a id="term.expression.type-application"></a>
### 7.1.49 type application

**[7.1.49/1]** An [expression](#term.expression) that writes the types of an [instantiation](#term.instantiation): `f<T1, ..., Tn>`. *(kind of [expression](#term.expression))*

<a id="term.value"></a>
### 7.1.50 value

**[7.1.50/1]** What evaluating an [expression](#term.expression) gives.

<a id="term.demand"></a>
### 7.1.51 demand

**[7.1.51/1]** The need for the [value](#term.value) of an [expression](#term.expression). An expression is evaluated when its value is first demanded.

<a id="rule.demand.not-evaluated-for-being-bound"></a>
**[7.1.51/2]** The implementation SHALL NOT evaluate an [expression](#term.expression) because it is bound to a name, passed as an argument or captured by a function. *(Set 0029)*

<a id="rule.demand.evaluated-once"></a>
**[7.1.51/3]** The implementation SHALL evaluate an [expression](#term.expression) that is bound to a name or passed as an argument when its [value](#term.value) is first [demanded](#term.demand), and use that one result for every later demand through the same name or argument. *(Set 0029)*

<a id="rule.demand.eager"></a>
**[7.1.51/4]** The implementation SHALL [demand](#term.demand) the operand of `eager`, once and as far as its outer value, when the `eager` [expression](#term.expression) is reached. *(exception to [`rule.demand.not-evaluated-for-being-bound`](#rule.demand.not-evaluated-for-being-bound), [`rule.definition.pattern-matched-on-demand`](#rule.definition.pattern-matched-on-demand); Set 0029)*

<a id="rule.demand.early-evaluation"></a>
**[7.1.51/5]** The implementation MAY evaluate an [expression](#term.expression) before its [value](#term.value) is [demanded](#term.demand) where it proves that results, termination, effects, sharing, storage identity and lifetime are unchanged. *(exception to [`rule.demand.not-evaluated-for-being-bound`](#rule.demand.not-evaluated-for-being-bound), [`rule.pattern-guard.not-before-pattern`](#rule.pattern-guard.not-before-pattern), [`rule.match.other-arms-not-evaluated`](#rule.match.other-arms-not-evaluated), [`rule.definition.pattern-matched-on-demand`](#rule.definition.pattern-matched-on-demand); Set 0029)*

<a id="rule.demand.not-evaluated-for-being-an-element"></a>
**[7.1.51/6]** The implementation SHALL NOT evaluate an [expression](#term.expression) because it is made an element of a [value](#term.value), as each `e` of a [tuple expression](#term.expression.tuple) is. *(Set 0045)*

<a id="rule.demand.element-evaluated-once"></a>
**[7.1.51/7]** The implementation SHALL evaluate an [expression](#term.expression) that is an element of a [value](#term.value) when the value of that element is first [demanded](#term.demand), and use that one result for every later demand of the element. *(Set 0045)*

<a id="sec.expressions.choosing"></a>
## 7.2 Expressions that choose

The match expression, its arms, patterns and pattern guards, and the conditional expression.

<a id="term.arm"></a>
### 7.2.1 arm

**[7.2.1/1]** One alternative of a [match expression](#term.expression.match): a [pattern](#term.pattern), an optional [pattern guard](#term.pattern-guard), and a body, written `p when g -> body`. The names the pattern binds can be used in the guard and in the body.

<a id="rule.match.first-arm-selected"></a>
**[7.2.1/2]** The implementation SHALL try the [arms](#term.arm) of a [match expression](#term.expression.match) in the order written, and select the first whose [pattern](#term.pattern) matches and whose [pattern guard](#term.pattern-guard), where it has one, is `true`. *(Set 0030)*

<a id="rule.match.other-arms-not-evaluated"></a>
**[7.2.1/3]** The implementation SHALL NOT evaluate the body of an [arm](#term.arm) that is not selected, or the [pattern guard](#term.pattern-guard) of an arm that comes after the selected one. *(Set 0030)*

<a id="term.pattern"></a>
### 7.2.2 pattern

**[7.2.2/1]** A form that a [value](#term.value) either matches or does not. Matching can bind names to parts of the value.

<a id="term.pattern.wildcard"></a>
### 7.2.3 wildcard pattern

**[7.2.3/1]** The [pattern](#term.pattern) `_`. Everything matches it, and it gives no name. *(kind of [pattern](#term.pattern))*

<a id="term.pattern.variable"></a>
### 7.2.4 variable pattern

**[7.2.4/1]** A [pattern](#term.pattern) that is a name: `x`. Everything matches it, and the name stands for what was matched. *(kind of [pattern](#term.pattern))*

<a id="term.pattern.constant"></a>
### 7.2.5 constant pattern

**[7.2.5/1]** A [pattern](#term.pattern) that is a literal, `true`, `false` or `()`, or the name of a literal definition (set 87). A [value](#term.value) equal to the constant matches it. *(kind of [pattern](#term.pattern))*

<a id="term.pattern.tuple"></a>
### 7.2.6 tuple pattern

**[7.2.6/1]** A [pattern](#term.pattern) with a pattern for each element of a tuple: `p1, …, pn`. *(kind of [pattern](#term.pattern))*

<a id="term.pattern.as"></a>
### 7.2.7 as pattern

**[7.2.7/1]** A [pattern](#term.pattern) that also names the whole of what it matches: `p as x`. *(kind of [pattern](#term.pattern))*

<a id="term.pattern.or"></a>
### 7.2.8 or pattern

**[7.2.8/1]** A [pattern](#term.pattern) with two alternatives: `p1 | p2`. *(kind of [pattern](#term.pattern))*

<a id="term.pattern.and"></a>
### 7.2.9 and pattern

**[7.2.9/1]** A [pattern](#term.pattern) that matches the same thing against two patterns: `p1 & p2`. *(kind of [pattern](#term.pattern))*

<a id="term.pattern.annotated"></a>
### 7.2.10 annotated pattern

**[7.2.10/1]** A [pattern](#term.pattern) that states the [static type](06-types.md#term.type.static) of what it matches: `p : T`. *(kind of [pattern](#term.pattern))*

<a id="term.pattern.record"></a>
### 7.2.11 record pattern

**[7.2.11/1]** A [pattern](#term.pattern) with a pattern for some of the [fields](#term.field) of a record: `{ f1 = p1; …; fn = pn }`. *(kind of [pattern](#term.pattern))*

<a id="term.pattern.active"></a>
### 7.2.12 active pattern

**[7.2.12/1]** A [pattern](#term.pattern) that names a case of a function defined with `(|...|)`, applying that function to the value being matched to test whether the pattern matches and produce any payload for an inner pattern. *(kind of [pattern](#term.pattern))*

<a id="term.pattern.union-case"></a>
### 7.2.13 union case pattern

**[7.2.13/1]** A [pattern](#term.pattern) that names a [case](06-types.md#term.type.definition.union.case), with a pattern for each [field](#term.field) of it: `Point`, `C (p1, …, pn)`. *(kind of [pattern](#term.pattern))*

<a id="term.pattern.union-case.by-field-name"></a>
### 7.2.14 case pattern by field name

**[7.2.14/1]** A [union case pattern](#term.pattern.union-case) that gives a pattern for each [field](#term.field) it names, and not for each field by place: `C (f1 = p1; …; fk = pk)`. *(kind of [union case pattern](#term.pattern.union-case))*

<a id="term.pattern.cons"></a>
### 7.2.15 cons pattern

**[7.2.15/1]** A [pattern](#term.pattern) that separates a first element from the rest: `p1 :: p2`. On a list it is the [union case pattern](#term.pattern.union-case) of the case `::`. *(kind of [pattern](#term.pattern))*

<a id="term.pattern.array"></a>
### 7.2.16 array pattern

**[7.2.16/1]** A [pattern](#term.pattern) with one pattern for each element of an [array](#term.array) or a [view](#term.view): `[ p1; p2 ]`. With no pattern it is `[]`. *(kind of [pattern](#term.pattern))*

<a id="term.pattern-guard"></a>
### 7.2.17 pattern guard

**[7.2.17/1]** An [expression](#term.expression) written after `when` in an [arm](#term.arm). The arm is selected only where the pattern guard is `true`.

<a id="rule.pattern-guard.is-boolean"></a>
> **[7.2.17/2]** [`CLEF3049`](diagnostics-catalog.md#CLEF3049) A program SHALL NOT write a [pattern guard](#term.pattern-guard) that does not have the [Boolean type](06-types.md#term.type.static.boolean). *(Set 0030)*

<a id="rule.pattern-guard.not-before-pattern"></a>
**[7.2.17/3]** The implementation SHALL NOT evaluate a [pattern guard](#term.pattern-guard) before the [pattern](#term.pattern) of its [arm](#term.arm) has matched. *(Set 0030)*

### 7.2.18 Rules

<a id="rule.match.arms-same-type"></a>
> **[7.2.18/1]** [`CLEF3049`](diagnostics-catalog.md#CLEF3049) A program SHALL NOT write a [match expression](#term.expression.match) in which the bodies of two [arms](#term.arm) do not have the same [static type](06-types.md#term.type.static). *(Set 0030)*

<a id="rule.match.type-is-arm-type"></a>
**[7.2.18/2]** The implementation SHALL give a [match expression](#term.expression.match) the [static type](06-types.md#term.type.static) of the bodies of its [arms](#term.arm). *(Set 0030)*

<a id="rule.match.demand"></a>
**[7.2.18/3]** Where the [value](#term.value) of a [match expression](#term.expression.match) is [demanded](#term.demand), the implementation SHALL demand the matched expression as far as the [patterns](#term.pattern) tried need and no further, and then demand the body of the selected [arm](#term.arm). *(Set 0030)*

<a id="rule.conditional.is-match"></a>
**[7.2.18/4]** The implementation SHALL treat the [conditional expression](#term.expression.conditional) `if c then a else b` as the [match expression](#term.expression.match) `match c with | true -> a | false -> b`. *(Set 0030)*

<a id="rule.conditional.condition-is-boolean"></a>
> **[7.2.18/5]** [`CLEF3049`](diagnostics-catalog.md#CLEF3049) A program SHALL NOT write a [conditional expression](#term.expression.conditional) whose condition does not have the [Boolean type](06-types.md#term.type.static.boolean). *(Set 0030)*

<a id="rule.conditional.no-else-is-unit"></a>
**[7.2.18/6]** The implementation SHALL treat a [conditional expression](#term.expression.conditional) written with no `else` branch as one whose `else` branch is `()`, the value of the [unit type](06-types.md#term.type.static.unit). *(Set 0030)*

<a id="rule.conditional.elif"></a>
**[7.2.18/7]** The implementation SHALL treat `elif c then a`, with whatever follows it, as an `else` branch that is the [conditional expression](#term.expression.conditional) `if c then a` with what follows. *(Set 0030)*

<a id="rule.shortcut.and"></a>
**[7.2.18/8]** The implementation SHALL treat `a && b` as the [conditional expression](#term.expression.conditional) `if a then b else false`. *(exception to [`rule.operator.is-application`](#rule.operator.is-application); Set 0030)*

<a id="rule.shortcut.or"></a>
**[7.2.18/9]** The implementation SHALL treat `a || b` as the [conditional expression](#term.expression.conditional) `if a then true else b`. *(exception to [`rule.operator.is-application`](#rule.operator.is-application); Set 0030)*

<a id="rule.type-match.compile-time-only"></a>
**[7.2.18/10]** The implementation SHALL NOT leave a [type match](#term.expression.type-match) to be resolved at [run time](01-program-structure.md#term.phase.run-time) or emit a runtime type tag for it: specialization eliminates every type match at [compile time](01-program-structure.md#term.phase.compile-time). *(when [run time](01-program-structure.md#term.phase.run-time); Set 0150)*

<a id="rule.type-match.constrained-scrutinee"></a>
> **[7.2.18/11]** [`CLEF4006`](diagnostics-catalog.md#CLEF4006) A program SHALL NOT write a [type match](#term.expression.type-match) whose scrutinee is not an in-scope [generic parameter](06-types.md#term.generic-parameter) carrying a [closed-set constraint](06-types.md#term.constraint.closed-set). *(Set 0150)*
> *Diagnostic `CLEF4006` (`diag.CCS8512`):* The scrutinee of a type match is not an in-scope generic parameter carrying a closed-set constraint.

<a id="rule.type-match.refinement"></a>
**[7.2.18/12]** Within each [arm](#term.arm) of a [type match](#term.expression.type-match), the implementation SHALL refine the matched [generic parameter](06-types.md#term.generic-parameter) to the arm's matched type or narrowed [closed-set constraint](06-types.md#term.constraint.closed-set) across every in-scope binding whose [static type](06-types.md#term.type.static) mentions that parameter. *(Set 0150)*

<a id="rule.type-match.exhaustive"></a>
> **[7.2.18/13]** [`CLEF4003`](diagnostics-catalog.md#CLEF4003) A program SHALL NOT write a [type match](#term.expression.type-match) whose [arms](#term.arm) leave any member of the scrutinee's [closed-set constraint](06-types.md#term.constraint.closed-set) uncovered. *(Set 0150)*
> *Diagnostic `CLEF4003` (`diag.CCS8507`):* A type match does not cover every member of the scrutinee's closed-set constraint.

<a id="rule.type-match.no-dead-arm"></a>
> **[7.2.18/14]** [`CLEF4004`](diagnostics-catalog.md#CLEF4004) A program SHALL NOT write a [type match](#term.expression.type-match) containing an [arm](#term.arm) whose matched members are all already covered by earlier arms. *(Set 0150)*
> *Diagnostic `CLEF4004` (`diag.CCS8508`):* An arm of a type match is unreachable because every member it could match is already covered by earlier arms.

<a id="rule.type-match.untouchable-outer"></a>
> **[7.2.18/15]** [`CLEF4001`](diagnostics-catalog.md#CLEF4001) A program SHALL NOT unify an unsolved [type variable](06-types.md#term.type.static.variable) introduced outside a [type match](#term.expression.type-match) within an [arm](#term.arm) of that type match. *(Set 0150)*
> *Diagnostic `CLEF4001` (`diag.CCS8505`):* An arm of a type match attempts to unify an unsolved inference variable allocated outside the type match.

<a id="rule.type-match.expected-type"></a>
> **[7.2.18/16]** [`CLEF4002`](diagnostics-catalog.md#CLEF4002) A program SHALL NOT write a [type match](#term.expression.type-match) whose [arm](#term.arm) result types depend on the matched [generic parameter](06-types.md#term.generic-parameter) without an explicit expected or return [static type](06-types.md#term.type.static) annotation. *(Set 0150)*
> *Diagnostic `CLEF4002` (`diag.CCS8506`):* A type match whose arm result types depend on the matched type parameter lacks an explicit expected or return type annotation.

<a id="rule.type-match.overlap-gluing"></a>
> **[7.2.18/17]** [`CLEF4005`](diagnostics-catalog.md#CLEF4005) A program SHALL NOT write two overlapping [arms](#term.arm) in a [type match](#term.expression.type-match) unless either the earlier arm matches a strict subset of the later arm's members or the two arms are proved equivalent on every member in their uncovered incomparable overlap. *(Set 0150)*
> *Diagnostic `CLEF4005` (`diag.CCS8509`):* Two overlapping arms of a type match are misordered or not proved equivalent on their incomparable overlap.

<a id="rule.type-match.no-coeffect-dispatch"></a>
> **[7.2.18/18]** [`CLEF4007`](diagnostics-catalog.md#CLEF4007) A program SHALL NOT branch in a [type match](#term.expression.type-match) on an unobservable coeffect such as compiler-selected numeric width, memory placement, or [access kind](#term.access-kind). *(Set 0166)*
> *Diagnostic `CLEF4007` (`diag.CCS8503`):* A type match attempts to branch on an unobservable coeffect (such as numeric width, placement, or access kind) or uses an impure or runtime-dependent `when` guard.

<a id="rule.type-match.static-guard"></a>
> **[7.2.18/19]** [`CLEF4007`](diagnostics-catalog.md#CLEF4007) A program SHALL NOT write a `when` guard on an [arm](#term.arm) of a [type match](#term.expression.type-match) whose predicate depends on runtime values or is not a [pure](#term.pure) specialization-invariant compile-time predicate. *(Set 0166)*
> *Diagnostic `CLEF4007` (`diag.CCS8503`):* A type match attempts to branch on an unobservable coeffect (such as numeric width, placement, or access kind) or uses an impure or runtime-dependent `when` guard.

<a id="sec.expressions.effects"></a>
## 7.3 Effects

What an expression does other than give a value, and the expression that puts effects in order.

<a id="term.effect"></a>
### 7.3.1 effect

**[7.3.1/1]** What evaluating an [expression](#term.expression) does other than give its [value](#term.value): it stores into mutable storage, or it exchanges something with what is outside the program. A form of expression that has an effect of its own says so in its entry.

<a id="rule.effect.only-by-evaluation"></a>
**[7.3.1/2]** The implementation SHALL NOT perform an [effect](#term.effect) of an [expression](#term.expression) that is not evaluated, or perform it more than once for one evaluation. *(Set 0031)*

<a id="rule.effect.evaluated-where-made-element"></a>
**[7.3.1/3]** Where an [expression](#term.expression) that makes a [value](#term.value) with elements is evaluated and the expression given for an element is not [pure](#term.pure), the implementation SHALL demand that expression when the value is made, and demand such expressions in the order written. *(when [value](#term.value); exception to [`rule.demand.not-evaluated-for-being-an-element`](#rule.demand.not-evaluated-for-being-an-element); Set 0064)*

<a id="term.pure"></a>
### 7.3.2 pure

**[7.3.2/1]** Said of an [expression](#term.expression) where no expression that it contains, and no body of a function that it calls, has an [effect](#term.effect).

### 7.3.3 Rules

<a id="rule.sequential.demand"></a>
**[7.3.3/1]** Where the [value](#term.value) of the [sequential expression](#term.expression.sequential) `a; b` is [demanded](#term.demand), the implementation SHALL demand `a`, drop its value, and then demand `b`. *(Set 0031)*

<a id="rule.sequential.type-is-second"></a>
**[7.3.3/2]** The implementation SHALL give the [sequential expression](#term.expression.sequential) `a; b` the [static type](06-types.md#term.type.static) of `b`. *(Set 0031)*

<a id="rule.sequential.first-is-unit"></a>
> **[7.3.3/3]** [`CLEF4018`](diagnostics-catalog.md#CLEF4018) A program SHALL NOT write a [sequential expression](#term.expression.sequential) `a; b` in which `a` does not have the [unit type](06-types.md#term.type.static.unit). *(Set 0031)*
> *Diagnostic `CLEF4018` (`diag.sequential.value-dropped`):* The first part of a sequential expression, or the body of a loop, has a type other than the unit type, so its value would be dropped.

<a id="rule.effect.evaluated-where-bound"></a>
**[7.3.3/4]** Where the [value](#term.value) of the [definition expression](#term.expression.definition) `let p = e in body` is [demanded](#term.demand) and `e` is not [pure](#term.pure), the implementation SHALL demand `e`, and then demand `body`. *(when [effect](#term.effect); exception to [`rule.demand.not-evaluated-for-being-bound`](#rule.demand.not-evaluated-for-being-bound); Set 0064)*

<a id="rule.effect.evaluated-where-passed"></a>
**[7.3.3/5]** Where the [value](#term.value) of an [application](#term.expression.application) is [demanded](#term.demand) and an argument is not [pure](#term.pure), the implementation SHALL demand that argument before it evaluates the body of the function, and demand such arguments in the order written. *(when [effect](#term.effect); exception to [`rule.demand.not-evaluated-for-being-bound`](#rule.demand.not-evaluated-for-being-bound); Set 0064)*

<a id="rule.ignore.supplied"></a>
**[7.3.3/6]** The implementation SHALL supply the function `ignore`, which takes an argument of any [static type](06-types.md#term.type.static) and gives `()`, the value of the [unit type](06-types.md#term.type.static.unit), as the definition `let ignore _ = ()` does. *(Set 0103)*

<a id="sec.expressions.totality"></a>
## 7.4 Whether an expression gives a value

Total expressions and partial operations.

<a id="term.total"></a>
### 7.4.1 total

**[7.4.1/1]** Said of an [expression](#term.expression) at a place in a program: every time it is evaluated there, its evaluation ends and gives a [value](#term.value).

<a id="term.partial"></a>
### 7.4.2 partial

**[7.4.2/1]** Said of an operation that gives no [value](#term.value) for some operands. An operation that is partial says so in its entry, and says which operands it gives a value for.

<a id="rule.partial.obligation"></a>
**[7.4.2/2]** For each use of a [partial](#term.partial) operation, the implementation SHALL take the [obligation](03-operation-placement.md#term.obligation) that its operands are ones it gives a value for. *(Set 0032)*

<a id="sec.expressions.premises"></a>
## 7.5 What an arm makes known

The premises recorded inside an arm.

### 7.5.1 Rules

<a id="rule.premise.arm.pattern-matched"></a>
**[7.5.1/1]** In the [pattern guard](#term.pattern-guard) and in the body of an [arm](#term.arm), the implementation SHALL record as a [premise](03-operation-placement.md#term.premise) that the [value](#term.value) of the matched expression matches the [pattern](#term.pattern) of the arm. *(Set 0033)*

<a id="rule.premise.arm.guard-true"></a>
**[7.5.1/2]** In the body of an [arm](#term.arm) that has a [pattern guard](#term.pattern-guard), the implementation SHALL record as a [premise](03-operation-placement.md#term.premise) that the [value](#term.value) of the pattern guard is `true`. *(Set 0033)*

<a id="rule.premise.arm.earlier-not-selected"></a>
**[7.5.1/3]** In the [pattern guard](#term.pattern-guard) and in the body of an [arm](#term.arm), the implementation SHALL record as a [premise](03-operation-placement.md#term.premise), for each earlier arm of the same [match expression](#term.expression.match), that the [value](#term.value) of the matched expression did not match the [pattern](#term.pattern) of that arm or that the value of its pattern guard was `false`. *(Set 0033)*

<a id="sec.expressions.check"></a>
## 7.6 The check expression

A conditional expression whose condition is also an obligation.

### 7.6.1 Rules

<a id="rule.check.is-conditional"></a>
**[7.6.1/1]** The implementation SHALL treat the [check expression](#term.expression.check) `check p then a else b` as the [conditional expression](#term.expression.conditional) `if p then a else b`. *(Set 0034)*

<a id="rule.check.obligation"></a>
**[7.6.1/2]** For each [check expression](#term.expression.check), the implementation SHALL take the [obligation](03-operation-placement.md#term.obligation) that the [value](#term.value) of its [check predicate](04-erasable-contracts.md#term.context.contract.check-predicate) is `true`. *(Set 0034)*

<a id="rule.check.backstopped"></a>
**[7.6.1/3]** The implementation SHALL enforce the [obligation](03-operation-placement.md#term.obligation) of a [check expression](#term.expression.check) as [backstopped](03-operation-placement.md#term.enforcement.hybrid.backstopped), with the evaluation of its [check predicate](04-erasable-contracts.md#term.context.contract.check-predicate) as the [guard](03-operation-placement.md#term.guard). *(Set 0034)*

<a id="rule.check.elided-gives-then-branch"></a>
**[7.6.1/4]** Where the [guard](03-operation-placement.md#term.guard) of a [check expression](#term.expression.check) is [elided](03-operation-placement.md#term.guard.elided), the implementation SHALL give the check expression the [value](#term.value) of its `then` branch without evaluating its [check predicate](04-erasable-contracts.md#term.context.contract.check-predicate). *(when [elided](03-operation-placement.md#term.guard.elided); Set 0034)*

<a id="rule.check.not-in-contract"></a>
> **[7.6.1/5]** [`CLEF5002`](diagnostics-catalog.md#CLEF5002) A program SHALL NOT write a [check expression](#term.expression.check) in a [contract context](04-erasable-contracts.md#term.context.contract). *(when [contract context](04-erasable-contracts.md#term.context.contract); Set 0034)*

<a id="sec.expressions.definitions"></a>
## 7.7 Definition expressions

The expression that gives a name to another expression.

<a id="term.literal-definition"></a>
### 7.7.1 literal definition

**[7.7.1/1]** A definition written with `literal` after `let`: `let literal N = e`. The [value](#term.value) of `N` is known when the program is read, and `N` may be written where only a constant can be.

<a id="rule.literal-definition.constant"></a>
> **[7.7.1/2]** [`CLEF4015`](diagnostics-catalog.md#CLEF4015) A program SHALL NOT write a [literal definition](#term.literal-definition) whose defining expression is anything other than a literal that is not an [octet literal](05-lexical-structure.md#term.lexical-element.token.literal.octet), an [enumeration constant](06-types.md#term.type.definition.enumeration.constant), the name of another literal definition, or a [constant expression](#term.expression.constant) that names only literal definitions and has a [value](#term.value). *(Set 0087)*
> *Diagnostic `CLEF4015` (`diag.literal-definition.not-constant`):* The defining expression of a literal definition is not a literal, an enumeration constant, the name of a literal definition or a constant expression over such names, or it has no value.

<a id="rule.literal-definition.computed-when-read"></a>
**[7.7.1/3]** The implementation SHALL determine the [value](#term.value) of every [literal definition](#term.literal-definition) when it reads the program, without running it. *(Set 0087)*

<a id="rule.literal-definition.word-not-reserved"></a>
**[7.7.1/4]** The implementation SHALL NOT read the word `literal` as anything but a name, other than between `let` and the name of a [literal definition](#term.literal-definition). *(Set 0087)*

<a id="rule.real-constant.literal-definition"></a>
> **[7.7.1/5]** A program MAY write a [literal definition](#term.literal-definition) whose defining expression is a [real constant expression](#term.expression.real-constant) that has a [value](#term.value). *(exception to [`rule.literal-definition.constant`](#rule.literal-definition.constant); Set 0107)*

### 7.7.2 Rules

<a id="rule.definition.type-is-body-type"></a>
**[7.7.2/1]** The implementation SHALL give the [definition expression](#term.expression.definition) `let p = e in body` the [static type](06-types.md#term.type.static) of `body`. *(Set 0035)*

<a id="rule.definition.demand"></a>
**[7.7.2/2]** Where the [value](#term.value) of the [definition expression](#term.expression.definition) `let p = e in body` is [demanded](#term.demand), the implementation SHALL demand `body`. *(Set 0035)*

<a id="rule.definition.pattern-matched-on-demand"></a>
**[7.7.2/3]** The implementation SHALL NOT match the [pattern](#term.pattern) of a [definition expression](#term.expression.definition) against its defining expression before the [value](#term.value) of a name that the pattern binds is [demanded](#term.demand). *(Set 0035)*

<a id="rule.premise.definition"></a>
**[7.7.2/4]** In the body of a [definition expression](#term.expression.definition), the implementation SHALL record as a [premise](03-operation-placement.md#term.premise), for each name that its [pattern](#term.pattern) binds, that the [value](#term.value) of the name is the part of the value of the defining expression that the pattern gives it. *(Set 0035)*

<a id="rule.pattern.name-is-literal"></a>
**[7.7.2/5]** The implementation SHALL read a name written as a [pattern](#term.pattern) as a [constant pattern](#term.pattern.constant) for the value of a [literal definition](#term.literal-definition), where it is the name of a literal definition in [scope](#term.scope) and it begins with an uppercase letter or is written as a qualified name, with the name of its module before it. *(exception to [`rule.pattern.name-is-case`](#rule.pattern.name-is-case); Set 0087)*

<a id="rule.constant-expression.names-literal-definition"></a>
> **[7.7.2/6]** A program MAY write, in a [constant expression](#term.expression.constant), the name of a [literal definition](#term.literal-definition) whose [static type](06-types.md#term.type.static) is a [numeric type](06-types.md#term.type.static.numeric) of the [integer kind](06-types.md#term.numeric-kind.integer) or the [Boolean type](06-types.md#term.type.static.boolean). *(Set 0088)*

<a id="rule.use.demand-and-dispose"></a>
**[7.7.2/7]** Where the [value](#term.value) of a [use binding](#term.expression.definition.use) `use x = e1 in e2` is [demanded](#term.demand), the implementation SHALL demand `e1`, then demand `e2` with `x` naming that value, then run the disposal cleanup of `x`, and then give the value of `e2`. *(exception to [`rule.demand.not-evaluated-for-being-bound`](#rule.demand.not-evaluated-for-being-bound); Set 0144)*

<a id="rule.use.requires-disposable"></a>
> **[7.7.2/8]** [`CLEF4017`](diagnostics-catalog.md#CLEF4017) A program SHALL NOT write a [use binding](#term.expression.definition.use) `use x = e1 in e2` where the [static type](06-types.md#term.type.static) of `e1` has no statically known disposal cleanup. *(Set 0144)*
> *Diagnostic `CLEF4017` (`diag.use.not-disposable`):* The defining expression of a `use` binding has a type with no statically known disposal cleanup.

<a id="rule.use.not-generalized"></a>
**[7.7.2/9]** The implementation SHALL NOT apply [generalization](#term.generalization) to a [use binding](#term.expression.definition.use). *(Set 0144)*

<a id="rule.use.no-escape"></a>
> **[7.7.2/10]** [`CLEF4016`](diagnostics-catalog.md#CLEF4016) A program SHALL NOT let the name bound by a [use binding](#term.expression.definition.use) `use x = e1 in e2` escape `e2` as its result, inside a value returned from `e2`, or captured in a function that outlives `e2`. *(Set 0144)*
> *Diagnostic `CLEF4016` (`diag.use.escapes-scope`):* A name bound by `use` escapes the body of the `use` binding, outliving its disposal.

<a id="rule.use.dispose-member-and-no-copy"></a>
**[7.7.2/11]** The implementation SHALL treat any [type definition](06-types.md#term.type.definition) declaring an [instance member](06-types.md#term.member.instance) `member this.Dispose () : unit` (as well as any compiler-tracked region or resource cleanup) as having a statically known disposal cleanup for a [use binding](#term.expression.definition.use), invoking `Dispose ()` in place on the bound storage without copying so types carrying the [noCopy trait](06-types.md#term.type-trait.no-copy) are admitted directly. *(Set 0224)*

<a id="rule.use.derived-borrow-no-escape"></a>
> **[7.7.2/12]** [`CLEF4016`](diagnostics-catalog.md#CLEF4016) A program SHALL NOT let a [view](#term.view) or a `byref`, `inref`, or `outref` produced from a [borrow expression](#term.expression.borrow) over a [use binding](#term.expression.definition.use) `use x = e1 in e2` escape `e2` or outlive the disposal of `x`. *(Set 0224)*
> *Diagnostic `CLEF4016` (`diag.use.escapes-scope`):* A name bound by `use` escapes the body of the `use` binding, outliving its disposal.

<a id="rule.use.no-manual-dispose"></a>
> **[7.7.2/13]** [`CLEF4061`](diagnostics-catalog.md#CLEF4061) A program SHALL NOT manually invoke `x.Dispose ()` within the body `e2` of a [use binding](#term.expression.definition.use) `use x = e1 in e2`. *(Set 0224)*
> *Diagnostic `CLEF4061` (`diag.use.manual-dispose`):* A program manually invokes `Dispose` on a resource owned by an enclosing `use` binding before deterministic scope exit.

<a id="sec.expressions.functions"></a>
## 7.8 Functions and application

The expression that makes a function, and the expression that applies one.

### 7.8.1 Rules

<a id="rule.function.type"></a>
**[7.8.1/1]** The implementation SHALL give the [function expression](#term.expression.function) `fun p -> body` the [function type](06-types.md#term.type.static.function) from the type of `p` to the type of `body`, and `fun p1 ... pn -> body` the function type from the type of `p1` to the type of `fun p2 ... pn -> body`. *(Set 0036)*

<a id="rule.function.body-not-evaluated"></a>
**[7.8.1/2]** The implementation SHALL NOT evaluate the body of a [function expression](#term.expression.function) when the function expression is evaluated. *(Set 0036)*

<a id="rule.application.function-type"></a>
> **[7.8.1/3]** [`CLEF3049`](diagnostics-catalog.md#CLEF3049) A program SHALL NOT write an [application](#term.expression.application) `f a` in which the [static type](06-types.md#term.type.static) of `f` is not a [function type](06-types.md#term.type.static.function) whose parameter type is the type of `a`. *(Set 0036)*

<a id="rule.application.type-is-result"></a>
**[7.8.1/4]** The implementation SHALL give the [application](#term.expression.application) `f a` the result type of the [function type](06-types.md#term.type.static.function) of `f`. *(Set 0036)*

<a id="rule.application.is-match"></a>
**[7.8.1/5]** Where the [value](#term.value) of the [application](#term.expression.application) `f a` is [demanded](#term.demand), the implementation SHALL demand `f`, and where the value of `f` was made by the [function expression](#term.expression.function) `fun p -> body`, give the application the value of the [match expression](#term.expression.match) `match a with | p -> body`. *(Set 0036)*

<a id="rule.application.incomplete"></a>
**[7.8.1/6]** Where a function made by `fun p1 ... pn -> body` is applied to fewer than `n` arguments, the implementation SHALL NOT match any of its [patterns](#term.pattern); once it has `n` arguments `a1` to `an`, the [application](#term.expression.application) has the value of `match a1, ..., an with | p1, ..., pn -> body`. *(Set 0036)*

<a id="rule.pipe.is-application"></a>
**[7.8.1/7]** The implementation SHALL treat the [forward pipe](#term.expression.application.pipe.forward) `x |> f` and the [backward pipe](#term.expression.application.pipe.backward) `f <| x` as the [application](#term.expression.application) `f x`. *(exception to [`rule.operator.is-application`](#rule.operator.is-application); Set 0101)*

<a id="rule.pipe.pair"></a>
**[7.8.1/8]** The implementation SHALL treat the [forward pipe](#term.expression.application.pipe.forward) `p ||> f` and the [backward pipe](#term.expression.application.pipe.backward) `f <|| p` as the [match expression](#term.expression.match) `match p with | (a, b) -> f a b`. *(exception to [`rule.operator.is-application`](#rule.operator.is-application); Set 0101)*

<a id="rule.pipe.not-definable"></a>
> **[7.8.1/9]** [`CLEF4034`](diagnostics-catalog.md#CLEF4034) A program SHALL NOT write an [operator definition](#term.operator-definition) of `|>`, `||>`, `<|` or `<||`, the operators of a [pipe](#term.expression.application.pipe). *(Set 0101)*

<a id="rule.composition.supplied"></a>
**[7.8.1/10]** The implementation SHALL supply the two operators of a [composition](#term.expression.application.composition), `>>` and `<<`, as the definitions `let (>>) f g = fun x -> g (f x)` and `let (<<) f g = fun x -> f (g x)` do, each giving the [function expression](#term.expression.function) on its right. *(Set 0109)*

<a id="rule.composition.not-definable"></a>
> **[7.8.1/11]** [`CLEF4034`](diagnostics-catalog.md#CLEF4034) A program SHALL NOT write an [operator definition](#term.operator-definition) of `>>` or `<<`, the operators of a [composition](#term.expression.application.composition). *(Set 0109)*

<a id="sec.expressions.function-definitions"></a>
## 7.9 Defining a function, and recursive functions

The usual way of writing a function, what it is for a function to be recursive, and where `rec` and `and` are written.

<a id="term.recursive"></a>
### 7.9.1 recursive

**[7.9.1/1]** Said of a function where applying it can lead to applying it again: its body uses its own name, or uses a function whose body leads back to it.

<a id="rule.rec.where-written"></a>
> **[7.9.1/2]** A program MAY write `rec` on a `let` definition, on a `prove let` definition and on a named lemma, as `prove rec name`, to define functions that are [recursive](#term.recursive). *(Set 0037)*

<a id="rule.rec.names-in-bodies"></a>
**[7.9.1/3]** Within the bodies of the functions that a definition written with `rec` defines, the implementation SHALL let each name that the definition defines, and each name defined by a definition joined to it by `and`, stand for the function it defines. *(Set 0037)*

<a id="rule.recursive.one-type-unless-listed"></a>
**[7.9.1/4]** Within the definitions of a `let rec`, the implementation SHALL give every use of a name that those definitions define, and that lists no [generic parameters](06-types.md#term.generic-parameter), the one [static type](06-types.md#term.type.static) of that name, with no [instantiation](#term.instantiation). *(Set 0121)*

<a id="rule.recursive.instantiation-not-growing"></a>
> **[7.9.1/5]** [`CLEF4024`](diagnostics-catalog.md#CLEF4024) A program SHALL NOT use a [recursive](#term.recursive) function, within the definitions of its own `let rec`, at an [instantiation](#term.instantiation) that supplies for a [generic parameter](06-types.md#term.generic-parameter) of the definition the use is in a type that contains that generic parameter and is not it. *(Set 0121)*
> *Diagnostic `CLEF4024` (`diag.CCS8513`):* A recursive function is used, within its own definition, at a type that grows at each use.

<a id="rule.recursive.finite-instantiations"></a>
> **[7.9.1/6]** [`CLEF4024`](diagnostics-catalog.md#CLEF4024) A program SHALL NOT write a `let rec` group in which following the [instantiations](#term.instantiation) of its [recursive](#term.recursive) functions from a call can produce infinitely many distinct instantiations of a definition in the group. *(Set 0136)*
> *Diagnostic `CLEF4024` (`diag.CCS8513`):* A recursive function is used, within its own definition, at a type that grows at each use.

<a id="term.generalization"></a>
### 7.9.2 generalization

**[7.9.2/1]** Making a [type variable](06-types.md#term.type.static.variable) in the type of a definition a [generic parameter](06-types.md#term.generic-parameter) of that definition, where the program wrote none.

<a id="rule.generalization.function-definition"></a>
**[7.9.2/2]** In a [definition expression](#term.expression.definition) that has parameters, `let f p1 ... pn = e`, the implementation SHALL make each [type variable](06-types.md#term.type.static.variable) that is in the type of `f`, and in the type of no name that is in [scope](#term.scope) where the definition is written, a [generic parameter](06-types.md#term.generic-parameter) of the definition, by [generalization](#term.generalization). *(Set 0110)*

<a id="rule.generalization.pure-value"></a>
**[7.9.2/3]** In a [definition expression](#term.expression.definition) `let p = e in body` whose defining expression `e` is [pure](#term.pure) or is a [function expression](#term.expression.function), the implementation SHALL make each [type variable](06-types.md#term.type.static.variable) that is in the type of a name that `p` binds, and in the type of no name that is in [scope](#term.scope) where the definition is written, a [generic parameter](06-types.md#term.generic-parameter) of the definition of that name, by [generalization](#term.generalization). *(when [pure](#term.pure); Set 0112)*

<a id="rule.generalization.measure"></a>
**[7.9.2/4]** Where [generalization](#term.generalization) applies to a definition, the implementation SHALL also make each [measure variable](06-types.md#term.measure.variable) that is in the type of a name the definition binds, and in the type of no name that is in [scope](#term.scope) where the definition is written, a [generic parameter](06-types.md#term.generic-parameter) of the definition, with the [measure sort](06-types.md#term.sort.measure). *(exception to [`rule.generic-parameter.type-sort-unless-named`](06-types.md#rule.generic-parameter.type-sort-unless-named); Set 0114)*

<a id="rule.generalization.dimension"></a>
**[7.9.2/5]** Where [generalization](#term.generalization) applies to a definition, the implementation SHALL also make each [dimension variable](06-types.md#term.dimension.variable) that is in the [static type](06-types.md#term.type.static) of a name the definition binds or in a [dimension bound](06-types.md#term.constraint.dimension) of one of its [generic parameters](06-types.md#term.generic-parameter), and in no type or bound of a name that is in [scope](#term.scope) where the definition is written, a generic parameter of the definition, with the [dimension sort](06-types.md#term.sort.dimension). *(exception to [`rule.generic-parameter.type-sort-unless-named`](06-types.md#rule.generic-parameter.type-sort-unless-named); Set 0132)*

<a id="term.instantiation"></a>
### 7.9.3 instantiation

**[7.9.3/1]** Giving each [generic parameter](06-types.md#term.generic-parameter) of a definition a type, at one use of the name the definition defines.

<a id="rule.instantiation.each-use"></a>
**[7.9.3/2]** At each use of a name whose definition has [generic parameters](06-types.md#term.generic-parameter), the implementation SHALL give each generic parameter a [static type](06-types.md#term.type.static) for that use alone, by [instantiation](#term.instantiation), and give the use the type of the definition with those types in place of the generic parameters. *(Set 0110)*

### 7.9.4 Rules

<a id="rule.definition.function-form"></a>
**[7.9.4/1]** The implementation SHALL treat `let f p1 ... pn = b in body` as the [definition expression](#term.expression.definition) `let f = fun p1 ... pn -> b in body`, whose defining expression is a [function expression](#term.expression.function). *(Set 0037)*

<a id="rule.and.same-category"></a>
**[7.9.4/2]** The implementation SHALL read what follows `and` as a declaration of the same category as the one before it: a [type definition](06-types.md#term.type.definition) after a type definition, a definition after a definition, with `rec` and `prove` where the one before has them, and a module after a module. *(Set 0037)*

<a id="rule.arithmetic.default-integer"></a>
**[7.9.4/3]** Where the type of an operand of an [arithmetic operation](#term.arithmetic) is a [type variable](06-types.md#term.type.static.variable) that nothing in the definition fixes, the implementation SHALL make that type variable a [numeric type](06-types.md#term.type.static.numeric) of the [integer kind](06-types.md#term.numeric-kind.integer), whose [measure](06-types.md#term.measure) is found as any measure is, and not a [generic parameter](06-types.md#term.generic-parameter). *(exception to [`rule.generalization.function-definition`](#rule.generalization.function-definition); Set 0111)*

<a id="rule.constraint.equality.inferred"></a>
**[7.9.4/4]** Where a [type variable](06-types.md#term.type.static.variable) that [generalization](#term.generalization) makes a [generic parameter](06-types.md#term.generic-parameter) is in a type that the definition applies an [equality](#term.comparison.equality) to, or supplies for a generic parameter that has an [equality constraint](06-types.md#term.constraint.equality), the implementation SHALL give that generic parameter an equality constraint. *(Set 0113)*

<a id="rule.constraint.comparison.inferred"></a>
**[7.9.4/5]** Where a [type variable](06-types.md#term.type.static.variable) that [generalization](#term.generalization) makes a [generic parameter](06-types.md#term.generic-parameter) is in a type that the definition applies an [ordering](#term.comparison.ordering) to, or supplies for a generic parameter that has a [comparison constraint](06-types.md#term.constraint.comparison), the implementation SHALL give that generic parameter a comparison constraint. *(Set 0113)*

<a id="rule.constraint.equality.met"></a>
> **[7.9.4/6]** [`CLEF4008`](diagnostics-catalog.md#CLEF4008) A program SHALL NOT supply, by [instantiation](#term.instantiation), for a [generic parameter](06-types.md#term.generic-parameter) that has an [equality constraint](06-types.md#term.constraint.equality), a type that an [equality](#term.comparison.equality) cannot be applied to. *(Set 0113)*

<a id="rule.constraint.comparison.met"></a>
> **[7.9.4/7]** [`CLEF4008`](diagnostics-catalog.md#CLEF4008) A program SHALL NOT supply, by [instantiation](#term.instantiation), for a [generic parameter](06-types.md#term.generic-parameter) that has a [comparison constraint](06-types.md#term.constraint.comparison), a type that an [ordering](#term.comparison.ordering) cannot be applied to. *(Set 0113)*

<a id="rule.annotated-expression.type"></a>
**[7.9.4/8]** The implementation SHALL give the [annotated expression](#term.expression.annotated) `e : T` the [static type](06-types.md#term.type.static) `T`. *(Set 0118)*

<a id="rule.annotated-expression.same-type"></a>
> **[7.9.4/9]** [`CLEF3049`](diagnostics-catalog.md#CLEF3049) A program SHALL NOT write an [annotated expression](#term.expression.annotated) `e : T` where the [static type](06-types.md#term.type.static) of `e` is not `T`. *(Set 0118)*

<a id="rule.annotated-expression.is-its-expression"></a>
**[7.9.4/10]** In every respect but its [static type](06-types.md#term.type.static), the implementation SHALL treat the [annotated expression](#term.expression.annotated) `e : T` as the [expression](#term.expression) `e`. *(Set 0118)*

<a id="rule.definition.result-annotation"></a>
**[7.9.4/11]** The implementation SHALL treat the [definition expression](#term.expression.definition) `let f p1 ... pn : T = e in body` as `let f p1 ... pn = (e : T) in body`, with an [annotated expression](#term.expression.annotated) as its defining expression. *(Set 0118)*

<a id="rule.type-application.type"></a>
**[7.9.4/12]** The implementation SHALL give the [type application](#term.expression.type-application) `f<T1, ..., Tn>` the [static type](06-types.md#term.type.static) of the definition of `f` with each `Ti` in place of the [generic parameter](06-types.md#term.generic-parameter) that the definition lists in place `i`, by [instantiation](#term.instantiation). *(Set 0122)*

<a id="rule.type-application.listed-only"></a>
> **[7.9.4/13]** [`CLEF4026`](diagnostics-catalog.md#CLEF4026) A program SHALL NOT write a [type application](#term.expression.type-application) on a name whose definition lists no [generic parameters](06-types.md#term.generic-parameter). *(Set 0122)*
> *Diagnostic `CLEF4026` (`diag.type-application.no-list`):* Type arguments are written on a name whose definition lists no generic parameters.

<a id="rule.type-application.argument-count"></a>
> **[7.9.4/14]** [`CLEF4025`](diagnostics-catalog.md#CLEF4025) A program SHALL NOT write a [type application](#term.expression.type-application) with a number of arguments different from the number of [generic parameters](06-types.md#term.generic-parameter) that the definition lists. *(Set 0122)*
> *Diagnostic `CLEF4025` (`diag.type-application.argument-count`):* A type application has a number of arguments different from the number of generic parameters its definition lists.

<a id="rule.type-application.adjacent"></a>
**[7.9.4/15]** In an [expression](#term.expression), the implementation SHALL read a `<` after a name as the start of a [type application](#term.expression.type-application) only where no [trivia](05-lexical-structure.md#term.lexical-element.trivia) comes between the two and what follows, up to a `>`, has the form of type arguments. *(Set 0122)*

<a id="rule.inline.operand-generic"></a>
**[7.9.4/16]** In an [inline definition](#term.expression.definition.inline), where the type of an operand of an [arithmetic operation](#term.arithmetic) is a [type variable](06-types.md#term.type.static.variable) that nothing in the definition fixes, the implementation SHALL make that type variable a [generic parameter](06-types.md#term.generic-parameter) of the definition, and give the operation, at each use of the definition, the type that the rules of the operation give for the type supplied. *(exception to [`rule.arithmetic.default-integer`](#rule.arithmetic.default-integer); Set 0123)*

<a id="rule.inline.operation-applies"></a>
> **[7.9.4/17]** [`CLEF3049`](diagnostics-catalog.md#CLEF3049) A program SHALL NOT supply, by [instantiation](#term.instantiation), for a [generic parameter](06-types.md#term.generic-parameter) that an [inline definition](#term.expression.definition.inline) has for an operand of an [arithmetic operation](#term.arithmetic), a type that the rules of that operation do not accept. *(Set 0123)*

<a id="rule.inline.requirement-carries"></a>
**[7.9.4/18]** Where a definition supplies, for a [generic parameter](06-types.md#term.generic-parameter) that an [inline definition](#term.expression.definition.inline) has for an operand of an [arithmetic operation](#term.arithmetic), a [type variable](06-types.md#term.type.static.variable) that nothing in the supplying definition fixes, the implementation SHALL treat that type variable as the type of an operand of that operation in the supplying definition. *(Set 0123)*

<a id="rule.abs.argument-as-operand"></a>
**[7.9.4/19]** Where the type of the argument of `abs` is a [type variable](06-types.md#term.type.static.variable) that nothing in the definition fixes, the implementation SHALL treat it as the type of an operand of an [arithmetic operation](#term.arithmetic). *(Set 0124)*

<a id="rule.inline.not-recursive"></a>
> **[7.9.4/20]** [`CLEF4027`](diagnostics-catalog.md#CLEF4027) A program SHALL NOT write an [inline definition](#term.expression.definition.inline) that is [recursive](#term.recursive). *(when [recursive](#term.recursive); Set 0137)*
> *Diagnostic `CLEF4027` (`diag.inline.recursive`):* A recursive definition is written with `inline`.

<a id="sec.expressions.mutable-storage"></a>
## 7.10 Mutable storage and assignment

Storage whose value can be replaced, and the expression that replaces it.

<a id="term.mutable-storage"></a>
### 7.10.1 mutable storage

**[7.10.1/1]** Something that holds a [value](#term.value) that can be replaced. It always holds a value.

<a id="rule.mutable-storage.read"></a>
**[7.10.1/2]** Each time a use of [mutable storage](#term.mutable-storage) is evaluated, the implementation SHALL give the [value](#term.value) that the storage holds at that time. *(exception to [`rule.demand.evaluated-once`](#rule.demand.evaluated-once); Set 0040)*

<a id="rule.mutable-storage.reads-same-value"></a>
**[7.10.1/3]** The implementation SHALL NOT take two reads of [mutable storage](#term.mutable-storage) to give the same [value](#term.value) unless it has shown that no [assignment](#term.expression.assignment) to that storage is evaluated between them. *(Set 0040)*

<a id="term.mutable-storage.variable"></a>
### 7.10.2 mutable variable

**[7.10.2/1]** [Mutable storage](#term.mutable-storage) with a name, made by `let mutable x = e in body`. Within `body`, a use of `x` reads it. Defining one has an [effect](#term.effect): it stores the first value. *(kind of [mutable storage](#term.mutable-storage))*

<a id="rule.mutable-variable.initial-value"></a>
**[7.10.2/2]** Where the [value](#term.value) of `let mutable x = e in body` is [demanded](#term.demand), the implementation SHALL demand `e`, make the [mutable variable](#term.mutable-storage.variable) `x` hold its value, and then demand `body`. *(exception to [`rule.demand.not-evaluated-for-being-bound`](#rule.demand.not-evaluated-for-being-bound); Set 0040)*

<a id="term.mutable-storage.field"></a>
### 7.10.3 mutable field

**[7.10.3/1]** [Mutable storage](#term.mutable-storage) that is the element of a record for a [field](#term.field) written with `mutable` in the [record definition](06-types.md#term.type.definition.record): `{ mutable Value: int }`. Making a record that has one has an [effect](#term.effect): it stores the first value. *(kind of [mutable storage](#term.mutable-storage))*

<a id="rule.mutable-field.initial-value"></a>
**[7.10.3/2]** Where the [value](#term.value) of a [record expression](#term.expression.record) is [demanded](#term.demand), the implementation SHALL, for each [mutable field](#term.mutable-storage.field) of its record type, in the order written in the expression, demand the expression given for that field and make new [mutable storage](#term.mutable-storage) that holds its value. *(exception to [`rule.demand.not-evaluated-for-being-an-element`](#rule.demand.not-evaluated-for-being-an-element); Set 0055)*

<a id="rule.mutable-field.not-copied"></a>
**[7.10.3/3]** The implementation SHALL NOT make new [mutable storage](#term.mutable-storage) for a [mutable field](#term.mutable-storage.field) where the record it belongs to is bound to a name, passed as an argument, captured by a function or made an element of a [value](#term.value): every use of that record reads and assigns the one field. *(Set 0055)*

<a id="term.mutable-storage.element"></a>
### 7.10.4 mutable element

**[7.10.4/1]** [Mutable storage](#term.mutable-storage) that is an element of a [mutable array](#term.array.mutable). *(kind of [mutable storage](#term.mutable-storage))*

<a id="term.mutable-storage.ref-cell"></a>
### 7.10.5 ref cell

**[7.10.5/1]** [Mutable storage](#term.mutable-storage) represented as the supplied single-field mutable record `type ref<'T> = { mutable contents: 'T }`, allocated deterministically in a stack frame, [memory region](09-representation.md#term.region), or mutable program-lifetime space. *(kind of [mutable storage](#term.mutable-storage))*

<a id="rule.ref-cell.supplied"></a>
**[7.10.5/2]** The implementation SHALL supply in [scope](#term.scope) the [ref cell](#term.mutable-storage.ref-cell) record `type ref<'T> = { mutable contents: 'T }` and the constructor `ref : 'T -> ref<'T>`, placing each cell in stack, [memory region](09-representation.md#term.region), or mutable program-lifetime storage without silent heap allocation on heap-free targets. *(Set 0207)*

<a id="rule.ref-cell.initial-value"></a>
**[7.10.5/3]** Where `ref e` is [demanded](#term.demand), the implementation SHALL demand `e` to store its initial [value](#term.value) in the [ref cell](#term.mutable-storage.ref-cell) so the cell always holds a value. *(Set 0207)*

<a id="rule.ref-cell.assign"></a>
**[7.10.5/4]** The implementation SHALL supply `(:=) : ref<'T> -> 'T -> unit` such that `r := v` treats `r.contents <- v` as an [assignment](#term.expression.assignment) to the [ref cell](#term.mutable-storage.ref-cell), obeying [access kinds](#term.access-kind) (`CCS8020` on [ReadOnly](#term.access-kind.read-only)). *(Set 0207)*

<a id="rule.ref-cell.deref"></a>
**[7.10.5/5]** The implementation SHALL supply the prefix dereference operator `(!) : ref<'T> -> 'T` such that `!r` reads `r.contents` of the [ref cell](#term.mutable-storage.ref-cell), reserving bare single `!` as a language operator while keeping multi-character `!`-prefixed operators (other than `!=`) user-definable. *(Set 0207)*

<a id="term.access-kind"></a>
### 7.10.6 access kind

**[7.10.6/1]** A compile-time read/write permission on storage, a reference, or a [view](#term.view), drawn from the four-element lattice `Neither`, `ReadOnly`, `WriteOnly` and `ReadWrite`.

<a id="rule.access-kind.write-permitted"></a>
> **[7.10.6/2]** [`CLEF4029`](diagnostics-catalog.md#CLEF4029) A program SHALL NOT write through storage, a reference, or a [view](#term.view) whose [access kind](#term.access-kind) is [ReadOnly](#term.access-kind.read-only) or [Neither](#term.access-kind.neither). *(Set 0145)*
> *Diagnostic `CLEF4029` (`diag.CCS8020`):* Something is stored where storing is not permitted.

<a id="rule.access-kind.read-permitted"></a>
> **[7.10.6/3]** [`CLEF4030`](diagnostics-catalog.md#CLEF4030) A program SHALL NOT read through storage, a reference, or a [view](#term.view) whose [access kind](#term.access-kind) is [WriteOnly](#term.access-kind.write-only) or [Neither](#term.access-kind.neither). *(Set 0145)*
> *Diagnostic `CLEF4030` (`diag.CCS8021`):* A read is performed on storage, a reference, or a view whose access kind does not permit reading.

<a id="rule.access-kind.transitive-projection"></a>
**[7.10.6/4]** Where a [field access](#term.expression.field-access), indexing, or slicing projects through a container, reference, or [view](#term.view), the implementation SHALL give the projection the [access kind](#term.access-kind) that permits only the operations permitted by both the parent and the projected member, so [ReadOnly](#term.access-kind.read-only) propagates deeply and blocks nested writes. *(Set 0145)*

<a id="rule.access-kind.narrowing-only"></a>
> **[7.10.6/5]** [`CLEF4031`](diagnostics-catalog.md#CLEF4031) A program SHALL NOT convert an [access kind](#term.access-kind) from [ReadOnly](#term.access-kind.read-only) to [ReadWrite](#term.access-kind.read-write), from [WriteOnly](#term.access-kind.write-only) to ReadWrite, or between ReadOnly and WriteOnly: only narrowing from ReadWrite to ReadOnly or WriteOnly is permitted. *(Set 0145)*
> *Diagnostic `CLEF4031` (`diag.CCS8022`):* A permission conversion attempts to widen an access kind or switch between `ReadOnly` and `WriteOnly`.

<a id="rule.access-kind.passing-types"></a>
**[7.10.6/6]** The implementation SHALL supply the one-parameter [type definitions](06-types.md#term.type.definition) `byref<'T>` ([ReadWrite](#term.access-kind.read-write)), `inref<'T>` ([ReadOnly](#term.access-kind.read-only)), `outref<'T>` ([WriteOnly](#term.access-kind.write-only)), `ReadOnlyView<'T>` (ReadOnly), and `WriteOnlyView<'T>` (WriteOnly), beside `View<'T>` (ReadWrite). *(Set 0145)*

<a id="rule.access-kind.explicit-narrowing"></a>
**[7.10.6/7]** The implementation SHALL NOT implicitly coerce a `View<'T>` or `byref<'T>` to a narrower passing type (`ReadOnlyView<'T>`, `WriteOnlyView<'T>`, `inref<'T>`, `outref<'T>`): narrowing between passing types requires an explicit conversion written by the program. *(Set 0145)*

<a id="term.access-kind.neither"></a>
### 7.10.7 Neither

**[7.10.7/1]** The [access kind](#term.access-kind) (`00`) that permits neither reading nor writing, used for pure pass-through forwarding. *(kind of [access kind](#term.access-kind))*

<a id="term.access-kind.read-only"></a>
### 7.10.8 ReadOnly

**[7.10.8/1]** The [access kind](#term.access-kind) (`01`) that permits reading and forbids writing. *(kind of [access kind](#term.access-kind))*

<a id="term.access-kind.write-only"></a>
### 7.10.9 WriteOnly

**[7.10.9/1]** The [access kind](#term.access-kind) (`10`) that permits writing and forbids reading. *(kind of [access kind](#term.access-kind))*

<a id="term.access-kind.read-write"></a>
### 7.10.10 ReadWrite

**[7.10.10/1]** The [access kind](#term.access-kind) (`11`) that permits both reading and writing. *(kind of [access kind](#term.access-kind))*

<a id="term.read"></a>
### 7.10.11 read

**[7.10.11/1]** A use of [mutable storage](#term.mutable-storage): the name of a [mutable variable](#term.mutable-storage.variable), a [field access](#term.expression.field-access) to a [mutable field](#term.mutable-storage.field), or an [index expression](#term.expression.index) on a [mutable array](#term.array.mutable) or a [view](#term.view) of one. An [expression](#term.expression) reads where it contains a read, or calls a function whose body reads. What is in the body of a [function expression](#term.expression.function) does not count for the expression around it.

<a id="rule.read.evaluated-where-made-element"></a>
**[7.10.11/2]** Where an [expression](#term.expression) that makes a [value](#term.value) with elements is evaluated and the expression given for an element [reads](#term.read), the implementation SHALL demand that expression when the value is made, and demand such expressions in the order written. *(when [value](#term.value); exception to [`rule.demand.not-evaluated-for-being-an-element`](#rule.demand.not-evaluated-for-being-an-element); Set 0063)*

### 7.10.12 Rules

<a id="rule.assignment.demand"></a>
**[7.10.12/1]** Where the [value](#term.value) of the [assignment](#term.expression.assignment) `x <- e` is [demanded](#term.demand), the implementation SHALL demand `e`, and then make `x` hold its value in place of the value it held. *(Set 0040)*

<a id="rule.assignment.same-type"></a>
> **[7.10.12/2]** [`CLEF3049`](diagnostics-catalog.md#CLEF3049) A program SHALL NOT write an [assignment](#term.expression.assignment) `x <- e` in which the [static type](06-types.md#term.type.static) of `e` is not the type of the value that `x` holds. *(Set 0040)*

<a id="rule.assignment.type-is-unit"></a>
**[7.10.12/3]** The implementation SHALL give an [assignment](#term.expression.assignment) the [unit type](06-types.md#term.type.static.unit). *(Set 0040)*

<a id="rule.field-assignment.demand"></a>
**[7.10.12/4]** Where the [value](#term.value) of the [assignment](#term.expression.assignment) `e1.f <- e2` is [demanded](#term.demand), the implementation SHALL demand `e1`, then demand `e2`, and then make the [mutable field](#term.mutable-storage.field) `f` of the record hold the value of `e2` in place of the value it held. *(Set 0055)*

<a id="rule.field-assignment.same-type"></a>
> **[7.10.12/5]** [`CLEF3049`](diagnostics-catalog.md#CLEF3049) A program SHALL NOT write an [assignment](#term.expression.assignment) `e1.f <- e2` in which the [static type](06-types.md#term.type.static) of `e2` is not the type that the [field](#term.field) `f` has in the static type of `e1`. *(Set 0055)*

<a id="rule.field-assignment.mutable-only"></a>
> **[7.10.12/6]** [`CLEF4029`](diagnostics-catalog.md#CLEF4029) A program SHALL NOT write an [assignment](#term.expression.assignment) `e1.f <- e2` in which `f` is not a [mutable field](#term.mutable-storage.field) of the [static type](06-types.md#term.type.static) of `e1`. *(Set 0055)*
> *Diagnostic `CLEF4029` (`diag.CCS8020`):* Something is stored where storing is not permitted.

<a id="rule.pattern.variable.takes-value-held"></a>
**[7.10.12/7]** Where what is matched against the [variable pattern](#term.pattern.variable) `x` is [mutable storage](#term.mutable-storage), the implementation SHALL make `x` stand for the [value](#term.value) that the storage holds when the pattern is matched. *(when [mutable storage](#term.mutable-storage); exception to [`rule.pattern.variable.binds`](#rule.pattern.variable.binds); Set 0061)*

<a id="rule.assignment.mutable-only"></a>
> **[7.10.12/8]** [`CLEF4029`](diagnostics-catalog.md#CLEF4029) A program SHALL NOT write an [assignment](#term.expression.assignment) `x <- e` in which the name `x` is not a name of [mutable storage](#term.mutable-storage). *(Set 0061)*
> *Diagnostic `CLEF4029` (`diag.CCS8020`):* Something is stored where storing is not permitted.

<a id="rule.read.evaluated-where-bound"></a>
**[7.10.12/9]** Where the [value](#term.value) of the [definition expression](#term.expression.definition) `let p = e in body` is [demanded](#term.demand) and `e` [reads](#term.read), the implementation SHALL demand `e`, and then demand `body`. *(when [read](#term.read); exception to [`rule.demand.not-evaluated-for-being-bound`](#rule.demand.not-evaluated-for-being-bound); Set 0063)*

<a id="rule.read.evaluated-where-passed"></a>
**[7.10.12/10]** Where the [value](#term.value) of an [application](#term.expression.application) is [demanded](#term.demand) and an argument [reads](#term.read), the implementation SHALL demand that argument before it evaluates the body of the function, and demand such arguments in the order written. *(when [read](#term.read); exception to [`rule.demand.not-evaluated-for-being-bound`](#rule.demand.not-evaluated-for-being-bound); Set 0063)*

<a id="rule.struct.copied-by-value"></a>
**[7.10.12/11]** Where a record whose [record definition](06-types.md#term.type.definition.record) has the [struct trait](06-types.md#term.type-trait.struct) is bound to a name, passed as an argument, captured by a function or made an element of a [value](#term.value), the implementation SHALL make new [mutable storage](#term.mutable-storage) for each of its [mutable fields](#term.mutable-storage.field) holding the value that field held at that time. *(exception to [`rule.mutable-field.not-copied`](#rule.mutable-field.not-copied); Set 0139)*

<a id="rule.struct.mutable-field-needs-mutable-owner"></a>
> **[7.10.12/12]** [`CLEF4029`](diagnostics-catalog.md#CLEF4029) A program SHALL NOT write an [assignment](#term.expression.assignment) `e1.f <- e2` to a [mutable field](#term.mutable-storage.field) of a record whose [record definition](06-types.md#term.type.definition.record) has the [struct trait](06-types.md#term.type-trait.struct), unless `e1` names [mutable storage](#term.mutable-storage). *(Set 0139)*
> *Diagnostic `CLEF4029` (`diag.CCS8020`):* Something is stored where storing is not permitted.

<a id="rule.volatile.read-is-effect"></a>
**[7.10.12/13]** The implementation SHALL treat every [read](#term.read) of a [field](#term.field) carrying the [volatile modifier](06-types.md#term.field-modifier.volatile) as having an [effect](#term.effect), executing each read in order without deduplicating, hoisting, or eliding it. *(Set 0155)*

<a id="sec.expressions.loops"></a>
## 7.11 Loops

Expressions that evaluate a body repeatedly, and what `invariant` and `decreases` ask of them.

<a id="term.range"></a>
### 7.11.1 range

**[7.11.1/1]** The integers from one bound to another, going up: `a .. b`. Both bounds are included. Where the first bound is greater than the second, there are none.

<a id="rule.range.bounds-one-integer-type"></a>
> **[7.11.1/2]** [`CLEF3049`](diagnostics-catalog.md#CLEF3049) A program SHALL NOT write a [range](#term.range) whose two bounds do not have one [numeric type](06-types.md#term.type.static.numeric) that is an integer type. *(Set 0041)*

<a id="term.range.stepped"></a>
### 7.11.2 stepped range

**[7.11.2/1]** A [range](#term.range) with a step: `a .. s .. b`. It is the integers `a`, `a + s`, `a + 2s`, and so on: where `s > 0`, those not greater than `b`, and where `s < 0`, those not less than `b`. It is [partial](#term.partial): it gives them where `s` is not zero. *(kind of [range](#term.range))*

<a id="rule.range.step-type"></a>
> **[7.11.2/2]** [`CLEF3049`](diagnostics-catalog.md#CLEF3049) A program SHALL NOT write a [stepped range](#term.range.stepped) whose step does not have the [static type](06-types.md#term.type.static) of its bounds. *(Set 0183)*

<a id="rule.range.step-required"></a>
**[7.11.2/3]** The implementation SHALL enforce the non-zero step [obligation](03-operation-placement.md#term.obligation) of a [stepped range](#term.range.stepped) as [required](03-operation-placement.md#term.enforcement.static.required). *(Set 0183)*

### 7.11.3 Rules

<a id="rule.loop.offside-ends"></a>
**[7.11.3/1]** The implementation SHALL end the body of a [loop](#term.expression.loop) where the [offside context](05-lexical-structure.md#term.offside-context) of its body is closed (or at an enclosing delimiter), with no `done` closing keyword. *(Set 0041)*

<a id="rule.while.is-conditional"></a>
**[7.11.3/2]** The implementation SHALL treat the [while loop](#term.expression.loop.while) `while c do body` as the [conditional expression](#term.expression.conditional) `if c then (body; while c do body)`. *(Set 0041)*

<a id="rule.while.premise-after"></a>
**[7.11.3/3]** In the second part of a [sequential expression](#term.expression.sequential) whose first part is a [while loop](#term.expression.loop.while), the implementation SHALL record as a [premise](03-operation-placement.md#term.premise) that the [value](#term.value) of the last evaluation of the loop's condition is `false`. *(Set 0041)*

<a id="rule.for.type-is-unit"></a>
**[7.11.3/4]** The implementation SHALL give a [for loop](#term.expression.loop.for) the [unit type](06-types.md#term.type.static.unit). *(Set 0041)*

<a id="rule.for.body-is-unit"></a>
> **[7.11.3/5]** [`CLEF4018`](diagnostics-catalog.md#CLEF4018) A program SHALL NOT write a [for loop](#term.expression.loop.for) whose body does not have the [unit type](06-types.md#term.type.static.unit). *(Set 0041)*

<a id="rule.for.range.demand"></a>
**[7.11.3/6]** Where the [value](#term.value) of the [for loop](#term.expression.loop.for) `for i in a .. b do body` is [demanded](#term.demand), the implementation SHALL demand `a` and then `b`, once each, then demand `body` once for each integer of the [range](#term.range), in increasing order, with `i` naming that integer, and then give `()`. *(Set 0041)*

<a id="rule.for.range.variable-type"></a>
**[7.11.3/7]** The implementation SHALL give the name `i` of a [for loop](#term.expression.loop.for) `for i in a .. b do body` the [static type](06-types.md#term.type.static) of the bounds of the [range](#term.range). *(Set 0041)*

<a id="rule.for.range.premise"></a>
**[7.11.3/8]** In the body of a [for loop](#term.expression.loop.for) `for i in a .. b do body`, the implementation SHALL record as a [premise](03-operation-placement.md#term.premise) that `i` is not less than the [value](#term.value) of `a` and not greater than the value of `b`. *(Set 0041)*

<a id="rule.for.enumerable.is-match"></a>
**[7.11.3/9]** Where `xs` is an [enumerable](#term.enumerable), the implementation SHALL treat the [for loop](#term.expression.loop.for) `for p in xs do body` as `match xs with | h :: t -> (match h with | p -> body | _ -> ()); for p in t do body | _ -> ()`, where `h :: t` is a [cons pattern](#term.pattern.cons) and `h` and `t` are names the program cannot write. *(when [enumerable](#term.enumerable); Set 0065)*

<a id="rule.while-bang.in-ce-only"></a>
> **[7.11.3/10]** [`CLEF4028`](diagnostics-catalog.md#CLEF4028) A program SHALL NOT write a [while! loop](#term.expression.loop.while-bang) outside a computation expression. *(Set 0147)*
> *Diagnostic `CLEF4028` (`diag.while-bang.outside-ce`):* A `while!` loop is written outside a computation expression.

<a id="rule.while-bang.demand-and-bind"></a>
**[7.11.3/11]** Where a [while! loop](#term.expression.loop.while-bang) `while! c do body` is [demanded](#term.demand) inside a computation expression, the implementation SHALL bind `c` on each iteration through the enclosing computation expression to obtain a Boolean [value](#term.value), evaluate `body` and repeat while that value is `true`, and end the loop where that value is `false`. *(Set 0147)*

<a id="rule.while-bang.preamble"></a>
> **[7.11.3/12]** A [while! loop](#term.expression.loop.while-bang) MAY carry `invariant` and `decreases` clauses in its [loop preamble](01-program-structure.md#term.position.preamble.loop) immediately after `do`. *(Set 0147)*

<a id="rule.for.stepped-range.demand"></a>
**[7.11.3/13]** Where the [value](#term.value) of the [for loop](#term.expression.loop.for) `for i in a .. s .. b do body` is [demanded](#term.demand), the implementation SHALL demand `a`, `s`, and `b` once each in order, then demand `body` once for each integer of the [stepped range](#term.range.stepped) `a .. s .. b`, in order, with `i` naming that integer, and then give `()`. *(Set 0198)*

<a id="rule.for.stepped-range.variable-type"></a>
**[7.11.3/14]** The implementation SHALL give the name `i` of a [for loop](#term.expression.loop.for) `for i in a .. s .. b do body` the [static type](06-types.md#term.type.static) of the bounds and step of the [stepped range](#term.range.stepped). *(Set 0198)*

<a id="rule.for.stepped-range.premise"></a>
**[7.11.3/15]** In the body of a [for loop](#term.expression.loop.for) `for i in a .. s .. b do body`, the implementation SHALL record as a [premise](03-operation-placement.md#term.premise) that where the [value](#term.value) of `s` is greater than zero, `i` lies between `a` and `b` inclusive (`a <= i <= b`) and `i - a` is a multiple of `s`, and where `s` is less than zero, `i` lies between `b` and `a` inclusive (`b <= i <= a`) and `a - i` is a multiple of `-s`. *(Set 0198)*

<a id="sec.expressions.patterns"></a>
## 7.12 Kinds of pattern

What matches each kind of pattern, what names it gives, and how much it needs evaluated.

### 7.12.1 Syntax

<a id="gram.const-pat"></a><a id="gram.field-pat"></a><a id="gram.record-pat"></a><a id="gram.array-pat"></a><a id="gram.atomic-pat"></a><a id="gram.pat-app"></a><a id="gram.pat-cons"></a><a id="gram.pat-tuple"></a><a id="gram.pat-and"></a><a id="gram.pat-or"></a><a id="gram.pat"></a>
```ebnf
const-pat := int-literal | '-' int-literal | float-literal | '-' float-literal | char | string | verbatim-string | triple-quoted-string | octetchar | octetarray | verbatim-octetarray | 'true' | 'false' | '(' ')'
field-pat := long-ident '=' pat
record-pat := '{' field-pat ( ';' field-pat )* ';'? '}'
array-pat := '[' ']' | '[' pat ( ';' pat )* ';'? ']'
atomic-pat := '_' | const-pat | long-ident | array-pat | record-pat | 'struct' '(' pat ( ',' pat )+ ')' | '(' pat ')'
pat-app := long-ident '(' field-pat ( ';' field-pat )* ';'? ')' | long-ident atomic-pat+ | atomic-pat
pat-cons := pat-app ( '::' pat-cons )?
pat-tuple := pat-cons ( ',' pat-cons )*
pat-and := pat-tuple ( '&' pat-tuple )*
pat-or := pat-and ( '|' pat-and )*
pat := pat-or ( 'as' ident )? ( ':' type )?
```

<a id="term.irrefutable"></a>
### 7.12.2 irrefutable

**[7.12.2/1]** Said of a [pattern](#term.pattern) at a [static type](06-types.md#term.type.static): every [value](#term.value) of that type matches it. A pattern that is not irrefutable is called refutable.

### 7.12.3 Rules

<a id="rule.pattern.wildcard.matches"></a>
**[7.12.3/1]** The implementation SHALL NOT [demand](#term.demand) a [value](#term.value) in order to match it against a [wildcard pattern](#term.pattern.wildcard). *(Set 0042)*

<a id="rule.pattern.variable.binds"></a>
**[7.12.3/2]** Where an expression `e` is matched against the [variable pattern](#term.pattern.variable) `x`, the implementation SHALL make `x` stand for `e` as the name of a [definition expression](#term.expression.definition) `let x = e` does, without [demanding](#term.demand) its [value](#term.value). *(Set 0042)*

<a id="rule.pattern.constant.matches"></a>
**[7.12.3/3]** To match against a [constant pattern](#term.pattern.constant), the implementation SHALL [demand](#term.demand) the [value](#term.value) matched, and take it to match where it is equal to the constant. *(Set 0042)*

<a id="rule.pattern.tuple.matches"></a>
**[7.12.3/4]** To match against the [tuple pattern](#term.pattern.tuple) `p1, …, pn`, the implementation SHALL match each element of the tuple against the pattern in the same place, in the order written, stop at the first that does not match, and take the tuple to match where every element does. *(Set 0042)*

<a id="rule.pattern.as.matches"></a>
**[7.12.3/5]** To match against the [as pattern](#term.pattern.as) `p as x`, the implementation SHALL match against `p`, and where that matches make `x` stand for what was matched, as a [variable pattern](#term.pattern.variable) does. *(Set 0042)*

<a id="rule.pattern.or.matches"></a>
**[7.12.3/6]** To match against the [or pattern](#term.pattern.or) `p1 | p2`, the implementation SHALL match against `p1`, and only where that does not match, against `p2`. *(Set 0042)*

<a id="rule.pattern.and.matches"></a>
**[7.12.3/7]** To match against the [and pattern](#term.pattern.and) `p1 & p2`, the implementation SHALL match against `p1`, and only where that matches, against `p2`, and take it to match where both do. *(Set 0042)*

<a id="rule.pattern.annotated.matches"></a>
**[7.12.3/8]** To match against the [annotated pattern](#term.pattern.annotated) `p : T`, the implementation SHALL match against `p`. *(Set 0042)*

<a id="rule.pattern.name-type"></a>
**[7.12.3/9]** The implementation SHALL give a name bound by a [variable pattern](#term.pattern.variable) or an [as pattern](#term.pattern.as) the [static type](06-types.md#term.type.static) of what it is matched against. *(Set 0042)*

<a id="rule.pattern.constant.type"></a>
> **[7.12.3/10]** [`CLEF3049`](diagnostics-catalog.md#CLEF3049) A program SHALL NOT match a [constant pattern](#term.pattern.constant) against something whose [static type](06-types.md#term.type.static) is not the type of the constant. *(Set 0042)*

<a id="rule.pattern.tuple.type"></a>
> **[7.12.3/11]** [`CLEF3049`](diagnostics-catalog.md#CLEF3049) A program SHALL NOT match a [tuple pattern](#term.pattern.tuple) `p1, …, pn` against something whose [static type](06-types.md#term.type.static) is not a [tuple type](06-types.md#term.type.static.tuple) of n elements. *(Set 0042)*

<a id="rule.pattern.annotated.type"></a>
> **[7.12.3/12]** [`CLEF3049`](diagnostics-catalog.md#CLEF3049) A program SHALL NOT match an [annotated pattern](#term.pattern.annotated) `p : T` against something whose [static type](06-types.md#term.type.static) is not `T`. *(Set 0042)*

<a id="rule.pattern.name-once"></a>
> **[7.12.3/13]** [`CLEF4039`](diagnostics-catalog.md#CLEF4039) A program SHALL NOT bind one name twice in a [pattern](#term.pattern), other than once in each alternative of an [or pattern](#term.pattern.or). *(Set 0042)*
> *Diagnostic `CLEF4039` (`diag.pattern.names`):* A pattern binds one name twice, or the alternatives of an or pattern do not bind the same names.

<a id="rule.pattern.or.same-names"></a>
> **[7.12.3/14]** [`CLEF4039`](diagnostics-catalog.md#CLEF4039) A program SHALL NOT write an [or pattern](#term.pattern.or) whose two alternatives do not bind the same names with the same [static types](06-types.md#term.type.static). *(Set 0042)*
> *Diagnostic `CLEF4039` (`diag.pattern.names`):* A pattern binds one name twice, or the alternatives of an or pattern do not bind the same names.

<a id="rule.definition.pattern-irrefutable"></a>
> **[7.12.3/15]** [`CLEF4040`](diagnostics-catalog.md#CLEF4040) A program SHALL NOT write a [definition expression](#term.expression.definition) whose [pattern](#term.pattern) is not [irrefutable](#term.irrefutable). *(Set 0042)*
> *Diagnostic `CLEF4040` (`diag.pattern.refutable`):* A pattern that some value does not match is written where there is no other arm.

<a id="rule.function.pattern-irrefutable"></a>
> **[7.12.3/16]** [`CLEF4040`](diagnostics-catalog.md#CLEF4040) A program SHALL NOT write a [function expression](#term.expression.function) with a parameter [pattern](#term.pattern) that is not [irrefutable](#term.irrefutable). *(Set 0042)*
> *Diagnostic `CLEF4040` (`diag.pattern.refutable`):* A pattern that some value does not match is written where there is no other arm.

<a id="rule.pattern.constant.negative"></a>
**[7.12.3/17]** The implementation SHALL read a `-` written directly before a [numeric literal](05-lexical-structure.md#term.lexical-element.token.literal.numeric) in a [pattern](#term.pattern) as a [constant pattern](#term.pattern.constant) whose constant is the [negation](#term.arithmetic.negation) of the literal. *(Set 0102)*

<a id="rule.active-pattern.single-case"></a>
**[7.12.3/18]** Where a single-case [active pattern](#term.pattern.active) `(|C|) inp` is matched against a value `v`, the implementation SHALL apply the function to `v` and match any inner [pattern](#term.pattern) against the result; the active pattern itself always matches. *(Set 0141)*

<a id="rule.active-pattern.partial"></a>
**[7.12.3/19]** Where a partial [active pattern](#term.pattern.active) `(|C|_|) inp` returns an `Option` value, the implementation SHALL take the pattern to match where the result is `Some u` (matching any inner [pattern](#term.pattern) against `u`), and not to match where the result is `None`. *(Set 0141)*

<a id="rule.active-pattern.multi-case"></a>
**[7.12.3/20]** Where a multi-case [active pattern](#term.pattern.active) `(|C1|...|Cn|) inp` (`n >= 2`) is matched against a value `v`, the implementation SHALL take `Ci` to match where applying the function to `v` gives case `Ci` (matching any inner [pattern](#term.pattern) against its payload), and not to match where it gives another case. *(Set 0141)*

<a id="rule.active-pattern.parameterized"></a>
**[7.12.3/21]** Where a single-case or partial [active pattern](#term.pattern.active) takes additional parameters before the matched input, the implementation SHALL pass the expressions written after its case name in the [pattern](#term.pattern) as those arguments in order, followed by the value being matched. *(Set 0141)*

<a id="rule.active-pattern.multi-case-exhaustive"></a>
**[7.12.3/22]** The implementation SHALL treat a [match expression](#term.expression.match) whose arms cover every case of one multi-case [active pattern](#term.pattern.active) (each with patterns covering that case's payload) as covering every value of the matched type. *(Set 0141)*

<a id="rule.active-pattern.no-multi-case-partial"></a>
> **[7.12.3/23]** [`CLEF4041`](diagnostics-catalog.md#CLEF4041) A program SHALL NOT define an [active pattern](#term.pattern.active) with more than one case name that also ends with `_`. *(Set 0141)*
> *Diagnostic `CLEF4041` (`diag.active-pattern.multi-case-partial`):* An active pattern defines more than one case and also ends with `_`.

<a id="rule.active-pattern.must-be-pure"></a>
> **[7.12.3/24]** [`CLEF4042`](diagnostics-catalog.md#CLEF4042) A program SHALL NOT define an [active pattern](#term.pattern.active) whose body is not [pure](#term.pure). *(Set 0141)*
> *Diagnostic `CLEF4042` (`diag.active-pattern.not-pure`):* The body of an active pattern function is not pure.

<a id="rule.pattern.attributes-parameters-only"></a>
> **[7.12.3/25]** [`CLEF4043`](diagnostics-catalog.md#CLEF4043) A program SHALL NOT attach attributes (`[<Attr>]`) to a [pattern](#term.pattern) outside a [function](#term.expression.function) or `val` extern parameter position. *(Set 0189)*
> *Diagnostic `CLEF4043` (`diag.pattern.attribute-not-allowed`):* An attribute (`[<Attr>]`) is attached to a pattern outside a function or extern parameter position.

<a id="sec.expressions.exhaustive"></a>
## 7.13 Exhaustive matches

What is asked of a match expression that may select no arm.

<a id="term.exhaustive"></a>
### 7.13.1 exhaustive

**[7.13.1/1]** Said of a [match expression](#term.expression.match): every [value](#term.value) of the [static type](06-types.md#term.type.static) of the matched expression matches the [pattern](#term.pattern) of an [arm](#term.arm) that has no [pattern guard](#term.pattern-guard).

### 7.13.2 Rules

<a id="rule.match.partial-unless-exhaustive"></a>
**[7.13.2/1]** The implementation SHALL treat a [match expression](#term.expression.match) that is not [exhaustive](#term.exhaustive) as a [partial](#term.partial) operation, which gives a [value](#term.value) where an [arm](#term.arm) is selected. *(Set 0043)*

<a id="rule.match.required"></a>
**[7.13.2/2]** The implementation SHALL enforce the [obligation](03-operation-placement.md#term.obligation) of a [match expression](#term.expression.match) that is not [exhaustive](#term.exhaustive) as a [required proof](03-operation-placement.md#term.enforcement.static.required). *(Set 0043)*

<a id="rule.function.arms"></a>
**[7.13.2/3]** The implementation SHALL treat `function | p1 -> b1 | … | pn -> bn` as the [function expression](#term.expression.function) `fun x -> match x with | p1 -> b1 | … | pn -> bn`, where `x` is a name the program cannot write. *(Set 0043)*

<a id="sec.expressions.operators"></a>
## 7.14 Operators and arithmetic

What an expression written with an operator is, and the arithmetic operations and comparisons on numbers.

<a id="term.arithmetic"></a>
### 7.14.1 arithmetic operation

**[7.14.1/1]** An operation on numbers of one [numeric kind](06-types.md#term.numeric-kind) that gives a number of that kind. Each is written with an [operator](05-lexical-structure.md#term.lexical-element.token.operator). The exponent of a power (set 98) may be of the integer kind whatever the kind of its base.

<a id="rule.arithmetic.demand"></a>
**[7.14.1/2]** Where the [value](#term.value) of an [arithmetic operation](#term.arithmetic) or a [comparison](#term.comparison) is [demanded](#term.demand), the implementation SHALL demand its left operand and then its right. *(Set 0044)*

<a id="rule.arithmetic.additive-type"></a>
**[7.14.1/3]** The two operands of an [addition](#term.arithmetic.addition), a [subtraction](#term.arithmetic.subtraction) or a [remainder](#term.arithmetic.remainder) are required to have one [numeric type](06-types.md#term.type.static.numeric), and the implementation SHALL give the result that type. *(Set 0044)*

<a id="rule.arithmetic.multiplicative-type"></a>
**[7.14.1/4]** The two operands of a [multiplication](#term.arithmetic.multiplication) or a [division](#term.arithmetic.division) are required to have one [numeric kind](06-types.md#term.numeric-kind), and the implementation SHALL give the result that kind, with the product of their [measures](06-types.md#term.measure) for a multiplication and the quotient for a division. *(Set 0044)*

<a id="rule.arithmetic.integer-exact"></a>
**[7.14.1/5]** The implementation SHALL give an addition, a subtraction, a multiplication or a negation of the [integer kind](06-types.md#term.numeric-kind.integer) the [value](#term.value) that the operation has on the whole numbers. *(when [integer kind](06-types.md#term.numeric-kind.integer); Set 0044)*

<a id="rule.arithmetic.real-rounded"></a>
**[7.14.1/6]** The implementation SHALL give an [arithmetic operation](#term.arithmetic) of the [real kind](06-types.md#term.numeric-kind.real) the value that the operation has on the real numbers, rounded to a value that the [representation](06-types.md#term.representation) chosen for the result holds. *(when [real kind](06-types.md#term.numeric-kind.real); Set 0047)*

<a id="rule.arithmetic.not-fused"></a>
**[7.14.1/7]** Where the result of one [arithmetic operation](#term.arithmetic) of the [real kind](06-types.md#term.numeric-kind.real) is an operand of another, the implementation SHALL NOT give the two together a [value](#term.value) other than the one that rounding each of them gives, except in a [real constant expression](#term.expression.real-constant). *(when [real kind](06-types.md#term.numeric-kind.real); Set 0108)*

<a id="term.arithmetic.addition"></a>
### 7.14.2 addition

**[7.14.2/1]** The [arithmetic operation](#term.arithmetic) `a + b`. *(kind of [arithmetic operation](#term.arithmetic))*

<a id="term.arithmetic.subtraction"></a>
### 7.14.3 subtraction

**[7.14.3/1]** The [arithmetic operation](#term.arithmetic) `a - b`. *(kind of [arithmetic operation](#term.arithmetic))*

<a id="term.arithmetic.multiplication"></a>
### 7.14.4 multiplication

**[7.14.4/1]** The [arithmetic operation](#term.arithmetic) `a * b`. *(kind of [arithmetic operation](#term.arithmetic))*

<a id="term.arithmetic.division"></a>
### 7.14.5 division

**[7.14.5/1]** The [arithmetic operation](#term.arithmetic) `a / b`. It is [partial](#term.partial): it gives a [value](#term.value) where `b` is not zero. *(kind of [arithmetic operation](#term.arithmetic))*

<a id="rule.division.integer-value"></a>
**[7.14.5/2]** Where `b` is not zero, the implementation SHALL give the [division](#term.arithmetic.division) `a / b` of the [integer kind](06-types.md#term.numeric-kind.integer) the quotient of `a` by `b` with its fraction dropped. *(when [integer kind](06-types.md#term.numeric-kind.integer); Set 0044)*

<a id="rule.division.required"></a>
**[7.14.5/3]** The implementation SHALL enforce the [obligation](03-operation-placement.md#term.obligation) of a [division](#term.arithmetic.division) and of a [remainder](#term.arithmetic.remainder) as a [required proof](03-operation-placement.md#term.enforcement.static.required). *(Set 0044)*

<a id="term.arithmetic.remainder"></a>
### 7.14.6 remainder

**[7.14.6/1]** The [arithmetic operation](#term.arithmetic) `a % b`. It is [partial](#term.partial): it gives a [value](#term.value) where `b` is not zero. *(kind of [arithmetic operation](#term.arithmetic))*

<a id="rule.remainder.integer-value"></a>
**[7.14.6/2]** Where `b` is not zero, the implementation SHALL give the [remainder](#term.arithmetic.remainder) `a % b` of the [integer kind](06-types.md#term.numeric-kind.integer) the value of `a - (a / b) * b`. *(when [integer kind](06-types.md#term.numeric-kind.integer); Set 0044)*

<a id="rule.remainder.real-value"></a>
**[7.14.6/3]** Where `b` is not zero, the implementation SHALL give the [remainder](#term.arithmetic.remainder) `a % b` of the [real kind](06-types.md#term.numeric-kind.real) the value of `a - q * b` on the real numbers, where `q` is the quotient of `a` by `b` with its fraction dropped, rounded to a value that the [representation](06-types.md#term.representation) chosen for the result holds. *(when [real kind](06-types.md#term.numeric-kind.real); Set 0086)*

<a id="term.arithmetic.negation"></a>
### 7.14.7 negation

**[7.14.7/1]** The [arithmetic operation](#term.arithmetic) `-a`. *(kind of [arithmetic operation](#term.arithmetic))*

<a id="rule.arithmetic.negation-type"></a>
**[7.14.7/2]** The implementation SHALL give a [negation](#term.arithmetic.negation) the [numeric type](06-types.md#term.type.static.numeric) of its operand. *(Set 0044)*

<a id="rule.abs.supplied"></a>
**[7.14.7/3]** The implementation SHALL supply the function `abs`, which gives the absolute value of a number. *(Set 0089)*

<a id="rule.abs.type"></a>
**[7.14.7/4]** The argument of `abs` is required to have a [numeric type](06-types.md#term.type.static.numeric), and the implementation SHALL give the result that type. *(Set 0089)*

<a id="rule.abs.value"></a>
**[7.14.7/5]** The implementation SHALL give `abs a` the [value](#term.value) of `a` where `a >= 0` is `true`, and the value of the [negation](#term.arithmetic.negation) `-a` otherwise. *(Set 0089)*

<a id="rule.minus.negation-where"></a>
**[7.14.7/6]** The implementation SHALL read a `-` as the operator of a [negation](#term.arithmetic.negation) where no operand stands before it, and where an operand stands before it, white space separates the two, and the `-` is written directly before what follows it; and as the operator of a [subtraction](#term.arithmetic.subtraction) in every other place. *(Set 0102)*

<a id="rule.minus.argument-operand"></a>
**[7.14.7/7]** Where a [negation](#term.arithmetic.negation) is written after an operand, the implementation SHALL take as its operand the one name, literal or expression in parentheses that directly follows the `-`, and read the negation as an argument of an [application](#term.expression.application) of the operand before it. *(Set 0102)*

<a id="term.arithmetic.power"></a>
### 7.14.8 power

**[7.14.8/1]** The [arithmetic operation](#term.arithmetic) `a ** b`, where `a` is the base and `b` the exponent. It is [partial](#term.partial): with an exponent of the [integer kind](06-types.md#term.numeric-kind.integer) it gives a [value](#term.value) where `b` is not negative; with an exponent of the [real kind](06-types.md#term.numeric-kind.real) it gives a value where `a` is greater than zero, or `a` is zero and `b` is not negative. *(kind of [arithmetic operation](#term.arithmetic))*

<a id="rule.power.type"></a>
**[7.14.8/2]** The operands of a [power](#term.arithmetic.power) `a ** b` are required to be either an `a` of a [numeric type](06-types.md#term.type.static.numeric) and a `b` of the [integer kind](06-types.md#term.numeric-kind.integer), or an `a` and a `b` both of the [real kind](06-types.md#term.numeric-kind.real), and the implementation SHALL give the result the [numeric kind](06-types.md#term.numeric-kind) of `a`. *(Set 0098)*

<a id="rule.power.measure"></a>
**[7.14.8/3]** The exponent of a [power](#term.arithmetic.power) `a ** b` is required to have the [measure](06-types.md#term.measure) `1`, and the implementation SHALL give the result the measure `1` where `a` has the measure `1`, and otherwise the measure of `a` to the power of the value of `b`. *(Set 0098)*

<a id="rule.power.measure-needs-constant"></a>
> **[7.14.8/4]** [`CLEF4032`](diagnostics-catalog.md#CLEF4032) A program SHALL NOT write a [power](#term.arithmetic.power) `a ** b` in which `a` has a [measure](06-types.md#term.measure) other than `1`, unless `b` is a [constant expression](#term.expression.constant) of the [integer kind](06-types.md#term.numeric-kind.integer). *(Set 0098)*
> *Diagnostic `CLEF4032` (`diag.power.measure-needs-constant`):* The base of a power has a measure other than `1`, and its exponent is not one whose value is known when the program is compiled.

<a id="rule.power.integer-exponent-value"></a>
**[7.14.8/5]** Where `b` is of the [integer kind](06-types.md#term.numeric-kind.integer) and is not negative, the implementation SHALL give the [power](#term.arithmetic.power) `a ** b` the [value](#term.value) of the product of `b` operands that are each `a`, which is `1` where `b` is `0`: on the whole numbers where `a` is of the integer kind, and on the real numbers, rounded to a value that the [representation](06-types.md#term.representation) chosen for the result holds, where `a` is of the [real kind](06-types.md#term.numeric-kind.real). *(when [integer kind](06-types.md#term.numeric-kind.integer); Set 0098)*

<a id="rule.power.real-exponent-value"></a>
**[7.14.8/6]** Where `b` is of the [real kind](06-types.md#term.numeric-kind.real) and the [power](#term.arithmetic.power) `a ** b` has a [value](#term.value), the implementation SHALL give it the value of `a` to the power `b` on the real numbers, which is `1` where `b` is zero, rounded to a value that the [representation](06-types.md#term.representation) chosen for the result holds. *(when [real kind](06-types.md#term.numeric-kind.real); Set 0098)*

<a id="rule.power.required"></a>
**[7.14.8/7]** The implementation SHALL enforce the [obligation](03-operation-placement.md#term.obligation) of a [power](#term.arithmetic.power) as a [required proof](03-operation-placement.md#term.enforcement.static.required). *(Set 0098)*

<a id="rule.power.measure-real-constant"></a>
> **[7.14.8/8]** A program MAY write a [power](#term.arithmetic.power) `a ** b` in which `a` has a [measure](06-types.md#term.measure) other than `1`, where `b` is a [real constant expression](#term.expression.real-constant) in which the name `pi` occurs nowhere, neither in it nor in the defining expression of a [literal definition](#term.literal-definition) it names. *(exception to [`rule.power.measure-needs-constant`](#rule.power.measure-needs-constant); Set 0126)*

<a id="rule.power.measure-exact-exponent"></a>
**[7.14.8/9]** Where the exponent of a [power](#term.arithmetic.power) on a base with a [measure](06-types.md#term.measure) other than `1` is a [real constant expression](#term.expression.real-constant), the implementation SHALL take, as the exponent of the measure of the result, the [value](#term.value) that the exponent of the power has on the real numbers, with no rounding. *(Set 0126)*

<a id="rule.power.measure-exponent-has-value"></a>
> **[7.14.8/10]** [`CLEF4035`](diagnostics-catalog.md#CLEF4035) A program SHALL NOT write a [power](#term.arithmetic.power) `a ** b` in which `a` has a [measure](06-types.md#term.measure) other than `1` and `b` is a [constant expression](#term.expression.constant) that has no [value](#term.value). *(Set 0134)*
> *Diagnostic `CLEF4035` (`diag.power.measure-exponent-no-value`):* The exponent of a power on a base with a measure other than `1` is a constant expression that has no value.

<a id="rule.power.zero-to-zero"></a>
**[7.14.8/11]** The implementation SHALL evaluate the [power](#term.arithmetic.power) `a ** b` where both `a` and `b` are zero to `1` on the [integer kind](06-types.md#term.numeric-kind.integer) (`0 ** 0 = 1`) and to `1.0` on the [real kind](06-types.md#term.numeric-kind.real) (`0.0 ** 0.0 = 1.0`, `0.0 ** 0 = 1.0`), matching IEEE 754 `pow(0, 0) = 1` and the empty-product convention. *(Set 0200)*

<a id="term.comparison"></a>
### 7.14.9 comparison

**[7.14.9/1]** An operation on two [values](#term.value) of one [static type](06-types.md#term.type.static) that gives a Boolean: `a = b`, `a <> b`, `a < b`, `a <= b`, `a > b`, `a >= b`.

<a id="rule.comparison.type"></a>
**[7.14.9/2]** The two operands of a [comparison](#term.comparison) are required to have one [static type](06-types.md#term.type.static), and the implementation SHALL give the result the [Boolean type](06-types.md#term.type.static.boolean). *(Set 0044)*

<a id="rule.comparison.integer-value"></a>
**[7.14.9/3]** The implementation SHALL give a [comparison](#term.comparison) of the [integer kind](06-types.md#term.numeric-kind.integer) the [value](#term.value) that the comparison has on the whole numbers. *(when [integer kind](06-types.md#term.numeric-kind.integer); Set 0044)*

<a id="rule.comparison.real-value"></a>
**[7.14.9/4]** The implementation SHALL give a [comparison](#term.comparison) of the [real kind](06-types.md#term.numeric-kind.real) the [value](#term.value) that the comparison has on the real numbers. *(when [real kind](06-types.md#term.numeric-kind.real); Set 0047)*

<a id="term.comparison.equality"></a>
### 7.14.10 equality

**[7.14.10/1]** The [comparisons](#term.comparison) `a = b` and `a <> b`. `a <> b` is `true` where, and only where, `a = b` is `false`. *(kind of [comparison](#term.comparison))*

<a id="term.comparison.ordering"></a>
### 7.14.11 ordering

**[7.14.11/1]** The [comparisons](#term.comparison) `a < b`, `a <= b`, `a > b` and `a >= b`. The last three are given by the first and by [equality](#term.comparison.equality): `a <= b` is `true` where `a < b` or `a = b` is, `a > b` where `b < a` is, and `a >= b` where `b <= a` is. *(kind of [comparison](#term.comparison))*

<a id="term.precedence"></a>
### 7.14.12 precedence

**[7.14.12/1]** The standing of an [operator](05-lexical-structure.md#term.lexical-element.token.operator) that decides, where an operand stands between two operators, which of them takes it: the one of higher precedence. It is said to bind tighter.

<a id="rule.precedence.application"></a>
**[7.14.12/2]** The implementation SHALL give an [application](#term.expression.application) `f a` a higher [precedence](#term.precedence) than every operator. *(Set 0099)*

<a id="rule.precedence.power"></a>
**[7.14.12/3]** The implementation SHALL give `**`, the operator of a [power](#term.arithmetic.power), a higher [precedence](#term.precedence) than every other operator, including a prefix operator to its left, and read it as right-[associative](#term.associativity). *(Set 0099)*

<a id="rule.precedence.prefix"></a>
**[7.14.12/4]** The implementation SHALL give the prefix operators, `-` of a [negation](#term.arithmetic.negation) and `~~~` of a [complement](#term.bitwise.complement), a [precedence](#term.precedence) lower than that of `**` and higher than that of `*`, `/` and `%`. *(Set 0099)*

<a id="rule.precedence.multiplicative"></a>
**[7.14.12/5]** The implementation SHALL give `*`, `/` and `%` one [precedence](#term.precedence), higher than that of `+` and `-`, and read them as left-[associative](#term.associativity). *(Set 0099)*

<a id="rule.precedence.additive"></a>
**[7.14.12/6]** The implementation SHALL give `+` and `-`, written between two operands, one [precedence](#term.precedence), higher than that of `<<<` and `>>>`, and read them as left-[associative](#term.associativity). *(Set 0099)*

<a id="rule.precedence.shift"></a>
**[7.14.12/7]** The implementation SHALL give `<<<` and `>>>`, the operators of a [shift](#term.bitwise.shift), one [precedence](#term.precedence), higher than that of `&&&`, and read them as left-[associative](#term.associativity). *(Set 0099)*

<a id="rule.precedence.bitwise-and"></a>
**[7.14.12/8]** The implementation SHALL give `&&&` a [precedence](#term.precedence) higher than that of `^^^`, and read it as left-[associative](#term.associativity). *(Set 0099)*

<a id="rule.precedence.bitwise-exclusive-or"></a>
**[7.14.12/9]** The implementation SHALL give `^^^` a [precedence](#term.precedence) higher than that of `|||`, and read it as left-[associative](#term.associativity). *(Set 0099)*

<a id="rule.precedence.bitwise-or"></a>
**[7.14.12/10]** The implementation SHALL give `|||` a [precedence](#term.precedence) higher than that of `::`, and read it as left-[associative](#term.associativity). *(Set 0099)*

<a id="rule.precedence.cons"></a>
**[7.14.12/11]** The implementation SHALL give `::` a [precedence](#term.precedence) higher than that of the operators of a [comparison](#term.comparison). *(Set 0099)*

<a id="rule.precedence.comparison"></a>
**[7.14.12/12]** The implementation SHALL give `=`, `<>`, `<`, `>`, `<=` and `>=`, the operators of a [comparison](#term.comparison), one [precedence](#term.precedence), higher than that of `&&`, and read them as left-[associative](#term.associativity). *(Set 0099)*

<a id="rule.precedence.shortcut-and"></a>
**[7.14.12/13]** The implementation SHALL give `&&` a [precedence](#term.precedence) higher than that of `||`, and read it as left-[associative](#term.associativity). *(Set 0099)*

<a id="rule.precedence.by-first-character"></a>
**[7.14.12/14]** The implementation SHALL give an [operator](05-lexical-structure.md#term.lexical-element.token.operator) that is written between two operands and that no other rule of this section places the [precedence](#term.precedence) and [associativity](#term.associativity) that its first characters decide: those of `**` where it begins with `**`; otherwise those of `*` where it begins with `*`, `/` or `%`; those of `+` where it begins with `+` or `-`; where it begins with `^`, a precedence lower than that of `::` and higher than that of a [comparison](#term.comparison), read as right-associative; and those of a comparison where it begins with `=`, `<`, `>`, `|` or `&`. *(Set 0099)*

<a id="rule.precedence.shortcut-or"></a>
**[7.14.12/15]** The implementation SHALL give `||` the lowest [precedence](#term.precedence) of the operators, and read it as left-[associative](#term.associativity). *(Set 0099)*

<a id="rule.precedence.ref-assign"></a>
**[7.14.12/16]** The implementation SHALL give the ref-cell assignment operator `:=` the same [precedence](#term.precedence) as `<-` (looser than `,` and `||`, tighter than `;`), parsing `r := e1, e2` as `r := (e1, e2)`. *(Set 0238)*

<a id="term.associativity"></a>
### 7.14.13 associativity

**[7.14.13/1]** For operators of one [precedence](#term.precedence), the side on which they group. Left-associative: `a - b - c` is `(a - b) - c`. Right-associative: `a ** b ** c` is `a ** (b ** c)`.

<a id="term.operator-definition"></a>
### 7.14.14 operator definition

**[7.14.14/1]** A definition whose name is an [operator](05-lexical-structure.md#term.lexical-element.token.operator) in parentheses: `let (+++) a b = e`. It defines the function that the operator names.

<a id="rule.operator-definition.first-character"></a>
> **[7.14.14/2]** [`CLEF4033`](diagnostics-catalog.md#CLEF4033) A program SHALL NOT write an [operator definition](#term.operator-definition) of an operator whose first character is not one of `*`, `/`, `%`, `+`, `-`, `^`, `=`, `<`, `>`, `|` and `&`. *(Set 0100)*
> *Diagnostic `CLEF4033` (`diag.operator-definition.first-character`):* An operator definition names an operator that does not begin with `*`, `/`, `%`, `+`, `-`, `^`, `=`, `<`, `>`, `|` or `&`.

<a id="rule.operator-definition.not-language-operator"></a>
> **[7.14.14/3]** [`CLEF4034`](diagnostics-catalog.md#CLEF4034) A program SHALL NOT write an [operator definition](#term.operator-definition) of `+`, `-`, `*`, `/`, `%`, `**`, `=`, `<>`, `<`, `>`, `<=`, `>=`, `&&&`, `|||`, `^^^`, `<<<`, `>>>`, `&&` or `||`. *(Set 0100)*
> *Diagnostic `CLEF4034` (`diag.operator-definition.language-operator`):* An operator definition names an operator that the language defines.

<a id="rule.prefix-operator-definition.allowed"></a>
> **[7.14.14/4]** A program MAY write an [operator definition](#term.operator-definition) for a unary prefix [operator](05-lexical-structure.md#term.lexical-element.token.operator) whose spelling begins with `!` (other than `!` and `!=`) or consists of two or more `~` characters (other than `~~~`). *(exception to [`rule.operator-definition.first-character`](#rule.operator-definition.first-character); Set 0158)*

<a id="rule.prefix-operator.is-application"></a>
**[7.14.14/5]** Where a program defines a prefix [operator](05-lexical-structure.md#term.lexical-element.token.operator) `op`, the implementation SHALL treat `op e` as the [application](#term.expression.application) `(op) e`. *(Set 0158)*

<a id="rule.prefix-operator.precedence"></a>
**[7.14.14/6]** The implementation SHALL bind a prefix [operator](05-lexical-structure.md#term.lexical-element.token.operator) tighter than every binary operator and tighter than function [application](#term.expression.application) when written adjacent to its operand (`f op e` parses as `f ((op) e)`). *(Set 0158)*

<a id="term.elementary-function"></a>
### 7.14.15 elementary function

**[7.14.15/1]** One of twenty functions on numbers of the [real kind](06-types.md#term.numeric-kind.real) that the implementation supplies: `exp`, `log`, `log10`, `sin`, `cos`, `tan`, `asin`, `acos`, `atan`, `atan2`, `sinh`, `cosh` and `tanh`, `sinPi`, `cosPi` and `tanPi` (set 106), and `asinPi`, `acosPi`, `atanPi` and `atan2Pi` (set 143).

<a id="rule.elementary.supplied"></a>
**[7.14.15/2]** The implementation SHALL supply the thirteen [elementary functions](#term.elementary-function) of this set, on numbers of the [real kind](06-types.md#term.numeric-kind.real). *(Set 0104)*

<a id="rule.elementary.type"></a>
**[7.14.15/3]** The argument of an [elementary function](#term.elementary-function) other than `atan2` is required to have the [numeric type](06-types.md#term.type.static.numeric) of the [real kind](06-types.md#term.numeric-kind.real) with the [measure](06-types.md#term.measure) `1`, and the implementation SHALL give the result that type. *(Set 0104)*

<a id="rule.elementary.required"></a>
**[7.14.15/4]** The implementation SHALL enforce the [obligation](03-operation-placement.md#term.obligation) of an [elementary function](#term.elementary-function) that is [partial](#term.partial) as a [required proof](03-operation-placement.md#term.enforcement.static.required). *(Set 0104)*

<a id="term.elementary-function.exponential"></a>
### 7.14.16 exponential function

**[7.14.16/1]** One of `exp`, `log` and `log10`: the exponential, the natural logarithm, and the logarithm to the base ten. *(kind of [elementary function](#term.elementary-function))*

<a id="rule.elementary.exponential-value"></a>
**[7.14.16/2]** The implementation SHALL give an [exponential function](#term.elementary-function.exponential) its [value](#term.value) on the real numbers, rounded to a value that the [representation](06-types.md#term.representation) chosen for the result holds: for `exp a`, the number e to the power `a`; for `log a`, the power to which e is raised to give `a`; for `log10 a`, the power to which ten is raised to give `a`. *(Set 0104)*

<a id="term.elementary-function.trigonometric"></a>
### 7.14.17 trigonometric function

**[7.14.17/1]** One of `sin`, `cos` and `tan`. Its argument is an angle in radians. *(kind of [elementary function](#term.elementary-function))*

<a id="rule.elementary.trigonometric-value"></a>
**[7.14.17/2]** The implementation SHALL give `sin a`, `cos a` and `tan a` the sine, the cosine and the tangent of the angle of `a` radians, each a [trigonometric function](#term.elementary-function.trigonometric), rounded to a value that the [representation](06-types.md#term.representation) chosen for the result holds. *(Set 0104)*

<a id="rule.elementary.tan.total-on-representations"></a>
**[7.14.17/3]** On representable finite [values](#term.value) of the [real kind](06-types.md#term.numeric-kind.real) at run time, the implementation SHALL treat `tan` as a total operation requiring no pole proof. *(Set 0185)*

<a id="term.elementary-function.inverse-trigonometric"></a>
### 7.14.18 inverse trigonometric function

**[7.14.18/1]** One of `asin`, `acos`, `atan` and `atan2`. Its result is an angle in radians. *(kind of [elementary function](#term.elementary-function))*

<a id="rule.elementary.atan2-type"></a>
**[7.14.18/2]** The two arguments of `atan2` are required to have one [numeric type](06-types.md#term.type.static.numeric) of the [real kind](06-types.md#term.numeric-kind.real), and the implementation SHALL give the result the numeric type of the real kind with the [measure](06-types.md#term.measure) `1`. *(Set 0104)*

<a id="rule.elementary.inverse-value"></a>
**[7.14.18/3]** The implementation SHALL give an [inverse trigonometric function](#term.elementary-function.inverse-trigonometric) an angle in radians, rounded to a value that the [representation](06-types.md#term.representation) chosen for the result holds: for `asin a`, the angle from -π/2 to π/2 whose sine is `a`; for `acos a`, the angle from 0 to π whose cosine is `a`; for `atan a`, the angle between -π/2 and π/2 whose tangent is `a`; and for `atan2 y x`, the angle, greater than -π and at most π, from the positive x axis to the point `(x, y)`. *(Set 0104)*

<a id="term.elementary-function.hyperbolic"></a>
### 7.14.19 hyperbolic function

**[7.14.19/1]** One of `sinh`, `cosh` and `tanh`. *(kind of [elementary function](#term.elementary-function))*

<a id="rule.elementary.hyperbolic-value"></a>
**[7.14.19/2]** The implementation SHALL give `sinh a`, `cosh a` and `tanh a` the hyperbolic sine, cosine and tangent of `a`, each a [hyperbolic function](#term.elementary-function.hyperbolic), rounded to a value that the [representation](06-types.md#term.representation) chosen for the result holds. *(Set 0104)*

<a id="term.elementary-function.half-turn"></a>
### 7.14.20 half-turn function

**[7.14.20/1]** One of `sinPi`, `cosPi` and `tanPi`: the sine, the cosine and the tangent of an angle that is given in half turns, so that `1.0` is the angle π radians. *(kind of [elementary function](#term.elementary-function))*

<a id="rule.half-turn.supplied"></a>
**[7.14.20/2]** The implementation SHALL supply the three [half-turn functions](#term.elementary-function.half-turn), on numbers of the [real kind](06-types.md#term.numeric-kind.real). *(Set 0106)*

<a id="rule.half-turn.type"></a>
**[7.14.20/3]** The argument of a [half-turn function](#term.elementary-function.half-turn) is required to have the [numeric type](06-types.md#term.type.static.numeric) of the [real kind](06-types.md#term.numeric-kind.real) with the [measure](06-types.md#term.measure) `1`, and the implementation SHALL give the result that type. *(Set 0106)*

<a id="rule.half-turn.value"></a>
**[7.14.20/4]** The implementation SHALL give `sinPi a`, `cosPi a` and `tanPi a`, each a [half-turn function](#term.elementary-function.half-turn), the sine, the cosine and the tangent of the angle of π times `a` radians, computed on the real numbers from the [value](#term.value) of `a`, and rounded once, to a value that the [representation](06-types.md#term.representation) chosen for the result holds. *(Set 0106)*

<a id="term.elementary-function.inverse-half-turn"></a>
### 7.14.21 inverse half-turn function

**[7.14.21/1]** One of `asinPi`, `acosPi`, `atanPi` and `atan2Pi`: the inverse sine, cosine and tangent giving an angle in half turns, so that `1.0` is the angle π radians. *(kind of [elementary function](#term.elementary-function))*

<a id="rule.inverse-half-turn.supplied"></a>
**[7.14.21/2]** The implementation SHALL supply the four [inverse half-turn functions](#term.elementary-function.inverse-half-turn) in [scope](#term.scope) throughout every program. *(Set 0143)*

<a id="rule.inverse-half-turn.type"></a>
**[7.14.21/3]** The implementation SHALL give each [inverse half-turn function](#term.elementary-function.inverse-half-turn) other than `atan2Pi` the [function type](06-types.md#term.type.static.function) from a [numeric type](06-types.md#term.type.static.numeric) of the [real kind](06-types.md#term.numeric-kind.real) with the [measure](06-types.md#term.measure) `1` to that same type. *(Set 0143)*

<a id="rule.inverse-half-turn.atan2pi-type"></a>
**[7.14.21/4]** The implementation SHALL give `atan2Pi` the [function type](06-types.md#term.type.static.function) taking two arguments of one [numeric type](06-types.md#term.type.static.numeric) of the [real kind](06-types.md#term.numeric-kind.real), with any [measure](06-types.md#term.measure), to the numeric type of the real kind with the measure `1`. *(Set 0143)*

<a id="rule.inverse-half-turn.value"></a>
**[7.14.21/5]** Where an [inverse half-turn function](#term.elementary-function.inverse-half-turn) has a [value](#term.value), the implementation SHALL give it the value on the real numbers of the corresponding [inverse trigonometric function](#term.elementary-function.inverse-trigonometric) divided by π, rounded once to a value that the [representation](06-types.md#term.representation) chosen for the result holds. *(Set 0143)*

### 7.14.22 Rules

<a id="rule.operator.is-application"></a>
**[7.14.22/1]** The implementation SHALL treat `a op b`, where `op` is an [operator](05-lexical-structure.md#term.lexical-element.token.operator), as the [application](#term.expression.application) `(op) a b`, and `op a` as the application to `a` of the function that `op` names in prefix position. *(Set 0044)*

<a id="rule.sqrt.supplied"></a>
**[7.14.22/2]** The implementation SHALL supply the function `sqrt`, on numbers of the [real kind](06-types.md#term.numeric-kind.real). *(Set 0083)*

<a id="rule.sqrt.type"></a>
**[7.14.22/3]** The argument of `sqrt` is required to have a [numeric type](06-types.md#term.type.static.numeric) of the [real kind](06-types.md#term.numeric-kind.real), and the implementation SHALL give the result the numeric type of the real kind whose [measure](06-types.md#term.measure) is that of the argument with every exponent halved. *(Set 0083)*

<a id="rule.sqrt.value"></a>
**[7.14.22/4]** The implementation SHALL give `sqrt x` the square root of the [value](#term.value) of `x` that is not negative, rounded to a value that the [representation](06-types.md#term.representation) chosen for the result holds. *(Set 0083)*

<a id="rule.sqrt.partial"></a>
**[7.14.22/5]** The implementation SHALL treat `sqrt x` as a [partial](#term.partial) operation that gives a [value](#term.value) where `x` is not negative. *(Set 0083)*

<a id="rule.sqrt.required"></a>
**[7.14.22/6]** The implementation SHALL enforce the [obligation](03-operation-placement.md#term.obligation) of `sqrt x` as a [required proof](03-operation-placement.md#term.enforcement.static.required). *(Set 0083)*

<a id="rule.real.one-zero"></a>
**[7.14.22/7]** The implementation SHALL treat zero of the [real kind](06-types.md#term.numeric-kind.real) as one [value](#term.value), with no sign: where the [representation](06-types.md#term.representation) chosen holds more than one zero, no [expression](#term.expression) gives a different value for one than for another. *(Set 0095)*

<a id="rule.power.partial"></a>
**[7.14.22/8]** The implementation SHALL treat a [power](#term.arithmetic.power) `a ** b` as a [partial](#term.partial) operation that gives a [value](#term.value), with a `b` of the [integer kind](06-types.md#term.numeric-kind.integer), where `b` is not negative, and with a `b` of the [real kind](06-types.md#term.numeric-kind.real), where `a` is greater than zero, or `a` is zero and `b` is not negative. *(Set 0098)*

<a id="rule.operator.name-in-parentheses"></a>
**[7.14.22/9]** The implementation SHALL treat an [operator](05-lexical-structure.md#term.lexical-element.token.operator) written in parentheses, `(op)`, as a name, both where a `let` definition gives a name and in an [expression](#term.expression): the name of the function that `a op b` applies. *(Set 0100)*

<a id="rule.elementary.partial"></a>
**[7.14.22/10]** The implementation SHALL treat as [partial](#term.partial) operations `log a` and `log10 a`, which give a [value](#term.value) where `a` is greater than zero; `asin a` and `acos a`, which give a value where `a` is not less than `-1` and not greater than `1`; and `atan2 y x`, which gives a value where `x` and `y` are not both zero. *(Set 0104)*

<a id="rule.pi.supplied"></a>
**[7.14.22/11]** The implementation SHALL supply the name `pi`, with the [numeric type](06-types.md#term.type.static.numeric) of the [real kind](06-types.md#term.numeric-kind.real) that has the [measure](06-types.md#term.measure) `1`, standing for the number π. *(Set 0105)*

<a id="rule.pi.rounded-for-each-use"></a>
**[7.14.22/12]** For each use of the name `pi`, the implementation SHALL choose the [representation](06-types.md#term.representation) of that use first, and then give the use the [value](#term.value) of π rounded to a value that this representation holds. *(when [real kind](06-types.md#term.numeric-kind.real); Set 0105)*

<a id="rule.half-turn.partial"></a>
**[7.14.22/13]** The implementation SHALL treat `tanPi a` as a [partial](#term.partial) operation that gives a [value](#term.value) where `a` is not the sum of a whole number and one half. *(Set 0106)*

<a id="rule.real-constant.value"></a>
**[7.14.22/14]** The implementation SHALL give a [real constant expression](#term.expression.real-constant) that is not part of a larger one the [value](#term.value) that it has on the real numbers, where the name of a [literal definition](#term.literal-definition) stands for the value on the real numbers of its defining expression, rounded once, to a value that the [representation](06-types.md#term.representation) chosen for the expression holds. *(exception to [`rule.arithmetic.real-rounded`](#rule.arithmetic.real-rounded), [`rule.literal.float-rounded`](06-types.md#rule.literal.float-rounded), [`rule.pi.rounded-for-each-use`](#rule.pi.rounded-for-each-use); Set 0107)*

<a id="rule.fma.supplied"></a>
**[7.14.22/15]** The implementation SHALL supply the function `fma`, on numbers of the [real kind](06-types.md#term.numeric-kind.real). *(Set 0108)*

<a id="rule.fma.type"></a>
**[7.14.22/16]** In `fma a b c`, `a` and `b` are required to be of the [real kind](06-types.md#term.numeric-kind.real) and `c` to have the [numeric type](06-types.md#term.type.static.numeric) of the real kind whose [measure](06-types.md#term.measure) is the product of the measures of `a` and `b`, and the implementation SHALL give the result the type of `c`. *(Set 0108)*

<a id="rule.fma.value"></a>
**[7.14.22/17]** The implementation SHALL give `fma a b c` the [value](#term.value) that the product of `a` and `b`, plus `c`, has on the real numbers, rounded once, to a value that the [representation](06-types.md#term.representation) chosen for the result holds. *(Set 0108)*

<a id="rule.real-constant.must-have-value"></a>
> **[7.14.22/18]** [`CLEF4036`](diagnostics-catalog.md#CLEF4036) A program SHALL NOT write a [real constant expression](#term.expression.real-constant) that has no [value](#term.value) on the real numbers. *(Set 0134)*
> *Diagnostic `CLEF4036` (`diag.real-constant.no-value`):* A real constant expression has no value on the real numbers.

<a id="rule.inverse-half-turn.partial"></a>
**[7.14.22/19]** The implementation SHALL treat `asinPi` and `acosPi` as [partial](#term.partial) operations that give a [value](#term.value) where the argument is not less than `-1` and not greater than `1`, and `atan2Pi` as a partial operation that gives a value where its two arguments are not both zero. *(Set 0143)*

<a id="rule.operator-member.binary"></a>
**[7.14.22/20]** Where a [type definition](06-types.md#term.type.definition) declares a [static member](06-types.md#term.member.static) named `(op)` for one of `+`, `-`, `*`, `/`, `%`, `**`, `&&&`, `|||`, `^^^`, `<<<`, or `>>>`, taking a pair of operands, the implementation SHALL allow `a op b` to resolve to that static member when `a` and `b` match its parameter types. *(Set 0151)*

<a id="rule.operator-member.unary"></a>
**[7.14.22/21]** Where a [type definition](06-types.md#term.type.definition) declares a [static member](06-types.md#term.member.static) named `(~-)`, `(~+)`, or `(~~~)` taking a single operand of that type, the implementation SHALL allow prefix `-a`, `+a`, or `~~~a` respectively to resolve to that static member. *(Set 0151)*

<a id="rule.operator-member.excluded"></a>
> **[7.14.22/22]** [`CLEF4038`](diagnostics-catalog.md#CLEF4038) A program SHALL NOT declare a [static member](06-types.md#term.member.static) named `(=)`, `(<>)`, `(<)`, `(<=)`, `(>)`, `(>=)`, `(&&)`, `(||)`, `(::)`, `(|>)`, `(<|)`, `(>>)`, or `(<<)` on a [type definition](06-types.md#term.type.definition). *(Set 0151)*
> *Diagnostic `CLEF4038` (`diag.operator-member.excluded`):* A type definition declares a static member for a language operator that cannot be defined as an operator member.

<a id="rule.operator-member.lookup"></a>
**[7.14.22/23]** Where `a op b` is not a built-in operation on the [static types](06-types.md#term.type.static) `A` of `a` and `B` of `b`, the implementation SHALL look for a matching [static member](06-types.md#term.member.static) `(op)` on the [type definition](06-types.md#term.type.definition) of `A` or `B`. *(Set 0151)*

<a id="rule.operator-member.unambiguous"></a>
> **[7.14.22/24]** [`CLEF4037`](diagnostics-catalog.md#CLEF4037) A program SHALL NOT write `a op b` where the distinct [type definitions](06-types.md#term.type.definition) of `a` and `b` both declare a matching [static member](06-types.md#term.member.static) `(op)`. *(Set 0151)*
> *Diagnostic `CLEF4037` (`diag.operator-member.ambiguous`):* Both operand types of a binary operator define a matching static member for that operator.

<a id="rule.dot.supplied"></a>
**[7.14.22/25]** The implementation SHALL supply the function `dot`, on [views](#term.view) of numbers of the [real kind](06-types.md#term.numeric-kind.real). *(Set 0156)*

<a id="rule.dot.type"></a>
**[7.14.22/26]** In `dot a b`, `a` is required to have the [static type](06-types.md#term.type.static) `ReadOnlyView<float<'u>>` and `b` the static type `ReadOnlyView<float<'v>>` for any [measures](06-types.md#term.measure) `'u` and `'v`, and the implementation SHALL give the result the static type `float<'u 'v>`. *(Set 0156)*

<a id="rule.dot.value"></a>
**[7.14.22/27]** Where `a` and `b` have the same length `n`, the implementation SHALL give `dot a b` the [value](#term.value) of the sum of `a.[i] * b.[i]` for `0 <= i < n` on the real numbers (or `0.0` where `n = 0`), rounded once, to a value that the [representation](06-types.md#term.representation) chosen for the result holds. *(Set 0156)*

<a id="rule.dot.partial"></a>
**[7.14.22/28]** The implementation SHALL treat `dot a b` as a [partial](#term.partial) operation that gives a [value](#term.value) where `a` and `b` have the same length. *(Set 0156)*

<a id="rule.dot.required"></a>
**[7.14.22/29]** The implementation SHALL enforce the [obligation](03-operation-placement.md#term.obligation) of `dot` as a [required proof](03-operation-placement.md#term.enforcement.static.required). *(Set 0156)*

<a id="rule.elementary.tan.constant-pole-refused"></a>
> **[7.14.22/30]** [`CLEF4036`](diagnostics-catalog.md#CLEF4036) A program SHALL NOT write a [real constant expression](#term.expression.real-constant) applying `tan` to an exact odd multiple of `pi / 2.0` (which has no value on the real numbers). *(Set 0185)*
> *Diagnostic `CLEF4036` (`diag.real-constant.no-value`):* A real constant expression has no value on the real numbers.

<a id="rule.sqrt.zero-included"></a>
**[7.14.22/31]** The implementation SHALL accept `0.0` in the domain of `sqrt` (every non-negative real `x >= 0.0`) and give `sqrt 0.0` the [value](#term.value) `0.0`. *(Set 0185)*

<a id="sec.expressions.tuples"></a>
## 7.15 Tuples

The expression that makes a tuple, and what making a value evaluates.

### 7.15.1 Rules

<a id="rule.tuple.type"></a>
**[7.15.1/1]** The implementation SHALL give the [tuple expression](#term.expression.tuple) `e1, …, en` the [tuple type](06-types.md#term.type.static.tuple) whose elements are the [static types](06-types.md#term.type.static) of `e1` … `en`, in order. *(Set 0045)*

<a id="sec.expressions.scope"></a>
## 7.16 Scope

Where a name can be used, and what it stands for there.

<a id="term.scope"></a>
### 7.16.1 scope

**[7.16.1/1]** The part of a program in which a name stands for what one construct gave it. Each construct that gives a name says what the scope of the name is.

<a id="rule.scope.name-used-in-scope"></a>
> **[7.16.1/2]** [`CLEF4050`](diagnostics-catalog.md#CLEF4050) A program SHALL NOT use a name outside every [scope](#term.scope) of that name. *(Set 0046)*
> *Diagnostic `CLEF4050` (`diag.CCS8009`):* A name is used where nothing gives it a meaning.

<a id="rule.scope.fixed-where-written"></a>
**[7.16.1/3]** The implementation SHALL let a name used in an [expression](#term.expression) stand for what the [scope](#term.scope) it is written in gave it, whenever and wherever that expression is evaluated. *(Set 0046)*

<a id="term.shadowing"></a>
### 7.16.2 shadowing

**[7.16.2/1]** Giving a name inside the [scope](#term.scope) of the same name. Within the inner scope, the name stands for what the inner construct gave it.

<a id="rule.scope.innermost"></a>
**[7.16.2/2]** Where a name is used inside more than one [scope](#term.scope) of that name, which is [shadowing](#term.shadowing), the implementation SHALL let it stand for what the innermost of them gave it. *(Set 0046)*

<a id="sec.expressions.comparison"></a>
## 7.17 Equality and ordering

Which values can be compared, and what comparing them gives.

### 7.17.1 Rules

<a id="rule.comparison.function-refused"></a>
> **[7.17.1/1]** [`CLEF4008`](diagnostics-catalog.md#CLEF4008) A program SHALL NOT apply a [comparison](#term.comparison) to operands whose [static type](06-types.md#term.type.static) is a [function type](06-types.md#term.type.static.function), or a [tuple type](06-types.md#term.type.static.tuple) with an element that a comparison cannot be applied to. *(Set 0048)*
> *Diagnostic `CLEF4008` (`diag.comparison.not-comparable`):* A comparison is applied to operands of a type that has none.

<a id="rule.equality.same-value"></a>
**[7.17.1/2]** The implementation SHALL give `a = b`, on operands of the [Boolean type](06-types.md#term.type.static.boolean), the [character type](06-types.md#term.type.static.character), the [string type](06-types.md#term.type.static.string) or the [unit type](06-types.md#term.type.static.unit), the value `true` where, and only where, `a` and `b` are the same [value](#term.value). *(Set 0048)*

<a id="rule.equality.tuple"></a>
**[7.17.1/3]** To give `a = b` its value on operands of a [tuple type](06-types.md#term.type.static.tuple), the implementation SHALL compare the elements in each place with `=`, in order, stop at the first pair that is not equal, and give `true` where every pair is equal. *(when [tuple type](06-types.md#term.type.static.tuple); Set 0048)*

<a id="rule.ordering.boolean"></a>
**[7.17.1/4]** The implementation SHALL give `a < b`, on operands of the [Boolean type](06-types.md#term.type.static.boolean), the value `true` where, and only where, `a` is `false` and `b` is `true`. *(when [Boolean type](06-types.md#term.type.static.boolean); Set 0048)*

<a id="rule.ordering.character"></a>
**[7.17.1/5]** The implementation SHALL give `a < b`, on operands of the [character type](06-types.md#term.type.static.character), the value `true` where, and only where, the scalar value of `a` is less than that of `b`. *(when [character type](06-types.md#term.type.static.character); Set 0048)*

<a id="rule.ordering.string"></a>
**[7.17.1/6]** The implementation SHALL give `a < b`, on operands of the [string type](06-types.md#term.type.static.string), the value `true` where, and only where, at the first place where the two differ, the scalar value in `a` is less than the one in `b`, or `a` has ended and `b` has not. *(when [string type](06-types.md#term.type.static.string); Set 0048)*

<a id="rule.ordering.unit"></a>
**[7.17.1/7]** The implementation SHALL give `a < b`, on operands of the [unit type](06-types.md#term.type.static.unit), the value `false`. *(when [unit type](06-types.md#term.type.static.unit); Set 0048)*

<a id="rule.ordering.tuple"></a>
**[7.17.1/8]** To give `a < b` its value on operands of a [tuple type](06-types.md#term.type.static.tuple), the implementation SHALL compare the elements in each place with `=`, in order, stop at the first pair that is not equal, and give the value that `<` has for that pair; where every pair is equal, it gives `false`. *(when [tuple type](06-types.md#term.type.static.tuple); Set 0048)*

<a id="rule.comparison.field-refused"></a>
> **[7.17.1/9]** [`CLEF4008`](diagnostics-catalog.md#CLEF4008) A program SHALL NOT apply a [comparison](#term.comparison) to operands whose [static type](06-types.md#term.type.static) is a [record type](06-types.md#term.type.definition.record), an [anonymous record type](06-types.md#term.type.static.anonymous-record) or a [union type](06-types.md#term.type.definition.union) that has a [field](#term.field) of a type that a comparison cannot be applied to. *(Set 0054)*
> *Diagnostic `CLEF4008` (`diag.comparison.not-comparable`):* A comparison is applied to operands of a type that has none.

<a id="rule.equality.record"></a>
**[7.17.1/10]** To give `a = b` its value on operands of a [record type](06-types.md#term.type.definition.record), the implementation SHALL compare the elements for each [field](#term.field) with `=`, in the order the fields are written in the [record definition](06-types.md#term.type.definition.record), stop at the first pair that is not equal, and give `true` where every pair is equal. *(when [record definition](06-types.md#term.type.definition.record); Set 0054)*

<a id="rule.ordering.record"></a>
**[7.17.1/11]** To give `a < b` its value on operands of a [record type](06-types.md#term.type.definition.record), the implementation SHALL compare the elements for each [field](#term.field) with `=`, in the order the fields are written in the [record definition](06-types.md#term.type.definition.record), stop at the first pair that is not equal, and give the value that `<` has for that pair; where every pair is equal, it gives `false`. *(when [record definition](06-types.md#term.type.definition.record); Set 0054)*

<a id="rule.equality.anonymous-record"></a>
**[7.17.1/12]** To give `a = b` its value on operands of an [anonymous record type](06-types.md#term.type.static.anonymous-record), the implementation SHALL compare the elements for each [field](#term.field) with `=`, taking the fields in the order that their names have as strings, stop at the first pair that is not equal, and give `true` where every pair is equal. *(when [anonymous record type](06-types.md#term.type.static.anonymous-record); Set 0054)*

<a id="rule.ordering.anonymous-record"></a>
**[7.17.1/13]** To give `a < b` its value on operands of an [anonymous record type](06-types.md#term.type.static.anonymous-record), the implementation SHALL compare the elements for each [field](#term.field) with `=`, taking the fields in the order that their names have as strings, stop at the first pair that is not equal, and give the value that `<` has for that pair; where every pair is equal, it gives `false`. *(when [anonymous record type](06-types.md#term.type.static.anonymous-record); Set 0054)*

<a id="rule.equality.union"></a>
**[7.17.1/14]** To give `a = b` its value on operands of a [union type](06-types.md#term.type.definition.union), the implementation SHALL give `false` where `a` and `b` are of different [cases](06-types.md#term.type.definition.union.case), and otherwise compare the elements for each [field](#term.field) of that case with `=`, in the order written, stop at the first pair that is not equal, and give `true` where every pair is equal. *(when [union definition](06-types.md#term.type.definition.union); Set 0054)*

<a id="rule.ordering.union"></a>
**[7.17.1/15]** To give `a < b` its value on operands of a [union type](06-types.md#term.type.definition.union), the implementation SHALL, where `a` and `b` are of different [cases](06-types.md#term.type.definition.union.case), give `true` where, and only where, the case of `a` is written before the case of `b` in the [union definition](06-types.md#term.type.definition.union); and otherwise compare the elements for each [field](#term.field) of that case with `=`, in the order written, stop at the first pair that is not equal, and give the value that `<` has for that pair, or `false` where every pair is equal. *(when [union definition](06-types.md#term.type.definition.union); Set 0054)*

<a id="rule.equality.enumeration"></a>
**[7.17.1/16]** The implementation SHALL give `a = b`, on operands of a type made of an [enumeration](06-types.md#term.type.definition.enumeration), the value `true` where, and only where, the integers of `a` and `b` are equal; a character counts as its scalar value. *(when [enumeration](06-types.md#term.type.definition.enumeration); Set 0057)*

<a id="rule.ordering.enumeration"></a>
**[7.17.1/17]** The implementation SHALL give `a < b`, on operands of a type made of an [enumeration](06-types.md#term.type.definition.enumeration), the value `true` where, and only where, the integer of `a` is less than that of `b`; a character counts as its scalar value. *(when [enumeration](06-types.md#term.type.definition.enumeration); Set 0057)*

<a id="rule.comparison.element-refused"></a>
> **[7.17.1/18]** [`CLEF4008`](diagnostics-catalog.md#CLEF4008) A program SHALL NOT apply a [comparison](#term.comparison) to operands whose [static type](06-types.md#term.type.static) is the type of an [array](#term.array) or a [view](#term.view) with elements of a type that a comparison cannot be applied to. *(Set 0066)*
> *Diagnostic `CLEF4008` (`diag.comparison.not-comparable`):* A comparison is applied to operands of a type that has none.

<a id="rule.equality.array"></a>
**[7.17.1/19]** To give `a = b` its value on two [arrays](#term.array) or two [views](#term.view), the implementation SHALL give `false` where they have different numbers of elements, and otherwise compare the elements at each place with `=`, in order from the first, stop at the first pair that is not equal, and give `true` where every pair is equal. *(when [array](#term.array); Set 0066)*

<a id="rule.ordering.array"></a>
**[7.17.1/20]** To give `a < b` its value on two [arrays](#term.array) or two [views](#term.view), the implementation SHALL give `true` where `a` has fewer elements than `b` and `false` where it has more, and otherwise compare the elements at each place with `=`, in order from the first, stop at the first pair that is not equal, and give the value that `<` has for that pair; where every pair is equal, it gives `false`. *(when [array](#term.array); Set 0066)*

<a id="rule.no-comparison.ordering-refused"></a>
> **[7.17.1/21]** [`CLEF4008`](diagnostics-catalog.md#CLEF4008) A program SHALL NOT apply an [ordering](#term.comparison.ordering) to operands whose [static type](06-types.md#term.type.static) is made of a [type definition](06-types.md#term.type.definition) that has the [noComparison trait](06-types.md#term.type-trait.no-comparison). *(Set 0075)*
> *Diagnostic `CLEF4008` (`diag.comparison.not-comparable`):* A comparison is applied to operands of a type that has none.

<a id="rule.no-equality.comparison-refused"></a>
> **[7.17.1/22]** [`CLEF4008`](diagnostics-catalog.md#CLEF4008) A program SHALL NOT apply a [comparison](#term.comparison) to operands whose [static type](06-types.md#term.type.static) is made of a [type definition](06-types.md#term.type.definition) that has the [noEquality trait](06-types.md#term.type-trait.no-equality). *(Set 0075)*
> *Diagnostic `CLEF4008` (`diag.comparison.not-comparable`):* A comparison is applied to operands of a type that has none.

<a id="rule.ordering.refused-through-elements"></a>
> **[7.17.1/23]** [`CLEF4008`](diagnostics-catalog.md#CLEF4008) A program SHALL NOT apply an [ordering](#term.comparison.ordering) to operands whose [static type](06-types.md#term.type.static) is a [tuple type](06-types.md#term.type.static.tuple), a [record type](06-types.md#term.type.definition.record), an [anonymous record type](06-types.md#term.type.static.anonymous-record), a [union type](06-types.md#term.type.definition.union), or the type of an [array](#term.array) or a [view](#term.view), with an element or a [field](#term.field) of a type that an ordering cannot be applied to. *(Set 0075)*
> *Diagnostic `CLEF4008` (`diag.comparison.not-comparable`):* A comparison is applied to operands of a type that has none.

<a id="rule.min-max.supplied"></a>
**[7.17.1/24]** The implementation SHALL supply the functions `min`, `max` and `clamp`, which choose among their arguments by [ordering](#term.comparison.ordering). *(Set 0082)*

<a id="rule.min-max.type"></a>
**[7.17.1/25]** The arguments of `min a b`, of `max a b` and of `clamp lo hi x` are required to have one [static type](06-types.md#term.type.static), and the implementation SHALL give the result that type. *(Set 0082)*

<a id="rule.min-max.ordered-type"></a>
> **[7.17.1/26]** [`CLEF4008`](diagnostics-catalog.md#CLEF4008) A program SHALL NOT apply `min`, `max` or `clamp` to arguments of a [static type](06-types.md#term.type.static) that an [ordering](#term.comparison.ordering) cannot be applied to. *(Set 0082)*
> *Diagnostic `CLEF4008` (`diag.comparison.not-comparable`):* A comparison is applied to operands of a type that has none.

<a id="rule.min.value"></a>
**[7.17.1/27]** The implementation SHALL give `min a b` the [value](#term.value) of `a` where `a <= b` is `true`, and the value of `b` otherwise. *(Set 0082)*

<a id="rule.max.value"></a>
**[7.17.1/28]** The implementation SHALL give `max a b` the [value](#term.value) of `a` where `a >= b` is `true`, and the value of `b` otherwise. *(Set 0082)*

<a id="rule.clamp.value"></a>
**[7.17.1/29]** The implementation SHALL give `clamp lo hi x` the [value](#term.value) of `min hi (max lo x)`. *(Set 0082)*

<a id="rule.clamp.partial"></a>
**[7.17.1/30]** The implementation SHALL treat `clamp lo hi x` as a [partial](#term.partial) operation that gives a [value](#term.value) where `lo <= hi` is `true`. *(Set 0082)*

<a id="rule.clamp.required"></a>
**[7.17.1/31]** The implementation SHALL enforce the [obligation](03-operation-placement.md#term.obligation) of `clamp lo hi x` as a [required proof](03-operation-placement.md#term.enforcement.static.required). *(Set 0082)*

<a id="rule.comparison-union.supplied"></a>
**[7.17.1/32]** The implementation SHALL supply, in [scope](#term.scope) throughout every program, the [union](06-types.md#term.type.definition.union) `type Comparison : struct, requireQualifiedAccess = Less | Equal | More`, with its [cases](06-types.md#term.type.definition.union.case) in that order, with the [struct trait](06-types.md#term.type-trait.struct) and with the [requireQualifiedAccess trait](06-types.md#term.type-trait.require-qualified-access). *(Set 0094)*

<a id="rule.compare.supplied"></a>
**[7.17.1/33]** The implementation SHALL supply the function `compare`, which gives the [ordering](#term.comparison.ordering) of its two arguments as a value of the union `Comparison`. *(Set 0094)*

<a id="rule.compare.type"></a>
**[7.17.1/34]** The two arguments of `compare a b` are required to have one [static type](06-types.md#term.type.static), and the implementation SHALL give the result the static type `Comparison`. *(Set 0094)*

<a id="rule.compare.ordered-type"></a>
> **[7.17.1/35]** [`CLEF4008`](diagnostics-catalog.md#CLEF4008) A program SHALL NOT apply `compare` to arguments of a [static type](06-types.md#term.type.static) that an [ordering](#term.comparison.ordering) cannot be applied to. *(Set 0094)*
> *Diagnostic `CLEF4008` (`diag.comparison.not-comparable`):* A comparison is applied to operands of a type that has none.

<a id="rule.compare.value"></a>
**[7.17.1/36]** The implementation SHALL give `compare a b` the [value](#term.value) `Comparison.Less` where `a < b` is `true`, `Comparison.Equal` where `a = b` is `true`, and `Comparison.More` otherwise. *(Set 0094)*

<a id="rule.custom-equality.defines-eq"></a>
> **[7.17.1/37]** A [record definition](06-types.md#term.type.definition.record) or [union definition](06-types.md#term.type.definition.union) carrying the [customEquality trait](06-types.md#term.type-trait.custom-equality) MAY declare a [static member](06-types.md#term.member.static) named `(=)` of type `T * T -> bool`, and this is the sole case where `static member (=)` is permitted. *(exception to [`rule.operator-member.excluded`](#rule.operator-member.excluded); Set 0152)*

<a id="rule.custom-equality.member-required"></a>
> **[7.17.1/38]** [`CLEF4010`](diagnostics-catalog.md#CLEF4010) A program SHALL NOT write the [customEquality trait](06-types.md#term.type-trait.custom-equality) on a [type definition](06-types.md#term.type.definition) `T` unless `T` is a [record definition](06-types.md#term.type.definition.record) or [union definition](06-types.md#term.type.definition.union) declaring a [static member](06-types.md#term.member.static) `(=)` of type `T * T -> bool`. *(Set 0152)*
> *Diagnostic `CLEF4010` (`diag.custom-comparison.missing-member`):* A type definition with `customEquality` or `customComparison` does not declare the required `static member (=)` or `static member CompareTo` with the required signature.

<a id="rule.custom-equality.semantics"></a>
**[7.17.1/39]** For operands `a` and `b` of a type `T` with the [customEquality trait](06-types.md#term.type-trait.custom-equality), the implementation SHALL evaluate `a = b` as `T.(=) (a, b)` and `a <> b` as `not (T.(=) (a, b))`. *(Set 0152)*

<a id="rule.custom-comparison.member-required"></a>
> **[7.17.1/40]** [`CLEF4010`](diagnostics-catalog.md#CLEF4010) A program SHALL NOT write the [customComparison trait](06-types.md#term.type-trait.custom-comparison) on a [type definition](06-types.md#term.type.definition) `T` unless `T` is a [record definition](06-types.md#term.type.definition.record) or [union definition](06-types.md#term.type.definition.union) declaring a [static member](06-types.md#term.member.static) `CompareTo` of type `T * T -> Comparison`. *(Set 0152)*
> *Diagnostic `CLEF4010` (`diag.custom-comparison.missing-member`):* A type definition with `customEquality` or `customComparison` does not declare the required `static member (=)` or `static member CompareTo` with the required signature.

<a id="rule.custom-comparison.semantics"></a>
**[7.17.1/41]** For operands `a` and `b` of a type `T` with the [customComparison trait](06-types.md#term.type-trait.custom-comparison), the implementation SHALL evaluate `compare a b` as `T.CompareTo (a, b)`, `a < b` as `T.CompareTo (a, b) = Comparison.Less`, `a <= b` as `T.CompareTo (a, b) <> Comparison.More`, `a > b` as `T.CompareTo (a, b) = Comparison.More`, and `a >= b` as `T.CompareTo (a, b) <> Comparison.Less`. *(Set 0152)*

<a id="rule.custom-comparison.supplies-equality"></a>
**[7.17.1/42]** For operands `a` and `b` of a type `T` with the [customComparison trait](06-types.md#term.type-trait.custom-comparison) and without the [customEquality trait](06-types.md#term.type-trait.custom-equality), the implementation SHALL evaluate `a = b` as `T.CompareTo (a, b) = Comparison.Equal` and `a <> b` as `T.CompareTo (a, b) <> Comparison.Equal`. *(Set 0152)*

<a id="rule.comparison-traits.valid-combinations"></a>
> **[7.17.1/43]** [`CLEF4009`](diagnostics-catalog.md#CLEF4009) A program SHALL NOT combine [noEquality](06-types.md#term.type-trait.no-equality) with [customEquality](06-types.md#term.type-trait.custom-equality) or [customComparison](06-types.md#term.type-trait.custom-comparison), combine [noComparison](06-types.md#term.type-trait.no-comparison) with customComparison, or write customEquality without either noComparison or customComparison. *(Set 0152)*
> *Diagnostic `CLEF4009` (`diag.comparison-traits.invalid-combination`):* A type definition combines equality or comparison traits in a contradictory or incomplete way.

<a id="rule.comparison-union.cases-always-qualified"></a>
> **[7.17.1/44]** [`CLEF4059`](diagnostics-catalog.md#CLEF4059) A program SHALL NOT write a [case](06-types.md#term.type.definition.union.case) of `Comparison` (`Less`, `Equal`, or `More`) without qualifying it as `Comparison.Less`, `Comparison.Equal`, or `Comparison.More`, even where the expected or scrutinee [static type](06-types.md#term.type.static) is known to be `Comparison`. *(Set 0184)*

<a id="sec.expressions.conversions"></a>
## 7.18 Conversion between the numeric kinds

The functions that take a number of one numeric kind and give a number of the other.

<a id="term.conversion"></a>
### 7.18.1 conversion

**[7.18.1/1]** A function that takes a number of one [numeric kind](06-types.md#term.numeric-kind) and gives a number of the other. A conversion gives a [value](#term.value) for every number of the kind it takes.

<a id="rule.conversion.supplied"></a>
**[7.18.1/2]** The implementation SHALL supply five [conversions](#term.conversion) and no others: `float`, from the [integer kind](06-types.md#term.numeric-kind.integer) to the [real kind](06-types.md#term.numeric-kind.real); and `floor`, `ceiling`, `round` and `truncate`, from the real kind to the integer kind. *(Set 0049)*

<a id="rule.conversion.to-real-type"></a>
**[7.18.1/3]** The argument of `float` is required to have a [numeric type](06-types.md#term.type.static.numeric) of the [integer kind](06-types.md#term.numeric-kind.integer), and the implementation SHALL give the result the numeric type of the [real kind](06-types.md#term.numeric-kind.real) that has the [measure](06-types.md#term.measure) of the argument. *(Set 0049)*

<a id="rule.conversion.to-integer-type"></a>
**[7.18.1/4]** The argument of `floor`, `ceiling`, `round` or `truncate` is required to have a [numeric type](06-types.md#term.type.static.numeric) of the [real kind](06-types.md#term.numeric-kind.real), and the implementation SHALL give the result the numeric type of the [integer kind](06-types.md#term.numeric-kind.integer) that has the [measure](06-types.md#term.measure) of the argument. *(Set 0049)*

<a id="rule.conversion.float-value"></a>
**[7.18.1/5]** The implementation SHALL give `float a` the whole number that is the [value](#term.value) of `a`, rounded to a value that the [representation](06-types.md#term.representation) chosen for the result holds. *(when [integer kind](06-types.md#term.numeric-kind.integer); Set 0049)*

<a id="rule.conversion.floor-value"></a>
**[7.18.1/6]** The implementation SHALL give `floor a` the greatest whole number that is not greater than the [value](#term.value) of `a`. *(when [real kind](06-types.md#term.numeric-kind.real); Set 0049)*

<a id="rule.conversion.ceiling-value"></a>
**[7.18.1/7]** The implementation SHALL give `ceiling a` the least whole number that is not less than the [value](#term.value) of `a`. *(when [real kind](06-types.md#term.numeric-kind.real); Set 0049)*

<a id="rule.conversion.truncate-value"></a>
**[7.18.1/8]** The implementation SHALL give `truncate a` the [value](#term.value) of `a` with its fraction dropped. *(when [real kind](06-types.md#term.numeric-kind.real); Set 0049)*

<a id="rule.conversion.round-value"></a>
**[7.18.1/9]** The implementation SHALL give `round a` the whole number nearest to the [value](#term.value) of `a`, and, where two whole numbers are equally near, the even one of the two. *(when [real kind](06-types.md#term.numeric-kind.real); Set 0049)*

### 7.18.2 Rules

<a id="rule.character.to-integer"></a>
**[7.18.2/1]** The implementation SHALL give `int c`, where the [static type](06-types.md#term.type.static) of `c` is the [character type](06-types.md#term.type.static.character), the [value](#term.value) of the type `int` with the [measure](06-types.md#term.measure) `1` that is the scalar value of `c`. *(Set 0081)*

<a id="rule.character.from-integer"></a>
**[7.18.2/2]** The argument of `char` is required to have a [numeric type](06-types.md#term.type.static.numeric) of the [integer kind](06-types.md#term.numeric-kind.integer) with the [measure](06-types.md#term.measure) `1`, and the implementation SHALL give `char n` the [value](#term.value) of the [character type](06-types.md#term.type.static.character) whose scalar value is the value of `n`. *(Set 0081)*

<a id="rule.character.from-integer.partial"></a>
**[7.18.2/3]** The implementation SHALL treat `char n` as a [partial](#term.partial) operation that gives a [value](#term.value) where `n` is at least 0 and at most 0x10FFFF and is not from 0xD800 to 0xDFFF. *(Set 0081)*

<a id="rule.character.from-integer.required"></a>
**[7.18.2/4]** The implementation SHALL enforce the [obligation](03-operation-placement.md#term.obligation) of `char n` as a [required proof](03-operation-placement.md#term.enforcement.static.required). *(Set 0081)*

<a id="rule.measure-conversion.type"></a>
**[7.18.2/5]** The implementation SHALL supply the [measure conversion](06-types.md#term.measure.conversion) `Measure.convert<V> x`, where `V` is a [measure](06-types.md#term.measure) and `x` has a [numeric type](06-types.md#term.type.static.numeric), and give it the numeric type that has the [numeric kind](06-types.md#term.numeric-kind) of `x` and the measure `V`. *(Set 0129)*

<a id="rule.measure-conversion.value"></a>
**[7.18.2/6]** The implementation SHALL give the [measure conversion](06-types.md#term.measure.conversion) `Measure.convert<V> x` the [value](#term.value) of `x` multiplied by the [ratio](06-types.md#term.measure.ratio) from the measure of `x` to `V`: on the whole numbers where `x` is of the [integer kind](06-types.md#term.numeric-kind.integer), and on the real numbers, rounded to a value that the [representation](06-types.md#term.representation) chosen for the result holds, where `x` is of the [real kind](06-types.md#term.numeric-kind.real). *(Set 0129)*

<a id="rule.measure-conversion.same-dimension"></a>
> **[7.18.2/7]** [`CLEF3050`](diagnostics-catalog.md#CLEF3050) A program SHALL NOT write a [measure conversion](06-types.md#term.measure.conversion) `Measure.convert<V> x` in which the [dimension](06-types.md#term.dimension) of `V` is not that of the measure of `x`. *(Set 0129)*

<a id="rule.measure-conversion.ratio-exists"></a>
> **[7.18.2/8]** [`CLEF3057`](diagnostics-catalog.md#CLEF3057) A program SHALL NOT write a [measure conversion](06-types.md#term.measure.conversion) `Measure.convert<V> x` in which the measure of `x` has the [dimension](06-types.md#term.dimension) of `V` and no [ratio](06-types.md#term.measure.ratio) to it. *(Set 0129)*

<a id="rule.measure-conversion.integer-whole"></a>
> **[7.18.2/9]** [`CLEF3058`](diagnostics-catalog.md#CLEF3058) A program SHALL NOT write a [measure conversion](06-types.md#term.measure.conversion) `Measure.convert<V> x`, where `x` is of the [integer kind](06-types.md#term.numeric-kind.integer), whose [ratio](06-types.md#term.measure.ratio) is not a whole number. *(when [integer kind](06-types.md#term.numeric-kind.integer); Set 0129)*

<a id="rule.measure-conversion.generic"></a>
> **[7.18.2/10]** A program MAY write a [measure conversion](06-types.md#term.measure.conversion) `Measure.convert<V> x` in which `V`, or the measure of `x`, has in it a [generic parameter](06-types.md#term.generic-parameter) of a definition around it. *(when [generic parameter](06-types.md#term.generic-parameter); exception to [`rule.measure-conversion.ratio-exists`](#rule.measure-conversion.ratio-exists); Set 0130)*

<a id="rule.measure-conversion.at-instantiation"></a>
**[7.18.2/11]** Where a measure of a [measure conversion](06-types.md#term.measure.conversion) has a [generic parameter](06-types.md#term.generic-parameter) in it, the implementation SHALL apply the rules on the [ratio](06-types.md#term.measure.ratio) of a measure conversion to the conversion as it is at each [instantiation](#term.instantiation) that leaves no generic parameter in its measures, with each measure supplied in place of its parameter, and take the ratio of that instantiation for its [value](#term.value). *(when [instantiation](#term.instantiation); Set 0130)*

<a id="rule.measure-conversion.bound-found"></a>
**[7.18.2/12]** Where exactly one [measure variable](06-types.md#term.measure.variable) in the measures of a [measure conversion](06-types.md#term.measure.conversion) has no [dimension bound](06-types.md#term.constraint.dimension), the implementation SHALL give that variable the dimension bound with which the two measures have the same [dimension](06-types.md#term.dimension). *(Set 0130)*

<a id="rule.measure-conversion.at-most-one-unbound"></a>
> **[7.18.2/13]** [`CLEF3062`](diagnostics-catalog.md#CLEF3062) A program SHALL NOT write a [measure conversion](06-types.md#term.measure.conversion) in which two or more [measure variables](06-types.md#term.measure.variable) have no [dimension bound](06-types.md#term.constraint.dimension). *(Set 0133)*

<a id="rule.measure-conversion.real-ratio"></a>
**[7.18.2/14]** Where a [measure conversion](06-types.md#term.measure.conversion) `Measure.convert<V> x` on a number of the [real kind](06-types.md#term.numeric-kind.real) has a defined [ratio](06-types.md#term.measure.ratio) — whether rational or an irrational real arising from fractional exponents on rational [scales](06-types.md#term.measure.definition.scaled.scale) — the implementation SHALL accept it and give the exact product of `x` and that ratio on the real numbers, rounded once to a value that the [representation](06-types.md#term.representation) chosen for the result holds. *(when [real kind](06-types.md#term.numeric-kind.real); Set 0192)*

<a id="sec.expressions.bitwise"></a>
## 7.19 Bitwise operations

The bits of a whole number, and the operations that work on them.

<a id="term.bit"></a>
### 7.19.1 bit

**[7.19.1/1]** Bit `i` of a whole number `a`, for a whole number `i` that is not negative, is `1` where the greatest whole number not greater than `a` divided by 2 to the power `i` is odd, and `0` otherwise. Two whole numbers that have the same bits are the same number.

<a id="rule.bits.ctz.type"></a>
**[7.19.1/2]** The implementation SHALL supply `Bits.ctz` with the [static type](06-types.md#term.type.static) `int -> int`. *(Set 0140)*

<a id="rule.bits.ctz.value"></a>
**[7.19.1/3]** Where `a` is not zero, the implementation SHALL give `Bits.ctz a` the least whole number `i` not less than zero for which [bit](#term.bit) `i` of `a` is `1`. *(Set 0140)*

<a id="rule.bits.ctz.required"></a>
**[7.19.1/4]** The implementation SHALL enforce the [obligation](03-operation-placement.md#term.obligation) of `Bits.ctz` as a [required proof](03-operation-placement.md#term.enforcement.static.required). *(Set 0140)*

<a id="rule.bits.popcount.type"></a>
**[7.19.1/5]** The implementation SHALL supply `Bits.popcount` with the [static type](06-types.md#term.type.static) `int -> int`. *(Set 0140)*

<a id="rule.bits.popcount.value"></a>
**[7.19.1/6]** Where `a` is not negative, the implementation SHALL give `Bits.popcount a` the number of whole numbers `i` not less than zero for which [bit](#term.bit) `i` of `a` is `1`. *(Set 0140)*

<a id="rule.bits.popcount.required"></a>
**[7.19.1/7]** The implementation SHALL enforce the [obligation](03-operation-placement.md#term.obligation) of `Bits.popcount` as a [required proof](03-operation-placement.md#term.enforcement.static.required). *(Set 0140)*

<a id="rule.bits.select.type"></a>
**[7.19.1/8]** The implementation SHALL supply `Bits.select` with the [static type](06-types.md#term.type.static) `bool -> int -> int -> int`. *(Set 0140)*

<a id="rule.bits.select.value"></a>
**[7.19.1/9]** The implementation SHALL give `Bits.select cond a b` the [value](#term.value) of `a` where `cond` is `true`, and the value of `b` where `cond` is `false`. *(Set 0140)*

<a id="term.bitwise"></a>
### 7.19.2 bitwise operation

**[7.19.2/1]** An operation on numbers of the [integer kind](06-types.md#term.numeric-kind.integer) that is stated on their [bits](#term.bit). Each is written with an [operator](05-lexical-structure.md#term.lexical-element.token.operator).

<a id="rule.bitwise.type"></a>
**[7.19.2/2]** The operands of a [bitwise operation](#term.bitwise) are required to have the [numeric type](06-types.md#term.type.static.numeric) `int` with the [measure](06-types.md#term.measure) `1`, and the implementation SHALL give the result that type. *(Set 0050)*

<a id="rule.bitwise.demand"></a>
**[7.19.2/3]** Where the [value](#term.value) of a [bitwise operation](#term.bitwise) that has two operands is [demanded](#term.demand), the implementation SHALL demand its left operand and then its right. *(Set 0050)*

<a id="term.bitwise.and"></a>
### 7.19.3 bitwise and

**[7.19.3/1]** The [bitwise operation](#term.bitwise) `a &&& b`. *(kind of [bitwise operation](#term.bitwise))*

<a id="rule.bitwise.and-value"></a>
**[7.19.3/2]** The implementation SHALL give the [bitwise and](#term.bitwise.and) `a &&& b` the whole number in which each [bit](#term.bit) is `1` where that bit is `1` in both `a` and `b`, and `0` otherwise. *(Set 0050)*

<a id="term.bitwise.or"></a>
### 7.19.4 bitwise or

**[7.19.4/1]** The [bitwise operation](#term.bitwise) `a ||| b`. *(kind of [bitwise operation](#term.bitwise))*

<a id="rule.bitwise.or-value"></a>
**[7.19.4/2]** The implementation SHALL give the [bitwise or](#term.bitwise.or) `a ||| b` the whole number in which each [bit](#term.bit) is `1` where that bit is `1` in `a` or in `b` or in both, and `0` otherwise. *(Set 0050)*

<a id="term.bitwise.exclusive-or"></a>
### 7.19.5 exclusive or

**[7.19.5/1]** The [bitwise operation](#term.bitwise) `a ^^^ b`. *(kind of [bitwise operation](#term.bitwise))*

<a id="rule.bitwise.exclusive-or-value"></a>
**[7.19.5/2]** The implementation SHALL give the [exclusive or](#term.bitwise.exclusive-or) `a ^^^ b` the whole number in which each [bit](#term.bit) is `1` where that bit is `1` in exactly one of `a` and `b`, and `0` otherwise. *(Set 0050)*

<a id="term.bitwise.complement"></a>
### 7.19.6 complement

**[7.19.6/1]** The [bitwise operation](#term.bitwise) `~~~a`. *(kind of [bitwise operation](#term.bitwise))*

<a id="rule.bitwise.complement-value"></a>
**[7.19.6/2]** The implementation SHALL give the [complement](#term.bitwise.complement) `~~~a` the [value](#term.value) of `-a - 1`, which is the whole number in which each [bit](#term.bit) is `1` where that bit is `0` in `a`. *(Set 0050)*

<a id="term.bitwise.shift"></a>
### 7.19.7 shift

**[7.19.7/1]** A [bitwise operation](#term.bitwise) that moves the [bits](#term.bit) of `a` by `n` places. It is [partial](#term.partial): it gives a [value](#term.value) where `n` is not negative. *(kind of [bitwise operation](#term.bitwise))*

<a id="rule.shift.required"></a>
**[7.19.7/2]** The implementation SHALL enforce the [obligation](03-operation-placement.md#term.obligation) of a [shift](#term.bitwise.shift) as a [required proof](03-operation-placement.md#term.enforcement.static.required). *(Set 0050)*

<a id="term.bitwise.shift.left"></a>
### 7.19.8 left shift

**[7.19.8/1]** The [shift](#term.bitwise.shift) `a <<< n`, toward the higher places. *(kind of [shift](#term.bitwise.shift))*

<a id="rule.shift.left-value"></a>
**[7.19.8/2]** Where `n` is not negative, the implementation SHALL give the [left shift](#term.bitwise.shift.left) `a <<< n` the [value](#term.value) of `a` multiplied by 2 to the power `n`. *(Set 0050)*

<a id="term.bitwise.shift.right"></a>
### 7.19.9 right shift

**[7.19.9/1]** The [shift](#term.bitwise.shift) `a >>> n`, toward the lower places. *(kind of [shift](#term.bitwise.shift))*

<a id="rule.shift.right-value"></a>
**[7.19.9/2]** Where `n` is not negative, the implementation SHALL give the [right shift](#term.bitwise.shift.right) `a >>> n` the greatest whole number that is not greater than `a` divided by 2 to the power `n`. *(Set 0050)*

### 7.19.10 Rules

<a id="rule.bits.ctz.partial"></a>
**[7.19.10/1]** The implementation SHALL treat `Bits.ctz a` as a [partial](#term.partial) operation that gives a [value](#term.value) where `a` is not zero. *(Set 0140)*

<a id="rule.bits.popcount.partial"></a>
**[7.19.10/2]** The implementation SHALL treat `Bits.popcount a` as a [partial](#term.partial) operation that gives a [value](#term.value) where `a` is not negative. *(Set 0140)*

<a id="rule.bits.no-raw-bit-cast"></a>
**[7.19.10/3]** The implementation SHALL NOT supply raw bit-cast or type-punning operations that reinterpret typed values (such as [reals](06-types.md#term.numeric-kind.real) or dimensioned numbers) as raw integer bit patterns, directing binary serialization exclusively through [BAREWire](09-representation.md#term.barewire) structured descriptors. *(Set 0213)*

<a id="sec.expressions.records"></a>
## 7.20 Records

The fields of a record, and the expressions and the pattern written with them.

<a id="term.field"></a>
### 7.20.1 field

**[7.20.1/1]** A name together with a [static type](06-types.md#term.type.static): `X: int`. A [record definition](06-types.md#term.type.definition.record) is made of one or more fields, in the order written. A [value](#term.value) of a type made of fields has one element for each field.

<a id="rule.record.qualified-field"></a>
**[7.20.1/2]** Where a [record expression](#term.expression.record) or a [record pattern](#term.pattern.record) writes a [field](#term.field) with the name of a [record definition](06-types.md#term.type.definition.record) before it, as `T.X`, the implementation SHALL take that expression or pattern to be of a [record type](06-types.md#term.type.definition.record) made of `T`. *(Set 0138)*

### 7.20.2 Rules

<a id="rule.record-expression.type"></a>
**[7.20.2/1]** The implementation SHALL give a [record expression](#term.expression.record) the [record type](06-types.md#term.type.definition.record) that is required where it stands, where one is required, and otherwise the record type made of the [record definition](06-types.md#term.type.definition.record) that is written last among those in [scope](#term.scope) whose [fields](#term.field) are exactly those the expression names. *(Set 0051)*

<a id="rule.record-expression.field-exists"></a>
> **[7.20.2/2]** [`CLEF4044`](diagnostics-catalog.md#CLEF4044) A program SHALL NOT name, in a [record expression](#term.expression.record), a [field](#term.field) that no [record definition](06-types.md#term.type.definition.record) in [scope](#term.scope) has. *(Set 0051)*
> *Diagnostic `CLEF4044` (`diag.CCS8702`):* A field is named that no record definition in scope has.

<a id="rule.record-expression.one-record"></a>
> **[7.20.2/3]** [`CLEF4045`](diagnostics-catalog.md#CLEF4045) A program SHALL NOT name, in one [record expression](#term.expression.record), [fields](#term.field) that no one [record definition](06-types.md#term.type.definition.record) in [scope](#term.scope) has together. *(Set 0051)*
> *Diagnostic `CLEF4045` (`diag.CCS8703`):* No one record definition in scope has every field named.

<a id="rule.record-expression.complete"></a>
> **[7.20.2/4]** [`CLEF4046`](diagnostics-catalog.md#CLEF4046) A program SHALL NOT leave out, in a [record expression](#term.expression.record) that is not a [copy-and-update expression](#term.expression.record.copy-and-update), a [field](#term.field) of its record type. *(Set 0051)*
> *Diagnostic `CLEF4046` (`diag.CCS8705`):* A record expression leaves out a field of its record type.

<a id="rule.record-expression.field-once"></a>
> **[7.20.2/5]** [`CLEF4047`](diagnostics-catalog.md#CLEF4047) A program SHALL NOT name one [field](#term.field) twice in a [record expression](#term.expression.record) or in a [record pattern](#term.pattern.record). *(Set 0051)*
> *Diagnostic `CLEF4047` (`diag.record.field-twice`):* One field name is written twice in a record definition, a record expression or a record pattern.

<a id="rule.record-expression.field-type"></a>
> **[7.20.2/6]** [`CLEF3049`](diagnostics-catalog.md#CLEF3049) A program SHALL NOT give, for a [field](#term.field) in a [record expression](#term.expression.record), an expression whose [static type](06-types.md#term.type.static) is not the type that field has in the record type. *(Set 0051)*

<a id="rule.field-access.type"></a>
**[7.20.2/7]** The implementation SHALL give the [field access](#term.expression.field-access) `e.f` the [static type](06-types.md#term.type.static) that the [field](#term.field) `f` has in the static type of `e`. *(Set 0051)*

<a id="rule.field-access.field-exists"></a>
> **[7.20.2/8]** [`CLEF4048`](diagnostics-catalog.md#CLEF4048) A program SHALL NOT write a [field access](#term.expression.field-access) `e.f` where the [static type](06-types.md#term.type.static) of `e` has no [field](#term.field) `f`, or name `f` in a [copy-and-update expression](#term.expression.record.copy-and-update) `{ e with f = … }` where the static type of `e` is not a record type that has a field `f`. *(Set 0051)*
> *Diagnostic `CLEF4048` (`diag.record.no-such-field`):* A field is named that the type it is asked of does not have, or that type is not a record type.

<a id="rule.field-access.demand"></a>
**[7.20.2/9]** Where the [value](#term.value) of the [field access](#term.expression.field-access) `e.f` is [demanded](#term.demand), the implementation SHALL demand the value of `e` and then the value of its element for the [field](#term.field) `f`. *(Set 0051)*

<a id="rule.copy-and-update.is-record-expression"></a>
**[7.20.2/10]** The implementation SHALL treat the [copy-and-update expression](#term.expression.record.copy-and-update) `{ e with f1 = e1; …; fn = en }` as `let v = e in r`, where `v` is a name used nowhere else and `r` is the [record expression](#term.expression.record) of the record type of `e` that has `f = e` for each [field](#term.field) named and `g = v.g` for every other field `g` of that type. *(Set 0051)*

<a id="rule.pattern.record.matches"></a>
**[7.20.2/11]** To match against the [record pattern](#term.pattern.record) `{ f1 = p1; …; fn = pn }`, the implementation SHALL match the element of the record for each [field](#term.field) named against the pattern written for it, in the order written, stop at the first that does not match, and take the record to match where every one does. *(Set 0051)*

<a id="rule.pattern.record.type"></a>
> **[7.20.2/12]** [`CLEF4048`](diagnostics-catalog.md#CLEF4048) A program SHALL NOT match a [record pattern](#term.pattern.record) against something whose [static type](06-types.md#term.type.static) is not a record type that has every [field](#term.field) the pattern names. *(Set 0051)*
> *Diagnostic `CLEF4048` (`diag.record.no-such-field`):* A field is named that the type it is asked of does not have, or that type is not a record type.

<a id="rule.anonymous-record.field-once"></a>
> **[7.20.2/13]** [`CLEF4047`](diagnostics-catalog.md#CLEF4047) A program SHALL NOT name one [field](#term.field) twice in an [anonymous record type](06-types.md#term.type.static.anonymous-record) or in an [anonymous record expression](#term.expression.anonymous-record). *(Set 0052)*
> *Diagnostic `CLEF4047` (`diag.record.field-twice`):* One field name is written twice in a record definition, a record expression or a record pattern.

<a id="rule.anonymous-record-expression.type"></a>
**[7.20.2/14]** The implementation SHALL give the [anonymous record expression](#term.expression.anonymous-record) `{| f1 = e1; …; fn = en |}` the [anonymous record type](06-types.md#term.type.static.anonymous-record) that has, for each `f`, a [field](#term.field) of that name with the [static type](06-types.md#term.type.static) of its `e`. *(Set 0052)*

<a id="rule.anonymous-copy-and-update.is-anonymous-record-expression"></a>
**[7.20.2/15]** The implementation SHALL treat the [anonymous copy-and-update expression](#term.expression.anonymous-record.copy-and-update) `{| e with f1 = e1; …; fn = en |}` as `let v = e in r`, where `v` is a name used nowhere else and `r` is the [anonymous record expression](#term.expression.anonymous-record) that has `f = e` for each [field](#term.field) named and `g = v.g` for every field `g` of the [static type](06-types.md#term.type.static) of `e` that is not named. *(Set 0052)*

<a id="rule.anonymous-copy-and-update.source-type"></a>
> **[7.20.2/16]** [`CLEF3049`](diagnostics-catalog.md#CLEF3049) A program SHALL NOT write an [anonymous copy-and-update expression](#term.expression.anonymous-record.copy-and-update) `{| e with … |}` where the [static type](06-types.md#term.type.static) of `e` is neither a [record type](06-types.md#term.type.definition.record) nor an [anonymous record type](06-types.md#term.type.static.anonymous-record). *(Set 0052)*

<a id="rule.record-copy.type"></a>
**[7.20.2/17]** The implementation SHALL give the [copy expression](#term.expression.record.copy) `{ e }` the [static type](06-types.md#term.type.static) of `e`. *(Set 0056)*

<a id="rule.record-copy.record-only"></a>
> **[7.20.2/18]** [`CLEF3049`](diagnostics-catalog.md#CLEF3049) A program SHALL NOT write a [copy expression](#term.expression.record.copy) `{ e }` where the [static type](06-types.md#term.type.static) of `e` is not a [record type](06-types.md#term.type.definition.record). *(Set 0056)*

<a id="rule.record-copy.makes-new-record"></a>
**[7.20.2/19]** Where the [value](#term.value) of the [copy expression](#term.expression.record.copy) `{ e }` is [demanded](#term.demand), the implementation SHALL demand `e` and make a record of its type in which each [field](#term.field) that is not a [mutable field](#term.mutable-storage.field) has the element that the record `e` has for it, and each mutable field is new [mutable storage](#term.mutable-storage) that holds what that field of the record `e` holds at that time. *(Set 0056)*

<a id="rule.record-copy.evaluates-no-field"></a>
**[7.20.2/20]** The implementation SHALL NOT evaluate, in making the record of a [copy expression](#term.expression.record.copy), the element of any [field](#term.field) or what any [mutable field](#term.mutable-storage.field) holds. *(Set 0056)*

<a id="rule.field-access.type-from-fields"></a>
**[7.20.2/21]** Where [unification](06-types.md#term.unification) of a whole definition leaves a [type variable](06-types.md#term.type.static.variable) as the [static type](06-types.md#term.type.static) of `e` in a [field access](#term.expression.field-access) `e.f`, the implementation SHALL make that type variable a [record type](06-types.md#term.type.definition.record) made of the [record definition](06-types.md#term.type.definition.record) that is written last among those in [scope](#term.scope) that have every [field](#term.field) that the definition accesses on a value of that type variable. *(Set 0116)*

<a id="rule.field-access.some-record"></a>
> **[7.20.2/22]** [`CLEF4044`](diagnostics-catalog.md#CLEF4044) A program SHALL NOT write a [field access](#term.expression.field-access) `e.f`, where [unification](06-types.md#term.unification) of the whole definition leaves the type of `e` a [type variable](06-types.md#term.type.static.variable), with a [field](#term.field) `f` that no [record definition](06-types.md#term.type.definition.record) in [scope](#term.scope) has. *(Set 0116)*
> *Diagnostic `CLEF4044` (`diag.CCS8702`):* A field is named that no record definition in scope has.

<a id="rule.field-access.one-record"></a>
> **[7.20.2/23]** [`CLEF4045`](diagnostics-catalog.md#CLEF4045) A program SHALL NOT access, on values of one [type variable](06-types.md#term.type.static.variable) that [unification](06-types.md#term.unification) of the whole definition leaves, [fields](#term.field) that no one [record definition](06-types.md#term.type.definition.record) in [scope](#term.scope) has together. *(Set 0116)*
> *Diagnostic `CLEF4045` (`diag.CCS8703`):* No one record definition in scope has every field named.

<a id="rule.require-qualified-access.record-not-inferred"></a>
**[7.20.2/24]** The implementation SHALL NOT select a [record definition](06-types.md#term.type.definition.record) that has the [requireQualifiedAccess trait](06-types.md#term.type-trait.require-qualified-access) from bare [field](#term.field) names alone, in a [record expression](#term.expression.record), a [record pattern](#term.pattern.record), or a [field access](#term.expression.field-access) on a type not yet known, where neither a required type nor a qualified field `T.X` names that definition. *(exception to [`rule.record-expression.type`](#rule.record-expression.type), [`rule.field-access.type-from-fields`](#rule.field-access.type-from-fields); Set 0138)*

<a id="rule.no-copy.no-implicit-copy"></a>
> **[7.20.2/25]** [`CLEF4049`](diagnostics-catalog.md#CLEF4049) A program SHALL NOT copy a [value](#term.value) whose [static type](06-types.md#term.type.static) is made of a [type definition](06-types.md#term.type.definition) with the [noCopy trait](06-types.md#term.type-trait.no-copy) implicitly, by binding an existing name to another name, passing it by value as an argument, capturing it by value in a function, or making it an element of another value. *(Set 0142)*
> *Diagnostic `CLEF4049` (`diag.no-copy.implicit-copy`):* A value of a type with the `noCopy` trait is implicitly copied by binding, passing, capturing, or placing it as an element.

<a id="rule.no-copy.explicit-copy-allowed"></a>
> **[7.20.2/26]** A program MAY write an explicit [copy expression](#term.expression.record.copy) `{ e }` or [copy-and-update expression](#term.expression.record.copy-and-update) `{ e with … }` on a record whose [record definition](06-types.md#term.type.definition.record) has the [noCopy trait](06-types.md#term.type-trait.no-copy). *(exception to [`rule.no-copy.no-implicit-copy`](#rule.no-copy.no-implicit-copy); Set 0142)*

<a id="rule.field-access.multi-field-order-independent"></a>
**[7.20.2/27]** Where a definition accesses two or more [fields](#term.field) on values of one [type variable](06-types.md#term.type.static.variable) left by [unification](06-types.md#term.unification) of the whole definition, the implementation SHALL select the [record definition](06-types.md#term.type.definition.record) written last among those in [scope](#term.scope) that define all of those fields together, regardless of the order in which the [field accesses](#term.expression.field-access) are written. *(Set 0191)*

<a id="rule.copy-and-update.type-from-fields"></a>
**[7.20.2/28]** Where [unification](06-types.md#term.unification) of a whole definition leaves a [type variable](06-types.md#term.type.static.variable) as the [static type](06-types.md#term.type.static) of `r` in a [copy-and-update expression](#term.expression.record.copy-and-update) `{ r with f1 = e1; ... }`, the implementation SHALL make that type variable the [record type](06-types.md#term.type.definition.record) of the record definition written last among those in [scope](#term.scope) that have every [field](#term.field) updated in that expression or accessed on values of that type variable in the definition. *(Set 0199)*

<a id="rule.copy-and-update.some-record"></a>
> **[7.20.2/29]** [`CLEF4044`](diagnostics-catalog.md#CLEF4044) A program SHALL NOT write a [copy-and-update expression](#term.expression.record.copy-and-update) `{ r with ... }`, where [unification](06-types.md#term.unification) of the whole definition leaves the type of `r` a [type variable](06-types.md#term.type.static.variable), naming a [field](#term.field) that no [record definition](06-types.md#term.type.definition.record) in [scope](#term.scope) has. *(Set 0199)*
> *Diagnostic `CLEF4044` (`diag.CCS8702`):* A field is named that no record definition in scope has.

<a id="rule.copy-and-update.one-record"></a>
> **[7.20.2/30]** [`CLEF4045`](diagnostics-catalog.md#CLEF4045) A program SHALL NOT write a [copy-and-update expression](#term.expression.record.copy-and-update) `{ r with ... }` on a value whose [type variable](06-types.md#term.type.static.variable) is left by [unification](06-types.md#term.unification) of the whole definition where no one [record definition](06-types.md#term.type.definition.record) in [scope](#term.scope) has together all [fields](#term.field) updated in the expression and accessed on that type variable in the definition. *(Set 0199)*
> *Diagnostic `CLEF4045` (`diag.CCS8703`):* No one record definition in scope has every field named.

<a id="rule.anonymous-copy-and-update.updated-fields-do-not-infer-source"></a>
**[7.20.2/31]** The implementation SHALL NOT use the [field](#term.field) names written after `with` in an [anonymous copy-and-update expression](#term.expression.anonymous-record.copy-and-update) `{| r with f1 = e1; ... |}` to infer a [record type](06-types.md#term.type.definition.record) for `r`. *(Set 0220)*

<a id="rule.anonymous-copy-and-update.known-source"></a>
> **[7.20.2/32]** [`CLEF4060`](diagnostics-catalog.md#CLEF4060) A program SHALL NOT write an [anonymous copy-and-update expression](#term.expression.anonymous-record.copy-and-update) `{| r with ... |}` where [unification](06-types.md#term.unification) of the whole definition (including resolution of field accesses and nominal updates on `r`) still leaves the [static type](06-types.md#term.type.static) of `r` as an unfixed [type variable](06-types.md#term.type.static.variable). *(Set 0220)*
> *Diagnostic `CLEF4060` (`diag.anonymous-copy-and-update.unknown-source`):* Unification of a definition leaves the source expression of an anonymous copy-and-update expression as an unfixed type variable rather than a concrete record or anonymous record type.

<a id="sec.expressions.unions"></a>
## 7.21 Unions

The cases of a union, and the expression and the pattern written with them.

### 7.21.1 Rules

<a id="rule.union.case-scope"></a>
**[7.21.1/1]** The implementation SHALL give the name of each [case](06-types.md#term.type.definition.union.case) the [scope](#term.scope) of the [union definition](06-types.md#term.type.definition.union) it is written in, for use as an [expression](#term.expression) and as a [pattern](#term.pattern). *(Set 0053)*

<a id="rule.union-case-expression.type"></a>
**[7.21.1/2]** The implementation SHALL give a [union case expression](#term.expression.union-case) a [union type](06-types.md#term.type.definition.union) made of the [union definition](06-types.md#term.type.definition.union) in which its [case](06-types.md#term.type.definition.union.case) is written. *(Set 0053)*

<a id="rule.union-case.argument-count"></a>
> **[7.21.1/3]** [`CLEF4053`](diagnostics-catalog.md#CLEF4053) A program SHALL NOT write a [union case expression](#term.expression.union-case) with a number of arguments, or a [union case pattern](#term.pattern.union-case) with a number of patterns, different from the number of [fields](#term.field) of the [case](06-types.md#term.type.definition.union.case). *(Set 0053)*
> *Diagnostic `CLEF4053` (`diag.union.case-count`):* A case is written with a number of arguments, or of patterns, different from the number of its fields.

<a id="rule.union-case-expression.argument-type"></a>
> **[7.21.1/4]** [`CLEF3049`](diagnostics-catalog.md#CLEF3049) A program SHALL NOT give, as an argument of a [union case expression](#term.expression.union-case), an expression whose [static type](06-types.md#term.type.static) is not the type that the [field](#term.field) in the same place has in the union type. *(Set 0053)*

<a id="rule.pattern.name-is-case"></a>
**[7.21.1/5]** The implementation SHALL read a name written as a [pattern](#term.pattern) as a [union case pattern](#term.pattern.union-case) where the name begins with an uppercase letter and is the name of a [case](06-types.md#term.type.definition.union.case) in [scope](#term.scope), and as a [variable pattern](#term.pattern.variable) otherwise. *(Set 0053)*

<a id="rule.pattern.union-case.matches"></a>
**[7.21.1/6]** To match against the [union case pattern](#term.pattern.union-case) `C` or `C (p1, …, pn)`, the implementation SHALL [demand](#term.demand) which [case](06-types.md#term.type.definition.union.case) the [value](#term.value) is of and no element of it, take the value not to match where its case is not `C`, and otherwise match each element against the pattern in the same place, in the order written, stop at the first that does not match, and take the value to match where every element does. *(Set 0053)*

<a id="rule.pattern.union-case.type"></a>
> **[7.21.1/7]** [`CLEF3049`](diagnostics-catalog.md#CLEF3049) A program SHALL NOT match a [union case pattern](#term.pattern.union-case) against something whose [static type](06-types.md#term.type.static) is not a union type made of the [union definition](06-types.md#term.type.definition.union) in which the [case](06-types.md#term.type.definition.union.case) is written. *(Set 0053)*

<a id="rule.union-case.alone-is-function"></a>
**[7.21.1/8]** Where the name of a [case](06-types.md#term.type.definition.union.case) that has `n` [fields](#term.field), with `n` greater than 0, is written in an [expression](#term.expression) with no argument, the implementation SHALL treat it as the [function expression](#term.expression.function) `fun (x1, …, xn) -> C (x1, …, xn)`, where `C` is the case and each `x` is a name the program cannot write. *(exception to [`rule.union-case.argument-count`](#rule.union-case.argument-count); Set 0070)*

<a id="rule.pattern.union-case.by-field-name.matches"></a>
**[7.21.1/9]** To match against the [case pattern by field name](#term.pattern.union-case.by-field-name) `C (f1 = p1; …; fk = pk)`, the implementation SHALL [demand](#term.demand) which [case](06-types.md#term.type.definition.union.case) the [value](#term.value) is of, take the value not to match where its case is not `C`, and otherwise match the element for each [field](#term.field) named against the pattern written for it, in the order written, stop at the first that does not match, and take the value to match where every one does. *(Set 0071)*

<a id="rule.pattern.union-case.by-field-name.may-omit"></a>
> **[7.21.1/10]** A program MAY write a [case pattern by field name](#term.pattern.union-case.by-field-name) that names fewer [fields](#term.field) than the [case](06-types.md#term.type.definition.union.case) has. *(exception to [`rule.union-case.argument-count`](#rule.union-case.argument-count); Set 0071)*

<a id="rule.pattern.union-case.by-field-name.field-exists"></a>
> **[7.21.1/11]** [`CLEF4057`](diagnostics-catalog.md#CLEF4057) A program SHALL NOT name, in a [case pattern by field name](#term.pattern.union-case.by-field-name), a [field](#term.field) that the [case](06-types.md#term.type.definition.union.case) does not have. *(Set 0071)*
> *Diagnostic `CLEF4057` (`diag.union.no-such-field`):* A case pattern names a field that the case does not have.

<a id="rule.pattern.union-case.by-field-name.field-once"></a>
> **[7.21.1/12]** [`CLEF4056`](diagnostics-catalog.md#CLEF4056) A program SHALL NOT name one [field](#term.field) twice in a [case pattern by field name](#term.pattern.union-case.by-field-name). *(Set 0071)*
> *Diagnostic `CLEF4056` (`diag.union.field-twice`):* A case pattern names one field twice.

<a id="rule.union-case.qualified"></a>
**[7.21.1/13]** The implementation SHALL read `T.C`, written as an [expression](#term.expression) or as a [pattern](#term.pattern), as the [case](06-types.md#term.type.definition.union.case) `C` of a [union definition](06-types.md#term.type.definition.union), where `T` is the name of that definition or of a [type abbreviation](06-types.md#term.type.definition.abbreviation) of a type made of it, whatever the name `C` alone stands for there. *(Set 0073)*

<a id="rule.union-case.qualified.case-exists"></a>
> **[7.21.1/14]** [`CLEF4058`](diagnostics-catalog.md#CLEF4058) A program SHALL NOT write `T.C`, where `T` names a union type, with a `C` that is not a [case](06-types.md#term.type.definition.union.case) of the [union definition](06-types.md#term.type.definition.union) that type is made of. *(Set 0073)*
> *Diagnostic `CLEF4058` (`diag.union.no-such-case`):* A case is written after the name of a union type that has no case of that name.

<a id="rule.require-qualified-access.case-not-in-scope"></a>
**[7.21.1/15]** The implementation SHALL NOT give the name of a [case](06-types.md#term.type.definition.union.case) a [scope](#term.scope) where its [union definition](06-types.md#term.type.definition.union) has the [requireQualifiedAccess trait](06-types.md#term.type-trait.require-qualified-access). *(exception to [`rule.union.case-scope`](#rule.union.case-scope); Set 0074)*

<a id="rule.require-qualified-access.case-alone-in-pattern"></a>
> **[7.21.1/16]** [`CLEF4059`](diagnostics-catalog.md#CLEF4059) A program SHALL NOT write, as a [pattern](#term.pattern) on a value of a union type whose definition has the [requireQualifiedAccess trait](06-types.md#term.type-trait.require-qualified-access), a name alone that is the name of a [case](06-types.md#term.type.definition.union.case) of that definition. *(exception to [`rule.pattern.name-is-case`](#rule.pattern.name-is-case); Set 0074)*
> *Diagnostic `CLEF4059` (`diag.require-qualified-access.case-alone`):* A pattern is the name alone of a case of a union that has the `requireQualifiedAccess` trait, on a value of that union.

### 7.21.2 Additional diagnostics

<a id="diag.union.case-twice"></a>
- **[7.21.2/1]** [`CLEF4055`](diagnostics-catalog.md#CLEF4055) (`diag.union.case-twice`): Two cases of one union definition have the same name.
<a id="diag.union.case-not-uppercase"></a>
- **[7.21.2/2]** [`CLEF4054`](diagnostics-catalog.md#CLEF4054) (`diag.union.case-not-uppercase`): The name of a case begins with a character that is not an uppercase letter.

<a id="sec.expressions.enumerations"></a>
## 7.22 Enumerations

The constants of an enumeration, how a program names one, and how two are compared.

### 7.22.1 Rules

<a id="rule.enumeration.constant-qualified"></a>
**[7.22.1/1]** The implementation SHALL let an [enumeration constant](06-types.md#term.type.definition.enumeration.constant) be named, as an [expression](#term.expression) and as a [pattern](#term.pattern), only with the name of its [enumeration](06-types.md#term.type.definition.enumeration) before it, as in `Access.Read`. *(Set 0057)*

<a id="rule.enumeration.constant-type"></a>
**[7.22.1/2]** The implementation SHALL give an [enumeration constant](06-types.md#term.type.definition.enumeration.constant) written as an [expression](#term.expression) the type made of its [enumeration](06-types.md#term.type.definition.enumeration). *(Set 0057)*

<a id="rule.enumeration.from-integer"></a>
**[7.22.1/3]** The implementation SHALL give `enum<E> n`, where `E` is an [enumeration](06-types.md#term.type.definition.enumeration), the [value](#term.value) of the type made of `E` whose integer is the value of `n`, whether or not an [enumeration constant](06-types.md#term.type.definition.enumeration.constant) names it. *(Set 0057)*

<a id="rule.enumeration.from-integer-type"></a>
> **[7.22.1/4]** [`CLEF3049`](diagnostics-catalog.md#CLEF3049) A program SHALL NOT apply `enum<E>` to an argument whose [static type](06-types.md#term.type.static) is neither `int` with the [measure](06-types.md#term.measure) `1`, where the constants of `E` are integers, nor the [character type](06-types.md#term.type.static.character), where they are characters. *(Set 0057)*

<a id="rule.enumeration.open"></a>
**[7.22.1/5]** The implementation SHALL NOT take a [value](#term.value) of a type made of an [enumeration](06-types.md#term.type.definition.enumeration) to be one of its [enumeration constants](06-types.md#term.type.definition.enumeration.constant) unless it has shown that it is. *(Set 0057)*

<a id="rule.pattern.enumeration-constant"></a>
**[7.22.1/6]** The implementation SHALL read an [enumeration constant](06-types.md#term.type.definition.enumeration.constant) written as a [pattern](#term.pattern) as a [constant pattern](#term.pattern.constant), which a [value](#term.value) equal to that constant matches. *(Set 0057)*

<a id="rule.enumeration.to-integer"></a>
**[7.22.1/7]** The implementation SHALL give `int e`, where the [static type](06-types.md#term.type.static) of `e` is made of an [enumeration](06-types.md#term.type.definition.enumeration), the [value](#term.value) of the type `int` with the [measure](06-types.md#term.measure) `1` that is the integer of the value of `e`; a character counts as its scalar value. *(Set 0072)*

<a id="rule.enumeration.bitwise"></a>
**[7.22.1/8]** Where each operand of a [bitwise and](#term.bitwise.and), a [bitwise or](#term.bitwise.or), an [exclusive or](#term.bitwise.exclusive-or) or a [complement](#term.bitwise.complement) has the type made of one [enumeration](06-types.md#term.type.definition.enumeration) whose [enumeration constants](06-types.md#term.type.definition.enumeration.constant) are integers, the implementation SHALL give the operation that type, and as its [value](#term.value) the one whose integer is the result of the operation on the integers of the operands. *(exception to [`rule.bitwise.type`](#rule.bitwise.type); Set 0076)*

### 7.22.2 Additional diagnostics

<a id="diag.enumeration.constant-twice"></a>
- **[7.22.2/1]** [`CLEF4019`](diagnostics-catalog.md#CLEF4019) (`diag.enumeration.constant-twice`): Two constants of one enumeration have the same name.
<a id="diag.enumeration.constant-value"></a>
- **[7.22.2/2]** [`CLEF4020`](diagnostics-catalog.md#CLEF4020) (`diag.enumeration.constant-value`): A constant of an enumeration is given something that is not a constant expression over the constants written before it and literal definitions (sets 77 and 88) or a character literal, or the constants of one enumeration are not all given the same of the two.
<a id="diag.enumeration.header-form"></a>
- **[7.22.2/3]** [`CLEF4023`](diagnostics-catalog.md#CLEF4023) (`diag.enumeration.header-form`): The header function of an enumeration is not `fun i -> e` with one name and a constant expression that names nothing but that name and literal definitions.
<a id="diag.enumeration.constant-without-value"></a>
- **[7.22.2/4]** [`CLEF4022`](diagnostics-catalog.md#CLEF4022) (`diag.enumeration.constant-without-value`): A constant of an enumeration is written with no value where nothing gives it one: the enumeration has no header function, or a constant before it has a value.
<a id="diag.enumeration.constant-not-computable"></a>
- **[7.22.2/5]** [`CLEF4021`](diagnostics-catalog.md#CLEF4021) (`diag.enumeration.constant-not-computable`): The header function at the position of a constant, or the constant expression written for a constant, has no value.

<a id="sec.expressions.option-and-result"></a>
## 7.23 Option and result

The two union definitions that are in scope in every program.

### 7.23.1 Rules

<a id="rule.option.supplied"></a>
**[7.23.1/1]** The implementation SHALL supply, in [scope](#term.scope) throughout every program, the [union](06-types.md#term.type.definition.union) `type Option<'T> = None | Some of 'T`, with its [cases](06-types.md#term.type.definition.union.case) in that order. *(Set 0058)*

<a id="rule.option.alias-supplied"></a>
**[7.23.1/2]** The implementation SHALL supply, in [scope](#term.scope) throughout every program, the [abbreviation](06-types.md#term.type.definition.abbreviation) `type option<'T> = Option<'T>`. *(Set 0058)*

<a id="rule.result.supplied"></a>
**[7.23.1/3]** The implementation SHALL supply, in [scope](#term.scope) throughout every program, the [union](06-types.md#term.type.definition.union) `type Result<'T, 'E> = Ok of 'T | Error of 'E`, with its [cases](06-types.md#term.type.definition.union.case) in that order. *(Set 0058)*

<a id="rule.result.operations.supplied"></a>
**[7.23.1/4]** The implementation SHALL supply in [scope](#term.scope) the `Result` module operations `Result.map<'a, 'b, 'e> : ('a -> 'b) -> Result<'a, 'e> -> Result<'b, 'e>`, `Result.mapError<'a, 'e, 'f> : ('e -> 'f) -> Result<'a, 'e> -> Result<'a, 'f>`, `Result.bind<'a, 'b, 'e> : ('a -> Result<'b, 'e>) -> Result<'a, 'e> -> Result<'b, 'e>`, `Result.defaultValue<'a, 'e> : 'a -> Result<'a, 'e> -> 'a`, `Result.defaultWith<'a, 'e> : ('e -> 'a) -> Result<'a, 'e> -> 'a`, `Result.iter<'a, 'e> : ('a -> unit) -> Result<'a, 'e> -> unit`, `Result.isOk<'a, 'e> : Result<'a, 'e> -> bool`, and `Result.isError<'a, 'e> : Result<'a, 'e> -> bool`. *(Set 0181)*

<a id="rule.result.operations.deferred-operands"></a>
**[7.23.1/5]** When any `Result` module operation is [demanded](#term.demand), the implementation SHALL NOT force unused callbacks, fallbacks, or payloads beyond inspecting the input `Result`'s case tag and evaluating only the branch selected by that case. *(Set 0181)*

<a id="rule.result.operations.payload-preservation"></a>
**[7.23.1/6]** Where a `Result` module operation preserves an untouched `Ok` or `Error` payload (as in `Result.map`, `Result.mapError`, and `Result.bind`), the implementation SHALL retain that payload's exact value, dimensional [static type](06-types.md#term.type.static), and resource identity without unauthorized conversion. *(Set 0181)*

<a id="rule.option.operations.supplied"></a>
**[7.23.1/7]** The implementation SHALL supply in [scope](#term.scope) the total `Option` module operations `isSome`, `isNone`, `map`, `map2`, `map3`, `bind`, `flatten`, `defaultValue`, `defaultWith`, `orElse`, `orElseWith`, `fold`, `foldBack`, `filter`, `exists`, `forall`, `iter`, `toList`, and `toArray`, decomposed over the `None` and `Some` cases of `Option<'T>`. *(Set 0187)*

<a id="rule.option.operations.deferred-operands"></a>
**[7.23.1/8]** When any `Option` module operation is [demanded](#term.demand), the implementation SHALL NOT force unused callbacks, fallback values, `defaultWith` thunks, or unselected payloads beyond inspecting the input `Option`'s case tag. *(Set 0187)*

<a id="rule.option.get.partial"></a>
**[7.23.1/9]** The implementation SHALL supply `Option.get : Option<'T> -> 'T` as a [partial](#term.partial) operation that gives the carried payload where its argument is `Some` and has no value where its argument is `None`. *(Set 0187)*

<a id="rule.option.get.required"></a>
**[7.23.1/10]** The implementation SHALL enforce the `Some` [obligation](03-operation-placement.md#term.obligation) of `Option.get` as a [required proof](03-operation-placement.md#term.enforcement.static.required), permitting no unchecked read of an absent payload. *(Set 0187)*

<a id="rule.option.jsir-erasure-sound"></a>
**[7.23.1/11]** On the [JSIR compilation target](01-program-structure.md#term.setting.compilation.target.jsir), the implementation SHALL NOT erase `Option<'T>` (`None` as `undefined`, `Some x` as `x`) unless it proves at compile time that `undefined` cannot denote a `Some` payload at that instantiation. *(when [jsir](01-program-structure.md#term.setting.compilation.target.jsir); Set 0187)*

<a id="sec.expressions.lists"></a>
## 7.24 Lists

The union definition for a list, and the two forms written with `::`.

### 7.24.1 Rules

<a id="rule.list.supplied"></a>
**[7.24.1/1]** The implementation SHALL supply, in [scope](#term.scope) throughout every program, the [union](06-types.md#term.type.definition.union) `List<'T>` with two [cases](06-types.md#term.type.definition.union.case) in this order: `Empty`, with no field, and `::`, with a first field of the type `'T` and a second field of the type `List<'T>`. *(Set 0059)*

<a id="rule.list.alias-supplied"></a>
**[7.24.1/2]** The implementation SHALL supply, in [scope](#term.scope) throughout every program, the [abbreviation](06-types.md#term.type.definition.abbreviation) `type list<'T> = List<'T>`. *(Set 0059)*

<a id="rule.cons.is-case-expression"></a>
**[7.24.1/3]** The implementation SHALL read the [cons expression](#term.expression.union-case.cons) `e1 :: e2` as the [union case expression](#term.expression.union-case) of the case `::` whose first field is `e1` and whose second field is `e2`. *(Set 0059)*

<a id="rule.cons.groups-right"></a>
**[7.24.1/4]** The implementation SHALL read `a :: b :: c`, as a [cons expression](#term.expression.union-case.cons) and as a [cons pattern](#term.pattern.cons), as `a :: (b :: c)`. *(Set 0059)*

<a id="rule.pattern.cons.is-case-pattern"></a>
**[7.24.1/5]** Where the [static type](06-types.md#term.type.static) of the value matched is made of `List`, the implementation SHALL read the [cons pattern](#term.pattern.cons) `p1 :: p2` as the [union case pattern](#term.pattern.union-case) of the case `::` whose first pattern is `p1` and whose second pattern is `p2`. *(Set 0059)*

<a id="rule.cons.tail-evaluated"></a>
**[7.24.1/6]** Where the [value](#term.value) of the [cons expression](#term.expression.union-case.cons) `e1 :: e2` is [demanded](#term.demand), the implementation SHALL demand `e2` before it gives the list. *(exception to [`rule.demand.not-evaluated-for-being-an-element`](#rule.demand.not-evaluated-for-being-an-element); Set 0065)*

<a id="rule.list.operations.supplied"></a>
**[7.24.1/7]** The implementation SHALL supply in [scope](#term.scope) the total `List` module operations `empty`, `isEmpty`, `cons`, `map`, `filter`, `collect`, `fold`, `foldBack`, `exists`, `forall`, `contains`, `tryPick`, `tryFind`, `rev`, `append`, `length`, `sum`, `sumBy`, and `average` over `List<'T>` (`Empty | Cons`). *(Set 0208)*

<a id="rule.list.operations.deferred-operands"></a>
**[7.24.1/8]** When any `List` module operation is [demanded](#term.demand), the implementation SHALL NOT force unused arguments, payloads, mapper callbacks, or list tails beyond what the demanded result requires unless a valid strictness proof preserves all observable behavior. *(Set 0208)*

<a id="rule.list.non-empty-ops.partial"></a>
**[7.24.1/9]** The implementation SHALL supply `List.head`, `List.last`, `List.reduce`, `List.min`, `List.max`, `List.minBy`, and `List.maxBy` as [partial](#term.partial) operations defined only where their list argument is non-empty (`xs <> Empty`). *(Set 0208)*

<a id="rule.list.non-empty-ops.required"></a>
**[7.24.1/10]** The implementation SHALL enforce the non-empty list [obligation](03-operation-placement.md#term.obligation) of `List.head`, `List.last`, `List.reduce`, `List.min`, `List.max`, `List.minBy`, and `List.maxBy` as a [required proof](03-operation-placement.md#term.enforcement.static.required), emitting no runtime failure arm. *(Set 0208)*

<a id="rule.list.tail.partial"></a>
**[7.24.1/11]** The implementation SHALL supply `List.tail : 'T list -> 'T list` as a [partial](#term.partial) operation defined only where its list argument is non-empty (`xs <> Empty`), enforcing that [obligation](03-operation-placement.md#term.obligation) as a [required proof](03-operation-placement.md#term.enforcement.static.required). *(Set 0208)*

<a id="sec.expressions.arrays"></a>
## 7.25 Arrays and views

The array, the view of part of one, and the patterns that match them.

<a id="term.enumerable"></a>
### 7.25.1 enumerable

**[7.25.1/1]** A [value](#term.value) that a [cons pattern](#term.pattern.cons) separates into a first element and the rest: a list, an [array](#term.array), a [view](#term.view) or a value of the [string type](06-types.md#term.type.static.string).

<a id="rule.collections.additional-ops-supplied"></a>
**[7.25.1/2]** The implementation SHALL supply in [scope](#term.scope) `Seq.toArray` and `Seq.toList` over [sequences](#term.sequence), `Map.map`, `Map.filter`, `Map.change`, and `Map.count` over [maps](#term.map), `Set.count` over [sets](#term.set), `List.tryHead`, `List.tryLast`, `List.tryItem`, `List.sort`, and `List.sortBy` over lists, and `Array.sortInPlace` over writable [arrays](#term.array) (`CCS8020` on read-only arrays). *(Set 0237)*

<a id="term.array"></a>
### 7.25.2 array

**[7.25.2/1]** A [value](#term.value) with a fixed number of elements of one type, in order.

<a id="rule.array.supplied"></a>
**[7.25.2/2]** The implementation SHALL supply, in [scope](#term.scope) throughout every program, a [type definition](06-types.md#term.type.definition) `array<'T>`, whose values are the [arrays](#term.array) with elements of the type `'T`. *(Set 0060)*

<a id="rule.array.operations.supplied"></a>
**[7.25.2/3]** The implementation SHALL supply in [scope](#term.scope) the `Array` module operations `length`, `isEmpty`, `copy`, `map`, `mapi`, `filter`, `fold`, `foldBack`, `iter`, `iteri`, `exists`, `forall`, `contains`, `tryHead`, `tryLast`, `tryItem`, `tryFind`, `rev`, `append`, `concat`, `toList`, `toSeq`, `ofList`, `ofSeq`, `create`, and `init` over [arrays](#term.array) (with `create` and `init` enforcing `n >= 0` as a [required proof](03-operation-placement.md#term.enforcement.static.required)). *(Set 0216)*

<a id="rule.array.zero-create.zero-inhabited"></a>
> **[7.25.2/4]** [`CLEF7025`](diagnostics-catalog.md#CLEF7025) A program SHALL NOT call `Array.zeroCreate<'T> n` on an element type `'T` that is not `ZeroInhabited('T)` (and `n >= 0` is enforced as a [required proof](03-operation-placement.md#term.enforcement.static.required)). *(Set 0216)*

<a id="term.array.mutable"></a>
### 7.25.3 mutable array

**[7.25.3/1]** An [array](#term.array) made by a [mutable array expression](#term.expression.array.mutable). Each of its elements is a [mutable element](#term.mutable-storage.element). *(kind of [array](#term.array))*

<a id="rule.mutable-array.not-copied"></a>
**[7.25.3/2]** The implementation SHALL NOT make new [mutable storage](#term.mutable-storage) for an element of a [mutable array](#term.array.mutable) where the array is bound to a name, passed as an argument, captured by a function, made an element of a [value](#term.value) or stood for by a [view](#term.view): every use of that array, and of a view of it, reads and assigns the one element. *(Set 0061)*

<a id="term.view"></a>
### 7.25.4 view

**[7.25.4/1]** A [value](#term.value) that stands for consecutive elements of an [array](#term.array). It is not a copy: its elements are elements of the array.

<a id="rule.view.supplied"></a>
**[7.25.4/2]** The implementation SHALL supply, in [scope](#term.scope) throughout every program, a [type definition](06-types.md#term.type.definition) `View<'T>`, whose values are the [views](#term.view) of arrays with elements of the type `'T`. *(Set 0060)*

<a id="rule.view.same-elements"></a>
**[7.25.4/3]** The implementation SHALL NOT make new elements for a [view](#term.view): each element of a view is the element of the [array](#term.array) that it stands for. *(Set 0060)*

<a id="rule.view.disjoint.supplied"></a>
**[7.25.4/4]** The implementation SHALL supply the erased predicate `View.disjoint`, which holds where two [views](#term.view) share no overlapping storage. *(Set 0154)*

<a id="rule.view.disjoint.erased-only"></a>
> **[7.25.4/5]** [`CLEF5001`](diagnostics-catalog.md#CLEF5001) A program SHALL NOT call `View.disjoint` in an [executable context](04-erasable-contracts.md#term.context.executable): it is permitted only in an [erased contract context](04-erasable-contracts.md#term.context.contract.erased). *(when [executable context](04-erasable-contracts.md#term.context.executable); Set 0154)*

<a id="rule.view.operations.supplied"></a>
**[7.25.4/6]** The implementation SHALL supply in [scope](#term.scope) the `View` module operations `length`, `isEmpty`, `slice`, `asReadOnly`, `copyTo` (requiring `src.Length <= dst.Length` and writable destination under [access kinds](#term.access-kind)), `fold`, `iter`, `exists`, and `forall` over [views](#term.view). *(Set 0216)*

<a id="rule.view.soa5-predicates-supplied"></a>
**[7.25.4/7]** The implementation SHALL supply in [scope](#term.scope) the erased contract predicates `View.sameLength5` and `View.disjointAll5` over five heterogeneously typed `ReadOnlyView` columns for [structOfArrays trait](06-types.md#term.type-trait.struct-of-arrays) type invariants (extending `View.disjoint` with zero runtime checks emitted). *(Set 0231)*

<a id="rule.view.soa5-predicates-erased-only"></a>
> **[7.25.4/8]** [`CLEF5001`](diagnostics-catalog.md#CLEF5001) A program SHALL NOT invoke `View.sameLength5` or `View.disjointAll5` in executable code outside an erased contract context. *(Set 0231)*

### 7.25.5 Rules

<a id="rule.array-expression.type"></a>
**[7.25.5/1]** The implementation SHALL give the [array expression](#term.expression.array) `[ e1; …; en ]` the [static type](06-types.md#term.type.static) `array<T>`, where `T` is the static type of its elements. *(Set 0060)*

<a id="rule.array-expression.element-type"></a>
> **[7.25.5/2]** [`CLEF3049`](diagnostics-catalog.md#CLEF3049) A program SHALL NOT write an [array expression](#term.expression.array) with two elements of different [static types](06-types.md#term.type.static). *(Set 0060)*

<a id="rule.array-expression.makes"></a>
**[7.25.5/3]** Where the [value](#term.value) of the [array expression](#term.expression.array) `[ e1; …; en ]` is [demanded](#term.demand), the implementation SHALL give an [array](#term.array) of `n` elements, which are `e1` to `en` in that order. *(Set 0060)*

<a id="rule.pattern.array.matches"></a>
**[7.25.5/4]** The implementation SHALL treat the [array pattern](#term.pattern.array) `[ p1; …; pn ]` as matched by an [array](#term.array) or a [view](#term.view) that has exactly `n` elements, each of which matches the pattern in its place. *(Set 0060)*

<a id="rule.pattern.cons.on-array"></a>
**[7.25.5/5]** Where the [static type](06-types.md#term.type.static) of the value matched is `array<T>` or `View<T>`, the implementation SHALL treat the [cons pattern](#term.pattern.cons) `p1 :: p2` as matched by a value that has at least one element, whose first element matches `p1`, and for which a [view](#term.view) of its other elements, in their order, matches `p2`. *(when [array](#term.array); Set 0060)*

<a id="rule.pattern.cons.enumerable-only"></a>
> **[7.25.5/6]** [`CLEF3049`](diagnostics-catalog.md#CLEF3049) A program SHALL NOT write a [cons pattern](#term.pattern.cons) where the [static type](06-types.md#term.type.static) of the value matched is not the type of an [enumerable](#term.enumerable). *(Set 0060)*

<a id="rule.mutable-array-expression.type"></a>
**[7.25.5/7]** The implementation SHALL give the [mutable array expression](#term.expression.array.mutable) `mutable [ e1; …; en ]` the [static type](06-types.md#term.type.static) that the [array expression](#term.expression.array) `[ e1; …; en ]` has. *(Set 0061)*

<a id="rule.mutable-array.initial-values"></a>
**[7.25.5/8]** Where the [value](#term.value) of the [mutable array expression](#term.expression.array.mutable) `mutable [ e1; …; en ]` is [demanded](#term.demand), the implementation SHALL demand `e1` to `en` in that order and make an array of `n` new [mutable elements](#term.mutable-storage.element) that hold their values. *(exception to [`rule.demand.not-evaluated-for-being-an-element`](#rule.demand.not-evaluated-for-being-an-element); Set 0061)*

<a id="rule.index.type"></a>
**[7.25.5/9]** The implementation SHALL give the [index expression](#term.expression.index) `e1.[e2]` the [static type](06-types.md#term.type.static) `T`, where the static type of `e1` is `array<T>` or `View<T>`. *(Set 0062)*

<a id="rule.index.operand-types"></a>
> **[7.25.5/10]** [`CLEF3049`](diagnostics-catalog.md#CLEF3049) A program SHALL NOT write an [index expression](#term.expression.index) `e1.[e2]` in which the [static type](06-types.md#term.type.static) of `e1` is not the type of an [array](#term.array) or a [view](#term.view) and is not `string`, or the static type of `e2` is not `int` with the [measure](06-types.md#term.measure) `1`. *(Set 0062)*

<a id="rule.index.demand"></a>
**[7.25.5/11]** Where the [value](#term.value) of the [index expression](#term.expression.index) `e1.[e2]` is [demanded](#term.demand), the implementation SHALL demand `e1`, then demand `e2`, and then demand the element at the place that the value of `e2` gives. *(Set 0062)*

<a id="rule.index.required"></a>
**[7.25.5/12]** The implementation SHALL enforce the [obligation](03-operation-placement.md#term.obligation) of an [index expression](#term.expression.index), and of an [assignment](#term.expression.assignment) to an element, as a [required proof](03-operation-placement.md#term.enforcement.static.required). *(Set 0062)*

<a id="rule.element-assignment.demand"></a>
**[7.25.5/13]** Where the [value](#term.value) of the [assignment](#term.expression.assignment) `e1.[e2] <- e3` is [demanded](#term.demand), the implementation SHALL demand `e1`, then `e2`, then `e3`, and then make the [mutable element](#term.mutable-storage.element) at the place that the value of `e2` gives hold the value of `e3` in place of the value it held. *(Set 0062)*

<a id="rule.element-assignment.partial"></a>
**[7.25.5/14]** The implementation SHALL treat the [assignment](#term.expression.assignment) `e1.[e2] <- e3` as a [partial](#term.partial) operation, which gives a [value](#term.value) where the place is not negative and is less than the number of elements. *(Set 0062)*

<a id="rule.element-assignment.same-type"></a>
> **[7.25.5/15]** [`CLEF3049`](diagnostics-catalog.md#CLEF3049) A program SHALL NOT write an [assignment](#term.expression.assignment) `e1.[e2] <- e3` in which the [static type](06-types.md#term.type.static) of `e3` is not the type of the elements of `e1`. *(Set 0062)*

<a id="rule.element-assignment.mutable-only"></a>
> **[7.25.5/16]** [`CLEF4029`](diagnostics-catalog.md#CLEF4029) A program SHALL NOT write an [assignment](#term.expression.assignment) `e1.[e2] <- e3` in which `e1` is not a [mutable array](#term.array.mutable) or a [view](#term.view) of one. *(Set 0062)*

<a id="rule.slice.type"></a>
**[7.25.5/17]** The implementation SHALL give the [slice expression](#term.expression.slice) `e.[lo..hi]` the [static type](06-types.md#term.type.static) `View<T>`, where the static type of `e` is `array<T>` or `View<T>`. *(Set 0067)*

<a id="rule.slice.operand-types"></a>
> **[7.25.5/18]** [`CLEF3049`](diagnostics-catalog.md#CLEF3049) A program SHALL NOT write a [slice expression](#term.expression.slice) `e.[lo..hi]` in which the [static type](06-types.md#term.type.static) of `e` is not the type of an [array](#term.array) or a [view](#term.view) and is not `string`, or the static type of `lo` or of `hi` is not `int` with the [measure](06-types.md#term.measure) `1`. *(Set 0067)*

<a id="rule.slice.demand"></a>
**[7.25.5/19]** Where the [value](#term.value) of the [slice expression](#term.expression.slice) `e.[lo..hi]` is [demanded](#term.demand), the implementation SHALL demand `e`, then `lo`, then `hi`, and give a [view](#term.view) of the elements of `e` at the places from the value of `lo` to the value of `hi`, both included and in their order, which has no element where `hi` is less than `lo`. *(Set 0067)*

<a id="rule.slice.omitted-bounds"></a>
**[7.25.5/20]** The implementation SHALL treat `e.[lo..]` as `e.[lo..n-1]`, `e.[..hi]` as `e.[0..hi]` and `e.[*]` as `e.[0..n-1]`, where `n` is the number of elements of `e`. *(Set 0067)*

<a id="rule.slice.required"></a>
**[7.25.5/21]** The implementation SHALL enforce the [obligation](03-operation-placement.md#term.obligation) of a [slice expression](#term.expression.slice) as a [required proof](03-operation-placement.md#term.enforcement.static.required). *(Set 0067)*

<a id="rule.string.treated-as-array"></a>
**[7.25.5/22]** In an [index expression](#term.expression.index), a [slice expression](#term.expression.slice), a [cons pattern](#term.pattern.cons) and an [array pattern](#term.pattern.array), the implementation SHALL treat a value of the [string type](06-types.md#term.type.static.string) as an [array](#term.array) of the [static type](06-types.md#term.type.static) `array<char>` that is not a [mutable array](#term.array.mutable), whose elements are the scalar values of the string, in their order. *(Set 0068)*

<a id="rule.string.slice-type"></a>
**[7.25.5/23]** The implementation SHALL give the [slice expression](#term.expression.slice) `e.[lo..hi]` the [static type](06-types.md#term.type.static) `string`, where the static type of `e` is `string`. *(when [string type](06-types.md#term.type.static.string); exception to [`rule.slice.type`](#rule.slice.type); Set 0068)*

<a id="rule.string.slice-gives-string"></a>
**[7.25.5/24]** Where the [value](#term.value) of the [slice expression](#term.expression.slice) `e.[lo..hi]` is [demanded](#term.demand) and the [static type](06-types.md#term.type.static) of `e` is `string`, the implementation SHALL demand `e`, then `lo`, then `hi`, and give the string of the scalar values of `e` at the places from the value of `lo` to the value of `hi`, both included and in their order, which is the empty string where `hi` is less than `lo`. *(when [string type](06-types.md#term.type.static.string); exception to [`rule.slice.demand`](#rule.slice.demand); Set 0068)*

<a id="rule.pattern.cons.on-string"></a>
**[7.25.5/25]** Where the [static type](06-types.md#term.type.static) of the value matched is `string`, the implementation SHALL treat the [cons pattern](#term.pattern.cons) `p1 :: p2` as matched by a string that has at least one scalar value, whose first scalar value, as a value of the [character type](06-types.md#term.type.static.character), matches `p1`, and for which the string of its other scalar values, in their order, matches `p2`. *(when [string type](06-types.md#term.type.static.string); exception to [`rule.pattern.cons.on-array`](#rule.pattern.cons.on-array); Set 0068)*

<a id="rule.array-comprehension.type"></a>
**[7.25.5/26]** The implementation SHALL give the [array comprehension](#term.expression.array.comprehension) `[ for p in s -> e ]` the [static type](06-types.md#term.type.static) `array<T>`, where `T` is the static type of `e`. *(Set 0069)*

<a id="rule.array-comprehension.is-array-expression"></a>
**[7.25.5/27]** Where the [value](#term.value) of the [array comprehension](#term.expression.array.comprehension) `[ for p in s -> e ]` is [demanded](#term.demand), the implementation SHALL go through `s` as the [for loop](#term.expression.loop.for) `for p in s do body` does, and treat the comprehension as the [array expression](#term.expression.array) `[ e1; …; en ]` that has one element for each time that loop would demand `body`, in that order, where each element is `e` with the names of `p` standing for what they would stand for in `body` that time. *(Set 0069)*

<a id="rule.array-comprehension.which-brackets"></a>
**[7.25.5/28]** The implementation SHALL read brackets `[ body ]` as an [array comprehension](#term.expression.array.comprehension) where `body` holds, outside any function and any inner brackets, a [yield expression](#term.expression.yield), a [loop](#term.expression.loop), or a [conditional expression](#term.expression.conditional) with no `else` branch. *(Set 0091)*

<a id="rule.array-comprehension.yield-allowed"></a>
> **[7.25.5/29]** A program MAY write [yield expressions](#term.expression.yield) in the body of an [array comprehension](#term.expression.array.comprehension) `[ body ]`. *(exception to [`rule.yield.only-in-sequence-expression`](#rule.yield.only-in-sequence-expression); Set 0091)*

<a id="rule.array-comprehension.yield-type"></a>
**[7.25.5/30]** The implementation SHALL give the [array comprehension](#term.expression.array.comprehension) `[ body ]` the [static type](06-types.md#term.type.static) `array<T>`, where `seq<T>` is the static type of the [sequence expression](#term.expression.sequence) `seq { body }`. *(Set 0091)*

<a id="rule.array-comprehension.yield-is-array-expression"></a>
**[7.25.5/31]** Where the [value](#term.value) of the [array comprehension](#term.expression.array.comprehension) `[ body ]` is [demanded](#term.demand), the implementation SHALL go through `body` as one [iteration](#term.sequence.iteration) of `seq { body }` does, to its end, and treat the comprehension as the [array expression](#term.expression.array) `[ e1; …; en ]` of the elements that iteration gives, in order. *(Set 0091)*

<a id="rule.array.non-empty-ops.partial"></a>
**[7.25.5/32]** The implementation SHALL supply `Array.head`, `Array.last`, `Array.reduce`, `Array.min`, `Array.max`, `Array.minBy`, and `Array.maxBy` as [partial](#term.partial) operations defined only where their [array](#term.array) argument is non-empty (`a.Length > 0`). *(Set 0216)*

<a id="rule.array.non-empty-ops.required"></a>
**[7.25.5/33]** The implementation SHALL enforce the non-empty [array](#term.array) [obligation](03-operation-placement.md#term.obligation) of `Array.head`, `Array.last`, `Array.reduce`, `Array.min`, `Array.max`, `Array.minBy`, and `Array.maxBy` as a [required proof](03-operation-placement.md#term.enforcement.static.required), emitting no runtime exception. *(Set 0216)*

<a id="rule.collections.equal-length-and-set-extremes-required"></a>
**[7.25.5/34]** The implementation SHALL supply `Set.minElement` and `Set.maxElement` (defined only where `Set.count s > 0`) and `List.zip`, `List.map2`, `List.fold2`, `Array.zip`, `Array.map2`, and `Array.iter2` (defined only where both input collections have equal length) as [partial](#term.partial) operations whose [obligations](03-operation-placement.md#term.obligation) are enforced as [required proofs](03-operation-placement.md#term.enforcement.static.required), emitting no runtime exception. *(Set 0237)*

<a id="sec.expressions.strings"></a>
## 7.26 Strings

What makes a string from other strings.

<a id="term.concatenation"></a>
### 7.26.1 concatenation

**[7.26.1/1]** The operation `a + b` on two values of the [string type](06-types.md#term.type.static.string). It gives the string made of the characters of `a` followed by those of `b`.

<a id="rule.concatenation.type"></a>
**[7.26.1/2]** Where both operands of `a + b` have the [static type](06-types.md#term.type.static) `string`, the implementation SHALL read it as a [concatenation](#term.concatenation) and give it the [string type](06-types.md#term.type.static.string). *(exception to [`rule.arithmetic.additive-type`](#rule.arithmetic.additive-type); Set 0078)*

<a id="rule.concatenation.value"></a>
**[7.26.1/3]** Where the [value](#term.value) of the [concatenation](#term.concatenation) `a + b` is [demanded](#term.demand), the implementation SHALL demand `a`, then `b`, and give the string that has the scalar values of `a`, in their order, followed by the scalar values of `b`, in their order. *(Set 0078)*

<a id="term.parse-error"></a>
### 7.26.2 ParseError

**[7.26.2/1]** The closed value-layout (`: struct`) core union `type ParseError : struct = | Empty | InvalidSyntax | Overflow` reporting why text parsing failed.

<a id="rule.numeric.parse-supplied"></a>
**[7.26.2/2]** The implementation SHALL supply in [scope](#term.scope) total, exception-free numeric parsing operations `Int.parse : string -> Result<int, ParseError>` and `Float.parse : string -> Result<float, ParseError>` over the flat value-layout [ParseError](#term.parse-error) union (`Empty`, `InvalidSyntax`, `Overflow`), keeping `try*` for single-cause `Option`-returning absence operations. *(Set 0237)*

### 7.26.3 Rules

<a id="rule.interpolated-string.type"></a>
**[7.26.3/1]** The implementation SHALL give an [interpolated string](#term.expression.interpolated-string) the [string type](06-types.md#term.type.static.string). *(Set 0079)*

<a id="rule.interpolated-string.hole-type"></a>
> **[7.26.3/2]** [`CLEF4052`](diagnostics-catalog.md#CLEF4052) A program SHALL NOT write a [hole](#term.expression.interpolated-string.hole) whose [static type](06-types.md#term.type.static) is not the [string type](06-types.md#term.type.static.string), the [character type](06-types.md#term.type.static.character), the [Boolean type](06-types.md#term.type.static.boolean) or a [numeric type](06-types.md#term.type.static.numeric). *(Set 0079)*
> *Diagnostic `CLEF4052` (`diag.interpolated-string.hole-type`):* A hole of an interpolated string has a type other than `string`, `char`, `bool` or a numeric type.

<a id="rule.interpolated-string.value"></a>
**[7.26.3/3]** Where the [value](#term.value) of an [interpolated string](#term.expression.interpolated-string) is [demanded](#term.demand), the implementation SHALL demand each of its [holes](#term.expression.interpolated-string.hole) once, in the order written, and give the string that has the scalar values of its literal parts and of the texts of its holes, in the order written. *(Set 0079)*

<a id="rule.interpolated-string.hole-text"></a>
**[7.26.3/4]** The implementation SHALL treat as the text of a [hole](#term.expression.interpolated-string.hole): for a string, that string; for a character, the string of that one character; for a Boolean, `true` or `false`; and for an integer, its decimal digits with no leading zero, with `-` before them where it is negative. *(Set 0079)*

<a id="rule.interpolated-string.real-text"></a>
**[7.26.3/5]** The implementation SHALL treat as the text of a [hole](#term.expression.interpolated-string.hole) of the [real kind](06-types.md#term.numeric-kind.real) the decimal numeral of the fewest digits that gives the same number where it is read as a number of the type of the hole, with `-` before it where the number is negative, and with nothing written for a [measure](06-types.md#term.measure). *(Set 0079)*

<a id="rule.interpolated-string.real-form"></a>
**[7.26.3/6]** The implementation SHALL write the numeral of a [hole](#term.expression.interpolated-string.hole) of the [real kind](06-types.md#term.numeric-kind.real) with a `.` and at least one digit on each side of it where the number is zero or its size is at least 10^-6 and less than 10^21, and otherwise as its digits, with a `.` after the first where there is more than one, followed by `e` and the power of ten. *(Set 0079)*

<a id="rule.interpolated-string.brace"></a>
**[7.26.3/7]** In a literal part of an [interpolated string](#term.expression.interpolated-string), the implementation SHALL read `{{` as the character `{` and `}}` as the character `}`. *(Set 0079)*

<a id="rule.interpolated-string.handler-mode"></a>
**[7.26.3/8]** Where the expected [static type](06-types.md#term.type.static) of an [interpolated string](#term.expression.interpolated-string) matches the `Run` return type of a unique [module](08-modules.md#term.module) in [scope](#term.scope) carrying the [interpolatedHandler module trait](08-modules.md#term.module-trait.interpolated-handler), the implementation SHALL elaborate the expression directly to `Init`, `AppendLiteral`, type-directed `AppendHole`, and `Run` calls keeping literal segments structurally separate from hole values. *(exception to [`rule.interpolated-string.type`](#rule.interpolated-string.type), [`rule.interpolated-string.hole-type`](#rule.interpolated-string.hole-type), [`rule.interpolated-string.value`](#rule.interpolated-string.value); Set 0182)*

<a id="rule.interpolated-string.handler-unambiguous"></a>
> **[7.26.3/9]** [`CLEF4014`](diagnostics-catalog.md#CLEF4014) A program SHALL NOT write an [interpolated string](#term.expression.interpolated-string) at a site where two or more [modules](08-modules.md#term.module) carrying the [interpolatedHandler module trait](08-modules.md#term.module-trait.interpolated-handler) match the expected target type. *(Set 0182)*

<a id="rule.interpolated-string.real-exponent-bounds"></a>
**[7.26.3/10]** For a [hole](#term.expression.interpolated-string.hole) of the [real kind](06-types.md#term.numeric-kind.real) formatted by default real-to-text conversion, the implementation SHALL use plain decimal notation where the number is zero or its magnitude lies in the interval `[10^-6, 10^21)`, and lowercase `e` scientific notation outside that interval, identically across native targets and the [JSIR compilation target](01-program-structure.md#term.setting.compilation.target.jsir). *(Set 0195)*

<a id="rule.string.operations.supplied"></a>
**[7.26.3/11]** The implementation SHALL supply in [scope](#term.scope) the `String` module operations `byteLength`, `charLength`, `isEmpty`, `tryItem`, `indexOf`, `slice`, `chars` (yielding a [sequence](#term.sequence) of [characters](06-types.md#term.type.static.character)), `concat`, `split`, `trim`, `startsWith`, `endsWith`, `contains`, `replace`, `map`, `iter`, `exists`, `forall`, `ofChars`, `toChars`, `toBytes`, `tryFromBytes`, and `fromBytes` over [strings](06-types.md#term.type.static.string). *(Set 0219)*

<a id="rule.string.length-semantics"></a>
**[7.26.3/12]** The implementation SHALL make `String.byteLength s` return the exact count of UTF-8 bytes encoding `s` and `String.charLength s` return the exact count of Unicode scalar values in `s` on every [compilation target](01-program-structure.md#term.setting.compilation.target), including [JSIR](01-program-structure.md#term.setting.compilation.target.jsir). *(Set 0219)*

<a id="rule.string.byte-conversions.snapshot"></a>
**[7.26.3/13]** The implementation SHALL NOT allow a mutation of an [array](#term.array) passed to `String.fromBytes` or `String.tryFromBytes`, or returned by `String.toBytes`, to alter any [string](06-types.md#term.type.static.string) value (each conversion produces an independent snapshot, and `String.tryFromBytes` returns `None` for byte sequences that are not well-formed UTF-8 after static byte-range `[0..255]` evidence is established). *(Set 0219)*

<a id="rule.string.from-bytes.required"></a>
**[7.26.3/14]** The implementation SHALL supply `String.fromBytes` as a [partial](#term.partial) operation whose `[0..255]` byte-range and well-formed UTF-8 [obligations](03-operation-placement.md#term.obligation) are enforced as [required proofs](03-operation-placement.md#term.enforcement.static.required), emitting no runtime exception. *(Set 0219)*

<a id="rule.string.numeric-format-supplied"></a>
**[7.26.3/15]** The implementation SHALL supply in [scope](#term.scope) `String.ofInt : int -> string` (base-10 formatting) and `String.ofFloat : float -> string` (using the exact shortest-round-trip decimal and scientific exponent bounds of interpolated real formatting identically on native and [JSIR](01-program-structure.md#term.setting.compilation.target.jsir) targets). *(Set 0237)*

<a id="sec.expressions.boolean"></a>
## 7.27 Boolean operations

The operations on the two values of the Boolean type.

### 7.27.1 Rules

<a id="rule.not.supplied"></a>
**[7.27.1/1]** The implementation SHALL supply the function `not`, and give it the [function type](06-types.md#term.type.static.function) `bool -> bool`. *(Set 0080)*

<a id="rule.not.value"></a>
**[7.27.1/2]** The implementation SHALL give the [application](#term.expression.application) `not a` the [value](#term.value) of the [conditional expression](#term.expression.conditional) `if a then false else true`. *(Set 0080)*

<a id="rule.not.in-constant-expression"></a>
> **[7.27.1/3]** A program MAY apply `not` in a [constant expression](#term.expression.constant). *(Set 0080)*

<a id="sec.expressions.sequences"></a>
## 7.28 Sequences

Values whose elements are computed as they are asked for, and the expression that makes one.

<a id="term.sequence"></a>
### 7.28.1 sequence

**[7.28.1/1]** A [value](#term.value) of a type `seq<T>`: elements of the type `T`, in an order, each computed when it is asked for.

<a id="rule.seq.producers.supplied"></a>
**[7.28.1/2]** The implementation SHALL supply the deferred [sequence](#term.sequence) producers `Seq.empty : seq<'T>`, `Seq.map : ('T -> 'U) -> seq<'T> -> seq<'U>`, `Seq.filter : ('T -> bool) -> seq<'T> -> seq<'T>`, `Seq.append : seq<'T> -> seq<'T> -> seq<'T>`, `Seq.collect : ('T -> seq<'U>) -> seq<'T> -> seq<'U>`, and `Seq.take : int -> seq<'T> -> seq<'T>`. *(Set 0157)*

<a id="rule.seq.producers.deferred"></a>
**[7.28.1/3]** Forming a [sequence](#term.sequence) with `Seq.map`, `Seq.filter`, `Seq.append`, `Seq.collect`, or `Seq.take` SHALL NOT pull elements from any input sequence or invoke any callback until an [iteration](#term.sequence.iteration) of the resulting sequence demands them, and each iteration runs independently from its start. *(Set 0157)*

<a id="rule.seq.take.at-most"></a>
**[7.28.1/4]** In each [iteration](#term.sequence.iteration) of `Seq.take count input`, the implementation SHALL yield at most `count` elements in order, pulling nothing from `input` where `count <= 0`, making no further pull once `count` elements have been yielded, and completing normally if `input` exhausts earlier. *(Set 0157)*

<a id="rule.seq.consumers.supplied"></a>
**[7.28.1/5]** The implementation SHALL supply the [sequence](#term.sequence) consumers `Seq.fold : ('S -> 'T -> 'S) -> 'S -> seq<'T> -> 'S`, `Seq.iter : ('T -> unit) -> seq<'T> -> unit`, `Seq.exists : ('T -> bool) -> seq<'T> -> bool`, `Seq.forall : ('T -> bool) -> seq<'T> -> bool`, `Seq.tryHead : seq<'T> -> Option<'T>`, and `Seq.tryPick : ('T -> Option<'U>) -> seq<'T> -> Option<'U>`. *(Set 0157)*

<a id="rule.seq.consumers.short-circuit"></a>
**[7.28.1/6]** Where a consumer result is [demanded](#term.demand), the implementation SHALL pull elements in order and stop pulling immediately once `Seq.exists` sees `true`, `Seq.forall` sees `false`, `Seq.tryHead` obtains one element, or `Seq.tryPick` sees `Some v`. *(Set 0157)*

<a id="term.sequence.iteration"></a>
### 7.28.2 iteration

**[7.28.2/1]** One going through a [sequence](#term.sequence), from its first element onward. It need not reach a last element. *(kind of [sequence](#term.sequence))*

<a id="rule.sequence.iteration.elements"></a>
**[7.28.2/2]** In an [iteration](#term.sequence.iteration) of the [sequence](#term.sequence) that `seq { body }` gives, the implementation SHALL [demand](#term.demand) `body` from its start, and give as the elements, in order, the [value](#term.value) of `e` each time a [yield expression](#term.expression.yield) `yield e` is demanded. *(Set 0090)*

<a id="rule.sequence.iteration.on-demand"></a>
**[7.28.2/3]** In an [iteration](#term.sequence.iteration), the implementation SHALL NOT [demand](#term.demand) more of the body than reaches the [yield expression](#term.expression.yield) that gives the element asked for; for the next element it goes on from that place. *(Set 0090)*

<a id="rule.sequence.iteration.independent"></a>
**[7.28.2/4]** The implementation SHALL begin each [iteration](#term.sequence.iteration) of a [sequence](#term.sequence) at the start of the body, with nothing kept from another iteration: every [expression](#term.expression) of the body is evaluated again, and [mutable storage](#term.mutable-storage) defined in the body is new. *(exception to [`rule.demand.evaluated-once`](#rule.demand.evaluated-once); Set 0090)*

<a id="term.element-position"></a>
### 7.28.3 element position

**[7.28.3/1]** A place in the body of a [sequence expression](#term.expression.sequence) or of an [array comprehension](#term.expression.array.comprehension). The body is in element position. Where an expression is in element position, so is each part of it that is a part of a [sequential expression](#term.expression.sequential), the body of a [loop](#term.expression.loop), a branch of a [conditional expression](#term.expression.conditional), an arm of a [match expression](#term.expression.match), or the body of a [definition expression](#term.expression.definition). No other place is one.

### 7.28.4 Rules

<a id="rule.sequence-expression.type"></a>
**[7.28.4/1]** The implementation SHALL give the [sequence expression](#term.expression.sequence) `seq { body }` the [static type](06-types.md#term.type.static) `seq<T>`, where `T` is the static type of the elements that the [yield expressions](#term.expression.yield) of `body` give. *(Set 0090)*

<a id="rule.yield.type"></a>
**[7.28.4/2]** In the body of one [sequence expression](#term.expression.sequence), the `e` of every `yield e` is required to have one [static type](06-types.md#term.type.static) `T`, and the `s` of every `yield! s` is required to be a [sequence](#term.sequence) or an [enumerable](#term.enumerable) whose elements have the type `T`; the implementation SHALL give each [yield expression](#term.expression.yield) the [unit type](06-types.md#term.type.static.unit). *(Set 0090)*

<a id="rule.yield.only-in-sequence-expression"></a>
> **[7.28.4/3]** [`CLEF4051`](diagnostics-catalog.md#CLEF4051) A program SHALL NOT write a [yield expression](#term.expression.yield) anywhere but in the body of a [sequence expression](#term.expression.sequence). *(Set 0090)*
> *Diagnostic `CLEF4051` (`diag.yield.outside-sequence-expression`):* A yield expression is written where no sequence expression encloses it.

<a id="rule.sequence-expression.deferred"></a>
**[7.28.4/4]** Where the [value](#term.value) of the [sequence expression](#term.expression.sequence) `seq { body }` is [demanded](#term.demand), the implementation SHALL NOT demand `body` or any part of it. *(Set 0090)*

<a id="rule.yield.delegation"></a>
**[7.28.4/5]** Where the [yield expression](#term.expression.yield) `yield! s` is [demanded](#term.demand), the implementation SHALL demand `s` once, and give each element of `s`, in order, as an element of the [sequence](#term.sequence), before it goes on with the body. *(Set 0090)*

<a id="rule.for.sequence"></a>
**[7.28.4/6]** Where `s` is a [sequence](#term.sequence), the implementation SHALL treat the [for loop](#term.expression.loop.for) `for p in s do body` as one [iteration](#term.sequence.iteration) of `s` that [demands](#term.demand) `body` once for each element that the [pattern](#term.pattern) `p` matches, in order. *(when [sequence](#term.sequence); Set 0090)*

<a id="rule.yield.implicit"></a>
**[7.28.4/7]** The implementation SHALL treat an [expression](#term.expression) `e` that is in [element position](#term.element-position), has no part in element position, and has a [static type](06-types.md#term.type.static) other than the [unit type](06-types.md#term.type.static.unit), as the [yield expression](#term.expression.yield) `yield e`: it is an [implicit yield](#term.expression.yield.implicit). *(Set 0091)*

<a id="rule.yield.implicit.with-written"></a>
> **[7.28.4/8]** A program MAY write, in one body, both [yield expressions](#term.expression.yield) written with `yield` and [implicit yields](#term.expression.yield.implicit). *(Set 0091)*

<a id="rule.yield.arrow"></a>
**[7.28.4/9]** The implementation SHALL treat `for p in s -> e`, written in [element position](#term.element-position), as the [for loop](#term.expression.loop.for) `for p in s do yield e`, whose body is a [yield expression](#term.expression.yield). *(Set 0092)*

<a id="rule.comparison.sequence-refused"></a>
> **[7.28.4/10]** [`CLEF4008`](diagnostics-catalog.md#CLEF4008) A program SHALL NOT apply a [comparison](#term.comparison) to operands whose [static type](06-types.md#term.type.static) is the type of a [sequence](#term.sequence). *(Set 0093)*

<a id="rule.sequence-range.type"></a>
**[7.28.4/11]** The implementation SHALL give a [sequence range expression](#term.expression.sequence.range) the [static type](06-types.md#term.type.static) `seq<T>`, where `T` is the integer static type of the bounds of its [range](#term.range). *(Set 0183)*

<a id="rule.sequence-range.iteration"></a>
**[7.28.4/12]** A [sequence range expression](#term.expression.sequence.range) is deferred on creation, and on each [iteration](#term.sequence.iteration) the implementation SHALL [demand](#term.demand) the first bound, the step where written, and the second bound once each, then yield each integer of the [range](#term.range) or [stepped range](#term.range.stepped) in order on demand. *(Set 0183)*

<a id="sec.expressions.map-and-set"></a>
## 7.29 Maps and sets

Persistent immutable arena-backed AVL `Map<'K, 'V>` and `Set<'T>` collections.

<a id="term.map"></a>
### 7.29.1 map

**[7.29.1/1]** A persistent immutable key-value collection `Map<'K, 'V>` backed by an arena-placed AVL tree ordered by [ordering](#term.comparison.ordering) on `'K`, with structural sharing and zero null links.

<a id="rule.map.supplied"></a>
**[7.29.1/2]** The implementation SHALL supply in [scope](#term.scope) the persistent immutable [map](#term.map) type `Map<'K, 'V>` requiring `'K : comparison` together with the total `Map` module operations `empty`, `isEmpty`, `tryFind`, `containsKey`, `add`, `remove`, `toList`, `toSeq`, `keys`, `values`, `fold`, `iter`, `forall`, `exists`, `ofList`, `ofSeq`, and `ofArray`. *(Set 0205)*

<a id="rule.map-and-set.sentinel-zero"></a>
**[7.29.1/3]** The implementation SHALL represent `Map.empty` and `Set.empty` as the zero-allocation, [ReadOnly](#term.access-kind.read-only) immutable sentinel at offset `0` (the arena floor) of any hosting [memory region](09-representation.md#term.region) with `height = 0` and no null links, testing emptiness by `height = 0` (`index = 0`) and never mutating the sentinel in place. *(Set 0205)*

<a id="term.set"></a>
### 7.29.2 set

**[7.29.2/1]** A persistent immutable element collection `Set<'T>` backed by an arena-placed AVL tree ordered by [ordering](#term.comparison.ordering) on `'T`, omitting the map value slot, with structural sharing and zero null links.

<a id="rule.set.supplied"></a>
**[7.29.2/2]** The implementation SHALL supply in [scope](#term.scope) the persistent immutable [set](#term.set) type `Set<'T>` requiring `'T : comparison` together with the total `Set` module operations `empty`, `isEmpty`, `singleton`, `contains`, `isSubset`, `isSuperset`, `add`, `remove`, `union`, `intersect`, `difference`, `toList`, `toSeq`, `toArray`, `fold`, `iter`, `forall`, `exists`, `ofList`, `ofSeq`, and `ofArray`. *(Set 0205)*

### 7.29.3 Rules

<a id="rule.map.find.partial"></a>
**[7.29.3/1]** The implementation SHALL supply `Map.find : 'K -> Map<'K, 'V> -> 'V` as a [partial](#term.partial) operation that gives the associated value where `Map.containsKey k m` holds and has no value where `k` is absent from `m`. *(Set 0205)*

<a id="rule.map.find.required"></a>
**[7.29.3/2]** The implementation SHALL enforce the key-presence [obligation](03-operation-placement.md#term.obligation) of `Map.find` as a [required proof](03-operation-placement.md#term.enforcement.static.required), permitting no unchecked absent-key lookup or runtime exception. *(Set 0205)*

<a id="sec.expressions.lazy"></a>
## 7.30 Lazy values

An expression kept unevaluated until a program asks for its value, and then evaluated once.

<a id="term.lazy-value"></a>
### 7.30.1 lazy value

**[7.30.1/1]** A [value](#term.value) of a type `Lazy<T>`: an [expression](#term.expression) of the type `T` that has not been evaluated, or, once it has been [forced](#term.lazy-value.force), the value it gave.

<a id="term.lazy-value.force"></a>
### 7.30.2 force

**[7.30.2/1]** To ask a [lazy value](#term.lazy-value) for the [value](#term.value) of its expression: `Lazy.force v`. *(kind of [lazy value](#term.lazy-value))*

<a id="rule.lazy.force.supplied"></a>
**[7.30.2/2]** The implementation SHALL supply the function `Lazy.force`, which [forces](#term.lazy-value.force) a [lazy value](#term.lazy-value). *(Set 0096)*

<a id="rule.lazy.force.type"></a>
**[7.30.2/3]** The argument of `Lazy.force` is required to have a [static type](06-types.md#term.type.static) `Lazy<T>`, and the implementation SHALL give the result the type `T`. *(Set 0096)*

<a id="rule.lazy.force.once"></a>
**[7.30.2/4]** The first time the [lazy value](#term.lazy-value) that `lazy e` made is [forced](#term.lazy-value.force), the implementation SHALL [demand](#term.demand) `e`, keep its [value](#term.value) and give it; at every later force of that lazy value it gives the kept value and evaluates nothing of `e`. *(Set 0096)*

<a id="term.incremental-value"></a>
### 7.30.3 incremental value

**[7.30.3/1]** A [value](#term.value) of a type `Incremental<T>`: a dependency-tracked, demand-driven computation of the type `T` that caches its result and selectively recomputes only when both stale and demanded.

<a id="rule.incremental.supplied"></a>
**[7.30.3/2]** The implementation SHALL supply the one-parameter [type definition](06-types.md#term.type.definition) `Incremental<'T>` for [incremental values](#term.incremental-value). *(Set 0149)*

<a id="rule.incremental.equality-required"></a>
> **[7.30.3/3]** [`CLEF4008`](diagnostics-catalog.md#CLEF4008) A program SHALL NOT form an [incremental value](#term.incremental-value) type `Incremental<T>` where `T` does not satisfy the [equality constraint](06-types.md#term.constraint.equality). *(Set 0149)*

<a id="rule.incremental.demand-and-order"></a>
**[7.30.3/4]** During stabilization, the implementation SHALL recompute only [incremental values](#term.incremental-value) that are both stale and demanded by a downstream observer, processing them in ascending dependency-height order. *(Set 0149)*

<a id="rule.incremental.cutoff"></a>
**[7.30.3/5]** Where a recomputed [incremental value](#term.incremental-value) equals its cached [value](#term.value) under its cutoff predicate, the implementation SHALL keep the cached value and stop propagating change from that node without clearing independent invalidations on shared dependents. *(Set 0149)*

<a id="rule.incremental.prelude-supplied"></a>
**[7.30.3/6]** The implementation SHALL supply in [scope](#term.scope) the `Incremental` module operations `var`, `set`, `map` and `zipWith` (under the default structural equality cutoff), `map1` and `map2` (accepting an explicit cutoff function), `bind`, `returnVal`, `read`, `stabilize`, `observe`, and `unobserve` over [incremental values](#term.incremental-value). *(Set 0230)*

<a id="rule.incremental.cutoff-attribute-retired"></a>
> **[7.30.3/7]** [`CLEF6003`](diagnostics-catalog.md#CLEF6003) A program SHALL NOT apply the retired `[<IncrementalCutoff>]` attribute (custom cutoffs on [incremental values](#term.incremental-value) use explicit cutoff function parameters such as `Incremental.map1`/`Incremental.map2` or a `signature ... end` `cutoff` member). *(Set 0230)*

<a id="term.reactor"></a>
### 7.30.4 reactor

**[7.30.4/1]** A closed, applicative subgraph of [incremental values](#term.incremental-value) whose nodes and edges are fixed at compile time and confined to a single latency domain, levelized into flat structure-of-arrays tables with no runtime priority queue or global runtime infrastructure.

<a id="rule.reactor.levelization-and-domain"></a>
**[7.30.4/2]** The implementation SHALL levelize every [reactor](#term.reactor) at compile time by node height into flat structure-of-arrays level tables iterated in ascending order within a single latency domain, using no runtime priority queue, no reference-counted tokens, and no global run-time infrastructure. *(Set 0230)*

<a id="rule.reactor.ports-arena-and-microsteps"></a>
**[7.30.4/3]** For every [reactor](#term.reactor), the implementation SHALL enforce balanced `QF_LRA` [fractional permissions](09-representation.md#term.fractional-permission) on ports (narrowing-only `ReadOnly` fan-out), represent absent ports as `Option<'T>`, place tag intermediates in a per-tag scratch [Arena region](09-representation.md#term.region.arena) reset at tag end, enforce a compile-time `QF_LIA` finite bound with canonical deterministic tie-break on same-tag microsteps, and skip execution of nodes with no downstream observer. *(Set 0230)*

<a id="rule.reactor.signal-tensor-fanout-and-offload"></a>
**[7.30.4/4]** Where a [reactor](#term.reactor) carries [DSP signal](06-types.md#term.signal) or [named tensor](06-types.md#term.named-tensor) port payloads, the implementation SHALL realize `ReadOnly` fan-out as zero-copy stride-descriptor relabeling (`CCS8566` on contiguity violations) and, under federated offload, enforce the RFC 0014 hardware-axis pins (`CCS8565`) and BAREWire physical stride reconciliation (`CCS8567`) without altering levelization, tag order, or port fractions. *(Set 0230)*

<a id="rule.reactor.associative-join"></a>
> **[7.30.4/5]** [`CLEF4062`](diagnostics-catalog.md#CLEF4062) A program SHALL NOT form a parallel [reactor](#term.reactor) join whose `combine` function is not declared in a [module signature](08-modules.md#term.module-signature) with a discharged associativity law (`prove` using `Proof.equals` or `Proof.equalsPointwise`) or whose port [fractional permissions](09-representation.md#term.fractional-permission) fail to rejoin to `1` in `QF_LRA`. *(Set 0230)*
> *Diagnostic `CLEF4062` (`diag.CCS8379`):* A parallel reactor join's `combine` function lacks a discharged associativity law via `prove` and `Proof.equals`/`Proof.equalsPointwise`, or its port fractional permissions fail to rejoin to `1` in `QF_LRA`.

<a id="term.observable-value"></a>
### 7.30.5 observable value

**[7.30.5/1]** A [value](#term.value) of a type `Observable<T>`: a producer-driven push stream that invokes registered observer continuations on each emission with no implicit cache or cutoff.

<a id="rule.observable.supplied"></a>
**[7.30.5/2]** The implementation SHALL supply the one-parameter [type definition](06-types.md#term.type.definition) `Observable<'T>` for [observable values](#term.observable-value) and the [type definition](06-types.md#term.type.definition) `Subscription` for [subscriptions](#term.subscription). *(Set 0179)*

<a id="rule.observable.no-equality-required"></a>
**[7.30.5/3]** The implementation SHALL NOT require the element [static type](06-types.md#term.type.static) `'T` of an [observable value](#term.observable-value) `Observable<'T>` to satisfy the [equality constraint](06-types.md#term.constraint.equality). *(Set 0179)*

<a id="rule.observable.delivery-unbounded"></a>
**[7.30.5/4]** On each emission of an [observable value](#term.observable-value), the implementation SHALL invoke every active observer continuation in subscription order with no implicit caching, cutoff, or coalescing. *(Set 0179)*

<a id="term.subscription"></a>
### 7.30.6 subscription

**[7.30.6/1]** An owner-scoped handle returned when subscribing an observer continuation to an [observable value](#term.observable-value), whose release deterministically unregisters that observer.

<a id="rule.observable.subscription-deterministic"></a>
**[7.30.6/2]** Where a [subscription](#term.subscription) is released or its owning scope or [memory region](09-representation.md#term.region) retires, the implementation SHALL unregister the observer deterministically without waiting for garbage collection or finalization. *(Set 0179)*

<a id="term.reactive-signal"></a>
### 7.30.7 reactive signal

**[7.30.7/1]** A settable reactive source `Reactive.Signal<'T>` under the `Reactive` module, desugaring to an [observable](#term.observable-value) invalidation emitter on `set` (with equality cutoff) and a tracked read dependency on `get`.

<a id="rule.reactive-signals.desugar-surface"></a>
**[7.30.7/2]** The implementation SHALL supply `Reactive.Signal<'T>`, `Reactive.Memo<'T>`, `Reactive.Effect`, `Reactive.Batch`, and `Reactive.Store<'T>` under the `Reactive` module as a surface layer desugaring directly to [observable values](#term.observable-value) and [incremental values](#term.incremental-value), with `Reactive.Store<'T>` desugaring to per-field [reactive signals](#term.reactive-signal). *(Set 0188)*

<a id="rule.reactive-signals.batch-coalescing"></a>
**[7.30.7/3]** Where signal writes execute inside `Reactive.Batch.run`, the implementation SHALL coalesce contained invalidations into a single ordinary [reactive effect](#term.reactive-effect) flush at batch completion while allowing any [reactive memo](#term.reactive-memo) demanded inside the batch to observe writes made so far. *(Set 0188)*

<a id="rule.reactive-signals.target-parity"></a>
**[7.30.7/4]** The implementation SHALL compile the [reactive signal](#term.reactive-signal), [reactive memo](#term.reactive-memo), and [reactive effect](#term.reactive-effect) surface identically from the same source across native targets and the [JSIR compilation target](01-program-structure.md#term.setting.compilation.target.jsir). *(Set 0188)*

<a id="term.reactive-memo"></a>
### 7.30.8 reactive memo

**[7.30.8/1]** A derived cached reactive computation `Reactive.Memo<'T>` under the `Reactive` module, desugaring to an [incremental value](#term.incremental-value) driven by tracked reads.

<a id="rule.reactive-signals.read-tracking-and-closures"></a>
**[7.30.8/2]** The implementation SHALL accept ordinary flat closures for [reactive memos](#term.reactive-memo) and [reactive effects](#term.reactive-effect) (never requiring `FnPtr`) and derive their reactive dependency plan from tracked reads and effect analysis rather than equating lexical captures with active dependencies. *(Set 0188)*

<a id="term.reactive-effect"></a>
### 7.30.9 reactive effect

**[7.30.9/1]** An always-demanded reactive sink `Reactive.Effect` under the `Reactive` module, desugaring to a demanded [incremental](#term.incremental-value) observer that re-runs side effects when its tracked dependencies change.

<a id="rule.reactive-signals.scoped-cleanup"></a>
**[7.30.9/2]** When the enclosing scope, [memory region](09-representation.md#term.region), or actor owning a registered [reactive effect](#term.reactive-effect) or `Reactive.Store` [subscription](#term.subscription) exits or retires, the implementation SHALL automatically detach the registration and run its cleanup handlers without relying on garbage collection or finalizers. *(Set 0188)*

### 7.30.10 Rules

<a id="rule.lazy-expression.type"></a>
**[7.30.10/1]** The implementation SHALL give the [lazy expression](#term.expression.lazy) `lazy e` the [static type](06-types.md#term.type.static) `Lazy<T>`, where `T` is the static type of `e`. *(Set 0096)*

<a id="rule.lazy-expression.deferred"></a>
**[7.30.10/2]** Where the [value](#term.value) of the [lazy expression](#term.expression.lazy) `lazy e` is [demanded](#term.demand), the implementation SHALL NOT demand `e`, whether or not `e` is [pure](#term.pure) and whether or not it [reads](#term.read). *(Set 0096)*

<a id="rule.comparison.lazy-refused"></a>
> **[7.30.10/3]** [`CLEF4008`](diagnostics-catalog.md#CLEF4008) A program SHALL NOT apply a [comparison](#term.comparison) to operands whose [static type](06-types.md#term.type.static) is the type of a [lazy value](#term.lazy-value). *(Set 0097)*

<a id="rule.comparison.incremental-refused"></a>
> **[7.30.10/4]** [`CLEF4008`](diagnostics-catalog.md#CLEF4008) A program SHALL NOT apply a [comparison](#term.comparison) to operands whose [static type](06-types.md#term.type.static) is the type of an [incremental value](#term.incremental-value). *(Set 0149)*

<a id="rule.comparison.observable-refused"></a>
> **[7.30.10/5]** [`CLEF4008`](diagnostics-catalog.md#CLEF4008) A program SHALL NOT apply a [comparison](#term.comparison) to operands whose [static type](06-types.md#term.type.static) is the type of an [observable value](#term.observable-value). *(Set 0179)*

<a id="sec.expressions.computation-expressions"></a>
## 7.31 Computation expressions

User-defined `builder { ... }` blocks with type-directed dispatch, `let!`/`and!`, and erased contracts.

### 7.31.1 Rules

<a id="rule.ce.builder-resolved"></a>
> **[7.31.1/1]** [`CLEF4013`](diagnostics-catalog.md#CLEF4013) A program SHALL NOT write a [computation expression](#term.expression.computation) `builder { body }` whose `builder` does not resolve to a builder [module](08-modules.md#term.module) or record value supplying computation-expression operations. *(Set 0164)*
> *Diagnostic `CLEF4013` (`diag.CCS8492`):* A computation expression builder expression does not resolve to a valid module or record builder.

<a id="rule.ce.type-directed-dispatch"></a>
> **[7.31.1/2]** [`CLEF4012`](diagnostics-catalog.md#CLEF4012) A program SHALL NOT write a statement in a [computation expression](#term.expression.computation) for which the builder has no matching operation overload (directly or via a unique `Source` lift) for the inferred [static type](06-types.md#term.type.static) of its operand. *(Set 0164)*
> *Diagnostic `CLEF4012` (`diag.CCS8490`):* A computation expression builder has no matching overload or `Source` lift for the inferred operand type.

<a id="rule.ce.no-ambiguity"></a>
> **[7.31.1/3]** [`CLEF4014`](diagnostics-catalog.md#CLEF4014) A program SHALL NOT write a statement in a [computation expression](#term.expression.computation) where two or more distinct builder overloads tie as equally specific matches. *(Set 0164)*
> *Diagnostic `CLEF4014` (`diag.CCS8493`):* Two or more equally specific builder overloads match a computation expression operation.

<a id="rule.ce.yield-allowed"></a>
> **[7.31.1/4]** A [yield expression](#term.expression.yield) (`yield e` or `yield! s`) MAY appear inside a [computation expression](#term.expression.computation) whose builder supplies a matching yield operation. *(exception to [`rule.yield.only-in-sequence-expression`](#rule.yield.only-in-sequence-expression); Set 0164)*

<a id="rule.ce.and-bang.no-write-conflict"></a>
> **[7.31.1/5]** [`CLEF4011`](diagnostics-catalog.md#CLEF4011) A program SHALL NOT write a `let! ... and! ...` group in a [computation expression](#term.expression.computation) where one sibling arm writes to outer [mutable storage](#term.mutable-storage) that another sibling arm reads or writes. *(Set 0164)*
> *Diagnostic `CLEF4011` (`diag.CCS8470`):* A sibling `and!` arm writes to outer mutable storage that another sibling `and!` arm reads or writes.

<a id="rule.ce.contracts-passthrough"></a>
**[7.31.1/6]** Where a contract clause (`require`, `ensure`, `prove`, `check`, `invariant`, or `decreases`) appears inside a [computation expression](#term.expression.computation), the implementation SHALL pass it directly into the elaborated continuation without wrapping it in `Combine` or `Zero`. *(Set 0164)*

<a id="rule.ce.implicit-yield-opt-in"></a>
**[7.31.1/7]** The implementation SHALL implicitly yield a bare non-[unit](06-types.md#term.type.static.unit) expression inside a [computation expression](#term.expression.computation) only where the builder carries the [ceImplicitYield module trait](08-modules.md#term.module-trait.ce-implicit-yield) and supplies a specific matching yield overload (not an unconstrained wildcard). *(Set 0164)*

<a id="rule.ce.use-bang"></a>
**[7.31.1/8]** Where `use! x = e1; rest` appears inside a [computation expression](#term.expression.computation), the implementation SHALL elaborate it through the builder's `Bind` and `Using` operations so `x`'s disposal cleanup runs deterministically when the continuation completes, forbidding `x` or any [view](#term.view) or [borrow expression](#term.expression.borrow) derived from `x` from escaping that continuation. *(Set 0224)*

<a id="ch.expressions-references"></a>
## 7.32 References (Informative)

- Haynes, H. (2026). [*Coexponential Exploration in the Clef Programming Language*](https://arxiv.org/abs/2610.12911), §4.4 — lazy, incremental, observable, and reactive demand semantics.
- Haynes, H. (2026). [*Decidable By Construction*](https://arxiv.org/abs/2603.25414) — partial-operation obligation discharge and branch premises.
- FIPS 180-4 (SHA-1) and RFC 4648 (Base64) for `Cryptography` intrinsics.
