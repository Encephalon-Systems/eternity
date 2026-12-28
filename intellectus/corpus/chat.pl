% Intellectus corpus: two families written for this corpus on 28 December
% 2026, after a conversation with Aeterna that Intellectus misread.
%
% chat_questions: what a person asks the listener in conversation: whether
% it understands, what it remembers of them, what it knows about a topic,
% what it is, and what it meant. Intellectus read "Do you understand a word
% I am saying?" as "whether a word is a saying" and "Do you know who I am?"
% as "the person who I am". The reading speaks of the user as "you" and of
% Aeterna as "the listener", as the intent and indirect_requests families
% do.
%
% passage_people: a short life story and questions about it that name the
% person by a pronoun ("What did she do?") and ask with another form of the
% passage's verb ("Where did he move?" for "He moved to Oslo."). The answer
% is said as the reading family says it, with the sentence that supports
% it. The pronoun is the passage's own, never guessed from a name.
%
% Each family holds out whole wordings (Split heldout) besides the held-out
% words of lexicon.pl; no held-out wording is trained in any form. Every
% reading was checked by Encephalon's grammar engine; the two fixed
% sentences shared with other families ("It expects a yes or a no.", "It is
% not a question about whether the listener is able to.") are refused by it,
% an engine gap, and kept as those families have them.

% ============================================================================
% chat_questions
% ============================================================================

% What a question may open with in training; the held-out wordings are
% asked bare.
ic_cq_lead([]).
ic_cq_lead([so, ',']).
ic_cq_lead([hey, ',']).
ic_cq_lead([okay, ',']).

% ic_cq_yes_no(Split, Question, Clause): "The question asks whether
% Clause. It expects a yes or a no."
ic_cq_yes_no(train,   [do, you, understand, me], [the, listener, understands, you]).
ic_cq_yes_no(train,   [do, you, understand, what, 'I', say], [the, listener, understands, what, you, say]).
ic_cq_yes_no(train,   [do, you, understand, what, 'I', mean], [the, listener, understands, what, you, mean]).
ic_cq_yes_no(train,   [do, you, understand, anything, 'I', say], [the, listener, understands, what, you, say]).
ic_cq_yes_no(train,   [do, you, understand, what, 'I', am, saying], [the, listener, understands, what, you, are, saying]).
ic_cq_yes_no(heldout, [do, you, understand, a, word, 'I', am, saying], [the, listener, understands, what, you, are, saying]).
ic_cq_yes_no(train,   [can, you, understand, me], [the, listener, can, understand, you]).
ic_cq_yes_no(heldout, [can, you, hear, me], [the, listener, can, hear, you]).
ic_cq_yes_no(train,   [can, you, read, what, 'I', write], [the, listener, can, read, what, you, write]).
ic_cq_yes_no(train,   [are, you, listening], [the, listener, is, listening]).
ic_cq_yes_no(train,   [are, you, following, me], [the, listener, is, following, you]).
ic_cq_yes_no(train,   [did, you, understand, that], [the, listener, understood, that]).
ic_cq_yes_no(train,   [does, that, make, sense, to, you], [that, makes, sense, to, the, listener]).
ic_cq_yes_no(train,   [do, you, know, who, 'I', am], [the, listener, knows, who, you, are]).
ic_cq_yes_no(train,   [do, you, know, my, name], [the, listener, knows, your, name]).
ic_cq_yes_no(train,   [do, you, remember, my, name], [the, listener, remembers, your, name]).
ic_cq_yes_no(train,   [do, you, remember, me], [the, listener, remembers, you]).
ic_cq_yes_no(train,   [do, you, remember, what, 'I', told, you], [the, listener, remembers, what, you, told, it]).
ic_cq_yes_no(heldout, [do, you, recall, what, 'I', said], [the, listener, recalls, what, you, said]).
ic_cq_yes_no(train,   [are, you, a, person], [the, listener, is, a, person]).
ic_cq_yes_no(train,   [are, you, a, robot], [the, listener, is, a, robot]).
ic_cq_yes_no(train,   [are, you, alive], [the, listener, is, alive]).
ic_cq_yes_no(train,   [do, you, have, feelings], [the, listener, has, feelings]).
ic_cq_yes_no(train,   [do, you, dream], [the, listener, dreams]).
ic_cq_yes_no(train,   [can, you, learn], [the, listener, is, able, to, learn]).
ic_cq_yes_no(train,   [can, you, remember, things], [the, listener, is, able, to, remember, things]).
ic_cq_yes_no(heldout, [can, you, think], [the, listener, is, able, to, think]).

% ic_cq_asks(Split, Question, What): "The question asks What."
ic_cq_asks(train,   [what, is, my, name], [for, your, name]).
ic_cq_asks(train,   [who, am, 'I'], [who, you, are]).
ic_cq_asks(train,   [what, did, 'I', just, say], [what, you, just, said]).
ic_cq_asks(train,   [what, do, you, know, about, me], [what, the, listener, knows, about, you]).
ic_cq_asks(heldout, [what, have, you, learned, about, me], [what, the, listener, has, learned, about, you]).
ic_cq_asks(train,   [what, are, you], [what, the, listener, is]).
ic_cq_asks(train,   [who, are, you], [who, the, listener, is]).
ic_cq_asks(train,   [who, made, you], [who, made, the, listener]).
ic_cq_asks(train,   [how, do, you, work], [for, the, way, the, listener, works]).
ic_cq_asks(train,   [what, do, you, like, to, do], [what, the, listener, likes, to, do]).
ic_cq_asks(train,   [how, are, you], [how, the, listener, is]).
ic_cq_asks(heldout, [how, are, you, feeling, today], [how, the, listener, is, feeling, today]).
ic_cq_asks(train,   [how, old, are, you], [for, the, 'listener\'s', age]).
ic_cq_asks(train,   [where, do, you, live], [where, the, listener, lives]).
ic_cq_asks(train,   [what, do, you, mean], [what, the, listener, means]).
ic_cq_asks(train,   [what, did, you, mean, by, that], [what, the, listener, meant, by, that]).
ic_cq_asks(train,   [why, do, you, say, that], [why, the, listener, says, that]).
ic_cq_asks(heldout, [why, did, you, say, that], [why, the, listener, said, that]).

% ic_cq_request(Split, Question, Act): "This is a polite request for the
% listener to Act. It is not a question about whether the listener is able
% to." (as in indirect_requests).
ic_cq_request(train,   [can, you, say, that, again], [say, that, again]).
ic_cq_request(train,   [could, you, explain, that], [explain, that]).
ic_cq_request(heldout, [would, you, repeat, that], [repeat, that]).
ic_cq_request(train,   [can, you, tell, me, more], [tell, you, more]).
ic_cq_request(train,   [could, you, speak, more, slowly], [speak, more, slowly]).
ic_cq_request(train,   [can, you, help, me], [help, you]).

% Topics a question may be about: many things, or a pursuit.
ic_cq_topic(train, T) :-
    ic_member(T, [whales, dogs, cats, birds, horses, trees, rivers, mountains, stars, planets, volcanoes,
                  oceans, music, history, science, books, trains, bridges, castles, deserts, insects,
                  clouds, chess, football, painting, cooking, gardens, robots, computers, bees]).
ic_cq_topic(heldout, T) :- ic_member(T, [comets, glaciers, lighthouses, poetry]).

% ic_cq_topic_frame(Split, Kind, Question(T), Reading(T)): Kind is asks or
% yes_no.
ic_cq_topic_frame(train,   asks,   [what, can, you, tell, me, about, T], [what, the, listener, knows, about, T], T).
ic_cq_topic_frame(train,   asks,   [what, do, you, know, about, T], [what, the, listener, knows, about, T], T).
ic_cq_topic_frame(train,   yes_no, [do, you, know, anything, about, T], [the, listener, knows, anything, about, T], T).
ic_cq_topic_frame(heldout, yes_no, [is, there, anything, you, can, tell, me, about, T],
                  [the, listener, can, tell, you, anything, about, T], T).
ic_cq_topic_frame(train,   asks,   [what, do, you, think, about, T], [for, the, 'listener\'s', opinion, of, T], T).
ic_cq_topic_frame(train,   yes_no, [do, you, like, T], [the, listener, likes, T], T).
ic_cq_topic_frame(heldout, yes_no, [are, you, a, fan, of, T], [the, listener, likes, T], T).

% What the user told the listener about.
ic_cq_told(train, K) :- ic_member(K, [sister, brother, job, dog, mother, father, friend, plans, house, trip]).
ic_cq_told(heldout, K) :- ic_member(K, [cousin, garden]).

% The listener's favourites.
ic_cq_favourite(train, F) :- ic_member(F, [colour, animal, book, song, food, season]).
ic_cq_favourite(heldout, number).

ic_cq_reading(yes_no, Clause, Rd) :-
    ic_append_all([[the, question, asks, whether], Clause, ['.', it, expects, a, yes, or, a, no, '.']], Rd).
ic_cq_reading(asks, What, Rd) :- ic_append_all([[the, question, asks], What, ['.']], Rd).
ic_cq_reading(request, Act, Rd) :-
    ic_append_all([[this, is, a, polite, request, for, the, listener, to], Act,
                   ['.', it, is, not, a, question, about, whether, the, listener, is, able, to, '.']], Rd).

% One question, unled: its split, kind, words and reading's words.
ic_cq_item(S, yes_no, Q, C) :- ic_cq_yes_no(S, Q, C).
ic_cq_item(S, asks, Q, W) :- ic_cq_asks(S, Q, W).
ic_cq_item(S, request, Q, A) :- ic_cq_request(S, Q, A).
ic_cq_item(S, Kind, Q, R) :-
    ic_cq_topic_frame(S1, Kind, Q, R, T), ic_cq_topic(S2, T),
    ( S1 == heldout -> S = heldout ; S = S2 ).
ic_cq_item(S, asks, [what, did, 'I', tell, you, about, my, K], [what, you, told, the, listener, about, your, K]) :-
    ic_cq_told(S, K).
ic_cq_item(S, asks, [what, is, your, favourite, F], [for, the, 'listener\'s', favourite, F]) :-
    ic_cq_favourite(S, F).

% A trained question is asked with each lead; a held-out one bare.
ic_ex(chat_questions, S, [], In, Rd) :-
    ic_cq_item(S, Kind, Q, R),
    (   S == train -> ic_cq_lead(L) ; L = [] ),
    ic_append_all([L, Q, ['?']], In),
    ic_cq_reading(Kind, R, Rd).

% ============================================================================
% passage_people
% ============================================================================

ic_pp_thing([school, bakery, clinic, library, newspaper, choir, theatre, workshop]).
ic_pp_year(H, Base, Span, Y) :- N is Base + H mod Span, number_codes(N, Cs), atom_codes(Y, Cs).

% ic_pp_story(N1, N2, P, Job, Born, Moved, Other, Thing, Y1, Y2, Y3): N1's
% life; P is the passage's pronoun for N1 (she or he, by the hash, so it
% says nothing of the name); Other is a city N1 never moved to.
ic_pp_story(N1, N2, P, Job, Born, Moved, Other, Thing, Y1, Y2, Y3) :-
    ic_pair(N1, N2),
    ic_hash([N1, N2, life], 0, H),
    ( H mod 2 =:= 0 -> P = she ; P = he ),
    ic_rd_job(Js), ic_rd_pick(Js, H, Job),
    ic_rd_city(Cs), H2 is H // 7, ic_rd_pick(Cs, H2, Born),
    H3 is H2 + 2, ic_rd_pick(Cs, H3, Moved),
    H4 is H2 + 4, ic_rd_pick(Cs, H4, Other),
    ic_pp_thing(Ts), H5 is H // 13, ic_rd_pick(Ts, H5, Thing),
    ic_pp_year(H, 1921, 40, Y1),
    atom_codes(Y1, Y1c), number_codes(Y1n, Y1c),
    H6 is H // 17, Y2n is Y1n + 20 + H6 mod 9, number_codes(Y2n, Y2c), atom_codes(Y2, Y2c),
    H7 is H // 19, Y3n is Y2n + 3 + H7 mod 6, number_codes(Y3n, Y3c), atom_codes(Y3, Y3c).

