(** * ClefSpec.EndToEnd.WorkspaceBridge: Cross-Layer End-to-End Composition Proofs

    Establishes formal, machine-checked inter-layer bridges connecting all five
    verification pillars of the Clef workspace:

      1. [ClefSpec.Parsing.*]        — Relational parsing, layout, incremental repair, SIMD lanes
      2. [ClefSpec.Arena.ClefArenaPlan] — 16-byte indexed arena, SIMD emission, 11 tiers
      3. [ClefSpec.Phg.PhgInvariants]   — PHG scopes, integrity, splice, SMT elision, fail-closed gate
      4. [ClefSpec.Semantics.AccessLattice] — Option 3 hypergraph-inferred 2-bit QF_BV access lattice
      5. [ClefSpec.Boundary.FarscapeBoundary] — 5-primitive C ABI & BAREWire boundary calculus

    Every bridge theorem is proved with zero axioms and verified modularly by
    [rocqchk -norec -o] via [build.ps1].
*)

From Stdlib Require Import Arith Bool List Lia ZArith.
Import ListNotations.

From ClefSpec.Parsing Require Import SimdLanes TierArena.
From ClefSpec.Arena Require Import ClefArenaPlan.
From ClefSpec.Phg Require Import PhgInvariants PhgStorageAndDelta SaturationInvariants EditorRevision.
From ClefSpec.Semantics Require Import AccessLattice.
From ClefSpec.Boundary Require Import FarscapeBoundary BareWireCodec.

Module WorkspaceBridge.

(* ============================================================================ *)
(* Bridge 1: Farscape Boundary AccessKind <-> Semantics 2-Bit AccessMask        *)
(* ============================================================================ *)

(** Embeds a Farscape [RByRef] boundary access contract into the normative 2-bit
    [QF_BV] coeffect lattice from [ClefSpec.Semantics.AccessLattice]. *)
Definition boundaryAccessToMask (a : FarscapeBoundary.AccessKind) : AccessMask :=
  match a with
  | FarscapeBoundary.AccReadOnly  => accReadOnly
  | FarscapeBoundary.AccWriteOnly => accWriteOnly
  | FarscapeBoundary.AccReadWrite => accReadWrite
  end.

Theorem boundary_access_embedding_injective :
  forall a1 a2,
    boundaryAccessToMask a1 = boundaryAccessToMask a2 -> a1 = a2.
Proof.
  intros [] [] H; simpl in H; try reflexivity; discriminate.
Qed.

Theorem boundary_access_embedding_nonempty :
  forall a, boundaryAccessToMask a <> accNeither.
Proof.
  intros [] H; discriminate.
Qed.

Theorem boundary_access_wire_preserves_mask :
  forall a,
    match FarscapeBoundary.access_of_tag (FarscapeBoundary.access_tag a) with
    | Some a' => boundaryAccessToMask a' = boundaryAccessToMask a
    | None => False
    end.
Proof.
  intros []; reflexivity.
Qed.

(** End-to-end wire + Option 3 narrowing + operational safety theorem:
    Encoding a [BoundaryParam] with [RByRef acc] onto the BAREWire boundary format
    and decoding it back recovers the exact [AccessMask]; if a Clef caller narrows
    [callerPerm] into that boundary contract via Option 3 [canConvert] and the
    foreign call's operation trace satisfies [traceDemand ops <= boundaryAccessToMask acc],
    then every operation in [ops] is safe under BOTH the boundary contract and the
    caller's original hypergraph permission, and any nested field projection under
    [AccReadOnly] blocks writes. *)
