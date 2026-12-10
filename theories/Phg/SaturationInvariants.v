(** * ClefSpec.Phg.SaturationInvariants: S4 Interval Analysis & S5 Escape-to-Placement Soundness

    Formal invariants backing [clef/src/Compiler/SaturationPasses.fs] (S4 & S5)
    and [clef/src/Compiler/BoundaryChecker.fs] (carrier range elision):
      1. S4 64-bit integer interval arithmetic ([iv_add], [iv_sub], [iv_neg], [iv_join])
      2. S4 carrier width-bounds containment & guard elision via [PhgInvariants.smt_elision_sound]
      3. S5 escape-to-placement monotonicity (zero dangling stack references)

    Zero axioms. Verified via [rocqchk -norec -o] through [build.ps1].
*)

From Stdlib Require Import Arith Bool List Lia ZArith.
Import ListNotations.

From ClefSpec.Phg Require Import PhgInvariants.
From ClefSpec.Boundary Require Import FarscapeBoundary.

Module SaturationInvariants.

(* ============================================================================ *)
(* 1. S4 Integer Interval Arithmetic Soundness                                  *)
(* ============================================================================ *)

Record Interval : Type := mkInterval {
  iv_lo : Z;
  iv_hi : Z
}.

Definition iv_wf (iv : Interval) : Prop :=
  (iv_lo iv <= iv_hi iv)%Z.

Definition in_iv (x : Z) (iv : Interval) : Prop :=
  (iv_lo iv <= x <= iv_hi iv)%Z.

Definition iv_const (c : Z) : Interval := mkInterval c c.

Definition iv_add (a b : Interval) : Interval :=
  mkInterval (iv_lo a + iv_lo b)%Z (iv_hi a + iv_hi b)%Z.

Definition iv_sub (a b : Interval) : Interval :=
  mkInterval (iv_lo a - iv_hi b)%Z (iv_hi a - iv_lo b)%Z.

Definition iv_neg (a : Interval) : Interval :=
  mkInterval (- iv_hi a)%Z (- iv_lo a)%Z.

Definition iv_join (a b : Interval) : Interval :=
  mkInterval (Z.min (iv_lo a) (iv_lo b)) (Z.max (iv_hi a) (iv_hi b)).

Definition iv_subset_b (sub sup : Interval) : bool :=
  Z.leb (iv_lo sup) (iv_lo sub) && Z.leb (iv_hi sub) (iv_hi sup).

Theorem iv_add_sound :
  forall x y a b,
    in_iv x a -> in_iv y b -> in_iv (x + y)%Z (iv_add a b).
Proof.
  intros x y [la ha] [lb hb] [H1 H2] [H3 H4].
  unfold in_iv, iv_add in *; simpl in *; lia.
Qed.

Theorem iv_sub_sound :
  forall x y a b,
    in_iv x a -> in_iv y b -> in_iv (x - y)%Z (iv_sub a b).
Proof.
  intros x y [la ha] [lb hb] [H1 H2] [H3 H4].
  unfold in_iv, iv_sub in *; simpl in *; lia.
Qed.

Theorem iv_neg_sound :
  forall x a,
    in_iv x a -> in_iv (- x)%Z (iv_neg a).
Proof.
  intros x [la ha] [H1 H2].
  unfold in_iv, iv_neg in *; simpl in *; lia.
Qed.

Theorem iv_join_sound :
  forall x a b,
    (in_iv x a \/ in_iv x b) -> in_iv x (iv_join a b).
Proof.
  intros x [la ha] [lb hb] [[H1 H2] | [H1 H2]];
  unfold in_iv, iv_join in *; simpl in *; lia.
Qed.

Lemma iv_subset_b_sound :
  forall sub sup x,
    iv_subset_b sub sup = true ->
    in_iv x sub ->
    in_iv x sup.
Proof.
  intros [l1 h1] [l2 h2] x Hsub [Hx1 Hx2].
  unfold iv_subset_b, in_iv in *; simpl in *.
  apply andb_prop in Hsub. destruct Hsub as [Hl Hh].
  apply Z.leb_le in Hl. apply Z.leb_le in Hh. lia.
Qed.

(* ============================================================================ *)
(* 2. S4 Carrier Width-Bounds Elision Bridge (BoundaryChecker + SmtElisionGate) *)
(* ============================================================================ *)

