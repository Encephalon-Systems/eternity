% Intellectus corpus: the driver. Streams every example as one line:
%
%   family TAB split TAB context TAB input TAB reading
%
% between the lines BEGIN and END. An example is held out when its wording
% is a held-out phrasing or any of its words is a held-out word (lexicon.pl).
% intellectus/build.sh checks the output and compares the two Prologs.

ic_split(train, Ctx, In, heldout) :-
    ( ic_member(T, Ctx) ; ic_member(T, In) ),
    ic_heldout_word(T), !.
ic_split(train, _, _, train) :- !.
ic_split(heldout, _, _, heldout).

ic_example(F, S, C, I, R) :-
    ic_ex(F, Ph, Ctx0, In0, Rd0),
    ic_split(Ph, Ctx0, In0, S),
    (   S == train
    ->  ic_vary(F, Ctx0, In0, Rd0, Ctx, In, Rd)
    ;   Ctx = Ctx0, In = In0, Rd = Rd0
    ),
    ( Ctx = [] -> C = '' ; ic_render(Ctx, C) ),
    ic_render(In, I),
    ic_render(Rd, R).

build :-
    write('BEGIN'), nl,
    (   ic_example(F, S, C, I, R),
        ic_write_field(F), put_char('\t'),
        ic_write_field(S), put_char('\t'),
        ic_write_field(C), put_char('\t'),
        ic_write_field(I), put_char('\t'),
        ic_write_field(R), nl,
        fail
    ;   true
    ),
    write('END'), nl.

% Training variety (lexicon.pl, ic_name_pool): every trained name, and in
% relative_clauses every trained animal, becomes a pool word chosen by the
% word's index plus a hash of the example, the same in context, input and
% reading.
ic_vary(F, Ctx0, In0, Rd0, Ctx, In, Rd) :-
    ic_append(Ctx0, In0, All),
    ic_hash(All, 0, H),
    ic_vary_list(Ctx0, F, H, Ctx),
    ic_vary_list(In0, F, H, In),
    ic_vary_list(Rd0, F, H, Rd).

ic_vary_list([], _, _, []).
ic_vary_list([T|Ts], F, H, [U|Us]) :- ic_vary_token(T, F, H, U), ic_vary_list(Ts, F, H, Us).

ic_vary_token(T, _, H, U) :-
    atom(T), ic_names(Ns), ic_index(Ns, T, 0, I), !,
    ic_name_pool(P), ic_pick(P, H, I, U).
ic_vary_token(T, _, H, U) :-
    atom(T), atom_concat(N, '\'s', T), ic_names(Ns), ic_index(Ns, N, 0, I), !,
    ic_name_pool(P), ic_pick(P, H, I, V), atom_concat(V, '\'s', U).
ic_vary_token(T, relative_clauses, H, U) :-
    atom(T), ic_trained_animals(As), ic_index(As, T, 0, I), !,
    ic_animal_pool(P), ic_pick(P, H, I, U).
ic_vary_token(T, _, _, T).

ic_index([X|_], X, I, I) :- !.
ic_index([_|Xs], X, I0, I) :- I1 is I0 + 1, ic_index(Xs, X, I1, I).

% Step 37 spreads an example's words across the pool (neighbours share
% their first letters); 37 shares no factor with either pool's size (168,
% 50), so different indices still give different words.
ic_pick(Pool, H, I, W) :-
    ic_length(Pool, N),
    K is (H + 37 * I) mod N,
    ic_index(Pool, W, 0, K), !.

ic_hash([], H, H).
ic_hash([T|Ts], H0, H) :-
    (   atom(T) -> atom_codes(T, Cs) ; Cs = [] ),
    ic_hash_codes(Cs, H0, H1),
    ic_hash(Ts, H1, H).
ic_hash_codes([], H, H).
ic_hash_codes([C|Cs], H0, H) :- H1 is (H0 * 31 + C) mod 1000003, ic_hash_codes(Cs, H1, H).
