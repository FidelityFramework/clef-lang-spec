From ClefSpec.Parsing Require Import LocatedBinding.
From Stdlib Require Import List Arith Bool.
Import ListNotations.
Module NameIndex.
Inductive index := Bucket (words:list (list nat)) | Split (pivot:nat) (lower upper:index).
Fixpoint build depth lo hi ws := match depth with
 | 0=>Bucket ws
 | S n=>let pivot:=(lo+hi)/2 in let '(l,r):= partition (fun w=>hd 0 w <? pivot) ws in
   Split pivot (build n lo pivot l) (build n pivot hi r) end.
Fixpoint lookup c d := match d with Bucket ws=>ws | Split p l r=>if c<?p then lookup c l else lookup c r end.
Lemma partition_side {A} (f:A->bool) xs x : In x (if f x then fst (partition f xs) else snd (partition f xs)) <-> In x xs.
Proof. induction xs as [|a xs IH];[destruct (f x);reflexivity|].
 cbn [partition];destruct (partition f xs) as [l r]. destruct (f a) eqn:F,(f x) eqn:X;cbn in *;intuition congruence.
Qed.
Lemma bucket_exact d ws w : forall lo hi, In w (lookup (hd 0 w) (build d lo hi ws)) <-> In w ws.
Proof. revert ws;induction d;intros;[reflexivity|]. cbn [build].
 set (p:=(lo+hi)/2). pose proof (partition_side (fun x=>hd 0 x<?p) ws w) as H.
 destruct (partition _ ws) as [l r];cbn [lookup fst snd] in *.
 destruct (hd 0 w<?p);rewrite IHd;apply H.
Qed.
Definition dictionary:=build 7 0 128 LocatedBinding.reserved.
Definition member ws w := if in_dec (list_eq_dec Nat.eq_dec) w ws then true else false.
Definition allowed w := match w with
 | []=>false | c::rest=>if (c=?95) && match rest with h::_=>h=?95 | []=>false end then false
   else LocatedBinding.initial c && negb (member (lookup c dictionary) w) end.
Lemma member_equiv w xs ys : (In w xs <-> In w ys) -> member xs w=member ys w.
Proof. intro H;unfold member;destruct (in_dec _ w xs), (in_dec _ w ys);try reflexivity;exfalso;tauto. Qed.
Lemma dictionary_exact w : member (lookup (hd 0 w) dictionary) w=member LocatedBinding.reserved w.
Proof. apply member_equiv;apply bucket_exact. Qed.
Local Opaque dictionary member LocatedBinding.reserved.
Theorem allowed_exact w : allowed w=LocatedBinding.allowed w.
Proof. pose proof (dictionary_exact w) as E. unfold allowed,LocatedBinding.allowed.
 destruct w as [|c r];[reflexivity|]. cbn [hd] in E. rewrite E.
 destruct (Nat.eq_dec c 95) as [->|N].
 - destruct r as [|h r];[reflexivity|]. destruct (Nat.eq_dec h 95) as [->|N];[reflexivity|].
   apply Nat.eqb_neq in N as B;rewrite B. do 96 (destruct h;[try reflexivity;try congruence|]);reflexivity.
 - apply Nat.eqb_neq in N as B;rewrite B. do 96 (destruct c;[try reflexivity;try congruence|]);reflexivity.
Qed.
End NameIndex.
