(** * ClefSpec.SpecAudit: Global Clef Workspace Proof Root & Zero-Axiom Audit Hub

    Imports every top-level verification pillar of the Clef workspace plus the
    cross-layer [WorkspaceBridge] end-to-end composition theorems. Verified with
    [rocqchk -norec -o] via [build.ps1 proofs verify] (strict 0-axiom gate).
*)

From Stdlib Require Import List ZArith.
Import ListNotations.

(* Layer 1: Relational Parsing, Layout, Incremental Repair, Clef Grammar & SIMD *)
From ClefSpec.Parsing Require Import
  VerifiedFiles ClefTree LiteralPayload
  BindingActions LocatedBinding InfixActions
  PrefixFrontier FilteredEdit RecoveryRules
  NestedExpressions OutputBounds SelectedTree PrecedenceChoice
  BindingDiagnostics TriviaEdit GuardedJoin
  BlockLayout LayoutChartEdit RawLayout RawLayoutChart
  MultilineBinding LocalBindings BindingArena SelectedScopes
  ReductionTree SelectedActions ActionYield BindingPlan
  PlanGrammar ParallelDecision PackedRows
  ChainArena TierArena GroupArena NameIndex DirectBinding
  SimdLanes ApplicationArena FSharpChain.

(* Layer 2: Compact 16-Byte Indexed Arena Plan *)
From ClefSpec.Arena Require Import ClefArenaPlan.

(* Layer 3: Program HyperGraph (PHG), Storage/CSR/FPHGIDX1/Delta, Saturation, Obligation Elision & Editor Revision Meta-Theory *)
From ClefSpec.Phg Require Import PhgInvariants PhgStorageAndDelta SaturationInvariants ObligationElisionSoundness EditorRevision.

(* Layer 4: Normative Language Semantics *)
From ClefSpec.Semantics Require Import AccessLattice NumericWidthInference GradeDiscipline MemoryRegions RanvierReactivePlan AtomicAndDcont Phase4Substrates Phase5InteractiveAndConcurrency FractionalPermissions NegativeAndFractionalTypes ErasableContracts ContiguousViewPatterns ClosedSetTypeConstraints Prospero Split32Seqlock.

(* Layer 5: Farscape v2 C ABI & BAREWire Codec / Zero-Copy View Calculus *)
From ClefSpec.Boundary Require Import FarscapeBoundary BareWireCodec.

(* Cross-Layer End-to-End Composition Bridges *)
From ClefSpec.EndToEnd Require Import WorkspaceBridge.

(** Consolidated workspace sanity check verifying cross-layer end-to-end
    accessibility of every major proof pillar in one closed theorem. *)
Theorem clef_workspace_global_audit_closed :
  (forall ops perm,
    accLe (traceDemand ops) perm = true ->
    Forall (fun op => opSafe op perm) ops) /\
  (forall child,
    accLe (traceDemand [OpStore]) (projectPerm accReadOnly child) = false) /\
  (forall a1 a2,
    WorkspaceBridge.boundaryAccessToMask a1 = WorkspaceBridge.boundaryAccessToMask a2 -> a1 = a2) /\
  (forall sites s,
    In s sites ->
    (canConvert (WorkspaceBridge.cs_caller_perm s) (WorkspaceBridge.cs_target_perm s) = false \/
     accLe (traceDemand (WorkspaceBridge.cs_ops s)) (WorkspaceBridge.cs_target_perm s) = false) ->
    PhgInvariants.witness_gate (map WorkspaceBridge.lower_checked_site sites) = None) /\
  (forall env_size,
    FarscapeBoundary.check_entry_closed env_size = true <-> env_size = 0).
Proof.
  split; [exact hypergraph_access_sound |].
  split; [exact readonly_projection_store_rejected |].
  split; [exact WorkspaceBridge.boundary_access_embedding_injective |].
  split; [exact WorkspaceBridge.access_violation_triggers_fail_closed_gate |].
  exact FarscapeBoundary.entry_callback_closed.
Qed.

(** Concrete non-vacuity witness theorem: proves both inhabited passing AND
    concrete rejected/failing witnesses across all workspace proof pillars so
    no universally quantified theorem in [SpecAudit] can hold vacuously. *)
