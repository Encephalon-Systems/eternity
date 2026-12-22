% Lexicon Chronos, Eternity Edition: local calendar dates in ISO Prolog.
%
% Part 1 is the port of crates/lexicon_chronos. It answers exactly as the
% Rust does: tests/run.sh checks it against cases the Rust writes
% (Encephalon's crates/lexicon_chronos/examples/eternity_cases.rs), on Scryer Prolog
% and on ada-prolog. Part 2 extends it; see chronos_ext.pl.
%
% Not here, because Prolog cannot do them: reading the clock (today) and
% saving an agenda. Those belong to the Ada host.
%
% Dates are date(Year, Month, Day), proleptic Gregorian, in chrono's range:
% years -262143 to 262142. Inside, a date is its day number counted from
% 0001-01-01 = 1 (chrono's num_days_from_ce). Phrases and titles are atoms.
% A predicate that the Rust gives an Option fails where the Rust says None.
%
% Integers stay within 64 bits throughout, so a runtime without bignums
% (ada-prolog) computes what one with them (Scryer) does. Numbers typed by
% the user may be longer; they are read as digit lists, not evaluated.

% ----------------------------------------------------------- day numbers

chronos_min_year(-262143).
chronos_max_year(262142).

chronos_min_day(N) :- chronos_min_year(Y), chronos_civil_days(Y, 1, 1, N).
chronos_max_day(N) :- chronos_max_year(Y), chronos_civil_days(Y, 12, 31, N).

% chronos_civil_days(+Y, +M, +D, -N): the day number of a civil date.
% (H. Hinnant's days_from_civil, shifted to chrono's origin.)
chronos_civil_days(Y0, M, D, N) :-
    ( M =< 2 -> Y is Y0 - 1 ; Y = Y0 ),
    Era is Y div 400,
    YoE is Y - Era * 400,
    MP is (M + 9) mod 12,
    DoY is (153 * MP + 2) // 5 + D - 1,
    DoE is YoE * 365 + YoE // 4 - YoE // 100 + DoY,
    N is Era * 146097 + DoE - 719468 + 719163.

% chronos_days_civil(+N, -Y, -M, -D): the civil date of a day number.
chronos_days_civil(N, Y, M, D) :-
    Z is N - 719163 + 719468,
    Era is Z div 146097,
    DoE is Z - Era * 146097,
    YoE is (DoE - DoE // 1460 + DoE // 36524 - DoE // 146096) // 365,
    DoY is DoE - (365 * YoE + YoE // 4 - YoE // 100),
    MP is (5 * DoY + 2) // 153,
    D is DoY - (153 * MP + 2) // 5 + 1,
    ( MP < 10 -> M is MP + 3 ; M is MP - 9 ),
    ( M =< 2 -> Y is YoE + Era * 400 + 1 ; Y is YoE + Era * 400 ).

chronos_leap_year(Y) :-
    Y mod 4 =:= 0, ( Y mod 100 =\= 0 -> true ; Y mod 400 =:= 0 ).

chronos_month_days(2, Y, 29) :- chronos_leap_year(Y), !.
chronos_month_days(2, _, 28) :- !.
chronos_month_days(M, _, 30) :- ( M =:= 4 ; M =:= 6 ; M =:= 9 ; M =:= 11 ), !.
chronos_month_days(_, _, 31).

% chronos_valid_ymd(+Y, +M, +D): a date chrono can hold.
chronos_valid_ymd(Y, M, D) :-
    integer(Y), integer(M), integer(D),
    chronos_min_year(Lo), chronos_max_year(Hi),
    Y >= Lo, Y =< Hi, M >= 1, M =< 12, D >= 1,
    chronos_month_days(M, Y, Last), D =< Last.

% chronos_day(?Date, ?N): a date and its day number, both ways.
chronos_day(date(Y, M, D), N) :-
    nonvar(Y), !,
    chronos_valid_ymd(Y, M, D),
    chronos_civil_days(Y, M, D, N).
chronos_day(date(Y, M, D), N) :-
    chronos_in_range(N),
    chronos_days_civil(N, Y, M, D).

chronos_in_range(N) :-
    integer(N), chronos_min_day(Lo), chronos_max_day(Hi), N >= Lo, N =< Hi.

% chronos_add_days(+N0, +K, -N): checked; fails outside chrono's range.
% K is an integer or big(_) (a count too large to hold): big always fails.
chronos_add_days(N0, K, N) :- integer(K), N is N0 + K, chronos_in_range(N).
chronos_sub_days(N0, K, N) :- integer(K), N is N0 - K, chronos_in_range(N).

chronos_week([monday, tuesday, wednesday, thursday, friday, saturday, sunday]).

% 0001-01-01 was a Monday.
chronos_weekday_index(N, I) :- I is (N - 1) mod 7.

chronos_weekday_name(I, Name) :- chronos_week(W), chronos_nth0(I, W, Name).

chronos_nth0(0, [X|_], X) :- !.
chronos_nth0(I, [_|T], X) :- I > 0, I1 is I - 1, chronos_nth0(I1, T, X).

chronos_index_of(Name, I) :- chronos_week(W), chronos_position(W, Name, 0, I).

% chronos_position(+List, +X, +I0, -I): X's index in List, from I0.
chronos_position([X|_], X, I, I) :- !.
chronos_position([_|T], X, I0, I) :- I1 is I0 + 1, chronos_position(T, X, I1, I).

% length/2 is not ISO core (Scryer keeps it in library(lists)).
chronos_length(L, N) :- chronos_length(L, 0, N).
chronos_length([], N, N).
chronos_length([_|T], N0, N) :- N1 is N0 + 1, chronos_length(T, N1, N).

% --------------------------------------------------------------- weekday

% chronos_weekday(+Date, +Name, +Future, -Day): the nearest Name on or after
% (Future = true) or on or before (false) Date.
chronos_weekday(Date, Name, Future, Day) :-
    chronos_day(Date, N),
    chronos_weekday_n(N, Name, Future, N1),
    chronos_day(Day, N1).

chronos_weekday_n(N, Name, Future, N1) :-
    atom(Name), chronos_index_of(Name, Target),
    chronos_weekday_index(N, Now),
    Delta is Target - Now,
    (   Future == true
    ->  K is Delta mod 7, chronos_add_days(N, K, N1)
    ;   K is (-Delta) mod 7, chronos_sub_days(N, K, N1)
    ).

% chronos_weekly_after(+Anchor, +Name, +Count, -Dates): Count (1..12) weekly
% dates, the first strictly after Anchor even on the same weekday.
chronos_weekly_after(Anchor, Name, Count, Dates) :-
    integer(Count), Count >= 1, Count =< 12,
    chronos_day(Anchor, N0),
    chronos_add_days(N0, 1, N1),
    chronos_weekday_n(N1, Name, true, First),
    chronos_weekly(0, Count, First, Dates).

chronos_weekly(I, Count, _, []) :- I >= Count, !.
chronos_weekly(I, Count, First, [D|Ds]) :-
    K is 7 * I,
    chronos_add_days(First, K, N),
    chronos_day(D, N),
    I1 is I + 1,
    chronos_weekly(I1, Count, First, Ds).

% ------------------------------------------------------------- intervals

% Interval counts ("a", "two", "14") are integers, or big(Digits, Mod7)
% for a count too large to hold exactly that still fits the Rust's u64.
% An interval of days is then an integer, or big(Mod7): only its remainder
% mod 7 can matter, and every date addition refuses it.

chronos_unit_days(Unit, N, D) :-
    ( Unit == day ; Unit == days ), !,
    ( N = big(_, R) -> D = big(R) ; D = N ).
chronos_unit_days(Unit, N, D) :-
    ( Unit == week ; Unit == weeks ), !,
    chronos_weeks(N, D).

% n * 7 must fit u64: n =< 2635249153387078802.
chronos_weeks(N, D) :- integer(N), !, D is N * 7.
chronos_weeks(big(Digits, _), big(0)) :-
    atom_codes('2635249153387078802', Max),
    chronos_digits_le(Digits, Max).

chronos_count([0'a], 1) :- !.
chronos_count(Codes, N) :- chronos_u64(Codes, N), !.
chronos_count(Codes, N) :-
    atom_codes(Word, Codes),
    chronos_number_word(Word, N).

chronos_number_word(Word, N) :-
    chronos_position([zero, one, two, three, four, five, six, seven, eight,
                      nine, ten, eleven, twelve, thirteen, fourteen], Word, 0, N).

% chronos_u64(+Codes, -N): Rust's str::parse::<u64>. An optional "+", then
% one or more ASCII digits, at most 18446744073709551615. Up to 15 digits
% N is the integer; longer, big(Digits, Mod7).
chronos_u64([0'+|Ds], N) :- !, chronos_u64_digits(Ds, N).
chronos_u64(Ds, N) :- chronos_u64_digits(Ds, N).

chronos_u64_digits(Ds, N) :-
    Ds \== [], chronos_all_digits(Ds),
    chronos_strip_zeros(Ds, Sig),
    chronos_length(Sig, L),
    (   L =< 15
    ->  number_codes(N, Sig)
    ;   atom_codes('18446744073709551615', Max),
        chronos_digits_le(Sig, Max),
        chronos_mod7(Sig, 0, R),
        N = big(Sig, R)
    ).

chronos_all_digits([]).
chronos_all_digits([C|Cs]) :- C >= 0'0, C =< 0'9, chronos_all_digits(Cs).

chronos_strip_zeros([0'0, C|Cs], S) :- !, chronos_strip_zeros([C|Cs], S).
chronos_strip_zeros(S, S).

% Digit lists without leading zeros: A =< B.
chronos_digits_le(A, B) :-
    chronos_length(A, LA), chronos_length(B, LB),
    ( LA < LB -> true ; LA =:= LB, A @=< B ).

chronos_mod7([], R, R).
chronos_mod7([C|Cs], R0, R) :- R1 is (R0 * 10 + C - 0'0) mod 7, chronos_mod7(Cs, R1, R).

% ------------------------------------------------------------ resolution

% chronos_shift(+Date, +Change, -Day): "one day earlier", "two weeks later".
chronos_shift(Date, Change, Day) :-
    chronos_day(Date, N),
    atom(Change),
    (   atom_concat(Span, ' earlier', Change)
    ->  chronos_interval(Span, K), chronos_sub_days(N, K, N1)
    ;   atom_concat(Span, ' later', Change),
        chronos_interval(Span, K), chronos_add_days(N, K, N1)
    ),
    chronos_day(Day, N1).

% chronos_interval(+Phrase, -Days): "a day", "two weeks", "14 days".
chronos_interval(Phrase, Days) :-
    atom_codes(Phrase, Codes),
    chronos_split_once(Codes, 0' , CountCodes, UnitCodes),
    chronos_count(CountCodes, N),
    atom_codes(Unit, UnitCodes),
    chronos_unit_days(Unit, N, Days).

% chronos_resolve(+Today, +Phrase, -Day): "tomorrow", "next friday",
% "in 3 days", "on thursday", "2024-02-29".
chronos_resolve(Today, Phrase0, Day) :-
    chronos_day(Today, N),
    atom(Phrase0),
    ( atom_concat('on ', Phrase, Phrase0) -> true ; Phrase = Phrase0 ),
    chronos_resolve_n(Phrase, N, N1),
    chronos_day(Day, N1).

chronos_resolve_n(today, N, N) :- !.
chronos_resolve_n(tonight, N, N) :- !.
chronos_resolve_n(tomorrow, N0, N) :- !, chronos_add_days(N0, 1, N).
chronos_resolve_n('the day after tomorrow', N0, N) :- !, chronos_add_days(N0, 2, N).
chronos_resolve_n('next week', N0, N) :- !, chronos_add_days(N0, 7, N).
chronos_resolve_n(Phrase, N0, N) :-
    atom_concat('next ', Name, Phrase), !,
    chronos_add_days(N0, 1, N1),
    chronos_weekday_n(N1, Name, true, N).
chronos_resolve_n(Phrase, N0, N) :-
    atom_concat('in ', Span, Phrase), !,
    chronos_interval(Span, K),
    chronos_add_days(N0, K, N).
chronos_resolve_n(Phrase, N0, N) :-
    (   chronos_weekday_n(N0, Phrase, true, N)
    ->  true
    ;   chronos_parse_date(Phrase, Date),
        chronos_day(Date, N)
    ).

% chronos_weekday_later(+Anchor, +Phrase, -Name): a story's "two days
% later" from a weekday name, without inventing a calendar date.
chronos_weekday_later(Anchor, Phrase, Name) :-
    atom(Anchor), atom(Phrase),
    chronos_index_of(Anchor, I),
    chronos_story_days(Phrase, Days),
    ( Days = big(R) -> true ; R is Days mod 7 ),
    J is (I + R) mod 7,
    chronos_weekday_name(J, Name).

chronos_story_days('the next day', 1) :- !.
chronos_story_days('the following day', 1) :- !.
chronos_story_days(Phrase, Days) :-
    (   atom_concat(Span, ' later', Phrase)
    ->  true
    ;   atom_concat('after ', Span, Phrase)
    ),
    chronos_interval(Span, Days).

% ------------------------------------------------- chrono's text formats

% chronos_parse_date(+Atom, -Date): NaiveDate::parse_from_str(_, "%Y-%m-%d").
chronos_parse_date(Atom, date(Y, M, D)) :-
    atom_codes(Atom, S0),
    chronos_year(S0, Y, S1),
    S1 = [0'-|S2],
    chronos_field(S2, M, S3), M >= 1, M =< 12,
    S3 = [0'-|S4],
    chronos_field(S4, D, []), D >= 1, D =< 31,
    chronos_valid_ymd(Y, M, D).

% A year: leading whitespace, then a sign and any number of digits, or no
% sign and one to four. The value must fit chrono's i32.
chronos_year(S0, Y, S) :-
    chronos_trim(S0, S1),
    (   S1 = [0'-|S2]
    ->  chronos_long_digits(S2, Ds, S), chronos_i32_magnitude(Ds, 2147483648, V), Y is -V
    ;   S1 = [0'+|S2]
    ->  chronos_long_digits(S2, Ds, S), chronos_i32_magnitude(Ds, 2147483647, Y)
    ;   chronos_digits(S1, 1, 4, Y, S)
    ).

chronos_long_digits(S0, [C|Cs], S) :-
    S0 = [C|_], C >= 0'0, C =< 0'9,
    chronos_take_digits(S0, [C|Cs], S).

chronos_take_digits([C|S0], [C|Cs], S) :-
    C >= 0'0, C =< 0'9, !, chronos_take_digits(S0, Cs, S).
chronos_take_digits(S, [], S).

chronos_i32_magnitude(Ds, Limit, V) :-
    chronos_strip_zeros(Ds, Sig),
    chronos_length(Sig, L), L =< 10,
    number_codes(V, Sig), V =< Limit.

% A month, day, hour or minute: leading whitespace, one or two digits.
chronos_field(S0, V, S) :- chronos_trim(S0, S1), chronos_digits(S1, 1, 2, V, S).

% chrono's scan::number(s, Min, Max): Min to Max ASCII digits.
chronos_digits(S0, Min, Max, V, S) :-
    chronos_take_upto(S0, Max, Ds, S),
    chronos_length(Ds, L), L >= Min,
    number_codes(V, Ds).

chronos_take_upto(S, 0, [], S) :- !.
chronos_take_upto([C|S0], K, [C|Cs], S) :-
    C >= 0'0, C =< 0'9, !,
    K1 is K - 1, chronos_take_upto(S0, K1, Cs, S).
chronos_take_upto(S, _, [], S).

% str::trim_start: the White_Space property.
chronos_trim([C|S0], S) :- unicode_white_space(C), !, chronos_trim(S0, S).
chronos_trim(S, S).

% chronos_time_range(+Atom, -Range): "09:00 to 10:30" as range(Start, End)
% in minutes after midnight; End must be later. Never an overnight guess.
chronos_time_range(Atom, range(Start, End)) :-
    atom(Atom),
    atom_codes(Atom, Codes),
    atom_codes(' to ', Sep),
    chronos_split_at(Codes, Sep, A, B),
    chronos_parse_time(A, Start),
    chronos_parse_time(B, End),
    End > Start.

% NaiveTime::parse_from_str(_, "%H:%M").
chronos_parse_time(S0, Minutes) :-
    chronos_field(S0, H, S1), H =< 23,
    S1 = [0':|S2],
    chronos_field(S2, M, []), M =< 59,
    Minutes is H * 60 + M.

chronos_range_minutes(range(S, E), M) :- M is E - S.

chronos_range_overlap(range(S1, E1), range(S2, E2), M) :-
    M0 is min(E1, E2) - max(S1, S2),
    M is max(M0, 0).

% ---------------------------------------------------------------- agenda

% An agenda is a list of plan(Title, DayNumber, Asked), in date order; at
% most 32 plans, titles of 1 to 100 bytes of UTF-8, matched ignoring case.

chronos_title_ok(Title) :-
    atom(Title), atom_codes(Title, Cs),
    chronos_utf8_length(Cs, 0, L), L >= 1, L =< 100.

chronos_utf8_length([], L, L).
chronos_utf8_length([C|Cs], L0, L) :-
    (   C < 0x80 -> L1 is L0 + 1
    ;   C < 0x800 -> L1 is L0 + 2
    ;   C < 0x10000 -> L1 is L0 + 3
    ;   L1 is L0 + 4
    ),
    chronos_utf8_length(Cs, L1, L).

chronos_lower_codes([], []).
chronos_lower_codes([C|Cs], Lower) :-
    ( unicode_lower(C, L) -> true ; L = [C] ),
    chronos_append(L, Rest, Lower),
    chronos_lower_codes(Cs, Rest).

chronos_append([], L, L).
chronos_append([X|Xs], L, [X|Ys]) :- chronos_append(Xs, L, Ys).

chronos_same_title(A, B) :-
    atom_codes(A, CA), atom_codes(B, CB),
    chronos_lower_codes(CA, L), chronos_lower_codes(CB, L).

chronos_find_plan([P|Ps], Title, Plan) :-
    P = plan(T, _, _),
    ( chronos_same_title(T, Title) -> Plan = P ; chronos_find_plan(Ps, Title, Plan) ).

% chronos_scheduled_date(+Agenda, +Title, -Date)
chronos_scheduled_date(Agenda, Title, Date) :-
    chronos_find_plan(Agenda, Title, plan(_, N, _)),
    chronos_day(Date, N).

% chronos_schedule(+Agenda0, +Title, +Date, -Agenda): replaces a plan of
% the same title. Fails (the Rust's false) on a bad title, or a 33rd plan.
chronos_schedule(A0, Title, Date, A) :-
    chronos_title_ok(Title),
    chronos_day(Date, N),
    chronos_length(A0, Len),
    ( Len >= 32 -> chronos_find_plan(A0, Title, _) ; true ), !,
    chronos_drop_title(A0, Title, A1),
    chronos_append(A1, [plan(Title, N, false)], A2),
    chronos_by_day(A2, A).

chronos_drop_title([], _, []).
chronos_drop_title([P|Ps], Title, Out) :-
    P = plan(T, _, _),
    ( chronos_same_title(T, Title) -> Out = Rest ; Out = [P|Rest] ),
    chronos_drop_title(Ps, Title, Rest).

% Stable, like Rust's sort_by_key: keysort keeps equal keys in order.
chronos_by_day(Plans, Sorted) :-
    chronos_keyed(Plans, Keyed),
    keysort(Keyed, SortedKeyed),
    chronos_keyed(Sorted, SortedKeyed).

chronos_keyed([], []).
chronos_keyed([P|Ps], [N-P|Ks]) :- P = plan(_, N, _), chronos_keyed(Ps, Ks).

% chronos_remove(+Agenda0, +Matches, -Removed, -Agenda): drops every plan
% whose title satisfies call(Matches, Title); Removed is true or false.
chronos_remove(A0, Matches, Removed, A) :-
    chronos_exclude(A0, Matches, A),
    chronos_length(A0, L0), chronos_length(A, L),
    ( L =:= L0 -> Removed = false ; Removed = true ).

chronos_exclude([], _, []).
chronos_exclude([P|Ps], Matches, Out) :-
    P = plan(T, _, _),
    ( call(Matches, T) -> Out = Rest ; Out = [P|Rest] ),
    chronos_exclude(Ps, Matches, Rest).

% chronos_follow_up(+Agenda0, +Now, -Title, -Agenda): the latest plan not
% yet asked about whose day is before Now, marked as asked. Asks once;
% never infers that it happened.
chronos_follow_up(A0, Now, Title, A) :-
    chronos_day(Now, N),
    chronos_reverse(A0, R0),
    chronos_mark_first(R0, N, Title, R),
    chronos_reverse(R, A).

chronos_mark_first([plan(T, D, false)|Ps], N, T, [plan(T, D, true)|Ps]) :- D < N, !.
chronos_mark_first([P|Ps], N, T, [P|Qs]) :- chronos_mark_first(Ps, N, T, Qs).

chronos_reverse(L, R) :- chronos_reverse(L, [], R).
chronos_reverse([], R, R).
chronos_reverse([X|Xs], A, R) :- chronos_reverse(Xs, [X|A], R).

% chronos_weekdays_before(+Agenda, +Today, +Name, +Title, -Count): how many
% Names fall strictly between Today and Title's date.
chronos_weekdays_before(Agenda, Today, Name, Title, Count) :-
    chronos_find_plan(Agenda, Title, plan(_, Deadline, _)),
    chronos_day(Today, N0),
    chronos_add_days(N0, 1, N1),
    chronos_weekday_n(N1, Name, true, First),
    Days is Deadline - First,
    ( Days =< 0 -> Count = 0 ; Count is 1 + (Days - 1) // 7 ).

% chronos_agenda_valid(+Agenda): what a loaded agenda must satisfy.
chronos_agenda_valid(Agenda) :-
    chronos_length(Agenda, L), L =< 32,
    chronos_all_valid(Agenda).

chronos_all_valid([]).
chronos_all_valid([plan(T, N, A)|Ps]) :-
    chronos_in_range(N), chronos_title_ok(T), ( A == true ; A == false ), !,
    chronos_all_valid(Ps).

% ---------------------------------------------------------------- text

% chronos_split_once(+Codes, +Sep, -Before, -After): at Sep's first place.
chronos_split_once(Codes, Sep, Before, After) :-
    chronos_append(Before, [Sep|After], Codes), !.

% chronos_split_at(+Codes, +SepCodes, -Before, -After): at the first place.
chronos_split_at(Codes, Sep, Before, After) :-
    chronos_append(Before, Rest, Codes),
    chronos_append(Sep, After, Rest), !.
