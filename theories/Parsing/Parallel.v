From ClefSpec.Parsing Require Export ArrayJoin.
Import ListNotations.

Module Parallel.
(** At most [S cuts] contiguous tasks. The caller chooses a width once;
    the last task takes the suffix. Even width zero preserves the input. *)
Fixpoint split {A} (cuts width:nat) (xs:list A) : list (list A) :=
  match xs with
  | [] => []
  | _::_ => match cuts with
    | 0 => [xs]
    | S n => firstn width xs :: split n width (skipn width xs)
    end
  end.

Lemma split_exact {A} cuts width (xs:list A) :
  concat (split cuts width xs) = xs.
Proof.
  revert xs. induction cuts as [|n IH]; intros [|x xs]; cbn [split concat]; try reflexivity.
  - rewrite app_nil_r. reflexivity.
  - rewrite IH. apply firstn_skipn.
Qed.

Lemma task_bound {A} cuts width (xs:list A) : length (split cuts width xs) <= S cuts.
Proof. revert xs. induction cuts; intros [|x xs]; simpl; try lia. apply le_n_S,IHcuts. Qed.

(** Extraction implements this pure map by starting independent workers
    and collecting their replies in argument order. *)
Definition ordered_map {A B} (f:A->B) (xs:list A) := map f xs.
Definition join {A B} cuts (emit:A->list B) (xs:list A) :=
  let width := Nat.div (length xs + cuts) (S cuts) in
  concat (ordered_map (flat_map emit) (split cuts width xs)).

Lemma recombine {A B} (emit:A->list B) chunks :
  concat (ordered_map (flat_map emit) chunks) = flat_map emit (concat chunks).
Proof. induction chunks; simpl; auto. rewrite flat_map_app,IHchunks. reflexivity. Qed.
Theorem join_exact {A B} cuts (emit:A->list B) xs :
  join cuts emit xs = flat_map emit xs.
Proof. unfold join. rewrite recombine,split_exact. reflexivity. Qed.

Definition next cuts g ts c :=
  let idx := SpanIndex.build c in
  join cuts (fun q => map (@Finite.head Surface.span) (ArrayJoin.emit ts q idx)) g.
Definition forest_on cuts g ts c :=
  let idx := SpanIndex.build c in
  join cuts (fun iq => map (fun e => (fst iq,e)) (ArrayJoin.emit ts (snd iq) idx))
       (Forest.label g).
Theorem next_exact cuts g ts c : next cuts g ts c = Demand.next g ts c.
Proof. unfold next. rewrite join_exact. apply ArrayJoin.next_exact. Qed.
Theorem forest_on_exact cuts g ts c : forest_on cuts g ts c = ArrayJoin.emit_forest g ts c.
Proof. apply join_exact. Qed.

Fixpoint discover cuts g ts fuel todo c :=
  match fuel with 0 => c | S n =>
    let test := Demand.hit (next cuts g ts c) in
    let ready := filter test todo in match ready with [] => c | _::_ =>
      discover cuts g ts n (filter (fun x => negb (test x)) todo) (ready++c) end end.
Definition recognize cuts g ts :=
  let u := nodup Surface.span_dec (Demand.universe g ts) in discover cuts g ts (length u) u [].
Definition forest cuts g ts := forest_on cuts g ts (recognize cuts g ts).
Lemma discover_exact cuts g ts n : forall todo c,
  discover cuts g ts n todo c = Demand.discover g ts n todo c.
Proof. induction n; intros; simpl; auto. rewrite next_exact. destruct (filter _ todo); auto. Qed.
Theorem chart_exact cuts g ts : recognize cuts g ts = ArrayJoin.recognize g ts.
Proof. rewrite ArrayJoin.chart_exact. apply discover_exact. Qed.
Theorem forest_exact cuts g ts : forest cuts g ts = ArrayJoin.forest g ts.
Proof. unfold forest, ArrayJoin.forest. rewrite chart_exact. apply forest_on_exact. Qed.

(** Abstract fork/join cost: a rule has a caller-specified natural cost;
    within a worker these costs add. [peak] is the slowest worker. *)
Fixpoint total (costs:list nat) := match costs with [] => 0 | c::cs => c+total cs end.
Fixpoint peak (costs:list nat) := match costs with [] => 0 | c::cs => Nat.max c (peak cs) end.
Lemma peak_le_total costs : peak costs <= total costs.
Proof. induction costs; simpl; lia. Qed.
Lemma total_le_workers_peak costs : total costs <= length costs * peak costs.
Proof.
  induction costs as [|c cs IH]; simpl; auto.
  assert (length cs * peak cs <= length cs * Nat.max c (peak cs))
    by (apply Nat.mul_le_mono_l; lia). lia.
Qed.
Lemma total_app xs ys : total (xs++ys) = total xs + total ys.
Proof. induction xs; simpl; lia. Qed.
Theorem partition_work {A} (cost:A->nat) cuts width xs :
  total (map (fun chunk => total (map cost chunk)) (split cuts width xs)) =
  total (map cost xs).
Proof.
  rewrite <- (split_exact cuts width xs) at 2.
  induction (split cuts width xs); simpl; auto. rewrite map_app,total_app,IHl. reflexivity.
Qed.
(** A barrier starts all tasks after serial setup and joins them before
    serial collection. The bound takes the actual heaviest chunk as input. *)
Definition barrier_work setup collect costs := setup + total costs + collect.
Definition barrier_span setup collect costs := setup + peak costs + collect.
Theorem barrier_bounds setup collect costs :
  barrier_span setup collect costs <= barrier_work setup collect costs /\
  barrier_work setup collect costs <= setup + length costs * peak costs + collect.
Proof. unfold barrier_span,barrier_work. pose proof (peak_le_total costs).
  pose proof (total_le_workers_peak costs). lia. Qed.
End Parallel.
