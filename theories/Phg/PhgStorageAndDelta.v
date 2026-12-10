(** * ClefSpec.Phg.PhgStorageAndDelta: CSR Adjacency, FPHGIDX1 SoA Framing & Scope Deltas

    Formal invariants backing [Fidelity.PHG/src/Fidelity.PHG/]:
      1. [PhgCsrGraph.fs]  — 2-pass CSR prefix-sum adjacency offsets & disjoint partitions
      2. [PhgBinary.fs]    — FPHGIDX1 64-byte header + 8-byte aligned SoA zero-copy framing
      3. [PhgScopeDelta.fs] — O(N_islands) declaration-island stamp diff & exact reconstruction

    Zero axioms. Verified via [rocqchk -norec -o] through [build.ps1].
*)

From Stdlib Require Import Arith Bool List Lia.
Import ListNotations.

Module PhgStorageAndDelta.

(* ============================================================================ *)
(* 1. Compressed Sparse Row (CSR) Prefix-Sum Adjacency Index (PhgCsrGraph.fs)   *)
(* ============================================================================ *)

Fixpoint list_sum (xs : list nat) : nat :=
  match xs with
  | [] => 0
  | x :: rest => x + list_sum rest
  end.

Fixpoint prefix_sums_from (acc : nat) (degs : list nat) : list nat :=
  match degs with
  | [] => [acc]
  | d :: rest => acc :: prefix_sums_from (acc + d) rest
  end.

Definition csr_offsets (degs : list nat) : list nat :=
  prefix_sums_from 0 degs.

Lemma prefix_sums_from_length :
  forall degs acc, length (prefix_sums_from acc degs) = S (length degs).
Proof.
  induction degs as [| d rest IH]; intros acc; simpl; [reflexivity | rewrite IH; reflexivity].
Qed.

Lemma prefix_sums_from_shift :
  forall degs acc i,
    i <= length degs ->
    nth i (prefix_sums_from acc degs) 0 = acc + nth i (prefix_sums_from 0 degs) 0.
