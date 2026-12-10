(** * ClefSpec.Semantics.AccessLattice: 2-Bit Access-Kind Coeffect Lattice & Operational Safety

    Normative formalization corresponding to [spec/access-kinds.md] and
    [spec/ntu-dimensional-architecture.md] §7.2 (Option 3: hypergraph-inferred
    2-bit QF_BV permissions with explicit conversions at binding and forwarding
    boundaries).

    Zero axioms. Verified via [rocqchk -norec -o] through [Build/Build.fsproj].
*)

From Stdlib Require Import Bool List.
Import ListNotations.

(** ** 1. The 2-bit access permission lattice {Read, Write} *)

Record AccessMask : Type := mkAccess {
  canRead  : bool;
  canWrite : bool
}.

Definition accNeither   : AccessMask := mkAccess false false.
Definition accReadOnly  : AccessMask := mkAccess true  false.
Definition accWriteOnly : AccessMask := mkAccess false true.
Definition accReadWrite : AccessMask := mkAccess true  true.

(** Bitwise join (OR) for combining required use demands. *)
Definition accJoin (a b : AccessMask) : AccessMask :=
  mkAccess (canRead a || canRead b) (canWrite a || canWrite b).

(** Bitwise meet (AND) for transitive projection inheritance. *)
Definition accMeet (a b : AccessMask) : AccessMask :=
  mkAccess (canRead a && canRead b) (canWrite a && canWrite b).

(** Lattice containment: [used <= permitted], i.e. [(used & ~permitted) = 0]. *)
Definition accLe (used permitted : AccessMask) : bool :=
  implb (canRead used) (canRead permitted) &&
  implb (canWrite used) (canWrite permitted).

(** ** 2. Bounded lattice laws *)

Theorem accJoin_comm : forall a b, accJoin a b = accJoin b a.
Proof.
  intros [r1 w1] [r2 w2]. unfold accJoin. simpl.
  rewrite orb_comm, (orb_comm w1 w2). reflexivity.
Qed.

Theorem accJoin_assoc : forall a b c,
  accJoin (accJoin a b) c = accJoin a (accJoin b c).
Proof.
  intros [r1 w1] [r2 w2] [r3 w3]. unfold accJoin. simpl.
  rewrite orb_assoc, orb_assoc. reflexivity.
Qed.

Theorem accJoin_idem : forall a, accJoin a a = a.
Proof.
  intros [r w]. unfold accJoin. simpl.
  rewrite orb_diag, orb_diag. reflexivity.
Qed.

Theorem accLe_refl : forall a, accLe a a = true.
Proof.
  intros [[] []]; reflexivity.
Qed.

Theorem accLe_trans : forall a b c,
  accLe a b = true -> accLe b c = true -> accLe a c = true.
Proof.
  intros [[] []] [[] []] [[] []]; simpl; intros H1 H2; try reflexivity; discriminate.
Qed.

Theorem accLe_antisym : forall a b,
  accLe a b = true -> accLe b a = true -> a = b.
Proof.
  intros [[] []] [[] []]; simpl; intros H1 H2; try reflexivity; discriminate.
Qed.

Theorem accNeither_bottom : forall p, accLe accNeither p = true.
Proof.
  intros [[] []]; reflexivity.
Qed.

Theorem accReadWrite_top : forall u, accLe u accReadWrite = true.
Proof.
  intros [[] []]; reflexivity.
Qed.

Theorem accJoin_lub : forall a b p,
  accLe (accJoin a b) p = (accLe a p && accLe b p).
Proof.
  intros [[] []] [[] []] [[] []]; reflexivity.
Qed.

(** ** 3. Transitive projection inheritance (deep ReadOnly over mutable fields) *)

(** Projecting a child (field/element/subview) inherits parent permissions via meet. *)
Definition projectPerm (parent intrinsicChild : AccessMask) : AccessMask :=
  accMeet parent intrinsicChild.

Theorem projectPerm_never_widens : forall parent child,
  accLe (projectPerm parent child) parent = true.
Proof.
  intros [[] []] [[] []]; reflexivity.
Qed.

Theorem projectPerm_preserves_readonly : forall child,
  canWrite (projectPerm accReadOnly child) = false.
Proof.
  intros [[] []]; reflexivity.
Qed.

Theorem projectPerm_blocks_nested_mutable_write : forall child,
  accLe accWriteOnly (projectPerm accReadOnly child) = false.
Proof.
  intros [[] []]; reflexivity.
Qed.

(** ** 4. Option 3 explicit binding/forwarding permission conversions *)

