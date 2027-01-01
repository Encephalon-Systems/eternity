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

aps_number_each([], _, []).
aps_number_each([S-L|R], I, [K-L|R2]) :- Neg is -S, K = Neg-I, I1 is I + 1, aps_number_each(R, I1, R2).

aps_scored(Passages, Stem, Options, Earlier, Kind, Scored) :-
    aps_lower_tokens(Stem, SRaw),
    aps_scope(Passages, SRaw, Chosen),
    aps_region(Chosen, SRaw, Region),
    aps_counts(Passages, Counts),
    (   aps_story_kind(Stem, Options, Chosen, Kind0) -> Kind = Kind0
    ;   Earlier == none, aps_theme_question(SRaw) -> aps_ending(Chosen, End), Kind = theme(End)
    ;   aps_kind(SRaw, Stem, Earlier, Kind)
    ),
    aps_content(SRaw, SC),
    findall(S-L,
            ( aeterna_member(L-T0, Options),
              aps_option_text(T0, Chosen, T),
              aps_score(Kind, T, SC, Region, Counts, S0),
              aps_length_fair(T0, T, S0, S1),
              aps_story_bonus(Kind, Chosen, Stem, SRaw, T0, S1, S) ),
            Scored).

% What happens in the story, judged against the option's claim
% (aeterna_story.pl): events of the same doer bearing it out add, events
% saying the opposite take away. For questions read by word overlap only.
aps_story_bonus(Kind, Chosen, Stem, SRaw, T, S0, S) :-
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
aps_story_bonus(_, _, _, _, _, S, S).
aps_story_weight(2.0).

% A narrative: at least three in ten of its events with a known doer are
% done by its characters or its narrator. An article's doers are things ("elephants", "the
% bridge"), and what it says is better read by its words.
aps_narrative(story(Chars, Events)) :-
    findall(D, ( aeterna_member(ev(_, D, _, _, _), Events), D \== none ), Ds),
    aeterna_length(Ds, N), N > 0,
    findall(x, ( aeterna_member(D, Ds), ( D == narrator ; aeterna_memberchk(D-_, Chars) ) ), Ks),
    aeterna_length(Ks, K), K * 10 >= N * 3.

% A passage's story, read once.
:- dynamic(aps_story_t/2).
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
aps_kind(_, _, Earlier, support(EW)) :-
    Earlier \== none, !,
    aps_lower_tokens(Earlier, E0), aps_content(E0, EW).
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

% ------------------------------------------------------------ story elements
%
% "Determine whether each detail best describes the conflict, the setting,
% or the resolution": the options are the names of a story's parts, and the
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
                                              failed, behind, wrong, missing])
    ).

% ------------------------------------------------------------ themes
%
% "What is the main lesson", "which best states a theme": a theme is said
% in general words the story rarely uses; it shows it in what happens,
% above all in how the trouble ends. So an option counts through the
% meaning of its words (their definitions, at a lower weight) as well as
% the words themselves, and the story's last quarter counts again.

aps_theme_question(T) :- aeterna_member(W, T), aeterna_memberchk(W, [theme, lesson, moral, message]), !.

aps_ending(Chosen, End) :-
    aps_last_paragraph(Chosen, Last),
    From is Last - Last // 4,
    findall(S, ( aeterna_member(_-Ps, Chosen), aeterna_member(N-Tx, Ps), N >= From,
                 aps_sentences(Tx, Ss), aeterna_member(S, Ss) ), End).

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
aps_score(theme(End), T, SC, Region, Counts, S) :- !,
    aps_lower_tokens(T, OW0), aps_content(OW0, OW),
    aps_overlap(OW, SC, Region, Counts, A),
    aps_overlap(OW, [], End, Counts, B),
    aps_meaning_words(OW, MW),
    (   MW == [] -> C = 0
    ;   aps_flatten(Region, All), aps_match_sum(MW, [All], Counts, M), aeterna_length(MW, K), C is M / sqrt(K)
    ),
    S is A + 0.5 * B + 0.5 * C.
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
aps_score(overlap, T, SC, Region, Counts, S) :-
    aps_lower_tokens(T, OW0), aps_content(OW0, OW),
    aps_overlap(OW, SC, Region, Counts, S).

