From ClefSpec.Parsing Require Import TierArena GroupArena DirectBinding NameIndex NestedExpressions.
Import ListNotations Tiers.
Module ApplicationArena.
Module D := DirectBinding.
Module N := NestedExpressions.
Definition signs := list (InfixActions.op*nat).
Record context := Context { occupied:bool; outer:signs; adjacent:option nat }.
Definition empty := Context false [] None.
Definition open_atom tag st ss name_end :=
 let op := if occupied st then [Groups.Text (Op 2 tag)] else [] in
 (op++D.sign_opens ss,
  Context true (if occupied st then outer st else ss) (if occupied st then name_end else None),
  if occupied st then D.sign_closes ss else []).
Definition word ss w lo hi :=
 match ss with
 | [] => match D.typed_event (Groups.Text (N.Word w lo hi)) with
   | Some (t,p) => Some(t,p,ss,match p with None=>Some hi | _=> None end)
   | None=>None end
 | _ => match N.push_word_using NameIndex.allowed (N.State [] None ss []) w lo hi with
   | Some st => match N.current st with
     | Some (N.Atom (InfixActions.Name _) l h) =>
         Some(Groups.Text(Value l),None,N.outer_signs st,Some h)
     | Some (N.Atom (InfixActions.Number n) l h) =>
         Some(Groups.Text(Value l),Some(N.Atom (InfixActions.Number n) l h),N.outer_signs st,None)
     | Some (N.UserDecimal ds l h) =>
         Some(Groups.Text(Value l),Some(N.UserDecimal ds l h),N.outer_signs st,None)
     | _=>None end
   | None=>None end end.
Definition glued st k := match adjacent st with Some h=>h=?k | None=>false end.
Fixpoint lower tag st (pending:signs) (frames:list(context*list(Groups.event lexeme))) xs :=
 match xs with
 | [] => match pending,frames with [],[]=>if occupied st then Some(D.sign_closes (outer st),[]) else None
                            | _,_=>None end
 | e::rest => match e with
   | Groups.Text (N.Mark o k before after) =>
     if N.additive o && (negb (occupied st) || before && after ||
                         match pending with []=>false | _=>true end)
     then lower tag st ((o,k)::pending) frames rest
     else match occupied st,pending,D.classify e with
       | true,[],Some t=>D.prepend_typed (D.sign_closes (outer st)++[t]) None
                         (lower tag empty [] frames rest)
       | _,_,_=>None end
   | Groups.Text (N.Word w lo hi) => match word pending w lo hi with
     | Some(t,p,ss,h) => let '(prefix,next,close):=open_atom tag st ss h in
            D.prepend_typed (prefix++t::close) p (lower tag next [] frames rest)
     | None=>None end
   | Groups.Open k =>
     if glued st k then None else
     let '(prefix,next,close):=open_atom tag st pending None in
     D.prepend_typed (prefix++[Groups.Open k]) None (lower tag empty [] ((next,close)::frames) rest)
   | Groups.Close k => match occupied st,pending,frames with
     | true,[],(parent,close)::above => D.prepend_typed (D.sign_closes (outer st)++Groups.Close k::close) None
                                        (lower tag parent [] above rest)
     | _,_,_=>None end end end.
Definition levels := [Left;Left;Left].
Definition read cuts body col :=
 match N.lex body col col [] true [] with
 | Some xs => let hi:=fold_left (fun _ e=>D.end_column e) xs col in
   match lower (S hi) empty [] [] xs with
   | Some(ts,vs)=>option_map (fun a=>(hi,(a,vs))) (GroupArena.parse cuts levels ts)
   | None=>None end
 | None=>None end.
