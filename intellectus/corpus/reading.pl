% Intellectus corpus: reading tests. A short passage (the context), a
% question about it (the input), and the answer with the sentence that
% supports it (the reading): 'On Monday. The passage says: "..."'.
%
% Every passage is told in three ways with the same facts, so the answer
% must come from understanding the sentences, not from their shape: with
% relative clauses, with fronted phrases and a "because" clause, and with
% a passive, "there" and a reason that is stated as a fact but NOT as the
% reason ("Tom, who needed one for work, was given the lamp by Ana."), where
% the right answer is that the passage does not say so directly.
%
% Answers say only what the passage supports. "No" is earned: the passage
% states the contrary. A question it does not answer is answered "The
% passage does not say." Held-out words (lexicon.pl) apply as everywhere.

ic_rd_job([baker, nurse, pilot, teacher, engineer, farmer, librarian, architect]).
ic_rd_object([bicycle, lamp, violin, kettle, map, clock, camera, umbrella, guitar]).
ic_rd_day(['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday']).
ic_rd_reason([[needed, one, for, work], [had, asked, for, one], [was, starting, a, new, course],
              [had, lost, an, old, one]]).
ic_rd_adjective([useful, heavy, beautiful, noisy, fragile]).
ic_rd_city(['Lisbon', 'Oslo', 'Cairo', 'Lima', 'Hanoi', 'Dublin']).

% Pick the I-th (mod length) element of a list.
ic_rd_pick(L, I, X) :- ic_length(L, N), K is I mod N, ic_index(L, X, 0, K), !.

ic_rd_story(N1, N2, Obj, Job, City, Day, Other, Reason, Adj) :-
    ic_pair(N1, N2),
    ic_rd_object(Os), ic_member(Obj, Os),
    ic_hash([N1, N2, Obj], 0, H),
    ic_rd_job(Js), ic_rd_pick(Js, H, Job),
    ic_rd_city(Cs), H2 is H // 7, ic_rd_pick(Cs, H2, City),
    ic_rd_day(Ds), H3 is H // 11, ic_rd_pick(Ds, H3, Day),
    H4 is H3 + 3, ic_rd_pick(Ds, H4, Other),
    ic_rd_reason(Rs), H5 is H // 13, ic_rd_pick(Rs, H5, Reason),
    ic_rd_adjective(As), H6 is H // 17, ic_rd_pick(As, H6, Adj).

% ic_rd_passage(Version, Facts..., Sentences, Where, Why)
%   Sentences: the passage, one token list per sentence.
%   Bought, Job, Gave, Said: the sentence that supports each fact.
%   Why: stated (the passage gives the reason as the reason) or fact.
ic_rd_passage(relative, N1, N2, Obj, Job, City, Day, Reason, Adj,
              [S1, S2, S3], S1, S1, S2, S3, stated) :-
    ic_append_all([[N1, ',', who, worked, as, a_n, Job, in, City, ',', bought, a_n, Obj, on, Day, '.']], S1),
    ic_append_all([[the, Obj, was, given, to, N2, by, N1, because, N2], Reason, ['.']], S2),
    S3 = [N2, said, that, the, Obj, was, Adj, '.'].
ic_rd_passage(fronted, N1, N2, Obj, Job, City, Day, Reason, Adj,
              [S1, S2, S3], S1, S1, S2, S3, stated) :-
    S1 = [on, Day, ',', N1, ',', who, worked, as, a_n, Job, in, City, ',', bought, a_n, Obj, '.'],
    ic_append_all([[because, N2], Reason, [',', N1, gave, the, Obj, to, N2, '.']], S2),
    S3 = [according, to, N2, ',', the, Obj, was, Adj, '.'].
ic_rd_passage(passive, N1, N2, Obj, Job, City, Day, Reason, Adj,
              [S1, S0, S2, S3], S1, S0, S2, S3, fact) :-
    S1 = [the, Obj, was, bought, by, N1, on, Day, at, a, shop, in, City, '.'],
    S0 = [N1, worked, as, a_n, Job, there, '.'],
    ic_append_all([[N2, ',', who], Reason, [',', was, given, the, Obj, by, N1, '.']], S2),
    S3 = [the, Obj, ',', N2, said, ',', was, Adj, '.'].

% A question, its answer, and the sentence that supports it (none: no quote).
ic_rd_qa(N1, N2, Obj, Job, City, Day, Other, Reason, Adj, Bought, JobS, Gave, Said, Why, Q, A, Ev) :-
    (   Q = [what, did, N1, buy, '?'], A = [a_n, Obj], Ev = Bought
    ;   Q = [where, did, N1, work, '?'], A = [in, City], Ev = JobS
    ;   Q = [when, did, N1, buy, the, Obj, '?'], A = [on, Day], Ev = Bought
    ;   Q = [who, was, given, the, Obj, '?'], A = [N2], Ev = Gave
    ;   Q = [who, gave, the, Obj, to, N2, '?'], A = [N1], Ev = Gave
    ;   Q = [why, did, N1, give, the, Obj, to, N2, '?'],
        (   Why == stated -> ic_append([because, N2], Reason, A)
        ;   ic_append_all([[the, passage, does, not, say, so, directly, '.', it, says, that, N2], Reason], A)
        ),
        Ev = Gave
    ;   Q = [what, did, N2, say, about, the, Obj, '?'], A = [that, it, was, Adj], Ev = Said
    ;   Q = [did, N1, buy, the, Obj, on, Other, '?'], A = [no, ',', on, Day], Ev = Bought
    ;   Q = [was, the, Obj, given, to, N1, '?'], A = [no, ',', it, was, given, to, N2], Ev = Gave
    ;   Q = [was, N1, a_n, Job, '?'], A = [yes], Ev = JobS
    ;   Q = [how, much, did, the, Obj, cost, '?'], A = [the, passage, does, not, say], Ev = none
    ;   Q = [what, was, N2, 's_job', '?'], A = [the, passage, does, not, say], Ev = none
    ).

ic_ex(reading, train, Ctx, Q, Rd) :-
    ic_rd_story(N1, N2, Obj, Job, City, Day, Other, Reason, Adj),
    ic_member(V, [relative, fronted, passive]),
    ic_rd_passage(V, N1, N2, Obj, Job, City, Day, Reason, Adj, Ss, Bought, JobS, Gave, Said, Why),
    ic_append_all(Ss, Ctx),
    ic_rd_qa(N1, N2, Obj, Job, City, Day, Other, Reason, Adj, Bought, JobS, Gave, Said, Why, Q0, A, Ev),
    ic_rd_possessive(Q0, Q),
    (   Ev == none
    ->  ic_append(A, ['.'], Rd)
    ;   ic_append_all([A, ['.', the, passage, says, ':', q_open], Ev, [q_close]], Rd)
    ).

% "N2 's_job" -> "N2's job", written as the possessive token build.pl varies.
ic_rd_possessive([], []).
ic_rd_possessive([N, 's_job'|T], [P, job|R]) :- !, atom_concat(N, '\'s', P), ic_rd_possessive(T, R).
ic_rd_possessive([X|T], [X|R]) :- ic_rd_possessive(T, R).
