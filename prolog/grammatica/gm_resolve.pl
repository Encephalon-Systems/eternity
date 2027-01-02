% Grammatica: a sentence's tags, as the engine's Lexicon::resolve_sentence
% gives them (lexicon/mod.rs), pass by pass in the engine's order. The
% passes change the tag list in place while they scan it, so a later
% position sees an earlier change; the loops here (gm_up/gm_down) keep
% that: each step reads and writes the list as it stands.
%
% gm_tags(+Sentence, -Words, -Tags)
%
% Requires gm_tokens.pl, gm_morph.pl, gm_context.pl and the generated
% tables. Portable ISO Prolog.

gm_tags(S, Ws, Ts) :-
    gm_words(S, Ws),
    gm_caps_mask(S, Caps),
    gm_comma_mask(S, Commas),
    gm_context_tags(Ws, none, T0),
    gm_len(Ws, N),
    R = r(Ws, m(Caps, Commas), N),
    gm_pass_caps(R, T0, T1),
    gm_passes(R, T1, Ts).

% The passes after the capitals, in the engine's order.
gm_passes(R, T0, T) :-
    R = r(_, _, N),
    gm_up(0, N, gm_p_irreg_pl(R), T0, T1),
    ( gm_p_who_past(R, T1, T2) -> true ; T2 = T1 ),
    N1 is N - 1, gm_up(1, N1, gm_p_nominal_adj(R), T2, T3),
    gm_up(1, N, gm_p_small_cardinal(R), T3, T4),
    gm_up(0, N1, gm_p_poss_det(R), T4, T5),
    gm_up(1, N, gm_p_her_obj(R), T5, T6),
    gm_up(0, N1, gm_p_this_det(R), T6, T7),
    gm_up(0, N1, gm_p_modal(R), T7, T8),
    gm_up(1, N, gm_p_rel_verb(R), T8, T9),
    gm_up(1, N, gm_p_particle(R), T9, T10),
    gm_up(0, N1, gm_p_one_det(R), T10, T11),
    gm_up(1, N, gm_p_one_noun(R), T11, T12),
    gm_up(2, N, gm_p_obj_adj(R), T12, T13),
    gm_up(0, N1, gm_p_one_of(R), T13, T14),
    gm_up(1, N1, gm_p_past_adj(R), T14, T15),
    gm_up(0, N1, gm_p_most(R), T15, T16),
    gm_up(0, N1, gm_p_month_num(R), T16, T17),
    gm_up(1, N, gm_p_in_may(R), T17, T18),
    gm_up(0, N1, gm_p_no(R), T18, T19),
    ( gm_p_first_noun(R, T19, T20) -> true ; T20 = T19 ),
    ( gm_p_first_name(R, T20, T21) -> true ; T21 = T20 ),
    gm_up(0, N1, gm_p_last_time(R), T21, T22),
    gm_up(1, N, gm_p_time_adverb(R), T22, T23),
    gm_up(1, N1, gm_p_do_ing(R), T23, T24),
    gm_up(1, N, gm_p_bare_object(R), T24, T25),
    gm_up(1, N, gm_p_better(R), T25, T26),
    gm_up(1, N, gm_p_gerund(R), T26, T27),
    ( gm_p_wh_final_prep(R, T27, T28) -> true ; T28 = T27 ),
    gm_up(1, N1, gm_p_embedded_wh(R), T28, T29),
    gm_up(3, N, gm_p_wh_pron_verb(R), T29, T30),
    ( gm_p_how_much(R, T30, T31) -> true ; T31 = T30 ),
    ( gm_p_wh_head(R, T31, T32) -> true ; T32 = T31 ),
    gm_up(0, N1, gm_p_more_adj(R), T32, T33),
    ( gm_p_at_first(R, T33, T34) -> true ; T34 = T33 ),
    ( gm_p_what_mean(R, T34, T35) -> true ; T35 = T34 ),
    ( gm_p_final_time_adverb(R, T35, T36) -> true ; T36 = T35 ),
    gm_up(0, N, gm_p_like_prep(R), T36, T37),
    N2 is N - 2, gm_up(0, N2, gm_p_that_sounds(R), T37, T38),
    gm_up(2, N, gm_p_pron_adv_verb(R), T38, T39),
    ( gm_p_be_final_past(R, T39, T40) -> true ; T40 = T39 ),
    ( gm_p_past_opener(R, T40, T41) -> true ; T41 = T40 ),
    ( gm_p_base_opener(R, T41, T42) -> true ; T42 = T41 ),
    gm_up(1, N, gm_p_article_noun(R), T42, T43),
    gm_up(1, N, gm_p_det_number(R), T43, T44),
    gm_up(0, N2, gm_p_animate_agree(R), T44, T45),
    gm_up(0, N2, gm_p_name_verb(R), T45, T46),
    N3 is N - 3, gm_up(0, N3, gm_p_animate_ing(R), T46, T47),
    gm_bounds(R, T47, B), gm_up(1, N, gm_p_reduced_past(R, B), T47, T48),
    gm_up(1, N, gm_p_linking_adj(R), T48, T49),
    gm_up(0, N1, gm_p_compass(R), T49, T50),
    gm_up(0, N1, gm_p_invariant(R), T50, T51),
    gm_up(1, N, gm_p_base_past(R), T51, T52),
    gm_up(1, N, gm_p_article_aux(R), T52, T53),
    ( gm_p_noun_conj_opener(R, T53, T54) -> true ; T54 = T53 ),
    ( gm_p_two_word(R, T54, T55) -> true ; T55 = T54 ),
    ( gm_p_noun_conj_final(R, T55, T56) -> true ; T56 = T55 ),
    ( gm_p_noun_final(R, T56, T57) -> true ; T57 = T56 ),
    gm_up(1, N, gm_p_for_prep(R), T57, T58),
    gm_up(1, N, gm_p_prep_object(R), T58, T59),
    gm_up(0, N, gm_p_to_verb(R), T59, T60),
    gm_up(0, N, gm_p_det_adj_run(R), T60, T61),
    gm_up(1, N, gm_p_adj_noun(R), T61, T62),
    gm_up(0, N1, gm_p_adv_prep(R), T62, T63),
    gm_up(0, N1, gm_p_base_prep(R), T63, T64),
    ( gm_p_x_of(R, T64, T65) -> true ; T65 = T64 ),
    gm_up(2, N, gm_p_aux_not(R), T65, T66),
    gm_up(1, N, gm_p_rel_pron(R), T66, T67),
    gm_up(1, N, gm_p_looks_like(R), T67, T68),
    gm_up(0, N1, gm_p_that_sounds2(R), T68, T69),
    gm_up(0, N, gm_p_demonstrative(R), T69, T70),
    gm_up(0, N, gm_p_that_det(R), T70, T71),
    gm_up(1, N, gm_p_all_that(R), T71, T72),
    gm_up(1, N, gm_p_that_conj(R), T72, T73),
    gm_up(1, N, gm_p_final_it(R), T73, T74),
    gm_up(0, N1, gm_p_quant_of(R), T74, T75),
    ( gm_p_quant_subject(R, T75, T76) -> true ; T76 = T75 ),
    gm_up(1, N1, gm_p_det_adj_of(R), T76, T77),
    gm_up(1, N, gm_p_licensed_noun(R), T77, T78),
    gm_up(1, N, gm_p_noun_noun(R), T78, T79),
    gm_up(1, N, gm_p_verb_s_object(R), T79, T80),
    gm_up(1, N, gm_p_be_ing(R), T80, T81),
    gm_up(0, N, gm_p_for_conj(R), T81, T82),
    gm_up(1, N1, gm_p_adj_past(R), T82, T83),
    gm_up(1, N, gm_p_det_verb_noun(R), T83, T84),
    gm_up(1, N1, gm_p_noun_adverb(R), T84, T85),
    gm_up(1, N, gm_p_subject_base_past(R), T85, T86),
    gm_up(1, N1, gm_p_participle_adj(R), T86, T87),
    gm_up(0, N1, gm_p_enough(R), T87, T88),
    ( gm_p_verbless(R, T88, T89) -> true ; T89 = T88 ),
    gm_up(0, N1, gm_p_do_verb(R), T89, T90),
    ( gm_p_do_question(R, T90, T91) -> true ; T91 = T90 ),
    ( gm_p_has_question(R, T91, T92) -> true ; T92 = T91 ),
    gm_up(0, N, gm_p_have_participle(R), T92, T93),
    gm_up(0, N, gm_p_do_not(R), T93, T94),
    gm_up(0, N, gm_p_number_run(R), T94, T95),
    gm_up(1, N, gm_p_name_name(R), T95, T96),
    gm_up(1, N1, gm_p_coord_verb(R), T96, T97),
    gm_up(3, N, gm_p_coord_plural(R), T97, T98),
    ( gm_p_comma_opener(R, T98, T99) -> true ; T99 = T98 ),
    gm_up(0, N2, gm_ph_do_not(R), T99, T100),
    gm_up(0, N, gm_ph_article_head(R), T100, T101),
    gm_up(2, N, gm_ph_subject_verb(R), T101, T102),
    ( gm_p_modal_opener(R, T102, T103) -> true ; T103 = T102 ),
    gm_up(0, N, gm_p_can(R), T103, T104),
    gm_up(1, N, gm_p_be_participle(R), T104, T105),
    gm_up(1, N1, gm_p_adj_verb_after_plural(R), T105, T106),
    T = T106.

gm_context_tags([], _, []).
gm_context_tags([W|Ws], P, [T|Ts]) :-
    ( Ws = [N|_] -> true ; N = none ),
    gm_type_in_context(W, P, N, T),
    gm_context_tags(Ws, W, Ts).

% --- list access ------------------------------------------------------------

gm_nth0(0, [X|_], X) :- !.
gm_nth0(I, [_|Xs], X) :- I > 0, I1 is I - 1, gm_nth0(I1, Xs, X).

gm_set(0, [_|Xs], Y, [Y|Xs]) :- !.
gm_set(I, [X|Xs], Y, [X|Zs]) :- I1 is I - 1, gm_set(I1, Xs, Y, Zs).

gm_w(r(Ws, _, _), I, W) :- gm_nth0(I, Ws, W).
gm_cap(r(_, m(Cs, _), _), I, C) :- gm_nth0(I, Cs, C).
% lexicon/mod.rs comma_after: a comma follows word I (the mask must fit).
gm_comma_after(r(_, m(_, Ms), N), I) :- gm_len(Ms, N), gm_nth0(I, Ms, true).

% gm_up(+From, +To, +Step, +T0, -T): Step(I, T0, T) for I = From .. To-1;
% a step that does not apply leaves the tags as they are.
gm_up(I, To, _, T, T) :- I >= To, !.
gm_up(I, To, G, T0, T) :-
    ( call(G, I, T0, T1) -> true ; T1 = T0 ),
    I1 is I + 1, gm_up(I1, To, G, T1, T).

% gm_down(+From, +Step, +T0, -T): I = From down to 0.
gm_down(I, _, T, T) :- I < 0, !.
gm_down(I, G, T0, T) :-
    ( call(G, I, T0, T1) -> true ; T1 = T0 ),
    I1 is I - 1, gm_down(I1, G, T1, T).

gm_at(T, I, X) :- gm_nth0(I, T, X).

% --- the capitalisation pass (CAPS_HINT) ---------------------------------------

gm_pass_caps(R, T0, T) :-
    R = r(_, m(Caps, _), N),
    (   gm_len(Caps, N), N > 0
    ->  gm_up(0, N, gm_caps_1(R), T0, T1),
        gm_up(1, N, gm_caps_2(R), T1, T2),
        ( gm_caps_3(R, T2, T3) -> true ; T3 = T2 ),
        gm_up(1, N, gm_caps_4(R), T3, T4),
        N2 is N - 2, gm_down(N2, gm_caps_5(R), T4, T5),
        ( gm_caps_6(R, T5, T6) -> true ; T6 = T5 ),
        gm_up(2, N, gm_caps_7(R), T6, T7),
        N3 is N - 3, gm_down(N3, gm_caps_8(R), T7, T)
    ;   T = T0
    ).

gm_content_tag(T) :- gm_memberchk(T, [n, npl, adj, vb, vs, vp, vd, ving, unk]).
gm_function_word(W) :-
    gm_memberchk(W, [the, a, an, and, or, but, of, in, on, at, to, for, with, by, from, as,
                     is, was, were, are, be, been, that, this, these, those, not, no,
                     do, does, did, has, have, had]).
gm_opening_adverb(R, 0, T) :- gm_at(T, 0, adv), gm_w(R, 0, W), \+ gm_has(W, pn).
gm_name_content(R, I, T) :-
    gm_w(R, I, W), gm_at(T, I, X),
    (   \+ gm_function_word(W), gm_content_tag(X) -> true
    ;   gm_memberchk(X, [adv, det, prep]), \+ gm_function_word(W), \+ gm_opening_adverb(R, I, T)
    ).
gm_finite_tag(T) :- gm_memberchk(T, [vs, vp, vb, vd, be, aux]).

% Roman numerals in capitals are numbers; an acronym, or an unknown word
% with a capital, is a name.
gm_caps_1(R, I, T0, T) :-
    gm_cap(R, I, C), gm_w(R, I, W),
    (   C =:= 2, atom_length(W, L), L >= 2, gm_roman(W, _) -> gm_set(I, T0, num, T)
    ;   ( C =:= 2 ; C =:= 1, gm_at(T0, I, unk) ) -> gm_set(I, T0, pn, T)
    ).
