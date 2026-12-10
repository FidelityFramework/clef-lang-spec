(** * ClefSpec.Boundary.BareWireCodec: BARE ULEB128/ZigZag Wire Codec & Zero-Copy View Bounds

    Formal invariants backing [BAREWire/src/Encoding/] and [BAREWire/src/Memory/View.fs]:
      1. 7-bit ULEB128 byte-stream encode/decode exact round-trip & byte validity
      2. ZigZag + ULEB128 signed integer byte-stream round-trip
      3. Length-prefixed byte frame round-trip & sticky [Cursor.Fault] propagation
      4. Zero-copy [MemView] sub-slice bounds safety composed with [AccessLattice.projectPerm]

    Zero axioms. Verified via [rocqchk -norec -o] through [build.ps1].
*)

From Stdlib Require Import Arith Bool List Lia ZArith.
Import ListNotations.

From ClefSpec.Semantics Require Import AccessLattice.
From ClefSpec.Boundary Require Import FarscapeBoundary.

Module BareWireCodec.

(* ============================================================================ *)
(* 1. BARE 7-Bit ULEB128 Byte-Stream Codec (BAREWire/src/Encoding/Encoder.fs)   *)
(* ============================================================================ *)

Fixpoint encode_uleb128_fuel (fuel n : nat) : list nat :=
  match fuel with
  | 0 => [n mod 128]
  | S f =>
      if n <? 128 then [n]
      else (128 + (n mod 128)) :: encode_uleb128_fuel f (n / 128)
  end.

Definition encode_uleb128 (n : nat) : list nat :=
  encode_uleb128_fuel (S n) n.

Fixpoint decode_uleb128 (bs : list nat) : option (nat * list nat) :=
  match bs with
  | [] => None
  | b :: rest =>
      if b <? 128 then Some (b, rest)
      else
        match decode_uleb128 rest with
        | Some (hi, tail) => Some ((b - 128) + 128 * hi, tail)
        | None => None
        end
  end.

Lemma encode_uleb128_fuel_bytes_valid :
  forall fuel n, Forall (fun b => b < 256) (encode_uleb128_fuel fuel n).
Proof.
  induction fuel as [| f IH]; intros n; cbn [encode_uleb128_fuel].
  - constructor; [pose proof (Nat.mod_upper_bound n 128 ltac:(lia)); lia | constructor].
  - destruct (Nat.ltb_spec n 128) as [Hlt | Hge].
    + constructor; [lia | constructor].
    + constructor.
      * pose proof (Nat.mod_upper_bound n 128 ltac:(lia)); lia.
      * apply IH.
Qed.

Theorem uleb128_bytes_valid :
  forall n, Forall (fun b => b < 256) (encode_uleb128 n).
Proof.
  intros n. apply encode_uleb128_fuel_bytes_valid.
Qed.

Lemma uleb128_fuel_roundtrip :
  forall fuel n rest,
    n < fuel ->
    decode_uleb128 (encode_uleb128_fuel fuel n ++ rest) = Some (n, rest).
Proof.
  induction fuel as [| f IH]; intros n rest Hlt; [lia |].
  cbn [encode_uleb128_fuel].
  destruct (Nat.ltb_spec n 128) as [Hn | Hn].
  - cbn [app decode_uleb128]. destruct (Nat.ltb_spec n 128); [reflexivity | lia].
  - cbn [app decode_uleb128].
    pose proof (Nat.mod_upper_bound n 128 ltac:(lia)) as Hmod.
    destruct (Nat.ltb_spec (128 + n mod 128) 128); [lia |].
    assert (Hdiv_lt : n / 128 < f).
    { pose proof (Nat.div_mod n 128 ltac:(lia)). lia. }
    rewrite (IH (n / 128) rest Hdiv_lt).
    f_equal. f_equal.
    pose proof (Nat.div_mod n 128 ltac:(lia)). lia.
Qed.

(** Lossless BARE unsigned varint byte-stream round-trip for every natural number. *)
Theorem uleb128_roundtrip_exact :
  forall n rest,
    decode_uleb128 (encode_uleb128 n ++ rest) = Some (n, rest).
Proof.
  intros n rest.
  apply uleb128_fuel_roundtrip. lia.
Qed.

(* ============================================================================ *)
(* 2. BARE Signed Varint (ZigZag + ULEB128) Byte-Stream Codec                   *)
(* ============================================================================ *)

Definition encode_sleb_zigzag (z : Z) : list nat :=
  encode_uleb128 (FarscapeBoundary.zigzag_encode z).

Definition decode_sleb_zigzag (bs : list nat) : option (Z * list nat) :=
  match decode_uleb128 bs with
  | Some (u, rest) => Some (FarscapeBoundary.zigzag_decode u, rest)
  | None => None
  end.

Theorem sleb_zigzag_byte_roundtrip :
  forall z rest,
    decode_sleb_zigzag (encode_sleb_zigzag z ++ rest) = Some (z, rest).
