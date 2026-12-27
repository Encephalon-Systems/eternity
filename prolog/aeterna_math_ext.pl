% Aeterna's arithmetic, extended: percentages and square roots, which
% aeterna_math.pl (a port of Lexi) declines. Its own file and its own cases
% (tests/aeterna_math_ext_cases.pl).
%
% aeterna_math_more(+Input, -Reply): the answer, or fails.
%
%   What is 17% of 340?                     17% of 340 is 57.8.
%   What is 20% off 50? Add 5% to 200.      50 less 20% is 40.
%   What percentage of 80 is 20?            20 is 25% of 80.
%   30 is 20% of what?                      30 is 20% of 150.
%   What is the percentage change from 50 to 75?
%   What is the square root of 144?         The square root of 144 is 12.
%
% Worked out exactly, in aeterna_math.pl's fractions r(N, D), every step
% within 64 bits; a square root is found a digit at a time. What is said is
% rounded to six decimals, and is "about" that when rounding changed it.
% An amount is one number or something in brackets: "10% of 50 + 3" could
% mean two things, so it is not answered.
%
% Requires unicode.pl, aeterna.pl and aeterna_math.pl. Portable ISO Prolog.

aeterna_math_more(Input, Reply) :-
    atom_codes(Input, Cs0),
    aeterna_lower_codes(Cs0, C1), ame_plain(C1, C2),
    am_trim(C2, C3), am_trim_end(C3, [0'?, 0'., 0'!, 0' ], C4),
    ame_ask(C4, Cs),
    (   catch(ame_reply(Cs, R), am_too_large, am_append_all(['That is too large for me to work out exactly.'], R)) ),
    atom_codes(Reply, R), !.

% aeterna_math_rounded(+Reply): Reply, from here or from aeterna_math.pl,
% gives a value that was rounded: it says "about", or it is "10 / 3 =
% 3.333333", which (as the Rust) does not. Its source is then not "exact".
aeterna_math_rounded(Reply) :-
    atom_codes(Reply, Cs),
    (   am_split_once(' about ', Cs, _, _) -> true
    ;   am_split_once(' = ', Cs, Sum, _),
        am_calc_tokens(Sum, Ts), am_parse_all(Ts, E),
        catch(am_eval(E, r(_, D)), am_too_large, fail),
        1000000 mod D =\= 0
    ), !.

% "percent", "per cent" and "percentage" after a word are "%"; "1,500" is
% "1500".
ame_plain(Cs0, Cs) :-
    ame_replace([' percentage'-'%', ' per cent'-'%', ' percent'-'%', ' %'-'%'], Cs0, C1),
    ame_no_commas(C1, Cs).

ame_replace(_, [], []) :- !.
ame_replace(Rs, Cs, Out) :-
    am_member(A-B, Rs), am_prefix_codes(A, Cs, Rest), ame_word_ends(Rest), !,
    atom_codes(B, Bc), am_append(Bc, More, Out), ame_replace(Rs, Rest, More).
ame_replace(Rs, [C|Cs], [C|Out]) :- ame_replace(Rs, Cs, Out).
ame_word_ends([]).
ame_word_ends([C|_]) :- \+ am_letter(C).

