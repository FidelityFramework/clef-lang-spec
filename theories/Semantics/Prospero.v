(** * ClefSpec.Semantics.Prospero: Prospero Non-Blocking Supervision & Olivier Actor Lifecycle

    Zero-axiom, non-vacuous Rocq 9.1 formalization of [spec/prospero-supervision.md]:
    - §2: one-to-one [Inductive] mirrors (case for case, in declaration order) of the closed
      lifecycle vocabulary: [SlotState], [StopSeverity], [IncarnationFate], [RpcFault],
      [RpcOwnedFault], [RestartStrategy], [SupervisorDirective], [ControlEventKind], [CancelResult].
    - §2 rules 1-4: [StopSeverity] monotone join, [IncarnationFate] write-once first-claim,
      [SlotRetired] absorption, and the closed admitted [SlotState] transition table.
    - §3: dual-handle staleness check of an [IncarnationToken] [(BootEpoch, Slot, Gen)].
    - §5: the pure control-plane step [prospero_step] and its fold [prospero_run].
    - §6: generation saturation to permanent [SlotRetired] (no wrap to [0]).
    - §7: two-stage non-blocking quiescence over the 3-op [PlatformAsync] model
      ([submit] / [cancel -> QuiescedNow | CancelPending] / [onComplete]).
    - §8: reserve/commit bounded-send credit conservation (slab freed before credit returned).
    - [spec/synchronous-rpc-liveness.md]: epoch-keyed [replyTable] exact-once resolution.
    - [spec/scheduler-contract.md] §7: single-core cooperative replay determinism.
*)

From Stdlib Require Import Bool Arith Lia List.
Import ListNotations.

Module Prospero.

(* ============================================================================ *)
(* 1. Closed Lifecycle Vocabulary (§2) — one-to-one, declaration order          *)
(* ============================================================================ *)

Inductive SlotState : Type :=
  | SlotVacant
  | SlotInitializing
  | SlotActive
  | SlotQuarantined
  | SlotDown
  | SlotRetired.

Inductive StopSeverity : Type :=
  | StopUnrequested
  | StopGraceful
  | StopBudgetFault
  | StopEscalatedKill.

Inductive IncarnationFate : Type :=
  | FatePending
  | FateCompleted
  | FateCrashed
  | FateBudgetFault
  | FateStopped.

Inductive RpcFault : Type :=
  | RpcTimeout
  | RpcCalleeCrashed
  | RpcCalleeStopped
  | RpcBudgetFault
  | RpcAdmissionRefused.

Inductive RpcOwnedFault (Req : Type) : Type :=
  | RpcOwnedTimeout (req : Req)
  | RpcOwnedCalleeCrashed (req : Req)
  | RpcOwnedCalleeStopped (req : Req)
  | RpcOwnedBudgetFault (req : Req)
  | RpcOwnedAdmissionRefused (req : Req).

Inductive RestartStrategy : Type :=
  | OneForOne
  | OneForAll
  | RestForOne
  | Temporary.

Inductive SupervisorDirective : Type :=
  | DirRestart
  | DirStop
  | DirEscalate
  | DirRetire.

Inductive ControlEventKind : Type :=
  | EvtTurnFault
  | EvtBudgetFault
  | EvtRestart
  | EvtRetire
  | EvtEscalate
  | EvtQuarantine
  | EvtAdmissionRefused
  | EvtBootReset.

Inductive CancelResult : Type :=
  | QuiescedNow
  | CancelPending.

(** [RpcOwnedFault] erases to [RpcFault] case for case, returning the request. *)
Definition owned_fault_kind {Req : Type} (f : RpcOwnedFault Req) : RpcFault * Req :=
  match f with
  | RpcOwnedTimeout _ r => (RpcTimeout, r)
  | RpcOwnedCalleeCrashed _ r => (RpcCalleeCrashed, r)
  | RpcOwnedCalleeStopped _ r => (RpcCalleeStopped, r)
  | RpcOwnedBudgetFault _ r => (RpcBudgetFault, r)
  | RpcOwnedAdmissionRefused _ r => (RpcAdmissionRefused, r)
  end.

(* ============================================================================ *)
(* 2. StopSeverity: total order & monotone join (§2 rule 1)                     *)
(* ============================================================================ *)

Definition severity_rank (s : StopSeverity) : nat :=
  match s with
  | StopUnrequested => 0
  | StopGraceful => 1
  | StopBudgetFault => 2
  | StopEscalatedKill => 3
  end.

Definition severity_le (a b : StopSeverity) : bool :=
  Nat.leb (severity_rank a) (severity_rank b).

(** Join = maximum in declaration order; lower-or-equal requests are no-ops. *)
Definition severity_join (cur req : StopSeverity) : StopSeverity :=
  if Nat.ltb (severity_rank cur) (severity_rank req) then req else cur.

Lemma severity_le_refl : forall s, severity_le s s = true.
Proof. intros []; reflexivity. Qed.

Lemma severity_le_trans : forall a b c,
  severity_le a b = true -> severity_le b c = true -> severity_le a c = true.
Proof.
  intros a b c H1 H2. unfold severity_le in *.
  apply Nat.leb_le in H1. apply Nat.leb_le in H2. apply Nat.leb_le. lia.
Qed.

Theorem severity_le_total : forall a b,
  severity_le a b = true \/ severity_le b a = true.
Proof. intros [] []; cbn; auto. Qed.

Theorem severity_le_antisym : forall a b,
  severity_le a b = true -> severity_le b a = true -> a = b.
Proof. intros [] []; cbn; intros; congruence. Qed.

Theorem prospero_severity_monotone : forall cur req,
  severity_le cur (severity_join cur req) = true /\
  severity_le req (severity_join cur req) = true /\
  (severity_le req cur = true -> severity_join cur req = cur) /\
  (severity_le req cur = false -> severity_join cur req = req).
Proof. intros [] []; cbn; repeat split; intros; congruence. Qed.

Definition apply_stop_requests (cur : StopSeverity) (reqs : list StopSeverity) : StopSeverity :=
  fold_left severity_join reqs cur.

Theorem prospero_severity_fold_monotone : forall reqs cur,
  severity_le cur (apply_stop_requests cur reqs) = true.
Proof.
  induction reqs as [|r rs IH]; intros cur; cbn.
  - apply severity_le_refl.
  - eapply severity_le_trans.
    + apply (proj1 (prospero_severity_monotone cur r)).
    + apply IH.
Qed.

(* ============================================================================ *)
(* 3. IncarnationFate: write-once atomic first-claim (§2 rule 2)                *)
(* ============================================================================ *)

