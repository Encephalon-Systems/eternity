% Aeterna's reasoner: "Is a chimpanzee an ape?", "Are whales fish?".
%
% A port of Encephalon's lexicon_logos reasoning::Reasoner::is_a and the
% concept-graph walks it uses (concepts::ConceptGraph: ancestors, is_a,
% path, disjoint; WordNet::exclusive_witness), over the graph exported to
% aeterna_concepts.pl, and of the question routes in lexi's
% answer/thinking.rs. Verdicts are three-valued: Yes carries its chain, No
% must be EARNED (declared exclusivity, the asymmetry of is-a, or an
% opposite), and anything else is "I don't know either way."
%
% Checked against the Rust on every pair of the taxonomy's categories and
% a sample of everything else (tests/run.sh, component aeterna_reason).
% Requires aeterna.pl and aeterna_concepts.pl. Portable ISO Prolog.

% ------------------------------------------------------------- the graph

ar_neighbours(C, L) :- ( aeterna_neighbours(C, L0) -> L = L0 ; L = [] ).

ar_by(C, Edge, Ts) :- ar_neighbours(C, L), ar_by_(L, Edge, Ts).
ar_by_([], _, []).
ar_by_([E-T|L], Edge, Ts) :-
    (   E == Edge -> Ts = [T|Ts1] ; Ts = Ts1 ),
    ar_by_(L, Edge, Ts1).

ar_knows(C) :- aeterna_neighbours(C, L), L \== [].

% Transitive is-a ancestors, nearest first (breadth first).
ar_ancestors(C, As) :- ar_anc([C], [C], [], Rev), ar_reverse(Rev, As).
ar_anc([], _, Acc, Acc).
ar_anc([X|Q], Seen, Acc, Out) :-
    ar_by(X, isa, Ps),
    ar_anc_add(Ps, Seen, Seen1, Acc, Acc1, New),
    aeterna_append(Q, New, Q1),
    ar_anc(Q1, Seen1, Acc1, Out).
ar_anc_add([], S, S, A, A, []).
ar_anc_add([P|Ps], S, S1, A, A1, N) :-
    (   aeterna_memberchk(P, S) -> ar_anc_add(Ps, S, S1, A, A1, N)
    ;   N = [P|N1], ar_anc_add(Ps, [P|S], S1, [P|A], A1, N1)
    ).

ar_ancestors_or_self(C, [C|As]) :- ar_ancestors(C, As).

ar_is_a(C, K) :- C == K, !.
ar_is_a(C, K) :- ar_ancestors(C, As), aeterna_memberchk(K, As).

ar_are_synonyms(A, B) :- A == B, !.
ar_are_synonyms(A, B) :- ar_by(A, synonym_of, S), aeterna_memberchk(B, S), !.
ar_are_synonyms(A, B) :- ar_by(B, synonym_of, S), aeterna_memberchk(A, S).

% ar_path(+Start, +Goal, +MaxDepth, -Steps): the shortest walk over any
% edges, as concepts::ConceptGraph::path finds it (breadth first, the
% first time the goal is seen).
ar_path(S, S, _, []) :- !.
ar_path(Start, Goal, Max, Steps) :-
    ar_bfs([Start-0], Goal, Max, [Start], [], Came),
    ar_rebuild(Goal, Start, Came, [], Steps).

ar_bfs([Cur-D|Q], Goal, Max, Seen, Came, Out) :-
    (   D >= Max
    ->  ar_bfs(Q, Goal, Max, Seen, Came, Out)
    ;   ar_neighbours(Cur, Ns),
        D1 is D + 1,
        ar_scan(Ns, Cur, D1, Goal, Seen, Seen1, Came, Came1, New, Found),
        (   Found == yes
        ->  Out = Came1
        ;   aeterna_append(Q, New, Q1),
            ar_bfs(Q1, Goal, Max, Seen1, Came1, Out)
        )
    ).

