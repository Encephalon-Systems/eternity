% Aeterna, extended: replies by rule that Lexi gives from its answer module
% (crates/lexi/src/answer/conversation.rs and answer/mod.rs dont_know),
% which the plan machinery port (aeterna.pl) does not cover:
%
%   * what it is, asked in any of Lexi's identity phrasings;
%   * what it can do;
%   * an honest admission when a question reaches nothing that can answer
%     it. Lexi names what it CAN do the first time only, and varies the
%     wording after that; so does Aeterna.
%
% The wording is Aeterna's own, because its abilities are not Lexi's. It is
% gathered here, in aeterna_says/2, so it can be changed in one place.
% One deliberate difference: Lexi matches "what are you" anywhere, so "What
% are you up to?" gets its identity; here it counts only at the end of the
% question. Requires aeterna.pl. Tests: tests/aeterna_ext_cases.pl.

aeterna_says(about_self_reading,
    'My rules are written in Prolog and Ada, and they answer you; a language model, Intellectus, reads your questions. So far I can talk about what you tell me, about animals, and about words.').
aeterna_says(about_self_rules_only,
    'My rules are written in Prolog and Ada, and they answer you. So far I can talk about what you tell me, about animals, and about words.').
aeterna_says(how_it_is, 'I\'m doing well, thanks. How are you?').
aeterna_says(what_is_new, 'Not much. I\'m here to talk. What\'s new with you?').
aeterna_says(ready_to_talk, 'Of course. What would you like to talk about?').
aeterna_says(understanding,
    'In my way. Intellectus reads what you write, and my rules answer from what I know. I don\'t understand things the way a person does, so if I get something wrong, say so.').
aeterna_says(model_does_not_talk,
    'A little. Intellectus reads your questions, and it may say what I looked up in its own words, but only when my rules have checked that it adds nothing the entry does not say. My rules work out every answer.').
aeterna_says(where_it_is,
    'I\'m a program running on this computer, so I can\'t see where I am.').
aeterna_says(abilities,
    'So far I can talk with you about yourself: your name, how you are, what you like doing and your news. I can also work out arithmetic and dates, say what words mean, and tell you about animals: ask me what a gorilla is.').
aeterna_says(dont_know_first,
    'I don\'t know that one. So far I can talk about what you tell me, arithmetic, words and animals.').
aeterna_says(dont_know(0), 'I\'m afraid I don\'t know.').
aeterna_says(dont_know(1), 'I don\'t know that one.').
aeterna_says(dont_know(2), 'That one is beyond me, I\'m afraid.').

% aeterna_rule_reply(+Input, -Reply): its own rules, before any plan.
aeterna_rule_reply(Input, Reply) :-
    aeterna_words(Input, Ws),
    aeterna_asks_what_it_is(Ws), !,
    (   aeterna_identity(Input, Base) -> true
    ;   aeterna_name(N), atomic_list_concat_(['I\'m ', N, '.'], Base)
    ),
    aeterna_about_self(Which),
    aeterna_says(Which, About),
    atomic_list_concat_([Base, ' ', About], Reply).
aeterna_rule_reply(Input, Reply) :-
    aeterna_words(Input, Ws),
    aeterna_asks_if_it_understands(Ws), !,
    aeterna_says(understanding, Reply).
aeterna_rule_reply(Input, Reply) :-
    aeterna_words(Input, Ws),
    aeterna_asks_if_its_model_talks(Ws), !,
    aeterna_says(model_does_not_talk, Reply).
aeterna_rule_reply(Input, Reply) :-
    aeterna_words(Input, Ws),
    aeterna_asks_where_it_is(Ws), !,
    aeterna_says(where_it_is, Reply).
aeterna_rule_reply(Input, Reply) :-
    aeterna_words(Input, Ws),
    aeterna_asks_what_it_does(Ws), !,
    aeterna_says(abilities, Reply).

aeterna_asks_what_it_is(Ws) :-
    (   aeterna_has_phrase(Ws, [who, are, you])
    ;   aeterna_has_phrase(Ws, ['who\'re', you])
    ;   aeterna_has_phrase(Ws, [your, name])
    ;   aeterna_has_phrase(Ws, [tell, me, about, yourself])
    ;   aeterna_has_phrase(Ws, [introduce, yourself])
    ;   aeterna_has_phrase(Ws, [are, you, a, robot])
    ;   aeterna_has_phrase(Ws, [are, you, human])
    ;   aeterna_has_phrase(Ws, [what, are, you, called])
    ;   aeterna_append(_, [what, are, you], Ws)
    ;   aeterna_append(_, ['what\'re', you], Ws)
    % "Do you know what you are?", at the end, as "where you are" is.
    ;   aeterna_append(_, [what, you, are], Ws)
    ;   aeterna_memberchk(what, Ws), aeterna_append(_, [X, call, you|_], Ws),
        aeterna_memberchk(X, [i, we])
    ), !.

% "Do you understand me?", "Do you understand what I say?" (Lexi answers it
% the same way: in its way, and not as a person does).
aeterna_asks_if_it_understands(Ws) :-
    (   Ws = [do, you, understand]
    ;   Ws = [do, you, understand, me]
    ;   Ws = [can, you, understand, me]
    ;   aeterna_append([do, you, understand, what, i|_], _, Ws)
    ;   aeterna_append([can, you, understand, what, i|_], _, Ws)
    ;   %  "Do you understand a word I am saying?", "... anything I say?"
        %  (a conversation with Aeterna, 2026-12-28).
        ( Ws = [do, you, understand|R] ; Ws = [can, you, understand|R] ),
        aeterna_append(Thing, [I|Said], R), aeterna_memberchk(I, [i, 'i\'m']), Thing = [_|_],
        aeterna_length(Thing, NT), NT =< 3,
        \+ ( aeterna_member(T, Thing), \+ aeterna_memberchk(T, [a, word, words, anything, everything, any, of, the, what]) ),
        Said = [V|_], aeterna_memberchk(V, [say, said, am, write, wrote, mean, type, typed, tell, ask,
                                             saying, writing, typing, telling, asking, meaning])
    ), !.

% "Can your language model talk to me directly?", "Does Intellectus speak?"
aeterna_asks_if_its_model_talks(Ws) :-
    (   aeterna_has_phrase(Ws, [language, model])
    ;   aeterna_memberchk(intellectus, Ws)
    ),
    aeterna_member(V, Ws),
    aeterna_memberchk(V, [talk, speak, chat, write, answer, reply]), !.

% "Where are you?", "Do you know where you are?": at the end only, so
% "Where are you from?" and "Where are you going?" are not taken for it.
aeterna_asks_where_it_is(Ws) :-
    (   aeterna_append(_, [where, are, you], Ws)
    ;   aeterna_append(_, ['where\'re', you], Ws)
    ;   aeterna_append(_, [where, you, are], Ws)
    ;   aeterna_append(_, [where, are, you, now], Ws)
    ), !.

% Whether Intellectus is loaded: set by the host (Aeterna.Load_Intellectus),
% so what it says it is stays true with it off.
:- dynamic(aeterna_intellectus_on/0).
aeterna_set_intellectus(on) :- retractall(aeterna_intellectus_on), assertz(aeterna_intellectus_on).
aeterna_set_intellectus(off) :- retractall(aeterna_intellectus_on).

% What it says it is names Intellectus when it is loaded.
aeterna_about_self(Which) :-
    (   aeterna_intellectus_on -> Which = about_self_reading
    ;   Which = about_self_rules_only
    ).

