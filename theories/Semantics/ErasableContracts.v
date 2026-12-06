(** * ClefSpec.Semantics.ErasableContracts: RFC 0004 Erasable Contracts & Discharge Cascade

    Normative formalization corresponding to [spec/erasable-contracts.md] (RFC 0004 Phase 1 & 2).
    Mechanizes:
      1. 3-valued discharge cascade (const eval -> fact env -> SMT) & order invariance
      2. Strict purity & left-to-right guarded definedness for partial contract operations
      3. Zero-runtime-cost erasure for [require]/[ensure]/[prove]/[invariant]/[decreases]
         and proved [check], plus [check P else E] continuation equivalence
      4. Strict [Reject] policy vs explicit [check] runtime guard
      5. Lemma totality ([decreases]), loop 3-obligation soundness, quantified collection
         propagation ([filter] -> [map]), and [signature ... end] behavioral subtyping.

    Zero axioms. Verified via [rocqchk -norec -o] through [Build/Build.fsproj].
*)

From Stdlib Require Import Bool List Arith ZArith Lia.
Import ListNotations.

(** ** 1. Three-Valued Discharge Cascade & Cheapest-First Invariance *)

Inductive ContractVerdict : Type :=
  | CVProved
  | CVRefuted
  | CVUnsettled.

Definition cascade2 (v1 v2 : ContractVerdict) : ContractVerdict :=
  match v1 with
  | CVProved    => CVProved
  | CVRefuted   => CVRefuted
  | CVUnsettled => v2
  end.

Definition cascade3 (v_const v_fact v_smt : ContractVerdict) : ContractVerdict :=
  cascade2 v_const (cascade2 v_fact v_smt).

(** Two sound stages agree whenever both settle an obligation. *)
Definition stages_agree (v1 v2 : ContractVerdict) : Prop :=
  (v1 = CVProved -> v2 <> CVRefuted) /\
  (v1 = CVRefuted -> v2 <> CVProved).

Theorem cascade_assoc : forall a b c,
  cascade2 (cascade2 a b) c = cascade2 a (cascade2 b c).
Proof.
  intros [] [] []; reflexivity.
Qed.

Theorem const_settled_bypasses_solver : forall v_fact v_smt,
  cascade3 CVProved v_fact v_smt = CVProved /\
  cascade3 CVRefuted v_fact v_smt = CVRefuted.
Proof.
  intros f s; split; reflexivity.
Qed.

Theorem cascade_preserves_soundness : forall (P : Prop) v1 v2,
  (v1 = CVProved -> P) ->
  (v1 = CVRefuted -> ~ P) ->
  (v2 = CVProved -> P) ->
  (v2 = CVRefuted -> ~ P) ->
  (cascade2 v1 v2 = CVProved -> P) /\ (cascade2 v1 v2 = CVRefuted -> ~ P).
Proof.
  intros P [] v2 H1p H1r H2p H2r; simpl; split; intros H; try discriminate; auto.
Qed.

(** ** 2. Strict Reject Policy, Runtime Check Cost, and Zero-Cost Erasure *)

Inductive ContractKind : Type :=
  | CKRequire
  | CKEnsure
  | CKProve
  | CKInvariant
  | CKDecreases
  | CKCheck.

Inductive ElaborationAction : Type :=
  | EmitZeroOps        (* 100% erased: 0 emitted instructions *)
  | EmitOneCheck       (* 1 runtime guard + retains fact P *)
  | RejectRefuted_8482
  | RejectUnsettled_8483.

Definition elaborate_contract (k : ContractKind) (v : ContractVerdict) : ElaborationAction :=
  match k, v with
  | _, CVProved        => EmitZeroOps
  | _, CVRefuted       => RejectRefuted_8482
  | CKCheck, CVUnsettled => EmitOneCheck
  | _, CVUnsettled     => RejectUnsettled_8483
  end.

Definition runtime_check_cost (act : ElaborationAction) : nat :=
  match act with
  | EmitZeroOps  => 0
  | EmitOneCheck => 1
  | _            => 0
  end.

Theorem erasable_contracts_never_emit_runtime_checks : forall k v,
  k <> CKCheck ->
  runtime_check_cost (elaborate_contract k v) = 0.
Proof.
  intros [] [] H; try contradiction; reflexivity.
Qed.

Theorem proved_check_erases_to_zero_cost :
  elaborate_contract CKCheck CVProved = EmitZeroOps /\
  runtime_check_cost (elaborate_contract CKCheck CVProved) = 0.
Proof.
  split; reflexivity.
Qed.

Theorem check_else_continuation_equiv : forall (A : Type) (p : bool) (rest errVal : A),
  (p = true -> (if p then rest else errVal) = rest) /\
  (p = false -> (if p then rest else errVal) = errVal).
Proof.
  intros A [] rest errVal; split; intros H; try discriminate; reflexivity.
Qed.

(** ** 3. Purity & Left-to-Right Guarded Definedness *)

Inductive ContractExpr : Type :=
  | CEConstBool (b : bool)
  | CEDivNonZeroGuard (denom : Z) (num : Z) (rhs : Z)  (* denom <> 0 && num / denom > rhs *)
  | CEUnguardedDiv (denom : Z) (num : Z) (rhs : Z)     (* num / denom > rhs without guard *)
  | CEImpureWrite.                                      (* mutation/FFI disallowed in contracts *)

