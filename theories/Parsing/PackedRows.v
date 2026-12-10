From ClefSpec.Parsing Require Import Surface.
From Stdlib Require Import NArith.
Import ListNotations Surface.

Module PackedRows.
Inductive nullable (g:list production) : nat -> Prop :=
| empty a : In (Empty a) g -> nullable g a
| unit a b : In (Unit a b) g -> nullable g b -> nullable g a
| pair a b c : In (Pair a b c) g -> nullable g b -> nullable g c -> nullable g a.
Lemma zero_sound g ts s : derives g ts s -> lo s=hi s -> nullable g (nt s).
Proof.
  induction 1 as [q e Q I D IH];destruct I;cbn;intro Z.
  - apply empty,Q.
  - lia.
  - apply (unit _ _ _ Q);apply (IH (Span b i j));simpl;auto.
  - assert (i=j /\ j=k) as [-> ->] by lia.
    apply (pair _ _ _ _ Q);[apply (IH (Span b k k))|apply (IH (Span c k k))];simpl;auto.
Qed.
Lemma zero_complete g a : nullable g a -> forall ts i,i<=length ts -> derives g ts (Span a i i).
Proof.
  induction 1;intros ts i B.
  - eapply (use _ _ (Empty a) (Finite.Edge (Span a i i) []));[exact H|constructor;lia|intros x []].
  - eapply (use _ _ (Unit a b) (Finite.Edge (Span a i i) [Span b i i]));[exact H|constructor;lia|].
    intros x [<-|[]];auto.
  - eapply (use _ _ (Pair a b c) (Finite.Edge (Span a i i) [Span b i i;Span c i i]));[exact H|constructor;lia|].
    intros x [<-|[<-|[]]];auto.
Qed.
(**md A candidate row table may use unary propagation for an empty left
child. Every remaining binary join reads its right row at a later start.
If such a table is sound and saturated it contains exactly the reference chart. *)
Theorem saturated_exact g ts (row:nat->nat->nat->Prop)
  (sound:forall a i j,row a i j -> derives g ts (Span a i j))
  (seed:forall a i,nullable g a -> i<=length ts -> row a i i)
  (lex:forall a k i t,In (Lex a k) g -> nth_error ts i=Some t -> kind t=k -> row a i (S i))
  (unary:forall a b i j,In (Unit a b) g -> row b i j -> row a i j)
  (same:forall a b c i j,In (Pair a b c) g -> nullable g b -> row c i j -> row a i j)
  (later:forall a b c i k j,In (Pair a b c) g -> i<k -> row b i k -> row c k j -> row a i j) :
  forall s,row (nt s) (lo s) (hi s) <-> derives g ts s.
Proof.
  intro s;split;[destruct s;apply sound|].
  induction 1 as [q e Q I D IH];destruct I;cbn.
  - apply seed;auto using empty.
  - eauto.
  - eapply unary;[exact Q|apply (IH (Span b i j));simpl;auto].
  - destruct (Nat.eq_dec i j) as [->|N].
    + eapply same;[exact Q| |apply (IH (Span c j k));simpl;auto].
      apply (zero_sound g ts (Span b j j));[apply D;simpl;auto|reflexivity].
    + eapply (later a b c i j k);[exact Q|lia|apply (IH (Span b i j))|apply (IH (Span c j k))];simpl;auto.
Qed.

(**md Each bit of a destination word after a union records precisely its
previous membership or the source membership, including repeated inserts. *)
Theorem union_lane left right bit : N.testbit (N.lor left right) bit=true <->
  N.testbit left bit=true \/ N.testbit right bit=true.
Proof. rewrite N.lor_spec,Bool.orb_true_iff;reflexivity. Qed.
End PackedRows.
