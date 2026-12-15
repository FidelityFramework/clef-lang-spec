---
key: spine-0077
title: Spine 77: the header function of an enumeration
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Changed 2026-12-13 with set 88, by decision:** a header function may also name literal definitions. `rule.enumeration.header.form` and its diagnostic say so.

**Decided 2026-12-13:** an enumeration may have a header function, which gives the integer of each constant from its position. This is the project owner's design, not something in the chapters: "I want to be able to define enums using a header function, which takes the index position of the enum, and returns a number. You then do not have to fill in any of the values. It stops whenever you do fill a value in. After that, you need to give a value for every case. It would be a header like `fun idx -> idx` (which would give Read = 0 | Write = 1 | Execute = 2. You could then do fun idx -> 1 <<< idx to make bit flags."

**Decided 2026-12-13:** three answers on it, in the project owner's words: "Index and operators. Later cases can reference earlier ones. And as you say. It has to be statically computable so that diagnostics/hover tooltips can provide the actual value." So the function is written with its index, literals and operators only; a written value may name the constants before it; and the implementation computes every integer when it reads the definition.

**Decided 2026-12-13:** two constants of one enumeration may have the same integer. The project owner's words: "Yes allowed."

**Decided 2026-12-13:** a constant expression may branch. The project owner's words: "Simple branch logic that is computable in real time is allowed too. This means some simple match and if else logic can be done. But it must be pure and computable safely (no div by 0)". The set was drafted with no comparison, no `if` and no match. The term is widened: comparisons, conditional expressions and match expressions are added. It stays pure and always ends, because it still has no application of a function and no name but those its place allows. "Computable safely" is the rule that was already there: a definition in which an integer has no value is refused.

The rest of the entries are proposals in their wording.

The forty-ninth set of the expression layer. Set 57 asks every constant of an enumeration to be given a literal. This set lets a function give the integers, and lets a written value be computed from the constants before it.

```
enumeration                                                                         (sets 28, 57)
├─ header function           fun i -> e          gives the integer of each constant written with no value,
│                                                from its position, counted from 0
└─ enumeration constant
   ├─ with no value          Read                its integer is the header function at its position
   └─ with a value           ReadWrite = Read ||| Write      a constant expression over the constants before it
                             after the first of these, every constant has a value

expression
└─ constant expression       integer literals, true and false, arithmetic and bitwise operations, comparisons,
                             if … then … else …, match … with …, parentheses, and the names its place allows.
                             Computed when the definition is read
```

Where each entry comes from: the decisions above; sets 44, 50, 57 and 76.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is a type definition that has a header function? | An enumeration whose constants are integers | `rule.enumeration.header.makes-enumeration` |
| What may the header function be? | `fun i -> e`, with one name and a constant expression that names nothing but it | `rule.enumeration.header.form` |
| What integer has a constant written with no value? | The value of `e` where `i` is its position, counted from 0 | `rule.enumeration.header.gives-integer` |
| Where may a constant be written with no value? | Where there is a header function and no constant before it has a value | `rule.enumeration.constant-without-value` |
| What may a written value be? | A constant expression that names only constants written before it | `rule.enumeration.constant-value`, changed in set 57 |
| What does the name of an earlier constant stand for there? | Its integer. It is written alone | `rule.enumeration.earlier-constant-is-integer` |
| When are the integers known? | When the definition is read, without running the program | `rule.enumeration.computed-when-read` |
| What if an integer cannot be computed? | The definition is refused | `rule.enumeration.constant-computable` |
| May two constants have the same integer? | Yes | `rule.enumeration.constants-may-share-integer` |

**In a program.**

```
type Access = fun i -> 1 <<< i
    | Read                          // position 0: 1
    | Write                         // position 1: 2
    | Execute                       // position 2: 4
    | ReadWrite = Read ||| Write    // 3. The function stops here
    | All = ReadWrite ||| Execute   // 7

type Color = fun i -> i
    | Red | Green | Blue            // 0, 1, 2
```

