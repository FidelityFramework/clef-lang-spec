(** * RanvierReactivePlan: Formally verified Ranvier reactive engine calculus for Clef/PHG MLIR lowering.
    Aligns directly with Ranvier's Rocq 9.1 theories (Base/Prelude, Pure/State, Pure/Marking,
    Pure/Check, Pure/Optimised, Pure/Ownership) and extracts verified transition tables into
    `src/Fidelity.PHG/GeneratedRanvierPlan.fs`. Zero axioms; 100% closed under global context. *)

From Stdlib Require Import Arith Bool List Lia.
Import ListNotations.

Module RanvierReactivePlan.

(** ** 1. Core Ranvier Node Kinds and 3-State Freshness Lattice *)

Inductive ReactiveKind : Type :=
  | RKSignal
  | RKMemo
  | RKEffect.

Inductive Freshness : Type :=
  | FClean
  | FCheck
  | FDirty.

Definition kind_code (k : ReactiveKind) : nat :=
  match k with
  | RKSignal => 0
  | RKMemo => 1
  | RKEffect => 2
  end.

Definition kind_of_code (c : nat) : ReactiveKind :=
  match c with
  | 0 => RKSignal
  | 1 => RKMemo
  | _ => RKEffect
  end.

Definition fresh_rank (f : Freshness) : nat :=
  match f with
  | FClean => 0
  | FCheck => 1
  | FDirty => 2
  end.

Definition fresh_of_rank (r : nat) : Freshness :=
  match r with
  | 0 => FClean
  | 1 => FCheck
  | _ => FDirty
  end.

Definition freshness_le (a b : Freshness) : Prop :=
  fresh_rank a <= fresh_rank b.

(** ** 2. Push-Phase Marking Transitions (Ranvier.Pure.Marking) *)

Record MarkOutcome : Type := {
  mo_fresh : Freshness;
  mo_unannounced : bool;
  mo_forward_check : bool;
  mo_enqueue_effect : bool
}.

(** Exact constructive mirror of `Ranvier.Pure.Marking.mark_check`. *)
Definition mark_check_step
    (k : ReactiveKind) (f : Freshness)
    (unann disposed in_cleanup queued : bool) : MarkOutcome :=
  match k with
  | RKSignal =>
      {| mo_fresh := f; mo_unannounced := unann;
         mo_forward_check := false; mo_enqueue_effect := false |}
  | RKMemo =>
      match f with
      | FClean =>
          {| mo_fresh := FCheck; mo_unannounced := unann;
             mo_forward_check := true; mo_enqueue_effect := false |}
      | _ =>
          if unann then
            {| mo_fresh := f; mo_unannounced := false;
               mo_forward_check := true; mo_enqueue_effect := false |}
          else
            {| mo_fresh := f; mo_unannounced := false;
               mo_forward_check := false; mo_enqueue_effect := false |}
      end
  | RKEffect =>
      if orb disposed in_cleanup then
        {| mo_fresh := f; mo_unannounced := unann;
           mo_forward_check := false; mo_enqueue_effect := false |}
      else
        let next_f := match f with FClean => FCheck | _ => f end in
        {| mo_fresh := next_f; mo_unannounced := unann;
           mo_forward_check := false; mo_enqueue_effect := negb queued |}
  end.

(** Exact constructive mirror of `Ranvier.Pure.Marking.mark_dirty`.
    Note: a Memo transitions to `FDirty` and forwards `FCheck` (not `FDirty`) to its
    downstream observers so diamonds never glitch and early cutoff works. *)
Definition mark_dirty_step
    (k : ReactiveKind) (f : Freshness)
    (unann disposed in_cleanup queued : bool) : MarkOutcome :=
  match k with
  | RKSignal =>
      {| mo_fresh := f; mo_unannounced := unann;
         mo_forward_check := false; mo_enqueue_effect := false |}
  | RKMemo =>
      match f with
      | FClean =>
          {| mo_fresh := FDirty; mo_unannounced := unann;
             mo_forward_check := true; mo_enqueue_effect := false |}
      | FCheck =>
          if unann then
            {| mo_fresh := FDirty; mo_unannounced := false;
               mo_forward_check := true; mo_enqueue_effect := false |}
          else
            {| mo_fresh := FDirty; mo_unannounced := false;
               mo_forward_check := false; mo_enqueue_effect := false |}
      | FDirty =>
          if unann then
            {| mo_fresh := FDirty; mo_unannounced := false;
               mo_forward_check := true; mo_enqueue_effect := false |}
          else
            {| mo_fresh := FDirty; mo_unannounced := false;
               mo_forward_check := false; mo_enqueue_effect := false |}
      end
  | RKEffect =>
      if orb disposed in_cleanup then
        {| mo_fresh := f; mo_unannounced := unann;
           mo_forward_check := false; mo_enqueue_effect := false |}
      else
        {| mo_fresh := FDirty; mo_unannounced := unann;
           mo_forward_check := false; mo_enqueue_effect := negb queued |}
  end.

(** Ranvier termination measure (`Ranvier.Pure.Marking.mark_score`). *)
Definition mark_score (k : ReactiveKind) (f : Freshness) (unann : bool) : nat :=
  match k with
  | RKMemo =>
      (match f with FClean => 1 | _ => 0 end) + (if unann then 1 else 0)
  | _ => 0
  end.

(** ** 3. Saturated-Write Epoch Skip (Ranvier.Pure.Optimised) *)

Definition memo_saturated (f : Freshness) (unann : bool) : bool :=
  match f with
  | FDirty => negb unann
  | _ => false
  end.

