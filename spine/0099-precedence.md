---
key: spine-0099
title: Spine 99: the precedence of the operators
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** the bitwise operators bind tighter than a comparison, on four levels of their own. The project owner's words: "Yes, above comparison". The other calls in this set are proposals in their wording.

**Decided 2026-12-13:** Clef has operators that a program defines. The project owner's words: "We want custom operators". I read this as a decision that Clef has them, and not as an answer on the bitwise operators, which was then still the question of the set. The set was revised the same day so that every such operator has a place.

The seventieth set of the expression layer. Set 20 said precedence "belongs to expressions". Sets 50 and 98 each left it for later. Every operator the spine has entered now needs its place, so that `a + b * c` has one reading.

```
binds tightest
 1  f a                                  application        left
 2  **                    and **…        power              right
 3  -a   ~~~a                            prefix operators
 4  *   /   %             and *… /… %…                      left
 5  +   -                 and +… -…                         left
 6  <<<   >>>                            shifts             left      ┐
 7  &&&                                  and                left      │  (decided):       
 8  ^^^                                  exclusive or       left      │     these four, above comparison
 9  |||                                  or                 left      ┘
10  ::                                   cons               right     (set 59)
11                        ^…                                right
12  =  <>  <  >  <=  >=   and =… <… >… |… &…   comparison   left
13  &&                                                      left
14  ||                                                      left
binds loosest

+…  every operator that begins with + and has no line of its own; so for the others
```

**Noted 2026-12-13 with set 101, by decision:** the four pipe operators, `|>`, `||>`, `<|` and `<||`, are at level 12 by their first character, and have no line of their own.

Where each entry comes from: `basic-grammar-elements.md`, "Precedence of Symbolic Operators and Pattern/Expression Constructs", an inherited section; sets 20, 30, 44, 50, 59, 80 and 98.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is precedence? | Which of two operators takes an operand that stands between them | `term.precedence` |
| What is associativity? | Which way two operators of one precedence group: to the left, `(a - b) - c`, or to the right | `term.associativity` |
| In what order do the operators bind? | The fourteen levels above | one rule for each level that names an operator, `rule.precedence.…` |
| Where does an operator stand that a program defines? | Where its first character puts it: `+++` with `+`, `<+>` with the comparisons | `rule.precedence.by-first-character` |
| Where are the bitwise operators? | Four levels of their own, tighter than a comparison and looser than `+` | levels 6 to 9 (decided) |
| Do parentheses override all of it? | Yes | follows: an expression in parentheses is one operand |

**In a program.**

| Written | Read as |
|---|---|
| `a + b * c` | `a + (b * c)` |
| `a - b - c` | `(a - b) - c` |
| `2 ** 3 ** 2` | `2 ** (3 ** 2)`, which is `512` |
| `-x ** 2` | `-(x ** 2)` |
| `2 ** -x` | accepted as written: a prefix operator may begin any operand |
| `f x ** 2` | `(f x) ** 2` |
| `-f x` | `-(f x)` |
| `1 <<< n + 1` | `1 <<< (n + 1)` |
| `x &&& mask = 0` | `(x &&& mask) = 0` |
| `flag = x &&& mask` | `flag = (x &&& mask)` |
| `a \|\|\| b &&& c` | `a \|\|\| (b &&& c)` |
| `a + b :: rest` | `(a + b) :: rest` |
| `a = b && c = d` | `(a = b) && (c = d)` |
| `a \|\| b && c` | `a \|\| (b && c)` |
| `a < b < c` | `(a < b) < c`, which is refused: a `bool` is compared with a number |
| `a +++ b * c`, with `+++` defined by the program | `a +++ (b * c)` |
| `a +++ b - c` | `(a +++ b) - c`: one level, grouped to the left |
| `x \|> f \|> g`, with the pipe of set 101 | `(x \|> f) \|> g` |
| `x \|> f = y` | `(x \|> f) = y`: one level, grouped to the left |
| `y = x \|> f` | `(y = x) \|> f` |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| A string joined with `+` has the precedence of `+` | set 78: it is the same operator |
| `not a && b` is `(not a) && b` | `not` is a function (set 80), and application binds tightest |
| Precedence says how an expression is read. It does not say what is evaluated first | set 44: the left operand, then the right; sets 63 and 64 |

**Nine calls I made.**

1. **The bitwise operators have four levels of their own, between `+` and a comparison.** This was the question of the set, and the answer was yes.
2. **A power binds tighter than a prefix minus on its left,** so `-x ** 2` is `-(x ** 2)`, as it is written in mathematics.
3. **Only operators are placed.** The tuple comma, `<-`, `;`, `->`, `if`, `match`, `let`, and the patterns `|`, `when` and `as` are in the chapter's table too. They get their places with the grammar of expressions.
4. **"Precedence" and "associativity" are the terms.** Set 59 said "groups right" for `::`, which this set keeps.
5. **A comparison groups to the left,** as in the chapter. `a < b < c` is then refused by its types, which is the useful outcome.
6. **The prefix operators have no associativity entry.** `- -a` is `-(-a)`; there is no other way to read it.
7. **An operator that a program defines takes its place from its first character,** as in the chapter's table. The other ways are a declaration beside each definition, as in Haskell and Swift, or one level for all of them.
8. **Naming an operator against its first character is already in the table.** `&&` begins with `&`, `||` with `|` and `**` with `*`, and each has its own line. Levels 6 to 9 name five more.
9. **Eleven first characters are placed:** `*`, `/`, `%`, `+`, `-`, `^`, `=`, `<`, `>`, `|` and `&`. The chapter also places `!=`, `@` and `$`, and ignores a leading `.`. Those wait for the set on definitions.

