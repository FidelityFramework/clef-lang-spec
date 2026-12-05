From Stdlib Require Import FMapAVL Structures.OrderedTypeEx FMapFacts.
From ClefSpec.Parsing Require Export Plan.
Import ListNotations.
Module JoinIndex.
Module M := FMapAVL.Make(Nat_as_OT).
Module Facts := WFacts_fun Nat_as_OT M.
Definition bucket (m : M.t (list fact)) k :=
  match M.find k m with Some xs => xs | None => [] end.
Definition start (f:fact) := first (fst f).
Fixpoint build (c:list fact) : M.t (list fact) :=
  match c with
  | [] => M.empty _
  | f::cs => let m := build cs in M.add (start f) (f::bucket m (start f)) m end.
Lemma bucket_exact c k f : In f (bucket (build c) k) <-> In f c /\ start f=k.
Proof.
  induction c as [|a cs IH].
  - unfold bucket; simpl. tauto.
  - cbn [build]. unfold bucket at 1. destruct (Nat.eq_dec (start a) k) as [E|N].
    + rewrite Facts.add_eq_o by exact E. rewrite E. simpl. rewrite IH. intuition congruence.
    + rewrite Facts.add_neq_o by exact N. change (In f (bucket (build cs) k) <-> In f (a::cs) /\ start f=k).
      rewrite IH. simpl. intuition congruence.
Qed.

Definition lookup_join ts c (m:M.t (list fact)) q :=
  collect (select (left_nt q) c) (fun a =>
    collect (select (right_nt q) (bucket m (S (last (fst a))))) (combine ts q a)).
Lemma joins_exact ts c q f :
  In f (lookup_join ts c (build c) q) <-> In f (execute ts c (compile_rule q)).
Proof.
  unfold lookup_join,execute,collect; simpl. rewrite !in_flat_map. split;
    intros [a [A B]]; exists a; split; auto; apply in_flat_map in B as [b [B J]];
    apply in_flat_map; exists b; split; auto; apply filter_In in B as [B K]; apply filter_In;
    split; auto.
  - apply bucket_exact in B. tauto.
  - apply bucket_exact. split; auto. destruct a as [l x], b as [r y].
    apply combine_spec in J as [t [_ [_ [_ [_ [I _]]]]]]. exact I.
Qed.
Definition step G ts c :=
  let m := build c in nodup fact_dec (c ++ leaves G ts ++ collect (rules G) (lookup_join ts c m)).
Lemma step_exact G ts c f : In f (step G ts c) <-> In f (plan_step G ts c).
Proof.
  unfold step,plan_step,compile,collect. rewrite !nodup_In,!in_app_iff.
  setoid_rewrite in_flat_map. setoid_rewrite in_map_iff. split;
    intros [H|[H|H]]; auto; right; right.
  - destruct H as [q [Q J]]. exists (compile_rule q). split; [eauto|apply joins_exact; auto].
  - destruct H as [p [[q [<- Q]] J]]. exists q. split; auto. apply joins_exact; auto.
Qed.
Fixpoint rounds G ts n := match n with 0 => [] | S k => step G ts (rounds G ts k) end.
Lemma rounds_exact G ts n : forall f, In f (rounds G ts n) <-> In f (Closure.rounds G ts n).
Proof.
  induction n; intro f; [reflexivity|]. simpl. rewrite step_exact,compiled_step.
  split; apply step_monotone; intros a A; apply IHn; auto.
Qed.
(**md
**Boundary-indexed joins preserve the entire reference chart.**

An AVL map on right-child start ordinals filters candidate pairs before the
guarded join. The same immutable index serves all productions in a round. *)
Theorem indexed_joins_exact G ts p w :
  In (p,w) (rounds G ts (length ts)) <-> derives G ts p w.
Proof. rewrite rounds_exact. apply closure_exact. Qed.
End JoinIndex.
