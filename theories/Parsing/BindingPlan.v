From ClefSpec.Parsing Require Import ActionYield ReductionTree SelectedActions BindingArena BindingAst BlockLayout.
From Stdlib Require Import List Arith.
Import ListNotations.
Module BindingPlan.
Module N := NestedExpressions.NestedExpressions.
Module L := LocalBindings.LocalBindings.
Import InfixActions.InfixActions.

(**md Each fragment records the nonterminal at the root of its expression.
The wrapper productions below come from the pinned Clef grammar. *)
Inductive category := atomic | application | minus | declaration | argument.
Definition wrap from target : option (list nat) := match from,target with
  | atomic,atomic | application,application | minus,minus | declaration,declaration | argument,argument => Some []
  | atomic,application => Some [784] | atomic,minus => Some [784;782]
  | atomic,declaration => Some [784;782;722] | atomic,argument => Some [786]
  | application,minus => Some [782] | application,declaration => Some [782;722]
  | minus,declaration => Some [722] | _,_ => None end.
Definition emit from target ids := option_map (app ids) (wrap from target).
Definition numeric id := [id;482;819;808].
Definition binary_id op := match op with Plus=>708 | Minus=>710 | Times=>712 | Divide=>714 end.
Fixpoint term (t:N.term) (target:category) : option (list nat) :=
  match t with
  | N.Atom (Name _) _ _ => emit atomic target [1111;1157;801]
  | N.Atom (Number (BindingAst.Constant s w _)) _ _ =>
    match SelectedActions.numeric_rule (ActionYield.numeric_kind s w) with
    | Some id=>emit atomic target (numeric id) | None=>None end
  | N.Atom _ _ _ => None
  | N.UserDecimal _ _ _ => emit atomic target (numeric 470)
  | N.Paren _ x _ => match term x declaration with Some inner =>
      emit atomic target (inner++[601;597;853;1227]++repeat 1226 6++[843;820;808]) | None=>None end
  | N.Infix op _ l r => match term l declaration,term r declaration with
    | Some a,Some b =>emit declaration target (a++b++[binary_id op]) | _,_=>None end
  | N.Prefix op col x =>
    match target with
    | argument => if S col =? ActionYield.first x then
        option_map (fun ids=>ids++[785]) (term x atomic) else None
    | _ => let id := if S col =? ActionYield.first x then 772 else
                      match op with Minus=>770 | _=>771 end in
      match term x minus with Some a=>emit minus target (a++[id]) | None=>None end end
  | N.App f x =>
    let tight := match x with N.Paren c _ _=>ActionYield.ends_in_name f && (N.stop f=?c) | _=>false end in
    let '(fn,arg,result,id) := if tight then (atomic,atomic,atomic,791) else (application,argument,application,783) in
    match term f fn, term x arg with
    | Some a,Some b=>emit result target (a++b++[id]) | _,_=>None end
  end.
Definition binding_start := [1186;168;1188;1190;1111;1152;259;540;526;501;484;952].
Definition binding_end := [601;597;450;448;1230]++repeat 1229 6++[445;442;440;439;437;419;412].
Definition bind ids := binding_start++ids++binding_end.
Fixpoint expression e := match e with
  | L.Value _ _ x=>term x declaration
  | L.Local _ v b=>match expression v,expression b with
    | Some value,Some body=>Some (bind value++body++[601;597;588;614]) | _,_=>None end end.
Definition file ids := [168;262]++bind ids++[142;139;136;131;126;125;121;115;112].
Definition choices raw := match L.parse raw with Some b=>option_map file (expression (L.rhs b)) | None=>None end.
Definition parse raw := match choices raw with Some ids=>ActionYield.compact raw ids | None=>None end.

(**md A successful generated plan uses only raw bytes. Its indexed result
decodes to the source parser's binding and to the actions of a licensed
whole-file derivation with precisely the generated production choices. *)
Theorem checked raw arena : parse raw=Some arena ->
  exists ids b t,choices raw=Some ids /\ L.parse raw=Some b /\ BindingArena.decode arena=Some b /\
  ReductionTree.licensed ClefProductions.rules (Normalize.Nonterminal ClefProductions.implementationFile) t /\
  ReductionTree.codes t=ids /\ SelectedActions.evaluates t (ActionYield.terminals b) (SelectedActions.Binding b) [] /\
  Normalize.derives ClefProductions.rules (SelectedActions.stream (ActionYield.terminals b))
    ClefProductions.implementationFile 0 (length (SelectedActions.stream (ActionYield.terminals b))).
