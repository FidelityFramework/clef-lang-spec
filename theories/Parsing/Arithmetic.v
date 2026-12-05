From ClefSpec.Parsing Require Export Closure.
Import ListNotations.

Definition expr := 0.
Definition term := 1.
Definition atom := 2.
Definition plus_rule := Rule expr expr 1 term Free.
Definition times_rule a := Rule a term 2 atom Free.
Definition arithmetic := Grammar [(0,expr); (0,term); (0,atom)]
  [plus_rule; times_rule expr; times_rule term].

(**md A pending operator stores its token index and completed left child. The
scanner retains at most one pending addition and one pending multiplication. *)
Definition pending := option (nat * tree).
Definition plug (p : pending) w :=
  match p with None => w | Some (i,l) => Fork i l w end.
Inductive state := Need (sum product : pending) | Have (sum : pending) (product : tree).
Definition advance i k s :=
  match k,s with
  | 0, Need a m => Some (Have a (plug m (Tip i)))
  | 1, Have a w => Some (Need (Some (i,plug a w)) None)
  | 2, Have a w => Some (Need a (Some (i,w)))
  | _,_ => None
  end.
Fixpoint scan i ts s :=
  match ts with
  | [] => Some s
  | t::rest => match advance i (kind t) s with
    | Some u => scan (S i) rest u | None => None end
  end.
Definition finish s := match s with Have a w => Some (plug a w) | _ => None end.
Definition parse ts :=
  match scan 0 ts (Need None None) with Some s => finish s | None => None end.

(**md An interval run relates the scanner states at its boundaries. Composition
at a grammar split does not assume a materialized chart. *)
Inductive run (ts : list token) : nat -> state -> nat -> state -> Prop :=
| idle i s : run ts i s i s
| tick i s t u j v : nth_error ts i = Some t -> advance i (kind t) s = Some u ->
    run ts (S i) u j v -> run ts i s j v.
Lemma sequence ts i s j u k v : run ts i s j u -> run ts j u k v -> run ts i s k v.
Proof. induction 1; eauto using run. Qed.

Definition behavior ts p w :=
  let segment := fun s u => run ts (first p) s (last p) u in
  (symbol p = expr -> exists a r, segment (Need None None) (Have a r) /\ plug a r = w) /\
  (symbol p = term -> forall a, segment (Need a None) (Have a w)) /\
  (symbol p = atom -> forall a m, segment (Need a m) (Have a (plug m w))).

Theorem derivation_runs ts p w : derives arithmetic ts p w -> behavior ts p w.
Proof.
  induction 1 as [a i t E K|q l r x y t Q L IHl R IHr E K A B I P].
  - cbn in K. destruct K as [K|[K|[K|[]]]]; inversion K; subst;
    unfold behavior; cbn; repeat split; intros; try discriminate;
    try (exists None,(Tip i); split; [|reflexivity]);
    (eapply tick; [exact E|match goal with Hk : 0 = kind t |- _ => rewrite <- Hk end; reflexivity|constructor]).
  - destruct IHl as [LE [LT LA]], IHr as [RE [RT RA]].
    cbn in Q. destruct Q as [<-|[<-|[<-|[]]]]; unfold behavior; cbn in *;
    repeat split; intros; try discriminate.
    + destruct (LE A) as [a [u [D F]]].
      exists (Some (last l,x)),y. split; [|reflexivity].
      eapply sequence; [exact D|]. eapply tick; [exact E|rewrite K; simpl; rewrite F; reflexivity|].
      rewrite <- I. auto.
    + exists None,(Fork (last l) x y). split; [|reflexivity].
      eapply sequence; [apply LT; exact A|]. eapply tick; [exact E|rewrite K; reflexivity|].
      rewrite <- I. apply (RA B None (Some (last l,x))).
    + eapply sequence; [apply LT; exact A|]. eapply tick; [exact E|rewrite K; reflexivity|].
      rewrite <- I. apply (RA B _ (Some (last l,x))).
Qed.

Lemma run_scan ts i s j v : run ts i s j v -> j = length ts ->
  scan i (skipn i ts) s = Some v.
Proof.
  induction 1; intro J.
  - subst. rewrite skipn_all. reflexivity.
  - assert (T : skipn i ts = t :: skipn (S i) ts).
    { clear -H. revert ts H. induction i; intros [|h rest] E; simpl in *;
      try discriminate; [congruence|eauto]. }
    rewrite T. simpl. rewrite H0. auto.
Qed.

Definition root ts w := exists p, symbol p = expr /\ first p = 0 /\
  last p = length ts /\ derives arithmetic ts p w.
Theorem parse_complete ts w : root ts w -> parse ts = Some w.
Proof.
  intros [p [A [I [J D]]]]. destruct (derivation_runs _ _ _ D) as [E _].
  destruct (E A) as [a [r [R F]]]. apply run_scan in R; auto.
  unfold parse. rewrite I in R. simpl in R. rewrite R. simpl. congruence.
Qed.
(**md
**Arithmetic has at most one whole-input tree.**
*)
Corollary root_unique ts x y : root ts x -> root ts y -> x=y.
Proof. intros X Y. apply parse_complete in X,Y. congruence. Qed.
