(** * ClefSpec.Semantics.Phase4Substrates: Formal Proofs for Platform Predicates/MMIO, JavaScript Boundary, MBS/NSS/Credential Authority & Non-LLVM Target Pathways

    Zero-axiom, non-vacuous Rocq 9.1 formalization covering Phase 4 normative chapters:
    - [spec/platform-predicates.md]: 3-valued compile-time predicate evaluation
      ([PredEstablished] | [PredContradicted] | [PredPending]) over mathematical
      integers [Z] (div-by-zero yields [PredPending]), non-promotion of [PredPending],
      and static MMIO bind admission ([CCS8209] / [CCS8210]) integrated with [AccessLattice].
    - [spec/javascript-boundary.md]: Non-subsumption and forbidden direct operations on
      [JsValue] / [JsRef], 3-state absence mapping (default collapse to [None] vs explicit
      injective 3-way distinction), transitive boundary grade (grade-0 purity), and
      §8 artifact confinement (no [null]/[undefined] in interior Clef sites).
    - [spec/modular-blob-storage.md], [spec/namespace-storage.md], [spec/credential-authority.md]:
      Fixed-slot MBS capacity safety, durability coeffect capability gating, NSS hash-linked
      [(Old, New)] ledger chain verification with break-index detection, non-exportable HUK,
      and Credential Authority monotonic caveat attenuation (broadening rejected).
    - [spec/backend-lowering-architecture.md]: Target pathway artifact-class injectivity
      ([LlvmNative], [Jsir], [Gpu], [Circt]) and middle-end prohibition of [llvm.*] and
      [builtin.unrealized_conversion_cast].
*)

From Stdlib Require Import Bool Arith Lia List ZArith NArith.
Import ListNotations.
From ClefSpec.Semantics Require Import AccessLattice.

Module Phase4Substrates.

(* ============================================================================ *)
(* 1. Platform Predicates & Static MMIO (`spec/platform-predicates.md`)         *)
(* ============================================================================ *)

Inductive PredState : Type :=
  | PredEstablished
  | PredContradicted
  | PredPending.

Definition pred_is_established (s : PredState) : bool :=
  match s with
  | PredEstablished => true
  | PredContradicted | PredPending => false
  end.

Definition pred_is_contradicted (s : PredState) : bool :=
  match s with
  | PredContradicted => true
  | PredEstablished | PredPending => false
  end.

Theorem pending_neither_established_nor_contradicted :
  pred_is_established PredPending = false /\
  pred_is_contradicted PredPending = false.
Proof. split; reflexivity. Qed.

Inductive QVal : Type :=
  | QVInt (z : Z)
  | QVBool (b : bool).

Inductive QExpr : Type :=
  | QEInt (z : Z)
  | QEBool (b : bool)
  | QEVar (id : nat)
  | QEAdd (a b : QExpr)
  | QESub (a b : QExpr)
  | QEMul (a b : QExpr)
  | QEDiv (a b : QExpr)
  | QEMod (a b : QExpr)
  | QEEq  (a b : QExpr)
  | QELt  (a b : QExpr)
  | QELe  (a b : QExpr)
  | QEAnd (a b : QExpr)
  | QEOr  (a b : QExpr)
  | QENot (a : QExpr)
  | QEIf  (c t e : QExpr).

