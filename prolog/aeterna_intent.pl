% aeterna_intent.pl: what the user says they are going to do.
%
% "I am going to conduct a test." drew no reply at all (transcript,
% 26 December 2026): Lexi has no plan for it. An extension, so its own file
% and its own cases (tests/aeterna_intent_cases.pl). It is asked last, when no
% other rule or plan has a reply: danger and loss (aeterna_care.pl) and facts
% to keep (aeterna_memory.pl) come long before it.
%
%   aeterna_intent_reply(+Input, -Reply)
%       "When are you going to conduct a test?", in the user's own words; or,
%       when they said when, "How do you feel about it?".
%
% Requires unicode.pl, aeterna.pl and aeterna_memory.pl. Portable ISO Prolog.

aeterna_intent_reply(Input, Reply) :-
    \+ amem_question(Input),
    ai_one_sentence(Input),
    amem_tokens(Input, Ts, Ws),
    ai_intent(Ws, Lead, Front), aeterna_length(Front, F), amem_drop(F, Ts, Rest0), amem_drop(F, Ws, Rest),
    Rest = [First|_], aeterna_length(Rest, N), N =< 12,
    (   ai_bed(Rest) -> Reply = 'Sleep well.'
    ;   \+ ai_not_asked(First), \+ ( aeterna_member(W, Rest), ai_joins(W) ),
        (   aeterna_member(T, Rest), ai_when(T) -> Reply = 'How do you feel about it?'
        ;   amem_swap_persons(Rest0, Said), aeterna_join_words(Said, S),
            atomic_list_concat_([Lead, S, '?'], Reply)
        )
    ), !.

% What the turn opens with, and what the question opens with.
ai_intent(Ws, Lead, Front) :-
    aeterna_member(Be, [[i, am], ['i\'m']]),
    aeterna_member(V-Lead, [[going, to]-'When are you going to ', [planning, to]-'When are you planning to ']),
    aeterna_append(Be, V, Front), aeterna_append(Front, [_|_], Ws).

% One sentence: no stop, or only a last one.
ai_one_sentence(Input) :-
    atom_codes(Input, Cs),
    \+ ( aeterna_append(_, [P, 0' |_], Cs), aeterna_memberchk(P, [0'., 0'!, 0'?, 0';]) ).

ai_bed([W]) :- aeterna_memberchk(W, [bed, sleep]).
ai_bed([go, to, W]) :- aeterna_memberchk(W, [bed, sleep]).

% Not things one is asked the time of: states, misfortunes, and harm.
ai_not_asked(W) :- aeterna_memberchk(W, [be, have, need, feel, miss, lose, fail, cry, die, regret, not, never, hell, prison, jail, hospital,
    kill, hurt, harm, hit, beat, shoot, stab, murder, attack, punch, slap, burn, destroy, poison, bomb, rob, steal,
    quit, leave, divorce, faint, vomit, throw, scream, lie, starve, bleed, jump, end, cut, say, tell, ask, think, try, use, show]).
% A clause more than the plan itself.
ai_joins(W) :- aeterna_memberchk(W, [because, if, but, and, or, when, while, so, that, unless, until, although, since, before, after, who, which, than]).
% The time is said already.
ai_when(W) :- aeterna_memberchk(W, [today, tonight, tomorrow, now, soon, later, next, this, monday, tuesday, wednesday, thursday, friday,
    saturday, sunday, week, weekend, month, year, morning, afternoon, evening, noon, midnight]).