% ic_pp_passage(Version, ..., Sentences, Was, Born, Moved, Opened): the
% passage and the sentence that supports each fact.
ic_pp_passage(plain, N1, N2, P, Job, Born, Moved, Thing, Y1, Y2, Y3,
              [S1, S2, S3, S4], S1, S2, S3, S4) :-
    S1 = [N1, was, a_n, Job, '.'],
    S2 = [P, was, born, in, Born, in, Y1, '.'],
    S3 = [P, moved, to, Moved, in, Y2, '.'],
    S4 = [in, Y3, ',', P, opened, a_n, Thing, there, with, N2, '.'].
ic_pp_passage(fronted, N1, N2, P, Job, Born, Moved, Thing, Y1, Y2, Y3,
              [S1, S2, S3], S1, S1, S2, S3) :-
    S1 = [N1, ',', a_n, Job, ',', was, born, in, Born, in, Y1, '.'],
    S2 = [in, Y2, ',', P, moved, to, Moved, '.'],
    S3 = [P, and, N2, opened, a_n, Thing, there, in, Y3, '.'].

% A question, its answer, the sentence that supports it (none: no quote),
% and its split.
ic_pp_qa(N1, N2, P, Job, Born, Moved, Other, Thing, Y1, Y2, Y3, Was, BornS, MovedS, Opened, Q, A, Ev, S) :-
    (   Q = [what, did, P, do, '?'], A = [P, was, a_n, Job], Ev = Was, S = train
    ;   Q = [who, was, P, '?'], A = [N1, ',', a_n, Job], Ev = Was, S = heldout
    ;   Q = [where, was, P, born, '?'], A = [in, Born], Ev = BornS, S = train
    ;   Q = [when, was, P, born, '?'], A = [in, Y1], Ev = BornS, S = train
    ;   Q = [where, did, P, move, '?'], A = [to, Moved], Ev = MovedS, S = train
    ;   Q = [when, did, P, move, to, Moved, '?'], A = [in, Y2], Ev = MovedS, S = train
    ;   Q = [did, P, move, to, Other, '?'], A = [no, ',', to, Moved], Ev = MovedS, S = train
    ;   Q = [what, did, P, open, '?'], A = [a_n, Thing], Ev = Opened, S = train
    ;   Q = [who, did, P, open, the, Thing, with, '?'], A = [with, N2], Ev = Opened, S = train
    ;   Q = [when, did, P, open, the, Thing, '?'], A = [in, Y3], Ev = Opened, S = heldout
    ;   Q = [where, was, N1, born, '?'], A = [in, Born], Ev = BornS, S = train
    ;   Q = [was, P, married, '?'], A = [the, passage, does, not, say], Ev = none, S = train
    ;   Q = [how, many, children, did, P, have, '?'], A = [the, passage, does, not, say], Ev = none, S = heldout
    ).

ic_ex(passage_people, S, Ctx, Q, Rd) :-
    ic_pp_story(N1, N2, P, Job, Born, Moved, Other, Thing, Y1, Y2, Y3),
    ic_member(V, [plain, fronted]),
    ic_pp_passage(V, N1, N2, P, Job, Born, Moved, Thing, Y1, Y2, Y3, Ss, Was, BornS, MovedS, Opened),
    ic_append_all(Ss, Ctx),
    ic_pp_qa(N1, N2, P, Job, Born, Moved, Other, Thing, Y1, Y2, Y3, Was, BornS, MovedS, Opened, Q, A, Ev, S),
    (   Ev == none
    ->  ic_append(A, ['.'], Rd)
    ;   ic_append_all([A, ['.', the, passage, says, ':', q_open], Ev, [q_close]], Rd)
    ).