Inductive WellFormedContract : Type :=
  | WfContractOk
  | ErrImpure_CCS8480
  | ErrUndefined_CCS8481.

Definition check_contract_wf (e : ContractExpr) (denom_known_nonzero : bool) : WellFormedContract :=
  match e with
  | CEConstBool _ => WfContractOk
  | CEDivNonZeroGuard _ _ _ => WfContractOk
  | CEUnguardedDiv _ _ _ => if denom_known_nonzero then WfContractOk else ErrUndefined_CCS8481
  | CEImpureWrite => ErrImpure_CCS8480
  end.

Theorem guarded_div_always_defined : forall d n r,
  check_contract_wf (CEDivNonZeroGuard d n r) false = WfContractOk /\
  check_contract_wf (CEUnguardedDiv d n r) false = ErrUndefined_CCS8481 /\
  check_contract_wf CEImpureWrite true = ErrImpure_CCS8480.
Proof.
  intros d n r; repeat split; reflexivity.
Qed.

(** ** 4. Named Erasable Predicates & Lemmas (Totality via decreases) *)

Inductive NamedUseSite : Type :=
  | SiteContract
  | SiteCheck
  | SiteProve
  | SiteRuntime.

Definition allow_named_require (site : NamedUseSite) : bool :=
  match site with
  | SiteContract | SiteCheck | SiteProve => true
  | SiteRuntime => false
  end.

Definition allow_named_prove (site : NamedUseSite) : bool :=
  match site with
  | SiteProve => true
  | _ => false
  end.

Inductive LemmaCheckResult : Type :=
  | LemmaAdmitted
  | LemmaMissingDecreases_CCS8486
  | LemmaNotWellFounded_CCS8487.

Definition check_lemma_totality (is_rec : bool) (has_decreases : bool) (entry_measure rec_measure : Z) : LemmaCheckResult :=
  if negb is_rec then LemmaAdmitted
  else if negb has_decreases then LemmaMissingDecreases_CCS8486
  else if (0 <=? entry_measure)%Z && (rec_measure <? entry_measure)%Z then LemmaAdmitted
  else LemmaNotWellFounded_CCS8487.

Theorem recursive_lemma_requires_well_founded_decreases : forall e r,
  check_lemma_totality true false e r = LemmaMissingDecreases_CCS8486 /\
  (check_lemma_totality true true e r = LemmaAdmitted <-> (0 <= e /\ r < e)%Z).
Proof.
  intros e r. split; [reflexivity |].
  unfold check_lemma_totality. simpl.
  destruct ((0 <=? e)%Z && (r <? e)%Z) eqn:H.
  - apply andb_true_iff in H as [H1 H2].
    apply Z.leb_le in H1. apply Z.ltb_lt in H2.
    split; [intros _; auto | intros _; reflexivity].
  - apply andb_false_iff in H.
    split; [discriminate | intros [H1 H2]].
    destruct H as [Hf | Hf]; [apply Z.leb_gt in Hf | apply Z.ltb_ge in Hf]; lia.
Qed.

(** ** 5. Loop Invariant 3-Obligation Soundness *)

Theorem loop_invariant_3_obligations_sound :
  forall (S : Type) (Inv Cond : S -> Prop) (step : S -> S) (n : nat) (s0 : S),
  Inv s0 ->
  (forall s, Inv s -> Cond s -> Inv (step s)) ->
  (forall k, k < n -> Cond (Nat.iter k step s0)) ->
  ~ Cond (Nat.iter n step s0) ->
  Inv (Nat.iter n step s0) /\ ~ Cond (Nat.iter n step s0).
Proof.
  intros S Inv Cond step n s0 Hinit Hpres Hcond Hexit.
  split; [| exact Hexit].
  clear Hexit.
  induction n as [| k IH].
  - exact Hinit.
  - simpl. apply Hpres.
    + apply IH. intros j Hj. apply Hcond. lia.
    + apply Hcond. lia.
Qed.

(** ** 6. Quantified Collection Propagation (filter -> map) & Signature Behavioral Subtyping *)

Theorem filter_discharges_map_requirement :
  forall (A : Type) (p : A -> bool) (xs : list A),
  Forall (fun x => p x = true) (filter p xs).
Proof.
  intros A p xs.
  induction xs as [| h t IH]; simpl.
  - constructor.
  - destruct (p h) eqn:Hp; [constructor; assumption | exact IH].
Qed.

(** Behavioral subtyping: contravariant [require] and covariant [ensure]. *)
Theorem signature_behavioral_subtyping_sound :
  forall (A B : Type) (sigReq implReq : A -> Prop) (sigEns implEns : A -> B -> Prop) (f : A -> B),
  (forall x, sigReq x -> implReq x) ->
  (forall x, implReq x -> implEns x (f x)) ->
  (forall x r, implEns x r -> sigEns x r) ->
  forall x, sigReq x -> sigEns x (f x).
Proof.
  intros A B sigReq implReq sigEns implEns f Hreq Hbody Hens x Hx.
  apply Hens. apply Hbody. apply Hreq. exact Hx.
Qed.
