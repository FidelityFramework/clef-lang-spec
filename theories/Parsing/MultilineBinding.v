From ClefSpec.Parsing Require Import NestedExpressions TriviaEdit.
From Stdlib Require Import List Arith Bool.
Import ListNotations.
Module MultilineBinding.
Import LocatedBinding.
Record head := Head { spelling:list nat; header_line:nat; keyword_col:nat; name_col:nat; equal_col:nat }.
Record binding := Binding { header:head; body_line:nat; body_col:nat; tree:NestedExpressions.term }.
Record range := Range { first_line:nat; first_col:nat; last_line:nat; last_col:nat }.
Definition ranges b :=
  let h := header b in let l := header_line h in let c := keyword_col h in
  let row := body_line b in let last := NestedExpressions.stop (tree b) in
  [Range l c row last; Range l c l (c+3);
   Range l (name_col h) l (name_col h+length (spelling h));
   Range l (equal_col h) l (S (equal_col h)); Range row (body_col b) row last].
Definition read_head l col src :=
  with_header None None (fun name row kw id eq _ raw =>
    match raw with [] => Some (Head name row kw id eq) | _ => None end) l col src.
(**md The header scanner recovers the original name and the keyword, name
and equals columns for arbitrary supported spacing and identifier lengths. *)
Theorem read_head_exact row col gap name before after :
  Forall (fun c=>space c=true) gap ->
  (match name with []=>False | x::_ => space x=false end) ->
  Forall (fun c=>continuation c=true) name ->
  Forall (fun c=>space c=true) before -> Forall (fun c=>space c=true) after ->
  allowed name=true ->
  let nc := col+4+length gap in let ec := nc+length name+length before in
  read_head row col (LocatedBinding.header gap name before after []) =
  Some (Head name row col nc ec).
Proof.
  intros G N I B A OK nc ec. unfold read_head,LocatedBinding.header,with_header,inspect_header,inspect_header_using.
  cbn [app strip_bytes Nat.eqb]. rewrite (take_exact space gap _ G).
  2:{ destruct name;[contradiction|exact N]. }
  rewrite (take_exact continuation name _ I).
  2:{ destruct before;[reflexivity|]. inversion B;subst. unfold space in *.
      apply Nat.eqb_eq in H1;subst;reflexivity. }
  rewrite (take_exact space before _ B) by reflexivity. cbn [app]. rewrite app_nil_r.
  replace (take space after) with (after,([]:list nat)).
  2:{ symmetry. rewrite <- (app_nil_r after) at 1. apply take_exact;auto. }
  rewrite OK. unfold glued. destruct after;reflexivity.
Qed.

Definition body_result h row col bytes :=
  let '(body,tail) := ExpressionBinding.line_body bytes in
  if keyword_col h <? col then
    match LiteralPayload.trivia tail 0 false with
    | LiteralPayload.Valid => option_map (Binding h row col) (NestedExpressions.parse body col)
    | _ => None end else None.
Inductive phase := Before | Waiting (h:head).
Inductive state := Line (p:phase) (row:nat) (back:list nat)
  | Complete (b:binding) (trivia:TriviaEdit.state) | Invalid.
Definition initial := Line Before 1 [].
Definition ignored src := match src with [] | 47::47::_ => true | _=>false end.
Definition end_line p row back :=
  let data := rev (match back with 13::rest=>rest | _=>back end) in
  let '(pad,src) := take space data in
  if ignored src then Line p (S row) [] else match p with
    | Before => match read_head row (length pad) src with
      | Some h=>Line (Waiting h) (S row) [] | None=>Invalid end
    | Waiting h => match body_result h row (length pad) src with
      | Some b=>Complete b (TriviaEdit.Normal 0) | None=>Invalid end end.
Definition byte s c :=
  match s with Invalid=>Invalid | Complete b t=>Complete b (TriviaEdit.step t c)
  | Line p row back => if c=?10 then end_line p row back else Line p row (c::back) end.
Definition advance := fold_left byte.
Definition output s :=
  match s with Complete b t=>match TriviaEdit.meaning t [] with
                              | LiteralPayload.Valid=>Some b | _=>None end
             | _=>None end.
