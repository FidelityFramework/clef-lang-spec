From Stdlib Require Import List Arith Bool Lia.
Import ListNotations.

Module BlockLayout.
(**md Input lines have already been lexed and classified. Numbers in the
output are terminal IDs of the pinned implementation-file grammar. *)
Definition block_end := repeat 134 6 ++ [135].
Definition binding_end := block_end ++ [137].
Definition module_start := repeat 122 6 ++ [123;75;132].
Inductive content := Atoms (ks:list nat) | LetLine (names:nat) (rhs:list nat).
Record line := Row { indent:nat; body:content }.
Record state := State { levels:list nat; pending:bool; last_let:bool; valid:bool }.

Fixpoint dedent col (levels:list nat) :=
  match levels with
  | [] => None
  | i::outer => if col =? i then Some (0,levels)
                else if col <? i then option_map (fun '(n,s) => (S n,s)) (dedent col outer)
                else None end.

Inductive aligns (col:nat) : list nat -> nat -> list nat -> Prop :=
| here outer : aligns col (col::outer) 0 (col::outer)
| pop i outer n remaining : col < i -> aligns col outer n remaining ->
    aligns col (i::outer) (S n) remaining.

Lemma dedent_exact col levels n remaining :
  dedent col levels = Some (n,remaining) <-> aligns col levels n remaining.
Proof.
  split.
  - revert n remaining. induction levels as [|i outer IH]; intros n remaining E; cbn [dedent] in E; [discriminate|].
    destruct (col =? i) eqn:A; [apply Nat.eqb_eq in A; subst; inversion E;constructor|].
    destruct (col <? i) eqn:B; [|discriminate]. apply Nat.ltb_lt in B.
    destruct (dedent col outer) as [[k s]|] eqn:D; inversion E;subst. constructor;auto.
  - induction 1; cbn [dedent]; [rewrite Nat.eqb_refl|rewrite (proj2 (Nat.eqb_neq col i) (Nat.lt_neq _ _ H)),(proj2 (Nat.ltb_lt _ _) H),IHaligns];reflexivity.
Qed.

Definition endings n := concat (repeat binding_end n).
Definition enter st col : option (list nat * state) :=
  match levels st with
  | [] => Some ([], State [col] false false (valid st))
  | i::_ =>
    if pending st && (i <? col) then Some ([],State (col::levels st) false false (valid st))
    else match dedent col (levels st) with
    | None => None
    | Some (n,s) =>
        let ok := valid st && negb (pending st) &&
          (match n with 0 => true | 1 => negb (last_let st) | _ => false end) in
        Some ((if pending st then binding_end else []) ++ endings n ++ [136],State s false false ok)
    end end.

Definition step st row : option (list nat * state) :=
  match enter st (indent row) with None=>None | Some (before,s) =>
    match body row with
    | Atoms [] => None
    | Atoms ks => Some (before++ks,State (levels s) false false (valid s))
    | LetLine 0 _ => None
    | LetLine names rhs =>
      let head := [149] ++ repeat 75 names ++ [50;132] in
      match rhs with
      | [] => Some (before++head,State (levels s) true true (valid s))
      | _::_ => Some (before++head++rhs++binding_end,State (levels s) false true (valid s)) end
    end end.

Definition start := State [] false false true.
Definition finish has_module st : option (list nat * bool) :=
  match levels st with
  | [] => None
  | _::outer => Some ((if pending st then binding_end else []) ++ endings (length outer) ++
      (if has_module : bool then block_end else []) ++ [49],
      valid st && negb (pending st) &&
      match outer with []=>true | [_]=>negb (last_let st) | _=>false end) end.

Fixpoint advance rows st : option (list nat * state) :=
  match rows with
  | []=>Some ([],st)
  | r::rest => match step st r with None=>None | Some (out,s) =>
    option_map (fun '(more,t) => (out++more,t)) (advance rest s) end end.

Definition continuation has_module saved rows :=
  match saved with None=>None | Some (pre,s) =>
  match advance rows s with None=>None | Some (out,t) =>
    option_map (fun '(last,ok) => (pre++out++last,ok)) (finish has_module t) end end.
Definition prepare has_module rows :=
  option_map (fun '(out,s) => ((if has_module:bool then module_start else [])++out,s)) (advance rows start).
Definition project has_module rows := continuation has_module (prepare has_module []) rows.

Lemma advance_app pre tail st :
  advance (pre++tail) st =
  match advance pre st with None=>None | Some (out,s) =>
    option_map (fun '(more,t) => (out++more,t)) (advance tail s) end.
Proof.
  revert st. induction pre as [|r pre IH]; intro st; cbn.
  - destruct (advance tail st) as [[a b]|];reflexivity.
  - destruct (step st r) as [[out s]|]; [|reflexivity]. rewrite IH.
    destruct (advance pre s) as [[more t]|]; cbn; [|reflexivity].
    destruct (advance tail t) as [[last u]|]; cbn; [rewrite app_assoc|]; reflexivity.
Qed.

(**md **Resuming after any unchanged prefix emits precisely the fresh
virtual-token stream and layout-validity flag on any replacement tail.** *)
Theorem resume_exact m pre tail :
  continuation m (prepare m pre) tail = project m (pre++tail).
Proof.
  unfold project,continuation,prepare. cbn [advance option_map]. rewrite advance_app.
  destruct (advance pre start) as [[a s]|]; cbn; [|reflexivity].
  destruct (advance tail s) as [[b t]|]; cbn; [|reflexivity].
  destruct (finish m t) as [[c ok]|]; cbn; [rewrite !app_assoc,app_nil_r|]; reflexivity.
Qed.
End BlockLayout.



