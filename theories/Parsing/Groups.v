From ClefSpec.Parsing Require Export InfixActions.
Import ListNotations.
Module Groups.
(**md A delimiter groups an ordered sequence and records both delimiter
columns. The representation builds at the right-hand end so a new token or
completed group takes one constructor. *)
Inductive event (A:Type) := Text (x:A) | Open (col:nat) | Close (col:nat).
Arguments Text {A}. Arguments Open {A}. Arguments Close {A}.
Inductive sequence (A:Type) :=
| Empty
| Snoc (previous:sequence A) (x:A)
| Bracket (previous:sequence A) (left:nat) (inside:sequence A) (right:nat).
Arguments Empty {A}. Arguments Snoc {A}. Arguments Bracket {A}.
Fixpoint emit {A} (s:sequence A) : list (event A) := match s with
  | Empty => [] | Snoc p x => emit p ++ [Text x]
  | Bracket p l inner r => emit p ++ Open l :: emit inner ++ [Close r] end.
Fixpoint append {A} (s pre:sequence A) := match s with
  | Empty => pre | Snoc p x => Snoc (append p pre) x
  | Bracket p l inner r => Bracket (append p pre) l inner r end.
Fixpoint run {A} (xs:list (event A)) (stack:list (nat*sequence A)) (acc:sequence A) :=
  match xs with
  | [] => match stack with [] => Some acc | _ => None end
  | Text x :: rest => run rest stack (Snoc acc x)
  | Open l :: rest => run rest ((l,acc)::stack) Empty
  | Close r :: rest => match stack with
      | [] => None | (l,pre)::more => run rest more (Bracket pre l acc r) end end.
Lemma append_empty {A} (s:sequence A) : append s Empty = s.
Proof. induction s; cbn; congruence. Qed.
Lemma run_emit {A} (s:sequence A) : forall rest stack pre,
  run (emit s ++ rest) stack pre = run rest stack (append s pre).
Proof.
  induction s as [|p IH x|p IH l inner H r]; intros; cbn [emit append]; auto.
  - rewrite <- app_assoc,IH. reflexivity.
  - rewrite <- app_assoc,IH. cbn [app run]. rewrite <- app_assoc,H,append_empty. reflexivity.
Qed.
Fixpoint flatten_stack {A} (stack:list (nat*sequence A)) acc : list (event A) :=
  match stack with [] => acc | (l,pre)::more => flatten_stack more (emit pre ++ Open l::acc) end.
Lemma flatten_app {A} (stack:list (nat*sequence A)) pre rest :
  flatten_stack stack (pre++rest) = flatten_stack stack pre ++ rest.
Proof. revert pre. induction stack as [|[l s] ss IH]; intro pre; cbn; auto.
  rewrite <- IH, <- app_assoc. reflexivity. Qed.
Lemma run_lossless {A} xs stack pre (s:sequence A) :
  run xs stack pre = Some s -> emit s = flatten_stack stack (emit pre) ++ xs.
Proof.
  revert stack pre. induction xs as [|[x|l|r] xs IH]; intros stack pre H; cbn [run] in H.
  - destruct stack; try discriminate. injection H as <-. cbn. rewrite app_nil_r. reflexivity.
  - specialize (IH _ _ H). rewrite IH. cbn [emit]. rewrite flatten_app, <- app_assoc. reflexivity.
  - specialize (IH _ _ H). rewrite IH. cbn [flatten_stack emit].
    change (Open l :: []) with ([Open l]:list (event A)). rewrite flatten_app, <- app_assoc. reflexivity.
  - destruct stack as [|[l p] ss]; try discriminate. specialize (IH _ _ H).
    rewrite IH. cbn [emit flatten_stack].
    replace (emit p ++ Open l :: emit pre ++ [Close r])
      with ((emit p ++ Open l::emit pre) ++ [Close r]) by (rewrite <- app_assoc; reflexivity).
    rewrite flatten_app, <- app_assoc. reflexivity.
Qed.
(**md **A sequence of positioned tokens decodes to a nested syntax precisely
when that syntax emits the original tokens.** Both directions include all
source positions. Unbalanced inputs have no representing sequence. *)
Theorem grouping_exact {A} xs (s:sequence A) : run xs [] Empty = Some s <-> emit s = xs.
Proof.
  split; [apply run_lossless|]. intros <-.
  rewrite <- (app_nil_r (emit s)),run_emit,append_empty. reflexivity.
Qed.
End Groups.
