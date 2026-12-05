From Stdlib Require Import FSets.FMapAVL FSets.FMapFacts Structures.OrderedTypeEx.
From ClefSpec.Parsing Require Export ArrayJoin.
Import ListNotations.
Module Frontier.
Import Surface Forest.

Module Key := PairOrderedType Nat_as_OT SpanIndex.Key.
Module Seen := FMapAVL.Make Key.
Module Facts := WFacts_fun Key Seen.
Definition key x : Key.t := (nt x,(lo x,hi x)).
Lemma key_eq x y : Key.eq (key x) (key y) -> x=y.
Proof. destruct x,y. unfold key,Key.eq,SpanIndex.Key.eq; simpl. intuition congruence. Qed.

Record batch := Batch { seen : Seen.t unit; fresh : list span }.
Definition insert x s :=
  if Seen.mem (key x) (seen s) then s else
  Batch (Seen.add (key x) tt (seen s)) (x :: fresh s).
Definition collect (m:Seen.t unit) xs := fold_left (fun s x => insert x s) xs (Batch m []).
Definition agrees (m:Seen.t unit) c := forall x, Seen.In (key x) m <-> In x c.
Lemma collect_spec old m xs : agrees m old -> let s:=collect m xs in
  agrees (seen s) (fresh s ++ old) /\ NoDup (fresh s) /\
  (forall x, In x (fresh s) <-> In x xs /\ ~In x old).
Proof.
 intro A. unfold collect.
 assert (L:forall ys s, agrees (seen s) (fresh s++old) -> NoDup (fresh s) ->
   (forall x, In x (fresh s) -> ~In x old) ->
   let t:=fold_left (fun s x => insert x s) ys s in
   agrees (seen t) (fresh t++old) /\ NoDup (fresh t) /\
   (forall x, In x (fresh t) <-> In x (fresh s) \/ (In x ys /\ ~In x old))).
 { induction ys as [|a ys IH]; intros [m0 f] Ag Nd Dis; cbn [fold_left fresh seen] in *.
   - split;[exact Ag|]. split;[exact Nd|]. intro x. simpl;tauto.
   - unfold insert. cbn [seen fresh]. destruct (Seen.mem (key a) m0) eqn:M.
     + apply Facts.mem_in_iff in M. apply Ag,in_app_iff in M. specialize (IH (Batch m0 f) Ag Nd Dis).
       cbn [fresh] in IH. destruct IH as [I [N E]]. split;[exact I|]. split;[exact N|].
       intro x. rewrite E. simpl. destruct M; intuition congruence.
     + assert (Miss:~In a (f++old)) by (intro H;apply Ag,Facts.mem_in_iff in H;congruence).
       rewrite in_app_iff in Miss.
       specialize (IH (Batch (Seen.add (key a) tt m0) (a::f))).
       cbn [seen fresh] in IH.
       destruct IH as [I [N E]].
       * intro x. rewrite Facts.add_in_iff,(Ag x). cbn. rewrite !in_app_iff.
         assert (K:Key.eq (key a) (key x) <-> a=x).
         { split; [apply key_eq|intros ->;apply Key.eq_refl]. }
         destruct a,x; simpl in *; intuition congruence.
       * constructor;tauto.
       * simpl. intros x [<-|H];firstorder.
       * split;[exact I|]. split;[exact N|]. intro x. rewrite E. simpl. intuition congruence. }
 specialize (L xs (Batch m []) A (NoDup_nil _) ltac:(intros x [])).
 cbn [fresh] in L. firstorder.
Qed.

Definition pairs a b d ls rs := flat_map (fun l => map (fun r => Span a (lo l) (hi r))
 (SpanIndex.rights rs d (hi l))) (SpanIndex.lefts ls b).
Definition delta (all fresh:SpanIndex.index) q := match q with
| Unit a b => map (fun x => Span a (lo x) (hi x)) (SpanIndex.lefts fresh b)
| Pair a b d => pairs a b d fresh all ++ pairs a b d all fresh
| _ => [] end.
Definition generate g c f := let all:=SpanIndex.build c in let fr:=SpanIndex.build f in
 flat_map (delta all fr) g.
