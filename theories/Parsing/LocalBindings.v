From Stdlib Require Import List Arith Bool.
From ClefSpec.Parsing Require Export MultilineBinding NestedExpressions.
Import ListNotations.
Module LocalBindings.
Module M := MultilineBinding.

Inductive expr := Value (row col:nat) (term:NestedExpressions.term)
  | Local (h:M.head) (value body:expr).
Definition start e := match e with Value l c _=>(l,c) | Local h _ _=>(M.header_line h,M.keyword_col h) end.
Fixpoint stop e := match e with Value l _ t=>(l,NestedExpressions.stop t) | Local _ _ body=>stop body end.
Record binding := Binding { header:M.head; rhs:expr }.
Inductive statement := Expression (col:nat) (value:expr) | Declaration (h:M.head) (inline:option expr).

Definition expression row col src :=
  let '(data,trivia) := ExpressionBinding.line_body src in
  match LiteralPayload.trivia trivia 0 false with
  | LiteralPayload.Valid=>option_map (Value row col) (NestedExpressions.parse data col)
  | _=>None end.
Definition declaration name row kw id eq rc raw :=
  let h := M.Head name row kw id eq in
  if M.ignored raw then Some (Declaration h None)
  else option_map (fun e=>Declaration h (Some e)) (expression row rc raw).

Definition statement_at row col src :=
  match src with 108::101::116::32::_ =>
    LocatedBinding.with_header None None declaration row col src
  | _=>option_map (Expression col) (expression row col src) end.

Definition stack := list (nat*expr).
Definition value_of h (inline:option expr) (s:stack) := match inline,s with
  | Some e,_=>Some (e,s)
  | None,(i,e)::s' => if M.keyword_col h <? i then Some(e,s') else None
  | None,[]=>None end.
Definition reduce (line:statement) (s:stack) : option stack :=
  match line with Expression col e => Some ((col,e)::s)
  | Declaration h inline =>
    match value_of h inline s with
    | Some (value,(col,body)::rest) =>
      if col =? M.keyword_col h then Some ((col,Local h value body)::rest) else None
    | _=>None end end.

(**md A local declaration consumes an inline or strictly indented value and
a continuation aligned to its keyword. Reversed line traversal presents both
complete child trees before the declaration. *)
Inductive takes (h:M.head) : option expr -> stack -> expr -> stack -> Prop :=
| inline_value e s : takes h (Some e) s e s
| block_value i e s : M.keyword_col h<i -> takes h None ((i,e)::s) e s.
Inductive scope_step : statement -> stack -> stack -> Prop :=
| atom_step i e s : scope_step (Expression i e) s ((i,e)::s)
| let_step h opt s v body rest :
  takes h opt s v ((M.keyword_col h,body)::rest) ->
  scope_step (Declaration h opt) s ((M.keyword_col h,Local h v body)::rest).

Lemma takes_exact h opt s v rest : value_of h opt s=Some(v,rest) <-> takes h opt s v rest.
Proof.
  split.
  - destruct opt as [e|];[cbn;intros [= <- <-];constructor|].
    destruct s as [|[i x] xs];[discriminate|]. cbn [value_of]. destruct (M.keyword_col h <? i) eqn:E;
      [intros [= <- <-];constructor;apply Nat.ltb_lt,E|discriminate].
  - intros H;destruct H;cbn [value_of];[reflexivity|rewrite (proj2 (Nat.ltb_lt _ _) H);reflexivity].
Qed.
Lemma reduce_exact line s t : reduce line s=Some t <-> scope_step line s t.
Proof.
  split.
  - destruct line as [i e|h opt];cbn [reduce];[intros [= <-];constructor|].
    destruct (value_of h opt s) as [[v [|[i b] rest]]|] eqn:E; try discriminate.
    destruct (i=?M.keyword_col h) eqn:I;[|discriminate]. apply Nat.eqb_eq in I;subst i.
    intros [= <-]; constructor;apply takes_exact,E.
  - intro H;destruct H;cbn [reduce];[reflexivity|].
    apply takes_exact in H. rewrite H,Nat.eqb_refl;reflexivity.
Qed.

Fixpoint assemble (reversed:list statement) (s:stack) :=
  match reversed with
  | [] => None
  | [line] => match line with Declaration h inline =>
    match value_of h inline s with Some(v,[])=>Some(Binding h v) | _=>None end | _=>None end
  | line::more=>match reduce line s with Some t=>assemble more t | None=>None end end.
