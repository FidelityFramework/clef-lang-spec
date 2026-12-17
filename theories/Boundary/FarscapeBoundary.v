From Stdlib Require Import Arith Bool List Lia ZArith.
Import ListNotations.

(** * FarscapeBoundary: Closed 5-Primitive Foreign Boundary Calculus

    Formal meta-theory for PHG-native Farscape v2 expressed in `.clef` boundary
    files with BAREWire binary interchange format.

    Every foreign C ABI contract decomposes into five orthogonal primitives:
      1. AbiCarrier      - concrete C representation (no raw pointer math)
      2. ParamRole       - value, read/write ref, or fixed sentinel constant
      3. ExtentRelation  - scalar, NUL-terminated, counted-by-param, or companion fn
      4. LifetimeScope   - undeclared, during-call, owned-return, borrowed-from,
                           retained-until, or process-exit
      5. Nullability     - non-null or nullable with provenance hypothesis

    All canonical wire tags and typestate transition tables are extracted
    directly from this theory into [src/Fidelity.PHG/GeneratedBoundaryPlan.fs]. *)

Module FarscapeBoundary.

(** ** 1. Closed 5-Primitive Boundary Calculus *)

Inductive AbiWidth : Type :=
| W8
| W16
| W32
| W64.

Definition abi_width_bits (w : AbiWidth) : nat :=
  match w with
  | W8  => 8
  | W16 => 16
  | W32 => 32
  | W64 => 64
  end.

Definition abi_width_tag (w : AbiWidth) : nat :=
  match w with
  | W8  => 0
  | W16 => 1
  | W32 => 2
  | W64 => 3
  end.

Definition abi_width_of_tag (t : nat) : option AbiWidth :=
  match t with
  | 0 => Some W8
  | 1 => Some W16
  | 2 => Some W32
  | 3 => Some W64
  | _ => None
  end.

Definition abi_width_of_bits (b : nat) : option AbiWidth :=
  match b with
  | 8  => Some W8
  | 16 => Some W16
  | 32 => Some W32
  | 64 => Some W64
  | _  => None
  end.

Definition is_valid_float_width (w : AbiWidth) : bool :=
  match w with
  | W32 | W64 => true
  | W8 | W16 => false
  end.

(** Extracted helper: valid width bits lookup by wire tag (0..3 -> 8,16,32,64; else 0). *)
Definition abi_width_bits_of_tag (t : nat) : nat :=
  match abi_width_of_tag t with
  | Some w => abi_width_bits w
  | None => 0
  end.

Inductive AbiCarrier : Type :=
| CSint (w : AbiWidth)
| CUint (w : AbiWidth)
| CFloat (w : AbiWidth)
| COpaqueHandle
| CFnEntry (sig_id : nat)
| CBool
| CVoid
| CStruct (layout_id : nat).

Definition carrier_tag (c : AbiCarrier) : nat :=
  match c with
  | CSint _       => 0
  | CUint _       => 1
  | CFloat _      => 2
  | COpaqueHandle => 3
  | CFnEntry _    => 4
  | CBool         => 5
  | CVoid         => 6
  | CStruct _     => 7
  end.

Definition is_integer_carrier (c : AbiCarrier) : bool :=
  match c with
  | CSint _ | CUint _ => true
  | _ => false
  end.

Definition is_numeric_carrier (c : AbiCarrier) : bool :=
  match c with
  | CSint _ | CUint _ | CFloat _ => true
  | _ => false
  end.

Definition is_handle_carrier (c : AbiCarrier) : bool :=
  match c with
  | COpaqueHandle => true
  | _ => false
  end.

Inductive AccessKind : Type :=
| AccReadOnly
| AccWriteOnly
| AccReadWrite.

Definition access_tag (a : AccessKind) : nat :=
  match a with
  | AccReadOnly  => 0
  | AccWriteOnly => 1
  | AccReadWrite => 2
  end.

Definition access_of_tag (t : nat) : option AccessKind :=
  match t with
  | 0 => Some AccReadOnly
  | 1 => Some AccWriteOnly
  | 2 => Some AccReadWrite
  | _ => None
  end.

Inductive ParamRole : Type :=
| RByValue
| RByRef (acc : AccessKind)
| RFixedConst (val : Z).

Definition role_tag (r : ParamRole) : nat :=
  match r with
  | RByValue      => 0
  | RByRef _      => 1
  | RFixedConst _ => 2
  end.

Inductive ExtentRelation : Type :=
| EScalar
| ENulTerminated
| ECountedByParam (ord : nat)
| ECompanionFn (ext_id : nat) (arg_ords : list nat).

Definition extent_tag (e : ExtentRelation) : nat :=
  match e with
  | EScalar           => 0
  | ENulTerminated    => 1
  | ECountedByParam _ => 2
  | ECompanionFn _ _  => 3
  end.

Inductive LifetimeScope : Type :=
| LUndeclared
| LDuringCall
| LOwnedReturn (rel_ext_id : nat) (rel_param_ord : nat)
| LBorrowedFrom (owner_ord : nat) (invalidators : list (nat * nat))
| LRetainedUntil (owner_ord : nat) (retirements : list (nat * nat))
| LProcessExit
| LOwnedReturnExt (ext_rel_id : nat) (rel_param_ord : nat).

Definition lifetime_tag (l : LifetimeScope) : nat :=
  match l with
  | LUndeclared          => 0
  | LDuringCall          => 1
  | LOwnedReturn _ _     => 2
  | LBorrowedFrom _ _    => 3
  | LRetainedUntil _ _   => 4
  | LProcessExit         => 5
  | LOwnedReturnExt _ _  => 6
  end.

