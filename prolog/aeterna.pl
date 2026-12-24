% Aeterna, Eternity Edition: the rules she speaks by.
%
% A port of Lexi's plan machinery (Encephalon crates/lexi/src/answer/
% sermo_reply.rs and speech.rs), without a language model:
%
%   * PLANS: a fixed set of reply kinds ("What do you like about rowing,
%     Ada?"), filled from the turn's own words. A plan is said only if it
%     FITS the turn (aeterna_plan_fits/2: its slots come from what the user
%     said, its polarity matches, greetings answer greetings...). The host
%     (Ada) says the first candidate of the tier that fills the most slots.
%   * WHO SHE IS: answered by rule (aeterna_identity/2).
%
% EXACT and MEASURED. Lexi reads the turn with the grammar engine; there is
% no engine here. Everything that works on words alone is ported exactly
% and checked against Lexi's own verdicts (tests/aeterna). One part leans on
% the engine and is an approximation, measured against it: which words fill
% the slots (aeterna_people/2, aeterna_things/2) use the engine's word
% classes (aeterna_data.pl) and a little context, where Lexi uses the
% engine's tagger.
%
% ISO Prolog: runs on Scryer Prolog and ada-prolog. Needs unicode.pl and
% aeterna_data.pl. Text is passed as atoms.

% ---------------------------------------------------------------- lists

aeterna_append([], L, L).
aeterna_append([X|Xs], L, [X|Ys]) :- aeterna_append(Xs, L, Ys).

aeterna_member(X, [X|_]).
aeterna_member(X, [_|Xs]) :- aeterna_member(X, Xs).

aeterna_memberchk(X, L) :- aeterna_member(X, L), !.

aeterna_reverse(L, R) :- aeterna_reverse(L, [], R).
aeterna_reverse([], A, A).
aeterna_reverse([X|Xs], A, R) :- aeterna_reverse(Xs, [X|A], R).

% Codes contains Part somewhere.
aeterna_contains(Codes, Part) :- aeterna_append(_, Rest, Codes), aeterna_append(Part, _, Rest), !.

aeterna_ends_with(Codes, Suffix) :- aeterna_append(_, Suffix, Codes), !.

% ---------------------------------------------------------------- text

aeterna_lower_codes([], []).
aeterna_lower_codes([C|Cs], Lower) :-
    ( unicode_lower(C, L) -> true ; L = [C] ),
    aeterna_lower_codes(Cs, Rest),
    aeterna_append(L, Rest, Lower).

aeterna_lower_atom(A, L) :- atom_codes(A, Cs), aeterna_lower_codes(Cs, Ls), atom_codes(L, Ls).

% Rust's char::is_alphanumeric, exactly for ASCII; any other character
% counts as a letter unless it is common punctuation or a space.
aeterna_alnum(C) :- C >= 0'a, C =< 0'z, !.
aeterna_alnum(C) :- C >= 0'A, C =< 0'Z, !.
aeterna_alnum(C) :- C >= 0'0, C =< 0'9, !.
aeterna_alnum(C) :- C >= 128, \+ aeterna_punct(C), \+ unicode_white_space(C).

% char::is_alphabetic: the same without digits.
aeterna_alpha(C) :- aeterna_alnum(C), \+ (C >= 0'0, C =< 0'9).

aeterna_punct(C) :- aeterna_memberchk(C, [0x2018, 0x2019, 0x201C, 0x201D, 0x2013, 0x2014, 0x2026,
                                          0xA1, 0xAB, 0xB7, 0xBB, 0xBF, 0x2022, 0xA0, 0x3000]).

aeterna_space(C) :- unicode_white_space(C), !.

aeterna_upper(C) :- unicode_lower(C, L), L \== [C].

% Runs of codes for which Keep holds, as code lists.
aeterna_runs([], _, []).
aeterna_runs([C|Cs], Keep, Runs) :-
    (   call(Keep, C)
    ->  aeterna_run([C|Cs], Keep, Run, Rest), Runs = [Run|More], aeterna_runs(Rest, Keep, More)
    ;   aeterna_runs(Cs, Keep, Runs)
    ).

aeterna_run([C|Cs], Keep, [C|Run], Rest) :- call(Keep, C), !, aeterna_run(Cs, Keep, Run, Rest).
aeterna_run(Rest, _, [], Rest).

aeterna_word_code(C) :- aeterna_alnum(C), !.
aeterna_word_code(0'\').

aeterna_atoms([], []).
aeterna_atoms([Cs|Css], [A|As]) :- atom_codes(A, Cs), aeterna_atoms(Css, As).

% sermo_reply::words: lower case, U+2019 as an apostrophe, runs of letters,
% digits and apostrophes.
aeterna_words(Text, Words) :-
    atom_codes(Text, Cs), aeterna_lower_codes(Cs, Ls), aeterna_curly(Ls, Ss),
    aeterna_runs(Ss, aeterna_word_code, Runs), aeterna_atoms(Runs, Words).

aeterna_curly([], []).
aeterna_curly([0x2019|Cs], [0'\'|Ds]) :- !, aeterna_curly(Cs, Ds).
aeterna_curly([C|Cs], [C|Ds]) :- aeterna_curly(Cs, Ds).

aeterna_trim(Cs, Trimmed) :-
    aeterna_trim_start(Cs, A), aeterna_reverse(A, R), aeterna_trim_start(R, B), aeterna_reverse(B, Trimmed).
aeterna_trim_start([C|Cs], T) :- aeterna_space(C), !, aeterna_trim_start(Cs, T).
aeterna_trim_start(Cs, Cs).

% trim_end_matches(['.', '!', '?'])
aeterna_trim_marks(Cs, T) :- aeterna_reverse(Cs, R), aeterna_drop_marks(R, D), aeterna_reverse(D, T).
aeterna_drop_marks([C|Cs], D) :- aeterna_memberchk(C, [0'., 0'!, 0'?]), !, aeterna_drop_marks(Cs, D).
aeterna_drop_marks(Cs, Cs).

aeterna_has_question(Text) :- atom_codes(Text, Cs), aeterna_memberchk(0'?, Cs).

% --------------------------------------------------- sentences (utils.rs)

aeterna_abbreviation(mr). aeterna_abbreviation(mrs). aeterna_abbreviation(ms).
aeterna_abbreviation(dr). aeterna_abbreviation(prof). aeterna_abbreviation(rev).
aeterna_abbreviation(hon). aeterna_abbreviation(st). aeterna_abbreviation(sr).
aeterna_abbreviation(jr). aeterna_abbreviation(lt). aeterna_abbreviation(col).
aeterna_abbreviation(gen). aeterna_abbreviation(sgt). aeterna_abbreviation(capt).
aeterna_abbreviation(maj). aeterna_abbreviation(cmdr). aeterna_abbreviation(adm).
aeterna_abbreviation(gov). aeterna_abbreviation(sen). aeterna_abbreviation(rep).
aeterna_abbreviation(vs). aeterna_abbreviation(etc). aeterna_abbreviation(eg).
aeterna_abbreviation(ie). aeterna_abbreviation(cf). aeterna_abbreviation(al).
aeterna_abbreviation(no). aeterna_abbreviation(vol). aeterna_abbreviation(pp).
aeterna_abbreviation(fig). aeterna_abbreviation(ave). aeterna_abbreviation(blvd).
aeterna_abbreviation(rd). aeterna_abbreviation(mt). aeterna_abbreviation(ft).
aeterna_abbreviation(approx). aeterna_abbreviation(est). aeterna_abbreviation(inc).
aeterna_abbreviation(ltd). aeterna_abbreviation(co).

% split_sentences: Before is the text so far, reversed (for the token
% before a full stop).
aeterna_sentences(Text, Sentences) :-
    atom_codes(Text, Cs), aeterna_split(Cs, [], [], Rev), aeterna_reverse(Rev, Sentences).

aeterna_split([], Cur, Acc, Out) :- aeterna_close(Cur, Acc, Out).
aeterna_split([C|Cs], Cur, Acc, Out) :-
    (   aeterna_memberchk(C, [0'., 0'?, 0'!]),
        \+ aeterna_decimal(C, Cur, Cs),
        \+ ( C == 0'., Cs \== [], aeterna_abbrev_token(Cur) )
    ->  aeterna_take_marks(Cs, [C|Cur], Cur1, Rest),
        (   ( Rest == [] ; Rest = [N|_], aeterna_space(N) )
        ->  aeterna_close(Cur1, Acc, Acc1), aeterna_split(Rest, [], Acc1, Out)
        ;   aeterna_split(Rest, Cur1, Acc, Out)
        )
    ;   aeterna_split(Cs, [C|Cur], Acc, Out)
    ).

aeterna_decimal(0'., [P|_], [N|_]) :- P >= 0'0, P =< 0'9, N >= 0'0, N =< 0'9.

aeterna_take_marks([C|Cs], Cur, Out, Rest) :-
    aeterna_memberchk(C, [0'., 0'?, 0'!]), !, aeterna_take_marks(Cs, [C|Cur], Out, Rest).
aeterna_take_marks(Rest, Cur, Cur, Rest).

aeterna_close(CurRev, Acc, Out) :-
    aeterna_reverse(CurRev, Cs), aeterna_trim(Cs, T),
    ( T == [] -> Out = Acc ; atom_codes(S, T), Out = [S|Acc] ).

% The token before a full stop (Before is reversed text before it).
aeterna_abbrev_token(Before) :-
    aeterna_token_back(Before, [], Token), Token \== [],
    aeterna_trim_dots(Token, Raw),
    (   aeterna_lower_codes(Raw, L), atom_codes(A, L), aeterna_abbreviation(A)
    ->  true
    ;   Raw = [U], aeterna_upper(U)
    ->  true
    ;   aeterna_append(_, [0'., X|_], Token), aeterna_alpha(X)
    ).

aeterna_token_back([C|Cs], T, Token) :- \+ aeterna_space(C), !, aeterna_token_back(Cs, [C|T], Token).
aeterna_token_back(_, T, T).

aeterna_trim_dots(Cs, T) :- aeterna_reverse(Cs, R), aeterna_drop_dots(R, D), aeterna_reverse(D, T).
aeterna_drop_dots([0'.|Cs], D) :- !, aeterna_drop_dots(Cs, D).
aeterna_drop_dots(Cs, Cs).

% ------------------------------------------------------------- word lists

aeterna_list(negative, [not, 'don\'t', 'doesn\'t', 'didn\'t', never, dislike, hate, 'can\'t', cannot, bores, boring, 'isn\'t', no]).
aeterna_list(greeting, [hi, hello, hey, hiya, howdy, morning, evening, afternoon, greetings]).
aeterna_list(thanks, [thanks, thank, cheers, appreciate, grateful]).
aeterna_list(farewell, [bye, goodbye, later, night, farewell, off, leaving, care, heading]).
aeterna_list(introduction, ['i\'m', am, name, 'name\'s', call, called]).
aeterna_list(trouble, [sad, worried, tired, upset, angry, nervous, anxious, scared, afraid, lonely,
    bored, stressed, frustrated, depressed, disappointed, jealous, hurt, sick,
    exhausted, miserable, shattered, awful, terrible, bad, worse, worst, lost,
    broke, broken, failed, fail, died, ill, injured, missed, problem, trouble,
    keeps, busy, late, hard, difficult, pain, cold, flu, fired]).
aeterna_list(reactions, [that, 'that\'s', sounds, oh, wow, nice, great, congratulations, good, what, how, aw,
    ouch, lovely, cool, awesome, alright, ok, okay, well, ah]).
aeterna_list(ing_nouns, [wedding, meeting, morning, evening, building, ceiling, ring, king, thing, string,
    spring, wing, sibling, pudding, earring, clothing, lightning, feeling, evening,
    painting, booking, filling, icing, stuffing, dumpling, railing, awning, sling]).
aeterna_list(time, [today, tonight, yesterday, tomorrow, morning, evening, afternoon, night, weekend,
    week, day, days, time, monday, tuesday, wednesday, thursday, friday, saturday,
    sunday, someday, lately, moment,
    feeling, going, doing, getting, being, having, trying, thinking, looking,
    something, nothing, anything, everything, thing]).
aeterna_list(liking, [like, likes, love, loves, enjoy, enjoys, into, adore, crazy, favourite, favorite, fan, passionate]).
aeterna_list(did, [went, tried, did, today, yesterday, earlier, gave, morning, last]).
aeterna_list(wanting, [want, wants, would, 'i\'d', someday, hope, wish, learn, start, planning]).
aeterna_list(weary, [tired, exhausted, shattered, sleepy, drained, worn, weary, busy]).
aeterna_list(good_news, [aced, passed, won, promoted, engaged, accepted, finished, graduated, guess, finally, hired]).
aeterna_list(fine, [good, fine, great, well, better, okay, ok, alright, happy, glad]).
aeterna_list(lesson, [class, school, lesson, learned, learnt, studied, covered, lecture, course, taught]).
aeterna_list(reading, [read, book, article, novel, story, reading]).
aeterna_list(saw, [saw, visited, watched, museum, zoo, trip, gallery, went]).
aeterna_list(about_user, [i, 'i\'m', 'i\'ve', 'i\'d', 'i\'ll', me, my, we, 'we\'re', our, us]).
aeterna_list(future, [next, tomorrow, will, going, soon, upcoming, planning]).
aeterna_list(dislike, [dislike, hate, bores, boring, bored]).
aeterna_list(stop, [the, a, an, and, or, but, to, of, in, on, at, for, with, is, are, was,
    were, be, do, does, did, you, your, i, 'i\'m', me, my, what, how, why, so,
    very, really, just, today, have, has, had, not, about, like, get, got]).
aeterna_list(feelings, [excited, worried, happy, nervous, anxious, scared, proud, glad, thrilled, afraid]).

aeterna_in(List, W) :- aeterna_list(List, Ws), aeterna_memberchk(W, Ws).

aeterna_has_any(Words, List) :- aeterna_list(List, L), aeterna_member(W, Words), aeterna_memberchk(W, L), !.

% The user used Word, or a thesaurus synonym of it.
aeterna_named(Words, Word) :- aeterna_memberchk(Word, Words), !.
aeterna_named(Words, Word) :- aeterna_synonym(Word, S), aeterna_memberchk(S, Words), !.

% ---------------------------------------------------- plans (speech.rs)

% Lexi's trained replies, in order: literal text and the slots p, h.
aeterna_template(1, ['What do you like about ', h, ', ', p, '?']).
aeterna_template(2, ['Nice to meet you, ', p, '. How often do you practice ', h, '?']).
aeterna_template(3, [p, ' likes ', h, '.']).
aeterna_template(4, ['Did you and ', p, ' enjoy ', h, '?']).
aeterna_template(5, ['Did you and ', p, ' like ', h, '?']).
aeterna_template(6, ['What do you enjoy about ', h, '?']).
aeterna_template(7, ['What do you like about ', h, '?']).
aeterna_template(8, ['How did ', h, ' go?']).
aeterna_template(9, ['What made you want to try ', h, '?']).
aeterna_template(10, ['Nice to meet you, ', p, '. How are you?']).
aeterna_template(11, ['What happened?']).
aeterna_template(12, ['What are you excited about?']).
aeterna_template(13, ['What are you worried about?']).
aeterna_template(14, ['What are you happy about?']).
aeterna_template(15, ['Would you like to take a break?']).
aeterna_template(16, ['Hello! How are you?']).
aeterna_template(17, ['You\'re welcome!']).
aeterna_template(18, ['Goodbye! See you soon.']).
aeterna_template(19, ['What would you rather do?']).
aeterna_template(20, ['What do you and ', p, ' like about ', h, '?']).
aeterna_template(21, ['What did you learn?']).
aeterna_template(22, ['What did you read?']).
aeterna_template(23, ['What did you see?']).
aeterna_template(24, ['I\'m glad to hear that!']).
aeterna_template(25, ['That\'s great news!']).
aeterna_template(26, ['What kind of ', h, ' do you like?']).
aeterna_template(27, ['How was the ', h, '?']).
aeterna_template(28, ['What are you ', h, ' about?']).

aeterna_template_count(28).

% The plan each template expresses (P, H the slot values, atoms).
aeterna_plan_kind(1, P, H, ask_about(like, H, some(P))).
aeterna_plan_kind(2, P, H, meet_practice(P, H)).
aeterna_plan_kind(3, P, H, state_likes(P, H)).
aeterna_plan_kind(4, P, H, ask_shared(enjoy, P, H)).
aeterna_plan_kind(5, P, H, ask_shared(like, P, H)).
aeterna_plan_kind(6, _, H, ask_about(enjoy, H, none)).
aeterna_plan_kind(7, _, H, ask_about(like, H, none)).
aeterna_plan_kind(8, _, H, how_it_went(H)).
aeterna_plan_kind(9, _, H, what_made_try(H)).
aeterna_plan_kind(10, P, _, meet_how(P)).
aeterna_plan_kind(11, _, _, what_happened).
aeterna_plan_kind(12, _, _, feeling_about(excited)).
aeterna_plan_kind(13, _, _, feeling_about(worried)).
aeterna_plan_kind(14, _, _, feeling_about(happy)).
aeterna_plan_kind(15, _, _, offer_break).
aeterna_plan_kind(16, _, _, greet_how).
aeterna_plan_kind(17, _, _, welcome).
aeterna_plan_kind(18, _, _, farewell).
aeterna_plan_kind(19, _, _, rather).
aeterna_plan_kind(20, P, H, both_about(P, H)).
aeterna_plan_kind(21, _, _, what_you_did(learn)).
aeterna_plan_kind(22, _, _, what_you_did(read)).
aeterna_plan_kind(23, _, _, what_you_did(see)).
aeterna_plan_kind(24, _, _, glad).
aeterna_plan_kind(25, _, _, good_news).
aeterna_plan_kind(26, _, H, what_kind(H)) :- aeterna_one_word(H).
aeterna_plan_kind(27, _, H, how_was(H)) :- aeterna_one_word(H).
aeterna_plan_kind(28, _, H, feeling_about(H)) :- aeterna_in(feelings, H).

% A slot filled by one plain word: a plan never carries a phrase the model
% made up.
aeterna_one_word(A) :- atom_codes(A, Cs), Cs \== [], aeterna_all_ascii_alpha(Cs).
aeterna_all_ascii_alpha([]).
aeterna_all_ascii_alpha([C|Cs]) :-
    ( C >= 0'a, C =< 0'z ; C >= 0'A, C =< 0'Z ), !, aeterna_all_ascii_alpha(Cs).

% speech::fill: match codes against a template; each slot runs up to the
% FIRST occurrence of the literal text after it (or to the end).
aeterna_fill([], [], _, _).
aeterna_fill([Seg|Segs], Text, P, H) :-
    (   Seg == p ; Seg == h   )
    ->  aeterna_stop(Segs, Stop),
        (   Stop == []
        ->  Value = Text, Rest = []
        ;   aeterna_first_split(Text, Stop, Value, Rest)
        ),
        Value \== [],
        atom_codes(V, Value),
        ( Seg == p -> P = V ; H = V ),
        aeterna_fill(Segs, Rest, P, H)
    ;   atom_codes(Seg, L), aeterna_append(L, Rest, Text), aeterna_fill(Segs, Rest, P, H).

aeterna_stop([Seg|_], Stop) :- Seg \== p, Seg \== h, !, atom_codes(Seg, Stop).
aeterna_stop(_, []).

aeterna_first_split(Text, Stop, [], Text) :- aeterna_append(Stop, _, Text), !.
aeterna_first_split([C|Cs], Stop, [C|V], Rest) :- aeterna_first_split(Cs, Stop, V, Rest).

% speech::plan_of: the plan a reply reads back as, if any (first template
% that matches and whose guard holds).
aeterna_plan_of(Text, Plan) :-
    atom_codes(Text, Cs), aeterna_trim(Cs, T),
    aeterna_template_count(N), aeterna_plan_of(1, N, T, Plan).

aeterna_plan_of(I, N, T, Plan) :-
    I =< N,
    (   aeterna_template(I, Segs), aeterna_fill(Segs, T, P, H),
        ( var(P) -> P = '' ; true ), ( var(H) -> H = '' ; true ),
        aeterna_plan_kind(I, P, H, Plan0)
    ->  Plan = Plan0
    ;   J is I + 1, aeterna_plan_of(J, N, T, Plan)
    ).

atomic_list_concat_(Parts, Atom) :- aeterna_concat_codes(Parts, Cs), atom_codes(Atom, Cs).
aeterna_concat_codes([], []).
aeterna_concat_codes([P|Ps], Cs) :- atom_codes(P, A), aeterna_concat_codes(Ps, B), aeterna_append(A, B, Cs).

% ------------------------------------------------ plan_fits (sermo_reply.rs)

aeterna_has(Words, S) :- aeterna_lower_atom(S, L), aeterna_memberchk(L, Words).

aeterna_ends_ing(A) :- atom_codes(A, Cs), aeterna_ends_with(Cs, [0'i, 0'n, 0'g]).

aeterna_doing(Words, A) :-
    aeterna_has(Words, A),
    ( aeterna_activity(A) -> true ; aeterna_ends_ing(A), \+ aeterna_in(ing_nouns, A) ).

% "Ada and I", "me and Ada", "with Ada": the person did it WITH the user.
aeterna_with_user(Lower, Name) :-
    aeterna_lower_atom(Name, N), atom_codes(N, Nc),
    aeterna_append(Nc, [0' , 0'a, 0'n, 0'd, 0' , 0'i, 0' ], P1),
    aeterna_append(Nc, [0' , 0'a, 0'n, 0'd, 0' , 0'm, 0'e], P2),
    aeterna_append([0'a, 0'n, 0'd, 0' |Nc], [0' ], P3),
    P4 = [0'w, 0'i, 0't, 0'h, 0' |Nc],
    aeterna_trim_marks(Lower, Bare),
    aeterna_member(P, [P1, P2, P3, P4]),
    (   aeterna_contains(Lower, P)
    ->  true
    ;   aeterna_trim(P, Pt), aeterna_ends_with(Bare, Pt)
    ), !.

aeterna_plan_fits(Input, Plan) :-
    aeterna_words(Input, Ws),
    atom_codes(Input, Ic), aeterna_lower_codes(Ic, Lower),
    ( aeterna_has_any(Ws, negative) -> Neg = true ; Neg = false ),
    ( aeterna_has_any(Ws, future) -> Future = true ; Future = false ),
    ( aeterna_has_question(Input) -> Q = true ; Q = false ),
    (   aeterna_addresses_user(Plan) -> aeterna_has_any(Ws, about_user) ; true   ),
    aeterna_fits(Plan, Ws, Lower, Neg, Future, Q).

aeterna_addresses_user(Plan) :-
    \+ aeterna_member(Plan, [state_likes(_, _), greet_how, welcome, farewell, meet_how(_), meet_practice(_, _)]).

aeterna_fits(ask_about(_, A, Name), Ws, _, false, _, _) :-
    aeterna_has(Ws, A),
    ( Name = some(N) -> aeterna_has(Ws, N), aeterna_has_any(Ws, introduction) ; true ),
    aeterna_has_any(Ws, liking).
aeterna_fits(meet_practice(N, A), Ws, _, false, _, _) :-
    aeterna_has(Ws, N), aeterna_doing(Ws, A), aeterna_has_any(Ws, introduction), aeterna_has_any(Ws, liking).
aeterna_fits(meet_how(N), Ws, _, _, _, _) :- aeterna_has(Ws, N), aeterna_has_any(Ws, introduction).
% Only a question about liking ("Does Ada like jazz?"): "What is the capital
% of France?" names a name and a noun too.
aeterna_fits(state_likes(N, A), Ws, _, _, _, true) :- aeterna_has(Ws, N), aeterna_has(Ws, A), aeterna_has_any(Ws, liking).
aeterna_fits(ask_shared(_, N, A), Ws, Lower, false, false, _) :-
    aeterna_doing(Ws, A), aeterna_with_user(Lower, N), aeterna_has_any(Ws, did).
aeterna_fits(both_about(N, A), Ws, Lower, false, _, _) :-
    aeterna_doing(Ws, A), aeterna_with_user(Lower, N), aeterna_has_any(Ws, liking).
aeterna_fits(how_it_went(A), Ws, _, false, false, _) :-
    aeterna_doing(Ws, A), aeterna_has_any(Ws, did), \+ aeterna_has_any(Ws, wanting).
aeterna_fits(what_made_try(A), Ws, _, false, _, _) :- aeterna_doing(Ws, A), aeterna_has_any(Ws, wanting).
aeterna_fits(rather, Ws, _, true, _, _) :- ( aeterna_has_any(Ws, liking) -> true ; aeterna_has_any(Ws, dislike) ).
aeterna_fits(greet_how, Ws, _, _, _, _) :- aeterna_has_any(Ws, greeting).
aeterna_fits(welcome, Ws, _, _, _, _) :- aeterna_has_any(Ws, thanks), \+ aeterna_has(Ws, asking).
aeterna_fits(farewell, Ws, Lower, _, _, false) :-
    ( aeterna_has_any(Ws, farewell) -> true ; aeterna_contains(Lower, [0's, 0'e, 0'e, 0' , 0'y, 0'o, 0'u]) ).
aeterna_fits(what_kind(T), Ws, _, false, _, _) :-
    aeterna_has(Ws, T), \+ aeterna_ends_ing(T), aeterna_has_any(Ws, liking).
aeterna_fits(how_was(E), Ws, _, _, false, _) :-
    aeterna_has_any(Ws, did),
    (   aeterna_append(_, [W0, W1, E|_], Ws), aeterna_memberchk(W0, [to, at, had, attended]),
        aeterna_memberchk(W1, [a, an, the, my, our])
    ->  true
    ;   aeterna_append(_, [W0, E|_], Ws), aeterna_memberchk(W0, [my, our])
    ), !.
aeterna_fits(glad, Ws, _, false, _, false) :- aeterna_has_any(Ws, fine), \+ aeterna_has_any(Ws, trouble).
aeterna_fits(good_news, Ws, _, false, _, false) :- aeterna_has_any(Ws, good_news).
aeterna_fits(feeling_about(F), Ws, _, _, _, _) :-
    aeterna_named(Ws, F), \+ aeterna_has(Ws, because),
    \+ ( aeterna_append(_, [about, X|_], Ws), \+ aeterna_in(time, X) ).
aeterna_fits(what_happened, Ws, _, Neg, _, false) :-
    ( aeterna_has_any(Ws, trouble) -> true ; Neg == true, aeterna_has_any(Ws, fine) ),
    \+ aeterna_has_any(Ws, weary).
aeterna_fits(offer_break, Ws, _, _, _, false) :- aeterna_has_any(Ws, weary).
aeterna_fits(what_you_did(V), Ws, _, _, false, false) :-
    (   V == learn -> Cue = lesson
    ;   V == read -> ( aeterna_has_any(Ws, did) -> true ; aeterna_has(Ws, about) ), Cue = reading
    ;   Cue = saw
    ),
    aeterna_has_any(Ws, Cue).

% social::names_the_feeling: a question about a feeling must name the one
% the user named (letters only, so "nervous," counts).
aeterna_names_the_feeling(Input, feeling_about(F)) :- !,
    atom_codes(Input, Cs), aeterna_lower_codes(Cs, L),
    aeterna_runs(L, aeterna_alpha, Runs), aeterna_atoms(Runs, Ws),
    (   aeterna_memberchk(F, Ws) -> true ; aeterna_synonym(F, S), aeterna_memberchk(S, Ws) ), !.
aeterna_names_the_feeling(_, _).

% -------------------------------------- slots: MEASURED, not exact (see top)

% The people of a sentence: capitalised words that are names (not "I",
% not a contraction), as sermo_reply::plan_candidates; a sentence's first
% word only if the engine knows no common reading for it, or before "and".
aeterna_people(Text, People) :-
    aeterna_sentences(Text, Ss), aeterna_people_s(Ss, [], Rev), aeterna_reverse(Rev, People).

aeterna_people_s([], Acc, Acc).
aeterna_people_s([S|Ss], Acc, Out) :-
    atom_codes(S, Cs), aeterna_runs(Cs, aeterna_raw_code, Runs), aeterna_atoms(Runs, Raw),
    aeterna_people_w(Raw, 0, Acc, Acc1), aeterna_people_s(Ss, Acc1, Out).

aeterna_raw_code(C) :- aeterna_alnum(C), !.
aeterna_raw_code(0'\').
aeterna_raw_code(0x2019).

aeterna_people_w([], _, Acc, Acc).
aeterna_people_w([W|Ws], I, Acc, Out) :-
    (   atom_codes(W, [C|Cs]), aeterna_upper(C), W \== 'I',
        \+ aeterna_memberchk(0'\', Cs), \+ aeterna_memberchk(0x2019, Cs),
        (   I > 0 -> true
        ;   Ws = [Next|_], aeterna_lower_atom(Next, and) -> true
        ;   aeterna_lower_atom(W, L), aeterna_proper_only(L)
        ),
        \+ aeterna_memberchk(W, Acc)
    ->  Acc1 = [W|Acc]
    ;   Acc1 = Acc
    ),
    J is I + 1, aeterna_people_w(Ws, J, Acc1, Out).

aeterna_proper_only(L) :- \+ aeterna_word(L, _, _), \+ aeterna_ends_ing(L), !.
aeterna_proper_only(L) :- aeterna_word(L, pn, _), !.

% The things: nouns and -ing words of the turn (and the feelings a plan may
% ask about), never a time word, a function word or a person.
aeterna_things(Text, People, Things) :-
    aeterna_sentences(Text, Ss), aeterna_things_s(Ss, People, [], Rev), aeterna_reverse(Rev, Things).

aeterna_things_s([], _, Acc, Acc).
aeterna_things_s([S|Ss], People, Acc, Out) :-
    aeterna_words(S, Ws), aeterna_things_w(Ws, none, People, Acc, Acc1),
    aeterna_things_s(Ss, People, Acc1, Out).

aeterna_things_w([], _, _, Acc, Acc).
aeterna_things_w([W|Ws], Prev, People, Acc, Out) :-
    (   atom_codes(W, Cs), aeterna_byte_len(W, N), N >= 3,
        \+ aeterna_memberchk(0'\', Cs),
        \+ aeterna_in(stop, W), \+ aeterna_in(time, W),
        \+ ( aeterna_member(P, People), aeterna_lower_atom(P, W) ),
        \+ aeterna_memberchk(W, Acc),
        \+ aeterna_linked(Prev, W),
        ( aeterna_in(feelings, W) -> true ; aeterna_thing_here(W, Prev, Ws) )
    ->  Acc1 = [W|Acc]
    ;   Acc1 = Acc
    ),
    aeterna_things_w(Ws, W, People, Acc1, Out).

aeterna_determiner(D) :-
    aeterna_memberchk(D, [a, an, the, my, your, his, her, our, their, this, that, these, those, some, any, no, every]).

aeterna_subject(S) :- aeterna_memberchk(S, [i, you, we, they, he, she, it, 'i\'m', 'we\'re', 'they\'re', 'you\'re', to, 'don\'t', 'didn\'t', 'can\'t', really, also, just, both, never, always,
    'i\'d', 'you\'d', 'we\'d', 'they\'d', 'he\'d', 'she\'d', 'i\'ll', 'you\'ll', 'we\'ll', 'they\'ll', 'he\'ll', 'she\'ll',
    would, will, can, could, should, might, must, 'won\'t', 'wouldn\'t', 'couldn\'t']), !.
% A plural noun is the subject of a plural verb ("folks call"), a singular
% one of a singular verb.
aeterna_subject_of(Prev, Classes) :- aeterna_subject(Prev), !, aeterna_member(V, Classes), aeterna_verb_class(V), !.
aeterna_subject_of(Prev, Classes) :- aeterna_word(Prev, npl, _), aeterna_memberchk(vp, Classes), !.
aeterna_subject_of(Prev, Classes) :- aeterna_word(Prev, P, _), aeterna_memberchk(P, [n, pn]), aeterna_memberchk(vs, Classes), !.

aeterna_verb_class(C) :- aeterna_memberchk(C, [vb, vp, vs, vd]).

% A noun or an -ing word here, as far as the word classes tell.
aeterna_thing_here(W, Prev, Rest) :-
    (   aeterna_word(W, Primary, Classes)
    ->  aeterna_thing_class(W, Primary, Classes, Prev, Rest)
    ;   aeterna_ends_ing(W)
    ).

aeterna_thing_class(W, _, Classes, Prev, Rest) :-
    aeterna_ends_ing(W), aeterna_memberchk(ving, Classes), !,
    \+ ( aeterna_memberchk(adj, Classes), aeterna_adj_context(Prev, Rest) ).
aeterna_thing_class(_, Primary, Classes, Prev, Rest) :-
    ( aeterna_memberchk(n, Classes) ; aeterna_memberchk(npl, Classes) ), !,
    \+ aeterna_subject_of(Prev, Classes),
    \+ ( aeterna_memberchk(adj, Classes), aeterna_adj_context(Prev, Rest) ),
    \+ aeterna_modifier(Prev, Rest),
    (   aeterna_memberchk(Primary, [n, npl, ving, pn]) -> true
    ;   aeterna_determiner(Prev)
    ).

% After this/that a linking verb is the verb ("That SOUNDS fun."), as the
% engine's rule 0-linkthat reads it.
aeterna_linked(Prev, W) :-
    aeterna_memberchk(Prev, [that, this]),
    aeterna_memberchk(W, [sounds, seems, looks, feels, smells, tastes]).

% Between a possessive and a noun, a noun is a modifier ("my favourite
% thing").
aeterna_modifier(Prev, [Next|_]) :-
    aeterna_memberchk(Prev, [my, your, his, her, our, their]),
    aeterna_word(Next, P, _), aeterna_memberchk(P, [n, npl]).

% An adjective's place: after a degree word or a copula, or before a noun.
aeterna_adj_context(Prev, _) :-
    aeterna_memberchk(Prev, [very, so, really, pretty, too, quite, more, most, is, are, was, were, be, been, am, 'i\'m', feel, feeling, seems, looks]), !.
aeterna_adj_context(_, [Next|_]) :- aeterna_word(Next, P, _), aeterna_memberchk(P, [n, npl]), !.

% ------------------------------------------- candidates (plan_candidates)

% Every fitting plan built from the turn's own words, in template order,
% each with how many of its slots the turn filled.
aeterna_candidates(Input, Candidates) :-
    aeterna_people(Input, People), aeterna_things(Input, People, Things),
    aeterna_template_count(N), aeterna_cands(1, N, Input, People, Things, [], Rev),
    aeterna_reverse(Rev, Candidates).

aeterna_cands(I, N, _, _, _, Acc, Acc) :- I > N, !.
aeterna_cands(I, N, Input, People, Things, Acc, Out) :-
    aeterna_template(I, Segs),
    ( aeterna_memberchk(p, Segs) -> Ps = People ; Ps = [''] ),
    ( aeterna_memberchk(h, Segs) -> Hs = Things ; Hs = [''] ),
    aeterna_cands_ph(Ps, Hs, Segs, Input, Acc, Acc1),
    J is I + 1, aeterna_cands(J, N, Input, People, Things, Acc1, Out).

aeterna_cands_ph([], _, _, _, Acc, Acc).
aeterna_cands_ph([P|Ps], Hs, Segs, Input, Acc, Out) :-
    aeterna_cands_h(Hs, P, Segs, Input, Acc, Acc1), aeterna_cands_ph(Ps, Hs, Segs, Input, Acc1, Out).

aeterna_cands_h([], _, _, _, Acc, Acc).
aeterna_cands_h([H|Hs], P, Segs, Input, Acc, Out) :-
    aeterna_fill_template(Segs, P, H, Text),
    (   aeterna_plan_of(Text, Plan),
        aeterna_plan_fits(Input, Plan), aeterna_names_the_feeling(Input, Plan),
        \+ aeterna_member(c(Text, _), Acc)
    ->  ( P == '' -> SP = 0 ; SP = 1 ), ( H == '' -> SH = 0 ; SH = 1 ),
        Slots is SP + SH, Acc1 = [c(Text, Slots)|Acc]
    ;   Acc1 = Acc
    ),
    aeterna_cands_h(Hs, P, Segs, Input, Acc1, Out).

aeterna_fill_template(Segs, P, H, Text) :- aeterna_fill_parts(Segs, P, H, Parts), atomic_list_concat_(Parts, Text).
aeterna_fill_parts([], _, _, []).
aeterna_fill_parts([S|Ss], P, H, [X|Xs]) :-
    ( S == p -> X = P ; S == h -> X = H ; X = S ), aeterna_fill_parts(Ss, P, H, Xs).

% ------------------------------------------- free text (free_text_fits)

aeterna_byte_len(W, N) :- atom_codes(W, Cs), aeterna_utf8_len(Cs, 0, N).
aeterna_utf8_len([], N, N).
aeterna_utf8_len([C|Cs], A, N) :-
    ( C < 0x80 -> B = 1 ; C < 0x800 -> B = 2 ; C < 0x10000 -> B = 3 ; B = 4 ),
    A1 is A + B, aeterna_utf8_len(Cs, A1, N).

% ------------------------------------------------ the oracle's fit lines

% Every template filled with every word of the turn (as the oracle does:
% people as written, activities in lower case), and whether each plan fits:
% fit(yes|no, Text), in the oracle's order, each text once.
aeterna_fit_lines(Input, Lines) :-
    atom_codes(Input, Cs), aeterna_runs(Cs, aeterna_word_code, Runs), aeterna_atoms(Runs, Raw0),
    aeterna_dedup(Raw0, Raw), aeterna_lower_all(Raw0, Low0), aeterna_dedup(Low0, Low),
    aeterna_template_count(N), aeterna_fit_t(1, N, Input, Raw, Low, [], [], Rev),
    aeterna_reverse(Rev, Lines).

aeterna_lower_all([], []).
aeterna_lower_all([W|Ws], [L|Ls]) :- aeterna_lower_atom(W, L), aeterna_lower_all(Ws, Ls).

aeterna_dedup(L, D) :- aeterna_dedup(L, [], R), aeterna_reverse(R, D).
aeterna_dedup([], A, A).
aeterna_dedup([X|Xs], A, D) :- ( aeterna_memberchk(X, A) -> A1 = A ; A1 = [X|A] ), aeterna_dedup(Xs, A1, D).

% Fixed: the texts of slotless templates so far (a filled template can
% write the same text: "What are you excited about?").
aeterna_fit_t(I, N, _, _, _, _, Acc, Acc) :- I > N, !.
aeterna_fit_t(I, N, Input, Raw, Low, Fixed, Acc, Out) :-
    aeterna_template(I, Segs),
    ( aeterna_memberchk(p, Segs) -> Ps = Raw ; Ps = [''] ),
    ( aeterna_memberchk(h, Segs) -> Hs = Low ; Hs = [''] ),
    aeterna_fit_ph(Ps, Hs, Segs, Input, Fixed, Acc, Acc1),
    (   \+ aeterna_memberchk(p, Segs), \+ aeterna_memberchk(h, Segs)
    ->  aeterna_fill_template(Segs, '', '', T), Fixed1 = [T|Fixed]
    ;   Fixed1 = Fixed
    ),
    J is I + 1, aeterna_fit_t(J, N, Input, Raw, Low, Fixed1, Acc1, Out).

aeterna_fit_ph([], _, _, _, _, Acc, Acc).
aeterna_fit_ph([P|Ps], Hs, Segs, Input, Fixed, Acc, Out) :-
    aeterna_fit_h(Hs, P, Segs, Input, Fixed, Acc, Acc1), aeterna_fit_ph(Ps, Hs, Segs, Input, Fixed, Acc1, Out).

aeterna_fit_h([], _, _, _, _, Acc, Acc).
aeterna_fit_h([H|Hs], P, Segs, Input, Fixed, Acc, Out) :-
    aeterna_fill_template(Segs, P, H, Text),
    (   \+ aeterna_memberchk(Text, Fixed), aeterna_plan_of(Text, Plan)
    ->  (   aeterna_plan_fits(Input, Plan), aeterna_names_the_feeling(Input, Plan)
        ->  Acc1 = [fit(yes, Text)|Acc]
        ;   Acc1 = [fit(no, Text)|Acc]
        )
    ;   Acc1 = Acc
    ),
    aeterna_fit_h(Hs, P, Segs, Input, Fixed, Acc1, Out).

% ----------------------------------------------------- who she is

aeterna_name('Aeterna').

aeterna_identity(Input, Reply) :-
    aeterna_words(Input, Ws),
    (   aeterna_append(_, [your, name|_], Ws) -> true
    ;   aeterna_append(_, [who, are, you|_], Ws) -> true
    ;   aeterna_append(_, ['who\'re', you|_], Ws) -> true
    ;   aeterna_append(_, [what, are, you, called|_], Ws) -> true
    ;   aeterna_memberchk(what, Ws), aeterna_append(_, [X, call, you|_], Ws), aeterna_memberchk(X, [i, we])
    ),
    aeterna_name(N),
    (   (   aeterna_memberchk('i\'m', Ws) ; aeterna_append(_, [i, am|_], Ws)
        ;   aeterna_append(_, [my, name, is|_], Ws) ; aeterna_append(_, [call, me|_], Ws) )
    ->  atomic_list_concat_(['I\'m ', N, '. Nice to meet you.'], Reply)
    ;   atomic_list_concat_(['I\'m ', N, '.'], Reply)
    ), !.