% A capitalised non-initial word the lexicon knows as a name.
gm_caps_2(R, I, T0, T) :-
    gm_cap(R, I, 1), gm_name_content(R, I, T0), gm_w(R, I, W), gm_has(W, pn),
    gm_set(I, T0, pn, T).
% The first word, a known name before a verb that agrees with a name.
gm_caps_3(R, T0, T) :-
    R = r([W0, W1|Rest], _, _),
    \+ ( gm_memberchk(W1, [are, were]), gm_has(W0, npl) ),
    gm_cap(R, 0, 1), gm_cap(R, 1, 0),
    gm_at(T0, 0, X0), ( gm_content_tag(X0) -> true ; W0 == will ),
    (   gm_memberchk(W1, [is, was, are, were, has, had, does, did, can, could, will, would, should, must, might])
    ->  true
    ;   gm_at(T0, 1, vs), ( Rest = [to|_] -> true ; \+ gm_has(W1, npl) )
    ),
    gm_has(W0, pn),
    gm_set(0, T0, pn, T).
% A capitalised word after a name joins it (not a participle after be/aux).
gm_caps_4(R, I, T0, T) :-
    gm_cap(R, I, C), C >= 1, I1 is I - 1, gm_at(T0, I1, pn),
    gm_name_content(R, I, T0), \+ gm_needs_participle(I, T0),
    gm_set(I, T0, pn, T).
gm_needs_participle(I, T) :-
    gm_at(T, I, X), gm_memberchk(X, [vd, ving]),
    gm_prefix(I, T, Pre), ( gm_memberchk(be, Pre) -> true ; gm_memberchk(aux, Pre) ).
gm_prefix(0, _, []) :- !.
gm_prefix(I, [X|Xs], [X|Ys]) :- I1 is I - 1, gm_prefix(I1, Xs, Ys).
% ... and before a name (right to left).
gm_caps_5(R, I, T0, T) :-
    gm_cap(R, I, C), C >= 1, I1 is I + 1, gm_at(T0, I1, pn),
    gm_name_content(R, I, T0), gm_set(I, T0, pn, T).
% A run of two or more capitalised content words before a finite verb.
gm_caps_6(R, T0, T) :-
    R = r(_, _, N),
    ( gm_cap(R, 0, 1), gm_at(T0, 0, det) -> Start = 1 ; Start = 0 ),
    gm_caps_run(R, Start, T0, End),
    End - Start >= 2, End < N, gm_at(T0, End, F), gm_finite_tag(F),
    gm_up(Start, End, gm_set_pn, T0, T).
gm_caps_run(R, I, T, End) :-
    R = r(_, _, N),
    (   I < N, gm_cap(R, I, C), C >= 1, gm_w(R, I, W), \+ gm_function_word(W), gm_name_content(R, I, T)
    ->  I1 is I + 1, gm_caps_run(R, I1, T, End)
    ;   End = I
    ).
gm_set_pn(I, T0, T) :- gm_set(I, T0, pn, T).
% Coordinated names: "Tom and Jerry".
gm_coordinated(R, I, X) :-
    gm_cap(R, I, C), C >= 1,
    ( gm_content_tag(X) -> true ; X == aux, gm_w(R, I, W), gm_has(W, pn) ).
gm_caps_7(R, I, T0, T) :-
    gm_at(T0, I, X), gm_coordinated(R, I, X),
    I1 is I - 1, gm_at(T0, I1, conj), I2 is I - 2, gm_at(T0, I2, pn),
    gm_set(I, T0, pn, T).
gm_caps_8(R, I, T0, T) :-
    gm_at(T0, I, X), gm_coordinated(R, I, X),
    I1 is I + 1, gm_at(T0, I1, conj), I2 is I + 2, gm_at(T0, I2, pn),
    gm_set(I, T0, pn, T).

% --- the early noun passes ---------------------------------------------------

% "people", "children": plural however the lexicon lists them.
gm_p_irreg_pl(R, I, T0, T) :-
    gm_at(T0, I, n), gm_w(R, I, W), gm_irreg_pl(W), gm_set(I, T0, npl, T).
gm_irreg_pl(W) :- gm_memberchk(W, [people, children, men, women, mice, feet, teeth, geese, oxen, police, clergy, cattle, folk]).

% "Who won?": after who/what, a word with a past form is that past.
gm_p_who_past(R, T0, T) :-
    R = r([W0, W1|_], _, _), gm_memberchk(W0, [who, what]),
    gm_at(T0, 1, X), gm_memberchk(X, [n, vp, vb]), gm_has(W1, vd),
    gm_set(1, T0, vd, T).

% "the poor were": an adjective used as a plural noun.
gm_p_nominal_adj(R, I, T0, T) :-
    gm_at(T0, I, n), gm_w(R, I, W),
    gm_memberchk(W, [poor, rich, wealthy, elderly, enslaved, oppressed, accused, deceased, faithful,
                     needy, privileged, persecuted, marginalized, downtrodden, disabled, unemployed,
                     homeless, wounded, young, old, free, dead, brave]),
    I0 is I - 1, gm_w(R, I0, P), gm_memberchk(P, [the, these, those]),
    I1 is I + 1, gm_w(R, I1, Nx), gm_at(T0, I1, NT),
    ( gm_memberchk(Nx, [were, are, have]) -> true ; NT == vp ),
    gm_set(I, T0, npl, T).

% "the two", "ate three": a small number standing for a plural noun.
gm_p_small_cardinal(R, I, T0, T) :-
    gm_w(R, I, W),
    gm_memberchk(W, [two, three, four, five, six, seven, eight, nine, ten, eleven, twelve, dozen,
                     hundred, thousand, million, both, few, many, several]),
    I0 is I - 1, I1 is I + 1,
    (   gm_w(R, I0, P), gm_memberchk(P, [the, these, those]),
        \+ ( gm_at(T0, I1, NT), gm_memberchk(NT, [n, npl, adj]) ),
        gm_at(T0, I, X), gm_memberchk(X, [n, num])
    ->  gm_set(I, T0, npl, Ta)
    ;   Ta = T0
    ),
    (   gm_at(Ta, I0, PT), gm_memberchk(PT, [vs, vp, vd, vb]),
        \+ ( gm_at(Ta, I1, NT2), gm_memberchk(NT2, [n, npl, adj, num, adv]) ),
        gm_at(Ta, I, num)
    ->  gm_set(I, Ta, npl, T)
    ;   T = Ta
    ).

% --- the shared tests of the later passes ----------------------------------------

gm_is_noun(T) :- gm_memberchk(T, [n, npl]).
gm_is_verbish(T) :- gm_memberchk(T, [vs, vp, vb, vd, ving, be, aux]).
gm_is_subject(T) :- gm_memberchk(T, [n, npl, pros, pro3]).
gm_can_be_verb(W) :- gm_word(W, Ts), gm_member(T, Ts), gm_memberchk(T, [vs, vp, vb, vd]), !.
gm_can_be_verb(W) :- gm_verb_form(W, _), !.
gm_can_be_noun(W) :- gm_word(W, Ts), gm_member(T, Ts), gm_is_noun(T), !.
gm_can_be_noun(W) :- gm_noun_form(W, _), !.
gm_can_be_adverb(W) :- gm_has(W, adv).
gm_s_suffix(W) :- gm_ends(W, s), \+ gm_ends(W, ss).
gm_verb_form_of(W, T) :- ( gm_s_suffix(W) -> T = vs ; T = vp ).
gm_noun_form_of(W, T) :-
    ( gm_has(W, n), \+ gm_has(W, npl) -> SgOnly = yes ; SgOnly = no ),
    ( ( gm_s_suffix(W), SgOnly == no ; gm_irreg_pl(W) ) -> T = npl ; T = n ).
gm_is_finite(T) :- gm_memberchk(T, [vs, vp, vb, vd, be]).
gm_is_main_verb(T) :- gm_memberchk(T, [vs, vp, vb, vd]).

% --- determiners, modals, particles ----------------------------------------------

gm_head_tag(T) :- gm_memberchk(T, [n, npl, adj, num, ord, vd, ving]).

% "his/her/...": a determiner before a noun phrase head.
gm_p_poss_det(R, I, T0, T) :-
    gm_w(R, I, W), gm_memberchk(W, [his, her, its, their, my, our, your]),
    \+ gm_at(T0, I, det), I1 is I + 1, gm_at(T0, I1, X), gm_head_tag(X),
    gm_set(I, T0, det, T).
% "told her": "her" with no head after it, after a verb or preposition.
gm_p_her_obj(R, I, T0, T) :-
    gm_w(R, I, her), gm_at(T0, I, det),
    I1 is I + 1, \+ ( gm_at(T0, I1, X), gm_head_tag(X) ),
    I0 is I - 1, gm_at(T0, I0, P), gm_memberchk(P, [vs, vp, vb, vd, be, ving, aux, prep]),
    gm_set(I, T0, proo, T).
% "this/these/those" before a noun or adjective.
gm_p_this_det(R, I, T0, T) :-
    gm_w(R, I, W), gm_memberchk(W, [this, these, those]),
    \+ gm_at(T0, I, det), I1 is I + 1, gm_at(T0, I1, X), gm_memberchk(X, [n, npl, adj]),
    gm_set(I, T0, det, T).
% A modal before a base verb.
gm_p_modal(R, I, T0, T) :-
    gm_w(R, I, W), gm_memberchk(W, [can, will, may, might, must, shall]),
    gm_at(T0, I, X), \+ gm_memberchk(X, [aux, pn]),
    I1 is I + 1, gm_at(T0, I1, Y), gm_memberchk(Y, [vb, vp]),
    gm_set(I, T0, aux, T).
% After "who"/"which", a noun that can be a verb is the verb.
gm_p_rel_verb(R, I, T0, T) :-
    I0 is I - 1, gm_w(R, I0, P), gm_memberchk(P, [who, which]),
    gm_at(T0, I, X), gm_is_noun(X),
    gm_w(R, I, W), gm_word(W, Ts), gm_member(V, Ts), gm_memberchk(V, [vb, vp, vs, vd]), !,
    gm_verb_form_of(W, F), gm_set(I, T0, F, T).
% A particle after a verb ("picked up"), once a subject has appeared.
gm_p_particle(R, I, T0, T) :-
    gm_w(R, I, W),
    gm_memberchk(W, [up, out, off, down, over, away, back, along, forward, apart, aside, ahead]),
    gm_at(T0, I, X), gm_memberchk(X, [vb, vp, vs, vd]),
    I0 is I - 1, gm_at(T0, I0, P), gm_memberchk(P, [vb, vp, vs, vd, ving]),
    gm_prefix(I0, T0, Pre), gm_member(S, Pre), gm_memberchk(S, [pros, pn, det, n, npl]), !,
    gm_set(I, T0, adv, T).
% "one" before an adjective or noun: a determiner.
gm_p_one_det(R, I, T0, T) :-
    gm_w(R, I, one), gm_at(T0, I, num),
    I1 is I + 1, gm_at(T0, I1, X), gm_memberchk(X, [adj, n]),
    gm_set(I, T0, det, T).
% "this one", "each one": a noun, unless a noun phrase or number goes on.
gm_p_one_noun(R, I, T0, T) :-
    gm_w(R, I, one), gm_at(T0, I, num),
    I0 is I - 1, gm_at(T0, I0, det), gm_w(R, I0, P),
    gm_memberchk(P, [this, that, which, each, every, any, another]),
    I1 is I + 1,
    \+ (   gm_at(T0, I1, X),
            (   gm_memberchk(X, [n, npl, adj, num, pn]) -> true
            ;   gm_w(R, I1, Nx), gm_memberchk(Nx, [plus, minus, times, of, hundred, thousand, million])
            ) ),
    gm_set(I, T0, n, T).
% "made him happy" at the end: an adjective after verb + object.
gm_p_obj_adj(R, I, T0, T) :-
    gm_clause_final(R, I),
    gm_at(T0, I, n), I1 is I - 1, gm_at(T0, I1, proo),
    I2 is I - 2, gm_at(T0, I2, V), gm_memberchk(V, [vb, vd, vs, vp]),
    gm_w(R, I, W), gm_has(W, adj),
    gm_set(I, T0, adj, T).
% Nothing after I has a letter or digit.
gm_clause_final(r(Ws, _, _), I) :-
    I1 is I + 1, gm_drop(I1, Ws, After),
    \+ ( gm_member(A, After), atom_codes(A, Cs), gm_member(C, Cs), gm_alnum(C) ).
gm_drop(0, L, L) :- !.
gm_drop(_, [], []) :- !.
gm_drop(K, [_|Xs], L) :- K1 is K - 1, gm_drop(K1, Xs, L).
gm_alnum(C) :- C >= 0'0, C =< 0'9, !.
gm_alnum(C) :- gm_is_alpha(C).

% --- "one of", participles as adjectives, "most", months, "no" ----------------

gm_p_one_of(R, I, T0, T) :-
    gm_w(R, I, one), gm_at(T0, I, X), gm_memberchk(X, [num, adj]),
    I1 is I + 1, gm_w(R, I1, of), gm_set(I, T0, det, T).
