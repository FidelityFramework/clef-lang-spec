(** * ClefSpec.Phg.EditorRevision: Design-Time Snapshot, Revision & Proof-View Laws

    Mechanized invariants backing [spec/interactive-development.md] (Tooling &
    Proof View Protocol):
      1. Monotonic [checkGeneration] advancement and immediate invalidation on edit.
      2. Stale-generation rejection ([ContentModified], LSP -32801): a superseded
         check or query can never overwrite a newer snapshot or serve stale facts.
      3. Single-authority 6-state proof verdict classification: every editor display
         state is a total, deterministic projection of CCS/Baker's typed discharge
         verdict ([DispProved] iff CCS proved non-vacuously at [PhaseSource]).

    Zero axioms. Verified via [rocqchk -norec -o] through [build.ps1].
*)

From Stdlib Require Import Arith Bool List Lia.
Import ListNotations.

From ClefSpec.Phg Require Import PhgInvariants.

Module EditorRevision.

(* ============================================================================ *)
(* 1. Monotonic Revision & Stale-Generation Rejection (ContentModified -32801)  *)
(* ============================================================================ *)

Record EditorState (Snap : Type) : Type := mkEditorState {
  es_gen     : nat;
  es_current : option (nat * Snap)
}.

Arguments mkEditorState {Snap} _ _.
Arguments es_gen {Snap} _.
Arguments es_current {Snap} _.

Definition state_wf {Snap : Type} (st : EditorState Snap) : Prop :=
  match es_current st with
  | None => True
  | Some (g, _) => g = es_gen st
  end.

Definition init_editor {Snap : Type} : EditorState Snap :=
  mkEditorState 0 None.

(** Any source, manifest, or target edit atomically bumps [es_gen] and clears
    [es_current] immediately so no stale snapshot or proof receipt can be served. *)
Definition on_edit {Snap : Type} (st : EditorState Snap) : EditorState Snap :=
  mkEditorState (S (es_gen st)) None.

(** Committing a completed check from generation [req_gen] succeeds iff
    [req_gen = es_gen st]; superseded checks are discarded without mutating state. *)
Definition commit_check {Snap : Type}
    (req_gen : nat) (snap : Snap) (st : EditorState Snap) : bool * EditorState Snap :=
  if req_gen =? es_gen st then
    (true, mkEditorState (es_gen st) (Some (req_gen, snap)))
  else
    (false, st).

Inductive QueryReply (A : Type) : Type :=
| QOk (value : A)
| QContentModified     (* LSP -32801: requested generation <> current generation *)
| QNotReady.           (* invalidated / check in flight *)

Arguments QOk {A} _.
Arguments QContentModified {A}.
Arguments QNotReady {A}.

Definition serve_query {Snap A : Type}
    (req_gen : nat) (proj : Snap -> A) (st : EditorState Snap) : QueryReply A :=
  if req_gen =? es_gen st then
    match es_current st with
    | Some (_, snap) => QOk (proj snap)
    | None => QNotReady
    end
  else
    QContentModified.

Theorem on_edit_bumps_gen_and_invalidates :
  forall (Snap : Type) (st : EditorState Snap),
    es_gen (on_edit st) = S (es_gen st) /\
    es_current (on_edit st) = None /\
    state_wf (on_edit st).
Proof.
  intros Snap st. unfold on_edit, state_wf. simpl.
  split; [reflexivity |].
  split; [reflexivity | exact I].
Qed.

Theorem commit_check_preserves_wf :
  forall (Snap : Type) req_gen (snap : Snap) (st : EditorState Snap),
    state_wf st ->
    state_wf (snd (commit_check req_gen snap st)).
Proof.
  intros Snap req_gen snap st Hwf.
  unfold commit_check, state_wf in *.
  destruct (Nat.eqb_spec req_gen (es_gen st)) as [Heq | _]; simpl; [exact Heq | exact Hwf].
Qed.

(** A superseded check from generation [g_old < es_gen st] (for instance after
    [on_edit]) is ALWAYS rejected and leaves the editor state unchanged. *)
Theorem superseded_commit_rejected :
  forall (Snap : Type) g_old (snap : Snap) (st : EditorState Snap),
    g_old < es_gen st ->
    commit_check g_old snap st = (false, st).
Proof.
  intros Snap g_old snap st Hlt.
  unfold commit_check.
  destruct (Nat.eqb_spec g_old (es_gen st)) as [Heq | _]; [lia | reflexivity].
Qed.

(** Any query referencing a stale generation [req_gen <> es_gen st] receives
    [QContentModified] (LSP -32801) and never exposes a newer or invalidated snapshot. *)
