From ClefSpec.Parsing Require Export Frontier Parallel.
Module ParallelFrontier.
Definition generate cuts g c f :=
  let all := SpanIndex.build c in let fr := SpanIndex.build f in
  Parallel.join cuts (Frontier.delta all fr) g.
Lemma generate_exact cuts g c f : generate cuts g c f = Frontier.generate g c f.
Proof. apply Parallel.join_exact. Qed.
Definition recognize cuts g ts := Frontier.solve g ts (generate cuts g).
Theorem chart_exact cuts g ts : recognize cuts g ts = Frontier.recognize g ts.
Proof. apply Frontier.run_ext. apply generate_exact. Qed.
Definition forest cuts g ts := Parallel.forest_on cuts g ts (recognize cuts g ts).
Theorem forest_exact cuts g ts : forest cuts g ts = Frontier.forest g ts.
Proof. unfold forest,Frontier.forest. rewrite chart_exact. apply Parallel.forest_on_exact. Qed.
Corollary witness_exact cuts g ts w x :
  Forest.reads (forest cuts g ts) w x <-> Forest.reads (Forest.packed_source g ts) w x.
Proof. rewrite forest_exact. apply Frontier.witness_exact. Qed.
End ParallelFrontier.
