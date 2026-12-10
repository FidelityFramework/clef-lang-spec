From ClefSpec.Parsing Require Export LocatedBinding.
Import ListNotations LocatedBinding LiteralPayload.LiteralPayload.
Module BindingDiagnostics.
Record diagnostic := Diag { code:nat; location:span }.
Inductive event := Open (where_:span) | Close.
Definition point := (nat*nat*nat)%type.
Fixpoint position (src:list nat) l c after_cr : list point :=
  match src with []=>[] | h::t => (h,l,c)::
    (if h=?13 then position t (S l) 0 true else if h=?10 then
        position t (if after_cr then l else S l) 0 false else position t l (S c) false) end.
Fixpoint events (points:list point) depth (line_comment:bool) : list event :=
  match points with
  | []=>[]
  | (h,l,c)::more =>
    if line_comment then events more depth (negb ((h=?10)||(h=?13))) else
    match h,more with
    | 40,(42,_,_)::rest => Open (Span l c (c+2)) :: events rest (S depth) false
    | 42,(41,_,_)::rest => Close :: events rest (pred depth) false
    | 47,(47,_,_)::rest => events rest depth (depth=?0)
    | _,_ => events more depth false end end.
Fixpoint unmatched es (stack:list span) :=
  match es with []=>stack | Open r::more=>unmatched more (r::stack)
  | Close::more=>unmatched more (tl stack) end.
Definition oldest (stack:list span) := hd_error (rev stack).
Definition comment_diagnostics es :=
  match oldest (unmatched es []) with Some r=>[Diag 516 r] | None=>[] end.
Lemma unmatched_app xs ys stack : unmatched (xs++ys) stack = unmatched ys (unmatched xs stack).
Proof. revert stack;induction xs as [|[r|] t IH]; intro;cbn;auto. Qed.
Inductive balanced : list event -> Prop :=
| empty : balanced []
| pair r inner rest : balanced inner -> balanced rest -> balanced (Open r::inner++Close::rest).
Lemma balanced_stack es : balanced es -> forall s, unmatched es s=s.
Proof. induction 1;intro;cbn;auto. rewrite unmatched_app,IHbalanced1;cbn;auto. Qed.
(**md **After balanced leading trivia, a still-open outer comment is reported
at its own opening delimiter regardless of additional nested openings.** *)
Theorem outer_error pre r nested tail :
  balanced pre -> balanced tail ->
  comment_diagnostics (pre ++ Open r::map Open nested ++ tail) = [Diag 516 r].
Proof.
  intros P T. unfold comment_diagnostics. rewrite unmatched_app,(balanced_stack _ P).
  cbn. rewrite unmatched_app,(balanced_stack _ T).
  assert (H:forall xs acc, unmatched (map Open xs) acc=rev xs++acc).
  { induction xs;intro;cbn;[reflexivity|]. rewrite IHxs,<-app_assoc;reflexivity. }
  rewrite H. unfold oldest. rewrite rev_app_distr. reflexivity.
Qed.
Definition assess l numeric_col (raw_digits suf:list nat) signed negative w n first rest :=
  let e := numeric_col+(length raw_digits + (length suf-length rest)) in
  match trivia rest 0 false with
  | Outside => None
  | _ => Some ((if within signed (negative && minimum_spelling w first) w n then []
               else [Diag (BindingAst.range_code signed w) (Span l numeric_col e)]) ++
               comment_diagnostics (events (position rest l e false) 0 false)) end.
Definition number_errors l rc neg raw :=
  match raw with
  | []=>None
  | c::ds => if digit c then
    let '(digits,suf) := take digit ds in
    let '(n,_) := read_digits (val c) ds in
    match suffix suf with Some (signed,w,rest)=>assess l rc (c::digits) suf signed neg w n c rest
    | None=>None end else None end.
Definition rhs (_:list nat) l (_ _ _:nat) rc raw :=
  match raw with 45::more=>number_errors l (S rc) true more | _=>number_errors l rc false raw end.
Definition parse src := let '(l,c,rest):=leading src 1 0 in
  inspect_header None (fun line ec=>Some [Diag 10 (Span line ec (ec+2))]) rhs l c rest.
(**md **The range diagnostic spans the decimal spelling and suffix, excluding
the adjacent sign and trailing trivia.** On inputs with both a numeric and
a comment error the numeric diagnostic precedes the comment diagnostic. *)
Theorem number_exact l rc neg c digits suf signed w rest :
  digit c=true -> Forall (fun b=>digit b=true) digits -> boundary suf ->
  suffix suf=Some(signed,w,rest) ->
  number_errors l rc neg ((c::digits)++suf) =
    assess l rc (c::digits) suf signed neg w (decimal (c::digits)) c rest.
Proof. intros C D B S. cbn [app number_errors]. rewrite C,(take_exact _ _ _ D B),
 (read_digits_exact _ _ D B),S. reflexivity. Qed.
End BindingDiagnostics.


