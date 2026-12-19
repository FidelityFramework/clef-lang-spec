---
title: "Clef Compiler Diagnostics Catalog"
weight: 990
category: Compiler
status: normative
description: "Unified Clef compiler diagnostics catalog (CLEF1001–CLEF7999) with active codes, legacy code history, and permanent retirement tombstones."
---

# Clef Compiler Diagnostics Catalog

> *Generated automatically from `spine/diagnostics-registry.json` on 2026-12-19. Active: **210** | Retired: **113**.*

## Band Allocation Summary

| Band | Range | Next Free | Active | Subsystem |
|---|---|---|---:|---|
| `program` | `CLEF1001`–`CLEF1999` | `CLEF1004` | 3 | Program Structure, Conformance, Operation Placement & Interactive |
| `lexical` | `CLEF2001`–`CLEF2999` | `CLEF2013` | 12 | Lexical Structure & Source Documentation |
| `types` | `CLEF3001`–`CLEF3999` | `CLEF3069` | 68 | Types, Numerics, Measures, Generics, Geometric Algebra & Axes |
| `expressions` | `CLEF4001`–`CLEF4999` | `CLEF4063` | 62 | Expressions, Inference, Patterns, Operators, Collections & CEs |
| `contracts` | `CLEF5001`–`CLEF5999` | `CLEF5007` | 6 | Erasable Contracts & Proof Obligations |
| `modules` | `CLEF6001`–`CLEF6999` | `CLEF6015` | 14 | Modules, Signatures, Attributes & Entry Points |
| `representation` | `CLEF7001`–`CLEF7999` | `CLEF7046` | 45 | Representation, Regions, Concurrency, Atomics, FFI, MMIO, JSIR & Durability |

## Active Diagnostics (210)

### Program Structure, Conformance, Operation Placement & Interactive (`program`)

| Code | Severity | Spine Key | Legacy Code(s) | Set | Summary |
|---|---|---|---|---:|---|
| <a id="CLEF1001"></a>`CLEF1001` | info | `diag.CCS0039` | `CCS0039` | 209 | A qualified name references a member that does not exist in an in-scope module (anchored on the missing member without cascading onto the module identifier). |
| <a id="CLEF1002"></a>`CLEF1002` | error | `diag.proof-view.vacuous` | — | 209 | A proof obligation discharged vacuously due to unsatisfiable premises, validity independent of premises, or ignoring declared participants. |
| <a id="CLEF1003"></a>`CLEF1003` | error | `diag.CCS8205` | `CCS8205` | 6 | The word size a project file declares conflicts with the platform description, or a proof exceeds it. |

### Lexical Structure & Source Documentation (`lexical`)

| Code | Severity | Spine Key | Legacy Code(s) | Set | Summary |
|---|---|---|---|---:|---|
| <a id="CLEF2001"></a>`CLEF2001` | error | `diag.lexical.directive-not-alone` | — | 21 | Something other than whitespace and one line comment is on the line of a conditional directive. |
| <a id="CLEF2002"></a>`CLEF2002` | warning | `diag.CCS8901` | `CCS8901` | 212 | A program references a declaration marked with `/// @experimental:`. |
| <a id="CLEF2003"></a>`CLEF2003` | warning | `diag.CCS8902` | `CCS8902` | 212 | A program references a declaration marked with `/// @deprecated:`. |
| <a id="CLEF2004"></a>`CLEF2004` | error | `diag.lexical.not-utf8` | — | 14 | A source file contains bytes that are not valid UTF-8. |
| <a id="CLEF2005"></a>`CLEF2005` | error | `diag.lexical.reserved-keyword` | — | 16 | A program uses a spelling that the grammar sets aside. |
| <a id="CLEF2006"></a>`CLEF2006` | error | `diag.CCS8018` | `CCS8018` | 17 | A numeric literal has a suffix. |
| <a id="CLEF2007"></a>`CLEF2007` | error | `diag.CCS0058` | `CCS0058` | 22 | A token is to the left of the offside limit and no offside context can be closed. |
| <a id="CLEF2008"></a>`CLEF2008` | error | `diag.lexical.octet-above-127` | — | 19 | An octet literal contains a character that does not fit in one octet. |
| <a id="CLEF2009"></a>`CLEF2009` | error | `diag.lexical.tab-character` | — | 18 | A source file uses a tab character where whitespace is expected. |
| <a id="CLEF2010"></a>`CLEF2010` | error | `diag.lexical.compilation-symbol-undeclared` | — | 221 | A compilation symbol tested in `#if` is neither a compiler-supplied built-in (`FIDELITY`, `COMPILED`), listed in `[compilation] known_defines`, nor defined via `[compilation] defines` or a command-line option. |
| <a id="CLEF2011"></a>`CLEF2011` | error | `diag.lexical.directive-unbalanced` | — | 221 | A `#if` directive has no matching `#endif` in the same file, has more than one `#else`, or a `#else` or `#endif` appears with no enclosing `#if`. |
| <a id="CLEF2012"></a>`CLEF2012` | error | `diag.directive.invalid-nowarn` | — | 236 | A `#nowarn` directive names an error-severity, unknown, or retired diagnostic code. |

### Types, Numerics, Measures, Generics, Geometric Algebra & Axes (`types`)