Proof. unfold parse. destruct (choices raw) as [ids|] eqn:C;try discriminate.
  intro H. apply ActionYield.compact_checked in H as [b [t [P [D [G [I [E [_ R]]]]]]]].
  exists ids,b,t;auto 10. Qed.

(**md For arithmetic over variable names, generating a licensed whole-file
tree is total for every finite bracketing. This structural result does not
require a successful certificate check. The raw parser chooses precedence. *)
Inductive arithmetic : N.term -> Prop :=
| variable name lo hi : arithmetic (N.Atom (Name name) lo hi)
| operator op col l r : arithmetic l -> arithmetic r -> arithmetic (N.Infix op col l r).
Definition grammar := ClefProductions.rules.
Lemma arithmetic_block x : arithmetic x -> exists ids t,
  term x declaration=Some ids /\ (forall stack,
  ReductionTree.run grammar ids stack=Some ((81,t)::stack)) /\
  forall row tail, SelectedActions.interpret t (ActionYield.emit_term row x tail)=
    Some (SelectedActions.Expression (L.Value row (ActionYield.first x) x),tail).
Proof.
  induction 1 as [name lo hi|op col l r L [ls [a [TL [RL EL]]]] R [rs [b [TR [RR ER]]]]].
  - eexists;eexists;split;[reflexivity|]. split;reflexivity.
  - cbn [term];rewrite TL,TR. cbn [emit wrap option_map]. rewrite app_nil_r.
    exists (ls++rs++[binary_id op]). destruct op; (eexists;split;[reflexivity|];
      split;[intro stack;rewrite ReductionTree.run_app,RL,ReductionTree.run_app,RR;reflexivity|
      intros row tail;cbn [ActionYield.emit_term ActionYield.op_info SelectedActions.interpret SelectedActions.interpret_kids];
      rewrite EL;cbn [SelectedActions.interpret SelectedActions.interpret_kids];rewrite ER;
      cbn [binary_id SelectedActions.interpret_kids SelectedActions.action SelectedActions.binary SelectedActions.op
        ActionYield.physical SelectedActions.payload SelectedActions.line SelectedActions.col InfixActions.InfixActions.operator];
      rewrite ?Nat.eqb_refl;reflexivity]).
Qed.
Theorem arithmetic_file x : arithmetic x -> exists ids t,
  term x declaration=Some ids /\
  ReductionTree.licensed grammar (Normalize.Nonterminal ClefProductions.implementationFile) t /\
  ReductionTree.codes t=file ids /\
  forall h row, let b:=L.Binding h (L.Value row (ActionYield.first x) x) in
    SelectedActions.evaluates t (ActionYield.terminals b) (SelectedActions.Binding b) [].
Proof.
  intro X;destruct (arithmetic_block _ X) as [ids [sub [T [R E]]]].
  exists ids. assert (H:exists t,ReductionTree.recover grammar ClefProductions.implementationFile (file ids)=Some t /\
    forall h row, let b:=L.Binding h (L.Value row (ActionYield.first x) x) in
    SelectedActions.evaluates t (ActionYield.terminals b) (SelectedActions.Binding b) []).
  { unfold ReductionTree.recover,file,bind.
    set (start:=ReductionTree.run grammar ([168;262]++binding_start) []).
    replace ([168;262]++(binding_start++ids++binding_end)++[142;139;136;131;126;125;121;115;112])
       with (([168;262]++binding_start)++ids++(binding_end++[142;139;136;131;126;125;121;115;112]))
       by (rewrite <- !app_assoc;reflexivity).
    rewrite ReductionTree.run_app. fold start.
    let v := (eval vm_compute in start) in change start with v.
    cbn [option_rect]. rewrite ReductionTree.run_app,R. eexists;split;[reflexivity|].
    intros [name ln kw nc ec] row. apply (proj1 SelectedActions.interpret_exact).
    cbn [ActionYield.terminals ActionYield.open_binding ActionYield.emit L.header L.rhs
         SelectedActions.interpret SelectedActions.interpret_kids SelectedActions.action option_map].
    rewrite E. cbn [SelectedActions.interpret SelectedActions.interpret_kids ActionYield.close_binding
      BlockLayout.binding_end BlockLayout.block_end repeat map app SelectedActions.action option_map
      ActionYield.physical SelectedActions.line]. rewrite !Nat.eqb_refl;reflexivity. }
  destruct H as [t [H V]];apply ReductionTree.exact in H as [G I];exists t;auto 7.
Qed.
End BindingPlan.
