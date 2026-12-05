From ClefSpec.Parsing Require Export ClefGrammar.
Import ListNotations.
Module ClefTree.
Import Normalize.

Inductive label := Rule (production:nat) | Scan (terminal:nat).
Record row := Row { id:nat; tag:label; first:nat; last:nat; children:list nat }.
Definition ref := (nat*nat)%type. (* start boundary and row ID *)
Definition boundary (rs:list ref) fallback :=
 match rs with []=>fallback | (i,_)::_=>i end.
Record result := Result { rows:list row; roots:list ref }.

(** Build one row per preorder step. Each continuation returns its forest of
    pending siblings. A production consumes one root per RHS atom. *)
Fixpoint build g ts steps stack pos base : option result :=
 match steps,stack with
 | [],[] => if pos =? length ts then Some (Result [] []) else None
 | None::more, Terminal k::tail =>
   match nth_error ts pos with Some t => if kind t =? k then
     match build g ts more tail (S pos) (S base) with Some s =>
       Some (Result (Row base (Scan k) pos (S pos) [] :: rows s) ((pos,base)::roots s))
     | None => None end else None | None => None end
 | Some n::more, Nonterminal a::tail =>
   match nth_error g n with Some (b,rhs) => if a =? b then
     match build g ts more (rhs++tail) pos (S base) with Some s =>
       let kids:=firstn (length rhs) (roots s) in let rest:=skipn (length rhs) (roots s) in
       Some (Result (Row base (Rule n) pos (boundary rest (length ts)) (map snd kids)::rows s)
                    ((pos,base)::rest))
     | None => None end else None | None => None end
 | _,_ => None end.
Definition tree g ts a steps := build g ts steps [Nonterminal a] 0 0.

Inductive reads (g:grammar) (ts:list token) (db:list row) :
 nat -> atom -> nat -> nat -> list (option nat) -> Prop :=
| scan k t i r : In (Row r (Scan k) i (S i) []) db ->
  nth_error ts i=Some t -> kind t=k -> reads g ts db r (Terminal k) i (S i) [None]
| expand n a rhs i j r kids trace :
  In (Row r (Rule n) i j (map snd kids)) db -> nth_error g n=Some (a,rhs) ->
  sequence g ts db kids rhs i j trace ->
  reads g ts db r (Nonterminal a) i j (Some n::trace)
with sequence (g:grammar) (ts:list token) (db:list row) :
 list ref -> list atom -> nat -> nat -> list (option nat) -> Prop :=
| finished i : i<=length ts -> sequence g ts db [] [] i i []
| followed r a i k j us atoms x y :
  reads g ts db r a i k x -> sequence g ts db us atoms k j y ->
  sequence g ts db ((i,r)::us) (a::atoms) i j (x++y).
Scheme reads_ind' := Induction for reads Sort Prop
with sequence_ind' := Induction for sequence Sort Prop.
Combined Scheme mutual_read from reads_ind',sequence_ind'.

Lemma weaken g ts db db' : incl db db' ->
 (forall r a i j s, reads g ts db r a i j s -> reads g ts db' r a i j s) /\
 (forall rs xs i j s, sequence g ts db rs xs i j s -> sequence g ts db' rs xs i j s).
Proof. intro Sub. apply mutual_read; intros;eauto using reads,sequence. Qed.
Lemma boundary_exact g ts db rs xs i j s :
 sequence g ts db rs xs i j s -> boundary rs j=i.
Proof. destruct 1;reflexivity. Qed.
Lemma erases g ts db :
 (forall r a i j s, reads g ts db r a i j s ->
  match a with Terminal k=>exists t,nth_error ts i=Some t /\ kind t=k /\ j=S i
  | Nonterminal b=>derives g ts b i j end) /\
 (forall rs xs i j s,sequence g ts db rs xs i j s -> phrase g ts xs i j).
Proof. apply mutual_read;intros.
 - eauto.
 - eapply rule_use;[eapply nth_error_In;eauto|auto].
 - constructor;auto.
 - destruct a;[destruct H as [t [E [K ->]]];econstructor;eauto|econstructor;eauto].
Qed.
Lemma split_at g ts db xs : forall tail rs i j trace,
 sequence g ts db rs (xs++tail) i j trace ->
 exists m x y, sequence g ts db (firstn (length xs) rs) xs i m x /\
 sequence g ts db (skipn (length xs) rs) tail m j y /\ trace=x++y.
