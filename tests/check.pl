% The case runner: every expect(Goal, Result) must hold, where Goal is
% called with one more argument and Result is some(Value) or none.
% Portable ISO Prolog: runs the same on Scryer Prolog and ada-prolog.

check :-
    findall(G-E, expect(G, E), Cases),
    check_cases(Cases, 0, 0, Failed),
    check_length(Cases, 0, N),
    Passed is N - Failed,
    write(passed(Passed)), write(' '), write(failed(Failed)), nl.

check_cases([], _, F, F).
check_cases([G-E|Cs], I, F0, F) :-
    (   catch(call(G, X), Error, (X = error(Error)))
    ->  ( nonvar(X), X = error(Err) -> R = error(Err) ; R = some(X) )
    ;   R = none
    ),
    (   R == E
    ->  F1 = F0
    ;   F1 is F0 + 1,
        ( F0 < 25 -> write('MISMATCH '), writeq(G), write(' => '), writeq(R),
                     write(' expected '), writeq(E), nl
        ; true )
    ),
    I1 is I + 1,
    check_cases(Cs, I1, F1, F).

check_length([], N, N).
check_length([_|T], N0, N) :- N1 is N0 + 1, check_length(T, N1, N).
