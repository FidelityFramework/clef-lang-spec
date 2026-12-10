From ClefSpec.Parsing Require Export Grammar.
Import ListNotations.

Definition collect {A B} (xs : list A) (f : A -> list B) := flat_map f xs.
Definition leaves (G : grammar) (ts : list token) : list fact :=
  collect (seq 0 (length ts)) (fun i =>
    match nth_error ts i with
    | None => []
    | Some t => collect (lexical G) (fun ka =>
        if fst ka =? kind t then [(leaf_item (snd ka) i t, Tip i)] else [])
    end).
Definition combine ts q (a b : fact) : list fact :=
  let '(l,x) := a in let '(r,y) := b in
  match nth_error ts (last l) with
  | None => []
  | Some t =>
    if (kind t =? separator q) && (symbol l =? left_nt q) &&
       (symbol r =? right_nt q) && (first r =? S (last l)) &&
       permitsb (guard q) (anchor l) (anchor r)
    then [(parent q l r, Fork (last l) x y)] else []
  end.
Definition fact_dec (a b : fact) : {a=b}+{a<>b}.
Proof. repeat decide equality. Defined.

(**md Each round reads one immutable chart snapshot. Membership ignores list
ordering and duplicate emissions. Independent candidate triples can be batched. *)
Definition step G ts (c : list fact) :=
  nodup fact_dec (c ++ leaves G ts ++
    collect (rules G) (fun q => collect c (fun a => collect c (combine ts q a)))).
Fixpoint rounds G ts n :=
  match n with 0 => [] | S k => step G ts (rounds G ts k) end.
Definition closure G ts := rounds G ts (length ts).

Lemma leaves_spec G ts f : In f (leaves G ts) <->
  exists a i t, nth_error ts i = Some t /\ In (kind t,a) (lexical G) /\
                f = (leaf_item a i t, Tip i).
Proof.
  unfold leaves, collect. rewrite in_flat_map. split.
  - intros [i [_ H]]. destruct (nth_error ts i) as [t|] eqn:E; [|contradiction].
    apply in_flat_map in H as [[k a] [Hin H]]. simpl in H.
    destruct (k =? kind t) eqn:K; [|contradiction].
    apply Nat.eqb_eq in K. subst. destruct H as [<-|[]]. eauto 8.
  - intros [a [i [t [E [H ->]]]]]. exists i. split.
    + apply in_seq. assert (i < length ts) by (apply nth_error_Some; congruence). lia.
    + rewrite E. apply in_flat_map. exists (kind t,a). simpl.
      rewrite Nat.eqb_refl. simpl. auto.
Qed.

Lemma combine_spec ts q l r x y f : In f (combine ts q (l,x) (r,y)) <->
  exists t, nth_error ts (last l) = Some t /\ kind t = separator q /\
    symbol l = left_nt q /\ symbol r = right_nt q /\ first r = S (last l) /\
    permits (guard q) (anchor l) (anchor r) /\ f = (parent q l r,Fork (last l) x y).
Proof.
  unfold combine. destruct (nth_error ts (last l)) as [t|] eqn:E.
  - destruct (_ && _) eqn:B; simpl;
    [repeat rewrite andb_true_iff in B; repeat rewrite Nat.eqb_eq in B;
     rewrite layout_reflect in B; firstorder congruence | ].
    split; [contradiction|]. intros [u [H [K [L [R [I [P F]]]]]]].
    inversion H; subst. apply layout_reflect in P.
    rewrite K,L,R,I,P in B. repeat rewrite Nat.eqb_refl in B. discriminate.
  - simpl. firstorder discriminate.
Qed.

Lemma step_spec G ts c f : In f (step G ts c) <->
  In f c \/ In f (leaves G ts) \/
  exists q a b, In q (rules G) /\ In a c /\ In b c /\ In f (combine ts q a b).
Proof.
  unfold step, collect. rewrite nodup_In, !in_app_iff.
  repeat setoid_rewrite in_flat_map. firstorder.
Qed.
Lemma step_monotone G ts c d : incl c d -> incl (step G ts c) (step G ts d).
Proof. intros H f F. apply step_spec in F. apply step_spec. unfold incl in H. firstorder. Qed.
Lemma grows G ts n m : n <= m -> incl (rounds G ts n) (rounds G ts m).
Proof. induction 1; [apply incl_refl|]. intros f F. apply step_spec. auto. Qed.

Lemma rounds_sound G ts n p w : In (p,w) (rounds G ts n) -> derives G ts p w.
Proof.
  revert p w. induction n as [|n IH]; intros p w H; [contradiction|].
  apply step_spec in H as [H|[H|[q [[l x] [[r y] [Q [L [R J]]]]]]]].
  - auto.
  - apply leaves_spec in H as [a [i [t [E [K F]]]]]. inversion F; subst. econstructor; eauto.
  - apply combine_spec in J as [t [E [K [A [B [I [P F]]]]]]].
    inversion F; subst. eapply join; eauto.
Qed.

(**md Every proper child occupies a strictly shorter span. This bounds proof
height even for left-recursive rules and gives a computable saturation budget. *)
Lemma rounds_complete G ts p w : derives G ts p w ->
  forall n, last p - first p <= n -> In (p,w) (rounds G ts n).
Proof.
  induction 1; intros [|n] N; cbn [leaf_item parent first last] in N.
  - lia.
  - apply step_spec. right; left. apply leaves_spec. eauto 8.
  - pose proof (bounds _ _ _ _ H0). pose proof (bounds _ _ _ _ H1). lia.
  - pose proof (bounds _ _ _ _ H0). pose proof (bounds _ _ _ _ H1).
    apply step_spec. right; right. exists q,(l,x),(r,y). repeat split; auto;
    try (apply IHderives1; lia); try (apply IHderives2; lia).
    apply combine_spec. eauto 10.
Qed.
(**md
**Chart membership is equivalent to derivability.**
*)
Theorem closure_exact G ts p w : In (p,w) (closure G ts) <-> derives G ts p w.
Proof. split; [apply rounds_sound|]. intro H. apply rounds_complete; auto.
  pose proof (bounds _ _ _ _ H). lia. Qed.
(**md
**One more round changes no facts.**
*)
Theorem closure_fixed G ts f : In f (step G ts (closure G ts)) <-> In f (closure G ts).
Proof. split; [|intro H; apply step_spec; auto].
  destruct f as [p w]. change (In (p,w) (rounds G ts (S (length ts))) -> In (p,w) (closure G ts)).
  intro H. apply closure_exact. eapply rounds_sound; eauto. Qed.
(**md
**Every closed chart contains the computed closure.**
*)
Theorem closure_least G ts c : incl (step G ts c) c -> incl (closure G ts) c.
Proof. intro H. unfold closure. induction (length ts); [intros f []|].
  eapply incl_tran; [apply step_monotone; eassumption|exact H]. Qed.
