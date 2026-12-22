% Lexicon Arithmetica, Eternity Edition: checked whole-number calculation
% in ISO Prolog, the port of crates/lexicon_arithmetica.
%
% The Rust works in i64 and says None when a step overflows. Prolog
% systems differ here: Scryer has unbounded integers, ada-prolog raises
% evaluation_error(int_overflow) past 64 bits. Each step below is checked
% against the i64 range explicitly, and an overflow error is turned into
% failure, so both systems give the Rust's answer.

arithmetica_i64_max(9223372036854775807).
arithmetica_i64_min(M) :- M is -9223372036854775807 - 1.

% arithmetica_eval(+Expr, -V): V is Expr if every result fits i64; Expr is
% a single operation on values already in range.
arithmetica_eval(Expr, V) :-
    catch(V is Expr, error(evaluation_error(int_overflow), _), fail),
    arithmetica_i64_max(Hi), arithmetica_i64_min(Lo),
    V >= Lo, V =< Hi.

% arithmetica_sale(+Counts, +Price, +Expense, -sale(Units, Gross, Net)):
% units sold, gross takings and net after expense. Fails on an empty or
% negative input, or when a step overflows.
arithmetica_sale(Counts, Price, Expense, sale(Units, Gross, Net)) :-
    Counts = [_|_],
    integer(Price), integer(Expense), Price >= 0, Expense >= 0,
    arithmetica_sum(Counts, 0, Units),
    arithmetica_eval(Units * Price, Gross),
    arithmetica_eval(Gross - Expense, Net).

arithmetica_sum([], S, S).
arithmetica_sum([N|Ns], S0, S) :-
    integer(N), N >= 0,
    arithmetica_eval(S0 + N, S1),
    arithmetica_sum(Ns, S1, S).

% arithmetica_scale(+Value, +Numerator, +Denominator, -Result): the exact
% Value * Numerator / Denominator; fails unless Denominator > 0, the
% division is exact and the result fits i64.
%
% The Rust multiplies in i128 first. Without 128 bits: with g the gcd of
% Numerator and Denominator, n = Numerator/g and d = Denominator/g share
% no factor, so d divides Value * n exactly when d divides Value, and the
% result is (Value / d) * n, which overflows only if the answer does.
arithmetica_scale(Value, Num, Den, Result) :-
    integer(Value), integer(Num), integer(Den), Den > 0,
    arithmetica_gcd(Num, Den, G),
    N is Num // G, D is Den // G,
    Value rem D =:= 0,
    Q is Value // D,
    arithmetica_eval(Q * N, Result).

% gcd(a, b) for b > 0; |a| need not be taken (rem keeps the sign of a,
% and the loop ends on b, which stays positive after the first step).
arithmetica_gcd(A, 0, G) :- !, G is abs(A).
arithmetica_gcd(A, B, G) :- R is A rem B, arithmetica_gcd(B, R, G).
