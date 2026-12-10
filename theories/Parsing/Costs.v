From ClefSpec.Parsing Require Export Finite.
Import ListNotations.

(**md Both evaluators consume the same finite list of ground rules. The scalar
evaluator stops its scan at the first enabled rule. A batch scans the entire
pending list against one snapshot. Each fired rule is retired, even if its
head is already in the chart. Counters measure candidate rule inspections and
chart-entry equality comparisons. Output length measures emissions and peak
chart entries because the chart only grows. *)
Section Costs.
Context {A : Type} (dec : forall x y:A, {x=y}+{x<>y}).

Fixpoint probe (x:A) (c:list A) : bool * nat :=
  match c with
  | [] => (false,0)
  | y::ys => if dec x y then (true,1) else
      let '(ok,k) := probe x ys in (ok,S k)
  end.
Lemma probe_spec x c : fst (probe x c) = true <-> In x c.
Proof.
  induction c as [|y ys IH]; cbn; [intuition discriminate|].
  destruct (dec x y) as [->|N]; cbn; [tauto|].
  destruct (probe x ys) as [b k]; cbn in *; intuition congruence.
Qed.
Lemma probe_bound x c : snd (probe x c) <= length c.
Proof. induction c; cbn; [lia|]. destruct (dec x a); cbn; [lia|].
  destruct (probe x c); cbn in *; lia. Qed.
Fixpoint test_body c (xs:list A) : bool * nat :=
  match xs with
  | [] => (true,0)
  | x::tl => let '(ok,k) := probe x c in
      if ok then let '(rest,n) := test_body c tl in (rest,k+n)
      else (false,k)
  end.
Lemma test_spec c xs : fst (test_body c xs) = true <-> incl xs c.
Proof.
  induction xs as [|x xs IH]; simpl; [firstorder|].
  pose proof (probe_spec x c) as X. destruct (probe x c) as [b k].
  destruct b; cbn in X; destruct (test_body c xs) as [r n]; cbn in *.
  - unfold incl in *; simpl; firstorder congruence.
  - unfold incl in *; simpl; firstorder congruence.
Qed.
Lemma test_bound c xs : snd (test_body c xs) <= length xs * length c.
Proof.
  induction xs; cbn; [lia|]. pose proof (probe_bound a c).
  destruct (probe a c) as [[] k]; destruct (test_body c xs); cbn in *; lia.
Qed.

Record scan_result := Scan { fired : list (edge A); pending : list (edge A);
                             visits : nat; comparisons : nat }.
Fixpoint scan (batch:bool) (c:list A) (todo:list (edge A)) : scan_result :=
  match todo with
  | [] => Scan [] [] 0 0
  | e::tl =>
      let '(ok,k) := test_body c (body e) in
      if andb ok (negb batch) then Scan [e] tl 1 k else
      let r := scan batch c tl in
      if ok then Scan (e::fired r) (pending r) (S (visits r)) (k+comparisons r)
      else Scan (fired r) (e::pending r) (S (visits r)) (k+comparisons r)
  end.

Lemma scan_spec b c t : let r := scan b c t in
  (forall e, In e t <-> In e (fired r) \/ In e (pending r)) /\
  (forall e, In e (fired r) -> incl (body e) c) /\
  (fired r=[] -> forall e, In e t -> ~incl (body e) c) /\
  length (fired r) + length (pending r) = length t /\
  visits r <= length t.
Proof.
  induction t as [|e tl IH]; [cbn; intuition|].
  cbn [scan]. pose proof (test_spec c (body e)) as E.
  destruct (test_body c (body e)) as [[] k]; destruct b;
  destruct (scan _ c tl) as [f p v q]; cbn in *;
  intuition (subst; eauto; try lia; try congruence);
  firstorder congruence.
Qed.
Lemma scan_work b c t w :
  (forall e, In e t -> length (body e) <= w) ->
  comparisons (scan b c t) <= visits (scan b c t) * (w * length c).
Proof.
  induction t as [|e tl IH]; simpl; [lia|]. intro W.
  specialize (IH ltac:(firstorder)). specialize (W e ltac:(auto)).
  pose proof (test_bound c (body e)).
  destruct (test_body c (body e)) as [[] k]; destruct b;
  destruct (scan _ c tl); simpl in *; nia.
Qed.

Record measured := Run { facts : list A; candidates : nat; equality_tests : nat }.
Fixpoint evaluate b fuel (t:list (edge A)) c :=
  match fuel with
  | 0 => Run c 0 0
  | S n =>
      let r := scan b c t in
      match fired r with
      | [] => Run c (visits r) (comparisons r)
      | f::fs => let s := evaluate b n (pending r) (map head (f::fs) ++ c) in
          Run (facts s) (visits r + candidates s) (comparisons r + equality_tests s)
      end
  end.
