% Grammatica: a word's tag with no context, as the engine's
% Lexicon::get_type_dynamic gives it (lexicon/mod.rs): a possessive is a
% determiner; a listed word takes its first (primary) type; otherwise the
% word-form rules, in the engine's order: a plural noun or a noun by its
% suffix (nouns/rules.rs detect_noun_form), a verb form of a listed verb
% (verbs/rules.rs detect_verb_form), a comparative adjective
% (adjectives::detect_adjective_inflection), an -ly adverb
% (adverbs::detect_ly_adverb), a number (numbers/cardinal.rs is_number), a
% hyphenated compound (an adjective), else unknown.
%
% gm_type(+Word, -Tag)        Tag: det, n, npl, pn, vb, vp, vs, vd, ving,
%                             adj, adv, num, unk, ... (gm_lexicon.pl's codes)
% gm_has(+Word, +Tag)         the lexicon lists Word with Tag.
%
% Requires gm_lexicon.pl and gm_tables.pl (generated from the engine).
% Lengths are in characters where the engine counts bytes; the two differ
% only for words with non-ASCII letters.
% Portable ISO Prolog.

gm_type(W, T) :- gm_possessive(W), !, T = det.
gm_type(W, T) :- gm_word(W, [T|_]), !.
gm_type(W, T) :- gm_noun_form(W, T), !.
gm_type(W, T) :- gm_verb_form(W, T), !.
gm_type(W, adj) :- gm_adjective_inflection(W), !.
gm_type(W, adv) :- gm_ly_adverb(W), !.
gm_type(W, num) :- gm_number(W), !.
gm_type(W, adj) :- gm_hyphen_compound(W), !.
gm_type(_, unk).

gm_has(W, T) :- gm_word(W, Ts), gm_memberchk(T, Ts).

gm_memberchk(X, [Y|Ys]) :- ( X == Y -> true ; gm_memberchk(X, Ys) ).

% --- text helpers -------------------------------------------------------

% gm_ends(+W, +Suffix, -Stem): W is Stem followed by Suffix.
gm_ends(W, Suf, Stem) :-
    atom_length(W, L), atom_length(Suf, LS), L >= LS,
    B is L - LS, sub_atom(W, B, LS, 0, Suf), sub_atom(W, 0, B, _, Stem).

gm_ends(W, Suf) :- gm_ends(W, Suf, _).

gm_cat(A, B, C) :- atom_concat(A, B, C).

% The last two characters are the same ("runn", "stopp").
gm_doubled(S) :-
    atom_length(S, L), L > 1, L1 is L - 1, L2 is L - 2,
    sub_atom(S, L1, 1, 0, C), sub_atom(S, L2, 1, _, C).

gm_drop_last(S, T) :- atom_length(S, L), L1 is L - 1, sub_atom(S, 0, L1, _, T).

% --- possessive ----------------------------------------------------------

% "king's", "women\u2019s": a stem of two or more before the clitic.
gm_possessive(W) :-
    (   gm_ends(W, '\'s', S) -> true
    ;   atom_codes(Rs, [0x2019, 0's]), gm_ends(W, Rs, S)
    ),
    atom_length(S, L), L >= 2.

% --- nouns (nouns/rules.rs detect_noun_form) -------------------------------

gm_noun_form(W, _) :- ( gm_has(W, n) ; gm_has(W, npl) ), !, fail.
gm_noun_form(W, npl) :- gm_table(irregular_plural, [W, Sg]), gm_has(Sg, n), !.
gm_noun_form(W, npl) :-
    gm_plural_candidates(W, Cands),
    gm_member(Sg, Cands),
    \+ gm_table(no_regular_plural, [Sg]),
    \+ gm_table(no_s_plural, [Sg]),
    \+ gm_table(double_plural_stem, [Sg]),
    ( gm_has(Sg, n) -> true ; gm_suffix_noun(Sg) ), !.
gm_noun_form(W, n) :-
    gm_table(noun_suffix, [Suf]), gm_ends(W, Suf),
    atom_length(W, L), atom_length(Suf, LS), L > LS + 1, !.

gm_member(X, [X|_]).
gm_member(X, [_|Ys]) :- gm_member(X, Ys).

% The strip of strip_plural_suffix, then for an -es word the bare -s strip.
gm_plural_candidates(W, Cs) :-
    ( gm_strip_plural(W, S) -> C1 = [S] ; C1 = [] ),
    (   gm_ends(W, es), atom_length(W, L), L > 2
    ->  gm_drop_last(W, S2), gm_app(C1, [S2], Cs)
    ;   Cs = C1
    ).

gm_app([], Ys, Ys).
gm_app([X|Xs], Ys, [X|Zs]) :- gm_app(Xs, Ys, Zs).

gm_strip_plural(W, S) :- gm_ends(W, ies, St), atom_length(W, L), L > 3, !, gm_cat(St, y, S).
gm_strip_plural(W, S) :- gm_ends(W, ves, St), atom_length(W, L), L > 3, !, gm_cat(St, f, S).
gm_strip_plural(W, S) :-
    gm_ends(W, es, St), atom_length(W, L), L > 2, !,
    ( gm_ends(St, s) -> gm_drop_last(W, S) ; S = St ).
gm_strip_plural(W, S) :- gm_ends(W, s, S), atom_length(W, L), L > 1.

% The candidate singular is a noun by a noun-forming suffix; -er, -or, -ar,
% -eur, -ier and -ing count only when it is not a verb ("offers").
gm_suffix_noun(Sg) :-
    atom_length(Sg, L), L > 3,
    gm_table(noun_suffix, [Suf]), gm_ends(Sg, Suf),
    atom_length(Suf, LS), L > LS + 1,
    (   gm_memberchk(Suf, [er, or, ar, eur, ier, ing])
    ->  \+ gm_verb_base_any(Sg)
    ;   true
    ), !.

gm_verb_base_any(W) :- ( gm_has(W, vb) ; gm_has(W, vp) ; gm_has(W, vs) ), !.

% --- verbs (verbs/rules.rs detect_verb_form) -------------------------------
% A listed verb type answers first (only reached for unlisted words by
% gm_type, but kept for other callers). The engine's verb cache returns a
% plural verb for any word it has seen before, whatever form was found;
% that is a bug there, not copied here.

gm_verb_form(W, vp) :- ( gm_has(W, vb) ; gm_has(W, vp) ), !.
gm_verb_form(W, vs) :- gm_has(W, vs), !.
gm_verb_form(W, vd) :- gm_has(W, vd), !.
gm_verb_form(W, ving) :- gm_has(W, ving), !.
gm_verb_form(W, ving) :-
    gm_ends(W, ing, St), atom_length(W, L), L > 3,
    (   gm_base(St)
    ;   gm_cat(St, e, E), gm_base(E)
    ;   gm_doubled(St), gm_drop_last(St, U), gm_base(U)
    ;   gm_ends(St, y, Sy), atom_length(St, LS), LS > 1, gm_cat(Sy, ie, Ie), gm_base(Ie)
    ), !.
gm_verb_form(W, vs) :-
    gm_ends(W, s, S1), atom_length(W, L), L > 1,
    (   gm_base(S1)
    ;   gm_ends(W, es, S2), L > 2, gm_base(S2)
    ;   gm_ends(W, ies, S3), L > 3, gm_cat(S3, y, Y), gm_base(Y)
    ), !.
gm_verb_form(W, vd) :-
    gm_ends(W, ed, St), atom_length(W, L), L > 2,
    \+ gm_invalid_ed_past(W),
    (   gm_base(St)
    ;   gm_cat(St, e, E), gm_base(E)
    ;   gm_doubled(St), gm_drop_last(St, U), gm_base(U)
    ;   gm_ends(St, i, Si), atom_length(St, LS), LS > 1, gm_cat(Si, y, Y), gm_base(Y)
    ), !.

gm_base(W) :- ( gm_has(W, vb) ; gm_has(W, vp) ), !.

% verbs/irregular.rs is_invalid_ed_past: "goed", "runned": a regular past
% built on an irregular verb whose recorded past differs. The candidates
% are tried in order; a dual-past verb (lie, wind) ends the test.
gm_invalid_ed_past(W) :-
    gm_ends(W, ed, St), atom_length(W, L), L >= 4,
    gm_cat(St, e, E),
    ( gm_doubled(St) -> gm_drop_last(St, D), C3 = [D] ; C3 = [] ),
    ( gm_ends(St, i, Si) -> gm_cat(Si, y, Y), C4 = [Y] ; C4 = [] ),
    gm_app([St, E|C3], C4, Cands),
    gm_invalid_by(Cands, W).

gm_invalid_by([B|Bs], W) :-
    (   gm_table(dual_past, [B]) -> fail
    ;   gm_table(irregular_verb, [B, _, Pasts]), \+ gm_recorded_past(Pasts, W) -> true
    ;   gm_invalid_by(Bs, W)
    ).

% "dared/durst": slash-separated alternatives, each trimmed.
gm_recorded_past(Pasts, W) :-
    atom_codes(Pasts, Cs), gm_split_slash(Cs, Parts),
    gm_member(P, Parts), gm_trim_codes(P, T), atom_codes(W, T), !.

gm_split_slash(Cs, [P|Ps]) :-
    gm_before_slash(Cs, P, Rest),
    ( Rest = [_|R] -> gm_split_slash(R, Ps) ; Ps = [] ).
gm_before_slash([], [], []).
gm_before_slash([0'/|Cs], [], [0'/|Cs]) :- !.
gm_before_slash([C|Cs], [C|P], R) :- gm_before_slash(Cs, P, R).

gm_trim_codes(Cs, T) :- gm_drop_white(Cs, C1), gm_reverse(C1, R1), gm_drop_white(R1, R2), gm_reverse(R2, T).
gm_drop_white([C|Cs], T) :- unicode_white_space(C), !, gm_drop_white(Cs, T).
gm_drop_white(Cs, Cs).

% --- adjectives and adverbs -------------------------------------------------

% "bigger", "happiest", "nicer": a listed adjective before -er or -est.
gm_adjective_inflection(W) :-
    ( gm_ends(W, est, B) -> true ; gm_ends(W, er, B) ),
    atom_length(B, L), L >= 2,
    gm_cat(B, e, E),
    ( L >= 3, gm_doubled(B) -> gm_drop_last(B, D), C3 = [D] ; C3 = [] ),
    ( gm_ends(B, i, Bi) -> gm_cat(Bi, y, Y), C4 = [Y] ; C4 = [] ),
    gm_app([B, E|C3], C4, Cands),
    gm_member(C, Cands), gm_has(C, adj), !.

% "happily", "basically", "gently", "fully": a listed adjective + -ly.
gm_ly_adverb(W) :-
    gm_ends(W, ly, St), atom_length(St, L), L >= 3,
    ( gm_ends(St, i, Si) -> gm_cat(Si, y, Y), C2 = [Y] ; C2 = [] ),
    ( gm_ends(W, ally, Al) -> C3 = [Al] ; C3 = [] ),
    (   ( gm_ends(W, bly) ; gm_ends(W, ply) ; gm_ends(W, tly) ; gm_ends(W, dly) )
    ->  gm_drop_last(W, Wy), gm_trim_end_l(Wy, Wl), gm_cat(Wl, le, Le), C4 = [Le]
    ;   C4 = []
    ),
    ( gm_ends(St, l) -> gm_cat(St, l, Sl), C5 = [Sl] ; C5 = [] ),
    gm_app(C2, C3, C23), gm_app(C23, C4, C234), gm_app(C234, C5, Cs),
    gm_member(C, [St|Cs]), gm_has(C, adj), !.

gm_trim_end_l(W, T) :- ( gm_ends(W, l, W1) -> gm_trim_end_l(W1, T) ; T = W ).

% --- numbers (numbers/cardinal.rs is_number) -------------------------------

gm_number(W) :- gm_number_word(W, _), \+ sub_atom(W, _, _, _, '-'), !.
gm_number(W) :-
    atom_codes(W, Cs), gm_split_hyphen(Cs, [A, B]),
    atom_codes(Aa, A), atom_codes(Ba, B),
    gm_number_value(Aa, _), gm_number_value(Ba, _), !.
gm_number(W) :- gm_digit_numeral(W), !.
gm_number(W) :- atom_length(W, L), L >= 3, gm_roman(W, _).

gm_number_value(W, V) :- gm_number_word(W, V), !.
gm_number_value(W, V) :-
    atom_codes(W, Cs), gm_split_hyphen(Cs, [A, B]),
    atom_codes(Aa, A), atom_codes(Ba, B),
    gm_number_value(Aa, X), gm_number_value(Ba, Y), V is X + Y.

gm_split_hyphen(Cs, [P|Ps]) :-
    gm_before_hyphen(Cs, P, Rest),
    ( Rest = [_|R] -> gm_split_hyphen(R, Ps) ; Ps = [] ).
gm_before_hyphen([], [], []).
gm_before_hyphen([0'-|Cs], [], [0'-|Cs]) :- !.
gm_before_hyphen([C|Cs], [C|P], R) :- gm_before_hyphen(Cs, P, R).

gm_number_word(zero, 0).      gm_number_word(one, 1).        gm_number_word(two, 2).
gm_number_word(three, 3).     gm_number_word(four, 4).       gm_number_word(five, 5).
gm_number_word(six, 6).       gm_number_word(seven, 7).      gm_number_word(eight, 8).
gm_number_word(nine, 9).      gm_number_word(ten, 10).       gm_number_word(eleven, 11).
gm_number_word(twelve, 12).   gm_number_word(thirteen, 13).  gm_number_word(fourteen, 14).
gm_number_word(fifteen, 15).  gm_number_word(sixteen, 16).   gm_number_word(seventeen, 17).
gm_number_word(eighteen, 18). gm_number_word(nineteen, 19).  gm_number_word(twenty, 20).
gm_number_word(thirty, 30).   gm_number_word(forty, 40).     gm_number_word(fifty, 50).
gm_number_word(sixty, 60).    gm_number_word(seventy, 70).   gm_number_word(eighty, 80).
gm_number_word(ninety, 90).   gm_number_word(hundred, 100).  gm_number_word(thousand, 1000).
gm_number_word(million, 1000000).  gm_number_word(billion, 1000000000).
gm_number_word(trillion, 1000000000000).

% "1820s", "21st", "3rd", "45%", "1,000", "2.5".
gm_digit_numeral(W) :-
    (   gm_ends(W, s, C0) -> true
    ;   gm_ends(W, st, C0) -> true
    ;   gm_ends(W, nd, C0) -> true
    ;   gm_ends(W, rd, C0) -> true
    ;   gm_ends(W, th, C0) -> true
    ;   C0 = W
    ),
    atom_codes(C0, Cs0), gm_reverse(Cs0, R0), gm_drop_percent(R0, R), gm_reverse(R, Cs),
    Cs = [_|_],
    gm_member(D, Cs), D >= 0'0, D =< 0'9, !,
    gm_all_numeral(Cs).
gm_drop_percent([0'%|Cs], T) :- !, gm_drop_percent(Cs, T).
gm_drop_percent(Cs, Cs).
gm_all_numeral([]).
gm_all_numeral([C|Cs]) :- ( C >= 0'0, C =< 0'9 ; C =:= 0', ; C =:= 0'. ), !, gm_all_numeral(Cs).

% A canonical Roman numeral (numbers/roman.rs): its value re-encodes to it.
gm_roman(W, V) :-
    atom_codes(W, Cs), gm_roman_values(Cs, Vs), Vs = [_|_],
    gm_roman_sum(Vs, 0, V), V >= 0,
    gm_to_roman(V, R), atom_codes(R, W1), W1 == Cs.
gm_roman_values([], []).
gm_roman_values([C|Cs], [V|Vs]) :- gm_roman_symbol(C, V), gm_roman_values(Cs, Vs).
gm_roman_symbol(0'i, 1).    gm_roman_symbol(0'v, 5).    gm_roman_symbol(0'x, 10).
gm_roman_symbol(0'l, 50).   gm_roman_symbol(0'c, 100).  gm_roman_symbol(0'd, 500).
gm_roman_symbol(0'm, 1000).
gm_roman_sum([], T, T).
gm_roman_sum([V], T0, T) :- !, T is T0 + V.
gm_roman_sum([V, W|Vs], T0, T) :-
    ( V < W -> T1 is T0 - V ; T1 is T0 + V ), gm_roman_sum([W|Vs], T1, T).
gm_to_roman(V, R) :- V >= 1, V =< 3999, gm_roman_digits(V, [1000-m, 900-cm, 500-d, 400-cd, 100-c, 90-xc, 50-l, 40-xl, 10-x, 9-ix, 5-v, 4-iv, 1-i], '', R).
gm_roman_digits(0, _, R, R) :- !.
gm_roman_digits(V, [N-S|Ps], A, R) :-
    (   V >= N -> V1 is V - N, gm_cat(A, S, A1), gm_roman_digits(V1, [N-S|Ps], A1, R)
    ;   gm_roman_digits(V, Ps, A, R)
    ).

% --- hyphenated compounds -------------------------------------------------

% "self-sufficient", "well-known": a hyphen, a letter, no final -s.
gm_hyphen_compound(W) :-
    sub_atom(W, _, _, _, '-'),
    atom_codes(W, Cs), gm_member(C, Cs), gm_letter(C), !,
    \+ gm_ends(W, s).

gm_letter(C) :- C >= 0'a, C =< 0'z, !.
gm_letter(C) :- C >= 0'A, C =< 0'Z, !.
gm_letter(C) :- C > 127, \+ unicode_white_space(C).
