# Clause 6: Types — Contract Matrix

> Live compiler contract matrix rendered from `spine/` (387 entries, latest Set 0238) · [Normative Spec](../spec/06-types.md) · [Diagnostics Catalog](../spec/diagnostics-catalog.md)

What a type is, which types there are, and when two are the same.

## 6.1 What "type" means (`sec.types.meanings`)

### Vocabulary

| Anchor | Set | Term | Key | Definition |
|---|---:|---|---|---|
| [[6.1.1/1]](../spec/06-types.md#term.type) | 0023 | **type** | `term.type` | A classification of values that is worked out before a program runs. The word is used for three things, which are the three terms below it. |
| [[6.1.2/1]](../spec/06-types.md#term.type.definition) | 0023 | **type definition** | `term.type.definition` | A declaration that introduces a named type. Some are written in a program; others, such as `int`, are supplied by the language. |
| [[6.1.3/1]](../spec/06-types.md#term.type.definition.abbreviation) | 0028 | **type abbreviation** | `term.type.definition.abbreviation` | A type definition that gives a new name to a type that already exists: `type Pair = int * int`. It makes no new type. |
| [[6.1.4/1]](../spec/06-types.md#term.type.definition.record) | 0028 | **record definition** | `term.type.definition.record` | A type definition whose values are made of named fields: `type P = { X: int; Y: int }`. A record type is a named type made of one. |
| [[6.1.5/1]](../spec/06-types.md#term.type.definition.union) | 0028 | **union definition** | `term.type.definition.union` | A type definition whose values are each one of a listed set of cases: `type C = Red \| Green`. A union type is a named type made of one. |
| [[6.1.6/1]](../spec/06-types.md#term.type.definition.union.case) | 0053 | **case** | `term.type.definition.union.case` | A name with zero or more fields, written in a union definition: `Circle of radius: float`, `Point`. A field of a case can be written with no name, as in `Request of int * string`. Each value of the union type is of exactly one case, and has one element for each field of that case. |
| [[6.1.7/1]](../spec/06-types.md#term.type.definition.enumeration) | 0028 | **enumeration** | `term.type.definition.enumeration` | A type definition that names constants: `type A = \| Read = 1 \| Write = 2`. A value of its type is an integer or a character, and need not be one the definition names. |
| [[6.1.8/1]](../spec/06-types.md#term.type.definition.enumeration.constant) | 0057 | **enumeration constant** | `term.type.definition.enumeration.constant` | A name with an integer or a character, written in an enumeration: `Read = 1`, or `Read` alone where a header function gives its integer (set 77). It names the value of the enumeration type that has that integer. |
| [[6.1.9/1]](../spec/06-types.md#term.type.definition.enumeration.header-function) | 0077 | **header function** | `term.type.definition.enumeration.header-function` | A function written at the head of an enumeration, before its constants: `fun i -> e`. It gives the integer of each enumeration constant that is written with no value, from the position of that constant. It is part of the definition and is not a value of the program. |
| [[6.1.10/1]](../spec/06-types.md#term.type.syntactic) | 0023 | **syntactic type** | `term.type.syntactic` | Text in a program that names a type, such as `option<int>`. |
| [[6.1.11/1]](../spec/06-types.md#term.type.static) | 0023 | **static type** | `term.type.static` | A type as checking and inference work with it. It comes from a syntactic type, or from what a construct requires of its parts. |
| [[6.1.12/1]](../spec/06-types.md#term.type.static.numeric) | 0024 | **numeric type** | `term.type.static.numeric` | A static type that is a numeric kind together with a measure: `int`, `float<m>`. |
| [[6.1.13/1]](../spec/06-types.md#term.type.static.boolean) | 0025 | **Boolean type** | `term.type.static.boolean` | The static type with exactly two values, written `true` and `false`. It is written `bool`. |
| [[6.1.14/1]](../spec/06-types.md#term.type.static.character) | 0025 | **character type** | `term.type.static.character` | The static type whose values are the Unicode scalar values: the code points U+0000 to U+10FFFF without the surrogates. It is written `char`. |
| [[6.1.15/1]](../spec/06-types.md#term.type.static.string) | 0025 | **string type** | `term.type.static.string` | The static type whose values are sequences of Unicode scalar values, held as UTF-8. The empty sequence is a value. It is written `string`. |
| [[6.1.16/1]](../spec/06-types.md#term.type.static.unit) | 0025 | **unit type** | `term.type.static.unit` | The static type with exactly one value, written `()`. It is written `unit`. |
| [[6.1.17/1]](../spec/06-types.md#term.type.static.function) | 0026 | **function type** | `term.type.static.function` | The static type of a function. It is made of two types: the domain, which the function takes, and the range, which it gives back. It is written `A -> B`. |
| [[6.1.18/1]](../spec/06-types.md#term.type.static.tuple) | 0026 | **tuple type** | `term.type.static.tuple` | A static type made of two or more types in order, its elements. It is written `A * B`. |
| [[6.1.19/1]](../spec/06-types.md#term.type.static.named) | 0026 | **named type** | `term.type.static.named` | A static type made of a type definition and one argument for each parameter of that definition: `option<int>`. Where the definition has no parameter, it is the name alone. |
| [[6.1.20/1]](../spec/06-types.md#term.type.static.variable) | 0026 | **type variable** | `term.type.static.variable` | A static type that stands for a type not yet fixed. It is written `'a`; `_` is one with no name. |
| [[6.1.21/1]](../spec/06-types.md#term.type.static.anonymous-record) | 0052 | **anonymous record type** | `term.type.static.anonymous-record` | A static type made of one or more fields, with no type definition: `{\| X: int; Y: int \|}`. |
| [[6.1.22/1]](../spec/06-types.md#term.representation) | 0047 | **representation** | `term.representation` | The way a value is held when a program runs. The implementation chooses it at compile time, and it is not part of the static type of the value. A representation of a number holds some numbers of its numeric kind and not others. |
| [[6.1.23/1]](../spec/06-types.md#term.representation.integer) | 0170 | **integer representation** | `term.representation.integer` | A representation for the integer kind, consisting of a signedness and a bit width selected at compile time from the value's range enclosure and the compilation target. |
| [[6.1.24/1]](../spec/06-types.md#term.representation.real) | 0171 | **real representation** | `term.representation.real` | A representation for the real kind offered by the compilation target, such as an IEEE-754 floating-point format, a posit format, or a fixed-point format. |
| [[6.1.25/1]](../spec/06-types.md#term.unification) | 0115 | **unification** | `term.unification` | Finding, for the type variables and measure variables in two static types, types and measures that make the two the same type. |

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[6.1.10/2]](../spec/06-types.md#rule.type.syntactic-is-converted) | 0023 | `rule.type.syntactic-is-converted` | implementation | **SHALL** | — | The implementation SHALL convert each syntactic type to a static type. |
| [[6.1.11/2]](../spec/06-types.md#rule.type.expression-has-one) | 0023 | `rule.type.expression-has-one` | implementation | **SHALL** | — | The implementation SHALL give every expression exactly one static type. |
| [[6.1.2/2]](../spec/06-types.md#rule.type.representation-fixed) | 0023 | `rule.type.representation-fixed` | implementation | **SHALL** | — | The implementation SHALL fix the representation of every type definition at compile time. |
| [[6.1.1/2]](../spec/06-types.md#rule.type.not-inspected-at-run-time) | 0023 | `rule.type.not-inspected-at-run-time` | implementation | **SHALL NOT** | — | The implementation SHALL NOT keep a type in the artifact for a program to inspect at run time. |
| [[6.1.25/2]](../spec/06-types.md#rule.unification.makes-same) | 0115 | `rule.unification.makes-same` | implementation | **SHALL** | — | Where a rule requires two static types to be the same type, and a type variable or a measure variable is in either, the implementation SHALL give each such variable a type or a measure that makes the two the same type, by unification, and fix nothing that this does not require. |
| [[6.1.25/3]](../spec/06-types.md#rule.unification.one-for-every-place) | 0115 | `rule.unification.one-for-every-place` | implementation | **SHALL** | — | The implementation SHALL give a type variable or a measure variable that unification fixes the same type or measure at every place where the variable occurs. |
| [[6.1.25/4]](../spec/06-types.md#rule.unification.any-order) | 0115 | `rule.unification.any-order` | implementation | **SHALL NOT** | — | The implementation SHALL NOT let the static type that unification gives a name or an expression depend on the order in which the parts of a definition are written. |
| [[6.1.25/5]](../spec/06-types.md#rule.unification.left-over) | 0117 | `rule.unification.left-over` | implementation | **SHALL** | — | Where unification fixes a type variable or a measure variable nowhere, generalization makes it a generic parameter of no definition, and no other rule gives it a type, the implementation SHALL make the type variable the unit type and the measure variable the measure `1`. |
| [[6.1.25/6]](../spec/06-types.md#rule.unification.dimension) | 0132 | `rule.unification.dimension` | implementation | **SHALL** | — | Where a rule requires two dimensions to be the same dimension, and a dimension variable is in either, the implementation SHALL give each such variable a dimension that makes the two the same dimension, by unification, give it the same dimension at every place where it occurs, and fix nothing that this does not require. |
| [[6.1.25/7]](../spec/06-types.md#rule.unification.left-over-dimension) | 0132 | `rule.unification.left-over-dimension` | implementation | **SHALL** | — | Where unification fixes a dimension variable nowhere, generalization makes it a generic parameter of no definition, and no other rule gives it a dimension, the implementation SHALL make it the dimension `1`. |
| [[6.1.25/8]](../spec/06-types.md#rule.unification.no-infinite-type) | 0165 | `rule.unification.no-infinite-type` | program | **SHALL NOT** | [`CLEF3048`](../spec/diagnostics-catalog.md#CLEF3048) | A program SHALL NOT require unification to give a type variable a static type that properly contains that same type variable. |

### Diagnostics Index

| Code | Set | Key | Raised By | Meaning |
|---|---:|---|---|---|
| **[`CLEF3048`](../spec/diagnostics-catalog.md#CLEF3048)** | 0165 | `diag.CCS8005` | `rule.unification.no-infinite-type` | Unification requires a type variable to equal a type that contains that same type variable (an infinite type). |

## 6.2 Numeric types (`sec.types.numeric`)

### Grammar
```ebnf
scale := int | int '/' int | int '^' integer-exponent
measure-scale-expr := measure | scale '*' measure | measure '/' int
measure-defn := 'measure' ident ( ':' measure )? ( '=' measure-scale-expr )?
dimension-defn := 'dimension' ident ( '=' measure )?
```

### Vocabulary

| Anchor | Set | Term | Key | Definition |
|---|---:|---|---|---|
| [[6.2.2/1]](../spec/06-types.md#term.numeric-kind) | 0024 | **numeric kind** | `term.numeric-kind` | Which sort of number a type is for. There are two. |
| [[6.2.3/1]](../spec/06-types.md#term.numeric-kind.integer) | 0024 | **integer kind** | `term.numeric-kind.integer` | The numeric kind of whole numbers. It is written `int`. |
| [[6.2.4/1]](../spec/06-types.md#term.numeric-kind.real) | 0024 | **real kind** | `term.numeric-kind.real` | The numeric kind of numbers that can have a fraction. It is written `float`. |
| [[6.2.5/1]](../spec/06-types.md#term.range-enclosure) | 0170 | **range enclosure** | `term.range-enclosure` | The compile-time interval `[a, b]` computed by the implementation that encloses every value an expression of a numeric kind can take at run time. |
| [[6.2.6/1]](../spec/06-types.md#term.measure) | 0024 | **measure** | `term.measure` | The unit a number is counted in, such as `m` or `m/s`. It is written in angle brackets after the numeric kind: `float<m>`. The measure `1` means no unit. |
| [[6.2.7/1]](../spec/06-types.md#term.measure.variable) | 0114 | **measure variable** | `term.measure.variable` | A measure not yet fixed. It is written `'u`; `_` is one with no name. |
| [[6.2.8/1]](../spec/06-types.md#term.measure.definition) | 0127 | **measure definition** | `term.measure.definition` | A definition that gives a name to a measure: `measure m`. |
| [[6.2.9/1]](../spec/06-types.md#term.measure.definition.base) | 0127 | **base measure** | `term.measure.definition.base` | A measure made by a measure definition that says nothing more than its name: `measure m`. |
| [[6.2.10/1]](../spec/06-types.md#term.measure.definition.abbreviation) | 0127 | **measure abbreviation** | `term.measure.definition.abbreviation` | A measure definition that gives a name to a measure written out: `measure N = kg * m / s^2`. |
| [[6.2.11/1]](../spec/06-types.md#term.measure.definition.scaled) | 0129 | **scaled measure** | `term.measure.definition.scaled` | A measure made by a measure definition that gives a number of another measure: `measure km = 1000 * m`. |
| [[6.2.12/1]](../spec/06-types.md#term.measure.definition.scaled.scale) | 0131 | **scale** | `term.measure.definition.scaled.scale` | The number written in the definition of a scaled measure: the 1000 in `measure km = 1000 * m`. |
| [[6.2.13/1]](../spec/06-types.md#term.measure.ratio) | 0129 | **ratio** | `term.measure.ratio` | The exact number of one measure in one of another: the ratio from `km` to `m` is 1000. |
| [[6.2.14/1]](../spec/06-types.md#term.measure.conversion) | 0129 | **measure conversion** | `term.measure.conversion` | The expression `Measure.convert<V> x`, which gives the number `x` in the measure `V`. |
| [[6.2.15/1]](../spec/06-types.md#term.rounding-discipline) | 0171 | **rounding discipline** | `term.rounding-discipline` | The rounding rule carried at compile time for operations and boundary conversions of the real kind, such as round-to-nearest-even, toward zero, toward positive infinity, or toward negative infinity. |
| [[6.2.16/1]](../spec/06-types.md#term.exact-accumulator) | 0226 | **exact accumulator** | `term.exact-accumulator` | An internal compile-time-authorized accumulation carrier (a posit quire or a fixed-point superaccumulator) over a real representation that defers rounding until a single finalization step while proving finite capacity coverage over every product, partial sum, and merge. |
| [[6.2.17/1]](../spec/06-types.md#term.dimension) | 0128 | **dimension** | `term.dimension` | What a measure is a unit of, such as length or time. Every measure has one dimension, and many measures can have the same one. |
| [[6.2.18/1]](../spec/06-types.md#term.dimension.definition) | 0128 | **dimension definition** | `term.dimension.definition` | A definition that gives a name to a dimension: `dimension Length` makes a new one, and `dimension Force = Mass * Length / Time^2` names one written out. |
| [[6.2.19/1]](../spec/06-types.md#term.dimension.variable) | 0132 | **dimension variable** | `term.dimension.variable` | A dimension not yet fixed. It is written `'D`; `_` is one with no name. |

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[6.2.20/1]](../spec/06-types.md#rule.numeric.same-type) | 0024 | `rule.numeric.same-type` | implementation | **SHALL** | — | The implementation SHALL treat two numeric types as the same type where, and only where, their numeric kinds are the same and their measures are the same. |
| [[6.2.20/2]](../spec/06-types.md#rule.numeric.width-not-in-type) | 0024 | `rule.numeric.width-not-in-type` | implementation | **SHALL NOT** | — | The implementation SHALL NOT make the width or the representation chosen for a value part of its numeric type. |
| [[6.2.20/3]](../spec/06-types.md#rule.numeric.no-width-named-type) | 0024 | `rule.numeric.no-width-named-type` | implementation | **SHALL NOT** | — | The implementation SHALL NOT supply a type definition whose name states a width or a representation, such as `int32`, `byte` or `float32`. |
| [[6.2.6/2]](../spec/06-types.md#rule.numeric.unwritten-measure-is-one) | 0024 | `rule.numeric.unwritten-measure-is-one` | implementation | **SHALL** | — | The implementation SHALL read a numeric type written without a measure as having the measure `1`. *(exception to `rule.type.named.argument-count`)* |
| [[6.2.2/2]](../spec/06-types.md#rule.numeric.literal-kind) | 0024 | `rule.numeric.literal-kind` | implementation | **SHALL** | — | The implementation SHALL give an integer literal a numeric type of the integer kind, and a float literal one of the real kind. |
| [[6.2.2/3]](../spec/06-types.md#rule.numeric.kind-mismatch) | 0024 | `rule.numeric.kind-mismatch` | program | **SHALL NOT** | [`CLEF3049`](../spec/diagnostics-catalog.md#CLEF3049) | A program SHALL NOT supply a value of one numeric kind where the other is required. |
| [[6.2.6/3]](../spec/06-types.md#rule.numeric.measure-mismatch) | 0024 | `rule.numeric.measure-mismatch` | program | **SHALL NOT** | [`CLEF3050`](../spec/diagnostics-catalog.md#CLEF3050) | A program SHALL NOT supply a value of one measure where a different measure is required. |
| [[6.2.20/4]](../spec/06-types.md#rule.literal.float-rounded) | 0047 | `rule.literal.float-rounded` | implementation | **SHALL** | — | The implementation SHALL give a float literal the value that its decimal has, rounded to a value that the representation chosen for it holds. |
| [[6.2.6/4]](../spec/06-types.md#rule.measure.same) | 0125 | `rule.measure.same` | implementation | **SHALL** | — | The implementation SHALL take two measures to be the same measure where each name of a measure and each measure variable has the same exponent in both, the exponent of a name in a measure being the sum of the exponents it is multiplied in with less those it is divided out with, where a name alone has the exponent `1` and `M^q` gives each name in `M` its exponent there multiplied by `q`. |
| [[6.2.6/5]](../spec/06-types.md#rule.measure.fraction-exponent) | 0125 | `rule.measure.fraction-exponent` | program | **MAY** | — | The exponent in a measure that a program writes MAY be a whole number or a fraction of two whole numbers, and so may an exponent in the measure that unification gives a measure variable. |
| [[6.2.6/6]](../spec/06-types.md#rule.measure.exponent-denominator) | 0125 | `rule.measure.exponent-denominator` | program | **SHALL NOT** | [`CLEF3051`](../spec/diagnostics-catalog.md#CLEF3051) | A program SHALL NOT write, as the exponent in a measure, a fraction whose lower number is zero. |
| [[6.2.9/2]](../spec/06-types.md#rule.measure-definition.base-is-new) | 0127 | `rule.measure-definition.base-is-new` | implementation | **SHALL** | — | The implementation SHALL take each base measure to be a measure different from every other base measure. |
| [[6.2.10/2]](../spec/06-types.md#rule.measure-definition.abbreviation-is-same) | 0127 | `rule.measure-definition.abbreviation-is-same` | implementation | **SHALL** | — | The implementation SHALL take the name that a measure abbreviation `measure n = M` defines to be the same measure as `M`. |
| [[6.2.10/3]](../spec/06-types.md#rule.measure-definition.not-cyclic) | 0127 | `rule.measure-definition.not-cyclic` | program | **SHALL NOT** | [`CLEF3052`](../spec/diagnostics-catalog.md#CLEF3052) | A program SHALL NOT write a measure abbreviation whose measure has in it the name being defined, or a name whose own abbreviation leads back to it. |
| [[6.2.6/7]](../spec/06-types.md#rule.measure.name-defined) | 0127 | `rule.measure.name-defined` | program | **SHALL NOT** | [`CLEF3053`](../spec/diagnostics-catalog.md#CLEF3053) | A program SHALL NOT write, in a measure, a name that no measure definition in scope defines. |
| [[6.2.18/2]](../spec/06-types.md#rule.dimension-definition.base-is-new) | 0128 | `rule.dimension-definition.base-is-new` | implementation | **SHALL** | — | The implementation SHALL take the dimension that a dimension definition of the form `dimension D` makes to be different from every other dimension so made. |
| [[6.2.18/3]](../spec/06-types.md#rule.dimension-definition.abbreviation-is-same) | 0128 | `rule.dimension-definition.abbreviation-is-same` | implementation | **SHALL** | — | The implementation SHALL take the name that a dimension definition of the form `dimension D = E` defines to be the same dimension as `E`. |
| [[6.2.17/2]](../spec/06-types.md#rule.dimension.same) | 0128 | `rule.dimension.same` | implementation | **SHALL** | — | The implementation SHALL take two dimensions to be the same dimension where each name of a dimension has the same exponent in both, an exponent being counted as it is in a measure. |
| [[6.2.17/3]](../spec/06-types.md#rule.dimension.name-defined) | 0128 | `rule.dimension.name-defined` | program | **SHALL NOT** | [`CLEF3055`](../spec/diagnostics-catalog.md#CLEF3055) | A program SHALL NOT write, in a dimension, a name that no dimension definition in scope defines. |
| [[6.2.6/8]](../spec/06-types.md#rule.measure.dimension) | 0128 | `rule.measure.dimension` | implementation | **SHALL** | — | The implementation SHALL give every measure a dimension: a base measure defined as `measure u : D` has `D`; a base measure defined with no dimension has one of its own, different from every other; the measure `1` has the dimension `1`; and any other measure has the dimension written as that measure is, with the dimension of each name in place of the name. |
| [[6.2.10/4]](../spec/06-types.md#rule.measure-definition.dimension-agrees) | 0128 | `rule.measure-definition.dimension-agrees` | program | **SHALL NOT** | [`CLEF3054`](../spec/diagnostics-catalog.md#CLEF3054) | A program SHALL NOT write a measure abbreviation `measure n : D = M` in which the dimension of `M` is not `D`. |
| [[6.2.20/5]](../spec/06-types.md#rule.constraint.dimension.met) | 0128 | `rule.constraint.dimension.met` | program | **SHALL NOT** | [`CLEF3056`](../spec/diagnostics-catalog.md#CLEF3056) | A program SHALL NOT supply, for a generic parameter that has a dimension bound, a measure whose dimension is not the one the bound names. |
| [[6.2.11/2]](../spec/06-types.md#rule.measure-definition.scaled-is-new) | 0129 | `rule.measure-definition.scaled-is-new` | implementation | **SHALL** | — | The implementation SHALL take each scaled measure `measure u = k * e` to be a measure different from every base measure and every other scaled measure, and give it the dimension of `e`. |
| [[6.2.11/3]](../spec/06-types.md#rule.measure-definition.scaled-dimension-agrees) | 0129 | `rule.measure-definition.scaled-dimension-agrees` | program | **SHALL NOT** | [`CLEF3054`](../spec/diagnostics-catalog.md#CLEF3054) | A program SHALL NOT define a scaled measure `measure u : D = k * e` in which the dimension of `e` is not `D`. |
| [[6.2.13/2]](../spec/06-types.md#rule.measure.ratio) | 0129 | `rule.measure.ratio` | implementation | **SHALL** | — | The implementation SHALL take the ratio from a measure `U` to a measure `V` to be the number `r` for which `U` and `r` times `V` can be brought to the same number times the same measure by replacing the name of a scaled measure `measure u = k * e` by `k` times `e`, as many times as is needed, a number under an exponent being raised to it; where there is no such number, `U` has no ratio to `V`. |
| [[6.2.20/6]](../spec/06-types.md#rule.measure-variable.dimension) | 0130 | `rule.measure-variable.dimension` | implementation | **SHALL** | — | The implementation SHALL take the dimension of a generic parameter that has a dimension bound to be the dimension the bound names. |
| [[6.2.10/5]](../spec/06-types.md#rule.measure-definition.abbreviation-first) | 0131 | `rule.measure-definition.abbreviation-first` | implementation | **SHALL** | — | Where what follows `=` in a measure definition has the form of a measure, the implementation SHALL take the definition to be a measure abbreviation. |
| [[6.2.12/2]](../spec/06-types.md#rule.measure-definition.scale-value) | 0131 | `rule.measure-definition.scale-value` | implementation | **SHALL** | — | The implementation SHALL take the scale of a scaled measure to be, exactly: for `a * e`, the whole number `a`; for `a / b * e`, `a` divided by `b`; for `a ^ n * e`, `a` to the power `n`; and for `e / b`, one divided by `b`. |
| [[6.2.12/3]](../spec/06-types.md#rule.measure-definition.scale-not-zero) | 0131 | `rule.measure-definition.scale-not-zero` | program | **SHALL NOT** | [`CLEF3060`](../spec/diagnostics-catalog.md#CLEF3060) | A program SHALL NOT define a scaled measure whose scale is zero, or is written with a division by zero or with zero to a negative exponent. |
| [[6.2.11/4]](../spec/06-types.md#rule.measure-definition.circle-agrees) | 0131 | `rule.measure-definition.circle-agrees` | program | **SHALL NOT** | [`CLEF3059`](../spec/diagnostics-catalog.md#CLEF3059) | A program SHALL NOT define a scaled measure `u` from a measure that leads back to `u`, through `u` itself or through a name whose own measure definition leads back to `u`, unless replacing each such name by what it is defined as, until `u` is the only one left, gives the number one times the measure `u`. |
| [[6.2.11/5]](../spec/06-types.md#rule.measure-definition.circle-writes-dimension) | 0131 | `rule.measure-definition.circle-writes-dimension` | program | **SHALL NOT** | [`CLEF3061`](../spec/diagnostics-catalog.md#CLEF3061) | A program SHALL NOT define a scaled measure from a measure that leads back to it without writing the dimension of the scaled measure, as `measure u : D = k * e`. |
| [[6.2.19/2]](../spec/06-types.md#rule.dimension.same-variable) | 0132 | `rule.dimension.same-variable` | implementation | **SHALL** | — | In taking two dimensions to be the same dimension, the implementation SHALL count each dimension variable by its exponent, as it counts each name of a dimension. |
| [[6.2.6/9]](../spec/06-types.md#rule.measure.presentation.canonical-order) | 0148 | `rule.measure.presentation.canonical-order` | implementation | **SHALL** | — | Where the implementation writes out a measure in a diagnostic or inferred type, it SHALL write factors with positive exponents before `/` and factors with negative exponents after `/` (with positive exponents written after `/`, an exponent of `1` omitted, and `1` written before `/` where no factor has a positive exponent), ordering measure variables alphabetically before measure names ordered alphabetically on each side. |
| [[6.2.6/10]](../spec/06-types.md#rule.measure.presentation.one-omitted) | 0148 | `rule.measure.presentation.one-omitted` | implementation | **SHALL** | — | Where a measure is the same measure as `1` (including after expanding measure abbreviations), the implementation SHALL omit the measure when writing out the numeric type in a diagnostic or inferred type. |
| [[6.2.10/6]](../spec/06-types.md#rule.measure.presentation.abbreviations-kept) | 0148 | `rule.measure.presentation.abbreviations-kept` | implementation | **SHALL NOT** | — | Where a measure is not the same measure as `1`, the implementation SHALL NOT expand measure abbreviations when writing out that measure in a diagnostic or inferred type. |
| [[6.2.6/11]](../spec/06-types.md#rule.measure.presentation.fractional-exponent) | 0148 | `rule.measure.presentation.fractional-exponent` | implementation | **SHALL** | — | Where a factor of a measure written out by the implementation has a non-whole fractional exponent, the implementation SHALL write that exponent in lowest terms with a positive denominator in parentheses, as `m^(1/2)`. |
| [[6.2.18/4]](../spec/06-types.md#rule.dimension-definition.not-cyclic) | 0165 | `rule.dimension-definition.not-cyclic` | program | **SHALL NOT** | [`CLEF3063`](../spec/diagnostics-catalog.md#CLEF3063) | A program SHALL NOT write a dimension definition `dimension D = E` whose dimension `E` contains `D` or a name whose own dimension definition leads back to `D`. |
| [[6.2.20/7]](../spec/06-types.md#rule.width-inference.from-range) | 0170 | `rule.width-inference.from-range` | implementation | **SHALL** | — | For each reachable value of the integer kind with a bounded range enclosure `[a, b]`, the implementation SHALL select an integer representation whose representable interval covers `[a, b]`, unsigned when `a >= 0` with bit width at least `ceil(log2(b + 1))` and signed when `a < 0` with bit width at least `1 + ceil(log2(max(\|a\|, b + 1)))`. |
| [[6.2.20/8]](../spec/06-types.md#rule.width-inference.no-silent-overflow) | 0170 | `rule.width-inference.no-silent-overflow` | implementation | **SHALL NOT** | — | The implementation SHALL NOT select an integer representation that silently wraps, truncates, or saturates any value or intermediate result within the analyzed range enclosure. |
| [[6.2.20/9]](../spec/06-types.md#rule.width-inference.boundary-coverage) | 0170 | `rule.width-inference.boundary-coverage` | program | **SHALL NOT** | [`CLEF3064`](../spec/diagnostics-catalog.md#CLEF3064) | A program SHALL NOT pass an expression of the integer kind across a fixed representation boundary whose representable interval does not contain its range enclosure. |
| [[6.2.20/10]](../spec/06-types.md#rule.width-inference.unbounded-refused) | 0170 | `rule.width-inference.unbounded-refused` | program | **SHALL NOT** | [`CLEF3065`](../spec/diagnostics-catalog.md#CLEF3065) | A program SHALL NOT leave a reachable value of the integer kind with an unbounded range enclosure at compile-time representation commitment. |
| [[6.2.20/11]](../spec/06-types.md#rule.real-selection.minimum-error) | 0171 | `rule.real-selection.minimum-error` | implementation | **SHALL** | — | For each reachable value of the real kind with a bounded range enclosure `[a, b]`, the implementation SHALL select from the covering real representations offered by the compilation target the representation that minimizes worst-case ULP-floored relative error over `[a, b]`. |
| [[6.2.20/12]](../spec/06-types.md#rule.real-selection.coverage-required) | 0171 | `rule.real-selection.coverage-required` | program | **SHALL NOT** | [`CLEF3064`](../spec/diagnostics-catalog.md#CLEF3064) | A program SHALL NOT commit a value of the real kind whose range enclosure is covered by no real representation permitted by the compilation target or fixed boundary. |
| [[6.2.20/13]](../spec/06-types.md#rule.real-selection.unobservable-refused) | 0171 | `rule.real-selection.unobservable-refused` | program | **SHALL NOT** | [`CLEF3067`](../spec/diagnostics-catalog.md#CLEF3067) | A program SHALL NOT leave a reachable value of the real kind (bare or carrying a measure) with an unobservable or unbounded range enclosure at compile-time representation commitment. |
| [[6.2.20/14]](../spec/06-types.md#rule.real-selection.suboptimal-boundary-witness) | 0171 | `rule.real-selection.suboptimal-boundary-witness` | implementation | **SHALL** | [`CLEF3066`](../spec/diagnostics-catalog.md#CLEF3066) | Where a fixed boundary declaration covers the analyzed range enclosure of a value of the real kind but achieves strictly worse worst-case ULP-floored relative error than another permitted real representation, the implementation SHALL accept the boundary and emit the `CCS8014` informational witness. |
| [[6.2.15/2]](../spec/06-types.md#rule.rounding.unavailable-refused) | 0171 | `rule.rounding.unavailable-refused` | program | **SHALL NOT** | [`CLEF3068`](../spec/diagnostics-catalog.md#CLEF3068) | A program SHALL NOT require a rounding discipline that the compilation target classifies as unavailable. |
| [[6.2.14/2]](../spec/06-types.md#rule.rounding.power-of-two-convert-exact) | 0171 | `rule.rounding.power-of-two-convert-exact` | implementation | **SHALL** | — | Where a measure conversion on the real kind multiplies by an exact power of two `2^k` and the scaled value remains within the representable range, the implementation SHALL perform the conversion with zero rounding error. |
| [[6.2.11/6]](../spec/06-types.md#rule.measure-definition.circle-inherits-dimension) | 0194 | `rule.measure-definition.circle-inherits-dimension` | program | **MAY** | — | A program MAY omit the explicit dimension on a scaled measure in a consistent scale cycle where at least one other scaled measure in that cycle writes a dimension explicitly, in which case every measure in the cycle takes that declared dimension. *(exception to `rule.measure-definition.circle-writes-dimension`)* |
| [[6.2.20/15]](../spec/06-types.md#rule.real-selection.posit-taper) | 0226 | `rule.real-selection.posit-taper` | implementation | **SHALL** | — | Where a posit real representation is evaluated for selection, the implementation SHALL model its continuous precision taper peaking around magnitude `1.0` and degrading symmetrically toward large and small regime extremes at the actual range enclosure endpoints, attributing near-zero accumulation exactness strictly to an exact accumulator. |
| [[6.2.16/2]](../spec/06-types.md#rule.exact-accumulation.adequacy-and-single-rounding) | 0226 | `rule.exact-accumulation.adequacy-and-single-rounding` | implementation | **SHALL** | — | For every authorized exact accumulator construction, the implementation SHALL perform zero intermediate rounding, apply the output real representation's complete rounding discipline exactly once at finalization while preserving measure dimensions, and verify finite capacity covering every reachable product, partial sum, and merge (`16n` bits for a full-gamut posit of width `n`, `800` bits for a bounded b-posit with `n > 12`, or exact product scale plus `ceil(log2 N)` term headroom for a fixed-point superaccumulator). |
| [[6.2.16/3]](../spec/06-types.md#rule.exact-accumulation.no-silent-fallback) | 0226 | `rule.exact-accumulation.no-silent-fallback` | program | **SHALL NOT** | [`CLEF3068`](../spec/diagnostics-catalog.md#CLEF3068) | A program SHALL NOT commit an exact accumulator construction whose required target capability is absent or whose finite capacity coverage over reachable products, partial sums, and merges cannot be established. |
| [[6.2.16/4]](../spec/06-types.md#rule.exact-accumulation.no-unproved-reassociation) | 0226 | `rule.exact-accumulation.no-unproved-reassociation` | implementation | **SHALL NOT** | — | The implementation SHALL NOT reassociate, fuse, or eliminate intermediate rounding of an arithmetic reduction solely from syntactic pattern recognition without establishing the required exact accumulator or contract premises. |

### Diagnostics Index

| Code | Set | Key | Raised By | Meaning |
|---|---:|---|---|---|
| **[`CLEF3049`](../spec/diagnostics-catalog.md#CLEF3049)** | 0024 | `diag.CCS8003` | `rule.numeric.kind-mismatch`, `rule.boolean.number-is-not-boolean`, `rule.match.arms-same-type`, `rule.pattern-guard.is-boolean`, `rule.conditional.condition-is-boolean`, `rule.application.function-type`, `rule.prove.boolean-or-unit`, `rule.assignment.same-type`, `rule.range.bounds-one-integer-type`, `rule.pattern.constant.type`, `rule.pattern.tuple.type`, `rule.pattern.annotated.type`, `rule.record-expression.field-type`, `rule.anonymous-copy-and-update.source-type`, `rule.union-case-expression.argument-type`, `rule.pattern.union-case.type`, `rule.field-assignment.same-type`, `rule.record-copy.record-only`, `rule.enumeration.from-integer-type`, `rule.array-expression.element-type`, `rule.pattern.cons.enumerable-only`, `rule.index.operand-types`, `rule.element-assignment.same-type`, `rule.slice.operand-types`, `rule.annotated-expression.same-type`, `rule.type-variable.named.not-fixed`, `rule.inline.operation-applies`, `rule.range.step-type` | Two types that are required to be the same are not. |
| **[`CLEF3050`](../spec/diagnostics-catalog.md#CLEF3050)** | 0024 | `diag.CCS8040` | `rule.numeric.measure-mismatch`, `rule.measure-conversion.same-dimension`, `rule.dimension-variable.named.not-fixed` | Two measures that are required to be the same are not. |
| **[`CLEF3051`](../spec/diagnostics-catalog.md#CLEF3051)** | 0125 | `diag.measure.exponent-zero-denominator` | `rule.measure.exponent-denominator` | An exponent of a measure is written as a fraction whose lower number is zero. |
| **[`CLEF3053`](../spec/diagnostics-catalog.md#CLEF3053)** | 0127 | `diag.measure.not-in-scope` | `rule.measure.name-defined` | A measure has in it a name that no measure definition in scope defines. |
| **[`CLEF3052`](../spec/diagnostics-catalog.md#CLEF3052)** | 0127 | `diag.measure.cyclic-abbreviation` | `rule.measure-definition.not-cyclic` | A measure abbreviation leads back to itself. |
| **[`CLEF3054`](../spec/diagnostics-catalog.md#CLEF3054)** | 0128 | `diag.CCS8051` | `rule.measure-definition.dimension-agrees`, `rule.measure-definition.scaled-dimension-agrees` | A measure definition writes a dimension that the measure it is defined as does not have. |
| **[`CLEF3059`](../spec/diagnostics-catalog.md#CLEF3059)** | 0131 | `diag.CCS8052` | `rule.measure-definition.circle-agrees` | Scaled measures are defined in a circle, and their scales do not agree. |
| **[`CLEF3057`](../spec/diagnostics-catalog.md#CLEF3057)** | 0129 | `diag.CCS8053` | `rule.measure-conversion.ratio-exists` | A measure conversion is between two measures of one dimension that no ratio is defined between. |
| **[`CLEF3058`](../spec/diagnostics-catalog.md#CLEF3058)** | 0129 | `diag.CCS8054` | `rule.measure-conversion.integer-whole` | A measure conversion of an integer has a ratio that is not a whole number. |
| **[`CLEF3060`](../spec/diagnostics-catalog.md#CLEF3060)** | 0131 | `diag.CCS8055` | `rule.measure-definition.scale-not-zero` | The scale of a scaled measure is zero, or divides by zero. |
| **[`CLEF3064`](../spec/diagnostics-catalog.md#CLEF3064)** | 0170 | `diag.CCS8012` | `rule.width-inference.boundary-coverage`, `rule.real-selection.coverage-required`, `rule.transfer-fidelity.lossy-requires-contract` | A fixed representation boundary or available target representations cannot cover the analyzed range enclosure of a numeric expression. |
| **[`CLEF3065`](../spec/diagnostics-catalog.md#CLEF3065)** | 0170 | `diag.integer.range-unbounded` | `rule.width-inference.unbounded-refused` | A reachable integer value has no bounded range enclosure when its concrete representation is committed. |
| **[`CLEF3066`](../spec/diagnostics-catalog.md#CLEF3066)** | 0171 | `diag.CCS8014` | `rule.real-selection.suboptimal-boundary-witness` | Informational witness reporting that a fixed boundary declaration covers the analyzed range enclosure of a real expression but achieves worse accuracy than another real representation permitted by the compilation target. |
| **[`CLEF3067`](../spec/diagnostics-catalog.md#CLEF3067)** | 0171 | `diag.real.unobservable-range` | `rule.real-selection.unobservable-refused` | A reachable real value (bare or dimensioned) has no observable bounded range enclosure when its concrete representation is committed. |
| **[`CLEF3068`](../spec/diagnostics-catalog.md#CLEF3068)** | 0171 | `diag.rounding.unavailable` | `rule.rounding.unavailable-refused`, `rule.exact-accumulation.no-silent-fallback` | A required rounding discipline is classified as unavailable by the compilation target. |
| **[`CLEF3061`](../spec/diagnostics-catalog.md#CLEF3061)** | 0131 | `diag.measure-definition.circle-needs-dimension` | `rule.measure-definition.circle-writes-dimension` | A scaled measure whose definition leads back to it does not write its dimension. |
| **[`CLEF3055`](../spec/diagnostics-catalog.md#CLEF3055)** | 0128 | `diag.dimension.not-in-scope` | `rule.dimension.name-defined` | A dimension has in it a name that no dimension definition in scope defines. |
| **[`CLEF3063`](../spec/diagnostics-catalog.md#CLEF3063)** | 0165 | `diag.dimension.cyclic-abbreviation` | `rule.dimension-definition.not-cyclic` | A dimension abbreviation leads back to itself. |
| **[`CLEF3056`](../spec/diagnostics-catalog.md#CLEF3056)** | 0128 | `diag.measure.dimension-bound` | `rule.constraint.dimension.met` | A measure supplied for a generic parameter does not have the dimension that the parameter is bounded by. |
| **[`CLEF3062`](../spec/diagnostics-catalog.md#CLEF3062)** | 0133 | `diag.measure-conversion.unbound-measures` | `rule.measure-conversion.at-most-one-unbound` | A measure conversion has two or more measure variables with no dimension bound. |

## 6.3 The Boolean, character, string and unit types (`sec.types.bool-char-string-unit`)

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[6.3.1/1]](../spec/06-types.md#rule.boolean.number-is-not-boolean) | 0025 | `rule.boolean.number-is-not-boolean` | program | **SHALL NOT** | [`CLEF3049`](../spec/diagnostics-catalog.md#CLEF3049) | A program SHALL NOT supply a value of a numeric type where a value of the Boolean type is required. |
| [[6.3.1/2]](../spec/06-types.md#rule.character.no-surrogate) | 0025 | `rule.character.no-surrogate` | implementation | **SHALL NOT** | — | The implementation SHALL NOT give the character type a value from U+D800 to U+DFFF. |
| [[6.3.1/3]](../spec/06-types.md#rule.string.well-formed-utf8) | 0025 | `rule.string.well-formed-utf8` | implementation | **SHALL NOT** | — | The implementation SHALL NOT produce a value of the string type from bytes that are not well-formed UTF-8. |
| [[6.3.1/4]](../spec/06-types.md#rule.unit.no-representation) | 0025 | `rule.unit.no-representation` | implementation | **SHALL NOT** | — | The implementation SHALL NOT give a value of the unit type a representation in the artifact. |
| [[6.3.1/5]](../spec/06-types.md#rule.literal.text-type) | 0025 | `rule.literal.text-type` | implementation | **SHALL** | — | The implementation SHALL give a character literal the character type, and a string literal the string type. |
| [[6.3.1/6]](../spec/06-types.md#rule.literal.octet.string-type) | 0084 | `rule.literal.octet.string-type` | implementation | **SHALL** | — | The implementation SHALL give an octet literal written from a string literal, as in `"abc"B`, the static type `array<int>`, and as its value the array, not a mutable array, of the integers of its characters in the order written. |
| [[6.3.1/7]](../spec/06-types.md#rule.literal.octet.character-type) | 0084 | `rule.literal.octet.character-type` | implementation | **SHALL** | — | The implementation SHALL give an octet literal written from a character literal, as in `'a'B`, the type `int` with the measure `1`, and as its value the integer of its character. |

## 6.4 The forms of a type (`sec.types.forms`)

### Grammar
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

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[6.4.2/1]](../spec/06-types.md#rule.type.function.same-type) | 0026 | `rule.type.function.same-type` | implementation | **SHALL** | — | The implementation SHALL treat two function types as the same type where, and only where, their domains are the same type and their ranges are the same type. |
| [[6.4.2/2]](../spec/06-types.md#rule.type.tuple.same-type) | 0026 | `rule.type.tuple.same-type` | implementation | **SHALL** | — | The implementation SHALL treat two tuple types as the same type where, and only where, they have the same number of elements and each element of one is the same type as the element in the same place in the other. |
| [[6.4.2/3]](../spec/06-types.md#rule.type.named.same-type) | 0026 | `rule.type.named.same-type` | implementation | **SHALL** | — | The implementation SHALL treat two named types as the same type where, and only where, they are made of the same type definition and each argument of one is the same type, or the same measure, as the argument in the same place in the other. |
| [[6.4.2/4]](../spec/06-types.md#rule.type.named.definition-exists) | 0026 | `rule.type.named.definition-exists` | program | **SHALL NOT** | [`CLEF3024`](../spec/diagnostics-catalog.md#CLEF3024) | A program SHALL NOT write, where a type is required, a name that is the name of no type definition. |
| [[6.4.2/5]](../spec/06-types.md#rule.type.named.argument-count) | 0026 | `rule.type.named.argument-count` | program | **SHALL NOT** | [`CLEF3023`](../spec/diagnostics-catalog.md#CLEF3023) | A program SHALL NOT write a named type with a number of arguments different from the number of parameters of its type definition. |
| [[6.4.2/6]](../spec/06-types.md#rule.type.named.postfix-is-argument) | 0026 | `rule.type.named.postfix-is-argument` | implementation | **SHALL** | — | The implementation SHALL read a type followed by a name, as in `int list`, as the named type of that name with the type as its one argument. |
| [[6.4.2/7]](../spec/06-types.md#rule.type.named.arguments-adjacent) | 0026 | `rule.type.named.arguments-adjacent` | implementation | **SHALL** | — | The implementation SHALL read a `<` as the start of arguments only where no trivia comes between it and the name before it. |
| [[6.4.2/8]](../spec/06-types.md#rule.type.anonymous-record.same-type) | 0052 | `rule.type.anonymous-record.same-type` | implementation | **SHALL** | — | The implementation SHALL treat two anonymous record types as the same type where, and only where, they have the same field names and each field has the same type in both, in whatever order the fields of each are written. |
| [[6.4.2/9]](../spec/06-types.md#rule.type.named.same-dimension) | 0132 | `rule.type.named.same-dimension` | implementation | **SHALL** | — | Where a parameter of a type definition has the dimension sort, the implementation SHALL treat two named types made of that definition as the same type only where the dimensions in that place are the same dimension. *(exception to `rule.type.named.same-type`)* |

### Diagnostics Index

| Code | Set | Key | Raised By | Meaning |
|---|---:|---|---|---|
| **[`CLEF3024`](../spec/diagnostics-catalog.md#CLEF3024)** | 0026 | `diag.CCS8706` | `rule.type.named.definition-exists` | A name written where a type is required is the name of no type definition. |
| **[`CLEF3023`](../spec/diagnostics-catalog.md#CLEF3023)** | 0026 | `diag.CCS8004` | `rule.type.named.argument-count` | A named type has a number of arguments different from the number of parameters of its type definition. |

## 6.5 Arguments and sorts (`sec.types.arguments`)

### Grammar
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

### Vocabulary

| Anchor | Set | Term | Key | Definition |
|---|---:|---|---|---|
| [[6.5.2/1]](../spec/06-types.md#term.sort) | 0026 | **sort** | `term.sort` | What a parameter of a type definition stands for. An argument has a sort too: a type has the type sort, a measure has the measure sort, and a name alone has the sort of what it names. |
| [[6.5.3/1]](../spec/06-types.md#term.sort.type) | 0026 | **type sort** | `term.sort.type` | The sort of a parameter that stands for a type: the `int` in `option<int>`. |
| [[6.5.4/1]](../spec/06-types.md#term.sort.measure) | 0026 | **measure sort** | `term.sort.measure` | The sort of a parameter that stands for a measure: the `m` in `float<m>`. |
| [[6.5.5/1]](../spec/06-types.md#term.sort.dimension) | 0132 | **dimension sort** | `term.sort.dimension` | The sort of a parameter that stands for a dimension: the `Length` in `convertAndAdd<Length, km, m>`. |
| [[6.5.6/1]](../spec/06-types.md#term.sort.axis) | 0178 | **axis sort** | `term.sort.axis` | The sort of a generic parameter standing for a declared indexing coordinate, introduced by the contextual keyword `axis`. |
| [[6.5.7/1]](../spec/06-types.md#term.sort.basis) | 0174 | **basis sort** | `term.sort.basis` | The sort of a generic parameter standing for a declared `basis` generator, introduced by the contextual keyword `basis`. |
| [[6.5.8/1]](../spec/06-types.md#term.sort.frame) | 0174 | **frame sort** | `term.sort.frame` | The sort of a generic parameter standing for a declared coordinate `frame`, introduced by the contextual keyword `frame`. |

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[6.5.2/2]](../spec/06-types.md#rule.argument.read-by-parameter) | 0026 | `rule.argument.read-by-parameter` | implementation | **SHALL** | — | The implementation SHALL read an argument as a measure where the parameter it fills has the measure sort, and as a type where that parameter has the type sort. |
| [[6.5.2/3]](../spec/06-types.md#rule.argument.sort-matches) | 0026 | `rule.argument.sort-matches` | program | **SHALL NOT** | [`CLEF3001`](../spec/diagnostics-catalog.md#CLEF3001) | A program SHALL NOT supply an argument whose sort is different from the sort of the parameter it fills. |
| [[6.5.9/1]](../spec/06-types.md#rule.numeric.definitions-take-a-measure) | 0026 | `rule.numeric.definitions-take-a-measure` | implementation | **SHALL** | — | The implementation SHALL supply `int` and `float` each as a type definition with exactly one parameter, of the measure sort; a numeric type is one of those two with its measure. |
| [[6.5.5/2]](../spec/06-types.md#rule.generic-parameter.dimension-sort) | 0132 | `rule.generic-parameter.dimension-sort` | implementation | **SHALL** | — | The implementation SHALL give a generic parameter declared as `dimension 'D` the dimension sort, and give every dimension the dimension sort. |
| [[6.5.5/3]](../spec/06-types.md#rule.argument.read-dimension) | 0132 | `rule.argument.read-dimension` | implementation | **SHALL** | — | The implementation SHALL read an argument as a dimension where the parameter it fills has the dimension sort. |
| [[6.5.5/4]](../spec/06-types.md#rule.dimension.variable-sort) | 0132 | `rule.dimension.variable-sort` | program | **SHALL NOT** | [`CLEF3001`](../spec/diagnostics-catalog.md#CLEF3001) | A program SHALL NOT write, in a dimension, a generic parameter whose sort is not the dimension sort. |

### Diagnostics Index

| Code | Set | Key | Raised By | Meaning |
|---|---:|---|---|---|
| **[`CLEF3001`](../spec/diagnostics-catalog.md#CLEF3001)** | 0026 | `diag.CCS8045` | `rule.argument.sort-matches`, `rule.dimension.variable-sort` | An argument has a sort different from the sort of the parameter it fills. |

## 6.6 Generic parameters and constraints (`sec.types.generic-parameters`)

### Grammar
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

### Vocabulary

| Anchor | Set | Term | Key | Definition |
|---|---:|---|---|---|
| [[6.6.2/1]](../spec/06-types.md#term.generic-parameter) | 0027 | **generic parameter** | `term.generic-parameter` | A name that a definition is written over, so that the definition can be used with different arguments: the `'T` in `option<'T>`. It has a sort. Inside the definition it is used as a type variable or as a measure. |
| [[6.6.3/1]](../spec/06-types.md#term.constraint) | 0027 | **constraint** | `term.constraint` | A condition on a generic parameter that limits what may be supplied for it. |
| [[6.6.4/1]](../spec/06-types.md#term.constraint.member) | 0027 | **member constraint** | `term.constraint.member` | A constraint that the type supplied has a member of a given name and type. |
| [[6.6.5/1]](../spec/06-types.md#term.constraint.closed-set) | 0027 | **closed-set constraint** | `term.constraint.closed-set` | A constraint that the type supplied is one of a listed set of types, its members: `'T : (int \| string)`. |
| [[6.6.6/1]](../spec/06-types.md#term.constraint.dimension) | 0128 | **dimension bound** | `term.constraint.dimension` | A constraint that the measure supplied has a given dimension: `measure 'L : Length`. |
| [[6.6.7/1]](../spec/06-types.md#term.constraint.equality) | 0113 | **equality constraint** | `term.constraint.equality` | A constraint that is met by a type that an equality can be applied to. It is written `'T : equality`. |
| [[6.6.8/1]](../spec/06-types.md#term.constraint.comparison) | 0113 | **comparison constraint** | `term.constraint.comparison` | A constraint that is met by a type that an ordering can be applied to. It is written `'T : comparison`. |

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[6.6.2/2]](../spec/06-types.md#rule.generic-parameter.type-sort-unless-named) | 0027 | `rule.generic-parameter.type-sort-unless-named` | implementation | **SHALL** | — | The implementation SHALL give a generic parameter the type sort unless its declaration names another sort. |
| [[6.6.5/2]](../spec/06-types.md#rule.constraint.closed-set.same-type-decides) | 0027 | `rule.constraint.closed-set.same-type-decides` | implementation | **SHALL** | — | The implementation SHALL treat a type as meeting a closed-set constraint where, and only where, it is the same type as one of the members. |
| [[6.6.5/3]](../spec/06-types.md#rule.constraint.closed-set.member-required) | 0027 | `rule.constraint.closed-set.member-required` | program | **SHALL NOT** | [`CLEF3026`](../spec/diagnostics-catalog.md#CLEF3026) | A program SHALL NOT supply, for a generic parameter that has a closed-set constraint, a type that does not meet it. |
| [[6.6.5/4]](../spec/06-types.md#rule.constraint.closed-set.not-a-type) | 0027 | `rule.constraint.closed-set.not-a-type` | program | **SHALL NOT** | [`CLEF3025`](../spec/diagnostics-catalog.md#CLEF3025) | A program SHALL NOT write a closed set of types, `(A \| B)`, where a type is required. |
| [[6.6.4/2]](../spec/06-types.md#rule.constraint.member.not-left-to-run-time) | 0027 | `rule.constraint.member.not-left-to-run-time` | implementation | **SHALL NOT** | — | The implementation SHALL NOT leave a member constraint to be resolved at run time. |
| [[6.6.9/1]](../spec/06-types.md#rule.type-variable.named.one-variable) | 0119 | `rule.type-variable.named.one-variable` | implementation | **SHALL** | — | The implementation SHALL take every use of one name for a type variable or a measure variable, within the definition expression that the name belongs to, as the same variable; a name belongs to the outermost definition expression that writes it in its own parameters or result annotation and, where none does, to the innermost definition expression around it. |
| [[6.6.9/2]](../spec/06-types.md#rule.type-variable.named.not-fixed) | 0119 | `rule.type-variable.named.not-fixed` | program | **SHALL NOT** | [`CLEF3049`](../spec/diagnostics-catalog.md#CLEF3049) | A program SHALL NOT write a definition in which a rule requires a type variable or a measure variable that the program writes with a name to be the same as any type or measure but itself. *(exception to `rule.unification.makes-same`)* |
| [[6.6.2/3]](../spec/06-types.md#rule.generic-parameter.list.belongs) | 0120 | `rule.generic-parameter.list.belongs` | implementation | **SHALL** | — | The implementation SHALL make each name that a definition expression lists, as in `let f<'a, 'b> p1 ... pn = e`, a generic parameter of that definition, and take every use of the name within the definition as that generic parameter. *(exception to `rule.type-variable.named.one-variable`)* |
| [[6.6.2/4]](../spec/06-types.md#rule.generic-parameter.list.complete) | 0120 | `rule.generic-parameter.list.complete` | program | **SHALL NOT** | [`CLEF3028`](../spec/diagnostics-catalog.md#CLEF3028) | A program SHALL NOT write a definition expression that lists generic parameters, where generalization would make a type variable or a measure variable that the list does not name a generic parameter of the definition. |
| [[6.6.3/2]](../spec/06-types.md#rule.generic-parameter.list.constraints-written) | 0120 | `rule.generic-parameter.list.constraints-written` | program | **SHALL NOT** | [`CLEF3027`](../spec/diagnostics-catalog.md#CLEF3027) | A program SHALL NOT write a definition expression that lists generic parameters, where a rule gives a listed generic parameter a constraint that the list does not write for it. |
| [[6.6.3/3]](../spec/06-types.md#rule.generic-parameter.list.constraints-given) | 0120 | `rule.generic-parameter.list.constraints-given` | implementation | **SHALL** | — | The implementation SHALL give a listed generic parameter each constraint that the list writes for it. |
| [[6.6.9/3]](../spec/06-types.md#rule.dimension-variable.named.one-variable) | 0132 | `rule.dimension-variable.named.one-variable` | implementation | **SHALL** | — | The implementation SHALL take every use of one name for a dimension variable, within the definition expression that the name belongs to, as the same variable, a name belonging to a definition by the same rule as a type variable. |
| [[6.6.9/4]](../spec/06-types.md#rule.dimension-variable.named.not-fixed) | 0132 | `rule.dimension-variable.named.not-fixed` | program | **SHALL NOT** | [`CLEF3050`](../spec/diagnostics-catalog.md#CLEF3050) | A program SHALL NOT write a definition in which a rule requires a dimension variable that the program writes with a name to be the same as any dimension but itself. *(exception to `rule.unification.dimension`)* |
| [[6.6.9/5]](../spec/06-types.md#rule.generic-parameter.list.dimension-complete) | 0132 | `rule.generic-parameter.list.dimension-complete` | program | **SHALL NOT** | [`CLEF3028`](../spec/diagnostics-catalog.md#CLEF3028) | A program SHALL NOT write a definition expression that lists generic parameters, where generalization would make a dimension variable that the list does not name a generic parameter of the definition. |
| [[6.6.2/5]](../spec/06-types.md#rule.generic-parameter.list.on-pure-value) | 0135 | `rule.generic-parameter.list.on-pure-value` | program | **MAY** | — | A program MAY write a list of generic parameters on a definition expression that binds a single name with no parameters, `let x<'T> = e`, where `e` is pure or is a function expression. |
| [[6.6.2/6]](../spec/06-types.md#rule.generic-parameter.list.value-must-be-pure) | 0135 | `rule.generic-parameter.list.value-must-be-pure` | program | **SHALL NOT** | [`CLEF3029`](../spec/diagnostics-catalog.md#CLEF3029) | A program SHALL NOT write a list of generic parameters on a definition expression with no parameters whose defining expression is neither pure nor a function expression. |
| [[6.6.4/3]](../spec/06-types.md#rule.member-constraint.satisfied) | 0153 | `rule.member-constraint.satisfied` | implementation | **SHALL** | — | The implementation SHALL treat a concrete static type as meeting a member constraint on a generic parameter where its type definition declares a matching instance member or static member (or where a built-in type supports that operation), and for a multi-parameter `or` constraint where at least one of the listed types declares it. |
| [[6.6.4/4]](../spec/06-types.md#rule.member-constraint.required) | 0153 | `rule.member-constraint.required` | program | **SHALL NOT** | [`CLEF3030`](../spec/diagnostics-catalog.md#CLEF3030) | A program SHALL NOT supply, for a generic parameter carrying a member constraint, a static type that does not meet that constraint. |
| [[6.6.4/5]](../spec/06-types.md#rule.member-constraint.direct-call) | 0153 | `rule.member-constraint.direct-call` | implementation | **SHALL** | — | Within a definition whose generic parameter `'a` carries a member constraint, the implementation SHALL allow calling that constrained instance member as `x.Name` on a value `x` of type `'a` and that constrained static member as `'a.Name`. |
| [[6.6.4/6]](../spec/06-types.md#rule.member-constraint.with-closed-set) | 0153 | `rule.member-constraint.with-closed-set` | program | **SHALL NOT** | [`CLEF3030`](../spec/diagnostics-catalog.md#CLEF3030) | A program SHALL NOT place both a closed-set constraint and a member constraint on a generic parameter where any member of the closed set fails to meet the member constraint. |
| [[6.6.5/5]](../spec/06-types.md#rule.closed-set.carried-laws.discharged) | 0166 | `rule.closed-set.carried-laws.discharged` | program | **SHALL NOT** | [`CLEF3031`](../spec/diagnostics-catalog.md#CLEF3031) | A program SHALL NOT attach a carried law (`with Law`) to a closed-set constraint where that law is refuted or unsettled for any member of the closed set at compile time. |
| [[6.6.5/6]](../spec/06-types.md#rule.closed-set.carried-laws.transport) | 0166 | `rule.closed-set.carried-laws.transport` | implementation | **SHALL** | — | Where carried laws on a closed-set constraint are discharged, the implementation SHALL transport that evidence automatically to every subset and intersection of that closed set without re-proving it. |
| [[6.6.2/7]](../spec/06-types.md#rule.generic-parameter.list.local-allowed) | 0193 | `rule.generic-parameter.list.local-allowed` | program | **MAY** | — | A program MAY write an explicit list of generic parameters on a local definition expression inside an expression, subject to the same completeness, purity, and generalization rules as a module-level definition. |
| [[6.6.9/6]](../spec/06-types.md#rule.type-match.multi-typar-scrutinee) | 0210 | `rule.type-match.multi-typar-scrutinee` | implementation | **SHALL** | — | The implementation SHALL accept multi-parameter type matches `match 'T1, ..., 'Tn with` (and parenthesized `match ('T1, ..., 'Tn) with`), applying strict-subset specificity, equivalence gluing, static guard evaluation, and exhaustiveness checking uniformly over the product of the scrutinized generic parameters. |

### Diagnostics Index

| Code | Set | Key | Raised By | Meaning |
|---|---:|---|---|---|
| **[`CLEF3025`](../spec/diagnostics-catalog.md#CLEF3025)** | 0027 | `diag.CCS8501` | `rule.constraint.closed-set.not-a-type` | A closed set of types is written where a type is required. |
| **[`CLEF3026`](../spec/diagnostics-catalog.md#CLEF3026)** | 0027 | `diag.CCS8502` | `rule.constraint.closed-set.member-required` | No member of a closed set is the type supplied. |
| **[`CLEF3030`](../spec/diagnostics-catalog.md#CLEF3030)** | 0153 | `diag.member-constraint.not-met` | `rule.member-constraint.required`, `rule.member-constraint.with-closed-set` | A type supplied for a generic parameter, or a member of its closed-set constraint, does not declare the member required by its member constraint. |
| **[`CLEF3031`](../spec/diagnostics-catalog.md#CLEF3031)** | 0166 | `diag.CCS8510` | `rule.closed-set.carried-laws.discharged` | A carried law attached to a closed-set constraint failed or could not be proved for one or more members of the closed set. |
| **[`CLEF3028`](../spec/diagnostics-catalog.md#CLEF3028)** | 0120 | `diag.generic-parameter.not-listed` | `rule.generic-parameter.list.complete`, `rule.generic-parameter.list.dimension-complete` | A definition that lists its generic parameters would have one that the list leaves out. |
| **[`CLEF3027`](../spec/diagnostics-catalog.md#CLEF3027)** | 0120 | `diag.generic-parameter.constraint-not-written` | `rule.generic-parameter.list.constraints-written` | A definition that lists its generic parameters needs, for one of them, a constraint that the list does not write. |
| **[`CLEF3029`](../spec/diagnostics-catalog.md#CLEF3029)** | 0135 | `diag.generic-parameter.value-not-pure` | `rule.generic-parameter.list.value-must-be-pure` | A definition with no parameters lists generic parameters, and its defining expression is neither pure nor a function expression. |

## 6.7 Kinds of type definition (`sec.types.definitions`)

### Vocabulary

| Anchor | Set | Term | Key | Definition |
|---|---:|---|---|---|
| [[6.7.1/1]](../spec/06-types.md#term.type-trait) | 0074 | **type trait** | `term.type-trait` | A name written after `:` in the head of a type definition that states a property of the type: `type T : trait1, trait2 = …`. Several are separated by commas. |
| [[6.7.2/1]](../spec/06-types.md#term.type-trait.require-qualified-access) | 0074 | **requireQualifiedAccess trait** | `term.type-trait.require-qualified-access` | The type trait `requireQualifiedAccess`. On a union definition it leaves each case to be named only with its type before it. |
| [[6.7.3/1]](../spec/06-types.md#term.type-trait.no-comparison) | 0075 | **noComparison trait** | `term.type-trait.no-comparison` | The type trait `noComparison`. A type whose definition has it has equality and no ordering. |
| [[6.7.4/1]](../spec/06-types.md#term.type-trait.no-equality) | 0075 | **noEquality trait** | `term.type-trait.no-equality` | The type trait `noEquality`. A type whose definition has it has no comparison. |
| [[6.7.5/1]](../spec/06-types.md#term.type-trait.custom-equality) | 0152 | **customEquality trait** | `term.type-trait.custom-equality` | The type trait `customEquality`, written on a record definition or union definition that supplies its own equality via a `static member (=)`. |
| [[6.7.6/1]](../spec/06-types.md#term.type-trait.custom-comparison) | 0152 | **customComparison trait** | `term.type-trait.custom-comparison` | The type trait `customComparison`, written on a record definition or union definition that supplies its own ordering via a `static member CompareTo`. |
| [[6.7.7/1]](../spec/06-types.md#term.type-trait.struct) | 0094 | **struct trait** | `term.type-trait.struct` | The type trait `struct`, written on a record definition or a union definition: `type T : struct = …`. A value of such a type is held in place, where it is used. |
| [[6.7.8/1]](../spec/06-types.md#term.type-trait.no-copy) | 0142 | **noCopy trait** | `term.type-trait.no-copy` | The type trait `noCopy`, written on a type definition with the struct trait: `type T : struct, noCopy = …`. A value of such a type is not implicitly copied. |
| [[6.7.9/1]](../spec/06-types.md#term.type-trait.struct-of-arrays) | 0154 | **structOfArrays trait** | `term.type-trait.struct-of-arrays` | The type trait `structOfArrays` (optionally with an alignment argument), written on a columnar record definition whose fields are immutable view or array columns. |
| [[6.7.10/1]](../spec/06-types.md#term.field-modifier) | 0155 | **field modifier** | `term.field-modifier` | A modifier attached to a field of a record definition: prefix `volatile` or trailing `with offset(n)`. |
| [[6.7.11/1]](../spec/06-types.md#term.field-modifier.volatile) | 0155 | **volatile modifier** | `term.field-modifier.volatile` | The field modifier `volatile`, written as a contextual keyword directly after `mutable` on a mutable field whose reads and writes are volatile memory transactions. |
| [[6.7.12/1]](../spec/06-types.md#term.field-modifier.offset) | 0155 | **offset modifier** | `term.field-modifier.offset` | The field modifier `offset(n)`, fixing the byte offset `n` of a field from the start of a `struct(layout = Explicit)` record. |
| [[6.7.13/1]](../spec/06-types.md#term.member) | 0146 | **member** | `term.member` | A function or computed value defined as part of a record definition, union definition, or enumeration. |
| [[6.7.14/1]](../spec/06-types.md#term.member.instance) | 0146 | **instance member** | `term.member.instance` | A member written `member this.Name ...` that operates on a value of its type, called as `v.Name`. |
| [[6.7.15/1]](../spec/06-types.md#term.member.static) | 0146 | **static member** | `term.member.static` | A member written `static member Name ...` associated with its type rather than a particular value, called as `T.Name`. |
| [[6.7.16/1]](../spec/06-types.md#term.type-extension) | 0169 | **type extension** | `term.type-extension` | A declaration `type T with ...` that adds instance members or static members to an existing record definition, union definition, or enumeration without defining a new type. |
| [[6.7.17/1]](../spec/06-types.md#term.type-extension.intrinsic) | 0169 | **intrinsic type extension** | `term.type-extension.intrinsic` | A type extension declared in the same module as the type definition it extends. |
| [[6.7.18/1]](../spec/06-types.md#term.type-extension.optional) | 0169 | **optional type extension** | `term.type-extension.optional` | A type extension declared in a different module from the type definition it extends. |

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[6.7.19/1]](../spec/06-types.md#rule.type-definition.makes-new-type) | 0028 | `rule.type-definition.makes-new-type` | implementation | **SHALL** | — | The implementation SHALL treat the type made of a record definition, a union definition or an enumeration as a different type from the type made of every other type definition. |
| [[6.7.19/2]](../spec/06-types.md#rule.type-abbreviation.same-as-abbreviated) | 0028 | `rule.type-abbreviation.same-as-abbreviated` | implementation | **SHALL** | — | The implementation SHALL treat a type written with a type abbreviation as the same type as the type it abbreviates. *(exception to `rule.type.named.same-type`)* |
| [[6.7.19/3]](../spec/06-types.md#rule.type-abbreviation.not-cyclic) | 0028 | `rule.type-abbreviation.not-cyclic` | program | **SHALL NOT** | [`CLEF3010`](../spec/diagnostics-catalog.md#CLEF3010) | A program SHALL NOT define a type abbreviation that abbreviates a type written with that abbreviation, directly or through other abbreviations. |
| [[6.7.19/4]](../spec/06-types.md#rule.type-abbreviation.uses-every-parameter) | 0028 | `rule.type-abbreviation.uses-every-parameter` | program | **SHALL NOT** | [`CLEF3011`](../spec/diagnostics-catalog.md#CLEF3011) | A program SHALL NOT declare, on a type abbreviation, a generic parameter that neither the abbreviated type nor a constraint on the abbreviation uses. |
| [[6.7.19/5]](../spec/06-types.md#rule.record.field-names-differ) | 0051 | `rule.record.field-names-differ` | program | **SHALL NOT** | [`CLEF4047`](../spec/diagnostics-catalog.md#CLEF4047) | A program SHALL NOT give two fields of one record definition the same name. |
| [[6.7.19/6]](../spec/06-types.md#rule.union.case-names-differ) | 0053 | `rule.union.case-names-differ` | program | **SHALL NOT** | [`CLEF4055`](../spec/diagnostics-catalog.md#CLEF4055) | A program SHALL NOT give two cases of one union definition the same name. |
| [[6.7.19/7]](../spec/06-types.md#rule.union.case-name-uppercase) | 0053 | `rule.union.case-name-uppercase` | program | **SHALL NOT** | [`CLEF4054`](../spec/diagnostics-catalog.md#CLEF4054) | A program SHALL NOT give a case a name that begins with a character other than an uppercase letter. |
| [[6.7.19/8]](../spec/06-types.md#rule.enumeration.constant-names-differ) | 0057 | `rule.enumeration.constant-names-differ` | program | **SHALL NOT** | [`CLEF4019`](../spec/diagnostics-catalog.md#CLEF4019) | A program SHALL NOT give two constants of one enumeration the same name. |
| [[6.7.19/9]](../spec/06-types.md#rule.enumeration.constant-value) | 0057 | `rule.enumeration.constant-value` | program | **SHALL NOT** | [`CLEF4020`](../spec/diagnostics-catalog.md#CLEF4020) | A program SHALL NOT give an enumeration constant anything other than a character literal or a constant expression (set 77) that names only constants written before it in the same enumeration and literal definitions (set 87), an integer literal being the simplest, or give the constants of one enumeration integers for some and characters for others. |
| [[6.7.1/2]](../spec/06-types.md#rule.type-trait.known) | 0074 | `rule.type-trait.known` | program | **SHALL NOT** | [`CLEF3012`](../spec/diagnostics-catalog.md#CLEF3012) | A program SHALL NOT write, as a type trait, a name that is not the name of a type trait. |
| [[6.7.1/3]](../spec/06-types.md#rule.type-trait.name-not-reserved) | 0074 | `rule.type-trait.name-not-reserved` | implementation | **SHALL NOT** | — | The implementation SHALL NOT treat the name of a type trait as a keyword: written anywhere but as a type trait, it is an identifier like any other. |
| [[6.7.19/10]](../spec/06-types.md#rule.enumeration.header.makes-enumeration) | 0077 | `rule.enumeration.header.makes-enumeration` | implementation | **SHALL** | — | The implementation SHALL read a type definition that has a header function as an enumeration whose enumeration constants are integers. |
| [[6.7.19/11]](../spec/06-types.md#rule.enumeration.header.form) | 0077 | `rule.enumeration.header.form` | program | **SHALL NOT** | [`CLEF4023`](../spec/diagnostics-catalog.md#CLEF4023) | A program SHALL NOT write a header function that is not `fun i -> e`, where `i` is one name and `e` is a constant expression that names nothing but `i` and literal definitions (set 87). |
| [[6.7.19/12]](../spec/06-types.md#rule.enumeration.header.gives-integer) | 0077 | `rule.enumeration.header.gives-integer` | implementation | **SHALL** | — | The implementation SHALL give each enumeration constant that is written with no value the integer that the body of the header function `fun i -> e` has where `i` stands for the position of the constant among the constants of the enumeration, counted from 0. |
| [[6.7.19/13]](../spec/06-types.md#rule.enumeration.constant-without-value) | 0077 | `rule.enumeration.constant-without-value` | program | **SHALL NOT** | [`CLEF4022`](../spec/diagnostics-catalog.md#CLEF4022) | A program SHALL NOT write an enumeration constant with no value where its enumeration has no header function, or where a constant written before it has a value. |
| [[6.7.19/14]](../spec/06-types.md#rule.enumeration.earlier-constant-is-integer) | 0077 | `rule.enumeration.earlier-constant-is-integer` | implementation | **SHALL** | — | In the constant expression written for an enumeration constant, the implementation SHALL read the name alone of a constant written before it in the same enumeration as the integer of that constant. *(exception to `rule.enumeration.constant-qualified`)* |
| [[6.7.19/15]](../spec/06-types.md#rule.enumeration.computed-when-read) | 0077 | `rule.enumeration.computed-when-read` | implementation | **SHALL** | — | The implementation SHALL determine the integer of every enumeration constant when it reads the enumeration, without running the program. |
| [[6.7.19/16]](../spec/06-types.md#rule.enumeration.constant-computable) | 0077 | `rule.enumeration.constant-computable` | program | **SHALL NOT** | [`CLEF4021`](../spec/diagnostics-catalog.md#CLEF4021) | A program SHALL NOT write an enumeration in which the header function at the position of a constant, or the constant expression written for a constant, has no value. |
| [[6.7.19/17]](../spec/06-types.md#rule.enumeration.constants-may-share-integer) | 0077 | `rule.enumeration.constants-may-share-integer` | program | **MAY** | — | A program MAY give two enumeration constants of one enumeration the same integer. |
| [[6.7.7/2]](../spec/06-types.md#rule.struct.records-and-unions-only) | 0139 | `rule.struct.records-and-unions-only` | program | **SHALL NOT** | [`CLEF3014`](../spec/diagnostics-catalog.md#CLEF3014) | A program SHALL NOT write the struct trait on a type definition that is neither a record definition nor a union definition. |
| [[6.7.7/3]](../spec/06-types.md#rule.struct.not-cyclic-by-value) | 0139 | `rule.struct.not-cyclic-by-value` | program | **SHALL NOT** | [`CLEF3013`](../spec/diagnostics-catalog.md#CLEF3013) | A program SHALL NOT write a type definition with the struct trait whose fields or cases contain that type itself directly, or through tuple types or other types whose definitions have the struct trait. |
| [[6.7.8/2]](../spec/06-types.md#rule.no-copy.requires-struct) | 0142 | `rule.no-copy.requires-struct` | program | **SHALL NOT** | [`CLEF3015`](../spec/diagnostics-catalog.md#CLEF3015) | A program SHALL NOT write the noCopy trait on a type definition that does not also have the struct trait. |
| [[6.7.14/2]](../spec/06-types.md#rule.member.instance.call) | 0146 | `rule.member.instance.call` | implementation | **SHALL** | — | Where an instance member `member this.Name p1 ... pn = e` is called on a value `v` as `v.Name a1 ... an` (or `v.Name` where there are no parameters), the implementation SHALL evaluate `e` with `this` bound to `v` and each parameter bound to its argument. |
| [[6.7.15/2]](../spec/06-types.md#rule.member.static.call) | 0146 | `rule.member.static.call` | implementation | **SHALL** | — | Where a static member `static member Name p1 ... pn = e` of a type definition `T` is called as `T.Name a1 ... an` (or `T.Name` where there are no parameters), the implementation SHALL evaluate `e` with each parameter bound to its argument. |
| [[6.7.13/2]](../spec/06-types.md#rule.member.no-field-or-case-clash) | 0146 | `rule.member.no-field-or-case-clash` | program | **SHALL NOT** | [`CLEF3016`](../spec/diagnostics-catalog.md#CLEF3016) | A program SHALL NOT define a member on a type definition with the same name as a field or case of that type definition. |
| [[6.7.13/3]](../spec/06-types.md#rule.member.names-differ) | 0146 | `rule.member.names-differ` | program | **SHALL NOT** | [`CLEF3017`](../spec/diagnostics-catalog.md#CLEF3017) | A program SHALL NOT define two members with the same name on one type definition. |
| [[6.7.9/2]](../spec/06-types.md#rule.struct-of-arrays.columnar-record) | 0154 | `rule.struct-of-arrays.columnar-record` | program | **SHALL NOT** | [`CLEF3018`](../spec/diagnostics-catalog.md#CLEF3018) | A program SHALL NOT write the structOfArrays trait on a type definition unless it is a record definition with at least two fields, none of which is a mutable field, and each of which has a view or array type; such a record is held in place as with the struct trait. |
| [[6.7.11/2]](../spec/06-types.md#rule.volatile.requires-mutable) | 0155 | `rule.volatile.requires-mutable` | program | **SHALL NOT** | [`CLEF3020`](../spec/diagnostics-catalog.md#CLEF3020) | A program SHALL NOT write the volatile modifier on a field that is not a mutable field. |
| [[6.7.12/2]](../spec/06-types.md#rule.field-offset.explicit-struct) | 0155 | `rule.field-offset.explicit-struct` | program | **SHALL NOT** | [`CLEF3019`](../spec/diagnostics-catalog.md#CLEF3019) | A program SHALL NOT write the offset modifier `offset(n)` unless the enclosing record definition has `struct(layout = Explicit)` and `n` is a non-negative integer constant. |
| [[6.7.16/2]](../spec/06-types.md#rule.type-extension.members-only) | 0169 | `rule.type-extension.members-only` | program | **SHALL NOT** | [`CLEF3022`](../spec/diagnostics-catalog.md#CLEF3022) | A program SHALL NOT declare fields or cases in a type extension. |
| [[6.7.16/3]](../spec/06-types.md#rule.type-extension.no-abbreviation) | 0169 | `rule.type-extension.no-abbreviation` | program | **SHALL NOT** | [`CLEF3021`](../spec/diagnostics-catalog.md#CLEF3021) | A program SHALL NOT write a type extension on a type abbreviation. |
| [[6.7.17/2]](../spec/06-types.md#rule.type-extension.intrinsic.part-of-type) | 0169 | `rule.type-extension.intrinsic.part-of-type` | implementation | **SHALL** | — | Where a type extension is declared in the same module as the type definition it extends, the implementation SHALL treat it as an intrinsic type extension whose members belong to that type everywhere the type is in scope. |
| [[6.7.17/3]](../spec/06-types.md#rule.type-extension.intrinsic.no-clash) | 0169 | `rule.type-extension.intrinsic.no-clash` | program | **SHALL NOT** | [`CLEF3017`](../spec/diagnostics-catalog.md#CLEF3017) | A program SHALL NOT declare a member in an intrinsic type extension with the same name as an existing member, field, or case of that type definition. |
| [[6.7.18/2]](../spec/06-types.md#rule.type-extension.optional.open-required) | 0169 | `rule.type-extension.optional.open-required` | implementation | **SHALL** | — | Where a type extension is declared in a different module from the type definition it extends, the implementation SHALL treat it as an optional type extension whose members are in scope only where that module is opened by a module import. |
| [[6.7.18/3]](../spec/06-types.md#rule.type-extension.optional.precedence) | 0169 | `rule.type-extension.optional.precedence` | implementation | **SHALL** | — | Where a type definition has an original or intrinsic member with the same name as an optional type extension member in scope, the implementation SHALL resolve to the original or intrinsic member. |
| [[6.7.18/4]](../spec/06-types.md#rule.type-extension.optional.no-abstract-internals) | 0169 | `rule.type-extension.optional.no-abstract-internals` | program | **SHALL NOT** | [`CLEF6013`](../spec/diagnostics-catalog.md#CLEF6013) | A program SHALL NOT access hidden fields or cases of an abstract type inside an optional type extension. |
| [[6.7.13/4]](../spec/06-types.md#rule.member.positional-arguments) | 0218 | `rule.member.positional-arguments` | implementation | **SHALL** | — | The implementation SHALL bind arguments in every call to an instance member or static member strictly by position against the member's declared parameter patterns, uniform with application, without named-argument reordering or implicit optional-argument omission. |
| [[6.7.13/5]](../spec/06-types.md#rule.member.generic-parameters) | 0218 | `rule.member.generic-parameters` | implementation | **SHALL** | — | The implementation SHALL allow an individual member to declare its own explicit list of generic parameters in addition to any generic parameters of its enclosing type definition, checking that list under the same completeness and purity rules as a module-level definition. |

### Diagnostics Index

| Code | Set | Key | Raised By | Meaning |
|---|---:|---|---|---|
| **[`CLEF3010`](../spec/diagnostics-catalog.md#CLEF3010)** | 0028 | `diag.type-abbreviation.cyclic` | `rule.type-abbreviation.not-cyclic` | Replacing a type abbreviation by the type it abbreviates never ends. |
| **[`CLEF3011`](../spec/diagnostics-catalog.md#CLEF3011)** | 0028 | `diag.type-abbreviation.unused-parameter` | `rule.type-abbreviation.uses-every-parameter` | A type abbreviation declares a generic parameter that the abbreviated type does not use and no constraint on the abbreviation uses. |
| **[`CLEF3012`](../spec/diagnostics-catalog.md#CLEF3012)** | 0074 | `diag.CCS0041` | `rule.type-trait.known`, `rule.trait.closed-table` | `UnknownTrait`: a name written as a type trait is not the name of one. |
| **[`CLEF3014`](../spec/diagnostics-catalog.md#CLEF3014)** | 0139 | `diag.struct.wrong-kind` | `rule.struct.records-and-unions-only` | The `struct` trait is written on a type definition that is neither a record definition nor a union definition. |
| **[`CLEF3013`](../spec/diagnostics-catalog.md#CLEF3013)** | 0139 | `diag.struct.cyclic-by-value` | `rule.struct.not-cyclic-by-value` | A type definition with the `struct` trait contains itself by value, directly or through tuples or other `struct` types. |
| **[`CLEF3020`](../spec/diagnostics-catalog.md#CLEF3020)** | 0155 | `diag.field-modifier.volatile-requires-mutable` | `rule.volatile.requires-mutable` | The `volatile` modifier is written on a field that is not `mutable`. |
| **[`CLEF3019`](../spec/diagnostics-catalog.md#CLEF3019)** | 0155 | `diag.field-modifier.invalid-offset` | `rule.field-offset.explicit-struct` | An `offset(n)` field modifier is written outside a `struct(layout = Explicit)` record or with a negative or non-constant offset. |
| **[`CLEF3015`](../spec/diagnostics-catalog.md#CLEF3015)** | 0142 | `diag.no-copy.requires-struct` | `rule.no-copy.requires-struct` | The `noCopy` trait is written on a type definition that does not have the `struct` trait. |
| **[`CLEF3018`](../spec/diagnostics-catalog.md#CLEF3018)** | 0154 | `diag.struct-of-arrays.invalid-shape` | `rule.struct-of-arrays.columnar-record` | The `structOfArrays` trait is written on a type definition that is not a record of two or more immutable view or array column fields. |
| **[`CLEF3017`](../spec/diagnostics-catalog.md#CLEF3017)** | 0146 | `diag.member.duplicate-name` | `rule.member.names-differ`, `rule.type-extension.intrinsic.no-clash` | One type definition declares two members with the same name. |
| **[`CLEF3016`](../spec/diagnostics-catalog.md#CLEF3016)** | 0146 | `diag.member.clashes-with-field-or-case` | `rule.member.no-field-or-case-clash` | A member has the same name as a field or case of its type definition. |
| **[`CLEF3021`](../spec/diagnostics-catalog.md#CLEF3021)** | 0169 | `diag.type-extension.abbreviation` | `rule.type-extension.no-abbreviation` | A type extension names a type abbreviation rather than a record, union, or enumeration definition. |
| **[`CLEF3022`](../spec/diagnostics-catalog.md#CLEF3022)** | 0169 | `diag.type-extension.fields-not-allowed` | `rule.type-extension.members-only` | A type extension attempts to add fields or union cases rather than members. |

## 6.8 Named axes, Dsp.Signal, and named tensors (`sec.types.axes`)

### Grammar
```ebnf
axis-defn := 'axis' access? ident ( ',' ident )* ( ':' measure )? | 'axis' access? ident '=' 'basis' long-ident
axis-slot := long-ident | ident ':' long-ident | '..' typar
axis-list := '[' axis-slot ( ';' axis-slot )* ';'? ']'
```

### Vocabulary

| Anchor | Set | Term | Key | Definition |
|---|---:|---|---|---|
| [[6.8.2/1]](../spec/06-types.md#term.axis) | 0178 | **axis** | `term.axis` | A nominal discrete or sampled indexing coordinate declared with the contextual keyword `axis` and an optional sampling dimension, belonging to the axis sort. |
| [[6.8.3/1]](../spec/06-types.md#term.signal) | 0178 | **DSP signal** | `term.signal` | A `struct` type `Dsp.Signal<axis 'A, measure 'Step, measure 'Val>` pairing a positive sample step `float<'Step>` with contiguous `ReadOnlyView<float<'Val>>` storage along a named axis `'A`. |
| [[6.8.4/1]](../spec/06-types.md#term.named-tensor) | 0178 | **named tensor** | `term.named-tensor` | A type `Tensor<'E, axis-list>` indexing elements of a numeric kind `'E` by a statically fixed or single-tail-polymorphic logical list of named axes and role-tagged slots. |

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[6.8.2/2]](../spec/06-types.md#rule.axis.sort-and-identity) | 0178 | `rule.axis.sort-and-identity` | program | **SHALL NOT** | [`CLEF3002`](../spec/diagnostics-catalog.md#CLEF3002) | A program SHALL NOT unify distinct nominal axes, supply a non-axis identifier in an axis sort position, or refer to an axis absent from an operand. |
| [[6.8.3/2]](../spec/06-types.md#rule.signal.dimension-match) | 0178 | `rule.signal.dimension-match` | program | **SHALL NOT** | [`CLEF3002`](../spec/diagnostics-catalog.md#CLEF3002) | A program SHALL NOT form a DSP signal `Dsp.Signal<'A, 'Step, 'Val>` whose step measure `'Step` does not have the sampling dimension of `'A`. |
| [[6.8.4/2]](../spec/06-types.md#rule.named-tensor.no-duplicate-bare-axis) | 0178 | `rule.named-tensor.no-duplicate-bare-axis` | program | **SHALL NOT** | [`CLEF3003`](../spec/diagnostics-catalog.md#CLEF3003) | A program SHALL NOT repeat a bare axis in the axis list of a named tensor without assigning distinct role tags. |
| [[6.8.4/3]](../spec/06-types.md#rule.named-tensor.explicit-broadcast) | 0178 | `rule.named-tensor.explicit-broadcast` | program | **SHALL NOT** | [`CLEF3004`](../spec/diagnostics-catalog.md#CLEF3004) | A program SHALL NOT apply an element-wise operation to named tensors whose logical axis sets differ without an explicit `Tensor.broadcast`. |
| [[6.8.4/4]](../spec/06-types.md#rule.named-tensor.shared-extent) | 0178 | `rule.named-tensor.shared-extent` | program | **SHALL NOT** | [`CLEF3005`](../spec/diagnostics-catalog.md#CLEF3005) | Under the static-proof policy, a program SHALL NOT perform a named tensor contraction or element-wise operation whose shared-extent relation `len(x, A) = len(y, A)` cannot be established. |
| [[6.8.4/5]](../spec/06-types.md#rule.named-tensor.flatten-linear) | 0178 | `rule.named-tensor.flatten-linear` | program | **SHALL NOT** | [`CLEF3006`](../spec/diagnostics-catalog.md#CLEF3006) | A program SHALL NOT apply `Tensor.flatten` or `Tensor.unflatten` to a named tensor where neither factor extent is a compile-time constant. |
| [[6.8.4/6]](../spec/06-types.md#rule.named-tensor.no-source-layout) | 0178 | `rule.named-tensor.no-source-layout` | program | **SHALL NOT** | [`CLEF3007`](../spec/diagnostics-catalog.md#CLEF3007) | A program SHALL NOT attach physical layout annotations to a named tensor source type or declare conflicting `.fidproj` or BAREWire hardware-axis pins. |
| [[6.8.4/7]](../spec/06-types.md#rule.named-tensor.zero-copy-contract) | 0178 | `rule.named-tensor.zero-copy-contract` | program | **SHALL NOT** | [`CLEF3008`](../spec/diagnostics-catalog.md#CLEF3008) | A program SHALL NOT perform an operation on a named tensor that requires a physical memory copy where a zero-copy contract applies. |
| [[6.8.4/8]](../spec/06-types.md#rule.named-tensor.stride-agreement) | 0178 | `rule.named-tensor.stride-agreement` | program | **SHALL NOT** | [`CLEF3009`](../spec/diagnostics-catalog.md#CLEF3009) | A program SHALL NOT cross a BAREWire boundary between sections that disagree on a named tensor buffer's logical axis signature, physical stride permutation, or padding. |

### Diagnostics Index

| Code | Set | Key | Raised By | Meaning |
|---|---:|---|---|---|
| **[`CLEF3002`](../spec/diagnostics-catalog.md#CLEF3002)** | 0178 | `diag.CCS8560` | `rule.axis.sort-and-identity`, `rule.signal.dimension-match` | An axis identity mismatches, is absent from an operand, fails its sampling-dimension check, or a non-axis identifier appears in an `Axis` sort position. |
| **[`CLEF3003`](../spec/diagnostics-catalog.md#CLEF3003)** | 0178 | `diag.CCS8561` | `rule.named-tensor.no-duplicate-bare-axis` | A bare axis appears more than once in a tensor axis list without distinct role tags. |
| **[`CLEF3004`](../spec/diagnostics-catalog.md#CLEF3004)** | 0178 | `diag.CCS8562` | `rule.named-tensor.explicit-broadcast` | An element-wise tensor operation receives operands whose logical axis sets do not match (broadcasting must be explicit). |
| **[`CLEF3005`](../spec/diagnostics-catalog.md#CLEF3005)** | 0178 | `diag.CCS8563` | `rule.named-tensor.shared-extent` | A required shared-extent relation between matching tensor axes cannot be proved under the static-proof policy. |
| **[`CLEF3006`](../spec/diagnostics-catalog.md#CLEF3006)** | 0178 | `diag.CCS8564` | `rule.named-tensor.flatten-linear` | A `Tensor.flatten` or `Tensor.unflatten` reshape multiplies two symbolic runtime extents, leaving linear `QF_LIA` reasoning. |
| **[`CLEF3007`](../spec/diagnostics-catalog.md#CLEF3007)** | 0178 | `diag.CCS8565` | `rule.named-tensor.no-source-layout` | A hardware-axis or innermost-axis layout pin conflicts with another pin or with the target platform's capabilities. |
| **[`CLEF3008`](../spec/diagnostics-catalog.md#CLEF3008)** | 0178 | `diag.CCS8566` | `rule.named-tensor.zero-copy-contract` | A tensor operation requires a physical memory copy where a zero-copy contract applies. |
| **[`CLEF3009`](../spec/diagnostics-catalog.md#CLEF3009)** | 0178 | `diag.CCS8567` | `rule.named-tensor.stride-agreement` | Two sections disagree on the logical axis signature, physical stride permutation, or padding of a BAREWire axis-carrying buffer descriptor. |

## 6.9 Geometric algebra, basis, frame, and grade discipline (`sec.types.geometric-algebra`)

### Grammar
```ebnf
basis-metric := '(' '+' ')' | '(' '-' ')' | '(' '0' ')'
basis-defn := 'basis' access? ident ( ',' ident )* ( ':' measure )? basis-metric?
signed-basis := ( '+' | '-' )? long-ident
frame-defn := 'frame' access? ident '=' '(' signed-basis ( ',' signed-basis )* ')'
algebra-defn := 'algebra' access? ident '=' basis-defn+
```

### Vocabulary

| Anchor | Set | Term | Key | Definition |
|---|---:|---|---|---|
| [[6.9.2/1]](../spec/06-types.md#term.parity) | 0174 | **parity** | `term.parity` | The compiler-supplied `Z_2` torsion generator (`parity * parity = 1`) in the torsion sub-sort of measure, tracking the exact even/odd grade parity of a multivector and erased at run time. |
| [[6.9.3/1]](../spec/06-types.md#term.blade-support) | 0174 | **blade support** | `term.blade-support` | The compile-time `2^n`-bit `QF_BV` coeffect on the Program Hypergraph giving a sound over-approximation of the basis blades at which a multivector may have a non-zero coefficient. |
| [[6.9.4/1]](../spec/06-types.md#term.frame-transform) | 0204 | **frame transform** | `term.frame-transform` | A groupoid value `Transform<'From -> 'To>` mapping geometric objects from source frame `'From` to target frame `'To` where the frames are not related by a signed axis permutation. |
| [[6.9.5/1]](../spec/06-types.md#term.tensor-symmetry) | 0204 | **tensor symmetry** | `term.tensor-symmetry` | A Tier-2 `QF_BV` coeffect `(beta, ~)` over a static-basis rank-2 tensor (`k <= 8`) recording its non-zero element support mask `beta` and structural equivalence relation `~` (`Diagonal`, `Symmetric`, `Antisymmetric`, `UpperTriangular`, or `LowerTriangular`) so the tensor lowers to `\|beta / ~\|` canonical packed slots. |

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[6.9.2/2]](../spec/06-types.md#rule.parity.exact-torsion) | 0174 | `rule.parity.exact-torsion` | program | **SHALL NOT** | [`CLEF3039`](../spec/diagnostics-catalog.md#CLEF3039) | A program SHALL NOT violate an exact parity equation between multivectors (where `parity * parity` equals `1`), and parity is erased at run time with other measures. |
| [[6.9.3/2]](../spec/06-types.md#rule.blade-support.packed-and-sound) | 0174 | `rule.blade-support.packed-and-sound` | implementation | **SHALL** | — | For every multivector, the implementation SHALL compute a sound blade support coeffect on the Program Hypergraph outside Hindley-Milner generalization and lower the multivector to exactly `\|beta\|` packed components rather than a dense `2^n` or grade-padded layout. |
| [[6.9.3/3]](../spec/06-types.md#rule.blade-support.containment) | 0174 | `rule.blade-support.containment` | program | **SHALL NOT** | [`CLEF3040`](../spec/diagnostics-catalog.md#CLEF3040) | A program SHALL NOT supply a multivector whose inferred blade support exceeds the blade support required at an elaboration boundary. |
| [[6.9.3/4]](../spec/06-types.md#rule.blade-support.no-negative-grade) | 0174 | `rule.blade-support.no-negative-grade` | program | **SHALL NOT** | [`CLEF3041`](../spec/diagnostics-catalog.md#CLEF3041) | A program SHALL NOT leave an uncancelled formal negative grade at the elaboration boundary of a blade support constraint. |
| [[6.9.3/5]](../spec/06-types.md#rule.blade-support.unresolvable-refused) | 0174 | `rule.blade-support.unresolvable-refused` | program | **SHALL NOT** | [`CLEF3042`](../spec/diagnostics-catalog.md#CLEF3042) | A program SHALL NOT leave a multivector with an unresolvable blade support at elaboration; the implementation does not fall back to the full `2^n` support. |
| [[6.9.6/1]](../spec/06-types.md#rule.basis-frame.metric-required) | 0174 | `rule.basis-frame.metric-required` | program | **SHALL NOT** | [`CLEF3037`](../spec/diagnostics-catalog.md#CLEF3037) | A program SHALL NOT declare a basis generator inside an `algebra` without specifying its metric signature `(+)`, `(-)`, or `(0)`. |
| [[6.9.6/2]](../spec/06-types.md#rule.basis-frame.no-duplicates) | 0174 | `rule.basis-frame.no-duplicates` | program | **SHALL NOT** | [`CLEF3033`](../spec/diagnostics-catalog.md#CLEF3033) | A program SHALL NOT name the same basis generator more than once in a single frame or `algebra` declaration. |
| [[6.9.6/3]](../spec/06-types.md#rule.basis-frame.sort-mismatch) | 0174 | `rule.basis-frame.sort-mismatch` | program | **SHALL NOT** | [`CLEF3038`](../spec/diagnostics-catalog.md#CLEF3038) | A program SHALL NOT supply an identifier outside the basis sort or frame sort where a `basis` or `frame` identity is required. |
| [[6.9.6/4]](../spec/06-types.md#rule.basis-frame.nominal-identity) | 0174 | `rule.basis-frame.nominal-identity` | program | **SHALL NOT** | [`CLEF3032`](../spec/diagnostics-catalog.md#CLEF3032) | A program SHALL NOT unify types carrying distinct nominal frame or `algebra` identities. |
| [[6.9.3/6]](../spec/06-types.md#rule.algebra.blade-dimension) | 0174 | `rule.algebra.blade-dimension` | program | **SHALL NOT** | [`CLEF3036`](../spec/diagnostics-catalog.md#CLEF3036) | A program SHALL NOT add or assign dimensioned multivectors whose shared blades in their blade support carry incompatible derived dimensions. |
| [[6.9.6/5]](../spec/06-types.md#rule.frame.reorient-reorientable) | 0174 | `rule.frame.reorient-reorientable` | program | **SHALL NOT** | [`CLEF3034`](../spec/diagnostics-catalog.md#CLEF3034) | A program SHALL NOT apply `Frame.reorient` or `Frame.reflect` between frames that do not span the same set of basis generators or where either frame is abstract. |
| [[6.9.6/6]](../spec/06-types.md#rule.frame.reorient-proper) | 0174 | `rule.frame.reorient-proper` | program | **SHALL NOT** | [`CLEF3035`](../spec/diagnostics-catalog.md#CLEF3035) | A program SHALL NOT apply `Frame.reorient` between frames whose synthesized signed permutation has determinant `-1` (requiring `Frame.reflect`), and valid reorientations and reflections lower to zero-FLOP component permutations and sign negations. |
| [[6.9.3/7]](../spec/06-types.md#rule.grade-discipline.separate-queries) | 0174 | `rule.grade-discipline.separate-queries` | implementation | **SHALL NOT** | — | The implementation SHALL NOT combine nominal identity (`QF_UF`), blade support (`QF_BV`), and parity or per-blade dimension (`QF_LIA`) constraints into a single solver query. |
| [[6.9.4/2]](../spec/06-types.md#rule.transform.groupoid-composition) | 0204 | `rule.transform.groupoid-composition` | program | **SHALL NOT** | [`CLEF3032`](../spec/diagnostics-catalog.md#CLEF3032) | A program SHALL NOT compose two frame transforms `Transform<'B -> 'C>` and `Transform<'A -> 'B>` whose intermediate frames disagree; composition is non-commutative and an endomorphism `Transform<'F -> 'F>` is never collapsed to `1`. |
| [[6.9.4/3]](../spec/06-types.md#rule.transform.reorient-fusion) | 0204 | `rule.transform.reorient-fusion` | implementation | **MAY** | — | The implementation MAY fuse a `Frame.reorient` adjacent to `Transform.apply` on a frame transform by permuting and negating rows or columns at zero runtime cost. |
| [[6.9.5/2]](../spec/06-types.md#rule.tensor-symmetry.scope-and-ceiling) | 0204 | `rule.tensor-symmetry.scope-and-ceiling` | program | **SHALL NOT** | [`CLEF3046`](../spec/diagnostics-catalog.md#CLEF3046) | A program SHALL NOT request compiler element-level `QF_BV` tensor symmetry packing on a static basis with dimension `k > 8` (`K > 64`), and large or runtime-extent `N x N` matrices remain outside compiler element-level packing. |
| [[6.9.5/3]](../spec/06-types.md#rule.tensor-symmetry.requirement-established) | 0204 | `rule.tensor-symmetry.requirement-established` | program | **SHALL NOT** | [`CLEF3043`](../spec/diagnostics-catalog.md#CLEF3043) | A program SHALL NOT declare a static-basis tensor symmetry requirement (`Symmetric`, `Diagonal`, `Antisymmetric`, `UpperTriangular`, or `LowerTriangular`) that is not established by the inferred `(beta, ~)` coeffect at elaboration. |
| [[6.9.5/4]](../spec/06-types.md#rule.tensor-symmetry.packed-and-fail-closed) | 0204 | `rule.tensor-symmetry.packed-and-fail-closed` | program | **SHALL NOT** | [`CLEF3044`](../spec/diagnostics-catalog.md#CLEF3044) | A program SHALL NOT rely on a static-basis rank-2 tensor symmetry expression whose element-support mask cannot be bounded statically; the compiler lowers every settled tensor to exactly `\|beta / ~\|` canonical slots and never falls back silently to a dense `k^2` layout. |
| [[6.9.5/5]](../spec/06-types.md#rule.tensor-symmetry.immutable-packed) | 0204 | `rule.tensor-symmetry.immutable-packed` | program | **SHALL NOT** | [`CLEF3045`](../spec/diagnostics-catalog.md#CLEF3045) | A program SHALL NOT perform a single-cell mutation on a packed tensor symmetry value that would break its equivalence invariant (such as `S[i, j] <- v` with `i <> j`). |
| [[6.9.5/6]](../spec/06-types.md#rule.tensor-symmetry.per-slot-dimension) | 0204 | `rule.tensor-symmetry.per-slot-dimension` | program | **SHALL NOT** | [`CLEF3047`](../spec/diagnostics-catalog.md#CLEF3047) | A program SHALL NOT add or contract heterogeneous-basis static tensors whose per-slot dimensions disagree, checked in a `QF_LIA` query independent of `QF_BV` tensor symmetry settlement. |

### Diagnostics Index

| Code | Set | Key | Raised By | Meaning |
|---|---:|---|---|---|
| **[`CLEF3039`](../spec/diagnostics-catalog.md#CLEF3039)** | 0174 | `diag.CLEF9620` | `rule.parity.exact-torsion` | An exact parity constraint is violated between multivector operands. |
| **[`CLEF3040`](../spec/diagnostics-catalog.md#CLEF3040)** | 0174 | `diag.CLEF9621` | `rule.blade-support.containment` | A required blade support is not contained in the inferred blade support at elaboration. |
| **[`CLEF3041`](../spec/diagnostics-catalog.md#CLEF3041)** | 0174 | `diag.CLEF9622` | `rule.blade-support.no-negative-grade` | A formal negative grade fails to cancel before elaboration completes. |
| **[`CLEF3042`](../spec/diagnostics-catalog.md#CLEF3042)** | 0174 | `diag.CLEF9624` | `rule.blade-support.unresolvable-refused` | The blade support of a multivector cannot be bounded statically and requires an annotation. |
| **[`CLEF3032`](../spec/diagnostics-catalog.md#CLEF3032)** | 0174 | `diag.CCS8540` | `rule.basis-frame.nominal-identity`, `rule.transform.groupoid-composition` | Two distinct nominal coordinate frames or algebras are required to unify. |
| **[`CLEF3033`](../spec/diagnostics-catalog.md#CLEF3033)** | 0174 | `diag.CCS8541` | `rule.basis-frame.no-duplicates` | A `frame` or `algebra` declaration names the same `basis` generator more than once. |
| **[`CLEF3034`](../spec/diagnostics-catalog.md#CLEF3034)** | 0174 | `diag.CCS8542` | `rule.frame.reorient-reorientable` | `Frame.reorient` or `Frame.reflect` is applied between frames that are not reorientable or where either frame is abstract. |
| **[`CLEF3035`](../spec/diagnostics-catalog.md#CLEF3035)** | 0174 | `diag.CCS8543` | `rule.frame.reorient-proper` | `Frame.reorient` is applied between frames whose synthesized signed permutation has determinant `-1` (requiring `Frame.reflect`). |
| **[`CLEF3036`](../spec/diagnostics-catalog.md#CLEF3036)** | 0174 | `diag.CCS8544` | `rule.algebra.blade-dimension` | A dimensioned multivector addition or assignment has incompatible effective blade dimensions. |
| **[`CLEF3037`](../spec/diagnostics-catalog.md#CLEF3037)** | 0174 | `diag.CCS8545` | `rule.basis-frame.metric-required` | A `basis` generator declared inside an `algebra` omits its metric signature `(+)`, `(-)`, or `(0)`. |
| **[`CLEF3038`](../spec/diagnostics-catalog.md#CLEF3038)** | 0174 | `diag.CCS8546` | `rule.basis-frame.sort-mismatch` | An argument supplied for a `Basis` or `Frame` parameter or `frame` list entry does not have the required sort. |
| **[`CLEF3043`](../spec/diagnostics-catalog.md#CLEF3043)** | 0204 | `diag.CCS8550` | `rule.tensor-symmetry.requirement-established` | A declared static-basis tensor symmetry or sparsity requirement is not established by the inferred `(beta, ~)` coeffect (`SymmetryRequirementNotEstablished`). |
| **[`CLEF3044`](../spec/diagnostics-catalog.md#CLEF3044)** | 0204 | `diag.CCS8551` | `rule.tensor-symmetry.packed-and-fail-closed` | The element-support mask of a static-basis rank-2 tensor cannot be bounded statically (`UnresolvableTensorSupport`). |
| **[`CLEF3045`](../spec/diagnostics-catalog.md#CLEF3045)** | 0204 | `diag.CCS8553` | `rule.tensor-symmetry.immutable-packed` | A program attempts a single-cell mutation that would violate a packed tensor symmetry invariant (`AsymmetricPackedMutationDisallowed`). |
| **[`CLEF3046`](../spec/diagnostics-catalog.md#CLEF3046)** | 0204 | `diag.CCS8554` | `rule.tensor-symmetry.scope-and-ceiling` | A program requests compiler element-level `QF_BV` tensor packing on a basis whose dimension exceeds `k <= 8` (`K <= 64`) (`StaticBasisCardinalityExceeded`). |
| **[`CLEF3047`](../spec/diagnostics-catalog.md#CLEF3047)** | 0204 | `diag.CCS8555` | `rule.tensor-symmetry.per-slot-dimension` | A per-slot dimension mismatch occurs in an operation on heterogeneous-basis static tensors (`IncompatibleBasisTensorDimensions`). |
