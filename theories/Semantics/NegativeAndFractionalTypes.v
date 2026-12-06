(** * ClefSpec.Semantics.NegativeAndFractionalTypes: Compact-Closed Linear Duals & Discharge Soundness

    Normative formalization corresponding to [spec/negative-and-fractional-types.md]
    and [spec/rounding.md] (structural vs. numerical reversal separation).
    Mechanizes strict linear multiplicity (= 1) for [Neg<'A>] and [Frac<'A>],
    additive and multiplicative snake-equation cancellation, tiered value-matching
    discharge (Tier 0 static elision, Tier 1 runtime Result, Tier 2 front-end sat trap),
    zero-residual closure, and lossy rounding reversal rejection.

    Zero axioms. Verified via [rocqchk -norec -o] through [Build/Build.fsproj].
*)

From Stdlib Require Import Bool List Arith ZArith Lia.
Import ListNotations.

(** ** 1. Strict Linear Multiplicity for Neg<'A> and Frac<'A> *)

Inductive LinearOutcome : Type :=
  | LinearOk
  | LinearDropped_CCS8475
  | LinearDuplicated_CCS8475.

Definition check_linear_uses (use_count : nat) : LinearOutcome :=
  match use_count with
  | 0 => LinearDropped_CCS8475
  | 1 => LinearOk
  | _ => LinearDuplicated_CCS8475
  end.

Theorem linear_ok_iff_exact_one : forall n,
  check_linear_uses n = LinearOk <-> n = 1.
Proof.
  intros [| [| k]]; split; intros H; try reflexivity; try discriminate; try lia.
Qed.

(** Branch consistency: a linear dual is valid across [if]/[match] iff every branch consumes it once. *)
Definition check_branch_linearity (b1 b2 : nat) : bool :=
  (b1 =? 1) && (b2 =? 1).

Theorem branch_linearity_exact : forall b1 b2,
  check_branch_linearity b1 b2 = true <-> (b1 = 1 /\ b2 = 1).
Proof.
  intros b1 b2. unfold check_branch_linearity.
  rewrite andb_true_iff, !Nat.eqb_eq. tauto.
Qed.

(** ** 2. Compact-Closed Wire Cancellation (Snake Equations) *)

(** Directed state polarity in a compact-closed PHG wire. *)
Inductive WireDir : Type :=
  | DirForward
  | DirBackward.

Definition flip_dir (d : WireDir) : WireDir :=
  match d with
  | DirForward  => DirBackward
  | DirBackward => DirForward
  end.

(** Additive snake equation: unit (eta) followed by counit (eps) flips direction twice = identity. *)
Theorem snake_cancel_additive : forall (A : Type) (d : WireDir) (x : A),
  (flip_dir (flip_dir d), x) = (d, x).
Proof.
  intros A [] x; reflexivity.
Qed.

(** Multiplicative value-indexed fractional wire: [alloc v] pairs [v] with debt [v];
    [discharge w] succeeds iff [w = v]. *)
Definition frac_discharge_runtime (v w : Z) : bool :=
  Z.eqb v w.

Theorem snake_cancel_multiplicative : forall v,
  frac_discharge_runtime v v = true.
Proof.
  intros v. unfold frac_discharge_runtime. apply Z.eqb_refl.
Qed.

(** ** 3. Tiered Value-Matching Discharge (Option A Strict SAT Trapping) *)

Inductive SolverVerdict : Type :=
  | SVUnsat   (* v <> w unsatisfiable => v = w holds on all paths *)
  | SVSat     (* v <> w satisfiable (or v = w provably impossible) => front-end trap *)
  | SVUnknown.

Inductive FracDischargeAction : Type :=
  | DischargeElidedStatic    (* Tier 0: zero runtime check emitted *)
  | DischargeRuntimeResult   (* Tier 1: emit equality check returning Result *)
  | DischargeTrap_CCS8477.   (* Tier 2: front-end trap *)

Definition classify_frac_discharge (verdict_neq : SolverVerdict) (provably_disjoint : bool) : FracDischargeAction :=
  if provably_disjoint then DischargeTrap_CCS8477
  else
    match verdict_neq with
    | SVUnsat   => DischargeElidedStatic
    | SVSat     => DischargeRuntimeResult
    | SVUnknown => DischargeRuntimeResult
    end.

(** Soundness of Tier-0 static elision: if [v <> w] is unsatisfiable, then [v = w]
    holds for every execution, so eliding the runtime check preserves [true]. *)
Theorem frac_discharge_static_elision_sound : forall (P : Z -> Z -> Prop),
  (forall v w, P v w -> v <> w -> False) ->
  forall v w, P v w -> frac_discharge_runtime v w = true.
Proof.
  intros P Hunsat v w HP.
  unfold frac_discharge_runtime.
  destruct (Z.eqb_spec v w) as [Heq | Hneq].
  - reflexivity.
  - exfalso. exact (Hunsat v w HP Hneq).
Qed.

(** ** 4. Residual Cancellation at Closed Boundaries (CCS8476) *)

Inductive ResidualOutcome : Type :=
  | ResidualZeroOk
  | ResidualEscaped_CCS8476.

Definition check_closed_boundary (neg_residual frac_residual : nat) : ResidualOutcome :=
  if (neg_residual =? 0) && (frac_residual =? 0)
  then ResidualZeroOk
  else ResidualEscaped_CCS8476.

Theorem closed_region_zero_residual : forall nr fr,
  check_closed_boundary nr fr = ResidualZeroOk <-> (nr = 0 /\ fr = 0).
Proof.
  intros nr fr. unfold check_closed_boundary.
  destruct (nr =? 0) eqn:Hnr; destruct (fr =? 0) eqn:Hfr; simpl.
  - apply Nat.eqb_eq in Hnr, Hfr. split; [intros _; auto | intros _; reflexivity].
  - apply Nat.eqb_neq in Hfr. split; [discriminate | intros [_ H]; contradiction].
  - apply Nat.eqb_neq in Hnr. split; [discriminate | intros [H _]; contradiction].
  - apply Nat.eqb_neq in Hnr. split; [discriminate | intros [H _]; contradiction].
Qed.

(** ** 5. Structural vs. Numerical Reversal Guard (spec/rounding.md) *)

Inductive ArithDomain : Type :=
  | DomExactInteger
  | DomLossyFloat
  | DomLossyPosit.

Inductive AdjointOutcome : Type :=
  | AdjointAdmitted
  | AdjointUnwitnessedRounding_CCS8478.

Definition check_adjoint_numerics (dom : ArithDomain) (has_exact_witness : bool) : AdjointOutcome :=
  match dom with
  | DomExactInteger => AdjointAdmitted
  | DomLossyFloat | DomLossyPosit =>
      if has_exact_witness then AdjointAdmitted
      else AdjointUnwitnessedRounding_CCS8478
  end.

Theorem lossy_rounding_requires_exact_witness : forall dom,
  (dom = DomLossyFloat \/ dom = DomLossyPosit) ->
  check_adjoint_numerics dom false = AdjointUnwitnessedRounding_CCS8478.
Proof.
  intros dom [H | H]; subst; reflexivity.
Qed.