Proof.
 induction xs as [|a xs IH];intros tail rs i j trace H;cbn in *.
 - exists i,[],trace. split;[constructor|auto]. pose proof (proj2 (erases _ _ _) _ _ _ _ _ H) as P.
   pose proof (proj2 (bounds _ _) _ _ _ P). lia.
 - inversion H;subst. match goal with S:sequence _ _ _ _ (xs++tail) _ _ _ |- _ =>
   destruct (IH _ _ _ _ _ S) as [m [u [v [P [Q ->]]]]] end.
   eexists; eexists; exists v. split;[econstructor;eauto|]. split;auto.
   now rewrite app_assoc.
Qed.
Lemma built_iff g ts steps : forall stack pos base,
 (exists s, build g ts steps stack pos base=Some s) <->
 ClefGrammar.replay g ts steps stack pos=true.
Proof.
 induction steps as [|[n|] more IH];intros [|[k|a] tail] pos base;
 cbn [build ClefGrammar.replay];try (split;[intros [? E];discriminate|discriminate]).
 - destruct (pos =? length ts);split;intros; eauto;try discriminate;destruct H;discriminate.
 - destruct (nth_error g n) as [[b rhs]|];[|split;[intros [? E];discriminate|discriminate]].
   destruct (a =? b);simpl;[|split;[intros [? E];discriminate|discriminate]].
   rewrite <- (IH _ _ (S base)). destruct (build _ _ _ _ _ _);split;eauto;intros [? E];discriminate.
 - destruct (nth_error ts pos) as [t|];[|split;[intros [? E];discriminate|discriminate]].
   destruct (kind t =? k);simpl;[|split;[intros [? E];discriminate|discriminate]].
   rewrite <- (IH _ _ (S base)). destruct (build _ _ _ _ _ _);split;eauto;intros [? E];discriminate.
Qed.

Lemma built_reads g ts steps : forall stack pos base s,
 build g ts steps stack pos base=Some s ->
 map id (rows s)=seq base (length steps) /\
 sequence g ts (rows s) (roots s) stack pos (length ts) steps.
Proof.
 induction steps as [|[n|] more IH];intros [|[k|a] tail] pos base s E;cbn [build] in E;
 try discriminate.
 - destruct (pos =? length ts) eqn:P;inversion E;subst. split;auto.
   apply Nat.eqb_eq in P;subst. constructor;lia.
 - destruct (nth_error g n) as [[b rhs]|] eqn:G;try discriminate.
   destruct (a =? b) eqn:A;try discriminate. apply Nat.eqb_eq in A;subst.
   destruct (build _ _ _ _ _ _) as [sub|] eqn:B;try discriminate. inversion E;subst;clear E.
   destruct (IH _ _ _ _ B) as [Ids Parts]. split;[simpl;congruence|].
   destruct (split_at _ _ _ _ _ _ _ _ _ Parts) as [m [x [y [L [R ->]]]]].
   pose proof (boundary_exact _ _ _ _ _ _ _ _ R) as M. subst m.
   change (Some n::x++y) with ((Some n::x)++y). cbn [rows roots].
   eapply followed.
   + eapply expand;[left;f_equal;exact M|exact G|]. eapply (proj2 (weaken _ _ _ _ _));exact L.
   + eapply (proj2 (weaken _ _ _ _ _));exact R.
   Unshelve. all:intros z Z;right;exact Z.
 - destruct (nth_error ts pos) as [t|] eqn:T;try discriminate.
   destruct (kind t =? k) eqn:K;try discriminate. apply Nat.eqb_eq in K.
   destruct (build _ _ _ _ _ _) as [sub|] eqn:B;try discriminate. inversion E;subst;clear E.
   destruct (IH _ _ _ _ B) as [Ids Parts]. split;[simpl;congruence|].
   change (None::more) with ([None]++more). cbn [rows roots].
   eapply followed;[eapply scan;[left;reflexivity|exact T|reflexivity]|].
   eapply (proj2 (weaken _ _ _ _ _));exact Parts.
   Unshelve. all:intros z Z;right;exact Z.
Qed.

(**md
**Every passing trace has a dense preorder table, and its ordered child links
read back the same production identifiers and terminal scans.**
*)
Theorem tree_exists g ts a steps :
 (exists s, tree g ts a steps=Some s) <-> ClefGrammar.accepts_trace g ts a steps=true.
Proof. apply built_iff. Qed.
Theorem tree_exact g ts a steps s : tree g ts a steps=Some s ->
 map id (rows s)=seq 0 (length steps) /\
 reads g ts (rows s) 0 (Nonterminal a) 0 (length ts) steps.
