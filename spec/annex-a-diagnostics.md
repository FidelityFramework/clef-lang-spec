---
title: "Annex A: Diagnostics Catalogue"
weight: 900
category: Compiler
status: normative
---

This annex is generated deterministically from `registry/diagnostics.json`.
Do not edit it by hand; update the registry and run `dotnet fsi --nologo --exec scripts/check-spec.fsx -- --sync-annexes`.

## Band Allocation

| Band | Range | Next Free | Active | Subsystem |
|---|---|---|---:|---|
| `program` | `CLEF1001`..`CLEF1999` | `CLEF1009` | 8 | Program Structure, Conformance, Operation Placement & Interactive |
| `lexical` | `CLEF2001`..`CLEF2999` | `CLEF2013` | 12 | Lexical Structure & Source Documentation |
| `types` | `CLEF3001`..`CLEF3999` | `CLEF3069` | 68 | Types, Numerics, Measures, Generics, Geometric Algebra & Axes |
| `expressions` | `CLEF4001`..`CLEF4999` | `CLEF4063` | 62 | Expressions, Inference, Patterns, Operators, Collections & CEs |
| `contracts` | `CLEF5001`..`CLEF5999` | `CLEF5007` | 6 | Erasable Contracts & Proof Obligations |
| `modules` | `CLEF6001`..`CLEF6999` | `CLEF6015` | 14 | Modules, Signatures, Attributes & Entry Points |
| `representation` | `CLEF7001`..`CLEF7999` | `CLEF7056` | 46 | Representation, Regions, Concurrency, Atomics, FFI, MMIO, JSIR & Durability |

## Active Diagnostics (216)

### Program Structure, Conformance, Operation Placement & Interactive (`program`)

<a id="CLEF1001"></a><a id="diag.CCS0039"></a>
#### CLEF1001 (`diag.CCS0039`)

- **Severity:** `info`
- **Raised by:** `rule.runtime.internal-carrier-confinement`
- **Legacy code(s):** `CCS0039`
- **Summary:** A qualified name references a member that does not exist in an in-scope module (anchored on the missing member without cascading onto the module identifier).

<a id="CLEF1002"></a><a id="diag.proof-view.vacuous"></a>
#### CLEF1002 (`diag.proof-view.vacuous`)

- **Severity:** `error`
- **Raised by:** `rule.proof-view.vacuous-refused`
- **Summary:** A proof obligation discharged vacuously due to unsatisfiable premises, validity independent of premises, or ignoring declared participants.

<a id="CLEF1003"></a><a id="diag.CCS8205"></a>
#### CLEF1003 (`diag.CCS8205`)

- **Severity:** `error`
- **Raised by:** `rule.setting.word-size.agrees-with-platform`
- **Legacy code(s):** `CCS8205`
- **Summary:** The word size a project file declares conflicts with the platform description, or a proof exceeds it.

<a id="CLEF1004"></a><a id="diag.packaging.dependency-cycle"></a>
#### CLEF1004 (`diag.packaging.dependency-cycle`)

- **Severity:** `error`
- **Raised by:** `rule.packaging.acyclic-dag`
- **Summary:** Cyclic .fidproj or workspace dependency graph detected (transitional code CCS8600).

<a id="CLEF1005"></a><a id="diag.packaging.manifest-invalid"></a>
#### CLEF1005 (`diag.packaging.manifest-invalid`)

- **Severity:** `error`
- **Raised by:** `rule.packaging.manifest-schema`, `rule.packaging.workspace-inheritance`
- **Summary:** Malformed .fidproj or clef.workspace.toml manifest, missing [workspace.dependencies] entry, or empty dependency specifier (transitional code CCS8601).

<a id="CLEF1006"></a><a id="diag.packaging.lockfile-mismatch"></a>
#### CLEF1006 (`diag.packaging.lockfile-mismatch`)

- **Severity:** `error`
- **Raised by:** `rule.packaging.lockfile-verification`, `rule.packaging.script-resolution`
- **Summary:** Missing, malformed, or drifted clef.lock under --locked or --frozen verification (transitional code CCS8602).

<a id="CLEF1007"></a><a id="diag.packaging.dependency-fetch-failed"></a>
#### CLEF1007 (`diag.packaging.dependency-fetch-failed`)

- **Severity:** `error`
- **Raised by:** `rule.packaging.local-cache-isolation`
- **Summary:** Failed to fetch, resolve, or check out a git or ClefPak registry dependency (transitional code CCS8603).

<a id="CLEF1008"></a><a id="diag.packaging.admission-failed"></a>
#### CLEF1008 (`diag.packaging.admission-failed`)

- **Severity:** `error`
- **Raised by:** `rule.packaging.cpak1-admission`
- **Summary:** CPAK1 archive validation, SHA-256 verification, or clef.dossier.v1 ProofKernel admission gate rejected package (transitional code CCS8604).

### Lexical Structure & Source Documentation (`lexical`)

<a id="CLEF2001"></a><a id="diag.lexical.directive-not-alone"></a>
#### CLEF2001 (`diag.lexical.directive-not-alone`)

- **Severity:** `error`
- **Raised by:** `rule.directive.conditional.alone-on-line`
- **Summary:** Something other than whitespace and one line comment is on the line of a conditional directive.

<a id="CLEF2002"></a><a id="diag.CCS8901"></a>
#### CLEF2002 (`diag.CCS8901`)

- **Severity:** `warning`
- **Raised by:** `rule.doc-tag.experimental-warning`
- **Legacy code(s):** `CCS8901`
- **Summary:** A program references a declaration marked with `/// @experimental:`.

<a id="CLEF2003"></a><a id="diag.CCS8902"></a>
#### CLEF2003 (`diag.CCS8902`)

- **Severity:** `warning`
- **Raised by:** `rule.doc-tag.deprecated-warning`
- **Legacy code(s):** `CCS8902`
- **Summary:** A program references a declaration marked with `/// @deprecated:`.

<a id="CLEF2004"></a><a id="diag.lexical.not-utf8"></a>
#### CLEF2004 (`diag.lexical.not-utf8`)

- **Severity:** `error`
- **Raised by:** `rule.lexical.source-is-utf8`
- **Summary:** A source file contains bytes that are not valid UTF-8.

<a id="CLEF2005"></a><a id="diag.lexical.reserved-keyword"></a>
#### CLEF2005 (`diag.lexical.reserved-keyword`)

- **Severity:** `error`
- **Raised by:** `rule.keyword.reserved-not-used`
- **Summary:** A program uses a spelling that the grammar sets aside.

<a id="CLEF2006"></a><a id="diag.CCS8018"></a>
#### CLEF2006 (`diag.CCS8018`)

- **Severity:** `error`
- **Raised by:** `rule.literal.numeric.no-suffix`
- **Legacy code(s):** `CCS8018`
- **Summary:** A numeric literal has a suffix.

<a id="CLEF2007"></a><a id="diag.CCS0058"></a>
#### CLEF2007 (`diag.CCS0058`)

- **Severity:** `error`
- **Raised by:** `rule.offside.nothing-to-close`
- **Legacy code(s):** `CCS0058`
- **Summary:** A token is to the left of the offside limit and no offside context can be closed.

<a id="CLEF2008"></a><a id="diag.lexical.octet-above-127"></a>
#### CLEF2008 (`diag.lexical.octet-above-127`)

- **Severity:** `error`
- **Raised by:** `rule.literal.octet.at-most-127`, `rule.literal.octet.trigraph-at-most-255`
- **Summary:** An octet literal contains a character that does not fit in one octet.

<a id="CLEF2009"></a><a id="diag.lexical.tab-character"></a>
#### CLEF2009 (`diag.lexical.tab-character`)

- **Severity:** `error`
- **Raised by:** `rule.whitespace.no-tab`
- **Summary:** A source file uses a tab character where whitespace is expected.

<a id="CLEF2010"></a><a id="diag.lexical.compilation-symbol-undeclared"></a>
#### CLEF2010 (`diag.lexical.compilation-symbol-undeclared`)

- **Severity:** `error`
- **Raised by:** `rule.directive.conditional.declared-symbol`
- **Summary:** A compilation symbol tested in `#if` is neither a compiler-supplied built-in (`FIDELITY`, `COMPILED`), listed in `[compilation] known_defines`, nor defined via `[compilation] defines` or a command-line option.

<a id="CLEF2011"></a><a id="diag.lexical.directive-unbalanced"></a>
#### CLEF2011 (`diag.lexical.directive-unbalanced`)

- **Severity:** `error`
- **Raised by:** `rule.directive.conditional.balanced`
- **Summary:** A `#if` directive has no matching `#endif` in the same file, has more than one `#else`, or a `#else` or `#endif` appears with no enclosing `#if`.

<a id="CLEF2012"></a><a id="diag.directive.invalid-nowarn"></a>
#### CLEF2012 (`diag.directive.invalid-nowarn`)

- **Severity:** `error`
- **Raised by:** `rule.directive.nowarn.warnings-only`
- **Summary:** A `#nowarn` directive names an error-severity, unknown, or retired diagnostic code.

### Types, Numerics, Measures, Generics, Geometric Algebra & Axes (`types`)

<a id="CLEF3001"></a><a id="diag.CCS8045"></a>
#### CLEF3001 (`diag.CCS8045`)

- **Severity:** `error`
- **Raised by:** `rule.argument.sort-matches`, `rule.dimension.variable-sort`
- **Legacy code(s):** `CCS8045`
- **Summary:** An argument has a sort different from the sort of the parameter it fills.

<a id="CLEF3002"></a><a id="diag.CCS8560"></a>
#### CLEF3002 (`diag.CCS8560`)

- **Severity:** `error`
- **Raised by:** `rule.axis.sort-and-identity`, `rule.signal.dimension-match`
- **Legacy code(s):** `CCS8560`
- **Summary:** An axis identity mismatches, is absent from an operand, fails its sampling-dimension check, or a non-axis identifier appears in an `Axis` sort position.

<a id="CLEF3003"></a><a id="diag.CCS8561"></a>
#### CLEF3003 (`diag.CCS8561`)

- **Severity:** `error`
- **Raised by:** `rule.named-tensor.no-duplicate-bare-axis`
- **Legacy code(s):** `CCS8561`
- **Summary:** A bare axis appears more than once in a tensor axis list without distinct role tags.

<a id="CLEF3004"></a><a id="diag.CCS8562"></a>
#### CLEF3004 (`diag.CCS8562`)

- **Severity:** `error`
- **Raised by:** `rule.named-tensor.explicit-broadcast`
- **Legacy code(s):** `CCS8562`
- **Summary:** An element-wise tensor operation receives operands with different logical axis sets without an explicit broadcast.

<a id="CLEF3005"></a><a id="diag.CCS8563"></a>
#### CLEF3005 (`diag.CCS8563`)

- **Severity:** `error`
- **Raised by:** `rule.named-tensor.shared-extent`
- **Legacy code(s):** `CCS8563`
- **Summary:** A required shared-extent relation between matching tensor axes cannot be proved under the static-proof policy.

<a id="CLEF3006"></a><a id="diag.CCS8564"></a>
#### CLEF3006 (`diag.CCS8564`)

- **Severity:** `error`
- **Raised by:** `rule.named-tensor.flatten-linear`
- **Legacy code(s):** `CCS8564`
- **Summary:** A `Tensor.flatten` or `Tensor.unflatten` reshape multiplies two symbolic runtime extents, leaving linear `QF_LIA` reasoning.

<a id="CLEF3007"></a><a id="diag.CCS8565"></a>
#### CLEF3007 (`diag.CCS8565`)

- **Severity:** `error`
- **Raised by:** `rule.named-tensor.no-source-layout`
- **Legacy code(s):** `CCS8565`
- **Summary:** A hardware-axis or innermost-axis layout pin conflicts with another pin or with the target platform's capabilities.

<a id="CLEF3008"></a><a id="diag.CCS8566"></a>
#### CLEF3008 (`diag.CCS8566`)

- **Severity:** `error`
- **Raised by:** `rule.named-tensor.zero-copy-contract`
- **Legacy code(s):** `CCS8566`
- **Summary:** A tensor operation requires a physical memory copy where a zero-copy contract applies.

<a id="CLEF3009"></a><a id="diag.CCS8567"></a>
#### CLEF3009 (`diag.CCS8567`)

- **Severity:** `error`
- **Raised by:** `rule.named-tensor.stride-agreement`
- **Legacy code(s):** `CCS8567`
- **Summary:** Two sections disagree on the logical axis signature, physical stride permutation, or padding of a BAREWire axis-carrying buffer descriptor.

<a id="CLEF3010"></a><a id="diag.type-abbreviation.cyclic"></a>
#### CLEF3010 (`diag.type-abbreviation.cyclic`)

