From Stdlib Require Import FSets.FMapAVL FSets.FMapFacts Structures.OrderedTypeEx.
From ClefSpec.Parsing Require Export Surface.
Import ListNotations.

Module SpanIndex.
Import Surface.
Module Key := PairOrderedType Nat_as_OT Nat_as_OT.
Module Directory := FMapAVL.Make Key.
Module Facts := WFacts_fun Key Directory.

Definition same (a b:Key.t) :=
  (fst a =? fst b) && (snd a =? snd b).
Lemma same_true a b : same a b = true <-> a = b.
Proof. destruct a,b. unfold same; simpl. rewrite andb_true_iff,!Nat.eqb_eq. intuition congruence. Qed.
Lemma eqb_same a b : Facts.eqb a b = same a b.
Proof.
  unfold Facts.eqb. destruct (Facts.eq_dec a b) as [E|N].
  - symmetry. apply same_true. destruct a,b. unfold Key.eq in E. simpl in E. intuition congruence.
  - destruct (same a b) eqn:E; auto. apply same_true in E. subst. contradict N. apply Key.eq_refl.
Qed.
Lemma find_add {A} (m:Directory.t A) k q v :
  Directory.find q (Directory.add k v m) =
  if same q k then Some v else Directory.find q m.
Proof.
  rewrite Facts.add_o. destruct (Facts.eq_dec k q) as [E|N], (same q k) eqn:T; auto.
  - exfalso. assert (q=k) by (destruct k,q; unfold Key.eq in E; simpl in E; intuition congruence).
    apply same_true in H. congruence.
  - apply same_true in T. subst. contradict N. apply Key.eq_refl.
Qed.

Definition rows (o:option (list span)) := match o with Some xs => xs | None => [] end.
Fixpoint group (key:span -> Key.t) (xs:list span) : Directory.t (list span) :=
  match xs with
  | [] => Directory.empty _
  | x::rest => let m := group key rest in
    Directory.add (key x) (x :: rows (Directory.find (key x) m)) m
  end.
Lemma group_exact key xs q :
  rows (Directory.find q (group key xs)) = filter (fun x => same q (key x)) xs.
Proof.
  induction xs as [|x xs IH]; cbn [group filter]. now rewrite Facts.empty_o.
  rewrite find_add. destruct (same q (key x)) eqn:E; auto.
  apply same_true in E. subst. simpl. now rewrite IH.
Qed.

(** The scalar array has a total list model. Extraction implements just
    creation and lookup with OCaml immutable-use arrays of machine integers. *)
Definition scalars := list nat.
Definition freeze (xs:list nat) : scalars := xs.
Definition get (a:scalars) (i:nat) := nth i a 0.
Record columns := Columns { nts:scalars; starts:scalars; ends:scalars }.
Definition encode (xs:list span) :=
  Columns (freeze (map nt xs)) (freeze (map lo xs)) (freeze (map hi xs)).
Definition row_at c i := Span (get (nts c) i) (get (starts c) i) (get (ends c) i).
Fixpoint scan c i count := match count with
  | 0 => [] | S n => row_at c i :: scan c (S i) n end.
Lemma row_at_exact xs i x : nth_error xs i = Some x -> row_at (encode xs) i = x.
Proof.
  revert i. induction xs as [|y ys IH]; intros [|i] H; simpl in H; try discriminate.
  - inversion H. now destruct x.
  - exact (IH i H).
Qed.
Lemma scan_exact pre xs post :
  scan (encode (pre ++ xs ++ post)) (length pre) (length xs) = xs.
Proof.
  revert pre. induction xs as [|x xs IH]; intros pre; [reflexivity|].
  simpl length. cbn [scan]. f_equal.
  - apply row_at_exact. rewrite nth_error_app2 by lia. rewrite Nat.sub_diag. reflexivity.
  - specialize (IH (pre++[x])). rewrite length_app in IH. simpl length in IH.
    replace (length pre + 1) with (S (length pre)) in IH by lia.
    rewrite <-app_assoc in IH. exact IH.
Qed.

Definition buckets := list (Key.t * list span).
Fixpoint ranges start (bs:buckets) : Directory.t (nat*nat) := match bs with
  | [] => Directory.empty _
  | (k,xs)::rest => let n := length xs in
    Directory.add k (start,n) (ranges (start+n) rest) end.
Record view := View { payload:columns; offsets:Directory.t (nat*nat) }.
Definition pack (bs:buckets) :=
  View (encode (flat_map snd bs)) (ranges 0 bs).
Definition select (v:view) q := match Directory.find q (offsets v) with
  | None => [] | Some (start,n) => scan (payload v) start n end.

Lemma ranges_exact bs q pre :
  let c := encode (pre ++ flat_map snd bs) in
  (match Directory.find q (ranges (length pre) bs) with
   | Some (start,n) => scan c start n | None => [] end) =
  rows (findA (Facts.eqb q) bs).
Proof.
  revert pre. induction bs as [|[k xs] bs IH]; intro pre; cbn [ranges findA flat_map snd].
  - now rewrite Facts.empty_o.
  - rewrite find_add,eqb_same. destruct (same q k).
    + apply scan_exact.
    + specialize (IH (pre++xs)). rewrite length_app, <-app_assoc in IH. exact IH.
Qed.
Definition make_view key xs := pack (Directory.elements (group key xs)).
Lemma view_exact key xs q :
  select (make_view key xs) q = filter (fun x => same q (key x)) xs.
Proof.
  unfold make_view, select, pack; cbn [offsets payload].
  pose proof (ranges_exact (Directory.elements (group key xs)) q []) as H.
  cbn [length app] in H. rewrite <-Facts.elements_o in H. rewrite H. apply group_exact.
Qed.

Record index := Index { by_nt:view; by_start:view }.
Definition build xs := Index (make_view (fun x => (nt x,0)) xs)
                             (make_view (fun x => (nt x,lo x)) xs).
Definition lefts idx b := select (by_nt idx) (b,0).
Definition rights idx d k := select (by_start idx) (d,k).

(**md Both directories index contiguous ranges of scalar columns. Each lookup
returns the original chart order, including any repeated rows. *)
Theorem lefts_exact xs b : lefts (build xs) b = filter (fun x => nt x =? b) xs.
Proof.
  unfold lefts,build; cbn [by_nt]. rewrite view_exact. apply filter_ext. intro x.
  unfold same; simpl. rewrite Bool.andb_true_r. apply Nat.eqb_sym.
Qed.
Theorem rights_exact xs d k :
  rights (build xs) d k = filter (fun x => (nt x =? d) && (k =? lo x)) xs.
Proof.
  unfold rights,build; cbn [by_start]. rewrite view_exact. apply filter_ext. intro x.
  unfold same; simpl. now rewrite (Nat.eqb_sym d).
Qed.
End SpanIndex.
