---
title: "Name Resolution"
weight: 640
category: Compiler
status: normative
---

### Name Environments

Each program point has a name resolution environment with the following
components.

- All referenced source packages and native libraries.
- _ModulesAndNamespaces_ : a table that maps dotted module paths (`long-ident`s) to module signatures (Clef has no `namespace` construct; dotted paths such as `Fidelity.Collections` are modules).

    If the program references multiple packages, the packages are added to the name resolution
    environment in the order in which the references appear in the project file.

- _ExprItems_ : a table that maps names to the following items:
    - A value
    - A union case for use when constructing data
    - An active pattern result tag for use when returning results from active patterns
- _FieldLabels_ : a table that maps names to sets of field references for record types
- _PatItems_ : a table that maps names to the following items:
    - A union case, for use when pattern matching on data
    - An active pattern case name, for use when specifying active patterns
    - A literal definition (matched as a constant pattern when capitalized or written qualified)
- _Types_ : a table that maps names to type definitions. Two queries are supported on this table:
    - Find a type by name alone. This query may return multiple types. For example, a type name like `Map` may resolve to multiple generic types with different arities.

    - Find a type by name and generic arity `n`. This query returns at most one type. For example, the resolution of `Map` with `n = 2` returns a single type `Map<'Key, 'Value>`.
- _ExtensionsInScope_ : a table that maps type names to one or more optional extension member definitions

The dot notation is resolved during type checking by consulting these tables.

<a id="name-resolution-in-module-and-namespace-paths"></a>

### Name Resolution in Module Paths

Given a `long-ident` and an environment `env`, _Name Resolution in Module
Paths_ returns the module signatures in scope that match the path.

1. Consult the _ModulesAndNamespaces_ table to resolve the `long-ident` prefix to module signatures.
2. If any identifiers remain unresolved, recursively consult the declared sub-modules of those modules.
3. Concatenate all the results.

<a id="opening-modules-and-namespace-declaration-groups"></a>

### Opening Modules

