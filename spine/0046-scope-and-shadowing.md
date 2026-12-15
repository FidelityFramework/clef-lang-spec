---
key: spine-0046
title: Spine 46: scope and shadowing
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** shadowing is permitted. A name may be given again inside its own scope, and the inner one is the one meant. The alternative considered was to refuse it at compile time. The rest of the set was not asked about and is treated as accepted.

The eighteenth set of the expression layer. Every set since 30 has said "within `body`, the name stands for …". This set names that, and says the three things that hold of every such name.

```
scope          the part of a program in which a name stands for what one construct gave it
shadowing      a name given inside the scope of the same name; the inner one is the one meant
```

Where each entry comes from: `expressions.md`, "Evaluating Value References" and "Evaluating Function Expressions"; `closure-representation.md` §2.2; `error-handling.md`, the row for `CCS8009`. The chapters use "lexical scope" twice and "shadows" once, and define neither.

**The scopes are already entered.** Each construct that gives a name said where the name can be used:

| Construct | The name | Its scope | Set |
|---|---|---|---|
| `let p = e in body` | each name of `p` | `body`, and not `e` | 35 |
| `let rec f = e in body` | `f` | `e` and `body` | 37 |
| `let mutable x = e in body` | `x` | `body` | 40 |
| `fun p -> body` | each name of `p` | `body` | 36 |
| `p when g -> body` | each name of `p` | `g` and `body` | 30 |
| `for p in xs do body` | each name of `p` | `body` | 41 |

**What the set adds.**

| Question | Answer | Rule |
|---|---|---|
| May a name be used outside every scope of it? | No | `rule.scope.name-used-in-scope` (`CCS8009`) |
| A name is used inside two scopes of it. Which is meant? | The innermost | `rule.scope.innermost` |
| An expression is evaluated later, or somewhere else. What do its names stand for? | What they stood for where the expression is written | `rule.scope.fixed-where-written` |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| In `let x = x + 1 in body`, the `x` on the right is an outer `x` | set 35: `e` is not in the scope |
| A function applied far from where it was written uses the names of the place it was written | `rule.scope.fixed-where-written` |
| The same holds of `let y = x + 1`, evaluated only when `y` is first demanded | the same rule, and set 29 |
| A function whose body uses a mutable variable reads the variable when that use is evaluated, not when the function is made | the name stands for the storage, and set 40 says when storage is read |
| A function made in the body of a for loop keeps the integer of that evaluation of the body | set 41: `i` names a value |

**Four calls I made.**

1. **One rule covers a function and a deferred expression alike.** The chapters treat "capture" as something a function does. Under lazy evaluation `let y = x + 1` keeps `x` in the same way, so the rule is about where an expression is written, and "capture" is not entered as a term.
2. **Shadowing is permitted.** This is the question of the set. `expressions.md` line 2303 does it in an example, and nothing in the chapters forbids it. The one place they do forbid it is `require let` (`CCS8484`), which is left to that form.
3. **`CCS8009` is the code for a name that is not in scope.** The catalogue words it "The value or constructor is not defined".
4. **Names at module level, qualified names and `open` are left to the module layer.** So are the names of types and of type variables.

**Left to later sets.**

- Where the storage of a mutable variable has to last as long as a function that uses it. With regions. *Settled 2026-12-15 by set 217 (four-point escape lattice; `CLEF7027` on dynamic escape on heap-free targets).*
- The names of a module, and what `open` brings into scope.
- Two parameters of one function with the same name.

**Found in the chapters, not resolved.**

- **No chapter says what the scope of a name is, or which of two definitions of one name is meant.** "Lexical scope" is used at lines 2117 and 2355 of `expressions.md` as if defined.
- What a function keeps is specified three times: `expressions.md` lines 2573 to 2580 and 2670 to 2680, and `closure-representation.md` §2.2, where it is a table of "capture modes".

:::add{key=sec.expressions.scope kind=section parent=ch.expressions after=sec.expressions.tuples}
# Scope
Where a name can be used, and what it stands for there.
:::

:::add{key=term.scope kind=term parent=sec.expressions.scope forms="scope,scopes,in scope"}
# scope
The part of a program in which a name stands for what one construct gave it. Each construct that gives a name says what the scope of the name is.
:::

:::add{key=term.shadowing kind=term parent=sec.expressions.scope after=term.scope forms="shadowing,shadows,shadowed"}
# shadowing
Giving a name inside the [scope][term.scope] of the same name. Within the inner scope, the name stands for what the inner construct gave it.
:::

:::add{key=diag.CCS8009 kind=diagnostic parent=sec.expressions.scope code=CLEF4050}
# CCS8009
A name is used where nothing gives it a meaning.
:::

:::add{key=rule.scope.name-used-in-scope kind=rule parent=sec.expressions.scope keyword="SHALL NOT" binds=term.party.program
       subject=term.scope raises=diag.CCS8009}
A program SHALL NOT use a name outside every [scope][term.scope] of that name.
:::

:::add{key=rule.scope.innermost kind=rule parent=sec.expressions.scope keyword=SHALL binds=term.party.implementation
       subject=term.shadowing}
Where a name is used inside more than one [scope][term.scope] of that name, which is [shadowing][term.shadowing], the implementation SHALL let it stand for what the innermost of them gave it.
:::

:::add{key=rule.scope.fixed-where-written kind=rule parent=sec.expressions.scope keyword=SHALL binds=term.party.implementation
       subject=term.scope}
The implementation SHALL let a name used in an [expression][term.expression] stand for what the [scope][term.scope] it is written in gave it, whenever and wherever that expression is evaluated.
:::
