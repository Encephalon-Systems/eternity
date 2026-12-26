% Intellectus corpus: the teacher (2026-12-25). Plain English over every
% noun Lexi's dictionary defines (english_words.pl, written by Encephalon's
% eternity_aeterna teacher), so Intellectus learns how English works across
% thousands of words, not a few frames: who did what to whom, the passive,
% yes and no, singular and plural, which adjective goes with which noun, and
% when a passage does not say.
%
% Every reading is worked out here, so it is right by construction, in the
% reading family's format: 'The baker. The passage says: "..."'. "No" is
% earned (the passage denies it); what the passage does not mention is "The
% passage does not say."
%
% Each noun gives one example of each kind, its verb and subject chosen by a
% hash of the noun among those that fit (english_words.pl lists what each
% verb takes). An example with a held-out word (ie_heldout/1: a tenth of the
% nouns and four verbs, none in the rest of the corpus) is held out, so the
% held-out set measures English with words training never showed.
%
% Requires render.pl and english_words.pl. ISO Prolog.

% ---------------------------------------------------------------- the words

:- dynamic(ie_kind_cache/2).
:- dynamic(ie_verb_cache/2).

ie_kind_nouns(K, Ns) :- ie_kind_cache(K, Ns), !.
ie_kind_nouns(K, Ns) :-
    findall(N, ie_noun(N, _, _, K), Ns),
    assertz(ie_kind_cache(K, Ns)).

% Verbs that take a noun of kind K (an "any" verb takes every noun).
ie_verbs_for(K, Vs) :- ie_verb_cache(K, Vs), !.
ie_verbs_for(K, Vs) :-
    findall(V, ( ie_verb(V, _, _, _, Ks, _), ( ic_memberchk(K, Ks) ; ic_memberchk(any, Ks) ) ), Vs),
    assertz(ie_verb_cache(K, Vs)).

ie_people(Ps) :- ie_kind_nouns(person, Ps).

