---
key: spine-0100
title: Spine 100: operators that a program defines
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** a program does not define an operator that the language has; such a definition is refused. The project owner's words: "No, refused". The other calls in this set are proposals in their wording.

**Changed 2026-12-13 with set 101, following its decision:** the example that defined `|>` now defines `>>`, because the pipe operators are the language's.

**Changed 2026-12-13 with set 109, following its decision:** the example that defined `>>` now defines `>=>`, because the composition operators are the language's.

**Decided 2026-12-13 (recorded in set 99):** Clef has operators that a program defines. The project owner's words: "We want custom operators". How one is defined is proposed here.

The seventy-first set of the expression layer. Set 44 said `a op b` is the application `(op) a b`, and left "an operator the program defines". Set 99 gave every such operator a precedence. This set says how one is defined, and which.

```
an operator in a program
├─ one the language has           + - * / % **   = <> < > <= >=   &&& ||| ^^^ ~~~ <<< >>>   && ||   ::
│  └─ may a program define it?    no                                                          (decided)
└─ one a program defines          let (+++) a b = …
   ├─ its first character         one of  * / % + - ^ = < > | &     so that it has a place (set 99)
   ├─ written between operands    a +++ b   is   (+++) a b          (set 44)
   └─ written as a name           (+++)
```

Where each entry comes from: `basic-grammar-elements.md`, "Operator Names" and "Categorization of Symbolic Operators", both inherited; sets 20, 37, 44, 46 and 99.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| How is an operator named? | In parentheses: `(+++)`. That is a name, in a definition and in an expression | `rule.operator.name-in-parentheses` |
| How is one defined? | By a definition of that name: `let (+++) a b = e` | `term.operator-definition`; the rules for a definition (sets 35 and 37) |
| Which operators may a program define? | One that begins with `*`, `/`, `%`, `+`, `-`, `^`, `=`, `<`, `>`, `\|` or `&` | `rule.operator-definition.first-character` |
| May it define one the language has? | No | `rule.operator-definition.not-language-operator` (decided) |
| What is `a +++ b` then? | The application `(+++) a b` | `rule.operator.is-application` (set 44) |

**In a program.**

| Written | Gives |
|---|---|
| `let (+++) a b = (a, b)` | defines `+++` |
| `1 +++ 2` | `(1, 2)` |
| `(+++) 1 2` | `(1, 2)` |
| `let (>=>) f g = fun x -> match f x with \| Some y -> g y \| None -> None`, then `(parse >=> check) text` | `check` applied to what `parse text` holds, or `None` |
| `let (<+>) a b = { X = a.X + b.X; Y = a.Y + b.Y }`, then `p <+> q` | a record: the sum of two points |
| `let (+) a b = (a + b) % 7` | refused: `+` is an operator of the language |
| `let (!!) a = a` | refused: `!` is not one of the eleven first characters |
| `let ( *+* ) a b = a * b + b` | defines `*+*`. The spaces are needed: `(*` begins a block comment (set 18) |
| `let (+++) a b = (a, b) in 1 +++ 2` | `(1, 2)`: the scope is that of any definition |
| `let rec (^^) a n = if n = 0 then 1 else a * (a ^^ (n - 1))` | a recursive operator, written as any recursive function is |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| An operator a program defines may take operands of any types, and give any type | it is a function |
| Its operands are evaluated as the arguments of a function are, and not "left, then right" as for arithmetic | `rule.operator.is-application`; set 29 |
| It has a scope, and an inner definition shadows an outer one | set 46 |
| It may be partial and carry a contract, where functions may | it is a function |
| `&&`, `\|\|` and `::` could not be functions in any case: the first two do not evaluate both operands, and the third is a union case | sets 30 and 59 |
| Every rule about `+` on numbers holds wherever `+` is written | `rule.operator-definition.not-language-operator` |

**Six calls I made.**