Theorem boundary_wire_narrow_and_ops_safe :
  forall c acc ex nu rest callerPerm ops,
    let p := FarscapeBoundary.mkBoundaryParam c (FarscapeBoundary.RByRef acc) ex nu in
    canConvert callerPerm (boundaryAccessToMask acc) = true ->
    accLe (traceDemand ops) (boundaryAccessToMask acc) = true ->
    FarscapeBoundary.decode_param (FarscapeBoundary.encode_param p ++ rest) = Some (p, rest) /\
    Forall (fun op => opSafe op (boundaryAccessToMask acc)) ops /\
    Forall (fun op => opSafe op callerPerm) ops /\
    (forall child,
      accLe (traceDemand [OpStore]) (projectPerm (boundaryAccessToMask FarscapeBoundary.AccReadOnly) child) = false).
Proof.
  intros c acc ex nu rest callerPerm ops p Hconv Hdem.
  split; [apply FarscapeBoundary.bare_boundary_roundtrip_exact |].
  split; [apply hypergraph_access_sound; exact Hdem |].
  split.
  - apply hypergraph_access_sound.
    eapply convert_preserves_safety; [exact Hconv | exact Hdem].
  - intros child.
    exact (readonly_projection_store_rejected child).
Qed.

(* ============================================================================ *)
(* Bridge 2: PHG Staged Discharge & SMT Elision Applied to AccessLattice        *)
(* ============================================================================ *)

(** An access obligation pairs an operation trace on a PHG edge with the
    permitted 2-bit [AccessMask] at that binding or forwarding site. *)
Record AccessObligation : Type := mkAccessObligation {
  ao_ops  : list OpKind;
  ao_perm : AccessMask
}.

Definition access_ob_holds (_ : unit) (ob : AccessObligation) : Prop :=
  Forall (fun op => opSafe op (ao_perm ob)) (ao_ops ob).

Definition access_prems_hold (s : unit) (prems : list AccessObligation) : Prop :=
  Forall (access_ob_holds s) prems.

(** Tier-1 fast-path syntactic lattice checker:
    - If [accLe (traceDemand ops) perm = true], discharges immediately as [VProved].
    - Otherwise delegates to Tier-2 (returns [VUnknown]) so a relational or
      SMT solver can refine path-sensitive premises. *)
Definition tier1_access_stage (_ : list AccessObligation) (ob : AccessObligation)
  : PhgInvariants.DischargeVerdict :=
  if accLe (traceDemand (ao_ops ob)) (ao_perm ob) then PhgInvariants.VProved
  else PhgInvariants.VUnknown.

Lemma tier1_access_stage_sound :
  PhgInvariants.stage_sound access_prems_hold access_ob_holds tier1_access_stage.
Proof.
  intros prems ob. unfold tier1_access_stage.
  destruct (accLe (traceDemand (ao_ops ob)) (ao_perm ob)) eqn:Hle.
  - split; intros Hv s _.
    + unfold access_ob_holds. apply hypergraph_access_sound. exact Hle.
    + discriminate.
  - split; intros Hv; discriminate.
Qed.

(** Composing Tier-1 lattice checking with ANY sound Tier-2 solver via
    [PhgInvariants.staged_discharge_and_exact_reuse_sound] and eliding runtime
    guards via [PhgInvariants.smt_elision_sound] guarantees:
      1. The cascaded discharge stage is sound and reusable across sites/widths.
      2. Whenever Tier-1 proves [accLe (traceDemand ops) perm = true], eliding
         the runtime access guard is observationally identical to executing the
         guarded check for every runtime state, AND every operation in [ops]
         is operationally safe. *)
Theorem phg_staged_access_discharge_elides_guard :
  forall (Site Width Env Res : Type)
         (tier2 : list AccessObligation -> AccessObligation -> PhgInvariants.DischargeVerdict)
         (run : Env -> Res),
    PhgInvariants.stage_sound access_prems_hold access_ob_holds tier2 ->
    PhgInvariants.stage_sound access_prems_hold access_ob_holds
      (PhgInvariants.cascade_stage tier1_access_stage tier2) /\
    (forall (ops : list OpKind) (perm : AccessMask),
      tier1_access_stage [] (mkAccessObligation ops perm) = PhgInvariants.VProved ->
      Forall (fun op => opSafe op perm) ops /\
      forall e : Env,
        PhgInvariants.exec_elided run e =
        PhgInvariants.exec_guarded (fun _ => accLe (traceDemand ops) perm) run e).
