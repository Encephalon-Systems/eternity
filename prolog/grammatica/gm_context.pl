% Grammatica: a word's tag from its neighbours, as the engine's
% Lexicon::get_type_with_context gives it (lexicon/mod.rs): a word of
% several parts of speech (gm_multi_def/3) is disambiguated by the rules of
% multi_def_speech.rs disambiguate; any other word takes gm_type/2 and then
% resolve_with_context.
%
% gm_type_in_context(+Word, +Prev, +Next, -Tag)   Prev, Next: a word or none.
%
% Requires gm_morph.pl and gm_tables.pl. Portable ISO Prolog.

gm_type_in_context(W, P, N, T) :-
    gm_multi_def(W, Types, Default), !,
    gm_disambiguate(W, Types, Default, P, N, T).
gm_type_in_context(W, P, N, T) :-
    gm_type(W, Base),
    gm_resolve_with_context(W, Base, P, N, T).

gm_has_opt(none, _) :- !, fail.
gm_has_opt(W, T) :- gm_has(W, T).

gm_dyn_opt(none, none) :- !.
gm_dyn_opt(W, T) :- gm_type(W, T).

% --- multi_def_speech.rs disambiguate, rule by rule, in its order ---------

gm_disambiguate(W, Types, Default, P, N, T) :-
    (   gm_dis_rule(W, Types, P, N, T0) -> T = T0
    ;   T = Default
    ).

% "that" before a determiner or a subject pronoun: a conjunction; before
% a noun: a determiner.
gm_dis_rule(that, _, _, N, conj) :- gm_has_opt(N, det), !.
gm_dis_rule(that, _, _, N, conj) :- ( gm_has_opt(N, pros) ; gm_has_opt(N, pro3) ), !.
gm_dis_rule(that, _, _, N, det) :- ( gm_has_opt(N, n) ; gm_has_opt(N, npl) ), !.
% "her"/"his" before a determiner: the object pronoun ("told her the truth").
gm_dis_rule(_, Ts, _, N, proo) :-
    gm_memberchk(det, Ts), gm_memberchk(proo, Ts), gm_has_opt(N, det), !.
% A question word first, or after a preposition ("with who?").
gm_dis_rule(_, Ts, none, _, wh) :- gm_memberchk(wh, Ts), !.
gm_dis_rule(_, Ts, P, _, wh) :- gm_memberchk(wh, Ts), gm_has_opt(P, prep), !.
% First, before a determiner or object pronoun: an imperative verb.
gm_dis_rule(_, Ts, none, N, V) :-
    ( gm_has_opt(N, det) ; gm_has_opt(N, proo) ),
    ( gm_memberchk(vp, Ts) -> V = vp ; gm_memberchk(vb, Ts) -> V = vb ), !.
% Rule 0: after an auxiliary or a base verb: a verb.
gm_dis_rule(_, Ts, P, _, V) :-
    ( gm_has_opt(P, aux) ; gm_has_opt(P, vb) ),
    ( gm_memberchk(vp, Ts) -> V = vp ; gm_memberchk(vb, Ts) -> V = vb ), !.
% Rule 0b: after a copula, a content word with an adjective sense and no
% past form, not before a noun phrase: a predicate adjective.
gm_dis_rule(_, Ts, P, N, adj) :-
    P \== none,
    Ts = [First|_], gm_memberchk(First, [n, npl, adj, vb, vp, vs]),
    gm_type(P, be),
    gm_memberchk(adj, Ts), \+ gm_memberchk(vd, Ts),
    \+ gm_starts_np(N), !.
% Rule 1: after a determiner: a noun, or an adjective before a noun.
gm_dis_rule(_, Ts, P, N, T) :-
    gm_has_opt(P, det), gm_memberchk(n, Ts), !,
    (   N \== none, gm_type(N, NT), gm_memberchk(NT, [n, npl]), gm_memberchk(adj, Ts)
    ->  T = adj
    ;   T = n
    ).
% Rule 2: after a possessive: a noun.
gm_dis_rule(_, Ts, P, _, n) :-
    gm_memberchk(P, [my, your, his, her, its, our, their]), gm_memberchk(n, Ts), !.