Inductive Nullability : Type :=
| NNonNull
| NNullable (hyp_id : nat).

Definition nullability_tag (n : Nullability) : nat :=
  match n with
  | NNonNull    => 0
  | NNullable _ => 1
  end.

(** ** Theorem 1: Canonical Width Validity *)

Theorem abi_width_valid_canonical :
  (forall w, abi_width_bits w > 0 /\ abi_width_of_bits (abi_width_bits w) = Some w) /\
  (forall w, abi_width_of_tag (abi_width_tag w) = Some w) /\
  (forall b w, abi_width_of_bits b = Some w -> b = 8 \/ b = 16 \/ b = 32 \/ b = 64).
Proof.
  repeat split.
  - destruct w; simpl; lia.
  - destruct w; reflexivity.
  - destruct w; reflexivity.
  - intros b w H.
    destruct b as [|[|[|[|[|[|[|[|b8]]]]]]]]; try discriminate.
    destruct b8 as [|[|[|[|[|[|[|[|b16]]]]]]]]; try (inversion H; lia); try discriminate.
    destruct b16 as [|[|[|[|[|[|[|[|[|[|[|[|[|[|[|[|b32]]]]]]]]]]]]]]]]; try (inversion H; lia); try discriminate.
    destruct b32 as [|[|[|[|[|[|[|[|[|[|[|[|[|[|[|[|[|[|[|[|[|[|[|[|[|[|[|[|[|[|[|[|b64]]]]]]]]]]]]]]]]]]]]]]]]]]]]]]]]; try (inversion H; lia); try discriminate.
    destruct b64; try (inversion H; lia); discriminate.
Qed.

(** ** 2. Well-Formed Boundary Store (Dense Indices, Zero String Lookups) *)

Record BoundaryParam : Type := mkBoundaryParam {
  bp_carrier : AbiCarrier;
  bp_role : ParamRole;
  bp_extent : ExtentRelation;
  bp_nullability : Nullability
}.

Record BoundaryExtern : Type := mkBoundaryExtern {
  be_params : list BoundaryParam;
  be_ret_carrier : AbiCarrier;
  be_ret_extent : ExtentRelation;
  be_ret_lifetime : LifetimeScope;
  be_ret_nullability : Nullability
}.

Record BoundaryCallbackSig : Type := mkBoundaryCallbackSig {
  bc_params : list AbiCarrier;
  bc_ret : AbiCarrier
}.

Record StructFieldSpec : Type := mkStructFieldSpec {
  sf_offset : nat;
  sf_size : nat;
  sf_align : nat
}.

Record StructLayoutSpec : Type := mkStructLayoutSpec {
  sl_size : nat;
  sl_align : nat;
  sl_is_union : bool;
  sl_fields : list StructFieldSpec
}.

Record BoundaryExternalRelease : Type := mkBoundaryExternalRelease {
  ber_lib_valid : bool;
  ber_sym_valid : bool;
  ber_param_count : nat
}.

Record BoundaryStore : Type := mkBoundaryStore {
  bs_externs : list BoundaryExtern;
  bs_callbacks : list BoundaryCallbackSig;
  bs_structs : list StructLayoutSpec;
  bs_hypotheses : nat;
  bs_external_releases : list BoundaryExternalRelease
}.

Definition carrier_wf (num_cbs num_structs : nat) (c : AbiCarrier) : Prop :=
  match c with
  | CFloat w => is_valid_float_width w = true
  | CFnEntry sid => sid < num_cbs
  | CStruct lid => lid < num_structs
  | _ => True
  end.

Definition check_carrier_wf (num_cbs num_structs : nat) (c : AbiCarrier) : bool :=
  match c with
  | CFloat w => is_valid_float_width w
  | CFnEntry sid => sid <? num_cbs
  | CStruct lid => lid <? num_structs
  | _ => true
  end.

Lemma check_carrier_wf_sound :
  forall nc ns c, check_carrier_wf nc ns c = true -> carrier_wf nc ns c.
Proof.
  intros nc ns c H. destruct c; simpl in *; try exact I; try exact H;
  apply Nat.ltb_lt; exact H.
Qed.

Definition nullability_wf (num_hyps : nat) (n : Nullability) : Prop :=
  match n with
  | NNonNull => True
  | NNullable h => h < num_hyps
  end.

Definition check_nullability_wf (num_hyps : nat) (n : Nullability) : bool :=
  match n with
  | NNonNull => true
  | NNullable h => h <? num_hyps
  end.

Lemma check_nullability_wf_sound :
  forall nh n, check_nullability_wf nh n = true -> nullability_wf nh n.
Proof.
  intros nh [| h] H; simpl in *; [exact I | apply Nat.ltb_lt; exact H].
Qed.

Definition extent_wf (num_exts : nat) (params : list BoundaryParam) (self_opt : option nat) (e : ExtentRelation) : Prop :=
  match e with
  | EScalar | ENulTerminated => True
  | ECountedByParam k =>
      k < length params /\
      (match self_opt with Some s => k <> s | None => True end) /\
      (match nth_error params k with
       | Some p => is_integer_carrier (bp_carrier p) = true
       | None => False
       end)
  | ECompanionFn fid arg_ords =>
      fid < num_exts /\ Forall (fun o => o < length params) arg_ords
  end.