Proof.
  intros Site Width Env Res tier2 run H2.
  destruct (PhgInvariants.staged_discharge_and_exact_reuse_sound
              unit AccessObligation Site Width
              access_prems_hold access_ob_holds
              tier1_access_stage tier2
              tier1_access_stage_sound H2) as [Hcas _].
  split; [exact Hcas |].
  intros ops perm Hpr.
  unfold tier1_access_stage in Hpr. simpl in Hpr.
  destruct (accLe (traceDemand ops) perm) eqn:Hle; [| discriminate].
  split.
  - apply hypergraph_access_sound. exact Hle.
  - intro e.
    apply (PhgInvariants.smt_elision_sound Env Res (fun _ => true) run).
    intros [_ Hfalse]. discriminate.
Qed.

(* ============================================================================ *)
(* Bridge 3: PHG Option<CHandle> Niche <-> Farscape OpaqueHandle Congruence     *)
(* ============================================================================ *)

(** Proves that the PHG lowering model ([PhgInvariants.encode_opt_handle],
    [decode_opt_handle], [valid_opt_handle]) and the Farscape boundary model
    ([FarscapeBoundary.encode_niche], [decode_niche], [valid_niche]) agree
    identically on every machine word and option handle, while [COpaqueHandle]
    remains strictly non-numeric. *)
Theorem phg_farscape_handle_niche_congruent :
  FarscapeBoundary.is_numeric_carrier FarscapeBoundary.COpaqueHandle = false /\
  (forall o, PhgInvariants.encode_opt_handle o = FarscapeBoundary.encode_niche o) /\
  (forall w, PhgInvariants.decode_opt_handle w = FarscapeBoundary.decode_niche w) /\
  (forall o, PhgInvariants.valid_opt_handle o <-> FarscapeBoundary.valid_niche o) /\
  (forall w, PhgInvariants.encode_opt_handle (FarscapeBoundary.decode_niche w) = w) /\
  (forall o, FarscapeBoundary.valid_niche o ->
     FarscapeBoundary.decode_niche (PhgInvariants.encode_opt_handle o) = o).
Proof.
  destruct PhgInvariants.option_chandle_null_niche_bijection as [Hpe [Hpd Hpv]].
  destruct FarscapeBoundary.handle_opaque_and_niche_bijective as [Hnon [Hfe [Hfd Hfv]]].
  split; [exact Hnon |].
  split; [intros [h |]; reflexivity |].
  split; [intros w; reflexivity |].
  split; [intros [h |]; simpl; tauto |].
  split; [intros w; exact (Hpe w) |].
  intros o Ho. exact (Hpd o Ho).
Qed.

(* ============================================================================ *)
(* Bridge 4: Farscape BoundaryParam -> PHG AbiParamPass ABI Lowering            *)
(* ============================================================================ *)

(** Bitwidth of a concrete non-void Farscape C ABI carrier given platform word
    size [ptr_bits] and struct layout bitwidth lookup [struct_bits]. *)
Definition carrier_bits (ptr_bits : nat) (struct_bits : nat -> nat) (c : FarscapeBoundary.AbiCarrier) : nat :=
  match c with
  | FarscapeBoundary.CSint w       => FarscapeBoundary.abi_width_bits w
  | FarscapeBoundary.CUint w       => FarscapeBoundary.abi_width_bits w
  | FarscapeBoundary.CFloat w      => FarscapeBoundary.abi_width_bits w
  | FarscapeBoundary.COpaqueHandle => ptr_bits
  | FarscapeBoundary.CFnEntry _    => ptr_bits
  | FarscapeBoundary.CBool         => 8
  | FarscapeBoundary.CVoid         => 0
  | FarscapeBoundary.CStruct lid   => struct_bits lid
  end.

