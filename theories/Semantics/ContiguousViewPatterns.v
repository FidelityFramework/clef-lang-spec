(** * ClefSpec.Semantics.ContiguousViewPatterns: RFC 0005 Native Contiguous Array & View Semantics

    Normative formalization corresponding to [spec/expressions.md],
    [spec/patterns.md], and [spec/access-kinds.md] for:
    - Default [ReadOnly] contiguous array literals [[ ... ]] vs explicit [mutable [ ... ]]
    - Zero-copy [View<'T>] / [ReadOnlyView<'T>] slicing ([arr.[lo..hi]])
    - Zero-copy [head :: tail] view destructuring bounds, termination, and QF_LIA exhaustiveness
    - Stepped range comprehension index bounds ([lo .. step .. hi]) for positive and negative steps

    Zero axioms. Verified via [rocqchk -norec -o] through [Build/Build.fsproj].
*)

From Stdlib Require Import ZArith Lia.
From ClefSpec.Semantics Require Import AccessLattice.

Local Open Scope Z_scope.

(** ** 1. Default ReadOnly vs explicit mutable bracket access safety *)

Theorem ro_bracket_write_rejected :
  canConvert (projectPerm accReadOnly accReadWrite) accWriteOnly = false.
Proof.
  reflexivity.
Qed.

Theorem mutable_bracket_write_allowed :
  canConvert (projectPerm accReadWrite accReadWrite) accWriteOnly = true.
Proof.
  reflexivity.
Qed.

(** ** 2. Zero-copy head::tail subview bounds, decreases termination, and QF_LIA exhaustiveness *)

Theorem cons_subview_bounds_safe :
  forall dim k : Z,
    0 <= k ->
    k <= dim ->
    0 <= k /\ 0 <= dim - k /\ k + (dim - k) <= dim.
Proof.
  intros dim k Hk Hkd.
  lia.
Qed.

Theorem cons_subview_decreases :
  forall dim k : Z,
    1 <= k ->
    k <= dim ->
    0 <= dim - k /\ dim - k < dim.
Proof.
  intros dim k Hk Hkd.
  lia.
Qed.

Theorem cons_exhaustiveness_qflia :
  forall dim : Z,
    0 <= dim ->
    dim = 0 \/ 1 <= dim.
Proof.
  intros dim Hdim.
  lia.
Qed.

Theorem cons_exhaustiveness_qflia_k :
  forall dim k : Z,
    0 <= dim ->
    0 <= k ->
    (0 <= dim /\ dim < k) \/ k <= dim.
Proof.
  intros dim k Hdim Hk.
  lia.
Qed.

(** ** 3. Zero-copy slice bounds & stepped range comprehension bounds *)

Theorem slice_bounds_safe :
  forall dim lo hi : Z,
    0 <= lo ->
    lo <= hi + 1 ->
    hi + 1 <= dim ->
    0 <= lo /\ 0 <= hi - lo + 1 /\ lo + (hi - lo + 1) <= dim.
Proof.
  intros dim lo hi Hlo Hlohi Hhi.
  lia.
Qed.

Theorem stepped_range_bounds_safe :
  forall lo hi step k : Z,
    step > 0 ->
    lo <= hi ->
    0 <= k ->
    k * step <= hi - lo ->
    lo <= lo + k * step /\ lo + k * step <= hi.
Proof.
  intros lo hi step k Hstep Hlohi Hk Hbound.
  assert (0 <= k * step) by nia.
  lia.
Qed.

Theorem stepped_range_neg_bounds_safe :
  forall lo hi step k : Z,
    step < 0 ->
    hi <= lo ->
    0 <= k ->
    k * (-step) <= lo - hi ->
    hi <= lo + k * step /\ lo + k * step <= lo.
Proof.
  intros lo hi step k Hstep Hhilo Hk Hbound.
  assert (0 <= k * (-step)) by nia.
  lia.
Qed.

(** ** 4. Composed ReadOnly subview write rejection *)

Theorem ro_subview_blocks_write :
  forall dim k : Z,
    0 <= k ->
    k <= dim ->
    0 <= dim - k /\ accLe accWriteOnly (projectPerm accReadOnly accReadWrite) = false.
Proof.
  intros dim k Hk Hkd.
  split.
  - lia.
  - exact (projectPerm_blocks_nested_mutable_write accReadWrite).
Qed.
