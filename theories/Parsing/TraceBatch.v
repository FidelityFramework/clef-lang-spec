From ClefSpec.Parsing Require Import ClefGrammar Parallel.
From Stdlib Require Import List Bool Arith Lia.
Import ListNotations.
Module TraceBatch.
Import Normalize.
Definition eq_atom (a b:atom) : {a=b}+{a<>b}.
Proof. decide equality; apply Nat.eq_dec. Defined.
Definition effect := (list atom * list atom)%type.
Fixpoint consume needs stack : option (list atom) :=
 match needs,stack with
 | [],_=>Some stack | _::_,[]=>None
 | a::xs,b::ys=>if eq_atom a b then consume xs ys else None end.
Definition apply_effect (e:option effect) stack :=
 match e with None=>None | Some (needs,push)=>
 option_map (app push) (consume needs stack) end.
Fixpoint cancel (supplied required:list atom) : option effect :=
 match supplied,required with
 | [],_=>Some (required,[]) | _,[]=>Some ([],supplied)
 | a::xs,b::ys=>if eq_atom b a then cancel xs ys else None end.
Definition compose (e f:option effect) : option effect :=
 match e,f with Some (p,s),Some (q,t)=>
   match cancel s q with Some (missing,leftover)=> Some (p++missing,t++leftover)
   | None=>None end | _,_=>None end.
Definition bind {A B} (v:option A) (f:A->option B) := match v with None=>None | Some x=>f x end.
Lemma consume_app a b s : consume (a++b) s=bind (consume a s) (consume b).
Proof. revert s. induction a as [|h r IH]; intros [|k s]; simpl; auto.
 destruct (eq_atom h k); simpl; auto. Qed.
Lemma cancellation supplied required tail :
 consume required (supplied++tail)=apply_effect (cancel supplied required) tail.
Proof.
 revert required. induction supplied as [|a xs IH]; intros [|b ys]; simpl; auto.
 - change (consume (b::ys) tail = option_map (app []) (consume (b::ys) tail)). destruct (consume (b::ys) tail); reflexivity.
 - destruct (eq_atom b a); simpl; auto.
Qed.
Lemma composition e f stack : apply_effect (compose e f) stack =
 bind (apply_effect e stack) (apply_effect f).
Proof.
 destruct e as [[p s]|], f as [[q t]|]; simpl; auto;
 try (destruct (consume p stack); reflexivity).
 unfold compose,apply_effect. destruct (cancel s q) as [[m l]|] eqn:C.
 - rewrite consume_app. destruct (consume p stack) as [tail|]; simpl; auto.
   rewrite cancellation,C. unfold apply_effect; simpl. destruct (consume m tail); simpl; try reflexivity; rewrite app_assoc; reflexivity.
 - destruct (consume p stack) as [tail|]; simpl; auto. rewrite cancellation,C. reflexivity.
Qed.
Definition identity : option effect := Some ([],[]).
Definition action := (atom * list atom)%type.
Definition single (a:action) : option effect := Some ([fst a],snd a).
Definition summarize ops := fold_right (fun a tail=>compose (single a) tail) identity ops.
Definition merge xs := fold_right compose identity xs.
Lemma summarize_app xs ys stack : apply_effect (summarize (xs++ys)) stack =
 bind (apply_effect (summarize xs) stack) (apply_effect (summarize ys)).
Proof. revert stack. induction xs; intro s; [reflexivity|]. change (apply_effect (compose (single a) (summarize (xs++ys))) s = bind (apply_effect (compose (single a) (summarize xs)) s) (apply_effect (summarize ys))). rewrite !composition.
 destruct (apply_effect (single a) s); simpl; auto. Qed.
Lemma chunks_exact chunks stack : apply_effect (merge (map summarize chunks)) stack =
 apply_effect (summarize (concat chunks)) stack.
Proof. revert stack. induction chunks; intro s; simpl; auto. rewrite composition,summarize_app.
 destruct (apply_effect (summarize a) s); simpl; auto. Qed.
Definition batch cuts ops :=
 let width:=Nat.div (length ops+cuts) (S cuts) in
 merge (Parallel.ordered_map summarize (Parallel.split cuts width ops)).
