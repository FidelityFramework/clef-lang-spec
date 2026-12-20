---
title: "Credential Authority"
weight: 466
category: Representation
status: normative
---

The **Credential Authority** issues, derives, holds and delegates on-device credential material. [Modular Blob Storage](modular-blob-storage.md) (MBS) persists that material as sealed blobs.

> **Profile**  This chapter belongs to the **Freestanding Substrate** profile ([Conformance §7](conformance.md#7-profiles)). Its requirements bind implementations that claim that profile.

## 1. Purpose and Position

The Credential Authority is a device-resident root of trust. It shall generate and derive credential material on the device, retain the roots in device custody and issue bounded derived credentials only to trusted companion devices. The target's key custody service shall hold the device-bound key.

The authority shall use the algorithm and key-operation contracts of Fidelity.Cryptography. Hardware providers bind through Fidelity.Platform. Evidence for the selected implementation and target shall cover algorithm conformance, secret independence and resource behavior.

NOTE  [Fidelity.Cryptography](https://github.com/FidelityFramework/Fidelity.Cryptography) describes the algorithm and key-operation interfaces.

## 2. The PKI Object Model

MBS shall store the following PKI objects in sealed form.

- **Key objects** — a keypair or public key with an explicit algorithm, parameter set and encoding revision, with a usage class (signing, key-encapsulation, identity) and an authorized custody policy (§3).
- **Certificate objects** — X.509 certificates and chains (root → intermediate → leaf), with the delegation fields (§4) for subject binding, `notAfter`, key-usage and extended-key-usage.
- **Verifiable-credential objects** — W3C Verifiable Credentials and the Decentralized Identifiers (DIDs) they bind, for the self-sovereign lane (§6).
- **Requests** — CSRs and issuance requests the authority evaluates against its policy.

## 3. HUK-Rooted Derivation

The supported operations of the hardware-unique key (HUK) and the application's policy determine whether a derived working key may enter software memory or shall remain represented by an opaque handle. A certificate hierarchy establishes issuance authority. Secret-key derivation shall use a separately specified KDF and purpose context. Each algorithm retains its own key-generation procedure.

- **Root custody.** The HUK shall remain in non-exportable device custody. Other private keys shall use the declared protected-handle or secure-region policy, with MBS sealing where persistence is required.
- **Purpose-bound derivation.** The approved derivation profile shall bind child material to its parent and intended use. The issuance hierarchy authenticates subordinate credentials independently of whether their private keys were derived or generated separately.
- **Derivation evidence.** First-party Clef derivation and a hardware derivation service have separate evidence requirements. The selected path shall preserve the root's custody policy and document any software-accessible child material.
- **Device separation.** The authority holding the roots shall be physically separate from the mobile or desktop device it serves. Only derived material may cross to that device under §4.

## 4. Bounded Delegation — Two Lanes by Relying Party

Each credential issued to a trusted companion device shall have an expiry, a purpose and a target binding. The relying party determines the form of the credential.

- **Lane A — attenuated capability token** (Fidelity-native devices). The token carrying the derived key shall encode its expiry, scope and target binding as self-describing caveats that the relying party can verify offline. A holder may further restrict the token and shall not broaden its authority.
- **Lane B — short-lived X.509 certificate** (PKI relying parties). The certificate for the derived key shall express the expiry in `notAfter`, constrain purpose through key usage and extended key usage, and bind the target through the subject field.

NOTE  Lane A supports disconnected operation. Lane B serves PKI, directory services and classified interoperability formats (NATO, STANAG and SKL).

## 5. Lifecycle

The authority shall provide signed provenance for each stage of the following credential lifecycle.

entropy → generation (multi-person ceremony on the console authority) → derivation/issuance → expiration/rotation → destruction.

## 6. The Two-Device Realization

The two-device realization separates root custody from presentation of delegated credentials.

- The **console authority** shall hold the roots, conduct multi-person ceremonies and issue credentials for classified interoperability. An air-gapped custody profile shall use a separate gateway for digital ceremony transport. A console directly terminating an ephemeral network is temporarily connected and shall use the networked threat model.
- The **wallet or holder** shall hold and present delegated credentials over its channels and operate in the self-sovereign lane using DIDs and Verifiable Credentials.

EXAMPLE  A touchscreen console issues credentials to a pocket device for use by a key service and a secure-chat client.

## 7. Relationship to Other Features

The authority shall persist each object in sealed fixed-slot [Modular Blob Storage](modular-blob-storage.md). Roots and unsealed material shall reside only in the secure region ([Memory Regions](memory-regions.md)). Only derived material may cross the device boundary (§3).

NOTE  Fidelity.Cryptography defines the algorithm contracts and verification requirements. WireGuard ceremony channels cover short-lived delegation transport and persistent overlay responsibilities. Merkle Tree Certificates define the library boundary for proof operations and offline trust updates.
