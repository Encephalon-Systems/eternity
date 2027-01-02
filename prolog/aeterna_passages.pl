% aeterna_passages.pl: reading a passage, and choosing among a question's
% lettered options, as a reading test asks.
%
% aeterna_passage_choose(+Passages, +Stem, +Options, +Earlier, -Letter, -Why)
%   Passages  [Title-Paragraphs, ...], Paragraphs [N-Text, ...]; paragraph
%             0 is what comes before paragraph 1 (a heading, an introduction)
%   Stem      the question, with any sentence it quotes "in the box"
%   Options   [Letter-Text, ...]
%   Earlier   none, or the text of the answer chosen for Part A
%   Letter    the option chosen
%   Why       Kind-Evidence: how it was chosen, and the words that decided
%
% Nothing here names a passage, a topic or a test. The question says what
% kind it is ("what does the word X mean", "which detail best supports the
% answer to Part A", "a prefix that means ..."), and where to look
% ("paragraph 4", "paragraphs 10 and 11 of <title>"). What the words mean
% comes from the dictionary (aeterna_entry/2); how much a shared word
% counts comes from how rare it is in the passages.
%
% When no option is better than another the first is chosen and the reason
% says so: a guess is said as a guess.
%
% aeterna_passage_match(+Passages, +Stems, +Options, -Letters)
%   A table of questions sharing one set of options ("choose the tool that
%   correctly answers each question"): each option answers one question,
%   so the letters are all different, and chosen for the best total score.

:- dynamic(aps_syn_t/2).
:- dynamic(aps_syn_loaded/0).

aeterna_passage_choose(Passages, Stem, Options, Earlier, Letter, Why) :-
    aps_scored(Passages, Stem, Options, Earlier, Kind, Scored),
    aps_best(Scored, Letter, Best, Second),
    (   Best > Second
    ->  Why = Kind-Best
    ;   Why = guess(Kind)-Best
    ).

% aeterna_passage_rank(+Passages, +Stem, +Options, +Earlier, -Letters): every
% option, best first (equals in their own order), for "choose two".
aeterna_passage_rank(Passages, Stem, Options, Earlier, Letters) :-
    aps_scored(Passages, Stem, Options, Earlier, _, Scored),
    aps_number_each(Scored, 0, Keyed), keysort(Keyed, Sorted),
    findall(L, aeterna_member(_-L, Sorted), Letters).

aeterna_passage_match(Passages, [First|Rest], Options, Letters) :-
    aps_table_lead(First, Lead),
    findall(St, ( aeterna_member(S0, Rest), atomic_list_concat([Lead, ' ', S0], St) ), Rest1),
    findall(Sc, ( aeterna_member(Stem, [First|Rest1]), aps_scored(Passages, Stem, Options, none, _, Sc0),
                  aps_scale_to_best(Sc0, Sc) ), Tables),
    findall(L, aeterna_member(L-_, Options), All),
    findall(T-Ls, ( aps_distinct_pick(Tables, All, Ls, T) ), Ways),
    aps_max_key(Ways, Letters).

% The table's lead is printed once, with its first question: what comes
% before that question ("Based on paragraphs 4-6 of ...") is read with
% every question of the table.
% Only its sentence that says where to read ("paragraphs 4-6 of <title>"):
% the rest ("the process ... required many tools") would outweigh each
% short question's own words.
aps_table_lead(First, Lead) :-
    aps_question(First, Q), atom_length(Q, LQ), LQ > 0,
    sub_atom(First, B, _, _, Q), !, sub_atom(First, 0, B, _, Lead0),
    aps_raw_sentences(Lead0, Rs),
    findall(R, ( aeterna_member(R, Rs), aps_lower_tokens(R, Ws),
                 ( aeterna_memberchk(paragraphs, Ws) ; aeterna_memberchk(paragraph, Ws) ; aeterna_memberchk(passage, Ws) ) ), Keep),
    atomic_list_concat(Keep, ' ', Lead).
aps_table_lead(_, '').

% Each question's scores over its best, so each question weighs the same.
aps_scale_to_best(Sc0, Sc) :-
    findall(S, aeterna_member(S-_, Sc0), Ss), aps_max([0|Ss], M),
    ( M > 0 -> findall(S1-L, ( aeterna_member(S-L, Sc0), S1 is S / M ), Sc) ; Sc = Sc0 ).

aps_distinct_pick([], _, [], 0).
aps_distinct_pick([Sc|Scs], Free, [L|Ls], T) :-
    aps_select(L, Free, Free1), aeterna_memberchk(S-L, Sc),
    aps_distinct_pick(Scs, Free1, Ls, T0), T is T0 + S.

aps_select(X, [X|Xs], Xs).
aps_select(X, [Y|Ys], [Y|Zs]) :- aps_select(X, Ys, Zs).

% The value of the greatest key; the first of equals.
aps_max_key([K-V|KVs], Best) :- aps_max_key(KVs, K, V, Best).
aps_max_key([], _, V, V).
aps_max_key([K-V|KVs], K0, V0, Best) :- ( K > K0 -> aps_max_key(KVs, K, V, Best) ; aps_max_key(KVs, K0, V0, Best) ).

aps_number_each([], _, []).
aps_number_each([S-L|R], I, [K-L|R2]) :- Neg is -S, K = Neg-I, I1 is I + 1, aps_number_each(R, I1, R2).

aps_scored(Passages, Stem, Options, Earlier, Kind, Scored) :-
    aps_lower_tokens(Stem, SRaw),
    aps_scope(Passages, SRaw, Chosen),
    aps_region(Chosen, SRaw, Region),
    aps_counts(Passages, Counts),
    (   aps_story_kind(Stem, Options, Chosen, Kind0) -> Kind = Kind0
    ;   aps_structure_kind(Options, Chosen, Kind0) -> Kind = Kind0
    ;   Earlier == none, aps_view_question(SRaw) -> Kind = view
    ;   Earlier == none, aps_quoted_phrase(Stem, P), aps_phrase_meaning(P, M) -> Kind = phrase(M)
    ;   Earlier == none, aps_theme_question(SRaw) -> aps_ending(Chosen, End), Kind = theme(End)
    ;   Earlier == none, aps_gist_question(SRaw), aps_paragraph_words(Chosen, PWs) -> Kind = gist(PWs)
    ;   aps_kind(SRaw, Stem, Earlier, Kind)
    ),
    aps_drop_titles(Passages, SRaw, SNoTitle0),
    aps_drop_time_adverbs(SNoTitle0, SNoTitle),
    aps_content(SNoTitle, SC),
    aps_windows(SC, Region, Counts, Wins),
    retractall(aps_windows_t(_)), assertz(aps_windows_t(Wins)),
    aps_named_words(Chosen, SRaw, Named),
    retractall(aps_named_t(_)), assertz(aps_named_t(Named)),
    aps_raw_words(Chosen, SRaw, Raw),
    retractall(aps_raw_t(_)), assertz(aps_raw_t(Raw)),
    aps_order_setup(Chosen, SRaw),
    findall(S-L,
            ( aeterna_member(L-T0, Options),
              aps_option_text(T0, Chosen, T),
              aps_score(Kind, T, SC, Region, Counts, S0),
              aps_length_fair(T0, T, S0, S1),
              aps_story_bonus(Kind, Chosen, Stem, SRaw, Earlier, T0, S1, S) ),
            Scored).

% What happens in the story, judged against the option's claim
% (aeterna_story.pl): events of the same doer bearing it out add, events
% saying the opposite take away. For questions read by word overlap only.
% Part B: the detail that bears out Part A's answer. Part A's answer is
% read as claims (its he or she the character it or the question names),
% each quoted detail is read into events with the story's characters, and
% the claims are judged against the detail's events.
aps_story_bonus(support(_), Chosen, Stem, _, Earlier, T, S0, S) :-
    current_predicate(aeterna_story_read/2),
    Earlier \== none,
    Chosen = [_-Ps|_],
    aps_story_of(Ps, Story), aps_narrative(Story),
    (   aps_focus(Story, Earlier, F0), F0 \== none -> Focus = F0 ; aps_focus(Story, Stem, Focus) ),
    aeterna_story_claims(Story, Focus, Earlier, Claims), Claims = [_|_],
    Story = story(Chars, _),
    aeterna_story_events(Chars, [1-T], DE),
    aeterna_story_judge(story(Chars, DE), all, Claims, B, _), !,
    aps_story_weight(W),
    S is S0 + W * B.
aps_story_bonus(Kind, Chosen, Stem, SRaw, _, T, S0, S) :-
    aeterna_memberchk(Kind, [overlap]),
    current_predicate(aeterna_story_read/2),
    Chosen = [_-Ps|_],
    aps_story_of(Ps, Story),
    aps_narrative(Story),
    aps_focus(Story, Stem, Focus),
    aps_paragraph_numbers(SRaw, Ns), ( Ns == [] -> Paras = all ; Paras = Ns ),
    aeterna_story_claims(Story, Focus, T, Claims), Claims = [_|_],
    aeterna_story_judge(Story, Paras, Claims, B, _), !,
    aps_story_weight(W),
    S is S0 + W * B.
aps_story_bonus(_, _, _, _, _, _, S, S).
aps_story_weight(2.0).

% A narrative: at least three in ten of its events with a known doer are
% done by its characters or its narrator. An article's doers are things ("elephants", "the
% bridge"), and what it says is better read by its words.
aps_narrative(story(Chars, Events)) :-
    findall(D, ( aeterna_member(ev(_, D, _, _, _), Events), D \== none ), Ds),
    aeterna_length(Ds, N), N > 0,
    findall(x, ( aeterna_member(D, Ds), ( D == narrator ; aeterna_memberchk(D-_, Chars) ) ), Ks),
    aeterna_length(Ks, K), K * 10 >= N * 3.

% "How did she first learn to draw?": first before a verb says when, and
% is no word to look for ("first grade" is another thing).
aps_drop_time_adverbs([], []).
aps_drop_time_adverbs([first, V|Ws], Out) :-
    aps_base(V, B), aeterna_entry(B, T), sub_atom(T, _, _, _, '(verb)'), !,
    aps_drop_time_adverbs([V|Ws], Out).
aps_drop_time_adverbs([W|Ws], [W|Out]) :- aps_drop_time_adverbs(Ws, Out).

% "In The Lighthouse Keeper, how ...": a passage's title in the
% question says where to read (aps_scope), not what to look for there.
aps_drop_titles(Passages, SRaw, Out) :-
    findall(TW, ( aeterna_member(T-_, Passages), aps_lower_tokens(T, TW), TW = [_, _|_] ), TWs),
    aps_drop_spans(TWs, SRaw, Out).
aps_drop_spans([], S, S).
aps_drop_spans([TW|TWs], S0, S) :-
    (   aeterna_append(Pre, Rest, S0), aeterna_append(TW, Post, Rest) -> aeterna_append(Pre, Post, S1), aps_drop_spans([TW|TWs], S1, S)
    ;   aps_drop_spans(TWs, S0, S)
    ).

% A passage's story, read once.
:- dynamic(aps_story_t/2).
:- dynamic(aps_windows_t/1).
:- dynamic(aps_named_t/1).
:- dynamic(aps_raw_t/1).
% aps_off(Rule): a rule switched off, to measure what it is worth.
:- dynamic(aps_off/1).
aps_story_of(Ps, Story) :- ( aps_story_t(Ps, Story) -> true ; aeterna_story_read(Ps, Story), assertz(aps_story_t(Ps, Story)) ).

% The character a question asks about: a character of the story named in it.
aps_focus(story(Chars, _), Stem, Focus) :-
    aps_lower_tokens(Stem, T),
    (   aeterna_member(W, T), aeterna_memberchk(W-_, Chars) -> Focus = W ; Focus = none ).

% An option that only names paragraphs ("paragraphs 28 and 29") is read as
% the text of those paragraphs.
aps_option_text(T0, Chosen, T) :-
    aps_lower_tokens(T0, OT), aps_content(OT, []),
    aps_paragraph_numbers(OT, Ns), Ns = [_|_],
    findall(Tx, ( aeterna_member(_-Ps, Chosen), aeterna_member(N-Tx, Ps), aeterna_memberchk(N, Ns) ), Txs),
    Txs = [_|_], !,
    atomic_list_concat(Txs, ' ', T).
aps_option_text(T, _, T).

% Paragraphs are long: their score is scaled as if they were an ordinary
% option's length (about eight content words), so length alone wins nothing.
aps_length_fair(T0, T0, S, S) :- !.
aps_length_fair(_, T, S0, S) :-
    aps_lower_tokens(T, W0), aps_content(W0, W), aeterna_length(W, N),
    ( N > 8 -> S is S0 / sqrt(N / 8) ; S = S0 ).

% ------------------------------------------------------------ the question

% aps_kind(+Tokens, +Stem, +Earlier, -Kind)
% Part A's answer is read for its words: the words questions are made of
% (help, show, idea) are its own words there, and only the grammar's stop
% words go.
aps_kind(_, _, Earlier, support(EW)) :-
    Earlier \== none, !,
    aps_lower_tokens(Earlier, E0), aps_answer_content(E0, EW).
aps_kind(T, Stem, _, dictionary(Word, Defs, Context)) :-
    aps_sublist([which, definition, of, Word], T), !,
    aps_box_definitions(Stem, Word, Defs),
    aps_box_context(Stem, Context).
aps_kind(T, _, _, prefix(Meaning)) :-
    aps_sublist([prefix, that, means, Meaning], T), !.
aps_kind(T, _, _, helps(Word)) :-
    ( aps_sublist([helps, the, reader], T) ; aps_sublist([help, the, reader], T) ),
    ( aps_sublist([meaning, of, Word0], T), Word0 \== the
    ; aps_sublist([understand, the, word, Word0], T)
    ; aps_sublist([meaning, of, the, word, Word0], T) ), !,
    Word = Word0.
aps_kind(T, _, _, meaning(Word)) :-
    (   aps_sublist([the, word, Word0, mean], T)
    ;   aps_sublist([meaning, of, Word0, as], T)
    ;   aps_sublist([meaning, of, the, word, Word0], T)
    ;   aps_sublist([replace, the, word, Word0], T)
    ), Word0 \== the, !,
    Word = Word0.
aps_kind(_, _, _, overlap).

aps_answer_content([], []).
aps_answer_content([W|Ws], Cs) :-
    (   ( ag_stop(W) ; atom_length(W, L), L < 3 ; aps_num(W, _) ) -> Cs = Cs1 ; Cs = [W|Cs1] ),
    aps_answer_content(Ws, Cs1).

% ------------------------------------------------------------ phrases
%
% "Why does the writer use the phrase "under the weather"?", "What does the
% phrase "in hot water" suggest?": a phrase the idiom tables know
% (aeterna_idioms.pl) is read by its meaning, and the option that says the
% meaning (through synonyms too) is the likelier answer.

% Each short span (one to seven words) in straight or curly double quotes,
% in order: "the phrase "to scale"", "the words "tip the scales"".
aps_quoted_phrase(Stem, Words) :-
    atom_codes(Stem, Cs), aps_quoted_spans(Cs, Spans),
    aeterna_member(In, Spans),
    atom_codes(A, In), aps_lower_tokens(A, Words), Words = [_|_], aeterna_length(Words, L), L =< 7.
aps_quoted_spans(Cs, [In|Spans]) :-
    aeterna_append(_, [Q|Rest], Cs), aps_open_quote(Q),
    aeterna_append(In, [C|More], Rest), aps_close_quote(C), !,
    aps_quoted_spans(More, Spans).
aps_quoted_spans(_, []).
aps_open_quote(34). aps_open_quote(8220).
aps_close_quote(34). aps_close_quote(8221).

aps_phrase_meaning(P, M) :-
    aps_known_meaning(P, M0), !,
    findall(W, ( aeterna_member(W, M0), W \== x ), M1),
    findall(W, ( aeterna_member(W0, M1), ( W = W0 ; aps_synonym(W0, W) ) ), M2),
    aps_dedup(M2, M).

% What the tables say a phrase means: the idioms and phrases of
% aeterna_idioms.pl, and the readings' idioms, metaphors and similes
% (aeterna_reading_tables.pl): "as busy as a bee" is very busy.
aps_known_meaning(P, M) :- current_predicate(ai_phrase/2), ai_phrase(I, M), aps_phrase_fits(P, I).
aps_known_meaning(P, M) :- current_predicate(ai_idiom/2), ai_idiom([V|I], M), aps_phrase_fits_verb(P, V, I).
aps_known_meaning(P, M) :- current_predicate(rd_idiom/5), rd_idiom([V|I], Past, M, _, _),
    ( aps_phrase_fits_verb(P, V, I) ; aps_phrase_fits(P, Past) ).
aps_known_meaning(P, M) :- current_predicate(rd_thing_idiom/3), rd_thing_idiom([_|I], M, _), aps_phrase_fits(P, I).
aps_known_meaning(P, M) :- current_predicate(rd_person_metaphor/2), rd_person_metaphor([_|I], M), aps_phrase_fits(P, I).
aps_known_meaning(P, [very, G, A]) :- current_predicate(rd_simile/4), rd_simile(A, T, _, G),
    ( aps_contiguous([as, A, as], P) ; aps_contiguous([like, a, T], P) ; aps_contiguous([like, T], P) ),
    aeterna_memberchk(T, P).

% The phrase is the idiom, or most of it (two words at least on each side),
% x taking one to three words.
aps_phrase_fits(P, I) :- aps_idiom_words(I, P), !.
aps_phrase_fits(P, I) :- aeterna_length(P, LP), LP >= 2, aps_contiguous(P, I), !.
aps_phrase_fits(P, I) :- aeterna_length(I, LI), LI >= 2, \+ aeterna_memberchk(x, I), aps_contiguous(I, P), !.
aps_phrase_fits_verb([W|P], V, I) :- aps_base(W, B), ( B == V ; W == V ; current_predicate(aeterna_verb_base/2), aeterna_verb_base(W, V) ),
    aps_phrase_fits(P, I), P = [_|_].

aps_idiom_words([], []).
aps_idiom_words([x|I], P) :- !, aeterna_append(F, R, P), F = [_|_], aeterna_length(F, L), L =< 3, aps_idiom_words(I, R).
aps_idiom_words([W|I], [W|P]) :- aps_idiom_words(I, P).

aps_contiguous(Sub, L) :- aeterna_append(_, T, L), aeterna_append(Sub, _, T), !.

% ------------------------------------------------------------ point of view
%
% "Why does the author tell the story from Nora's point of view?", "What
% is the effect of the first-person point of view?", "What does focusing
% on Sam's experiences help the reader understand?": a story told through
% one person shows what is inside that person, their feelings, thoughts
% and experience, and what they find important. That is the reason a
% fifth grader is taught; an option naming it is the likelier answer.

aps_view_question(T) :-
    (   aps_sublist([point, of, view], T) ; aps_sublist([first, person], T) ; aeterna_memberchk('first-person', T)
    ;   aps_sublist([third, person], T) ; aeterna_memberchk('third-person', T)
    ;   aeterna_member(F, T), aeterna_memberchk(F, [focusing, focus, focuses]), aeterna_member(E, T), aps_base(E, experience)
    ), !.

aps_inner_word(W) :- aps_base(W, B), aeterna_memberchk(B, [feeling, feel, thought, think, personal, experience, important,
    emotion, reaction, mind, believe, care, value, fear, hope, wish]), !.

% ------------------------------------------------------------ text structure
%
% "What is the main organizational structure of the article?": the options
% are the names of the structures a fifth grader is taught, and each is
% known by its signals. Chronological order tells events by their dates
% and in sequence (years, "in 1897", "then", "later"); cause and effect
% says why ("because", "as a result"); compare and contrast sets things
% side by side ("both", "unlike", "however"); problem and solution names a
% trouble and its answer. Description is what is left when no structure's
% signals stand out. Each is measured per hundred words of the passage.

aps_structure_kind(Options, Chosen, structure(Signals)) :-
    Options = [_, _|_],
    forall(aeterna_member(_-T, Options), ( aps_lower_tokens(T, W), aps_structure_name(W, _) )),
    findall(W, ( aeterna_member(_-Ps, Chosen), aeterna_member(_-Tx, Ps), aps_lower_tokens(Tx, Ws), aeterna_member(W, Ws) ), All),
    aeterna_length(All, N), N > 0,
    findall(Name-S, ( aps_structure(Name), aps_structure_signal_count(Name, All, K), S is 100 * K / N ), Signals0),
    findall(S, ( aeterna_member(Nm-S, Signals0), Nm \== description ), Others), aps_max([0|Others], Top),
    % description: strong when no other structure's signals stand out
    D is max(0, 2.0 - Top),
    findall(Nm-S, ( aeterna_member(Nm-S0, Signals0), ( Nm == description -> S = D ; S = S0 ) ), Signals).

aps_structure(chronological). aps_structure(cause). aps_structure(compare).
aps_structure(problem). aps_structure(description).

aps_structure_name(W, chronological) :- ( aeterna_memberchk(chronological, W) ; aeterna_memberchk(sequence, W) ; aps_sublist([time, order], W) ), !.
aps_structure_name(W, cause) :- aeterna_memberchk(cause, W), aeterna_memberchk(effect, W), !.
aps_structure_name(W, compare) :- ( aeterna_memberchk(compare, W) ; aeterna_memberchk(contrast, W) ; aeterna_memberchk(comparison, W) ), !.
aps_structure_name(W, problem) :- aeterna_memberchk(problem, W), aeterna_memberchk(solution, W), !.
aps_structure_name(W, description) :- ( aeterna_memberchk(description, W) ; aeterna_memberchk(descriptive, W) ), !.

aps_structure_signal_count(description, _, 0) :- !.
aps_structure_signal_count(Name, Words, K) :-
    findall(x, ( aeterna_append(_, [W|Rest], Words), aps_structure_signal(Name, W, Rest) ), Xs),
    aeterna_length(Xs, K).

aps_structure_signal(chronological, W, _) :- aps_num(W, Y), integer(Y), Y >= 1000, Y =< 2100.
aps_structure_signal(chronological, W, _) :- aeterna_memberchk(W, [then, later, afterward, afterwards, finally, next, meanwhile,
    eventually, until, january, february, march, april, june, july, august, september, october, november, december]).
aps_structure_signal(chronological, by, [the, time|_]).
aps_structure_signal(cause, W, _) :- aeterna_memberchk(W, [because, therefore, consequently, thus, cause, caused, causes, effect, effects, result, due]).
aps_structure_signal(cause, led, [to|_]).
aps_structure_signal(compare, W, _) :- aeterna_memberchk(W, [both, unlike, however, whereas, similar, similarly, different, difference, differences, likewise, contrast, compared]).
aps_structure_signal(compare, on, [the, other, hand|_]).
aps_structure_signal(problem, W, _) :- aeterna_memberchk(W, [problem, problems, solution, solutions, solve, solved, solving, fix, fixed]).

% ------------------------------------------------------------ story elements
%
% A question that asks which story part a detail shows (setting, conflict
% or resolution): the options are the names of a story's parts, and the
% detail is the stem's sentence (with its paragraph). What each part is
% made of is what a fifth grader is taught: the setting says where or when
% (a place the dictionary defines as a place, a time); the conflict is the
% trouble in the middle (a refusal, a loss, a fear); the resolution comes at
% the end, where the trouble is settled (a prize, a thanks, at last).

aps_story_kind(Stem, Options, Chosen, story(Words, Pos)) :-
    Options = [_, _|_],
    forall(aeterna_member(_-T, Options), ( aps_lower_tokens(T, [W]), aps_story_part(W) )),
    aps_raw_sentences(Stem, Rs),
    aeterna_append(_, [Detail|After], Rs),
    aps_lower_tokens(Detail, DT), \+ aps_only_reference(DT),
    forall(aeterna_member(A, After), ( aps_lower_tokens(A, AT), aps_only_reference(AT) )), !,
    aps_lower_tokens(Detail, Words),
    aps_lower_tokens(Stem, ST),
    (   aps_paragraph_numbers(ST, [N|_]), aps_last_paragraph(Chosen, Last), Last > 0
    ->  Pos is N / Last
    ;   Pos = none
    ).

aps_story_part(W) :- aeterna_memberchk(W, [conflict, setting, resolution, problem, solution, climax]).

aps_only_reference(T) :- forall(aeterna_member(W, T), ( aeterna_memberchk(W, [paragraph, paragraphs, and, '-']) ; aps_num(W, _) )).

aps_last_paragraph(Chosen, Last) :-
    findall(N, ( aeterna_member(_-Ps, Chosen), aeterna_member(N-_, Ps) ), Ns), aps_max([0|Ns], Last).

aps_story_score(setting, Words, _, S) :- !,
    ( aps_place_phrase(Words) -> P = 1.5 ; P = 0 ),
    ( P > 0, aeterna_member(B, Words), aeterna_memberchk(B, [was, were, is, are]) -> C = 1 ; C = 0 ),
    ( aeterna_member(W, Words), aps_time_word(W) -> Ti = 1 ; Ti = 0 ),
    S is P + C + Ti.
aps_story_score(Part, Words, Pos, S) :- aeterna_memberchk(Part, [resolution, solution]), !,
    ( number(Pos), Pos >= 0.8 -> P = 1.5 ; P = 0 ),
    findall(x, ( aeterna_member(W, Words), aps_settled_word(W) ), Xs), aeterna_length(Xs, K),
    S is P + min(K, 2).
aps_story_score(Part, Words, Pos, S) :- aeterna_memberchk(Part, [conflict, problem]), !,
    ( number(Pos), Pos >= 0.15, Pos < 0.8 -> P = 0.5 ; P = 0 ),
    ( aeterna_member(W, Words), aps_trouble_word(W) -> T = 1 ; T = 0 ),
    S is 0.5 + P + T.
aps_story_score(climax, _, Pos, S) :- !, ( number(Pos), Pos >= 0.6, Pos < 0.9 -> S = 0.7 ; S = 0.2 ).

% A preposition of place, then (within three words) a noun the dictionary
% defines as a place: "on the soccer pitch", "in the old kitchen".
aps_place_phrase(Words) :-
    aeterna_append(_, [P|Rest], Words), aeterna_memberchk(P, [on, in, at, inside, outside, near, under, behind, beside, across]),
    aps_first(3, Rest, Near), aeterna_member(N, Near), aps_is_place(N), !.

aps_first(0, _, []) :- !.
aps_first(_, [], []) :- !.
aps_first(K, [X|Xs], [X|Ys]) :- K1 is K - 1, aps_first(K1, Xs, Ys).

aps_is_place(W) :-
    \+ ag_stop(W), aps_base(W, B), aeterna_entry(B, Text),
    aps_noun_senses(Text, Senses), aeterna_member(Sense, Senses),
    aps_lower_tokens(Sense, ST), aps_first(6, ST, Head),
    aeterna_member(H, Head), aeterna_memberchk(H, [place, area, region, building, room, land, ground, location, space, town, city, structure]), !.

% The noun senses of an entry: the text after each "(noun)" up to the next ";".
aps_noun_senses(Text, Senses) :-
    atom_codes(Text, Cs), ( aeterna_append(Line, [0'\n|_], Cs) -> true ; Line = Cs ),
    atom_codes('(noun) ', Mark),
    findall(S, ( aeterna_append(_, Tail, Line), aeterna_append(Mark, After, Tail),
                 ( aeterna_append(S0, [0';|_], After) -> true ; S0 = After ), atom_codes(S, S0) ), Senses).

aps_time_word(W) :- aeterna_memberchk(W, [morning, afternoon, evening, night, midnight, noon, dawn, dusk, summer, winter,
                                          spring, autumn, yesterday, today, tomorrow, century]).
aps_settled_word(W) :- aps_base(W, B), aeterna_memberchk(B, [win, won, prize, finally, last, thank, thanked, celebrate,
                                                             proud, hug, hugged, solve, solved, forgive, forgave, reward,
                                                             ribbon, trophy, cheer, cheered, together, happily]).
aps_trouble_word(W) :-
    (   sub_atom(W, _, 3, 0, 'n\'t') -> true
    ;   aps_base(W, B), aeterna_memberchk(B, [not, never, refuse, refused, lose, lost, problem, trouble, worry, worried,
                                              afraid, fear, angry, argue, argued, fight, fought, against, stuck, fail,
                                              failed, behind, wrong, missing, frustrate, frustrating, frustrated,
                                              frustration, confused, confusing, difficult, struggle, struggled,
                                              struggling, hard, mistake, afraid, scared, lonely])
    ).

% ------------------------------------------------------------ themes
%
% "What is the main lesson", "which best states a theme": a theme is said
% in general words the story rarely uses; it shows it in what happens,
% above all in how the trouble ends. So an option counts through the
% meaning of its words (their definitions, at a lower weight) as well as
% the words themselves, and the story's last quarter counts again.

% "What is the main idea of the article?", "mostly about", "best
% summarizes": the whole passage, when the question
% names no paragraph of it.
aps_gist_question(T) :-
    aps_paragraph_numbers(T, []),
    (   aps_sublist([main, idea], T) ; aps_sublist([central, idea], T)
    ;   aps_sublist([mostly, about], T) ; aps_sublist([mainly, about], T)
    ;   aeterna_memberchk(summarizes, T) ; aeterna_memberchk(summary, T)
    ), !.

% The words of each numbered paragraph of the passages read (the
% introduction, paragraph 0, is not the passage's own), normalized.
aps_paragraph_words(Chosen, PWs) :-
    findall(NWs, ( aeterna_member(_-Ps, Chosen), aeterna_member(N-Tx, Ps), N > 0,
                   aps_lower_tokens(Tx, W0), aps_content(W0, W1), aps_norms(W1, NWs) ), PWs),
    aeterna_length(PWs, K), K >= 3.

% Words in half the paragraphs or more: what the passage is about, named
% by every option alike.
aps_topic_words(PWs, Topic) :-
    aeterna_length(PWs, NP),
    findall(W, ( aeterna_member(P, PWs), aeterna_member(W, P) ), All0), aps_dedup(All0, All),
    findall(W, ( aeterna_member(W, All),
                 findall(x, ( aeterna_member(P, PWs), aeterna_memberchk(W, P) ), Xs), aeterna_length(Xs, K),
                 2 * K >= NP ), Topic).

aps_theme_question(T) :- aeterna_member(W, T), aeterna_memberchk(W, [theme, lesson, moral, message]), !.
% "With which statement would the author most likely agree?": the author's
% own view, which an article says where it ends, as a story its theme.
aps_theme_question(T) :- aeterna_memberchk(agree, T), aeterna_memberchk(statement, T), !.

aps_ending(Chosen, End) :-
    aps_last_paragraph(Chosen, Last),
    From is Last - Last // 4,
    findall(S, ( aeterna_member(_-Ps, Chosen), aeterna_member(N-Tx, Ps), N >= From,
                 aps_sentences(Tx, Ss), aeterna_member(S, Ss) ), End).

% A theme names an idea (appearance, kindness, honesty); the story shows it
% by things, not by the word: a coat and work clothes show appearance, a
% prize and a ribbon success. Each idea of the option, measured by how
% thick its signs are in the story's ending (per hundred words, full at
% three; a sign counts more the later it comes, since a story turns at its
% end), over the square root of the option's length.
aps_theme_signs(_, _, 0) :- aps_off(theme_signs), !.
aps_theme_signs(OW, End, T) :-
    aps_flatten(End, EW0), aps_norms(EW0, EW), aeterna_length(EW, NE),
    findall(C, ( aeterna_member(W, OW), aps_base(W, B), aps_theme_idea(B, C) ), Cs0),
    aps_dedup(Cs0, Cs),
    findall(X, ( aeterna_member(C, Cs),
                 aps_positions(EW, 1, PEW),
                 findall(Wt, ( aeterna_member(I-E, PEW), aps_theme_sign(C, E), Wt is 2 * I / NE ), Ys), aps_sum(Ys, K),
                 NE > 0, X is min(1.0, (100 * K / NE) / 3) ), Xs),
    aps_sum(Xs, Sum), aeterna_length(OW, N),
    ( N > 0 -> T is Sum / sqrt(N) ; T = 0 ).
aps_theme_weight(2.0).

aps_positions([], _, []).
aps_positions([W|Ws], I, [I-W|R]) :- I1 is I + 1, aps_positions(Ws, I1, R).

aps_theme_sign(C, E) :- aps_theme_signs_of(C, Ws), aeterna_member(W, Ws), aps_norm(W, E), !.

aps_theme_idea(B, C) :- aps_theme_names(C, Bs), aeterna_memberchk(B, Bs), !.
aps_theme_names(appearance, [appearance, appearances, looks, clothes, clothing, dress, outside, outward]).
aps_theme_names(kindness, [kind, kindness, kindly, generous, generosity, caring, compassion, helping]).
aps_theme_names(honesty, [honest, honesty, truth, truthful, lying, lie, lies]).
aps_theme_names(effort, [effort, persistence, perseverance, persevere, practice, practicing, hard, work, determination, patience, patient]).
aps_theme_names(success, [success, successful, succeed, winning, win, victory, achievement]).
aps_theme_names(hope, [hope, hopeful, inspiring, inspire, inspiration, encouraging, encourage]).
aps_theme_names(surprise, [unexpected, surprise, surprising, surprises]).
aps_theme_names(friendship, [friendship, friends, friend, friendly, loyalty, loyal]).
aps_theme_names(fairness, [fair, unfair, fairness, unfairness, rules, rule, justice, equal]).
aps_theme_names(greed, [greed, greedy, selfish, selfishness, share, sharing]).
aps_theme_names(setback, [setback, setbacks, planned, plan, plans, mistakes, mistake, failure, failing]).
aps_theme_names(courage, [courage, brave, bravery, fear, fears, afraid]).
aps_theme_names(family, [family, families]).
aps_theme_names(fun, [fun, enjoy, enjoyment, play]).
aps_theme_names(teamwork, [teamwork, together, cooperation, cooperate, team]).

aps_theme_signs_of(appearance, [coat, clothes, clothing, dress, wear, wore, worn, wearing, shirt, shoe, hat, fancy, fine,
    rag, look, looked, pretty, beautiful, ugly, handsome, plain, shabby, outfit, jewel, silk]).
aps_theme_signs_of(kindness, [help, helped, share, shared, gave, give, thank, smile, gentle, care, cared, comfort, hug, hugged]).
aps_theme_signs_of(honesty, [truth, true, lie, lied, admit, admitted, confess, confessed, honest, promise]).
aps_theme_signs_of(effort, [practice, practiced, again, tried, try, kept, until, finally, effort, hours, trained, work, worked]).
aps_theme_signs_of(success, [won, win, prize, ribbon, first, champion, finish, finished, trophy, victory, medal, best]).
aps_theme_signs_of(hope, [hope, cheer, cheered, cheering, proud, possible, dream, believe, smiled]).
aps_theme_signs_of(surprise, [surprise, surprised, unexpected, shock, shocked, amazed, believe, possible, suddenly, never]).
aps_theme_signs_of(friendship, [friend, friends, together, pal, buddy, hug, hugged]).
aps_theme_signs_of(fairness, [rule, rules, fair, unfair, cheat, cheated, allowed, complain, complained, turn]).
aps_theme_signs_of(greed, [more, grab, grabbed, mine, greedy, keep, kept, all, stole, share]).
aps_theme_signs_of(setback, [planned, supposed, instead, tore, broke, broken, ruined, wrong, expected, but, lost, ripped]).
aps_theme_signs_of(courage, [afraid, fear, scared, brave, dared, nervous, shaking, trembled]).
aps_theme_signs_of(family, [mom, dad, mother, father, brother, sister, grandfather, grandmother, family, son, daughter]).
aps_theme_signs_of(fun, [fun, laugh, laughed, play, played, enjoy, enjoyed, game, joke]).
aps_theme_signs_of(teamwork, [together, team, helped, we, us, both, everyone]).

% The words an option's words are defined by, not already in the option.
aps_meaning_words(OW, MW) :-
    findall(D, ( aeterna_member(W, OW), aps_base(W, B), aps_related_words(B, _, Def),
                 aeterna_member(D, Def), \+ aeterna_memberchk(D, OW) ), M0),
    aps_dedup(M0, MW).

% ------------------------------------------------------------ where to look

% aps_scope(+Passages, +Tokens, -Chosen): the passages the question names by
% title; all of them when it names none.
aps_scope(Passages, T, Chosen) :-
    findall(P, ( aeterna_member(P, Passages), P = Title-_, aps_names_title(T, Title) ), Named),
    ( Named = [_|_] -> Chosen = Named ; Chosen = Passages ).

aps_names_title(T, Title) :-
    aps_lower_tokens(Title, TT), aps_content(TT, [A, B|_]),
    aps_sublist_gap(A, B, T).

aps_sublist_gap(A, B, T) :- aeterna_append(_, [A|Rest], T), aps_within(B, Rest, 3), !.
aps_within(X, [X|_], _) :- !.
aps_within(X, [_|R], N) :- N > 0, N1 is N - 1, aps_within(X, R, N1).

% aps_region(+Chosen, +Tokens, -Region): the sentences to read, each a list
% of normalised words. The paragraphs the question names; else every one.
aps_region(Chosen, T, Region) :-
    aps_paragraph_numbers(T, Ns),
    findall(S,
            ( aeterna_member(_-Ps, Chosen), aeterna_member(N-Text, Ps),
              ( Ns == [] -> N > 0 ; aeterna_memberchk(N, Ns) ),
              aps_sentences(Text, Ss), aeterna_member(S, Ss) ),
            Region0),
    ( Region0 == [] -> findall(S, ( aeterna_member(_-Ps, Chosen), aeterna_member(_-Tx, Ps),
                                    aps_sentences(Tx, Ss), aeterna_member(S, Ss) ), Region)
    ; Region = Region0 ).

% "paragraph 4", "paragraphs 4-6", "paragraphs 10 and 11", "paragraphs 44 through 52"
aps_paragraph_numbers(T, Ns) :-
    findall(N, ( aeterna_append(_, [P|Rest], T), aeterna_memberchk(P, [paragraph, paragraphs]),
                 aps_numbers(Rest, L), aeterna_member(N, L) ), Ns0),
    sort(Ns0, Ns).

aps_numbers([A, '-', B|_], L) :- aps_num(A, X), aps_num(B, Y), !, aps_range(X, Y, L).
% The tokenizer drops a dash: "paragraphs 2-4" arrives as 2 4.
aps_numbers([A, B|_], L) :- aps_num(A, X), aps_num(B, Y), Y > X, !, aps_range(X, Y, L).
aps_numbers([A, Through, B|_], L) :- aeterna_memberchk(Through, [through, to]), aps_num(A, X), aps_num(B, Y), !, aps_range(X, Y, L).
aps_numbers([A, and, B|_], [X, Y]) :- aps_num(A, X), aps_num(B, Y), !.
aps_numbers([A|_], [X]) :- aps_num(A, X), !.
aps_numbers(_, []).

aps_range(X, Y, L) :- Y >= X, Y - X < 60, !, findall(N, between(X, Y, N), L).
aps_range(X, _, [X]).

aps_num(A, N) :- atom(A), atom_codes(A, Cs), Cs = [C|_], C >= 0'0, C =< 0'9, catch(number_codes(N, Cs), _, fail), integer(N).

% ------------------------------------------------------------ scoring

% aps_score(+Kind, +OptionText, +StemContent, +Region, +Counts, -Score)
% What a whole passage is about ("the main idea", "mostly about"): what it
% says throughout, not in one place. An option is
% read against every paragraph; its spread is the share of paragraphs
% holding its words (or synonyms), leaving out the passage's topic words
% (in half its paragraphs or more: every option names them). A detail is
% in one paragraph; the main idea is in many.
aps_score(gist(PWs), T, SC, Region, Counts, S) :- !,
    aps_lower_tokens(T, OW0), aps_content(OW0, OW),
    aps_overlap(OW, SC, Region, Counts, A),
    aps_topic_words(PWs, Topic),
    findall(W, ( aeterna_member(W, OW), aps_norm(W, N), \+ aeterna_memberchk(N, Topic) ), OWn),
    aeterna_length(PWs, NP),
    (   OWn == [] -> Spread = 0
    ;   findall(x, ( aeterna_member(P, PWs), aps_gist_hit(OWn, P) ), Hits),
        aeterna_length(Hits, H), Spread is H / max(1, NP)
    ),
    aps_gist_weight(GW),
    S is 0.3 * A + GW * Spread.
aps_gist_weight(4.0).

% A paragraph holds one of the words itself or a synonym of it: no looser
% match, or every option would seem to be everywhere.
aps_gist_hit(OWn, P) :-
    aeterna_member(W, OWn), aps_norm(W, N),
    (   aeterna_memberchk(N, P)
    ;   aps_synonym(W, Y), aps_norm(Y, YN), aeterna_memberchk(YN, P)
    ), !.

aps_score(theme(End), T, SC, Region, Counts, S) :- !,
    aps_lower_tokens(T, OW0), aps_content(OW0, OW),
    aps_overlap(OW, SC, Region, Counts, A),
    aps_overlap(OW, [], End, Counts, B),
    aps_meaning_words(OW, MW),
    (   MW == [] -> C = 0
    ;   aps_flatten(Region, All), aps_match_sum(MW, [All], Counts, M), aeterna_length(MW, K), C is M / sqrt(K)
    ),
    aps_theme_signs(OW, End, Th),
    aps_theme_weight(TW),
    ( aps_raw_t(Raw) -> aps_extreme_cost(OW0, Raw, X) ; X = 0 ),
    S is 0.5 * A + 0.5 * B + 0.5 * C + TW * Th - X.
aps_score(phrase(M), T, SC, Region, Counts, S) :- !,
    aps_lower_tokens(T, OW0), aps_content(OW0, OW),
    aps_match_sum(OW, [M], [], A),
    aps_overlap(OW, SC, Region, Counts, O),
    aeterna_length(OW, N), ( N > 0 -> S is A / sqrt(N) + 0.2 * O ; S = 0 ).
aps_score(view, T, SC, Region, Counts, S) :- !,
    aps_lower_tokens(T, OW0), aps_content(OW0, OW),
    aps_overlap(OW, SC, Region, Counts, O),
    ( aeterna_member(W, OW0), aps_inner_word(W) -> I = 1 ; I = 0 ),
    S is 0.3 * O + 1.5 * I.
aps_score(structure(Signals), T, _, _, _, S) :- !,
    aps_lower_tokens(T, W), aps_structure_name(W, Name),
    ( aeterna_memberchk(Name-S0, Signals) -> S = S0 ; S = 0 ).
aps_score(story(Words, Pos), T, _, _, _, S) :- !,
    aps_lower_tokens(T, [Part]), aps_story_score(Part, Words, Pos, S).
aps_score(support(EW), T, _, Region, Counts, S) :- !,
    aps_lower_tokens(T, OW0), aps_content(OW0, OW),
    aps_match_sum(EW, [OW], Counts, A),
    aps_overlap(OW, [], Region, Counts, B),
    S is A + 0.25 * B.
aps_score(dictionary(Word, Defs, Context), T, _, _, _, S) :- !,
    aps_lower_tokens(T, OT),
    (   aeterna_member(N0, OT), aps_num(N0, N), aeterna_member(N-D, Defs)
    ->  aps_lower_tokens(D, DW0), aps_content(DW0, DW),
        aps_lower_tokens(Context, CW0), aps_content(CW0, CW0c),
        aps_drop(Word, CW0c, CW),
        aps_sense_fit(DW, CW, S)
    ;   S = 0
    ).
aps_score(prefix(Meaning), T, _, _, _, S) :- !,
    aps_lower_tokens(T, [W|_]),
    (   aps_prefix(P, Meaning), atom_concat(P, Rest, W), atom_length(Rest, L), L >= 3,
        aps_is_word(Rest)
    ->  S = 3
    ;   S = 0
    ).
aps_score(helps(Word), T, _, Region, Counts, S) :- !,
    aps_lower_tokens(T, OW0), aps_content(OW0, OW),
    aps_relatedness(Word, OW, R),
    aps_overlap(OW, [], Region, Counts, B),
    S is R + 0.1 * B.
aps_score(meaning(Word), T, _, _, _, S) :- !,
    aps_lower_tokens(T, OW0), aps_content(OW0, OW),
    aps_relatedness(Word, OW, S).
aps_score(overlap, T0, SC, Region, Counts, S) :-
    aps_asserted_part(T0, T),
    aps_lower_tokens(T, OW0), aps_content(OW0, OW),
    aps_overlap(OW, SC, Region, Counts, S0),
    ( aps_named_t(Named), Named = [_|_] -> aps_role_bonus(OW0, Named, R) ; R = 0 ),
    ( aps_raw_t(Raw) -> aps_extreme_cost(OW0, Raw, X) ; X = 0 ),
    aps_order_bonus(OW, Ob),
    S is S0 + R - X + Ob.

% Time order. "How did she first learn", "at first", "in the beginning"
% ask about the start of a passage; "finally", "in the end", "at last"
% about its end. An option whose words are found in that part, rather than
% elsewhere, is about the time asked of.
aps_order_bonus(_, 0) :- aps_off(order), !.
aps_order_bonus(OW, B) :-
    aps_order_t(PWs, Focus), !,
    findall(In, ( aeterna_member(W, OW), aps_nth(I, PWs, P), aps_gist_hit([W], P),
                  ( aeterna_memberchk(I, Focus) -> In = 1 ; In = 0 ) ), Hits),
    aeterna_length(Hits, K),
    (   K =:= 0 -> B = 0
    ;   aps_sum(Hits, KI), aps_order_weight(OWt), B is OWt * (KI / K - 0.5)
    ).
aps_order_bonus(_, 0).
aps_order_weight(1.5).

aps_nth(I, L, X) :- aps_nth_(L, 1, I, X).
aps_nth_([X|_], I, I, X).
aps_nth_([_|R], I0, I, X) :- I1 is I0 + 1, aps_nth_(R, I1, I, X).

aps_order_question(T, start) :-
    aps_paragraph_numbers(T, []),
    (   aps_sublist([first], T), \+ aps_sublist([first, paragraph], T), \+ aps_sublist([first, sentence], T),
        \+ aps_sublist([first, stanza], T), \+ aps_sublist([first, section], T)
    ;   aps_sublist([in, the, beginning], T) ; aps_sublist([at, the, beginning], T)
    ), !.
aps_order_question(T, end) :-
    aps_paragraph_numbers(T, []),
    (   aeterna_memberchk(finally, T) ; aps_sublist([in, the, end], T) ; aps_sublist([at, the, end], T)
    ;   aps_sublist([at, last], T)
    ), !.

:- dynamic(aps_order_t/2).
aps_order_setup(Chosen, SRaw) :-
    retractall(aps_order_t(_, _)),
    (   aps_order_question(SRaw, Which), aps_paragraph_words(Chosen, PWs)
    ->  aeterna_length(PWs, N), Third is max(1, N // 3),
        (   Which == start -> findall(I, between(1, Third, I), Focus)
        ;   From is N - Third + 1, findall(I, between(From, N, I), Focus)
        ),
        assertz(aps_order_t(PWs, Focus))
    ;   true
    ).


% "Very complex", "better than people", "always", "only": a strong word the
% passage does not use itself is a claim beyond it (what a reader is taught
% to be wary of), unless a sentence of the passage uses it of the option's
% own words. "Not always", "not all" are the opposite, and careful.
aps_extreme_cost(_, _, 0) :- aps_off(extreme), !.
aps_extreme_cost(OW, Raw, X) :-
    aps_content(OW, CW),
    findall(c, ( aeterna_append(Pre, [W|_], OW), aps_extreme_word(W),
                 \+ aeterna_append(_, [not], Pre),
                 \+ ( aeterna_member(Sent, Raw), aeterna_memberchk(W, Sent),
                      aeterna_member(C, CW), aps_norm(C, CN), aeterna_member(X, Sent), aps_norm(X, CN) ) ), Cs),
    aeterna_length(Cs, K), aps_extreme_weight(Wt), X is Wt * K.
aps_extreme_weight(0.3).
aps_extreme_word(W) :- aeterna_memberchk(W, [very, always, never, only, completely, entirely, totally, better, worse,
    best, worst, must, should, everyone, everything, nobody, none, nothing, impossible, forever, all, too,
    than, most]).

% The raw sentences (every word kept) of the paragraphs the question reads
% (all, when it names none) that use a strong word, for what it is used of.
% Only those are kept: the reader keeps them once a question.
aps_raw_words(Chosen, SRaw, Sents) :-
    aps_paragraph_numbers(SRaw, Ns),
    findall(Ws, ( aeterna_member(_-Ps, Chosen), aeterna_member(N-Tx, Ps), ( Ns == [] -> true ; aeterna_memberchk(N, Ns) ),
                  aps_raw_sents(Tx, Ws), aeterna_member(W, Ws), aps_extreme_word(W) ), Sents0),
    aps_dedup(Sents0, Sents).
aps_raw_sents(Tx, Ws) :-
    atom_codes(Tx, Cs), aps_split_sentences(Cs, Parts),
    aeterna_member(P, Parts), atom_codes(A, P), aps_lower_tokens(A, Ws).

% "The bridge was built of stone, not iron.": what the option asserts is before
% ", not"; the word it rules out is usually in the passage too (that is why
% it is named), so it must not count as support.
aps_asserted_part(T, A) :-
    atom(T), atom_codes(T, Cs), atom_codes(', not ', M),
    aeterna_append(Pre, T1, Cs), aeterna_append(M, _, T1), Pre \== [], !,
    atom_codes(A, Pre).
aps_asserted_part(T, T).

% ------------------------------------------------------------ what a paragraph does
%
% "What does paragraph 9 mainly explain?" "a process for ...", "the reason
% ...", "the problem ...": such an option names what the paragraph does,
% and the paragraph shows it by its signals, not by the word. A process is
% told in steps and repeats (each week, then, the next day); a reason or an
% effect is said with because, so, as a result; a problem with trouble
% words; a comparison with both, unlike. Measured per hundred words of the
% paragraphs the question names (only then), and weighted beside overlap.

aps_named_words(Chosen, SRaw, Words) :-
    aps_paragraph_numbers(SRaw, Ns), Ns = [_|_], !,
    findall(W, ( aeterna_member(_-Ps, Chosen), aeterna_member(N-Tx, Ps), aeterna_memberchk(N, Ns),
                 aps_lower_tokens(Tx, Ws), aeterna_member(W, Ws) ), Words).
aps_named_words(_, _, []).

aps_role_bonus(OW, Named, R) :-
    findall(B, ( aeterna_member(W, OW), aps_role_noun(W, Role),
                 aps_role_rate(Role, Named, Rate), B is min(1.0, Rate / 4) ), Bs),
    aps_max([0|Bs], R0), aps_role_weight(Wt), R is Wt * R0.
aps_role_weight(0.5).

aps_role_noun(W, Role) :- aps_base(W, B), aps_role_of(B, Role), !.
aps_role_of(B, process) :- aeterna_memberchk(B, [process, step, steps, method, procedure, routine, way, schedule]).
aps_role_of(B, cause) :- aeterna_memberchk(B, [reason, cause, why, effect, result, outcome, consequence]).
aps_role_of(B, problem) :- aeterna_memberchk(B, [problem, challenge, trouble, difficulty, conflict, struggle]).
aps_role_of(B, compare) :- aeterna_memberchk(B, [comparison, difference, similarity, contrast]).

aps_role_rate(Role, Words, Rate) :-
    aeterna_length(Words, N), N > 0,
    findall(x, ( aeterna_append(_, [W|Rest], Words), aps_role_signal(Role, W, Rest) ), Xs),
    aeterna_length(Xs, K), Rate is 100 * K / N.

aps_role_signal(process, W, _) :- aeterna_memberchk(W, [then, next, first, after, afterward, finally, each, every, later,
    following, until, before, step, week, day, daily, weekly, minutes]).
aps_role_signal(cause, W, R) :- aps_structure_signal(cause, W, R).
aps_role_signal(cause, W, _) :- aeterna_memberchk(W, [so, since, why, reason]).
aps_role_signal(problem, W, _) :- aps_trouble_word(W).
aps_role_signal(compare, W, R) :- aps_structure_signal(compare, W, R).

% aps_overlap(+OptionWords, +StemWords, +Region, +Counts, -Score): how well
% the region bears the option out: the option's words found there, rare
% words counting more, the best single sentence counting again with the
% question's own words (a sentence with none of them is not where the
% question points), over the option's length to the power 0.75 (so a
% long option is not right for being long, nor a short one for being short).
aps_overlap([], _, _, _, 0) :- !.
aps_overlap(OW, SC, Region, Counts, S) :-
    aps_cover(OW, Region, Counts, Cover),
    findall(X, ( aeterna_member(Sent, Region),
                 aps_match_sum(OW, [Sent], Counts, A), A > 0,
                 aps_match_sum(SC, [Sent], Counts, B),
                 ( SC == [] -> true ; B > 0 ),
                 X is A + 0.5 * B ), Xs),
    aps_max([0|Xs], Best),
    aps_local(OW, SC, Region, Counts, Local),
    aps_local_weight(LW),
    aeterna_length(OW, N),
    S is (Cover + Best + LW * Local) / N ** 0.75.

% How much of the option one stretch of three sentences bears out. An
% answer says again what one place in the passage says; a wrong option is
% often made of the passage's words from here and there.
aps_cover(OW, Region, Counts, Cover) :-
    aps_cover_mode(M), M == all, !,
    aps_flatten(Region, All), aps_match_sum(OW, [All], Counts, Cover).
aps_cover(OW, Region, Counts, Cover) :-
    findall(A, ( aeterna_append(_, [S1|R], Region),
                 ( R = [S2, S3|_] -> true ; R = [S2] -> S3 = [] ; S2 = [], S3 = [] ),
                 aeterna_append(S1, S2, S12), aeterna_append(S12, S3, Win),
                 aps_match_sum(OW, [Win], Counts, A) ), As),
    aps_max([0|As], Cover).
aps_cover_mode(all).

% Where the question points: the three sentences that hold most of the
% question's own words, each with the sentences beside it. The option's
% words found there count again: the answer to "how did she first learn
% to draw?" is beside "learn" and "draw", not wherever the option's words
% happen to be.
% The windows are found once per question (aps_windows_t).
aps_local(OW, _, _, Counts, Local) :-
    ( aps_windows_t(Wins) -> true ; Wins = [] ),
    findall(A, ( aeterna_member(Win, Wins), aps_match_sum(OW, [Win], Counts, A) ), As),
    aps_max([0|As], Local).

aps_windows([], _, _, []) :- !.
aps_windows(SC, Region, Counts, Wins) :-
    aps_number_sentences(Region, 0, Numbered),
    findall(K-I, ( aeterna_member(I-Sent, Numbered), aps_match_sum(SC, [Sent], Counts, B), B > 0, K is -B ), Ks0),
    keysort(Ks0, Ks), aps_first(3, Ks, Top),
    findall(Win, ( aeterna_member(_-I, Top), I0 is I - 1, I2 is I + 1,
                   findall(W, ( aeterna_member(J-Sn, Numbered), J >= I0, J =< I2, aeterna_member(W, Sn) ), Win) ), Wins).
aps_local_weight(0.5).

% aps_match_sum(+Words, +[Sentence], +Counts, -Sum): each word's weight when
% it, or a word the dictionary gives as its synonym, is in the sentence.
aps_match_sum(Words, [Sent], Counts, Sum) :-
    aps_dedup(Words, Ws),
    aps_norms(Sent, SN),
    aps_weights(Ws, SN, Sent, Counts, 0, Sum).
aps_weights([], _, _, _, S, S).
aps_weights([W|Ws], SN, Sent, Counts, S0, S) :-
    aps_norm(W, N),
    (   aeterna_memberchk(N, SN) -> aps_ic(N, Counts, I), S1 is S0 + I
    ;   aps_synonym(W, Y), aps_norm(Y, YN), aeterna_memberchk(YN, SN) -> aps_ic(YN, Counts, I), S1 is S0 + 0.6 * I
    ;   aps_irregular_meets(W, N, SN, X) -> aps_ic(X, Counts, I), S1 is S0 + 0.9 * I
    ;   aeterna_member(X, SN), aps_derived(N, X) -> aps_ic(X, Counts, I), S1 is S0 + 0.8 * I
    ;   aps_root(N, R), aeterna_member(X, SN), X \== N, aps_root(X, R) -> aps_ic(X, Counts, I), S1 is S0 + 0.7 * I
    ;   aps_base(W, WB), aeterna_member(X, Sent), X \== W, aps_ancestors(X, As), aeterna_memberchk(WB, As)
    ->  aps_ic(N, Counts, I), S1 is S0 + 0.5 * I
    ;   S1 = S0
    ),
    aps_weights(Ws, SN, Sent, Counts, S1, S).

% An irregular verb form and its base ("found", "find"; "built", "build"),
% or two forms of one base ("ran", "runs"). Only here, as a match a little
% weaker than the word itself: made the word's norm, "left" and "saw" would
% be taken for leave and see everywhere.
aps_irregular_meets(W, N, SN, X) :-
    current_predicate(aeterna_verb_base/2),
    ( aeterna_verb_base(W, B0) -> B = B0 ; B = N ),
    aeterna_member(X, SN), X \== N,
    ( X == B -> true ; aeterna_verb_base(X, B) ), !.

% aps_root(+Norm, -Root): a word's family, two steps down: a suffix that
% makes a quality or a thing goes, the rest is stemmed, and an irregular
% verb is its base. "meaningful" is meaning, mean; "meant" is mean.
aps_root_calc(N, R) :-
    (   aeterna_member(Suf, [fulness, fulnes, ful, ness, nes, ous, al, en, ic, ish]),
        atom_concat(St, Suf, N), atom_length(St, L), L >= 3 -> true
    ;   St = N
    ),
    aps_norm(St, St1),
    (   current_predicate(aeterna_verb_base/2), aeterna_verb_base(St1, B) -> R = B ; R = St1 ).

% aps_derived(?A, ?B): one word made from the other by a suffix that keeps
% its meaning: wood and wooden, care and careful, dark
% and darkness. Never -less, which says the opposite.
aps_derived(A, B) :- atom(A), atom(B), A \== B, ( aps_derived1(A, B) -> true ; aps_derived1(B, A) ).
aps_derived1(Long, Short) :-
    atom_length(Short, LS), LS >= 3,
    atom_concat(Short, Suf, Long),
    aeterna_memberchk(Suf, [en, y, ful, ness, al, ern, ic, ous, ish]).

% aps_ancestors(+Word, -Broader): what the dictionary says Word is a kind
% of, four steps up: its "Broader:" line, and the head noun of its first
% noun sense ("wolf: a wild dog ..." gives dog, and dog gives animal). So
% "animals" in an option is borne out by "wolf" in the story.
:- dynamic(aps_anc_t/2).
aps_ancestors(W, As) :- aps_base(W, B), ( aps_anc_t(B, As) -> true ; aps_walk_up([B], 4, [], As), assertz(aps_anc_t(B, As)) ).

aps_walk_up(_, 0, Acc, Acc) :- !.
aps_walk_up([], _, Acc, Acc) :- !.
aps_walk_up(Ws, D, Acc, As) :-
    findall(U, ( aeterna_member(W, Ws), aps_broader(W, U), \+ aeterna_memberchk(U, Acc) ), Us0),
    aps_dedup(Us0, Us),
    aeterna_append(Acc, Us, Acc1), D1 is D - 1,
    aps_walk_up(Us, D1, Acc1, As).

aps_broader(W, U) :-
    aeterna_entry(W, Text), atom_codes(Text, Cs),
    (   atom_codes('Broader: ', Mark), aeterna_append(_, T, Cs), aeterna_append(Mark, Rest, T), !,
        ( aeterna_append(Line, [0'\n|_], Rest) -> true ; Line = Rest ),
        atom_codes(LA, Line), aps_lower_tokens(LA, Us), aeterna_member(U, Us)
    ;   aps_noun_senses(Text, [Sense|_]), aps_lower_tokens(Sense, ST),
        aps_head_noun(ST, U0), aps_base(U0, U), U \== W
    ).

% The head of a definition: the last word before it goes on ("of", "that",
% "with", "kept", a comma): "a domesticated carnivorous mammal kept as a pet".
aps_head_noun(ST, H) :-
    aps_before_cut(ST, Pre), Pre \== [], aeterna_append(_, [H], Pre), \+ ag_stop(H).
aps_before_cut([], []).
aps_before_cut([W|_], []) :- aeterna_memberchk(W, [of, that, which, who, with, used, kept, made, from, for, in, on, or, and,
                                                    especially, often, usually, such]), !.
aps_before_cut([W|Ws], [W|Ps]) :- aps_before_cut(Ws, Ps).

% aps_relatedness(+Word, +OptionWords, -Score): what the dictionary says of
% Word against each word of an option: a synonym, in either direction,
% counts most; a word of its definition next; a synonym shared, or a word of
% both definitions, least.
aps_relatedness(Word, OW, S) :-
    aps_base(Word, B),
    aps_related_words(B, Syn, Def),
    findall(X, ( aeterna_member(O, OW),
                 findall(X1, ( aps_bases(O, OB), aps_rel1(B, OB, O, Syn, Def, X1) ), X1s),
                 X1s = [_|_], aps_max(X1s, X) ), Xs),
    aps_sum(Xs, S).

aps_rel1(B, OB, O, Syn, Def, 3) :-
    ( aeterna_memberchk(OB, Syn) ; aeterna_memberchk(O, Syn)
    ; aps_related_words(OB, OSyn, _), aeterna_memberchk(B, OSyn) ), !.
aps_rel1(_, OB, O, _, Def, 2) :-
    aps_norm(O, ON), aps_norm(OB, OBN),
    aeterna_member(D, Def), aps_norm(D, DN), ( DN == ON ; DN == OBN ), !.
aps_rel1(_, OB, _, Syn, Def, 1) :-
    aps_related_words(OB, OSyn, ODef),
    (   aeterna_member(X, OSyn), aeterna_memberchk(X, Syn)
    ;   aeterna_member(X, ODef), aps_norm(X, XN), aeterna_member(Y, Def), aps_norm(Y, XN)
    ), !.
aps_rel1(_, _, _, _, _, 0).

% aps_sense_fit(+DefinitionWords, +ContextWords, -Score): a sense of a word
% fits a sentence when its definition's words, or their synonyms, are
% related to the sentence's words.
aps_sense_fit(DW, CW, S) :-
    findall(X, ( aeterna_member(D, DW), aps_fit1(D, CW, X) ), Xs), aps_sum(Xs, S0),
    aeterna_length(DW, N), ( N > 0 -> S is S0 / sqrt(N) ; S = 0 ).
aps_fit1(D, CW, 2) :- aps_norm(D, DN), aeterna_member(C, CW), aps_norm(C, DN), !.
aps_fit1(D, CW, 1) :-
    aps_base(D, DB), aps_related_words(DB, Syn, Def),
    aeterna_member(C, CW), aps_base(C, CB),
    ( aeterna_memberchk(CB, Syn) ; aeterna_memberchk(CB, Def)
    ; aps_related_words(CB, CSyn, _), aeterna_memberchk(DB, CSyn) ), !.
aps_fit1(_, _, 0).

% The prefixes a fifth grader is taught, and what each means.
aps_prefix(re, again).     aps_prefix(re, back).
aps_prefix(un, not).       aps_prefix(in, not).     aps_prefix(im, not).
aps_prefix(dis, not).      aps_prefix(non, not).    aps_prefix(ir, not).
aps_prefix(il, not).       aps_prefix(un, opposite). aps_prefix(dis, opposite).
aps_prefix(pre, before).   aps_prefix(post, after). aps_prefix(mis, wrongly).
aps_prefix(mis, badly).    aps_prefix(over, too).   aps_prefix(under, below).
aps_prefix(sub, under).    aps_prefix(sub, below).  aps_prefix(inter, between).
aps_prefix(trans, across). aps_prefix(co, together). aps_prefix(de, remove).
aps_prefix(ex, out).       aps_prefix(semi, half).  aps_prefix(tri, three).
aps_prefix(bi, two).       aps_prefix(uni, one).    aps_prefix(multi, many).
aps_prefix(anti, against). aps_prefix(super, above). aps_prefix(fore, before).

% ------------------------------------------------------------ the dictionary

% aps_related_words(+Base, -Synonyms, -DefinitionWords)
aps_related_words(B, Syn, Def) :-
    aps_load_synonyms,
    findall(Y, aps_syn_t(B, Y), Syn),
    (   aeterna_entry(B, Text)
    ->  aps_definition_text(Text, DT), aps_lower_tokens(DT, D0), aps_content(D0, Def)
    ;   Def = []
    ).

aps_synonym(W, Y) :-
    aps_load_synonyms, aps_bases(W, B),
    (   var(Y) -> aps_syn_t(B, Y)
    ;   aps_syn_t(B, Y) -> true
    ;   current_predicate(aeterna_verb_base/2), aeterna_verb_base(Y, YB), YB \== Y, aps_syn_t(B, YB)
    ).

% A word's bases: its dictionary base, and its verb's when it is an
% irregular form ("built" is an adjective and also build's past).
aps_bases(W, B) :- aps_base(W, B).
aps_bases(W, B) :- current_predicate(aeterna_verb_base/2), aeterna_verb_base(W, B), \+ aps_base(W, B).

% "word — (pos) definition\nSynonyms: a, b\nAntonyms: ..." : the definition.
aps_definition_text(Text, DT) :-
    atom_codes(Text, Cs),
    ( aeterna_append(First, [0'\n|_], Cs) -> true ; First = Cs ),
    ( aeterna_append(_, [0')|After], First) -> true ; After = First ),
    atom_codes(DT, After).

aps_load_synonyms :- aps_syn_loaded, !.
aps_load_synonyms :-
    (   aeterna_entry(W, Text),
        atom_codes(Text, Cs),
        aeterna_append(_, [0'S, 0'y, 0'n, 0'o, 0'n, 0'y, 0'm, 0's, 0':, 0' |Rest], Cs),
        ( aeterna_append(Line, [0'\n|_], Rest) -> true ; Line = Rest ),
        atom_codes(LA, Line), aps_lower_tokens(LA, Ys),
        aeterna_member(Y, Ys), Y \== W, \+ ag_stop(Y),
        assertz(aps_syn_t(W, Y)), assertz(aps_syn_t(Y, W)),
        fail
    ;   true
    ),
    assertz(aps_syn_loaded).

% aps_base(+Word, -Base): the dictionary's headword for an inflected form:
% painted -> paint, bridges -> bridge, hoped -> hope, digging -> dig.
aps_base_calc(W, W) :- aeterna_entry(W, _), !.
aps_base_calc(W, B) :-
    aps_inflection(Suf, Add), atom_concat(Stem, Suf, W), atom_length(Stem, L), L >= 2,
    atom_concat(Stem, Add, B), aeterna_entry(B, _), !.
aps_base_calc(W, B) :-
    aeterna_member(Suf, [ed, ing, er, est]), atom_concat(Stem, Suf, W),
    atom_codes(Stem, Cs), aeterna_append(S1, [C, C], Cs), aeterna_append(S1, [C], BC),
    atom_codes(B, BC), aeterna_entry(B, _), !.
aps_base_calc(W, W).

% -s before -es: "hopes" is hope, "boxes" box ("boxe" is no word).
aps_inflection(ies, y). aps_inflection(s, ''). aps_inflection(es, '').
aps_inflection(ed, e). aps_inflection(ed, ''). aps_inflection(ied, y).
aps_inflection(ing, e). aps_inflection(ing, ''). aps_inflection(ly, '').
aps_inflection(er, ''). aps_inflection(er, e). aps_inflection(est, '').

aps_is_word(W) :- ( aeterna_word(W, _, _) ; aeterna_entry(W, _) ; aps_base(W, B), B \== W ), !.

% A dictionary entry quoted in the question: "bark: n. 1. the sound a dog
% makes 2. the outer layer of a tree ..." gives [1-'the sound a dog makes', ...].
aps_box_definitions(Stem, Word, Defs) :-
    atom_codes(Stem, Cs), atom_codes(Word, Wc),
    aeterna_append(Wc, [0':|After], Tail), aeterna_append(_, Tail, Cs), !,
    aps_numbered(After, 1, Defs).
aps_box_definitions(_, _, []).

aps_numbered(Cs, N, [N-D|Ds]) :-
    number_codes(N, Nc), aeterna_append(Nc, [0'., 0' |After], T), aeterna_append(_, T, Cs), !,
    N1 is N + 1, number_codes(N1, N1c),
    (   aeterna_append(Body, Tail, After), aeterna_append(N1c, [0'., 0' |_], Tail)
    ->  aps_cut_tail(Body, B2), atom_codes(D, B2), aps_numbered(Tail, N1, Ds)
    ;   aps_cut_tail(After, B2), atom_codes(D, B2), Ds = []
    ).
aps_numbered(_, _, []).

% The definition ends before the question that follows it, and before a
% part of speech ("v.") that starts the next group of senses.
aps_cut_tail(Cs, Out) :-
    (   aeterna_append(Out0, [0' , 0'W, 0'h|_], Cs) -> true ; Out0 = Cs ),
    (   aeterna_append(Out, [0' , C, 0'.|_], Out0), C >= 0'a, C =< 0'z -> true ; Out = Out0 ).

% The sentence quoted "in the box": between "in the box." and the next
% "Now read" or question.
aps_box_context(Stem, Context) :-
    atom_codes(Stem, Cs),
    atom_codes('in the box. ', Box),
    aeterna_append(_, Tail, Cs), aeterna_append(Box, After, Tail), !,
    ( aeterna_append(C0, [0'N, 0'o, 0'w, 0' |_], After) -> true ; C0 = After ),
    atom_codes(Context, C0).
aps_box_context(Stem, Stem).

% ------------------------------------------------------------ words

aps_lower_tokens(Text, Ws) :-
    atom_codes(Text, Cs), aps_dashes(Cs, Cs1), atom_codes(T1, Cs1),
    ag_tokens(T1, W0), ag_lowers(W0, W1), aps_strip_all(W1, Ws).

% A dash between numbers is a token of its own ("4-6"), so ranges are read.
aps_dashes([], []).
aps_dashes([A, 0'-, B|R], [A, 0' , 0'-, 0' |R2]) :- A >= 0'0, A =< 0'9, B >= 0'0, B =< 0'9, !, aps_dashes([B|R], R2).
aps_dashes([C|R], [C|R2]) :- aps_dashes(R, R2).

aps_strip_all([], []).
aps_strip_all([W|Ws], [S|Ss]) :- atom_codes(W, Cs), ag_strip_quotes(Cs, C2), atom_codes(S, C2), aps_strip_all(Ws, Ss).

% Content words: not the grammar's stop words, nor the words every reading
% question is made of.
% "Support" is the test's verb ("which detail best supports the idea")
% only before what is supported; "the beams that support the
% roof" name a thing the question is about.
aps_content([], []).
aps_content([W|Ws], Cs) :-
    aeterna_memberchk(W, [support, supports]),
    Ws = [Next|_], \+ aeterna_memberchk(Next, [the, a, an, this, that, these, those, your, his, her, their, its,
                                                 idea, ideas, answer, claim, conclusion, statement, theme, point]), !,
    Cs = [W|Cs1], aps_content(Ws, Cs1).
aps_content([W|Ws], Cs) :-
    (   ( ag_stop(W) ; aps_test_word(W) ; atom_length(W, L), L < 3 ; aps_num(W, _) )
    ->  Cs = Cs1
    ;   Cs = [W|Cs1]
    ),
    aps_content(Ws, Cs1).

% (The last line: the frame of a purpose, "to reveal that ...", not its claim.)
aps_test_word(W) :- aeterna_memberchk(W,
    [paragraph, paragraphs, passage, passages, sentence, sentences, reader, author, authors, mainly,
     best, based, according, part, detail, details, answer, question, questions, read, box, following,
     suggest, suggests, show, shows, describe, describes, explain, explains, idea, ideas, main, most,
     likely, reason, purpose, word, words, phrase, used, mean, means, meaning, help, helps, understand,
     determine, correct, supports, support, because, why, does, the, your, our, we, i, me, my, us,
     would, agree, statement, choose, each,
     prove, proves, reveal, reveals, predict, predicts, emphasize, emphasizes, indicate, indicates,
     hint, hints, illustrate, illustrates, demonstrate, demonstrates, highlight, highlights]).

% The grammar's stem, made to meet the word's other forms: "communicating"
% is communicat, so when -ed or -ing was cut and the stem is no word but
% the stem and e is, it is that ("communicate", "faced" face); "stopped" is
% stopp, so a doubled last letter is single again when that is the word.
aps_norm_calc(W, N) :-
    ag_norm(W, N0),
    (   N0 \== W, ( atom_concat(_, ed, W) ; atom_concat(_, ing, W) ), \+ aeterna_entry(N0, _)
    ->  (   atom_concat(N0, e, NE), aeterna_entry(NE, _) -> N = NE
        ;   atom_codes(N0, Cs), aeterna_append(S, [C, C], Cs), aeterna_append(S, [C], S1),
            atom_codes(NS, S1), aeterna_entry(NS, _) -> N = NS
        ;   N = N0
        )
    ;   N = N0
    ).
aps_norms([], []).
aps_norms([W|Ws], [N|Ns]) :- aps_norm(W, N), aps_norms(Ws, Ns).

% A sentence is its content words; sentences end at . ! or ? and a space.
aps_sentences(Text, Ss) :-
    atom_codes(Text, Cs), aps_split_sentences(Cs, Parts),
    findall(W, ( aeterna_member(P, Parts), atom_codes(A, P), aps_lower_tokens(A, T), aps_content(T, W0), W0 \== [],
                 aps_idiom_extra(T, Ex), aeterna_append(W0, Ex, W) ), Ss).

% A sentence using an idiom also says what the idiom means ("Get rid of
% him." says remove him, make him leave), read beside its words
% (aeterna_idioms.pl: ai_idiom with x for one to three words, its first
% word in any form; ai_phrase word for word).
aps_idiom_extra(T, Extra) :-
    (   current_predicate(ai_idiom/2)
    ->  findall(E, ( ( ai_idiom(Ws, M) ; ai_phrase(Ws, M) ), aps_idiom_cheap(Ws, T), aps_idiom_at(Ws, T),
                     aeterna_member(E, M), E \== x ), Es0),
        aps_dedup(Es0, Es), aps_content(Es, Extra)
    ;   Extra = []
    ).
aps_idiom_cheap([_|Ws], T) :- \+ ( aeterna_member(W, Ws), W \== x, \+ aeterna_memberchk(W, T) ).
aps_idiom_at([W1|Ws], T) :-
    aeterna_append(_, [V|Rest], T), aps_same_verb(W1, V), aps_idiom_rest(Ws, Rest), !.
aps_same_verb(W, W) :- !.
aps_same_verb(W, V) :- aps_norm(V, N), aps_norm(W, N), !.
aps_same_verb(W, V) :- current_predicate(aeterna_verb_base/2), aeterna_verb_base(V, W).
aps_idiom_rest([], _).
aps_idiom_rest([x|Ws], T) :- !, aeterna_append(X, R, T), X = [_|_], aeterna_length(X, L), ( L > 3 -> !, fail ; true ), aps_idiom_rest(Ws, R).
aps_idiom_rest([W|Ws], [W|R]) :- aps_idiom_rest(Ws, R).

aps_split_sentences([], []) :- !.
aps_split_sentences(Cs, [S|Ss]) :-
    (   aeterna_append(S0, [E, 0' |Rest], Cs), aeterna_memberchk(E, [0'., 0'!, 0'?])
    ->  aeterna_append(S0, [E], S), aps_split_sentences(Rest, Ss)
    ;   S = Cs, Ss = []
    ).

% Counts of each normalised content word over all the passages, for weights.
aps_counts(Passages, Counts) :-
    findall(N, ( aeterna_member(_-Ps, Passages), aeterna_member(_-T, Ps),
                 aps_lower_tokens(T, W0), aps_content(W0, W), aeterna_member(X, W), aps_norm(X, N) ), All),
    aps_msort(All, Sorted), aps_runs(Sorted, Counts).

aps_runs([], []).
aps_runs([X|Xs], [X-N|R]) :- aps_take(X, Xs, 1, N, Rest), aps_runs(Rest, R).
aps_take(X, [X|Xs], N0, N, R) :- !, N1 is N0 + 1, aps_take(X, Xs, N1, N, R).
aps_take(_, R, N, N, R).

% The weight of a word: log(1 + 1/count); a word the passages lack, as if
% it were there once.
% The normal form, dictionary base and word family of a word depend on the
% word and the dictionary only, and the matcher asks for them for every word
% of every sentence again and again: each is worked out once and kept.
:- dynamic(aps_norm_t/2).
:- dynamic(aps_base_t/2).
:- dynamic(aps_root_t/2).
aps_norm(W, N) :-
    (   atom(W)
    ->  ( aps_norm_t(W, N0) -> true ; aps_norm_calc(W, N0), assertz(aps_norm_t(W, N0)) ), N = N0
    ;   aps_norm_calc(W, N)
    ).
aps_base(W, B) :-
    (   atom(W)
    ->  ( aps_base_t(W, B0) -> true ; ( aps_base_calc(W, B1) -> B0 = B1 ; B0 = '$none' ), assertz(aps_base_t(W, B0)) ),
        B0 \== '$none', B = B0
    ;   aps_base_calc(W, B)
    ).
aps_root(W, R) :-
    (   atom(W)
    ->  ( aps_root_t(W, R0) -> true ; ( aps_root_calc(W, R1) -> R0 = R1 ; R0 = '$none' ), assertz(aps_root_t(W, R0)) ),
        R0 \== '$none', R = R0
    ;   aps_root_calc(W, R)
    ).

aps_ic(N, Counts, I) :- ( aeterna_memberchk(N-C, Counts) -> true ; C = 1 ), I is log(1 + 1 / C).

% ------------------------------------------------------------ lists

aps_sublist(Sub, L) :- aeterna_append(_, T, L), aeterna_append(Sub, _, T), !.
aps_sublist_nd(Sub, L) :- aeterna_append(_, T, L), aeterna_append(Sub, _, T).
aps_flatten(Ls, F) :- findall(X, ( aeterna_member(L, Ls), aeterna_member(X, L) ), F).
aps_dedup(L, D) :- sort(L, D).
aps_drop(_, [], []).
aps_drop(X, [X|T], R) :- !, aps_drop(X, T, R).
aps_drop(X, [Y|T], [Y|R]) :- aps_drop(X, T, R).
aps_sum(L, S) :- aps_sum(L, 0, S).
aps_sum([], S, S).
aps_sum([X|Xs], S0, S) :- S1 is S0 + X, aps_sum(Xs, S1, S).
aps_max([X|Xs], M) :- aps_max(Xs, X, M).
aps_max([], M, M).
aps_max([X|Xs], M0, M) :- ( X > M0 -> aps_max(Xs, X, M) ; aps_max(Xs, M0, M) ).

% aps_best(+Scored, -Letter, -Best, -Second): the highest score (the first
% of equals), and the runner-up's.
aps_best([S-L|Rest], Letter, Best, Second) :-
    aps_best(Rest, S-L, none, Letter, Best, Second).
aps_best([], S-L, Sec, L, S, Second) :- ( Sec == none -> Second = S ; Second = Sec ).
aps_best([S-L|Rest], S0-L0, Sec, Letter, Best, Second) :-
    (   S > S0
    ->  aps_best(Rest, S-L, S0, Letter, Best, Second)
    ;   ( Sec == none -> Sec1 = S ; Sec1 is max(Sec, S) ),
        aps_best(Rest, S0-L0, Sec1, Letter, Best, Second)
    ).

% ------------------------------------------------------------ with Intellectus
%
% The rules and Intellectus work a question out together, as Aeterna does
% with a passage the user gave it: the rules choose what to read (the
% sentences the question points to), Intellectus reads them and answers in
% its own words, and the rules weigh each option against that answer as
% well as against the passage. Its answer is evidence, never the verdict:
% "The passage does not say" adds nothing, and an option it does not bear
% out is not ruled out.

% aeterna_passage_window(+Passages, +Stem, -Window, -Question): the text for
% Intellectus to read (about 70 words around the sentence that best matches
% the question, in the paragraphs it names) and the question itself (the
% stem's last sentence, without "Part A").
aeterna_passage_window(Passages, Stem, Window, Question) :-
    aps_lower_tokens(Stem, SRaw),
    aps_scope(Passages, SRaw, Chosen),
    aps_paragraph_numbers(SRaw, Ns),
    findall(R, ( aeterna_member(_-Ps, Chosen), aeterna_member(N-Text, Ps),
                 ( Ns == [] -> N > 0 ; aeterna_memberchk(N, Ns) ),
                 aps_raw_sentences(Text, Rs), aeterna_member(R, Rs) ), Raw0),
    ( Raw0 == [] -> findall(R, ( aeterna_member(_-Ps, Chosen), aeterna_member(_-Tx, Ps),
                                 aps_raw_sentences(Tx, Rs), aeterna_member(R, Rs) ), Raw) ; Raw = Raw0 ),
    aps_question(Stem, Question),
    aps_lower_tokens(Question, QT), aps_content(QT, QC),
    aps_counts(Passages, Counts),
    aps_number_sentences(Raw, 1, Numbered),
    findall(Neg-I, ( aeterna_member(I-R, Numbered), aps_lower_tokens(R, RT), aps_content(RT, RC),
                     aps_match_sum(QC, [RC], Counts, Sc), Neg is -Sc ), Keyed),
    keysort(Keyed, [_-Best|_]),
    aps_grow(Numbered, Best, Best, 70, Window).

aps_number_sentences([], _, []).
aps_number_sentences([R|Rs], I, [I-R|Ns]) :- I1 is I + 1, aps_number_sentences(Rs, I1, Ns).

% Widen [From, To] a sentence at a time, after then before, while it stays
% within Limit words.
aps_grow(Numbered, From, To, Limit, Window) :-
    aps_span_text(Numbered, From, To, Text, Words),
    T1 is To + 1, F1 is From - 1,
    (   aeterna_memberchk(T1-_, Numbered), aps_span_text(Numbered, From, T1, _, W1), W1 =< Limit
    ->  aps_grow(Numbered, From, T1, Limit, Window)
    ;   aeterna_memberchk(F1-_, Numbered), aps_span_text(Numbered, F1, To, _, W2), W2 =< Limit
    ->  aps_grow(Numbered, F1, To, Limit, Window)
    ;   _ = Words, Window = Text
    ).

aps_span_text(Numbered, From, To, Text, Words) :-
    findall(R, ( aeterna_member(I-R, Numbered), I >= From, I =< To ), Rs),
    atomic_list_concat(Rs, ' ', Text),
    aps_lower_tokens(Text, T), aeterna_length(T, Words).

aps_raw_sentences(Text, Rs) :-
    atom_codes(Text, Cs), aps_split_sentences(Cs, Parts),
    findall(R, ( aeterna_member(P, Parts), P \== [], atom_codes(R, P) ), Rs).

% The question: the stem's last sentence ending in "?" (else its last
% sentence), without a leading "Part A" or "Part B".
aps_question(Stem, Q) :-
    aps_raw_sentences(Stem, Rs),
    (   aps_last_question(Rs, Q0) -> true ; aeterna_append(_, [Q0], Rs) -> true ; Q0 = Stem ),
    atom_codes(Q0, Cs0),
    atom_codes('Part A ', PA), atom_codes('Part B ', PB),
    (   ( aeterna_append(PA, Cs, Cs0) ; aeterna_append(PB, Cs, Cs0) ) -> true ; Cs = Cs0 ),
    atom_codes(Q, Cs).
aps_last_question(Rs, Q) :-
    aeterna_append(_, [Q|After], Rs), sub_atom(Q, _, 1, 0, '?'),
    \+ ( aeterna_member(A, After), sub_atom(A, _, 1, 0, '?') ), !.

% aeterna_passage_choose_read(+Passages, +Stem, +Options, +Earlier, +Reading,
% -Letter, -Why): as aeterna_passage_choose, with Intellectus's Reading of
% the window weighed in. aeterna_passage_rank_read likewise.
aeterna_passage_choose_read(Passages, Stem, Options, Earlier, Reading, Letter, Why) :-
    aps_scored_read(Passages, Stem, Options, Earlier, Reading, Kind, Scored),
    aps_best(Scored, Letter, Best, Second),
    ( Best > Second -> Why = Kind-Best ; Why = guess(Kind)-Best ).

aeterna_passage_rank_read(Passages, Stem, Options, Earlier, Reading, Letters) :-
    aps_scored_read(Passages, Stem, Options, Earlier, Reading, _, Scored),
    aps_number_each(Scored, 0, Keyed), keysort(Keyed, Sorted),
    findall(L, aeterna_member(_-L, Sorted), Letters).

% The ranking and the choice of one question are asked for one after the
% other with the same arguments: the last scoring is kept, so the question
% is read once. Only an identical question finds it.
:- dynamic(aps_last_scored_t/3).
aps_scored_once(Passages, Stem, Options, Earlier, Kind, Scored) :-
    Key = k(Passages, Stem, Options, Earlier),
    (   aps_last_scored_t(K, Kind0, Scored0), K == Key -> Kind = Kind0, Scored = Scored0
    ;   aps_scored(Passages, Stem, Options, Earlier, Kind, Scored),
        retractall(aps_last_scored_t(_, _, _)), assertz(aps_last_scored_t(Key, Kind, Scored))
    ).

aps_scored_read(Passages, Stem, Options, Earlier, Reading, Kind, Scored) :-
    aps_scored_once(Passages, Stem, Options, Earlier, Kind0, Scored0),
    aps_reading_words(Reading, RW),
    (   RW == []
    ->  Kind = Kind0, Scored = Scored0
    ;   Kind = read(Kind0),
        aps_counts(Passages, Counts),
        findall(S-L, ( aeterna_member(S0-L, Scored0), aeterna_member(L-T, Options),
                       aps_lower_tokens(T, OT0), aps_content(OT0, OT),
                       aps_match_sum(OT, [RW], Counts, M),
                       aeterna_length(OT, N), ( N > 0 -> Bonus is M / sqrt(N) ; Bonus = 0 ),
                       aps_read_weight(Kind0, W), S is S0 + W * Bonus ), Scored)
    ).

% How much Intellectus's answer counts beside each kind of rule: most where
% the rules only match words, little where the dictionary or Part A decides.
aps_read_weight(overlap, 1.0) :- !.
aps_read_weight(helps(_), 0.3) :- !.
aps_read_weight(support(_), 0.3) :- !.
aps_read_weight(_, 0.0).

% The words of a reading, without its frame; none when it says the passage
% does not say.
aps_reading_words(Reading, []) :- ( Reading == none ; Reading == '' ), !.
aps_reading_words(Reading, []) :- sub_atom(Reading, _, _, _, 'does not say'), !.
aps_reading_words(Reading, RW) :-
    aps_lower_tokens(Reading, T0), aps_drop_frame(T0, T1), aps_content(T1, RW).
aps_drop_frame(T0, T) :- ( aps_sublist_rest([the, passage, says], T0, T) -> true ; T = T0 ).
aps_sublist_rest(Sub, L, Rest) :- aeterna_append(_, T, L), aeterna_append(Sub, Rest, T), !.

% aeterna_passage_option_window(+Passages, +Stem, +OptionText, -Window,
% -Question): where the passage comes closest to one option (its words and
% the question's, about 50 words), for Intellectus to read with the
% question: if it can answer there, in words the option shares, the
% passage bears the option out.
aeterna_passage_option_window(Passages, Stem, Option, Window, Question) :-
    aps_lower_tokens(Stem, SRaw),
    aps_scope(Passages, SRaw, Chosen),
    aps_paragraph_numbers(SRaw, Ns),
    findall(R, ( aeterna_member(_-Ps, Chosen), aeterna_member(N-Text, Ps),
                 ( Ns == [] -> N > 0 ; aeterna_memberchk(N, Ns) ),
                 aps_raw_sentences(Text, Rs), aeterna_member(R, Rs) ), Raw0),
    ( Raw0 == [] -> findall(R, ( aeterna_member(_-Ps, Chosen), aeterna_member(_-Tx, Ps),
                                 aps_raw_sentences(Tx, Rs), aeterna_member(R, Rs) ), Raw) ; Raw = Raw0 ),
    aps_question(Stem, Question),
    aps_lower_tokens(Question, QT), aps_content(QT, QC),
    aps_lower_tokens(Option, OT), aps_content(OT, OC),
    aps_counts(Passages, Counts),
    aps_number_sentences(Raw, 1, Numbered),
    findall(Neg-I, ( aeterna_member(I-R, Numbered), aps_lower_tokens(R, RT), aps_content(RT, RC),
                     aps_match_sum(OC, [RC], Counts, A), aps_match_sum(QC, [RC], Counts, B),
                     Neg is -(A + 0.5 * B) ), Keyed),
    keysort(Keyed, [_-Best|_]),
    aps_grow(Numbered, Best, Best, 50, Window).

% aeterna_passage_rank_readings(+Passages, +Stem, +Options, +Earlier,
% +Readings, -Letters): as aeterna_passage_rank, with Readings = [Letter-
% Reading, ...], Intellectus's reading at each option's window.
aeterna_passage_rank_readings(Passages, Stem, Options, Earlier, Readings, Letters) :-
    aps_scored_readings(Passages, Stem, Options, Earlier, Readings, _, Scored),
    aps_number_each(Scored, 0, Keyed), keysort(Keyed, Sorted),
    findall(L, aeterna_member(_-L, Sorted), Letters).
aeterna_passage_choose_readings(Passages, Stem, Options, Earlier, Readings, Letter, Why) :-
    aps_scored_readings(Passages, Stem, Options, Earlier, Readings, Kind, Scored),
    aps_best(Scored, Letter, Best, Second),
    ( Best > Second -> Why = Kind-Best ; Why = guess(Kind)-Best ).

aps_scored_readings(Passages, Stem, Options, Earlier, Readings, read_each(Kind0), Scored) :-
    aps_scored_once(Passages, Stem, Options, Earlier, Kind0, Scored0),
    aps_counts(Passages, Counts),
    aps_read_weight(Kind0, W),
    findall(S-L, ( aeterna_member(S0-L, Scored0), aeterna_member(L-T, Options),
                   ( aeterna_memberchk(L-Rd, Readings) -> true ; Rd = none ),
                   aps_reading_words(Rd, RW),
                   aps_lower_tokens(T, OT0), aps_content(OT0, OT),
                   (   RW == [] -> Bonus = 0
                   ;   aps_match_sum(OT, [RW], Counts, M), aeterna_length(OT, N),
                       ( N > 0 -> Bonus is M / sqrt(N) ; Bonus = 0 )
                   ),
                   S is S0 + W * Bonus ), Scored).

% aps_msort(+List, -Sorted): sorted, duplicates kept (ISO keysort, so both
% Prologs agree).
aps_msort(L, S) :- aps_keyed(L, K), keysort(K, KS), aps_keyed(S, KS).
aps_keyed([], []).
aps_keyed([X|Xs], [X-x|Ks]) :- aps_keyed(Xs, Ks).
