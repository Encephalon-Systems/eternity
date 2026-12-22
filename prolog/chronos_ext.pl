% Lexicon Chronos, Eternity Edition, part 2: what the Rust crate does not
% do. Built on chronos.pl; same conventions (date(Y,M,D), atoms, failure
% for "cannot say").
%
% Where chrono defines the answer (ISO weeks, ordinals, adding months, the
% display form), the oracle checks this file against chrono itself. The
% English phrases are checked by tests/chronos_cases.pl.
%
% Deliberate choices, each stated where it is made:
% - Adding months keeps the day, clamped to the month's end (chrono's rule):
%   31 January + 1 month = 29 February 2024.
% - "this friday" is the bare weekday (today counts); "last friday" is
%   strictly before today; "next friday" stays strictly after (part 1).
% - A month and day without a year is the next one on or after today; a
%   29 February waits for the next leap year.
% - "midnight" ends a range at 24:00 rather than guessing an overnight one.

% ------------------------------------------------------------- calendar

% chronos_weekday_of(+Date, -Name)
chronos_weekday_of(Date, Name) :-
    chronos_day(Date, N),
    chronos_weekday_index(N, I),
    chronos_weekday_name(I, Name).

% chronos_days_between(+From, +To, -Days): To - From, in days.
chronos_days_between(From, To, Days) :-
    chronos_day(From, A), chronos_day(To, B), Days is B - A.

% chronos_days_in_month(+Year, +Month, -Days)
chronos_days_in_month(Y, M, Days) :-
    integer(M), M >= 1, M =< 12, chronos_valid_ymd(Y, M, 1),
    chronos_month_days(M, Y, Days).

% chronos_ordinal(+Date, -DayOfYear): 1 January is 1.
chronos_ordinal(date(Y, M, D), O) :-
    chronos_day(date(Y, M, D), N),
    chronos_civil_days(Y, 1, 1, N1),
    O is N - N1 + 1.

% chronos_iso_week(+Date, -Year, -Week): ISO 8601 week; weeks start on
% Monday, and week 1 holds the year's first Thursday.
chronos_iso_week(Date, Year, Week) :-
    chronos_day(Date, N),
    chronos_weekday_index(N, I),
    Thursday is N - I + 3,
    chronos_days_civil(Thursday, Year, _, _),
    chronos_civil_days(Year, 1, 1, First),
    Week is (Thursday - First) // 7 + 1.

% chronos_add_months(+Date, +K, -Day): K may be negative; the day of month
% is clamped to the new month's length.
chronos_add_months(date(Y, M, D), K, Day) :-
    chronos_day(date(Y, M, D), _),
    integer(K),
    T is Y * 12 + (M - 1) + K,
    Y1 is T div 12, M1 is T mod 12 + 1,
    chronos_min_year(Lo), chronos_max_year(Hi), Y1 >= Lo, Y1 =< Hi,
    chronos_month_days(M1, Y1, Last),
    D1 is min(D, Last),
    Day = date(Y1, M1, D1).

% chronos_iso_date(+Date, -Atom): chrono's display form: four digits for
% years 0 to 9999, otherwise a sign and at least four digits.
chronos_iso_date(date(Y, M, D), Atom) :-
    chronos_day(date(Y, M, D), _),
    (   Y >= 0, Y =< 9999
    ->  chronos_pad(Y, 4, YC)
    ;   A is abs(Y), chronos_pad(A, 4, AC),
        ( Y < 0 -> YC = [0'-|AC] ; YC = [0'+|AC] )
    ),
    chronos_pad(M, 2, MC), chronos_pad(D, 2, DC),
    chronos_append(YC, [0'-|MC], T1), chronos_append(T1, [0'-|DC], Codes),
    atom_codes(Atom, Codes).

chronos_pad(N, W, Codes) :-
    number_codes(N, C0), chronos_length(C0, L),
    ( L >= W -> Codes = C0 ; P is W - L, chronos_zeros(P, Z), chronos_append(Z, C0, Codes) ).

