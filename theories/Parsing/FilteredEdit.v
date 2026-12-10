From ClefSpec.Parsing Require Export PrefixFrontier.
Import ListNotations.
Module FilteredEdit.
Definition tokens := map (fun k => Tok k 0 0).
Fixpoint after_prefix (pre xs:list nat) : option (list nat) :=
  match pre,xs with
  | [],_ => Some xs
  | p::ps,x::rest => if p =? x then after_prefix ps rest else None
  | _,_ => None end.
Lemma after_prefix_exact pre xs tail : after_prefix pre xs = Some tail <-> xs=pre++tail.
Proof.
  revert xs. induction pre as [|p pre IH]; intros xs; cbn; [split; congruence|].
  destruct xs as [|x xs]; [split;discriminate|]. cbn.
  destruct (p =? x) eqn:E.
  - apply Nat.eqb_eq in E. subst. rewrite IH. split; congruence.
  - apply Nat.eqb_neq in E. split; congruence.
Qed.
Definition prepare g (old:list nat) cut :=
  let pre := firstn cut old in
  let saved := PrefixFrontier.save g (tokens pre) in
  fun next => match after_prefix pre next with
    | Some _ => (true, PrefixFrontier.resume g (tokens next) saved)
    | None => (false, PersistentJoin.recognize g (tokens next)) end.

(**md **After an arbitrary raw edit, re-filtering and checking the saved
terminal prefix preserves every fresh chart span.** The lexer and offside
filter may change any number of terminals, including ones before the edit.
The theorem is parametric in their output and makes no stability assumption
about the relationship between byte offsets and token ordinals. *)
Theorem raw_edit_exact {source:Type} (filter:source -> list nat) old next cut g x :
  In x (snd (prepare g (filter old) cut (filter next))) <->
  In x (PersistentJoin.recognize g (tokens (filter next))).
Proof.
  unfold prepare. destruct (after_prefix (firstn cut (filter old)) (filter next)) as [tail|] eqn:P;
  cbn [snd]; [|reflexivity]. apply after_prefix_exact in P. rewrite P.
  unfold tokens. rewrite map_app. apply PrefixFrontier.edit_chart.
Qed.
End FilteredEdit.