Definition fate_is_pending (f : IncarnationFate) : bool :=
  match f with
  | FatePending => true
  | _ => false
  end.

(** Single atomic first-claim: [(resulting fate, claim won)]. *)
Definition claim_fate (cur proposed : IncarnationFate) : IncarnationFate * bool :=
  if fate_is_pending cur && negb (fate_is_pending proposed)
  then (proposed, true)
  else (cur, false).

Theorem prospero_fate_exclusive :
  (forall cur p,
     fate_is_pending cur = false -> claim_fate cur p = (cur, false)) /\
  (forall p1 p2 f1 ok1 f2 ok2,
     claim_fate FatePending p1 = (f1, ok1) ->
     claim_fate f1 p2 = (f2, ok2) ->
     ok1 && ok2 = false /\
     (ok1 = true -> f2 = p1 /\ fate_is_pending f2 = false)).
Proof.
  split.
  - intros cur p H. unfold claim_fate. rewrite H. reflexivity.
  - intros [] [] f1 ok1 f2 ok2 H1 H2; cbn in H1; inversion H1; subst;
      cbn in H2; inversion H2; subst; cbn;
      split; intros; try split; try reflexivity; try congruence.
Qed.

(* ============================================================================ *)
(* 4. Permitted SlotState transitions (§2 rule 4)                               *)
(* ============================================================================ *)

Definition slot_transition_admitted (from to : SlotState) : bool :=
  match from, to with
  | SlotVacant, SlotInitializing => true
  | SlotInitializing, SlotActive => true
  | SlotActive, SlotQuarantined => true
  | SlotInitializing, SlotQuarantined => true
  | SlotQuarantined, SlotDown => true
  | SlotQuarantined, SlotInitializing => true
  | SlotQuarantined, SlotRetired => true
  | SlotDown, SlotInitializing => true
  | SlotDown, SlotRetired => true
  | _, _ => false
  end.

Theorem slot_transition_retired_closed : forall to,
  slot_transition_admitted SlotRetired to = false.
Proof. intros []; reflexivity. Qed.

(* ============================================================================ *)
(* 5. Per-slot control-plane header & the pure Prospero step (§5, §6, §7)       *)
(* ============================================================================ *)

Record SlotCtl : Type := mkSlotCtl {
  sc_epoch : nat;          (* current BootEpoch *)
  sc_state : SlotState;
  sc_severity : StopSeverity;
  sc_fate : IncarnationFate;
  sc_gen : nat;
  sc_teardown : nat;       (* teardownCount: armed external ResumptionEdges *)
  sc_exec_active : bool    (* a DCont turn is between dispatch and its next cut *)
}.

Definition set_state (s : SlotCtl) (st : SlotState) : SlotCtl :=
  mkSlotCtl (sc_epoch s) st (sc_severity s) (sc_fate s) (sc_gen s) (sc_teardown s) (sc_exec_active s).

Definition set_severity (s : SlotCtl) (sv : StopSeverity) : SlotCtl :=
  mkSlotCtl (sc_epoch s) (sc_state s) sv (sc_fate s) (sc_gen s) (sc_teardown s) (sc_exec_active s).

Definition set_fate (s : SlotCtl) (f : IncarnationFate) : SlotCtl :=
  mkSlotCtl (sc_epoch s) (sc_state s) (sc_severity s) f (sc_gen s) (sc_teardown s) (sc_exec_active s).

Definition set_teardown (s : SlotCtl) (n : nat) : SlotCtl :=
  mkSlotCtl (sc_epoch s) (sc_state s) (sc_severity s) (sc_fate s) (sc_gen s) n (sc_exec_active s).

Definition set_exec (s : SlotCtl) (b : bool) : SlotCtl :=
  mkSlotCtl (sc_epoch s) (sc_state s) (sc_severity s) (sc_fate s) (sc_gen s) (sc_teardown s) b.

(** Both §7 stages complete: no turn executing and [teardownCount = 0]. *)
Definition quiescence_complete (s : SlotCtl) : bool :=
  negb (sc_exec_active s) && Nat.eqb (sc_teardown s) 0.

Lemma quiescence_complete_false : forall s,
  0 < sc_teardown s \/ sc_exec_active s = true ->
  quiescence_complete s = false.
Proof.
  intros s [H | H]; unfold quiescence_complete.
  - replace (Nat.eqb (sc_teardown s) 0) with false
      by (symmetry; apply Nat.eqb_neq; lia).
    apply andb_false_r.
  - rewrite H. reflexivity.
Qed.

Definition fresh_incarnation (s : SlotCtl) (gen : nat) : SlotCtl :=
  mkSlotCtl (sc_epoch s) SlotInitializing StopUnrequested FatePending gen 0 false.

(** §6: a restart at [gen >= max_gen] saturates to permanent [SlotRetired]. *)
Definition restart_slot (max_gen : nat) (s : SlotCtl) : SlotCtl :=
  if Nat.leb max_gen (sc_gen s)
  then set_state s SlotRetired
  else fresh_incarnation s (S (sc_gen s)).

Inductive ControlEvent : Type :=
  | EvSpawn
  | EvFirstTurn
  | EvInitFault
  | EvTurnBegin
  | EvTurnCut                         (* stage 1: running turn reached its next cut *)
  | EvFateClaim (f : IncarnationFate)
  | EvStopRequest (sv : StopSeverity)
  | EvSubmit                          (* PlatformAsync.submit: arms an external edge *)
  | EvCancel (r : CancelResult)       (* PlatformAsync.cancel *)
  | EvOnComplete                      (* PlatformAsync.onComplete *)
  | EvQuiesced
  | EvDirective (d : SupervisorDirective) (strat : RestartStrategy).

Definition is_temporary (strat : RestartStrategy) : bool :=
  match strat with
  | Temporary => true
  | _ => false
  end.

Definition dec_teardown (s : SlotCtl) : SlotCtl :=
  set_teardown s (Nat.pred (sc_teardown s)).