- **Severity:** `error`
- **Raised by:** `rule.type-abbreviation.not-cyclic`
- **Summary:** Replacing a type abbreviation by the type it abbreviates never ends.

<a id="CLEF3011"></a><a id="diag.type-abbreviation.unused-parameter"></a>
#### CLEF3011 (`diag.type-abbreviation.unused-parameter`)

- **Severity:** `error`
- **Raised by:** `rule.type-abbreviation.uses-every-parameter`
- **Summary:** A type abbreviation declares a generic parameter that the abbreviated type does not use and no constraint on the abbreviation uses.

<a id="CLEF3012"></a><a id="diag.CCS0041"></a>
#### CLEF3012 (`diag.CCS0041`)

- **Severity:** `error`
- **Raised by:** `rule.trait.closed-table`, `rule.type-trait.known`
- **Legacy code(s):** `CCS0041`
- **Summary:** `UnknownTrait`: a name written as a type trait is not the name of one.

<a id="CLEF3013"></a><a id="diag.struct.cyclic-by-value"></a>
#### CLEF3013 (`diag.struct.cyclic-by-value`)

- **Severity:** `error`
- **Raised by:** `rule.struct.not-cyclic-by-value`
- **Summary:** A type definition with the `struct` trait contains itself by value, directly or through tuples or other `struct` types.

<a id="CLEF3014"></a><a id="diag.struct.wrong-kind"></a>
#### CLEF3014 (`diag.struct.wrong-kind`)

- **Severity:** `error`
- **Raised by:** `rule.struct.records-and-unions-only`
- **Summary:** The `struct` trait is written on a type definition that is neither a record definition nor a union definition.

<a id="CLEF3015"></a><a id="diag.no-copy.requires-struct"></a>
#### CLEF3015 (`diag.no-copy.requires-struct`)

- **Severity:** `error`
- **Raised by:** `rule.no-copy.requires-struct`
- **Summary:** The `noCopy` trait is written on a type definition that does not have the `struct` trait.

<a id="CLEF3016"></a><a id="diag.member.clashes-with-field-or-case"></a>
#### CLEF3016 (`diag.member.clashes-with-field-or-case`)

- **Severity:** `error`
- **Raised by:** `rule.member.no-field-or-case-clash`
- **Summary:** A member has the same name as a field or case of its type definition.

<a id="CLEF3017"></a><a id="diag.member.duplicate-name"></a>
#### CLEF3017 (`diag.member.duplicate-name`)

- **Severity:** `error`
- **Raised by:** `rule.member.names-differ`, `rule.type-extension.intrinsic.no-clash`
- **Summary:** One type definition declares two members with the same name.

<a id="CLEF3018"></a><a id="diag.struct-of-arrays.invalid-shape"></a>
#### CLEF3018 (`diag.struct-of-arrays.invalid-shape`)

- **Severity:** `error`
- **Raised by:** `rule.struct-of-arrays.columnar-record`
- **Summary:** The `structOfArrays` trait is written on a type definition that is not a record of two or more immutable view or array column fields.

<a id="CLEF3019"></a><a id="diag.field-modifier.invalid-offset"></a>
#### CLEF3019 (`diag.field-modifier.invalid-offset`)

- **Severity:** `error`
- **Raised by:** `rule.field-offset.explicit-struct`
- **Summary:** An `offset(n)` field modifier is written outside a `struct(layout = Explicit)` record or with a negative or non-constant offset.

<a id="CLEF3020"></a><a id="diag.field-modifier.volatile-requires-mutable"></a>
#### CLEF3020 (`diag.field-modifier.volatile-requires-mutable`)

- **Severity:** `error`
- **Raised by:** `rule.volatile.requires-mutable`
- **Summary:** The `volatile` modifier is written on a field that is not `mutable`.

<a id="CLEF3021"></a><a id="diag.type-extension.abbreviation"></a>
#### CLEF3021 (`diag.type-extension.abbreviation`)

- **Severity:** `error`
- **Raised by:** `rule.type-extension.no-abbreviation`
- **Summary:** A type extension names a type abbreviation rather than a record, union, or enumeration definition.

<a id="CLEF3022"></a><a id="diag.type-extension.fields-not-allowed"></a>
#### CLEF3022 (`diag.type-extension.fields-not-allowed`)

- **Severity:** `error`
- **Raised by:** `rule.type-extension.members-only`
- **Summary:** A type extension attempts to add fields or union cases rather than members.

<a id="CLEF3023"></a><a id="diag.CCS8004"></a>
#### CLEF3023 (`diag.CCS8004`)

- **Severity:** `error`
- **Raised by:** `rule.type.named.argument-count`
- **Legacy code(s):** `CCS8004`
- **Summary:** A named type has a number of arguments different from the number of parameters of its type definition.

<a id="CLEF3024"></a><a id="diag.CCS8706"></a>
#### CLEF3024 (`diag.CCS8706`)

- **Severity:** `error`
- **Raised by:** `rule.type.named.definition-exists`
- **Legacy code(s):** `CCS8706`
- **Summary:** A name written where a type is required is the name of no type definition.

<a id="CLEF3025"></a><a id="diag.CCS8501"></a>
#### CLEF3025 (`diag.CCS8501`)

- **Severity:** `error`
- **Raised by:** `rule.constraint.closed-set.not-a-type`
- **Legacy code(s):** `CCS8501`
- **Summary:** A closed set of types is written where a type is required.

<a id="CLEF3026"></a><a id="diag.CCS8502"></a>
#### CLEF3026 (`diag.CCS8502`)

- **Severity:** `error`
- **Raised by:** `rule.constraint.closed-set.member-required`
- **Legacy code(s):** `CCS8502`
- **Summary:** No member of a closed set is the type supplied.

<a id="CLEF3027"></a><a id="diag.generic-parameter.constraint-not-written"></a>
#### CLEF3027 (`diag.generic-parameter.constraint-not-written`)

- **Severity:** `error`
- **Raised by:** `rule.generic-parameter.list.constraints-written`
- **Summary:** A definition that lists its generic parameters needs, for one of them, a constraint that the list does not write.

<a id="CLEF3028"></a><a id="diag.generic-parameter.not-listed"></a>
#### CLEF3028 (`diag.generic-parameter.not-listed`)

- **Severity:** `error`
- **Raised by:** `rule.generic-parameter.list.complete`, `rule.generic-parameter.list.dimension-complete`
- **Summary:** A definition that lists its generic parameters would have one that the list leaves out.

<a id="CLEF3029"></a><a id="diag.generic-parameter.value-not-pure"></a>
#### CLEF3029 (`diag.generic-parameter.value-not-pure`)

- **Severity:** `error`
- **Raised by:** `rule.generic-parameter.list.value-must-be-pure`
- **Summary:** A definition with no parameters lists generic parameters, and its defining expression is neither pure nor a function expression.

<a id="CLEF3030"></a><a id="diag.member-constraint.not-met"></a>
#### CLEF3030 (`diag.member-constraint.not-met`)

- **Severity:** `error`
- **Raised by:** `rule.member-constraint.required`, `rule.member-constraint.with-closed-set`
- **Summary:** A type supplied for a generic parameter, or a member of its closed-set constraint, does not declare the member required by its member constraint.

<a id="CLEF3031"></a><a id="diag.CCS8510"></a>
#### CLEF3031 (`diag.CCS8510`)

- **Severity:** `error`
- **Raised by:** `rule.closed-set.carried-laws.discharged`
- **Legacy code(s):** `CCS8510`
- **Summary:** A carried law attached to a closed-set constraint failed or could not be proved for one or more members of the closed set.

<a id="CLEF3032"></a><a id="diag.CCS8540"></a>
#### CLEF3032 (`diag.CCS8540`)

- **Severity:** `error`
- **Raised by:** `rule.basis-frame.nominal-identity`, `rule.transform.groupoid-composition`
- **Legacy code(s):** `CCS8540`
- **Summary:** Two distinct nominal coordinate frames or algebras are required to unify.

<a id="CLEF3033"></a><a id="diag.CCS8541"></a>
#### CLEF3033 (`diag.CCS8541`)

- **Severity:** `error`
- **Raised by:** `rule.basis-frame.no-duplicates`
- **Legacy code(s):** `CCS8541`
- **Summary:** A `frame` or `algebra` declaration names the same `basis` generator more than once.

<a id="CLEF3034"></a><a id="diag.CCS8542"></a>
#### CLEF3034 (`diag.CCS8542`)

- **Severity:** `error`
- **Raised by:** `rule.frame.reorient-reorientable`
- **Legacy code(s):** `CCS8542`
- **Summary:** `Frame.reorient` or `Frame.reflect` is applied between frames that are not reorientable or where either frame is abstract.

<a id="CLEF3035"></a><a id="diag.CCS8543"></a>
#### CLEF3035 (`diag.CCS8543`)

- **Severity:** `error`
- **Raised by:** `rule.frame.reorient-proper`
- **Legacy code(s):** `CCS8543`
- **Summary:** `Frame.reorient` is applied between frames whose synthesized signed permutation has determinant `-1` (requiring `Frame.reflect`).

<a id="CLEF3036"></a><a id="diag.CCS8544"></a>
#### CLEF3036 (`diag.CCS8544`)

- **Severity:** `error`
- **Raised by:** `rule.algebra.blade-dimension`
- **Legacy code(s):** `CCS8544`
- **Summary:** A dimensioned multivector addition or assignment has incompatible effective blade dimensions.

<a id="CLEF3037"></a><a id="diag.CCS8545"></a>
#### CLEF3037 (`diag.CCS8545`)

- **Severity:** `error`
- **Raised by:** `rule.basis-frame.metric-required`
- **Legacy code(s):** `CCS8545`
- **Summary:** A `basis` generator declared inside an `algebra` omits its metric signature `(+)`, `(-)`, or `(0)`.

<a id="CLEF3038"></a><a id="diag.CCS8546"></a>
#### CLEF3038 (`diag.CCS8546`)

- **Severity:** `error`
- **Raised by:** `rule.basis-frame.sort-mismatch`
- **Legacy code(s):** `CCS8546`
- **Summary:** An argument supplied for a `Basis` or `Frame` parameter or `frame` list entry does not have the required sort.

<a id="CLEF3039"></a><a id="diag.CLEF9620"></a>
#### CLEF3039 (`diag.CLEF9620`)

- **Severity:** `error`
- **Raised by:** `rule.parity.exact-torsion`
- **Legacy code(s):** `CLEF9620`
- **Summary:** An exact parity constraint is violated between multivector operands.

<a id="CLEF3040"></a><a id="diag.CLEF9621"></a>
#### CLEF3040 (`diag.CLEF9621`)

- **Severity:** `error`
- **Raised by:** `rule.blade-support.containment`
- **Legacy code(s):** `CLEF9621`
- **Summary:** A required blade support is not contained in the inferred blade support at elaboration.

<a id="CLEF3041"></a><a id="diag.CLEF9622"></a>
#### CLEF3041 (`diag.CLEF9622`)

- **Severity:** `error`
- **Raised by:** `rule.blade-support.no-negative-grade`
- **Legacy code(s):** `CLEF9622`
- **Summary:** A formal negative grade fails to cancel before elaboration completes.

<a id="CLEF3042"></a><a id="diag.CLEF9624"></a>
#### CLEF3042 (`diag.CLEF9624`)

- **Severity:** `error`
- **Raised by:** `rule.blade-support.unresolvable-refused`
- **Legacy code(s):** `CLEF9624`
- **Summary:** The blade support of a multivector cannot be bounded statically and requires an annotation.

<a id="CLEF3043"></a><a id="diag.CCS8550"></a>
#### CLEF3043 (`diag.CCS8550`)

- **Severity:** `error`
- **Raised by:** `rule.tensor-symmetry.requirement-established`
- **Legacy code(s):** `CCS8550`
- **Summary:** A declared static-basis tensor symmetry or sparsity requirement is not established by the inferred `(beta, ~)` coeffect (`SymmetryRequirementNotEstablished`).

<a id="CLEF3044"></a><a id="diag.CCS8551"></a>
#### CLEF3044 (`diag.CCS8551`)

- **Severity:** `error`
- **Raised by:** `rule.tensor-symmetry.packed-and-fail-closed`
- **Legacy code(s):** `CCS8551`
- **Summary:** The element-support mask of a static-basis rank-2 tensor cannot be bounded statically (`UnresolvableTensorSupport`).

<a id="CLEF3045"></a><a id="diag.CCS8553"></a>
#### CLEF3045 (`diag.CCS8553`)

- **Severity:** `error`
- **Raised by:** `rule.tensor-symmetry.immutable-packed`
- **Legacy code(s):** `CCS8553`
- **Summary:** A program attempts a single-cell mutation that would violate a packed tensor symmetry invariant (`AsymmetricPackedMutationDisallowed`).

