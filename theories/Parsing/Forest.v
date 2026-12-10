From ClefSpec.Parsing Require Export Surface.
Import ListNotations.
Module Forest.
Inductive tree := Node (rule_id:nat) (children:trees)
with trees := Nil | Cons (t:tree) (rest:trees).
Section Forest.
Context {A:Type}.
Variable eq_dec : forall x y:A, {x=y}+{x<>y}.
Definition entry := (nat * edge A)%type.
Inductive reads (db:list entry) : tree -> A -> Prop :=
| node i e cs : In (i,e) db -> children_read db cs (body e) ->
    reads db (Node i cs) (Finite.head e)
with children_read (db:list entry) : trees -> list A -> Prop :=
| nil_read : children_read db Nil []
| cons_read w ws a l : reads db w a -> children_read db ws l ->
    children_read db (Cons w ws) (a::l).
Scheme tree_induction := Induction for reads Sort Prop
with children_induction := Induction for children_read Sort Prop.
Combined Scheme mutual_read from tree_induction, children_induction.

Definition live db := chart eq_dec (map (@snd nat (edge A)) db).
Definition pack db := let c := live db in filter (fun z : entry => enabled eq_dec c (snd z)) db.
Lemma read_productive db :
  (forall w x, reads db w x -> provable (map snd db) x) /\
  (forall ws xs, children_read db ws xs -> forall x, In x xs -> provable (map snd db) x).
Proof.
  apply mutual_read; intros.
  - eapply fire; [apply in_map_iff; exists (i,e); auto|auto].
  - contradiction.
  - simpl in H1. destruct H1 as [<-|H1]; auto.
Qed.
Lemma pack_read db :
  (forall w x, reads db w x -> reads (pack db) w x) /\
  (forall ws xs, children_read db ws xs -> children_read (pack db) ws xs).
Proof.
  apply mutual_read; intros; eauto using children_read.
  eapply node; auto. apply filter_In. split; auto.
  apply enabled_spec. intros x X. apply chart_exact.
  eapply (proj2 (read_productive db)); eauto.
Qed.
Lemma unpack_read db :
  (forall w x, reads (pack db) w x -> reads db w x) /\
  (forall ws xs, children_read (pack db) ws xs -> children_read db ws xs).
Proof.
  apply mutual_read; intros; eauto using children_read.
  eapply node; [apply filter_In in i0; tauto|eauto].
Qed.
(**md
**Productive edges preserve every finite labelled witness, including through cycles.**
*)
Theorem forest_exact db w x : reads (pack db) w x <-> reads db w x.
Proof. split; [apply unpack_read|apply pack_read]. Qed.
End Forest.

Definition label {A} (xs:list A) := combine (seq 0 (length xs)) xs.
Definition source_forest g ts :=
  flat_map (fun iq => map (fun e => (fst iq,e)) (Surface.instantiate ts (snd iq))) (label g).
Definition packed_source g ts := pack Surface.span_dec (source_forest g ts).
Fixpoint stack (n:nat) := match n with 0 => Node 0 Nil | S k => Node 1 (Cons (stack k) Nil) end.
Example cyclic_family n : reads (pack Nat.eq_dec [(0,Edge 0 []);(1,Edge 0 [0])]) (stack n) 0.
Proof. apply forest_exact. induction n; simpl.
  - apply (node _ _ (Edge 0 []) _); simpl; auto using children_read.
  - apply (node _ _ (Edge 0 [0]) _); simpl; auto using children_read.
Qed.
End Forest.
