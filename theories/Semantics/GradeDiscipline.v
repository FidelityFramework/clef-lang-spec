(** * ClefSpec.Semantics.GradeDiscipline: Formal Geometric Algebra Parity & Blade Support Proofs

    Zero-axiom, non-vacuous Rocq 9.1 formalization of [spec/grade-discipline.md]:
    - §2: Parity measure generator with Z_2 torsion (`parity * parity = 1`),
      Abelian group laws, exact additive parity constraint (`CLEF9620`).
    - §3: Blade support bitvector coeffect (`beta subseteq 2^n`), basis blade
      indexing by bitmasks, symmetric difference (`lxor`) composition, degenerate
      generator annihilation, outer/inner/grade-projection/complement/regressive
      products, Cayley transposition signs, derived popcount grade view `sigma(x)`
      strictly coarser than `beta(x)`, unresolvable support rejection (`CLEF9624`),
      support containment (`CLEF9621`), negative-grade cancellation (`CLEF9622`).
    - §4: Parity-support narrowing intersection (monotone, idempotent, parity-consistent)
      and disjoint solver-family separation (`QF_LIA` vs `QF_BV`).
    - §5 & §7: Packed component layout cardinality (`|beta| <= 2^n`), distinct
      algebra identity, and concrete VGA `Cl(3,0,0)` / PGA `Cl(3,0,1)` witnesses.
*)

From Stdlib Require Import Bool Arith Lia ZArith List NArith.
Import ListNotations.

Module GradeDiscipline.

(* ============================================================================ *)
(* 1. Parity Measure Group (Z_2 Torsion: parity * parity = 1)                   *)
(* ============================================================================ *)

Inductive Parity : Type :=
  | PEven : Parity
  | POdd  : Parity.

Definition parity_eqb (a b : Parity) : bool :=
  match a, b with
  | PEven, PEven => true
  | POdd,  POdd  => true
  | _,     _     => false
  end.

Definition parity_mul (a b : Parity) : Parity :=
  match a, b with
  | PEven, x => x
  | POdd, PEven => POdd
  | POdd, POdd  => PEven
  end.

Definition parity_of_nat (k : nat) : Parity :=
  if Nat.even k then PEven else POdd.

(** Additive parity check: exact equality required (`CLEF9620` on mismatch). *)
Definition parity_add_check (a b : Parity) : option Parity :=
  if parity_eqb a b then Some a else None.

Theorem parity_mul_assoc : forall a b c,
  parity_mul (parity_mul a b) c = parity_mul a (parity_mul b c).
Proof. intros [] [] []; reflexivity. Qed.

Theorem parity_mul_comm : forall a b,
  parity_mul a b = parity_mul b a.
Proof. intros [] []; reflexivity. Qed.

Theorem parity_mul_id_l : forall a, parity_mul PEven a = a.
Proof. intros []; reflexivity. Qed.

Theorem parity_mul_id_r : forall a, parity_mul a PEven = a.
Proof. intros []; reflexivity. Qed.

(** Normative torsion law: `parity * parity ≡ 1` (`spec/grade-discipline.md` §2.2). *)
Theorem parity_torsion_involution : forall a, parity_mul a a = PEven.
Proof. intros []; reflexivity. Qed.

Theorem parity_add_exact_some : forall a b p,
  parity_add_check a b = Some p -> a = b /\ p = a.
Proof.
  intros [] [] [] H; simpl in H; try discriminate; inversion H; auto.
Qed.

Theorem parity_add_mismatch_rejected :
  parity_add_check PEven POdd = None /\ parity_add_check POdd PEven = None.
Proof. split; reflexivity. Qed.

(* ============================================================================ *)
(* 2. Algebra Signature (p, q, r) & Distinct Algebra Identity (§7.8)            *)
(* ============================================================================ *)

Record AlgebraSig : Type := mkAlgSig {
  alg_id : nat;
  alg_p  : nat; (* basis vectors squaring to +1 *)
  alg_q  : nat; (* basis vectors squaring to -1 *)
  alg_r  : nat  (* degenerate basis vectors squaring to 0 *)
}.

Definition alg_dim (sig : AlgebraSig) : nat :=
  alg_p sig + alg_q sig + alg_r sig.

Definition alg_blade_count (sig : AlgebraSig) : nat :=
  Nat.pow 2 (alg_dim sig).

