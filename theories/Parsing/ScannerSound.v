From ClefSpec.Parsing Require Export Arithmetic.
Import ListNotations.

Definition span ts a i j w := exists p, symbol p = a /\ first p = i /\
  last p = j /\ derives arithmetic ts p w.
Definition operator ts k i := exists t, nth_error ts i = Some t /\ kind t = k.

Lemma atom_span ts i t a : nth_error ts i = Some t -> kind t = 0 ->
  In (0,a) (lexical arithmetic) -> span ts a i (S i) (Tip i).
Proof. intros E K M. exists (leaf_item a i t). repeat split; auto.
  apply leaf; auto. rewrite K. auto. Qed.
Lemma infix_span ts q i k j x y :
  In q (rules arithmetic) -> span ts (left_nt q) i k x -> operator ts (separator q) k ->
  span ts (right_nt q) (S k) j y -> guard q = Free ->
  span ts (lhs q) i j (Fork k x y).
Proof.
  intros Q [l [A [B [C L]]]] [t [E K]] [r [U [V [W R]]]] G.
  exists (parent q l r). repeat split; simpl; auto. subst k.
  eapply join; eauto. rewrite G; exact I.
Qed.
Lemma lift_term ts i j w : span ts term i j w -> span ts expr i j w.
Proof.
  intros [p [S [F [L D]]]]. destruct D as [a n t E K|q l r x y t Q Dl Dr E K A B Adj P].
  - cbn in *. subst. destruct K as [K|[K|[K|[]]]]; inversion K.
    eapply atom_span; eauto. simpl; auto.
  - cbn in Q. destruct Q as [<-|[<-|[<-|[]]]]; cbn in S; try discriminate.
    exists (parent (times_rule expr) l r). repeat split; auto.
    eapply join; eauto. simpl; auto.
Qed.

(**md At each token boundary the pending sum owns the entire prefix up to its
operator. The unfinished product starts immediately after that operator. *)
Definition prefix ts (a : pending) i :=
  match a with None => i=0 | Some (k,w) =>
    span ts expr 0 k w /\ operator ts 1 k /\ i=S k end.
Definition product_prefix ts start (m : pending) i :=
  match m with None => i=start | Some (k,w) =>
    span ts term start k w /\ operator ts 2 k /\ i=S k end.
Definition invariant ts i s := match s with
  | Need a m => exists start, prefix ts a start /\ product_prefix ts start m i
  | Have a w => exists start, prefix ts a start /\ span ts term start i w end.
Lemma sum_finished ts a start i w : prefix ts a start -> span ts term start i w ->
  span ts expr 0 i (plug a w).
Proof.
  destruct a as [[k l]|]; simpl.
  - intros [L [O ->]] R. exact (infix_span _ plus_rule _ _ _ _ _ (or_introl eq_refl) L O R eq_refl).
  - intros ->. apply lift_term.
Qed.

Lemma advance_sound ts i t s u : nth_error ts i = Some t ->
  invariant ts i s -> advance i (kind t) s = Some u -> invariant ts (S i) u.
Proof.
  intros E Inv A. destruct s as [a m|a w]; destruct Inv as [start [P M]];
    destruct (kind t) as [|[|[|n]]] eqn:K; simpl in A; try discriminate;
    inversion A; subst u; clear A; simpl in *.
  - exists start. split; auto. destruct m as [[k l]|]; simpl in *.
    + destruct M as [L [O ->]]. eapply (infix_span _ (times_rule term)); [simpl; auto|exact L|exact O| |reflexivity].
      eapply atom_span; [exact E|exact K|simpl; auto].
    + subst. eapply atom_span; simpl; eauto.
  - exists (S i). simpl. repeat split; eauto using sum_finished. exists t; auto.
  - exists start. simpl. repeat split; eauto. exists t; auto.
Qed.

Lemma scan_sound ts rest i s u : rest = skipn i ts -> i + length rest = length ts ->
  invariant ts i s -> scan i rest s = Some u -> invariant ts (length ts) u.
Proof.
  revert i s. induction rest as [|t rest IH]; intros i s Tail Len Inv H; simpl in H.
  - inversion H; subst. replace (length ts) with i by (simpl in Len; lia). auto.
  - destruct (advance i (kind t) s) as [v|] eqn:A; [|discriminate].
    assert (Look : nth_error ts i = Some t /\ rest = skipn (S i) ts).
    { clear -Tail. revert ts Tail. induction i; intros [|h xs] T; simpl in *; try discriminate;
      [inversion T; auto|eauto]. }
    destruct Look as [Lookup Tail']. apply (IH (S i) v); auto.
    + simpl in Len. lia.
    + eapply advance_sound; eauto.
Qed.
Theorem parse_sound ts w : parse ts = Some w -> root ts w.
Proof.
  unfold parse. destruct (scan 0 ts (Need None None)) as [s|] eqn:R; [|discriminate].
  assert (B : invariant ts 0 (Need None None)) by (exists 0; simpl; auto).
  pose proof (scan_sound ts ts 0 _ _ eq_refl eq_refl B R) as Inv.
  destruct s as [a m|a r]; [discriminate|]. simpl. intros [= <-].
  destruct Inv as [start [P T]]. apply (sum_finished _ _ _ _ _ P T).
Qed.

(**md Canonical output equivalence quantifies over the full-span expression
and its witness. The scanner only computes that root. *)
(**md
**The scanner returns exactly the full-span expression witness.**
*)
Theorem parse_chart_iff ts w : parse ts = Some w <->
  exists p, symbol p=expr /\ first p=0 /\ last p=length ts /\ In (p,w) (closure arithmetic ts).
Proof.
  split; intro H.
  - apply parse_sound in H as [p [A [B [C D]]]]. exists p. repeat split; auto.
    apply closure_exact; auto.
  - apply parse_complete. destruct H as [p [A [B [C D]]]]. exists p. repeat split; auto.
    apply closure_exact; auto.
Qed.
