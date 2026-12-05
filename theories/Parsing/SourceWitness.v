From ClefSpec.Parsing Require Export Forest.
Import ListNotations.
Module SourceWitness.
Import Surface Forest.

Lemma label_from {A} (xs:list A) start i q :
  In (i,q) (combine (seq start (length xs)) xs) <->
  exists k, i = start + k /\ nth_error xs k = Some q.
Proof.
  revert start. induction xs as [|a xs IH]; intro start; simpl.
  - split; [contradiction|intros [[|k] [_ F]]; discriminate].
  - rewrite IH. split.
    + intros [H|[k [H K]]].
      * inversion H; subst. exists 0. simpl. auto with arith.
      * exists (S k). split; [lia|exact K].
    + intros [[|k] [H K]]; simpl in K.
      * left. inversion K; subst. rewrite Nat.add_0_r. reflexivity.
      * right. exists k. split; [lia|exact K].
Qed.

Lemma labelled_rule {A} (g:list A) i q :
  In (i,q) (label g) <-> nth_error g i = Some q.
Proof.
  unfold label. rewrite label_from. simpl. split.
  - intros [k [-> K]]. exact K.
  - intro H. exists i. auto.
Qed.

Lemma source_entry g ts i e : In (i,e) (source_forest g ts) <->
  exists q, nth_error g i = Some q /\ instance ts q e.
Proof.
  unfold source_forest. rewrite in_flat_map. split.
  - intros [[j q] [L M]]. apply in_map_iff in M as [f [H F]].
    inversion H; subst. exists q. split; [apply labelled_rule|apply instance_exact]; auto.
  - intros [q [I E]]. exists (i,q). split; [apply labelled_rule; auto|].
    apply in_map_iff. exists e. split; [reflexivity|apply instance_exact; auto].
Qed.

(**md Each node names a zero-based production occurrence. Its children must
derive the instance premises in order, including repeated premises. *)
Inductive witness (g:list production) ts : tree -> span -> Prop :=
| step i q e ws : nth_error g i = Some q -> instance ts q e ->
    witnesses g ts ws (body e) -> witness g ts (Node i ws) (Finite.head e)
with witnesses (g:list production) ts : trees -> list span -> Prop :=
| no_children : witnesses g ts Nil []
| add_child w ws x xs : witness g ts w x -> witnesses g ts ws xs ->
    witnesses g ts (Cons w ws) (x::xs).
Scheme witness_induction := Induction for witness Sort Prop
with witnesses_induction := Induction for witnesses Sort Prop.
Combined Scheme mutual_witness from witness_induction,witnesses_induction.

Lemma read_source g ts :
  (forall w x, reads (source_forest g ts) w x -> witness g ts w x) /\
  (forall ws xs, children_read (source_forest g ts) ws xs -> witnesses g ts ws xs).
Proof.
  apply mutual_read; intros; eauto using witnesses.
  apply source_entry in i0 as [q [N E]]. econstructor; eauto.
Qed.

Lemma write_source g ts :
  (forall w x, witness g ts w x -> reads (source_forest g ts) w x) /\
  (forall ws xs, witnesses g ts ws xs -> children_read (source_forest g ts) ws xs).
Proof.
  apply mutual_witness; intros; eauto using children_read.
  eapply node; [apply source_entry; eauto|auto].
Qed.

(**md
**The packed forest preserves each source witness with its production labels and child order.**
*)
Theorem packed_witness_iff g ts w x : reads (packed_source g ts) w x <-> witness g ts w x.
Proof.
  unfold packed_source. rewrite forest_exact. split; [apply read_source|apply write_source].
Qed.

Lemma erase_witness g ts :
  (forall w x, witness g ts w x -> derives g ts x) /\
  (forall ws xs, witnesses g ts ws xs -> forall x, In x xs -> derives g ts x).
Proof.
  apply mutual_witness; intros.
  - eapply use; eauto using nth_error_In.
  - contradiction.
  - simpl in H1. destruct H1 as [<-|H1]; auto.
