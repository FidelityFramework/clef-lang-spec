---
title: "Error Handling"
weight: 240
category: Semantics
status: normative
---

Clef distinguishes application failures from compiler diagnostics.

## Overview

Clef encodes fallibility explicitly in the type system:

| Aspect | Clef |
|--------|------|
| Optional values | `option<'T>` (`Some`/`None`), a tagged union with no interior null |
| Failure handling | `Result<'T, 'E>` (`Ok`/`Error`) with explicit propagation |
| Null values | The `null` literal is prohibited (`CCS8010`) |
| Runtime type errors | Static typing excludes type mismatches in admitted Clef values |

## The Dual Nature of Error Handling

An application represents a recoverable failure as a value of its result
type. A compiler diagnostic identifies a condition in a source program and
carries a code, a severity and a source location. Warning suppression applies
to diagnostics. It has no effect on the result of an expression.

## Application Runtime Error Handling

### The Result Type

The [`Result<'T, 'E>` type](discriminated-union-representation.md) is the primary mechanism for representing operations that may fail:

```clef
type Result<'T, 'E> =
    | Ok of 'T
    | Error of 'E
```

A recoverable failure is expressed as a `Result` value.

```clef
let divide x y : Result<int, DivisionError> =
    if y = 0 then Error DivisionByZero
    else Ok (x / y)
```

### Native Result Operations

The operations below use the canonical `Result<'a, 'e>` identity and independently
quantified NTU payload types:

```clef
Result.map : ('a -> 'b) -> Result<'a, 'e> -> Result<'b, 'e>
Result.mapError : ('e -> 'f) -> Result<'a, 'e> -> Result<'a, 'f>
Result.bind : ('a -> Result<'b, 'e>) -> Result<'a, 'e> -> Result<'b, 'e>
Result.defaultValue : 'a -> Result<'a, 'e> -> 'a
Result.defaultWith : ('e -> 'a) -> Result<'a, 'e> -> 'a
Result.iter : ('a -> unit) -> Result<'a, 'e> -> unit
Result.isOk : Result<'a, 'e> -> bool
Result.isError : Result<'a, 'e> -> bool
```

Explicit type arguments are ordered `Result.map<'a, 'b, 'e>`,
`Result.mapError<'a, 'e, 'f>`, `Result.bind<'a, 'b, 'e>`,
`Result.defaultValue<'a, 'e>`, `Result.defaultWith<'a, 'e>`,
`Result.iter<'a, 'e>`, `Result.isOk<'a, 'e>` and `Result.isError<'a, 'e>`.

Their case behavior is:

```clef
let map mapper input =
    match input with
    | Ok value -> Ok (mapper value)
    | Error error -> Error error

let mapError mapper input =
    match input with
    | Ok value -> Ok value
    | Error error -> Error (mapper error)

let bind binder input =
    match input with
    | Ok value -> binder value
    | Error error -> Error error

let defaultValue fallback input =
    match input with
    | Ok value -> value
    | Error _ -> fallback

let defaultWith fallback input =
    match input with
    | Ok value -> value
    | Error error -> fallback error

let iter action input =
    match input with
    | Ok value -> action value
    | Error _ -> ()

let isOk input =
    match input with
    | Ok _ -> true
    | Error _ -> false

let isError input =
    match input with
    | Ok _ -> false
    | Error _ -> true
```