Definition check_extent_wf (num_exts : nat) (params : list BoundaryParam) (self_opt : option nat) (e : ExtentRelation) : bool :=
  match e with
  | EScalar | ENulTerminated => true
  | ECountedByParam k =>
      (k <? length params) &&
      (match self_opt with Some s => negb (k =? s) | None => true end) &&
      (match nth_error params k with
       | Some p => is_integer_carrier (bp_carrier p)
       | None => false
       end)
  | ECompanionFn fid arg_ords =>
      (fid <? num_exts) && forallb (fun o => o <? length params) arg_ords
  end.

Lemma check_extent_wf_sound :
  forall ne ps so e, check_extent_wf ne ps so e = true -> extent_wf ne ps so e.
Proof.
  intros ne ps so e H.
  destruct e as [| | k | fid ords]; simpl in *; try exact I.
  - apply andb_prop in H as [H1 H3].
    apply andb_prop in H1 as [Hlt Hne].
    split; [apply Nat.ltb_lt; exact Hlt |].
    split.
    + destruct so as [s |]; [apply negb_true_iff in Hne; apply Nat.eqb_neq; exact Hne | exact I].
    + destruct (nth_error ps k) as [p |]; [exact H3 | discriminate].
  - apply andb_prop in H as [Hfid Hords].
    split; [apply Nat.ltb_lt; exact Hfid |].
    rewrite forallb_forall in Hords.
    rewrite Forall_forall.
    intros o Hin. apply Nat.ltb_lt. apply Hords. exact Hin.
Qed.

Definition extern_arity_at (exts : list BoundaryExtern) (fid : nat) : option nat :=
  match nth_error exts fid with
  | Some ex => Some (length (be_params ex))
  | None => None
  end.

Definition edge_target_valid (exts : list BoundaryExtern) (fp : nat * nat) : Prop :=
  let '(fid, ord) := fp in
  match nth_error exts fid with
  | Some ex => ord < length (be_params ex)
  | None => False
  end.

Definition check_edge_target (exts : list BoundaryExtern) (fp : nat * nat) : bool :=
  let '(fid, ord) := fp in
  match nth_error exts fid with
  | Some ex => ord <? length (be_params ex)
  | None => false
  end.

Lemma check_edge_target_sound :
  forall exts fp, check_edge_target exts fp = true -> edge_target_valid exts fp.
Proof.
  intros exts [fid ord] H. unfold check_edge_target, edge_target_valid in *.
  destruct (nth_error exts fid) as [ex |]; [apply Nat.ltb_lt; exact H | discriminate].
Qed.

Definition external_release_wf (er : BoundaryExternalRelease) : Prop :=
  ber_lib_valid er = true /\ ber_sym_valid er = true /\ 0 < ber_param_count er.

Definition check_external_release_wf (er : BoundaryExternalRelease) : bool :=
  ber_lib_valid er && ber_sym_valid er && (0 <? ber_param_count er).

Lemma check_external_release_wf_sound :
  forall er, check_external_release_wf er = true -> external_release_wf er.
Proof.
  intros er H. unfold check_external_release_wf, external_release_wf in *.
  apply andb_prop in H as [H1 Hpc].
  apply andb_prop in H1 as [Hl Hs].
  repeat split; [exact Hl | exact Hs | apply Nat.ltb_lt; exact Hpc].
Qed.

Definition external_release_target_valid (ers : list BoundaryExternalRelease) (fp : nat * nat) : Prop :=
  let '(erid, ord) := fp in
  match nth_error ers erid with
  | Some er => external_release_wf er /\ ord < ber_param_count er
  | None => False
  end.

Definition check_external_release_target (ers : list BoundaryExternalRelease) (fp : nat * nat) : bool :=
  let '(erid, ord) := fp in
  match nth_error ers erid with
  | Some er => check_external_release_wf er && (ord <? ber_param_count er)
  | None => false
  end.

Lemma check_external_release_target_sound :
  forall ers fp, check_external_release_target ers fp = true -> external_release_target_valid ers fp.
Proof.
  intros ers [erid ord] H. unfold check_external_release_target, external_release_target_valid in *.
  destruct (nth_error ers erid) as [er |]; [| discriminate].
  apply andb_prop in H as [Hwf Hord].
  split; [apply check_external_release_wf_sound; exact Hwf | apply Nat.ltb_lt; exact Hord].
Qed.

Definition lifetime_wf (exts : list BoundaryExtern) (ers : list BoundaryExternalRelease) (params : list BoundaryParam) (l : LifetimeScope) : Prop :=
  match l with
  | LUndeclared | LDuringCall | LProcessExit => True
  | LOwnedReturn rel_fid rel_ord => edge_target_valid exts (rel_fid, rel_ord)
  | LOwnedReturnExt ext_rel_id rel_ord => external_release_target_valid ers (ext_rel_id, rel_ord)
  | LBorrowedFrom owner_ord invs =>
      (match nth_error params owner_ord with
       | Some p => is_handle_carrier (bp_carrier p) = true
       | None => False
       end) /\
      Forall (edge_target_valid exts) invs
  | LRetainedUntil owner_ord rets =>
      (match nth_error params owner_ord with
       | Some p => is_handle_carrier (bp_carrier p) = true
       | None => False
       end) /\
      Forall (edge_target_valid exts) rets
  end.

