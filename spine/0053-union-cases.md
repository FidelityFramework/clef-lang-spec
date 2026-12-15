---
key: spine-0053
title: Spine 53: unions: cases, making a value of one, and matching one
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** where two union definitions in scope each have a case of one name, the name means the case of the inner or later definition, as any name does (set 46). The alternative considered was to refuse it as ambiguous, as set 51 refuses a record expression that fits two definitions. The rest of the set was not asked about and is treated as accepted.

**Asked 2026-12-13, and answered "later":** whether how a union is held in memory should be discussed now. Nothing in this set depends on it. It belongs to a representation layer, with tuples and records, after three things the spine does not have yet: what a representation of a number holds (set 47 left it open), where a value is held (stack, arena, static storage), and the platform description. The one thing a layout would otherwise settle by accident, the order of the cases, is a language question and is in set 54.

The twenty-fifth set of the expression layer. Set 28 entered the union definition and said its values "are each one of a listed set of cases". This set enters the case, the expression that makes a value of one, and the pattern that matches one.

```
union definition              type Shape = Circle of radius: float | Point      (set 28)
└─ case                       Circle of radius: float       a name and zero or more fields

expression
└─ union case expression      Circle 2.0     Point          makes a value of that case

pattern
└─ union case pattern         Circle r       Point          matches a value of that case
```

Where each entry comes from: `type-definitions.md`, "Union Type Definitions"; `patterns.md`, "Named Patterns" and "Union Case Patterns"; `expressions.md`, "Evaluating Union Cases"; `inference-name-resolution.md` lines 86 to 95; `native-type-universe.md` §3.3; `discriminated-union-representation.md` §4 and §5.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is a case? | A name with zero or more fields. A value of the union type is of exactly one case | `term.type.definition.union.case` |
| Can two cases of one definition have one name? | No | `rule.union.case-names-differ` |
| How does a case name begin? | With an uppercase letter | `rule.union.case-name-uppercase` |
| Where can a case name be used? | Wherever its union definition is in scope, as an expression and as a pattern | `rule.union.case-scope` |
| What type has `Circle 2.0`? | The union type made of the definition `Circle` is written in | `rule.union-case-expression.type` |
| How many arguments, or patterns, does a case take? | One for each field | `rule.union-case.argument-count` |
| What type must each argument have? | The type of its field | `rule.union-case-expression.argument-type` |
| Is a name in a pattern a case or a variable? | A case, where it begins with an uppercase letter and a case of that name is in scope. Otherwise a variable | `rule.pattern.name-is-case` |
| What matches `Circle r`? | A value of the case `Circle` whose elements match the patterns, taken in order | `rule.pattern.union-case.matches` |
| What may a case pattern be matched against? | Something of the union type of that case | `rule.pattern.union-case.type` |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `Circle (f x)` does not evaluate `f x` | set 45: an expression is not evaluated for being made an element |
| `match s with \| Point -> a \| Circle r -> b` evaluates `s` as far as its case, and not the radius | `rule.pattern.union-case.matches`, and set 42: a variable pattern needs no value |
| In `b` it is recorded that `s` matches `Circle r` | set 33 |
| Where two union definitions in scope each have a case `Red`, `Red` is the case of the inner or later one | set 46: `rule.scope.innermost`. This is the question |
| `\| red -> a` matches everything, whatever cases are in scope | `rule.pattern.name-is-case`: a name that does not begin with an uppercase letter is a variable |
| `\| Rde -> a`, with no case `Rde` in scope, matches everything too | the same rule |
| `C of int * int` has two fields, and `C of (int * int)` has one, which is a tuple | a field is a static type, and `(int * int)` is one |

**Seven calls I made.**

