From ClefSpec.Parsing Require Export Finite Grammar.
Import ListNotations.

Module Surface.
Inductive production := Empty (a:nat) | Lex (a k:nat) | Unit (a b:nat) | Pair (a b c:nat).
Record span := Span { nt:nat; lo:nat; hi:nat }.
Definition span_dec (x y:span) : {x=y}+{x<>y}.
Proof. decide equality; apply Nat.eq_dec. Defined.

(**md A source rule instance relates a production to an ordered set of premises.
Boundary ordinals range from zero through the end of the input, inclusive. *)
Inductive instance (ts:list token) : production -> edge span -> Prop :=
| inst_empty a i : i <= length ts -> instance ts (Empty a) (Edge (Span a i i) [])
| inst_lex a k i t : nth_error ts i = Some t -> kind t = k ->
    instance ts (Lex a k) (Edge (Span a i (S i)) [])
| inst_unit a b i j : i <= j -> j <= length ts ->
    instance ts (Unit a b) (Edge (Span a i j) [Span b i j])
| inst_pair a b c i j k : i <= j -> j <= k -> k <= length ts ->
    instance ts (Pair a b c) (Edge (Span a i k) [Span b i j;Span c j k]).

Inductive derives (g:list production) ts : span -> Prop :=
| use q e : In q g -> instance ts q e ->
    (forall x, In x (body e) -> derives g ts x) -> derives g ts (Finite.head e).

Definition boundaries ts := seq 0 (S (length (ts:list token))).
Definition instantiate ts q :=
  let bs := boundaries ts in
  flat_map (fun i =>
    match q with
    | Empty a => [Edge (Span a i i) []]
    | Lex a k => match nth_error ts i with
      | Some t => if kind t =? k then [Edge (Span a i (S i)) []] else []
      | None => [] end
    | Unit a b => flat_map (fun j => if i <=? j
      then [Edge (Span a i j) [Span b i j]] else []) bs
    | Pair a b c => flat_map (fun j => flat_map (fun k =>
      if (i <=? j) && (j <=? k)
      then [Edge (Span a i k) [Span b i j;Span c j k]] else []) bs) bs
    end) bs.
Lemma boundary_spec ts i : In i (boundaries ts) <-> i <= length ts.
Proof. unfold boundaries. rewrite in_seq. lia. Qed.
Lemma instance_exact ts q e : In e (instantiate ts q) <-> instance ts q e.
Proof.
  split.
  - unfold instantiate. intros H. apply in_flat_map in H as [i [I H]].
    apply boundary_spec in I. destruct q.
    + destruct H as [<-|[]]. constructor; auto.
    + destruct (nth_error ts i) as [t|] eqn:T; [|contradiction].
      destruct (kind t =? k) eqn:K; [|contradiction]. destruct H as [<-|[]].
      apply Nat.eqb_eq in K. econstructor; eauto.
    + apply in_flat_map in H as [j [J H]]. apply boundary_spec in J.
      destruct (i <=? j) eqn:B; [|contradiction]. destruct H as [<-|[]].
      constructor; auto. apply Nat.leb_le; auto.
    + apply in_flat_map in H as [j [_ H]]. apply in_flat_map in H as [k [K H]].
      apply boundary_spec in K. destruct (_ && _) eqn:B; [|contradiction].
      destruct H as [<-|[]]. apply andb_true_iff in B as [I' J'].
      constructor; auto; apply Nat.leb_le; auto.
  - intros D. destruct D; unfold instantiate; apply in_flat_map; exists i; split;
      try (apply boundary_spec; lia).
    + simpl; auto.
    + apply boundary_spec. assert (i < length ts) by (apply nth_error_Some; congruence). lia.
    + rewrite H,H0,Nat.eqb_refl. simpl; auto.
    + apply in_flat_map. exists j. split; [apply boundary_spec; lia|].
      apply Nat.leb_le in H. rewrite H. simpl; auto.
    + apply in_flat_map. exists j. split; [apply boundary_spec; lia|].
      apply in_flat_map. exists k. split; [apply boundary_spec; lia|].
      apply Nat.leb_le in H,H0. rewrite H,H0. simpl; auto.
Qed.

Definition ground g ts := flat_map (instantiate ts) g.
Definition recognize g ts := chart span_dec (ground g ts).
Lemma ground_exact g ts e : In e (ground g ts) <-> exists q, In q g /\ instance ts q e.
Proof. unfold ground. rewrite in_flat_map. setoid_rewrite instance_exact. reflexivity. Qed.
(**md
**Grounding preserves every derivable span, including empty spans.**

Unit cycles and nullable binary branches run through the same finite evaluator. *)
Theorem recognize_exact g ts x : In x (recognize g ts) <-> derives g ts x.
Proof.
  unfold recognize. rewrite chart_exact. split; induction 1.
  - apply ground_exact in H as [q [Q E]]. eapply use; eauto.
  - apply fire; auto. apply ground_exact. eauto.
Qed.
Example nullable_recursion :
  In (Span 0 0 0) (recognize [Unit 0 1; Pair 1 0 0; Empty 1] []).
Proof. vm_compute. auto. Qed.
Example adjacent_pair :
  In (Span 1 0 2) (recognize [Lex 0 7; Pair 1 0 0] [Tok 7 1 0; Tok 7 1 1]).
Proof. vm_compute. auto. Qed.
End Surface.
