(** * ClefSpec.Phg.ObligationElisionSoundness: Non-Vacuous SMT Discharge, Signed RangeBounds & Per-Kind Site-Mask Non-Aliasing

    Formal invariants backing:
      - [Fidelity.PHG/PhgBehavioralStores.fs] ([PhgSmtEmitter], signed [0x100] [AuxBits] flag)
      - [clef/src/Compiler/BehavioralLowering.fs] & [BoundaryChecker.fs] ([RangeBounds] signedness)
      - [Alex/src/Alex/SmtElisionGate.fs] & [Composer/src/Core/ProofDispatch.fs]
        ([isDecidableModeledObligation], per-kind [DivisorSiteMask]/[ArrayBoundsSiteMask]/[RangeSiteMask])

    Zero axioms. Verified via [rocqchk -norec -o] through [build.ps1].
*)

From Stdlib Require Import Arith Bool List Lia ZArith.
Import ListNotations.

Module ObligationElisionSoundness.

(* ============================================================================ *)
(* 1. Obligation Kinds, Decidable Modeling & Non-Vacuous Promotion              *)
(* ============================================================================ *)

Inductive OblKind : Type :=
| OKDivisorNonZero
| OKArrayIndexBounds
| OKRangeBounds
| OKBitwiseBounds
| OKRealRangeBounds
| OKMatchExhaustive
| OKRegionLifetime.

Definition obl_kind_eqb (a b : OblKind) : bool :=
  match a, b with
  | OKDivisorNonZero, OKDivisorNonZero => true
  | OKArrayIndexBounds, OKArrayIndexBounds => true
  | OKRangeBounds, OKRangeBounds => true
  | OKBitwiseBounds, OKBitwiseBounds => true
  | OKRealRangeBounds, OKRealRangeBounds => true
  | OKMatchExhaustive, OKMatchExhaustive => true
  | OKRegionLifetime, OKRegionLifetime => true
  | _, _ => false
  end.

Lemma obl_kind_eqb_refl : forall k, obl_kind_eqb k k = true.
Proof. destruct k; reflexivity. Qed.

Lemma obl_kind_eqb_eq : forall a b, obl_kind_eqb a b = true <-> a = b.
Proof.
  destruct a, b; split; intro H; try reflexivity; try discriminate; try inversion H.
Qed.

Inductive SmtVerdict : Type :=
| VUnsat
| VSat
| VUnknown.

(** Option A verdict disposition:
    - [ActElideGuard]: decidably modeled [unsat] -> safe to elide runtime guard.
    - [ActTrapFrontend]: decidably modeled [sat] -> hard compile-time error [CCS8350].
    - [ActRetainGuard]: [unknown] or unmodeled obligation -> retain runtime [cf.assert]. *)
Inductive VerdictAction : Type :=
| ActElideGuard
| ActTrapFrontend
| ActRetainGuard.

(** Only obligations whose negated safety condition is faithfully encoded in
    [PhgSmtEmitter] are eligible for SMT-backed guard elision or front-end [sat] trapping. *)
Definition is_decidable_modeled (k : OblKind) : bool :=
  match k with
  | OKDivisorNonZero => true
  | OKArrayIndexBounds => true
  | OKRangeBounds => true
  | OKBitwiseBounds => true
  | OKRealRangeBounds => true
  | OKMatchExhaustive => false
  | OKRegionLifetime => false
  end.

Definition classify_verdict (k : OblKind) (v : SmtVerdict) : VerdictAction :=
  if is_decidable_modeled k then
    match v with
    | VUnsat => ActElideGuard
    | VSat => ActTrapFrontend
    | VUnknown => ActRetainGuard
    end
  else ActRetainGuard.

Definition promote_to_elided (k : OblKind) (v : SmtVerdict) : bool :=
  match classify_verdict k v with
  | ActElideGuard => true
  | ActTrapFrontend | ActRetainGuard => false
  end.

Theorem unmodeled_always_retains_guard :
  forall k v,
    is_decidable_modeled k = false ->
    classify_verdict k v = ActRetainGuard.
Proof.
  intros k v H. unfold classify_verdict. rewrite H. reflexivity.
Qed.