Definition lower_boundary_param
    (ptr_bits : nat) (struct_bits : nat -> nat) (p : FarscapeBoundary.BoundaryParam)
  : PhgInvariants.AbiParamPass :=
  let b :=
    match FarscapeBoundary.bp_role p with
    | FarscapeBoundary.RByRef _ => ptr_bits
    | _ => carrier_bits ptr_bits struct_bits (FarscapeBoundary.bp_carrier p)
    end in
  match FarscapeBoundary.bp_role p with
  | FarscapeBoundary.RFixedConst _ => PhgInvariants.PassFixedSentinel b
  | FarscapeBoundary.RByValue      => PhgInvariants.PassClef b
  | FarscapeBoundary.RByRef _      => PhgInvariants.PassClef b
  end.

Definition param_non_void_by_val (p : FarscapeBoundary.BoundaryParam) : Prop :=
  match FarscapeBoundary.bp_role p with
  | FarscapeBoundary.RByRef _ => True
  | _ => FarscapeBoundary.bp_carrier p <> FarscapeBoundary.CVoid
  end.

Lemma lower_boundary_param_pos_bits :
  forall ptr_bits struct_bits p,
    ptr_bits > 0 ->
    (forall lid, struct_bits lid > 0) ->
    param_non_void_by_val p ->
    PhgInvariants.param_bits (lower_boundary_param ptr_bits struct_bits p) > 0.
Proof.
  intros ptr_bits struct_bits [c ro ex nu] Hptr Hsb Hnv.
  unfold lower_boundary_param, param_non_void_by_val in *; simpl in *.
  destruct FarscapeBoundary.abi_width_valid_canonical as [Hwb _].
  destruct ro; simpl;
    try exact Hptr;
    destruct c; simpl;
      try (destruct (Hwb w) as [Hpos _]; exact Hpos);
      try exact Hptr;
      try lia;
      try (exfalso; exact (Hnv eq_refl));
      apply Hsb.
Qed.

(** Lowering any non-void Farscape boundary parameter list to PHG extern
    descriptors preserves exact C ABI arity and guarantees strictly positive
    widths on every parameter (proving CCS8207 zero-width impossibility). *)
Theorem farscape_to_phg_extern_abi_correspondence :
  forall ptr_bits struct_bits ps,
    ptr_bits > 0 ->
    (forall lid, struct_bits lid > 0) ->
    Forall param_non_void_by_val ps ->
    let lowered := map (lower_boundary_param ptr_bits struct_bits) ps in
    PhgInvariants.count_clef_params lowered + PhgInvariants.count_fixed_params lowered = length ps /\
    PhgInvariants.widths_valid lowered /\
    (forall ap, In ap lowered -> PhgInvariants.param_bits ap > 0).
Proof.
  intros ptr_bits struct_bits ps Hptr Hsb Hnv lowered.
  destruct (PhgInvariants.extern_descriptor_abi_correspondence lowered) as [Harity Hwimp].
  assert (Hwv : PhgInvariants.widths_valid lowered).
  { unfold PhgInvariants.widths_valid, lowered.
    rewrite Forall_map.
    eapply Forall_impl; [| exact Hnv].
    intros p Hp. exact (lower_boundary_param_pos_bits ptr_bits struct_bits p Hptr Hsb Hp). }
  split; [rewrite Harity; unfold lowered; apply length_map |].
  split; [exact Hwv |].
  exact (Hwimp Hwv).
Qed.

(* ============================================================================ *)
(* Bridge 5: Access/Conversion Violation -> PHG Fail-Closed Witnessing Gate     *)
(* ============================================================================ *)

Inductive AccessDiagnostic : Type :=
| DiagIllegalConversion (fromPerm toPerm : AccessMask)
| DiagAccessViolation (ops : list OpKind) (perm : AccessMask).

