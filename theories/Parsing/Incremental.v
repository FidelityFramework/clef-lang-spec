From ClefSpec.Parsing Require Export Layout.
Import ListNotations.
Module Incremental.
Section GroundRepair.
Context {A : Type} (dec : forall x y:A, {x=y}+{x<>y}).
Definition edge_dec (e f:edge A) : {e=f}+{e<>f}.
Proof. decide equality; auto using list_eq_dec. Defined.
Definition present (xs:list A) x := if in_dec dec x xs then true else false.
Lemma present_iff xs x : present xs x = true <-> In x xs.
Proof. unfold present. destruct (in_dec dec x xs); intuition discriminate. Qed.
Definition changes (p q:list (edge A)) :=
  map (fun e => Edge (Finite.head e) [])
      (filter (fun e => if in_dec edge_dec e q then false else true) p).
Definition arcs (p:list (edge A)) :=
  flat_map (fun e => map (fun x => Edge (Finite.head e) [x]) (body e)) p.
Definition impact p q := changes p q ++ changes q p ++ arcs (p++q).
Definition dirty p q := chart dec (impact p q).
Lemma change_seed p q e : In e p -> ~In e q -> In (Edge (Finite.head e) []) (changes p q).
Proof.
  intros E N. apply in_map_iff. exists e. split; auto. apply filter_In.
  destruct (in_dec edge_dec e q); intuition.
Qed.
Lemma clean_transfer p q r s :
  incl (changes r s) (impact p q) -> incl r (p++q) ->
  forall x, provable r x -> ~In x (dirty p q) -> provable s x.
Proof.
  intros Sub Both x D. induction D as [e E P IH]. intro Clean.
  apply fire.
  - destruct (in_dec edge_dec e s); auto. exfalso. apply Clean,chart_exact.
    apply (fire _ (Edge (Finite.head e) [])); [apply Sub,change_seed; auto|intros y []].
  - intros y Y. apply IH; auto. intro Dirty. apply Clean,chart_exact.
    apply (fire _ (Edge (Finite.head e) [y])).
    + unfold impact. apply in_or_app; right. apply in_or_app; right.
      apply in_flat_map. exists e. split; auto. apply in_map_iff.
      exists y; auto.
    + intros z [<-|[]]. apply chart_exact in Dirty. exact Dirty.
Qed.
Lemma clean_exact p q x : ~In x (dirty p q) -> (provable p x <-> provable q x).
Proof.
  intro C. split; intro D; eapply clean_transfer; [| |exact D|exact C| | |exact D|exact C];
  unfold impact; intros a H; repeat (apply in_or_app; first [left; exact H|right]); auto.
Qed.
Definition kept d (cache:list A) := filter (fun x => negb (present d x)) cache.
Definition pending d (q:list (edge A)) := filter (fun e => present d (Finite.head e)) q.
Definition repair p q cache :=
  let d := dirty p q in let todo := pending d q in
  saturate dec (length todo) todo (kept d cache).

(**md The cache is a relation represented by list membership. Retain clean
facts and execute only new-program rules with dirty heads. Dirty reachability
uses both programs, so deleting the last seed of a cycle invalidates it.
Grounding, comparing rule lists, and computing the impact chart still cost work. *)
Theorem repair_exact p q cache
  (Cache:forall x, In x cache <-> provable p x) x :
  In x (repair p q cache) <-> provable q x.
Proof.
  set (d:=dirty p q). set (todo:=pending d q).
  change (In x (saturate dec (length todo) todo (kept d cache)) <-> provable q x).
  assert (K:forall y, In y (kept d cache) <-> In y cache /\ ~In y d).
  { intro y. unfold kept. rewrite filter_In,negb_true_iff.
    rewrite <- (present_iff d y). destruct (present d y); intuition discriminate. }
  pose proof (saturate_closed dec (length todo) todo (kept d cache) (le_n _)) as [Ext Cl].
  split.
  - apply saturate_sound.
    + intros e E. apply filter_In in E. tauto.
    + intros y Y. apply K in Y as [Y C]. apply (clean_exact p q y C),Cache; auto.
  - intro D. induction D as [e E B IH]. destruct (in_dec dec (Finite.head e) d) as [Dirty|Clean].
    + apply Cl; auto. apply filter_In. split; auto. apply present_iff; auto.
    + apply Ext,K. split; auto. apply Cache,(clean_exact p q _ Clean). apply fire; auto.