% "the broken window": a past form between a determiner and a noun.
gm_p_past_adj(_, I, T0, T) :-
    gm_at(T0, I, vd), I0 is I - 1, gm_at(T0, I0, P), gm_memberchk(P, [det, adj]),
    I1 is I + 1, gm_at(T0, I1, X), gm_memberchk(X, [n, npl, adj]),
    gm_set(I, T0, adj, T).
% "most/least" before an adjective, adverb or participle: a degree adverb.
gm_p_most(R, I, T0, T) :-
    gm_w(R, I, W), gm_memberchk(W, [most, least]), \+ gm_at(T0, I, adv),
    I1 is I + 1, gm_at(T0, I1, X), gm_memberchk(X, [adj, adv, vd]),
    gm_set(I, T0, adv, Ta),
    ( X == vd -> gm_set(I1, Ta, adj, T) ; T = Ta ).
% "May 5": a month before a number.
gm_p_month_num(R, I, T0, T) :-
    gm_w(R, I, W), gm_memberchk(W, [may, march, august]), \+ gm_at(T0, I, pn),
    I1 is I + 1, gm_at(T0, I1, num), gm_set(I, T0, pn, T).
% "in May": the month after a preposition of time, no verb after it.
gm_p_in_may(R, I, T0, T) :-
    gm_w(R, I, may), \+ gm_at(T0, I, pn),
    I0 is I - 1, gm_w(R, I0, P),
    gm_memberchk(P, [in, by, since, until, till, during, through, throughout, from, of,
                     before, after, early, late, mid, last, next]),
    I1 is I + 1, \+ ( gm_at(T0, I1, X), gm_memberchk(X, [vb, vp, vs, vd, be, adv, aux]) ),
    gm_set(I, T0, pn, T).
% "no longer/more": adverbs; "no" before a noun phrase: a determiner.
gm_p_no(R, I, T0, T) :-
    gm_w(R, I, no), I1 is I + 1, gm_w(R, I1, Nx),
    (   gm_memberchk(Nx, [longer, more])
    ->  gm_set(I, T0, adv, Ta), gm_set(I1, Ta, adv, T)
    ;   Nx \== matter, \+ gm_at(T0, I, det),
        gm_at(T0, I1, X), gm_memberchk(X, [n, npl, adj]),
        gm_set(I, T0, det, T)
    ).
% A first word read as a singular verb that can be a noun is the noun
% (not "Does he ...").
gm_p_first_noun(R, T0, T) :-
    T0 = [vs|_], R = r([W0|Ws], _, _), gm_can_be_noun(W0),
    \+ ( gm_memberchk(W0, [do, does, did]), Ws = [_|_], gm_at(T0, 1, S), gm_is_subject(S) ),
    gm_noun_form_of(W0, F), gm_set(0, T0, F, T).
% A first word the lexicon knows as a name, before a verb a name can take.
gm_p_first_name(R, T0, T) :-
    R = r([W0, W1|_], _, _),
    gm_at(T0, 0, X0), gm_memberchk(X0, [adj, n, npl, vs]),
    gm_has(W0, pn),
    gm_at(T0, 1, X1), gm_memberchk(X1, [vd, be, aux, vs]),
    \+ (   ( X1 == vp ; X1 == be, gm_memberchk(W1, [are, were]) ),
            gm_has(W0, npl) ),
    gm_set(0, T0, pn, T).
% "last night": "last" as an adjective before a time noun.
gm_p_last_time(R, I, T0, T) :-
    gm_w(R, I, last), I1 is I + 1, gm_w(R, I1, Nx),
    gm_memberchk(Nx, [night, week, month, year, summer, winter, spring, autumn, fall, time, weekend,
                      morning, evening, afternoon, century, decade, season, monday, tuesday,
                      wednesday, thursday, friday, saturday, sunday]),
    gm_at(T0, I, X), gm_memberchk(X, [vb, vp, vs, vd]),
    gm_set(I, T0, adj, T).

% --- time adverbs, objects that are noun/verb homographs, better, gerunds --------

gm_verb_tag(T) :- gm_memberchk(T, [vb, vp, vs, vd]).

% "left yesterday", "is late today".
gm_p_time_adverb(R, I, T0, T) :-
    gm_w(R, I, W), gm_memberchk(W, [yesterday, today, tomorrow, tonight, now]),
    I0 is I - 1, gm_at(T0, I0, P),
    (   gm_verb_tag(P) -> true
    ;   I >= 2, P == adj, I2 is I - 2, gm_at(T0, I2, P2), gm_verb_tag(P2)
    ),
    gm_at(T0, I, n), gm_has(W, adv),
    gm_set(I, T0, adv, T).
% "did swimming help": after do, an -ing before a verb is a noun.
gm_p_do_ing(R, I, T0, T) :-
    I0 is I - 1, gm_w(R, I0, P), gm_memberchk(P, [do, does, did]),
    gm_at(T0, I, ving), I1 is I + 1, gm_at(T0, I1, X), gm_memberchk(X, [vb, vp]),
    gm_set(I, T0, n, T).
% "she plays piano", "he eats fish and rice": after a finite verb that
% takes no bare verb, a noun/verb homograph ending the clause is a noun.
gm_p_bare_object(R, I, T0, T) :-
    R = r(_, _, Len),
    ( gm_at(T0, I, adj), I + 1 < Len -> K is I + 1 ; K = I ),
    Prev is I - 1, gm_at(T0, Prev, PT), gm_memberchk(PT, [vs, vd, vp, ving]),
    gm_w(R, Prev, PW), \+ gm_bare_taker(PW),
    gm_homograph(R, T0, K),
    K2 is K + 2, K1 is K + 1,
    (   gm_w(R, K1, C), gm_memberchk(C, [and, or]), K2 < Len,
        ( gm_homograph(R, T0, K2) -> true ; gm_at(T0, K2, X2), gm_is_noun(X2) ),
        gm_ends_np(R, T0, K2)
    ->  Second = K2
    ;   Second = none
    ),
    ( gm_ends_np(R, T0, K) -> true ; Second \== none ),
    gm_set(K, T0, n, Ta),
    ( Second \== none, gm_homograph(R, T0, Second) -> gm_set(Second, Ta, n, T) ; T = Ta ).
gm_homograph(R, T, K) :- gm_at(T, K, X), gm_memberchk(X, [vb, vp]), gm_w(R, K, W), gm_has(W, n).
gm_ends_np(r(_, _, Len), T, K) :- K1 is K + 1, ( K1 >= Len -> true ; gm_at(T, K1, prep) ).
gm_bare_taker(W) :-
    gm_memberchk(W, [do, does, did, let, lets, letting, make, makes, made, making, help, helps,
                     helped, helping, go, goes, went, going, come, comes, came, coming, bid, had,
                     have, has, having, doing, dare, need, needs, rather, better, try, and]).
% "feel better" (adjective after a linking verb), "did better" (adverb).
gm_p_better(R, I, T0, T) :-
    gm_w(R, I, W), gm_memberchk(W, [better, worse]),
    gm_at(T0, I, X), gm_memberchk(X, [vb, vp]),
    I0 is I - 1, gm_w(R, I0, P), P \== had,
    R = r(_, _, Len), I1 is I + 1,
    ( I1 >= Len -> true ; gm_w(R, I1, than) -> true ; gm_at(T0, I1, adv) ),
    gm_at(T0, I0, PT), ( gm_verb_tag(PT) -> true ; gm_memberchk(PT, [be, ving]) ),
    (   ( PT == be ; gm_memberchk(P, [been, be, being, feel, feels, felt, feeling, look, looks, looked,
                                     seem, seems, seemed, get, gets, got, getting, become, becomes,
                                     became, sound, sounds, sounded]) )
    ->  gm_set(I, T0, adj, T)
    ;   gm_set(I, T0, adv, T)
    ).
% "likes swimming", "about running": a gerund object is a noun.
gm_p_gerund(R, I, T0, T) :-
    gm_at(T0, I, ving),
    I0 is I - 1, gm_w(R, I0, P),
    (   P == about -> true
    ;   gm_at(T0, I0, PT), gm_is_verb6(PT), \+ gm_memberchk(PT, [be, aux]),
        \+ ( I >= 2, I2 is I - 2, gm_at(T0, I2, P2), gm_is_verb6(P2) ),
        gm_verb_lemma(P, PT, L),
        gm_memberchk(L, [like, love, enjoy, hate, dislike, prefer, practice, practise, avoid, miss,
                         mind, try, consider, recommend, suggest, imagine])
    ),
    R = r(_, _, Len), I1 is I + 1,
    ( I1 >= Len -> true ; gm_at(T0, I1, X), gm_memberchk(X, [prep, conj]) ),
    gm_set(I, T0, n, T).
gm_is_verb6(T) :- gm_memberchk(T, [vb, vp, vs, vd, be, aux]).

% roles.rs verb_lemma: be; an irregular form's base; else the first
% stripped candidate that is a base verb; else the word.
gm_verb_lemma(_, be, be) :- !.
gm_verb_lemma(W, _, B) :- gm_table(form_to_base, [W, B]), !.
gm_verb_lemma(W, _, L) :-
    gm_verb_lemmas(W, [_|Cs]), gm_member(L, Cs), gm_base(L), !.
gm_verb_lemma(W, _, W).

% coherence.rs verb_lemmas: the word, then the candidates its endings give.
gm_verb_lemmas(W, [W|Cs]) :-
    ( gm_table(form_to_base, [W, B]) -> C1 = [B] ; C1 = [] ),
    ( gm_ends(W, ies, S1) -> gm_cat(S1, y, Y1), C2 = [Y1] ; C2 = [] ),
    ( gm_ends(W, ied, S2) -> gm_cat(S2, y, Y2), C3 = [Y2] ; C3 = [] ),
    ( gm_ends(W, ing, S3) -> gm_lemma_stem(S3, C4) ; C4 = [] ),
    ( gm_ends(W, ed, S4) -> gm_lemma_stem(S4, C5) ; C5 = [] ),
    ( gm_ends(W, es, S5) -> C6 = [S5] ; C6 = [] ),
    ( gm_ends(W, s, S6) -> C7 = [S6] ; C7 = [] ),
    gm_app(C1, C2, A1), gm_app(A1, C3, A2), gm_app(A2, C4, A3), gm_app(A3, C5, A4),
    gm_app(A4, C6, A5), gm_app(A5, C7, Cs).
gm_lemma_stem(S, [S, E|U]) :-
    gm_cat(S, e, E),
    (   atom_length(S, L), L >= 2, gm_doubled(S), L1 is L - 1, sub_atom(S, L1, 1, 0, C),
        \+ gm_memberchk(C, [a, e, i, o, u])
    ->  gm_drop_last(S, D), U = [D]
    ;   U = []
    ).

% --- questions, "like", "that sounds" -------------------------------------------

% "What is it about?": a final about/around/... in a question: a preposition.
gm_p_wh_final_prep(R, T0, T) :-
    T0 = [wh|_], R = r(Ws, _, N), N >= 3, gm_last(Ws, L),
    gm_memberchk(L, [about, around, through, across]),
    N1 is N - 1, gm_at(T0, N1, adv), gm_set(N1, T0, prep, T).
gm_last([X], X) :- !.
gm_last([_|Xs], X) :- gm_last(Xs, X).
% "I know what helps": what/who between a verb and a singular verb.
gm_p_embedded_wh(R, I, T0, T) :-
    gm_w(R, I, W), gm_memberchk(W, [what, who]), gm_at(T0, I, pros),
    I0 is I - 1, gm_at(T0, I0, P), gm_memberchk(P, [vs, vp, vd, vb]),
    I1 is I + 1, gm_at(T0, I1, vs), gm_set(I, T0, wh, T).
% "What do you fish?": after wh + pronoun, a clause-final word that can be
% a verb is the verb.
gm_p_wh_pron_verb(R, I, T0, T) :-
    I2 is I - 2, gm_at(T0, I2, wh), I1 is I - 1, gm_at(T0, I1, P), gm_memberchk(P, [pros, pro3]),
    gm_at(T0, I, X), gm_memberchk(X, [adj, n, npl]),
    I3 is I + 1, ( gm_at(T0, I3, Y) -> gm_memberchk(Y, [prep, adv, conj]) ; true ),
    gm_w(R, I, W), gm_can_be_verb(W), gm_verb_form_of(W, F), gm_set(I, T0, F, T).
% "How much do ...": much is an adverb.
gm_p_how_much(R, T0, T) :-
    R = r([how, much, D|_], _, N), N >= 4, gm_memberchk(D, [do, does, did]),
    gm_set(1, T0, adv, T).
% "Which book fell?": the head after which/what/whose/how many is a noun.
gm_p_wh_head(R, T0, T) :-
    R = r([W0, W1|_], _, N), N >= 3, T0 = [wh|_],
    (   gm_memberchk(W0, [which, what, whose]) -> H = 1
    ;   W0 == how, gm_memberchk(W1, [many, much]) -> H = 2
    ),
    gm_w(R, H, WH),
    \+ gm_memberchk(WH, [do, does, did, have, has, had, is, are, was, were]),
    H1 is H + 1, gm_at(T0, H1, F), gm_memberchk(F, [be, aux, vs, vp, vd]),
    ( gm_w(R, H1, NW), gm_memberchk(NW, [is, was, has, does]) -> NextSg = yes ; NextSg = no ),
    gm_at(T0, H, TH),
    (   gm_memberchk(TH, [vb, vp]) -> true
    ;   TH == vs, ( H =:= 2 -> true ; W0 \== what -> true ; NextSg == no )
    ),
    ( TH == vs, gm_ends(WH, s) -> gm_set(H, T0, npl, Ta) ; gm_set(H, T0, n, Ta) ),
    ( H =:= 2 -> gm_set(1, Ta, det, T) ; T = Ta ).