1. **A case name is a name like any other, so a later definition shadows an earlier one.** This is the question of the set. A record expression that fits two definitions is refused (set 51). The chapters treat the two differently.
2. **"Field" is the word for what a case carries,** as for a record. The representation chapter says "payload". A field of a case can be written with no name.
3. **A case begins with an uppercase letter, and a lower-case name in a pattern is always a variable.** The chapter says both. Together they let a reader tell `| red ->` from `| Red ->` without knowing what is in scope.
4. **An uppercase name in a pattern that is no case is a variable.** The chapter says so, and lets an implementation warn. I did not make it an error: the `.clef` files in the workspace define hundreds of names that begin with an uppercase letter.
5. **The count of arguments and the count of patterns are one rule.**
6. **No code for three refusals.** A case named twice, a case not beginning with an uppercase letter, and a wrong count have names and no codes.
7. **Which case a value is of can be known without its fields.** The pattern rule says so in its own words, as set 29 does for `eager`.

**Left to later sets.**

- A case pattern that names fields: `Rectangle (width = w; height = h)`.
- A case with fields used with no argument, as a function.
- A case written with its type before it, `Shape.Circle`, and the `requireQualifiedAccess` trait.
- Enumerations, and the patterns `Empty` and `h :: t`.
- A union definition that names itself in a field.
- Equality and ordering of two values of a union type.
- Members of a union, and how a union is laid out.
- An optional warning for an uppercase variable pattern.

**Found in the chapters, not resolved.**

- **A typing mistake in a case name is accepted.** `| Rde -> a` is a variable pattern that matches everything, and the arms after it are never selected. The one requirement keyword in `patterns.md` is a "MAY" for a warning here.
- **`type OneChoice = A` means two things.** It "defines a type abbreviation if the named type `A` exists in the name resolution environment. Otherwise it defines a union type". So adding a type named `A` elsewhere changes what this line defines.
- "Union Type Definitions" has no requirement keyword. "Union case names must begin with an uppercase letter" is written with a lower-case "must".
- `patterns.md` line 147 speaks of a pattern input that is "an object that has the corresponding union case label".
- The catalogue has `CCS8008`, "The constructor is not defined", and `CCS8009`, "The value or constructor is not defined".

:::add{key=sec.expressions.unions kind=section parent=ch.expressions after=sec.expressions.records}
# Unions
The cases of a union, and the expression and the pattern written with them.
:::

:::add{key=term.type.definition.union.case kind=term parent=term.type.definition.union forms="case,cases,union case,union cases"}
# case
A name with zero or more [fields][term.field], written in a [union definition][term.type.definition.union]: `Circle of radius: float`, `Point`. A field of a case can be written with no name, as in `Request of int * string`. Each [value][term.value] of the union type is of exactly one case, and has one element for each field of that case.
:::

:::add{key=term.expression.union-case kind=term parent=term.expression after=term.expression.anonymous-record forms="union case expression,union case expressions"}
# union case expression
An [expression][term.expression] that makes a [value][term.value] of one [case][term.type.definition.union.case]: the name alone, `Point`, for a case with no field, and `C (e1, …, en)` otherwise. Each `e` is the element of the value for the [field][term.field] in the same place.
:::

:::add{key=term.pattern.union-case kind=term parent=term.pattern after=term.pattern.record forms="union case pattern,union case patterns"}
# union case pattern
A [pattern][term.pattern] that names a [case][term.type.definition.union.case], with a pattern for each [field][term.field] of it: `Point`, `C (p1, …, pn)`.
:::

:::add{key=diag.union.case-twice kind=diagnostic parent=sec.expressions.unions code=CLEF4055}
# case named twice
Two cases of one union definition have the same name.
:::

:::add{key=diag.union.case-not-uppercase kind=diagnostic parent=sec.expressions.unions after=diag.union.case-twice code=CLEF4054}
# case name does not begin with an uppercase letter
The name of a case begins with a character that is not an uppercase letter.
:::

:::add{key=diag.union.case-count kind=diagnostic parent=sec.expressions.unions after=diag.union.case-not-uppercase code=CLEF4053}
# wrong number of arguments for a case
A case is written with a number of arguments, or of patterns, different from the number of its fields.
:::

