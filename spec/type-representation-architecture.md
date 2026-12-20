---
title: "Type Representation Architecture"
weight: 110
category: Language
status: normative
---

## 1. Overview

This chapter specifies the internal representation of types in the Clef Compiler Service (CCS).

## 2. Core Principle: Reference + Deferred Lookup

A named type refers to its definition through a `TypeConRef`. For a named record, the `TypeDef` node shall hold the field definitions. Field lookup on `TApp(tyconRef, args)` uses `tryGetRecordFields`.

<a id="21-why-this-pattern"></a>
### 2.1 Nominal identity

Two named types refer to the same definition if and only if their `TypeConRef` identities agree. Equality of applied types also requires equality of the corresponding type arguments.

## 3. NativeType Definition

```fsharp
type NativeType =
    /// Polymorphic type: forall 'a. T
    | TForall of typars: TypeParam list * body: NativeType

    /// Type application: tycon<T1, T2, ...>
    /// Named records, primitives and generic applications
    | TApp of tycon: TypeConRef * args: NativeType list

    /// Tuple type: T1 * T2 * ... (isStruct records layout, not a separate tuple syntax)
    | TTuple of elements: NativeType list * isStruct: bool

    /// Array with its element type
    | TArray of element: NativeType

    /// Function type: T1 -> T2
    | TFun of domain: NativeType * range: NativeType

    /// Type variable: 'a
    | TVar of typar: TypeParam

    /// Unit of measure
    | TMeasure of measure: Measure

    /// Anonymous record: {| field1: T1; field2: T2 |} (isStruct records inline layout)
    | TAnon of fields: (string * NativeType) list * isStruct: bool

    /// Discriminated union (inline case representation for pattern matching)
    | TUnion of tycon: TypeConRef * cases: UnionCase list

    /// Byref types
    | TByref of element: NativeType * kind: ByrefKind

    /// Native pointer
    | TNativePtr of element: NativeType

    /// Error recovery
    | TError of message: string
```

### 3.1 Record Types

A named record shall use `TApp(tyconRef, args)`, with an empty argument list for a non-generic record. There is no separate `TRecord` constructor.

The following example detects a record type.
```fsharp
let isRecordType ty =
    match ty with
    | TApp(tycon, _) -> tycon.FieldCount > 0
    | _ -> false
```

The following example retrieves its fields.
```fsharp
let getRecordFields typeName graph =
    match SemanticGraph.recallType typeName graph with
    | Some nodeId ->
        match SemanticGraph.tryGetNode nodeId graph with
        | Some { Kind = SemanticKind.TypeDef(_, TypeDefKind.RecordDef fields, _) } ->
            Some fields
        | _ -> None
    | None -> None
```

### 3.2 Anonymous Records vs Named Records

| Aspect | Named Record | Anonymous Record |
|--------|-------------|------------------|
| Representation | `TApp(tyconRef, [])` | `TAnon(fields, isStruct)` |
| Identity | Nominal (by TypeConRef) | Structural (by field set) |
| Field access | Lookup via TypeDef | Inline in type |
| Clef syntax | `{ Name = "x" }` | `{| Name = "x" |}` |

Two named records with different `TypeConRef` identities remain distinct even when their fields coincide. Anonymous records have structural identity.