Definition effect_saturated (f : Freshness) (disposed in_cleanup queued : bool) : bool :=
  orb disposed (orb in_cleanup (andb (match f with FDirty => true | _ => false end) queued)).

Definition node_saturated
    (k : ReactiveKind) (f : Freshness)
    (unann disposed in_cleanup queued : bool) : bool :=
  match k with
  | RKSignal => true
  | RKMemo => memo_saturated f unann
  | RKEffect => effect_saturated f disposed in_cleanup queued
  end.

Inductive EpochAdvancePoint : Type :=
  | EAMemoClean
  | EAMemoUnannounced
  | EAEffectExec
  | EAEffectCleanupEnd
  | EANewEffect.

Definition epoch_advances_skip_all (p : EpochAdvancePoint) : bool :=
  match p with
  | EAMemoClean | EAMemoUnannounced | EAEffectExec | EAEffectCleanupEnd | EANewEffect => true
  end.

Definition can_skip_notify (stamp epoch : nat) : bool :=
  Nat.eqb stamp epoch.

(** ** 4. Pull-Phase Check Resolution and Early Cutoff (Ranvier.Pure.Check) *)

Definition resolve_check_source (src_ver seen_ver : nat) : bool :=
  negb (Nat.eqb src_ver seen_ver).

Definition memo_commit_version (old_val new_val old_ver : nat) : nat :=
  if Nat.eqb old_val new_val then old_ver else S old_ver.

(** ** 5. Diamond Glitch-Freedom and Early-Cutoff Model *)

Record DiamondState : Type := {
  ds_s : nat;
  ds_s_ver : nat;
  ds_m1 : nat;
  ds_m1_ver : nat;
  ds_m1_seen_s : nat;
  ds_m1_fresh : Freshness;
  ds_m2 : nat;
  ds_m2_ver : nat;
  ds_m2_seen_s : nat;
  ds_m2_fresh : Freshness;
  ds_d : nat;
  ds_d_ver : nat;
  ds_d_seen_m1 : nat;
  ds_d_seen_m2 : nat;
  ds_d_fresh : Freshness;
  ds_d_evals : nat
}.

