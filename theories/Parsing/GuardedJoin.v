From ClefSpec.Parsing Require Import PersistentJoin.
From ClefSpec.Parsing Require Export Frontier.
Import ListNotations Surface PersistentJoin.

Module GuardedJoin.
(**md A fresh batch often contains no span at all for a rule's right operand.
Its nonterminal bucket detects this case before probing every old left span. *)
Definition pairs a b d l r :=
  match lookup (lefts r) (d,0) with
  | [] => []
  | _::_ => PersistentJoin.pairs a b d l r
  end.
Lemma missing_right r xs d : covers r xs -> lookup (lefts r) (d,0) = [] ->
  forall i, lookup (rights r) (d,i) = [].
Proof.
  intros R E i. rewrite (left_exact _ _ _ R),SpanIndex.lefts_exact in E.
  rewrite (right_exact _ _ _ _ R),SpanIndex.rights_exact.
  clear R. induction xs as [|x xs IH]; [reflexivity|].
  cbn [filter] in E |- *. destruct (nt x =? d); [discriminate|]. apply IH,E.
Qed.

Lemma pairs_exact a b d l r xs : covers r xs ->
  pairs a b d l r = PersistentJoin.pairs a b d l r.
Proof.
  intro R. unfold pairs. destruct (lookup (lefts r) (d,0)) eqn:E; [|reflexivity].
  unfold PersistentJoin.pairs. induction (lookup (lefts l) (b,0)) as [|x more IH]; [reflexivity|].
  cbn [flat_map]. rewrite (missing_right _ _ _ R E). exact IH.
Qed.
Definition delta all fresh q := match q with
  | Pair a b d => PersistentJoin.pairs a b d fresh all ++ pairs a b d all fresh
  | _ => PersistentJoin.delta all fresh q end.
Lemma delta_exact all fresh fs q : covers fresh fs ->
  delta all fresh q = PersistentJoin.delta all fresh q.
Proof. intro F. destruct q; try reflexivity. cbn [delta PersistentJoin.delta]. rewrite (pairs_exact _ _ _ _ _ _ F). reflexivity. Qed.

Fixpoint run g fuel old idx batch :=
  match Frontier.fresh batch with
  | [] => old
  | (_::_) as f =>
    let c := f++old in match fuel with
    | 0 => c
    | S n => let all := add f idx in let fr := add f start in
      run g n c all (Frontier.collect (Frontier.seen batch) (flat_map (delta all fr) g)) end end.

Lemma run_exact g n : forall old idx batch,
  run g n old idx batch = PersistentJoin.run g n old idx batch.
Proof.
  induction n as [|n IH]; intros old idx [seen f]; destruct f as [|x f]; try reflexivity.
  cbn [run PersistentJoin.run Frontier.fresh Frontier.seen].
  rewrite IH. f_equal. f_equal. apply flat_map_ext. intro q.
  apply (delta_exact _ _ ((x::f)++[]) q),add_ok,start_ok.
Qed.
Definition recognize g ts := run g (S (Frontier.bound g ts)) [] start
  (Frontier.collect (Frontier.Seen.empty unit) (ArrayJoin.next g ts [])).
(**md **The negative bucket test preserves the entire ordered chart.** *)
Theorem chart_exact g ts : recognize g ts = Frontier.recognize g ts.
Proof. unfold recognize. rewrite run_exact. apply PersistentJoin.chart_exact. Qed.
End GuardedJoin.
