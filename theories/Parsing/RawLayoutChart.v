From ClefSpec.Parsing Require Import RawLayout FilteredEdit.
Import ListNotations.

Module RawLayoutChart.
Definition clear (st:RawLayout.context) := RawLayout.Context
  (RawLayout.at_start st) (RawLayout.has_module st) (RawLayout.layout st) [] (RawLayout.overflowed st).
Definition suffix (cp:RawLayout.cursor) := Some (RawLayout.Cursor (clear (RawLayout.saved cp)) (RawLayout.partial cp)).
Definition prefix (cp:RawLayout.cursor) := rev (RawLayout.emitted (RawLayout.saved cp)).

Lemma split_exact cp : RawLayout.prepend (prefix cp) (suffix cp) = Some cp.
Proof. destruct cp as [[first m s out bad] back]. unfold RawLayout.prepend,RawLayout.prepend_context,
  prefix,suffix,clear. cbn [RawLayout.saved RawLayout.partial RawLayout.emitted RawLayout.layout
  RawLayout.overflowed RawLayout.at_start RawLayout.has_module option_map app].
  rewrite rev_involutive. reflexivity. Qed.

Lemma emit_exact pre cp tail : RawLayout.advance RawLayout.start pre=Some cp ->
  RawLayout.project (pre++tail) =
  option_map (fun '(out,v,b)=>(prefix cp++out,v,b))
    (RawLayout.finish (RawLayout.advance (suffix cp) tail)).
Proof. intro H. rewrite <- RawLayout.checkpoint_exact,H,<- (split_exact cp),
  RawLayout.prepend_advance,RawLayout.prepend_finish. reflexivity. Qed.

Definition parsed g (answer:option (list nat*bool*bool)) :=
  option_map (fun '(ids,v,b)=>(PersistentJoin.recognize g (FilteredEdit.tokens ids),length ids,v,b)) answer.
Definition prepare g pre : list nat -> option (list Surface.span*nat*bool*bool) :=
  match RawLayout.advance RawLayout.start pre with None=>fun _=>None | Some cp =>
    let resume := PrefixFrontier.checkpoint g (FilteredEdit.tokens (prefix cp)) in
    let offset := length (prefix cp) in
    fun tail=>option_map (fun '(out,v,b)=>(resume (FilteredEdit.tokens out),offset + length out,v,b))
      (RawLayout.finish (RawLayout.advance (suffix cp) tail)) end.
Definition observes x n (v b:bool) (result:option (list Surface.span*nat*bool*bool)) :=
  exists spans,result=Some(spans,n,v,b) /\ In x spans.
Lemma invalid_stays bs : RawLayout.advance None bs = None.
Proof. induction bs;[reflexivity|apply IHbs]. Qed.
(**md **A byte edit after a cached prefix preserves the fresh chart,
layout validity and numeric overflow observations.** The prefix may end in
the middle of a physical line. Only completed lines have emitted tokens. *)
Theorem edit_exact g pre tail x n v b :
  observes x n v b (prepare g pre tail) <->
  observes x n v b (parsed g (RawLayout.project (pre++tail))).
Proof.
  unfold prepare. destruct (RawLayout.advance RawLayout.start pre) as [cp|] eqn:E.
  - rewrite (emit_exact _ _ _ E). unfold parsed.
    destruct (RawLayout.finish (RawLayout.advance (suffix cp) tail)) as [[[ids ok] bad]|];[|reflexivity].
    unfold observes. cbn [option_map]. unfold FilteredEdit.tokens. rewrite map_app,length_app.
    split; intros [spans [H I]]; injection H as <- <- <- <-;
      eexists; split; [reflexivity| |reflexivity|]; rewrite PrefixFrontier.checkpoint_exact in *;exact I.
  - rewrite <- RawLayout.checkpoint_exact,E,invalid_stays. reflexivity.
Qed.
(**md **A repaired root witnesses an implementation-file derivation of
the full filtered token stream in the pinned source grammar.** Both numeric
and layout flags remain available when the grammar still derives a root. *)
Theorem implementation_file pre tail ids v b :
  RawLayout.project (pre++tail) = Some(ids,v,b) ->
  let ts := FilteredEdit.tokens ids in
  observes (VerifiedFiles.root ts) (length ids) v b
    (prepare (Normalize.compile ClefProductions.rules) pre tail) <->
  Normalize.derives ClefProductions.rules ts ClefProductions.implementationFile 0 (length ts).
Proof.
  intros P ts. rewrite edit_exact,P. unfold parsed,observes;cbn [option_map].
  rewrite <- VerifiedFiles.whole_file_exact. unfold VerifiedFiles.recognize.
  rewrite PersistentJoin.chart_exact. fold ts.
  split; [intros [spans [E H]];injection E as <-;exact H|].
  intro H; eexists;auto.
Qed.
End RawLayoutChart.

