From Stdlib Require Import NArith.
From ClefSpec.Parsing Require Export ExpressionBinding Groups.
Import ListNotations InfixActions.
Module NestedExpressions.
Inductive lexeme := Word (bytes:list nat) (lo hi:nat)
                  | Mark (o:op) (col:nat) (separated_left attached_right:bool).
Definition flush_word start stop word (out:list (Groups.event lexeme)) :=
  match word with [] => out | _ => Groups.Text (Word (rev word) start stop)::out end.
Fixpoint lex src col start word previous_space (out:list (Groups.event lexeme)) :=
  match src with
  | [] => Some (rev (flush_word start col word out))
  | c::cs =>
    if LocatedBinding.continuation c then
      lex cs (S col) (match word with [] => col | _ => start end) (c::word) false out
    else let acc := flush_word start col word out in
      if c =? 32 then lex cs (S col) (S col) [] true acc
      else let event := match operator c with
      | Some o => match cs with
          | h::_ => match operator h with Some _ => None | None =>
               Some (Groups.Text (Mark o col previous_space (negb (h =? 32)))) end
          | [] => Some (Groups.Text (Mark o col previous_space false)) end
      | None => if c =? 40 then Some (Groups.Open col) else
                if c =? 41 then Some (Groups.Close col) else None end in
      match event with Some e => lex cs (S col) (S col) [] false (e::acc) | None => None end end.
Inductive term :=
| UserDecimal (spelling:list nat) (lo hi:nat)
| Atom (a:atom) (lo hi:nat)
| Infix (o:op) (col:nat) (l r:term)
| Prefix (o:op) (col:nat) (r:term)
| Paren (l:nat) (body:term) (r:nat)
| App (f arg:term).
Fixpoint stop t := match t with
| UserDecimal _ _ h | Atom _ _ h => h | Infix _ _ _ r | Prefix _ _ r | App _ r => stop r | Paren _ _ r => S r end.
Inductive cell := Val (v:term) | Bin (o:op) (col:nat).
Definition kind_of c := match c with Val _ => 0 | Bin Plus _ | Bin Minus _ => 1 | _ => 2 end.
Definition token_for c := Tok (kind_of c) 0 0.
Fixpoint project cells w := match w with
| Tip i => match nth_error cells i with Some (Val a) => Some a | _ => None end
| Fork i l r => match nth_error cells i, project cells l, project cells r with
  | Some (Bin o k),Some a,Some b => Some (Infix o k a b) | _,_,_ => None end end.
Definition layer cells := match ArithmeticBridge.generated (map token_for cells) with
  | Some w => project cells w | None => None end.
Definition layer_spec cells v := exists p w, symbol p=expr /\ first p=0 /\
  last p=length cells /\ In (p,w) (closure arithmetic (map token_for cells)) /\ project cells w=Some v.
Lemma layer_exact cells v : layer cells=Some v <-> layer_spec cells v.
Proof.
  unfold layer,layer_spec. split.
  - destruct (ArithmeticBridge.generated _) eqn:E; try discriminate. intro P.
    apply ArithmeticBridge.generated_chart_iff in E as [i [S [F [L H]]]].
    rewrite length_map in L; eauto 8.
  - intros [p [w [S [F [L [H P]]]]]].
    assert (E : ArithmeticBridge.generated (map token_for cells)=Some w)
      by (apply ArithmeticBridge.generated_chart_iff; exists p; rewrite length_map; auto).
    rewrite E; exact P.
Qed.
Record state := State { cells_rev:list cell; current:option term; prefixes:list (op*nat); outer_signs:list (op*nat) }.
Definition initial := State [] None [] [].
Definition apply_signs signs v := fold_left (fun arg oc => Prefix (fst oc) (snd oc) arg) signs v.
Definition deliver st signs v :=
  match current st with
  | None => State (cells_rev st) (Some v) [] signs
  | Some f => State (cells_rev st) (Some (App f (apply_signs signs v))) [] (outer_signs st)
  end.
Definition number (w:list nat) negative :=
  let spelling := if forallb LiteralPayload.digit w then w++[108] else w in
  BindingAst.literal negative spelling.