Definition check_lifetime_wf (exts : list BoundaryExtern) (ers : list BoundaryExternalRelease) (params : list BoundaryParam) (l : LifetimeScope) : bool :=
  match l with
  | LUndeclared | LDuringCall | LProcessExit => true
  | LOwnedReturn rel_fid rel_ord => check_edge_target exts (rel_fid, rel_ord)
  | LOwnedReturnExt ext_rel_id rel_ord => check_external_release_target ers (ext_rel_id, rel_ord)
  | LBorrowedFrom owner_ord invs =>
      (match nth_error params owner_ord with
       | Some p => is_handle_carrier (bp_carrier p)
       | None => false
       end) &&
      forallb (check_edge_target exts) invs
  | LRetainedUntil owner_ord rets =>
      (match nth_error params owner_ord with
       | Some p => is_handle_carrier (bp_carrier p)
       | None => false
       end) &&
      forallb (check_edge_target exts) rets
  end.

Lemma check_lifetime_wf_sound :
  forall exts ers ps l, check_lifetime_wf exts ers ps l = true -> lifetime_wf exts ers ps l.
Proof.
  intros exts ers ps l H.
  destruct l as [| | rf ro | oo invs | oo rets | | erid ro]; simpl in *; try exact I.
  - apply (check_edge_target_sound exts (rf, ro)). exact H.
  - apply andb_prop in H as [Ho Hinv].
    split; [destruct (nth_error ps oo); [exact Ho | discriminate] |].
    rewrite forallb_forall in Hinv. rewrite Forall_forall.
    intros fp Hin. apply check_edge_target_sound. apply Hinv. exact Hin.
  - apply andb_prop in H as [Ho Hret].
    split; [destruct (nth_error ps oo); [exact Ho | discriminate] |].
    rewrite forallb_forall in Hret. rewrite Forall_forall.
    intros fp Hin. apply check_edge_target_sound. apply Hret. exact Hin.
  - apply (check_external_release_target_sound ers (erid, ro)). exact H.
Qed.

Fixpoint check_params_wf (ne nc ns nh : nat) (all_ps : list BoundaryParam) (idx : nat) (ps : list BoundaryParam) : bool :=
  match ps with
  | nil => true
  | p :: rest =>
      check_carrier_wf nc ns (bp_carrier p) &&
      check_extent_wf ne all_ps (Some idx) (bp_extent p) &&
      check_nullability_wf nh (bp_nullability p) &&
      check_params_wf ne nc ns nh all_ps (S idx) rest
  end.

Fixpoint params_wf (ne nc ns nh : nat) (all_ps : list BoundaryParam) (idx : nat) (ps : list BoundaryParam) : Prop :=
  match ps with
  | nil => True
  | p :: rest =>
      carrier_wf nc ns (bp_carrier p) /\
      extent_wf ne all_ps (Some idx) (bp_extent p) /\
      nullability_wf nh (bp_nullability p) /\
      params_wf ne nc ns nh all_ps (S idx) rest
  end.

Lemma check_params_wf_sound :
  forall ne nc ns nh all_ps ps idx,
    check_params_wf ne nc ns nh all_ps idx ps = true ->
    params_wf ne nc ns nh all_ps idx ps.
Proof.
  intros ne nc ns nh all_ps ps.
  induction ps as [| p rest IH]; intros idx H; simpl in *; [exact I |].
  apply andb_prop in H as [H1 Hrest].
  apply andb_prop in H1 as [H2 Hn].
  apply andb_prop in H2 as [Hc He].
  repeat split.
  - apply check_carrier_wf_sound. exact Hc.
  - apply check_extent_wf_sound. exact He.
  - apply check_nullability_wf_sound. exact Hn.
  - apply IH. exact Hrest.
Qed.

Definition extern_wf (st : BoundaryStore) (ex : BoundaryExtern) : Prop :=
  let ne := length (bs_externs st) in
  let nc := length (bs_callbacks st) in
  let ns := length (bs_structs st) in
  let nh := bs_hypotheses st in
  params_wf ne nc ns nh (be_params ex) 0 (be_params ex) /\
  carrier_wf nc ns (be_ret_carrier ex) /\
  extent_wf ne (be_params ex) None (be_ret_extent ex) /\
  lifetime_wf (bs_externs st) (bs_external_releases st) (be_params ex) (be_ret_lifetime ex) /\
  nullability_wf nh (be_ret_nullability ex).

Definition check_extern_wf (st : BoundaryStore) (ex : BoundaryExtern) : bool :=
  let ne := length (bs_externs st) in
  let nc := length (bs_callbacks st) in
  let ns := length (bs_structs st) in
  let nh := bs_hypotheses st in
  check_params_wf ne nc ns nh (be_params ex) 0 (be_params ex) &&
  check_carrier_wf nc ns (be_ret_carrier ex) &&
  check_extent_wf ne (be_params ex) None (be_ret_extent ex) &&
  check_lifetime_wf (bs_externs st) (bs_external_releases st) (be_params ex) (be_ret_lifetime ex) &&
  check_nullability_wf nh (be_ret_nullability ex).

Definition callback_wf (nc ns : nat) (cb : BoundaryCallbackSig) : Prop :=
  Forall (carrier_wf nc ns) (bc_params cb) /\ carrier_wf nc ns (bc_ret cb).

Definition check_callback_wf (nc ns : nat) (cb : BoundaryCallbackSig) : bool :=
  forallb (check_carrier_wf nc ns) (bc_params cb) && check_carrier_wf nc ns (bc_ret cb).

Definition StoreWf (st : BoundaryStore) : Prop :=
  Forall (extern_wf st) (bs_externs st) /\
  Forall (callback_wf (length (bs_callbacks st)) (length (bs_structs st))) (bs_callbacks st) /\
  Forall external_release_wf (bs_external_releases st).

