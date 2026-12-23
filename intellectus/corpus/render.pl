% Intellectus corpus: rendering and output. ISO Prolog only, so the corpus
% builds byte-identically on Scryer Prolog and ada-prolog.
%
% A sentence is a list of tokens. A token is an atom (one or more words), a
% punctuation atom ('.', ',', '?', '!', ';', ':'), or a_n (the indefinite
% article, chosen by the next token). The first word of each sentence is
% capitalised; a token that begins with a quote capitalises its first letter.
%
% The corpus files are loaded as one text (build.sh concatenates them), and
% each discontiguous predicate is declared ONCE, here: Scryer drops the
% clauses read before a repeated declaration.

:- discontiguous(ic_ex/5).
:- discontiguous(ic_heldout_word/1).

ic_member(X, [X|_]).
ic_member(X, [_|T]) :- ic_member(X, T).

ic_memberchk(X, L) :- ic_member(X, L), !.

ic_append([], L, L).
ic_append([H|T], L, [H|R]) :- ic_append(T, L, R).

ic_append_all([], []).
ic_append_all([L|Ls], R) :- ic_append_all(Ls, R0), ic_append(L, R0, R).

ic_length([], 0).
ic_length([_|T], N) :- ic_length(T, N0), N is N0 + 1.

ic_punct('.').
ic_punct(',').
ic_punct('?').
ic_punct('!').
ic_punct(';').
ic_punct(':').

ic_ends_sentence('.').
ic_ends_sentence('?').
ic_ends_sentence('!').

ic_vowel(a). ic_vowel(e). ic_vowel(i). ic_vowel(o). ic_vowel(u).
ic_vowel('A'). ic_vowel('E'). ic_vowel('I'). ic_vowel('O'). ic_vowel('U').

% Resolve a_n by the first letter of the token after it.
ic_articles([], []).
ic_articles([a_n, Next|T], [Art|R]) :- !,
    atom_chars(Next, [C|_]),
    ( ic_vowel(C) -> Art = an ; Art = a ),
    ic_articles([Next|T], R).
ic_articles([X|T], [X|R]) :- ic_articles(T, R).

ic_upper_char(C, U) :-
    char_code(C, K),
    ( K >= 0'a, K =< 0'z -> K2 is K - 32, char_code(U, K2) ; U = C ).

ic_capitalise([], []).
ic_capitalise(['\''|T], ['\''|R]) :- !, ic_capitalise(T, R).
ic_capitalise([C|T], [U|T]) :- ic_upper_char(C, U).

% ic_render(+Tokens, -Atom)
ic_render(Tokens, Atom) :-
    ic_articles(Tokens, Ts),
    ic_render_(Ts, true, true, Chars),
    atom_chars(Atom, Chars).

ic_render_([], _, _, []).
% A quotation: q_open and q_close stand for the marks, attached to the text
% they enclose ("The passage says: "Ana left."").
ic_render_([q_open|Ts], First, _, Out) :- !,
    ( First == true -> Out = ['"'|Rest] ; Out = [' ', '"'|Rest] ),
    ic_render_(Ts, true, true, Rest).
ic_render_([q_close|Ts], _, Cap, ['"'|Rest]) :- !,
    ic_render_(Ts, false, Cap, Rest).
ic_render_([T|Ts], First, Cap, Out) :-
    atom_chars(T, Cs),
    (   ic_punct(T)
    ->  ic_append(Cs, Rest, Out),
        ( ic_ends_sentence(T) -> Cap2 = true ; Cap2 = false ),
        ic_render_(Ts, false, Cap2, Rest)
    ;   ( Cap == true -> ic_capitalise(Cs, Ws) ; Ws = Cs ),
        ( First == true -> Out = Mid ; Out = [' '|Mid] ),
        ic_append(Ws, Rest, Mid),
        ic_render_(Ts, false, false, Rest)
    ).

% Several sentences, each a token list, into one atom.
ic_render_all(Sentences, Atom) :-
    ic_append_all(Sentences, Tokens),
    ic_render(Tokens, Atom).

ic_write_field(A) :- atom_chars(A, Cs), ic_write_chars(Cs).
ic_write_chars([]).
ic_write_chars([C|Cs]) :- put_char(C), ic_write_chars(Cs).
