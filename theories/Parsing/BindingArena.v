From Stdlib Require Import List Arith Lia.
From ClefSpec.Parsing Require Import LocalBindings NestedExpressions.
Import ListNotations.
Module BindingArena.
Module N := NestedExpressions.
Module L := LocalBindings.
Module M := MultilineBinding.

Inductive leaf := Decimal (spelling:list nat) (lo hi:nat) | Atom (a:InfixActions.atom) (lo hi:nat).
Inductive unary := Prefix (op:InfixActions.op) (col:nat) | Parens (lo hi:nat)
  | PhysicalLine (row col:nat) | Declaration (h:M.head).
Inductive binary := Infix (op:InfixActions.op) (col:nat) | Apply | LetScope (h:M.head).
Inductive shape := Tip (a:leaf) | One (a:unary) (child:shape) | Two (a:binary) (left right:shape).
Fixpoint term (t:N.term) := match t with
  | N.UserDecimal w l h=>Tip (Decimal w l h) | N.Atom a l h=>Tip (Atom a l h)
  | N.Prefix o c x=>One (Prefix o c) (term x) | N.Paren l x r=>One (Parens l r) (term x)
  | N.Infix o c l r=>Two (Infix o c) (term l) (term r) | N.App f x=>Two Apply (term f) (term x) end.
Fixpoint scope (e:L.expr) := match e with
  | L.Value row col t=>One (PhysicalLine row col) (term t)
  | L.Local h v body=>Two (LetScope h) (scope v) (scope body) end.
Definition shape_of b := One (Declaration (L.header b)) (scope (L.rhs b)).

Inductive value := Term (t:N.term) | Scoped (v:L.expr) | Bound (b:L.binding).
Definition interpret_leaf a := Term (match a with Decimal w l h=>N.UserDecimal w l h | Atom a l h=>N.Atom a l h end).
Definition interpret_one op v := match op,v with
  | Prefix o c, Term t=>Some (Term (N.Prefix o c t)) | Parens l r, Term t=>Some (Term (N.Paren l t r))
  | PhysicalLine row col, Term t=>Some (Scoped (L.Value row col t))
  | Declaration h, Scoped x=>Some (Bound (L.Binding h x)) | _,_=>None end.
Definition interpret_two op l r := match op,l,r with
  | Infix o c,Term a,Term b=>Some (Term (N.Infix o c a b)) | Apply,Term a,Term b=>Some (Term (N.App a b))
  | LetScope h,Scoped a,Scoped b=>Some (Scoped (L.Local h a b)) | _,_,_=>None end.
Fixpoint eval t := match t with Tip a=>Some (interpret_leaf a)
  | One a t=>match eval t with Some x=>interpret_one a x | _=>None end
  | Two a l r=>match eval l,eval r with Some x,Some y=>interpret_two a x y|_,_=>None end end.
Lemma term_ok t : eval (term t)=Some (Term t).
Proof. induction t;cbn;rewrite ?IHt,?IHt1,?IHt2;reflexivity. Qed.
Lemma scope_ok e : eval (scope e)=Some (Scoped e).
Proof. induction e;cbn;rewrite ?term_ok,?IHe1,?IHe2;reflexivity. Qed.
Lemma binding_ok b : eval (shape_of b)=Some (Bound b).
Proof. destruct b;cbn [shape_of eval];rewrite scope_ok;reflexivity. Qed.

(**md Each operand is an index into the preceding rows in reverse order.
Index zero refers to the immediately preceding row. A binary row uses zero
for its right child and the size of the right subtree for its left child. *)
Inductive row := LeafRow (tag:leaf) | UnaryRow (tag:unary) | BinaryRow (tag:binary) (left_back:nat).
Fixpoint size t := match t with Tip _=>1 | One _ x=>S (size x) | Two _ l r=>S (size l+size r) end.
Fixpoint rows t := match t with Tip a=>[LeafRow a] | One a x=>rows x++[UnaryRow a]
  | Two a l r=>rows l++rows r++[BinaryRow a (size r)] end.
Fixpoint build t acc := match t with
  | Tip a=>(1,LeafRow a::acc)
  | One a x=>let '(n,out):=build x acc in (S n,UnaryRow a::out)
  | Two a l r=>let '(n,lefts):=build l acc in let '(m,rights):=build r lefts in
                (S (n+m),BinaryRow a m::rights) end.
