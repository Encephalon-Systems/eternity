% Parity with the Rust engine (gm_oracle.pl, generated): how many of its
% sentences each stage of the port answers exactly as Rust does.
% Portable: no library predicates.
%   gm_parity_words: the tokenizer.
gm_parity_words :-
    findall(Id, gm_oracle(Id, _, _, _, _), All), gm_len(All, N),
    findall(Id, ( gm_oracle(Id, S, Ws, _, _), \+ gm_words(S, Ws) ), Bad), gm_len(Bad, B),
    K is N - B,
    write(words(matched(K), of(N))), nl,
    gm_show_bad(Bad).

gm_show_bad([]).
gm_show_bad([Id|Ids]) :-
    gm_oracle(Id, S, Ws, _, _), ( gm_words(S, Mine) -> true ; Mine = failed ),
    write('  '), writeq(S), nl, write('    rust '), writeq(Ws), nl, write('    mine '), writeq(Mine), nl,
    gm_show_bad(Ids).


%   gm_parity_types: a word's tag with no context (gm_morph.pl).
gm_parity_types :-
    findall(W, gm_oracle_type(W, _), All), gm_len(All, N),
    findall(W-R-M, ( gm_oracle_type(W, R), gm_type(W, M), M \== R ), Bad), gm_len(Bad, B),
    K is N - B, write(types(matched(K), of(N))), nl,
    gm_show_first(40, Bad).

gm_show_first(_, []) :- !.
gm_show_first(0, _) :- !.
gm_show_first(K, [W-R-M|Xs]) :-
    write('  '), writeq(W), write(' rust '), write(R), write(' mine '), write(M), nl,
    K1 is K - 1, gm_show_first(K1, Xs).

%   gm_parity_context: a word's tag from its neighbours (gm_context.pl).
gm_parity_context :-
    findall(x, gm_oracle_ctx(_, _, _, _), All), gm_len(All, N),
    findall(W-R-M, ( gm_oracle_ctx(W, P, Nx, R), gm_type_in_context(W, P, Nx, M), M \== R ), Bad0),
    findall(W-R-failed, ( gm_oracle_ctx(W, P, Nx, R), \+ gm_type_in_context(W, P, Nx, _) ), Fail),
    gm_app(Bad0, Fail, Bad), gm_len(Bad, B),
    K is N - B, write(context(matched(K), of(N))), nl,
    gm_show_first(40, Bad).

%   gm_parity_tags: whole-sentence tags (gm_resolve.pl), by word and sentence.
gm_parity_tags :-
    findall(S-Ws-Ts, gm_oracle(_, S, Ws, Ts, _), All),
    gm_tag_counts(All, 0, 0, 0, 0, Wk, Wn, Sk, Sn),
    write(tags(words(Wk, of(Wn)), sentences(Sk, of(Sn)))), nl.
gm_tag_counts([], Wk, Wn, Sk, Sn, Wk, Wn, Sk, Sn).
gm_tag_counts([S-Ws-Ts|Xs], Wk0, Wn0, Sk0, Sn0, Wk, Wn, Sk, Sn) :-
    ( gm_tags(S, Ws, Mine) -> true ; Mine = [] ),
    gm_same_count(Ts, Mine, 0, K), gm_len(Ts, L),
    Wk1 is Wk0 + K, Wn1 is Wn0 + L,
    ( Mine == Ts -> Sk1 is Sk0 + 1 ; Sk1 = Sk0 ), Sn1 is Sn0 + 1,
    gm_tag_counts(Xs, Wk1, Wn1, Sk1, Sn1, Wk, Wn, Sk, Sn).
gm_same_count([], _, K, K) :- !.
gm_same_count(_, [], K, K) :- !.
gm_same_count([A|As], [B|Bs], K0, K) :- ( A == B -> K1 is K0 + 1 ; K1 = K0 ), gm_same_count(As, Bs, K1, K).

% Clauses: gm_clauses on validate's own words and tags.
gm_parity_roles :-
    gm_count_solutions(( gm_oracle_roles(_, Ws, Ts, Cs), gm_clauses(Ws, Ts, Cs) ), Same),
    gm_count_solutions(gm_oracle_roles(_, _, _, _), All),
    write(roles(sentences(Same, of(All)))), nl,
    ( gm_oracle_roles(Id, Ws, Ts, Cs), \+ gm_clauses(Ws, Ts, Cs) ->
        gm_clauses(Ws, Ts, Mine), write(first_bad(Id, Ws, Ts)), nl, write(engine(Cs)), nl, write(mine(Mine)), nl
    ; true ).

% Solutions of a goal, counted with a failure-driven loop and a global.
:- dynamic(gm_counter/1).
gm_count_solutions(G, N) :-
    retractall(gm_counter(_)), assertz(gm_counter(0)),
    ( call(G), retract(gm_counter(K)), K1 is K + 1, assertz(gm_counter(K1)), fail ; true ),
    retract(gm_counter(N)).
