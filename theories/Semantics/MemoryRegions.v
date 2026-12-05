(** * ClefSpec.Semantics.MemoryRegions: Formal Memory Regions, Arena Bump Allocator & Lifetime Proofs

    Zero-axiom, non-vacuous Rocq 9.1 formalization of [spec/memory-regions.md] and
    deep access projection composition with [spec/access-kinds.md]:
    - 5 memory regions (`Stack`, `Arena`, `Peripheral`, `Sram`, `Flash`), their
      volatility, cacheability, and default access permission masks.
    - `Arena` bump allocator `{ base, cap, floor, pos }` preserving `floor <= pos <= cap`:
      `arena_init`, `arena_alloc`, `arena_alloc_aligned`, `arena_reset` (returns to `floor`,
      never overwrites sentinel slot 0!), and `arena_remaining` monotonicity.
    - Scope-depth region lifetime ordering (`region_outlives`), stack/arena view escape
      rejection (`CCS8031`), static discharge of non-escaping regions, and target region
      reachability (`CCS8030` rejecting `Arena`/`Peripheral` on JSIR).
*)

From Stdlib Require Import Bool Arith Lia List.
Import ListNotations.
From ClefSpec.Semantics Require Import AccessLattice.

Module MemoryRegions.

(* ============================================================================ *)
(* 1. The 5 Memory Regions & Target Reachability (`spec/memory-regions.md`)     *)
(* ============================================================================ *)

Inductive RegionKind : Type :=
  | RegStack
  | RegArena
  | RegPeripheral
  | RegSram
  | RegFlash.

Definition region_is_volatile (r : RegionKind) : bool :=
  match r with
  | RegPeripheral => true
  | _ => false
  end.

Definition region_is_cacheable (r : RegionKind) : bool :=
  match r with
  | RegPeripheral => false
  | _ => true
  end.

Definition region_default_perm (r : RegionKind) : AccessMask :=
  match r with
  | RegFlash => accReadOnly
  | RegStack | RegArena | RegSram | RegPeripheral => accReadWrite
  end.

(** Writing to Flash or any projection through Flash is always rejected (`CCS8020`). *)
Theorem flash_write_rejected : forall child,
  accLe accWriteOnly (projectPerm (region_default_perm RegFlash) child) = false.
Proof.
  intros child. simpl. apply projectPerm_blocks_nested_mutable_write.
Qed.

Inductive TargetPathway : Type :=
  | PathCpu
  | PathMcu
  | PathFpga
  | PathGpu
  | PathJsir.

Definition target_supports_region (t : TargetPathway) (r : RegionKind) : bool :=
  match t with
  | PathJsir => false (* spec/memory-regions.md: JSIR has no region storage -> CCS8030 *)
  | PathCpu | PathMcu | PathFpga | PathGpu => true
  end.

Theorem jsir_rejects_arena_and_peripheral :
  target_supports_region PathJsir RegArena = false /\
  target_supports_region PathJsir RegPeripheral = false.
Proof. split; reflexivity. Qed.

(* ============================================================================ *)
(* 2. Arena Bump Allocator & Floor Sentinel Invariant (`spec/memory-regions.md`) *)
(* ============================================================================ *)

Record ArenaState : Type := mkArena {
  ar_cap   : nat;
  ar_floor : nat;
  ar_pos   : nat
}.

Definition arena_wf (a : ArenaState) : Prop :=
  ar_floor a <= ar_pos a /\ ar_pos a <= ar_cap a.

Definition arena_init (cap floor : nat) : option ArenaState :=
  if Nat.leb floor cap then Some (mkArena cap floor floor) else None.

Definition align_up (pos align : nat) : nat :=
  if Nat.leb align 1 then pos
  else
    let rem := pos mod align in
    if Nat.eqb rem 0 then pos
    else pos + (align - rem).

Lemma align_up_ge : forall pos align, pos <= align_up pos align.
Proof.
  intros pos align. unfold align_up.
  destruct (Nat.leb align 1); [lia |].
  destruct (Nat.eqb (pos mod align) 0); lia.