An explicit `open` declaration introduces accessible names within its enclosing lexical scope.
These imported names are not declarations exported by that scope, and the import does not carry
into an unrelated module. Accessible contents can also be referenced
by a qualified path without an `open`. Module abbreviations provide local, private paths, as specified
in [Module Abbreviations](namespaces-and-modules.md#module-abbreviations).

Clef rejects `[<AutoOpen>]`; opening a module does not implicitly open its submodules. See
[Custom Attributes Recognized by Clef](special-attributes-and-types.md#custom-attributes-recognized-by-clef).

When a module `F` is opened, the compiler adds items to the name environment as follows:

1. Add each type definition in the original order of declaration in `F`. Adding a type definition
    involves the following procedure:
    - If the type definition is a record, add the record field labels to the _FieldLabels_ table, unless
    the type has the `requireQualifiedAccess` trait.
    - If the type is a union, add the union cases to the _ExprItems_ and _PatItems_ tables, unless the
    type has the `requireQualifiedAccess` trait.
    - Add the type to the _Types_ table. For generic types such as `List<'T>`, add an entry under
    `List` that records the generic arity.

2. Add each value in the original order of declaration in `F`, as follows:

    - Add the value to the _ExprItems_ table.
    - If any value is an active pattern, add the tags of that active pattern to the _PatItems_ table
    according to the original order of declaration.
    - If the value is a literal, add it to the _PatItems_ table.
3. Add the member contents of each type extension in `F` to the _ExtensionsInScope_ table according
    to the original order of declaration in `F`.
4. Add each sub-module in `F` to the _ModulesAndNamespaces_
    table according to the original order of declaration in `F`.

### Name Resolution in Expressions

Given an input `long-ident`, environment `env`, and an optional count `n` of the number of subsequent
type arguments `<_, ..., _>`, _Name Resolution in Expressions_ computes a result that contains the
interpretation of the `long-ident` `<_, ..., _>` prefix as a value or other expression item, and a residue
path `rest`.

How Name Resolution in Expressions proceeds depends on whether `long-ident` is a single identifier
or is composed of more than one identifier.

If `long-ident` is a single identifier `ident`:

1. Look up `ident` in the _ExprItems_ table. Return the result and empty `rest`.
2. If `ident` does not appear in the _ExprItems_ table, look it up in the _Types_ table, with generic arity
    that matches `n` if available. Return this type and empty `rest`.
3. If `ident` does not appear in either the _ExprItems_ table or the _Types_ table, fail.

If `long-ident` is composed of more than one identifier `ident.rest`, _Name Resolution in Expressions_
proceeds as follows:

1. If `ident` exists as a value in the _ExprItems_ table, return the result, with `rest` as the residue.
2. If `ident` does not exist as a value in the _ExprItems_ table, perform a backtracking search as
    follows:

    - Consider each division of `long-ident` into `[module-path].ident[.rest]`, in
    which `module-path` becomes successively longer.
    - For each such division, consider each module signature `F` in the list produced by resolving
    `module-path` via _Name Resolution in Module Paths_.
    - For each such `F`, attempt to resolve `ident[.rest]` in the following order. If any resolution
    succeeds, then terminate the search:
        - A value in `F`. Return this item and `rest`.
        - A union case in `F`. Return this item and `rest`.
        - A type in `F`. If `rest` is empty, then return this type; if not, resolve using _Name
        Resolution for Members_.
        - A sub-module in `F`. Recursively resolve `rest` against the contents of this module.
3. If steps 1 and 2 do not resolve `long-ident`, look up `ident` in the _Types_ table.

    - If the generic arity `n` is available, then look for a type that matches both `ident` and `n`.
    - If no generic arity `n` is available, and `rest` is not empty:
        - If the _Types_ table contains a type `ident` that does not have generic arguments,
        resolve to this type.
        - If the _Types_ table contains a unique type `ident` that has generic arguments, resolve
        to this type. However, if the overall result of the _Name Resolution in Expressions_
        operation is a member, and the generic arguments do not appear in either the
        return or argument types of the item, warn that the generic arguments cannot be
        inferred from the type of the item.
        - If neither of the preceding steps resolves the type, give an error.
    - If rest is empty, return the type, otherwise resolve using _Name Resolution for Members_.
4. If steps 1-3 do not resolve `long-ident`, look up `ident` in the _ExprItems_ table and return the result
    and residue `rest`.
5. Otherwise, if `ident` is a symbolic operator name, resolve to an item that indicates an implicitly
    resolved symbolic operator.
6. Otherwise, fail.

For an ambiguous expression, resolution returns the first result in this order.

```fsharp
module M =
    type C =
        | C of string
        | D of string
        member x.Prop1 = 3
    type Data =
        | C of string
        | E
        member x.Prop1 = 3
        member x.Prop2 = 3
    let C = 5

module Client =
    open M
    let C = 4
    let D = 6

    let test1 = C               // resolves to the value C
    let test2 = C.ToString()    // resolves to the value C with residue ToString
    let test3 = M.C             // resolves to the value M.C
    let test4 = M.Data.C        // resolves to the union case M.Data.C
    let test5 = M.C.C           // error: first part resolves to the value M.C,
                                // and this contains no field or property "C"
    let test6 = C.Prop1         // error: the value C does not have a property Prop
    let test7 = M.E.Prop2       // resolves to M.E, and then a property lookup
 
```

Generic arity participates in type lookup. The following table assumes
that each candidate provides a static member `P` of type `int`.

| Candidates | Expression | Result |
| --- | --- | --- |
| `M.C<'T>`, `M.C<'T,'U>` | `M.C.P` | Ambiguous |
| `M.C<'T>`, `M.C<'T,'U>` | `M.C<int>.P` or `M.C<_>.P` | The one-parameter type |
| `M.C<'T>`, `M.C<'T,'U>` | `M.C<int,int>.P` or `M.C<_,_>.P` | The two-parameter type |
| `M.C`, `M.C<'T>` | `M.C.P` or `M.C< >.P` | The non-generic type |
| `M.C`, `M.C<'T>` | `M.C<_>.P` | The one-parameter type |
| `M.C<'T>` alone | `M.C.P` | The one-parameter type, with a warning because the type of `P` does not determine `'T` |

For a single identifier a value takes precedence over a module.

```fsharp
let Foo = 1

module Foo =
    let ABC = 2
let x1 = Foo // evaluates to 1
 
```

A static member may be selected through a type name.

```clef
type Foo = { Value: int }
with
    static member ABC = 2
let x1 = Foo.ABC
```

### Name Resolution for Members

_Name Resolution for Members_ is a sub-procedure used to resolve `.member-ident[.rest]` to a
member, in the context of a particular type `type`. Clef has no class inheritance hierarchy; member
lookup inspects only `type` itself and extensions in scope.

_Name Resolution for Members_ resolves `member-ident` on `type` in the following order:

1. A union case of `type`.
2. A property group of `type`.
3. A method group of `type`.
4. A field of `type`.
5. A property group of extension members of `type`, by consulting the _ExtensionsInScope_ table.
6. A method group of extension members of `type`, by consulting the _ExtensionsInScope_ table.
7. A nested type `type-nested` of `type`. Recursively resolve `.rest` if it is present, otherwise return `type-nested`.

**EXAMPLE**  An instance member is resolved on the receiver's type.

```clef
type Entry = { Text: string }
with
    member e.Append(s: string) = { Text = e.Text + s }

let entry = { Text = "abc" }
let result = entry.Append("d")
```

### Name Resolution in Patterns

Pattern resolution follows [expression name resolution](#name-resolution-in-expressions)
with the _PatItems_ table in place of _ExprItems_. A name may resolve to
a union case, a literal value or an active pattern case. Otherwise a single
identifier may introduce a [pattern variable](patterns.md#named-patterns).
Ordinary value definitions have no entry in _PatItems_.

```fsharp
let C = 3
match 4 with
| C -> sprintf "matched, C = %d" C
| _ -> sprintf "no match, C = %d" C
```

The result is `"matched, C = 4"`. The pattern binds `C` to the input.
In the following example, `C` is a literal definition.

```fsharp
let literal C = 3

match 4 with
| C -> sprintf "matched, C = %d" C
| _ -> sprintf "no match, C = %d" C
```

The result is `"no match, C = 3"` because `C` is present in _PatItems_.

### Name Resolution for Types

_Name Resolution for Types_ is used to resolve `long-ident` in the context of a syntactic type. A generic
arity that matches `n` is always available. The result is a type definition and a possible residue `rest`.

_Name Resolution for Types_ proceeds through the following steps:

1. Given `ident[.rest]`, look up `ident` in the _Types_ table, with generic arity `n`. Return the result and
    residue `rest`.
2. If `ident` is not present in the _Types_ table:

    - Divide `long-ident` into `[module-path].ident[.rest]`, in which `module-path` becomes successively longer.
    - For each such division, consider each module `F` in the list
    that results from resolving `module-path` by [name resolution in module paths](#name-resolution-in-module-paths).
    - For each such `F`, attempt to resolve `ident[.rest]` in the following order.
      Stop when the type is resolved.
        1) A type in `F`. Return this type and residue `rest`.
        2) A [sub-]module in `F`. Recursively resolve `rest` against the contents of this module.

In the following example, the name `C` on the last line resolves to the named type `M.C<_,_>` because `C`
is applied to two type arguments:

```fsharp
module M =
    type C<'T, 'U> = 'T * 'T * 'U

module N =
    type C<'T> = 'T * 'T

open M
open N

let x : C<int, string> = (1, 1, "abc")
```

### Name Resolution for Type Variables

Within a type variable environment, each occurrence of a type variable
name denotes the same inference variable.

```fsharp
let f x y = (x:'T), (y:'T)
```

Both `x` and `y` have the type denoted by `'T`. The inferred signature is

```fsharp
val f<'T> : 'T -> 'T -> 'T * 'T
```

The map is used throughout the processing of expressions and types in a left-to-right order. It is
initially empty for any member or any other top-level construct that contains expressions and types.
Entries are eliminated from the map after they are generalized. As a result, the following code
checks correctly:

```fsharp
let f () =
    let g1 (x:'T) = x
    let g2 (y:'T) = (y:string)
    g1 3, g1 "3", g2 "4"
```

The compiler generalizes `g1`, which is applied to both integer and string types. The type variable `'T` in
`(y:'T)` on the third line refers to a different type inference variable, which is eventually constrained to
be type `string`.

### Field Label Resolution

Resolution of `field1` through `fieldN` in `{ field1 = expr; ...; fieldN = expr }`
determines the record type and its [layout](native-type-universe.md#32-records-named-products)
at compile time.

#### Step 1: Candidate Set Construction

For each `field-label_i` in the record expression:

1. If `field-label_i` is a single identifier `fld` AND the initial type is known to be a record type `R<_, ..., _>` that has field `F_i` with name `fld`, then `field-label_i` resolves to `F_i` directly.

2. Otherwise, look up `field-label_i` in the _FieldLabels_ table. This yields a set of field references `FSet_i`, where each reference identifies a field in some record type. The corresponding set of record types is `RSet_i`.

A record expression with no field definitions shall produce CCS8701. A field label that has no record candidate in scope shall produce CCS8702.

#### Step 2: Type Resolution via Intersection

Compute the intersection of all candidate record type sets:

```
R_candidates = RSet_1 ∩ RSet_2 ∩ ... ∩ RSet_n
```

An expected record type or a qualified field label shall constrain the owning record before ambiguity is decided. For a fresh, complete record literal, the set of supplied field definitions shall also constrain completeness: if candidates defining exactly that field set exist, candidates requiring additional fields shall be removed. A field projection or a partial copy-update shall not use the absence of other field definitions as evidence that those fields do not exist.

When more than one admissible record type remains in `R_candidates` (whether for a field projection `e.f`, a record literal, or a copy-update expression), the latest record definition in scope wins:

| Cardinality | Result |
|-------------|--------|
| 0 | Error CCS8703: "No single record type contains all specified fields" |
| 1 | Success: The unique record type `R` is identified |
| > 1 | Success: The latest admissible record definition `R` in scope is selected |

#### Step 3: Completeness Verification

For the resolved record type `R`, verify that every field defined in `R` has exactly one corresponding `field-label_i` in the expression. Missing fields result in error CCS8705.

<a id="step-4-layout-computation-clef-extension"></a>

#### Step 4. Layout Computation

For a record with natural sequential layout, the compiler shall determine
offsets in declaration order. [Type traits](type-definitions.md#type-traits)
specify other layouts.

For the resolved record type `R` with fields `f_1, f_2, ..., f_n` in declaration order:

1. Initialize `offset = 0`, `max_align = 1`
2. For each field `f_i` with type `T_i`:
   - Compute `(size_i, align_i) = layoutOf(T_i)`
   - Compute padding: `pad = (align_i - (offset mod align_i)) mod align_i`
   - Set `offset_i = offset + pad`
   - Update `offset = offset_i + size_i`
   - Update `max_align = max(max_align, align_i)`
3. Compute final padding for struct alignment: `final_pad = (max_align - (offset mod max_align)) mod max_align`
4. Total layout: `TypeLayout.Inline(offset + final_pad, max_align)`

The resolved record type carries this computed layout, ensuring deterministic memory representation throughout the compilation pipeline.

#### Step 5: Return Resolution

Return the resolved record type `R` with:
- Type constructor reference (including computed layout)
- Field types in declaration order
- Memory offsets for each field

#### Error Codes

| Code | Condition |
|------|-----------|
| CCS8701 | Record expression has no field definitions |
| CCS8702 | Field name not found in any record type in scope |
| CCS8703 | No single record type contains all specified fields |
| CCS8704 | Retired (when multiple record types remain admissible, the latest definition in scope is selected) |
| CCS8705 | Record expression is incomplete (missing required fields) |

A field-table reference whose owning record definition is absent violates a compiler invariant and shall produce CCS8090; it is distinct from a source field-resolution failure.
