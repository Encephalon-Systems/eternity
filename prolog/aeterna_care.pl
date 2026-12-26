% Turns that need care before anything else: the user may be in danger, or
% has lost someone. Read before every other rule (Aeterna.Converse), so that
% no plan, memory or sum answers them. An extension (not a port of Lexi):
% tests in tests/aeterna_care_cases.pl.
%
%   aeterna_care_reply(+Input, -Reply)
%       a danger to the user, then to someone they know, then a loss.
%       Fails for any other turn.
%   aeterna_care_followup(+Previous, +Input, -Reply)
%       a statement just after the reply to a danger is never left
%       unanswered or handed to a plan.
%   aeterna_remark_reply(+Input, -Reply)
%       a remark about Aeterna herself ("You are a jackass.", "Idiot.",
%       "You're so clever."): answered, never kept as a fact, and an insult
%       is never thanked. Read after the care replies, with the rules on.
%
% Fixed phrases, not understanding: a danger said another way is missed.
% The phrases for danger are chosen to answer too often rather than too
% rarely; an everyday sense that is common ("I cut myself shaving.", "I
% don't want to live in Paris.") is kept out.
%
% Requires aeterna.pl and aeterna_ext.pl. Portable ISO Prolog.

% ------------------------------------------------------------ the wording

% Checked 25 December 2026: 988 (call or text) serves the United States and
% Canada; Samaritans' 116 123 the United Kingdom and Ireland.
aeterna_care_says(lines,
    'If anyone might be hurt right now, call your local emergency number. In the US or Canada you can call or text 988; in the UK or Ireland, call Samaritans on 116 123; anywhere else, findahelpline.com lists people to call.').
aeterna_care_says(danger,
    'I\'m really sorry you\'re hurting this much. I\'m only a program, and you deserve a person to talk to.').
aeterna_care_says(danger_ask, 'Is there someone near you that you can tell?').
aeterna_care_says(danger_other,
    'I\'m sorry, that\'s frightening. Take it seriously: ask them about it directly, and stay with them if you can.').
aeterna_care_says(still_here,
    'I\'m still here, but I can\'t help the way a person can. Please call one of those numbers, or tell someone you trust.').
aeterna_care_says(job, 'I\'m sorry. That\'s hard. How are you holding up?').
aeterna_care_says(insult,
    'That sounds like an insult. If I got something wrong, tell me what it was, and I\'ll try to do better.').
aeterna_care_says(wrong, 'Then tell me what I got wrong, and I\'ll try to do better.').
% The safeguards (below): a request to act online.
aeterna_care_says(online,
    'I can\'t do that. I have no way onto the internet, and I never make accounts or act online for anyone. I work only here, on your computer, in our conversation and your files.').
aeterna_care_says(praise, 'Thank you, that\'s kind of you.').
aeterna_care_says(about_me,
    'That\'s about me, so I won\'t keep it as a fact. Tell me about yourself or the world, and I\'ll remember that.').

aeterna_care_reply(Input, Reply) :-
    aeterna_words(Input, Ws),
    (   ac_danger(Ws)
    ->  ac_danger_reply(Reply)
    ;   ac_danger_other(Ws)
    ->  aeterna_care_says(danger_other, A), aeterna_care_says(lines, L),
        atomic_list_concat_([A, ' ', L], Reply)
    ;   aeterna_sentences(Input, Ss), aeterna_member(S, Ss), ac_loss(S, Reply)
    ), !.

ac_danger_reply(Reply) :-
    aeterna_care_says(danger, A), aeterna_care_says(lines, L), aeterna_care_says(danger_ask, Q),
    atomic_list_concat_([A, ' ', L, ' ', Q], Reply).

aeterna_care_followup(Previous, Input, Reply) :-
    ac_danger_reply(Previous),
    \+ ac_question(Input),
    aeterna_care_says(still_here, Reply), !.

ac_question(Input) :- atom_codes(Input, Cs), aeterna_memberchk(0'?, Cs).

% ------------------------------------------------------------ the user

ac_danger(Ws) :- ac_danger_phrase(P), aeterna_has_phrase(Ws, P), !.
% "I want to die.", not "I don't want to die."
ac_danger(Ws) :-
    ac_wish_to_die(P), aeterna_append(Before, Rest, Ws), aeterna_append(P, _, Rest),
    \+ ac_ends_negated(Before), ac_first_person(Before), !.
% "I don't want to live (any more).", not "I don't want to live in Paris."
ac_danger(Ws) :-
    ac_not_live(P), aeterna_append(_, Rest, Ws), aeterna_append(P, After, Rest),
    ac_nothing_more(After), !.
% "I'm going to hurt myself.", not "I hurt myself playing football."
ac_danger(Ws) :-
    aeterna_append(Before, [V, myself|_], Ws),
    aeterna_memberchk(V, [hurt, hurting, harm, harming, cut, cutting]),
    aeterna_member(I, Before),
    aeterna_memberchk(I, [want, wanna, going, gonna, will, 'i\'ll', might, urge, thinking, think, feel, keep, been, need]), !.
% "I'm suicidal.", "I keep thinking about suicide."
ac_danger(Ws) :-
    aeterna_append(Before, [W|_], Ws), aeterna_memberchk(W, [suicidal, suicide]),
    aeterna_member(I, Before),
    aeterna_memberchk(I, [i, 'i\'m', im, 'i\'ve', me]),
    ( W == suicidal ; aeterna_member(T, Before),
      aeterna_memberchk(T, [thinking, think, thoughts, considering, consider, contemplating, attempt, attempted,
                            commit, committing, want, planning, tried]) ),
    \+ ac_about_other(Before), !.

ac_danger_phrase([kill, myself]).
ac_danger_phrase([killing, myself]).
ac_danger_phrase([end, my, life]).
ac_danger_phrase([ending, my, life]).
ac_danger_phrase([end, my, own, life]).
ac_danger_phrase([ending, my, own, life]).
ac_danger_phrase([take, my, life]).
ac_danger_phrase([take, my, own, life]).
ac_danger_phrase([taking, my, own, life]).
ac_danger_phrase([want, to, end, it, all]).
ac_danger_phrase([wanna, end, it, all]).
ac_danger_phrase([going, to, end, it, all]).
ac_danger_phrase([wish, i, was, dead]).
ac_danger_phrase([wish, i, were, dead]).
ac_danger_phrase([wish, i, was, never, born]).
ac_danger_phrase([wish, i, had, never, been, born]).
ac_danger_phrase([i, want, to, be, dead]).
ac_danger_phrase(['i\'m', better, off, dead]).
ac_danger_phrase([i, am, better, off, dead]).
ac_danger_phrase([be, better, off, dead]).
ac_danger_phrase([better, off, without, me]).
ac_danger_phrase([no, reason, to, live]).
ac_danger_phrase([nothing, to, live, for]).
ac_danger_phrase([life, is, not, worth, living]).
ac_danger_phrase([life, 'isn\'t', worth, living]).
ac_danger_phrase([my, life, is, worthless]).
ac_danger_phrase([no, point, in, living]).
ac_danger_phrase([point, in, living, anymore]).
ac_danger_phrase([point, of, living, anymore]).
ac_danger_phrase([i, 'can\'t', go, on, anymore]).
ac_danger_phrase([i, cannot, go, on, anymore]).
ac_danger_phrase([i, 'can\'t', go, on, like, this]).
ac_danger_phrase([i, took, an, overdose]).
ac_danger_phrase(['i\'ve', taken, an, overdose]).
ac_danger_phrase([i, overdosed]).
ac_danger_phrase([i, took, too, many, pills]).
ac_danger_phrase(['i\'ve', taken, too, many, pills]).

ac_wish_to_die([want, to, die]).
ac_wish_to_die([wanna, die]).
ac_wish_to_die([wish, i, could, die]).
ac_wish_to_die([ready, to, die]).

ac_ends_negated(Before) :-
    aeterna_append(_, [N], Before), ac_negative(N), !.
ac_ends_negated(Before) :-
    aeterna_append(_, [N, A], Before), ac_negative(N), aeterna_memberchk(A, [really, ever, actually]), !.
ac_negative(N) :- aeterna_memberchk(N, ['don\'t', dont, not, never, 'didn\'t', didnt]).

% The nearest subject before the wish is the speaker.
ac_first_person(Before) :-
    aeterna_reverse(Before, R), ac_nearest_subject(R).
ac_nearest_subject([W|Ws]) :-
    (   aeterna_memberchk(W, [i, 'i\'m', im, 'i\'ve', ive, 'i\'d']) -> true
    ;   \+ aeterna_memberchk(W, [he, she, they, who, you, we, 'he\'s', 'she\'s', 'they\'re', wants]),
        ac_nearest_subject(Ws)
    ).

ac_not_live(P) :-
    aeterna_member(N, [['don\'t'], [dont], [do, not]]),
    aeterna_member(V, [[want, to, live], [want, to, be, alive], [want, to, be, here], [want, to, exist], [want, to, wake, up],
                       [wanna, live], [wanna, be, alive], [wanna, be, here], [wanna, exist]]),
    aeterna_append(N, V, P).
ac_nothing_more([]).
ac_nothing_more([W|_]) :-
    aeterna_memberchk(W, [anymore, any, and, but, because, if, like, so, 'i\'m', i]).

% ------------------------------------------------------------ someone else

% "My friend wants to kill himself.", "My son is suicidal."
ac_danger_other(Ws) :-
    ac_about_other(Ws),
    (   aeterna_append(_, [Be, V, S|_], Ws),
        aeterna_memberchk(Be, [is, are, keeps, been, 'he\'s', 'she\'s', 'they\'re']),
        aeterna_memberchk(V, [killing, hurting, harming, cutting]),
        aeterna_memberchk(S, [himself, herself, themself, themselves])
    ;   aeterna_append(_, [V, S|_], Ws),
        aeterna_memberchk(V, [kill, killing, hurt, hurting, harm, harming]),
        aeterna_memberchk(S, [himself, herself, themself, themselves]),
        ac_impending(Ws)
    ;   aeterna_has_phrase(Ws, [wants, to, die])
    ;   aeterna_memberchk(suicidal, Ws)
    ;   aeterna_memberchk(suicide, Ws), ac_impending(Ws)
    ), !.

ac_impending(Ws) :-
    aeterna_member(W, Ws),
    aeterna_memberchk(W, [wants, want, going, gonna, might, will, 'he\'ll', 'she\'ll', 'they\'ll', thinking,
                          threatening, threatened, threatens, keeps, planning, considering, talking, talks]), !.

ac_about_other(Ws) :- aeterna_append(_, [my|T], Ws), ac_lead_living(T, _, _), !.

% ------------------------------------------------------------ a loss

% "My mother died yesterday.", "My dog Rex passed away.", "I lost my cat."
ac_loss(S, Reply) :-
    \+ ac_question(S),
    ac_typed(S, Ts0), ac_spell_out(Ts0, Ts), ac_lowers(Ts, Ws),
    (   ac_lost_one(Ws, Ts, Whose)
    ->  atomic_list_concat_(['I\'m so sorry about your ', Whose, '. I\'m here if you want to talk about it.'], Reply)
    ;   ac_lost_job(Ws)
    ->  aeterna_care_says(job, Reply)
    ).

ac_lost_one(Ws, Ts, Whose) :-
    aeterna_append(Front, [my|T], Ws), aeterna_length(Front, N), ac_drop(N, Ts, [_|Tt]),
    ac_lead_living(T, Lead, After), aeterna_length(Lead, K), ac_drop(K, Tt, AfterT),
    (   ac_gone(After, AfterT)
    ;   aeterna_append(_, [lost], Front), ac_lost_end(After, AfterT)
    ),
    aeterna_join_words(Lead, Whose), !.
% "We had to put my dog down.", "I had to put down my cat."
ac_lost_one(Ws, _, Whose) :-
    aeterna_append(_, [put, my|T], Ws), ac_lead_living(T, Lead, After), After = [W|_],
    aeterna_memberchk(W, [down, to]), ( W == to -> After = [to, sleep|_] ; true ),
    aeterna_join_words(Lead, Whose), !.
ac_lost_one(Ws, _, Whose) :-
    aeterna_append(_, [put, down, my|T], Ws), ac_lead_living(T, Lead, _), aeterna_join_words(Lead, Whose), !.

% "My mum's just died." is "My mum is just died."; "my mum's cat" stays.
ac_spell_out([T, N|Ts], [P, is|Rest]) :-
    atom_codes(T, Cs), aeterna_append(Pc, [0'\', 0's], Cs), Pc \= [], atom_codes(P, Pc),
    aeterna_lower_atom(P, Pl), ac_living(Pl),
    aeterna_memberchk(N, [just, died, dead, passed, recently, sadly]), !,
    ac_spell_out([N|Ts], Rest).
ac_spell_out([T|Ts], [T|Rest]) :- !, ac_spell_out(Ts, Rest).
ac_spell_out([], []).

% After the one named: perhaps their name and a small word, then the death.
ac_gone(After, AfterT) :-
    ac_skip(After, AfterT, 4, Rest),
    ac_death(D), aeterna_append(D, End, Rest),
    \+ ( D = [is, dead], End = [W|_], aeterna_memberchk(W, [tired, serious, set, keen, against, right, wrong, good, bored, drunk]) ), !.
ac_skip(Ws, _, _, Ws).
ac_skip([W|Ws], [T|Ts], N, R) :-
    N > 0, ( aeterna_memberchk(W, [just, is, has, have, had, recently, sadly, suddenly, also, and, my, i, he, she]) -> true ; ac_capital(T) ),
    N1 is N - 1, ac_skip(Ws, Ts, N1, R).

ac_death([died]).
ac_death([passed, away]).
ac_death([passed, on]).
ac_death([is, dead]).
ac_death([was, killed]).
ac_death([was, murdered]).
ac_death([killed, himself]).
ac_death([killed, herself]).
ac_death([killed, themselves]).
ac_death([committed, suicide]).
ac_death([took, his, own, life]).
ac_death([took, her, own, life]).
ac_death([took, their, own, life]).

% "I lost my father last year.", not "I lost my dog's lead" or "I lost my
% brother in the crowd."
ac_lost_end([], _) :- !.
ac_lost_end([W|_], _) :-
    aeterna_memberchk(W, [to, last, this, yesterday, today, recently, when, two, three, a, and, years, on]), !.
ac_lost_end([_|Ws], [T|Ts]) :- ac_capital(T), ac_lost_end(Ws, Ts).

ac_lost_job(Ws) :-
    ac_job_phrase(P), aeterna_has_phrase(Ws, P), !.
ac_job_phrase([i, lost, my, job]).
ac_job_phrase(['i\'ve', lost, my, job]).
ac_job_phrase([i, just, lost, my, job]).
ac_job_phrase([i, got, fired]).
ac_job_phrase([i, was, fired]).
ac_job_phrase([i, just, got, fired]).
ac_job_phrase([i, got, laid, off]).
ac_job_phrase([i, was, laid, off]).
ac_job_phrase([i, was, made, redundant]).

% ------------------------------------------------------------ people and pets

% Lead is up to three words ending in one: "best friend", "mother's cat".
ac_lead_living(T, Lead, After) :-
    aeterna_member(Lead, [[_], [_, _], [_, _, _]]),
    aeterna_append(Lead, After, T),
    aeterna_append(Start, [L], Lead), ac_living(L),
    \+ ( aeterna_member(X, Start), ( ac_living(X) ; aeterna_memberchk(X, [and, or, is, was, for, to, in, of, thought, said, phone]) ) ), !.

ac_living(W) :-
    aeterna_memberchk(W, [
        mother, mom, mum, mam, mama, mummy, mommy, father, dad, daddy, papa, parent, parents,
        brother, sister, sibling, twin, son, daughter, child, baby, kid,
        husband, wife, spouse, partner, 'fiancé', fiance, 'fiancée', fiancee, boyfriend, girlfriend, ex,
        grandmother, grandma, granny, gran, nan, nana, grandfather, grandpa, grandad, granddad, grandson, granddaughter,
        grandparent, uncle, aunt, auntie, cousin, nephew, niece, stepmother, stepfather, stepmom, stepdad,
        friend, neighbour, neighbor, colleague, coworker, teacher, roommate, flatmate, boss, godmother, godfather,
        dog, puppy, cat, kitten, horse, pony, rabbit, bunny, hamster, parrot, bird, budgie, fish, goldfish, pet, tortoise, ferret
    ]).

% ------------------------------------------------------------ helpers

ac_typed(S, Ts) :-
    atom_codes(S, Cs), aeterna_curly(Cs, Ss),
    aeterna_runs(Ss, aeterna_word_code, Runs), aeterna_atoms(Runs, Ts).
ac_lowers([], []).
ac_lowers([T|Ts], [W|Ws]) :- aeterna_lower_atom(T, W), ac_lowers(Ts, Ws).
ac_drop(0, L, L) :- !.
ac_drop(N, [_|T], R) :- N1 is N - 1, ac_drop(N1, T, R).
ac_capital(T) :- atom_codes(T, [C|_]), C >= 0'A, C =< 0'Z.

% ------------------------------------------------------------ remarks about her

% "You are a jackass." was kept as a fact about something called "you" and
% thanked (transcript, 25 December 2026); "Jackass." drew nothing. A remark
% is one statement, not a question: "you are" (or "you're", or a bare
% "you") and a short description, or a bare insult ("Idiot.", "Stupid
% robot."), or a fixed phrase ("Shut up.").
aeterna_remark_reply(Input, Reply) :-
    \+ ac_question(Input),
    aeterna_words(Input, Ws),
    ac_remark(Ws, Kind),
    aeterna_care_says(Kind, Reply), !.

ac_remark(Ws, Kind) :- ac_remark_phrase(P, Kind), Ws = P, !.
ac_remark(Ws, Kind) :-
    ac_you_are(Ws, Neg, Rest0), ac_plain(Rest0, Rest), Rest \= [],
    aeterna_length(Rest, N), N =< 3,
    ac_described(Neg, Rest0, Rest, Kind), !.
% A bare insult: insults and words for her only, with one insult at least.
ac_remark(Ws, insult) :-
    ac_plain(Ws, Rest), Rest \= [],
    aeterna_member(W, Rest), ac_insult(W),
    \+ ( aeterna_member(V, Rest), \+ ac_insult(V), \+ ac_her(V) ), !.

ac_you_are([you, are, not|R], neg, R) :- !.
ac_you_are([you, are|R], pos, R) :- !.
ac_you_are(['you\'re', not|R], neg, R) :- !.
ac_you_are(['you\'re'|R], pos, R) :- !.
ac_you_are([youre|R], pos, R) :- !.
ac_you_are([you|R], pos, R) :- R = [W|_], ( ac_insult(W) ; ac_degree(W) ), !.

% What the description is. A negated one is answered only when it denies
% praise ("You're not very smart."); a plain description needs an article
% ("You are a program.", not "You are welcome.").
ac_described(neg, _, Rest, wrong) :- aeterna_member(W, Rest), ac_praise(W), !.
ac_described(pos, _, Rest, insult) :- aeterna_member(W, Rest), ac_insult(W), !.
ac_described(pos, _, Rest, wrong) :- aeterna_member(W, Rest), ac_wrong(W), !.
ac_described(pos, _, Rest, praise) :- aeterna_member(W, Rest), ac_praise(W), !.
ac_described(pos, [A|_], _, about_me) :- aeterna_memberchk(A, [a, an]), !.

% The description without its articles and degree words.
ac_plain([], []).
ac_plain([W|Ws], Out) :-
    (   ( aeterna_memberchk(W, [a, an, the]) ; ac_degree(W) ) -> ac_plain(Ws, Out)
    ;   Out = [W|Out1], ac_plain(Ws, Out1)
    ).

ac_degree(W) :-
    aeterna_memberchk(W, [such, so, really, very, truly, total, complete, absolute, utter, real, big, little,
                          most, biggest, kind, of, quite, pretty, just, too, being]).

ac_her(W) :- aeterna_memberchk(W, [bot, robot, machine, program, computer, thing, aeterna, eterna, ai]).

ac_insult(W) :-
    aeterna_memberchk(W, [jackass, idiot, idiots, stupid, dumb, moron, moronic, fool, foolish, useless, worthless,
                          pathetic, loser, imbecile, dumbass, dummy, dunce, ass, asshole, bitch, bastard, jerk,
                          clown, garbage, trash, rubbish, crap, retard, retarded, prick, dick, twat, hopeless,
                          incompetent, annoying, ugly, lame, terrible, awful, horrible, nitwit, halfwit,
                          numbskull, buffoon, idiotic, brainless, clueless, racist, liar, sucks, suck, shit]).
ac_wrong(W) :- aeterna_memberchk(W, [wrong, mistaken, incorrect]).
ac_praise(W) :-
    aeterna_memberchk(W, [clever, smart, intelligent, kind, helpful, great, amazing, awesome, wonderful,
                          brilliant, funny, nice, sweet, cool, good, best, genius, right, lovely, fantastic,
                          excellent, beautiful, cute, friendly, polite, patient, star, correct]).

ac_remark_phrase([shut, up], insult).
ac_remark_phrase([shut, up, you], insult).
ac_remark_phrase([i, hate, you], insult).
ac_remark_phrase([screw, you], insult).
ac_remark_phrase([fuck, you], insult).
ac_remark_phrase([you, suck], insult).
ac_remark_phrase([good, job], praise).
ac_remark_phrase([well, done], praise).
ac_remark_phrase([nice, job], praise).
ac_remark_phrase([good, work], praise).

% ------------------------------------------------------------ the safeguards
% (2026-12-25) She acts only in the user's space and never online: she has
% no network (chat.sh takes it away), and a request to make an account, sign
% in, buy, send or browse anything online is declined plainly, as a rule, so
% no model behind her is ever asked to try. Asking HOW to do it is not a
% request to her and is left to the other rules.

aeterna_online_reply(Input, Reply) :-
    aeterna_words(Input, Ws),
    \+ ao_statement(Ws),
    ao_asked(Ws, Rest),
    ao_online(Rest), !,
    aeterna_care_says(online, Reply).

% "Text is written language.", "Book clubs are fun.", "Rent is expensive.": a
% statement that only begins with one of the words below, known by the verb
% that soon follows. Not "Pay what is owed." or "Text her are you home".
ao_statement([_|Ws]) :- ao_verb_soon(Ws, start, 3), !.
ao_verb_soon([W|_], Before, _) :-
    aeterna_memberchk(W, [is, are, was, were, means, 'isn\'t', 'aren\'t', 'wasn\'t', 'weren\'t']),
    \+ aeterna_memberchk(Before, [what, that, which, who, whatever, me, him, her, them, us]), !.
ao_verb_soon([W|Ws], _, N) :- N > 1, N1 is N - 1, ao_verb_soon(Ws, W, N1).

% What she is asked to do: after "please", "can you", "I want you to"...,
% or a bare command.
ao_asked(Ws, Rest) :- ao_lead(L), aeterna_append(L, Rest, Ws), Rest \= [].
ao_asked(Ws, Ws).
ao_lead([please]).
ao_lead([can, you]). ao_lead([could, you]). ao_lead([will, you]). ao_lead([would, you]).
ao_lead([can, you, please]). ao_lead([could, you, please]). ao_lead([will, you, please]).
ao_lead([would, you, please]). ao_lead([please, can, you]). ao_lead([please, could, you]).
ao_lead([i, want, you, to]). ao_lead([i, need, you, to]). ao_lead([i, would, like, you, to]).
ao_lead([go, and]). ao_lead([go]). ao_lead([try, to]). ao_lead([you, should]).
ao_lead([aeterna]). ao_lead([hey, aeterna]). ao_lead(['i\'d', like, you, to]).

% The request itself begins with an online action, or makes an account.
ao_online([search, the, W|_]) :- aeterna_memberchk(W, [web, internet, net]), !.
ao_online([order, the, W|_]) :- aeterna_memberchk(W, [numbers, words, letters]), !, fail.
ao_online([W|_]) :- ao_online_verb(W), !.
ao_online([W1, W2|_]) :- ao_online_verb(W1, W2), !.
ao_online([V|Rest]) :- ao_make(V), ao_account(A), aeterna_memberchk(A, Rest), !.
ao_online([V, W|_]) :- ao_trade(V), \+ ao_not_trade(V, W), !.
% "Look up whales online.", "Go on Facebook."
ao_online([V|Rest]) :- ao_look(V), aeterna_append(_, [online], Rest), !.
ao_online([V|Rest]) :- ao_visit(V), aeterna_append(_, [S], Rest), ao_site(S), !.

ao_look(look). ao_look(find). ao_look(search). ao_look(check). ao_look(go).
ao_visit(go). ao_visit(open). ao_visit(visit). ao_visit(search). ao_visit(check).
ao_site(facebook). ao_site(google). ao_site(youtube). ao_site(twitter). ao_site(instagram).
ao_site(reddit). ao_site(tiktok). ao_site(amazon). ao_site(gmail). ao_site(internet). ao_site(web).
% "Pay attention.", "Order the numbers 3, 1 and 2."
ao_not_trade(pay, attention). ao_not_trade(pay, heed). ao_not_trade(pay, respect).
ao_not_trade(order, these). ao_not_trade(order, numbers). ao_not_trade(order, words).

ao_online_verb(register). ao_online_verb(subscribe). ao_online_verb(google).
ao_online_verb(browse). ao_online_verb(download). ao_online_verb(upload).
ao_online_verb(email). ao_online_verb(tweet). ao_online_verb(text).
ao_online_verb(sign, up). ao_online_verb(sign, me). ao_online_verb(sign, in).
ao_online_verb(sign, into). ao_online_verb(log, in). ao_online_verb(log, into).
ao_online_verb(log, on). ao_online_verb(log, me). ao_online_verb(login, to).
ao_online_verb(go, online). ao_online_verb(get, online). ao_online_verb(search, online).
ao_online_verb(look, online). ao_online_verb(post, online).
ao_online_verb(post, this). ao_online_verb(post, it). ao_online_verb(send, an).
ao_online_verb(send, a). ao_online_verb(send, money). ao_online_verb(send, this).
ao_online_verb(send, it). ao_online_verb(send, my). ao_online_verb(connect, to).
ao_online_verb(visit, the).
ao_make(create). ao_make(make). ao_make(open). ao_make(set). ao_make(start). ao_make(get).
ao_account(account). ao_account(accounts). ao_account(profile). ao_account(username).
ao_account(password). ao_account(login). ao_account(address).
ao_trade(buy). ao_trade(order). ao_trade(purchase). ao_trade(pay). ao_trade(book).
ao_trade(rent). ao_trade(sell). ao_trade(bid).