<a id="CLEF3046"></a><a id="diag.CCS8554"></a>
#### CLEF3046 (`diag.CCS8554`)

- **Severity:** `error`
- **Raised by:** `rule.tensor-symmetry.scope-and-ceiling`
- **Legacy code(s):** `CCS8554`
- **Summary:** A program requests compiler element-level `QF_BV` tensor packing on a basis whose dimension exceeds `k <= 8` (`K <= 64`) (`StaticBasisCardinalityExceeded`).

<a id="CLEF3047"></a><a id="diag.CCS8555"></a>
#### CLEF3047 (`diag.CCS8555`)

- **Severity:** `error`
- **Raised by:** `rule.tensor-symmetry.per-slot-dimension`
- **Legacy code(s):** `CCS8555`
- **Summary:** A per-slot dimension mismatch occurs in an operation on heterogeneous-basis static tensors (`IncompatibleBasisTensorDimensions`).

<a id="CLEF3048"></a><a id="diag.CCS8005"></a>
#### CLEF3048 (`diag.CCS8005`)

- **Severity:** `error`
- **Raised by:** `rule.unification.no-infinite-type`
- **Legacy code(s):** `CCS8005`
- **Summary:** Unification requires a type variable to equal a type that contains that same type variable (an infinite type).

<a id="CLEF3049"></a><a id="diag.CCS8003"></a>
#### CLEF3049 (`diag.CCS8003`)

- **Severity:** `error`
- **Raised by:** `rule.annotated-expression.same-type`, `rule.anonymous-copy-and-update.source-type`, `rule.application.function-type`, `rule.array-expression.element-type`, `rule.assignment.same-type`, `rule.boolean.number-is-not-boolean`, `rule.conditional.condition-is-boolean`, `rule.element-assignment.same-type`, `rule.enumeration.from-integer-type`, `rule.field-assignment.same-type`, `rule.index.operand-types`, `rule.inline.operation-applies`, `rule.match.arms-same-type`, `rule.numeric.kind-mismatch`, `rule.pattern-guard.is-boolean`, `rule.pattern.annotated.type`, `rule.pattern.cons.enumerable-only`, `rule.pattern.constant.type`, `rule.pattern.tuple.type`, `rule.pattern.union-case.type`, `rule.prove.boolean-or-unit`, `rule.range.bounds-one-integer-type`, `rule.range.step-type`, `rule.record-copy.record-only`, `rule.record-expression.field-type`, `rule.slice.operand-types`, `rule.type-variable.named.not-fixed`, `rule.union-case-expression.argument-type`
- **Legacy code(s):** `CCS8003`
- **Summary:** Two types that are required to be the same are not.

<a id="CLEF3050"></a><a id="diag.CCS8040"></a>
#### CLEF3050 (`diag.CCS8040`)

- **Severity:** `error`
- **Raised by:** `rule.dimension-variable.named.not-fixed`, `rule.measure-conversion.same-dimension`, `rule.numeric.measure-mismatch`
- **Legacy code(s):** `CCS8040`
- **Summary:** Two measures that are required to be the same are not.

<a id="CLEF3051"></a><a id="diag.measure.exponent-zero-denominator"></a>
#### CLEF3051 (`diag.measure.exponent-zero-denominator`)

- **Severity:** `error`
- **Raised by:** `rule.measure.exponent-denominator`
- **Summary:** An exponent of a measure is written as a fraction whose lower number is zero.

<a id="CLEF3052"></a><a id="diag.measure.cyclic-abbreviation"></a>
#### CLEF3052 (`diag.measure.cyclic-abbreviation`)

- **Severity:** `error`
- **Raised by:** `rule.measure-definition.not-cyclic`
- **Summary:** A measure abbreviation leads back to itself.

<a id="CLEF3053"></a><a id="diag.measure.not-in-scope"></a>
#### CLEF3053 (`diag.measure.not-in-scope`)

- **Severity:** `error`
- **Raised by:** `rule.measure.name-defined`
- **Summary:** A measure has in it a name that no measure definition in scope defines.

<a id="CLEF3054"></a><a id="diag.CCS8051"></a>
#### CLEF3054 (`diag.CCS8051`)

- **Severity:** `error`
- **Raised by:** `rule.measure-definition.dimension-agrees`, `rule.measure-definition.scaled-dimension-agrees`
- **Legacy code(s):** `CCS8051`
- **Summary:** A measure definition writes a dimension that the measure it is defined as does not have.

<a id="CLEF3055"></a><a id="diag.dimension.not-in-scope"></a>
#### CLEF3055 (`diag.dimension.not-in-scope`)

- **Severity:** `error`
- **Raised by:** `rule.dimension.name-defined`
- **Summary:** A dimension has in it a name that no dimension definition in scope defines.

<a id="CLEF3056"></a><a id="diag.measure.dimension-bound"></a>
#### CLEF3056 (`diag.measure.dimension-bound`)

- **Severity:** `error`
- **Raised by:** `rule.constraint.dimension.met`
- **Summary:** A measure supplied for a generic parameter does not have the dimension that the parameter is bounded by.

<a id="CLEF3057"></a><a id="diag.CCS8053"></a>
#### CLEF3057 (`diag.CCS8053`)

- **Severity:** `error`
- **Raised by:** `rule.measure-conversion.ratio-exists`
- **Legacy code(s):** `CCS8053`
- **Summary:** A measure conversion is between two measures of one dimension that no ratio is defined between.

<a id="CLEF3058"></a><a id="diag.CCS8054"></a>
#### CLEF3058 (`diag.CCS8054`)

- **Severity:** `error`
- **Raised by:** `rule.measure-conversion.integer-whole`
- **Legacy code(s):** `CCS8054`
- **Summary:** A measure conversion of an integer has a ratio that is not a whole number.

<a id="CLEF3059"></a><a id="diag.CCS8052"></a>
#### CLEF3059 (`diag.CCS8052`)

- **Severity:** `error`
- **Raised by:** `rule.measure-definition.circle-agrees`
- **Legacy code(s):** `CCS8052`
- **Summary:** Scaled measures are defined in a circle, and their scales do not agree.

<a id="CLEF3060"></a><a id="diag.CCS8055"></a>
#### CLEF3060 (`diag.CCS8055`)

- **Severity:** `error`
- **Raised by:** `rule.measure-definition.scale-not-zero`
- **Legacy code(s):** `CCS8055`
- **Summary:** The scale of a scaled measure is zero, or divides by zero.

<a id="CLEF3061"></a><a id="diag.measure-definition.circle-needs-dimension"></a>
#### CLEF3061 (`diag.measure-definition.circle-needs-dimension`)

- **Severity:** `error`
- **Raised by:** `rule.measure-definition.circle-writes-dimension`
- **Summary:** A scaled measure whose definition leads back to it does not write its dimension.

<a id="CLEF3062"></a><a id="diag.measure-conversion.unbound-measures"></a>
#### CLEF3062 (`diag.measure-conversion.unbound-measures`)

- **Severity:** `error`
- **Raised by:** `rule.measure-conversion.at-most-one-unbound`
- **Summary:** A measure conversion has two or more measure variables with no dimension bound.

<a id="CLEF3063"></a><a id="diag.dimension.cyclic-abbreviation"></a>
#### CLEF3063 (`diag.dimension.cyclic-abbreviation`)

- **Severity:** `error`
- **Raised by:** `rule.dimension-definition.not-cyclic`
- **Summary:** A dimension abbreviation leads back to itself.

<a id="CLEF3064"></a><a id="diag.CCS8012"></a>
#### CLEF3064 (`diag.CCS8012`)

- **Severity:** `error`
- **Raised by:** `rule.real-selection.coverage-required`, `rule.transfer-fidelity.lossy-requires-contract`, `rule.width-inference.boundary-coverage`
- **Legacy code(s):** `CCS8012`
- **Summary:** A fixed representation boundary or available target representations cannot cover the analyzed range enclosure of a numeric expression.

<a id="CLEF3065"></a><a id="diag.integer.range-unbounded"></a>
#### CLEF3065 (`diag.integer.range-unbounded`)

- **Severity:** `error`
- **Raised by:** `rule.width-inference.unbounded-refused`
- **Summary:** A reachable integer value has no bounded range enclosure when its concrete representation is committed.

<a id="CLEF3066"></a><a id="diag.CCS8014"></a>
#### CLEF3066 (`diag.CCS8014`)

- **Severity:** `error`
- **Raised by:** `rule.real-selection.suboptimal-boundary-witness`
- **Legacy code(s):** `CCS8014`
- **Summary:** Informational witness reporting that a fixed boundary declaration covers the analyzed range enclosure of a real expression but achieves worse accuracy than another real representation permitted by the compilation target.

<a id="CLEF3067"></a><a id="diag.real.unobservable-range"></a>
#### CLEF3067 (`diag.real.unobservable-range`)

- **Severity:** `error`
- **Raised by:** `rule.real-selection.unobservable-refused`
- **Summary:** A reachable real value (bare or dimensioned) has no observable bounded range enclosure when its concrete representation is committed.

<a id="CLEF3068"></a><a id="diag.rounding.unavailable"></a>
#### CLEF3068 (`diag.rounding.unavailable`)

- **Severity:** `error`
- **Raised by:** `rule.exact-accumulation.no-silent-fallback`, `rule.rounding.unavailable-refused`
- **Summary:** A required rounding discipline is classified as unavailable by the compilation target.

### Expressions, Inference, Patterns, Operators, Collections & CEs (`expressions`)

<a id="CLEF4001"></a><a id="diag.CCS8505"></a>
#### CLEF4001 (`diag.CCS8505`)

- **Severity:** `error`
- **Raised by:** `rule.type-match.untouchable-outer`
- **Legacy code(s):** `CCS8505`
- **Summary:** An arm of a type match attempts to unify an unsolved inference variable allocated outside the type match.

<a id="CLEF4002"></a><a id="diag.CCS8506"></a>
#### CLEF4002 (`diag.CCS8506`)

- **Severity:** `error`
- **Raised by:** `rule.type-match.expected-type`
- **Legacy code(s):** `CCS8506`
- **Summary:** A type match whose arm result types depend on the matched type parameter lacks an explicit expected or return type annotation.

<a id="CLEF4003"></a><a id="diag.CCS8507"></a>
#### CLEF4003 (`diag.CCS8507`)

- **Severity:** `error`
- **Raised by:** `rule.type-match.exhaustive`
- **Legacy code(s):** `CCS8507`
- **Summary:** A type match does not cover every member of the scrutinee's closed-set constraint.

<a id="CLEF4004"></a><a id="diag.CCS8508"></a>
#### CLEF4004 (`diag.CCS8508`)

- **Severity:** `error`
- **Raised by:** `rule.type-match.no-dead-arm`
- **Legacy code(s):** `CCS8508`
- **Summary:** An arm of a type match is unreachable because every member it could match is already covered by earlier arms.

<a id="CLEF4005"></a><a id="diag.CCS8509"></a>
#### CLEF4005 (`diag.CCS8509`)

- **Severity:** `error`
- **Raised by:** `rule.type-match.overlap-gluing`
- **Legacy code(s):** `CCS8509`
- **Summary:** Two overlapping arms of a type match are misordered or not proved equivalent on their incomparable overlap.

<a id="CLEF4006"></a><a id="diag.CCS8512"></a>
#### CLEF4006 (`diag.CCS8512`)

- **Severity:** `error`
- **Raised by:** `rule.type-match.constrained-scrutinee`
- **Legacy code(s):** `CCS8512`
- **Summary:** The scrutinee of a type match is not an in-scope generic parameter carrying a closed-set constraint.

<a id="CLEF4007"></a><a id="diag.CCS8503"></a>
#### CLEF4007 (`diag.CCS8503`)

- **Severity:** `error`
- **Raised by:** `rule.type-match.no-coeffect-dispatch`, `rule.type-match.static-guard`
- **Legacy code(s):** `CCS8503`
- **Summary:** A type match attempts to branch on an unobservable coeffect (such as numeric width, placement, or access kind) or uses an impure or runtime-dependent `when` guard.

<a id="CLEF4008"></a><a id="diag.comparison.not-comparable"></a>
#### CLEF4008 (`diag.comparison.not-comparable`)

- **Severity:** `error`
- **Raised by:** `rule.compare.ordered-type`, `rule.comparison.element-refused`, `rule.comparison.field-refused`, `rule.comparison.function-refused`, `rule.comparison.incremental-refused`, `rule.comparison.lazy-refused`, `rule.comparison.observable-refused`, `rule.comparison.sequence-refused`, `rule.constraint.comparison.met`, `rule.constraint.equality.met`, `rule.incremental.equality-required`, `rule.min-max.ordered-type`, `rule.no-comparison.ordering-refused`, `rule.no-equality.comparison-refused`, `rule.ordering.refused-through-elements`
- **Summary:** A comparison is applied to operands of a type that has none.