Fixpoint eval_qexpr (env : nat -> option QVal) (e : QExpr) : option QVal :=
  match e with
  | QEInt z => Some (QVInt z)
  | QEBool b => Some (QVBool b)
  | QEVar id => env id
  | QEAdd a b =>
      match eval_qexpr env a, eval_qexpr env b with
      | Some (QVInt x), Some (QVInt y) => Some (QVInt (x + y)%Z)
      | _, _ => None
      end
  | QESub a b =>
      match eval_qexpr env a, eval_qexpr env b with
      | Some (QVInt x), Some (QVInt y) => Some (QVInt (x - y)%Z)
      | _, _ => None
      end
  | QEMul a b =>
      match eval_qexpr env a, eval_qexpr env b with
      | Some (QVInt x), Some (QVInt y) => Some (QVInt (x * y)%Z)
      | _, _ => None
      end
  | QEDiv a b =>
      match eval_qexpr env a, eval_qexpr env b with
      | Some (QVInt x), Some (QVInt y) =>
          if Z.eqb y 0%Z then None else Some (QVInt (Z.quot x y))
      | _, _ => None
      end
  | QEMod a b =>
      match eval_qexpr env a, eval_qexpr env b with
      | Some (QVInt x), Some (QVInt y) =>
          if Z.eqb y 0%Z then None else Some (QVInt (Z.rem x y))
      | _, _ => None
      end
  | QEEq a b =>
      match eval_qexpr env a, eval_qexpr env b with
      | Some (QVInt x), Some (QVInt y) => Some (QVBool (Z.eqb x y))
      | Some (QVBool x), Some (QVBool y) => Some (QVBool (Bool.eqb x y))
      | _, _ => None
      end
  | QELt a b =>
      match eval_qexpr env a, eval_qexpr env b with
      | Some (QVInt x), Some (QVInt y) => Some (QVBool (Z.ltb x y))
      | _, _ => None
      end
  | QELe a b =>
      match eval_qexpr env a, eval_qexpr env b with
      | Some (QVInt x), Some (QVInt y) => Some (QVBool (Z.leb x y))
      | _, _ => None
      end
  | QEAnd a b =>
      match eval_qexpr env a, eval_qexpr env b with
      | Some (QVBool x), Some (QVBool y) => Some (QVBool (x && y))
      | _, _ => None
      end
  | QEOr a b =>
      match eval_qexpr env a, eval_qexpr env b with
      | Some (QVBool x), Some (QVBool y) => Some (QVBool (x || y))
      | _, _ => None
      end
  | QENot a =>
      match eval_qexpr env a with
      | Some (QVBool x) => Some (QVBool (negb x))
      | _ => None
      end
  | QEIf c t e =>
      match eval_qexpr env c with
      | Some (QVBool true) => eval_qexpr env t
      | Some (QVBool false) => eval_qexpr env e
      | _ => None
      end
  end.

Definition eval_predicate (env : nat -> option QVal) (e : QExpr) : PredState :=
  match eval_qexpr env e with
  | Some (QVBool true) => PredEstablished
  | Some (QVBool false) => PredContradicted
  | _ => PredPending
  end.

Theorem div_by_zero_is_none :
  forall env a,
    eval_qexpr env (QEDiv a (QEInt 0%Z)) = None.
Proof.
  intros env a. simpl.
  destruct (eval_qexpr env a) as [[x|b]|]; reflexivity.
Qed.

Theorem div_by_zero_predicate_pending :
  forall env a c,
    eval_predicate env (QEEq (QEDiv a (QEInt 0%Z)) c) = PredPending.
Proof.
  intros env a c. unfold eval_predicate. simpl.
  destruct (eval_qexpr env a) as [[x|b]|]; reflexivity.
Qed.

Theorem type_error_eq_is_pending :
  forall env z b,
    eval_predicate env (QEEq (QEInt z) (QEBool b)) = PredPending.
Proof.
  intros env z b. reflexivity.
Qed.

Inductive MmioBindResult : Type :=
  | MmioAdmitted
  | MmioMalformed_CCS8209
  | MmioEvidenceMissing_CCS8210.

Record MmioBindRequest : Type := mkMmioBindRequest {
  mbr_decl_well_formed : bool;
  mbr_region_size      : nat;
  mbr_reg_offset       : nat;
  mbr_width_bytes      : nat;
  mbr_grant_perm       : AccessMask;
  mbr_requested_demand : AccessMask;
  mbr_pred_state       : PredState
}.

Definition valid_mmio_width (w : nat) : bool :=
  Nat.eqb w 1 || Nat.eqb w 2 || Nat.eqb w 4.

Definition check_mmio_bind (req : MmioBindRequest) : MmioBindResult :=
  if negb (mbr_decl_well_formed req) then
    MmioMalformed_CCS8209
  else if negb (pred_is_established (mbr_pred_state req)) then
    MmioEvidenceMissing_CCS8210
  else if negb (valid_mmio_width (mbr_width_bytes req)) then
    MmioEvidenceMissing_CCS8210
  else if negb (Nat.eqb (Nat.modulo (mbr_reg_offset req) (mbr_width_bytes req)) 0) then
    MmioEvidenceMissing_CCS8210
  else if negb (Nat.leb (mbr_reg_offset req + mbr_width_bytes req) (mbr_region_size req)) then
    MmioEvidenceMissing_CCS8210
  else if negb (accLe (mbr_requested_demand req) (mbr_grant_perm req)) then
    MmioEvidenceMissing_CCS8210
  else
    MmioAdmitted.

Theorem mmio_bind_requires_established_and_bounds :
  forall req,
    check_mmio_bind req = MmioAdmitted ->
    mbr_decl_well_formed req = true /\
    mbr_pred_state req = PredEstablished /\
    mbr_reg_offset req + mbr_width_bytes req <= mbr_region_size req /\
    accLe (mbr_requested_demand req) (mbr_grant_perm req) = true.
