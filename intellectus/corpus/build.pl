% Intellectus corpus: the driver. Streams every example as one line:
%
%   family TAB split TAB context TAB input TAB reading
%
% between the lines BEGIN and END. An example is held out when its wording
% is a held-out phrasing or any of its words is a held-out word (lexicon.pl).
% intellectus/build.sh checks the output and compares the two Prologs.

ic_split(train, Ctx, In, heldout) :-
    ( ic_member(T, Ctx) ; ic_member(T, In) ),
    ic_heldout_word(T), !.
ic_split(train, _, _, train) :- !.
ic_split(heldout, _, _, heldout).

ic_example(F, S, C, I, R) :-
    ic_ex(F, Ph, Ctx, In, Rd),
    ic_split(Ph, Ctx, In, S),
    ( Ctx = [] -> C = '' ; ic_render(Ctx, C) ),
    ic_render(In, I),
    ic_render(Rd, R).

build :-
    write('BEGIN'), nl,
    (   ic_example(F, S, C, I, R),
        ic_write_field(F), put_char('\t'),
        ic_write_field(S), put_char('\t'),
        ic_write_field(C), put_char('\t'),
        ic_write_field(I), put_char('\t'),
        ic_write_field(R), nl,
        fail
    ;   true
    ),
    write('END'), nl.