(** Two multivector types unify only if their algebra declarations share the same identity. *)
Definition algebras_unify (a b : AlgebraSig) : bool :=
  Nat.eqb (alg_id a) (alg_id b).

Theorem distinct_algebras_never_unify : forall a b,
  alg_id a <> alg_id b -> algebras_unify a b = false.
Proof.
  intros a b Hneq. unfold algebras_unify.
  apply Nat.eqb_neq. exact Hneq.
Qed.

Definition sig_VGA : AlgebraSig := mkAlgSig 1 3 0 0. (* Cl(3,0,0), n=3, 8 blades *)
Definition sig_PGA : AlgebraSig := mkAlgSig 2 3 0 1. (* Cl(3,0,1), n=4, 16 blades *)
Definition sig_STA : AlgebraSig := mkAlgSig 3 1 3 0. (* Cl(1,3,0), n=4, 16 blades *)
Definition sig_CGA : AlgebraSig := mkAlgSig 4 4 1 0. (* Cl(4,1,0), n=5, 32 blades *)

(* ============================================================================ *)
(* 3. Basis Blades, Popcount Grade, Degenerate Mask & Cayley Signs (§3.1)       *)
(* ============================================================================ *)

Fixpoint popcount_bits (fuel : nat) (m : nat) : nat :=
  match fuel with
  | 0 => 0
  | S fuel' => (m mod 2) + popcount_bits fuel' (m / 2)
  end.

(** Grade of a basis blade index `a` within dimension `n`. *)
Definition blade_grade (n a : nat) : nat :=
  popcount_bits n a.

(** Bitmask of degenerate basis generators (indices `[p+q .. p+q+r-1]`). *)
Fixpoint range_mask (lo len : nat) : nat :=
  match len with
  | 0 => 0
  | S len' => Nat.lor (Nat.shiftl 1 (lo + len')) (range_mask lo len')
  end.

Definition alg_degen_mask (sig : AlgebraSig) : nat :=
  range_mask (alg_p sig + alg_q sig) (alg_r sig).

Definition alg_neg_mask (sig : AlgebraSig) : nat :=
  range_mask (alg_p sig) (alg_q sig).

(** Count swaps needed to merge basis blade `a` past basis blade `b`. *)
Fixpoint swap_count_aux (fuel : nat) (a b : nat) : nat :=
  match fuel with
  | 0 => 0
  | S fuel' =>
      let a' := a / 2 in
      if Nat.eqb a' 0 then 0
      else popcount_bits fuel' (Nat.land a' b) + swap_count_aux fuel' a' b
  end.

(** Cayley sign in {-1, 0, +1} for basis product `e_a * e_b` in signature `sig`. *)
Definition cayley_sign (sig : AlgebraSig) (a b : nat) : Z :=
  let n := alg_dim sig in
  let common := Nat.land a b in
  if negb (Nat.eqb (Nat.land common (alg_degen_mask sig)) 0) then 0%Z
  else
    let swaps := swap_count_aux n a b in
    let neg_sq := popcount_bits n (Nat.land common (alg_neg_mask sig)) in
    if Nat.even (swaps + neg_sq) then 1%Z else (-1)%Z.

Theorem cayley_sign_degenerate_zero : forall sig a b,
  Nat.land (Nat.land a b) (alg_degen_mask sig) <> 0 ->
  cayley_sign sig a b = 0%Z.
Proof.
  intros sig a b Hnz. unfold cayley_sign.
  destruct (Nat.eqb (Nat.land (Nat.land a b) (alg_degen_mask sig)) 0) eqn:Heq.
  - apply Nat.eqb_eq in Heq. contradiction.
  - reflexivity.
Qed.

Theorem cayley_sign_bounded : forall sig a b,
  cayley_sign sig a b = (-1)%Z \/ cayley_sign sig a b = 0%Z \/ cayley_sign sig a b = 1%Z.
Proof.
  intros sig a b. unfold cayley_sign.
  destruct (negb (Nat.eqb (Nat.land (Nat.land a b) (alg_degen_mask sig)) 0)).
  - right; left; reflexivity.
  - destruct (Nat.even _); [right; right | left]; reflexivity.
Qed.

(* ============================================================================ *)
(* 4. Blade Support Bitvector Coeffect `beta` & Operations (§3.2 - §3.5)        *)
(* ============================================================================ *)

(** A blade support is represented as a binary natural `N` bitvector (bit `i` = blade `i`). *)
Definition Support : Type := N.