Theorem clef_workspace_non_vacuity_witnesses :
  (* 1. AccessLattice: positive vs rejected demand and widening *)
  (accLe (traceDemand [OpLoad]) accReadOnly = true /\
   accLe (traceDemand [OpStore]) accReadOnly = false /\
   canConvert accReadWrite accReadOnly = true /\
   canConvert accReadOnly accReadWrite = false /\
   accLe (traceDemand [OpForward; OpStore]) accWriteOnly = true /\
   accLe (traceDemand [OpForward; OpLoad]) accWriteOnly = false) /\
  (* 2. WorkspaceBridge + PHG fail-closed witness gate: valid vs rejected sites *)
  (PhgInvariants.witness_gate
     (map WorkspaceBridge.lower_checked_site
       [WorkspaceBridge.mkCheckedSite accReadWrite accReadOnly [OpLoad]]) =
     Some [PhgInvariants.EmitLowered tt] /\
   PhgInvariants.witness_gate
     (map WorkspaceBridge.lower_checked_site
       [WorkspaceBridge.mkCheckedSite accReadOnly accReadWrite [OpLoad]]) = None /\
   PhgInvariants.witness_gate
     (map WorkspaceBridge.lower_checked_site
       [WorkspaceBridge.mkCheckedSite accReadWrite accReadOnly [OpStore]]) = None) /\
  (* 3. FarscapeBoundary: round-trip, closed callback, owned & borrowed typestates *)
  ((let p := FarscapeBoundary.mkBoundaryParam
               (FarscapeBoundary.CSint FarscapeBoundary.W32)
               (FarscapeBoundary.RByRef FarscapeBoundary.AccReadOnly)
               FarscapeBoundary.EScalar
               FarscapeBoundary.NNonNull in
    FarscapeBoundary.decode_param (FarscapeBoundary.encode_param p) = Some (p, [])) /\
   FarscapeBoundary.check_entry_closed 0 = true /\
   FarscapeBoundary.check_entry_closed 8 = false /\
   FarscapeBoundary.run_owned 0 [0; 2; 3] = 2 /\
   FarscapeBoundary.run_owned 0 [0; 2; 3; 3] = 3 /\
   FarscapeBoundary.run_borrow 1 [1; 2] = 2 /\
   FarscapeBoundary.run_borrow 1 [1; 2; 1] = 3) /\
  (* 4. PhgStorageAndDelta: CSR offsets, 8-byte alignment, scope delta diff/apply *)
  (PhgStorageAndDelta.csr_offsets [2; 0; 3] = [0; 2; 2; 5] /\
   PhgStorageAndDelta.fphg_required_bytes 3 4 2 mod 8 = 0 /\
   PhgStorageAndDelta.diff_islands [10; 20; 30] [10; 99] =
     [PhgStorageAndDelta.DRetain; PhgStorageAndDelta.DReplace 99; PhgStorageAndDelta.DRetire] /\
   PhgStorageAndDelta.apply_island_delta [10; 20; 30]
     (PhgStorageAndDelta.diff_islands [10; 20; 30] [10; 99]) = [10; 99]) /\
  (* 5. SaturationInvariants: S4 interval bounds & S5 escape placement *)
  (SaturationInvariants.iv_add
     (SaturationInvariants.mkInterval 0 10)
     (SaturationInvariants.mkInterval 1 5) = SaturationInvariants.mkInterval 1 15 /\
   SaturationInvariants.iv_subset_b
     (SaturationInvariants.mkInterval 0 100)
     (SaturationInvariants.carrier_range false FarscapeBoundary.W8) = true /\
   SaturationInvariants.iv_subset_b
     (SaturationInvariants.mkInterval 0 300)
     (SaturationInvariants.carrier_range false FarscapeBoundary.W8) = false /\
   SaturationInvariants.is_frame_ephemeral
     (SaturationInvariants.placement_for_escape SaturationInvariants.EscLocal) = true /\
   SaturationInvariants.is_frame_ephemeral
     (SaturationInvariants.placement_for_escape SaturationInvariants.EscCallee) = false) /\
  (* 6. BareWireCodec: ZigZag round-trip, deep-ReadOnly subslice & OOB rejection *)
  (BareWireCodec.decode_sleb_zigzag (BareWireCodec.encode_sleb_zigzag (-42)%Z) = Some ((-42)%Z, []) /\
   BareWireCodec.subslice_view
     (BareWireCodec.mkMemView 4 16 accReadOnly) 2 8 accReadWrite =
     Some (BareWireCodec.mkMemView 6 8 accReadOnly) /\
   BareWireCodec.subslice_view
     (BareWireCodec.mkMemView 4 16 accReadOnly) 12 8 accReadOnly = None) /\
  (* 7. EditorRevision: stale query -32801, valid commit, vacuous non-promotion *)
  (EditorRevision.serve_query 0 (fun x : nat => x)
     (EditorRevision.on_edit (EditorRevision.mkEditorState 0 (Some (0, 42)))) =
     EditorRevision.QContentModified /\
   EditorRevision.serve_query 1 (fun x : nat => x)
     (snd (EditorRevision.commit_check 1 99
       (EditorRevision.on_edit (EditorRevision.mkEditorState 0 (Some (0, 42)))))) =
     EditorRevision.QOk 99 /\
   EditorRevision.classify_verdict EditorRevision.CcsVacuousPremises = EditorRevision.DispVacuous /\
   EditorRevision.classify_verdict EditorRevision.CcsProved = EditorRevision.DispProved) /\
  (* 8. ObligationElisionSoundness: Option A front-end sat trapping, non-vacuous promotion, signed/unsigned RangeBounds, site-mask non-aliasing *)
  (ObligationElisionSoundness.classify_verdict ObligationElisionSoundness.OKDivisorNonZero ObligationElisionSoundness.VUnsat = ObligationElisionSoundness.ActElideGuard /\
   ObligationElisionSoundness.classify_verdict ObligationElisionSoundness.OKDivisorNonZero ObligationElisionSoundness.VSat = ObligationElisionSoundness.ActTrapFrontend /\
   ObligationElisionSoundness.classify_verdict ObligationElisionSoundness.OKDivisorNonZero ObligationElisionSoundness.VUnknown = ObligationElisionSoundness.ActRetainGuard /\
   ObligationElisionSoundness.classify_verdict ObligationElisionSoundness.OKRealRangeBounds ObligationElisionSoundness.VSat = ObligationElisionSoundness.ActTrapFrontend /\
   ObligationElisionSoundness.classify_verdict ObligationElisionSoundness.OKMatchExhaustive ObligationElisionSoundness.VSat = ObligationElisionSoundness.ActRetainGuard /\
   ObligationElisionSoundness.promote_to_elided ObligationElisionSoundness.OKDivisorNonZero ObligationElisionSoundness.VUnsat = true /\
   ObligationElisionSoundness.promote_to_elided ObligationElisionSoundness.OKMatchExhaustive ObligationElisionSoundness.VUnsat = false /\
   ObligationElisionSoundness.promote_to_elided ObligationElisionSoundness.OKRegionLifetime ObligationElisionSoundness.VUnsat = false /\
   ObligationElisionSoundness.range_fits_b 0 200 8 false = true /\
   ObligationElisionSoundness.range_fits_b 0 200 8 true = false /\
   ObligationElisionSoundness.range_fits_b (-100) 100 8 true = true /\
   ObligationElisionSoundness.is_site_kind_discharged
     (ObligationElisionSoundness.record_site_discharged
        ObligationElisionSoundness.empty_site_masks 7 ObligationElisionSoundness.OKDivisorNonZero ObligationElisionSoundness.VUnsat)
     7 ObligationElisionSoundness.OKDivisorNonZero = true /\
   ObligationElisionSoundness.is_site_kind_discharged
     (ObligationElisionSoundness.record_site_discharged
        ObligationElisionSoundness.empty_site_masks 7 ObligationElisionSoundness.OKDivisorNonZero ObligationElisionSoundness.VUnsat)
     7 ObligationElisionSoundness.OKArrayIndexBounds = false /\
   ObligationElisionSoundness.check_source_surface ObligationElisionSoundness.SFWidthNamedType = ObligationElisionSoundness.RejectWidthType /\
   ObligationElisionSoundness.check_source_surface ObligationElisionSoundness.SFWidthSuffix = ObligationElisionSoundness.RejectWidthSuffix /\
   ObligationElisionSoundness.check_source_surface ObligationElisionSoundness.SFRetiredPtr = ObligationElisionSoundness.RejectRetiredPtr /\
   ObligationElisionSoundness.check_source_surface ObligationElisionSoundness.SFInt = ObligationElisionSoundness.AdmitOk /\
   Z.ltb (ObligationElisionSoundness.u64_view (-5)) (ObligationElisionSoundness.u64_view 0) = false) /\
  (* 9. NumericWidthInference: strict narrowing, intermediate capacity, octet i8 array, real selection & CCS8012 *)
  (NumericWidthInference.select_native_carrier (NumericWidthInference.mkIv 0 255) = (NumericWidthInference.CW8, false) /\
   NumericWidthInference.select_native_carrier (NumericWidthInference.mkIv (-128) 127) = (NumericWidthInference.CW8, true) /\
   NumericWidthInference.select_native_carrier
     (NumericWidthInference.iv_add (NumericWidthInference.mkIv 0 255) (NumericWidthInference.mkIv 0 255)) =
     (NumericWidthInference.CW16, false) /\
   NumericWidthInference.select_array_elem_carrier (NumericWidthInference.mkIv 0 255) = (NumericWidthInference.CW8, false) /\
   NumericWidthInference.select_real_format NumericWidthInference.PolNativeOnly
     (fun f => match f with NumericWidthInference.RF_IEEE_F32 | NumericWidthInference.RF_IEEE_F64 => NumericWidthInference.CapNative | _ => NumericWidthInference.CapUnavailable end)
     400 [NumericWidthInference.RF_IEEE_F32; NumericWidthInference.RF_IEEE_F64] = None /\
   NumericWidthInference.supports_outward_rounding NumericWidthInference.RF_IEEE_F64 false = true /\
   NumericWidthInference.supports_outward_rounding NumericWidthInference.RF_Posit32 false = false) /\
  (* 10. GradeDiscipline: Z_2 parity torsion, VGA/PGA blade support, degenerate annihilation & packed layout *)
  (GradeDiscipline.parity_mul GradeDiscipline.POdd GradeDiscipline.POdd = GradeDiscipline.PEven /\
   GradeDiscipline.parity_add_check GradeDiscipline.PEven GradeDiscipline.POdd = None /\
   GradeDiscipline.packed_component_count GradeDiscipline.sig_VGA 9%N = 2 /\
   GradeDiscipline.sup_gp GradeDiscipline.sig_VGA 9%N 9%N = 9%N /\
   GradeDiscipline.cayley_sign GradeDiscipline.sig_PGA 8 8 = 0%Z /\
   GradeDiscipline.narrow_support_by_parity GradeDiscipline.sig_VGA GradeDiscipline.PEven 11%N = 9%N /\
   GradeDiscipline.check_support_elaboration None 9%N 0%Z = GradeDiscipline.CLEF9624_UnresolvableSupport) /\
  (* 11. MemoryRegions: Arena floor sentinel, aligned bump alloc, lifetime escape CCS8031 & JSIR CCS8030 *)
  (MemoryRegions.arena_alloc_aligned (MemoryRegions.mkArena 256 16 18) 32 16 =
     Some (MemoryRegions.mkSlice 32 32, MemoryRegions.mkArena 256 16 64) /\
   MemoryRegions.ar_pos (MemoryRegions.arena_reset (MemoryRegions.mkArena 256 16 64)) = 16 /\
   MemoryRegions.check_region_lifetime MemoryRegions.RegStack 2 1 = MemoryRegions.LifeViolationEscape_CCS8031 /\
   MemoryRegions.check_region_lifetime MemoryRegions.RegStack 2 3 = MemoryRegions.LifeDischargedStatic /\
   MemoryRegions.target_supports_region MemoryRegions.PathJsir MemoryRegions.RegArena = false) /\
  (* 12. RanvierReactivePlan: 3-state freshness monotonicity, early cutoff, disposal guard & LRU MemoTable *)
  (RanvierReactivePlan.mo_fresh
     (RanvierReactivePlan.mark_check_step RanvierReactivePlan.RKMemo RanvierReactivePlan.FClean false false false false) =
     RanvierReactivePlan.FCheck /\
   RanvierReactivePlan.mo_forward_check
     (RanvierReactivePlan.mark_dirty_step RanvierReactivePlan.RKMemo RanvierReactivePlan.FClean false false false false) = true /\
   RanvierReactivePlan.mo_enqueue_effect
     (RanvierReactivePlan.mark_dirty_step RanvierReactivePlan.RKEffect RanvierReactivePlan.FClean false true false false) = false /\
   RanvierReactivePlan.memo_commit_version 42 42 5 = 5 /\
   RanvierReactivePlan.memo_commit_version 42 99 5 = 6 /\
   RanvierReactivePlan.mts_payload
     (RanvierReactivePlan.mt_evict_payload
        (RanvierReactivePlan.mkMtSlot RanvierReactivePlan.FClean false (RanvierReactivePlan.MtResident 7) 1 7 0 0)) =
     RanvierReactivePlan.MtEvicted) /\
  (* 13. AtomicAndDcont: Release/Acquire sync, CAS, dcont VC-ONE/VC-ACC, bswap16/32 & SysV struct-by-value *)
  (AtomicAndDcont.synchronizes_with AtomicAndDcont.OrdRelease AtomicAndDcont.OrdAcquire = true /\
   AtomicAndDcont.atomic_rmw_permitted accReadOnly = false /\
   AtomicAndDcont.atomic_cas 0 0 1 = (1, 0, true) /\
   AtomicAndDcont.step_dcont_resume AtomicAndDcont.ShotDone false = AtomicAndDcont.ShotDoubleResumeError /\
   AtomicAndDcont.vc_acc_check [1; 2] [0; 1; 2] = true /\
   AtomicAndDcont.vc_acc_check [3] [0; 1; 2] = false /\
   AtomicAndDcont.bswap16 (AtomicAndDcont.bswap16 4660%N) = 4660%N /\
   AtomicAndDcont.classify_sysv_struct 8 = AtomicAndDcont.AbiReg1 /\
   AtomicAndDcont.classify_sysv_struct 16 = AtomicAndDcont.AbiReg2 /\
   AtomicAndDcont.cut_claim AtomicAndDcont.CutOpen AtomicAndDcont.ClaimantProspero =
     (AtomicAndDcont.CutClaimedByProspero, true) /\
   AtomicAndDcont.cut_claim AtomicAndDcont.CutClaimedByProspero AtomicAndDcont.ClaimantEdge =
     (AtomicAndDcont.CutClaimedByProspero, false) /\
   AtomicAndDcont.vc_multi_admitted false [AtomicAndDcont.SkInt; AtomicAndDcont.SkActorRef] = true /\
   AtomicAndDcont.vc_multi_admitted true [AtomicAndDcont.SkInt] = false /\
   AtomicAndDcont.vc_multi_admitted false [AtomicAndDcont.SkReplyToken] = false /\
   AtomicAndDcont.vc_abort_drop_ok [1; 2] [7] [1; 2] = true /\
   AtomicAndDcont.vc_abort_drop_ok [1; 7] [7] [1; 7] = false /\
   AtomicAndDcont.vc_abort_drop_ok [1] [7] [1; 2] = false) /\
  (* 14. Phase4Substrates: Platform Predicates/MMIO, JS Boundary, MBS/NSS/CredAuth & Non-LLVM Targets *)
  (Phase4Substrates.eval_predicate (fun _ => None)
     (Phase4Substrates.QELt (Phase4Substrates.QEInt 4%Z) (Phase4Substrates.QEInt 8%Z)) =
     Phase4Substrates.PredEstablished /\
   Phase4Substrates.eval_predicate (fun _ => None)
     (Phase4Substrates.QEEq (Phase4Substrates.QEDiv (Phase4Substrates.QEInt 8%Z) (Phase4Substrates.QEInt 0%Z)) (Phase4Substrates.QEInt 0%Z)) =
     Phase4Substrates.PredPending /\
   Phase4Substrates.check_mmio_bind
     (Phase4Substrates.mkMmioBindRequest true 64 16 4 accReadWrite accReadOnly Phase4Substrates.PredEstablished) =
     Phase4Substrates.MmioAdmitted /\
   Phase4Substrates.check_mmio_bind
     (Phase4Substrates.mkMmioBindRequest true 64 16 4 accReadWrite accReadOnly Phase4Substrates.PredPending) =
     Phase4Substrates.MmioEvidenceMissing_CCS8210 /\
   Phase4Substrates.js_subsumption_allowed Phase4Substrates.JSTJsValue Phase4Substrates.JSTNative = false /\
   Phase4Substrates.js_null_undef_permitted Phase4Substrates.SiteInteriorClef = false /\
   Phase4Substrates.mbs_put_slot (Phase4Substrates.mkMbsEnvelope 2 2) = None /\
   Phase4Substrates.verify_nss_chain_from 0%N 0 [Phase4Substrates.nss_append_entry 0%N 1%N 2%N] = None /\
   Phase4Substrates.attenuate_capability (Phase4Substrates.mkCredCapability 7%N 10 true) 3%N 5 false =
     Some (Phase4Substrates.mkCredCapability 3%N 5 false) /\
   Phase4Substrates.attenuate_capability (Phase4Substrates.mkCredCapability 3%N 10 true) 7%N 5 false = None /\
   Phase4Substrates.middle_end_dialect_admitted Phase4Substrates.DF_Llvm = false) /\
  (* 15. Phase5InteractiveAndConcurrency: Observable<'T>, Actor RPC Wait-Class, Ariel, Inline Signatures & clefx *)
  (Phase5InteractiveAndConcurrency.broadcast_recipients
     (Phase5InteractiveAndConcurrency.unsubscribe_one 1
       [Phase5InteractiveAndConcurrency.mkObsSub 1 10 true; Phase5InteractiveAndConcurrency.mkObsSub 2 10 true]) = [2] /\
   snd (Phase5InteractiveAndConcurrency.distinct_step (Some 42%Z) 42%Z) = false /\
   snd (Phase5InteractiveAndConcurrency.check_rpc_site true 0%Z false 0 0 false true) =
     Phase5InteractiveAndConcurrency.RpcBadTimeout_CCS8033 /\
   snd (Phase5InteractiveAndConcurrency.check_rpc_site false 100%Z true 5 3 false true) =
     Phase5InteractiveAndConcurrency.RpcPriorityContradicted_CCS8032 /\
   Phase5InteractiveAndConcurrency.can_run_control_plane
     (Phase5InteractiveAndConcurrency.mkArielState 0 4 None 16 0) = true /\
   Phase5InteractiveAndConcurrency.separate_signature_file_admitted = false /\
   Phase5InteractiveAndConcurrency.client_can_access_fields Phase5InteractiveAndConcurrency.TR_Abstract = false /\
   Phase5InteractiveAndConcurrency.differential_cutoff_applies 7 7 11 12 = false /\
   Phase5InteractiveAndConcurrency.cs_executed_rev
     (Phase5InteractiveAndConcurrency.clefx_check
       (Phase5InteractiveAndConcurrency.mkClefxSession 0 1 false None) true) = None) /\
  (* 16. FractionalPermissions: Boyland split/join conservation, ReadOnly downgrade, WriteOnly reject, deterministic use exit & three-lane routing *)
  (FractionalPermissions.share_is_fractional (FractionalPermissions.share_split_arm FractionalPermissions.share_one 2) = true /\
   FractionalPermissions.can_dispose (FractionalPermissions.share_split_arm FractionalPermissions.share_one 2) = false /\
   FractionalPermissions.split_permitted accWriteOnly = false /\
   FractionalPermissions.check_join 7 7 (FractionalPermissions.share_sum_arms (FractionalPermissions.share_split_arm FractionalPermissions.share_one 2) 2) =
     FractionalPermissions.JoinRestoredExclusive /\
   FractionalPermissions.check_use_exit (FractionalPermissions.share_split_arm FractionalPermissions.share_one 2) false =
     FractionalPermissions.UseLeakOrImbalance_CCS8471 /\
   FractionalPermissions.classify_lane (FractionalPermissions.mkRegionFacts false false true true) =
     FractionalPermissions.LaneInetParallel /\
   FractionalPermissions.classify_lane (FractionalPermissions.mkRegionFacts true false true true) =
     FractionalPermissions.LaneDContSequential) /\
  (* 17. NegativeAndFractionalTypes: strict linearity, snake cancellation, tiered discharge & rounding reversal guard *)
  (NegativeAndFractionalTypes.check_linear_uses 1 = NegativeAndFractionalTypes.LinearOk /\
   NegativeAndFractionalTypes.check_linear_uses 0 = NegativeAndFractionalTypes.LinearDropped_CCS8475 /\
   NegativeAndFractionalTypes.check_linear_uses 2 = NegativeAndFractionalTypes.LinearDuplicated_CCS8475 /\
   NegativeAndFractionalTypes.frac_discharge_runtime 42%Z 42%Z = true /\
   NegativeAndFractionalTypes.classify_frac_discharge NegativeAndFractionalTypes.SVUnsat false =
     NegativeAndFractionalTypes.DischargeElidedStatic /\
   NegativeAndFractionalTypes.classify_frac_discharge NegativeAndFractionalTypes.SVSat true =
     NegativeAndFractionalTypes.DischargeTrap_CCS8477 /\
   NegativeAndFractionalTypes.check_closed_boundary 1 0 = NegativeAndFractionalTypes.ResidualEscaped_CCS8476 /\
   NegativeAndFractionalTypes.check_adjoint_numerics NegativeAndFractionalTypes.DomLossyFloat false =
     NegativeAndFractionalTypes.AdjointUnwitnessedRounding_CCS8478 /\
   NegativeAndFractionalTypes.check_adjoint_numerics NegativeAndFractionalTypes.DomExactInteger false =
     NegativeAndFractionalTypes.AdjointAdmitted) /\
  (* 18. ErasableContracts (RFC 0004): discharge cascade, zero-cost erasure, guarded definedness, lemma totality & runtime-use gate *)
  (ErasableContracts.cascade3 ErasableContracts.CVProved ErasableContracts.CVUnsettled ErasableContracts.CVUnsettled =
     ErasableContracts.CVProved /\
   ErasableContracts.elaborate_contract ErasableContracts.CKRequire ErasableContracts.CVUnsettled =
     ErasableContracts.RejectUnsettled_8483 /\
   ErasableContracts.elaborate_contract ErasableContracts.CKCheck ErasableContracts.CVProved =
     ErasableContracts.EmitZeroOps /\
   ErasableContracts.elaborate_contract ErasableContracts.CKCheck ErasableContracts.CVUnsettled =
     ErasableContracts.EmitOneCheck /\
   ErasableContracts.elaborate_contract ErasableContracts.CKCheck ErasableContracts.CVRefuted =
     ErasableContracts.RejectRefuted_8482 /\
   ErasableContracts.check_contract_wf (ErasableContracts.CEUnguardedDiv 0%Z 10%Z 0%Z) false =
     ErasableContracts.ErrUndefined_CCS8481 /\
   ErasableContracts.allow_named_require ErasableContracts.SiteCheck = true /\
   ErasableContracts.allow_named_require ErasableContracts.SiteRuntime = false /\
   ErasableContracts.allow_named_prove ErasableContracts.SiteCheck = false /\
   ErasableContracts.check_lemma_totality true false 5%Z 4%Z = ErasableContracts.LemmaMissingDecreases_CCS8486 /\
   ErasableContracts.check_lemma_totality true true 5%Z 4%Z = ErasableContracts.LemmaAdmitted /\
   ErasableContracts.check_lemma_totality true true 5%Z 5%Z = ErasableContracts.LemmaNotWellFounded_CCS8487 /\
   ErasableContracts.check_le_chain 1%Z [ErasableContracts.KStepLeTrans 3%Z; ErasableContracts.KStepEqTrans 3%Z] 5%Z = ErasableContracts.CVProved /\
   ErasableContracts.check_le_chain 1%Z [ErasableContracts.KStepUncheckedAxiom] 5%Z = ErasableContracts.CVUnsettled /\
   ErasableContracts.check_lex_decreases 3%Z 0%Z 2%Z 9%Z = ErasableContracts.LemmaAdmitted /\
   ErasableContracts.check_lex_decreases 3%Z 2%Z 3%Z 2%Z = ErasableContracts.LemmaNotWellFounded_CCS8487 /\
   ErasableContracts.allow_prove_let_use ErasableContracts.SiteRuntime = false /\
   ErasableContracts.allow_prove_let_use ErasableContracts.SiteProve = true /\
   ErasableContracts.t4_lowering_admitted ErasableContracts.T4ConstantTime (ErasableContracts.mkT4Flags true false) = false /\
   ErasableContracts.t4_lowering_admitted ErasableContracts.T4ApproxNumeric (ErasableContracts.mkT4Flags true false) = true /\
   ErasableContracts.lookup_thm_cache [ErasableContracts.mkThmEntry 1 10 20 ErasableContracts.CVProved] 1 10 20 = ErasableContracts.CVProved /\
   ErasableContracts.lookup_thm_cache [ErasableContracts.mkThmEntry 1 10 20 ErasableContracts.CVProved] 1 11 20 = ErasableContracts.CVUnsettled /\
   ErasableContracts.ct_obs_safe ErasableContracts.TaintPublic = ErasableContracts.CVProved /\
   ErasableContracts.ct_obs_safe (ErasableContracts.taint_join ErasableContracts.TaintPublic ErasableContracts.TaintSecret) = ErasableContracts.CVRefuted /\
   ErasableContracts.check_stride_alignment 1%Z 4%Z 4%Z 1%Z = ErasableContracts.CVProved /\
   ErasableContracts.check_stride_alignment 1%Z 2%Z 4%Z 1%Z = ErasableContracts.CVRefuted /\
   ErasableContracts.check_laplace_coupling 2%Z 2%Z 1%Z = ErasableContracts.CVProved /\
   ErasableContracts.check_laplace_coupling 5%Z 2%Z 1%Z = ErasableContracts.CVRefuted /\
   ErasableContracts.elaborate_contract ErasableContracts.CKTypeInvariant ErasableContracts.CVProved =
     ErasableContracts.EmitZeroOps /\
   ErasableContracts.elaborate_contract ErasableContracts.CKTypeInvariant ErasableContracts.CVUnsettled =
     ErasableContracts.RejectUnsettled_8483 /\
   ErasableContracts.allow_require_let_in_tier ErasableContracts.TierCheck = true /\
   ErasableContracts.allow_require_let_in_tier ErasableContracts.TierRuntime = false /\
   ErasableContracts.allow_prove_let_in_tier ErasableContracts.TierCheck = false /\
   ErasableContracts.allow_prove_let_in_tier ErasableContracts.TierProof = true) /\
  (* 19. ClosedSetTypeConstraints: bitset lattice, sig widening, guard tri-state, outer-param collision, OutsideIn, CE quarantine & structural bounds *)
  (ClosedSetTypeConstraints.cs_entails 3%Z 7%Z = true /\
   ClosedSetTypeConstraints.cs_entails 7%Z 3%Z = false /\
   ClosedSetTypeConstraints.cs_sig_conforms 3%Z 7%Z 1%Z 3%Z = true /\
   ClosedSetTypeConstraints.cs_sig_conforms 7%Z 3%Z 1%Z 1%Z = false /\
   ClosedSetTypeConstraints.cs_sig_conforms 3%Z 3%Z 3%Z 1%Z = false /\
   ClosedSetTypeConstraints.guard_and 0%Z (-1)%Z = 0%Z /\
   ClosedSetTypeConstraints.guard_cmp_eq 1%Z 1%Z 1%Z 1%Z = 1%Z /\
   ClosedSetTypeConstraints.guard_cmp_eq 1%Z 0%Z 1%Z 1%Z = (-1)%Z /\
   ClosedSetTypeConstraints.guard_depth_gate 32%Z 32%Z 1%Z = (-1)%Z /\
   ClosedSetTypeConstraints.world_rem_after 3%Z 1%Z 1%Z = 0%Z /\
   ClosedSetTypeConstraints.world_rem_after 3%Z 1%Z 0%Z = 2%Z /\
   ClosedSetTypeConstraints.outer_unify_depth_gate 32%Z 32%Z false = true /\
   ClosedSetTypeConstraints.outer_param_collision_reject false true = true /\
   ClosedSetTypeConstraints.outsidein_touchable 0%Z 1%Z = false /\
   ClosedSetTypeConstraints.head_filter_classify 0%Z 5%Z = (-1)%Z /\
   ClosedSetTypeConstraints.head_filter_classify 2%Z 5%Z = (-2)%Z /\
   ClosedSetTypeConstraints.ce_can_beta_inline true true = false /\
   ClosedSetTypeConstraints.wit_tok_in_bounds 10%Z 2%Z 60%Z = true /\
   ClosedSetTypeConstraints.wit_tok_in_bounds 10%Z 2%Z 50%Z = false /\
   ClosedSetTypeConstraints.cs_tp_budget_ok 8%Z 8%Z = true /\
   ClosedSetTypeConstraints.cs_tp_budget_ok 9%Z 8%Z = false /\
   ClosedSetTypeConstraints.cs_abbrev_cyclic_flag_valid 0%Z = true /\
   ClosedSetTypeConstraints.cs_abbrev_cyclic_flag_valid (-1)%Z = false /\
   ClosedSetTypeConstraints.ce_score_join 4%Z 2%Z = 2%Z /\
   ClosedSetTypeConstraints.ce_score_join 4%Z 0%Z = 0%Z /\
   ClosedSetTypeConstraints.fnsig_ty_disjoint 0%Z = true /\
   ClosedSetTypeConstraints.fnsig_ty_disjoint 6000%Z = true /\
   ClosedSetTypeConstraints.fnsig_ty_disjoint 7000%Z = false /\
   ClosedSetTypeConstraints.mask_has_two_bits 4%Z = false /\
   ClosedSetTypeConstraints.mask_has_two_bits 6%Z = true /\
   ClosedSetTypeConstraints.two_phase_header_ok 1%Z 2%Z 3%Z = true /\
   ClosedSetTypeConstraints.scan_loop_depth_gate 8%Z 8%Z true = false) /\
  (* 20. Prospero: severity join, fate first-claim, quarantine guard, saturation, stale tokens, replyTable race, replay & credit *)
  (Prospero.severity_join Prospero.StopGraceful Prospero.StopEscalatedKill = Prospero.StopEscalatedKill /\
   Prospero.severity_join Prospero.StopBudgetFault Prospero.StopGraceful = Prospero.StopBudgetFault /\
   Prospero.claim_fate Prospero.FatePending Prospero.FateCrashed = (Prospero.FateCrashed, true) /\
   Prospero.claim_fate Prospero.FateCrashed Prospero.FateCompleted = (Prospero.FateCrashed, false) /\
   Prospero.sc_state (Prospero.prospero_run 3
     (Prospero.w_fault_script ++ [Prospero.EvDirective Prospero.DirRestart Prospero.OneForOne])
     Prospero.w_slot0) = Prospero.SlotQuarantined /\
   Prospero.sc_state (Prospero.prospero_run 3
     (Prospero.w_fault_script ++ Prospero.w_drain_script ++ [Prospero.EvDirective Prospero.DirRestart Prospero.OneForOne])
     Prospero.w_slot0) = Prospero.SlotInitializing /\
   Prospero.sc_state (Prospero.prospero_run 0
     (Prospero.w_fault_script ++ Prospero.w_drain_script ++ [Prospero.EvDirective Prospero.DirRestart Prospero.OneForOne])
     Prospero.w_slot0) = Prospero.SlotRetired /\
   Prospero.slot_transition_admitted Prospero.SlotRetired Prospero.SlotVacant = false /\
   snd (Prospero.apply_bound_effect Prospero.w_tok 0 (fun s => s)
     (Prospero.mkSlotCtl 2 Prospero.SlotActive Prospero.StopUnrequested Prospero.FatePending 0 0 false) 0) = 1 /\
   snd (Prospero.apply_bound_effect Prospero.w_tok 0 (fun s => s)
     (Prospero.mkSlotCtl 1 Prospero.SlotActive Prospero.StopUnrequested Prospero.FatePending 0 0 false) 0) = 0 /\
   snd (Prospero.rt_settle (Prospero.rt_open Prospero.rt_empty Prospero.w_key) Prospero.w_key (Prospero.OutReply 42)) = true /\
   snd (Prospero.rt_settle
     (fst (Prospero.rt_settle (Prospero.rt_open Prospero.rt_empty Prospero.w_key) Prospero.w_key (Prospero.OutReply 42)))
     Prospero.w_key Prospero.OutTimeout) = false /\
   map Prospero.tr_state (snd (Prospero.replay_run 3
     [Prospero.EvSpawn; Prospero.EvFirstTurn; Prospero.EvFateClaim Prospero.FateCompleted] Prospero.w_slot0)) =
     [Prospero.SlotInitializing; Prospero.SlotActive; Prospero.SlotQuarantined] /\
   Prospero.mb_step 1 Prospero.SlotActive Prospero.MbReserve (Prospero.mkMailbox 1 0 1 0) =
     (Prospero.mkMailbox 1 0 1 0, false) /\
   Prospero.mb_run 1 Prospero.SlotActive [Prospero.MbFreeSlab; Prospero.MbReturnCredit] (Prospero.mkMailbox 1 0 1 0) =
     Prospero.mkMailbox 0 0 0 0 /\
   Prospero.sc_teardown (Prospero.prospero_run 3 Prospero.w_active_io_script Prospero.w_slot0) = 0 /\
   Prospero.sc_state (Prospero.prospero_run 3 (Prospero.w_active_io_script ++ [Prospero.EvQuiesced])
     Prospero.w_slot0) = Prospero.SlotDown /\
   Prospero.sc_state (Prospero.prospero_run 3 Prospero.w_init_stop_script Prospero.w_slot0) =
     Prospero.SlotQuarantined /\
   snd (Prospero.apply_bound_effect Prospero.w_tok 0 (fun s => s)
     (Prospero.mkSlotCtl 1 Prospero.SlotRetired Prospero.StopUnrequested Prospero.FatePending 0 0 false) 0) = 1 /\
   Prospero.actor_ref_valid (Prospero.mkActorRef 1 0) 1 0 (Prospero.restart_slot 3
     (Prospero.mkSlotCtl 1 Prospero.SlotDown Prospero.StopUnrequested Prospero.FateCrashed 0 0 false)) = true) /\
  (* 21. Split32Seqlock: coherent quiescent read, odd-sequence & concurrent-write (torn pair) rejection *)
  (Split32Seqlock.read_accepted (Split32Seqlock.reader_sample Split32Seqlock.w_commits
     (Split32Seqlock.mkClock 2 Split32Seqlock.PhIdle) (Split32Seqlock.mkClock 2 Split32Seqlock.PhIdle)
     (Split32Seqlock.mkClock 2 Split32Seqlock.PhIdle) (Split32Seqlock.mkClock 2 Split32Seqlock.PhIdle)) = true /\
   Split32Seqlock.read_accepted (Split32Seqlock.reader_sample Split32Seqlock.w_commits
     (Split32Seqlock.mkClock 1 Split32Seqlock.PhSeqOdd) (Split32Seqlock.mkClock 1 Split32Seqlock.PhSeqOdd)
     (Split32Seqlock.mkClock 1 Split32Seqlock.PhSeqOdd) (Split32Seqlock.mkClock 1 Split32Seqlock.PhSeqOdd)) = false /\
   Split32Seqlock.reader_sample Split32Seqlock.w_commits
     (Split32Seqlock.mkClock 1 Split32Seqlock.PhIdle) (Split32Seqlock.mkClock 1 Split32Seqlock.PhLoWritten)
     (Split32Seqlock.mkClock 1 Split32Seqlock.PhLoWritten) (Split32Seqlock.mkClock 2 Split32Seqlock.PhIdle) =
     Split32Seqlock.mkRead 2 20 11 4 /\
   Split32Seqlock.read_accepted (Split32Seqlock.reader_sample Split32Seqlock.w_commits
     (Split32Seqlock.mkClock 1 Split32Seqlock.PhIdle) (Split32Seqlock.mkClock 1 Split32Seqlock.PhLoWritten)
     (Split32Seqlock.mkClock 1 Split32Seqlock.PhLoWritten) (Split32Seqlock.mkClock 2 Split32Seqlock.PhIdle)) = false).
Proof.
  repeat split; reflexivity.
Qed.

(** Actor supervision pillar closure (Pillars 13, 20, 21): the universal Prospero,
    [Split32Seqlock] and DCont retirement-race theorems are accessible from the audit root. *)
Theorem clef_workspace_actor_supervision_closed :
  (forall mg ev s,
     Prospero.sc_state s = Prospero.SlotQuarantined ->
     (0 < Prospero.sc_teardown s \/ Prospero.sc_exec_active s = true) ->
     Prospero.sc_state (Prospero.prospero_step mg ev s) = Prospero.SlotQuarantined) /\
  (forall mg ev s,
     Prospero.sc_state (Prospero.prospero_step mg ev s) = Prospero.sc_state s \/
     Prospero.slot_transition_admitted (Prospero.sc_state s)
       (Prospero.sc_state (Prospero.prospero_step mg ev s)) = true) /\
  (forall mg ev s, Prospero.sc_gen s <= Prospero.sc_gen (Prospero.prospero_step mg ev s)) /\
  (forall mg s,
     Prospero.sc_state s = Prospero.SlotInitializing \/ Prospero.sc_state s = Prospero.SlotActive \/
     Prospero.sc_state s = Prospero.SlotQuarantined ->
     Prospero.sc_teardown (Prospero.prospero_step mg Prospero.EvOnComplete s) = Nat.pred (Prospero.sc_teardown s) /\
     Prospero.sc_state (Prospero.prospero_step mg Prospero.EvOnComplete s) = Prospero.sc_state s) /\
  (forall mg s,
     Prospero.sc_state s = Prospero.SlotInitializing \/ Prospero.sc_state s = Prospero.SlotActive \/
     Prospero.sc_state s = Prospero.SlotQuarantined ->
     Prospero.sc_teardown (Prospero.prospero_step mg (Prospero.EvCancel Prospero.QuiescedNow) s) = Nat.pred (Prospero.sc_teardown s) /\
     Prospero.sc_state (Prospero.prospero_step mg (Prospero.EvCancel Prospero.QuiescedNow) s) = Prospero.sc_state s /\
     Prospero.prospero_step mg (Prospero.EvCancel Prospero.CancelPending) s = s) /\
  (forall mg s,
     Prospero.sc_state s = Prospero.SlotVacant \/ Prospero.sc_state s = Prospero.SlotDown \/
     Prospero.sc_state s = Prospero.SlotRetired ->
     Prospero.prospero_step mg Prospero.EvOnComplete s = s) /\
  (forall mg s t slot,
     Prospero.token_is_current t slot s = true ->
     Prospero.token_is_current t slot (Prospero.restart_slot mg s) = false) /\
  (forall mg s r cur_epoch slot t,
     Prospero.sc_gen s < mg ->
     Prospero.actor_ref_valid r cur_epoch slot s = true ->
     Prospero.actor_ref_valid r cur_epoch slot (Prospero.restart_slot mg s) = true /\
     (Prospero.token_is_current t slot s = true ->
      Prospero.token_is_current t slot (Prospero.restart_slot mg s) = false)) /\
  (forall commits t1 t2 t3 t4,
     Split32Seqlock.reader_ordered t1 t2 t3 t4 ->
     Split32Seqlock.read_accepted (Split32Seqlock.reader_sample commits t1 t2 t3 t4) = true ->
     exists q,
       (Split32Seqlock.rd_lo (Split32Seqlock.reader_sample commits t1 t2 t3 t4),
        Split32Seqlock.rd_hi (Split32Seqlock.reader_sample commits t1 t2 t3 t4)) = commits q) /\
  (forall w1 w2 st1 ok1 st2 ok2,
     AtomicAndDcont.cut_claim AtomicAndDcont.CutOpen w1 = (st1, ok1) ->
     AtomicAndDcont.cut_claim st1 w2 = (st2, ok2) ->
     ok1 = true /\ ok2 = false /\ st2 = st1 /\ st1 = AtomicAndDcont.claimed_state w1).
Proof.
  split; [exact Prospero.prospero_quarantine_requires_zero_teardown |].
  split; [exact Prospero.prospero_step_admitted |].
  split; [exact Prospero.prospero_gen_monotone |].
  split; [exact Prospero.prospero_oncomplete_decrements_live |].
  split; [exact Prospero.prospero_cancel_quiesced_decrements_live |].
  split; [exact Prospero.prospero_oncomplete_post_quiescence_inert |].
  split; [exact Prospero.prospero_restart_invalidates_token |].
  split; [exact Prospero.actor_ref_survives_restart |].
  split.
  - intros commits t1 t2 t3 t4 Hord Hacc.
    destruct (Split32Seqlock.split32_seqlock_consistent_read commits t1 t2 t3 t4 Hord Hacc)
      as [q [_ [Hpair _]]].
    exists q. exact Hpair.
  - exact (proj2 AtomicAndDcont.dcont_cut_claim_exclusive).
Qed.
