From Stdlib Require Import List Arith Bool NArith.
From ClefSpec.Parsing Require Import LocatedBinding BlockLayout.
Import ListNotations LiteralPayload.LiteralPayload.

Module RawLayout.
Definition eqs (a b:list nat) := if list_eq_dec Nat.eq_dec a b then true else false.
Definition classify_word w : option (nat*bool) :=
  match w with
  | [] => None
  | h::t =>
    if digit h then
      let '(n,suf) := read_digits (val h) t in
      if (h=?48) && negb (N.eqb n 0) then None else
      if eqs suf [117;121] then Some (196,N.ltb 255 n) else
      if eqs suf [] && N.leb n 2147483647 then Some (91,false) else None
    else
    if eqs w [108;101;116] then Some (111,false) else
    if eqs w [109;111;100;117;108;101] then Some (121,false) else
    if eqs w [116;114;117;101] then Some (188,false) else
    if eqs w [102;97;108;115;101] then Some (53,false) else
    if (LocatedBinding.upper h || (letter h && (length t =? 0))) &&
        forallb (fun c=>letter c || digit c || (c=?95)) t
      then Some (75,false) else None end.
Definition wordchar c := letter c || digit c || (c=?95).
Definition flush_word (back:list nat) (acc:list nat) overflow : option (list nat*bool) :=
  match back with []=>Some (acc,overflow) | _=>
  option_map (fun '(k,b) => (k::acc,overflow||b)) (classify_word (rev back)) end.
Fixpoint tokenize xs back acc overflow : option (list nat*bool) :=
  match xs with
  | [] | 47::47::_ => option_map (fun '(ks,b)=>(rev ks,b)) (flush_word back acc overflow)
  | c::rest =>
    if wordchar c then tokenize rest (c::back) acc overflow
    else match flush_word back acc overflow with
    | None => None | Some (ks,b) =>
      if c=?32 then tokenize rest [] ks b else
      if c=?61 then tokenize rest [] (50::ks) b else None end end.
Fixpoint indentation xs := match xs with 32::rest => S (indentation rest) | _ => 0 end.
Definition atom k := existsb (Nat.eqb k) [75;91;196;188;53].
Definition body ks :=
  match ks with
  | 111::tail =>
      let '(names,r) := LocatedBinding.take (Nat.eqb 75) tail in
      match names,r with _::_,50::rhs =>
        if forallb atom rhs then Some (BlockLayout.LetLine (length names) rhs) else None
      | _,_=>None end
  | [] => None
  | _ => if forallb atom ks then Some (BlockLayout.Atoms ks) else None end.

Record context := Context { at_start:bool; has_module:bool; layout:BlockLayout.state;
  emitted:list nat; overflowed:bool }.
Definition initial := Context true false BlockLayout.start [] false.
Definition line bytes st :=
  match tokenize bytes [] [] false with
  | None=>None | Some ([],_)=>Some st
  | Some (ks,bad) =>
    if at_start st && eqs ks [121;75] then
      Some (Context false true BlockLayout.start (rev_append BlockLayout.module_start (emitted st)) false)
    else match body ks with None=>None | Some action =>
      match BlockLayout.step (layout st) (BlockLayout.Row (indentation bytes) action) with
      | None=>None | Some (out,s)=>
        Some (Context false (has_module st) s (rev_append out (emitted st)) (overflowed st || bad)) end end end.
Record cursor := Cursor { saved:context; partial:list nat }.
Definition start := Some (Cursor initial []).
Definition byte c cp :=
  match cp with None=>None | Some (Cursor st back) =>
    if (c=?10)||(c=?13) then option_map (fun t=>Cursor t []) (line (rev back) st)
    else Some (Cursor st (c::back)) end.
Definition advance cp bytes := fold_left (fun s c=>byte c s) bytes cp.
Definition finish cp : option (list nat * bool * bool) :=
  match cp with None=>None | Some (Cursor st back) =>
    match line (rev back) st with None=>None | Some t =>
      option_map (fun '(ending,valid)=>(rev_append (emitted t) ending,valid,overflowed t))
        (BlockLayout.finish (has_module t) (layout t)) end end.
Definition project bytes := finish (advance start bytes).
(**md **At every raw byte boundary, the saved lexical and layout state
suffices to resume with any replacement suffix.** The partial physical line
is retained even if the cut splits a keyword, CRLF or a comment delimiter. *)
Theorem checkpoint_exact pre tail :
  finish (advance (advance start pre) tail) = project (pre++tail).
Proof. unfold project,advance. rewrite fold_left_app. reflexivity. Qed.

Lemma line_breaks st : byte 10 (Some (Cursor st [])) = Some (Cursor st []).
Proof. reflexivity. Qed.
Theorem crlf_exact c : byte 10 (byte 13 c) = byte 13 c.
Proof. destruct c as [[st back]|]; [|reflexivity]. cbn [byte].
 destruct (line (rev back) st);reflexivity. Qed.

(**md For any supported unsigned-byte decimal spelling, the lexical overflow
flag is exactly the comparison of its mathematical magnitude with 255. *)
Theorem byte_literal_exact h ds :
  digit h=true -> Forall (fun c=>digit c=true) ds ->
  (h=?48) && negb (N.eqb (decimal (h::ds)) 0) = false ->
  classify_word ((h::ds)++[117;121]) = Some(196,N.ltb 255 (decimal (h::ds))).
Proof.
  intros D Digits Z. cbn [app classify_word]. rewrite D.
  rewrite (read_digits_exact _ [117;121] Digits eq_refl). cbn zeta iota. cbn [decimal] in Z |- *. rewrite Z. reflexivity.
Qed.

Definition prepend_context prefix st :=
  Context (at_start st) (has_module st) (layout st) (emitted st++rev prefix) (overflowed st).
Definition prepend prefix cp := option_map
  (fun c=>Cursor (prepend_context prefix (saved c)) (partial c)) cp.

Lemma prepend_line prefix raw st :
  line raw (prepend_context prefix st) = option_map (prepend_context prefix) (line raw st).
Proof.
  unfold line. destruct (tokenize raw [] [] false) as [[[|k ks] b]|];try reflexivity.
  destruct st as [first m s out bad]. unfold prepend_context; cbn [at_start layout has_module emitted overflowed].
  destruct (first && eqs (k::ks) [121;75]).
  - reflexivity.
  - destruct (body (k::ks)) as [action|];[|reflexivity].
    destruct (BlockLayout.step s (BlockLayout.Row (indentation raw) action)) as [[new t]|];[|reflexivity].
    cbn [option_map at_start has_module layout emitted overflowed].
    rewrite !rev_append_rev,app_assoc. reflexivity.
Qed.

Lemma prepend_byte prefix c cp : byte c (prepend prefix cp) = prepend prefix (byte c cp).
Proof.
  destruct cp as [[s back]|];[|reflexivity]. unfold prepend,byte.
  cbn [option_map saved partial]. destruct ((c=?10)||(c=?13));[|reflexivity].
  rewrite prepend_line. destruct (line (rev back) s);reflexivity.
Qed.
Lemma prepend_advance prefix bs : forall cp,
  advance (prepend prefix cp) bs = prepend prefix (advance cp bs).
Proof. induction bs;intro;[reflexivity|]. change (advance (byte a (prepend prefix cp)) bs = prepend prefix (advance (byte a cp) bs)). rewrite prepend_byte. apply IHbs. Qed.
Lemma prepend_finish prefix cp :
  finish (prepend prefix cp) = option_map (fun '(out,v,b)=>(prefix++out,v,b)) (finish cp).
Proof.
  destruct cp as [[s back]|];[|reflexivity]. unfold finish,prepend.
  cbn [option_map saved partial]. rewrite prepend_line.
  destruct (line (rev back) s) as [t|];[|reflexivity]. cbn [option_map].
  unfold prepend_context; cbn [has_module layout emitted overflowed].
  destruct (BlockLayout.finish (has_module t) (layout t)) as [[out v]|];[|reflexivity].
  cbn [option_map]. rewrite !rev_append_rev,rev_app_distr,rev_involutive,app_assoc. reflexivity.
Qed.
End RawLayout.