% aeterna_social_stock(+Input, -Reply): a plain reply to a social question.
% Fails for the rest.
aeterna_social_stock(Input, Reply) :-
    aeterna_social_question(Input),
    aeterna_words(Input, Ws),
    (   aeterna_member(P, [['what\'s', up], [what, is, up], [whats, up], ['what\'s', new],
                           [what, is, new], ['what\'s', going, on], ['what\'s', been, going, on],
                           [what, have, you, been, up, to]]),
        aeterna_has_phrase(Ws, P)
    ->  aeterna_says(what_is_new, Reply)
    ;   aeterna_member(P, [[can, i, talk, to, you], [can, i, ask, you], [can, we, talk],
                           [could, we, talk], [can, i, tell, you], [do, you, have, a, minute],
                           [do, you, have, a, second], [got, a, minute], [got, a, second],
                           [you, there]]),
        aeterna_has_phrase(Ws, P)
    ->  aeterna_says(ready_to_talk, Reply)
    ;   aeterna_says(how_it_is, Reply)
    ).

aeterna_asks_what_it_does(Ws) :-
    (   aeterna_has_phrase(Ws, [what, can, you, do])
    ;   aeterna_has_phrase(Ws, [what, do, you, do])
    ;   aeterna_has_phrase(Ws, [how, can, you, help])
    ;   aeterna_has_phrase(Ws, [what, can, i, ask])
    ;   aeterna_has_phrase(Ws, [can, you, help])
    ;   aeterna_has_phrase(Ws, [what, are, you, capable, of])
    ), !.

aeterna_has_phrase(Ws, P) :- aeterna_append(_, Rest, Ws), aeterna_append(P, _, Rest), !.

% aeterna_dont_know(+Miss, -Reply): the Miss-th unanswered question of the
% conversation (from 1).
aeterna_dont_know(1, Reply) :- !, aeterna_says(dont_know_first, Reply).
aeterna_dont_know(N, Reply) :- integer(N), N > 1, K is N mod 3, aeterna_says(dont_know(K), Reply).

% ------------------------------------------------------- what it knows
%
% "What is a gorilla?", "What are lions?", "Do you know what an orca is?",
% "Tell me about koalas." Two sources, in this order:
%
%   1. One word: Lexi's own answer (aeterna_definitions.pl, exported by
%      Encephalon's eternity_aeterna example with `defs`): the engine's gloss,
%      the taxonomy's kind and an inherited property, every sentence accepted
%      by the grammar engine.
%   2. A name the dictionary lacks ("brown bear", "killer whale"): the
%      zoology pack (aeterna_knowledge.pl, flattened by tools/knowledge.sh),
%      saying only what it holds: the kind of animal, its order and family,
%      where it is found and what it eats. A field the pack lacks is left
%      out, never guessed.
%
% aeterna_knowledge_replies(+Input, -Replies): the same facts in each
% wording (the host says the first). Fails when the turn asks about
% nothing it knows.

aeterna_knowledge_replies(Input, Replies) :-
    aeterna_words(Input, Ws),
    aeterna_asked_thing(Ws, Thing),
    (   Ws = [define|_], aeterna_entry_of(Thing, Entry) -> Replies = [Entry]
    ;   aeterna_defined(Thing, Replies) -> true
    ;   aeterna_resolve(Thing, Keys, How),
        aeterna_describe(Keys, How, Thing, Replies) -> true
    ;   aeterna_entry_of(Thing, Entry), Replies = [Entry]
    ), !.

aeterna_defined([W], Replies) :-
    aeterna_word_forms([W], Forms),
    aeterna_member([F], Forms),
    aeterna_definition(F, Replies), !.
aeterna_defined(Ws, Replies) :-
    aeterna_hyphened(Ws, W), aeterna_definition(W, Replies), !.

% "low-quality" is read as [low, quality]; the dictionary's headword keeps
% the hyphen.
aeterna_hyphened([W1, W2|Ws], W) :-
    aeterna_hyphen_codes([W1, W2|Ws], Cs), atom_codes(W, Cs).