Proof.
  induction degs as [| d rest IH]; intros acc i Hi.
  - assert (i = 0) by (simpl in Hi; lia). subst. simpl. lia.
  - destruct i as [| i']; simpl in *.
    + lia.
    + rewrite (IH (acc + d) i') by lia.
      rewrite (IH d i') by lia.
      lia.
Qed.

Lemma prefix_sums_from_head :
  forall degs acc, nth 0 (prefix_sums_from acc degs) 0 = acc.
Proof.
  intros [| d rest] acc; reflexivity.
Qed.

Lemma prefix_sums_from_last :
  forall degs acc, nth (length degs) (prefix_sums_from acc degs) 0 = acc + list_sum degs.
Proof.
  induction degs as [| d rest IH]; intros acc; simpl; [lia |].
  rewrite IH. lia.
Qed.

Lemma prefix_sums_from_step :
  forall degs acc u,
    u < length degs ->
    nth (S u) (prefix_sums_from acc degs) 0 =
    nth u (prefix_sums_from acc degs) 0 + nth u degs 0.
Proof.
  induction degs as [| d rest IH]; intros acc u Hu; simpl in *; [lia |].
  destruct u as [| u']; simpl.
  - rewrite prefix_sums_from_head. reflexivity.
  - apply IH. lia.
Qed.

Lemma prefix_sums_from_mono :
  forall degs acc i j,
    i <= j ->
    j <= length degs ->
    nth i (prefix_sums_from acc degs) 0 <= nth j (prefix_sums_from acc degs) 0.
Proof.
  intros degs acc i j Hij Hj.
  remember (j - i) as k eqn:Hk.
  assert (Hj_eq : j = i + k) by lia. subst j. clear Hk Hij.
  induction k as [| k' IH].
  - rewrite Nat.add_0_r. lia.
  - replace (i + S k') with (S (i + k')) in * by lia.
    rewrite prefix_sums_from_step by lia.
    specialize (IH ltac:(lia)). lia.
Qed.

(** Complete CSR construction soundness:
    - [offsets[0] = 0] and [offsets[N] = total_edges].
    - Every node [u < N] owns slice [[offsets[u], offsets[u+1])] of exact length [degs[u]]
      contained within [[0, total_edges)].
    - Distinct nodes [u < v < N] own strictly non-overlapping slices. *)
Theorem csr_prefix_sum_exact :
  forall degs,
    let offs := csr_offsets degs in
    length offs = S (length degs) /\
    nth 0 offs 0 = 0 /\
    nth (length degs) offs 0 = list_sum degs /\
    (forall u, u < length degs ->
      nth (S u) offs 0 = nth u offs 0 + nth u degs 0 /\
      nth (S u) offs 0 <= list_sum degs) /\
    (forall u v, u < v -> v < length degs ->
      nth (S u) offs 0 <= nth v offs 0).
Proof.
  intros degs offs. unfold offs, csr_offsets.
  split; [apply prefix_sums_from_length |].
  split; [apply prefix_sums_from_head |].
  split; [rewrite prefix_sums_from_last; lia |].
  split.
  - intros u Hu. split.
    + apply prefix_sums_from_step. exact Hu.
    + rewrite <- (Nat.add_0_l (list_sum degs)).
      rewrite <- prefix_sums_from_last.
      apply prefix_sums_from_mono; lia.
  - intros u v Huv Hv.
    apply prefix_sums_from_mono; lia.
Qed.

(* ============================================================================ *)
(* 2. FPHGIDX1 64-Byte Header + 8-Byte Aligned SoA Framing (PhgBinary.fs)       *)
(* ============================================================================ *)

Definition fphg_header_bytes : nat := 64.

Definition align8 (n : nat) : nat := ((n + 7) / 8) * 8.

Lemma align8_spec :
  forall n, n <= align8 n /\ align8 n < n + 8 /\ align8 n mod 8 = 0.
Proof.
  intros n. unfold align8.
  pose proof (Nat.div_mod (n + 7) 8 ltac:(lia)) as Hdm.
  pose proof (Nat.mod_upper_bound (n + 7) 8 ltac:(lia)) as Hub.
  split; [lia |].
  split; [lia |].
  apply Nat.Div0.mod_mul.
Qed.

Lemma align8_mono :
  forall a b, a <= b -> align8 a <= align8 b.
Proof.
  intros a b Hab. unfold align8.
  pose proof (Nat.Div0.div_le_mono (a + 7) (b + 7) 8 ltac:(lia)).
  lia.
Qed.

(** Exact 5-section layout matching [Fidelity.PHG.PhgBinary.requiredBytes] and [encodeInto]:
      Header (64B) | Parent (n*4) | ScopeOwner (n*4) | RefTarget (n*4) | Edges (e*16) | EdgeSources (s*4) *)
Definition fphg_off_parent (n e s : nat) : nat := fphg_header_bytes.
Definition fphg_off_scope  (n e s : nat) : nat := fphg_header_bytes + align8 (n * 4).
Definition fphg_off_ref    (n e s : nat) : nat := fphg_off_scope n e s + align8 (n * 4).
Definition fphg_off_edges  (n e s : nat) : nat := fphg_off_ref n e s + align8 (n * 4).
Definition fphg_off_srcs   (n e s : nat) : nat := fphg_off_edges n e s + e * 16.
Definition fphg_required_bytes (n e s : nat) : nat := fphg_off_srcs n e s + align8 (s * 4).

Lemma mod8_add :
  forall a b, a mod 8 = 0 -> b mod 8 = 0 -> (a + b) mod 8 = 0.
Proof.
  intros a b Ha Hb.
  rewrite Nat.Div0.add_mod, Ha, Hb. reflexivity.
Qed.

(** Every FPHGIDX1 SoA section starts on an 8-byte boundary (safe for zero-copy
    [MemoryMarshal.Cast]), never overlaps its neighbors, and fits strictly inside
    [fphg_required_bytes n e s]. *)
Theorem fphgidx1_layout_aligned_and_disjoint :
  forall n e s,
    fphg_off_parent n e s mod 8 = 0 /\
    fphg_off_scope  n e s mod 8 = 0 /\
    fphg_off_ref    n e s mod 8 = 0 /\
    fphg_off_edges  n e s mod 8 = 0 /\
    fphg_off_srcs   n e s mod 8 = 0 /\
    fphg_required_bytes n e s mod 8 = 0 /\
    fphg_off_parent n e s + n * 4  <= fphg_off_scope n e s /\
    fphg_off_scope  n e s + n * 4  <= fphg_off_ref n e s /\
    fphg_off_ref    n e s + n * 4  <= fphg_off_edges n e s /\
    fphg_off_edges  n e s + e * 16 =  fphg_off_srcs n e s /\
    fphg_off_srcs   n e s + s * 4  <= fphg_required_bytes n e s.
Proof.
  intros n e s.
  destruct (align8_spec (n * 4)) as [Hn_ge [_ Hn_mod]].
  destruct (align8_spec (s * 4)) as [Hs_ge [_ Hs_mod]].
  assert (Hhdr : fphg_header_bytes mod 8 = 0) by reflexivity.
  assert (Hedge : (e * 16) mod 8 = 0).
  { replace (e * 16) with ((2 * e) * 8) by lia. apply Nat.Div0.mod_mul. }
  unfold fphg_required_bytes, fphg_off_srcs, fphg_off_edges, fphg_off_ref, fphg_off_scope, fphg_off_parent.
  split; [exact Hhdr |].
  split; [apply mod8_add; assumption |].
  split; [repeat apply mod8_add; assumption |].
  split; [repeat apply mod8_add; assumption |].
  split; [repeat apply mod8_add; assumption |].
  split; [repeat apply mod8_add; assumption |].
  split; [lia |].
  split; [lia |].
  split; [lia |].
  split; [lia |].
  lia.
Qed.

(* ============================================================================ *)
(* 3. Declaration-Island Scope Delta Soundness (PhgScopeDelta.fs)               *)
(* ============================================================================ *)

Inductive IslandDeltaOp : Type :=
| DRetain
| DReplace (new_stamp : nat)
| DAdd     (new_stamp : nat)
| DRetire.

Fixpoint diff_islands (old_stamps new_stamps : list nat) {struct old_stamps} : list IslandDeltaOp :=
  match old_stamps with
  | [] => map DAdd new_stamps
  | o :: os =>
      match new_stamps with
      | [] => DRetire :: diff_islands os []
      | n :: ns => (if o =? n then DRetain else DReplace n) :: diff_islands os ns
      end
  end.

Fixpoint apply_island_delta (old_stamps : list nat) (ops : list IslandDeltaOp) {struct ops} : list nat :=
  match ops with
  | [] => []
  | DAdd n :: rest => n :: apply_island_delta old_stamps rest
  | DRetain :: rest =>
      match old_stamps with
      | o :: os => o :: apply_island_delta os rest
      | [] => apply_island_delta [] rest
      end
  | DReplace n :: rest =>
      match old_stamps with
      | _ :: os => n :: apply_island_delta os rest
      | [] => apply_island_delta [] rest
      end
  | DRetire :: rest =>
      match old_stamps with
      | _ :: os => apply_island_delta os rest
      | [] => apply_island_delta [] rest
      end
  end.

Lemma apply_map_dadd :
  forall old_stamps ns, apply_island_delta old_stamps (map DAdd ns) = ns.
Proof.
  intros old_stamps ns. induction ns as [| n rest IH]; simpl; [reflexivity | f_equal; exact IH].
Qed.

Theorem scope_delta_reconstructs_new_stamps :
  forall old_stamps new_stamps,
    apply_island_delta old_stamps (diff_islands old_stamps new_stamps) = new_stamps.
Proof.
  induction old_stamps as [| o os IH]; intros new_stamps; simpl.
  - apply apply_map_dadd.
  - destruct new_stamps as [| n ns]; simpl.
    + apply (IH []).
    + destruct (Nat.eqb_spec o n) as [-> | _]; simpl; f_equal; apply IH.
Qed.

Theorem scope_delta_identical_all_retain :
  forall stamps,
    Forall (fun op => op = DRetain) (diff_islands stamps stamps).
Proof.
  induction stamps as [| s rest IH]; simpl; [constructor |].
  rewrite Nat.eqb_refl. constructor; [reflexivity | exact IH].
Qed.

End PhgStorageAndDelta.
