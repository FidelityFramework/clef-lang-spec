From ClefSpec.Parsing Require Export Closure.
Import ListNotations.

(**md A generated join plan selects each child relation by nonterminal before
forming candidate pairs. All plans read the same previous chart snapshot. *)
Record join_plan := JoinPlan { select_left : nat; select_right : nat; production : rule }.
Definition compile_rule q := JoinPlan (left_nt q) (right_nt q) q.
Definition compile G := map compile_rule (rules G).
Definition select a (c : list fact) := filter (fun f => symbol (fst f) =? a) c.
Definition execute ts c plan :=
  collect (select (select_left plan) c) (fun x =>
    collect (select (select_right plan) c) (combine ts (production plan) x)).
Definition plan_step G ts c := nodup fact_dec
  (c ++ leaves G ts ++ collect (compile G) (execute ts c)).
Fixpoint plan_rounds G ts n :=
  match n with 0 => [] | S k => plan_step G ts (plan_rounds G ts k) end.
Definition generated_chart G ts := plan_rounds G ts (length ts).

Lemma execute_rule ts c q f : In f (execute ts c (compile_rule q)) <->
  exists a b, In a c /\ In b c /\ In f (combine ts q a b).
Proof.
  unfold execute, select, collect. simpl. rewrite in_flat_map. split.
  - intros [a [L H]]. apply in_flat_map in H as [b [R J]].
    apply filter_In in L,R. exists a,b. tauto.
  - intros [[l x] [[r y] [L [R J]]]]. pose proof J as K.
    apply combine_spec in K as [t [_ [_ [A [B _]]]]].
    exists (l,x). split.
    + apply filter_In. simpl. rewrite A,Nat.eqb_refl. auto.
    + apply in_flat_map. exists (r,y). split; auto.
      apply filter_In. simpl. rewrite B,Nat.eqb_refl. auto.
Qed.
Lemma compiled_step G ts c f : In f (plan_step G ts c) <-> In f (step G ts c).
Proof.
  unfold plan_step, collect. rewrite nodup_In,!in_app_iff,step_spec,in_flat_map.
  unfold compile. setoid_rewrite in_map_iff. split.
  - intros [H|[H|[p [[q [<- Q]] E]]]]; auto.
    apply execute_rule in E. firstorder.
  - intros [H|[H|[q [a [b [Q [A [B J]]]]]]]]; auto.
    right; right. exists (compile_rule q). split; [eauto|]. apply execute_rule. eauto.
Qed.
Lemma compiled_rounds G ts n : forall f, In f (plan_rounds G ts n) <-> In f (rounds G ts n).
Proof.
  induction n; intro f; [reflexivity|]. simpl. rewrite compiled_step. split;
    apply step_monotone; intros a A; apply IHn; auto.
Qed.
(**md
**Generated join plans preserve every chart witness.**

Each grammar production lowers to two selections and a guarded join. The result
covers all spans, all nonterminals, and all competing trees. *)
Theorem generated_exact G ts p w :
  In (p,w) (generated_chart G ts) <-> derives G ts p w.
Proof. unfold generated_chart. rewrite compiled_rounds. apply closure_exact. Qed.