% Rule 3: after an adjective: a noun.
gm_dis_rule(_, Ts, P, _, n) :- gm_has_opt(P, adj), gm_memberchk(n, Ts), !.
% Rule 4: after a subject pronoun: a verb.
gm_dis_rule(_, Ts, P, _, V) :-
    ( gm_has_opt(P, pros) ; gm_has_opt(P, pro3) ),
    ( gm_memberchk(vp, Ts) -> V = vp ; gm_memberchk(vs, Ts) -> V = vs ), !.
% Rule 5: before a singular noun: an adjective (not a preposition first).
gm_dis_rule(_, Ts, _, N, adj) :-
    Ts = [First|_], First \== prep,
    gm_has_opt(N, n), gm_memberchk(adj, Ts), !.
% Rule 6: before a verb, not after an adverb: a subject pronoun or a noun.
gm_dis_rule(_, Ts, P, N, T) :-
    \+ gm_has_opt(P, adv),
    ( gm_has_opt(N, vs) ; gm_has_opt(N, vp) ; gm_has_opt(N, be) ; gm_has_opt(N, ving) ),
    ( gm_memberchk(pros, Ts) -> T = pros ; gm_memberchk(n, Ts) -> T = n ), !.
% Rule 7: after a preposition: a noun, or an object pronoun.
gm_dis_rule(_, Ts, P, _, T) :-
    gm_has_opt(P, prep),
    ( gm_memberchk(n, Ts) -> T = n ; gm_memberchk(proo, Ts) -> T = proo ), !.
% Rule 8: after "to": a verb.
gm_dis_rule(_, Ts, to, _, vp) :- gm_memberchk(vp, Ts), !.

% The next word starts a noun phrase.
gm_starts_np(none) :- !, fail.
gm_starts_np(N) :- ( gm_has(N, det) ; gm_has(N, n) ; gm_has(N, npl) ), !.
gm_starts_np(N) :- gm_type(N, T), gm_memberchk(T, [n, npl]).

% --- lexicon/mod.rs resolve_with_context, branch by branch, in its order ---
% Only a listed word is reconsidered; Base is gm_type/2's answer.

gm_resolve_with_context(W, Base, P, N, T) :-
    (   gm_word(W, Ts), gm_rwc(W, Ts, P, N, T0) -> T = T0
    ;   T = Base
    ).

gm_has_noun(Ts) :- ( gm_memberchk(n, Ts) ; gm_memberchk(npl, Ts) ), !.
gm_has_verb(Ts) :-
    ( gm_memberchk(vb, Ts) ; gm_memberchk(vp, Ts) ; gm_memberchk(vs, Ts)
    ; gm_memberchk(vd, Ts) ; gm_memberchk(ving, Ts) ), !.

% gm_first_of(+Types, +Wanted, -T): the first of Types that is in Wanted.
gm_first_of([T|Ts], Wanted, X) :-
    ( gm_memberchk(T, Wanted) -> X = T ; gm_first_of(Ts, Wanted, X) ).

gm_dyn_in(none, _) :- !, fail.
gm_dyn_in(W, Set) :- gm_type(W, T), gm_memberchk(T, Set).

% A preposition/adverb homograph before a noun phrase: a preposition.
gm_rwc(W, _, _, N, prep) :-
    gm_memberchk(W, [through, across, about, around, throughout, amid]), N \== none,
    gm_type(N, D),
    (   gm_has(N, det) ; gm_has(N, adj) ; gm_has(N, proo)
    ;   gm_memberchk(N, [it, you])
    ;   gm_memberchk(D, [n, npl, pn])
    ;   W == about, D == ving
    ), !.
% First, before a determiner or object pronoun: an imperative verb.
gm_rwc(_, Ts, none, N, V) :-
    gm_has_verb(Ts), ( gm_has_opt(N, det) ; gm_has_opt(N, proo) ),
    gm_first_of(Ts, [vb, vp], V), !.
% An ordinal after a verb or adverb, or before a preposition or noun.
gm_rwc(_, Ts, P, _, ord) :-
    gm_memberchk(ord, Ts),
    ( gm_has_opt(P, be) ; gm_has_opt(P, vs) ; gm_has_opt(P, vp) ; gm_has_opt(P, vd) ; gm_has_opt(P, adv) ), !.
