From ClefSpec.Parsing Require Export InfixActions.
Import ListNotations.
Module ExpressionBinding.
Import LocatedBinding.

Definition starts_trivia c more :=
  (c=?10) || (c=?13) || ((c=?47) && match more with h::_=>h=?47 | []=>false end).
Fixpoint line_body (src:list nat) : list nat * list nat := match src with
 | [] => ([],[])
 | c::more => if starts_trivia c more then ([],src) else
     let '(body,tail):=line_body more in (c::body,tail) end.
Record binding_of (T:Type) := Binding { identifier_bytes:list nat; long_name:bool;
  decl:span; kw:span; id_range:span; equal_range:span; rhs_range:span;
  rhs:T }.
Arguments Binding {T}. Arguments rhs {T}.
Definition binding := binding_of InfixActions.ast.
Fixpoint endcol (a:InfixActions.ast) := match a with
  | InfixActions.Leaf _ _ hi => hi | InfixActions.Binary _ _ _ r => endcol r end.
Definition located_with {T} (endcol:T->nat) name l col nc ec rc a : binding_of T :=
  Binding name (upper (hd 0 name)) (Span l col (endcol a)) (Span l col (col+3))
    (Span l nc (nc+length name)) (Span l ec (S ec)) (Span l rc (endcol a)) a.
Definition located := located_with endcol.
Definition bind_rhs_with {T} (read:list nat -> nat -> option T) (last_col:T->nat) name l col nc ec rc raw :=
  let '(body,tail) := line_body raw in
  match LiteralPayload.trivia tail 0 false with
  | LiteralPayload.Valid => option_map (located_with last_col name l col nc ec rc) (read body rc)
  | _ => None end.
Definition bind_rhs := bind_rhs_with InfixActions.parse endcol.
Definition parse_with {T} read (last_col:T->nat) src := let '(l,col,rest) := leading src 1 0 in
  with_header None None (bind_rhs_with read last_col) l col rest.
Definition parse := parse_with InfixActions.parse endcol.

(**md **A raw named binding yields a positioned tree exactly when its RHS
has a complete arithmetic chart witness with those actions.** The same
header scanner supplies the identifier, keyword and equals ranges for the
single-literal parser. The body ends at a newline or line comment. *)
Theorem binding_chart src l col gap name before after raw body tail a :
  let nc := col+4+length gap in let ec := nc+length name+length before in
  let rc := ec+1+length after in
  leading src 1 0 = (l,col,header gap name before after raw) ->
  Forall (fun c => space c = true) gap ->
  (match name with [] => False | c::_ => space c = false end) ->
  Forall (fun c => continuation c = true) name ->
  Forall (fun c => space c = true) before -> Forall (fun c => space c = true) after ->
  (match raw with [] => False | c::_ => space c = false end) ->
  allowed name = true -> glued after raw = false ->
  line_body raw = (body,tail) -> LiteralPayload.trivia tail 0 false = LiteralPayload.Valid ->
  (parse src = Some (located name l col nc ec rc a) <->
   exists syms p w, InfixActions.scan body rc rc [] [] = Some syms /\
     symbol p = expr /\ first p = 0 /\ last p = length syms /\
     In (p,w) (closure arithmetic (map InfixActions.token_of syms)) /\ InfixActions.action syms w a).
Proof.
  intros nc ec rc L G N I B A R V Glue T Trivia.
  unfold parse,parse_with. rewrite L, with_header_exact by assumption. unfold bind_rhs_with.
  rewrite T,Trivia, <- InfixActions.parse_chart_actions. fold nc ec rc.
  destruct (InfixActions.parse body rc) as [v|]; simpl; split; try discriminate.
  - intro E. apply (f_equal (fun opt => option_map rhs opt)) in E. exact E.
  - intros [= ->]. reflexivity.
Qed.
End ExpressionBinding.