Definition finish s := match s with Line p row back=>output (end_line p row back) | _=>output s end.
Definition parse src := finish (advance src initial).
Definition prepare prefix := let state := advance prefix initial in
  fun tail=>finish (advance tail state).

(**md **After any raw-byte cut, the repaired binding has exactly the fresh
name, recursive RHS and physical range fields.** Completed header lines
and a completed RHS are retained across edits in their suffix. *)
Theorem edit_exact prefix tail : prepare prefix tail = parse (prefix++tail).
Proof. unfold prepare,parse,advance. rewrite fold_left_app. reflexivity. Qed.

(**md **The indented RHS has precisely the ASTs admitted by the expression
action relation on its positioned tokens.** All nested term columns refer
to the physical body line. *)
Theorem body_exact h row col raw body tail v :
  ExpressionBinding.line_body raw=(body,tail) ->
  LiteralPayload.trivia tail 0 false=LiteralPayload.Valid ->
  (body_result h row col raw=Some (Binding h row col v) <->
   keyword_col h < col /\ exists es s st,
      NestedExpressions.lex body col col [] true []=Some es /\ Groups.emit s=es /\
      NestedExpressions.reads s st /\ NestedExpressions.complete st v).
Proof.
  intros L T. unfold body_result. rewrite L,T. destruct (keyword_col h <? col) eqn:B.
  - apply Nat.ltb_lt in B. rewrite <- NestedExpressions.parse_exact.
    destruct (NestedExpressions.parse body col) as [x|]; cbn.
    + split; [intros [= ->];auto|intros [_ [= ->]]; reflexivity].
    + split; [discriminate|intros [_ E];discriminate].
  - apply Nat.ltb_ge in B. split;[discriminate|intros [H _];lia].
Qed.
Lemma within_line bytes : Forall (fun c=>c<>10) bytes -> forall p row back,
  advance bytes (Line p row back) = Line p row (rev_append bytes back).
Proof. induction 1; intros p row back;[reflexivity|].
  change (advance l (if x=?10 then end_line p row back else Line p row (x::back)) = Line p row (rev_append l (x::back))).
  rewrite (proj2 (Nat.eqb_neq _ _) H). apply IHForall.
Qed.
Lemma physical_line data p row : Forall (fun c=>c<>10) data ->
  advance (data++[13;10]) (Line p row []) = end_line p row (13::rev data).
Proof. intro F. unfold advance at 1. rewrite fold_left_app.
  change (advance [13;10] (advance data (Line p row [])) = end_line p row (13::rev data)).
  rewrite within_line by exact F. rewrite rev_append_rev,app_nil_r. reflexivity.
Qed.

(**md **For two physical CRLF-terminated lines, the complete source parser
returns the positioned binding exactly when its indented RHS has the
recursive chart/action witness.** Blank and comment lines and arbitrary edit
boundaries are covered separately by the executable and checkpoint theorem. *)
Theorem source_exact first second h gap header_src pad raw body tail v :
  Forall (fun c=>c<>10) first -> Forall (fun c=>c<>10) second ->
  take space first=(gap,header_src) -> ignored header_src=false ->
  read_head 1 (length gap) header_src=Some h ->
  take space second=(pad,raw) -> ignored raw=false ->
  ExpressionBinding.line_body raw=(body,tail) ->
  LiteralPayload.trivia tail 0 false=LiteralPayload.Valid ->
  (parse ((first++[13;10])++(second++[13;10])) = Some (Binding h 2 (length pad) v) <->
   keyword_col h < length pad /\ exists es s st,
      NestedExpressions.lex body (length pad) (length pad) [] true []=Some es /\ Groups.emit s=es /\
      NestedExpressions.reads s st /\ NestedExpressions.complete st v).
Proof.
  intros F S H I Head R J L T. unfold parse,advance. rewrite fold_left_app.
  fold advance. unfold initial.
  rewrite physical_line by exact F.
  unfold end_line at 1. rewrite rev_involutive,H,I,Head,physical_line by exact S.
  unfold end_line. rewrite rev_involutive,R,J.
  rewrite <- (body_exact h 2 (length pad) raw body tail v L T).
  destruct (body_result _ _ _ _); reflexivity.
Qed.
End MultilineBinding.



