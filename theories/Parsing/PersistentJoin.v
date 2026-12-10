From ClefSpec.Parsing Require Export VerifiedFiles.
Import ListNotations.
Module PersistentJoin.
Import Surface.
Module D := SpanIndex.Directory.
Definition buckets := D.t (list span).
Definition lookup (m:buckets) k := SpanIndex.rows (D.find k m).
Fixpoint extend key xs (m:buckets) := match xs with
  | [] => m
  | x::rest => let tail := extend key rest m in
      D.add (key x) (x::lookup tail (key x)) tail end.
Definition models k xs m := forall q, lookup m q = filter (fun x => SpanIndex.same q (k x)) xs.
Lemma extend_correct k xs : forall old m, models k old m -> models k (xs++old) (extend k xs m).
Proof.
  induction xs as [|x xs IH]; intros old m H q; [apply H|].
  cbn [app extend filter]. unfold lookup at 1. rewrite SpanIndex.find_add.
  destruct (SpanIndex.same q (k x)) eqn:E.
  - apply SpanIndex.same_true in E. subst. cbn [SpanIndex.rows]. f_equal. apply IH,H.
  - apply IH,H.
Qed.
Definition empty : buckets := D.empty _.
Lemma models_empty k : models k [] empty.
Proof. intro q. unfold lookup,empty. rewrite SpanIndex.Facts.empty_o. reflexivity. Qed.
Definition left_key x := (nt x,0).
Definition right_key x := (nt x,lo x).
Record index := Index { lefts:buckets; rights:buckets }.
Definition start := Index empty empty.
Definition add xs idx := Index (extend left_key xs (lefts idx)) (extend right_key xs (rights idx)).
Definition covers idx xs := models left_key xs (lefts idx) /\ models right_key xs (rights idx).
Lemma start_ok : covers start [].
Proof. split; apply models_empty. Qed.
Lemma add_ok xs idx old : covers idx old -> covers (add xs idx) (xs++old).
Proof. intros [L R]; split; apply extend_correct; assumption. Qed.
Lemma left_exact idx xs b : covers idx xs ->
  lookup (lefts idx) (b,0) = SpanIndex.lefts (SpanIndex.build xs) b.
Proof. intros [L _]. rewrite L,SpanIndex.lefts_exact. apply filter_ext. intro x.
  unfold SpanIndex.same,left_key. simpl. rewrite andb_true_r. apply Nat.eqb_sym.
Qed.
Lemma right_exact idx xs b i : covers idx xs ->
  lookup (rights idx) (b,i) = SpanIndex.rights (SpanIndex.build xs) b i.
Proof. intros [_ R]. rewrite R,SpanIndex.rights_exact. apply filter_ext. intro x.
  unfold SpanIndex.same,right_key. simpl. rewrite (Nat.eqb_sym b (nt x)). reflexivity.
Qed.
Definition pairs a b d l r := flat_map (fun x => map (fun y => Span a (lo x) (hi y))
  (lookup (rights r) (d,hi x))) (lookup (lefts l) (b,0)).
Lemma pairs_exact a b d l r xs ys : covers l xs -> covers r ys ->
  pairs a b d l r = Frontier.pairs a b d (SpanIndex.build xs) (SpanIndex.build ys).
Proof. intros L R. unfold pairs,Frontier.pairs. rewrite (left_exact _ _ _ L).
  apply flat_map_ext. intro x. rewrite (right_exact _ _ _ _ R). reflexivity.
Qed.
Definition delta all fresh q := match q with
  | Unit a b => map (fun x => Span a (lo x) (hi x)) (lookup (lefts fresh) (b,0))
  | Pair a b d => pairs a b d fresh all ++ pairs a b d all fresh
  | _ => [] end.
Lemma delta_exact q all fr xs fs : covers all xs -> covers fr fs ->
  delta all fr q = Frontier.delta (SpanIndex.build xs) (SpanIndex.build fs) q.
Proof. intros A F. destruct q; cbn [delta Frontier.delta]; try reflexivity.
  - rewrite (left_exact _ _ _ F). reflexivity.
  - rewrite (pairs_exact _ _ _ _ _ _ _ F A),(pairs_exact _ _ _ _ _ _ _ A F). reflexivity.
Qed.
Fixpoint run g fuel old idx batch :=
  match Frontier.fresh batch with
  | [] => old
  | (_::_) as f =>
    let c := f++old in match fuel with
    | 0 => c
    | S n => let all := add f idx in let fr := add f start in
      run g n c all (Frontier.collect (Frontier.seen batch) (flat_map (delta all fr) g)) end end.
Lemma run_exact g n : forall old idx batch, covers idx old ->
  run g n old idx batch = Frontier.run (Frontier.generate g) n old batch.
Proof.
  induction n as [|n IH]; intros old idx [seen f] H; destruct f as [|x f]; try reflexivity.
  cbn [run Frontier.run Frontier.fresh Frontier.seen]. set (fs:=x::f).
  assert (A:=add_ok fs idx old H). assert (F:=add_ok fs start [] start_ok).
  rewrite app_nil_r in F. rewrite IH by exact A. f_equal. f_equal.
  unfold Frontier.generate. apply flat_map_ext. intro q. apply delta_exact; assumption.
Qed.
Definition recognize g ts := run g (S (Frontier.bound g ts)) [] start
  (Frontier.collect (Frontier.Seen.empty unit) (ArrayJoin.next g ts [])).
(**md **Carrying the two persistent lookup tables across rounds preserves the
entire ordered chart.** This includes duplicates, traversal order and all
partial spans for arbitrary grammars and inputs. *)
Theorem chart_exact g ts : recognize g ts = Frontier.recognize g ts.
Proof. unfold recognize,Frontier.recognize,Frontier.solve. apply run_exact,start_ok. Qed.
End PersistentJoin.


