(** * ClefSpec.SpecAudit: Consolidated Specification Theorem Audit

    Imports all normative specification proof modules under [ClefSpec] and
    re-exports their primary soundness theorems so [Build.exe proofs verify]
    verifies the entire dependency DAG and confirms zero axioms via [rocqchk -o].
*)

From Stdlib Require Import List.
Import ListNotations.
From ClefSpec Require Import AccessLattice.

Theorem spec_access_lattice_audit :
  (forall ops perm,
     accLe (traceDemand ops) perm = true ->
     Forall (fun op => opSafe op perm) ops) /\
  (forall used fromPerm toPerm,
     canConvert fromPerm toPerm = true ->
     accLe used toPerm = true ->
     accLe used fromPerm = true) /\
  (forall child,
     accLe (traceDemand [OpStore]) (projectPerm accReadOnly child) = false).
Proof.
  split.
  - exact hypergraph_access_sound.
  - split.
    + exact convert_preserves_safety.
    + exact readonly_projection_store_rejected.
Qed.
