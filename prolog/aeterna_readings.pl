% Aeterna's readings by rule: what a sentence means when its words do not
% say it plainly. Five kinds, each from the tables in
% aeterna_reading_tables.pl:
%
%   idioms             "Ana bit the bullet." -> "Ana faced something
%                      unpleasant without more delay. 'Bit the bullet' is an
%                      idiom; it is not meant literally."
%   figurative         similes, comparisons, exaggerations, metaphors, and
%                      a remark that the context makes sarcastic
%   word_senses        "Tom sat on the bank and fished." -> "Here, 'bank'
%                      means the land beside a river."
%   control            "Ana asked Tom to call." -> "Tom is the one expected
%                      to call."
%   pronoun_reference  "Ana thanked Tom because he had been so helpful." ->
%                      "'He' refers to Tom. ..."
%
% Until 2026-12-28 Intellectus, the model, learned these from its corpus;
% the owner moved them into rules, so a reading here is worked out, not
% guessed, and the model no longer trains on them. The wording is the
% corpus's, so the model's held-out set scores the rules too.
%
% aeterna_reading(+Context, +Input, -Reading)
% aeterna_reading(+Context, +Input, -Family, -Reading)
% aeterna_reading_family(+Context, +Input, -Family)
% aeterna_reading_said(+Context, +Input, -Said): the reading in Aeterna's mouth
% aeterna_reading_meaning(+Previous, +Input, -Reply): "What does that mean?"
%   Context is '' or the text before Input (only a sarcastic remark reads
%   it). Fails when no rule reads the sentence: a question, a sentence
%   with nothing of the five in it, or one the tables do not settle.
%
% Requires aeterna_reading_tables.pl. Portable ISO Prolog.

aeterna_reading(Context, Input, Reading) :-
    aeterna_reading(Context, Input, _, Reading).

% The family alone, for "why?".
aeterna_reading_family(Context, Input, Family) :-
    aeterna_reading(Context, Input, Family, _).

aeterna_reading(Context, Input, Family, Reading) :-
    rd_reading(Context, Input, Family, Toks),
    rd_render(Toks, Reading).

