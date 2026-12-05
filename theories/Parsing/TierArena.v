From ClefSpec.Parsing Require Import ChainArena.
From ClefSpec.Parsing Require Import Indexed Parallel Specialize ArithmeticBridge.
Import ListNotations Tiers.
Module TierArena.
Record block := Block { width:nat; rows:nat->arena }.
Definition correct b w := forall base saved,emit w base saved=
  (base+width b,rev (rows b base)++saved).
Definition leaf i := Block 1 (fun _=>[Operand i]).
Lemma leaf_ok i : correct (leaf i) (Tip i).
Proof. intros base saved;cbn;rewrite Nat.add_1_r;reflexivity. Qed.
Definition branch op l r := Block (width l+width r+1) (fun base=>
 let middle:=base+width l in rows l base++rows r middle++
 [Operator op (pred middle) (pred (middle+width r))]).
Lemma branch_ok op l r x y : correct l x -> correct r y ->
 correct (branch op l r) (Fork op x y).
Proof. intros L R base saved. cbn [emit];rewrite L,R.
 cbn [branch width rows]. rewrite !rev_app_distr. cbn [rev app].
 rewrite <- !app_assoc. f_equal;lia. Qed.

Definition part := (nat*block)%type.
Definition end_of start (p:part) := start + width (snd p)+1.
Fixpoint place (xs:list part) start := match xs with
 | []=>[] | p::ps=>(start,p)::place ps (end_of start p) end.
Definition lane (p:nat*part) := let '(base,(op,r)):=p in
 rows r base ++ [Operator op (pred base) (pred (base+width r))].
Fixpoint size_parts (xs:list part) := match xs with []=>0 | (_,b)::more=>width b+1+size_parts more end.
Definition left_block cuts h xs := Block (width h+size_parts xs) (fun base=>
 let middle:=base+width h in rows h base++Parallel.join cuts lane (place xs middle)).
Definition tree_step (l:tree) (p:nat*tree) := Fork (fst p) l (snd p).
Definition related (p:part) (q:nat*tree) := fst p=fst q /\ correct (snd p) (snd q).
Lemma left_tail ps qs : Forall2 related ps qs -> forall x base saved mid acc,
 emit x base saved=(mid,acc) ->
 emit (fold_left tree_step qs x) base saved=
 (mid+size_parts ps,rev(flat_map lane (place ps mid))++acc).
Proof.
 induction 1 as [|[op b] [id y] ps qs [O Y] H IH];intros x base saved mid acc E.
 - cbn. rewrite Nat.add_0_r;exact E.
 - cbn [fst snd] in O,Y;subst id. cbn [fold_left].
   specialize (IH (Fork op x y) base saved (end_of mid (op,b))
      (Operator op (pred mid) (pred (mid+width b))::rev (rows b mid)++acc)).
   assert (F:emit (Fork op x y) base saved =
     (end_of mid (op,b),Operator op (pred mid) (pred (mid+width b))::rev(rows b mid)++acc)).
   { cbn [emit];rewrite E,Y. unfold end_of;cbn [snd]. rewrite Nat.add_1_r;reflexivity. }
   change (tree_step x (op,y)) with (Fork op x y). rewrite (IH F). cbn [size_parts place flat_map lane].
   rewrite !rev_app_distr. cbn [rev app]. rewrite <- !app_assoc.
   unfold end_of;cbn [snd]. f_equal;lia.
Qed.
Lemma left_ok cuts h x ps qs : correct h x -> Forall2 related ps qs ->
 correct (left_block cuts h ps) (assemble Left x qs).
Proof. intros H P base saved. unfold assemble; fold tree_step.
 rewrite (left_tail _ _ P _ _ _ _ _ (H base saved)).
 cbn [left_block width rows];rewrite Parallel.join_exact,rev_app_distr,<-app_assoc. f_equal;lia. Qed.
Fixpoint right_block h (xs:list part) := match xs with []=>h
 | (op,b)::more=>branch op h (right_block b more) end.
Lemma right_ok ps qs : Forall2 related ps qs -> forall h x,correct h x ->
 correct (right_block h ps) (assemble Right x qs).
Proof. induction 1 as [|[op b] [id y] ps qs [O Y] H IH];intros h x X;cbn;auto.
 cbn [fst snd] in O,Y;subst;apply branch_ok;auto. Qed.
Definition sequence {A} (xs:list(option A)) := fold_right (fun p more=>
 match p,more with Some x,Some ys=>Some(x::ys)|_,_=>None end) (Some []) xs.
Definition make_parts (f:word->option block) (r:list (nat*word)) :=
 sequence (map (fun p=>option_map (pair (fst p)) (f (snd p))) r).
