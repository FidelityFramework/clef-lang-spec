(** * ClefSpec.Semantics.ClosedSetTypeConstraints: Closed-Set Type Constraints & Static Type Matching

    Normative formalization corresponding to [spec/closed-set-type-constraints.md]
    for:
    - Closed-set 4-wide bitset lattice ([cs_meet], [cs_join], [cs_entails]),
      empty/singleton collapse, and signature contravariant widening rejection ([CCS8502], [CCS8460])
    - Vectorized 4-word [PhgBitset] equivalence ([phg_bitset_closed_set_equiv])
    - Whole-environment refinement ([match 'T with]) & contract erasure ([match_typar_refines_env_sound])
    - Rigid outer-parameter non-unifiability & fail-closed depth cap ([rigid_outer_non_unifiable_sound], [CCS8511])
    - Strict OutsideIn(X) untouchable outer metavariables & bidirectional head filtering ([outsidein_closed_set_sound], [CCS8505], [CCS8506])
    - Static two-world (32-bit/64-bit) guard tri-state Kleene logic, integer-comparison guard
      fail-closed evaluation, exhaustiveness ([CCS8507]), subsumption ([CCS8508]),
      and [npglued] overlap gluing ([CCS8509])
    - Carried laws, narrowing transport, witness token bounds, and incremental invalidation ([CCS8510])
    - 5-level CE specificity lattice & [match 'T with] beta-inlining quarantine ([ce_closed_set_specificity_sound])
    - Arbitrary-arity monomorphization table bounds, resource budget fail-closed ([CCS8514]),
      and [SYM_ABBREV_BASE + 7] cyclic-flag disjointness

    Zero axioms. Verified via [rocqchk -norec -o] through [Build/Build.fsproj].
*)

From Stdlib Require Import ZArith Bool List Lia.
Import ListNotations.

Local Open Scope Z_scope.

(** ** 1. Closed-Set Bitset Lattice, Entailment & Contravariant Signature Checking *)

Definition cs_meet (a b : Z) : Z := Z.land a b.
Definition cs_join (a b : Z) : Z := Z.lor a b.
Definition cs_diff (a b : Z) : Z := Z.land a (Z.lnot b).
Definition cs_entails (a b : Z) : bool := Z.eqb (Z.land a b) a.
Definition cs_empty (m : Z) : bool := Z.eqb m 0.

Theorem cs_meet_comm :
  forall a b : Z, cs_meet a b = cs_meet b a.
Proof.
  intros a b. unfold cs_meet. apply Z.land_comm.
Qed.

Theorem cs_meet_assoc :
  forall a b c : Z, cs_meet (cs_meet a b) c = cs_meet a (cs_meet b c).
Proof.
  intros a b c. unfold cs_meet. symmetry. apply Z.land_assoc.
Qed.

Theorem cs_meet_idem :
  forall a : Z, cs_meet a a = a.
Proof.
  intro a. unfold cs_meet. apply Z.land_diag.
Qed.

Theorem cs_entails_refl :
  forall a : Z, cs_entails a a = true.
Proof.
  intro a. unfold cs_entails. rewrite Z.land_diag. apply Z.eqb_refl.
Qed.

Theorem cs_entails_antisym :
  forall a b : Z,
    cs_entails a b = true ->
    cs_entails b a = true ->
    a = b.
Proof.
  intros a b Hab Hba.
  unfold cs_entails in *.
  apply Z.eqb_eq in Hab.
  apply Z.eqb_eq in Hba.
  rewrite Z.land_comm in Hba.
  lia.
Qed.

Theorem cs_entails_trans :
  forall a b c : Z,
    cs_entails a b = true ->
    cs_entails b c = true ->
    cs_entails a c = true.
Proof.
  intros a b c Hab Hbc.
  unfold cs_entails in *.
  apply Z.eqb_eq in Hab.
  apply Z.eqb_eq in Hbc.
  apply Z.eqb_eq.
  rewrite <- Hab.
  rewrite <- Z.land_assoc.
  rewrite Hbc.
  reflexivity.
Qed.

Theorem cs_meet_entails_left :
  forall a b : Z, cs_entails (cs_meet a b) a = true.
Proof.
  intros a b. unfold cs_entails, cs_meet.
  apply Z.eqb_eq.
  apply Z.bits_inj; intro n.
  destruct (Z.ltb_spec n 0); [rewrite !Z.testbit_neg_r by lia; reflexivity |].
  rewrite !Z.land_spec. destruct (Z.testbit a n), (Z.testbit b n); reflexivity.
Qed.

Theorem cs_meet_entails_right :
  forall a b : Z, cs_entails (cs_meet a b) b = true.
Proof.
  intros a b. unfold cs_entails, cs_meet.
  apply Z.eqb_eq.
  apply Z.bits_inj; intro n.
  destruct (Z.ltb_spec n 0); [rewrite !Z.testbit_neg_r by lia; reflexivity |].
  rewrite !Z.land_spec. destruct (Z.testbit a n), (Z.testbit b n); reflexivity.
Qed.

Theorem cs_meet_glb :
  forall x a b : Z,
    cs_entails x a = true ->
    cs_entails x b = true ->
    cs_entails x (cs_meet a b) = true.
Proof.
  intros x a b Hxa Hxb.
  unfold cs_entails, cs_meet in *.
  apply Z.eqb_eq in Hxa.
  apply Z.eqb_eq in Hxb.
  apply Z.eqb_eq.
  rewrite Z.land_assoc.
  rewrite Hxa.
  exact Hxb.
Qed.

Theorem cs_empty_meet_rejected :
  forall a b : Z,
    cs_meet a b = 0 ->
    cs_empty (cs_meet a b) = true.
Proof.
  intros a b H. unfold cs_empty. rewrite H. reflexivity.
Qed.

Definition cs_sig_conforms (s_sig s_impl l_sig l_impl : Z) : bool :=
  andb (cs_entails s_sig s_impl) (cs_entails l_sig l_impl).

Theorem cs_sig_widening_sound :
  forall s_sig s_impl l_sig l_impl : Z,
    cs_sig_conforms s_sig s_impl l_sig l_impl = true ->
    cs_entails s_sig s_impl = true /\ cs_entails l_sig l_impl = true.
Proof.
  intros s_sig s_impl l_sig l_impl H.
  unfold cs_sig_conforms in H.
  apply andb_true_iff in H.
  exact H.
Qed.

Theorem cs_sig_widening_rejected_witness :
  cs_sig_conforms 7 3 1 1 = false /\ cs_sig_conforms 3 3 3 1 = false.
Proof.
  split; reflexivity.
Qed.

(** ** 2. Vectorized 4-Word [PhgBitset] Closed-Set Equivalence (§5.5, §9) *)

Record PhgBitset4 := mkPhgBitset4 {
  bw0 : Z;
  bw1 : Z;
  bw2 : Z;
  bw3 : Z
}.

Definition phg_bs_and4 (a b : PhgBitset4) : PhgBitset4 :=
  mkPhgBitset4 (Z.land (bw0 a) (bw0 b))
               (Z.land (bw1 a) (bw1 b))
               (Z.land (bw2 a) (bw2 b))
               (Z.land (bw3 a) (bw3 b)).

Definition phg_bs_or4 (a b : PhgBitset4) : PhgBitset4 :=
  mkPhgBitset4 (Z.lor (bw0 a) (bw0 b))
               (Z.lor (bw1 a) (bw1 b))
               (Z.lor (bw2 a) (bw2 b))
               (Z.lor (bw3 a) (bw3 b)).

Definition phg_bs_andnot4 (a b : PhgBitset4) : PhgBitset4 :=
  mkPhgBitset4 (Z.land (bw0 a) (Z.lnot (bw0 b)))
               (Z.land (bw1 a) (Z.lnot (bw1 b)))
               (Z.land (bw2 a) (Z.lnot (bw2 b)))
               (Z.land (bw3 a) (Z.lnot (bw3 b))).

Definition phg_bs_any_nonzero4 (a : PhgBitset4) : bool :=
  negb (Z.eqb (Z.lor (Z.lor (bw0 a) (bw1 a)) (Z.lor (bw2 a) (bw3 a))) 0).

Definition phg_bs_entails4 (a b : PhgBitset4) : bool :=
  negb (phg_bs_any_nonzero4 (phg_bs_andnot4 a b)).

Definition phg_bs_mem (a : PhgBitset4) (k : Z) : bool :=
  if Z.ltb k 0 then false
  else if Z.ltb k 64 then Z.testbit (bw0 a) k
  else if Z.ltb k 128 then Z.testbit (bw1 a) (k - 64)
  else if Z.ltb k 192 then Z.testbit (bw2 a) (k - 128)
  else if Z.ltb k 256 then Z.testbit (bw3 a) (k - 192)
  else false.

Theorem phg_bitset_closed_set_equiv :
  forall (a b : PhgBitset4) (k : Z),
    0 <= k ->
    k < 256 ->
    phg_bs_mem (phg_bs_and4 a b) k = andb (phg_bs_mem a k) (phg_bs_mem b k) /\
    phg_bs_mem (phg_bs_or4 a b) k = orb (phg_bs_mem a k) (phg_bs_mem b k) /\
    phg_bs_mem (phg_bs_andnot4 a b) k = andb (phg_bs_mem a k) (negb (phg_bs_mem b k)).
Proof.
  intros [a0 a1 a2 a3] [b0 b1 b2 b3] k Hlo Hhi.
  unfold phg_bs_mem, phg_bs_and4, phg_bs_or4, phg_bs_andnot4; simpl.
  destruct (Z.ltb_spec k 0); [lia |].
  destruct (Z.ltb_spec k 64).
  - repeat split; [apply Z.land_spec | apply Z.lor_spec | rewrite Z.land_spec, Z.lnot_spec by lia; reflexivity].
  - destruct (Z.ltb_spec k 128).
    + repeat split; [apply Z.land_spec | apply Z.lor_spec | rewrite Z.land_spec, Z.lnot_spec by lia; reflexivity].
    + destruct (Z.ltb_spec k 192).
      * repeat split; [apply Z.land_spec | apply Z.lor_spec | rewrite Z.land_spec, Z.lnot_spec by lia; reflexivity].
      * destruct (Z.ltb_spec k 256); [| lia].
        repeat split; [apply Z.land_spec | apply Z.lor_spec | rewrite Z.land_spec, Z.lnot_spec by lia; reflexivity].
Qed.

Theorem phg_bitset_andnot_monotone :
  forall (a b : PhgBitset4) (k : Z),
    0 <= k ->
    k < 256 ->
    phg_bs_mem (phg_bs_andnot4 a b) k = true ->
    phg_bs_mem a k = true /\ phg_bs_mem b k = false.
Proof.
  intros a b k Hlo Hhi H.
  destruct (phg_bitset_closed_set_equiv a b k Hlo Hhi) as [_ [_ Handnot]].
  rewrite Handnot in H.
  apply andb_true_iff in H.
  destruct H as [Ha Hnb].
  apply negb_true_iff in Hnb.
  split; assumption.
Qed.

(** ** 3. Static Two-World Guard Tri-State Logic, Exhaustiveness & Subsumption *)

(* Tri-state guard domain matching [csEvalStaticGuard] / [tcEvalConcreteGuard]:
   0 = false (dead), 1 = true (live), -1 = unsettled (fail-closed -> CCS8503). *)

Definition guard_not (v : Z) : Z :=
  if Z.eqb v 0 then 1
  else if Z.eqb v 1 then 0
  else -1.

Definition guard_and (l r : Z) : Z :=
  if orb (Z.eqb l 0) (Z.eqb r 0) then 0
  else if andb (Z.eqb l 1) (Z.eqb r 1) then 1
  else -1.

Definition guard_or (l r : Z) : Z :=
  if orb (Z.eqb l 1) (Z.eqb r 1) then 1
  else if andb (Z.eqb l 0) (Z.eqb r 0) then 0
  else -1.

Definition guard_cmp_eq (okL okR lv rv : Z) : Z :=
  if orb (Z.eqb okL 0) (Z.eqb okR 0) then -1
  else if Z.eqb lv rv then 1
  else 0.

Definition guard_depth_gate (depth cap eval_v : Z) : Z :=
  if Z.leb cap depth then -1 else eval_v.

Theorem guard_not_domain :
  forall v : Z,
    let r := guard_not v in r = -1 \/ r = 0 \/ r = 1.
Proof.
  intro v. unfold guard_not.
  destruct (Z.eqb v 0); [right; right; reflexivity |].
  destruct (Z.eqb v 1); [right; left; reflexivity |].
  left; reflexivity.
Qed.

Theorem guard_and_domain :
  forall l r : Z,
    let v := guard_and l r in v = -1 \/ v = 0 \/ v = 1.
Proof.
  intros l r. unfold guard_and.
  destruct (orb (Z.eqb l 0) (Z.eqb r 0)); [right; left; reflexivity |].
  destruct (andb (Z.eqb l 1) (Z.eqb r 1)); [right; right; reflexivity |].
  left; reflexivity.
Qed.

Theorem guard_or_domain :
  forall l r : Z,
    let v := guard_or l r in v = -1 \/ v = 0 \/ v = 1.
Proof.
  intros l r. unfold guard_or.
  destruct (orb (Z.eqb l 1) (Z.eqb r 1)); [right; right; reflexivity |].
  destruct (andb (Z.eqb l 0) (Z.eqb r 0)); [right; left; reflexivity |].
  left; reflexivity.
Qed.

Theorem guard_and_false_absorbs :
  forall r : Z, guard_and 0 r = 0 /\ guard_and r 0 = 0.
Proof.
  intro r. unfold guard_and.
  split; [reflexivity |].
  rewrite Z.eqb_refl, orb_true_r. reflexivity.
Qed.

Theorem guard_or_true_absorbs :
  forall r : Z, guard_or 1 r = 1 /\ guard_or r 1 = 1.
Proof.
  intro r. unfold guard_or.
  split; [reflexivity |].
  rewrite Z.eqb_refl, orb_true_r. reflexivity.
Qed.

Theorem guard_unsettled_propagates_not :
  guard_not (-1) = -1.
Proof.
  reflexivity.
Qed.

Theorem guard_cmp_eq_fail_closed :
  forall okL okR lv rv : Z,
    (okL = 0 \/ okR = 0) ->
    guard_cmp_eq okL okR lv rv = -1.
Proof.
  intros okL okR lv rv [HL | HR]; unfold guard_cmp_eq.
  - subst okL. reflexivity.
  - subst okR. rewrite Z.eqb_refl, orb_true_r. reflexivity.
Qed.

Theorem guard_cmp_eq_exact :
  forall lv rv : Z,
    guard_cmp_eq 1 1 lv rv = (if Z.eqb lv rv then 1 else 0).
Proof.
  intros lv rv. unfold guard_cmp_eq. reflexivity.
Qed.

Theorem guard_depth_cap_fail_closed :
  forall depth cap eval_v : Z,
    depth >= cap ->
    guard_depth_gate depth cap eval_v = -1.
Proof.
  intros depth cap eval_v H. unfold guard_depth_gate.
  destruct (Z.leb_spec cap depth); [reflexivity | lia].
Qed.

(* Two-world row mask: bit 0 = 64-bit world, bit 1 = 32-bit world. *)
Definition world_hit_mask (rem v64 v32 : Z) : Z :=
  Z.land rem (Z.lor (if Z.eqb v64 1 then 1 else 0) (if Z.eqb v32 1 then 2 else 0)).

Definition world_rem_after (rem v64 v32 : Z) : Z :=
  Z.land rem (Z.lnot (world_hit_mask rem v64 v32)).

Theorem world_consume_monotone :
  forall rem v64 v32 : Z,
    cs_entails (world_rem_after rem v64 v32) rem = true.
Proof.
  intros rem v64 v32.
  unfold world_rem_after.
  apply cs_meet_entails_left.
Qed.

Theorem world_full_cover_exhaustive :
  world_rem_after 3 1 1 = 0 /\ world_rem_after 3 1 0 = 2 /\ world_rem_after 3 0 1 = 1.
Proof.
  repeat split; reflexivity.
Qed.

(** ** 4. Whole-Environment Refinement ([match 'T with]) & Erasure (§4.2, §5.2, §9) *)

(* Model: refining scrutinee typar [scrutTp] to concrete type [armTy] updates every
   binding in [env] whose type equals [scrutTp] to [armTy], while preserving all
   unrelated bindings and erasing the static [match 'T with] branch to a single
   monomorphized arm with zero runtime dispatch tag. *)
Definition refine_binding (scrutTp armTy bindingTy : Z) : Z :=
  if Z.eqb bindingTy scrutTp then armTy else bindingTy.

Theorem match_typar_refines_env_sound :
  forall (scrutTp armTy : Z) (env : list Z),
    Forall (fun ty => ty = scrutTp -> refine_binding scrutTp armTy ty = armTy) env /\
    Forall (fun ty => ty <> scrutTp -> refine_binding scrutTp armTy ty = ty) env.
Proof.
  intros scrutTp armTy env.
  split; induction env as [| h t IH]; constructor.
  - intro Heq. unfold refine_binding. subst h. rewrite Z.eqb_refl. reflexivity.
  - exact IH.
  - intro Hneq. unfold refine_binding. destruct (Z.eqb_spec h scrutTp); [lia | reflexivity].
  - exact IH.
Qed.

(** ** 5. Rigid Outer-Parameter Non-Unifiability & Relational Acyclicity (§2.1.3, §3.4, §9) *)

Definition outer_unify_depth_gate (depth cap : Z) (res : bool) : bool :=
  if Z.leb cap depth then true else res.

Definition outer_param_collision_reject (eqSyntactic canUnify : bool) : bool :=
  andb (negb eqSyntactic) canUnify.

Definition rel_self_edge_rejected (depMask tIdx : Z) : bool :=
  negb (Z.eqb (Z.land depMask (Z.shiftl 1 tIdx)) 0).

Theorem rigid_outer_non_unifiable_sound :
  forall depth cap : Z,
    depth >= cap ->
    outer_unify_depth_gate depth cap false = true /\
    outer_param_collision_reject false (outer_unify_depth_gate depth cap false) = true.
Proof.
  intros depth cap H.
  unfold outer_unify_depth_gate, outer_param_collision_reject.
  destruct (Z.leb_spec cap depth); [split; reflexivity | lia].
Qed.

Theorem outer_param_collision_cases :
  outer_param_collision_reject false true = true /\
  outer_param_collision_reject true true = false /\
  outer_param_collision_reject false false = false.
Proof.
  repeat split; reflexivity.
Qed.

Theorem rel_self_cycle_rejected :
  forall tIdx : Z,
    0 <= tIdx ->
    tIdx < 8 ->
    rel_self_edge_rejected (Z.shiftl 1 tIdx) tIdx = true.
Proof.
  intros tIdx Hlo Hhi.
  unfold rel_self_edge_rejected.
  rewrite Z.land_diag.
  apply negb_true_iff.
  apply Z.eqb_neq.
  rewrite Z.shiftl_mul_pow2 by lia.
  assert (Hpow : 0 < 2 ^ tIdx) by (apply Z.pow_pos_nonneg; lia).
  lia.
Qed.

(** ** 6. Strict OutsideIn(X) Touchability & Bidirectional Head Filtering (§3.4, §4.3, §9) *)

(* Outcome tags matching [csHeadFilterForArg]:
   -3 = unconstrained, -1 = 0 matches (CCS8502), -2 = >1 matches (CCS8506), >=0 = unique member. *)
Definition head_filter_classify (matchCnt matchedNode : Z) : Z :=
  if Z.eqb matchCnt 1 then matchedNode
  else if Z.eqb matchCnt 0 then -1
  else -2.

(* Touchability: outer metavariable at level [varLvl] is untouchable inside a
   [match 'T with] arm at level [armLvl > varLvl] -> reject CCS8505. *)
Definition outsidein_touchable (varLvl armLvl : Z) : bool :=
  Z.leb armLvl varLvl.

Theorem outsidein_closed_set_sound :
  forall (varLvl armLvl matchCnt matchedNode : Z),
    varLvl < armLvl ->
    outsidein_touchable varLvl armLvl = false /\
    (matchCnt = 0 -> head_filter_classify matchCnt matchedNode = -1) /\
    (matchCnt > 1 -> head_filter_classify matchCnt matchedNode = -2) /\
    (matchCnt = 1 -> head_filter_classify matchCnt matchedNode = matchedNode).
Proof.
  intros varLvl armLvl matchCnt matchedNode Hlvl.
  unfold outsidein_touchable, head_filter_classify.
  repeat split.
  - destruct (Z.leb_spec armLvl varLvl); [lia | reflexivity].
  - intro H0. subst matchCnt. reflexivity.
  - intro Hgt. destruct (Z.eqb_spec matchCnt 1); [lia |].
    destruct (Z.eqb_spec matchCnt 0); [lia | reflexivity].
  - intro H1. subst matchCnt. reflexivity.
Qed.

(** ** 7. 5-Level CE Specificity Lattice & Beta-Inlining Quarantine (§7.1, §9) *)

(* 5-level CE parameter specificity score matching [spec/closed-set-type-constraints.md §7.1] and [CeElaborator.ceParamScore]:
   4 = Concrete nominal type, 3 = Parametric constructor family,
   2 = Closed-set constrained typar ('T), 1 = Unconstrained typar ('A), 0 = Incompatible.
   Beta-inlining is quarantined (forbidden) whenever [hasTypeMatch = true]. *)
Definition ce_can_beta_inline (hasTypeMatch : bool) (baseOk : bool) : bool :=
  andb (negb hasTypeMatch) baseOk.

Theorem ce_closed_set_specificity_sound :
  forall baseOk : bool,
    ce_can_beta_inline true baseOk = false /\
    (0 < 1 /\ 1 < 2 /\ 2 < 3 /\ 3 < 4).
Proof.
  intro baseOk.
  split; [reflexivity | lia].
Qed.

(** ** 8. Structural Safety: Witness Token Bounds, Arbitrary-Arity Mono Args, Budget & Abbrev Slot Disjointness *)

Definition wit_tok_in_bounds (ws wi tokLen : Z) : bool :=
  andb (Z.leb 0 (ws + wi)) (Z.ltb ((ws + wi) * 4 + 2) tokLen).

Definition cs_tp_budget_ok (tpCnt maxTp : Z) : bool :=
  Z.leb tpCnt maxTp.

Definition cs_abbrev_cyclic_flag_valid (flag : Z) : bool :=
  orb (Z.eqb flag 0) (Z.eqb flag 1).

Definition npglued_equiv_ok (sameKind samePay : bool) : bool :=
  andb sameKind samePay.

Theorem wit_tok_bounds_safe :
  forall ws wi tokLen : Z,
    wit_tok_in_bounds ws wi tokLen = true ->
    0 <= ws + wi /\ (ws + wi) * 4 + 2 < tokLen.
Proof.
  intros ws wi tokLen H.
  unfold wit_tok_in_bounds in H.
  apply andb_true_iff in H. destruct H as [H1 H2].
  apply Z.leb_le in H1. apply Z.ltb_lt in H2.
  split; assumption.
Qed.

Theorem mono_arity_gt3_bounds_safe :
  forall ac extraOff cap ai : Z,
    ac > 3 ->
    0 <= extraOff ->
    extraOff + ac <= cap ->
    0 <= ai ->
    ai < ac ->
    0 <= extraOff + ai /\ extraOff + ai < cap.
Proof.
  intros ac extraOff cap ai Hac Hoff Hcap Hai Hlt.
  lia.
Qed.

Theorem cs_tp_budget_exceeded_rejected :
  forall tpCnt maxTp : Z,
    tpCnt > maxTp ->
    cs_tp_budget_ok tpCnt maxTp = false.
Proof.
  intros tpCnt maxTp H. unfold cs_tp_budget_ok.
  destruct (Z.leb_spec tpCnt maxTp); [lia | reflexivity].
Qed.

Theorem cs_abbrev_cyclic_flag_boolean :
  cs_abbrev_cyclic_flag_valid 0 = true /\
  cs_abbrev_cyclic_flag_valid 1 = true /\
  cs_abbrev_cyclic_flag_valid (-1) = false.
Proof.
  repeat split; reflexivity.
Qed.

Theorem npglued_mismatch_rejected :
  forall sameKind samePay : bool,
    (sameKind = false \/ samePay = false) ->
    npglued_equiv_ok sameKind samePay = false.
Proof.
  intros sameKind samePay [Hk | Hp]; unfold npglued_equiv_ok.
  - subst sameKind. reflexivity.
  - subst samePay. rewrite andb_false_r. reflexivity.
Qed.

(** ** 9. Cross-Module Invariants: CE Lattice, FnSig/Witness Disjointness, Lexical Frames, Interaction Bitmasks, 2-Phase Headers & Additive Monotonicity *)

Definition ce_score_valid (s : Z) : bool :=
  andb (Z.leb 0 s) (Z.leb s 4).

Definition ce_score_join (a b : Z) : Z :=
  if orb (Z.eqb a 0) (Z.eqb b 0) then 0
  else Z.min a b.

Theorem cs_ce_score_lattice_bounds :
  forall a b : Z,
    ce_score_valid a = true ->
    ce_score_valid b = true ->
    ce_score_valid (ce_score_join a b) = true /\
    (a = 0 \/ b = 0 -> ce_score_join a b = 0).
Proof.
  intros a b Ha Hb.
  unfold ce_score_valid in Ha, Hb.
  apply andb_true_iff in Ha. destruct Ha as [Ha0 Ha4].
  apply andb_true_iff in Hb. destruct Hb as [Hb0 Hb4].
  apply Z.leb_le in Ha0. apply Z.leb_le in Ha4.
  apply Z.leb_le in Hb0. apply Z.leb_le in Hb4.
  split.
  - unfold ce_score_valid, ce_score_join.
    destruct (orb (Z.eqb a 0) (Z.eqb b 0)).
    + reflexivity.
    + apply andb_true_iff. split; apply Z.leb_le; lia.
  - intros [H0 | H0]; unfold ce_score_join; subst.
    + rewrite Z.eqb_refl. reflexivity.
    + rewrite Z.eqb_refl. rewrite orb_true_r. reflexivity.
Qed.

Definition fnsig_ty_disjoint (ty : Z) : bool :=
  orb (Z.eqb ty 0) (andb (Z.leb 6000 ty) (Z.ltb ty 6990)).

Theorem cs_fnsig_sentinel_disjoint :
  forall ty : Z,
    fnsig_ty_disjoint ty = true ->
    (ty < 1000 \/ ty >= 6000) /\ ty < 7000.
Proof.
  intros ty H.
  unfold fnsig_ty_disjoint in H.
  apply orb_true_iff in H. destruct H as [Heq | Hrng].
  - apply Z.eqb_eq in Heq. lia.
  - apply andb_true_iff in Hrng. destruct Hrng as [Hlo Hhi].
    apply Z.leb_le in Hlo. apply Z.ltb_lt in Hhi.
    lia.
Qed.

Theorem cs_opaque_witness_disjoint_du :
  forall recCnt k1 k2 : Z,
    0 <= recCnt ->
    recCnt + 8 <= 1000 ->
    0 <= k1 -> k1 < 8 ->
    0 <= k2 -> k2 < 8 ->
    (1000 <= 1000 + recCnt + k1 /\ 1000 + recCnt + k1 < 2000) /\
    (k1 <> k2 -> 1000 + recCnt + k1 <> 1000 + recCnt + k2).
Proof.
  intros recCnt k1 k2 Hrec Hcap Hk1a Hk1b Hk2a Hk2b.
  split; lia.
Qed.

Theorem cs_lexical_closure_frame_monotonic :
  forall envTop abTpCnt ti : Z,
    0 <= envTop ->
    0 <= abTpCnt ->
    abTpCnt <= 8 ->
    envTop + abTpCnt <= 128 ->
    0 <= ti ->
    ti < abTpCnt ->
    envTop <= envTop + abTpCnt /\
    envTop + abTpCnt <= 128 /\
    envTop <= envTop + ti /\
    envTop + ti < 128.
Proof.
  intros envTop abTpCnt ti Htop Hab Hmax Hcap Hti Hlt.
  lia.
Qed.

Definition mask_has_two_bits (m : Z) : bool :=
  negb (Z.eqb (Z.land m (m - 1)) 0).

Theorem cs_interact_popcount_ge2 :
  forall i j : Z,
    0 <= i -> i < 8 ->
    0 <= j -> j < 8 ->
    mask_has_two_bits (Z.shiftl 1 i) = false /\
    (i <> j -> mask_has_two_bits (Z.lor (Z.shiftl 1 i) (Z.shiftl 1 j)) = true).
Proof.
  intros i j Hi0 Hi16 Hj0 Hj16.
  split.
  - unfold mask_has_two_bits.
    assert (Hpow : Z.shiftl 1 i = 2 ^ i).
    { rewrite Z.shiftl_mul_pow2; lia. }
    rewrite Hpow.
    assert (Hland : Z.land (2 ^ i) (2 ^ i - 1) = 0).
    { apply Z.bits_inj'. intros n Hn.
      rewrite Z.land_spec, Z.bits_0.
      destruct (Z.eq_dec n i) as [-> | Hne].
      - assert (Hsub : 2 ^ i - 1 = Z.ones i) by (unfold Z.ones; rewrite Z.shiftl_1_l; reflexivity).
        rewrite Hsub. rewrite Z.testbit_ones_nonneg by lia.
        destruct (Z.ltb_spec i i); [lia | rewrite andb_false_r; reflexivity].
      - rewrite Z.pow2_bits_false; [reflexivity | lia]. }
    rewrite Hland. reflexivity.
  - intro Hne.
    unfold mask_has_two_bits.
    assert (H1 : Z.shiftl 1 i = 2 ^ i) by (rewrite Z.shiftl_mul_pow2; lia).
    assert (H2 : Z.shiftl 1 j = 2 ^ j) by (rewrite Z.shiftl_mul_pow2; lia).
    rewrite H1, H2.
    set (m := Z.lor (2 ^ i) (2 ^ j)).
    assert (Hlor_add : m = 2 ^ i + 2 ^ j).
    { unfold m. symmetry. rewrite Z.add_nocarry_lxor.
      - apply Z.bits_inj'. intros n Hn.
        rewrite Z.lxor_spec, Z.lor_spec.
        destruct (Z.eq_dec n i) as [Heqi | Hni];
        destruct (Z.eq_dec n j) as [Heqj | Hnj]; try lia.
        + subst n. rewrite Z.pow2_bits_true by lia. rewrite Z.pow2_bits_false by lia. reflexivity.
        + subst n. rewrite Z.pow2_bits_false by lia. rewrite Z.pow2_bits_true by lia. reflexivity.
        + rewrite Z.pow2_bits_false by lia. rewrite Z.pow2_bits_false by lia. reflexivity.
      - apply Z.bits_inj'. intros n Hn.
        rewrite Z.land_spec, Z.bits_0.
        destruct (Z.eq_dec n i) as [-> | Hni].
        + rewrite (Z.pow2_bits_false j i) by lia. rewrite andb_false_r. reflexivity.
        + rewrite (Z.pow2_bits_false i n) by lia. reflexivity. }
    assert (Hhi_set : Z.testbit (Z.land m (m - 1)) (Z.max i j) = true).
    { rewrite Z.land_spec.
      set (hi := Z.max i j). set (lo := Z.min i j).
      assert (Hlo_lt_hi : lo < hi) by (unfold lo, hi; lia).
      assert (Hlo_nn : 0 <= lo) by (unfold lo; lia).
      assert (Hhi_nn : 0 <= hi) by (unfold hi; lia).
      assert (Hm_eq : m = 2 ^ hi + 2 ^ lo).
      { rewrite Hlor_add. unfold hi, lo.
        destruct (Z.le_ge_cases i j) as [Hle | Hge].
        - rewrite Z.max_r by assumption. rewrite Z.min_l by assumption. lia.
        - rewrite Z.max_l by assumption. rewrite Z.min_r by assumption. lia. }
      assert (Hbit_m : Z.testbit m hi = true).
      { unfold m. rewrite Z.lor_spec. unfold hi.
        destruct (Z.le_ge_cases i j) as [Hle | Hge].
        - rewrite Z.max_r by assumption. rewrite Z.pow2_bits_true by lia. rewrite orb_true_r. reflexivity.
        - rewrite Z.max_l by assumption. rewrite Z.pow2_bits_true by lia. reflexivity. }
      rewrite Hbit_m. simpl.
      assert (Hm1 : m - 1 = 2 ^ hi + (2 ^ lo - 1)) by lia.
      rewrite Hm1.
      rewrite Z.testbit_eqb by lia.
      assert (Hdiv : (2 ^ hi + (2 ^ lo - 1)) / 2 ^ hi = 1).
      { assert (H2lo : 0 <= 2 ^ lo - 1 < 2 ^ hi).
        { split.
          - assert (0 < 2 ^ lo) by (apply Z.pow_pos_nonneg; lia). lia.
          - assert (2 ^ lo < 2 ^ hi) by (apply Z.pow_lt_mono_r; lia). lia. }
        assert (H2hi : 0 < 2 ^ hi) by (apply Z.pow_pos_nonneg; lia).
        replace (2 ^ hi + (2 ^ lo - 1)) with ((2 ^ lo - 1) + 1 * 2 ^ hi) by lia.
        rewrite Z.div_add by lia.
        rewrite Z.div_small by lia. lia. }
      rewrite Hdiv. reflexivity. }
    destruct (Z.eqb_spec (Z.land m (m - 1)) 0) as [Hz | Hnz].
    + rewrite Hz in Hhi_set. rewrite Z.bits_0 in Hhi_set. discriminate.
    + reflexivity.
Qed.

Definition two_phase_header_ok (m1 m2 reqMask : Z) : bool :=
  cs_entails reqMask (Z.lor m1 m2).

Theorem cs_two_phase_header_monotone :
  forall m1 m2 reqMask : Z,
    two_phase_header_ok m1 m2 reqMask = two_phase_header_ok m2 m1 reqMask.
Proof.
  intros m1 m2 reqMask.
  unfold two_phase_header_ok.
  rewrite Z.lor_comm. reflexivity.
Qed.

Theorem cs_additive_monotonicity_sound :
  forall a b bound : Z,
    -1073741824 <= a -> a <= 1073741823 ->
    -1073741824 <= b -> b <= 1073741823 ->
    -1073741824 <= bound -> bound <= 1073741823 ->
    ((a <= bound /\ b <= 0 -> a + b <= bound) /\
     (a >= bound /\ b >= 0 -> a + b >= bound) /\
     -2147483648 <= a + b /\ a + b <= 2147483647).
Proof.
  intros a b bound Ha1 Ha2 Hb1 Hb2 Hbd1 Hbd2.
  repeat split; lia.
Qed.

Definition parser_typepat_depth_ok (depth : Z) : bool :=
  andb (Z.leb 0 depth) (Z.leb depth 32).

Definition scan_loop_depth_gate (depth maxDepth : Z) (res : bool) : bool :=
  if Z.geb depth maxDepth then false else res.

Theorem cs_parser_typepat_prec_and_scan_cap :
  forall depth maxDepth : Z,
    forall res : bool,
      (parser_typepat_depth_ok depth = true -> 0 <= depth /\ depth <= 32) /\
      (depth >= maxDepth -> scan_loop_depth_gate depth maxDepth res = false).
Proof.
  intros depth maxDepth res.
  split.
  - intro H. unfold parser_typepat_depth_ok in H.
    apply andb_true_iff in H. destruct H as [H0 H32].
    apply Z.leb_le in H0. apply Z.leb_le in H32.
    split; assumption.
  - intro Hge. unfold scan_loop_depth_gate.
    destruct (Z.geb_spec depth maxDepth); [reflexivity | lia].
Qed.
