From ClefSpec.Parsing Require Export Layout.
Import ListNotations.
Module ClefSubset.

(**md
## A positioned fragment of Clef value declarations

The [Clef parser grammar](https://github.com/FidelityFramework/clef/blob/8d0a62bf1def44c1460a54efdc3d3cdfa5a36ff9/src/Compiler/pars.fsy)
provides the concrete forms used here. The [F# lexical filtering chapter](https://fsharp.github.io/fslang-spec/lexical-filtering/)
describes the broader indentation machinery. This model takes already lexed
tokens, with identifier spelling and literal values erased. It recognizes one or
more aligned value declarations of the form [let name = expr]. Expressions are
identifiers, integer literals, parenthesized expressions, or singleton lists.
The declaration header and each expression occupy one line each. A new-line
right-hand side must start strictly to the right of its declaration's [let].
Token positions increase lexicographically. Blank lines and initial indentation
are allowed. These are rules of this fragment, not a specification of Clef's
lexer, general offside processing, expression grammar, or type checker.
*)

Inductive terminal := LetK | NameK | EqualsK | IntegerK | LParen | RParen | LSquare | RSquare.
Definition tag k := match k with
 | LetK => 0 | NameK => 1 | EqualsK => 2 | IntegerK => 3
 | LParen => 4 | RParen => 5 | LSquare => 6 | RSquare => 7 end.
Inductive bracket := Round | Square.
Inductive action := Open (b:bracket) | Close (b:bracket) | Plain.
Definition classify t := match kind t with
  | 4 => Open Round | 5 => Close Round | 6 => Open Square | 7 => Close Square
  | _ => Plain end.
Definition bracket_dec (x y:bracket) : {x=y}+{x<>y}.
Proof. decide equality. Defined.

(**md The stack records each opener's kind and zero-based token ordinal.
Each token receives its depth *before* it is consumed. Each closer additionally
records its matching opener. A successful traversal ends with an empty stack. *)
Definition stack := list (bracket * nat).
Record mark := Mark { original:token; depth:nat; opener:option nat }.
Definition step (s:stack) i a : option (stack * option nat) :=
  match a with
  | Plain => Some (s,None)
  | Open b => Some ((b,i)::s,None)
  | Close b => match s with
      | (c,j)::rest => if bracket_dec b c then Some (rest,Some j) else None
      | [] => None end
  end.

Inductive transition : stack -> nat -> action -> stack -> option nat -> Prop :=
 | unchanged s i : transition s i Plain s None
 | push s i b : transition s i (Open b) ((b,i)::s) None
 | pop s i j b : transition ((b,j)::s) i (Close b) s (Some j).

Lemma step_exact s i a s' partner :
  step s i a = Some (s',partner) <-> transition s i a s' partner.
Proof.
  split.
  - destruct a; simpl.
    + intros [= <- <-]. constructor.
    + destruct s as [|[c j] rest]; try discriminate.
      destruct (bracket_dec b c) as [->|]; try discriminate.
      intros [= <- <-]. constructor.
    + intros [= <- <-]. constructor.
  - intros H. destruct H; simpl; auto. destruct b; reflexivity.
Qed.

Fixpoint scan ts i (s:stack) : option (list mark) :=
  match ts with
  | [] => match s with [] => Some [] | _ => None end
  | t::rest => match step s i (classify t) with
      | Some (s',p) => option_map (cons (Mark t (length s) p)) (scan rest (S i) s')
      | None => None end
  end.
Inductive trace : list token -> nat -> stack -> list mark -> Prop :=
 | done_at i : trace [] i [] []
 | consume t ts i s s' p ms : transition s i (classify t) s' p ->
     trace ts (S i) s' ms -> trace (t::ts) i s (Mark t (length s) p::ms).

Theorem scan_exact ts i s ms : scan ts i s = Some ms <-> trace ts i s ms.
Proof.
  split.
  - revert i s ms. induction ts as [|t ts IH]; intros i s ms; simpl.
    + destruct s; try discriminate. intros [= <-]. constructor.
    + destruct (step s i (classify t)) as [[s' p]|] eqn:E; try discriminate.
      destruct (scan ts (S i) s') eqn:R; try discriminate.
      intros [= <-]. econstructor; [apply step_exact; exact E|eapply IH; exact R].
  - induction 1; simpl; auto. apply step_exact in H. rewrite H,IHtrace. reflexivity.
Qed.
Theorem trace_preserves_tokens ts i s ms : trace ts i s ms -> map original ms = ts.
Proof. induction 1; simpl; congruence. Qed.

(**md Each recorded partner names an earlier token of the matching opener
kind in the original input. The invariant below also relates every pending
stack entry to an actual opener, including across recursive calls. *)
Definition stack_valid input i (s:stack) := forall b j, In (b,j) s ->
  j < i /\ exists t, nth_error input j = Some t /\ classify t = Open b.
Definition at_offset (input:list token) i ts := forall n t, nth_error ts n = Some t ->
  nth_error input (i+n) = Some t.
Definition partner_valid input i t p := match p with
  | Some j => j < i /\ exists b u, classify t = Close b /\
      nth_error input j = Some u /\ classify u = Open b
  | None => True end.
Fixpoint partners_valid input i ms := match ms with
  | [] => True
  | m::rest => partner_valid input i (original m) (opener m) /\
               partners_valid input (S i) rest
  end.
Lemma transition_valid input i s t s' p :
  nth_error input i = Some t -> stack_valid input i s ->
  transition s i (classify t) s' p ->
  partner_valid input i t p /\ stack_valid input (S i) s'.
Proof.
  intros T V H. remember (classify t) as a eqn:A. destruct H; simpl.
  - split; auto. intros b j I. specialize (V b j I). intuition lia.
  - split; auto. intros c j [E|I].
    + inversion E; subst. split; [lia|]. exists t. auto.
    + specialize (V c j I). intuition lia.
  - destruct (V b j (or_introl eq_refl)) as [J [u [U B]]].
    split.
    + split; auto. exists b,u. auto.
    + intros c k I. specialize (V c k (or_intror I)). intuition lia.
Qed.
Lemma trace_valid input ts i s ms : trace ts i s ms ->
  at_offset input i ts -> stack_valid input i s -> partners_valid input i ms.
Proof.
  induction 1; intros O V; simpl; auto.
  assert (T := O 0 t eq_refl). rewrite Nat.add_0_r in T.
  destruct (transition_valid _ _ _ _ _ _ T V H) as [P W].
  split; auto. apply IHtrace; auto. intros n u U.
  replace (S i + n) with (i + S n) by lia. apply O. exact U.
Qed.
Theorem opener_ordinals_valid ts ms : scan ts 0 [] = Some ms -> partners_valid ts 0 ms.
Proof.
  intros H. apply scan_exact in H. eapply trace_valid; [exact H| |].
  - intros n t T. exact T.
  - intros b j [].
Qed.
Inductive nt := Program | Decl | Header | NameEquals | Expr | RoundTail | SquareTail
              | Kw | Name | Equals | LeftP | RightP | LeftS | RightS.
Definition id n := match n with
 | Program => 0 | Decl => 1 | Header => 2 | NameEquals => 3 | Expr => 4
 | RoundTail => 5 | SquareTail => 6 | Kw => 7 | Name => 8 | Equals => 9
 | LeftP => 10 | RightP => 11 | LeftS => 12 | RightS => 13 end.

Import Surface Positioned.
Definition lex n k : guarded := (Lex (id n) (tag k), Any).
Definition unit n m : guarded := (Unit (id n) (id m), Any).
Definition pair n l r g : guarded := (Pair (id n) (id l) (id r),g).
Definition rules :=
  [lex Kw LetK; lex Name NameK; lex Equals EqualsK; lex Expr IntegerK;
   lex LeftP LParen; lex RightP RParen; lex LeftS LSquare; lex RightS RSquare;
   unit Expr Name; pair Expr LeftP RoundTail SameLine;
   pair RoundTail Expr RightP SameLine; pair Expr LeftS SquareTail SameLine;
   pair SquareTail Expr RightS SameLine; pair NameEquals Name Equals SameLine;
   pair Header Kw NameEquals SameLine; pair Decl Header Expr SameLine;
   pair Decl Header Expr LaterIndented; unit Program Decl;
   pair Program Decl Program LaterAligned].

Definition before a b := line a < line b \/ (line a = line b /\ column a < column b).
Definition beforeb a b := (line a <? line b) ||
   ((line a =? line b) && (column a <? column b)).
Lemma before_exact a b : beforeb a b = true <-> before a b.
Proof. unfold beforeb,before. rewrite orb_true_iff, andb_true_iff, Nat.eqb_eq, !Nat.ltb_lt. tauto. Qed.
Fixpoint increasing ts :=
 match ts with
 | [] => true
 | a::rest => (match rest with [] => true | b::_ => beforeb a b end) && increasing rest
 end.
Inductive ordered : list token -> Prop :=
 | no_tokens : ordered []
 | one_token t : ordered [t]
 | next_token a b ts : before a b -> ordered (b::ts) -> ordered (a::b::ts).
Lemma increasing_exact ts : increasing ts = true <-> ordered ts.
Proof.
  split.
  - induction ts as [|a rest IH]; [constructor|].
    destruct rest as [|b ts]; [constructor|].
    change (beforeb a b && increasing (b::ts) = true -> ordered (a::b::ts)).
    rewrite andb_true_iff, before_exact. intros [A B]. constructor; auto.
  - induction 1; auto. change (beforeb a b && increasing (b::ts) = true).
    rewrite andb_true_iff, before_exact. auto.
Qed.

Definition root ts := Span (id Program) 0 (length (ts:list token)).
Definition accepts ts :=
  increasing ts &&
  match scan ts 0 [] with
  | None => false
  | Some _ => if in_dec span_dec (root ts) (chart span_dec (Positioned.ground rules ts))
              then true else false
  end.

(**md **The complete input passes exactly when it has increasing positions,
a balanced delimiter trace and a positioned derivation of the program span.** *)
Theorem accepts_exact ts : accepts ts = true <->
  ordered ts /\ (exists ms, trace ts 0 [] ms) /\ Positioned.derives rules ts (root ts).
Proof.
  unfold accepts. rewrite andb_true_iff,increasing_exact, <- guarded_exact.
  destruct (scan ts 0 []) as [ms|] eqn:E.
  - assert (T : trace ts 0 [] ms) by (apply scan_exact; exact E).
    destruct (in_dec _ _ _) as [Y|N]; firstorder discriminate.
  - split; [intros [_ F]; discriminate|].
    intros [_ [[ms T] _]]. apply scan_exact in T. congruence.
Qed.

Definition tk k := Tok (tag k).
Definition header l c := [tk LetK l c;tk NameK l (c+4);tk EqualsK l (c+6)].

Example nested_delimiter_marks :
  let a := tk LParen 3 2 in let b := tk LSquare 3 3 in let x := tk NameK 3 4 in
  let c := tk RSquare 3 5 in let d := tk RParen 3 6 in
  scan [a;b;x;c;d] 0 [] =
  Some [Mark a 0 None;Mark b 1 None;Mark x 2 None;Mark c 2 (Some 1);Mark d 1 (Some 0)].
Proof. reflexivity. Qed.
Example nested_rhs :
  accepts (header 1 0 ++ [tk LParen 2 2;tk LSquare 2 3;tk IntegerK 2 4;
                          tk RSquare 2 5;tk RParen 2 6]) = true.
Proof. vm_compute. reflexivity. Qed.
Example aligned_declarations :
  accepts (header 1 0 ++ [tk IntegerK 1 8] ++ header 4 0 ++ [tk NameK 5 2]) = true.
Proof. vm_compute. reflexivity. Qed.
Example offside_rhs : accepts (header 1 2 ++ [tk NameK 2 2]) = false.
Proof. vm_compute. reflexivity. Qed.
Example misaligned_declarations :
  accepts (header 1 0 ++ [tk IntegerK 1 8] ++ header 2 1 ++ [tk NameK 2 9]) = false.
Proof. vm_compute. reflexivity. Qed.
Example crossed_delimiters :
  scan [tk LParen 1 0;tk LSquare 1 1;tk RParen 1 2;tk RSquare 1 3] 0 [] = None.
Proof. reflexivity. Qed.
Example unclosed_rhs :
  accepts (header 1 0 ++ [tk LParen 1 8;tk IntegerK 1 9]) = false.
Proof. reflexivity. Qed.
Example bare_closer : scan [tk RParen 1 0] 0 [] = None.
Proof. reflexivity. Qed.
Example duplicate_column : accepts (header 1 0 ++ [tk IntegerK 1 6]) = false.
Proof. reflexivity. Qed.
End ClefSubset.
