---
title: "Option Operations Representation"
weight: 390
category: Representation
status: normative
---

## 1. Overview

Operand-demand rules in this chapter describe ordinary deferred arguments.
Direct explicit [`eager` operands](expressions.md#eager-expressions) are demanded
at their activated application/formation frontier, even where the selected
Option case would not otherwise need them. Their completed values are shared,
not replayed at a later partial stage or callback invocation.

Baker [decomposes option operations](program-hypergraph.md) into matches on `Some` and `None`. Each match uses a case test and, on the selected `Some` branch, any required payload extraction. On pathways that realize memory layouts, an option is an inline tagged value. Materialized storage follows the owning lifetime contract (§6). No separately allocated managed option object is required.

## 2. Memory Layout (Reference)

On pathways that realize memory layouts, the option has the [inline representation](native-type-universe.md#51-option) shown below.

```
option<'T>  (inline tagged value)
┌─────────────┬────────────────────┐
│ Tag (≥ i8)  │ Payload: 'T        │
└─────────────┴────────────────────┘
   ≥1 byte       sizeof<'T>        + padding
```

| Property | Value |
|----------|-------|
| **Tag values** | `None` = 0, `Some` = 1 |
| **Tag width** | Platform policy; minimum `i8` (see [DU Representation § 2.2.1](discriminated-union-representation.md#221-platform-aware-tag-width-policy)) |
| **Storage** | A scope-bounded local is eligible for [stack storage](memory-regions.md#lifetime-constraints). A retained option follows the containing value's lifetime and storage authority (§6). The option wrapper has no separate heap allocation. |
| **Null-freedom** | `None` has tag 0 and carries no null pointer |

The platform policy may select a wider tag for alignment. The stored tag denotes a case index and occupies at least one byte.

**NOTE**  [Null-free by construction](/docs/design/language/null-free-by-construction/#exclusion-not-inspection)
explains how a declared case represents absence.

### 2.1 JSIR-Pathway Realization

This subsection applies to implementations claiming the **JavaScript Substrate** profile ([Conformance §7](conformance.md)).

The layout above is a commitment of layout-realizing pathways. On the JSIR pathway, under the carrier-realization rule of [Backend Lowering Architecture §4.5](backend-lowering-architecture.md), `option<'T>` is realized in one of two forms, selected per instantiation at compile time:

1. **Erased**: `Some x` is realized as the realization of `x`, and `None` as `undefined`. The erased form SHALL be selected only where the implementation proves that `undefined` cannot denote a `Some` payload: the payload type's realization SHALL NOT include `undefined` among its values, and a nested `option` SHALL be reified at every nesting level the proof cannot discharge.
2. **Reified**: a host object carrying the §2 tag semantics (`None` = 0, `Some` = 1) and the payload. The reified form is always permitted.

The selection is a compile-time property of each instantiation, settled before emission and read at emission; it SHALL NOT vary at runtime. The observable semantics of §3 and §4 (operation results, lazy defaults, vacuous truth) bind unchanged under either form.

Erasure is an interior representation choice, not a boundary conversion. Absence crossing the JavaScript boundary is converted under [JavaScript Boundary Semantics §5](javascript-boundary.md), and an erased `None` that reaches an outbound boundary position is emitted as that position's selected representation, which need not be `undefined`.

## 3. Operation Classification

### 3.1 Primitive Operations (Alex Witnesses Directly)

| Operation | Signature | MLIR Generation |
|-----------|-----------|-----------------|
| `Option.None` | `unit -> 'T option` | Create struct with tag=0 |
| `Option.Some` | `'T -> 'T option` | Create struct with tag=1, value |
| `Option.isSome` | `'T option -> bool` | Extract tag, compare to 1 |
| `Option.isNone` | `'T option -> bool` | Extract tag, compare to 0 |
| `Option.get` | `'T option -> 'T` | Project the selected payload under an established same-value Some premise or admitted failure contract; no unchecked absent-payload read |

### 3.2 Higher-Order Functions (Baker Decomposes)

| Category | Operations | Description |
|----------|------------|-------------|
| **Transformers** | `map`, `map2`, `map3` | Apply function if Some |
| **Binders** | `bind`, `flatten` | Chain optional computations |
| **Defaults** | `defaultValue`, `defaultWith`, `orElse`, `orElseWith` | Provide fallback values |
| **Folds** | `fold`, `foldBack` | Eliminate an optional payload into an independently typed state |
| **Predicates** | `filter`, `exists`, `forall` | Conditional Some/None |
| **Conversion** | `toList`, `toArray`, `toNullable`, `ofNullable` | Type conversions |
| **Iteration** | `iter` | Side-effect if Some |

## 4. HOF Decomposition Specifications

### 4.1 Option.map

```fsharp
Option.map : ('a -> 'b) -> 'a option -> 'b option
```

**Decomposition**:
```fsharp
let map f opt =
    match opt with
    | Some x -> Some (f x)
    | None -> None
```

**Baker Recipe**:
```fsharp
recipe {
    let! isSome = isSome optId
    let! someCase = recipe {
        let! value = getValue optId elemType
        let! mapped = app1 mapperNodeId value outputType
        return! some mapped outputType
    }
    let! noneCase = none outputType
    return! ifThenElse isSome someCase noneCase optionOutputType
}
```

### 4.2 Option.bind

```fsharp
Option.bind : ('a -> 'b option) -> 'a option -> 'b option
```

**Decomposition**:
```fsharp
let bind f opt =
    match opt with
    | Some x -> f x
    | None -> None
```

**Baker Recipe**: Similar to map, but `f x` returns an option directly (no wrapping).

### 4.3 Option.defaultValue

```fsharp
Option.defaultValue : 'a -> 'a option -> 'a
```

**Decomposition**:
```fsharp
let defaultValue def opt =
    match opt with
    | Some x -> x
    | None -> def
```

**Baker Recipe**: Retain the input's shared identity, test its case, and place
payload projection inside the selected Some body. The None body retains the
fallback's shared computation. The payload read is not unconditional setup for
the decision, and neither a tag test nor the unselected arm forces a payload.

### 4.4 Option.defaultWith

```fsharp
Option.defaultWith : (unit -> 'a) -> 'a option -> 'a
```

**Decomposition**:
```fsharp
let defaultWith defThunk opt =
    match opt with
    | Some x -> x
    | None -> defThunk ()
```

`Option.defaultWith` shall invoke `defThunk` only for `None` (§6, item 5).

### 4.5 Option.orElse

```fsharp
Option.orElse : 'a option -> 'a option -> 'a option
```

**Decomposition**:
```fsharp
let orElse ifNone opt =
    match opt with
    | Some _ -> opt
    | None -> ifNone
```

### 4.6 Option.orElseWith

```fsharp
Option.orElseWith : (unit -> 'a option) -> 'a option -> 'a option
```

**Decomposition**:
```fsharp
let orElseWith ifNoneThunk opt =
    match opt with
    | Some _ -> opt
    | None -> ifNoneThunk ()
```

`Option.orElseWith` shall invoke `ifNoneThunk` only for `None` (§6, item 5).

### 4.7 Option.filter

```fsharp
Option.filter : ('a -> bool) -> 'a option -> 'a option
```

**Decomposition**:
```fsharp
let filter predicate opt =
    match opt with
    | Some x -> if predicate x then Some x else None
    | None -> None
```

**Baker Recipe**:
```fsharp
recipe {
    let! isSome = isSome optId
    let! filteredSome = recipe {
        let! value = getValue optId elemType
        let! passes = app1 predicateId value boolType
        let! keepSome = some value elemType
        let! discardNone = none elemType
        return! ifThenElse passes keepSome discardNone optionType
    }
    let! noneCase = none elemType
    return! ifThenElse isSome filteredSome noneCase optionType
}
```

### 4.8 Option.exists

```fsharp
Option.exists : ('a -> bool) -> 'a option -> bool
```

**Decomposition**:
```fsharp
let exists predicate opt =
    match opt with
    | Some x -> predicate x
    | None -> false
```

### 4.9 Option.forall

```fsharp
Option.forall : ('a -> bool) -> 'a option -> bool
```

**Decomposition**:
```fsharp
let forall predicate opt =
    match opt with
    | Some x -> predicate x
    | None -> true  // Vacuously true
 
```

### 4.10 Option.iter

```fsharp
Option.iter : ('a -> unit) -> 'a option -> unit
```

**Decomposition**:
```fsharp
let iter action opt =
    match opt with
    | Some x -> action x
    | None -> ()
```

### 4.11 Option.toList

```fsharp
Option.toList : 'a option -> 'a list
```

**Decomposition**:
```fsharp
let toList opt =
    match opt with
    | Some x -> [x]
    | None -> []
```

### 4.12 Option.toArray

```fsharp
Option.toArray : 'a option -> 'a array
```

**Decomposition**:
```fsharp
let toArray opt =
    match opt with
    | Some x -> [| x |]
    | None -> [| |]
```

### 4.13 Option.flatten

```fsharp
Option.flatten : 'a option option -> 'a option
```

**Decomposition**:
```fsharp
let flatten opt =
    match opt with
    | Some inner -> inner
    | None -> None
```

### 4.14 Option.map2

```fsharp
Option.map2 : ('a -> 'b -> 'c) -> 'a option -> 'b option -> 'c option
```

**Decomposition**:
```fsharp
let map2 f opt1 opt2 =
    match opt1, opt2 with
    | Some x, Some y -> Some (f x y)
    | _ -> None
```

### 4.15 Option.map3

```fsharp
Option.map3 : ('a -> 'b -> 'c -> 'd) -> 'a option -> 'b option -> 'c option -> 'd option
```

**Decomposition**:
```fsharp
let map3 f opt1 opt2 opt3 =
    match opt1, opt2, opt3 with
    | Some x, Some y, Some z -> Some (f x y z)
    | _ -> None
```

### 4.16 Option.fold

```fsharp
Option.fold : ('State -> 'T -> 'State) -> 'State -> 'T option -> 'State
```

```fsharp
let fold folder state opt =
    match opt with
    | Some value -> folder state value
    | None -> state
```

The state and payload are independently quantified NTU types. Their dimensional
and resource relationships SHALL be retained at the folder's two argument edges
and its result edge. The result has the supplied state's type; there is no
implicit widening or dimensional conversion between state and payload.
Explicit type arguments use `Option.fold<'State, 'T>`.

### 4.17 Option.foldBack

```fsharp
Option.foldBack : ('T -> 'State -> 'State) -> 'T option -> 'State -> 'State
```

```fsharp
let foldBack folder opt state =
    match opt with
    | Some value -> folder value state
    | None -> state
```

Explicit type arguments use `Option.foldBack<'State, 'T>` in the same state,
payload order as `fold`.

Both folds follow [default demand and sharing](expressions.md#default-demand-and-sharing).
Demanding the fold result requires the option's case. For `Some`, demand the
folder's result with the argument order shown; the folder determines demand for
the state and payload. For `None`, return the supplied state's shared computation
without demanding or invoking the folder. A demanded state result is evaluated
once through that shared identity. Supplying ordinary operands or forming a partial
application SHALL NOT force unused folder, state or payload expressions.
Partial applications retain already supplied values or deferred identities;
captured storage retains its existing identity and lifetime obligations.

The declared three-argument operation boundary SHALL remain distinct from any
subsequent application of a function-valued state result. Bare aliases SHALL
instantiate the state and payload types independently at each admitted use.
Baker SHALL elaborate these relationships into the graph before Alex witnesses
the resulting conditional and calls; neither fold introduces an Alex intrinsic
or relaxes admission requirements for its state, payload or folder.

## 5. SSA Cost Formulas

The following counts illustrate one fully demanded scalar lowering using
`undef`, `insertvalue` and `extractvalue` notation. Baker SHALL settle demand,
case guards and typed storage; Alex SHALL create the actual SSA operands through
Elements, Patterns and Witnesses in the admitted portable dialects. Cost
accounting SHALL use the operations and storage of the selected realization,
including deferred payloads, aggregate layouts and target lowering.

| Operation | SSA Operations |
|-----------|---------------|
| `None` | 2 (undef + insertvalue tag=0) |
| `Some v` | 3 (undef + insertvalue tag=1 + insertvalue value) |
| `isSome` | 2 (extractvalue + icmp) |
| `isNone` | 2 (extractvalue + icmp) |
| `getValue` | 1 (extractvalue) |
| `map` | 6 + C_mapper (isSome + branch + getValue + apply + wrap) |
| `bind` | 5 + C_binder (isSome + branch + getValue + apply) |
| `defaultValue` | 4 (isSome + branch + getValue or default) |
| `filter` | 8 + C_predicate (nested conditionals) |

## 6. Normative Requirements

1. **Inline Value Representation**: On a pathway that realizes memory layouts, option values SHALL use their admitted tagged value representation without requiring a separately allocated managed option object. Materialized values and retained payloads SHALL follow the containing value's proved lifetime and storage authority under [Discriminated Union Representation §8.2](discriminated-union-representation.md#82-lifetime-constraints); a returned, captured or cached option SHALL NOT retain storage that expires before its uses.
2. **Tag encoding**. A layout-realizing pathway shall encode `None` as `0` and `Some` as `1`. The platform policy determines the tag width subject to item 7.
3. **No Null**: `None` SHALL NOT be represented as a null pointer; on a layout-realizing pathway it is a valid struct with tag=0, and on the JSIR pathway an erased `None` is `undefined` per §2.1, never `null`
4. **Decomposition**: Option HOFs SHALL be decomposed by Baker to primitive operations
5. **Lazy defaults**. When the result is demanded, `defaultWith` and `orElseWith` shall invoke the fallback thunk for `None` and shall not invoke it for `Some`. Evaluation of an explicit `eager` operand at the application or formation boundary remains subject to §1.
6. **Vacuous Truth**: `Option.forall` on `None` SHALL return `true`
7. **Tag width**. On a pathway that realizes memory layouts, the stored case index shall occupy at least one byte (`i8`). A Boolean `i1` shall not serve as the tag.
8. **JSIR-Pathway Realization**: On the JSIR pathway, `option<'T>` SHALL be realized erased or reified per §2.1, with the erased form selected only under the §2.1 proof; requirements 4, 5, and 6 bind on every pathway

## 7. Relationship to Result

Option and [Result](error-handling.md) are both sum types with similar operation patterns:

| Option | Result | Semantic Difference |
|--------|--------|---------------------|
| `Some x` | `Ok x` | Success case |
| `None` | `Error e` | Failure case (Option has no error info) |
| `Option.map` | `Result.map` | Transform success |
| `Option.bind` | `Result.bind` | Chain computations |
| `Option.defaultValue` | `Result.defaultValue` | Fallback on failure |

**EXAMPLE** A failed lookup can yield `None`. A validation or I/O failure carrying a reason can yield `Error e`.

## 8. References

- [Native Type Universe § 5.1 Option](native-type-universe.md#51-option) - Option memory layout
