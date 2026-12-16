---
key: spine-0026
title: Spine 26: the forms of a type, and what is written in angle brackets
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Changed 2026-12-16 with set 238, by decision:** `gram.function-type` adds optional leading `'inline'?` (`'inline'? product-type '->' type`) for parameter-only `inline` callback types (sets 211 and 238).

**Changed 2026-12-14 with set 153, by decision:** `| '^' ident` is removed from `gram.typar`. Clef has no separate `^a` sigil because every generic parameter `'a` is resolved at compile time.

**Changed 2026-12-13 with set 125, by decision:** the exponent of a measure may be a fraction. `gram.exponent` is added, and `gram.measure-power` uses it where it used `integer-exponent`. The project owner's words, on whether an exponent is a whole number only: "No, fractions too".

**Decided 2026-12-12:** the two sorts, and that the sort of the parameter decides whether an argument is read as a type or as a measure. The four forms, the layered grammars, tokens as terminals, and leaving arrays and struct tuples for later were presented twice and drew no other objection; they are treated as accepted. The rules are still proposals.

The fourth set of the type layer. It enters the types that are built from other types, how each is written, and when two of them are the same type. It also says what may be written in angle brackets: a type or a measure.

```
static type
├─ numeric, Boolean, character, string, unit   (decided in sets 24 and 25)
├─ function type     A -> B        a domain and a range
├─ tuple type        A * B         two or more elements, in order
├─ named type        option<int>   a type definition and one argument for each of its parameters
└─ type variable     'a            a type not yet fixed

sort                               what a parameter stands for
├─ type sort         the int in option<int>
└─ measure sort      the m in float<m>
```

Where each entry comes from: `types-and-type-constraints.md`, the grammar at the top, and the sections "Named Types", "Variable Types", "Tuple Types" and "Type Equivalence"; `units-of-measure.md`, the grammar at the top, "Measures" and "Three-Sort Discipline"; `basic-grammar-elements.md` for `long-ident`; `error-handling.md` for the codes.

**Revised 2026-12-12: a type and a measure were not told apart.** The first draft of this set had `type-arg := type`, and left a measure as an argument to the measures set. That made the set wrong on its own: in `float<m>` the `m` was read as a type, and the rule that a type name must have a type definition then refused it. The fix is the chapter's own device, the sort:

- A parameter has a sort. It stands for a type or for a measure.
- An argument is a type or a measure, and its sort must be the sort of the parameter it fills (`CCS8045`).
- `int` and `float` are type definitions with one parameter, of the measure sort. So a numeric type is written in the same form as a named type, and its one argument is a measure. The numeric kind is which of the two definitions it is.
- The rule about type names now applies only where a type is required.

**The grammar alone cannot tell the two apart.** Tried on examples, with hand-made patterns that leave out parentheses and nested angle brackets:

| Argument | Reads as a measure | Reads as a type |
|---|---|---|
| `m`, `SI.kg`, `int`, `'u`, `_` | yes | yes |
| `m * s`, `'U * 'V`, `int * string` | yes, a product | yes, a tuple |
| `int list` | yes, two measures side by side | yes, `list<int>` |
| `m/s`, `m s^-2`, `m^3`, `/s`, `1`, `1/s` | yes | no |
| `'a -> 'b` | no | yes |
| `m/`, `^2`, `m^`, `1 m`, `m^x` | no | no |

So the overlap is wider than a name alone, and something outside the grammar has to decide. Here the parameter decides: an argument is read as a measure where its parameter has the measure sort, and as a type where it has the type sort. What is written must then be of that sort, or it is `CCS8045`. This agrees with the chapter's two examples: `float<int>` is "a Type used as a Measure" and `seq<m/s>` is "a Measure used as a Type".

**Seven calls I made.**

0. **The parameter decides how an argument is read.** The chapter says only that an argument "SHALL have the sort its parameter declares". It does not say how `m * s` is read. `rule.argument.read-by-parameter` is mine.

