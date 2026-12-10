From ClefSpec.Parsing Require Export SourceWitness.
Import ListNotations.
Module Demand.
Import Surface Forest SourceWitness.

Definition valid ts x := lo x <= hi x /\ hi x <= length (ts:list token).
Definition select (p:span -> bool) c := filter p c.
Definition emit ts q (c:list span) := match q with
| Empty _ | Lex _ _ => instantiate ts q
| Unit a b => map (fun x => Edge (Span a (lo x) (hi x)) [x])
                  (select (fun x => nt x =? b) c)
| Pair a b d => flat_map (fun l =>
    map (fun r => Edge (Span a (lo l) (hi r)) [l;r])
      (select (fun r => (nt r =? d) && (hi l =? lo r)) c))
    (select (fun l => nt l =? b) c)
end.
Lemma emission ts q c e : (forall x, In x c -> valid ts x) ->
  (In e (emit ts q c) <-> instance ts q e /\ incl (body e) c).
Proof.
  intro V. destruct q; cbn [emit]; unfold select.
  - rewrite instance_exact. split; [intro H;split;auto;inversion H;intros x []|tauto].
  - rewrite instance_exact. split; [intro H;split;auto;inversion H;intros x []|tauto].
  - rewrite in_map_iff. split.
    + intros [[n i j] [<- M]]. apply filter_In in M as [M B]. apply Nat.eqb_eq in B.
      specialize (V _ M). simpl in B. subst n. split; [constructor; apply V|].
      intros x [<-|[]]; auto.
    + intros [D B]. inversion D; subst. exists (Span b i j); split; [reflexivity|].
      apply filter_In. split; [apply B; simpl;auto|apply Nat.eqb_refl].
  - rewrite in_flat_map. split.
    + intros [[n i j] [L R]]. apply filter_In in L as [L N]. apply Nat.eqb_eq in N.
      apply in_map_iff in R as [[m k z] [<- R]]. apply filter_In in R as [R G].
      apply andb_true_iff in G as [M K]. apply Nat.eqb_eq in M,K. simpl in N,M,K.
      subst n m k. pose proof (V _ L) as U. pose proof (V _ R) as T.
      split; [constructor; first [apply U|apply T]|]. intros x [<-|[<-|[]]]; auto.
    + intros [D B]. inversion D; subst. eexists; split.
      * apply filter_In. split; [apply B; simpl; left; reflexivity|apply Nat.eqb_refl].
      * apply in_map_iff. exists (Span c0 j k); split; [reflexivity|]. apply filter_In. split.
        -- apply B; simpl; auto.
        -- simpl. rewrite !Nat.eqb_refl. reflexivity.
Qed.

Definition tag q := match q with Empty a|Lex a _|Unit a _|Pair a _ _ => a end.
Definition universe g ts := flat_map (fun q => flat_map (fun i =>
  map (Span (tag q) i) (boundaries ts)) (boundaries ts)) g.
Lemma possible g ts q e : In q g -> instance ts q e -> In (Finite.head e) (universe g ts).
Proof.
  intros Q D. apply in_flat_map. exists q. split;auto. destruct D; cbn [Finite.head tag];
  apply in_flat_map; exists i; split; try (apply in_map,boundary_spec; lia);
  try (apply boundary_spec; lia).
  - apply boundary_spec. assert (i < length ts) by (apply nth_error_Some;congruence). lia.
  - apply in_map,boundary_spec. assert (i < length ts) by (apply nth_error_Some;congruence). lia.
Qed.
Definition next g ts c := flat_map (fun q => map (@Finite.head span) (emit ts q c)) g.
Definition hit xs x := if in_dec span_dec x xs then true else false.
Lemma hit_spec xs x : hit xs x=true <-> In x xs.
Proof. unfold hit; destruct (in_dec span_dec x xs); intuition discriminate. Qed.
Fixpoint discover g ts fuel todo c :=
 match fuel with 0 => c | S n =>
 let test := hit (next g ts c) in let ready := filter test todo in
 match ready with [] => c | _::_ =>
  discover g ts n (filter (fun x => negb (test x)) todo) (ready++c) end end.
Definition recognize g ts := let u:=nodup span_dec (universe g ts) in
 discover g ts (length u) u [].
Lemma deriv_valid g ts x : derives g ts x -> valid ts x.
Proof. destruct 1. destruct H0; unfold valid; simpl; try lia.
  assert (i < length ts) by (apply nth_error_Some;congruence). lia. Qed.
Lemma next_spec g ts c x : (forall z, In z c -> derives g ts z) ->
 (In x (next g ts c) <-> exists q e, In q g /\ instance ts q e /\ incl (body e) c /\ x=Finite.head e).
Proof.
 intro Sound. assert (V:forall z, In z c -> valid ts z) by (eauto using deriv_valid).
 unfold next. rewrite in_flat_map. split.
 - intros [q [Q H]]. apply in_map_iff in H as [e [<- E]]. apply emission in E;auto. firstorder.
 - intros [q [e [Q [E [B ->]]]]]. exists q. split;auto. apply in_map,emission;auto.