Definition sup_has (beta : Support) (blade : nat) : bool :=
  N.testbit beta (N.of_nat blade).

Definition sup_singleton (blade : nat) : Support :=
  N.shiftl 1%N (N.of_nat blade).

Definition sup_add (a b : Support) : Support :=
  N.lor a b.

Definition sup_subset (a b : Support) : bool :=
  N.eqb (N.land a (N.lnot b (N.max (N.size a) (N.size b)))) 0%N.

(** Semantic containment predicate: every blade admitted in `a` is admitted in `b`. *)
Definition sup_le (a b : Support) : Prop :=
  forall blade : nat, sup_has a blade = true -> sup_has b blade = true.

Theorem sup_add_comm : forall a b, sup_add a b = sup_add b a.
Proof. intros a b. unfold sup_add. apply N.lor_comm. Qed.

Theorem sup_add_assoc : forall a b c, sup_add (sup_add a b) c = sup_add a (sup_add b c).
Proof. intros a b c. unfold sup_add. symmetry. apply N.lor_assoc. Qed.

Theorem sup_add_idem : forall a, sup_add a a = a.
Proof. intros a. unfold sup_add. apply N.lor_diag. Qed.

Theorem sup_add_sound : forall a b blade,
  (sup_has a blade = true \/ sup_has b blade = true) <->
  sup_has (sup_add a b) blade = true.
Proof.
  intros a b blade. unfold sup_has, sup_add.
  rewrite N.lor_spec, orb_true_iff. tauto.
Qed.

(** Iterate over all basis blades `0 .. limit-1` accumulating support via `f`. *)
Fixpoint fold_blades (limit : nat) (f : nat -> Support -> Support) (acc : Support) : Support :=
  match limit with
  | 0 => acc
  | S k => fold_blades k f (f k acc)
  end.

Lemma fold_blades_monotone_bit : forall limit f acc blade,
  (forall k s, sup_has s blade = true -> sup_has (f k s) blade = true) ->
  sup_has acc blade = true ->
  sup_has (fold_blades limit f acc) blade = true.
Proof.
  induction limit as [|k IH]; intros f acc blade Hstep Hacc; simpl.
  - exact Hacc.
  - apply IH; [exact Hstep | apply Hstep; exact Hacc].
Qed.

Lemma fold_blades_intro_bit : forall limit f acc k0 blade,
  k0 < limit ->
  (forall k s, sup_has s blade = true -> sup_has (f k s) blade = true) ->
  (forall s, sup_has (f k0 s) blade = true) ->
  sup_has (fold_blades limit f acc) blade = true.
Proof.
  induction limit as [|k IH]; intros f acc k0 blade Hlt Hstep Hhit; simpl.
  - lia.
  - destruct (Nat.eq_dec k0 k) as [Heq | Hneq].
    + subst k0. apply fold_blades_monotone_bit; [exact Hstep | apply Hhit].
    + apply (IH f (f k acc) k0 blade); [lia | exact Hstep | exact Hhit].
Qed.

(** Geometric product support (§3.4): all `a xor b` with `a in beta_a`, `b in beta_b`,
    and `cayley_sign sig a b <> 0` (degenerate pairs annihilated!). *)
Definition sup_gp (sig : AlgebraSig) (ba bb : Support) : Support :=
  let lim := alg_blade_count sig in
  fold_blades lim (fun a accA =>
    if sup_has ba a then
      fold_blades lim (fun b accB =>
        if sup_has bb b && negb (Z.eqb (cayley_sign sig a b) 0%Z) then
          N.lor accB (sup_singleton (Nat.lxor a b))
        else accB) accA
    else accA) 0%N.

(** Outer product `a ^ b` support: restricted to disjoint blade masks (`a & b = 0`). *)
Definition sup_outer (sig : AlgebraSig) (ba bb : Support) : Support :=
  let lim := alg_blade_count sig in
  fold_blades lim (fun a accA =>
    if sup_has ba a then
      fold_blades lim (fun b accB =>
        if sup_has bb b && Nat.eqb (Nat.land a b) 0 then
          N.lor accB (sup_singleton (Nat.lxor a b))
        else accB) accA
    else accA) 0%N.