| Code | Severity | Spine Key | Legacy Code(s) | Set | Summary |
|---|---|---|---|---:|---|
| <a id="CLEF3001"></a>`CLEF3001` | error | `diag.CCS8045` | `CCS8045` | 26 | An argument has a sort different from the sort of the parameter it fills. |
| <a id="CLEF3002"></a>`CLEF3002` | error | `diag.CCS8560` | `CCS8560` | 178 | An axis identity mismatches, is absent from an operand, fails its sampling-dimension check, or a non-axis identifier appears in an `Axis` sort position. |
| <a id="CLEF3003"></a>`CLEF3003` | error | `diag.CCS8561` | `CCS8561` | 178 | A bare axis appears more than once in a tensor axis list without distinct role tags. |
| <a id="CLEF3004"></a>`CLEF3004` | error | `diag.CCS8562` | `CCS8562` | 178 | An element-wise tensor operation receives operands whose logical axis sets do not match (broadcasting must be explicit). |
| <a id="CLEF3005"></a>`CLEF3005` | error | `diag.CCS8563` | `CCS8563` | 178 | A required shared-extent relation between matching tensor axes cannot be proved under the static-proof policy. |
| <a id="CLEF3006"></a>`CLEF3006` | error | `diag.CCS8564` | `CCS8564` | 178 | A `Tensor.flatten` or `Tensor.unflatten` reshape multiplies two symbolic runtime extents, leaving linear `QF_LIA` reasoning. |
| <a id="CLEF3007"></a>`CLEF3007` | error | `diag.CCS8565` | `CCS8565` | 178 | A hardware-axis or innermost-axis layout pin conflicts with another pin or with the target platform's capabilities. |
| <a id="CLEF3008"></a>`CLEF3008` | error | `diag.CCS8566` | `CCS8566` | 178 | A tensor operation requires a physical memory copy where a zero-copy contract applies. |
| <a id="CLEF3009"></a>`CLEF3009` | error | `diag.CCS8567` | `CCS8567` | 178 | Two sections disagree on the logical axis signature, physical stride permutation, or padding of a BAREWire axis-carrying buffer descriptor. |
| <a id="CLEF3010"></a>`CLEF3010` | error | `diag.type-abbreviation.cyclic` | — | 28 | Replacing a type abbreviation by the type it abbreviates never ends. |
| <a id="CLEF3011"></a>`CLEF3011` | error | `diag.type-abbreviation.unused-parameter` | — | 28 | A type abbreviation declares a generic parameter that the abbreviated type does not use and no constraint on the abbreviation uses. |
| <a id="CLEF3012"></a>`CLEF3012` | error | `diag.CCS0041` | `CCS0041` | 74 | `UnknownTrait`: a name written as a type trait is not the name of one. |
| <a id="CLEF3013"></a>`CLEF3013` | error | `diag.struct.cyclic-by-value` | — | 139 | A type definition with the `struct` trait contains itself by value, directly or through tuples or other `struct` types. |
| <a id="CLEF3014"></a>`CLEF3014` | error | `diag.struct.wrong-kind` | — | 139 | The `struct` trait is written on a type definition that is neither a record definition nor a union definition. |
| <a id="CLEF3015"></a>`CLEF3015` | error | `diag.no-copy.requires-struct` | — | 142 | The `noCopy` trait is written on a type definition that does not have the `struct` trait. |
| <a id="CLEF3016"></a>`CLEF3016` | error | `diag.member.clashes-with-field-or-case` | — | 146 | A member has the same name as a field or case of its type definition. |
| <a id="CLEF3017"></a>`CLEF3017` | error | `diag.member.duplicate-name` | — | 146 | One type definition declares two members with the same name. |
| <a id="CLEF3018"></a>`CLEF3018` | error | `diag.struct-of-arrays.invalid-shape` | — | 154 | The `structOfArrays` trait is written on a type definition that is not a record of two or more immutable view or array column fields. |
| <a id="CLEF3019"></a>`CLEF3019` | error | `diag.field-modifier.invalid-offset` | — | 155 | An `offset(n)` field modifier is written outside a `struct(layout = Explicit)` record or with a negative or non-constant offset. |
| <a id="CLEF3020"></a>`CLEF3020` | error | `diag.field-modifier.volatile-requires-mutable` | — | 155 | The `volatile` modifier is written on a field that is not `mutable`. |
| <a id="CLEF3021"></a>`CLEF3021` | error | `diag.type-extension.abbreviation` | — | 169 | A type extension names a type abbreviation rather than a record, union, or enumeration definition. |
| <a id="CLEF3022"></a>`CLEF3022` | error | `diag.type-extension.fields-not-allowed` | — | 169 | A type extension attempts to add fields or union cases rather than members. |
| <a id="CLEF3023"></a>`CLEF3023` | error | `diag.CCS8004` | `CCS8004` | 26 | A named type has a number of arguments different from the number of parameters of its type definition. |
| <a id="CLEF3024"></a>`CLEF3024` | error | `diag.CCS8706` | `CCS8706` | 26 | A name written where a type is required is the name of no type definition. |
| <a id="CLEF3025"></a>`CLEF3025` | error | `diag.CCS8501` | `CCS8501` | 27 | A closed set of types is written where a type is required. |
| <a id="CLEF3026"></a>`CLEF3026` | error | `diag.CCS8502` | `CCS8502` | 27 | No member of a closed set is the type supplied. |
| <a id="CLEF3027"></a>`CLEF3027` | error | `diag.generic-parameter.constraint-not-written` | — | 120 | A definition that lists its generic parameters needs, for one of them, a constraint that the list does not write. |
| <a id="CLEF3028"></a>`CLEF3028` | error | `diag.generic-parameter.not-listed` | — | 120 | A definition that lists its generic parameters would have one that the list leaves out. |
| <a id="CLEF3029"></a>`CLEF3029` | error | `diag.generic-parameter.value-not-pure` | — | 135 | A definition with no parameters lists generic parameters, and its defining expression is neither pure nor a function expression. |
| <a id="CLEF3030"></a>`CLEF3030` | error | `diag.member-constraint.not-met` | — | 153 | A type supplied for a generic parameter, or a member of its closed-set constraint, does not declare the member required by its member constraint. |
| <a id="CLEF3031"></a>`CLEF3031` | error | `diag.CCS8510` | `CCS8510` | 166 | A carried law attached to a closed-set constraint failed or could not be proved for one or more members of the closed set. |
| <a id="CLEF3032"></a>`CLEF3032` | error | `diag.CCS8540` | `CCS8540` | 174 | Two distinct nominal coordinate frames or algebras are required to unify. |
| <a id="CLEF3033"></a>`CLEF3033` | error | `diag.CCS8541` | `CCS8541` | 174 | A `frame` or `algebra` declaration names the same `basis` generator more than once. |
| <a id="CLEF3034"></a>`CLEF3034` | error | `diag.CCS8542` | `CCS8542` | 174 | `Frame.reorient` or `Frame.reflect` is applied between frames that are not reorientable or where either frame is abstract. |
| <a id="CLEF3035"></a>`CLEF3035` | error | `diag.CCS8543` | `CCS8543` | 174 | `Frame.reorient` is applied between frames whose synthesized signed permutation has determinant `-1` (requiring `Frame.reflect`). |
| <a id="CLEF3036"></a>`CLEF3036` | error | `diag.CCS8544` | `CCS8544` | 174 | A dimensioned multivector addition or assignment has incompatible effective blade dimensions. |
| <a id="CLEF3037"></a>`CLEF3037` | error | `diag.CCS8545` | `CCS8545` | 174 | A `basis` generator declared inside an `algebra` omits its metric signature `(+)`, `(-)`, or `(0)`. |
| <a id="CLEF3038"></a>`CLEF3038` | error | `diag.CCS8546` | `CCS8546` | 174 | An argument supplied for a `Basis` or `Frame` parameter or `frame` list entry does not have the required sort. |
| <a id="CLEF3039"></a>`CLEF3039` | error | `diag.CLEF9620` | `CLEF9620` | 174 | An exact parity constraint is violated between multivector operands. |
| <a id="CLEF3040"></a>`CLEF3040` | error | `diag.CLEF9621` | `CLEF9621` | 174 | A required blade support is not contained in the inferred blade support at elaboration. |
| <a id="CLEF3041"></a>`CLEF3041` | error | `diag.CLEF9622` | `CLEF9622` | 174 | A formal negative grade fails to cancel before elaboration completes. |
| <a id="CLEF3042"></a>`CLEF3042` | error | `diag.CLEF9624` | `CLEF9624` | 174 | The blade support of a multivector cannot be bounded statically and requires an annotation. |
| <a id="CLEF3043"></a>`CLEF3043` | error | `diag.CCS8550` | `CCS8550` | 204 | A declared static-basis tensor symmetry or sparsity requirement is not established by the inferred `(beta, ~)` coeffect (`SymmetryRequirementNotEstablished`). |
| <a id="CLEF3044"></a>`CLEF3044` | error | `diag.CCS8551` | `CCS8551` | 204 | The element-support mask of a static-basis rank-2 tensor cannot be bounded statically (`UnresolvableTensorSupport`). |
| <a id="CLEF3045"></a>`CLEF3045` | error | `diag.CCS8553` | `CCS8553` | 204 | A program attempts a single-cell mutation that would violate a packed tensor symmetry invariant (`AsymmetricPackedMutationDisallowed`). |
| <a id="CLEF3046"></a>`CLEF3046` | error | `diag.CCS8554` | `CCS8554` | 204 | A program requests compiler element-level `QF_BV` tensor packing on a basis whose dimension exceeds `k <= 8` (`K <= 64`) (`StaticBasisCardinalityExceeded`). |
| <a id="CLEF3047"></a>`CLEF3047` | error | `diag.CCS8555` | `CCS8555` | 204 | A per-slot dimension mismatch occurs in an operation on heterogeneous-basis static tensors (`IncompatibleBasisTensorDimensions`). |
| <a id="CLEF3048"></a>`CLEF3048` | error | `diag.CCS8005` | `CCS8005` | 165 | Unification requires a type variable to equal a type that contains that same type variable (an infinite type). |
| <a id="CLEF3049"></a>`CLEF3049` | error | `diag.CCS8003` | `CCS8003` | 24 | Two types that are required to be the same are not. |
| <a id="CLEF3050"></a>`CLEF3050` | error | `diag.CCS8040` | `CCS8040` | 24 | Two measures that are required to be the same are not. |
| <a id="CLEF3051"></a>`CLEF3051` | error | `diag.measure.exponent-zero-denominator` | — | 125 | An exponent of a measure is written as a fraction whose lower number is zero. |
| <a id="CLEF3052"></a>`CLEF3052` | error | `diag.measure.cyclic-abbreviation` | — | 127 | A measure abbreviation leads back to itself. |
| <a id="CLEF3053"></a>`CLEF3053` | error | `diag.measure.not-in-scope` | — | 127 | A measure has in it a name that no measure definition in scope defines. |
| <a id="CLEF3054"></a>`CLEF3054` | error | `diag.CCS8051` | `CCS8051` | 128 | A measure definition writes a dimension that the measure it is defined as does not have. |
| <a id="CLEF3055"></a>`CLEF3055` | error | `diag.dimension.not-in-scope` | — | 128 | A dimension has in it a name that no dimension definition in scope defines. |
| <a id="CLEF3056"></a>`CLEF3056` | error | `diag.measure.dimension-bound` | — | 128 | A measure supplied for a generic parameter does not have the dimension that the parameter is bounded by. |
| <a id="CLEF3057"></a>`CLEF3057` | error | `diag.CCS8053` | `CCS8053` | 129 | A measure conversion is between two measures of one dimension that no ratio is defined between. |
| <a id="CLEF3058"></a>`CLEF3058` | error | `diag.CCS8054` | `CCS8054` | 129 | A measure conversion of an integer has a ratio that is not a whole number. |
| <a id="CLEF3059"></a>`CLEF3059` | error | `diag.CCS8052` | `CCS8052` | 131 | Scaled measures are defined in a circle, and their scales do not agree. |
| <a id="CLEF3060"></a>`CLEF3060` | error | `diag.CCS8055` | `CCS8055` | 131 | The scale of a scaled measure is zero, or divides by zero. |
| <a id="CLEF3061"></a>`CLEF3061` | error | `diag.measure-definition.circle-needs-dimension` | — | 131 | A scaled measure whose definition leads back to it does not write its dimension. |
| <a id="CLEF3062"></a>`CLEF3062` | error | `diag.measure-conversion.unbound-measures` | — | 133 | A measure conversion has two or more measure variables with no dimension bound. |
| <a id="CLEF3063"></a>`CLEF3063` | error | `diag.dimension.cyclic-abbreviation` | — | 165 | A dimension abbreviation leads back to itself. |
| <a id="CLEF3064"></a>`CLEF3064` | error | `diag.CCS8012` | `CCS8012` | 170 | A fixed representation boundary or available target representations cannot cover the analyzed range enclosure of a numeric expression. |
| <a id="CLEF3065"></a>`CLEF3065` | error | `diag.integer.range-unbounded` | — | 170 | A reachable integer value has no bounded range enclosure when its concrete representation is committed. |
| <a id="CLEF3066"></a>`CLEF3066` | error | `diag.CCS8014` | `CCS8014` | 171 | Informational witness reporting that a fixed boundary declaration covers the analyzed range enclosure of a real expression but achieves worse accuracy than another real representation permitted by the compilation target. |
| <a id="CLEF3067"></a>`CLEF3067` | error | `diag.real.unobservable-range` | — | 171 | A reachable real value (bare or dimensioned) has no observable bounded range enclosure when its concrete representation is committed. |
| <a id="CLEF3068"></a>`CLEF3068` | error | `diag.rounding.unavailable` | — | 171 | A required rounding discipline is classified as unavailable by the compilation target. |

