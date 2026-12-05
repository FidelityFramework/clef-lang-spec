From ClefSpec.Parsing Require Export Surface.
Import ListNotations.
Module Positioned.
Inductive guard := Any | SameLine | LaterAligned | LaterIndented.
Definition relation g l r : Prop := match g with
  | Any => True | SameLine => line l = line r
  | LaterAligned => line l < line r /\ column l = column r
  | LaterIndented => line l < line r /\ column l < column r end.
Definition test g l r := match g with
  | Any => true | SameLine => line l =? line r
  | LaterAligned => (line l <? line r) && (column l =? column r)
  | LaterIndented => (line l <? line r) && (column l <? column r) end.
Lemma reflected g l r : test g l r = true <-> relation g l r.
Proof. destruct g; simpl; rewrite ?andb_true_iff, ?Nat.eqb_eq, ?Nat.ltb_lt; tauto. Qed.
Definition allowed ts g (e:edge Surface.span) : Prop :=
  match g, body e with
  | Any,_ => True
  | _,[l;r] => exists a b, nth_error ts (Surface.lo l) = Some a /\
      nth_error ts (Surface.lo r) = Some b /\ relation g a b
  | _,_ => False end.
Definition check ts g (e:edge Surface.span) :=
  match g, body e with
  | Any,_ => true
  | _,[l;r] => match nth_error ts (Surface.lo l), nth_error ts (Surface.lo r) with
       | Some a, Some b => test g a b | _,_ => false end
  | _,_ => false end.
Lemma check_exact ts g e : check ts g e = true <-> allowed ts g e.
Proof.
  destruct g; [simpl; tauto|..]; unfold check,allowed;
  destruct (body e) as [|l [|r [|z rest]]]; try (simpl; intuition discriminate);
  destruct (nth_error ts (Surface.lo l)) as [a|], (nth_error ts (Surface.lo r)) as [b|];
  try (split; [discriminate|intros [u [v [E [F P]]]]; congruence]);
  (rewrite reflected; split; [intro P; exists a,b; auto|intros [u [v [[= <-] [[= <-] P]]]]; exact P]).
Qed.
Definition guarded := (Surface.production * guard)%type.
Definition ground (g:list guarded) ts :=
  flat_map (fun q => filter (check ts (snd q)) (Surface.instantiate ts (fst q))) g.
Inductive derives (g:list guarded) ts : Surface.span -> Prop :=
| use q guard e : In (q,guard) g -> Surface.instance ts q e -> allowed ts guard e ->
  (forall x, In x (body e) -> derives g ts x) -> derives g ts (Finite.head e).
(**md
**Guarded grounding enforces the source line and column constraints.**
*)
Theorem guarded_exact g ts x : In x (chart Surface.span_dec (ground g ts)) <-> derives g ts x.
Proof.
  rewrite chart_exact. split; induction 1.
  - apply in_flat_map in H as [[q guard] [Q H]]. apply filter_In in H as [E P].
    apply Surface.instance_exact in E. apply check_exact in P. eapply use; eauto.
  - apply fire; auto. apply in_flat_map. exists (q,guard0). split; auto.
    apply filter_In. split; [apply Surface.instance_exact|apply check_exact]; auto.
Qed.
Example blank_lines : test LaterAligned (Tok 0 1 3) (Tok 2 5 3) = true.
Proof. reflexivity. Qed.
Example missing_anchor : check [] LaterIndented (Edge (Surface.Span 0 0 0)
  [Surface.Span 1 0 0;Surface.Span 1 0 0]) = false.
Proof. reflexivity. Qed.
End Positioned.
