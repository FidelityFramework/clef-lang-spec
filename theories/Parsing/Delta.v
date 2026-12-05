From ClefSpec.Parsing Require Export Schedule.
Import ListNotations.
Module Delta.
Section Work.
Context {A:Type}.
Variable dec : forall x y:A,{x=y}+{x<>y}.
Definition intersects (xs ys:list A) :=
  existsb (fun x => if in_dec dec x ys then true else false) xs.
Lemma intersects_exact xs ys : intersects xs ys=true <-> exists x, In x xs /\ In x ys.
Proof.
  unfold intersects. rewrite existsb_exists. split; intros [x [X Y]]; exists x; split; auto;
  destruct (in_dec dec x ys); auto; congruence.
Qed.
Definition frontier := (list A * list A)%type.
Definition known (s:frontier) := fst s ++ snd s.
Definition seed p : frontier := ([],pass dec p []).
Definition candidates p s := filter (fun e => intersects (body e) (snd s) && enabled dec (known s) e) p.
Definition advance p s : frontier :=
  let c := known s in
  (c,filter (fun x => if in_dec dec x c then false else true) (map head (candidates p s))).
Definition covered p old c := forall e:edge A, In e p -> incl (body e) old -> In (head e) c.
Lemma seed_covered p : covered p (fst (seed p)) (known (seed p)).
Proof. intros e E B. apply pass_fires; auto. Qed.
Lemma advance_fires p s : covered p (fst s) (known s) ->
  forall e, In e p -> incl (body e) (known s) -> In (head e) (known (advance p s)).
Proof.
  intros Old e E B. unfold known at 1. cbn [advance fst snd]. apply in_or_app.
  destruct (in_dec dec (head e) (known s)) as [H|N]; auto. right. apply filter_In. split.
  - apply in_map. apply filter_In. split; auto. apply andb_true_iff. split; [|apply enabled_spec; auto].
    destruct (intersects (body e) (snd s)) eqn:I; auto. exfalso. apply N. apply Old; auto.
    intros x X. specialize (B x X). apply in_app_iff in B as [H|H]; auto.
    assert (intersects (body e) (snd s)=true) by (apply intersects_exact; eauto). congruence.
  - destruct (in_dec dec (head e) (known s)); congruence.
Qed.
Lemma advance_subset p s : incl (known (advance p s)) (pass dec p (known s)).
Proof.
  intros x X. apply in_app_iff in X as [X|X].
  - apply pass_keeps; auto.
  - cbn [advance snd] in X. apply filter_In in X as [X _].
    apply in_map_iff in X as [e [<- E]]. apply filter_In in E as [E C].
    apply andb_true_iff in C as [_ B]. apply enabled_spec in B. apply pass_fires; auto.
Qed.
Lemma advance_contains p s : covered p (fst s) (known s) ->
  incl (pass dec p (known s)) (known (advance p s)).
Proof.
  intros C x X. apply in_app_iff in X as [X|X].
  - apply in_map_iff in X as [e [<- E]]. apply filter_In in E as [E B].
    apply enabled_spec in B. apply advance_fires; auto.
  - apply in_or_app. left; auto.
Qed.
Fixpoint rounds p n := match n with 0 => seed p | S k => advance p (rounds p k) end.
Lemma maintained p n : covered p (fst (rounds p n)) (known (rounds p n)).
Proof. induction n; [apply seed_covered|]. intros e E B. apply advance_fires; auto. Qed.
Fixpoint baseline p n := match n with 0 => pass dec p [] | S k => pass dec p (baseline p k) end.
Lemma pass_monotone p c d : incl c d -> incl (pass dec p c) (pass dec p d).
Proof.
  intros Sub x X. apply in_app_iff in X as [X|X]; [|apply pass_keeps; auto].
  apply in_map_iff in X as [e [<- E]]. apply filter_In in E as [E B].
  apply enabled_spec in B. apply pass_fires; auto. eapply incl_tran; eauto.
Qed.
Lemma delta_round p n : forall x, In x (known (rounds p n)) <-> In x (baseline p n).
Proof.
  induction n; intro x; [reflexivity|]. split.
  - intro X. apply (advance_subset _ _) in X. eapply pass_monotone; [|exact X].
    intros a H; apply IHn; auto.
  - intro X. apply advance_contains; [apply maintained|]. eapply pass_monotone; [|exact X].
    intros a H; apply IHn; auto.
Qed.
Lemma execute_snoc bs p c : execute dec (bs++[p]) c = pass dec p (execute dec bs c).
Proof. revert c. induction bs; intro c; simpl; auto. Qed.
Lemma baseline_schedule p n : baseline p n = execute dec (repeat p (S n)) [].
Proof.
  induction n; [reflexivity|]. cbn [baseline]. rewrite IHn.
  replace (repeat p (S (S n))) with (repeat p (S n) ++ [p]) by (rewrite <- repeat_cons; reflexivity).
  rewrite execute_snoc. reflexivity.
Qed.
(**md
**Delta evaluation may skip rules whose premises contain no newly discovered fact.**

The initial batch handles the empty bodies. Derived heads already known are
removed from the next frontier. *)
Theorem delta_exact p x : In x (known (rounds p (length p))) <-> provable p x.
Proof.
  rewrite delta_round,baseline_schedule. apply schedule_exact.
  - rewrite repeat_length. lia.
  - intros b B. apply repeat_spec in B. subst. split; apply incl_refl.
Qed.
End Work.
End Delta.