Definition diamond_write (s' : nat) (st : DiamondState) : DiamondState :=
  if Nat.eqb s' (ds_s st) then st
  else
    let o1 := mark_dirty_step RKMemo (ds_m1_fresh st) false false false false in
    let o2 := mark_dirty_step RKMemo (ds_m2_fresh st) false false false false in
    let od1 :=
      if mo_forward_check o1
      then mark_check_step RKMemo (ds_d_fresh st) false false false false
      else {| mo_fresh := ds_d_fresh st; mo_unannounced := false;
              mo_forward_check := false; mo_enqueue_effect := false |} in
    let od2 :=
      if mo_forward_check o2
      then mark_check_step RKMemo (mo_fresh od1) false false false false
      else od1 in
    {| ds_s := s';
       ds_s_ver := S (ds_s_ver st);
       ds_m1 := ds_m1 st; ds_m1_ver := ds_m1_ver st; ds_m1_seen_s := ds_m1_seen_s st;
       ds_m1_fresh := mo_fresh o1;
       ds_m2 := ds_m2 st; ds_m2_ver := ds_m2_ver st; ds_m2_seen_s := ds_m2_seen_s st;
       ds_m2_fresh := mo_fresh o2;
       ds_d := ds_d st; ds_d_ver := ds_d_ver st;
       ds_d_seen_m1 := ds_d_seen_m1 st; ds_d_seen_m2 := ds_d_seen_m2 st;
       ds_d_fresh := mo_fresh od2;
       ds_d_evals := ds_d_evals st |}.

Definition diamond_pull_m1 (f1 : nat -> nat) (st : DiamondState) : DiamondState :=
  match ds_m1_fresh st with
  | FClean => st
  | FCheck =>
      if resolve_check_source (ds_s_ver st) (ds_m1_seen_s st) then
        let nv := f1 (ds_s st) in
        let nver := memo_commit_version (ds_m1 st) nv (ds_m1_ver st) in
        {| ds_s := ds_s st; ds_s_ver := ds_s_ver st;
           ds_m1 := nv; ds_m1_ver := nver; ds_m1_seen_s := ds_s_ver st; ds_m1_fresh := FClean;
           ds_m2 := ds_m2 st; ds_m2_ver := ds_m2_ver st; ds_m2_seen_s := ds_m2_seen_s st; ds_m2_fresh := ds_m2_fresh st;
           ds_d := ds_d st; ds_d_ver := ds_d_ver st; ds_d_seen_m1 := ds_d_seen_m1 st; ds_d_seen_m2 := ds_d_seen_m2 st;
           ds_d_fresh := ds_d_fresh st; ds_d_evals := ds_d_evals st |}
      else
        {| ds_s := ds_s st; ds_s_ver := ds_s_ver st;
           ds_m1 := ds_m1 st; ds_m1_ver := ds_m1_ver st; ds_m1_seen_s := ds_m1_seen_s st; ds_m1_fresh := FClean;
           ds_m2 := ds_m2 st; ds_m2_ver := ds_m2_ver st; ds_m2_seen_s := ds_m2_seen_s st; ds_m2_fresh := ds_m2_fresh st;
           ds_d := ds_d st; ds_d_ver := ds_d_ver st; ds_d_seen_m1 := ds_d_seen_m1 st; ds_d_seen_m2 := ds_d_seen_m2 st;
           ds_d_fresh := ds_d_fresh st; ds_d_evals := ds_d_evals st |}
  | FDirty =>
      let nv := f1 (ds_s st) in
      let nver := memo_commit_version (ds_m1 st) nv (ds_m1_ver st) in
      {| ds_s := ds_s st; ds_s_ver := ds_s_ver st;
         ds_m1 := nv; ds_m1_ver := nver; ds_m1_seen_s := ds_s_ver st; ds_m1_fresh := FClean;
         ds_m2 := ds_m2 st; ds_m2_ver := ds_m2_ver st; ds_m2_seen_s := ds_m2_seen_s st; ds_m2_fresh := ds_m2_fresh st;
         ds_d := ds_d st; ds_d_ver := ds_d_ver st; ds_d_seen_m1 := ds_d_seen_m1 st; ds_d_seen_m2 := ds_d_seen_m2 st;
         ds_d_fresh := ds_d_fresh st; ds_d_evals := ds_d_evals st |}
  end.

Definition diamond_pull_m2 (f2 : nat -> nat) (st : DiamondState) : DiamondState :=
  match ds_m2_fresh st with
  | FClean => st
  | FCheck =>
      if resolve_check_source (ds_s_ver st) (ds_m2_seen_s st) then
        let nv := f2 (ds_s st) in
        let nver := memo_commit_version (ds_m2 st) nv (ds_m2_ver st) in
        {| ds_s := ds_s st; ds_s_ver := ds_s_ver st;
           ds_m1 := ds_m1 st; ds_m1_ver := ds_m1_ver st; ds_m1_seen_s := ds_m1_seen_s st; ds_m1_fresh := ds_m1_fresh st;
           ds_m2 := nv; ds_m2_ver := nver; ds_m2_seen_s := ds_s_ver st; ds_m2_fresh := FClean;
           ds_d := ds_d st; ds_d_ver := ds_d_ver st; ds_d_seen_m1 := ds_d_seen_m1 st; ds_d_seen_m2 := ds_d_seen_m2 st;
           ds_d_fresh := ds_d_fresh st; ds_d_evals := ds_d_evals st |}
      else
        {| ds_s := ds_s st; ds_s_ver := ds_s_ver st;
           ds_m1 := ds_m1 st; ds_m1_ver := ds_m1_ver st; ds_m1_seen_s := ds_m1_seen_s st; ds_m1_fresh := ds_m1_fresh st;
           ds_m2 := ds_m2 st; ds_m2_ver := ds_m2_ver st; ds_m2_seen_s := ds_m2_seen_s st; ds_m2_fresh := FClean;
           ds_d := ds_d st; ds_d_ver := ds_d_ver st; ds_d_seen_m1 := ds_d_seen_m1 st; ds_d_seen_m2 := ds_d_seen_m2 st;
           ds_d_fresh := ds_d_fresh st; ds_d_evals := ds_d_evals st |}
  | FDirty =>
      let nv := f2 (ds_s st) in
      let nver := memo_commit_version (ds_m2 st) nv (ds_m2_ver st) in
      {| ds_s := ds_s st; ds_s_ver := ds_s_ver st;
         ds_m1 := ds_m1 st; ds_m1_ver := ds_m1_ver st; ds_m1_seen_s := ds_m1_seen_s st; ds_m1_fresh := ds_m1_fresh st;
         ds_m2 := nv; ds_m2_ver := nver; ds_m2_seen_s := ds_s_ver st; ds_m2_fresh := FClean;
         ds_d := ds_d st; ds_d_ver := ds_d_ver st; ds_d_seen_m1 := ds_d_seen_m1 st; ds_d_seen_m2 := ds_d_seen_m2 st;
         ds_d_fresh := ds_d_fresh st; ds_d_evals := ds_d_evals st |}
  end.

Definition diamond_pull_d (f1 f2 : nat -> nat) (fd : nat -> nat -> nat) (st : DiamondState) : DiamondState :=
  match ds_d_fresh st with
  | FClean => st
  | FCheck =>
      let st1 := diamond_pull_m1 f1 st in
      let changed1 := resolve_check_source (ds_m1_ver st1) (ds_d_seen_m1 st1) in
      let st2 := diamond_pull_m2 f2 st1 in
      let changed2 := resolve_check_source (ds_m2_ver st2) (ds_d_seen_m2 st2) in
      if orb changed1 changed2 then
        let nv := fd (ds_m1 st2) (ds_m2 st2) in
        let nver := memo_commit_version (ds_d st2) nv (ds_d_ver st2) in
        {| ds_s := ds_s st2; ds_s_ver := ds_s_ver st2;
           ds_m1 := ds_m1 st2; ds_m1_ver := ds_m1_ver st2; ds_m1_seen_s := ds_m1_seen_s st2; ds_m1_fresh := ds_m1_fresh st2;
           ds_m2 := ds_m2 st2; ds_m2_ver := ds_m2_ver st2; ds_m2_seen_s := ds_m2_seen_s st2; ds_m2_fresh := ds_m2_fresh st2;
           ds_d := nv; ds_d_ver := nver;
           ds_d_seen_m1 := ds_m1_ver st2; ds_d_seen_m2 := ds_m2_ver st2;
           ds_d_fresh := FClean; ds_d_evals := S (ds_d_evals st2) |}
      else
        {| ds_s := ds_s st2; ds_s_ver := ds_s_ver st2;
           ds_m1 := ds_m1 st2; ds_m1_ver := ds_m1_ver st2; ds_m1_seen_s := ds_m1_seen_s st2; ds_m1_fresh := ds_m1_fresh st2;
           ds_m2 := ds_m2 st2; ds_m2_ver := ds_m2_ver st2; ds_m2_seen_s := ds_m2_seen_s st2; ds_m2_fresh := ds_m2_fresh st2;
           ds_d := ds_d st2; ds_d_ver := ds_d_ver st2;
           ds_d_seen_m1 := ds_d_seen_m1 st2; ds_d_seen_m2 := ds_d_seen_m2 st2;
           ds_d_fresh := FClean; ds_d_evals := ds_d_evals st2 |}
  | FDirty =>
      let st1 := diamond_pull_m1 f1 st in
      let st2 := diamond_pull_m2 f2 st1 in
      let nv := fd (ds_m1 st2) (ds_m2 st2) in
      let nver := memo_commit_version (ds_d st2) nv (ds_d_ver st2) in
      {| ds_s := ds_s st2; ds_s_ver := ds_s_ver st2;
         ds_m1 := ds_m1 st2; ds_m1_ver := ds_m1_ver st2; ds_m1_seen_s := ds_m1_seen_s st2; ds_m1_fresh := ds_m1_fresh st2;
         ds_m2 := ds_m2 st2; ds_m2_ver := ds_m2_ver st2; ds_m2_seen_s := ds_m2_seen_s st2; ds_m2_fresh := ds_m2_fresh st2;
         ds_d := nv; ds_d_ver := nver;
         ds_d_seen_m1 := ds_m1_ver st2; ds_d_seen_m2 := ds_m2_ver st2;
         ds_d_fresh := FClean; ds_d_evals := S (ds_d_evals st2) |}
  end.

Definition diamond_coherent (f1 f2 : nat -> nat) (fd : nat -> nat -> nat) (st : DiamondState) : Prop :=
  ds_m1_fresh st = FClean /\
  ds_m2_fresh st = FClean /\
  ds_d_fresh st = FClean /\
  ds_m1 st = f1 (ds_s st) /\
  ds_m2 st = f2 (ds_s st) /\
  ds_d st = fd (ds_m1 st) (ds_m2 st) /\
  ds_m1_seen_s st = ds_s_ver st /\
  ds_m2_seen_s st = ds_s_ver st /\
  ds_d_seen_m1 st = ds_m1_ver st /\
  ds_d_seen_m2 st = ds_m2_ver st.

(** ** 6. LIFO Ownership Teardown Merge (Ranvier.Pure.Ownership) *)

Fixpoint teardown_merge (ls cs : list nat) : list nat :=
  match ls with
  | [] => cs
  | l :: ls' =>
      (fix go (cs0 : list nat) : list nat :=
         match cs0 with
         | [] => l :: teardown_merge ls' []
         | c :: cs' =>
             if Nat.ltb c l then l :: teardown_merge ls' (c :: cs')
             else c :: go cs'
         end) cs
  end.