Definition prospero_step (max_gen : nat) (ev : ControlEvent) (s : SlotCtl) : SlotCtl :=
  match sc_state s with
  | SlotRetired => s
  | SlotVacant =>
      match ev with
      | EvSpawn => fresh_incarnation s (sc_gen s)
      | _ => s
      end
  | SlotInitializing =>
      match ev with
      | EvFirstTurn =>
          (* A stop requested during initialization pre-empts activation (§2 Init -> Quarantined). *)
          if Nat.ltb 0 (severity_rank (sc_severity s))
          then set_exec (set_state s SlotQuarantined) false
          else set_state s SlotActive
      | EvInitFault =>
          set_state (set_fate s (fst (claim_fate (sc_fate s) FateCrashed))) SlotQuarantined
      | EvSubmit => set_teardown s (S (sc_teardown s))
      | EvCancel QuiescedNow => dec_teardown s
      | EvCancel CancelPending => s
      | EvOnComplete => dec_teardown s
      | EvStopRequest sv => set_severity s (severity_join (sc_severity s) sv)
      | _ => s
      end
  | SlotActive =>
      match ev with
      | EvTurnBegin => set_exec s true
      | EvTurnCut => set_exec s false
      | EvSubmit => set_teardown s (S (sc_teardown s))
      | EvCancel QuiescedNow => dec_teardown s
      | EvCancel CancelPending => s
      | EvOnComplete => dec_teardown s
      | EvFateClaim f =>
          if snd (claim_fate (sc_fate s) f)
          then set_state (set_fate s f) SlotQuarantined
          else s
      | EvStopRequest sv =>
          if Nat.ltb 0 (severity_rank (severity_join (sc_severity s) sv))
          then set_state (set_severity s (severity_join (sc_severity s) sv)) SlotQuarantined
          else s
      | _ => s
      end
  | SlotQuarantined =>
      match ev with
      | EvTurnCut => set_exec s false
      | EvCancel QuiescedNow => dec_teardown s
      | EvCancel CancelPending => s
      | EvOnComplete => dec_teardown s
      | EvFateClaim f => set_fate s (fst (claim_fate (sc_fate s) f))
      | EvStopRequest sv => set_severity s (severity_join (sc_severity s) sv)
      | EvQuiesced => if quiescence_complete s then set_state s SlotDown else s
      | EvDirective DirRestart strat =>
          if quiescence_complete s && negb (is_temporary strat)
          then restart_slot max_gen s
          else s
      | EvDirective DirRetire _ =>
          if quiescence_complete s then set_state s SlotRetired else s
      | _ => s
      end
  | SlotDown =>
      match ev with
      | EvDirective DirRestart strat =>
          if is_temporary strat then s else restart_slot max_gen s
      | EvDirective DirRetire _ => set_state s SlotRetired
      | EvDirective DirStop strat =>
          if is_temporary strat then set_state s SlotRetired else s
      | _ => s
      end
  end.

Definition prospero_run (max_gen : nat) (evs : list ControlEvent) (s : SlotCtl) : SlotCtl :=
  fold_left (fun acc ev => prospero_step max_gen ev acc) evs s.

Ltac prospero_cases :=
  repeat match goal with
         | |- context [if ?c then _ else _] => destruct c eqn:?
         end.

(** Every step is either a self-loop on [SlotState] or an admitted §2 transition. *)
Theorem prospero_step_admitted : forall mg ev s,
  sc_state (prospero_step mg ev s) = sc_state s \/
  slot_transition_admitted (sc_state s) (sc_state (prospero_step mg ev s)) = true.
Proof.
  intros mg ev [ep st sv f g td ex].
  destruct st; destruct ev as [| | | | | f' | sv' | | [] | | | [] []];
    unfold prospero_step, restart_slot, set_state, set_severity, set_fate,
      set_teardown, set_exec, dec_teardown, fresh_incarnation, quiescence_complete;
    cbn - [Nat.leb Nat.ltb Nat.eqb];
    prospero_cases; cbn;
    first [left; reflexivity | right; reflexivity].
Qed.

(** §2 rule 3: [SlotRetired] is absorbing. *)
Theorem prospero_retired_absorbing : forall mg s,
  sc_state s = SlotRetired ->
  (forall ev, prospero_step mg ev s = s) /\
  (forall evs, prospero_run mg evs s = s).
Proof.
  intros mg s H.
  assert (Hstep : forall ev, prospero_step mg ev s = s)
    by (intros ev; unfold prospero_step; rewrite H; reflexivity).
  split; [exact Hstep |].
  intros evs. induction evs as [|ev evs IH]; cbn; [reflexivity |].
  rewrite Hstep. exact IH.
Qed.

(** §7: no transition leaves [SlotQuarantined] while [teardownCount > 0] or a turn is
    still executing — every [prospero_step] event keeps the slot quarantined. *)
Theorem prospero_quarantine_requires_zero_teardown : forall mg ev s,
  sc_state s = SlotQuarantined ->
  (0 < sc_teardown s \/ sc_exec_active s = true) ->
  sc_state (prospero_step mg ev s) = SlotQuarantined.
Proof.
  intros mg ev s Hst Hbusy.
  pose proof (quiescence_complete_false s Hbusy) as Hq.
  unfold prospero_step. rewrite Hst.
  destruct ev as [| | | | | f' | sv' | | [] | | | [] []];
    try rewrite Hq; cbn; exact Hst.
Qed.

(** Corollary: leaving [SlotQuarantined] implies both quiescence stages completed. *)
Theorem prospero_quarantine_exit_quiesced : forall mg ev s,
  sc_state s = SlotQuarantined ->
  sc_state (prospero_step mg ev s) <> SlotQuarantined ->
  sc_teardown s = 0 /\ sc_exec_active s = false.
Proof.
  intros mg ev s Hst Hexit.
  destruct (sc_teardown s) as [|n] eqn:Htd; destruct (sc_exec_active s) eqn:Hex.
  - exfalso. apply Hexit. apply prospero_quarantine_requires_zero_teardown; auto.
  - auto.
  - exfalso. apply Hexit. apply prospero_quarantine_requires_zero_teardown; auto.
  - exfalso. apply Hexit. apply prospero_quarantine_requires_zero_teardown; auto. lia.
Qed.

(** [platform-bindings.md] PlatformAsync: every [onComplete] of a live incarnation
    ([SlotInitializing], [SlotActive] or [SlotQuarantined]) delivers its [ResumptionEdge]
    and decrements [teardownCount], including completions during active execution. *)
Theorem prospero_oncomplete_decrements_live : forall mg s,
  sc_state s = SlotInitializing \/ sc_state s = SlotActive \/ sc_state s = SlotQuarantined ->
  sc_teardown (prospero_step mg EvOnComplete s) = Nat.pred (sc_teardown s) /\
  sc_state (prospero_step mg EvOnComplete s) = sc_state s.
Proof.
  intros mg s H. unfold prospero_step.
  destruct H as [H | [H | H]]; rewrite H; cbn; split; [reflexivity | exact H | reflexivity | exact H
    | reflexivity | exact H].
Qed.