### Expressions, Inference, Patterns, Operators, Collections & CEs (`expressions`)

| Code | Severity | Spine Key | Legacy Code(s) | Set | Summary |
|---|---|---|---|---:|---|
| <a id="CLEF4001"></a>`CLEF4001` | error | `diag.CCS8505` | `CCS8505` | 150 | An arm of a type match attempts to unify an unsolved inference variable allocated outside the type match. |
| <a id="CLEF4002"></a>`CLEF4002` | error | `diag.CCS8506` | `CCS8506` | 150 | A type match whose arm result types depend on the matched type parameter lacks an explicit expected or return type annotation. |
| <a id="CLEF4003"></a>`CLEF4003` | error | `diag.CCS8507` | `CCS8507` | 150 | A type match does not cover every member of the scrutinee's closed-set constraint. |
| <a id="CLEF4004"></a>`CLEF4004` | error | `diag.CCS8508` | `CCS8508` | 150 | An arm of a type match is unreachable because every member it could match is already covered by earlier arms. |
| <a id="CLEF4005"></a>`CLEF4005` | error | `diag.CCS8509` | `CCS8509` | 150 | Two overlapping arms of a type match are misordered or not proved equivalent on their incomparable overlap. |
| <a id="CLEF4006"></a>`CLEF4006` | error | `diag.CCS8512` | `CCS8512` | 150 | The scrutinee of a type match is not an in-scope generic parameter carrying a closed-set constraint. |
| <a id="CLEF4007"></a>`CLEF4007` | error | `diag.CCS8503` | `CCS8503` | 166 | A type match attempts to branch on an unobservable coeffect (such as numeric width, placement, or access kind) or uses an impure or runtime-dependent `when` guard. |
| <a id="CLEF4008"></a>`CLEF4008` | error | `diag.comparison.not-comparable` | — | 48 | A comparison is applied to operands of a type that has none. |
| <a id="CLEF4009"></a>`CLEF4009` | error | `diag.comparison-traits.invalid-combination` | — | 152 | A type definition combines equality or comparison traits in a contradictory or incomplete way. |
| <a id="CLEF4010"></a>`CLEF4010` | error | `diag.custom-comparison.missing-member` | — | 152 | A type definition with `customEquality` or `customComparison` does not declare the required `static member (=)` or `static member CompareTo` with the required signature. |
| <a id="CLEF4011"></a>`CLEF4011` | error | `diag.CCS8470` | `CCS8470` | 164 | A sibling `and!` arm writes to outer mutable storage that another sibling `and!` arm reads or writes. |
| <a id="CLEF4012"></a>`CLEF4012` | error | `diag.CCS8490` | `CCS8490` | 164 | A computation expression builder has no matching overload or `Source` lift for the inferred operand type. |
| <a id="CLEF4013"></a>`CLEF4013` | error | `diag.CCS8492` | `CCS8492` | 164 | A computation expression builder expression does not resolve to a valid module or record builder. |
| <a id="CLEF4014"></a>`CLEF4014` | error | `diag.CCS8493` | `CCS8493` | 164 | Two or more equally specific builder overloads match a computation expression operation. |
| <a id="CLEF4015"></a>`CLEF4015` | error | `diag.literal-definition.not-constant` | — | 87 | The defining expression of a literal definition is not a literal, an enumeration constant, the name of a literal definition or a constant expression over such names, or it has no value. |
| <a id="CLEF4016"></a>`CLEF4016` | error | `diag.use.escapes-scope` | — | 144 | A name bound by `use` escapes the body of the `use` binding, outliving its disposal. |
| <a id="CLEF4017"></a>`CLEF4017` | error | `diag.use.not-disposable` | — | 144 | The defining expression of a `use` binding has a type with no statically known disposal cleanup. |
| <a id="CLEF4018"></a>`CLEF4018` | error | `diag.sequential.value-dropped` | — | 31 | The first part of a sequential expression, or the body of a loop, has a type other than the unit type, so its value would be dropped. |
| <a id="CLEF4019"></a>`CLEF4019` | error | `diag.enumeration.constant-twice` | — | 57 | Two constants of one enumeration have the same name. |
| <a id="CLEF4020"></a>`CLEF4020` | error | `diag.enumeration.constant-value` | — | 57 | A constant of an enumeration is given something that is not a constant expression over the constants written before it and literal definitions (sets 77 and 88) or a character literal, or the constants of one enumeration are not all given the same of the two. |
| <a id="CLEF4021"></a>`CLEF4021` | error | `diag.enumeration.constant-not-computable` | — | 77 | The header function at the position of a constant, or the constant expression written for a constant, has no value. |
| <a id="CLEF4022"></a>`CLEF4022` | error | `diag.enumeration.constant-without-value` | — | 77 | A constant of an enumeration is written with no value where nothing gives it one: the enumeration has no header function, or a constant before it has a value. |
| <a id="CLEF4023"></a>`CLEF4023` | error | `diag.enumeration.header-form` | — | 77 | The header function of an enumeration is not `fun i -> e` with one name and a constant expression that names nothing but that name and literal definitions. |
| <a id="CLEF4024"></a>`CLEF4024` | error | `diag.CCS8513` | `CCS8513` | 121 | A recursive function is used, within its own definition, at a type that grows at each use. |
| <a id="CLEF4025"></a>`CLEF4025` | error | `diag.type-application.argument-count` | — | 122 | A type application has a number of arguments different from the number of generic parameters its definition lists. |
| <a id="CLEF4026"></a>`CLEF4026` | error | `diag.type-application.no-list` | — | 122 | Type arguments are written on a name whose definition lists no generic parameters. |
| <a id="CLEF4027"></a>`CLEF4027` | error | `diag.inline.recursive` | — | 137 | A recursive definition is written with `inline`. |
| <a id="CLEF4028"></a>`CLEF4028` | error | `diag.while-bang.outside-ce` | — | 147 | A `while!` loop is written outside a computation expression. |
| <a id="CLEF4029"></a>`CLEF4029` | error | `diag.CCS8020` | `CCS8020` | 55 | Something is stored where storing is not permitted. |
| <a id="CLEF4030"></a>`CLEF4030` | error | `diag.CCS8021` | `CCS8021` | 145 | A read is performed on storage, a reference, or a view whose access kind does not permit reading. |
| <a id="CLEF4031"></a>`CLEF4031` | error | `diag.CCS8022` | `CCS8022` | 145 | A permission conversion attempts to widen an access kind or switch between `ReadOnly` and `WriteOnly`. |
| <a id="CLEF4032"></a>`CLEF4032` | error | `diag.power.measure-needs-constant` | — | 98 | The base of a power has a measure other than `1`, and its exponent is not one whose value is known when the program is compiled. |
| <a id="CLEF4033"></a>`CLEF4033` | error | `diag.operator-definition.first-character` | — | 100 | An operator definition names an operator that does not begin with `*`, `/`, `%`, `+`, `-`, `^`, `=`, `<`, `>`, `\|` or `&`. |
| <a id="CLEF4034"></a>`CLEF4034` | error | `diag.operator-definition.language-operator` | — | 100 | An operator definition names an operator that the language defines. |
| <a id="CLEF4035"></a>`CLEF4035` | error | `diag.power.measure-exponent-no-value` | — | 134 | The exponent of a power on a base with a measure other than `1` is a constant expression that has no value. |
| <a id="CLEF4036"></a>`CLEF4036` | error | `diag.real-constant.no-value` | — | 134 | A real constant expression has no value on the real numbers. |
| <a id="CLEF4037"></a>`CLEF4037` | error | `diag.operator-member.ambiguous` | — | 151 | Both operand types of a binary operator define a matching static member for that operator. |
| <a id="CLEF4038"></a>`CLEF4038` | error | `diag.operator-member.excluded` | — | 151 | A type definition declares a static member for a language operator that cannot be defined as an operator member. |
| <a id="CLEF4039"></a>`CLEF4039` | error | `diag.pattern.names` | — | 42 | A pattern binds one name twice, or the alternatives of an or pattern do not bind the same names. |
| <a id="CLEF4040"></a>`CLEF4040` | error | `diag.pattern.refutable` | — | 42 | A pattern that some value does not match is written where there is no other arm. |
| <a id="CLEF4041"></a>`CLEF4041` | error | `diag.active-pattern.multi-case-partial` | — | 141 | An active pattern defines more than one case and also ends with `_`. |
| <a id="CLEF4042"></a>`CLEF4042` | error | `diag.active-pattern.not-pure` | — | 141 | The body of an active pattern function is not pure. |
| <a id="CLEF4043"></a>`CLEF4043` | error | `diag.pattern.attribute-not-allowed` | — | 189 | An attribute (`[<Attr>]`) is attached to a pattern outside a function or extern parameter position. |
| <a id="CLEF4044"></a>`CLEF4044` | error | `diag.CCS8702` | `CCS8702` | 51 | A field is named that no record definition in scope has. |
| <a id="CLEF4045"></a>`CLEF4045` | error | `diag.CCS8703` | `CCS8703` | 51 | No one record definition in scope has every field named. |
| <a id="CLEF4046"></a>`CLEF4046` | error | `diag.CCS8705` | `CCS8705` | 51 | A record expression leaves out a field of its record type. |
| <a id="CLEF4047"></a>`CLEF4047` | error | `diag.record.field-twice` | — | 51 | One field name is written twice in a record definition, a record expression or a record pattern. |
| <a id="CLEF4048"></a>`CLEF4048` | error | `diag.record.no-such-field` | — | 51 | A field is named that the type it is asked of does not have, or that type is not a record type. |
| <a id="CLEF4049"></a>`CLEF4049` | error | `diag.no-copy.implicit-copy` | — | 142 | A value of a type with the `noCopy` trait is implicitly copied by binding, passing, capturing, or placing it as an element. |
| <a id="CLEF4050"></a>`CLEF4050` | error | `diag.CCS8009` | `CCS8009` | 46 | A name is used where nothing gives it a meaning. |
| <a id="CLEF4051"></a>`CLEF4051` | error | `diag.yield.outside-sequence-expression` | — | 90 | A yield expression is written where no sequence expression encloses it. |
| <a id="CLEF4052"></a>`CLEF4052` | error | `diag.interpolated-string.hole-type` | — | 79 | A hole of an interpolated string has a type other than `string`, `char`, `bool` or a numeric type. |
| <a id="CLEF4053"></a>`CLEF4053` | error | `diag.union.case-count` | — | 53 | A case is written with a number of arguments, or of patterns, different from the number of its fields. |
| <a id="CLEF4054"></a>`CLEF4054` | error | `diag.union.case-not-uppercase` | — | 53 | The name of a case begins with a character that is not an uppercase letter. |
| <a id="CLEF4055"></a>`CLEF4055` | error | `diag.union.case-twice` | — | 53 | Two cases of one union definition have the same name. |
| <a id="CLEF4056"></a>`CLEF4056` | error | `diag.union.field-twice` | — | 71 | A case pattern names one field twice. |
| <a id="CLEF4057"></a>`CLEF4057` | error | `diag.union.no-such-field` | — | 71 | A case pattern names a field that the case does not have. |
| <a id="CLEF4058"></a>`CLEF4058` | error | `diag.union.no-such-case` | — | 73 | A case is written after the name of a union type that has no case of that name. |
| <a id="CLEF4059"></a>`CLEF4059` | error | `diag.require-qualified-access.case-alone` | — | 74 | A pattern is the name alone of a case of a union that has the `requireQualifiedAccess` trait, on a value of that union. |
| <a id="CLEF4060"></a>`CLEF4060` | error | `diag.anonymous-copy-and-update.unknown-source` | — | 220 | Unification of a definition leaves the source expression of an anonymous copy-and-update expression as an unfixed type variable rather than a concrete record or anonymous record type. |
| <a id="CLEF4061"></a>`CLEF4061` | error | `diag.use.manual-dispose` | — | 224 | A program manually invokes `Dispose` on a resource owned by an enclosing `use` binding before deterministic scope exit. |
| <a id="CLEF4062"></a>`CLEF4062` | error | `diag.CCS8379` | `CCS8379` | 230 | A parallel reactor join's `combine` function lacks a discharged associativity law via `prove` and `Proof.equals`/`Proof.equalsPointwise`, or its port fractional permissions fail to rejoin to `1` in `QF_LRA`. |

