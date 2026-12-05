From Stdlib Require Import List Arith Bool Lia Ascii String.
From ClefSpec.Parsing Require Export BindingActions.
Import ListNotations LiteralPayload.LiteralPayload.
Module LocatedBinding.
Local Notation len := List.length.

Definition upper c := (65 <=? c) && (c <=? 90).
Definition initial c := letter c || (c =? 95).
Definition continuation c := initial c || digit c || (c =? 39).
Definition bytes (s:string) := map nat_of_ascii (list_ascii_of_string s).
Definition reserved := map bytes
  ["_";"abstract";"and";"as";"assert";"base";"begin";"class";"const";"default";"delegate";"do";"done";"downcast";"downto";"elif";"else";"end";"exception";"extern";"false";"finally";"for";"fun";"function";"global";"if";"in";"inherit";"inline";"interface";"internal";"lazy";"let";"match";"member";"module";"mutable";"namespace";"new";"not";"null";"of";"open";"or";"override";"private";"public";"rec";"return";"sig";"static";"struct";"then";"to";"true";"try";"type";"upcast";"use";"val";"void";"when";"while";"with";"yield";"land";"lor";"lsl";"lsr";"lxor";"asr";"mod";"atomic";"break";"checked";"component";"constraint";"constructor";"continue";"eager";"event";"external";"fixed";"functor";"include";"method";"mixin";"object";"parallel";"process";"protected";"pure";"sealed";"tailcall";"trait";"virtual";"volatile"]%string.
Definition allowed name :=
  match name with
  | [] | 95::95::_ => false
  | c::_ => initial c && negb (if in_dec (list_eq_dec Nat.eq_dec) name reserved then true else false)
  end.
Fixpoint take (p:nat->bool) (src:list nat) : list nat * list nat :=
  match src with
  | [] => ([],[])
  | c::cs => if p c then let '(h,t) := take p cs in (c::h,t) else ([],src)
  end.
Lemma take_exact p h t : Forall (fun c => p c = true) h ->
  (match t with [] => True | c::_ => p c = false end) -> take p (h++t) = (h,t).
Proof. intros H T. induction H; cbn; [destruct t; cbn; [|rewrite T]|rewrite H,IHForall]; reflexivity. Qed.
Definition space c := c =? 32.
Fixpoint leading (src:list nat) (line col:nat) : nat * nat * list nat :=
  match src with
  | 10::xs => leading xs (S line) 0
  | 13::10::xs => leading xs (S line) 0
  | 32::xs => leading xs line (S col)
  | _ => (line,col,src) end.

Record span := Span { row:nat; start:nat; stop:nat }.
Record located := Located { name:list nat; long_pattern:bool; value:BindingAst.expr;
  declaration:span; keyword:span; identifier:span; equals_sign:span;
  expression:span; constant:span; operator:option span }.
Inductive result := Bound (b:located) | Error (code:nat) | Outside.
Definition locate name rhs line col namecol eqcol rhscol endcol :=
  let unary := match rhs with BindingAst.UnaryNegation _ => true | _ => false end in
  Located name (upper (hd 0 name)) rhs (Span line col endcol) (Span line col (col+3))
    (Span line namecol (namecol+len name)) (Span line eqcol (S eqcol))
    (Span line rhscol endcol) (Span line (if unary then S rhscol else rhscol) endcol)
    (if unary then Some (Span line rhscol (S rhscol)) else None).
Definition finish name line col nc ec rc raw :=
  let unsigned := match raw with h::t => if h =? 45 then t else raw | [] => [] end in
  let '(_,suf) := take digit unsigned in
  match suffix suf, BindingAst.parse (prefix ++ raw) with
  | Some (_,_,rest), BindingAst.LetX rhs =>
      Bound (locate name rhs line col nc ec rc (rc + (len raw - len rest)))
  | _, BindingAst.Diagnostic code => Error code | _,_ => Outside end.
Definition glued (after raw:list nat) :=
  match after, raw with [], h::_ => (h =? 45) || (h =? 43) | _,_ => false end.
Fixpoint strip_bytes (pattern src:list nat) : option (list nat) :=
  match pattern,src with
  | [],_ => Some src
  | p::ps,c::cs => if p =? c then strip_bytes ps cs else None
  | _,_ => None end.
Lemma strip_bytes_exact pattern src rest :
  strip_bytes pattern src=Some rest <-> src=pattern++rest.
Proof.
 revert src;induction pattern as [|p ps IH];intros [|c cs];cbn;try congruence;
 try (split;congruence).
 destruct (p =? c) eqn:E.
 - apply Nat.eqb_eq in E;subst;rewrite IH;split;congruence.
 - apply Nat.eqb_neq in E;split;congruence.