(** [platform-bindings.md] PlatformAsync: an immediate [cancel -> QuiescedNow] on a live
    incarnation ([SlotInitializing], [SlotActive] or [SlotQuarantined]) retires the external
    edge immediately and decrements [teardownCount] (floored at 0 via [Nat.pred]), preventing
    a mid-turn cancel from leaving [teardownCount] permanently wedged when the slot later
    enters [SlotQuarantined]; [CancelPending] leaves [teardownCount] armed until completion. *)
Theorem prospero_cancel_quiesced_decrements_live : forall mg s,
  sc_state s = SlotInitializing \/ sc_state s = SlotActive \/ sc_state s = SlotQuarantined ->
  sc_teardown (prospero_step mg (EvCancel QuiescedNow) s) = Nat.pred (sc_teardown s) /\
  sc_state (prospero_step mg (EvCancel QuiescedNow) s) = sc_state s /\
  prospero_step mg (EvCancel CancelPending) s = s.
Proof.
  intros mg s H. unfold prospero_step.
  destruct H as [H | [H | H]]; rewrite H; cbn; repeat split;
    try reflexivity; try exact H.
Qed.

(** §7 NORMATIVE: an [onComplete] is never delivered after the slot has left
    [SlotQuarantined]; post-quiescence / vacant slots ([SlotVacant], [SlotDown],
    [SlotRetired]) treat a stray completion as inert. *)
Theorem prospero_oncomplete_post_quiescence_inert : forall mg s,
  sc_state s = SlotVacant \/ sc_state s = SlotDown \/ sc_state s = SlotRetired ->
  prospero_step mg EvOnComplete s = s.
Proof.
  intros mg s H. unfold prospero_step.
  destruct H as [H | [H | H]]; rewrite H; reflexivity.
Qed.

(* ============================================================================ *)
(* 6. Generation saturation (§6)                                                *)
(* ============================================================================ *)

Theorem prospero_gen_saturate_retires : forall mg s evs,
  mg <= sc_gen s ->
  sc_state (restart_slot mg s) = SlotRetired /\
  sc_gen (restart_slot mg s) = sc_gen s /\
  prospero_run mg evs (restart_slot mg s) = restart_slot mg s /\
  sc_gen (prospero_run mg evs (restart_slot mg s)) = sc_gen s.
Proof.
  intros mg s evs Hsat.
  assert (Hr : restart_slot mg s = set_state s SlotRetired).
  { unfold restart_slot. replace (Nat.leb mg (sc_gen s)) with true
      by (symmetry; apply Nat.leb_le; exact Hsat). reflexivity. }
  rewrite Hr.
  destruct (prospero_retired_absorbing mg (set_state s SlotRetired) eq_refl) as [_ Hrun].
  rewrite Hrun. repeat split; reflexivity.
Qed.

(** Generations never decrease, hence never wrap to [0] (§6 rule 2). *)
Theorem prospero_gen_monotone : forall mg ev s,
  sc_gen s <= sc_gen (prospero_step mg ev s).
Proof.
  intros mg ev [ep st sv f g td ex].
  destruct st; destruct ev as [| | | | | f' | sv' | | [] | | | [] []];
    unfold prospero_step, restart_slot, set_state, set_severity, set_fate,
      set_teardown, set_exec, dec_teardown, fresh_incarnation, quiescence_complete;
    cbn - [Nat.leb Nat.ltb Nat.eqb];
    prospero_cases; cbn; lia.
Qed.

(** Generations stay within [MAX_GEN] once inside it. *)
Theorem prospero_gen_bounded : forall mg ev s,
  sc_gen s <= mg -> sc_gen (prospero_step mg ev s) <= mg.
Proof.
  intros mg ev [ep st sv f g td ex] Hle; cbn in Hle.
  destruct st; destruct ev as [| | | | | f' | sv' | | [] | | | [] []];
    unfold prospero_step, restart_slot, set_state, set_severity, set_fate,
      set_teardown, set_exec, dec_teardown, fresh_incarnation, quiescence_complete;
    cbn - [Nat.leb Nat.ltb Nat.eqb];
    prospero_cases; cbn;
    repeat match goal with
           | H : Nat.leb _ _ = false |- _ => apply Nat.leb_gt in H
           end;
    lia.
Qed.

(* ============================================================================ *)
(* 7. Dual handles: IncarnationToken staleness (§3)                             *)
(* ============================================================================ *)

Record IncarnationToken : Type := mkIncarnationToken {
  tok_boot_epoch : nat;
  tok_slot : nat;
  tok_gen : nat
}.

(** States in which an incarnation is live and may be addressed by an [IncarnationToken]. *)
Definition is_live_incarnation_state (st : SlotState) : bool :=
  match st with
  | SlotInitializing | SlotActive | SlotQuarantined => true
  | SlotVacant | SlotDown | SlotRetired => false
  end.

(** §3: a token is current iff the slot hosts a live incarnation, the token's [BootEpoch]
    is strictly positive, and [(BootEpoch, Slot, Gen)] all match. *)
Definition token_is_current (t : IncarnationToken) (slot : nat) (s : SlotCtl) : bool :=
  is_live_incarnation_state (sc_state s) &&
  Nat.leb 1 (tok_boot_epoch t) &&
  Nat.eqb (tok_boot_epoch t) (sc_epoch s) &&
  Nat.eqb (tok_slot t) slot &&
  Nat.eqb (tok_gen t) (sc_gen s).

(** A token-bound effect: applied iff current; otherwise dropped and counted. *)
Definition apply_bound_effect (t : IncarnationToken) (slot : nat)
    (eff : SlotCtl -> SlotCtl) (s : SlotCtl) (dropped : nat) : SlotCtl * nat :=
  if token_is_current t slot s then (eff s, dropped) else (s, S dropped).

Theorem prospero_stale_token_rejected : forall t slot eff s dropped,
  (tok_boot_epoch t <> sc_epoch s \/ tok_slot t <> slot \/ tok_gen t <> sc_gen s) ->
  apply_bound_effect t slot eff s dropped = (s, S dropped).
Proof.
  intros t slot eff s dropped H.
  unfold apply_bound_effect, token_is_current.
  destruct H as [H | [H | H]]; apply Nat.eqb_neq in H; rewrite H;
    rewrite ?andb_false_r; reflexivity.
Qed.

(** Tokens addressing a vacant, down or retired slot are rejected regardless of tuple. *)
Theorem prospero_token_rejected_not_live : forall t slot eff s dropped,
  is_live_incarnation_state (sc_state s) = false ->
  apply_bound_effect t slot eff s dropped = (s, S dropped).
Proof.
  intros t slot eff s dropped H.
  unfold apply_bound_effect, token_is_current. rewrite H. reflexivity.
Qed.

