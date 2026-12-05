From ClefSpec.Parsing Require Export ScannerSound.
Import ListNotations.

Inductive node := Operand (token_index : nat)
               | Operator (token_index left_child right_child : nat).
Definition arena := list node.
(**md Emit nodes in postorder. A reverse list supports constant-time insertion;
the next free index advances with each emitted node. *)
Fixpoint emit w (next : nat) (acc : arena) : nat * arena :=
  match w with
  | Tip i => (S next, Operand i :: acc)
  | Fork i x y =>
    let '(l, after_left) := emit x next acc in
    let '(r, after_right) := emit y l after_left in
    (S r, Operator i (pred l) (pred r) :: after_right)
  end.
Definition encode w := rev_append (snd (emit w 0 [])) [].
Definition indexed_parse ts := option_map encode (parse ts).

Inductive represents (a : arena) : nat -> tree -> Prop :=
| represents_tip k i : nth_error a k = Some (Operand i) -> represents a k (Tip i)
| represents_fork k i l r x y : nth_error a k = Some (Operator i l r) ->
    l < r -> r < k -> represents a l x -> represents a r y ->
    represents a k (Fork i x y).

Lemma end_node a (n : node) tail : nth_error (a ++ n :: tail) (length a) = Some n.
Proof. rewrite nth_error_app2 by lia. rewrite Nat.sub_diag. reflexivity. Qed.

Lemma emit_correct w : forall acc next stop out,
  next = length acc -> emit w next acc = (stop,out) ->
  next < stop /\ length out = stop /\
  (forall tail, represents (rev out ++ tail) (pred stop) w) /\
  exists suffix, rev out = rev acc ++ suffix.
Proof.
  induction w as [i|i x IHx y IHy]; intros acc next stop out N E; simpl in E.
  - inversion E; subst. simpl. repeat split; auto; try lia.
    + intro tail. rewrite <- app_assoc. constructor. pose proof (end_node (rev acc) (Operand i) tail) as H.
      rewrite length_rev in H. exact H.
    + eauto.
  - destruct (emit x next acc) as [l lefts] eqn:L.
    destruct (emit y l lefts) as [r rights] eqn:R. inversion E; subst stop out.
    destruct (IHx _ _ _ _ N L) as [X [LX [HX [sx EX]]]].
    destruct (IHy _ _ _ _ (eq_sym LX) R) as [Y [LY [HY [sy EY]]]].
    simpl. repeat split; try lia.
    + intro tail. rewrite <- app_assoc. apply (represents_fork _ _ _ (pred l) (pred r)).
      * pose proof (end_node (rev rights) (Operator i (pred l) (pred r)) tail) as H.
        rewrite length_rev, LY in H. exact H.
      * lia.
      * lia.
      * rewrite EY, <- app_assoc. apply HX.
      * apply HY.
    + rewrite EY,EX, <- !app_assoc. eauto.
Qed.

(**md
**Child indices reconstruct the original tree.**
*)
Theorem encode_correct w : represents (encode w) (pred (length (encode w))) w.
Proof. unfold encode. destruct (emit w 0 []) as [n out] eqn:E. simpl. rewrite rev_append_rev, app_nil_r.
  destruct (emit_correct w [] 0 n out eq_refl E) as [_ [L [H _]]].
  specialize (H []). rewrite app_nil_r in H. rewrite length_rev,L. exact H. Qed.

(**md
**Indexed parser output agrees with the grammatical root.**
*)
Theorem indexed_chart_iff ts a : indexed_parse ts = Some a <->
  exists p w, symbol p=expr /\ first p=0 /\ last p=length ts /\
    In (p,w) (closure arithmetic ts) /\ a=encode w.
Proof.
  unfold indexed_parse. split.
  - destruct (parse ts) as [w|] eqn:E; simpl; [|discriminate]. intros [= <-].
    apply parse_chart_iff in E as [p [A [B [C D]]]]. exists p,w. auto.
  - intros [p [w [A [B [C [D ->]]]]]].
    assert (E : parse ts = Some w) by (apply parse_chart_iff; eauto 8).
    rewrite E. reflexivity.
Qed.
