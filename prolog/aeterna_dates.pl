% Questions about dates and the time, answered from Chronos. An extension
% (not a port of Lexi): tests in tests/aeterna_dates_cases.pl.
%
% aeterna_date_reply(+Now, +Input, -Reply): Now is now(date(Y,M,D), Minutes),
% the local date and the minutes since midnight, read by the Ada host
% (Prolog has no clock). Fails for any turn that is not one of these
% questions, or that names a day Chronos cannot place.
%
%   What day is it? What's the date? What time is it? What year is it?
%   What day is next Friday? What was the date two weeks ago?
%   When is Christmas? What day of the week was 5 March 2020?
%   How many days until 5 March? How many weeks since last month?
%   How many days are there between 1 May and 10 June?
%   Is 2028 a leap year? How many days are there in February?
%
% A day with no year is the next one, or, where the question is about the
% past ("was", "since"), the latest one.
%
% Requires aeterna.pl, aeterna_ext.pl, chronos.pl and chronos_ext.pl.
% Portable ISO Prolog.

aeterna_date_reply(now(Today, Minutes), Input, Reply) :-
    aeterna_words(Input, Ws0),
    adt_plain(Ws0, Ws),
    adt_reply(Ws, Today, Minutes, Reply), !.

% ------------------------------------------------------------ now

adt_reply(Ws, Today, _, Reply) :-
    adt_asks_today(Ws), chronos_date_words(Today, D),
    atomic_list_concat_(['Today is ', D, '.'], Reply).
adt_reply(Ws, _, Minutes, Reply) :-
    adt_asks_time(Ws),
    H is Minutes // 60, M is Minutes mod 60,
    chronos_pad(H, 2, Hc), chronos_pad(M, 2, Mc), atom_codes(Ha, Hc), atom_codes(Ma, Mc),
    atomic_list_concat_(['It\'s ', Ha, ':', Ma, '.'], Reply).
adt_reply(Ws, date(Y, _, _), _, Reply) :-
    aeterna_memberchk(Ws, [[what, year, is, it], [what, year, is, it, now], [what, year, is, this], [what, is, the, year]]),
    adt_number(Y, Ya), atomic_list_concat_(['It\'s ', Ya, '.'], Reply).
adt_reply(Ws, date(Y, M, _), _, Reply) :-
    aeterna_memberchk(Ws, [[what, month, is, it], [what, month, is, it, now], [what, month, is, this], [what, is, the, month]]),
    adt_month_year(M, Y, My), atomic_list_concat_(['It\'s ', My, '.'], Reply).
adt_reply(Ws, Today, _, Reply) :-
    aeterna_memberchk(Ws, [[what, week, is, it], [what, week, number, is, it], [what, week, is, this],
                           [what, is, the, week, number], [what, week, of, the, year, is, it]]),
    chronos_iso_week(Today, Y, W), adt_number(Y, Ya), adt_number(W, Wa),
    atomic_list_concat_(['It\'s week ', Wa, ' of ', Ya, '.'], Reply).

% ------------------------------------------------------------ a day

adt_reply(Ws, Today, _, Reply) :-
    adt_asks_day(Ws, Tense, Phrase),
    adt_day(Tense, Today, Phrase, Day),
    chronos_date_words(Day, D), chronos_relative_words(Today, Day, Rel),
    chronos_days_between(Today, Day, K), ( K < 0 -> That = 'That was ' ; That = 'That\'s ' ),
    atomic_list_concat_([That, D, ' (', Rel, ').'], Reply).

% ------------------------------------------------------------ counting

adt_reply(Ws, Today, _, Reply) :-
    adt_asks_count(Ws, Unit, between, Phrase),
    aeterna_append(A, [and|B], Phrase), adt_day(next, Today, A, From), adt_day(next, From, B, To),
    chronos_days_between(From, To, K0), K is abs(K0),
    adt_span(Unit, K, Span),
    chronos_date_words(From, Fd), chronos_date_words(To, Td),
    ( Span = '1 day' -> There = 'There is ' ; Span = '1 week' -> There = 'There is ' ; There = 'There are ' ),
    atomic_list_concat_([There, Span, ' between ', Fd, ' and ', Td, '.'], Reply).
adt_reply(Ws, Today, _, Reply) :-
    adt_asks_count(Ws, Unit, Way, Phrase), aeterna_memberchk(Way, [until, since]),
    ( Way = until -> Tense = next ; Tense = past ),
    adt_day(Tense, Today, Phrase, Day),
    chronos_days_between(Today, Day, K), chronos_date_words(Day, D),
    (   K =:= 0 -> atomic_list_concat_(['That\'s today, ', D, '.'], Reply)
    ;   K > 0 -> adt_span(Unit, K, Span), atomic_list_concat_([Span, ' until ', D, '.'], Reply0), aeterna_capital(Reply0, Reply)
    ;   A is -K, adt_span(Unit, A, Span), atomic_list_concat_([Span, ' since ', D, '.'], Reply0), aeterna_capital(Reply0, Reply)
    ).

