From ClefSpec.Parsing Require Import GroupArena TierArena NestedExpressions LocatedBinding NameIndex.
Import ListNotations Tiers.
Module DirectBinding.
Module N := NestedExpressions.
Definition classify (e:Groups.event N.lexeme) : option (Groups.event lexeme) := match e with
 | Groups.Open l=>Some(Groups.Open l) | Groups.Close r=>Some(Groups.Close r)
 | Groups.Text (N.Word w i _) =>if NameIndex.allowed w then Some(Groups.Text (Value i)) else None
 | Groups.Text (N.Mark op i before after) =>
   if N.additive op && before && after then None else
   Some(Groups.Text (Op (if N.additive op then 0 else 1) i))
 end.
Fixpoint positioned xs := match xs with
 | []=>Some [] | x::more=>match classify x,positioned more with
   | Some t,Some ts=>Some(t::ts) | _,_=>None end end.
Definition end_column (e:Groups.event N.lexeme) := match e with
 | Groups.Open c | Groups.Close c | Groups.Text (N.Mark _ c _ _) =>S c
 | Groups.Text (N.Word _ _ hi)=>hi end.
Definition read cuts body col :=
 match N.lex body col col [] true [] with Some xs=>match positioned xs with Some ts=>
   option_map (fun a=>(fold_left (fun _ e=>end_column e) xs col,a))
     (GroupArena.parse cuts [Left;Left] ts)
 | None=>None end | None=>None end.
Definition binding_with {T} read (last_col:T->nat) src :=
 let '(line,col,rest):=LocatedBinding.leading src 1 0 in
 LocatedBinding.inspect_header_using NameIndex.allowed None (fun _ _=>None)
   (ExpressionBinding.bind_rhs_with read last_col) line col rest.
Lemma binding_with_exact {T} read (last_col:T->nat) src :
 binding_with read last_col src=ExpressionBinding.parse_with read last_col src.
