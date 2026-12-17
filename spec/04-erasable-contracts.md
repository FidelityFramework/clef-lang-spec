---
title: "Clause 4: Erasable Contracts and Proof Obligations"
weight: 40
category: Semantics
status: normative
description: "Contract keywords, what they require, and what they leave in the artifact."
aliases:
  - /spec/draft/erasable-contracts/
---

<a id="ch.erasable-contracts"></a>
# Clause 4: Erasable Contracts and Proof Obligations

> Live specification rendered from `spine/` (71 entries, latest Set 0159) · [Compiler Contract Matrix](https://forge.spkez.dev/FidelityFramework/clef-lang-spec/src/branch/main/matrix/04-erasable-contracts.md) · [Diagnostics Catalog](diagnostics-catalog.md)

Contract keywords, what they require, and what they leave in the artifact.

**Contents**

- [4.1 Contexts](#sec.contracts.contexts) — The kinds of code a construct can appear in, told apart by whether the code can execute.
- [4.2 General rules](#ch.erasable-contracts-general-rules)
- [4.3 Constructs](#ch.erasable-contracts-constructs)
- [4.4 Chapter diagnostics](#ch.erasable-contracts-diagnostics)

<a id="sec.contracts.contexts"></a>
## 4.1 Contexts

The kinds of code a construct can appear in, told apart by whether the code can execute.

<a id="term.context"></a>
### 4.1.1 context

**[4.1.1/1]** The kind of code a construct appears in, by whether that code can execute.

<a id="term.context.executable"></a>
### 4.1.2 executable context

**[4.1.2/1]** Code that executes in the artifact. Everything outside a contract clause. *(kind of [context](#term.context))*

<a id="term.context.contract"></a>
### 4.1.3 contract context

**[4.1.3/1]** The inside of a contract clause. *(kind of [context](#term.context))*

<a id="term.context.contract.erased"></a>
### 4.1.4 erased context

**[4.1.4/1]** The inside of a `require`, `ensure`, `prove`, `invariant` or `decreases` clause. Nothing in it executes. *(kind of [contract context](#term.context.contract))*

<a id="term.context.contract.check-predicate"></a>
### 4.1.5 check predicate

**[4.1.5/1]** The predicate of a `check`. It executes only where its [guard](03-operation-placement.md#term.guard) is [retained](03-operation-placement.md#term.guard.retained). *(kind of [contract context](#term.context.contract))*

### 4.1.6 Rules

<a id="rule.contract.pure"></a>
> **[4.1.6/1]** [`CLEF5003`](diagnostics-catalog.md#CLEF5003) A program SHALL NOT write, in a [contract context](#term.context.contract), an [expression](07-expressions.md#term.expression) that is not [pure](07-expressions.md#term.pure). *(when [contract context](#term.context.contract); Set 0031)*

<a id="rule.contract.total"></a>
> **[4.1.6/2]** *(no diagnostic)* A program SHALL NOT write, in a [contract context](#term.context.contract), an [expression](07-expressions.md#term.expression) that is not [total](07-expressions.md#term.total) where it stands. *(when [contract context](#term.context.contract); Set 0032)*

<a id="rule.contract.partial-proved"></a>
> **[4.1.6/3]** [`CLEF5004`](diagnostics-catalog.md#CLEF5004) A program SHALL NOT write, in a [contract context](#term.context.contract), a [partial](07-expressions.md#term.partial) operation whose [obligation](03-operation-placement.md#term.obligation) is not [proved](03-operation-placement.md#term.standing.proved). *(when [contract context](#term.context.contract); Set 0032)*

<a id="rule.recursive.decreases-in-contract"></a>
> **[4.1.6/4]** [`CLEF5005`](diagnostics-catalog.md#CLEF5005) A program SHALL NOT use, in a [contract context](#term.context.contract), a [recursive](07-expressions.md#term.recursive) function that has no `decreases` clause. *(when [contract context](#term.context.contract); Set 0037)*

<a id="ch.erasable-contracts-general-rules"></a>
## 4.2 General rules

<a id="rule.contracts.position-permitted"></a>
> **[4.2/1]** [`CLEF5002`](diagnostics-catalog.md#CLEF5002) A contract clause SHALL NOT appear in a [position](01-program-structure.md#term.position) that no rule permits for it. *(Set 0012)*
> *Diagnostic `CLEF5002` (`diag.CCS8484`):* A contract clause is written in a position that does not permit it.

<a id="rule.contracts.erased-clauses-proof-only"></a>
**[4.2/2]** The implementation SHALL enforce each [obligation](03-operation-placement.md#term.obligation) of a `require`, `ensure`, `prove`, `invariant` or `decreases` clause as [proof-only](03-operation-placement.md#term.enforcement.static.proof-only). *(Set 0038)*

<a id="ch.erasable-contracts-constructs"></a>
## 4.3 Constructs

<a id="kw.require-let"></a>
### 4.3.1 `require let`

**[4.3.1/1]** A helper value or function that exists only for contracts.

<a id="rule.require-let.not-in-executable"></a>
> **[4.3.1/2]** [`CLEF5001`](diagnostics-catalog.md#CLEF5001) A name bound by `require let` SHALL NOT be used in an [executable context](#term.context.executable). *(when [executable context](#term.context.executable); Set 0011)*
> *Diagnostic `CLEF5001` (`diag.CCS8485`):* A name that exists only for contracts is used in a context that does not permit it.

<a id="kw.prove-let"></a>
### 4.3.2 `prove let`

**[4.3.2/1]** A helper value or function that exists only for erased contracts.

<a id="rule.prove-let.not-in-executable"></a>
> **[4.3.2/2]** [`CLEF5001`](diagnostics-catalog.md#CLEF5001) A name bound by `prove let` SHALL NOT be used in an [executable context](#term.context.executable). *(when [executable context](#term.context.executable); Set 0011)*
> *Diagnostic `CLEF5001` (`diag.CCS8485`):* A name that exists only for contracts is used in a context that does not permit it.

<a id="rule.prove-let.not-in-check-predicate"></a>
> **[4.3.2/3]** [`CLEF5001`](diagnostics-catalog.md#CLEF5001) A name bound by `prove let` SHALL NOT be used in a [check predicate](#term.context.contract.check-predicate). *(when [check predicate](#term.context.contract.check-predicate); Set 0011)*
> *Diagnostic `CLEF5001` (`diag.CCS8485`):* A name that exists only for contracts is used in a context that does not permit it.

<a id="kw.require"></a>
### 4.3.3 `require`

**[4.3.3/1]** States what a caller has to establish before a call.

<a id="rule.require.in-function-preamble"></a>
> **[4.3.3/2]** A `require` clause MAY appear in a [function preamble](01-program-structure.md#term.position.preamble.function). *(Set 0012)*

<a id="rule.require.at-module-level"></a>
> **[4.3.3/3]** A named `require` predicate MAY be defined at [module level](01-program-structure.md#term.position.module-level). *(Set 0012)*

<a id="rule.require.obligation"></a>
**[4.3.3/4]** At each [application](07-expressions.md#term.expression.application) that supplies every parameter of a function that has a `require` clause, the implementation SHALL take the [obligation](03-operation-placement.md#term.obligation) that the [value](07-expressions.md#term.value) of the `require` expression is `true` for the arguments. *(Set 0038)*

<a id="rule.require.premise"></a>
**[4.3.3/5]** In the body of a function that has a `require` clause, the implementation SHALL record as a [premise](03-operation-placement.md#term.premise) that the [value](07-expressions.md#term.value) of the `require` expression is `true`. *(Set 0038)*

<a id="rule.require.predicate-is-function"></a>
**[4.3.3/6]** The implementation SHALL treat `require name p1 ... pn = e` as defining `name` to be the function `fun p1 ... pn -> e`, whose result has the [Boolean type](06-types.md#term.type.static.boolean). *(Set 0039)*

<a id="rule.require.predicate-not-in-executable"></a>
> **[4.3.3/7]** [`CLEF5001`](diagnostics-catalog.md#CLEF5001) A program SHALL NOT use a named `require` predicate in an [executable context](#term.context.executable). *(when [executable context](#term.context.executable); Set 0039)*
> *Diagnostic `CLEF5001` (`diag.CCS8485`):* A name that exists only for contracts is used in a context that does not permit it.

<a id="kw.invariant"></a>
### 4.3.4 `invariant`

**[4.3.4/1]** States what holds at every step of a loop, or for every value of a type.

<a id="rule.invariant.in-loop-preamble"></a>
> **[4.3.4/2]** An `invariant` clause MAY appear in a [loop preamble](01-program-structure.md#term.position.preamble.loop). *(Set 0012)*

<a id="rule.invariant.in-type-declaration"></a>
> **[4.3.4/3]** An `invariant` clause MAY appear in a [type declaration](01-program-structure.md#term.position.type-declaration). *(Set 0012)*

<a id="rule.invariant.while.obligation-entry"></a>
**[4.3.4/4]** For a [while loop](07-expressions.md#term.expression.loop.while) that has an `invariant` clause, the implementation SHALL take the [obligation](03-operation-placement.md#term.obligation) that the [value](07-expressions.md#term.value) of the `invariant` expression is `true` before the first evaluation of the loop's condition. *(Set 0041)*

<a id="rule.invariant.while.obligation-step"></a>
**[4.3.4/5]** For a [while loop](07-expressions.md#term.expression.loop.while) that has an `invariant` clause, the implementation SHALL take the [obligation](03-operation-placement.md#term.obligation) that the [value](07-expressions.md#term.value) of the `invariant` expression is `true` at the end of the loop's body. *(Set 0041)*

<a id="rule.invariant.while.premise"></a>
**[4.3.4/6]** In the body of a [while loop](07-expressions.md#term.expression.loop.while) that has an `invariant` clause, and in the second part of a [sequential expression](07-expressions.md#term.expression.sequential) whose first part is that loop, the implementation SHALL record as a [premise](03-operation-placement.md#term.premise) that the [value](07-expressions.md#term.value) of the `invariant` expression was `true` before the most recent evaluation of the loop's condition. *(Set 0041)*

<a id="rule.invariant.for.range.obligation-entry"></a>
**[4.3.4/7]** For a [for loop](07-expressions.md#term.expression.loop.for) `for i in a .. b do body` that has an `invariant` clause, the implementation SHALL take the [obligation](03-operation-placement.md#term.obligation) that, before the first evaluation of `body`, the [value](07-expressions.md#term.value) of the `invariant` expression is `true` with `i` naming the value of `a`. *(Set 0041)*

<a id="rule.invariant.for.range.obligation-step"></a>
**[4.3.4/8]** For a [for loop](07-expressions.md#term.expression.loop.for) over a [range](07-expressions.md#term.range) that has an `invariant` clause, the implementation SHALL take the [obligation](03-operation-placement.md#term.obligation) that, at the end of its body evaluated with `i` naming an integer, the [value](07-expressions.md#term.value) of the `invariant` expression is `true` with `i` naming the next integer. *(Set 0041)*

<a id="rule.invariant.for.range.premise-body"></a>
**[4.3.4/9]** In the body of a [for loop](07-expressions.md#term.expression.loop.for) over a [range](07-expressions.md#term.range) that has an `invariant` clause, the implementation SHALL record as a [premise](03-operation-placement.md#term.premise) that the [value](07-expressions.md#term.value) of the `invariant` expression was `true` at the start of that evaluation of the body. *(Set 0041)*

<a id="rule.invariant.for.range.premise-after"></a>
**[4.3.4/10]** In the second part of a [sequential expression](07-expressions.md#term.expression.sequential) whose first part is a [for loop](07-expressions.md#term.expression.loop.for) `for i in a .. b do body` that has an `invariant` clause, the implementation SHALL record as a [premise](03-operation-placement.md#term.premise) that the [value](07-expressions.md#term.value) of the `invariant` expression was `true` at the end of the loop with `i` naming the value of `a`, where that is greater than the value of `b`, and otherwise the integer after the value of `b`. *(Set 0041)*

<a id="rule.invariant.type.form"></a>
**[4.3.4/11]** In a [type-declaration position](01-program-structure.md#term.position.type-declaration) on a [record definition](06-types.md#term.type.definition.record) or [union definition](06-types.md#term.type.definition.union), the implementation SHALL accept an `invariant` clause written `invariant fun pat -> P`, and on a record definition also the shorthand `invariant (P)` with the record's fields in scope. *(Set 0159)*

<a id="rule.invariant.type.irrefutable-and-bool"></a>
> **[4.3.4/12]** [`CLEF5002`](diagnostics-catalog.md#CLEF5002) A program SHALL NOT write a type-attached `invariant` clause whose pattern can fail to match or whose predicate does not have the [Boolean type](06-types.md#term.type.static.boolean). *(Set 0159)*
> *Diagnostic `CLEF5002` (`diag.CCS8484`):* A contract clause is written in a position that does not permit it.

<a id="rule.invariant.type.nominal-only"></a>
> **[4.3.4/13]** [`CLEF5006`](diagnostics-catalog.md#CLEF5006) A program SHALL NOT write a type-attached `invariant` clause on an [enumeration](06-types.md#term.type.definition.enumeration) or a [type abbreviation](06-types.md#term.type.definition.abbreviation). *(Set 0159)*
> *Diagnostic `CLEF5006` (`diag.CCS8489`):* A type-attached invariant is written on a type definition that does not admit one (such as an enumeration or a type abbreviation).

<a id="rule.invariant.type.obligation-construct"></a>
**[4.3.4/14]** At every construction of a value of a [type definition](06-types.md#term.type.definition) carrying a type-attached `invariant` clause (by record expression, copy-and-update, or union constructor), the implementation SHALL take the [obligation](03-operation-placement.md#term.obligation) that the invariant predicate is `true` for the constructed [value](07-expressions.md#term.value). *(Set 0159)*

<a id="rule.invariant.type.obligation-update-sequence"></a>
**[4.3.4/15]** Where one or more consecutive [assignments](07-expressions.md#term.expression.assignment) update [mutable fields](07-expressions.md#term.mutable-storage.field) of a single record whose [record definition](06-types.md#term.type.definition.record) carries a type-attached `invariant` clause, the implementation SHALL take the [obligation](03-operation-placement.md#term.obligation) that the invariant predicate is `true` immediately after the last assignment in that consecutive sequence, before any intervening expression observes or passes that record. *(Set 0159)*

<a id="rule.invariant.type.required"></a>
**[4.3.4/16]** The implementation SHALL enforce every construction and update-sequence [obligation](03-operation-placement.md#term.obligation) of a type-attached `invariant` clause as a [required proof](03-operation-placement.md#term.enforcement.static.required). *(Set 0159)*

<a id="rule.invariant.type.premise-eliminate"></a>
**[4.3.4/17]** For every [value](07-expressions.md#term.value) of a [type definition](06-types.md#term.type.definition) carrying a type-attached `invariant` clause outside an open consecutive field-update sequence on that record, the implementation SHALL record as a [premise](03-operation-placement.md#term.premise) that the invariant predicate is `true` for that value. *(Set 0159)*

<a id="kw.ensure"></a>
### 4.3.5 `ensure`

**[4.3.5/1]** States what a function establishes about its result. Written `ensure e`, or `ensure fun res -> e` where `e` speaks of the result.

<a id="rule.ensure.in-function-preamble"></a>
> **[4.3.5/2]** An `ensure` clause MAY appear in a [function preamble](01-program-structure.md#term.position.preamble.function). *(Set 0038)*

<a id="rule.ensure.obligation"></a>
**[4.3.5/3]** For a function that has an `ensure` clause, the implementation SHALL take the [obligation](03-operation-placement.md#term.obligation), at the end of its body, that the [value](07-expressions.md#term.value) of the `ensure` expression is `true` for the value of the body. *(Set 0038)*

<a id="rule.ensure.premise"></a>
**[4.3.5/4]** At each [application](07-expressions.md#term.expression.application) that supplies every parameter of a function that has an `ensure` clause, the implementation SHALL record as a [premise](03-operation-placement.md#term.premise) that the [value](07-expressions.md#term.value) of the `ensure` expression is `true` for the arguments and for the value of the application. *(Set 0038)*

<a id="rule.ensure.last-in-lemma"></a>
> **[4.3.5/5]** An `ensure` clause MAY be the last clause of the body of a [lemma](#term.lemma). *(Set 0039)*

<a id="kw.decreases"></a>
### 4.3.6 `decreases`

**[4.3.6/1]** States a measure that is smaller each time a recursive function is applied again.

<a id="rule.decreases.in-function-preamble"></a>
> **[4.3.6/2]** A `decreases` clause MAY appear in a [function preamble](01-program-structure.md#term.position.preamble.function). *(Set 0038)*

<a id="rule.decreases.not-negative"></a>
**[4.3.6/3]** For a function that has a `decreases` clause, the implementation SHALL take the [obligation](03-operation-placement.md#term.obligation), in its body, that the [value](07-expressions.md#term.value) of the `decreases` expression is not negative. *(Set 0038)*

<a id="rule.decreases.smaller"></a>
**[4.3.6/4]** At each [application](07-expressions.md#term.expression.application), within the bodies of functions defined together with `rec`, of one of those functions that has a `decreases` clause, the implementation SHALL take the [obligation](03-operation-placement.md#term.obligation) that the [value](07-expressions.md#term.value) of its `decreases` expression for the arguments is less than the value of the `decreases` expression of the function whose body the application is in. *(Set 0038)*

<a id="rule.decreases.in-loop-preamble"></a>
> **[4.3.6/5]** A `decreases` clause MAY appear in a [loop preamble](01-program-structure.md#term.position.preamble.loop). *(Set 0041)*

<a id="rule.decreases.loop.not-negative"></a>
**[4.3.6/6]** For a [loop](07-expressions.md#term.expression.loop) that has a `decreases` clause, the implementation SHALL take the [obligation](03-operation-placement.md#term.obligation) that the [value](07-expressions.md#term.value) of the `decreases` expression is not negative at the start of each evaluation of the loop's body. *(Set 0041)*

<a id="rule.decreases.loop.smaller"></a>
**[4.3.6/7]** For a [loop](07-expressions.md#term.expression.loop) that has a `decreases` clause, the implementation SHALL take the [obligation](03-operation-placement.md#term.obligation) that, at the start of each evaluation of the loop's body after the first, the [value](07-expressions.md#term.value) of the `decreases` expression is less than it was at the start of the evaluation before. *(Set 0041)*

<a id="kw.prove"></a>
### 4.3.7 `prove`

**[4.3.7/1]** States something that holds where it is written: `prove e`. Also defines a [lemma](#term.lemma): `prove name (p: T) = body`.

<a id="term.lemma"></a>
**[4.3.7/2]** *lemma* — A function defined with `prove name (p: T) = body`, which exists only to be proved. Its result has the [unit type](06-types.md#term.type.static.unit). Its `ensure` clause says what it establishes, and applying it makes that known.

<a id="rule.prove.in-expression-position"></a>
> **[4.3.7/3]** A `prove` clause MAY appear in [expression position](01-program-structure.md#term.position.expression). *(Set 0039)*

<a id="rule.prove.boolean-or-unit"></a>
> **[4.3.7/4]** [`CLEF3049`](diagnostics-catalog.md#CLEF3049) A program SHALL NOT write a `prove` clause whose expression has neither the [Boolean type](06-types.md#term.type.static.boolean) nor the [unit type](06-types.md#term.type.static.unit). *(Set 0039)*

<a id="rule.prove.obligation"></a>
**[4.3.7/5]** At a `prove` clause whose expression has the [Boolean type](06-types.md#term.type.static.boolean), the implementation SHALL take the [obligation](03-operation-placement.md#term.obligation) that the [value](07-expressions.md#term.value) of the expression is `true`. *(Set 0039)*

<a id="rule.prove.premise"></a>
**[4.3.7/6]** In the second part of a [sequential expression](07-expressions.md#term.expression.sequential) whose first part is a `prove` clause, the implementation SHALL record as [premises](03-operation-placement.md#term.premise) that the [value](07-expressions.md#term.value) of the clause's expression is `true`, where it has the Boolean type, and the premises recorded at each [application](07-expressions.md#term.expression.application) of a [lemma](#term.lemma) in the clause. *(Set 0039)*

<a id="rule.prove.type-is-unit"></a>
**[4.3.7/7]** The implementation SHALL give a `prove` clause the [unit type](06-types.md#term.type.static.unit). *(Set 0039)*

<a id="rule.lemma.is-function"></a>
**[4.3.7/8]** The implementation SHALL treat `prove name p1 ... pn = body` as defining `name` to be the function `fun p1 ... pn -> body`, whose result has the [unit type](06-types.md#term.type.static.unit). *(Set 0039)*

<a id="rule.lemma.at-module-level"></a>
> **[4.3.7/9]** A [lemma](#term.lemma) MAY be defined at [module level](01-program-structure.md#term.position.module-level). *(Set 0039)*

<a id="rule.lemma.only-in-prove"></a>
> **[4.3.7/10]** [`CLEF5001`](diagnostics-catalog.md#CLEF5001) A program SHALL NOT use a [lemma](#term.lemma) anywhere but inside a `prove` clause or the body of a lemma. *(Set 0039)*
> *Diagnostic `CLEF5001` (`diag.CCS8485`):* A name that exists only for contracts is used in a context that does not permit it.

<a id="rule.lemma.ends-in-ensure"></a>
**[4.3.7/11]** The implementation SHALL treat the body of a [lemma](#term.lemma) whose last clause is an `ensure` clause as if `()` followed that clause. *(Set 0039)*

<a id="ch.erasable-contracts-diagnostics"></a>
## 4.4 Chapter diagnostics

<a id="diag.CCS8480"></a>
- **[4.4/1]** [`CLEF5003`](diagnostics-catalog.md#CLEF5003) (`diag.CCS8480`): An expression in a contract is not pure.
<a id="diag.CCS8481"></a>
- **[4.4/2]** [`CLEF5004`](diagnostics-catalog.md#CLEF5004) (`diag.CCS8481`): A partial operation in a contract is not proved to have operands it gives a value for.
<a id="diag.CCS8486"></a>
- **[4.4/3]** [`CLEF5005`](diagnostics-catalog.md#CLEF5005) (`diag.CCS8486`): A recursive function used in a contract has no `decreases` clause.

<a id="ch.erasable-contracts-references"></a>
## 4.5 References (Informative)

- Haynes, H. (2026). [*Decidable By Construction*](https://arxiv.org/abs/2603.25414) — erasable contract discharge and checked theorem reuse.
- Haynes, H. (2026). [*Fixed-Point Scaffolding*](https://arxiv.org/abs/2606.02854) — preserving contract and coeffect facts across lowering passes.