Definition carrier_range (signed : bool) (w : FarscapeBoundary.AbiWidth) : Interval :=
  let bits := Z.of_nat (FarscapeBoundary.abi_width_bits w) in
  if signed then
    mkInterval (- Z.pow 2 (bits - 1))%Z (Z.pow 2 (bits - 1) - 1)%Z
  else
    mkInterval 0%Z (Z.pow 2 bits - 1)%Z.

Definition in_carrier_range_b (signed : bool) (w : FarscapeBoundary.AbiWidth) (x : Z) : bool :=
  let r := carrier_range signed w in
  Z.leb (iv_lo r) x && Z.leb x (iv_hi r).

Theorem carrier_range_wf :
  forall signed w, iv_wf (carrier_range signed w).
Proof.
  intros [] []; unfold iv_wf, carrier_range; simpl; lia.
Qed.

(** When S4 interval analysis proves [iv_subset_b iv (carrier_range signed w) = true],
    every concrete value [x] in [iv] passes the runtime carrier width check, so
    eliding the runtime range guard via [PhgInvariants.exec_elided] is observationally
    identical to executing the runtime-guarded check [PhgInvariants.exec_guarded]. *)
Theorem s4_interval_elides_carrier_range_guard :
  forall (Res : Type) (signed : bool) (w : FarscapeBoundary.AbiWidth)
         (iv : Interval) (run : {x : Z | in_iv x iv} -> Res),
    iv_subset_b iv (carrier_range signed w) = true ->
    forall e : {x : Z | in_iv x iv},
      PhgInvariants.exec_elided run e =
      PhgInvariants.exec_guarded (fun v => in_carrier_range_b signed w (proj1_sig v)) run e.
Proof.
  intros Res signed w iv run Hsub e.
  apply (PhgInvariants.smt_elision_sound {x : Z | in_iv x iv} Res
           (fun v => in_carrier_range_b signed w (proj1_sig v)) run).
  intros [[x Hxin] Hfalse]. simpl in Hfalse.
  pose proof (iv_subset_b_sound iv (carrier_range signed w) x Hsub Hxin) as [Hlo Hhi].
  unfold in_carrier_range_b in Hfalse.
  apply andb_false_iff in Hfalse. destruct Hfalse as [H1 | H2].
  - apply Z.leb_gt in H1. lia.
  - apply Z.leb_gt in H2. lia.
Qed.

(* ============================================================================ *)
(* 3. S5 Escape-to-Placement Monotonicity (Zero Dangling Stack References)      *)
(* ============================================================================ *)

Inductive EscapeClass : Type :=
| EscNone      (* purely local scalar / non-escaping *)
| EscLocal     (* referenced within owning stack frame *)
| EscCallee    (* escapes current frame into caller/region *)
| EscModule.   (* escapes into static/module lifetime *)

Inductive MemoryPlacement : Type :=
| PlRegister
| PlStack
| PlRegion
| PlStatic.

Definition escape_rank (e : EscapeClass) : nat :=
  match e with
  | EscNone   => 0
  | EscLocal  => 1
  | EscCallee => 2
  | EscModule => 3
  end.

Definition placement_rank (p : MemoryPlacement) : nat :=
  match p with
  | PlRegister => 0
  | PlStack    => 1
  | PlRegion   => 2
  | PlStatic   => 3
  end.

Definition placement_for_escape (e : EscapeClass) : MemoryPlacement :=
  match e with
  | EscNone   => PlRegister
  | EscLocal  => PlStack
  | EscCallee => PlRegion
  | EscModule => PlStatic
  end.

Definition is_frame_ephemeral (p : MemoryPlacement) : bool :=
  match p with
  | PlRegister | PlStack => true
  | PlRegion   | PlStatic => false
  end.

(** Escape-to-placement soundness:
    1. Placement rank is monotone with escape rank (widening escape never demotes
       a value to a shorter-lived memory tier).
    2. Any value escaping its owning frame ([escape_rank e >= 2]) is never placed
       in frame-ephemeral storage ([PlRegister] / [PlStack]), preventing dangling
       stack pointers by construction. *)
Theorem escape_placement_sound :
  (forall e1 e2,
    escape_rank e1 <= escape_rank e2 ->
    placement_rank (placement_for_escape e1) <= placement_rank (placement_for_escape e2)) /\
  (forall e,
    escape_rank e >= 2 ->
    is_frame_ephemeral (placement_for_escape e) = false).
Proof.
  split.
  - intros [] [] H; simpl in *; lia.
  - intros [] H; simpl in *; try reflexivity; lia.
Qed.

End SaturationInvariants.
