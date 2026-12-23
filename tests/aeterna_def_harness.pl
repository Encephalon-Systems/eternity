% For tests/run.sh (lexi:def-cases): Lexi's reply to a definition question
% must be among the wordings Aeterna offers Sermo for the same turn.
t_definition(Input, Lexi, Verdict) :-
    (   aeterna_knowledge_replies(Input, Rs)
    ->  ( aeterna_member(Lexi, Rs) -> Verdict = yes ; Verdict = no(Rs) )
    ;   Verdict = none
    ).
