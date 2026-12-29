% Aeterna thinks before it answers: it looks up every word of the turn,
% then the words of what it found, reads what it found as facts, chains
% them, and keeps every step, so that "why?" can show its thinking.
%
% Each word is looked up ONCE a turn: the first lookup of a word is kept
% (ath_memo/2), and everything after it (the second words, the facts, the
% chains, the answer) reads the kept lookup. A turn is thought through once
% (ath_turn/2); a new turn clears both, since what the user told it may
% have changed. Nothing loops: a chain never visits a word twice and stops
% after ath_most_links links, and the second words stop at ath_most_second.
%
% aeterna_think(+Input, -Thoughts): Thoughts, in the order thought:
%   looked(Word, Base, Source, Text)        a word of the turn
%   looked(Word, Base, Source, Text, From)  a word of what From's lookup said
%   unknown(Word)                           nothing Aeterna has names it
%   fact(Subject, Relation, Object, From)   read from From's lookup
% Source is told (something the user said), definition, entry or taxonomy.
% Relation is isa ("A whale is a marine mammal": whale isa mammal),
% quality (whale quality marine) or about ("Marine is relating to the
% sea": marine about sea).
%
% aeterna_think_lines(+Input, -Lines): the thoughts, as lines to show.
% aeterna_think_text(+Input, -Text): those lines, one per line; '' when
%   the turn has no word to think about.
% aeterna_think_reply(+Input, -Reply): an answer that thinking worked out,
%   or fails:
%   - "Is an abalone a mollusk?": Yes, with its chain of is-a facts from the
%     definitions. No is never earned this way (absence proves nothing),
%     and a question the taxonomy knows both words of is left to the
%     reasoner (aeterna_reason.pl), which can earn No.
%   - "Where does a whale live?": probably in the place a quality of it is
%     about ("marine": relating to the sea). Inferred, so "probably".
% aeterna_think_brief(+Input, -Text): the facts found, short, for
%   Intellectus to read as its context; fails when there are none.
%
% Requires aeterna.pl, aeterna_data.pl, aeterna_definitions.pl,
% aeterna_concepts.pl, aeterna_ext.pl and aeterna_memory.pl. Portable ISO
% Prolog.

:- dynamic(ath_memo/2).
:- dynamic(ath_turn/2).

% How far it looks: the words of what it found, and the links of a chain.
ath_most_second(12).
ath_most_links(5).
ath_most_lines(24).

% ------------------------------------------------------------- thinking

aeterna_think(Input, Thoughts) :-
    (   ath_turn(Input, T0) -> Thoughts = T0
    ;   retractall(ath_turn(_, _)), retractall(ath_memo(_, _)),
        ath_think(Input, Thoughts),
        assertz(ath_turn(Input, Thoughts))
    ).

ath_think(Input, Thoughts) :-
    ath_content_words(Input, Ws),
    ath_first(Ws, [], Seen, T1),
    ath_most_second(Most),
    ath_second(T1, Seen, Most, T2),
    ath_facts_of(T1, F1), ath_facts_of(T2, F2),
    aeterna_append(T1, T2, T12), aeterna_append(F1, F2, F12),
    ath_dedup(F12, Fs),
    aeterna_append(T12, Fs, Thoughts).

ath_first([], S, S, []).
ath_first([W|Ws], S0, S, Ts) :-
    (   ath_look(W, B, Src, Text)
    ->  (   aeterna_memberchk(B, S0) -> Ts = Ts1, S1 = S0
        ;   Ts = [looked(W, B, Src, Text)|Ts1], S1 = [B|S0]
        )
    ;   Ts = [unknown(W)|Ts1], S1 = S0
    ),
    ath_first(Ws, S1, S, Ts1).

% The words of each lookup, looked up in the dictionary in their turn: of
% an entry, only the sense the turn means ("live" asked as a verb: "have
% one's home in a place", not "broadcast at the time").
ath_second(T1, Seen, Most, T2) :-
    findall(W2-B, ( aeterna_member(looked(W, B, Src, Text), T1),
                    ath_meant_words(W, Src, Text, Ws), aeterna_member(W2, Ws) ), Pairs),
    ath_second_(Pairs, Seen, Most, T2).
ath_second_([], _, _, []).
ath_second_(_, _, 0, []) :- !.
ath_second_([W-From|Ps], Seen, N, Ts) :-
    (   \+ aeterna_memberchk(W, Seen), ath_look_dictionary(W, B, Src, Text), \+ aeterna_memberchk(B, Seen)
    ->  Ts = [looked(W, B, Src, Text, From)|Ts1], N1 is N - 1, Seen1 = [W, B|Seen]
    ;   Ts = Ts1, N1 = N, Seen1 = [W|Seen]
    ),
    ath_second_(Ps, Seen1, N1, Ts1).

ath_meant_words(W, entry, Text, Ws) :- !,
    ath_lines(Text, [First|_]), ath_words(First, Fw),
    (   ath_wanted_sense(W, Want), ath_sense_words(Fw, Want, Sw), Sw \= [] -> true ; Sw = Fw ),
    ath_content(Sw, Ws0), ath_dedup(Ws0, Ws).
ath_meant_words(_, _, Text, Ws) :- ath_content_words(Text, Ws).

% The sense a word of the turn is read in, by its first part of speech.
ath_wanted_sense(W, Want) :-
    aeterna_word(W, P, _),
    (   aeterna_memberchk(P, [vb, vp, vs, vd, ving]) -> Want = verb
    ;   aeterna_memberchk(P, [n, npl]) -> Want = noun
    ;   P == adj -> Want = adj
    ;   P == adv, Want = adv
    ), !.

% The words of an entry's senses of one part of speech: "(verb) remain
% alive; have one's home in a place" in "live — (adj) ...; (verb) ...".
ath_sense_words([], _, []).
ath_sense_words([M|Ws], Want, Out) :-
    ath_sense_mark(M), !,
    ath_until_mark(Ws, Sense, Rest),
    ath_sense_words(Rest, Want, Out1),
    ( M == Want -> aeterna_append(Sense, Out1, Out) ; Out = Out1 ).
ath_sense_words([_|Ws], Want, Out) :- ath_sense_words(Ws, Want, Out).
ath_until_mark([], [], []).
ath_until_mark([W|Ws], [], [W|Ws]) :- ath_sense_mark(W), !.
ath_until_mark([W|Ws], [W|S], R) :- ath_until_mark(Ws, S, R).
ath_sense_mark(M) :- aeterna_memberchk(M, [noun, verb, adj, adv]).

% ------------------------------------------------------------- looking up

% Everything Aeterna has on one word, looked up once a turn and kept:
% rec(Told, Definition, Entry, Parents), each none when there is nothing.
ath_record(B, R) :-
    (   ath_memo(B, R0) -> R = R0
    ;   ath_gather(B, R), assertz(ath_memo(B, R))
    ).
ath_gather(B, rec(Told, Def, Entry, Parents)) :-
    ( ath_told(B, T) -> Told = T ; Told = none ),
    ( aeterna_definition(B, [D|_]) -> Def = D ; Def = none ),
    ( aeterna_entry(B, E) -> Entry = E ; Entry = none ),
    ( ath_taxonomy_parents(B, Ps), Ps = [_|_] -> Parents = Ps ; Parents = none ).

ath_source(B, Src, Text) :-
    ath_record(B, rec(Told, Def, Entry, Parents)),
    (   Src = told, Told \== none, Text = Told
    ;   Src = definition, Def \== none, Text = Def
    ;   Src = entry, Entry \== none, Text = Entry
    ;   Src = taxonomy, Parents \== none,
        aeterna_join_commas(Parents, L), atomic_list_concat_(['a kind of ', L], Text)
    ).

% The first form of Word that something names, and what names it: what
% the user said first, then the dictionary, then the taxonomy.
ath_look(W, B, Src, Text) :-
    ath_forms(W, Bs), aeterna_member(B, Bs), ath_source(B, Src, Text), !.
ath_look_dictionary(W, B, Src, Text) :-
    ath_forms(W, Bs), aeterna_member(B, Bs),
    aeterna_member(Src, [definition, entry]), ath_source(B, Src, Text), !.

ath_taxonomy_parents(B, Ps) :-
    aeterna_neighbours(B, Es), findall(P, aeterna_member(isa-P, Es), Ps).

% Something the user told it about B: a fact kept about it, or a line of
% a text it was given that names it.
ath_told(B, Said) :-
    atomic_list_concat_(['topic:', B], T),
    aeterna_memory_fact(S, _, _, Said), ( S == B ; S == T ), !.
ath_told(B, Said) :-
    aeterna_memory_fact(_, line, _, Said),
    aeterna_words(Said, Ws), aeterna_memberchk(B, Ws), !.

aeterna_join_commas([W], W) :- !.
aeterna_join_commas([W|Ws], J) :- aeterna_join_commas(Ws, R), atomic_list_concat_([W, ', ', R], J).

% The forms a word may be looked up as: itself, then its base ("moved":
% move, "saw": see, "whales": whale). A word whose first reading is a verb
% form tries its base first, so "saw" is seeing before it is a tool.
ath_forms(W, Forms) :-
    findall(B, ath_base(W, B), Bs0), ath_dedup(Bs0, Bs),
    (   aeterna_word(W, P, _), aeterna_memberchk(P, [vd, vs, ving])
    ->  aeterna_append(Bs, [W], F0)
    ;   F0 = [W|Bs]
    ),
    ath_dedup(F0, Forms).

ath_base(W, B) :- amem_irregular(B, W, _).
ath_base(W, B) :- amem_irregular(B, _, W).
% "wading", "making", "used": a stem ending in one vowel and one consonant
% takes its e back first (wade, not wad).
ath_base(W, B) :-
    atom_codes(W, Cs),
    aeterna_member(Suffix, [ing, ed]), atom_codes(Suffix, Sc), aeterna_append(Stem, Sc, Cs),
    aeterna_append(_, [X, V, C], Stem), ath_vowel(V), \+ ath_vowel(X), \+ ath_vowel(C),
    \+ aeterna_memberchk(C, [0'w, 0'x, 0'y]),
    aeterna_append(Stem, [0'e], Bc), atom_codes(B, Bc).
ath_base(W, B) :-
    atom_codes(W, Cs),
    ath_suffix(Suffix, Add),
    atom_codes(Suffix, Sc), aeterna_append(Stem, Sc, Cs),
    aeterna_length(Stem, N), N >= 2,
    aeterna_append(Stem, Add, Bc), atom_codes(B, Bc).
ath_base(W, B) :-      % "stopped", "running": a doubled consonant
    atom_codes(W, Cs),
    aeterna_member(Suffix, [ed, ing]), atom_codes(Suffix, Sc),
    aeterna_append(Stem, Sc, Cs), aeterna_append(Front, [C, C], Stem),
    \+ aeterna_memberchk(C, [0'a, 0'e, 0'i, 0'o, 0'u, 0'l, 0's]),
    aeterna_append(Front, [C], Bc), atom_codes(B, Bc).

ath_vowel(C) :- aeterna_memberchk(C, [0'a, 0'e, 0'i, 0'o, 0'u]).

ath_suffix(ies, [0'y]).  ath_suffix(s, []).  ath_suffix(es, []).
ath_suffix(ied, [0'y]).  ath_suffix(ed, []).  ath_suffix(ed, [0'e]). ath_suffix(d, []).
ath_suffix(ing, []).     ath_suffix(ing, [0'e]).
ath_suffix(ly, []).

ath_dedup([], []).
ath_dedup([X|Xs], [X|Ys]) :- ath_drop(Xs, X, Xs1), ath_dedup(Xs1, Ys).
ath_drop([], _, []).
ath_drop([Y|Ys], X, Zs) :- ( Y == X -> Zs = Zs1 ; Zs = [Y|Zs1] ), ath_drop(Ys, X, Zs1).

% ------------------------------------------------------------- the words

% The words of a text, a hyphenated word kept whole ("warm-blooded" is
% one word, not "warm" and "blooded"), and a comma kept as "and", which
% ends a noun phrase ("a female deer, rabbit, or hare" is a deer).
ath_words(Text, Ws) :-
    atom_codes(Text, Cs0), ath_commas(Cs0, Cs), ath_dehyphen(Cs, Ds), atom_codes(T, Ds), aeterna_words(T, Ws).
ath_dehyphen([], []).
ath_dehyphen([A, 0'-, B|Cs], [A|Ds]) :- ath_letter(A), ath_letter(B), !, ath_dehyphen([B|Cs], Ds).
ath_dehyphen([C|Cs], [C|Ds]) :- ath_dehyphen(Cs, Ds).
ath_letter(C) :- ( C >= 0'a, C =< 0'z ; C >= 0'A, C =< 0'Z ), !.

% The words worth looking up: not the small words that hold a sentence
% together, not numbers; "sister's" is "sister".
ath_content_words(Text, Ws) :-
    ath_words(Text, Ws0), ath_content(Ws0, Ws1), ath_dedup(Ws1, Ws).

ath_content([], []).
ath_content([W0|Ws0], Ws) :-
    atom_codes(W0, C0),
    (   aeterna_append(Stem, [39, 0's], C0), Stem \= [] -> atom_codes(W, Stem) ; W = W0 ),
    atom_codes(W, Cs),
    (   ath_stop(W) -> Ws = Ws1
    ;   aeterna_memberchk(39, Cs) -> Ws = Ws1
    ;   Cs = [C|_], C >= 0'0, C =< 0'9 -> Ws = Ws1
    ;   aeterna_length(Cs, N), N < 2 -> Ws = Ws1
    ;   Ws = [W|Ws1]
    ),
    ath_content(Ws0, Ws1).

ath_stop(W) :- aeterna_memberchk(W, [
    a, an, the, this, that, these, those, some, any, each, every, all, both, no, not, none,
    i, me, my, mine, you, your, yours, he, him, his, she, her, hers, it, its, we, us, our, ours,
    they, them, their, theirs, myself, yourself, itself, someone, something, anyone, anything,
    is, are, was, were, be, been, being, am, do, does, did, done, have, has, had, having,
    will, would, shall, should, can, could, may, might, must,
    of, to, in, on, at, by, for, with, from, into, onto, about, as, like, than, over, under,
    up, down, out, off, through, between, after, before, during, without, within, upon,
    and, or, but, nor, so, yet, if, then, because, while, when, where, why, how, what, which,
    who, whom, whose, there, here, very, too, also, just, only, even, still, now, often,
    more, most, much, many, such, own, same, other, another, one, ones, kind, kinds, type, sort,
    yes, ok, okay, please, oh, well, really, quite, rather, usually, especially,
    tell, know, think, mean, means,
    % the labels of a dictionary entry
    noun, verb, adj, adv, synonyms, antonyms, broader, narrower, comparative, superlative]).

% ------------------------------------------------------------- reading

% The facts of each word looked up, read once from its kept lookup.
ath_facts_of(Ts, Fs) :-
    findall(F, ( aeterna_member(L, Ts), ath_looked(L, B, Src, Text), ath_read(B, Src, Text, F) ), Fs).

ath_looked(looked(_, B, Src, Text), B, Src, Text).
ath_looked(looked(_, B, Src, Text, _), B, Src, Text).

ath_read(B, taxonomy, _, fact(B, isa, P, B)) :-
    ath_taxonomy_parents(B, Ps), aeterna_member(P, Ps).
ath_read(B, definition, Text, F) :-
    ath_sentences(Text, Ss), aeterna_member(S, Ss), ath_read_sentence(B, S, F).
ath_read(B, entry, Text, F) :-
    ath_lines(Text, [First|Rest]), ath_words(First, Ws),
    (   ath_read_sense(B, Ws, F)
    ;   %  "Broader:" names kinds only for a noun: a verb's broader
        %  verb is not a kind of thing ("see": perceive).
        aeterna_memberchk(noun, Ws),
        aeterna_member(L, Rest), ath_broader(L, Ps), aeterna_member(P, Ps), F = fact(B, isa, P, B)
    ).

% "It is a kind of cetacean." / "A whale is a marine mammal that ..." /
% "Marine is relating to the sea." The second and third only of a
% sentence whose subject is the word itself.
ath_read_sentence(B, Ws, fact(B, isa, K, B)) :-
    aeterna_append(_, [it, is, a, kind, of|Kw0], Ws),
    ath_kind_span(Kw0, Kw), Kw \= [],
    aeterna_join_words(Kw, K).
ath_read_sentence(B, Ws, F) :-
    aeterna_append(Front, [Is|R], Ws), aeterna_memberchk(Is, [is, are]), !,
    aeterna_append(_, [B], Front),
    (   R = [A|Span0], aeterna_memberchk(A, [a, an])
    ->  ath_span(Span0, Span), ath_head(B, Span, F)
    ;   ath_about(B, R, F)
    ).

% "a kind of body of water and like all ...": the kind, to the next break.
ath_kind_span([], []).
ath_kind_span([W|_], []) :- aeterna_memberchk(W, [and, like, but, that, which, who, with, whose]), !.
ath_kind_span([W|Ws], [W|S]) :- ath_kind_span(Ws, S).

% "(noun) a marine mammal that ...": the entry's first noun sense; an
% adjective's sense says what it is about.
ath_read_sense(B, Ws, F) :-
    aeterna_append(_, [noun, A|Span0], Ws), aeterna_memberchk(A, [a, an]), !,
    ath_span(Span0, Span), ath_head(B, Span, F).
ath_read_sense(B, Ws, F) :-
    aeterna_append(_, [adj|R], Ws), !, ath_about(B, R, F).

% The noun phrase after "a": up to the first small word or verb, which
% begins what is said of it ("that", "where", "of", "used").
% A verb form just before a noun describes it ("a wading bird").
ath_span([], []).
ath_span([W|Ws], Span) :-
    (   ath_ends_span(W), \+ ( Ws = [N|_], ath_describes(W), ath_noun(N) ) -> Span = []
    ;   Span = [W|S1], ath_span(Ws, S1)
    ).
ath_describes(W) :- \+ ath_stop(W), aeterna_word(W, _, Ps), ath_verbal(Ps).
ath_noun(W) :- aeterna_word(W, _, Ps), ( aeterna_memberchk(n, Ps) ; aeterna_memberchk(npl, Ps) ), !.
ath_ends_span(W) :- ath_stop(W), !.
ath_ends_span(W) :- aeterna_memberchk(W, [used, made, kept, found, consisting, containing, typically]), !.
ath_ends_span(W) :- aeterna_word(W, _, Ps), \+ ath_nominal(Ps), ath_verbal(Ps), !.
ath_nominal(Ps) :- ( aeterna_memberchk(n, Ps) ; aeterna_memberchk(adj, Ps) ; aeterna_memberchk(npl, Ps) ), !.
ath_verbal(Ps) :- aeterna_member(P, Ps), aeterna_memberchk(P, [vd, vs, ving, vb, vp]), !.

% The head is the last word; the adjectives before it are its qualities.
ath_head(B, Span, F) :-
    aeterna_append(Mods, [H], Span), \+ ath_stop(H), ath_noun(H),
    (   F = fact(B, isa, H, B)
    ;   aeterna_member(M, Mods), aeterna_word(M, _, Ps), aeterna_memberchk(adj, Ps), \+ ath_vague(M),
        F = fact(B, quality, M, B)
    ).

% Words that pick one out of many, and say nothing of what it is like.
ath_vague(W) :- aeterna_memberchk(W, [particular, certain, specific, general, various, different, whole,
                                     entire, main, given, single, individual, usual, typical, special]).

% "relating to the sea", "found in water", "living in trees".
ath_about(B, R, fact(B, about, P, B)) :-
    ath_about_lead(L), aeterna_append(L, Rest, R), !,
    ath_strip_dets(Rest, [P|_]),
    aeterna_word(P, _, Ps), ( aeterna_memberchk(n, Ps) ; aeterna_memberchk(npl, Ps) ), !.
ath_about_lead([relating, to]).
ath_about_lead([of, or, relating, to]).
ath_about_lead([of, and, or, relating, to]).
ath_about_lead([found, in]).
ath_about_lead([living, in]).
ath_about_lead([growing, in]).
ath_about_lead([native, to]).
ath_about_lead([of, the]).

ath_strip_dets([D|Ws], Out) :- aeterna_memberchk(D, [the, a, an]), !, ath_strip_dets(Ws, Out).
ath_strip_dets(Ws, Ws).

% "Broader: cetacean, mammal, animal"
ath_broader(Line, Ps) :-
    atom_codes(Line, Cs), atom_codes('Broader: ', Lead), aeterna_append(Lead, Rest, Cs),
    ath_split(Rest, 0',, Parts),
    findall(P, ( aeterna_member(Pc0, Parts), aeterna_trim(Pc0, Pc), Pc \= [],
                 \+ aeterna_memberchk(0x2026, Pc), atom_codes(P, Pc) ), Ps).

ath_sentences(Text, Ss) :-
    atom_codes(Text, Cs), ath_split(Cs, 0'., Parts),
    findall(Ws, ( aeterna_member(P, Parts), atom_codes(A, P), ath_words(A, Ws), Ws \= [] ), Ss).
ath_lines(Text, Ls) :-
    atom_codes(Text, Cs), ath_split(Cs, 10, Parts),
    findall(L, ( aeterna_member(P, Parts), atom_codes(L, P) ), Ls).

ath_commas([], []).
ath_commas([0',|Cs], [0' , 0'a, 0'n, 0'd, 0' |Ds]) :- !, ath_commas(Cs, Ds).
ath_commas([C|Cs], [C|Ds]) :- ath_commas(Cs, Ds).

ath_split(Cs, Sep, [Part|Parts]) :-
    aeterna_append(Part, [Sep|Rest], Cs), !, ath_split(Rest, Sep, Parts).
ath_split(Cs, _, [Cs]).

% Every fact of one word, from its kept lookup (definition, entry and
% taxonomy, not only the one that was shown).
ath_word_facts(W, Fs) :-
    findall(F, ( aeterna_member(Src, [definition, entry, taxonomy]), ath_source(W, Src, Text),
                 ath_read(W, Src, Text, F) ), Fs0),
    ath_dedup(Fs0, Fs).

% ------------------------------------------------------------- chains

% A chain of is-a links from S to K. A word met on the way is looked up
% once (ath_record) and never visited twice; at most ath_most_links links.
ath_chain(S, K, Chain) :- ath_most_links(N), ath_chain(S, K, N, [S], Chain).
ath_chain(S, K, _, _, [link(S, K)]) :- ath_isa_of(S, K), !.
ath_chain(S, K, N, Seen, [link(S, M)|Chain]) :-
    N > 1, N1 is N - 1,
    findall(M0, ath_isa_of(S, M0), Ms0), ath_dedup(Ms0, Ms),
    aeterna_member(M, Ms), \+ aeterna_memberchk(M, Seen),
    ath_chain(M, K, N1, [M|Seen], Chain), !.

ath_isa_of(S, K) :- ath_word_facts(S, Fs), aeterna_member(fact(S, isa, K, _), Fs).

% ------------------------------------------------------------- answers

aeterna_think_reply(Input, Reply) :-
    aeterna_think(Input, _),
    aeterna_words(Input, Ws),
    (   ath_isa_question(Ws, S0, K0)
    ->  ath_name(S0, S), ath_name(K0, K),
        \+ ( ar_knows(S), ar_knows(K) ),
        S \== K, ath_chain(S, K, Chain),
        ath_chain_words(Chain, Said),
        atomic_list_concat_(['Yes. ', Said, '.'], Reply)
    ;   ath_where_question(Ws, S0)
    ->  ath_name(S0, S), ath_place(S, P, Q, Meaning),
        ath_article(S, Art),
        atomic_list_concat_(['Probably in the ', P, '. ', Art, ' ', S, ' is ', Q,
                             ', and ', Q, ' means ', Meaning, '.'], Reply0),
        ath_sentence_case(Reply0, Reply)
    ), !.

% The form of a word that something names ("whales": whale).
ath_name(W, B) :- ( ath_look(W, B0, _, _) -> B = B0 ; B = W ).

% "Is an abalone a mollusk?", "Are whales mammals?", "Is a whale an animal?"
ath_isa_question(Ws, S, K) :-
    Ws = [Is|R0], aeterna_memberchk(Is, [is, are]),
    ath_strip_dets(R0, [S|R1]),
    ath_strip_dets(R1, Kw), Kw \= [], aeterna_length(Kw, N), N =< 2,
    \+ ( aeterna_member(X, [S|Kw]), ath_stop(X) ),
    aeterna_join_words(Kw, K).

% "Where does a whale live?", "Where do whales live?", "Where are whales found?"
ath_where_question(Ws, S) :-
    Ws = [where|R],
    (   R = [Do|R1], aeterna_memberchk(Do, [do, does, did]), aeterna_append(R2, [V], R1), aeterna_memberchk(V, [live, lived])
    ;   R = [Be|R1], aeterna_memberchk(Be, [is, are]), aeterna_append(R2, [found], R1)
    ),
    ath_strip_dets(R2, [S]), \+ ath_stop(S).

% A place S is probably found in: what a quality of S is about, and what
% the quality's definition says ("relating to the sea").
ath_place(S, P, Q, Meaning) :-
    ath_word_facts(S, Fs), aeterna_member(fact(S, quality, Q, _), Fs),
    ath_word_facts(Q, Qs), aeterna_member(fact(Q, about, P, _), Qs),
    ath_meaning(Q, P, Meaning), !.

% The words after "is" in the sentence of Q's definition that names P.
ath_meaning(Q, P, Meaning) :-
    aeterna_member(Src, [definition, entry]), ath_source(Q, Src, Text),
    (   Src == definition
    ->  ath_sentences(Text, Ss), aeterna_member(Ws, Ss),
        aeterna_append(_, [Is|R], Ws), aeterna_memberchk(Is, [is, are])
    ;   ath_lines(Text, [First|_]), ath_words(First, Ws), aeterna_append(_, [adj|R], Ws)
    ),
    aeterna_memberchk(P, R), aeterna_join_words(R, Meaning), !.

% "a" or "an" by the sound: a utensil, a unit, an hour, an honest one.
ath_article(W, Art) :-
    atom_codes(W, Cs),
    (   ath_starts(Cs, [uni, use, usu, ute, uti, ura, eu, one, once]) -> Art = a
    ;   ath_starts(Cs, [hour, honest, honor, honour, heir]) -> Art = an
    ;   Cs = [C|_], aeterna_memberchk(C, [0'a, 0'e, 0'i, 0'o, 0'u]) -> Art = an
    ;   Art = a
    ).
ath_starts(Cs, Ps) :- aeterna_member(P, Ps), atom_codes(P, Pc), aeterna_append(Pc, _, Cs), !.

% A capital after each ". " as well as at the start.
ath_sentence_case(A, B) :-
    aeterna_capital(A, A1), atom_codes(A1, Cs), ath_caps(Cs, Ds), atom_codes(B, Ds).
ath_caps([0'., 0' , C|Cs], [0'., 0' , U|Ds]) :- !,
    ( C >= 0'a, C =< 0'z -> U is C - 32 ; U = C ), ath_caps(Cs, Ds).
ath_caps([C|Cs], [C|Ds]) :- !, ath_caps(Cs, Ds).
ath_caps([], []).

ath_chain_words([link(S, K)], Said) :- !,
    ath_is_a(S, K, Said0), aeterna_capital(Said0, Said).
ath_chain_words([link(S, K)|Rest], Said) :-
    ath_is_a(S, K, A), ath_chain_rest(Rest, B),
    atomic_list_concat_([A, B], Said0), aeterna_capital(Said0, Said).
ath_chain_rest([], '').
ath_chain_rest([link(S, K)|Rest], Said) :-
    ath_is_a(S, K, A), ath_chain_rest(Rest, B),
    ( Rest == [] -> Sep = ', and ' ; Sep = ', ' ),
    atomic_list_concat_([Sep, A, B], Said).
ath_is_a(S, K, Said) :-
    ath_article(S, A1), ath_article(K, A2),
    atomic_list_concat_([A1, ' ', S, ' is ', A2, ' ', K], Said).

% ------------------------------------------------------------- showing it

aeterna_think_lines(Input, Lines) :-
    aeterna_think(Input, Ts),
    findall(L, ( aeterna_member(T, Ts), ath_line(T, L) ), Ls0),
    ath_most_lines(Most), ath_take(Ls0, Most, Lines).

aeterna_think_text(Input, Text) :-
    aeterna_think_lines(Input, Ls),
    ( Ls == [] -> Text = '' ; ath_join_lines(Ls, Text) ).

ath_join_lines([L], L) :- !.
ath_join_lines([L|Ls], T) :- ath_join_lines(Ls, R), atomic_list_concat_([L, '\n', R], T).

ath_line(looked(W, B, Src, Text), L) :-
    ath_said(Text, S), ath_as(W, B, As),
    atomic_list_concat_(['Looked up "', W, '"', As, ' (', Src, '): ', S], L).
ath_line(looked(W, B, Src, Text, From), L) :-
    ath_said(Text, S), ath_as(W, B, As),
    atomic_list_concat_(['Then "', W, '"', As, ', from what "', From, '" said (', Src, '): ', S], L).
ath_line(unknown(W), L) :- atomic_list_concat_(['Found nothing for "', W, '".'], L).
ath_line(fact(S, isa, O, _), L) :- ath_is_a(S, O, Said), atomic_list_concat_(['So ', Said, '.'], L).
ath_line(fact(S, quality, Q, _), L) :-
    ath_article(S, A), atomic_list_concat_(['So ', A, ' ', S, ' is ', Q, '.'], L).
ath_line(fact(S, about, P, _), L) :- atomic_list_concat_(['So "', S, '" is about the ', P, '.'], L).

ath_as(W, B, '') :- W == B, !.
ath_as(_, B, As) :- atomic_list_concat_([' as "', B, '"'], As).

% What a lookup said, on one line: a definition's first sentence, an
% entry's lines joined; at most 140 characters.
ath_said(Text, S) :-
    atom_codes(Text, Cs),
    (   aeterna_append(First, [0'., 0' |_], Cs) -> aeterna_append(First, [0'.], F1)
    ;   F1 = Cs
    ),
    ath_one_line(F1, F2),
    ( aeterna_length(F2, N), N > 140 -> ath_take(F2, 137, F3), aeterna_append(F3, [0'., 0'., 0'.], F4) ; F4 = F2 ),
    atom_codes(S, F4), !.
ath_one_line([], []).
ath_one_line([10|Cs], [0';, 0' |Ds]) :- !, ath_one_line(Cs, Ds).
ath_one_line([C|Cs], [C|Ds]) :- ath_one_line(Cs, Ds).

ath_take(_, 0, []) :- !.
ath_take([], _, []).
ath_take([X|Xs], N, [X|Ys]) :- N1 is N - 1, ath_take(Xs, N1, Ys).

% The facts, short, for Intellectus: "whale is a kind of mammal; whale is marine".
aeterna_think_brief(Input, Text) :-
    aeterna_think(Input, Ts),
    findall(L, ( aeterna_member(fact(S, R, O, _), Ts), ath_brief(S, R, O, L) ), Ls),
    Ls = [_|_], ath_join_semis(Ls, Text).
ath_brief(S, isa, O, L) :- atomic_list_concat_([S, ' is a kind of ', O], L).
ath_brief(S, quality, Q, L) :- atomic_list_concat_([S, ' is ', Q], L).
ath_brief(S, about, P, L) :- atomic_list_concat_([S, ' is about the ', P], L).
ath_join_semis([L], L) :- !.
ath_join_semis([L|Ls], T) :- ath_join_semis(Ls, R), atomic_list_concat_([L, '; ', R], T).

% ------------------------------------------------------------- curiosity

:- dynamic(ath_asked/1).

% aeterna_think_curious(+Input, -Question): "What is a quokka?", for a word
% of the turn that nothing names: not looked up, not a name (its capital
% inside the sentence), and in the lexicon only as a noun if at all. Each
% word is asked about once; the answer is kept by the memory rules
% (aeterna_think_answer/3 makes "It's a small wallaby." a fact about it).
aeterna_think_curious(Input, Question) :-
    aeterna_think(Input, Ts),
    aeterna_member(unknown(W), Ts),
    \+ ath_asked(W), ath_worth_asking(Input, W), !,
    assertz(ath_asked(W)),
    (   atom_codes(W, Cs), aeterna_append(_, [0's], Cs), \+ aeterna_append(_, [0's, 0's], Cs)
    ->  atomic_list_concat_(['What are ', W, '? I don\'t know that word.'], Question)
    ;   ath_article(W, A), atomic_list_concat_(['What is ', A, ' ', W, '? I don\'t know that word.'], Question)
    ).

ath_worth_asking(Input, W) :-
    \+ ath_parting(Input),
    ath_after_determiner(Input, W),
    atom_length(W, N), N >= 4,
    \+ ( atom_codes(W, Wc), ar_concept_form(Wc, C), C \== '', ar_knows(C) ),
    \+ ath_named(Input, W),
    (   aeterna_word(W, P, _) -> aeterna_memberchk(P, [n, npl, unk]) ; true ).

% Used as a noun: after a determiner or a possessive, perhaps with one
% word between that describes it, an adjective or a noun ("a quokka",
% "some tiny numbats", "a baby axolotl", "my axolotl"). Not after a verb:
% in "a plant part that grows underground", "that" is no determiner.
ath_after_determiner(Input, W) :-
    aeterna_words(Input, Ws),
    (   aeterna_append(_, [D, W|_], Ws)
    ;   aeterna_append(_, [D, M, W|_], Ws), ath_modifier(M)
    ),
    aeterna_memberchk(D, [a, an, the, some, my, your, our, his, her, their, this, that, these, those,
                          two, three, four, five, several, many, few]), !.

ath_modifier(M) :-
    aeterna_word(M, P, Classes),
    (   aeterna_memberchk(adj, Classes) -> true ; aeterna_memberchk(P, [n, npl]) ).

% Not at a goodbye.
ath_parting(Input) :-
    aeterna_words(Input, Ws), aeterna_member(W, Ws),
    aeterna_memberchk(W, [bye, goodbye, goodnight, farewell, 'good-bye']), !.

% A word written with a capital anywhere but first is a name ("Rex"), not
% a word to ask about.
ath_named(Input, W) :-
    aeterna_words(Input, Ls), Ls = [First|_], W \== First,
    atom_codes(Input, Cs), atom_codes(W, [C|Rest]), U is C - 32,
    aeterna_append(_, [U|Tail], Cs), aeterna_append(Rest, _, Tail), !.

% aeterna_think_answer(+Previous, +Input, -Said): after "What is a quokka?",
% the answer as a fact about it: "It's a small wallaby." / "A small
% wallaby." is "A quokka is a small wallaby." Fails when Previous asked
% nothing, or the answer names the word itself (the memory rules read it).
aeterna_think_answer(Previous, Input, Said) :-
    ath_asked_about(Previous, W, Plural),
    aeterna_words(Input, Ws), Ws \= [], \+ aeterna_memberchk(W, Ws),
    (   Ws = [it, is|R] -> true
    ;   Ws = ['it\'s'|R] -> true
    ;   Ws = [they, are|R] -> true
    ;   Ws = ['they\'re'|R] -> true
    ;   Ws = [A|_], aeterna_memberchk(A, [a, an, the, some, any]) -> R = Ws
    ),
    R = [_|_], aeterna_length(Ws, NW), aeterna_length(R, NR), Skip is NW - NR,
    ath_own_words(Input, Skip, Rest),
    (   Plural == yes -> atomic_list_concat_([W, ' are ', Rest, '.'], S0)
    ;   ath_article(W, Art), atomic_list_concat_([Art, ' ', W, ' is ', Rest, '.'], S0)
    ),
    aeterna_capital(S0, Said), !.

% Input as typed, past its first Skip words, without the closing mark and
% with a small letter first: "a small wallaby from Australia".
ath_own_words(Input, Skip, Rest) :-
    atom_codes(Input, Cs0), aeterna_trim(Cs0, Cs1), ath_skip_words(Skip, Cs1, Cs2),
    aeterna_trim(Cs2, Cs3), ath_drop_marks(Cs3, Cs4),
    Cs4 = [C|Cs5], ( C >= 0'A, C =< 0'Z -> L is C + 32 ; L = C ),
    atom_codes(Rest, [L|Cs5]).
ath_skip_words(0, Cs, Cs) :- !.
ath_skip_words(N, Cs, Out) :-
    aeterna_trim(Cs, T), ( aeterna_append(_, [0' |R], T) -> true ; R = [] ),
    N1 is N - 1, ath_skip_words(N1, R, Out).
ath_drop_marks(Cs, Out) :-
    ( aeterna_append(F, [C], Cs), aeterna_memberchk(C, [0'., 0'!, 0'?]) -> ath_drop_marks(F, Out) ; Out = Cs ).

ath_asked_about(Previous, W, Plural) :-
    aeterna_words(Previous, Ws),
    (   aeterna_append(_, [what, is, A, W, i, 'don\'t', know, that, word], Ws), aeterna_memberchk(A, [a, an]), Plural = no
    ;   aeterna_append(_, [what, are, W, i, 'don\'t', know, that, word], Ws), Plural = yes
    ), !.

% ------------------------------------------------------------- doubts

% aeterna_think_doubt(+Input, -Reply): a statement the knowledge says is
% wrong: "A whale is a fish." The reasoner must EARN the No (an exclusive
% pair, an opposite), for the word itself or for what its definition says
% it is; anything less is not doubted.
aeterna_think_doubt(Input, Reply) :-
    \+ ath_ends_in(Input, 0'?),
    aeterna_words(Input, Ws),
    ath_general_claim(Ws, S0, K0),
    aeterna_think(Input, _), ath_name(S0, S), ath_name(K0, K),
    \+ ath_holds(S, K),
    (   ath_no(S, K, Why) -> Reply0 = Why
    ;   ath_name(S, Sb), ath_isa_of(Sb, M), M \== K,
        ath_no(M, K, Why0),
        ath_article(Sb, A1), ath_article(M, A2),
        atomic_list_concat_([A1, ' ', Sb, ' is ', A2, ' ', M, ' by its definition, and ', Why0], Reply0)
    ),
    atomic_list_concat_(['I don\'t think so: ', Reply0], Reply), !.

ath_ends_in(Input, C) :- atom_codes(Input, Cs), aeterna_append(_, [C|Tail], Cs), \+ ( aeterna_member(D, Tail), D \== 0' ), !.

% "A whale is a fish", "Whales are fish", "The whale is a fish".
ath_general_claim(Ws, S, K) :-
    (   Ws = [D, S, is, A|Kw], aeterna_memberchk(D, [a, an, the]), aeterna_memberchk(A, [a, an])
    ;   Ws = [S, are|Kw], \+ ath_stop(S)
    ),
    Kw = [_|_], aeterna_length(Kw, N), N =< 2,
    \+ ( aeterna_member(X, [S|Kw]), ath_stop(X) ),
    aeterna_join_words(Kw, K).

% Whether the claim is true by the reasoner or by a chain of definitions.
ath_holds(S, K) :-
    ath_article(S, A1), ath_article(K, A2),
    atomic_list_concat_(['Is ', A1, ' ', S, ' ', A2, ' ', K, '?'], Q),
    aeterna_isa_reply(Q, V), atom_codes(V, Vc), atom_codes('Yes', Y), aeterna_append(Y, _, Vc), !.
ath_holds(S, K) :- ath_chain(S, K, _), !.

% The reasoner's No, as its reason, when it is a CONTRADICTION: the two
% exclude each other ("nothing is both a mammal and a fish") or are
% opposites. A No that says only which is the broader ("an animal is the
% broader term") is not one.
ath_no(S, K, Why) :-
    ath_article(S, A1), ath_article(K, A2),
    atomic_list_concat_(['Is ', A1, ' ', S, ' ', A2, ' ', K, '?'], Q),
    aeterna_isa_reply(Q, V), atom_codes(V, Vc),
    atom_codes('No', No), aeterna_append(No, Rest0, Vc),
    ath_drop_dash(Rest0, Rest),
    ( ath_contains(Rest, 'nothing is both') ; ath_contains(Rest, 'opposite') ), !,
    atom_codes(Why, Rest).
ath_contains(Cs, Part) :- atom_codes(Part, Pc), aeterna_append(_, Tail, Cs), aeterna_append(Pc, _, Tail), !.
ath_drop_dash(Cs, Out) :-
    (   aeterna_append(Front, Rest, Cs), aeterna_length(Front, N), N =< 6,
        aeterna_member(D, Front), aeterna_memberchk(D, [0x2014, 0',, 0'.]), !,
        aeterna_trim(Rest, Out)
    ;   aeterna_trim(Cs, Out)
    ).
