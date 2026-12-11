(** * ClefSpec.Semantics.Split32Seqlock: Tearing-Free 32-bit Telemetry Ring Seqlock

    Zero-axiom, non-vacuous Rocq 9.1 formalization of the [Split32Seqlock] telemetry carrier of
    [spec/atomic-operations.md] and [spec/scheduler-contract.md] §9 (per-carrier SPSC rings on
    32-bit targets, where an entry and its sequence number exceed one atomic word).

    - Writer protocol (single writer, never waits): store an odd sequence ([Release]), write
      [lo32], write [hi32], store the next even sequence ([Release]).
    - Reader protocol: load [s1] ([Acquire]), read [lo32], read [hi32], load [s2] ([Acquire]);
      accept iff [Nat.even s1 = true /\ s1 = s2].

    The writer's progress is a clock [(commits, phase)] with linear [tick = 4*commits + rank];
    a reader's four loads are four clock samples with non-decreasing ticks. [commits 0] is the
    initial slot contents and [commits (S q)] is the payload of the [(S q)]-th writer commit.
*)

From Stdlib Require Import Bool Arith Lia.

Module Split32Seqlock.

(* ============================================================================ *)
(* 1. Writer clock & cell contents                                              *)
(* ============================================================================ *)

Inductive WriterPhase : Type :=
  | PhIdle        (* quiescent: even sequence, payload of the last completed commit *)
  | PhSeqOdd      (* odd sequence published; payload not yet touched *)
  | PhLoWritten   (* lo32 of the next commit written *)
  | PhHiWritten.  (* hi32 written; even sequence not yet published *)

Record WriterClock : Type := mkClock {
  wc_commits : nat;
  wc_phase : WriterPhase
}.

Definition phase_rank (ph : WriterPhase) : nat :=
  match ph with
  | PhIdle => 0
  | PhSeqOdd => 1
  | PhLoWritten => 2
  | PhHiWritten => 3
  end.

Definition tick (c : WriterClock) : nat := 4 * wc_commits c + phase_rank (wc_phase c).

(** One writer micro-operation. *)
Definition writer_step (c : WriterClock) : WriterClock :=
  match wc_phase c with
  | PhIdle => mkClock (wc_commits c) PhSeqOdd
  | PhSeqOdd => mkClock (wc_commits c) PhLoWritten
  | PhLoWritten => mkClock (wc_commits c) PhHiWritten
  | PhHiWritten => mkClock (S (wc_commits c)) PhIdle
  end.

(** Payload split into two 32-bit words: [(lo32, hi32)]. *)
Definition Payload : Type := (nat * nat)%type.

Record Cell : Type := mkCell {
  cell_seq : nat;
  cell_lo32 : nat;
  cell_hi32 : nat
}.

(** Cell contents observed at writer clock [c]. *)
Definition cell_at (commits : nat -> Payload) (c : WriterClock) : Cell :=
  let q := wc_commits c in
  match wc_phase c with
  | PhIdle => mkCell (2 * q) (fst (commits q)) (snd (commits q))
  | PhSeqOdd => mkCell (S (2 * q)) (fst (commits q)) (snd (commits q))
  | PhLoWritten => mkCell (S (2 * q)) (fst (commits (S q))) (snd (commits q))
  | PhHiWritten => mkCell (S (2 * q)) (fst (commits (S q))) (snd (commits (S q)))
  end.

(** The writer micro-operation as a memory effect on the previous cell contents. *)
Definition writer_apply (commits : nat -> Payload) (c : WriterClock) (m : Cell) : Cell :=
  match wc_phase c with
  | PhIdle => mkCell (S (cell_seq m)) (cell_lo32 m) (cell_hi32 m)
  | PhSeqOdd => mkCell (cell_seq m) (fst (commits (S (wc_commits c)))) (cell_hi32 m)
  | PhLoWritten => mkCell (cell_seq m) (cell_lo32 m) (snd (commits (S (wc_commits c))))
  | PhHiWritten => mkCell (S (cell_seq m)) (cell_lo32 m) (cell_hi32 m)
  end.

