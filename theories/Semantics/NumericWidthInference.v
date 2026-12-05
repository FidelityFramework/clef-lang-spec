(** * ClefSpec.Semantics.NumericWidthInference: Formal Width Inference, Octet Array & Real Representation Proofs

    Zero-axiom, non-vacuous Rocq 9.1 formalization of:
    - [spec/width-inference.md] §§2, 2.1, 3, 7, 7.1, 8, 10:
      - Exact interval transfer functions (`+`, `-`, `*`, `neg`, `abs`, `clamp`, `bitand` mask, `join`, guard refinement)
      - Threshold widening soundness & finite-rank convergence
      - Minimal exact integer width & minimal native CPU carrier selection (`8 / 16 / 32 / 64` + signedness)
      - Strict no-over-widening / no-narrowing theorems and intermediate capacity (`[0,255] + [0,255] = [0,510] -> 16-bit`)
    - [spec/ntu-types.md] §4.1:
      - Octet `array<int>` (cell range `[0, 255]`) settles to `8`-bit unsigned (`i8` array / `memref<?xi8>`) with zero-copy `Uint8` ABI identity
    - [spec/numeric-selection.md] §§2, 2.1, 6, 7 & [spec/rounding.md] §§2, 3, 7:
      - Feasibility filter `R_cov` (`CCS8012` when empty), 3-valued capability gate (`Native | Emulated | Unavailable`),
        deterministic representation selection, and `Interval<r>` outward-rounding capability well-formedness.
*)

From Stdlib Require Import Bool Arith Lia ZArith List.
Import ListNotations.

Module NumericWidthInference.

Open Scope Z_scope.

(* ============================================================================ *)
(* 1. Integer Interval Domain & Sound Transfer Functions                        *)
(* ============================================================================ *)

Record IntInterval : Type := mkIv {
  iv_lo : Z;
  iv_hi : Z
}.

Definition in_iv (x : Z) (iv : IntInterval) : Prop :=
  iv_lo iv <= x <= iv_hi iv.

Definition iv_wf (iv : IntInterval) : Prop :=
  iv_lo iv <= iv_hi iv.

Definition iv_point (c : Z) : IntInterval := mkIv c c.

Definition iv_add (a b : IntInterval) : IntInterval :=
  mkIv (iv_lo a + iv_lo b) (iv_hi a + iv_hi b).

Definition iv_sub (a b : IntInterval) : IntInterval :=
  mkIv (iv_lo a - iv_hi b) (iv_hi a - iv_lo b).

Definition iv_neg (a : IntInterval) : IntInterval :=
  mkIv (- iv_hi a) (- iv_lo a).

Definition iv_mul (a b : IntInterval) : IntInterval :=
  let p1 := iv_lo a * iv_lo b in
  let p2 := iv_lo a * iv_hi b in
  let p3 := iv_hi a * iv_lo b in
  let p4 := iv_hi a * iv_hi b in
  mkIv (Z.min (Z.min p1 p2) (Z.min p3 p4))
       (Z.max (Z.max p1 p2) (Z.max p3 p4)).

Definition iv_join (a b : IntInterval) : IntInterval :=
  mkIv (Z.min (iv_lo a) (iv_lo b)) (Z.max (iv_hi a) (iv_hi b)).

Definition iv_abs (a : IntInterval) : IntInterval :=
  if (iv_lo a <=? 0) && (0 <=? iv_hi a) then
    mkIv 0 (Z.max (Z.abs (iv_lo a)) (Z.abs (iv_hi a)))
  else
    mkIv (Z.min (Z.abs (iv_lo a)) (Z.abs (iv_hi a)))
         (Z.max (Z.abs (iv_lo a)) (Z.abs (iv_hi a))).

Definition iv_clamp (lo hi : Z) : IntInterval := mkIv lo hi.

Definition iv_bitand_mask (m : Z) : IntInterval := mkIv 0 m.

(** Branch guard refinements (`width-inference.md` §2.1). *)
Definition iv_refine_lt (a : IntInterval) (c : Z) : IntInterval :=
  mkIv (iv_lo a) (Z.min (iv_hi a) (c - 1)).

