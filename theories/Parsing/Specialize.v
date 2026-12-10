From ClefSpec.Parsing Require Export Indexed.
Import ListNotations.
Module Tiers.
Inductive assoc := Left | Right.
Inductive lexeme := Value (ordinal:nat) | Op (level ordinal:nat).
Definition lift t := match t with Value i => Value i | Op k i => Op (S k) i end.
Definition word := list lexeme.
Definition parts := (word * list (nat * word))%type.
Fixpoint cut (s:word) : parts := match s with
| [] => ([],[])
| t::ts => let '(h,r) := cut ts in match t with
  | Value i => (Value i::h,r) | Op 0 i => ([],(i,h)::r)
  | Op (S k) i => (Op k i::h,r) end end.
Fixpoint tails (r:list (nat*word)) := match r with
| [] => [] | (i,w)::rs => Op 0 i :: map lift w ++ tails rs end.
Definition stitch h r := map lift h ++ tails r.
Lemma cut_prefix w t h r : cut t = (h,r) -> cut (map lift w ++ t) = (w++h,r).
Proof. intro E. induction w as [|[i|k i] w IH]; simpl; auto; rewrite IH; reflexivity. Qed.
Lemma cut_stitch h r : cut (stitch h r) = (h,r).
Proof.
  unfold stitch. replace h with (h++[]) at 2 by apply app_nil_r. apply cut_prefix.
  induction r as [|[i w] rs IH]; simpl; auto. rewrite (cut_prefix _ _ _ _ IH),app_nil_r.
  reflexivity.
Qed.
Lemma stitch_cut s : stitch (fst (cut s)) (snd (cut s)) = s.
Proof.
  induction s as [|[i|[|k] i] ts IH]; simpl; auto;
    destruct (cut ts) as [h r]; simpl in *; unfold stitch in *; simpl; congruence.
Qed.
Fixpoint right_tree w (r:list (nat*tree)) := match r with
| [] => w | (i,x)::xs => Fork i w (right_tree x xs) end.
Definition assemble a w r := match a with
| Left => fold_left (fun l ix => Fork (fst ix) l (snd ix)) r w
| Right => right_tree w r end.
Fixpoint traverse (f:word -> option tree) (r:list (nat*word)) :=
  match r with [] => Some [] | (i,w)::rs =>
    match f w, traverse f rs with Some x,Some xs => Some ((i,x)::xs) | _,_ => None end end.
Fixpoint parser (levels:list assoc) (s:word) := match levels with
| [] => match s with [Value i] => Some (Tip i) | _ => None end
| a::rest => let '(h,r) := cut s in
    match parser rest h, traverse (parser rest) r with
    | Some w,Some ws => Some (assemble a w ws) | _,_ => None end end.

(**md The grammar generates a word by interleaving tighter phrases with the
current tier's operators. A derivation chooses its components existentially. *)
Fixpoint phrase (levels:list assoc) (s:word) (t:tree) : Prop := match levels with
| [] => exists i, s=[Value i] /\ t=Tip i
| a::rest => exists h r w ws, s=stitch h r /\ phrase rest h w /\
    Forall2 (fun ix iy => fst ix=fst iy /\ phrase rest (snd ix) (snd iy)) r ws /\
    t=assemble a w ws end.
Lemma traverse_exact f P (Corr: forall s t, f s=Some t <-> P s t) r ws :
  traverse f r=Some ws <->
  Forall2 (fun ix iy => fst ix=fst iy /\ P (snd ix) (snd iy)) r ws.
Proof.
  revert ws. induction r as [|[i s] rs IH]; intros ws; simpl.
  - split; [intros [= <-]; constructor|intro R; inversion R; auto].
  - split.
    + destruct (f s) as [w|] eqn:F, (traverse f rs) as [us|] eqn:T; try discriminate.
      intros [= <-]. constructor; simpl; [split; auto; apply Corr; auto|apply IH; auto].
    + intro R. inversion R as [|u [j w] l us H T]; subst. simpl in H.
      destruct H as [-> H]. apply Corr in H. apply IH in T. rewrite H,T. reflexivity.
Qed.
(**md
**Generating a parser from precedence tiers preserves the unique grammatical tree.**

Each tier independently declares left or right association. The statement also
covers malformed words and empty tiers. *)
Theorem parser_exact levels : forall s t, parser levels s=Some t <-> phrase levels s t.
Proof.
  induction levels as [|a rest IH]; intros s t; simpl.
  - split.
    + destruct s as [|[i|k i] [|u us]]; try discriminate. intros [= <-]. eauto.
    + intros [i [-> ->]]. reflexivity.
  - split.
    + pose proof (stitch_cut s) as S. destruct (cut s) as [h r]. simpl in S.
      destruct (parser rest h) as [w|] eqn:H, (traverse (parser rest) r) as [ws|] eqn:R;
        try discriminate. intros [= <-]. exists h,r,w,ws. repeat split; auto.
      * apply IH; auto.
      * eapply traverse_exact; eauto.
    + intros [h [r [w [ws [-> [H [R ->]]]]]]]. rewrite cut_stitch.
      apply IH in H. apply (traverse_exact _ _ IH) in R. rewrite H,R. reflexivity.
Qed.
Corollary unique levels s x y : phrase levels s x -> phrase levels s y -> x=y.
Proof. intros X Y. apply parser_exact in X,Y. congruence. Qed.
Example right_chain : parser [Right] [Value 0;Op 0 1;Value 2;Op 0 3;Value 4] =
  Some (Fork 1 (Tip 0) (Fork 3 (Tip 2) (Tip 4))).
Proof. reflexivity. Qed.
Example left_chain : parser [Left] [Value 0;Op 0 1;Value 2;Op 0 3;Value 4] =
  Some (Fork 3 (Fork 1 (Tip 0) (Tip 2)) (Tip 4)).
Proof. reflexivity. Qed.
Example mixed : parser [Left;Right] [Value 0;Op 0 1;Value 2;Op 1 3;Value 4] =
  Some (Fork 1 (Tip 0) (Fork 3 (Tip 2) (Tip 4))).
Proof. reflexivity. Qed.
End Tiers.