Theorem writer_step_tick : forall c, tick (writer_step c) = S (tick c).
Proof. intros [q []]; unfold tick; cbn [writer_step wc_commits wc_phase phase_rank]; lia. Qed.

(** The closed-form [cell_at] is exactly the operational writer protocol. *)
Theorem split32_writer_step_coherent : forall commits c,
  writer_apply commits c (cell_at commits c) = cell_at commits (writer_step c).
Proof.
  intros commits [q []];
    cbn [writer_apply writer_step cell_at cell_seq cell_lo32 cell_hi32 wc_commits wc_phase];
    f_equal; lia.
Qed.

(* ============================================================================ *)
(* 2. Reader protocol                                                           *)
(* ============================================================================ *)

Record ReadSample : Type := mkRead {
  rd_s1 : nat;
  rd_lo : nat;
  rd_hi : nat;
  rd_s2 : nat
}.

Definition reader_sample (commits : nat -> Payload) (t1 t2 t3 t4 : WriterClock) : ReadSample :=
  mkRead (cell_seq (cell_at commits t1))
         (cell_lo32 (cell_at commits t2))
         (cell_hi32 (cell_at commits t3))
         (cell_seq (cell_at commits t4)).

Definition read_accepted (r : ReadSample) : bool :=
  Nat.even (rd_s1 r) && Nat.eqb (rd_s1 r) (rd_s2 r).

(** Program order of the reader's four loads against the writer's clock. *)
Definition reader_ordered (t1 t2 t3 t4 : WriterClock) : Prop :=
  tick t1 <= tick t2 /\ tick t2 <= tick t3 /\ tick t3 <= tick t4.

Lemma even_double : forall q, Nat.even (2 * q) = true.
Proof.
  induction q as [|q IH]; [reflexivity |].
  replace (2 * S q) with (S (S (2 * q))) by lia. exact IH.
Qed.

Lemma odd_double : forall q, Nat.even (S (2 * q)) = false.
Proof.
  induction q as [|q IH]; [reflexivity |].
  replace (S (2 * S q)) with (S (S (S (2 * q)))) by lia. exact IH.
Qed.

Ltac seq_unfold :=
  cbn [reader_sample read_accepted cell_at cell_seq cell_lo32 cell_hi32
       rd_s1 rd_lo rd_hi rd_s2 wc_commits wc_phase] in *.

(* ============================================================================ *)
(* 3. Theorems                                                                  *)
(* ============================================================================ *)

(** Any accepted read returns the coherent [(lo32, hi32)] pair of exactly one completed
    commit [q] (sequence [2q]), and both payload loads were taken while the writer was
    quiescent at that commit — never a torn pair spanning two commits. *)
Theorem split32_seqlock_consistent_read : forall commits t1 t2 t3 t4,
  reader_ordered t1 t2 t3 t4 ->
  read_accepted (reader_sample commits t1 t2 t3 t4) = true ->
  exists q,
    rd_s1 (reader_sample commits t1 t2 t3 t4) = 2 * q /\
    (rd_lo (reader_sample commits t1 t2 t3 t4), rd_hi (reader_sample commits t1 t2 t3 t4)) = commits q /\
    t2 = mkClock q PhIdle /\ t3 = mkClock q PhIdle.
Proof.
  intros commits [q1 p1] [q2 p2] [q3 p3] [q4 p4] [H12 [H23 H34]] Hacc.
  unfold reader_ordered, tick in *.
  unfold read_accepted, reader_sample in Hacc.
  apply andb_true_iff in Hacc as [Hev Heq]. apply Nat.eqb_eq in Heq.
  destruct p1; seq_unfold;
    try (rewrite odd_double in Hev; discriminate).
  destruct p4; seq_unfold; cbn [phase_rank] in *; try lia.
  assert (q4 = q1) by lia. subst q4.
  destruct p2; cbn [phase_rank] in *; try lia.
  destruct p3; cbn [phase_rank] in *; try lia.
  assert (q2 = q1) by lia. assert (q3 = q1) by lia. subst q2 q3.
  exists q1. seq_unfold.
  split; [reflexivity |].
  split; [destruct (commits q1); reflexivity |].
  split; reflexivity.
