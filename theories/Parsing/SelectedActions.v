From Stdlib Require Import List Arith Bool NArith ZArith.
From ClefSpec.Parsing Require Import SelectedScopes BindingArena SelectedTree RawLayout NestedExpressions.
Import ListNotations.
Module SelectedActions.
Module L := LocalBindings.LocalBindings.
Module N := NestedExpressions.
Module M := MultilineBinding.MultilineBinding.
Record observation := Obs { kind:nat; line:nat; col:nat; end_line:nat; end_col:nat; payload:list nat }.
Inductive item := Ignore | Token (t:observation) | Expression (e:L.expr)
  | PatternRhs (name equals:observation) (rhs:L.expr) | Binding (b:L.binding).
Definition integer ds : option Z :=
  let '(negative,digits):= match ds with 45::more=>(true,more) | _=>(false,ds) end in
  match digits with []=>None | _=>
    if forallb LiteralPayload.digit digits then
      let n:=Z.of_N (LiteralPayload.decimal digits) in Some (if negative then Z.opp n else n)
    else None end.
Definition located t e := Expression (L.Value (line t) (col t) e).
Definition constant n t := match BindingActions.width_of_rule n,integer (payload t) with
  | Some(s,w),Some z => Some (located t (N.Atom (InfixActions.Number (BindingAst.Constant s w z)) (col t) (end_col t)))
  | _,_=>None end.
Definition op t := match payload t with [c]=>InfixActions.operator c | _=>None end.
Definition binary t left right := match left,right,op t with
  | L.Value l c a,L.Value r _ b,Some o =>
    if (l=?r)&&(l=?line t) then Some (Expression (L.Value l c (N.Infix o (col t) a b))) else None
  | _,_,_=>None end.
Definition unary t e := match e,op t with L.Value l _ x,Some o =>
  if line t=?l then Some (located t (N.Prefix o (col t) x)) else None | _,_=>None end.
Definition apply_to f x := match f,x with L.Value l c a,L.Value r _ b =>
  if l=?r then Some (Expression (L.Value l c (N.App a b))) else None | _,_=>None end.
Definition action n (xs:list item) : option item := match n,xs with
  | 456,[Token t] | 457,[Token t] | 458,[Token t] | 459,[Token t]
  | 460,[Token t] | 461,[Token t] | 462,[Token t] | 463,[Token t] => constant n t
  | 470,[Token t] => Some (located t (N.UserDecimal (payload t) (col t) (end_col t)))
  | 1157,[Token t] => Some (located t (N.Atom (InfixActions.Name (payload t)) (col t) (end_col t)))
  | 708,[Expression l;Token o;Expression r] | 710,[Expression l;Token o;Expression r]
  | 712,[Expression l;Token o;Expression r] | 714,[Expression l;Token o;Expression r] => binary o l r
  | 770,[Token o;Expression e] | 771,[Token o;Expression e]
  | 772,[Token o;Expression e] | 785,[Token o;Expression e] => unary o e
  | 783,[Expression f;Expression x] | 791,[Expression f;Token _;Expression x] => apply_to f x
  | 843,[Token l;Expression (L.Value row _ e);Token r] =>
    if (line l=?row)&&(line r=?row) then Some(located l (N.Paren (col l) e (col r))) else None
  | 1226,[Token _;Token close] => Some(Token close)
  | 442,[Ignore;Ignore;Token name;Ignore;Token eq;Expression e] => Some(PatternRhs name eq e)
  | 412,[Token kw;Ignore;PatternRhs name eq e;Ignore] =>
    if (line kw=?line name)&&(line name=?line eq) then
      Some (Binding (L.Binding (M.Head (payload name) (line kw) (col kw) (col name) (col eq)) e))
    else None
  | 614,[Binding b;Token _;Expression body] => Some(Expression (L.Local (L.header b) (L.rhs b) body))
  | 112,[Binding b;Token _] => Some(Binding b)
  | 142,[Ignore;Ignore;x] | 437,[x;Ignore] | 440,[Ignore;x] | 445,[Token _;x;Ignore]
  | 448,[x;Ignore] => Some x
  | 168,[] | 262,[] | 439,[] | 450,[] | 952,[] | 1186,[] | 1188,[] | 1190,[]
  | 419,[Token _] | 1229,[Token _;Ignore] | 1230,[Token _] => Some Ignore
  | 115,[x] | 121,[x] | 125,[x] | 126,[x] | 131,[x] | 136,[x] | 139,[x]
  | 259,[x] | 482,[x] | 484,[x] | 501,[x] | 526,[x] | 540,[x] | 588,[x]
  | 597,[x] | 601,[x] | 722,[x] | 782,[x] | 784,[x] | 786,[x] | 801,[x]
  | 808,[x] | 819,[x] | 820,[x] | 853,[x] | 1111,[x] | 1152,[x] | 1227,[x] => Some x
  | _,_ => None end.

