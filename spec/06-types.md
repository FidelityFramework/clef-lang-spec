---
title: "Clause 6: Types"
weight: 60
category: Semantics
status: normative
description: "What a type is, which types there are, and when two are the same."
aliases:
  - /spec/draft/types-and-type-constraints/
  - /spec/draft/type-definitions/
  - /spec/draft/closed-set-type-constraints/
  - /spec/draft/units-of-measure/
  - /spec/draft/width-inference/
  - /spec/draft/numeric-selection/
  - /spec/draft/rounding/
  - /spec/draft/grade-discipline/
  - /spec/draft/native-type-mappings/
  - /spec/draft/native-type-universe/
  - /spec/draft/type-representation-architecture/
  - /spec/draft/inference-procedures/
  - /spec/draft/inference-constraint-solving/
  - /spec/draft/inference-application-resolution/
  - /spec/draft/inference-name-resolution/
  - /spec/draft/inference-supplementary/
---

<a id="ch.types"></a>
# Clause 6: Types

> Live specification rendered from `spine/` (387 entries, latest Set 0238) · [Compiler Contract Matrix](https://forge.spkez.dev/FidelityFramework/clef-lang-spec/src/branch/main/matrix/06-types.md) · [Diagnostics Catalog](diagnostics-catalog.md)

What a type is, which types there are, and when two are the same.

**Contents**

- [6.1 What "type" means](#sec.types.meanings) — The three things the word is used for.
- [6.2 Numeric types](#sec.types.numeric) — What a numeric type is made of, and when two are the same.
- [6.3 The Boolean, character, string and unit types](#sec.types.bool-char-string-unit) — The four types that are not numbers and are not built from other types.
- [6.4 The forms of a type](#sec.types.forms) — The types that are built from other types, how each is written, and when two are the same.
- [6.5 Arguments and sorts](#sec.types.arguments) — What may be written in angle brackets, and how a measure is written.
- [6.6 Generic parameters and constraints](#sec.types.generic-parameters) — The names a definition is written over, and the conditions on what may be supplied for them.
- [6.7 Kinds of type definition](#sec.types.definitions) — The kinds of type definition a program can write, and which of them make a new type.
- [6.8 Named axes, Dsp.Signal, and named tensors](#sec.types.axes) — Contextual `axis` declarations, the `Axis` sort, sampled `Dsp.Signal`, and logical-order `Tensor` types.
- [6.9 Geometric algebra, basis, frame, and grade discipline](#sec.types.geometric-algebra) — Optional `basis`, `frame`, and `algebra` declarations, torsion parity, and `QF_BV` blade-support coeffects.

<a id="sec.types.meanings"></a>
## 6.1 What "type" means

The three things the word is used for.

<a id="term.type"></a>
### 6.1.1 type

**[6.1.1/1]** A classification of values that is worked out before a program runs. The word is used for three things, which are the three terms below it.

<a id="rule.type.not-inspected-at-run-time"></a>
**[6.1.1/2]** The implementation SHALL NOT keep a [type](#term.type) in the artifact for a program to inspect at [run time](01-program-structure.md#term.phase.run-time). *(when [run time](01-program-structure.md#term.phase.run-time); Set 0023)*

<a id="term.type.definition"></a>
### 6.1.2 type definition

**[6.1.2/1]** A declaration that introduces a named type. Some are written in a program; others, such as `int`, are supplied by the language. *(kind of [type](#term.type))*

<a id="rule.type.representation-fixed"></a>
**[6.1.2/2]** The implementation SHALL fix the representation of every [type definition](#term.type.definition) at [compile time](01-program-structure.md#term.phase.compile-time). *(when [compile time](01-program-structure.md#term.phase.compile-time); Set 0023)*

<a id="term.type.definition.abbreviation"></a>
### 6.1.3 type abbreviation

**[6.1.3/1]** A [type definition](#term.type.definition) that gives a new name to a type that already exists: `type Pair = int * int`. It makes no new type. *(kind of [type definition](#term.type.definition))*

<a id="term.type.definition.record"></a>
### 6.1.4 record definition

**[6.1.4/1]** A [type definition](#term.type.definition) whose values are made of named fields: `type P = { X: int; Y: int }`. A record type is a [named type](#term.type.static.named) made of one. *(kind of [type definition](#term.type.definition))*

<a id="term.type.definition.union"></a>
### 6.1.5 union definition

**[6.1.5/1]** A [type definition](#term.type.definition) whose values are each one of a listed set of cases: `type C = Red | Green`. A union type is a [named type](#term.type.static.named) made of one. *(kind of [type definition](#term.type.definition))*

<a id="term.type.definition.union.case"></a>
### 6.1.6 case

**[6.1.6/1]** A name with zero or more [fields](07-expressions.md#term.field), written in a [union definition](#term.type.definition.union): `Circle of radius: float`, `Point`. A field of a case can be written with no name, as in `Request of int * string`. Each [value](07-expressions.md#term.value) of the union type is of exactly one case, and has one element for each field of that case. *(kind of [union definition](#term.type.definition.union))*

<a id="term.type.definition.enumeration"></a>
### 6.1.7 enumeration

**[6.1.7/1]** A [type definition](#term.type.definition) that names constants: `type A = | Read = 1 | Write = 2`. A value of its type is an integer or a character, and need not be one the definition names. *(kind of [type definition](#term.type.definition))*

<a id="term.type.definition.enumeration.constant"></a>
### 6.1.8 enumeration constant

**[6.1.8/1]** A name with an integer or a character, written in an [enumeration](#term.type.definition.enumeration): `Read = 1`, or `Read` alone where a header function gives its integer (set 77). It names the [value](07-expressions.md#term.value) of the enumeration type that has that integer. *(kind of [enumeration](#term.type.definition.enumeration))*

<a id="term.type.definition.enumeration.header-function"></a>
### 6.1.9 header function

**[6.1.9/1]** A function written at the head of an [enumeration](#term.type.definition.enumeration), before its constants: `fun i -> e`. It gives the integer of each [enumeration constant](#term.type.definition.enumeration.constant) that is written with no value, from the position of that constant. It is part of the definition and is not a [value](07-expressions.md#term.value) of the program. *(kind of [enumeration](#term.type.definition.enumeration))*

<a id="term.type.syntactic"></a>
### 6.1.10 syntactic type

**[6.1.10/1]** Text in a program that names a type, such as `option<int>`. *(kind of [type](#term.type))*

<a id="rule.type.syntactic-is-converted"></a>
**[6.1.10/2]** The implementation SHALL convert each [syntactic type](#term.type.syntactic) to a [static type](#term.type.static). *(Set 0023)*

<a id="term.type.static"></a>
### 6.1.11 static type

**[6.1.11/1]** A type as checking and inference work with it. It comes from a [syntactic type](#term.type.syntactic), or from what a construct requires of its parts. *(kind of [type](#term.type))*

<a id="rule.type.expression-has-one"></a>
**[6.1.11/2]** The implementation SHALL give every expression exactly one [static type](#term.type.static). *(Set 0023)*

<a id="term.type.static.numeric"></a>
### 6.1.12 numeric type

**[6.1.12/1]** A [static type](#term.type.static) that is a [numeric kind](#term.numeric-kind) together with a [measure](#term.measure): `int`, `float<m>`. *(kind of [static type](#term.type.static))*

<a id="term.type.static.boolean"></a>
### 6.1.13 Boolean type

**[6.1.13/1]** The [static type](#term.type.static) with exactly two values, written `true` and `false`. It is written `bool`. *(kind of [static type](#term.type.static))*

<a id="term.type.static.character"></a>
### 6.1.14 character type

**[6.1.14/1]** The [static type](#term.type.static) whose values are the Unicode scalar values: the code points U+0000 to U+10FFFF without the surrogates. It is written `char`. *(kind of [static type](#term.type.static))*

<a id="term.type.static.string"></a>
### 6.1.15 string type

**[6.1.15/1]** The [static type](#term.type.static) whose values are sequences of Unicode scalar values, held as UTF-8. The empty sequence is a value. It is written `string`. *(kind of [static type](#term.type.static))*

<a id="term.type.static.unit"></a>
### 6.1.16 unit type

**[6.1.16/1]** The [static type](#term.type.static) with exactly one value, written `()`. It is written `unit`. *(kind of [static type](#term.type.static))*

<a id="term.type.static.function"></a>
### 6.1.17 function type

**[6.1.17/1]** The [static type](#term.type.static) of a function. It is made of two types: the domain, which the function takes, and the range, which it gives back. It is written `A -> B`. *(kind of [static type](#term.type.static))*

<a id="term.type.static.tuple"></a>
### 6.1.18 tuple type

**[6.1.18/1]** A [static type](#term.type.static) made of two or more types in order, its elements. It is written `A * B`. *(kind of [static type](#term.type.static))*

<a id="term.type.static.named"></a>
### 6.1.19 named type

**[6.1.19/1]** A [static type](#term.type.static) made of a [type definition](#term.type.definition) and one argument for each parameter of that definition: `option<int>`. Where the definition has no parameter, it is the name alone. *(kind of [static type](#term.type.static))*

<a id="term.type.static.variable"></a>
### 6.1.20 type variable

**[6.1.20/1]** A [static type](#term.type.static) that stands for a type not yet fixed. It is written `'a`; `_` is one with no name. *(kind of [static type](#term.type.static))*

<a id="term.type.static.anonymous-record"></a>
### 6.1.21 anonymous record type

**[6.1.21/1]** A [static type](#term.type.static) made of one or more [fields](07-expressions.md#term.field), with no [type definition](#term.type.definition): `{| X: int; Y: int |}`. *(kind of [static type](#term.type.static))*

<a id="term.representation"></a>
### 6.1.22 representation

**[6.1.22/1]** The way a [value](07-expressions.md#term.value) is held when a program runs. The implementation chooses it at [compile time](01-program-structure.md#term.phase.compile-time), and it is not part of the [static type](#term.type.static) of the value. A representation of a number holds some numbers of its [numeric kind](#term.numeric-kind) and not others.

<a id="term.representation.integer"></a>
### 6.1.23 integer representation

**[6.1.23/1]** A [representation](#term.representation) for the [integer kind](#term.numeric-kind.integer), consisting of a signedness and a bit width selected at [compile time](01-program-structure.md#term.phase.compile-time) from the value's [range enclosure](#term.range-enclosure) and the [compilation target](01-program-structure.md#term.setting.compilation.target). *(kind of [representation](#term.representation))*

<a id="term.representation.real"></a>
### 6.1.24 real representation

**[6.1.24/1]** A [representation](#term.representation) for the [real kind](#term.numeric-kind.real) offered by the [compilation target](01-program-structure.md#term.setting.compilation.target), such as an IEEE-754 floating-point format, a posit format, or a fixed-point format. *(kind of [representation](#term.representation))*

<a id="term.unification"></a>
### 6.1.25 unification

**[6.1.25/1]** Finding, for the [type variables](#term.type.static.variable) and [measure variables](#term.measure.variable) in two [static types](#term.type.static), types and measures that make the two the same type.

<a id="rule.unification.makes-same"></a>
**[6.1.25/2]** Where a rule requires two [static types](#term.type.static) to be the same type, and a [type variable](#term.type.static.variable) or a [measure variable](#term.measure.variable) is in either, the implementation SHALL give each such variable a type or a measure that makes the two the same type, by [unification](#term.unification), and fix nothing that this does not require. *(Set 0115)*

<a id="rule.unification.one-for-every-place"></a>
**[6.1.25/3]** The implementation SHALL give a [type variable](#term.type.static.variable) or a [measure variable](#term.measure.variable) that [unification](#term.unification) fixes the same type or measure at every place where the variable occurs. *(Set 0115)*

<a id="rule.unification.any-order"></a>
**[6.1.25/4]** The implementation SHALL NOT let the [static type](#term.type.static) that [unification](#term.unification) gives a name or an [expression](07-expressions.md#term.expression) depend on the order in which the parts of a definition are written. *(Set 0115)*

<a id="rule.unification.left-over"></a>
**[6.1.25/5]** Where [unification](#term.unification) fixes a [type variable](#term.type.static.variable) or a [measure variable](#term.measure.variable) nowhere, [generalization](07-expressions.md#term.generalization) makes it a [generic parameter](#term.generic-parameter) of no definition, and no other rule gives it a type, the implementation SHALL make the type variable the [unit type](#term.type.static.unit) and the measure variable the [measure](#term.measure) `1`. *(Set 0117)*

<a id="rule.unification.dimension"></a>
**[6.1.25/6]** Where a rule requires two [dimensions](#term.dimension) to be the same dimension, and a [dimension variable](#term.dimension.variable) is in either, the implementation SHALL give each such variable a dimension that makes the two the same dimension, by [unification](#term.unification), give it the same dimension at every place where it occurs, and fix nothing that this does not require. *(Set 0132)*

<a id="rule.unification.left-over-dimension"></a>
**[6.1.25/7]** Where [unification](#term.unification) fixes a [dimension variable](#term.dimension.variable) nowhere, [generalization](07-expressions.md#term.generalization) makes it a [generic parameter](#term.generic-parameter) of no definition, and no other rule gives it a [dimension](#term.dimension), the implementation SHALL make it the dimension `1`. *(Set 0132)*

<a id="rule.unification.no-infinite-type"></a>
> **[6.1.25/8]** [`CLEF3048`](diagnostics-catalog.md#CLEF3048) A program SHALL NOT require [unification](#term.unification) to give a [type variable](#term.type.static.variable) a [static type](#term.type.static) that properly contains that same type variable. *(Set 0165)*
> *Diagnostic `CLEF3048` (`diag.CCS8005`):* Unification requires a type variable to equal a type that contains that same type variable (an infinite type).

<a id="sec.types.numeric"></a>
## 6.2 Numeric types

What a numeric type is made of, and when two are the same.

### 6.2.1 Syntax

<a id="gram.scale"></a><a id="gram.measure-scale-expr"></a><a id="gram.measure-defn"></a><a id="gram.dimension-defn"></a>
```ebnf
scale := int | int '/' int | int '^' integer-exponent
measure-scale-expr := measure | scale '*' measure | measure '/' int
measure-defn := 'measure' ident ( ':' measure )? ( '=' measure-scale-expr )?
dimension-defn := 'dimension' ident ( '=' measure )?
```

<a id="term.numeric-kind"></a>
### 6.2.2 numeric kind

**[6.2.2/1]** Which sort of number a type is for. There are two.

<a id="rule.numeric.literal-kind"></a>
**[6.2.2/2]** The implementation SHALL give an [integer literal](05-lexical-structure.md#term.lexical-element.token.literal.numeric.integer) a numeric type of the [integer kind](#term.numeric-kind.integer), and a [float literal](05-lexical-structure.md#term.lexical-element.token.literal.numeric.float) one of the [real kind](#term.numeric-kind.real). *(Set 0024)*

<a id="rule.numeric.kind-mismatch"></a>
> **[6.2.2/3]** [`CLEF3049`](diagnostics-catalog.md#CLEF3049) A program SHALL NOT supply a value of one [numeric kind](#term.numeric-kind) where the other is required. *(Set 0024)*
> *Diagnostic `CLEF3049` (`diag.CCS8003`):* Two types that are required to be the same are not.

<a id="term.numeric-kind.integer"></a>
### 6.2.3 integer kind

**[6.2.3/1]** The [numeric kind](#term.numeric-kind) of whole numbers. It is written `int`. *(kind of [numeric kind](#term.numeric-kind))*

<a id="term.numeric-kind.real"></a>
### 6.2.4 real kind

**[6.2.4/1]** The [numeric kind](#term.numeric-kind) of numbers that can have a fraction. It is written `float`. *(kind of [numeric kind](#term.numeric-kind))*

<a id="term.range-enclosure"></a>
### 6.2.5 range enclosure

**[6.2.5/1]** The [compile-time](01-program-structure.md#term.phase.compile-time) interval `[a, b]` computed by the implementation that encloses every value an expression of a [numeric kind](#term.numeric-kind) can take at run time.

<a id="term.measure"></a>
### 6.2.6 measure

**[6.2.6/1]** The unit a number is counted in, such as `m` or `m/s`. It is written in angle brackets after the numeric kind: `float<m>`. The measure `1` means no unit.

<a id="rule.numeric.unwritten-measure-is-one"></a>
**[6.2.6/2]** The implementation SHALL read a [numeric type](#term.type.static.numeric) written without a [measure](#term.measure) as having the measure `1`. *(exception to [`rule.type.named.argument-count`](#rule.type.named.argument-count); Set 0024)*

<a id="rule.numeric.measure-mismatch"></a>
> **[6.2.6/3]** [`CLEF3050`](diagnostics-catalog.md#CLEF3050) A program SHALL NOT supply a value of one [measure](#term.measure) where a different measure is required. *(Set 0024)*
> *Diagnostic `CLEF3050` (`diag.CCS8040`):* Two measures that are required to be the same are not.

<a id="rule.measure.same"></a>
**[6.2.6/4]** The implementation SHALL take two [measures](#term.measure) to be the same measure where each name of a measure and each [measure variable](#term.measure.variable) has the same exponent in both, the exponent of a name in a measure being the sum of the exponents it is multiplied in with less those it is divided out with, where a name alone has the exponent `1` and `M^q` gives each name in `M` its exponent there multiplied by `q`. *(Set 0125)*

<a id="rule.measure.fraction-exponent"></a>
> **[6.2.6/5]** The exponent in a [measure](#term.measure) that a program writes MAY be a whole number or a fraction of two whole numbers, and so may an exponent in the measure that [unification](#term.unification) gives a [measure variable](#term.measure.variable). *(Set 0125)*

<a id="rule.measure.exponent-denominator"></a>
> **[6.2.6/6]** [`CLEF3051`](diagnostics-catalog.md#CLEF3051) A program SHALL NOT write, as the exponent in a [measure](#term.measure), a fraction whose lower number is zero. *(Set 0125)*
> *Diagnostic `CLEF3051` (`diag.measure.exponent-zero-denominator`):* An exponent of a measure is written as a fraction whose lower number is zero.

<a id="rule.measure.name-defined"></a>
> **[6.2.6/7]** [`CLEF3053`](diagnostics-catalog.md#CLEF3053) A program SHALL NOT write, in a [measure](#term.measure), a name that no [measure definition](#term.measure.definition) in [scope](07-expressions.md#term.scope) defines. *(Set 0127)*
> *Diagnostic `CLEF3053` (`diag.measure.not-in-scope`):* A measure has in it a name that no measure definition in scope defines.

<a id="rule.measure.dimension"></a>
**[6.2.6/8]** The implementation SHALL give every [measure](#term.measure) a [dimension](#term.dimension): a [base measure](#term.measure.definition.base) defined as `measure u : D` has `D`; a base measure defined with no dimension has one of its own, different from every other; the measure `1` has the dimension `1`; and any other measure has the dimension written as that measure is, with the dimension of each name in place of the name. *(Set 0128)*

<a id="rule.measure.presentation.canonical-order"></a>
**[6.2.6/9]** Where the implementation writes out a [measure](#term.measure) in a [diagnostic](02-conformance.md#term.diagnostic) or inferred type, it SHALL write factors with positive exponents before `/` and factors with negative exponents after `/` (with positive exponents written after `/`, an exponent of `1` omitted, and `1` written before `/` where no factor has a positive exponent), ordering [measure variables](#term.measure.variable) alphabetically before measure names ordered alphabetically on each side. *(Set 0148)*

<a id="rule.measure.presentation.one-omitted"></a>
**[6.2.6/10]** Where a [measure](#term.measure) is the same measure as `1` (including after expanding [measure abbreviations](#term.measure.definition.abbreviation)), the implementation SHALL omit the measure when writing out the numeric type in a [diagnostic](02-conformance.md#term.diagnostic) or inferred type. *(Set 0148)*

<a id="rule.measure.presentation.fractional-exponent"></a>
**[6.2.6/11]** Where a factor of a [measure](#term.measure) written out by the implementation has a non-whole fractional exponent, the implementation SHALL write that exponent in lowest terms with a positive denominator in parentheses, as `m^(1/2)`. *(Set 0148)*

<a id="term.measure.variable"></a>
### 6.2.7 measure variable

**[6.2.7/1]** A [measure](#term.measure) not yet fixed. It is written `'u`; `_` is one with no name. *(kind of [measure](#term.measure))*

<a id="term.measure.definition"></a>
### 6.2.8 measure definition

**[6.2.8/1]** A definition that gives a name to a [measure](#term.measure): `measure m`. *(kind of [measure](#term.measure))*

<a id="term.measure.definition.base"></a>
### 6.2.9 base measure

**[6.2.9/1]** A [measure](#term.measure) made by a [measure definition](#term.measure.definition) that says nothing more than its name: `measure m`. *(kind of [measure definition](#term.measure.definition))*

<a id="rule.measure-definition.base-is-new"></a>
**[6.2.9/2]** The implementation SHALL take each [base measure](#term.measure.definition.base) to be a [measure](#term.measure) different from every other base measure. *(Set 0127)*

<a id="term.measure.definition.abbreviation"></a>
### 6.2.10 measure abbreviation

**[6.2.10/1]** A [measure definition](#term.measure.definition) that gives a name to a measure written out: `measure N = kg * m / s^2`. *(kind of [measure definition](#term.measure.definition))*

<a id="rule.measure-definition.abbreviation-is-same"></a>
**[6.2.10/2]** The implementation SHALL take the name that a [measure abbreviation](#term.measure.definition.abbreviation) `measure n = M` defines to be the same [measure](#term.measure) as `M`. *(Set 0127)*

<a id="rule.measure-definition.not-cyclic"></a>
> **[6.2.10/3]** [`CLEF3052`](diagnostics-catalog.md#CLEF3052) A program SHALL NOT write a [measure abbreviation](#term.measure.definition.abbreviation) whose measure has in it the name being defined, or a name whose own abbreviation leads back to it. *(Set 0127)*
> *Diagnostic `CLEF3052` (`diag.measure.cyclic-abbreviation`):* A measure abbreviation leads back to itself.

<a id="rule.measure-definition.dimension-agrees"></a>
> **[6.2.10/4]** [`CLEF3054`](diagnostics-catalog.md#CLEF3054) A program SHALL NOT write a [measure abbreviation](#term.measure.definition.abbreviation) `measure n : D = M` in which the [dimension](#term.dimension) of `M` is not `D`. *(Set 0128)*
> *Diagnostic `CLEF3054` (`diag.CCS8051`):* A measure definition writes a dimension that the measure it is defined as does not have.

<a id="rule.measure-definition.abbreviation-first"></a>
**[6.2.10/5]** Where what follows `=` in a [measure definition](#term.measure.definition) has the form of a [measure](#term.measure), the implementation SHALL take the definition to be a [measure abbreviation](#term.measure.definition.abbreviation). *(Set 0131)*

<a id="rule.measure.presentation.abbreviations-kept"></a>
**[6.2.10/6]** Where a [measure](#term.measure) is not the same measure as `1`, the implementation SHALL NOT expand [measure abbreviations](#term.measure.definition.abbreviation) when writing out that measure in a [diagnostic](02-conformance.md#term.diagnostic) or inferred type. *(Set 0148)*

<a id="term.measure.definition.scaled"></a>
### 6.2.11 scaled measure

**[6.2.11/1]** A [measure](#term.measure) made by a [measure definition](#term.measure.definition) that gives a number of another measure: `measure km = 1000 * m`. *(kind of [measure definition](#term.measure.definition))*

<a id="rule.measure-definition.scaled-is-new"></a>
**[6.2.11/2]** The implementation SHALL take each [scaled measure](#term.measure.definition.scaled) `measure u = k * e` to be a [measure](#term.measure) different from every [base measure](#term.measure.definition.base) and every other scaled measure, and give it the [dimension](#term.dimension) of `e`. *(Set 0129)*

<a id="rule.measure-definition.scaled-dimension-agrees"></a>
> **[6.2.11/3]** [`CLEF3054`](diagnostics-catalog.md#CLEF3054) A program SHALL NOT define a [scaled measure](#term.measure.definition.scaled) `measure u : D = k * e` in which the [dimension](#term.dimension) of `e` is not `D`. *(Set 0129)*
> *Diagnostic `CLEF3054` (`diag.CCS8051`):* A measure definition writes a dimension that the measure it is defined as does not have.

<a id="rule.measure-definition.circle-agrees"></a>
> **[6.2.11/4]** [`CLEF3059`](diagnostics-catalog.md#CLEF3059) A program SHALL NOT define a [scaled measure](#term.measure.definition.scaled) `u` from a measure that leads back to `u`, through `u` itself or through a name whose own [measure definition](#term.measure.definition) leads back to `u`, unless replacing each such name by what it is defined as, until `u` is the only one left, gives the number one times the [measure](#term.measure) `u`. *(Set 0131)*
> *Diagnostic `CLEF3059` (`diag.CCS8052`):* Scaled measures are defined in a circle, and their scales do not agree.

<a id="rule.measure-definition.circle-writes-dimension"></a>
> **[6.2.11/5]** [`CLEF3061`](diagnostics-catalog.md#CLEF3061) A program SHALL NOT define a [scaled measure](#term.measure.definition.scaled) from a measure that leads back to it without writing the [dimension](#term.dimension) of the scaled measure, as `measure u : D = k * e`. *(Set 0131)*
> *Diagnostic `CLEF3061` (`diag.measure-definition.circle-needs-dimension`):* A scaled measure whose definition leads back to it does not write its dimension.

<a id="rule.measure-definition.circle-inherits-dimension"></a>
> **[6.2.11/6]** A program MAY omit the explicit [dimension](#term.dimension) on a [scaled measure](#term.measure.definition.scaled) in a consistent scale cycle where at least one other scaled measure in that cycle writes a dimension explicitly, in which case every measure in the cycle takes that declared dimension. *(exception to [`rule.measure-definition.circle-writes-dimension`](#rule.measure-definition.circle-writes-dimension); Set 0194)*

<a id="term.measure.definition.scaled.scale"></a>
### 6.2.12 scale

**[6.2.12/1]** The number written in the definition of a [scaled measure](#term.measure.definition.scaled): the 1000 in `measure km = 1000 * m`. *(kind of [scaled measure](#term.measure.definition.scaled))*

<a id="rule.measure-definition.scale-value"></a>
**[6.2.12/2]** The implementation SHALL take the [scale](#term.measure.definition.scaled.scale) of a [scaled measure](#term.measure.definition.scaled) to be, exactly: for `a * e`, the whole number `a`; for `a / b * e`, `a` divided by `b`; for `a ^ n * e`, `a` to the power `n`; and for `e / b`, one divided by `b`. *(Set 0131)*

<a id="rule.measure-definition.scale-not-zero"></a>
> **[6.2.12/3]** [`CLEF3060`](diagnostics-catalog.md#CLEF3060) A program SHALL NOT define a [scaled measure](#term.measure.definition.scaled) whose [scale](#term.measure.definition.scaled.scale) is zero, or is written with a division by zero or with zero to a negative exponent. *(Set 0131)*
> *Diagnostic `CLEF3060` (`diag.CCS8055`):* The scale of a scaled measure is zero, or divides by zero.

<a id="term.measure.ratio"></a>
### 6.2.13 ratio

**[6.2.13/1]** The exact number of one [measure](#term.measure) in one of another: the ratio from `km` to `m` is 1000. *(kind of [measure](#term.measure))*

<a id="rule.measure.ratio"></a>
**[6.2.13/2]** The implementation SHALL take the [ratio](#term.measure.ratio) from a [measure](#term.measure) `U` to a measure `V` to be the number `r` for which `U` and `r` times `V` can be brought to the same number times the same measure by replacing the name of a [scaled measure](#term.measure.definition.scaled) `measure u = k * e` by `k` times `e`, as many times as is needed, a number under an exponent being raised to it; where there is no such number, `U` has no ratio to `V`. *(Set 0129)*

<a id="term.measure.conversion"></a>
### 6.2.14 measure conversion

**[6.2.14/1]** The expression `Measure.convert<V> x`, which gives the number `x` in the [measure](#term.measure) `V`. *(kind of [measure](#term.measure))*

<a id="rule.rounding.power-of-two-convert-exact"></a>
**[6.2.14/2]** Where a [measure conversion](#term.measure.conversion) on the [real kind](#term.numeric-kind.real) multiplies by an exact power of two `2^k` and the scaled value remains within the representable range, the implementation SHALL perform the conversion with zero rounding error. *(Set 0171)*

<a id="term.rounding-discipline"></a>
### 6.2.15 rounding discipline

**[6.2.15/1]** The rounding rule carried at [compile time](01-program-structure.md#term.phase.compile-time) for operations and boundary conversions of the [real kind](#term.numeric-kind.real), such as round-to-nearest-even, toward zero, toward positive infinity, or toward negative infinity.

<a id="rule.rounding.unavailable-refused"></a>
> **[6.2.15/2]** [`CLEF3068`](diagnostics-catalog.md#CLEF3068) A program SHALL NOT require a [rounding discipline](#term.rounding-discipline) that the [compilation target](01-program-structure.md#term.setting.compilation.target) classifies as unavailable. *(Set 0171)*
> *Diagnostic `CLEF3068` (`diag.rounding.unavailable`):* A required rounding discipline is classified as unavailable by the compilation target.

<a id="term.exact-accumulator"></a>
### 6.2.16 exact accumulator

**[6.2.16/1]** An internal compile-time-authorized accumulation carrier (a posit quire or a fixed-point superaccumulator) over a [real representation](#term.representation.real) that defers rounding until a single finalization step while proving finite capacity coverage over every product, partial sum, and merge.

<a id="rule.exact-accumulation.adequacy-and-single-rounding"></a>
**[6.2.16/2]** For every authorized [exact accumulator](#term.exact-accumulator) construction, the implementation SHALL perform zero intermediate rounding, apply the output [real representation](#term.representation.real)'s complete [rounding discipline](#term.rounding-discipline) exactly once at finalization while preserving [measure](#term.measure) dimensions, and verify finite capacity covering every reachable product, partial sum, and merge (`16n` bits for a full-gamut posit of width `n`, `800` bits for a bounded b-posit with `n > 12`, or exact product scale plus `ceil(log2 N)` term headroom for a fixed-point superaccumulator). *(Set 0226)*

<a id="rule.exact-accumulation.no-silent-fallback"></a>
> **[6.2.16/3]** [`CLEF3068`](diagnostics-catalog.md#CLEF3068) A program SHALL NOT commit an [exact accumulator](#term.exact-accumulator) construction whose required target capability is absent or whose finite capacity coverage over reachable products, partial sums, and merges cannot be established. *(Set 0226)*
> *Diagnostic `CLEF3068` (`diag.rounding.unavailable`):* A required rounding discipline is classified as unavailable by the compilation target.

<a id="rule.exact-accumulation.no-unproved-reassociation"></a>
**[6.2.16/4]** The implementation SHALL NOT reassociate, fuse, or eliminate intermediate rounding of an arithmetic reduction solely from syntactic pattern recognition without establishing the required [exact accumulator](#term.exact-accumulator) or contract premises. *(Set 0226)*

<a id="term.dimension"></a>
### 6.2.17 dimension

**[6.2.17/1]** What a [measure](#term.measure) is a unit of, such as length or time. Every measure has one dimension, and many measures can have the same one.

<a id="rule.dimension.same"></a>
**[6.2.17/2]** The implementation SHALL take two [dimensions](#term.dimension) to be the same dimension where each name of a dimension has the same exponent in both, an exponent being counted as it is in a [measure](#term.measure). *(Set 0128)*

<a id="rule.dimension.name-defined"></a>
> **[6.2.17/3]** [`CLEF3055`](diagnostics-catalog.md#CLEF3055) A program SHALL NOT write, in a [dimension](#term.dimension), a name that no [dimension definition](#term.dimension.definition) in [scope](07-expressions.md#term.scope) defines. *(Set 0128)*
> *Diagnostic `CLEF3055` (`diag.dimension.not-in-scope`):* A dimension has in it a name that no dimension definition in scope defines.

<a id="term.dimension.definition"></a>
### 6.2.18 dimension definition

**[6.2.18/1]** A definition that gives a name to a [dimension](#term.dimension): `dimension Length` makes a new one, and `dimension Force = Mass * Length / Time^2` names one written out. *(kind of [dimension](#term.dimension))*

<a id="rule.dimension-definition.base-is-new"></a>
**[6.2.18/2]** The implementation SHALL take the [dimension](#term.dimension) that a [dimension definition](#term.dimension.definition) of the form `dimension D` makes to be different from every other dimension so made. *(Set 0128)*

<a id="rule.dimension-definition.abbreviation-is-same"></a>
**[6.2.18/3]** The implementation SHALL take the name that a [dimension definition](#term.dimension.definition) of the form `dimension D = E` defines to be the same [dimension](#term.dimension) as `E`. *(Set 0128)*

<a id="rule.dimension-definition.not-cyclic"></a>
> **[6.2.18/4]** [`CLEF3063`](diagnostics-catalog.md#CLEF3063) A program SHALL NOT write a [dimension definition](#term.dimension.definition) `dimension D = E` whose dimension `E` contains `D` or a name whose own dimension definition leads back to `D`. *(Set 0165)*
> *Diagnostic `CLEF3063` (`diag.dimension.cyclic-abbreviation`):* A dimension abbreviation leads back to itself.

<a id="term.dimension.variable"></a>
### 6.2.19 dimension variable

**[6.2.19/1]** A [dimension](#term.dimension) not yet fixed. It is written `'D`; `_` is one with no name. *(kind of [dimension](#term.dimension))*

<a id="rule.dimension.same-variable"></a>
**[6.2.19/2]** In taking two [dimensions](#term.dimension) to be the same dimension, the implementation SHALL count each [dimension variable](#term.dimension.variable) by its exponent, as it counts each name of a dimension. *(Set 0132)*

### 6.2.20 Rules

<a id="rule.numeric.same-type"></a>
**[6.2.20/1]** The implementation SHALL treat two [numeric types](#term.type.static.numeric) as the same type where, and only where, their [numeric kinds](#term.numeric-kind) are the same and their [measures](#term.measure) are the same. *(Set 0024)*

<a id="rule.numeric.width-not-in-type"></a>
**[6.2.20/2]** The implementation SHALL NOT make the width or the representation chosen for a value part of its [numeric type](#term.type.static.numeric). *(Set 0024)*

<a id="rule.numeric.no-width-named-type"></a>
**[6.2.20/3]** The implementation SHALL NOT supply a [type definition](#term.type.definition) whose name states a width or a representation, such as `int32`, `byte` or `float32`. *(Set 0024)*

<a id="rule.literal.float-rounded"></a>
**[6.2.20/4]** The implementation SHALL give a [float literal](05-lexical-structure.md#term.lexical-element.token.literal.numeric.float) the value that its decimal has, rounded to a value that the [representation](#term.representation) chosen for it holds. *(when [real kind](#term.numeric-kind.real); Set 0047)*

<a id="rule.constraint.dimension.met"></a>
> **[6.2.20/5]** [`CLEF3056`](diagnostics-catalog.md#CLEF3056) A program SHALL NOT supply, for a [generic parameter](#term.generic-parameter) that has a [dimension bound](#term.constraint.dimension), a [measure](#term.measure) whose [dimension](#term.dimension) is not the one the bound names. *(Set 0128)*
> *Diagnostic `CLEF3056` (`diag.measure.dimension-bound`):* A measure supplied for a generic parameter does not have the dimension that the parameter is bounded by.

<a id="rule.measure-variable.dimension"></a>
**[6.2.20/6]** The implementation SHALL take the [dimension](#term.dimension) of a [generic parameter](#term.generic-parameter) that has a [dimension bound](#term.constraint.dimension) to be the dimension the bound names. *(Set 0130)*

<a id="rule.width-inference.from-range"></a>
**[6.2.20/7]** For each reachable value of the [integer kind](#term.numeric-kind.integer) with a bounded [range enclosure](#term.range-enclosure) `[a, b]`, the implementation SHALL select an [integer representation](#term.representation.integer) whose representable interval covers `[a, b]`, unsigned when `a >= 0` with bit width at least `ceil(log2(b + 1))` and signed when `a < 0` with bit width at least `1 + ceil(log2(max(|a|, b + 1)))`. *(Set 0170)*

<a id="rule.width-inference.no-silent-overflow"></a>
**[6.2.20/8]** The implementation SHALL NOT select an [integer representation](#term.representation.integer) that silently wraps, truncates, or saturates any value or intermediate result within the analyzed [range enclosure](#term.range-enclosure). *(Set 0170)*

<a id="rule.width-inference.boundary-coverage"></a>
> **[6.2.20/9]** [`CLEF3064`](diagnostics-catalog.md#CLEF3064) A program SHALL NOT pass an expression of the [integer kind](#term.numeric-kind.integer) across a fixed representation boundary whose representable interval does not contain its [range enclosure](#term.range-enclosure). *(Set 0170)*
> *Diagnostic `CLEF3064` (`diag.CCS8012`):* A fixed representation boundary or available target representations cannot cover the analyzed range enclosure of a numeric expression.

<a id="rule.width-inference.unbounded-refused"></a>
> **[6.2.20/10]** [`CLEF3065`](diagnostics-catalog.md#CLEF3065) A program SHALL NOT leave a reachable value of the [integer kind](#term.numeric-kind.integer) with an unbounded [range enclosure](#term.range-enclosure) at [compile-time](01-program-structure.md#term.phase.compile-time) representation commitment. *(Set 0170)*
> *Diagnostic `CLEF3065` (`diag.integer.range-unbounded`):* A reachable integer value has no bounded range enclosure when its concrete representation is committed.

<a id="rule.real-selection.minimum-error"></a>
**[6.2.20/11]** For each reachable value of the [real kind](#term.numeric-kind.real) with a bounded [range enclosure](#term.range-enclosure) `[a, b]`, the implementation SHALL select from the covering [real representations](#term.representation.real) offered by the [compilation target](01-program-structure.md#term.setting.compilation.target) the representation that minimizes worst-case ULP-floored relative error over `[a, b]`. *(Set 0171)*

<a id="rule.real-selection.coverage-required"></a>
> **[6.2.20/12]** [`CLEF3064`](diagnostics-catalog.md#CLEF3064) A program SHALL NOT commit a value of the [real kind](#term.numeric-kind.real) whose [range enclosure](#term.range-enclosure) is covered by no [real representation](#term.representation.real) permitted by the [compilation target](01-program-structure.md#term.setting.compilation.target) or fixed boundary. *(Set 0171)*
> *Diagnostic `CLEF3064` (`diag.CCS8012`):* A fixed representation boundary or available target representations cannot cover the analyzed range enclosure of a numeric expression.

<a id="rule.real-selection.unobservable-refused"></a>
> **[6.2.20/13]** [`CLEF3067`](diagnostics-catalog.md#CLEF3067) A program SHALL NOT leave a reachable value of the [real kind](#term.numeric-kind.real) (bare or carrying a [measure](#term.measure)) with an unobservable or unbounded [range enclosure](#term.range-enclosure) at [compile-time](01-program-structure.md#term.phase.compile-time) representation commitment. *(Set 0171)*
> *Diagnostic `CLEF3067` (`diag.real.unobservable-range`):* A reachable real value (bare or dimensioned) has no observable bounded range enclosure when its concrete representation is committed.

<a id="rule.real-selection.suboptimal-boundary-witness"></a>
**[6.2.20/14]** Where a fixed boundary declaration covers the analyzed [range enclosure](#term.range-enclosure) of a value of the [real kind](#term.numeric-kind.real) but achieves strictly worse worst-case ULP-floored relative error than another permitted [real representation](#term.representation.real), the implementation SHALL accept the boundary and emit the `CCS8014` informational witness. *(Set 0171)*

<a id="rule.real-selection.posit-taper"></a>
**[6.2.20/15]** Where a posit [real representation](#term.representation.real) is evaluated for selection, the implementation SHALL model its continuous precision taper peaking around magnitude `1.0` and degrading symmetrically toward large and small regime extremes at the actual [range enclosure](#term.range-enclosure) endpoints, attributing near-zero accumulation exactness strictly to an [exact accumulator](#term.exact-accumulator). *(Set 0226)*

### 6.2.21 Additional diagnostics

<a id="diag.CCS8053"></a>
- **[6.2.21/1]** [`CLEF3057`](diagnostics-catalog.md#CLEF3057) (`diag.CCS8053`): A measure conversion is between two measures of one dimension that no ratio is defined between.
<a id="diag.CCS8054"></a>
- **[6.2.21/2]** [`CLEF3058`](diagnostics-catalog.md#CLEF3058) (`diag.CCS8054`): A measure conversion of an integer has a ratio that is not a whole number.
<a id="diag.CCS8014"></a>
- **[6.2.21/3]** [`CLEF3066`](diagnostics-catalog.md#CLEF3066) (`diag.CCS8014`): Informational witness reporting that a fixed boundary declaration covers the analyzed range enclosure of a real expression but achieves worse accuracy than another real representation permitted by the compilation target.
<a id="diag.measure-conversion.unbound-measures"></a>
- **[6.2.21/4]** [`CLEF3062`](diagnostics-catalog.md#CLEF3062) (`diag.measure-conversion.unbound-measures`): A measure conversion has two or more measure variables with no dimension bound.

<a id="sec.types.bool-char-string-unit"></a>
## 6.3 The Boolean, character, string and unit types

The four types that are not numbers and are not built from other types.

### 6.3.1 Rules

<a id="rule.boolean.number-is-not-boolean"></a>
> **[6.3.1/1]** [`CLEF3049`](diagnostics-catalog.md#CLEF3049) A program SHALL NOT supply a value of a [numeric type](#term.type.static.numeric) where a value of the [Boolean type](#term.type.static.boolean) is required. *(Set 0025)*

<a id="rule.character.no-surrogate"></a>
**[6.3.1/2]** The implementation SHALL NOT give the [character type](#term.type.static.character) a value from U+D800 to U+DFFF. *(Set 0025)*

<a id="rule.string.well-formed-utf8"></a>
**[6.3.1/3]** The implementation SHALL NOT produce a value of the [string type](#term.type.static.string) from bytes that are not well-formed UTF-8. *(Set 0025)*

<a id="rule.unit.no-representation"></a>
**[6.3.1/4]** The implementation SHALL NOT give a value of the [unit type](#term.type.static.unit) a representation in the artifact. *(Set 0025)*

<a id="rule.literal.text-type"></a>
**[6.3.1/5]** The implementation SHALL give a [character literal](05-lexical-structure.md#term.lexical-element.token.literal.character) the [character type](#term.type.static.character), and a [string literal](05-lexical-structure.md#term.lexical-element.token.literal.string) the [string type](#term.type.static.string). *(Set 0025)*

<a id="rule.literal.octet.string-type"></a>
**[6.3.1/6]** The implementation SHALL give an [octet literal](05-lexical-structure.md#term.lexical-element.token.literal.octet) written from a [string literal](05-lexical-structure.md#term.lexical-element.token.literal.string), as in `"abc"B`, the [static type](#term.type.static) `array<int>`, and as its [value](07-expressions.md#term.value) the [array](07-expressions.md#term.array), not a mutable array, of the integers of its characters in the order written. *(Set 0084)*

<a id="rule.literal.octet.character-type"></a>
**[6.3.1/7]** The implementation SHALL give an [octet literal](05-lexical-structure.md#term.lexical-element.token.literal.octet) written from a [character literal](05-lexical-structure.md#term.lexical-element.token.literal.character), as in `'a'B`, the type `int` with the [measure](#term.measure) `1`, and as its [value](07-expressions.md#term.value) the integer of its character. *(Set 0084)*

<a id="sec.types.forms"></a>
## 6.4 The forms of a type

The types that are built from other types, how each is written, and when two are the same.

### 6.4.1 Syntax

<a id="gram.long-ident"></a><a id="gram.typar"></a><a id="gram.named-type"></a><a id="gram.atomic-type"></a><a id="gram.applied-type"></a><a id="gram.tuple-type"></a><a id="gram.product-type"></a><a id="gram.function-type"></a><a id="gram.type"></a><a id="gram.inline-function-type"></a>
```ebnf
long-ident := ident ( '.' ident )*
typar := '_' | "'" ident
named-type := long-ident ( '<' type-args '>' )?
atomic-type := typar | named-type | '(' type ')'
applied-type := atomic-type long-ident*
tuple-type := applied-type ( '*' applied-type )+
product-type := tuple-type | applied-type
function-type := 'inline'? product-type '->' type
type := function-type | product-type
inline-function-type := 'inline' ( function-type | '(' function-type ')' )
```

### 6.4.2 Rules

<a id="rule.type.function.same-type"></a>
**[6.4.2/1]** The implementation SHALL treat two [function types](#term.type.static.function) as the same type where, and only where, their domains are the same type and their ranges are the same type. *(Set 0026)*

<a id="rule.type.tuple.same-type"></a>
**[6.4.2/2]** The implementation SHALL treat two [tuple types](#term.type.static.tuple) as the same type where, and only where, they have the same number of elements and each element of one is the same type as the element in the same place in the other. *(Set 0026)*

<a id="rule.type.named.same-type"></a>
**[6.4.2/3]** The implementation SHALL treat two [named types](#term.type.static.named) as the same type where, and only where, they are made of the same [type definition](#term.type.definition) and each argument of one is the same type, or the same [measure](#term.measure), as the argument in the same place in the other. *(Set 0026)*

<a id="rule.type.named.definition-exists"></a>
> **[6.4.2/4]** [`CLEF3024`](diagnostics-catalog.md#CLEF3024) A program SHALL NOT write, where a type is required, a name that is the name of no [type definition](#term.type.definition). *(Set 0026)*
> *Diagnostic `CLEF3024` (`diag.CCS8706`):* A name written where a type is required is the name of no type definition.

<a id="rule.type.named.argument-count"></a>
> **[6.4.2/5]** [`CLEF3023`](diagnostics-catalog.md#CLEF3023) A program SHALL NOT write a [named type](#term.type.static.named) with a number of arguments different from the number of parameters of its [type definition](#term.type.definition). *(Set 0026)*
> *Diagnostic `CLEF3023` (`diag.CCS8004`):* A named type has a number of arguments different from the number of parameters of its type definition.

<a id="rule.type.named.postfix-is-argument"></a>
**[6.4.2/6]** The implementation SHALL read a type followed by a name, as in `int list`, as the [named type](#term.type.static.named) of that name with the type as its one argument. *(Set 0026)*

<a id="rule.type.named.arguments-adjacent"></a>
**[6.4.2/7]** The implementation SHALL read a `<` as the start of arguments only where no [trivia](05-lexical-structure.md#term.lexical-element.trivia) comes between it and the name before it. *(Set 0026)*

<a id="rule.type.anonymous-record.same-type"></a>
**[6.4.2/8]** The implementation SHALL treat two [anonymous record types](#term.type.static.anonymous-record) as the same type where, and only where, they have the same [field](07-expressions.md#term.field) names and each field has the same type in both, in whatever order the fields of each are written. *(Set 0052)*

<a id="rule.type.named.same-dimension"></a>
**[6.4.2/9]** Where a parameter of a [type definition](#term.type.definition) has the [dimension sort](#term.sort.dimension), the implementation SHALL treat two [named types](#term.type.static.named) made of that definition as the same type only where the [dimensions](#term.dimension) in that place are the same dimension. *(exception to [`rule.type.named.same-type`](#rule.type.named.same-type); Set 0132)*

<a id="sec.types.arguments"></a>
## 6.5 Arguments and sorts

What may be written in angle brackets, and how a measure is written.

### 6.5.1 Syntax

<a id="gram.type-arg"></a><a id="gram.type-args"></a><a id="gram.integer-exponent"></a><a id="gram.exponent"></a><a id="gram.measure-atom"></a><a id="gram.measure-power"></a><a id="gram.measure-seq"></a><a id="gram.measure-term"></a><a id="gram.measure"></a>
```ebnf
type-arg := type | measure
type-args := type-arg ( ',' type-arg )*
integer-exponent := '-'? int
exponent := integer-exponent | '(' integer-exponent '/' int ')'
measure-atom := typar | long-ident | '(' measure ')'
measure-power := measure-atom ( '^' exponent )?
measure-seq := measure-power+
measure-term := '1' | measure-seq
measure := '/'? measure-term ( ( '*' | '/' ) measure-term )*
```

<a id="term.sort"></a>
### 6.5.2 sort

**[6.5.2/1]** What a parameter of a [type definition](#term.type.definition) stands for. An argument has a sort too: a type has the type sort, a [measure](#term.measure) has the measure sort, and a name alone has the sort of what it names.

<a id="rule.argument.read-by-parameter"></a>
**[6.5.2/2]** The implementation SHALL read an argument as a [measure](#term.measure) where the parameter it fills has the [measure sort](#term.sort.measure), and as a type where that parameter has the [type sort](#term.sort.type). *(Set 0026)*

<a id="rule.argument.sort-matches"></a>
> **[6.5.2/3]** [`CLEF3001`](diagnostics-catalog.md#CLEF3001) A program SHALL NOT supply an argument whose [sort](#term.sort) is different from the sort of the parameter it fills. *(Set 0026)*
> *Diagnostic `CLEF3001` (`diag.CCS8045`):* An argument has a sort different from the sort of the parameter it fills.

<a id="term.sort.type"></a>
### 6.5.3 type sort

**[6.5.3/1]** The [sort](#term.sort) of a parameter that stands for a type: the `int` in `option<int>`. *(kind of [sort](#term.sort))*

<a id="term.sort.measure"></a>
### 6.5.4 measure sort

**[6.5.4/1]** The [sort](#term.sort) of a parameter that stands for a [measure](#term.measure): the `m` in `float<m>`. *(kind of [sort](#term.sort))*

<a id="term.sort.dimension"></a>
### 6.5.5 dimension sort

**[6.5.5/1]** The [sort](#term.sort) of a parameter that stands for a [dimension](#term.dimension): the `Length` in `convertAndAdd<Length, km, m>`. *(kind of [sort](#term.sort))*

<a id="rule.generic-parameter.dimension-sort"></a>
**[6.5.5/2]** The implementation SHALL give a [generic parameter](#term.generic-parameter) declared as `dimension 'D` the [dimension sort](#term.sort.dimension), and give every [dimension](#term.dimension) the dimension sort. *(Set 0132)*

<a id="rule.argument.read-dimension"></a>
**[6.5.5/3]** The implementation SHALL read an argument as a [dimension](#term.dimension) where the parameter it fills has the [dimension sort](#term.sort.dimension). *(Set 0132)*

<a id="rule.dimension.variable-sort"></a>
> **[6.5.5/4]** [`CLEF3001`](diagnostics-catalog.md#CLEF3001) A program SHALL NOT write, in a [dimension](#term.dimension), a [generic parameter](#term.generic-parameter) whose [sort](#term.sort) is not the [dimension sort](#term.sort.dimension). *(Set 0132)*
> *Diagnostic `CLEF3001` (`diag.CCS8045`):* An argument has a sort different from the sort of the parameter it fills.

<a id="term.sort.axis"></a>
### 6.5.6 axis sort

**[6.5.6/1]** The [sort](#term.sort) of a [generic parameter](#term.generic-parameter) standing for a declared indexing coordinate, introduced by the [contextual keyword](05-lexical-structure.md#term.lexical-element.token.identifier.contextual-keyword) `axis`. *(kind of [sort](#term.sort))*

<a id="term.sort.basis"></a>
### 6.5.7 basis sort

**[6.5.7/1]** The [sort](#term.sort) of a [generic parameter](#term.generic-parameter) standing for a declared `basis` generator, introduced by the [contextual keyword](05-lexical-structure.md#term.lexical-element.token.identifier.contextual-keyword) `basis`. *(kind of [sort](#term.sort))*

<a id="term.sort.frame"></a>
### 6.5.8 frame sort

**[6.5.8/1]** The [sort](#term.sort) of a [generic parameter](#term.generic-parameter) standing for a declared coordinate `frame`, introduced by the [contextual keyword](05-lexical-structure.md#term.lexical-element.token.identifier.contextual-keyword) `frame`. *(kind of [sort](#term.sort))*

### 6.5.9 Rules

<a id="rule.numeric.definitions-take-a-measure"></a>
**[6.5.9/1]** The implementation SHALL supply `int` and `float` each as a [type definition](#term.type.definition) with exactly one parameter, of the [measure sort](#term.sort.measure); a [numeric type](#term.type.static.numeric) is one of those two with its [measure](#term.measure). *(Set 0026)*

<a id="sec.types.generic-parameters"></a>
## 6.6 Generic parameters and constraints

The names a definition is written over, and the conditions on what may be supplied for them.

### 6.6.1 Syntax

<a id="gram.typar-defn"></a><a id="gram.typar-defns"></a><a id="gram.typar-constraints"></a><a id="gram.constraint"></a><a id="gram.member-sig"></a><a id="gram.member-constraint"></a><a id="gram.named-typar"></a><a id="gram.closed-member"></a><a id="gram.closed-set-members"></a><a id="gram.closed-set-constraint"></a><a id="gram.equality-constraint"></a><a id="gram.comparison-constraint"></a><a id="gram.type-scrutinee"></a><a id="gram.type-pat-atom"></a><a id="gram.type-pat-and"></a><a id="gram.type-pat-tuple"></a><a id="gram.type-pat-or"></a><a id="gram.type-pat"></a><a id="gram.type-rule"></a><a id="gram.type-match-expr"></a>
```ebnf
typar-defn := typar | 'dimension' typar | 'basis' typar | 'frame' typar | 'axis' typar ( ':' measure )? | 'measure' typar ( ':' measure )?
typar-defns := '<' typar-defn ( ',' typar-defn )* typar-constraints? '>'
typar-constraints := 'when' constraint ( 'and' constraint )*
constraint := closed-set-constraint | member-constraint | equality-constraint | comparison-constraint
member-sig := 'static'? 'member' ( ident | '(' symbolic-op ')' ) ':' type
member-constraint := ( named-typar | '(' named-typar ( 'or' named-typar )+ ')' ) ':' '(' member-sig ')'
named-typar := "'" ident
closed-member := type
closed-set-members := closed-member ( '|' closed-member )*
closed-set-constraint := named-typar ':' '(' closed-set-members ')'
equality-constraint := named-typar ':' 'equality'
comparison-constraint := named-typar ':' 'comparison'
type-scrutinee := named-typar ( ',' named-typar )* | '(' named-typar ( ',' named-typar )* ')'
type-pat-atom := '_' | type | '(' type-pat ')'
type-pat-and := type-pat-atom ( '&' type-pat-atom )*
type-pat-tuple := type-pat-and ( ',' type-pat-and )*
type-pat-or := type-pat-tuple ( '|' type-pat-tuple )*
type-pat := type-pat-or
type-rule := type-pat ( 'when' expr )? '->' expr
type-match-expr := 'match' type-scrutinee 'with' '|'? type-rule ( '|' type-rule )*
```

<a id="term.generic-parameter"></a>
### 6.6.2 generic parameter

**[6.6.2/1]** A name that a definition is written over, so that the definition can be used with different arguments: the `'T` in `option<'T>`. It has a [sort](#term.sort). Inside the definition it is used as a [type variable](#term.type.static.variable) or as a [measure](#term.measure).

<a id="rule.generic-parameter.type-sort-unless-named"></a>
**[6.6.2/2]** The implementation SHALL give a [generic parameter](#term.generic-parameter) the [type sort](#term.sort.type) unless its declaration names another [sort](#term.sort). *(Set 0027)*

<a id="rule.generic-parameter.list.belongs"></a>
**[6.6.2/3]** The implementation SHALL make each name that a [definition expression](07-expressions.md#term.expression.definition) lists, as in `let f<'a, 'b> p1 ... pn = e`, a [generic parameter](#term.generic-parameter) of that definition, and take every use of the name within the definition as that generic parameter. *(exception to [`rule.type-variable.named.one-variable`](#rule.type-variable.named.one-variable); Set 0120)*

<a id="rule.generic-parameter.list.complete"></a>
> **[6.6.2/4]** [`CLEF3028`](diagnostics-catalog.md#CLEF3028) A program SHALL NOT write a [definition expression](07-expressions.md#term.expression.definition) that lists [generic parameters](#term.generic-parameter), where [generalization](07-expressions.md#term.generalization) would make a [type variable](#term.type.static.variable) or a [measure variable](#term.measure.variable) that the list does not name a generic parameter of the definition. *(Set 0120)*
> *Diagnostic `CLEF3028` (`diag.generic-parameter.not-listed`):* A definition that lists its generic parameters would have one that the list leaves out.

<a id="rule.generic-parameter.list.on-pure-value"></a>
> **[6.6.2/5]** A program MAY write a list of [generic parameters](#term.generic-parameter) on a [definition expression](07-expressions.md#term.expression.definition) that binds a single name with no parameters, `let x<'T> = e`, where `e` is [pure](07-expressions.md#term.pure) or is a [function expression](07-expressions.md#term.expression.function). *(when [pure](07-expressions.md#term.pure); Set 0135)*

<a id="rule.generic-parameter.list.value-must-be-pure"></a>
> **[6.6.2/6]** [`CLEF3029`](diagnostics-catalog.md#CLEF3029) A program SHALL NOT write a list of [generic parameters](#term.generic-parameter) on a [definition expression](07-expressions.md#term.expression.definition) with no parameters whose defining expression is neither [pure](07-expressions.md#term.pure) nor a [function expression](07-expressions.md#term.expression.function). *(Set 0135)*
> *Diagnostic `CLEF3029` (`diag.generic-parameter.value-not-pure`):* A definition with no parameters lists generic parameters, and its defining expression is neither pure nor a function expression.

<a id="rule.generic-parameter.list.local-allowed"></a>
> **[6.6.2/7]** A program MAY write an explicit list of [generic parameters](#term.generic-parameter) on a local [definition expression](07-expressions.md#term.expression.definition) inside an expression, subject to the same completeness, purity, and [generalization](07-expressions.md#term.generalization) rules as a module-level definition. *(Set 0193)*

<a id="term.constraint"></a>
### 6.6.3 constraint

**[6.6.3/1]** A condition on a [generic parameter](#term.generic-parameter) that limits what may be supplied for it.

<a id="rule.generic-parameter.list.constraints-written"></a>
> **[6.6.3/2]** [`CLEF3027`](diagnostics-catalog.md#CLEF3027) A program SHALL NOT write a [definition expression](07-expressions.md#term.expression.definition) that lists [generic parameters](#term.generic-parameter), where a rule gives a listed generic parameter a [constraint](#term.constraint) that the list does not write for it. *(Set 0120)*
> *Diagnostic `CLEF3027` (`diag.generic-parameter.constraint-not-written`):* A definition that lists its generic parameters needs, for one of them, a constraint that the list does not write.

<a id="rule.generic-parameter.list.constraints-given"></a>
**[6.6.3/3]** The implementation SHALL give a listed [generic parameter](#term.generic-parameter) each [constraint](#term.constraint) that the list writes for it. *(Set 0120)*

<a id="term.constraint.member"></a>
### 6.6.4 member constraint

**[6.6.4/1]** A [constraint](#term.constraint) that the type supplied has a member of a given name and type. *(kind of [constraint](#term.constraint))*

<a id="rule.constraint.member.not-left-to-run-time"></a>
**[6.6.4/2]** The implementation SHALL NOT leave a [member constraint](#term.constraint.member) to be resolved at [run time](01-program-structure.md#term.phase.run-time). *(when [run time](01-program-structure.md#term.phase.run-time); Set 0027)*

<a id="rule.member-constraint.satisfied"></a>
**[6.6.4/3]** The implementation SHALL treat a concrete [static type](#term.type.static) as meeting a [member constraint](#term.constraint.member) on a [generic parameter](#term.generic-parameter) where its [type definition](#term.type.definition) declares a matching [instance member](#term.member.instance) or [static member](#term.member.static) (or where a built-in type supports that operation), and for a multi-parameter `or` constraint where at least one of the listed types declares it. *(Set 0153)*

<a id="rule.member-constraint.required"></a>
> **[6.6.4/4]** [`CLEF3030`](diagnostics-catalog.md#CLEF3030) A program SHALL NOT supply, for a [generic parameter](#term.generic-parameter) carrying a [member constraint](#term.constraint.member), a [static type](#term.type.static) that does not meet that constraint. *(Set 0153)*
> *Diagnostic `CLEF3030` (`diag.member-constraint.not-met`):* A type supplied for a generic parameter, or a member of its closed-set constraint, does not declare the member required by its member constraint.

<a id="rule.member-constraint.direct-call"></a>
**[6.6.4/5]** Within a definition whose [generic parameter](#term.generic-parameter) `'a` carries a [member constraint](#term.constraint.member), the implementation SHALL allow calling that constrained [instance member](#term.member.instance) as `x.Name` on a value `x` of type `'a` and that constrained [static member](#term.member.static) as `'a.Name`. *(Set 0153)*

<a id="rule.member-constraint.with-closed-set"></a>
> **[6.6.4/6]** [`CLEF3030`](diagnostics-catalog.md#CLEF3030) A program SHALL NOT place both a [closed-set constraint](#term.constraint.closed-set) and a [member constraint](#term.constraint.member) on a [generic parameter](#term.generic-parameter) where any member of the closed set fails to meet the member constraint. *(Set 0153)*
> *Diagnostic `CLEF3030` (`diag.member-constraint.not-met`):* A type supplied for a generic parameter, or a member of its closed-set constraint, does not declare the member required by its member constraint.

<a id="term.constraint.closed-set"></a>
### 6.6.5 closed-set constraint

**[6.6.5/1]** A [constraint](#term.constraint) that the type supplied is one of a listed set of types, its members: `'T : (int | string)`. *(kind of [constraint](#term.constraint))*

<a id="rule.constraint.closed-set.same-type-decides"></a>
**[6.6.5/2]** The implementation SHALL treat a type as meeting a [closed-set constraint](#term.constraint.closed-set) where, and only where, it is the same type as one of the members. *(Set 0027)*

<a id="rule.constraint.closed-set.member-required"></a>
> **[6.6.5/3]** [`CLEF3026`](diagnostics-catalog.md#CLEF3026) A program SHALL NOT supply, for a [generic parameter](#term.generic-parameter) that has a [closed-set constraint](#term.constraint.closed-set), a type that does not meet it. *(Set 0027)*
> *Diagnostic `CLEF3026` (`diag.CCS8502`):* No member of a closed set is the type supplied.

<a id="rule.constraint.closed-set.not-a-type"></a>
> **[6.6.5/4]** [`CLEF3025`](diagnostics-catalog.md#CLEF3025) A program SHALL NOT write a closed set of types, `(A | B)`, where a type is required. *(Set 0027)*
> *Diagnostic `CLEF3025` (`diag.CCS8501`):* A closed set of types is written where a type is required.

<a id="rule.closed-set.carried-laws.discharged"></a>
> **[6.6.5/5]** [`CLEF3031`](diagnostics-catalog.md#CLEF3031) A program SHALL NOT attach a carried law (`with Law`) to a [closed-set constraint](#term.constraint.closed-set) where that law is refuted or unsettled for any member of the closed set at [compile time](01-program-structure.md#term.phase.compile-time). *(Set 0166)*
> *Diagnostic `CLEF3031` (`diag.CCS8510`):* A carried law attached to a closed-set constraint failed or could not be proved for one or more members of the closed set.

<a id="rule.closed-set.carried-laws.transport"></a>
**[6.6.5/6]** Where carried laws on a [closed-set constraint](#term.constraint.closed-set) are discharged, the implementation SHALL transport that evidence automatically to every subset and intersection of that closed set without re-proving it. *(Set 0166)*

<a id="term.constraint.dimension"></a>
### 6.6.6 dimension bound

**[6.6.6/1]** A [constraint](#term.constraint) that the [measure](#term.measure) supplied has a given [dimension](#term.dimension): `measure 'L : Length`. *(kind of [constraint](#term.constraint))*

<a id="term.constraint.equality"></a>
### 6.6.7 equality constraint

**[6.6.7/1]** A [constraint](#term.constraint) that is met by a type that an [equality](07-expressions.md#term.comparison.equality) can be applied to. It is written `'T : equality`. *(kind of [constraint](#term.constraint))*

<a id="term.constraint.comparison"></a>
### 6.6.8 comparison constraint

**[6.6.8/1]** A [constraint](#term.constraint) that is met by a type that an [ordering](07-expressions.md#term.comparison.ordering) can be applied to. It is written `'T : comparison`. *(kind of [constraint](#term.constraint))*

### 6.6.9 Rules

<a id="rule.type-variable.named.one-variable"></a>
**[6.6.9/1]** The implementation SHALL take every use of one name for a [type variable](#term.type.static.variable) or a [measure variable](#term.measure.variable), within the [definition expression](07-expressions.md#term.expression.definition) that the name belongs to, as the same variable; a name belongs to the outermost definition expression that writes it in its own parameters or result annotation and, where none does, to the innermost definition expression around it. *(Set 0119)*

<a id="rule.type-variable.named.not-fixed"></a>
> **[6.6.9/2]** [`CLEF3049`](diagnostics-catalog.md#CLEF3049) A program SHALL NOT write a definition in which a rule requires a [type variable](#term.type.static.variable) or a [measure variable](#term.measure.variable) that the program writes with a name to be the same as any type or measure but itself. *(exception to [`rule.unification.makes-same`](#rule.unification.makes-same); Set 0119)*

<a id="rule.dimension-variable.named.one-variable"></a>
**[6.6.9/3]** The implementation SHALL take every use of one name for a [dimension variable](#term.dimension.variable), within the [definition expression](07-expressions.md#term.expression.definition) that the name belongs to, as the same variable, a name belonging to a definition by the same rule as a [type variable](#term.type.static.variable). *(Set 0132)*

<a id="rule.dimension-variable.named.not-fixed"></a>
> **[6.6.9/4]** [`CLEF3050`](diagnostics-catalog.md#CLEF3050) A program SHALL NOT write a definition in which a rule requires a [dimension variable](#term.dimension.variable) that the program writes with a name to be the same as any [dimension](#term.dimension) but itself. *(exception to [`rule.unification.dimension`](#rule.unification.dimension); Set 0132)*

<a id="rule.generic-parameter.list.dimension-complete"></a>
> **[6.6.9/5]** [`CLEF3028`](diagnostics-catalog.md#CLEF3028) A program SHALL NOT write a [definition expression](07-expressions.md#term.expression.definition) that lists [generic parameters](#term.generic-parameter), where [generalization](07-expressions.md#term.generalization) would make a [dimension variable](#term.dimension.variable) that the list does not name a generic parameter of the definition. *(Set 0132)*
> *Diagnostic `CLEF3028` (`diag.generic-parameter.not-listed`):* A definition that lists its generic parameters would have one that the list leaves out.

<a id="rule.type-match.multi-typar-scrutinee"></a>
**[6.6.9/6]** The implementation SHALL accept multi-parameter [type matches](07-expressions.md#term.expression.type-match) `match 'T1, ..., 'Tn with` (and parenthesized `match ('T1, ..., 'Tn) with`), applying strict-subset specificity, equivalence gluing, static guard evaluation, and exhaustiveness checking uniformly over the product of the scrutinized generic parameters. *(Set 0210)*

<a id="sec.types.definitions"></a>
## 6.7 Kinds of type definition

The kinds of type definition a program can write, and which of them make a new type.

<a id="term.type-trait"></a>
### 6.7.1 type trait

**[6.7.1/1]** A name written after `:` in the head of a [type definition](#term.type.definition) that states a property of the type: `type T : trait1, trait2 = …`. Several are separated by commas.

<a id="rule.type-trait.known"></a>
> **[6.7.1/2]** [`CLEF3012`](diagnostics-catalog.md#CLEF3012) A program SHALL NOT write, as a [type trait](#term.type-trait), a name that is not the name of a type trait. *(Set 0074)*
> *Diagnostic `CLEF3012` (`diag.CCS0041`):* `UnknownTrait`: a name written as a type trait is not the name of one.

<a id="rule.type-trait.name-not-reserved"></a>
**[6.7.1/3]** The implementation SHALL NOT treat the name of a [type trait](#term.type-trait) as a keyword: written anywhere but as a type trait, it is an identifier like any other. *(Set 0074)*

<a id="term.type-trait.require-qualified-access"></a>
### 6.7.2 requireQualifiedAccess trait

**[6.7.2/1]** The [type trait](#term.type-trait) `requireQualifiedAccess`. On a [union definition](#term.type.definition.union) it leaves each [case](#term.type.definition.union.case) to be named only with its type before it. *(kind of [type trait](#term.type-trait))*

<a id="term.type-trait.no-comparison"></a>
### 6.7.3 noComparison trait

**[6.7.3/1]** The [type trait](#term.type-trait) `noComparison`. A type whose definition has it has [equality](07-expressions.md#term.comparison.equality) and no [ordering](07-expressions.md#term.comparison.ordering). *(kind of [type trait](#term.type-trait))*

<a id="term.type-trait.no-equality"></a>
### 6.7.4 noEquality trait

**[6.7.4/1]** The [type trait](#term.type-trait) `noEquality`. A type whose definition has it has no [comparison](07-expressions.md#term.comparison). *(kind of [type trait](#term.type-trait))*

<a id="term.type-trait.custom-equality"></a>
### 6.7.5 customEquality trait

**[6.7.5/1]** The [type trait](#term.type-trait) `customEquality`, written on a [record definition](#term.type.definition.record) or [union definition](#term.type.definition.union) that supplies its own [equality](07-expressions.md#term.comparison.equality) via a `static member (=)`. *(kind of [type trait](#term.type-trait))*

<a id="term.type-trait.custom-comparison"></a>
### 6.7.6 customComparison trait

**[6.7.6/1]** The [type trait](#term.type-trait) `customComparison`, written on a [record definition](#term.type.definition.record) or [union definition](#term.type.definition.union) that supplies its own [ordering](07-expressions.md#term.comparison.ordering) via a `static member CompareTo`. *(kind of [type trait](#term.type-trait))*

<a id="term.type-trait.struct"></a>
### 6.7.7 struct trait

**[6.7.7/1]** The [type trait](#term.type-trait) `struct`, written on a [record definition](#term.type.definition.record) or a [union definition](#term.type.definition.union): `type T : struct = …`. A [value](07-expressions.md#term.value) of such a type is held in place, where it is used. *(kind of [type trait](#term.type-trait))*

<a id="rule.struct.records-and-unions-only"></a>
> **[6.7.7/2]** [`CLEF3014`](diagnostics-catalog.md#CLEF3014) A program SHALL NOT write the [struct trait](#term.type-trait.struct) on a [type definition](#term.type.definition) that is neither a [record definition](#term.type.definition.record) nor a [union definition](#term.type.definition.union). *(Set 0139)*
> *Diagnostic `CLEF3014` (`diag.struct.wrong-kind`):* The `struct` trait is written on a type definition that is neither a record definition nor a union definition.

<a id="rule.struct.not-cyclic-by-value"></a>
> **[6.7.7/3]** [`CLEF3013`](diagnostics-catalog.md#CLEF3013) A program SHALL NOT write a [type definition](#term.type.definition) with the [struct trait](#term.type-trait.struct) whose [fields](07-expressions.md#term.field) or [cases](#term.type.definition.union.case) contain that type itself directly, or through [tuple types](#term.type.static.tuple) or other types whose definitions have the struct trait. *(Set 0139)*
> *Diagnostic `CLEF3013` (`diag.struct.cyclic-by-value`):* A type definition with the `struct` trait contains itself by value, directly or through tuples or other `struct` types.

<a id="term.type-trait.no-copy"></a>
### 6.7.8 noCopy trait

**[6.7.8/1]** The [type trait](#term.type-trait) `noCopy`, written on a [type definition](#term.type.definition) with the [struct trait](#term.type-trait.struct): `type T : struct, noCopy = …`. A [value](07-expressions.md#term.value) of such a type is not implicitly copied. *(kind of [type trait](#term.type-trait))*

<a id="rule.no-copy.requires-struct"></a>
> **[6.7.8/2]** [`CLEF3015`](diagnostics-catalog.md#CLEF3015) A program SHALL NOT write the [noCopy trait](#term.type-trait.no-copy) on a [type definition](#term.type.definition) that does not also have the [struct trait](#term.type-trait.struct). *(Set 0142)*
> *Diagnostic `CLEF3015` (`diag.no-copy.requires-struct`):* The `noCopy` trait is written on a type definition that does not have the `struct` trait.

<a id="term.type-trait.struct-of-arrays"></a>
### 6.7.9 structOfArrays trait

**[6.7.9/1]** The [type trait](#term.type-trait) `structOfArrays` (optionally with an alignment argument), written on a columnar [record definition](#term.type.definition.record) whose fields are immutable [view](07-expressions.md#term.view) or [array](07-expressions.md#term.array) columns. *(kind of [type trait](#term.type-trait))*

<a id="rule.struct-of-arrays.columnar-record"></a>
> **[6.7.9/2]** [`CLEF3018`](diagnostics-catalog.md#CLEF3018) A program SHALL NOT write the [structOfArrays trait](#term.type-trait.struct-of-arrays) on a [type definition](#term.type.definition) unless it is a [record definition](#term.type.definition.record) with at least two [fields](07-expressions.md#term.field), none of which is a [mutable field](07-expressions.md#term.mutable-storage.field), and each of which has a [view](07-expressions.md#term.view) or [array](07-expressions.md#term.array) type; such a record is held in place as with the [struct trait](#term.type-trait.struct). *(Set 0154)*
> *Diagnostic `CLEF3018` (`diag.struct-of-arrays.invalid-shape`):* The `structOfArrays` trait is written on a type definition that is not a record of two or more immutable view or array column fields.

<a id="term.field-modifier"></a>
### 6.7.10 field modifier

**[6.7.10/1]** A modifier attached to a [field](07-expressions.md#term.field) of a [record definition](#term.type.definition.record): prefix `volatile` or trailing `with offset(n)`.

<a id="term.field-modifier.volatile"></a>
### 6.7.11 volatile modifier

**[6.7.11/1]** The [field modifier](#term.field-modifier) `volatile`, written as a contextual keyword directly after `mutable` on a [mutable field](07-expressions.md#term.mutable-storage.field) whose reads and writes are volatile memory transactions. *(kind of [field modifier](#term.field-modifier))*

<a id="rule.volatile.requires-mutable"></a>
> **[6.7.11/2]** [`CLEF3020`](diagnostics-catalog.md#CLEF3020) A program SHALL NOT write the [volatile modifier](#term.field-modifier.volatile) on a [field](07-expressions.md#term.field) that is not a [mutable field](07-expressions.md#term.mutable-storage.field). *(Set 0155)*
> *Diagnostic `CLEF3020` (`diag.field-modifier.volatile-requires-mutable`):* The `volatile` modifier is written on a field that is not `mutable`.

<a id="term.field-modifier.offset"></a>
### 6.7.12 offset modifier

**[6.7.12/1]** The [field modifier](#term.field-modifier) `offset(n)`, fixing the byte offset `n` of a [field](07-expressions.md#term.field) from the start of a `struct(layout = Explicit)` record. *(kind of [field modifier](#term.field-modifier))*

<a id="rule.field-offset.explicit-struct"></a>
> **[6.7.12/2]** [`CLEF3019`](diagnostics-catalog.md#CLEF3019) A program SHALL NOT write the [offset modifier](#term.field-modifier.offset) `offset(n)` unless the enclosing [record definition](#term.type.definition.record) has `struct(layout = Explicit)` and `n` is a non-negative integer constant. *(Set 0155)*
> *Diagnostic `CLEF3019` (`diag.field-modifier.invalid-offset`):* An `offset(n)` field modifier is written outside a `struct(layout = Explicit)` record or with a negative or non-constant offset.

<a id="term.member"></a>
### 6.7.13 member

**[6.7.13/1]** A function or computed value defined as part of a [record definition](#term.type.definition.record), [union definition](#term.type.definition.union), or [enumeration](#term.type.definition.enumeration).

<a id="rule.member.no-field-or-case-clash"></a>
> **[6.7.13/2]** [`CLEF3016`](diagnostics-catalog.md#CLEF3016) A program SHALL NOT define a [member](#term.member) on a [type definition](#term.type.definition) with the same name as a [field](07-expressions.md#term.field) or [case](#term.type.definition.union.case) of that type definition. *(Set 0146)*
> *Diagnostic `CLEF3016` (`diag.member.clashes-with-field-or-case`):* A member has the same name as a field or case of its type definition.

<a id="rule.member.names-differ"></a>
> **[6.7.13/3]** [`CLEF3017`](diagnostics-catalog.md#CLEF3017) A program SHALL NOT define two [members](#term.member) with the same name on one [type definition](#term.type.definition). *(Set 0146)*
> *Diagnostic `CLEF3017` (`diag.member.duplicate-name`):* One type definition declares two members with the same name.

<a id="rule.member.positional-arguments"></a>
**[6.7.13/4]** The implementation SHALL bind arguments in every call to an [instance member](#term.member.instance) or [static member](#term.member.static) strictly by position against the member's declared parameter patterns, uniform with [application](07-expressions.md#term.expression.application), without named-argument reordering or implicit optional-argument omission. *(Set 0218)*

<a id="rule.member.generic-parameters"></a>
**[6.7.13/5]** The implementation SHALL allow an individual [member](#term.member) to declare its own explicit list of [generic parameters](#term.generic-parameter) in addition to any generic parameters of its enclosing [type definition](#term.type.definition), checking that list under the same completeness and purity rules as a module-level definition. *(Set 0218)*

<a id="term.member.instance"></a>
### 6.7.14 instance member

**[6.7.14/1]** A [member](#term.member) written `member this.Name ...` that operates on a value of its type, called as `v.Name`. *(kind of [member](#term.member))*

<a id="rule.member.instance.call"></a>
**[6.7.14/2]** Where an [instance member](#term.member.instance) `member this.Name p1 ... pn = e` is called on a value `v` as `v.Name a1 ... an` (or `v.Name` where there are no parameters), the implementation SHALL evaluate `e` with `this` bound to `v` and each parameter bound to its argument. *(Set 0146)*

<a id="term.member.static"></a>
### 6.7.15 static member

**[6.7.15/1]** A [member](#term.member) written `static member Name ...` associated with its type rather than a particular value, called as `T.Name`. *(kind of [member](#term.member))*

<a id="rule.member.static.call"></a>
**[6.7.15/2]** Where a [static member](#term.member.static) `static member Name p1 ... pn = e` of a [type definition](#term.type.definition) `T` is called as `T.Name a1 ... an` (or `T.Name` where there are no parameters), the implementation SHALL evaluate `e` with each parameter bound to its argument. *(Set 0146)*

<a id="term.type-extension"></a>
### 6.7.16 type extension

**[6.7.16/1]** A declaration `type T with ...` that adds [instance members](#term.member.instance) or [static members](#term.member.static) to an existing [record definition](#term.type.definition.record), [union definition](#term.type.definition.union), or [enumeration](#term.type.definition.enumeration) without defining a new type.

<a id="rule.type-extension.members-only"></a>
> **[6.7.16/2]** [`CLEF3022`](diagnostics-catalog.md#CLEF3022) A program SHALL NOT declare [fields](07-expressions.md#term.field) or [cases](#term.type.definition.union.case) in a [type extension](#term.type-extension). *(Set 0169)*
> *Diagnostic `CLEF3022` (`diag.type-extension.fields-not-allowed`):* A type extension attempts to add fields or union cases rather than members.

<a id="rule.type-extension.no-abbreviation"></a>
> **[6.7.16/3]** [`CLEF3021`](diagnostics-catalog.md#CLEF3021) A program SHALL NOT write a [type extension](#term.type-extension) on a [type abbreviation](#term.type.definition.abbreviation). *(Set 0169)*
> *Diagnostic `CLEF3021` (`diag.type-extension.abbreviation`):* A type extension names a type abbreviation rather than a record, union, or enumeration definition.

<a id="term.type-extension.intrinsic"></a>
### 6.7.17 intrinsic type extension

**[6.7.17/1]** A [type extension](#term.type-extension) declared in the same [module](08-modules.md#term.module) as the [type definition](#term.type.definition) it extends. *(kind of [type extension](#term.type-extension))*

<a id="rule.type-extension.intrinsic.part-of-type"></a>
**[6.7.17/2]** Where a [type extension](#term.type-extension) is declared in the same [module](08-modules.md#term.module) as the [type definition](#term.type.definition) it extends, the implementation SHALL treat it as an [intrinsic type extension](#term.type-extension.intrinsic) whose [members](#term.member) belong to that type everywhere the type is in scope. *(Set 0169)*

<a id="rule.type-extension.intrinsic.no-clash"></a>
> **[6.7.17/3]** [`CLEF3017`](diagnostics-catalog.md#CLEF3017) A program SHALL NOT declare a [member](#term.member) in an [intrinsic type extension](#term.type-extension.intrinsic) with the same name as an existing member, [field](07-expressions.md#term.field), or [case](#term.type.definition.union.case) of that [type definition](#term.type.definition). *(Set 0169)*
> *Diagnostic `CLEF3017` (`diag.member.duplicate-name`):* One type definition declares two members with the same name.

<a id="term.type-extension.optional"></a>
### 6.7.18 optional type extension

**[6.7.18/1]** A [type extension](#term.type-extension) declared in a different [module](08-modules.md#term.module) from the [type definition](#term.type.definition) it extends. *(kind of [type extension](#term.type-extension))*

<a id="rule.type-extension.optional.open-required"></a>
**[6.7.18/2]** Where a [type extension](#term.type-extension) is declared in a different [module](08-modules.md#term.module) from the [type definition](#term.type.definition) it extends, the implementation SHALL treat it as an [optional type extension](#term.type-extension.optional) whose [members](#term.member) are in scope only where that module is opened by a [module import](08-modules.md#term.module.import). *(Set 0169)*

<a id="rule.type-extension.optional.precedence"></a>
**[6.7.18/3]** Where a [type definition](#term.type.definition) has an original or [intrinsic](#term.type-extension.intrinsic) [member](#term.member) with the same name as an [optional type extension](#term.type-extension.optional) member in scope, the implementation SHALL resolve to the original or intrinsic member. *(Set 0169)*

<a id="rule.type-extension.optional.no-abstract-internals"></a>
> **[6.7.18/4]** [`CLEF6013`](diagnostics-catalog.md#CLEF6013) A program SHALL NOT access hidden fields or cases of an [abstract type](08-modules.md#term.module-signature.abstract-type) inside an [optional type extension](#term.type-extension.optional). *(Set 0169)*

### 6.7.19 Rules

<a id="rule.type-definition.makes-new-type"></a>
**[6.7.19/1]** The implementation SHALL treat the type made of a [record definition](#term.type.definition.record), a [union definition](#term.type.definition.union) or an [enumeration](#term.type.definition.enumeration) as a different type from the type made of every other [type definition](#term.type.definition). *(Set 0028)*

<a id="rule.type-abbreviation.same-as-abbreviated"></a>
**[6.7.19/2]** The implementation SHALL treat a type written with a [type abbreviation](#term.type.definition.abbreviation) as the same type as the type it abbreviates. *(exception to [`rule.type.named.same-type`](#rule.type.named.same-type); Set 0028)*

<a id="rule.type-abbreviation.not-cyclic"></a>
> **[6.7.19/3]** [`CLEF3010`](diagnostics-catalog.md#CLEF3010) A program SHALL NOT define a [type abbreviation](#term.type.definition.abbreviation) that abbreviates a type written with that abbreviation, directly or through other abbreviations. *(Set 0028)*
> *Diagnostic `CLEF3010` (`diag.type-abbreviation.cyclic`):* Replacing a type abbreviation by the type it abbreviates never ends.

<a id="rule.type-abbreviation.uses-every-parameter"></a>
> **[6.7.19/4]** [`CLEF3011`](diagnostics-catalog.md#CLEF3011) A program SHALL NOT declare, on a [type abbreviation](#term.type.definition.abbreviation), a [generic parameter](#term.generic-parameter) that neither the abbreviated type nor a [constraint](#term.constraint) on the abbreviation uses. *(Set 0028)*
> *Diagnostic `CLEF3011` (`diag.type-abbreviation.unused-parameter`):* A type abbreviation declares a generic parameter that the abbreviated type does not use and no constraint on the abbreviation uses.

<a id="rule.record.field-names-differ"></a>
> **[6.7.19/5]** [`CLEF4047`](diagnostics-catalog.md#CLEF4047) A program SHALL NOT give two [fields](07-expressions.md#term.field) of one [record definition](#term.type.definition.record) the same name. *(Set 0051)*

<a id="rule.union.case-names-differ"></a>
> **[6.7.19/6]** [`CLEF4055`](diagnostics-catalog.md#CLEF4055) A program SHALL NOT give two [cases](#term.type.definition.union.case) of one [union definition](#term.type.definition.union) the same name. *(Set 0053)*

<a id="rule.union.case-name-uppercase"></a>
> **[6.7.19/7]** [`CLEF4054`](diagnostics-catalog.md#CLEF4054) A program SHALL NOT give a [case](#term.type.definition.union.case) a name that begins with a character other than an uppercase letter. *(Set 0053)*

<a id="rule.enumeration.constant-names-differ"></a>
> **[6.7.19/8]** [`CLEF4019`](diagnostics-catalog.md#CLEF4019) A program SHALL NOT give two [constants](#term.type.definition.enumeration.constant) of one [enumeration](#term.type.definition.enumeration) the same name. *(Set 0057)*

<a id="rule.enumeration.constant-value"></a>
> **[6.7.19/9]** [`CLEF4020`](diagnostics-catalog.md#CLEF4020) A program SHALL NOT give an [enumeration constant](#term.type.definition.enumeration.constant) anything other than a character literal or a constant expression (set 77) that names only constants written before it in the same enumeration and literal definitions (set 87), an [integer literal](05-lexical-structure.md#term.lexical-element.token.literal.numeric.integer) being the simplest, or give the constants of one [enumeration](#term.type.definition.enumeration) integers for some and characters for others. *(Set 0057)*

<a id="rule.enumeration.header.makes-enumeration"></a>
**[6.7.19/10]** The implementation SHALL read a [type definition](#term.type.definition) that has a [header function](#term.type.definition.enumeration.header-function) as an [enumeration](#term.type.definition.enumeration) whose [enumeration constants](#term.type.definition.enumeration.constant) are integers. *(Set 0077)*

<a id="rule.enumeration.header.form"></a>
> **[6.7.19/11]** [`CLEF4023`](diagnostics-catalog.md#CLEF4023) A program SHALL NOT write a [header function](#term.type.definition.enumeration.header-function) that is not `fun i -> e`, where `i` is one name and `e` is a [constant expression](07-expressions.md#term.expression.constant) that names nothing but `i` and literal definitions (set 87). *(Set 0077)*

<a id="rule.enumeration.header.gives-integer"></a>
**[6.7.19/12]** The implementation SHALL give each [enumeration constant](#term.type.definition.enumeration.constant) that is written with no value the integer that the body of the [header function](#term.type.definition.enumeration.header-function) `fun i -> e` has where `i` stands for the position of the constant among the constants of the [enumeration](#term.type.definition.enumeration), counted from 0. *(Set 0077)*

<a id="rule.enumeration.constant-without-value"></a>
> **[6.7.19/13]** [`CLEF4022`](diagnostics-catalog.md#CLEF4022) A program SHALL NOT write an [enumeration constant](#term.type.definition.enumeration.constant) with no value where its [enumeration](#term.type.definition.enumeration) has no [header function](#term.type.definition.enumeration.header-function), or where a constant written before it has a value. *(Set 0077)*

<a id="rule.enumeration.earlier-constant-is-integer"></a>
**[6.7.19/14]** In the [constant expression](07-expressions.md#term.expression.constant) written for an [enumeration constant](#term.type.definition.enumeration.constant), the implementation SHALL read the name alone of a constant written before it in the same [enumeration](#term.type.definition.enumeration) as the integer of that constant. *(exception to [`rule.enumeration.constant-qualified`](07-expressions.md#rule.enumeration.constant-qualified); Set 0077)*

<a id="rule.enumeration.computed-when-read"></a>
**[6.7.19/15]** The implementation SHALL determine the integer of every [enumeration constant](#term.type.definition.enumeration.constant) when it reads the [enumeration](#term.type.definition.enumeration), without running the program. *(Set 0077)*

<a id="rule.enumeration.constant-computable"></a>
> **[6.7.19/16]** [`CLEF4021`](diagnostics-catalog.md#CLEF4021) A program SHALL NOT write an [enumeration](#term.type.definition.enumeration) in which the [header function](#term.type.definition.enumeration.header-function) at the position of a constant, or the [constant expression](07-expressions.md#term.expression.constant) written for a constant, has no [value](07-expressions.md#term.value). *(Set 0077)*

<a id="rule.enumeration.constants-may-share-integer"></a>
> **[6.7.19/17]** A program MAY give two [enumeration constants](#term.type.definition.enumeration.constant) of one [enumeration](#term.type.definition.enumeration) the same integer. *(Set 0077)*

<a id="sec.types.axes"></a>
## 6.8 Named axes, Dsp.Signal, and named tensors

Contextual `axis` declarations, the `Axis` sort, sampled `Dsp.Signal`, and logical-order `Tensor` types.

### 6.8.1 Syntax

<a id="gram.axis-defn"></a><a id="gram.axis-slot"></a><a id="gram.axis-list"></a>
```ebnf
axis-defn := 'axis' access? ident ( ',' ident )* ( ':' measure )? | 'axis' access? ident '=' 'basis' long-ident
axis-slot := long-ident | ident ':' long-ident | '..' typar
axis-list := '[' axis-slot ( ';' axis-slot )* ';'? ']'
```

<a id="term.axis"></a>
### 6.8.2 axis

**[6.8.2/1]** A nominal discrete or sampled indexing coordinate declared with the [contextual keyword](05-lexical-structure.md#term.lexical-element.token.identifier.contextual-keyword) `axis` and an optional sampling [dimension](#term.dimension), belonging to the [axis sort](#term.sort.axis).

<a id="rule.axis.sort-and-identity"></a>
> **[6.8.2/2]** [`CLEF3002`](diagnostics-catalog.md#CLEF3002) A program SHALL NOT unify distinct nominal [axes](#term.axis), supply a non-axis identifier in an [axis sort](#term.sort.axis) position, or refer to an axis absent from an operand. *(Set 0178)*
> *Diagnostic `CLEF3002` (`diag.CCS8560`):* An axis identity mismatches, is absent from an operand, fails its sampling-dimension check, or a non-axis identifier appears in an `Axis` sort position.

<a id="term.signal"></a>
### 6.8.3 DSP signal

**[6.8.3/1]** A `struct` type `Dsp.Signal<axis 'A, measure 'Step, measure 'Val>` pairing a positive sample step `float<'Step>` with contiguous `ReadOnlyView<float<'Val>>` storage along a [named axis](#term.axis) `'A`.

<a id="rule.signal.dimension-match"></a>
> **[6.8.3/2]** [`CLEF3002`](diagnostics-catalog.md#CLEF3002) A program SHALL NOT form a [DSP signal](#term.signal) `Dsp.Signal<'A, 'Step, 'Val>` whose step [measure](#term.measure) `'Step` does not have the sampling [dimension](#term.dimension) of `'A`. *(Set 0178)*
> *Diagnostic `CLEF3002` (`diag.CCS8560`):* An axis identity mismatches, is absent from an operand, fails its sampling-dimension check, or a non-axis identifier appears in an `Axis` sort position.

<a id="term.named-tensor"></a>
### 6.8.4 named tensor

**[6.8.4/1]** A type `Tensor<'E, axis-list>` indexing elements of a [numeric kind](#term.numeric-kind) `'E` by a statically fixed or single-tail-polymorphic logical list of [named axes](#term.axis) and role-tagged slots.

<a id="rule.named-tensor.no-duplicate-bare-axis"></a>
> **[6.8.4/2]** [`CLEF3003`](diagnostics-catalog.md#CLEF3003) A program SHALL NOT repeat a bare [axis](#term.axis) in the axis list of a [named tensor](#term.named-tensor) without assigning distinct role tags. *(Set 0178)*
> *Diagnostic `CLEF3003` (`diag.CCS8561`):* A bare axis appears more than once in a tensor axis list without distinct role tags.

<a id="rule.named-tensor.explicit-broadcast"></a>
> **[6.8.4/3]** [`CLEF3004`](diagnostics-catalog.md#CLEF3004) A program SHALL NOT apply an element-wise operation to [named tensors](#term.named-tensor) whose logical [axis](#term.axis) sets differ without an explicit `Tensor.broadcast`. *(Set 0178)*
> *Diagnostic `CLEF3004` (`diag.CCS8562`):* An element-wise tensor operation receives operands whose logical axis sets do not match (broadcasting must be explicit).

<a id="rule.named-tensor.shared-extent"></a>
> **[6.8.4/4]** [`CLEF3005`](diagnostics-catalog.md#CLEF3005) Under the static-proof policy, a program SHALL NOT perform a [named tensor](#term.named-tensor) contraction or element-wise operation whose shared-extent relation `len(x, A) = len(y, A)` cannot be established. *(Set 0178)*
> *Diagnostic `CLEF3005` (`diag.CCS8563`):* A required shared-extent relation between matching tensor axes cannot be proved under the static-proof policy.

<a id="rule.named-tensor.flatten-linear"></a>
> **[6.8.4/5]** [`CLEF3006`](diagnostics-catalog.md#CLEF3006) A program SHALL NOT apply `Tensor.flatten` or `Tensor.unflatten` to a [named tensor](#term.named-tensor) where neither factor extent is a compile-time constant. *(Set 0178)*
> *Diagnostic `CLEF3006` (`diag.CCS8564`):* A `Tensor.flatten` or `Tensor.unflatten` reshape multiplies two symbolic runtime extents, leaving linear `QF_LIA` reasoning.

<a id="rule.named-tensor.no-source-layout"></a>
> **[6.8.4/6]** [`CLEF3007`](diagnostics-catalog.md#CLEF3007) A program SHALL NOT attach physical layout annotations to a [named tensor](#term.named-tensor) source type or declare conflicting `.fidproj` or [BAREWire](09-representation.md#term.barewire) hardware-axis pins. *(Set 0178)*
> *Diagnostic `CLEF3007` (`diag.CCS8565`):* A hardware-axis or innermost-axis layout pin conflicts with another pin or with the target platform's capabilities.

<a id="rule.named-tensor.zero-copy-contract"></a>
> **[6.8.4/7]** [`CLEF3008`](diagnostics-catalog.md#CLEF3008) A program SHALL NOT perform an operation on a [named tensor](#term.named-tensor) that requires a physical memory copy where a zero-copy contract applies. *(Set 0178)*
> *Diagnostic `CLEF3008` (`diag.CCS8566`):* A tensor operation requires a physical memory copy where a zero-copy contract applies.

<a id="rule.named-tensor.stride-agreement"></a>
> **[6.8.4/8]** [`CLEF3009`](diagnostics-catalog.md#CLEF3009) A program SHALL NOT cross a [BAREWire](09-representation.md#term.barewire) boundary between sections that disagree on a [named tensor](#term.named-tensor) buffer's logical axis signature, physical stride permutation, or padding. *(Set 0178)*
> *Diagnostic `CLEF3009` (`diag.CCS8567`):* Two sections disagree on the logical axis signature, physical stride permutation, or padding of a BAREWire axis-carrying buffer descriptor.

<a id="sec.types.geometric-algebra"></a>
## 6.9 Geometric algebra, basis, frame, and grade discipline

Optional `basis`, `frame`, and `algebra` declarations, torsion parity, and `QF_BV` blade-support coeffects.

### 6.9.1 Syntax

<a id="gram.basis-metric"></a><a id="gram.basis-defn"></a><a id="gram.signed-basis"></a><a id="gram.frame-defn"></a><a id="gram.algebra-defn"></a>
```ebnf
basis-metric := '(' '+' ')' | '(' '-' ')' | '(' '0' ')'
basis-defn := 'basis' access? ident ( ',' ident )* ( ':' measure )? basis-metric?
signed-basis := ( '+' | '-' )? long-ident
frame-defn := 'frame' access? ident '=' '(' signed-basis ( ',' signed-basis )* ')'
algebra-defn := 'algebra' access? ident '=' basis-defn+
```

<a id="term.parity"></a>
### 6.9.2 parity

**[6.9.2/1]** The compiler-supplied `Z_2` torsion generator (`parity * parity = 1`) in the torsion sub-sort of [measure](#term.measure), tracking the exact even/odd grade parity of a multivector and erased at run time.

<a id="rule.parity.exact-torsion"></a>
> **[6.9.2/2]** [`CLEF3039`](diagnostics-catalog.md#CLEF3039) A program SHALL NOT violate an exact [parity](#term.parity) equation between multivectors (where `parity * parity` equals `1`), and parity is erased at run time with other [measures](#term.measure). *(Set 0174)*
> *Diagnostic `CLEF3039` (`diag.CLEF9620`):* An exact parity constraint is violated between multivector operands.

<a id="term.blade-support"></a>
### 6.9.3 blade support

**[6.9.3/1]** The compile-time `2^n`-bit `QF_BV` coeffect on the Program Hypergraph giving a sound over-approximation of the basis blades at which a multivector may have a non-zero coefficient.

<a id="rule.blade-support.packed-and-sound"></a>
**[6.9.3/2]** For every multivector, the implementation SHALL compute a sound [blade support](#term.blade-support) coeffect on the Program Hypergraph outside Hindley-Milner generalization and lower the multivector to exactly `|beta|` packed components rather than a dense `2^n` or grade-padded layout. *(Set 0174)*

<a id="rule.blade-support.containment"></a>
> **[6.9.3/3]** [`CLEF3040`](diagnostics-catalog.md#CLEF3040) A program SHALL NOT supply a multivector whose inferred [blade support](#term.blade-support) exceeds the blade support required at an elaboration boundary. *(Set 0174)*
> *Diagnostic `CLEF3040` (`diag.CLEF9621`):* A required blade support is not contained in the inferred blade support at elaboration.

<a id="rule.blade-support.no-negative-grade"></a>
> **[6.9.3/4]** [`CLEF3041`](diagnostics-catalog.md#CLEF3041) A program SHALL NOT leave an uncancelled formal negative grade at the elaboration boundary of a [blade support](#term.blade-support) constraint. *(Set 0174)*
> *Diagnostic `CLEF3041` (`diag.CLEF9622`):* A formal negative grade fails to cancel before elaboration completes.

<a id="rule.blade-support.unresolvable-refused"></a>
> **[6.9.3/5]** [`CLEF3042`](diagnostics-catalog.md#CLEF3042) A program SHALL NOT leave a multivector with an unresolvable [blade support](#term.blade-support) at elaboration; the implementation does not fall back to the full `2^n` support. *(Set 0174)*
> *Diagnostic `CLEF3042` (`diag.CLEF9624`):* The blade support of a multivector cannot be bounded statically and requires an annotation.

<a id="rule.algebra.blade-dimension"></a>
> **[6.9.3/6]** [`CLEF3036`](diagnostics-catalog.md#CLEF3036) A program SHALL NOT add or assign dimensioned multivectors whose shared blades in their [blade support](#term.blade-support) carry incompatible derived [dimensions](#term.dimension). *(Set 0174)*
> *Diagnostic `CLEF3036` (`diag.CCS8544`):* A dimensioned multivector addition or assignment has incompatible effective blade dimensions.

<a id="rule.grade-discipline.separate-queries"></a>
**[6.9.3/7]** The implementation SHALL NOT combine nominal identity (`QF_UF`), [blade support](#term.blade-support) (`QF_BV`), and [parity](#term.parity) or per-blade [dimension](#term.dimension) (`QF_LIA`) constraints into a single solver query. *(Set 0174)*

<a id="term.frame-transform"></a>
### 6.9.4 frame transform

**[6.9.4/1]** A groupoid value `Transform<'From -> 'To>` mapping geometric objects from source [frame](#term.sort.frame) `'From` to target frame `'To` where the frames are not related by a signed axis permutation.

<a id="rule.transform.groupoid-composition"></a>
> **[6.9.4/2]** [`CLEF3032`](diagnostics-catalog.md#CLEF3032) A program SHALL NOT compose two [frame transforms](#term.frame-transform) `Transform<'B -> 'C>` and `Transform<'A -> 'B>` whose intermediate [frames](#term.sort.frame) disagree; composition is non-commutative and an endomorphism `Transform<'F -> 'F>` is never collapsed to `1`. *(Set 0204)*
> *Diagnostic `CLEF3032` (`diag.CCS8540`):* Two distinct nominal coordinate frames or algebras are required to unify.

<a id="rule.transform.reorient-fusion"></a>
**[6.9.4/3]** The implementation MAY fuse a `Frame.reorient` adjacent to `Transform.apply` on a [frame transform](#term.frame-transform) by permuting and negating rows or columns at zero runtime cost. *(Set 0204)*

<a id="term.tensor-symmetry"></a>
### 6.9.5 tensor symmetry

**[6.9.5/1]** A Tier-2 `QF_BV` coeffect `(beta, ~)` over a static-basis rank-2 tensor (`k <= 8`) recording its non-zero element support mask `beta` and structural equivalence relation `~` (`Diagonal`, `Symmetric`, `Antisymmetric`, `UpperTriangular`, or `LowerTriangular`) so the tensor lowers to `|beta / ~|` canonical packed slots.

<a id="rule.tensor-symmetry.scope-and-ceiling"></a>
> **[6.9.5/2]** [`CLEF3046`](diagnostics-catalog.md#CLEF3046) A program SHALL NOT request compiler element-level `QF_BV` [tensor symmetry](#term.tensor-symmetry) packing on a static basis with dimension `k > 8` (`K > 64`), and large or runtime-extent `N x N` matrices remain outside compiler element-level packing. *(Set 0204)*
> *Diagnostic `CLEF3046` (`diag.CCS8554`):* A program requests compiler element-level `QF_BV` tensor packing on a basis whose dimension exceeds `k <= 8` (`K <= 64`) (`StaticBasisCardinalityExceeded`).

<a id="rule.tensor-symmetry.requirement-established"></a>
> **[6.9.5/3]** [`CLEF3043`](diagnostics-catalog.md#CLEF3043) A program SHALL NOT declare a static-basis [tensor symmetry](#term.tensor-symmetry) requirement (`Symmetric`, `Diagonal`, `Antisymmetric`, `UpperTriangular`, or `LowerTriangular`) that is not established by the inferred `(beta, ~)` coeffect at elaboration. *(Set 0204)*
> *Diagnostic `CLEF3043` (`diag.CCS8550`):* A declared static-basis tensor symmetry or sparsity requirement is not established by the inferred `(beta, ~)` coeffect (`SymmetryRequirementNotEstablished`).

<a id="rule.tensor-symmetry.packed-and-fail-closed"></a>
> **[6.9.5/4]** [`CLEF3044`](diagnostics-catalog.md#CLEF3044) A program SHALL NOT rely on a static-basis rank-2 [tensor symmetry](#term.tensor-symmetry) expression whose element-support mask cannot be bounded statically; the compiler lowers every settled tensor to exactly `|beta / ~|` canonical slots and never falls back silently to a dense `k^2` layout. *(Set 0204)*
> *Diagnostic `CLEF3044` (`diag.CCS8551`):* The element-support mask of a static-basis rank-2 tensor cannot be bounded statically (`UnresolvableTensorSupport`).

<a id="rule.tensor-symmetry.immutable-packed"></a>
> **[6.9.5/5]** [`CLEF3045`](diagnostics-catalog.md#CLEF3045) A program SHALL NOT perform a single-cell mutation on a packed [tensor symmetry](#term.tensor-symmetry) value that would break its equivalence invariant (such as `S[i, j] <- v` with `i <> j`). *(Set 0204)*
> *Diagnostic `CLEF3045` (`diag.CCS8553`):* A program attempts a single-cell mutation that would violate a packed tensor symmetry invariant (`AsymmetricPackedMutationDisallowed`).

<a id="rule.tensor-symmetry.per-slot-dimension"></a>
> **[6.9.5/6]** [`CLEF3047`](diagnostics-catalog.md#CLEF3047) A program SHALL NOT add or contract heterogeneous-basis static tensors whose per-slot [dimensions](#term.dimension) disagree, checked in a `QF_LIA` query independent of `QF_BV` [tensor symmetry](#term.tensor-symmetry) settlement. *(Set 0204)*
> *Diagnostic `CLEF3047` (`diag.CCS8555`):* A per-slot dimension mismatch occurs in an operation on heterogeneous-basis static tensors (`IncompatibleBasisTensorDimensions`).

### 6.9.6 Rules

<a id="rule.basis-frame.metric-required"></a>
> **[6.9.6/1]** [`CLEF3037`](diagnostics-catalog.md#CLEF3037) A program SHALL NOT declare a [basis](#term.sort.basis) generator inside an `algebra` without specifying its metric signature `(+)`, `(-)`, or `(0)`. *(Set 0174)*
> *Diagnostic `CLEF3037` (`diag.CCS8545`):* A `basis` generator declared inside an `algebra` omits its metric signature `(+)`, `(-)`, or `(0)`.

<a id="rule.basis-frame.no-duplicates"></a>
> **[6.9.6/2]** [`CLEF3033`](diagnostics-catalog.md#CLEF3033) A program SHALL NOT name the same [basis](#term.sort.basis) generator more than once in a single [frame](#term.sort.frame) or `algebra` declaration. *(Set 0174)*
> *Diagnostic `CLEF3033` (`diag.CCS8541`):* A `frame` or `algebra` declaration names the same `basis` generator more than once.

<a id="rule.basis-frame.sort-mismatch"></a>
> **[6.9.6/3]** [`CLEF3038`](diagnostics-catalog.md#CLEF3038) A program SHALL NOT supply an identifier outside the [basis sort](#term.sort.basis) or [frame sort](#term.sort.frame) where a `basis` or `frame` identity is required. *(Set 0174)*
> *Diagnostic `CLEF3038` (`diag.CCS8546`):* An argument supplied for a `Basis` or `Frame` parameter or `frame` list entry does not have the required sort.

<a id="rule.basis-frame.nominal-identity"></a>
> **[6.9.6/4]** [`CLEF3032`](diagnostics-catalog.md#CLEF3032) A program SHALL NOT unify types carrying distinct nominal [frame](#term.sort.frame) or `algebra` identities. *(Set 0174)*
> *Diagnostic `CLEF3032` (`diag.CCS8540`):* Two distinct nominal coordinate frames or algebras are required to unify.

<a id="rule.frame.reorient-reorientable"></a>
> **[6.9.6/5]** [`CLEF3034`](diagnostics-catalog.md#CLEF3034) A program SHALL NOT apply `Frame.reorient` or `Frame.reflect` between [frames](#term.sort.frame) that do not span the same set of [basis](#term.sort.basis) generators or where either frame is abstract. *(Set 0174)*
> *Diagnostic `CLEF3034` (`diag.CCS8542`):* `Frame.reorient` or `Frame.reflect` is applied between frames that are not reorientable or where either frame is abstract.

<a id="rule.frame.reorient-proper"></a>
> **[6.9.6/6]** [`CLEF3035`](diagnostics-catalog.md#CLEF3035) A program SHALL NOT apply `Frame.reorient` between [frames](#term.sort.frame) whose synthesized signed permutation has determinant `-1` (requiring `Frame.reflect`), and valid reorientations and reflections lower to zero-FLOP component permutations and sign negations. *(Set 0174)*
> *Diagnostic `CLEF3035` (`diag.CCS8543`):* `Frame.reorient` is applied between frames whose synthesized signed permutation has determinant `-1` (requiring `Frame.reflect`).

<a id="ch.types-references"></a>
## 6.10 References (Informative)

- Haynes, H. (2026). [*Dimensional Type System and Deterministic Memory Management*](https://arxiv.org/abs/2603.16437) — Abelian-group dimensional algebra, width inference, and range-driven numeric selection.
- Haynes, H. (2026). [*The Program Hypergraph*](https://arxiv.org/abs/2603.17627) — geometric algebra blade-support coeffects and multi-way constraints.
- Haynes, H. (2026). [*Adaptive Domain Models*](https://arxiv.org/abs/2603.18104) — dimensional domain models and exact posit accumulation.
- Haynes, H. (2026). [*Decidable By Construction*](https://arxiv.org/abs/2603.25414), §2 — principal dimensional inference beneath range and capability analyses.
- Haynes, H. (2026). [*Fixed-Point Scaffolding*](https://arxiv.org/abs/2606.02854) — codata/coeffect transport of settled type representations.
- Haynes, H. (2026). [*Negative and Fractional Types*](https://arxiv.org/abs/2606.04352) — structural reversal vs. numerical rounding fidelity.
- Jonnalagadda, A. A., Thotli, R., & Gustafson, J. L. (2026). [*Closing the Gap Between Float and Posit Hardware Efficiency*](https://arxiv.org/abs/2603.01615) — bounded-regime b-posit and fixed 800-bit universal quire.
- Rein, H., & Tamayo, D. (2017). [*JANUS*](https://arxiv.org/abs/1704.07715) — integer-state reversible integration contrast for numerical rounding.
- IEEE 754-2019, IEEE 1788-2015, and the Standard for Posit Arithmetic (2022).