Definition parse cuts := D.binding_with (read cuts) fst.
(**md The implicit application operator has the highest left-associative
tier. Its arena tag is one beyond the RHS end column. Real operators and
delimiters retain their source columns. *)
Theorem read_exact cuts body col hi a vs :
 read cuts body col=Some(hi,(a,vs)) <->
 exists xs ts s w, N.lex body col col [] true []=Some xs /\
 hi=fold_left (fun _ e=>D.end_column e) xs col /\ lower (S hi) empty [] [] xs=Some(ts,vs) /\
 Groups.emit s=ts /\ GroupArena.tree_groups levels s=Some w /\ a=encode w.
Proof.
 unfold read;destruct (N.lex _ _ _ _ _ _) as [xs|] eqn:L.
 - set (h:=fold_left _ xs col). destruct (lower (S h) empty [] [] xs) as [[ts payload]|] eqn:P.
   + split.
     * destruct (GroupArena.parse _ _ _) as [b|] eqn:G;try discriminate.
       intros [= <- <- <-];apply GroupArena.parse_exact in G as [s [w [E [T A]]]].
       exists xs,ts,s,w;auto 8.
     * intros [x [y [s [w [[= <-] [-> [H [E [T ->]]]]]]]]].
       fold h in H;rewrite P in H;injection H as <- <-.
       assert (G:GroupArena.parse cuts levels ts=Some(encode w)) by (apply GroupArena.parse_exact;eauto 7).
       rewrite G;reflexivity.
   + split;[discriminate|intros [? [? [? [? [[= <-] [-> [H _]]]]]]];fold h in H;congruence].
 - split;[discriminate|intros [? [? [? [? [F _]]]]];discriminate].
Qed.
(**md For an arbitrary sequence of identifier arguments, each scalar word action
constructs one left application. The direct frontend emits a positioned tier-2
operator for that same action. The following results quantify over chain length,
names and source columns. *)
Record identifier := Id { spelling:list nat; lo:nat; hi:nat }.
Definition valid x := NameIndex.allowed (spelling x)=true /\
 forallb LocatedBinding.continuation (spelling x)=true.
Definition lex_id x := N.Word (spelling x) (lo x) (hi x).
Definition atom x := N.Atom (InfixActions.Name (spelling x)) (lo x) (hi x).
Definition apply_ids := fold_left (fun t x=>N.App t (atom x)).
Lemma scalar_identifier_chain args : Forall valid args -> forall seq fn,
 N.interpret seq=Some(N.State [] (Some fn) [] []) ->
 N.interpret (fold_left (fun s x=>Groups.Snoc s (lex_id x)) args seq)=
 Some(N.State [] (Some(apply_ids args fn)) [] []).
Proof.
 induction 1 as [|x args [A C] V IH];intros seq fn E;[exact E|].
 cbn [fold_left apply_ids];apply IH. cbn [N.interpret];rewrite E.
 unfold lex_id,N.step,N.push_word,N.push_word_using.
 rewrite <- NameIndex.allowed_exact,A,C;reflexivity.
Qed.
Definition argument_tokens tag x := [Groups.Text(Op 2 tag);Groups.Text(Value(lo x))].
Lemma direct_identifier_chain tag args : Forall valid args -> forall previous,
 lower tag (Context true [] previous) [] [] (map (fun x=>Groups.Text(lex_id x)) args)=
 Some(flat_map (argument_tokens tag) args,[]).
Proof.
 induction 1 as [|x args [A C] V IH];intro previous;[reflexivity|].
 cbn [map lower lex_id word D.typed_event];rewrite A.
 cbn [open_atom occupied outer];rewrite IH;reflexivity.
Qed.
Definition chain_word tag h args :=
 Value h :: flat_map (fun x=>[Op 2 tag;Value(lo x)]) args.
Definition app_tree tag := fold_left (fun t x=>Fork tag t (Tip(lo x))).
Lemma lift_tier a levels0 w t : phrase levels0 w t -> phrase (a::levels0) (map lift w) t.
Proof.
 intro H;cbn [phrase];exists w,[],t,[];split;[unfold stitch;cbn;rewrite app_nil_r;reflexivity|].
 split;[exact H|];split;[constructor|destruct a;reflexivity].