Theorem modeled_sat_traps_frontend :
  forall k,
    is_decidable_modeled k = true ->
    classify_verdict k VSat = ActTrapFrontend.
Proof.
  intros k H. unfold classify_verdict. rewrite H. reflexivity.
Qed.

Theorem only_unsat_elides_guard :
  forall k v,
    classify_verdict k v = ActElideGuard <->
    is_decidable_modeled k = true /\ v = VUnsat.
Proof.
  intros k v. unfold classify_verdict.
  destruct (is_decidable_modeled k) eqn:Hm; destruct v;
    split; intro H; try discriminate; try reflexivity;
    try (destruct H as [H1 H2]; discriminate);
    try (split; reflexivity).
Qed.

Theorem sat_never_reaches_codegen_guard :
  forall k,
    is_decidable_modeled k = true ->
    classify_verdict k VSat <> ActRetainGuard /\
    classify_verdict k VSat <> ActElideGuard.
Proof.
  intros k H. rewrite modeled_sat_traps_frontend by exact H.
  split; discriminate.
Qed.

Theorem unmodeled_never_promoted :
  forall k v,
    is_decidable_modeled k = false ->
    promote_to_elided k v = false.
Proof.
  intros k v H. unfold promote_to_elided.
  rewrite unmodeled_always_retains_guard by exact H. reflexivity.
Qed.

Theorem non_unsat_never_promoted :
  forall k v,
    v <> VUnsat ->
    promote_to_elided k v = false.
Proof.
  intros k v H. unfold promote_to_elided, classify_verdict.
  destruct (is_decidable_modeled k); destruct v;
    try reflexivity; exfalso; apply H; reflexivity.
Qed.

(* ============================================================================ *)
(* 2. Signed vs Unsigned RangeBounds AuxBits (0x100 Flag) & Containment         *)
(* ============================================================================ *)

Definition encode_range_aux (bits : nat) (signed : bool) : nat :=
  bits + if signed then 256 else 0.

Definition decode_range_bits (aux : nat) : nat :=
  aux mod 256.

Definition decode_range_signed (aux : nat) : bool :=
  Nat.leb 256 aux.

Theorem range_aux_roundtrip :
  forall bits signed,
    bits < 256 ->
    decode_range_bits (encode_range_aux bits signed) = bits /\
    decode_range_signed (encode_range_aux bits signed) = signed.
Proof.
  intros bits signed Hlt.
  unfold encode_range_aux, decode_range_bits, decode_range_signed.
  destruct signed.
  - split.
    + replace (bits + 256) with (bits + 1 * 256) by lia.
      rewrite Nat.Div0.mod_add.
      apply Nat.mod_small. exact Hlt.
    + apply Nat.leb_le. lia.
  - rewrite Nat.add_0_r. split.
    + apply Nat.mod_small. exact Hlt.
    + apply Nat.leb_gt. lia.
Qed.

Definition range_min (bits : nat) (signed : bool) : Z :=
  if signed then
    match bits with
    | 0 => 0%Z
    | S b' => (- Z.pow 2 (Z.of_nat b'))%Z
    end
  else 0%Z.

Definition range_max (bits : nat) (signed : bool) : Z :=
  if signed then
    match bits with
    | 0 => 0%Z
    | S b' => (Z.pow 2 (Z.of_nat b') - 1)%Z
    end
  else (Z.pow 2 (Z.of_nat bits) - 1)%Z.

Definition range_fits_b (lo hi : Z) (bits : nat) (signed : bool) : bool :=
  Z.leb (range_min bits signed) lo && Z.leb hi (range_max bits signed).

Theorem range_fits_b_sound :
  forall lo hi bits signed x,
    range_fits_b lo hi bits signed = true ->
    (lo <= x <= hi)%Z ->
    (range_min bits signed <= x <= range_max bits signed)%Z.
Proof.
  intros lo hi bits signed x Hfit [Hlo Hhi].
  unfold range_fits_b in Hfit.
  apply andb_prop in Hfit. destruct Hfit as [H1 H2].
  apply Z.leb_le in H1. apply Z.leb_le in H2. lia.
Qed.

