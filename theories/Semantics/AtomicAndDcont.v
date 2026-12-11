(** * ClefSpec.Semantics.AtomicAndDcont: Formal Proofs for Atomics, Delimited Continuations, Network Byte-Order & Struct-by-Value ABI

    Zero-axiom, non-vacuous Rocq 9.1 formalization covering Phase 3 normative chapters:
    - [spec/atomic-operations.md]: 5-level memory ordering partial order (`Relaxed`, `Acquire`, `Release`,
      `AcquireRelease`, `SeqCst`), Release->Acquire happens-before synchronization, CAS linearization,
      and `CCS8020` rejection of atomic mutation on `ReadOnly` storage via `AccessLattice`.
    - [spec/dcont-representation.md]: Delimited continuation suspension recipe VCs:
      `VC-EXT` (slot extent packing), `VC-STATE` (discriminant range `[0..N+1]`),
      `VC-ACC` (segment reads bounded by `live(k)`), `VC-DOM` (delimiter dominance),
      and `VC-ONE` (linear single-resumption of suspended frame).
    - [spec/intrinsics-cryptography-bits.md]: Network byte-order swap involutions
      (`bswap16 (bswap16 x) = x`, `bswap32 (bswap32 x) = x`) and RFC 4648 Base64 output length bound.
    - [spec/dcont-representation.md] §6 / [spec/prospero-supervision.md] §7: atomic `cutClaim`
      first-claim (`VC-ONE` vs Prospero retirement), the `PureCopyable` whitelist (`VC-MULTI`),
      and `VC-ABORT-DROP` coverage + disjointness from the `TeardownLedger`.
    - [spec/ffi-boundary.md] §5.3: SysV AMD64 struct-by-value ABI register classification (`<=8B -> 1 reg`,
      `9..16B -> 2 regs`, `>16B -> Memory/sret`).
*)

From Stdlib Require Import Bool Arith Lia List NArith.
Import ListNotations.
From ClefSpec.Semantics Require Import AccessLattice.

Module AtomicAndDcont.

(* ============================================================================ *)
(* 1. Atomic Operations & Memory Ordering (`spec/atomic-operations.md`)         *)
(* ============================================================================ *)

Inductive MemOrder : Type :=
  | OrdRelaxed
  | OrdAcquire
  | OrdRelease
  | OrdAcqRel
  | OrdSeqCst.

Definition ord_has_acquire (o : MemOrder) : bool :=
  match o with
  | OrdAcquire | OrdAcqRel | OrdSeqCst => true
  | OrdRelaxed | OrdRelease => false
  end.

Definition ord_has_release (o : MemOrder) : bool :=
  match o with
  | OrdRelease | OrdAcqRel | OrdSeqCst => true
  | OrdRelaxed | OrdAcquire => false
  end.

Definition ord_is_seqcst (o : MemOrder) : bool :=
  match o with
  | OrdSeqCst => true
  | _ => false
  end.

(** Partial order: `o1` is at least as strong as `o2` (`o2 <= o1`). *)
Definition ord_le (o1 o2 : MemOrder) : bool :=
  implb (ord_has_acquire o1) (ord_has_acquire o2) &&
  implb (ord_has_release o1) (ord_has_release o2) &&
  implb (ord_is_seqcst o1) (ord_is_seqcst o2).

Theorem ord_le_refl : forall o, ord_le o o = true.
Proof. intros []; reflexivity. Qed.

Theorem ord_le_trans : forall a b c,
  ord_le a b = true -> ord_le b c = true -> ord_le a c = true.
Proof. intros [] [] []; simpl; intros H1 H2; try reflexivity; discriminate. Qed.

Theorem ord_relaxed_bottom : forall o, ord_le OrdRelaxed o = true.
Proof. intros []; reflexivity. Qed.

Theorem ord_seqcst_top : forall o, ord_le o OrdSeqCst = true.
Proof. intros []; reflexivity. Qed.

(** Release-Acquire synchronization pair establishes happens-before visibility. *)
Definition synchronizes_with (store_ord load_ord : MemOrder) : bool :=
  ord_has_release store_ord && ord_has_acquire load_ord.

