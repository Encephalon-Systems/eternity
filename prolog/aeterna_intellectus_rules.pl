% Aeterna's rules for Intellectus, her comprehension model.
%
% Intellectus reads a question ("The question asks what a koala eats."),
% these rules turn the reading into a query and answer it from what Aeterna
% knows, in their own wording. Intellectus only UNDERSTANDS: it does not
% word answers (its design, note_to_claude.md 4.3; the grounded answers it
% was once trained on were dropped on 2026-12-23). The reading only CHOOSES
% what to fetch: the subject must be in the user's own words. A question
% these rules do not answer here (what X is, whether X is a Y) goes on to
% Aeterna's other rules.
%
% Requires aeterna.pl, aeterna_knowledge.pl, aeterna_definitions.pl,
% aeterna_concepts.pl, aeterna_reason.pl, aeterna_intellectus.pl and
% aeterna_ext.pl. Portable ISO Prolog.

% aeterna_intellectus_worth_reading(+Input): a question or a request for
% information; Intellectus is not run on statements and small talk.
aeterna_intellectus_worth_reading(Input) :-
    atom_codes(Input, Cs0), aeterna_lower_codes(Cs0, Cs1), aeterna_trim(Cs1, Cs),
    (   aeterna_append(_, [0'?], Cs)
    ;   aeterna_member(Opener, ['tell me', describe, explain, 'what ', 'where ', 'is ', 'are ', 'do you know']),
        ai_append(Opener, _, Cs)
    ), !.

% aeterna_intellectus_query(+Reading, +Input, -Query): the question the
% reading names, when its subject (and category) are in the input.
aeterna_intellectus_query(Reading, Input, Query) :-
    atom_codes(Reading, R),
    (   ai_append('The question asks ', Rest0, R)
    ;   ai_append('This is a request to say ', Rest0, R)
    ),
    ai_append(Rest, '.', Rest0), !,
    ai_query(Rest, Query),
    ai_query_words(Query, Words),
    atom_codes(Input, In0), aeterna_lower_codes(In0, In), ai_words(In, InWords),
    \+ ( aeterna_member(W, Words), \+ ai_word_in(W, InWords) ).

ai_query(Cs, isa(S, C)) :-
    ai_append('whether ', R, Cs), !,
    ai_split(R, ' is ', A, B), ai_name(A, S), ai_name(B, C).
ai_query(Cs, kind(S)) :-
    ai_append('what kind of animal ', R, Cs), ai_append(A, ' is', R), !, ai_name(A, S).
ai_query(Cs, diet(S)) :-
    ai_append('what ', R, Cs), ai_append(A, ' eats', R), !, ai_name(A, S).
ai_query(Cs, where(S)) :-
    ai_append('where ', R, Cs), ai_append(A, ' lives', R), !, ai_name(A, S).
ai_query(Cs, what(S)) :-
    ai_append('what ', R, Cs), ai_append(A, ' is', R), !, ai_name(A, S).

ai_split(Cs, Sep, A, B) :- atom_codes(Sep, S), aeterna_append(A, T, Cs), aeterna_append(S, B, T), !.

% ai_append(?A, ?B, ?C) with either A or B an atom standing for its codes
% (double-quoted text is not portable: codes in one Prolog, chars in another).
ai_append(A, B, C) :- atom(A), !, atom_codes(A, Ac), aeterna_append(Ac, B, C).
ai_append(A, B, C) :- atom(B), !, atom_codes(B, Bc), aeterna_append(A, Bc, C).
ai_append(A, B, C) :- aeterna_append(A, B, C).

% A name without its article, lowercased: "an African elephant" -> 'african elephant'.
ai_name(Cs0, Name) :-
    aeterna_lower_codes(Cs0, Cs1),
    (   aeterna_member(Art, ['a ', 'an ', 'the ']), ai_append(Art, Cs, Cs1) -> true ; Cs = Cs1 ),
    Cs \== [], atom_codes(Name, Cs).

ai_query_words(isa(S, C), Ws) :- !, ai_atom_words(S, A), ai_atom_words(C, B), aeterna_append(A, B, Ws).
ai_query_words(Q, Ws) :- arg(1, Q, S), ai_atom_words(S, Ws).

ai_atom_words(A, Ws) :- atom_codes(A, Cs), ai_words(Cs, Ws).

% Words: runs of letters (any non-ASCII code counts as a letter) and digits.
ai_words(Cs, Ws) :- ai_words_(Cs, [], Ws).
ai_words_([], [], []) :- !.
ai_words_([], W, [A]) :- ar_reverse(W, Wr), atom_codes(A, Wr).
ai_words_([C|Cs], W, Ws) :-
    (   ai_letter(C) -> ai_words_(Cs, [C|W], Ws)
    ;   W == [] -> ai_words_(Cs, [], Ws)
    ;   ar_reverse(W, Wr), atom_codes(A, Wr), Ws = [A|Ws1], ai_words_(Cs, [], Ws1)
    ).
ai_letter(C) :- ( C >= 0'a, C =< 0'z ; C >= 0'A, C =< 0'Z ; C >= 0'0, C =< 0'9 ; C > 127 ), !.

% A word of the query is in the input as itself or a plural of it.
ai_word_in(W, Ws) :- aeterna_memberchk(W, Ws), !.
ai_word_in(W, Ws) :- aeterna_member(P, Ws), ai_plural_of(P, W), !.

ai_plural_of(P, W) :- aeterna_irregular_plural(P, W), !.
ai_plural_of(P, W) :-
    atom_codes(P, Pc), atom_codes(W, Wc),
    (   ai_append(Wc, 's', Pc)
    ;   ai_append(Wc, 'es', Pc)
    ;   ai_append(Stem, 'y', Wc), ai_append(Stem, 'ies', Pc)
    ), !.

% aeterna_intellectus_reply(+Reading, +Input, -Reply): the answer to what
% the reading asks, from the zoology pack, worded by these rules. Fails for
% a reading they do not answer.
aeterna_intellectus_reply(Reading, Input, Reply) :-
    aeterna_intellectus_query(Reading, Input, Q),
    ai_reply(Q, Reply), !.

ai_reply(diet(S), Reply) :-
    aeterna_animal_name(S, K), ai_the(K, The),
    (   aeterna_knows(K, diet_type, D), ai_diet(D, Kind, Food)
    ->  atomic_list_concat_(['The ', The, ' is ', Kind, ', so it eats ', Food, '.'], Reply)
    ;   atomic_list_concat_(['What I know does not say what the ', The, ' eats.'], Reply)
    ).
ai_reply(where(S), Reply) :-
    aeterna_animal_name(S, K), ai_the(K, The),
    aeterna_place(K, Place),
    findall(H, ( aeterna_knows(K, habitat_type, H0), ai_habitat(H0, H) ), Hs),
    (   Place == none, Hs == []
    ->  atomic_list_concat_(['What I know does not say where the ', The, ' lives.'], Reply)
    ;   ( Place == none -> P = '' ; atomic_list_concat_([' ', Place], P) ),
        (   Hs == [] -> In = ''
        ;   aeterna_join_list(Hs, L),
            (   Place == none -> atomic_list_concat_([' in ', L], In)
            ;   atomic_list_concat_([', in ', L], In)
            )
        ),
        atomic_list_concat_(['The ', The, ' lives', P, In, '.'], Reply)
    ).
ai_reply(kind(S), Reply) :-
    aeterna_animal_name(S, K), ai_the(K, The),
    aeterna_kind(K, Kind, _), aeterna_taxa(K, Taxa),
    (   Taxa == none -> atomic_list_concat_(['The ', The, ' is ', Kind, '.'], Reply)
    ;   atomic_list_concat_(['The ', The, ' is ', Kind, ' of ', Taxa, '.'], Reply)
    ).

ai_diet(herbivore, 'a herbivore', plants).
ai_diet(carnivore, 'a carnivore', meat).
ai_diet(omnivore, 'an omnivore', 'both plants and animals').

% The animal's name as written for a reader ("African elephant"), from the
% fact text: "Known about the African elephant (also called ...): ...".
ai_the(K, Name) :-
    aeterna_animal_context(K, T), atom_codes(T, Cs),
    ai_append('Known about the ', Rest, Cs),
    ai_name_end(Rest, N), atom_codes(Name, N), !.
ai_name_end([], []).
ai_name_end([0':|_], []) :- !.
ai_name_end([0' , 0'(|_], []) :- !.
ai_name_end([C|Cs], [C|Ns]) :- ai_name_end(Cs, Ns).

% "Eucalyptus_forest" -> 'eucalyptus forest'.
ai_habitat(H0, H) :-
    atom_codes(H0, Cs0), aeterna_lower_codes(Cs0, Cs1), ai_spaces(Cs1, Cs), atom_codes(H, Cs).
ai_spaces([], []).
ai_spaces([0'_|Cs], [0' |Ds]) :- !, ai_spaces(Cs, Ds).
ai_spaces([C|Cs], [C|Ds]) :- ai_spaces(Cs, Ds).
