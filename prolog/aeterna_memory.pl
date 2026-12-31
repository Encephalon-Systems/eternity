% What the user tells Aeterna, about themselves and about other things, kept
% as facts by its rules and in its save file. An extension (not a port of
% Lexi): its own file and its own cases (tests/aeterna_memory_cases.pl).
%
% Rules keep the facts: every answer about them is worked out here, and says
% where it came from ("You told me ..."). Intellectus may learn to read and
% retell them (Discere trains an adapter between sessions, kept in its own
% file), but it never holds a fact: what it says is checked against the
% fact's entry (aeterna_memory_entry/2) like any other retelling.
%
% A fact is aeterna_memory_fact(Subject, Relation, Value, Said), all atoms:
%   Subject   user; topic:<word> or name:<Name> for a thing the user taught
%             it; mine:<thing> for one of theirs with no name ("my brother");
%   Relation  fav:<thing> (favourite), named:<thing>, my:<thing>, lives_in,
%             from, born_in, is_a, likes, dislikes, has, is (a topic);
%   Value     as typed ("Rex", "Paris", "a small wallaby");
%   Said      the entry, as Intellectus retells it and Aeterna's guard
%             checks it: in the second person ("Your dog is called Rex."),
%             since it is said to the user, whose words "you" and "your"
%             must be the entry's own for a retelling to use them.
% Single-valued relations are replaced by a new value; likes, dislikes, has
% and is_a accumulate ("I'm a teacher.", "I'm a vegetarian."), and liking a
% thing undoes disliking it.
%
% A fact about the user is kept only when its value is a plain phrase it
% can say back (amem_value/3): one with a clause in it ("my wife but I hate
% mornings") or true only for now ("a bit tired today") is not kept, and
% the turn goes on to the other rules. The user's "my wife" is kept as
% "your wife", as it says it.
%
% Requires unicode.pl, aeterna.pl, aeterna_definitions.pl,
% aeterna_knowledge.pl, aeterna_concepts.pl and aeterna_user.pl. Portable
% ISO Prolog.

:- dynamic(aeterna_memory_fact/4).
% Whom or what the last fact was about, for "He lives in Ohio." after it.
:- dynamic(amem_recent/1).

% Everything forgotten (a fresh save file, :clear of memory, the tests).
aeterna_memory_forget :- retractall(aeterna_memory_fact(_, _, _, _)), retractall(amem_recent(_)).

% From the save file.
aeterna_memory_restore(S, R, V, Said) :- amem_store(S, R, V, Said).

% For the save file: every fact, as Subject TAB Relation TAB Value TAB Said.
aeterna_memory_lines(Lines) :-
    findall(L, ( aeterna_memory_fact(S, R, V, Said),
                 atomic_list_concat_([S, '\t', R, '\t', V, '\t', Said], L) ), Lines).

amem_store(S, R, V, Said) :-
    (   amem_multi(R)
    ->  retractall(aeterna_memory_fact(S, R, V, _)),
        ( amem_opposite(R, O) -> retractall(aeterna_memory_fact(S, O, V, _)) ; true )
    ;   retractall(aeterna_memory_fact(S, R, _, _))
    ),
    assertz(aeterna_memory_fact(S, R, V, Said)).

amem_multi(likes). amem_multi(dislikes). amem_multi(has). amem_multi(is_a). amem_multi(also). amem_multi(line).
% What depends on what (aeterna_depends.pl): several things each.
amem_multi(R) :- atom(R), aeterna_member(P, ['does:', 'stopped:', 'kept:']), amem_after(P, R, _), !.
amem_multi(seen). amem_multi(needs). amem_multi(needs_not).
amem_opposite(likes, dislikes). amem_opposite(dislikes, likes).

% ------------------------------------------------------------ hearing facts

% aeterna_memory_hear(+Input, -Ack): the turn tells it a fact; it is kept,
% and Ack is what it says ('' when the turn's own reply should stand, as
% for "I love rowing.", which a plan answers). Fails when no fact is told.
aeterna_memory_hear(Input, _) :-
    amem_question(Input), amem_tokens(Input, _, Ws), amq_asked_about(Ws), fail.
% What depends on what (aeterna_depends.pl, when loaded) reads its own
% shapes first: "The restaurant stopped serving chili."
aeterna_memory_hear(Input, Ack) :-
    \+ amem_question(Input),
    catch(aeterna_depends_first(Input, Ack), error(existence_error(procedure, _), _), fail), !.
aeterna_memory_hear(Input, Ack) :-
    \+ amem_question(Input),
    aeterna_sentences(Input, Ss0),
    amem_appositions(Ss0, [First|More]),
    (   amem_hear_one(First, S, Ack0) -> true
        %  Something else is said: "he" is no longer whom the last fact was about.
    ;   amem_tokens(First, _, Fw), \+ amq_pronoun_lead(Fw, _, _), retractall(amem_recent(_)), fail
    ),
    amem_hear_more(More, S, Extra),
    amem_ack_more(Ack0, Extra, Ack), !.
% Anything else said to do something (aeterna_depends.pl, when loaded):
% "The restaurant serves chili.", "They stopped serving chili."
aeterna_memory_hear(Input, Ack) :-
    \+ amem_question(Input),
    catch(aeterna_depends_hear(Input, Ack), error(existence_error(procedure, _), _), fail), !.

% "My sister Lena lives in Toronto.": the name beside "my sister" is a
% fact of its own, so it is heard as "My sister is called Lena. Lena lives
% in Toronto." (a conversation with Aeterna, 2026-12-28).
amem_appositions([], []).
amem_appositions([S|Ss], Out) :-
    (   amem_apposition(S, S1, S2) -> Out = [S1, S2|Rest] ; Out = [S|Rest] ),
    amem_appositions(Ss, Rest).
amem_apposition(Sentence, S1, S2) :-
    amem_tokens(Sentence, Ts, Ws),
    Ws = [my, N|_], Ts = [My, Tn|T2],
    \+ amem_capitalised(Tn), \+ aeterna_memberchk(N, [name, names, own, favourite, favorite, new, old]),
    amem_place(T2, Name, After), Name = [_|_], After = [A|_],
    \+ amem_capitalised(A), \+ aeterna_lower_atom(A, and),
    aeterna_join_words([My, Tn, is, called|Name], J1), atomic_list_concat_([J1, '.'], S1),
    (   amem_kin_pronoun(N, P) -> T3 = [P|After] ; aeterna_append(Name, After, T3) ),
    aeterna_join_words(T3, J2), atomic_list_concat_([J2, '.'], S2).

% Whom "she" or "he" means, when the word says: "my sister Lena ... She".
amem_kin_pronoun(N, 'She') :-
    aeterna_memberchk(N, [sister, mother, mom, mum, wife, daughter, aunt, niece, girlfriend, grandmother,
                          grandma, stepmother, stepsister, granddaughter]), !.
amem_kin_pronoun(N, 'He') :-
    aeterna_memberchk(N, [brother, father, dad, husband, son, uncle, nephew, boyfriend, grandfather,
                          grandpa, stepfather, stepbrother, grandson]).

amem_hear_one(Sentence, user, Ack) :-
    amem_tokens(Sentence, Ts, Ws),
    (   amem_several(Ws, Ts, Ack) -> true
    ;   amem_moved(Ws, Ts, Ack) -> true
    ;   amem_no_longer(Ws, Ts, Ack)
    ), !, retractall(amem_recent(_)).
amem_hear_one(Sentence, About, Ack) :-
    amem_tokens(Sentence, Ts, Ws),
    amem_fact(Ws, Ts, S, R, V), !,
    amem_said(S, R, V, Said),
    amem_store(S, R, V, Said),
    amq_fact_about(S, R, V, About), amq_now_about(About),
    amem_ack(S, R, V, Ack).
% "Rex lives in Ohio.", "My brother has a boat."; "He lives in Ohio." after
% a fact about Rex.
amem_hear_one(Sentence, S, Ack) :-
    amq_told_about(Sentence, S, Said),
    amq_store_also(S, Said), amq_now_about(S),
    amq_clause(S, Said, How, Clause),
    (   How = named -> atomic_list_concat_(['Thank you. I\'ll remember that ', Clause, '.'], Ack)
    ;   amq_shown(S, N), atomic_list_concat_(['Thank you. I\'ll remember that about ', N, ': ', Clause, '.'], Ack)
    ).

% "I have a cat and a dog.", "I'm a teacher and a mother.": each is kept.
amem_several(Ws, Ts, Ack) :-
    aeterna_member(R-Lead, [has-[i, have], is_a-['i\'m'], is_a-[i, am]]),
    aeterna_append(Lead, Rest, Ws), !,
    aeterna_length(Lead, N), amem_drop(N, Ts, Rt),
    amem_items(Rest, Rt, R, Vs), Vs = [_, _|_],
    amem_store_all(Vs, R),
    amem_with_articles(Vs, As), aeterna_join_list(As, L),
    ( R = has -> Verb = 'have ' ; Verb = 'are ' ),
    atomic_list_concat_(['I\'ll remember that you ', Verb, L, '.'], Ack).

amem_items([A|Ws], [_|Ts], R, [V|Vs]) :-
    aeterna_memberchk(A, [a, an]),
    aeterna_append(Thing, After, Ws), amem_thing(Thing), amem_item_end(After),
    \+ ( aeterna_member(C, Thing), aeterna_memberchk(C, [called, named]) ),
    aeterna_length(Thing, N), amem_take(N, Ts, Vt), aeterna_join_words(Vt, V0),
    amem_value(R, V0, V),
    amem_drop(N, Ts, Ts1),
    (   After = [] -> Vs = []
    ;   After = [and|W2] -> Ts1 = [_|T2], amem_items(W2, T2, R, Vs)
    ;   amem_items(After, Ts1, R, Vs)
    ), !.
amem_item_end([]).
amem_item_end([and, A|_]) :- aeterna_memberchk(A, [a, an]).
amem_item_end([A|_]) :- aeterna_memberchk(A, [a, an]).

amem_store_all([], _).
amem_store_all([V|Vs], R) :- amem_said(user, R, V, Said), amem_store(user, R, V, Said), amem_store_all(Vs, R).
amem_with_articles([], []).
amem_with_articles([V|Vs], [W|Ws]) :- aeterna_a_n(V, A), atomic_list_concat_([A, ' ', V], W), amem_with_articles(Vs, Ws).

% "I moved to Rome.", "I've just moved to New York last week.": a place by
% its capitals, with nothing after it but when.
amem_moved(Ws, Ts, Ack) :-
    (   Ws = [i|W1], N0 = 1 ; Ws = ['i\'ve'|W1], N0 = 1 ; Ws = [i, have|W1], N0 = 2 ),
    (   W1 = [J, moved, to|_], aeterna_memberchk(J, [just, recently, now]) -> N is N0 + 3
    ;   W1 = [moved, to|_], N is N0 + 2
    ), !,
    amem_drop(N, Ts, Tt), amem_place(Tt, Pt, After), Pt \= [],
    amem_lowers(After, Al), amem_only_when(Al),
    aeterna_join_words(Pt, V),
    amem_said(user, lives_in, V, Said), amem_store(user, lives_in, V, Said),
    amem_ack(user, lives_in, V, Ack).
amem_place([T|Ts], [T|Ps], After) :- amem_capitalised(T), \+ aeterna_lower_atom(T, i), !, amem_place(Ts, Ps, After).
amem_place(After, [], After).
amem_only_when([]).
amem_only_when([W|Ws]) :-
    aeterna_memberchk(W, [last, this, a, few, two, three, week, weeks, month, months, year, years, day, days, ago,
                          yesterday, recently, today, now, in, january, february, march, april, may, june, july,
                          august, september, october, november, december, spring, summer, autumn, winter, fall]),
    amem_only_when(Ws).

% "I don't live in Oslo any more.", "I'm not a teacher.", "I no longer have
% a dog.": what it was told is taken back. Fails when it was not told it.
amem_no_longer(Ws0, Ts0, Ack) :-
    amem_drop_any_more(Ws0, Ts0, Ws, Ts),
    amem_taken_back(Ws, Lead, R),
    aeterna_append(Lead, [_|_], Ws), aeterna_length(Lead, N), amem_drop(N, Ts, Vt),
    aeterna_join_words(Vt, V0), amem_swap_value(V0, V1), aeterna_lower_atom(V1, L),
    amem_fact_value(R, L, V), !,
    retractall(aeterna_memory_fact(user, R, V, _)),
    amem_user_sentence(second, R, V, S0), amem_uncap(S0, S),
    atomic_list_concat_(['Thank you. I no longer have it that ', S], Ack).

amem_drop_any_more(Ws0, Ts0, Ws, Ts) :-
    (   aeterna_member(E, [[anymore], [any, more], [any, longer], [now]]), aeterna_append(Ws, E, Ws0)
    ->  aeterna_length(Ws, N), amem_take(N, Ts0, Ts)
    ;   Ws = Ws0, Ts = Ts0
    ).
amem_taken_back(Ws, Lead, R) :-
    aeterna_member(Lead-R, [
        [i, 'don\'t', live, in]-lives_in, [i, do, not, live, in]-lives_in, [i, no, longer, live, in]-lives_in,
        ['i\'m', not, a]-is_a, ['i\'m', not, an]-is_a, [i, am, not, a]-is_a, [i, am, not, an]-is_a,
        ['i\'m', no, longer, a]-is_a, ['i\'m', no, longer, an]-is_a, [i, am, no, longer, a]-is_a, [i, am, no, longer, an]-is_a,
        [i, 'don\'t', have, a]-has, [i, 'don\'t', have, an]-has, [i, no, longer, have, a]-has, [i, no, longer, have, an]-has]),
    aeterna_append(Lead, _, Ws).

% The sentences after the first: one that goes on about a taught subject
% ("It enables you to understand English.") is kept with it, in its words
% ("It enables me to ..."); another fact is heard as itself; anything else
% is passed over. Extra is what to add to the acknowledgement.
amem_hear_more([], _, []).
amem_hear_more([Sn|Ss], S, Extra) :-
    (   S \= user, amem_follow(Sn, Said)
    ->  amq_store_also(S, Said), amem_uncap(Said, Lc), Extra = [that(Lc)|Rest]
    ;   amem_hear_one(Sn, _, A), A \= ''
    ->  Extra = [ack(A)|Rest]
    ;   Extra = Rest
    ),
    amem_hear_more(Ss, S, Rest).

amem_ack_more(Ack, [], Ack) :- !.
amem_ack_more(Ack0, Extra, Ack) :-
    amem_thats(Extra, Ts, Others),
    (   Ts = [] -> A1 = Ack0
    ;   atom_codes(Ack0, Cs), aeterna_append(Body, [0'.], Cs), atom_codes(B, Body),
        aeterna_join_list(Ts, L0), amem_no_stop(L0, L),
        atomic_list_concat_([B, ', and that ', L, '.'], A1)
    ),
    amem_join_acks([A1|Others], Ack).

amem_no_stop(A, B) :- atom_codes(A, Cs), ( aeterna_append(Bs, [0'.], Cs) -> atom_codes(B, Bs) ; B = A ).

amem_thats([], [], []).
amem_thats([that(T)|Xs], [T1|Ts], Os) :- !,
    ( atom_codes(T, Cs), aeterna_append(B, [0'.], Cs) -> atom_codes(T1, B) ; T1 = T ),
    amem_thats(Xs, Ts, Os).
amem_thats([ack(A)|Xs], Ts, [A|Os]) :- amem_thats(Xs, Ts, Os).

amem_join_acks([A], A) :- !.
amem_join_acks([A|As], J) :- amem_join_acks(As, R), atomic_list_concat_([A, ' ', R], J).

% A sentence about the subject just taught: it opens with its pronoun.
amem_follow(Sentence, Said) :-
    \+ amem_question(Sentence),
    amem_tokens(Sentence, Ts, Ws),
    Ws = [P|_], aeterna_memberchk(P, [it, they, he, she, 'it\'s', 'they\'re', 'he\'s', 'she\'s']),
    aeterna_length(Ws, N), N >= 3, N =< 16,
    \+ amq_sad(Ws),
    amem_swap_persons(Ts, Ts1),
    aeterna_join_words(Ts1, J), atomic_list_concat_([J, '.'], S0), aeterna_capital(S0, Said).

% The user's point of view to Aeterna's: "you" is Aeterna, "I" the user.
amem_swap_persons([], []).
amem_swap_persons([T|Ts], [U|Us]) :-
    aeterna_lower_atom(T, L),
    ( amem_swap(L, U0) -> U = U0 ; U = T ),
    amem_swap_persons(Ts, Us).
amem_swap(you, me). amem_swap(your, my). amem_swap(yours, mine). amem_swap(yourself, myself).
amem_swap(i, you). amem_swap(me, you). amem_swap(my, your). amem_swap(mine, yours). amem_swap(myself, yourself).

% Lower-case words Ws and the same words as typed, Ts.
amem_tokens(Input, Ts, Ws) :-
    atom_codes(Input, Cs), aeterna_curly(Cs, Ss),
    aeterna_runs(Ss, aeterna_word_code, Runs), aeterna_atoms(Runs, Ts),
    amem_lowers(Ts, Ws).
amem_lowers([], []).
amem_lowers([T|Ts], [W|Ws]) :- aeterna_lower_atom(T, W), amem_lowers(Ts, Ws).

amem_question(Input) :-
    atom_codes(Input, Cs0), aeterna_trim(Cs0, Cs), aeterna_append(_, [0'?], Cs), !.

% The value: the words of Ws after Front, as typed in Ts, up to the end.
amem_rest(Front, Ws, Ts, V) :- amem_rest(Front, Ws, Ts, V, 6).
% With Max: what is said of a taught thing may be longer ("the first
% president of the United States").
amem_rest(Front, Ws, Ts, V, Max) :-
    aeterna_length(Front, N), aeterna_length(Ws, M), M > N,
    amem_drop(N, Ts, Vt), Vt \= [], aeterna_length(Vt, K), K =< Max, aeterna_join_words(Vt, V).
amem_drop(0, L, L) :- !.
amem_drop(N, [_|T], R) :- N1 is N - 1, amem_drop(N1, T, R).

amem_fact(Ws, Ts, user, R, V) :- amem_user_fact(Ws, Ts, R, V0), !, amem_value(R, V0, V).
% "Joey is a teacher." from Joey is about the user.
amem_fact(Ws, Ts, user, is_a, V) :-
    Ws = [X, is, A|_], aeterna_memberchk(A, [a, an]), amem_is_user(X),
    amem_rest([X, is, A], Ws, Ts, V0), !, amem_value(is_a, V0, V).
amem_fact(Ws, Ts, Subj, is, V) :- amem_topic_fact(Ws, Ts, Subj, V), !.
amem_fact(Ws, Ts, Subj, is, V) :- amem_name_fact(Ws, Ts, Subj, V), !.

% amem_value(+Relation, +Typed, -Value): Typed as it keeps it, in its
% words for the user ("my wife" -> "your wife"). Fails for a value it
% could not say back truly later: a clause, a passing state.
amem_value(R, V0, V) :-
    ( R = lives_in -> amem_drop_now(V0, V1) ; V1 = V0 ),
    amem_tokens(V1, Ts, Ws), Ws \= [],
    \+ amem_clause_in(Ts),
    \+ ( aeterna_member(T, Ts), amem_passing(T) ),      % typed small: "Lost" may be a film
    \+ ( aeterna_memberchk(R, [is_a, has]), amem_passing_state(R, Ws) ),
    \+ ( ( R == named ; amem_after('named:', R, _) ), aeterna_append(_, [and, A|_], Ws), aeterna_memberchk(A, [a, an, my, the]) ),
    amem_swap_value(V1, V).

amem_drop_now(V0, V) :-
    ( amem_tokens(V0, Ts, Ws), aeterna_append(F, [now], Ws), F \= [] ->
      aeterna_length(F, N), amem_take(N, Ts, Vt), aeterna_join_words(Vt, V) ; V = V0 ).

amem_swap_value(V0, V) :-
    amem_tokens(V0, Ts, Ws),
    (   aeterna_member(W, Ws), amem_swap(W, _) -> amem_swap_persons(Ts, Us), aeterna_join_words(Us, V)
    ;   V = V0
    ).

% A small word that joins or starts a clause, typed small: one with a
% capital may be part of a title ("The Man Who Knew Too Much").
amem_clause_in([T|Ts]) :-
    (   aeterna_memberchk(T, ['I', 'I\'m', 'I\'ve', 'I\'d', 'I\'ll', i, 'i\'m', it, 'it\'s', he, she, they, we,
                              'he\'s', 'she\'s', 'they\'re', 'we\'re', this, that, 'that\'s', these, those, them, him,
                              but, because, although, though, when, while, where, if, unless, until, since, so, or, than,
                              who, which, whose, what, how, why,
                              is, are, was, were, am, has, had, have, do, does, did, will, would, can, could, should, might,
                              not, 'isn\'t', 'don\'t', 'doesn\'t', 'didn\'t', 'can\'t', 'won\'t', never]) -> true
    ;   amem_clause_in(Ts)
    ).

amem_passing(W) :-
    aeterna_memberchk(W, [today, tonight, tomorrow, yesterday, now, currently, lately, recently, again, still, already,
                          sick, ill, unwell, poorly, hurt, injured, tired, asleep, hungry, late, missing, lost, dying]).

% "I'm a bit tired.", "I'm a mess.", "I have a headache.", "I have a question."
amem_passing_state(is_a, [W|_]) :- aeterna_memberchk(W, [bit, little, lot, tad, touch, mess, wreck, failure, burden, disaster]).
amem_passing_state(has, Ws) :-
    aeterna_member(W, Ws),
    aeterna_memberchk(W, [headache, migraine, cold, fever, cough, flu, hangover, stomachache, toothache, backache, pain, ache,
                          question, problem, idea, feeling, meeting, appointment, exam, test, interview, deadline,
                          date, plan, bit, lot, minute, moment, second, dream, nightmare]), !.

% "Intellectus is a language model.": a name it does not know, said with
% its capital, then what it is. Kept under the name as typed.
amem_name_fact(Ws, Ts, Subj, V) :-
    aeterna_append(Xs, [Be, D|_], Ws), aeterna_memberchk(Be, [is, was]), aeterna_memberchk(D, [a, an, the]),
    Xs = [X|_],
    \+ aeterna_memberchk(X, [i, it, this, that, he, she, they, what, who, there, here]),
    aeterna_length(Xs, N), N =< 4,
    amem_take(N, Ts, Ns0),
    (   Ns0 = [The|Ns], aeterna_lower_atom(The, the), Ns \= [] -> Article = 'the '
    ;   Ns = Ns0, Article = ''
    ),
    amem_all_capitalised(Ns),
    \+ ( Xs = [X], amem_is_user(X) ),
    (   Xs = [X] -> amem_unknown(X)
    ;   \+ aeterna_resolve(Xs, _, _)          % not an animal it knows
    ),
    aeterna_append(Xs, [Be], Front),
    amem_rest(Front, Ws, Ts, V0, 12),
    ( Be == was -> atomic_list_concat_(['past:', V0], V) ; V = V0 ),
    \+ ( amem_tokens(V0, _, Vw), aeterna_member(W, Vw), aeterna_memberchk(W, [i, you, me, my, your, we]) ),
    aeterna_join_words(Ns, Name),
    atomic_list_concat_(['name:', Article, Name], Subj).

amem_all_capitalised([]).
amem_all_capitalised([T|Ts]) :- atom_codes(T, [C|_]), C >= 0'A, C =< 0'Z, amem_all_capitalised(Ts).

% "My favourite colour is blue."
amem_user_fact(Ws, Ts, R, V) :-
    Ws = [my, F|T], aeterna_memberchk(F, [favourite, favorite]),
    aeterna_append(Thing, [is|_], T), amem_thing(Thing),
    aeterna_append([my, F|Thing], [is], Front), amem_rest(Front, Ws, Ts, V),
    amem_rel(fav, Thing, R).
% "My dog is called Rex." / "My dog is named Rex." / "My dog's name is Rex."
amem_user_fact(Ws, Ts, R, V) :-
    Ws = [my|T],
    (   aeterna_append(Thing, [is, C|_], T), aeterna_memberchk(C, [called, named]),
        aeterna_append([my|Thing], [is, C], Front)
    ;   aeterna_append(Thing0, [name, is|_], T), amem_possessive(Thing0, Thing),
        aeterna_append([my|Thing0], [name, is], Front)
    ),
    amem_thing(Thing), amem_rest(Front, Ws, Ts, V), amem_capitalised(V),
    amem_rel(named, Thing, R).
% "Rex is my dog." / "Kwame is my brother."
amem_user_fact(Ws, Ts, R, V) :-
    aeterna_append(Name, [is, my|Thing], Ws), Name = [_|_], aeterna_length(Name, N), N =< 3,
    amem_thing(Thing), \+ aeterna_memberchk(name, Thing),
    aeterna_append(Nt, _, Ts), aeterna_length(Nt, N), aeterna_join_words(Nt, V), amem_capitalised(V),
    amem_rel(named, Thing, R).
% "My sister Ana is a doctor.": her name is kept too, and the rest is the
% sister's.
amem_user_fact(Ws, Ts, R, V) :-
    Ws = [my|T], aeterna_append(Thing, [is|_], T),
    aeterna_append(Kin, Name, Thing), Name = [_|_], aeterna_length(Name, K), K =< 2,
    aeterna_append(_, [Who], Kin), amem_living(Who), amem_thing(Kin),
    aeterna_length(Kin, N), N1 is N + 1, amem_drop(N1, Ts, Tn), amem_take(K, Tn, Nt), amem_all_capitalised(Nt), !,
    aeterna_append([my|Thing], [is], Front), amem_rest(Front, Ws, Ts, V),
    amem_value(my, V, _),
    aeterna_join_words(Nt, Nm), amem_rel(named, Kin, Rn),
    amem_said(user, Rn, Nm, Said), amem_store(user, Rn, Nm, Said),
    amem_rel(my, Kin, R).
% "My job is teaching." / "My birthday is in May." (not "My name is").
amem_user_fact(Ws, Ts, R, V) :-
    Ws = [my|T], aeterna_append(Thing, [is|_], T), amem_thing(Thing),
    Thing \= [name], \+ Thing = [favourite|_], \+ Thing = [favorite|_],
    aeterna_append([my|Thing], [is], Front), amem_rest(Front, Ws, Ts, V),
    \+ ( Front = [_|_], aeterna_append(_, [called], Front) ),
    amem_rel(my, Thing, R).
% "I live in Paris." / "I'm from Ghana." / "I come from Ghana." /
% "I was born in Lagos."
amem_user_fact(Ws, Ts, lives_in, V) :- amem_lead(Ws, [i, live, in], F), amem_rest(F, Ws, Ts, V).
amem_user_fact(Ws, Ts, from, V) :-
    ( amem_lead(Ws, ['i\'m', from], F) ; amem_lead(Ws, [i, am, from], F) ; amem_lead(Ws, [i, come, from], F) ),
    amem_rest(F, Ws, Ts, V).
amem_user_fact(Ws, Ts, born_in, V) :- amem_lead(Ws, [i, was, born, in], F), amem_rest(F, Ws, Ts, V).
% "I'm a teacher." / "I am an engineer." / "I work as a nurse."
amem_user_fact(Ws, Ts, is_a, V) :-
    aeterna_member(Lead, [['i\'m', A], [i, am, A], [i, work, as, A]]),
    amem_lead(Ws, Lead, F), aeterna_memberchk(A, [a, an]),
    aeterna_append(F, Rest, Ws), amem_thing(Rest),
    amem_rest(F, Ws, Ts, V).
% "I like rowing." / "I love jazz." / "I don't like mushrooms." / "I hate rain."
amem_user_fact(Ws, Ts, likes, V) :-
    ( amem_lead(Ws, [i, Lk], F), aeterna_memberchk(Lk, [like, love, enjoy, adore]) ),
    amem_rest(F, Ws, Ts, V).
amem_user_fact(Ws, Ts, dislikes, V) :-
    (   amem_lead(Ws, [i, H], F), aeterna_memberchk(H, [hate, dislike, detest])
    ;   amem_lead(Ws, [i, 'don\'t', Lk], F), aeterna_memberchk(Lk, [like, enjoy, love])
    ;   amem_lead(Ws, [i, do, not, Lk], F), aeterna_memberchk(Lk, [like, enjoy, love])
    ),
    amem_rest(F, Ws, Ts, V).
% "I have a dog." (and "I have a dog called Rex.", which keeps both).
amem_user_fact(Ws, Ts, has, V) :-
    amem_lead(Ws, [i, have, A], F), aeterna_memberchk(A, [a, an]),
    aeterna_append(F, Rest, Ws),
    (   aeterna_append(Thing, [C|_], Rest), aeterna_memberchk(C, [called, named]),
        amem_thing(Thing), aeterna_append(F, Thing, F2), aeterna_append(F2, [C], F3),
        amem_rest(F3, Ws, Ts, Name), amem_capitalised(Name), amem_value(named, Name, _)
    ->  aeterna_join_words(Thing, V), amem_rel(named, Thing, R2),
        amem_said(user, R2, Name, Said2), amem_store(user, R2, Name, Said2)
    ;   amem_thing(Rest), aeterna_join_words(Rest, V)
    ).

amem_lead(Ws, Lead, Lead) :- aeterna_append(Lead, [_|_], Ws).

amem_possessive(Ws0, Ws) :-
    aeterna_append(Front, [L], Ws0), atom_codes(L, Lc),
    aeterna_append(Stem, [0'\', 0's], Lc), Stem \= [], atom_codes(S, Stem),
    aeterna_append(Front, [S], Ws).

% A thing: one to three ordinary words.
amem_thing(Ws) :-
    Ws = [_|_], aeterna_length(Ws, N), N =< 3,
    \+ ( aeterna_member(W, Ws), aeterna_memberchk(W, [is, are, was, my, your, i, you, a, an, the, and, not]) ).

% People and pets who may be called by name after what they are.
amem_living(W) :-
    aeterna_memberchk(W, [mother, mom, mum, father, dad, brother, sister, twin, son, daughter, child, baby,
                          husband, wife, partner, boyfriend, girlfriend, fiance, grandmother, grandma, grandfather, grandpa,
                          grandson, granddaughter, uncle, aunt, cousin, nephew, niece, friend, neighbour, neighbor,
                          colleague, boss, teacher, dog, puppy, cat, kitten, horse, rabbit, hamster, parrot, bird, fish, pet]).

amem_capitalised(V) :- atom_codes(V, [C|_]), C >= 0'A, C =< 0'Z.

amem_rel(Kind, Thing, R) :- aeterna_join_words(Thing, T), atomic_list_concat_([Kind, ':', T], R).

% "A quokka is a small wallaby." / "Quokkas are small wallabies.": a thing
% it does not know (no definition, no animal, not in the taxonomy).
amem_topic_fact(Ws, Ts, Subj, V) :-
    (   Ws = [A, X, is|_], aeterna_memberchk(A, [a, an]), Front = [A, X, is]
    ;   Ws = [X, are|_], Front = [X, are]
    ),
    amem_unknown(X),
    % "You are a jackass." is about it, not a thing called "you"
    % (aeterna_remark_reply answers it).
    \+ aeterna_memberchk(X, [you, i, we, they, he, she, it, this, that, these, those, there, here, who, what]),
    amem_rest(Front, Ws, Ts, V0, 12),
    \+ ( amem_tokens(V0, _, Vw), aeterna_member(W, Vw), aeterna_memberchk(W, [i, you, me, my, your, we]) ),
    amem_singular(X, S), atomic_list_concat_(['topic:', S], Subj),
    Ts = [T1|_], ( Front = [_, _, is] -> V = V0 ; atomic_list_concat_(['plural:', T1, ' are ', V0], V) ),
    true.

amem_unknown(X) :-
    \+ aeterna_stopword(X),
    aeterna_word_forms([X], Forms),
    \+ ( aeterna_member([F], Forms), ( aeterna_definition(F, _) ; aeterna_neighbours(F, _) ) ),
    \+ aeterna_resolve([X], _, _).

aeterna_stopword(W) :- aeterna_memberchk(W, [it, this, that, there, here, he, she, they, what, who, which, life, everything, nothing, something]).

amem_singular(X, S) :-
    atom_codes(X, Cs),
    (   aeterna_append(St, [0'i, 0'e, 0's], Cs), St \= [] -> aeterna_append(St, [0'y], Sc)
    ;   aeterna_append(St, [0's], Cs), St \= [], \+ aeterna_append(_, [0's, 0's], Cs) -> Sc = St
    ;   Sc = Cs
    ), atom_codes(S, Sc).

% The entry, third person, as Intellectus retells it.
amem_said(user, R, V, Said) :- amem_user_sentence(second, R, V, Said), !.
amem_said(Subj, is, V, Said) :- amem_topic_sentence(Subj, V, Said), !.

% Rest is Atom after Prefix (atomic_list_concat_/2 only joins).
amem_after(Prefix, Atom, Rest) :-
    atom_codes(Prefix, P), atom_codes(Atom, A), aeterna_append(P, R, A), atom_codes(Rest, R).

amem_topic_sentence(Subj, V, S) :-
    amem_after('name:', Subj, N), !,
    ( amem_after('past:', V, P) -> Verb = ' was ', Rest = P ; Verb = ' is ', Rest = V ),
    atomic_list_concat_([N, Verb, Rest, '.'], S0), aeterna_capital(S0, S).
amem_topic_sentence(Subj, V, S) :-
    amem_after('topic:', Subj, W),
    (   amem_after('plural:', V, Rest) -> atomic_list_concat_([Rest, '.'], S0), aeterna_capital(S0, S)
    ;   aeterna_a_n(W, A), atomic_list_concat_([A, ' ', W, ' is ', V, '.'], S0), aeterna_capital(S0, S)
    ).

% Person: third ("The user's dog is called Rex.") or second ("Your dog ...").
amem_user_sentence(P, R, V, S) :-
    amem_split_rel(R, Kind, Thing),
    amem_owner(P, Own), amem_subject(P, Sub, Be, Live, Is),
    (   Kind = fav -> atomic_list_concat_([Own, ' favourite ', Thing, ' is ', V, '.'], S)
    ;   Kind = named -> atomic_list_concat_([Own, ' ', Thing, ' is called ', V, '.'], S)
    ;   Kind = my -> atomic_list_concat_([Own, ' ', Thing, ' is ', V, '.'], S)
    ;   R = lives_in -> atomic_list_concat_([Sub, ' ', Live, ' in ', V, '.'], S)
    ;   R = from -> atomic_list_concat_([Sub, ' ', Is, ' from ', V, '.'], S)
    ;   R = born_in -> atomic_list_concat_([Sub, ' ', Be, ' born in ', V, '.'], S)
    ;   R = is_a -> aeterna_a_n(V, A), atomic_list_concat_([Sub, ' ', Is, ' ', A, ' ', V, '.'], S)
    ;   R = likes -> amem_verb(P, likes, L), atomic_list_concat_([Sub, ' ', L, ' ', V, '.'], S)
    ;   R = dislikes -> amem_verb(P, dislikes, L), atomic_list_concat_([Sub, ' ', L, ' ', V, '.'], S)
    ;   R = has -> amem_verb(P, has, L), aeterna_a_n(V, A), atomic_list_concat_([Sub, ' ', L, ' ', A, ' ', V, '.'], S)
    ).

amem_split_rel(R, Kind, Thing) :-
    atom_codes(R, Cs), ( aeterna_append(K, [0':|T], Cs) -> atom_codes(Kind, K), atom_codes(Thing, T) ; Kind = R, Thing = '' ).

amem_owner(third, 'The user\'s'). amem_owner(second, 'Your').
amem_subject(third, 'The user', was, lives, is).
amem_subject(second, 'You', were, live, are).
amem_verb(third, likes, likes). amem_verb(second, likes, like).
amem_verb(third, dislikes, 'does not like'). amem_verb(second, dislikes, 'don\'t like').
amem_verb(third, has, has). amem_verb(second, has, have).

% What it says on hearing it. A liking keeps the turn's own reply (a plan
% asks about it); everything else is acknowledged.
amem_ack(user, likes, _, '') :- !.
amem_ack(user, has, V, Ack) :-
    amem_rel(named, [V], Rn), aeterna_memory_fact(user, Rn, Name, _), !,
    aeterna_a_n(V, A),
    atomic_list_concat_(['I\'ll remember that you have ', A, ' ', V, ' called ', Name, '.'], Ack).
amem_ack(user, R, V, Ack) :- !,
    amem_user_sentence(second, R, V, S0),
    amem_uncap(S0, S),
    atomic_list_concat_(['I\'ll remember that ', S], Ack).
amem_ack(Subj, is, V, Ack) :-
    amem_topic_sentence(Subj, V, S0), amem_topic_uncap(Subj, S0, S),
    atomic_list_concat_(['Thank you. I\'ll remember that ', S], Ack).

% A taught name keeps its capital mid-sentence; "A quokka" loses it.
amem_topic_uncap(Subj, S0, S) :-
    (   amem_after('name:', Subj, N), \+ amem_after('the ', N, _) -> S = S0
    ;   amem_uncap(S0, S)
    ).

amem_uncap(A, B) :-
    atom_codes(A, [C|Cs]),
    (   C >= 0'A, C =< 0'Z, \+ ( Cs = [D|_], D >= 0'A, D =< 0'Z ) -> L is C + 32 ; L = C ),
    atom_codes(B, [L|Cs]).

% ---------------------------------------------------------- answering

% aeterna_memory_reply(+Input, -Reply): a question about what the user told
% it. Fails for any other turn. What was not told is said so.
aeterna_memory_reply(Input, Reply) :-
    catch(aeterna_depends_ask_first(Input, Reply), error(existence_error(procedure, _), _), fail), !.
aeterna_memory_reply(Input, Reply) :-
    amem_tokens(Input, _, Ws0),
    ( aeterna_append(Ws1, [please], Ws0) -> true ; Ws1 = Ws0 ),
    ( Ws1 = [please|Ws2] -> true ; Ws2 = Ws1 ),
    (   amem_answer(Ws2, Reply)
    ;   amem_request_as_question(Ws2, Ws), amem_answer(Ws, Reply)
    ;   amem_job_as_do(Ws2, Ws), amem_answer(Ws, Reply)
    ), !, amq_asked_about(Ws2).

% "What is Lena's job?" asks what "What does Lena do?" asks. Not the
% user's own ("What is my job?" has its answer).
amem_job_as_do([what, is, P, J], [what, does, N, do]) :-
    aeterna_memberchk(J, [job, occupation, profession, work]),
    atom_codes(P, Cs), aeterna_append(Nc, [39, 0's], Cs), Nc = [_|_], atom_codes(N, Nc).

% What a list of all that was told is made of, each part a clause without
% its full stop.
amem_named_lead(Lead) :-
    ( aeterna_user_name(N) -> atomic_list_concat_(['You\'re ', N, '. '], Lead) ; Lead = '' ).
amem_told_of_user(Ss) :-
    findall(S, ( aeterna_memory_fact(user, R, V, _), amem_user_sentence(second, R, V, S0),
                 amem_uncap(S0, S1), amem_unstopped(S1, S) ), Ss).
% At most four things, then how many more. Not "you", which an early version
% kept as a thing.
amem_told_of_things(Ss) :-
    findall(S, ( aeterna_memory_fact(Subj, is, V, _), Subj \== user, Subj \== 'topic:you',
                 amem_topic_sentence(Subj, V, S0), amem_topic_uncap(Subj, S0, S1), amem_unstopped(S1, S) ), All0),
    findall(S, ( aeterna_memory_fact(Subj, also, A, _), \+ aeterna_memory_fact(Subj, is, _, _),
                 amq_clause(Subj, A, How, S), How = named ), Also),
    %  What something does or stopped doing (aeterna_depends.pl).
    findall(S, ( aeterna_memory_fact(D, R, V, Said), amem_after('doer:', D, _),
                 ( amem_after('does:', R, _) ; amem_after('stopped:', R, _) ),
                 (   catch(aeterna_depends_listed(D, R, V, S0), error(existence_error(procedure, _), _), fail)
                 ->  S = S0
                 ;   amem_uncap(Said, S1), amem_unstopped(S1, S)
                 ) ), Does),
    aeterna_append(All0, Also, All1), aeterna_append(All1, Does, All),
    aeterna_length(All, N),
    (   N =< 4 -> Ss = All
    ;   amem_take(4, All, Four), M is N - 4, number_codes(M, Mc), atom_codes(Ma, Mc),
        ( M =:= 1 -> More = ' more thing' ; More = ' more things' ),
        atomic_list_concat_([Ma, More], Rest), aeterna_append(Four, [Rest], Ss)
    ).
amem_unstopped(S0, S) :- atom_codes(S0, C), aeterna_append(C1, [0'.], C), atom_codes(S, C1).
amem_told_lines(0, _, _, '') :- !.
amem_told_lines(N, Lines, Ss, Kept) :-
    aeterna_append(_, [Last], Lines), !,
    ( Ss = [] -> I = 'I keep ' ; I = ' I also keep ' ),
    (   N =:= 1 -> How = 'one sentence from your notes: '
    ;   number_codes(N, Nc), atom_codes(Na, Nc), atomic_list_concat_([Na, ' sentences from your notes, the last of them: '], How)
    ),
    atomic_list_concat_([I, How, Last], Kept).

% A request asks what its question asks: "Tell me my dog's name." is "What
% is my dog's name?"; "Tell me what my dog is called." is "What is my dog
% called?"; "Remind me where I live." is "Where do I live?".
amem_request_as_question(Ws0, Ws) :-
    aeterna_append([V, me], Rest, Ws0), aeterna_memberchk(V, [tell, remind, say]),
    (   Rest = [W|_], aeterna_memberchk(W, [what, who, where, when, which, how]) -> amem_embedded(Rest, Ws)
    ;   Rest = [_|_], Ws = [what, is|Rest]
    ).
% "what my dog is called" -> "what is my dog called"; "where I live" ->
% "where do I live".
amem_embedded([Q|Rest], [Q, Be|Before]) :-
    aeterna_append(Front, [Be|After], Rest), aeterna_memberchk(Be, [is, are, was]), Front = [_|_], !,
    aeterna_append(Front, After, Before).
amem_embedded([Q|Rest], [Q, do|Rest]).

% "What is my favourite colour?"
amem_answer(Ws, Reply) :-
    (   Ws = [what, is, my, F|T] ; Ws = ['what\'s', my, F|T] ; Ws = [which, is, my, F|T] ),
    aeterna_memberchk(F, [favourite, favorite]), amem_thing(T), amem_rel(fav, T, R),
    aeterna_join_words(T, Thing),
    amem_told(R, Reply, ['You haven\'t told me your favourite ', Thing, ' yet.']).
% "What is my dog called?" / "What's my dog's name?" / "Who is my brother?"
% / "What is the name of my dog?"
amem_answer(Ws, Reply) :-
    (   ( Ws = [what, is, my|T0] ; Ws = ['what\'s', my|T0] ), aeterna_append(T, [C], T0), aeterna_memberchk(C, [called, named]), Asked = name
    ;   ( Ws = [what, is, my|T0] ; Ws = ['what\'s', my|T0] ), aeterna_append(T1, [name], T0), amem_possessive(T1, T), Asked = name
    ;   ( Ws = [what, is, the, name, of, my|T] ; Ws = ['what\'s', the, name, of, my|T] ), Asked = name
    ;   ( Ws = [who, is, my|T] ; Ws = ['who\'s', my|T] ), Asked = who
    ),
    amem_thing(T), amem_rel(named, T, R), aeterna_join_words(T, Thing),
    (   aeterna_memory_fact(user, R, _, _) -> amem_told(R, Reply, [])
    ;   amem_rel(my, T, R2), aeterna_memory_fact(user, R2, V2, _),
        ( Asked = who -> true ; amem_capitalised(V2) )      % "My brother is Kwame.", not "My dog is old."
    ->  amem_told(R2, Reply, [])
    ;   Asked = name -> atomic_list_concat_(['You haven\'t told me what your ', Thing, ' is called.'], Reply)
    ;   atomic_list_concat_(['You haven\'t told me who your ', Thing, ' is yet.'], Reply)
    ).
% "Where is my dog?", "Where is my brother from?": of someone, not a thing's place.
amem_answer([Q, is, my|T], Reply) :-
    aeterna_memberchk(Q, [where, when]), amq_answer([Q, is, my|T], Reply).
% "What is my job?" / "When is my birthday?" / "Where is my office?"
amem_answer(Ws, Reply) :-
    (   Ws = [Q, is, my|T], aeterna_memberchk(Q, [what, when, where])
    ;   Ws = [Q1, my|T], aeterna_memberchk(Q1, ['what\'s', 'when\'s', 'where\'s'])
    ),
    amem_thing(T), T \= [name], \+ ( amq_last(T, Tl), aeterna_memberchk(Tl, [from, born]) ), aeterna_join_words(T, Thing),
    amem_rel(my, T, R), amem_rel(named, T, Rn),
    (   aeterna_memory_fact(user, R, _, _) -> amem_told(R, Reply, [])
    ;   aeterna_memory_fact(user, Rn, _, _) -> amem_told(Rn, Reply, [])
    ;   T = [job], amem_all_is_a(Reply) -> true
    ;   atomic_list_concat_(['You haven\'t told me your ', Thing, ' yet.'], Reply)
    ).
% "Where do I live?" / "Where am I from?" / "Where was I born?" / "What do I do?"
amem_answer([where, do, i, live], Reply) :- amem_told(lives_in, Reply, ['You haven\'t told me where you live.']).
amem_answer([where, am, i, from], Reply) :- amem_told(from, Reply, ['You haven\'t told me where you\'re from.']).
amem_answer([where, do, i, come, from], Reply) :- amem_told(from, Reply, ['You haven\'t told me where you\'re from.']).
amem_answer([where, was, i, born], Reply) :- amem_told(born_in, Reply, ['You haven\'t told me where you were born.']).
amem_answer([when, was, i, born], Reply) :- amem_told(born_in, Reply, ['You haven\'t told me when you were born.']).
amem_answer([what, do, i, do], Reply) :- amem_occupation(Reply).
amem_answer([what, do, i, do, for, a, living], Reply) :- amem_occupation(Reply).
amem_answer([what, am, i], Reply) :- amem_all_is_a(Reply).
% "What do I like?" / "Do I like jazz?" / "Do I have a dog?"
amem_answer([what, do, i, Lk], Reply) :- aeterna_memberchk(Lk, [like, love, enjoy]),
    amem_all(likes, Reply, 'You haven\'t told me what you like yet.').
amem_answer([what, 'don\'t', i, like], Reply) :- amem_all(dislikes, Reply, 'You haven\'t told me what you don\'t like.').
amem_answer([do, i, Lk|T], Reply) :- aeterna_memberchk(Lk, [like, love, enjoy]), T = [_|_],
    amem_value_words(T, V),
    (   amem_fact_value(likes, V, Vt) -> atomic_list_concat_(['Yes, you told me you like ', Vt, '.'], Reply)
    ;   amem_fact_value(dislikes, V, Vt) -> atomic_list_concat_(['No, you told me you don\'t like ', Vt, '.'], Reply)
    ;   atomic_list_concat_(['You haven\'t told me whether you like ', V, '.'], Reply)
    ).
amem_answer([do, i, have, A|T], Reply) :- aeterna_memberchk(A, [a, an]), amem_thing(T),
    aeterna_join_words(T, V), aeterna_a_n(V, Art),
    (   amem_fact_value(has, V, _) -> atomic_list_concat_(['Yes, you told me you have ', Art, ' ', V, '.'], Reply)
    ;   atomic_list_concat_(['You haven\'t told me whether you have ', Art, ' ', V, '.'], Reply)
    ).
% "What do you know about me?"
amem_answer(Ws, Reply) :-
    aeterna_memberchk(Ws, [[what, do, you, know, about, me], [what, do, you, remember, about, me],
                           [tell, me, what, you, know, about, me],
                           [what, did, i, tell, you, about, me], [what, did, i, tell, you, about, myself],
                           [what, have, i, told, you, about, me], [what, have, i, told, you, about, myself]]),
    amem_told_of_user(Ss), amem_named_lead(Lead),
    (   Ss = [] , Lead = '' -> Reply = 'You haven\'t told me anything about yourself yet.'
    ;   Ss = [] -> atomic_list_concat_([Lead, 'That is all you have told me about yourself so far.'], Reply)
    ;   aeterna_join_list(Ss, L), atomic_list_concat_([Lead, 'You told me that ', L, '.'], Reply)
    ).
% "What did I tell you?" / "What are you learning about?": everything kept,
% the user's own facts, the things they described, and how much of their notes.
amem_answer(Ws, Reply) :-
    (   aeterna_memberchk(Ws, [[what, did, i, tell, you], [what, have, i, told, you], [what, do, you, remember],
                               [what, did, i, teach, you], [what, have, i, taught, you]])
    ->  How = '', None = 'You haven\'t told me anything yet.'
    ;   aeterna_memberchk(Ws, [[what, are, you, learning], [what, are, you, learning, about], [what, are, you, learning, now],
                               [what, are, you, learning, about, now], [what, have, you, learned], [what, did, you, learn],
                               [what, have, you, learned, about], [what, did, you, learn, about], [what, do, you, learn, from]]),
        How = 'I learn from what you tell me. ', None = 'I learn from what you tell me, and you haven\'t told me anything yet.'
    ),
    ( How = '' -> amem_named_lead(Lead) ; Lead = '' ), amem_told_of_user(Us), amem_told_of_things(Ts), aeterna_append(Us, Ts, Ss),
    findall(S, aeterna_memory_fact(_, line, _, S), Lines), aeterna_length(Lines, N),
    (   Ss = [], N =:= 0, Lead = '' -> Reply = None
    ;   ( Ss = [] -> Said = '' ; aeterna_join_list(Ss, L), atomic_list_concat_(['You told me that ', L, '.'], Said) ),
        amem_told_lines(N, Lines, Ss, Kept),
        (   Ss = [], N =:= 0 -> End = 'That is all you have told me so far.' ; End = '' ),
        atomic_list_concat_([How, Lead, Said, Kept, End], Reply)
    ).
% "What is a quokka?" for a thing the user taught it.
amem_answer(Ws, Reply) :-
    Ws \= [forget|_],
    amem_name_asked(Ws, Subj),
    amem_topic_reply(Subj, Reply).
amem_answer(Ws, Reply) :-
    Ws \= [forget|_],
    amem_topic_asked(Ws, X), amem_subject_of(X, Subj),
    amem_topic_reply(Subj, Reply).

% "Where does Rex live?", "Does my brother have a boat?", "Who is Rex?".
amem_answer(Ws, Reply) :- Ws \= [forget|_], amq_answer(Ws, Reply).

% "Who is George Washington?", "Tell me about George Washington.": a name
% taught in one or more words.
amem_name_asked(Ws, Subj) :-
    (   Ws = [W1, V|Xs0], aeterna_memberchk(W1, [who, what]), aeterna_memberchk(V, [is, was])
    ;   Ws = [W1|Xs0], aeterna_memberchk(W1, ['who\'s', 'what\'s'])
    ;   aeterna_append(_, [about|Xs0], Ws)
    ),
    aeterna_strip_det(Xs0, Xs), Xs \= [],
    amem_name_subject(Xs, Subj), !.

amem_name_subject(Xs0, Subj) :-
    aeterna_strip_det(Xs0, Xs), Xs \= [],
    %  Longer than any name: joining a page of words after every "about" in
    %  it took seconds.
    \+ amem_longer_than(20, Xs),
    aeterna_join_words(Xs, J), atomic_list_concat_(['the ', J], TJ),
    aeterna_memory_fact(Subj, is, _, _), amem_after('name:', Subj, N), aeterna_lower_atom(N, L),
    ( L == J ; L == TJ ), !.

amem_longer_than(0, [_|_]).
amem_longer_than(N, [_|Xs]) :- N > 0, N1 is N - 1, amem_longer_than(N1, Xs).

amem_is_user(X) :- catch(aeterna_user_name(N), _, fail), aeterna_lower_atom(N, X).

% The subject a word names: a name taught as typed, else a taught word.
amem_subject_of(X, Subj) :-
    aeterna_memory_fact(Subj, is, _, _), amem_after('name:', Subj, N), aeterna_lower_atom(N, X), !.
amem_subject_of(X, Subj) :-
    amem_singular(X, S), atomic_list_concat_(['topic:', S], Subj), aeterna_memory_fact(Subj, _, _, _), !.

% "You told me Intellectus is a language model. It enables me to ..."
amem_topic_reply(Subj, Reply) :-
    aeterna_memory_fact(Subj, is, V, _),
    amem_topic_sentence(Subj, V, S0), amem_topic_uncap(Subj, S0, S1),
    findall(A, aeterna_memory_fact(Subj, also, _, A), As),
    amem_join_acks([S1|As], Body),
    atomic_list_concat_(['You told me ', Body], Reply).

% The entry a topic's reply is retold from: every sentence kept about it.
amem_topic_entry(Subj, Entry) :-
    aeterna_memory_fact(Subj, is, _, Said),
    findall(A, aeterna_memory_fact(Subj, also, _, A), As),
    amem_join_acks([Said|As], Entry).

amem_topic_asked(Ws, X) :-
    (   Ws = [what, is, A, X], aeterna_memberchk(A, [a, an])
    ;   Ws = ['what\'s', A, X], aeterna_memberchk(A, [a, an])
    ;   Ws = [what, are, X]
    ;   Ws = [what, is, X]
    ;   aeterna_append(_, [about, X], Ws)
    ;   aeterna_append(_, [about, A, X], Ws), aeterna_memberchk(A, [a, an, the])
    ;   Ws = [what, does, X, mean]
    ;   Ws = [define, X]
    ), !.

% ------------------------------------------- questions about what was told
%
% "Rex is a brown dog. He lives in Ohio." was kept whole and "Where does Rex
% live?" was not answered (26 December 2026): only "What is Rex?" was. Here
% a question about someone or something the user described is answered with
% the sentence that holds the answer, as it was told: "You told me Rex lives
% in Ohio." The question's verb must be the sentence's own and every other
% word of the question must be in it, so what it does not say is not taken
% from it; then aeterna_memory_untold/2 says so, with what was told.

amq_answer(Ws0, Reply) :-
    amq_direct(Ws0, Ws1), amq_no_final_at(Ws1, Ws),
    (   amq_question(Ws, Kind, Aux, Subj, Rest)
    ->  findall(C, ( amq_sentence(Subj, C), amq_answers(Kind, Aux, Rest, C) ), Cs),
        amq_reply(Kind, Aux, Rest, Cs, Reply)
    ;   Ws = [W, V|Args], aeterna_memberchk(W, [who, what]), \+ amq_aux(V),
        findall(C, ( amq_any_subject(Subj), amq_sentence(Subj, C), amq_does(V, Args, C, Before, _), \+ ( aeterna_member(Nw, Before), amq_negative(Nw) ) ), Cs)
    ->  amq_reply(what, does, Args, Cs, Reply)
    ;   amq_whole(Ws, Subj), amq_all(Subj, Reply)
    ), !.

% "Where does Sally sell seashells at?" asks where she sells them: the
% "at" at the end is said, and asks nothing more.
amq_no_final_at([where|R], [where|R1]) :- aeterna_append(R1, [at], R), R1 = [_, _|_], !.
amq_no_final_at(Ws, Ws).

% aeterna_memory_untold(+Input, -Reply): a question about someone the user
% described, which nothing they said answers. For the host, after the notes.
aeterna_memory_untold(Input, Reply) :-
    amem_tokens(Input, _, Ws0), amq_direct(Ws0, Ws1), amq_no_final_at(Ws1, Ws),
    amq_question(Ws, _, _, Subj, _), amq_all(Subj, All),
    atomic_list_concat_(['You haven\'t told me that. ', All], Reply), !.

% "Do you know where Rex lives?" asks "Where does Rex live?".
amq_direct(Ws0, Ws) :-
    aeterna_member(L, [[do, you, know], [do, you, remember], [can, you, tell, me], [could, you, tell, me], [tell, me], [remind, me]]),
    aeterna_append(L, Rest, Ws0), Rest = [Q|R], amq_asks(Q), !,
    (   aeterna_member(Be, [is, are, was, were]), aeterna_append(Front, [Be|After], R), amq_ref(Front, _, [])
    ->  aeterna_append(Front, After, R1), Ws = [Q, Be|R1]
    ;   R = [A|_], amq_aux(A) -> Ws = Rest
    ;   Ws = [Q, does|R]
    ).
amq_direct([W|Ws], [Q, is|Ws]) :-
    aeterna_member(W-Q, ['where\'s'-where, 'what\'s'-what, 'who\'s'-who, 'when\'s'-when]), !.
amq_direct(Ws, Ws).
amq_asks(Q) :- aeterna_memberchk(Q, [where, what, who, when, why, how, which]).

% amq_question(+Words, -Kind, -Aux, -Subject, -Rest): Rest is what follows
% the subject.
amq_question([Q|R], Kind, Aux, Subj, Rest) :-
    amq_asks(Q),
    aeterna_append(Mid, [Aux|R1], R), aeterna_length(Mid, N), N =< 3, amq_aux(Aux),
    amq_ref(R1, Subj, Rest), !,
    (   Mid = [] , Q \== how, Q \== which -> \+ ( aeterna_memberchk(Q, [what, who]), Rest = [] ), Kind = Q
    ;   Mid = [C], aeterna_memberchk(C, [colour, color]), Rest = [] -> Kind = colour
    ;   Q == how, Mid = [old], Rest = [] -> Kind = age
    ;   Kind = other
    ).
amq_question([Aux|R], whether, Aux, Subj, Rest) :-
    amq_aux(Aux), amq_ref(R, Subj, Rest), Rest = [_|_], !.

% "Who is Rex?", "Tell me about my dog."
amq_whole(Ws, Subj) :-
    (   Ws = [W, Be|Xs], aeterna_memberchk(W, [who, what]), aeterna_memberchk(Be, [is, was, are])
    ;   aeterna_append(_, [about|Xs], Ws)
    ),
    amq_ref(Xs, Subj, []), !.

amq_aux(A) :- aeterna_memberchk(A, [does, do, did, is, are, was, were, has, have, can, could, will, would, 'doesn\'t', 'isn\'t', 'can\'t', 'didn\'t']).

% amq_ref(+Words, -Subject, -Rest): the longest opening of Words that names
% someone or something the user has told it about.
amq_ref(Ws, Subj, Rest) :-
    amq_front(5, Ws, Front, Rest), amq_names(Front, Subj), !.
% Up to N words from the start of a list, the longest first.
amq_front(N, [W|Ws], [W|Front], Rest) :- N > 1, M is N - 1, amq_front(M, Ws, Front, Rest).
amq_front(_, [W|Ws], [W], Ws).
amq_names([my|T], Subj) :- !,
    amem_thing(T), amem_rel(mine, T, Mine), amem_rel(named, T, Rn), amem_rel(my, T, Rm),
    (   aeterna_memory_fact(user, Rn, V, _) -> amq_name_subject(V, Subj)
    ;   ( aeterna_memory_fact(Mine, _, _, _) ; aeterna_memory_fact(user, Rm, _, _), aeterna_append(_, [L], T), amem_living(L) ) -> Subj = Mine
    ).
amq_names(Xs, Subj) :-
    aeterna_strip_det(Xs, Ys), Ys = [_|_], aeterna_join_words(Ys, J), atomic_list_concat_(['the ', J], TJ),
    amq_known_name(N, Subj), aeterna_lower_atom(N, L), ( L == J ; L == TJ ), !.
amq_names(Xs, Subj) :-
    aeterna_strip_det(Xs, [X]), amem_singular(X, S), atomic_list_concat_(['topic:', S], Subj),
    aeterna_memory_fact(Subj, is, _, _), !.
amq_known_name(N, Subj) :- aeterna_memory_fact(Subj, _, _, _), amem_after('name:', Subj, N).
amq_known_name(N, Subj) :-
    aeterna_memory_fact(user, R, N, _), amem_after('named:', R, _), atomic_list_concat_(['name:', N], Subj).
% The subject a name is kept under: as first typed, whatever its capitals.
amq_name_subject(V, Subj) :-
    aeterna_lower_atom(V, L), amq_known_name(N, Subj), aeterna_lower_atom(N, L), !.
amq_name_subject(V, Subj) :- atomic_list_concat_(['name:', V], Subj).

amq_any_subject(Subj) :-
    findall(S, ( aeterna_memory_fact(S, R, _, _), aeterna_memberchk(R, [is, also]) ), Ss0), amem_dedup(Ss0, Ss),
    aeterna_member(Subj, Ss).

% The same one under its other subject: Rex, and "my dog" from before it
% had a name.
amq_same(Subj, Subj).
amq_same(Subj, Mine) :-
    amem_after('name:', Subj, N), aeterna_lower_atom(N, L),
    aeterna_memory_fact(user, R, V, _), aeterna_lower_atom(V, L), amem_after('named:', R, T),
    atomic_list_concat_(['mine:', T], Mine).
amq_forget(Subj) :-
    findall(S, amq_same(Subj, S), Ss0),
    (   amem_after('mine:', Subj, T0), atomic_list_concat_(['named:', T0], Rn), aeterna_memory_fact(user, Rn, V, _), amq_name_subject(V, Nm)
    ->  Ss = [Nm|Ss0] ; Ss = Ss0 ),
    amq_forget_all(Ss), retractall(amem_recent(_)).
amq_forget_all([]).
amq_forget_all([S|Ss]) :-
    retractall(aeterna_memory_fact(S, _, _, _)),
    (   amem_after('mine:', S, T)
    ->  atomic_list_concat_(['named:', T], R1), atomic_list_concat_(['my:', T], R2),
        retractall(aeterna_memory_fact(user, R1, _, _)), retractall(aeterna_memory_fact(user, R2, _, _))
    ;   true
    ),
    amq_forget_all(Ss).

% How a subject is named mid-sentence.
amq_shown(Subj, N) :- amem_after('name:', Subj, N), !.
amq_shown(Subj, N) :- amem_after('mine:', Subj, T), !, atomic_list_concat_(['your ', T], N).
amq_shown(Subj, N) :- amem_after('topic:', Subj, T), amq_plural(Subj, N0), !, ( T = N0 -> N = T ; N = N0 ).
amq_shown(Subj, N) :- amem_after('topic:', Subj, T), aeterna_a_n(T, A), atomic_list_concat_([A, ' ', T], N).
% "Zorbles are ..." was told of many.
amq_plural(Subj, N) :-
    aeterna_memory_fact(Subj, is, V, _), amem_after('plural:', V, S), amem_tokens(S, _, [N|_]).

% amq_clause(+Subject, +Sentence, -How, -Clause): a sentence kept about it,
% without its stop, its pronoun replaced by the name (How is named); "they"
% said of one keeps its verb, so the pronoun stays (How is pronoun).
amq_clause(Subj, Said, How, Clause) :-
    amem_tokens(Said, Ts, Ws),
    (   amq_pronoun_lead(Ws, P, Verb)
    ->  Ts = [_|Tr],
        (   aeterna_memberchk(P, [they]), \+ amq_plural(Subj, _)
        ->  How = pronoun, aeterna_join_words(Ts, C0), amem_uncap(C0, Clause)
        ;   How = named, amq_shown(Subj, N), aeterna_append([N|Verb], Tr, Cs), aeterna_join_words(Cs, Clause)
        )
    ;   How = named, aeterna_join_words(Ts, C0),
        ( amem_after('name:', Subj, _) -> Clause = C0 ; amem_uncap(C0, Clause) )
    ).

% The pronoun a sentence opens with, and the verb in it ("he's": is).
amq_pronoun_lead([P|_], P, []) :- aeterna_memberchk(P, [it, he, she, they]), !.
amq_pronoun_lead([W, X|_], P, [V]) :-
    aeterna_member(W-P-V0, ['it\'s'-it-(is), 'he\'s'-he-(is), 'she\'s'-she-(is), 'they\'re'-they-are, 'they\'ve'-they-have]), !,
    ( V0 == (is), aeterna_memberchk(X, [got, been]) -> V = has ; V = V0 ).

% amq_sentence(+Subject, -c(How, Clause, Words, Typed)): each sentence kept
% about it; Words and Typed are what follows its subject.
amq_sentence(Subj0, c(How, Clause, Ws, Ts)) :-
    amq_same(Subj0, Subj),
    (   aeterna_memory_fact(Subj, is, V, _), How = named,
        amem_topic_sentence(Subj, V, S0), amem_topic_uncap(Subj, S0, S1), amem_unstopped(S1, Clause)
    ;   amem_after('mine:', Subj, T), atomic_list_concat_(['my:', T], R), aeterna_memory_fact(user, R, V, _), How = named,
        amem_user_sentence(second, R, V, S0), amem_uncap(S0, S1), amem_unstopped(S1, Clause)
    ;   aeterna_memory_fact(Subj, also, A, _), amq_clause(Subj, A, How, Clause)
    ),
    amem_tokens(Clause, Ts0, Ws0),
    ( How = pronoun -> K = 1 ; amq_shown(Subj, N), amem_tokens(N, _, Nw), aeterna_length(Nw, K) ),
    amem_drop(K, Ts0, Ts), amem_drop(K, Ws0, Ws).

% ------------------------------------------------ does a sentence answer it

amq_answers(whether, Aux, Rest, C) :- amq_holds(Aux, Rest, C), !.
amq_answers(where, _, [], c(_, _, Ws, Ts)) :- !,
    (   Ws = [Be, P|_], amq_be(Be), amq_place(P)
    ;   amq_verb_at(live, Ws, _, _)
    ;   aeterna_append(_, [P, T|_], Ts), aeterna_memberchk(P, [in, at, near, on]), amem_capitalised(T), \+ amq_time([P, T])
    ), !.
amq_answers(where, _, Rest, C) :- aeterna_member(Rest, [[from], [come, from]]), !, C = c(_, _, Ws, _),
    amq_main(Ws, Main), ( aeterna_append(_, [Be, from|_], Main), amq_be(Be) ; aeterna_append(_, [V, from|_], Main), amq_same_verb(come, V) ), !.
amq_answers(where, _, [V|Args], C) :- !,
    amq_does(V, Args, C, After), amq_to_and(After, First),
    aeterna_append(_, [P|Pl], First), amq_place(P), Pl = [_|_], \+ amq_time([P|Pl]), !.
amq_answers(when, _, [V|Args], C) :- !, amq_does(V, Args, C, After), aeterna_append(_, [T|Tl], After), amq_time([T|Tl]), !.
amq_answers(why, _, [V|Args], c(H, S, Ws, Ts)) :- !,
    aeterna_append(_, [because|_], Ws), amq_does(V, Args, c(H, S, Ws, Ts), _), !.
amq_answers(what, _, [do], c(_, _, Ws, _)) :- !,
    ( Ws = [Be, A|_], amq_be(Be), aeterna_memberchk(A, [a, an]) ; amq_verb_at(work, Ws, _, _) ; Ws = [V|_], amq_doing_verb(V) ), !.
amq_answers(what, _, [V|Args], C) :- !, amq_does(V, Args, C, After), amq_object(After, Args, _), !.
amq_answers(who, _, [V|Args], C) :- !,
    amq_does(V, Args, C, After), amq_object(After, Args, [O|Os]),
    C = c(_, _, _, Ts),
    (   aeterna_member(T, Ts), amem_capitalised(T), aeterna_lower_atom(T, O)
    ;   aeterna_memberchk(O, [your, a, an, the, his, her, their, its]), aeterna_member(W, Os), amem_living(W)
    ), !.
amq_answers(colour, _, _, c(_, _, [Be|Ws], _)) :- amq_be(Be), amq_noun_phrase(Ws, Np), aeterna_member(W, Np), amq_colour(W), !.
amq_answers(age, _, _, c(_, _, Ws, _)) :-
    ( aeterna_append(_, [Y, old|_], Ws), aeterna_memberchk(Y, [year, years, month, months, week, weeks, day, days])
    ; Ws = [Be, N], amq_be(Be), amq_number(N) ), !.

% What is asked of the subject is what the sentence says of it, or denies.
amq_holds(Aux, Rest, c(_, _, Ws, _)) :-
    aeterna_memberchk(Aux, [is, are, was, were, 'isn\'t']), Rest = [R1|_], \+ amq_participle(R1), !,
    amq_main(Ws, [Be|Said0]), amq_be(Be), ( Said0 = [not|Said] -> true ; Said = Said0 ),
    (   aeterna_memberchk(R1, [a, an, the])
    ->  Rest = [_|Want], amq_noun_phrase(Said, Np0), aeterna_strip_det(Np0, Np),
        amq_last(Np, Head), amq_last(Want, WHead), amq_like(WHead, Head), amq_all_in(Want, Np)
    ;   amq_place(R1) -> amq_all_in(Rest, Said)
    ;   amq_noun_phrase(Said, Np), amq_all_in(Rest, Np)
    ).
amq_holds(_, [V|Args], C) :- amq_does(V, Args, C, _).
amq_participle(W) :- aeterna_memberchk(W, [born, called, named, married, made]).

% amq_does(+Verb, +Args, +Sentence, -After): the sentence's own verb is Verb,
% and every word of Args follows it.
amq_does(V, Args, C, After) :- amq_does(V, Args, C, _, After).
amq_does(V, Args, c(_, _, Ws, _), Before, After) :-
    amq_verb_at(V, Ws, Before, After0), amq_done(After0, After), amq_all_in(Args, After), !.

% What belongs to the verb: not "hates cats" of "likes dogs and hates cats".
% After "and", only what is plainly another of the same ("cats", "a car").
amq_done([], []).
amq_done([W|Ws], [W|D]) :- amq_done_more(Ws, D).
amq_done_more([], []).
amq_done_more([W|Ws], D) :-
    (   aeterna_memberchk(W, [and, but])
    ->  amq_segment(Ws, Sg),
        ( W = and, ( Sg = [_] ; Sg = [A|_], aeterna_memberchk(A, [a, an, the, my, your, his, her, its, their, in, at, on]) )
        -> D = [and|D1], amq_done_more(Ws, D1) ; D = [] )
    ;   atom_codes(W, Cs), aeterna_append(_, [0's], Cs), amq_kept_verb(W) -> D = []
    ;   D = [W|D1], amq_done_more(Ws, D1)
    ).
amq_segment([], []).
amq_segment([W|Ws], S) :- ( aeterna_memberchk(W, [and, but]) -> S = [] ; S = [W|S1], amq_segment(Ws, S1) ).

amq_verb_at(V, Ws, Before, After) :-
    amq_main(Ws, Main),
    (   amq_here(V, Main, Before, After)
    ;   aeterna_append(_, [J|R0], Main), aeterna_memberchk(J, [and, but]),
        ( R0 = [P|R], aeterna_memberchk(P, [it, he, she, they]) -> true ; R = R0 ),
        amq_here(V, R, Before, After)
    ), !.
% Past what may stand before a verb: "doesn't", "can", "also".
amq_here(V, [W|Ws], [], Ws) :- amq_same_verb(V, W), !.
amq_here(V, [W|Ws], [W|Before], After) :- amq_before_verb(W), amq_here(V, Ws, Before, After).
amq_before_verb(W) :- amq_negative(W), !.
amq_before_verb(W) :- amq_unsure(W), !.
amq_before_verb(W) :- aeterna_memberchk(W, [do, does, did, can, is, are, was, were, has, have, had, also, always, usually, often, really, only, still, mostly, mainly, then]).
amq_negative(W) :- aeterna_memberchk(W, [not, never, cannot, 'doesn\'t', 'don\'t', 'didn\'t', 'can\'t', 'won\'t', 'isn\'t', 'aren\'t', 'wasn\'t', 'hasn\'t', 'couldn\'t']).
amq_unsure(W) :- aeterna_memberchk(W, [may, might, could, will, would, should, sometimes, rarely, seldom, hardly, used, maybe, probably, almost, nearly]).

amq_same_verb(A, B) :- A == B, !.
amq_same_verb(have, has) :- !.
amq_same_verb(A, B) :- amem_forms(A, G), amem_forms(B, H), aeterna_member(F, G), aeterna_memberchk(F, H), !.

% The sentence up to a clause of its own about something else ("a man who
% likes cats").
amq_main([], []).
amq_main([W|Ws], M) :-
    (   aeterna_memberchk(W, [who, whom, whose, which, that, when, while, if, unless, until, although, though, where, because]) -> M = []
    ;   M = [W|M1], amq_main(Ws, M1)
    ).
amq_to_and([], []).
amq_to_and([W|Ws], F) :- ( aeterna_memberchk(W, [and, but]) -> F = [] ; F = [W|F1], amq_to_and(Ws, F1) ).

% Every word of the question, but articles, is among the sentence's.
amq_all_in([], _).
amq_all_in([W|Ws], In) :-
    (   aeterna_memberchk(W, [a, an, the, any, some, my, your, his, her, its, their, there, now, still]) -> true
    ;   aeterna_member(X, In), amq_like(W, X) -> true
    ),
    amq_all_in(Ws, In).
amq_like(A, B) :- A == B, !.
amq_like(A, B) :- \+ amq_place(A), \+ amq_place(B), ag_norm(A, N), ag_norm(B, N).

% What the verb is done to: it follows, and is not "at noon" or "slowly".
amq_object(After, Args, Obj) :-
    findall(W, ( aeterna_member(W, After), \+ aeterna_memberchk(W, Args) ), Obj),
    Obj = [O|_], \+ amq_place(O), \+ aeterna_memberchk(O, [and, but, with, for, as, by, about, like, well, fast, slowly, often, daily, too, very, much, a_lot, alone, there, here]).

% A noun phrase ends at a preposition, or a second one.
amq_noun_phrase([], []).
amq_noun_phrase([W|Ws], Np) :-
    ( ( amq_place(W) ; aeterna_memberchk(W, [of, with, for, and, but, or, by, about, called, named, like]) ) -> Np = []
    ; Np = [W|N1], amq_noun_phrase(Ws, N1) ).
amq_last(L, X) :- aeterna_append(_, [X], L), !.

amq_be(W) :- aeterna_memberchk(W, [is, are, was, were, 'isn\'t', 'aren\'t', 'wasn\'t']).
amq_place(W) :- aeterna_memberchk(W, [in, at, on, near, under, inside, outside, behind, beside, by, from, to, with, around, across, between, above, below, over, off, next]).
amq_colour(W) :- aeterna_memberchk(W, [black, white, brown, grey, gray, red, orange, yellow, green, blue, purple, pink, golden, gold, silver,
                                      cream, tan, beige, ginger, spotted, striped, tabby, brindle, blond, blonde, turquoise, violet, maroon]).
amq_number(W) :- atom_codes(W, [C|_]), C >= 0'0, C =< 0'9, !.
amq_number(W) :- aeterna_memberchk(W, [one, two, three, four, five, six, seven, eight, nine, ten, eleven, twelve, thirteen, fourteen, fifteen, sixteen, seventeen, eighteen, nineteen, twenty, thirty, forty, fifty, sixty, seventy, eighty, ninety]).
% "in 1952", "on Monday", "at noon", "every day".
amq_time([P, W|_]) :- aeterna_memberchk(P, [in, on, at, since, during, before, after, until, by, from, every, each]),
    aeterna_lower_atom(W, L), ( amq_number(L) ; amq_when(L) ), !.
amq_time([P, D, W|_]) :- aeterna_memberchk(P, [in, on, at, during, before, after]), aeterna_memberchk(D, [the, early, late, a]), amq_when(W), !.
amq_when(W) :- aeterna_memberchk(W, [january, february, march, april, may, june, july, august, september, october, november, december,
    monday, tuesday, wednesday, thursday, friday, saturday, sunday, spring, summer, autumn, fall, winter, morning, mornings, afternoon,
    evening, evenings, night, nights, noon, midnight, dawn, dusk, day, week, weekend, weekends, month, year, breakfast, lunch, dinner]).

% ------------------------------------------------------------- the reply

amq_reply(whether, Aux, Rest, Cs, Reply) :- !,
    amq_last(Cs, C),            % the latest told
    C = c(How, S, _, _), amq_verdict(Aux, Rest, C, Verdict), amq_you_told(How, S, Told),
    (   Verdict = '' -> atomic_list_concat_(['You told me ', Told, '.'], Reply)
    ;   atomic_list_concat_([Verdict, ', you told me ', Told, '.'], Reply)
    ).
amq_reply(_, _, _, Cs, Reply) :-
    findall(T, ( aeterna_member(c(How, S, _, _), Cs), amq_you_told(How, S, T) ), Ts0), amem_dedup(Ts0, Ts), Ts = [_|_],
    aeterna_join_list(Ts, L), atomic_list_concat_(['You told me ', L, '.'], Reply).
amq_you_told(named, S, S).
amq_you_told(pronoun, S, T) :- atomic_list_concat_(['that ', S], T).

% Yes or no only when the sentence settles it: "He may like cats." does not,
% nor one that denies something else as well ("eats bones and does not like
% cats"), and a question put in the negative gets the sentence alone.
amq_verdict(Aux, Rest, C, Verdict) :-
    C = c(_, _, Ws, _), amq_main(Ws, Main),
    (   aeterna_memberchk(Aux, [will, would, could, 'doesn\'t', 'isn\'t', 'can\'t', 'didn\'t']) -> Verdict = ''
    ;   aeterna_member(N, Rest), amq_negative(N) -> Verdict = ''
    ;   aeterna_member(U, Main), amq_unsure(U) -> Verdict = ''
    ;   amq_denied(Aux, Rest, C) -> Verdict = 'No'
    ;   aeterna_member(M, Main), ( amq_negative(M) ; aeterna_memberchk(M, [no, none, nothing, nobody, neither, nor, without]) ) -> Verdict = ''
    ;   Verdict = 'Yes'
    ).
amq_denied(Aux, [R1|_], c(_, _, [Be|Ws], _)) :-
    aeterna_memberchk(Aux, [is, are, was, were]), \+ amq_participle(R1), !,
    ( aeterna_memberchk(Be, ['isn\'t', 'aren\'t', 'wasn\'t']) ; Ws = [not|_] ), !.
amq_denied(_, [V|Args], C) :- amq_does(V, Args, C, Before, _), aeterna_member(W, Before), amq_negative(W), !.

% All that was told of it, in one reply.
amq_all(Subj, Reply) :-
    findall(S, ( amq_named(Subj, S) ; amq_sentence(Subj, c(How, S0, _, _)), amq_you_told(How, S0, S) ), Ss0),
    amem_dedup(Ss0, Ss), Ss = [_|_], amem_take(6, Ss, Few),
    aeterna_join_list(Few, L), atomic_list_concat_(['You told me ', L, '.'], Reply).
amq_named(Subj, S) :-
    amem_after('name:', Subj, N), aeterna_lower_atom(N, L), aeterna_memory_fact(user, R, V, _), amem_after('named:', R, _),
    aeterna_lower_atom(V, L), amem_user_sentence(second, R, V, S0), amem_uncap(S0, S1), amem_unstopped(S1, S).

% -------------------------------------------------- hearing more about them

% Whom a fact is about, for the pronoun after it.
amq_fact_about(user, R, V, Subj) :- amem_after('named:', R, _), !, amq_name_subject(V, Subj).
amq_fact_about(user, has, V, Subj) :- atomic_list_concat_(['named:', V], R), aeterna_memory_fact(user, R, N, _), !, amq_name_subject(N, Subj).
amq_fact_about(user, R, _, Subj) :-
    amem_after('my:', R, T), amem_tokens(T, _, Tw), amq_last(Tw, L), amem_living(L), !,
    (   atomic_list_concat_(['named:', T], Rn), aeterna_memory_fact(user, Rn, N, _) -> amq_name_subject(N, Subj)
    ;   atomic_list_concat_(['mine:', T], Subj)
    ).
amq_fact_about(S, _, _, S).

% A question about someone else changes whom "he" is.
amq_asked_about(Ws) :-
    (   aeterna_append(_, [W|T], Ws), \+ aeterna_memberchk(W, [what, is, does, the, a, an]), amq_ref([W|T], S, _) -> amq_now_about(S)
    ;   aeterna_member(P, Ws), aeterna_memberchk(P, [he, she, it, they]) -> true
    ;   retractall(amem_recent(_))
    ).

amq_now_about(S) :- retractall(amem_recent(_)), ( S == user -> true ; assertz(amem_recent(S)) ).

% A newer home or age takes the older one's place.
amq_store_also(S, Said) :-
    (   aeterna_member(K, [where, age]), amq_kept_once(K, S, Said)
    ->  findall(Old, ( aeterna_memory_fact(S, also, Old, _), amq_kept_once(K, S, Old) ), Olds), amq_drop_also(Olds, S)
    ;   true
    ),
    amem_store(S, also, Said, Said).
amq_kept_once(K, S, Said) :-
    amq_clause(S, Said, _, Cl), amem_tokens(Cl, _, Ws), \+ aeterna_memberchk(and, Ws), \+ ( aeterna_member(W, Ws), amq_negative(W) ),
    (   K = where -> aeterna_append(_, [V, in|_], Ws), aeterna_memberchk(V, [live, lives])
    ;   aeterna_append(_, [_, Y, old|_], Ws), aeterna_memberchk(Y, [year, years, month, months])
    ), !.
amq_drop_also([], _).
amq_drop_also([O|Os], S) :- retractall(aeterna_memory_fact(S, also, O, _)), amq_drop_also(Os, S).

% amq_told_about(+Sentence, -Subject, -Said): a lasting thing said of
% someone named before, of one of the user's own, or of "he", "she", "it" or
% "they" after a fact about them. Only what is plainly a fact is kept: how
% someone feels, is today, or treats the user is not for a list.
amq_told_about(Sentence, Subj, Said) :-
    \+ amem_question(Sentence),
    amem_tokens(Sentence, Ts, Ws),
    (   amq_pronoun_lead(Ws, _, Verb) -> amem_recent(Subj), Ws = [_|R0], aeterna_append(Verb, R0, Rest)
    ;   amq_ref(Ws, Subj, Rest) -> true
    ;   Ws = [my|T], aeterna_append(Thing, Rest, T), amem_thing(Thing), amq_last(Thing, L), amem_living(L) -> amem_rel(mine, Thing, Subj)
    ;   amq_new_name(Ws, Ts, Subj, Rest)
    ),
    aeterna_length(Rest, N), N >= 2, N =< 14,
    amq_lasting(Rest),
    amem_swap_persons(Ts, Us), aeterna_join_words(Us, J), atomic_list_concat_([J, '.'], S0), aeterna_capital(S0, Said), !.

% "Rex lives in Ohio.": a name not heard before, its verb said of one.
amq_new_name([X|Ws], [T|Ts], Subj, Rest) :-
    amem_unknown(X), amem_capitalised(T), \+ amem_is_user(X),
    \+ aeterna_memberchk(X, [aeterna, i, my, your, his, her, our, their, everyone, everybody, someone, somebody, anyone, anybody, nobody, noone,
                             one, a, an, the, these, those, all, each, every, some, any, no, not, yes, now, then, so, but, and, or, if, when, where,
                             why, how, today, god, mom, mum, dad, love, work, time, money, music, school, water, food]),
    amq_name_rest(Ts, Ws, Nt, Rest), aeterna_length(Nt, N), N =< 3,
    Rest = [V, V2|_],
    (   aeterna_memberchk(V, [is, was]) -> aeterna_memberchk(V2, [from, born])
    ;   atom_codes(V, Vc), aeterna_append(_, [0's], Vc), ( V = has -> true ; amq_kept_verb(V) )
    ),
    ( Nt = [] -> true ; \+ aeterna_resolve([X|Ws], _, _) ),
    aeterna_join_words([T|Nt], Name), atomic_list_concat_(['name:', Name], Subj).
amq_name_rest([T|Ts], [_|Ws], [T|Nt], Rest) :- amem_capitalised(T), !, amq_name_rest(Ts, Ws, Nt, Rest).
amq_name_rest(_, Ws, [], Ws).

amq_lasting(Ws) :-
    \+ amq_sad(Ws),
    \+ ( aeterna_member(W, Ws), ( amem_passing(W) ; aeterna_memberchk(W, [i, 'i\'m', 'i\'ve', me, us, we, you, too, much, alone, nobody, nothing, trouble, problem, problems, this, that, if, so]) ) ),
    amq_lasting_verb(Ws).
amq_lasting_verb([W|Ws]) :- amq_before_verb(W), \+ amq_be(W), \+ aeterna_memberchk(W, [has, have, had]), !, Ws = [_|_], amq_lasting_verb(Ws).
amq_lasting_verb([Be, W|Ws]) :- amq_be(Be), !,
    (   aeterna_memberchk(W, [a, an, the, from, born]) -> Ws = [_|_]
    ;   amq_colour(W) -> true
    ;   amq_number(W) -> Ws = [Y, old], aeterna_memberchk(Y, [year, years, month, months, week, weeks])
    ).
amq_lasting_verb([has|Ws]) :- !, \+ amem_passing_state(has, Ws).
amq_lasting_verb([have|Ws]) :- !, \+ amem_passing_state(has, Ws).
amq_lasting_verb([V|_]) :- amq_kept_verb(V).
% What someone does, said by its verb: "Sally sells seashells." answers
% "What does Sally do?"; "Sally likes cats." or "lives in Ohio" does not.
amq_doing_verb(V) :-
    aeterna_member(B, [work, teach, sell, cook, paint, write, build, drive, ride, sing, play, grow, make, study, collect, run,
                       swim, fly, read]),
    amq_same_verb(B, V), !.

amq_kept_verb(V) :-
    aeterna_member(B, [live, work, like, love, enjoy, prefer, eat, drink, speak, play, own, come, study, teach, know, weigh, sleep, wear,
                       collect, sing, swim, fly, run, cook, paint, write, read, grow, make, build, sell, drive, ride, hate, dislike]),
    amq_same_verb(B, V), !.

amq_sad(Ws) :-
    aeterna_member(W, Ws),
    aeterna_memberchk(W, [die, died, dies, dying, dead, death, killed, passed, cancer, tumor, tumour, dementia, depression, stroke, illness, disease,
                          hospital, hospice, coma, jail, prison, hurt, hurts, hit, hits, beat, beats, abused, abuses, abusive, suffers, suffering,
                          suicidal, suicide, addicted, addict, overdose, grief, funeral, buried]), !.

% What the user does: the job they named, else all they said they are.
amem_occupation(Reply) :-
    (   aeterna_memory_fact(user, 'my:job', _, _) -> amem_told('my:job', Reply, [])
    ;   amem_all_is_a(Reply) -> true
    ;   Reply = 'You haven\'t told me what you do.'
    ).

% "You are a teacher and a vegetarian."
amem_all_is_a(Reply) :-
    findall(V, aeterna_memory_fact(user, is_a, V, _), Vs), Vs \= [],
    amem_with_articles(Vs, As), aeterna_join_list(As, L),
    atomic_list_concat_(['You are ', L, '.'], Reply).

amem_told(R, Reply, Otherwise) :-
    (   aeterna_memory_fact(user, R, V, _)
    ->  amem_user_sentence(second, R, V, Reply)
    ;   Otherwise \= [], atomic_list_concat_(Otherwise, Reply)
    ).

amem_all(R, Reply, None) :-
    findall(V, aeterna_memory_fact(user, R, V, _), Vs),
    (   Vs = [] -> Reply = None
    ;   aeterna_join_list(Vs, L), amem_verb(second, R, Verb), atomic_list_concat_(['You told me you ', Verb, ' ', L, '.'], Reply)
    ).

amem_value_words(T, V) :- aeterna_join_words(T, V0), amem_swap_value(V0, V).
amem_fact_value(R, V, Vt) :- aeterna_memory_fact(user, R, Vt, _), aeterna_lower_atom(Vt, L), L == V, !.

% aeterna_memory_entry(+Reply, -Entry): the entry a memory reply came from,
% for Intellectus to retell (and Aeterna's guard to check it against).
aeterna_memory_entry(Reply, Entry) :-
    aeterna_memory_fact(S, R, V, Said),
    (   S = user -> amem_user_sentence(second, R, V, Reply), Entry = Said
    ;   R == (is), amem_topic_reply(S, Reply), amem_topic_entry(S, Entry)
    ), !.
% A list (likes, "what do you know about me") is said as the rules word it.

% ------------------------------------------------------------ forgetting

% aeterna_memory_forget_reply(+Input, -Reply): "Forget my favourite colour.",
% "Forget what I told you about quokkas.", "Forget everything I told you."
aeterna_memory_forget_reply(Input, Reply) :-
    amem_tokens(Input, _, Ws),
    (   aeterna_memberchk(Ws, [[forget, everything, i, told, you], [forget, everything, about, me],
                               [forget, all, of, that], [forget, everything]])
    ->  aeterna_memory_forget, Reply = 'Done. I\'ve forgotten everything you told me, except your name.'
    ;   Ws = [forget, my, F|T], aeterna_memberchk(F, [favourite, favorite]), amem_thing(T),
        amem_rel(fav, T, R), aeterna_memory_fact(user, R, _, _)
    ->  retractall(aeterna_memory_fact(user, R, _, _)), aeterna_join_words(T, Th),
        atomic_list_concat_(['Done. I\'ve forgotten your favourite ', Th, '.'], Reply)
    ;   Ws = [forget, my, job], amem_all_is_a(_)
        % It cannot tell which of these is the job: all go, and it says so.
    ->  amem_all_is_a(A0), amem_uncap(A0, A1),
        retractall(aeterna_memory_fact(user, 'my:job', _, _)), retractall(aeterna_memory_fact(user, is_a, _, _)),
        atomic_list_concat_(['Done. I\'ve forgotten your job, and that ', A1], Reply)
    ;   Ws = [forget, my|T], amem_thing(T), amem_rel(my, T, R1), amem_rel(named, T, R2),
        amem_rel(mine, T, Mine),
        ( aeterna_memory_fact(user, R1, _, _) ; aeterna_memory_fact(user, R2, _, _) ; aeterna_memory_fact(Mine, _, _, _) )
    ->  amq_forget(Mine), retractall(aeterna_memory_fact(user, R1, _, _)), retractall(aeterna_memory_fact(user, R2, _, _)),
        aeterna_join_words(T, Th), atomic_list_concat_(['Done. I\'ve forgotten what you told me about your ', Th, '.'], Reply)
    ;   aeterna_append(_, [forget, what, i, told, you, about|T1], Ws), amq_ref(T1, Known, [])
    ->  amq_shown(Known, Whom), amq_forget(Known),
        atomic_list_concat_(['Done. I\'ve forgotten what you told me about ', Whom, '.'], Reply)
    ;   aeterna_append(_, [forget, what, i, told, you, about|T0], Ws), aeterna_strip_det(T0, Xs),
        ( amem_name_subject(Xs, Subj) -> X = '' ; Xs = [X], amem_subject_of(X, Subj) )
    ->  retractall(aeterna_memory_fact(Subj, _, _, _)),
        ( amem_after('name:', Subj, Shown) -> true ; Shown = X ),
        atomic_list_concat_(['Done. I\'ve forgotten what you told me about ', Shown, '.'], Reply)
    ), !.

% For the chat's Forget_User: all (a fresh save file) or intro (a new
% conversation, which keeps every fact).
aeterna_memory_clear(all) :- aeterna_memory_forget.
aeterna_memory_clear(intro) :- retractall(amem_recent(_)).

% aeterna_memory_late_ack(+Input, -Ack): a liking was kept silently for a
% plan to answer ("I love rowing." -> "What do you enjoy about rowing?");
% when no plan does, it is acknowledged like any other fact.
aeterna_memory_late_ack(Input, Ack) :-
    \+ amem_question(Input),
    amem_tokens(Input, Ts, Ws),
    amem_fact(Ws, Ts, user, R, V), aeterna_memberchk(R, [likes]),
    amem_user_sentence(second, R, V, S0), amem_uncap(S0, S),
    atomic_list_concat_(['I\'ll remember that ', S], Ack), !.

% aeterna_memory_lessons(-Lines): what Intellectus learns between sessions
% (chat/src/aeterna_learn.adb), one line per lesson: context TAB input TAB
% reply. Every fact is retold, as the chat asks for it, from its entry
% ("Entry: Your dog is called Rex.") to that entry, under each way of
% asking for it; then replay lessons, an empty reply, so the model keeps
% what it does with the entries it already knew.
aeterna_memory_lessons(Lines) :-
    findall(L, amem_lesson(L), Ls0),
    findall(L, amem_note_lesson(L), Ns0),
    amem_take(400, Ns0, Ns),
    aeterna_append(Ls0, Ns, Ls),
    findall(R, amem_replay(R), Rs0),
    amem_take(8, Rs0, Rs1), amem_closed_replay(Rs0, Rc), aeterna_append(Rs1, Rc, Rs2),
    findall(R, amem_read_replay(R), Rr), aeterna_append(Rs2, Rr, Rs),
    aeterna_append(Ls, Rs, Lines).

% Each fact twice: retold from its entry, and closed-book (no context), so
% that Intellectus itself remembers it, as with the rules off.
amem_lesson(Line) :-
    aeterna_memory_fact(user, R, V, Said),
    amem_asking(user, R, V, Q),
    (   atomic_list_concat_(['Entry: ', Said, '\t', Q, '\t', Said], Line)
    ;   Q \== 'What do you know about me?', atomic_list_concat_(['\t', Q, '\t', Said], Line)
    ).
amem_lesson(Line) :-
    aeterna_memory_fact(S, is, V, _), S \= user,
    amem_topic_entry(S, Entry),
    amem_asking(S, is, V, Q),
    (   atomic_list_concat_(['Entry: ', Entry, '\t', Q, '\t', Entry], Line)
    ;   atomic_list_concat_(['\t', Q, '\t', Entry], Line)
    ).

amem_asking(user, R, _, Q) :- amem_after('fav:', R, T),
    atomic_list_concat_(['What is my favourite ', T, '?'], Q).
amem_asking(user, R, _, Q) :- amem_after('named:', R, T),
    ( atomic_list_concat_(['What is my ', T, ' called?'], Q)
    ; atomic_list_concat_(['Who is my ', T, '?'], Q) ).
amem_asking(user, R, _, Q) :- amem_after('my:', R, T),
    atomic_list_concat_(['What is my ', T, '?'], Q).
amem_asking(user, lives_in, _, 'Where do I live?').
amem_asking(user, from, _, 'Where am I from?').
amem_asking(user, born_in, _, 'Where was I born?').
% One reply to one question: several (or a job named) have no lesson of
% their own under it.
amem_asking(user, is_a, _, 'What do I do?') :-
    findall(V, aeterna_memory_fact(user, is_a, V, _), [_]), \+ aeterna_memory_fact(user, 'my:job', _, _).
amem_asking(user, likes, V, Q) :- atomic_list_concat_(['Do I like ', V, '?'], Q).
amem_asking(user, dislikes, V, Q) :- atomic_list_concat_(['Do I like ', V, '?'], Q).
amem_asking(user, has, V, Q) :- atomic_list_concat_(['Do I have ', V, '?'], Q).
amem_asking(user, _, _, 'What do you know about me?').
amem_asking(S, _, _, Q) :- amem_after('name:', S, N), !,
    ( atomic_list_concat_(['What is ', N, '?'], Q)
    ; atomic_list_concat_(['Who is ', N, '?'], Q)
    ; atomic_list_concat_(['Tell me about ', N, '.'], Q) ).
amem_asking(S, _, V, Q) :- amem_after('topic:', S, T), amem_after('plural:', V, Rest), !,
    atom_codes(Rest, Cs), aeterna_append(PCs, [0' |_], Cs), !, atom_codes(P0, PCs), amem_uncap(P0, P),
    ( atomic_list_concat_(['What are ', P, '?'], Q)
    ; atomic_list_concat_(['Tell me about ', P, '.'], Q)
    ; atomic_list_concat_(['What is a ', T, '?'], Q) ).
amem_asking(S, _, _, Q) :- amem_after('topic:', S, T),
    ( atomic_list_concat_(['What is a ', T, '?'], Q)
    ; atomic_list_concat_(['Tell me about the ', T, '.'], Q) ).

amem_replay(Line) :-
    catch(aeterna_animal_context(_, C), _, fail),
    atomic_list_concat_(['Entry: ', C, '\tTell me about it.\t'], Line).
% Closed-book replay: questions with no context, answered as the model did
% before learning, so it does not answer everything with what it learned.
amem_replay(Line) :-
    aeterna_member(Q, ['What is a bear?', 'Hello, how are you?', 'What is two plus two?', 'Who are you?',
                       'Tell me about whales.', 'What time is it?', 'Where is Paris?', 'What do you like?',
                       'Can you help me?', 'What is the weather like?', 'Tell me a story.', 'Why is the sky blue?',
                       'What is a cat?', 'What is a tree?', 'Where is London?', 'Who is my teacher?',
                       'What is my name?', 'Where do I work?', 'What is my favourite food?', 'Tell me about horses.',
                       'What is a computer?', 'Who wrote this?', 'What is the capital of Spain?', 'Do I have a car?']),
    atomic_list_concat_(['\t', Q, '\t'], Line).

% Replay of every kind of reading Intellectus was trained on, two of each,
% from its held-out data (Eternity's intellectus/data/*.heldout.tsv): what
% it does with a statement, a pronoun, a passage... The questions above
% alone left those free to drift while it learned, and it did: "I am going
% to conduct a test." became "What kind of of the test are you a very
% young." (transcript, 26 December 2026), the young from a note.
% Not question_reading: its readings ("The question asks for the person
% who...") are what a taught "Who is X?" must stop giving, and its two
% replays undid "Who is Harriet Tubman?" in a trial (26 December 2026).
amem_read_replay(Line) :-
    amem_replay_read(C, I), atomic_list_concat_([C, '\t', I, '\t'], Line).

amem_replay_read('', 'I asked the participant if they were a US citizen or a Green Card holder.').  % ambiguity
amem_replay_read('', 'In 2006, the school board decided to close the school.').  % ambiguity
amem_replay_read('', 'Felix believes Ravi more than Priya does.').  % comparatives
amem_replay_read('', 'Lena admires Priya more than Mei does.').  % comparatives
amem_replay_read('', 'Felix is stronger than Priya, and Priya is stronger than Noor.').  % contradictions
amem_replay_read('', 'Leo is taller than Arjun, and Arjun is taller than Priya.').  % contradictions
amem_replay_read('', 'Felix is difficult to teach.').  % control
amem_replay_read('', 'Lena encouraged Mei to book the tickets.').  % control
amem_replay_read('Earlier: Do you know what the first country song was?', 'No but Country music often consists of ballads and dance tunes with generally simple form.').  % conversation
amem_replay_read('Earlier: I\'m thinking of a dog. What dog?', 'Domestic dogs are a member of the canine family.').  % conversation
amem_replay_read('', 'Priya met the local men and women.').  % coordination
amem_replay_read('', 'Priya met the old doctors and nurses.').  % coordination
amem_replay_read('', 'Felix can ski, and so can Priya.').  % ellipsis
amem_replay_read('', 'Lena can juggle, and so can Mei.').  % ellipsis
amem_replay_read('The carpenter noticed the mule.', 'What did the actor notice?').  % english_absent
amem_replay_read('The friend described the vine.', 'Who described the telegram?').  % english_absent
amem_replay_read('The happy student mentioned the wealth. The tired student mentioned the researcher.', 'What did the happy student mention?').  % english_modifiers
amem_replay_read('The hungry writer ignored the taxation. The sleepy writer ignored the cashier.', 'Who ignored the cashier?').  % english_modifiers
amem_replay_read('The dancers describe the corianders every day.', 'What do the dancers describe?').  % english_number
amem_replay_read('The friends describe the cougars every day.', 'What do the friends describe?').  % english_number
amem_replay_read('The dentist described the intelligence.', 'Did the dentist describe the intelligence?').  % english_polarity
amem_replay_read('The girl forgot the symbol.', 'Did the girl forget the symbol?').  % english_polarity
amem_replay_read('The dentist described the cloth.', 'Who described the cloth?').  % english_roles
amem_replay_read('The girl mentioned the penalty.', 'What did the girl mention?').  % english_roles
amem_replay_read('', 'The recess was forgotten by the carpenter.').  % english_voice
amem_replay_read('The delta was discussed by the sailor.', 'Who discussed the delta?').  % english_voice
amem_replay_read('', 'She dances like a fairy.').  % figurative
amem_replay_read('', 'The ending was as satisfying as a stale saltine cracker.').  % figurative
amem_replay_read('', 'Everyone knew that Noor stole the show.').  % idioms
amem_replay_read('', 'Felix hit the road at the meeting.').  % idioms
amem_replay_read('', 'Can Priya read music?').  % indirect_requests
amem_replay_read('', 'Could you pass me the stapler?').  % indirect_requests
amem_replay_read('A man cycling on road and enjoying.', 'A man enjoys his bike.').  % inference
amem_replay_read('A woman in a dress is singing and having a good time.', 'A woman is singing karaoke.').  % inference
amem_replay_read('', 'I need you to move the table to the balcony.').  % instructions
amem_replay_read('', 'Send the letter to Priya.').  % instructions
amem_replay_read('', 'I am sure that Priya knows the answer.').  % intent
amem_replay_read('', 'I do not think Priya is at home.').  % intent
amem_replay_read('Felix was fixing the car.', 'Did Felix finish it?').  % missing_reference
amem_replay_read('Felix was writing the report.', 'Did Felix finish it?').  % missing_reference
amem_replay_read('He was born in Baltimore, Maryland and died in Hagerstown, Maryland at the age of 69.', 'Born in Hagerstown, Maryland, he died at the age of 69 in Baltimore, Maryland.').  % paraphrase
amem_replay_read('Lucretia Rockwell was born August 1, 1789, in Blandford, Massachusetts, the son of Frederick Winslow Hatch and Timothy Hatch.', 'Lucretia Rockwell was born on 1 August 1789 in Blandford, Massachusetts, the son of Frederick Winslow Hatch and Timothy Hatch.').  % paraphrase
amem_replay_read('', 'The car got sold by Yusuf.').  % passive
amem_replay_read('', 'The garden has been designed by Felix.').  % passive
amem_replay_read('', 'Noor watched the sailor with the loud voice.').  % pp_attachment
amem_replay_read('', 'Priya poked the woman with the blue coat.').  % pp_attachment
amem_replay_read('', 'Because she had missed the bus, Mei gave Kofi a lift.').  % pronoun_reference
amem_replay_read('', 'Because they were lost, Felix asked Priya for directions.').  % pronoun_reference
amem_replay_read('', 'Do you know where Diego planted the tulips?').  % questions
amem_replay_read('', 'I wonder when Hana met the new neighbours.').  % questions
amem_replay_read('Jonas, who worked as a farmer in Dublin, bought a guitar on Saturday. The guitar was given to Amara by Jonas because Amara had asked for one. Amara said that the guitar was heavy.', 'When did Jonas buy the guitar?').  % reading
amem_replay_read('On Thursday, Elena, who worked as a baker in Hanoi, bought a guitar. Because Amara needed one for work, Elena gave the guitar to Amara. According to Amara, the guitar was heavy.', 'What did Elena buy?').  % reading
amem_replay_read('', 'The goat the goose bit came back.').  % relative_clauses
amem_replay_read('', 'The goose that the rabbit chased came back.').  % relative_clauses
amem_replay_read('Entry: Finger is any of the four slender jointed parts of the hand besides the thumb.', 'What is a finger?').  % retelling
amem_replay_read('Entry: A mother is a female parent. Like all humans, it is intelligent and bipedal.', 'Tell me about mothers.').  % retelling
amem_replay_read('', 'First close the valve, then restart the server.').  % technical
amem_replay_read('', 'First restart the server, then back up the database.').  % technical
amem_replay_read('', 'Felix needs the file.').  % word_senses
amem_replay_read('', 'Priya adjusted the pitch of the note.').  % word_senses

% The closed-book replay lessons (they start with a tab: no context).
amem_closed_replay([], []).
amem_closed_replay([L|Ls], Out) :-
    ( atom_codes(L, [0'\t|_]) -> Out = [L|Rest] ; Out = Rest ), amem_closed_replay(Ls, Rest).

amem_take(0, _, []) :- !.
amem_take(_, [], []) :- !.
amem_take(N, [X|Xs], [X|Ys]) :- N1 is N - 1, amem_take(N1, Xs, Ys).


% ------------------------------------------------------------------ notes
%
% Anything else given to learn (":learn" with text its rules cannot read
% as a fact, or a text file) is kept word for word, a sentence at a time:
% aeterna_memory_fact(note:<n>, line, <k>, Sentence), <n> one per text,
% <k> its sentences in order. Asked about, its rules find the sentences
% that share the most words with the question; Intellectus may read them
% to answer, checked against them, and otherwise the sentence is quoted.

% aeterna_memory_note(+Text, -Count): keep Text's sentences; Count kept.
aeterna_memory_note(Text, Count) :-
    aeterna_sentences(Text, Ss0),
    amem_note_sentences(Ss0, Ss),
    Ss \= [],
    amem_next_note(N), number_codes(N, Nc), atom_codes(Na, Nc), atomic_list_concat_(['note:', Na], Subj),
    amem_keep_lines(Ss, Subj, 1, Count), !.

amem_note_sentences([], []).
amem_note_sentences([S|Ss], Out) :-
    atom_codes(S, Cs0), aeterna_trim(Cs0, Cs),
    (   Cs \= [], ag_tokens(S, Ws), Ws \= [] -> atom_codes(T, Cs), Out = [T|Rest]
    ;   Out = Rest
    ),
    amem_note_sentences(Ss, Rest).

amem_next_note(N) :-
    findall(K, ( aeterna_memory_fact(S, line, _, _), amem_after('note:', S, A), atom_codes(A, Cs), number_codes(K, Cs) ), Ks),
    amem_max(Ks, 0, M), N is M + 1.
amem_max([], M, M).
amem_max([K|Ks], M0, M) :- ( K > M0 -> M1 = K ; M1 = M0 ), amem_max(Ks, M1, M).

amem_keep_lines([], _, K, C) :- C is K - 1.
amem_keep_lines([S|Ss], Subj, K, C) :-
    number_codes(K, Kc), atom_codes(Ka, Kc),
    assertz(aeterna_memory_fact(Subj, line, Ka, S)),
    K1 is K + 1, amem_keep_lines(Ss, Subj, K1, C).

% The question's words, each as the stems it may appear as in a sentence:
% its own, and an irregular verb's other forms ("begin": began, begun).
amem_question_groups(Text, Groups) :-
    ag_tokens(Text, Ts), ag_lowers(Ts, Ls0), amem_dedup(Ls0, Ls),
    findall(G, ( aeterna_member(L, Ls), \+ ag_stop(L), \+ amem_asking_word(L),
                 atom_length(L, Len), Len >= 3, amem_forms(L, G) ), Groups).
amem_forms(L, G) :-
    ag_norm(L, N),
    findall(F, ( amem_irregular(B, P, Q),
                 aeterna_memberchk(L, [B, P, Q]), aeterna_member(F0, [B, P, Q]), ag_norm(F0, F) ), Fs),
    %  "escape" is also "escap", as the stem of "escaped" and "escaping" is
    %  (a conversation with Aeterna, 2026-12-28: "What did she escape from?").
    (   atom_codes(N, Nc), aeterna_append(Stem, [0'e], Nc), aeterna_length(Stem, SL), SL >= 3
    ->  atom_codes(Ne, Stem), Es = [Ne] ; Es = [] ),
    aeterna_append(Fs, Es, Fs1),
    amem_dedup([N|Fs1], G).


amem_irregular(be, was, been).
amem_irregular(begin, began, begun).
amem_irregular(break, broke, broken).
amem_irregular(bring, brought, brought).
amem_irregular(build, built, built).
amem_irregular(buy, bought, bought).
amem_irregular(catch, caught, caught).
amem_irregular(choose, chose, chosen).
amem_irregular(come, came, come).
amem_irregular(do, did, done).
amem_irregular(draw, drew, drawn).
amem_irregular(drink, drank, drunk).
amem_irregular(drive, drove, driven).
amem_irregular(eat, ate, eaten).
amem_irregular(fall, fell, fallen).
amem_irregular(feel, felt, felt).
amem_irregular(fight, fought, fought).
amem_irregular(find, found, found).
amem_irregular(fly, flew, flown).
amem_irregular(forget, forgot, forgotten).
amem_irregular(freeze, froze, frozen).
amem_irregular(get, got, gotten).
amem_irregular(give, gave, given).
amem_irregular(go, went, gone).
amem_irregular(grow, grew, grown).
amem_irregular(have, had, had).
amem_irregular(hear, heard, heard).
amem_irregular(hide, hid, hidden).
amem_irregular(hold, held, held).
amem_irregular(keep, kept, kept).
amem_irregular(know, knew, known).
amem_irregular(lead, led, led).
amem_irregular(leave, left, left).
amem_irregular(lend, lent, lent).
amem_irregular(lie, lay, lain).
amem_irregular(lose, lost, lost).
amem_irregular(make, made, made).
amem_irregular(mean, meant, meant).
amem_irregular(meet, met, met).
amem_irregular(pay, paid, paid).
amem_irregular(ride, rode, ridden).
amem_irregular(ring, rang, rung).
amem_irregular(rise, rose, risen).
amem_irregular(run, ran, run).
amem_irregular(say, said, said).
amem_irregular(see, saw, seen).
amem_irregular(sell, sold, sold).
amem_irregular(send, sent, sent).
amem_irregular(shake, shook, shaken).
amem_irregular(shine, shone, shone).
amem_irregular(shoot, shot, shot).
amem_irregular(show, showed, shown).
amem_irregular(sing, sang, sung).
amem_irregular(sink, sank, sunk).
amem_irregular(sit, sat, sat).
amem_irregular(sleep, slept, slept).
amem_irregular(speak, spoke, spoken).
amem_irregular(spend, spent, spent).
amem_irregular(stand, stood, stood).
amem_irregular(steal, stole, stolen).
amem_irregular(stick, stuck, stuck).
amem_irregular(strike, struck, struck).
amem_irregular(swim, swam, swum).
amem_irregular(take, took, taken).
amem_irregular(teach, taught, taught).
amem_irregular(tear, tore, torn).
amem_irregular(tell, told, told).
amem_irregular(think, thought, thought).
amem_irregular(throw, threw, thrown).
amem_irregular(understand, understood, understood).
amem_irregular(wake, woke, woken).
amem_irregular(wear, wore, worn).
amem_irregular(win, won, won).
amem_irregular(write, wrote, written).
amem_irregular(lay, laid, laid).
amem_irregular(fall, fell, fallen).
amem_irregular(bear, bore, born).
amem_irregular(found, founded, founded).

% The question's content stems: not stop words, nor the words of asking.
amem_content_stems(Text, Stems) :-
    ag_tokens(Text, Ts), ag_lowers(Ts, Ls),
    findall(N, ( aeterna_member(L, Ls), \+ ag_stop(L), \+ amem_asking_word(L),
                 atom_length(L, Len), Len >= 3, ag_norm(L, N) ), Stems0),
    amem_dedup(Stems0, Stems).
amem_asking_word(W) :- aeterna_memberchk(W, [tell, know, told, gave, give, say, said, explain, describe,
    please, anything, something, me, my, i, 'i\'m', 'what\'s', 'who\'s', why, whose, whom, does, did, mean]).
amem_dedup([], []).
amem_dedup([X|Xs], Ys) :- ( aeterna_memberchk(X, Xs) -> Ys = Ys1 ; Ys = [X|Ys1] ), amem_dedup(Xs, Ys1).


% The best sentence for a question. Each question word counts by how rare
% it is among the lines (a word in most of them, like the subject of a
% whole text, tells little), and more where the sentence opens with it (it
% is what the sentence is about). At least half the question's words that
% are not common must be found, and one; ties to the earlier line.
amem_note_best(Input, Subj, K, Sentence) :-
    amem_question_groups(Input, Qs), Qs \= [],
    findall(S-Kk-Se-Ss, ( aeterna_memory_fact(S, line, Kk, Se), amem_line_stems(S, Kk, Se, Ss) ), Lines),
    Lines \= [],
    aeterna_length(Lines, NL),
    amem_weights(Qs, Lines, NL, Ws0),
    findall(W, ( aeterna_member(_-W-rare, Ws0) ), Rare), aeterna_length(Rare, NR0),
    %  When no word is rare (a single note, or every line names it), all count.
    (   NR0 > 0 -> Ws = Ws0, NR = NR0
    ;   amem_all_rare(Ws0, Ws), findall(x, aeterna_member(_-_-rare, Ws), Xs), aeterna_length(Xs, NR)
    ),
    NR > 0,
    Need is max(1, (NR + 1) // 2),
    findall(Sc-(S-Kk-Se),
            ( aeterna_member(S-Kk-Se-Ss, Lines),
              amem_line_score(Ws, Se, Ss, 0, Sc, 0, Found), Found >= Need ),
            Scored),
    amem_best(Scored, _-(Subj-K-Sentence)).

% Each question word's forms, weight and whether it is rare (in at most
% half the lines).
amem_weights([], _, _, []).
amem_weights([G|Gs], Lines, NL, [G-W-Kind|Ws]) :-
    amem_df(G, Lines, Df),
    W is log((NL + 1) / (Df + 0.5)),
    %  A word in no line cannot pick one, and does not count toward the
    %  words a line must match.
    ( Df =:= 0 -> Kind = absent ; Df * 2 =< NL -> Kind = rare ; Kind = common ),
    amem_weights(Gs, Lines, NL, Ws).
amem_all_rare([], []).
amem_all_rare([G-W-K|Xs], [G-W-K1|Ys]) :- ( K == absent -> K1 = absent ; K1 = rare ), amem_all_rare(Xs, Ys).

amem_df(G, Lines, Df) :-
    findall(x, ( aeterna_member(_-_-_-Ss, Lines), once(( aeterna_member(F, G), aeterna_memberchk(F, Ss) )) ), Xs),
    aeterna_length(Xs, Df).

amem_line_score([], _, _, Sc, Sc, F, F).
amem_line_score([G-W-Kind|Ws], Se, Ss, Sc0, Sc, F0, F) :-
    (   aeterna_member(Fm, G), aeterna_memberchk(Fm, Ss)
    ->  ( amem_opens_with(Se, G) -> Bonus = 0.5 ; Bonus = 0.0 ),
        Sc1 is Sc0 + W + Bonus,
        ( Kind == rare -> F1 is F0 + 1 ; F1 = F0 )
    ;   Sc1 = Sc0, F1 = F0
    ),
    amem_line_score(Ws, Se, Ss, Sc1, Sc, F1, F).

amem_opens_with(Se, G) :-
    ag_tokens(Se, Ts), amem_take(3, Ts, Front), ag_lowers(Front, Ls), ag_norms(Ls, Ns),
    aeterna_member(F, G), aeterna_memberchk(F, Ns), !.

% A line's stems; one that opens with a pronoun ("It ended the war.") also
% has those of the line before, which it is about.
amem_line_stems(S, K, Se, Stems) :-
    amem_content_stems(Se, Own),
    %  A pronoun in its first words ("It was ...", "Not only was he ...")
    %  is about the line before.
    (   ag_tokens(Se, Ts), amem_front(6, Ts, Front),
        aeterna_member(P, Front), aeterna_lower_atom(P, Pl),
        aeterna_memberchk(Pl, [it, they, he, she, this, these, its, their, his, her, him, them, 'it\'s', 'they\'re']),
        amem_line_before(S, K, Before)
    ->  amem_content_stems(Before, Prev), aeterna_append(Own, Prev, Stems)
    ;   Stems = Own
    ).

amem_front(0, _, []) :- !.
amem_front(_, [], []) :- !.
amem_front(N, [X|Xs], [X|Ys]) :- M is N - 1, amem_front(M, Xs, Ys).

% The line before line K of note S: the note's own, or for its first line
% the last line of the note given before it ("Not only was he ..." given
% after "George Washington was ...").
amem_line_before(S, K, Before) :-
    atom_codes(K, Kc), number_codes(N, Kc),
    (   N > 1
    ->  M is N - 1, number_codes(M, Mc), atom_codes(Ma, Mc), aeterna_memory_fact(S, line, Ma, Before)
    ;   amem_after('note:', S, D), atom_codes(D, Dc), number_codes(Dn, Dc), Dn > 1,
        Pn is Dn - 1, number_codes(Pn, Pc), atom_codes(Pa, Pc), atomic_list_concat_(['note:', Pa], Ps),
        findall(L-Se, ( aeterna_memory_fact(Ps, line, La, Se), atom_codes(La, Lc), number_codes(L, Lc) ), Ls),
        amem_best(Ls, _-Before)
    ).

amem_best([X], X) :- !.
amem_best([S-V|Xs], Best) :- amem_best(Xs, S2-V2), ( S >= S2 -> Best = S-V ; Best = S2-V2 ).

% aeterna_memory_note_passage(+Input, -Passage, -Best): for a question about
% what was given to learn, the best sentence with the ones either side of
% it (what Intellectus reads), and the best sentence alone (what is quoted).
aeterna_memory_note_passage(Input, Passage, Best) :-
    amem_note_asked(Input),
    amem_note_best(Input, Subj, K, Best),
    amem_note_answers(Input, Best),
    amem_note_window(Subj, K, Passage), !.
aeterna_memory_note_passage(Input, Passage, Best) :-
    amem_note_pronoun_asked(Input),
    amem_latest_note(Subj),
    aeterna_memory_fact(Subj, line, '1', Best),
    amem_note_window(Subj, '1', Passage), !.

% "What did she do?", "Who was he?", "Tell me about her.": nothing asked
% but who the pronoun is, and a pronoun is about the text given last. Its
% first sentence says who it is about ("Harriet Tubman was an American
% abolitionist."). A conversation with Aeterna, 2026-12-28.
amem_note_pronoun_asked(Input) :-
    ag_tokens(Input, Ts0), amem_words_only(Ts0, Ts1), ag_lowers(Ts1, Ts),
    (   Ts = [what, Aux, P, do], aeterna_memberchk(Aux, [did, does, do])
    ;   Ts = [who, Be, P], aeterna_memberchk(Be, [was, is, were, are])
    ;   Ts = [tell, me, about, P]
    ),
    aeterna_memberchk(P, [she, he, they, her, him, them]), !.

% The note given last: note:N with the largest N.
amem_latest_note(Subj) :-
    findall(N-S, ( aeterna_memory_fact(S, line, '1', _), amem_after('note:', S, D),
                   atom_codes(D, Dc), number_codes(N, Dc) ), Ns),
    Ns \= [], amem_best(Ns, _-Subj).

amem_note_asked(Input) :-
    ( amem_question(Input) ; amem_tokens(Input, _, [W|_]), aeterna_memberchk(W, [tell, explain, describe]) ), !.

% aeterna_memory_note_partial(+Input, -Reply): the best note is about the
% question's subject but matches nothing else it asks ("When was Martin
% Luther King born?" with only "Martin Luther King fought for civil
% rights."): it says what it was told, and that it goes no further.
aeterna_memory_note_partial(Input, Reply) :-
    amem_note_asked(Input),
    amem_note_best(Input, _, _, Best),
    \+ amem_note_answers(Input, Best), !,
    amem_no_stop(Best, Bare0),
    %  "The war ended ..." -> "the war ended ..."; a name keeps its capital
    %  (one the question also writes with a capital).
    (   ag_tokens(Bare0, [W|_]), ag_tokens(Input, Ts), aeterna_memberchk(W, Ts) -> Bare = Bare0
    ;   ag_tokens(Bare0, [W, W2|_]), ag_capital(W2), W2 \== 'I',
        aeterna_lower_atom(W, Lw), \+ ag_stop(Lw) -> Bare = Bare0   % "Martin Luther King ..."
    ;   amem_uncap(Bare0, Bare)
    ),
    atomic_list_concat_(['You only told me that ', Bare, '.'], Reply).

% A note answers a question when it matches something the question asks
% besides its subject (its capitalised words) and generic words; a
% question asking nothing more ("Who was George Washington?") is answered
% by any note about the subject.
amem_note_answers(Input, Best) :-
    %  "What is a racist?" asks what the word means: a note that only uses
    %  it ("... disobeying racist laws") does not say.
    (   amem_definition_asked(Input, X) -> amem_note_defines(Best, X) ; true ),
    amem_question_groups(Input, Qs),
    ag_tokens(Input, Ts),
    findall(L, ( aeterna_member(T, Ts), ag_capital(T), aeterna_lower_atom(T, L0), ag_norm(L0, L) ), Caps),
    findall(G, ( aeterna_member(G, Qs),
                 \+ ( aeterna_member(F, G), aeterna_memberchk(F, Caps) ),
                 \+ ( aeterna_member(F, G), amem_generic(F) ) ), Others),
    (   Others == [] -> true
    ;   amem_content_stems(Best, Ss),
        aeterna_member(G, Others), aeterna_member(F, G), aeterna_memberchk(F, Ss)
    ), !.

% amem_definition_asked(+Input, -Stem): "What is a racist?", "What are
% racists?", "What does racist mean?", "Who is a racist?": the stem of
% the one lower-case word asked about.
amem_definition_asked(Input, F) :-
    ag_tokens(Input, Ts0), amem_words_only(Ts0, Ts),
    (   Ts = [What, Is | Rest], aeterna_memberchk(What, [what, 'What', who, 'Who']),
        aeterna_memberchk(Is, [is, are, was, were]),
        ( Rest = [D, W], aeterna_memberchk(D, [a, an, the]) ; Rest = [W] )
    ;   Ts = [What, does, W, mean], aeterna_memberchk(What, [what, 'What'])
    ),
    \+ ag_capital(W), \+ ag_stop(W), ag_norm(W, F), !.

% amem_note_defines(+Note, +Stem): the note says what the word is: "A
% racist is ...", "Racists are ...", "Racist means ...".
amem_note_defines(Note, F) :-
    ag_tokens(Note, Ts0), amem_words_only(Ts0, Ts1), ag_lowers(Ts1, Ts),
    ( Ts = [D, W, V | _], aeterna_memberchk(D, [a, an, the]) ; Ts = [W, V | _] ),
    aeterna_memberchk(V, [is, are, was, were, means, mean, refers]),
    ag_norm(W, F), !.

amem_words_only([], []).
amem_words_only([T|Ts], Ws) :-
    (   \+ aeterna_memberchk(T, ['?', '.', '!', ',', ';', ':']) -> Ws = [T|Ws1] ; Ws = Ws1 ),
    amem_words_only(Ts, Ws1).

amem_generic(F) :-
    aeterna_member(W, [happen, happened, know, tell, mean, say, about, thing, things, anything, something,
                       info, information, more, else, stuff]),
    ag_norm(W, F), !.

amem_note_window(Subj, K, Passage) :-
    atom_codes(K, Kc), number_codes(N, Kc), Q is N + 1,
    ( amem_line_before(Subj, K, B) -> Bs = [B] ; Bs = [] ),
    findall(S, ( aeterna_member(I, [N, Q]), number_codes(I, Ic), atom_codes(Ia, Ic),
                 aeterna_memory_fact(Subj, line, Ia, S) ), Ss),
    aeterna_append(Bs, Ss, All),
    amem_join_acks(All, Passage).

% aeterna_memory_reading_ok(+Passage, +Reading): Intellectus's answer from
% notes is said only in the passage's own words and order: each of its
% sentences (after a "Yes," or "No," and "The passage says") a run of the
% passage's words, of two words or more. Its words alone being the
% passage's is not enough: "Not was a first president of America." is not.
aeterna_memory_reading_ok(Passage, Reading) :-
    ag_tokens(Passage, Pt0), ag_lowers(Pt0, Pt),
    aeterna_sentences(Reading, Rs), Rs \= [],
    amem_runs_of(Rs, Pt), !.
% aeterna_memory_recall_ok(+Recalled): what Intellectus recalled with no
% context (from its adapter) is something the user told it: each sentence
% word for word in one thing it keeps, a note's line or a fact as it says
% it back ("Your dog is called Rex."), and at least one of three words or
% more. A reading ("The question asks ...") never is.
aeterna_memory_recall_ok(Recalled) :-
    aeterna_sentences(Recalled, Rs), Rs \= [],
    findall(T, amem_kept_text(T), Ts), Ts \= [],
    amem_each_kept(Rs, Ts),
    once(( aeterna_member(R, Rs), ag_tokens(R, [_, _, _|_]) )), !.
amem_each_kept([], _).
amem_each_kept([R|Rs], Ts) :-
    once(( aeterna_member(T, Ts), ag_tokens(T, Pt0), ag_lowers(Pt0, Pt), amem_runs_of([R], Pt) )),
    amem_each_kept(Rs, Ts).
amem_kept_text(T) :- aeterna_memory_fact(_, line, _, T).
amem_kept_text(T) :- aeterna_memory_fact(user, R, V, _), amem_user_sentence(second, R, V, T).
amem_kept_text(T) :- aeterna_memory_fact(_, R, _, T), R \== line.
amem_kept_text(T) :- aeterna_memory_fact(S, R, _, _), R == (is), S \== user,
                     ( amem_topic_reply(S, T) ; amem_topic_entry(S, T) ).
amem_kept_text(T) :- aeterna_memory_fact(S, R, V, _), R == (is), S \== user, amem_topic_sentence(S, V, T).

amem_runs_of([], _).
amem_runs_of([R|Rs], Pt) :-
    ag_tokens(R, Rt0), ag_lowers(Rt0, Rt1), amem_drop_lead(Rt1, Rt),
    (   Rt = [] -> true
    ;   Rt = [_, _|_], aeterna_append(_, Tail, Pt), aeterna_append(Rt, _, Tail)
    ),
    amem_runs_of(Rs, Pt).
amem_drop_lead([W|Ws], Out) :- aeterna_memberchk(W, [yes, no]), !, amem_drop_lead(Ws, Out).
amem_drop_lead([the, passage, says|Ws], Ws) :- !.
amem_drop_lead(Ws, Ws).

% Lessons from notes: each sentence retold from itself, and closed-book
% (remembered with no context), asked about by its key word. Reading it
% among its neighbours is what Intellectus already does at run time.
amem_note_lesson(Line) :-
    aeterna_memory_fact(_, line, _, S),
    (   amem_note_definition(S, D, W)
    ->  %  "A racist is ...": asked as what the word means.
        ( ag_tokens(S, Ts), aeterna_memberchk(are, Ts), \+ aeterna_memberchk(is, Ts) -> Is = 'are ' ; Is = 'is ' ),
        (   atomic_list_concat_(['Entry: ', S, '\tWhat ', Is, D, '?\t', S], Line)
        ;   atomic_list_concat_(['\tWhat ', Is, D, '?\t', S], Line)
        ;   atomic_list_concat_(['\tWhat does ', W, ' mean?\t', S], Line)
        )
    ;   amem_note_key_lesson(S, Line)
    ).
amem_note_key_lesson(S, Line) :-
    amem_note_key(S, Key),
    (   atomic_list_concat_(['Entry: ', S, '\tTell me about ', Key, '.\t', S], Line)
    ;   atomic_list_concat_(['\tTell me about ', Key, '.\t', S], Line)
    ;   atomic_list_concat_(['\tWhat do you know about ', Key, '?\t', S], Line)
    ).

% amem_note_definition(+Note, -Asked, -Word): "A racist is ...": Asked
% "a racist", Word "racist"; "Penguins are ...": "penguins".
amem_note_definition(S, Asked, W) :-
    ag_tokens(S, Ts0), amem_words_only(Ts0, Ts1), ag_lowers(Ts1, Ts),
    (   Ts = [D, W, V | _], aeterna_memberchk(D, [a, an]), atomic_list_concat_([D, ' ', W], Asked)
    ;   Ts = [W, V | _], Asked = W
    ),
    aeterna_memberchk(V, [is, are, means]),
    \+ ag_stop(W), Ts1 = [F|_], \+ ( ag_capital(F), Ts = [W|_], Ts1 = [_, C|_], ag_capital(C) ), !.

% A sentence's key: its first name (capitals from the first word, when
% the first word is not a common word), else a name past the first word,
% else its longest content word.
amem_note_key(S, Key) :-
    ag_tokens(S, [W|Rest]), ag_capital(W), W \== 'I',
    aeterna_lower_atom(W, L), \+ ag_stop(L), \+ amem_asking_word(L),
    amem_capital_run(Rest, More), More \== [], !,
    aeterna_join_words([W|More], Key).
amem_note_key(S, Key) :-
    ag_tokens(S, [_|Later]), aeterna_append(_, [W|Rest], Later), ag_capital(W), W \== 'I', !,
    amem_capital_run(Rest, More), aeterna_join_words([W|More], Key).

amem_note_key(S, Key) :-        % "The war ended in 1648.": the war
    ag_tokens(S, [The, N|_]), aeterna_lower_atom(The, the),
    \+ ag_capital(N), \+ ag_stop(N), !,
    atomic_list_concat_(['the ', N], Key).
amem_note_key(S, Key) :-
    ag_tokens(S, Ts), ag_lowers(Ts, Ls),
    findall(Len-L, ( aeterna_member(L, Ls), \+ ag_stop(L), \+ amem_asking_word(L), atom_length(L, Len) ), Cs),
    Cs \= [], amem_best(Cs, _-Key).

% The capitals after a name's first word ("Thirty Years War", "Treaty of
% Westphalia"): "of" only between two of them.
amem_capital_run([W|Ws], [W|Ms]) :- ag_capital(W), W \== 'I', !, amem_capital_run(Ws, Ms).
amem_capital_run([of, W|Ws], [of, W|Ms]) :- ag_capital(W), !, amem_capital_run(Ws, Ms).
amem_capital_run(_, []).

% For the chat: the acknowledgement of a text kept as notes, and the two
% halves of a note's answer.
aeterna_memory_note_ack(Text, Ack) :-
    aeterna_memory_note(Text, N),
    (   N =:= 1 -> Ack = 'I\'ll keep what you gave me, word for word.'
    ;   number_codes(N, Nc), atom_codes(Na, Nc),
        atomic_list_concat_(['I\'ll keep what you gave me, word for word: ', Na, ' sentences.'], Ack)
    ).
aeterna_memory_note_passage_text(Input, Passage) :- aeterna_memory_note_passage(Input, Passage, _).
aeterna_memory_note_best_text(Input, Best) :- aeterna_memory_note_passage(Input, _, Best).
