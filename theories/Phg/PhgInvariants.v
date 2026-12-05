From ClefSpec.Arena Require Import ClefArenaPlan.
From Stdlib Require Import List Arith Bool ZArith Lia.
Import ListNotations ClefArenaPlan.

Module PhgInvariants.
(**md Formal invariants for Fidelity.PHG (Program HyperGraph) projected from ClefArena:
1. Reverse-postorder ScopeOwner equivalence (`reverse_postorder_scope_exact`).
2. Structural integrity laws — Filing, Closure, Incidence (`phg_integrity_exact`).
3. Constant-offset sub-arena relocation (`splice_relocation_exact`) for incremental
   splice repair and parallel declaration-island merging via AVX2 Vector256.Add.
4. Synchronizing recovery termination and arena_wf preservation (`recovery_progress_and_wf`). *)

(* ============================================================================ *)
(* 1. Reverse-Postorder ScopeOwner Equivalence                                  *)
(* ============================================================================ *)

(**md A postorder parent map `parent : nat -> option nat` over `0 .. n-1` satisfies
`i < p < n` whenever `parent i = Some p`. *)
Definition parent_postorder (n : nat) (parent : nat -> option nat) : Prop :=
  forall i p, i < n -> parent i = Some p -> i < p /\ p < n.

(**md Recursive top-down nearest enclosing scope (fuel bounded by `n - i`, since
every parent step strictly increases node index toward `n`). *)
Fixpoint scope_rec (fuel : nat) (is_scope : nat -> bool) (parent : nat -> option nat) (i : nat) : nat :=
  match fuel with
  | 0 => i
  | S f =>
      match parent i with
      | None => i
      | Some p => if is_scope p then p else scope_rec f is_scope parent p
      end
  end.

Lemma scope_rec_fuel_irrel n is_scope parent :
  parent_postorder n parent ->
  forall f1 f2 i, i < n -> n - i <= f1 -> n - i <= f2 ->
  scope_rec f1 is_scope parent i = scope_rec f2 is_scope parent i.
Proof.
  intros Hpo f1. induction f1 as [|f1 IH]; intros f2 i Hi Hf1 Hf2.
  - lia.
  - destruct f2 as [|f2]; [lia|].
    cbn [scope_rec]. destruct (parent i) as [p|] eqn:Ep; [|reflexivity].
    destruct (is_scope p); [reflexivity|].
    destruct (Hpo i p Hi Ep) as [Hlt Hpn].
    apply IH; lia.
Qed.

Definition spec_scope n is_scope parent i := scope_rec (n - i) is_scope parent i.

(**md Single-pass reverse-postorder scan `n-1 downto 0` populating an array-backed
table `tbl : nat -> nat` in one pass with zero recursion. *)
Definition set_slot (tbl : nat -> nat) (k v : nat) : nat -> nat :=
  fun j => if Nat.eqb j k then v else tbl j.

Fixpoint scan_down (rem : nat) (is_scope : nat -> bool) (parent : nat -> option nat) (tbl : nat -> nat) : nat -> nat :=
  match rem with
  | 0 => tbl
  | S i =>
      let v :=
        match parent i with
        | None => i
        | Some p => if is_scope p then p else tbl p
        end in
      scan_down i is_scope parent (set_slot tbl i v)
  end.

Lemma scan_down_above rem is_scope parent tbl j :
  rem <= j -> scan_down rem is_scope parent tbl j = tbl j.
Proof.
  revert tbl. induction rem as [|i IH]; intros tbl Hj; [reflexivity|].
  cbn [scan_down]. rewrite IH by lia.
  unfold set_slot. destruct (Nat.eqb_spec j i); [lia | reflexivity].
Qed.

Lemma scan_down_exact n is_scope parent :
  parent_postorder n parent ->
  forall rem tbl, rem <= n ->
  (forall j, rem <= j -> j < n -> tbl j = spec_scope n is_scope parent j) ->
  forall j, j < n -> scan_down rem is_scope parent tbl j = spec_scope n is_scope parent j.
Proof.
  intros Hpo rem. induction rem as [|i IH]; intros tbl Hle Hinv j Hj.
  - cbn [scan_down]. apply Hinv; lia.
  - cbn [scan_down]. apply IH; [lia | | exact Hj].
    intros k Hk Hkn. unfold set_slot.
    destruct (Nat.eqb_spec k i) as [-> | Hne].
    + unfold spec_scope.
      destruct (n - i) as [|d] eqn:Ed; [lia|].
      cbn [scope_rec].
      destruct (parent i) as [p|] eqn:Ep; [|reflexivity].
      destruct (Hpo i p ltac:(lia) Ep) as [Hip Hpn].
      destruct (is_scope p); [reflexivity|].
      rewrite Hinv by lia.
      unfold spec_scope.
      apply (scope_rec_fuel_irrel n is_scope parent Hpo); lia.
    + apply Hinv; lia.
Qed.

Theorem reverse_postorder_scope_exact n is_scope parent init_tbl :
  parent_postorder n parent ->
  forall i, i < n ->
  scan_down n is_scope parent init_tbl i = spec_scope n is_scope parent i.
Proof.
  intros Hpo i Hi.
  apply (scan_down_exact n is_scope parent Hpo n init_tbl (Nat.le_refl n)); [intros; lia | exact Hi].
Qed.

(* ============================================================================ *)
(* 2. Fidelity.PHG Structural Integrity (Filing, Closure, Incidence)            *)
(* ============================================================================ *)

Record phg_edge := PhgEdge {
  e_target  : nat;
  e_source  : nat;
  e_ordinal : nat
}.