| Written | Gives |
|---|---|
| `fun i -> i * 10 + 1`, with `\| A \| B \| C` | 1, 11, 21 |
| `fun i -> if i = 0 then 0 else 1 <<< (i - 1)`, with `\| None \| Read \| Write \| Execute` | 0, 1, 2, 4 |
| `fun i -> match i with \| 0 -> 200 \| 1 -> 404 \| _ -> 500`, with `\| Ok \| Missing \| Failed` | 200, 404, 500 |
| `fun i -> match i with \| 0 -> 200`, with `\| Ok \| Missing` | refused: no arm matches at position 1 |
| `fun i -> if i = 0 then 1 else 10 / i`, with `\| A \| B` | 1, 10: the division is not reached at position 0 |
| `fun i -> i`, with `\| A \| B = 5 \| C` | refused: `C` has no value after one that has |
| `type T = \| A = 1 \| B` | refused: `B` has no value and there is no header function |
| `fun i -> 10 / i`, with `\| A \| B` | refused: no value at position 0 |
| `fun i -> f i` | refused: it names something other than `i` or a literal definition |
| `\| A = B \| B = 1` | refused: `B` is not written before `A` |
| `fun i -> i / 2`, with `\| A \| B` | `A` and `B` are both 0, which is allowed (decided) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| A diagnostic, or a tool that shows a definition, can give the integer of any constant | `rule.enumeration.computed-when-read`: it is known from the definition alone |
| `Access.ReadWrite = (Access.Read \|\|\| Access.Write)` is `true` | sets 57 and 76 |
| Outside the definition a constant is still written with its enumeration before it | set 57. Only inside may it be written alone |
| The header function is not a value of the program, and is not applied by it | it is part of the definition |
| `type Color = Red \| Green \| Blue` is a union, and with a header function it is an enumeration | `rule.enumeration.header.makes-enumeration` |
| An enumeration of characters has no header function | the function gives integers |
| A constant added in the middle changes the integer of each later constant with no value | their positions change |

**Six calls I made.**

1. **Two constants may have the same integer.** This was the question of the set, left open in set 57, and the answer was yes.
2. **Inside the definition an earlier constant is written alone, and stands for its integer.** So `Read ||| Write` is an operation on two integers, and `Read + 1` is accepted as well.
3. **"Constant expression" is a term, and a narrow one.** It has no application of a function, no definition and no loop, so it has no effect and always ends. As drafted it had no comparison and no branch either; those were added by decision.
3a. **A match in a constant expression has no guard,** and its patterns are constant, wildcard, variable and or patterns. That is my reading of "simple".
3b. **A branch that is not taken is not computed.** `if i = 0 then 1 else 10 / i` has a value at position 0. Only what the computation reaches can leave it with no value.
4. **Positions are counted from 0,** as in the example given.
5. **Where a `|` is required before the first constant is left to the grammar.** On one line, `type Color = fun i -> i | Red | Green` is hard to read.
6. **Three refusals have names and no codes.**

**Left to later sets.**

- How large an integer of an enumeration may be: `fun i -> 1 <<< i` at position 70.
- A constant expression elsewhere: in a pattern, in a `let` at the top of a module.
- **Corrected 2026-12-13.** This line said no set had entered `&&` and `||`. That was wrong: set 30 treats `a && b` as `if a then b else false` and `a || b` as `if a then true else b`, so both are in a constant expression already. `not` is entered in set 80, which says it may be applied in a constant expression.
- The grammar of an enumeration with a header function.

**Found in the chapters, not resolved.**

- **No chapter has this.** `type-definitions.md`, "Enum Type Definitions": "Each case MUST be given a compile-time constant integer (`int`) or `char` value". The decision lets a constant be written with none.
- The same sentence says "compile-time constant" and no chapter says what expressions that allows. Its examples are all literals.

:::add{key=term.expression.constant kind=term parent=term.expression forms="constant expression,constant expressions"}
# constant expression
An [expression][term.expression] made only of [integer literals][term.lexical-element.token.literal.numeric.integer], `true` and `false`, [arithmetic operations][term.arithmetic], [bitwise operations][term.bitwise], [comparisons][term.comparison], [conditional expressions][term.expression.conditional], [match expressions][term.expression.match] with no [guard][term.pattern-guard], parentheses, and the names that the place it is written in allows. It has no [application][term.expression.application] but that of `not` (set 80), so it has no effect and its computation ends. The implementation computes its [value][term.value] when it reads the program.
:::

:::add{key=term.type.definition.enumeration.header-function kind=term parent=term.type.definition.enumeration forms="header function,header functions"}
# header function
A function written at the head of an [enumeration][term.type.definition.enumeration], before its constants: `fun i -> e`. It gives the integer of each [enumeration constant][term.type.definition.enumeration.constant] that is written with no value, from the position of that constant. It is part of the definition and is not a [value][term.value] of the program.
:::

