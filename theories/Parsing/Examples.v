From ClefSpec.Parsing Require Export Indexed.
Import ListNotations.

Definition id := Tok 0 0 0.
Definition plus := Tok 1 0 1.
Definition times := Tok 2 0 1.
Definition chain := [id;plus;id;plus;id].
Definition left_tree := Fork 3 (Fork 1 (Tip 0) (Tip 2)) (Tip 4).
Definition right_tree := Fork 1 (Tip 0) (Fork 3 (Tip 2) (Tip 4)).
Example left_associative : parse chain = Some left_tree.
Proof. reflexivity. Qed.
Example mul_chain : parse [id;times;id;times;id] = Some left_tree.
Proof. reflexivity. Qed.
Example precedence : parse [id;plus;id;times;id] = Some right_tree.
Proof. reflexivity. Qed.
Example indexed_chain : indexed_parse chain = Some
  [Operand 0; Operand 2; Operator 1 0 1; Operand 4; Operator 3 2 3].
Proof. reflexivity. Qed.
Example invalid : map parse [[]; [id;plus]; [times;id]; [id;id]; [id;plus;times;id]]
  = repeat None 5.
Proof. reflexivity. Qed.
Example invalid_chart : forall p w, symbol p=expr -> first p=0 -> last p=2 ->
  ~ In (p,w) (closure arithmetic [id;plus]).
Proof. intros p w A B C H. assert (parse [id;plus]=Some w)
  by (apply parse_chart_iff; exists p; auto). discriminate. Qed.

Definition has_fact f c := if in_dec fact_dec f c then true else false.
Definition ambiguous := Grammar [(0,expr)] [Rule expr expr 1 expr Free].
Definition whole := Item expr 0 5 0.
Example two_witnesses : let c := closure ambiguous chain in
  (has_fact (whole,left_tree) c, has_fact (whole,right_tree) c) = (true,true)
  /\ left_tree <> right_tree.
Proof. vm_compute. split; congruence. Qed.
Example canonical_chart : let c := closure arithmetic chain in
  (has_fact (whole,left_tree) c, has_fact (whole,right_tree) c) = (true,false).
Proof. vm_compute. reflexivity. Qed.
Definition indented := Grammar [(0,expr)] [Rule expr expr 1 expr Indented].
Example layout_guard : let root := (Item expr 0 3 0,Fork 1 (Tip 0) (Tip 2)) in
  (has_fact root (closure indented [id;plus;Tok 0 1 2]),
   has_fact root (closure indented [id;plus;Tok 0 1 0])) = (true,false).
Proof. reflexivity. Qed.
