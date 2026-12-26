---
title: "Application Resolution"
weight: 620
category: Compiler
status: normative
---

## Resolving Application Expressions

The implementation shall resolve an application, including a chain of
dot lookups such as `x.Y<int>.Z(g).H.I.j`, by decomposition and lookup.

1. Repeatedly decompose the application expression into a leading expression `expr` and a list of
    projections `projs`. Each projection has the following form:
    - `.long-ident-or-op` is a dot lookup projection.
    - `expr` is an application projection.
    - `<types>` is a type application projection.

   For example:
    - `x.y.Z(g).H.I.j` decomposes into `x.y.Z` and projections `(g)`, `.H.I.j`.
    - `x.M<int>(g)` decomposes into `x.M` and projections `<int>`, `(g)`.
    - `f x` decomposes into `f` and projection `x`.

    Juxtaposition denotes a sequence of projections, as in
    `(expr).long-ident<types>(expr)`. The notation `.rest + projs` denotes
    `projs` when `rest` is empty and `.rest projs` otherwise.

2. After decomposition:
    - If `expr` is a long identifier expression `long-ident`, apply _Unqualified Lookup_ ([§](inference-application-resolution.md#unqualified-lookup)) on `long-ident` with projections `projs`.
    - If `expr` is not such an expression, check the expression against an arbitrary initial type `ty`, to
       generate an elaborated expression `expr`. Then process `expr`, `ty`, and `projs` by using
       _Expression-Qualified Lookup_ ([§](inference-application-resolution.md#expression-qualified-lookup))

### Unqualified Lookup

Unqualified lookup resolves a prefix of `long-ident.projs` in the
environment `env`. The remaining projections are resolved recursively.
Examples range from `sin` to `Array.init 10 id |> Array.length`.

1. Resolve `long-ident` by using _Name Resolution in Expressions_ ([§](inference-name-resolution.md)). This returns a _name resolution item_ `item` and a _residue long identifier_ `rest`.

For example, the result of _Name Resolution in Expressions_ for `v.X.Y` may be a value reference `v`
along with a residue long identifier `X.Y`. Likewise, `N.X(args).Y` may resolve to a
member `N.X` and a residue long identifier `Y`.

_Name Resolution in Expressions_ also takes as input the presence and count of subsequent type
arguments in the first projection. If the first projection in `projs` is `<tyargs>`, _Unqualified Lookup_
invokes _Name Resolution in Expressions_ with a known number of type arguments. Otherwise, it
is invoked with an unknown number of type arguments.

2. Apply _Item-Qualified Lookup_ for `item` and (`rest` + `projs`).

### Item-Qualified Lookup

Item-qualified lookup resolves `item.projs`, recursively applying lookup
to the projections remaining after each prefix.

1. If `item` is not one of the following, return an error:
    - A named value
    - A unique type
    - A union case or an active pattern result element tag
    - A group of named types
    - A group of methods
    - A group of indexer getter properties
    - A single non-indexer getter property
    - A static field
    - An implicitly resolved symbolic operator name
2. A leading `<types>` denotes a type application followed by the remaining projections.
3. Apply the rule for the resolved item.
    - For a value reference `v`, instantiate its type scheme to obtain
      `ty` as follows.

        - If the first projection is `<types>`, process the types and use the results as the
        arguments to instantiate the type scheme.
        - If the first projection is not `<types>`, the type scheme is _freshly instantiated_.
        - A program shall not apply `RequiresExplicitTypeArguments`
          ([`CLEF6003`](special-attributes-and-types.md#pruned-vestigial-attributes)).
        - If the value has type `byref<ty2>`, add a byref dereference to the elaborated
        expression.

        Apply _Expression-Qualified Lookup_ to `ty` and any remaining projections.

    - If `item` is a type name, where `projs` begins with `<types>.long-ident`

        - Process the types and use the results as the arguments to instantiate the named
        type reference, thus generating a type `ty`.
        - Apply _Name Resolution for Members_ to `ty` and `long-ident`, which generates a new
        `item`.
        - Apply _Item-Qualified Lookup_ to the new `item` and any remaining projections.

    - If `item` is a group of type names where `projs` begins with `<types>` or `expr` or `projs` is empty

        - Instantiate the named type reference with the types in `<types>`,
          if supplied. Otherwise instantiate it freshly. Let `ty` be the
          resulting type.
        - For an admitted constructor, resolve `ty(expr)` with argument
          `expr`. With no projections, resolve the constructor as a
          function value on a fresh argument. The lexical token `new`
          is an [ordinary identifier](lexical-analysis.md#identifiers-and-keywords).
        - Apply _Expression-Qualified Lookup_ to the type of the resulting
          expression and any remaining projections.

    - If `item` is a group of method references

        - Apply _Method Application Resolution_ for the method group. _Method Application Resolution_
          accepts an optional set of type arguments and a syntactic expression
            argument. Determine the arguments based on what `projs` begins with:
            - `<types> expr`, then use `<types>` as the type arguments and `expr` as the
               expression argument.
            - `expr`, then use `expr` as the expression argument.
            - anything else, use no expression argument or type arguments.
        - Let `fty` be the actual return type that results from _Method Application Resolution_.
            Apply _Expression-Qualified Lookup_ to `fty` and any remaining projections.

    - If `item` is a group of property indexer references

        - Determine the arguments as for a group of methods.
        - Apply _Method Application Resolution_ to the underlying indexer
          getter methods. Let `fty` be the actual return type.
        - Apply _Expression-Qualified Lookup_ to `fty` and any remaining projections.

    - If `item` is a static field reference
        - Check the field for accessibility and attributes.
        - Let `fty` be the actual type of the field, taking into account the type `ty` via which the
          field was accessed in the case where this is a field in a generic type.
        - Apply _Expression-Qualified Lookup_ to `fty` and `projs`.

    - If `item` is a [union case tag](discriminated-union-representation.md) or active pattern result element tag
        - Check the tag for accessibility and attributes.
        - If `projs` begins with `expr`, use `expr` as the expression argument.
        - Otherwise, use no expression argument or type arguments. In this case, build a
          function expression for the union case.
        - Let `fty` be the actual type of the union case.
        - Apply _Expression-Qualified Lookup_ to `fty` and remaining `projs`.

    - If `item` is a unique type name `C` where `projs` is empty
        - Check the type for accessibility and attributes.
        - Instantiate `C` freshly to obtain a type `ty` and resolve its
          constructor, if admitted, as a function on a fresh argument.

    - If `item` is an event reference

        - Check the event for accessibility and attributes.
        - Let `fty` be the actual type of the event.
        - Apply _Expression-Qualified Lookup_ to `fty` and `projs`.

    - If `item` is an implicitly resolved symbolic operator name `op`

        - If `op` is a unary, binary, or ternary operator, resolve through a member constraint on ordinary generic type variables `'a`, `'b`, `'c` ([§](types-and-type-constraints.md#member-constraints)):

            ```clef
            (fun (x: 'a) -> 'a.(op) x)
            (fun (x: 'a) (y: 'b) -> ('a or 'b).(op) (x, y))
            (fun (x: 'a) (y: 'b) (z: 'c) -> ('a or 'b or 'c).(op) (x, y, z))
            ```

        - The resulting expressions invoke static member constraints ([§](expressions.md#member-constraint-invocation-expressions)),
        enabling type-directed member resolution at compile time without requiring `inline` or `^` sigils.
        - Recheck the entire expression with additional subsequent projections `.projs`.

### Expression-Qualified Lookup

Given an elaborated expression `expr` of type `ty`, and projections `projs`, _Expression-Qualified Lookup_
computes the “lookups or applications” for `expr.projs`.

Expression-Qualified Lookup proceeds through the following steps:

1. Inspect `projs` and process according to the following table.

    | `projs` | Action | Comments |
    | --- | --- | --- |
    | Empty | Assert that the type of the overall, original application expression is `ty`. | Checking is complete.|
    | Starts with `(expr2)` | Apply _Function Application Resolution_ ([§](inference-application-resolution.md#function-application-resolution)). | Checking is complete when _Function Application Resolution_ returns. |
    | Starts with `<types>` | Fail. | A type instantiation shall apply only to a generic type, method or value. |
    | Starts with `.long-ident` | Resolve `long-ident` using _Name Resolution for Members_ ([§](inference-name-resolution.md#name-resolution-for-members)). Return a name resolution item `item` and a residue long identifier `rest`. Continue processing at step 2. | For example, for `ty = string` and `long-ident = Length`, _Name Resolution for Members_ returns a property reference to the `Length` property of the string type. |

2. If Step 1 returned an `item` and `rest`, report an error if `item` is not one of the following:
    - A group of methods.
    - A group of instance getter property indexers.
    - A single instance, non-indexer getter property.
    - A single instance field.
3. Proceed based on `item` as follows:

    - If `item` is a group of methods
        - Apply _Method Application Resolution_ for the method group. _Method Application Resolution_ accepts an optional set of type arguments and a syntactic expression argument. If `projs` begins with:
            - `<types>(arg)`, then use `<types>` as the type arguments and `arg` as
            the expression argument.
            - `(arg)`, then use `arg` as the expression argument.
            - otherwise, use no expression argument or type arguments.

        - Let `fty` be the actual return type resulting from _Method Application Resolution_. Apply _Expression-Qualified Lookup_ to `fty` and any remaining projections.

    - If `item` is a group of indexer properties
        - Determine the arguments as for a group of methods.
        - Apply _Method Application Resolution_ to the underlying indexer
          getter methods. Let `fty` be the actual return type.
        - Apply _Expression-Qualified Lookup_ to `fty` and any remaining projections.

    - If `item` is a non-indexer getter property
        - Apply _Method Application Resolution_ to the getter alone, with no
          type arguments and one `()` argument. Let `fty` be the actual return type.
        - Apply _Expression-Qualified Lookup_ to `fty` and any remaining projections.

    - If `item` is an instance field `F`

        - Check the field for accessibility and attributes.
        - Let `fty` be the actual type of the field (taking into account the type `ty`
          by which the field was accessed).
        - Verify that `ty` is the containing type of the field after instantiation.
        - Produce an elaborated form for `expr.F`. If `F` is a field in a value type
          then take the address of `expr` by using the _AddressOf_(`expr, NeverMutates`) operation [§](expressions.md#taking-the-address-of-an-elaborated-expression).
        - Apply _Expression-Qualified Lookup_ to `fty` and `projs`.

## Function Application Resolution

Given expressions `f` and `expr` where `f` has type `ty`, and given subsequent projections `projs`, _Function
Application Resolution_ does the following:

1. Asserts that `f` has type `ty1 -> ty2` for new inference variables `ty1` and `ty2`.
2. If the assertion succeeds:

    - Check `expr` with the initial type `ty1`.
    - Process `projs` using _Expression-Qualified Lookup_ against `ty2`.
3. If the assertion fails, and `expr` has the form `{ computation-expr }`:

    - Check the expression as the [computation expression](expressions.md) form `f { computation-expr }`, giving result type `ty1`.
    - Process `projs` using Expression-Qualified Lookup against `ty1`.

## Method Application Resolution

Method application resolution checks a member `M` against initial type `ty`.
Its optional inputs are the type arguments `<ActualTypeArgs>`, receiver
`obj` and argument `arg`. The rules apply only to admitted
[member declarations and calls](type-definitions.md#no-implicit-member-conversions-or-overloading).
The implementation shall resolve named and optional arguments, require an
explicit address-of or reference expression for writable `byref` and `outref`
parameters, and resolve `inref` parameters directly on the Program Hypergraph
without copying. Candidate construction shall not introduce an implicit
writable reference, an unsupported attribute or a runtime subtype conversion.

If no syntactic argument is supplied, _Method Application Resolution_ resolves the use of the
member as a first-class function value, such as in the following example:

```clef
Array.map String.length [ "hello"; "world" ]
```

_Method Application Resolution_ proceeds through the following steps:

1. Restrict the candidate method group `M` to those methods that are _accessible_ from the point of
    resolution.
2. If an argument `arg` is present, determine the sets of _unnamed_ and _named actual arguments_,
    `UnnamedActualArgs` and `NamedActualArgs`:

    - Decompose `arg` into a list of arguments:
        - If `arg` is a syntactic tuple `arg1, ..., argN`, use these arguments.
        - If `arg` is a syntactic unit value `()`, use a zero-length list of arguments.

    - For each argument:
        - If `arg` is a binary expression of the form `name=expr`, it is a named actual argument.
        - Otherwise, `arg` is an unnamed actual argument.

    If there are no named arguments and the sole candidate has one
    required argument, `arg` itself is the single unnamed argument.

    All named arguments shall follow all unnamed arguments.

    Examples:
    - `x.M(1, 2)` has two unnamed actual arguments.
    - `x.M(1, y = 2)` has one unnamed actual argument and one named actual argument.
    - `x.M(1, (y = 2))` has two unnamed actual arguments.
    - `x.M( printfn "hello"; ())` has one unnamed actual argument.
    - `x.M((a, b))` has one unnamed actual argument.
    - `x.M(())` has one unnamed actual argument.

3. Determine the named and unnamed _prospective actual argument types_, called `ActualArgTypes`.
    - If an argument `arg` is present, the prospective actual argument types are fresh type
       inference variables for each unnamed and named actual argument.
       - If the argument has the syntactic form of an address-of expression `&expr` after ignoring
          parentheses around the argument, equate this type with a type `byref<ty>` for a fresh
          type `ty`.
       - If the argument has the syntactic form of a function expression `fun pat1 ... patn -> expr`
          after ignoring parentheses around the argument, equate this type with a
          type `ty1 -> ... tyn -> rty` for fresh types `ty1 ... tyn`.
    - If no argument `arg` is present:

        - If the method group contains a single method, the prospective unnamed argument
        types are one fresh type inference variable for each required, non-“out” parameter that
        the method accepts.
        - If the method group contains more than one method, the expected overall type of the
        expression is asserted to be a function type `dty -> rty`.
            - If `dty` is a tuple type `(dty1 * ... * dtyN)`, the prospective argument types are `(dty1,
            ..., dtyN)`.

            - If `dty` is `unit`, then the prospective argument types are an empty list.

            - If `dty` is any other type, the prospective argument types are `dty` alone.

        - Subsequently:
            - The method application is considered to have one unnamed actual argument for
            each prospective unnamed actual argument type.

            - The method application is considered to have no named actual arguments.

4. For each candidate method in `M`, attempt to produce zero, one, or two _prospective method calls_
    `M~possible` as follows:

    - If the candidate method is generic and has been generalized, generate fresh type inference
    variables for its generic parameters. This results in the `FormalTypeArgs` for `M~possible`.
    - Determine the named and unnamed formal parameters, called `NamedFormalArgs` and
    `UnnamedFormalArgs` respectively, by splitting the formal parameters for `M` into parameters
    that have a matching argument in `NamedActualArgs` and parameters that do not.
    - If the number of `UnnamedFormalArgs` exceeds the number of `UnnamedActualArgs`, then modify
    `UnnamedFormalArgs` as follows:

        - Determine the suffix of `UnnamedFormalArgs` beyond the number of `UnnamedActualArgs`.
        - If all formal parameters in the suffix are `out` arguments with `byref` type, remove the
            suffix from `UnnamedFormalArgs` and call it `ImplicitlyReturnedFormalArgs`.
        - If all formal parameters in the suffix are optional arguments, remove the suffix from
            `UnnamedFormalArgs` and call it `ImplicitlySuppliedFormalArgs`.

    - If the last element of `UnnamedFormalArgs` has the `ParamArray` attribute and type `pty[]` for
    some `pty`, then modify `UnnamedActualArgs` as follows:

        - If the number of `UnnamedActualArgs` exceeds the number of `UnnamedFormalArgs - 1`,
            produce a prospective method call named `ParamArrayActualArgs` that has the excess of
            `UnnamedActualArgs` removed.
        - If the number of `UnnamedActualArgs` equals the number of `UnnamedFormalArgs - 1`, produce
            two prospective method calls:

            - One has an empty `ParamArrayActualArgs`.
            - One has no `ParamArrayActualArgs`.

        - If `ParamArrayActualArgs` has been produced, then `M~possible` is said to use _ParamArray conversion_ with type `pty`.

    - Associate each `name = arg` in `NamedActualArgs` with a target. A target is a _named formal
      parameter_, a _settable return property_, or a _settable return field_ as follows:

        - If one of the arguments in `NamedFormalArgs` has name `name`, that argument is the target.
        - If the return type of `M`, before the application of any type arguments `ActualTypeArgs`,
            contains a settable property `name`, then `name` is the target. The available properties
            include any property extension members of type, found by consulting the
            _ExtensionsInScope_ table.
        - If the return type of `M`, before the application of any type arguments `ActualTypeArgs`,
            contains a settable field `name`, then `name` is the target.

    - No prospective method call is generated if any of the following are true:

        - A named argument cannot be associated with a target.
        - After the preceding adjustments in step 4, there are fewer `UnnamedActualArgs` than `UnnamedFormalArgs`.
        - The number of `ActualTypeArgs`, if any actual type arguments are present, does not
            precisely equal the number of `FormalTypeArgs` for `M`.
        - The candidate method is static and the optional syntactic argument `obj` is present, or
            the candidate method is an instance method and `obj` is not present.

5. Attempt to apply initial types before argument checking. If only one prospective method call
`M~possible` exists, _assert_ `M~possible` by performing the following steps:

    - Verify that each `ActualTypeArgi` is equal to its corresponding `FormalTypeArgi`.
    - Verify that the receiver type matches the instantiated containing type of `M`.
    - For each `UnnamedActualArgi` and `UnnamedFormalArgi`, verify that the corresponding
    `ActualArgType` coerces to the type of the corresponding argument of `M`.
    - If `M~possible` uses ParamArray conversion with type `pty`, then for each `ParamArrayActualArgi`,
    verify that the corresponding `ActualArgType` coerces to `pty`.
    - For each `NamedActualArgi` that has an associated formal parameter target, verify that the
    corresponding `ActualArgType` coerces to the type of the corresponding argument of `M`.
    - For each `NamedActualArgi` that has an associated property or field setter target, verify that
    the corresponding `ActualArgType` coerces to the type of the property or field.
    - Verify that the prospective formal return type coerces to the expected actual return type. If
    the method `M` has return type `rty`, the formal return type is defined as follows:

        - If the prospective method call contains `ImplicitlyReturnedFormalArgs` with type `ty1, ..., tyN`,
          the formal return type is `rty * ty1 * ... * tyN`. If `rty` is `unit` then the formal
            return type is `ty1 * ... * tyN`.
        - Otherwise the formal return type is `rty`.

6. Check and elaborate argument expressions. If `arg` is present:
    - Check and elaborate each unnamed actual argument expression `argi`. Use the
    corresponding type in `ActualArgTypes` as the initial type.
    - Check and elaborate each named actual argument expression `argi`. Use the corresponding
    type in `ActualArgTypes` as the initial type.
7. Choose a unique `M~possible` according to the following rules:
    - For each `M~possible`, determine whether the method is _applicable_ by attempting to assert
    `M~possible` as described in step 5. If the checks in step 5 detect an inconsistent constraint set
    ([§](inference-constraint-solving.md#constraint-solving)), the method is not applicable. Regardless, the overall constraint set is left unchanged
    as a result of determining the applicability of each `M~possible`.
    - If a unique applicable `M~possible` exists, choose that method. Otherwise, choose the unique _best_
    `M~possible` by applying the following criteria, in order:
        1) Prefer candidates whose use does not constrain the use of a user-introduced generic
        type annotation to be equal to another type.
        2) Prefer candidates that do not use ParamArray conversion. If two candidates both use
        ParamArray conversion with types `pty1` and `pty2`, and `pty1` feasibly subsumes `pty2`, prefer
        the second; that is, use the candidate that has the more precise type.
        3) Prefer candidates that do not have `ImplicitlyReturnedFormalArgs`.
        4) Prefer candidates that do not have `ImplicitlySuppliedFormalArgs`.
        5) If two candidates have unnamed actual argument types `ty11 ... ty1n` and `ty21 ... ty2n`, and
           each `ty1i` feasibly subsumes `ty2i`, then prefer the second candidate. That is, prefer any
           candidate that has the more specific actual argument types.
        6) Prefer candidates that are not extension members over candidates that are.
        7) To choose between two extension members, prefer the one that results from the most
        recent use of open.
        8) Prefer non-generic candidates, for which `FormalTypeArgs` is empty.

    Report an error if steps 1) through 8) do not result in the selection of a unique better method.

8. Once a unique best `M~possible` is chosen, commit that method.
9. Apply attribute checks.
10. Build the resulting elaborated expression by following these steps:
    - If the type of `obj` is a variable type or a value type, take the address of `obj` by using the
    _AddressOf_`(obj , PossiblyMutates)` operation ([§](expressions.md#taking-the-address-of-an-elaborated-expression)).
    - Build the argument list by:
        - Passing each argument corresponding to an entry in `UnnamedFormalArgs` where the argument is an
            optional argument as a `Some` value.
        - Passing a `None` value for each argument that corresponds to an `ImplicitlySuppliedFormalArgs`.
        - Applying coercion to arguments.

    - Bind `ImplicitlyReturnedFormalArgs` arguments by introducing mutable temporaries for each
    argument, passing them as `byref` parameters, and building a tuple from these mutable
    temporaries and any method return value as the overall result.
    - For each `NamedActualArgs` whose target is a settable property or field, assign the value into
    the property.
    - If `arg` is not present, return a function expression that represents a first class function value.

A member call shall not convert a delegate, implicitly form a writable
`byref<ty>` or `outref<ty>`, or implicitly convert `ref<ty>` to `byref<ty>`. Each member on a type has
a distinct name. [Optional parameters](type-definitions.md#optional-arguments-to-method-members)
may be supplied explicitly or omitted.

### Conditional Compilation of Member Calls

The implementation shall reject `[<Conditional("symbol")>]`, including
on methods returning `unit`, with [`CLEF6003`](special-attributes-and-types.md#pruned-vestigial-attributes).
This attribute does not remove a static or instance call or suppress
evaluation of its arguments. [Conditional compilation](lexical-analysis.md#conditional-compilation)
uses `#if`, `#else` and `#endif`.