**Left to later sets.**

- A minus sign written directly before a number, which set 17 left open: whether `f -1` applies `f` to `-1`.
- `.` for a field, and `.[ ]` for an element, which bind tighter than application.
- How a program defines an operator, which operators it may define, whether it may define one the language has, and a prefix operator of its own. That is the next set. *Proposed in set 100.*
- The grammar of expressions, where these levels become productions.

**Found in the chapters, not resolved.**

- **The chapter's table places operators by their first character,** and does not list the bitwise ones. Read as written, `&&&` falls under `&OP`, `|||` under `|OP`, and `<<<` and `>>>` under `<OP` and `>OP`: all at the level of a comparison, grouping to the left. `^^^` falls under `^OP`, one level tighter, grouping to the right. Then `x &&& mask = 0` reads as intended, and `flag = x &&& mask` reads as `(flag = x) &&& mask`.
- **The table has entries the spine does not have:** `assert x`, `:=`, `or`, `&` as a Boolean operator, `$`, `@OP`, `?`. Set 13 decided there is no `assert`.
- **The table is in an inherited section.** Its example speaks of "pointwise-operation on matrices".
- **Every definition of an operator in the chapters is in an inherited section.** I searched every chapter for `let (op)` with the operator in parentheses. There are six: `basic-grammar-elements.md` lines 34, 54, 61, 261 and 266, and `expressions.md` line 1518. I did not search for `static member (op)`.

:::add{key=term.precedence kind=term parent=sec.expressions.operators forms="precedence,precedences"}
# precedence
The standing of an [operator][term.lexical-element.token.operator] that decides, where an operand stands between two operators, which of them takes it: the one of higher precedence. It is said to bind tighter.
:::

:::add{key=term.associativity kind=term parent=sec.expressions.operators after=term.precedence forms="associativity,left-associative,right-associative"}
# associativity
For operators of one [precedence][term.precedence], the side on which they group. Left-associative: `a - b - c` is `(a - b) - c`. Right-associative: `a ** b ** c` is `a ** (b ** c)`.
:::

:::add{key=rule.precedence.application kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.precedence}
The implementation SHALL give an [application][term.expression.application] `f a` a higher [precedence][term.precedence] than every operator.
:::

:::add{key=rule.precedence.power kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.precedence}
The implementation SHALL give `**`, the operator of a [power][term.arithmetic.power], a higher [precedence][term.precedence] than every other operator, including a prefix operator to its left, and read it as right-[associative][term.associativity].
:::

:::add{key=rule.precedence.prefix kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.precedence}
The implementation SHALL give the prefix operators, `-` of a [negation][term.arithmetic.negation] and `~~~` of a [complement][term.bitwise.complement], a [precedence][term.precedence] lower than that of `**` and higher than that of `*`, `/` and `%`.
:::

:::add{key=rule.precedence.multiplicative kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.precedence}
The implementation SHALL give `*`, `/` and `%` one [precedence][term.precedence], higher than that of `+` and `-`, and read them as left-[associative][term.associativity].
:::

:::add{key=rule.precedence.additive kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.precedence}
The implementation SHALL give `+` and `-`, written between two operands, one [precedence][term.precedence], higher than that of `<<<` and `>>>`, and read them as left-[associative][term.associativity].
:::

:::add{key=rule.precedence.shift kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.precedence}
The implementation SHALL give `<<<` and `>>>`, the operators of a [shift][term.bitwise.shift], one [precedence][term.precedence], higher than that of `&&&`, and read them as left-[associative][term.associativity].
:::

:::add{key=rule.precedence.bitwise-and kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.precedence}
The implementation SHALL give `&&&` a [precedence][term.precedence] higher than that of `^^^`, and read it as left-[associative][term.associativity].
:::

:::add{key=rule.precedence.bitwise-exclusive-or kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.precedence}
The implementation SHALL give `^^^` a [precedence][term.precedence] higher than that of `|||`, and read it as left-[associative][term.associativity].
:::

:::add{key=rule.precedence.bitwise-or kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.precedence}
The implementation SHALL give `|||` a [precedence][term.precedence] higher than that of `::`, and read it as left-[associative][term.associativity].
:::

:::add{key=rule.precedence.cons kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.precedence}
The implementation SHALL give `::` a [precedence][term.precedence] higher than that of the operators of a [comparison][term.comparison].
:::

:::add{key=rule.precedence.comparison kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.precedence}
The implementation SHALL give `=`, `<>`, `<`, `>`, `<=` and `>=`, the operators of a [comparison][term.comparison], one [precedence][term.precedence], higher than that of `&&`, and read them as left-[associative][term.associativity].
:::

:::add{key=rule.precedence.shortcut-and kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.precedence}
The implementation SHALL give `&&` a [precedence][term.precedence] higher than that of `||`, and read it as left-[associative][term.associativity].
:::

:::add{key=rule.precedence.by-first-character kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.precedence}
The implementation SHALL give an [operator][term.lexical-element.token.operator] that is written between two operands and that no other rule of this section places the [precedence][term.precedence] and [associativity][term.associativity] that its first characters decide: those of `**` where it begins with `**`; otherwise those of `*` where it begins with `*`, `/` or `%`; those of `+` where it begins with `+` or `-`; where it begins with `^`, a precedence lower than that of `::` and higher than that of a [comparison][term.comparison], read as right-associative; and those of a comparison where it begins with `=`, `<`, `>`, `|` or `&`.
:::

:::add{key=rule.precedence.shortcut-or kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.precedence}
The implementation SHALL give `||` the lowest [precedence][term.precedence] of the operators, and read it as left-[associative][term.associativity].
:::