Record CheckedSite : Type := mkCheckedSite {
  cs_caller_perm : AccessMask;
  cs_target_perm : AccessMask;
  cs_ops         : list OpKind
}.

Definition lower_checked_site (s : CheckedSite) : PhgInvariants.EmitOutcome unit AccessDiagnostic :=
  if canConvert (cs_caller_perm s) (cs_target_perm s) then
    if accLe (traceDemand (cs_ops s)) (cs_target_perm s) then
      PhgInvariants.EmitLowered tt
    else
      PhgInvariants.EmitUnsupported (DiagAccessViolation (cs_ops s) (cs_target_perm s))
  else
    PhgInvariants.EmitUnsupported (DiagIllegalConversion (cs_caller_perm s) (cs_target_perm s)).

(** If ANY reachable site in a compilation unit either attempts an illegal
    Option 3 permission widening ([canConvert = false]) OR performs an
    operation violating its permitted 2-bit access mask ([accLe = false]),
    the PHG fail-closed witnessing gate rejects the entire unit ([None]). *)
Theorem access_violation_triggers_fail_closed_gate :
  forall sites s,
    In s sites ->
    (canConvert (cs_caller_perm s) (cs_target_perm s) = false \/
     accLe (traceDemand (cs_ops s)) (cs_target_perm s) = false) ->
    PhgInvariants.witness_gate (map lower_checked_site sites) = None.
Proof.
  intros sites s Hin [HbadConv | HbadAcc].
  - eapply PhgInvariants.fail_closed_refuses_unlowered with
      (d := DiagIllegalConversion (cs_caller_perm s) (cs_target_perm s)).
    apply in_map_iff. exists s. split; [| exact Hin].
    unfold lower_checked_site. rewrite HbadConv. reflexivity.
  - destruct (canConvert (cs_caller_perm s) (cs_target_perm s)) eqn:Hc.
    + eapply PhgInvariants.fail_closed_refuses_unlowered with
        (d := DiagAccessViolation (cs_ops s) (cs_target_perm s)).
      apply in_map_iff. exists s. split; [| exact Hin].
      unfold lower_checked_site. rewrite Hc, HbadAcc. reflexivity.
    + eapply PhgInvariants.fail_closed_refuses_unlowered with
        (d := DiagIllegalConversion (cs_caller_perm s) (cs_target_perm s)).
      apply in_map_iff. exists s. split; [| exact Hin].
      unfold lower_checked_site. rewrite Hc. reflexivity.
Qed.

(* ============================================================================ *)
(* Bridge 6: Unified 5-Layer Workspace End-to-End Contract                      *)
(* ============================================================================ *)

(** Single top-level composition theorem tying together all five layers of the
    Clef workspace proof suite:
      - Layer 1 (Parsing / SIMD): [SimdLanes.loop8_scalar]
      - Layer 2 (Arena):          [ClefArenaPlan.emit_nary_preserves_wf]
      - Layer 3 (PHG):            [PhgInvariants.reverse_postorder_scope_exact]
      - Layer 4 (Semantics):      [AccessLattice.hypergraph_access_sound] + [convert_preserves_safety]
      - Layer 5 (Boundary):       [FarscapeBoundary.borrowed_view_never_used_after_invalidation]
                                  + [owned_handle_released_exactly_once]
                                  + [entry_callback_closed] *)