Definition check_store_wf (st : BoundaryStore) : bool :=
  forallb (check_extern_wf st) (bs_externs st) &&
  forallb (check_callback_wf (length (bs_callbacks st)) (length (bs_structs st))) (bs_callbacks st) &&
  forallb check_external_release_wf (bs_external_releases st).

(** ** Theorem 2: Boundary Store Well-Formedness Validator Soundness *)

Theorem boundary_store_well_formed :
  forall st, check_store_wf st = true -> StoreWf st.
Proof.
  intros st H. unfold check_store_wf, StoreWf in *.
  apply andb_prop in H as [H1 Her].
  apply andb_prop in H1 as [Hex Hcb].
  repeat split.
  - rewrite forallb_forall in Hex. rewrite Forall_forall.
    intros ex Hin. specialize (Hex ex Hin).
    unfold check_extern_wf, extern_wf in *.
    apply andb_prop in Hex as [Ha Hrn].
    apply andb_prop in Ha as [Hb Hrl].
    apply andb_prop in Hb as [Hc Hre].
    apply andb_prop in Hc as [Hps Hrc].
    repeat split.
    + apply check_params_wf_sound. exact Hps.
    + apply check_carrier_wf_sound. exact Hrc.
    + apply check_extent_wf_sound. exact Hre.
    + apply check_lifetime_wf_sound. exact Hrl.
    + apply check_nullability_wf_sound. exact Hrn.
  - rewrite forallb_forall in Hcb. rewrite Forall_forall.
    intros cb Hin. specialize (Hcb cb Hin).
    unfold check_callback_wf, callback_wf in *.
    apply andb_prop in Hcb as [Hcp Hcr].
    split.
    + rewrite forallb_forall in Hcp. rewrite Forall_forall.
      intros c Hc. apply check_carrier_wf_sound. apply Hcp. exact Hc.
    + apply check_carrier_wf_sound. exact Hcr.
  - rewrite forallb_forall in Her. rewrite Forall_forall.
    intros er Hin. apply check_external_release_wf_sound. apply Her. exact Hin.
Qed.

(** ** 3. Struct Layout Alignment & Non-Overlap Soundness *)

Fixpoint fields_wf (is_union : bool) (min_off total_sz : nat) (fs : list StructFieldSpec) : Prop :=
  match fs with
  | nil => min_off <= total_sz
  | f :: rest =>
      (if is_union then True else min_off <= sf_offset f) /\
      sf_size f > 0 /\
      sf_align f > 0 /\
      sf_offset f mod sf_align f = 0 /\
      sf_offset f + sf_size f <= total_sz /\
      fields_wf is_union (if is_union then 0 else sf_offset f + sf_size f) total_sz rest
  end.

Fixpoint check_fields_wf (is_union : bool) (min_off total_sz : nat) (fs : list StructFieldSpec) : bool :=
  match fs with
  | nil => min_off <=? total_sz
  | f :: rest =>
      (if is_union then true else min_off <=? sf_offset f) &&
      (0 <? sf_size f) &&
      (0 <? sf_align f) &&
      ((sf_offset f mod sf_align f) =? 0) &&
      ((sf_offset f + sf_size f) <=? total_sz) &&
      check_fields_wf is_union (if is_union then 0 else sf_offset f + sf_size f) total_sz rest
  end.

Definition check_struct_layout (s : StructLayoutSpec) : bool :=
  (0 <? sl_align s) &&
  ((sl_size s mod sl_align s) =? 0) &&
  check_fields_wf (sl_is_union s) 0 (sl_size s) (sl_fields s).

Lemma check_fields_wf_sound :
  forall is_u fs min_off total_sz,
    check_fields_wf is_u min_off total_sz fs = true ->
    fields_wf is_u min_off total_sz fs.
Proof.
  intros is_u fs. induction fs as [| f rest IH]; intros min_off total_sz H; simpl in *.
  - apply Nat.leb_le. exact H.
  - apply andb_prop in H as [H1 Hrest].
    apply andb_prop in H1 as [H2 Hfit].
    apply andb_prop in H2 as [H3 Hmod].
    apply andb_prop in H3 as [H4 Hal].
    apply andb_prop in H4 as [Hmin Hsz].
    repeat split.
    + destruct is_u; [exact I | apply Nat.leb_le; exact Hmin].
    + apply Nat.ltb_lt; exact Hsz.
    + apply Nat.ltb_lt; exact Hal.
    + apply Nat.eqb_eq; exact Hmod.
    + apply Nat.leb_le; exact Hfit.
    + apply IH. exact Hrest.
Qed.

(** ** Theorem 3: Struct Layout Alignment & Non-Overlap *)

Theorem struct_layout_wf :
  forall s,
    check_struct_layout s = true ->
    sl_align s > 0 /\
    sl_size s mod sl_align s = 0 /\
    fields_wf (sl_is_union s) 0 (sl_size s) (sl_fields s).
Proof.
  intros s H. unfold check_struct_layout in H.
  apply andb_prop in H as [H1 Hfs].
  apply andb_prop in H1 as [Hal Hmod].
  repeat split.
  - apply Nat.ltb_lt. exact Hal.
  - apply Nat.eqb_eq. exact Hmod.
  - apply check_fields_wf_sound. exact Hfs.
Qed.

(** ** 4. Canonical BARE Wire Round-Trip Exactness *)

