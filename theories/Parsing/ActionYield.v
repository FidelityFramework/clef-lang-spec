From Stdlib Require Import List Arith Bool ZArith DecimalString.
From ClefSpec.Parsing Require Import SelectedActions NestedExpressions BindingArena BlockLayout SelectedTree ReductionTree.
Import ListNotations.
Module ActionYield.
Module A := SelectedActions.
Module L := LocalBindings.LocalBindings.
Module N := NestedExpressions.
Module M := MultilineBinding.MultilineBinding.
Import InfixActions LiteralPayload.LiteralPayload.
Definition physical k row lo hi payload := A.Obs k row lo row hi payload.
Definition virtual k := A.Obs k 0 0 0 0 [].
Definition numeric_kind signed w := match w,signed with W8,true=>94 | W8,false=>196
  | W16,true=>90 | W16,false=>193 | W32,true=>91 | W32,false=>194 | W64,true=>93 | W64,false=>195 end.
Definition digits z := LocatedBinding.bytes (DecimalString.NilZero.string_of_int (Z.to_int z)).
Definition op_info o := match o with Plus=>(158,43) | Minus=>(120,45) | Times=>(181,42) | Divide=>(85,47) end.
Fixpoint first e := match e with N.Atom _ c _ | N.UserDecimal _ c _ | N.Paren c _ _ | N.Prefix _ c _=>c
  | N.Infix _ _ l _ | N.App l _ => first l end.
Fixpoint ends_in_name e := match e with N.Atom (Name _) _ _=>true
  | N.Prefix _ _ x | N.Infix _ _ _ x | N.App _ x=>ends_in_name x | _=>false end.
Fixpoint emit_term row e tail := match e with
  | N.Atom (Name s) c h=>physical 75 row c h s::tail
  | N.Atom (Number (BindingAst.Constant signed w n)) c h=>physical (numeric_kind signed w) row c h (digits n)::tail
  | N.Atom (Number (BindingAst.UnaryNegation _)) _ _=>tail
  | N.UserDecimal s c h=>physical 16 row c h s::tail
  | N.Prefix o c x=>let '(k,b):=op_info o in
      physical (if S c=?first x then 1 else k) row c (S c) [b]::emit_term row x tail
  | N.Infix o c l r=>let '(k,b):=op_info o in
      emit_term row l (physical k row c (S c) [b]::emit_term row r tail)
  | N.Paren c x h=>physical 114 row c (S c) []::emit_term row x
      (repeat (virtual 173) 6++physical 174 row h (S h) []::tail)
  | N.App f x=>let args:=emit_term row x tail in
      let tight:=match x with N.Paren c _ _=>ends_in_name f && (N.stop f=?c) | _=>false end in
      emit_term row f (if tight then virtual 73::args else args)
  end.
Definition open_binding h tail :=
  let row := M.header_line h in
  physical 149 row (M.keyword_col h) (M.keyword_col h+3) [] ::
  physical 75 row (M.name_col h) (M.name_col h+length (M.spelling h)) (M.spelling h) ::
  physical 50 row (M.equal_col h) (S (M.equal_col h)) [] :: virtual 132 :: tail.
Definition close_binding := map virtual BlockLayout.binding_end.
Fixpoint emit e tail := match e with
  | L.Value l _ t=>emit_term l t tail
  | L.Local h v b=>open_binding h (emit v (close_binding ++ virtual 136 :: emit b tail)) end.
Definition terminals b := open_binding (L.header b) (emit (L.rhs b) (close_binding++[virtual 49])).
Definition generate raw := option_map terminals (L.parse raw).
Definition check raw recorded ops :=
  match generate raw with Some obs=>A.check raw obs recorded ops | None=>None end.
(**md **The compact certificate requires only raw source and production choices.**
The independent binding parser supplies the complete terminal sequence and
physical payloads. The grammar checker replays shifts and reductions on that
sequence. The projected action tree must reconstruct the same located AST. *)
Theorem checked pre tail recorded ops arena : check (pre++tail) recorded ops=Some arena ->
  exists b t, L.prepare pre tail=Some b /\ BindingArena.decode arena=Some b /\
    Forall (fun tok=>A.anchored (A.lines (pre++tail) []) tok=true) (terminals b) /\
    A.evaluates t (terminals b) (A.Binding b) [] /\ SelectedTree.post t=ops /\
    Reductions.reductions ops=recorded /\
    Normalize.derives ClefProductions.rules (A.stream (terminals b)) ClefProductions.implementationFile 0
      (length (A.stream (terminals b))).
Proof.
  unfold check,generate. destruct (L.parse (pre++tail)) as [b|] eqn:P;[|discriminate].
  cbn [option_map]. intro C. apply A.checked in C as [b' [t [tab [Q [D [F [V [T [R [_ G]]]]]]]]]].
  rewrite P in Q;injection Q as <-. rewrite L.edit_exact,P. exists b,t;auto 10.
Qed.
(**md Reconstruct the selected tree from its production IDs. Check the
complete token yield against that tree before interpreting its actions. *)
Definition compact raw ids :=
  match L.parse raw, ReductionTree.recover ClefProductions.rules ClefProductions.implementationFile ids with
  | Some b,Some t =>
    let obs := terminals b in
    if forallb (A.anchored (A.lines raw [])) obs &&
       Reductions.check ClefProductions.rules (A.stream obs) ClefProductions.implementationFile ids (SelectedTree.post t) then
      match A.interpret t obs with
      | Some (A.Binding actual,[]) => if A.binding_dec b actual then Some (BindingArena.encode b) else None
      | _ => None end
    else None
  | _,_ => None end.

Theorem compact_checked raw ids arena : compact raw ids=Some arena ->
  exists b t, L.parse raw=Some b /\ BindingArena.decode arena=Some b /\
  ReductionTree.licensed ClefProductions.rules (Normalize.Nonterminal ClefProductions.implementationFile) t /\
  ReductionTree.codes t=ids /\ A.evaluates t (terminals b) (A.Binding b) [] /\
  Forall (fun tok=>A.anchored (A.lines raw []) tok=true) (terminals b) /\
  Normalize.derives ClefProductions.rules (A.stream (terminals b)) ClefProductions.implementationFile 0
      (length (A.stream (terminals b))).
Proof.
  unfold compact. destruct (L.parse raw) as [b|] eqn:P;try discriminate.
  destruct (ReductionTree.recover _ _ _) as [t|] eqn:T;try discriminate.
  destruct (_ && _) eqn:C;try discriminate.
  destruct (A.interpret t _) as [[v rest]|] eqn:I;try discriminate.
  destruct v;try discriminate. destruct rest;try discriminate.
  destruct (A.binding_dec _ _) as [<-|];try discriminate. intros [= <-].
  apply ReductionTree.exact in T as [G E]. apply andb_true_iff in C as [F R].
  apply Reductions.checked in R as [_ D].
  apply (proj1 A.interpret_exact) in I. exists b,t;repeat split;auto using BindingArena.decode_encode.
  rewrite Forall_forall. rewrite forallb_forall in F;exact F.
Qed.
End ActionYield.

