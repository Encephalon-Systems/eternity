% Reading past slips of grammar: "what my dog called" is read as "What is my
% dog called?". Not in Lexi, so in a file of its own with its own cases
% (tests/aeterna_grammar_cases.pl).
%
% aeterna_grammar_fix(+Input, -Fixed): Input in the words her rules know;
%   fails when there is nothing to put right.
% aeterna_grammar_note(+Input, -Text): that reading, to be shown:
%   'that as "What is my dog called?"'. Fails when only an apostrophe, a
%   capital or the question mark was missing: too small to mention.
%
% One sentence at a time, by the rules of agr_rule/3 and no others: each
% names the words it moves or mends, so an ordinary sentence comes through
% untouched. The host answers the turn as typed when the reading draws no
% answer.
%
% Requires unicode.pl, aeterna_data.pl, aeterna.pl, aeterna_ext.pl and
% aeterna_memory.pl. Portable ISO Prolog.

aeterna_grammar_fix(Input, Fixed) :-
    agr_read(Input, _, Fixed), Fixed \== Input.

aeterna_grammar_note(Input, Text) :-
    agr_read(Input, yes, Fixed),
    atomic_list_concat_(['that as "', Fixed, '"'], Text).

% agr_read(+Input, -Worth, -Fixed): Worth is yes when words were changed.
agr_read(Input, Worth, Fixed) :-
    atom_codes(Input, Cs0), aeterna_curly(Cs0, Cs),
    agr_tokens(Cs, Ts0, End), agr_greeting(Ts0, Ts),
    Ts = [_, _|_], aeterna_length(Ts, N), N =< 14,
    agr_lower(Ts, Ls),
    agr_spell(Ls, Es, Spelt),
    ( agr_asked(End, Es, As) -> true ; As = Es ),
    agr_mend(6, As, Ts, Ms),
    (   Ms \== Es -> Worth = yes
    ;   Worth = no,
        ( Spelt == yes -> true ; End \== '?', End \== '!', agr_question(Ms) )
    ),
    ( End \== '!', agr_question(Ms) -> Mark = '?' ; Mark = End ),
    agr_write(Ms, Ts, Os), agr_join(Os, Mark, Fixed).

% "Whales is mammals?": only the mark says it is a question.
agr_asked('?', Ls, [B1|T]) :-
    aeterna_append(S, [B|O], Ls), aeterna_memberchk(B, [is, are]), agr_subject(S), \+ S = [i],
    ( O = [N] ; O = [A, N], aeterna_memberchk(A, [a, an]) ), agr_noun(N), !,
    agr_be_for(S, B, B1), aeterna_append(S, O, T).

agr_mend(0, Ls, _, Ls) :- !.
agr_mend(N, Ls, Ts, Ms) :- agr_rule(Ls, Ts, L1), L1 \== Ls, !, N1 is N - 1, agr_mend(N1, L1, Ts, Ms).
agr_mend(_, Ls, _, Ls).

% ------------------------------------------------------------- the words

% Split at spaces; the mark that ends the turn apart. Fails when there is
% another sentence or a clause inside.
agr_tokens(Cs, Ts, End) :-
    aeterna_reverse(Cs, R0), agr_blank(R0, R1), agr_end(R1, R2, End),
    aeterna_reverse(R2, Body), agr_split(Body, Ts), \+ agr_clauses(Ts).