Theorem workspace_five_layer_e2e_sound :
  (forall pairs base, SimdLanes.loop8 base pairs = SimdLanes.scalar base pairs) /\
  (forall g hdr tok children,
    ClefArenaPlan.arena_wf g ->
    Forall (fun c => c < length (ClefArenaPlan.ga_nodes g)) children ->
    let g' := ClefArenaPlan.emit_nary g hdr tok children in
    ClefArenaPlan.arena_wf g' /\
    Forall (fun e =>
      PhgInvariants.e_target e < length (ClefArenaPlan.ga_nodes g') /\
      PhgInvariants.e_source e < PhgInvariants.e_target e /\
      PhgInvariants.e_source e < length (ClefArenaPlan.ga_nodes g'))
      (PhgInvariants.project_edges g')) /\
  (forall n is_scope parent init_tbl,
    PhgInvariants.parent_postorder n parent ->
    forall i, i < n ->
      PhgInvariants.scan_down n is_scope parent init_tbl i =
      PhgInvariants.spec_scope n is_scope parent i) /\
  (forall ops fromPerm toPerm,
    canConvert fromPerm toPerm = true ->
    accLe (traceDemand ops) toPerm = true ->
    Forall (fun op => opSafe op fromPerm) ops) /\
  (forall pre inv post,
    (inv = 2 \/ inv = 3) ->
    FarscapeBoundary.run_borrow 1 (pre ++ inv :: post) <> 3 ->
    ~ In 1 post) /\
  ((forall rest, FarscapeBoundary.run_owned 0 (0 :: rest) = 2 -> FarscapeBoundary.count_releases (0 :: rest) = 1) /\
   (forall rest, FarscapeBoundary.run_owned 0 (1 :: rest) = 2 -> FarscapeBoundary.count_releases (1 :: rest) = 0)) /\
  (forall env_size, FarscapeBoundary.check_entry_closed env_size = true <-> env_size = 0).
