From ClefSpec.Parsing Require Import FilteredEdit BlockLayout.
Import ListNotations.

Module LayoutChartEdit.
Definition chart := list Surface.span.
Definition parsed g (answer:option (list nat * bool)) : option (chart * bool) :=
  option_map (fun '(ids,ok) => (PersistentJoin.recognize g (FilteredEdit.tokens ids),ok)) answer.

Definition prepare g m pre : list BlockLayout.line -> option (chart*bool) :=
  match BlockLayout.prepare m pre with
  | None => fun _ => None
  | Some (ids,s) =>
    let parse_suffix := PrefixFrontier.checkpoint g (FilteredEdit.tokens ids) in
    fun tail => option_map (fun '(more,ok) => (parse_suffix (FilteredEdit.tokens more),ok))
      (BlockLayout.continuation m (Some ([],s)) tail)
  end.

Definition observed (x:Surface.span) (ok:bool) (a:option (chart*bool)) :=
  exists spans, a=Some (spans,ok) /\ In x spans.

(**md **Reusing both checkpoints after an edit preserves every chart span
and the layout validity flag.** Virtual tokens emitted at dedent or EOF
belong to the new suffix. They are recomputed from the saved layout stack. *)
Theorem edit_exact g m pre tail x ok :
  observed x ok (prepare g m pre tail) <->
  observed x ok (parsed g (BlockLayout.project m (pre++tail))).
Proof.
  rewrite <- BlockLayout.resume_exact. unfold prepare,parsed.
  destruct (BlockLayout.prepare m pre) as [[ids s]|]; [|reflexivity].
  unfold BlockLayout.continuation.
  destruct (BlockLayout.advance tail s) as [[out t]|]; [|reflexivity].
  destruct (BlockLayout.finish m t) as [[last flag]|]; [|reflexivity].
  unfold observed. cbn [option_map app].
  unfold FilteredEdit.tokens. rewrite !map_app.
  split; intros [spans [E H]]; injection E as <- <-;
    eexists; split; [reflexivity| |reflexivity|].
  - rewrite PrefixFrontier.checkpoint_exact in *; exact H.
  - rewrite PrefixFrontier.checkpoint_exact in *; exact H.
Qed.
End LayoutChartEdit.

