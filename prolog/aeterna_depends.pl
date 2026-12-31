% What depends on what: when a fact is taken back, so is everything that
% rests on it. Not in Lexi, so in a file of its own with its own cases
% (tests/aeterna_depends_cases.pl).
%
%   "The restaurant serves chili."             kept
%   "They also serve chili cheese fries."      kept
%   "One day, they stopped serving chili."     taken back, and with it the
%       chili cheese fries: their name says they need chili, so it says the
%       restaurant PROBABLY no longer serves them.
%   "Does it make sense to serve chili cheese fries?"   Not really, and why.
%   "If they stopped serving chili, would they still serve chili cheese
%    fries?"                                    answered without changing what
%                                               it was told.
%
% No subject, verb or thing is named here: any sentence "<someone or
% something> <verb> <things>" is read, the verb found by the lexicon's tag
% (aeterna_word/3, 3rd person [0'v, 0's] or base [0'v, 0'b]), and only grammar words
% are listed (determiners, [0'a, 0'l, 0's, 0'o], [0's, 0't, 0'o, 0'p, 0'p, 0'e, 0'd], "no longer", [0'n, 0'e, 0'e, 0'd, 0's], [0'i, 0'f]).
%
% A thing needs another when the user says so ("X need Y", "X are made with
% Y", "X depend on Y", "If they no longer <verb> Y, they no longer <verb> X"),
% and, as common sense, when one thing the same someone is said to <verb>
% has another's name inside its own ("chili cheese fries", [0'c, 0'h, 0'i, 0'l, 0'i]). The
% first is said as fact, the second as [0'p, 0'r, 0'o, 0'b, 0'a, 0'b, 0'l, 0'y]; "X don't need Y" undoes
% it, and "They still <verb> X" overrides it for X.
%
% Only what was TOLD is stored (as aeterna_memory_fact/4, so it is saved);
% what follows is worked out each time (adp_status/6), so taking a fact
% back takes its dependents with it, and restoring it brings them back.
%   doer:<key>     shown <the restaurant>; plural yes|no
%   doer:<key>     does:<verb key> <thing>        the user said it does
%   doer:<key>     stopped:<verb key> <thing>     the user said it stopped
%   doer:<key>     kept:<verb key> <thing>        it does, whatever it needs
%   verb:<key>     seen <form>                    the forms the user used
%   thing:<key>    needs <thing>  /  needs_not <thing>
%   adp:recent     doer <doer:key>                whom [0't, 0'h, 0'e, 0'y] means
%
% aeterna_depends_hear(+Input, -Ack)   a statement; fails when none is read
% aeterna_depends_reply(+Input, -Reply)   a question; fails when not one
%
% Requires unicode.pl, aeterna_data.pl, aeterna.pl, aeterna_ext.pl and
% aeterna_memory.pl. Portable ISO Prolog.

% ------------------------------------------------------------ words

% Typed words, a comma or semicolon as '$comma', nothing else.
adp_tokens(Input, Ts, Ws) :-
    atom_codes(Input, Cs0), aeterna_curly(Cs0, Cs),
    adp_tok(Cs, Ts), adp_lowers(Ts, Ws).
adp_tok([], []).
adp_tok([C|Cs], [A|Ts]) :- aeterna_word_code(C), C \== 0'\', !,
    adp_run([C|Cs], W, Rest), atom_codes(A, W), adp_tok(Rest, Ts).
adp_tok([C|Cs], ['$comma'|Ts]) :- ( C =:= 44 ; C =:= 59 ), !, adp_tok(Cs, Ts).
adp_tok([_|Cs], Ts) :- adp_tok(Cs, Ts).
adp_run([C|Cs], [C|W], R) :- aeterna_word_code(C), !, adp_run(Cs, W, R).
adp_run([0'-, C|Cs], [0'-|W], R) :- aeterna_word_code(C), C \== 0'\', !, adp_run([C|Cs], W, R).
adp_run(R, [], R).
adp_lowers([], []).
adp_lowers([T|Ts], [W|Ws]) :- aeterna_lower_atom(T, W), adp_lowers(Ts, Ws).