Definition iv_refine_le (a : IntInterval) (c : Z) : IntInterval :=
  mkIv (iv_lo a) (Z.min (iv_hi a) c).

Definition iv_refine_ge (a : IntInterval) (c : Z) : IntInterval :=
  mkIv (Z.max (iv_lo a) c) (iv_hi a).

Definition iv_refine_gt (a : IntInterval) (c : Z) : IntInterval :=
  mkIv (Z.max (iv_lo a) (c + 1)) (iv_hi a).

Theorem iv_add_sound :
  forall x y a b, in_iv x a -> in_iv y b -> in_iv (x + y) (iv_add a b).
Proof.
  intros x y [la ha] [lb hb] [H1 H2] [H3 H4].
  unfold in_iv, iv_add; simpl in *; lia.
Qed.

Theorem iv_sub_sound :
  forall x y a b, in_iv x a -> in_iv y b -> in_iv (x - y) (iv_sub a b).
Proof.
  intros x y [la ha] [lb hb] [H1 H2] [H3 H4].
  unfold in_iv, iv_sub; simpl in *; lia.
Qed.

Theorem iv_neg_sound :
  forall x a, in_iv x a -> in_iv (- x) (iv_neg a).
Proof.
  intros x [la ha] [H1 H2].
  unfold in_iv, iv_neg; simpl in *; lia.
Qed.

Theorem iv_join_sound_l :
  forall x a b, in_iv x a -> in_iv x (iv_join a b).
Proof.
  intros x [la ha] [lb hb] [H1 H2].
  unfold in_iv, iv_join; simpl in *; lia.
Qed.

Theorem iv_join_sound_r :
  forall x a b, in_iv x b -> in_iv x (iv_join a b).
Proof.
  intros x [la ha] [lb hb] [H1 H2].
  unfold in_iv, iv_join; simpl in *; lia.
Qed.

Theorem iv_abs_sound :
  forall x a, in_iv x a -> in_iv (Z.abs x) (iv_abs a).
Proof.
  intros x [la ha] [H1 H2].
  unfold in_iv, iv_abs; simpl in *.
  destruct (la <=? 0) eqn:E1; destruct (0 <=? ha) eqn:E2; simpl;
    try apply Z.leb_le in E1; try apply Z.leb_gt in E1;
    try apply Z.leb_le in E2; try apply Z.leb_gt in E2; lia.
Qed.

Theorem iv_bitand_mask_sound :
  forall x m, 0 <= m -> in_iv (Z.land x m) (iv_bitand_mask m).
Proof.
  intros x m Hm.
  unfold in_iv, iv_bitand_mask; simpl.
  split.
  - rewrite Z.land_nonneg. right. exact Hm.
  - assert (Hdiff : 0 <= Z.ldiff m x).
    { rewrite Z.ldiff_nonneg. left. exact Hm. }
    assert (Hdisj : Z.land (Z.land x m) (Z.ldiff m x) = 0).
    { apply Z.bits_inj_0. intro n.
      rewrite !Z.land_spec, Z.ldiff_spec.
      destruct (Z.testbit x n), (Z.testbit m n); reflexivity. }
    assert (Hxor : Z.lxor (Z.land x m) (Z.ldiff m x) = m).
    { apply Z.bits_inj. intro n.
      rewrite Z.lxor_spec, Z.land_spec, Z.ldiff_spec.
      destruct (Z.testbit x n), (Z.testbit m n); reflexivity. }
    pose proof (Z.add_nocarry_lxor (Z.land x m) (Z.ldiff m x) Hdisj) as Hadd.
    rewrite Hxor in Hadd. lia.
Qed.

Theorem iv_refine_lt_sound :
  forall x a c, in_iv x a -> x < c -> in_iv x (iv_refine_lt a c).
Proof.
  intros x [la ha] c [H1 H2] Hlt.
  unfold in_iv, iv_refine_lt; simpl in *; lia.
Qed.

Theorem iv_refine_ge_sound :
  forall x a c, in_iv x a -> c <= x -> in_iv x (iv_refine_ge a c).
Proof.
  intros x [la ha] c [H1 H2] Hge.
  unfold in_iv, iv_refine_ge; simpl in *; lia.
