% For tests/run.sh (lexi:def-cases): Lexi's reply to a definition question
% must be the wording Aeterna says, the first she has for the turn.
t_definition(Input, Lexi, Verdict) :-
    (   aeterna_knowledge_replies(Input, [First|Rs])
    ->  ( First == Lexi -> Verdict = yes ; Verdict = no([First|Rs]) )
    ;   Verdict = none
    ).