1. **The grammar of types is layered, and the layers are mine.** The chapter gives one flat production, `type := type -> type | type * ... * type | type long-ident | ...`, and nowhere says which part binds tighter. The productions below say it: a name written after a type binds tightest, then `*`, then `->`, and `->` groups to the right. So `int * string -> int list` is a function from a tuple to a list. This is the usual order in languages of this family; the chapter does not state it.
2. **The grammar of measures is layered from the chapter's own words.** It says `^` binds tighter than writing two measures side by side, which binds tighter than `*` and `/`, and that those two group to the left. It does not say how far a leading `/` reaches. Here it reaches the first group only: `/s * m` is `(1/s) * m`.
3. **Terminals are tokens from here up.** The lexical productions were about characters. In these, a quoted terminal is a token, and trivia may come between any two tokens. If accepted, the sentence goes into the structure draft beside the notation.
4. **Two sorts now, not five.** `units-of-measure.md` says there are "three disjoint parameter sorts": Type, Dimension and Measure. The grammar in `types-and-type-constraints.md` lists five: those and Basis and Frame. This set needs two. Each of the others comes with the set that needs it.
5. **No term for an array yet.** The other chapters write `array<A>`, which is a named type and needs nothing new. The grammar in this chapter also gives `A[]` and `A[,]`. Nothing says `A[]` and `array<A>` are the same type. Across the chapters `array<` is written 91 times in 18 chapters, and the `A[]` form 7 times in 4. The bracket forms are left out until the array set, which also brings the limit of four dimensions and the octet literals.
6. **`struct (A * B)` is left out.** The chapter says the word `struct` is "accepted for compatibility with managed F# code" and has no effect on representation. It does not say whether `struct (A * B)` and `A * B` are the same type.

**Left to later sets.**

- How a measure is declared, when two measures are the same, and what a dimension is: the measures set. This set enters only how a measure is written.
- Constraints, `#type`, `typar :> type` and the declaration of parameters: the constraints set.
- When two type variables are the same, and types that become the same through an abbreviation or through inference: the type definition and inference sets.
- What `^ident` means. Its form is entered here; its rule comes with inference. *Settled 2026-12-14 by set 153: Clef has no `^ident` sigil; removed from `gram.typar`.*

**Found in the chapters, not resolved.**

- A name where the wrong sort is required. `seq<m/s>` is `CCS8045` by the chapter's own example. For `seq<m>`, where `m` is a measure, both `CCS8045` (a measure where a type is required) and `CCS8706` (a type name with no type definition) fit, and nothing says which.
- `^ident` is a `typar`, and a `typar` is a measure. So in a measure `m ^u` can be read as `m` beside the variable `^u`, though `^` is also the sign for a power.
- The table of "Named Types" lists the function type `ty1 -> ty2` as one of the forms of a named type.
- `long-ident < >` is in the grammar with the comment "such as Option< >" and no other word about it.
- `static-parameter` is one kind of type argument in the grammar. It is used once in the whole specification and defined nowhere.
- Arity. The chapter says the number of type arguments "is used during the name resolution process to distinguish between similarly named types". The catalogue has `CCS8004`, "Type constructor arity mismatch". If two definitions may share a name and differ in the number of parameters, a wrong count could be either code. The rule below uses `CCS8004`.
- "the execution of F# programs", "Every expression in an F# program", "F# uses that mapping".

:::add{key=sec.types.forms kind=section parent=ch.types after=sec.types.bool-char-string-unit}
# The forms of a type
The types that are built from other types, how each is written, and when two are the same.
:::

:::add{key=sec.types.arguments kind=section parent=ch.types after=sec.types.forms}
# Arguments and sorts
What may be written in angle brackets, and how a measure is written.
:::

:::add{key=term.type.static.function kind=term parent=term.type.static after=term.type.static.unit forms="function type,function types"}
# function type
The [static type][term.type.static] of a function. It is made of two types: the domain, which the function takes, and the range, which it gives back. It is written `A -> B`.
:::

