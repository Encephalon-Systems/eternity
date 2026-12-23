% What Aeterna remembers about the user in a conversation: the name they
% give, and the answer to "What is my name?", "Who am I?", "Do you
% remember me?".
%
% A port of Encephalon's lexi: the "my name is" route of answer/recall.rs
% (with split_name_clause), the introduction ("I'm Tomás.") of
% answer/conversation.rs, and the questions answered by
% Context::about_user and the two recall routes. As in Lexi, the LATEST
% name given wins on every route.
%
% Two ways to give a name:
%   "My name is X" / "I am called X" / "Call me X": X as typed, up to a
%       comma or a clause ("Joey Smith, and I like tea" is "Joey Smith");
%   "I'm X" / "I am X" / "You can call me X" / "X is my name": one
%       capitalised word, never a feeling ("I am Happy." gives no name).
% A greeting in front ("Hi, I'm Joey.") is set aside first, as Lexi reads
% it as a move of its own.
%
% State, as Lexi keeps it: a name from "my name is" is MEMORY
% (aeterna_user_memory_name/1, kept in the save file across sessions); one
% from an introduction belongs to this CONVERSATION
% (aeterna_user_intro_name/1). "My name is" clears the introduction, so an
% introduction still there is the later of the two: it is read first.
% Checked against the Rust on dialogues (tests/run.sh, component
% aeterna_user, from eternity_aeterna user-cases). Requires unicode.pl and
% aeterna.pl. Portable ISO Prolog.

:- dynamic(aeterna_user_memory_name/1).
:- dynamic(aeterna_user_intro_name/1).

% A new conversation: the introduction is forgotten, memory is kept.
aeterna_user_new_conversation :- retractall(aeterna_user_intro_name(_)).
% Everything forgotten (a fresh save file, the tests).
aeterna_user_forget :- retractall(aeterna_user_memory_name(_)), retractall(aeterna_user_intro_name(_)).
% From the save file.
aeterna_user_restore(Name) :- retractall(aeterna_user_memory_name(_)), assertz(aeterna_user_memory_name(Name)).

% The name to use: the introduction, else memory.
aeterna_user_name(N) :- ( aeterna_user_intro_name(N0) -> N = N0 ; aeterna_user_memory_name(N) ).

% aeterna_user_hear(+Input): remember a name the turn gives. Always succeeds.
aeterna_user_hear(Input) :-
    atom_codes(Input, Cs0), au_trim(Cs0, Cs1), au_drop_greeting(Cs1, Raw),
    (   au_memory_name(Raw, Name) -> au_set(memory, Name)
    ;   au_intro_name(Raw, Name) -> au_set(intro, Name)
    ;   true
    ), !.
aeterna_user_hear(_).

au_set(memory, Codes) :- atom_codes(Name, Codes),
    retractall(aeterna_user_intro_name(_)), aeterna_user_restore(Name).
au_set(intro, Codes) :- atom_codes(Name, Codes),
    retractall(aeterna_user_intro_name(_)), assertz(aeterna_user_intro_name(Name)).

% aeterna_user_reply(+Input, -Reply): the answer to a question about the
% user's name; fails for anything else.
aeterna_user_reply(Input, Reply) :-
    atom_codes(Input, Cs0),
    au_normalize(Cs0, L), atom_codes(Q, L),
    (   au_name_question(Q)
    ->  (   aeterna_user_name(N)
        ->  atomic_list_concat_(['You\'re ', N, '.'], Reply)
        ;   Reply = 'I don\'t know your name yet — tell me and I\'ll remember.'
        )
    ;   au_remember_me(Q)
    ->  (   aeterna_user_name(N)
        ->  atomic_list_concat_(['Yes — you\'re ', N, '.'], Reply)
        ;   Reply = 'Not yet — you haven\'t told me your name. Tell me and I\'ll remember it.'
        )
    ).

au_name_question('what is my name').
au_name_question('what\'s my name').
au_name_question('whats my name').
au_name_question('who am i').
au_name_question('do you know my name').
au_name_question('do you remember my name').
au_name_question('do you know who i am').

au_remember_me('do you remember me').
au_remember_me('do you know me').
au_remember_me('do you remember who i am').
au_remember_me('remember me').

% ------------------------------------------------------ "my name is X"