Proof.
 unfold binding_with,ExpressionBinding.parse_with.
 destruct (LocatedBinding.leading src 1 0) as [[line col] rest].
 unfold LocatedBinding.with_header,LocatedBinding.inspect_header,LocatedBinding.inspect_header_using.
 destruct (LocatedBinding.strip_bytes _ rest) as [after|];auto.
 destruct (LocatedBinding.take _ after) as [gap r].
 destruct (LocatedBinding.take _ r) as [name r'].
 destruct (LocatedBinding.take _ r') as [before tail].
 destruct (LocatedBinding.strip_bytes _ tail) as [eqtail|];auto.
 destruct (LocatedBinding.take _ eqtail);rewrite NameIndex.allowed_exact;reflexivity.
Qed.
Definition parse cuts := binding_with (read cuts) fst.
Theorem read_exact cuts body col hi a : read cuts body col=Some(hi,a) <->
 exists xs ts s w, N.lex body col col [] true []=Some xs /\ positioned xs=Some ts /\
 Groups.emit s=ts /\ GroupArena.tree_groups [Left;Left] s=Some w /\ a=encode w /\
 hi=fold_left (fun _ e=>end_column e) xs col.
Proof. unfold read. destruct (N.lex _ _ _ _ _ _) as [xs|] eqn:L.
 - destruct (positioned xs) as [ts|] eqn:P.
   + split.
     * destruct (GroupArena.parse _ _ _) as [b|] eqn:G;try discriminate.
       intros [= <- <-];apply GroupArena.parse_exact in G as [s [w [S [W A]]]].
       exists xs,ts,s,w;auto 9.
     * intros [x [y [s [w [[= <-] [H [S [W [-> ->]]]]]]]]];rewrite P in H;injection H as <-.
       assert (G:GroupArena.parse cuts [Left;Left] ts=Some(encode w)) by
         (apply GroupArena.parse_exact;eauto 7). rewrite G;reflexivity.
   + split;[discriminate|intros [? [? [? [? [[= <-] [E _]]]]]];congruence].
 - split;[discriminate|intros [? [? [? [? [E _]]]]];discriminate].
Qed.
(**md Typed leaves carry the source columns and either a fixed-width integer or
the spelling of a user decimal. Only unsigned *spellings* enter this layer.
The integer type itself can be signed or unsigned. Operators and parentheses
retain the same direct arena construction as identifier-only expressions. *)
Definition literal_leaf w lo hi : option N.term :=
 match N.push_word_using NameIndex.allowed N.initial w lo hi with
 | Some st => match N.current st with
   | Some (N.Atom (InfixActions.Number v) l h) => Some (N.Atom (InfixActions.Number v) l h)
   | Some (N.UserDecimal ds l h) => Some (N.UserDecimal ds l h)
   | _ => None end
 | None => None end.
Lemma literal_leaf_reference w lo hi t : literal_leaf w lo hi=Some t ->
 exists st, N.step N.initial (N.Word w lo hi)=Some st /\ N.current st=Some t.
Proof.
 unfold literal_leaf;rewrite (N.push_word_using_exact _ NameIndex.allowed_exact); cbn [N.step]. destruct (N.push_word _ _ _ _) as [st|];try discriminate.
 destruct (N.current st) as [v|] eqn:E;try discriminate.
 destruct v;try discriminate;try (destruct a;try discriminate);
 intros [= <-];exists st;auto.
Qed.

Definition typed_event (e:Groups.event N.lexeme) :=
 match e with
 | Groups.Text (N.Word w lo hi) =>
   if NameIndex.allowed w then Some (Groups.Text (Value lo),@None N.term)
   else option_map (fun v => (Groups.Text (Value lo),Some v)) (literal_leaf w lo hi)
 | _ => option_map (fun t => (t,None)) (classify e) end.
Fixpoint typed_stream xs : option (list (Groups.event lexeme) * list N.term) :=
 match xs with
 | [] => Some ([],[])
 | e::rest => match typed_event e,typed_stream rest with
   | Some (t,v),Some(ts,vs) => Some(t::ts,match v with Some v0=>v0::vs | None=>vs end)
   | _,_ => None end end.
(**md Each payload occupies exactly one lexical event, in source order.
A structural event contributes no payload. This judgment checks both output
streams together, including their multiplicities. *)
Inductive typed_events : list (Groups.event N.lexeme) -> list (Groups.event lexeme) -> list N.term -> Prop :=
| typed_empty : typed_events [] [] []
| typed_plain e t xs ts vs : typed_event e=Some(t,None) ->
    typed_events xs ts vs -> typed_events (e::xs) (t::ts) vs
| typed_literal e t v xs ts vs : typed_event e=Some(t,Some v) ->
    typed_events xs ts vs -> typed_events (e::xs) (t::ts) (v::vs).
Lemma typed_stream_exact xs ts vs : typed_stream xs=Some(ts,vs) <-> typed_events xs ts vs.
Proof.
 split.
 - revert ts vs; induction xs as [|e xs IH]; intros ts vs; cbn [typed_stream].
   + intros [= <- <-];constructor.
   + destruct (typed_event e) as [[t [v|]]|] eqn:E;try discriminate;
     destruct (typed_stream xs) as [[ys ws]|] eqn:S;try discriminate;
     intros [= <- <-].
     * apply typed_literal;[exact E|apply IH;reflexivity].
     * apply typed_plain;[exact E|apply IH;reflexivity].
 - induction 1;cbn [typed_stream];[reflexivity|rewrite H,IHtyped_events|rewrite H,IHtyped_events];reflexivity.
Qed.
(**md An attached sign may be part of an integer's range. A sign which
survives the compiler's word action gets its own unary node. In the binary
arena a unary node uses the sign column for both delimiter slots. *)
Definition signed_word o k w lo hi :=
 match N.push_word_using NameIndex.allowed (N.State [] None [(o,k)] []) w lo hi with
 | Some st => match N.current st with
   | Some v => match N.outer_signs st with
     | [] => Some ([Groups.Text (Value k)],Some v)
     | [_] => let group := [Groups.Open k;Groups.Text (Value lo);Groups.Close k] in
       match v with
       | N.Atom (InfixActions.Name _) _ _ => Some (group,None)
       | N.Atom (InfixActions.Number _) _ _ | N.UserDecimal _ _ _ => Some (group,Some v)
       | _ => None end
     | _ => None end
   | None => None end
 | None => None end.
Lemma signed_fold_reference o k w lo hi v :
 signed_word o k w lo hi=Some([Groups.Text(Value k)],Some v) ->
 exists st, N.push_word (N.State [] None [(o,k)] []) w lo hi=Some st /\
 N.current st=Some v /\ N.outer_signs st=[].
Proof.
 unfold signed_word. rewrite (N.push_word_using_exact _ NameIndex.allowed_exact). destruct (N.push_word _ _ _ _) as [st|] eqn:E;try discriminate.
 destruct (N.current st) as [t|] eqn:T;try discriminate.
 destruct (N.outer_signs st) as [|x [|y rest]] eqn:S;try discriminate.
 - intros [= <-];eauto.
 - destruct t;try discriminate. destruct a;discriminate.
Qed.
Definition prepend_typed (ts:list (Groups.event lexeme)) (p:option N.term)
 (tail:option (list (Groups.event lexeme)*list N.term)) :=
 option_map (fun '(rest,vs) => (ts++rest,match p with Some v=>v::vs | None=>vs end)) tail.
Definition sign_opens (ss:list (InfixActions.op*nat)) : list (Groups.event lexeme) :=
 map (fun oc => Groups.Open (snd oc)) (rev ss).
Definition sign_closes (ss:list (InfixActions.op*nat)) : list (Groups.event lexeme) :=
 map (fun oc => Groups.Close (snd oc)) ss.
Definition wrap_group (s:Groups.sequence lexeme) (oc:InfixActions.op*nat) :=
 Groups.Bracket Groups.Empty (snd oc) s (snd oc).
Definition wrap_tree t (oc:InfixActions.op*nat) := Fork (snd oc) t (Tip (snd oc)).
Lemma prefix_events ss s :
 Groups.emit (fold_left wrap_group ss s)=sign_opens ss ++ Groups.emit s ++ sign_closes ss.
Proof.
 revert s;induction ss as [|[o k] rest IH];intro s.
 - cbn;rewrite app_nil_r;reflexivity.
 - cbn [fold_left]. rewrite IH. unfold sign_opens,sign_closes,wrap_group.
   cbn [rev map snd Groups.emit app]. rewrite map_app. cbn [map snd].
   repeat rewrite <- app_assoc;reflexivity.
Qed.
Lemma prefix_meaning ss s t :
 GroupArena.tree_groups [Left;Left] s=Some t ->
 GroupArena.tree_groups [Left;Left] (fold_left wrap_group ss s)=Some (fold_left wrap_tree ss t).
Proof.
 revert s t;induction ss as [|[o k] rest IH];intros s t H;[exact H|].
 cbn [fold_left];apply IH. unfold GroupArena.tree_groups in H |- *.
 cbn [wrap_group snd GroupArena.collect].
 destruct (GroupArena.collect _ _ _ s) as [inside|];try discriminate.
 rewrite H;reflexivity.
Qed.
Theorem prefix_arena cuts ss s t :
 GroupArena.tree_groups [Left;Left] s=Some t ->
 GroupArena.parse cuts [Left;Left] (sign_opens ss++Groups.emit s++sign_closes ss)=
 Some (encode (fold_left wrap_tree ss t)).
Proof.
 intro H;apply GroupArena.parse_exact. exists (fold_left wrap_group ss s),(fold_left wrap_tree ss t).
 split;[apply prefix_events|split;auto using prefix_meaning].
Qed.
Fixpoint lower_signs (operand:bool) (pending:list (InfixActions.op*nat))
 (frames:list (list (InfixActions.op*nat))) xs :=
 match xs with
 | [] => match pending,frames with [],[]=>Some ([],[]) | _,_=>None end
 | e::rest =>
   match e with
   | Groups.Text (N.Mark o k _ _) =>
     if operand && N.additive o then lower_signs true ((o,k)::pending) frames rest
     else match pending,typed_event e with
       | [],Some(t,p) => prepend_typed [t] p (lower_signs true [] frames rest)
       | _,_ => None end
   | Groups.Open k =>
     prepend_typed (sign_opens pending++[Groups.Open k]) None
       (lower_signs true [] (pending::frames) rest)
   | Groups.Close k =>
     match pending,frames with
     | [],ss::outer => prepend_typed (Groups.Close k::sign_closes ss) None
                         (lower_signs false [] outer rest)
     | _,_=>None end
   | Groups.Text (N.Word w lo hi) =>
     match pending with
     | [] => match typed_event e with Some(t,p) =>
               prepend_typed [t] p (lower_signs false [] frames rest)
             | None=>None end
     | (o,k)::outer => match signed_word o k w lo hi with
       | Some(ts,p) => prepend_typed (sign_opens outer++ts++sign_closes outer) p
                        (lower_signs false [] frames rest)
       | None=>None end end end end.
Definition signed_stream operand := lower_signs operand [] [].
Definition read_typed cuts body col :=
 match N.lex body col col [] true [] with
 | Some xs => match signed_stream true xs with
   | Some(ts,vs) => option_map (fun a=>(fold_left (fun _ e=>end_column e) xs col,(a,vs)))
                      (GroupArena.parse cuts [Left;Left] ts)
   | None=>None end
 | None=>None end.
Definition parse_typed cuts := binding_with (read_typed cuts) fst.
Theorem read_typed_exact cuts body col hi a vs :
 read_typed cuts body col=Some(hi,(a,vs)) <->
 exists xs ts s w, N.lex body col col [] true []=Some xs /\ signed_stream true xs=Some(ts,vs) /\
 Groups.emit s=ts /\ GroupArena.tree_groups [Left;Left] s=Some w /\ a=encode w /\
 hi=fold_left (fun _ e=>end_column e) xs col.
Proof.
 unfold read_typed. destruct (N.lex _ _ _ _ _ _) as [xs|] eqn:L.
 - destruct (signed_stream true xs) as [[ts payload]|] eqn:P.
   + split.
     * destruct (GroupArena.parse _ _ _) as [b|] eqn:G;try discriminate.
       intros [= <- <- <-];apply GroupArena.parse_exact in G as [s [w [S [W A]]]].
       exists xs,ts,s,w;auto 9.
     * intros [x [y [s [w [[= <-] [H [S [W [-> ->]]]]]]]]];rewrite P in H;injection H as <- <-.
       assert (G:GroupArena.parse cuts [Left;Left] ts=Some(encode w)) by
         (apply GroupArena.parse_exact;eauto 7). rewrite G;reflexivity.
   + split;[discriminate|intros [? [? [? [? [[= <-] [E _]]]]]];congruence].
 - split;[discriminate|intros [? [? [? [? [E _]]]]];discriminate].
Qed.
End DirectBinding.