<a id="CLEF4009"></a><a id="diag.comparison-traits.invalid-combination"></a>
#### CLEF4009 (`diag.comparison-traits.invalid-combination`)

- **Severity:** `error`
- **Raised by:** `rule.comparison-traits.valid-combinations`
- **Summary:** A type definition combines equality or comparison traits in a contradictory or incomplete way.

<a id="CLEF4010"></a><a id="diag.custom-comparison.missing-member"></a>
#### CLEF4010 (`diag.custom-comparison.missing-member`)

- **Severity:** `error`
- **Raised by:** `rule.custom-comparison.member-required`, `rule.custom-equality.member-required`
- **Summary:** A type definition with `customEquality` or `customComparison` does not declare the required `static member (=)` or `static member CompareTo` with the required signature.

<a id="CLEF4011"></a><a id="diag.CCS8470"></a>
#### CLEF4011 (`diag.CCS8470`)

- **Severity:** `error`
- **Raised by:** `rule.ce.and-bang.no-write-conflict`
- **Legacy code(s):** `CCS8470`
- **Summary:** A sibling `and!` arm writes to outer mutable storage that another sibling `and!` arm reads or writes.

<a id="CLEF4012"></a><a id="diag.CCS8490"></a>
#### CLEF4012 (`diag.CCS8490`)

- **Severity:** `error`
- **Raised by:** `rule.ce.type-directed-dispatch`
- **Legacy code(s):** `CCS8490`
- **Summary:** A computation expression builder has no matching overload or `Source` lift for the inferred operand type.

<a id="CLEF4013"></a><a id="diag.CCS8492"></a>
#### CLEF4013 (`diag.CCS8492`)

- **Severity:** `error`
- **Raised by:** `rule.ce.builder-resolved`
- **Legacy code(s):** `CCS8492`
- **Summary:** A computation expression builder expression does not resolve to a valid module or record builder.

<a id="CLEF4014"></a><a id="diag.CCS8493"></a>
#### CLEF4014 (`diag.CCS8493`)

- **Severity:** `error`
- **Raised by:** `rule.ce.no-ambiguity`, `rule.interpolated-string.handler-unambiguous`
- **Legacy code(s):** `CCS8493`
- **Summary:** Two or more equally specific builder overloads match a computation expression operation.

<a id="CLEF4015"></a><a id="diag.literal-definition.not-constant"></a>
#### CLEF4015 (`diag.literal-definition.not-constant`)

- **Severity:** `error`
- **Raised by:** `rule.literal-definition.constant`
- **Summary:** The defining expression of a literal definition is not a literal, an enumeration constant, the name of a literal definition or a constant expression over such names, or it has no value.

<a id="CLEF4016"></a><a id="diag.use.escapes-scope"></a>
#### CLEF4016 (`diag.use.escapes-scope`)

- **Severity:** `error`
- **Raised by:** `rule.use.derived-borrow-no-escape`, `rule.use.no-escape`
- **Summary:** A name bound by `use` escapes the body of the `use` binding, outliving its disposal.

<a id="CLEF4017"></a><a id="diag.use.not-disposable"></a>
#### CLEF4017 (`diag.use.not-disposable`)

- **Severity:** `error`
- **Raised by:** `rule.use.requires-disposable`
- **Summary:** The defining expression of a `use` binding has a type with no statically known disposal cleanup.

<a id="CLEF4018"></a><a id="diag.sequential.value-dropped"></a>
#### CLEF4018 (`diag.sequential.value-dropped`)

- **Severity:** `error`
- **Raised by:** `rule.for.body-is-unit`, `rule.module.do.unit-type`, `rule.sequential.first-is-unit`
- **Summary:** The first part of a sequential expression, or the body of a loop, has a type other than the unit type, so its value would be dropped.

<a id="CLEF4019"></a><a id="diag.enumeration.constant-twice"></a>
#### CLEF4019 (`diag.enumeration.constant-twice`)

- **Severity:** `error`
- **Raised by:** `rule.enumeration.constant-names-differ`
- **Summary:** Two constants of one enumeration have the same name.

<a id="CLEF4020"></a><a id="diag.enumeration.constant-value"></a>
#### CLEF4020 (`diag.enumeration.constant-value`)

- **Severity:** `error`
- **Raised by:** `rule.enumeration.constant-value`
- **Summary:** A constant of an enumeration is given something that is not a constant expression over the constants written before it and literal definitions or a character literal, or the constants of one enumeration are not all given the same of the two.

<a id="CLEF4021"></a><a id="diag.enumeration.constant-not-computable"></a>
#### CLEF4021 (`diag.enumeration.constant-not-computable`)

- **Severity:** `error`
- **Raised by:** `rule.enumeration.constant-computable`
- **Summary:** The header function at the position of a constant, or the constant expression written for a constant, has no value.

<a id="CLEF4022"></a><a id="diag.enumeration.constant-without-value"></a>
#### CLEF4022 (`diag.enumeration.constant-without-value`)

- **Severity:** `error`
- **Raised by:** `rule.enumeration.constant-without-value`
- **Summary:** A constant of an enumeration is written with no value where nothing gives it one: the enumeration has no header function, or a constant before it has a value.

<a id="CLEF4023"></a><a id="diag.enumeration.header-form"></a>
#### CLEF4023 (`diag.enumeration.header-form`)

- **Severity:** `error`
- **Raised by:** `rule.enumeration.header.form`
- **Summary:** The header function of an enumeration is not `fun i -> e` with one name and a constant expression that names nothing but that name and literal definitions.

<a id="CLEF4024"></a><a id="diag.CCS8513"></a>
#### CLEF4024 (`diag.CCS8513`)

- **Severity:** `error`
- **Raised by:** `rule.recursive.finite-instantiations`, `rule.recursive.instantiation-not-growing`
- **Legacy code(s):** `CCS8513`
- **Summary:** A recursive function is used, within its own definition, at a type that grows at each use.

<a id="CLEF4025"></a><a id="diag.type-application.argument-count"></a>
#### CLEF4025 (`diag.type-application.argument-count`)

- **Severity:** `error`
- **Raised by:** `rule.type-application.argument-count`
- **Summary:** A type application has a number of arguments different from the number of generic parameters its definition lists.

<a id="CLEF4026"></a><a id="diag.type-application.no-list"></a>
#### CLEF4026 (`diag.type-application.no-list`)

- **Severity:** `error`
- **Raised by:** `rule.type-application.listed-only`
- **Summary:** Type arguments are written on a name whose definition lists no generic parameters.

<a id="CLEF4027"></a><a id="diag.inline.recursive"></a>
#### CLEF4027 (`diag.inline.recursive`)

- **Severity:** `error`
- **Raised by:** `rule.inline.not-recursive`
- **Summary:** A recursive definition is written with `inline`.

<a id="CLEF4028"></a><a id="diag.while-bang.outside-ce"></a>
#### CLEF4028 (`diag.while-bang.outside-ce`)

- **Severity:** `error`
- **Raised by:** `rule.while-bang.in-ce-only`
- **Summary:** A `while!` loop is written outside a computation expression.

<a id="CLEF4029"></a><a id="diag.CCS8020"></a>
#### CLEF4029 (`diag.CCS8020`)

- **Severity:** `error`
- **Raised by:** `rule.access-kind.write-permitted`, `rule.assignment.mutable-only`, `rule.atomic.requires-read-write`, `rule.borrow.mutable-for-write`, `rule.element-assignment.mutable-only`, `rule.field-assignment.mutable-only`, `rule.js-boundary.read-only-write-refused`, `rule.region.flash-read-only`, `rule.struct.mutable-field-needs-mutable-owner`
- **Legacy code(s):** `CCS8020`
- **Summary:** Something is stored where storing is not permitted.

<a id="CLEF4030"></a><a id="diag.CCS8021"></a>
#### CLEF4030 (`diag.CCS8021`)

- **Severity:** `error`
- **Raised by:** `rule.access-kind.read-permitted`
- **Legacy code(s):** `CCS8021`
- **Summary:** A read is performed on storage, a reference, or a view whose access kind does not permit reading.

<a id="CLEF4031"></a><a id="diag.CCS8022"></a>
#### CLEF4031 (`diag.CCS8022`)

- **Severity:** `error`
- **Raised by:** `rule.access-kind.narrowing-only`, `rule.js-boundary.no-widening`
- **Legacy code(s):** `CCS8022`
- **Summary:** A permission conversion attempts to widen an access kind or switch between `ReadOnly` and `WriteOnly`.

<a id="CLEF4032"></a><a id="diag.power.measure-needs-constant"></a>
#### CLEF4032 (`diag.power.measure-needs-constant`)

- **Severity:** `error`
- **Raised by:** `rule.power.measure-needs-constant`
- **Summary:** The base of a power has a measure other than `1`, and its exponent is not one whose value is known when the program is compiled.

<a id="CLEF4033"></a><a id="diag.operator-definition.first-character"></a>
#### CLEF4033 (`diag.operator-definition.first-character`)

- **Severity:** `error`
- **Raised by:** `rule.operator-definition.first-character`
- **Summary:** An operator definition names an operator that does not begin with `*`, `/`, `%`, `+`, `-`, `^`, `=`, `<`, `>`, `|` or `&`.

<a id="CLEF4034"></a><a id="diag.operator-definition.language-operator"></a>
#### CLEF4034 (`diag.operator-definition.language-operator`)

- **Severity:** `error`
- **Raised by:** `rule.composition.not-definable`, `rule.operator-definition.not-language-operator`, `rule.pipe.not-definable`
- **Summary:** An operator definition names an operator that the language defines.

<a id="CLEF4035"></a><a id="diag.power.measure-exponent-no-value"></a>
#### CLEF4035 (`diag.power.measure-exponent-no-value`)

- **Severity:** `error`
- **Raised by:** `rule.power.measure-exponent-has-value`
- **Summary:** The exponent of a power on a base with a measure other than `1` is a constant expression that has no value.

<a id="CLEF4036"></a><a id="diag.real-constant.no-value"></a>
#### CLEF4036 (`diag.real-constant.no-value`)

- **Severity:** `error`
- **Raised by:** `rule.elementary.tan.constant-pole-refused`, `rule.real-constant.must-have-value`
- **Summary:** A real constant expression has no value on the real numbers.

<a id="CLEF4037"></a><a id="diag.operator-member.ambiguous"></a>
#### CLEF4037 (`diag.operator-member.ambiguous`)

- **Severity:** `error`
- **Raised by:** `rule.operator-member.unambiguous`
- **Summary:** Both operand types of a binary operator define a matching static member for that operator.

<a id="CLEF4038"></a><a id="diag.operator-member.excluded"></a>
#### CLEF4038 (`diag.operator-member.excluded`)

- **Severity:** `error`
- **Raised by:** `rule.operator-member.excluded`
- **Summary:** A type definition declares a static member for a language operator that cannot be defined as an operator member.

<a id="CLEF4039"></a><a id="diag.pattern.names"></a>
#### CLEF4039 (`diag.pattern.names`)

- **Severity:** `error`
- **Raised by:** `rule.pattern.name-once`, `rule.pattern.or.same-names`
- **Summary:** A pattern binds one name twice, or the alternatives of an or pattern do not bind the same names.

<a id="CLEF4040"></a><a id="diag.pattern.refutable"></a>
#### CLEF4040 (`diag.pattern.refutable`)

- **Severity:** `error`
- **Raised by:** `rule.definition.pattern-irrefutable`, `rule.function.pattern-irrefutable`
- **Summary:** A pattern that some value does not match is written where there is no other arm.

<a id="CLEF4041"></a><a id="diag.active-pattern.multi-case-partial"></a>
#### CLEF4041 (`diag.active-pattern.multi-case-partial`)

- **Severity:** `error`
- **Raised by:** `rule.active-pattern.no-multi-case-partial`
- **Summary:** An active pattern defines more than one case and also ends with `_`.

<a id="CLEF4042"></a><a id="diag.active-pattern.not-pure"></a>
#### CLEF4042 (`diag.active-pattern.not-pure`)

- **Severity:** `error`
- **Raised by:** `rule.active-pattern.must-be-pure`
- **Summary:** The body of an active pattern function is not pure.

<a id="CLEF4043"></a><a id="diag.pattern.attribute-not-allowed"></a>
#### CLEF4043 (`diag.pattern.attribute-not-allowed`)

- **Severity:** `error`
- **Raised by:** `rule.pattern.attributes-parameters-only`
- **Summary:** An attribute (`[<Attr>]`) is attached to a pattern outside a function or extern parameter position.