Theorem signed_unsigned_range_distinguished :
  range_fits_b 0 200 8 false = true /\
  range_fits_b 0 200 8 true = false /\
  range_fits_b (-100) 100 8 true = true /\
  range_fits_b (-100) 100 8 false = false.
Proof.
  repeat split; reflexivity.
Qed.

(* ============================================================================ *)
(* 3. Per-Kind Site-Mask Disjointness & Non-Aliasing                            *)
(* ============================================================================ *)

Record SiteMasks : Type := mkSiteMasks {
  sm_div : nat -> bool;
  sm_arr : nat -> bool;
  sm_rng : nat -> bool;
  sm_bit : nat -> bool;
  sm_real : nat -> bool
}.

Definition empty_site_masks : SiteMasks :=
  mkSiteMasks (fun _ => false) (fun _ => false) (fun _ => false) (fun _ => false) (fun _ => false).

Definition is_site_kind_discharged (m : SiteMasks) (site : nat) (k : OblKind) : bool :=
  match k with
  | OKDivisorNonZero => sm_div m site
  | OKArrayIndexBounds => sm_arr m site
  | OKRangeBounds => sm_rng m site
  | OKBitwiseBounds => sm_bit m site
  | OKRealRangeBounds => sm_real m site
  | OKMatchExhaustive => false
  | OKRegionLifetime => false
  end.

Definition record_site_discharged (m : SiteMasks) (site : nat) (k : OblKind) (v : SmtVerdict) : SiteMasks :=
  if promote_to_elided k v then
    match k with
    | OKDivisorNonZero =>
        mkSiteMasks (fun s => if Nat.eqb s site then true else sm_div m s) (sm_arr m) (sm_rng m) (sm_bit m) (sm_real m)
    | OKArrayIndexBounds =>
        mkSiteMasks (sm_div m) (fun s => if Nat.eqb s site then true else sm_arr m s) (sm_rng m) (sm_bit m) (sm_real m)
    | OKRangeBounds =>
        mkSiteMasks (sm_div m) (sm_arr m) (fun s => if Nat.eqb s site then true else sm_rng m s) (sm_bit m) (sm_real m)
    | OKBitwiseBounds =>
        mkSiteMasks (sm_div m) (sm_arr m) (sm_rng m) (fun s => if Nat.eqb s site then true else sm_bit m s) (sm_real m)
    | OKRealRangeBounds =>
        mkSiteMasks (sm_div m) (sm_arr m) (sm_rng m) (sm_bit m) (fun s => if Nat.eqb s site then true else sm_real m s)
    | OKMatchExhaustive | OKRegionLifetime => m
    end
  else m.

Theorem site_mask_non_aliasing :
  forall m site k1 k2 v s,
    k1 <> k2 ->
    is_site_kind_discharged (record_site_discharged m site k1 v) s k2 =
    is_site_kind_discharged m s k2.
Proof.
  intros m site k1 k2 v s Hneq.
  unfold record_site_discharged, promote_to_elided, classify_verdict.
  destruct k1, v, k2; simpl; try reflexivity; exfalso; apply Hneq; reflexivity.
Qed.

Theorem site_mask_records_matching_kind :
  forall m site k,
    is_decidable_modeled k = true ->
    is_site_kind_discharged (record_site_discharged m site k VUnsat) site k = true.
Proof.
  intros m site k Hmod.
  destruct k; simpl in *; try discriminate; rewrite Nat.eqb_refl; reflexivity.
Qed.

Theorem site_mask_unmodeled_noop :
  forall m site k v s k',
    is_decidable_modeled k = false ->
    is_site_kind_discharged (record_site_discharged m site k v) s k' =
    is_site_kind_discharged m s k'.
Proof.
  intros m site k v s k' Hnot.
  unfold record_site_discharged.
  rewrite unmodeled_never_promoted by exact Hnot.
  reflexivity.
Qed.

(* ============================================================================ *)
(* 4. Pure NTU Width-Purity, Ptr Retirement & Range-Driven Unsigned Soundness   *)
(* ============================================================================ *)