Module S := SelectedTree.
Fixpoint interpret (t:S.node) (input:list observation) : option(item*list observation) :=
  match t with
  | S.Leaf=>match input with tok::ts=>Some(Token tok,ts) | []=>None end
  | S.Branch n k=>match interpret_kids k input with Some(args,rest)=>
      option_map (fun v=>(v,rest)) (action n args) | None=>None end end
with interpret_kids (kids:S.kids) (input:list observation) : option(list item*list observation) :=
  match kids with S.Nil=>Some([],input) | S.Cons x xs=>
    match interpret x input with None=>None | Some(v,tail)=>
      match interpret_kids xs tail with Some(args,rest)=>Some(v::args,rest) | None=>None end end end.

Inductive evaluates : S.node -> list observation -> item -> list observation -> Prop :=
| leaf t ts : evaluates S.Leaf (t::ts) (Token t) ts
| branch n k input args out rest : evaluates_kids k input args rest ->
    action n args=Some out -> evaluates (S.Branch n k) input out rest
with evaluates_kids : S.kids -> list observation -> list item -> list observation -> Prop :=
| empty ts : evaluates_kids S.Nil ts [] ts
| cons x xs input v tail args rest : evaluates x input v tail ->
    evaluates_kids xs tail args rest -> evaluates_kids (S.Cons x xs) input (v::args) rest.
Scheme nodes_ind := Induction for S.node Sort Prop with kids_ind := Induction for S.kids Sort Prop.
Combined Scheme tree_ind from nodes_ind,kids_ind.

