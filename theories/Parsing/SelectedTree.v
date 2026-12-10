From ClefSpec.Parsing Require Export Reductions ClefTree.
Import ListNotations.
Module SelectedTree.
Inductive node := Leaf | Branch (id:nat) (children:kids)
with kids := Nil | Cons (x:node) (more:kids).
Fixpoint post (t:node) := match t with Leaf => [None] | Branch n k => post_kids k++[Some n] end
with post_kids (k:kids) := match k with Nil => [] | Cons x more => post x++post_kids more end.
Fixpoint pre (t:node) := match t with Leaf => [None] | Branch n k => Some n::pre_kids k end
with pre_kids (k:kids) := match k with Nil => [] | Cons x more => pre x++pre_kids more end.
Fixpoint pop n (stack:list node) (out:kids) :=
  match n with 0 => Some (stack,out) | S m => match stack with
  | [] => None | t::ts => pop m ts (Cons t out) end end.
Fixpoint previous stack : list (option nat) := match stack with
  | [] => [] | x::xs => previous xs ++ post x end.
Lemma pop_exact n : forall stack out rest children, pop n stack out=Some (rest,children) ->
  previous stack ++ post_kids out=previous rest ++ post_kids children.
Proof.
  induction n; intros * H; [injection H as <- <-;auto|].
  destruct stack; try discriminate. cbn [pop] in H. cbn [previous]. rewrite <- app_assoc.
  eapply IHn in H. exact H.
Qed.
Fixpoint build (g:Normalize.grammar) ops stack :=
  match ops with
  | [] => match stack with [x]=>Some x | _=>None end
  | None::more => build g more (Leaf::stack)
  | Some n::more => match nth_error g n with None=>None | Some (_,rhs) =>
     match pop (length rhs) stack Nil with None=>None | Some (rest,children) =>
       build g more (Branch n children::rest) end end end.
Lemma build_exact g ops : forall stack t, build g ops stack=Some t -> post t=previous stack++ops.
Proof.
  induction ops as [|[n|] ops IH];intros * H.
  - destruct stack as [|x [|y ys]];try discriminate. injection H as <-.
    cbn. rewrite app_nil_r. reflexivity.
  - cbn in H. destruct (nth_error g n) as [[a rhs]|]; try discriminate.
    destruct (pop (length rhs) stack Nil) as [[rest k]|] eqn:P;try discriminate.
    apply IH in H. rewrite H. cbn [previous post].
    apply pop_exact in P. cbn [post_kids] in P. rewrite app_nil_r in P.
    rewrite app_assoc,<- P,<-app_assoc. reflexivity.
  - apply IH in H. rewrite H. cbn [previous post]. rewrite <-app_assoc. reflexivity.
Qed.
Definition select g ts entry recorded ops :=
  if Reductions.check g ts entry recorded ops then
    match build g ops [] with Some t =>
      match ClefTree.tree g ts entry (pre t) with
      | Some table => Some (t,table) | None=>None end | None=>None end else None.
(**md **The returned preorder table and compiler reductions are traversals of
one tree.** The shift/reduce certificate checks the entry and the entire
token stream. The table builder then checks the preorder of that same tree. *)
Theorem selected_orders g ts entry recorded ops t table :
  select g ts entry recorded ops=Some (t,table) ->
  post t=ops /\ Reductions.reductions (post t)=recorded /\
  Normalize.derives g ts entry 0 (length ts) /\ ClefTree.tree g ts entry (pre t)=Some table.
Proof.
  unfold select. destruct (Reductions.check _ _ _ _ _) eqn:C;try discriminate.
  destruct (build g ops []) eqn:B;try discriminate.
  destruct (ClefTree.tree _ _ _ _) eqn:T;try discriminate. intros [= <- <-].
  apply build_exact in B; cbn in B. rewrite B. apply Reductions.checked in C; tauto.
Qed.
End SelectedTree.