Lemma pairs_spec a b d ls rs x :
 In x (pairs a b d (SpanIndex.build ls) (SpanIndex.build rs)) <->
 exists l r, In l ls /\ In r rs /\ nt l=b /\ nt r=d /\ hi l=lo r /\ x=Span a (lo l) (hi r).
Proof.
 unfold pairs. rewrite in_flat_map,SpanIndex.lefts_exact. split.
 - intros [l [L R]]. apply filter_In in L as [L B]. apply Nat.eqb_eq in B.
   apply in_map_iff in R as [r [<- R]]. rewrite SpanIndex.rights_exact in R.
   apply filter_In in R as [R K]. rewrite andb_true_iff,!Nat.eqb_eq in K. exists l,r. tauto.
 - intros [l [r [L [R [B [D [J ->]]]]]]]. exists l. split.
   + apply filter_In. rewrite Nat.eqb_eq. auto.
   + apply in_map_iff. exists r. split;auto. rewrite SpanIndex.rights_exact. apply filter_In.
     rewrite andb_true_iff,!Nat.eqb_eq. auto.
Qed.
Definition sound g ts c := forall x, In x c -> derives g ts x.
Lemma gen_sound g ts c f : sound g ts c -> incl f c -> sound g ts (generate g c f).
Proof.
 intros S F x H. apply in_flat_map in H as [q [Q H]]. destruct q; simpl delta in H;try contradiction.
 - apply in_map_iff in H as [[n i j] [<- H]]. rewrite SpanIndex.lefts_exact in H.
   apply filter_In in H as [H B]. apply Nat.eqb_eq in B. simpl in B. subst.
   specialize (S _ (F _ H)). pose proof (Demand.deriv_valid _ _ _ S) as [I J].
   eapply (use _ _ _ (Edge _ [_]));[exact Q|constructor;assumption|intros z [<-|[]];assumption].
 - apply in_app_iff in H. destruct H as [H|H]; apply pairs_spec in H;
   destruct H as [[n i j] [[m k h] [L [R [B [D [J ->]]]]]]];
   simpl in *;subst;assert (DL:derives g ts (Span b i k)) by eauto;
   assert (DR:derives g ts (Span c0 k h)) by eauto;
   destruct (Demand.deriv_valid _ _ _ DL) as [I J];destruct (Demand.deriv_valid _ _ _ DR) as [K Z];
   eapply (use _ _ (Pair a b c0) (Edge (Span a i h) [Span b i k;Span c0 k h]));
   try exact Q; try (constructor;simpl in *;lia); try (intros z [<-|[<-|[]]];assumption).
Qed.

Lemma subset_dec (xs ys:list span) : {incl xs ys}+{~incl xs ys}.
Proof. induction xs as [|x xs IH]; [left;intros z []|].
 destruct (in_dec span_dec x ys) as [X|X].
 - destruct IH as [T|T].
   + left;intros z [<-|Z];auto.
   + right;intro H;apply T;intros z Z;apply H;right;auto.
 - right;intro H;apply X;apply H;left;auto.
Qed.
Definition covered g ts old c := forall q e, In q g -> instance ts q e ->
 incl (body e) old -> In (Finite.head e) c.
Lemma gen_covers g ts old f : let c:=f++old in covered g ts old c ->
 covered g ts c (generate g c f ++ c).