Inductive StrictlyDesc : list nat -> Prop :=
  | SD_nil : StrictlyDesc []
  | SD_one : forall x, StrictlyDesc [x]
  | SD_cons : forall x y tl, y < x -> StrictlyDesc (y :: tl) -> StrictlyDesc (x :: y :: tl).

Definition all_lt (bound : nat) (xs : list nat) : Prop :=
  forall z, In z xs -> z < bound.

Definition lists_disjoint (xs ys : list nat) : Prop :=
  forall a, In a xs -> In a ys -> False.

Lemma teardown_merge_in : forall ls cs z,
  In z (teardown_merge ls cs) -> In z ls \/ In z cs.
Proof.
  induction ls as [|l ls IHl]; intros cs z Hin.
  - right; exact Hin.
  - induction cs as [|c cs IHc].
    + simpl in Hin. destruct Hin as [->|Hin].
      * left; left; reflexivity.
      * apply IHl in Hin. destruct Hin as [H|H]; [left; right; exact H | inversion H].
    + simpl in Hin. destruct (Nat.ltb c l) eqn:Hlt.
      * destruct Hin as [->|Hin].
        -- left; left; reflexivity.
        -- apply IHl in Hin. destruct Hin as [H|H]; [left; right; exact H | right; exact H].
      * destruct Hin as [->|Hin].
        -- right; left; reflexivity.
        -- apply IHc in Hin. destruct Hin as [H|H]; [left; exact H | right; right; exact H].
Qed.

Lemma sd_head_all_lt : forall x xs, StrictlyDesc (x :: xs) -> all_lt x xs.
Proof.
  intros x xs. revert x.
  induction xs as [|y tl IH]; intros x Hsd z Hin.
  - inversion Hin.
  - inversion Hsd; subst. destruct Hin as [->|Hin].
    + exact H1.
    + specialize (IH y H3 z Hin). lia.
Qed.

Lemma sd_tail : forall x xs, StrictlyDesc (x :: xs) -> StrictlyDesc xs.
Proof.
  intros x xs Hsd. inversion Hsd; subst; [constructor | exact H2].
Qed.

Lemma sd_cons_of_all_lt : forall x xs, StrictlyDesc xs -> all_lt x xs -> StrictlyDesc (x :: xs).
Proof.
  intros x xs Hsd Hall. destruct xs as [|y tl].
  - apply SD_one.
  - apply SD_cons; [apply Hall; left; reflexivity | exact Hsd].
Qed.