Proof.
  split; [intros pairs base; exact (SimdLanes.loop8_scalar pairs base) |].
  split; [intros g hdr tok children Hwf Hch g';
          pose proof (proj1 (ClefArenaPlan.emit_nary_preserves_wf g hdr tok children Hwf Hch)) as Hwf';
          split; [exact Hwf' | exact (PhgInvariants.phg_integrity_exact g' Hwf')] |].
  split; [exact PhgInvariants.reverse_postorder_scope_exact |].
  split; [intros ops fromPerm toPerm Hconv Hdem;
          apply hypergraph_access_sound;
          eapply convert_preserves_safety; [exact Hconv | exact Hdem] |].
  split; [exact FarscapeBoundary.borrowed_view_never_used_after_invalidation |].
  split; [exact FarscapeBoundary.owned_handle_released_exactly_once |].
  exact FarscapeBoundary.entry_callback_closed.
Qed.

(* ============================================================================ *)
(* Bridge 7: Storage/Delta + Saturation S4/S5 + BAREWire Zero-Copy View Bridge  *)
(* ============================================================================ *)

(** Composes CSR prefix-sum partitioning, FPHGIDX1 8-byte SoA framing,
    declaration-island scope delta reconstruction, S4 carrier width-bounds
    guard elision, S5 non-dangling escape placement, BAREWire ULEB128/ZigZag/
    frame wire round-trips, and ReadOnly zero-copy [MemView] sub-slicing. *)
Theorem storage_saturation_and_barewire_e2e_sound :
  (forall degs,
    nth 0 (PhgStorageAndDelta.csr_offsets degs) 0 = 0 /\
    nth (length degs) (PhgStorageAndDelta.csr_offsets degs) 0 = PhgStorageAndDelta.list_sum degs) /\
  (forall n e s,
    PhgStorageAndDelta.fphg_required_bytes n e s mod 8 = 0 /\
    PhgStorageAndDelta.fphg_off_srcs n e s + s * 4 <= PhgStorageAndDelta.fphg_required_bytes n e s) /\
  (forall old_s new_s,
    PhgStorageAndDelta.apply_island_delta old_s (PhgStorageAndDelta.diff_islands old_s new_s) = new_s) /\
  (forall e,
    SaturationInvariants.escape_rank e >= 2 ->
    SaturationInvariants.is_frame_ephemeral (SaturationInvariants.placement_for_escape e) = false) /\
  (forall z rest,
    BareWireCodec.decode_sleb_zigzag (BareWireCodec.encode_sleb_zigzag z ++ rest) = Some (z, rest)) /\
  (forall payload rest,
    BareWireCodec.decode_frame (BareWireCodec.encode_frame payload ++ rest) = Some (payload, rest)) /\
  (forall backing v rel_off sub_len child_perm v',
    BareWireCodec.view_wf backing v ->
    BareWireCodec.mv_perm v = accReadOnly ->
    BareWireCodec.subslice_view v rel_off sub_len child_perm = Some v' ->
    BareWireCodec.view_wf backing v' /\
    accLe (traceDemand [OpStore]) (BareWireCodec.mv_perm v') = false).
Proof.
  split.
  - intros degs.
    destruct (PhgStorageAndDelta.csr_prefix_sum_exact degs) as [_ [H0 [Hlast _]]].
    split; [exact H0 | exact Hlast].
  - split.
    + intros n e s.
      destruct (PhgStorageAndDelta.fphgidx1_layout_aligned_and_disjoint n e s)
        as [_ [_ [_ [_ [_ [Hmod [_ [_ [_ [_ Hfit]]]]]]]]]].
      split; [exact Hmod | exact Hfit].
    + split; [exact PhgStorageAndDelta.scope_delta_reconstructs_new_stamps |].
      split; [exact (proj2 SaturationInvariants.escape_placement_sound) |].
      split; [exact BareWireCodec.sleb_zigzag_byte_roundtrip |].
      split; [exact BareWireCodec.bare_frame_roundtrip_exact |].
      intros backing v rel_off sub_len child_perm v' Hwf Hro Hsub.
      destruct (BareWireCodec.view_subslice_bounds_and_perm_safe backing v rel_off sub_len child_perm v' Hwf Hsub)
        as [Hwf' [_ [_ [_ Hnostore]]]].
      split; [exact Hwf' | exact (Hnostore Hro)].
Qed.

(* ============================================================================ *)
(* Bridge 8: Design-Time Editor Revision & Single-Authority Proof-View Bridge   *)
(* ============================================================================ *)

(** Connects [EditorRevision] snapshot invalidation and single-authority proof
    classification directly to [PhgInvariants.DischargeVerdict]:
      1. After any edit, stale queries return [QContentModified] (-32801) and
         superseded commits cannot overwrite the editor state.
      2. A design-time proof status displays [DispProved] iff CCS discharged
         [VProved] at [PhaseSource] (vacuous/pending/undecided never promote). *)
Theorem editor_revision_and_proof_view_sound :
  (forall (Snap A : Type) (proj : Snap -> A) (st : EditorRevision.EditorState Snap),
    EditorRevision.serve_query (EditorRevision.es_gen st) proj (EditorRevision.on_edit st) =
      EditorRevision.QContentModified /\
    forall snap,
      EditorRevision.commit_check (EditorRevision.es_gen st) snap (EditorRevision.on_edit st) =
        (false, EditorRevision.on_edit st)) /\
  (forall v,
    EditorRevision.classify_verdict v = EditorRevision.DispProved <->
    EditorRevision.to_discharge_verdict v = PhgInvariants.VProved) /\
  (forall v,
    EditorRevision.pvs_phase (EditorRevision.project_source_status v) = EditorRevision.PhaseSource).
Proof.
  destruct EditorRevision.editor_proof_verdict_sound as [_ [Hpr [_ Hph]]].
  split.
  - intros Snap A proj st. split.
    + exact (proj1 (EditorRevision.edit_invalidates_old_and_new_queries Snap A proj st)).
    + intros snap. apply EditorRevision.superseded_commit_rejected.
      unfold EditorRevision.on_edit. simpl. lia.
  - split; [exact Hpr |].
    intros v. exact (proj1 (Hph v)).
Qed.

End WorkspaceBridge.