gm_rwc(_, Ts, _, N, ord) :-
    gm_memberchk(ord, Ts),
    ( gm_has_opt(N, prep) ; gm_has_opt(N, n) ; gm_has_opt(N, npl) ), !.
% A number after a verb or subject, or before a noun.
gm_rwc(_, Ts, P, _, num) :-
    gm_memberchk(num, Ts),
    ( gm_has_opt(P, vp) ; gm_has_opt(P, vs) ; gm_has_opt(P, vd) ; gm_has_opt(P, be)
    ; gm_has_opt(P, aux) ; gm_has_opt(P, pros) ; gm_has_opt(P, pro3) ), !.
gm_rwc(_, Ts, _, N, num) :-
    gm_memberchk(num, Ts), ( gm_has_opt(N, n) ; gm_has_opt(N, npl) ), !.
% "so", "too", "as" before an adjective: a degree adverb.
gm_rwc(W, Ts, _, N, adv) :-
    gm_memberchk(W, [so, too, as]), gm_memberchk(adv, Ts), gm_has_opt(N, adj), !.
% After a word that is primarily a preposition (not "to"): a noun.
gm_rwc(_, Ts, P, _, T) :-
    P \== none, P \== to, gm_type(P, prep), gm_has_noun(Ts),
    gm_first_of(Ts, [n, npl], T), !.
% After a copula: a predicate adjective (content word, no past, no NP next).
gm_rwc(W, Ts, P, N, adj) :-
    P \== none,
    gm_type(W, WT), gm_memberchk(WT, [n, npl, adj, vb, vp, vs]),
    gm_type(P, be),
    gm_memberchk(adj, Ts), \+ gm_memberchk(vd, Ts),
    \+ gm_starts_np(N), !.
% After a determiner or adjective (not primarily an adverb).
gm_rwc(W, Ts, P, N, T) :-
    P \== none, \+ gm_type(P, adv),
    ( gm_has(P, det) ; gm_has(P, adj) ), !,
    gm_after_det(W, Ts, P, N, T).
% (when that branch falls through, the later branches are tried)
gm_rwc(W, Ts, P, N, T) :- P \== none, gm_after_prev(W, Ts, P, N, T), !.
gm_rwc(W, Ts, P, N, T) :- gm_rwc_late(W, Ts, P, N, T), !.

gm_after_det(_, Ts, _, N, adj) :-
    N \== none,
    ( gm_has(N, n) ; gm_has(N, npl) ; gm_has(N, adj) ; gm_dyn_in(N, [n, npl]) ),
    gm_memberchk(adj, Ts), !.
gm_after_det(_, Ts, P, N, aux) :-
    gm_memberchk(aux, Ts), gm_type(P, wh),
    ( gm_has_opt(N, pros) ; gm_has_opt(N, pro3) ), !.
gm_after_det(_, Ts, _, _, T) :- gm_has_noun(Ts), gm_first_of(Ts, [n, npl], T), !.
gm_after_det(W, Ts, _, _, n) :-
    gm_has_verb(Ts), \+ gm_has_noun(Ts),
    \+ gm_memberchk(vd, Ts), \+ gm_memberchk(be, Ts), \+ gm_memberchk(aux, Ts),
    gm_noun_form(W, _), !.
gm_after_det(W, Ts, P, N, T) :- gm_after_prev(W, Ts, P, N, T), !.
gm_after_det(W, Ts, P, N, T) :- gm_rwc_late(W, Ts, P, N, T).

% The rest of the branch on the previous word.
% After a subject pronoun: an auxiliary, a verb over a noun, a verb for an
% adjective/verb homograph before a noun phrase.
gm_after_prev(_, Ts, P, _, aux) :-
    ( gm_has(P, pros) ; gm_has(P, pro3) ), gm_memberchk(aux, Ts), !.
gm_after_prev(_, Ts, P, _, V) :-
    ( gm_has(P, pros) ; gm_has(P, pro3) ), gm_has_noun(Ts),
    gm_first_of(Ts, [vb, vp, vs], V), !.