:::add{key=term.type.static.tuple kind=term parent=term.type.static after=term.type.static.function forms="tuple type,tuple types"}
# tuple type
A [static type][term.type.static] made of two or more types in order, its elements. It is written `A * B`.
:::

:::add{key=term.type.static.named kind=term parent=term.type.static after=term.type.static.tuple forms="named type,named types"}
# named type
A [static type][term.type.static] made of a [type definition][term.type.definition] and one argument for each parameter of that definition: `option<int>`. Where the definition has no parameter, it is the name alone.
:::

:::add{key=term.type.static.variable kind=term parent=term.type.static after=term.type.static.named forms="type variable,type variables,variable type"}
# type variable
A [static type][term.type.static] that stands for a type not yet fixed. It is written `'a`; `_` is one with no name.
:::

:::add{key=term.sort kind=term parent=sec.types.arguments forms="sort,sorts"}
# sort
What a parameter of a [type definition][term.type.definition] stands for. An argument has a sort too: a type has the type sort, a [measure][term.measure] has the measure sort, and a name alone has the sort of what it names.
:::

:::add{key=term.sort.type kind=term parent=term.sort forms="type sort"}
# type sort
The [sort][term.sort] of a parameter that stands for a type: the `int` in `option<int>`.
:::

:::add{key=term.sort.measure kind=term parent=term.sort after=term.sort.type forms="measure sort"}
# measure sort
The [sort][term.sort] of a parameter that stands for a [measure][term.measure]: the `m` in `float<m>`.
:::

:::add{key=gram.long-ident kind=grammar parent=sec.types.forms}
long-ident := ident ( '.' ident )*
:::

:::add{key=gram.typar kind=grammar parent=sec.types.forms subject=term.type.static.variable}
typar := '_' | "'" ident
:::

:::add{key=gram.named-type kind=grammar parent=sec.types.forms subject=term.type.static.named}
named-type := long-ident ( '<' type-args '>' )?
:::

:::add{key=gram.atomic-type kind=grammar parent=sec.types.forms}
atomic-type := typar | named-type | '(' type ')'
:::

:::add{key=gram.applied-type kind=grammar parent=sec.types.forms}
applied-type := atomic-type long-ident*
:::

:::add{key=gram.tuple-type kind=grammar parent=sec.types.forms subject=term.type.static.tuple}
tuple-type := applied-type ( '*' applied-type )+
:::

:::add{key=gram.product-type kind=grammar parent=sec.types.forms}
product-type := tuple-type | applied-type
:::

:::add{key=gram.function-type kind=grammar parent=sec.types.forms subject=term.type.static.function}
function-type := 'inline'? product-type '->' type
:::

:::add{key=gram.type kind=grammar parent=sec.types.forms subject=term.type.syntactic}
type := function-type | product-type
:::

:::add{key=gram.type-arg kind=grammar parent=sec.types.arguments}
type-arg := type | measure
:::

:::add{key=gram.type-args kind=grammar parent=sec.types.arguments}
type-args := type-arg ( ',' type-arg )*
:::

:::add{key=gram.integer-exponent kind=grammar parent=sec.types.arguments}
integer-exponent := '-'? int
:::

:::add{key=gram.exponent kind=grammar parent=sec.types.arguments}
exponent := integer-exponent | '(' integer-exponent '/' int ')'
:::

:::add{key=gram.measure-atom kind=grammar parent=sec.types.arguments}
measure-atom := typar | long-ident | '(' measure ')'
:::

:::add{key=gram.measure-power kind=grammar parent=sec.types.arguments}
measure-power := measure-atom ( '^' exponent )?
:::

:::add{key=gram.measure-seq kind=grammar parent=sec.types.arguments}
measure-seq := measure-power+
:::

:::add{key=gram.measure-term kind=grammar parent=sec.types.arguments}
measure-term := '1' | measure-seq
:::

:::add{key=gram.measure kind=grammar parent=sec.types.arguments subject=term.measure}
measure := '/'? measure-term ( ( '*' | '/' ) measure-term )*
:::

