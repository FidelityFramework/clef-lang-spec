From ClefSpec.Parsing Require Import TierArena Groups Specialize Indexed.
Import ListNotations Tiers TierArena.
Module GroupArena.
Inductive slot (A:Type) := value (x:A) | mark (level pos:nat).
Arguments value {A}. Arguments mark {A}.
Fixpoint tokens {A} (xs:list (slot A)) i := match xs with
 | []=>[] | x::more=>(match x with value _=>Value i | mark l k=>Op l k end)::tokens more (S i) end.
Definition fetch {A} default (xs:list(slot A)) i :=
 match nth_error xs i with Some(value x)=>x | _=>default end.
Definition compile cuts levels xs :=
 plan_with (fetch (leaf 0) xs) cuts levels (tokens xs 0).
Definition meaning levels xs := option_map (substitute (fetch (Tip 0) xs)) (parser levels (tokens xs 0)).
Inductive slot_ok : slot block->slot tree->Prop :=
| val_ok b t : correct b t->slot_ok (value b) (value t)
| mark_ok l k : slot_ok (mark l k) (mark l k).
Lemma tokens_ok xs ys : Forall2 slot_ok xs ys->forall i,tokens xs i=tokens ys i.
Proof. induction 1;intro i;cbn;auto. destruct H;rewrite IHForall2;reflexivity. Qed.
Lemma fetch_ok xs ys : Forall2 slot_ok xs ys->forall i, correct (fetch (leaf 0) xs i) (fetch (Tip 0) ys i).
Proof. induction 1;intros [|i];unfold fetch in *;cbn;auto using leaf_ok.
 destruct H;cbn;auto using leaf_ok. Qed.
Lemma compile_ok cuts levels xs ys : Forall2 slot_ok xs ys ->
 agrees correct (compile cuts levels xs) (meaning levels ys).
Proof. intro A;unfold compile,meaning. rewrite (tokens_ok _ _ A).
 destruct (plan_with_ok cuts levels _ _ (fetch_ok _ _ A) (tokens ys 0));cbn;constructor;assumption. Qed.
Fixpoint collect {A} (atom:nat->A) (group:nat->nat->A->A) (reduce:list(slot A)->option A)
  (s:Groups.sequence lexeme) : option (list(slot A)) := match s with
 | Groups.Empty => Some []
 | Groups.Snoc p t => option_map (cons (match t with Value i=>value (atom i) | Op l k=>mark l k end))
     (collect atom group reduce p)
 | Groups.Bracket p l inner r => match collect atom group reduce p, collect atom group reduce inner with
   | Some before,Some inside=>option_map (fun x=>value (group l r x)::before) (reduce (rev inside))
   | _,_=>None end end.
Definition bracket l r b:=branch l b (leaf r).
Definition bracket_tree l r t:=Fork l t (Tip r).
Definition parse_groups cuts levels s :=
 match collect leaf bracket (compile cuts levels) s with Some xs=>compile cuts levels (rev xs) | None=>None end.
Definition tree_groups levels s :=
 match collect Tip bracket_tree (meaning levels) s with Some xs=>meaning levels (rev xs) | None=>None end.
Lemma reverse_slots xs ys : Forall2 slot_ok xs ys->Forall2 slot_ok (rev xs) (rev ys).
Proof. induction 1;cbn;[constructor|apply Forall2_app;auto;constructor;auto;constructor]. Qed.
Lemma collect_ok cuts levels s : agrees (Forall2 slot_ok)
 (collect leaf bracket (compile cuts levels) s) (collect Tip bracket_tree (meaning levels) s).
Proof. induction s as [|p IH t|p IH l s IS r];cbn [collect].
 - constructor;constructor.
 - destruct IH;cbn;constructor;constructor;auto. destruct t;constructor;apply leaf_ok.
 - destruct IH,IS;try apply neither.
   match goal with H:Forall2 slot_ok ?xs ?ys |- context[rev ?xs] =>
    destruct (compile_ok cuts levels _ _ (reverse_slots _ _ H)) end;cbn;constructor.
   constructor;auto. constructor;apply branch_ok;auto using leaf_ok.
Qed.
Definition parse cuts levels events :=
 match Groups.run events [] Groups.Empty with
 | Some s=>option_map (fun b=>rows b 0) (parse_groups cuts levels s) | None=>None end.
(**md A parenthesized region fills an operand slot of the enclosing tier
plan. Its opening and closing token ordinals survive in the indexed arena.
The opening row points to the expression root and closing delimiter leaf. *)
Lemma grouped_ok cuts levels s : agrees correct (parse_groups cuts levels s) (tree_groups levels s).
Proof. unfold parse_groups,tree_groups. destruct (collect_ok cuts levels s);[constructor|].
 apply compile_ok,reverse_slots,H. Qed.
Theorem parse_exact cuts levels events a : parse cuts levels events=Some a <->
 exists s w,Groups.emit s=events /\ tree_groups levels s=Some w /\ a=encode w.
Proof. unfold parse. split.
 - destruct (Groups.run events [] Groups.Empty) as [s|] eqn:G;try discriminate.
   pose proof (grouped_ok cuts levels s) as A. destruct (tree_groups levels s) as [w|] eqn:T;
     inversion A;subst;cbn;try discriminate. intros [= <-].
   exists s,w;split;[apply Groups.grouping_exact,G|]. split;auto using root_rows.
 - intros [s [w [G [T ->]]]];apply Groups.grouping_exact in G;rewrite G.
   pose proof (grouped_ok cuts levels s) as A;rewrite T in A;inversion A;subst;cbn.
   f_equal;apply root_rows;assumption.
Qed.
End GroupArena.