<a id="CLEF4044"></a><a id="diag.CCS8702"></a>
#### CLEF4044 (`diag.CCS8702`)

- **Severity:** `error`
- **Raised by:** `rule.copy-and-update.some-record`, `rule.field-access.some-record`, `rule.record-expression.field-exists`
- **Legacy code(s):** `CCS8702`
- **Summary:** A field is named that no record definition in scope has.

<a id="CLEF4045"></a><a id="diag.CCS8703"></a>
#### CLEF4045 (`diag.CCS8703`)

- **Severity:** `error`
- **Raised by:** `rule.copy-and-update.one-record`, `rule.field-access.one-record`, `rule.record-expression.one-record`
- **Legacy code(s):** `CCS8703`
- **Summary:** No one record definition in scope has every field named.

<a id="CLEF4046"></a><a id="diag.CCS8705"></a>
#### CLEF4046 (`diag.CCS8705`)

- **Severity:** `error`
- **Raised by:** `rule.record-expression.complete`
- **Legacy code(s):** `CCS8705`
- **Summary:** A record expression leaves out a field of its record type.

<a id="CLEF4047"></a><a id="diag.record.field-twice"></a>
#### CLEF4047 (`diag.record.field-twice`)

- **Severity:** `error`
- **Raised by:** `rule.anonymous-record.field-once`, `rule.record-expression.field-once`, `rule.record.field-names-differ`
- **Summary:** One field name is written twice in a record definition, a record expression or a record pattern.

<a id="CLEF4048"></a><a id="diag.record.no-such-field"></a>
#### CLEF4048 (`diag.record.no-such-field`)

- **Severity:** `error`
- **Raised by:** `rule.field-access.field-exists`, `rule.pattern.record.type`
- **Summary:** A field is named that the type it is asked of does not have, or that type is not a record type.

<a id="CLEF4049"></a><a id="diag.no-copy.implicit-copy"></a>
#### CLEF4049 (`diag.no-copy.implicit-copy`)

- **Severity:** `error`
- **Raised by:** `rule.no-copy.no-implicit-copy`
- **Summary:** A value of a type with the `noCopy` trait is implicitly copied by binding, passing, capturing, or placing it as an element.

<a id="CLEF4050"></a><a id="diag.CCS8009"></a>
#### CLEF4050 (`diag.CCS8009`)

- **Severity:** `error`
- **Raised by:** `rule.scope.name-used-in-scope`
- **Legacy code(s):** `CCS8009`
- **Summary:** A name is used where nothing gives it a meaning.

<a id="CLEF4051"></a><a id="diag.yield.outside-sequence-expression"></a>
#### CLEF4051 (`diag.yield.outside-sequence-expression`)

- **Severity:** `error`
- **Raised by:** `rule.yield.only-in-sequence-expression`
- **Summary:** A yield expression is written where no sequence expression encloses it.

<a id="CLEF4052"></a><a id="diag.interpolated-string.hole-type"></a>
#### CLEF4052 (`diag.interpolated-string.hole-type`)

- **Severity:** `error`
- **Raised by:** `rule.interpolated-string.hole-type`
- **Summary:** A hole of an interpolated string has a type other than `string`, `char`, `bool` or a numeric type.

<a id="CLEF4053"></a><a id="diag.union.case-count"></a>
#### CLEF4053 (`diag.union.case-count`)

- **Severity:** `error`
- **Raised by:** `rule.union-case.argument-count`
- **Summary:** A case is written with a number of arguments, or of patterns, different from the number of its fields.

<a id="CLEF4054"></a><a id="diag.union.case-not-uppercase"></a>
#### CLEF4054 (`diag.union.case-not-uppercase`)

- **Severity:** `error`
- **Raised by:** `rule.union.case-name-uppercase`
- **Summary:** The name of a case begins with a character that is not an uppercase letter.

<a id="CLEF4055"></a><a id="diag.union.case-twice"></a>
#### CLEF4055 (`diag.union.case-twice`)

- **Severity:** `error`
- **Raised by:** `rule.union.case-names-differ`
- **Summary:** Two cases of one union definition have the same name.

<a id="CLEF4056"></a><a id="diag.union.field-twice"></a>
#### CLEF4056 (`diag.union.field-twice`)

- **Severity:** `error`
- **Raised by:** `rule.pattern.union-case.by-field-name.field-once`
- **Summary:** A case pattern names one field twice.

<a id="CLEF4057"></a><a id="diag.union.no-such-field"></a>
#### CLEF4057 (`diag.union.no-such-field`)

- **Severity:** `error`
- **Raised by:** `rule.pattern.union-case.by-field-name.field-exists`
- **Summary:** A case pattern names a field that the case does not have.

<a id="CLEF4058"></a><a id="diag.union.no-such-case"></a>
#### CLEF4058 (`diag.union.no-such-case`)

- **Severity:** `error`
- **Raised by:** `rule.union-case.qualified.case-exists`
- **Summary:** A case is written after the name of a union type that has no case of that name.

<a id="CLEF4059"></a><a id="diag.require-qualified-access.case-alone"></a>
#### CLEF4059 (`diag.require-qualified-access.case-alone`)

- **Severity:** `error`
- **Raised by:** `rule.comparison-union.cases-always-qualified`, `rule.require-qualified-access.case-alone-in-pattern`
- **Summary:** A pattern is the name alone of a case of a union that has the `requireQualifiedAccess` trait, on a value of that union.

<a id="CLEF4060"></a><a id="diag.anonymous-copy-and-update.unknown-source"></a>
#### CLEF4060 (`diag.anonymous-copy-and-update.unknown-source`)

- **Severity:** `error`
- **Raised by:** `rule.anonymous-copy-and-update.known-source`
- **Summary:** Unification of a definition leaves the source expression of an anonymous copy-and-update expression as an unfixed type variable rather than a concrete record or anonymous record type.

<a id="CLEF4061"></a><a id="diag.use.manual-dispose"></a>
#### CLEF4061 (`diag.use.manual-dispose`)

- **Severity:** `error`
- **Raised by:** `rule.use.no-manual-dispose`
- **Summary:** A program manually invokes `Dispose` on a resource owned by an enclosing `use` binding before deterministic scope exit.

<a id="CLEF4062"></a><a id="diag.CCS8379"></a>
#### CLEF4062 (`diag.CCS8379`)

- **Severity:** `error`
- **Raised by:** `rule.reactor.associative-join`
- **Legacy code(s):** `CCS8379`
- **Summary:** A parallel reactor join's `combine` function lacks a discharged associativity law via `prove` and `Proof.equals`/`Proof.equalsPointwise`, or its port fractional permissions fail to rejoin to `1` in `QF_LRA`.

### Erasable Contracts & Proof Obligations (`contracts`)

<a id="CLEF5001"></a><a id="diag.CCS8485"></a>
#### CLEF5001 (`diag.CCS8485`)

- **Severity:** `error`
- **Raised by:** `rule.lemma.only-in-prove`, `rule.pat-protocol.ghost-state-erased`, `rule.prove-let.not-in-check-predicate`, `rule.prove-let.not-in-executable`, `rule.require-let.not-in-executable`, `rule.require.predicate-not-in-executable`, `rule.view.disjoint.erased-only`, `rule.view.soa5-predicates-erased-only`
- **Legacy code(s):** `CCS8485`
- **Summary:** A name that exists only for contracts is used in a context that does not permit it.

<a id="CLEF5002"></a><a id="diag.CCS8484"></a>
#### CLEF5002 (`diag.CCS8484`)

- **Severity:** `error`
- **Raised by:** `rule.check.not-in-contract`, `rule.contracts.position-permitted`, `rule.invariant.type.irrefutable-and-bool`
- **Legacy code(s):** `CCS8484`
- **Summary:** A contract clause is written in a position that does not permit it.

<a id="CLEF5003"></a><a id="diag.CCS8480"></a>
#### CLEF5003 (`diag.CCS8480`)

- **Severity:** `error`
- **Raised by:** `rule.contract.pure`
- **Legacy code(s):** `CCS8480`
- **Summary:** An expression in a contract is not pure.

<a id="CLEF5004"></a><a id="diag.CCS8481"></a>
#### CLEF5004 (`diag.CCS8481`)

- **Severity:** `error`
- **Raised by:** `rule.contract.partial-proved`
- **Legacy code(s):** `CCS8481`
- **Summary:** A partial operation in a contract is not proved to have operands it gives a value for.

<a id="CLEF5005"></a><a id="diag.CCS8486"></a>
#### CLEF5005 (`diag.CCS8486`)

- **Severity:** `error`
- **Raised by:** `rule.recursive.decreases-in-contract`
- **Legacy code(s):** `CCS8486`
- **Summary:** A recursive function used in a contract has no `decreases` clause.

<a id="CLEF5006"></a><a id="diag.CCS8489"></a>
#### CLEF5006 (`diag.CCS8489`)

- **Severity:** `error`
- **Raised by:** `rule.invariant.type.nominal-only`
- **Legacy code(s):** `CCS8489`
- **Summary:** A type-attached invariant is written on a type definition that does not admit one (such as an enumeration or a type abbreviation).

### Modules, Signatures, Attributes & Entry Points (`modules`)

<a id="CLEF6001"></a><a id="diag.accessibility.less-accessible-type"></a>
#### CLEF6001 (`diag.accessibility.less-accessible-type`)

- **Severity:** `error`
- **Raised by:** `rule.accessibility.no-leak`
- **Summary:** A declaration exposes a type that is less accessible than the declaration itself.

<a id="CLEF6002"></a><a id="diag.accessibility.not-accessible"></a>
#### CLEF6002 (`diag.accessibility.not-accessible`)

- **Severity:** `error`
- **Raised by:** `rule.accessibility.enforced`
- **Summary:** A program refers to a declaration or member whose accessibility does not permit access from that location.

<a id="CLEF6003"></a><a id="diag.CCS0040"></a>
#### CLEF6003 (`diag.CCS0040`)

- **Severity:** `error`
- **Raised by:** `rule.attribute.removed-hard-cutover`, `rule.incremental.cutoff-attribute-retired`
- **Legacy code(s):** `CCS0040`
- **Summary:** A program applies a moved or pruned F#/CLR attribute (`RemovedAttribute`), citing the native Clef surface where one exists.

<a id="CLEF6004"></a><a id="diag.CCS8900"></a>
#### CLEF6004 (`diag.CCS8900`)

- **Severity:** `error`
- **Raised by:** `rule.attribute.must-use`
- **Legacy code(s):** `CCS8900`
- **Summary:** A caller discards a return value marked `[<MustUse>]` without binding it or explicitly passing it to `ignore`.

<a id="CLEF6005"></a><a id="diag.attribute.unknown"></a>
#### CLEF6005 (`diag.attribute.unknown`)

- **Severity:** `error`
- **Raised by:** `rule.attribute.closed-user-set`
- **Summary:** User code applies an attribute outside the 14 recognized user-usable attributes, or applies one of the 3 `Clef.Core`-reserved prelude markers.

<a id="CLEF6006"></a><a id="diag.module.duplicate-declaration"></a>
#### CLEF6006 (`diag.module.duplicate-declaration`)

- **Severity:** `error`
- **Raised by:** `rule.module.no-duplicate-declaration`
- **Summary:** Two declarations in the same module path define the same value, function, type, or nested module name.

<a id="CLEF6007"></a><a id="diag.module.measure-or-dimension-position"></a>
#### CLEF6007 (`diag.module.measure-or-dimension-position`)

- **Severity:** `error`
- **Raised by:** `rule.module.dimension-and-measure-placement`
- **Summary:** A `dimension` or `measure` definition appears outside module-level or signature declaration position.

<a id="CLEF6008"></a><a id="diag.module.open-require-qualified"></a>
#### CLEF6008 (`diag.module.open-require-qualified`)

- **Severity:** `error`
- **Raised by:** `rule.module.require-qualified-access.no-open`
- **Summary:** An `open` import declaration names a module carrying the `requireQualifiedAccess` module trait.

<a id="CLEF6009"></a><a id="diag.module.unresolved-type-variable"></a>
#### CLEF6009 (`diag.module.unresolved-type-variable`)

- **Severity:** `error`
- **Raised by:** `rule.module.let.no-left-over-type`
- **Summary:** A non-generalizable module-level `let` binding leaves a type or measure variable unfixed after checking the enclosing module.

<a id="CLEF6010"></a><a id="diag.entry-point.invalid"></a>
#### CLEF6010 (`diag.entry-point.invalid`)

- **Severity:** `error`
- **Raised by:** `rule.entry-point.placement-and-type`
- **Summary:** A native executable declares more than one `[<EntryPoint>]` function, places `[<EntryPoint>]` outside the last declaration of the last source file, attaches it to a member, gives it an incompatible signature, or omits a `module` header on a file other than the last source file of an executable.

