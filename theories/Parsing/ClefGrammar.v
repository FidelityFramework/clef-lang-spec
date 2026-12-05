From ClefSpec.Parsing Require Export Normalize ClefProductions.
Import ListNotations.

Module ClefGrammar.
Import Normalize.

(**md
## Certifying recognizer for the imported Clef grammar

The input consists of the token kinds delivered to FsYacc by the compiler's
lexical filter. A certificate is a leftmost derivation in preorder. Each
[Some n] selects alternative [n] in the imported production list, and [None]
consumes the next token. Every expansion checks the nonterminal at the top of
the stack. Acceptance requires both the stack and the input to be exhausted.
No parser-generator conflict decision or semantic action appears in this model. *)
Fixpoint replay (g : grammar) (ts : list token) (steps : list (option nat))
    (stack : list atom) (pos : nat) : bool :=
  match steps, stack with
  | [], [] => pos =? length ts
  | None :: more, Terminal k :: rest =>
      match nth_error ts pos with
      | Some t => (kind t =? k) && replay g ts more rest (S pos)
      | _ => false
      end
  | Some n :: more, Nonterminal a :: rest =>
      match nth_error g n with
      | Some (b, rhs) => (a =? b) && replay g ts more (rhs ++ rest) pos
      | _ => false
      end
  | _, _ => false
  end.

Definition accepts_trace g ts a steps := replay g ts steps [Nonterminal a] 0.

Lemma split_phrase g ts xs ys i j :
  phrase g ts (xs ++ ys) i j ->
  exists mid, phrase g ts xs i mid /\ phrase g ts ys mid j.
Proof.
  revert i. induction xs as [|[k|a] xs IH]; intros i H; simpl in H.
  - exists i. split; auto. constructor. pose proof (proj2 (bounds g ts) _ _ _ H). lia.
  - inversion H; subst. match goal with P : phrase _ _ (_ ++ _) _ _ |- _ =>
      destruct (IH _ P) as [m [L R]] end.
    exists m. split; [econstructor; eauto|auto].
  - inversion H; subst. match goal with P : phrase _ _ (_ ++ _) _ _ |- _ =>
      destruct (IH _ P) as [m [L R]] end.
    exists m. split; [econstructor; eauto|auto].
Qed.

Lemma replay_sound g ts steps stack pos :
  replay g ts steps stack pos = true -> phrase g ts stack pos (length ts).
Proof.
  revert stack pos. induction steps as [|[n|] more IH]; intros stack pos H;
    destruct stack as [|[k|a] rest]; simpl in H; try discriminate.
  - apply Nat.eqb_eq in H. subst. constructor; lia.
  - destruct (nth_error g n) as [[b rhs]|] eqn:E; try discriminate.
    apply andb_true_iff in H as [A H]. apply Nat.eqb_eq in A. subst.
    apply IH in H. apply split_phrase in H as [m [L R]].
    eapply nonterminal_cons; [eapply rule_use; [apply nth_error_In in E; exact E|exact L]|exact R].
  - destruct (nth_error ts pos) as [t|] eqn:E; try discriminate.
    apply andb_true_iff in H as [K H]. apply Nat.eqb_eq in K.
    econstructor; eauto.
Qed.

Lemma replay_complete g ts :
 (forall a i j, derives g ts a i j ->
    exists s, forall tail more, replay g ts (s ++ more) (Nonterminal a :: tail) i =
                                replay g ts more tail j) /\
 (forall rhs i j, phrase g ts rhs i j ->
    exists s, forall tail more, replay g ts (s ++ more) (rhs ++ tail) i =
                                replay g ts more tail j).
Proof.
  apply mutual.
  - intros a rhs i j R D [s IH]. apply In_nth_error in R as [n E].
    exists (Some n :: s). intros. simpl. rewrite E, Nat.eqb_refl. apply IH.
  - intros. exists []. reflexivity.
  - intros k rest i j t E K D [s IH]. exists (None :: s).
    intros. simpl. rewrite E, K, Nat.eqb_refl. apply IH.
  - intros a rest i m j D [s L] P [u R]. exists (s ++ u).
    intros. rewrite <- app_assoc. simpl. rewrite L, R. reflexivity.
Qed.

(**md **A full-span CFG derivation exists exactly when a certificate passes.**
This holds for arbitrary right-hand sides, empty productions and cycles.
The external Earley producer can submit any sequence of steps to the checker. *)
Theorem trace_exact g ts a :
  (exists s, accepts_trace g ts a s = true) <-> derives g ts a 0 (length ts).
Proof.
  split.
  - intros [s H]. apply replay_sound in H. inversion H; subst.
    match goal with P : phrase _ _ [] _ _ |- _ => inversion P; subst; assumption end.
  - intro H. destruct (proj1 (replay_complete g ts) _ _ _ H) as [s E].
    exists s. unfold accepts_trace. specialize (E [] []). rewrite app_nil_r in E.
    rewrite E. simpl. apply Nat.eqb_refl.
Qed.

Theorem clef_trace_exact ts a :
  (exists s, accepts_trace ClefProductions.rules ts a s = true) <->
  derives ClefProductions.rules ts a 0 (length ts).
Proof. apply trace_exact. Qed.

(**md **The generated relational chart and certificate checker recognize
the same whole-file spans for every imported nonterminal.** *)
Theorem clef_chart_trace_exact ts a :
  In (Surface.Span (original a) 0 (length ts))
     (Surface.recognize (compile ClefProductions.rules) ts) <->
  exists s, accepts_trace ClefProductions.rules ts a s = true.
Proof. rewrite Surface.recognize_exact, normalize_exact. symmetry. apply trace_exact. Qed.

End ClefGrammar.
