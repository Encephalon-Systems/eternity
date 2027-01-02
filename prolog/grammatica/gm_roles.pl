% Grammatica: who did what to whom. A port of the engine's roles.rs
% (ValidationDetails::clauses) and the clause helpers it uses from
% lexicon/semantics/coherence.rs.
%
% gm_clauses(+Words, +Tags, -Clauses)
%
% Each clause is
%   clause(Verb, Lemma, Passive, Subject, Object, Indirect, ByAgent,
%          Complement, Obliques)
% with positions counted from 0. An argument is arg(Head, Modifiers, Role)
% or none; Complement is a position or none; Obliques is a list of
% Preposition-arg(...). Roles: agent, theme, experiencer, possessor,
% recipient, material, oblique.
%
% Requires gm_resolve.pl (list helpers, gm_verb_lemma) and the generated
% tables. Portable ISO Prolog.

gm_clauses(Ws, Ts, Cs) :-
    gm_len(Ws, N), gm_len(Ts, N), !,
    gm_segments(Ts, 0, 0, Segs),
    gm_clauses_in(Segs, Ws, Ts, Cs).
gm_clauses(_, _, []).

gm_clauses_in([], _, _, []).
gm_clauses_in([Lo-Hi|Ss], Ws, Ts, Cs) :-
    (   gm_clause(Ws, Ts, Lo, Hi, C) -> Cs = [C|Cs1] ; Cs = Cs1 ),
    gm_clauses_in(Ss, Ws, Ts, Cs1).

% coherence.rs clause_segments: the spans between conjunctions.
gm_segments([], I, Start, Segs) :- ( I > Start -> Segs = [Start-I] ; Segs = [] ).
gm_segments([T|Ts], I, Start, Segs) :-
    I1 is I + 1,
    (   T == conj
    ->  ( I > Start -> Segs = [Start-I|Segs1] ; Segs = Segs1 ),
        gm_segments(Ts, I1, I1, Segs1)
    ;   gm_segments(Ts, I1, Start, Segs)
    ).

gm_clause(Ws, Ts, Lo, Hi, clause(V, Lemma, Passive, Subj, Obj, Ind, By, Comp, Obl)) :-
    gm_find_verb(Ts, Lo, Hi, Lo, V),
    V0 is V - 1, gm_find_subject(Ws, Ts, Lo, V0, S),
    ( gm_passive(Ws, Ts, Lo, V) -> Passive = true ; Passive = false ),
    gm_nth0(V, Ws, VW), gm_nth0(V, Ts, VT), gm_verb_lemma(VW, VT, Lemma),
    gm_subject_role(Passive, Lemma, Role),
    gm_argument(Ts, Lo, S, Role, Subj),
    V1 is V + 1,
    (   Passive == true
    ->  Obj0 = none, Ind = none, Comp = none,
        ( gm_find_word(Ws, by, V1, Hi, By0), By1 is By0 + 1, gm_nominal(Ts, By1, Hi, agent, A) -> By = A ; By = none )
    ;   VT == be
    ->  Obj0 = none, Ind = none, By = none,
        (   gm_nominal(Ts, V1, Hi, theme, arg(H, _, _)) -> Comp = H
        ;   gm_be_complement(Ts, V1, Hi, C) -> Comp = C
        ;   Comp = none
        )
    ;   By = none, Comp = none,
        ( gm_nominal(Ts, V1, Hi, theme, O1) -> true ; O1 = none ),
        ( gm_have_object(Ws, Ts, Lemma, V1, Hi, O2) -> true ; O2 = O1 ),
        gm_ditransitive(Ws, Ts, Lemma, Hi, O2, Obj0, Ind)
    ),
    Obj = Obj0,
    gm_obliques(Ws, Ts, V1, Hi, Passive, Lemma, Ind, Obl).

% The predicate: a be that is not an auxiliary, or an action verb.
gm_find_verb(Ts, Lo, Hi, I, V) :-
    I < Hi,
    (   gm_nth0(I, Ts, be)
    ->  I1 is I + 1,
        (   gm_first_non_adverb(Ts, I1, Hi, J), gm_nth0(J, Ts, JT), gm_memberchk(JT, [vd, ving])
        ->  gm_find_verb(Ts, Lo, Hi, I1, V)
        ;   V = I
        )
    ;   gm_action_verb_at(Ts, Lo, I) -> V = I
    ;   I1 is I + 1, gm_find_verb(Ts, Lo, Hi, I1, V)
    ).