(** ** 7. Bit-Packed Extraction Functions for F# Table Generation *)

Definition pack_outcome (o : MarkOutcome) : nat :=
  fresh_rank (mo_fresh o)
  + (if mo_unannounced o then 4 else 0)
  + (if mo_forward_check o then 8 else 0)
  + (if mo_enqueue_effect o then 16 else 0).

Definition mark_check_packed (k f u disp incl q : nat) : nat :=
  pack_outcome (mark_check_step (kind_of_code k) (fresh_of_rank f)
    (negb (Nat.eqb u 0)) (negb (Nat.eqb disp 0)) (negb (Nat.eqb incl 0)) (negb (Nat.eqb q 0))).

Definition mark_dirty_packed (k f u disp incl q : nat) : nat :=
  pack_outcome (mark_dirty_step (kind_of_code k) (fresh_of_rank f)
    (negb (Nat.eqb u 0)) (negb (Nat.eqb disp 0)) (negb (Nat.eqb incl 0)) (negb (Nat.eqb q 0))).

Definition node_saturated_code (k f u disp incl q : nat) : nat :=
  if node_saturated (kind_of_code k) (fresh_of_rank f)
       (negb (Nat.eqb u 0)) (negb (Nat.eqb disp 0)) (negb (Nat.eqb incl 0)) (negb (Nat.eqb q 0))
  then 1 else 0.

(** ** 8. Formal Theorems (10 Zero-Axiom Guarantees) *)

Theorem ranvier_mark_check_monotone :
  forall k f unann disp incl q,
    freshness_le f (mo_fresh (mark_check_step k f unann disp incl q)).
Proof.
  intros [] [] [] [] [] []; unfold freshness_le, mark_check_step, fresh_rank; simpl; auto with arith.
Qed.

Theorem ranvier_mark_dirty_monotone :
  forall k f unann disp incl q,
    freshness_le f (mo_fresh (mark_dirty_step k f unann disp incl q)).
Proof.
  intros [] [] [] [] [] []; unfold freshness_le, mark_dirty_step, fresh_rank; simpl; auto with arith.
Qed.

Theorem ranvier_dirty_not_lost :
  forall k unann disp incl q,
    mo_fresh (mark_check_step k FDirty unann disp incl q) = FDirty /\
    mo_fresh (mark_dirty_step k FDirty unann disp incl q) = FDirty.
Proof.
  intros [] [] [] [] []; simpl; split; reflexivity.
Qed.

Theorem ranvier_disposed_effect_ignores_marks :
  forall f unann disp incl q,
    (disp = true \/ incl = true) ->
    mo_enqueue_effect (mark_check_step RKEffect f unann disp incl q) = false /\
    mo_enqueue_effect (mark_dirty_step RKEffect f unann disp incl q) = false.
Proof.
  intros [] [] [] [] [] [H|H]; try discriminate; simpl; split; reflexivity.
Qed.

Theorem ranvier_mark_score_strict_decrease :
  forall k f unann disp incl q,
    (mo_forward_check (mark_check_step k f unann disp incl q) = true ->
     mark_score k (mo_fresh (mark_check_step k f unann disp incl q))
                  (mo_unannounced (mark_check_step k f unann disp incl q))
     < mark_score k f unann) /\
    (mo_forward_check (mark_dirty_step k f unann disp incl q) = true ->
     mark_score k (mo_fresh (mark_dirty_step k f unann disp incl q))
                  (mo_unannounced (mark_dirty_step k f unann disp incl q))
     < mark_score k f unann).
Proof.
  intros [] [] [] [] [] []; split; intro H; simpl in *; try discriminate; auto with arith.
Qed.

Theorem ranvier_saturated_memo_fixed_point :
  forall f unann disp incl q,
    memo_saturated f unann = true ->
    let o := mark_dirty_step RKMemo f unann disp incl q in
    mo_fresh o = f /\ mo_unannounced o = unann /\ mo_forward_check o = false.
Proof.
  intros [] [] [] [] [] Hsat; simpl in *; try discriminate; auto.
Qed.

Theorem ranvier_saturated_effect_fixed_point :
  forall f unann disp incl q,
    effect_saturated f disp incl q = true ->
    let o := mark_dirty_step RKEffect f unann disp incl q in
    mo_fresh o = f /\ mo_enqueue_effect o = false.
Proof.
  intros [] [] [] [] [] Hsat; simpl in *; try discriminate; auto.
Qed.

Theorem ranvier_early_cutoff_version_invariant :
  forall old_v new_v ver,
    (memo_commit_version old_v new_v ver = ver <-> old_v = new_v) /\
    (old_v <> new_v -> resolve_check_source (memo_commit_version old_v new_v ver) ver = true) /\
    (old_v = new_v -> resolve_check_source (memo_commit_version old_v new_v ver) ver = false).
Proof.
  intros old_v new_v ver.
  unfold memo_commit_version, resolve_check_source.
  destruct (Nat.eqb old_v new_v) eqn:Heq.
  - apply Nat.eqb_eq in Heq. subst.
    rewrite Nat.eqb_refl. repeat split; try reflexivity; try lia.
  - apply Nat.eqb_neq in Heq.
    assert (Hne : Nat.eqb (S ver) ver = false) by (apply Nat.eqb_neq; lia).
    rewrite Hne. repeat split; intro H; try lia; try contradiction; try discriminate; reflexivity.
Qed.

Theorem ranvier_diamond_glitch_free_and_cutoff :
  forall f1 f2 fd st s',
    diamond_coherent f1 f2 fd st ->
    let st_w := diamond_write s' st in
    let st_p := diamond_pull_d f1 f2 fd st_w in
    ds_d st_p = fd (f1 s') (f2 s') /\
    ds_d_evals st_p <= S (ds_d_evals st) /\
    (f1 s' = ds_m1 st -> f2 s' = ds_m2 st -> ds_d_evals st_p = ds_d_evals st) /\
    diamond_coherent f1 f2 fd st_p.
Proof.
  intros f1 f2 fd [s s_v m1 m1_v m1_s m1_f m2 m2_v m2_s m2_f d d_v d_m1 d_m2 d_f d_ev] s' Hcoh.
  destruct Hcoh as (Hf1 & Hf2 & Hfd & Hm1 & Hm2 & Hd & Hs1 & Hs2 & Hdm1 & Hdm2).
  simpl in Hf1, Hf2, Hfd, Hm1, Hm2, Hd, Hs1, Hs2, Hdm1, Hdm2.
  subst m1_f m2_f d_f m1_s m2_s d_m1 d_m2.
  cbv zeta.
  set (st0 := {| ds_s := s; ds_s_ver := s_v;
       ds_m1 := m1; ds_m1_ver := m1_v; ds_m1_seen_s := s_v; ds_m1_fresh := FClean;
       ds_m2 := m2; ds_m2_ver := m2_v; ds_m2_seen_s := s_v; ds_m2_fresh := FClean;
       ds_d := d; ds_d_ver := d_v; ds_d_seen_m1 := m1_v; ds_d_seen_m2 := m2_v; ds_d_fresh := FClean; ds_d_evals := d_ev |}).
  assert (Hw : diamond_write s' st0 =
    if Nat.eqb s' s then st0 else
    {| ds_s := s'; ds_s_ver := S s_v;
       ds_m1 := m1; ds_m1_ver := m1_v; ds_m1_seen_s := s_v; ds_m1_fresh := FDirty;
       ds_m2 := m2; ds_m2_ver := m2_v; ds_m2_seen_s := s_v; ds_m2_fresh := FDirty;
       ds_d := d; ds_d_ver := d_v; ds_d_seen_m1 := m1_v; ds_d_seen_m2 := m2_v; ds_d_fresh := FCheck; ds_d_evals := d_ev |})
    by reflexivity.
  rewrite Hw. clear Hw.
  destruct (Nat.eqb s' s) eqn:Heqs.
  - apply Nat.eqb_eq in Heqs. subst s'.
    unfold st0, diamond_pull_d, diamond_coherent. simpl.
    repeat split; try auto with arith; try congruence; try reflexivity.
  - unfold diamond_pull_d, diamond_pull_m1, diamond_pull_m2, memo_commit_version, resolve_check_source.
    simpl.
    destruct (Nat.eqb m1 (f1 s')) eqn:E1;
    destruct (Nat.eqb m2 (f2 s')) eqn:E2.
    + apply Nat.eqb_eq in E1; apply Nat.eqb_eq in E2.
      rewrite !Nat.eqb_refl. unfold diamond_coherent. simpl.
      repeat split; try auto with arith; try congruence; try reflexivity.
    + apply Nat.eqb_eq in E1; apply Nat.eqb_neq in E2.
      assert (Hne2 : Nat.eqb (S m2_v) m2_v = false) by (apply Nat.eqb_neq; lia).
      rewrite Nat.eqb_refl, Hne2. unfold diamond_coherent. simpl.
      repeat split; try auto with arith; try congruence; try reflexivity.
    + apply Nat.eqb_neq in E1; apply Nat.eqb_eq in E2.
      assert (Hne1 : Nat.eqb (S m1_v) m1_v = false) by (apply Nat.eqb_neq; lia).
      rewrite Hne1, Nat.eqb_refl. unfold diamond_coherent. simpl.
      repeat split; try auto with arith; try congruence; try reflexivity.
    + apply Nat.eqb_neq in E1; apply Nat.eqb_neq in E2.
      assert (Hne1 : Nat.eqb (S m1_v) m1_v = false) by (apply Nat.eqb_neq; lia).
      assert (Hne2 : Nat.eqb (S m2_v) m2_v = false) by (apply Nat.eqb_neq; lia).
      rewrite Hne1, Hne2. unfold diamond_coherent. simpl.
      repeat split; try auto with arith; try congruence; try reflexivity.
Qed.

Theorem ranvier_teardown_lifo_strict :
  forall ls cs,
    StrictlyDesc ls ->
    StrictlyDesc cs ->
    lists_disjoint ls cs ->
    StrictlyDesc (teardown_merge ls cs).
Proof.
  induction ls as [|l ls IHl]; intros cs Hls Hcs Hdisj.
  - simpl; exact Hcs.
  - induction cs as [|c cs IHc].
    + simpl. apply sd_cons_of_all_lt.
      * apply IHl; [eapply sd_tail; eauto | apply SD_nil | intros ? _ H; inversion H].
      * intros z Hz. apply teardown_merge_in in Hz as [Hz|Hz]; [|inversion Hz].
        eapply sd_head_all_lt; eauto.
    + simpl. destruct (Nat.ltb c l) eqn:Hlt.
      * apply Nat.ltb_lt in Hlt.
        apply sd_cons_of_all_lt.
        -- apply IHl.
           ++ eapply sd_tail; eauto.
           ++ exact Hcs.
           ++ intros a Ha1 Ha2. apply (Hdisj a); [right; exact Ha1 | exact Ha2].
        -- intros z Hz. apply teardown_merge_in in Hz as [Hz|Hz].
           ++ eapply sd_head_all_lt; eauto.
           ++ destruct Hz as [->|Hz]; [exact Hlt|].
              pose proof (sd_head_all_lt _ _ Hcs z Hz). lia.
      * apply Nat.ltb_ge in Hlt.
        assert (Hne : c <> l).
        { intro Heq. subst. apply (Hdisj l); left; reflexivity. }
        assert (Hgt : l < c) by lia.
        apply sd_cons_of_all_lt.
        -- apply IHc.
           ++ eapply sd_tail; eauto.
           ++ intros a Ha1 Ha2. apply (Hdisj a); [exact Ha1 | right; exact Ha2].
        -- intros z Hz.
           change (In z (teardown_merge (l :: ls) cs)) in Hz.
           apply teardown_merge_in in Hz as [Hz|Hz].
           ++ destruct Hz as [->|Hz]; [exact Hgt|].
              pose proof (sd_head_all_lt _ _ Hls z Hz). lia.
           ++ eapply sd_head_all_lt; eauto.
Qed.

(* ------------------------------------------------------------------------- *)
(* 6. Async / Pending / Failed Status Lattice & Boundary Isolation (B19)     *)
(* ------------------------------------------------------------------------- *)

Inductive RvStatus : Type :=
  | StReady
  | StPending
  | StFailed.

Definition status_to_nat (st : RvStatus) : nat :=
  match st with
  | StReady => 0
  | StPending => 1
  | StFailed => 2
  end.

Definition nat_to_status (n : nat) : RvStatus :=
  match n with
  | 0 => StReady
  | 1 => StPending
  | _ => StFailed
  end.

Definition status_join (s1 s2 : RvStatus) : RvStatus :=
  match s1 with
  | StReady => s2
  | StPending => StPending
  | StFailed => StFailed
  end.

Definition boundary_resolve (has_fb has_rec : bool) (st : RvStatus) : RvStatus :=
  match st with
  | StReady => StReady
  | StPending => if has_fb then StReady else StPending
  | StFailed => if has_rec then StReady else StFailed
  end.

Definition status_join_code (a b : nat) : nat :=
  status_to_nat (status_join (nat_to_status a) (nat_to_status b)).

Definition boundary_resolve_code (has_fb has_rec st : nat) : nat :=
  status_to_nat (boundary_resolve (negb (Nat.eqb has_fb 0)) (negb (Nat.eqb has_rec 0)) (nat_to_status st)).

Theorem ranvier_status_join_assoc_and_unit :
  forall s1 s2 s3,
    status_join (status_join s1 s2) s3 = status_join s1 (status_join s2 s3) /\
    status_join StReady s1 = s1 /\
    status_join s1 StReady = s1 /\
    status_join StPending s2 = StPending /\
    status_join StFailed s2 = StFailed.
Proof.
  intros [] [] []; repeat split; reflexivity.
Qed.

Theorem ranvier_boundary_isolates_unready :
  forall st,
    boundary_resolve true true st = StReady /\
    boundary_resolve true false StPending = StReady /\
    boundary_resolve true false StFailed = StFailed /\
    boundary_resolve false true StFailed = StReady /\
    boundary_resolve false true StPending = StPending.
Proof.
  intros []; repeat split; reflexivity.
Qed.

(* ------------------------------------------------------------------------- *)
(* 7. Two-Phase Split Effects & Memo.createOn Cutoff (Ranvier B16)           *)
(* ------------------------------------------------------------------------- *)

Record SplitOnState : Type := mkSplitOnState {
  so_has_key    : bool;
  so_last_key   : nat;
  so_phase2_val : nat;
  so_phase2_st  : RvStatus;
  so_visible_val: nat;
  so_visible_st : RvStatus;
  so_scope_gen  : nat;
  so_runs       : nat
}.

Definition split_on_step (compute : nat -> nat) (r1_st : RvStatus) (r1_key : nat) (st : SplitOnState) : SplitOnState :=
  match r1_st with
  | StPending =>
      mkSplitOnState (so_has_key st) (so_last_key st) (so_phase2_val st) (so_phase2_st st)
                     0 StPending (so_scope_gen st) (so_runs st)
  | StFailed =>
      mkSplitOnState (so_has_key st) (so_last_key st) (so_phase2_val st) (so_phase2_st st)
                     0 StFailed (so_scope_gen st) (so_runs st)
  | StReady =>
      if so_has_key st && Nat.eqb (so_last_key st) r1_key then
        mkSplitOnState true (so_last_key st) (so_phase2_val st) (so_phase2_st st)
                       (so_phase2_val st) (so_phase2_st st) (so_scope_gen st) (so_runs st)
      else
        let v := compute r1_key in
        mkSplitOnState true r1_key v StReady v StReady (S (so_scope_gen st)) (S (so_runs st))
  end.

Theorem ranvier_split_on_unready_preserves_phase2 :
  forall compute st r1_st k,
    r1_st <> StReady ->
    let st' := split_on_step compute r1_st k st in
    so_has_key st' = so_has_key st /\
    so_last_key st' = so_last_key st /\
    so_phase2_val st' = so_phase2_val st /\
    so_phase2_st st' = so_phase2_st st /\
    so_scope_gen st' = so_scope_gen st /\
    so_runs st' = so_runs st /\
    so_visible_st st' = r1_st.
Proof.
  intros compute st [] k Hne; [contradiction | |];
    simpl; repeat split; reflexivity.
Qed.

Theorem ranvier_split_on_equal_key_cutoff :
  forall compute st u_st k1 k2,
    so_has_key st = true ->
    u_st <> StReady ->
    let st_unready := split_on_step compute u_st k1 st in
    let st_recov := split_on_step compute StReady (so_last_key st) st_unready in
    so_visible_val st_recov = so_phase2_val st /\
    so_visible_st st_recov = so_phase2_st st /\
    so_scope_gen st_recov = so_scope_gen st /\
    so_runs st_recov = so_runs st /\
    (so_runs (split_on_step compute StReady k2 st) = so_runs st <-> k2 = so_last_key st).
Proof.
  intros compute st u_st k1 k2 Hhas Hu.
  destruct u_st; [contradiction | |];
    simpl; rewrite Hhas, Nat.eqb_refl; simpl;
    repeat split; try reflexivity.
  - destruct (Nat.eqb (so_last_key st) k2) eqn:Heq; simpl.
    + intros _. symmetry. apply Nat.eqb_eq. exact Heq.
    + intro Hc. lia.
  - intros ->. rewrite Nat.eqb_refl. reflexivity.
  - destruct (Nat.eqb (so_last_key st) k2) eqn:Heq; simpl.
    + intros _. symmetry. apply Nat.eqb_eq. exact Heq.
    + intro Hc. lia.
  - intros ->. rewrite Nat.eqb_refl. reflexivity.
Qed.

Theorem ranvier_split_on_new_key_runs_once :
  forall compute st k,
    (so_has_key st = false \/ so_last_key st <> k) ->
    let st' := split_on_step compute StReady k st in
    so_has_key st' = true /\
    so_last_key st' = k /\
    so_visible_val st' = compute k /\
    so_visible_st st' = StReady /\
    so_scope_gen st' = S (so_scope_gen st) /\
    so_runs st' = S (so_runs st).
Proof.
  intros compute st k [Hf | Hne].
  - simpl. rewrite Hf. simpl. repeat split; reflexivity.
  - simpl. apply Nat.eqb_neq in Hne. rewrite Hne, Bool.andb_false_r.
    repeat split; reflexivity.
Qed.

(* ------------------------------------------------------------------------- *)
(* 8. Bounded Keyed MemoTable Decoupled Eviction & Refill (Ranvier T4/T7/T8) *)
(* ------------------------------------------------------------------------- *)

Inductive MtPayload : Type :=
  | MtNonValue
  | MtResident (v : nat)
  | MtEvicted.

Record MtSlot : Type := mkMtSlot {
  mts_fresh   : Freshness;
  mts_unann   : bool;
  mts_payload : MtPayload;
  mts_version : nat;
  mts_val     : nat;
  mts_pins    : nat;
  mts_obs     : nat
}.

Definition mt_evict_payload (sl : MtSlot) : MtSlot :=
  match mts_pins sl, mts_payload sl with
  | 0, MtResident _ =>
      mkMtSlot (mts_fresh sl) (mts_unann sl) MtEvicted (mts_version sl) (mts_val sl) 0 (mts_obs sl)
  | _, _ => sl
  end.

Definition mt_clean_refill (compute_v : nat) (sl : MtSlot) : MtSlot :=
  match mts_fresh sl, mts_payload sl with
  | FClean, MtEvicted =>
      mkMtSlot FClean (mts_unann sl) (MtResident compute_v) (mts_version sl) (mts_val sl) (mts_pins sl) (mts_obs sl)
  | _, _ => sl
  end.

Definition mt_recompute_evicted (new_v : nat) (sl : MtSlot) : MtSlot :=
  let next_ver := if Nat.eqb new_v (mts_val sl) then mts_version sl else S (mts_version sl) in
  mkMtSlot FClean false (MtResident new_v) next_ver new_v (mts_pins sl) (mts_obs sl).

Theorem ranvier_memotable_evict_preserves_graph_and_pins :
  forall sl,
    let sl' := mt_evict_payload sl in
    mts_fresh sl' = mts_fresh sl /\
    mts_unann sl' = mts_unann sl /\
    mts_version sl' = mts_version sl /\
    mts_val sl' = mts_val sl /\
    mts_obs sl' = mts_obs sl /\
    (mts_pins sl > 0 -> sl' = sl).
Proof.
  intros [fr un pay ver v pins obs].
  destruct pins as [|p]; destruct pay; simpl; repeat split; try reflexivity; intro H; lia.
Qed.

Theorem ranvier_memotable_clean_refill_no_dirty_wake :
  forall compute_v sl,
    mts_fresh sl = FClean ->
    mts_payload sl = MtEvicted ->
    let sl' := mt_clean_refill compute_v sl in
    mts_fresh sl' = FClean /\
    mts_unann sl' = mts_unann sl /\
    mts_version sl' = mts_version sl /\
    mts_obs sl' = mts_obs sl /\
    mts_payload sl' = MtResident compute_v.
Proof.
  intros compute_v [fr un pay ver v pins obs] Hfr Hpay.
  simpl in Hfr, Hpay. subst. simpl. repeat split; reflexivity.
Qed.

Theorem ranvier_memotable_evicted_cutoff_sound :
  forall new_v sl,
    let sl' := mt_recompute_evicted new_v sl in
    mts_fresh sl' = FClean /\
    mts_payload sl' = MtResident new_v /\
    mts_val sl' = new_v /\
    (new_v = mts_val sl -> mts_version sl' = mts_version sl) /\
    (new_v <> mts_val sl -> mts_version sl' = S (mts_version sl)).
Proof.
  intros new_v [fr un pay ver v pins obs].
  simpl. repeat split; try reflexivity.
  - intro Heq. subst. rewrite Nat.eqb_refl. reflexivity.
  - intro Hne. apply Nat.eqb_neq in Hne. rewrite Hne. reflexivity.
Qed.

End RanvierReactivePlan.
