From ClefSpec.Parsing Require Export Normalize.
Import ListNotations.
Module Reject.
Import Normalize.

(** A dotted item records the production head, origin, current position and
    remaining suffix. Identical suffixes may share an item. *)
Record item := Item { head:nat; origin:nat; at_pos:nat; rest:list atom }.
Definition eq_item (x y:item) : {x=y}+{x<>y}.
Proof. decide equality; first [apply eq_rhs|apply Nat.eq_dec]. Defined.
Definition member c x := if in_dec eq_item x c then true else false.
Lemma member_iff c x : member c x=true <-> In x c.
Proof. unfold member;destruct (in_dec eq_item x c);intuition discriminate. Qed.
Definition seeds g c a i := forallb (fun p:nat*list atom =>
 if fst p =? a then member c (Item a i i (snd p)) else true) g.
Lemma seeds_spec g c a i rhs : seeds g c a i=true -> In (a,rhs) g -> In (Item a i i rhs) c.
Proof. unfold seeds. rewrite forallb_forall. intros S P. specialize (S _ P).
 simpl in S. rewrite Nat.eqb_refl in S. apply member_iff;auto. Qed.

Definition closed_item g ts c p :=
 match rest p with
 | [] => true
 | Terminal k::rs => match nth_error ts (at_pos p) with
   | Some t => if kind t =? k then member c (Item (head p) (origin p) (S (at_pos p)) rs)
                 else true
   | None => true end
 | Nonterminal a::rs => seeds g c a (at_pos p) &&
   forallb (fun q => match rest q with
   | [] => if (head q =? a) && (origin q =? at_pos p)
       then member c (Item (head p) (origin p) (at_pos q) rs) else true
   | _ => true end) c
 end.
Definition closed g ts c := forallb (closed_item g ts c) c.
Definition rejects g ts start c :=
 seeds g c start 0 && closed g ts c && negb (member c (Item start 0 (length ts) [])).

Lemma advances g ts c : closed g ts c=true ->
 (forall a i j, derives g ts a i j -> forall b s rs,
      In (Item b s i (Nonterminal a::rs)) c -> In (Item b s j rs) c) /\
 (forall rhs i j, phrase g ts rhs i j -> forall b s,
      In (Item b s i rhs) c -> In (Item b s j []) c).
Proof.
 unfold closed. rewrite forallb_forall. intro C. apply mutual.
 - intros a rhs i j Q D IH b s rs W.
   specialize (C _ W). cbn [closed_item rest head origin at_pos] in C.
   apply andb_true_iff in C as [P F]. apply forallb_forall with (x:=Item a i j []) in F.
   + cbn [rest head origin at_pos] in F. rewrite !Nat.eqb_refl in F. apply member_iff;auto.
   + apply IH. eapply seeds_spec;eauto.
 - intros;assumption.
 - intros k rs i j t T K D IH b s W. apply IH.
   specialize (C _ W). cbn [closed_item rest head origin at_pos] in C.
   rewrite T,K,Nat.eqb_refl in C. apply member_iff;auto.
 - intros a rs i k j D Advance P Finish b s W. apply Finish. eapply Advance;eauto.
Qed.
(**md
**A closed chart missing the final item certifies rejection by the imported CFG.**

The checker permits extra items. Prediction, scanning and completion must
cover every possible derivation. The certificate generator is outside the
trusted proof. *)
Theorem rejects_sound g ts a c : rejects g ts a c=true -> ~derives g ts a 0 (length ts).
Proof.
 unfold rejects. rewrite !andb_true_iff,negb_true_iff. intros [[P C] N] D.
 inversion D as [b rhs i j Q B];subst.
 assert (Z:member c (Item a 0 (length ts) [])=true).
 { apply member_iff. eapply (proj2 (advances _ _ _ C));[exact B|]. eapply seeds_spec;eauto. }
 congruence.
Qed.
End Reject.