Result operations follow [default demand and sharing](expressions.md#default-demand-and-sharing).
The rules below concern ordinary arguments. Direct explicit `eager` arguments
retain their intentional demand at the activated application frontier, including
when their values are not selected by the Result case.
A demanded case selection requires the input's tag, not every supplied operand
or payload. The callback is used only for the indicated case and only to the
extent required by the demanded operation result or explicit iteration effect.
Unused callbacks and fallbacks remain deferred, including their initializer
effects. Repeated demand through the same operation result shares evaluation.
An untouched payload
SHALL retain its value, dimensional type and resource identity; changing the
other case's type does not authorize a conversion of that payload. The enclosing
Result may require a different realized layout and is not required to retain the
same allocation identity. A bind callback's Result is returned with its case
unchanged.

For `defaultValue`, an Ok input returns the success payload without demanding the
fallback; an Error input selects the fallback's shared computation. For
`defaultWith`, only Error demands the fallback callable and its result, with the
error payload as one logical argument. This is an error handler, not the unit
thunk used by `Option.defaultWith`. For a demanded `iter`, only Ok demands and
invokes the action, with the success payload as one logical argument; Error
returns unit without forcing the action expression.
The action and the operation return unit. Unit-valued and callable payloads
retain these logical argument boundaries.

The mapping, binding, defaulting and iteration operations have two operands.
Direct applications and pipelines preserve those logical argument associations
and shared deferred identities; their written order does not force all operands.
When the result type `'a`
of `defaultValue` or `defaultWith` is itself a function, later arguments apply
that selected or produced function after the two-operand operation boundary.
Later arguments remain deferred until demanded by that returned function.
They SHALL NOT be forced before case selection merely because they appear in
the same application syntax. Extra application of the unit result of `iter` is
a type error.

Demanded `isOk` and `isError` each demand their single Result operand's case tag,
including when applied through a pipe. They SHALL observe only that tag;
neither operation demands an unused payload or invokes a callable payload.
Constructing the supplied Result does not itself force its payload initializer.
Each predicate returns bool, so extra application is a
type error. Bare aliases of either predicate SHALL instantiate both payload types
independently at each admitted use.

Partial applications SHALL retain the supplied fallback or callback value or
shared deferred identity without forcing it at formation, while preserving the
identities and obligations of its captured storage. Bare aliases
SHALL instantiate the quantified types independently at each admitted use.
Binder input and output share the same error type; changing it requires an
explicit operation such as `mapError`.

Baker SHALL elaborate these operations into typed case discrimination and, where
required by the operation, case-specific payload extraction, callback application and Result
construction before Alex witnesses the graph. Payload reads SHALL occur only within their
established case. Joint dimensional, lifetime and resource constraints remain
attached to the actual participating values. The operations introduce no new
allocation rule: placement follows the settled
[DU lifetime contract](discriminated-union-representation.md#31-du-value-representation).

### Standard Error Types

Clef defines standard error types for common failure modes:

```clef
type ArithmeticError =
    | DivisionByZero
    | Overflow
    | Underflow

type IndexError =
    | OutOfBounds of index: int * length: int

type ParseError : struct =
    | Empty
    | InvalidSyntax
    | Overflow

type IOError =
    | NotFound of path: string
    | PermissionDenied of path: string
    | DeviceError of code: int
```

`ParseError` is a closed union with value layout. Its cases have no payload.
For [numeric parsing](expressions.md), the implementation shall return the
error corresponding to the input condition in the following table.

| Input condition | Result | Example input |
|---|---|---|
| The input is empty | `Error Empty` | `Int.parse ""` |
| The input is non-empty and does not have the required numeric syntax | `Error InvalidSyntax` | `Int.parse "abc"` |
| The numeral is outside the representable range or overflows to a non-finite value | `Error Overflow` | `Float.parse "1e99999"` |

An operation whose only failure condition is the absence of a value shall use
the `try` prefix and return an option. For example, `List.tryHead Empty`
returns `None`.

### The `Option<'T>` Type

For optional values where absence is not an error, Clef defines the native `Option<'T>` union (with `option<'T>` as its standard lowercase abbreviation, allowing both `Option<int>` and `int option`; `Result<'T, 'E>` has no lowercase alias):

```clef
type Option<'T> =
    | Some of 'T
    | None

type option<'T> = Option<'T>
```

The interior `Option<'T>` discriminator assigns `None = 0` and `Some = 1`. Neither case denotes null. [Option Operations Representation](option-operations-representation.md) specifies the permitted physical representations.

```clef
// Looking up a value that may not exist
let tryFind key (map: Map<'K, 'V>) : Option<'V> =
    match Map.tryFind key map with
    | Some v -> Some v
    | None -> None
```

### Result Propagation

Clef provides computation expression syntax for Result propagation:

```clef
result {
    let! x = Int.parse "42"
    let! y = Int.parse "17"
    return x + y
}
```

This is equivalent to explicit binding:

```clef
match Int.parse "42" with
| Error e -> Error e
| Ok x ->
    match Int.parse "17" with
    | Error e -> Error e
    | Ok y -> Ok (x + y)
```

### Exception Syntax Rejection

Clef has no exceptions or stack unwinding. Native compilation uses `Result<'T, 'E>` values and exhaustive pattern matching for recoverable failures. The implementation shall diagnose exception-handling constructs (`try`/`with`/`finally`, `raise`, `reraise`) with `CCS8300`.

### Null-Freedom

[Clef is null-free by construction](special-attributes-and-types.md). The `null` literal is rejected at compile time (`CCS8010`):

```clef
let x : string = null  // ERROR CCS8010: 'null' is not permitted in Clef
```

## Tooling Integration

### CCS Error Propagation

Clef Compiler Service (CCS) reports diagnostics through the Language Server Protocol (LSP) and CLI in a uniform format.

#### Diagnostic Format

CCS diagnostics use the following format:

```
filepath(line,col)-(line,col): severity code: message
```

For example:

```
src/Main.clef(12,5)-(12,15): error CCS8010: 'null' is not permitted in Clef; use 'None' for an absent value
```

#### Error Codes

The tables in this section assign `CLEF`, `CCS` and `AX` diagnostic identifiers.

| Range | Category |
|-------|----------|
| CLEF | Language diagnostics, including the aliases listed below |
| CCS0000-CCS0999 | Lexer, offside indentation, and parser diagnostics |
| CCS8000-CCS8099 | Type system: identity, measures, boundary representations and ranges, null-freedom (`CCS8010`, [Types and Type Constraints](types-and-type-constraints.md)), [access kinds](access-kinds.md) |
| CCS8100-CCS8199 | Memory management (regions, lifetimes) |
| CCS8200-CCS8299 | Platform bindings |
| CCS8300-CCS8399 | Effect system and disallowed exception constructs |
| CCS8400-CCS8499 | Code generation, witness lowering, and FFI/BAREWire buffer obligations |
| CCS8500-CCS8599 | Closed-set type constraints and static type matching (`CCS8500`–`CCS8514`, [Closed-Set Type Constraints and Static Type Matching](closed-set-type-constraints.md)), native contiguous array/view syntax & exhaustiveness (`CCS8520`–`CCS8522`, [Expressions](expressions.md), [Patterns](patterns.md)), geometric bases, dimensioned algebras, and coordinate frames (`CCS8540`–`CCS8546`, [Grade Discipline §8](grade-discipline.md#8-basis-declarations-dimensioned-algebras-and-coordinate-frames)), static-basis tensor symmetry and sparsity packing (`CCS8550`–`CCS8555`, [Grade Discipline §9](grade-discipline.md#9-static-basis-tensor-symmetry-and-qf_bv-sparsity-packing-rfc-0013)), and signal and named tensor axes (`CCS8560`–`CCS8567`, [NTU Dimensional Architecture §7.4](ntu-dimensional-architecture.md#74-signal-and-named-tensor-axes-rfc-0014)) |
| CCS8700-CCS8799 | Name resolution and constraints |
| AX | Witness diagnostics for native callable components |

<a id="the-ccs-code-table"></a>

#### Diagnostic code table

The compiler service shall identify each diagnostic by its assigned code.
A `CCS` identifier in parentheses in this table denotes the same diagnostic
throughout the specification as the corresponding `CLEF` identifier. The
service shall report the `CLEF` code in such cases. It shall not emit
`FS`-prefixed codes.

| Code | Severity | Meaning |
|------|----------|---------|
| CLEF2001 | Error | A conditional directive shares its line with material other than white space and an optional line comment. |
| CLEF2002 (CCS8901) | Warning | A reference names a declaration marked `@experimental:`. |
| CLEF2003 (CCS8902) | Warning | A reference names a declaration marked `@deprecated:`. |
| CLEF2006 (CCS8018) | Error | A literal suffix: every width suffix (`L`, `u`, `uy`, `s`, `n`, `f`), `I`, and any suffix the language does not have ([Width Inference §7](width-inference.md)) |
| CLEF2010 | Error | A conditional expression tests an unknown compilation symbol. |
| CLEF2011 | Error | Conditional directives are unmatched, cross a file boundary or contain a second `#else` for the same `#if`. |
| CLEF2012 | Error | [`#nowarn`](lexical-analysis.md#nowarn) names an unknown or retired code or an error. |
| CLEF3012 (CCS0041) | Error | `UnknownTrait`: an unrecognized type or module trait name or trait argument name ([Type Definitions](type-definitions.md#type-traits), [Namespaces and Modules](namespaces-and-modules.md#module-traits)) |
| CLEF3013 | Error | A `struct` contains itself by value, directly or through another value type. |
| CLEF3014 | Error | A declaration uses `struct` on a type other than a record or union. |
| CLEF3018 | Error | A `structOfArrays` declaration lacks the required record of at least two immutable array or view columns. |
| CLEF3024 (CCS8706) | Error | A name in a type annotation does not resolve to a type, abbreviation, primitive or built-in constructor. The resulting error type unifies with every type. The implementation reports the failure once, at the annotation. |
| CLEF3049 (CCS8003) | Error | Type mismatch |
| CLEF3064 (CCS8012) | Error | The available representation does not cover the analysed range, or a lossy transfer lacks the required contract or justified bound ([Numeric Selection §5](numeric-selection.md)). |
| CLEF3065 | Error | A reachable integer lacks a bounded range enclosure at representation commitment ([Width Inference §6](width-inference.md)). |
| CLEF3067 | Error | A reachable real, with or without a dimension, lacks an observable bounded range enclosure at representation commitment ([Numeric Selection §6](numeric-selection.md)). |
| CLEF4029 (CCS8020) | Error | A store targets non-writable storage. |
| CLEF4030 (CCS8021) | Error | A read targets storage with no read permission. |
| CLEF4031 (CCS8022) | Error | A conversion widens an [access kind](access-kinds.md) or exchanges `ReadOnly` and `WriteOnly`. |
| CLEF4034 | Error | An operator definition attempts to redefine a language operator. |
| CLEF5001 (CCS8485) | Error | `ErasedContractUsedAtRuntime`: Erased `require`/`require let`/`prove`/`prove let` symbol or proof combinator used in runtime code, named lemma outside `prove`, `prove let` used in `check`, or unapplied payload DU constructor on an invariant-bearing DU ([Erasable Contracts §6](erasable-contracts.md)) |
| CLEF6003 (CCS0040) | Error | `RemovedAttribute`: a moved or pruned attribute is applied ([Special Attributes and Types](special-attributes-and-types.md#removed-attribute-diagnostics)), including `[<Measure>]`, whose replacement is `measure Name` or `<measure 'U>` ([Units of Measure](units-of-measure.md)), and `[<IncrementalCutoff>]`, whose replacement is a typed cutoff function parameter or a `signature ... end` `cutoff` member ([Incremental Computation §5.2](incremental-computation.md#52-cutoff-semantics)) |
| CLEF6012 (CCS8460) | Error | A module fails to satisfy its [signature](namespace-and-module-signatures.md), or a client accesses a member hidden by the signature. |
| CLEF6014 | Error | An [`inline` function type](special-attributes-and-types.md#inline-callback-parameters) occurs outside a parameter declaration. |
| CLEF7001 | Error | The target cannot access the cell atomically at the selected representation and alignment. |
| CLEF7002 | Error | Two active passing references overlap and at least one permits writing. |
| CLEF7003 | Error | A passing reference outlives its storage, is captured by a function value or is stored in a record, union, tuple or array ([Access Kinds](access-kinds.md#access-and-passing-types)). |
| CLEF7020 (CCS8030) | Error | A reachable platform intrinsic is unavailable on the selected target. |
| CLEF7021 | Error | An owned foreign handle reaches an exit without its declared release or is used after release. |
| CLEF7022 (CCS8066) | Error | A quotation referenced from executed code: a quotation has no run-time value; reported at each reachable reference, or at the quotation when it stands in executed expression position |
| CLEF7024 (CCS8210) | Error | A used MMIO operation lacks established access evidence, including a contradicted or pending required predicate |
| CLEF7026 (CCS8534) | Error | `ArenaAlignmentInsufficient`: `Arena.fromArray` wraps an under-aligned external array whose backing alignment cannot satisfy an aligned `Arena` or `StructOfArrays` allocation ([Memory Regions](memory-regions.md)) |
| CLEF7044 | Error | A passing reference, atomic access or `volatile` access to a field with explicit layout requires greater alignment than the field provides. |
| CLEF7055 | Error | `Frac.alloc` is applied to a type that lacks `=`, carries the `noCopy` trait, or holds mutable storage ([Negative and Fractional Types](negative-and-fractional-types.md)). |
| CCS0039 | Error | Undefined identifier or member ([Interactive Development](interactive-development.md)), `Clef.Core`-restricted attribute outside `Clef.Core` ([Special Attributes and Types](special-attributes-and-types.md)), or direct user access to compiler-internal `Clef.Core` runtime modules (`DContRuntime`, `ActorRuntime`, `IncrementalRuntime`) ([Prospero Supervision](prospero-supervision.md), [Scheduler Contract](scheduler-contract.md)) |
| CCS8000 | Error | An operator's operand is not numeric ([Width Inference](width-inference.md), the numeric constraint) |
| CCS8001 | Error | The kind of an operator's operands cannot be determined at a binding that is not generalisable |
| CCS8002 | Error | A conversion's source is not numeric |
| CCS8004 | Error | Type constructor arity mismatch |
| CCS8005 | Error | Infinite type (a type variable occurs in its own solution) |
| CCS8006 | Error | Tuple mismatch (length or struct kind) |
| CCS8007 | Error | Byref kind mismatch |
| CCS8008 | Error | The constructor is not defined |
| CCS8009 | Error | The value or constructor is not defined |
| CCS8010 | Error | The `null` keyword is not permitted ([Types and Type Constraints](types-and-type-constraints.md)) |
| CCS8013 | retired | "two seals meet": there are no seals ([NTU Types](ntu-types.md)) |
| CCS8014 | Info | A declared boundary representation wider than the range requires; the representation the open argmin would select is named |
| CCS8015 | retired | "sealed arithmetic may wrap": arithmetic on analysed ranges never overflows |
| CCS8016 | Warning (error under `--warnaserror`) | An analysed range exceeds a higher-provenance claim, a library law's range or a declaration ([Numeric Selection §3.4](numeric-selection.md)) |
| CCS8017 | retired | A conversion cannot hold the range |
| CCS8019 | Warning | A compatibility alias uses a width-named spelling (`uint32`, `byte`, `float32`, ...). The alias denotes the numeric kind with a declared boundary representation. Literal width suffixes are errors (`CLEF2006`). |
| CCS8031–CCS8033 | Error | Platform intrinsics ([Platform Bindings](platform-bindings.md)) |
| CCS8040, CCS8042–CCS8047, CCS8049–CCS8050 | Error | Units of measure ([Units of Measure](units-of-measure.md)): mismatch (`CCS8040`), not in scope (`CCS8042`), cyclic abbreviation (`CCS8043`), variable in a literal (`CCS8044`), sort mismatch (`CCS8045`), no dimension (`CCS8046`), unresolved at a non-generalisable module-level binding (`CCS8047`; local leftover measure variables default to `1`), parameterised definition (`CCS8049`), arity (`CCS8050`). (`CCS8041` no-integer-solution and `CCS8048` rational-exponent are retired: rational exponents in $\mathbb{Q}$ are permitted.) |
| CCS8051 | Error | `MeasureScaleDimensionMismatch`: the right-hand side of a measure scale definition does not have the declared dimension (`measure bad : Time = 1000 * m`) ([Units of Measure](units-of-measure.md#dimension-homomorphism)) |
| CCS8052 | Error | `InconsistentScaleCycle`: a cycle in the measure scale graph whose product of rational scales is not `1` ([Units of Measure](units-of-measure.md#exact-rational-scale-graph)) |
| CCS8053 | Error | `DisconnectedMeasureScale`: `Measure.convert` between measures of the same dimension with no connected rational scale path |
| CCS8054 | Error | `NonIntegerMeasureConversion`: a non-integer rational `Measure.convert` applied to `int<'U>` without explicit integer division or `float` conversion |
| CCS8055 | Error | `NonRationalMeasureScale`: a transcendental, floating-point, runtime or non-positive scale factor in a `measure` equation |
| CCS8060 | Error | `obj` is not a Clef type |
| CCS8061 | Error | Boxing is not a Clef operation |
| CCS8062 | Error | Dynamic invocation is not a Clef operation |
| CCS8063 | Error | Quote expression patterns are not a Clef construct |
| CCS8064 | retired | Object expressions are not part of the Clef grammar |
| CCS8065 | Error | Expression splices (`%e`, `%%e`) are not a Clef construct: a quotation is compile-time data read whole ([Expressions, Quoted Expressions](expressions.md)) |
| CCS8080 | Error | A BCL type or namespace is not available in Clef |
| CCS8081 | Error | The `System` namespace is not available in Clef |
| CCS8082 | Error | The `Microsoft` namespace is not available in Clef |
| CCS8083 | Error | `Unchecked.defaultof` is not available in Clef |
| CCS8090 | Error | Internal invariant violated in the compiler service (reported, never swallowed) |
| CCS8091 | Warning | A nullable annotation is ignored; native types are null-free by design |
| CCS8092 | Warning | Type arguments applied to a value that is not a type scheme |
| CCS8096 | Error | Invalid closed callback adapter declaration or application: factory/adapter are not unique immutable module functions, the factory body is not the exact zeroed placeholder, the native listener ABI is missing or incompatible, a handler is not a known closed module function, an adapter captures its handler in a nested closure, or a declared factory escapes without static specialization |
| CCS8100 | Error | A handle has region `{r1}` where `{r2}` is required ([Memory Regions](memory-regions.md)) |
| CCS8101 | Error | Lifetime error |
| CCS8102 | Error | A reference escapes its region |
| CCS8200 | Error | Platform binding error |
| CCS8201 | Error | Unsupported platform operation |
| CCS8202 | Error | Platform binding undefined |
| CCS8203 | Error | A site needs a width dimension the platform description does not declare ([Platform Bindings](platform-bindings.md), [NTU Dimensional Architecture §7.1](ntu-dimensional-architecture.md)); never a default |
| CCS8204 | Error | A declared boundary representation is not offered by the platform description, absent, or declared unavailable ([Numeric Selection §7](numeric-selection.md)) |
| CCS8205 | Error | `.fidproj` `[platform]` `word_size` boundary conflicts with the platform description or is exceeded by a hypergraph bitwidth/range proof ([Backend Lowering Architecture §6](backend-lowering-architecture.md), [Platform Bindings](platform-bindings.md)) |
| CCS8206 | Error | An element of the platform description the compiler cannot read (a field that is not a literal, an element that is not the record its list is declared over, a `Core` that is neither `Some core` nor `None`), reported at the declaration |
| CCS8207 | Error | An element of the platform description outside its vocabulary (a capability, family or boundary tag not in its closed set, a width or representation of no bits, a name declared twice, a Register width disagreeing with the word size), reported at the declaration |
| CCS8208 | Error | A second platform description of one form among the platform binding's sources; the first is read, each other is reported at its declaration |
| CCS8209 | Error | Malformed, inconsistent or ambiguous device-access declaration or plan selection |
| CCS8300 | Error | Exception-style error handling detected; use the Result-based pattern |
| CCS8350 | Error | `ActTrapFrontend`: a `sat` obligation trapped in the front end ([Obligation Elision and Bootstrap](obligation-elision-and-bootstrap.md)) |
| CCS8360 | Info / Warning | `RpcSupervisedTimeoutInfo`: a synchronous RPC uses the supervised timeout path ([Synchronous RPC and Wait Classification](synchronous-rpc-liveness.md#diagnostics)) |
| CCS8361 | Error | `RpcFeasibleDeadlockCycle`: a synchronous wait cycle with established simultaneous blocking |
| CCS8362 | Error | `RpcPriorityContradicted`: the ordering obligation of `Actor.postAndReplyWithPriority` is contradicted or unproved |
| CCS8363 | Error | `RpcInvalidTimeout`: a supervised RPC `int<ms>` timeout is not provably positive |
| CCS8364 | Error | `DContStateOutOfRange`: a frame discriminant store outside `[0, N+1]` (`VC-STATE`, [DCont Representation §6](dcont-representation.md)) |
| CCS8365 | Error | `DContDoubleResume`: a frame consumable twice without the `cutClaim` first-claim (`VC-ONE`) |
| CCS8366 | Error | `DContNonCopyableMultiShot`: a multi-shot frame with a slot outside `PureCopyable`, or multi-shot on an actor frame (`VC-MULTI`) |
| CCS8367 | Error | `DContAbortDropOverlap`: a `VC-ABORT-DROP` drop map omits a live standalone `pi = 1` region or overlaps the `TeardownLedger` |
| CCS8368 | Error | `ReplyTokenNotConsumed`: a callee path ends without consuming its linear `ReplyToken<'Reply>` |
| CCS8369 | Error | `ReplyTokenDoubleUse`: a `ReplyToken<'Reply>` consumed more than once |
| CCS8370 | Error | `ActorGenWrapUnbounded`: neither the generation wrap horizon nor saturation to `SlotRetired` is established ([Prospero Supervision §6](prospero-supervision.md)) |
| CCS8371 | Error | `ForeignHandleEscapesActor`: a foreign handle escapes the actor whose `TeardownLedger` owns it |
| CCS8372 | Error | `TurnFuelUnprovedOpaqueFfi`: opaque foreign code with unproved turn fuel and no declared watchdog backstop |
| CCS8373 | Error | `PlatformAsyncQuiescenceViolation`: a `PlatformAsync` completion possible after reported quiescence or more than once |
| CCS8374 | Error | `ActorRefStaleIncarnation`: an incarnation-pinned value used after its incarnation has ended |
| CCS8375 | Error | `ControlPlaneDataPlaneContention`: a Prospero step path contends for bounded data-plane capacity |
| CCS8376 | Error | `PatProtocolUnboundedStar`: a mailbox protocol uses an unbounded `*` or non-finite multiplicity domain, leaving decidable `QF_LIA` ([Prospero Supervision §8.2](prospero-supervision.md)) |
| CCS8377 | Error | `PatProtocolMultisetViolation`: a send or receive violates the declared bounded `!`/`?` multiset protocol or an admission-sensitive transition |
| CCS8378 | Error | `PatSelectiveReceiveDuplicateTag`: an ambiguous or out-of-range selective-receive tag table |
| CCS8379 | Error | `ReactorCombineNotAssociative`: a parallel reactor join `combine` lacks proved associativity via `prove` + `Proof.equals`/`Proof.equalsPointwise`, or violates balanced `QF_LRA` port conservation ([Incremental Computation §15](incremental-computation.md#15-deterministic-single-latency-domain-reactor-phase-b)) |
| CCS8400 | Error | Code generation error |
| CCS8401 | Error | Unsupported construct in code generation |
| CCS8403 | Error | A settlement obligation the compiler committed to could not be established from current source premises (program initialization order, ordinary binding demand); reported at that commitment, never discharged by a default ([Conformance §6.1](conformance.md)) |
| CCS8407 | Error | More than one admissible baseline identity claims the same retained occurrence during differential SSA assignment. The compiler refuses the revision before assigning identities. |
| CCS8410 | Error | A callable aggregate component is assigned ordinary data placement, including an address or integer slot for its code value |
| CCS8411 | Error | A callable aggregate component lacks an established finite alternative family, or its selector domain does not correspond exactly to that family's alternatives |
| CCS8412 | Error | A callable aggregate selection does not pair its code with the environment instance belonging to the same formation, including unestablished environment absence for a closed component |
| CCS8413 | Error | A callable aggregate slot lacks a required contract identity or combines incompatible contract identities without an established adaptation |
| CCS8414 | Error | Required callable aggregate formation, tag, selection or dependency evidence is absent, ambiguous or stale at commitment |
| CCS8415 | Error | A commitment relies on an ordinary-execution exclusion whose required activation, use, ownership or dependency evidence is absent, ambiguous or stale |
| CCS8416 | Error | A retained library declaration exposes a native callable value in its checked public interface without an admitted host loading contract; source retention and program-image code lifetime do not establish that contract ([FFI Boundary Semantics §5.6](ffi-boundary.md)) |
| CCS8417 | Error | An owned source declaration explicitly marked `EntryPoint` conflicts with library output; reported at that declaration's name ([Program Structure and Execution](program-structure-and-execution.md)) |
| CCS8418 | Error | `REC-TABLE-PROJECTION`: An interior record containing callable components crosses the FFI boundary as a native callback table without a separately declared and admitted table projection, or through a pointer hop or reinterpretation ([FFI Boundary Semantics §3.6](ffi-boundary.md#36-interior-records-and-callable-components), [§5.5](ffi-boundary.md#55-callback-function-types)) |
| CCS8419 | Error | `REC-TABLE-LAYOUT`: A declared native callback table projection disagrees with the selected target's measured `StructDescriptor` layout in size, alignment, field count or field byte offsets ([FFI Boundary Semantics §3.6](ffi-boundary.md#36-interior-records-and-callable-components), [§5.3](ffi-boundary.md#53-generated-binding-structure)) |
| CCS8420 | Error | `REC-TABLE-CONTRACT`: A native callback table field lacks its declared `CallbackDescriptor` or receiving contract identity, mismatches a parameter or result representation or calling convention, or supplies `None` or narrows nullability without established absence evidence ([FFI Boundary Semantics §3.6](ffi-boundary.md#36-interior-records-and-callable-components), [§5.5](ffi-boundary.md#55-callback-function-types)) |
| CCS8421 | Error | `REC-TABLE-WRITE`: A native callback table entry is mutated after initialization, initialized from a non-admitted or zero-filled entry, or read other than as an immutable snapshot ([FFI Boundary Semantics §3.6](ffi-boundary.md#36-interior-records-and-callable-components)) |
| CCS8422 | Error | `REC-TABLE-RESIDENCE`: A native callback table's storage or an entry's captured environment is retained beyond the call, placed in a region that does not outlive every interval in which foreign code may read the table or invoke an entry, or lacks its required environment retirement or release obligation ([FFI Boundary Semantics §3.6](ffi-boundary.md#36-interior-records-and-callable-components), [§5.6](ffi-boundary.md#56-boundary-proof-obligations)) |
| CCS8423 | Error | `REC-TABLE-DISCRIMINANT`: A native callback table projection selects between alternative callback fields without a declared discriminant establishing which field is active ([FFI Boundary Semantics §3.6](ffi-boundary.md#36-interior-records-and-callable-components), [§5.5](ffi-boundary.md#55-callback-function-types)) |
| CCS8424 | Error | `BUF-EXTENT`: A foreign buffer or string crossing lacks an established spatial extent proof (`0 <= count <= extent`), loses precision or sign under target integer-width conversion, or contains an interior `0x00` byte on a NUL-terminated path ([FFI Boundary Semantics §2.4](ffi-boundary.md#24-zero-copy-fat-pointer-and-flat-closure-marshaling), [§5.6](ffi-boundary.md#56-boundary-proof-obligations)) |
| CCS8425 | Error | `BUF-RETENTION`: Storage backing a zero-copy foreign buffer, `EntrySentinel` retention (`SQLITE_STATIC`), or foreign result view fails to dominate every retained interval or invalidation frontier (`OwnerCall`/`AnyOwnerCall`), or outlives its region ([FFI Boundary Semantics §2.4](ffi-boundary.md#24-zero-copy-fat-pointer-and-flat-closure-marshaling), [§5.6](ffi-boundary.md#56-boundary-proof-obligations)) |
| CCS8426 | Error | `BUF-ACCESS`: A foreign buffer crossing violates `ReadOnly` vs `ReadWrite` access exclusivity, aliases conflicting Clef or foreign mutation during the shared interval, or writes through `ReadOnly` storage ([FFI Boundary Semantics §2.4](ffi-boundary.md#24-zero-copy-fat-pointer-and-flat-closure-marshaling), [§5.6](ffi-boundary.md#56-boundary-proof-obligations)) |
| CCS8427 | Error | `BUF-ABSENCE`: An optional foreign buffer parameter supplies `None` without an admitted `BufferAbsenceContract`, conflicts with declared nonnull evidence, or attempts to lower a null pointer outside the immediate foreign boundary ([FFI Boundary Semantics §2.4](ffi-boundary.md#24-zero-copy-fat-pointer-and-flat-closure-marshaling), [Platform Bindings](platform-bindings.md#buffer-absence-contracts)) |
| CCS8480 | Error | `ContractImpureExpression`: Side effect, mutation, loop, FFI/MMIO, or non-total call inside an erased contract or `check` expression ([Erasable Contracts §6](erasable-contracts.md)) |
| CCS8481 | Error | `ContractUndefinedOperation`: Unguarded `/`, `%`, shift, `Bits.ctz`, `Bits.popcount`, or indexing inside a contract or `check` expression ([Erasable Contracts §6](erasable-contracts.md)) |
| CCS8482 | Error | `ContractRefuted`: Statically refuted `require`, `ensure`, `prove`, `check`, loop `invariant`, or type `invariant` ([Erasable Contracts §6](erasable-contracts.md)) |
| CCS8483 | Error | `ContractUnsettled`: Unsettled (`unknown`) required proof on a contract (`require`, `ensure`, `prove`, loop `invariant`, type `invariant` or `decreases`). For unguarded partial operations see `CCS8481`. For unsettled proof combinator steps see `CCS8488`. ([Erasable Contracts §6](erasable-contracts.md)) |
| CCS8484 | Error | `ContractPlacementInvalid`: Misplaced contract clause, `Contract.old` outside `ensure`, malformed `check P then A else B` or `check` inside a contract, refutable type `invariant` pattern, or invalid recursion, divergence or shadowing in `require let` ([Erasable Contracts §6](erasable-contracts.md)) |
| CCS8486 | Error | `LemmaNotTotal`: Recursive `prove rec`/`prove let rec` or contract-called recursive function missing `decreases`, or forward/cyclic helper call in an erased helper or type `invariant` ([Erasable Contracts §6](erasable-contracts.md)) |
| CCS8487 | Error | `DecreasesNotWellFounded`: `decreases` measure not non-negative or not strictly falling ([Erasable Contracts §6](erasable-contracts.md)) |
| CCS8488 | Error | `KernelProofRejected`: Unsettled combinator step, rejected proof certificate, unchecked axiom, budget/capacity overflow or lowering-preservation violation ([Erasable Contracts §6](erasable-contracts.md)) |
| CCS8489 | Error | `TypeInvariantInvalidTarget`: Type-attached `invariant` on a disallowed target (enum, abbreviation, view/`JsValue`/`JsRef` type, heap-dependent predicate, or untrusted foreign boundary) ([Erasable Contracts §6](erasable-contracts.md)) |
| CCS8520 | Warning | `DeprecatedArrayPipeSyntax`: Legacy `[| ... |]` delimiter is deprecated; use `[ ... ]` (`ReadOnly`) or `mutable [ ... ]` (`ReadWrite`) ([Expressions](expressions.md), [Patterns](patterns.md)) |
| CCS8521 | Error | `NonExhaustiveContiguousMatch`: Pattern match over `array<'T>`, `View<'T>`, or `ReadOnlyView<'T>` does not provably cover all lengths `dim >= 0` in `QF_LIA` ([Patterns](patterns.md)) |
| CCS8522 | Error | `AmbiguousConsPattern`: Unannotated, unconstrained scrutinee matched solely against `h :: t` without `[]`, `Empty`, type annotation, or closed-set constraint to disambiguate `list<'T>` vs contiguous buffers ([Patterns](patterns.md)) |
| CCS8530 | Error | `NonZeroInhabited`: `Array.zeroCreate`, `NativeDefault.zeroed`, or zero-filling `Arena.alloc` used on a type where compiler-derived `ZeroInhabited('T)` is false (a `BitPacked` field has a non-zero lower bound so all-zero bits do not decode to logical `0`, or an attached `invariant` excludes the all-zero-bit value); use `Array.create`, `Arena.allocFill`, or `Arena.allocInit` ([Types and Type Constraints](types-and-type-constraints.md#default-initialization)) |
| CCS8531 | Error | `BitPackedFieldUnbounded`: Field of a `LayoutKind.BitPacked` struct lacks declaration-local finite integer bounds `[a_i, b_i]` derivable strictly from `decl(R)` ([Width Inference](width-inference.md)) |
| CCS8532 | Error | `BitPackedWidthOverflow`: Settled `LayoutKind.BitPacked` bit width `W` exceeds `platform.Register` on CPU, WASM, GPU, AIE, or JSIR ([Width Inference](width-inference.md)) |
| CCS8533 | Error | `BitPackedInvalidTarget`: `layout = BitPacked` applied to a non-`struct` or non-record type, taking a `byref` to an individual sub-byte `BitPacked` field, or specifying `pack` on a non-`Sequential` layout ([Special Attributes and Types](special-attributes-and-types.md)) |
| CCS8535 | Error | `StructLayoutInvalidArg`: Invalid `layout`, `pack`, or `alignment` argument on the `struct(...)` type trait ([Special Attributes and Types](special-attributes-and-types.md)) |
| CCS8540 | Error | `FrameMismatch`: Values whose types differ in frame identity meet at an operator or binding, or a `Transform` composition has disagreeing intermediate frames (e.g., `Vector<ENU, m/s> + Vector<NED, m/s>`) ([Grade Discipline §8](grade-discipline.md#8-basis-declarations-dimensioned-algebras-and-coordinate-frames)) |
| CCS8541 | Error | `DuplicateBasisInDeclaration`: A `basis` generator appears more than once in a single `frame` or `algebra` declaration ([Grade Discipline §8](grade-discipline.md#8-basis-declarations-dimensioned-algebras-and-coordinate-frames)) |
| CCS8542 | Error | `FramesNotReorientable`: `Frame.reorient` or `Frame.reflect` between frames that do not span the same basis set, or where either frame is abstract (e.g., `Body` to `NED`) ([Grade Discipline §8](grade-discipline.md#8-basis-declarations-dimensioned-algebras-and-coordinate-frames)) |
| CCS8543 | Error | `ImproperFrameReorientation`: `Frame.reorient` between frames whose signed permutation has $\det(P) = -1$ (improper, handedness-reversing); use `Frame.reflect` or an axial-aware geometric-algebra transform ([Grade Discipline §8](grade-discipline.md#8-basis-declarations-dimensioned-algebras-and-coordinate-frames)) |
| CCS8544 | Error | `BladeDimensionMismatch`: Non-homogeneous per-blade dimension in a dimensioned multivector addition or assignment ([Grade Discipline §8](grade-discipline.md#8-basis-declarations-dimensioned-algebras-and-coordinate-frames)) |
| CCS8545 | Error | `MissingBasisMetric`: Metric signature (`(+)`, `(-)`, `(0)`) omitted on a `basis` generator inside an `algebra` declaration ([Grade Discipline §8](grade-discipline.md#8-basis-declarations-dimensioned-algebras-and-coordinate-frames)) |
| CCS8546 | Error | `BasisSortMismatch`: A non-`basis` or non-`frame` identifier supplied where sort `Basis` or `Frame` is required ([Grade Discipline §8](grade-discipline.md#8-basis-declarations-dimensioned-algebras-and-coordinate-frames)) |
| CCS8550 | Error | `SymmetryRequirementNotEstablished`: A declared symmetry or sparsity requirement (`Symmetric`, `Diagonal`, `UpperTriangular`, `LowerTriangular`, `Antisymmetric`) is not established by the inferred element-support mask and symmetry quotient $(\beta, \sim)$ at elaboration ([Grade Discipline §9](grade-discipline.md#9-static-basis-tensor-symmetry-and-qf_bv-sparsity-packing-rfc-0013)) |
| CCS8551 | Error | `UnresolvableTensorSupport`: The element-support mask of a static-basis tensor cannot be bounded statically; no silent dense fallback ([Grade Discipline §9](grade-discipline.md#9-static-basis-tensor-symmetry-and-qf_bv-sparsity-packing-rfc-0013)) |
| CCS8552 | Info | `TighterTensorSupportDerived`: Analysis derived a support or symmetry strictly tighter than declared. The implementation packs to the derived coeffect. See the `CLEF9625` advisory in [Grade Discipline §9](grade-discipline.md#9-static-basis-tensor-symmetry-and-qf_bv-sparsity-packing-rfc-0013). |
| CCS8553 | Error | `AsymmetricPackedMutationDisallowed`: Single-cell mutation (e.g., `S[i, j] <- v` with $i \neq j$) of an immutable packed `Symmetric`, `Antisymmetric`, or `Diagonal` static-basis tensor ([Grade Discipline §9](grade-discipline.md#9-static-basis-tensor-symmetry-and-qf_bv-sparsity-packing-rfc-0013)) |
| CCS8554 | Error | `StaticBasisCardinalityExceeded`: Element-level `QF_BV` packing requested on a space exceeding the static-basis ceiling $K_{\max} = 64$ ($k \le 8$); use standard-library structured matrix types ([Grade Discipline §9](grade-discipline.md#9-static-basis-tensor-symmetry-and-qf_bv-sparsity-packing-rfc-0013)) |
| CCS8555 | Error | `IncompatibleBasisTensorDimensions`: Per-slot dimensional mismatch $\dim(b_i) \cdot \dim(b_j)$ in a heterogeneous-basis tensor contraction or addition (`QF_LIA`) ([Grade Discipline §9](grade-discipline.md#9-static-basis-tensor-symmetry-and-qf_bv-sparsity-packing-rfc-0013)) |
| CCS8560 | Error | `AxisMismatch`: Sampling or tensor axis mismatch, a contraction or reduction over an axis absent from an operand, or a non-axis supplied where sort `Axis` is required ([NTU Dimensional Architecture §7.4](ntu-dimensional-architecture.md#74-signal-and-named-tensor-axes-rfc-0014)) |
| CCS8561 | Error | `DuplicateBareAxis`: The same bare axis appears more than once in an axis list without distinct role tags ([NTU Dimensional Architecture §7.4](ntu-dimensional-architecture.md#74-signal-and-named-tensor-axes-rfc-0014)) |
| CCS8562 | Error | `ImplicitBroadcastDisallowed`: Element-wise tensor operation over mismatched logical axis sets without explicit `Tensor.broadcast<...>` ([NTU Dimensional Architecture §7.4](ntu-dimensional-architecture.md#74-signal-and-named-tensor-axes-rfc-0014)) |
| CCS8563 | Error | `AxisExtentProofFailed`: A shared-extent or stencil-bounds relation cannot be discharged in Tier-2 `QF_LIA` under the static-proof policy ([NTU Dimensional Architecture §7.4](ntu-dimensional-architecture.md#74-signal-and-named-tensor-axes-rfc-0014)) |
| CCS8564 | Error | `NonlinearAxisReshape`: `Tensor.flatten`/`Tensor.unflatten` over two symbolic extents leaves `QF_LIA`; requires a constant bound or an explicit checked runtime boundary ([NTU Dimensional Architecture §7.4](ntu-dimensional-architecture.md#74-signal-and-named-tensor-axes-rfc-0014)) |
| CCS8565 | Error | `InvalidHardwareAxisPin`: A `.fidproj` or BAREWire hardware-axis pin (`SimdLane`, `WarpLane`, `NpuTile`, `FpgaPipelineStage`) conflicts with another pin or with platform capability ([NTU Dimensional Architecture §7.4](ntu-dimensional-architecture.md#74-signal-and-named-tensor-axes-rfc-0014)) |
| CCS8566 | Error | `ImplicitLayoutCopyDisallowed`: An operation requires contiguity along an axis not contiguous in the current stride view where a zero-copy contract applies ([NTU Dimensional Architecture §7.4](ntu-dimensional-architecture.md#74-signal-and-named-tensor-axes-rfc-0014)) |
| CCS8567 | Error | `BareWireAxisStrideMismatch`: A BAREWire inter-section contract disagrees on logical axis signature, physical stride permutation, or padding ([NTU Dimensional Architecture §7.4](ntu-dimensional-architecture.md#74-signal-and-named-tensor-axes-rfc-0014)) |
| CCS8701–CCS8705 | Error | Record field label resolution ([Name Resolution](inference-name-resolution.md)) |
| CCS8710 | Error | Null constraint is not a Clef constraint |
| CCS8711 | Error | Unsupported constraint |

#### Callable aggregate and ordinary-demand diagnostics

`CCS8416` identifies the retained declaration and its exposed native callable
parameter, result or aggregate slot, including mutable values. Internal native
callable formation behind a public interface with no such value does not by
itself trigger this diagnostic. The refusal remains independent of an ordinary
demand failure; in-image residence evidence does not discharge host loading.

`CCS8417` reports the explicit executable-entry annotation, not a binding merely
named `main`. Library retention preserves the checked declaration and does not
grant process-entry, native ABI or activation authority.

`CCS8403` names a settlement the compiler required and could not establish: an
initialization order with no complete invocation scope, or an ordinary binding
whose first-demand frontier the implementation committed to realize directly
without the proof [Expressions](expressions.md#evaluating-definition-expressions)
requires. Demand that remains conditional is not an error by itself; its
realization is a deferred carrier.

`CCS8410`–`CCS8415` are allocated for the callable component protocol in
[Closure Representation §2.4](closure-representation.md#24-callable-components-in-aggregates),
[Discriminated Union Representation §9.1](discriminated-union-representation.md#91-callable-payloads)
and [FFI Boundary Semantics §3.6](ffi-boundary.md#36-interior-records-and-callable-components).

At a source commitment requiring the property, the diagnostic SHALL identify
the aggregate construction, assignment, projection or invocation that requires
the missing property, or the ordinary binding or callable whose exclusion is
being used. It SHALL name the relevant slot and failed premise where applicable.
A standalone PHG integrity check SHALL reject invalid rows and identify their
participants; it SHALL NOT fabricate a source location when none is available.
When source provenance is available, the source diagnostic SHALL retain it.

`CCS8410` distinguishes a code value from the selector and environment data
which the component protocol permits in data storage. For a callable component
with `N > 0` alternatives, `CCS8411` requires its selector domain to be exactly
`0` through `N - 1`, with one alternative for each selector value. A union case
without a callable payload requires no callable selector. `CCS8412` applies to
each formation even when two formations share an implementation or produce
equal values. `CCS8413` compares contract identity, not only a function type or
equal contract content. An adaptation shall be established before the slot is
accepted. `CCS8414` includes incomplete dependency accounts and duplicated
evidence where the protocol requires a unique row. A known lifetime or region
violation retains `CCS8100`–`CCS8102`.

The absence of a proof that an ordinary body is inactive, or that an ordinary
binding is unused, SHALL normally preserve its demand obligations. It SHALL NOT
by itself produce `CCS8415`, force an ordinary initializer, or make a valid
inactive callable illegal. `CCS8415` applies only when a commitment relies on
an exclusion without current evidence establishing it. The exclusion SHALL be
withdrawn when its supporting activation, use, capture or ownership facts
change; any commitments still required follow their existing diagnostics.

`CCS8418`–`CCS8423` are the `REC-TABLE` diagnostics allocated for native
callback and listener table projections under
[FFI Boundary Semantics §3.6](ffi-boundary.md#36-interior-records-and-callable-components),
[§5.3](ffi-boundary.md#53-generated-binding-structure),
[§5.5](ffi-boundary.md#55-callback-function-types) and
[§5.6](ffi-boundary.md#56-boundary-proof-obligations):

- `CCS8418` (`REC-TABLE-PROJECTION`) enforces §3.6 item 5 and §5.5 when an
  interior record containing callable components crosses the FFI boundary as a
  C callback or listener struct without a separately declared and admitted table
  projection, or when a crossing attempts a pointer hop or reinterpretation
  through the table.
- `CCS8419` (`REC-TABLE-LAYOUT`) enforces §3.6 item 5 and §5.3 when a declared
  native callback table projection disagrees with the selected target's
  measured `StructDescriptor` layout in total byte size, alignment, field count
  or any field's byte offset.
- `CCS8420` (`REC-TABLE-CONTRACT`) enforces §3.6 items 2 and 6 and §5.5 when a
  table field lacks its declared `CallbackDescriptor` or receiving contract
  identity, when two fields or alternatives with equal machine signatures are
  treated as interchangeable across distinct contract identities, when a
  parameter or result representation or calling convention mismatches the
  declared contract, or when a field supplies `None` or narrows nullability
  without established absence evidence.
- `CCS8421` (`REC-TABLE-WRITE`) enforces §3.6 items 3 and 6 when a native
  callback table field is mutated after initialization, initialized from a
  non-admitted or zero-filled entry, or read other than as an immutable
  snapshot.
- `CCS8422` (`REC-TABLE-RESIDENCE`) enforces §3.6 item 5 and §5.6 when a native
  callback table's storage or an entry's captured environment is retained beyond
  the call, placed in a stack or region allocation that does not outlive every
  interval in which foreign code may read the table or invoke an entry, or lacks
  its required environment release or retirement obligation (including
  exactly-once destroy-hook release, failed-registration undo, or explicit
  retirement when no hook exists).
- `CCS8423` (`REC-TABLE-DISCRIMINANT`) enforces §3.6 items 3 and 5 and §5.5 when
  a native callback table projection selects between alternative callback fields
  (such as `sa_handler` and `sa_sigaction`) without a declared discriminant
  establishing which field is active.

At a source commitment or contract-row check, a `REC-TABLE` diagnostic SHALL
identify the table projection, C struct and field or operation that violates the
rule, together with its source provenance when available. Changed measured
layout, field descriptor or nullability evidence SHALL invalidate dependent
table construction regions and discharges under §3.6 item 6 and §5.6.

#### Zero-copy buffer and sentinel marshaling diagnostics

`CCS8424`–`CCS8427` are the `BUF` diagnostics allocated for zero-copy
fat-pointer buffer marshaling, `EntrySentinel` retention, foreign result views,
and explicit buffer absence under
[FFI Boundary Semantics §2.4](ffi-boundary.md#24-zero-copy-fat-pointer-and-flat-closure-marshaling),
[§5.6](ffi-boundary.md#56-boundary-proof-obligations), and
[Platform Bindings](platform-bindings.md#buffer-parameter-contracts):

- `CCS8424` (`BUF-EXTENT`) enforces §2.4 items 2 and 5 and §5.6 when a
  positional `ReadOnlyBufferDescriptor` or `WritableBufferDescriptor` crossing
  lacks a non-vacuous (`SAT(H)` and `UNSAT(H ∧ ¬C)`) proof of
  `0 <= count <= extent`, encounters signedness or truncation loss under target
  integer-width conversion, or contains an interior `0x00` byte on an uncounted
  NUL-terminated legacy C path (`StaticStringPool` literal or call-scoped
  `[len + 1]` staging).
- `CCS8425` (`BUF-RETENTION`) enforces §2.4 items 3 and 4 and §5.6 when storage
  backing a zero-copy `ReadOnlyBufferDescriptor`, an `EntrySentinel` static
  retention sentinel (`SQLITE_STATIC = 0`), or an inbound
  `ResultViewDescriptor` / `CountedEntryArrayDescriptor` fails to
  dominate every retained interval until admitted retirement or crosses an
  `OwnerCall` / `AnyOwnerCall` invalidation frontier.
- `CCS8426` (`BUF-ACCESS`) enforces §2.4 item 2 and §5.6 when a buffer crossing
  violates `ReadOnly` vs `ReadWrite` exclusivity, aliases conflicting Clef or
  foreign mutation during the shared interval, or writes through read-only
  storage.
- `CCS8427` (`BUF-ABSENCE`) enforces §2.4 item 5 and
  [Buffer Absence Contracts](platform-bindings.md#buffer-absence-contracts)
  when an optional buffer parameter supplies `None` without an admitted
  `BufferAbsenceContract`, conflicts with nonnull evidence, or attempts to
  preserve `NULL` into interior Clef rather than converting strictly at the
  foreign boundary.

At a commitment or obligation check, each `BUF` diagnostic (`CCS8424`–`CCS8427`) SHALL identify the
binding declaration, positional parameter ordinals, and supporting storage region
or hypothesis whose evidence is missing or violated. BAREWire shared-buffer
solver obligations report through these same `CCS8424`–`CCS8427` codes. Changed descriptor,
hypothesis, storage-lifetime, or extent facts SHALL invalidate dependent buffer
crossings and derived view discharges under §5.6.

#### Native callable components in Alex

| Code | Severity | Meaning |
|------|----------|---------|
| AX4002 | Error | The callable receiving contract is published, but native callable-component reconstruction is not admitted by the selected witness pathway |

`AX4002` is allocated for the witness commitment of a native callable component
under [FFI Boundary §3.6](ffi-boundary.md#36-interior-records-and-callable-components).
It applies when the callable receiving contract and code-lifetime evidence are
published and the requested reconstruction remains unsupported. Missing or
inconsistent source evidence retains its applicable diagnostic.

The diagnostic SHALL identify the aggregate construction, assignment or
projection and its resolved slot. It SHALL retain source location information
when available and state which witness realization is unsupported. The witness
SHALL refuse the operation without emitting operations or binding a result.

#### LSP Compatibility

**NOTE**  CCS uses the Language Server Protocol for editor integration. The following examples illustrate the correspondence between features and protocol messages.

1. **Diagnostic Publishing**: Errors are published via `textDocument/publishDiagnostics` in standard LSP format
2. **Code Actions**: Quick fixes (e.g., "Insert the explicit conversion", "Add the measure annotation") are provided via `textDocument/codeAction`
3. **Hover Information**: Type information displays native types

### Lattice Integration Model

**NOTE**  Lattice connects directly to CCS over LSP for [versioned editor results](/docs/tooling/clef-editor-integration/#versioned-editor-results).

```
Lattice ←→ LSP ←→ CCS ←→ Composer ←→ Portable MLIR ←→ Target Backend
```

#### Extension Points

**EXAMPLE**  Lattice integration uses the following CCS extension points.

1. **Project Recognition**: `.fidproj` files identify Clef projects and their target platform descriptors.
2. **Direct Semantic Checking**: Type checking, width/range inference, memory region verification, and code generation run natively in CCS and Composer.
3. **Diagnostic and Hover Reporting**. Diagnostics carry their assigned `CLEF`, `CCS` or `AX` codes. Hover, completion and go-to-definition display resolved Clef types, ranges and regions.

### Editor Experience

**EXAMPLE**  An editor can present diagnostics and type information as follows.

| Feature | Behavior |
|---------|----------|
| Syntax highlighting | Clef / ML-family syntax highlighting |
| Error underlining | Red squiggles for errors, yellow for warnings |
| Hover types | Shows Clef types, settled ranges, and memory regions |
| Autocomplete | Suggests in-scope Clef modules, members, and platform bindings |
| Go to definition | Navigates to Clef source and declared bindings |
| Quick fixes | Offers Clef-native code actions (explicit conversions, measure annotations) |

## Error Handling Patterns

### Railway-Oriented Programming

**EXAMPLE 1**  Composition of `Result` operations through `bind`.

```clef
let processOrder orderId =
    orderId
    |> validateOrderId
    |> Result.bind fetchOrder
    |> Result.bind validateInventory
    |> Result.bind processPayment
    |> Result.bind shipOrder
```

### Error Aggregation

**EXAMPLE 2**  Aggregation of multiple errors.

```clef
type ValidationErrors = ValidationErrors of ValidationError list

let validateAll validators input =
    validators
    |> List.map (fun v -> v input)
    |> List.fold aggregateErrors (Ok input)
```

### Partial Success

**EXAMPLE 3**  Partial results with failures.

```clef
type PartialResult<'T, 'E> =
    | Complete of 'T
    | Partial of 'T * 'E list
    | Failed of 'E list
```

## Grammar

```fsgrammar
result-type := Result < type , type >

option-type :=
    Option < type >
    option < type >
    type option

result-expr :=
    Ok expr
    Error expr

option-expr :=
    Some expr
    None

result-computation := result { comp-expr }

result-bind := let! pattern = expr in expr

result-return := return expr
```

The `comp-expr` production is defined in [Expressions](expressions.md). [Computation Expressions](computation-expressions.md) specifies binding and control flow inside the braces.

## Diagnostics

The [diagnostic code table](#diagnostic-code-table) specifies the errors for null literals (`CCS8010`), region mismatches (`CCS8100`) and exception constructs (`CCS8300`). `CCS8010` is the sole null-freedom diagnostic. No type admits null or uninitialized values. The implementation shall reject `Unchecked.defaultof` as a BCL construct.

The implementation shall reject exception constructs independently of warning policy. With `--warnaserror`, it shall promote each warning to an error, including the FPGA timing budget warning `CCS0100`.
