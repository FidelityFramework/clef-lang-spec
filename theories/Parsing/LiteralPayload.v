From Stdlib Require Import List Arith Bool Lia NArith.
Import ListNotations.

Module LiteralPayload.

(**md A raw byte fragment covers one value binding with an explicitly
suffixed decimal integer of width 8, 16, 32 or 64. The source retains an
adjacent unary minus. For unsigned literals CCS parses this minus as an
operator; the unsigned magnitude alone must fit the literal's type. *)
Inductive width := W8 | W16 | W32 | W64.
Definition bits w : N := match w with W8=>8 | W16=>16 | W32=>32 | W64=>64 end.
Definition digit c := (48 <=? c) && (c <=? 57).
Definition val c := N.of_nat (c - 48).
Fixpoint read_digits (acc:N) (src:list nat) : N * list nat :=
  match src with
  | [] => (acc, [])
  | c :: more => if digit c then read_digits (10 * acc + val c)%N more else (acc, src)
  end.

Fixpoint place (ds:list nat) : N :=
  match ds with [] => 1 | _ :: more => 10 * place more end.
Fixpoint decimal (ds:list nat) : N :=
  match ds with [] => 0 | c :: more => val c * place more + decimal more end.
Definition boundary (s:list nat) := match s with [] => True | c::_ => digit c = false end.

(**md **Consuming ASCII decimal digits computes their positional value.**
The result preserves the first non-digit byte and the entire suffix. The
magnitude uses arbitrary-precision binary naturals, including during extraction. *)
Theorem read_digits_exact ds tail :
  Forall (fun c => digit c = true) ds -> boundary tail ->
  forall acc, read_digits acc (ds ++ tail) = ((acc * place ds + decimal ds)%N, tail).
Proof.
  intros D B. induction D as [|c ds C D IH]; intro acc.
  - destruct tail as [|x xs]; simpl in *; [|rewrite B]; f_equal; nia.
  - cbn [app read_digits]. rewrite C, IH. cbn [place decimal]. f_equal; ring.
Qed.

Definition exclusive_limit signed w : N :=
  match signed,w with
  | true,W8=>128 | false,W8=>256
  | true,W16=>32768 | false,W16=>65536
  | true,W32=>2147483648 | false,W32=>4294967296
  | true,W64=>9223372036854775808 | false,W64=>18446744073709551616 end.
Definition within signed negative w n :=
  if signed && negative then (n <=? exclusive_limit signed w)%N
  else (n <? exclusive_limit signed w)%N.

(**md **Signed minima and unsigned upper bounds use distinct comparisons.** *)
Theorem within_exact signed negative w n : within signed negative w n = true <->
  if signed then
    if negative then (n <= 2 ^ (bits w - 1))%N else (n < 2 ^ (bits w - 1))%N
  else (n < 2 ^ bits w)%N.
Proof. destruct signed, negative, w; cbn; apply N.leb_le || apply N.ltb_lt. Qed.

Definition suffix_patterns (s:list nat) :=
  match s with
  | 117::121::more => Some (false, W8, more)   (* uy *)
  | 117::115::more => Some (false, W16, more)  (* us *)
  | 85::76::more => Some (false, W64, more)    (* UL *)
  | 117::more => Some (false, W32, more)       (* u *)
  | 121::more => Some (true, W8, more)         (* y *)
  | 115::more => Some (true, W16, more)        (* s *)
  | 108::more => Some (true, W32, more)        (* l *)
  | 76::more => Some (true, W64, more)         (* L *)
  | _ => None
  end.

Definition suffix (s:list nat) : option (bool*width*list nat) :=
  match s with
  | [] => None
  | c::rest =>
    if c =? 117 then
      match rest with
      | d::more => if d =? 121 then Some(false,W8,more)
                   else if d =? 115 then Some(false,W16,more) else Some(false,W32,rest)
      | [] => Some(false,W32,[]) end
    else if c =? 85 then
      match rest with d::more => if d =? 76 then Some(false,W64,more) else None
                    | [] => None end
    else if c =? 121 then Some(true,W8,rest)
    else if c =? 115 then Some(true,W16,rest)
    else if c =? 108 then Some(true,W32,rest)
    else if c =? 76 then Some(true,W64,rest) else None end.
Theorem suffix_exact s : suffix s=suffix_patterns s.
Proof.
 destruct s as [|c rest];[reflexivity|].
 do 122 (destruct c as [|c];[shelve|]);reflexivity.
 Unshelve. all:try reflexivity. all:
 destruct rest as [|d more];try reflexivity;
 do 122 (destruct d as [|d];[reflexivity|]);reflexivity.
Qed.

Inductive status := Valid | OutOfRange | UnclosedComment | Outside.
Definition white c := (c =? 32) || (c =? 9) || (c =? 10) || (c =? 13).
Definition letter c := (65 <=? c) && (c <=? 90) || (97 <=? c) && (c <=? 122).

(**md The trailing trivia scanner handles nested block comments with plain
ASCII prose, whitespace and line comments. Quote and escape syntax inside a
block comment is outside this fragment. *)
Fixpoint trivia (src:list nat) (depth:nat) (line_comment:bool) : status :=
  match src with
  | [] => match depth with 0 => Valid | _ => UnclosedComment end
  | c::more =>
    if line_comment then trivia more depth (negb ((c =? 10) || (c =? 13)))
    else if white c then trivia more depth false
    else match c, more with
      | 40, 42::rest => trivia rest (S depth) false
      | 42, 41::rest => match depth with 0 => Outside | S d => trivia rest d false end
      | 47, 47::rest => match depth with 0 => trivia rest 0 true | _ => trivia rest depth false end
      | _, _ => match depth with
                | 0 => Outside
                | _ => if letter c || digit c then trivia more depth false else Outside end
      end
  end.

Lemma trivia_at_eof d line_comment :
  trivia [] (S d) line_comment = UnclosedComment.
Proof. reflexivity. Qed.

Fixpoint opens d := match d with 0=>[] | S k=>40::42::opens k end.
Fixpoint closes d := match d with 0=>[] | S k=>42::41::closes k end.
Lemma trivia_opens d src k :
  trivia (opens d ++ src) k false = trivia src (d+k) false.
Proof. revert k. induction d; intro k; [reflexivity|].
  change (trivia (opens d ++ src) (S k) false = trivia src (S d + k) false).
  rewrite IHd. f_equal; lia.
Qed.
Lemma trivia_closes d src k :
  trivia (closes d ++ src) (d+k) false = trivia src k false.
Proof. induction d; [reflexivity|]. exact IHd. Qed.

(**md **Any positive number of missing block ends is detected at EOF.** *)
Theorem nested_comments_eof closed missing :
  trivia (opens (closed+missing) ++ closes closed) 0 false =
  match missing with 0 => Valid | _ => UnclosedComment end.
Proof.
  rewrite trivia_opens, Nat.add_0_r. rewrite <- (app_nil_r (closes closed)) at 1.
  rewrite trivia_closes. destruct missing; reflexivity.
Qed.

(**md Lex.fsl uses the decimal spelling to recognize the signed 32- and
64-bit minimum magnitude. With a leading zero it loses that exception. The
8- and 16-bit branches compare the parsed number. *)
Definition minimum_spelling w first :=
  match w with W8 | W16 => true | W32 | W64 => negb (first =? 48) end.

Definition finish first n negative s :=
  match suffix s with
  | None => Outside
  | Some (signed,w,rest) =>
    match trivia rest 0 false with
    | Valid => if within signed (negative && minimum_spelling w first) w n then Valid else OutOfRange
    | other => other
    end
  end.
Definition body negative src :=
  match src with
  | [] => Outside
  | c :: more =>
    if digit c then let '(n,tail) := read_digits (val c) more in finish c n negative tail
    else Outside
  end.
Definition validate src :=
  match src with
  | 108::101::116::32::120::32::61::32::rest =>  (* let x = *)
    match rest with c::more => if c =? 45 then body true more else body false rest | [] => Outside end
  | _ => Outside
  end.

(**md **The raw binding checker agrees with the mathematical range on every
decimal spelling in its domain.** The suffix selects a width and signedness.
All trailing bytes must be accepted trivia. Leading zeroes do not affect the
positional number. *)
Definition prefix := [108;101;116;32;120;32;61;32].
Theorem binding_exact c ds s (negative signed:bool) w rest :
  digit c = true -> Forall (fun d => digit d = true) ds -> boundary s ->
  suffix s = Some (signed,w,rest) -> trivia rest 0 false = Valid ->
  validate (prefix ++ (if negative then [45] else []) ++ (c::ds) ++ s) = Valid <->
  if signed then
    if negative && minimum_spelling w c then (decimal (c::ds) <= 2^(bits w-1))%N
    else (decimal (c::ds) < 2^(bits w-1))%N
  else (decimal (c::ds) < 2^(bits w))%N.
Proof.
  intros C D B S T. assert (NC:c<>45) by (intro E; subst; discriminate).
  assert (body_result: forall sign,
    body sign ((c::ds) ++ s) =
    if within signed (sign && minimum_spelling w c) w (decimal (c::ds)) then Valid else OutOfRange).
  { intro sign. cbn [app body]. rewrite C, (read_digits_exact _ _ D B).
    unfold finish. rewrite S,T. reflexivity. }
  rewrite <- (within_exact signed (negative && minimum_spelling w c) w (decimal (c::ds))). destruct negative.
  - change (body true ((c::ds) ++ s) = Valid <-> within signed (true && minimum_spelling w c) w (decimal (c::ds)) = true).
    rewrite body_result.
    destruct (within _ _ _ _); intuition discriminate.
  - change ((if c =? 45 then body true (ds ++ s) else body false ((c::ds) ++ s))
             = Valid <-> within signed false w (decimal (c::ds)) = true).
    apply Nat.eqb_neq in NC. rewrite NC, body_result.
    destruct (within _ _ _ _); intuition discriminate.
Qed.

Definition minimum32_digits := [50;49;52;55;52;56;51;54;52;56].
Definition minimum32_binding ds := prefix ++ [45] ++ ds ++ [108].

(**md The observed signed minimum spellings [-2147483648l] and
[-002147483648l] denote the same magnitude. Clef's lexer grants the
minimum exception only to the first spelling. *)
Example signed_minimum_spelling :
  decimal minimum32_digits = decimal (48::48::minimum32_digits) /\
  validate (minimum32_binding minimum32_digits) = Valid /\
  validate (minimum32_binding (48::48::minimum32_digits)) = OutOfRange.
Proof. vm_compute. auto. Qed.

Theorem magnitude_only_impossible (classify : N -> status) :
  ~ (forall ds, classify (decimal ds) = validate (minimum32_binding ds)).
Proof.
  intro H. destruct signed_minimum_spelling as [E [V R]].
  pose proof (H minimum32_digits). pose proof (H (48::48::minimum32_digits)).
  congruence.
Qed.
End LiteralPayload.