Proof.
  intros req H. unfold check_mmio_bind in H.
  destruct (mbr_decl_well_formed req) eqn:Hwf; [| discriminate].
  destruct (mbr_pred_state req) eqn:Hpred; simpl in H; try discriminate.
  destruct (valid_mmio_width (mbr_width_bytes req)) eqn:Hw; simpl in H; [| discriminate].
  destruct (Nat.eqb (mbr_reg_offset req mod mbr_width_bytes req) 0) eqn:Hal; simpl in H; [| discriminate].
  destruct (Nat.leb (mbr_reg_offset req + mbr_width_bytes req) (mbr_region_size req)) eqn:Hbnd; simpl in H; [| discriminate].
  destruct (accLe (mbr_requested_demand req) (mbr_grant_perm req)) eqn:Hacc; simpl in H; [| discriminate].
  repeat split; try reflexivity.
  apply Nat.leb_le. exact Hbnd.
Qed.

Theorem mmio_pending_always_rejected :
  forall req,
    mbr_decl_well_formed req = true ->
    mbr_pred_state req = PredPending ->
    check_mmio_bind req = MmioEvidenceMissing_CCS8210.
Proof.
  intros req Hwf Hpred. unfold check_mmio_bind.
  rewrite Hwf, Hpred. reflexivity.
Qed.

(* ============================================================================ *)
(* 2. JavaScript Boundary & Artifact Confinement (`spec/javascript-boundary.md`)*)
(* ============================================================================ *)

Inductive JsSurfaceType : Type :=
  | JSTNative
  | JSTJsValue
  | JSTJsRef.

(** Foreign types have NO subtyping/subsumption with native types or each other. *)
Definition js_subsumption_allowed (src dst : JsSurfaceType) : bool :=
  match src, dst with
  | JSTNative, JSTNative => true
  | JSTJsValue, JSTJsValue => true
  | JSTJsRef, JSTJsRef => true
  | _, _ => false
  end.

Definition js_direct_op_allowed (t : JsSurfaceType) : bool :=
  match t with
  | JSTNative => true
  | JSTJsValue | JSTJsRef => false
  end.

Theorem js_no_implicit_subsumption :
  js_subsumption_allowed JSTJsValue JSTNative = false /\
  js_subsumption_allowed JSTJsRef JSTNative = false /\
  js_subsumption_allowed JSTJsValue JSTJsRef = false /\
  js_subsumption_allowed JSTNative JSTJsValue = false.
Proof. repeat split; reflexivity. Qed.

Theorem js_foreign_forbids_direct_ops :
  js_direct_op_allowed JSTJsValue = false /\
  js_direct_op_allowed JSTJsRef = false.
Proof. split; reflexivity. Qed.

(** 3-state absence model: absent property, undefined, null. *)
Inductive JsAbsence : Type :=
  | JsAbsent
  | JsUndefined
  | JsNull.

Inductive JsExplicitAbsence : Type :=
  | ExpAbsent
  | ExpUndefined
  | ExpNull.

Definition collapse_absence_default (a : JsAbsence) : option unit :=
  match a with
  | JsAbsent | JsUndefined | JsNull => None
  end.

Definition preserve_absence_explicit (a : JsAbsence) : JsExplicitAbsence :=
  match a with
  | JsAbsent => ExpAbsent
  | JsUndefined => ExpUndefined
  | JsNull => ExpNull
  end.

Theorem default_absence_collapses_to_none :
  forall a, collapse_absence_default a = None.
Proof. intros []; reflexivity. Qed.

Theorem explicit_absence_injective :
  forall a1 a2,
    preserve_absence_explicit a1 = preserve_absence_explicit a2 -> a1 = a2.
Proof. intros [] [] H; try reflexivity; discriminate. Qed.

(** Transitive boundary grade coeffect (0 = pure Clef, >= 1 = foreign contact). *)
Definition boundary_grade_join (g1 g2 : nat) : nat := Nat.max g1 g2.

Theorem boundary_grade_zero_transitive :
  forall g1 g2,
    boundary_grade_join g1 g2 = 0 -> g1 = 0 /\ g2 = 0.
Proof.
  intros g1 g2 H. unfold boundary_grade_join in H. lia.
Qed.

Theorem boundary_grade_propagates_contact :
  forall g1 g2,
    g1 >= 1 \/ g2 >= 1 -> boundary_grade_join g1 g2 >= 1.
Proof.
  intros g1 g2 H. unfold boundary_grade_join. lia.
Qed.

