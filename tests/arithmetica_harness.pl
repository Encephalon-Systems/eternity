% Adapters between the oracle's goals (crates/lexicon_arithmetica/examples/
% eternity_cases.rs) and arithmetica.pl. Arguments may be expressions (the
% oracle writes i64::MIN as one); a result of i64::MIN is the atom i64_min.

arithmetica_scale_of(V0, N0, D0, R) :-
    V is V0, N is N0, D is D0,
    arithmetica_scale(V, N, D, R0),
    arithmetica_out(R0, R).

arithmetica_sale_of(Cs0, P0, E0, sale(U, G, N)) :-
    arithmetica_values(Cs0, Cs), P is P0, E is E0,
    arithmetica_sale(Cs, P, E, sale(U0, G0, N0)),
    arithmetica_out(U0, U), arithmetica_out(G0, G), arithmetica_out(N0, N).

arithmetica_values([], []).
arithmetica_values([X|Xs], [V|Vs]) :- V is X, arithmetica_values(Xs, Vs).

arithmetica_out(V, R) :- ( arithmetica_i64_min(V) -> R = i64_min ; R = V ).
