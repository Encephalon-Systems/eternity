% Adapters between the oracle's goals (written by the Rust in
% crates/lexicon_chronos/examples/eternity_cases.rs) and chronos.pl.

chronos_time_range_minutes(Atom, M) :-
    chronos_time_range(Atom, R),
    chronos_range_minutes(R, M).

chronos_overlap_of(A, B, M) :-
    chronos_time_range(A, RA),
    chronos_time_range(B, RB),
    chronos_range_overlap(RA, RB, M).

% chronos_script(+Ops, -Results): run Ops on one agenda, as the Rust does.
chronos_script(Ops, Results) :- chronos_script(Ops, [], Results).

chronos_script([], _, []).
chronos_script([Op|Ops], A0, [R|Rs]) :-
    chronos_op(Op, A0, A, R),
    chronos_script(Ops, A, Rs).

chronos_op(schedule(T, D), A0, A, R) :-
    ( chronos_schedule(A0, T, D, A1) -> A = A1, R = true ; A = A0, R = false ).
chronos_op(remove(T), A0, A, R) :-
    chronos_remove(A0, ==(T), R, A).
chronos_op(follow_up(D), A0, A, R) :-
    ( chronos_follow_up(A0, D, T, A1) -> A = A1, R = some(T) ; A = A0, R = none ).
chronos_op(scheduled(T), A, A, R) :-
    ( chronos_scheduled_date(A, T, D) -> R = some(D) ; R = none ).
chronos_op(before(D, N, T), A, A, R) :-
    ( chronos_weekdays_before(A, D, N, T, C) -> R = some(C) ; R = none ).
chronos_op(plans, A, A, R) :-
    chronos_plan_list(A, R).
chronos_op(valid, A, A, R) :-
    ( chronos_agenda_valid(A) -> R = true ; R = false ).

chronos_plan_list([], []).
chronos_plan_list([plan(T, N, _)|Ps], [T-D|Rs]) :-
    chronos_day(D, N),
    chronos_plan_list(Ps, Rs).

chronos_iso_week_of(Date, Y-W) :- chronos_iso_week(Date, Y, W).
