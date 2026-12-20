---
title: "Modular Blob Storage"
weight: 465
category: Representation
status: normative
---

This chapter defines **Modular Blob Storage (MBS)**. A target's instantiation is documented with that target.

**EXAMPLE** The EK-RA6M5 instantiation is the *Credential Store*.

> **Profile**: This chapter belongs to the **Freestanding Substrate** profile ([Conformance §7](conformance.md)). Its requirements bind an implementation that claims that profile; an implementation that delegates persistence to a hosting environment does not claim the profile, and these requirements do not apply to it.

## 1. Overview

A Modular Blob Storage (MBS) record persists across program runs and
power cycles at a known location under an access policy. A record may
contain several parts. The implementation shall address, read and write
the sealed record as a unit.

MBS supplies opaque handles and an index. [Namespace Storage](namespace-storage.md)
defines naming and paths above that interface. A freestanding target
without a heap may use MBS directly.

The [Program Hypergraph](program-hypergraph.md) carries the requirements
for persistence after power loss, atomic writes and sealing at rest
as a durability coeffect. Target binding shall establish these properties
as specified in §7 and §9.

**NOTE** [Storage on Metal](/docs/internals/hardware/storage-on-metal/#the-sealed-floor)
describes freestanding storage.

## 2. The Stored Unit

A single MBS instance holds records of one shape, written `MBS<'Record>`. An instance is provisioned for that shape, so its slot sizes and index attributes are known ahead of time; this is the extent of the shape's role, and no type discipline operates over stored objects at run time.

A record is written and read whole. The target shall implement that operation with a durable commit protocol. A completed write makes the new record retrievable, while an interrupted write leaves the previous committed state retrievable. Copy-on-write slots or another target-supported atomic mechanism can satisfy this requirement. The API's record granularity alone does not make flash writes atomic. A reader reaches a slot only through a handle the store issues on a completed write.

A record may be composed of sub-parts. The index addresses whole records. Storage granularity underneath may be per-sub-part.

**EXAMPLE** A Credential Store identity record comprises a signing keypair, a KEM keypair, a certificate chain and attributes.

## 3. Addressing

The address of a record is an opaque, stable **handle**.

```clef
type Handle<'Record>    // opaque; issued by put, consumed by get; not caller-computable
```

`put` issues a handle on a completed write; `get` resolves it to a record. A handle is a token the store defines, so the address space is closed by construction.

A record may carry a human-readable **label** among its index attributes (§4). A label is queried by `find`; it is not an address, need not be unique, and may be absent. The handle remains the sole address.

## 4. The Index

MBS keeps one **index entry** per record, holding the handle and a set of non-secret attributes fixed at provision time. The index makes a record selectable without unsealing it.

**EXAMPLE** The Credential Store attributes include an optional label, a usage class and a creation epoch.

```clef
Mbs.list : MBS<'R> -> Handle<'R> array                        // every present handle
Mbs.find : MBS<'R> -> (IndexEntry -> bool) -> Handle<'R> array // scan the index by attribute
```

`find` is a linear scan of the fixed index against a caller predicate — bounded by the slot count, reading no blob. It selects records by label, usage, or age. Richer directory and metadata query belong to a filesystem layer above MBS.

## 5. Sealing

Every crossing of the store boundary passes through a **seal**: a record is sealed on `put` and unsealed on `get`, under a key rooted in the target's device-bound custody. The persisted blob is ciphertext; the plaintext record exists only transiently in a secure region after an unseal.

A target may place sealed blobs in bulk storage without confidentiality protection from the medium itself. The seal shall authenticate the record and its binding to the store. The target shall separately state its freshness and rollback guarantees. Valid older ciphertext remains replayable unless trusted state distinguishes it from the current record. Encryption also leaves deletion and availability concerns to the storage design.

```clef
Mbs.put   : MBS<'R> -> 'R -> Handle<'R>       // seal, write whole, return the handle
Mbs.get   : MBS<'R> -> Handle<'R> -> 'R       // read whole, unseal into a secure region
Mbs.evict : MBS<'R> -> Handle<'R> -> unit     // remove the blob and its index entry
```

### 5.1 Symmetric authenticated encryption

The seal SHALL use authenticated encryption with a 256-bit symmetric key. The selected suite fixes nonce and tag lengths, associated-data encoding and usage limits, and requires a durable nonce-allocation and recovery contract. Plaintext is released to the caller only after authentication succeeds.

Post-quantum KEMs and signatures serve key establishment and credential authentication. They complement the symmetric seal even when an accelerator supports them. The [Credential Authority](credential-authority.md) owns their use in issuance and delegation.

### 5.2 Custody and providers

The root of sealing-key custody is device-bound and non-exportable. The selected provider may operate through a protected key handle, or the target may authorize a documented derivation route to a software-accessible working key. A software cipher cannot directly consume a hardware key that the CPU cannot read. Export and derivation permissions shall be stated separately from AES availability.

Fidelity.Cryptography owns the sealing operation contract. Fidelity.Platform supplies hardware capabilities and bindings. Hardware acceleration is an admitted implementation choice with explicit device assumptions, conformance evidence and resource constraints. Software implementations carry their own arithmetic, secret-handling and lowering obligations. The target selects a provider satisfying the same suite and custody policy, as described in the Fidelity.Cryptography provider contract.

MBS owns persistent nonce reservations and record commits. Provider substitution preserves the record format and does not reset nonce state. Unsupported custody or operations produce a capability failure rather than a silent key export or suite downgrade.

## 6. Allocation

An MBS instance is a fixed set of slots, sized at provision time. Its footprint is a program-lifetime fact, placed in static storage (the program-lifetime point of the [lifetime lattice](closure-representation.md#33-escape-analysis)); the working set of an unsealed record is placed in a bounded secure region. Neither the store nor the seal path allocates on a heap, which admits MBS on a freestanding target.

If `put` encounters no free slot of the record's class, the store shall report an error (§9, item 5).

## 7. The Durability Coeffect

MBS is the storage-facing form of a **durability coeffect** on the PHG, with three components:

- **survives-power-loss** — the storage outlives the process; the value is placed in non-volatile storage.
- **atomic-write** — the value is written whole; no partial-write state is observable.
- **sealed** — the value crosses the medium as authenticated ciphertext under the declared key-custody policy.

CCS/Baker analyzes and settles the durability coeffect alongside region, width
and representation facts in the PHG, using the declared non-volatile medium,
atomic-write primitive and sealing capability. Alex witnesses those settled
contracts; Composer's backend realizes them. A target lacking required
non-volatile storage or sealing capability produces a source-owned capability
diagnostic before commitment.

## 8. Relationship to Other Features

- [Memory Regions](memory-regions.md) — the sealed medium, the index, and the secure working region are distinct regions with distinct access kinds; MBS storage is placed by region and lifetime.
- [Closure Representation](closure-representation.md) — the lifetime lattice's program-lifetime point places the store's own structure; MBS extends persistence one rung further, to lifetimes that outlive the process.
- [Credential Authority](credential-authority.md) — the layer that mints, derives, and delegates the credentials MBS persists.
- [Fidelity.Cryptography](https://github.com/FidelityFramework/Fidelity.Cryptography) defines sealing operations, provider contracts and verification requirements.
- [Namespace Storage](namespace-storage.md) — the layer above: names, history, and growth as an append-only ledger checkpointed into sealed segments, all stored as MBS records. Its §7 carries the server-scale generalization; MBS is the closed, fixed-slot floor beneath both.

## 9. Normative Requirements

1. **Handle addressing.** Records SHALL be addressed by opaque handles the store issues; an MBS instance SHALL NOT present a path namespace.
2. **Whole-record access.** A record SHALL be written and read whole; MBS SHALL NOT present partial (seek/append) access.
3. **Atomic write.** A `put` SHALL either complete and make the record retrievable by its handle or leave the slot unchanged; no partial-write state SHALL be observable through a handle.
4. **Sealed at rest.** A persisted record SHALL use authenticated encryption with a 256-bit symmetric key rooted in device-bound custody. Plaintext SHALL remain in authorized secure working regions and SHALL be exposed to an unseal caller only after authentication succeeds. The provider SHALL preserve the selected suite and custody policy.
5. **Fixed slots.** An MBS instance's slot set SHALL be fixed at provision time; the store SHALL NOT allocate on a heap; a full store SHALL be a reported error.
6. **Opaque handles.** A handle SHALL be a store-issued token, not a caller-computable name, path, or index.
7. **Secret-free index.** The index SHALL carry only non-secret attributes; scanning it SHALL require no unseal.
8. **Durability coeffect.** Durability, atomicity, and sealing SHALL be carried as a coeffect on the PHG and committed at target-binding; a target lacking non-volatile storage or a sealing capability SHALL be a capability failure.
9. **Nonce and recovery state.** The implementation SHALL preserve the selected suite's nonce requirements through retries, power loss and key rotation. Record publication SHALL use a target-backed durable commit protocol.
10. **Freshness.** Each target SHALL state its rollback and freshness guarantees, including the trusted state and recovery policy on which they depend. Authentication alone SHALL NOT be represented as rollback resistance.