gm_first_non_adverb(Ts, J, Hi, K) :-
    J < Hi, ( gm_nth0(J, Ts, adv) -> J1 is J + 1, gm_first_non_adverb(Ts, J1, Hi, K) ; K = J ).

% coherence.rs action_verb_at: a main verb, or -ing after be (+ adverbs).
gm_action_verb_at(Ts, Lo, I) :-
    gm_nth0(I, Ts, T),
    (   gm_memberchk(T, [vs, vp, vb, vd]) -> true
    ;   T == ving, gm_back_over_adverbs(Ts, Lo, I, J), J > Lo, J0 is J - 1, gm_nth0(J0, Ts, be)
    ).
gm_back_over_adverbs(Ts, Lo, J0, J) :-
    ( J0 > Lo, J1 is J0 - 1, gm_nth0(J1, Ts, adv) -> gm_back_over_adverbs(Ts, Lo, J1, J) ; J = J0 ).

% The subject: the nearest candidate before the verb, or a name not after
% a preposition.
gm_find_subject(Ws, Ts, Lo, I, S) :-
    I >= Lo,
    (   gm_subject_candidate(Ws, Ts, Lo, I) -> S = I
    ;   gm_nth0(I, Ts, pn), ( I =:= Lo -> true ; I0 is I - 1, \+ gm_nth0(I0, Ts, prep) ) -> S = I
    ;   I1 is I - 1, gm_find_subject(Ws, Ts, Lo, I1, S)
    ).

% coherence.rs subject_candidate: a noun or subject pronoun, not a
% possessor, and not inside a prepositional phrase (except "one of the").
gm_subject_candidate(Ws, Ts, Lo, I) :-
    gm_nth0(I, Ts, T), gm_memberchk(T, [n, npl, pros, pro3]),
    I1 is I + 1, \+ gm_nth0(I1, Ts, apos),
    gm_back_over_np(Ts, Lo, I, J),
    (   J > Lo, P is J - 1, gm_nth0(P, Ts, prep)
    ->  gm_nth0(P, Ws, of), P > Lo, P0 is P - 1, gm_nth0(P0, Ts, PT), gm_memberchk(PT, [det, num])
    ;   true
    ).
gm_back_over_np(Ts, Lo, J0, J) :-
    (   J0 > Lo, J1 is J0 - 1, gm_nth0(J1, Ts, T), gm_memberchk(T, [det, adj, num, ord])
    ->  gm_back_over_np(Ts, Lo, J1, J) ; J = J0 ).

% coherence.rs passive_participle: a past after be or get (+ adverbs).
gm_passive(Ws, Ts, Lo, I) :-
    gm_nth0(I, Ts, vd), gm_back_over_adverbs(Ts, Lo, I, J), J > Lo, J0 is J - 1,
    (   gm_nth0(J0, Ts, be) -> true
    ;   gm_nth0(J0, Ws, W), gm_memberchk(W, [being, been, get, gets, got, gotten, getting])
    ).

gm_subject_role(true, _, theme) :- !.
gm_subject_role(_, L, theme) :- gm_memberchk(L, [be, fall, break, arrive, exist]), !.
gm_subject_role(_, L, possessor) :- gm_memberchk(L, [have, own]), !.
gm_subject_role(_, L, experiencer) :- gm_memberchk(L, [see, hear, feel, know, like, love]), !.
gm_subject_role(_, _, agent).

gm_noun_tag(T) :- gm_memberchk(T, [n, npl, pn]).

% An argument headed at Head, with the nouns and adjectives before it
% (back to Lo) as its modifiers.
gm_argument(Ts, Lo, Head, Role, arg(Head, Mods, Role)) :-
    gm_mod_start(Ts, Lo, Head, Start), gm_range(Start, Head, Mods).
gm_mod_start(Ts, Lo, S0, S) :-
    (   S0 > Lo, S1 is S0 - 1, gm_nth0(S1, Ts, T), ( gm_noun_tag(T) ; T == adj )
    ->  gm_mod_start(Ts, Lo, S1, S) ; S = S0 ).
