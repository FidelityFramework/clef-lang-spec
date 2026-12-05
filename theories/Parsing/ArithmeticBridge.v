From ClefSpec.Parsing Require Export Specialize.
Import ListNotations.
Module ArithmeticBridge.
Import Tiers.

Definition lexstep t := match t with
| Value i => advance i 0 | Op 0 i => advance i 1
| Op 1 i => advance i 2 | Op (S (S _)) i => fun _ => None end.

Fixpoint drive w s (k : state -> option tree) :=
  match w with [] => k s | t::ts =>
    match lexstep t s with None => None | Some v => drive ts v k end end.
Definition ready (k : pending -> tree -> option tree) s :=
  match s with Need _ _ => None | Have a t => k a t end.
Lemma drive_app u v s k : drive (u++v) s k = drive u s (fun z => drive v z k).
Proof. revert s. induction u; intros; simpl; auto. destruct (lexstep a s); auto. Qed.

Definition bind {A B} (x : option A) (f : A -> option B) :=
  match x with None => None | Some v => f v end.
Lemma drive_atom w a m k :
  drive (map lift (map lift w)) (Need a m) (ready k) =
    bind (parser [] w) (fun t => k a (plug m t)).
Proof. destruct w as [|[i|n i] [|[j|n' j] tail]]; reflexivity. Qed.

Lemma drive_ext w s k l : (forall z, k z = l z) -> drive w s k = drive w s l.
Proof. revert s. induction w; intros; simpl; auto. destruct (lexstep a s); auto. Qed.

Lemma times_ready rs k s : drive (map lift (tails rs)) s (ready k) =
  ready (fun b u => drive (map lift (tails rs)) (Have b u) (ready k)) s.
Proof. destruct rs as [|[i w] rs]; destruct s; reflexivity. Qed.

Definition left_fold t ws := assemble Left t ws.
Lemma times_tails rs a t k :
  drive (map lift (tails rs)) (Have a t) (ready k) =
  bind (traverse (parser []) rs) (fun ws => k a (left_fold t ws)).
Proof.
  revert t. induction rs as [|[i w] rs IH]; intros t; [reflexivity|].
  cbn [tails map]. rewrite map_app. cbn [drive lexstep advance lift]. rewrite drive_app.
  rewrite (drive_ext _ _ _ _ (times_ready rs k)).
  rewrite drive_atom. cbn [traverse]. destruct (parser [] w); cbn [bind plug]; auto.
  rewrite IH. destruct (traverse (parser []) rs); reflexivity.
Qed.





Lemma parser_step a lev w : parser (a::lev) w =
  let '(h,r) := cut w in
  match parser lev h, traverse (parser lev) r with
  | Some t, Some ws => Some (assemble a t ws) | _, _ => None end.
Proof. reflexivity. Qed.

Lemma drive_term w a k :
  drive (map lift w) (Need a None) (ready k) =
  bind (parser [Left] w) (fun t => k a t).
Proof.
  pose proof (stitch_cut w) as D. destruct (cut w) as [h rs] eqn:C.
  cbn [fst snd] in D. rewrite parser_step, C.
  rewrite <- D at 1. unfold stitch. rewrite map_app, drive_app.
  rewrite (drive_ext _ _ _ _ (times_ready rs k)), drive_atom.
  fold (parser []). destruct (parser [] h) as [t|]; [|reflexivity].
  cbn [bind plug ready]. rewrite times_tails.
  destruct (traverse (parser []) rs); reflexivity.
Qed.

Lemma plus_ready rs k s : drive (tails rs) s (ready k) =
  ready (fun b u => drive (tails rs) (Have b u) (ready k)) s.
Proof. destruct rs as [|[i w] rs]; destruct s; reflexivity. Qed.

Lemma plus_tails rs a t :
  drive (tails rs) (Have a t) finish =
  bind (traverse (parser [Left]) rs) (fun ws => Some (left_fold (plug a t) ws)).
Proof.
  revert a t. induction rs as [|[i w] rs IH]; intros a t; [reflexivity|].
  cbn [tails drive lexstep advance]. rewrite drive_app.
  change finish with (ready (fun b u => Some (plug b u))).
  rewrite (drive_ext _ _ _ _ (plus_ready rs _)), drive_term.
  cbn [traverse]. destruct (parser [Left] w); [|reflexivity]. cbn [bind].
  change (ready (fun b u => Some (plug b u))) with finish.
  rewrite IH. destruct (traverse (parser [Left]) rs); reflexivity.
Qed.

Theorem two_tier_scanner w :
  parser [Left;Left] w = drive w (Need None None) finish.
Proof.
  pose proof (stitch_cut w) as D. destruct (cut w) as [h rs] eqn:C.
  cbn [fst snd] in D. rewrite parser_step, C.
  rewrite <- D at 1. unfold stitch. rewrite drive_app.
  change finish with (ready (fun b u => Some (plug b u))).
  rewrite (drive_ext _ _ _ _ (plus_ready rs _)), drive_term.
  fold (parser [Left]). destruct (parser [Left] h); [|reflexivity]. cbn [bind].
  change (ready (fun b u => Some (plug b u))) with finish.
  rewrite plus_tails. destruct (traverse (parser [Left]) rs); reflexivity.
Qed.




(**md The atom, addition and multiplication classes may have any three distinct
source tags. Unknown tags map to an operator above both declared tiers. The
zero-tier parser rejects that operator, wherever it occurs. Renaming a tag
preserves the source position and the token ordinal used in each tree. *)
Record tags := Tags { value_tag : nat; plus_tag : nat; times_tag : nat }.
Definition distinct d :=
  value_tag d <> plus_tag d /\ value_tag d <> times_tag d /\ plus_tag d <> times_tag d.
Definition valid d := negb ((value_tag d =? plus_tag d) ||
  (value_tag d =? times_tag d) || (plus_tag d =? times_tag d)).
Lemma valid_exact d : valid d = true <-> distinct d.
Proof. unfold valid, distinct. rewrite Bool.negb_true_iff, !Bool.orb_false_iff,
  !Nat.eqb_neq. tauto. Qed.

Definition classify d n :=
  if n =? value_tag d then 0 else if n =? plus_tag d then 1
  else if n =? times_tag d then 2 else 3.
Definition normalize d t := Tok (classify d (kind t)) (line t) (column t).
Definition annotated i n := match n with
  | 0 => Value i | 1 => Op 0 i | 2 => Op 1 i | _ => Op 2 i end.
Fixpoint tokenize i (ts : list token) := match ts with
  | [] => [] | t::xs => annotated i (kind t) :: tokenize (S i) xs end.
Definition generated ts := parser [Left;Left] (tokenize 0 ts).
Definition compile d : option (list token -> option tree) :=
  if valid d then Some (fun ts => generated (map (normalize d) ts)) else None.
Lemma compile_rejects d : compile d = None <-> ~ distinct d.
Proof. unfold compile. rewrite <- valid_exact. destruct (valid d); split; congruence. Qed.

Lemma annotated_step i n s : lexstep (annotated i n) s = advance i n s.
Proof. destruct n as [|[|[|n]]]; destruct s; reflexivity. Qed.
Lemma drive_scan ts i s :
  drive (tokenize i ts) s finish = bind (scan i ts s) finish.
Proof. revert i s. induction ts as [|t ts IH]; intros; [reflexivity|].
  cbn [tokenize drive scan]. rewrite annotated_step. destruct (advance i (kind t) s); auto. Qed.

(**md
**Two left-associative precedence tiers compute the arithmetic scanner's exact optional tree.**

Equality includes rejection and preserves the ordinal of every operand and operator. *)
Theorem generated_parse ts : generated ts = parse ts.
Proof. unfold generated. rewrite two_tier_scanner, drive_scan. reflexivity. Qed.

Theorem compile_distinct d : distinct d -> exists f, compile d = Some f.
Proof. intro D. apply valid_exact in D. unfold compile. rewrite D. eauto. Qed.

Theorem compiled_parse d f : compile d = Some f -> forall ts,
  f ts = parse (map (normalize d) ts).
Proof. unfold compile. destruct (valid d); [intros [= <-]; intro ts; apply generated_parse|discriminate]. Qed.

(**md **For arbitrary distinct source tags, the generated parser selects exactly the full-span chart witness.** *)
Theorem compiled_chart_iff d f ts w : compile d = Some f ->
  (f ts = Some w <-> exists p, symbol p = expr /\ first p = 0 /\ last p = length ts /\
    In (p,w) (closure arithmetic (map (normalize d) ts))).
Proof. intro C. rewrite (compiled_parse _ _ C), parse_chart_iff, length_map. reflexivity. Qed.

Corollary generated_chart_iff ts w : generated ts = Some w <->
  exists p, symbol p = expr /\ first p = 0 /\ last p = length ts /\
    In (p,w) (closure arithmetic ts).
Proof. rewrite generated_parse. apply parse_chart_iff. Qed.

Definition example_tags := Tags 7 9 4.
Definition example_run ks := bind (compile example_tags)
  (fun f => f (map (fun k => Tok k 0 0) ks)).
Example renamed_left_chain : example_run [7;9;7;9;7] =
  Some (Fork 3 (Fork 1 (Tip 0) (Tip 2)) (Tip 4)).
Proof. reflexivity. Qed.
Example renamed_mixed : example_run [7;9;7;4;7] =
  Some (Fork 1 (Tip 0) (Fork 3 (Tip 2) (Tip 4))).
Proof. reflexivity. Qed.
Example renamed_malformed : example_run [] = None /\ example_run [7;9] = None /\
  example_run [7;100;7] = None /\ example_run [7;7] = None.
Proof. repeat split. Qed.
Example duplicate_rejected : compile (Tags 7 9 9) = None.
Proof. reflexivity. Qed.

End ArithmeticBridge.