(** Every restart — incrementing ([gen < MAX_GEN]) or saturating to [SlotRetired] —
    invalidates every token minted for the prior incarnation. *)
Theorem prospero_restart_invalidates_token : forall mg s t slot,
  token_is_current t slot s = true ->
  token_is_current t slot (restart_slot mg s) = false.
Proof.
  intros mg s t slot Hcur.
  unfold token_is_current in Hcur.
  apply andb_true_iff in Hcur as [_ Hg]. apply Nat.eqb_eq in Hg.
  unfold restart_slot.
  destruct (Nat.leb mg (sc_gen s)) eqn:Hle.
  - unfold token_is_current, set_state. reflexivity.
  - unfold token_is_current, fresh_incarnation. cbn [sc_gen sc_epoch sc_state].
    rewrite Hg.
    replace (Nat.eqb (sc_gen s) (S (sc_gen s))) with false
      by (symmetry; apply Nat.eqb_neq; lia).
    apply andb_false_r.
Qed.

(** §3 user-facing handle: an [ActorRef] names [(BootEpoch, Slot)] only, and resolves the
    slot's current incarnation at admission. *)
Record ActorRef : Type := mkActorRef {
  ref_boot_epoch : nat;
  ref_slot : nat
}.

Definition is_addressable_state (st : SlotState) : bool :=
  match st with
  | SlotRetired | SlotVacant => false
  | _ => true
  end.

Definition actor_ref_valid (r : ActorRef) (cur_epoch slot : nat) (s : SlotCtl) : bool :=
  is_addressable_state (sc_state s) &&
  Nat.leb 1 (ref_boot_epoch r) &&
  Nat.eqb (ref_boot_epoch r) cur_epoch &&
  Nat.eqb (ref_slot r) slot.

(** Dual-handle split: across a non-saturating restart an [ActorRef] stays valid, whereas
    every [IncarnationToken] of the prior incarnation is invalidated. *)
Theorem actor_ref_survives_restart : forall mg s r cur_epoch slot t,
  sc_gen s < mg ->
  actor_ref_valid r cur_epoch slot s = true ->
  actor_ref_valid r cur_epoch slot (restart_slot mg s) = true /\
  (token_is_current t slot s = true -> token_is_current t slot (restart_slot mg s) = false).
Proof.
  intros mg s r cur_epoch slot t Hlt Hv. split.
  - unfold restart_slot.
    replace (Nat.leb mg (sc_gen s)) with false by (symmetry; apply Nat.leb_gt; exact Hlt).
    unfold actor_ref_valid in *. unfold fresh_incarnation. cbn [sc_state is_addressable_state].
    apply andb_true_iff in Hv as [Hv Hslot]. apply andb_true_iff in Hv as [Hv Hep].
    apply andb_true_iff in Hv as [_ Hpos].
    rewrite Hpos, Hep, Hslot. reflexivity.
  - apply prospero_restart_invalidates_token.
Qed.

(* ============================================================================ *)
(* 8. Epoch-keyed replyTable exact-once resolution (synchronous-rpc-liveness)   *)
(* ============================================================================ *)

Inductive RtOutcome : Type :=
  | OutReply (v : nat)
  | OutTimeout
  | OutFault (f : RpcFault).

Inductive RtEntry : Type :=
  | RtAbsent
  | RtOpen
  | RtSettled (o : RtOutcome).

Record RtKey : Type := mkRtKey {
  rk_caller : IncarnationToken;
  rk_seq : nat
}.

Definition rk_eqb (a b : RtKey) : bool :=
  Nat.eqb (tok_boot_epoch (rk_caller a)) (tok_boot_epoch (rk_caller b)) &&
  Nat.eqb (tok_slot (rk_caller a)) (tok_slot (rk_caller b)) &&
  Nat.eqb (tok_gen (rk_caller a)) (tok_gen (rk_caller b)) &&
  Nat.eqb (rk_seq a) (rk_seq b).

Lemma rk_eqb_refl : forall k, rk_eqb k k = true.
Proof. intros k. unfold rk_eqb. rewrite !Nat.eqb_refl. reflexivity. Qed.

Definition ReplyTable : Type := RtKey -> RtEntry.

Definition rt_empty : ReplyTable := fun _ => RtAbsent.

Definition rt_update (tbl : ReplyTable) (k : RtKey) (e : RtEntry) : ReplyTable :=
  fun k' => if rk_eqb k k' then e else tbl k'.

Definition rt_open (tbl : ReplyTable) (k : RtKey) : ReplyTable := rt_update tbl k RtOpen.

Definition rt_is_open (e : RtEntry) : bool :=
  match e with
  | RtOpen => true
  | _ => false
  end.

(** Single atomic first-claim between reply, timeout and callee fault. *)
Definition rt_settle (tbl : ReplyTable) (k : RtKey) (o : RtOutcome) : ReplyTable * bool :=
  if rt_is_open (tbl k) then (rt_update tbl k (RtSettled o), true) else (tbl, false).

Lemma rt_update_same : forall tbl k e, rt_update tbl k e k = e.
Proof. intros. unfold rt_update. rewrite rk_eqb_refl. reflexivity. Qed.

Lemma rt_settle_open : forall tbl k o,
  tbl k = RtOpen -> rt_settle tbl k o = (rt_update tbl k (RtSettled o), true).
Proof. intros tbl k o H. unfold rt_settle. rewrite H. reflexivity. Qed.

Lemma rt_settle_closed : forall tbl k o,
  rt_is_open (tbl k) = false -> rt_settle tbl k o = (tbl, false).
Proof. intros tbl k o H. unfold rt_settle. rewrite H. reflexivity. Qed.

Theorem reply_table_first_claim_exclusive : forall tbl k o1 o2 t1 ok1 t2 ok2,
  rt_settle tbl k o1 = (t1, ok1) ->
  rt_settle t1 k o2 = (t2, ok2) ->
  ok1 && ok2 = false /\
  (ok2 = false -> t2 = t1 /\ rt_is_open (t1 k) = false) /\
  (ok1 = true -> t2 k = RtSettled o1).
Proof.
  intros tbl k o1 o2 t1 ok1 t2 ok2 H1 H2.
  unfold rt_settle in H1.
  destruct (rt_is_open (tbl k)) eqn:E1; inversion H1; subst; clear H1.
  - rewrite rt_settle_closed in H2 by (rewrite rt_update_same; reflexivity).
    inversion H2; subst.
    split; [reflexivity |]. split.
    + intros _. split; [reflexivity | rewrite rt_update_same; reflexivity].
    + intros _. apply rt_update_same.
  - rewrite rt_settle_closed in H2 by exact E1.
    inversion H2; subst.
    split; [reflexivity |]. split.
    + intros _. split; [reflexivity | exact E1].
    + intros Hf. discriminate.
Qed.

(** Timeout-vs-reply race on an open entry: exactly the first claimant wins; the loser
    observes the already-settled state and leaves the table unchanged. *)
Theorem reply_table_timeout_reply_exclusive : forall tbl k v,
  let t0 := rt_open tbl k in
  (rt_settle t0 k (OutReply v) = (rt_update t0 k (RtSettled (OutReply v)), true) /\
   rt_settle (rt_update t0 k (RtSettled (OutReply v))) k OutTimeout =
     (rt_update t0 k (RtSettled (OutReply v)), false)) /\
  (rt_settle t0 k OutTimeout = (rt_update t0 k (RtSettled OutTimeout), true) /\
   rt_settle (rt_update t0 k (RtSettled OutTimeout)) k (OutReply v) =
     (rt_update t0 k (RtSettled OutTimeout), false)).
Proof.
  intros tbl k v t0.
  assert (Ho : t0 k = RtOpen) by (unfold t0, rt_open; apply rt_update_same).
  repeat split.
  - apply rt_settle_open. exact Ho.
  - apply rt_settle_closed. rewrite rt_update_same. reflexivity.
  - apply rt_settle_open. exact Ho.
  - apply rt_settle_closed. rewrite rt_update_same. reflexivity.
Qed.

(** Epoch keying: settling a key never touches a key from another boot epoch. *)
Theorem reply_table_epoch_isolated : forall tbl k k' o,
  tok_boot_epoch (rk_caller k) <> tok_boot_epoch (rk_caller k') ->
  fst (rt_settle tbl k o) k' = tbl k'.
Proof.
  intros tbl k k' o Hne.
  unfold rt_settle. destruct (rt_is_open (tbl k)); cbn; [| reflexivity].
  unfold rt_update, rk_eqb.
  replace (Nat.eqb (tok_boot_epoch (rk_caller k)) (tok_boot_epoch (rk_caller k'))) with false
    by (symmetry; apply Nat.eqb_neq; exact Hne).
  reflexivity.
Qed.

(* ============================================================================ *)
(* 9. Single-core cooperative replay determinism (scheduler-contract §7)        *)
(* ============================================================================ *)

Record TraceEntry : Type := mkTraceEntry {
  tr_state : SlotState;
  tr_fate : IncarnationFate;
  tr_gen : nat
}.

Definition observe (s : SlotCtl) : TraceEntry :=
  mkTraceEntry (sc_state s) (sc_fate s) (sc_gen s).

(** Replays a scripted source sequence, recording a dispatch & fate trace entry per event. *)
Fixpoint replay_run (mg : nat) (src : list ControlEvent) (s : SlotCtl)
    : SlotCtl * list TraceEntry :=
  match src with
  | [] => (s, [])
  | ev :: rest =>
      let s' := prospero_step mg ev s in
      let r := replay_run mg rest s' in
      (fst r, observe s' :: snd r)
  end.

Theorem single_core_replay_deterministic : forall mg src1 src2 s1 s2,
  src1 = src2 -> s1 = s2 ->
  replay_run mg src1 s1 = replay_run mg src2 s2 /\
  fst (replay_run mg src1 s1) = prospero_run mg src2 s2 /\
  length (snd (replay_run mg src1 s1)) = length src2.
Proof.
  intros mg src1 src2 s1 s2 Hsrc Hs. subst src2 s2.
  split; [reflexivity |].
  revert s1. induction src1 as [|ev rest IH]; intros s; cbn; [split; reflexivity |].
  destruct (IH (prospero_step mg ev s)) as [Hf Hl].
  split; [exact Hf | rewrite Hl; reflexivity].
Qed.

(** Replay is prefix-compositional: replaying [a ++ b] equals replaying [a] then [b]. *)
Theorem single_core_replay_compositional : forall mg a b s,
  replay_run mg (a ++ b) s =
  (fst (replay_run mg b (fst (replay_run mg a s))),
   snd (replay_run mg a s) ++ snd (replay_run mg b (fst (replay_run mg a s)))).
Proof.
  intros mg a. induction a as [|ev a IH]; intros b s; cbn.
  - destruct (replay_run mg b s); reflexivity.
  - rewrite IH. reflexivity.
Qed.

(* ============================================================================ *)
(* 10. Reserve/commit bounded sends & credit conservation (§8)                  *)
(* ============================================================================ *)

Record Mailbox : Type := mkMailbox {
  mb_used : nat;       (* receiver credit currently held *)
  mb_reserved : nat;   (* reserved, not yet committed *)
  mb_slab : nat;       (* committed, occupied slab slots *)
  mb_freed : nat       (* slab freed by consumer, credit not yet returned *)
}.

Inductive MailboxOp : Type :=
  | MbReserve
  | MbCommit
  | MbRelease
  | MbFreeSlab
  | MbReturnCredit.

Definition slot_accepts_sends (st : SlotState) : bool :=
  match st with
  | SlotActive | SlotInitializing => true
  | _ => false
  end.

Definition mb_step (cap : nat) (st : SlotState) (op : MailboxOp) (m : Mailbox) : Mailbox * bool :=
  match op with
  | MbReserve =>
      if slot_accepts_sends st && Nat.ltb (mb_used m) cap
      then (mkMailbox (S (mb_used m)) (S (mb_reserved m)) (mb_slab m) (mb_freed m), true)
      else (m, false)
  | MbCommit =>
      match mb_reserved m with
      | 0 => (m, false)
      | S r => (mkMailbox (mb_used m) r (S (mb_slab m)) (mb_freed m), true)
      end
  | MbRelease =>
      match mb_reserved m with
      | 0 => (m, false)
      | S r => (mkMailbox (mb_used m - 1) r (mb_slab m) (mb_freed m), true)
      end
  | MbFreeSlab =>
      match mb_slab m with
      | 0 => (m, false)
      | S sl => (mkMailbox (mb_used m) (mb_reserved m) sl (S (mb_freed m)), true)
      end
  | MbReturnCredit =>
      match mb_freed m with
      | 0 => (m, false)
      | S f => (mkMailbox (mb_used m - 1) (mb_reserved m) (mb_slab m) f, true)
      end
  end.

Definition mb_run (cap : nat) (st : SlotState) (ops : list MailboxOp) (m : Mailbox) : Mailbox :=
  fold_left (fun acc op => fst (mb_step cap st op acc)) ops m.

Definition mb_inv (cap : nat) (m : Mailbox) : Prop :=
  mb_used m = mb_reserved m + mb_slab m + mb_freed m /\ mb_used m <= cap.

Lemma mb_step_inv : forall cap st op m,
  mb_inv cap m -> mb_inv cap (fst (mb_step cap st op m)).
Proof.
  intros cap st op [u r sl f] Hinv.
  unfold mb_inv in *; cbn in Hinv; destruct Hinv as [Hu Hcap].
  destruct op; unfold mb_step; cbn [mb_used mb_reserved mb_slab mb_freed].
  - destruct (slot_accepts_sends st && Nat.ltb u cap) eqn:E; cbn.
    + apply andb_true_iff in E as [_ E]. apply Nat.ltb_lt in E. split; lia.
    + split; lia.
  - destruct r; cbn; split; lia.
  - destruct r; cbn; split; lia.
  - destruct sl; cbn; split; lia.
  - destruct f; cbn; split; lia.
Qed.

(** §8: credit is conserved ([used = reserved + slab + freed]), never exceeds capacity,
    a reserve on exhausted credit or a non-admitting slot is refused immediately, and
    credit is only returned for a slab slot the consumer has already freed. *)
Theorem reserve_commit_credit_conserved : forall cap st,
  (forall ops m, mb_inv cap m -> mb_inv cap (mb_run cap st ops m)) /\
  (forall m, cap <= mb_used m -> mb_step cap st MbReserve m = (m, false)) /\
  (forall m, slot_accepts_sends st = false -> mb_step cap st MbReserve m = (m, false)) /\
  (forall m, mb_freed m = 0 -> mb_step cap st MbReturnCredit m = (m, false)).
Proof.
  intros cap st. split; [| split; [| split]].
  - intros ops. induction ops as [|op rest IH]; intros m Hm; cbn; [exact Hm |].
    apply IH. apply mb_step_inv. exact Hm.
  - intros m Hfull. unfold mb_step.
    replace (Nat.ltb (mb_used m) cap) with false
      by (symmetry; apply Nat.ltb_ge; exact Hfull).
    rewrite andb_false_r. reflexivity.
  - intros m Hst. unfold mb_step. rewrite Hst. reflexivity.
  - intros m Hf. unfold mb_step. rewrite Hf. reflexivity.
Qed.

(* ============================================================================ *)
(* 11. Concrete Non-Vacuity Witnesses                                           *)
(* ============================================================================ *)

Definition w_slot0 : SlotCtl :=
  mkSlotCtl 1 SlotVacant StopUnrequested FatePending 0 0 false.

(** Spawn, first turn, dispatch, arm two external edges, then crash mid-turn. *)
Definition w_fault_script : list ControlEvent :=
  [EvSpawn; EvFirstTurn; EvTurnBegin; EvSubmit; EvSubmit; EvFateClaim FateCrashed].

(** Stage 1 + stage 2 drain: cut, one immediate cancel, one pending cancel + completion. *)
Definition w_drain_script : list ControlEvent :=
  [EvTurnCut; EvCancel QuiescedNow; EvCancel CancelPending; EvOnComplete].

(** A normal in-turn submit whose completion arrives while [SlotActive]. *)
Definition w_active_io_script : list ControlEvent :=
  [EvSpawn; EvFirstTurn; EvTurnBegin; EvSubmit; EvOnComplete; EvTurnCut;
   EvFateClaim FateCompleted].

(** A graceful stop requested during initialization. *)
Definition w_init_stop_script : list ControlEvent :=
  [EvSpawn; EvStopRequest StopGraceful; EvFirstTurn].

Definition w_tok : IncarnationToken := mkIncarnationToken 1 0 0.
Definition w_key : RtKey := mkRtKey w_tok 7.

Theorem prospero_concrete_witnesses :
  (* severity lattice *)
  severity_join StopGraceful StopEscalatedKill = StopEscalatedKill /\
  severity_join StopBudgetFault StopGraceful = StopBudgetFault /\
  apply_stop_requests StopUnrequested [StopBudgetFault; StopGraceful] = StopBudgetFault /\
  (* fate first-claim *)
  claim_fate FatePending FateCrashed = (FateCrashed, true) /\
  claim_fate FateCrashed FateCompleted = (FateCrashed, false) /\
  claim_fate FatePending FatePending = (FatePending, false) /\
  (* transitions & quarantine guard *)
  sc_state (prospero_run 3 w_fault_script w_slot0) = SlotQuarantined /\
  sc_teardown (prospero_run 3 w_fault_script w_slot0) = 2 /\
  sc_state (prospero_run 3 (w_fault_script ++ [EvDirective DirRestart OneForOne]) w_slot0) =
    SlotQuarantined /\
  sc_state (prospero_run 3 (w_fault_script ++ [EvTurnCut; EvCancel QuiescedNow; EvQuiesced]) w_slot0) =
    SlotQuarantined /\
  sc_state (prospero_run 3 (w_fault_script ++ w_drain_script ++ [EvQuiesced]) w_slot0) = SlotDown /\
  sc_state (prospero_run 3 (w_fault_script ++ w_drain_script ++ [EvDirective DirRestart OneForOne]) w_slot0) =
    SlotInitializing /\
  sc_gen (prospero_run 3 (w_fault_script ++ w_drain_script ++ [EvDirective DirRestart OneForOne]) w_slot0) = 1 /\
  sc_state (prospero_run 3 (w_fault_script ++ w_drain_script ++ [EvDirective DirRestart Temporary]) w_slot0) =
    SlotQuarantined /\
  sc_state (prospero_run 3 (w_fault_script ++ w_drain_script ++ [EvQuiesced; EvDirective DirStop Temporary]) w_slot0) =
    SlotRetired /\
  (* onComplete during active execution decrements; quarantine then drains cleanly *)
  sc_teardown (prospero_run 3 [EvSpawn; EvFirstTurn; EvTurnBegin; EvSubmit; EvOnComplete] w_slot0) = 0 /\
  sc_state (prospero_run 3 w_active_io_script w_slot0) = SlotQuarantined /\
  sc_teardown (prospero_run 3 w_active_io_script w_slot0) = 0 /\
  sc_state (prospero_run 3 (w_active_io_script ++ [EvQuiesced]) w_slot0) = SlotDown /\
  (* mid-turn cancel QuiescedNow during Initializing/Active decrements teardown; CancelPending leaves it armed *)
  sc_teardown (prospero_run 3 [EvSpawn; EvSubmit; EvCancel QuiescedNow] w_slot0) = 0 /\
  sc_teardown (prospero_run 3 [EvSpawn; EvFirstTurn; EvTurnBegin; EvSubmit; EvCancel QuiescedNow] w_slot0) = 0 /\
  sc_teardown (prospero_run 3 [EvSpawn; EvFirstTurn; EvTurnBegin; EvSubmit; EvCancel CancelPending] w_slot0) = 1 /\
  sc_state (prospero_run 3 [EvSpawn; EvFirstTurn; EvTurnBegin; EvSubmit; EvCancel QuiescedNow; EvTurnCut; EvFateClaim FateCompleted; EvQuiesced] w_slot0) = SlotDown /\
  prospero_step 3 EvOnComplete (mkSlotCtl 1 SlotDown StopUnrequested FateCompleted 0 0 false) =
    mkSlotCtl 1 SlotDown StopUnrequested FateCompleted 0 0 false /\
  (* stop pending at first turn: Initializing -> Quarantined, not Active *)
  sc_state (prospero_run 3 w_init_stop_script w_slot0) = SlotQuarantined /\
  sc_exec_active (prospero_run 3 w_init_stop_script w_slot0) = false /\
  sc_state (prospero_run 3 (w_init_stop_script ++ [EvQuiesced]) w_slot0) = SlotDown /\
  sc_state (prospero_run 3 [EvSpawn; EvFirstTurn] w_slot0) = SlotActive /\
  slot_transition_admitted SlotActive SlotQuarantined = true /\
  slot_transition_admitted SlotRetired SlotVacant = false /\
  slot_transition_admitted SlotQuarantined SlotActive = false /\
  (* generation saturation: max_gen 0 retires instead of wrapping *)
  sc_state (prospero_run 0 (w_fault_script ++ w_drain_script ++ [EvDirective DirRestart OneForOne]) w_slot0) =
    SlotRetired /\
  sc_gen (prospero_run 0 (w_fault_script ++ w_drain_script ++ [EvDirective DirRestart OneForOne; EvSpawn]) w_slot0) = 0 /\
  (* stale token drop vs current token apply *)
  apply_bound_effect w_tok 0 (fun s => set_exec s true) (mkSlotCtl 1 SlotActive StopUnrequested FatePending 1 0 false) 0 =
    (mkSlotCtl 1 SlotActive StopUnrequested FatePending 1 0 false, 1) /\
  apply_bound_effect w_tok 0 (fun s => set_exec s true) (mkSlotCtl 2 SlotActive StopUnrequested FatePending 0 0 false) 4 =
    (mkSlotCtl 2 SlotActive StopUnrequested FatePending 0 0 false, 5) /\
  apply_bound_effect w_tok 0 (fun s => set_exec s true) (mkSlotCtl 1 SlotActive StopUnrequested FatePending 0 0 false) 0 =
    (mkSlotCtl 1 SlotActive StopUnrequested FatePending 0 0 true, 0) /\
  (* tokens against non-live slots / zero epoch are rejected *)
  snd (apply_bound_effect w_tok 0 (fun s => s) (mkSlotCtl 1 SlotRetired StopUnrequested FatePending 0 0 false) 0) = 1 /\
  snd (apply_bound_effect w_tok 0 (fun s => s) (mkSlotCtl 1 SlotDown StopUnrequested FatePending 0 0 false) 0) = 1 /\
  snd (apply_bound_effect w_tok 0 (fun s => s) (mkSlotCtl 1 SlotVacant StopUnrequested FatePending 0 0 false) 0) = 1 /\
  snd (apply_bound_effect (mkIncarnationToken 0 0 0) 0 (fun s => s)
    (mkSlotCtl 0 SlotActive StopUnrequested FatePending 0 0 false) 0) = 1 /\
  (* saturating restart invalidates the token; ActorRef survives a non-saturating restart *)
  token_is_current w_tok 0 (restart_slot 0 (mkSlotCtl 1 SlotDown StopUnrequested FateCrashed 0 0 false)) = false /\
  token_is_current w_tok 0 (restart_slot 3 (mkSlotCtl 1 SlotQuarantined StopUnrequested FateCrashed 0 0 false)) = false /\
  actor_ref_valid (mkActorRef 1 0) 1 0 (restart_slot 3 (mkSlotCtl 1 SlotDown StopUnrequested FateCrashed 0 0 false)) = true /\
  actor_ref_valid (mkActorRef 1 0) 1 0 (restart_slot 0 (mkSlotCtl 1 SlotDown StopUnrequested FateCrashed 0 0 false)) = false /\
  actor_ref_valid (mkActorRef 0 0) 0 0 (mkSlotCtl 0 SlotActive StopUnrequested FatePending 0 0 false) = false /\
  (* replyTable timeout-vs-reply race *)
  snd (rt_settle (rt_open rt_empty w_key) w_key (OutReply 42)) = true /\
  snd (rt_settle (fst (rt_settle (rt_open rt_empty w_key) w_key (OutReply 42))) w_key OutTimeout) = false /\
  fst (rt_settle (fst (rt_settle (rt_open rt_empty w_key) w_key (OutReply 42))) w_key OutTimeout) w_key =
    RtSettled (OutReply 42) /\
  snd (rt_settle rt_empty w_key OutTimeout) = false /\
  fst (rt_settle (rt_open rt_empty w_key) w_key OutTimeout) (mkRtKey (mkIncarnationToken 2 0 0) 7) = RtAbsent /\
  (* replay trace *)
  map tr_state (snd (replay_run 3 [EvSpawn; EvFirstTurn; EvFateClaim FateCompleted] w_slot0)) =
    [SlotInitializing; SlotActive; SlotQuarantined] /\
  map tr_fate (snd (replay_run 3 [EvSpawn; EvFirstTurn; EvFateClaim FateCompleted] w_slot0)) =
    [FatePending; FatePending; FateCompleted] /\
  (* bounded sends *)
  mb_run 1 SlotActive [MbReserve; MbCommit] (mkMailbox 0 0 0 0) = mkMailbox 1 0 1 0 /\
  mb_step 1 SlotActive MbReserve (mkMailbox 1 0 1 0) = (mkMailbox 1 0 1 0, false) /\
  mb_step 1 SlotActive MbReturnCredit (mkMailbox 1 0 1 0) = (mkMailbox 1 0 1 0, false) /\
  mb_run 1 SlotActive [MbFreeSlab; MbReturnCredit] (mkMailbox 1 0 1 0) = mkMailbox 0 0 0 0 /\
  mb_step 1 SlotQuarantined MbReserve (mkMailbox 0 0 0 0) = (mkMailbox 0 0 0 0, false) /\
  owned_fault_kind (RpcOwnedAdmissionRefused nat 9) = (RpcAdmissionRefused, 9).
Proof.
  repeat split; reflexivity.
Qed.

End Prospero.