Qed.

(** A read whose first sequence load sees an odd value (writer active) is rejected. *)
Theorem split32_seqlock_rejects_odd_seq : forall commits q ph t2 t3 t4,
  ph <> PhIdle ->
  read_accepted (reader_sample commits (mkClock q ph) t2 t3 t4) = false.
Proof.
  intros commits q ph t2 t3 t4 Hph.
  destruct ph; [congruence | | |];
    unfold read_accepted, reader_sample; seq_unfold;
    rewrite odd_double; reflexivity.
Qed.

(** A read overlapping any writer micro-operation after [s1] (a concurrent commit began
    before [s2] was loaded) is rejected, whatever the payload loads observed. *)
Theorem split32_seqlock_rejects_concurrent_write : forall commits q t2 t3 t4,
  tick (mkClock q PhIdle) < tick t4 ->
  read_accepted (reader_sample commits (mkClock q PhIdle) t2 t3 t4) = false.
Proof.
  intros commits q t2 t3 [q4 p4] Hlt.
  unfold tick in Hlt.
  unfold read_accepted, reader_sample; seq_unfold.
  rewrite even_double. cbn [andb].
  apply Nat.eqb_neq.
  destruct p4; cbn [phase_rank wc_commits wc_phase cell_at cell_seq] in *; lia.
Qed.

(* ============================================================================ *)
(* 4. Concrete Non-Vacuity Witnesses                                            *)
(* ============================================================================ *)

Definition w_commits (k : nat) : Payload := (10 * k, 10 * k + 1).

Theorem split32_seqlock_concrete_witnesses :
  (* quiescent read of commit 2 is accepted and coherent *)
  reader_sample w_commits (mkClock 2 PhIdle) (mkClock 2 PhIdle) (mkClock 2 PhIdle) (mkClock 2 PhIdle) =
    mkRead 4 20 21 4 /\
  read_accepted (reader_sample w_commits (mkClock 2 PhIdle) (mkClock 2 PhIdle) (mkClock 2 PhIdle) (mkClock 2 PhIdle)) = true /\
  (* odd sequence at s1 is rejected *)
  read_accepted (reader_sample w_commits (mkClock 1 PhSeqOdd) (mkClock 1 PhSeqOdd) (mkClock 1 PhSeqOdd) (mkClock 1 PhSeqOdd)) = false /\
  (* torn pair (lo of commit 2, hi of commit 1) observed across a concurrent write is rejected *)
  reader_sample w_commits (mkClock 1 PhIdle) (mkClock 1 PhLoWritten) (mkClock 1 PhLoWritten) (mkClock 2 PhIdle) =
    mkRead 2 20 11 4 /\
  read_accepted (reader_sample w_commits (mkClock 1 PhIdle) (mkClock 1 PhLoWritten) (mkClock 1 PhLoWritten) (mkClock 2 PhIdle)) = false /\
  (* writer still active at s2 is rejected *)
  read_accepted (reader_sample w_commits (mkClock 1 PhIdle) (mkClock 1 PhIdle) (mkClock 1 PhIdle) (mkClock 1 PhHiWritten)) = false /\
  (* the writer protocol publishes the next commit in exactly four micro-operations *)
  writer_step (writer_step (writer_step (writer_step (mkClock 1 PhIdle)))) = mkClock 2 PhIdle /\
  tick (writer_step (mkClock 1 PhHiWritten)) = 8 /\
  writer_apply w_commits (mkClock 1 PhSeqOdd) (cell_at w_commits (mkClock 1 PhSeqOdd)) = mkCell 3 20 11.
Proof.
  repeat split; reflexivity.
Qed.

End Split32Seqlock.
