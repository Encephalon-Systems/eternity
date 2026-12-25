% Aeterna's arithmetic: "What is 2 + 2?", "twelve times seven",
% "(2 + 3) * 4", "Is 2 + 2 = 4?".
%
% A port of the arithmetic part of Encephalon's lexi answer/math.rs
% (try_math) and what it calls in the engine: math::arith_lang
% (tokenize_arithmetic, normalize_arithmetic with spoken numbers) and
% math::calc (the expression grammar, evaluate_number, check_equation,
% fmt_num). Not ported, so declined here: solving for an unknown
% ("a + 2 = 4"), square roots and other functions, and powers that are not
% whole numbers.
%
% The Rust computes in f64; this computes EXACTLY, in fractions r(N, D)
% with D > 0, every step checked against the 64-bit range so Scryer and
% ada-prolog agree. A result is stated only below 10^15 (calc::EXACT_LIMIT,
% past which an f64 no longer holds every whole number), rounded to six
% decimals half to even as Rust's {:.6} rounds, and trimmed.
%
% Checked against the Rust on a fixed battery (tests/run.sh, component
% aeterna_math, from eternity_aeterna math-cases). Requires unicode.pl and
% aeterna.pl (aeterna_lower_codes). Portable ISO Prolog.

% aeterna_math_reply(+Input, -Reply): the answer, or fails.
aeterna_math_reply(Input, Reply) :-
    atom_codes(Input, Cs0),
    am_trim(Cs0, C1), am_trim_end(C1, [0'?, 0'., 0'!, 0' ], C2), am_trim(C2, C3),
    aeterna_lower_codes(C3, Cs),
    %  A number past 64 bits is no answer from here, wherever it turns up
    %  ("0 -9223372036854775808"): never an error.
    catch(am_reply(Cs, R), am_too_large, fail),
    atom_codes(Reply, R).