### Erasable Contracts & Proof Obligations (`contracts`)

| Code | Severity | Spine Key | Legacy Code(s) | Set | Summary |
|---|---|---|---|---:|---|
| <a id="CLEF5001"></a>`CLEF5001` | error | `diag.CCS8485` | `CCS8485` | 11 | A name that exists only for contracts is used in a context that does not permit it. |
| <a id="CLEF5002"></a>`CLEF5002` | error | `diag.CCS8484` | `CCS8484` | 12 | A contract clause is written in a position that does not permit it. |
| <a id="CLEF5003"></a>`CLEF5003` | error | `diag.CCS8480` | `CCS8480` | 31 | An expression in a contract is not pure. |
| <a id="CLEF5004"></a>`CLEF5004` | error | `diag.CCS8481` | `CCS8481` | 32 | A partial operation in a contract is not proved to have operands it gives a value for. |
| <a id="CLEF5005"></a>`CLEF5005` | error | `diag.CCS8486` | `CCS8486` | 37 | A recursive function used in a contract has no `decreases` clause. |
| <a id="CLEF5006"></a>`CLEF5006` | error | `diag.CCS8489` | `CCS8489` | 159 | A type-attached invariant is written on a type definition that does not admit one (such as an enumeration or a type abbreviation). |

### Modules, Signatures, Attributes & Entry Points (`modules`)