<a id="CLEF6011"></a><a id="diag.entry-point.mode-conflict"></a>
#### CLEF6011 (`diag.entry-point.mode-conflict`)

- **Severity:** `error`
- **Raised by:** `rule.entry-point.jsir-module-export`, `rule.entry-point.library-conflict`
- **Summary:** A program declares `[<EntryPoint>]` in a `library` or `--target jsir` module-export build where no single process entry point exists.

<a id="CLEF6012"></a><a id="diag.CCS8460"></a>
#### CLEF6012 (`diag.CCS8460`)

- **Severity:** `error`
- **Raised by:** `rule.signature.abstract-type.default-comparison`, `rule.signature.conformance`, `rule.signature.hides-unlisted`
- **Legacy code(s):** `CCS8460`
- **Summary:** A module implementation does not conform to its module signature, or a client accesses a member not exported by the signature.

<a id="CLEF6013"></a><a id="diag.CCS8461"></a>
#### CLEF6013 (`diag.CCS8461`)

- **Severity:** `error`
- **Raised by:** `rule.signature.abstract-type.opaque`, `rule.type-extension.optional.no-abstract-internals`
- **Legacy code(s):** `CCS8461`
- **Summary:** A client attempts to inspect or construct the hidden representation of an abstract type exposed through a module signature.

<a id="CLEF6014"></a><a id="diag.inline-callback.non-parameter-position"></a>
#### CLEF6014 (`diag.inline-callback.non-parameter-position`)

- **Severity:** `error`
- **Raised by:** `rule.inline-callback.parameter-only`
- **Summary:** An `inline` function type annotation is written in a return type, stored record/union field, or other non-parameter position.

### Representation, Regions, Concurrency, Atomics, FFI, MMIO, JSIR & Durability (`representation`)

<a id="CLEF7001"></a><a id="diag.atomic.unsupported-representation"></a>
#### CLEF7001 (`diag.atomic.unsupported-representation`)

- **Severity:** `error`
- **Raised by:** `rule.atomic.target-hardware-supported`
- **Summary:** The settled representation or alignment of the target cell's type cannot be accessed atomically on the selected compilation target.

<a id="CLEF7002"></a><a id="diag.borrow.aliasing-write"></a>
#### CLEF7002 (`diag.borrow.aliasing-write`)

- **Severity:** `error`
- **Raised by:** `rule.borrow.no-aliasing-write`
- **Summary:** Two overlapping borrows are active at once where at least one permits writing (`byref` or `outref`).

<a id="CLEF7003"></a><a id="diag.borrow.escapes-scope"></a>
#### CLEF7003 (`diag.borrow.escapes-scope`)

- **Severity:** `error`
- **Raised by:** `rule.borrow.no-escape`, `rule.borrow.ref-return-no-local`
- **Summary:** A `byref`, `inref`, or `outref` reference outlives the storage it borrows, or is stored in a heap/escaping value or closure.

<a id="CLEF7004"></a><a id="diag.CCS8424"></a>
#### CLEF7004 (`diag.CCS8424`)

- **Severity:** `error`
- **Raised by:** `rule.ffi.buffer-extent`
- **Legacy code(s):** `CCS8424`
- **Summary:** An FFI buffer crossing fails its extent bound (`0 <= count <= extent`), target integer-width exactness, or exclusion of interior `0x00` bytes on an uncounted NUL-terminated string.

<a id="CLEF7005"></a><a id="diag.CCS8425"></a>
#### CLEF7005 (`diag.CCS8425`)

- **Severity:** `error`
- **Raised by:** `rule.ffi.buffer-retention`
- **Legacy code(s):** `CCS8425`
- **Summary:** A zero-copy FFI buffer's backing storage does not dominate a declared foreign retention interval, or a borrowed foreign view is used past its owner invalidation frontier.

<a id="CLEF7006"></a><a id="diag.CCS8426"></a>
#### CLEF7006 (`diag.CCS8426`)

- **Severity:** `error`
- **Raised by:** `rule.ffi.buffer-access`
- **Legacy code(s):** `CCS8426`
- **Summary:** Concurrent or aliased mutation conflicts with the declared `ReadOnly` or `ReadWrite` access discipline of an FFI buffer crossing.

<a id="CLEF7007"></a><a id="diag.CCS8427"></a>
#### CLEF7007 (`diag.CCS8427`)

- **Severity:** `error`
- **Raised by:** `rule.ffi.buffer-absence`
- **Legacy code(s):** `CCS8427`
- **Summary:** `None` is passed to an optional foreign buffer parameter without an admitted absence contract.

<a id="CLEF7008"></a><a id="diag.ffi.handle-misuse"></a>
#### CLEF7008 (`diag.ffi.handle-misuse`)

- **Severity:** `error`
- **Raised by:** `rule.ffi.fn-ptr-requires-function`, `rule.ffi.handle-opaque`
- **Summary:** A program attempts arithmetic, dereferencing, or unchecked conversion on `CHandle<'T>`, or instantiates or forms `FnPtr<'F>` illegally.

<a id="CLEF7009"></a><a id="diag.rpc.deadlock-cycle"></a>
#### CLEF7009 (`diag.rpc.deadlock-cycle`)

- **Severity:** `error`
- **Raised by:** `rule.rpc.deadlock-refused`
- **Summary:** A synchronous inter-actor call participates in a cycle proved to permit simultaneous blocking without an explicit supervised contract, or declares an `[<RpcPriority>]` contradicting required blocking dependencies.

<a id="CLEF7010"></a><a id="diag.rpc.unresolved-wait"></a>
#### CLEF7010 (`diag.rpc.unresolved-wait`)

- **Severity:** `error`
- **Raised by:** `rule.rpc.unresolved-supervised`
- **Summary:** A synchronous inter-actor call has unresolved routing or an unproved candidate wait cycle and lowers to supervised timeout execution.

<a id="CLEF7011"></a><a id="diag.durability.capability-missing"></a>
#### CLEF7011 (`diag.durability.capability-missing`)

- **Severity:** `error`
- **Raised by:** `rule.durability.capability-required`
- **Summary:** A program requiring the durability coeffect targets a platform lacking declared non-volatile storage, atomic commit, digest, or 256-bit authenticated sealing capability.

<a id="CLEF7012"></a><a id="diag.CCS8471"></a>
#### CLEF7012 (`diag.CCS8471`)

- **Severity:** `error`
- **Raised by:** `rule.fractional.full-share-at-exit`, `rule.memory.hosted-dynamic-ownership-recombined`
- **Legacy code(s):** `CCS8471`
- **Summary:** Split fractional permission shares fail to recombine to `1` before `use`/`use!` scope exit or resource disposal.

<a id="CLEF7013"></a><a id="diag.CCS8472"></a>
#### CLEF7013 (`diag.CCS8472`)

- **Severity:** `error`
- **Raised by:** `rule.fractional.no-write-only-split`
- **Legacy code(s):** `CCS8472`
- **Summary:** A program attempts to fractionally split a `WriteOnly` capability across concurrent arms without disjoint sub-slicing.

<a id="CLEF7014"></a><a id="diag.CCS8473"></a>
#### CLEF7014 (`diag.CCS8473`)

- **Severity:** `error`
- **Raised by:** `rule.execution-lane.parallel-constraint`
- **Legacy code(s):** `CCS8473`
- **Summary:** A region constrained to a parallel execution lane (`Tensor` or `Inet`) contains a sequential-lane anchor or conflicting mutable alias.

<a id="CLEF7015"></a><a id="diag.js-boundary.misuse"></a>
#### CLEF7015 (`diag.js-boundary.misuse`)

- **Severity:** `error`
- **Raised by:** `rule.js-boundary.grade-isolation`, `rule.js-boundary.no-subsumption-or-ops`
- **Summary:** A program applies an operation or implicit coercion to `JsValue` or `JsRef<'T>`, constructs a foreign value outside a declared boundary function, or violates a project's boundary-grade-zero isolation requirement.

<a id="CLEF7016"></a><a id="diag.CCS8475"></a>
#### CLEF7016 (`diag.CCS8475`)

- **Severity:** `error`
- **Raised by:** `rule.negative-fractional.strict-linearity`
- **Legacy code(s):** `CCS8475`
- **Summary:** A `Neg<'A>` or `Frac<'A>` value is dropped (multiplicity 0) or duplicated (multiplicity > 1) on a reachable path (`LinearInverseMultiplicityError`).

<a id="CLEF7017"></a><a id="diag.CCS8476"></a>
#### CLEF7017 (`diag.CCS8476`)

- **Severity:** `error`
- **Raised by:** `rule.negative-fractional.no-residual-escape`
- **Legacy code(s):** `CCS8476`
- **Summary:** An uncancelled `Neg<'A>` or `Frac<'A>` value escapes `main`, an FFI boundary, or a non-reversible entry point (`UncancelledNegativeResidual`).

<a id="CLEF7018"></a><a id="diag.CCS8477"></a>
#### CLEF7018 (`diag.CCS8477`)

- **Severity:** `error`
- **Raised by:** `rule.fractional.tiered-discharge`
- **Legacy code(s):** `CCS8477`
- **Summary:** The two values of a `Frac.discharge` are proved never to be equal (`FractionalValueDischargeUnsat`).

<a id="CLEF7019"></a><a id="diag.CCS8478"></a>
#### CLEF7019 (`diag.CCS8478`)

- **Severity:** `error`
- **Raised by:** `rule.negative.adjoint-exactness`
- **Legacy code(s):** `CCS8478`
- **Summary:** `Neg.adjoint` is applied over lossy floating-point or posit rounding without an explicit exactness witness (`NumericalReversalUnwitnessed`).

<a id="CLEF7020"></a><a id="diag.CCS8030"></a>
#### CLEF7020 (`diag.CCS8030`)

- **Severity:** `error`
- **Raised by:** `rule.platform-bindings.sys-unavailable-on-jsir`
- **Legacy code(s):** `CCS8030`
- **Summary:** A platform intrinsic is reached when compiling for a target that does not provide it (such as `Sys.*` on the JSIR pathway).

<a id="CLEF7021"></a><a id="diag.resource.unpaired-exit"></a>
#### CLEF7021 (`diag.resource.unpaired-exit`)

- **Severity:** `error`
- **Raised by:** `rule.platform-bindings.explicit-release-required`
- **Summary:** An owned foreign handle acquired under a resource descriptor leaves an admitted exit path without an explicit invocation of its declared release binding, or is used after release.

<a id="CLEF7022"></a><a id="diag.CCS8066"></a>
#### CLEF7022 (`diag.CCS8066`)

- **Severity:** `error`
- **Raised by:** `rule.quotation.compile-time-only`
- **Legacy code(s):** `CCS8066`
- **Summary:** A quotation `<@ ... @>` is used as a runtime value rather than in a compile-time predicate or descriptor position.

<a id="CLEF7023"></a><a id="diag.CCS8209"></a>
#### CLEF7023 (`diag.CCS8209`)

- **Severity:** `error`
- **Raised by:** `rule.mmio.declaration-well-formed`
- **Legacy code(s):** `CCS8209`
- **Summary:** A device-access declaration or selection (`DeviceRegion`, `DeviceRegister`, `DeviceMapping`, `DeviceGrant`, or `DeviceAccessPlan`) is malformed, inconsistent, or ambiguous.

<a id="CLEF7024"></a><a id="diag.CCS8210"></a>
#### CLEF7024 (`diag.CCS8210`)

- **Severity:** `error`
- **Raised by:** `rule.mmio.access-evidence`, `rule.mmio.plan-closes-raw-address`, `rule.platform-predicate.established-when-used`
- **Legacy code(s):** `CCS8210`
- **Summary:** A used MMIO operation lacks established access evidence, including a required `Contradicted` or `Pending` platform predicate.

<a id="CLEF7025"></a><a id="diag.CCS8530"></a>
#### CLEF7025 (`diag.CCS8530`)

- **Severity:** `error`
- **Raised by:** `rule.arena.alloc-zero-inhabited`, `rule.array.zero-create.zero-inhabited`
- **Legacy code(s):** `CCS8530`
- **Summary:** Zero-initialization is requested for a type that is not zero-inhabited (`ZeroInhabited` does not hold).

<a id="CLEF7026"></a><a id="diag.CCS8534"></a>
#### CLEF7026 (`diag.CCS8534`)

- **Severity:** `error`
- **Raised by:** `rule.arena.backing-alignment`
- **Legacy code(s):** `CCS8534`
- **Summary:** `Arena.fromArray` wraps an external backing array whose alignment cannot satisfy the arena's required allocation alignment.

<a id="CLEF7027"></a><a id="diag.region.escapes-lifetime"></a>
#### CLEF7027 (`diag.region.escapes-lifetime`)