chronos_zeros(0, []) :- !.
chronos_zeros(N, [0'0|Z]) :- N1 is N - 1, chronos_zeros(N1, Z).

% chronos_date_words(+Date, -Atom): 'Friday, 1 March 2024'. Year 0 and
% earlier are written BC (year 0 is 1 BC).
chronos_date_words(Date, Atom) :-
    Date = date(Y, M, D),
    chronos_weekday_of(Date, Wd),
    chronos_month_name(M, Mn),
    chronos_capital(Wd, WdC), chronos_capital(Mn, MnC),
    number_codes(D, DC),
    ( Y >= 1 -> number_codes(Y, YC) ; B is 1 - Y, number_codes(B, BC), chronos_concat_codes([BC, ' BC'], YC) ),
    chronos_concat_codes([WdC, ', ', DC, ' ', MnC, ' ', YC], Codes),
    atom_codes(Atom, Codes).

% Pieces are atoms or code lists (no double-quoted text: what it means
% depends on a flag that differs between Prolog systems).
chronos_concat_codes([], []).
chronos_concat_codes([P|Ps], Codes) :-
    ( atom(P) -> atom_codes(P, PC) ; PC = P ),
    chronos_concat_codes(Ps, Rest),
    chronos_append(PC, Rest, Codes).

chronos_capital(Atom, Cap) :-
    atom_codes(Atom, [C|Cs]),
    ( C >= 0'a, C =< 0'z -> U is C - 32 ; U = C ),
    atom_codes(Cap, [U|Cs]).

chronos_months([january, february, march, april, may, june, july, august,
                september, october, november, december]).

chronos_month_name(M, Name) :- chronos_months(Ms), I is M - 1, chronos_nth0(I, Ms, Name).

chronos_month_word(W, M) :- chronos_months(Ms), chronos_position(Ms, W, 0, I), !, M is I + 1.
chronos_month_word(W, M) :- chronos_month_abbrev(W, M).

chronos_month_abbrev(jan, 1). chronos_month_abbrev(feb, 2). chronos_month_abbrev(mar, 3).
chronos_month_abbrev(apr, 4). chronos_month_abbrev(jun, 6). chronos_month_abbrev(jul, 7).
chronos_month_abbrev(aug, 8). chronos_month_abbrev(sep, 9). chronos_month_abbrev(sept, 9).
chronos_month_abbrev(oct, 10). chronos_month_abbrev(nov, 11). chronos_month_abbrev(dec, 12).

% ------------------------------------------------------------- phrases

% chronos_understand(+Today, +Phrase, -Day): everything chronos_resolve
% reads, and also: yesterday, the day before yesterday, last week, last
% friday, this friday, three days ago, in a fortnight, in two months, next
% month, last year, two weeks from now, march 5, 5 march, march 5th,
% the 5th of march, march 5 2025, march 5, 2025. Capitals are ignored.
chronos_understand(Today, Phrase, Day) :-
    chronos_resolve(Today, Phrase, Day), !.
chronos_understand(Today, Phrase0, Day) :-
    atom(Phrase0),
    atom_codes(Phrase0, C0),
    chronos_lower_codes(C0, C1),
    chronos_words(C1, Words0),
    ( Words0 = [on|Words] -> true ; Words = Words0 ),
    Words \== [],
    chronos_day(Today, N),
    chronos_phrase(Words, Today, N, Day), !.

chronos_phrase([today], T, _, T).
chronos_phrase([tonight], T, _, T).
chronos_phrase([yesterday], _, N, D) :- chronos_back(N, 1, D).
chronos_phrase([the, day, before, yesterday], _, N, D) :- chronos_back(N, 2, D).
chronos_phrase([tomorrow], _, N, D) :- chronos_ahead(N, 1, D).
chronos_phrase([the, day, after, tomorrow], _, N, D) :- chronos_ahead(N, 2, D).
chronos_phrase([last, week], _, N, D) :- chronos_back(N, 7, D).
chronos_phrase([next, week], _, N, D) :- chronos_ahead(N, 7, D).
chronos_phrase([next, month], T, _, D) :- chronos_add_months(T, 1, D).
chronos_phrase([last, month], T, _, D) :- chronos_add_months(T, -1, D).
chronos_phrase([next, year], T, _, D) :- chronos_add_months(T, 12, D).
chronos_phrase([last, year], T, _, D) :- chronos_add_months(T, -12, D).
chronos_phrase([this, W], _, N, D) :-
    chronos_weekday_n(N, W, true, N1), chronos_day(D, N1).
chronos_phrase([W], _, N, D) :-
    chronos_weekday_n(N, W, true, N1), chronos_day(D, N1).
chronos_phrase([next, W], _, N, D) :-
    chronos_add_days(N, 1, N0), chronos_weekday_n(N0, W, true, N1), chronos_day(D, N1).
chronos_phrase([last, W], _, N, D) :-
    chronos_sub_days(N, 1, N0), chronos_weekday_n(N0, W, false, N1), chronos_day(D, N1).
chronos_phrase([in|Span], T, N, D) :- chronos_span(Span, T, N, 1, D).
chronos_phrase(Words, T, N, D) :-
    chronos_append(Span, [from, now], Words), Span \== [], chronos_span(Span, T, N, 1, D).
chronos_phrase(Words, T, N, D) :-
    chronos_append(Span, [ago], Words), Span \== [], chronos_span(Span, T, N, -1, D).
chronos_phrase(Words, T, _, D) :- chronos_month_day(Words, T, D).

chronos_back(N, K, D) :- chronos_sub_days(N, K, N1), chronos_day(D, N1).
chronos_ahead(N, K, D) :- chronos_add_days(N, K, N1), chronos_day(D, N1).

% A span: a count and a unit, days and weeks as in part 1, and also
% fortnights, months and years. Sign is 1 (ahead) or -1 (back).
chronos_span([Count, Unit], T, N, Sign, D) :-
    chronos_span_count(Count, K),
    chronos_span_unit(Unit, K, Sign, T, N, D).

chronos_span_count(a, 1) :- !.
chronos_span_count(an, 1) :- !.
chronos_span_count(W, K) :- chronos_number_word(W, K), !.
chronos_span_count(W, K) :-
    atom_codes(W, Cs), chronos_all_digits(Cs), Cs \== [],
    chronos_strip_zeros(Cs, Sig), chronos_length(Sig, L), L =< 9,
    number_codes(K, Sig).

chronos_span_unit(U, K, Sign, _, N, D) :-
    chronos_unit_size(U, Size), !,
    Days is Sign * K * Size,
    chronos_add_days(N, Days, N1), chronos_day(D, N1).
chronos_span_unit(U, K, Sign, T, _, D) :-
    chronos_unit_months(U, Size), !,
    Months is Sign * K * Size,
    chronos_add_months(T, Months, D).

chronos_unit_size(day, 1). chronos_unit_size(days, 1).
chronos_unit_size(week, 7). chronos_unit_size(weeks, 7).
chronos_unit_size(fortnight, 14). chronos_unit_size(fortnights, 14).
chronos_unit_months(month, 1). chronos_unit_months(months, 1).
chronos_unit_months(year, 12). chronos_unit_months(years, 12).

% Month and day: "march 5", "march 5th", "5 march", "the 5th of march",
% each with an optional year ("march 5 2025", "march 5, 2025").
chronos_month_day(Words, T, D) :-
    chronos_md(Words, M, Day, Year),
    (   Year == none
    ->  chronos_next_md(T, M, Day, D)
    ;   chronos_valid_ymd(Year, M, Day), D = date(Year, M, Day)
    ).

chronos_md([MW, DW|Rest], M, D, Y) :- chronos_month_word(MW, M), chronos_day_word(DW, D), chronos_year_tail(Rest, Y).
chronos_md([DW, MW|Rest], M, D, Y) :- chronos_day_word(DW, D), chronos_month_word(MW, M), chronos_year_tail(Rest, Y).
chronos_md([the, DW, of, MW|Rest], M, D, Y) :- chronos_day_word(DW, D), chronos_month_word(MW, M), chronos_year_tail(Rest, Y).

chronos_year_tail([], none).
chronos_year_tail([W], Y) :- atom_codes(W, Cs), Cs \== [], chronos_all_digits(Cs), chronos_length(Cs, L), L =< 6, number_codes(Y, Cs).

% A day of the month: 1 to 31, bare or with its own ordinal suffix.
chronos_day_word(W, D) :-
    atom_codes(W, Cs),
    chronos_take_digits(Cs, Ds, Suffix),
    Ds \== [], chronos_length(Ds, L), L =< 2,
    number_codes(D, Ds), D >= 1, D =< 31,
    ( Suffix == [] -> true ; atom_codes(S, Suffix), chronos_ordinal_suffix(D, S) ).

chronos_ordinal_suffix(D, S) :-
    T is D mod 100, U is D mod 10,
    (   T >= 11, T =< 13 -> S = th
    ;   U =:= 1 -> S = st
    ;   U =:= 2 -> S = nd
    ;   U =:= 3 -> S = rd
    ;   S = th
    ).

% The next M/D on or after T. A 29 February may be up to eight years off.
chronos_next_md(date(Y, M0, D0), M, D, Date) :-
    chronos_day(date(Y, M0, D0), N),
    chronos_next_md_from(Y, 0, N, M, D, Date).

chronos_next_md_from(Y, I, N, M, D, Date) :-
    I =< 8,
    Y1 is Y + I,
    (   chronos_valid_ymd(Y1, M, D), chronos_civil_days(Y1, M, D, N1), N1 >= N
    ->  Date = date(Y1, M, D)
    ;   I1 is I + 1, chronos_next_md_from(Y, I1, N, M, D, Date)
    ).

% Words: split on spaces; a comma after a word is dropped ("march 5, 2025").
chronos_words(Codes, Words) :-
    chronos_word_lists(Codes, [], Lists),
    chronos_atoms(Lists, Words).

chronos_word_lists([], [], []) :- !.
chronos_word_lists([], Acc, [W]) :- chronos_reverse(Acc, W).
chronos_word_lists([0' |Cs], [], Ws) :- !, chronos_word_lists(Cs, [], Ws).
chronos_word_lists([0' |Cs], Acc, [W|Ws]) :- !, chronos_reverse(Acc, W), chronos_word_lists(Cs, [], Ws).
chronos_word_lists([0',|Cs], Acc, Ws) :- Acc \== [], !, chronos_word_lists(Cs, Acc, Ws).
chronos_word_lists([C|Cs], Acc, Ws) :- chronos_word_lists(Cs, [C|Acc], Ws).

chronos_atoms([], []).
chronos_atoms([L|Ls], [A|As]) :- atom_codes(A, L), chronos_atoms(Ls, As).

% chronos_relative_words(+Today, +Date, -Atom): how a reply names a date
% near today: 'today', 'tomorrow', 'yesterday', 'in 3 days', '3 days ago'.
chronos_relative_words(Today, Date, Atom) :-
    chronos_days_between(Today, Date, K),
    (   K =:= 0 -> Atom = today
    ;   K =:= 1 -> Atom = tomorrow
    ;   K =:= -1 -> Atom = yesterday
    ;   K > 1 -> number_codes(K, C), chronos_concat_codes(['in ', C, ' days'], Cs), atom_codes(Atom, Cs)
    ;   A is -K, number_codes(A, C), chronos_concat_codes([C, ' days ago'], Cs), atom_codes(Atom, Cs)
    ).

% ---------------------------------------------------------- clock times

% chronos_clock(+Atom, -Minutes): "9am", "9 am", "9:30pm", "21:15", "noon",
% "midnight" (0:00). 12am is midnight and 12pm is noon.
chronos_clock(Atom, Minutes) :-
    atom(Atom), atom_codes(Atom, C0), chronos_lower_codes(C0, C1),
    chronos_clock_codes(C1, Minutes).

chronos_clock_codes(Cs, 720) :- atom_codes(noon, Cs), !.
chronos_clock_codes(Cs, 0) :- atom_codes(midnight, Cs), !.
chronos_clock_codes(Cs, Minutes) :-
    chronos_meridiem(Cs, Clock, Half), !,
    chronos_hour_minute(Clock, H, M),
    H >= 1, H =< 12, M =< 59,
    H24 is H mod 12 + Half * 12,
    Minutes is H24 * 60 + M.
chronos_clock_codes(Cs, Minutes) :- chronos_parse_time(Cs, Minutes).

chronos_meridiem(Cs, Clock, Half) :-
    ( chronos_append(C0, [0'a, 0'm], Cs) -> Half = 0 ; chronos_append(C0, [0'p, 0'm], Cs), Half = 1 ),
    ( chronos_append(Clock, [0' ], C0) -> true ; Clock = C0 ).

chronos_hour_minute(Cs, H, M) :-
    chronos_digits(Cs, 1, 2, H, Rest),
    ( Rest == [] -> M = 0 ; Rest = [0':|Ms], chronos_digits(Ms, 2, 2, M, []) ).

% chronos_clock_range(+Atom, -range(Start, End)): "9am to 10:30am",
% "from 9 am until noon", "10pm to midnight" (End 24:00).
chronos_clock_range(Atom, range(S, E)) :-
    atom(Atom), atom_codes(Atom, C0), chronos_lower_codes(C0, C1),
    ( chronos_append([0'f, 0'r, 0'o, 0'm, 0' ], C2, C1) -> true ; C2 = C1 ),
    (   chronos_split_at(C2, [0' , 0't, 0'o, 0' ], A, B) -> true
    ;   chronos_split_at(C2, [0' , 0'u, 0'n, 0't, 0'i, 0'l, 0' ], A, B)
    ),
    atom_codes(SA, A), atom_codes(SB, B),
    chronos_clock(SA, S),
    ( SB == midnight -> E = 1440 ; chronos_clock(SB, E) ),
    E > S.
