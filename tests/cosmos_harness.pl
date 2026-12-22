% Adapters between the oracle's scripts (crates/lexicon_cosmos/examples/
% eternity_cases.rs) and cosmos.pl.

cosmos_world_script(Ops, Results) :- cosmos_wops(Ops, [], Results).

cosmos_wops([], _, []).
cosmos_wops([Op|Ops], W0, Rs) :-
    (   cosmos_wchange(Op, W0, W1)
    ->  cosmos_wops(Ops, W1, Rs)
    ;   cosmos_wquery(Op, W0, R), Rs = [R|Rs1], cosmos_wops(Ops, W0, Rs1)
    ).

cosmos_wchange(place(I, R, T, S), W0, W) :- cosmos_place(W0, I, R, T, S, W).
cosmos_wchange(apply(I, C, S), W0, W) :- cosmos_apply(W0, I, C, S, W).
cosmos_wchange(detach(I), W0, W) :- cosmos_detach(W0, I, W).

cosmos_wquery(location(I), W, R) :- cosmos_opt(cosmos_location(W, I), R).
cosmos_wquery(holder(I), W, R) :- cosmos_opt(cosmos_holder(W, I), R).
cosmos_wquery(contents(I), W, R) :- cosmos_opt(cosmos_contents(W, I), R).
cosmos_wquery(carried(I, C), W, R) :- cosmos_opt(cosmos_carried_with(W, I, C), R).

cosmos_opt(G, R) :- ( call(G, X) -> R = some(X) ; R = none ).

cosmos_map_script(Ops, Results) :- cosmos_mops(Ops, [], Results).

cosmos_mops([], _, []).
cosmos_mops([update(A, B, O, W)|Ops], M0, [R|Rs]) :- !,
    ( cosmos_update(M0, A, B, O, W, M1) -> R = true ; M1 = M0, R = false ),
    cosmos_mops(Ops, M1, Rs).
cosmos_mops([route(A, B)|Ops], M, [R|Rs]) :- !,
    cosmos_opt(cosmos_route(M, A, B), R), cosmos_mops(Ops, M, Rs).
cosmos_mops([state(A, B, W)|Ops], M, [R|Rs]) :-
    cosmos_opt(cosmos_state(M, A, B, W), R), cosmos_mops(Ops, M, Rs).

cosmos_replay_query(Ps, Hidden, Answers) :-
    cosmos_replay(Ps, Hidden, W),
    cosmos_rq([coin, bag, box], W, Answers).

cosmos_rq([], _, []).
cosmos_rq([Q|Qs], W, [R|Rs]) :- cosmos_opt(cosmos_location(W, Q), R), cosmos_rq(Qs, W, Rs).