gm_after_prev(_, Ts, P, N, V) :-
    ( gm_has(P, pros) ; gm_has(P, pro3) ), \+ gm_has_noun(Ts), gm_memberchk(adj, Ts),
    N \== none,
    ( gm_has(N, det) ; gm_has(N, proo) ; gm_has(N, n) ; gm_has(N, npl) ; gm_dyn_in(N, [n, npl]) ),
    gm_first_of(Ts, [vb, vp, vs], V), !.
% After an auxiliary: be, then a verb.
gm_after_prev(_, Ts, P, _, be) :- gm_has(P, aux), gm_memberchk(be, Ts), !.
gm_after_prev(_, Ts, P, _, V) :- gm_has(P, aux), gm_first_of(Ts, [vp, vb], V), !.
% A bare locative goal after a verb ("go home"): an adverb, else a noun.
gm_after_prev(W, Ts, P, _, T) :-
    gm_memberchk(W, [home, downtown, abroad, overseas, upstairs, downstairs, indoors, outdoors]),
    ( gm_has(P, vb) ; gm_has(P, vp) ; gm_has(P, vs) ; gm_has(P, vd) ),
    ( gm_memberchk(adv, Ts) -> T = adv ; gm_first_of(Ts, [n, npl], T) ), !.
% After a base verb that is not a be-form: a verb.
gm_after_prev(_, Ts, P, _, V) :-
    gm_has(P, vb), \+ gm_has(P, be), gm_first_of(Ts, [vp, vb], V), !.

% The branches after the one on the previous word.
% A determiner/adjective homograph before a main verb that is not a noun.
gm_rwc_late(_, Ts, _, N, adj) :-
    gm_memberchk(det, Ts), gm_memberchk(adj, Ts), N \== none,
    ( gm_has(N, vd) ; gm_has(N, vp) ; gm_has(N, vs) ),
    \+ gm_has(N, n), \+ gm_has(N, npl), !.
% "you": subject of a that-less clause after a verb of thinking; object
% after a content verb or a preposition.
gm_rwc_late(you, Ts, P, N, pros) :-
    gm_memberchk(proo, Ts), P \== none,
    gm_memberchk(P, [think, thought, know, knew, hope, hoped, believe, believed, guess, bet,
                     suppose, wish, expect, trust, imagine, doubt, reckon, assume, feel, mean, say, said]),
    N \== none,
    (   gm_memberchk(N, [can, could, will, would, should, shall, may, might, must, are, were,
                         do, did, 'don\'t', 'didn\'t', have, had])
    ;   ( gm_has(N, vp) ; gm_has(N, vd) ), \+ gm_has(N, n), \+ gm_has(N, adv)
    ), !.
gm_rwc_late(you, Ts, P, _, proo) :-
    gm_memberchk(proo, Ts), P \== none,
    (   ( gm_has(P, vp) ; gm_has(P, vs) ; gm_has(P, vd) ),
        \+ gm_memberchk(P, [do, does, did, had]), \+ gm_has(P, aux)
    ;   gm_has(P, prep)
    ), !.
% After a be-form: -ing; a modifier before a noun phrase; a predicative noun.
gm_rwc_late(_, Ts, P, _, ving) :- gm_has_opt(P, be), gm_memberchk(ving, Ts), !.
gm_rwc_late(W, Ts, P, N, T) :-
    gm_has_opt(P, be), N \== none,
    ( gm_has(N, det) ; gm_has(N, adj) ; gm_has(N, n) ; gm_has(N, npl) ; gm_dyn_in(N, [n, npl]) ),
    \+ gm_type(W, adv),
    ( gm_memberchk(det, Ts) -> T = det ; gm_memberchk(adj, Ts), T = adj ), !.
gm_rwc_late(_, Ts, P, _, T) :- gm_has_opt(P, be), gm_has_noun(Ts), gm_first_of(Ts, [n, npl], T), !.
% Before a verb or auxiliary, a noun/verb homograph that is not a modal: a noun.
gm_rwc_late(_, Ts, _, N, T) :-
    ( gm_has_opt(N, vs) ; gm_has_opt(N, vp) ; gm_has_opt(N, be) ; gm_has_opt(N, vd) ; gm_has_opt(N, aux) ),
    gm_has_noun(Ts), \+ gm_memberchk(aux, Ts),
    gm_first_of(Ts, [n, npl], T), !.