Proof.
 cbv zeta. intros Cov q e Q D B. apply in_or_app.
 destruct (subset_dec (body e) old) as [O|O];[right;eauto|left].
 apply in_flat_map. exists q. split;auto. destruct D;cbn [delta Finite.head body] in *.
 - exfalso;apply O;intros z [].
 - exfalso;apply O;intros z [].
 - apply in_map_iff. exists (Span b i j). split;auto. rewrite SpanIndex.lefts_exact.
   apply filter_In. split;[|apply Nat.eqb_refl]. specialize (B _ (or_introl eq_refl)).
   apply in_app_iff in B. destruct B;auto. exfalso;apply O;intros z [<-|[]];auto.
 - assert (L:In (Span b i j) (f++old)) by (apply B; simpl;auto).
   assert (R:In (Span c j k) (f++old)) by (apply B;simpl;auto).
   apply in_or_app. destruct (in_dec span_dec (Span b i j) f) as [LF|LF].
   + left;apply pairs_spec;exists (Span b i j),(Span c j k);repeat split;auto.
   + right;apply pairs_spec;exists (Span b i j),(Span c j k);repeat split;auto.
     apply in_app_iff in L,R. destruct R;auto. exfalso;apply O;intros z [<-|[<-|[]]];tauto.
Qed.

(** Only the proof enumerates the universe. The executable bound uses its
    cardinality upper bound and stops as soon as the next frontier is empty. *)
Definition bound (g:list production) (ts:list token) :=
 length g * (S (length ts) * S (length ts)).
Lemma universe_length g ts : length (Demand.universe g ts)=bound g ts.
Proof.
 unfold Demand.universe,bound. induction g as [|q qs IH];cbn [flat_map length];auto.
 rewrite length_app,IH. assert (L:length (boundaries ts)=S (length ts)) by (apply length_seq).
 assert (K:forall bs, length (flat_map (fun i => map (Span (Demand.tag q) i) (boundaries ts)) bs)
   = length bs * S (length ts)).
 { induction bs;cbn [flat_map length];auto. rewrite length_app,length_map,L,IHbs. reflexivity. }
 rewrite K,L. reflexivity.
Qed.
Definition generator := list span -> list span -> list span.
Fixpoint run (gen:generator) n old s := match fresh s with
| [] => old | _::_ => let c:=fresh s++old in
 match n with 0 => c | S k => run gen k c (collect (seen s) (gen c (fresh s))) end end.
Definition solve g ts gen := run gen (S (bound g ts)) []
 (collect (Seen.empty unit) (ArrayJoin.next g ts [])).
Definition recognize g ts := solve g ts (generate g).
Lemma run_ext gen gen' n : (forall c f, gen c f=gen' c f) ->
 forall old s, run gen n old s=run gen' n old s.
Proof.
 intro E. induction n; intros old [m f];destruct f;try reflexivity.
 cbn [run fresh seen]. rewrite E. apply IHn.
Qed.
Lemma run_exact g ts n : forall old s, let c:=fresh s++old in
 agrees (seen s) c -> NoDup c -> sound g ts c -> covered g ts old c ->
 bound g ts < length old+n ->
 forall x, In x (run (generate g) n old s) <-> derives g ts x.
Proof.
 induction n as [|n IH]; intros old [m f] c Ag Nd S Cov Fuel;
 assert (Size:length c<=bound g ts).
 1,3: rewrite <-universe_length; apply NoDup_incl_length;auto;
   intros x X; specialize (S _ X); destruct S; eapply Demand.possible;eauto.
 - unfold c in Size. rewrite length_app in Size. lia.
 - destruct f as [|h f].
   + cbn [fresh app] in c. intro x. split;[exact (S x)|]. intro D.
     induction D. apply (Cov q e);auto.
   + set (new:=collect m (generate g c (h::f))).
     pose proof (collect_spec _ _ (generate g c (h::f)) Ag) as [A [N F]].
     cbn [seen] in A,N,F. fold new in A,N,F.
     assert (U: forall x, In x (fresh new++c) <-> In x (generate g c (h::f)++c)).
     { intro x. rewrite !in_app_iff,F. destruct (in_dec span_dec x c);tauto. }
     change (forall x, In x (run (generate g) n c new) <-> derives g ts x).
     apply IH;auto.
     * apply NoDup_app;auto. intros x X. apply F in X;tauto.
     * intros x X. apply U,in_app_iff in X as [X|X];auto.
       eapply gen_sound;[exact S| |exact X]. intros z Z. apply in_or_app;auto.
     * intros q e Q D B. apply U. eapply gen_covers; eauto.
     * unfold c. rewrite length_app. simpl;lia.
