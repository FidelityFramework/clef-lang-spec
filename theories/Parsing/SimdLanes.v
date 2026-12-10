From ClefSpec.Parsing Require Import ChainArena Indexed Parallel.
Import ListNotations.

Module SimdLanes.
(**md The native flat-left kernel loads four adjacent (operator, operand)
pairs. Its permutation selects source lanes 1,0,3,2,5,4,7,6. Odd output
lanes receive child indices and even output lanes receive the missing-child
sentinel, represented here by an operand row. The base is the row index of
the preceding subtree root. *)
Definition permutation := [1;0;3;2;5;4;7;6].
Definition offsets := [0;0;2;2;4;4;6;6].
Definition interior := [false;true;false;true;false;true;false;true].
Definition pair_rows base (p:nat*nat) :=
 [Operand (snd p); Operator (fst p) base (S base)].
Definition eight base (positions:list nat) :=
 map (fun '(i,(delta,is_op)) =>
   let p:=nth i positions 0 in
   if is_op : bool then Operator p (base+delta) (S (base+delta)) else Operand p)
   (List.combine permutation (List.combine offsets interior)).
Definition interleaved (p:nat*nat) := [fst p;snd p].
Lemma eight_exact base a b c d :
 eight base (flat_map interleaved [a;b;c;d]) =
 pair_rows base a ++ pair_rows (base+2) b ++ pair_rows (base+4) c ++ pair_rows (base+6) d.
Proof. destruct a,b,c,d;cbn;rewrite Nat.add_0_r;reflexivity. Qed.

Fixpoint scalar base pairs :=
 match pairs with []=>[] | p::rest=>pair_rows base p++scalar (base+2) rest end.
Fixpoint loop8 base pairs :=
 match pairs with a::b::c::d::rest =>
   eight base (flat_map interleaved [a;b;c;d])++loop8 (base+8) rest
 | _=>scalar base pairs end.
Theorem loop8_scalar pairs : forall base,loop8 base pairs=scalar base pairs.
Proof.
 revert pairs;fix IH 1;intro pairs. destruct pairs as [|a [|b [|c [|d rest]]]];intro base;try reflexivity.
 cbn [loop8];rewrite eight_exact,IH.
 cbn [scalar];repeat rewrite <- app_assoc.
 replace (base+2+2) with (base+4) by lia.
 replace (base+4+2) with (base+6) by lia.
 replace (base+6+2) with (base+8) by lia. reflexivity.
Qed.
Lemma scalar_lanes pairs : forall k,
 scalar (2*k) pairs=flat_map ChainArena.lane (ChainArena.slots k pairs).
Proof.
 induction pairs as [|[op arg] rest IH];intro k;[reflexivity|].
 cbn [scalar ChainArena.slots length seq List.combine flat_map ChainArena.lane pair_rows fst snd app].
 replace (2*k+2) with (2*S k) by lia. rewrite IH;reflexivity.
Qed.
(**md For any chain length, including a final partial vector, the vector
blocks and scalar tail construct the canonical indexed tree. This theorem
models the permutation and row stores on mathematical naturals. The C++
FFI, memory safety and instruction implementation are separate obligations. *)
Theorem canonical head pairs :
 Operand head::loop8 0 pairs=encode (fold_left ChainArena.extend pairs (Tip head)).
Proof.
 rewrite <- (ChainArena.canonical 0 head pairs). unfold ChainArena.build.
 rewrite Parallel.join_exact,loop8_scalar. f_equal;apply (scalar_lanes pairs 0).
Qed.
End SimdLanes.
