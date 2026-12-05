From ClefSpec.Parsing Require Import Schedule.
Import ListNotations.
Section Stop.
Context {A : Type}.
Variable dec : forall x y:A, {x=y}+{x<>y}.
Definition quiet (p:list (edge A)) (c:list A) :=
  forallb (fun e => negb (enabled dec c e) ||
    (if in_dec dec (head e) c then true else false)) p.
Lemma quiet_closed p c : quiet p c=true <-> closed p c.
Proof.
  unfold quiet,closed. rewrite forallb_forall. split; intros H e E;
  specialize (H e E); destruct (enabled dec c e) eqn:B; simpl in *;
  destruct (in_dec dec (head e) c); intuition try discriminate.
  - exfalso. apply (enabled_spec dec) in H0. congruence.
  - exfalso. apply n,H. exact (proj1 (enabled_spec dec c e) B).
Qed.
(**md
**A sound partial batch schedule can stop as soon as every enabled head is present.**
*)
Theorem stopping_exact p bs :
  (forall b, In b bs -> incl b p) ->
  quiet p (execute dec bs [])=true ->
  forall x, In x (execute dec bs []) <-> provable p x.
Proof.
  intros Sub Q x. apply quiet_closed in Q. split.
  - apply execute_sound; auto. intros y [].
  - induction 1. apply Q; auto.
Qed.

End Stop.
