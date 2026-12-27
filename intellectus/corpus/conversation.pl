% Intellectus corpus: conversation, questions and control over the
% teacher's words (2026-12-26).
%
% With the rules off, Intellectus answered "I am going to conduct a test."
% with "What is your favorite?" (transcript, 26 December 2026): the only
% statements it had learned to answer were the Wizard of Wikipedia's, about
% encyclopedia topics. Here a person says what they are going to do, did,
% like or want, and the reading is one question back in their own words, as
% Aeterna's plans ask it. And the indirect questions (the "questions"
% family, 30% in v6.1.1) were built from 12 events; here every fitting verb
% and noun of the teacher's table gives them. Control (36% in v6.1.1) had
% nine tasks ("to water the plants"); here the task is any fitting verb and
% noun, so the model learns to copy the task, not to recall one.
%
% Every verb form and plural is the engine's (english_words.pl). TRAINING
% ROWS ONLY: an example with a held-out word (ic_heldout_word/1,
% ie_heldout/1) is not written at all, so the held-out set stays the one
% earlier versions were measured on.
%
% Requires render.pl, lexicon.pl, english_words.pl and english.pl. ISO Prolog.

% ---------------------------------------------------------------- the words

% Verbs that take a particular kind of thing (not "any": "I am going to
% remember the abyss." is English, but says nothing).
ic_cv_verb(K, V) :-
    ie_verb(V, _, _, _, Ks, _), \+ ic_memberchk(any, Ks), ic_memberchk(K, Ks).

% A noun of a particular kind, and a verb for it chosen by hash.
ic_cv_scene(N, Pl, K, H, V) :-
    ie_noun(N, Pl, _, K), K \== any, K \== person,
    ic_hash([N, conversation], 0, H),
    findall(V0, ic_cv_verb(K, V0), Vs), Vs \== [],
    ic_pick(Vs, H, 1, V).

% Who speaks of whom: the speaker, a relative, or a name. The reading
% addresses the speaker as "you" and keeps the rest.
ic_cv_relative(sister). ic_cv_relative(brother). ic_cv_relative(friend).
ic_cv_relative(neighbour). ic_cv_relative(mother). ic_cv_relative(father).
ic_cv_relative(cousin). ic_cv_relative(daughter). ic_cv_relative(son).
ic_cv_relative(aunt). ic_cv_relative(uncle). ic_cv_relative(grandmother).

% ic_cv_subject(H, I, Said, Asked, Be, BeAsked, Do): the I-th subject by
% hash H, as said ("I", "my sister", "Ana") and as asked about ("you", "your
% sister", "Ana"), with its "be" and "do" in each.
ic_cv_subject(H, I, ['I'], [you], am, are, do) :- 0 =:= (H + I) mod 3, !.
ic_cv_subject(H, I, [my, R], [your, R], is, is, does) :-
    1 =:= (H + I) mod 3, !,
    findall(X, ic_cv_relative(X), Rs), ic_pick(Rs, H, I, R).
ic_cv_subject(H, I, [N], [N], is, is, does) :-
    findall(X, ic_few_name(X), Ns0), ic_cv_trained(Ns0, Ns), ic_pick(Ns, H, I, N).

ic_cv_trained([], []).
ic_cv_trained([N|Ns], Out) :-
    ( ic_heldout_word(N) -> Out = Rest ; Out = [N|Rest] ), ic_cv_trained(Ns, Rest).

% Only training rows: nothing with a held-out word.
ic_cv_clean(Words) :- \+ ( ic_member(W, Words), ( ic_heldout_word(W) ; ie_heldout(W) ) ).

% ------------------------------------------------------------ conversation

% A plan: "I am going to paint the fence." -> "When are you going to paint
% the fence?"
ic_ex(conversation, train, [], In, Rd) :-
    ic_cv_scene(N, _, _, H, V), ic_cv_clean([N, V]),
    ic_member(I, [1, 2]),
    ic_cv_subject(H, I, S, A, Be, BeA, _),
    ic_append_all([S, [Be, going, to, V, the, N, '.']], In),
    ic_append_all([[when, BeA], A, [going, to, V, the, N, '?']], Rd).
% A plan with its time: what made them decide.
ic_ex(conversation, train, [], In, Rd) :-
    ic_cv_scene(N, _, _, H, V), ic_cv_clean([N, V]),
    ic_pick([tomorrow, tonight, 'this weekend', 'next week', 'on Saturday'], H, 3, T),
    ic_cv_subject(H, 3, S, A, Be, _, _),
    ic_append_all([S, [Be, going, to, V, the, N, T, '.']], In),
    ic_append_all([[what, made], A, [decide, to, V, the, N, '?']], Rd).
% Something done: how it went.
ic_ex(conversation, train, [], In, Rd) :-
    ic_cv_scene(N, _, _, H, V), ic_cv_clean([N, V]),
    ie_verb(V, _, Past, _, _, _),
    ic_pick([yesterday, 'this morning', 'last week', 'on Sunday', 'last night'], H, 4, T),
    ic_cv_subject(H, 4, S, A, _, _, _),
    ic_append_all([S, [Past, the, N, T, '.']], In),
    ic_append_all([[how, did, it, go, when], A, [Past, the, N, '?']], Rd).
% A liking: what they enjoy about it.
ic_ex(conversation, train, [], In, Rd) :-
    ie_noun(N, Pl, _, K), ic_memberchk(K, [food, animal, plant, instrument, vehicle, beverage]),
    ic_cv_clean([N, Pl]),
    ic_hash([N, liking], 0, H),
    ic_pick([love, like, enjoy], H, 1, L),
    ic_cv_subject(H, 5, S, A, _, _, Do),
    ( S = ['I'] -> Says = L ; atom_concat(L, s, Says) ),
    ic_append_all([S, [Says, Pl, '.']], In),
    ic_append_all([[what, Do], A, [enjoy, about, Pl, '?']], Rd).
% A wish: which kind.
ic_ex(conversation, train, [], In, Rd) :-
    ie_noun(N, _, _, K), ic_memberchk(K, [vehicle, garment, furniture, device, instrument, plant, beverage, food]),
    ic_cv_clean([N]),
    ic_hash([N, wish], 0, H),
    ic_pick([[want, to, buy], [would, like, to, get], [want, to, get]], H, 1, W),
    ic_append_all([['I'], W, [a_n, N, '.']], In),
    Rd = [what, kind, of, N, would, you, like, '?'].
% How the speaker feels: a question about it, not advice.
ic_ex(conversation, train, [], In, Rd) :-
    ic_member(In-Rd,
      [ ['I', am, tired, '.']-[what, has, tired, you, out, '?'],
        ['I\'m', tired, '.']-[what, has, tired, you, out, '?'],
        ['I', am, hungry, '.']-[what, would, you, like, to, eat, '?'],
        ['I\'m', hungry, '.']-[what, would, you, like, to, eat, '?'],
        ['I', am, happy, today, '.']-[what, has, made, you, happy, today, '?'],
        ['I', am, bored, '.']-[what, would, you, like, to, do, '?'],
        ['I', feel, great, today, '.']-[what, has, made, today, a, good, day, '?'],
        ['I', had, a, long, day, '.']-[what, made, it, so, long, '?'],
        ['I', am, going, to, conduct, a, test, '.']-[when, are, you, going, to, conduct, a, test, '?'],
        ['I', am, going, to, run, a, test, '.']-[when, are, you, going, to, run, a, test, '?'],
        ['I', want, to, test, you, '.']-[what, would, you, like, to, test, '?'],
        ['I', am, back, '.']-[welcome, back, '.', what, would, you, like, to, talk, about, '?']
      ]).

% ---------------------------------------------------------------- questions

% An event over the teacher's words: Name Past the Noun, asked with when,
% where or why (the 12 events of families.pl, generalised).
ic_cv_event(N, Past, Base, Obj, W) :-
    ic_cv_scene(Noun, _, _, H, Base), ic_cv_clean([Noun, Base]),
    ie_verb(Base, _, Past, _, _, _),
    findall(X, ic_few_name(X), Ns0), ic_cv_trained(Ns0, Ns), ic_pick(Ns, H, 2, N),
    Obj = [the, Noun],
    ic_pick([when, where, why], H, 5, W).

ic_ex(questions, train, [], In, Rd) :-
    ic_cv_event(N, Past, Base, O, W),
    ic_wh_noun(W, WN),
    ic_append_all([WN, [N, Past], O], Asked),
    ic_append_all([[it, assumes, that, N, Past], O, ['.']], Assume),
    (   ic_append_all([[W, did, N, Base], O, ['?']], In),
        ic_append_all([[the, question, asks, for], Asked, ['.'], Assume], Rd)
    ;   ic_append_all([[do, you, know, W, N, Past], O, ['?']], In),
        ic_append_all([[although, it, is, worded, as, a, 'yes-or-no', question, ',', it, asks, for],
                       Asked, ['.'], Assume], Rd)
    ;   ic_append_all([[can, you, tell, me, W, N, Past], O, ['?']], In),
        ic_append_all([[this, is, a, polite, request, for], Asked, ['.'], Assume], Rd)
    ;   ic_append_all([[tell, me, W, N, Past], O, ['.']], In),
        ic_append_all([[this, is, a, request, for], Asked, ['.'], Assume], Rd)
    ;   ic_append_all([[did, N, Base], O, ['?']], In),
        ic_append_all([[the, question, asks, whether, N, Past], O, ['.'],
                       [it, expects, a, yes, or, a, no, '.']], Rd)
    ).

% ------------------------------------------------------------------ control

% "Ana asked Tom to paint the fence." -> "Tom is the one expected to paint
% the fence." The trained control verbs only (families.pl; "encouraged" is
% held out), every second noun of a kind, two names by hash.
ic_ex(control, train, [], In, Rd) :-
    ic_cv_scene(Noun, _, _, H, V), ic_cv_clean([Noun, V]),
    0 =:= H mod 2,
    ic_control(CV, Who, Role), ic_cv_clean([CV]),
    findall(X, ic_name(X), Ns0), ic_cv_trained(Ns0, Ns),
    ic_hash([CV], H, H2),
    ic_pick(Ns, H2, 1, A), ic_pick(Ns, H2, 2, B), A \== B,
    ( Who = object -> D = B ; D = A ),
    VP = [V, the, Noun],
    ic_append_all([[A, CV, B, to], VP, ['.']], In),
    ic_append_all([[D, is, the, one], Role, VP, ['.']], Rd).