gm_range(A, B, []) :- A >= B, !.
gm_range(A, B, [A|Xs]) :- A1 is A + 1, gm_range(A1, B, Xs).

% A noun phrase starting at Start: a pronoun, or the last of a run of nouns.
gm_nominal(Ts, Start, Hi, Role, A) :-
    gm_skip_np_mods(Ts, Start, Hi, I), I < Hi, gm_nth0(I, Ts, T),
    (   gm_memberchk(T, [proo, pros, pro3]) -> gm_argument(Ts, Start, I, Role, A)
    ;   gm_noun_tag(T), gm_noun_run(Ts, I, Hi, H), gm_argument(Ts, Start, H, Role, A)
    ).
gm_skip_np_mods(Ts, I0, Hi, I) :-
    (   I0 < Hi, gm_nth0(I0, Ts, T), gm_memberchk(T, [det, adj, num, ord, adv])
    ->  I1 is I0 + 1, gm_skip_np_mods(Ts, I1, Hi, I) ; I = I0 ).
gm_noun_run(Ts, I, Hi, H) :-
    (   I1 is I + 1, I1 < Hi, gm_nth0(I1, Ts, T), gm_noun_tag(T) -> gm_noun_run(Ts, I1, Hi, H) ; H = I ).

% After be: the first adjective or unknown word before a preposition.
gm_be_complement(Ts, J, Hi, C) :-
    J < Hi, gm_nth0(J, Ts, T), T \== prep,
    ( gm_memberchk(T, [adj, unk]) -> C = J ; J1 is J + 1, gm_be_complement(Ts, J1, Hi, C) ).

gm_find_word(Ws, W, J, Hi, K) :-
    J < Hi, ( gm_nth0(J, Ws, W) -> K = J ; J1 is J + 1, gm_find_word(Ws, W, J1, Hi, K) ).

% "has legs": have + a word read as a verb that is a plural noun or the
% plural of a part.
gm_have_object(Ws, Ts, have, V1, Hi, arg(V1, [], theme)) :-
    V1 < Hi, gm_nth0(V1, Ts, vs), gm_nth0(V1, Ws, W),
    (   gm_has(W, npl) -> true
    ;   gm_ends(W, s, Base), ( gm_has(Base, n) -> true ; gm_has_whole(Base) )
    ).

% give/send/show/lend/offer: "gave it to Sam", "gave Sam the book".
gm_ditransitive(Ws, Ts, Lemma, Hi, Obj0, Obj, Ind) :-
    (   gm_memberchk(Lemma, [give, send, show, lend, offer]), Obj0 = arg(H, _, _)
    ->  Next is H + 1,
        (   Next < Hi, gm_nth0(Next, Ws, to)
        ->  Obj = Obj0, N1 is Next + 1,
            ( gm_nominal(Ts, N1, Hi, recipient, I) -> Ind = I ; Ind = none )
        ;   gm_nominal(Ts, Next, Hi, theme, Second)
        ->  Obj = Second, Obj0 = arg(H0, M0, _), Ind = arg(H0, M0, recipient)
        ;   Obj = Obj0, Ind = none
        )
    ;   Obj = Obj0, Ind = none
    ).

% Prepositional phrases after the verb.
gm_obliques(_, _, P, Hi, _, _, _, []) :- P >= Hi, !.
gm_obliques(Ws, Ts, P, Hi, Passive, Lemma, Ind, Obl) :-
    P1 is P + 1,
    gm_nth0(P, Ws, PW),
    (   gm_nth0(P, Ts, prep),
        \+ ( Passive == true, PW == by ),
        \+ ( PW == to, Ind \== none )
    ->  (   Passive == true, Lemma == make, gm_memberchk(PW, [of, from]) -> Role = material ; Role = oblique ),
        (   gm_nominal(Ts, P1, Hi, Role, A) -> Obl = [P-A|Rest]
        ;   Role == material, P1 < Hi, gm_nth0(P1, Ts, adj) -> gm_argument(Ts, P1, P1, Role, A2), Obl = [P-A2|Rest]
        ;   Obl = Rest
        )
    ;   Obl = Rest
    ),
    gm_obliques(Ws, Ts, P1, Hi, Passive, Lemma, Ind, Rest).