:::add{key=diag.CCS8706 kind=diagnostic parent=sec.types.forms code=CLEF3024}
# CCS8706
A name written where a type is required is the name of no type definition.
:::

:::add{key=diag.CCS8004 kind=diagnostic parent=sec.types.forms after=diag.CCS8706 code=CLEF3023}
# CCS8004
A named type has a number of arguments different from the number of parameters of its type definition.
:::

:::add{key=diag.CCS8045 kind=diagnostic parent=sec.types.arguments code=CLEF3001}
# CCS8045
An argument has a sort different from the sort of the parameter it fills.
:::

:::add{key=rule.type.function.same-type kind=rule parent=sec.types.forms keyword=SHALL binds=term.party.implementation
       subject=term.type.static.function}
The implementation SHALL treat two [function types][term.type.static.function] as the same type where, and only where, their domains are the same type and their ranges are the same type.
:::

:::add{key=rule.type.tuple.same-type kind=rule parent=sec.types.forms keyword=SHALL binds=term.party.implementation
       subject=term.type.static.tuple}
The implementation SHALL treat two [tuple types][term.type.static.tuple] as the same type where, and only where, they have the same number of elements and each element of one is the same type as the element in the same place in the other.
:::

:::add{key=rule.type.named.same-type kind=rule parent=sec.types.forms keyword=SHALL binds=term.party.implementation
       subject=term.type.static.named}
The implementation SHALL treat two [named types][term.type.static.named] as the same type where, and only where, they are made of the same [type definition][term.type.definition] and each argument of one is the same type, or the same [measure][term.measure], as the argument in the same place in the other.
:::

:::add{key=rule.type.named.definition-exists kind=rule parent=sec.types.forms keyword="SHALL NOT" binds=term.party.program
       subject=term.type.static.named raises=diag.CCS8706}
A program SHALL NOT write, where a type is required, a name that is the name of no [type definition][term.type.definition].
:::

:::add{key=rule.type.named.argument-count kind=rule parent=sec.types.forms keyword="SHALL NOT" binds=term.party.program
       subject=term.type.static.named raises=diag.CCS8004}
A program SHALL NOT write a [named type][term.type.static.named] with a number of arguments different from the number of parameters of its [type definition][term.type.definition].
:::

:::relate{from=rule.numeric.unwritten-measure-is-one kind=exception_to to=rule.type.named.argument-count}
:::

:::add{key=rule.type.named.postfix-is-argument kind=rule parent=sec.types.forms keyword=SHALL binds=term.party.implementation
       subject=term.type.static.named}
The implementation SHALL read a type followed by a name, as in `int list`, as the [named type][term.type.static.named] of that name with the type as its one argument.
:::

:::add{key=rule.type.named.arguments-adjacent kind=rule parent=sec.types.forms keyword=SHALL binds=term.party.implementation
       subject=term.type.static.named}
The implementation SHALL read a `<` as the start of arguments only where no [trivia][term.lexical-element.trivia] comes between it and the name before it.
:::

:::add{key=rule.argument.read-by-parameter kind=rule parent=sec.types.arguments keyword=SHALL binds=term.party.implementation
       subject=term.sort}
The implementation SHALL read an argument as a [measure][term.measure] where the parameter it fills has the [measure sort][term.sort.measure], and as a type where that parameter has the [type sort][term.sort.type].
:::

:::add{key=rule.argument.sort-matches kind=rule parent=sec.types.arguments keyword="SHALL NOT" binds=term.party.program
       subject=term.sort raises=diag.CCS8045}
A program SHALL NOT supply an argument whose [sort][term.sort] is different from the sort of the parameter it fills.
:::

:::add{key=rule.numeric.definitions-take-a-measure kind=rule parent=sec.types.arguments keyword=SHALL binds=term.party.implementation
       subject=term.type.static.numeric}
The implementation SHALL supply `int` and `float` each as a [type definition][term.type.definition] with exactly one parameter, of the [measure sort][term.sort.measure]; a [numeric type][term.type.static.numeric] is one of those two with its [measure][term.measure].
:::
