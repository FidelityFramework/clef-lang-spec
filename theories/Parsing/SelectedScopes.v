From ClefSpec.Parsing Require Import SelectedTree BindingArena RawLayout ClefProductions.
From Stdlib Require Import List Arith Bool.
Import ListNotations.
Module SelectedScopes.
Module S := SelectedTree.
Module L := LocalBindings.LocalBindings.
Inductive shape := Plain | LetIn (value body:shape).
Fixpoint abstract e := match e with L.Value _ _ _ => Plain | L.Local _ v b=>LetIn (abstract v) (abstract b) end.
Definition shape_dec (a b:shape) : {a=b}+{a<>b}.
Proof. decide equality. Defined.

(**md Production 614 in the pinned grammar selects a local declaration with
a block separator and a continuation. Its first and last subtrees determine
the value and continuation scope structure. *)
Example local_production :
  nth_error ClefProductions.rules 614=Some(81,[Normalize.Nonterminal 118;Normalize.Terminal 136;Normalize.Nonterminal 312]).
Proof. vm_compute;reflexivity. Qed.
Fixpoint propagate shapes := match shapes with
  | []=>Some Plain
  | Plain::rest=>propagate rest
  | (LetIn _ _ as x)::rest=>match propagate rest with Some Plain=>Some x | _=>None end end.
Definition action n shapes :=
  if n=?614 then match shapes with [v;Plain;b]=>Some (LetIn v b) | _=>None end
  else propagate shapes.
Fixpoint project (t:S.node) := match t with S.Leaf=>Some Plain | S.Branch n k=>
  match children k with Some ss=>action n ss | None=>None end end
with children (k:S.kids) := match k with S.Nil=>Some [] | S.Cons x more=>
  match project x,children more with Some s,Some ss=>Some (s::ss) | _,_=>None end end.
Definition tokens := map (fun k=>Grammar.Tok k 0 0).
Definition check raw ids recorded ops :=
  match L.parse raw with None=>None | Some b=>
    match S.select ClefProductions.rules (tokens ids) ClefProductions.implementationFile recorded ops with
    | None=>None | Some(t,_)=>match project t with None=>None | Some shape=>
      if shape_dec shape (abstract (L.rhs b)) then Some (BindingArena.encode b) else None end end end.

(**md **An accepted certificate connects the indexed AST's local scope tree
to the actual recorded grammar choices.** The checked postorder and preorder
are traversals of the same selected grammar tree. The test observes local
let/value/continuation nesting; the non-binding expression payload is opaque
to this particular grammar projection. *)
Theorem checked raw ids recorded ops arena : check raw ids recorded ops=Some arena ->
  exists b t table, L.parse raw=Some b /\ BindingArena.decode arena=Some b /\
    project t=Some (abstract (L.rhs b)) /\ S.post t=ops /\
    Reductions.reductions ops=recorded /\
    ClefTree.tree ClefProductions.rules (tokens ids) ClefProductions.implementationFile (S.pre t)=Some table /\
    Normalize.derives ClefProductions.rules (tokens ids) ClefProductions.implementationFile 0 (length (tokens ids)).
Proof.
  unfold check. destruct (L.parse raw) as [b|] eqn:B;[|discriminate].
  destruct (S.select _ _ _ _ _) as [[t tab]|] eqn:E;[|discriminate].
  destruct (project t) as [p|] eqn:P;[|discriminate].
  destruct (shape_dec p (abstract (L.rhs b))) as [->|];[|discriminate].
  intro H;injection H as <-. pose proof (S.selected_orders _ _ _ _ _ _ _ E) as [A [C [D T]]].
  rewrite A in C. exists b,t,tab. repeat split;auto using BindingArena.decode_encode.
Qed.

Definition check_raw raw recorded ops :=
  match RawLayout.project raw with Some (ids,true,false)=>check raw ids recorded ops | _=>None end.
Theorem checked_raw raw recorded ops arena : check_raw raw recorded ops=Some arena ->
  exists ids b t, RawLayout.project raw=Some(ids,true,false) /\
    BindingArena.decode arena=Some b /\ L.parse raw=Some b /\
    S.post t=ops /\ Reductions.reductions ops=recorded /\ project t=Some (abstract (L.rhs b)) /\
    Normalize.derives ClefProductions.rules (tokens ids) ClefProductions.implementationFile 0 (length (tokens ids)).
Proof.
  unfold check_raw. destruct (RawLayout.project raw) as [[[ids ok] overflow]|] eqn:R;[|discriminate].
  destruct ok,overflow;try discriminate. intro C. apply checked in C as [b [t [tab [P [A [S [O [T [_ D]]]]]]]]].
  exists ids,b,t;auto 10.
Qed.
End SelectedScopes.

