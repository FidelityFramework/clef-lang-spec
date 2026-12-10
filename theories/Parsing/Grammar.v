From Stdlib Require Export List Arith Bool Lia.
Import ListNotations.

(**md A token ordinal identifies a source token. Lines and columns remain available
to layout guards. Item bounds are half-open token intervals. *)
Record token := Tok { kind : nat; line : nat; column : nat }.
Record item := Item { symbol : nat; first : nat; last : nat; anchor : nat }.
Inductive layout := Free | Aligned | Indented.
Definition permits g l r : Prop :=
  match g with Free => True | Aligned => l = r | Indented => l < r end.
Definition permitsb g l r :=
  match g with Free => true | Aligned => l =? r | Indented => l <? r end.
Lemma layout_reflect g l r : permitsb g l r = true <-> permits g l r.
Proof. destruct g; simpl; [tauto | apply Nat.eqb_eq | apply Nat.ltb_lt]. Qed.

(**md A binary production consumes one separator token between two nonempty
children. A parent inherits its left child's anchor. *)
Record rule := Rule { lhs : nat; left_nt : nat; separator : nat;
                      right_nt : nat; guard : layout }.
Record grammar := Grammar { lexical : list (nat * nat); rules : list rule }.
Inductive tree := Tip (ordinal : nat) | Fork (op : nat) (l r : tree).
Definition fact := (item * tree)%type.
Definition leaf_item a i t := Item a i (S i) (column t).
Definition parent q l r := Item (lhs q) (first l) (last r) (anchor l).

(**md Derivation uses token lookup, production membership and positional premises.
Trees retain the operator's token ordinal, so competing splits remain observable. *)
Inductive derives (G : grammar) (ts : list token) : item -> tree -> Prop :=
| leaf a i t : nth_error ts i = Some t -> In (kind t,a) (lexical G) ->
    derives G ts (leaf_item a i t) (Tip i)
| join q l r x y t : In q (rules G) -> derives G ts l x -> derives G ts r y ->
    nth_error ts (last l) = Some t -> kind t = separator q ->
    symbol l = left_nt q -> symbol r = right_nt q -> first r = S (last l) ->
    permits (guard q) (anchor l) (anchor r) ->
    derives G ts (parent q l r) (Fork (last l) x y).

Lemma bounds G ts p w : derives G ts p w -> first p < last p /\ last p <= length ts.
Proof.
  induction 1; simpl in *.
  - assert (i < length ts) by (apply nth_error_Some; congruence). lia.
  - lia.
Qed.