Qed.
Lemma gather_children g ts xs :
  (forall x, In x xs -> exists w, witness g ts w x) ->
  exists ws, witnesses g ts ws xs.
Proof.
  induction xs as [|x xs IH]; intro H.
  - exists Nil. constructor.
  - destruct (H x (or_introl eq_refl)) as [w W].
    destruct (IH ltac:(intros; apply H; right; auto)) as [ws WS].
    exists (Cons w ws). constructor; auto.
Qed.

(**md
**A span has a finite tree in the packed source forest exactly when the source grammar derives it.**
*)
Theorem packed_derives_iff g ts x : (exists w, reads (packed_source g ts) w x) <-> derives g ts x.
Proof.
  split.
  - intros [w W]. apply packed_witness_iff in W. apply (proj1 (erase_witness g ts) w x W).
  - intro D. enough (exists w, witness g ts w x) as [w W] by
      (exists w; apply packed_witness_iff; auto).
    induction D as [q e Q E D IH]. apply In_nth_error in Q as [i I].
    destruct (gather_children g ts (body e) IH) as [ws W].
    exists (Node i ws). econstructor; eauto.
Qed.

Definition leaf i := Node i Nil.
Definition pair_tree l r := Node 1 (Cons l (Cons r Nil)).
Definition expr_span := Span 0.
Definition ambiguous_grammar := [Lex 0 7; Pair 0 0 0].
Definition same_token := Tok 7 1 0.
Definition triple := [same_token;same_token;same_token].
Lemma triple_leaf i : i < 3 -> witness ambiguous_grammar triple (leaf 0) (expr_span i (S i)).
Proof.
  intro H. apply (step _ _ 0 (Lex 0 7) (Edge (expr_span i (S i)) []) Nil).
  - reflexivity.
  - apply (inst_lex _ _ _ _ same_token); [destruct i as [|[|[|i]]]; try reflexivity; lia|reflexivity].
  - constructor.
Qed.
Lemma triple_pair i j k l r : i <= j -> j <= k -> k <= 3 ->
  witness ambiguous_grammar triple l (expr_span i j) ->
  witness ambiguous_grammar triple r (expr_span j k) ->
  witness ambiguous_grammar triple (pair_tree l r) (expr_span i k).
Proof.
  intros. apply (step _ _ 1 (Pair 0 0 0)
    (Edge (expr_span i k) [expr_span i j;expr_span j k]) _).
  - reflexivity.
  - constructor; auto.
  - repeat constructor; auto.
Qed.

Example triple_ambiguity :
  let a := leaf 0 in let left := pair_tree (pair_tree a a) a in
  let right := pair_tree a (pair_tree a a) in
  reads (packed_source ambiguous_grammar triple) left (expr_span 0 3) /\
  reads (packed_source ambiguous_grammar triple) right (expr_span 0 3) /\ left <> right.
Proof.
  cbv zeta. repeat split; try discriminate; apply packed_witness_iff.
  - apply triple_pair with (j:=2); try lia.
    + apply triple_pair with (j:=1); try lia; apply triple_leaf; lia.
    + apply triple_leaf; lia.
  - apply triple_pair with (j:=1); try lia.
    + apply triple_leaf; lia.
    + apply triple_pair with (j:=2); try lia; apply triple_leaf; lia.
Qed.

Example duplicate_productions :
  let db := packed_source [Lex 0 7;Lex 0 7] [same_token] in
  reads db (leaf 0) (expr_span 0 1) /\ reads db (leaf 1) (expr_span 0 1) /\ leaf 0 <> leaf 1.
Proof.
  cbv zeta. repeat split; try discriminate; apply packed_witness_iff;
    eapply (step _ _ _ (Lex 0 7) (Edge (expr_span 0 1) []) Nil);
    [reflexivity | apply (inst_lex _ _ _ _ same_token); reflexivity | constructor |
     reflexivity | apply (inst_lex _ _ _ _ same_token); reflexivity | constructor].
Qed.
End SourceWitness.
