From ClefSpec.Parsing Require Export LiteralPayload LocatedBinding ArithmeticBridge.
Import ListNotations.
Module InfixActions.
Inductive op := Plus | Minus | Times | Divide.
Inductive atom := Name (s:list nat) | Number (v:BindingAst.expr).
Inductive sym := OperandAt (a:atom) (lo hi:nat) | OperatorAt (o:op) (col:nat).
Inductive ast := Leaf (a:atom) (lo hi:nat) | Binary (o:op) (col:nat) (l r:ast).
Definition token_of s := match s with
| OperandAt _ i _ => Tok 0 1 i
| OperatorAt o i => Tok (match o with Plus | Minus => 1 | _ => 2 end) 1 i end.
Definition operator c := if c=?43 then Some Plus else if c=?45 then Some Minus else
  if c=?42 then Some Times else if c=?47 then Some Divide else None.
Definition operand s :=
  if LocatedBinding.allowed s && forallb LocatedBinding.continuation s
  then Some (Name s)
  else match BindingAst.parse (LiteralPayload.prefix ++ s) with
       | BindingAst.LetX v => Some (Number v) | _ => None end.
Definition flush reversed start stop out := match reversed with
  | [] => Some out
  | _ => match operand (rev reversed) with
         | Some a => Some (OperandAt a start stop :: out) | None => None end end.
Definition prefix_position (o:op) (word rest:list nat) :=
  match o,word,rest with
  | Plus,[],c::_ | Minus,[],c::_ => LocatedBinding.continuation c
  | _,_,_ => false end.
Record state := State { cursor:nat; beginning:nat; pending:list nat; emitted:list sym }.
Definition step (s:state) c look :=
  let col := cursor s in let word := pending s in
  if LocatedBinding.continuation c then
    Some (State (S col) (match word with [] => col | _ => beginning s end) (c::word) (emitted s))
  else match flush word (beginning s) col (emitted s) with
       | None => None
       | Some acc =>
         if c =? 32 then Some (State (S col) (S col) [] acc)
         else match operator c with
           | Some o => if prefix_position o word look then None else
                Some (State (S col) (S col) [] (OperatorAt o col::acc))
           | None => None end end.
Definition peek (xs fallback:list nat) := match xs with [] => fallback | c::_ => [c] end.
Fixpoint walk xs look (s:state) :=
  match xs with
  | [] => Some s
  | c::cs => match step s c (peek cs look) with
             | Some next => walk cs look next | None => None end end.
Definition finish (s:state) := option_map (@rev sym)
  (flush (pending s) (beginning s) (cursor s) (emitted s)).
Definition scan src col start word out :=
  match walk src [] (State col start word out) with
  | Some s => finish s | None => None end.
Lemma walk_app xs ys look s : walk (xs++ys) look s =
  match walk xs (peek ys look) s with Some mid => walk ys look mid | None => None end.
Proof.
  revert s. induction xs as [|c cs IH]; intro s; [reflexivity|].
  cbn [app walk]. assert (P : peek (cs++ys) look = peek cs (peek ys look))
    by (destruct cs; reflexivity).
  rewrite P. destruct (step s c (peek cs (peek ys look))); auto.
Qed.
Fixpoint build syms w := match w with
  | Tip i => match nth_error syms i with Some (OperandAt a l h) => Some (Leaf a l h) | _ => None end
  | Fork i x y => match nth_error syms i, build syms x, build syms y with
    | Some (OperatorAt o c), Some l, Some r => Some (Binary o c l r) | _,_,_ => None end end.

Inductive action (syms:list sym) : tree -> ast -> Prop :=
| leaf i a l h : nth_error syms i = Some (OperandAt a l h) -> action syms (Tip i) (Leaf a l h)
| binary i x y o c l r : nth_error syms i = Some (OperatorAt o c) ->
    action syms x l -> action syms y r -> action syms (Fork i x y) (Binary o c l r).
Lemma build_exact syms w a : build syms w = Some a <-> action syms w a.
Proof.
  split.
  - revert a; induction w as [i|i x X y Y]; intros a; simpl.
    + destruct (nth_error syms i) as [[b l h|o c]|] eqn:N; try discriminate.
      intros [= <-]; constructor; auto.
    + destruct (nth_error syms i) as [[b l h|o c]|] eqn:N; try discriminate.
      destruct (build syms x), (build syms y); try discriminate.
      intros [= <-]; constructor; auto.
  - induction 1; simpl; rewrite H; [|rewrite IHaction1,IHaction2]; reflexivity.
Qed.
Definition parse src col :=
  match scan src col col [] [] with
  | Some syms => match ArithmeticBridge.generated (map token_of syms) with
    | Some w => build syms w | None => None end
  | None => None end.

(**md **The raw infix evaluator returns exactly the action tree of a complete
arithmetic chart witness over its scanned tokens.** Both additive operators
and both multiplicative operators retain their identity and source column.
The scanner recognizes ASCII operand words, spaces and the four operators. *)
Theorem parse_chart_actions src col a : parse src col = Some a <->
  exists syms p w, scan src col col [] [] = Some syms /\
  symbol p = expr /\ first p = 0 /\ last p = length syms /\
  In (p,w) (closure arithmetic (map token_of syms)) /\ action syms w a.
Proof.
  unfold parse. split.
  - destruct (scan src col col [] []) as [syms|] eqn:S; try discriminate.
    destruct (ArithmeticBridge.generated _) as [w|] eqn:W; try discriminate.
    intro B. apply ArithmeticBridge.generated_chart_iff in W as [p [P [F [L I]]]].
    rewrite length_map in L. exists syms,p,w; repeat split; auto. apply build_exact; auto.
  - intros [syms [p [w [S [P [F [L [I A]]]]]]]]. rewrite S.
    assert (W : ArithmeticBridge.generated (map token_of syms) = Some w).
    { apply ArithmeticBridge.generated_chart_iff. exists p. rewrite length_map; auto. }
    rewrite W. apply build_exact; exact A.
Qed.
Definition resume (snapshot:option state) suffix :=
  match snapshot with
  | Some st => match walk suffix [] st with
      | Some final => match finish final with
          | Some syms => match ArithmeticBridge.generated (map token_of syms) with
              | Some w => build syms w | None => None end
          | None => None end
      | None => None end
  | None => None end.

(**md **A checkpoint before an unchanged lookahead byte can be reused for
any replacement suffix.** The state retains unfinished identifier or literal
bytes, their source origin, emitted symbols and the current column. The parser
reuses the prefix lexer work and reconstructs the expression tree. *)
Theorem edit_exact pre anchor replacement col :
  resume (walk pre [anchor] (State col col [] [])) (anchor::replacement) =
  parse (pre ++ anchor::replacement) col.
Proof.
  unfold parse,scan,resume. rewrite walk_app. cbn [peek].
  destruct (walk pre [anchor] (State col col [] [])) as [s|]; [destruct (walk (anchor::replacement) [] s)|]; reflexivity.
Qed.
End InfixActions.