% ------------------------------------------------------------ the calendar

adt_reply([is, Yw, a, leap, year], _, _, Reply) :-
    adt_year(Yw, Y), chronos_days_in_month(Y, 2, N),
    (   N =:= 29 -> atomic_list_concat_(['Yes, ', Yw, ' is a leap year.'], Reply)
    ;   atomic_list_concat_(['No, ', Yw, ' is not a leap year.'], Reply)
    ).
adt_reply([is, this, a, leap, year], date(Y, M, D), T, Reply) :-
    adt_number(Y, Ya), adt_reply([is, Ya, a, leap, year], date(Y, M, D), T, Reply).
adt_reply(Ws, date(Y0, M0, _), _, Reply) :-
    aeterna_member(Lead, [[how, many, days, are, there, in], [how, many, days, are, in], [how, many, days, in], [how, many, days, does]]),
    aeterna_append(Lead, Rest0, Ws),
    ( aeterna_append(Rest, [have], Rest0) -> true ; Rest = Rest0 ),
    (   Rest = [this, month] -> M = M0, Y = Y0
    ;   Rest = [W] -> chronos_month_word(W, M), Y = Y0
    ;   Rest = [W, Yw], chronos_month_word(W, M), adt_year(Yw, Y)
    ),
    chronos_days_in_month(Y, M, N), adt_number(N, Na), adt_month_year(M, Y, My),
    atomic_list_concat_([My, ' has ', Na, ' days.'], Reply).

% ------------------------------------------------------------ the questions

% "Could you tell me what day it is, please?" -> what day is it
adt_plain(Ws0, Ws) :-
    adt_open(Ws0, Ws1),
    ( aeterna_append(Ws2, [please], Ws1) -> true ; Ws2 = Ws1 ),
    (   aeterna_member(L, [[please], [do, you, know], [can, you, tell, me], [could, you, tell, me], [tell, me],
                           [do, you, happen, to, know]]),
        aeterna_append(L, Ws3, Ws2), Ws3 = [_|_]
    ->  adt_turned(Ws3, Ws)
    ;   Ws = Ws2
    ).
adt_open([], []).
adt_open([W|Ws], Out) :-
    (   aeterna_memberchk(W, ['what\'s', whats]) -> Out = [what, is|Rest]
    ;   aeterna_memberchk(W, ['when\'s', whens]) -> Out = [when, is|Rest]
    ;   Out = [W|Rest]
    ),
    adt_open(Ws, Rest).
% "what day it is" -> "what day is it"; "the time" -> "what is the time"
adt_turned([the|Ws], [what, is, the|Ws]) :- !.
adt_turned(Ws, Out) :- aeterna_append(F, [it, is|T], Ws), !, aeterna_append(F, [is, it|T], Out).
adt_turned([Q|Ws], [Q, B|Ws1]) :- aeterna_append(Ws1, [B], Ws), aeterna_memberchk(B, [is, was]), Ws1 = [_|_], Q == when, !.
adt_turned(Ws, Ws).

adt_asks_today(Ws) :-
    aeterna_memberchk(Ws, [
        [what, day, is, it], [what, day, is, it, today], [what, day, is, today], [what, day, is, this],
        [what, day, of, the, week, is, it], [what, day, of, the, week, is, it, today], [what, day, of, the, week, is, today],
        [what, is, the, day], [what, is, the, day, today], [what, is, today], [what, is, 'today\'s', date], [what, is, todays, date], ['today\'s', date],
        [what, date, is, it], [what, date, is, it, today], [what, date, is, today], [what, is, the, date], [what, is, the, date, today]]).

adt_asks_time(Ws) :-
    aeterna_memberchk(Ws, [[what, time, is, it], [what, time, is, it, now], [what, time, is, it, right, now], [what, is, the, time],
                           [what, is, the, time, now], [what, is, the, current, time], [have, you, got, the, time], [do, you, have, the, time]]).

% Tense is next or past: which one a day with no year means.
adt_asks_day(Ws, Tense, Phrase) :-
    (   aeterna_append([what, day, of, the, week], T, Ws) -> true
    ;   aeterna_append([what, day], T, Ws) -> true
    ;   aeterna_append([what, date], T, Ws)
    ), !,
    (   T = [is, it|Phrase] -> Tense = next
    ;   T = [was, it|Phrase] -> Tense = past
    ;   T = [will, it, be|Phrase] -> Tense = next
    ;   T = [will|T1], aeterna_append(Phrase, [be], T1) -> Tense = next
    ;   T = [is|Phrase] -> Tense = next
    ;   T = [was|Phrase], Tense = past
    ),
    Phrase = [_|_].
adt_asks_day([what, B, the, W|T], Tense, Phrase) :-
    aeterna_memberchk(W, [date, day]), adt_tense(B, Tense), !,
    ( T = [P|Phrase], aeterna_memberchk(P, [of, for]) -> true ; Phrase = T ), Phrase = [_|_].
