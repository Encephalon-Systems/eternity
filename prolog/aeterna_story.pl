% aeterna_story.pl: reading a story into what happens in it, and judging a
% claim against that.
%
%   "She wouldn't move."      ev(she -> Nora, move, [], neg)
%   "Mom hugged Sam."         ev(mom, hug, [sam], pos)
%   "I wasn't worried."       ev(narrator, be, [worried], neg)
%
% aeterna_story_read(+Paragraphs, -Story): Paragraphs [N-Text, ...] (one
%   passage); Story = story(Characters, Events), Characters [Name-Gender],
%   Events [ev(N, Doer, Verb, Things, Polarity), ...] in the text's order.
% aeterna_story_claims(+Story, +Focus, +Text, -Claims): an option ("He is
%   sure Sam can win.") read the same way; he/she is Focus, the character
%   the question asks about.
% aeterna_story_events(+Chars, +Paragraphs, -Events): the same, with the
%   characters given (for a detail quoted from the story).
% aeterna_story_judge(+Story, +Paragraphs, +Claims, -Score, -Why): how well
%   the events in Paragraphs (a list of numbers, or all) bear the claims
%   out: a claim is borne out by an event of the same doer whose verb and
%   things are the claim's or related to them (the same base, a synonym, a
%   kind of it); an event saying the opposite (one negated, one not) counts
%   against it. Why lists the events that decided.
%
% Nothing here names a story, a character or a topic: names are found by
% their capitals and the lexicon's tags, genders by the pronouns that follow
% a name, verbs by the lexicon's tags and the irregular forms of Lexicon
% Grammaticae (aeterna_verb_forms.pl). Only grammar words are listed.
%
% Requires unicode.pl, aeterna_data.pl, aeterna.pl, aeterna_ext.pl,
% aeterna_definitions.pl, aeterna_verb_forms.pl and aeterna_passages.pl
% (its dictionary walks). Portable ISO Prolog.

% ------------------------------------------------------------ tokens
%
% A token is w(Word, Cap, InQuote) or p(Punct). Word is lower case; Cap is
% yes when it was written with a capital; InQuote is yes inside "...".

ast_tokens(Text, Toks) :-
    atom_codes(Text, Cs0), aeterna_curly(Cs0, Cs),
    ast_scan(Cs, no, Toks).