Fixpoint plan_with (atom:nat->block) cuts levels (s:word) : option block := match levels with
 | []=>option_map atom (ChainArena.operand_id s)
 | a::rest=>let '(h,r):=cut s in match plan_with atom cuts rest h, make_parts (plan_with atom cuts rest) r with
   | Some b,Some ps=>Some(match a with Left=>left_block cuts b ps|Right=>right_block b ps end)
   | _,_=>None end end.
Definition plan := plan_with leaf.
Fixpoint substitute (env:nat->tree) (t:tree) := match t with
 | Tip i => env i | Fork i l r => Fork i (substitute env l) (substitute env r) end.
Inductive agrees {A B} (R:A->B->Prop) : option A->option B->Prop :=
| neither : agrees R None None
| both a b : R a b -> agrees R (Some a) (Some b).
Definition substituted env b t := correct b (substitute env t).
Definition pair_sub env (p:nat*tree) := (fst p,substitute env (snd p)).
Lemma assemble_sub env a qs : forall x, substitute env (assemble a x qs)=
 assemble a (substitute env x) (map (pair_sub env) qs).
Proof. destruct a;induction qs as [|[o y] qs IH];intro x;cbn;auto.
 - apply (IH (Fork o x y)).
 - unfold assemble in IH. rewrite IH;reflexivity.
Qed.
Lemma parts_sub cuts levels atom env (IH:forall s,agrees (substituted env) (plan_with atom cuts levels s) (parser levels s)) r :
 agrees (fun ps qs=>Forall2 related ps (map (pair_sub env) qs)) (make_parts (plan_with atom cuts levels) r)
    (traverse (parser levels) r).
Proof. unfold make_parts;induction r as [|[op w] r IHt];cbn [sequence fold_right map traverse fst snd];[constructor;constructor|].
 unfold sequence in IHt. destruct (IH w),IHt;cbn;constructor. constructor;auto. split;auto.
Qed.
Lemma plan_with_ok cuts levels atom env : (forall i,correct (atom i) (env i)) ->
 forall s,agrees (substituted env) (plan_with atom cuts levels s) (parser levels s).
Proof. intro A;induction levels as [|a rest IH];intro s.
 - destruct s as [|[i|k i] [|v vs]];cbn;constructor;apply A.
 - cbn [plan_with parser];destruct (cut s) as [h r].
   destruct (IH h), (parts_sub cuts _ _ _ IH r);try constructor.
   unfold substituted in *;rewrite assemble_sub;destruct a;[apply left_ok|apply right_ok];assumption.
Qed.
Lemma plan_ok cuts levels s : agrees correct (plan cuts levels s) (parser levels s).
Proof. unfold plan. destruct (plan_with_ok cuts levels leaf Tip leaf_ok s);constructor.
 unfold substituted in H. assert (I:forall t,substitute Tip t=t) by (induction t;cbn;congruence).
 rewrite I in H;exact H. Qed.
Definition parse cuts levels s := option_map (fun b=>rows b 0) (plan cuts levels s).
Lemma root_rows b w : correct b w -> rows b 0=encode w.
Proof. intro H;unfold encode;rewrite (H 0 []);cbn [snd].
 rewrite app_nil_r,rev_append_rev,app_nil_r,rev_involutive;reflexivity. Qed.
Theorem parse_exact cuts levels s :
 parse cuts levels s=option_map encode (parser levels s).
Proof. unfold parse. destruct (plan_ok cuts levels s);cbn;auto. f_equal;apply root_rows;assumption. Qed.
(**md For every grammar tier declaration and token word, direct construction
returns exactly the arena of a grammar-selected derivation. *)
Theorem grammar_iff cuts levels s arena : parse cuts levels s=Some arena <->
 exists w, phrase levels s w /\ arena=encode w.
Proof. rewrite parse_exact. destruct (parser levels s) as [w|] eqn:E.
 - split;[intros [= <-];exists w;split;auto;apply parser_exact,E|].
   intros [v [V ->]];apply parser_exact in V;rewrite E in V;injection V as <-;reflexivity.
 - split;[discriminate|intros [v [V _]];apply parser_exact in V;congruence].
Qed.
Definition arithmetic_arena cuts ts := parse cuts [Left;Left] (ArithmeticBridge.tokenize 0 ts).
Theorem arithmetic_chart cuts ts arena : arithmetic_arena cuts ts=Some arena <->
 exists p w,symbol p=expr /\ first p=0 /\ last p=length ts /\
 In (p,w) (closure arithmetic ts) /\ arena=encode w.
Proof. unfold arithmetic_arena;rewrite parse_exact.
 fold (ArithmeticBridge.generated ts).
 rewrite ArithmeticBridge.generated_parse. apply indexed_chart_iff. Qed.
End TierArena.