Qed.
Lemma application_phrase tag h args :
 phrase levels (chain_word tag h args) (app_tree tag args (Tip h)).
Proof.
 set (parts:=map (fun x=>(tag,[Value(lo x)])) args).
 set (trees:=map (fun x=>(tag,Tip(lo x))) args).
 assert (base:phrase [Left] (stitch [Value h] parts) (app_tree tag args (Tip h))).
 { cbn [phrase];exists [Value h],parts,(Tip h),trees.
   split;[reflexivity|];split;[exists h;auto|];split.
   - unfold parts,trees;induction args;cbn;constructor;auto. split;[reflexivity|];exists (lo a);auto.
   - unfold trees,app_tree,assemble. generalize (Tip h);induction args;cbn;auto. }
 pose proof (lift_tier Left _ _ _ (lift_tier Left _ _ _ base)) as P.
 replace (chain_word tag h args) with (map lift (map lift (stitch [Value h] parts)));[exact P|].
 clear P base trees;unfold chain_word,stitch,parts;clear parts;cbn;f_equal.
 induction args as [|x xs IH];cbn;auto. rewrite IH;reflexivity.
Qed.
Module G := GroupArena.
Fixpoint renumber i xs := match xs with []=>[] | x::rest=>
 Id (spelling x) i (hi x)::renumber (S(S i)) rest end.
Definition slots tag xs := flat_map (fun x=>[G.mark 2 tag;G.value(Tip(lo x))]) xs.
Lemma argument_ordinals tag args : forall i,
 G.tokens (slots tag args) i=
 flat_map (fun x=>[Op 2 tag;Value(lo x)]) (renumber (S i) args).
Proof. induction args;intros;cbn;auto. rewrite IHargs;reflexivity. Qed.
Lemma argument_fetch tag args j x :
 nth_error args j=Some x -> G.fetch (Tip 0) (slots tag args) (S(2*j))=Tip(lo x).
Proof.
 revert j;induction args as [|a rest IH];intros [|j] H;try discriminate.
 - injection H as <-;reflexivity.
 - change (G.fetch (Tip 0) (slots tag rest) (Nat.pred (2*S j))=Tip(lo x)).
   replace (Nat.pred (2*S j)) with (S(2*j)) by lia. apply IH,H.
Qed.
Lemma relocate_args tag env args : forall i t,
 (forall j x, nth_error args j=Some x -> env (i+2*j)=Tip(lo x)) ->
 TierArena.substitute env (app_tree tag (renumber i args) t)=
 app_tree tag args (TierArena.substitute env t).
Proof.
 induction args as [|a rest IH];intros i t H;[reflexivity|].
 cbn [app_tree renumber fold_left lo]. rewrite IH.
 - cbn [TierArena.substitute]. specialize (H 0 a eq_refl);rewrite Nat.add_0_r in H.
   rewrite H;reflexivity.
 - intros j x E;replace (S(S i)+2*j) with (i+2*S j) by lia;apply H;exact E.
Qed.
Lemma meaning_chain tag h args :
 G.meaning levels (G.value(Tip h)::slots tag args)=Some(app_tree tag args (Tip h)).
Proof.
 unfold G.meaning;cbn [G.tokens];rewrite argument_ordinals.
 pose proof (application_phrase tag 0 (renumber 2 args)) as P;apply parser_exact in P.
 unfold chain_word in P;rewrite P;cbn [option_map];f_equal.
 rewrite relocate_args;[reflexivity|].
 intros j x H. change (G.fetch (Tip 0) (slots tag args) (S(2*j))=Tip(lo x)).
 apply argument_fetch,H.
