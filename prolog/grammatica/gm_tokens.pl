% Grammatica: the port of Encephalon's grammar engine (Lexicon Grammaticae)
% into Eternity. This file: how a sentence becomes words, exactly as the
% engine's validator prepares it (validator.rs prepare_sentence):
% lowercase, utils::split_words, utils::expand_contractions.
%
% gm_words(+Sentence, -Words): Sentence an atom; Words a list of atoms.
%
% Requires unicode.pl (Rust's to_lowercase and is_whitespace, generated).
% Portable ISO Prolog: runs on ada-prolog and Scryer.

gm_words(Sentence, Words) :-
    atom_codes(Sentence, Cs0),
    gm_lower_codes(Cs0, Cs),
    gm_split_codes(Cs, Stripped),
    gm_expand(Stripped, Words).

% utils::split_words on codes: the tokens, as atoms, case kept.
gm_split_codes(Cs, Tokens) :-
    gm_split_white(Cs, Chunks),
    gm_dash_split(Chunks, Pieces),
    gm_strip_all(Pieces, Tokens).

% lexicon/mod.rs caps_mask: per word of gm_words, 2 for an acronym (two or
% more letters, all capitals, in a sentence with a small letter), 1 for a
% capital first letter, else 0; a contraction's parts are 0.
gm_caps_mask(Sentence, Mask) :-
    atom_codes(Sentence, Cs),
    ( gm_member(C, Cs), gm_is_lower(C) -> AnyLower = yes ; AnyLower = no ),
    gm_split_codes(Cs, Tokens),
    gm_caps_tokens(Tokens, AnyLower, Mask).

gm_caps_tokens([], _, []).
gm_caps_tokens([T|Ts], AnyLower, Mask) :-
    atom_codes(T, Cs), gm_lower_codes(Cs, Ls), atom_codes(L, Ls),
    (   gm_contraction(L, Parts)
    ->  gm_zeros(Parts, Mask, Rest)
    ;   gm_letters(Cs, Letters),
        (   AnyLower == yes, Letters = [_, _|_], gm_all_upper(Letters) -> M = 2
        ;   Cs = [C0|_], gm_is_upper(C0) -> M = 1
        ;   M = 0
        ),
        Mask = [M|Rest]
    ),
    gm_caps_tokens(Ts, AnyLower, Rest).

gm_zeros([], R, R).
gm_zeros([_|Xs], [0|Ms], R) :- gm_zeros(Xs, Ms, R).

gm_letters([], []).
gm_letters([C|Cs], Ls) :- ( gm_is_alpha(C) -> Ls = [C|Ls1] ; Ls = Ls1 ), gm_letters(Cs, Ls1).
gm_all_upper([]).
gm_all_upper([C|Cs]) :- gm_is_upper(C), gm_all_upper(Cs).

% Letter case: a capital has a lowercase mapping (Rust's table, unicode.pl);
% a small letter is a letter without one. Beyond ASCII, letters are the
% characters with a mapping either way, or above U+00BF that are not white.
gm_is_upper(C) :- unicode_lower(C, L), L \== [C], !.
gm_is_lower(C) :- C >= 0'a, C =< 0'z, !.
gm_is_lower(C) :- C > 0xBF, \+ gm_is_upper(C), gm_is_alpha(C).
gm_is_alpha(C) :- C >= 0'a, C =< 0'z, !.
gm_is_alpha(C) :- C >= 0'A, C =< 0'Z, !.
gm_is_alpha(C) :- C > 0xBF, \+ unicode_white_space(C), \+ gm_nonletter(C).
% General punctuation, symbols and marks above U+00BF that are not letters.
gm_nonletter(C) :- C >= 0x2000, C =< 0x2BFF.
gm_nonletter(C) :- C =:= 0xD7 ; C =:= 0xF7.

% str::to_lowercase, per character.
gm_lower_codes([], []).
gm_lower_codes([C|Cs], Out) :-
    (   unicode_lower(C, L) -> gm_append_codes(L, Rest, Out)
    ;   Out = [C|Rest]
    ),
    gm_lower_codes(Cs, Rest).

gm_append_codes([], Ys, Ys).
gm_append_codes([X|Xs], Ys, [X|Zs]) :- gm_append_codes(Xs, Ys, Zs).

% str::split_whitespace: runs of non-white characters.
gm_split_white(Cs, Chunks) :- gm_skip_white(Cs, Rest), gm_chunks(Rest, Chunks).
gm_skip_white([C|Cs], Rest) :- unicode_white_space(C), !, gm_skip_white(Cs, Rest).
gm_skip_white(Cs, Cs).
gm_chunks([], []) :- !.
gm_chunks(Cs, [Chunk|Chunks]) :-
    gm_take_word(Cs, Chunk, Rest0), gm_skip_white(Rest0, Rest), gm_chunks(Rest, Chunks).
gm_take_word([C|Cs], [C|W], Rest) :- \+ unicode_white_space(C), !, gm_take_word(Cs, W, Rest).
gm_take_word(Cs, [], Cs).

% The dashes: em, en, hyphen-minus, figure dash.
gm_dash(0x2014).
gm_dash(0x2013).
gm_dash(0x2D).
gm_dash(0x2012).
% Only these split a glued token ("Army\u2014the").
gm_split_dash(0x2014).
gm_split_dash(0x2013).
gm_split_dash(0x2012).

gm_bare_dash([C|Cs]) :- gm_all_dashes([C|Cs]).
gm_all_dashes([]).
gm_all_dashes([C|Cs]) :- gm_dash(C), gm_all_dashes(Cs).

gm_dash_split([], []).
gm_dash_split([W|Ws], Out) :-
    (   gm_bare_dash(W) -> Out = [W|Rest]
    ;   gm_has_split_dash(W) -> gm_split_on_dashes(W, Ps), gm_append_codes(Ps, Rest, Out)
    ;   Out = [W|Rest]
    ),
    gm_dash_split(Ws, Rest).

gm_has_split_dash([C|Cs]) :- ( gm_split_dash(C) -> true ; gm_has_split_dash(Cs) ).

% Split on em/en/figure dashes, dropping empty pieces.
gm_split_on_dashes(W, Pieces) :- gm_pieces(W, [], Pieces).
gm_pieces([], Acc, Ps) :- gm_close_piece(Acc, [], Ps).
gm_pieces([C|Cs], Acc, Ps) :-
    (   gm_split_dash(C) -> gm_close_piece(Acc, Ps1, Ps), gm_pieces(Cs, [], Ps1)
    ;   gm_pieces(Cs, [C|Acc], Ps)
    ).
gm_close_piece([], Ps, Ps) :- !.
gm_close_piece(Acc, Ps, [P|Ps]) :- gm_reverse(Acc, P).

gm_reverse(Xs, Ys) :- gm_reverse(Xs, [], Ys).
gm_reverse([], Ys, Ys).
gm_reverse([X|Xs], A, Ys) :- gm_reverse(Xs, [X|A], Ys).

% Keep "'s" whole; otherwise trim , . ! ? ; : " ' ( ) from both ends; drop
% what is empty or a bare dash.
gm_strip_all([], []).
gm_strip_all([W|Ws], Out) :-
    (   W == [0'\', 0's] -> S = W
    ;   gm_trim_front(W, W1), gm_reverse(W1, R1), gm_trim_front(R1, R2), gm_reverse(R2, S)
    ),
    (   ( S == [] ; gm_bare_dash(S) ) -> Out = Rest
    ;   atom_codes(A, S), Out = [A|Rest]
    ),
    gm_strip_all(Ws, Rest).

gm_trim_front([C|Cs], Out) :- gm_trim_char(C), !, gm_trim_front(Cs, Out).
gm_trim_front(Cs, Cs).
gm_trim_char(0',).
gm_trim_char(0'.).
gm_trim_char(0'!).
gm_trim_char(0'?).
gm_trim_char(0';).
gm_trim_char(0':).
gm_trim_char(0'").
gm_trim_char(0'\').
gm_trim_char(0'().
gm_trim_char(0')).

% utils::expand_contractions: only the listed tokens expand.
gm_expand([], []).
gm_expand([W|Ws], Out) :-
    (   gm_contraction(W, Parts) -> gm_append_codes(Parts, Rest, Out)
    ;   Out = [W|Rest]
    ),
    gm_expand(Ws, Rest).

gm_contraction('isn\'t', [is, not]).
gm_contraction('aren\'t', [are, not]).
gm_contraction('wasn\'t', [was, not]).
gm_contraction('weren\'t', [were, not]).
gm_contraction('don\'t', [do, not]).
gm_contraction('doesn\'t', [does, not]).
gm_contraction('didn\'t', [did, not]).
gm_contraction('haven\'t', [have, not]).
gm_contraction('hasn\'t', [has, not]).
gm_contraction('hadn\'t', [had, not]).
gm_contraction('won\'t', [will, not]).
gm_contraction('wouldn\'t', [would, not]).
gm_contraction('can\'t', [can, not]).
gm_contraction(cannot, [can, not]).
gm_contraction('couldn\'t', [could, not]).
gm_contraction('shouldn\'t', [should, not]).
gm_contraction('mustn\'t', [must, not]).
gm_contraction('mightn\'t', [might, not]).
gm_contraction('needn\'t', [need, not]).
gm_contraction('shan\'t', [shall, not]).
gm_contraction('daren\'t', [dare, not]).
gm_contraction('ain\'t', [is, not]).
gm_contraction(wanna, [want, to]).
gm_contraction(gonna, [going, to]).
gm_contraction(gotta, [got, to]).
gm_contraction('i\'m', [i, am]).
gm_contraction('you\'re', [you, are]).
gm_contraction('we\'re', [we, are]).
gm_contraction('they\'re', [they, are]).
gm_contraction('who\'re', [who, are]).
gm_contraction('i\'ve', [i, have]).
gm_contraction('you\'ve', [you, have]).
gm_contraction('we\'ve', [we, have]).
gm_contraction('they\'ve', [they, have]).
gm_contraction('would\'ve', [would, have]).
gm_contraction('could\'ve', [could, have]).
gm_contraction('should\'ve', [should, have]).
gm_contraction('might\'ve', [might, have]).
gm_contraction('must\'ve', [must, have]).
gm_contraction('i\'ll', [i, will]).
gm_contraction('you\'ll', [you, will]).
gm_contraction('he\'ll', [he, will]).
gm_contraction('she\'ll', [she, will]).
gm_contraction('it\'ll', [it, will]).
gm_contraction('we\'ll', [we, will]).
gm_contraction('they\'ll', [they, will]).
gm_contraction('that\'ll', [that, will]).
gm_contraction('who\'ll', [who, will]).
gm_contraction('i\'d', [i, would]).
gm_contraction('you\'d', [you, would]).
gm_contraction('he\'d', [he, would]).
gm_contraction('she\'d', [she, would]).
gm_contraction('it\'d', [it, would]).
gm_contraction('we\'d', [we, would]).
gm_contraction('they\'d', [they, would]).
gm_contraction('he\'s', [he, is]).
gm_contraction('she\'s', [she, is]).
gm_contraction('it\'s', [it, is]).
gm_contraction('that\'s', [that, is]).
gm_contraction('who\'s', [who, is]).
gm_contraction('what\'s', [what, is]).
gm_contraction('there\'s', [there, is]).
gm_contraction('here\'s', [here, is]).
gm_contraction('let\'s', [let, us]).

% lexicon/mod.rs comma_mask: per word of gm_words, true when a comma (or a
% dash) follows it in the text; a contraction's last part carries it.
gm_comma_mask(Sentence, Mask) :-
    atom_codes(Sentence, Cs), gm_split_white(Cs, Raws),
    gm_comma_raws(Raws, [], RevMask), gm_reverse(RevMask, Mask).

% The mask is built reversed, so a bare dash can set the last entry.
gm_comma_raws([], M, M).
gm_comma_raws([Raw|Raws], M0, M) :-
    (   gm_bare_dash(Raw)
    ->  ( M0 = [_|Ms] -> M1 = [true|Ms] ; M1 = M0 )
    ;   ( gm_has_split_dash(Raw) -> gm_split_on_dashes(Raw, Pieces) ; Pieces = [Raw] ),
        gm_len(Pieces, NP),
        gm_reverse(Raw, RR), gm_trim_front(RR, RT),
        ( RT = [D|_], gm_split_dash(D) -> DashEnd = true ; DashEnd = false ),
        gm_comma_pieces(Pieces, 1, NP, DashEnd, M0, M1)
    ),
    gm_comma_raws(Raws, M1, M).

gm_comma_pieces([], _, _, _, M, M).
gm_comma_pieces([P|Ps], K, NP, DashEnd, M0, M) :-
    (   P == [0'\', 0's] -> Tok = P
    ;   gm_trim_front(P, P1), gm_reverse(P1, R1), gm_trim_front(R1, R2), gm_reverse(R2, Tok)
    ),
    (   ( Tok == [] ; gm_bare_dash(Tok) ) -> M1 = M0
    ;   gm_reverse(P, RP), gm_drop_closers(RP, RP1),
        (   ( RP1 = [0',|_] ; K < NP ; DashEnd == true ) -> C = true ; C = false ),
        gm_lower_codes(Tok, L), atom_codes(LA, L),
        (   gm_contraction(LA, Parts)
        ->  gm_comma_parts(Parts, C, M0, M1)
        ;   M1 = [C|M0]
        )
    ),
    K1 is K + 1,
    gm_comma_pieces(Ps, K1, NP, DashEnd, M1, M).

gm_drop_closers([C|Cs], T) :- gm_memberchk(C, [0'", 0'\', 0'), 0'], 0'}]), !, gm_drop_closers(Cs, T).
gm_drop_closers(Cs, Cs).

% The parts of a contraction: only the last carries the comma.
gm_comma_parts([_], C, M, [C|M]) :- !.
gm_comma_parts([_|Ps], C, M0, M) :- gm_comma_parts(Ps, C, [false|M0], M).

gm_len(L, N) :- gm_len(L, 0, N).
gm_len([], N, N).
gm_len([_|T], A, N) :- A1 is A + 1, gm_len(T, A1, N).