Proof.
 intro B. assert (Root:exists tail, roots s=(0,0)::tail).
 { unfold tree in B. destruct steps as [|[n|] more];cbn [build] in B;try discriminate.
   destruct (nth_error g n) as [[b rhs]|];try discriminate. destruct (a =? b);try discriminate.
   destruct (build _ _ _ _ _ _) as [sub|];inversion B;subst. eexists;reflexivity. }
 apply built_reads in B as [Ids R]. split;auto.
 destruct Root as [tail Root]. rewrite Root in R. inversion R;subst.
 match goal with P:sequence _ _ _ _ [] _ _ _ |- _ => inversion P;subst end.
 rewrite app_nil_r. assumption.
Qed.
Lemma root_ids g ts db rs atoms i j trace :
 sequence g ts db rs atoms i j trace -> incl (map snd rs) (map id db).
Proof.
 induction 1;[intros z []|]. simpl. intros z [<-|Z];[|auto].
 inversion H;subst;apply in_map_iff;match goal with M:In ?row db |- _ => exists row;split;[reflexivity|exact M] end.
Qed.
Lemma firstn_in {A} n (xs:list A) : incl (firstn n xs) xs.
Proof. intros a H. rewrite <-(firstn_skipn n xs). apply in_or_app;auto. Qed.

(** Every child link points forward to a row in the same table. *)
Theorem link_bounds g ts steps : forall stack pos base s,
 build g ts steps stack pos base=Some s ->
 forall r child, In r (rows s) -> In child (children r) ->
 id r < child /\ child < base+length steps.
Proof.
 induction steps as [|[n|] more IH];intros [|[k|a] tail] pos base s B r child R C;
 cbn [build] in B;try discriminate.
 - destruct (pos =? length ts);inversion B;subst;contradiction.
 - destruct (nth_error g n) as [[b rhs]|];try discriminate.
   destruct (a =? b);try discriminate. destruct (build _ _ _ _ _ _) as [sub|] eqn:E;
   inversion B;subst. destruct R as [<-|R].
   + cbn [children] in C. cbn [id]. apply in_map_iff in C as [p [<- P]].
     apply firstn_in in P. destruct (built_reads _ _ _ _ _ _ _ E) as [Ids Parts].
     assert (K:In (snd p) (map id (rows sub))) by (eapply root_ids;[exact Parts|apply in_map;auto]).
     rewrite Ids in K. apply in_seq in K. simpl;lia.
   + specialize (IH _ _ _ _ E _ _ R C). simpl;lia.
 - destruct (nth_error ts pos) as [t|];try discriminate. destruct (kind t =? k);try discriminate.
   destruct (build _ _ _ _ _ _) as [sub|] eqn:E;inversion B;subst.
   destruct R as [<-|R];[contradiction|]. specialize (IH _ _ _ _ E _ _ R C). simpl;lia.
Qed.
Lemma dense_lookup base db : map id db=seq base (length db) ->
 forall k r, nth_error db k=Some r -> id r=base+k.
Proof. revert base. induction db as [|x xs IH];intros base E [|k] r R;try discriminate.
 - inversion R;subst. inversion E. lia.
 - inversion E. simpl in R. specialize (IH _ H1 _ _ R). lia.
Qed.
Corollary row_lookup g ts a steps s : tree g ts a steps=Some s ->
 forall r, In r (rows s) -> nth_error (rows s) (id r)=Some r.
Proof.
 intros T r R. destruct (tree_exact _ _ _ _ _ T) as [Ids _].
 assert (L:length (rows s)=length steps) by
 (apply (f_equal (@length nat)) in Ids;rewrite length_map,length_seq in Ids;exact Ids).
 apply In_nth_error in R as [k E]. rewrite <-L in Ids.
 rewrite (dense_lookup _ _ Ids _ _ E). exact E.
Qed.
Definition summary (s:option result) := match s with None=>None | Some t=>
  match rows t with []=>None | r::_=>Some (length (rows t),r) end end.
End ClefTree.

From ClefSpec.Parsing Require Import ClefSamples.
Module SampleTrees.
Import ClefTree ClefSamples.
Definition file_tree := tree ClefProductions.rules.
Example units_root : summary (file_tree units_tokens ClefProductions.implementationFile units_steps) =
 Some (319,Row 0 (Rule 112) 0 88 [1;318]).
Proof. vm_compute. reflexivity. Qed.
Example main_root : summary (file_tree main_tokens ClefProductions.implementationFile main_steps) =
 Some (701,Row 0 (Rule 112) 0 187 [1;700]).
Proof. vm_compute. reflexivity. Qed.
End SampleTrees.
