---
key: spine-0215
title: Spine 215: Freestanding durability coeffect, Modular Blob Storage, and Namespace Storage
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

Enters the **Freestanding Substrate profile** persistence contract from `modular-blob-storage.md` (MBS) and `namespace-storage.md` (NSS):
- **Durability coeffect on the PHG:** Carries five target-committed components beside region, width, and representation facts: `survives-power-loss`, `atomic-write`, and `sealed` (MBS §7), extended by `chained` and `replayable` (NSS §5). A target claiming the Freestanding Substrate profile that lacks declared non-volatile storage, atomic commit, digest, or 256-bit authenticated sealing capability fails at compile time before commitment rather than silently downgrading.
- **Modular Blob Storage (`MBS<'Record>`, `Handle<'Record>`):** Fixed-slot, zero-heap, nameless persistence floor. Records are written and read whole (`Mbs.put`, `Mbs.get`, `Mbs.evict`), addressed strictly by opaque store-issued `Handle<'Record>` tokens (never caller-computable paths/indices), indexed by non-secret attributes (`Mbs.list`, `Mbs.find` without unsealing), atomically committed (no partial-write state observable across power loss), and sealed at rest with 256-bit authenticated encryption rooted in non-exportable device-bound key custody (plaintext enters only an authorized secure working region after authentication succeeds).
- **Namespace Storage (`NSS`):** Builds names, path hierarchy, and provisioned growth above MBS with **no mutable metadata tree**: namespace state is the deterministic fold of an append-only, hash-chained ledger of `(old, new)` change entries written whole as MBS records, checkpointed into compressed, sealed MBS segments bound by one atomically swapped root record, resolved through a bounded provisioned RAM hot set with zero heap allocation.

**Decided 2026-12-15:** Option 1 — include the durability PHG coeffect (`MBS` + `NSS` ledger) in the Freestanding Substrate profile of the language/platform specification, with compile-time target capability verification (`diag.durability.capability-missing`) and zero impact on hosted/JSIR profiles. Exact words: `"1"`.

```
Freestanding Substrate persistence (modular-blob-storage.md & namespace-storage.md)
├─ durability PHG coeffect      survives-power-loss, atomic-write, sealed, chained, replayable
│                               (target missing NV storage / sealing / digest -> compile-time capability error)
├─ Modular Blob Storage (MBS)   MBS<'Record> + opaque Handle<'Record>; fixed slots, zero heap, whole-record
│                               atomic commit, 256-bit AEAD sealed at rest, secret-free index
├─ Namespace Storage (NSS)      no mutable metadata tree: hash-chained (old, new) ledger -> sealed segments
│                               -> single atomic root swap -> bounded RAM hot set
└─ specification placement:     Freestanding Substrate profile in the language/platform spec (decided 2026-12-15)
```

