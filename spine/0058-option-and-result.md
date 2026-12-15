---
key: spine-0058
title: Spine 58: option and result
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** the option type has both names. The project owner's words: "Option is the type name. `option` is the alias. this allows `int option`. Result is not used in the same way because it has more than one typar". The set was drafted with the one name `option`. It now supplies the union as `Option`, and `option` as an abbreviation of it (`rule.option.alias-supplied`). `Result` has no alias. The rest of the set was not asked about and is treated as accepted.

**Not asked.** By set 26 a type followed by any name is read as that name with the type as its one argument, so `int Option` is accepted too. Nothing here changes that.

The thirtieth set of the expression layer. Two union definitions are in scope in every program without the program writing them. This set enters them as that and nothing more: with sets 53 and 54, a union definition says everything else.

```
union                                                        (set 28)
├─ a union a program defines   type Shape = Circle of float | Square of float
└─ a union supplied            type Option<'T> = None | Some of 'T
                               type Result<'T, 'E> = Ok of 'T | Error of 'E

abbreviation                                                 (set 28)
└─ an abbreviation supplied    type option<'T> = Option<'T>      so: int option
```

Where each entry comes from: `error-handling.md`, "The Result Type" and "The `option<'T>` Type"; `native-type-universe.md` §5.1 and §5.2; `native-type-mappings.md` line 240.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is `Option`? | The union definition `type Option<'T> = None \| Some of 'T`, in scope throughout every program | `rule.option.supplied` |
| What is `option`? | An abbreviation of it: `type option<'T> = Option<'T>` | `rule.option.alias-supplied` |
| What is `Result`? | The union definition `type Result<'T, 'E> = Ok of 'T \| Error of 'E`, in scope throughout every program | `rule.result.supplied` |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `Some 1` has the type `Option<int>`, and `Ok 1` a type `Result<int, 'E>` | set 53: a case expression has the type of its union |
| `Option<int>`, `option<int>` and `int option` are one type | set 28: an abbreviation is the type it abbreviates; set 26: a type written after its argument |
| `Result` is not written after its arguments | set 26: the form has one argument, and `Result` has two parameters |
| `Some x`, `None`, `Ok x` and `Error e` are patterns, and a match with an arm for each case of one of the two is exhaustive | sets 53 and 43 |
| A value of `option<'T>` is `None` or `Some` of one element, and nothing else | set 53. There is no third value that means "absent" |
| `Some None` and `None` are different values of `option<option<int>>` | set 54: equality of a union |
| `None < Some x` for every `x`, and `Some a < Some b` where `a < b` | set 54: the case written first is less |
| `Ok a < Error b` for every `a` and `b` | set 54 |
| The element of `Some e` is not evaluated for being an element | set 45 |
| A program that defines a case named `Some` gives that name its own meaning from there on | set 53: the later definition |

**Six calls I made.**

1. **The two are ordinary unions.** The chapters put them under "Parameterized Types" with their own layout tables. Nothing a program can see sets them apart from a union the program defines, so they get no rule beyond their definitions.
2. **`None` is written first.** Four chapters give `None` the tag 0 and `Some` the tag 1, and `native-type-mappings.md` writes the definition that way. `error-handling.md` writes `Some` first. With set 54 the order is a language question: it decides that `None < Some x`.
3. **`Ok` is written first,** as every chapter writes it.
4. **The option type has one name, `option`.** This was the question of the set, and the answer was both names: `Option` is the type and `option` its alias.
5. **`Result` is written with a capital.** No chapter writes `result<`.
6. **Not entered.** A second option type held another way: no chapter writes one. `null`: the language has no such value, so by invariant 8 it has no entry.

**Left to later sets.**

- The functions `Option.map`, `Option.bind`, `Result.map` and the rest. They are definitions in modules, and modules are a later layer. *`Result.*` operations settled 2026-12-14 by set 181; `Option.*` operations settled 2026-12-14 by set 187.*
- `result { … }` and `let!`, with computation expressions.
- How a value of either is held: "always stack-allocated", the tag, and absence at a foreign boundary. That is the representation layer.

**Found in the chapters, not resolved.**

- **The option type is written three ways.** `option<` 56 times in 10 chapters, `Option<` 114 times in 9 chapters, and after its argument, as in `int option`. That third form is not counted: a search for it also matches the word in prose. `Result<` is written 49 times in 11 chapters and `result<` never.
- `error-handling.md` writes `type option<'T> = | Some of 'T | None`, and in the next sentence gives `None` the tag 0.
- No chapter says whether `Option` and `option` are one definition, an abbreviation of one for the other, or a type and a module.

:::add{key=sec.expressions.option-and-result kind=section parent=ch.expressions after=sec.expressions.enumerations}
# Option and result
The two union definitions that are in scope in every program.
:::

:::add{key=rule.option.supplied kind=rule parent=sec.expressions.option-and-result keyword=SHALL binds=term.party.implementation
       subject=term.type.definition.union outcome=term.scope}
The implementation SHALL supply, in [scope][term.scope] throughout every program, the [union][term.type.definition.union] `type Option<'T> = None | Some of 'T`, with its [cases][term.type.definition.union.case] in that order.
:::

:::add{key=rule.option.alias-supplied kind=rule parent=sec.expressions.option-and-result keyword=SHALL binds=term.party.implementation
       subject=term.type.definition.abbreviation outcome=term.scope}
The implementation SHALL supply, in [scope][term.scope] throughout every program, the [abbreviation][term.type.definition.abbreviation] `type option<'T> = Option<'T>`.
:::

:::add{key=rule.result.supplied kind=rule parent=sec.expressions.option-and-result keyword=SHALL binds=term.party.implementation
       subject=term.type.definition.union outcome=term.scope}
The implementation SHALL supply, in [scope][term.scope] throughout every program, the [union][term.type.definition.union] `type Result<'T, 'E> = Ok of 'T | Error of 'E`, with its [cases][term.type.definition.union.case] in that order.
:::