- **Severity:** `error`
- **Raised by:** `rule.arena.reset-invalidates-views`, `rule.closure.escape-lattice`, `rule.memory.no-dynamic-on-heap-free`, `rule.region.lifetime-containment`
- **Summary:** A view, reference, or storage handle outlives the memory region that backs it.

<a id="CLEF7028"></a><a id="diag.region.unavailable-on-target"></a>
#### CLEF7028 (`diag.region.unavailable-on-target`)

- **Severity:** `error`
- **Raised by:** `rule.region.target-reachability`
- **Summary:** A program uses a memory region construct that the selected target does not provide.

<a id="CLEF7029"></a><a id="diag.CCS8370"></a>
#### CLEF7029 (`diag.CCS8370`)

- **Severity:** `error`
- **Raised by:** `rule.prospero.gen-wrap-bounded`
- **Legacy code(s):** `CCS8370`
- **Summary:** Neither the generation wrap horizon bound nor permanent saturation to `SlotRetired` is established for a supervision domain.

<a id="CLEF7030"></a><a id="diag.CCS8371"></a>
#### CLEF7030 (`diag.CCS8371`)

- **Severity:** `error`
- **Raised by:** `rule.prospero.foreign-handle-confinement`
- **Legacy code(s):** `CCS8371`
- **Summary:** A foreign handle owned by an actor incarnation's `TeardownLedger` escapes its owning actor (sent in a message, stored in a shared region, or captured by another actor's frame).

<a id="CLEF7031"></a><a id="diag.CCS8372"></a>
#### CLEF7031 (`diag.CCS8372`)

- **Severity:** `error`
- **Raised by:** `rule.prospero.turn-fuel-opaque-ffi`
- **Legacy code(s):** `CCS8372`
- **Summary:** An actor turn invokes opaque foreign code whose logical fuel cannot be proved with no declared hardware or OS watchdog backstop for the target profile.

<a id="CLEF7032"></a><a id="diag.CCS8373"></a>
#### CLEF7032 (`diag.CCS8373`)

- **Severity:** `error`
- **Raised by:** `rule.prospero.platform-async-quiescence`
- **Legacy code(s):** `CCS8373`
- **Summary:** A `PlatformAsync` binding path can deliver `onComplete` after reported quiescence (`QuiescedNow`) or more than once for a single `submit`.

<a id="CLEF7033"></a><a id="diag.CCS8374"></a>
#### CLEF7033 (`diag.CCS8374`)

- **Severity:** `error`
- **Raised by:** `rule.prospero.stale-incarnation-refused`
- **Legacy code(s):** `CCS8374`
- **Summary:** An incarnation-pinned value (such as an `IncarnationToken`) is used after the incarnation it names has ended.

<a id="CLEF7034"></a><a id="diag.CCS8375"></a>
#### CLEF7034 (`diag.CCS8375`)

- **Severity:** `error`
- **Raised by:** `rule.prospero.no-data-plane-contention`
- **Legacy code(s):** `CCS8375`
- **Summary:** A Prospero control-plane step or spawn admission path contends for bounded data-plane capacity.

<a id="CLEF7035"></a><a id="diag.CCS8364"></a>
#### CLEF7035 (`diag.CCS8364`)

- **Severity:** `error`
- **Raised by:** `rule.dcont.vc-state`
- **Legacy code(s):** `CCS8364`
- **Summary:** A store to a `DCont` frame discriminant writes a value outside `[0, N + 1]` (`VC-STATE`).

<a id="CLEF7036"></a><a id="diag.CCS8365"></a>
#### CLEF7036 (`diag.CCS8365`)

- **Severity:** `error`
- **Raised by:** `rule.dcont.vc-one`
- **Legacy code(s):** `CCS8365`
- **Summary:** A suspended `DCont` frame can be resumed, or both resumed and retired, more than once without establishing the atomic `cutClaim` first-claim (`VC-ONE`).

<a id="CLEF7037"></a><a id="diag.CCS8366"></a>
#### CLEF7037 (`diag.CCS8366`)

- **Severity:** `error`
- **Raised by:** `rule.dcont.vc-multi`
- **Legacy code(s):** `CCS8366`
- **Summary:** A declared multi-shot `DCont` frame captures a slot outside the `PureCopyable` whitelist, or multi-shot is declared on an actor frame (`VC-MULTI`).

<a id="CLEF7038"></a><a id="diag.CCS8367"></a>
#### CLEF7038 (`diag.CCS8367`)

- **Severity:** `error`
- **Raised by:** `rule.dcont.vc-abort-drop`
- **Legacy code(s):** `CCS8367`
- **Summary:** A `DCont` `VC-ABORT-DROP` drop map omits a live standalone `pi = 1` region or overlaps the actor's `TeardownLedger`.

<a id="CLEF7039"></a><a id="diag.CCS8368"></a>
#### CLEF7039 (`diag.CCS8368`)

- **Severity:** `error`
- **Raised by:** `rule.rpc.reply-token-consumed`
- **Legacy code(s):** `CCS8368`
- **Summary:** A callee RPC handler path terminates without consuming its linear `ReplyToken<'Reply>`.

<a id="CLEF7040"></a><a id="diag.CCS8369"></a>
#### CLEF7040 (`diag.CCS8369`)

- **Severity:** `error`
- **Raised by:** `rule.rpc.reply-token-no-double-use`
- **Legacy code(s):** `CCS8369`
- **Summary:** A callee RPC handler consumes its linear `ReplyToken<'Reply>` more than once on some path.

<a id="CLEF7041"></a><a id="diag.CCS8376"></a>
#### CLEF7041 (`diag.CCS8376`)

- **Severity:** `error`
- **Raised by:** `rule.pat-protocol.star-free`
- **Legacy code(s):** `CCS8376`
- **Summary:** A Pat mailbox protocol uses an unbounded `*` repetition or a non-finite multiplicity domain, leaving the decidable `QF_LIA` fragment.

<a id="CLEF7042"></a><a id="diag.CCS8377"></a>
#### CLEF7042 (`diag.CCS8377`)

- **Severity:** `error`
- **Raised by:** `rule.pat-protocol.multiset-conformance`
- **Legacy code(s):** `CCS8377`
- **Summary:** A send or receive violates a declared bounded `!`/`?` Pat mailbox protocol multiset constraint, ends with an undischarged obligation, or assumes an un-admitted (`Error RpcAdmissionRefused`) send advanced the protocol state.

<a id="CLEF7043"></a><a id="diag.CCS8378"></a>
#### CLEF7043 (`diag.CCS8378`)

- **Severity:** `error`
- **Raised by:** `rule.pat-protocol.selective-receive-table`
- **Legacy code(s):** `CCS8378`
- **Summary:** A Pat selective-receive tag dispatch table contains a duplicate, overlapping, or out-of-range message tag discriminant.

<a id="CLEF7044"></a><a id="diag.ntu.misaligned-field-access"></a>
#### CLEF7044 (`diag.ntu.misaligned-field-access`)

- **Severity:** `error`
- **Raised by:** `rule.ntu.misaligned-field-no-borrow`
- **Summary:** A program forms a `byref`, `inref`, or `outref` borrow, or performs an atomic or `volatile` access, on a field of a `struct(layout = Explicit)` record whose statically computed alignment (`gcd` of the enclosing struct alignment and the field byte offset) is less than the field's natural or carrier alignment.

<a id="CLEF7045"></a><a id="diag.actor.duration-not-positive"></a>
#### CLEF7045 (`diag.actor.duration-not-positive`)

- **Severity:** `error`
- **Raised by:** `rule.actor.duration-positive`
- **Summary:** A supervised synchronous call timeout or a timer delay is not provably greater than `0<ms>` at the call site.

<a id="CLEF7055"></a><a id="diag.fractional.not-comparable"></a>
#### CLEF7055 (`diag.fractional.not-comparable`)

- **Severity:** `error`
- **Raised by:** `rule.fractional.alloc-type`
- **Summary:** `Frac.alloc` is used at a type that has no `=`, that has the `noCopy` trait, or that holds mutable storage.

## Retired Diagnostics (113)

Retired diagnostic codes are never reassigned.