% aps_overlap(+OptionWords, +StemWords, +Region, +Counts, -Score): how well
% the region bears the option out: the option's words found there, rare
% words counting more, the best single sentence counting again with the
% question's own words, over the square root of the option's length (so a
% long option is not right for being long).
aps_overlap([], _, _, _, 0) :- !.
aps_overlap(OW, SC, Region, Counts, S) :-
    aps_flatten(Region, All),
    aps_match_sum(OW, [All], Counts, Cover),
    findall(X, ( aeterna_member(Sent, Region),
                 aps_match_sum(OW, [Sent], Counts, A), A > 0,
                 aps_match_sum(SC, [Sent], Counts, B),
                 X is A + 0.5 * B ), Xs),
    aps_max([0|Xs], Best),
    aeterna_length(OW, N),
    S is (Cover + Best) / sqrt(N).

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
    ;   aps_base(W, WB), aeterna_member(X, Sent), X \== W, aps_ancestors(X, As), aeterna_memberchk(WB, As)
    ->  aps_ic(N, Counts, I), S1 is S0 + 0.5 * I
    ;   S1 = S0
    ),
    aps_weights(Ws, SN, Sent, Counts, S1, S).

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
    findall(X, ( aeterna_member(O, OW), aps_base(O, OB), aps_rel1(B, OB, O, Syn, Def, X) ), Xs),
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

aps_synonym(W, Y) :- aps_base(W, B), aps_load_synonyms, aps_syn_t(B, Y).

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
aps_base(W, W) :- aeterna_entry(W, _), !.
aps_base(W, B) :-
    aps_inflection(Suf, Add), atom_concat(Stem, Suf, W), atom_length(Stem, L), L >= 2,
    atom_concat(Stem, Add, B), aeterna_entry(B, _), !.
aps_base(W, B) :-
    aeterna_member(Suf, [ed, ing, er, est]), atom_concat(Stem, Suf, W),
    atom_codes(Stem, Cs), aeterna_append(S1, [C, C], Cs), aeterna_append(S1, [C], BC),
    atom_codes(B, BC), aeterna_entry(B, _), !.
aps_base(W, W).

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
aps_content([], []).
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

aps_norm(W, N) :- ag_norm(W, N).
aps_norms([], []).
aps_norms([W|Ws], [N|Ns]) :- aps_norm(W, N), aps_norms(Ws, Ns).

% A sentence is its content words; sentences end at . ! or ? and a space.
aps_sentences(Text, Ss) :-
    atom_codes(Text, Cs), aps_split_sentences(Cs, Parts),
    findall(W, ( aeterna_member(P, Parts), atom_codes(A, P), aps_lower_tokens(A, T), aps_content(T, W), W \== [] ), Ss).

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
    msort(All, Sorted), aps_runs(Sorted, Counts).

aps_runs([], []).
aps_runs([X|Xs], [X-N|R]) :- aps_take(X, Xs, 1, N, Rest), aps_runs(Rest, R).
aps_take(X, [X|Xs], N0, N, R) :- !, N1 is N0 + 1, aps_take(X, Xs, N1, N, R).
aps_take(_, R, N, N, R).

% The weight of a word: log(1 + 1/count); a word the passages lack, as if
% it were there once.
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

aps_scored_read(Passages, Stem, Options, Earlier, Reading, Kind, Scored) :-
    aps_scored(Passages, Stem, Options, Earlier, Kind0, Scored0),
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
    aps_scored(Passages, Stem, Options, Earlier, Kind0, Scored0),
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
