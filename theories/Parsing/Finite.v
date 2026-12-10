From Stdlib Require Export List Bool Arith Lia.
Import ListNotations.

Record edge (A : Type) := Edge { head : A; body : list A }.
Arguments Edge {A}.
Arguments head {A}.
Arguments body {A}.

Section Deductions.
Context {A : Type}.
Variable eq_dec : forall x y : A, {x=y}+{x<>y}.

Inductive provable (program : list (edge A)) : A -> Prop :=
| fire e : In e program -> (forall x, In x (body e) -> provable program x) ->
    provable program (head e).

Definition enabled c (e : edge A) :=
  forallb (fun x => if in_dec eq_dec x c then true else false) (body e).
Lemma enabled_spec c e : enabled c e = true <-> incl (body e) c.
Proof.
  unfold enabled, incl. rewrite forallb_forall. split; intros H x X;
  specialize (H x X); destruct (in_dec eq_dec x c); auto; discriminate.
Qed.

(**md Every productive batch removes at least one rule from the pending list.
A rule needs to fire only once for recognition. *)
Fixpoint saturate fuel (todo : list (edge A)) (c : list A) :=
  match fuel with
  | 0 => c
  | S n => let ready := filter (enabled c) todo in
    match ready with
    | [] => c
    | _::_ => saturate n (filter (fun e => negb (enabled c e)) todo)
                        (map head ready ++ c)
    end
  end.
Definition chart (p : list (edge A)) := saturate (length p) p [].
Definition closed (p : list (edge A)) c :=
  forall e, In e p -> incl (body e) c -> In (head e) c.

Lemma split_count (f : edge A -> bool) p :
  length (filter f p) + length (filter (fun x => negb (f x)) p) = length p.
Proof. induction p; simpl; auto. destruct (f a); simpl; lia. Qed.

Lemma saturate_closed fuel : forall todo c, length todo <= fuel ->
  incl c (saturate fuel todo c) /\ closed todo (saturate fuel todo c).
Proof.
  induction fuel as [|n IH]; intros todo c bound.
  - destruct todo; simpl in *; [split; [apply incl_refl|intros e []]|lia].
  - cbn [saturate]. destruct (filter (enabled c) todo) as [|e es] eqn:F.
    + split; [apply incl_refl|]. intros r R B. apply enabled_spec in B.
      assert (In r (filter (enabled c) todo)) by (apply filter_In; auto).
      rewrite F in H. contradiction.
    + pose proof (split_count (enabled c) todo) as Count. rewrite F in Count.
      specialize (IH (filter (fun r => negb (enabled c r)) todo)
        (map head (e::es) ++ c) ltac:(simpl in Count; lia)) as [Ext Cl].
      split.
      * intros x X. apply Ext,in_or_app. auto.
      * intros r R B. destruct (enabled c r) eqn:E.
        -- apply Ext,in_or_app. left. apply in_map. rewrite <- F. apply filter_In; auto.
        -- apply Cl; auto. apply filter_In. rewrite E. auto.
Qed.
Lemma saturate_sound p fuel : forall todo c, incl todo p ->
  (forall x, In x c -> provable p x) -> forall x, In x (saturate fuel todo c) -> provable p x.
Proof.
  induction fuel as [|n IH]; intros todo c Sub Sound x X; simpl in X; auto.
  destruct (filter (enabled c) todo) as [|e es] eqn:F; auto.
  eapply IH; [| |exact X].
  - intros r R. apply filter_In in R. apply Sub. tauto.
  - intros y Y. apply in_app_iff in Y as [Y|Y]; auto.
    apply in_map_iff in Y as [r [<- R]]. rewrite <- F in R.
    apply filter_In in R as [R E]. apply enabled_spec in E.
    apply fire; auto.
Qed.

(**md
**Finite saturation decides derivability even in the presence of cycles.**

The fuel bound is the number of ground rules. Seedless cycles produce no facts. *)
Theorem chart_exact p x : In x (chart p) <-> provable p x.
Proof.
  split.
  - apply saturate_sound; [apply incl_refl|intros y []].
  - intros D. induction D. apply (proj2 (saturate_closed (length p) p [] (le_n _)) e); auto.
Qed.
End Deductions.

Definition loop_program := [Edge 0 [1]; Edge 1 [0]].
Example unseeded_cycle : chart Nat.eq_dec loop_program = [].
Proof. reflexivity. Qed.
Example seeded_cycle : In 1 (chart Nat.eq_dec (Edge 0 [] :: loop_program)).
Proof. simpl; auto. Qed.