Theorem stale_query_returns_content_modified :
  forall (Snap A : Type) req_gen (proj : Snap -> A) (st : EditorState Snap),
    req_gen <> es_gen st ->
    serve_query req_gen proj st = QContentModified.
Proof.
  intros Snap A req_gen proj st Hne.
  unfold serve_query.
  destruct (Nat.eqb_spec req_gen (es_gen st)) as [Heq | _]; [contradiction | reflexivity].
Qed.

(** After an edit, querying the pre-edit generation returns [QContentModified]
    and querying the new generation before commit returns [QNotReady]. *)
Theorem edit_invalidates_old_and_new_queries :
  forall (Snap A : Type) (proj : Snap -> A) (st : EditorState Snap),
    serve_query (es_gen st) proj (on_edit st) = QContentModified /\
    serve_query (es_gen (on_edit st)) proj (on_edit st) = QNotReady.
Proof.
  intros Snap A proj st. split.
  - apply stale_query_returns_content_modified. unfold on_edit. simpl. lia.
  - unfold serve_query, on_edit. simpl. rewrite Nat.eqb_refl. reflexivity.
Qed.

(* ============================================================================ *)
(* 2. Single-Authority 6-State Proof Verdict Classification                     *)
(* ============================================================================ *)

Inductive ProofPhase : Type :=
| PhaseSource
| PhaseLowering.

Inductive CcsObligationVerdict : Type :=
| CcsProved
| CcsRefuted
| CcsVacuousPremises
| CcsValidWithoutPremises
| CcsIgnoresParticipants
| CcsPending
| CcsUndecided
| CcsNotDispatched.   (* compiler errors prevented discharge *)

Inductive DisplayProofState : Type :=
| DispProved
| DispRefuted
| DispVacuous
| DispPending
| DispUnknown
| DispNotDispatched.

Definition classify_verdict (v : CcsObligationVerdict) : DisplayProofState :=
  match v with
  | CcsProved                => DispProved
  | CcsRefuted               => DispRefuted
  | CcsVacuousPremises       => DispVacuous
  | CcsValidWithoutPremises  => DispVacuous
  | CcsIgnoresParticipants   => DispVacuous
  | CcsPending               => DispPending
  | CcsUndecided             => DispUnknown
  | CcsNotDispatched         => DispNotDispatched
  end.

(** Mapping from CCS design-time verdicts to [PhgInvariants.DischargeVerdict]:
    only [CcsProved] maps to [VProved] and only [CcsRefuted] maps to [VRefuted];
    all vacuous, pending, undecided, or not-dispatched outcomes remain [VUnknown]
    (never silently promoted to proved). *)
Definition to_discharge_verdict (v : CcsObligationVerdict) : PhgInvariants.DischargeVerdict :=
  match v with
  | CcsProved  => PhgInvariants.VProved
  | CcsRefuted => PhgInvariants.VRefuted
  | _          => PhgInvariants.VUnknown
  end.

Record ProofViewStatus : Type := mkProofViewStatus {
  pvs_phase   : ProofPhase;
  pvs_state   : DisplayProofState;
  pvs_verdict : CcsObligationVerdict
}.

Definition project_source_status (v : CcsObligationVerdict) : ProofViewStatus :=
  mkProofViewStatus PhaseSource (classify_verdict v) v.

(** Exact single-authority soundness laws:
    1. [DispProved] is displayed iff CCS discharged [CcsProved] (and [to_discharge_verdict = VProved]).
    2. Vacuous verdicts ([CcsVacuousPremises], [CcsValidWithoutPremises], [CcsIgnoresParticipants])
       ALWAYS display [DispVacuous] and NEVER promote to [DispProved] or [VProved].
    3. Every design-time status carries [PhaseSource] (never claims [PhaseLowering]). *)
Theorem editor_proof_verdict_sound :
  (forall v, classify_verdict v = DispProved <-> v = CcsProved) /\
  (forall v, classify_verdict v = DispProved <-> to_discharge_verdict v = PhgInvariants.VProved) /\
  (forall v,
    (v = CcsVacuousPremises \/ v = CcsValidWithoutPremises \/ v = CcsIgnoresParticipants) ->
    classify_verdict v = DispVacuous /\ to_discharge_verdict v = PhgInvariants.VUnknown) /\
  (forall v, pvs_phase (project_source_status v) = PhaseSource /\
             pvs_phase (project_source_status v) <> PhaseLowering).
Proof.
  split; [intros []; split; intro H; try reflexivity; discriminate |].
  split; [intros []; split; intro H; try reflexivity; discriminate |].
  split; [intros v [-> | [-> | ->]]; split; reflexivity |].
  intros v. unfold project_source_status. simpl.
  split; [reflexivity | discriminate].
Qed.

End EditorRevision.
