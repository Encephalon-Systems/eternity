% aeterna_turns.pl — two moves Lexi makes with a whole turn, ported from
% crates/lexi/src/answer (turns.rs, conversation.rs) and checked against
% Lexi by tests/run.sh (lexi:turn-cases).
%
%   aeterna_greeting_split(Input, Rest)
%       "Hello. Do you remember my name?" — a greeting followed by more is a
%       move of its own: Lexi says "Hello!" and answers the rest. Without it
%       the question was lost under the greeting's reply.
%   aeterna_taste_reply(Input, Reply)
%       A question about her own tastes, in any of Lexi's forms ("Is there any
%       kind of music you like?", "What music do you listen to?"): she has none,
%       and asks the user's.
%
% Strings are atoms and code lists only (portable across Prologs).

% ------------------------------------------------------------ the opener

% aeterna_opener_split(+Input, -Rest): "By the way, what is 8 times 7?" -> 
% "what is 8 times 7?". A discourse word in front says nothing, and every
% rule after it read the turn from its first word. Fails when there is no
% such opener or nothing after it.
aeterna_opener_split(Input, Rest) :-
    atom_codes(Input, Cs0),
    at_trim(Cs0, Cs),
    at_comma_cut(Cs, Head, RestCs),
    at_lower(Head, L), at_words(L, Ws),
    at_opener(Ws),
    at_words(RestCs, RWs), at_length(RWs, N), N >= 2,
    atom_codes(Rest, RestCs).

at_opener([by, the, way]).
at_opener([anyway]).
at_opener([also]).
at_opener([oh]).
at_opener([well]).
at_opener([so]).
at_opener([okay]).
at_opener([ok]).
at_opener([alright]).
at_opener([now]).

% ------------------------------------------------------------ the greeting

aeterna_greeting_split(Input, Rest) :-
    atom_codes(Input, Cs0),
    at_trim(Cs0, Cs),
    (   at_sentence_cut(Cs, Head, RestCs) -> true
    ;   at_comma_cut(Cs, Head, RestCs)
    ),
    at_is_greeting(Head),
    at_words(RestCs, RWs), at_length(RWs, N), N >= 2,
    atom_codes(Rest, RestCs).

% The first sentence: up to ". ", "! " or "? ".
at_sentence_cut(Cs, Head, Rest) :-
    at_append(Head0, [P, 0' |Rest0], Cs), at_memberchk(P, [0'., 0'!, 0'?]), !,
    at_append(Head0, [P], Head), at_trim(Rest0, Rest).
% "Hey Lexi, I'm Marcus."
at_comma_cut(Cs, Head, Rest) :-
    at_append(Head, [0',, 0' |Rest0], Cs), !, at_trim(Rest0, Rest).

% "hello", "good morning", or one of them and one word more ("hi there",
% "hello aeterna"), at most three words.
at_is_greeting(Head) :-
    at_lower(Head, L0), at_strip_end(L0, L), at_words(L, Ws),
    at_length(Ws, N), N =< 3,
    (   at_greeting(Ws) -> true
    ;   at_append(G, [_], Ws), G \== [], at_greeting(G)
    ).
at_greeting([W]) :- at_memberchk(W, [hello, hi, hey, hiya, howdy, greetings]).
at_greeting([good, W]) :- at_memberchk(W, [morning, afternoon, evening]).

% ------------------------------------------------------------ her tastes

aeterna_taste_reply(Input, Reply) :-
    atom_codes(Input, Cs0), at_lower(Cs0, L1), at_trim(L1, L2), at_strip_end(L2, L),
    (   at_memberchk_codes(L, ['what do you like', 'what do you enjoy', 'is there anything you like',
                               'is there anything you enjoy', 'what things do you like'])
    ->  Reply = 'I don\'t have personal preferences. What do you enjoy?'
    ;   at_taste(L, Item),
        atom_codes(I, Item),
        atomic_list_concat_(['I don\'t have personal preferences. What do you think of ', I, '?'], Reply)
    ).

at_taste(L, Item) :-
    at_member(P, ['do you like ', 'do you enjoy ', 'do you love ']),
    atom_codes(P, Pc), at_append(Pc, Rest, L), !,
    at_taste_item(Rest, Item).
at_taste(L, Item) :-
    at_lead_mid(L, Outcome), !, Outcome = some(Item).