Where each entry comes from: `modular-blob-storage.md` §§1–9 (lines 1–119); `namespace-storage.md` §§1–9 (lines 1–101); sets 167 and 201.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is the durability coeffect and how does it fail on incapable targets? | A PHG coeffect (`survives-power-loss`, `atomic-write`, `sealed`, `chained`, `replayable`) committed at target binding under the Freestanding Substrate profile; targets lacking required non-volatile storage, sealing, or digest capability fail at compile time with `diag.durability.capability-missing` | `term.durability-coeffect`, `rule.durability.capability-required` |
| What are MBS's storage and security invariants? | Opaque store-issued `Handle<'Record>` addressing (no path namespace), whole-record atomic commits, fixed provisioned slots with zero heap allocation, secret-free index scanning, and 256-bit authenticated sealing at rest rooted in device-bound custody | `term.blob-store`, `rule.mbs.handle-whole-atomic`, `rule.mbs.sealed-fixed-slots` |
| How does NSS build a namespace over MBS without a mutable tree? | As an append-only hash-chained ledger of `(old, new)` MBS records checkpointed into compressed, sealed MBS segments bound by an atomically swapped root record and resolved through a bounded provisioned RAM hot set | `term.namespace-ledger`, `rule.nss.ledger-and-segments` |

**In a program / Freestanding target.**

| Scenario | Outcome |
|---|---|
| Target declares flash NV medium + 256-bit AEAD custody and uses `Mbs.put` / `Nss.resolve` | accepted: compile-time durability coeffect settled; zero heap allocation |
| Target has RAM only (no NV storage or sealing capability) and reaches `Mbs.put` | refused at compile time (`diag.durability.capability-missing`) |
| Hosted desktop/JSIR program that does not claim Freestanding Substrate profile | unaffected (profile-scoped; zero cost) |
| Power fails mid-`Mbs.put` or mid-`Nss.checkpoint` | prior committed slot / prior root record remains intact; no partial state observable |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Implementations that delegate persistence to a host OS or JS runtime do not claim the Freestanding Substrate profile and are unaffected by this set | `modular-blob-storage.md` line 10 and `namespace-storage.md` line 10 |
| Authentication alone does not establish rollback resistance: each target must separately state its freshness and rollback guarantees | `modular-blob-storage.md` §9 item 10 |
| The on-device **Credential Authority** (`credential-authority.md`) is an application-level PKI/delegation service layered above MBS and `Fidelity.Cryptography` rather than a separate compiler primitive | `credential-authority.md` §§1–7 |

**Three calls I made.**

1. **Include the durability PHG coeffect (`MBS` + `NSS`) under the Freestanding Substrate profile, matching `modular-blob-storage.md` and `namespace-storage.md`.** Confirmed 2026-12-15. Carrying durability as a PHG coeffect lets the compiler reject missing NV storage, missing 256-bit sealing custody, or missing digest primitives at compile time on embedded MCUs instead of silently downgrading or failing at runtime.
2. **Unify `modular-blob-storage.md` and `namespace-storage.md` into one clean section `sec.representation.durability`** under `ch.representation` (right after `sec.representation.platform-bindings`, set 201), noting `credential-authority.md` as an application service built above MBS + `Fidelity.Cryptography`.
3. **Enter one unnamed diagnostic (`diag.durability.capability-missing`)** for missing NV/sealing/digest target capabilities (`modular-blob-storage.md` §9 item 8 requires a capability failure without naming a numeric `CCS` code).

**The alternative, not chosen.** Keep `MBS`, `NSS`, and `Credential Authority` purely as external Freestanding platform libraries (withdrawing this set under Invariant 8), keeping the core language/PHG specification free of persistent-storage coeffects.

**Left to later sets.**

- Assigning a numeric `CCS` code to `diag.durability.capability-missing`.

**Found in the chapters, not resolved.**

- **`modular-blob-storage.md` §9 item 8** and **`namespace-storage.md` §9 item 9** mandate compile-time capability failures without assigning numeric `CCS` codes.

:::add{key=sec.representation.durability kind=section parent=ch.representation after=sec.representation.platform-bindings}
# Freestanding durability, blob storage, and namespace ledger
The Freestanding Substrate durability coeffect, Modular Blob Storage (`MBS`), and ledger-backed Namespace Storage (`NSS`).
:::

:::add{key=term.durability-coeffect kind=term parent=sec.representation.durability forms="durability coeffect,durability coeffects"}
# durability coeffect
A target-committed Program Hypergraph coeffect for the Freestanding Substrate profile carrying `survives-power-loss`, `atomic-write`, `sealed`, `chained`, and `replayable` persistence obligations.
:::

:::add{key=term.blob-store kind=term parent=sec.representation.durability after=term.durability-coeffect forms="Modular Blob Storage,MBS,blob store"}
# Modular Blob Storage
A fixed-slot, zero-heap Freestanding persistence substrate `MBS<'Record>` storing whole sealed records addressed strictly by opaque store-issued `Handle<'Record>` tokens with a secret-free attribute index.
:::

:::add{key=term.namespace-ledger kind=term parent=sec.representation.durability after=term.blob-store forms="Namespace Storage,NSS,namespace ledger"}
# Namespace Storage
A ledger-first Freestanding namespace layer over [Modular Blob Storage][term.blob-store] whose state is the deterministic fold of a hash-chained append-only ledger of `(old, new)` change entries checkpointed into sealed MBS segments and resolved via a bounded RAM hot set.
:::

:::add{key=diag.durability.capability-missing kind=diagnostic parent=sec.representation.durability code=CLEF7011}
# missing durability or sealing capability
A program requiring the durability coeffect targets a platform lacking declared non-volatile storage, atomic commit, digest, or 256-bit authenticated sealing capability.
:::

:::add{key=rule.durability.capability-required kind=rule parent=sec.representation.durability keyword="SHALL NOT" binds=term.party.program
       subject=term.durability-coeffect raises=diag.durability.capability-missing}
A program relying on the [durability coeffect][term.durability-coeffect] SHALL NOT commit on a target lacking the required non-volatile storage, atomic-write, digest, or 256-bit authenticated sealing capability (preventing silent key export or suite downgrade).
:::

:::add{key=rule.mbs.handle-whole-atomic kind=rule parent=sec.representation.durability keyword=SHALL binds=term.party.implementation
       subject=term.blob-store}
A Freestanding implementation providing [Modular Blob Storage][term.blob-store] SHALL address records strictly by opaque store-issued handles (with no path namespace), read and write records whole with atomic crash-consistent commit semantics, and keep index entries secret-free so index scans require no unseal.
:::

:::add{key=rule.mbs.sealed-fixed-slots kind=rule parent=sec.representation.durability keyword=SHALL binds=term.party.implementation
       subject=term.blob-store}
A Freestanding implementation providing [Modular Blob Storage][term.blob-store] SHALL provision fixed-size slot tables with zero heap allocation (reporting exhaustion as an error) and seal every persisted record at rest using 256-bit authenticated encryption rooted in device-bound key custody, releasing plaintext only into an authorized secure [memory region][term.region] after authentication succeeds.
:::

:::add{key=rule.nss.ledger-and-segments kind=rule parent=sec.representation.durability keyword=SHALL binds=term.party.implementation
       subject=term.namespace-ledger}
A Freestanding implementation providing [Namespace Storage][term.namespace-ledger] SHALL represent namespace state strictly as the fold of a hash-chained append-only ledger of `(old, new)` [Modular Blob Storage][term.blob-store] records (never a persistent mutable metadata tree), checkpointing subtrees into sealed segments swapped via one atomic root record and bounded in RAM by a provisioned hot set with zero heap allocation.
:::
