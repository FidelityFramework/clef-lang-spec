From Stdlib Require Import List Arith Bool.
From ClefSpec.Parsing Require Import LiteralPayload BindingAst.
Import ListNotations LiteralPayload.LiteralPayload.

Module TriviaEdit.
Inductive delimiter := LeftParen | Star | Slash.
Inductive state :=
| Normal (depth:nat)
| Line (depth:nat)
| Pending (depth:nat) (first:delimiter)
| Invalid.

Definition step s b :=
  match s with
  | Invalid => Invalid
  | Line d => if (b =? 10) || (b =? 13) then Normal d else Line d
  | Pending d LeftParen => if b =? 42 then Normal (S d) else Invalid
  | Pending d Star => if b =? 41 then match d with 0 => Invalid | S k => Normal k end else Invalid
  | Pending d Slash => if b =? 47 then match d with 0 => Line 0 | S _ => Normal d end else Invalid
  | Normal d =>
      if white b then Normal d else
      match b with
      | 40 => Pending d LeftParen | 42 => Pending d Star | 47 => Pending d Slash
      | _ => if (0 <? d) && (letter b || digit b) then Normal d else Invalid
      end
  end.

Definition meaning s rest :=
  match s with
  | Invalid => Outside
  | Line d => trivia rest d true
  | Normal d => trivia rest d false
  | Pending d delim => trivia ((match delim with LeftParen=>40 | Star=>42 | Slash=>47 end)::rest) d false
  end.

Lemma step_exact s b rest : meaning (step s b) rest = meaning s (b::rest).
Proof.
  destruct s as [d|d|d first|]; [|cbn [step meaning trivia]; destruct ((b=?10)||(b=?13)); reflexivity| |reflexivity].
  - cbn [step meaning trivia]. destruct (white b) eqn:W; [reflexivity|].
    destruct d as [|d].
    all: do 48 (destruct b as [|b]; [try reflexivity|]).
    all: try reflexivity.
    all: cbn [Nat.ltb Nat.leb andb]; destruct (letter _ || digit _); reflexivity.
  - destruct first; destruct d; do 48 (destruct b as [|b]; [reflexivity|]); reflexivity.
Qed.

Definition scan := fold_left step.
Lemma scan_exact bs s tail : meaning (scan bs s) tail = meaning s (bs++tail).
Proof. revert s; induction bs; intro s; [reflexivity|].
  cbn [scan fold_left app]. rewrite IHbs. apply step_exact.
Qed.

Definition state_eq (a b:state) : {a=b}+{a<>b}.
Proof. decide equality; first [apply Nat.eq_dec | decide equality]. Defined.

Record cache := Saved { prefix_state:state; suffix_state:state; suffix_bytes:list nat; old_result:status }.
Definition prepare pre old tail :=
  let p := scan pre (Normal 0) in
  let s := scan old p in Saved p s tail (meaning (scan tail s) []).
Definition resume saved replacement :=
  let next := scan replacement (prefix_state saved) in
  if state_eq next (suffix_state saved) then (true,old_result saved)
  else (false,meaning (scan (suffix_bytes saved) next) []).

(**md **Every replacement yields the fresh trivia result, including edits
between delimiter bytes.** The old prefix is always reused. Equal states
at the unchanged suffix allow reuse of its final classification. *)
Theorem edit_exact pre old tail replacement :
  snd (resume (prepare pre old tail) replacement) = trivia (pre++replacement++tail) 0 false.
Proof.
  unfold resume,prepare. cbn [prefix_state suffix_state suffix_bytes old_result].
  destruct (state_eq _ _) as [E|]; cbn [snd]; [rewrite <- E|];
    rewrite scan_exact,app_nil_r,!scan_exact; reflexivity.
Qed.

Theorem reuse_iff pre old tail replacement :
  fst (resume (prepare pre old tail) replacement) = true <->
  scan replacement (scan pre (Normal 0)) = scan old (scan pre (Normal 0)).
Proof. unfold resume,prepare. cbn [prefix_state suffix_state]. destruct (state_eq _ _); cbn; intuition discriminate. Qed.

Definition binding_action first n negative signed w :=
  if within signed (negative && minimum_spelling w first) w n
  then BindingAst.LetX (BindingAst.select_expr negative signed w n)
  else BindingAst.Diagnostic (BindingAst.range_code signed w).

Definition edited_binding action saved replacement :=
  match snd (resume saved replacement) with
  | Valid => action | UnclosedComment => BindingAst.Diagnostic 516 | _ => BindingAst.Unsupported end.

(**md **A trivia edit preserves the fresh typed binding or diagnostic.** The
signed-width action is shared across revisions. The suffix hypothesis fixes
the boundary between the unchanged numeric token and its edited trivia. *)
Theorem binding_exact c ds s (negative signed:bool) w pre old tail replacement :
  digit c = true -> Forall (fun d=>digit d=true) ds -> boundary s ->
  suffix s = Some (signed,w,pre++replacement++tail) ->
  edited_binding (binding_action c (decimal (c::ds)) negative signed w)
    (prepare pre old tail) replacement =
  BindingAst.parse (prefix ++ (if negative then [45] else []) ++ (c::ds) ++ s).
Proof.
  intros C D B S. unfold edited_binding.
  rewrite edit_exact,(BindingAst.spelling_result _ _ _ _ _ _ _ C D B S).
  destruct (trivia _ _ _);reflexivity.
Qed.

Example split_open : resume (prepare [40] [42;97] [42;41]) [42;98] = (true,Valid).
Proof. reflexivity. Qed.
Example new_nesting : resume (prepare [40] [42;97] [42;41]) [42;40;42] = (false,UnclosedComment).
Proof. reflexivity. Qed.
End TriviaEdit.