:::add{key=diag.enumeration.header-form kind=diagnostic parent=sec.expressions.enumerations code=CLEF4023}
# header function of another form
The header function of an enumeration is not `fun i -> e` with one name and a constant expression that names nothing but that name and literal definitions.
:::

:::add{key=diag.enumeration.constant-without-value kind=diagnostic parent=sec.expressions.enumerations code=CLEF4022}
# enumeration constant with no value
A constant of an enumeration is written with no value where nothing gives it one: the enumeration has no header function, or a constant before it has a value.
:::

:::add{key=diag.enumeration.constant-not-computable kind=diagnostic parent=sec.expressions.enumerations code=CLEF4021}
# integer of an enumeration constant cannot be computed
The header function at the position of a constant, or the constant expression written for a constant, has no value.
:::

:::add{key=rule.enumeration.header.makes-enumeration kind=rule parent=sec.types.definitions keyword=SHALL binds=term.party.implementation
       subject=term.type.definition.enumeration.header-function outcome=term.type.definition.enumeration}
The implementation SHALL read a [type definition][term.type.definition] that has a [header function][term.type.definition.enumeration.header-function] as an [enumeration][term.type.definition.enumeration] whose [enumeration constants][term.type.definition.enumeration.constant] are integers.
:::

:::add{key=rule.enumeration.header.form kind=rule parent=sec.types.definitions keyword="SHALL NOT" binds=term.party.program
       subject=term.type.definition.enumeration.header-function raises=diag.enumeration.header-form}
A program SHALL NOT write a [header function][term.type.definition.enumeration.header-function] that is not `fun i -> e`, where `i` is one name and `e` is a [constant expression][term.expression.constant] that names nothing but `i` and literal definitions (set 87).
:::

:::add{key=rule.enumeration.header.gives-integer kind=rule parent=sec.types.definitions keyword=SHALL binds=term.party.implementation
       subject=term.type.definition.enumeration.header-function}
The implementation SHALL give each [enumeration constant][term.type.definition.enumeration.constant] that is written with no value the integer that the body of the [header function][term.type.definition.enumeration.header-function] `fun i -> e` has where `i` stands for the position of the constant among the constants of the [enumeration][term.type.definition.enumeration], counted from 0.
:::

:::add{key=rule.enumeration.constant-without-value kind=rule parent=sec.types.definitions keyword="SHALL NOT" binds=term.party.program
       subject=term.type.definition.enumeration.constant raises=diag.enumeration.constant-without-value}
A program SHALL NOT write an [enumeration constant][term.type.definition.enumeration.constant] with no value where its [enumeration][term.type.definition.enumeration] has no [header function][term.type.definition.enumeration.header-function], or where a constant written before it has a value.
:::

:::add{key=rule.enumeration.earlier-constant-is-integer kind=rule parent=sec.types.definitions keyword=SHALL binds=term.party.implementation
       subject=term.type.definition.enumeration.constant}
In the [constant expression][term.expression.constant] written for an [enumeration constant][term.type.definition.enumeration.constant], the implementation SHALL read the name alone of a constant written before it in the same [enumeration][term.type.definition.enumeration] as the integer of that constant.
:::

:::relate{from=rule.enumeration.earlier-constant-is-integer kind=exception_to to=rule.enumeration.constant-qualified}
:::

:::add{key=rule.enumeration.computed-when-read kind=rule parent=sec.types.definitions keyword=SHALL binds=term.party.implementation
       subject=term.type.definition.enumeration.constant}
The implementation SHALL determine the integer of every [enumeration constant][term.type.definition.enumeration.constant] when it reads the [enumeration][term.type.definition.enumeration], without running the program.
:::

:::add{key=rule.enumeration.constant-computable kind=rule parent=sec.types.definitions keyword="SHALL NOT" binds=term.party.program
       subject=term.type.definition.enumeration.constant raises=diag.enumeration.constant-not-computable}
A program SHALL NOT write an [enumeration][term.type.definition.enumeration] in which the [header function][term.type.definition.enumeration.header-function] at the position of a constant, or the [constant expression][term.expression.constant] written for a constant, has no [value][term.value].
:::

:::add{key=rule.enumeration.constants-may-share-integer kind=rule parent=sec.types.definitions keyword=MAY binds=term.party.program
       subject=term.type.definition.enumeration.constant}
A program MAY give two [enumeration constants][term.type.definition.enumeration.constant] of one [enumeration][term.type.definition.enumeration] the same integer.
:::