Definition push_word_using (allow:list nat->bool) st w lo hi :=
  if allow w && forallb LocatedBinding.continuation w
  then Some (deliver st (prefixes st) (Atom (Name w) lo hi))
  else if forallb LiteralPayload.digit w && negb (LiteralPayload.within true false LiteralPayload.W32 (fst (LiteralPayload.read_digits 0%N w))) then
    match prefixes st with
    | (o,k)::outer => if S k =? lo then Some (deliver st outer (UserDecimal (match o with Minus => 45::w | _ => w end) k hi))
        else Some (deliver st (prefixes st) (UserDecimal w lo hi))
    | [] => Some (deliver st [] (UserDecimal w lo hi)) end
  else match prefixes st with
    | (o,k)::outer =>
      if S k =? lo then
        match number w (match o with Minus=>true | _=>false end) with
        | BindingAst.LetX (BindingAst.Constant true width z) =>
            Some (deliver st outer (Atom (Number (BindingAst.Constant true width z)) k hi))
        | _ => match number w false with BindingAst.LetX v =>
              Some (deliver st (prefixes st) (Atom (Number v) lo hi)) | _ => None end end
      else match number w false with BindingAst.LetX v =>
              Some (deliver st (prefixes st) (Atom (Number v) lo hi)) | _ => None end
    | [] => match number w false with BindingAst.LetX v =>
              Some (deliver st [] (Atom (Number v) lo hi)) | _ => None end end.
Definition push_word := push_word_using LocatedBinding.allowed.
Lemma push_word_using_exact allow :
 (forall w, allow w=LocatedBinding.allowed w) ->
 forall st w lo hi, push_word_using allow st w lo hi=push_word st w lo hi.
Proof. intros A st w lo hi;unfold push_word,push_word_using;rewrite A;reflexivity. Qed.
Definition additive o := match o with Plus | Minus => true | _ => false end.
Definition mark st o c left right :=
  let prefix := Some (State (cells_rev st) (current st) ((o,c)::prefixes st) (outer_signs st)) in
  match current st,prefixes st with
  | Some v,[] => if additive o && left && right then prefix else
      Some (State (Bin o c::Val (apply_signs (outer_signs st) v)::cells_rev st) None [] [])
  | _,_ => if additive o then prefix else None end.
Definition step st x := match x with
| Word bytes l h => push_word st bytes l h | Mark o c l r => mark st o c l r end.
Definition finish st := match current st,prefixes st with
| Some v,[] => layer (rev (Val (apply_signs (outer_signs st) v)::cells_rev st)) | _,_ => None end.
Fixpoint adjacent_name (arg:term) col := match arg with
  | Atom (Name _) _ hi => hi =? col
  | Prefix _ _ x => adjacent_name x col
  | _ => false end.
Definition allows_group st col := match current st with
  | Some (App _ arg) => negb (adjacent_name arg col)
  | _ => true end.
Fixpoint interpret (s:Groups.sequence lexeme) := match s with
| Groups.Empty => Some initial
| Groups.Snoc p x => match interpret p with Some st => step st x | None => None end
| Groups.Bracket p l inner r => match interpret p,interpret inner with
  | Some st, Some si => match finish si with
      | Some a => if allows_group st l then Some (deliver st (prefixes st) (Paren l a r)) else None | None => None end
  | _,_ => None end end.
Definition complete st v := exists a, current st=Some a /\ prefixes st=[] /\
                            layer_spec (rev (Val (apply_signs (outer_signs st) a)::cells_rev st)) v.
Lemma finish_exact st v : finish st=Some v <-> complete st v.
Proof. unfold finish,complete. destruct (current st), (prefixes st); simpl;
  try (split; [discriminate|intros [? [? [? _]]];discriminate]).
  rewrite layer_exact. split; [eauto|intros [? [[= <-] [_ H]]];exact H].
Qed.
Inductive reads : Groups.sequence lexeme -> state -> Prop :=
| begin_seq : reads Groups.Empty initial
| next p x st out : reads p st -> step st x=Some out -> reads (Groups.Snoc p x) out
| group p l s r st si v : reads p st -> reads s si -> complete si v -> allows_group st l=true ->
    reads (Groups.Bracket p l s r) (deliver st (prefixes st) (Paren l v r)).