| Code | Severity | Spine Key | Legacy Code(s) | Set | Summary |
|---|---|---|---|---:|---|
| <a id="CLEF6001"></a>`CLEF6001` | error | `diag.accessibility.less-accessible-type` | — | 161 | A declaration exposes a type that is less accessible than the declaration itself. |
| <a id="CLEF6002"></a>`CLEF6002` | error | `diag.accessibility.not-accessible` | — | 161 | A program refers to a declaration or member whose accessibility does not permit access from that location. |
| <a id="CLEF6003"></a>`CLEF6003` | error | `diag.CCS0040` | `CCS0040` | 211 | A program applies a moved or pruned F#/CLR attribute (`RemovedAttribute`), citing the native Clef surface where one exists. |
| <a id="CLEF6004"></a>`CLEF6004` | error | `diag.CCS8900` | `CCS8900` | 211 | A caller discards a return value marked `[<MustUse>]` without binding it or explicitly passing it to `ignore`. |
| <a id="CLEF6005"></a>`CLEF6005` | error | `diag.attribute.unknown` | — | 211 | User code applies an attribute outside the 14 recognized user-usable attributes, or applies one of the 3 `Clef.Core`-reserved prelude markers. |
| <a id="CLEF6006"></a>`CLEF6006` | error | `diag.module.duplicate-declaration` | — | 160 | Two declarations in the same module path define the same value, function, type, or nested module name. |
| <a id="CLEF6007"></a>`CLEF6007` | error | `diag.module.measure-or-dimension-position` | — | 160 | A `dimension` or `measure` definition appears outside module-level or signature declaration position. |
| <a id="CLEF6008"></a>`CLEF6008` | error | `diag.module.open-require-qualified` | — | 160 | An `open` import declaration names a module carrying the `requireQualifiedAccess` module trait. |
| <a id="CLEF6009"></a>`CLEF6009` | error | `diag.module.unresolved-type-variable` | — | 163 | A non-generalizable module-level `let` binding leaves a type or measure variable unfixed after checking the enclosing module. |
| <a id="CLEF6010"></a>`CLEF6010` | error | `diag.entry-point.invalid` | — | 206 | A native executable declares more than one `[<EntryPoint>]` function, places `[<EntryPoint>]` outside the last declaration of the last source file, attaches it to a member, gives it an incompatible signature, or omits a `module` header on a file other than the last source file of an executable. |
| <a id="CLEF6011"></a>`CLEF6011` | error | `diag.entry-point.mode-conflict` | — | 206 | A program declares `[<EntryPoint>]` in a `library` or `--target jsir` module-export build where no single process entry point exists. |
| <a id="CLEF6012"></a>`CLEF6012` | error | `diag.CCS8460` | `CCS8460` | 162 | A module implementation does not conform to its module signature, or a client accesses a member not exported by the signature. |
| <a id="CLEF6013"></a>`CLEF6013` | error | `diag.CCS8461` | `CCS8461` | 162 | A client attempts to inspect or construct the hidden representation of an abstract type exposed through a module signature. |
| <a id="CLEF6014"></a>`CLEF6014` | error | `diag.inline-callback.non-parameter-position` | — | 238 | An `inline` function type annotation is written in a return type, stored record/union field, or other non-parameter position. |

### Representation, Regions, Concurrency, Atomics, FFI, MMIO, JSIR & Durability (`representation`)

