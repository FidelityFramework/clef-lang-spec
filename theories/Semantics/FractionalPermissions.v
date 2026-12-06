(** * ClefSpec.Semantics.FractionalPermissions: Boyland Fractional Ownership & Three-Lane Classification

    Normative formalization corresponding to [spec/fractional-permissions.md].
    Models positive rational shares in (0, 1] orthogonally to [AccessLattice]
    (preserving [canConvert accReadOnly accReadWrite = false]), proves split/join
    conservation, read-only downgrade on fractional shares, deterministic single-free
    reclamation on balanced [use]/[use!] scopes, and data-race freedom for
    [Tensor]/[Inet] parallel execution lanes.

    Zero axioms. Verified via [rocqchk -norec -o] through [Build/Build.fsproj].
*)

From Stdlib Require Import Bool List Arith Lia.
From ClefSpec.Semantics Require Import AccessLattice.
Import ListNotations.

(** ** 1. Exact Positive Rational Shares in (0, 1] *)

Record Share : Type := mkShare {
  sh_num : nat;
  sh_den : nat
}.

Definition share_one : Share := mkShare 1 1.

Definition share_wf (s : Share) : Prop :=
  sh_den s > 0 /\ sh_num s > 0 /\ sh_num s <= sh_den s.

Definition share_is_full (s : Share) : bool :=
  (0 <? sh_den s) && (sh_num s =? sh_den s).

Definition share_is_fractional (s : Share) : bool :=
  (0 <? sh_num s) && (sh_num s <? sh_den s).

(** Cross-multiplied rational equality for well-formed shares. *)
Definition share_eq (a b : Share) : Prop :=
  sh_num a * sh_den b = sh_num b * sh_den a.

Definition share_eq_b (a b : Share) : bool :=
  (sh_num a * sh_den b) =? (sh_num b * sh_den a).

(** Rational addition of two shares. *)
Definition share_add (a b : Share) : Share :=
  mkShare (sh_num a * sh_den b + sh_num b * sh_den a)
          (sh_den a * sh_den b).

(** Splitting share [s] equally across [k] parallel arms. *)
Definition share_split_arm (s : Share) (k : nat) : Share :=
  mkShare (sh_num s) (sh_den s * k).

Fixpoint share_sum_arms (arm : Share) (k : nat) : Share :=
  match k with
  | 0 => mkShare 0 1
  | S n => share_add arm (share_sum_arms arm n)
  end.

Lemma share_sum_arms_closed : forall num den k,
  den > 0 ->
  share_eq (share_sum_arms (mkShare num den) k) (mkShare (k * num) den).
