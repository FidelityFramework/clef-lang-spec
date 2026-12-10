From ClefSpec.Parsing Require Export SelectedTree.
Import ListNotations Normalize.
Module ReductionTree.
Module S := SelectedTree.

Inductive licensed (g:grammar) : atom -> S.node -> Prop :=
| terminal k : licensed g (Terminal k) S.Leaf
| branch id a rhs kids : nth_error g id=Some(a,rhs) -> children g rhs kids ->
    licensed g (Nonterminal a) (S.Branch id kids)
with children (g:grammar) : list atom -> S.kids -> Prop :=
| empty : children g [] S.Nil
| child a rhs x xs : licensed g a x -> children g rhs xs -> children g (a::rhs) (S.Cons x xs).
Scheme licensed_ind' := Induction for licensed Sort Prop with children_ind' := Induction for children Sort Prop.
Combined Scheme mutual from licensed_ind',children_ind'.

Definition stack := list (nat*S.node).
Fixpoint take rhs (s:stack) k := match rhs with
  | []=>Some(s,k)
  | Terminal _::rest=>take rest s (S.Cons S.Leaf k)
  | Nonterminal n::rest=>match s with (a,x)::xs=>if n=?a then take rest xs (S.Cons x k) else None
                                      | []=>None end end.
Definition one g id s := match nth_error g id with Some(a,rhs)=>
  match take (rev rhs) s S.Nil with Some(rest,k)=>Some((a,S.Branch id k)::rest) | None=>None end
  | None=>None end.
Fixpoint run g ids s := match ids with []=>Some s | id::xs=>
  match one g id s with Some s'=>run g xs s' | None=>None end end.
Definition recover g entry ids := match run g ids [] with Some [(a,t)]=>if a=?entry then Some t else None | _=>None end.
Fixpoint codes t := match t with S.Leaf=>[] | S.Branch n k=>kid_codes k++[n] end
with kid_codes k := match k with S.Nil=>[] | S.Cons t xs=>codes t++kid_codes xs end.
Definition push a t (s:stack) := match a with Nonterminal n=>(n,t)::s | Terminal _=>s end.
Fixpoint push_kids rhs k s := match rhs,k with a::r,S.Cons x xs=>push_kids r xs (push a x s) | _,_=>s end.
Fixpoint append_kids k suffix := match k with S.Nil=>suffix | S.Cons x xs=>S.Cons x (append_kids xs suffix) end.
Lemma take_app xs ys s k : take (xs++ys) s k=match take xs s k with Some(rest,args)=>take ys rest args|None=>None end.
Proof. revert s k;induction xs as [|[a|a] xs IH];intros s k;cbn;auto.
 destruct s as [|[b x] more];[reflexivity|]. destruct (a=?b);auto. Qed.
Lemma append_nil k : append_kids k S.Nil=k.
Proof. induction k;cbn;congruence. Qed.
Lemma take_pushed g rhs k : children g rhs k -> forall s suffix,
  take (rev rhs) (push_kids rhs k s) suffix=Some(s,append_kids k suffix).
Proof.
  induction 1;intros;[reflexivity|]. cbn [rev push_kids append_kids].
  rewrite take_app,IHchildren. destruct H;cbn;[reflexivity|rewrite Nat.eqb_refl;reflexivity].
Qed.
Lemma run_app g xs ys s : run g (xs++ys) s=match run g xs s with Some t=>run g ys t|None=>None end.
Proof. revert s;induction xs;intro;cbn;auto. destruct (one g a s);auto. Qed.
Lemma run_codes g :
  (forall a t, licensed g a t -> forall s,run g (codes t) s=Some(push a t s)) /\
  (forall rhs k,children g rhs k -> forall s,run g (kid_codes k) s=Some(push_kids rhs k s)).