(** Model canonical BARE encoding as a stream of tagged ULEB128-equivalent natural words
    (with zigzag encoding for signed Z values). *)

Definition zigzag_encode (z : Z) : nat :=
  if (z >=? 0)%Z then (2 * Z.to_nat z)
  else (2 * Z.to_nat (- z) - 1).

Definition zigzag_decode (n : nat) : Z :=
  if Nat.even n then Z.of_nat (n / 2)
  else (- Z.of_nat ((n + 1) / 2))%Z.

Lemma zigzag_roundtrip : forall z, zigzag_decode (zigzag_encode z) = z.
Proof.
  intros z. unfold zigzag_encode, zigzag_decode.
  destruct (Z.geb_spec z 0) as [Hge | Hlt].
  - assert (Hev : Nat.even (2 * Z.to_nat z) = true) by (rewrite Nat.even_mul; reflexivity).
    rewrite Hev.
    replace (2 * Z.to_nat z) with (Z.to_nat z * 2) by lia.
    rewrite Nat.div_mul by lia. lia.
  - assert (Hpos : Z.to_nat (- z) >= 1) by lia.
    assert (Heq : 2 * Z.to_nat (- z) - 1 = S (2 * (Z.to_nat (- z) - 1))) by lia.
    rewrite Heq.
    assert (Hev : Nat.even (S (2 * (Z.to_nat (- z) - 1))) = false).
    { rewrite Nat.even_succ, Nat.odd_mul. reflexivity. }
    rewrite Hev.
    replace (S (2 * (Z.to_nat (- z) - 1)) + 1) with (Z.to_nat (- z) * 2) by lia.
    rewrite Nat.div_mul by lia. lia.
Qed.

Definition encode_carrier (c : AbiCarrier) : list nat :=
  match c with
  | CSint w       => [0; abi_width_tag w]
  | CUint w       => [1; abi_width_tag w]
  | CFloat w      => [2; abi_width_tag w]
  | COpaqueHandle => [3]
  | CFnEntry sid  => [4; sid]
  | CBool         => [5]
  | CVoid         => [6]
  | CStruct lid   => [7; lid]
  end.

Definition decode_carrier (xs : list nat) : option (AbiCarrier * list nat) :=
  match xs with
  | 0 :: t :: rest => match abi_width_of_tag t with Some w => Some (CSint w, rest) | None => None end
  | 1 :: t :: rest => match abi_width_of_tag t with Some w => Some (CUint w, rest) | None => None end
  | 2 :: t :: rest => match abi_width_of_tag t with Some w => Some (CFloat w, rest) | None => None end
  | 3 :: rest      => Some (COpaqueHandle, rest)
  | 4 :: sid :: rest => Some (CFnEntry sid, rest)
  | 5 :: rest      => Some (CBool, rest)
  | 6 :: rest      => Some (CVoid, rest)
  | 7 :: lid :: rest => Some (CStruct lid, rest)
  | _ => None
  end.

Definition encode_role (r : ParamRole) : list nat :=
  match r with
  | RByValue      => [0]
  | RByRef acc    => [1; access_tag acc]
  | RFixedConst v => [2; zigzag_encode v]
  end.

Definition decode_role (xs : list nat) : option (ParamRole * list nat) :=
  match xs with
  | 0 :: rest      => Some (RByValue, rest)
  | 1 :: t :: rest => match access_of_tag t with Some a => Some (RByRef a, rest) | None => None end
  | 2 :: n :: rest => Some (RFixedConst (zigzag_decode n), rest)
  | _ => None
  end.

Definition encode_nat_list (ns : list nat) : list nat :=
  length ns :: ns.

Fixpoint take_exact (k : nat) (xs : list nat) : option (list nat * list nat) :=
  match k with
  | 0 => Some (nil, xs)
  | S k' =>
      match xs with
      | nil => None
      | x :: rest =>
          match take_exact k' rest with
          | Some (ys, tail) => Some (x :: ys, tail)
          | None => None
          end
      end
  end.

Lemma take_exact_app :
  forall ns rest, take_exact (length ns) (ns ++ rest) = Some (ns, rest).
Proof.
  induction ns as [| x xs IH]; intros rest; simpl.
  - reflexivity.
  - rewrite IH. reflexivity.
Qed.

Definition encode_extent (e : ExtentRelation) : list nat :=
  match e with
  | EScalar           => [0]
  | ENulTerminated    => [1]
  | ECountedByParam k => [2; k]
  | ECompanionFn f os => 3 :: f :: encode_nat_list os
  end.

Definition decode_extent (xs : list nat) : option (ExtentRelation * list nat) :=
  match xs with
  | 0 :: rest      => Some (EScalar, rest)
  | 1 :: rest      => Some (ENulTerminated, rest)
  | 2 :: k :: rest => Some (ECountedByParam k, rest)
  | 3 :: f :: len :: rest =>
      match take_exact len rest with
      | Some (os, tail) => Some (ECompanionFn f os, tail)
      | None => None
      end
  | _ => None
  end.

Definition encode_nullability (n : Nullability) : list nat :=
  match n with
  | NNonNull    => [0]
  | NNullable h => [1; h]
  end.

Definition decode_nullability (xs : list nat) : option (Nullability * list nat) :=
  match xs with
  | 0 :: rest      => Some (NNonNull, rest)
  | 1 :: h :: rest => Some (NNullable h, rest)
  | _ => None
  end.