| Code | Severity | Spine Key | Legacy Code(s) | Set | Summary |
|---|---|---|---|---:|---|
| <a id="CLEF7001"></a>`CLEF7001` | error | `diag.atomic.unsupported-representation` | — | 177 | The settled representation or alignment of the target cell's type cannot be accessed atomically on the selected compilation target. |
| <a id="CLEF7002"></a>`CLEF7002` | error | `diag.borrow.aliasing-write` | — | 168 | Two overlapping borrows are active at once where at least one permits writing (`byref` or `outref`). |
| <a id="CLEF7003"></a>`CLEF7003` | error | `diag.borrow.escapes-scope` | — | 168 | A `byref`, `inref`, or `outref` reference outlives the storage it borrows, or is stored in a heap/escaping value or closure. |
| <a id="CLEF7004"></a>`CLEF7004` | error | `diag.CCS8424` | `CCS8424` | 172 | An FFI buffer crossing fails its extent bound (`0 <= count <= extent`), target integer-width exactness, or exclusion of interior `0x00` bytes on an uncounted NUL-terminated string. |
| <a id="CLEF7005"></a>`CLEF7005` | error | `diag.CCS8425` | `CCS8425` | 172 | A zero-copy FFI buffer's backing storage does not dominate a declared foreign retention interval, or a borrowed foreign view is used past its owner invalidation frontier. |
| <a id="CLEF7006"></a>`CLEF7006` | error | `diag.CCS8426` | `CCS8426` | 172 | Concurrent or aliased mutation conflicts with the declared `ReadOnly` or `ReadWrite` access discipline of an FFI buffer crossing. |
| <a id="CLEF7007"></a>`CLEF7007` | error | `diag.CCS8427` | `CCS8427` | 172 | `None` is passed to an optional foreign buffer parameter without an admitted absence contract. |
| <a id="CLEF7008"></a>`CLEF7008` | error | `diag.ffi.handle-misuse` | — | 172 | A program attempts arithmetic, dereferencing, or unchecked conversion on `CHandle<'T>`, or instantiates or forms `FnPtr<'F>` illegally. |
| <a id="CLEF7009"></a>`CLEF7009` | error | `diag.rpc.deadlock-cycle` | — | 173 | A synchronous inter-actor call participates in a cycle proved to permit simultaneous blocking without an explicit supervised contract, or declares an `[<RpcPriority>]` contradicting required blocking dependencies. |
| <a id="CLEF7010"></a>`CLEF7010` | error | `diag.rpc.unresolved-wait` | — | 173 | A synchronous inter-actor call has unresolved routing or an unproved candidate wait cycle and lowers to supervised timeout execution. |
| <a id="CLEF7011"></a>`CLEF7011` | error | `diag.durability.capability-missing` | — | 215 | A program requiring the durability coeffect targets a platform lacking declared non-volatile storage, atomic commit, digest, or 256-bit authenticated sealing capability. |
| <a id="CLEF7012"></a>`CLEF7012` | error | `diag.CCS8471` | `CCS8471` | 175 | Split fractional permission shares fail to recombine to `1` before `use`/`use!` scope exit or resource disposal. |
| <a id="CLEF7013"></a>`CLEF7013` | error | `diag.CCS8472` | `CCS8472` | 175 | A program attempts to fractionally split a `WriteOnly` capability across concurrent arms without disjoint sub-slicing. |
| <a id="CLEF7014"></a>`CLEF7014` | error | `diag.CCS8473` | `CCS8473` | 175 | A region constrained to a parallel execution lane (`Tensor` or `Inet`) contains a sequential-lane anchor or conflicting mutable alias. |
| <a id="CLEF7015"></a>`CLEF7015` | error | `diag.js-boundary.misuse` | — | 180 | A program applies an operation or implicit coercion to `JsValue` or `JsRef<'T>`, constructs a foreign value outside a declared boundary function, or violates a project's boundary-grade-zero isolation requirement. |
| <a id="CLEF7016"></a>`CLEF7016` | error | `diag.CCS8475` | `CCS8475` | 214 | A `Neg<'A>` or `Frac<'A>` value is dropped (multiplicity 0) or duplicated (multiplicity > 1) on a reachable path (`LinearInverseMultiplicityError`). |
| <a id="CLEF7017"></a>`CLEF7017` | error | `diag.CCS8476` | `CCS8476` | 214 | An uncancelled `Neg<'A>` or `Frac<'A>` value escapes `main`, an FFI boundary, or a non-reversible entry point (`UncancelledNegativeResidual`). |
| <a id="CLEF7018"></a>`CLEF7018` | error | `diag.CCS8477` | `CCS8477` | 214 | A `Frac.discharge` value-equality obligation is proved unsatisfiable by a solver counterexample (`FractionalValueDischargeUnsat`). |
| <a id="CLEF7019"></a>`CLEF7019` | error | `diag.CCS8478` | `CCS8478` | 214 | `Neg.adjoint` is applied over lossy floating-point or posit rounding without an explicit exactness witness (`NumericalReversalUnwitnessed`). |
| <a id="CLEF7020"></a>`CLEF7020` | error | `diag.CCS8030` | `CCS8030` | 201 | A platform intrinsic is reached when compiling for a target that does not provide it (such as `Sys.*` on the JSIR pathway). |
| <a id="CLEF7021"></a>`CLEF7021` | error | `diag.resource.unpaired-exit` | — | 201 | An owned foreign handle acquired under a resource descriptor leaves an admitted exit path without an explicit invocation of its declared release binding, or is used after release. |
| <a id="CLEF7022"></a>`CLEF7022` | error | `diag.CCS8066` | `CCS8066` | 176 | A quotation `<@ ... @>` is used as a runtime value rather than in a compile-time predicate or descriptor position. |
| <a id="CLEF7023"></a>`CLEF7023` | error | `diag.CCS8209` | `CCS8209` | 176 | A device-access declaration or selection (`DeviceRegion`, `DeviceRegister`, `DeviceMapping`, `DeviceGrant`, or `DeviceAccessPlan`) is malformed, inconsistent, or ambiguous. |
| <a id="CLEF7024"></a>`CLEF7024` | error | `diag.CCS8210` | `CCS8210` | 176 | A used MMIO operation lacks established access evidence, including a required `Contradicted` or `Pending` platform predicate. |
| <a id="CLEF7025"></a>`CLEF7025` | error | `diag.CCS8530` | `CCS8530` | 167 | Zero-initialization is requested for a type that is not zero-inhabited (`ZeroInhabited` does not hold). |
| <a id="CLEF7026"></a>`CLEF7026` | error | `diag.CCS8534` | `CCS8534` | 167 | `Arena.fromArray` wraps an external backing array whose alignment cannot satisfy the arena's required allocation alignment. |
| <a id="CLEF7027"></a>`CLEF7027` | error | `diag.region.escapes-lifetime` | — | 167 | A view, reference, or storage handle outlives the memory region that backs it. |
| <a id="CLEF7028"></a>`CLEF7028` | error | `diag.region.unavailable-on-target` | — | 167 | A program uses a memory region construct that the selected target does not provide. |
| <a id="CLEF7029"></a>`CLEF7029` | error | `diag.CCS8370` | `CCS8370` | 227 | Neither the generation wrap horizon bound nor permanent saturation to `SlotRetired` is established for a supervision domain. |
| <a id="CLEF7030"></a>`CLEF7030` | error | `diag.CCS8371` | `CCS8371` | 227 | A foreign handle owned by an actor incarnation's `TeardownLedger` escapes its owning actor (sent in a message, stored in a shared region, or captured by another actor's frame). |
| <a id="CLEF7031"></a>`CLEF7031` | error | `diag.CCS8372` | `CCS8372` | 227 | An actor turn invokes opaque foreign code whose logical fuel cannot be proved with no declared hardware or OS watchdog backstop for the target profile. |
| <a id="CLEF7032"></a>`CLEF7032` | error | `diag.CCS8373` | `CCS8373` | 227 | A `PlatformAsync` binding path can deliver `onComplete` after reported quiescence (`QuiescedNow`) or more than once for a single `submit`. |
| <a id="CLEF7033"></a>`CLEF7033` | error | `diag.CCS8374` | `CCS8374` | 227 | An incarnation-pinned value (such as an `IncarnationToken`) is used after the incarnation it names has ended. |
| <a id="CLEF7034"></a>`CLEF7034` | error | `diag.CCS8375` | `CCS8375` | 227 | A Prospero control-plane step or spawn admission path contends for bounded data-plane capacity. |
| <a id="CLEF7035"></a>`CLEF7035` | error | `diag.CCS8364` | `CCS8364` | 228 | A store to a `DCont` frame discriminant writes a value outside `[0, N + 1]` (`VC-STATE`). |
| <a id="CLEF7036"></a>`CLEF7036` | error | `diag.CCS8365` | `CCS8365` | 228 | A suspended `DCont` frame can be resumed, or both resumed and retired, more than once without establishing the atomic `cutClaim` first-claim (`VC-ONE`). |
| <a id="CLEF7037"></a>`CLEF7037` | error | `diag.CCS8366` | `CCS8366` | 228 | A declared multi-shot `DCont` frame captures a slot outside the `PureCopyable` whitelist, or multi-shot is declared on an actor frame (`VC-MULTI`). |
| <a id="CLEF7038"></a>`CLEF7038` | error | `diag.CCS8367` | `CCS8367` | 228 | A `DCont` `VC-ABORT-DROP` drop map omits a live standalone `pi = 1` region or overlaps the actor's `TeardownLedger`. |
| <a id="CLEF7039"></a>`CLEF7039` | error | `diag.CCS8368` | `CCS8368` | 228 | A callee RPC handler path terminates without consuming its linear `ReplyToken<'Reply>`. |
| <a id="CLEF7040"></a>`CLEF7040` | error | `diag.CCS8369` | `CCS8369` | 228 | A callee RPC handler consumes its linear `ReplyToken<'Reply>` more than once on some path. |
| <a id="CLEF7041"></a>`CLEF7041` | error | `diag.CCS8376` | `CCS8376` | 229 | A Pat mailbox protocol uses an unbounded `*` repetition or a non-finite multiplicity domain, leaving the decidable `QF_LIA` fragment. |
| <a id="CLEF7042"></a>`CLEF7042` | error | `diag.CCS8377` | `CCS8377` | 229 | A send or receive violates a declared bounded `!`/`?` Pat mailbox protocol multiset constraint, ends with an undischarged obligation, or assumes an un-admitted (`Error RpcAdmissionRefused`) send advanced the protocol state. |
| <a id="CLEF7043"></a>`CLEF7043` | error | `diag.CCS8378` | `CCS8378` | 229 | A Pat selective-receive tag dispatch table contains a duplicate, overlapping, or out-of-range message tag discriminant. |
| <a id="CLEF7044"></a>`CLEF7044` | error | `diag.ntu.misaligned-field-access` | — | 232 | A program forms a `byref`, `inref`, or `outref` borrow, or performs an atomic or `volatile` access, on a field of a `struct(layout = Explicit)` record whose statically computed alignment (`gcd` of the enclosing struct alignment and the field byte offset) is less than the field's natural or carrier alignment. |
| <a id="CLEF7045"></a>`CLEF7045` | error | `diag.actor.duration-not-positive` | — | 240 | A supervised synchronous call timeout or a timer delay is not provably greater than `0<ms>` at the call site. |

## Retired Diagnostics History (113)

Retired codes are permanently reserved and **never reused**.