au_memory_name(Raw, Display) :-
    au_normalize(Raw, S),
    au_member(P, ['my name is ', 'i am called ', 'call me ']),
    atom_codes(P, Pc), au_append(Pc, After0, S), !,
    au_trim(After0, A1), au_trim_end(A1, [0'., 0'!, 0'?], A2), au_trim(A2, Clause),
    au_name_clause(Clause, Name),
    Name \== [],
    % The name as it was typed: the same span of the original.
    aeterna_lower_codes(Raw, LowerRaw),
    (   au_append(Before, Tail, LowerRaw), au_append(Name, _, Tail)
    ->  au_length(Before, I), au_length(Name, K),
        au_slice(Raw, I, K, Span), au_trim(Span, Display)
    ;   Display = Name
    ).

% split_name_clause: the name runs to the first comma or connective.
au_name_clause(Clause, Name) :-
    findall(I-B, ( au_member(B, [',', ' and ', ' but ', ' so ', ' because ', ' who ']),
                   atom_codes(B, Bc), au_first_index(Bc, Clause, I) ), Cuts),
    (   Cuts == [] -> au_trim(Clause, Name)
    ;   au_min_key(Cuts, I), au_take(I, Clause, N0), au_trim(N0, Name)
    ).

% ------------------------------------------------------ "I'm X"

au_intro_name(Raw, Name) :-
    (   au_split_first('. ', Raw, Intro0) -> true
    ;   au_split_first(' and I ', Raw, Intro0) -> true
    ;   Intro0 = Raw
    ),
    au_trim_end(Intro0, [0'., 0'!], I1), au_trim(I1, Intro),
    (   au_member(P, ['I\'m ', 'I’m ', 'I am ', 'You can call me ']),
        au_codes(P, Pc), au_append(Pc, Name, Intro)
    ->  true
    ;   au_codes(' is my name', Suffix), au_append(Name, Suffix, Intro)
    ),
    Name = [C|_], aeterna_upper(C),
    au_all_letters(Name),
    au_length(Name, Len), Len =< 40,
    aeterna_lower_codes(Name, Low), atom_codes(LowA, Low),
    \+ au_member(LowA, [happy, sad, thirsty, hungry, cold, tired, fine, good, excited,
                         nervous, well, ok, okay]).

% Letters: ASCII ones, and any non-ASCII code with a case (é, ö, ß has one
% via aeterna_upper / unicode_lower) or above the Latin punctuation block.
au_all_letters([]).
au_all_letters([C|Cs]) :- au_letter(C), au_all_letters(Cs).
au_letter(C) :- C >= 0'a, C =< 0'z, !.
au_letter(C) :- C >= 0'A, C =< 0'Z, !.
au_letter(C) :- C >= 0xC0, C =\= 0xD7, C =\= 0xF7, C < 0x2000, !.

% "Hi, I'm Joey." / "Hello! My name is Joey." — the greeting is its own move.
au_drop_greeting(Cs, Rest) :-
    aeterna_lower_codes(Cs, L),
    au_member(G, [hi, hello, hey]), au_codes(G, Gc),
    au_append(Gc, [P, 0' |_], L), au_member(P, [0',, 0'!, 0'.]), !,
    au_length(Gc, N), N2 is N + 2, au_drop(N2, Cs, R0), au_trim(R0, Rest).
au_drop_greeting(Cs, Cs).

% lexi::answer::normalize: trim, drop ?.! and spaces at the end, lower case.
au_normalize(Cs, L) :-
    au_trim(Cs, C1), au_trim_end(C1, [0'?, 0'., 0'!, 0' ], C2), au_trim(C2, C3),
    aeterna_lower_codes(C3, L).

% ------------------------------------------------------ lists

au_codes(X, Cs) :- ( atom(X) -> atom_codes(X, Cs) ; Cs = X ).

au_split_first(Sep0, Cs, Before) :-
    au_codes(Sep0, Sep), au_append(Before, Tail, Cs), au_append(Sep, _, Tail), !.

au_first_index(Sub, Cs, I) :- au_append(B, T, Cs), au_append(Sub, _, T), !, au_length(B, I).

au_min_key([K-_|T], M) :- au_min_key_(T, K, M).
au_min_key_([], M, M).
au_min_key_([K-_|T], M0, M) :- ( K < M0 -> au_min_key_(T, K, M) ; au_min_key_(T, M0, M) ).

au_take(0, _, []) :- !.
au_take(N, [X|Xs], [X|Ys]) :- N1 is N - 1, au_take(N1, Xs, Ys).
au_drop(0, Xs, Xs) :- !.
au_drop(N, [_|Xs], Ys) :- N1 is N - 1, au_drop(N1, Xs, Ys).
au_slice(Cs, I, K, S) :- au_drop(I, Cs, R), au_take(K, R, S).

au_trim(Cs, T) :- au_trim_start(Cs, T0), au_reverse(T0, R), au_trim_start(R, R1), au_reverse(R1, T).
au_trim_start([C|Cs], T) :- C =< 32, !, au_trim_start(Cs, T).
au_trim_start(Cs, Cs).
au_trim_end(Cs, Set, T) :- au_reverse(Cs, R), au_drop_set(R, Set, R1), au_reverse(R1, T).
au_drop_set([C|Cs], Set, R) :- au_member(C, Set), !, au_drop_set(Cs, Set, R).
au_drop_set(Cs, _, Cs).

au_append([], L, L).
au_append([X|Xs], L, [X|Ys]) :- au_append(Xs, L, Ys).
au_member(X, [X|_]).
au_member(X, [_|T]) :- au_member(X, T).
au_reverse(L, R) :- au_reverse_(L, [], R).
au_reverse_([], A, A).
au_reverse_([X|Xs], A, R) :- au_reverse_(Xs, [X|A], R).
au_length(L, N) :- au_length_(L, 0, N).
au_length_([], N, N).
au_length_([_|T], N0, N) :- N1 is N0 + 1, au_length_(T, N1, N).

% For the tests: a fresh session, then each turn heard, the last answered.
aeterna_user_dialogue(Turns, Reply) :- aeterna_user_forget, au_dialogue(Turns, Reply).
au_dialogue([T], Reply) :- !, aeterna_user_hear(T), aeterna_user_reply(T, Reply).
au_dialogue([T|Ts], Reply) :- aeterna_user_hear(T), au_dialogue(Ts, Reply).

% For the host (the save file, the :forget and :new commands).
aeterna_user_saved(memory, N) :- aeterna_user_memory_name(N).
aeterna_user_saved(intro, N) :- aeterna_user_intro_name(N).
aeterna_user_set(memory, N) :- aeterna_user_restore(N).
aeterna_user_set(intro, N) :- retractall(aeterna_user_intro_name(_)), assertz(aeterna_user_intro_name(N)).
aeterna_user_clear(all) :- aeterna_user_forget.
aeterna_user_clear(intro) :- aeterna_user_new_conversation.