adt_asks_day([what, will, the, date, be|Phrase], next, Phrase) :- Phrase = [_|_].
adt_asks_day([when, B|Phrase], Tense, Phrase) :- adt_tense(B, Tense), Phrase = [_|_].
adt_tense(is, next).
adt_tense(was, past).

adt_asks_count(Ws, Unit, Way, Phrase) :-
    (   aeterna_append([how, many, U], T, Ws), aeterna_memberchk(U-Unit, [days-days, weeks-weeks])
    ;   aeterna_append([how, long], T, Ws), Unit = days
    ),
    aeterna_member(Fill, [[], [is, it], [are, there], [are, left], [left], [is, there], [has, it, been], [have, passed]]),
    aeterna_append(Fill, [W|Phrase], T),
    aeterna_memberchk(W-Way, [until-until, till-until, til-until, to-until, before-until, since-since, between-between]),
    Phrase = [_|_], !.

% ------------------------------------------------------------ naming a day

adt_day(Tense, Today, Phrase, Day) :-
    (   Tense = past, adt_latest(Today, Phrase, Day) -> true
    ;   adt_next(Today, Phrase, Day)
    ).

adt_next(_, [Yw, Mw, Dw], Day) :-               % 2026-12-25
    atom_length(Yw, 4), adt_year(Yw, _), !,
    atomic_list_concat_([Yw, '-', Mw, '-', Dw], A), chronos_parse_date(A, Day).
adt_next(Today, Phrase0, Day) :-
    adt_known_as(Phrase0, Phrase),
    aeterna_join_words(Phrase, A), chronos_understand(Today, A, Day).

% The latest day the words name, when they name one that comes round.
adt_latest(Today, [W], Day) :-
    aeterna_memberchk(W, [monday, tuesday, wednesday, thursday, friday, saturday, sunday]), !,
    chronos_understand(Today, W, Today0),
    ( Today0 = Today -> Day = Today ; adt_next(Today, [last, W], Day) ).
adt_latest(Today, Phrase, Day) :-
    adt_next(Today, Phrase, D0), chronos_days_between(Today, D0, K), K > 0,
    adt_known_as(Phrase, P1), chronos_md(P1, _, _, none),
    D0 = date(Y, M, D), adt_year_before(8, Y, M, D, Today, Day).
% 29 February may be several years back.
adt_year_before(N, Y, M, D, Today, Day) :-
    N > 0, Y1 is Y - 1,
    (   chronos_valid_ymd(Y1, M, D), chronos_days_between(Today, date(Y1, M, D), K), K =< 0 -> Day = date(Y1, M, D)
    ;   N1 is N - 1, adt_year_before(N1, Y1, M, D, Today, Day)
    ).

adt_known_as(P0, P) :-
    (   aeterna_append(F, [Yw], P0), F = [_|_], adt_year(Yw, _), adt_feast(F, Md) -> aeterna_append(Md, [Yw], P)
    ;   adt_feast(P0, Md) -> P = Md
    ;   aeterna_append(F, [from, today], P0) -> aeterna_append(F, [from, now], P)
    ;   P = P0
    ).
% Days that keep one date every year.
adt_feast([christmas], [december, '25']).
adt_feast([christmas, day], [december, '25']).
adt_feast([christmas, eve], [december, '24']).
adt_feast([boxing, day], [december, '26']).
adt_feast([new, 'year\'s', eve], [december, '31']).
adt_feast([new, years, eve], [december, '31']).
adt_feast([new, 'year\'s', day], [january, '1']).
adt_feast([new, years, day], [january, '1']).
adt_feast([new, year], [january, '1']).
adt_feast([the, new, year], [january, '1']).
adt_feast([halloween], [october, '31']).
adt_feast(['valentine\'s', day], [february, '14']).
adt_feast([valentines, day], [february, '14']).

% ------------------------------------------------------------ wording

adt_span(days, K, S) :- adt_count(K, day, S).
adt_span(weeks, K, S) :-
    W is K // 7, D is K mod 7,
    (   W =:= 0 -> adt_count(D, day, S)
    ;   D =:= 0 -> adt_count(W, week, S)
    ;   adt_count(W, week, A), adt_count(D, day, B), atomic_list_concat_([A, ' and ', B], S)
    ).
adt_count(N, Unit, S) :-
    adt_number(N, Na), ( N =:= 1 -> E = '' ; E = s ), atomic_list_concat_([Na, ' ', Unit, E], S).

adt_month_year(M, Y, A) :-
    chronos_month_name(M, N), chronos_capital(N, Nc), adt_number(Y, Ya), atomic_list_concat_([Nc, ' ', Ya], A).

adt_number(N, A) :- number_codes(N, Cs), atom_codes(A, Cs).
adt_year(W, Y) :-
    atom_codes(W, Cs), chronos_all_digits(Cs), chronos_length(Cs, L), L >= 1, L =< 6, number_codes(Y, Cs).
