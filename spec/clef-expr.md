---
title: "ClefExpr: CCS Typed Expression Representation"
weight: 600
category: Compiler
status: normative
---

## Overview

`ClefExpr` is the typed expression representation of the Clef Compiler Service (CCS). It projects expression trees on demand from the [SemanticGraph](program-hypergraph.md).

<a id="why-clefexpr-exists"></a>
### Native expression metadata

The projection uses `NativeType`, native witnesses in `WitnessResolution` and compile-time arena or stack affinity. Appendix B summarizes the representation's dependencies.

### Relationship to Other Documents

- [Introduction](introduction.md) gives an overview of CCS.
- [Native Type Universe](native-type-universe.md) specifies the types of expressions.
- [Inference Procedures](inference-procedures.md) specifies how CCS infers and attaches types.

---

## Part 1: Core Design

### 1.1 Expression-Centric View

The SemanticGraph stores program structure as nodes connected by edges. Each node carries the following data.
- A unique `NodeId`
- A `SemanticKind` (what construct it represents)
- A `NativeType` attached during construction
- Optional `WitnessResolution` (for SRTP calls)
- Reachability marks (`IsReachable` for soft-delete)

The tree supports pretty-printing, JSON serialization, IDE navigation, Baker nanopass settlement and portable MLIR lowering.

### 1.2 Key Principle: Projection, Not Transformation

The projection shall traverse the graph without copying or transforming the underlying semantic data.

```mermaid
flowchart TB
    SG["SemanticGraph<br/>(nodes + edges)"] --> From["ClefExpr.fromNode"]
    From --> CE["ClefExpr<br/>(expression tree)"]
```

A projection can be regenerated at any point and shall reflect the current graph.

---

## Part 2: Type Definition

### 2.1 Core Expression Type

```clef
type ClefExpr : requireQualifiedAccess, noComparison, noEquality =
    // Bindings
    | LetBinding of name: string * isMutable: bool * value: ClefExpr *
                    body: ClefExpr option * ty: NativeType
    | LetRecBindings of bindings: (string * ClefExpr) list *
                        body: ClefExpr option

    // Functions
    | Lambda of parameters: (string * NativeType) list * body: ClefExpr *
                returnType: NativeType * srtp: WitnessResolution option
    | Application of func: ClefExpr * args: ClefExpr list *
                    returnType: NativeType * srtp: WitnessResolution option

    // Values
    | Literal of value: LiteralValue * ty: NativeType
    | Variable of name: string * ty: NativeType * isMutable: bool *
                  definitionId: NodeId option

    // Control Flow
    | IfThenElse of guard: ClefExpr * thenBranch: ClefExpr *
                   elseBranch: ClefExpr option * ty: NativeType
    | Match of scrutinee: ClefExpr * cases: NativeMatchCase list * ty: NativeType
    | Sequential of exprs: ClefExpr list * ty: NativeType
    | WhileLoop of guard: ClefExpr * body: ClefExpr
    | ForLoop of var: string * start: ClefExpr * finish: ClefExpr *
                isUp: bool * body: ClefExpr

    // Data Structures
    | RecordExpr of fields: (string * ClefExpr) list *
                   copyFrom: ClefExpr option * ty: NativeType
    | UnionCase of caseName: string * payload: ClefExpr option * ty: NativeType
    | TupleExpr of elements: ClefExpr list * ty: NativeType

    // Platform Integration (Layer 1 & 2 bindings)
    | Intrinsic of name: string * args: ClefExpr list * ty: NativeType
    | FFICall of descriptor: FFIDescriptor * args: ClefExpr list * ty: NativeType

    // SRTP (Statically Resolved Type Parameters)
    | TraitCall of memberName: string * constrainedTypes: NativeType list *
                  arg: ClefExpr * resolution: WitnessResolution option * ty: NativeType

    // Structure
    | ModuleDef of name: string * members: ClefExpr list
    | TypeDef of name: string * kind: TypeDefKind * members: ClefExpr list

    // Error Recovery
    | Error of message: string * range: SourceRange
```

### 2.2 Supporting Types