Qed.
Definition inspect_header_using {A:Type} (allow:list nat->bool) (outside:A) (glued_sign:nat->nat->A) (accept:list nat -> nat -> nat -> nat -> nat -> nat -> list nat -> A) line col src : A :=
  match strip_bytes [108;101;116;32] src with
  | Some after =>
    let '(gap,r) := take space after in
    let '(name,r) := take continuation r in
    let '(before,r) := take space r in
    match strip_bytes [61] r with
    | Some rest =>
      let '(after_eq,raw) := take space rest in
      let nc := col+4+len gap in let ec := nc+len name+len before in
      if allow name then if glued after_eq raw then glued_sign line ec else accept name line col nc ec (ec+1+len after_eq) raw else outside
    | _ => outside end
  | _ => outside end.
Definition inspect_header {A:Type} := @inspect_header_using A allowed.
Definition with_header {A:Type} (outside glued_sign:A) := @inspect_header A outside (fun _ _ => glued_sign).
Definition parse_at := with_header Outside (Error 10) finish.
Definition parse src := let '(line,col,rest) := leading src 1 0 in parse_at line col rest.

(**md A source after leading trivia consists of a keyword, a variable name,
an equals sign and a literal on one line. Fields use one-based lines and
half-open, zero-based columns. Signed constants include their sign. For an
unsigned unary application the operator and operand get distinct ranges. *)
Definition header gap name before after raw :=
  [108;101;116;32] ++ gap ++ name ++ before ++ [61] ++ after ++ raw.
Lemma with_header_exact {Result:Type} (outside glued_sign:Result) accept line col gap name before after raw :
  Forall (fun c => space c = true) gap ->
  (match name with [] => False | c::_ => space c = false end) ->
  Forall (fun c => continuation c = true) name ->
  Forall (fun c => space c = true) before ->
  Forall (fun c => space c = true) after ->
  (match raw with [] => False | c::_ => space c = false end) ->
  allowed name = true -> glued after raw = false ->
  let nc := col+4+len gap in let ec := nc+len name+len before in
  with_header outside glued_sign accept line col (header gap name before after raw) =
  accept name line col nc ec (ec+1+len after) raw.
Proof.
  intros G N I B A R OK Glue nc ec. unfold header. cbn [app with_header inspect_header inspect_header_using strip_bytes Nat.eqb].
  rewrite (take_exact space gap _ G). 2: { destruct name; [contradiction|exact N]. }
  rewrite (take_exact continuation name).
  2: exact I.
  2: { destruct before; [reflexivity|]. inversion B; subst.
       unfold space in *. apply Nat.eqb_eq in H1. subst. reflexivity. }
  rewrite (take_exact space before _ B). 2: reflexivity.
  rewrite (take_exact space after _ A). 2: { destruct raw; [contradiction|exact R]. }
  rewrite OK,Glue. reflexivity.
Qed.
Lemma header_exact line col gap name before after raw :
  Forall (fun c => space c = true) gap ->
  (match name with [] => False | c::_ => space c = false end) ->
  Forall (fun c => continuation c = true) name ->
  Forall (fun c => space c = true) before ->
  Forall (fun c => space c = true) after ->
  (match raw with [] => False | c::_ => space c = false end) ->
  allowed name = true -> glued after raw = false ->
  let nc := col+4+len gap in let ec := nc+len name+len before in
  parse_at line col (header gap name before after raw) =
  finish name line col nc ec (ec+1+len after) raw.
Proof. apply with_header_exact. Qed.

(**md **Every supported named binding preserves the exact identifier, source
ranges and typed expression of its selected grammar actions.** The leading
scanner supplies the source line and keyword column. The end column excludes
trailing trivia, even when the trivia continues across lines. *)
Theorem located_derivation src line col gap name before after c ds suf negative signed w rest :
  let raw := (if negative : bool then [45] else []) ++ (c::ds) ++ suf in
  let nc := col+4+len gap in let ec := nc+len name+len before in
  let rc := ec+1+len after in
  leading src 1 0 = (line,col,header gap name before after raw) ->
  Forall (fun b => space b = true) gap ->
  (match name with [] => False | h::_ => space h = false end) ->
  Forall (fun b => continuation b = true) name ->
  Forall (fun b => space b = true) before -> Forall (fun b => space b = true) after ->
  glued after raw = false -> allowed name = true -> digit c = true -> Forall (fun b => digit b = true) ds ->
  boundary suf -> suffix suf = Some (signed,w,rest) -> trivia rest 0 false = Valid ->
  within signed (negative && minimum_spelling w c) w (decimal (c::ds)) = true ->
  exists rhs,
    parse src = Bound (locate name rhs line col nc ec rc (rc+(len raw-len rest))) /\
    ClefGrammar.accepts_trace ClefProductions.rules (BindingShapes.tokens negative signed w)
       ClefProductions.implementationFile (BindingShapes.trace negative signed w) = true /\
    BindingActions.reduce_trace (BindingShapes.trace negative signed w)
       (BindingActions.token_value negative signed (decimal (c::ds))) = Some rhs.