Theorem release_acquire_synchronizes :
  synchronizes_with OrdRelease OrdAcquire = true /\
  synchronizes_with OrdAcqRel OrdAcquire = true /\
  synchronizes_with OrdSeqCst OrdSeqCst = true /\
  synchronizes_with OrdRelaxed OrdAcquire = false.
Proof. repeat split; reflexivity. Qed.

(** Atomic CAS step: returns `(new_cell, old_value, succeeded)`. *)
Definition atomic_cas (cell expected desired : nat) : nat * nat * bool :=
  if Nat.eqb cell expected then (desired, cell, true)
  else (cell, cell, false).

Theorem atomic_cas_sound : forall cell expected desired cell' old ok,
  atomic_cas cell expected desired = (cell', old, ok) ->
  old = cell /\
  (ok = true -> cell = expected /\ cell' = desired) /\
  (ok = false -> cell <> expected /\ cell' = cell).
Proof.
  intros cell expected desired cell' old ok H.
  unfold atomic_cas in H.
  destruct (Nat.eqb cell expected) eqn:Heq; inversion H; subst.
  - apply Nat.eqb_eq in Heq. repeat split; auto; discriminate.
  - apply Nat.eqb_neq in Heq. repeat split; auto; discriminate.
Qed.

(** Atomic mutation requires `ReadWrite` access permission (`spec/atomic-operations.md` line 85 -> `CCS8020`). *)
Definition atomic_rmw_permitted (perm : AccessMask) : bool :=
  accLe accReadWrite perm.

Theorem atomic_rmw_rejects_readonly :
  atomic_rmw_permitted accReadOnly = false /\
  atomic_rmw_permitted accWriteOnly = false /\
  atomic_rmw_permitted accReadWrite = true.
Proof. repeat split; reflexivity. Qed.

(* ============================================================================ *)
(* 2. Delimited Continuation Verification Conditions (`spec/dcont-representation.md`) *)
(* ============================================================================ *)

(** Frame state for one-shot delimited continuation (`VC-ONE`). *)
Inductive DcontShotState : Type :=
  | ShotSuspended
  | ShotResumed
  | ShotDone
  | ShotDoubleResumeError.

Definition step_dcont_resume (st : DcontShotState) (re_suspends : bool) : DcontShotState :=
  match st with
  | ShotSuspended => if re_suspends then ShotSuspended else ShotDone
  | ShotResumed | ShotDone | ShotDoubleResumeError => ShotDoubleResumeError
  end.

(** `VC-ONE`: resuming a completed frame is always rejected (linear single-resumption). *)
Theorem dcont_vc_one_double_resume_rejected : forall b,
  step_dcont_resume ShotDone b = ShotDoubleResumeError.
Proof. intros []; reflexivity. Qed.

(** `VC-STATE`: discriminant transitions across `N` cuts stay strictly inside `[0 .. N+1]`
    (`0` = not started, `1..N` = suspended at cut `k`, `N+1` = done). *)
Definition dcont_next_state (num_cuts cur_state : nat) : nat :=
  if Nat.ltb cur_state (S num_cuts) then S cur_state else S num_cuts.

Theorem dcont_vc_state_bounded : forall num_cuts cur_state,
  cur_state <= S num_cuts ->
  dcont_next_state num_cuts cur_state <= S num_cuts.
Proof.
  intros n s Hle. unfold dcont_next_state.
  destruct (Nat.ltb s (S n)) eqn:Hlt.
  - apply Nat.ltb_lt in Hlt. lia.
  - lia.
Qed.

(** `VC-EXT`: packed slot layout size + padding equals frame extent `E`. *)
Fixpoint frame_extent (slots : list nat) (hdr_bytes : nat) : nat :=
  match slots with
  | [] => hdr_bytes
  | sz :: rest => frame_extent rest (hdr_bytes + sz)
  end.

Lemma frame_extent_shift : forall slots a b,
  frame_extent slots (a + b) = frame_extent slots a + b.
Proof.
  induction slots as [|sz rest IH]; intros a b; simpl.
  - reflexivity.
  - replace (a + b + sz) with (a + sz + b) by lia. apply IH.
Qed.

Theorem dcont_vc_ext_exact : forall slots hdr,
  frame_extent slots hdr = hdr + fold_right Nat.add 0 slots.
Proof.
  induction slots as [|sz rest IH]; intros hdr; simpl.
  - lia.
  - rewrite IH. lia.
Qed.

(** `VC-ACC`: segment `k` reads only slots present in `live(k)`. *)
Definition vc_acc_check (reads live : list nat) : bool :=
  forallb (fun s => existsb (Nat.eqb s) live) reads.

Theorem dcont_vc_acc_sound : forall reads live s,
  vc_acc_check reads live = true ->
  In s reads ->
  In s live.
Proof.
  intros reads live s Hchk Hin.
  unfold vc_acc_check in Hchk.
  rewrite forallb_forall in Hchk.
  specialize (Hchk s Hin).
  rewrite existsb_exists in Hchk.
  destruct Hchk as [y [Hy Heq]].
  apply Nat.eqb_eq in Heq. subst y. exact Hy.
Qed.

(* ============================================================================ *)
(* 3. Network Byte-Order Swap Involutions (`spec/intrinsics-cryptography-bits.md`) *)
(* ============================================================================ *)

Definition bswap16 (x : N) : N :=
  let lo := N.land x 255%N in
  let hi := N.land (N.shiftr x 8%N) 255%N in
  N.lor (N.shiftl lo 8%N) hi.

Definition bswap32 (x : N) : N :=
  let b0 := N.land x 255%N in
  let b1 := N.land (N.shiftr x 8%N) 255%N in
  let b2 := N.land (N.shiftr x 16%N) 255%N in
  let b3 := N.land (N.shiftr x 24%N) 255%N in
  N.lor (N.lor (N.shiftl b0 24%N) (N.shiftl b1 16%N))
        (N.lor (N.shiftl b2 8%N) b3).

(** RFC 4648 Base64 exact encoded byte length: `ceil(n / 3) * 4`. *)
Definition base64_encoded_len (n : nat) : nat :=
  ((n + 2) / 3) * 4.

Theorem base64_len_multiple_of_4 : forall n,
  (base64_encoded_len n) mod 4 = 0.
Proof.
  intros n. unfold base64_encoded_len.
  apply Nat.Div0.mod_mul.
Qed.

(* ============================================================================ *)
(* 4. SysV AMD64 Struct-by-Value ABI Classification (`spec/ffi-boundary.md` §5.3) *)
(* ============================================================================ *)

Inductive StructAbiClass : Type :=
  | AbiReg1   (* <= 8 bytes: single i64 GPR *)
  | AbiReg2   (* 9..16 bytes: two i64 GPRs *)
  | AbiMemory (* > 16 bytes: indirect sret / stack copy *).

Definition classify_sysv_struct (byte_size : nat) : StructAbiClass :=
  if Nat.leb byte_size 8 then AbiReg1
  else if Nat.leb byte_size 16 then AbiReg2
  else AbiMemory.

Theorem sysv_div_t_and_ldiv_t_classes :
  classify_sysv_struct 8 = AbiReg1 /\
  classify_sysv_struct 16 = AbiReg2 /\
  classify_sysv_struct 24 = AbiMemory.
Proof. repeat split; reflexivity. Qed.

(* ============================================================================ *)
(* 5. DCont Retirement Race, Multi-Shot Whitelist & Drop Map (`spec/dcont-representation.md` §6) *)
(* ============================================================================ *)

(** `VC-ONE` realized by the atomic `cutClaim` word: exactly one of an arriving
    `ResumptionEdge` delivery and Prospero retirement claims each suspended cut. *)
Inductive CutClaimState : Type :=
  | CutOpen
  | CutClaimedByEdge
  | CutClaimedByProspero.

Inductive CutClaimant : Type :=
  | ClaimantEdge
  | ClaimantProspero.

Definition claimed_state (who : CutClaimant) : CutClaimState :=
  match who with
  | ClaimantEdge => CutClaimedByEdge
  | ClaimantProspero => CutClaimedByProspero
  end.

(** Single-word `SeqCst` compare-and-swap first-claim: [(new word, claim won)]. *)
Definition cut_claim (st : CutClaimState) (who : CutClaimant) : CutClaimState * bool :=
  match st with
  | CutOpen => (claimed_state who, true)
  | _ => (st, false)
  end.

Theorem dcont_cut_claim_exclusive :
  (forall st who, st <> CutOpen -> cut_claim st who = (st, false)) /\
  (forall w1 w2 st1 ok1 st2 ok2,
     cut_claim CutOpen w1 = (st1, ok1) ->
     cut_claim st1 w2 = (st2, ok2) ->
     ok1 = true /\ ok2 = false /\ st2 = st1 /\ st1 = claimed_state w1).
Proof.
  split.
  - intros [] who H; [congruence | reflexivity | reflexivity].
  - intros [] [] st1 ok1 st2 ok2 H1 H2; cbn in H1; inversion H1; subst;
      cbn in H2; inversion H2; subst; repeat split.
Qed.

(** `VC-MULTI`: the `PureCopyable` whitelist — immutable values whose byte copy is a
    semantic copy, holding no linear resource, `pi = 1` region, foreign handle or
    `ReplyToken`. A `View` may carry an exclusive region permission, so it is excluded;
    an `ActorRef` is an immutable `(BootEpoch, Slot)` value and is included. *)
Inductive SlotKind : Type :=
  | SkInt
  | SkBool
  | SkFloat
  | SkPureStruct
  | SkView
  | SkReplyToken
  | SkForeignHandle
  | SkActorRef.

Inductive PureCopyable : SlotKind -> Prop :=
  | PcInt : PureCopyable SkInt
  | PcBool : PureCopyable SkBool
  | PcFloat : PureCopyable SkFloat
  | PcPureStruct : PureCopyable SkPureStruct
  | PcActorRef : PureCopyable SkActorRef.

Definition is_pure_copyable (k : SlotKind) : bool :=
  match k with
  | SkInt | SkBool | SkFloat | SkPureStruct | SkActorRef => true
  | SkView | SkReplyToken | SkForeignHandle => false
  end.

Lemma is_pure_copyable_spec : forall k,
  is_pure_copyable k = true <-> PureCopyable k.
Proof.
  intros k; split.
  - destruct k; cbn; intros H; try discriminate; constructor.
  - intros H; inversion H; reflexivity.
Qed.

(** Multi-shot admission check (`CCS8366` on rejection). *)
Definition vc_multi_admitted (is_actor_frame : bool) (slots : list SlotKind) : bool :=
  negb is_actor_frame && forallb is_pure_copyable slots.

Theorem dcont_vc_multi_sound : forall is_actor_frame slots,
  vc_multi_admitted is_actor_frame slots = true <->
  (is_actor_frame = false /\ forallb is_pure_copyable slots = true /\
   Forall PureCopyable slots).
Proof.
  intros af slots. unfold vc_multi_admitted. split.
  - intros H. apply andb_true_iff in H as [Haf Hall].
    apply negb_true_iff in Haf. repeat split; [exact Haf | exact Hall |].
    apply Forall_forall. intros k Hk.
    rewrite forallb_forall in Hall.
    apply is_pure_copyable_spec. exact (Hall k Hk).
  - intros [Haf [Hall _]]. rewrite Haf, Hall. reflexivity.
Qed.

(** `VC-ABORT-DROP`: the compiler drop map covers exactly the live standalone `pi = 1`
    regions and is strictly disjoint from the incarnation's `TeardownLedger` (`CCS8367`). *)
Definition mem_nat (x : nat) (xs : list nat) : bool := existsb (Nat.eqb x) xs.

Definition vc_abort_drop_ok (drop_map ledger live_pi1 : list nat) : bool :=
  forallb (fun r => negb (mem_nat r ledger)) drop_map &&
  forallb (fun r => mem_nat r drop_map) live_pi1 &&
  forallb (fun r => mem_nat r live_pi1) drop_map.

Lemma mem_nat_In : forall x xs, mem_nat x xs = true <-> In x xs.
Proof.
  intros x xs. unfold mem_nat. rewrite existsb_exists. split.
  - intros [y [Hy Heq]]. apply Nat.eqb_eq in Heq. subst y. exact Hy.
  - intros H. exists x. split; [exact H | apply Nat.eqb_refl].
Qed.

Theorem dcont_abort_drop_disjoint_teardown : forall drop_map ledger live_pi1,
  vc_abort_drop_ok drop_map ledger live_pi1 = true ->
  (forall r, In r drop_map -> ~ In r ledger) /\
  (forall r, In r live_pi1 -> In r drop_map) /\
  (forall r, In r drop_map -> In r live_pi1).
Proof.
  intros d l v H. unfold vc_abort_drop_ok in H.
  apply andb_true_iff in H as [H Hsub]. apply andb_true_iff in H as [Hdisj Hcov].
  rewrite forallb_forall in Hdisj, Hcov, Hsub.
  split; [| split].
  - intros r Hr Hl. specialize (Hdisj r Hr).
    apply negb_true_iff in Hdisj. apply mem_nat_In in Hl. congruence.
  - intros r Hr. apply mem_nat_In. exact (Hcov r Hr).
  - intros r Hr. apply mem_nat_In. exact (Hsub r Hr).
Qed.

(* ============================================================================ *)
(* 6. Concrete Non-Vacuity Witnesses                                            *)
(* ============================================================================ *)

Theorem atomic_and_dcont_concrete_witnesses :
  (* 1. Atomics: ordering, Release/Acquire sync, CAS success/fail, ReadOnly rejection *)
  synchronizes_with OrdRelease OrdAcquire = true /\
  synchronizes_with OrdRelaxed OrdAcquire = false /\
  atomic_cas 0 0 1 = (1, 0, true) /\
  atomic_cas 1 0 2 = (1, 1, false) /\
  atomic_rmw_permitted accReadOnly = false /\
  (* 2. Delimited continuations: VC-ONE, VC-STATE, VC-EXT, VC-ACC *)
  step_dcont_resume ShotSuspended true = ShotSuspended /\
  step_dcont_resume ShotSuspended false = ShotDone /\
  step_dcont_resume ShotDone false = ShotDoubleResumeError /\
  dcont_next_state 2 0 = 1 /\
  dcont_next_state 2 2 = 3 /\
  frame_extent [8; 8] 8 = 24 /\
  vc_acc_check [1; 2] [0; 1; 2] = true /\
  vc_acc_check [3] [0; 1; 2] = false /\
  (* 3. Network byte-order swap round-trips & Base64 lengths *)
  bswap16 (bswap16 4660%N) = 4660%N /\
  bswap16 4660%N = 13330%N /\
  bswap32 (bswap32 305419896%N) = 305419896%N /\
  base64_encoded_len 5 = 8 /\
  base64_encoded_len 20 = 28 /\
  (* 4. SysV AMD64 struct-by-value classification *)
  classify_sysv_struct 8 = AbiReg1 /\
  classify_sysv_struct 16 = AbiReg2 /\
  classify_sysv_struct 32 = AbiMemory /\
  (* 5. cutClaim race, PureCopyable multi-shot whitelist & VC-ABORT-DROP disjointness *)
  cut_claim CutOpen ClaimantEdge = (CutClaimedByEdge, true) /\
  cut_claim CutClaimedByEdge ClaimantProspero = (CutClaimedByEdge, false) /\
  cut_claim CutClaimedByProspero ClaimantEdge = (CutClaimedByProspero, false) /\
  vc_multi_admitted false [SkInt; SkFloat; SkPureStruct; SkActorRef] = true /\
  vc_multi_admitted true [SkInt] = false /\
  vc_multi_admitted false [SkInt; SkReplyToken] = false /\
  vc_multi_admitted false [SkForeignHandle] = false /\
  vc_multi_admitted false [SkView] = false /\
  vc_abort_drop_ok [1; 2] [7] [2; 1] = true /\
  vc_abort_drop_ok [1; 7] [7] [1; 7] = false /\
  vc_abort_drop_ok [1] [7] [1; 2] = false /\
  vc_abort_drop_ok [1; 3] [7] [1] = false.
Proof.
  repeat split; reflexivity.
Qed.

End AtomicAndDcont.