Qed.

Lemma align_up_divides : forall pos align,
  1 <= align -> (align_up pos align) mod align = 0.
Proof.
  intros pos align Hge. unfold align_up.
  destruct (Nat.leb align 1) eqn:Hle.
  - apply Nat.leb_le in Hle. assert (align = 1) by lia. subst. apply Nat.mod_1_r.
  - apply Nat.leb_gt in Hle.
    destruct (Nat.eqb (pos mod align) 0) eqn:Hrem.
    + apply Nat.eqb_eq in Hrem. exact Hrem.
    + assert (Hnz : align <> 0) by lia.
      assert (Hmod : pos mod align < align) by (apply Nat.mod_upper_bound; exact Hnz).
      assert (Heq : pos + (align - pos mod align) = (pos / align + 1) * align).
      { pose proof (Nat.div_mod pos align Hnz) as Hdm. nia. }
      rewrite Heq. apply Nat.Div0.mod_mul.
Qed.

Record ArenaSlice : Type := mkSlice {
  sl_offset : nat;
  sl_len    : nat
}.

Definition arena_alloc_aligned (a : ArenaState) (size align : nat)
  : option (ArenaSlice * ArenaState) :=
  let start := align_up (ar_pos a) align in
  let next  := start + size in
  if Nat.leb next (ar_cap a) then
    Some (mkSlice start size, mkArena (ar_cap a) (ar_floor a) next)
  else None.

Definition arena_alloc (a : ArenaState) (size : nat) : option (ArenaSlice * ArenaState) :=
  arena_alloc_aligned a size 1.

Definition arena_reset (a : ArenaState) : ArenaState :=
  mkArena (ar_cap a) (ar_floor a) (ar_floor a).

Definition arena_remaining (a : ArenaState) : nat :=
  ar_cap a - ar_pos a.

Theorem arena_init_wf : forall cap floor a,
  arena_init cap floor = Some a -> arena_wf a.
Proof.
  intros cap floor a H. unfold arena_init in H.
  destruct (Nat.leb floor cap) eqn:Hle; [| discriminate].
  apply Nat.leb_le in Hle. inversion H; subst.
  unfold arena_wf; simpl; lia.
Qed.

(** Every admitted allocation preserves `floor <= pos <= cap`, lies at or above `floor`
    (never corrupting sentinel slot 0), stays strictly within `[0, cap]`, and respects alignment! *)
