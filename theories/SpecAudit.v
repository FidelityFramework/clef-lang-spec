(** * ClefSpec.SpecAudit: Global Clef Workspace Proof Root & Zero-Axiom Audit Hub

    Imports every top-level verification pillar of the Clef workspace plus the
    cross-layer [WorkspaceBridge] end-to-end composition theorems. Verified with
    [rocqchk -norec -o] via [build.ps1 proofs verify] (strict 0-axiom gate).
*)

From Stdlib Require Import List.
Import ListNotations.

(* Layer 1: Relational Parsing, Layout, Incremental Repair, Clef Grammar & SIMD *)
From ClefSpec.Parsing Require Import
  VerifiedFiles ClefTree LiteralPayload
  BindingActions LocatedBinding InfixActions
  PrefixFrontier FilteredEdit RecoveryRules
  NestedExpressions OutputBounds SelectedTree PrecedenceChoice
  BindingDiagnostics TriviaEdit GuardedJoin
  BlockLayout LayoutChartEdit RawLayout RawLayoutChart
  MultilineBinding LocalBindings BindingArena SelectedScopes
  ReductionTree SelectedActions ActionYield BindingPlan
  PlanGrammar ParallelDecision PackedRows
  ChainArena TierArena GroupArena NameIndex DirectBinding
  SimdLanes ApplicationArena FSharpChain.

(* Layer 2: Compact 16-Byte Indexed Arena Plan *)
From ClefSpec.Arena Require Import ClefArenaPlan.

(* Layer 3: Program HyperGraph (PHG), Storage/CSR/FPHGIDX1/Delta, Saturation & Editor Revision Meta-Theory *)
From ClefSpec.Phg Require Import PhgInvariants PhgStorageAndDelta SaturationInvariants EditorRevision.

(* Layer 4: Normative Language Semantics *)
From ClefSpec.Semantics Require Import AccessLattice.

(* Layer 5: Farscape v2 C ABI & BAREWire Codec / Zero-Copy View Calculus *)
From ClefSpec.Boundary Require Import FarscapeBoundary BareWireCodec.

(* Cross-Layer End-to-End Composition Bridges *)
From ClefSpec.EndToEnd Require Import WorkspaceBridge.

(** Consolidated workspace sanity check verifying cross-layer end-to-end
    accessibility of every major proof pillar in one closed theorem. *)
Theorem clef_workspace_global_audit_closed :
  (forall ops perm,
    accLe (traceDemand ops) perm = true ->
    Forall (fun op => opSafe op perm) ops) /\
  (forall child,
    accLe (traceDemand [OpStore]) (projectPerm accReadOnly child) = false) /\
  (forall a1 a2,
    WorkspaceBridge.boundaryAccessToMask a1 = WorkspaceBridge.boundaryAccessToMask a2 -> a1 = a2) /\
  (forall sites s,
    In s sites ->
    (canConvert (WorkspaceBridge.cs_caller_perm s) (WorkspaceBridge.cs_target_perm s) = false \/
     accLe (traceDemand (WorkspaceBridge.cs_ops s)) (WorkspaceBridge.cs_target_perm s) = false) ->
    PhgInvariants.witness_gate (map WorkspaceBridge.lower_checked_site sites) = None) /\
  (forall env_size,
    FarscapeBoundary.check_entry_closed env_size = true <-> env_size = 0).
Proof.
  split; [exact hypergraph_access_sound |].
  split; [exact readonly_projection_store_rejected |].
  split; [exact WorkspaceBridge.boundary_access_embedding_injective |].
  split; [exact WorkspaceBridge.access_violation_triggers_fail_closed_gate |].
  exact FarscapeBoundary.entry_callback_closed.
Qed.