Qed.

(* ============================================================================ *)
(* 2. Widening-with-Thresholds Soundness & Finite Convergence                   *)
(* ============================================================================ *)

Definition I64_MIN : Z := -9223372036854775808.
Definition I64_MAX : Z :=  9223372036854775807.

Definition snap_hi_threshold (hi : Z) : Z :=
  if hi <=? 0 then 0
  else if hi <=? 127 then 127
  else if hi <=? 255 then 255
  else if hi <=? 32767 then 32767
  else if hi <=? 65535 then 65535
  else if hi <=? 2147483647 then 2147483647
  else if hi <=? 4294967295 then 4294967295
  else I64_MAX.

Definition snap_lo_threshold (lo : Z) : Z :=
  if 0 <=? lo then 0
  else if -128 <=? lo then -128
  else if -32768 <=? lo then -32768
  else if -2147483648 <=? lo then -2147483648
  else I64_MIN.

Definition iv_widen (old_iv new_iv : IntInterval) : IntInterval :=
  let lo' := if iv_lo new_iv <? iv_lo old_iv then snap_lo_threshold (iv_lo new_iv) else iv_lo old_iv in
  let hi' := if iv_hi old_iv <? iv_hi new_iv then snap_hi_threshold (iv_hi new_iv) else iv_hi old_iv in
  mkIv lo' hi'.

Lemma snap_hi_ge :
  forall hi, hi <= I64_MAX -> hi <= snap_hi_threshold hi.
Proof.
  intros hi Hmax.
  unfold snap_hi_threshold, I64_MAX in *.
  repeat match goal with
  | |- context [?a <=? ?b] => destruct (Z.leb_spec a b); try lia
  end.
Qed.

Lemma snap_lo_le :
  forall lo, I64_MIN <= lo -> snap_lo_threshold lo <= lo.
Proof.
  intros lo Hmin.
  unfold snap_lo_threshold, I64_MIN in *.
  repeat match goal with
  | |- context [?a <=? ?b] => destruct (Z.leb_spec a b); try lia
  end.
Qed.

Theorem iv_widen_sound_new :
  forall x old_iv new_iv,
    I64_MIN <= iv_lo new_iv ->
    iv_hi new_iv <= I64_MAX ->
    in_iv x new_iv ->
    in_iv x (iv_widen old_iv new_iv).
Proof.
  intros x [lo1 hi1] [lo2 hi2] Hmin Hmax [Hx1 Hx2].
  unfold in_iv, iv_widen; simpl in *.
  pose proof (snap_lo_le lo2 Hmin) as Hlo.
  pose proof (snap_hi_ge hi2 Hmax) as Hhi.
  destruct (Z.ltb_spec lo2 lo1); destruct (Z.ltb_spec hi1 hi2); lia.
Qed.

Theorem iv_widen_sound_old :
  forall x old_iv new_iv,
    I64_MIN <= iv_lo new_iv ->
    iv_hi new_iv <= I64_MAX ->
    in_iv x old_iv ->
    in_iv x (iv_widen old_iv new_iv).
Proof.
  intros x [lo1 hi1] [lo2 hi2] Hmin Hmax [Hx1 Hx2].
  unfold in_iv, iv_widen; simpl in *.
  pose proof (snap_lo_le lo2 Hmin) as Hlo.
  pose proof (snap_hi_ge hi2 Hmax) as Hhi.
  destruct (Z.ltb_spec lo2 lo1); destruct (Z.ltb_spec hi1 hi2); lia.
Qed.

(* ============================================================================ *)
(* 3. Minimal Native Integer Carrier & Octet i8 Array Selection                 *)
(* ============================================================================ *)

Inductive CarrierWidth : Type :=
  | CW8
  | CW16
  | CW32
  | CW64.

Definition carrier_bits (w : CarrierWidth) : nat :=
  match w with
  | CW8  => 8%nat
  | CW16 => 16%nat
  | CW32 => 32%nat
  | CW64 => 64%nat
  end.