% The reading as Aeterna says it to the user: the user's own "I", "my",
% "me", "we" become "you", "your" ("My brother bit the bullet." -> "Your
% brother faced something unpleasant ..."). The reading above keeps the
% user's words, as the corpus does.
aeterna_reading_said(Context, Input, Said) :-
    rd_reading(Context, Input, _, Toks),
    rd_to_user(Toks, Toks2),
    rd_render(Toks2, Said).

% aeterna_reading_meaning(+Previous, +Input, -Reply): "What does that
% mean?" after a reading that named an idiom, or "What does 'hit the
% sack' mean?": what the idiom means, in its base form ("To hit the sack
% means to go to bed. It is an idiom; the words are not meant
% literally."). Fails for any other turn.
aeterna_reading_meaning(Previous, Input, Reply) :-
    rd_tokens(Input, Ts0), rd_lows(Ts0, Ws0),
    ( rd_append(Ws, ['?'], Ws0) -> true ; Ws = Ws0 ),
    rd_asks_meaning(Ws, Asked),
    (   Asked = [] -> rd_tokens(Previous, Ps), rd_lows(Ps, Words)
    ;   Words = Asked
    ),
    rd_idiom_named(Words, Base, MBase), !,
    rd_append_all([['To'], Base, [means, to], MBase,
                   ['.', it, is, an, idiom, ';', the, words, are, not, meant, literally, '.']], Toks),
    rd_render(Toks, Reply).

rd_asks_meaning([what, does, X, mean], []) :- rd_member(X, [that, it, this]), !.
rd_asks_meaning([what, do, you, mean], []) :- !.
rd_asks_meaning([what, is, meant, by|Ws], Ws) :- Ws = [_|_], !.
rd_asks_meaning([what, does|Ws0], Ws) :- rd_append(Ws, [mean], Ws0), Ws = [_, _|_].

% An idiom in any of its forms among Words.
rd_idiom_named(Words, Base, MBase) :-
    rd_idiom(Base, Past, MBase, _, _),
    rd_idiom_form(Base, Past, _, Form),
    rd_append(_, Rest, Words), rd_append(Form, _, Rest), !.

rd_reading(Context, Input, Family, Toks) :-
    rd_tokens(Input, Ts),
    rd_tokens(Context, Cs),
    rd_statement(Ts),
    rd_read(Cs, Ts, Family, Toks), !.

% First person to second; a verb that agrees with "I" goes with it.
rd_to_user([], []).
rd_to_user([W, V|Ws], [you, V2|Us]) :-
    rd_low_atom(W, i), rd_low_atom(V, LV), rd_i_verb(LV, V2), !,
    rd_to_user(Ws, Us).
rd_to_user([W|Ws], [U|Us]) :-
    atom(W), rd_low_atom(W, L), rd_second(L, U), !,
    rd_to_user(Ws, Us).
rd_to_user([W|Ws], [W|Us]) :- rd_to_user(Ws, Us).

rd_i_verb(am, are).
rd_i_verb(was, were).

rd_second(i, you). rd_second(me, you). rd_second(my, your). rd_second(mine, yours).
rd_second(myself, yourself). rd_second(we, you). rd_second(us, you). rd_second(our, your).
rd_second(ours, yours). rd_second(ourselves, yourselves).
rd_second('i\'m', 'you\'re'). rd_second('i\'ve', 'you\'ve'). rd_second('i\'d', 'you\'d').
rd_second('i\'ll', 'you\'ll'). rd_second('we\'re', 'you\'re'). rd_second('we\'ve', 'you\'ve').

% A statement: no question mark, and it ends as a sentence does.
rd_statement(Ts) :-
    \+ rd_member(t(_, '?'), Ts),
    rd_last(Ts, t(_, E)), rd_member(E, ['.', '!']).

% The order matters: the most specific shapes first.
rd_read(Cs, Ts, figurative, R) :- rd_sarcastic(Cs, Ts, R).
rd_read([], Ts, pronoun_reference, R) :- rd_reference(Ts, R).
rd_read([], Ts, control, R) :- rd_control(Ts, R).
rd_read([], Ts, idioms, R) :- rd_idiom_reading(Ts, R).
rd_read([], Ts, figurative, R) :- rd_figure(Ts, R).
rd_read([], Ts, word_senses, R) :- rd_word_sense(Ts, R).

% ============================================================================
% Idioms
% ============================================================================

rd_idiom_reading(Ts, R) :-
    rd_idiom(Base, Past, MBase, MPast, Lit),
    rd_idiom_form(Base, Past, Form, Words),
    rd_find(Ts, Words, Pre, Span, Post),
    rd_form_fits(Form, Pre),
    !,
    rd_body(Post, Rest),
    rd_lows(Rest, RestL),
    (   Form = past, rd_literal_use(Past, RestL, Lit1)
    ->  rd_origs(Pre, P), rd_append(P, Lit1, R0), rd_append(R0, ['.'], R)
    ;   Rest = [t(_, W)|_], Lit = yes, rd_literal_cue(Base, W)
    ->  rd_gloss(MBase, G),
        rd_origs(Pre, P), rd_origs(Span, S), rd_origs(Rest, Q),
        rd_append_all([P, S, Q, ['.', the, words, are, meant, literally, here, ',', not, as,
                                  the, idiom, for], G, ['.']], R)
    ;   (   Form = past, rd_last(Pre, t(_, H)), rd_member(H, [has, have, had])
        ->  MForm = part        % "has hit the sack": "has gone to bed"
        ;   MForm = Form
        ),
        rd_meaning_form(MForm, MBase, MPast, M),
        rd_quote_span(Span, Quote),
        rd_origs(Pre, P), rd_origs(Rest, Q),
        (   rd_main_clause(Form, Pre)
        ->  (   Lit = yes
            ->  rd_append_all([P, [most, likely], M, Q, ['.', Quote, is, an, idiom, here, ',', though,
                                                      it, could, also, be, meant, literally, '.']], R)
            ;   rd_append_all([P, M, Q, ['.', Quote, is, an, idiom, ';', it, is, not, meant,
                                         literally, '.']], R)
            )
        ;   rd_append_all([P, M, Q, ['.', Quote, is, an, idiom, '.']], R)
        )
    ).
rd_idiom_reading(Ts, R) :-
    rd_thing_idiom(I0, M0, _),
    (   I = I0, M = M0
    ;   I0 = [V0|IT], rd_present(V0, V1), I = [V1|IT],
        M0 = [W0|MT], rd_present(W0, W1), M = [W1|MT]
    ),
    rd_find(Ts, I, Pre, Span, Post),
    rd_np(Pre), !,
    rd_body(Post, Rest),
    rd_quote_span(Span, Quote),
    rd_origs(Pre, P), rd_origs(Rest, Q),
    (   rd_plural_np(Pre), M = [C|MT], rd_plural_be(C, C2) -> M2 = [C2|MT]
    ;   M2 = M
    ),
    rd_append_all([P, M2, Q, ['.', Quote, is, an, idiom, ';', it, is, not, meant, literally, '.']], R).

% The idiom's words in one form: base, third (person singular), past,
% part(iciple) or ing.
rd_idiom_form(Base, _, base, Base).
rd_idiom_form([V|T], _, third, [V3|T]) :- rd_third(V, V3).
rd_idiom_form(_, Past, past, Past).
rd_idiom_form([V|T], [P|_], part, [Pt|T]) :- rd_participle(V, Pt), Pt \== P.
rd_idiom_form([V|T], _, ing, [Vi|T]) :- rd_ing(V, Vi).

% A form fits what comes before it: the base after a modal or "to", a
% participle after "has", the past and third person after a subject.
rd_form_fits(base, Pre) :- rd_cue_word(Pre, W), rd_base_cue(W).
rd_form_fits(part, Pre) :- rd_cue_word(Pre, W), rd_member(W, [has, have, had]).
rd_form_fits(ing, Pre) :- rd_cue_word(Pre, W), rd_member(W, [is, are, was, were, am, been, be]).
rd_form_fits(past, Pre) :- \+ ( rd_cue_word(Pre, W), rd_base_cue(W) ).
rd_form_fits(third, Pre) :- \+ ( rd_cue_word(Pre, W), rd_base_cue(W) ).

% The last word before the verb that is not an adverb ("will never rock").
rd_cue_word(Pre, W) :-
    rd_append(_, [t(_, W)|Advs], Pre), \+ rd_adverb(W),
    \+ ( rd_member(t(_, A), Advs), \+ rd_adverb(A) ), !.

rd_adverb(W) :- rd_member(W, [not, never, always, often, just, still, also, already, finally, really,
                              sometimes, usually, soon, once, again, even, ever, only, probably]), !.
rd_adverb(W) :- atom_chars(W, Cs), rd_append([_, _, _|_], [l, y], Cs),
                \+ rd_member(W, [family, lovely, friendly, lonely, ugly, silly, holy, belly, jelly, fly, rally]).

rd_base_cue(W) :-
    rd_member(W, [will, would, might, may, can, could, should, must, shall, to, do, does, did,
                  let, cannot, 'didn\'t', 'doesn\'t', 'don\'t', 'won\'t']).

% A plain statement about its subject: the subject, then the idiom.
rd_main_clause(Form, Pre) :- rd_member(Form, [past, third]), rd_np(Pre).

rd_meaning_form(base, MBase, _, MBase).
rd_meaning_form(past, _, MPast, MPast).
rd_meaning_form(third, [V|T], _, [V3|T]) :- rd_third(V, V3).
rd_meaning_form(part, [V|T], _, [Vp|T]) :- rd_participle(V, Vp).
rd_meaning_form(ing, [V|T], _, [Vi|T]) :- rd_ing(V, Vi).

% "reveal a secret" -> "revealing a secret": what the idiom is the idiom for.
rd_gloss([V|T], [Vi|T]) :- rd_ing(V, Vi).

% ============================================================================
% Figures of speech
% ============================================================================

rd_figure(Ts, R) :-               % simile: "as brave as a lion"
    rd_simile(Adj, Thing, Deg, Gloss),
    rd_article(Thing, A),
    ( Like = [A, Thing] ; rd_plural(Thing, Things), Like = [Things] ),
    rd_append([as, Adj, as], Like, Words),
    rd_find(Ts, Words, Pre, _, Post), !,
    rd_body(Post, Rest), rd_origs(Pre, P), rd_origs(Rest, Q),
    rd_append_all([P, [Deg, Gloss], Q, ['.', this, is, a, simile, ',', not, a, literal,
                                       description, '.']], R).
rd_figure(Ts, R) :-               % comparison: "runs like the wind"
    rd_like(V3, Like, [V3|Means]),
    rd_find(Ts, Like, Pre, _, Post),
    rd_last(Pre, t(_, V)), rd_third_of(V3, B), rd_verb_form(B, V), !,
    rd_body(Post, Rest), rd_origs(Pre, P), rd_origs(Rest, Q),
    rd_append_all([P, Means, Q, ['.', this, is, a, comparison, ',', not, a, literal,
                                 description, '.']], R).
rd_figure(Ts, R) :-               % exaggeration
    rd_hyper(I, M, Ex),
    rd_find(Ts, I, Pre, _, Post), !,
    rd_body(Post, Rest), rd_origs(Pre, P), rd_origs(Rest, Q),
    rd_quote_words(Ex, Quote),
    rd_append_all([P, M, Q, ['.', Quote, is, an, exaggeration, ',', not, meant, literally, '.']], R).
rd_figure(Ts, R) :-               % metaphor of a place or thing: "the office was a zoo"
    rd_metaphor([N, _|Fig], [N|M0]),
    rd_copula(C),
    rd_find(Ts, [N, C|Fig], Pre, _, Post), !,
    ( M0 = [C0|G], rd_copula(C0) -> M = [C|G] ; M = M0 ),
    rd_body(Post, Rest), rd_origs(Pre, P), rd_origs(Rest, Q),
    rd_append_all([P, [N|M], Q, ['.', this, is, a, metaphor, ',', not, a, literal,
                                 description, '.']], R).
rd_figure(Ts, R) :-               % said of a person: "a night owl"
    rd_person_metaphor([V|Fig], [M3|MT]),
    rd_find(Ts, [V0|Fig], Pre, _, Post),
    rd_tense_of(V, V0, Tense),
    rd_np(Pre), !,
    rd_third_of(M3, MB),
    ( Tense = past -> rd_past(MB, MV) ; MV = M3 ),
    rd_body(Post, Rest), rd_origs(Pre, P), rd_origs(Rest, Q),
    rd_append_all([P, [MV|MT], Q, ['.', this, is, a, figure, of, speech, ',', not, a, literal,
                                   description, '.']], R).

% A remark the context makes sarcastic, or not.
rd_sarcastic(Cs, Ts, R) :-
    rd_sarcasm(Bad, Good, Remark, RBad, RGood),
    rd_lows(Ts, L),
    rd_names_match(Remark, L, Ts, Name),
    !,
    (   Cs == []
    ->  R = [without, context, ',', the, remark, could, be, sincere, or, sarcastic, '.',
             the, intended, meaning, is, unclear, '.']
    ;   rd_lows(Cs, CL),
        (   rd_subst_x(Bad, Name, B), rd_lows_of(B, CL) -> rd_subst_x(RBad, Name, R)
        ;   rd_subst_x(Good, Name, G), rd_lows_of(G, CL) -> rd_subst_x(RGood, Name, R)
        )
    ).

% The remark's words, x standing for the one name it holds.
rd_names_match([], [], [], _).
rd_names_match([x|Ws], [_|Ls], [t(O, _)|Ts], O) :- !, rd_name(O), rd_names_match(Ws, Ls, Ts, O).
rd_names_match([W|Ws], [L|Ls], [_|Ts], N) :- rd_low_atom(W, L), rd_names_match(Ws, Ls, Ts, N).

rd_subst_x([], _, []).
rd_subst_x([x|T], N, [N|R]) :- !, rd_subst_x(T, N, R).
rd_subst_x([W|T], N, [W|R]) :- rd_subst_x(T, N, R).

rd_lows_of(Ws, Ls) :- rd_low_all(Ws, Ls).
rd_low_all([], []).
rd_low_all([W|Ws], [L|Ls]) :- rd_low_atom(W, L), rd_low_all(Ws, Ls).

% ============================================================================
% Words with two senses
% ============================================================================

rd_word_sense(Ts, R) :-
    rd_sense(W, _, A, B, _, _),
    rd_find(Ts, [W], Pre, _, _),
    rd_noun_place(W, Pre), !,
    \+ rd_find(Ts, [you, to], _, _, _),      % a request ("I need you to move the plant")
    rd_lows(Ts, L),
    ( rd_member(C, L), rd_sense_cue(W, a, C) -> HasA = yes ; HasA = no ),
    ( rd_member(C2, L), rd_sense_cue(W, b, C2) -> HasB = yes ; HasB = no ),
    rd_quote_words([W], Q),
    (   HasA = yes, HasB = no -> rd_append_all([[here, ',', Q, means], A, ['.']], R)
    ;   HasA = no, HasB = yes -> rd_append_all([[here, ',', Q, means], B, ['.']], R)
    ;   HasA = no, HasB = no,
        rd_simple_object(Pre),                % "Felix found a bat in the shed."
        rd_append_all([[Q, has, two, possible, meanings, here, ':', either], A, [',', or], B,
                       ['.', the, sentence, does, not, make, clear, which, '.']], R)
    ).

% An object in a plain clause: a subject, one verb, then the word ("Ana
% went to the bank"), not a subject itself ("The date had all the magic of
% a classified ad") or a word deep in a longer sentence.
rd_simple_object(Pre) :-
    rd_append(X, [t(_, V)|Mid], Pre), rd_np(X), ( rd_copula(V) ; \+ rd_function_word(V) ), !,
    \+ ( rd_member(t(_, W), Mid),
         \+ rd_member(W, [to, at, about, on, in, the, a, an, new, old, worried, my, his, her,
                          their, our, your]) ).

% The word is a noun here: after a determiner or an adjective, or (a season,
% a pair of glasses) right after a verb.
rd_noun_place(W, Pre) :-
    rd_last(Pre, t(_, C)), rd_sense_cue(W, _, C), !.
rd_noun_place(_, Pre) :-
    rd_last(Pre, t(_, D)),
    rd_member(D, [the, a, an, my, your, his, her, our, their, this, that, new, old, broken, its]), !.
rd_noun_place(W, Pre) :-
    rd_member(W, [spring, glasses]),
    rd_last(Pre, t(_, V)), \+ rd_member(V, [to, will, would, can, could, might, must]).

% ============================================================================
% Control: who does what the verb asks for
% ============================================================================

rd_control(Ts, R) :-
    rd_append(X, [t(_, V)|T1], Ts),
    rd_np(X),
    rd_control_verb(B, Who, Role),
    rd_finite(B, V),
    rd_append(Y, [t(_, to)|VP0], T1),
    rd_object(Y), !,
    rd_body(VP0, VP), VP \== [],
    ( Who = object -> rd_doer(Y, D, d(Be, One)) ; rd_doer(X, D, d(Be, One)) ),
    rd_origs(VP, Q),
    rd_append_all([D, [Be, the, One], Role, Q, ['.']], R).
rd_control(Ts, R) :-              % "Grace promised to call": no one else to do it
    rd_append(X, [t(_, V), t(_, to)|VP0], Ts),
    rd_np(X), rd_control_verb(B, subject, Role), rd_finite(B, V), !,
    rd_body(VP0, VP), VP \== [],
    rd_doer(X, D, d(Be, One)), rd_origs(VP, Q),
    rd_append_all([D, [Be, the, One], Role, Q, ['.']], R).
rd_control(Ts, R) :-              % "N is eager to please" / "N is easy to please"
    rd_append(X, [t(_, C), t(_, Adj), t(_, to), t(_, V), t(_, '.')], Ts),
    rd_member(C, [is, was]), rd_np(X), !,
    rd_origs(X, N0), rd_inner(N0, N),
    (   rd_doer_adj(Adj, G0)
    ->  rd_tensed(C, G0, G),
        rd_append_all([N0, [C, the, one, doing, it, '.'], N, G, [V, others, '.']], R)
    ;   rd_target_adj(Adj, G0),
        rd_tensed(C, G0, G),
        rd_append_all([N0, [C, the, one, it, C, done, to, '.'], G, [V], N, ['.']], R)
    ).

% "wants to" / "it is easy to", put in the sentence's tense.
rd_tensed(is, G, G).
rd_tensed(was, G0, G) :- rd_past_words(G0, G).
rd_past_words([], []).
rd_past_words([is|T], [was|R]) :- !, rd_past_words(T, R).
rd_past_words([wants|T], [wanted|R]) :- !, rd_past_words(T, R).
rd_past_words([W|T], [W|R]) :- rd_past_words(T, R).

% A finite form of the verb: "asked", "asks" (not the bare "ask", which a
% question or an order would use).
rd_finite(B, V) :- rd_past(B, V).
rd_finite(B, V) :- rd_third(B, V).

% Who is the one doing it, said to the user: "me" is "you".
rd_doer([t(_, me)], [you], d(are, one)) :- !.
rd_doer([t(_, i)], [you], d(are, one)) :- !.
rd_doer([t(_, him)], [he], d(is, one)) :- !.
rd_doer([t(_, her)], [she], d(is, one)) :- !.
rd_doer([t(_, us)], [you], d(are, ones)) :- !.
rd_doer([t(_, we)], [you], d(are, ones)) :- !.
rd_doer([t(_, them)], [they], d(are, ones)) :- !.
rd_doer([t(_, they)], [they], d(are, ones)) :- !.
rd_doer([t(_, you)], [you], d(are, one)) :- !.
rd_doer(Np, D, d(are, ones)) :- rd_plural_np(Np), !, rd_origs(Np, D).
rd_doer(Np, D, d(is, one)) :- rd_origs(Np, D).

% A plural noun phrase: a determiner and a plural noun ("the students"),
% never a name ("Jonas").
rd_plural_np([t(_, Det)|T]) :-
    rd_member(Det, [the, my, your, his, her, our, their, these, those, some, many, all]),
    rd_last(T, t(_, N)), rd_plural_noun(N).

% A noun phrase inside a sentence: "The puzzle" is "the puzzle" there.
rd_inner([D|T], [L|T]) :- rd_low_atom(D, L), rd_member(L, [the, a, an, my, your, his, her, our, their, this, that, these, those]), !.
rd_inner(N, N).

rd_object(Y) :- rd_np(Y), !.
rd_object([t(_, P)]) :- rd_member(P, [me, him, her, us, them, you]).

% ============================================================================
% Pronoun reference
% ============================================================================

rd_reference(Ts, R) :-            % people: the meaning decides
    rd_ref(Head, Clause, Ans),
    rd_pronoun(P, Be),
    (   rd_append_all([Head, Clause, ['.']], Pat), rd_match(Pat, Ts, P, Be, X, Y)
    ;   rd_append(H0, [because], Head),
        rd_append_all([[because], Clause, [','], H0, ['.']], Pat), rd_match(Pat, Ts, P, Be, X, Y)
    ), !,
    rd_quote_words([P], Q),
    rd_ref_reading(Ans, Head, Clause, X, Y, Q, R).
rd_reference(Ts, R) :-            % things: the adjective decides
    rd_lows(Ts, L),
    (   rd_append([the|A], [did, not, fit|T1], L), rd_member(In, [in, into, inside]),
        T1 = [In, the|T2], rd_append(B, [because, it, was, too, Adj, '.'], T2),
        rd_size(Adj, Which), Mid = [did, not, fit, In, the], Deg = too
    ;   rd_append([the|A], [would, not, go, through, the|T2], L),
        rd_append(B, [because, it, was, too, Adj, '.'], T2),
        rd_size(Adj, Which), Mid = [would, not, go, through, the], Deg = too
    ;   rd_append([the|A], [broke, the|T2], L),
        rd_append(B, [because, it, was, D0, Adj, '.'], T2), rd_member(D0, [so, too, very]),
        rd_breaks(Adj, Which), Mid = [broke, the], Deg = D0
    ),
    A = [_|_], B = [_|_], !,
    ( Which = first -> Ref = A ; Ref = B ),
    rd_append_all([['\'it\'', refers, to, the], Ref, ['.', the, sentence, means, that, the], A,
                   Mid, B, [because, the], Ref, [was, Deg, Adj, '.']], R).
rd_reference(Ts, R) :-            % a person and a thing: "it" cannot be the person
    rd_append(N, [t(_, could), t(_, not), t(_, V), t(_, the), t(_, Thing), t(_, because)|Cl], Ts),
    rd_lift_verb(V), rd_np(N), !,
    rd_origs(N, Name),
    (   Cl = [t(_, it), t(_, was), t(_, too), t(_, Adj), t(_, '.')], rd_lifts(Adj, thing)
    ->  rd_append_all([['\'it\'', refers, to, the, Thing, '.', the, sentence, means, that], Name,
                       [could, not, V, the, Thing, because, the, Thing, was, too, Adj, '.']], R)
    ;   Cl = [t(_, P), t(_, was), t(_, too), t(_, Adj), t(_, '.')],
        rd_member(P, [he, she]), rd_lifts(Adj, person),
        rd_quote_words([P], Q),
        rd_append_all([[Q, refers, to], Name, ['.', the, sentence, means, that], Name,
                       [could, not, V, the, Thing, because], Name, [was, too, Adj, '.']], R)
    ).

rd_pronoun(she, was).
rd_pronoun(he, was).
rd_pronoun(they, were).

% rd_match(+Pattern, +Tokens, +P, +Be, -X, -Y): x and y are noun phrases
% (lists of original words), p the pronoun and be its "was".
rd_match(Pat, Ts, P, Be, X, Y) :- rd_match_(Pat, Ts, P, Be, X, Y).
rd_match_([], [], _, _, _, _).
rd_match_([x|Ps], Ts, P, Be, X, Y) :- !, rd_np_prefix(Ts, X, Rest), rd_match_(Ps, Rest, P, Be, X, Y).
rd_match_([y|Ps], Ts, P, Be, X, Y) :- !, rd_np_prefix(Ts, Y, Rest), X \== Y, rd_match_(Ps, Rest, P, Be, X, Y).
rd_match_([p|Ps], [t(_, P)|Ts], P, Be, X, Y) :- !, rd_match_(Ps, Ts, P, Be, X, Y).
rd_match_([be|Ps], [t(_, Be)|Ts], P, Be, X, Y) :- !, rd_match_(Ps, Ts, P, Be, X, Y).
rd_match_([W|Ps], [t(_, L)|Ts], P, Be, X, Y) :- rd_low_atom(W, L), rd_match_(Ps, Ts, P, Be, X, Y).

% A noun phrase at the front of Ts, bound once: a name, or "the"/"my" and a
% noun. Bound already (x the second time), it must be the same words.
rd_np_prefix(Ts, X, Rest) :- nonvar(X), !, rd_origs_prefix(X, Ts, Rest).
rd_np_prefix([t(O, L)|Rest], [O], Rest) :- rd_name(O), \+ rd_function_word(L).
rd_np_prefix([t(_, Dl), t(N, Nl)|Rest], [Dl, N], Rest) :-
    rd_member(Dl, [the, a, an, my, your, his, her, our, their]), \+ rd_function_word(Nl).

rd_origs_prefix([], Ts, Ts).
rd_origs_prefix([O|Os], [t(O2, _)|Ts], Rest) :- rd_low_atom(O, L), rd_low_atom(O2, L), rd_origs_prefix(Os, Ts, Rest).

rd_ref_reading(Ans, Head, Clause, X, Y, Q, Rd) :-
    ( Ans = x ; Ans = y ), !,
    ( Ans = x -> Ref = X ; Ref = Y ),
    rd_fill(Head, X, Y, Ref, H), rd_fill(Clause, X, Y, Ref, C),
    rd_append_all([[Q, refers, to], Ref, ['.', the, sentence, means, that], H, C, ['.']], Rd).
rd_ref_reading(likely(A), Head, Clause, X, Y, Q, Rd) :- !,
    ( A = x -> Ref = X ; Ref = Y ),
    rd_fill(Head, X, Y, Ref, H), rd_fill(Clause, X, Y, Ref, C),
    rd_append_all([[Q, most, likely, refers, to], Ref, ['.', the, sentence, probably, means, that],
                   H, C, ['.']], Rd).
rd_ref_reading(either, _, [_|Tail], X, Y, Q, Rd) :-
    rd_fill(Tail, X, Y, [x], T),
    rd_append_all([[Q, could, refer, to, either], X, [or], Y, ['.', the, sentence, does, not,
                   make, clear, who], T, ['.']], Rd).

% A pattern's words with x, y and p filled in ("be" is "was").
rd_fill([], _, _, _, []).
rd_fill([T|Ts], X, Y, P, R) :-
    (   T == x -> rd_append(X, R1, R)
    ;   T == y -> rd_append(Y, R1, R)
    ;   T == p -> rd_append(P, R1, R)
    ;   T == be -> R = [was|R1]
    ;   R = [T|R1]
    ),
    rd_fill(Ts, X, Y, P, R1).

% ============================================================================
% Words
% ============================================================================

% rd_third(Base, Third), rd_past(Base, Past), rd_participle, rd_ing.
rd_third(be, is) :- !.
rd_third(have, has) :- !.
rd_third(do, does) :- !.
rd_third(go, goes) :- !.
rd_third(B, T) :-
    atom_chars(B, Cs),
    (   rd_append(_, [s], Cs) -> rd_suffix(B, es, T)
    ;   rd_append(_, [x], Cs) -> rd_suffix(B, es, T)
    ;   rd_append(_, [z], Cs) -> rd_suffix(B, es, T)
    ;   rd_append(_, [o], Cs) -> rd_suffix(B, es, T)
    ;   rd_append(_, [c, h], Cs) -> rd_suffix(B, es, T)
    ;   rd_append(_, [s, h], Cs) -> rd_suffix(B, es, T)
    ;   rd_append(S, [C, y], Cs), \+ rd_vowel(C) -> rd_append(S, [C, i, e, s], Ts), atom_chars(T, Ts)
    ;   rd_suffix(B, s, T)
    ).

% The base of a third-person form (the tables give "runs", "stays").
rd_third_of(is, be) :- !.
rd_third_of(has, have) :- !.
rd_third_of(T, B) :-
    atom_chars(T, Cs),
    (   rd_append(S, [C, i, e, s], Cs), \+ rd_vowel(C) -> rd_append(S, [C, y], Bs)
    ;   rd_append(S, [E1, E2, e, s], Cs), rd_member([E1, E2], [[s, h], [c, h]]) -> rd_append(S, [E1, E2], Bs)
    ;   rd_append(S, [E, e, s], Cs), rd_member(E, [s, x, z, o]) -> rd_append(S, [E], Bs)
    ;   rd_append(Bs, [s], Cs)
    ),
    atom_chars(B, Bs).

rd_past(B, P) :- rd_irregular(B, P, _), !.
rd_past(B, P) :- rd_regular(B, ed, P).
rd_participle(B, P) :- rd_irregular(B, _, P), !.
rd_participle(B, P) :- rd_regular(B, ed, P).

rd_ing(B, I) :-
    atom_chars(B, Cs),
    (   rd_append(S, [i, e], Cs) -> rd_append(S, [y, i, n, g], Is)
    ;   rd_append(S, [C, e], Cs), C \== e, C \== o, C \== y, S \== [] -> rd_append(S, [C, i, n, g], Is)
    ;   rd_doubling(B, Cs, L) -> rd_append(Cs, [L, i, n, g], Is)
    ;   rd_append(Cs, [i, n, g], Is)
    ),
    atom_chars(I, Is).

rd_regular(B, ed, P) :-
    atom_chars(B, Cs),
    (   rd_append(_, [e], Cs) -> rd_append(Cs, [d], Ps)
    ;   rd_append(S, [C, y], Cs), \+ rd_vowel(C) -> rd_append(S, [C, i, e, d], Ps)
    ;   rd_doubling(B, Cs, L) -> rd_append(Cs, [L, e, d], Ps)
    ;   rd_append(Cs, [e, d], Ps)
    ),
    atom_chars(P, Ps).

% A short verb ending consonant, vowel, consonant doubles its last letter
% (drop, dropping); so do the two-syllable verbs in rd_doubles.
rd_doubling(B, Cs, L) :-
    rd_append(_, [C1, V, L], Cs),
    \+ rd_vowel(C1), rd_vowel(V), \+ rd_vowel(L), \+ rd_member(L, [w, x, y]),
    (   rd_doubles(B) -> true
    ;   rd_vowel_groups(Cs, 1)
    ).

rd_vowel_groups(Cs, N) :- rd_vg(Cs, out, 0, N).
rd_vg([], _, N, N).
rd_vg([C|Cs], S, N0, N) :-
    (   rd_vowel(C) -> ( S = out -> N1 is N0 + 1 ; N1 = N0 ), rd_vg(Cs, in, N1, N)
    ;   rd_vg(Cs, out, N0, N)
    ).

rd_vowel(a). rd_vowel(e). rd_vowel(i). rd_vowel(o). rd_vowel(u).

rd_suffix(B, S, T) :- atom_concat(B, S, T).

% Any form of a verb.
rd_verb_form(B, B).
rd_verb_form(B, V) :- rd_third(B, V).
rd_verb_form(B, V) :- rd_past(B, V).
rd_verb_form(B, V) :- rd_ing(B, V).

rd_copula(C) :- rd_member(C, [is, was, are, were]).

rd_plural_be(was, were).
rd_plural_be(is, are).

% A plural noun: "students", "mice" (not "glass" or "bus").
rd_plural_noun(N) :- rd_plural(_, N), !.
rd_plural_noun(N) :-
    \+ rd_function_word(N), atom_chars(N, Cs), rd_append(S, [s], Cs), S = [_, _|_],
    \+ rd_append(_, [s], S), \+ rd_append(_, [u], S), \+ rd_append(_, [i], S),
    \+ rd_member(N, [news, this, his, hers, its, yours, ours, theirs, always, perhaps, sometimes, lens]).

rd_plural(mouse, mice). rd_plural(ox, oxen). rd_plural(goose, geese).
rd_plural(child, children). rd_plural(fish, fish). rd_plural(sheep, sheep).
rd_plural(T, P) :- \+ rd_member(T, [mouse, ox, goose, child, fish, sheep]),
    atom_chars(T, Cs),
    (   rd_append(S, [C, y], Cs), \+ rd_vowel(C) -> rd_append(S, [C, i, e, s], Ps)
    ;   rd_append(_, [x], Cs) -> rd_append(Cs, [e, s], Ps)
    ;   rd_append(Cs, [s], Ps)
    ), atom_chars(P, Ps).

rd_tense_of(is, is, present).
rd_tense_of(is, was, past).
rd_tense_of(has, has, present).
rd_tense_of(has, had, past).

rd_article(Thing, A) :- atom_chars(Thing, [C|_]), ( rd_vowel(C) -> A = an ; A = a ).

% A noun phrase standing alone as a subject or object: a name, a pronoun,
% "Ana's sister", or a determiner and up to three words.
rd_np([t(O, L)]) :- rd_name(O), \+ rd_function_word(L), !.
rd_np([t(_, L)]) :- rd_member(L, [i, you, he, she, we, they, it]), !.
rd_np([t(O, _)|T]) :- rd_possessive(O), rd_short(T), !.
rd_np([t(_, D)|T]) :-
    rd_member(D, [the, a, an, my, your, his, her, our, their, this, that, these, those]),
    T = [_|_], rd_short(T), \+ ( rd_member(t(_, W), T), ( rd_function_word(W) ; rd_adverb(W) ) ).

rd_short(T) :- rd_length(T, N), N =< 3.

rd_possessive(O) :- atom_chars(O, Cs), rd_append(_, ['\'', s], Cs).

% A name: a capitalised word.
rd_name(O) :- atom_codes(O, [C|_]), C >= 0'A, C =< 0'Z.

rd_function_word(W) :-
    rd_member(W, [the, a, an, because, everyone, everybody, someone, my, your, his, her, our, their,
                  this, that, it, he, she, they, we, i, you, when, after, before, while, if, yesterday,
                  today, tomorrow, there, here, then, but, and, or, so, nobody, no, not, what, who,
                  is, was, are, were, did, does, do, has, have, had, will, would, can, could, should,
                  must, might, may]).

% ============================================================================
% Tokens: t(Original, Lowercase); punctuation is its own token.
% ============================================================================

rd_tokens(A, Ts) :- atom_codes(A, Cs), rd_scan(Cs, Ts).

rd_scan([], []) :- !.
rd_scan([C|Cs], [t(P, P)|Ts]) :- rd_punct(C, P), !, rd_scan(Cs, Ts).
rd_scan([C|Cs], [t(O, L)|Ts]) :- rd_word_code(C), !,
    rd_word([C|Cs], W, Rest),
    atom_codes(O, W), rd_lower_codes(W, LW), atom_codes(L, LW),
    rd_scan(Rest, Ts).
rd_scan([_|Cs], Ts) :- rd_scan(Cs, Ts).

rd_word([C|Cs], [C|W], Rest) :- rd_word_code(C), !, rd_word(Cs, W, Rest).
rd_word([C, D|Cs], [K|W], Rest) :-     % an apostrophe or hyphen inside a word
    rd_joiner(C, K), rd_word_code(D), !, rd_word([D|Cs], W, Rest).
rd_word(Rest, [], Rest).

rd_joiner(39, 39) :- !.
rd_joiner(8217, 39) :- !.
rd_joiner(45, 45).

rd_word_code(C) :- C >= 0'a, C =< 0'z, !.
rd_word_code(C) :- C >= 0'A, C =< 0'Z, !.
rd_word_code(C) :- C >= 0'0, C =< 0'9, !.
rd_word_code(C) :- C > 127, \+ rd_member(C, [8216, 8217, 8220, 8221, 8211, 8212]).

rd_punct(0'., '.'). rd_punct(0',, ','). rd_punct(0'?, '?'). rd_punct(0'!, '!').
rd_punct(0';, ';'). rd_punct(0':, ':').

rd_lower_codes([], []).
rd_lower_codes([C|Cs], [L|Ls]) :- ( C >= 0'A, C =< 0'Z -> L is C + 32 ; L = C ), rd_lower_codes(Cs, Ls).

rd_low_atom(A, L) :- atom_codes(A, Cs), rd_lower_codes(Cs, Ls), atom_codes(L, Ls).

rd_lows([], []).
rd_lows([t(_, L)|Ts], [L|Ls]) :- rd_lows(Ts, Ls).
rd_origs([], []).
rd_origs([t(O, _)|Ts], [O|Os]) :- rd_origs(Ts, Os).

% rd_find(+Ts, +Words, -Pre, -Span, -Post): Words (lowercase) in Ts.
rd_find(Ts, Words, Pre, Span, Post) :-
    rd_append(Pre, Rest, Ts),
    rd_prefix(Words, Rest, Span, Post).
rd_prefix([], Post, [], Post).
rd_prefix([W|Ws], [t(O, W)|Ts], [t(O, W)|Ss], Post) :- rd_prefix(Ws, Ts, Ss, Post).

% The words after the span, without the sentence's last mark.
rd_body(Post, Rest) :- rd_append(Rest, [t(_, E)], Post), rd_member(E, ['.', '!']), !.
rd_body(Post, Post).

% "'bit the bullet'": the span's words, lowercase, in quotes.
rd_quote_span(Span, Q) :- rd_lows(Span, Ws), rd_quote_words(Ws, Q).
rd_quote_words(Ws, Q) :-
    rd_join_words(Ws, Cs), atom_codes(A, Cs),
    atom_concat('\'', A, Q0), atom_concat(Q0, '\'', Q).
rd_join_words([W], Cs) :- !, atom_codes(W, Cs).
rd_join_words([W|Ws], Cs) :- atom_codes(W, C0), rd_join_words(Ws, C1), rd_append(C0, [32|C1], Cs).

% ============================================================================
% Rendering: words joined by spaces, marks against the word before, each
% sentence's first letter capitalised (inside a quote too).
% ============================================================================

rd_render(Toks, Atom) :-
    rd_caps(Toks, yes, T2),
    rd_join(T2, Cs),
    atom_codes(Atom, Cs).

rd_caps([], _, []).
rd_caps([T|Ts], Start, [U|Us]) :-
    ( Start == yes -> rd_cap(T, U) ; U = T ),
    ( rd_member(T, ['.', '!', '?']) -> S2 = yes ; S2 = no ),
    rd_caps(Ts, S2, Us).

rd_cap(T, U) :-
    atom_codes(T, Cs),
    (   Cs = [39, C|R] -> rd_upper(C, K), atom_codes(U, [39, K|R])
    ;   Cs = [C|R] -> rd_upper(C, K), atom_codes(U, [K|R])
    ;   U = T
    ).
rd_upper(C, K) :- ( C >= 0'a, C =< 0'z -> K is C - 32 ; K = C ).

rd_join([], []).
rd_join([T|Ts], Cs) :- atom_codes(T, C0), rd_join_rest(Ts, C1), rd_append(C0, C1, Cs).
rd_join_rest([], []).
rd_join_rest([T|Ts], Cs) :-
    atom_codes(T, C0), rd_join_rest(Ts, C1),
    (   rd_member(T, ['.', ',', '?', '!', ';', ':']) -> rd_append(C0, C1, Cs)
    ;   rd_append([32|C0], C1, Cs)
    ).

% ============================================================================
% Lists
% ============================================================================

rd_append([], L, L).
rd_append([H|T], L, [H|R]) :- rd_append(T, L, R).

rd_append_all([], []).
rd_append_all([L|Ls], R) :- rd_append_all(Ls, R0), rd_append(L, R0, R).

rd_last([X], X) :- !.
rd_last([_|T], X) :- rd_last(T, X).

rd_length([], 0).
rd_length([_|T], N) :- rd_length(T, N0), N is N0 + 1.