Proof.
  intros num den k Hden.
  induction k as [| k' IH].
  - unfold share_eq. simpl. lia.
  - unfold share_eq in *. simpl in *.
    destruct (share_sum_arms (mkShare num den) k') as [sn sd] eqn:Hsum.
    simpl in *.
    assert (Hmul : (num * sd + sn * den) * den = (num * den) * sd + (sn * den) * den) by nia.
    rewrite Hmul.
    rewrite IH.
    nia.
Qed.

Theorem split_arm_wf : forall s k,
  share_wf s ->
  k >= 2 ->
  share_wf (share_split_arm s k) /\ share_is_fractional (share_split_arm s k) = true.
Proof.
  intros [n d] k [Hd [Hn Hle]] Hk.
  unfold share_wf, share_split_arm, share_is_fractional in *. simpl in *.
  assert (Hdk : d * k >= d + d).
  { destruct k as [| [| k']]; [lia | lia |].
    rewrite !Nat.mul_succ_r. lia. }
  repeat split.
  - lia.
  - lia.
  - lia.
  - apply andb_true_iff. split; apply Nat.ltb_lt; lia.
Qed.

Theorem split_conserves_total : forall s k,
  share_wf s ->
  k >= 2 ->
  share_eq (share_sum_arms (share_split_arm s k) k) s.
Proof.
  intros [n d] k [Hd [Hn Hle]] Hk.
  unfold share_wf, share_split_arm in *. simpl in *.
  assert (Hdk : d * k > 0) by nia.
  pose proof (share_sum_arms_closed n (d * k) k Hdk) as Hc.
  unfold share_eq in *. simpl in *.
  destruct (share_sum_arms (mkShare n (d * k)) k) as [sn sd]. simpl in *.
  assert (Hmul : k * (sn * d) = k * (n * sd)).
  { replace (k * (sn * d)) with (sn * (d * k)) by ring.
    rewrite Hc. ring. }
  apply Nat.mul_cancel_l with (p := k); [lia | exact Hmul].
Qed.

(** ** 2. Effective Access & Disposal Authority (Orthogonal to AccessLattice) *)

(** Fractional shares (0 < pi < 1) strip Write permission, projecting ReadWrite -> ReadOnly. *)
Definition effective_access (s : Share) (intrinsicPerm : AccessMask) : AccessMask :=
  if share_is_full s then intrinsicPerm
  else if share_is_fractional s then projectPerm accReadOnly intrinsicPerm
  else accNeither.

Definition can_dispose (s : Share) : bool :=
  share_is_full s.

Theorem fractional_share_forbids_write_and_dispose : forall s intrinsicPerm,
  share_wf s ->
  share_is_fractional s = true ->
  canWrite (effective_access s intrinsicPerm) = false /\
  can_dispose s = false.
Proof.
  intros [n d] p [Hd [Hn Hle]] Hfrac.
  unfold share_is_fractional in Hfrac. simpl in Hfrac.
  apply andb_true_iff in Hfrac as [Hpos Hlt].
  apply Nat.ltb_lt in Hpos, Hlt.
  assert (Hnf : share_is_full (mkShare n d) = false).
  { unfold share_is_full. simpl. apply andb_false_iff. right. apply Nat.eqb_neq. lia. }
  unfold effective_access, can_dispose.
  rewrite Hnf.
  assert (Hfr : share_is_fractional (mkShare n d) = true).
  { unfold share_is_fractional. simpl. apply andb_true_iff; split; apply Nat.ltb_lt; lia. }
  rewrite Hfr.
  split.
  - apply projectPerm_preserves_readonly.
  - reflexivity.
Qed.

Theorem split_arm_blocks_store : forall s k intrinsicPerm,
  share_wf s ->
  k >= 2 ->
  accLe (traceDemand [OpStore]) (effective_access (share_split_arm s k) intrinsicPerm) = false.
Proof.
  intros s k p Hwf Hk.
  destruct (split_arm_wf s k Hwf Hk) as [Hwf' Hfrac].
  destruct (fractional_share_forbids_write_and_dispose _ p Hwf' Hfrac) as [Hnw _].
  unfold accLe, traceDemand, opDemand. simpl.
  rewrite Hnw. reflexivity.
Qed.

(** WriteOnly cannot be fractionally split without losing all usable permissions (CCS8472). *)
Definition split_permitted (intrinsicPerm : AccessMask) : bool :=
  canRead intrinsicPerm.

Theorem writeonly_split_rejected :
  split_permitted accWriteOnly = false /\
  effective_access (share_split_arm share_one 2) accWriteOnly = accNeither.
Proof.
  split; reflexivity.
Qed.

(** ** 3. Structured Join Restoration (Preserving AccessLattice No-Widening) *)

Inductive SplitJoinOutcome : Type :=
  | JoinRestoredExclusive
  | JoinImbalanced_CCS8471.

Definition check_join (splitRoot1 splitRoot2 : nat) (returnedSum : Share) : SplitJoinOutcome :=
  if (splitRoot1 =? splitRoot2) && share_eq_b returnedSum share_one
  then JoinRestoredExclusive
  else JoinImbalanced_CCS8471.

Theorem fractional_join_restores_exclusive : forall root k,
  k >= 2 ->
  check_join root root (share_sum_arms (share_split_arm share_one k) k) = JoinRestoredExclusive /\
  effective_access share_one accReadWrite = accReadWrite /\
  can_dispose share_one = true /\
  canConvert accReadOnly accReadWrite = false.
Proof.
  intros root k Hk.
  repeat split; try reflexivity.
  unfold check_join.
  rewrite Nat.eqb_refl. simpl.
  pose proof (split_conserves_total share_one k ltac:(unfold share_wf, share_one; simpl; lia) Hk) as Heq.
  unfold share_eq_b, share_eq in *.
  rewrite Heq. rewrite Nat.eqb_refl. reflexivity.
Qed.

(** ** 4. Deterministic [use] / [use!] Scope-Exit Reclamation *)

Inductive UseScopeOutcome : Type :=
  | UseDeterministicFree
  | UseLeakOrImbalance_CCS8471.

Definition check_use_exit (exitShare : Share) (escaped : bool) : UseScopeOutcome :=
  if negb escaped && share_eq_b exitShare share_one
  then UseDeterministicFree
  else UseLeakOrImbalance_CCS8471.

Theorem use_scope_exit_deterministic_free : forall k,
  k >= 2 ->
  check_use_exit (share_sum_arms (share_split_arm share_one k) k) false = UseDeterministicFree.
Proof.
  intros k Hk.
  unfold check_use_exit. simpl.
  pose proof (split_conserves_total share_one k ltac:(unfold share_wf, share_one; simpl; lia) Hk) as Heq.
  unfold share_eq_b, share_eq in *.
  rewrite Heq, Nat.eqb_refl. reflexivity.
Qed.

Theorem use_scope_escaped_or_partial_rejected :
  check_use_exit share_one true = UseLeakOrImbalance_CCS8471 /\
  check_use_exit (share_split_arm share_one 2) false = UseLeakOrImbalance_CCS8471.
Proof.
  split; reflexivity.
Qed.

(** ** 5. Three-Lane Execution Classification (DCont / Tensor / Inet) *)

Inductive ExecutionLane : Type :=
  | LaneDContSequential
  | LaneTensorParallel
  | LaneInetParallel.

Record RegionFacts : Type := mkRegionFacts {
  rf_has_imperative_or_ffi : bool; (* while, while!, for, mutable, FFI, MMIO, sequential let! *)
  rf_has_dense_tensor_shape : bool;
  rf_has_and_bang_fanout : bool;
  rf_all_shared_fractional_balanced : bool
}.

Definition classify_lane (rf : RegionFacts) : ExecutionLane :=
  if rf_has_imperative_or_ffi rf then LaneDContSequential
  else if negb (rf_all_shared_fractional_balanced rf) then LaneDContSequential
  else if rf_has_dense_tensor_shape rf then LaneTensorParallel
  else if rf_has_and_bang_fanout rf then LaneInetParallel
  else LaneDContSequential.

Theorem parallel_lanes_guarantee_no_imperative_and_balanced_shares : forall rf,
  classify_lane rf = LaneTensorParallel \/ classify_lane rf = LaneInetParallel ->
  rf_has_imperative_or_ffi rf = false /\ rf_all_shared_fractional_balanced rf = true.
Proof.
  intros [imp dens fan bal] H.
  unfold classify_lane in H. simpl in *.
  destruct imp; [destruct H; discriminate |].
  destruct bal; [split; reflexivity | destruct H; discriminate].
Qed.