Proof.
  intros z rest. unfold encode_sleb_zigzag, decode_sleb_zigzag.
  rewrite uleb128_roundtrip_exact.
  rewrite FarscapeBoundary.zigzag_roundtrip.
  reflexivity.
Qed.

(* ============================================================================ *)
(* 3. Length-Prefixed Framing & Sticky Cursor Fault Propagation                 *)
(* ============================================================================ *)

Definition encode_frame (payload : list nat) : list nat :=
  encode_uleb128 (length payload) ++ payload.

Definition decode_frame (bs : list nat) : option (list nat * list nat) :=
  match decode_uleb128 bs with
  | Some (len, after_len) => FarscapeBoundary.take_exact len after_len
  | None => None
  end.

Theorem bare_frame_roundtrip_exact :
  forall payload rest,
    decode_frame (encode_frame payload ++ rest) = Some (payload, rest).
Proof.
  intros payload rest. unfold encode_frame, decode_frame.
  rewrite <- app_assoc.
  rewrite uleb128_roundtrip_exact.
  apply FarscapeBoundary.take_exact_app.
Qed.

(** Sticky [Cursor.Fault] propagation matching [BAREWire.Encoding.Cursor]:
    Representing cursor state as [option nat] ([None] = [Cursor.Fault]),
    sequential write steps of sizes [ks] stay faulted forever once any write
    exceeds [cap], and succeed iff [off + sum ks <= cap]. *)
Definition cursor_step (cap : nat) (st : option nat) (need : nat) : option nat :=
  match st with
  | None => None
  | Some off => if off + need <=? cap then Some (off + need) else None
  end.

Fixpoint cursor_run (cap : nat) (st : option nat) (needs : list nat) : option nat :=
  match needs with
  | [] => st
  | k :: rest => cursor_run cap (cursor_step cap st k) rest
  end.

Theorem cursor_fault_sticky :
  forall cap needs, cursor_run cap None needs = None.
Proof.
  intros cap needs. induction needs as [| k rest IH]; simpl; [reflexivity | exact IH].
Qed.

Theorem cursor_run_in_bounds :
  forall cap needs off final_off,
    off <= cap ->
    cursor_run cap (Some off) needs = Some final_off ->
    off <= final_off /\ final_off <= cap.
Proof.
  intros cap needs. induction needs as [| k rest IH]; intros off final_off Hoff Hrun; simpl in *.
  - injection Hrun as ->. lia.
  - destruct (Nat.leb_spec (off + k) cap) as [Hfit | Hno].
    + destruct (IH (off + k) final_off Hfit Hrun) as [H1 H2]. lia.
    + rewrite cursor_fault_sticky in Hrun. discriminate.
Qed.

(* ============================================================================ *)
(* 4. Zero-Copy MemView Sub-Slice Bounds & AccessLattice Composition            *)
(* ============================================================================ *)

Record MemView : Type := mkMemView {
  mv_off  : nat;
  mv_len  : nat;
  mv_perm : AccessMask
}.

Definition view_wf (backing_len : nat) (v : MemView) : Prop :=
  mv_off v + mv_len v <= backing_len.

Definition subslice_view (v : MemView) (rel_off sub_len : nat) (child_perm : AccessMask) : option MemView :=
  if rel_off + sub_len <=? mv_len v then
    Some (mkMemView (mv_off v + rel_off) sub_len (projectPerm (mv_perm v) child_perm))
  else
    None.

(** Any successful zero-copy sub-slice of a well-formed [MemView]:
    1. Remains strictly contained within the parent view AND within [backing_len].
    2. Never widens permissions ([accLe (mv_perm v') (mv_perm v) = true]).
    3. If the parent view is [accReadOnly], blocks any [OpStore] through the sub-slice. *)
Theorem view_subslice_bounds_and_perm_safe :
  forall backing v rel_off sub_len child_perm v',
    view_wf backing v ->
    subslice_view v rel_off sub_len child_perm = Some v' ->
    view_wf backing v' /\
    mv_off v <= mv_off v' /\
    mv_off v' + mv_len v' <= mv_off v + mv_len v /\
    accLe (mv_perm v') (mv_perm v) = true /\
    (mv_perm v = accReadOnly -> accLe (traceDemand [OpStore]) (mv_perm v') = false).
Proof.
  intros backing v rel_off sub_len child_perm v' Hwf Hsub.
  unfold subslice_view in Hsub.
  destruct (Nat.leb_spec (rel_off + sub_len) (mv_len v)) as [Hfit | Hno]; [| discriminate].
  injection Hsub as <-. unfold view_wf in *; simpl.
  split; [lia |].
  split; [lia |].
  split; [lia |].
  split; [apply projectPerm_never_widens |].
  intros Hro. rewrite Hro. apply readonly_projection_store_rejected.
Qed.

End BareWireCodec.