% The I-th pick of a list by hash H (ic_pick, build.pl's spread).
ie_pick(L, H, I, X) :- L \== [], ic_pick(L, H, I, X).

% Another noun of the same kind as N, the I-th by hash.
ie_other(N, K, H, I, M) :-
    ie_kind_nouns(K, Ns), ic_length(Ns, Len), Len > 1,
    ie_pick(Ns, H, I, M0),
    ( M0 == N -> ie_pick(Ns, H, I + 1, M) ; M = M0 ).

% The example for noun N: its kind, a verb that takes it, a person to do it.
ie_scene(N, K, H, V, S) :-
    ie_noun(N, _, _, K),
    ic_hash([N], 0, H),
    ie_verbs_for(K, Vs), ie_pick(Vs, H, 1, V),
    ie_people(Ps), ie_pick(Ps, H, 2, S0),
    ( S0 == N -> ie_pick(Ps, H, 3, S) ; S = S0 ).

ie_forms(V, Sg3, Past, Part) :- ie_verb(V, Sg3, Past, Part, _, _).

% "who" asks for a person, "what" for anything else.
ie_wh(person, who) :- !.
ie_wh(_, what).

% Held out when any of its words is.
ie_phase(Words, heldout) :- ic_member(W, Words), ie_heldout(W), !.
ie_phase(_, train).

% An answer and the sentence that says so.
ie_says(Answer, Sentence, Reading) :-
    ic_append_all([Answer, ['.', the, passage, says, ':', q_open], Sentence, [q_close]], Reading).

ie_not_said([the, passage, does, not, say, '.']).

% ---------------------------------------------------------------- examples

% Who did what to whom.
ic_ex(english_roles, Ph, Ctx, Q, Rd) :-
    ie_scene(N, K, _, V, S), ie_forms(V, _, Past, _),
    ie_phase([N, V, S], Ph),
    Ctx = [the, S, Past, the, N, '.'],
    ie_wh(K, Wh),
    (   Q = [who, Past, the, N, '?'], ie_says([the, S], Ctx, Rd)
    ;   Q = [Wh, did, the, S, V, '?'], ie_says([the, N], Ctx, Rd)
    ).

% The passive: the same roles, and the active retold.
ic_ex(english_voice, Ph, Ctx, Q, Rd) :-
    ie_scene(N, K, _, V, S), ie_forms(V, _, Past, Part),
    ie_phase([N, V, S], Ph),
    Passive = [the, N, was, Part, by, the, S, '.'],
    ie_wh(K, Wh),
    (   Ctx = Passive, Q = [who, Past, the, N, '?'], ie_says([the, S], Passive, Rd)
    ;   Ctx = Passive, Q = [Wh, did, the, S, V, '?'], ie_says([the, N], Passive, Rd)
    ;   Ctx = [], Q = Passive, Rd = [the, S, Past, the, N, '.']
    ).

% Yes and no, each earned by what the passage says.
ic_ex(english_polarity, Ph, Ctx, Q, Rd) :-
    ie_scene(N, _, _, V, S), ie_forms(V, _, Past, _),
    ie_phase([N, V, S], Ph),
    Q = [did, the, S, V, the, N, '?'],
    (   Ctx = [the, S, Past, the, N, '.'], ie_says([yes], Ctx, Rd)
    ;   Ctx = [the, S, did, not, V, the, N, '.'], ie_says([no], Ctx, Rd)
    ).

% Singular and plural: a plural subject and object, asked in the singular.
ic_ex(english_number, Ph, Ctx, Q, Rd) :-
    ie_scene(N, K, _, V, S), ie_forms(V, Sg3, _, _),
    ie_noun(N, Np, _, _), ie_noun(S, Sp, _, _),
    ie_phase([N, V, S], Ph),
    Ctx = [the, Sp, V, the, Np, every, day, '.'],
    ie_wh(K, Wh),
    (   Q = [who, Sg3, the, Np, '?'], ie_says([the, Sp], Ctx, Rd)
    ;   Q = [Wh, do, the, Sp, V, '?'], ie_says([the, Np], Ctx, Rd)
    ).

% Which adjective goes with which noun: two of a kind, told apart by one.
ic_ex(english_modifiers, Ph, Ctx, Q, Rd) :-
    ie_scene(N, K, H, V, S), ie_forms(V, _, Past, _),
    ie_other(N, K, H, 4, N2),
    N2 \== S,
    ie_contrast_for(person, H, A1, A2),
    ie_phase([N, N2, V, S], Ph),
    S1 = [the, A1, S, Past, the, N, '.'],
    S2 = [the, A2, S, Past, the, N2, '.'],
    ic_append(S1, S2, Ctx),
    ie_wh(K, Wh),
    (   Q = [who, Past, the, N2, '?'], ie_says([the, A2, S], S2, Rd)
    ;   Q = [Wh, did, the, A1, S, V, '?'], ie_says([the, N], S1, Rd)
    ).
% The same for the object, when its kind has adjectives.
ic_ex(english_modifiers, Ph, Ctx, Q, Rd) :-
    ie_scene(N, K, H, V, S), K \== any, ie_forms(V, _, Past, _),
    ie_contrast_for(K, H, A1, A2),
    ie_people(Ps), ie_pick(Ps, H, 5, T0), ( T0 == S -> ie_pick(Ps, H, 6, T) ; T = T0 ),
    T \== N,
    ie_phase([N, V, S, T], Ph),
    S1 = [the, S, Past, the, A1, N, '.'],
    S2 = [the, T, Past, the, A2, N, '.'],
    ic_append(S1, S2, Ctx),
    (   Q = [who, Past, the, A2, N, '?'], ie_says([the, T], S2, Rd)
    ;   Q = [who, Past, the, A1, N, '?'], ie_says([the, S], S1, Rd)
    ).

% A contrasting pair of adjectives that both describe kind K.
ie_contrast_for(K, H, A1, A2) :-
    findall(A-B, ( ie_contrast(A, B), ie_adj(A, Ka), ic_memberchk(K, Ka), ie_adj(B, Kb), ic_memberchk(K, Kb) ), Ps),
    Ps \== [],
    ie_pick(Ps, H, 7, A1-A2).

% What the passage does not mention is not answered.
ic_ex(english_absent, Ph, Ctx, Q, Rd) :-
    ie_scene(N, K, H, V, S), ie_forms(V, _, Past, _),
    ie_other(N, K, H, 8, N2),
    ie_people(Ps), ie_pick(Ps, H, 9, T0), ( T0 == S -> ie_pick(Ps, H, 10, T) ; T = T0 ),
    ie_phase([N, N2, V, S, T], Ph),
    Ctx = [the, S, Past, the, N, '.'],
    ie_wh(K, Wh),
    ie_not_said(Rd),
    (   Q = [who, Past, the, N2, '?']
    ;   Q = [Wh, did, the, T, V, '?']
    ;   Q = [did, the, S, V, the, N2, '?']
    ).