% "more books": an adjective.
gm_p_more_adj(R, I, T0, T) :-
    gm_w(R, I, more), gm_at(T0, I, adv), I1 is I + 1, gm_at(T0, I1, X), gm_is_noun(X),
    gm_set(I, T0, adj, T).
% "At first, ...": first/last as a noun.
gm_p_at_first(R, T0, T) :-
    R = r([at, W1|_], _, N), N >= 3, gm_memberchk(W1, [first, last]), gm_at(T0, 1, adv),
    gm_set(1, T0, n, T).
% "What does X mean": the fixed shape.
gm_p_what_mean(R, T0, T) :-
    R = r([what, D, W2, mean], _, 4), gm_memberchk(D-V, [do-vp, does-vs, did-vd]),
    ( gm_has(W2, pros) -> P = pros ; P = n ),
    T0 = [A|_], T = [A, V, P, vb].
% "... is late today": a final time word after be + adjective.
gm_p_final_time_adverb(R, T0, T) :-
    R = r(Ws, _, N), L is N - 1, L >= 2, gm_last(Ws, W),
    gm_memberchk(W, [yesterday, today, tomorrow, tonight, now]),
    L1 is L - 1, gm_at(T0, L1, adj), gm_at(T0, L, n),
    gm_prefix(L1, T0, Pre), gm_memberchk(be, Pre), gm_has(W, adv),
    gm_set(L, T0, adv, T).
% "like" as a preposition: after be before a noun phrase; fronted before a
% comma clause; stranded at the end of "What is it like".
gm_np_start(T) :- gm_memberchk(T, [det, proo, pn, n, npl, adj]).
gm_p_like_prep(R, I, T0, T) :-
    gm_w(R, I, like), gm_has(like, prep),
    R = r(_, _, N), I1 is I + 1,
    (   I >= 1, I0 is I - 1, gm_at(T0, I0, be), gm_at(T0, I1, X), gm_np_start(X) -> How = after_be
    ;   I =:= 0, gm_at(T0, 1, X1), gm_np_start(X1), N2 is N - 2,
        gm_between(1, N2, K), gm_comma_after(R, K), K1 is K + 1, gm_at(T0, K1, Y),
        gm_memberchk(Y, [pros, pro3, det, pn]) -> How = fronted
    ;   I1 =:= N, I >= 3, T0 = [wh, be|_] -> How = stranded
    ),
    gm_set(I, T0, prep, Ta),
    ( How == fronted, gm_at(Ta, 1, pros) -> gm_set(1, Ta, proo, T) ; T = Ta ).
gm_between(L, H, L) :- L < H.
gm_between(L, H, X) :- L1 is L + 1, L1 < H, gm_between(L1, H, X).
% "That sounds good": a pronoun and its verb, not a determiner and noun.
gm_p_that_sounds(R, I, T0, T) :-
    gm_w(R, I, W), gm_memberchk(W, [that, this]), gm_at(T0, I, det),
    I1 is I + 1, gm_w(R, I1, V), gm_memberchk(V, [sounds, seems, looks, feels, smells, tastes]),
    gm_at(T0, I1, npl),
    ( I =:= 0 -> true ; I0 is I - 1, gm_at(T0, I0, P), \+ gm_memberchk(P, [prep, vs, vp, vd, vb]) ),
    I2 is I + 2, gm_drop(I2, T0, After),
    \+ ( gm_member(X, After), ( gm_is_finite(X) ; X == aux ) ),
    gm_set(I, T0, pros, Ta), gm_set(I1, Ta, vs, T).
% "they often walk": after pronoun + adverbs, a noun that can be a verb is
% the verb when no finite verb follows.
gm_p_pron_adv_verb(R, I, T0, T) :-
    gm_at(T0, I, X), gm_is_noun(X), gm_w(R, I, W), gm_can_be_verb(W),
    gm_skip_adverbs_back(T0, I, J),
    J =\= I, J > 0, J0 is J - 1, gm_at(T0, J0, P), gm_memberchk(P, [pros, pro3]),
    I1 is I + 1, gm_drop(I1, T0, After),
    \+ ( gm_member(Y, After), ( gm_is_finite(Y) ; Y == aux ) ),
    gm_verb_form_of(W, F), gm_set(I, T0, F, T).
gm_skip_adverbs_back(T, J0, J) :-
    (   J0 > 0, J1 is J0 - 1, gm_at(T, J1, adv) -> gm_skip_adverbs_back(T, J1, J) ; J = J0 ).
% "... was finished": a final noun after be with a past form.
gm_p_be_final_past(R, T0, T) :-
    R = r(Ws, _, N), L is N - 1, L >= 1, L1 is L - 1,
    gm_at(T0, L1, be), gm_at(T0, L, n), gm_last(Ws, W), gm_has(W, vd),
    gm_set(L, T0, vd, T).

% --- openers, articles, agreement with a subject ------------------------------

gm_any_finite_from(K, T) :- gm_drop(K, T, After), gm_member(X, After), gm_is_finite(X), !.

% "Broken glass lay ...": a first past form before a noun and a later verb.
gm_p_past_opener(R, T0, T) :-
    R = r([W0|_], _, N), N >= 3,
    (   T0 = [vd|_] -> true
    ;   T0 = [n|_], gm_has(W0, vd), gm_has(W0, adj)
    ),
    gm_at(T0, 1, X), gm_is_noun(X), gm_any_finite_from(2, T0),
    gm_set(0, T0, adj, T).
% "Clean water flows": a first base verb that is also an adjective.
gm_p_base_opener(R, T0, T) :-
    R = r([W0|_], _, N), N >= 3, T0 = [vb|_],
    gm_at(T0, 1, X), gm_is_noun(X), gm_has(W0, adj), gm_any_finite_from(2, T0),
    gm_set(0, T0, adj, T).
% After the/a/an, a verb is the noun.
gm_p_article_noun(R, I, T0, T) :-
    I0 is I - 1, gm_w(R, I0, A), gm_memberchk(A, [the, a, an]), gm_at(T0, I0, det),
    gm_at(T0, I, X), gm_memberchk(X, [vb, vs, vp]),
    gm_w(R, I, W), \+ gm_invalid_s_plural(W),
    gm_noun_form_of(W, F), gm_set(I, T0, F, T).
gm_invalid_s_plural(W) :-
    gm_ends(W, s, Stem), ( gm_table(no_s_plural, [Stem]) -> true ; gm_table(double_plural_stem, [Stem]) ).
gm_no_regular_plural(W) :- gm_table(no_regular_plural, [W]), !.
gm_no_regular_plural(W) :-
    gm_memberchk(W, [sheep, deer, fish, salmon, trout, cod, bison, moose, swine, offspring, series,
                     species, aircraft, spacecraft, hovercraft, headquarters, means, corps, barracks,
                     crossroads, data]).
% "a sheep", "these sheep": the determiner gives an unmarked noun its number.
gm_p_det_number(R, I, T0, T) :-
    gm_at(T0, I, X), gm_is_noun(X), gm_w(R, I, W), gm_no_regular_plural(W),
    I0 is I - 1, gm_skip_adjectives_back(T0, I0, D), gm_at(T0, D, det), gm_w(R, D, Det),
    (   gm_memberchk(Det, [a, an, one, each, every, another]) -> gm_set(I, T0, n, T)
    ;   gm_memberchk(Det, [these, those, many, several, both, few, all]) -> gm_set(I, T0, npl, T)
    ).
gm_skip_adjectives_back(T, D0, D) :-
    ( D0 > 0, gm_at(T, D0, adj) -> D1 is D0 - 1, gm_skip_adjectives_back(T, D1, D) ; D = D0 ).
% "The dog chases cats": after an animate subject (or a name), a noun
% that agrees as a verb, then a verb that can be a plural noun, are the
% verb and its object, when nothing else in the sentence is a verb.
gm_animate_word(W) :- gm_animate(W), !.
gm_animate_word(W) :- gm_ends(W, s, Sg), gm_animate(Sg), !.
gm_p_animate_agree(R, I, T0, T) :-
    gm_at(T0, I, X), gm_w(R, I, W),
    ( X == pn -> true ; gm_animate_word(W) ),
    (   X == pn, I >= 2, I1b is I - 1, gm_w(R, I1b, and),
        I2b is I - 2, gm_at(T0, I2b, P2), gm_memberchk(P2, [pn, pros]),
        ( I =:= 2 -> true ; I3 is I - 3, gm_at(T0, I3, P3), gm_memberchk(P3, [det, conj]) )
    ->  Coord = yes ; Coord = no
    ),
    (   X == npl -> A0 = n, A1 = vp
    ;   X == pn, Coord == yes -> A0 = n, A1 = vp
    ;   gm_memberchk(X, [n, pn]) -> A0 = npl, A1 = vs
    ),
    I1 is I + 1, I2 is I + 2,
    gm_at(T0, I1, A0), gm_at(T0, I2, vs),
    gm_w(R, I1, W1), gm_has(W1, A1), gm_w(R, I2, W2), gm_has(W2, npl),
    \+ gm_tag_elsewhere(T0, 0, I2, [vs, vp, vd, be]),
    ( I =:= 0 -> true ; Coord == yes -> true ; I0 is I - 1, gm_at(T0, I0, P), gm_memberchk(P, [det, adj, num]) ),
    gm_set(I1, T0, A1, Ta), gm_set(I2, Ta, npl, T).
% "Maria walks": a plural noun after a leading name is its verb when no
% verb follows.
gm_p_name_verb(R, I, T0, T) :-
    gm_at(T0, I, pn), I1 is I + 1, gm_at(T0, I1, npl),
    gm_name_start(T0, I, Start),
    ( Start =:= 0 -> true ; S0 is Start - 1, gm_at(T0, S0, conj), \+ gm_w(R, S0, and) ),
    gm_w(R, I1, W1), gm_has(W1, vs),
    I2 is I + 2, gm_drop(I2, T0, After),
    \+ ( gm_member(Y, After), gm_memberchk(Y, [vs, vp, vd, be, aux]) ),
    gm_set(I1, T0, vs, T).
gm_name_start(T, I, S) :- ( I > 0, I0 is I - 1, gm_at(T, I0, pn) -> gm_name_start(T, I0, S) ; S = I ).

% A tag from Set at some position other than Skip.
gm_tag_elsewhere([X|Xs], K, Skip, Set) :-
    (   K =\= Skip, gm_memberchk(X, Set) -> true
    ;   K1 is K + 1, gm_tag_elsewhere(Xs, K1, Skip, Set)
    ).

% "The cat chasing mice eats ...": as gm_p_animate_agree, with an -ing noun
% between the verb and its object.
gm_p_animate_ing(R, I, T0, T) :-
    gm_at(T0, I, X), gm_w(R, I, W),
    ( X == pn -> true ; gm_animate_word(W) ),
    ( X == npl -> A0 = n, A1 = vp ; gm_memberchk(X, [n, pn]) -> A0 = npl, A1 = vs ),
    I1 is I + 1, I2 is I + 2, I3 is I + 3,
    gm_at(T0, I1, A0), gm_w(R, I2, W2), gm_ends(W2, ing),
    gm_at(T0, I2, X2), gm_memberchk(X2, [n, ving]), gm_at(T0, I3, vs),
    gm_w(R, I1, W1), gm_has(W1, A1), gm_w(R, I3, W3), gm_has(W3, npl),
    \+ gm_tag_elsewhere(T0, 0, I3, [vs, vp, vd, be]),
    ( I =:= 0 -> true ; I0 is I - 1, gm_at(T0, I0, P), gm_memberchk(P, [det, adj, num]) ),
    gm_set(I1, T0, A1, Ta), gm_set(I2, Ta, n, Tb), gm_set(I3, Tb, npl, T).

% Clause boundaries, fixed before the reduced-past pass runs.
gm_bounds(r(Ws, _, _), T, B) :- gm_bounds_(Ws, T, B).
gm_bounds_([], _, []).
gm_bounds_([W|Ws], [X|Xs], [F|Fs]) :-
    (   ( X == conj ; gm_memberchk(W, [because, so, and, but, when, while, until, after, before,
                                         since, although, though]) )
    ->  F = true ; F = false ),
    gm_bounds_(Ws, Xs, Fs).
% "The dog barked": an -ed adjective after a clause-initial subject is the
% past verb when its clause has no other finite verb.
gm_p_reduced_past(R, B, I, T0, T) :-
    gm_at(T0, I, adj), gm_w(R, I, W), gm_ends(W, ed), gm_has(W, vd),
    I0 is I - 1, gm_at(T0, I0, P), gm_memberchk(P, [n, npl, pn, pros]),
    gm_np_back(T0, I0, S),
    ( S =:= 0 -> true ; S0 is S - 1, gm_nth0(S0, B, true) ),
    ( P == pros -> S =:= I0 ; true ),
    R = r(_, _, N), I1 is I + 1, gm_first_bound(B, I1, N, End),
    \+ gm_finite_between(T0, S, End, I),
    gm_set(I, T0, vd, T).