Qed.
Corollary repair_fresh p q x : In x (repair p q (chart dec p)) <-> In x (chart dec q).
Proof. rewrite (repair_exact p q _ (chart_exact dec p) x). symmetry. apply chart_exact. Qed.
End GroundRepair.

Definition splice {A} i n (ins ts:list A) := firstn i ts ++ ins ++ skipn (i+n) ts.
(**md Equal-length edits preserve ordinals. At a size-changing edit the
insertion boundary belongs to the suffix. Removed boundary ordinals
occupy distinct temporary slots above the edited input. This keeps transported
facts distinct until comparison with the actual new ground program. *)
Definition ordinal last i n k j :=
  if n =? k then j else if j <? i then j else if j <? i+n then S (last-n+k)+(j-i)
  else if j <=? last then j-n+k else j+k.
Lemma ordinal_inj last i n k : i+n <= last -> forall a b,
  ordinal last i n k a = ordinal last i n k b -> a=b.
Proof.
  intros L a b. unfold ordinal.
  repeat match goal with |- context [if ?c then _ else _] => destruct c eqn:? end;
  repeat match goal with H: (_ <? _) = true |- _ => apply Nat.ltb_lt in H
                       | H: (_ <? _) = false |- _ => apply Nat.ltb_ge in H
                       | H: (_ <=? _) = true |- _ => apply Nat.leb_le in H
                       | H: (_ <=? _) = false |- _ => apply Nat.leb_gt in H end; lia.
Qed.






Lemma ordinal_prefix last i n k j : j<i -> ordinal last i n k j=j.
Proof. intro H. unfold ordinal. apply Nat.ltb_lt in H. rewrite H. destruct (n =? k); auto. Qed.
Lemma ordinal_suffix last i n k j : i+n<=j -> j<=last ->
  ordinal last i n k j=j-n+k.
Proof.
  intros B L. unfold ordinal. destruct (n =? k) eqn:E; [apply Nat.eqb_eq in E; lia|].
  assert (I:(j <? i)=false) by (apply Nat.ltb_ge; lia).
  apply Nat.ltb_ge in B. apply Nat.leb_le in L. now rewrite I,B,L.
Qed.
Theorem splice_preserves_outside {T} (ts ins:list T) i n j :
  i+n<=length ts -> j<length ts -> (j<i \/ i+n<=j) ->
  nth_error (splice i n ins ts) (ordinal (length ts) i n (length ins) j)=nth_error ts j.
Proof.
  intros L J [B|B]; unfold splice.
  - rewrite ordinal_prefix by auto. rewrite nth_error_app1,nth_error_firstn.
    + apply Nat.ltb_lt in B. now rewrite B.
    + rewrite length_firstn. lia.
  - rewrite ordinal_suffix by lia. rewrite nth_error_app2 by (rewrite length_firstn; lia).
    rewrite length_firstn,Nat.min_l by lia. rewrite nth_error_app2 by lia.
    rewrite nth_error_skipn. f_equal. lia.
Qed.

Section Transport.
Context {A B:Type} (f:A->B).
Definition lift_edge (e:edge A) := Edge (f (Finite.head e)) (map f (body e)).
Lemma lift_forward p a : provable p a -> provable (map lift_edge p) (f a).
Proof.
  induction 1 as [e E D IH]. apply (fire _ (lift_edge e)); [apply in_map; auto|].
  intros b H. apply in_map_iff in H as [x [<- H]]. auto.
Qed.
Lemma lift_backward (inj:forall a b, f a = f b -> a=b) p y :
  provable (map lift_edge p) y -> exists a, y=f a /\ provable p a.
Proof.
  induction 1 as [e E D IH]. apply in_map_iff in E as [r [<- R]].
  exists (Finite.head r). split; auto. apply fire; auto.
  intros x X. assert (Y:In (f x) (body (lift_edge r))) by (apply in_map; auto).
  destruct (IH _ Y) as [a [Eq P]]. apply inj in Eq. congruence.
