---
key: spine-0070
title: Spine 70: a union case used as a function
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** a case with fields, written with no argument, is a function. Asked whether it is a function or not in the language, the project owner said "Yes, a function". That is the set as drafted. The rest of the set was not asked about and is treated as accepted.

The forty-second set of the expression layer. Set 53 entered the union case expression `C (e1, …, en)` and left "a case with fields used with no argument, as a function". This set enters it.

```
the name of a case, in an expression:
├─ a case with no field      Point                 a value of the union                      (set 53)
├─ a case with fields,
│  followed by its arguments Circle 2.0            a union case expression                   (set 53)
└─ a case with fields,
   with no argument          Circle                a function from the fields to the union   (this set)
                             Rectangle             of one argument, a tuple of the fields
```

Where each entry comes from: sets 36 and 53; `basic-grammar-elements.md`, "Operator Names", for the one line the chapters have.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is the name of a case with fields, written with no argument? | The function `fun (x1, …, xn) -> C (x1, …, xn)`, where `n` is the number of fields | `rule.union-case.alone-is-function` |

**In a program.** With `type Shape = Circle of float | Rectangle of width: float * height: float | Point`:

| Written | Gives |
|---|---|
| `let f = Circle` | a function of type `float -> Shape` |
| `f 2.0` | `Circle 2.0` |
| `let g = Rectangle` | a function of type `float * float -> Shape` |
| `g (1.0, 2.0)` | `Rectangle (1.0, 2.0)` |
| `apply Circle 2.0`, with `let apply h x = h x` | `Circle 2.0` |
| `let p = Point` | the value `Point`, and not a function |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| The type of the function is the types of the fields, as a tuple, to the union type | set 36: the type of a function expression |
| The names of the fields are not part of the type. `Rectangle` is `float * float -> Shape` | a tuple type has no names |
| A case with several fields takes one tuple, and not its fields one after another. `Rectangle 1.0 2.0` is refused | the parameter is a tuple pattern |
| `Circle = Circle` is refused, and `Point = Point` is `true` | set 48: a function is not compared |
| In a pattern, `Circle` alone is still refused | set 53: a case pattern has one pattern for each field |
| `[ for r in rs -> Circle r ]` needs none of this | it is a union case expression |

**Three calls I made.**

1. **A case with fields is a function where it has no argument.** This is the question of the set.
2. **The function takes a tuple.** The one line in the chapters says a case takes its arguments "in tupled form".
3. **`Rectangle t`, where `t` names a tuple, stays refused.** A case followed by an argument is a union case expression, and it has one argument where the case has two fields.

**Left to later sets.**

- The type of `Some` alone, `'T -> Option<'T>`, which needs generalization.
- `(::)` as a function.
- A case pattern that names fields, and a case written with its type before it.

**Found in the chapters, not resolved.**

- **No chapter uses a case as a function.** I searched every chapter for a case name given as the argument of `map`, `bind`, `iter`, `filter`, `fold`, `choose`, `collect` or `apply`, and for prose that calls a case a function or a "constructor function". Neither search found anything.
- The one line is in an inherited section, on `::`: "It always accepts arguments in tupled form, as do all union cases, rather than in curried form."

:::add{key=rule.union-case.alone-is-function kind=rule parent=sec.expressions.unions keyword=SHALL binds=term.party.implementation
       subject=term.type.definition.union.case outcome=term.expression.function}
Where the name of a [case][term.type.definition.union.case] that has `n` [fields][term.field], with `n` greater than 0, is written in an [expression][term.expression] with no argument, the implementation SHALL treat it as the [function expression][term.expression.function] `fun (x1, …, xn) -> C (x1, …, xn)`, where `C` is the case and each `x` is a name the program cannot write.
:::

:::relate{from=rule.union-case.alone-is-function kind=exception_to to=rule.union-case.argument-count}
:::