(**md **The action interpreter returns precisely the values admitted by the
tree evaluation relation.** Sibling actions consume consecutive pieces of
one token stream. Each parent receives its children's values in RHS order. *)
Theorem interpret_exact :
  (forall t input out rest,interpret t input=Some(out,rest) <-> evaluates t input out rest) /\
  (forall k input args rest,interpret_kids k input=Some(args,rest) <-> evaluates_kids k input args rest).
Proof.
  apply tree_ind.
  - intros input out rest;split;[destruct input;cbn;[discriminate|intros [= <- <-];constructor]|intro H;inversion H;reflexivity].
  - intros n k IH input out rest;split.
    + cbn [interpret]. destruct (interpret_kids k input) as [[args tail]|] eqn:K;[|discriminate].
      destruct (action n args) eqn:A;[|discriminate]. intros [= <- <-];econstructor;[apply IH,K|exact A].
    + intro H;inversion H;subst. cbn [interpret].
      match goal with E:evaluates_kids _ _ _ _, A:action _ _=Some _ |- _ =>
        apply IH in E; rewrite E,A;reflexivity end.
  - intros;split;[intros [= <- <-];constructor|intro H;inversion H;reflexivity].
  - intros x IH xs KR input args rest;split.
    + cbn [interpret_kids]. destruct (interpret x input) as [[v tail]|] eqn:V;[|discriminate].
      destruct (interpret_kids xs tail) as [[vs r]|] eqn:K;[|discriminate].
      intros [= <- <-]. econstructor;[apply IH,V|apply KR,K].
    + intro H;inversion H;subst. cbn [interpret_kids].
      match goal with E:evaluates _ _ _ _, K:evaluates_kids _ _ _ _ |- _ =>
        apply IH in E;apply KR in K;rewrite E,K;reflexivity end.
Qed.

Definition width_dec (x y:LiteralPayload.width) : {x=y}+{x<>y}.
Proof. decide equality. Defined.
Definition value_dec (x y:BindingAst.expr) : {x=y}+{x<>y}.
Proof. decide equality;auto using Z.eq_dec,width_dec,Bool.bool_dec. Defined.
Definition atom_dec (x y:InfixActions.atom) : {x=y}+{x<>y}.
Proof. decide equality;auto using list_eq_dec,Nat.eq_dec,value_dec. Defined.
Definition op_dec (x y:InfixActions.op) : {x=y}+{x<>y}.
Proof. decide equality. Defined.
Definition term_dec (x y:N.term) : {x=y}+{x<>y}.
Proof. decide equality;auto using list_eq_dec,Nat.eq_dec,atom_dec,op_dec. Defined.
Definition head_dec (x y:M.head) : {x=y}+{x<>y}.
Proof. decide equality;auto using list_eq_dec,Nat.eq_dec. Defined.
Definition expr_dec (x y:L.expr) : {x=y}+{x<>y}.
Proof. decide equality;auto using Nat.eq_dec,term_dec,head_dec. Defined.
Definition binding_dec (x y:L.binding) : {x=y}+{x<>y}.
Proof. decide equality;auto using expr_dec,head_dec. Defined.

Definition stream observed := SelectedScopes.tokens (map kind observed).
Definition selected observed recorded ops :=
  S.select ClefProductions.rules (stream observed) ClefProductions.implementationFile recorded ops.
Definition from_compiler observed recorded ops :=
  match selected observed recorded ops with Some(t,_) =>
    match interpret t observed with Some(Binding b,[])=>Some b | _=>None end
  | None=>None end.
Fixpoint lines (raw prefix:list nat) : list (list nat) := match raw with
  | [] => [rev prefix]
  | 13::10::more | 10::more => rev prefix :: lines more []
  | c::more=>lines more (c::prefix) end.
Definition slice (rows:list (list nat)) t :=
  match line t with 0=>None | S l=>
    match nth_error rows l with None=>None | Some bytes=>
      if (line t=?end_line t)&&(col t <? end_col t)&&(end_col t <=? length bytes)
      then Some (firstn (end_col t-col t) (skipn (col t) bytes)) else None end end.
Definition numeric_rule k := match k with
  | 94=>Some 456 | 196=>Some 457 | 90=>Some 458 | 193=>Some 459
  | 91=>Some 460 | 194=>Some 461 | 93=>Some 462 | 195=>Some 463 | 16=>Some 470 | _=>None end.
Definition fixed k := match k with 149=>Some [108;101;116] | 50=>Some [61] | 114=>Some [40]
  | 174=>Some [41] | _=>None end.
Definition spelled bytes t :=
  match fixed (kind t),numeric_rule (kind t) with
  | Some chars,_ => RawLayout.eqs bytes chars
  | _,Some n =>
    let item := if n=?470 then Some (located t (N.UserDecimal (payload t) (col t) (end_col t)))
                else constant n t in
    match item,N.parse bytes (col t) with
    | Some(Expression (L.Value _ _ expected)),Some value=>if term_dec value expected then true else false
    | _,_=>false end
  | _,_=>RawLayout.eqs bytes (payload t) end.
Definition physical k := existsb (Nat.eqb k) [75;50;149;120;158;181;85;1;114;174;94;196;90;193;91;194;93;195;16].
Definition anchored rows t :=
  if physical (kind t) then match slice rows t with Some bytes=>spelled bytes t | None=>false end else true.

Definition check raw observed recorded ops :=
  if forallb (anchored (lines raw [])) observed then
  match L.parse raw,from_compiler observed recorded ops with Some b,Some actual =>
    if binding_dec b actual then Some(BindingArena.encode b) else None
  | _,_=>None end else None.

Theorem actions_exact observed recorded ops b : from_compiler observed recorded ops=Some b <->
  exists t table, selected observed recorded ops=Some(t,table) /\ evaluates t observed (Binding b) [].
Proof.
  unfold from_compiler. destruct (selected observed recorded ops) as [[t tab]|] eqn:S.
  - split.
    + destruct (interpret t observed) as [[v rest]|] eqn:E;[|discriminate].
      destruct v;try discriminate. destruct rest;try discriminate. intros [= <-].
      exists t,tab;split;[reflexivity|apply (proj1 interpret_exact),E].
    + intros [u [tbl [[= <- <-] E]]]. apply (proj1 interpret_exact) in E;rewrite E;reflexivity.
  - split;[discriminate|intros [? [? [E _]]];discriminate].
Qed.

(**md **Every accepted binding arena decodes to the value produced by the
recorded compiler production tree and the independent raw parser.** The
tree covers the whole filtered input. The equality includes names, typed
numeric values, prefix and infix operators, application, parentheses, local
scope and the stored physical positions. *)
Theorem checked raw observed recorded ops arena : check raw observed recorded ops=Some arena ->
  exists b t table,L.parse raw=Some b /\ BindingArena.decode arena=Some b /\
    Forall (fun tok=>anchored (lines raw []) tok=true) observed /\
    evaluates t observed (Binding b) [] /\ S.post t=ops /\ Reductions.reductions ops=recorded /\
    ClefTree.tree ClefProductions.rules (stream observed) ClefProductions.implementationFile (S.pre t)=Some table /\
    Normalize.derives ClefProductions.rules (stream observed) ClefProductions.implementationFile 0 (length (stream observed)).
Proof.
  unfold check. destruct (forallb _ observed) eqn:Anchor;[|discriminate].
  assert (All:Forall (fun tok=>anchored (lines raw []) tok=true) observed).
  { rewrite Forall_forall. rewrite forallb_forall in Anchor;exact Anchor. }
  destruct (L.parse raw) as [b|],(from_compiler observed recorded ops) as [a|] eqn:A;try discriminate.
  destruct (binding_dec b a) as [<-|];[|discriminate]. intros [= <-].
  apply actions_exact in A as [t [table [S V]]]. unfold selected in S.
  apply SelectedTree.selected_orders in S as [P [R [D T]]];rewrite P in R.
  exists b,t,table;repeat split;auto using BindingArena.decode_encode.
Qed.
(**md For every IDENT in an accepted certificate, its one-based physical line
exists and its half-open column range selects exactly the identifier bytes.
This applies to declarations and to each occurrence in the expression. *)
Theorem identifier_range raw observed recorded ops arena tok :
  check raw observed recorded ops=Some arena -> In tok observed -> kind tok=75 ->
  exists row bytes, line tok=S row /\ nth_error (lines raw []) row=Some bytes /\
    end_line tok=line tok /\ col tok<end_col tok /\ end_col tok<=length bytes /\
    firstn (end_col tok-col tok) (skipn (col tok) bytes)=payload tok.
Proof.
  intros C I K. apply checked in C as [b [t [table [_ [_ [All _]]]]]].
  rewrite Forall_forall in All. specialize (All tok I).
  unfold anchored in All; rewrite K in All; change (match slice (lines raw []) tok with
    | Some bytes => spelled bytes tok | None => false end = true) in All.
  unfold slice in All. destruct (line tok) as [|row] eqn:R;try discriminate.
  destruct (nth_error (lines raw []) row) as [bytes|] eqn:B;try discriminate.
  destruct (((S row =? end_line tok) && (col tok <? end_col tok)) &&
    (end_col tok <=? length bytes)) eqn:E;try discriminate.
  apply andb_true_iff in E as [E Len];apply andb_true_iff in E as [Line Col].
  apply Nat.eqb_eq in Line;apply Nat.ltb_lt in Col;apply Nat.leb_le in Len.
  unfold spelled in All;rewrite K in All;cbn [fixed numeric_rule] in All.
  unfold RawLayout.eqs in All. destruct (list_eq_dec Nat.eq_dec _ _) in All;try discriminate.
  exists row,bytes;auto 8.
Qed.

Theorem check_exact raw observed recorded ops arena : check raw observed recorded ops=Some arena <->
  Forall (fun tok=>anchored (lines raw []) tok=true) observed /\
  exists b t table, L.parse raw=Some b /\ selected observed recorded ops=Some(t,table) /\
    evaluates t observed (Binding b) [] /\ arena=BindingArena.encode b.
Proof.
  unfold check. rewrite Forall_forall,<- forallb_forall.
  destruct (forallb _ observed);[|split;[discriminate|intros [E _];discriminate]].
  split.
  - destruct (L.parse raw) as [b|],(from_compiler observed recorded ops) as [a|] eqn:A;try discriminate.
    destruct (binding_dec b a) as [<-|];[|discriminate]. intros [= <-].
    apply actions_exact in A as [t [table [T E]]];eauto 9.
  - intros [_ [b [t [table [P [S [E ->]]]]]]].
    assert (A:from_compiler observed recorded ops=Some b) by (apply actions_exact;eauto).
    rewrite P,A. destruct (binding_dec b b);congruence.
Qed.

Definition check_raw raw observed recorded ops :=
  match RawLayout.project raw with Some(ids,true,false)=>
    if list_eq_dec Nat.eq_dec ids (map kind observed) then check raw observed recorded ops else None
  | _=>None end.
(**md **When the independent offside filter covers the source, the certificate
also establishes whole-file derivability over its independently computed
terminals.** Any prior byte prefix checkpoint yields the same located binding. *)
Theorem repaired_raw pre tail obs recorded ops arena : check_raw (pre++tail) obs recorded ops=Some arena ->
  exists b t, RawLayout.project (pre++tail)=Some(map kind obs,true,false) /\
    L.prepare pre tail=Some b /\ BindingArena.decode arena=Some b /\
    evaluates t obs (Binding b) [] /\ S.post t=ops /\ Reductions.reductions ops=recorded /\
    Normalize.derives ClefProductions.rules (stream obs) ClefProductions.implementationFile 0 (length (stream obs)).
Proof.
  unfold check_raw. destruct (RawLayout.project _) as [[[ids ok] bad]|] eqn:R;try discriminate.
  destruct ok,bad;try discriminate. destruct (list_eq_dec _ _ _) as [->|];[|discriminate].
  intro C. apply checked in C as [b [t [table [P [D [_ [E [T [O [_ G]]]]]]]]]].
  rewrite L.edit_exact. exists b,t;auto 10.
Qed.
End SelectedActions.