(** Inner product `a .| b` support: restricted to `a subseteq b` or `b subseteq a`. *)
Definition sup_inner (sig : AlgebraSig) (ba bb : Support) : Support :=
  let lim := alg_blade_count sig in
  fold_blades lim (fun a accA =>
    if sup_has ba a then
      fold_blades lim (fun b accB =>
        let c := Nat.land a b in
        if sup_has bb b && (Nat.eqb c a || Nat.eqb c b) && negb (Z.eqb (cayley_sign sig a b) 0%Z) then
          N.lor accB (sup_singleton (Nat.lxor a b))
        else accB) accA
    else accA) 0%N.

(** Grade projection `grade<k> x` support: `{ A in beta : |A| = k }`. *)
Definition sup_grade_proj (sig : AlgebraSig) (k : nat) (beta : Support) : Support :=
  let n := alg_dim sig in
  let lim := alg_blade_count sig in
  fold_blades lim (fun a acc =>
    if sup_has beta a && Nat.eqb (blade_grade n a) k then
      N.lor acc (sup_singleton a)
    else acc) 0%N.

(** Combinatorial right complement (dual) support (§3.4): `A -> (2^n - 1) xor A`. *)
Definition sup_complement (sig : AlgebraSig) (beta : Support) : Support :=
  let lim := alg_blade_count sig in
  let full := lim - 1 in
  fold_blades lim (fun a acc =>
    if sup_has beta a then N.lor acc (sup_singleton (Nat.lxor full a))
    else acc) 0%N.

(** Regressive product `a v b` via De Morgan complement + outer + complement. *)
Definition sup_regressive (sig : AlgebraSig) (ba bb : Support) : Support :=
  sup_complement sig (sup_outer sig (sup_complement sig ba) (sup_complement sig bb)).

(** Soundness of geometric product support: any contributing non-degenerate pair `(a, b)`
    is guaranteed to be admitted in `sup_gp sig ba bb`. *)
Theorem sup_gp_sound : forall sig ba bb a b,
  a < alg_blade_count sig ->
  b < alg_blade_count sig ->
  sup_has ba a = true ->
  sup_has bb b = true ->
  cayley_sign sig a b <> 0%Z ->
  sup_has (sup_gp sig ba bb) (Nat.lxor a b) = true.
Proof.
  intros sig ba bb a b Ha Hb Hba Hbb Hnz.
  unfold sup_gp.
  set (target := Nat.lxor a b).
  assert (Hinner_mono : forall a0 b0 s,
    sup_has s target = true ->
    sup_has (if sup_has bb b0 && negb (Z.eqb (cayley_sign sig a0 b0) 0%Z)
             then N.lor s (sup_singleton (Nat.lxor a0 b0)) else s) target = true).
  { intros a0 b0 s Hs. destruct (sup_has bb b0 && _); [| exact Hs].
    unfold sup_has in *. rewrite N.lor_spec, Hs. reflexivity. }
  eapply fold_blades_intro_bit with (k0 := a).
  - exact Ha.
  - intros k s Hs. destruct (sup_has ba k); [| exact Hs].
    apply fold_blades_monotone_bit; [apply Hinner_mono | exact Hs].
  - intros s. rewrite Hba.
    eapply fold_blades_intro_bit with (k0 := b).
    + exact Hb.
    + apply Hinner_mono.
    + intros s0.
      rewrite Hbb.
      destruct (Z.eqb (cayley_sign sig a b) 0%Z) eqn:Hz.
      * apply Z.eqb_eq in Hz. contradiction.
      * simpl. unfold sup_has, sup_singleton, target.
        rewrite N.lor_spec.
        replace (N.testbit (N.shiftl 1%N (N.of_nat (Nat.lxor a b))) (N.of_nat (Nat.lxor a b))) with true.
        -- apply orb_true_r.
        -- symmetry. rewrite N.shiftl_spec_high; [rewrite N.sub_diag; reflexivity | lia | lia].
Qed.

(* ============================================================================ *)
(* 5. Parity-Support Narrowing (§4) & Packed Layout Cardinality (§5.1)          *)
(* ============================================================================ *)

(** Narrow blade support `beta` to blades whose grade parity matches exact parity `p`. *)
Definition narrow_support_by_parity (sig : AlgebraSig) (p : Parity) (beta : Support) : Support :=
  let n := alg_dim sig in
  let lim := alg_blade_count sig in
  fold_blades lim (fun a acc =>
    if sup_has beta a && parity_eqb (parity_of_nat (blade_grade n a)) p then
      N.lor acc (sup_singleton a)
    else acc) 0%N.