Lemma build_exact t : forall acc, build t acc=(size t,rev (rows t)++acc).
Proof.
  induction t;intro acc;cbn;[reflexivity|rewrite IHt|rewrite IHt1,IHt2];
    rewrite !rev_app_distr;cbn;rewrite <- ?app_assoc;reflexivity.
Qed.
Definition encode b := rev (snd (build (shape_of b) [])).
Lemma encode_rows b : encode b=rows (shape_of b).
Proof. unfold encode. rewrite build_exact;cbn [snd]; rewrite app_nil_r,rev_involutive;reflexivity. Qed.
Definition push op saved : option (list value) :=
  match op,saved with
  | LeafRow a,_=>Some(interpret_leaf a::saved)
  | UnaryRow a,x::_=>option_map (fun v=>v::saved) (interpret_one a x)
  | BinaryRow a i,r::_=>match nth_error saved i with Some l=>
      option_map (fun v=>v::saved) (interpret_two a l r) | None=>None end
  | _,_=>None end.
Fixpoint run ops saved := match ops with []=>Some saved | op::more =>
  match push op saved with Some stack=>run more stack | None=>None end end.
Lemma run_app xs ys : forall s, run (xs++ys) s =
  match run xs s with Some stack=>run ys stack | None=>None end.
Proof. induction xs;intro s;cbn;[reflexivity|]. destruct (push a s);[apply IHxs|reflexivity]. Qed.

Lemma eval_rows t v : eval t=Some v -> forall saved, exists extra,
  run (rows t) saved=Some ((v::extra)++saved) /\ length (v::extra)=size t.
Proof.
  revert v; induction t as [a|a x IH|a l IHl r IHr];intros v E saved.
  - injection E as <-. exists [];auto.
  - cbn [eval] in E. destruct (eval x) as [w|] eqn:X;[|discriminate].
    destruct (IH w eq_refl saved) as [old [R Len]]. exists (w::old).
    cbn [rows size]. rewrite run_app,R. cbn [app run push]. rewrite E;cbn. split;[reflexivity|cbn in Len;lia].
  - cbn [eval] in E. destruct (eval l) as [u|] eqn:L;[|discriminate].
    destruct (eval r) as [w|] eqn:R;[|discriminate].
    destruct (IHl u eq_refl saved) as [le [El Ll]].
    destruct (IHr w eq_refl ((u::le)++saved)) as [re [Er Lr]].
    exists ((w::re)++(u::le)). cbn [rows size]. rewrite run_app,El,run_app,Er.
    assert (At:nth_error ((w::re)++(u::le)++saved) (size r)=Some u).
    { rewrite nth_error_app2 by lia. rewrite <- Lr,Nat.sub_diag. reflexivity. }
    cbn [run push app]. change (nth_error (w :: re ++ u :: le ++ saved) (size r) = Some u) in At.
    rewrite At,E. cbn [option_map]. split;[cbn [app];rewrite <-app_assoc;reflexivity|].
    cbn [length app] in *;rewrite length_app;cbn;lia.
Qed.
Definition decode ops := match run ops [] with Some (Bound b::_ )=>Some b | _=>None end.
Theorem decode_encode b : decode (encode b)=Some b.
Proof. unfold decode. rewrite encode_rows. destruct (eval_rows _ _ (binding_ok b) []) as [extra [R _]].
 rewrite R;reflexivity. Qed.
Definition indexed raw := option_map encode (L.parse raw).
Theorem indexed_exact raw table : indexed raw=Some table <->
  exists cp final b, fold_left L.byte raw L.initial=Some cp /\ L.end_line cp=Some final /\
    L.scopes (L.statements final) [] b /\ table=encode b.
Proof.
  unfold indexed. split.
  - destruct (L.parse raw) as [b|] eqn:P;[|discriminate]. intros [= <-].
    apply L.parse_exact in P as [cp [f [C [F S]]]];eauto 8.
  - intros [cp [f [b [C [F [S ->]]]]]].
    assert (L.parse raw=Some b) as P by (apply L.parse_exact;eauto 8). rewrite P;reflexivity.
Qed.
(**md **Decoding the indexed root recovers the entire binding, including
positions in its nested leaves and headers.** Equality is of the projected
AST and source ranges. No full-chart comparison is needed to decode it. *)
Theorem repaired_root pre tail b : L.prepare pre tail=Some b ->
  exists table, indexed (pre++tail)=Some table /\ decode table=Some b.
Proof. rewrite L.edit_exact. intro H. exists (encode b);unfold indexed;rewrite H;split;[reflexivity|apply decode_encode]. Qed.
End BindingArena.


