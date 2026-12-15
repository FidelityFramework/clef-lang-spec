---
key: spine-0029
title: Spine 29: expression, value and demand
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-12:** Clef has no object expressions, and they are not entered at all: no production, no rule and no diagnostic. They are not a concept of the language. An earlier draft of this set added a rule that refused them with `CCS8064`; it was removed. Also decided 2026-12-12: the three terms, expression, value and demand. The four rules about demand are still proposals.

What is left in the chapters is listed under "Found in the chapter" below. None of it was edited. The catalogue's `CCS8064`, "Instance member patterns (object expressions) are not a Clef construct", is itself a diagnostic for something the language does not have.

The first set of the expression layer. It enters what an expression is, what it gives, and when it is evaluated.

```
expression     a part of a program that stands for a value:  1 + 2,  f x,  if a then b else c
value          what evaluating an expression gives
demand         the need for an expression's value; an expression is evaluated when its value is first demanded
```

Where each entry comes from: `expressions.md`, the last section, "Evaluation of Elaborated Forms", parts "Default Demand and Sharing" and "Values and Execution Context"; and the section "Eager Expressions".

**Why "demand" comes first.** Clef does not evaluate an expression where it is written. `expressions.md` says "Clef is **lazy by default**, with call-by-need sharing". Binding an expression to a name, or passing it as an argument, evaluates nothing. It is evaluated when something needs its value, and then once. Every later set that says what a construct does has to say what it demands: "A branch demands its condition and selected arm". So the word is needed before any construct is entered.

Examples from the chapter:

| Program | What is evaluated |
|---|---|
| `(fun _ -> 0) (trace 1; 42)` | `trace 1` is not evaluated: the argument is never demanded |
| `let x = (trace 1; 42) in x + x` | `trace 1` is evaluated once: `x` is demanded twice and its result is shared |
| `let x = eager (trace 1; 42) in 0` | `trace 1` is evaluated: `eager` demands it though `x` is never used |

**The four rules and how they relate.** One rule says an expression is not evaluated for being bound, passed or captured. Two are exceptions to it and are recorded as such: `eager`, and the freedom to evaluate early where nothing can tell.

**Three calls I made.**

1. **No term for "outer value".** `eager` demands its operand "to its outer value": a number itself; for a tuple, record or union, that it exists and which case it is, and not its parts. The words are used by one rule, so they stay words in that rule.
2. **No term for "elaborated expression".** The chapter says checking turns an expression into "a simpler, reduced language". That is a device of the inherited text. Nothing entered so far needs it.
3. **Where `eager` takes effect is stated in general here.** The chapter has a table of four places, by construct: a binding, an application, a constructor, anywhere else. Each row goes with its construct. The rule here says only "when the `eager` expression is reached".

**Left to later sets.**

- What each construct demands.
- Effects, and what it means for a program to be able to tell a difference. The permission below lists what must be unchanged and does not define the words.
- The rule that an expression's type must be the type required where it is written. With no subtyping that is "the same type", but a type variable has to be given a type first, and that is inference.
- `lazy expr`, `Lazy<'T>`, sequences and the other explicit forms.

**A link that cannot be made yet.** `rule.type.expression-has-one` in set 23 uses the word "expression" with no link, because the term did not exist. Adding the link is an `:::alter` of that rule, and the check script does not read `:::alter` blocks yet.

**Found in the chapter, not resolved.**

- `expressions.md` is 2 760 lines with 18 requirement keywords. That the language is lazy by default is stated in its last section, after every expression form.
- Object expressions are still in five chapters, in fifteen places:
  - `expressions.md` lines 27 and 28, the two productions `new type expr` and `{ new base-call object-members interface-impls }`; line 217, "Object expressions" in the list of data expressions; line 1427, a table row "Simple object expression". The nonterminals `base-call`, `object-members` and `interface-impls` are defined nowhere.
  - `inference-constraint-solving.md` lines 332, 395, 464 and 522, each a case for "an object expression that implements an interface" or its members.
  - `inference-supplementary.md` lines 12 to 141, "Dispatch Slot Inference" and "Dispatch Slot Checking", which exist for object expressions and for types that implement interfaces.
  - `lexical-filtering.md` lines 314 and 315, two offside contexts for `{ new Foo with ... }`.
  - `error-handling.md` line 334, `CCS8064`, a diagnostic for a construct the language does not have.
- The grammar has `begin expr end`, `struct (expr, ..., expr)`, and `[| ... |]` marked "deprecated ... scheduled for removal".
- The permission to evaluate early is written "An implementation may ... only when it proves", with a lower-case "may".
- The list of values includes "References to record, union, and class instances".
- "The `VolatileField` attribute marks a mutable location as volatile". `type-definitions.md` says that attribute was replaced by the `volatile` field modifier.
- "When the F# compiler determines the elaborated forms"; "the F# library function `Unchecked.defaultof<ty>`".

:::add{key=ch.expressions kind=chapter category=Language catalog_slot=MainBody}
# Expressions
What an expression is, when it is evaluated, and what each form of expression means.
:::

:::add{key=sec.expressions.evaluation kind=section parent=ch.expressions}
# Expressions, values and demand
What an expression is, what it gives, and when it is evaluated.
:::

:::add{key=term.expression kind=term parent=sec.expressions.evaluation forms="expression,expressions"}
# expression
A part of a program that stands for a [value][term.value]. It has exactly one [static type][term.type.static].
:::

:::add{key=term.value kind=term parent=sec.expressions.evaluation after=term.expression forms="value,values"}
# value
What evaluating an [expression][term.expression] gives.
:::

:::add{key=term.demand kind=term parent=sec.expressions.evaluation after=term.value forms="demand,demands,demanded"}
# demand
The need for the [value][term.value] of an [expression][term.expression]. An expression is evaluated when its value is first demanded.
:::

:::add{key=rule.demand.not-evaluated-for-being-bound kind=rule parent=sec.expressions.evaluation keyword="SHALL NOT" binds=term.party.implementation
       subject=term.demand}
The implementation SHALL NOT evaluate an [expression][term.expression] because it is bound to a name, passed as an argument or captured by a function.
:::

:::add{key=rule.demand.evaluated-once kind=rule parent=sec.expressions.evaluation keyword=SHALL binds=term.party.implementation
       subject=term.demand}
The implementation SHALL evaluate an [expression][term.expression] that is bound to a name or passed as an argument when its [value][term.value] is first [demanded][term.demand], and use that one result for every later demand through the same name or argument.
:::

:::add{key=rule.demand.eager kind=rule parent=sec.expressions.evaluation keyword=SHALL binds=term.party.implementation
       subject=term.demand}
The implementation SHALL [demand][term.demand] the operand of `eager`, once and as far as its outer value, when the `eager` [expression][term.expression] is reached.
:::

:::relate{from=rule.demand.eager kind=exception_to to=rule.demand.not-evaluated-for-being-bound}
:::

:::add{key=rule.demand.early-evaluation kind=rule parent=sec.expressions.evaluation keyword=MAY binds=term.party.implementation
       subject=term.demand}
The implementation MAY evaluate an [expression][term.expression] before its [value][term.value] is [demanded][term.demand] where it proves that results, termination, effects, sharing, storage identity and lifetime are unchanged.
:::

:::relate{from=rule.demand.early-evaluation kind=exception_to to=rule.demand.not-evaluated-for-being-bound}
:::
