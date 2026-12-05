From ClefSpec.Parsing Require Import Indexed Parallel Specialize.
Import ListNotations.
Module ChainArena.
Definition lane (entry:nat*(nat*nat)) :=
  let '(k,(op,arg)):=entry in
  [Operand arg;Operator op (2*k) (S (2*k))].
Definition slots start (xs:list (nat*nat)) := List.combine (seq start (length xs)) xs.
Definition build cuts head xs := Operand head :: Parallel.join cuts lane (slots 0 xs).
Definition extend (left:tree) (p:nat*nat) := Fork (fst p) left (Tip (snd p)).
Lemma emitted xs : forall k w acc out,
  emit w 0 acc=(S (2*k),out) ->
  emit (fold_left extend xs w) 0 acc =
    (S (2*(k+length xs)), rev (flat_map lane (slots k xs))++out).
Proof.
  induction xs as [|[op arg] xs IH];intros k w acc out E.
  - cbn [fold_left slots length seq List.combine flat_map rev app]. rewrite Nat.add_0_r;exact E.
  - cbn [fold_left]. specialize (IH (S k) (extend w (op,arg)) acc
      (Operator op (2*k) (S (2*k))::Operand arg::out)).
    assert (F:emit (extend w (op,arg)) 0 acc= (S (2*S k),Operator op (2*k) (S (2*k))::Operand arg::out)).
    { cbn [extend fst snd emit];rewrite E. cbn [pred]. f_equal;lia. }
    rewrite (IH F). cbn [slots length seq List.combine flat_map lane].
    unfold slots. rewrite rev_app_distr,<- app_assoc. cbn. f_equal;lia.
Qed.
(**md Independent lanes construct the postorder arena for a left-associative
operator chain. Each lane writes its operand and operator and computes both
child indices from its ordinal. No lane reads another lane's result. *)
Theorem canonical cuts head xs :
  build cuts head xs=encode (fold_left extend xs (Tip head)).
Proof.
  unfold build,encode. rewrite Parallel.join_exact.
  rewrite (emitted xs 0 (Tip head) [] [Operand head] eq_refl).
  cbn [snd]. rewrite rev_append_rev,app_nil_r,rev_app_distr,rev_involutive. reflexivity.
Qed.
Import Tiers.
Definition operand_id (w:word) := match w with [Value i] => Some i | _ => None end.
Fixpoint operands (parts:list (nat*word)) := match parts with
| [] => Some []
| (op,w)::more => match operand_id w,operands more with
  | Some i,Some rest=>Some ((op,i)::rest) | _,_=>None end end.
Definition parse_left cuts (s:word) :=
  let '(h,r):=cut s in match operand_id h,operands r with
  | Some head,Some xs=>Some (build cuts head xs) | _,_=>None end.
Definition tip_pair (p:nat*nat) := (fst p, Tip (snd p)).
Lemma operand_parser w : parser [] w=option_map Tip (operand_id w).
Proof. destruct w as [|[i|k i] [|x xs]];reflexivity. Qed.
Lemma operand_traverse r : traverse (parser []) r=option_map (map tip_pair) (operands r).
Proof. induction r as [|[op w] xs IH];[reflexivity|].
  cbn [traverse operands];rewrite operand_parser,IH.
  destruct (operand_id w),(operands xs);reflexivity. Qed.
Lemma fold_tips xs w : assemble Left w (map tip_pair xs)=fold_left extend xs w.
Proof. unfold assemble;revert w;induction xs as [|[k i] xs IH];intro w;cbn;auto. Qed.
(**md Token words at one left-associative tier now feed the direct arena
builder. Success and failure agree with the grammar-generated tier parser. *)
Theorem parse_left_exact cuts s :
  parse_left cuts s=option_map encode (parser [Left] s).
Proof. unfold parse_left. unfold parser at 1;fold parser. destruct (cut s) as [h r].
  rewrite operand_traverse. 

  destruct h as [|[i|k i] [|v vs]]; destruct (operands r); cbn [operand_id option_map];try reflexivity.
  rewrite fold_tips;f_equal;apply canonical. Qed.
End ChainArena.
