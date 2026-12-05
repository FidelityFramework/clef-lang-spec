From ClefSpec.Parsing Require Export ClefGrammar.
Import ListNotations Normalize.
Module Reductions.
Definition stack := list (atom*nat).
Definition same (a b:atom) := match a,b with Terminal x,Terminal y | Nonterminal x,Nonterminal y => x=?y
                                         | _,_ => false end.
Lemma same_ok a b : same a b=true -> a=b.
Proof. destruct a,b; simpl;try discriminate;intros H;apply Nat.eqb_eq in H;congruence. Qed.
Fixpoint pop (rhs:list atom) (s:stack) pos :=
  match rhs with [] => Some (s,pos) | h::t => match s with (a,i)::rest =>
    if same a h then pop t rest i else None | _ => None end end.
Definition atom_at g ts a i j := match a with
  | Terminal k => exists t, j=S i /\ nth_error ts i=Some t /\ kind t=k
  | Nonterminal n => derives g ts n i j end.
Inductive valid g ts : stack -> nat -> Prop :=
| initial : valid g ts [] 0
| pushed s i j a : valid g ts s i -> atom_at g ts a i j -> valid g ts ((a,i)::s) j.
Lemma prepend g ts a i j rest k :
  atom_at g ts a i j -> phrase g ts rest j k -> phrase g ts (a::rest) i k.
Proof.
  destruct a; simpl; intros H R; [destruct H as [t [-> [N K]]];eapply terminal_cons|eapply nonterminal_cons]; eauto.
Qed.
Lemma popped g ts rhs : forall s pos remaining start tail endpos,
  valid g ts s pos -> pop rhs s pos=Some (remaining,start) ->
  phrase g ts tail pos endpos ->
  valid g ts remaining start /\ phrase g ts (rev rhs++tail) start endpos.
Proof.
  induction rhs as [|a xs IH];intros * V P T.
  - cbn in P;inversion P;subst;auto.
  - destruct s as [|[b i] s];simpl in P;try discriminate.
    destruct (same b a) eqn:E;try discriminate. apply same_ok in E;subst b.
    inversion V;subst. specialize (IH _ _ _ _ (a::tail) _ ltac:(eassumption) P ltac:(eapply prepend;eauto)).
    simpl. rewrite <-app_assoc. exact IH.
Qed.
(** A scan is None. Some n fires the production at grammar index n. *)
Fixpoint replay g ts (ops:list (option nat)) (s:stack) pos :=
  match ops with
  | [] => match s with [(Nonterminal a,0)] => if pos=?length ts then Some a else None | _=>None end
  | None::more => match nth_error ts pos with
    | Some t => replay g ts more ((Terminal (kind t),pos)::s) (S pos) | None=>None end
  | Some n::more => match nth_error g n with
    | Some (a,rhs) => match pop (rev rhs) s pos with
      | Some (r,i) => replay g ts more ((Nonterminal a,i)::r) pos | None=>None end
    | None=>None end end.
Lemma replay_sound g ts ops : forall s pos a,
  valid g ts s pos -> pos<=length ts -> replay g ts ops s pos=Some a -> derives g ts a 0 (length ts).
Proof.
  induction ops as [|[n|] ops IH];intros * V L H.
  - destruct s as [|[[k|b] [|i]] [|x xs]]; cbn in H; try discriminate.
    destruct (pos=?length ts) eqn:E;try discriminate. inversion H;subst.
    apply Nat.eqb_eq in E;subst. inversion V;subst;assumption.
  - cbn in H. destruct (nth_error g n) as [[b rhs]|] eqn:N;try discriminate.
    destruct (pop (rev rhs) s pos) as [[r i]|] eqn:P;try discriminate.
    pose proof (popped g ts (rev rhs) _ _ _ _ [] pos V P (empty_phrase _ _ _ L)) as [W D].
    rewrite rev_involutive,app_nil_r in D. eapply IH; [econstructor;[exact W|]|exact L|exact H].
    cbn. eapply rule_use; [eapply nth_error_In;eauto|exact D].
  - cbn in H. destruct (nth_error ts pos) eqn:N;try discriminate.
    assert (B:pos<length ts) by (apply nth_error_Some;congruence).
    eapply (IH _ (S pos));[|lia|exact H]. constructor;[exact V|cbn;eauto].
Qed.
Definition reductions := fold_right (fun (op:option nat) acc =>
  match op with Some n=>n::acc | None=>acc end) [].
Definition check g ts entry recorded ops :=
  if list_eq_dec Nat.eq_dec (reductions ops) recorded then
    match replay g ts ops [] 0 with Some a=>a=?entry|None=>false end else false.
(**md **A checked run has exactly the supplied reduction order and derives
the entry symbol over the entire stream.** The producer may infer shifts.
Every shift consumes the next actual terminal and every reduction checks its
whole RHS against the stack. The compiler supplies the reduction choices. *)
Theorem checked g ts entry recorded ops : check g ts entry recorded ops=true ->
  reductions ops=recorded /\ derives g ts entry 0 (length ts).
Proof. unfold check. destruct (list_eq_dec _ _ _);try discriminate.
  destruct (replay g ts ops [] 0) eqn:E;try discriminate. intros H;apply Nat.eqb_eq in H;subst.
  split;auto. eapply replay_sound;[constructor|lia|exact E].
Qed.
End Reductions.