(** Explicit narrowing is legal iff target permissions are a subset of source permissions. *)
Definition canConvert (fromPerm toPerm : AccessMask) : bool :=
  accLe toPerm fromPerm.

Theorem convert_rw_to_ro : canConvert accReadWrite accReadOnly = true.
Proof. reflexivity. Qed.

Theorem convert_rw_to_wo : canConvert accReadWrite accWriteOnly = true.
Proof. reflexivity. Qed.

Theorem convert_ro_to_rw_rejected : canConvert accReadOnly accReadWrite = false.
Proof. reflexivity. Qed.

Theorem convert_wo_to_rw_rejected : canConvert accWriteOnly accReadWrite = false.
Proof. reflexivity. Qed.

Theorem convert_ro_to_wo_rejected : canConvert accReadOnly accWriteOnly = false.
Proof. reflexivity. Qed.

Theorem convert_wo_to_ro_rejected : canConvert accWriteOnly accReadOnly = false.
Proof. reflexivity. Qed.

Theorem convert_preserves_safety : forall used fromPerm toPerm,
  canConvert fromPerm toPerm = true ->
  accLe used toPerm = true ->
  accLe used fromPerm = true.
Proof.
  intros used fromPerm toPerm Hconv Hused.
  eapply accLe_trans; eassumption.
Qed.

(** ** 5. Operational safety for hypergraph actions (Load / Store / Forward) *)

Inductive OpKind : Type :=
  | OpForward  (* pure pass-through / forwarding: emits neither load nor store *)
  | OpLoad     (* reads storage *)
  | OpStore.   (* writes storage *)

Definition opDemand (op : OpKind) : AccessMask :=
  match op with
  | OpForward => accNeither
  | OpLoad    => accReadOnly
  | OpStore   => accWriteOnly
  end.

Definition traceDemand (ops : list OpKind) : AccessMask :=
  fold_left (fun acc op => accJoin acc (opDemand op)) ops accNeither.

Definition opSafe (op : OpKind) (perm : AccessMask) : Prop :=
  match op with
  | OpForward => True
  | OpLoad    => canRead perm = true
  | OpStore   => canWrite perm = true
  end.

Lemma fold_left_join_mono : forall ops init perm,
  accLe (fold_left (fun acc op => accJoin acc (opDemand op)) ops init) perm = true ->
  accLe init perm = true.
Proof.
  induction ops as [|op rest IH]; intros init perm H; simpl in *.
  - exact H.
  - apply IH in H.
    rewrite accJoin_lub in H.
    apply andb_prop in H. destruct H as [Hinit _]. exact Hinit.
Qed.

(** Soundness: if the joined hypergraph demand satisfies [traceDemand ops <= perm],
    then every individual operation in the trace is safe (zero stores to ReadOnly,
    zero loads from WriteOnly, and Forward emits neither). *)
Theorem hypergraph_access_sound : forall ops perm,
  accLe (traceDemand ops) perm = true ->
  Forall (fun op => opSafe op perm) ops.
Proof.
  unfold traceDemand.
  assert (Hgen : forall ops init perm,
    accLe (fold_left (fun acc op => accJoin acc (opDemand op)) ops init) perm = true ->
    Forall (fun op => opSafe op perm) ops).
  { induction ops as [|op rest IH]; intros init perm H; simpl in *.
    - constructor.
    - constructor.
      + apply fold_left_join_mono in H.
        rewrite accJoin_lub in H.
        apply andb_prop in H. destruct H as [_ Hop].
        destruct op; simpl in *; try exact I.
        * destruct perm as [r w]; simpl in *.
          destruct r; [reflexivity | discriminate].
        * destruct perm as [r w]; simpl in *.
          destruct w; [reflexivity | discriminate].
      + eapply IH. exact H. }
  intros ops perm H. eapply Hgen. exact H.
Qed.

(** Corollary: forwarding a WriteOnly handle emits zero loads and is always admitted. *)
Corollary forward_writeonly_safe :
  accLe (traceDemand [OpForward; OpStore]) accWriteOnly = true.
Proof. reflexivity. Qed.

(** Corollary: reading a forwarded WriteOnly handle is rejected (CCS8021). *)
Corollary forward_writeonly_read_rejected :
  accLe (traceDemand [OpForward; OpLoad]) accWriteOnly = false.
Proof. reflexivity. Qed.

(** Corollary: writing through a ReadOnly projection is rejected (CCS8020). *)
Corollary readonly_projection_store_rejected : forall child,
  accLe (traceDemand [OpStore]) (projectPerm accReadOnly child) = false.
Proof.
  intros [[] []]; reflexivity.
Qed.