**NOTE**  The [design of tuples and records](/docs/design/types/bcl-to-ntu/#products-tuples-and-records) illustrates the product types.

### 3.3 Union Types

`TUnion` identifies the union by `TypeConRef` and carries its cases inline. Pattern matching uses the case structure, tag extraction uses case indices and constructors use the payload types.

## 4. TypeConRef Structure

```fsharp
type TypeConRef = {
    /// Fully qualified type name
    Name: string

    /// Module path
    Module: ModulePath

    /// Type parameters
    ParamKinds: TypeParamKind list

    /// Memory layout (size, alignment)
    Layout: TypeLayout

    /// NTU kind for primitive types (None for composite types)
    NTUKind: NTUKind option

    /// Field count (> 0 indicates record type)
    FieldCount: int
}
```

<a id="41-why-fieldcount"></a>
### 4.1 Field count

A positive `tycon.FieldCount` identifies a record. The count shall agree with the number of fields in the corresponding `TypeDef`. Field types reside in that definition. The reachability rule in §6 applies to the definition.

## 5. Type Definition Lookup

### 5.1 TypeDef Nodes

Type definitions are [SemanticGraph](program-hypergraph.md) nodes.

```fsharp
type TypeDefKind =
    | RecordDef of fields: (string * NativeType) list
    | UnionDef of cases: UnionCase list
    | EnumDef of underlying: NativeType option
    | AbbrevDef of expanded: NativeType
```

### 5.2 Lookup Functions

```fsharp
/// Get record fields by type name
let tryGetRecordFields (typeName: string) (graph: SemanticGraph) : (string * NativeType) list option

/// Get union cases by type name
let tryGetUnionCases (typeName: string) (graph: SemanticGraph) : UnionCase list option
```

### 5.3 When to Use Lookup

| Operation | Uses Lookup? | Why |
|-----------|-------------|-----|
| Type equality | No | Compare TypeConRef identity |
| Type unification | No | Compare TypeConRef identity |
| Field access codegen | Yes | Need field types and offsets |
| Record construction | Yes | Need to verify all fields present |
| Pattern matching | No | TUnion has inline cases |

## 6. Reachability

### 6.1 Type Reference Edges

The graph shall retain a path from each reachable typed node to every `TypeDef` referenced by its type, including references in type arguments and component types.

**EXAMPLE** The following pseudocode illustrates the traversal of component types.

```fsharp
let getTypeDefRefs (node: SemanticNode) =
    let rec collect ty =
        match ty with
        | TApp(tycon, args) ->
            typeDefRefs tycon @ (args |> List.collect collect)
        | TForall(typars, body) -> parameterRefs typars @ collect body
        | TArray element | TByref(element, _) | TNativePtr element -> collect element
        | TFun(d, r) -> collect d @ collect r
        | TTuple(elems, _) -> elems |> List.collect collect
        | TAnon(fields, _) -> fields |> List.collect (snd >> collect)
        | TUnion(tycon, cases) ->
            typeDefRefs tycon @ (cases |> List.collect casePayloadTypes |> List.collect collect)
        | TVar _ | TMeasure _ | TError _ -> []
    collect node.Type
```

### 6.2 Invariant

For every reachable expression E of type T, each `TypeDef` referenced by T shall be reachable.

## 7. Unification

Unification compares the `TypeConRef` identities and unifies corresponding arguments.

```fsharp
let rec unify t1 t2 =
    match t1, t2 with
    | TApp(tc1, args1), TApp(tc2, args2) ->
        if tc1.Name = tc2.Name && tc1.Module = tc2.Module then
            List.iter2 unify args1 args2
        else
            fail "Type mismatch"
    // ... other cases
 
```

## 8. Code Generation

**EXAMPLE** The pseudocode in §§8.1 and 8.2 illustrates field access and construction on an LLVM target. The [portable form](backend-lowering-architecture.md#22-constructs-whose-realization-is-a-target-commitment) carries field access over `memref`. The target pathway realizes address calculations.

### 8.1 Record Field Access

```fsharp
let emitFieldAccess recordExpr fieldName graph =
    match recordExpr.Type with
    | TApp(tycon, args) ->
        match tryGetRecordFields tycon.Name graph with
        | Some declaredFields ->
            let fields = substituteTypeArguments args declaredFields
            let fieldIndex = fields |> List.findIndex (fun (n, _) -> n = fieldName)
            let (_, fieldType) = fields.[fieldIndex]
            emitGEP recordExpr fieldIndex fieldType
        | None ->
            failwith $"Record type {tycon.Name} not found"
    | _ ->
        failwith "Expected record type"
```

### 8.2 Record Construction

```fsharp
let emitRecordConstruction typeName args fieldExprs graph =
    match tryGetRecordFields typeName graph with
    | Some declaredFields ->
        let expectedFields = substituteTypeArguments args declaredFields
        emitStruct expectedFields fieldExprs
    | None ->
        failwith $"Record type {typeName} not found"
```

## 9. Summary

| Concept | Representation | Metadata Access |
|---------|---------------|-----------------|
| Named record | `TApp(tyconRef, args)` | `tryGetRecordFields` |
| Anonymous record | `TAnon(fields, isStruct)` | Inline |
| Union | `TUnion(tyconRef, cases)` | Inline |
| Primitive | `TApp(tyconRef, [])` | `tyconRef.NTUKind` |
| Generic type | `TApp(tyconRef, args)` | Lookup + substitution |
