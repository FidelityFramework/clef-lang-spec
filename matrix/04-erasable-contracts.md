# Clause 4: Erasable Contracts and Proof Obligations — Contract Matrix

> Live compiler contract matrix rendered from `spine/` (71 entries, latest Set 0159) · [Normative Spec](../spec/04-erasable-contracts.md) · [Diagnostics Catalog](../spec/diagnostics-catalog.md)

Contract keywords, what they require, and what they leave in the artifact.

## 4.1 Contexts (`sec.contracts.contexts`)

### Vocabulary

| Anchor | Set | Term | Key | Definition |
|---|---:|---|---|---|
| [[4.1.1/1]](../spec/04-erasable-contracts.md#term.context) | 0011 | **context** | `term.context` | The kind of code a construct appears in, by whether that code can execute. |
| [[4.1.2/1]](../spec/04-erasable-contracts.md#term.context.executable) | 0011 | **executable context** | `term.context.executable` | Code that executes in the artifact. Everything outside a contract clause. |
| [[4.1.3/1]](../spec/04-erasable-contracts.md#term.context.contract) | 0011 | **contract context** | `term.context.contract` | The inside of a contract clause. |
| [[4.1.4/1]](../spec/04-erasable-contracts.md#term.context.contract.erased) | 0011 | **erased context** | `term.context.contract.erased` | The inside of a `require`, `ensure`, `prove`, `invariant` or `decreases` clause. Nothing in it executes. |
| [[4.1.5/1]](../spec/04-erasable-contracts.md#term.context.contract.check-predicate) | 0011 | **check predicate** | `term.context.contract.check-predicate` | The predicate of a `check`. It executes only where its guard is retained. |

### Conformance Matrix

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[4.1.6/1]](../spec/04-erasable-contracts.md#rule.contract.pure) | 0031 | `rule.contract.pure` | program | **SHALL NOT** | [`CLEF5003`](../spec/diagnostics-catalog.md#CLEF5003) | A program SHALL NOT write, in a contract context, an expression that is not pure. |
| [[4.1.6/2]](../spec/04-erasable-contracts.md#rule.contract.total) | 0032 | `rule.contract.total` | program | **SHALL NOT** | — | A program SHALL NOT write, in a contract context, an expression that is not total where it stands. |
| [[4.1.6/3]](../spec/04-erasable-contracts.md#rule.contract.partial-proved) | 0032 | `rule.contract.partial-proved` | program | **SHALL NOT** | [`CLEF5004`](../spec/diagnostics-catalog.md#CLEF5004) | A program SHALL NOT write, in a contract context, a partial operation whose obligation is not proved. |
| [[4.1.6/4]](../spec/04-erasable-contracts.md#rule.recursive.decreases-in-contract) | 0037 | `rule.recursive.decreases-in-contract` | program | **SHALL NOT** | [`CLEF5005`](../spec/diagnostics-catalog.md#CLEF5005) | A program SHALL NOT use, in a contract context, a recursive function that has no `decreases` clause. |

## 4.2 General rules

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[4.2/1]](../spec/04-erasable-contracts.md#rule.contracts.position-permitted) | 0012 | `rule.contracts.position-permitted` | program | **SHALL NOT** | [`CLEF5002`](../spec/diagnostics-catalog.md#CLEF5002) | A contract clause SHALL NOT appear in a position that no rule permits for it. |
| [[4.2/2]](../spec/04-erasable-contracts.md#rule.contracts.erased-clauses-proof-only) | 0038 | `rule.contracts.erased-clauses-proof-only` | implementation | **SHALL** | — | The implementation SHALL enforce each obligation of a `require`, `ensure`, `prove`, `invariant` or `decreases` clause as proof-only. |

## 4.3 Constructs

### `require let` (`kw.require-let`)

A helper value or function that exists only for contracts.

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[4.3.1/2]](../spec/04-erasable-contracts.md#rule.require-let.not-in-executable) | 0011 | `rule.require-let.not-in-executable` | program | **SHALL NOT** | [`CLEF5001`](../spec/diagnostics-catalog.md#CLEF5001) | A name bound by `require let` SHALL NOT be used in an executable context. |

### `prove let` (`kw.prove-let`)

A helper value or function that exists only for erased contracts.

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[4.3.2/2]](../spec/04-erasable-contracts.md#rule.prove-let.not-in-executable) | 0011 | `rule.prove-let.not-in-executable` | program | **SHALL NOT** | [`CLEF5001`](../spec/diagnostics-catalog.md#CLEF5001) | A name bound by `prove let` SHALL NOT be used in an executable context. |
| [[4.3.2/3]](../spec/04-erasable-contracts.md#rule.prove-let.not-in-check-predicate) | 0011 | `rule.prove-let.not-in-check-predicate` | program | **SHALL NOT** | [`CLEF5001`](../spec/diagnostics-catalog.md#CLEF5001) | A name bound by `prove let` SHALL NOT be used in a check predicate. |

### `require` (`kw.require`)

States what a caller has to establish before a call.

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[4.3.3/2]](../spec/04-erasable-contracts.md#rule.require.in-function-preamble) | 0012 | `rule.require.in-function-preamble` | program | **MAY** | — | A `require` clause MAY appear in a function preamble. |
| [[4.3.3/3]](../spec/04-erasable-contracts.md#rule.require.at-module-level) | 0012 | `rule.require.at-module-level` | program | **MAY** | — | A named `require` predicate MAY be defined at module level. |
| [[4.3.3/4]](../spec/04-erasable-contracts.md#rule.require.obligation) | 0038 | `rule.require.obligation` | implementation | **SHALL** | — | At each application that supplies every parameter of a function that has a `require` clause, the implementation SHALL take the obligation that the value of the `require` expression is `true` for the arguments. |
| [[4.3.3/5]](../spec/04-erasable-contracts.md#rule.require.premise) | 0038 | `rule.require.premise` | implementation | **SHALL** | — | In the body of a function that has a `require` clause, the implementation SHALL record as a premise that the value of the `require` expression is `true`. |
| [[4.3.3/6]](../spec/04-erasable-contracts.md#rule.require.predicate-is-function) | 0039 | `rule.require.predicate-is-function` | implementation | **SHALL** | — | The implementation SHALL treat `require name p1 ... pn = e` as defining `name` to be the function `fun p1 ... pn -> e`, whose result has the Boolean type. |
| [[4.3.3/7]](../spec/04-erasable-contracts.md#rule.require.predicate-not-in-executable) | 0039 | `rule.require.predicate-not-in-executable` | program | **SHALL NOT** | [`CLEF5001`](../spec/diagnostics-catalog.md#CLEF5001) | A program SHALL NOT use a named `require` predicate in an executable context. |

### `invariant` (`kw.invariant`)

States what holds at every step of a loop, or for every value of a type.

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[4.3.4/2]](../spec/04-erasable-contracts.md#rule.invariant.in-loop-preamble) | 0012 | `rule.invariant.in-loop-preamble` | program | **MAY** | — | An `invariant` clause MAY appear in a loop preamble. |
| [[4.3.4/3]](../spec/04-erasable-contracts.md#rule.invariant.in-type-declaration) | 0012 | `rule.invariant.in-type-declaration` | program | **MAY** | — | An `invariant` clause MAY appear in a type declaration. |
| [[4.3.4/4]](../spec/04-erasable-contracts.md#rule.invariant.while.obligation-entry) | 0041 | `rule.invariant.while.obligation-entry` | implementation | **SHALL** | — | For a while loop that has an `invariant` clause, the implementation SHALL take the obligation that the value of the `invariant` expression is `true` before the first evaluation of the loop's condition. |
| [[4.3.4/5]](../spec/04-erasable-contracts.md#rule.invariant.while.obligation-step) | 0041 | `rule.invariant.while.obligation-step` | implementation | **SHALL** | — | For a while loop that has an `invariant` clause, the implementation SHALL take the obligation that the value of the `invariant` expression is `true` at the end of the loop's body. |
| [[4.3.4/6]](../spec/04-erasable-contracts.md#rule.invariant.while.premise) | 0041 | `rule.invariant.while.premise` | implementation | **SHALL** | — | In the body of a while loop that has an `invariant` clause, and in the second part of a sequential expression whose first part is that loop, the implementation SHALL record as a premise that the value of the `invariant` expression was `true` before the most recent evaluation of the loop's condition. |
| [[4.3.4/7]](../spec/04-erasable-contracts.md#rule.invariant.for.range.obligation-entry) | 0041 | `rule.invariant.for.range.obligation-entry` | implementation | **SHALL** | — | For a for loop `for i in a .. b do body` that has an `invariant` clause, the implementation SHALL take the obligation that, before the first evaluation of `body`, the value of the `invariant` expression is `true` with `i` naming the value of `a`. |
| [[4.3.4/8]](../spec/04-erasable-contracts.md#rule.invariant.for.range.obligation-step) | 0041 | `rule.invariant.for.range.obligation-step` | implementation | **SHALL** | — | For a for loop over a range that has an `invariant` clause, the implementation SHALL take the obligation that, at the end of its body evaluated with `i` naming an integer, the value of the `invariant` expression is `true` with `i` naming the next integer. |
| [[4.3.4/9]](../spec/04-erasable-contracts.md#rule.invariant.for.range.premise-body) | 0041 | `rule.invariant.for.range.premise-body` | implementation | **SHALL** | — | In the body of a for loop over a range that has an `invariant` clause, the implementation SHALL record as a premise that the value of the `invariant` expression was `true` at the start of that evaluation of the body. |
| [[4.3.4/10]](../spec/04-erasable-contracts.md#rule.invariant.for.range.premise-after) | 0041 | `rule.invariant.for.range.premise-after` | implementation | **SHALL** | — | In the second part of a sequential expression whose first part is a for loop `for i in a .. b do body` that has an `invariant` clause, the implementation SHALL record as a premise that the value of the `invariant` expression was `true` at the end of the loop with `i` naming the value of `a`, where that is greater than the value of `b`, and otherwise the integer after the value of `b`. |
| [[4.3.4/11]](../spec/04-erasable-contracts.md#rule.invariant.type.form) | 0159 | `rule.invariant.type.form` | implementation | **SHALL** | — | In a type-declaration position on a record definition or union definition, the implementation SHALL accept an `invariant` clause written `invariant fun pat -> P`, and on a record definition also the shorthand `invariant (P)` with the record's fields in scope. |
| [[4.3.4/12]](../spec/04-erasable-contracts.md#rule.invariant.type.irrefutable-and-bool) | 0159 | `rule.invariant.type.irrefutable-and-bool` | program | **SHALL NOT** | [`CLEF5002`](../spec/diagnostics-catalog.md#CLEF5002) | A program SHALL NOT write a type-attached `invariant` clause whose pattern can fail to match or whose predicate does not have the Boolean type. |
| [[4.3.4/13]](../spec/04-erasable-contracts.md#rule.invariant.type.nominal-only) | 0159 | `rule.invariant.type.nominal-only` | program | **SHALL NOT** | [`CLEF5006`](../spec/diagnostics-catalog.md#CLEF5006) | A program SHALL NOT write a type-attached `invariant` clause on an enumeration or a type abbreviation. |
| [[4.3.4/14]](../spec/04-erasable-contracts.md#rule.invariant.type.obligation-construct) | 0159 | `rule.invariant.type.obligation-construct` | implementation | **SHALL** | — | At every construction of a value of a type definition carrying a type-attached `invariant` clause (by record expression, copy-and-update, or union constructor), the implementation SHALL take the obligation that the invariant predicate is `true` for the constructed value. |
| [[4.3.4/15]](../spec/04-erasable-contracts.md#rule.invariant.type.obligation-update-sequence) | 0159 | `rule.invariant.type.obligation-update-sequence` | implementation | **SHALL** | — | Where one or more consecutive assignments update mutable fields of a single record whose record definition carries a type-attached `invariant` clause, the implementation SHALL take the obligation that the invariant predicate is `true` immediately after the last assignment in that consecutive sequence, before any intervening expression observes or passes that record. |
| [[4.3.4/16]](../spec/04-erasable-contracts.md#rule.invariant.type.required) | 0159 | `rule.invariant.type.required` | implementation | **SHALL** | — | The implementation SHALL enforce every construction and update-sequence obligation of a type-attached `invariant` clause as a required proof. |
| [[4.3.4/17]](../spec/04-erasable-contracts.md#rule.invariant.type.premise-eliminate) | 0159 | `rule.invariant.type.premise-eliminate` | implementation | **SHALL** | — | For every value of a type definition carrying a type-attached `invariant` clause outside an open consecutive field-update sequence on that record, the implementation SHALL record as a premise that the invariant predicate is `true` for that value. |

### `ensure` (`kw.ensure`)

States what a function establishes about its result. Written `ensure e`, or `ensure fun res -> e` where `e` speaks of the result.

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[4.3.5/2]](../spec/04-erasable-contracts.md#rule.ensure.in-function-preamble) | 0038 | `rule.ensure.in-function-preamble` | program | **MAY** | — | An `ensure` clause MAY appear in a function preamble. |
| [[4.3.5/3]](../spec/04-erasable-contracts.md#rule.ensure.obligation) | 0038 | `rule.ensure.obligation` | implementation | **SHALL** | — | For a function that has an `ensure` clause, the implementation SHALL take the obligation, at the end of its body, that the value of the `ensure` expression is `true` for the value of the body. |
| [[4.3.5/4]](../spec/04-erasable-contracts.md#rule.ensure.premise) | 0038 | `rule.ensure.premise` | implementation | **SHALL** | — | At each application that supplies every parameter of a function that has an `ensure` clause, the implementation SHALL record as a premise that the value of the `ensure` expression is `true` for the arguments and for the value of the application. |
| [[4.3.5/5]](../spec/04-erasable-contracts.md#rule.ensure.last-in-lemma) | 0039 | `rule.ensure.last-in-lemma` | program | **MAY** | — | An `ensure` clause MAY be the last clause of the body of a lemma. |

### `decreases` (`kw.decreases`)

States a measure that is smaller each time a recursive function is applied again.

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[4.3.6/2]](../spec/04-erasable-contracts.md#rule.decreases.in-function-preamble) | 0038 | `rule.decreases.in-function-preamble` | program | **MAY** | — | A `decreases` clause MAY appear in a function preamble. |
| [[4.3.6/3]](../spec/04-erasable-contracts.md#rule.decreases.not-negative) | 0038 | `rule.decreases.not-negative` | implementation | **SHALL** | — | For a function that has a `decreases` clause, the implementation SHALL take the obligation, in its body, that the value of the `decreases` expression is not negative. |
| [[4.3.6/4]](../spec/04-erasable-contracts.md#rule.decreases.smaller) | 0038 | `rule.decreases.smaller` | implementation | **SHALL** | — | At each application, within the bodies of functions defined together with `rec`, of one of those functions that has a `decreases` clause, the implementation SHALL take the obligation that the value of its `decreases` expression for the arguments is less than the value of the `decreases` expression of the function whose body the application is in. |
| [[4.3.6/5]](../spec/04-erasable-contracts.md#rule.decreases.in-loop-preamble) | 0041 | `rule.decreases.in-loop-preamble` | program | **MAY** | — | A `decreases` clause MAY appear in a loop preamble. |
| [[4.3.6/6]](../spec/04-erasable-contracts.md#rule.decreases.loop.not-negative) | 0041 | `rule.decreases.loop.not-negative` | implementation | **SHALL** | — | For a loop that has a `decreases` clause, the implementation SHALL take the obligation that the value of the `decreases` expression is not negative at the start of each evaluation of the loop's body. |
| [[4.3.6/7]](../spec/04-erasable-contracts.md#rule.decreases.loop.smaller) | 0041 | `rule.decreases.loop.smaller` | implementation | **SHALL** | — | For a loop that has a `decreases` clause, the implementation SHALL take the obligation that, at the start of each evaluation of the loop's body after the first, the value of the `decreases` expression is less than it was at the start of the evaluation before. |

### `prove` (`kw.prove`)

States something that holds where it is written: `prove e`. Also defines a lemma: `prove name (p: T) = body`.

| Anchor | Set | Term | Key | Definition |
|---|---:|---|---|---|
| [[4.3.7/2]](../spec/04-erasable-contracts.md#term.lemma) | 0039 | **lemma** | `term.lemma` | A function defined with `prove name (p: T) = body`, which exists only to be proved. Its result has the unit type. Its `ensure` clause says what it establishes, and applying it makes that known. |

| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |
|---|---:|---|---|---|---|---|
| [[4.3.7/3]](../spec/04-erasable-contracts.md#rule.prove.in-expression-position) | 0039 | `rule.prove.in-expression-position` | program | **MAY** | — | A `prove` clause MAY appear in expression position. |
| [[4.3.7/4]](../spec/04-erasable-contracts.md#rule.prove.boolean-or-unit) | 0039 | `rule.prove.boolean-or-unit` | program | **SHALL NOT** | [`CLEF3049`](../spec/diagnostics-catalog.md#CLEF3049) | A program SHALL NOT write a `prove` clause whose expression has neither the Boolean type nor the unit type. |
| [[4.3.7/5]](../spec/04-erasable-contracts.md#rule.prove.obligation) | 0039 | `rule.prove.obligation` | implementation | **SHALL** | — | At a `prove` clause whose expression has the Boolean type, the implementation SHALL take the obligation that the value of the expression is `true`. |
| [[4.3.7/6]](../spec/04-erasable-contracts.md#rule.prove.premise) | 0039 | `rule.prove.premise` | implementation | **SHALL** | — | In the second part of a sequential expression whose first part is a `prove` clause, the implementation SHALL record as premises that the value of the clause's expression is `true`, where it has the Boolean type, and the premises recorded at each application of a lemma in the clause. |
| [[4.3.7/7]](../spec/04-erasable-contracts.md#rule.prove.type-is-unit) | 0039 | `rule.prove.type-is-unit` | implementation | **SHALL** | — | The implementation SHALL give a `prove` clause the unit type. |
| [[4.3.7/8]](../spec/04-erasable-contracts.md#rule.lemma.is-function) | 0039 | `rule.lemma.is-function` | implementation | **SHALL** | — | The implementation SHALL treat `prove name p1 ... pn = body` as defining `name` to be the function `fun p1 ... pn -> body`, whose result has the unit type. |
| [[4.3.7/9]](../spec/04-erasable-contracts.md#rule.lemma.at-module-level) | 0039 | `rule.lemma.at-module-level` | program | **MAY** | — | A lemma MAY be defined at module level. |
| [[4.3.7/10]](../spec/04-erasable-contracts.md#rule.lemma.only-in-prove) | 0039 | `rule.lemma.only-in-prove` | program | **SHALL NOT** | [`CLEF5001`](../spec/diagnostics-catalog.md#CLEF5001) | A program SHALL NOT use a lemma anywhere but inside a `prove` clause or the body of a lemma. |
| [[4.3.7/11]](../spec/04-erasable-contracts.md#rule.lemma.ends-in-ensure) | 0039 | `rule.lemma.ends-in-ensure` | implementation | **SHALL** | — | The implementation SHALL treat the body of a lemma whose last clause is an `ensure` clause as if `()` followed that clause. |

## 4.4 Chapter Diagnostics Index

| Code | Set | Key | Raised By | Meaning |
|---|---:|---|---|---|
| **[`CLEF5001`](../spec/diagnostics-catalog.md#CLEF5001)** | 0011 | `diag.CCS8485` | `rule.require-let.not-in-executable`, `rule.prove-let.not-in-executable`, `rule.prove-let.not-in-check-predicate`, `rule.lemma.only-in-prove`, `rule.require.predicate-not-in-executable`, `rule.view.disjoint.erased-only`, `rule.pat-protocol.ghost-state-erased`, `rule.view.soa5-predicates-erased-only` | A name that exists only for contracts is used in a context that does not permit it. |
| **[`CLEF5002`](../spec/diagnostics-catalog.md#CLEF5002)** | 0012 | `diag.CCS8484` | `rule.contracts.position-permitted`, `rule.check.not-in-contract`, `rule.invariant.type.irrefutable-and-bool` | A contract clause is written in a position that does not permit it. |
| **[`CLEF5003`](../spec/diagnostics-catalog.md#CLEF5003)** | 0031 | `diag.CCS8480` | `rule.contract.pure` | An expression in a contract is not pure. |
| **[`CLEF5004`](../spec/diagnostics-catalog.md#CLEF5004)** | 0032 | `diag.CCS8481` | `rule.contract.partial-proved` | A partial operation in a contract is not proved to have operands it gives a value for. |
| **[`CLEF5005`](../spec/diagnostics-catalog.md#CLEF5005)** | 0037 | `diag.CCS8486` | `rule.recursive.decreases-in-contract` | A recursive function used in a contract has no `decreases` clause. |
| **[`CLEF5006`](../spec/diagnostics-catalog.md#CLEF5006)** | 0159 | `diag.CCS8489` | `rule.invariant.type.nominal-only` | A type-attached invariant is written on a type definition that does not admit one (such as an enumeration or a type abbreviation). |