Qed.
Lemma counts {A} (f:A->bool) l : length (filter f l)+length (filter (fun x=>negb(f x)) l)=length l.
Proof. induction l;simpl;auto. destruct (f a);simpl;lia. Qed.
Lemma discover_exact g ts n : forall todo c, length todo<=n ->
 incl (universe g ts) (todo++c) -> (forall x, In x c -> derives g ts x) ->
 forall x, In x (discover g ts n todo c) <-> derives g ts x.
Proof.
 induction n as [|n IH]; intros todo c Len Cover Sound.
 - destruct todo; simpl in *; [|lia]. intro x. split; auto.
   intros D. destruct D. apply Cover. eapply possible; eauto.
 - cbn [discover]. remember (hit (next g ts c)) as test.
   destruct (filter test todo) as [|r rs] eqn:F.
   + intro x. split; auto. intro D. induction D.
     assert (N:In (Finite.head e) (next g ts c)) by (apply next_spec;auto;eauto 8).
     pose proof (Cover _ (possible _ _ _ _ H H0)) as C. apply in_app_iff in C as [C|C]; auto.
     assert (In (Finite.head e) (filter test todo)) by (apply filter_In;subst;split;auto;apply hit_spec;auto).
     rewrite F in H3. contradiction.
   + apply IH.
     * pose proof (counts test todo). rewrite F in H. simpl in H. lia.
     * intros x X. specialize (Cover x X). apply in_app_iff in Cover as [T|C]; apply in_or_app.
       -- destruct (test x) eqn:E. right. apply in_or_app;left. rewrite <- F. apply filter_In;auto.
          left. apply filter_In. rewrite E. auto.
       -- right. apply in_or_app;auto.
     * intros x X. apply in_app_iff in X as [X|X];auto. rewrite <- F in X. apply filter_In in X as [_ X].
       subst test. apply hit_spec in X. apply next_spec in X as [q [e [Q [E [B ->]]]]];auto.
       eapply use; eauto.
Qed.
(**md
**Productive adjacent joins discover every derivable span.**
*)
Theorem recognize_exact g ts x : In x (recognize g ts) <-> derives g ts x.
Proof. apply discover_exact; auto. intros z Z. apply in_or_app;left. apply nodup_In;auto. intros z []. Qed.

Definition forest g ts := let c:=recognize g ts in flat_map
 (fun iq => map (fun e => (fst iq,e)) (emit ts (snd iq) c)) (label g).
Lemma entry_exact g ts i e : In (i,e) (forest g ts) <->
 exists q, nth_error g i=Some q /\ instance ts q e /\ (forall z, In z (body e) -> derives g ts z).
Proof.
 unfold forest. rewrite in_flat_map. assert (V:forall z, In z (recognize g ts) -> valid ts z)
 by (intros z Z;apply recognize_exact in Z;eauto using deriv_valid).
 split.
 - intros [[j q] [L M]]. apply in_map_iff in M as [f [F E]]. inversion F;subst.
   apply emission in E as [D B];auto. exists q. split;[apply labelled_rule;auto|].
   split;auto. intros;apply recognize_exact;auto.
 - intros [q [Q [D B]]]. exists (i,q). split;[apply labelled_rule;auto|].
   apply in_map_iff. exists e. split;auto. apply emission;auto. split;auto.
   intros z Z. apply recognize_exact;auto.
Qed.
(**md
**The forest from productive joins preserves each labelled source tree.**
*)
Theorem witness_exact g ts :
 (forall w x, reads (forest g ts) w x -> witness g ts w x) /\
 (forall w x, witness g ts w x -> reads (forest g ts) w x).
Proof.
 split.
 - enough ((forall w x, reads (forest g ts) w x -> witness g ts w x) /\
   (forall ws xs, children_read (forest g ts) ws xs -> witnesses g ts ws xs)) by tauto.
   apply mutual_read; intros; eauto using witnesses. apply entry_exact in i0 as [q [Q [D B]]].
   econstructor;eauto.
 - enough ((forall w x, witness g ts w x -> reads (forest g ts) w x) /\
   (forall ws xs, witnesses g ts ws xs -> children_read (forest g ts) ws xs)) by tauto.
   apply mutual_witness;intros;eauto using children_read. eapply node;[apply entry_exact|eauto].
   exists q. repeat split;auto. eapply (proj2 (erase_witness g ts)); eauto.
Qed.
Corollary reference_witness g ts w x : reads (forest g ts) w x <-> reads (packed_source g ts) w x.
Proof. rewrite packed_witness_iff. destruct (witness_exact g ts); split; auto. Qed.
Corollary reference_spans g ts x :
 In x (recognize g ts) <-> In x (Surface.recognize g ts).
Proof. rewrite recognize_exact,Surface.recognize_exact. reflexivity. Qed.
Example seeded_nullable_cycle : In (Span 0 0 0)
 (recognize [Unit 0 1;Pair 1 0 0;Empty 1] []).
Proof. vm_compute;auto. Qed.
Example two_bracketings :
 let a := leaf 0 in
 let db := forest ambiguous_grammar triple in
 reads db (pair_tree (pair_tree a a) a) (expr_span 0 3) /\
 reads db (pair_tree a (pair_tree a a)) (expr_span 0 3).
Proof. cbv zeta. destruct triple_ambiguity as [L [R _]].
 split; apply reference_witness; auto. Qed.
End Demand.