Definition encode_param (p : BoundaryParam) : list nat :=
  encode_carrier (bp_carrier p) ++
  encode_role (bp_role p) ++
  encode_extent (bp_extent p) ++
  encode_nullability (bp_nullability p).

Definition decode_param (xs : list nat) : option (BoundaryParam * list nat) :=
  match decode_carrier xs with
  | Some (c, r1) =>
      match decode_role r1 with
      | Some (ro, r2) =>
          match decode_extent r2 with
          | Some (ex, r3) =>
              match decode_nullability r3 with
              | Some (nu, r4) => Some (mkBoundaryParam c ro ex nu, r4)
              | None => None
              end
          | None => None
          end
      | None => None
      end
  | None => None
  end.

(** ** Theorem 4: BARE Boundary Parameter Wire Round-Trip Exactness *)

Theorem bare_boundary_roundtrip_exact :
  forall p rest, decode_param (encode_param p ++ rest) = Some (p, rest).
Proof.
  intros [c ro ex nu] rest.
  unfold encode_param, decode_param. simpl.
  rewrite <- !app_assoc.
  assert (Hc : decode_carrier (encode_carrier c ++ (encode_role ro ++ encode_extent ex ++ encode_nullability nu ++ rest))
               = Some (c, encode_role ro ++ encode_extent ex ++ encode_nullability nu ++ rest)).
  { destruct c; simpl; try destruct w; reflexivity. }
  rewrite Hc.
  assert (Hro : decode_role (encode_role ro ++ (encode_extent ex ++ encode_nullability nu ++ rest))
                = Some (ro, encode_extent ex ++ encode_nullability nu ++ rest)).
  { destruct ro; simpl.
    - reflexivity.
    - destruct acc; reflexivity.
    - rewrite zigzag_roundtrip. reflexivity. }
  rewrite Hro.
  assert (Hex : decode_extent (encode_extent ex ++ (encode_nullability nu ++ rest))
                = Some (ex, encode_nullability nu ++ rest)).
  { destruct ex; simpl; try reflexivity.
    rewrite take_exact_app. reflexivity. }
  rewrite Hex.
  destruct nu; simpl; reflexivity.
Qed.

(** ** 5. Opaque Handle Non-Arithmetic & Option Niche Bijection *)

Definition encode_niche (o : option Z) : Z :=
  match o with
  | None => 0%Z
  | Some h => h
  end.

Definition decode_niche (w : Z) : option Z :=
  if Z.eqb w 0%Z then None else Some w.

Definition valid_niche (o : option Z) : Prop :=
  match o with
  | None => True
  | Some h => h <> 0%Z
  end.

(** ** Theorem 5: Opaque Handle Safety & Option Niche Bijection *)

Theorem handle_opaque_and_niche_bijective :
  is_numeric_carrier COpaqueHandle = false /\
  (forall w, encode_niche (decode_niche w) = w) /\
  (forall o, valid_niche o -> decode_niche (encode_niche o) = o) /\
  (forall w, valid_niche (decode_niche w)).
Proof.
  repeat split.
  - intros w. unfold decode_niche, encode_niche.
    destruct (Z.eqb_spec w 0%Z) as [-> | Hnz]; reflexivity.
  - intros [h | ] Hv; unfold encode_niche, decode_niche in *; simpl in *.
    + destruct (Z.eqb_spec h 0%Z) as [Hz | Hnz]; [contradiction | reflexivity].
    + reflexivity.
  - intros w. unfold decode_niche, valid_niche.
    destruct (Z.eqb_spec w 0%Z) as [Hz | Hnz]; [exact I | exact Hnz].
Qed.

(** ** Theorem 6: Closed Callback Entry Discipline (CCS8420) *)

Definition check_entry_closed (env_size : nat) : bool :=
  env_size =? 0.

Theorem entry_callback_closed :
  forall env_size, check_entry_closed env_size = true <-> env_size = 0.
Proof.
  intros env_size. unfold check_entry_closed. apply Nat.eqb_eq.
Qed.

(** ** 6. Proved 4-State Borrowed-View & Owned-Handle Typestate Automata *)

(** Borrowed-view typestate states:
      0 = Unbound, 1 = Live, 2 = Invalidated, 3 = Error
    Actions:
      0 = Acquire, 1 = Read, 2 = Invalidate, 3 = OwnerRelease *)

Definition borrow_step (st act : nat) : nat :=
  match st, act with
  | 0, 0 => 1  (* Unbound --Acquire--> Live *)
  | 1, 1 => 1  (* Live --Read--> Live *)
  | 1, 2 => 2  (* Live --Invalidate--> Invalidated *)
  | 1, 3 => 2  (* Live --OwnerRelease--> Invalidated *)
  | 2, 2 => 2  (* Invalidated --Invalidate--> Invalidated *)
  | 2, 3 => 2  (* Invalidated --OwnerRelease--> Invalidated *)
  | 0, 2 => 0  (* Unbound --Invalidate--> Unbound *)
  | 0, 3 => 0  (* Unbound --OwnerRelease--> Unbound *)
  | _, _ => 3  (* Any Read while Unbound or Invalidated -> Error *)
  end.

Fixpoint run_borrow (st : nat) (acts : list nat) : nat :=
  match acts with
  | nil => st
  | a :: rest => run_borrow (borrow_step st a) rest
  end.

Lemma run_borrow_err_sticky :
  forall acts, run_borrow 3 acts = 3.