Inductive scopes : list statement -> stack -> binding -> Prop :=
| root h opt s v : takes h opt s v [] -> scopes [Declaration h opt] s (Binding h v)
| inner line more s t b : more<>[] -> scope_step line s t -> scopes more t b -> scopes (line::more) s b.
Lemma assemble_exact lines s b : assemble lines s=Some b <-> scopes lines s b.
Proof.
  split.
  - revert s. induction lines as [|line more IH];intro s;[discriminate|].
    destruct more as [|n ns].
    + destruct line as [i e|h opt];cbn [assemble reduce];[discriminate|].
      destruct (value_of h opt s) as [[v [|x xs]]|] eqn:E;try discriminate.
      intros [= <-];constructor;apply takes_exact,E.
    + change ((match reduce line s with Some t=>assemble (n::ns) t | None=>None end)=Some b -> scopes (line::n::ns) s b).
      destruct (reduce line s) eqn:E;[|discriminate]. intro H.
      eapply inner;[discriminate|apply reduce_exact,E|apply IH,H].
  - induction 1.
    + cbn [assemble]. apply takes_exact in H. rewrite H. reflexivity.
    + destruct more;[contradiction|]. cbn [assemble] in |- *.
      apply reduce_exact in H0. rewrite H0. exact IHscopes.
Qed.

Record state := State { row:nat; back:list nat; statements:list statement }.
Definition end_line st :=
  let raw:=rev (match back st with 13::rest=>rest | xs=>xs end) in
  let '(pad,src):=LocatedBinding.take LocatedBinding.space raw in
  if M.ignored src then Some (State (S (row st)) [] (statements st))
  else option_map (fun line=>State (S (row st)) [] (line::statements st))
         (statement_at (row st) (length pad) src).
Definition byte (st:option state) c := match st with None=>None | Some s=>
  if c=?10 then end_line s else Some (State (row s) (c::back s) (statements s)) end.
Definition initial := Some (State 1 [] []).
Definition finish st := match st with Some s=>match end_line s with
  | Some t=>assemble (statements t) [] | None=>None end | None=>None end.
Definition parse raw := finish (fold_left byte raw initial).
Definition prepare pre := let cp:=fold_left byte pre initial in fun tail=>finish (fold_left byte tail cp).
Theorem edit_exact pre tail : prepare pre tail=parse (pre++tail).
Proof. unfold prepare,parse;rewrite fold_left_app;reflexivity. Qed.
(**md A leaf expression is justified by a complete nested arithmetic action
witness and carries the line and starting column supplied by its statement. *)
Theorem expression_exact row col raw body tail v :
  ExpressionBinding.line_body raw=(body,tail) ->
  LiteralPayload.trivia tail 0 false=LiteralPayload.Valid ->
  (expression row col raw=Some (Value row col v) <->
   exists es sequence st, NestedExpressions.lex body col col [] true []=Some es /\
   Groups.emit sequence=es /\ NestedExpressions.reads sequence st /\ NestedExpressions.complete st v).
Proof.
  intros L T. unfold expression. rewrite L,T,<- NestedExpressions.parse_exact.
  destruct (NestedExpressions.parse body col) as [e|];cbn;split;intro H;try discriminate;
    inversion H;reflexivity.
Qed.
(**md **Raw input yields exactly a binding admitted by the scope relation
on its physically positioned statements.** Each local has a value and an
aligned continuation. The result of scope assembly is unique. *)
Theorem parse_exact raw b : parse raw=Some b <->
  exists cp final, fold_left byte raw initial=Some cp /\ end_line cp=Some final /\
                   scopes (statements final) [] b.
Proof.
  unfold parse,finish. destruct (fold_left byte raw initial) as [cp|] eqn:C.
  - destruct (end_line cp) as [final|] eqn:F.
    + rewrite assemble_exact. split;[intro H;eauto|intros [c [f [[= <-] [E S]]]];congruence].
    + split;[discriminate|intros [c [f [[= <-] [E _]]]];congruence].
  - split;[discriminate|intros [c [f [E _]]];discriminate].
Qed.
Theorem unique_scope ls stack a b : scopes ls stack a -> scopes ls stack b -> a=b.
Proof. rewrite <- !assemble_exact. congruence. Qed.
End LocalBindings.