| Code | Key | Superseded By | Reason |
|---|---|---|---|
| `CCS0039` | `diag.CCS0039` | [`CLEF1001`](#CLEF1001) | Renumbered to unified CLEF band code CLEF1001. |
| `CCS0040` | `diag.CCS0040` | [`CLEF6003`](#CLEF6003) | Renumbered to unified CLEF band code CLEF6003. |
| `CCS0041` | `diag.CCS0041` | [`CLEF3012`](#CLEF3012) | Renumbered to unified CLEF band code CLEF3012. |
| `CCS0058` | `diag.CCS0058` | [`CLEF2007`](#CLEF2007) | Renumbered to unified CLEF band code CLEF2007. |
| `CCS8003` | `diag.CCS8003` | [`CLEF3049`](#CLEF3049) | Renumbered to unified CLEF band code CLEF3049. |
| `CCS8004` | `diag.CCS8004` | [`CLEF3023`](#CLEF3023) | Renumbered to unified CLEF band code CLEF3023. |
| `CCS8005` | `diag.CCS8005` | [`CLEF3048`](#CLEF3048) | Renumbered to unified CLEF band code CLEF3048. |
| `CCS8009` | `diag.CCS8009` | [`CLEF4050`](#CLEF4050) | Renumbered to unified CLEF band code CLEF4050. |
| `CCS8012` | `diag.CCS8012` | [`CLEF3064`](#CLEF3064) | Renumbered to unified CLEF band code CLEF3064. |
| `CCS8014` | `diag.CCS8014` | [`CLEF3066`](#CLEF3066) | Renumbered to unified CLEF band code CLEF3066. |
| `CCS8018` | `diag.CCS8018` | [`CLEF2006`](#CLEF2006) | Renumbered to unified CLEF band code CLEF2006. |
| `CCS8020` | `diag.CCS8020` | [`CLEF4029`](#CLEF4029) | Renumbered to unified CLEF band code CLEF4029. |
| `CCS8021` | `diag.CCS8021` | [`CLEF4030`](#CLEF4030) | Renumbered to unified CLEF band code CLEF4030. |
| `CCS8022` | `diag.CCS8022` | [`CLEF4031`](#CLEF4031) | Renumbered to unified CLEF band code CLEF4031. |
| `CCS8030` | `diag.CCS8030` | [`CLEF7020`](#CLEF7020) | Renumbered to unified CLEF band code CLEF7020. |
| `CCS8040` | `diag.CCS8040` | [`CLEF3050`](#CLEF3050) | Renumbered to unified CLEF band code CLEF3050. |
| `CCS8045` | `diag.CCS8045` | [`CLEF3001`](#CLEF3001) | Renumbered to unified CLEF band code CLEF3001. |
| `CCS8051` | `diag.CCS8051` | [`CLEF3054`](#CLEF3054) | Renumbered to unified CLEF band code CLEF3054. |
| `CCS8052` | `diag.CCS8052` | [`CLEF3059`](#CLEF3059) | Renumbered to unified CLEF band code CLEF3059. |
| `CCS8053` | `diag.CCS8053` | [`CLEF3057`](#CLEF3057) | Renumbered to unified CLEF band code CLEF3057. |
| `CCS8054` | `diag.CCS8054` | [`CLEF3058`](#CLEF3058) | Renumbered to unified CLEF band code CLEF3058. |
| `CCS8055` | `diag.CCS8055` | [`CLEF3060`](#CLEF3060) | Renumbered to unified CLEF band code CLEF3060. |
| `CCS8066` | `diag.CCS8066` | [`CLEF7022`](#CLEF7022) | Renumbered to unified CLEF band code CLEF7022. |
| `CCS8205` | `diag.CCS8205` | [`CLEF1003`](#CLEF1003) | Renumbered to unified CLEF band code CLEF1003. |
| `CCS8209` | `diag.CCS8209` | [`CLEF7023`](#CLEF7023) | Renumbered to unified CLEF band code CLEF7023. |
| `CCS8210` | `diag.CCS8210` | [`CLEF7024`](#CLEF7024) | Renumbered to unified CLEF band code CLEF7024. |
| `CCS8300` | `diag.CCS8300` | - | Exception syntax (try/with/finally/raise) excluded from Clef under Invariant 8 (Sets 4, 16, 181). |
| `CCS8364` | `diag.CCS8364` | [`CLEF7035`](#CLEF7035) | Renumbered to unified CLEF band code CLEF7035. |
| `CCS8365` | `diag.CCS8365` | [`CLEF7036`](#CLEF7036) | Renumbered to unified CLEF band code CLEF7036. |
| `CCS8366` | `diag.CCS8366` | [`CLEF7037`](#CLEF7037) | Renumbered to unified CLEF band code CLEF7037. |
| `CCS8367` | `diag.CCS8367` | [`CLEF7038`](#CLEF7038) | Renumbered to unified CLEF band code CLEF7038. |
| `CCS8368` | `diag.CCS8368` | [`CLEF7039`](#CLEF7039) | Renumbered to unified CLEF band code CLEF7039. |
| `CCS8369` | `diag.CCS8369` | [`CLEF7040`](#CLEF7040) | Renumbered to unified CLEF band code CLEF7040. |
| `CCS8370` | `diag.CCS8370` | [`CLEF7029`](#CLEF7029) | Renumbered to unified CLEF band code CLEF7029. |
| `CCS8371` | `diag.CCS8371` | [`CLEF7030`](#CLEF7030) | Renumbered to unified CLEF band code CLEF7030. |
| `CCS8372` | `diag.CCS8372` | [`CLEF7031`](#CLEF7031) | Renumbered to unified CLEF band code CLEF7031. |
| `CCS8373` | `diag.CCS8373` | [`CLEF7032`](#CLEF7032) | Renumbered to unified CLEF band code CLEF7032. |
| `CCS8374` | `diag.CCS8374` | [`CLEF7033`](#CLEF7033) | Renumbered to unified CLEF band code CLEF7033. |
| `CCS8375` | `diag.CCS8375` | [`CLEF7034`](#CLEF7034) | Renumbered to unified CLEF band code CLEF7034. |
| `CCS8376` | `diag.CCS8376` | [`CLEF7041`](#CLEF7041) | Renumbered to unified CLEF band code CLEF7041. |
| `CCS8377` | `diag.CCS8377` | [`CLEF7042`](#CLEF7042) | Renumbered to unified CLEF band code CLEF7042. |
| `CCS8378` | `diag.CCS8378` | [`CLEF7043`](#CLEF7043) | Renumbered to unified CLEF band code CLEF7043. |
| `CCS8379` | `diag.CCS8379` | [`CLEF4062`](#CLEF4062) | Renumbered to unified CLEF band code CLEF4062. |
| `CCS8424` | `diag.CCS8424` | [`CLEF7004`](#CLEF7004) | Renumbered to unified CLEF band code CLEF7004. |
| `CCS8425` | `diag.CCS8425` | [`CLEF7005`](#CLEF7005) | Renumbered to unified CLEF band code CLEF7005. |
| `CCS8426` | `diag.CCS8426` | [`CLEF7006`](#CLEF7006) | Renumbered to unified CLEF band code CLEF7006. |
| `CCS8427` | `diag.CCS8427` | [`CLEF7007`](#CLEF7007) | Renumbered to unified CLEF band code CLEF7007. |
| `CCS8460` | `diag.CCS8460` | [`CLEF6012`](#CLEF6012) | Renumbered to unified CLEF band code CLEF6012. |
| `CCS8461` | `diag.CCS8461` | [`CLEF6013`](#CLEF6013) | Renumbered to unified CLEF band code CLEF6013. |
| `CCS8470` | `diag.CCS8470` | [`CLEF4011`](#CLEF4011) | Renumbered to unified CLEF band code CLEF4011. |
| `CCS8471` | `diag.CCS8471` | [`CLEF7012`](#CLEF7012) | Renumbered to unified CLEF band code CLEF7012. |
| `CCS8472` | `diag.CCS8472` | [`CLEF7013`](#CLEF7013) | Renumbered to unified CLEF band code CLEF7013. |
| `CCS8473` | `diag.CCS8473` | [`CLEF7014`](#CLEF7014) | Renumbered to unified CLEF band code CLEF7014. |
| `CCS8475` | `diag.CCS8475` | [`CLEF7016`](#CLEF7016) | Renumbered to unified CLEF band code CLEF7016. |
| `CCS8476` | `diag.CCS8476` | [`CLEF7017`](#CLEF7017) | Renumbered to unified CLEF band code CLEF7017. |
| `CCS8477` | `diag.CCS8477` | [`CLEF7018`](#CLEF7018) | Renumbered to unified CLEF band code CLEF7018. |
| `CCS8478` | `diag.CCS8478` | [`CLEF7019`](#CLEF7019) | Renumbered to unified CLEF band code CLEF7019. |
| `CCS8480` | `diag.CCS8480` | [`CLEF5003`](#CLEF5003) | Renumbered to unified CLEF band code CLEF5003. |
| `CCS8481` | `diag.CCS8481` | [`CLEF5004`](#CLEF5004) | Renumbered to unified CLEF band code CLEF5004. |
| `CCS8484` | `diag.CCS8484` | [`CLEF5002`](#CLEF5002) | Renumbered to unified CLEF band code CLEF5002. |
| `CCS8485` | `diag.CCS8485` | [`CLEF5001`](#CLEF5001) | Renumbered to unified CLEF band code CLEF5001. |
| `CCS8486` | `diag.CCS8486` | [`CLEF5005`](#CLEF5005) | Renumbered to unified CLEF band code CLEF5005. |
| `CCS8489` | `diag.CCS8489` | [`CLEF5006`](#CLEF5006) | Renumbered to unified CLEF band code CLEF5006. |
| `CCS8490` | `diag.CCS8490` | [`CLEF4012`](#CLEF4012) | Renumbered to unified CLEF band code CLEF4012. |
| `CCS8492` | `diag.CCS8492` | [`CLEF4013`](#CLEF4013) | Renumbered to unified CLEF band code CLEF4013. |
| `CCS8493` | `diag.CCS8493` | [`CLEF4014`](#CLEF4014) | Renumbered to unified CLEF band code CLEF4014. |
| `CCS8501` | `diag.CCS8501` | [`CLEF3025`](#CLEF3025) | Renumbered to unified CLEF band code CLEF3025. |
| `CCS8502` | `diag.CCS8502` | [`CLEF3026`](#CLEF3026) | Renumbered to unified CLEF band code CLEF3026. |
| `CCS8503` | `diag.CCS8503` | [`CLEF4007`](#CLEF4007) | Renumbered to unified CLEF band code CLEF4007. |
| `CCS8505` | `diag.CCS8505` | [`CLEF4001`](#CLEF4001) | Renumbered to unified CLEF band code CLEF4001. |
| `CCS8506` | `diag.CCS8506` | [`CLEF4002`](#CLEF4002) | Renumbered to unified CLEF band code CLEF4002. |
| `CCS8507` | `diag.CCS8507` | [`CLEF4003`](#CLEF4003) | Renumbered to unified CLEF band code CLEF4003. |
| `CCS8508` | `diag.CCS8508` | [`CLEF4004`](#CLEF4004) | Renumbered to unified CLEF band code CLEF4004. |
| `CCS8509` | `diag.CCS8509` | [`CLEF4005`](#CLEF4005) | Renumbered to unified CLEF band code CLEF4005. |
| `CCS8510` | `diag.CCS8510` | [`CLEF3031`](#CLEF3031) | Renumbered to unified CLEF band code CLEF3031. |
| `CCS8512` | `diag.CCS8512` | [`CLEF4006`](#CLEF4006) | Renumbered to unified CLEF band code CLEF4006. |
| `CCS8513` | `diag.CCS8513` | [`CLEF4024`](#CLEF4024) | Renumbered to unified CLEF band code CLEF4024. |
| `CCS8530` | `diag.CCS8530` | [`CLEF7025`](#CLEF7025) | Renumbered to unified CLEF band code CLEF7025. |
| `CCS8534` | `diag.CCS8534` | [`CLEF7026`](#CLEF7026) | Renumbered to unified CLEF band code CLEF7026. |
| `CCS8540` | `diag.CCS8540` | [`CLEF3032`](#CLEF3032) | Renumbered to unified CLEF band code CLEF3032. |
| `CCS8541` | `diag.CCS8541` | [`CLEF3033`](#CLEF3033) | Renumbered to unified CLEF band code CLEF3033. |
| `CCS8542` | `diag.CCS8542` | [`CLEF3034`](#CLEF3034) | Renumbered to unified CLEF band code CLEF3034. |
| `CCS8543` | `diag.CCS8543` | [`CLEF3035`](#CLEF3035) | Renumbered to unified CLEF band code CLEF3035. |
| `CCS8544` | `diag.CCS8544` | [`CLEF3036`](#CLEF3036) | Renumbered to unified CLEF band code CLEF3036. |
| `CCS8545` | `diag.CCS8545` | [`CLEF3037`](#CLEF3037) | Renumbered to unified CLEF band code CLEF3037. |
| `CCS8546` | `diag.CCS8546` | [`CLEF3038`](#CLEF3038) | Renumbered to unified CLEF band code CLEF3038. |
| `CCS8550` | `diag.CCS8550` | [`CLEF3043`](#CLEF3043) | Renumbered to unified CLEF band code CLEF3043. |
| `CCS8551` | `diag.CCS8551` | [`CLEF3044`](#CLEF3044) | Renumbered to unified CLEF band code CLEF3044. |
| `CCS8553` | `diag.CCS8553` | [`CLEF3045`](#CLEF3045) | Renumbered to unified CLEF band code CLEF3045. |
| `CCS8554` | `diag.CCS8554` | [`CLEF3046`](#CLEF3046) | Renumbered to unified CLEF band code CLEF3046. |
| `CCS8555` | `diag.CCS8555` | [`CLEF3047`](#CLEF3047) | Renumbered to unified CLEF band code CLEF3047. |
| `CCS8560` | `diag.CCS8560` | [`CLEF3002`](#CLEF3002) | Renumbered to unified CLEF band code CLEF3002. |
| `CCS8561` | `diag.CCS8561` | [`CLEF3003`](#CLEF3003) | Renumbered to unified CLEF band code CLEF3003. |
| `CCS8562` | `diag.CCS8562` | [`CLEF3004`](#CLEF3004) | Renumbered to unified CLEF band code CLEF3004. |
| `CCS8563` | `diag.CCS8563` | [`CLEF3005`](#CLEF3005) | Renumbered to unified CLEF band code CLEF3005. |
| `CCS8564` | `diag.CCS8564` | [`CLEF3006`](#CLEF3006) | Renumbered to unified CLEF band code CLEF3006. |
| `CCS8565` | `diag.CCS8565` | [`CLEF3007`](#CLEF3007) | Renumbered to unified CLEF band code CLEF3007. |
| `CCS8566` | `diag.CCS8566` | [`CLEF3008`](#CLEF3008) | Renumbered to unified CLEF band code CLEF3008. |
| `CCS8567` | `diag.CCS8567` | [`CLEF3009`](#CLEF3009) | Renumbered to unified CLEF band code CLEF3009. |
| `CCS8702` | `diag.CCS8702` | [`CLEF4044`](#CLEF4044) | Renumbered to unified CLEF band code CLEF4044. |
| `CCS8703` | `diag.CCS8703` | [`CLEF4045`](#CLEF4045) | Renumbered to unified CLEF band code CLEF4045. |
| `CCS8704` | `diag.CCS8704` | - | Ambiguous record field inference superseded by latest-matching-record resolution (Sets 116, 191, 199). |
| `CCS8705` | `diag.CCS8705` | [`CLEF4046`](#CLEF4046) | Renumbered to unified CLEF band code CLEF4046. |
| `CCS8706` | `diag.CCS8706` | [`CLEF3024`](#CLEF3024) | Renumbered to unified CLEF band code CLEF3024. |
| `CCS8900` | `diag.CCS8900` | [`CLEF6004`](#CLEF6004) | Renumbered to unified CLEF band code CLEF6004. |
| `CCS8901` | `diag.CCS8901` | [`CLEF2002`](#CLEF2002) | Renumbered to unified CLEF band code CLEF2002. |
| `CCS8902` | `diag.CCS8902` | [`CLEF2003`](#CLEF2003) | Renumbered to unified CLEF band code CLEF2003. |
| `CLEF9620` | `diag.CLEF9620` | [`CLEF3039`](#CLEF3039) | Renumbered to unified CLEF band code CLEF3039. |
| `CLEF9621` | `diag.CLEF9621` | [`CLEF3040`](#CLEF3040) | Renumbered to unified CLEF band code CLEF3040. |
| `CLEF9622` | `diag.CLEF9622` | [`CLEF3041`](#CLEF3041) | Renumbered to unified CLEF band code CLEF3041. |
| `CLEF9624` | `diag.CLEF9624` | [`CLEF3042`](#CLEF3042) | Renumbered to unified CLEF band code CLEF3042. |
| `LEGACY-DEFAULT-VALUE` | `diag.field-modifier.default-value` | - | defaultValue field modifier dropped from Clef under Invariant 8 (Set 155). |
| `LEGACY-RATIO-NOT-FRACTION` | `diag.measure-conversion.ratio-not-fraction` | - | Irrational fractional-exponent measure conversion ratios on reals accepted and rounded once (Set 192). |