Lemma batch_exact cuts ops s : apply_effect (batch cuts ops) s=apply_effect (summarize ops) s.
Proof. unfold batch,Parallel.ordered_map. rewrite chunks_exact,Parallel.split_exact. auto. Qed.
Fixpoint decode (g:grammar) (ts:list token) (steps:list (option nat)) : option (list action) :=
 match steps with
 | []=>match ts with []=>Some [] | _=>None end
 | None::more=>match ts with []=>None | t::rest=>
     option_map (cons (Terminal (kind t),[])) (decode g rest more) end
 | Some id::more=>match nth_error g id with None=>None | Some (a,r)=>
     option_map (cons (Nonterminal a,r)) (decode g ts more) end end.
Definition checked cuts g ts a steps :=
 match decode g ts steps with
 | None => false
 | Some acts => match apply_effect (batch cuts acts) [Nonterminal a] with Some []=>true | _=>false end
 end.
Definition finish (stack:option (list atom)) := match stack with Some []=>true | _=>false end.
Lemma one a rhs acts stack : apply_effect (summarize ((a,rhs)::acts)) stack =
 match stack with []=>None | b::rest=>if eq_atom a b then apply_effect (summarize acts) (rhs++rest) else None end.
Proof. change (summarize ((a,rhs)::acts)) with (compose (single (a,rhs)) (summarize acts)). rewrite composition. destruct stack; simpl; auto.
 destruct (eq_atom a a0); reflexivity. Qed.
Definition outcome g ts steps stack :=
 match decode g ts steps with Some ops=>finish (apply_effect (summarize ops) stack) | None=>false end.
Lemma skip_lookup {A} (ts:list A) i : nth_error ts i = hd_error (skipn i ts).
Proof. revert i. induction ts; intros [|i]; simpl; auto. Qed.
Lemma skip_tail {A} (ts:list A) i : skipn (S i) ts = tl (skipn i ts).
Proof. revert ts. induction i; intros [|h ts]; try reflexivity. exact (IHi ts). Qed.
Local Opaque eq_atom.
Ltac solve_match := repeat match goal with
 | |- context [if eq_atom ?a ?b then _ else _] => destruct (eq_atom a b) as [Heq|Hneq]; try discriminate
 | |- context [Nat.eqb ?a ?b] => destruct (Nat.eqb_spec a b)
 end; simpl in *; try congruence; try reflexivity; auto.
Lemma replay_equiv g ts steps : forall stack i, i<=length ts ->
 outcome g (skipn i ts) steps stack = ClefGrammar.replay g ts steps stack i.
Proof.
 induction steps as [|[n|] more IH]; intros stack i B.
 - unfold outcome; simpl. pose proof (length_skipn i ts) as L.
   destruct (skipn i ts) as [|t xs]; destruct stack; simpl in *; auto.
   + symmetry. apply Nat.eqb_eq; lia.
   + symmetry. apply Nat.eqb_neq; lia.
 - unfold outcome at 1. cbn [decode]. destruct (nth_error g n) as [[b rhs]|] eqn:E.
   + specialize (IH (rhs++tl stack) i B). unfold outcome in IH.
     destruct (decode g (skipn i ts) more) as [ops|] eqn:D;
       destruct stack as [|[k|a] tail]; cbn [ClefGrammar.replay option_map]; try rewrite E; auto;
       try rewrite one; simpl; auto.
     all: solve_match.
   + destruct stack as [|[k|a] tail]; simpl; rewrite ?E; auto.
 - unfold outcome at 1. cbn [decode].
   pose proof (skip_tail ts i) as T. pose proof (length_skipn i ts) as L.
   destruct (skipn i ts) as [|t rest] eqn:E; cbn [tl] in T; simpl in L.
   + destruct stack as [|[k|a] tail]; simpl; rewrite ?skip_lookup,?E; auto.
   + specialize (IH (tl stack) (S i) ltac:(lia)). rewrite T in IH. unfold outcome in IH.
     destruct (decode g rest more) as [ops|] eqn:D;
       destruct stack as [|[k|a] tail]; cbn [ClefGrammar.replay option_map]; rewrite ?skip_lookup,?E;
       try rewrite one; simpl; auto.
     all: solve_match.
Qed.
(**md
**Checking independently summarized trace chunks agrees with serial replay.**

The split may cut through a nonterminal expansion. Each chunk describes the
prefix it consumes and the suffix it pushes onto the parse stack. *)
Theorem checked_exact cuts g ts a steps :
 checked cuts g ts a steps = ClefGrammar.accepts_trace g ts a steps.
Proof. unfold checked,ClefGrammar.accepts_trace. rewrite <- replay_equiv by lia.
 unfold outcome; cbn [skipn]. destruct (decode g ts steps); auto. rewrite batch_exact. reflexivity. Qed.
End TraceBatch.