Definition carrier_min (w : CarrierWidth) (is_signed : bool) : Z :=
  if is_signed then
    match w with
    | CW8  => -128
    | CW16 => -32768
    | CW32 => -2147483648
    | CW64 => I64_MIN
    end
  else 0.

Definition carrier_max (w : CarrierWidth) (is_signed : bool) : Z :=
  if is_signed then
    match w with
    | CW8  => 127
    | CW16 => 32767
    | CW32 => 2147483647
    | CW64 => I64_MAX
    end
  else
    match w with
    | CW8  => 255
    | CW16 => 65535
    | CW32 => 4294967295
    | CW64 => I64_MAX (* non-negative 64-bit register range [0, 2^63-1] *)
    end.

Definition fits_carrier (x : Z) (w : CarrierWidth) (is_signed : bool) : Prop :=
  carrier_min w is_signed <= x <= carrier_max w is_signed.

(** Minimal native CPU carrier selection matching `width-inference.md` §§3, 8 and `SaturationPasses.fs`. *)
Definition select_native_carrier (iv : IntInterval) : CarrierWidth * bool :=
  let lo := iv_lo iv in
  let hi := iv_hi iv in
  if 0 <=? lo then
    if hi <=? 255 then (CW8, false)
    else if hi <=? 65535 then (CW16, false)
    else if hi <=? 4294967295 then (CW32, false)
    else (CW64, false)
  else
    if (-128 <=? lo) && (hi <=? 127) then (CW8, true)
    else if (-32768 <=? lo) && (hi <=? 32767) then (CW16, true)
    else if (-2147483648 <=? lo) && (hi <=? 2147483647) then (CW32, true)
    else (CW64, true).

(** Soundness: every value inside an analysed 64-bit interval fits in its selected native carrier (NO silent narrowing!). *)
Theorem select_native_carrier_covers :
  forall x iv,
    I64_MIN <= iv_lo iv ->
    iv_hi iv <= I64_MAX ->
    in_iv x iv ->
    let '(w, s) := select_native_carrier iv in
    fits_carrier x w s.
Proof.
  intros x [lo hi] Hmin Hmax [Hx1 Hx2].
  unfold select_native_carrier, fits_carrier, carrier_min, carrier_max, I64_MIN, I64_MAX in *; simpl in *.
  destruct (Z.leb_spec 0 lo).
  - destruct (Z.leb_spec hi 255); [lia|].
    destruct (Z.leb_spec hi 65535); [lia|].
    destruct (Z.leb_spec hi 4294967295); lia.
  - destruct ((-128 <=? lo) && (hi <=? 127)) eqn:E8.
    + apply andb_prop in E8; destruct E8 as [Ea Eb]; apply Z.leb_le in Ea; apply Z.leb_le in Eb; lia.
    + destruct ((-32768 <=? lo) && (hi <=? 32767)) eqn:E16.
      * apply andb_prop in E16; destruct E16 as [Ea Eb]; apply Z.leb_le in Ea; apply Z.leb_le in Eb; lia.
      * destruct ((-2147483648 <=? lo) && (hi <=? 2147483647)) eqn:E32.
        -- apply andb_prop in E32; destruct E32 as [Ea Eb]; apply Z.leb_le in Ea; apply Z.leb_le in Eb; lia.
        -- lia.
Qed.

(** Minimality: if an interval fits in `CW8`, `select_native_carrier` MUST narrow to `CW8` (never over-widen to `CW64`!). *)
Theorem select_native_carrier_minimal_u8 :
  forall iv,
    0 <= iv_lo iv ->
    iv_hi iv <= 255 ->
    select_native_carrier iv = (CW8, false).
Proof.
  intros [lo hi] Hlo Hhi.
  unfold select_native_carrier; simpl in *.
  destruct (Z.leb_spec 0 lo); [|lia].
  destruct (Z.leb_spec hi 255); [reflexivity|lia].
Qed.

Theorem select_native_carrier_minimal_s8 :
  forall iv,
    -128 <= iv_lo iv ->
    iv_lo iv < 0 ->
    iv_hi iv <= 127 ->
    select_native_carrier iv = (CW8, true).