| Retired Code | Spine Key | Retired On | Superseded By | Reason |
|---|---|---|---|---|
| `CCS0039` | `diag.CCS0039` | 2026-12-15 | `CLEF1001` | Renumbered to unified CLEF band code CLEF1001. |
| `CCS0040` | `diag.CCS0040` | 2026-12-15 | `CLEF6003` | Renumbered to unified CLEF band code CLEF6003. |
| `CCS0041` | `diag.CCS0041` | 2026-12-15 | `CLEF3012` | Renumbered to unified CLEF band code CLEF3012. |
| `CCS0058` | `diag.CCS0058` | 2026-12-15 | `CLEF2007` | Renumbered to unified CLEF band code CLEF2007. |
| `CCS8003` | `diag.CCS8003` | 2026-12-15 | `CLEF3049` | Renumbered to unified CLEF band code CLEF3049. |
| `CCS8004` | `diag.CCS8004` | 2026-12-15 | `CLEF3023` | Renumbered to unified CLEF band code CLEF3023. |
| `CCS8005` | `diag.CCS8005` | 2026-12-15 | `CLEF3048` | Renumbered to unified CLEF band code CLEF3048. |
| `CCS8009` | `diag.CCS8009` | 2026-12-15 | `CLEF4050` | Renumbered to unified CLEF band code CLEF4050. |
| `CCS8012` | `diag.CCS8012` | 2026-12-15 | `CLEF3064` | Renumbered to unified CLEF band code CLEF3064. |
| `CCS8014` | `diag.CCS8014` | 2026-12-15 | `CLEF3066` | Renumbered to unified CLEF band code CLEF3066. |
| `CCS8018` | `diag.CCS8018` | 2026-12-15 | `CLEF2006` | Renumbered to unified CLEF band code CLEF2006. |
| `CCS8020` | `diag.CCS8020` | 2026-12-15 | `CLEF4029` | Renumbered to unified CLEF band code CLEF4029. |
| `CCS8021` | `diag.CCS8021` | 2026-12-15 | `CLEF4030` | Renumbered to unified CLEF band code CLEF4030. |
| `CCS8022` | `diag.CCS8022` | 2026-12-15 | `CLEF4031` | Renumbered to unified CLEF band code CLEF4031. |
| `CCS8030` | `diag.CCS8030` | 2026-12-15 | `CLEF7020` | Renumbered to unified CLEF band code CLEF7020. |
| `CCS8040` | `diag.CCS8040` | 2026-12-15 | `CLEF3050` | Renumbered to unified CLEF band code CLEF3050. |
| `CCS8045` | `diag.CCS8045` | 2026-12-15 | `CLEF3001` | Renumbered to unified CLEF band code CLEF3001. |
| `CCS8051` | `diag.CCS8051` | 2026-12-15 | `CLEF3054` | Renumbered to unified CLEF band code CLEF3054. |
| `CCS8052` | `diag.CCS8052` | 2026-12-15 | `CLEF3059` | Renumbered to unified CLEF band code CLEF3059. |
| `CCS8053` | `diag.CCS8053` | 2026-12-15 | `CLEF3057` | Renumbered to unified CLEF band code CLEF3057. |
| `CCS8054` | `diag.CCS8054` | 2026-12-15 | `CLEF3058` | Renumbered to unified CLEF band code CLEF3058. |
| `CCS8055` | `diag.CCS8055` | 2026-12-15 | `CLEF3060` | Renumbered to unified CLEF band code CLEF3060. |
| `CCS8066` | `diag.CCS8066` | 2026-12-15 | `CLEF7022` | Renumbered to unified CLEF band code CLEF7022. |
| `CCS8205` | `diag.CCS8205` | 2026-12-15 | `CLEF1003` | Renumbered to unified CLEF band code CLEF1003. |
| `CCS8209` | `diag.CCS8209` | 2026-12-15 | `CLEF7023` | Renumbered to unified CLEF band code CLEF7023. |
| `CCS8210` | `diag.CCS8210` | 2026-12-15 | `CLEF7024` | Renumbered to unified CLEF band code CLEF7024. |
| `CCS8300` | `diag.CCS8300` | 2026-12-12 | — | Exception syntax (try/with/finally/raise) excluded from Clef under Invariant 8 (Sets 4, 16, 181). |
| `CCS8364` | `diag.CCS8364` | 2026-12-16 | `CLEF7035` | Renumbered to unified CLEF band code CLEF7035. |
| `CCS8365` | `diag.CCS8365` | 2026-12-16 | `CLEF7036` | Renumbered to unified CLEF band code CLEF7036. |
| `CCS8366` | `diag.CCS8366` | 2026-12-16 | `CLEF7037` | Renumbered to unified CLEF band code CLEF7037. |
| `CCS8367` | `diag.CCS8367` | 2026-12-16 | `CLEF7038` | Renumbered to unified CLEF band code CLEF7038. |
| `CCS8368` | `diag.CCS8368` | 2026-12-16 | `CLEF7039` | Renumbered to unified CLEF band code CLEF7039. |
| `CCS8369` | `diag.CCS8369` | 2026-12-16 | `CLEF7040` | Renumbered to unified CLEF band code CLEF7040. |
| `CCS8370` | `diag.CCS8370` | 2026-12-16 | `CLEF7029` | Renumbered to unified CLEF band code CLEF7029. |
| `CCS8371` | `diag.CCS8371` | 2026-12-16 | `CLEF7030` | Renumbered to unified CLEF band code CLEF7030. |
| `CCS8372` | `diag.CCS8372` | 2026-12-16 | `CLEF7031` | Renumbered to unified CLEF band code CLEF7031. |
| `CCS8373` | `diag.CCS8373` | 2026-12-16 | `CLEF7032` | Renumbered to unified CLEF band code CLEF7032. |
| `CCS8374` | `diag.CCS8374` | 2026-12-16 | `CLEF7033` | Renumbered to unified CLEF band code CLEF7033. |
| `CCS8375` | `diag.CCS8375` | 2026-12-16 | `CLEF7034` | Renumbered to unified CLEF band code CLEF7034. |
| `CCS8376` | `diag.CCS8376` | 2026-12-16 | `CLEF7041` | Renumbered to unified CLEF band code CLEF7041. |
| `CCS8377` | `diag.CCS8377` | 2026-12-16 | `CLEF7042` | Renumbered to unified CLEF band code CLEF7042. |
| `CCS8378` | `diag.CCS8378` | 2026-12-16 | `CLEF7043` | Renumbered to unified CLEF band code CLEF7043. |
| `CCS8379` | `diag.CCS8379` | 2026-12-16 | `CLEF4062` | Renumbered to unified CLEF band code CLEF4062. |
| `CCS8424` | `diag.CCS8424` | 2026-12-15 | `CLEF7004` | Renumbered to unified CLEF band code CLEF7004. |
| `CCS8425` | `diag.CCS8425` | 2026-12-15 | `CLEF7005` | Renumbered to unified CLEF band code CLEF7005. |
| `CCS8426` | `diag.CCS8426` | 2026-12-15 | `CLEF7006` | Renumbered to unified CLEF band code CLEF7006. |
| `CCS8427` | `diag.CCS8427` | 2026-12-15 | `CLEF7007` | Renumbered to unified CLEF band code CLEF7007. |
| `CCS8460` | `diag.CCS8460` | 2026-12-15 | `CLEF6012` | Renumbered to unified CLEF band code CLEF6012. |
| `CCS8461` | `diag.CCS8461` | 2026-12-15 | `CLEF6013` | Renumbered to unified CLEF band code CLEF6013. |
| `CCS8470` | `diag.CCS8470` | 2026-12-15 | `CLEF4011` | Renumbered to unified CLEF band code CLEF4011. |
| `CCS8471` | `diag.CCS8471` | 2026-12-15 | `CLEF7012` | Renumbered to unified CLEF band code CLEF7012. |
| `CCS8472` | `diag.CCS8472` | 2026-12-15 | `CLEF7013` | Renumbered to unified CLEF band code CLEF7013. |
| `CCS8473` | `diag.CCS8473` | 2026-12-15 | `CLEF7014` | Renumbered to unified CLEF band code CLEF7014. |
| `CCS8475` | `diag.CCS8475` | 2026-12-15 | `CLEF7016` | Renumbered to unified CLEF band code CLEF7016. |
| `CCS8476` | `diag.CCS8476` | 2026-12-15 | `CLEF7017` | Renumbered to unified CLEF band code CLEF7017. |
| `CCS8477` | `diag.CCS8477` | 2026-12-15 | `CLEF7018` | Renumbered to unified CLEF band code CLEF7018. |
| `CCS8478` | `diag.CCS8478` | 2026-12-15 | `CLEF7019` | Renumbered to unified CLEF band code CLEF7019. |
| `CCS8480` | `diag.CCS8480` | 2026-12-15 | `CLEF5003` | Renumbered to unified CLEF band code CLEF5003. |
| `CCS8481` | `diag.CCS8481` | 2026-12-15 | `CLEF5004` | Renumbered to unified CLEF band code CLEF5004. |
| `CCS8484` | `diag.CCS8484` | 2026-12-15 | `CLEF5002` | Renumbered to unified CLEF band code CLEF5002. |
| `CCS8485` | `diag.CCS8485` | 2026-12-15 | `CLEF5001` | Renumbered to unified CLEF band code CLEF5001. |
| `CCS8486` | `diag.CCS8486` | 2026-12-15 | `CLEF5005` | Renumbered to unified CLEF band code CLEF5005. |
| `CCS8489` | `diag.CCS8489` | 2026-12-15 | `CLEF5006` | Renumbered to unified CLEF band code CLEF5006. |
| `CCS8490` | `diag.CCS8490` | 2026-12-15 | `CLEF4012` | Renumbered to unified CLEF band code CLEF4012. |
| `CCS8492` | `diag.CCS8492` | 2026-12-15 | `CLEF4013` | Renumbered to unified CLEF band code CLEF4013. |
| `CCS8493` | `diag.CCS8493` | 2026-12-15 | `CLEF4014` | Renumbered to unified CLEF band code CLEF4014. |
| `CCS8501` | `diag.CCS8501` | 2026-12-15 | `CLEF3025` | Renumbered to unified CLEF band code CLEF3025. |
| `CCS8502` | `diag.CCS8502` | 2026-12-15 | `CLEF3026` | Renumbered to unified CLEF band code CLEF3026. |
| `CCS8503` | `diag.CCS8503` | 2026-12-15 | `CLEF4007` | Renumbered to unified CLEF band code CLEF4007. |
| `CCS8505` | `diag.CCS8505` | 2026-12-15 | `CLEF4001` | Renumbered to unified CLEF band code CLEF4001. |
| `CCS8506` | `diag.CCS8506` | 2026-12-15 | `CLEF4002` | Renumbered to unified CLEF band code CLEF4002. |
| `CCS8507` | `diag.CCS8507` | 2026-12-15 | `CLEF4003` | Renumbered to unified CLEF band code CLEF4003. |
| `CCS8508` | `diag.CCS8508` | 2026-12-15 | `CLEF4004` | Renumbered to unified CLEF band code CLEF4004. |
| `CCS8509` | `diag.CCS8509` | 2026-12-15 | `CLEF4005` | Renumbered to unified CLEF band code CLEF4005. |
| `CCS8510` | `diag.CCS8510` | 2026-12-15 | `CLEF3031` | Renumbered to unified CLEF band code CLEF3031. |
| `CCS8512` | `diag.CCS8512` | 2026-12-15 | `CLEF4006` | Renumbered to unified CLEF band code CLEF4006. |
| `CCS8513` | `diag.CCS8513` | 2026-12-15 | `CLEF4024` | Renumbered to unified CLEF band code CLEF4024. |
| `CCS8530` | `diag.CCS8530` | 2026-12-15 | `CLEF7025` | Renumbered to unified CLEF band code CLEF7025. |
| `CCS8534` | `diag.CCS8534` | 2026-12-15 | `CLEF7026` | Renumbered to unified CLEF band code CLEF7026. |
| `CCS8540` | `diag.CCS8540` | 2026-12-15 | `CLEF3032` | Renumbered to unified CLEF band code CLEF3032. |
| `CCS8541` | `diag.CCS8541` | 2026-12-15 | `CLEF3033` | Renumbered to unified CLEF band code CLEF3033. |
| `CCS8542` | `diag.CCS8542` | 2026-12-15 | `CLEF3034` | Renumbered to unified CLEF band code CLEF3034. |
| `CCS8543` | `diag.CCS8543` | 2026-12-15 | `CLEF3035` | Renumbered to unified CLEF band code CLEF3035. |
| `CCS8544` | `diag.CCS8544` | 2026-12-15 | `CLEF3036` | Renumbered to unified CLEF band code CLEF3036. |
| `CCS8545` | `diag.CCS8545` | 2026-12-15 | `CLEF3037` | Renumbered to unified CLEF band code CLEF3037. |
| `CCS8546` | `diag.CCS8546` | 2026-12-15 | `CLEF3038` | Renumbered to unified CLEF band code CLEF3038. |
| `CCS8550` | `diag.CCS8550` | 2026-12-15 | `CLEF3043` | Renumbered to unified CLEF band code CLEF3043. |
| `CCS8551` | `diag.CCS8551` | 2026-12-15 | `CLEF3044` | Renumbered to unified CLEF band code CLEF3044. |
| `CCS8553` | `diag.CCS8553` | 2026-12-15 | `CLEF3045` | Renumbered to unified CLEF band code CLEF3045. |
| `CCS8554` | `diag.CCS8554` | 2026-12-15 | `CLEF3046` | Renumbered to unified CLEF band code CLEF3046. |
| `CCS8555` | `diag.CCS8555` | 2026-12-15 | `CLEF3047` | Renumbered to unified CLEF band code CLEF3047. |
| `CCS8560` | `diag.CCS8560` | 2026-12-15 | `CLEF3002` | Renumbered to unified CLEF band code CLEF3002. |
| `CCS8561` | `diag.CCS8561` | 2026-12-15 | `CLEF3003` | Renumbered to unified CLEF band code CLEF3003. |
| `CCS8562` | `diag.CCS8562` | 2026-12-15 | `CLEF3004` | Renumbered to unified CLEF band code CLEF3004. |
| `CCS8563` | `diag.CCS8563` | 2026-12-15 | `CLEF3005` | Renumbered to unified CLEF band code CLEF3005. |
| `CCS8564` | `diag.CCS8564` | 2026-12-15 | `CLEF3006` | Renumbered to unified CLEF band code CLEF3006. |
| `CCS8565` | `diag.CCS8565` | 2026-12-15 | `CLEF3007` | Renumbered to unified CLEF band code CLEF3007. |
| `CCS8566` | `diag.CCS8566` | 2026-12-15 | `CLEF3008` | Renumbered to unified CLEF band code CLEF3008. |
| `CCS8567` | `diag.CCS8567` | 2026-12-15 | `CLEF3009` | Renumbered to unified CLEF band code CLEF3009. |
| `CCS8702` | `diag.CCS8702` | 2026-12-15 | `CLEF4044` | Renumbered to unified CLEF band code CLEF4044. |
| `CCS8703` | `diag.CCS8703` | 2026-12-15 | `CLEF4045` | Renumbered to unified CLEF band code CLEF4045. |
| `CCS8704` | `diag.CCS8704` | 2026-12-13 | — | Ambiguous record field inference superseded by latest-matching-record resolution (Sets 116, 191, 199). |
| `CCS8705` | `diag.CCS8705` | 2026-12-15 | `CLEF4046` | Renumbered to unified CLEF band code CLEF4046. |
| `CCS8706` | `diag.CCS8706` | 2026-12-15 | `CLEF3024` | Renumbered to unified CLEF band code CLEF3024. |
| `CCS8900` | `diag.CCS8900` | 2026-12-15 | `CLEF6004` | Renumbered to unified CLEF band code CLEF6004. |
| `CCS8901` | `diag.CCS8901` | 2026-12-15 | `CLEF2002` | Renumbered to unified CLEF band code CLEF2002. |
| `CCS8902` | `diag.CCS8902` | 2026-12-15 | `CLEF2003` | Renumbered to unified CLEF band code CLEF2003. |
| `CLEF9620` | `diag.CLEF9620` | 2026-12-15 | `CLEF3039` | Renumbered to unified CLEF band code CLEF3039. |
| `CLEF9621` | `diag.CLEF9621` | 2026-12-15 | `CLEF3040` | Renumbered to unified CLEF band code CLEF3040. |
| `CLEF9622` | `diag.CLEF9622` | 2026-12-15 | `CLEF3041` | Renumbered to unified CLEF band code CLEF3041. |
| `CLEF9624` | `diag.CLEF9624` | 2026-12-15 | `CLEF3042` | Renumbered to unified CLEF band code CLEF3042. |
| `LEGACY-DEFAULT-VALUE` | `diag.field-modifier.default-value` | 2026-12-14 | — | defaultValue field modifier dropped from Clef under Invariant 8 (Set 155). |
| `LEGACY-RATIO-NOT-FRACTION` | `diag.measure-conversion.ratio-not-fraction` | 2026-12-14 | — | Irrational fractional-exponent measure conversion ratios on reals accepted and rounded once (Set 192). |