ar_scan([], _, _, _, S, S, C, C, [], no).
ar_scan([E-T|Ns], Cur, D1, Goal, S0, S, C0, C, New, Found) :-
    (   aeterna_memberchk(T, S0)
    ->  ar_scan(Ns, Cur, D1, Goal, S0, S, C0, C, New, Found)
    ;   C1 = [T-came(Cur, E)|C0],
        (   T == Goal
        ->  S = [T|S0], C = C1, New = [], Found = yes
        ;   New = [T-D1|New1],
            ar_scan(Ns, Cur, D1, Goal, [T|S0], S, C1, C, New1, Found)
        )
    ).

ar_rebuild(Node, Start, Came, Acc, Steps) :-
    (   aeterna_memberchk(Node-came(P, E), Came)
    ->  Acc1 = [E-Node|Acc],
        (   P == Start -> Steps = Acc1 ; ar_rebuild(P, Start, Came, Acc1, Steps) )
    ;   Steps = Acc
    ).

% ------------------------------------------------------------- exclusivity

% WordNet::exclusive_witness through the graph's ancestors.
ar_disjoint(A, B, X, Y) :-
    A \== B,
    \+ ar_is_a(A, B), \+ ar_is_a(B, A), \+ ar_are_synonyms(A, B),
    ar_ancestors_or_self(A, UpA), ar_ancestors_or_self(B, UpB),
    aeterna_exclusive_groups(Gs),
    aeterna_member(G, Gs),
    ar_within(G, UpA, Mine), ar_within(G, UpB, Theirs),
    aeterna_member(X, Mine), aeterna_member(Y, Theirs),
    X \== Y, \+ ar_subsumes(X, Y), \+ ar_subsumes(Y, X), !.

ar_within([], _, []).
ar_within([M|Ms], Up, Out) :-
    (   aeterna_memberchk(M, Up) -> Out = [M|Out1] ; Out = Out1 ),
    ar_within(Ms, Up, Out1).

ar_subsumes(X, X) :- !.
ar_subsumes(X, Y) :- ar_ancestors(X, As), aeterna_memberchk(Y, As).

% ------------------------------------------------------------- verdicts

% aeterna_is_a_text(+Subject, +Category, -Text): Reasoner::is_a(..).explain().
aeterna_is_a_text(S, C, Text) :- ar_verdict(S, C, V), ar_verdict_text(V, Text).

ar_verdict(S, C, yes(S, isa, C, Steps)) :-
    ar_is_a(S, C), !,
    ( ar_path(S, C, 6, Steps) -> true ; Steps = [] ).
ar_verdict(S, C, yes(S, synonym_of, C, [synonym_of-C])) :-
    ar_are_synonyms(S, C), !.
ar_verdict(S, C, yes(S, isa, C, [synonym_of-Y|Rest])) :-
    ar_by(S, synonym_of, Ys), aeterna_member(Y, Ys), Y \== C, ar_is_a(Y, C), !,
    ( ar_path(Y, C, 6, Rest) -> true ; Rest = [] ).
ar_verdict(S, C, no(Reason, Evidence)) :-
    ar_disjoint(S, C, Mine, Theirs), !,
    ar_an(S, AS),
    (   Mine == S, Theirs == C
    ->  ar_an(C, AC), atomic_list_concat_([AS, ' is not ', AC], Reason),
        Evidence = 'they are different kinds of the same thing'
    ;   Mine == S
    ->  ar_an(Theirs, AT), atomic_list_concat_([AS, ' is not ', AT], Reason),
        ar_evidence_for(C, Theirs, Evidence)
    ;   ar_an(Mine, AM), ar_an(Theirs, AT),
        atomic_list_concat_([AS, ' is ', AM, ', and nothing is both ', AM, ' and ', AT], Reason),
        ar_evidence_for(C, Theirs, Evidence)
    ).
ar_verdict(S, C, no(Reason, Evidence)) :-
    S \== C, ar_is_a(C, S), !,
    atomic_list_concat_([S, ' is the broader term — some are ', C, 's, but not all'], Reason),
    ar_an(C, AC), ar_an(S, AS),
    atomic_list_concat_([AC, ' is ', AS], Evidence).
