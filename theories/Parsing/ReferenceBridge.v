From ClefSpec.Parsing Require Export Surface Closure.
Import ListNotations.
Module ReferenceBridge.
Definition col ts i := match nth_error ts i with Some t => column t | None => 0 end.
Definition span ts a i j := Item a i j (col ts i).
Lemma anchored G ts p w : derives G ts p w -> anchor p = col ts (first p).
Proof. induction 1; simpl; auto. unfold col; rewrite H; reflexivity. Qed.
Lemma span_identity G ts p w : derives G ts p w -> p=span ts (symbol p) (first p) (last p).
Proof. intro D. pose proof (anchored _ _ _ _ D). destruct p; unfold span; simpl in *; congruence. Qed.

Definition triples ts q :=
  flat_map (fun i => flat_map (fun k => flat_map (fun j =>
    match nth_error ts k with
    | None => []
    | Some t => if (kind t =? separator q) && (i <? k) && (S k <? j) &&
        permitsb (guard q) (col ts i) (col ts (S k))
      then [Edge (span ts (lhs q) i j)
                 [span ts (left_nt q) i k; span ts (right_nt q) (S k) j]]
      else [] end) (Surface.boundaries ts)) (Surface.boundaries ts)) (Surface.boundaries ts).
Definition ground G ts :=
  map (fun f:fact => Edge (fst f) []) (leaves G ts) ++ flat_map (triples ts) (rules G).
Lemma triple_exact ts q e : In e (triples ts q) <->
  exists i k j t, nth_error ts k = Some t /\ i < k /\ S k < j /\ j <= length ts /\
    kind t = separator q /\ permits (guard q) (col ts i) (col ts (S k)) /\
    e = Edge (span ts (lhs q) i j) [span ts (left_nt q) i k;span ts (right_nt q) (S k) j].
Proof.
  unfold triples. split.
  - intros H. apply in_flat_map in H as [i [_ H]]. apply in_flat_map in H as [k [_ H]].
    apply in_flat_map in H as [j [J H]]. apply Surface.boundary_spec in J.
    destruct (nth_error ts k) as [t|] eqn:T; [|contradiction].
    destruct (_ && _) eqn:B; [|contradiction]. destruct H as [<-|[]].
    repeat rewrite andb_true_iff in B. rewrite Nat.eqb_eq,!Nat.ltb_lt,layout_reflect in B.
    exists i,k,j,t. tauto.
  - intros [i [k [j [t [T [I [K [J [Q [P ->]]]]]]]]]].
    apply in_flat_map. exists i. split; [apply Surface.boundary_spec; lia|].
    apply in_flat_map. exists k. split; [apply Surface.boundary_spec; lia|].
    apply in_flat_map. exists j. split; [apply Surface.boundary_spec; lia|].
    rewrite T,Q,Nat.eqb_refl. apply Nat.ltb_lt in I,K. apply layout_reflect in P.
    rewrite I,K,P. simpl. auto.
Qed.

Lemma derive_ground G ts p w : derives G ts p w -> provable (ground G ts) p.
Proof.
  induction 1 as [a i t E K|q l r x y t Q L IL R IR E K A B I P].
  - apply (fire _ (Edge (leaf_item a i t) [])); [|intros u []].
    apply in_or_app; left. apply in_map_iff. exists (leaf_item a i t,Tip i).
    split; auto. apply leaves_spec. eauto 8.
  - apply (fire _ (Edge (parent q l r) [l;r])); [|simpl; intros u [<-|[<-|[]]]; auto].
    apply in_or_app; right. apply in_flat_map. exists q. split; auto. apply triple_exact.
    pose proof (bounds _ _ _ _ L). pose proof (bounds _ _ _ _ R).
    pose proof (anchored _ _ _ _ L) as Al. pose proof (anchored _ _ _ _ R) as Ar.
    exists (first l),(last l),(last r),t. repeat split; auto; try lia.
    + rewrite <- I,<-Al,<-Ar. exact P.
    + destruct l,r; simpl in *; unfold span,parent; simpl in *; subst; auto.
Qed.

Lemma ground_derive G ts p : provable (ground G ts) p -> exists w, derives G ts p w.
Proof.
  induction 1 as [e Hin D IH]. apply in_app_iff in Hin as [H|H].
  - apply in_map_iff in H as [[l w] [<- L]]. simpl. exists w.
    apply leaves_spec in L as [a [i [t [T [K F]]]]]. inversion F; subst. econstructor; eauto.
  - apply in_flat_map in H as [q [Q E]]. apply triple_exact in E as
      [i [k [j [t [T [I [K [J [S [P ->]]]]]]]]]]. cbn [body Finite.head] in *.
    destruct (IH _ (or_introl eq_refl)) as [x X].
    destruct (IH _ (or_intror (or_introl eq_refl))) as [y Y].
    exists (Fork k x y). eapply (join _ _ q _ _ _ _ t Q X Y); simpl; eauto.
Qed.
Definition item_dec (a b:item) : {a=b}+{a<>b}.
Proof. decide equality; apply Nat.eq_dec. Defined.
(**md
**Finite recognition projects the original witness chart exactly onto items.**

The ground program enumerates bounded split points from the input before
saturation. The result characterizes the existence of an original witness. *)
Theorem reference_projection G ts p :
  In p (chart item_dec (ground G ts)) <-> exists w, In (p,w) (closure G ts).
Proof.
  rewrite chart_exact. split.
  - intro D. apply ground_derive in D as [w W]. exists w; apply closure_exact; auto.
  - intros [w W]. apply closure_exact in W. eapply derive_ground; eauto.
Qed.
End ReferenceBridge.