adp_tag(W, T) :- atom(W), W \== '$comma', aeterna_word(W, _, Tags), aeterna_memberchk(T, Tags), !.
% A verb's -ing form: by the lexicon's tag, else by its ending after a word
% that takes one ("stopped selling", where the lexicon has only the noun).
adp_ing(V) :- adp_tag(V, ving), !.
adp_ing(V) :- atom(V), atom_codes(V, Cs), aeterna_append(S, [0'i, 0'n, 0'g], Cs), S = [_, _|_].
adp_known(W) :- atom(W), aeterna_word(W, _, _), !.

adp_take(0, _, []) :- !.
adp_take(_, [], []) :- !.
adp_take(N, [X|Xs], [X|Ys]) :- N1 is N - 1, adp_take(N1, Xs, Ys).
adp_drop(0, L, L) :- !.
adp_drop(_, [], []) :- !.
adp_drop(N, [_|T], R) :- N1 is N - 1, adp_drop(N1, T, R).

adp_join([], '') :- !.
adp_join(Ws, J) :- aeterna_join_words(Ws, J).
adp_cat(Parts, A) :- atomic_list_concat_(Parts, A).

% Starts the sentence, and words like [0't, 0'h, 0'e, 0'n], [0'a, 0'n, 0'y, 0'm, 0'o, 0'r, 0'e] at the end.
adp_trim(Ws0, Ts0, Ws, Ts) :-
    adp_lead(Ws0, Ts0, Ws1, Ts1), adp_tail(Ws1, Ts1, Ws, Ts).
adp_lead([W|Ws], [_|Ts], Ws1, Ts1) :-
    aeterna_memberchk(W, [and, but, so, then, well, oh, okay, ok, now]), !, adp_lead(Ws, Ts, Ws1, Ts1).
adp_lead(['$comma'|Ws], [_|Ts], Ws1, Ts1) :- !, adp_lead(Ws, Ts, Ws1, Ts1).
% "One day, ...", "Sadly, ...": up to three words with no verb, then a comma.
adp_lead(Ws, Ts, Ws1, Ts1) :-
    aeterna_append(Pre, ['$comma'|Rest], Ws), Pre = [P|_], P \== if,
    aeterna_length(Pre, N), N =< 3,
    \+ ( aeterna_member(W, Pre), ( adp_tag(W, vs) ; adp_tag(W, vd) ; adp_tag(W, aux) ) ),
    Rest = [_, _|_], !,
    N1 is N + 1, adp_drop(N1, Ts, Tr), adp_lead(Rest, Tr, Ws1, Ts1).
adp_lead(Ws, Ts, Ws, Ts).
adp_tail(Ws0, Ts0, Ws, Ts) :-
    aeterna_member(E, [[anymore], [any, more], [any, longer], [again], [too], [as, well], [either], [now],
                       [then], [today], [these, days], [nowadays], ['$comma'], [instead]]),
    aeterna_append(W1, E, Ws0), W1 = [_|_], !,
    aeterna_length(W1, N), adp_take(N, Ts0, T1), adp_tail(W1, T1, Ws, Ts).
adp_tail(Ws, Ts, Ws, Ts).

% ------------------------------------------------------------ keys

% A verb's key: one for every form ([0's, 0'e, 0'r, 0'v, 0'e], [0's, 0'e, 0'r, 0'v, 0'e, 0's], [0's, 0'e, 0'r, 0'v, 0'i, 0'n, 0'g],
% [0's, 0'e, 0'r, 0'v, 0'e, 0'd]), by its spelling: [0's, 0'e, 0'l, 0'l] and [0's, 0'o, 0'l, 0'd] do not meet, and passive
% questions about an irregular verb fall back on the thing alone.
adp_vkey(W, K) :-
    atom_codes(W, Cs0), adp_unsuffix(Cs0, Cs1), adp_undouble(Cs1, Cs2), adp_une(Cs2, Cs),
    atom_codes(K, Cs).
adp_unsuffix(Cs, B) :- aeterna_append(S, [0'i, 0'e, 0's], Cs), S = [_, _|_], !, aeterna_append(S, [0'y], B).
adp_unsuffix(Cs, B) :- aeterna_append(S, [0'i, 0'e, 0'd], Cs), S = [_, _|_], !, aeterna_append(S, [0'y], B).
adp_unsuffix(Cs, S) :- aeterna_append(S, [0'i, 0'n, 0'g], Cs), S = [_, _|_], !.
adp_unsuffix(Cs, S) :- aeterna_append(S, [0'e, 0'd], Cs), S = [_, _|_], !.
adp_unsuffix(Cs, S) :- aeterna_append(S, [0'e, 0's], Cs), S = [_|_], adp_es_stem(S), !.
adp_unsuffix(Cs, S) :- aeterna_append(S, [0's], Cs), S = [_, _|_], \+ aeterna_append(_, [0's], S), !.
adp_unsuffix(Cs, Cs).
adp_es_stem(S) :- aeterna_append(_, [C], S), aeterna_memberchk(C, [0's, 0'x, 0'z, 0'o]), !.
adp_es_stem(S) :- aeterna_append(_, [C, 0'h], S), aeterna_memberchk(C, [0'c, 0's]), !.
adp_undouble(Cs, B) :- aeterna_append(B0, [C, C], Cs), B0 = [_|_], \+ aeterna_memberchk(C, [0'a, 0'e, 0'i, 0'o, 0'u]), !, aeterna_append(B0, [C], B).
adp_undouble(Cs, Cs).
adp_une(Cs, B) :- aeterna_append(B, [0'e], Cs), B = [_, _|_], !.
adp_une(Cs, Cs).

% A thing's key: its words lower-cased and singular, determiners gone.
adp_tkey(Typed, K) :-
    atom(Typed), adp_tokens(Typed, _, Ws0), adp_no_comma(Ws0, Ws1), adp_det(Ws1, Ws),
    adp_singulars(Ws, Ss), adp_join(Ss, K).
adp_singulars([], []).
adp_singulars([W|Ws], [S|Ss]) :- amem_singular(W, S), adp_singulars(Ws, Ss).
adp_no_comma([], []).
adp_no_comma(['$comma'|Ws], Vs) :- !, adp_no_comma(Ws, Vs).
adp_no_comma([W|Ws], [W|Vs]) :- adp_no_comma(Ws, Vs).
adp_det([D|Ws], Ws) :- aeterna_memberchk(D, [a, an, the, some, any, this, that, these, those]), Ws = [_|_], !.
adp_det(Ws, Ws).
adp_key_words(K, Ws) :- adp_tokens(K, _, Ws).

% ------------------------------------------------------------ verb forms

% Form F of the verb with key K, tagged T (vs, vb, ving, vd), from a form the
% user used and the lexicon; else made by rule.
adp_form(K, T, F) :-
    atomic_list_concat_(['verb:', K], V),
    aeterna_memory_fact(V, seen, W, _),
    adp_bases(W, Bs), aeterna_member(B, Bs), adp_inflect(B, T, F),
    adp_tag(F, T), adp_vkey(F, K), !.
adp_form(K, T, F) :-
    atomic_list_concat_(['verb:', K], V),
    aeterna_memory_fact(V, seen, W, _), adp_bases(W, [B|_]), adp_inflect(B, T, F), !.
adp_form(K, _, K).

adp_bases(W, Bs) :-
    atom_codes(W, Cs),
    findall(B, ( adp_base(Cs, Bc), atom_codes(B, Bc) ), Bs).
adp_base(Cs, Cs).
adp_base(Cs, B) :- aeterna_append(S, [0'i, 0'e, 0's], Cs), S \= [], aeterna_append(S, [0'y], B).
adp_base(Cs, B) :- aeterna_append(S, [0'i, 0'e, 0'd], Cs), S \= [], aeterna_append(S, [0'y], B).
adp_base(Cs, S) :- aeterna_append(S, [0'e, 0's], Cs), S \= [].
adp_base(Cs, S) :- aeterna_append(S, [0's], Cs), S \= [].
adp_base(Cs, S) :- aeterna_append(S, [0'i, 0'n, 0'g], Cs), S \= [].
adp_base(Cs, B) :- aeterna_append(S, [0'i, 0'n, 0'g], Cs), S \= [], aeterna_append(S, [0'e], B).
adp_base(Cs, B) :- aeterna_append(S, [0'i, 0'n, 0'g], Cs), aeterna_append(B0, [C, C], S), B0 \= [], aeterna_append(B0, [C], B).
adp_base(Cs, S) :- aeterna_append(S, [0'e, 0'd], Cs), S \= [].
adp_base(Cs, S) :- aeterna_append(S, [0'd], Cs), S \= [].
adp_base(Cs, B) :- aeterna_append(S, [0'e, 0'd], Cs), aeterna_append(B0, [C, C], S), B0 \= [], aeterna_append(B0, [C], B).

adp_inflect(B, vb, B).
adp_inflect(B, vs, F) :- atom_codes(B, Cs), ( aeterna_append(Cs, [0's], Fc) ; aeterna_append(Cs, [0'e, 0's], Fc)
    ; aeterna_append(S, [0'y], Cs), aeterna_append(S, [0'i, 0'e, 0's], Fc) ), atom_codes(F, Fc).
adp_inflect(B, ving, F) :- atom_codes(B, Cs), ( aeterna_append(Cs, [0'i, 0'n, 0'g], Fc)
    ; aeterna_append(S, [0'e], Cs), aeterna_append(S, [0'i, 0'n, 0'g], Fc)
    ; aeterna_append(_, [C], Cs), aeterna_append(Cs, [C, 0'i, 0'n, 0'g], Fc) ), atom_codes(F, Fc).
adp_inflect(B, vd, F) :- atom_codes(B, Cs), ( aeterna_append(Cs, [0'e, 0'd], Fc) ; aeterna_append(Cs, [0'd], Fc)
    ; aeterna_append(S, [0'y], Cs), aeterna_append(S, [0'i, 0'e, 0'd], Fc)
    ; aeterna_append(_, [C], Cs), aeterna_append(Cs, [C, 0'e, 0'd], Fc) ), atom_codes(F, Fc).

adp_seen(K, W) :-
    atomic_list_concat_(['verb:', K], V),
    ( aeterna_memory_fact(V, seen, W, _) -> true ; amem_store(V, seen, W, '') ).

% ------------------------------------------------------------ who does it

% A subject: "the restaurant", "Joe's Diner", "my school", or a pronoun for
% the last one spoken of.
adp_subject([P], _, D, none) :- aeterna_memberchk(P, [they, it, he, she]), !,
    aeterna_memory_fact('adp:recent', doer, D, _).
adp_subject(Ws, Ts, D, Shown) :-
    adp_subject_words(Ws),
    adp_det(Ws, Kw), adp_join(Kw, K), atomic_list_concat_(['doer:', K], D),
    ( Ws = [W1|_], aeterna_memberchk(W1, [the, a, an, this, that, these, those, my, our, your, his, her, their])
    -> Ts = [_|Tr], adp_join([W1|Tr], Shown) ; adp_join(Ts, Shown) ).
adp_subject_words(Ws) :-
    Ws = [W1|_], aeterna_length(Ws, N), N =< 5,
    \+ aeterna_memberchk(W1, [i, you, we, if, what, who, why, how, when, where, which, whether, there, here,
                              it, they, he, she, everyone, everybody, someone, somebody, nobody, people, no]),
    \+ aeterna_memberchk('$comma', Ws),
    adp_det(Ws, Rest), Rest \= [], \+ ( Rest = [D], aeterna_memberchk(D, [the, a, an, this, that, these, those, my, our, your, his, her, their]) ),
    adp_nounish(Ws).
adp_nounish([]).
adp_nounish([W|Ws]) :-
    (   aeterna_memberchk(W, [the, a, an, this, that, these, those, my, our, your, his, her, their]) -> true
    ;   ( adp_tag(W, prep) ; adp_tag(W, aux) ; adp_tag(W, be) ; adp_tag(W, wh) ; adp_tag(W, conj) ) -> fail
    ;   ( adp_tag(W, n) ; adp_tag(W, npl) ; adp_tag(W, pn) ; adp_tag(W, adj) ; adp_tag(W, num) ) -> true
    ;   \+ adp_known(W)
    ), adp_nounish(Ws).

% A doer already spoken of: a pronoun, or the words of one it knows.
adp_known_doer([P], D) :- aeterna_memberchk(P, [they, it, he, she]), !,
    aeterna_memory_fact('adp:recent', doer, D, _).
adp_known_doer(Ws, D) :-
    \+ aeterna_memberchk('$comma', Ws), adp_det(Ws, Kw), adp_join(Kw, K), atomic_list_concat_(['doer:', K], D),
    aeterna_memory_fact(D, shown, _, _).

adp_recent(D) :- amem_store('adp:recent', doer, D, '').

adp_shown(D, S) :- aeterna_memory_fact(D, shown, S, _), !.
adp_shown(D, S) :- amem_after('doer:', D, S).
adp_plural(D) :- aeterna_memory_fact(D, plural, yes, _).
adp_Shown(D, S) :- adp_shown(D, S0), aeterna_capital(S0, S).

% The verb of D in tag T: [0's, 0'e, 0'r, 0'v, 0'e, 0's], or [0's, 0'e, 0'r, 0'v, 0'e] for "the twins".
adp_dverb(D, K, F) :- ( adp_plural(D) -> adp_form(K, vb, F) ; adp_form(K, vs, F) ).

% ------------------------------------------------------------ a clause

% adp_clause(+Ws, +Ts, -Clause): "<subject> <verb group> <things>", read
% without keeping anything; adp_keep_clause/1 keeps who and which verb.
%   Clause = c(Doer, Pol, VerbKey, Things, Flag): Pol on|off; Things typed;
%   Flag also|still|plain. Also "<things> is no longer <verb>ed", whose Doer
%   is the one said to do it (else fails).
adp_clause(Ws, Ts, C) :- adp_clause(Ws, Ts, C, _).
adp_clause(Ws, Ts, c(D, Pol, K, Items, Flag), m(Shown, Num, V)) :-
    aeterna_append(Sw, Vw, Ws), Sw = [_|_], aeterna_length(Sw, N), N =< 5,
    adp_vgroup(Vw, Pol, V, Flag, Rest, Num0),
    adp_take(N, Ts, St), adp_subject(Sw, St, D, Shown),
    adp_number_fits(Sw, D, Num0), !,
    ( Shown == none -> Num = any ; Num = Num0 ),
    aeterna_length(Ws, L), aeterna_length(Rest, R), Skip is L - R, adp_drop(Skip, Ts, Rt),
    adp_tail(Rest, Rt, Rest1, Rt1),
    adp_items(Rest1, Rt1, Items), Items = [_|_],
    adp_vkey(V, K).
adp_clause(Ws, Ts, c(D, off, K, [X], plain), m(none, any, V)) :-
    adp_passive_off(Ws, Xw, V), Xw = [_|_],
    aeterna_length(Xw, N), adp_take(N, Ts, Xt), adp_join(Xt, X0), adp_tkey(X0, Xk),
    adp_vkey(V, K0), adp_doer_of(Xk, K0, D, K, X).

adp_keep_clause(c(D, _, K, _, _), m(Shown, Num, V)) :-
    adp_seen(K, V),
    ( Shown == none -> true ; aeterna_memory_fact(D, shown, _, _) -> true ; amem_store(D, shown, Shown, '') ),
    (   Num = pl -> amem_store(D, plural, yes, '')
    ;   Num = sg -> amem_store(D, plural, no, '')
    ;   true
    ).

adp_number_fits(_, _, any) :- !.
adp_number_fits([P], _, Num) :- aeterna_memberchk(P, [they]), !, Num = pl.
adp_number_fits([P], _, Num) :- aeterna_memberchk(P, [it, he, she]), !, Num = sg.
adp_number_fits(Sw, _, pl) :- !, aeterna_append(_, [L], Sw), ( adp_tag(L, npl) ; aeterna_memberchk(and, Sw) ), !.
adp_number_fits(_, _, sg).

adp_vgroup([no, longer, V|R], off, V, plain, R, Num) :- !, adp_finite(V, Num).
adp_vgroup([S, V|R], off, V, plain, R, any) :-
    aeterna_memberchk(S, [stopped, quit, ceased, stops, quits, stop]), adp_ing(V), !.
adp_vgroup([H, S, V|R], off, V, plain, R, Num) :-
    aeterna_memberchk(H-Num, [has-sg, have-pl]), aeterna_memberchk(S, [stopped, quit, ceased]), adp_ing(V), !.
adp_vgroup([N, V|R], off, V, plain, R, Num) :-
    aeterna_memberchk(N-Num, ['doesn\'t'-sg, 'don\'t'-pl, 'didn\'t'-any, never-any]), adp_tag(V, vb), !.
adp_vgroup([A, not, V|R], off, V, plain, R, Num) :-
    aeterna_memberchk(A-Num, [does-sg, do-pl, did-any]), adp_tag(V, vb), !.
adp_vgroup([B, not, V|R], off, V, plain, R, Num) :-
    aeterna_memberchk(B-Num, [(is)-sg, are-pl]), adp_ing(V), !.
adp_vgroup([B, no, longer, V|R], off, V, plain, R, Num) :-
    aeterna_memberchk(B-Num, [(is)-sg, are-pl]), adp_ing(V), !.
adp_vgroup([B, V|R], off, V, plain, R, Num) :-
    aeterna_memberchk(B-Num, ['isn\'t'-sg, 'aren\'t'-pl]), adp_ing(V), !.
adp_vgroup([S, V|R], on, V, plain, R, any) :-
    aeterna_memberchk(S, [started, began, resumed, starts, start]), adp_ing(V), !.
adp_vgroup([B, V|R], on, V, plain, R, Num) :-
    aeterna_memberchk(B-Num, [(is)-sg, are-pl]), adp_ing(V), !.
adp_vgroup([B, M, V|R], on, V, F, R, Num) :-
    aeterna_memberchk(B-Num, [(is)-sg, are-pl]), adp_flag(M, F), adp_ing(V), !.
adp_vgroup([M|Vw], on, V, F, R, Num) :-
    adp_flag(M, F), adp_vgroup(Vw, on, V, _, R, Num), !.
adp_vgroup([V|R], on, V, plain, R, Num) :-
    \+ adp_grammar_verb(V), adp_finite(V, Num), !.

adp_flag(also, also). adp_flag(still, still). adp_flag(now, plain). adp_flag(again, plain).
adp_flag(only, plain). adp_flag(even, plain). adp_flag(usually, plain). adp_flag(always, plain).

adp_finite(V, sg) :- adp_tag(V, vs), !.
adp_finite(V, pl) :- adp_tag(V, vb).

% Verbs that are grammar, and those that say what something needs.
adp_grammar_verb(V) :-
    aeterna_memberchk(V, [is, are, was, were, be, am, does, do, did, has, have, had, can, could, will, would,
                          shall, should, may, might, must, need, needs, require, requires, contain, contains,
                          depend, depends, means, mean, seems, seem, says, say, thinks, think, knows, know]).

% "Chili is no longer served.", "Chili isn't served any more."
adp_passive_off(Ws, X, V) :-
    aeterna_append(X, Rest, Ws),
    (   Rest = [B, no, longer, V|T], aeterna_memberchk(B, [is, are])
    ;   Rest = [B, not, V|T], aeterna_memberchk(B, [is, are])
    ;   Rest = [B, V|T], aeterna_memberchk(B, ['isn\'t', 'aren\'t'])
    ), adp_tag(V, vd), adp_tail(T, T, [], _), !.

% Who does thing Xk with verb K0: the one said to, by the verb's key, else
% the only one with that thing at all.
adp_doer_of(Xk, K0, D, K0, X) :-
    adp_thing(D, K0, X, _), adp_tkey(X, Xk), adp_prefer_recent(D), !.
adp_doer_of(Xk, K0, D, K0, X) :- adp_thing(D, K0, X, _), adp_tkey(X, Xk), !.
adp_doer_of(Xk, _, D, K, X) :-
    findall(D0-K1-X1, ( adp_thing(D0, K1, X1, _), adp_tkey(X1, Xk) ), [D-K-X]).
% Else a thing never said: the last one spoken of, if it does one verb.
adp_doer_of(Xk, K0, D, K, X) :-
    aeterna_memory_fact('adp:recent', doer, D, _),
    findall(K1, adp_thing(D, K1, _, _), Ks0), adp_uniq(Ks0, Ks),
    ( aeterna_memberchk(K0, Ks) -> K = K0 ; Ks = [K] ),
    adp_key_words(Xk, _), X = Xk.
adp_prefer_recent(D) :- aeterna_memory_fact('adp:recent', doer, D, _).

adp_uniq([], []).
adp_uniq([X|Xs], Ys) :- ( aeterna_memberchk(X, Xs) -> Ys = Ys1 ; Ys = [X|Ys1] ), adp_uniq(Xs, Ys1).

% Things: [0'c, 0'h, 0'i, 0'l, 0'i], "fries, burgers and tacos", each without its article.
adp_items(Ws, Ts, Items) :-
    Ws = [_|_], \+ adp_longer(10, Ws),
    adp_split(Ws, Ts, Parts), adp_item_list(Parts, Items).
adp_split([], [], [[]]).
adp_split([W|Ws], [T|Ts], Parts) :-
    (   aeterna_memberchk(W, ['$comma', and])
    ->  adp_split(Ws, Ts, Ps), Parts = [[]|Ps]
    ;   adp_split(Ws, Ts, [P|Ps]), Parts = [[W-T|P]|Ps]
    ).
adp_item_list([], []).
adp_item_list([[]|Ps], Is) :- !, adp_item_list(Ps, Is).
adp_item_list([P|Ps], [I|Is]) :-
    adp_pairs(P, Ws0, Ts0), adp_det(Ws0, Ws), aeterna_length(Ws0, N0), aeterna_length(Ws, N),
    D is N0 - N, adp_drop(D, Ts0, Ts), Ws = [W1|_],
    \+ aeterna_memberchk(W1, [i, you, me, we, us, to, that, if, because, when, so, but]),
    \+ adp_tag(W1, prep),
    \+ adp_longer(6, Ws),
    adp_item_case(Ts, Ts1), adp_join(Ts1, I), adp_item_list(Ps, Is).
adp_pairs([], [], []).
adp_pairs([W-T|Ps], [W|Ws], [T|Ts]) :- adp_pairs(Ps, Ws, Ts).
% A capital at the start of the sentence is not the thing's: "Chili" is
% kept as [0'c, 0'h, 0'i, 0'l, 0'i]; a name ("Elm Street") keeps its capitals.
adp_item_case(Ts, Ts).
adp_longer(0, [_|_]) :- !.
adp_longer(N, [_|Xs]) :- N > 0, N1 is N - 1, adp_longer(N1, Xs).

% ------------------------------------------------------------ what was told

adp_rel(Kind, K, R) :- atomic_list_concat_([Kind, ':', K], R).
adp_thing(D, K, X, Kind) :-
    aeterna_memory_fact(D, R, X, _), amem_after('doer:', D, _),
    (   amem_after('does:', R, K) -> Kind = does
    ;   amem_after('stopped:', R, K) -> Kind = stopped
    ).

adp_fact(D, Kind, K, Xk, X) :-
    adp_rel(Kind, K, R), aeterna_memory_fact(D, R, X, _), adp_tkey(X, Xk).

adp_retract_key(D, Kind, K, Xk) :-
    adp_rel(Kind, K, R),
    findall(X, ( aeterna_memory_fact(D, R, X, _), adp_tkey(X, Xk) ), Xs),
    adp_retract_all(D, R, Xs).
adp_retract_all(_, _, []).
adp_retract_all(D, R, [X|Xs]) :- retractall(aeterna_memory_fact(D, R, X, _)), adp_retract_all(D, R, Xs).

adp_put(D, Kind, K, X, Said) :- adp_rel(Kind, K, R), amem_store(D, R, X, Said).

% ------------------------------------------------------------ what needs what

% adp_need(+D, +K, +Xk, -Yk, -How): thing Xk needs Yk, by How: told (the
% user said so) or name (Yk's words are inside Xk's, and D is said to do Yk).
adp_need(_, _, Xk, Yk, told) :-
    atomic_list_concat_(['thing:', Xk], T),
    aeterna_memory_fact(T, needs, Y, _), adp_tkey(Y, Yk).
adp_need(D, K, Xk, Yk, name) :-
    adp_thing(D, K, Y, _), adp_tkey(Y, Yk), Yk \== Xk,
    \+ ( atomic_list_concat_(['thing:', Xk], T), aeterna_memory_fact(T, needs, Y2, _), adp_tkey(Y2, Yk) ),
    adp_key_words(Xk, Xw), adp_key_words(Yk, Yw),
    adp_inside(Yw, Xw),
    \+ ( atomic_list_concat_(['thing:', Xk], T2), aeterna_memory_fact(T2, needs_not, N, _), adp_tkey(N, Yk) ).

% Y's words, in a row, inside X's; not "fries without chili", "chili-free".
adp_inside(Yw, Xw) :-
    aeterna_append(Before, Rest, Xw), aeterna_append(Yw, After, Rest),
    \+ ( aeterna_append(_, [W], Before), aeterna_memberchk(W, [no, without, non, not]) ),
    \+ ( After = [W2|_], aeterna_memberchk(W2, [free, less]) ), !.

% adp_status(+D, +K, +Xk, +Hyp, +Depth, -Status): Status of D doing Xk:
%   on(told) | on(kept) | off(told) | off(Yk, How) | unknown.
% Hyp is a list of D-K-Yk taken back only for the question asked.
adp_status(D, K, Xk, H, _, off(told)) :- aeterna_memberchk(D-K-Xk, H), !.
adp_status(D, K, Xk, _, _, off(told)) :- adp_fact(D, stopped, K, Xk, _), !.
adp_status(D, K, Xk, _, _, on(kept)) :- adp_fact(D, kept, K, Xk, _), !.
adp_status(D, K, Xk, H, N, off(Yk, How)) :-
    N > 0, N1 is N - 1,
    adp_need(D, K, Xk, Yk, How),
    adp_status(D, K, Yk, H, N1, S), S = off(_), !.
adp_status(D, K, Xk, H, N, off(Yk, How)) :-
    N > 0, N1 is N - 1,
    adp_need(D, K, Xk, Yk, How),
    adp_status(D, K, Yk, H, N1, S), S = off(_, _), !.
adp_status(D, K, Xk, _, _, on(told)) :- adp_fact(D, does, K, Xk, _), !.
adp_status(_, _, _, _, _, unknown).

adp_st(D, K, Xk, H, S) :- adp_status(D, K, Xk, H, 6, S).

% Everything D was said to do, with how it stands.
adp_standing(D, H, L) :-
    findall(K-Xk-X, ( adp_thing(D, K, X, _), adp_tkey(X, Xk) ), L0), adp_uniq_keys(L0, L1),
    adp_with_status(L1, D, H, L).
adp_uniq_keys([], []).
adp_uniq_keys([K-Xk-X|Ls], [K-Xk-X|Ms]) :-
    adp_drop_key(Ls, K, Xk, Ls1), adp_uniq_keys(Ls1, Ms).
adp_drop_key([], _, _, []).
adp_drop_key([K-Xk-_|Ls], K, Xk, Ms) :- !, adp_drop_key(Ls, K, Xk, Ms).
adp_drop_key([L|Ls], K, Xk, [L|Ms]) :- adp_drop_key(Ls, K, Xk, Ms).
adp_with_status([], _, _, []).
adp_with_status([K-Xk-X|Ls], D, H, [K-Xk-X-S|Ms]) :- adp_st(D, K, Xk, H, S), adp_with_status(Ls, D, H, Ms).

% ------------------------------------------------------------ hearing

% aeterna_depends_first(+Input, -Ack): heard before memory's own rules
% when the turn is a shape only these rules read: a thing taken back ("They
% stopped serving chili."), what needs what, an "if", or a doer that starts
% with a determiner ("The shop sells bread."). A name ("Sally sells
% seashells.") is memory's.
aeterna_depends_first(Input, Ack) :-
    \+ amem_question(Input),
    aeterna_sentences(Input, [S|_]),
    adp_tokens(S, Ts0, Ws0), adp_trim(Ws0, Ts0, Ws, Ts), Ws = [W1|_],
    (   W1 == if -> true
    ;   adp_need_shape(Ws, _, _, _) -> true
    ;   adp_clause(Ws, Ts, c(_, Pol, _, _, _), m(Shown, _, _)),
        (   Pol == off -> true
        ;   Shown == none -> true
        ;   aeterna_memberchk(W1, [the, a, an, this, that, these, those, our, their])
        )
    ), !,
    aeterna_depends_hear(Input, Ack).

% aeterna_depends_ask_first(+Input, -Reply): a question about a doer these
% rules were told of.
aeterna_depends_ask_first(Input, Reply) :- aeterna_depends_reply(Input, Reply).

aeterna_depends_hear(Input, Ack) :-
    \+ amem_question(Input),
    aeterna_sentences(Input, Ss), Ss = [_|_],
    adp_hear_all(Ss, Acks, Any), Any == yes,
    adp_nonempty(Acks, As), adp_join_sentences(As, Ack).

adp_hear_all([], [], no).
adp_hear_all([S|Ss], [A|As], Any) :-
    (   adp_hear_one(S, A0) -> A = A0, Any = yes, adp_hear_all(Ss, As, _)
    ;   A = '', adp_hear_all(Ss, As, Any)
    ).
adp_nonempty([], []).
adp_nonempty([''|Xs], Ys) :- !, adp_nonempty(Xs, Ys).
adp_nonempty([X|Xs], [X|Ys]) :- adp_nonempty(Xs, Ys).
adp_join_sentences([], '').
adp_join_sentences([A], A) :- !.
adp_join_sentences([A|As], J) :- adp_join_sentences(As, R), adp_cat([A, ' ', R], J).

adp_hear_one(Sentence, Ack) :-
    adp_tokens(Sentence, Ts0, Ws0), adp_trim(Ws0, Ts0, Ws, Ts), Ws = [_, _|_],
    (   adp_need_said(Ws, Ts, Ack) -> true
    ;   adp_if_said(Ws, Ts, Ack) -> true
    ;   adp_clause(Ws, Ts, C, M), adp_keep_clause(C, M), adp_tell(C, Ack)
    ).

% "Chili cheese fries need chili.", "X are made with Y.", "X don't need Y."
adp_need_said(Ws, Ts, Ack) :-
    adp_need_shape(Ws, Xw, Yw, Pol),
    Xw = [X1|_], \+ aeterna_memberchk(X1, [i, you, we, it, they, he, she, what, who, if, there, why, how, everyone]),
    \+ adp_longer(6, Xw), Yw = [_|_], \+ adp_longer(6, Yw),
    \+ aeterna_memberchk('$comma', Xw), \+ aeterna_memberchk('$comma', Yw),
    aeterna_length(Xw, Nx), adp_take(Nx, Ts, Xt0),
    aeterna_length(Ws, L), aeterna_length(Yw, Ny), Sk is L - Ny, adp_drop(Sk, Ts, Yt0),
    adp_items(Xw, Xt0, [X]), adp_items(Yw, Yt0, [Y]),
    adp_tkey(X, Xk), adp_tkey(Y, Yk), Xk \== Yk,
    adp_needs_store(X, Xk, Y, Yk, Pol, Ack).

adp_need_shape(Ws, X, Y, Pol) :-
    aeterna_append(X, Rest, Ws), X = [_|_],
    adp_need_link(Rest, Y, Pol), !.
adp_need_link([V|Y], Y, on) :- aeterna_memberchk(V, [need, needs, require, requires, contain, contains]).
adp_need_link([B, made, P|Y], Y, on) :- aeterna_memberchk(B, [is, are]), aeterna_memberchk(P, [with, from, of, using]).
adp_need_link([V, on|Y], Y, on) :- aeterna_memberchk(V, [depend, depends, rely, relies]).
adp_need_link([C, be, made, without|Y], Y, on) :- aeterna_memberchk(C, ['can\'t', cannot]).
adp_need_link([N, V|Y], Y, off) :-
    aeterna_memberchk(N, ['don\'t', 'doesn\'t']),
    aeterna_memberchk(V, [need, require, contain, have, use]).
adp_need_link([A, not, V|Y], Y, off) :- aeterna_memberchk(A, [do, does]), aeterna_memberchk(V, [need, require, contain]).
adp_need_link([B, not, made, P|Y], Y, off) :- aeterna_memberchk(B, [is, are]), aeterna_memberchk(P, [with, from, of]).
adp_need_link([B, made, without|Y], Y, off) :- aeterna_memberchk(B, [is, are]).
adp_need_link([can, be, made, without|Y], Y, off).

adp_needs_store(X, Xk, Y, Yk, Pol, Ack) :-
    findall(D, aeterna_memory_fact(D, shown, _, _), Ds),
    adp_snapshot(Ds, Before),
    atomic_list_concat_(['thing:', Xk], T),
    (   Pol = on
    ->  adp_retract_thing(T, needs_not, Yk), adp_retract_thing(T, needs, Yk), amem_store(T, needs, Y, ''),
        adp_agree(X, Need, _, _, _), Said = [X, ' ', Need, ' ', Y]
    ;   adp_retract_thing(T, needs, Yk), adp_retract_thing(T, needs_not, Yk), amem_store(T, needs_not, Y, ''),
        adp_agree(X, _, DontNeed, _, _), Said = [X, ' ', DontNeed, ' ', Y]
    ),
    adp_snapshot(Ds, After),
    (   ( adp_thing(_, _, X2, _), adp_tkey(X2, K2), ( K2 == Xk ; K2 == Yk ) )
    ->  adp_cat(['Thank you. I\'ll remember that '|Said], A0), adp_cat([A0, '.'], A1),
        adp_changes(Before, After, [], A1, Ack)
    ;   Ack = ''
    ).
adp_retract_thing(T, R, Yk) :-
    findall(Y, ( aeterna_memory_fact(T, R, Y, _), adp_tkey(Y, Yk) ), Ys), adp_retract_all(T, R, Ys).

% "If they no longer serve chili, they no longer serve chili cheese fries.":
% the second needs the first.
adp_if_said([if|Ws], [_|Ts], Ack) :-
    adp_if_split(Ws, Ts, Aw, At, Bw, Bt),
    adp_clause(Aw, At, c(D, off, K, [Y], _), M),
    adp_clause(Bw, Bt, c(D2, off, K2, [X], _), _),
    D == D2, K == K2, !, adp_keep_clause(c(D, off, K, [Y], plain), M),
    adp_tkey(X, Xk), adp_tkey(Y, Yk), Xk \== Yk,
    adp_recent(D),
    adp_needs_store_for(D, X, Xk, Y, Yk, Ack).
adp_needs_store_for(D, X, Xk, Y, Yk, Ack) :-
    adp_needs_store(X, Xk, Y, Yk, on, Ack0),
    (   Ack0 \== '' -> Ack = Ack0
    ;   adp_shown(D, S), adp_agree(X, Need, _, _, _),
        adp_cat(['Thank you. I\'ll remember that ', X, ' ', Need, ' ', Y, ', so without ', Y, ' ', S,
                 ' would not have them.'], Ack)
    ).

adp_if_split(Ws, Ts, Aw, At, Bw, Bt) :-
    (   aeterna_append(Aw, ['$comma'|B0], Ws) -> true
    ;   aeterna_append(Aw, [then|B0], Ws)
    ),
    Aw = [_|_], ( B0 = [then|Bw] -> true ; Bw = B0 ), Bw = [_|_],
    aeterna_length(Aw, Na), adp_take(Na, Ts, At),
    aeterna_length(Ws, L), aeterna_length(Bw, Nb), Sk is L - Nb, adp_drop(Sk, Ts, Bt).

% A clause told: kept, and what it changes for the rest said.
adp_tell(c(D, Pol, K, Items, Flag), Ack) :-
    adp_recent(D),
    findall(D1, aeterna_memory_fact(D1, shown, _, _), Ds),
    adp_snapshot(Ds, Before),
    adp_keys(Items, Keys),
    adp_store_items(Items, D, Pol, K, Flag),
    adp_snapshot(Ds, After),
    adp_shown(D, S), adp_dverb(D, K, V),
    aeterna_join_list(Items, L),
    (   Pol = on, Flag = also -> adp_cat(['Thank you. I\'ll remember that ', S, ' also ', V, ' ', L, '.'], A0)
    ;   Pol = on, Flag = still -> adp_cat(['Thank you. I\'ll remember that ', S, ' still ', V, ' ', L, '.'], A0)
    ;   Pol = on -> adp_cat(['Thank you. I\'ll remember that ', S, ' ', V, ' ', L, '.'], A0)
    ;   adp_cat(['Thank you. I\'ll remember that ', S, ' no longer ', V, ' ', L, '.'], A0)
    ),
    adp_changes(Before, After, D-K-Keys, A0, Ack).

adp_keys([], []).
adp_keys([X|Xs], [K|Ks]) :- adp_tkey(X, K), adp_keys(Xs, Ks).

adp_store_items([], _, _, _, _).
adp_store_items([X|Xs], D, Pol, K, Flag) :-
    adp_tkey(X, Xk),
    adp_retract_key(D, does, K, Xk), adp_retract_key(D, stopped, K, Xk), adp_retract_key(D, kept, K, Xk),
    adp_shown(D, S0), aeterna_capital(S0, S), adp_dverb(D, K, V),
    (   Pol = on
    ->  adp_cat([S, ' ', V, ' ', X, '.'], Said), adp_put(D, does, K, X, Said),
        %  Said to go on while something it needs is gone: it does, whatever it needs.
        (   ( Flag = still ; adp_st(D, K, Xk, [], off(_, _)) ) -> adp_put(D, kept, K, X, '') ; true )
    ;   adp_cat([S, ' no longer ', V, ' ', X, '.'], Said), adp_put(D, stopped, K, X, Said),
        %  Taken back anew: what was kept going in spite of it is no longer.
        adp_unkeep(D, K, Xk)
    ),
    adp_store_items(Xs, D, Pol, K, Flag).
adp_unkeep(D, K, Yk) :-
    findall(Xk, ( adp_fact(D, kept, K, Xk, _), adp_need(D, K, Xk, Yk, _) ), Xks),
    adp_unkeep_all(Xks, D, K).
adp_unkeep_all([], _, _).
adp_unkeep_all([Xk|Xs], D, K) :- adp_retract_key(D, kept, K, Xk), adp_unkeep_all(Xs, D, K).

adp_snapshot([], []).
adp_snapshot([D|Ds], [D-L|Ls]) :- adp_standing(D, [], L), adp_snapshot(Ds, Ls).

% What the change did to the rest: "The restaurant probably no longer
% serves chili cheese fries either, since they need chili, going by their
% name." Own is D-K-Keys, what was said itself (not told again).
adp_changes(Before, After, Own, A0, Ack) :-
    findall(D-K-X-Yk-How, ( aeterna_member(D-La, After), aeterna_member(K-Xk-X-off(Yk, How), La),
                            \+ adp_own(Own, D, K, Xk),
                            \+ ( aeterna_member(D-Lb, Before), aeterna_member(K-Xk-_-off(Yk, How), Lb) ) ), Offs),
    findall(D-K-X, ( aeterna_member(D-La, After), aeterna_member(K-Xk-X-S, La), S = on(_),
                     \+ adp_own(Own, D, K, Xk),
                     aeterna_member(D-Lb, Before), aeterna_member(K-Xk-_-off(_, _), Lb) ), Ons),
    adp_off_texts(Offs, T1), adp_on_texts(Ons, T2),
    aeterna_append([A0|T1], T2, Ts), adp_join_sentences(Ts, Ack).
adp_own(D-K-Keys, D, K, Xk) :- aeterna_memberchk(Xk, Keys).

adp_off_texts([], []).
adp_off_texts([D-K-X-Yk-How|Os], [T|Ts]) :-
    adp_shown(D, S0), aeterna_capital(S0, S), adp_dverb(D, K, V), adp_item_shown(D, K, Yk, Y),
    adp_agree(X, Need, _, Their, Them),
    (   How = told
    ->  adp_cat([S, ' no longer ', V, ' ', X, ' either, since ', Them, ' ', Need, ' ', Y, '.'], T)
    ;   adp_cat([S, ' probably no longer ', V, ' ', X, ' either, since ', Them, ' ', Need, ' ', Y,
                 ', going by ', Their, ' name.'], T)
    ),
    adp_off_texts(Os, Ts).
adp_on_texts([], []).
adp_on_texts([D-K-X|Os], [T|Ts]) :-
    adp_shown(D, S0), aeterna_capital(S0, S), adp_dverb(D, K, V),
    adp_cat([S, ' probably ', V, ' ', X, ' again.'], T),
    adp_on_texts(Os, Ts).

% Agreement for thing X: [0'n, 0'e, 0'e, 0'd]/[0'n, 0'e, 0'e, 0'd, 0's], "don't need", [0't, 0'h, 0'e, 0'i, 0'r]/[0'i, 0't, 0's], [0't, 0'h, 0'e, 0'y]/[0'i, 0't].
adp_agree(X, Need, Dont, Their, They) :-
    (   adp_plural_thing(X)
    ->  Need = need, Dont = 'don\'t need', Their = their, They = they
    ;   Need = needs, Dont = 'doesn\'t need', Their = its, They = it
    ).
adp_plural_thing(X) :-
    adp_tokens(X, _, Ws), aeterna_append(_, [L], Ws),
    atom_codes(L, Cs), aeterna_append(_, [C, 0's], Cs), C \== 0's, C \== 0'u, C \== 0'i, !.
adp_them(X, Them) :- ( adp_plural_thing(X) -> Them = them ; Them = it ).

adp_item_shown(D, K, Yk, Y) :- adp_thing(D, K, Y, _), adp_tkey(Y, Yk), !.
adp_item_shown(_, _, Yk, Y) :-
    aeterna_memory_fact(T, needs, Y, _), amem_after('thing:', T, _), adp_tkey(Y, Yk), !.
adp_item_shown(_, _, Yk, Yk).

% aeterna_depends_listed(+Doer, +Relation, +Thing, -Text): a told fact, for
% "What did I tell you?": "the restaurant served chili cheese fries" when
% it has since gone with what it needs.
aeterna_depends_listed(D, R, X, Text) :-
    amem_after('does:', R, K), adp_tkey(X, Xk), adp_st(D, K, Xk, [], off(_, _)), !,
    adp_shown(D, S), adp_form(K, vd, F), adp_cat([S, ' ', F, ' ', X], Text).
aeterna_depends_listed(D, R, X, Text) :-
    aeterna_memory_fact(D, R, X, Said), amem_uncap(Said, T0), amem_unstopped(T0, Text).

% ------------------------------------------------------------ questions

aeterna_depends_reply(Input, Reply) :-
    amem_question(Input),
    adp_tokens(Input, Ts0, Ws0), adp_trim(Ws0, Ts0, Ws1, Ts1),
    ( aeterna_append(Ws2, [please], Ws1) -> aeterna_length(Ws2, N2), adp_take(N2, Ts1, Ts2) ; Ws2 = Ws1, Ts2 = Ts1 ),
    adp_ask(Ws2, Ts2, Reply), !.

% "If they stopped serving chili, would they still serve chili cheese
% fries?": what it was told, with that taken back for this answer only.
adp_ask([if|Ws], [_|Ts], Reply) :- !,
    adp_if_split(Ws, Ts, Aw, At, Bw, Bt),
    adp_clause(Aw, At, c(D, off, K, Ys, _)),
    adp_keys(Ys, Yks), adp_hyp(Yks, D, K, H),
    adp_tail(Bw, Bt, Bw1, Bt1),
    adp_question(Bw1, Bt1, H, D, Reply).
adp_ask(Ws, Ts, Reply) :- adp_question(Ws, Ts, [], _, Reply).

adp_hyp([], _, _, []).
adp_hyp([Yk|Ys], D, K, [D-K-Yk|H]) :- adp_hyp(Ys, D, K, H).

% adp_question(+Ws, +Ts, +Hyp, ?Doer, -Reply). Doer is bound by an [0'i, 0'f].
adp_question(Ws, Ts, H, D0, Reply) :-
    adp_sense_shape(Ws, Sw, Rest), !,
    (   Sw = [] -> true ; adp_known_doer(Sw, D0) ),
    adp_suffix(Ts, Rest, RestT),
    adp_verb_thing(Rest, RestT, D0, K, Xk, X),
    adp_recent(D0),
    adp_st(D0, K, Xk, H, S),
    adp_sense_reply(S, D0, K, X, H, Reply).
adp_question([W|Ws], [_|Ts], H, D, Reply) :-
    aeterna_memberchk(W, [does, do, will, would]),
    adp_doer_split(Ws, Ts, D, Rest, RestT),
    adp_strip_adv(Rest, RestT, R1, T1),
    adp_verb_thing(R1, T1, D, K, Xk, X),
    adp_recent(D),
    adp_st(D, K, Xk, H, S),
    adp_does_reply(S, D, K, X, H, Reply).
adp_question([B|Ws], [_|Ts], H, D, Reply) :-
    aeterna_memberchk(B, [is, are]),
    adp_doer_split(Ws, Ts, D, Rest, RestT),
    adp_strip_adv(Rest, RestT, R1, T1), R1 = [V|_], adp_ing(V),
    adp_verb_thing(R1, T1, D, K, Xk, X),
    adp_recent(D),
    adp_st(D, K, Xk, H, S),
    adp_does_reply(S, D, K, X, H, Reply).
adp_question([what, A|Ws], [_, _|Ts], [], D, Reply) :-
    aeterna_memberchk(A, [does, do]),
    adp_doer_split(Ws, Ts, D, Rest, _),
    adp_strip_adv(Rest, Rest, [V], _),
    adp_vkey(V, K), adp_thing(D, K, _, _), !,
    adp_recent(D),
    adp_what_reply(D, K, Reply).
adp_question([why|Ws], [_|Ts], [], D, Reply) :-
    adp_why_shape(Ws, Ts, D, R, RT),
    adp_verb_thing(R, RT, D, K, Xk, X),
    adp_recent(D),
    adp_st(D, K, Xk, [], S),
    adp_why_reply(S, D, K, X, Reply).

% "Does it make sense (for S) to serve X?", "Would it make sense to keep
% serving X?", "Should they (still) serve X?", "Is it sensible to ...?"
adp_sense_shape(Ws, Sw, Rest) :-
    (   Ws = [A, it, make, sense|R0], aeterna_memberchk(A, [does, would, will, could, do])
    ;   Ws = [A, it, still, make, sense|R0], aeterna_memberchk(A, [does, would])
    ;   Ws = [is, it, J|R0], aeterna_memberchk(J, [sensible, reasonable, logical, wise])
    ;   Ws = [would, it, be, J|R0], aeterna_memberchk(J, [sensible, reasonable, logical, wise])
    ), !,
    (   aeterna_append([for|Sw], [to|R1], R0) -> true ; R0 = [to|R1], Sw = [] ),
    adp_keep(R1, Rest).
adp_sense_shape([M|Ws], Sw, Rest) :-
    aeterna_memberchk(M, [should, can, could]),
    aeterna_append(Sw, R0, Ws), Sw = [_|_], \+ adp_longer(5, Sw), adp_known_doer(Sw, _), !,
    adp_strip_adv(R0, R0, R1, _), adp_keep(R1, Rest).
% The typed words for the last words Ws of a sentence typed Ts.
adp_suffix(Ts, Ws, Rt) :-
    aeterna_length(Ts, L), aeterna_length(Ws, N), Sk is L - N, adp_drop(Sk, Ts, Rt).

adp_keep([K, V|R], [V|R]) :- aeterna_memberchk(K, [keep, continue, go]), adp_ing(V), !.
adp_keep([still|R], Rest) :- !, adp_keep(R, Rest).
adp_keep(R, R).

adp_why_shape(Ws, Ts, D, R, RT) :-
    (   Ws = [N|W1], aeterna_memberchk(N, ['doesn\'t', 'don\'t', 'didn\'t', 'can\'t', 'won\'t', 'isn\'t', 'aren\'t']), Skip = 1
    ;   Ws = [A|W1], aeterna_memberchk(A, [does, do, did, is, are, can, would]), Skip = 1
    ), adp_drop(Skip, Ts, T1),
    adp_doer_split(W1, T1, D, R0, RT0),
    (   R0 = [no, longer|R], adp_drop(2, RT0, RT)
    ;   R0 = [not|R], adp_drop(1, RT0, RT)
    ;   R0 = [S|R], aeterna_memberchk(S, [stop, quit]), adp_drop(1, RT0, RT)
    ;   R = R0, RT = RT0
    ), !.

% The doer's words, then the rest: the shortest split that names a doer.
adp_doer_split(Ws, Ts, D, Rest, RestT) :-
    aeterna_append(Sw, Rest, Ws), Sw = [_|_], \+ adp_longer(5, Sw),
    adp_known_doer(Sw, D), !,
    aeterna_length(Sw, N), adp_drop(N, Ts, RestT).

adp_strip_adv([A|Ws], [_|Ts], R, RT) :-
    aeterna_memberchk(A, [still, ever, really, actually, now, also, even, usually]), !, adp_strip_adv(Ws, Ts, R, RT).
adp_strip_adv(Ws, Ts, Ws, Ts).

% The verb, then the thing: a verb D was said to do, else any verb form
% when D was said to do only one.
adp_verb_thing([V|Xw], [_|Xt], D, K, Xk, X) :-
    adp_vkey(V, K0),
    (   adp_thing(D, K0, _, _) -> K = K0
    ;   findall(K1, adp_thing(D, K1, _, _), Ks0), adp_uniq(Ks0, [K]),
        ( adp_tag(V, vb) ; adp_ing(V) ; adp_tag(V, vs) ), adp_vkey(V, K)
    ), !,
    adp_tail(Xw, Xt, Xw1, Xt1),
    adp_items(Xw1, Xt1, [X0]), adp_tkey(X0, Xk),
    ( adp_thing(D, K, X1, _), adp_tkey(X1, Xk) -> X = X1 ; X = X0 ).

% ------------------------------------------------------------ replies

adp_does_reply(on(told), D, K, X, H, R) :-
    adp_shown(D, S), adp_dverb(D, K, V),
    (   H = [] -> adp_cat(['Yes. You told me ', S, ' ', V, ' ', X, '.'], R)
    ;   adp_agree(X, Need, _, _, _),
        adp_cat(['Yes, as far as I know. You told me ', S, ' ', V, ' ', X, ', and nothing ', X, ' ', Need,
                 ' would be gone.'], R)
    ).
adp_does_reply(on(kept), D, K, X, _, R) :-
    adp_shown(D, S), adp_dverb(D, K, V),
    adp_cat(['Yes. You told me ', S, ' still ', V, ' ', X, '.'], R).
adp_does_reply(off(told), D, K, X, H, R) :-
    adp_shown(D, S), adp_form(K, ving, G),
    (   adp_tkey(X, Xk), aeterna_memberchk(D-K-Xk, H) -> adp_cat(['No: not if ', S, ' stopped ', G, ' ', X, '.'], R)
    ;   adp_cat(['No. You told me ', S, ' stopped ', G, ' ', X, '.'], R)
    ).
adp_does_reply(off(Yk, How), D, K, X, H, R) :-
    adp_reason(D, K, X, Yk, How, H, Why),
    adp_shown(D, S), adp_form(K, vb, B), adp_them(X, Them),
    (   How = told -> Lead = 'No. ' ; Lead = 'Probably not. ' ),
    (   H = [] -> adp_cat([Lead, Why, '.'], R)
    ;   adp_cat([Lead, Why, ', so without it ', S, ' could not ', B, ' ', Them, '.'], R)
    ).
adp_does_reply(unknown, D, K, X, _, R) :-
    adp_shown(D, S), adp_dverb(D, K, V),
    adp_cat(['I don\'t know. You haven\'t told me whether ', S, ' ', V, ' ', X, '.'], R).

% Why X is off: "chili cheese fries need chili, going by their name, and the
% restaurant no longer serves chili" (with an [0'i, 0'f], only what X needs).
adp_reason(D, K, X, Yk, How, H, Why) :-
    adp_item_shown(D, K, Yk, Y), adp_agree(X, Need, _, Their, _),
    aeterna_capital(X, Xc),
    (   How = told -> adp_cat([Xc, ' ', Need, ' ', Y], W0)
    ;   adp_cat([Xc, ' ', Need, ' ', Y, ', going by ', Their, ' name'], W0)
    ),
    (   H \= [] -> Why = W0
    ;   adp_gone(D, K, Yk, Gone), adp_cat([W0, ', and ', Gone], Why)
    ).
% Why Y itself is gone: told, or gone for want of something in turn.
adp_gone(D, K, Yk, Gone) :-
    adp_shown(D, S), adp_dverb(D, K, V), adp_item_shown(D, K, Yk, Y),
    (   adp_st(D, K, Yk, [], off(told)) -> adp_cat([S, ' no longer ', V, ' ', Y], Gone)
    ;   adp_cat([S, ' probably no longer ', V, ' ', Y], Gone)
    ).

adp_sense_reply(off(Yk, How), D, K, X, H, R) :-
    adp_reason(D, K, X, Yk, How, H, Why), adp_form(K, vb, B), adp_them(X, Them),
    (   How = told -> Lead = 'No. ', Little = 'no' ; Lead = 'Not really. ', Little = 'little' ),
    (   H = [] -> adp_cat([Lead, Why, ', so it makes ', Little, ' sense to ', B, ' ', Them, '.'], R)
    ;   adp_cat([Lead, Why, ', so without it, it would make ', Little, ' sense to ', B, ' ', Them, '.'], R)
    ).
adp_sense_reply(off(told), D, K, X, H, R) :-
    adp_shown(D, S), adp_form(K, ving, G),
    (   adp_tkey(X, Xk), aeterna_memberchk(D-K-Xk, H) -> adp_cat(['Not if ', S, ' stopped ', G, ' ', X, '.'], R)
    ;   adp_cat(['I can\'t say. You told me ', S, ' stopped ', G, ' ', X, ', but not why.'], R)
    ).
adp_sense_reply(on(kept), D, K, X, _, R) :-
    adp_shown(D, S), adp_dverb(D, K, V), adp_tkey(X, Xk),
    (   adp_need(D, K, Xk, Yk, _), adp_st(D, K, Yk, [], St), St \= on(_), St \= unknown
    ->  adp_item_shown(D, K, Yk, Y), adp_agree(X, Need, _, _, _),
        adp_cat(['Perhaps not, but you told me ', S, ' still ', V, ' ', X, ', though ', X, ' ', Need, ' ', Y,
                 ' and ', S, ' no longer ', V, ' ', Y, '.'], R)
    ;   adp_cat(['Yes. You told me ', S, ' still ', V, ' ', X, '.'], R)
    ).
adp_sense_reply(S0, D, K, X, H, R) :-
    ( S0 = on(told) ; S0 = unknown ),
    adp_tkey(X, Xk),
    (   adp_need(D, K, Xk, Yk, How), adp_st(D, K, Yk, H, on(_))
    ->  adp_shown(D, S), adp_dverb(D, K, V), adp_item_shown(D, K, Yk, Y), adp_agree(X, Need, _, Their, _),
        aeterna_capital(X, Xc),
        (   How = told -> adp_cat(['Yes. ', Xc, ' ', Need, ' ', Y, ', and ', S, ' ', V, ' ', Y, '.'], R)
        ;   adp_cat(['Yes. ', Xc, ' ', Need, ' ', Y, ', going by ', Their, ' name, and ', S, ' ', V, ' ', Y, '.'], R)
        )
    ;   S0 = on(told) -> R = 'Yes, as far as I know: nothing it needs is missing.'
    ;   fail
    ).

adp_why_reply(off(Yk, How), D, K, X, R) :-
    adp_reason(D, K, X, Yk, How, [], Why0), atom_codes(Why0, [C|Cs]),
    ( C >= 0'A, C =< 0'Z -> L is C + 32 ; L = C ), atom_codes(Why, [L|Cs]),
    (   How = told -> adp_cat(['Because ', Why, '.'], R) ; adp_cat(['Probably because ', Why, '.'], R) ).
adp_why_reply(off(told), D, K, X, R) :-
    adp_shown(D, S), adp_form(K, ving, G),
    adp_cat(['You told me ', S, ' stopped ', G, ' ', X, ', but not why.'], R).
adp_why_reply(on(_), D, K, X, R) :-
    adp_shown(D, S), adp_dverb(D, K, V),
    adp_cat(['As far as I know, ', S, ' still ', V, ' ', X, '.'], R).

% "What does the restaurant serve?": what it does, what it stopped, and what
% it probably stopped with it.
adp_what_reply(D, K, R) :-
    adp_standing(D, [], L),
    findall(X, aeterna_member(K-_-X-on(_), L), On),
    findall(X, aeterna_member(K-_-X-off(told), L), Off),
    findall(X-Yk-How, aeterna_member(K-_-X-off(Yk, How), L), Gone),
    adp_shown(D, S), aeterna_capital(S, Sc), adp_dverb(D, K, V),
    (   On = [] -> P1 = [] ; aeterna_join_list(On, L1), adp_cat(['You told me ', S, ' ', V, ' ', L1, '.'], A1), P1 = [A1] ),
    (   Off = [] -> P2 = [] ; aeterna_join_list(Off, L2), adp_cat([Sc, ' no longer ', V, ' ', L2, '.'], A2), P2 = [A2] ),
    adp_gone_texts(Gone, D, K, P3),
    aeterna_append(P1, P2, P12), aeterna_append(P12, P3, Ps), Ps = [_|_],
    adp_join_sentences(Ps, R).
adp_gone_texts([], _, _, []).
adp_gone_texts([X-Yk-How|Gs], D, K, [T|Ts]) :-
    adp_shown(D, S0), aeterna_capital(S0, S), adp_dverb(D, K, V), adp_item_shown(D, K, Yk, Y),
    adp_agree(X, Need, _, Their, Them),
    (   How = told -> adp_cat([S, ' no longer ', V, ' ', X, ', since ', Them, ' ', Need, ' ', Y, '.'], T)
    ;   adp_cat([S, ' probably no longer ', V, ' ', X, ', since ', Them, ' ', Need, ' ', Y, ', going by ', Their, ' name.'], T)
    ),
    adp_gone_texts(Gs, D, K, Ts).
