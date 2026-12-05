From ClefSpec.Parsing Require Import BindingPlan ActionYield ReductionTree SelectedActions BindingAst.
From Stdlib Require Import List Arith.
Import ListNotations.
Module PlanGrammar.
Import BindingPlan.
Module R := ReductionTree.
Definition symbol c := match c with atomic=>23 | application=>7 | minus=>160 | declaration=>81 | argument=>14 end.
Definition produces n ids := exists t, forall stack, R.run grammar ids stack=Some ((n,t)::stack).
Lemma emitted src dst ids out : produces (symbol src) ids -> emit src dst ids=Some out -> produces (symbol dst) out.
Proof.
  intros [t T]. unfold emit. destruct src,dst;cbn [wrap option_map];try discriminate;
    intros [= <-];eexists;intro stack;rewrite R.run_app,T;reflexivity.
Qed.
Lemma unary_block n m ids ending : produces n ids ->
  (forall t, exists u, forall stack, R.run grammar ending ((n,t)::stack)=Some ((m,u)::stack)) ->
  produces m (ids++ending).
Proof. intros [t T] F;destruct (F t) as [u U]. exists u;intro;rewrite R.run_app,T;apply U. Qed.
Lemma binary_block n m k a b ending : produces n a -> produces m b ->
  (forall l r,exists t,forall stack,R.run grammar ending ((m,r)::(n,l)::stack)=Some ((k,t)::stack)) ->
  produces k (a++b++ending).
Proof. intros [l L] [r Rr] F;destruct (F l r) as [t H].
  exists t;intro;rewrite R.run_app,L,R.run_app,Rr;apply H. Qed.

Theorem term_grammar x : forall cat ids, term x cat=Some ids -> produces (symbol cat) ids.
Proof.
  induction x as [s lo hi|a lo hi|op c l IL r IR|op c x IH|c x IH h|f IF x IX];intros cat ids;cbn [term].
  - apply emitted. eexists;reflexivity.
  - destruct a as [s|[b w z|u]];try discriminate.
    + apply emitted;eexists;reflexivity.
    + destruct b,w;apply emitted;eexists;reflexivity.
  - destruct (term l declaration) as [ls|] eqn:L,(term r declaration) as [rs|] eqn:E;try discriminate.
    apply emitted. eapply binary_block;[exact (IL _ _ L)|exact (IR _ _ E)|].
    intros;destruct op;eexists;reflexivity.
  - destruct cat; try (destruct (term x minus) as [xs|] eqn:E;[|discriminate];
       apply emitted;eapply unary_block;[exact (IH _ _ E)|];intro;destruct (S c=?ActionYield.first x),op;eexists;reflexivity).
    destruct (S c=?ActionYield.first x);try discriminate.
    destruct (term x atomic) as [xs|] eqn:E;try discriminate. intros [= <-].
    eapply unary_block;[exact (IH _ _ E)|];intro;eexists;reflexivity.
  - destruct (term x declaration) as [xs|] eqn:E;try discriminate. apply emitted.
    eapply unary_block;[exact (IH _ _ E)|];intro;eexists;reflexivity.
  - destruct (match x with N.Paren c _ _=>ActionYield.ends_in_name f && (N.stop f=?c) | _=>false end); (
      cbv iota; cbn zeta;
      match goal with |- context[term f ?a] => destruct (term f a) as [fs|] eqn:F end;try discriminate;
      match goal with |- context[term x ?a] => destruct (term x a) as [xs|] eqn:E end;try discriminate;
      apply emitted; eapply binary_block;[exact (IF _ _ F)|exact (IX _ _ E)|intros;eexists;reflexivity]).
Qed.

Lemma binding_grammar ids : produces 81 ids -> produces 118 (bind ids).
Proof. intros [t T];unfold bind. eexists;intro stack;rewrite R.run_app.
  let prefix := (eval vm_compute in (R.run grammar binding_start stack)) in change (R.run grammar binding_start stack) with prefix; cbn iota;rewrite R.run_app,T;reflexivity. Qed.
Theorem expression_grammar x ids : expression x=Some ids -> produces 81 ids.
Proof. revert ids;induction x as [row c t|h v IV b IB];intros ids;cbn [expression].
  - apply (term_grammar t declaration).
  - destruct (expression v) as [vs|] eqn:V,(expression b) as [bs|] eqn:B;try discriminate.
    intros [= <-];eapply (binary_block 118 81 81 (bind vs) bs [601;597;588;614]);[apply binding_grammar, IV;reflexivity|apply IB;reflexivity|intros;eexists;reflexivity].
Qed.
(**md Every production sequence generated from a raw binding determines a
licensed whole-file grammar tree, before running the certificate checker. *)
Theorem choices_licensed raw ids : choices raw=Some ids ->
  exists t,R.licensed grammar (Normalize.Nonterminal ClefProductions.implementationFile) t /\ R.codes t=ids.
Proof.
  unfold choices;destruct (L.parse raw) as [b|];try discriminate.
  destruct (expression _) as [xs|] eqn:E;try discriminate. intros [= <-].
  destruct (binding_grammar _ (expression_grammar _ _ E)) as [u U].
  assert (T:exists t,R.recover grammar ClefProductions.implementationFile (file xs)=Some t).
  { unfold file,R.recover;rewrite R.run_app;let prefix := (eval vm_compute in (R.run grammar [168;262] [])) in change (R.run grammar [168;262] []) with prefix;cbn iota;rewrite R.run_app,U;eexists;reflexivity. }
  destruct T as [t T];exists t;apply R.exact,T.
Qed.
End PlanGrammar.