Qed.
(**md
**Fresh spans drive saturation and every derivable span is discovered.**
*)
Theorem recognize_exact g ts x : In x (recognize g ts) <-> derives g ts x.
Proof.
 unfold recognize,solve. set (xs:=ArrayJoin.next g ts []).
 assert (A:agrees (Seen.empty unit) []) by (intro z;rewrite Facts.empty_in_iff;simpl;tauto).
 pose proof (collect_spec [] _ xs A) as [Ag [N F]].
 apply run_exact;auto.
 - rewrite app_nil_r;exact N.
 - rewrite app_nil_r. intros z Z. apply F in Z as [Z _].
   unfold xs in Z. rewrite ArrayJoin.next_exact in Z. apply Demand.next_spec in Z
    as [q [e [Q [D [B ->]]]]];[eapply use;eauto;intros y Y;destruct (B _ Y)|intros y []].
 - intros q e Q D B. apply in_or_app;left. apply F. split;[|intros []].
   unfold xs. rewrite ArrayJoin.next_exact. apply Demand.next_spec;[intros y []|eauto 8].
Qed.
Corollary chart_exact g ts x : In x (recognize g ts) <-> In x (Demand.recognize g ts).
Proof. rewrite recognize_exact,Demand.recognize_exact. reflexivity. Qed.
Definition forest g ts := ArrayJoin.emit_forest g ts (recognize g ts).
(**md
**Final emission preserves labelled rule instances, including all productive cycle edges.**
*)
Theorem forest_exact g ts i e : In (i,e) (forest g ts) <-> In (i,e) (Demand.forest g ts).
Proof.
 unfold forest,ArrayJoin.emit_forest,Demand.forest. rewrite !in_flat_map.
 assert (V:forall z,In z (recognize g ts) -> Demand.valid ts z)
   by (intros z Z;apply recognize_exact in Z;eauto using Demand.deriv_valid).
 assert (W:forall z,In z (Demand.recognize g ts) -> Demand.valid ts z)
   by (intros z Z;apply Demand.recognize_exact in Z;eauto using Demand.deriv_valid).
 split;intros [[j q] [L E]];exists (j,q);split;auto;
 apply in_map_iff in E as [p [P E]];apply in_map_iff;exists p;split;auto;
 rewrite ArrayJoin.emit_exact in *;apply Demand.emission in E as [D B];auto;
 apply Demand.emission;auto;split;auto;intros z Z;apply chart_exact;auto.
Qed.
Lemma transport (db db':list (@entry span)) :
 (forall i e, In (i,e) db -> In (i,e) db') ->
 (forall w x, reads db w x -> reads db' w x) /\
 (forall ws xs, children_read db ws xs -> children_read db' ws xs).
Proof. intro Sub. apply mutual_read;intros;eauto using node,children_read. Qed.
Corollary witness_exact g ts w x :
 reads (forest g ts) w x <-> reads (packed_source g ts) w x.
Proof.
 rewrite <- Demand.reference_witness. split;apply transport;intros i e;apply forest_exact.
Qed.
Example nullable_cycle : In (Span 0 0 0)
  (recognize [Unit 0 1;Pair 1 0 0;Empty 1] []).
Proof. apply chart_exact. exact Demand.seeded_nullable_cycle. Qed.
Example ambiguous_root :
  let a:=SourceWitness.leaf 0 in
  let db:=forest SourceWitness.ambiguous_grammar SourceWitness.triple in
  reads db (SourceWitness.pair_tree (SourceWitness.pair_tree a a) a) (SourceWitness.expr_span 0 3) /\
  reads db (SourceWitness.pair_tree a (SourceWitness.pair_tree a a)) (SourceWitness.expr_span 0 3).
Proof. cbv zeta. destruct SourceWitness.triple_ambiguity as [L [R _]].
 split;apply witness_exact;auto. Qed.
End Frontier.
