---
key: spine-0088
title: Spine 88: a literal definition named in an enumeration
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** a header function and a value written for a constant may name a literal definition. The project owner's words: "Yes, it may". The other call in this set is a proposal in its wording.

The fifty-ninth set of the expression layer. Set 77 lets a header function name only its index, and a written value name only earlier constants. Set 87 then entered the literal definition, whose value is also known when the program is read. This set joins the two.

```
a constant expression in an enumeration may name
├─ the index of the header function             (set 77, decided)
├─ a constant written before it                 (set 77, decided)
└─ a literal definition                         (this set, decided)
```

Where each entry comes from: sets 57, 77 and 87. No chapter has a header function, so none has this.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| May a constant expression name a literal definition? | Yes, where its type is an integer type or `bool` | `rule.constant-expression.names-literal-definition` |
| In a header function too? | Yes | `rule.enumeration.header.form`, changed in set 77 |
| In a value written for a constant too? | Yes | `rule.enumeration.constant-value`, changed in set 57 |

**In a program.**

```
let literal Base = 0x100

type Message = fun i -> Base + i
    | Open                       // 0x100
    | Close                      // 0x101
    | Reset = Base * 2           // 0x200
```

| Written | Gives |
|---|---|
| `fun i -> Base + i` | accepted: `Base` is a literal definition of an integer type |
| `fun i -> base + i`, where `base` is an ordinary definition | refused, as before |
| `\| Reset = Name`, where `Name` is a literal definition of the type `string` | refused: a constant expression computes integers and Booleans |
| `let literal Mask = int Access.Read` | not entered: `int` is an application. A literal definition may still be an enumeration constant, `Access.Read` (set 87) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Every integer of the enumeration is still known when the definition is read | `rule.enumeration.computed-when-read` (set 77) and `rule.literal-definition.computed-when-read` (set 87) |
| A literal definition is in scope where it is named, so it is defined first, and no two can depend on each other | set 46 |
| Changing one literal definition changes every enumeration that names it | the two rules |

**Two calls I made.**

1. **A constant expression may name a literal definition.** This was the question of the set, and the answer was yes. The decision on set 77 was "Index and operators. Later cases can reference earlier ones", made before literal definitions were entered.
2. **Only one of an integer type or `bool`.** A constant expression has no operation on a real, a character or a string.

**Left to later sets.**

- `int e` on an enumeration constant in a constant expression, which would let one enumeration be built from another.

:::add{key=rule.constant-expression.names-literal-definition kind=rule parent=sec.expressions.definitions keyword=MAY binds=term.party.program
       subject=term.expression.constant}
A program MAY write, in a [constant expression][term.expression.constant], the name of a [literal definition][term.literal-definition] whose [static type][term.type.static] is a [numeric type][term.type.static.numeric] of the [integer kind][term.numeric-kind.integer] or the [Boolean type][term.type.static.boolean].
:::