gm_np_back(T, S0, S) :-
    (   S0 > 0, S1 is S0 - 1, gm_at(T, S1, X), gm_memberchk(X, [det, adj, num])
    ->  gm_np_back(T, S1, S) ; S = S0 ).
gm_first_bound(B, J, N, End) :-
    ( J >= N -> End = N ; gm_nth0(J, B, true) -> End = J ; J1 is J + 1, gm_first_bound(B, J1, N, End) ).
gm_finite_between(T, J, End, Skip) :-
    J < End,
    (   J =\= Skip, gm_at(T, J, X), gm_memberchk(X, [vs, vp, vd, be, aux]) -> true
    ;   J1 is J + 1, gm_finite_between(T, J1, End, Skip)
    ).
% "felt tired", "was so happy": an adjective after a linking verb (or be +
% degree word) when no object follows.
gm_p_linking_adj(R, I, T0, T) :-
    I0 is I - 1, gm_w(R, I0, PW),
    ( I >= 2, gm_memberchk(PW, [so, very, too, quite, really, extremely, rather, terribly, awfully])
    -> Degree = yes, V is I - 2 ; Degree = no, V = I0 ),
    gm_w(R, V, VW), gm_at(T0, V, VT),
    (   gm_memberchk(VW, [feel, feels, felt, taste, tastes, tasted, smell, smells, smelled, smelt,
                          sound, sounds, sounded, look, looks, looked, seem, seems, seemed, appear,
                          appears, appeared, become, becomes, became, grow, grows, grew, turn, turns,
                          turned, stay, stays, stayed, remain, remains, remained]),
        gm_memberchk(VT, [vd, vs, vp, vb])
    ->  Linking = yes ; Linking = no ),
    ( Degree == yes, gm_memberchk(VW, [is, was, are, were, am, be, been, being]) -> Copular = yes ; Copular = no ),
    ( Linking == yes ; Copular == yes ), !,
    gm_at(T0, I, X), X \== adj, gm_w(R, I, W),
    (   Linking == yes, X == vd, gm_ends(W, ed), atom_length(W, L), L > 4 -> Part = yes ; Part = no ),
    ( Part == yes -> true ; gm_has(W, adj) ),
    \+ ( Degree == no, gm_is_noun(X), \+ gm_has(W, vb) ),
    I1 is I + 1,
    \+ ( gm_at(T0, I1, Y), ( gm_memberchk(Y, [det, proo, pros, num]) ; gm_is_noun(Y) ) ),
    gm_set(I, T0, adj, T).
% "north of the river": an adjective.
gm_p_compass(R, I, T0, T) :-
    gm_w(R, I, W), gm_memberchk(W, [north, south, east, west]),
    I1 is I + 1, gm_w(R, I1, of),
    ( I =:= 0 -> true ; I0 is I - 1, \+ gm_at(T0, I0, det) ),
    gm_has(W, adj), gm_set(I, T0, adj, T).

% "The sheep are": an invariant noun before a plural verb.
gm_p_invariant(R, I, T0, T) :-
    gm_at(T0, I, n), gm_w(R, I, W),
    gm_memberchk(W, [sheep, deer, fish, salmon, trout, cod, bison, moose, swine, offspring, series,
                     species, aircraft, spacecraft, hovercraft, headquarters, means, corps, barracks,
                     crossroads, data, rest, remainder]),
    gm_skip_adjectives_back2(T0, I, D),
    ( D > 0, D0 is D - 1, gm_w(R, D0, Det), gm_memberchk(Det, [a, an, one, each, every, another]) -> SgDet = yes ; SgDet = no ),
    ( D =:= 0 -> Opens = yes ; D =:= 1, T0 = [det|_] -> Opens = yes ; Opens = no ),
    I1 is I + 1, gm_w(R, I1, NW), gm_at(T0, I1, NT),
    ( Opens == yes, NT == vb, gm_has(NW, vp) -> BasePl = yes ; BasePl = no ),
    ( gm_memberchk(NW, [are, were]) -> true ; NT == vp -> true ; BasePl == yes ),
    SgDet == no,
    gm_set(I, T0, npl, Ta),
    ( BasePl == yes -> gm_set(I1, Ta, vp, T) ; T = Ta ).
gm_skip_adjectives_back2(T, D0, D) :-
    ( D0 > 0, D1 is D0 - 1, gm_at(T, D1, adj) -> gm_skip_adjectives_back2(T, D1, D) ; D = D0 ).
% "She put it": a verb whose base is its past, after a singular subject.
gm_p_base_past(R, I, T0, T) :-
    gm_at(T0, I, X), gm_memberchk(X, [vp, vb]), gm_w(R, I, W), gm_base_equals_past(W),
    I0 is I - 1, gm_skip_adverbs_back3(T0, I0, D),
    \+ gm_at(T0, D, aux), gm_w(R, D, DW),
    \+ gm_memberchk(DW, [to, do, does, did, not, never, please]),
    ( gm_at(T0, D, DT), gm_memberchk(DT, [n, pn]) -> true ; gm_memberchk(DW, [he, she, it]) ),
    gm_set(I, T0, vd, T).
gm_skip_adverbs_back3(T, D0, D) :-
    ( D0 > 0, gm_at(T, D0, adv) -> D1 is D0 - 1, gm_skip_adverbs_back3(T, D1, D) ; D = D0 ).
gm_base_equals_past(W) :-
    gm_table(irregular_verb, [W, _, Pasts]), gm_slash_member(W, Pasts), !.
gm_slash_member(W, Pasts) :-
    atom_codes(Pasts, Cs), atom_codes(W, Wc), gm_slash_parts(Cs, Parts), gm_member(Wc, Parts), !.