aeterna_hyphen_codes([W], Cs) :- !, atom_codes(W, Cs).
aeterna_hyphen_codes([W|Ws], Cs) :-
    atom_codes(W, C0), aeterna_hyphen_codes(Ws, C1), aeterna_append(C0, [0'-|C1], Cs).

%   3. Any other word of Lexi's dictionary: its full entry (aeterna_entry/2),
%      every sense with its part of speech and the word's relations, as Lexi
%      says it when no short explanation passes the grammar engine, and for
%      "Define …".
aeterna_entry_of([W], Entry) :-
    aeterna_word_forms([W], Forms),
    aeterna_member([F], Forms),
    aeterna_entry(F, Entry), !.
aeterna_entry_of(Ws, Entry) :-
    aeterna_hyphened(Ws, W), aeterna_entry(W, Entry), !.

% aeterna_followup_replies(+Previous, +Input, -Replies): "Brown bear." after
% it listed the kinds it knows and asked which one.
% Also straight after one of them was described ("Polar bear." then
% "Brown bear."): the offer still stands.
aeterna_followup_replies(Previous, Input, Replies) :-
    atom_codes(Previous, Pc),
    (   aeterna_append([0'I, 0' , 0'k, 0'n, 0'o, 0'w, 0' , 0'o, 0'f, 0' ], _, Pc) -> true
    ;   atom_codes(' of the order ', Oc), aeterna_append(P1, _, Pc), aeterna_append(_, Oc, P1) -> true
    ),
    aeterna_words(Input, Ws0),
    %  "Golden eagle.", or the kind at the end of "Let's start with the
    %  golden eagle." (the longest ending that names one kind).
    aeterna_append(Front, Ws1, Ws0), Ws1 \= [], aeterna_choosing(Front),
    aeterna_drop_tail_words(Ws1, Ws),
    aeterna_strip_det(Ws, Thing), Thing \= [],
    aeterna_resolve(Thing, [K], exact),
    aeterna_describe([K], exact, Thing, Replies), !.

% What may stand before the kind chosen: "Let's start with", "I'd like to
% hear about". "My neighbour has a polar bear" and "I like the polar bear"
% end in a kind too, but tell it something and choose nothing.
aeterna_choosing(Front) :-
    \+ ( aeterna_member(W, Front), \+ aeterna_choosing_word(W, Front) ).

aeterna_choosing_word(W, _) :-
    aeterna_memberchk(W, ['let\'s', lets, let, us, start, begin, go, with, tell, me, about, how, what, the, and, now,
                          then, so, ok, okay, yes, yeah, sure, alright, please, no, maybe, perhaps, first, next, i,
                          'i\'d', 'i\'ll', would, will, want, to, hear, learn, read, take, pick, choose, try, say,
                          more, something, on, of, can, could, you, describe, explain, for]), !.
aeterna_choosing_word(W, Front) :-      % "I want to know about", "I'd like"
    aeterna_memberchk(W, [like, know]),
    aeterna_member(V, ['i\'d', would, want, to]), aeterna_memberchk(V, Front), !.

aeterna_drop_tail_words(Ws, Out) :-
    (   aeterna_append(Front, [W], Ws), aeterna_memberchk(W, [first, please, then, one, next]), Front \= []
    ->  aeterna_drop_tail_words(Front, Out)
    ;   Out = Ws
    ).

aeterna_asked_thing(Ws, Thing) :-
    % Lexi's other frames (text::extract_topic): "what does X mean",
    % "the definition of X", "the meaning of X", "define X", "describe X",
    % "look up X", "who is X".
    (   aeterna_append(_, [definition, of|T], Ws)
    ;   aeterna_append(_, [meaning, of|T], Ws)
    ;   Ws = [what, Do|T0], aeterna_memberchk(Do, [does, do, did]),
        aeterna_append(T, [M], T0), aeterna_memberchk(M, [mean, means])
    ;   Ws = [define|T]
    ;   Ws = [describe|T], T \= [yourself|_]
    ;   Ws = [look, up|T]
    ;   Ws = [who, Is|T], aeterna_memberchk(Is, [is, was])
    ;   aeterna_append(_, [know, about|T], Ws)
    ;   aeterna_append(_, [what, about|T], Ws)
    ;   aeterna_append(_, [how, about|T], Ws)
    ;   aeterna_append(_, [know, what|T], Ws)
    ;   aeterna_append(_, [what, is|T], Ws)
    ;   aeterna_append(_, ['what\'s'|T], Ws)
    ;   aeterna_append(_, [what, are|T], Ws), T \= [you|_]
    ;   aeterna_append(_, [tell, me, about|T], Ws), T \= [yourself|_], T \= [your|_]
    ),
    aeterna_strip_det(T, T1),
    (   aeterna_append(T2, [L], T1), aeterna_memberchk(L, [is, are]) -> true ; T2 = T1 ),
    T2 \= [], !,
    Thing = T2.

aeterna_strip_det([D|T], T) :- aeterna_memberchk(D, [a, an, the]), !.
aeterna_strip_det(T, T).

% aeterna_resolve(+Words, -Keys, -How): How is exact (Words name the animal)
% or kind (Words end its name: "eagle" for the Golden Eagle). Plurals are
% tried as their singular.
aeterna_resolve(Ws, Keys, How) :-
    aeterna_word_forms(Ws, Forms),
    (   aeterna_keys_named(Forms, exact, Keys0), Keys0 \= [] -> How = exact, Keys = Keys0
    ;   aeterna_keys_named(Forms, kind, Keys0), Keys0 \= [] -> How = kind, Keys = Keys0
    ).

aeterna_word_forms(Ws, Forms) :-
    (   aeterna_append(Front, [L], Ws), atom_codes(L, Cs), aeterna_append(Stem, [0's], Cs), Stem \= []
    ->  atom_codes(L1, Stem),
        aeterna_append(Front, [L1], W1),
        (   aeterna_append(Stem2, [0'e], Stem), Stem2 \= []
        ->  atom_codes(L2, Stem2), aeterna_append(Front, [L2], W2), Forms = [Ws, W1, W2]
        ;   Forms = [Ws, W1]
        )
    ;   Forms = [Ws]
    ).

aeterna_keys_named(Forms, How, Keys) :-
    findall(K, ( aeterna_knows(K, common_name, N), aeterna_words(N, Nw),
                 aeterna_member(F, Forms), aeterna_names(How, F, Nw) ), Ks),
    sort(Ks, Keys).

aeterna_names(exact, F, F).
aeterna_names(kind, F, Nw) :- aeterna_append(_, F, Nw), F \= Nw.

aeterna_describe([K], exact, Thing, Replies) :- !,
    aeterna_singular_thing(Thing, K, Words),
    aeterna_join_words(Words, Name),
    aeterna_a_n(Name, Art),
    atomic_list_concat_([Art, ' ', Name], S0),
    aeterna_capital(S0, S),
    aeterna_wordings(K, S, Replies).
aeterna_describe([K], kind, _, Replies) :- !,
    aeterna_knows(K, common_name, N), !,
    atomic_list_concat_(['The ', N], S),
    aeterna_wordings(K, S, Rs0),
    atomic_list_concat_(['The one I know of is the ', N, '. '], Lead),
    aeterna_prefix_all(Rs0, Lead, Replies).
aeterna_describe(Keys, _, _, [Reply]) :-
    aeterna_length(Keys, N), N > 1,
    aeterna_named_list(Keys, Names),
    aeterna_join_list(Names, List),
    aeterna_number_word(N, NW),
    atomic_list_concat_(['I know of ', NW, ' kinds: ', List, '. Ask me about one of them.'], Reply).

aeterna_prefix_all([], _, []).
aeterna_prefix_all([R|Rs], Lead, [P|Ps]) :- atomic_list_concat_([Lead, R], P), aeterna_prefix_all(Rs, Lead, Ps).

% The asked words, in the singular when the animal's name is.
aeterna_singular_thing(Thing, K, Words) :-
    aeterna_word_forms(Thing, Forms),
    aeterna_knows(K, common_name, N), aeterna_words(N, Nw),
    aeterna_memberchk(Nw, Forms), !, Words = Nw.
aeterna_singular_thing(Thing, _, Thing).

aeterna_named_list([], []).
aeterna_named_list([K|Ks], [P|Ps]) :-
    aeterna_knows(K, common_name, N), !,
    atomic_list_concat_(['the ', N], P),
    aeterna_named_list(Ks, Ps).

aeterna_wordings(K, S, Replies) :-
    aeterna_kind(K, Kind, KindNoun),
    aeterna_taxa(K, Taxa),
    aeterna_place(K, Place),
    aeterna_diet(K, Diet, DietAdj),
    findall(R, aeterna_wording(S, Kind, KindNoun, Taxa, Place, Diet, DietAdj, R), Replies),
    Replies \= [].

% 1. "A gorilla is a mammal of the order Primates and the family Hominidae.
%     It is found in Africa and is a herbivore."
aeterna_wording(S, Kind, _, Taxa, Place, Diet, _, R) :-
    aeterna_of_taxa(Taxa, Of),
    (   Place \== none, Diet \== none
    ->  atomic_list_concat_([' It is found ', Place, ' and is ', Diet, '.'], Tail)
    ;   Place \== none -> atomic_list_concat_([' It is found ', Place, '.'], Tail)
    ;   Diet \== none -> atomic_list_concat_([' It is ', Diet, '.'], Tail)
    ;   Tail = ''
    ),
    atomic_list_concat_([S, ' is ', Kind, Of, '.', Tail], R).
% 2. "A gorilla is a herbivorous mammal found in Africa. It belongs to the
%     order Primates and the family Hominidae."
aeterna_wording(S, _, KindNoun, Taxa, Place, _, DietAdj, R) :-
    Place \== none, DietAdj \== none,
    aeterna_a_n(DietAdj, Art),
    (   Taxa == none -> Tail = ''
    ;   atomic_list_concat_([' It belongs to ', Taxa, '.'], Tail)
    ),
    atomic_list_concat_([S, ' is ', Art, ' ', DietAdj, ' ', KindNoun, ' found ', Place, '.', Tail], R).
% 3. "A gorilla is a mammal found in Africa. It is a herbivore, of the order
%     Primates and the family Hominidae."
aeterna_wording(S, Kind, _, Taxa, Place, Diet, _, R) :-
    Place \== none, Diet \== none, Taxa \== none,
    atomic_list_concat_([S, ' is ', Kind, ' found ', Place, '. It is ', Diet, ', of ', Taxa, '.'], R).

aeterna_of_taxa(none, '') :- !.
aeterna_of_taxa(T, Of) :- atomic_list_concat_([' of ', T], Of).

aeterna_kind(K, Kind, Noun) :-
    (   aeterna_knows(K, class_name, C), aeterna_class_word(C, Noun) -> true
    ;   Noun = animal
    ),
    aeterna_a_n(Noun, Art),
    atomic_list_concat_([Art, ' ', Noun], Kind).

aeterna_class_word('Mammalia', mammal).
aeterna_class_word('Aves', bird).
aeterna_class_word('Reptilia', reptile).
aeterna_class_word('Amphibia', amphibian).
aeterna_class_word('Insecta', insect).
aeterna_class_word('Arachnida', arachnid).
aeterna_class_word('Chondrichthyes', 'cartilaginous fish').
aeterna_class_word('Actinopterygii', 'ray-finned fish').

aeterna_taxa(K, Taxa) :-
    (   aeterna_knows(K, order_name, O) -> atomic_list_concat_(['the order ', O], Op) ; Op = none ),
    (   aeterna_knows(K, family_name, F) -> atomic_list_concat_(['the family ', F], Fp) ; Fp = none ),
    (   Op \== none, Fp \== none -> atomic_list_concat_([Op, ' and ', Fp], Taxa)
    ;   Op \== none -> Taxa = Op
    ;   Taxa = Fp
    ).

aeterna_diet(K, Diet, Adj) :-
    (   aeterna_knows(K, diet_type, D), aeterna_diet_word(D, Diet, Adj) -> true
    ;   Diet = none, Adj = none
    ).
aeterna_diet_word(herbivore, 'a herbivore', herbivorous).
aeterna_diet_word(carnivore, 'a carnivore', carnivorous).
aeterna_diet_word(omnivore, 'an omnivore', omnivorous).

% Where: "in Africa", "in North America, Europe and Asia", "worldwide",
% "in all oceans".
aeterna_place(K, Place) :-
    findall(V, aeterna_knows(K, continent, V), Vs),
    (   Vs == [] -> Place = none
    ;   aeterna_member(W, Vs), aeterna_lower_atom(W, worldwide) -> Place = worldwide
    ;   aeterna_place_names(Vs, Ns), aeterna_join_list(Ns, L), atomic_list_concat_(['in ', L], Place)
    ).

aeterna_place_names([], []).
aeterna_place_names([V|Vs], [N|Ns]) :- aeterna_place_name(V, N), aeterna_place_names(Vs, Ns).

aeterna_place_name('Arctic', 'the Arctic') :- !.
aeterna_place_name('Subantarctic_islands', 'the subantarctic islands') :- !.
aeterna_place_name(V, N) :-
    atom_codes(V, Cs0), aeterna_unscore(Cs0, Cs),
    (   Cs = [0'A, 0'l, 0'l, 0' |Rest] -> aeterna_append([0'a, 0'l, 0'l, 0' ], Rest, Ds) ; Ds = Cs ),
    atom_codes(N, Ds).

aeterna_unscore([], []).
aeterna_unscore([0'_|Cs], [0' |Ds]) :- !, aeterna_unscore(Cs, Ds).
aeterna_unscore([C|Cs], [C|Ds]) :- aeterna_unscore(Cs, Ds).

% "a", "a and b", "a, b and c".
aeterna_join_list([X], X) :- !.
aeterna_join_list([X, Y], J) :- !, atomic_list_concat_([X, ' and ', Y], J).
aeterna_join_list([X|Xs], J) :- aeterna_join_list(Xs, R), atomic_list_concat_([X, ', ', R], J).

aeterna_join_words([W], W) :- !.
aeterna_join_words([W|Ws], J) :- aeterna_join_words(Ws, R), atomic_list_concat_([W, ' ', R], J).

aeterna_a_n(Word, Art) :-
    atom_codes(Word, [C|_]),
    (   aeterna_memberchk(C, [0'a, 0'e, 0'i, 0'o, 0'u, 0'A, 0'E, 0'I, 0'O, 0'U]) -> Art = an ; Art = a ).

aeterna_capital(A, B) :-
    atom_codes(A, [C|Cs]),
    (   C >= 0'a, C =< 0'z -> U is C - 32 ; U = C ),
    atom_codes(B, [U|Cs]).

aeterna_number_word(N, W) :-
    (   aeterna_nth_word(N, W0) -> W = W0 ; number_codes(N, Cs), atom_codes(W, Cs) ).
aeterna_nth_word(2, two). aeterna_nth_word(3, three). aeterna_nth_word(4, four).
aeterna_nth_word(5, five). aeterna_nth_word(6, six). aeterna_nth_word(7, seven).
aeterna_nth_word(8, eight). aeterna_nth_word(9, nine). aeterna_nth_word(10, ten).

aeterna_length([], 0).
aeterna_length([_|T], N) :- aeterna_length(T, M), N is M + 1.

% ------------------------------------------------- which questions are which
%
% A SOCIAL question addressed to it ("How are you?") gets a stock reply
% (aeterna_social_stock/2) or none; an INFORMATION question nothing answered
% is admitted (aeterna_dont_know/2); any other question (a request, an
% offer) gets no reply.

aeterna_social_question(Input) :-
    aeterna_words(Input, Ws),
    aeterna_member(P, [
        [how, are, you], ['how\'re', you], [how, have, you, been], [how, you, doing],
        ['how\'s', it, going], [how, is, it, going], ['how\'s', your], [how, is, your],
        [how, are, things], ['how\'s', everything], ['how\'s', life],
        ['what\'s', up], [what, is, up], [whats, up], ['what\'s', new], [what, is, new],
        ['what\'s', going, on], ['what\'s', been, going, on], [what, have, you, been, up, to],
        ['you', ok], [you, okay], [you, alright], [you, there],
        [can, i, talk, to, you], [can, i, ask, you], [can, we, talk], [could, we, talk],
        [can, i, tell, you], [do, you, have, a, minute], [do, you, have, a, second],
        [got, a, minute], [got, a, second]
    ]),
    aeterna_has_phrase(Ws, P), !.

aeterna_info_question(Input) :-
    aeterna_words(Input, Ws),
    \+ aeterna_social_question(Input),
    (   aeterna_member(W, Ws),
        aeterna_memberchk(W, [what, where, who, whom, whose, when, which, why, how,
                              'what\'s', 'where\'s', 'who\'s', 'when\'s', 'why\'s', 'how\'s'])
    ->  true
    ;   Ws = [A|_],
        aeterna_memberchk(A, [does, did, is, was, were, are, has, have, had, will, would]),
        \+ ( aeterna_member(P, Ws), aeterna_memberchk(P, [you, i, we, me, us, your, my, our]) )
    ), !.


% ------------------------------------------------------- Intellectus speaking
%
% Intellectus may retell an entry Aeterna fetched in its own words, and may
% reply where no rule applies. Neither is said unless it passes here; then
% the rules' own wording is said, or nothing. A capital is a name only when
% its word is unknown too, so a second sentence may start with a word. The word lists and the tests
% are the training filter's (intellectus/sources/convert.py, passes_guard),
% so what it learned to say is what passes.

% aeterna_retelling_fits(+Entry, +Question, +Retold): no number and no name
% the entry and the question lack; every other word is theirs (by its stem)
% or one a retelling may add; no "I" or "we" they did not use; and not far
% longer than the entry.
aeterna_retelling_fits(Entry, Question, Retold) :-
    ag_tokens(Entry, Et), ag_tokens(Question, Qt), ag_tokens(Retold, Rt),
    Rt = [_|Later],
    aeterna_append(Et, Qt, St),
    ag_lowers(St, Sl), ag_norms(Sl, Known),
    \+ ( aeterna_member(W, Rt), ag_digit_in(W), \+ aeterna_memberchk(W, St) ),
    \+ ( aeterna_member(W, Later), ag_capital(W), W \== 'I', \+ aeterna_memberchk(W, St),
         aeterna_lower_atom(W, L), \+ ag_stop(L), \+ ag_allowed(L),
         ag_norm(L, N), \+ aeterna_memberchk(N, Known) ),
    \+ ( aeterna_member(W, Rt), aeterna_lower_atom(W, L), \+ ag_stop(L),
         ag_norm(L, N), \+ aeterna_memberchk(N, Known), \+ ag_allowed(L) ),
    \+ ( ag_lowers(Rt, Rl), ag_first_person(Rl), \+ ag_first_person(Sl) ),
    aeterna_length(Rt, NR), aeterna_length(Et, NE), NR =< 2 * NE + 12, !.

% aeterna_conversation_fits(+Earlier, +Turn, +Reply): one question, at most
% twenty words, no number, no "I" or "we" (it must not invent a life), and
% no name the conversation did not use.
aeterna_conversation_fits(Earlier, Turn, Reply) :-
    atom_codes(Reply, Cs0), aeterna_trim(Cs0, Cs),
    aeterna_append(Body, [0'?], Cs),
    \+ ( aeterna_member(C, Body), aeterna_memberchk(C, [0'?, 0'., 0'!]) ),
    ag_tokens(Reply, Rt), Rt = [_|Later], aeterna_length(Rt, N), N >= 3, N =< 20,
    \+ ( aeterna_member(W, Rt), ag_digit_in(W) ),
    ag_lowers(Rt, Rl), \+ ag_first_person(Rl),
    ag_tokens(Earlier, Et), ag_tokens(Turn, Tt), aeterna_append(Et, Tt, St),
    \+ ( aeterna_member(W, Later), ag_capital(W), \+ aeterna_memberchk(W, St) ), !.

ag_tokens(Text, Words) :-
    atom_codes(Text, Cs), aeterna_curly(Cs, Ss),
    aeterna_runs(Ss, aeterna_word_code, Runs), aeterna_atoms(Runs, Words).

ag_lowers([], []).
ag_lowers([W|Ws], [L|Ls]) :- aeterna_lower_atom(W, L), ag_lowers(Ws, Ls).

ag_norms([], []).
ag_norms([W|Ws], [N|Ns]) :- ag_norm(W, N), ag_norms(Ws, Ns).

% The stem: strip 's, ies (to y), es, s, ed or ing when three letters stay.
ag_norm(W, N) :-
    atom_codes(W, Cs0), ag_strip_quotes(Cs0, Cs),
    (   ag_suffix(Suf, Add), atom_codes(Suf, Sc), aeterna_append(Stem, Sc, Cs),
        aeterna_length(Stem, L), L >= 3, ag_suffix_fits(Suf, Stem)
    ->  atom_codes(Add, Ac), aeterna_append(Stem, Ac, Nc), atom_codes(N, Nc)
    ;   atom_codes(N, Cs)
    ).
ag_suffix('\'s', ''). ag_suffix(ies, y). ag_suffix(es, ''). ag_suffix(s, '').
ag_suffix(ed, ''). ag_suffix(ing, '').
% "es" only after s, x, z, ch or sh: "lakes" is "lake" + s.
ag_suffix_fits(es, Stem) :- !, aeterna_append(_, [C], Stem), aeterna_memberchk(C, [0's, 0'x, 0'z, 0'h]).
ag_suffix_fits(_, _).

ag_strip_quotes(Cs0, Cs) :-
    ( Cs0 = [0'\'|C1] -> true ; C1 = Cs0 ),
    ( aeterna_append(C2, [0'\'], C1) -> Cs = C2 ; Cs = C1 ).

ag_digit_in(W) :- atom_codes(W, Cs), aeterna_member(C, Cs), C >= 0'0, C =< 0'9, !.
ag_capital(W) :- atom_codes(W, [C|_]), C >= 0'A, C =< 0'Z.

ag_first_person(Ws) :-
    aeterna_member(W, Ws),
    aeterna_memberchk(W, [i, 'i\'m', 'i\'ve', 'i\'d', 'i\'ll', me, my, mine, myself, we, 'we\'re', our, us]), !.

ag_stop(W) :- aeterna_memberchk(W,
    [a, an, the, of, and, or, to, in, on, at, for, with, by, is, are, was, were, be, been, it, its, 'it\'s', this,
     that, these, those, as, from, but, so, if, then, than, you, he, she, they, them, his, her, their, do,
     does, did, have, has, had, not, no, yes, very, just, also, really, there, here, what, which, who,
     when, where, how, about, into, over, can, could, would, should, will, may, might, like, one, some, 'she\'s', 'he\'s',
     more, most, much, many]).

ag_allowed(W) :- aeterna_memberchk(W,
    [kind, kinds, type, sort, called, known, name, named, also, find, found, lives, live, living, eats,
     eat, eating, belongs, belong, family, order, simply, put, every, all, both, thing, things, one, ones,
     mostly, usually, often, generally, actually, basically, means, mean, refers, refer, word, part,
     group, member, members, other, another, such, same, either, well, indeed, fact, course, sure, yes,
     true, being]).

% ---------------------------------------------- however a question is worded
%
% Its frames ("what is X", "tell me about X", ...) are tried first. These
% catch what they miss: questions about the KINDS of a thing, and, last of
% all, any question or request that names something it knows.

% aeterna_kinds_reply(+Input, -Reply): "What types of bears are there?",
% "How many kinds of eagles do you know?", "Name some sorts of sharks.",
% "Which bears are there?". The kinds are the animals whose names end in
% the word (the zoology pack), else the taxonomy's kinds of it, less the
% young and the sexes (a cub is a bear, not a kind of bear). "What kind of
% animal is a koala?" asks something else, and is left alone.
aeterna_kinds_reply(Input, Reply) :-
    aeterna_words(Input, Ws),
    aeterna_kinds_asked(Ws, Thing),
    (   aeterna_word_forms(Thing, Forms),
        aeterna_keys_named(Forms, kind, Keys), Keys \= []
    ->  aeterna_describe(Keys, kind, Thing, [Reply|_])
    ;   Thing = [W], aeterna_word_forms([W], Fs), aeterna_member([C], Fs),
        aeterna_neighbours(C, Es),
        findall(K, ( aeterna_member(has_kind-K, Es), \+ aeterna_young_or_sex(K) ), Ks), Ks \= []
    ->  aeterna_kinds_listed(C, Ks, Reply)
    ), !.

aeterna_kinds_asked(Ws, Thing) :-
    (   aeterna_append(Front, [K, of|T], Ws), aeterna_kind_word(K),
        aeterna_kinds_front(Front)
    ;   Ws = [Wh|T], aeterna_memberchk(Wh, [which, what])
    ),
    aeterna_append(Thing, Tail, T), Thing \= [],
    \+ ( aeterna_member(W, Thing), aeterna_kinds_stop(W) ),
    aeterna_length(Thing, N), N =< 3,
    aeterna_kinds_tail(Tail), !.

aeterna_kind_word(W) :- aeterna_memberchk(W,
    [kinds, kind, types, type, sorts, sort, species, breeds, breed, varieties, variety]).

% What may come before "kinds of": a question word, a request, nothing.
aeterna_kinds_front([]).
aeterna_kinds_front(F) :- aeterna_append(_, [L], F), aeterna_memberchk(L,
    [what, which, many, some, the, all, any, different, other, name, list, there, know, are, of]).

aeterna_kinds_stop(W) :- aeterna_memberchk(W,
    [is, are, was, were, do, does, did, can, there, you, i, a, an, the, that, which, exist, exists]).

% What may follow the thing: the end, "are there", "exist", "do you know (of)".
aeterna_kinds_tail([]).
aeterna_kinds_tail([are, there|R]) :- aeterna_kinds_rest(R).
aeterna_kinds_tail([there, are|R]) :- aeterna_kinds_rest(R).
aeterna_kinds_tail([exist|R]) :- aeterna_kinds_rest(R).
aeterna_kinds_tail([do, you, know|R]) :- aeterna_kinds_rest(R).
aeterna_kinds_tail([can, you, name|R]) :- aeterna_kinds_rest(R).
aeterna_kinds_tail([are, you, aware, of]).
aeterna_kinds_rest([]).
aeterna_kinds_rest([of]).
aeterna_kinds_rest([in, the, world]).
aeterna_kinds_rest([about]).

aeterna_young_or_sex(W) :- aeterna_memberchk(W,
    [cub, calf, foal, colt, filly, puppy, pup, kitten, chick, lamb, kid, piglet, fawn, joey,
     duckling, gosling, cygnet, tadpole, larva, nymph, hatchling, fledgling, juvenile,
     bull, cow, mare, stallion, ram, ewe, hen, rooster, cock, boar, sow, doe, buck, drake,
     gander, vixen, jenny, jack, male, female]).

aeterna_kinds_listed(C, [K], Reply) :- !,
    aeterna_a_n(K, A),
    atomic_list_concat_(['The kind of ', C, ' I know of is ', A, ' ', K, '.'], Reply).
aeterna_kinds_listed(C, Ks, Reply) :-
    aeterna_length(Ks, N), aeterna_number_word(N, NW),
    aeterna_join_list(Ks, List),
    atomic_list_concat_(['I know of ', NW, ' kinds of ', C, ': ', List, '.'], Reply).

% aeterna_topic_reply(+Input, -Reply): the last resort before "I don't know
% that one". A question ("...?") or a request ("tell me something about
% bears") that names a thing it knows gets what Aeterna knows about it, however
% it is worded. The thing must be an animal of the zoology pack or a
% concrete thing (an organism, artifact, substance or food in the taxonomy,
% or a dictionary noun the taxonomy does not hold: "an aardvark is ..."),
% so "What day is it?" is not answered with a definition of "day". When the
% question asked something more ("Are bears dangerous?"), it says it
% cannot answer that, then what it knows. Not for a question about the
% user, about it, or about "it" or "this": what those mean is not its business to
% guess.
aeterna_topic_reply(Input, Reply) :-
    aeterna_words(Input, Ws),
    (   aeterna_ends_in_question(Input) ; aeterna_topic_request(Ws) ),
    \+ ( aeterna_member(W, Ws), aeterna_topic_unsafe(W) ),
    % "I" and "me" only in a request ("I'd like to learn about ...",
    % "tell me about ..."): "Do I look like a bear?" is about the user.
    (   aeterna_member(W, Ws), aeterna_memberchk(W, [i, me, 'i\'d']) -> aeterna_topic_request(Ws) ; true ),
    aeterna_you_only_asking(Ws),
    aeterna_topic(Ws, Thing, Rest),
    % A capitalised word of the thing next to a capitalised word that is not
    % part of it is part of a name: "When was Martin Luther King born?" is
    % not about kings ("Tell me about Polar Bears." still is about bears).
    \+ aeterna_topic_in_name(Input, Thing),
    aeterna_topic_known(Thing, [R0|_]),
    (   aeterna_topic_more(Rest)
    ->  aeterna_join_words(Thing, Typed),
        atomic_list_concat_(['I can\'t answer that exactly, but here is what I know about ', Typed, ': ', R0], Reply)
    ;   Reply = R0
    ), !.

aeterna_topic_in_name(Input, Thing) :-
    ag_tokens(Input, Ts),
    aeterna_append(_, [A, B|_], Ts), ag_capital(A), ag_capital(B),
    aeterna_lower_atom(A, La), aeterna_lower_atom(B, Lb),
    (   aeterna_topic_word(La, Thing), \+ aeterna_topic_word(Lb, Thing)
    ;   aeterna_topic_word(Lb, Thing), \+ aeterna_topic_word(La, Thing)
    ), !.
aeterna_topic_word(W, Thing) :- aeterna_memberchk(W, Thing), !.
aeterna_topic_word(W, Thing) :- ag_norm(W, N), aeterna_member(T, Thing), ag_norm(T, N), !.

aeterna_ends_in_question(Input) :-
    atom_codes(Input, Cs0), aeterna_trim(Cs0, Cs), aeterna_append(_, [0'?], Cs), !.

% "Tell me something about bears.", "Explain bears to me.", "I'd like to
% learn about bears.", "Please describe a koala."
aeterna_topic_request(Ws) :-
    aeterna_append(Front, [V|_], Ws), aeterna_memberchk(V,
        [tell, explain, describe, teach, show, give, share, inform]),
    aeterna_request_front(Front), !.
aeterna_topic_request(Ws) :-
    aeterna_append(_, [L, to, V|_], Ws), aeterna_memberchk(L, [like, love, want, wanted, wish, need]),
    aeterna_memberchk(V, [learn, know, hear, read]), !.
aeterna_request_front([]).
aeterna_request_front([please]).
aeterna_request_front([P, you]) :- aeterna_memberchk(P, [can, could, would, will]).
aeterna_request_front([P, you, please]) :- aeterna_memberchk(P, [can, could, would, will]).
aeterna_request_front([so]).
aeterna_request_front([now]).

aeterna_topic_unsafe(W) :- aeterna_memberchk(W,
    [it, this, that, these, those, today, tonight, tomorrow, yesterday, now, my, mine, your, yours,
     yourself, we, our, us, 'i\'m', 'i\'ve', 'you\'re', 'it\'s', 'that\'s']).

% "you" only as the one asked: "do you know", "can you tell me".
aeterna_you_only_asking(Ws) :-
    \+ ( aeterna_append(Before, [you|After], Ws),
         \+ ( aeterna_append(_, [B], Before), aeterna_memberchk(B, [do, can, could, would, will, did]),
              After = [V|_], aeterna_memberchk(V, [know, tell, explain, describe, give, say, show, teach,
                                                   name, list, share, think]) ) ).

% The longest run of words naming something it knows (at most three), the
% first such run when two are as long; Rest is the turn without it.
aeterna_topic(Ws, Thing, Rest) :-
    aeterna_member(N, [3, 2, 1]),
    aeterna_append(Before, T0, Ws), aeterna_list_of(N, Thing), aeterna_append(Thing, After, T0),
    \+ ( aeterna_member(W, Thing), aeterna_topic_filler(W) ),
    aeterna_topic_known(Thing, _), !,
    aeterna_append(Before, After, Rest).

% A list of N fresh variables (aeterna_length/2 would count, not build).
aeterna_list_of(0, []) :- !.
aeterna_list_of(N, [_|T]) :- N1 is N - 1, aeterna_list_of(N1, T).

aeterna_topic_known(Thing, Replies) :-
    (   Thing = [W], aeterna_concrete_word(W), aeterna_defined([W], Replies) -> true
    ;   aeterna_resolve(Thing, Keys, How), aeterna_describe(Keys, How, Thing, Replies)
    ).

aeterna_concrete_word(W) :-
    aeterna_word_forms([W], Forms), aeterna_member([F], Forms),
    (   aeterna_neighbours(F, _) -> aeterna_reaches_concrete(F, 8)
    ;   aeterna_definition(F, [D|_]), atom_codes(D, Dc),
        ( atom_codes('A ', A) ; atom_codes('An ', A) ), aeterna_append(A, _, Dc)
    ), !.

aeterna_reaches_concrete(C, _) :-
    aeterna_memberchk(C, [organism, animal, plant, artifact, substance, food]), !.
aeterna_reaches_concrete(C, D) :-
    D > 0, D1 is D - 1,
    aeterna_neighbours(C, Es), aeterna_member(isa-P, Es), aeterna_reaches_concrete(P, D1), !.

% Words that ask rather than name: they are not the topic, and they do not
% count as "something more" asked.
aeterna_topic_filler(W) :- ag_stop(W), !.
aeterna_topic_filler(W) :- aeterna_memberchk(W,
    [know, tell, explain, describe, teach, show, give, share, inform, learn, hear, read, say,
     me, please, anything, something, everything, info, information, fact, facts, thing, things,
     detail, details, regarding, concerning, any, all, kind, sort, bit, little, lot, little,
     want, wanted, like, love, wish, need, curious, wondering, wonder, interested, okay, ok, so,
     hey, hi, hello, well, now, then, again, else, quick, quickly, briefly, basics, overview,
     whats, 'what\'s', 'what\'re', 'who\'s', even, exactly, actually, really, generally,
     you, i, 'i\'d', 'i\'m', are, is, there, describe]).

aeterna_topic_more(Rest) :-
    aeterna_member(W, Rest), \+ aeterna_topic_filler(W), !.

% aeterna_retelling_entry(+Input, +Reply, -Entry): the entry a reply was
% fetched from, as Intellectus was trained to retell it: Lexi's definition
% as said, or the animal's fact line (aeterna_animal_context/2). Fails for
% a list of kinds, a full dictionary entry, or a reply that says it could
% not answer exactly: those are said as the rules word them.
aeterna_retelling_entry(Input, Reply, Entry) :-
    atom_codes(Reply, Rc),
    \+ ( ( atom_codes('I can\'t answer', P) ; atom_codes('I know of', P) ; atom_codes('The one I know of', P)
         ; atom_codes('The kind of', P) ), aeterna_append(P, _, Rc) ),
    aeterna_words(Input, Ws),
    (   aeterna_asked_thing(Ws, Thing) ; aeterna_topic(Ws, Thing, _) ),
    (   aeterna_defined(Thing, Rs), aeterna_memberchk(Reply, Rs) -> Entry = Reply
    ;   aeterna_resolve(Thing, [K], exact), aeterna_animal_context(K, Entry)
    ), !.

% aeterna_retelling_ok(+Entry, +Retold): Aeterna's check on a retelling.
% Only the ENTRY's words count as known, not the question's: a retelling of
% "Are bears dangerous?" may not take "dangerous" from it. And a list of
% the entry's ("continents: North America, Europe, Asia", under a one-word
% label) is named whole or
% by its first three items, never in part: "in North America and Europe"
% would say less than the entry, and mean something else.
aeterna_retelling_ok(Entry, Retold) :-
    aeterna_retelling_fits(Entry, '', Retold),
    aeterna_names_its_subject(Entry, Retold),
    \+ aeterna_person_as_it(Entry, Retold),
    aeterna_retold_runs(Entry, Retold),
    aeterna_retold_covers(Entry, Retold),
    \+ aeterna_run_together(Retold),
    \+ ( aeterna_entry_list(Entry, Items), aeterna_partial_list(Items, Retold) ), !.

% Each sentence of a retold sentence-entry is the entry's words in its order: every pair of
% neighbouring words is a pair in the entry, or one of them starts or
% joins a phrase ("It is", "the bird"). "is a small intelligent is
% warm-blooded" has "intelligent is", which the entry never says, and a
% sentence may not start in lower case.
aeterna_retold_runs(Entry, _) :-       % a list of fields is retold in new words
    atom_codes(Entry, Cs), atom_codes('Known about ', K), aeterna_append(K, _, Cs), !.
aeterna_retold_runs(Entry, Retold) :-
    aeterna_punct_tokens(Entry, Et0), ag_lowers(Et0, Et1), aeterna_unglue(Et1, Et),
    aeterna_punct_tokens(Retold, Rt0),
    \+ aeterna_lower_start(Rt0),
    ag_lowers(Rt0, Rt1), aeterna_unglue(Rt1, Rt),
    \+ ( aeterna_append(_, [A, B|_], Rt), \+ aeterna_pair_ok(Et, A, B) ).

aeterna_lower_start([T|_]) :- aeterna_lower_word(T), !.
aeterna_lower_start(Ts) :-
    aeterna_append(_, [S, T|_], Ts), aeterna_memberchk(S, ['.', '!', '?']), aeterna_lower_word(T), !.
aeterna_lower_word(T) :- atom_codes(T, [C|_]), C >= 0'a, C =< 0'z.

% Two clauses run together: "It is a bird in the bald eagle is a bird."
% has a second "is" with nothing to join it to the first (a comma, "and",
% "which", a full stop ...).
aeterna_run_together(Retold) :-
    aeterna_punct_tokens(Retold, Ts0), ag_lowers(Ts0, Ts1), aeterna_unglue(Ts1, Ts),
    aeterna_append(_, [V|Rest], Ts), aeterna_copula(V),
    aeterna_append(Between, [V2|_], Rest), aeterna_copula(V2),
    \+ ( aeterna_member(J, Between), aeterna_joiner(J) ), !.
aeterna_copula(W) :- aeterna_memberchk(W, [is, are, was, were]).
aeterna_joiner(W) :-
    aeterna_memberchk(W, ['.', ',', ';', ':', '!', '?', and, but, or, which, that, who, where, while,
                          because, so, if, when, than, as, also]).

% Words split at spaces, with the marks after a word as tokens of their
% own: "beak. is" -> [beak, '.', is].
aeterna_punct_tokens(Atom, Ts) :-
    atom_codes(Atom, Cs), aeterna_split_codes(Cs, 0' , Ws), aeterna_punct_words(Ws, Ts).
aeterna_punct_words([], []).
aeterna_punct_words([[]|Ws], Ts) :- !, aeterna_punct_words(Ws, Ts).
aeterna_punct_words([W|Ws], Ts) :-
    aeterna_peel_marks(W, Core, Marks),
    ( Core = [] -> Ts = Ms ; atom_codes(A, Core), Ts = [A|Ms] ),
    aeterna_mark_atoms(Marks, Ms, Rest), aeterna_punct_words(Ws, Rest).
aeterna_peel_marks(W, Core, Marks) :-
    (   aeterna_append(C0, [M], W), aeterna_memberchk(M, [0'., 0',, 0'!, 0'?, 0';, 0':])
    ->  aeterna_peel_marks(C0, Core, M0), aeterna_append(M0, [M], Marks)
    ;   Core = W, Marks = []
    ).
aeterna_mark_atoms([], R, R).
aeterna_mark_atoms([M|Ms], [A|As], R) :- atom_codes(A, [M]), aeterna_mark_atoms(Ms, As, R).

aeterna_unglue([], []).
aeterna_unglue(['it\'s'|Ts], [it, is|Us]) :- !, aeterna_unglue(Ts, Us).
aeterna_unglue(['she\'s'|Ts], [she, is|Us]) :- !, aeterna_unglue(Ts, Us).
aeterna_unglue(['he\'s'|Ts], [he, is|Us]) :- !, aeterna_unglue(Ts, Us).
aeterna_unglue([T|Ts], [T|Us]) :- aeterna_unglue(Ts, Us).

aeterna_pair_ok(_, A, _) :- aeterna_memberchk(A, ['.', ',', '!', '?', ';', ':']), !.
aeterna_pair_ok(_, _, B) :- aeterna_memberchk(B, ['.', ',', '!', '?', ';', ':']), !.
aeterna_pair_ok(Et, A, B) :- aeterna_append(_, [A, B|_], Et), !.
aeterna_pair_ok(_, A, _) :- aeterna_memberchk(A, [it, they, this, these, the, a, an, its, their, and, also, she, he]), !.
aeterna_pair_ok(_, _, B) :- aeterna_memberchk(B, [it, they, this, these, the, a, an, its, their, and, also, she, he]), !.

% A definition ("A whale is a marine mammal ...") is not retold without
% what it says the thing is: at least half the content words of its first
% sentence. "It is a kind of cetacean." leaves out the whale.
aeterna_retold_covers(Entry, Retold) :-
    (   aeterna_definition_first(Entry, Words)
    ->  ag_tokens(Retold, Rt0), ag_lowers(Rt0, Rt1), ag_norms(Rt1, Rt),
        findall(W, ( aeterna_member(W, Words), aeterna_memberchk(W, Rt) ), Got),
        aeterna_length(Words, N), aeterna_length(Got, M), 2 * M >= N
    ;   true
    ), !.

% The content words of a definition's first sentence, past "A whale is".
aeterna_definition_first(Entry, Words) :-
    aeterna_punct_tokens(Entry, Et0), ag_lowers(Et0, Et),
    Et = [D, _, Is | Rest], aeterna_memberchk(D, [a, an]), aeterna_memberchk(Is, [is, are]),
    ( aeterna_append(First, ['.'|_], Rest) -> true ; First = Rest ),
    findall(N, ( aeterna_member(W, First), \+ ag_stop(W), \+ aeterna_memberchk(W, [',', ';', ':']), ag_norm(W, N) ), Words),
    Words \= [].

% It says what it is about: its first sentence holds the entry's subject
% (the last word of "A polar bear is ..." or "Known about the polar bear"),
% or it opens with "It". "You find in arctic sea ice." names nothing.
aeterna_names_its_subject(Entry, Retold) :-
    atom_codes(Retold, Rc),
    (   aeterna_append(First, [0'.|_], Rc) -> true ; First = Rc ),
    atom_codes(F, First), ag_tokens(F, Ft0), ag_lowers(Ft0, Ft),
    (   Ft = [W0|_], aeterna_memberchk(W0, [it, 'it\'s'])
    ->  %  Not for a person: "It's called Lena." for "Your sister is called
        %  Lena." (a conversation with Aeterna, 2026-12-28).
        \+ ( aeterna_entry_subject(Entry, Head), aeterna_person_word(Head, _) )
    ;   %  "She" for a sister, "he" for a brother: the word says which.
        Ft = [W0|_], aeterna_pronoun_for(W0, Sex)
    ->  aeterna_entry_subject(Entry, Head), aeterna_person_word(Head, Sex)
    ;   aeterna_entry_subject(Entry, Head),
        aeterna_member(W, Ft), ag_norm(W, N), ag_norm(Head, N)
    ), !.

% A person is never "it", in any sentence of a retelling: "A doctor is a
% person qualified to practice medicine. Being a human, it is intelligent
% and bipedal." (a conversation with Aeterna, 2026-12-28). A person is what
% the entry says is human, or names by a word for a person.
aeterna_person_as_it(Entry, Retold) :-
    (   atom_codes(Entry, Ec), atom_codes('Like all humans,', H), aeterna_append(_, Tail, Ec), aeterna_append(H, _, Tail)
    ->  true
    ;   aeterna_entry_subject(Entry, Head), aeterna_person_word(Head, _)
    ),
    aeterna_punct_tokens(Retold, Rt0), ag_lowers(Rt0, Rt),
    ( aeterna_memberchk(it, Rt) ; aeterna_memberchk('it\'s', Rt) ), !.

% aeterna_retelling_pronoun(+Entry, +Retold, -Fixed): Intellectus's
% retelling with its opening "It" put right when the entry is about a person
% whose word says which: "It's called Lena." for "Your sister is called
% Lena." is "She's called Lena." The model does not know that a sister is a
% she; the rules do. Fails when there is nothing to put right.
aeterna_retelling_pronoun(Entry, Retold, Fixed) :-
    aeterna_entry_subject(Entry, Head), aeterna_person_word(Head, Sex), Sex \== unknown,
    atom_codes(Retold, Rc),
    atom_codes('It\'s', Its), atom_codes('It ', It),
    (   aeterna_append(Its, Rest, Rc) -> Old = its
    ;   aeterna_append(It, Rest0, Rc) -> Old = it, Rest = [0' |Rest0]
    ), !,
    aeterna_retold_pronoun(Sex, Old, New),
    atom_codes(New, Nc), aeterna_append(Nc, Rest, Fc), atom_codes(Fixed, Fc).

aeterna_retold_pronoun(female, its, 'She\'s').
aeterna_retold_pronoun(female, it, 'She').
aeterna_retold_pronoun(male, its, 'He\'s').
aeterna_retold_pronoun(male, it, 'He').

% Words for a person, whom "it" does not stand for, and whether the word
% says female, male or neither (a friend is "she" or "he").
aeterna_person_word(W, female) :-
    aeterna_memberchk(W, [sister, mother, mom, mum, wife, daughter, aunt, niece, girlfriend, grandmother,
                          grandma, fiancee, granddaughter, stepmother, stepsister]), !.
aeterna_person_word(W, male) :-
    aeterna_memberchk(W, [brother, father, dad, husband, son, uncle, nephew, boyfriend, grandfather,
                          grandpa, fiance, grandson, stepfather, stepbrother]), !.
aeterna_person_word(W, unknown) :-
    aeterna_memberchk(W, [friend, boss, partner, cousin, colleague, neighbour, neighbor, teacher,
                          doctor, child, kid, baby, roommate, coworker]).

aeterna_pronoun_for(she, female). aeterna_pronoun_for('she\'s', female).
aeterna_pronoun_for(he, male). aeterna_pronoun_for('he\'s', male).

aeterna_entry_subject(Entry, Head) :-
    atom_codes(Entry, Cs),
    (   atom_codes('Known about the ', K), aeterna_append(K, Rest, Cs)
    ->  aeterna_append(Before, [0':|_], Rest), \+ aeterna_memberchk(0':, Before),
        ( aeterna_append(Name, [0' , 0'(|_], Before) -> true ; Name = Before )
    ;   atom_codes(' is ', Is), aeterna_append(Name, Tail, Cs), aeterna_append(Is, _, Tail)
    ), !,
    atom_codes(N, Name), ag_tokens(N, Ws0), ag_lowers(Ws0, Ws),
    aeterna_append(_, [Head], Ws).

aeterna_entry_list(Entry, Items) :-
    atom_codes(Entry, Cs),
    aeterna_split_codes(Cs, 0';, Parts),
    aeterna_member(P, Parts),
    aeterna_append(Label0, [0':|L], P), \+ aeterna_memberchk(0':, L),
    aeterna_trim(Label0, Label), Label \= [], \+ aeterna_memberchk(0' , Label),   % "habitats", not "Known about the koala"
    aeterna_split_codes(L, 0',, Raw),
    aeterna_items(Raw, Items), Items = [_, _|_].

aeterna_items([], []).
aeterna_items([R|Rs], [I|Is]) :-
    aeterna_trim(R, T0),
    ( aeterna_append(T, [0'.], T0) -> true ; T = T0 ),
    aeterna_lower_codes(T, L), atom_codes(I, L), aeterna_items(Rs, Is).

aeterna_split_codes(Cs, Sep, [P|Ps]) :-
    (   aeterna_append(P, [Sep|Rest], Cs) -> aeterna_split_codes(Rest, Sep, Ps)
    ;   P = Cs, Ps = []
    ).

aeterna_partial_list(Items, Retold) :-
    atom_codes(Retold, Rc0), aeterna_lower_codes(Rc0, Rc),
    findall(I, ( aeterna_member(I, Items), aeterna_mentions(Rc, I) ), Named),
    Named \= [],
    aeterna_length(Items, N), aeterna_length(Named, M), M < N,
    \+ ( M >= 3, aeterna_first_n(3, Items, F3), aeterna_all_in(F3, Named) ).

% By the stem of its last word: "forests" names the item "forest".
aeterna_mentions(Rc, Item) :-
    atom_codes(Item, Ic),
    (   aeterna_append(_, Tail, Rc), aeterna_append(Ic, _, Tail) -> true
    ;   aeterna_append(Stem, [0's], Ic), Stem \= [], aeterna_append(_, Tail, Rc), aeterna_append(Stem, _, Tail)
    ), !.

aeterna_first_n(0, _, []) :- !.
aeterna_first_n(_, [], []) :- !.
aeterna_first_n(N, [X|Xs], [X|Ys]) :- N1 is N - 1, aeterna_first_n(N1, Xs, Ys).
aeterna_all_in([], _).
aeterna_all_in([X|Xs], L) :- aeterna_memberchk(X, L), aeterna_all_in(Xs, L).
