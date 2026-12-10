From ClefSpec.Parsing Require Export Finite.
Import ListNotations.
Section Scheduling.
Context {A:Type}.
Variable dec : forall x y:A, {x=y}+{x<>y}.
Definition pass (batch:list (edge A)) (c:list A) :=
  map head (filter (enabled dec c) batch) ++ c.
Fixpoint execute (batches:list (list (edge A))) c :=
  match batches with [] => c | b::bs => execute bs (pass b c) end.
Lemma pass_keeps b c : incl c (pass b c).
Proof. intros x X. apply in_or_app; auto. Qed.
Lemma exec_keeps bs c : incl c (execute bs c).
Proof. revert c. induction bs; intro; simpl; [apply incl_refl|].
  eapply incl_tran; [apply pass_keeps|auto]. Qed.
Lemma pass_fires b c e : In e b -> incl (body e) c -> In (head e) (pass b c).
Proof. intros E B. apply in_or_app. left. apply in_map,filter_In. split; auto.
  apply enabled_spec; auto. Qed.

(**md Each batch may reorder or repeat rules. Coverage here is a finite,
checkable hypothesis on each round. *)
Lemma dominates fuel : forall todo c bs d, incl c d -> length bs >= fuel ->
  (forall b, In b bs -> incl todo b) ->
  incl (saturate dec fuel todo c) (execute bs d).
Proof.
  induction fuel as [|n IH]; intros todo c bs d Sub Len Cover.
  - eapply incl_tran; [exact Sub|apply exec_keeps].
  - destruct bs as [|b bs]; [simpl in Len; lia|].
    cbn [saturate]. destruct (filter (enabled dec c) todo) as [|e es] eqn:F.
    + eapply incl_tran; [exact Sub|apply exec_keeps].
    + simpl. apply IH.
      * intros x X. change (In x (map head (e::es) ++ c)) in X. apply in_app_iff in X as [X|X].
        -- apply in_map_iff in X as [r [<- R]]. rewrite <- F in R.
           apply filter_In in R as [R E]. apply pass_fires; [apply Cover; simpl; auto|].
           apply enabled_spec in E. eapply incl_tran; eauto.
        -- apply pass_keeps,Sub; auto.
      * simpl in Len; lia.
      * intros b' B r R. apply filter_In in R. apply Cover; simpl; tauto.
Qed.
Lemma execute_sound p bs c :
  (forall b, In b bs -> incl b p) -> (forall x, In x c -> provable p x) ->
  forall x, In x (execute bs c) -> provable p x.
Proof.
  revert c. induction bs as [|b bs IH]; intros c Sub Sound; simpl; auto.
  apply IH; [intros; apply Sub; simpl; auto|].
  intros x X. apply in_app_iff in X as [X|X]; auto.
  apply in_map_iff in X as [e [<- E]]. apply filter_In in E as [E B].
  apply enabled_spec in B. apply fire; auto. apply Sub with b; simpl; auto.
Qed.
(**md
**Complete snapshot batches recover the same chart under reordering and duplication.**
*)
Theorem schedule_exact p bs x : length p <= length bs ->
  (forall b, In b bs -> incl b p /\ incl p b) ->
  (In x (execute bs []) <-> provable p x).
Proof.
  intros N C. split.
  - apply execute_sound; [firstorder|intros y []].
  - intro D. apply (dominates (length p) p [] bs [] (incl_refl _) N); [firstorder|].
    apply chart_exact; auto.
Qed.
End Scheduling.