Proof.
  apply mutual.
  - reflexivity.
  - intros id a rhs k R C IH s. cbn [codes];rewrite run_app,IH. cbn [run]. unfold one.
    rewrite R,(take_pushed _ _ _ C),append_nil. reflexivity.
  - reflexivity.
  - intros a rhs x xs X IH K KH s. cbn [kid_codes push_kids]. rewrite run_app,IH,KH;reflexivity.
Qed.
Theorem complete g entry t : licensed g (Nonterminal entry) t -> recover g entry (codes t)=Some t.
Proof. intro L. unfold recover;rewrite (proj1 (run_codes g) _ _ L);cbn [push];rewrite Nat.eqb_refl;reflexivity. Qed.

Definition valid g (s:stack) := Forall (fun '(n,x)=>licensed g (Nonterminal n) x) s.
Fixpoint history (s:stack) := match s with []=>[] | (_,x)::rest=>history rest++codes x end.
Lemma take_sound g xs : forall s k rest children_out suffix,
  valid g s -> children g suffix k -> take xs s k=Some(rest,children_out) ->
  valid g rest /\ children g (rev xs++suffix) children_out /\
  history s++kid_codes k=history rest++kid_codes children_out.
Proof.
  induction xs as [|[a|a] xs IH]; intros s k rest args suffix V K T.
  - injection T as <- <-;auto.
  - cbn [take] in T. specialize (IH _ _ _ _ (Terminal a::suffix) V (child _ _ _ _ _ (terminal _ _) K) T).
    cbn [rev]. rewrite <-app_assoc. exact IH.
  - destruct s as [|[b t] more];[discriminate|]. cbn [take] in T.
    destruct (a=?b) eqn:B;[|discriminate]. apply Nat.eqb_eq in B;subst b.
    inversion V as [|z zs Hd Tl];subst. specialize (IH _ _ _ _ (Nonterminal a::suffix) Tl (child _ _ _ _ _ Hd K) T).
    cbn [rev history];rewrite <- !app_assoc. exact IH.
Qed.
Lemma run_sound g xs : forall s t,valid g s -> run g xs s=Some t ->
  valid g t /\ history t=history s++xs.
Proof.
  induction xs as [|id xs IH];intros s t V R;[injection R as <-;rewrite app_nil_r;auto|].
  cbn [run] in R. unfold one in R. destruct (nth_error g id) as [[a rhs]|] eqn:N;try discriminate.
  destruct (take (rev rhs) s S.Nil) as [[rest kids]|] eqn:T;try discriminate.
  pose proof (take_sound _ _ _ _ _ _ [] V (empty g) T) as [W [K P]].
  rewrite rev_involutive,app_nil_r in K. cbn [kid_codes] in P; rewrite app_nil_r in P.
  destruct (IH ((a,S.Branch id kids)::rest) t ltac:(constructor;[exact (branch _ _ _ _ _ N K)|exact W]) R) as [Q E].
  split;auto. rewrite E,P. cbn [history codes]. rewrite <- !app_assoc;reflexivity.
Qed.
(**md **Every licensed production-labelled tree is uniquely determined by
its postorder production IDs and its entry symbol.** The grammar supplies
terminal slots even for mixed, empty and recursive productions. *)
Theorem exact g entry ids t : recover g entry ids=Some t <->
  licensed g (Nonterminal entry) t /\ codes t=ids.
Proof.
  split;[|intros [H <-];apply complete,H]. unfold recover.
  destruct (run g ids []) as [[|[n x] [|y ys]]|] eqn:R;try discriminate.
  destruct (n=?entry) eqn:E;try discriminate. apply Nat.eqb_eq in E;subst n. intros [= <-].
  destruct (run_sound _ _ _ _ (Forall_nil _) R) as [V C]. inversion V;subst;auto.
Qed.
Corollary unique g entry t u : licensed g (Nonterminal entry) t -> licensed g (Nonterminal entry) u ->
  codes t=codes u -> t=u.
Proof. intros T U E. pose proof (complete _ _ _ T);pose proof (complete _ _ _ U);congruence. Qed.
End ReductionTree.