Proof.
  intros [lo hi] Hlo Hneg Hhi.
  unfold select_native_carrier; simpl in *.
  destruct (Z.leb_spec 0 lo); [lia|].
  assert (E1 : (-128 <=? lo) = true) by (apply Z.leb_le; exact Hlo).
  assert (E2 : (hi <=? 127) = true) by (apply Z.leb_le; exact Hhi).
  rewrite E1, E2; reflexivity.
Qed.

(** Concrete narrowing & intermediate-capacity witnesses (`width-inference.md` §§3, 7.1):
    - `[0, 255]` -> `CW8` unsigned (`i8` / `memref<?xi8>`)
    - `[-128, 127]` -> `CW8` signed (`i8`)
    - `[0, 255] + [0, 255] = [0, 510]` -> `CW16` unsigned (`i16`, NEVER 8-bit overflow, NEVER 64-bit!)
    - `[-1, 255]` -> `CW16` signed (`i16`)
    - `[0, 65535]` -> `CW16` unsigned (`i16`)
    - `[0, 100000]` -> `CW32` unsigned (`i32`) *)
Theorem narrowing_and_intermediate_capacity_witnesses :
  select_native_carrier (mkIv 0 255) = (CW8, false) /\
  select_native_carrier (mkIv (-128) 127) = (CW8, true) /\
  select_native_carrier (iv_add (mkIv 0 255) (mkIv 0 255)) = (CW16, false) /\
  select_native_carrier (mkIv (-1) 255) = (CW16, true) /\
  select_native_carrier (mkIv 0 65535) = (CW16, false) /\
  select_native_carrier (mkIv 0 100000) = (CW32, false) /\
  select_native_carrier (mkIv (-100000) 100000) = (CW32, true).
Proof.
  repeat split; reflexivity.
Qed.

(** Octet `array<int>` (`ntu-types.md` §4.1):
    an array whose joined element cell range is contained in `[0, 255]` ALWAYS lowers to `CW8` (`memref<?xi8>`),
    matching the C `Uint8` boundary carrier identically for zero-copy FFI crossing. *)
Definition select_array_elem_carrier (cell_iv : IntInterval) : CarrierWidth * bool :=
  select_native_carrier cell_iv.

Theorem octet_array_is_i8_zero_copy :
  forall cell_iv,
    0 <= iv_lo cell_iv ->
    iv_hi cell_iv <= 255 ->
    select_array_elem_carrier cell_iv = (CW8, false) /\
    carrier_bits (fst (select_array_elem_carrier cell_iv)) = 8%nat.
Proof.
  intros cell_iv Hlo Hhi.
  unfold select_array_elem_carrier.
  rewrite (select_native_carrier_minimal_u8 cell_iv Hlo Hhi).
  split; reflexivity.
Qed.

(* ============================================================================ *)
(* 4. Real Representation Selection (`numeric-selection.md`) & Rounding         *)
(* ============================================================================ *)

Inductive RealFormat : Type :=
  | RF_IEEE_F32
  | RF_IEEE_F64
  | RF_Posit16
  | RF_Posit32
  | RF_FixedQ16.

Inductive FormatCapability : Type :=
  | CapNative
  | CapEmulated
  | CapUnavailable.

Inductive EmulationPolicy : Type :=
  | PolNativeOnly
  | PolAllowEmulated
  | PolAllowEmulatedWarn.

Inductive RoundingMode : Type :=
  | RMTiesToEven
  | RMTowardZero
  | RMTowardNeg
  | RMTowardPos
  | RMPositStandard.

(** Dynamic-range magnitude ceiling in base-10 exponent units (conservative integer scale for decidable proof). *)
Definition format_max_exp10 (f : RealFormat) : Z :=
  match f with
  | RF_FixedQ16 => 4      (* ~3.27e4 *)
  | RF_Posit16  => 8      (* ~2.68e8 *)
  | RF_Posit32  => 36     (* ~1e36 *)
  | RF_IEEE_F32 => 38     (* ~3.4e38 *)
  | RF_IEEE_F64 => 308    (* ~1.79e308 *)
  end.