% "If 2 + 2 = 4, what is 3?": the condition is the claim, and nothing else
% is tried once it is found.
am_reply(Cs, R) :-
    am_prefix_codes('if ', Cs, Rest),
    (   am_split_once(', what is ', Rest, Cond0, _) -> true
    ;   am_split_once(' what is ', Rest, Cond0, _)
    ),
    am_has(0'=, Cond0), !,
    am_trim(Cond0, Cond),
    am_equation(Cond, R).
am_reply(Cs, R) :-
    am_strip_prefixes(Cs, Cand),
    (   am_has(0'=, Cand)
    ->  am_equation(Cand, R)
    ;   am_tokens(Cand, Toks),
        am_normalize(Toks, Text),
        (   am_has(0'=, Text)
        ->  am_equation(Text, R)
        ;   am_value_reply(Text, R)
        )
    ).

am_strip_prefixes(Cs, Cand) :-
    am_question_prefixes(Ps),
    (   am_first_prefix(Ps, Cs, Rest) -> am_trim(Rest, Cand)
    ;   am_trim(Cs, Cand)
    ).

am_question_prefixes(['what is the value of', 'what is', 'what\'s', 'whats', 'how much is',
                      'how much', 'calculate', 'compute', 'evaluate', 'solve', 'is', 'does']).

am_first_prefix([P|Ps], Cs, Rest) :-
    (   am_word_prefix(P, Cs, Rest0) -> Rest = Rest0
    ;   am_first_prefix(Ps, Cs, Rest)
    ).

% text::strip_word_prefix: the prefix, then the end or a space.
am_word_prefix(P, Cs, Rest) :-
    am_prefix_codes(P, Cs, R0),
    (   R0 == [] -> Rest = []
    ;   R0 = [0' |_], am_trim_start(R0, Rest)
    ).

% ------------------------------------------------------------- the replies

am_value_reply(Text, R) :-
    am_calc_tokens(Text, Ts),
    am_parse_all(Ts, E),
    (   am_divides_by_zero(E)
    ->  am_append_all([Text, ' has no value: nothing can be divided by zero.'], R)
    ;   catch(am_eval(E, V), am_too_large, V = too_large),
        (   V == too_large
        ->  am_append_all([Text, ' is too large for me to work out exactly.'], R)
        ;   am_answerable(V), catch(am_format(V, F), am_too_large, fail)
        ->  am_append_all([Text, ' = ', F], R)
        ;   am_append_all([Text, ' is too large for me to work out exactly.'], R)
        )
    ).

% try_equation: a numeric claim is judged; solving is not ported.
am_equation(C0, R) :-
    (   am_split_once(' if ', C0, _, Cond), am_has(0'=, Cond)
    ->  am_trim(Cond, C)
    ;   C = C0
    ),
    am_tokens(C, Toks),
    am_normalize(Toks, Text),
    am_has(0'=, Text),
    am_calc_tokens(Text, Ts),
    am_split_at_eq(Ts, Ls, Rs),
    am_parse_all(Ls, L), am_parse_all(Rs, Rt),
    \+ am_divides_by_zero(L), \+ am_divides_by_zero(Rt),
    catch(am_judge(L, Rt, C, R), am_too_large, fail).

% Overflow anywhere in a claim: no verdict (calc::exact returns None).
am_judge(L, Rt, C, R) :-
    am_eval(L, LV), am_eval(Rt, RV),
    am_answerable(LV), am_answerable(RV),
    (   am_close(LV, RV)
    ->  am_append_all(['Yes, ', C, ' is correct.'], R)
    ;   am_format(LV, LF), am_format(RV, RF),
        atom_codes('No — ', No), atom_codes(' ≠ ', Ne),
        am_append_all([No, LF, Ne, RF, ', so that\'s not correct.'], R)
    ).

% |L - R| < 1e-9, as check_equation compares.
am_close(r(N1, D1), r(N2, D2)) :-
    am_is(N1 * D2, A), am_is(N2 * D1, B),
    am_is(A - B, Diff0), Diff is abs(Diff0),
    am_is(D1 * D2, Den),
    am_is(Diff * 1000000000, Scaled),
    Scaled < Den.

% Below calc::EXACT_LIMIT (1e15).
am_answerable(r(N, D)) :- A is abs(N), A // D < 1000000000000000.

% ------------------------------------------------- tokenize_arithmetic

am_tokens(Cs0, Toks) :-
    am_trim(Cs0, C1), am_trim_end(C1, [0'?, 0'., 0'!], C2),
    am_tok(C2, none, Toks).

am_tok([], _, []).
am_tok([C|Cs], Prev, Toks) :-
    (   am_space(C)
    ->  am_tok(Cs, Prev, Toks)
    ;   (   am_digit(C)
        ;   C =:= 0'-, am_opens_operand(Prev), Cs = [D|_], am_digit(D)
        )
    ->  am_number_run(Cs, Ds, Rest),
        T = [C|Ds], Toks = [T|Toks1], am_tok(Rest, T, Toks1)
    ;   am_symbol(C)
    ->  T = [C], Toks = [T|Toks1], am_tok(Cs, T, Toks1)
    ;   am_letter(C)
    ->  am_word_run(Cs, Ls, Rest),
        T = [C|Ls], Toks = [T|Toks1], am_tok(Rest, T, Toks1)
    ;   T = [C], Toks = [T|Toks1], am_tok(Cs, T, Toks1)
    ).

am_number_run([C|Cs], [C|Ds], Rest) :- am_digit(C), !, am_number_run(Cs, Ds, Rest).
am_number_run([0'., D|Cs], [0'., D|Ds], Rest) :- am_digit(D), !, am_number_run(Cs, Ds, Rest).
am_number_run(Cs, [], Cs).

am_word_run([C|Cs], [C|Ls], Rest) :- am_letter(C), !, am_word_run(Cs, Ls, Rest).
am_word_run([0'-, L|Cs], [0'-, L|Ls], Rest) :- am_letter(L), !, am_word_run(Cs, Ls, Rest).
am_word_run(Cs, [], Cs).

am_opens_operand(none).
am_opens_operand([C]) :- am_member(C, [0'+, 0'-, 0'*, 0'/, 0'^, 0'=, 0'(, 215, 247]).

am_symbol(C) :- am_member(C, [0'+, 0'-, 0'*, 0'/, 0'^, 0'=, 0'(, 0'), 215, 247]).
am_digit(C) :- C >= 0'0, C =< 0'9.
% A letter: a-z after lowering, or any non-ASCII code but the two signs.
am_letter(C) :- C >= 0'a, C =< 0'z.
am_letter(C) :- C > 127, C =\= 215, C =\= 247.
am_space(C) :- C =< 32.

% ------------------------------------------------ normalize_arithmetic

% am_normalize(+Tokens, -Text): the expression as a person writes it, or
% fails when the tokens are not arithmetic.
am_normalize(Toks, Text) :-
    am_norm(Toks, st([], 0, no, no, no, none, no), st(Out, Numbers, Op, Eq, _, Spoken, Last)),
    am_flush(Spoken, Out, Numbers, Last, Out1, Numbers1, _),
    Numbers1 >= 2,
    ( Op == yes ; Eq == yes ), !,
    am_reverse(Out1, Ordered),
    am_join(Ordered, Text),
    am_calc_tokens(Text, Ts),
    am_parses(Ts).

% st(OutReversed, Numbers, HasOperator, HasEquals, PrevDivOrMul, Spoken, OperandLast)
am_norm([], S, S).
am_norm([T|Ts], st(O0, N0, Op0, Eq0, DM0, Sp0, L0), S) :-
    am_classify(T, DM0, Class),
    (   Class = word(_) -> O1 = O0, N1 = N0, Sp1 = Sp0, L1 = L0
    ;   am_flush(Sp0, O0, N0, L0, O1, N1, L1), Sp1 = none
    ),
    am_step(Class, st(O1, N1, Op0, Eq0, DM0, Sp1, L1), S1),
    am_norm(Ts, S1, S).

am_flush(none, O, N, L, O, N, L).
am_flush(sp(Total, Group, _, _), O, N, no, [Cs|O], N1, yes) :-
    V is Total + Group, number_codes(V, Cs), N1 is N + 1.

am_step(word(V), st(O, N, Op, Eq, _, Sp0, L), st(O, N, Op, Eq, no, Sp, L)) :-
    ( Sp0 == none -> Sp1 = sp(0, 0, none, none) ; Sp1 = Sp0 ),
    am_spoken_add(Sp1, V, Sp).
am_step(numeral(Cs), st(O, N, Op, Eq, _, Sp, no), st([Cs|O], N1, Op, Eq, no, Sp, yes)) :-
    N1 is N + 1.
am_step(open, st(O, N, Op, Eq, _, Sp, no), st([[0'(]|O], N, Op, Eq, no, Sp, no)).
am_step(close, st(O, N, Op, Eq, _, Sp, _), st([[0')]|O], N, Op, Eq, no, Sp, yes)).
am_step(op(C), st(O, N, _, Eq, _, Sp, _), st([[C]|O], N, yes, Eq, DM, Sp, no)) :-
    ( ( C =:= 0'/ ; C =:= 0'* ) -> DM = yes ; DM = no ).
am_step(equals, st(O, N, Op, _, _, Sp, _), st([[0'=]|O], N, Op, yes, no, Sp, no)).
am_step(filler, st(O, N, Op, Eq, _, Sp, L), st(O, N, Op, Eq, no, Sp, L)).

am_classify(T, DM, Class) :-
    (   am_numeral(T) -> Class = numeral(T)
    ;   am_number_value(T, V) -> Class = word(V)
    ;   T == [0'(] -> Class = open
    ;   T == [0')] -> Class = close
    ;   atom_codes(A, T), am_word_class(A, DM, Class)
    ).

am_word_class('+', _, op(0'+)).
am_word_class(plus, _, op(0'+)).
am_word_class(add, _, op(0'+)).
am_word_class('-', _, op(0'-)).
am_word_class(minus, _, op(0'-)).
am_word_class(less, _, op(0'-)).
am_word_class(subtract, _, op(0'-)).
am_word_class('*', _, op(0'*)).
am_word_class(times, _, op(0'*)).
am_word_class(multiplied, _, op(0'*)).
am_word_class('/', _, op(0'/)).
am_word_class(divided, _, op(0'/)).
am_word_class(over, _, op(0'/)).
am_word_class('^', _, op(0'^)).
am_word_class(by, yes, filler).
am_word_class(W, _, equals) :- am_member(W, ['=', equals, equal, is, are, makes, make, gives, yields]).
am_word_class(W, _, op(0'*)) :- atom_codes(W, [215]).
am_word_class(W, _, op(0'/)) :- atom_codes(W, [247]).

% "2", "2.5", "-3".
am_numeral(Cs) :-
    ( Cs = [0'-|Body] -> true ; Body = Cs ),
    am_digits(Body, Rest), Rest \== Body,
    (   Rest == [] -> true
    ;   Rest = [0'.|Frac], am_digits(Frac, []), Frac \== []
    ).

am_digits([C|Cs], Rest) :- am_digit(C), !, am_digits(Cs, Rest).
am_digits(Cs, Cs).

% lexicon::numbers::parse_number_value: one word, or two joined by a hyphen
% (added, as the Rust adds them).
am_number_value(Cs, V) :-
    (   am_split_once('-', Cs, A, B)
    ->  \+ am_has(0'-, B),
        atom_codes(Aa, A), atom_codes(Ba, B),
        am_number_word(Aa, Va), am_number_word(Ba, Vb), V is Va + Vb
    ;   atom_codes(W, Cs), am_number_word(W, V)
    ).

am_number_word(zero, 0).  am_number_word(one, 1).  am_number_word(two, 2).
am_number_word(three, 3). am_number_word(four, 4). am_number_word(five, 5).
am_number_word(six, 6).   am_number_word(seven, 7). am_number_word(eight, 8).
am_number_word(nine, 9).  am_number_word(ten, 10). am_number_word(eleven, 11).
am_number_word(twelve, 12). am_number_word(thirteen, 13). am_number_word(fourteen, 14).
am_number_word(fifteen, 15). am_number_word(sixteen, 16). am_number_word(seventeen, 17).
am_number_word(eighteen, 18). am_number_word(nineteen, 19). am_number_word(twenty, 20).
am_number_word(thirty, 30). am_number_word(forty, 40). am_number_word(fifty, 50).
am_number_word(sixty, 60). am_number_word(seventy, 70). am_number_word(eighty, 80).
am_number_word(ninety, 90). am_number_word(hundred, 100). am_number_word(thousand, 1000).
am_number_word(million, 1000000). am_number_word(billion, 1000000000).
am_number_word(trillion, 1000000000000).

% arith_lang::Spoken::add — a run of number words read as one number.
% sp(Total, Group, Last, LastScale); none for "not yet".
am_spoken_add(sp(T, G, Last, Sc), 100, sp(T, G1, 100, Sc)) :- !,
    G >= 1, G =< 99, Last \== none, Last < 100,
    G1 is G * 100.
am_spoken_add(sp(T, G, _, Sc), V, sp(T1, 0, V, V)) :- V >= 1000, !,
    G =\= 0, ( Sc == none -> true ; V < Sc ),
    am_is(G * V, GV), am_is(T + GV, T1).
am_spoken_add(sp(T, G, Last, Sc), V, sp(T, G1, V, Sc)) :-
    (   Last == none -> G1 = V
    ;   Last >= 20, Last =< 90, Last mod 10 =:= 0, V >= 1, V =< 9 -> G1 is G + V
    ;   Last >= 100, V >= 1, V =< 99 -> G1 is G + V
    ).

% Spaces around operators, none just inside brackets.
am_join([], []).
am_join([T|Ts], Text) :- am_join_(Ts, T, Text).
am_join_([], Acc, Acc).
am_join_([T|Ts], Acc, Text) :-
    (   ( am_last(Acc, 0'() ; T == [0')] ) -> am_append(Acc, T, Acc1)
    ;   am_append(Acc, [0' |T], Acc1)
    ),
    am_join_(Ts, Acc1, Text).

% ------------------------------------------------- calc's grammar

% calc::parser::tokenize, for the text built above (no names occur).
am_calc_tokens([], []).
am_calc_tokens([C|Cs], Ts) :-
    (   am_space(C) -> am_calc_tokens(Cs, Ts)
    ;   ( am_digit(C) ; C =:= 0'. )
    ->  am_calc_number([C|Cs], Ds, Rest),
        am_decimal(Ds, R), Ts = [num(R)|Ts1], am_calc_tokens(Rest, Ts1)
    ;   am_member(C, [0'+, 0'-, 0'*, 0'/, 0'^, 0'(, 0'), 0'=])
    ->  Ts = [C|Ts1], am_calc_tokens(Cs, Ts1)
    ).

am_calc_number([C|Cs], [C|Ds], Rest) :- ( am_digit(C) ; C =:= 0'. ), !, am_calc_number(Cs, Ds, Rest).
am_calc_number(Cs, [], Cs).

% "2.50" -> r(5, 2); "007" -> r(7, 1).
am_decimal(Cs, R) :-
    (   am_split_once('.', Cs, W, F)
    ->  W \== [], F \== [], \+ am_has(0'., F)
    ;   W = Cs, F = []
    ),
    am_append(W, F, Ds), am_digits(Ds, []),
    am_codes_value(Ds, 0, N),
    am_length(F, K), am_is(10 ^ K, D),
    am_rational(N, D, R).

am_codes_value([], V, V).
am_codes_value([C|Cs], V0, V) :-
    am_is(V0 * 10, V10), am_is(V10 + (C - 0'0), V1), am_codes_value(Cs, V1, V).

am_parses(Ts) :-
    (   am_split_at_eq(Ts, Ls, Rs) -> am_parse_all(Ls, _), am_parse_all(Rs, _)
    ;   am_parse_all(Ts, _)
    ).

% At the first '='; parse_equation then demands each side whole.
am_split_at_eq(Ts, Ls, Rs) :- am_append(Ls, [0'=|Rs], Ts), \+ am_member(0'=, Ls), !.

am_parse_all(Ts, E) :- Ts \== [], am_p_add(Ts, E, []).

am_p_add(Ts0, E, Ts) :- am_p_mul(Ts0, L, Ts1), am_p_add_rest(Ts1, L, E, Ts).
am_p_add_rest([C|Ts0], L, E, Ts) :- C == 0'+, !, am_p_mul(Ts0, R, Ts1), am_p_add_rest(Ts1, add(L, R), E, Ts).
am_p_add_rest([C|Ts0], L, E, Ts) :- C == 0'-, !, am_p_mul(Ts0, R, Ts1), am_p_add_rest(Ts1, sub(L, R), E, Ts).
am_p_add_rest(Ts, E, E, Ts).

am_p_mul(Ts0, E, Ts) :- am_p_unary(Ts0, L, Ts1), am_p_mul_rest(Ts1, L, E, Ts).
am_p_mul_rest([C|Ts0], L, E, Ts) :- C == 0'*, !, am_p_unary(Ts0, R, Ts1), am_p_mul_rest(Ts1, mul(L, R), E, Ts).
am_p_mul_rest([C|Ts0], L, E, Ts) :- C == 0'/, !, am_p_unary(Ts0, R, Ts1), am_p_mul_rest(Ts1, div(L, R), E, Ts).
am_p_mul_rest([T|Ts0], L, E, Ts) :- ( T = num(_) ; T == 0'( ), !,
    am_p_unary([T|Ts0], R, Ts1), am_p_mul_rest(Ts1, mul(L, R), E, Ts).
am_p_mul_rest(Ts, E, E, Ts).

am_p_unary([C|Ts0], E, Ts) :- C == 0'-, !, am_p_unary(Ts0, X, Ts), E = neg(X).
am_p_unary([C|Ts0], E, Ts) :- C == 0'+, !, am_p_unary(Ts0, E, Ts).
am_p_unary(Ts0, E, Ts) :- am_p_power(Ts0, E, Ts).

% Right associative: the exponent is a unary.
am_p_power(Ts0, E, Ts) :-
    am_p_atom(Ts0, B, Ts1),
    (   Ts1 = [C|Ts2], C == 0'^ -> am_p_unary(Ts2, X, Ts), E = pow(B, X)
    ;   E = B, Ts = Ts1
    ).

am_p_atom([num(R)|Ts], num(R), Ts) :- !.
am_p_atom([C|Ts0], E, Ts) :- C == 0'(, am_p_add(Ts0, E, [C2|Ts]), C2 == 0').

% ------------------------------------------------- exact evaluation

% calc::divides_by_zero: a division by something worth zero, or zero to a
% negative power, anywhere (a division is b ^ -1 in the Rust's tree).
am_divides_by_zero(div(A, B)) :- ( am_worth(B, Z), Z = r(0, _) ; am_divides_by_zero(A) ; am_divides_by_zero(B) ), !.
am_divides_by_zero(pow(B, X)) :-
    (   am_worth(B, r(0, _)), am_worth(X, r(N, _)), N < 0
    ;   am_divides_by_zero(B)
    ;   am_divides_by_zero(X)
    ), !.
am_divides_by_zero(add(A, B)) :- ( am_divides_by_zero(A) ; am_divides_by_zero(B) ), !.
am_divides_by_zero(sub(A, B)) :- ( am_divides_by_zero(A) ; am_divides_by_zero(B) ), !.
am_divides_by_zero(mul(A, B)) :- ( am_divides_by_zero(A) ; am_divides_by_zero(B) ), !.
am_divides_by_zero(neg(A)) :- am_divides_by_zero(A).

% The value of a subtree when it has one (no overflow, no division by zero).
am_worth(E, V) :- catch(am_eval(E, V), _, fail).

% am_eval(+E, -r(N, D)): throws am_too_large past 64 bits; fails on a power
% that is not a whole number (not ported) or a division by zero.
am_eval(num(R), R).
am_eval(neg(A), r(N, D)) :- am_eval(A, r(N0, D)), am_is(-N0, N).
am_eval(add(A, B), R) :- am_eval(A, X), am_eval(B, Y), am_r_add(X, Y, R).
am_eval(sub(A, B), R) :- am_eval(A, X), am_eval(B, r(N, D)), am_is(-N, N1), am_r_add(X, r(N1, D), R).
am_eval(mul(A, B), R) :- am_eval(A, X), am_eval(B, Y), am_r_mul(X, Y, R).
am_eval(div(A, B), R) :- am_eval(A, X), am_eval(B, r(N, D)), N =\= 0,
    ( N > 0 -> Inv = r(D, N) ; am_is(-D, D1), am_is(-N, N1), Inv = r(D1, N1) ),
    am_r_mul(X, Inv, R).
am_eval(pow(A, B), R) :- am_eval(A, X), am_eval(B, r(E, 1)), am_r_pow(X, E, R).

% One checked step per operation, as calc::exact does: on Scryer a sum of
% two products could fit where a product alone did not.
am_r_add(r(N1, D1), r(N2, D2), R) :-
    am_is(N1 * D2, A), am_is(N2 * D1, B),
    am_is(A + B, N), am_is(D1 * D2, D), am_rational(N, D, R).
am_r_mul(r(N1, D1), r(N2, D2), R) :-
    am_is(N1 * N2, N), am_is(D1 * D2, D), am_rational(N, D, R).

am_r_pow(_, 0, r(1, 1)) :- !.
am_r_pow(r(0, _), E, r(0, 1)) :- E > 0, !.
am_r_pow(r(N, 1), E, r(V, 1)) :- abs(N) =:= 1, !,
    ( N =:= 1 -> V = 1 ; E mod 2 =:= 0 -> V = 1 ; V = -1 ).
am_r_pow(r(N, D), E, R) :-
    E < 0, !, N =\= 0,
    E1 is -E,
    ( N > 0 -> B = r(D, N) ; am_is(-D, D1), am_is(-N, N1), B = r(D1, N1) ),
    am_r_pow(B, E1, R).
am_r_pow(r(N, D), E, R) :-
    ( E > 64 -> throw(am_too_large) ; true ),
    am_ipow(N, E, PN), am_ipow(D, E, PD),
    am_rational(PN, PD, R).

am_ipow(_, 0, 1) :- !.
am_ipow(B, E, P) :- E1 is E - 1, am_ipow(B, E1, P1), am_is(P1 * B, P).

am_rational(N, D, r(N1, D1)) :-
    G0 is abs(N), am_gcd(G0, D, G0D),
    ( G0D =:= 0 -> G = 1 ; G = G0D ),
    N1 is N // G, D1 is D // G.

am_gcd(A, 0, A) :- !.
am_gcd(A, B, G) :- C is A mod B, am_gcd(B, C, G).

% Checked integer arithmetic: past 64 bits is too large on both systems.
am_is(Expr, V) :-
    catch(V is Expr, error(evaluation_error(_), _), throw(am_too_large)),
    (   V =< 9223372036854775807, V >= -9223372036854775807 -> true
    ;   throw(am_too_large)
    ).

% ------------------------------------------------- calc::fmt_num

am_format(r(N, 1), Cs) :- !, number_codes(N, Cs).
am_format(r(N, D), Cs) :-
    A is abs(N),
    I0 is A // D, Rm is A mod D,
    am_is(Rm * 1000000, S),
    F0 is S // D, R2 is S mod D,
    am_is(R2 * 2, TwiceR),
    (   TwiceR > D -> F1 is F0 + 1
    ;   TwiceR =:= D, F0 mod 2 =:= 1 -> F1 is F0 + 1
    ;   F1 = F0
    ),
    ( F1 =:= 1000000 -> I is I0 + 1, F = 0 ; I = I0, F = F1 ),
    number_codes(I, Ic),
    (   F =:= 0 -> Body = Ic
    ;   F6 is F + 1000000, number_codes(F6, [_|Fc]),
        am_trim_zeros(Fc, Ft),
        am_append(Ic, [0'.|Ft], Body)
    ),
    (   N < 0, ( I =\= 0 ; F =\= 0 ) -> Cs = [0'-|Body] ; Cs = Body ).

am_trim_zeros(Cs, T) :- am_reverse(Cs, R), am_drop_zeros(R, R1), am_reverse(R1, T).
am_drop_zeros([0'0|Cs], R) :- !, am_drop_zeros(Cs, R).
am_drop_zeros(Cs, Cs).

% ------------------------------------------------- lists and text

am_prefix_codes(P, Cs, Rest) :- atom_codes(P, Pc), am_append(Pc, Rest, Cs).

am_split_once(Sep0, Cs, Before, After) :-
    ( atom(Sep0) -> atom_codes(Sep0, Sep) ; Sep = Sep0 ),
    am_append(Before, Tail, Cs), am_append(Sep, After, Tail), !.

am_has(C, Cs) :- am_member(C, Cs), !.

am_trim(Cs, T) :- am_trim_start(Cs, T0), am_reverse(T0, R), am_trim_start(R, R1), am_reverse(R1, T).
am_trim_start([C|Cs], T) :- am_space(C), !, am_trim_start(Cs, T).
am_trim_start(Cs, Cs).

% str::trim_end_matches over a set of codes.
am_trim_end(Cs, Set, T) :- am_reverse(Cs, R), am_drop_set(R, Set, R1), am_reverse(R1, T).
am_drop_set([C|Cs], Set, R) :- am_member(C, Set), !, am_drop_set(Cs, Set, R).
am_drop_set(Cs, _, Cs).

am_append_all([], []).
am_append_all([X|Xs], Cs) :-
    ( atom(X) -> atom_codes(X, Xc) ; Xc = X ),
    am_append_all(Xs, Rest), am_append(Xc, Rest, Cs).

am_append([], L, L).
am_append([X|Xs], L, [X|Ys]) :- am_append(Xs, L, Ys).

am_member(X, [X|_]).
am_member(X, [_|T]) :- am_member(X, T).

am_reverse(L, R) :- am_reverse_(L, [], R).
am_reverse_([], A, A).
am_reverse_([X|Xs], A, R) :- am_reverse_(Xs, [X|A], R).

am_last([X], X) :- !.
am_last([_|Xs], X) :- am_last(Xs, X).

am_length(L, N) :- am_length_(L, 0, N).
am_length_([], N, N).
am_length_([_|T], N0, N) :- N1 is N0 + 1, am_length_(T, N1, N).