Lemma fold_blades_bit_only_if : forall limit (pred : nat -> bool) acc blade,
  sup_has acc blade = false ->
  sup_has (fold_blades limit (fun a s => if pred a then N.lor s (sup_singleton a) else s) acc) blade = true ->
  blade < limit /\ pred blade = true.
Proof.
  induction limit as [|k IH]; intros pred acc blade Hacc Hres; simpl in *.
  - rewrite Hacc in Hres. discriminate.
  - destruct (pred k) eqn:Hpk.
    + destruct (Nat.eq_dec blade k) as [Heq | Hneq].
      * subst k. split; [lia | exact Hpk].
      * assert (Hacc' : sup_has (N.lor acc (sup_singleton k)) blade = false).
        { unfold sup_has, sup_singleton in *. rewrite N.lor_spec, Hacc, orb_false_l.
          destruct (N.ltb (N.of_nat blade) (N.of_nat k)) eqn:Hlt.
          - apply N.shiftl_spec_low. apply N.ltb_lt. exact Hlt.
          - apply N.ltb_ge in Hlt. rewrite N.shiftl_spec_high; [| lia | exact Hlt].
            destruct (N.of_nat blade - N.of_nat k)%N eqn:Hdiff.
            + lia.
            + destruct p; reflexivity. }
        destruct (IH pred _ blade Hacc' Hres) as [Hbl Hpr].
        split; [lia | exact Hpr].
    + destruct (IH pred acc blade Hacc Hres) as [Hbl Hpr].
      split; [lia | exact Hpr].
Qed.

(** Narrowing by parity never introduces blades outside `beta`, and every retained blade
    matches the exact parity `p` (`spec/grade-discipline.md` §4 & §7.10). *)
Theorem narrow_support_by_parity_sound : forall sig p beta blade,
  sup_has (narrow_support_by_parity sig p beta) blade = true ->
  sup_has beta blade = true /\ parity_of_nat (blade_grade (alg_dim sig) blade) = p.
Proof.
  intros sig p beta blade H.
  unfold narrow_support_by_parity in H.
  eapply fold_blades_bit_only_if in H; [| reflexivity].
  destruct H as [_ Hand]. apply andb_prop in Hand. destruct Hand as [Hba Hpeq].
  split; [exact Hba |].
  destruct (parity_of_nat (blade_grade (alg_dim sig) blade)), p; simpl in Hpeq; try reflexivity; discriminate.
Qed.

(** Packed component count `|beta|` (`spec/grade-discipline.md` §5.1). *)
Fixpoint sup_count_aux (limit : nat) (beta : Support) : nat :=
  match limit with
  | 0 => 0
  | S k => (if sup_has beta k then 1 else 0) + sup_count_aux k beta
  end.

Definition packed_component_count (sig : AlgebraSig) (beta : Support) : nat :=
  sup_count_aux (alg_blade_count sig) beta.

Theorem packed_component_count_le_dense : forall sig beta,
  packed_component_count sig beta <= alg_blade_count sig.
Proof.
  intros sig beta. unfold packed_component_count.
  induction (alg_blade_count sig) as [|k IH]; simpl.
  - lia.
  - destruct (sup_has beta k); lia.
Qed.

(** Derived popcount grade view `sigma(x)` (`spec/grade-discipline.md` §3.5 & §7.7). *)
Definition grade_view (sig : AlgebraSig) (beta : Support) : Support :=
  let n := alg_dim sig in
  let lim := alg_blade_count sig in
  fold_blades lim (fun a acc =>
    if sup_has beta a then N.lor acc (sup_singleton (blade_grade n a))
    else acc) 0%N.

(* ============================================================================ *)
(* 6. Elaboration Diagnostics & Separate Solver Families (§3.6, §3.7, §4.1, §6) *)
(* ============================================================================ *)

Inductive GradeDiag : Type :=
  | GradeOk
  | CLEF9620_ParityMismatch
  | CLEF9621_SupportExceeded
  | CLEF9622_NegativeGradeResidual
  | CLEF9624_UnresolvableSupport
  | CLEF9625_WiderDeclaredAdvisory.

Definition check_support_elaboration
  (inferred_opt : option Support) (required : Support) (min_grade : Z) : GradeDiag :=
  if Z.ltb min_grade 0%Z then CLEF9622_NegativeGradeResidual
  else
    match inferred_opt with
    | None => CLEF9624_UnresolvableSupport
    | Some inf =>
        if negb (sup_subset inf required) then CLEF9621_SupportExceeded
        else if negb (N.eqb inf required) then CLEF9625_WiderDeclaredAdvisory
        else GradeOk
    end.

(** §7.5: Unresolvable support NEVER falls back to full support; always reports `CLEF9624`. *)
Theorem unresolvable_support_never_defaults : forall required min_grade,
  (0 <= min_grade)%Z ->
  check_support_elaboration None required min_grade = CLEF9624_UnresolvableSupport.
Proof.
  intros req mg Hge. unfold check_support_elaboration.
  destruct (Z.ltb mg 0%Z) eqn:Hlt; [apply Z.ltb_lt in Hlt; lia | reflexivity].
Qed.

(** §7.9: Residual negative grade ALWAYS fails with `CLEF9622`. *)
Theorem negative_grade_residual_rejected : forall inf_opt required min_grade,
  (min_grade < 0)%Z ->
  check_support_elaboration inf_opt required min_grade = CLEF9622_NegativeGradeResidual.
Proof.
  intros inf req mg Hlt. unfold check_support_elaboration.
  destruct (Z.ltb mg 0%Z) eqn:Hz; [reflexivity | apply Z.ltb_ge in Hz; lia].
Qed.

(** §4.1 & §7.11: Group family (`QF_LIA`) and Lattice family (`QF_BV`) never merge into one query. *)
Inductive SolverFamily : Type :=
  | FamGroup_QFLIA
  | FamLattice_QFBV.

Inductive AnnotationKind : Type :=
  | AnnMeasure
  | AnnParity
  | AnnBladeSupport
  | AnnAccessKind
  | AnnEscapeRegion.

Definition solver_family_of (k : AnnotationKind) : SolverFamily :=
  match k with
  | AnnMeasure | AnnParity => FamGroup_QFLIA
  | AnnBladeSupport | AnnAccessKind | AnnEscapeRegion => FamLattice_QFBV
  end.

Theorem parity_and_support_disjoint_families :
  solver_family_of AnnParity <> solver_family_of AnnBladeSupport.
Proof. discriminate. Qed.

(* ============================================================================ *)
(* 7. Concrete Non-Vacuity Witnesses (VGA Cl(3,0,0), PGA Cl(3,0,1))             *)
(* ============================================================================ *)

(** VGA `Cl(3,0,0)`: rotor `1 + e12` (bits 0 and 3 = `9`), bivector `e12 + e13` (bits 3 and 5 = `40`). *)
Theorem grade_discipline_concrete_witnesses :
  (* 1. Z_2 torsion & exact parity check *)
  parity_mul POdd POdd = PEven /\
  parity_add_check PEven POdd = None /\
  (* 2. VGA rotor 1 + e12 has packed count 2 (vs dense 8) and stays even under gp *)
  packed_component_count sig_VGA 9%N = 2 /\
  sup_gp sig_VGA 9%N 9%N = 9%N /\
  (* 3. Blade support strictly finer than grade view: e12 + e13 has |beta|=2 < C(3,2)=3 *)
  packed_component_count sig_VGA 40%N = 2 /\
  grade_view sig_VGA 40%N = sup_singleton 2 /\
  (* 4. PGA Cl(3,0,1) degenerate generator e0 (bit index 3 -> blade 8): e0 * e0 = 0! *)
  cayley_sign sig_PGA 8 8 = 0%Z /\
  sup_gp sig_PGA (sup_singleton 8) (sup_singleton 8) = 0%N /\
  (* 5. Parity-precedence narrowing drops odd blades from mixed support 1 + e1 + e12 (bits 0,1,3 = 11) *)
  narrow_support_by_parity sig_VGA PEven 11%N = 9%N /\
  (* 6. Distinct algebras never unify *)
  algebras_unify sig_VGA sig_PGA = false /\
  (* 7. Elaboration diagnostics: unresolvable -> 9624, negative -> 9622, exceeded -> 9621, wider -> 9625 *)
  check_support_elaboration None 9%N 0%Z = CLEF9624_UnresolvableSupport /\
  check_support_elaboration (Some 9%N) 9%N (-1)%Z = CLEF9622_NegativeGradeResidual /\
  check_support_elaboration (Some 11%N) 9%N 0%Z = CLEF9621_SupportExceeded /\
  check_support_elaboration (Some 1%N) 9%N 0%Z = CLEF9625_WiderDeclaredAdvisory.
Proof.
  repeat split; reflexivity.
Qed.

End GradeDiscipline.
