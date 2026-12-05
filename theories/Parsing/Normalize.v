From ClefSpec.Parsing Require Export Surface.
Import ListNotations.
Module Normalize.
Inductive atom := Terminal (k:nat) | Nonterminal (a:nat).
Definition grammar := list (nat * list atom).
Inductive derives (g:grammar) (ts:list token) : nat -> nat -> nat -> Prop :=
| rule_use a rhs i j : In (a,rhs) g -> phrase g ts rhs i j -> derives g ts a i j
with phrase (g:grammar) (ts:list token) : list atom -> nat -> nat -> Prop :=
| empty_phrase i : i <= length ts -> phrase g ts [] i i
| terminal_cons k rest i j t : nth_error ts i=Some t -> kind t=k ->
    phrase g ts rest (S i) j -> phrase g ts (Terminal k::rest) i j
| nonterminal_cons a rest i k j : derives g ts a i k -> phrase g ts rest k j ->
    phrase g ts (Nonterminal a::rest) i j.
Scheme derives_ind' := Induction for derives Sort Prop
with phrase_ind' := Induction for phrase Sort Prop.
Combined Scheme mutual from derives_ind',phrase_ind'.
Lemma bounds g ts :
  (forall a i j, derives g ts a i j -> i<=j /\ j<=length ts) /\
  (forall r i j, phrase g ts r i j -> i<=j /\ j<=length ts).
Proof. apply mutual; intros; lia. Qed.

Fixpoint suffixes (r:list atom) := r :: match r with [] => [] | _::rs => suffixes rs end.
Definition table (g:grammar) := flat_map (fun ar => suffixes (snd ar)) g.
Lemma listed g a r : In (a,r) g -> In r (table g).
Proof. intro H. apply in_flat_map. exists (a,r); split; auto. destruct r; simpl; auto. Qed.
Lemma next_suffix r a rs : In (a::rs) (suffixes r) -> In rs (suffixes r).
Proof. induction r; simpl; [intros [H|[]]; discriminate|].
  intros [H|H]; right; [inversion H; subst; destruct rs; simpl; auto|auto]. Qed.
Lemma tail_listed g a rs : In (a::rs) (table g) -> In rs (table g).
Proof. intro H. apply in_flat_map in H as [p [P H]]. apply in_flat_map.
  exists p; split; auto. eapply next_suffix; eauto. Qed.
Definition eq_rhs (x y:list atom) : {x=y}+{x<>y}.
Proof. repeat decide equality. Defined.
Fixpoint rank xs r := match xs with []=>0 | h::t=>if eq_rhs h r then 0 else S (rank t r) end.
Lemma rank_lookup xs r : In r xs -> nth_error xs (rank xs r)=Some r.
Proof. induction xs as [|h t IH]; [intros []|]. cbn. destruct (eq_rhs h r);
  simpl; intros [H|H]; subst; auto; congruence. Qed.
Definition original a := 3*a.
Definition literal k := 3*k+1.
Definition aux g r := 3 * rank (table g) r + 2.
Lemma aux_inj g r s : In r (table g) -> In s (table g) -> aux g r=aux g s -> r=s.
Proof. intros R S E. unfold aux in E. assert (H:rank (table g) r=rank (table g) s) by lia.
  pose proof (rank_lookup _ _ R). pose proof (rank_lookup _ _ S). congruence. Qed.
Definition child t := match t with Terminal k=>literal k | Nonterminal a=>original a end.
Definition lower g r := match r with
| []=>[Surface.Empty (aux g [])]
| t::rs=>Surface.Pair (aux g r) (child t) (aux g rs) ::
  match t with Terminal k=>[Surface.Lex (literal k) k] | _=>[] end end.
Definition compile (g:grammar) := map (fun ar => Surface.Unit (original (fst ar)) (aux g (snd ar))) g
  ++ flat_map (lower g) (table g).
Definition accepts g ts a i j := Surface.derives (compile g) ts (Surface.Span a i j).
Lemma lower_in g r q : In r (table g) -> In q (lower g r) -> In q (compile g).
Proof. intros R Q. apply in_or_app. right. apply in_flat_map. eauto. Qed.
Lemma pair g ts a b c i k j : In (Surface.Pair a b c) (compile g) ->
 i<=k -> k<=j -> j<=length ts -> accepts g ts b i k -> accepts g ts c k j -> accepts g ts a i j.
Proof. intros Q I K J L R. eapply (Surface.use _ _ _ _ Q (Surface.inst_pair _ _ _ _ _ _ _ I K J)).
 simpl. intros x [<-|[<-|[]]]; auto. Qed.
Lemma complete g ts :
 (forall a i j, derives g ts a i j -> accepts g ts (original a) i j) /\
 (forall r i j, phrase g ts r i j -> In r (table g) -> accepts g ts (aux g r) i j).