Lemma interpret_exact s st : interpret s=Some st <-> reads s st.
Proof.
  split.
  - revert st; induction s as [|p IH x|p IH l s IS r]; intros st H; cbn [interpret] in H.
    + injection H as <-. constructor.
    + destruct (interpret p) eqn:P; try discriminate. econstructor; eauto.
    + destruct (interpret p) eqn:P,(interpret s) eqn:S; try discriminate.
      destruct (finish s1) eqn:F; try discriminate. destruct (allows_group s0 l) eqn:A;try discriminate. injection H as <-. eapply group; [apply IH; reflexivity|apply IS; reflexivity|apply finish_exact;exact F|exact A].
  - induction 1; cbn; [reflexivity|rewrite IHreads;auto|].
    apply finish_exact in H1. rewrite IHreads1,IHreads2,H1,H2. reflexivity.
Qed.
Definition parse body col :=
  match lex body col col [] true [] with
  | Some events => match Groups.run events [] Groups.Empty with
    | Some s => match interpret s with Some st => finish st | None=>None end
    | None=>None end | None=>None end.
(**md **Every accepted source consists of a lossless nesting of its positioned
tokens, with a complete arithmetic chart witness at each grouping depth.**
Prefix and application actions are processed before their enclosing infix layer. *)
Theorem parse_exact body col v : parse body col=Some v <->
  exists events s st, lex body col col [] true []=Some events /\ Groups.emit s=events /\
    reads s st /\ complete st v.
Proof.
  unfold parse. split.
  - destruct (lex _ _ _ _ _ _) as [es|] eqn:E; try discriminate.
    destruct (Groups.run _ _ _) as [s|] eqn:G; try discriminate.
    destruct (interpret _) as [st|] eqn:I; try discriminate.
    intro H. exists es,s,st. split; [reflexivity|]. split; [apply Groups.grouping_exact;exact G|]. split; [apply interpret_exact;exact I|apply finish_exact;exact H].
  - intros [es [s [st [E [G [I F]]]]]]. apply Groups.grouping_exact in G.
    apply interpret_exact in I. apply finish_exact in F. rewrite E,G,I;exact F.
Qed.
Definition binding := ExpressionBinding.parse_with parse stop.
(**md **A complete named binding preserves the located header and the
recursive meaning of its parenthesized, prefix, application and infix RHS.** *)
Theorem binding_exact src l col gap name before after raw body tail v :
  let nc := col+4+length gap in let ec := nc+length name+length before in
  let rc := ec+1+length after in
  LocatedBinding.leading src 1 0 = (l,col,LocatedBinding.header gap name before after raw) ->
  Forall (fun c => LocatedBinding.space c=true) gap ->
  (match name with [] => False | c::_ => LocatedBinding.space c=false end) ->
  Forall (fun c => LocatedBinding.continuation c=true) name ->
  Forall (fun c => LocatedBinding.space c=true) before ->
  Forall (fun c => LocatedBinding.space c=true) after ->
  (match raw with [] => False | c::_ => LocatedBinding.space c=false end) ->
  LocatedBinding.allowed name=true -> LocatedBinding.glued after raw=false ->
  ExpressionBinding.line_body raw=(body,tail) -> LiteralPayload.trivia tail 0 false=LiteralPayload.Valid ->
  (binding src=Some (ExpressionBinding.located_with stop name l col nc ec rc v) <->
   exists events s st, lex body rc rc [] true []=Some events /\ Groups.emit s=events /\
                         reads s st /\ complete st v).
Proof.
  intros nc ec rc H G N I B A R V Glue L T. unfold binding,ExpressionBinding.parse_with.
  rewrite H,LocatedBinding.with_header_exact by assumption. unfold ExpressionBinding.bind_rhs_with.
  rewrite L,T, <- parse_exact. fold nc ec rc.
  destruct (parse body rc); simpl; split; try discriminate.
  - intro E. apply (f_equal (fun opt => option_map (@ExpressionBinding.rhs term) opt)) in E. exact E.
  - intros [= ->]; reflexivity.
Qed.
End NestedExpressions.





