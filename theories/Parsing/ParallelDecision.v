From ClefSpec.Parsing Require Import PersistentJoin GuardedJoin Parallel VerifiedFiles.
Import ListNotations.
Module ParallelDecision.
Import Surface PersistentJoin.
Definition has (root:span) := existsb (fun x=>if span_dec root x then true else false).
Lemma has_exact root xs : has root xs=true <-> In root xs.
Proof. unfold has;rewrite existsb_exists. split.
 - intros [x [I E]];destruct (span_dec root x);congruence.
 - intro I;exists root;split;auto;destruct (span_dec root root);congruence.
Qed.
Fixpoint decide cuts g root fuel idx batch :=
  let fresh:=Frontier.fresh batch in
  if has root fresh then true else
  match fresh,fuel with
  | _::_,S n => let all:=add fresh idx in let fr:=add fresh start in
    decide cuts g root n all (Frontier.collect (Frontier.seen batch)
       (Parallel.join cuts (GuardedJoin.delta all fr) g))
  | _,_=>false end.

Lemma run_exact cuts g root n : forall old idx batch,
  In root (GuardedJoin.run g n old idx batch) <->
  In root old \/ decide cuts g root n idx batch=true.
Proof.
 induction n as [|n IH];intros old idx [seen [|x xs]];
 cbn [GuardedJoin.run decide Frontier.fresh Frontier.seen];try (cbn [has existsb];intuition discriminate).
 - rewrite in_app_iff. destruct (has root (x::xs)) eqn:F.
   + apply has_exact in F;tauto.
   + assert (~In root (x::xs)) by (intro I;apply has_exact in I;congruence). intuition discriminate.
 - rewrite IH,in_app_iff,Parallel.join_exact. destruct (has root (x::xs)) eqn:F.
   + apply has_exact in F;tauto.
   + assert (~In root (x::xs)) by (intro I;apply has_exact in I;congruence). tauto.
Qed.
Definition accepts cuts g ts := decide cuts g (VerifiedFiles.root ts) (S (Frontier.bound g ts)) start
  (Frontier.collect (Frontier.Seen.empty unit) (ArrayJoin.next g ts [])).
(**md The first whole-input root suffices for recognition. Rejecting inputs
exhaust the productive frontier. Rule chunks share each round's indices. *)
Theorem whole_file_exact cuts ts :
  accepts cuts (Normalize.compile ClefProductions.rules) ts=true <->
  Normalize.derives ClefProductions.rules ts ClefProductions.implementationFile 0 (length ts).
Proof.
 rewrite <- VerifiedFiles.whole_file_exact. unfold VerifiedFiles.recognize.
 rewrite <- GuardedJoin.chart_exact. unfold GuardedJoin.recognize,accepts.
 rewrite (run_exact cuts). cbn [In];tauto.
Qed.
End ParallelDecision.