Proof.
  induction acts as [| a rest IH]; simpl; [reflexivity |].
  destruct a as [|[|[|[|a']]]]; simpl; apply IH.
Qed.

Lemma run_borrow_invalidated_no_read :
  forall acts,
    run_borrow 2 acts <> 3 ->
    ~ In 1 acts.
Proof.
  induction acts as [| a rest IH]; simpl; intros Hne Hin.
  - exact Hin.
  - destruct Hin as [-> | Hrest].
    + simpl in Hne. rewrite run_borrow_err_sticky in Hne. exact (Hne eq_refl).
    + destruct a as [|[|[|[|a']]]]; simpl in Hne;
      try (rewrite run_borrow_err_sticky in Hne; exact (Hne eq_refl));
      exact (IH Hne Hrest).
Qed.

Lemma run_borrow_app :
  forall a1 a2 st, run_borrow st (a1 ++ a2) = run_borrow (run_borrow st a1) a2.
Proof.
  induction a1 as [| a rest IH]; intros a2 st; simpl; [reflexivity | apply IH].
Qed.

(** ** Theorem 7: Borrowed View Never Used After Invalidation or Owner Release *)

Theorem borrowed_view_never_used_after_invalidation :
  forall pre inv post,
    (inv = 2 \/ inv = 3) ->
    run_borrow 1 (pre ++ inv :: post) <> 3 ->
    ~ In 1 post.
Proof.
  intros pre inv post Hinv Hne.
  rewrite run_borrow_app in Hne. simpl in Hne.
  remember (run_borrow 1 pre) as st1.
  destruct st1 as [|[|[|[|st']]]]; simpl in Hne.
  - (* Impossible: run_borrow from 1 can never return 0 *)
    exfalso. clear Hne Hinv inv post.
    assert (Hnever0 : forall s acts, s >= 1 -> run_borrow s acts >= 1).
    { intros s acts. revert s. induction acts as [| a rs IH]; intros s Hs; simpl; [lia |].
      apply IH. destruct s as [|[|[|[|s']]]]; try lia; destruct a as [|[|[|[|a']]]]; simpl; lia. }
    pose proof (Hnever0 1 pre ltac:(lia)) as Hge1. lia.
  - destruct Hinv as [-> | ->]; simpl in Hne; apply run_borrow_invalidated_no_read; exact Hne.
  - destruct Hinv as [-> | ->]; simpl in Hne; apply run_borrow_invalidated_no_read; exact Hne.
  - destruct Hinv as [-> | ->]; simpl in Hne; rewrite run_borrow_err_sticky in Hne; exfalso; exact (Hne eq_refl).
  - destruct Hinv as [-> | ->]; simpl in Hne; rewrite run_borrow_err_sticky in Hne; exfalso; exact (Hne eq_refl).
Qed.

(** Owned-handle typestate states:
      0 = Unacquired, 1 = Live, 2 = Retired, 3 = Error
    Actions:
      0 = AcquireSome, 1 = AcquireNone, 2 = Use, 3 = Release *)

Definition owned_step (st act : nat) : nat :=
  match st, act with
  | 0, 0 => 1  (* Unacquired --AcquireSome--> Live *)
  | 0, 1 => 2  (* Unacquired --AcquireNone--> Retired (nothing to free) *)
  | 1, 2 => 1  (* Live --Use--> Live *)
  | 1, 3 => 2  (* Live --Release--> Retired *)
  | _, _ => 3  (* Leak, double release, release on None, or use-after-free -> Error *)
  end.

Fixpoint run_owned (st : nat) (acts : list nat) : nat :=
  match acts with
  | nil => st
  | a :: rest => run_owned (owned_step st a) rest
  end.

Fixpoint count_releases (acts : list nat) : nat :=
  match acts with
  | nil => 0
  | a :: rest => (if a =? 3 then 1 else 0) + count_releases rest
  end.

Lemma run_owned_err_sticky :
  forall acts, run_owned 3 acts = 3.
Proof.
  induction acts as [| a rest IH]; simpl; [reflexivity |].
  destruct a as [|[|[|[|a']]]]; simpl; apply IH.
Qed.

Lemma run_owned_retired_no_more :
  forall acts, run_owned 2 acts = 2 -> acts = nil.
Proof.
  intros [| a rest] H; simpl in *; [reflexivity |].
  destruct a as [|[|[|[|a']]]]; simpl in H; rewrite run_owned_err_sticky in H; discriminate.
Qed.

Lemma run_owned_live_exact_one_release :
  forall acts, run_owned 1 acts = 2 -> count_releases acts = 1.
Proof.
  induction acts as [| a rest IH]; simpl; intros H.
  - discriminate.
  - destruct a as [|[|[|[|a']]]]; simpl in *.
    + rewrite run_owned_err_sticky in H. discriminate.
    + rewrite run_owned_err_sticky in H. discriminate.
    + apply IH. exact H.
    + apply run_owned_retired_no_more in H. subst. reflexivity.
    + rewrite run_owned_err_sticky in H. discriminate.
Qed.

(** ** Theorem 8: Owned Handle Released Exactly Once on Some, Zero Times on None *)

Theorem owned_handle_released_exactly_once :
  (forall rest, run_owned 0 (0 :: rest) = 2 -> count_releases (0 :: rest) = 1) /\
  (forall rest, run_owned 0 (1 :: rest) = 2 -> count_releases (1 :: rest) = 0).
Proof.
  split; intros rest H; simpl in *.
  - apply run_owned_live_exact_one_release. exact H.
  - apply run_owned_retired_no_more in H. subst. reflexivity.
Qed.

End FarscapeBoundary.