Proof.
 apply mutual.
 - intros a r i j Q D IH. pose proof (proj2 (bounds g ts) _ _ _ D) as [I J].
   assert (U:In (Surface.Unit (original a) (aux g r)) (compile g)).
   { apply in_or_app. left. apply in_map_iff. exists (a,r). auto. }
   eapply (Surface.use _ _ _ _ U (Surface.inst_unit _ _ _ _ _ I J)).
   simpl. intros x [<-|[]]. apply IH. eapply listed; eauto.
 - intros i I R. eapply (Surface.use _ _ _ _ (lower_in _ _ _ R (or_introl eq_refl)) (Surface.inst_empty _ _ _ I)).
   intros x [].
 - intros k rs i j t E K P IH R. pose proof (proj2 (bounds g ts) _ _ _ P) as [B J].
   apply (pair _ _ _ (literal k) (aux g rs) _ (S i) _); auto; try lia.
   + eapply lower_in; [exact R|simpl; auto].
   + eapply (Surface.use _ _ _ _ (lower_in _ _ _ R (or_intror (or_introl eq_refl))) (Surface.inst_lex _ _ _ _ _ E K)).
     intros x [].
   + apply IH. eapply tail_listed; eauto.
 - intros a rs i k j D L P IH R. pose proof (proj1 (bounds g ts) _ _ _ D).
   pose proof (proj2 (bounds g ts) _ _ _ P).
   apply (pair _ _ _ (original a) (aux g rs) _ k _); auto; try lia.
   + eapply lower_in; [exact R|simpl; auto].
   + apply IH. eapply tail_listed; eauto.
Qed.
Inductive meaning g ts i j : nat -> Prop :=
| original_meaning a : derives g ts a i j -> meaning g ts i j (original a)
| literal_meaning k t : nth_error ts i=Some t -> kind t=k -> j=S i -> meaning g ts i j (literal k)
| aux_meaning r : In r (table g) -> phrase g ts r i j -> meaning g ts i j (aux g r).
Lemma read_original g ts i j a : meaning g ts i j (original a) -> derives g ts a i j.
Proof. intro M. inversion M; subst; unfold original,literal,aux in *; try lia.
  match goal with D:derives _ _ ?x _ _ |- _ => replace a with x by lia; exact D end.
Qed.
Lemma read_literal g ts i j k : meaning g ts i j (literal k) ->
  exists t, nth_error ts i=Some t /\ kind t=k /\ j=S i.
Proof. intro M. inversion M; subst; unfold original,literal,aux in *; try lia.
  eexists; split; [eassumption|]. split; auto; lia. Qed.
Lemma read_aux g ts i j r : In r (table g) -> meaning g ts i j (aux g r) -> phrase g ts r i j.
Proof. intros R M. inversion M; subst; try (unfold original,literal,aux in *; lia).
  match goal with D:phrase _ _ ?s _ _ |- _ => replace r with s by (eapply aux_inj; eauto); exact D end.
Qed.
Lemma sound g ts x : Surface.derives (compile g) ts x ->
  meaning g ts (Surface.lo x) (Surface.hi x) (Surface.nt x).
Proof.
  induction 1 as [q e Q E D IH]. apply in_app_iff in Q as [Q|Q].
  - apply in_map_iff in Q as [[a r] [<- Q]]. simpl in E.
    inversion E; subst. simpl in *. apply original_meaning. eapply rule_use; [exact Q|].
    eapply read_aux; [eapply listed; eauto|]. apply (IH _ (or_introl eq_refl)).
  - apply in_flat_map in Q as [r [R Q]]. destruct r as [|t rs].
    + destruct Q as [<-|[]]. inversion E; subst. simpl. apply aux_meaning; auto. constructor; auto.
    + pose proof (tail_listed _ _ _ R) as T. destruct t as [k|a].
      * destruct Q as [<-|[<-|[]]].
        -- inversion E; subst. cbn [body Finite.head Surface.lo Surface.hi Surface.nt child] in *.
           destruct (read_literal _ _ _ _ _ (IH _ (or_introl eq_refl))) as [u [U [K J]]].
           apply aux_meaning; auto. eapply terminal_cons; [exact U|exact K|]. simpl in J. rewrite <- J.
           eapply read_aux; [exact T|apply (IH _ (or_intror (or_introl eq_refl)))].
        -- inversion E; subst. simpl. eapply literal_meaning; eauto.
      * destruct Q as [<-|[]]. inversion E; subst. simpl in *.
        apply aux_meaning; auto. eapply nonterminal_cons.
        -- apply read_original. apply (IH _ (or_introl eq_refl)).
        -- eapply read_aux; [exact T|apply (IH _ (or_intror (or_introl eq_refl)))].
Qed.
(**md
**Binarization preserves every source nonterminal and token interval.**

Synthetic suffix symbols admit arbitrary right-hand sides, mixed terminal and
nonterminal occurrences, empty alternatives and recursion. *)
Theorem normalize_exact g ts a i j :
  Surface.derives (compile g) ts (Surface.Span (original a) i j) <-> derives g ts a i j.
Proof. split; [intro D; apply read_original; exact (sound _ _ _ D)|apply complete]. Qed.
End Normalize.