1. **A program does not define an operator the language has.** This was the question of the set, and the answer was that it is refused.
2. **Only the eleven first characters that set 99 places.** An operator with no precedence could not be read. `!`, `~`, `?`, `@`, `.`, `:` and `$` may begin an operator token (set 20) and are not definable for now.
3. **No prefix operator of a program's own.** The chapter has `!OP` and repetitions of `~` in prefix position, and renames `-x` to `~-`. None of it is used outside inherited sections.
4. **No new form of definition.** `(+++)` is a name, and the definition is the one of sets 35 and 37. So `rec`, `and` and a local `let … in` apply as they stand.
5. **"Operator definition" is the one term.** "Custom operator" is the common phrase; the spine says "an operator that a program defines".
6. **An operator as the name of a parameter, `fun (+++) -> …`, is not entered.**

**Left to later sets.**

- `+` and the other operators of the language on a type that a program defines, such as a vector. The chapters do this with members, `static member (+)`, which the spine has not entered. *Settled 2026-12-14 by set 151.*
- Whether the implementation supplies `|>`, `>>` and `<<`. With this set a library can define them. *Settled 2026-12-13 by set 101 for the pipes: the four pipe operators are the language's, and a program cannot define them. Settled the same day by set 109 for `>>` and `<<`, in the same way.*
- A prefix operator that a program defines. *Settled 2026-12-14 by set 158 (`!OP` except `!=`, and `~` repetitions other than `~` and `~~~`).*
- A leading `.`, which the chapter ignores when it places an operator.

**Found in the chapters, not resolved.**

- **`|>` is written 55 times in 16 chapters and defined in none.** I searched every chapter for `let (|>)`, `let (>>)` and `let (<<)`.
- **The chapter lets a program redefine `+`.** `basic-grammar-elements.md` line 266: `let (+) a b = (a + b) % 7`, "to completely redefine the infix + operator". An inherited section.
- **`inference-constraint-solving.md`, lines 101 to 107, is Clef's own text and lists the "intrinsic static operations" of each kind** by their operator names: `op_Addition`, `op_BitwiseAnd` and so on, with `Sign`, `Abs`, `Pow`, `Sin`, `Cos`, `Exp` and `Log`. No set of the spine had cited this table. Sets 83, 89 and 98 said that no chapter applies `sign`, `exp`, `log`, `sin` or `**`; that is still what I found, but the table names them. `Sign` is there, and set 89 decided Clef has no `sign`.
- **`types-and-type-constraints.md` line 337 gives `+` a member constraint,** `static member (+)`, introduced as what "the F# library defines".

:::add{key=term.operator-definition kind=term parent=sec.expressions.operators after=term.associativity forms="operator definition,operator definitions"}
# operator definition
A definition whose name is an [operator][term.lexical-element.token.operator] in parentheses: `let (+++) a b = e`. It defines the function that the operator names.
:::

:::add{key=diag.operator-definition.first-character kind=diagnostic parent=sec.expressions.operators code=CLEF4033}
# operator that a program cannot define
An operator definition names an operator that does not begin with `*`, `/`, `%`, `+`, `-`, `^`, `=`, `<`, `>`, `|` or `&`.
:::

:::add{key=diag.operator-definition.language-operator kind=diagnostic parent=sec.expressions.operators code=CLEF4034}
# definition of an operator of the language
An operator definition names an operator that the language defines.
:::

:::add{key=rule.operator.name-in-parentheses kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.lexical-element.token.operator}
The implementation SHALL treat an [operator][term.lexical-element.token.operator] written in parentheses, `(op)`, as a name, both where a `let` definition gives a name and in an [expression][term.expression]: the name of the function that `a op b` applies.
:::

:::add{key=rule.operator-definition.first-character kind=rule parent=sec.expressions.operators keyword="SHALL NOT" binds=term.party.program
       subject=term.operator-definition raises=diag.operator-definition.first-character}
A program SHALL NOT write an [operator definition][term.operator-definition] of an operator whose first character is not one of `*`, `/`, `%`, `+`, `-`, `^`, `=`, `<`, `>`, `|` and `&`.
:::

:::add{key=rule.operator-definition.not-language-operator kind=rule parent=sec.expressions.operators keyword="SHALL NOT" binds=term.party.program
       subject=term.operator-definition raises=diag.operator-definition.language-operator}
A program SHALL NOT write an [operator definition][term.operator-definition] of `+`, `-`, `*`, `/`, `%`, `**`, `=`, `<>`, `<`, `>`, `<=`, `>=`, `&&&`, `|||`, `^^^`, `<<<`, `>>>`, `&&` or `||`.
:::
