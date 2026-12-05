From ClefSpec.Parsing Require Export PersistentJoin.
Import ListNotations Surface.
Module PrefixFrontier.
Lemma lift_instance ts suffix q e : instance ts q e -> instance (ts++suffix) q e.
Proof.
  destruct 1; [apply inst_empty|eapply inst_lex|apply inst_unit|apply inst_pair]; eauto; try (rewrite length_app; lia).
  rewrite nth_error_app1; auto. apply nth_error_Some. congruence.
Qed.
Lemma lift_derives g ts suffix x : derives g ts x -> derives g (ts++suffix) x.
Proof. induction 1. eapply use; eauto using lift_instance. Qed.

Record cache := Cache { chart:list span; members:Frontier.Seen.t unit; index:PersistentJoin.index }.
Definition empty_agrees : Frontier.agrees (Frontier.Seen.empty unit) [].
Proof. intro x. rewrite Frontier.Facts.empty_in_iff; simpl; tauto. Qed.
Definition save g prefix :=
  let b := Frontier.collect (Frontier.Seen.empty unit) (PersistentJoin.recognize g prefix) in
  Cache (Frontier.fresh b) (Frontier.seen b) (PersistentJoin.add (Frontier.fresh b) PersistentJoin.start).
Definition valid g ts cache :=
  Frontier.agrees (members cache) (chart cache) /\ NoDup (chart cache) /\
  PersistentJoin.covers (index cache) (chart cache) /\
  forall x, In x (chart cache) <-> derives g ts x.
Theorem save_valid g ts : valid g ts (save g ts).
Proof.
  unfold save,valid; cbn [chart members index].
  pose proof (Frontier.collect_spec [] _ (PersistentJoin.recognize g ts) empty_agrees) as [A [D E]].
  rewrite app_nil_r in A. split; auto. split; auto. split.
  - pose proof (PersistentJoin.add_ok (Frontier.fresh (Frontier.collect (Frontier.Seen.empty unit)
      (PersistentJoin.recognize g ts))) _ [] PersistentJoin.start_ok) as H.
    rewrite app_nil_r in H; exact H.
  - intro x. rewrite E,PersistentJoin.chart_exact,Frontier.recognize_exact. simpl; tauto.
Qed.

Definition resume g ts c :=
  PersistentJoin.run g (S (Frontier.bound g ts)) (chart c) (index c)
    (Frontier.collect (members c) (ArrayJoin.next g ts [])).
Lemma initial g ts x : In x (ArrayJoin.next g ts []) <->
  exists q e, In q g /\ instance ts q e /\ incl (Finite.body e) [] /\ x = Finite.head e.
Proof.
  rewrite ArrayJoin.next_exact. apply Demand.next_spec. intros y [].
Qed.
Lemma ready g prefix suffix old q e :
  (forall x, In x old <-> derives g prefix x) -> In q g ->
  instance (prefix++suffix) q e -> incl (Finite.body e) old ->
  In (Finite.head e) old \/ In (Finite.head e) (ArrayJoin.next g (prefix++suffix) []).
Proof.
  intros O Q I B. destruct I.
  - right. apply initial. exists (Empty a),(Edge (Span a i i) []). repeat split; auto using inst_empty; intros y [].
  - right. apply initial. exists (Lex a k),(Edge (Span a i (S i)) []). repeat split; eauto using inst_lex; intros y [].
  - left. apply O. eapply use; [exact Q|apply inst_unit; [assumption|]|].
    + assert (V : Demand.valid prefix (Span b i j)).
      { eapply Demand.deriv_valid. apply O,B. simpl; auto. } exact (proj2 V).
    + intros x X. apply O,B,X.
  - left. apply O. eapply use; [exact Q|apply inst_pair; [assumption|assumption|]|].
    + assert (V : Demand.valid prefix (Span c j k)).
      { eapply Demand.deriv_valid. apply O,B. simpl; auto. } exact (proj2 V).
    + intros x X. apply O,B,X.
Qed.

(**md **Reusing a saturated prefix chart preserves every span after replacing
the suffix.** The old chart stays in the persistent indexes. Only freshly
enabled rows enter the frontier. This theorem covers nullable and cyclic
binary grammars and every normalized Clef production. *)
Theorem resume_exact g prefix suffix c : valid g prefix c -> forall x,
  In x (resume g (prefix++suffix) c) <-> derives g (prefix++suffix) x.
Proof.
  intros [A [N [Idx O]]] x. unfold resume.
  rewrite PersistentJoin.run_exact by exact Idx.
  pose proof (Frontier.collect_spec _ _ (ArrayJoin.next g (prefix++suffix) []) A)
    as [Ag [Nd F]].
  apply Frontier.run_exact; auto.
  - apply NoDup_app; auto. intros z Z. apply F in Z; tauto.
  - intros z Z. apply in_app_iff in Z as [Z|Z].
    + apply F in Z as [Z _]. apply initial in Z as [q [e [Q [I [B ->]]]]].
      eapply use; eauto. intros y Y; destruct (B y Y).
    + apply lift_derives,O,Z.
  - intros q e Q I B. apply in_app_iff.
    destruct (ready _ _ _ _ _ _ O Q I B) as [H|H]; auto.
    destruct (in_dec span_dec (Finite.head e) (chart c)); auto. left. apply F; auto.
  - lia.
Qed.
Corollary edit_chart g prefix suffix x :
  In x (resume g (prefix++suffix) (save g prefix)) <->
  In x (PersistentJoin.recognize g (prefix++suffix)).
Proof. rewrite resume_exact by apply save_valid. rewrite PersistentJoin.chart_exact,Frontier.recognize_exact.
  reflexivity. Qed.
Definition checkpoint g pre :=
  let c := save g pre in fun suffix => resume g (pre++suffix) c.
Theorem checkpoint_exact g pre suffix x :
  In x (checkpoint g pre suffix) <-> In x (PersistentJoin.recognize g (pre++suffix)).
Proof. apply edit_chart. Qed.
End PrefixFrontier.