Definition run b (p:list (edge A)) := evaluate b (length p) p [].

Lemma evaluate_closed b fuel : forall t c, length t <= fuel ->
  incl c (facts (evaluate b fuel t c)) /\ closed t (facts (evaluate b fuel t c)).
Proof.
  induction fuel as [|n IH]; intros t c L.
  - destruct t; simpl in *; [split; [apply incl_refl|intros e []]|lia].
  - cbn [evaluate]. pose proof (scan_spec b c t).
    destruct (scan b c t) as [f p v q]; cbn in H.
    destruct H as [Cover [OK [Stop [Count V]]]]. destruct f as [|e fs].
    + split; [apply incl_refl|]. intros r R B. exfalso; eapply Stop; eauto.
    + cbn [facts pending]. destruct (IH p (map head (e::fs) ++ c) ltac:(simpl in Count; lia)) as [Ext Cl].
      split.
      * intros x X. apply Ext,in_or_app; auto.
      * intros r R B. apply Cover in R as [R|R]; [apply Ext,in_or_app;left;apply in_map;assumption|apply Cl;assumption].
Qed.
Lemma evaluate_sound b p fuel : forall t c,
  incl t p -> (forall x, In x c -> provable p x) ->
  forall x, In x (facts (evaluate b fuel t c)) -> provable p x.
Proof.
  induction fuel as [|n IH]; intros t c Sub Snd x X; simpl in X; auto.
  pose proof (scan_spec b c t). destruct (scan b c t) as [f d v q].
  cbn in *. destruct H as [C [OK _]]. destruct f as [|e fs]; simpl in X; auto.
  eapply IH; [| |exact X].
  - intros r R. apply Sub,C; auto.
  - intros y Y. change (In y (map head (e::fs) ++ c)) in Y. apply in_app_iff in Y as [Y|Y]; auto.
    apply in_map_iff in Y as [r [<- R]]. apply fire.
    + apply Sub,C; auto.
    + intros z Z. apply Snd,(OK r R); auto.
Qed.
Theorem run_exact b p x : In x (facts (run b p)) <-> provable p x.
Proof. split.
  - apply evaluate_sound; [apply incl_refl|intros y []].
  - intro D. induction D. apply (proj2 (evaluate_closed b (length p) p [] (le_n _)) e); auto.
Qed.

Fixpoint triangular n := match n with 0 => 0 | S k => S k + triangular k end.
Lemma triangular_mono a b : a <= b -> triangular a <= triangular b.
Proof. induction 1; simpl; lia. Qed.
Lemma evaluate_cost b fuel : forall t c w cap,
  (forall e, In e t -> length (body e) <= w) ->
  length t + length c <= cap ->
  let s := evaluate b fuel t c in
  candidates s <= triangular (length t) /\
  equality_tests s <= candidates s * (w * cap) /\
  length (facts s) <= length t + length c.
Proof.
  induction fuel as [|n IH]; intros t c w cap W Cap; [simpl;lia|].
  cbn [evaluate]. pose proof (scan_spec b c t) as H.
  pose proof (scan_work b c t w W) as Work.
  destruct (scan b c t) as [f p v q]; cbn in *.
  destruct H as [C [_ [_ [Count V]]]].
  destruct f as [|e fs]; cbn [facts candidates equality_tests].
  - destruct (length t); simpl in *; nia.
  - set (d := map head (e::fs) ++ c).
    assert (D : length d = S (length fs) + length c)
      by (unfold d; rewrite length_app,length_map; reflexivity).
    specialize (IH p d w cap ltac:(intros r R;apply W,C;auto) ltac:(simpl in Count;lia)).
    change (map head (e::fs) ++ c) with d. destruct (evaluate b n p d) as [a k l] eqn:Eval; cbn in *.
    destruct IH as [K [Q F]]. destruct (length t) as [|m]; [lia|].
    assert (triangular (length p) <= triangular m) by (apply triangular_mono;lia).
    cbn [triangular]. try rewrite Eval. cbn [candidates equality_tests facts]. split; [lia|]. split; [|lia].
    assert (q <= v * (w * cap)) by nia.
    rewrite Nat.mul_add_distr_r. lia.
Qed.
Theorem run_cost b p w :
  (forall e, In e p -> length (body e) <= w) ->
  candidates (run b p) <= triangular (length p) /\
  equality_tests (run b p) <= candidates (run b p) * (w * length p) /\
  length (facts (run b p)) <= length p.
Proof. intro W. pose proof (evaluate_cost b (length p) p [] w (length p) W).
  unfold run. simpl in H. rewrite Nat.add_0_r in H. auto. Qed.
End Costs.
