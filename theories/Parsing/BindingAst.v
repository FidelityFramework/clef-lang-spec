From Stdlib Require Import List Arith Bool Lia NArith ZArith.
From ClefSpec.Parsing Require Import LiteralPayload.
Import ListNotations LiteralPayload.LiteralPayload.
Module BindingAst.

(**md The observation is one nonrecursive binding of x. The RHS preserves the
typed constant and the compiler's unary application for negative unsigned
literals. Source ranges, trivia and recovery trees are outside the projection. *)
Inductive expr :=
| Constant (signed:bool) (w:width) (value:Z)
| UnaryNegation (arg:expr).
Inductive result := LetX (rhs:expr) | Diagnostic (code:nat) | Unsupported.
Definition range_code signed w :=
  match w, signed with
  | W8,true=>1142 | W8,false=>1144 | W16,true=>1145 | W16,false=>1146
  | W32,true=>1147 | W32,false=>1148 | W64,true=>1149 | W64,false=>1150 end.
Definition select_expr negative signed w n :=
  match negative, signed with
  | true,true => Constant true w (- Z.of_N n)
  | true,false => UnaryNegation (Constant false w (Z.of_N n))
  | false,b => Constant b w (Z.of_N n)
  end.
Definition reduce first n negative s :=
  match suffix s with
  | Some (signed,w,rest) =>
    match trivia rest 0 false with
    | Valid => if within signed (negative && minimum_spelling w first) w n
               then LetX (select_expr negative signed w n)
               else Diagnostic (range_code signed w)
    | UnclosedComment => Diagnostic 516
    | _ => Unsupported end
  | None => Unsupported end.
Definition literal negative src :=
  match src with
  | c::more => if digit c then
      let '(n,s) := read_digits (val c) more in reduce c n negative s
      else Unsupported
  | [] => Unsupported end.
Definition parse src :=
  match src with

  | 108::101::116::32::120::32::61::32::(c::more) => if c =? 45 then literal true more else literal false (c::more)
  | _ => Unsupported end.

(**md **Every spelling in the fragment selects its specified binding or diagnostic.**
The mathematical magnitude is independent of the digit scanner. The range
comparison distinguishes the canonical signed minimum spelling. A single
diagnostic is observed; multiple simultaneous errors are outside the compiler
comparison. *)
Theorem spelling_result c ds s (negative signed:bool) w rest :
  digit c = true -> Forall (fun d => digit d = true) ds -> boundary s ->
  suffix s = Some (signed,w,rest) ->
  parse (prefix ++ (if negative then [45] else []) ++ (c::ds) ++ s) =
  match trivia rest 0 false with
  | Valid => if within signed (negative && minimum_spelling w c) w (decimal (c::ds))
             then LetX (select_expr negative signed w (decimal (c::ds)))
             else Diagnostic (range_code signed w)
  | UnclosedComment => Diagnostic 516 | _ => Unsupported end.
Proof.
  intros C D B Suff.
  assert (L : forall sign, literal sign ((c::ds)++s) =
    match trivia rest 0 false with
    | Valid => if within signed (sign && minimum_spelling w c) w (decimal (c::ds))
               then LetX (select_expr sign signed w (decimal (c::ds)))
               else Diagnostic (range_code signed w)
    | UnclosedComment => Diagnostic 516 | _ => Unsupported end).
  { intro sign. cbn [literal app]. rewrite C, (read_digits_exact _ _ D B).
    unfold reduce. rewrite Suff. reflexivity. }
  destruct negative; [apply L|].
  assert (NE : (c =? 45) = false) by (apply Nat.eqb_neq; intro E; subst; discriminate).
  cbn [prefix app parse]. rewrite NE. apply L.
Qed.
End BindingAst.