:::add{key=rule.union.case-names-differ kind=rule parent=sec.types.definitions keyword="SHALL NOT" binds=term.party.program
       subject=term.type.definition.union.case raises=diag.union.case-twice}
A program SHALL NOT give two [cases][term.type.definition.union.case] of one [union definition][term.type.definition.union] the same name.
:::

:::add{key=rule.union.case-name-uppercase kind=rule parent=sec.types.definitions keyword="SHALL NOT" binds=term.party.program
       subject=term.type.definition.union.case raises=diag.union.case-not-uppercase}
A program SHALL NOT give a [case][term.type.definition.union.case] a name that begins with a character other than an uppercase letter.
:::

:::add{key=rule.union.case-scope kind=rule parent=sec.expressions.unions keyword=SHALL binds=term.party.implementation
       subject=term.type.definition.union.case outcome=term.scope}
The implementation SHALL give the name of each [case][term.type.definition.union.case] the [scope][term.scope] of the [union definition][term.type.definition.union] it is written in, for use as an [expression][term.expression] and as a [pattern][term.pattern].
:::

:::add{key=rule.union-case-expression.type kind=rule parent=sec.expressions.unions keyword=SHALL binds=term.party.implementation
       subject=term.expression.union-case outcome=term.type.definition.union}
The implementation SHALL give a [union case expression][term.expression.union-case] a [union type][term.type.definition.union] made of the [union definition][term.type.definition.union] in which its [case][term.type.definition.union.case] is written.
:::

:::add{key=rule.union-case.argument-count kind=rule parent=sec.expressions.unions keyword="SHALL NOT" binds=term.party.program
       subject=term.type.definition.union.case raises=diag.union.case-count}
A program SHALL NOT write a [union case expression][term.expression.union-case] with a number of arguments, or a [union case pattern][term.pattern.union-case] with a number of patterns, different from the number of [fields][term.field] of the [case][term.type.definition.union.case].
:::

:::add{key=rule.union-case-expression.argument-type kind=rule parent=sec.expressions.unions keyword="SHALL NOT" binds=term.party.program
       subject=term.expression.union-case raises=diag.CCS8003}
A program SHALL NOT give, as an argument of a [union case expression][term.expression.union-case], an expression whose [static type][term.type.static] is not the type that the [field][term.field] in the same place has in the union type.
:::

:::add{key=rule.pattern.name-is-case kind=rule parent=sec.expressions.unions keyword=SHALL binds=term.party.implementation
       subject=term.pattern.union-case}
The implementation SHALL read a name written as a [pattern][term.pattern] as a [union case pattern][term.pattern.union-case] where the name begins with an uppercase letter and is the name of a [case][term.type.definition.union.case] in [scope][term.scope], and as a [variable pattern][term.pattern.variable] otherwise.
:::

:::add{key=rule.pattern.union-case.matches kind=rule parent=sec.expressions.unions keyword=SHALL binds=term.party.implementation
       subject=term.pattern.union-case}
To match against the [union case pattern][term.pattern.union-case] `C` or `C (p1, …, pn)`, the implementation SHALL [demand][term.demand] which [case][term.type.definition.union.case] the [value][term.value] is of and no element of it, take the value not to match where its case is not `C`, and otherwise match each element against the pattern in the same place, in the order written, stop at the first that does not match, and take the value to match where every element does.
:::

:::add{key=rule.pattern.union-case.type kind=rule parent=sec.expressions.unions keyword="SHALL NOT" binds=term.party.program
       subject=term.pattern.union-case raises=diag.CCS8003}
A program SHALL NOT match a [union case pattern][term.pattern.union-case] against something whose [static type][term.type.static] is not a union type made of the [union definition][term.type.definition.union] in which the [case][term.type.definition.union.case] is written.
:::
