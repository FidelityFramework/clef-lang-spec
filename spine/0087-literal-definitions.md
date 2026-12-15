---
key: spine-0087
title: Spine 87: literal definitions
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** the name of a literal definition is read as a constant pattern only where it begins with an uppercase letter, or where it is written as a qualified name. The project owner first said "Yes, uppercase only", and then: "Uppercase or qualified name only". So `Limits.maxEntries` is a constant pattern though its last part is in lower case. A qualified name cannot be a variable pattern, so nothing is hidden by reading it this way. Qualified names themselves are entered with modules. The other calls in this set are proposals in their wording.

The fifty-eighth set of the expression layer. Set 77 entered the constant expression and left "a constant expression elsewhere" for later. The chapters have one more place for it: a definition whose value is known when the program is read, and whose name can then be written where only a constant can.

```
let literal N = e
├─ e             a literal, an enumeration constant, the name of another literal definition,
│                or a constant expression over such names
├─ N             its value is known when the program is read
└─ N, written
   ├─ as an expression          the value
   ├─ in another literal definition     the value
   └─ as a pattern              a constant pattern, where it begins with an uppercase letter or is qualified (decided)
```

Where each entry comes from: `namespaces-and-modules.md`, "Literal Definitions in Modules"; `patterns.md`, "Literal Patterns"; set 77 for the constant expression; sets 42 and 53 for a name written as a pattern.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What may the defining expression be? | A literal other than an octet literal or `()`; an enumeration constant; the name of another literal definition; a constant expression that names only literal definitions | `rule.literal-definition.constant` |
| When is its value known? | When the program is read, without running it | `rule.literal-definition.computed-when-read` |
| What is its name, written as a pattern? | A constant pattern, where the name begins with an uppercase letter or is written as a qualified name | `rule.pattern.name-is-literal` (decided) |
| Is `literal` a keyword? | No. It is read this way only between `let` and the name | `rule.literal-definition.word-not-reserved` |

**In a program.**

```
let literal MaxEntries = 1024
let literal Half = MaxEntries / 2          // 512, computed when the program is read
let literal Start = DayOfWeek.Monday

match n with
| MaxEntries -> "full"                     // a constant pattern: matches 1024
| _ -> "room"
```

| Written | Gives |
|---|---|
| `let literal N = 64` | `N` is 64 |
| `let literal N = f 64` | refused: an application is not a constant expression |
| `let literal N = 10 / 0` | refused: it has no value |
| `let literal N = x`, where `x` is an ordinary definition | refused |
| `\| MaxEntries -> …` | matches 1024 |
| `\| maxEntries -> …`, with `let literal maxEntries = 1024` in scope | a variable pattern: everything matches, and the name is bound anew (decided) |
| `\| Limits.maxEntries -> …`, where the module `Limits` has `let literal maxEntries = 1024` | a constant pattern: matches 1024 (decided) |
| `let literal = "ok"` | an ordinary definition of a name `literal` |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| A diagnostic, or a tool that shows a definition, can give the value | `rule.literal-definition.computed-when-read` |
| A literal definition has no effect, and its value never changes | its expression is a constant expression or a literal |
| A match on literal names is checked for being exhaustive as one on the constants is | set 43: the pattern is a constant pattern |
| A partial operation in the defining expression is settled by computing it | as in set 77: `10 / 0` refuses the definition |

**Five calls I made.**

1. **A name is read as a constant pattern only where it begins with an uppercase letter.** This was the question of the set. The answer was yes, with one addition: a qualified name is read so too.
2. **"Literal definition" is the term,** after the word the program writes. The chapters say "literal value" and "literal" for the name.
3. **The defining expression is wider than the chapter's.** The chapter allows a literal, another literal's name, bitwise operations, and `+` on strings. Here it is anything set 77 calls a constant expression, so arithmetic, comparisons, `if` and `match` are allowed too.
4. **A real, a character and a string are defined by a literal or a name only.** A constant expression computes integers and Booleans. Computing a real when the program is read would need its representation, which is chosen later; `+` on two strings is left out for now.
5. **Where a literal definition may be written is left to modules.** The chapter's heading says "in modules".

**Left to later sets.**

- Whether the header function of an enumeration, or a value written for an enumeration constant, may name a literal definition. Set 77 lets the first name only its index, and the second only earlier constants.
- `+` on two strings in a literal definition, and arithmetic on reals. *Arithmetic on reals: settled 2026-12-13 by set 107.*
- A literal definition in a signature, where both sides are required to agree.
- The name of a literal definition as the argument of an attribute.
- Which representation a real literal definition is rounded to at each use. *Settled 2026-12-13 by sets 105 and 107: the representation chosen for that use.*

**Found in the chapters, not resolved.**

- **The chapter's rule for a pattern has no condition on the name.** `patterns.md`: "If `long-ident` … resolves to a literal value, the pattern is a literal pattern." `inference-name-resolution.md` shows the consequence: `| C -> …` is a variable pattern, and becomes a constant pattern when `let literal C = 3` is in scope.
- **The chapter lists the types as** "`int`, `bool`, `char`, `float` … and `string`", and its own example defines one from an enumeration constant, `DayOfWeek.Monday`.
- **It refers to `enum x` and `LanguagePrimitives.EnumOfValue x`** as allowed defining expressions. The second is not Clef naming.

:::add{key=term.literal-definition kind=term parent=sec.expressions.definitions forms="literal definition,literal definitions"}
# literal definition
A definition written with `literal` after `let`: `let literal N = e`. The [value][term.value] of `N` is known when the program is read, and `N` may be written where only a constant can be.
:::

:::add{key=diag.literal-definition.not-constant kind=diagnostic parent=sec.expressions.definitions code=CLEF4015}
# literal definition that is not a constant
The defining expression of a literal definition is not a literal, an enumeration constant, the name of a literal definition or a constant expression over such names, or it has no value.
:::

:::add{key=rule.literal-definition.constant kind=rule parent=sec.expressions.definitions keyword="SHALL NOT" binds=term.party.program
       subject=term.literal-definition raises=diag.literal-definition.not-constant}
A program SHALL NOT write a [literal definition][term.literal-definition] whose defining expression is anything other than a literal that is not an [octet literal][term.lexical-element.token.literal.octet], an [enumeration constant][term.type.definition.enumeration.constant], the name of another literal definition, or a [constant expression][term.expression.constant] that names only literal definitions and has a [value][term.value].
:::

:::add{key=rule.literal-definition.computed-when-read kind=rule parent=sec.expressions.definitions keyword=SHALL binds=term.party.implementation
       subject=term.literal-definition}
The implementation SHALL determine the [value][term.value] of every [literal definition][term.literal-definition] when it reads the program, without running it.
:::

:::add{key=rule.pattern.name-is-literal kind=rule parent=sec.expressions.definitions keyword=SHALL binds=term.party.implementation
       subject=term.pattern.constant}
The implementation SHALL read a name written as a [pattern][term.pattern] as a [constant pattern][term.pattern.constant] for the value of a [literal definition][term.literal-definition], where it is the name of a literal definition in [scope][term.scope] and it begins with an uppercase letter or is written as a qualified name, with the name of its module before it.
:::

:::relate{from=rule.pattern.name-is-literal kind=exception_to to=rule.pattern.name-is-case}
:::

:::add{key=rule.literal-definition.word-not-reserved kind=rule parent=sec.expressions.definitions keyword="SHALL NOT" binds=term.party.implementation
       subject=term.literal-definition}
The implementation SHALL NOT read the word `literal` as anything but a name, other than between `let` and the name of a [literal definition][term.literal-definition].
:::
