% Lexicon Cosmos, Eternity Edition: where things are, from a replayable
% sequence of placement events, and routes through a map of doors. The
% port of crates/lexicon_cosmos, checked against it by tests/run.sh
% (oracle: Encephalon's crates/lexicon_cosmos/examples/eternity_cases.rs).
%
% A world is a list of pos(Item, step(Relation, Target, Source)), at most
% one per item. Only containment ("in", "inside") travels with its parent:
% a book under a bag stays put when the bag is carried off. A map is a list
% of link(A, B, Open, Observations), A before B, kept in key order (the
% Rust's BTreeMap); Observations are Person-Open pairs, also in key order.

% ----------------------------------------------------------------- world

cosmos_containment(in).
cosmos_containment(inside).

% cosmos_place(+World0, +Item, +Relation, +Target, +Source, -World)
cosmos_place(W0, Item, Rel, Target, Src, [pos(Item, step(Rel, Target, Src))|W]) :-
    cosmos_detach(W0, Item, W).

% cosmos_detach(+World0, +Item, -World): a pickup or handoff invalidates
% the previous physical location.
cosmos_detach([], _, []).
cosmos_detach([pos(I, S)|Ps], Item, W) :-
    ( I == Item -> W = Ps ; W = [pos(I, S)|W1], cosmos_detach(Ps, Item, W1) ).

% cosmos_apply(+World0, +Item, +Change, +Source, -World): Change is
% placed(Relation, Target), held_by(Person) or unknown. A placed target is
% lowercased; a person keeps their capital.
cosmos_apply(W0, Item, placed(Rel, Target0), Src, W) :-
    atom_codes(Target0, C0), cosmos_lower(C0, C), atom_codes(Target, C),
    cosmos_place(W0, Item, Rel, Target, Src, W).
cosmos_apply(W0, Item, held_by(Person), Src, W) :-
    cosmos_place(W0, Item, with, Person, Src, W).
cosmos_apply(W0, Item, unknown, _, W) :-
    cosmos_detach(W0, Item, W).

cosmos_lower([], []).
cosmos_lower([C|Cs], Lower) :-
    ( unicode_lower(C, L) -> true ; L = [C] ),
    cosmos_append(L, Rest, Lower),
    cosmos_lower(Cs, Rest).

cosmos_step(W, Item, Step) :- cosmos_member(pos(I, Step), W), I == Item, !.

% cosmos_location(+World, +Item, -Path): the steps from Item outward,
% following containment; fails if Item is unplaced or the path loops.
cosmos_location(W, Item, Path) :-
    cosmos_walk(W, Item, [], Path),
    Path \== [].

cosmos_walk(W, Cur, Seen, Path) :-
    (   cosmos_step(W, Cur, Step)
    ->  \+ cosmos_member(Cur, Seen),
        Step = step(Rel, Target, _),
        \+ cosmos_member(Target, [Cur|Seen]),
        Path = [Step|Rest],
        (   cosmos_containment(Rel)
        ->  cosmos_walk(W, Target, [Cur|Seen], Rest)
        ;   Rest = []
        )
    ;   Path = []
    ).

% cosmos_holder(+World, +Item, -Person): containment leads to a custodian;
% a surface or nearby object is no evidence of possession.
cosmos_holder(W, Item, Person) :-
    cosmos_location(W, Item, Path),
    cosmos_last(Path, step(with, Person, _)).

% cosmos_contents(+World, +Container, -Items): every tracked object inside
% Container, nested ones too, in byte order. Fails for an unknown name and
% for a container whose own placement loops.
cosmos_contents(W, C, Items) :-
    ( cosmos_member(pos(C, _), W) -> true ; cosmos_member(pos(_, step(_, C, _)), W) ), !,
    ( cosmos_member(pos(C, _), W) -> cosmos_location(W, C, _) ; true ),
    findall(Codes-K,
            ( cosmos_member(pos(K, _), W),
              cosmos_location(W, K, Path),
              cosmos_member(step(R, C, _), Path), cosmos_containment(R),
              atom_codes(K, Codes) ),
            Keyed0),
    cosmos_dedup_keys(Keyed0, Keyed1),
    keysort(Keyed1, Keyed),
    cosmos_values(Keyed, Items).

% A key may meet C twice in one path only if the path repeats C, which the
% loop check forbids; still, keep each item once.
cosmos_dedup_keys([], []).
cosmos_dedup_keys([K-V|Ps], [K-V|Qs]) :-
    cosmos_without(Ps, V, Rest), cosmos_dedup_keys(Rest, Qs).

cosmos_without([], _, []).
cosmos_without([K-V|Ps], X, Out) :-
    ( V == X -> Out = Rest ; Out = [K-V|Rest] ), cosmos_without(Ps, X, Rest).

cosmos_values([], []).
cosmos_values([_-V|Ps], [V|Vs]) :- cosmos_values(Ps, Vs).

% cosmos_carried_with(+World, +Item, +Container, -Proof): Item moves with
% Container only along an unbroken containment path; Proof is the sources
% of its steps, excluding the container's own location.
cosmos_carried_with(W, Item, C, Proof) :-
    cosmos_location(W, Item, Path),
    cosmos_carry(Path, C, Proof).

cosmos_carry([step(R, T, S)|Steps], C, [S|Proof]) :-
    cosmos_containment(R),
    ( T == C -> Proof = [] ; cosmos_carry(Steps, C, Proof) ).

% cosmos_replay(+Placements, +Hidden, -World): a passage as the narrator
% (Hidden = []) or a participant sees it. Placements are
% placement(Item, Relation, Target, Source), in order; only an explicit
% absence (a hidden source) hides an event.
cosmos_replay(Ps, Hidden, W) :- cosmos_replay(Ps, Hidden, [], W).
cosmos_replay([], _, W, W).
cosmos_replay([placement(I, R, T, S)|Ps], Hidden, W0, W) :-
    (   cosmos_member(S, Hidden)
    ->  W1 = W0
    ;   cosmos_place(W0, I, R, T, S, W1)
    ),
    cosmos_replay(Ps, Hidden, W1, W).

% cosmos_exposure_risk(+Protected, +Sustained, -Risk): Protected is
% some(true), some(false) or none. Protection reduces risk but never
% proves the object's condition.
cosmos_exposure_risk(some(true), _, reduced) :- !.
cosmos_exposure_risk(some(false), true, likely) :- !.
cosmos_exposure_risk(_, _, possible).

% ------------------------------------------------------------------- map

% Byte order of two names (code-point order of their UTF-8 = of the codes).
cosmos_before(A, B) :- atom_codes(A, CA), atom_codes(B, CB), CA @< CB.

cosmos_pair(A, B, A, B) :- cosmos_before(A, B), !.
cosmos_pair(A, B, B, A).

% cosmos_update(+Map0, +A, +B, +Open, +Witness, -Map): a door between A
% and B opens or closes; Witness is none or some(Person), who saw it.
% Fails (the Rust's false) for A = B, a 65th link, or a door's 33rd witness.
cosmos_update(M0, A, B, Open, Witness, M) :-
    A \== B,
    cosmos_pair(A, B, X, Y),
    (   cosmos_member(link(X0, Y0, O0, Obs0), M0), X0 == X, Y0 == Y
    ->  Door0 = door(O0, Obs0)
    ;   cosmos_length(M0, L), L < 64, Door0 = door(false, [])
    ),
    Door0 = door(_, Obs1),
    (   Witness = some(P)
    ->  ( cosmos_member(P0-_, Obs1), P0 == P -> true ; cosmos_length(Obs1, LO), LO < 32 ),
        cosmos_put(Obs1, P, Open, Obs)
    ;   Obs = Obs1
    ),
    cosmos_put_link(M0, X, Y, Open, Obs, M).

% Insert or replace Key-Value, keeping key order.
cosmos_put([], K, V, [K-V]).
cosmos_put([K0-V0|Ps], K, V, Out) :-
    (   K0 == K -> Out = [K-V|Ps]
    ;   cosmos_before(K, K0) -> Out = [K-V, K0-V0|Ps]
    ;   Out = [K0-V0|Rest], cosmos_put(Ps, K, V, Rest)
    ).

cosmos_put_link([], X, Y, O, Obs, [link(X, Y, O, Obs)]).
cosmos_put_link([link(A, B, O0, Obs0)|Ls], X, Y, O, Obs, Out) :-
    (   A == X, B == Y -> Out = [link(X, Y, O, Obs)|Ls]
    ;   cosmos_key_before(X, Y, A, B) -> Out = [link(X, Y, O, Obs), link(A, B, O0, Obs0)|Ls]
    ;   Out = [link(A, B, O0, Obs0)|Rest], cosmos_put_link(Ls, X, Y, O, Obs, Rest)
    ).

% (X, Y) before (A, B), as tuples of strings compare.
cosmos_key_before(X, Y, A, B) :-
    (   X == A -> cosmos_before(Y, B) ; cosmos_before(X, A) ).

% cosmos_state(+Map, +A, +B, +Witness, -Open): the door as it is now
% (Witness = none) or as Person last saw it (some(Person)).
cosmos_state(M, A, B, Witness, Open) :-
    cosmos_pair(A, B, X, Y),
    cosmos_member(link(X0, Y0, O, Obs), M), X0 == X, Y0 == Y, !,
    (   Witness = some(P)
    ->  cosmos_member(P0-Open, Obs), P0 == P, !
    ;   Open = O
    ).

% cosmos_route(+Map, +Start, +End, -Rooms): fewest open doors; ties go
% the way the links are ordered.
cosmos_route(M, Start, End, Rooms) :-
    cosmos_member(link(A, B, _, _), M), ( A == Start ; B == Start ), !,
    cosmos_bfs([Start], M, End, [Start-none], Rooms).

cosmos_bfs([Room|Queue], M, End, Prev, Rooms) :-
    (   Room == End
    ->  cosmos_back(Room, Prev, [], Rooms)
    ;   cosmos_expand(M, Room, Prev, Prev1, Next),
        cosmos_append(Queue, Next, Queue1),
        cosmos_bfs(Queue1, M, End, Prev1, Rooms)
    ).

cosmos_expand([], _, Prev, Prev, []).
cosmos_expand([link(A, B, Open, _)|Ls], Room, Prev0, Prev, Next) :-
    (   Open == true,
        ( Room == A -> N = B ; Room == B -> N = A ),
        \+ ( cosmos_member(K-_, Prev0), K == N )
    ->  Next = [N|Next1], Prev1 = [N-some(Room)|Prev0]
    ;   Next = Next1, Prev1 = Prev0
    ),
    cosmos_expand(Ls, Room, Prev1, Prev, Next1).

cosmos_back(Room, Prev, Acc, Rooms) :-
    cosmos_member(K-Before, Prev), K == Room, !,
    (   Before = some(R) -> cosmos_back(R, Prev, [Room|Acc], Rooms)
    ;   Rooms = [Room|Acc]
    ).

% ------------------------------------------------------------- utilities

cosmos_member(X, [Y|Ys]) :- ( X = Y ; cosmos_member(X, Ys) ).

cosmos_append([], L, L).
cosmos_append([X|Xs], L, [X|Ys]) :- cosmos_append(Xs, L, Ys).

cosmos_last([X], X) :- !.
cosmos_last([_|Xs], X) :- cosmos_last(Xs, X).

cosmos_length(L, N) :- cosmos_length(L, 0, N).
cosmos_length([], N, N).
cosmos_length([_|T], N0, N) :- N1 is N0 + 1, cosmos_length(T, N1, N).