(** §8 Artifact Confinement: null/undefined permitted only at boundary or proved option erasure. *)
Inductive JsEmitSite : Type :=
  | SiteInteriorClef
  | SiteDeclaredBoundaryIn
  | SiteDeclaredBoundaryOut
  | SiteProvedOptionErasure.

Definition js_null_undef_permitted (site : JsEmitSite) : bool :=
  match site with
  | SiteInteriorClef => false
  | SiteDeclaredBoundaryIn | SiteDeclaredBoundaryOut | SiteProvedOptionErasure => true
  end.

Theorem interior_clef_forbids_null_undefined :
  js_null_undef_permitted SiteInteriorClef = false.
Proof. reflexivity. Qed.

(* ============================================================================ *)
(* 3. MBS, NSS & Credential Authority (`modular-blob-storage.md` / `namespace-storage.md` / `credential-authority.md`) *)
(* ============================================================================ *)

(** MBS fixed-slot envelope: zero heap allocation, bounded slots. *)
Record MbsEnvelope : Type := mkMbsEnvelope {
  mbs_capacity : nat;
  mbs_used     : nat
}.

Definition mbs_put_slot (env : MbsEnvelope) : option MbsEnvelope :=
  if Nat.ltb (mbs_used env) (mbs_capacity env) then
    Some (mkMbsEnvelope (mbs_capacity env) (S (mbs_used env)))
  else
    None.

Theorem mbs_put_never_exceeds_capacity :
  forall env env',
    mbs_used env <= mbs_capacity env ->
    mbs_put_slot env = Some env' ->
    mbs_used env' <= mbs_capacity env' /\ mbs_capacity env' = mbs_capacity env.
Proof.
  intros env env' Hle Hput. unfold mbs_put_slot in Hput.
  destruct (Nat.ltb (mbs_used env) (mbs_capacity env)) eqn:Hlt; [| discriminate].
  injection Hput as <-. simpl.
  apply Nat.ltb_lt in Hlt. lia.
Qed.

Theorem mbs_full_returns_error :
  forall env,
    mbs_used env >= mbs_capacity env ->
    mbs_put_slot env = None.
Proof.
  intros env Hge. unfold mbs_put_slot.
  destruct (Nat.ltb (mbs_used env) (mbs_capacity env)) eqn:Hlt.
  - apply Nat.ltb_lt in Hlt. lia.
  - reflexivity.
Qed.

(** Durability coeffect capability gating (`spec/modular-blob-storage.md` §7). *)
Record TargetDurabilityCaps : Type := mkTargetDurabilityCaps {
  cap_non_volatile : bool;
  cap_atomic_write : bool;
  cap_sealed_at_rest : bool
}.

Definition durability_coeffect_admitted (caps : TargetDurabilityCaps) : bool :=
  cap_non_volatile caps && cap_atomic_write caps && cap_sealed_at_rest caps.

Theorem missing_sealing_fails_durability_gate :
  forall nv aw,
    durability_coeffect_admitted (mkTargetDurabilityCaps nv aw false) = false.
Proof.
  intros [] []; reflexivity.
Qed.

(** NSS hash-linked `(Old, New)` ChangeEntry ledger (`spec/namespace-storage.md` §3). *)
Record NssEntry : Type := mkNssEntry {
  nss_prev_digest : N;
  nss_old_val     : N;
  nss_new_val     : N;
  nss_digest      : N
}.

Definition compute_nss_digest (prev oldv newv : N) : N :=
  N.lxor (N.add (N.mul prev 31%N) (N.mul oldv 131%N)) (N.add newv 17%N).

Fixpoint verify_nss_chain_from (expected_prev : N) (idx : nat) (entries : list NssEntry) : option nat :=
  match entries with
  | [] => None
  | e :: rest =>
      if N.eqb (nss_prev_digest e) expected_prev &&
         N.eqb (nss_digest e) (compute_nss_digest (nss_prev_digest e) (nss_old_val e) (nss_new_val e))
      then verify_nss_chain_from (nss_digest e) (S idx) rest
      else Some idx
  end.

Definition nss_append_entry (tip_digest oldv newv : N) : NssEntry :=
  mkNssEntry tip_digest oldv newv (compute_nss_digest tip_digest oldv newv).

Theorem nss_single_valid_append_verifies :
  forall tip oldv newv,
    verify_nss_chain_from tip 0 [nss_append_entry tip oldv newv] = None.
Proof.
  intros tip oldv newv. unfold verify_nss_chain_from, nss_append_entry. simpl.
  rewrite N.eqb_refl, N.eqb_refl. reflexivity.
Qed.

