From ClefSpec.Parsing Require Export Frontier.
Import ListNotations Surface SourceWitness.
Module OutputBounds.
Definition input n := repeat same_token n.
Definition sp i j := Span 0 i j.
Lemma every_interval n i j : i<j -> j<=n -> derives ambiguous_grammar (input n) (sp i j).
Proof.
  intros I J. remember (j-i) as width. revert i j I J Heqwidth.
  induction width as [|d IH]; intros; [lia|].
  assert (L : forall k, k<n -> derives ambiguous_grammar (input n) (sp k (S k))).
  { intros k K. eapply use with (q:=Lex 0 7) (e:=Edge (sp k (S k)) []);
    [simpl;auto| |intros z []]. apply inst_lex with same_token; auto.
    unfold input. apply nth_error_repeat. exact K. }
  destruct d as [|d]; [replace j with (S i) by lia; apply L;lia|].
  eapply use with (q:=Pair 0 0 0) (e:=Edge (sp i j) [sp i (S i);sp (S i) j]).
  - simpl;auto.
  - apply inst_pair; unfold input; rewrite ?repeat_length;lia.
  - intros z [<-|[<-|[]]]; [apply L|apply IH];lia.
Qed.
Definition alternative '(i,(k,j)) := (1,Edge (sp i j) [sp i k;sp k j]).
Lemma every_split n i k j : i<k -> k<j -> j<=n ->
  In (alternative (i,(k,j))) (Frontier.forest ambiguous_grammar (input n)).
Proof.
  intros. apply Frontier.forest_exact,Demand.entry_exact. exists (Pair 0 0 0).
  split; [reflexivity|]. split.
  - apply inst_pair; unfold input;rewrite ?repeat_length;lia.
  - intros z [<-|[<-|[]]];apply every_interval;lia.
Qed.
Lemma injective_map {A B} (f:A->B) xs :
  (forall x y, f x=f y -> x=y) -> NoDup xs -> NoDup (map f xs).
Proof.
  intros F. induction 1; cbn;constructor; auto. intro I.
  apply in_map_iff in I as [y [Y M]]. apply F in Y;subst;auto.
Qed.
Lemma product_distinct {A B} (xs:list A) (ys:list B) : NoDup xs -> NoDup ys ->
  NoDup (list_prod xs ys).
Proof.
  intros X Y. induction X as [|x xs N D IH]; cbn; [constructor|].
  apply NoDup_app; auto.
  - apply injective_map; auto. congruence.
  - intros [a b] H P. apply in_map_iff in H as [? [[= E F] _]]. subst.
    apply in_prod_iff in P. tauto.
Qed.
Definition ends m := seq (2*m) m.
Definition starts m := seq 0 m.
Definition splits m := seq m m.
(**md **Materializing the full chart takes at least m squared entries on a
one-symbol input of length 3m.** This counts distinct observable spans,
independently of the rule schedule and machine representation. *)
Theorem chart_lower_bound m :
  m*m <= length (Frontier.recognize ambiguous_grammar (input (3*m))).
Proof.
  set (points:=list_prod (starts m) (ends m)).
  set (rows:=map (fun p:nat*nat => sp (fst p) (snd p)) points).
  assert (L:length rows=m*m) by (unfold rows,points,starts,ends;rewrite length_map,length_prod,!length_seq;auto).
  rewrite <- L. apply NoDup_incl_length.
  - apply injective_map; [intros [a b] [c d] E;injection E as -> ->;auto|].
    apply product_distinct;apply seq_NoDup.
  - intros x X. apply in_map_iff in X as [[i j] [<- M]].
    apply in_prod_iff in M as [I J]. apply in_seq in I,J.
    apply Frontier.recognize_exact,every_interval;cbn;lia.
Qed.

(**md **Storing all labelled alternatives takes at least m cubed entries
on the same input.** The proof picks m starts, m splits and m ends in
disjoint ranges. Each triple identifies a different finite forest edge. *)
Theorem forest_lower_bound m :
  m*(m*m) <= length (Frontier.forest ambiguous_grammar (input (3*m))).
Proof.
  set (points:=list_prod (starts m) (list_prod (splits m) (ends m))).
  set (rows:=map alternative points).
  assert (L:length rows=m*(m*m)) by
    (unfold rows,points,starts,splits,ends;rewrite length_map,!length_prod,!length_seq;auto).
  rewrite <- L. apply NoDup_incl_length.
  - apply injective_map; [intros [a [b c]] [i [j k]] E; inversion E; reflexivity|].
    apply product_distinct; [apply seq_NoDup|apply product_distinct;apply seq_NoDup].
  - intros x X. apply in_map_iff in X as [[i [k j]] [<- M]].
    apply in_prod_iff in M as [I M]. apply in_prod_iff in M as [K J].
    apply in_seq in I,K,J. apply every_split;lia.
Qed.
End OutputBounds.