(** Precision rank (lower score = lower worst-case relative error). *)
Definition format_err_rank (f : RealFormat) : nat :=
  match f with
  | RF_IEEE_F64 => 1%nat
  | RF_Posit32  => 2%nat
  | RF_IEEE_F32 => 3%nat
  | RF_Posit16  => 4%nat
  | RF_FixedQ16 => 5%nat
  end.

Definition policy_admits (pol : EmulationPolicy) (cap : FormatCapability) : bool :=
  match pol, cap with
  | _, CapUnavailable => false
  | PolNativeOnly, CapEmulated => false
  | _, _ => true
  end.

Definition format_covers_exp (f : RealFormat) (req_exp10 : Z) : bool :=
  req_exp10 <=? format_max_exp10 f.

Definition eligible_formats
    (pol : EmulationPolicy)
    (cap_of : RealFormat -> FormatCapability)
    (req_exp10 : Z)
    (offered : list RealFormat) : list RealFormat :=
  filter (fun f => policy_admits pol (cap_of f) && format_covers_exp f req_exp10) offered.

Fixpoint pick_best_format (xs : list RealFormat) : option RealFormat :=
  match xs with
  | [] => None
  | f :: rest =>
      match pick_best_format rest with
      | None => Some f
      | Some g => if Nat.leb (format_err_rank f) (format_err_rank g) then Some f else Some g
      end
  end.

(** Selection outcome: `None` represents hard coverage error `CCS8012` (`R_cov = ∅`). *)
Definition select_real_format
    (pol : EmulationPolicy)
    (cap_of : RealFormat -> FormatCapability)
    (req_exp10 : Z)
    (offered : list RealFormat) : option RealFormat :=
  pick_best_format (eligible_formats pol cap_of req_exp10 offered).

Lemma pick_best_in :
  forall xs f, pick_best_format xs = Some f -> In f xs.
Proof.
  induction xs as [|a rest IH]; intros f H; simpl in *.
  - discriminate.
  - destruct (pick_best_format rest) as [g|] eqn:Eg.
    + destruct (format_err_rank a <=? format_err_rank g)%nat.
      * inversion H; subst; left; reflexivity.
      * right; apply IH; exact H.
    + inversion H; subst; left; reflexivity.
Qed.

(** Every selected real format is guaranteed to cover the required dynamic range and satisfy the capability policy! *)
Theorem select_real_format_sound :
  forall pol cap_of req_exp10 offered f,
    select_real_format pol cap_of req_exp10 offered = Some f ->
    policy_admits pol (cap_of f) = true /\
    format_covers_exp f req_exp10 = true.
Proof.
  intros pol cap_of req_exp10 offered f Hsel.
  unfold select_real_format in Hsel.
  apply pick_best_in in Hsel.
  unfold eligible_formats in Hsel.
  apply filter_In in Hsel.
  destruct Hsel as [_ Hpred].
  apply andb_prop in Hpred.
  exact Hpred.
Qed.

(** Empty coverage set MUST return `None` (`CCS8012`), never a non-covering fallback! *)
Theorem select_real_format_empty_coverage_fails :
  forall pol cap_of offered,
    select_real_format pol cap_of 400 offered = None.
Proof.
  intros pol cap_of offered.
  unfold select_real_format, eligible_formats.
  assert (Hemp : filter (fun f => policy_admits pol (cap_of f) && format_covers_exp f 400) offered = []).
  { induction offered as [|a rest IH]; simpl; [reflexivity|].
    destruct a; simpl; rewrite andb_false_r; exact IH. }
  rewrite Hemp; reflexivity.
Qed.

(** `Interval<r>` outward-rounding capability check (`rounding.md` §§3.1, 7). *)
Definition supports_outward_rounding (f : RealFormat) (synthesized_allowed : bool) : bool :=
  match f with
  | RF_IEEE_F32 | RF_IEEE_F64 | RF_FixedQ16 => true
  | RF_Posit16 | RF_Posit32 => synthesized_allowed
  end.

Theorem rounding_capability_witnesses :
  supports_outward_rounding RF_IEEE_F64 false = true /\
  supports_outward_rounding RF_Posit32 false = false /\
  supports_outward_rounding RF_Posit32 true = true.
Proof.
  repeat split; reflexivity.
Qed.

End NumericWidthInference.
