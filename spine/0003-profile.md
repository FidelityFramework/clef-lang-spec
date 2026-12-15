---
key: spine-0003
title: Spine 3: profiles
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-12:** the core and the two profiles. The rules are still proposals.

A profile is a named body of rules that binds an implementation only when the implementation claims it. Rules outside every profile are the core and bind every implementation. A rule in a profile names it as a condition: `cond=term.profile.javascript-substrate`.

Where each entry comes from:

- `conformance.md` §7 defines "profile", "core" and "conformance designator", and names two profiles. The three rules below are §9 item 7, split into one rule per requirement.
- The Freestanding Substrate profile is claimed by `modular-blob-storage.md` and `namespace-storage.md` (whole chapters) and used in `memory-regions.md`.
- The JavaScript Substrate profile is claimed by `javascript-boundary.md` (whole chapter) and by single sections of six other chapters.

The word "profile" has other meanings in the chapters, and none of them is this one:

- `platform-bindings.md` has a "Profiles" layer of platform declarations: a chosen combination of hardware and environment, which selects one platform description. The platform library has a `Profiles` folder for these.
- `backend-lowering-architecture.md` speaks of the "selected platform/backend profile"; `scheduler-contract.md` of the "native profile" and "implementation profile"; `native-type-universe.md` of the "CPU profile".

Those need entries of their own under other names. Here "profile" means only the conformance profile.

Not settled: §7 says an implementation is bound by a profile when it claims it, and also that the JavaScript Substrate profile binds "an implementation providing the JSIR target pathway". Whether accepting the `jsir` target is the same as claiming the profile is not stated.

:::add{key=sec.conformance.profiles kind=section parent=ch.conformance after=sec.conformance.parties}
# Profiles
Bodies of rules that bind an implementation only when it claims them.
:::

:::add{key=term.core kind=term parent=sec.conformance.profiles forms="core"}
# core
Every rule that belongs to no [profile][term.profile].
:::

:::add{key=term.profile kind=term parent=sec.conformance.profiles forms="profile,profiles,conformance profile,conformance designator"}
# profile
A named body of rules that binds an [implementation][term.party.implementation] when, and only when, the implementation claims it.
:::

:::add{key=term.profile.freestanding-substrate kind=term parent=term.profile forms="Freestanding Substrate"}
# Freestanding Substrate
The rules for a target that itself provides what an operating system would otherwise supply: persistent storage, the regions that back it, scheduling and memory management.
:::

:::add{key=term.profile.javascript-substrate kind=term parent=term.profile forms="JavaScript Substrate"}
# JavaScript Substrate
The rules for an implementation that compiles for a JavaScript host.
:::

:::add{key=rule.profile.core-binds-all kind=rule parent=sec.conformance.profiles keyword=SHALL binds=term.party.implementation
       subject=term.core}
An implementation SHALL meet every rule of the [core][term.core].
:::

:::add{key=rule.profile.claimed-binds kind=rule parent=sec.conformance.profiles keyword=SHALL binds=term.party.implementation
       subject=term.profile}
An implementation SHALL meet every rule of each [profile][term.profile] it claims.
:::

:::add{key=rule.profile.unclaimed-does-not-bind kind=rule parent=sec.conformance.profiles keyword="SHALL NOT" binds=term.party.specification
       subject=term.profile}
A rule of a [profile][term.profile] SHALL NOT bind an implementation that does not claim that profile.
:::