ar_verdict(S, C, no(Reason, Evidence)) :-
    ar_ancestors_or_self(S, Ups), aeterna_member(Anc, Ups),
    ar_by(Anc, antonym_of, Os), aeterna_memberchk(C, Os), !,
    atomic_list_concat_([Anc, ' is the opposite of ', C], Reason),
    ar_an(Anc, AA), atomic_list_concat_([S, ' is ', AA], Evidence).
ar_verdict(_, _, unknown).

ar_verdict_text(unknown, 'I don\'t know either way.').
ar_verdict_text(no(Reason, ''), T) :- !, atomic_list_concat_(['No — ', Reason, '.'], T).
ar_verdict_text(no(Reason, Ev), T) :- atomic_list_concat_(['No — ', Reason, ' (', Ev, ').'], T).
ar_verdict_text(yes(S, Edge, O, []), T) :- !,
    (   Edge == isa, aeterna_mass(O) -> atomic_list_concat_([S, ' is ', O, '.'], Clause)
    ;   ar_phrase(Edge, P), atomic_list_concat_([S, ' ', P, ' ', O, '.'], Clause)
    ),
    atomic_list_concat_(['Yes — ', Clause], T).
ar_verdict_text(yes(S, _, _, Steps), T) :-
    ar_path_text(Steps, 0, S, Text),
    atomic_list_concat_(['Yes — ', Text, '.'], T).

% Path::explain: "wheel is part of a car, which is a vehicle".
ar_path_text([], _, Acc, Acc).
ar_path_text([E-To|Steps], I, Acc, Text) :-
    (   E == isa, aeterna_mass(To) -> ar_is_atom(P)
    ;   E == isa, ar_vowel(To) -> P = 'is an'
    ;   ar_phrase(E, P)
    ),
    (   I =:= 0 -> atomic_list_concat_([Acc, ' ', P, ' ', To], Acc1)
    ;   atomic_list_concat_([Acc, ', which ', P, ' ', To], Acc1)
    ),
    I1 is I + 1,
    ar_path_text(Steps, I1, Acc1, Text).

ar_phrase(isa, 'is a').
ar_phrase(has_kind, 'has kind').
ar_phrase(synonym_of, 'means the same as').
ar_phrase(antonym_of, 'is the opposite of').
ar_phrase(part_of, 'is part of').
ar_phrase(has_part, 'has part').
ar_phrase(has_property, P) :- ar_is_atom(P).
ar_phrase(distinct_from, 'is not a').
ar_phrase(related, 'is related to').

% The atom is, made from its codes: written plainly it reads as the operator.
ar_is_atom(P) :- atom_codes(P, [0'i, 0's]).

ar_an(W, W) :- aeterna_mass(W), !.
ar_an(W, A) :- ( ar_vowel(W) -> Art = an ; Art = a ), atomic_list_concat_([Art, ' ', W], A).

