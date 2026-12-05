From ClefSpec.Parsing Require Export Demand SpanIndex.
Import ListNotations.
Module ArrayJoin.
Import Surface Forest.
Definition emit ts q idx := match q with
| Empty _ | Lex _ _ => instantiate ts q
| Unit a b => map (fun x => Edge (Span a (lo x) (hi x)) [x]) (SpanIndex.lefts idx b)
| Pair a b d => flat_map (fun l =>
    map (fun r => Edge (Span a (lo l) (hi r)) [l;r]) (SpanIndex.rights idx d (hi l)))
    (SpanIndex.lefts idx b) end.

(**md
**One indexed batch emits the same edges in the same order for any chart snapshot.**
*)
Theorem emit_exact ts q c : emit ts q (SpanIndex.build c) = Demand.emit ts q c.
Proof.
  destruct q; cbn [emit Demand.emit]; unfold Demand.select; try reflexivity;
    rewrite SpanIndex.lefts_exact; try reflexivity.
  apply flat_map_ext. intro l. rewrite SpanIndex.rights_exact. reflexivity.
Qed.
Definition next g ts c := let idx := SpanIndex.build c in
  flat_map (fun q => map (@Finite.head span) (emit ts q idx)) g.
Lemma next_exact g ts c : next g ts c = Demand.next g ts c.
Proof. unfold next,Demand.next. apply flat_map_ext. intro q. rewrite emit_exact. reflexivity. Qed.
Fixpoint discover g ts fuel todo c :=
  match fuel with 0 => c | S n =>
    let test := Demand.hit (next g ts c) in
    let ready := filter test todo in match ready with [] => c | _::_ =>
      discover g ts n (filter (fun x => negb (test x)) todo) (ready++c) end end.
Lemma discover_exact g ts n : forall todo c,
  discover g ts n todo c = Demand.discover g ts n todo c.
Proof. induction n; intros; simpl; auto. rewrite next_exact.
  destruct (filter _ todo); auto. Qed.
Definition recognize g ts := let u := nodup span_dec (Demand.universe g ts) in
  discover g ts (length u) u [].
Definition emit_forest g ts c := let idx := SpanIndex.build c in
  flat_map (fun iq => map (fun e => (fst iq,e)) (emit ts (snd iq) idx)) (label g).
Definition forest g ts := emit_forest g ts (recognize g ts).
(**md
**Indexed saturation preserves the complete chart.**
*)
Theorem chart_exact g ts : recognize g ts = Demand.recognize g ts.
Proof. apply discover_exact. Qed.
(**md
**The final indexed forest preserves every production identifier and split.**
*)
Theorem forest_exact g ts : forest g ts = Demand.forest g ts.
Proof. unfold forest,emit_forest,Demand.forest. rewrite chart_exact.
  apply flat_map_ext. intros [i q]. simpl. rewrite emit_exact. reflexivity. Qed.
Corollary witness_exact g ts w x : reads (forest g ts) w x <-> reads (packed_source g ts) w x.
Proof. rewrite forest_exact. apply Demand.reference_witness. Qed.
(**md Each compatible right row produces one binary edge. This counts emitted
pairs separately from the cost of constructing the shared index or locating
a bucket. *)
Lemma pair_count ts a b d idx :
  length (emit ts (Pair a b d) idx) =
  fold_right (fun l n => length (SpanIndex.rights idx d (hi l)) + n)
             0 (SpanIndex.lefts idx b).
Proof.
  cbn [emit]. induction (SpanIndex.lefts idx b); simpl; auto.
  rewrite length_app,length_map,IHl. reflexivity.
Qed.

Example nullable_cycle :
  In (Span 0 0 0) (recognize [Unit 0 1; Pair 1 0 0; Empty 1] []).
Proof. rewrite chart_exact. exact Demand.seeded_nullable_cycle. Qed.
Example ambiguous_root :
  let a := SourceWitness.leaf 0 in
  let db := forest SourceWitness.ambiguous_grammar SourceWitness.triple in
  reads db (SourceWitness.pair_tree (SourceWitness.pair_tree a a) a)
    (SourceWitness.expr_span 0 3) /\
  reads db (SourceWitness.pair_tree a (SourceWitness.pair_tree a a))
    (SourceWitness.expr_span 0 3).
Proof. cbv zeta. rewrite forest_exact. exact Demand.two_bracketings. Qed.
End ArrayJoin.