Definition node_structural_edges (extra : list nat) (idx : nat) (entry : node_arity * arena_node) : list phg_edge :=
  match entry with
  | (Binary, n) =>
      (match n_left n with Some l => [PhgEdge idx l 0] | None => [] end) ++
      (match n_right n with Some r => [PhgEdge idx r 1] | None => [] end)
  | (Nary, n) =>
      match n_left n, n_right n with
      | Some s, Some c =>
          let ch := slice s c extra in
          map (fun '(ord, src) => PhgEdge idx src ord) (List.combine (seq 0 (length ch)) ch)
      | _, _ => []
      end
  end.

Definition project_edges (g : general_arena) : list phg_edge :=
  flat_map (fun '(idx, entry) => node_structural_edges (ga_extra g) idx entry)
           (List.combine (seq 0 (length (ga_nodes g))) (ga_nodes g)).

Lemma in_combine_seq {A} (xs : list A) start idx x :
  In (idx, x) (List.combine (seq start (length xs)) xs) ->
  start <= idx /\ idx < start + length xs /\ nth_error xs (idx - start) = Some x.
Proof.
  revert start. induction xs as [|a xs IH]; intros start Hin.
  - cbn in Hin; contradiction.
  - cbn [length seq List.combine In] in Hin.
    destruct Hin as [[= <- <-] | Htail].
    + rewrite Nat.sub_diag. cbn. repeat split; try lia; reflexivity.
    + specialize (IH (S start) Htail) as [H1 [H2 H3]].
      repeat split; [lia | cbn [length]; lia |].
      destruct (idx - start) as [|k] eqn:Ek; [lia|].
      cbn [nth_error]. replace k with (idx - S start) by lia. exact H3.
Qed.

Theorem phg_integrity_exact g :
  arena_wf g ->
  Forall (fun e =>
    e_target e < length (ga_nodes g) /\
    e_source e < e_target e /\
    e_source e < length (ga_nodes g)) (project_edges g).
Proof.
  intros Hwf. apply Forall_forall. intros e Hin.
  unfold project_edges in Hin. apply in_flat_map in Hin.
  destruct Hin as [[idx entry] [Hcomb Hedge]].
  apply in_combine_seq in Hcomb. destruct Hcomb as [_ [Hidx Hnth]].
  rewrite Nat.sub_0_r in Hnth.
  specialize (Hwf idx entry Hnth).
  destruct entry as [[|] n]; cbn [node_structural_edges node_wf] in *.
  - apply in_app_or in Hedge. destruct Hwf as [HL HR].
    destruct Hedge as [H1 | H2].
    + destruct (n_left n) as [l|]; [|contradiction].
      cbn [child_bound] in HL. cbn [In] in H1; destruct H1 as [<- | []]; cbn; lia.
    + destruct (n_right n) as [r|]; [|contradiction].
      cbn [child_bound] in HR. cbn [In] in H2; destruct H2 as [<- | []]; cbn; lia.
  - destruct (n_left n) as [s|], (n_right n) as [c|]; try contradiction.
    destruct Hwf as [_ Hfor].
    apply in_map_iff in Hedge. destruct Hedge as [[ord src] [<- Hc]].
    apply in_combine_seq in Hc. destruct Hc as [_ [_ Hnthc]].
    rewrite Nat.sub_0_r in Hnthc.
    apply nth_error_In in Hnthc.
    rewrite Forall_forall in Hfor. specialize (Hfor src Hnthc).
    cbn; lia.
Qed.

(* ============================================================================ *)
(* 3. Sub-Arena Constant-Offset Relocation (Incremental Splice & Parallel Merge)*)
(* ============================================================================ *)

Definition shift_opt (delta : nat) (o : option nat) : option nat :=
  option_map (fun x => x + delta) o.

Definition shift_node (node_delta extra_delta : nat) (entry : node_arity * arena_node)
  : node_arity * arena_node :=
  match entry with
  | (Binary, ANode h t l r) =>
      (Binary, ANode h t (shift_opt node_delta l) (shift_opt node_delta r))
  | (Nary, ANode h t s c) =>
      (Nary, ANode h t (shift_opt extra_delta s) c)
  end.

Definition append_relocated (prefix suffix : general_arena) : general_arena :=
  let nd := length (ga_nodes prefix) in
  let ed := length (ga_extra prefix) in
  GArena
    (ga_nodes prefix ++ map (shift_node nd ed) (ga_nodes suffix))
    (ga_extra prefix ++ map (fun c => c + nd) (ga_extra suffix)).

Lemma slice_map_shift (xs ys : list nat) s c nd :
  s + c <= length ys ->
  slice (s + length xs) c (xs ++ map (fun x => x + nd) ys) =
  map (fun x => x + nd) (slice s c ys).
Proof.
  intros Hlen. unfold slice.
  rewrite skipn_app.
  replace (s + length xs - length xs) with s by lia.
  rewrite skipn_all2 by lia. cbn [app].
  rewrite <- firstn_map, <- skipn_map. reflexivity.
Qed.

Theorem splice_relocation_exact prefix suffix :
  arena_wf prefix ->
  arena_wf suffix ->
  arena_wf (append_relocated prefix suffix).
Proof.
  intros Hp Hs idx entry Hnth.
  unfold append_relocated in Hnth; cbn [ga_nodes] in Hnth.
  set (nd := length (ga_nodes prefix)) in *.
  set (ed := length (ga_extra prefix)) in *.
  destruct (lt_dec idx nd) as [Hlt | Hge].
  - rewrite nth_error_app1 in Hnth by exact Hlt.
    specialize (Hp idx entry Hnth).
    destruct entry as [[|] n]; cbn [node_wf ga_extra] in *.
    + exact Hp.
    + destruct (n_left n) as [s|], (n_right n) as [c|]; try contradiction.
      destruct Hp as [Hlen Hfor]. split.
      * unfold append_relocated; cbn [ga_extra]; rewrite length_app; lia.
      * unfold append_relocated; cbn [ga_extra]; rewrite slice_app_prefix by exact Hlen; exact Hfor.
  - rewrite nth_error_app2 in Hnth by lia.
    fold nd in Hnth.
    rewrite nth_error_map in Hnth.
    destruct (nth_error (ga_nodes suffix) (idx - nd)) as [orig|] eqn:Eo; cbn [option_map] in Hnth; [injection Hnth as <- | discriminate].
    specialize (Hs (idx - nd) orig Eo).
    destruct orig as [[|] [h t l r]]; cbn [shift_node node_wf shift_opt n_left n_right] in *.
    + destruct Hs as [HL HR]. split.
      * destruct l as [lv|]; cbn in *; lia.
      * destruct r as [rv|]; cbn in *; lia.
    + destruct l as [s|], r as [c|]; try contradiction.
      destruct Hs as [Hlen Hfor]. cbn [option_map]. split.
      * unfold append_relocated; cbn [ga_extra]; rewrite length_app, length_map; lia.
      * unfold append_relocated; cbn [ga_extra].
        unfold ed. rewrite slice_map_shift by exact Hlen.
        rewrite Forall_map.
        revert Hfor; apply Forall_impl; intros x Hx; lia.
Qed.

(* ============================================================================ *)
(* 4. Synchronizing Recovery Termination & Well-Formedness                      *)
(* ============================================================================ *)

Definition recovery_step_ok (tok_count : nat)
    (step : nat * general_arena -> nat * general_arena) : Prop :=
  forall pos g,
    pos < tok_count ->
    arena_wf g ->
    let '(pos', g') := step (pos, g) in
    pos < pos' /\ pos' <= tok_count /\ arena_wf g'.

Fixpoint run_recovery (fuel tok_count : nat)
    (step : nat * general_arena -> nat * general_arena)
    (pos : nat) (g : general_arena) : nat * general_arena :=
  match fuel with
  | 0 => (pos, g)
  | S f =>
      if Nat.ltb pos tok_count then
        let '(pos', g') := step (pos, g) in
        run_recovery f tok_count step pos' g'
      else
        (pos, g)
  end.

Theorem recovery_progress_and_wf tok_count step :
  recovery_step_ok tok_count step ->
  forall fuel pos g,
    pos <= tok_count ->
    tok_count - pos <= fuel ->
    arena_wf g ->
    let '(pos_end, g_end) := run_recovery fuel tok_count step pos g in
    pos_end = tok_count /\ arena_wf g_end.
Proof.
  intros Hstep fuel. induction fuel as [|f IH]; intros pos g Hle Hfuel Hwf.
  - cbn. split; [lia | exact Hwf].
  - cbn [run_recovery].
    destruct (Nat.ltb pos tok_count) eqn:Hlt.
    + apply Nat.ltb_lt in Hlt.
      specialize (Hstep pos g Hlt Hwf).
      destruct (step (pos, g)) as [pos' g'].
      destruct Hstep as [Hprog [Hbound Hwf']].
      apply IH; [lia | lia | exact Hwf'].
    + apply Nat.ltb_ge in Hlt. split; [lia | exact Hwf].
Qed.

(* ============================================================================ *)
(* 5. AVX2 Lane-Filtered NodeKind Scan Exactness                                *)
(* ============================================================================ *)

Fixpoint scalar_filter_indices (p : nat -> bool) (xs : list nat) (base : nat) : list nat :=
  match xs with
  | [] => []
  | x :: tl =>
      if p x then base :: scalar_filter_indices p tl (S base)
      else scalar_filter_indices p tl (S base)
  end.

Lemma scalar_filter_app p xs ys base :
  scalar_filter_indices p (xs ++ ys) base =
  scalar_filter_indices p xs base ++ scalar_filter_indices p ys (base + length xs).
Proof.
  revert base. induction xs as [|x tl IH]; intros base.
  - cbn. rewrite Nat.add_0_r. reflexivity.
  - cbn [app length scalar_filter_indices].
    rewrite IH. replace (S base + length tl) with (base + S (length tl)) by lia.
    destruct (p x); reflexivity.
Qed.

Lemma scalar_filter_all_false p xs base :
  forallb (fun x => negb (p x)) xs = true ->
  scalar_filter_indices p xs base = [].
Proof.
  revert base. induction xs as [|x tl IH]; intros base Hall; [reflexivity|].
  cbn [forallb] in Hall. apply andb_prop in Hall as [Hx Htl].
  destruct (p x) eqn:Epx; [discriminate|].
  cbn [scalar_filter_indices]. rewrite Epx. apply IH; exact Htl.
Qed.

(**md Block-wise SIMD scan: tests a W-lane block via bitmask; when all W lanes fail
    (mask = 0) skips the entire block without emitting; otherwise drains set bits in
    ascending lane order, then advances by W. *)
Fixpoint block_filter_indices (fuel W : nat) (p : nat -> bool) (xs : list nat) (base : nat) : list nat :=
  match fuel with
  | 0 => scalar_filter_indices p xs base
  | S f =>
      match xs with
      | [] => []
      | _ =>
          let blk := firstn W xs in
          let rest := skipn W xs in
          let emitted :=
            if forallb (fun x => negb (p x)) blk then []
            else scalar_filter_indices p blk base in
          emitted ++ block_filter_indices f W p rest (base + length blk)
      end
  end.

Theorem simd_lane_filter_exact fuel W p xs base :
  block_filter_indices fuel W p xs base = scalar_filter_indices p xs base.
Proof.
  revert xs base. induction fuel as [|f IH]; intros xs base; [reflexivity|].
  destruct xs as [|x tl]; [reflexivity|].
  cbn [block_filter_indices].
  rewrite IH.
  set (blk := firstn W (x :: tl)).
  set (rest := skipn W (x :: tl)).
  assert (Hsplit : x :: tl = blk ++ rest) by (symmetry; apply firstn_skipn).
  destruct (forallb (fun y => negb (p y)) blk) eqn:Hall.
  - cbn [app].
    rewrite Hsplit. rewrite scalar_filter_app.
    rewrite (scalar_filter_all_false p blk base Hall). reflexivity.
  - rewrite Hsplit. rewrite scalar_filter_app. reflexivity.
Qed.

(* ============================================================================ *)
(* 6. Bit-Parallel Reachability Soundness, Monotonicity & Completeness          *)
(* ============================================================================ *)

Definition reach_step (n : nat) (parent reft : nat -> option nat) (bits : nat -> bool) : nat -> bool :=
  fun i =>
    bits i ||
    (match parent i with Some p => bits p | None => false end) ||
    existsb (fun u => bits u && match reft u with Some t => Nat.eqb t i | None => false end) (seq 0 n).

Fixpoint reach_iter (k n : nat) (parent reft : nat -> option nat) (seeds : nat -> bool) : nat -> bool :=
  match k with
  | 0 => seeds
  | S k' => reach_step n parent reft (reach_iter k' n parent reft seeds)
  end.

Inductive reaches_from (n : nat) (parent reft : nat -> option nat) (seeds : nat -> bool) : nat -> Prop :=
  | RF_Seed : forall i, seeds i = true -> reaches_from n parent reft seeds i
  | RF_Child : forall i p, parent i = Some p -> reaches_from n parent reft seeds p -> reaches_from n parent reft seeds i
  | RF_Ref : forall u i, u < n -> reft u = Some i -> reaches_from n parent reft seeds u -> reaches_from n parent reft seeds i.

Lemma reach_step_mono n parent reft bits i :
  bits i = true -> reach_step n parent reft bits i = true.
Proof.
  intros H. unfold reach_step. rewrite H. reflexivity.
Qed.

Lemma reach_iter_mono k1 k2 n parent reft seeds i :
  k1 <= k2 ->
  reach_iter k1 n parent reft seeds i = true ->
  reach_iter k2 n parent reft seeds i = true.
Proof.
  intros Hle. induction Hle; intros H; [exact H|].
  cbn [reach_iter]. apply reach_step_mono, IHHle, H.
Qed.

Theorem bit_parallel_reach_exact n parent reft seeds i :
  reaches_from n parent reft seeds i <-> exists k, reach_iter k n parent reft seeds i = true.
Proof.
  split.
  - intros Hr. induction Hr as [i Hs | i p Hp _ [k Hk] | u i Hu Href _ [k Hk]].
    + exists 0. exact Hs.
    + exists (S k). cbn [reach_iter]. unfold reach_step.
      rewrite Hp, Hk, orb_true_r. reflexivity.
    + exists (S k). cbn [reach_iter]. unfold reach_step.
      apply orb_true_iff; right.
      apply existsb_exists. exists u. split.
      * apply in_seq. lia.
      * rewrite Hk, Href, Nat.eqb_refl. reflexivity.
  - intros [k Hk]. revert i Hk.
    induction k as [|k IH]; intros i Hk.
    + apply RF_Seed. exact Hk.
    + cbn [reach_iter] in Hk. unfold reach_step in Hk.
      apply orb_true_iff in Hk as [H1 | Href].
      * apply orb_true_iff in H1 as [Hold | Hpar].
        -- apply IH; exact Hold.
        -- destruct (parent i) as [p|] eqn:Ep; [|discriminate].
           apply (RF_Child n parent reft seeds i p Ep). apply IH; exact Hpar.
      * apply existsb_exists in Href as [u [Hin Hand]].
        apply in_seq in Hin. apply andb_prop in Hand as [Hu Ht].
        destruct (reft u) as [t|] eqn:Eref; [|discriminate].
        apply Nat.eqb_eq in Ht. subst t.
        apply (RF_Ref n parent reft seeds u i ltac:(lia) Eref).
        apply IH; exact Hu.
Qed.

(* ============================================================================ *)
(* 7. Monotone Baker Enrichment Append & Bitset Mask Preservation               *)
(* ============================================================================ *)

Definition mask_bits_below (sn : nat) (bits : nat -> bool) : nat -> bool :=
  fun i => if Nat.ltb i sn then bits i else false.

Theorem monotone_baker_append_wf sn k (par : nat -> option nat) (orig : nat -> nat) (bits : nat -> bool) :
  parent_postorder sn par ->
  (forall j, j < k -> orig j < sn) ->
  let par' := fun i => if Nat.ltb i sn then par i else if Nat.ltb i (sn + k) then Some (orig (i - sn)) else None in
  let prov := map (fun j => PhgEdge (orig j) (sn + j) 0) (seq 0 k) in
  parent_postorder sn par' /\
  (forall i, i < sn + k -> match par' i with None => True | Some p => p < sn end) /\
  Forall (fun e => e_target e < sn /\ sn <= e_source e /\ e_source e < sn + k) prov /\
  (forall i, i < sn -> mask_bits_below sn bits i = bits i) /\
  (forall i, sn <= i -> mask_bits_below sn bits i = false).
Proof.
  intros Hpo Horig par' prov.
  split; [| split; [| split; [| split]]].
  - intros i p Hi Ep. unfold par' in Ep.
    destruct (Nat.ltb_spec i sn); [|lia].
    exact (Hpo i p Hi Ep).
  - intros i Hi. unfold par'.
    destruct (Nat.ltb_spec i sn) as [Hlt | Hge].
    + destruct (par i) as [p|] eqn:Ep; [|exact I].
      destruct (Hpo i p Hlt Ep); lia.
    + destruct (Nat.ltb_spec i (sn + k)); [|lia].
      apply Horig; lia.
  - unfold prov. apply Forall_forall. intros e Hin.
    apply in_map_iff in Hin as [j [<- Hj]].
    apply in_seq in Hj. cbn.
    split; [apply Horig; lia | lia].
  - intros i Hi. unfold mask_bits_below.
    destruct (Nat.ltb_spec i sn); [reflexivity | lia].
  - intros i Hi. unfold mask_bits_below.
    destruct (Nat.ltb_spec i sn); [lia | reflexivity].
Qed.

(* ============================================================================ *)
(* 8. Abelian Measure Group Algebra (Canonical Sparse Exponent Vectors)         *)
(* ============================================================================ *)

Definition dim_vec := list (nat * Z).

Fixpoint dim_wf_above (lo : nat) (v : dim_vec) : Prop :=
  match v with
  | [] => True
  | (b, e) :: tl => lo <= b /\ e <> 0%Z /\ dim_wf_above (S b) tl
  end.

Definition dim_wf (v : dim_vec) : Prop := dim_wf_above 0 v.

Fixpoint dim_exp (v : dim_vec) (k : nat) : Z :=
  match v with
  | [] => 0%Z
  | (b, e) :: tl => if Nat.eqb b k then e else dim_exp tl k
  end.

Lemma dim_wf_above_mono lo1 lo2 v :
  lo1 <= lo2 -> dim_wf_above lo2 v -> dim_wf_above lo1 v.
Proof.
  intros Hle Hwf. destruct v as [|[b e] tl]; [exact I|].
  destruct Hwf as [Hb [He Htl]]. repeat split; [lia | exact He | exact Htl].
Qed.

Lemma dim_exp_above_zero lo v k :
  dim_wf_above lo v -> k < lo -> dim_exp v k = 0%Z.
Proof.
  revert lo. induction v as [|[b e] tl IH]; intros lo Hwf Hlt; [reflexivity|].
  destruct Hwf as [Hb [_ Htl]]. cbn [dim_exp].
  destruct (Nat.eqb_spec b k); [lia|].
  apply (IH (S b) Htl); lia.
Qed.

Lemma dim_wf_ext lo v1 v2 :
  dim_wf_above lo v1 ->
  dim_wf_above lo v2 ->
  (forall k, dim_exp v1 k = dim_exp v2 k) ->
  v1 = v2.
Proof.
  revert lo v2. induction v1 as [|[b1 e1] t1 IH]; intros lo v2 H1 H2 Hext.
  - destruct v2 as [|[b2 e2] t2]; [reflexivity|].
    destruct H2 as [_ [He2 _]].
    specialize (Hext b2). cbn [dim_exp] in Hext. rewrite Nat.eqb_refl in Hext. lia.
  - destruct v2 as [|[b2 e2] t2].
    + destruct H1 as [_ [He1 _]].
      specialize (Hext b1). cbn [dim_exp] in Hext. rewrite Nat.eqb_refl in Hext. lia.
    + destruct H1 as [Hb1 [He1 Ht1]]. destruct H2 as [Hb2 [He2 Ht2]].
      destruct (Nat.compare_spec b1 b2) as [-> | Hlt | Hgt].
      * assert (e1 = e2).
        { specialize (Hext b2). cbn [dim_exp] in Hext. rewrite Nat.eqb_refl in Hext. exact Hext. }
        subst e2. f_equal.
        apply (IH (S b2) t2 Ht1 Ht2). intros k.
        destruct (Nat.eqb_spec b2 k) as [<- | Hne].
        -- rewrite (dim_exp_above_zero (S b2) t1 b2 Ht1 ltac:(lia)).
           rewrite (dim_exp_above_zero (S b2) t2 b2 Ht2 ltac:(lia)). reflexivity.
        -- specialize (Hext k). cbn [dim_exp] in Hext.
           destruct (Nat.eqb_spec b2 k); [lia | exact Hext].
      * specialize (Hext b1). cbn [dim_exp] in Hext.
        rewrite Nat.eqb_refl in Hext.
        destruct (Nat.eqb_spec b2 b1); [lia|].
        rewrite (dim_exp_above_zero (S b2) t2 b1 Ht2 ltac:(lia)) in Hext. lia.
      * specialize (Hext b2). cbn [dim_exp] in Hext.
        rewrite Nat.eqb_refl in Hext.
        destruct (Nat.eqb_spec b1 b2); [lia|].
        rewrite (dim_exp_above_zero (S b1) t1 b2 Ht1 ltac:(lia)) in Hext. lia.
Qed.

Fixpoint dim_mul_aux (fuel : nat) (v1 v2 : dim_vec) : dim_vec :=
  match fuel with
  | 0 => []
  | S f =>
      match v1, v2 with
      | [], _ => v2
      | _, [] => v1
      | (b1, e1) :: t1, (b2, e2) :: t2 =>
          match Nat.compare b1 b2 with
          | Lt => (b1, e1) :: dim_mul_aux f t1 v2
          | Gt => (b2, e2) :: dim_mul_aux f v1 t2
          | Eq =>
              let s := (e1 + e2)%Z in
              if Z.eqb s 0%Z then dim_mul_aux f t1 t2
              else (b1, s) :: dim_mul_aux f t1 t2
          end
      end
  end.

Definition dim_mul (v1 v2 : dim_vec) : dim_vec :=
  dim_mul_aux (S (length v1 + length v2)) v1 v2.

Fixpoint dim_neg (v : dim_vec) : dim_vec :=
  match v with
  | [] => []
  | (b, e) :: tl => (b, Z.opp e) :: dim_neg tl
  end.

Definition dim_div (v1 v2 : dim_vec) : dim_vec := dim_mul v1 (dim_neg v2).

Lemma dim_mul_aux_wf fuel lo v1 v2 :
  length v1 + length v2 < fuel ->
  dim_wf_above lo v1 ->
  dim_wf_above lo v2 ->
  dim_wf_above lo (dim_mul_aux fuel v1 v2).
Proof.
  revert lo v1 v2. induction fuel as [|f IH]; intros lo v1 v2 Hlen H1 H2; [lia|].
  destruct v1 as [|[b1 e1] t1]; [exact H2|].
  destruct v2 as [|[b2 e2] t2]; [exact H1|].
  cbn [dim_mul_aux]. cbn [length] in Hlen.
  destruct H1 as [Hb1 [He1 Ht1]]. destruct H2 as [Hb2 [He2 Ht2]].
  destruct (Nat.compare_spec b1 b2) as [-> | Hlt | Hgt].
  - destruct (Z.eqb_spec (e1 + e2) 0) as [Hz | Hnz].
    + apply dim_wf_above_mono with (lo2 := S b2); [lia|].
      apply IH; [lia | exact Ht1 | exact Ht2].
    + repeat split; [lia | exact Hnz | apply IH; [lia | exact Ht1 | exact Ht2]].
  - repeat split; [lia | exact He1 |].
    apply IH; [cbn [length]; lia | exact Ht1 |].
    repeat split; [lia | exact He2 | exact Ht2].
  - repeat split; [lia | exact He2 |].
    apply IH; [cbn [length]; lia | | exact Ht2].
    repeat split; [lia | exact He1 | exact Ht1].
Qed.

Lemma dim_mul_aux_exp fuel lo v1 v2 k :
  length v1 + length v2 < fuel ->
  dim_wf_above lo v1 ->
  dim_wf_above lo v2 ->
  dim_exp (dim_mul_aux fuel v1 v2) k = (dim_exp v1 k + dim_exp v2 k)%Z.
Proof.
  revert lo v1 v2. induction fuel as [|f IH]; intros lo v1 v2 Hlen H1 H2; [lia|].
  destruct v1 as [|[b1 e1] t1]; [cbn; lia|].
  destruct v2 as [|[b2 e2] t2]; [cbn; lia|].
  cbn [dim_mul_aux]. cbn [length] in Hlen.
  destruct H1 as [Hb1 [He1 Ht1]]. destruct H2 as [Hb2 [He2 Ht2]].
  destruct (Nat.compare_spec b1 b2) as [-> | Hlt | Hgt].
  - destruct (Z.eqb_spec (e1 + e2) 0) as [Hz | Hnz].
    + rewrite (IH (S b2) t1 t2 ltac:(lia) Ht1 Ht2).
      cbn [dim_exp]. destruct (Nat.eqb_spec b2 k) as [<- | Hne].
      * rewrite (dim_exp_above_zero (S b2) t1 b2 Ht1 ltac:(lia)).
        rewrite (dim_exp_above_zero (S b2) t2 b2 Ht2 ltac:(lia)). lia.
      * reflexivity.
    + cbn [dim_exp]. rewrite (IH (S b2) t1 t2 ltac:(lia) Ht1 Ht2).
      destruct (Nat.eqb_spec b2 k); reflexivity.
  - cbn [dim_exp].
    assert (H2' : dim_wf_above (S b1) ((b2, e2) :: t2)) by (repeat split; [lia | exact He2 | exact Ht2]).
    rewrite (IH (S b1) t1 ((b2, e2) :: t2) ltac:(cbn [length]; lia) Ht1 H2').
    cbn [dim_exp]. destruct (Nat.eqb_spec b1 k) as [<- | Hne].
    + destruct (Nat.eqb_spec b2 b1); [lia|].
      rewrite (dim_exp_above_zero (S b2) t2 b1 Ht2 ltac:(lia)). lia.
    + reflexivity.
  - cbn [dim_exp].
    assert (H1' : dim_wf_above (S b2) ((b1, e1) :: t1)) by (repeat split; [lia | exact He1 | exact Ht1]).
    rewrite (IH (S b2) ((b1, e1) :: t1) t2 ltac:(cbn [length]; lia) H1' Ht2).
    cbn [dim_exp]. destruct (Nat.eqb_spec b2 k) as [<- | Hne].
    + destruct (Nat.eqb_spec b1 b2); [lia|].
      rewrite (dim_exp_above_zero (S b1) t1 b2 Ht1 ltac:(lia)). lia.
    + reflexivity.
Qed.

Lemma dim_neg_wf lo v : dim_wf_above lo v -> dim_wf_above lo (dim_neg v).
Proof.
  revert lo. induction v as [|[b e] tl IH]; intros lo H; [exact I|].
  destruct H as [Hb [He Htl]]. cbn [dim_neg]. repeat split; [lia | lia | apply IH; exact Htl].
Qed.

Lemma dim_neg_exp v k : dim_exp (dim_neg v) k = Z.opp (dim_exp v k).
Proof.
  induction v as [|[b e] tl IH]; [reflexivity|].
  cbn [dim_neg dim_exp]. destruct (Nat.eqb b k); [reflexivity | exact IH].
Qed.

Lemma dim_mul_wf v1 v2 : dim_wf v1 -> dim_wf v2 -> dim_wf (dim_mul v1 v2).
Proof.
  intros H1 H2. unfold dim_wf, dim_mul. apply dim_mul_aux_wf; [lia | exact H1 | exact H2].
Qed.

Lemma dim_mul_exp v1 v2 k :
  dim_wf v1 -> dim_wf v2 ->
  dim_exp (dim_mul v1 v2) k = (dim_exp v1 k + dim_exp v2 k)%Z.
Proof.
  intros H1 H2. unfold dim_mul. apply (dim_mul_aux_exp (S (length v1 + length v2)) 0 v1 v2 k ltac:(lia) H1 H2).
Qed.

Theorem measure_group_abelian v1 v2 v3 :
  dim_wf v1 -> dim_wf v2 -> dim_wf v3 ->
  dim_wf (dim_mul v1 v2) /\
  dim_mul v1 v2 = dim_mul v2 v1 /\
  dim_mul (dim_mul v1 v2) v3 = dim_mul v1 (dim_mul v2 v3) /\
  dim_mul v1 (dim_neg v1) = [] /\
  dim_mul (dim_div v1 v2) v2 = v1.
Proof.
  intros H1 H2 H3.
  assert (Hwf12 : dim_wf (dim_mul v1 v2)) by (apply dim_mul_wf; auto).
  assert (Hwf21 : dim_wf (dim_mul v2 v1)) by (apply dim_mul_wf; auto).
  assert (Hwf23 : dim_wf (dim_mul v2 v3)) by (apply dim_mul_wf; auto).
  assert (HwfNeg1 : dim_wf (dim_neg v1)) by (apply dim_neg_wf; exact H1).
  assert (HwfNeg2 : dim_wf (dim_neg v2)) by (apply dim_neg_wf; exact H2).
  assert (HwfDiv : dim_wf (dim_div v1 v2)) by (unfold dim_div; apply dim_mul_wf; auto).
  split; [exact Hwf12 | split; [| split; [| split]]].
  - apply (dim_wf_ext 0 _ _ Hwf12 Hwf21). intros k.
    rewrite (dim_mul_exp v1 v2 k H1 H2), (dim_mul_exp v2 v1 k H2 H1). lia.
  - apply (dim_wf_ext 0 _ _ (dim_mul_wf _ _ Hwf12 H3) (dim_mul_wf _ _ H1 Hwf23)). intros k.
    rewrite (dim_mul_exp _ v3 k Hwf12 H3), (dim_mul_exp v1 v2 k H1 H2).
    rewrite (dim_mul_exp v1 _ k H1 Hwf23), (dim_mul_exp v2 v3 k H2 H3). lia.
  - apply (dim_wf_ext 0 _ [] (dim_mul_wf _ _ H1 HwfNeg1) I). intros k.
    rewrite (dim_mul_exp v1 (dim_neg v1) k H1 HwfNeg1), dim_neg_exp. cbn [dim_exp]. lia.
  - apply (dim_wf_ext 0 _ _ (dim_mul_wf _ _ HwfDiv H2) H1). intros k.
    rewrite (dim_mul_exp (dim_div v1 v2) v2 k HwfDiv H2).
    unfold dim_div. rewrite (dim_mul_exp v1 (dim_neg v2) k H1 HwfNeg2), dim_neg_exp. lia.
Qed.

(** * Phase 3: Continuation Frame Alignment, Decision-Tree Exhaustiveness & Region Nesting *)

(** ** 7. Continuation Frame Layout Alignment & Non-Overlap *)

Definition align_up (off al : nat) : nat :=
  if al <=? 1 then off else ((off + al - 1) / al) * al.

Lemma align_up_ge : forall off al, off <= align_up off al.
Proof.
  intros off al. unfold align_up.
  destruct (al <=? 1) eqn:Hle.
  - lia.
  - apply Nat.leb_gt in Hle.
    pose proof (Nat.div_mod (off + al - 1) al ltac:(lia)) as Hdm.
    pose proof (Nat.mod_upper_bound (off + al - 1) al ltac:(lia)) as Hmod.
    nia.
Qed.

Lemma align_up_mod : forall off al, al > 0 -> align_up off al mod al = 0.
Proof.
  intros off al Hal. unfold align_up.
  destruct (al <=? 1) eqn:Hle.
  - apply Nat.leb_le in Hle.
    assert (Hal1 : al = 1) by lia. subst.
    apply Nat.mod_1_r.
  - apply Nat.leb_gt in Hle.
    apply Nat.Div0.mod_mul.
Qed.

Fixpoint place_slots (cur_off : nat) (specs : list (nat * nat))
  : list (nat * nat * nat) * nat :=
  match specs with
  | nil => (nil, cur_off)
  | (sz, al) :: rest =>
      let off := align_up cur_off al in
      let '(placed, final_off) := place_slots (off + sz) rest in
      ((off, sz, al) :: placed, final_off)
  end.

Fixpoint slots_wf (lo hi : nat) (placed : list (nat * nat * nat)) : Prop :=
  match placed with
  | nil => lo <= hi
  | (off, sz, al) :: rest =>
      lo <= off /\ sz > 0 /\ al > 0 /\ off mod al = 0 /\ off + sz <= hi /\
      slots_wf (off + sz) hi rest
  end.

Lemma slots_wf_weaken_hi :
  forall placed lo hi hi',
    hi <= hi' ->
    slots_wf lo hi placed ->
    slots_wf lo hi' placed.
Proof.
  induction placed as [| [[off sz] al] rest IH]; intros lo hi hi' Hle Hwf; simpl in *.
  - lia.
  - destruct Hwf as [Hlo [Hsz [Hal [Hmod [Hhi Hrest]]]]].
    repeat split; try lia; try assumption.
    eapply IH; eauto.
Qed.

Lemma place_slots_wf :
  forall specs cur_off placed end_off,
    Forall (fun p => fst p > 0 /\ snd p > 0) specs ->
    place_slots cur_off specs = (placed, end_off) ->
    cur_off <= end_off /\ slots_wf cur_off end_off placed.
Proof.
  induction specs as [| [sz al] rest IH]; intros cur_off placed end_off Hfa Hpl; simpl in *.
  - inversion Hpl; subst; simpl; split; lia.
  - inversion Hfa as [| ? ? [Hsz Hal] Hrest]; subst.
    destruct (place_slots (align_up cur_off al + sz) rest) as [p' e'] eqn:Hrec.
    inversion Hpl; subst.
    destruct (IH _ _ _ Hrest Hrec) as [Hle Hwf'].
    pose proof (align_up_ge cur_off al) as Hge.
    pose proof (align_up_mod cur_off al Hal) as Hmod.
    split; [lia |].
    simpl.
    split; [exact Hge |].
    split; [exact Hsz |].
    split; [exact Hal |].
    split; [exact Hmod |].
    split; [lia | exact Hwf'].
Qed.

Theorem continuation_frame_layout_wf :
  forall specs placed end_off frame_align,
    frame_align > 0 ->
    Forall (fun p => fst p > 0 /\ snd p > 0) specs ->
    place_slots 4 specs = (placed, end_off) ->
    let total_bytes := align_up end_off frame_align in
    4 <= total_bytes /\
    total_bytes mod frame_align = 0 /\
    slots_wf 4 total_bytes placed.
Proof.
  intros specs placed end_off frame_align Hfa Hspecs Hpl total_bytes.
  destruct (place_slots_wf specs 4 placed end_off Hspecs Hpl) as [Hle Hwf].
  pose proof (align_up_ge end_off frame_align) as Hge.
  pose proof (align_up_mod end_off frame_align Hfa) as Hmod.
  unfold total_bytes.
  split; [lia |].
  split; [exact Hmod |].
  eapply slots_wf_weaken_hi; [exact Hge | exact Hwf].
Qed.

(** ** 8. Flat Decision-Tree Pattern Matching Exhaustiveness *)

Inductive DTree : Type :=
| DLeaf (arm : nat)
| DTrap
| DSwitchTag (expected_tag : nat) (on_match : DTree) (on_miss : DTree).

Fixpoint eval_dtree (dt : DTree) (t : nat) : option nat :=
  match dt with
  | DLeaf arm => Some arm
  | DTrap => None
  | DSwitchTag expected on_match on_miss =>
      if t =? expected then eval_dtree on_match t else eval_dtree on_miss t
  end.

Fixpoint compile_tag_switch (arms : list (nat * nat)) (fallback : option nat) : DTree :=
  match arms with
  | nil =>
      match fallback with
      | Some arm => DLeaf arm
      | None => DTrap
      end
  | (tag, arm) :: rest =>
      DSwitchTag tag (DLeaf arm) (compile_tag_switch rest fallback)
  end.

Lemma compile_tag_switch_wildcard :
  forall arms arm t,
    exists r, eval_dtree (compile_tag_switch arms (Some arm)) t = Some r.
Proof.
  induction arms as [| [tg ar] rest IH]; intros arm t; simpl.
  - exists arm. reflexivity.
  - destruct (t =? tg).
    + exists ar. reflexivity.
    + apply IH.
Qed.

Lemma compile_tag_switch_in_arms :
  forall arms fallback t,
    Exists (fun p => fst p = t) arms ->
    exists r, eval_dtree (compile_tag_switch arms fallback) t = Some r.
Proof.
  induction arms as [| [tg ar] rest IH]; intros fallback t Hex; simpl in *.
  - inversion Hex.
  - destruct (Nat.eqb_spec t tg) as [Heq | Hneq].
    + exists ar. reflexivity.
    + inversion Hex as [? ? Heq' | ? ? Hrest].
      * simpl in Heq'. exfalso. apply Hneq. symmetry. exact Heq'.
      * apply IH. exact Hrest.
Qed.

Theorem decision_tree_exhaustive_sound :
  forall num_cases arms fallback,
    ((forall t, t < num_cases -> Exists (fun p => fst p = t) arms) \/ fallback <> None) ->
    forall t, t < num_cases ->
      exists arm, eval_dtree (compile_tag_switch arms fallback) t = Some arm.
Proof.
  intros num_cases arms fallback [Hcov | Hwild] t Ht.
  - apply compile_tag_switch_in_arms. apply Hcov. exact Ht.
  - destruct fallback as [arm |].
    + apply compile_tag_switch_wildcard.
    + exfalso. apply Hwild. reflexivity.
Qed.

(** ** 9. Escape-Driven Region Nesting & Non-Dangling Safety *)

Inductive PhgEscClass : Type :=
| EscLocalStack
| EscArena
| EscReturned
| EscGlobalRoot.

Definition scope_ancestor (parent_scope : nat -> nat) (k : nat) (u r : nat) : Prop :=
  Nat.iter k parent_scope u = r.

Definition region_safe_alloc (parent_scope : nat -> nat) (esc : nat -> PhgEscClass)
    (region_scope alloc_node : nat) : Prop :=
  (exists k, scope_ancestor parent_scope k alloc_node region_scope) /\
  esc alloc_node <> EscReturned /\
  esc alloc_node <> EscGlobalRoot.

Definition dangles_at_exit (esc : nat -> PhgEscClass) (alloc_node : nat) : Prop :=
  esc alloc_node = EscReturned \/ esc alloc_node = EscGlobalRoot.

Lemma scope_ancestor_trans :
  forall parent_scope k1 k2 a b c,
    scope_ancestor parent_scope k1 a b ->
    scope_ancestor parent_scope k2 b c ->
    scope_ancestor parent_scope (k2 + k1) a c.
Proof.
  intros parent_scope k1 k2 a b c H1 H2.
  unfold scope_ancestor in *.
  rewrite Nat.iter_add. rewrite H1. exact H2.
Qed.

Theorem region_interval_well_nested :
  forall parent_scope esc child_region parent_region allocs,
    (exists kc, scope_ancestor parent_scope kc child_region parent_region) ->
    Forall (region_safe_alloc parent_scope esc child_region) allocs ->
    (forall a, In a allocs -> ~ dangles_at_exit esc a) /\
    Forall (region_safe_alloc parent_scope esc parent_region) allocs.
Proof.
  intros parent_scope esc child_region parent_region allocs [kc Hkc] Hfa.
  split.
  - intros a Hin [Hret | Hglob].
    + rewrite Forall_forall in Hfa.
      destruct (Hfa a Hin) as [_ [Hnr _]]. exact (Hnr Hret).
    + rewrite Forall_forall in Hfa.
      destruct (Hfa a Hin) as [_ [_ Hng]]. exact (Hng Hglob).
  - rewrite Forall_forall in *.
    intros a Hin.
    destruct (Hfa a Hin) as [[ka Hka] [Hnr Hng]].
    split.
    + exists (kc + ka). eapply scope_ancestor_trans; eauto.
    + split; assumption.
Qed.

(** * Phase 4: Direct Postorder SSA Dominance & Reachable Emission Closure *)

(** ** 10. Postorder Single-Pass SSA Def-Before-Use *)

(** During an ascending single-pass MLIR emission sweep `0 .. sn - 1`, at step `k`
    every node `i < k` has already been emitted into the flat SSA value table.
    Because `arena_wf` guarantees every structural child `c` of node `p` satisfies
    `c < p`, emitting `p` never encounters an undefined child operand — eliminating
    both multi-pass def-use discovery and Huet zipper navigation. *)

Definition ssa_defined_before (step idx : nat) : Prop := idx < step.

Definition emit_step_operands_defined (children : nat -> list nat) (step : nat) : Prop :=
  forall c, In c (children step) -> ssa_defined_before step c.

Theorem postorder_ssa_def_before_use :
  forall sn children,
    (forall p c, p < sn -> In c (children p) -> c < p) ->
    (forall p, p < sn -> emit_step_operands_defined children p) /\
    (forall p c, p < sn -> In c (children p) -> ssa_defined_before sn c).
Proof.
  intros sn children Hwf.
  split.
  - intros p Hp c Hin. unfold ssa_defined_before.
    apply Hwf; assumption.
  - intros p c Hp Hin. unfold ssa_defined_before.
    specialize (Hwf p c Hp Hin). lia.
Qed.

(** ** 11. Reachability-Filtered Module Emission Closure *)

(** Restricting MLIR function emission to nodes in a fixed-point `Reachable` set
    that is closed under `ref_target` guarantees every emitted `func.call` target
    is itself emitted in the module (zero dangling callee symbols). *)

Definition emitted_module_closed
    (sn : nat) (reach : nat -> bool) (ref_target : nat -> option nat) : Prop :=
  forall u v,
    u < sn ->
    reach u = true ->
    ref_target u = Some v ->
    v < sn /\ reach v = true.

Theorem reachable_closure_emission_closed :
  forall sn reach ref_target,
    (forall u v, u < sn -> reach u = true -> ref_target u = Some v -> v < sn /\ reach v = true) ->
    emitted_module_closed sn reach ref_target /\
    (forall u v,
      u < sn ->
      In u (filter reach (seq 0 sn)) ->
      ref_target u = Some v ->
      In v (filter reach (seq 0 sn))).
Proof.
  intros sn reach ref_target Hclosed.
  split.
  - exact Hclosed.
  - intros u v Hu Hin Href.
    apply filter_In in Hin. destruct Hin as [_ Hru].
    destruct (Hclosed u v Hu Hru Href) as [Hv Hrv].
    apply filter_In. split.
    + apply in_seq. lia.
    + exact Hrv.
Qed.

(** * Phase 5: Executable Closure Layout, Lazy Memoization, & SMT Guard Elision *)

(** ** 12. Closure Capture Pack/Unpack Disjointness & Round-Trip Soundness *)

(** Packing aligned capture slots after the 8-byte closure header produces pairwise
    disjoint, in-bounds slots; writing each captured value to its assigned offset
    recovers the exact value on unpack without clobbering any earlier slot. *)

Definition mem_write (m : nat -> Z) (off : nat) (v : Z) : nat -> Z :=
  fun addr => if addr =? off then v else m addr.

Fixpoint pack_captures (m : nat -> Z) (entries : list (nat * Z)) : nat -> Z :=
  match entries with
  | nil => m
  | (off, v) :: rest => pack_captures (mem_write m off v) rest
  end.

Fixpoint strictly_increasing_offsets (lo : nat) (entries : list (nat * Z)) : Prop :=
  match entries with
  | nil => True
  | (off, _) :: rest => lo <= off /\ strictly_increasing_offsets (S off) rest
  end.

Lemma pack_captures_preserves_below :
  forall entries m lo addr,
    strictly_increasing_offsets lo entries ->
    addr < lo ->
    pack_captures m entries addr = m addr.
Proof.
  induction entries as [| [off v] rest IH]; intros m lo addr Hinc Hlt; simpl in *.
  - reflexivity.
  - destruct Hinc as [Hlo Hrest].
    rewrite IH with (lo := S off); [| exact Hrest | lia].
    unfold mem_write.
    destruct (Nat.eqb_spec addr off) as [Heq | Hneq]; [lia | reflexivity].
Qed.

Lemma pack_captures_lookup :
  forall entries m lo off v,
    strictly_increasing_offsets lo entries ->
    In (off, v) entries ->
    pack_captures m entries off = v.
Proof.
  induction entries as [| [o0 v0] rest IH]; intros m lo off v Hinc Hin; simpl in *.
  - contradiction.
  - destruct Hinc as [Hlo Hrest].
    destruct Hin as [Heq | Hin'].
    + inversion Heq; subst.
      rewrite pack_captures_preserves_below with (lo := S off); [| exact Hrest | lia].
      unfold mem_write. rewrite Nat.eqb_refl. reflexivity.
    + apply IH with (lo := S o0); assumption.
Qed.

Lemma slots_wf_strictly_increasing :
  forall placed vals lo hi,
    slots_wf lo hi placed ->
    length placed = length vals ->
    strictly_increasing_offsets lo (combine (map (fun s => fst (fst s)) placed) vals).
Proof.
  induction placed as [| [[off sz] al] rest IH]; intros [| v vrest] lo hi Hwf Hlen; simpl in *; try discriminate; try exact I.
  destruct Hwf as [Hlo [Hsz [Hal [Hmod [Hhi Hrest]]]]].
  split; [exact Hlo |].
  assert (Hweak : slots_wf (S off) hi rest).
  { clear - Hsz Hrest.
    destruct rest as [| [[o2 s2] a2] r2]; simpl in *; [lia |].
    destruct Hrest as [H1 [H2 [H3 [H4 [H5 H6]]]]].
    repeat split; try lia; assumption. }
  apply IH with (hi := hi); [exact Hweak | lia].
Qed.

Theorem closure_capture_layout_sound :
  forall specs placed end_off env_align vals m,
    env_align > 0 ->
    Forall (fun p => fst p > 0 /\ snd p > 0) specs ->
    place_slots 8 specs = (placed, end_off) ->
    length placed = length vals ->
    let total_bytes := align_up end_off env_align in
    let entries := combine (map (fun s => fst (fst s)) placed) vals in
    8 <= total_bytes /\
    total_bytes mod env_align = 0 /\
    slots_wf 8 total_bytes placed /\
    (forall off v, In (off, v) entries -> pack_captures m entries off = v).
Proof.
  intros specs placed end_off env_align vals m Halign Hspecs Hpl Hlen total_bytes entries.
  destruct (place_slots_wf specs 8 placed end_off Hspecs Hpl) as [Hle Hwf].
  pose proof (align_up_ge end_off env_align) as Hge.
  pose proof (align_up_mod end_off env_align Halign) as Hmod.
  assert (Hwf_tot : slots_wf 8 total_bytes placed).
  { eapply slots_wf_weaken_hi; [exact Hge | exact Hwf]. }
  repeat split; try lia; try exact Hmod; try exact Hwf_tot.
  intros off v Hin.
  eapply pack_captures_lookup with (lo := 8).
  - apply slots_wf_strictly_increasing with (hi := total_bytes); assumption.
  - exact Hin.
Qed.

(** ** 13. Lazy Thunk State-Tag Memoization Idempotence *)

(** A `LazyFrame` guarded by `StateTag` (`0 = Unforced`, `1 = Forced`) executes the
    thunk producer body at most once and returns the identical cached result across
    any positive number `S k` of `Lazy.force` invocations. *)

Record LazyFrame (A : Type) : Type := mkLazyFrame {
  lf_tag : nat;
  lf_cached : A;
  lf_evals : nat
}.

Definition lazy_force {A : Type} (body : A) (f : LazyFrame A) : LazyFrame A :=
  if lf_tag A f =? 0 then mkLazyFrame A 1 body (S (lf_evals A f))
  else f.

Lemma lazy_force_forced_fixpoint :
  forall (A : Type) (body v : A) (c : nat),
    lazy_force body (mkLazyFrame A 1 v c) = mkLazyFrame A 1 v c.
Proof.
  intros A body v c. reflexivity.
Qed.

Theorem lazy_memo_idempotent :
  forall (A : Type) (body init : A) (k : nat),
    let f0 := mkLazyFrame A 0 init 0 in
    let fk := Nat.iter (S k) (lazy_force body) f0 in
    lf_tag A fk = 1 /\ lf_cached A fk = body /\ lf_evals A fk = 1.
Proof.
  intros A body init k.
  induction k as [| k' IH]; simpl.
  - repeat split; reflexivity.
  - simpl in IH.
    destruct (lazy_force body (Nat.iter k' (lazy_force body) (mkLazyFrame A 0 init 0))) as [tg ca ev] eqn:Heq.
    destruct IH as [Htg [Hca Hev]]; simpl in *; subst.
    repeat split; reflexivity.
Qed.

(** ** 14. Proof-Carrying SMT (`cvc5`) Guard Elision Soundness *)

(** Eliding a runtime `cf.assert` guard when the SMT negation `~ safe e` is `unsat`
    (no counterexample valuation exists) is observationally identical to executing
    the guarded check for every input environment `e`. *)

Definition exec_guarded {Env Res : Type} (safe_b : Env -> bool) (run : Env -> Res) (e : Env) : option Res :=
  if safe_b e then Some (run e) else None.

Definition exec_elided {Env Res : Type} (run : Env -> Res) (e : Env) : option Res :=
  Some (run e).

Theorem smt_elision_sound :
  forall (Env Res : Type) (safe_b : Env -> bool) (run : Env -> Res),
    (~ exists e : Env, safe_b e = false) ->
    forall e : Env, exec_elided run e = exec_guarded safe_b run e.
Proof.
  intros Env Res safe_b run Hunsat e.
  unfold exec_elided, exec_guarded.
  destruct (safe_b e) eqn:Hsb.
  - reflexivity.
  - exfalso. apply Hunsat. exists e. exact Hsb.
Qed.

(** * Phase 9: Compiler Meta-Theory for Fail-Closed Witnessing, Tag Disjointness & Staged Discharge *)

(** ** 15. Fail-Closed Witnessing Completeness *)

(** If any reachable node fails lowering (returns [EmitUnsupported]), collecting
    unsupported diagnostics produces a non-empty list and the witnessing gate
    returns [None] (never emits a binary with a silent zero fallback). *)

Inductive EmitOutcome (V D : Type) : Type :=
| EmitLowered : V -> EmitOutcome V D
| EmitUnsupported : D -> EmitOutcome V D.

Arguments EmitLowered {V D} _.
Arguments EmitUnsupported {V D} _.

Fixpoint collect_unsupported {V D : Type} (xs : list (EmitOutcome V D)) : list D :=
  match xs with
  | [] => []
  | EmitLowered _ :: rest => collect_unsupported rest
  | EmitUnsupported d :: rest => d :: collect_unsupported rest
  end.

Definition witness_gate {V D : Type} (xs : list (EmitOutcome V D)) : option (list (EmitOutcome V D)) :=
  match collect_unsupported xs with
  | [] => Some xs
  | _ :: _ => None
  end.

Lemma collect_unsupported_nonempty :
  forall (V D : Type) (xs : list (EmitOutcome V D)) (d : D),
    In (EmitUnsupported d) xs ->
    collect_unsupported xs <> [].
Proof.
  intros V D xs d Hin.
  induction xs as [| x rest IH]; simpl in *.
  - contradiction.
  - destruct Hin as [Heq | Hin].
    + subst x. simpl. discriminate.
    + destruct x; simpl.
      * apply IH. exact Hin.
      * discriminate.
Qed.

Theorem fail_closed_refuses_unlowered :
  forall (V D : Type) (xs : list (EmitOutcome V D)) (d : D),
    In (EmitUnsupported d) xs ->
    witness_gate xs = None.
Proof.
  intros V D xs d Hin.
  unfold witness_gate.
  destruct (collect_unsupported xs) eqn:Hcol.
  - exfalso. eapply collect_unsupported_nonempty; eauto.
  - reflexivity.
Qed.

(** ** 16. Unified Runtime Tag Disjointness *)

(** Runtime heap objects share a single tag field: user DU cases occupy [0..1008],
    persistent [List] occupies [1009..1010], persistent [Map] occupies [1011..1014],
    persistent [Set] occupies [1015..1016], and [Async] frames occupy [19999..].
    Every pair of families is strictly disjoint. *)

Inductive TagFamily : Type :=
| FamUserDU
| FamList
| FamMap
| FamSet
| FamAsync.

Definition in_family (fam : TagFamily) (t : Z) : Prop :=
  match fam with
  | FamUserDU => (0 <= t < 1009)%Z
  | FamList   => (1009 <= t <= 1010)%Z
  | FamMap    => (1011 <= t <= 1014)%Z
  | FamSet    => (1015 <= t <= 1016)%Z
  | FamAsync  => (19999 <= t)%Z
  end.

Theorem collection_tags_disjoint :
  forall f1 f2 t,
    in_family f1 t ->
    in_family f2 t ->
    f1 = f2.
Proof.
  intros f1 f2 t H1 H2.
  destruct f1, f2; simpl in *; try reflexivity; lia.
Qed.

(** ** 17. ML/F# Value Restriction Generalization Soundness *)

(** Generalizing a binding at [outer_lvl] only when [is_syntactic_value = true]
    (and bumping the active level to [S outer_lvl] before resolving annotations)
    guarantees that non-value allocations stay monomorphic (level <= outer_lvl),
    while syntactic values produce generalizable type variables (level > outer_lvl). *)

Definition active_level (outer_lvl : nat) (is_syntactic_value : bool) : nat :=
  if is_syntactic_value then S outer_lvl else outer_lvl.

Definition is_generalizable (outer_lvl var_lvl : nat) : bool :=
  outer_lvl <? var_lvl.

Theorem value_restriction_sound :
  forall outer_lvl,
    is_generalizable outer_lvl (active_level outer_lvl false) = false /\
    is_generalizable outer_lvl (active_level outer_lvl true) = true.
Proof.
  intros outer_lvl.
  unfold is_generalizable, active_level.
  split; [apply Nat.ltb_irrefl | apply Nat.ltb_lt; lia].
Qed.

(** ** 18. Staged Tier-1 -> Tier-2 Discharge & Premise-Keyed Exact Reuse Soundness *)

(** A cheapest-first discharge cascade (Tier 1 static const/guard/interval followed
    by Tier 2 cvc5) is sound whenever both stages are sound, and any cached verdict
    keyed purely by exact-integer premises and obligation remains sound across any
    site ID or target bitwidth change. *)

Inductive DischargeVerdict : Type :=
| VProved
| VRefuted
| VUnknown.

Definition stage_sound {State Ob : Type}
    (holds_prem : State -> list Ob -> Prop)
    (holds_ob : State -> Ob -> Prop)
    (st : list Ob -> Ob -> DischargeVerdict) : Prop :=
  forall prems ob,
    (st prems ob = VProved -> forall s, holds_prem s prems -> holds_ob s ob) /\
    (st prems ob = VRefuted -> forall s, holds_prem s prems -> ~ holds_ob s ob).

Definition cascade_stage {Ob : Type}
    (s1 s2 : list Ob -> Ob -> DischargeVerdict)
    (prems : list Ob) (ob : Ob) : DischargeVerdict :=
  match s1 prems ob with
  | VUnknown => s2 prems ob
  | v => v
  end.

Theorem staged_discharge_and_exact_reuse_sound :
  forall (State Ob Site Width : Type)
         (holds_prem : State -> list Ob -> Prop)
         (holds_ob : State -> Ob -> Prop)
         (tier1 tier2 : list Ob -> Ob -> DischargeVerdict),
    stage_sound holds_prem holds_ob tier1 ->
    stage_sound holds_prem holds_ob tier2 ->
    stage_sound holds_prem holds_ob (cascade_stage tier1 tier2) /\
    (forall (site1 site2 : Site) (w1 w2 : Width) prems ob,
      cascade_stage tier1 tier2 prems ob = VProved ->
      forall s, holds_prem s prems -> holds_ob s ob).
Proof.
  intros State Ob Site Width holds_prem holds_ob tier1 tier2 H1 H2.
  assert (Hcas : stage_sound holds_prem holds_ob (cascade_stage tier1 tier2)).
  { intros prems ob. unfold cascade_stage.
    destruct (tier1 prems ob) eqn:Ht1.
    - split; intros Hv s Hp; [apply (proj1 (H1 prems ob) Ht1 s Hp) | discriminate].
    - split; intros Hv s Hp; [discriminate | apply (proj2 (H1 prems ob) Ht1 s Hp)].
    - exact (H2 prems ob). }
  split.
  - exact Hcas.
  - intros _ _ _ _ prems ob Hpr s Hp.
    exact (proj1 (Hcas prems ob) Hpr s Hp).
Qed.

(** ** 19. Option<CHandle> / Option<FnPtr> Null-Pointer Niche Bijection *)

(** Per ffi-boundary.md Section 2.3 and Section 4, an Option of an opaque non-null
    foreign handle marshals losslessly to and from a single platform word:
    None <-> 0 and Some h <-> h for every non-null handle h <> 0. *)

Definition encode_opt_handle (o : option Z) : Z :=
  match o with
  | None => 0%Z
  | Some h => h
  end.

Definition decode_opt_handle (w : Z) : option Z :=
  if Z.eqb w 0%Z then None else Some w.

Definition valid_opt_handle (o : option Z) : Prop :=
  match o with
  | None => True
  | Some h => h <> 0%Z
  end.

Theorem option_chandle_null_niche_bijection :
  (forall w, encode_opt_handle (decode_opt_handle w) = w) /\
  (forall o, valid_opt_handle o -> decode_opt_handle (encode_opt_handle o) = o) /\
  (forall w, valid_opt_handle (decode_opt_handle w)).
Proof.
  repeat split.
  - intros w. unfold decode_opt_handle, encode_opt_handle.
    destruct (Z.eqb_spec w 0%Z) as [-> | Hnz]; reflexivity.
  - intros [h | ] Hval; unfold encode_opt_handle, decode_opt_handle in *; simpl in *.
    + destruct (Z.eqb_spec h 0%Z) as [Hz | Hnz]; [contradiction | reflexivity].
    + reflexivity.
  - intros w. unfold decode_opt_handle, valid_opt_handle.
    destruct (Z.eqb_spec w 0%Z) as [Hz | Hnz]; [exact I | exact Hnz].
Qed.

(** ** 20. Farscape Extern Descriptor ABI Arity and Width Soundness *)

(** Separating caller-supplied Clef parameters from descriptor-fixed sentinel
    arguments (e.g. PassBy.Fixed EntrySentinel) preserves exact native C ABI
    arity while rejecting any zero-bit width declaration (CCS8207). *)

Inductive AbiParamPass : Type :=
| PassClef (bits : nat)
| PassFixedSentinel (bits : nat).

Definition param_bits (p : AbiParamPass) : nat :=
  match p with
  | PassClef b => b
  | PassFixedSentinel b => b
  end.

Definition is_clef_param (p : AbiParamPass) : bool :=
  match p with
  | PassClef _ => true
  | PassFixedSentinel _ => false
  end.

Fixpoint count_clef_params (ps : list AbiParamPass) : nat :=
  match ps with
  | nil => 0
  | p :: rest => (if is_clef_param p then 1 else 0) + count_clef_params rest
  end.

Fixpoint count_fixed_params (ps : list AbiParamPass) : nat :=
  match ps with
  | nil => 0
  | p :: rest => (if is_clef_param p then 0 else 1) + count_fixed_params rest
  end.

Definition widths_valid (ps : list AbiParamPass) : Prop :=
  Forall (fun p => param_bits p > 0) ps.

Theorem extern_descriptor_abi_correspondence :
  forall ps,
    count_clef_params ps + count_fixed_params ps = length ps /\
    (widths_valid ps -> forall p, In p ps -> param_bits p > 0).
Proof.
  intros ps. split.
  - induction ps as [| [b | b] rest IH]; simpl in *; lia.
  - intros Hw p Hin. unfold widths_valid in Hw.
    rewrite Forall_forall in Hw. exact (Hw p Hin).
Qed.

End PhgInvariants.