% "an" before a vowel SOUND: Encephalon's utils::starts_with_vowel_sound,
% which every article Lexi writes now goes through. The exceptions come
% before the vowel-letter test: a university, a one-way street, an hour,
% an herb but a herbivore (herb- is dialectal; the engine accepts either
% article before the family, the writer picks this one).
ar_vowel(W) :-
    atom_codes(W, Cs0), aeterna_lower_codes(Cs0, Cs),
    ar_alpha_stem(Cs, StemCs), atom_codes(Stem, StemCs),
    (   aeterna_memberchk(Stem, [one, ones, once, oneself]) -> fail
    ;   ar_prefix('one-', StemCs) -> fail
    ;   ar_consonant_sound_prefix(P), ar_prefix(P, Cs) -> fail
    ;   ar_vowel_sound_prefix(P), ar_prefix(P, Cs) -> true
    ;   aeterna_memberchk(Stem, [herb, herbs, herbal, herbalist, herbalists]) -> true
    ;   Cs = [C|_], aeterna_memberchk(C, [0'a, 0'e, 0'i, 0'o, 0'u])
    ).

% For the oracle's cases: yes or no.
ar_vowel_case(W, V) :- ( ar_vowel(W) -> V = yes ; V = no ).

ar_prefix(P, Cs) :- atom_codes(P, Pc), aeterna_append(Pc, _, Cs), !.

% The word without trailing non-letters ("one," -> "one").
ar_alpha_stem(Cs, Stem) :-
    ar_reverse(Cs, R0), ar_drop_nonalpha(R0, R), ar_reverse(R, Stem).
ar_drop_nonalpha([C|Cs], R) :- \+ ( C >= 0'a, C =< 0'z ), !, ar_drop_nonalpha(Cs, R).
ar_drop_nonalpha(Cs, Cs).

% A vowel letter with a consonant sound (utils::CONSONANT_SOUND_PREFIXES).
ar_consonant_sound_prefix(P) :-
    aeterna_member(P, [eu, ubiquit, ukulele, unan, unic, unif, unil, unio, uniqu,
                       unis, unit, univers, uranium, urea, ureth, urin, usab,
                       usag, use, usual, usur, utensil, uter, utili, utopia]).

% A consonant letter with a vowel sound (utils::VOWEL_SOUND_PREFIXES).
ar_vowel_sound_prefix(P) :-
    aeterna_member(P, [hour, honor, honour, honest, heir]).

ar_evidence_for(C, C, '') :- !.
ar_evidence_for(C, X, E) :- ar_an(C, AC), ar_an(X, AX), atomic_list_concat_([AC, ' is ', AX], E).

ar_reverse(L, R) :- ar_reverse_(L, [], R).
ar_reverse_([], R, R).
ar_reverse_([X|Xs], A, R) :- ar_reverse_(Xs, [X|A], R).

% ------------------------------------------------------------- the questions

% aeterna_isa_reply(+Input, -Reply): answer/thinking.rs's is-X-a-Y routes.
% Lexi answers every such question; Aeterna answers when the verdict is Yes
% or No, or when she knows both words (then "I don't know either way" says
% something). Otherwise the turn goes on to her other rules, so "Are you
% okay?" is not read as a question about concepts.
aeterna_isa_reply(Input, Reply) :-
    atom_codes(Input, Cs0), aeterna_lower_codes(Cs0, Cs1), aeterna_curly(Cs1, Cs2),
    aeterna_trim(Cs2, Cs3), ar_trim_end_punct(Cs3, Cs4), aeterna_trim(Cs4, S),
    (   aeterna_append([0'i, 0's, 0' ], R0, S) -> true
    ;   aeterna_append([0'a, 0'r, 0'e, 0' ], R0, S)
    ),
    aeterna_trim(R0, R1), ar_trim_end_punct(R1, R2), aeterna_trim(R2, Rest),
    (   ar_pair(Rest, Sub, Cat)
    ->  ar_concept_form(Sub, A), ar_concept_form(Cat, B),
        ar_verdict(A, B, V),
        ( V \== unknown -> true ; ar_knows(A), ar_knows(B) )
    ;   ar_bare(Rest, Bare), ar_split_spaces(Bare, [W1, W2]),
        ar_concept_form(W1, A), ar_concept_form(W2, B),
        A \== '', B \== '',
        ar_verdict(A, B, V), V \== unknown
    ),
    ar_verdict_text(V, Text0),
    ar_with_subject_article(Text0, Reply), !.

ar_trim_end_punct(Cs, Out) :-
    (   aeterna_append(Front, [C], Cs), aeterna_memberchk(C, [0'., 0'!, 0'?])
    ->  ar_trim_end_punct(Front, Out)
    ;   Out = Cs
    ).

% pair(): the first separator that occurs, its first occurrence.
ar_pair(Rest, A, B) :-
    aeterna_member(Sep, [[0' , 0'a, 0' ], [0' , 0'a, 0'n, 0' ], [0' , 0'k, 0'i, 0'n, 0'd, 0' , 0'o, 0'f, 0' ]]),
    ar_first_split(Rest, Sep, Before, After), !,
    aeterna_trim(Before, B0), ar_bare(B0, A), A \== [],
    aeterna_trim(After, A0), ar_bare(A0, B), B \== [].

ar_first_split(Cs, Sep, Before, After) :- aeterna_append(Before, Tail, Cs), aeterna_append(Sep, After, Tail), !.

ar_bare(Cs, Out) :-
    (   aeterna_member(Art, [[0'a, 0' ], [0'a, 0'n, 0' ], [0't, 0'h, 0'e, 0' ]]), aeterna_append(Art, R, Cs)
    ->  aeterna_trim(R, Out)
    ;   aeterna_trim(Cs, Out)
    ).

ar_split_spaces(Cs, Words) :- ar_words(Cs, [], Words).
ar_words([], [], []) :- !.
ar_words([], W, [Wr]) :- ar_reverse(W, Wr).
ar_words([C|Cs], W, Ws) :-
    (   aeterna_space(C)
    ->  ( W == [] -> ar_words(Cs, [], Ws) ; ar_reverse(W, Wr), Ws = [Wr|Ws1], ar_words(Cs, [], Ws1) )
    ;   ar_words(Cs, [C|W], Ws)
    ).

% concept_form: the word the graph files, trying the singulars.
ar_concept_form(Cs0, C) :-
    ar_bare(Cs0, Cs), atom_codes(W, Cs),
    (   ( W == '' ; ar_knows(W) ) -> C = W
    ;   aeterna_irregular_plural(W, Sg), ar_knows(Sg) -> C = Sg
    ;   ar_regular_singulars(Cs, Cands), aeterna_member(Cand, Cands), ar_knows(Cand) -> C = Cand
    ;   aeterna_irregular_plural(W, Sg) -> C = Sg
    ;   C = W
    ).

ar_regular_singulars(Cs, Out) :-
    (   aeterna_append(Stem, [0'i, 0'e, 0's], Cs) -> aeterna_append(Stem, [0'y], Y), atom_codes(A1, Y), O1 = [A1] ; O1 = [] ),
    findall(A, ( aeterna_member(Suf-Keep, [[0's,0'e,0's]-[0's], [0'x,0'e,0's]-[0'x], [0'z,0'e,0's]-[0'z],
                                         [0'c,0'h,0'e,0's]-[0'c,0'h], [0's,0'h,0'e,0's]-[0's,0'h],
                                         [0'o,0'e,0's]-[0'o]]),
                 aeterna_append(St, Suf, Cs), aeterna_append(St, Keep, K), atom_codes(A, K) ), O2),
    (   aeterna_append(St3, [0's], Cs), St3 \== [] -> atom_codes(A3, St3), O3 = [A3] ; O3 = [] ),
    aeterna_append(O1, O2, O12), aeterna_append(O12, O3, Out).

% answer::with_subject_article: "Yes — dog is a mammal." becomes "Yes — a
% dog is a mammal." for a lowercase word the taxonomy files (not a mass noun).
ar_with_subject_article(T, Out) :-
    aeterna_member(Lead, ['Yes — ', 'No — ']),
    atom_codes(Lead, Lc), atom_codes(T, Tc), aeterna_append(Lc, Rest, Tc),
    aeterna_append(Wc, [0' |Tail], Rest), \+ aeterna_memberchk(0' , Wc),
    aeterna_append([0'i, 0's, 0' ], _, Tail),
    Wc \== [], \+ ( aeterna_member(Ch, Wc), \+ ( Ch >= 0'a, Ch =< 0'z ) ),
    atom_codes(Word, Wc),
    \+ aeterna_memberchk(Word, [a, an, the, you, it, this, that]),
    aeterna_filed(Word), \+ aeterna_mass(Word), !,
    ( ar_vowel(Word) -> Art = 'an ' ; Art = 'a ' ),
    atom_codes(R, Rest), atomic_list_concat_([Lead, Art, R], Out).
ar_with_subject_article(T, T).