Qed.
Definition snocs {A} (s:Groups.sequence A) (xs:list A) := fold_left (@Groups.Snoc A) xs s.
Lemma emit_snocs s xs : Groups.emit (snocs s xs)=Groups.emit s++map (@Groups.Text lexeme) xs.
Proof. revert s;induction xs;intro s;[rewrite app_nil_r;reflexivity|].
 change (Groups.emit (snocs (Groups.Snoc s a) xs)=Groups.emit s++map (@Groups.Text lexeme) (a::xs)). rewrite IHxs;cbn [Groups.emit map];rewrite <-app_assoc;reflexivity. Qed.
Definition slot_of t := match t with Value i=>G.value(Tip i) | Op k i=>G.mark k i end.
Lemma collect_snocs xs : forall s before,
 G.collect Tip G.bracket_tree (G.meaning levels) s=Some before ->
 G.collect Tip G.bracket_tree (G.meaning levels) (snocs s xs)=Some(rev(map slot_of xs)++before).
Proof. induction xs;intros s before H;[exact H|].
 cbn [snocs fold_left map rev]. rewrite <-app_assoc;cbn.
 apply IHxs;cbn [G.collect];rewrite H;reflexivity.
Qed.
Lemma word_slots tag h args : map slot_of (chain_word tag h args)=G.value(Tip h)::slots tag args.
Proof. unfold chain_word;cbn;f_equal. induction args;cbn;auto;rewrite IHargs;reflexivity. Qed.
Theorem arena_chain cuts tag h args :
 G.parse cuts levels (map (@Groups.Text lexeme) (chain_word tag h args))=
 Some(encode (app_tree tag args (Tip h))).
Proof.
 apply G.parse_exact;exists (snocs Groups.Empty (chain_word tag h args)),(app_tree tag args (Tip h)).
 split;[rewrite emit_snocs;reflexivity|]. split;[|reflexivity].
 unfold G.tree_groups;rewrite (collect_snocs _ Groups.Empty [] eq_refl),app_nil_r,rev_involutive,word_slots.
 apply meaning_chain.
Qed.
Definition events ids := map (fun x=>Groups.Text (lex_id x)) ids.
Lemma text_arguments tag args :
 map (@Groups.Text lexeme) (flat_map (fun x=>[Op 2 tag;Value(lo x)]) args)=
 flat_map (argument_tokens tag) args.
Proof. induction args;cbn;auto;rewrite IHargs;reflexivity. Qed.
Theorem named_source_chain cuts body col h args :
 valid h -> Forall valid args ->
 N.lex body col col [] true []=Some(events (h::args)) ->
 let endcol:=fold_left (fun _ e=>D.end_column e) (events(h::args)) col in
 read cuts body col=Some(endcol,(encode(app_tree (S endcol) args (Tip(lo h))),[])) /\
 N.interpret (snocs Groups.Empty (map lex_id (h::args)))=
 Some(N.State [] (Some(apply_ids args (atom h))) [] []).
Proof.
 intros [A C] V L endcol;split.
 - unfold read;rewrite L;fold endcol.
   cbn [events map lower empty word lex_id D.typed_event];rewrite A.
   cbn [open_atom occupied outer];rewrite direct_identifier_chain by exact V.
   cbn [D.prepend_typed option_map D.sign_opens rev map app].
   pose proof (arena_chain cuts (S endcol) (lo h) args) as P.
   unfold chain_word in P;cbn [map] in P;rewrite text_arguments in P. cbn [empty occupied app]. rewrite P;reflexivity.
 - change (N.interpret (snocs (Groups.Snoc Groups.Empty (lex_id h)) (map lex_id args))=Some(N.State [] (Some(apply_ids args (atom h))) [] [])).
   assert (K:forall xs seq, snocs seq (map lex_id xs)=fold_left (fun s x=>Groups.Snoc s (lex_id x)) xs seq).
   { induction xs;intro seq;[reflexivity|apply IHxs]. }
   rewrite K;apply scalar_identifier_chain;auto.
   cbn [N.interpret lex_id N.step];unfold N.push_word,N.push_word_using.
   rewrite <-NameIndex.allowed_exact,A,C;reflexivity.
Qed.
End ApplicationArena.
