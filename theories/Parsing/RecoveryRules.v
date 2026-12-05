From ClefSpec.Parsing Require Export ClefGrammar.
Import ListNotations.
Module RecoveryRules.
(**md **Every direct terminal in a production body must occur in the input.**
This gives a negative result for productions containing the parser's special
error terminal on streams consisting solely of ordinary terminals. *)
Theorem required_terminal g ts rhs i j k : Normalize.phrase g ts rhs i j ->
  In (Normalize.Terminal k) rhs -> exists t, In t ts /\ kind t=k.
Proof.
  induction 1; simpl; intros HIn.
  - contradiction.
  - destruct HIn as [Eq|Tail]; [injection Eq as E; subst; eauto using nth_error_In|auto].
  - destruct HIn as [Eq|Tail]; [discriminate|auto].
Qed.
Definition contains_error (error:nat) (p:nat*list Normalize.atom) :=
  existsb (fun s => match s with Normalize.Terminal t => t =? error | _ => false end) (snd p).
Theorem excluded error g ts p i j :
  contains_error error p = true -> (forall t, In t ts -> kind t <> error) ->
  ~ Normalize.phrase g ts (snd p) i j.
Proof.
  unfold contains_error. rewrite existsb_exists. intros [[k|a] [I E]] No D; try discriminate.
  apply Nat.eqb_eq in E; subst. destruct (required_terminal _ _ _ _ _ _ D I) as [t [T K]].
  exact (No _ T K).
Qed.
Example pinned_partition :
  length (filter (contains_error 210) ClefProductions.rules) = 58 /\
  length (filter (fun p => negb (contains_error 210 p)) ClefProductions.rules) = 1185.
Proof. vm_compute. auto. Qed.
End RecoveryRules.