Theorem arena_alloc_aligned_sound : forall a size align sl a',
  arena_wf a ->
  1 <= align ->
  arena_alloc_aligned a size align = Some (sl, a') ->
  arena_wf a' /\
  ar_floor a <= sl_offset sl /\
  sl_offset sl + sl_len sl <= ar_cap a /\
  sl_offset sl mod align = 0 /\
  arena_remaining a' <= arena_remaining a.
Proof.
  intros a size align sl a' [Hfp Hpc] Hal Hres.
  unfold arena_alloc_aligned in Hres.
  set (start := align_up (ar_pos a) align) in *.
  destruct (Nat.leb (start + size) (ar_cap a)) eqn:Hle; [| discriminate].
  apply Nat.leb_le in Hle. inversion Hres; subst; simpl.
  pose proof (align_up_ge (ar_pos a) align) as Hge.
  pose proof (align_up_divides (ar_pos a) align Hal) as Hdiv.
  unfold arena_wf, arena_remaining; simpl.
  repeat split; try lia; exact Hdiv.
Qed.

(** `arena_reset` restores `pos` to `floor` (never below `floor`) and preserves `arena_wf`. *)
Theorem arena_reset_preserves_floor_and_wf : forall a,
  arena_wf a ->
  arena_wf (arena_reset a) /\
  ar_pos (arena_reset a) = ar_floor a /\
  arena_remaining (arena_reset a) = ar_cap a - ar_floor a.
Proof.
  intros a [Hfp Hpc]. unfold arena_wf, arena_reset, arena_remaining; simpl.
  repeat split; lia.
Qed.

(* ============================================================================ *)
(* 3. Scope-Depth Lifetime Ordering & Escape Discharge (`CCS8031`)              *)
(* ============================================================================ *)

(** Lexical scope depth: 0 = program global (`Flash`/`Sram`), `d > 0` = nested function/block frame.
    A region at depth `reg_depth` outlives a use/target at depth `use_depth` iff `reg_depth <= use_depth`
    (outer/global scopes live at least as long as inner scopes!). *)
Definition region_outlives (reg_depth use_depth : nat) : bool :=
  Nat.leb reg_depth use_depth.

Inductive LifetimeVerdict : Type :=
  | LifeDischargedStatic
  | LifeViolationEscape_CCS8031.

Definition check_region_lifetime (reg : RegionKind) (reg_depth target_depth : nat) : LifetimeVerdict :=
  match reg with
  | RegFlash | RegSram | RegPeripheral => LifeDischargedStatic
  | RegStack | RegArena =>
      if region_outlives reg_depth target_depth then LifeDischargedStatic
      else LifeViolationEscape_CCS8031
  end.

Theorem stack_view_escape_rejected : forall reg_depth target_depth,
  target_depth < reg_depth ->
  check_region_lifetime RegStack reg_depth target_depth = LifeViolationEscape_CCS8031.
Proof.
  intros rd td Hlt. unfold check_region_lifetime, region_outlives.
  destruct (Nat.leb rd td) eqn:Hle; [apply Nat.leb_le in Hle; lia | reflexivity].
Qed.

Theorem local_stack_view_discharged : forall reg_depth target_depth,
  reg_depth <= target_depth ->
  check_region_lifetime RegStack reg_depth target_depth = LifeDischargedStatic.
Proof.
  intros rd td Hle. unfold check_region_lifetime, region_outlives.
  apply Nat.leb_le in Hle. rewrite Hle. reflexivity.
Qed.

Theorem region_outlives_trans : forall d1 d2 d3,
  region_outlives d1 d2 = true ->
  region_outlives d2 d3 = true ->
  region_outlives d1 d3 = true.
Proof.
  intros d1 d2 d3 H12 H23. unfold region_outlives in *.
  apply Nat.leb_le in H12. apply Nat.leb_le in H23. apply Nat.leb_le. lia.
Qed.

(* ============================================================================ *)
(* 4. Concrete Non-Vacuity Witnesses                                            *)
(* ============================================================================ *)

Theorem memory_regions_concrete_witnesses :
  (* 1. Flash is ReadOnly & blocks nested mutable write; Peripheral is volatile & non-cacheable *)
  accLe accWriteOnly (projectPerm (region_default_perm RegFlash) accReadWrite) = false /\
  region_is_volatile RegPeripheral = true /\
  region_is_cacheable RegPeripheral = false /\
  (* 2. Arena with 16-byte floor sentinel: aligned alloc starts at 16, reset restores floor 16 *)
  arena_init 256 16 = Some (mkArena 256 16 16) /\
  arena_alloc_aligned (mkArena 256 16 18) 32 16 = Some (mkSlice 32 32, mkArena 256 16 64) /\
  arena_alloc_aligned (mkArena 256 16 240) 32 16 = None /\
  ar_pos (arena_reset (mkArena 256 16 64)) = 16 /\
  (* 3. Lifetime escape rejected (depth 2 -> depth 1), non-escaping discharged (depth 2 -> depth 3) *)
  check_region_lifetime RegStack 2 1 = LifeViolationEscape_CCS8031 /\
  check_region_lifetime RegStack 2 3 = LifeDischargedStatic /\
  (* 4. Target reachability: JSIR rejects Arena/Peripheral, CPU admits them *)
  target_supports_region PathJsir RegArena = false /\
  target_supports_region PathCpu RegArena = true.
Proof.
  repeat split; reflexivity.
Qed.

End MemoryRegions.
