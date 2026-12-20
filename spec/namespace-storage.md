---
title: "Namespace Storage"
weight: 467
category: Representation
status: normative
---

This chapter defines **Namespace Storage (NSS)**, which adds names, paths and history to [Modular Blob Storage](modular-blob-storage.md). A target's instantiation is documented with that target.

> **Profile**: This chapter belongs to the **Freestanding Substrate** profile ([Conformance §7](conformance.md)). Its requirements bind an implementation that claims that profile; an implementation that delegates namespace persistence to a hosting environment does not claim the profile, and these requirements do not apply to it.

## 1. Overview

Namespace state is the fold of an append-only, hash-linked ledger of
change entries. Each mutation shall append an entry. The implementation
shall derive the current tree from this history and shall not maintain a
mutable metadata tree.

Checkpoints consist of compressed, sealed segments stored as ordinary
[MBS records](modular-blob-storage.md). A constrained target shall bound
the resident subset of the namespace in RAM and store the remaining
metadata in sealed segments.

**NOTE** [Storage on Metal](/docs/internals/hardware/storage-on-metal/#the-ledger-above-it)
describes the relation between the namespace ledger and the record store.

## 2. The Ledger

The ledger is an append-only sequence of **change entries**. Each entry is written whole as an MBS record and records one namespace transition as an *(old, new)* pair:

```clef
type ChangeEntry = {
    Prev    : Digest              // hash of the preceding entry; the chain
    Old     : NameBinding option  // None for a create
    New     : NameBinding option  // None for a remove
    Epoch   : Epoch               // creation epoch, monotone
}

type NameBinding = {
    Parent  : NodeId              // the containing directory node
    Name    : Name                // the binding's name within it
    Target  : Handle<Blob>        // the MBS handle the name resolves to, or a directory node
    Attrs   : Attrs               // fixed, non-secret attributes
}
```

The *(old, new)* pair derives every transition kind without an operation vocabulary: a create carries only `New`, a remove only `Old`, an update both, and a rename both with differing `Parent`/`Name`. A consumer that folds entries in order reconstructs the namespace at any prefix; a consumer that folds to the end holds the current namespace.

Each entry carries the digest of its predecessor. This chain makes the ledger tamper-evident. During replay, the fold checks the chain and reports the position of any break. A deployment may specify a signing policy for entries or checkpoints. The chain applies independently of that policy.

Ledger entries are whole MBS records, atomic under MBS §9, item 3 and sealed at rest under item 4. Each append either becomes retrievable or leaves the ledger's tail unchanged. An append does not rewrite earlier entries in place.

## 3. Segments

The ledger is **checkpointed** to bound replay. A **segment** is the fold of a ledger prefix over one subtree, serialized, compressed, sealed, and written as an ordinary MBS record. A segment carries a small **segment index** mapping names to offsets within it, so resolving one name reads at most one segment and decompresses at most one frame.

```clef
Nss.checkpoint : Nss -> SubtreeId -> Handle<Segment>   // fold, compress, seal, store
Nss.resolve    : Nss -> Path -> NameBinding option     // hot set, then segments, then ledger tail
```

The **root record** binds the whole: it names the current segment set and the ledger position they checkpoint. Advancing a checkpoint writes the new segment, then swaps the root record — one whole-record MBS write, atomic per the substrate — after which the checkpointed ledger prefix is dead and its slots may be evicted. A crash before the swap leaves the prior root intact with a longer replay; a crash after leaves the new root with a shorter one. No state between the two is observable.

Compression precedes sealing. Both are specified per target, subject to the verification requirements in §9, item 10 and the [MBS provider requirements](modular-blob-storage.md#52-custody-and-providers). The segment index carries no secret material, so segment selection requires no unseal.

## 4. Resolution and the Hot Set

A resolving target holds a bounded **hot set**: the root record, open bindings, and recently resolved entries, in a RAM region sized at provision time. Resolution consults the hot set, then the segment indexes, then replays the ledger tail past the checkpoint. Every stage is bounded: the hot set by provision, a segment read by one record, the tail by compaction policy. Resolution requires no heap. The implementation shall report exhaustion of provisioned segment slots (§9, item 8).

The namespace grows at run time by appending entries and adding segments within the target's declared slot budget.

## 5. The Durability Coeffect, Extended

NSS extends the durability coeffect of MBS §7 with two components carried the same way on the [Program Hypergraph](program-hypergraph.md):

- **chained** — the value's history is hash-linked; replay is verifiable, and truncation is detectable.
- **replayable** — the current state is the deterministic fold of the ledger; state at any checkpoint boundary is recoverable by construction.

CCS/Baker analyzes these components and settles the declared digest, codec,
checkpoint and capability requirements on the PHG. Alex witnesses the settled
operations; Composer's backend realizes them for the selected target.
Point-in-time recovery, replication, and audit consume the same two components.

## 7. Server-Scale Continuity (informative)

At cluster scale the ledger is the metadata event stream peers subscribe to and replay from a position; segments are compressed metadata chunks resident in bulk blob storage; the root record is the store's superblock; custody uses a metadata-store keyring. A target's storage-service instantiation is documented with that target.

## 8. Relationship to Other Features

- [Modular Blob Storage](modular-blob-storage.md) — the substrate. Ledger entries, segments, and the root record are MBS records; NSS adds no second persistence mechanism.
- [Memory Regions](memory-regions.md) — the hot set is a bounded RAM region with its own access kind; sealed media carry none.
- [Closure Representation](closure-representation.md) — the lifetime lattice places the hot set at program lifetime; the ledger and segments extend persistence past the process as MBS does.
- [Credential Authority](credential-authority.md) — where entries or checkpoints are signed, the credentials and their custody are that chapter's subject.

## 9. Normative Requirements

1. **Ledger-first.** Namespace state SHALL be the fold of an append-only ledger of change entries; an NSS instance SHALL NOT maintain a mutable metadata tree as the persistent representation.
2. **Whole entries as records.** Each change entry SHALL be written whole as an MBS record, inheriting the substrate's atomicity and sealing.
3. **(Old, new) form.** Each entry SHALL carry the prior and new bindings as an *(old, new)* pair from which the transition kind is derived; NSS SHALL NOT persist an operation vocabulary in place of the pair.
4. **Hash chain.** Each entry SHALL carry the digest of its predecessor; a fold SHALL verify the chain and SHALL report a break's position.
5. **Segments are records.** A checkpoint SHALL serialize, compress, then seal a subtree fold into one or more MBS records carrying a secret-free index; resolving one name SHALL read at most one segment past the hot set and ledger tail.
6. **Atomic root.** The current segment set and checkpoint position SHALL be bound by a root record whose replacement is a single whole-record write; no intermediate checkpoint state SHALL be observable.
7. **Bounded resolution.** The hot set SHALL be a RAM region of provisioned size; resolution SHALL be bounded by the hot set, the segment indexes, and a compaction-bounded ledger tail; NSS SHALL NOT allocate on a heap.
8. **Provisioned envelope.** Segment and ledger slots SHALL be fixed at provision time on this profile; exhaustion SHALL be a reported error.
9. **Coeffect carriage.** The chained and replayable components SHALL be carried on the PHG with the durability coeffect and committed at target binding; a target lacking a digest primitive or a sealing capability SHALL be a capability failure.
10. **Verifiable transforms.** Where the codec or digest is realized as code, the PHG SHALL carry its proof obligations. For a hardware realization, the target description SHALL record the device assumptions, conformance evidence, resource constraints and cost of verification.
