From ClefSpec.Parsing Require Import ChainArena Indexed Parallel.
From Stdlib Require Import List Arith.
Import ListNotations.
Module FSharpChain.
(**md Two affine indices describe each independently writable pair of rows.
The F# generator consumes these coefficients and the reserved-word table. *)
Record affine := Affine { stride:nat; offset:nat }.
Definition at_lane e k := stride e*k+offset e.
Record plan := Plan { argument_slot:affine; call_slot:affine; left_child:affine; right_child:affine }.
Definition application := Plan (Affine 2 1) (Affine 2 2) (Affine 2 0) (Affine 2 1).
Definition lane p k tag pos := [Operand pos;Operator tag (at_lane (left_child p) k) (at_lane (right_child p) k)].
Lemma write_addresses k :
 at_lane (argument_slot application) k=S(2*k) /\ at_lane (call_slot application) k=S(S(2*k)).
Proof. unfold application,at_lane;cbn;lia. Qed.
Lemma lane_exact k tag pos : lane application k tag pos=ChainArena.lane (k,(tag,pos)).
Proof. unfold lane,application,at_lane,ChainArena.lane;cbn;f_equal;f_equal;f_equal;lia. Qed.
Definition emitted p head pairs :=
 Operand head::flat_map (fun '(k,(tag,pos))=>lane p k tag pos) (ChainArena.slots 0 pairs).
Theorem application_canonical head pairs :
 emitted application head pairs=encode (fold_left ChainArena.extend pairs (Tip head)).
Proof.
 rewrite <-(ChainArena.canonical 0 head pairs);unfold emitted,ChainArena.build;rewrite Parallel.join_exact.
 f_equal;apply flat_map_ext;intros [k [tag pos]];apply lane_exact.
Qed.
(**md A four-argument store covers eight three-field rows. The generator
receives three vectors of eight cells. Missing children use the sentinel
represented by None in the model and minus one in F#. *)
Inductive cell := Missing | Tag | Position (j:nat) | Child (e:affine) (j:nat).
Definition template p j :=
 [Position j;Missing;Missing;Tag;Child (left_child p) j;Child (right_child p) j].
Definition cells4 := flat_map (template application) [0;1;2;3].
Definition vectors := [firstn 8 cells4;firstn 8 (skipn 8 cells4);skipn 16 cells4].
Definition cell_value k tag (pos:nat->nat) c := match c with
 | Missing=>None | Tag=>Some tag | Position j=>Some(pos j)
 | Child e j=>Some(at_lane e (k+j)) end.
Definition row_cells r := match r with
 | Operand i=>[Some i;None;None] | Operator i l h=>[Some i;Some l;Some h] end.
Lemma vector_widths : map (@length cell) vectors=[8;8;8].
Proof. reflexivity. Qed.
Theorem vector_store_exact k tag pos :
 concat (map (map (cell_value k tag pos)) vectors)=
 flat_map (fun j=>flat_map row_cells (ChainArena.lane (k+j,(tag,pos j)))) [0;1;2;3].
Proof.
 cbn [vectors cells4 firstn skipn template map concat app flat_map
      ChainArena.lane row_cells cell_value application left_child right_child at_lane stride offset].
 unfold at_lane;cbn [stride offset]. repeat rewrite Nat.add_0_r;repeat rewrite Nat.add_1_r;reflexivity.
Qed.
End FSharpChain.
