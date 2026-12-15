---
key: spine-0004
title: Spine 4: diagnostics and their severity
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-12:** the three severities, and that the severity follows from the kind of rule broken. Adopting this in `clef-lang-spec` changes `CCS8300` from a warning to an error and needs an RFC.

A diagnostic is what the implementation says when something is wrong or worth knowing. Its severity says what that means for the artifact. The set is small and comes straight from the chapters; what is proposed is that the severity follows from the kind of rule that was broken, so a diagnostic cannot be given the wrong one.

Where each entry comes from:

- `error-handling.md` gives every diagnostic a severity. Over its tables: Error 112, Warning 7, Info 2. Three more rows say "retired" in that column.
- `conformance.md` §2 names what each requirement keyword states: a requirement or prohibition, a recommendation, a permission. The two rules about severity use those words, because a rule may contain only its own keyword.
- `conformance.md` §3 item 2: the implementation "SHALL NOT silently accept the program as though no violation occurred". The third rule is that sentence.

"Retired" is not a severity. It says a code is no longer issued. Here that is a removed diagnostic: its key stays reserved and is never reused, and a table can still show it.

What the chapters leave inconsistent, noted and not resolved here:

- `error-handling.md` says every warning becomes an error under `--warnaserror`, and then lists `CCS8019` as a warning "not promoted by `--warnaserror`".
- The chapters call that option `--warnaserror`. The compiler accepts `--deny-warnings` and has no `--warnaserror`.
- `CCS8300`, exception-style error handling, is listed as a Warning, although the construct is forbidden. Under the first rule below it would be an error.
- Turning warnings into errors is a choice made per compilation. It has no entry yet.

:::add{key=sec.conformance.diagnostics kind=section parent=ch.conformance after=sec.conformance.profiles}
# Diagnostics
What the implementation reports, and how serious it is.
:::

:::add{key=term.diagnostic kind=term parent=sec.conformance.diagnostics forms="diagnostic,diagnostics,diagnostic message"}
# diagnostic
A message from the [implementation][term.party.implementation] about one place in a [program][term.party.program], a [project][term.party.project] or a [platform description][term.party.platform-description].
:::

:::add{key=term.severity kind=term parent=sec.conformance.diagnostics forms="severity,severities"}
# severity
How serious a [diagnostic][term.diagnostic] is, by what it means for the artifact.
:::

:::add{key=term.severity.error kind=term parent=term.severity forms="error,errors,compile-time error,hard error,located error"}
# error
A requirement or prohibition is violated. What was given to the implementation is not accepted.
:::

:::add{key=term.severity.warning kind=term parent=term.severity after=term.severity.error forms="warning,warnings"}
# warning
A recommendation is not followed. What was given is still accepted.
:::

:::add{key=term.severity.info kind=term parent=term.severity after=term.severity.warning forms="info"}
# info
Something the implementation worked out that the reader may want to know. Nothing is violated.
:::

:::add{key=rule.severity.requirement-is-error kind=rule parent=sec.conformance.diagnostics keyword=SHALL binds=term.party.implementation
       subject=term.severity.error}
The [diagnostic][term.diagnostic] for a violated requirement or prohibition SHALL be an [error][term.severity.error].
:::

:::add{key=rule.severity.recommendation-is-warning kind=rule parent=sec.conformance.diagnostics keyword=SHALL binds=term.party.implementation
       subject=term.severity.warning}
The [diagnostic][term.diagnostic] for a recommendation that is not followed SHALL be a [warning][term.severity.warning].
:::

:::add{key=rule.severity.error-is-not-accepted kind=rule parent=sec.conformance.diagnostics keyword="SHALL NOT" binds=term.party.implementation
       subject=term.severity.error}
The implementation SHALL NOT produce an artifact from a compilation in which it issued an [error][term.severity.error].
:::