Inductive SourceSurfaceForm : Type :=
  | SFInt
  | SFFloat
  | SFNonNumeric
  | SFNormativeFfi   (* CHandle, FnPtr, ReadOnlyView, Mmio *)
  | SFWidthNamedType (* byte, sbyte, int8..uint64, uint, float32, single, double, nativeint, unativeint *)
  | SFWidthSuffix    (* y, uy, s, us, u, l, L, ul, UL, n, un, f, F *)
  | SFRetiredPtr.    (* Ptr, NativePtr, nativeptr, voidptr, &&x *)

Inductive SurfaceAdmission : Type :=
  | AdmitOk
  | RejectWidthType    (* CCS8706 *)
  | RejectWidthSuffix  (* CCS8018 *)
  | RejectRetiredPtr.  (* CCS8209 *)

Definition check_source_surface (sf : SourceSurfaceForm) : SurfaceAdmission :=
  match sf with
  | SFInt | SFFloat | SFNonNumeric | SFNormativeFfi => AdmitOk
  | SFWidthNamedType => RejectWidthType
  | SFWidthSuffix => RejectWidthSuffix
  | SFRetiredPtr => RejectRetiredPtr
  end.

Theorem ntu_surface_soundness :
  check_source_surface SFWidthNamedType = RejectWidthType /\
  check_source_surface SFWidthSuffix = RejectWidthSuffix /\
  check_source_surface SFRetiredPtr = RejectRetiredPtr /\
  check_source_surface SFInt = AdmitOk /\
  check_source_surface SFFloat = AdmitOk /\
  check_source_surface SFNormativeFfi = AdmitOk.
Proof.
  repeat split; reflexivity.
Qed.

(** Two's-complement 64-bit unsigned view of a signed 64-bit integer `x`. *)
Definition u64_view (x : Z) : Z :=
  if (x <? 0)%Z then (x + 18446744073709551616)%Z else x.

(** When both operands have provably non-negative ranges [0, 2^63-1], unsigned
    comparison (`arith.cmpi ult`) is identically equivalent to signed comparison (`slt`). *)
Theorem range_nonneg_cmp_equiv :
  forall x y : Z,
    (0 <= x)%Z -> (0 <= y)%Z ->
    (Z.ltb (u64_view x) (u64_view y) = Z.ltb x y).
Proof.
  intros x y Hx Hy.
  unfold u64_view.
  destruct (Z.ltb_spec x 0); [lia|].
  destruct (Z.ltb_spec y 0); [lia|].
  reflexivity.
Qed.

(** Counterexample proving that checking only ONE operand non-negative (`lUns || rUns`)
    is unsound: signed `-5 < 0`, yet `u64_view (-5) > u64_view 0`. *)
Theorem range_cmp_one_sided_unsound_witness :
  (Z.ltb (-5) 0 = true) /\
  (Z.ltb (u64_view (-5)) (u64_view 0) = false).
Proof.
  split; reflexivity.
Qed.

(** Bitwise mask range tightening (`SaturationPasses.fs`):
    for ANY signed integer `x` and ANY non-negative mask `m >= 0`,
    `0 <= Z.land x m <= m`. *)
Theorem bitand_nonneg_mask_bounds :
  forall x m : Z,
    (0 <= m)%Z ->
    (0 <= Z.land x m <= m)%Z.
Proof.
  intros x m Hm.
  split.
  - rewrite Z.land_nonneg. right. exact Hm.
  - assert (Hdiff : (0 <= Z.ldiff m x)%Z).
    { rewrite Z.ldiff_nonneg. left. exact Hm. }
    assert (Hdisj : Z.land (Z.land x m) (Z.ldiff m x) = 0%Z).
    { apply Z.bits_inj_0. intro n.
      rewrite !Z.land_spec, Z.ldiff_spec.
      destruct (Z.testbit x n), (Z.testbit m n); reflexivity. }
    assert (Hxor : Z.lxor (Z.land x m) (Z.ldiff m x) = m).
    { apply Z.bits_inj. intro n.
      rewrite Z.lxor_spec, Z.land_spec, Z.ldiff_spec.
      destruct (Z.testbit x n), (Z.testbit m n); reflexivity. }
    pose proof (Z.add_nocarry_lxor (Z.land x m) (Z.ldiff m x) Hdisj) as Hadd.
    rewrite Hxor in Hadd.
    lia.
Qed.

End ObligationElisionSoundness.