agr_end([0'?|R], R1, '?') :- !, agr_marks(R, R1).
agr_end([0'!|R], R1, '!') :- !, agr_marks(R, R1).
agr_end([0'.|R], R1, '.') :- !, agr_marks(R, R1).
agr_end(R, R, '').
agr_marks([C|R], R1) :- aeterna_memberchk(C, [0'?, 0'!, 0'., 0' ]), !, agr_marks(R, R1).
agr_marks(R, R).
agr_blank([C|Cs], R) :- C =< 32, !, agr_blank(Cs, R).
agr_blank(Cs, Cs).

agr_split(Cs0, Ts) :-
    agr_blank(Cs0, Cs),
    ( Cs == [] -> Ts = [] ; agr_word(Cs, W, R), atom_codes(T, W), Ts = [T|Ts1], agr_split(R, Ts1) ).
agr_word([C|Cs], [C|W], R) :- C > 32, !, agr_word(Cs, W, R).
agr_word(Cs, [], Cs).

agr_clauses([_|Ts]) :- agr_marked(Ts), !.
agr_clauses([T|_]) :- agr_marked([T]), agr_lower([T], [L]), \+ agr_hello(L).
agr_marked(Ts) :-
    aeterna_member(T, Ts), atom_codes(T, Cs), aeterna_append(_, [C], Cs),
    aeterna_memberchk(C, [0',, 0'., 0';, 0':, 0'?, 0'!]), !.

% "Hey, whats my name"
agr_greeting([T|Ts], Ts) :- Ts = [_, _|_], agr_lower([T], [L]), agr_hello(L), !.
agr_greeting(Ts, Ts).
agr_hello(L) :- aeterna_memberchk(L, [hi, hey, hello, 'hi,', 'hey,', 'hello,', 'hi!', 'hey!', 'hello!', so, 'so,', ok, 'ok,', please]).

agr_lower([], []).
agr_lower([T|Ts], [L|Ls]) :- atom_codes(T, Cs), aeterna_lower_codes(Cs, Lc), atom_codes(L, Lc), agr_lower(Ts, Ls).

% Apostrophes and spaces left out. Spelt is yes when there were any.
agr_spell(['what\'s'|T], [what, is|T1], S) :- \+ agr_set_phrase(T), !, agr_spell_(T, T1, S).
agr_spell([W|T], Es, yes) :- agr_apart(W, A, B), \+ agr_set_phrase(T), !, agr_spell_(T, T1, _), Es = [A, B|T1].
agr_spell(Ls, Es, S) :- agr_spell_(Ls, Es, S).
agr_spell_([], [], _).
agr_spell_([W|T], [V|T1], S) :- agr_missing(W, V), !, S = yes, agr_spell_(T, T1, _).
agr_spell_([F, color|T], [F, colour|T1], S) :-
    aeterna_memberchk(F, [favourite, favorite]), \+ agr_kept_color, !, S = yes, agr_spell_(T, T1, _).
agr_spell_([W|T], [W|T1], S) :- agr_spell_(T, T1, S).

% Told before colour and color were one word to her: asked for as it was kept.
agr_kept_color :-
    aeterna_memory_fact(_, R, _, _), aeterna_words(R, Ws), aeterna_memberchk(color, Ws), !.

% "What's up?" has rules of its own.
agr_set_phrase([W|_]) :- aeterna_memberchk(W, [up, new, going, been, happening, good, wrong]).

agr_apart(whats, what, is).    agr_apart(whatis, what, is).   agr_apart(whos, who, is).
agr_apart(whois, who, is).     agr_apart(wheres, where, is).  agr_apart(whereis, where, is).
agr_apart(hows, how, is).      agr_apart(whens, when, is).    agr_apart(whatare, what, are).
agr_apart(howmany, how, many). agr_apart(howmuch, how, much). agr_apart(tellme, tell, me).

agr_missing(im, 'i\'m').       agr_missing(ive, 'i\'ve').     agr_missing(dont, 'don\'t').
agr_missing(doesnt, 'doesn\'t'). agr_missing(didnt, 'didn\'t'). agr_missing(isnt, 'isn\'t').
agr_missing(cant, 'can\'t').   agr_missing(arent, 'aren\'t'). agr_missing(wasnt, 'wasn\'t').

% ------------------------------------------------------------- the rules
%
% agr_rule(+Words, +Typed, -Mended): one step. Words are in small letters.

% -- what kind of turn it is
agr_rule([tell, about|T], _, [tell, me, about|T]).
agr_rule([M, you, V|T], _, [M, you, B|T]) :- aeterna_memberchk(M, [can, could, will]), agr_plain_verb(V, B).
agr_rule([tell, me, W|T], _, [W, B|S]) :-
    agr_wh(W), aeterna_append(S, [B], T), agr_be(B), agr_subject(S).

agr_rule([give, me, information, P|T], _, [tell, me, about|T]) :- T = [_|_], aeterna_memberchk(P, [of, on, about]).
agr_rule([i, want, to, V|T], _, [i, want, to, B|T]) :- agr_know(V, B).

% -- names
agr_rule([what, is, Y, name], _, [what, is, your, name]) :- aeterna_memberchk(Y, [you, yours]).
agr_rule([me, name|T], _, [my, name|T]).
agr_rule([my, name, N], Ts, [my, name, is, N]) :- agr_name(N, Ts).
agr_rule([my, A, name, is|T], _, [my, X, is, called|T]) :- T = [_|_], agr_whose(A, X).
agr_rule([my, X, is, name|T], _, [my, X, is, called|T]) :- T = [_|_], amem_living(X).
agr_rule([my, X, called, N], Ts, [my, X, is, called, N]) :- agr_pet(X), agr_name(N, Ts).
agr_rule([my, X, P, V|T], _, [my, X, V|T]) :-
    amem_living(X), aeterna_memberchk(P, [he, she, it]),
    aeterna_memberchk(V, [is, was, has, likes, loves, hates, lives, eats]).
agr_rule([what, is, my, A, name], _, [what, is, my, X, called]) :- agr_whose(A, X).
agr_rule([what, my, A, name|T], _, [what, is, my, X, called]) :- ( T = [] ; T = [is] ), agr_whose(A, X).

% -- what the user says of themselves
agr_rule([i, V|T], _, [i, B|T]) :- agr_mine(V, B).
agr_rule([i, am, L, in|T], _, [i, live, in|T]) :- aeterna_memberchk(L, [live, living]).
agr_rule(['i\'m', L, in|T], _, [i, live, in|T]) :- aeterna_memberchk(L, [live, living]).
agr_rule([i, am, V, X], _, [i, V, X]) :- aeterna_memberchk(V, [like, love, hate]), agr_noun(X).
agr_rule([i, living, in|T], _, [i, live, in|T]).
agr_rule([i, have, X|T], _, [i, have, a, X|T]) :-
    amem_living(X), X \== fish, ( T = [] ; T = [W|_], aeterna_memberchk(W, [called, named]) ).
agr_rule([my, F, X, are, V], _, [my, F, X, is, V]) :- agr_favourite(F), agr_noun(X), \+ agr_plural(X).
agr_rule([my, F, X, V], _, [my, F, X, is, V]) :- agr_favourite(F), agr_kind_of_thing(X), \+ agr_be(V).

% -- a question in the order of a statement
agr_rule([where, i, am, living], _, [where, do, i, live]).
agr_rule([how, A|T], _, [how, A, B1|S]) :-
    aeterna_memberchk(A, [old, tall, big, long, heavy]), aeterna_append(S, [B], T), agr_be(B), agr_subject(S), agr_be_for(S, B, B1).
agr_rule([what, day, D, is], _, [what, day, is, D]) :- aeterna_memberchk(D, [today, tomorrow, yesterday]).
agr_rule([how, many, D, A, B, until|T], _, [how, many, D, until|T]) :-
    agr_span(_, D), aeterna_memberchk([A, B], [[there, are], [it, is], [is, it], [there, is]]).
agr_rule([what|T], _, [what, does, X, mean]) :-
    (   T = [X, M] ; T = [M, X] ; T = [does, M, X] ), aeterna_memberchk(M, [mean, means]),
    \+ aeterna_memberchk(X, [does, do, that, this, it, you, i]), aeterna_word(X, _, _).
agr_rule([do, you, can|T], _, [can, you|T]) :- T = [_|_].
agr_rule([what, D, it, is], _, [what, D, is, it]) :- aeterna_memberchk(D, [day, time, date, month, year]).
agr_rule([W|T], _, [W, B1|S]) :-
    agr_wh(W), aeterna_append(S, [B], T), agr_be(B), agr_subject(S), agr_be_for(S, B, B1).
agr_rule([what, my|T], _, [what, is, my|T1]) :-
    aeterna_append(S0, [C], T), aeterna_memberchk(C, [called, named]), S0 = [_|_],
    ( aeterna_append(S1, [is], S0) -> true ; S1 = S0 ), S1 = [_|_], aeterna_append(S1, [C], T1).
agr_rule([what, D|T], _, [what, is, D|T]) :-
    aeterna_memberchk(D, [my, your, the]), aeterna_length(T, N), N =< 3,
    aeterna_append(_, [L], T), agr_noun(L),
    \+ ( aeterna_word(L, _, Cats), ( aeterna_memberchk(vd, Cats) ; aeterna_memberchk(vs, Cats) ) ),
    \+ aeterna_memberchk(L, [hell, heck, fuck]),
    \+ ( aeterna_member(V, T), ( agr_be(V) ; aeterna_memberchk(V, [do, does, did, can, will, has, have]) ) ).
agr_rule([what, X, Op|T], _, [what, is, X, Op|T]) :-
    T = [_|_], agr_digits(X), aeterna_memberchk(Op, [of, plus, minus, times, divided, percent, (+), (-), (*), (/)]).
agr_rule([what, is, the, P, F, X], _, [what, is, P, of, X]) :-
    aeterna_memberchk(F, [from, of]), agr_digits(X), atom_codes(P, Cs), aeterna_append(_, [0'%], Cs).
agr_rule([how, much, is, X, and, Y], _, [how, much, is, X, plus, Y]) :- agr_digits(X), agr_digits(Y).
agr_rule([W|T], _, [W, D|T1]) :-
    aeterna_memberchk(W, [what, where, how]), aeterna_append(S, [V], T), agr_subject(S),
    ( agr_plain_verb(V, B) -> true ; B = V ),
    aeterna_memberchk(B, [eat, live, drink, like, need, want, mean, sleep, do]),
    ( agr_one(S) -> D = does ; B == mean -> D = does ; D = do ), aeterna_append(S, [B], T1).
agr_rule([what|T], _, [what, can|T1]) :-
    aeterna_append(S, [can, do], T), agr_subject(S), aeterna_append(S, [do], T1).
agr_rule([what, K|T], _, [what, Ks, of|T1]) :-
    agr_kinds(K, Ks), ( T = [of|T0] -> true ; T0 = T ),
    aeterna_append(S, [there, are], T0), S = [_|_], aeterna_append(S, [are, there], T1).
agr_rule([what, Ks, X, are, there], _, [what, Ks, of, X, are, there]) :- agr_kinds(_, Ks), X \== of.

% -- words that do not agree
agr_rule([how, M, D|T], _, [how, many, Ds|T]) :-
    aeterna_memberchk(M, [many, much]), agr_span(D0, Ds), ( D == D0 ; D == Ds, M == much ).
agr_rule(Ls, _, Ms) :- agr_lead(Ls, Pre, [B|T]), agr_be(B), agr_be_wrong(T, B, B1), aeterna_append(Pre, [B1|T], Ms).
agr_rule(Ls, _, Ms) :-
    agr_lead(Ls, Pre, [D|T]), aeterna_memberchk(D, [do, does]),
    aeterna_append(S, [V|R], T), agr_subject(S),
    (   Pre = [], agr_be(V), R = [_|_] -> agr_be_for(S, V, V1), aeterna_append([V1|S], R, Ms)
    ;   Pre = [], aeterna_memberchk(V, [a, an]) -> aeterna_append([is|S], [V|R], Ms)
    ;   ( agr_plain_verb(V, B) -> true ; B = V ), agr_verb(B),
        ( agr_one(S) -> D1 = does ; agr_many(S), B \== mean -> D1 = do ; D1 = D ),
        aeterna_append(S, [B|R], T1), aeterna_append(Pre, [D1|T1], Ms)
    ), !.
agr_rule(Ls, _, Ms) :-
    aeterna_append(Pre, [square, root, X|T], Ls), agr_digits(X),
    aeterna_append(Pre, [square, root, of, X|T], Ms).

agr_lead([W|T], [W], T) :- agr_wh(W).
agr_lead([D|T], [], [D|T]) :- aeterna_memberchk(D, [do, does, is, are]).

agr_know(knows, know).  agr_know(learns, learn).
agr_digits(X) :- atom_codes(X, [C|_]), C >= 0'0, C =< 0'9.
agr_wh(W) :- aeterna_memberchk(W, [what, who, where, how, when]).
agr_be(B) :- aeterna_memberchk(B, [is, are, am]).
agr_span(day, days).   agr_span(week, weeks). agr_span(month, months).
agr_span(year, years). agr_span(hour, hours). agr_span(minute, minutes).
agr_kinds(kind, kinds). agr_kinds(kinds, kinds). agr_kinds(type, types). agr_kinds(types, types).
agr_favourite(F) :- aeterna_memberchk(F, [favourite, favorite]).
agr_kind_of_thing(X) :- aeterna_memberchk(X, [colour, color, food, animal, book, film, movie, song, game, sport, band, drink, show, number, subject]).
agr_mine(has, have). agr_mine(is, am). agr_mine(are, am). agr_mine(V, B) :- agr_plain_verb(V, B).
agr_pet(X) :- aeterna_memberchk(X, [dog, puppy, cat, kitten, horse, rabbit, hamster, parrot, bird, fish, pet]).

% "dog", "dogs", "dog's": whose name it is.
agr_whose(A, X) :- amem_living(A), !, X = A.
agr_whose(A, X) :-
    atom_codes(A, Cs), ( aeterna_append(Xs, [0'\', 0's], Cs) ; aeterna_append(Xs, [0's], Cs) ),
    atom_codes(X, Xs), amem_living(X), !.

% A name: typed with a capital, or one the dictionary has as a name.
agr_name(N, Ts) :-
    ( aeterna_member(T, Ts), agr_lower([T], [N]), amem_capitalised(T) -> true ; ( aeterna_word(N, _, Cats), aeterna_memberchk(pn, Cats) ) ), !.

% Who or what is asked about: "you", "a koala", "my dog", "koalas".
agr_subject([P]) :- aeterna_memberchk(P, [i, you, he, she, it, we, they]), !.
agr_subject([D, N]) :- aeterna_memberchk(D, [a, an, the, my, your]), agr_noun(N), !.
agr_subject([N]) :- agr_noun(N), \+ aeterna_memberchk(N, [time, day, date, a, an, the, my, your, much, many, old, else, this, that]), !.
agr_noun(N) :- aeterna_word(N, _, Cats), ( aeterna_memberchk(n, Cats) ; aeterna_memberchk(npl, Cats) ), !.
agr_plural(N) :- aeterna_word(N, _, Cats), aeterna_memberchk(npl, Cats), \+ aeterna_memberchk(n, Cats), !.

agr_one([D, _]) :- aeterna_memberchk(D, [a, an]).
agr_one([P]) :- aeterna_memberchk(P, [he, she, it]).
agr_many([P]) :- aeterna_memberchk(P, [i, you, we, they]), !.
agr_many(S) :- aeterna_append(_, [N], S), agr_plural(N), !.

agr_be_for([i], _, am) :- !.
agr_be_for(S, _, are) :- agr_many(S), !.
agr_be_for(S, _, is) :- agr_one(S), !.
agr_be_for(_, B, B).
agr_be_wrong([you|_], is, are).
agr_be_wrong([D|_], are, is) :- aeterna_memberchk(D, [a, an]).
agr_be_wrong([N|_], is, are) :- agr_many([N]), N \== i.

% "eats" to "eat", for the verbs of everyday questions.
agr_verb(B) :- aeterna_memberchk(B, [eat, live, drink, like, love, need, want, mean, sleep, have, work, know, tell, play, hate, do, make, say]).
agr_plain_verb(has, have) :- !.
agr_plain_verb(does, do) :- !.
agr_plain_verb(V, B) :-
    atom_codes(V, Cs), aeterna_append(Bs, [0's], Cs), atom_codes(B, Bs), agr_verb(B), !.

% ------------------------------------------------------------- the turn again

agr_question([W, B|_]) :- agr_wh(W), aeterna_memberchk(B, [is, are, am, was, were, do, does, did, can, many, much, old]), !.
agr_question([what, kinds|_]) :- !.
agr_question([what, _, B|_]) :- aeterna_memberchk(B, [is, are, do, does]), !.
agr_question([B, S|_]) :-
    aeterna_memberchk(B, [is, are, am, do, does, did, can, could]),
    ( agr_subject([S]) ; aeterna_memberchk(S, [a, an, the, my, your]) ), !.

% Each word as it was typed, but for the capital that began the turn.
agr_write([L|Ls], [_|Ts], [O|Os]) :-
    agr_typed(L, Ts, L1), agr_i(L1, L2), atom_codes(L2, [C|Cs]),
    ( C >= 0'a, C =< 0'z -> U is C - 32 ; U = C ), atom_codes(O, [U|Cs]),
    agr_rest(Ls, Ts, Os).
agr_rest([], _, []).
agr_rest([L|Ls], Ts, [O|Os]) :- agr_typed(L, Ts, L1), agr_i(L1, O), agr_rest(Ls, Ts, Os).
agr_typed(L, Ts, T) :- aeterna_member(T, Ts), agr_lower([T], [L]), !.
agr_typed(L, _, L).
agr_i(i, 'I') :- !.
agr_i('i\'m', 'I\'m') :- !.
agr_i('i\'ve', 'I\'ve') :- !.
agr_i(W, W).

agr_join([W], Mark, A) :- !, atomic_list_concat_([W, Mark], A).
agr_join([W|Ws], Mark, A) :- agr_join(Ws, Mark, R), atomic_list_concat_([W, ' ', R], A).
