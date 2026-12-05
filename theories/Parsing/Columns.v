From ClefSpec.Parsing Require Export Indexed.
Import ListNotations.
Module Columns.

(**md Each row has a tag, a token position, and two child slots. Operand rows
use zero in both child slots. Capacity counts representable index values. *)
Record store := Store {
  branches : list bool; tokens : list nat; lefts : list nat; rights : list nat
}.
Definition branch n := match n with Operand _ => false | Operator _ _ _ => true end.
Definition token_of n := match n with Operand i | Operator i _ _ => i end.
Definition left_of n := match n with Operand _ => 0 | Operator _ l _ => l end.
Definition right_of n := match n with Operand _ => 0 | Operator _ _ r => r end.
Definition transpose (a : arena) :=
  Store (map branch a) (map token_of a) (map left_of a) (map right_of a).
Definition lookup c k :=
  match nth_error (branches c) k, nth_error (tokens c) k,
        nth_error (lefts c) k, nth_error (rights c) k with
  | Some b, Some i, Some l, Some r =>
      Some (if b then Operator i l r else Operand i)
  | _, _, _, _ => None end.

(**md
**All four columns have exactly one slot per indexed node.**
*)
Theorem field_lengths a : let c := transpose a in
  length (branches c) = length a /\ length (tokens c) = length a /\
  length (lefts c) = length a /\ length (rights c) = length a.
Proof. simpl. rewrite !length_map. auto. Qed.

(**md
**Column lookup recovers each indexed node and agrees out of bounds.**
*)
Theorem lookup_transpose a k : lookup (transpose a) k = nth_error a k.
Proof.
  unfold lookup,transpose. simpl. rewrite !nth_error_map.
  destruct (nth_error a k) as [[i|i l r]|]; reflexivity.
Qed.

Definition fits cap n := token_of n < cap /\ left_of n < cap /\ right_of n < cap.
Definition fitsb cap n :=
  (token_of n <? cap) && (left_of n <? cap) && (right_of n <? cap).
Definition pack cap a :=
  if (length a <=? cap) && forallb (fitsb cap) a then Some (transpose a) else None.

(**md
**Packing succeeds exactly when every row address and stored index fits.**
*)
Theorem pack_exact cap a c : pack cap a = Some c <->
  length a <= cap /\ Forall (fits cap) a /\ c = transpose a.
Proof.
  assert (F : forallb (fitsb cap) a = true <-> Forall (fits cap) a).
  { rewrite forallb_forall, Forall_forall.
    split; intros H n N; specialize (H n N); unfold fitsb,fits in *;
      rewrite !andb_true_iff, !Nat.ltb_lt in *; tauto. }
  unfold pack. destruct (_ && _) eqn:E.
  - apply andb_true_iff in E as [L T]. apply Nat.leb_le in L.
    apply F in T. intuition congruence.
  - split; [discriminate|]. intros [L [T _]]. apply Nat.leb_le in L.
    apply F in T. rewrite L,T in E. discriminate.
Qed.

Fixpoint decode fuel c k : option tree :=
  match fuel with
  | 0 => None
  | S f => match lookup c k with
    | Some (Operand i) => Some (Tip i)
    | Some (Operator i l r) =>
      if (l <? r) && (r <? k) then
        match decode f c l, decode f c r with
        | Some x, Some y => Some (Fork i x y)
        | _, _ => None end
      else None
    | None => None end
  end.

(**md
**Decoding succeeds exactly for trees represented at the selected row.**
*)
Theorem decode_exact fuel a k w : k < fuel ->
  (decode fuel (transpose a) k = Some w <-> represents a k w).
Proof.
  revert k w. induction fuel as [|f IH]; intros k w K; [lia|].
  simpl. rewrite lookup_transpose. split.
  - destruct (nth_error a k) as [[i|i l r]|] eqn:N; try discriminate.
    + intros [= <-]. constructor; auto.
    + destruct (_ && _) eqn:B; try discriminate. apply andb_true_iff in B as [L R].
      apply Nat.ltb_lt in L,R. destruct (decode f (transpose a) l) eqn:X;
      destruct (decode f (transpose a) r) eqn:Y; try discriminate.
      intros [= <-]. econstructor; eauto; apply IH; auto; lia.
  - intro H. inversion H; subst; rewrite H0; [reflexivity|].
    assert (l <? r = true) as L by (apply Nat.ltb_lt; lia).
    assert (r <? k = true) as R by (apply Nat.ltb_lt; lia).
    rewrite L,R. rewrite (proj2 (IH l x ltac:(lia)) ltac:(assumption)),
                         (proj2 (IH r y ltac:(lia)) ltac:(assumption)). reflexivity.
Qed.

Definition root c := decode (length (branches c)) c (pred (length (branches c))).
Lemma encode_nonempty w : 0 < length (encode w).
Proof.
  pose proof (encode_correct w) as H. destruct (encode w); [| simpl; lia].
  inversion H; subst; discriminate.
Qed.

(**md
**The last row decodes to the canonical tree of the indexed encoder.**
*)
Theorem root_encode w : root (transpose (encode w)) = Some w.
Proof.
  unfold root. simpl. rewrite length_map. apply decode_exact.
  - pose proof (encode_nonempty w). lia.
  - apply encode_correct.
Qed.

Definition parse_columns cap ts :=
  match indexed_parse ts with Some a => pack cap a | None => None end.

(**md
**The checked column parser returns exactly the canonical chart root that fits.**
*)
Theorem parse_columns_chart_iff cap ts c : parse_columns cap ts = Some c <->
  exists p w, symbol p = expr /\ first p = 0 /\ last p = length ts /\
    In (p,w) (closure arithmetic ts) /\ pack cap (encode w) = Some c /\ root c = Some w.
Proof.
  unfold parse_columns. split.
  - destruct (indexed_parse ts) as [a|] eqn:E; [|discriminate].
    intros P. apply indexed_chart_iff in E as [p [w [A [B [D [M ->]]]]]].
    apply pack_exact in P as H. destruct H as [_ [_ ->]].
    exists p,w. repeat split; auto using root_encode.
  - intros [p [w [A [B [D [M [P _]]]]]]].
    assert (E : indexed_parse ts = Some (encode w)) by
      (apply indexed_chart_iff; exists p,w; auto).
    rewrite E. exact P.
Qed.

Example exact_capacity : option_map root (pack 3 (encode (Fork 1 (Tip 0) (Tip 2)))) =
  Some (Some (Fork 1 (Tip 0) (Tip 2))).
Proof. reflexivity. Qed.
Example too_many_rows : pack 2 [Operand 0; Operand 0; Operator 0 0 1] = None.
Proof. reflexivity. Qed.
Example token_overflow : pack 2 [Operand 2] = None.
Proof. reflexivity. Qed.
Example child_overflow : pack 2 [Operator 0 0 2] = None.
Proof. reflexivity. Qed.
Example invalid_link : root (transpose [Operator 0 0 0]) = None.
Proof. reflexivity. Qed.

End Columns.