```clef
/// Native match case for pattern matching
type NativeMatchCase = {
    Pattern: NativePattern
    Guard: ClefExpr option
    Body: ClefExpr
}

/// Pattern for match cases
type NativePattern : requireQualifiedAccess =
    | Wildcard
    | Named of name: string * ty: NativeType
    | Literal of value: LiteralValue
    | Constructor of caseName: string * args: NativePattern list
    | Tuple of elements: NativePattern list
    | Record of fields: (string * NativePattern) list
    | Or of left: NativePattern * right: NativePattern
    | And of left: NativePattern * right: NativePattern
    | As of pattern: NativePattern * name: string
    | Typed of pattern: NativePattern * ty: NativeType
    | Null
```

The `NativePattern.Null` case represents a [null pattern](patterns.md#null-patterns)
for diagnostics. The implementation shall reject the pattern with `CCS8010`.
It does not introduce a null value or a runtime test.

---

## Part 3: Key Expression Cases

### 3.1 Variable References

A variable carries its definition location for navigation and inlining.

```clef
| Variable of name: string * ty: NativeType * isMutable: bool * definitionId: NodeId option
```

- `name`: The variable name as written in source
- `ty`: The resolved native type
- `isMutable`: Whether declared with `mutable`
- `definitionId`: Link to the defining node in SemanticGraph (for go-to-definition, inlining)

Example JSON output:
```json
{
  "kind": "Variable",
  "name": "Console.Write",
  "type": "TFun(string -> unit)",
  "isMutable": false,
  "definitionId": 12356
}
```

### 3.2 CCS Intrinsics (Layer 1)

An intrinsic represents a native operation recognized by CCS, such as a system call.

```clef
| Intrinsic of name: string * args: ClefExpr list * ty: NativeType
```

- `name`: The intrinsic name (e.g., `"Sys.write"`, `"Mmio.read"`)
- `args`: The argument expressions
- `ty`: The return type

CCS recognizes intrinsics by module pattern (`Sys.*`, `Mmio.*`). CCS and Baker settle
their source semantics and platform and ABI requirements. Alex witnesses the
settled operations. Composer's backend realizes them for the target.

Example JSON output:
```json
{
  "kind": "Intrinsic",
  "name": "Sys.write",
  "arguments": [
    {"kind": "Literal", "value": "Int 1"},
    {"kind": "Variable", "name": "bufPtr"},
    {"kind": "Variable", "name": "len"}
  ],
  "type": "int"
}
```

### 3.3 FFI Calls (Layer 2)

An FFI call represents an external binding with quotation-carried metadata.

```clef
| FFICall of descriptor: FFIDescriptor * args: ClefExpr list * ty: NativeType
```

- `descriptor`: Metadata extracted from binding quotations (C name, calling convention, etc.)
- `args`: The argument expressions
- `ty`: The return type

Calls through Farscape-generated binding libraries shall follow the ABI specified by the descriptor. See [Platform Bindings](platform-bindings.md) for the three binding layers.

### 3.4 SRTP Trait Calls

The compiler shall resolve calls through statically resolved type parameters (SRTPs) at compile time.

```clef
| TraitCall of memberName: string * constrainedTypes: NativeType list *
              arg: ClefExpr * resolution: WitnessResolution option * ty: NativeType
```

The `resolution` field contains:
```clef
type WitnessResolution = {
    Operator: string           // e.g., "$", "+"
    ArgType: NativeType        // The concrete type
    ResolvedMember: string     // Fully qualified member name
    Implementation: WitnessImplementation
}
```

On success `resolution` is `Some`. On failure it is `None` and the compiler shall issue a diagnostic.

---

## Part 4: Conversion from SemanticGraph

### 4.1 Entry Points

```clef
module ClefExpr =
    /// Get expression trees for all entry points
    let fromEntryPoints (graph: SemanticGraph) : ClefExpr list

    /// Get expression tree starting at a specific node
    let fromNode (graph: SemanticGraph) (nodeId: NodeId) : ClefExpr

    /// Find expression for a named binding
    let fromBinding (graph: SemanticGraph) (name: string) : ClefExpr option
```

### 4.2 Conversion Rules

The following table defines the projection of each listed `SemanticKind`.

| SemanticKind | ClefExpr |
|--------------|------------------|
| `Binding(name, isMut, _, _)` | `LetBinding` with value from children |
| `Lambda(params, bodyId)` | `Lambda` with body from graph traversal |
| `Application(funcId, argIds)` | `Application` with func and args traversed |
| `VarRef(name, defId)` | `Variable` with mutability from definition |
| `Literal(value)` | `Literal` with attached type |
| `Sequential(nodeIds)` | `Sequential` with all nodes traversed |
| `Intrinsic(name)` | `Intrinsic` with children as args |
| `FFICall(descriptor)` | `FFICall` with descriptor and children as args |
| `TraitCall(member, types, argId)` | `TraitCall` with SRTP resolution attached |

---

## Part 5: Semantic Transformation Invariants

CCS shall establish the following invariants during SemanticGraph construction. They apply equally to its `ClefExpr` projection.

**NOTE**  [Elaboration and saturation](/docs/internals/pipeline/baker-saturation-engine/#the-landscape-elaboration-and-saturation) covers the stages that consume the graph.

### 5.1 Lambda Desugaring

A lambda expression can have multiple parameter patterns.

```clef
// Source syntax
fun x y z -> x + y + z
fun (a, b) (c, d) -> a + b + c + d
```

CCS shall represent a multi-parameter lambda by one `Lambda` node with a flat parameter list. The list gives the arity and corresponds directly to the function type.

| Source Syntax | SemanticGraph Representation |
|--------------|------------------------------|
| `fun x -> e` | `Lambda([(x, tx)], body)` |
| `fun x y -> e` | `Lambda([(x, tx); (y, ty)], body)` |
| `fun x y z -> e` | `Lambda([(x, tx); (y, ty); (z, tz)], body)` |

The following nested form violates the invariant for `fun x y z -> e`.
```
Lambda(x, Lambda(y, Lambda(z, body)))
```

A pattern parameter elaborates to [pattern matching](patterns.md) on a synthetic variable.

```clef
// Source
fun (a, b) -> a + b

// Elaborated representation
Lambda([($0, tuple)],
  Match($0, [TuplePattern(a, b) -> a + b]))
```

### 5.2 Curried Call Flattening

CCS shall represent a fully applied curried call by one `Application` node with a flat argument list. Such a call compiles to a direct multi-argument call without intermediate closures.

```clef
// Source
let greet prefix name = printfn "%s, %s!" prefix name
greet "Hello" "World"
```

The call `greet "Hello" "World"` has the following representation.
```
Application(Var(greet), ["Hello"; "World"])
```

The following nested form violates the invariant.
```
Application(Application(Var(greet), ["Hello"]), ["World"])
```

For a partial application, the `Application` node carries only the supplied arguments. Its result type reflects the remaining parameters.

```clef
let greetHello = greet "Hello"  // Partial application
// Represented as:
// Application(Var(greet), ["Hello"])
// with returnType = TFun(string, unit)
 
```

### 5.3 Pipe Operator Reduction

During SemanticGraph construction, CCS shall reduce each pipe operator (`|>`, `<|`, `||>`, `<||`) to direct application. The graph has no `Pipe` node kind.

```clef
// Source with pipe
name |> greet prefix
// Source without pipe (equivalent)
greet prefix name
```

Both source forms yield the same application.
```
// Both source forms produce the same representation:
Application(Var(greet), [Var(prefix); Var(name)])
```

**EXAMPLE** A chain of pipes produces the following nested calls.
```clef
// Source
Console.readln() |> greet prefix
```

The chain expands as follows.
```
Application(Var(greet),
  [Var(prefix);
   Application(Intrinsic(Console.readln), [])])
```

### 5.4 Combined Transformation Example

The following expression combines lambda desugaring, pipe reduction and call flattening.

```clef
// Clef source
let greet prefix name = Console.writeln $"{prefix}, {name}!"

let hello prefix =
    Console.write "Enter your name: "
    Console.readln() |> greet prefix

[<EntryPoint>]
let main argv =
    match argv with
    | [prefix] -> hello prefix
    | _ -> hello "Hello"
    0
```

After graph construction, the `hello` function body has the following form.
```
Lambda([(prefix, string)],
  Seq([
    Application(Intrinsic(Console.write), [Literal("Enter your name: ")]),
    Application(Var(greet), [Var(prefix), Application(Intrinsic(Console.readln), [])])
  ]))
```

The lambda has one parameter. Its final call to `greet` is a single application with the arguments `prefix` and `readln()`.

### 5.5 Recursive Binding NodeId Resolution

For each recursive binding group, CCS shall assign a `NodeId` to every binding and enter the bindings in the environment before checking their bodies.

```clef
// Source
let rec factorial n =
    if n <= 1 then 1
    else n * factorial (n - 1)  // Self-reference to factorial
```

In this example, the `VarRef` to `factorial` resolves through that environment.
After checking each body, the implementation shall attach it to the
corresponding `Binding` node as a child.

**NOTE** CCS records this relation using `SetChildren`.

Every `VarRef` in a normalized graph, including a recursive self-reference, shall have `defId = Some nodeId`.

```
// CORRECT - Self-reference has defId
VarRef ("factorial", Some (NodeId 526))

// WRONG - Missing defId
VarRef ("factorial", None)
```

The rule applies to all three forms of recursion.
- **Simple recursion**: `let rec f x = ... f ...`
- **Nested recursion**: `let f x = let rec loop y = ... loop ... in loop x`
- **Mutual recursion**: `let rec f x = ... g ... and g y = ... f ...`

Alex and other consumers use `defId` for name lookup, including forward references.

### 5.6 Invariants Summary

| Transformation | Guarantee |
|---------------|-----------|
| Multi-param lambda | Single Lambda node with flat parameter list |
| Fully-applied curried call | Single Application node with flat argument list |
| Pipe operators | Reduced to direct Application |
| Pattern lambda | Elaborated to pattern matching on synthetic variable |
| Recursive bindings | All VarRefs (including self-references) have valid `defId` |

Consumers receive a normalized graph. No additional flattening or pipe reduction is required during emission.

---

## Part 6: Debugging Output

### 6.1 Pretty-Print Format

ClefExpr provides a human-readable format for debugging:

```clef
let prettyPrint (indent: int) (expr: ClefExpr) : string
```

**EXAMPLE** The following output shows the nesting of two applications.
```
=== Entry Point 0 ===
Module HelloWorldDirect:
  Let main =
    Lambda(argv) ->
      Seq:
        App(Var(Console.Write -> 12356), [Literal(String "Hello, World!")])
        Seq:
          App(Var(Console.WriteLine -> 12362), [Literal(String "")])
          Literal(Int 0)
```

Key features:
- Indentation reflects nesting
- Variable references show definition IDs (`-> 12356`)
- Applications show function and argument list
- Sequences show child expressions

### 6.2 JSON Format

**EXAMPLE** An `Application` with no SRTP witness has a null
`srtpResolution` field in this JSON representation.

```json
{
  "kind": "Application",
  "function": {
    "kind": "Variable",
    "name": "Console.Write",
    "definitionId": 12356
  },
  "arguments": [
    {
      "kind": "Literal",
      "value": "String \"Hello, World!\""
    }
  ],
  "returnType": "unit",
  "srtpResolution": null
}
```

### 6.3 Intermediate Files

When invoked with `-k` (keep intermediates), CCS shall emit the following files.

| File | Description |
|------|-------------|
| `ccs_expr.json` | Full expression tree in JSON format |
| `ccs_expr.txt` | Pretty-printed text for human reading |
| `ccs_phase_*.json` | SemanticGraph at each phase |

---

## Part 7: Usage Patterns

The following examples illustrate the use of CCS debugging output.

### 7.1 Debugging Missing Inlines

**EXAMPLE** A variable's `definitionId` in `ccs_expr.txt` identifies its
defining node in the corresponding `ccs_phase_*.json` graph. A missing
identifier violates §5.5 for a variable reference in a normalized graph.

### 7.2 Tracing SRTP Resolution

**EXAMPLE** In a `TraitCall` entry, `resolution` gives the resolved member
and implementation (§3.4). A null value indicates an unresolved call.
The `srtpResolution` field in §6.2 belongs to an `Application`.

### 7.3 IDE Integration

**EXAMPLE** An IDE can use `ty` for hover information and `definitionId` to locate the defining node. Variables with the same `definitionId` refer to the same definition.

---

## Appendix A: Complete Type Definition

The complete `ClefExpr` union and supporting pattern and match types are
defined in [Part 2](#part-2-type-definition). The projection interface
comprises the following types and operations.

- `ClefExpr` - The discriminated union type
- `NativePattern` - Pattern types for match cases
- `NativeMatchCase` - Match case with pattern, guard, body
- `ClefExpr` module - Conversion and pretty-printing functions

---

<a id="appendix-b-comparison-with-fcs-fsharpexpr"></a>
## Appendix B. Native representation properties

| Property | `ClefExpr` |
|---|---|
| Source | SemanticGraph projection |
| Types | `NativeType` |
| Null handling | Non-null values |
| SRTP | `WitnessResolution` |
| Memory | Arena or stack affinity |
| BCL and assembly metadata dependencies | None |
| Freestanding compilation | Standalone binary without a managed runtime |

---