Qed.
End Transport.

Definition move_span last i n k (s:Surface.span) :=
  Surface.Span (Surface.nt s) (ordinal last i n k (Surface.lo s))
                              (ordinal last i n k (Surface.hi s)).
Lemma move_span_inj last i n k : i+n<=last -> forall a b,
  move_span last i n k a = move_span last i n k b -> a=b.
Proof.
  intros L [a b c] [x y z]. unfold move_span; simpl. intro E. injection E.
  intros H J ->. apply (ordinal_inj _ _ _ _ L) in H,J. congruence.
Qed.
Definition edit_repair g ts i n ins cache :=
  let shift := move_span (length ts) i n (length ins) in
  repair Surface.span_dec (map (lift_edge shift) (Positioned.ground g ts))
    (Positioned.ground g (splice i n ins ts)) (map shift cache).
(**md The caller supplies the previous chart. Layout is observed by rebuilding
new guarded ground edges before computing changes. Membership agrees with a
fresh guarded parse even when a token changes only its line or column. *)
Theorem edit_repair_exact g ts i n ins cache
  (Bounds:i+n<=length ts)
  (Old:forall s, In s cache <-> Positioned.derives g ts s) s :
  In s (edit_repair g ts i n ins cache) <->
  Positioned.derives g (splice i n ins ts) s.
Proof.
  unfold edit_repair. rewrite repair_exact.
  - rewrite <- (chart_exact Surface.span_dec). apply Positioned.guarded_exact.
  - intro b. rewrite in_map_iff. split.
    + intros [a [<- H]]. apply lift_forward. apply (chart_exact Surface.span_dec).
      apply Positioned.guarded_exact,Old; auto.
    + intro D. destruct (lift_backward _ (move_span_inj _ _ _ _ Bounds) _ _ D)
        as [a [-> P]]. exists a. split; auto. apply Old,Positioned.guarded_exact.
      apply chart_exact; auto.
Qed.
Definition aligned_pair :=
  [(Surface.Lex 0 7,Positioned.Any);(Surface.Pair 1 0 0,Positioned.LaterAligned)].
Definition aligned_input := [Tok 7 1 2;Tok 7 3 2].
Example change_only_column :
  let cache := chart Surface.span_dec (Positioned.ground aligned_pair aligned_input) in
  In (Surface.Span 1 0 2) cache /\
  ~In (Surface.Span 1 0 2)
      (edit_repair aligned_pair aligned_input 1 1 [Tok 7 3 4] cache) /\
  In (Surface.Span 0 1 2)
      (edit_repair aligned_pair aligned_input 1 1 [Tok 7 3 4] cache).
Proof. vm_compute. intuition congruence. Qed.
Example layout_lexemes_reused :
  let old := Positioned.ground aligned_pair aligned_input in
  let ts := splice 1 1 [Tok 7 3 4] aligned_input in
  let moved := map (lift_edge (move_span 2 1 1 1)) old in
  let d := dirty Surface.span_dec moved (Positioned.ground aligned_pair ts) in
  let cache := map (move_span 2 1 1 1) (chart Surface.span_dec old) in
  In (Surface.Span 0 0 1) (kept Surface.span_dec d cache) /\
  In (Surface.Span 0 1 2) (kept Surface.span_dec d cache) /\
  In (Surface.Span 1 0 2) d.
Proof. vm_compute. intuition congruence. Qed.
Example insertion_reuses_shifted_lexeme :
  let old := Positioned.ground aligned_pair aligned_input in
  let moved := map (lift_edge (move_span 2 1 0 1)) old in
  let ts := splice 1 0 [Tok 8 2 0] aligned_input in
  let d := dirty Surface.span_dec moved (Positioned.ground aligned_pair ts) in
  In (Surface.Span 0 2 3) (kept Surface.span_dec d
     (map (move_span 2 1 0 1) (chart Surface.span_dec old))).
Proof. vm_compute. intuition congruence. Qed.
End Incremental.




