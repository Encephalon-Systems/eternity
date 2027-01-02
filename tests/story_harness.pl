% Harness for aeterna_story.pl: a story read into events, and a claim
% judged against them. The stories are written for these tests.
t_events(Paragraphs, Events) :- aeterna_story_read(Paragraphs, story(_, Events)).
t_characters(Paragraphs, Chars) :- aeterna_story_read(Paragraphs, story(Chars, _)).
% The sign of the judge's score: yes (borne out), no (against), unknown.
t_judge(Paragraphs-Focus-Claim, Verdict) :-
    aeterna_story_read(Paragraphs, Story),
    aeterna_story_claims(Story, Focus, Claim, Claims),
    aeterna_story_judge(Story, all, Claims, S, _),
    ( S > 0 -> Verdict = yes ; S < 0 -> Verdict = no ; Verdict = unknown ).
