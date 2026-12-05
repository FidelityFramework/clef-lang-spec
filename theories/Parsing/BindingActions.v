From Stdlib Require Import ZArith NArith.
From ClefSpec.Parsing Require Export BindingShapes.
Import ListNotations LiteralPayload.LiteralPayload BindingAst BindingShapes.
Module BindingActions.

(**md The action projection reads production identities from a checked
whole-file derivation. The token payload carries the signed value already
folded by lexical filtering. Production 772 applies unary negation, while
productions 456 through 463 select the eight typed constants. *)
Definition width_of_rule (n:nat) : option (bool * width) :=
  match n with
  | 456 => Some (true,W8) | 457 => Some (false,W8)
  | 458 => Some (true,W16) | 459 => Some (false,W16)
  | 460 => Some (true,W32) | 461 => Some (false,W32)
  | 462 => Some (true,W64) | 463 => Some (false,W64)
  | _ => None end.
Fixpoint reduce_trace (steps:list (option nat)) (value:Z) : option expr :=
  match steps with
  | [] => None
  | None::more => reduce_trace more value
  | Some n::more =>
    if Nat.eqb n 772 then option_map UnaryNegation (reduce_trace more value)
    else match width_of_rule n with
         | Some (s,w) => Some (Constant s w value)
         | None => reduce_trace more value end
  end.
Definition token_value (negative signed:bool) n :=
  if andb negative signed then (- Z.of_N n)%Z else Z.of_N n.
Lemma trace_action negative signed w n :
  reduce_trace (trace negative signed w) (token_value negative signed n) =
  Some (select_expr negative signed w n).
Proof. destruct negative,signed,w; reflexivity. Qed.

(**md **A valid raw binding has a whole-file derivation whose selected
actions reconstruct the same typed RHS.** The raw bytes have the fixed
binding prefix and the declared digit, suffix and trivia conditions. The
arbitrary-precision range predicate is characterized by within_exact. The
comparison with the external compiler is differential. *)
Theorem raw_binding_derivation c ds s (negative signed:bool) w rest :
  digit c = true -> Forall (fun d => digit d = true) ds -> boundary s ->
  suffix s = Some (signed,w,rest) -> trivia rest 0 false = Valid ->
  within signed (negative && minimum_spelling w c) w (decimal (c::ds)) = true ->
  exists rhs,
    parse (prefix ++ (if negative then [45] else []) ++ (c::ds) ++ s) = LetX rhs /\
    ClefGrammar.accepts_trace ClefProductions.rules (tokens negative signed w)
      ClefProductions.implementationFile (trace negative signed w) = true /\
    reduce_trace (trace negative signed w) (token_value negative signed (decimal (c::ds))) = Some rhs.
Proof.
  intros C D B S T W. eexists. split.
  - rewrite (spelling_result _ _ _ _ _ _ _ C D B S), T,W. reflexivity.
  - split; [apply selected_trace|apply trace_action].
Qed.
End BindingActions.