Proof.
  intros raw nc ec rc H G N I B A Glue OK C D T Suf Tr W.
  destruct (BindingActions.raw_binding_derivation _ _ _ _ _ _ _ C D T Suf Tr W) as [rhs [P [Q E]]].
  exists rhs. split; [|auto]. unfold parse. rewrite H.
  assert (Sp : space c = false) by (unfold space; apply Nat.eqb_neq; intro Eq; subst; discriminate).
  rewrite header_exact by (auto; unfold raw; destruct negative; simpl; auto).
  unfold finish. fold raw in P. rewrite P.
  assert (Take : take digit ((c::ds)++suf) = (c::ds,suf)).
  { apply take_exact; [constructor; auto|exact T]. }
  assert (M : (c =? 45) = false) by (apply Nat.eqb_neq; intro Eq; subst; discriminate).
  destruct negative; unfold raw; cbn [app]; [change (45 =? 45) with true|rewrite M].
  all: cbn iota. all: change (take digit (c :: ds ++ suf)) with (take digit ((c::ds)++suf)); rewrite Take,Suf; reflexivity.
Qed.
(**md Spaces advance one column. Both LF and CRLF advance exactly one line.
The relation counts bytes independently of the executable leading scanner. *)
Inductive advance : list nat -> nat -> nat -> nat -> nat -> Prop :=
| done l k : advance [] l k l k
| blank xs l k l' k' : advance xs l (S k) l' k' -> advance (32::xs) l k l' k'
| lf xs l k l' k' : advance xs (S l) 0 l' k' -> advance (10::xs) l k l' k'
| crlf xs l k l' k' : advance xs (S l) 0 l' k' -> advance (13::10::xs) l k l' k'.
Theorem leading_position ws l k l' k' : advance ws l k l' k' ->
  forall rest, leading (ws ++ 108::rest) l k = (l',k',108::rest).
Proof. induction 1; intro rest; [reflexivity|apply IHadvance..]. Qed.

Definition slice (source:list nat) (r:span) :=
  firstn (stop r - start r) (skipn (start r) source).
Lemma slice_append pre data post l :
  slice (pre ++ data ++ post) (Span l (len pre) (len pre + len data)) = data.
Proof.
  unfold slice; cbn [start stop]. replace (len pre + len data - len pre) with (len data) by lia. rewrite skipn_app,
    skipn_all, Nat.sub_diag. cbn [app skipn]. rewrite firstn_app,firstn_all,Nat.sub_diag.
  rewrite app_nil_r. reflexivity.
Qed.

(**md **Slicing the physical line at the identifier range recovers its exact bytes.** *)
Theorem identifier_slice indent gap name before after raw rhs l ec rc endcol :
  let nc := len indent + 4 + len gap in
  slice (indent ++ header gap name before after raw)
    (identifier (locate name rhs l (len indent) nc ec rc endcol)) = name.
Proof.
  intros nc. cbn [identifier locate]. unfold header.
  change (slice (indent ++ [108;101;116;32] ++ gap ++ name ++ before ++ [61] ++ after ++ raw)
     (Span l nc (nc + len name)) = name).
  set (pre := indent ++ [108;101;116;32] ++ gap).
  assert (E : len pre = nc) by (unfold pre,nc; rewrite !length_app; simpl; lia).
  rewrite <- E. transitivity (slice (pre ++ name ++ (before ++ [61] ++ after ++ raw)) (Span l (len pre) (len pre + len name))); [|apply slice_append].
  unfold pre. rewrite !app_assoc. reflexivity.
Qed.
(**md **The expression range recovers the literal spelling and excludes its trailing trivia.** *)
Theorem expression_slice pre spelling rest name rhs l col nc ec :
  let rc := len pre in let raw := spelling ++ rest in
  slice (pre ++ raw)
    (expression (locate name rhs l col nc ec rc (rc+(len raw-len rest)))) = spelling.
Proof.
  intros rc raw. cbn [expression locate]. unfold rc,raw.
  rewrite length_app. replace (len spelling + len rest - len rest) with (len spelling) by lia.
  apply slice_append.
Qed.

(**md **Unary negation separates the minus byte from the typed unsigned constant.** *)
Theorem unary_slices pre digits rest name arg l col nc ec :
  let rc := len pre in let b := locate name (BindingAst.UnaryNegation arg) l col nc ec rc
    (rc+1+len digits) in
  operator b = Some (Span l rc (S rc)) /\
  slice (pre ++ 45::digits ++ rest) (Span l rc (S rc)) = [45] /\
  slice (pre ++ 45::digits ++ rest) (constant b) = digits.
Proof.
  intros rc b. split; [reflexivity|]. split.
  - replace (S rc) with (rc+len [45]) by (simpl; lia).
    exact (slice_append pre [45] (digits++rest) l).
  - unfold b. cbn [constant locate]. pose proof (slice_append (pre++[45]) digits rest l) as E.
    rewrite length_app in E. cbn [List.length] in E. rewrite <- app_assoc in E.
    unfold rc. replace (S (len pre)) with (len pre + 1) by lia. exact E.
Qed.
End LocatedBinding.