at_taste(L, Item) :-
    at_codes('what ', W), at_append(W, Rest, L),
    at_codes(' do you ', M), at_split_once(Rest, M, Thing, Verb),
    at_trim(Verb, V), at_like(V),
    \+ at_memberchk(0' , Thing),
    at_taste_item(Thing, Item).

% Lexi's loop over (lead, mid): the first that splits and names a liking
% verb decides — Some(item) or None — and later ones are not tried.
at_lead_mid(L, Outcome) :-
    at_member(Lead-Mid, ['what '-' do you ', 'is there any '-' you ', 'is there '-' you ',
                         'are there any '-' you ']),
    at_codes(Lead, Lc), at_append(Lc, Rest0, L),
    (   at_kind(K), at_append(K, Rest, Rest0) -> true ; Rest = Rest0 ),
    at_codes(Mid, Mc), at_split_once(Rest, Mc, Thing, Verb),
    (   Lead == 'what ' -> at_kind(K2), at_append(K2, _, Rest0) ; true ),
    at_trim(Verb, V), at_like(V), !,
    (   at_taste_item(Thing, Item) -> Outcome = some(Item) ; Outcome = none ).

at_kind(K) :-
    at_member(A, ['kind of ', 'kinds of ', 'type of ', 'types of ', 'sort of ', 'sorts of ', 'genre of ']),
    at_codes(A, K).
at_like(V) :-
    at_member(A, [like, enjoy, love, prefer, 'listen to', play, read, watch, eat]), at_codes(A, V), !.

% A few plain words, not a clause.
at_taste_item(S0, S) :-
    at_trim(S0, S), at_words(S, Ws), Ws = [First|_],
    at_length(Ws, N), N =< 4,
    \+ at_memberchk(First, [to, it, that, this, them, me, him, her, when, how, what,
                            anything, something, someone, anyone, somebody, anybody]),
    at_all_plain(S).
at_all_plain([]).
at_all_plain([C|Cs]) :-
    ( C >= 0'a, C =< 0'z -> true ; C >= 0'A, C =< 0'Z -> true ; C > 0xBF -> true
    ; at_memberchk(C, [0' , 0'-, 0'\']) ), at_all_plain(Cs).

% ------------------------------------------------------------ for the tests

% A fresh session's reply to one turn, as Lexi words it: the greeting's
% "Hello!" on a line of its own, then the answer to the rest.
aeterna_turn_reply(Input, Reply) :-
    aeterna_user_forget,
    (   aeterna_greeting_split(Input, Rest)
    ->  at_inner(Rest, R), atomic_list_concat_(['Hello!\n', R], Reply)
    ;   at_inner(Input, Reply)
    ).
at_inner(I, R) :- ( aeterna_user_reply(I, R) -> true ; aeterna_taste_reply(I, R) ).

% ------------------------------------------------------------ helpers

at_codes(A, Cs) :- atom_codes(A, Cs).
at_memberchk_codes(L, Atoms) :- at_member(A, Atoms), atom_codes(A, L), !.

at_split_once(S, Sep, Before, After) :-
    at_append(Before, Tail, S), at_append(Sep, After, Tail), !.

at_words(Cs, Ws) :- at_words_(Cs, [], Ws).
at_words_([], [], []) :- !.
at_words_([], Acc, [W]) :- at_rev(Acc, R), atom_codes(W, R).
at_words_([0' |Cs], [], Ws) :- !, at_words_(Cs, [], Ws).
at_words_([0' |Cs], Acc, [W|Ws]) :- !, at_rev(Acc, R), atom_codes(W, R), at_words_(Cs, [], Ws).
at_words_([C|Cs], Acc, Ws) :- at_words_(Cs, [C|Acc], Ws).

at_lower([], []).
at_lower([C|Cs], [L|Ls]) :- ( C >= 0'A, C =< 0'Z -> L is C + 32 ; L = C ), at_lower(Cs, Ls).

at_trim(Cs, T) :- at_drop_sp(Cs, A), at_rev(A, Ar), at_drop_sp(Ar, Br), at_rev(Br, T).
at_drop_sp([0' |Cs], T) :- !, at_drop_sp(Cs, T).
at_drop_sp(Cs, Cs).
% Lexi's normalize: trailing ? . ! and spaces go.
at_strip_end(Cs, T) :- at_rev(Cs, R), at_drop_end(R, R2), at_rev(R2, T0), at_trim(T0, T).
at_drop_end([C|Cs], T) :- at_memberchk(C, [0'?, 0'., 0'!, 0' ]), !, at_drop_end(Cs, T).
at_drop_end(Cs, Cs).

at_rev(L, R) :- at_rev_(L, [], R).
at_rev_([], A, A).
at_rev_([X|Xs], A, R) :- at_rev_(Xs, [X|A], R).
at_append([], L, L).
at_append([X|Xs], L, [X|R]) :- at_append(Xs, L, R).
at_member(X, [X|_]).
at_member(X, [_|T]) :- at_member(X, T).
at_memberchk(X, L) :- at_member(X, L), !.
at_length(L, N) :- at_length_(L, 0, N).
at_length_([], N, N).
at_length_([_|T], A, N) :- A1 is A + 1, at_length_(T, A1, N).