Theorem nss_tampered_head_detected_at_zero :
  forall tip e rest,
    nss_digest e <> compute_nss_digest (nss_prev_digest e) (nss_old_val e) (nss_new_val e) ->
    verify_nss_chain_from tip 0 (e :: rest) = Some 0.
Proof.
  intros tip e rest Hneq. simpl.
  destruct (N.eqb (nss_prev_digest e) tip); [| reflexivity].
  destruct (N.eqb (nss_digest e) (compute_nss_digest (nss_prev_digest e) (nss_old_val e) (nss_new_val e))) eqn:Heq.
  - apply N.eqb_eq in Heq. contradiction.
  - reflexivity.
Qed.

(** Credential Authority: non-exportable HUK & monotonic caveat attenuation (`spec/credential-authority.md`). *)
Definition huk_export_allowed : bool := false.

Record CredCapability : Type := mkCredCapability {
  cc_scope_mask : N;
  cc_max_epoch  : nat;
  cc_delegable  : bool
}.

Definition is_scope_subset (sub sup : N) : bool :=
  N.eqb (N.land sub sup) sub.

Definition attenuate_capability (parent : CredCapability) (req_scope : N) (req_epoch : nat) (req_delegable : bool) : option CredCapability :=
  if negb (cc_delegable parent) then None
  else if negb (is_scope_subset req_scope (cc_scope_mask parent)) then None
  else if negb (Nat.leb req_epoch (cc_max_epoch parent)) then None
  else Some (mkCredCapability req_scope req_epoch req_delegable).

Theorem attenuate_is_monotonic :
  forall parent rs re rd child,
    attenuate_capability parent rs re rd = Some child ->
    is_scope_subset (cc_scope_mask child) (cc_scope_mask parent) = true /\
    cc_max_epoch child <= cc_max_epoch parent /\
    cc_delegable parent = true.
Proof.
  intros parent rs re rd child H. unfold attenuate_capability in H.
  destruct (cc_delegable parent) eqn:Hdel; [| discriminate].
  destruct (is_scope_subset rs (cc_scope_mask parent)) eqn:Hsub; [| discriminate].
  destruct (Nat.leb re (cc_max_epoch parent)) eqn:Hep; [| discriminate].
  injection H as <-. simpl.
  repeat split; try assumption; try reflexivity.
  apply Nat.leb_le. exact Hep.
Qed.

Theorem attenuate_rejects_broadening_epoch :
  forall parent rs re rd,
    re > cc_max_epoch parent ->
    attenuate_capability parent rs re rd = None.
Proof.
  intros parent rs re rd Hgt. unfold attenuate_capability.
  destruct (cc_delegable parent); [| reflexivity].
  destruct (is_scope_subset rs (cc_scope_mask parent)); [| reflexivity].
  destruct (Nat.leb re (cc_max_epoch parent)) eqn:Hep.
  - apply Nat.leb_le in Hep. lia.
  - reflexivity.
Qed.

(* ============================================================================ *)
(* 4. Non-LLVM Target Pathways (`spec/backend-lowering-architecture.md`)        *)
(* ============================================================================ *)

Inductive TargetPathway : Type :=
  | TP_LlvmNative
  | TP_Jsir
  | TP_Gpu
  | TP_Circt.

Inductive ArtifactClass : Type :=
  | AC_NativeBinary
  | AC_JavaScriptModule
  | AC_GpuKernelModule
  | AC_HardwareBitstream.

Definition artifact_class_of (p : TargetPathway) : ArtifactClass :=
  match p with
  | TP_LlvmNative => AC_NativeBinary
  | TP_Jsir       => AC_JavaScriptModule
  | TP_Gpu        => AC_GpuKernelModule
  | TP_Circt      => AC_HardwareBitstream
  end.

Theorem artifact_class_injective :
  forall p1 p2,
    artifact_class_of p1 = artifact_class_of p2 -> p1 = p2.
Proof.
  intros [] [] H; try reflexivity; discriminate.
Qed.

Inductive DialectFamily : Type :=
  | DF_Func
  | DF_Scf
  | DF_Arith
  | DF_Memref
  | DF_Index
  | DF_Llvm
  | DF_UnrealizedCast.

Definition middle_end_dialect_admitted (d : DialectFamily) : bool :=
  match d with
  | DF_Func | DF_Scf | DF_Arith | DF_Memref | DF_Index => true
  | DF_Llvm | DF_UnrealizedCast => false
  end.

Theorem middle_end_forbids_llvm_and_casts :
  middle_end_dialect_admitted DF_Llvm = false /\
  middle_end_dialect_admitted DF_UnrealizedCast = false.
Proof. split; reflexivity. Qed.

End Phase4Substrates.