ame_no_commas([], []).
ame_no_commas([D, 0',, A, B, C|Cs], [D|Out]) :-
    am_digit(D), am_digit(A), am_digit(B), am_digit(C), \+ ( Cs = [E|_], am_digit(E) ), !,
    ame_no_commas([A, B, C|Cs], Out).
ame_no_commas([C|Cs], [C|Out]) :- ame_no_commas(Cs, Out).

% What is asked, without the asking: "can you tell me what is the ...".
ame_ask(Cs0, Cs) :-
    (   am_append(C1, Pl, Cs0), atom_codes(' please', Pl) -> true ; C1 = Cs0 ),
    ame_ask_(C1, Cs).
ame_ask_(Cs0, Cs) :-
    (   am_first_prefix(['please', 'can you', 'could you', 'tell me', 'work out', 'find', 'what is the value of',
                         'what is', 'what\'s', 'whats', 'what would be', 'how much is', 'calculate', 'compute', the], Cs0, C1), C1 \== []
    ->  ame_ask_(C1, Cs)
    ;   Cs = Cs0
    ).

% ------------------------------------------------------------ percentages

% "what% of 80 is 20", "what% is 20 of 80", "20 is what% of 80", "20 as a% of 80"
ame_reply(Cs, R) :-
    (   am_prefix_codes('what% of ', Cs, T), am_split_once(' is ', T, Xc, Yc)
    ;   am_prefix_codes('what% is ', Cs, T), am_split_once(' of ', T, Yc, Xc)
    ;   am_split_once(' is what% of ', Cs, Yc, Xc)
    ;   am_split_once(' as a% of ', Cs, Yc, Xc)
    ),
    ame_amount(Xc, Xt, X), ame_amount(Yc, Yt, Y), !,
    (   X = r(0, _)
    ->  am_append_all(['No percentage of 0 can be worked out: nothing can be divided by zero.'], R)
    ;   ame_over(Y, X, Q), am_r_mul(Q, r(100, 1), P),
        ame_said(P, Is, F),
        am_append_all([Yt, Is, F, '% of ', Xt, '.'], R)
    ).
% "30 is 20% of what"
ame_reply(Cs, R) :-
    am_split_once(' is ', Cs, Yc, T), am_split_once('% of ', T, Pc, What),
    atom_codes(W, What), am_member(W, [what, 'what number', 'which number']),
    ame_amount(Yc, Yt, Y), ame_amount(Pc, Pt, P), P \= r(0, _), !,
    ame_over(Y, P, Q), am_r_mul(Q, r(100, 1), X), ame_said(X, Is, F),
    ( Is == ' is ' -> About = '' ; About = 'about ' ),
    am_append_all([Yt, ' is ', Pt, '% of ', About, F, '.'], R).
% "% change from 50 to 75"
ame_reply(Cs, R) :-
    am_member(P, ['percentage ', 'percent ', 'per cent ', '% ', 'the% ']), am_prefix_codes(P, Cs, T0),
    am_member(K, ['change from ', 'increase from ', 'decrease from ', 'difference from ', 'rise from ', 'drop from ']),
    am_prefix_codes(K, T0, T), !,
    am_split_once(' to ', T, Xc, Yc),
    ame_amount(Xc, Xt, X), ame_amount(Yc, Yt, Y), X = r(Xn, _),
    (   Xn =:= 0
    ->  am_append_all(['A percentage change from 0 can\'t be worked out: nothing can be divided by zero.'], R)
    ;   Xn > 0, X = r(_, Xd), Xm is -Xn, am_r_add(Y, r(Xm, Xd), Diff), ame_over(Diff, X, Q), am_r_mul(Q, r(100, 1), r(N, D)),
        (   N =:= 0 -> am_append_all(['From ', Xt, ' to ', Yt, ' is no change.'], R)
        ;   ( N > 0 -> Kind = 'an increase of ' ; Kind = 'a decrease of ' ),
            A is abs(N), ame_said(r(A, D), Is, F), ( Is == ' is ' -> About = '' ; About = 'about ' ),
            am_append_all(['From ', Xt, ' to ', Yt, ' is ', Kind, About, F, '%.'], R)
        )
    ).
% More or less by a percentage.
ame_reply(Cs, R) :-
    ame_changed(Cs, Sign, Pc, Xc),
    ame_amount(Pc, Pt, P), ame_amount(Xc, Xt, X), !,
    am_r_mul(P, r(1, 100), F0), am_r_mul(F0, X, Part), Part = r(N, D),
    ( Sign == plus -> By = r(N, D), W = ' plus ' ; N1 is -N, By = r(N1, D), W = ' less ' ),
    am_r_add(X, By, V), ame_said(V, Is, F),
    am_append_all([Xt, W, Pt, '%', Is, F, '.'], R).
% "17% of 340", "10% of 20% of 300"
ame_reply(Cs, R) :-
    ame_percent_of(Cs, Text, V), !,
    ame_said(V, Is, F),
    am_append_all([Text, Is, F, '.'], R).

% ------------------------------------------------------------ square roots

ame_reply(Cs, R) :-
    (   am_member(P, ['square root of ', 'sqrt of ', 'sqrt ', 'sqrt', 'root of ']), am_prefix_codes(P, Cs, Xc)
    ;   Cs = [0x221A|Xc]                                      % √
    ),
    ame_amount(Xc, Xt, X), !,
    X = r(N, D),
    (   N < 0
    ->  am_append_all([Xt, ' has no real square root: no real number times itself is less than zero.'], R)
    ;   am_answerable(X)
    ->  ame_root(N, D, Root, Exact),
        am_rational(Root, 1000000, V), am_format(V, F),
        ( Exact == yes -> Is = ' is ' ; Is = ' is about ' ),
        am_append_all(['The square root of ', Xt, Is, F, '.'], R)
    ;   throw(am_too_large)
    ).

% ame_root(+N, +D, -Root, -Exact): the square root of N/D (below 10^15) in
% millionths, rounded; Exact is yes when nothing was rounded away.
% By hand's method: the whole part, then a decimal at a time, bringing down
% two digits of N/D each time. Rem is what the root so far leaves over, and
% Frac/D what of N/D is still to be brought down.
ame_root(N, D, Root, Exact) :-
    Whole is N // D, Frac is N mod D,
    ame_whole_root(Whole, R0), Rem is Whole - R0 * R0,
    ame_decimals(6, R0, Rem, Frac, D, R1, Rem1, Frac1),
    (   Rem1 =:= 0, Frac1 =:= 0 -> Root = R1, Exact = yes
    ;   Exact = no,
        % Above R1 + 1/2 when Rem1 + Frac1/D is above R1 + 1/4.
        (   ( Rem1 > R1 ; Rem1 =:= R1, am_is(4 * Frac1, F4), F4 > D ) -> Root is R1 + 1
        ;   Root = R1
        )
    ).

ame_decimals(0, R, Rem, F, _, R, Rem, F) :- !.
ame_decimals(K, R0, Rem0, F0, D, R, Rem, F) :-
    am_is(F0 * 100, Fh), Down is Fh // D, F1 is Fh mod D,
    am_is(Rem0 * 100 + Down, Rem1),
    ame_digit(9, R0, Rem1, X),
    R1 is R0 * 10 + X, Rem2 is Rem1 - (20 * R0 + X) * X,
    K1 is K - 1, ame_decimals(K1, R1, Rem2, F1, D, R, Rem, F).
ame_digit(X, R, Rem, Digit) :-
    (   (20 * R + X) * X =< Rem -> Digit = X
    ;   X1 is X - 1, ame_digit(X1, R, Rem, Digit)
    ).

% The largest R with R * R =< N, for N below 10^15.
ame_whole_root(N, R) :- ame_between(0, 31622777, N, R).
ame_between(Lo, Hi, N, R) :-                    % Lo * Lo =< N < Hi * Hi
    (   Hi - Lo =< 1 -> R = Lo
    ;   M is (Lo + Hi) // 2,
        ( M * M =< N -> ame_between(M, Hi, N, R) ; ame_between(Lo, M, N, R) )
    ).

% ------------------------------------------------------------ the parts

% P% of X, X itself perhaps a percentage of something.
ame_percent_of(Cs, Text, V) :-
    am_split_once('% of ', Cs, Pc, Xc),
    ame_amount(Pc, Pt, P),
    ( ame_percent_of(Xc, Xt, X) -> true ; ame_amount(Xc, Xt, X) ),
    am_r_mul(P, r(1, 100), F), am_r_mul(F, X, V),
    am_append_all([Pt, '% of ', Xt], Text).

% ame_changed(+Asked, -Sign, -Percent, -Amount)
ame_changed(Cs, less, P, X) :- am_split_once('% off of ', Cs, P0, X), !, ame_drop_take(P0, P).
ame_changed(Cs, less, P, X) :- am_split_once('% off ', Cs, P0, X), !, ame_drop_take(P0, P).
ame_changed(Cs, less, P, X) :- am_split_once('% less than ', Cs, P, X).
ame_changed(Cs, plus, P, X) :- am_split_once('% more than ', Cs, P, X).
ame_changed(Cs, plus, P, X) :- am_prefix_codes('add ', Cs, T), am_split_once('% to ', T, P, X).
ame_changed(Cs, less, P, X) :-
    am_member(A, ['take ', 'subtract ']), am_prefix_codes(A, Cs, T), am_split_once('% from ', T, P, X).
ame_changed(Cs0, Sign, P, X) :-
    am_append(Cs, [0'%], Cs0),
    (   am_member(A-Sign, ['increase '-plus, 'raise '-plus, 'decrease '-less, 'reduce '-less]),
        am_prefix_codes(A, Cs, T), am_split_once(' by ', T, X, P)
    ;   am_member(A-Sign, [' increased by '-plus, ' plus '-plus, ' + '-plus, ' decreased by '-less, ' reduced by '-less,
                           ' minus '-less, ' less '-less, ' - '-less]),
        am_split_once(A, Cs, X, P)
    ).
ame_drop_take(P0, P) :- ( am_prefix_codes('take ', P0, P) -> true ; P = P0 ).

% One number ("340", "2.5", "twenty five") or something in brackets: its
% text and its value.
ame_amount(Cs, Text, V) :-
    am_tokens(Cs, Toks), Toks \== [],
    am_norm(Toks, st([], 0, no, no, no, none, no), st(Out, Numbers, _, no, _, Spoken, Last)),
    am_flush(Spoken, Out, Numbers, Last, Out1, _, _),
    am_reverse(Out1, Ordered), Ordered \== [], am_join(Ordered, Text),
    am_calc_tokens(Text, Ts), am_p_unary(Ts, E, []),
    \+ am_divides_by_zero(E), am_eval(E, V).

ame_over(A, r(N, D), Q) :-
    N =\= 0, ( N > 0 -> I = r(D, N) ; D1 is -D, N1 is -N, I = r(D1, N1) ),
    am_r_mul(A, I, Q).

% How a value is said: " is " and its digits, " is about " when rounded.
ame_said(V, Is, F) :-
    ( am_answerable(V) -> true ; throw(am_too_large) ),
    am_format(V, F), V = r(_, D),
    ( 1000000 mod D =:= 0 -> Is = ' is ' ; Is = ' is about ' ).