gm_slash_parts(Cs, [P|Ps]) :-
    ( gm_app(P, [0'/|Rest], Cs) -> gm_slash_parts(Rest, Ps) ; P = Cs, Ps = [] ).
% "the can": after an article, an auxiliary that can be a noun is the noun.
gm_p_article_aux(R, I, T0, T) :-
    I0 is I - 1, gm_w(R, I0, A), gm_memberchk(A, [the, a, an]), gm_at(T0, I0, det),
    gm_at(T0, I, aux), gm_w(R, I, W), gm_can_be_noun(W),
    gm_noun_form_of(W, F), gm_set(I, T0, F, T).
% "Salt and pepper": a first verb before conj + noun.
gm_p_noun_conj_opener(R, T0, T) :-
    R = r([W0|_], _, N), N >= 3, T0 = [X0, conj, X2|_],
    gm_memberchk(X0, [vb, vs, vp]), gm_is_noun(X2), gm_can_be_noun(W0),
    gm_noun_form_of(W0, F), gm_set(0, T0, F, T).
% A two-word base verb + noun: a compound noun ("Garden party").
gm_p_two_word(R, T0, T) :-
    R = r([W0, _], _, 2), T0 = [vb, X1], gm_is_noun(X1), gm_can_be_noun(W0),
    gm_noun_form_of(W0, F), gm_set(0, T0, F, T).
% "... bread and butter": a final verb after noun + conj.
gm_p_noun_conj_final(R, T0, T) :-
    R = r(Ws, _, N), N >= 3, L is N - 1, L1 is N - 2, L2 is N - 3,
    gm_at(T0, L, X), gm_memberchk(X, [vb, vs, vp]), gm_at(T0, L1, conj),
    gm_at(T0, L2, Y), gm_is_noun(Y), gm_last(Ws, W), gm_can_be_noun(W),
    gm_noun_form_of(W, F), gm_set(L, T0, F, T).
% "... a rain gauge": a final base verb after a singular noun.
gm_p_noun_final(R, T0, T) :-
    R = r(Ws, _, N), N >= 2, L is N - 1, L1 is N - 2,
    gm_at(T0, L, X), gm_memberchk(X, [vb, vp]), gm_at(T0, L1, n),
    gm_last(Ws, W), gm_can_be_noun(W),
    gm_noun_form_of(W, F), gm_set(L, T0, F, T).
% "time for lunch": "for" after a noun, no verb after it, is a preposition.
gm_p_for_prep(R, I, T0, T) :-
    gm_w(R, I, for), gm_at(T0, I, conj), I0 is I - 1, gm_at(T0, I0, P), gm_is_noun(P),
    I1 is I + 1, gm_drop(I1, T0, After),
    \+ ( gm_member(Y, After), gm_memberchk(Y, [vs, vp, vd, be]) ),
    gm_set(I, T0, prep, T).

% --- objects of prepositions, "to" + verb, adjective runs ------------------------

% After a preposition (not "to"), past determiners and modifiers, a verb
% that can be a noun is the noun.
gm_p_prep_object(R, I, T0, T) :-
    I0 is I - 1, gm_at(T0, I0, prep), \+ gm_w(R, I0, to),
    gm_skip_modifiers(T0, I, J),
    gm_at(T0, J, X), gm_memberchk(X, [vb, vs, vp]), gm_w(R, J, W), gm_can_be_noun(W),
    gm_noun_form_of(W, F), gm_set(J, T0, F, T).
gm_skip_modifiers(T, J0, J) :-
    ( gm_at(T, J0, X), gm_memberchk(X, [det, adj, adv, num, ord]) -> J1 is J0 + 1, gm_skip_modifiers(T, J1, J) ; J = J0 ).
% "to" + a noun that can be a base verb, after a verb or adjective: the verb.
gm_p_to_verb(R, I, T0, T) :-
    gm_w(R, I, to), gm_at(T0, I, prep),
    J is I + 1, gm_at(T0, J, X), gm_is_noun(X),
    gm_w(R, J, W), gm_word(W, Ts), gm_member(V, Ts), gm_memberchk(V, [vp, vb, vs]), !,
    (   I =:= 0 -> true
    ;   I0 is I - 1, gm_at(T0, I0, P),
        (   gm_memberchk(P, [vp, vs, vb, vd, ving, aux, adj]) -> true
        ;   I >= 2, gm_memberchk(P, [proo, pn]), I2 is I - 2, gm_w(R, I2, V2), gm_object_control(V2)
        )
    ),
    gm_verb_form_of(W, F), gm_set(J, T0, F, T).
gm_object_control(W) :- gm_memberchk(W, [told, taught, got, gotten, bade]), !.
gm_object_control(W) :-
    gm_member(S, [remind, ask, tell, teach, allow, help, force, encourage, persuade, invite, urge,
                  expect, warn, order, advise, beg, convince, want, need, require, permit, instruct,
                  train, enable, challenge, dare, inspire, pressure, push, get]),
    atom_concat(S, Rest, W), gm_memberchk(Rest, ['', s, es, ed, d, ing, ged, ging]), !.
% "the old runs": det + adjectives + a verb: the last adjective that can be
% a noun is the noun (and a noun before an object becomes the verb).
gm_p_det_adj_run(R, I, T0, T) :-
    gm_at(T0, I, det), I1 is I + 1, gm_skip_adj_fwd(T0, I1, J),
    J =\= I1, R = r(_, _, N), J < N,
    gm_at(T0, J, XJ), gm_w(R, J, WJ),
    ( gm_member(Y, T0), gm_is_finite(Y) -> HasVerb = yes ; HasVerb = no ),
    J1 is J + 1,
    (   gm_is_noun(XJ), gm_can_be_verb(WJ), HasVerb == no,
        gm_at(T0, J1, Z), gm_memberchk(Z, [det, n, npl, pn, proo, adj, num, ord])
    ->  Promote = yes ; Promote = no ),
    ( gm_is_main_verb(XJ) -> true ; Promote == yes ),
    J0 is J - 1,
    ( gm_last_noun_able(R, J0, I1, K) -> gm_w(R, K, WK), gm_noun_form_of(WK, FK), gm_set(K, T0, FK, Ta) ; Ta = T0 ),
    ( Promote == yes -> gm_verb_form_of(WJ, FV), gm_set(J, Ta, FV, T) ; T = Ta ).
gm_skip_adj_fwd(T, J0, J) :- ( gm_at(T, J0, adj) -> J1 is J0 + 1, gm_skip_adj_fwd(T, J1, J) ; J = J0 ).
gm_last_noun_able(R, K0, Lo, K) :-
    K0 >= Lo, ( gm_w(R, K0, W), gm_can_be_noun(W) -> K = K0 ; K1 is K0 - 1, gm_last_noun_able(R, K1, Lo, K) ).
% After an adjective, a verb that can be a noun is the noun.
gm_p_adj_noun(R, I, T0, T) :-
    I0 is I - 1, gm_at(T0, I0, adj), gm_at(T0, I, X), gm_memberchk(X, [vb, vs, vp]),
    gm_w(R, I, W), gm_can_be_noun(W), gm_noun_form_of(W, F), gm_set(I, T0, F, T).
% An adverb that is also a preposition, before a noun phrase: the preposition.
gm_opens_np(X) :- gm_memberchk(X, [det, n, npl, proo, pn, num, ord]).
gm_p_adv_prep(R, I, T0, T) :-
    gm_at(T0, I, adv), gm_w(R, I, W), gm_has(W, prep), \+ gm_adv_is(W, degree),
    I1 is I + 1, gm_at(T0, I1, X), gm_opens_np(X), gm_set(I, T0, prep, T).
gm_adv_is(W, C) :- gm_adv_cat(W, Cs), gm_memberchk(C, Cs).
% A base verb that is also a preposition, before a noun phrase, when the
% sentence has another verb.
gm_p_base_prep(R, I, T0, T) :-
    gm_at(T0, I, vb), gm_w(R, I, W), gm_has(W, prep),
    \+ ( I > 0, I0 is I - 1, ( gm_at(T0, I0, aux) ; gm_w(R, I0, to) ) ),
    I1 is I + 1, gm_at(T0, I1, X), gm_opens_np(X),
    gm_tag_elsewhere(T0, 0, I, [vs, vp, vd, be, aux]),
    gm_set(I, T0, prep, T).
% "Piles of ...": a first verb before "of" is the noun.
gm_p_x_of(R, T0, T) :-
    R = r([W0, of|_], _, _), T0 = [X|_], gm_memberchk(X, [vb, vs, vp]), gm_can_be_noun(W0),
    gm_noun_form_of(W0, F), gm_set(0, T0, F, T).
% "did not walk": after aux + not, a noun that can be a verb is the verb.
gm_p_aux_not(R, I, T0, T) :-
    I0 is I - 1, gm_w(R, I0, not), I2 is I - 2, gm_at(T0, I2, aux),
    gm_at(T0, I, X), gm_is_noun(X), gm_w(R, I, W), gm_can_be_verb(W),
    gm_verb_form_of(W, F), gm_set(I, T0, F, T).
% "the dog that barks": a relative pronoun after a noun, before a verb.
gm_p_rel_pron(R, I, T0, T) :-
    gm_w(R, I, W), gm_memberchk(W, [who, which, that, whom]),
    I0 is I - 1, gm_at(T0, I0, P), gm_is_noun(P),
    I1 is I + 1, gm_at(T0, I1, X),
    ( gm_is_main_verb(X) -> true ; gm_is_noun(X), gm_w(R, I1, W1), gm_can_be_verb(W1) ),
    gm_set(I, T0, pros, Ta),
    ( gm_is_noun(X) -> gm_w(R, I1, W2), gm_verb_form_of(W2, F), gm_set(I1, Ta, F, T) ; T = Ta ).
% "looks like": a perception verb + like.
gm_p_looks_like(R, I, T0, T) :-
    gm_w(R, I, like), I0 is I - 1, gm_w(R, I0, P),
    gm_memberchk(P, [look, looks, seem, seems, sound, sounds, feel, feels, appear, appears, taste, tastes, smell, smells]),
    gm_set(I, T0, prep, Ta),
    ( gm_at(Ta, I0, X), gm_is_noun(X) -> gm_verb_form_of(P, F), gm_set(I0, Ta, F, T) ; T = Ta ).

% --- demonstratives, "that", quantifiers ----------------------------------------

% "That sounds nice": the -s word is the verb before a predicate.
gm_p_that_sounds2(R, I, T0, T) :-
    gm_w(R, I, W), gm_memberchk(W, [this, that]), gm_at(T0, I, det),
    I1 is I + 1, gm_at(T0, I1, npl), gm_w(R, I1, V),
    gm_memberchk(V, [sounds, looks, feels, smells, tastes, seems, appears, works, helps]),
    I2 is I + 2,
    ( gm_at(T0, I2, X) -> ( gm_memberchk(X, [adj, ving, adv]) -> true ; gm_w(R, I2, like) ) ; true ),
    gm_set(I1, T0, vs, T).
% A demonstrative before a verb is the subject; at the end, the object
% (after a verb or preposition) or the subject.
gm_p_demonstrative(R, I, T0, T) :-
    gm_w(R, I, W), gm_memberchk(W, [this, that, these, those]), gm_at(T0, I, det),
    R = r(_, _, N), I1 is I + 1,
    (   gm_at(T0, I1, X), gm_memberchk(X, [be, vs, vp, vd, aux]) -> gm_set(I, T0, pros, T)
    ;   I1 =:= N
    ->  (   I > 0, I0 is I - 1, gm_at(T0, I0, P), gm_memberchk(P, [vp, vs, vd, vb, prep])
        ->  gm_set(I, T0, proo, T) ; gm_set(I, T0, pros, T) )
    ).
% "saw that old house": "that" before adjectives + a noun is a determiner.
gm_p_that_det(R, I, T0, T) :-
    gm_w(R, I, that), gm_at(T0, I, X), gm_memberchk(X, [proo, pros]),
    ( I =:= 0 -> true ; I0 is I - 1, gm_at(T0, I0, P), gm_memberchk(P, [vs, vp, vd, vb, prep]) ),
    I1 is I + 1, gm_skip_adj_fwd(T0, I1, J), J > I1,
    gm_at(T0, J, Y), gm_is_noun(Y), gm_set(I, T0, det, T).
% "all that work": a determiner and a noun, at the end of a clause.
gm_p_all_that(R, I, T0, T) :-
    gm_w(R, I, that), I0 is I - 1, gm_w(R, I0, all), R = r(_, _, N), X is I + 1, X < N,
    X1 is X + 1, ( X1 =:= N -> true ; gm_at(T0, X1, Y), gm_memberchk(Y, [prep, conj]) ),
    gm_at(T0, X, XT), gm_memberchk(XT, [vp, vb]), gm_w(R, X, W), gm_has(W, n),
    gm_set(I, T0, det, Ta), gm_set(X, Ta, n, T).
% "knew that dogs bark": "that" before a plural subject and its verb is
% the conjunction.
gm_p_that_conj(R, I, T0, T) :-
    gm_w(R, I, that), gm_at(T0, I, det),
    I0 is I - 1, gm_at(T0, I0, P), gm_memberchk(P, [vs, vp, vd, vb]),
    I1 is I + 1, gm_skip_adj_fwd(T0, I1, J),
    gm_at(T0, J, H), gm_memberchk(H, [npl, pn]),
    K0 is J + 1, ( gm_at(T0, K0, adv) -> K is K0 + 1 ; K = K0 ),
    gm_at(T0, K, F), gm_memberchk(F, [be, vp, vs, vd, aux]),
    gm_set(I, T0, conj, T).
% A final "it" after a verb or preposition is the object.
gm_p_final_it(R, I, T0, T) :-
    R = r(_, _, N), I + 1 =:= N, gm_w(R, I, it), gm_at(T0, I, X), gm_memberchk(X, [pros, pro3]),
    I0 is I - 1, gm_at(T0, I0, P), gm_memberchk(P, [vp, vs, vd, vb, prep]),
    gm_set(I, T0, proo, T).
gm_quantifier(W) :- gm_memberchk(W, [both, all, many, most, some, several, few, each, none, neither]).
% "most of": a quantifier before "of" is a determiner.
gm_p_quant_of(R, I, T0, T) :-
    gm_w(R, I, W), gm_quantifier(W), I1 is I + 1, gm_w(R, I1, of),
    gm_at(T0, I, X), gm_memberchk(X, [n, adv, adj]),
    ( I =:= 0 -> true ; I0 is I - 1, gm_at(T0, I0, P), gm_memberchk(P, [be, aux, vs, vp, vd]) ),
    gm_set(I, T0, det, T).
% "Many were lost": a first quantifier before a verb is the subject.
gm_p_quant_subject(R, T0, T) :-
    R = r([W0, W1|_], _, _), gm_quantifier(W0), T0 = [X0, X1|_],
    ( gm_memberchk(X0, [det, adj, adv]) -> true ; W0 == none, X0 == n ),
    (   gm_memberchk(X1, [be, vd, vs, vp, aux])
    ->  gm_set(0, T0, pros, T)
    ;   X1 == adj, gm_can_be_verb(W1), \+ ( gm_member(Y, T0), gm_is_finite(Y) )
    ->  gm_set(0, T0, pros, Ta),
        ( gm_word(W1, Ts), gm_member(V, Ts), gm_is_main_verb(V) -> true ; gm_verb_form_of(W1, V) ),
        gm_set(1, Ta, V, T)
    ).
% "the rest of": det + adjective + of: the adjective is a noun.
gm_p_det_adj_of(R, I, T0, T) :-
    gm_at(T0, I, adj), I0 is I - 1, gm_at(T0, I0, det), I1 is I + 1, gm_w(R, I1, of),
    gm_w(R, I, W), gm_can_be_noun(W), gm_noun_form_of(W, F), gm_set(I, T0, F, T).

% --- nouns from verbs by what licenses them -----------------------------------

gm_other_finite(T, Skip) :- gm_tag_elsewhere(T, 0, Skip, [vs, vp, vb, vd, be]).
% A verb after det+adjective, a number, a preposition, or an adverb that is
% also a preposition, is a noun when the sentence has another verb.
gm_p_licensed_noun(R, I, T0, T) :-
    gm_at(T0, I, X), gm_is_main_verb(X), gm_w(R, I, W), gm_can_be_noun(W),
    I0 is I - 1, gm_at(T0, I0, P), gm_w(R, I0, PW),
    (   gm_memberchk(P, [adj, vd]), I >= 2 -> I2 is I - 2, gm_at(T0, I2, P2), gm_memberchk(P2, [det, num])
    ;   P == num -> true
    ;   P == prep, ( PW \== to -> true ; X == vs ) -> true
    ;   P == adv, gm_has(PW, prep)
    ),
    gm_other_finite(T0, I),
    gm_noun_form_of(W, F), gm_set(I, T0, F, Ta),
    ( P == adv -> gm_set(I0, Ta, prep, T) ; T = Ta ).
% A verb after a noun, with a verb before it or right after it, is a noun.
gm_p_noun_noun(R, I, T0, T) :-
    gm_at(T0, I, X), gm_is_main_verb(X), I0 is I - 1, gm_at(T0, I0, P), gm_is_noun(P),
    gm_w(R, I, W), gm_can_be_noun(W),
    (   gm_prefix(I, T0, Pre), gm_member(Y, Pre), gm_is_finite(Y) -> true
    ;   I1 is I + 1, gm_at(T0, I1, Z), gm_is_finite(Z)
    ),
    gm_noun_form_of(W, F), gm_set(I, T0, F, T).
% "grows plants": an -s verb after a verb, at a boundary, is a noun.
gm_p_verb_s_object(R, I, T0, T) :-
    gm_at(T0, I, X), gm_is_main_verb(X), gm_w(R, I, W), gm_s_suffix(W), gm_can_be_noun(W),
    I0 is I - 1, gm_at(T0, I0, P), ( gm_is_main_verb(P) -> true ; P == ving ),
    I1 is I + 1, ( gm_at(T0, I1, Y) -> gm_memberchk(Y, [prep, conj, det]) ; true ),
    gm_noun_form_of(W, F), gm_set(I, T0, F, T).
% "was (still) swimming": an -ing noun after be is the participle.
gm_p_be_ing(R, I, T0, T) :-
    gm_at(T0, I, X), gm_is_noun(X), gm_w(R, I, W), atom_length(W, L), L > 4,
    gm_ends(W, ing), gm_can_be_verb(W),
    gm_skip_adverbs_back4(T0, I, J), J0 is J - 1, gm_at(T0, J0, be),
    gm_set(I, T0, ving, T).
gm_skip_adverbs_back4(T, J0, J) :-
    ( J0 > 1, J1 is J0 - 1, gm_at(T, J1, adv) -> gm_skip_adverbs_back4(T, J1, J) ; J = J0 ).
% The conjunction "for" that is really a preposition.
gm_p_for_conj(R, I, T0, T) :-
    gm_w(R, I, for), gm_at(T0, I, conj), R = r(_, _, N), I1 is I + 1,
    ( gm_at(T0, I1, proo) -> NextObj = yes ; NextObj = no ),
    ( gm_at(T0, I1, adv) -> A is I + 2 ; A = I1 ),
    (   A < N, gm_at(T0, A, AX), gm_memberchk(AX, [vb, vs, vp]), gm_w(R, A, AW), gm_can_be_noun(AW),
        A1 is A + 1, \+ ( gm_at(T0, A1, AY), gm_is_finite(AY) )
    ->  Homo = yes ; Homo = no ),
    ( gm_at(T0, A, AZ), gm_memberchk(AZ, [det, n, npl, num, ving]) -> NP = yes ; Homo == yes -> NP = yes ; NP = no ),
    ( I > 0, I0 is I - 1, gm_at(T0, I0, P),
      ( gm_is_verbish(P) ; gm_memberchk(P, [n, npl, pn, proo, adj, conj, adv]) ) -> PV = yes ; PV = no ),
    \+ ( I > 0, I0b is I - 1, gm_w(R, I0b, as) ),
    \+ gm_for_to(R, T0, I1, N),
    ( NextObj == yes -> true ; PV == yes, NP == yes ),
    gm_set(I, T0, prep, Ta),
    ( Homo == yes -> gm_w(R, A, AW2), gm_noun_form_of(AW2, F), gm_set(A, Ta, F, T) ; T = Ta ).
% A "to" + base verb within the three words after "for".
gm_for_to(R, T, K, N) :- Hi is min(N, K + 3), gm_for_to_(R, T, K, Hi).
gm_for_to_(R, T, K, Hi) :-
    K < Hi,
    (   gm_w(R, K, to), K1 is K + 1, gm_at(T, K1, X), gm_memberchk(X, [vb, vp]) -> true
    ;   K1b is K + 1, gm_for_to_(R, T, K1b, Hi)
    ).
% "She opened the door": an adjective that is also a past, between a
% subject and an object, is the past verb.
gm_p_adj_past(R, I, T0, T) :-
    gm_at(T0, I, adj), gm_w(R, I, W), gm_has(W, vd),
    I0 is I - 1, gm_at(T0, I0, P), gm_memberchk(P, [pros, pro3, n, npl, pn]),
    I1 is I + 1, gm_at(T0, I1, X), gm_memberchk(X, [det, n, npl, pn, proo, num]),
    gm_set(I, T0, vd, T).
% After a determiner or adjective, a verb that can be a noun is the noun.
gm_p_det_verb_noun(R, I, T0, T) :-
    gm_at(T0, I, X), gm_is_main_verb(X), gm_w(R, I, W), gm_can_be_noun(W),
    I0 is I - 1, gm_at(T0, I0, P), gm_memberchk(P, [det, adj]),
    gm_noun_form_of(W, F), gm_set(I, T0, F, T).
% "We home school": a noun that can be an adverb, between a subject (or
% be/aux) and a finite verb, is the adverb.
gm_p_noun_adverb(R, I, T0, T) :-
    gm_at(T0, I, X), gm_is_noun(X), gm_w(R, I, W), gm_can_be_adverb(W),
    I0 is I - 1, gm_at(T0, I0, P), ( gm_is_subject(P) -> true ; gm_memberchk(P, [be, aux]) ),
    I1 is I + 1, gm_at(T0, I1, Y), gm_is_finite(Y),
    gm_set(I, T0, adv, T).
% "He put": a base verb with a past reading after a subject is the past.
gm_p_subject_base_past(R, I, T0, T) :-
    gm_at(T0, I, vb), gm_w(R, I, W), gm_has(W, vd),
    I0 is I - 1, gm_at(T0, I0, P), gm_is_subject(P),
    gm_set(I, T0, vd, T).

% --- participles, "enough", verbless clauses, do-questions ---------------------

gm_finite5(X) :- gm_memberchk(X, [vs, vp, vd, be, aux]).
% "the broken vase fell": a past before a noun is an adjective when the
% sentence has another finite verb.
gm_p_participle_adj(R, I, T0, T) :-
    gm_at(T0, I, vd), I1 is I + 1, gm_at(T0, I1, X), gm_is_noun(X),
    gm_skip_adverbs_back5(T0, I, D), gm_w(R, I, W),
    (   D > 0, D0 is D - 1, gm_at(T0, D0, P), gm_memberchk(P, [det, adj]) -> true
    ;   D > 0, D0 is D - 1, gm_at(T0, D0, P), gm_finite5(P), gm_w(R, D0, PW),
        \+ gm_memberchk(PW, [have, has, had, having, be, is, am, are, was, were, been, being,
                             get, gets, got, gotten, getting]),
        gm_table(participle_only, [W]) -> true
    ;   D =:= 0, gm_table(participle_only, [W])
    ),
    gm_tag_elsewhere(T0, 0, I, [vs, vp, vd, be, aux]),
    gm_set(I, T0, adj, T).
gm_skip_adverbs_back5(T, D0, D) :-
    ( D0 > 0, D1 is D0 - 1, gm_at(T, D1, adv) -> gm_skip_adverbs_back5(T, D1, D) ; D = D0 ).
% "big enough": an adjective.
gm_p_enough(R, I, T0, T) :-
    I1 is I + 1, gm_w(R, I1, enough), \+ gm_at(T0, I, adj), gm_w(R, I, W), gm_has(W, adj),
    gm_set(I, T0, adj, T).
% A sentence with no verb at all: the first noun after the subject (past
% modifiers) that can be a verb agreeing with it is the verb.
gm_p_verbless(R, T0, T) :-
    \+ ( gm_member(X, T0), gm_is_verbish(X) ),
    gm_first_pos(T0, 0, gm_is_subject, Subj),
    S1 is Subj + 1, gm_verbless_at(R, T0, Subj, S1, T).
gm_verbless_at(R, T0, Subj, I, T) :-
    R = r(_, _, N), I < N,
    I0 is I - 1, gm_at(T0, I0, P),
    (   gm_memberchk(P, [det, adj, conj, prep]) -> I1 is I + 1, gm_verbless_at(R, T0, Subj, I1, T)
    ;   gm_at(T0, I, X), gm_is_noun(X), gm_w(R, I, W), gm_can_be_verb(W)
    ->  gm_verb_form_of(W, F), gm_at(T0, Subj, ST),
        ( F == vs -> ST == n ; ST \== n ),
        gm_set(I, T0, F, T)
    ;   I1 is I + 1, gm_verbless_at(R, T0, Subj, I1, T)
    ).
gm_first_pos([X|Xs], K, G, P) :- ( call(G, X) -> P = K ; K1 is K + 1, gm_first_pos(Xs, K1, G, P) ).
% "does the ...": do as a noun before a subject is the verb.
gm_p_do_verb(R, I, T0, T) :-
    gm_w(R, I, W), gm_memberchk(W, [do, does, did]), gm_at(T0, I, X), gm_is_noun(X),
    I1 is I + 1, gm_at(T0, I1, Y), ( gm_is_subject(Y) -> true ; gm_memberchk(Y, [det, pn, n, npl]) ),
    gm_verb_form_of(W, F), gm_set(I, T0, F, T).

% A do-question: "(How many) X did the Y Z?"
gm_do_op(W) :- gm_memberchk(W, [do, does, did]).
gm_p_do_question(R, T0, T) :-
    R = r(_, _, N),
    gm_skip_adv_fwd(T0, 0, K0),
    (   gm_at(T0, K0, wh)
    ->  K1 is K0 + 1,
        ( gm_w(R, K1, MW), gm_memberchk(MW, [many, much]) -> K2 is K1 + 1 ; K2 = K1 ),
        (   K2 + 1 < N, gm_at(T0, K2, NX), gm_is_noun(NX), K3 is K2 + 1, gm_w(R, K3, DW), gm_do_op(DW)
        ->  Op = K3 ; Op = K2 )
    ;   Op = K0
    ),
    Op < N, gm_w(R, Op, OW), gm_do_op(OW),
    O1 is Op + 1, gm_first_subject_from(T0, O1, N, Subj),
    gm_dq_fix_last(R, T0, Subj, T1),
    S1 is Subj + 1, L is N - 1,
    gm_up(S1, L, gm_dq_det_noun(R), T1, T2),
    gm_dq_verb(R, T2, Subj, T3),
    gm_dq_promote(R, T3, Subj, T).
gm_skip_adv_fwd(T, K0, K) :- ( gm_at(T, K0, adv) -> K1 is K0 + 1, gm_skip_adv_fwd(T, K1, K) ; K = K0 ).
gm_first_subject_from(T, K, N, S) :-
    K < N, gm_at(T, K, X),
    ( ( gm_is_subject(X) ; gm_memberchk(X, [det, pn]) ) -> S = K ; K1 is K + 1, gm_first_subject_from(T, K1, N, S) ).
% "Does the soup taste good": the last two words are verb + adjective.
gm_dq_fix_last(R, T0, Subj, T) :-
    (   gm_at(T0, Subj, det), R = r(Ws, _, N),
        S1 is Subj + 1, gm_skip_adj_fwd(T0, S1, H), L is N - 1, L >= H + 2,
        gm_at(T0, L, XL), gm_is_main_verb(XL),
        \+ gm_main_between(T0, S1, L),
        L1 is L - 1, gm_at(T0, L1, XP), gm_is_noun(XP),
        gm_nth0(L1, Ws, WP), gm_has(WP, vb), gm_last(Ws, WL), gm_has(WL, adj)
    ->  gm_set(L1, T0, vb, Ta), gm_set(L, Ta, adj, T)
    ;   T = T0
    ).
gm_main_between(T, J, End) :- J < End, ( gm_at(T, J, X), gm_is_main_verb(X) -> true ; J1 is J + 1, gm_main_between(T, J1, End) ).
gm_dq_det_noun(R, K, T0, T) :-
    K0 is K - 1, gm_at(T0, K0, det), gm_at(T0, K, X), gm_is_main_verb(X), gm_w(R, K, W),
    ( gm_ends(W, s), \+ gm_has(W, n) -> gm_set(K, T0, npl, T) ; gm_set(K, T0, n, T) ).
gm_bare_verb_taker(W) :- gm_memberchk(W, [go, come, help, let, make, have, dare, see, hear, watch, feel]).
% The first main verb after the subject: base form, and a bare verb after
% it (not after go/help/...) is a noun or adjective.
gm_dq_verb(R, T0, Subj, T) :-
    R = r(_, _, N), S1 is Subj + 1,
    (   gm_first_main_from(T0, S1, N, V)
    ->  gm_w(R, V, VW),
        ( gm_at(T0, V, vd), gm_has(VW, vb) -> gm_set(V, T0, vb, T1) ; T1 = T0 ),
        V1 is V + 1,
        ( gm_bare_verb_taker(VW), gm_at(T1, V1, B), gm_memberchk(B, [vb, vp]) -> V2 = V1 ; V2 = V ),
        gm_w(R, V2, W2), V3 is V2 + 1,
        (   gm_at(T1, V2, B2), gm_memberchk(B2, [vb, vp]), gm_at(T1, V3, B3), gm_memberchk(B3, [vb, vp]),
            \+ gm_bare_verb_taker(W2), gm_w(R, V3, W3)
        ->  (   gm_has(W3, n) -> gm_set(V3, T1, n, T)
            ;   gm_has(W3, npl) -> gm_set(V3, T1, npl, T)
            ;   gm_has(W3, adj) -> gm_set(V3, T1, adj, T)
            ;   T = T1
            )
        ;   T = T1
        )
    ;   T = T0
    ).
gm_first_main_from(T, K, N, V) :-
    K < N, ( gm_at(T, K, X), gm_is_main_verb(X) -> V = K ; K1 is K + 1, gm_first_main_from(T, K1, N, V) ).
% No main verb after the subject: the first noun/adjective that can be a
% verb is the verb.
gm_dq_promote(R, T0, Subj, T) :-
    R = r(_, _, N), S1 is Subj + 1,
    (   gm_first_main_from(T0, S1, N, _) -> T = T0
    ;   (   gm_at(T0, Subj, det)
        ->  gm_skip_adj_fwd(T0, S1, H), ( H + 1 < N -> A is H + 1 ; A = S1 )
        ;   A = S1
        ),
        ( gm_dq_promote_at(R, T0, A, T) -> true ; T = T0 )
    ).
gm_dq_promote_at(R, T0, I, T) :-
    R = r(_, _, N), I < N,
    (   gm_at(T0, I, X), ( gm_is_noun(X) ; X == adj ), gm_w(R, I, W), gm_can_be_verb(W),
        I0 is I - 1, ( \+ gm_at(T0, I0, det) -> true ; I + 1 =:= N )
    ->  gm_verb_form_of(W, F), gm_set(I, T0, F, T)
    ;   I1 is I + 1, gm_dq_promote_at(R, T0, I1, T)
    ).

% --- perfect questions, participles after have, "did not", numbers -----------

gm_irregular_participle(W) :- gm_table(irregular_participle, [W]), !.
gm_participle_at(R, J) :- gm_w(R, J, W), ( gm_ends(W, ed) -> true ; W == been -> true ; gm_irregular_participle(W) ).
% "Has the dog eaten?": the participle after has/have + subject.
gm_p_has_question(R, T0, T) :-
    R = r(Ws, _, N),
    ( T0 = [wh|_] -> K1 = 1 ; K1 = 0 ),
    (   K1 =:= 1, ( gm_at(T0, 1, adv) -> true ; Ws = [_, W1|_], gm_memberchk(W1, [long, often, far, much]) )
    ->  K = 2 ; K = K1 ),
    gm_w(R, K, HW), gm_memberchk(HW, [has, have, had]),
    J1 is K + 1,
    (   gm_at(T0, J1, proo), gm_w(R, J1, PW), gm_memberchk(PW, [you, it]),
        J2 is K + 2, J3 is K + 3,
        ( gm_participle_at(R, J2) -> true ; gm_at(T0, J2, adv), gm_participle_at(R, J3) )
    ->  gm_set(J1, T0, pros, Ta) ; Ta = T0 ),
    ( gm_has_q_participle(R, Ta, J1, T) -> true ; T = Ta ).
gm_has_q_participle(R, Ta, J1, T) :-
    R = r(_, _, N),
    (   gm_at(Ta, J1, det)
    ->  J2b is J1 + 1, gm_skip_adj_num(Ta, J2b, Head), gm_skip_nouns(Ta, Head, N, J3b),
        J3b =\= Head, J4 = J3b
    ;   gm_at(Ta, J1, X), gm_memberchk(X, [pros, pro3, pn])
    ->  J2c is J1 + 1, gm_skip_pn(Ta, J2c, J4)
    ),
    ( gm_at(Ta, J4, adv), J4 + 1 < N -> J is J4 + 1 ; J = J4 ),
    J < N, \+ gm_at(Ta, J, vd), gm_w(R, J, W), gm_irregular_participle(W),
    gm_set(J, Ta, vd, T).
gm_skip_adj_num(T, J0, J) :- ( gm_at(T, J0, X), gm_memberchk(X, [adj, num, ord]) -> J1 is J0 + 1, gm_skip_adj_num(T, J1, J) ; J = J0 ).
gm_skip_nouns(T, J0, N, J) :- ( gm_at(T, J0, X), gm_is_noun(X), J0 + 1 < N -> J1 is J0 + 1, gm_skip_nouns(T, J1, N, J) ; J = J0 ).
gm_skip_pn(T, J0, J) :- ( gm_at(T, J0, pn) -> J1 is J0 + 1, gm_skip_pn(T, J1, J) ; J = J0 ).
% "has (not) gone": an irregular participle after have is the past.
gm_p_have_participle(R, I, T0, T) :-
    gm_w(R, I, W), gm_memberchk(W, [has, have, had, having]),
    gm_at(T0, I, X), gm_memberchk(X, [vs, vp, vd, vb, ving]),
    J0 is I + 1, \+ ( gm_w(R, J0, B), gm_memberchk(B, [better, best, rather]) ),
    ( ( gm_w(R, J0, not) ; gm_at(T0, J0, adv) ) -> J is J0 + 1 ; J = J0 ),
    gm_at(T0, J, Y), gm_memberchk(Y, [vp, vb, vs]), gm_w(R, J, PW), gm_irregular_participle(PW),
    gm_set(J, T0, vd, T).
% "did not walk": after do (+ adverbs) + not/never, with no main verb yet,
% a noun that can be a verb is the verb.
gm_p_do_not(R, Op, T0, T) :-
    gm_w(R, Op, OW), gm_do_op(OW), R = r(_, _, N),
    Op1 is Op + 1, gm_skip_adv_not(R, T0, Op1, J),
    J < N, gm_w(R, J, NW), gm_memberchk(NW, [not, never]),
    J1 is J + 1, gm_skip_adv_fwd(T0, J1, K), K < N,
    \+ gm_main_between(T0, Op1, N),
    gm_at(T0, K, X), gm_is_noun(X), gm_w(R, K, W), gm_can_be_verb(W),
    gm_verb_form_of(W, F), gm_set(K, T0, F, T).
gm_skip_adv_not(R, T, J0, J) :-
    ( gm_at(T, J0, adv), gm_w(R, J0, W), \+ gm_memberchk(W, [not, never]) -> J1 is J0 + 1, gm_skip_adv_not(R, T, J1, J) ; J = J0 ).
% "two hundred and five": number words in a run are numbers.
gm_number_word_at(R, I) :- I >= 0, gm_w(R, I, W), gm_has(W, num).
gm_p_number_run(R, I, T0, T) :-
    gm_number_word_at(R, I),
    I1 is I - 1, I2 is I - 2, J1 is I + 1, J2 is I + 2,
    (   gm_number_word_at(R, I1) -> true
    ;   gm_w(R, I1, C), I2 >= 0, gm_memberchk(C, [and, or, point]), gm_number_word_at(R, I2) -> true
    ;   gm_number_word_at(R, J1) -> true
    ;   gm_w(R, J1, C2), gm_memberchk(C2, [and, or, point]), gm_number_word_at(R, J2)
    ),
    gm_set(I, T0, num, T).
% A known name after a name joins it.
gm_p_name_name(R, I, T0, T) :-
    I0 is I - 1, gm_at(T0, I0, pn), gm_w(R, I, W), gm_has(W, pn),
    gm_at(T0, I, X),
    ( gm_is_noun(X) -> true ; gm_is_main_verb(X), gm_tag_elsewhere(T0, 0, I, [vs, vp, vb, vd, ving, be, aux]) ),
    gm_set(I, T0, pn, T).

% --- coordination, the comma opener, phrase heads, modals, "can" -----------------

% "... and closes the door": after and/or/but/nor, with a verb earlier, a
% noun or adjective before a determiner is a verb.
gm_p_coord_verb(R, I, T0, T) :-
    I0 is I - 1, gm_w(R, I0, C), gm_memberchk(C, [and, or, but, nor]), gm_at(T0, I0, conj),
    gm_at(T0, I, X), gm_memberchk(X, [n, npl, adj]), I1 is I + 1, gm_at(T0, I1, det),
    gm_prefix(I0, T0, Pre), gm_member(Y, Pre), gm_finite5(Y), !,
    gm_w(R, I, W),
    (   gm_has(W, vs) -> gm_set(I, T0, vs, T)
    ;   ( gm_has(W, vp) ; gm_has(W, vb) ) -> gm_set(I, T0, vp, T)
    ).
% "bought apples and pears": a second plural after "and" closing the clause.
gm_time_head(W) :- gm_memberchk(W, [summer, winter, spring, autumn, fall, year, week, month, morning,
                                    evening, afternoon, night, weekend, time, day, season]).
gm_time_follows(R, T, K) :-
    R = r(_, _, N), K1 is K + 1,
    (   K1 >= N -> true
    ;   gm_w(R, K1, W),
        (   gm_memberchk(W, [yesterday, today, tonight, tomorrow]) -> true
        ;   gm_memberchk(W, [this, last, next, every]) -> K2 is K + 2, gm_w(R, K2, H), gm_time_head(H)
        ;   gm_at(T, K1, prep)
        )
    ).
gm_p_coord_plural(R, W, T0, T) :-
    gm_time_follows(R, T0, W),
    gm_at(T0, W, vs), gm_w(R, W, Wd), gm_has(Wd, npl),
    W1 is W - 1, gm_w(R, W1, and), W2 is W - 2, gm_at(T0, W2, npl),
    W3 is W - 3, gm_at(T0, W3, X), gm_memberchk(X, [vd, vp]),
    gm_set(W, T0, npl, T).
% "Rain, she said, ...": a first word with a comma after it, before a
% clause with a subject and a verb, is a noun.
gm_p_comma_opener(R, T0, T) :-
    R = r([W0|_], m(_, Ms), N), gm_len(Ms, N), N >= 3, Ms = [true|_],
    gm_can_be_noun(W0), T0 = [X0|Rest],
    gm_member(S, Rest), ( gm_is_subject(S) -> true ; S == proo ), !,
    gm_member(F, Rest), gm_finite5(F), !,
    ( gm_is_main_verb(X0) -> gm_noun_form_of(W0, NF), gm_set(0, T0, NF, Ta) ; Ta = T0 ),
    ( gm_at(Ta, 1, proo), gm_w(R, 1, W1), gm_has(W1, pros) -> gm_set(1, Ta, pros, T) ; T = Ta ).

% resolve_phrase_heads.
gm_as_noun(W, X, F) :-
    ( gm_has(W, n) -> Sg = yes ; Sg = no ), ( gm_has(W, npl) -> Pl = yes ; Pl = no ),
    (   X == vs, Pl == yes -> F = npl
    ;   Sg == yes -> F = n
    ;   Pl == yes, gm_ends(W, s) -> F = npl
    ).
gm_ph_verbish(X) :- gm_memberchk(X, [vs, vp, vb, vd]).
% "did not walk the dog": the base verb, and a verb after it is a noun.
gm_ph_do_not(R, I, T0, T) :-
    gm_w(R, I, D), gm_do_op(D), I1 is I + 1, gm_w(R, I1, not),
    V is I + 2, \+ gm_at(T0, V, be), gm_w(R, V, VW), gm_has(VW, vb),
    gm_set(V, T0, vb, Ta), R = r(_, _, N), V1 is V + 1,
    (   \+ gm_bare_verb_taker(VW), V1 < N, gm_at(Ta, V1, X), gm_ph_verbish(X),
        gm_w(R, V1, W1), gm_as_noun(W1, X, F)
    ->  gm_set(V1, Ta, F, T) ; T = Ta ).
% After an article or possessive (and modifiers), a verb not before a
% noun is the head noun.
gm_ph_article_head(R, I, T0, T) :-
    gm_w(R, I, A), gm_memberchk(A, [a, an, the, my, your, his, its, our, their, every, another]),
    gm_at(T0, I, det), I1 is I + 1, gm_skip_adj_num(T0, I1, J),
    gm_at(T0, J, X), gm_ph_verbish(X),
    J1 is J + 1, \+ ( gm_at(T0, J1, Y), gm_memberchk(Y, [n, npl, pn, adj]) ),
    gm_w(R, J, W), gm_as_noun(W, X, F), gm_set(J, T0, F, T).
% "The rain gauge measures ...": det + nouns + a plural that can be a
% singular verb is that verb when its clause has no other.
gm_ph_subject_verb(R, J, T0, T) :-
    gm_at(T0, J, npl), gm_w(R, J, W), gm_has(W, vs), J0 is J - 1, gm_at(T0, J0, n),
    gm_skip_n_adj_back(T0, J0, D), D > 0, Start is D - 1, gm_at(T0, Start, det),
    (   Start =:= 0 -> true
    ;   S0 is Start - 1, ( gm_at(T0, S0, B), gm_memberchk(B, [conj, wh]) -> true ; gm_comma_after(R, S0) )
    ),
    R = r(_, _, N), K is J + 1, \+ gm_ph_other(R, T0, K, N),
    gm_set(J, T0, vs, T).
gm_skip_n_adj_back(T, D0, D) :-
    ( D0 > 0, D1 is D0 - 1, gm_at(T, D1, X), gm_memberchk(X, [n, adj]) -> gm_skip_n_adj_back(T, D1, D) ; D = D0 ).
gm_ph_other(R, T, K, N) :-
    K < N, \+ gm_at(T, K, conj),
    ( gm_at(T, K, X), gm_finite5(X) -> true ; gm_comma_after(R, K) -> fail ; K1 is K + 1, gm_ph_other(R, T, K1, N) ).

% "Can the dog swim?": a modal opener, its subject and a bare verb.
gm_p_modal_opener(R, T0, T) :-
    R = r([W0|_], _, N), gm_memberchk(W0, [can, could, will, would, should, must, may, might, shall]),
    T0 = [X0|_], X0 \== pn,
    ( gm_at(T0, 1, det) -> Subj = 2 ; Subj = 1 ), V is Subj + 1,
    gm_at(T0, V, VX), gm_w(R, V, VW),
    (   gm_memberchk(VX, [vb, vp]) -> true
    ;   VX == vd -> gm_base_equals_past(VW)
    ;   VX == n, V + 1 =:= N -> ( gm_has(VW, vb) -> true ; gm_has(VW, vp) )
    ),
    gm_at(T0, Subj, SX), gm_memberchk(SX, [pn, n, npl, pros, pro3]),
    ( X0 == aux -> true ; Subj =:= 2 ),
    gm_set(0, T0, aux, Ta), gm_set(V, Ta, vb, T).

% resolve_can: the modal, the verb "can" (put in cans) or the noun.
gm_p_can(R, I, T0, T) :-
    gm_w(R, I, can),
    (   I =:= 0, gm_at(T0, 1, X1), gm_memberchk(X1, [pros, pro3, npl])
    ->  gm_set(0, T0, aux, Ta),
        ( gm_at(Ta, 2, X2), gm_memberchk(X2, [vp, vb]) -> gm_set(2, Ta, vb, T) ; T = Ta )
    ;   I > 0, I0 is I - 1, gm_at(T0, I0, pn), I1 is I + 1, gm_at(T0, I1, be)
    ->  gm_set(I, T0, aux, T)
    ;   I =:= 0 -> fail
    ;   I0 is I - 1, gm_at(T0, I0, det) -> fail
    ;   I0 is I - 1, I2 is I - 2,
        ( I >= 2, gm_at(T0, I2, aux), gm_at(T0, I0, P), gm_memberchk(P, [pros, pro3]) -> true
        ; gm_at(T0, I0, aux) -> true ; gm_w(R, I0, to) )
    ->  I1 is I + 1, gm_at(T0, I1, Y), gm_memberchk(Y, [det, npl, n]), gm_set(I, T0, vb, T)
    ;   I0 is I - 1, ( gm_w(R, I0, PW), gm_memberchk(PW, [i, you, we, they]) -> true ; gm_at(T0, I0, npl) ),
        I1 is I + 1, ( gm_at(T0, I1, det) -> Obj is I + 2 ; Obj = I1 ),
        gm_at(T0, Obj, OX), gm_is_noun(OX), gm_w(R, Obj, OW), gm_food(OW),
        gm_set(I, T0, vp, T)
    ).
% "was broken by": after a form of be, a base verb with a past is the past.
gm_p_be_participle(R, I, T0, T) :-
    I0 is I - 1, gm_w(R, I0, B), gm_memberchk(B, [was, were, is, are, am, be, been, being]),
    gm_at(T0, I0, BX), gm_memberchk(BX, [be, aux, vb, ving]),
    gm_at(T0, I, X), gm_memberchk(X, [vb, vp]), gm_w(R, I, W), gm_has(W, vd),
    I1 is I + 1,
    (   \+ gm_at(T0, I1, _) -> true
    ;   gm_w(R, I1, by) -> true
    ;   gm_at(T0, I1, Y), gm_memberchk(Y, [prep, adv, conj]) -> true
    ;   I >= 2, gm_at(T0, I1, det)
    ),
    gm_set(I, T0, vd, T).
% "Birds clean their feathers": an adjective after a plural, before a
% determiner, with no verb before it, is the plural verb.
gm_p_adj_verb_after_plural(R, I, T0, T) :-
    gm_at(T0, I, adj), I0 is I - 1, gm_at(T0, I0, npl), I1 is I + 1, gm_at(T0, I1, det),
    \+ ( gm_prefix(I, T0, Pre), gm_member(Y, Pre), gm_finite5(Y) ),
    gm_w(R, I, W), gm_has(W, vp), gm_set(I, T0, vp, T).