ast_scan([], _, []) :- !.
ast_scan([34|R], Q, [p(quote)|Ts]) :- !, ( Q == yes -> Q1 = no ; Q1 = yes ), ast_scan(R, Q1, Ts).
ast_scan([C|R], Q, [p(P)|Ts]) :- ast_punct(C, P), !, ast_scan(R, Q, Ts).
ast_scan([C|R], Q, Ts) :-
    ast_word_code(C), !,
    ast_word([C|R], Wc, Rest),
    ( C >= 0'A, C =< 0'Z -> Cap = yes ; Cap = no ),
    ast_lower(Wc, Lc),
    (   aeterna_append(Stem, [39, 0's], Lc), Stem = [_, _|_], \+ ast_keeps_s(Stem)
    ->  atom_codes(W, Stem), Ts = [w(W, Cap, Q), w('\'s', no, Q)|Ts1]
    ;   atom_codes(W, Lc), Ts = [w(W, Cap, Q)|Ts1]
    ),
    ast_scan(Rest, Q, Ts1).
ast_scan([_|R], Q, Ts) :- ast_scan(R, Q, Ts).

% "he's", "it's", "that's", "let's": the 's is not a possessive.
ast_keeps_s(Stem) :- atom_codes(A, Stem), aeterna_memberchk(A, [he, she, it, that, there, here, what, who, let, where, how]).

ast_punct(0'., stop). ast_punct(0'!, stop). ast_punct(0'?, stop).
ast_punct(44, comma). ast_punct(59, comma). ast_punct(0':, comma).

ast_word_code(C) :- ( C >= 0'a, C =< 0'z ; C >= 0'A, C =< 0'Z ; C >= 0'0, C =< 0'9 ; C > 127 ), !.

ast_word([C|R], [C|W], Rest) :- ast_word_code(C), !, ast_word(R, W, Rest).
ast_word([39, C|R], [39, C|W], Rest) :- ast_word_code(C), !, ast_word(R, W, Rest).
ast_word([0'-, C|R], [0'-, C|W], Rest) :- ast_word_code(C), !, ast_word(R, W, Rest).
ast_word(R, [], R).

ast_lower([], []).
ast_lower([C|R], [L|R2]) :- ( C >= 0'A, C =< 0'Z -> L is C + 32 ; L = C ), ast_lower(R, R2).

% Sentences: token lists ending at a stop (a stop inside a quote ends the
% sentence too; the quote state is kept on each word).
ast_sentences([], []) :- !.
ast_sentences(Ts, [S|Ss]) :-
    ( aeterna_append(S0, [p(stop)|Rest], Ts) -> S = S0 ; S = Ts, Rest = [] ),
    ast_sentences(Rest, Ss).

% ------------------------------------------------------------ words

ast_tags(W, Tags) :- ( aeterna_word(W, _, Tags) -> true ; Tags = [] ).

ast_pronoun(W, G) :- aeterna_memberchk(W-G, [he-m, him-m, his-m, himself-m, she-f, her-f, hers-f, herself-f,
                                             they-p, them-p, their-p, it-n, its-n]).
ast_first_person(W) :- aeterna_memberchk(W, [i, me, my, mine, myself]).
ast_first_plural(W) :- aeterna_memberchk(W, [we, us, our, ours]).
ast_second_person(W) :- aeterna_memberchk(W, [you, your, yours]).

ast_negator(W) :- aeterna_memberchk(W, [not, never, no, nobody, nothing, nowhere, neither, nor]), !.
ast_negator(W) :- sub_atom(W, _, 3, 0, 'n\'t'), !.

ast_auxiliary(W) :- aeterna_memberchk(W, [would, could, should, will, shall, can, may, might, must, do, does, did,
                                          have, has, had, am, is, are, was, were, be, been, being, 'won\'t',
                                          'can\'t', 'don\'t', 'didn\'t', 'doesn\'t', 'wouldn\'t', 'couldn\'t',
                                          'shouldn\'t', 'isn\'t', 'aren\'t', 'wasn\'t', 'weren\'t', 'hadn\'t',
                                          'hasn\'t', 'haven\'t', 'i\'m', 'i\'ll', 'i\'d', 'i\'ve', 'he\'s',
                                          'she\'s', 'it\'s', 'we\'re', 'they\'re', 'you\'re', 'he\'d', 'she\'d',
                                          'we\'ll', 'they\'ll', 'you\'ll', 'going', to]), !.

ast_be(W) :- aeterna_memberchk(W, [am, is, are, was, were, be, been, being, 'isn\'t', 'aren\'t', 'wasn\'t',
                                   'weren\'t', 'i\'m', 'he\'s', 'she\'s', 'it\'s', 'we\'re', 'they\'re',
                                   'you\'re', seemed, seems, looked, felt, feel, feels, became, become]), !.

% A contraction's subject: "I'm" is "I", "he'd" is "he".
ast_contraction_subject(W, S) :-
    atom_codes(W, Cs), aeterna_append(Sc, [39|_], Cs), Sc \== [], atom_codes(S, Sc),
    ( ast_pronoun(S, _) ; ast_first_person(S) ; ast_first_plural(S) ; ast_second_person(S) ), !.

ast_conjunction(W) :- aeterna_memberchk(W, [and, but, so, because, when, while, then, until, after, before,
                                            although, though, if, or, as, since, that, who, which]).

ast_verb_tag(W) :- ast_tags(W, Ts), ( aeterna_member(T, Ts), aeterna_memberchk(T, [vb, vp, vd, vs, vg, vn, vz]) ), !.
ast_verb_tag(W) :- aeterna_verb_base(W, _), !.

ast_noun_only(W) :- ast_tags(W, Ts), Ts \== [], \+ ( aeterna_member(T, Ts), aeterna_memberchk(T, [vb, vp, vd, vs, vg, vn, vz]) ).

% The base of a verb form: the irregular table, else the dictionary's
% headword (aps_base), else the word.
ast_verb_base(W, B) :- aeterna_verb_base(W, B0), !, B = B0.
ast_verb_base(W, B) :- aps_base(W, B).

ast_stop(W) :- ag_stop(W), !.
ast_stop('\'s') :- !.
ast_stop(W) :- aeterna_memberchk(W, [very, really, just, too, also, even, still, so, much, more, most, all, some, any,
                                     one, there, here, now, then, again, out, up, down, off, over, back, away]).

% ------------------------------------------------------------ characters
%
% A name: a word written with a capital where a capital is not owed (not the
% first word of a sentence or a quote), or a first word the lexicon tags as
% a proper noun; not a pronoun, nor a word of grammar.

ast_characters(Sentences, Chars) :-
    findall(N, ( aeterna_member(S, Sentences), ast_names_in(S, Ns), aeterna_member(N, Ns) ), All),
    % (a word counts as a name when seen with a capital at least twice)
    aps_msort(All, Sorted), aps_runs(Sorted, Runs),
    findall(W, ( aeterna_member(S, Sentences), aeterna_member(w(W, no, _), S) ), Low0),
    aps_msort(Low0, LowS), aps_runs(LowS, Low),
    findall(N, ( aeterna_member(N-K, Runs), K >= 2,
                 ( aeterna_memberchk(N-KL, Low) -> KL < K ; true ) ), Names),
    findall(N-G, ( aeterna_member(N, Names), ast_gender(N, Names, Sentences, G) ), Chars).

ast_names_in(S, Ns) :- ast_names_in(S, yes, Ns).
ast_names_in([], _, []).
ast_names_in([T|Ts], First, Ns) :-
    (   T = w(W, yes, _), ast_name_word(W, First) -> Ns = [W|Ns1] ; Ns = Ns1 ),
    ( T = p(quote) -> F1 = yes ; T = p(comma) -> F1 = First ; F1 = no ),
    ast_names_in(Ts, F1, Ns1).

ast_name_word(W, First) :-
    \+ ast_pronoun(W, _), \+ ast_first_person(W), \+ ast_first_plural(W), \+ ast_second_person(W),
    \+ ag_stop(W), \+ ast_auxiliary(W), \+ ast_conjunction(W), atom_length(W, L), L >= 2,
    \+ sub_atom(W, _, _, _, '-'), \+ sub_atom(W, _, _, _, ''''),
    ast_tags(W, Tags),
    (   aeterna_memberchk(pn, Tags) ; Tags == []
    ;   First == no, \+ aeterna_memberchk(det, Tags), \+ aeterna_memberchk(adv, Tags), \+ aeterna_memberchk(prep, Tags)
    ), !.

% A name's gender: the pronoun (he or she) that most often comes first in
% the sentence after one where the name is the doer; u when none does.
ast_gender(N, Names, Sentences, G) :-
    findall(X, ( aeterna_append(_, [S|More], Sentences), ast_mentions(S, N), \+ ast_names_other(S, N, Names),
                 (   aeterna_append(_, [w(N, yes, _)|After], S), ast_first_pronoun(After, X)
                 ;   More = [Next|_], \+ ast_names_other(Next, N, Names), ast_first_pronoun(Next, X)
                 ) ), Xs),
    ast_count(m, Xs, M), ast_count(f, Xs, F),
    ( M > F -> G = m ; F > M -> G = f ; G = u ).

ast_mentions(S, N) :- aeterna_member(w(N, yes, _), S), !.
% Another of the story's names (a capital alone may only open a quote).
ast_names_other(S, N, Names) :- aeterna_member(w(M, yes, _), S), M \== N, aeterna_memberchk(M, Names), !.
ast_first_pronoun(S, G) :- aeterna_member(w(W, _, _), S), aeterna_memberchk(W-G0, [he-m, she-f]), !, G = G0.
ast_count(X, L, N) :- findall(x, aeterna_member(X, L), Xs), aeterna_length(Xs, N).

% ------------------------------------------------------------ events

aeterna_story_read(Paragraphs, story(Chars, Events)) :-
    findall(N-Ss, ( aeterna_member(N-Text, Paragraphs), ast_tokens(Text, Ts), ast_sentences(Ts, Ss) ), PSs0),
    findall(S, ( aeterna_member(_-Ss, PSs0), aeterna_member(S, Ss) ), AllS),
    ast_characters(AllS, Chars),
    findall(N-Ss, ( aeterna_member(N-Ss, PSs0), N > 0 ), PSs),
    ast_events(PSs, Chars, none, [], Events0),
    ast_resolve_it(Events0, Chars, none, Events).

% "She walked to the bridge. She wouldn't cross it.": it is the last thing
% named before it (a word the lexicon calls a noun, not a character), in
% the same paragraph.
ast_resolve_it([], _, _, []).
ast_resolve_it([ev(N, D, V, Th, P)|Es], Chars, Last0, [ev(N, D, V, Th1, P)|Out]) :-
    (   \+ aeterna_memberchk(it, Th) -> Th1 = Th
    ;   Last0 = N-T -> ast_replace(Th, it, T, Th1a), aps_dedup(Th1a, Th1)
    ;   ast_delete_all(Th, it, Th1)
    ),
    (   aeterna_member(X, Th), X \== it, \+ aeterna_memberchk(X-_, Chars), X \== narrator,
        ast_tags(X, Tags), aeterna_memberchk(n, Tags)
    ->  Last = N-X
    ;   Last0 = N-_ -> Last = Last0
    ;   Last = none
    ),
    ast_resolve_it(Es, Chars, Last, Out).
ast_delete_all([], _, []).
ast_delete_all([X|Xs], A, Ys) :- ( X == A -> Ys = Ys1 ; Ys = [X|Ys1] ), ast_delete_all(Xs, A, Ys1).
ast_replace([], _, _, []).
ast_replace([X|Xs], A, B, [Y|Ys]) :- ( X == A -> Y = B ; Y = X ), ast_replace(Xs, A, B, Ys).

% aeterna_story_events(+Chars, +Paragraphs, -Events): Paragraphs read into
% events with characters already known (a detail quoted from the story).
aeterna_story_events(Chars, Paragraphs, Events) :-
    findall(N-Ss, ( aeterna_member(N-Text, Paragraphs), ast_tokens(Text, Ts), ast_sentences(Ts, Ss) ), PSs),
    ast_events(PSs, Chars, none, [], Events0),
    ast_resolve_it(Events0, Chars, none, Events).

% ast_events(+ParaSentences, +Chars, +Speaker, +Recent, -Events): Recent is
% the characters named lately (most recent first), for pronouns; Speaker is
% who speaks in the paragraph's quotes.
ast_events([], _, _, _, []).
ast_events([N-Ss|Rest], Chars, _, Recent, Events) :-
    ast_speaker(Ss, Chars, Recent, Speaker0),
    ast_addressee(Speaker0, Recent, Addressee),
    Speaker = Speaker0/Addressee,
    ast_para(Ss, N, Chars, Speaker, Recent, Recent1, E1),
    ast_events(Rest, Chars, Speaker, Recent1, E2),
    aeterna_append(E1, E2, Events).

ast_para([], _, _, _, R, R, []).
ast_para([S|Ss], N, Chars, Speaker, R0, R, Events) :-
    ast_clauses(S, Cls0),
    ast_idiom_clauses(S, Extra), aeterna_append(Cls0, Extra, Cls),
    ast_sentence_speaker(S, Chars, R0, Speaker, Speaker1),
    ast_clause_events(Cls, N, Chars, Speaker1, none, R0, R1, E1),
    ast_para(Ss, N, Chars, Speaker, R1, R, E2),
    aeterna_append(E1, E2, Events).

% ------------------------------------------------------------ idioms
%
% "The dogs left Sam in the dust": beside the words' own clause, a clause
% of what the idiom means, with the same subject ("The dogs get far ahead
% of Sam"), from aeterna_idioms.pl. Added, never put in place of the words.

ast_idiom_clauses(S, Extra) :-
    (   current_predicate(ai_idiom/2)
    ->  findall(C, ( aeterna_append(Before, [w(V, Cap, Q)|After], S),
                     ai_idiom([First|Rest], Meaning),
                     ast_idiom_verb(V, First),
                     ast_idiom_rest(Rest, After, Slot),
                     ast_clause_tail(Before, Subj),
                     ast_fill(Meaning, Slot, Q, MT),
                     aeterna_append(Subj, MT, C0),
                     C = C0, Cap = Cap ), Extra)
    ;   Extra = []
    ).

ast_idiom_verb(V, V) :- !.
ast_idiom_verb(V, be) :- ast_be(V), !.
ast_idiom_verb(V, B) :- ast_verb_tag(V), ast_verb_base(V, B).

% The idiom's other words, in order; x takes one to three words.
ast_idiom_rest([], _, []) :- !.
ast_idiom_rest([x|Rest], Ts, Slot) :- !,
    aeterna_append(Slot0, More, Ts), Slot0 = [_|_], aeterna_length(Slot0, L), L =< 3,
    \+ ( aeterna_member(T, Slot0), T = p(_) ),
    ast_idiom_rest(Rest, More, Slot1), !,
    ( Slot1 == [] -> Slot = Slot0 ; Slot = Slot0 ).     % the first x's words
ast_idiom_rest([W|Rest], [w(W, _, _)|Ts], Slot) :- ast_idiom_rest(Rest, Ts, Slot).

% The words of the clause before the idiom's verb: its subject.
ast_clause_tail(Before, Subj) :-
    aeterna_reverse(Before, Rev), ast_take_clause(Rev, RS), aeterna_reverse(RS, Subj).
ast_take_clause([], []).
ast_take_clause([T|_], []) :- ( T = p(_) ; T = w(W, _, _), ast_conjunction(W) ), !.
ast_take_clause([T|Ts], [T|R]) :- ast_take_clause(Ts, R).

% The meaning's words as tokens, x the words that filled the idiom's first
% x (a second x in one idiom is the same someone's).
ast_fill([], _, _, []).
ast_fill([x|Ms], Slot, Q, Out) :- !, ast_fill(Ms, Slot, Q, R), aeterna_append(Slot, R, Out).
ast_fill([M|Ms], Slot, Q, [w(M, no, Q)|R]) :- ast_fill(Ms, Slot, Q, R).

% A sentence with quotes and its own verb of saying has its own speaker:
% "Omar said, "I will lose." I told him, "You can win."" The one told
% ("told him", "asked Nora") is the one spoken to.
ast_sentence_speaker(S, Chars, Recent, Para, Speaker) :-
    (   aeterna_member(w(_, _, yes), S),
        ast_speaker([S], Chars, Recent, Sp), Sp \== none
    ->  (   aeterna_append(_, [w(V, _, no), w(O, _, no)|_], S), ast_saying(V),
            ast_doer_word(O, Chars, Recent, A0), A0 \== Sp,
            ( aeterna_memberchk(O, [him, her, them, me, us]) ; aeterna_memberchk(O-_, Chars) )
        ->  A = A0
        ;   ast_addressee(Sp, Recent, A)
        ),
        Speaker = Sp/A
    ;   Speaker = Para
    ).

% The one spoken to: the character named most lately who is not the
% speaker (in a story told by "I", the narrator when the speaker is another).
ast_addressee(Speaker, Recent, A) :- aeterna_member(A, Recent), A \== Speaker, !.
ast_addressee(Speaker, _, narrator) :- Speaker \== none, Speaker \== narrator, !.
ast_addressee(_, _, none).

% The speaker of a paragraph's quotes: the doer of a verb of saying outside
% the quotes ("the man said", "said Nora"), else nobody known.
ast_speaker(Ss, Chars, Recent, Speaker) :-
    aeterna_member(S, Ss), aeterna_append(Pre, [w(V, _, no)|Post], S), ast_saying(V), !,
    (   aeterna_append(_, [w(D, _, no)], Pre), ast_doer_word(D, Chars, Recent, Speaker0) -> Speaker = Speaker0
    ;   Post = [w(D, _, no)|_], ast_doer_word(D, Chars, Recent, Speaker0), \+ ast_pronoun(D, _) -> Speaker = Speaker0
    ;   Post = [w(D, _, no), w(Nn, _, no)|_], aeterna_memberchk(D, [the, a, an, his, her, their, my, our]) -> Speaker = Nn
    ;   aeterna_append(_, [w(D, _, no), w(Nn, _, no)], Pre), aeterna_memberchk(D, [the, a, an]) -> Speaker = Nn
    ;   Speaker = none
    ).
% No verb of saying: the doer of the first clause outside the quotes
% ("The man smiled."), when it is a character or a noun.
ast_speaker(Ss, Chars, Recent, Speaker) :-
    aeterna_member(S, Ss), ast_clauses(S, Cls), aeterna_member(C, Cls), \+ aeterna_member(w(_, _, yes), C),
    ast_clause(C, Chars, none/none, Recent, none, D, _, _, _), D \== none, D \== narrator, D \== we, !,
    Speaker = D.
ast_speaker(_, _, _, none).

ast_saying(V) :- ast_verb_base(V, B), aeterna_memberchk(B, [say, ask, tell, yell, shout, cry, reply, whisper, answer,
                                                          call, declare, command, exclaim, holler, mutter, add]).

% A sentence's clauses: split at commas, quotes and conjunctions, and after
% a state that a clause of its own follows ("He is sure | Sam can win").
ast_clauses(S, Cls) :- ast_split(S, [], Cls0), ast_split_states(Cls0, Cls).

ast_split_states([], []).
ast_split_states([C|Cs], Out) :-
    (   aeterna_append(Pre, [w(A, Ca, Q)|Rest], C), ast_state_word(Pre, A),
        Rest = [_|_], aeterna_member(w(V, _, _), Rest), ast_verb_tag(V), \+ ast_auxiliary(V)
    ->  aeterna_append(Pre, [w(A, Ca, Q)], C1), Out = [C1, Rest|Out1]
    ;   Out = [C|Out1]
    ),
    ast_split_states(Cs, Out1).
ast_split([], [], []) :- !.
ast_split([], Acc, [C]) :- !, aeterna_reverse(Acc, C).
ast_split([T|Ts], Acc, Cls) :-
    (   ( T = p(_) ; T = w(W, _, _), ast_conjunction(W) )
    ->  ( Acc == [] -> Cls = Cls1 ; aeterna_reverse(Acc, C), Cls = [C|Cls1] ),
        ast_split(Ts, [], Cls1)
    ;   ast_split(Ts, [T|Acc], Cls)
    ).

% Each clause gives at most one event: its doer (the name, pronoun or noun
% before its verb; else the last clause's doer, as in "... and hugged
% him"), its verb's base, the content words after it, and whether it is
% negated.
ast_clause_events([], _, _, _, _, R, R, []).
ast_clause_events([C|Cs], N, Chars, Speaker, Last, R0, R, Events) :-
    (   ast_clause(C, Chars, Speaker, R0, Last, Doer, Verb, Things, Pol)
    ->  Events = [ev(N, Doer, Verb, Things, Pol)|E1], Last1 = Doer,
        ( Doer \== none, Doer \== narrator, aeterna_memberchk(Doer-_, Chars) -> R1 = [Doer|R0] ; R1 = R0 )
    ;   Events = E1, Last1 = Last, ast_note_names(C, Chars, R0, R1)
    ),
    ast_clause_events(Cs, N, Chars, Speaker, Last1, R1, R, E1).

ast_note_names(C, Chars, R0, R) :-
    findall(W, ( aeterna_member(w(W, yes, _), C), aeterna_memberchk(W-_, Chars) ), Ws),
    aeterna_reverse(Ws, Rev), aeterna_append(Rev, R0, R).

ast_clause(C, Chars, Speaker, Recent, Last, Doer, Verb, Things, Pol) :-
    ast_find_verb(C, Chars, Pre, V, Post),
    (   ast_contraction_subject(V, S0), ast_doer_word(S0, Chars, Recent, D0) -> ast_speaker_of(D0, C, Speaker, Doer)
    ;   S0 = none, ast_subject(Pre, Chars, Speaker, Recent, D) -> Doer = D
    ;   Pre == [], ast_saying(V), ast_inverted_sayer(Post, Chars, Recent, D) -> Doer = D
    ;   Pre == [], C = [w(_, _, yes)|_], Speaker = _/A, A \== none -> Doer = A      % a command in a quote
    ;   Last \== none -> Doer = Last
    ;   Doer = none
    ),
    ast_polarity(Pre, V, Post, Pol),
    (   ast_be(V)
    ->  Verb = be
    ;   ast_verb_base(V, Verb)
    ),
    findall(W, ( aeterna_member(w(W0, _, _), Post), ( W0 == it -> true ; \+ ast_stop(W0) ), \+ ast_negator(W0), \+ ast_auxiliary(W0),
                 ast_thing(W0, Chars, Speaker, Recent, W) ), Things0),
    aps_dedup(Things0, Things).

% A clause's polarity: neg when it is negated ("not", "never", "wasn't");
% may when a modal says it only might be ("I will lose", "you can win",
% "she should go"): said, hoped or feared, not done. A negated modal
% ("couldn't move") is neg.
ast_polarity(Pre, V, Post, Pol) :-
    (   ( aeterna_member(w(X, _, _), Pre) ; X = V ; Post = [w(X, _, _)|_] ), ast_negator(X) -> Pol = neg
    ;   ( aeterna_member(w(X, _, _), Pre) ; X = V ), ast_modal(X) -> Pol = may
    ;   Pol = pos
    ).
ast_modal(W) :- aeterna_memberchk(W, [will, can, could, might, may, should, must, shall, 'i\'ll', 'you\'ll',
                                      'he\'ll', 'she\'ll', 'we\'ll', 'they\'ll', 'it\'ll']), !.

% The clause's verb: the first word with a verb's tag that is not an
% auxiliary (after a determiner a word is a noun); a clause of "be" (or
% "seem", "feel") with nothing else is a state: "I was not worried".
ast_find_verb(C, Chars, Pre, V, Post) :-
    aeterna_append(Pre, [w(V, Cap, _)|Post], C),
    \+ ast_auxiliary(V), \+ ast_negator(V), ast_verb_tag(V), \+ ast_noun_only(V),
    \+ ast_state_word(Pre, V),
    \+ ( Cap == yes, aeterna_memberchk(V-_, Chars) ),          % a name, not a verb: "Pat let herself in"
    \+ Post = [w(of, _, _)|_],                                  % "cups of tea": a noun
    \+ ( aeterna_append(_, [w(Pr, _, _)], Pre), Pr \== to,        % "at last", "in time": not a verb
         ast_tags(Pr, PT), aeterna_memberchk(prep, PT), \+ aeterna_memberchk(vb, PT), \+ aeterna_memberchk(vd, PT) ),
    \+ ( aeterna_append(_, [w(D, _, _)], Pre), aeterna_memberchk(D, [the, a, an, his, her, my, their, our, your, its]) ),
    !.
ast_find_verb(C, _, Pre, V, Post) :-
    aeterna_append(Pre, [w(V, _, _)|Post], C), ast_be(V), !.

% "said his sister", "declared Omar": the one who says comes after.
ast_inverted_sayer([w(D, _, _)|_], Chars, Recent, S) :- ast_doer_word(D, Chars, Recent, S), \+ ast_pronoun(D, _), !.
ast_inverted_sayer([w(D, _, _), w(N, _, _)|_], _, _, N) :- aeterna_memberchk(D, [the, a, an, his, her, their, my, our]), !.

% "is worried", "was not sure": after a form of be (and a negator or an
% adverb), a word the lexicon calls an adjective says a state, not an act.
ast_state_word(Pre, V) :-
    ast_tags(V, Tags), aeterna_memberchk(adj, Tags),
    aeterna_reverse(Pre, Rev), ast_after_be(Rev).
ast_after_be([w(B, _, _)|_]) :- ast_be(B), !.
ast_after_be([w(X, _, _)|R]) :- ( ast_negator(X) ; ast_tags(X, T), aeterna_memberchk(adv, T) ), !, ast_after_be(R).

ast_subject(Pre, Chars, Speaker, Recent, D) :-
    aeterna_reverse(Pre, Rev0), ast_owner_first(Rev0, Rev), aeterna_member(w(W, _, _), Rev),
    \+ ( sub_atom(W, _, 3, 0, ing), ast_verb_tag(W) ),         % "Not wanting to ...": not a doer
    \+ ast_manner_adverb(W),                                   % "Marty steadily works": not a doer
    ( ast_doer_word(W, Chars, Recent, D0) -> true
    ; ast_contraction_subject(W, S), ast_doer_word(S, Chars, Recent, D0) -> true
    ; \+ ast_stop(W), \+ ast_auxiliary(W), \+ ast_negator(W), W = D0 ), !,
    ast_speaker_of(D0, Pre, Speaker, D).

% An adverb of manner before the verb ("slowly finishes") is the verb's,
% not the doer: a word the lexicon tags an adverb and not a noun, or an -ly
% word it does not know at all.
ast_manner_adverb(W) :-
    atom_length(W, L), L > 4, sub_atom(W, _, 2, 0, ly),
    (   ast_tags(W, T), T \== [] -> aeterna_memberchk(adv, T), \+ aeterna_memberchk(nn, T), \+ aeterna_memberchk(nnp, T)
    ;   true
    ).

% "the king's face flushed": the doer is the face's owner (the words are
% read from the verb backwards, so the owner comes to the front).
ast_owner_first([w(B, C, Q), w('\'s', _, _), w(O, C2, Q2)|R], [w(O, C2, Q2), w(B, C, Q)|R]) :- ast_body_part(B), !.
ast_owner_first([w(B, C, Q), w(P, C2, Q2)|R], [w(P, C2, Q2), w(B, C, Q)|R]) :-
    ast_body_part(B), aeterna_memberchk(P, [his, her, their, my, our, your]), !.
ast_owner_first(R, R).

ast_body_part(W) :- aps_base(W, B), aeterna_memberchk(B, [face, eye, cheek, hand, voice, heart, lip, mouth, head, knee,
                                                          shoulder, stomach, leg, arm, finger, brow, forehead, chin]).

% Inside a quote, "I" is the speaker.
ast_speaker_of(narrator, Pre, Sp/_, D) :- Sp \== none, aeterna_member(w(_, _, yes), Pre), !, D = Sp.
ast_speaker_of(you, Pre, _/Ad, D) :- Ad \== none, aeterna_member(w(_, _, yes), Pre), !, D = Ad.
ast_speaker_of(D, _, _, D).

ast_doer_word(W, Chars, _, W) :- aeterna_memberchk(W-_, Chars), !.
ast_doer_word(W, _, _, narrator) :- ast_first_person(W), !.
ast_doer_word(W, _, _, we) :- ast_first_plural(W), !.
ast_doer_word(his, Chars, Recent, D) :- !, ast_doer_word(he, Chars, Recent, D).
ast_doer_word(her, Chars, Recent, D) :- !, ast_doer_word(she, Chars, Recent, D).
ast_doer_word(my, _, _, narrator) :- !.
ast_doer_word(W, _, _, you) :- ast_second_person(W), !.
ast_doer_word(W, Chars, Recent, D) :-
    ast_pronoun(W, G), aeterna_memberchk(G, [m, f]), !,
    (   aeterna_member(D, Recent), aeterna_memberchk(D-DG, Chars), ( DG == G ; DG == u ) -> true
    ;   D = W
    ).
ast_doer_word(W, _, _, W) :- ast_pronoun(W, _), !.

% A thing in a clause: a character stays one; other words as written.
ast_thing(W, Chars, Speaker, Recent, T) :-
    (   ast_doer_word(W, Chars, Recent, T0), T0 \== W, \+ ast_pronoun(T0, _) -> T1 = T0 ; T1 = W ),
    ( T1 == narrator, Speaker = Sp/_, Sp \== none -> T = Sp ; T1 == you, Speaker = _/Ad, Ad \== none -> T = Ad ; T = T1 ).

% ------------------------------------------------------------ claims

% An option's claims: its clauses read as events, with he/she/they the
% question's Focus and "I" the narrator.
aeterna_story_claims(story(Chars, _), Focus, Text, Claims) :-
    ast_tokens(Text, Ts), ast_sentences(Ts, Ss),
    findall(ev(0, D, V, Th, P),
            ( aeterna_member(S, Ss), ast_clauses(S, Cls), aeterna_member(C, Cls),
              ast_plain_words(C, C1),
              (   ast_fragment(C1, Chars, V, Th, P) -> D0 = fragment
              ;   ast_clause(C1, Chars, none/none, [], none, D0, V, Th, P)
              ),
              ast_focus(D0, Focus, D) ),
            Claims0),
    ast_resolve_it(Claims0, Chars, none, Claims).

% "refuses to cross the bridge" is "does not cross the bridge"; so are
% fails to, forgets to, declines to, neglects to.
ast_plain_words([], []).
ast_plain_words([w(R, C, Q), w(to, _, _)|Ts], [w(not, C, Q)|Out]) :-
    ast_verb_base(R, B), aeterna_memberchk(B, [refuse, fail, forget, decline, neglect]), !,
    ast_plain_words(Ts, Out).
ast_plain_words([T|Ts], [T|Out]) :- ast_plain_words(Ts, Out).

% An option that is a fragment: "by watching a baker", "learning to sail
% with ...", "getting friends to hear her songs". The first word (after
% by, to or for) ends in -ing: it is the verb, and the claim has no doer of
% its own (the question's focus is its doer).
ast_fragment(C0, Chars, V, Th, pos) :-
    ( C0 = [w(X, _, _)|C], aeterna_memberchk(X, [by, to, for]) -> true ; C = C0 ),
    C = [w(W, _, _)|Rest], atom_length(W, L), L > 5, sub_atom(W, _, 3, 0, ing),
    ast_verb_base(W, V0), ( V0 == W -> sub_atom(W, 0, _, 3, V1), ast_verb_base(V1, V) ; V = V0 ),
    findall(T, ( aeterna_member(w(T0, _, _), Rest), \+ ast_stop(T0), \+ ast_negator(T0), \+ ast_auxiliary(T0),
                 ast_thing(T0, Chars, none/none, [], T) ), Th0),
    aps_dedup(Th0, Th).

ast_focus(fragment, Focus, D) :- !, D = Focus.
ast_focus(D0, Focus, D) :- ( Focus \== none, aeterna_memberchk(D0, [he, she, they, him, her]) -> D = Focus ; D = D0 ).

% ------------------------------------------------------------ feelings
%
% What a character feels, from an event: a state ("was worried", "felt
% proud"), a verb of feeling ("worried", "hoped"), or a sign ("frowned",
% "her face flushed", "grinned"). Each gives a family; the families and the
% signs are a small table of common sense, and the dictionary's synonyms
% widen each family's words.

ast_event_feeling(ev(_, _, V, Th, P), F, P) :-
    (   V == be -> aeterna_member(T, Th), ast_feeling_word(T, F)
    ;   aeterna_memberchk(V, [feel, seem, look, become, grow]) -> aeterna_member(T, Th), ast_feeling_word(T, F)
    ;   ast_feeling_verb(V, F)
    ;   ast_sign(V, F)
    ).

% The verbs that name a feeling ("she worried", "he hoped"): a word of a
% family is a feeling as a verb only when it is one of these ("cross" is
% angry as an adjective, not as a verb).
ast_feeling_verb(V, F) :- aeterna_memberchk(V-F, [worry-afraid, fear-afraid, dread-afraid, panic-afraid,
    hope-hopeful, wish-hopeful, love-fond, like-fond, enjoy-fond, adore-fond, care-fond, trust-confident,
    wonder-curious, envy-jealous, regret-sad, mourn-sad, grieve-sad, rejoice-happy, celebrate-happy,
    resent-angry, hate-angry]), !.

ast_feeling_word(W, F) :- ast_root(W, R), ( ast_family(F, Ws), aeterna_memberchk(R, Ws) -> true
                                          ; ast_family(F, Ws), aeterna_member(X, Ws), aps_synonym(R, X) -> true ), !.
ast_feeling_word(W, F) :- ast_family(F, Ws), aeterna_memberchk(W, Ws), !.

ast_family(happy,       [happy, glad, pleased, delighted, joyful, cheerful, excited, thrilled, relieved, grateful, thankful, overjoyed]).
ast_family(sad,         [sad, unhappy, upset, disappointed, discouraged, lonely, miserable, gloomy, heartbroken, sorry]).
ast_family(afraid,      [afraid, scared, frightened, nervous, worried, worry, anxious, fear, terrified, uneasy, concerned]).
ast_family(angry,       [angry, mad, annoyed, furious, frustrated, irritated, cross, grumpy]).
ast_family(ashamed,     [embarrassed, ashamed, shame, humiliated, sheepish]).
ast_family(surprised,   [surprised, amazed, astonished, shocked, startled, stunned]).
ast_family(confident,   [confident, sure, certain, determined, brave, bold, proud, trust]).
ast_family(jealous,     [jealous, envious, envy]).
ast_family(curious,     [curious, wonder, interested, puzzled, confused]).
ast_family(hopeful,     [hope, hopeful, wish, eager, optimistic]).
ast_family(fond,        [love, like, enjoy, adore, fond, care]).

% The signs of a feeling: what a face, a voice or a body does.
ast_sign(V, F) :- aeterna_memberchk(V-F, [smile-happy, grin-happy, laugh-happy, cheer-happy, hug-fond, beam-happy,
    frown-afraid, cry-sad, sob-sad, weep-sad, sigh-sad, tremble-afraid, shiver-afraid, gulp-afraid, gasp-surprised,
    blush-ashamed, flush-ashamed, stomp-angry, slam-angry, scowl-angry, glare-angry, yell-angry, holler-happy,
    shrug-curious, stare-surprised, giggle-happy, kiss-fond, pout-sad, wince-afraid, fidget-afraid]).

% Families that say the opposite of each other.
ast_opposite_feelings(happy, sad). ast_opposite_feelings(confident, afraid). ast_opposite_feelings(happy, angry).
ast_opposite_feelings(hopeful, sad). ast_opposite_feelings(fond, angry).
ast_opposite_feelings(confident, ashamed).
ast_opposite(F, G) :- ( ast_opposite_feelings(F, G) ; ast_opposite_feelings(G, F) ), !.

% A claim of feeling, judged by the doer's feelings in the paragraphs: the
% same family bears it out, an opposite one (or the same family negated)
% counts against it.
ast_feeling_score(ev(_, D, V, Th, P), Events, Paras, S, Why) :-
    ast_event_feeling(ev(0, D, V, Th, P), F, P),
    findall(X-E, ( aeterna_member(E, Events), E = ev(N, ED, _, _, _), ast_in(N, Paras),
                   ast_doer_fits(D, ED, DS), DS >= 0.8,
                   ast_event_feeling(E, G, Q),
                   (   G == F, Q == P -> X = 1
                   ;   G == F -> X = -1
                   ;   ast_opposite(F, G), Q == P -> X = -1
                   ;   fail
                   ) ), Xs),
    Xs = [_|_], !,
    findall(x, aeterna_member(1-_, Xs), Fs), aeterna_length(Fs, NF),
    findall(x, aeterna_member(-1-_, Xs), As), aeterna_length(As, NA),
    % Feelings change in a story: what is borne out once stays borne out,
    % and what goes against it only weakens it.
    S is max(-1, min(1.5, NF - 0.5 * NA)),
    ( aeterna_member(1-E1, Xs) -> true ; aeterna_member(_-E1, Xs) ), Why = feeling(F, E1).

% ------------------------------------------------------------ judging

aeterna_story_judge(story(_, Events), Paras, Claims0, Score, Why) :-
    ast_narrator_claims(Events, Claims0, Claims),
    findall(S-W, ( aeterna_member(C, Claims), ast_claim_score(C, Events, Paras, S, W) ), SWs),
    findall(S, aeterna_member(S-_, SWs), Ss), aps_sum(Ss, Score),
    findall(W, ( aeterna_member(_-W, SWs), W \== none ), Why).

% A claim's score: the best event for it (same doer, related verb and
% things, same polarity) less the best event against it (the same, with
% the opposite polarity).
ast_claim_score(C, Events, Paras, S, Why) :- ast_feeling_score(C, Events, Paras, S, Why), !.
ast_claim_score(ev(_, D, V, Th, P), Events, Paras, S, Why) :-
    ast_claim_evidence(D, V, Th, P, 1, Events, Paras, For1, Against1),
    % The same claim said with the opposite verb: "Omar loses" is "Omar
    % does not win"; what bears out the one bears out the other.
    findall(F2-A2, ( ast_opposite_verb(V, OV), ast_flip(P, OP),
                     ast_claim_evidence(D, OV, Th, OP, 0.8, Events, Paras, F2, A2) ), Opp),
    findall(X, ( ( aeterna_member(X, For1) ; aeterna_member(Fs-_, Opp), aeterna_member(X, Fs) ) ), For),
    findall(X, ( ( aeterna_member(X, Against1) ; aeterna_member(_-As, Opp), aeterna_member(X, As) ) ), Against),
    ast_best(For, F, FE), ast_best(Against, A, AE),
    % A story can do both at different times ("wouldn't cross", then
    % "crossed"): what is borne out once counts a little more than what
    % goes against it.
    S is F - 0.75 * A,
    (   S > 0 -> Why = for(FE)
    ;   S < 0 -> Why = against(AE)
    ;   Why = none
    ).

% The events that bear a claim out (same polarity) and go against it
% (the opposite), each M-Event weighted by W.
ast_claim_evidence(D, V, Th, P, W, Events, Paras, For, Against) :-
    findall(M-E, ( aeterna_member(E, Events), E = ev(N, _, _, _, EP), ast_in(N, Paras),
                   ( EP == may -> P == may ; true ),              % what only might be is no evidence
                   ast_event_match(D, V, Th, E, M0), M0 > 0, M is W * M0 ), Ms),
    findall(M-E, ( aeterna_member(M-E, Ms), E = ev(_, _, _, _, P2), P2 == P ), For),
    findall(M-E, ( aeterna_member(M-E, Ms), E = ev(_, _, _, _, P2), P2 \== P ), Against).

ast_best([], 0, none).
ast_best([M-E|Rest], B, BE) :- ast_best(Rest, B0, E0), ( M > B0 -> B = M, BE = E ; B = B0, BE = E0 ).

ast_flip(pos, neg).
ast_flip(neg, pos).


% Verbs that say the opposite of each other: a small table of common sense.
ast_opposite_verb(V, O) :- ( ast_opposite_verbs(V, O) ; ast_opposite_verbs(O, V) ).
ast_opposite_verbs(win, lose). ast_opposite_verbs(accept, refuse). ast_opposite_verbs(agree, refuse).
ast_opposite_verbs(remember, forget). ast_opposite_verbs(succeed, fail). ast_opposite_verbs(pass, fail).
ast_opposite_verbs(arrive, leave). ast_opposite_verbs(come, go). ast_opposite_verbs(stay, leave).
ast_opposite_verbs(open, close). ast_opposite_verbs(push, pull). ast_opposite_verbs(give, take).
ast_opposite_verbs(buy, sell). ast_opposite_verbs(find, lose). ast_opposite_verbs(start, stop).
ast_opposite_verbs(begin, end). ast_opposite_verbs(love, hate). ast_opposite_verbs(like, dislike).
ast_opposite_verbs(laugh, cry). ast_opposite_verbs(smile, frown). ast_opposite_verbs(help, hinder).
ast_opposite_verbs(praise, blame). ast_opposite_verbs(trust, doubt). ast_opposite_verbs(obey, disobey).
ast_opposite_verbs(include, exclude). ast_opposite_verbs(save, spend). ast_opposite_verbs(rise, fall).
ast_opposite_verbs(sink, float). ast_opposite_verbs(wake, sleep). ast_opposite_verbs(keep, lose).

% In a story told by "I", a character the question names who is seldom a
% doer in the third person is the narrator: "What does paragraph 4 show
% about Nora?" when Nora tells it.
ast_narrator_claims(Events, Claims0, Claims) :-
    findall(x, aeterna_member(ev(_, narrator, _, _, _), Events), Ns), aeterna_length(Ns, NN),
    findall(D-C, ( aeterna_member(C, Claims0), C = ev(_, D, _, _, _) ), _),
    findall(C, ( aeterna_member(C0, Claims0), C0 = ev(N0, D, V, T, P),
                 (   D \== none, D \== narrator,
                     findall(x, aeterna_member(ev(_, D, _, _, _), Events), Ds), aeterna_length(Ds, ND),
                     NN > 10, ND * 4 < NN
                 ->  C = ev(N0, narrator, V, T, P)
                 ;   C = C0
                 ) ), Claims).

% A word's root: without -er, -or, -ing, -ed, -ness, -ly, -ful when the
% dictionary knows what is left ("worker" work, "laboring" labor).
ast_root(W, R) :-
    aeterna_member(Suf, [ing, ers, er, ors, or, ed, ness, ly, ful]), atom_concat(Stem, Suf, W), atom_length(Stem, L), L >= 3,
    ( aeterna_entry(Stem, _) -> R = Stem ; atom_concat(Stem, e, R), aeterna_entry(R, _) ), !.
ast_root(W, R) :- aps_base(W, R).

ast_in(_, all) :- !.
ast_in(N, Ps) :- aeterna_memberchk(N, Ps).

% How well an event matches a claim: the doer must agree (or be unknown on
% one side); then the verb (1 the same base, 0.6 a synonym or a kind of it)
% and the things (their share found among the event's).
ast_event_match(D, V, Th, ev(_, ED, EV, ETh, _), M) :-
    ast_doer_fits(D, ED, DS),
    ast_verb_fits(V, EV, Th, ETh, VS),
    ast_things_fit(Th, ETh, TS),
    (   V == be -> TS > 0, M is DS * (0.2 + TS)      % a state: the things are what it says
    ;   VS > 0, M is DS * (VS + 0.5 * TS)            % an act: the verb must fit
    ).

ast_doer_fits(D, D, 1) :- !.
ast_doer_fits(none, _, 0.3) :- !.
ast_doer_fits(_, none, 0.3) :- !.
ast_doer_fits(D, ED, 0.8) :- aps_synonym(D, ED), !.
ast_doer_fits(_, _, 0).

ast_verb_fits(V, V, _, _, 1) :- V \== be, !.
ast_verb_fits(V, EV, _, _, 0.6) :- V \== be, EV \== be, ( aps_synonym(V, EV) ; aps_synonym(EV, V) ), !.
ast_verb_fits(V, EV, _, _, 0.5) :- V \== be, EV \== be, aps_ancestors(EV, As), aeterna_memberchk(V, As), !.
ast_verb_fits(_, _, _, _, 0).

ast_things_fit([], _, 0) :- !.
ast_things_fit(Th, ETh, S) :-
    findall(X, ( aeterna_member(T, Th), ast_thing_fit(T, ETh, X) ), Xs), aps_sum(Xs, Sum),
    aeterna_length(Th, N), S is Sum / N.

ast_thing_fit(T, ETh, 1) :- aeterna_memberchk(T, ETh), !.
ast_thing_fit(T, ETh, 1) :- aps_norm(T, TN), aeterna_member(E, ETh), aps_norm(E, TN), !.
ast_thing_fit(T, ETh, 0.6) :- aeterna_member(E, ETh), ( aps_synonym(T, E) ; aps_synonym(E, T) ), !.
ast_thing_fit(T, ETh, 0.5) :- aps_base(T, TB), aeterna_member(E, ETh), aps_ancestors(E, As), aeterna_memberchk(TB, As), !.
ast_thing_fit(T, ETh, 0.5) :- ast_root(T, TR), aeterna_member(E, ETh), ast_root(E, ER),
                             ( TR == ER ; aps_synonym(TR, ER) ; aps_synonym(ER, TR) ), !.
ast_thing_fit(_, _, 0).
