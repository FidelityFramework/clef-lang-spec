From ClefSpec.Parsing Require Export Incremental ClefSubset.
Import ListNotations.
Module LocalEdit.
Import Surface.

(**md A guard can read the anchor at the exclusive end of an empty right
child. The invalidation interval therefore includes both span boundaries. *)
Definition clean k s := (hi s <? k) || (k <? lo s).
Lemma clean_spec k s : clean k s = true <-> hi s < k \/ k < lo s.
Proof. unfold clean. rewrite orb_true_iff,!Nat.ltb_lt. reflexivity. Qed.

Section Transfer.
Variables (k:nat) (before after:list token).
Hypothesis size : length before = length after.
Hypothesis unchanged : forall j, j<>k -> nth_error before j=nth_error after j.
Lemma transfer_instance q e : instance before q e -> clean k (Finite.head e)=true ->
  instance after q e.
Proof.
  intros R C. apply clean_spec in C. destruct R; simpl in *; try (constructor; lia).
  econstructor; [rewrite <- unchanged; [eassumption|lia]|eassumption].
Qed.
Lemma transfer_allowed q e g : instance before q e -> clean k (Finite.head e)=true ->
  Positioned.allowed before g e -> Positioned.allowed after g e.
Proof.
  intros R C. apply clean_spec in C. destruct R; destruct g; simpl in *; auto;
    intros [u [v [U [V G]]]]; exists u,v;
    rewrite <- !unchanged by lia; auto.
Qed.
Lemma children_clean q e : instance before q e -> clean k (Finite.head e)=true ->
  forall s, In s (body e) -> clean k s=true.
Proof.
  intros R C. apply clean_spec in C. destruct R; simpl in *; intros s S; try contradiction;
  repeat match goal with H : _ \/ _ |- _ => destruct H end; try contradiction; subst; apply clean_spec; simpl; lia.
Qed.
Lemma transfer g s : Positioned.derives g before s -> clean k s=true -> Positioned.derives g after s.
Proof.
  induction 1 as [q guard e Q R G D IH]; intro C.
  eapply Positioned.use; [exact Q|eapply transfer_instance; eauto|eapply transfer_allowed; eauto|].
  intros y Y. apply IH; auto. eapply children_clean; eauto.
Qed.
End Transfer.

Definition repair k g after cache :=
  let keep := filter (clean k) cache in
  let pending := filter (fun e => negb (clean k (Finite.head e))) (Positioned.ground g after) in
  saturate span_dec (length pending) pending keep.

(**md
**A single-token replacement requires resaturating only rules whose head touches the edit.**

The evaluator uses the edited grammar instances and the old chart. It avoids
grounding the old input and computing the transitive difference of two programs. *)
Theorem repair_exact k g before after cache
  (size:length before=length after)
  (unchanged:forall j, j<>k -> nth_error before j=nth_error after j)
  (old:forall s, In s cache <-> Positioned.derives g before s) s :
  In s (repair k g after cache) <-> Positioned.derives g after s.
Proof.
  unfold repair. set (p:=Positioned.ground g after).
  set (todo:=filter _ p). set (keep:=filter _ cache).
  assert (equiv:forall x, provable p x <-> Positioned.derives g after x).
  { intro x. rewrite <- (chart_exact span_dec). apply Positioned.guarded_exact. }
  rewrite <- equiv. split.
  - apply saturate_sound.
    + intros e E. apply filter_In in E. tauto.
    + intros x X. apply filter_In in X as [X C]. apply equiv. eapply transfer; eauto. apply old; auto.
  - intros D. pose proof (saturate_closed span_dec (length todo) todo keep (le_n _)) as [K T].
    induction D as [e E B IH]. destruct (clean k (Finite.head e)) eqn:C.
    + apply K,filter_In. split; auto. apply old. eapply (transfer k after before); auto.
      * intros; symmetry; auto.
      * apply equiv. apply fire; auto.
    + apply T; auto. apply filter_In. rewrite C. auto.
Qed.
Definition replace (pre:list token) t post := pre ++ t::post.
Lemma replacement_agrees pre t u post j : j<>length pre ->
  nth_error (replace pre t post) j = nth_error (replace pre u post) j.
Proof. revert j. induction pre; intros [|j] J; simpl in *; auto; try congruence.
  Qed.

Definition clef_accept k ts cache :=
  ClefSubset.increasing ts && match ClefSubset.scan ts 0 [] with
  | None => false | Some _ => if in_dec span_dec (ClefSubset.root ts)
    (repair k ClefSubset.rules ts cache) then true else false end.
(**md
**Edited Clef fragment acceptance equals fresh recognition, including delimiter and position checks.**
*)
Theorem clef_exact pre t u post cache
 (old:forall s, In s cache <-> Positioned.derives ClefSubset.rules (replace pre t post) s) :
 clef_accept (length pre) (replace pre u post) cache = ClefSubset.accepts (replace pre u post).
Proof.
  assert (L:length (replace pre t post)=length (replace pre u post)) by
    (unfold replace; rewrite !length_app; reflexivity).
  pose proof (repair_exact (length pre) _ _ _ _ L (replacement_agrees pre t u post) old) as R.
  unfold clef_accept,ClefSubset.accepts. destruct (ClefSubset.scan _ _ _); auto.
  f_equal. destruct (in_dec _ _ _), (in_dec _ _ _); auto; exfalso.
  - apply n,Positioned.guarded_exact. apply R; auto.
  - apply n. apply R. apply Positioned.guarded_exact; auto.
Qed.
(**md An empty child reads its anchor at the parent's end. Changing the
following token's column can therefore invalidate a span ending at the edit. *)
Definition boundary_rules := [(Lex 0 7,Positioned.Any);(Empty 1,Positioned.Any);
  (Pair 2 0 1,Positioned.LaterAligned)].
Example end_anchor_change :
  let old := [Tok 7 0 2;Tok 8 1 2] in
  let new := [Tok 7 0 2;Tok 8 1 3] in
  let cache := chart span_dec (Positioned.ground boundary_rules old) in
  In (Span 2 0 1) cache /\ ~ In (Span 2 0 1) (repair 1 boundary_rules new cache).
Proof. vm_compute. intuition congruence. Qed.
End LocalEdit.
