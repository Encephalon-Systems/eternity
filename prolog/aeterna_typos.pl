% Reading past a slip of the keyboard: "What is a whlae?" is read as "What
% is a whale?". Not in Lexi, so in a file of its own with its own cases
% (tests/aeterna_typos_cases.pl).
%
% aeterna_typos_fix(+Input, -Fixed): Input with its slips put right; fails
%   when there is none to put right.
% aeterna_typos_list(+Input, -Text): what was changed, to be shown:
%   '"whlae" as "whale"'.
%
% A guess can be wrong, so few are made. A word is touched only when
%   - it is in no dictionary (aeterna_word/3, 223,000 words with their
%     inflections and many names), and not in anything the user told it;
%   - it has no capital letter, unless it begins the turn: a strange word
%     with a capital is a name;
%   - exactly one known word is the best within one slip: two letters
%     swapped, one left out, doubled, added or mistyped;
%   - in a statement ("My dgo is called Rex."), which it would keep, that
%     word is one of the everyday ones in aty_core/1, and it is not a name
%     being given ("called ...", "named ...", "my name is ...").
% The host says what was changed, and uses the turn as typed when the
% reading draws no answer.
%
% Requires unicode.pl, aeterna_data.pl, aeterna.pl, aeterna_definitions.pl,
% aeterna_ext.pl, aeterna_user.pl and aeterna_memory.pl. Portable ISO Prolog.

aeterna_typos_fix(Input, Fixed) :-
    aty_pieces(Input, Ps, Fs, Changed), Changed \== [],
    aty_join(Fs, Ps, Cs), atom_codes(Fixed, Cs).

aeterna_typos_list(Input, Text) :-
    aty_pieces(Input, _, _, Changed), Changed \== [],
    aty_list(Changed, Text).

aty_list([A-B], T) :- !, atomic_list_concat_(['"', A, '" as "', B, '"'], T).
aty_list([A-B|Cs], T) :- aty_list(Cs, R), atomic_list_concat_(['"', A, '" as "', B, '", ', R], T).

% The turn as w(Codes) and o(Codes) (what is between words); Fs is the same
% with the words as they are read.
aty_pieces(Input, Ps, Fs, Changed) :-
    atom_codes(Input, Cs0), aeterna_curly(Cs0, Cs),
    aty_split(Cs, Ps),
    ( aty_asks(Input, Ps) -> Mode = question ; Mode = statement ),
    aty_read(Ps, Mode, first, [], Fs, Changed).

aty_split([], []).
aty_split([C|Cs], [P|Ps]) :-
    (   aeterna_word_code(C) -> aty_run(Cs, yes, R, Rest), P = w([C|R])
    ;   aty_run(Cs, no, R, Rest), P = o([C|R])
    ),
    aty_split(Rest, Ps).
aty_run([C|Cs], Kind, [C|R], Rest) :-
    ( aeterna_word_code(C) -> Kind = yes ; Kind = no ), !,
    aty_run(Cs, Kind, R, Rest).
aty_run(Cs, _, [], Cs).

aty_join([], [], []).
aty_join([F|Fs], [_|Ps], Cs) :- ( F = w(X) ; F = o(X) ), !, aty_join(Fs, Ps, R), aeterna_append(X, R, Cs).

% A question or a request for information, slips in its first word allowed.
aty_asks(Input, _) :- aeterna_ends_in_question(Input), !.
aty_asks(_, Ps) :-
    aeterna_member(w(Cs), Ps), !,
    aeterna_lower_codes(Cs, Ls), atom_codes(W, Ls),
    ( aty_reading(W, Ls, question, V) -> true ; V = W ),
    aeterna_memberchk(V, [what, where, who, whose, when, which, why, how, is, are, was, were, do, does, did,
                          can, could, tell, define, explain, describe, 'what\'s', 'who\'s', 'where\'s']).

% Before: the words read so far, the latest first.
aty_read([], _, _, _, [], []).
aty_read([o(Cs)|Ps], M, At, Before, [o(Cs)|Fs], Ch) :- aty_read(Ps, M, At, Before, Fs, Ch).
aty_read([w(Cs)|Ps], M, At, Before, [w(Ds)|Fs], Ch) :-
    aeterna_lower_codes(Cs, Ls), atom_codes(L, Ls),
    (   aty_may_touch(Cs, Ls, At, M, Before), aty_reading(L, Ls, M, V)
    ->  atom_codes(V, Vs),
        ( Cs = [C|_], Ls = [LC|_], C =\= LC -> aty_capital(Vs, Ds) ; Ds = Vs ),
        atom_codes(A, Cs), atom_codes(B, Ds), Ch = [A-B|Ch1], N = V
    ;   Ds = Cs, Ch = Ch1, N = L
    ),
    aty_read(Ps, M, later, [N|Before], Fs, Ch1).

aty_capital([C|Cs], [U|Cs]) :- ( C >= 0'a, C =< 0'z -> U is C - 32 ; U = C ).

aty_may_touch(Cs, Ls, At, M, Before) :-
    (   Cs = Ls -> true
    ;   At = first, Cs = [_|T], Ls = [_|T]     % one capital, on the first word
    ),
    \+ ( M = statement, aty_name_next(Before) ).

aty_name_next([W|_]) :- aeterna_memberchk(W, [called, named]).
aty_name_next([is, name|_]).

% aty_reading(+Word, +Codes, +Mode, -Read)
aty_reading(W, _, _, V) :- aty_short(W, V), !.
aty_reading(W, Cs, Mode, V) :-
    aty_plain(Cs, 0, N), N >= 3, N =< 20,
    \+ aeterna_word(W, _, _), \+ aty_core(W), \+ aty_form(W), \+ aty_run_together(W), \+ aty_animal(W), \+ aty_sky(W), \+ aty_told(W),
    findall(S-X, ( aty_slip(Cs, N, Cost, Xs), atom_codes(X, Xs), aty_known(X, Mode, T), S is Cost + T ), Found),
    Found = [F|Fs], aty_least(Fs, F, Least-V),
    ( N =:= 3 -> Least =< 2 ; true ),
    \+ ( aeterna_member(Least-Other, Found), Other \== V ).

% "giraffes", when the dictionary has only "giraffe".
aty_form(W) :- aty_base(W, B), aeterna_word(B, n, _), !.
% "tuber", "dancer": a verb's agent noun, the engine's own derivation
% ("tube" + r, "dance" + r, "sing" + er), a word and not a slip.
aty_form(W) :-
    atom_codes(W, Cs), aeterna_append(Bs, [0'r], Cs), Bs = [_, _, _|_],
    (   aeterna_append(_, [0'e], Bs), atom_codes(B, Bs)
    ;   aeterna_append(B0, [0'e], Bs), B0 = [_, _|_], atom_codes(B, B0)
    ),
    aeterna_word(B, _, Classes), aeterna_memberchk(vb, Classes), !.
% A word of the zoology pack: "polar" bears.
aty_animal(W) :-
    aeterna_knows(_, common_name, V), aeterna_words(V, Ws), aeterna_memberchk(W, Ws), !.

% A name of the planetary science pack: "Ganymede", "Makemake" (when
% aeterna_planets_facts.pl is loaded).
aty_sky(W) :-
    catch(aeterna_sky(common_name, _, V), _, fail), aeterna_words(V, Ws), aeterna_memberchk(W, Ws), !.

% Left to aeterna_grammar.pl, which knows what they stand for.
aty_run_together(W) :-
    aeterna_memberchk(W, [whats, whatis, whos, whois, wheres, whereis, hows, whens, whatare, howmany, howmuch, tellme,
                          im, ive, dont, doesnt, didnt, isnt, cant, arent, wasnt]).

aty_least([], B, B).
aty_least([S-X|Fs], S0-X0, B) :- ( S < S0 -> aty_least(Fs, S-X, B) ; aty_least(Fs, S0-X0, B) ).

aty_plain([], N, N).
aty_plain([C|Cs], N0, N) :- C >= 0'a, C =< 0'z, N1 is N0 + 1, aty_plain(Cs, N1, N).

% Short for a word, or two slips from it.
aty_short(u, you).                  aty_short(ur, your).
aty_short(wat, what).               aty_short(tommorow, tomorrow).
aty_short(definately, definitely).  aty_short(favrite, favourite).
aty_short(birfday, birthday).       aty_short(wensday, wednesday).

% Its own names, and any word of what the user told it.
aty_told(W) :- aeterna_memberchk(W, [aeterna, intellectus, encephalon, lexi]), !.
aty_told(W) :-
    (   aeterna_memory_fact(_, R, V, Said), aeterna_member(T, [Said, V, R])
    ;   aeterna_user_saved(_, T)
    ),
    atom(T), aeterna_words(T, Ws), aeterna_memberchk(W, Ws), !.

% ------------------------------------------------------------- the slips
%
% aty_slip(+Codes, +Length, -Cost, -Read): the words one slip away. The
% first letter is rarely wrong, so it is kept, but for two letters swapped.

aty_slip(Cs, _, 1, Xs) :- aeterna_append(A, [X, Y|B], Cs), X =\= Y, aeterna_append(A, [Y, X|B], Xs).
aty_slip([H|Cs], N, Cost, [H|Xs]) :-
    aeterna_append(A, B, Cs),
    (   % a letter left out
        aty_letter(L), aeterna_append(A, [L|B], Xs),
        ( aty_beside(L, H, A, B) -> Cost = 1 ; Cost = 2 )
    ;   % a letter too many
        N >= 4, B = [L|B1], aeterna_append(A, B1, Xs),
        ( aty_beside(L, H, A, B1) -> Cost = 1 ; Cost = 2 )
    ;   % the wrong letter
        B = [O|B1], O =\= 0'f, N >= 4, aty_letter(L), L =\= O,
        ( aty_vowel(L), aty_vowel(O) -> Cost = 3 ; N >= 5, Cost = 4 ),
        aeterna_append(A, [L|B1], Xs)
    ;   B = [0'f|B1], aeterna_append(A, [0'p, 0'h|B1], Xs), Cost = 2
    ).

% The letter is the same as one it stands beside: "helo", "untill".
aty_beside(L, _, _, [L|_]) :- !.
aty_beside(L, H, [], _) :- !, L =:= H.
aty_beside(L, _, A, _) :- aeterna_append(_, [L], A), !.

aty_letter(L) :- atom_codes(abcdefghijklmnopqrstuvwxyz, Ls), aeterna_member(L, Ls).
aty_vowel(L) :- atom_codes(aeiou, Ls), aeterna_memberchk(L, Ls).

% What a slip may be read as, the likeliest first. In a statement only the
% everyday words; in a question also what it can define, and its forms.
aty_known(X, _, 0) :- aty_core(X), !.
aty_known(X, question, T) :-
    aeterna_word(X, Class, _),
    (   aeterna_definition(X, _) -> T = 1
    ;   aeterna_entry(X, _) -> T = 2
    ;   aeterna_memberchk(Class, [npl, vs, vd, ving]), aty_base(X, B),
        ( aeterna_definition(B, _) ; aeterna_entry(B, _) ) -> T = 2
    ).

% What an inflected word may come from: "elephants", "foxes", "biked".
aty_base(X, B) :-
    atom_codes(X, Cs), aeterna_member(E, [s, es, d, ed, ing]), atom_codes(E, Es),
    aeterna_append(Bs, Es, Cs), Bs = [_, _|_], atom_codes(B, Bs).

% The everyday words.
aty_core(what).
aty_core(where).
aty_core(who).
aty_core(whose).
aty_core(when).
aty_core(which).
aty_core(why).
aty_core(how).
aty_core((is)).
aty_core(are).
aty_core(was).
aty_core(were).
aty_core(am).
aty_core(be).
aty_core(been).
aty_core(do).
aty_core(does).
aty_core(did).
aty_core(have).
aty_core(has).
aty_core(had).
aty_core(can).
aty_core(could).
aty_core(will).
aty_core(would).
aty_core(should).
aty_core(the).
aty_core(a).
aty_core(an).
aty_core(this).
aty_core(that).
aty_core(these).
aty_core(those).
aty_core(my).
aty_core(your).
aty_core(his).
aty_core(her).
aty_core(our).
aty_core(their).
aty_core(you).
aty_core(me).
aty_core(we).
aty_core(they).
aty_core(it).
aty_core(he).
aty_core(she).
aty_core(and).
aty_core(or).
aty_core(but).
aty_core(not).
aty_core(no).
aty_core(yes).
aty_core(of).
aty_core(in).
aty_core(on).
aty_core(at).
aty_core(to).
aty_core(for).
aty_core(from).
aty_core(with).
aty_core(about).
aty_core(into).
aty_core(than).
aty_core(then).
aty_core(there).
aty_core(here).
aty_core(know).
aty_core(tell).
aty_core(think).
aty_core(like).
aty_core(love).
aty_core(hate).
aty_core(want).
aty_core(need).
aty_core(enjoy).
aty_core(live).
aty_core(lives).
aty_core(work).
aty_core(works).
aty_core(name).
aty_core(called).
aty_core(named).
aty_core(mean).
aty_core(means).
aty_core(make).
aty_core(made).
aty_core(give).
aty_core(say).
aty_core(said).
aty_core(remember).
aty_core(forget).
aty_core(learn).
aty_core(read).
aty_core(hello).
aty_core(hi).
aty_core(hey).
aty_core(thanks).
aty_core(thank).
aty_core(please).
aty_core(sorry).
aty_core(goodbye).
aty_core(bye).
aty_core(good).
aty_core(morning).
aty_core(evening).
aty_core(night).
aty_core(afternoon).
aty_core(welcome).
aty_core(okay).
aty_core(fine).
aty_core(great).
aty_core(well).
aty_core(very).
aty_core(really).
aty_core(much).
aty_core(many).
aty_core(more).
aty_core(less).
aty_core(some).
aty_core(something).
aty_core(anything).
aty_core(today).
aty_core(tomorrow).
aty_core(yesterday).
aty_core(day).
aty_core(days).
aty_core(week).
aty_core(weeks).
aty_core(month).
aty_core(months).
aty_core(year).
aty_core(years).
aty_core(time).
aty_core(date).
aty_core(birthday).
aty_core(monday).
aty_core(tuesday).
aty_core(wednesday).
aty_core(thursday).
aty_core(friday).
aty_core(saturday).
aty_core(sunday).
aty_core(january).
aty_core(february).
aty_core(march).
aty_core(april).
aty_core(may).
aty_core(june).
aty_core(july).
aty_core(august).
aty_core(september).
aty_core(october).
aty_core(november).
aty_core(december).
aty_core(plus).
aty_core(minus).
aty_core(times).
aty_core(divided).
aty_core(multiplied).
aty_core(percent).
aty_core(percentage).
aty_core(square).
aty_core(root).
aty_core(equals).
aty_core(number).
aty_core(half).
aty_core(double).
aty_core(mother).
aty_core(father).
aty_core(mom).
aty_core(mum).
aty_core(dad).
aty_core(brother).
aty_core(sister).
aty_core(son).
aty_core(daughter).
aty_core(wife).
aty_core(husband).
aty_core(friend).
aty_core(friends).
aty_core(family).
aty_core(child).
aty_core(children).
aty_core(baby).
aty_core(aunt).
aty_core(uncle).
aty_core(cousin).
aty_core(grandmother).
aty_core(grandfather).
aty_core(partner).
aty_core(boyfriend).
aty_core(girlfriend).
aty_core(dog).
aty_core(cat).
aty_core(bird).
aty_core(fish).
aty_core(horse).
aty_core(rabbit).
aty_core(hamster).
aty_core(pet).
aty_core(house).
aty_core(home).
aty_core(car).
aty_core(job).
aty_core(school).
aty_core(teacher).
aty_core(doctor).
aty_core(nurse).
aty_core(favourite).
aty_core(favorite).
aty_core(colour).
aty_core(color).
aty_core(food).
aty_core(music).
aty_core(book).
aty_core(film).
aty_core(movie).
aty_core(song).
aty_core(game).
aty_core(sport).
aty_core(animal).
aty_core(animals).
aty_core(eat).
aty_core(eats).
aty_core(drink).
aty_core(sleep).
aty_core(old).
aty_core(tall).
aty_core(big).
aty_core(small).
aty_core(different).
aty_core(between).
aty_core(kind).
aty_core(kinds).
aty_core(type).
aty_core(types).
aty_core(word).
aty_core(words).
aty_core(question).
aty_core(answer).
aty_core(because).
aty_core(before).
aty_core(after).
aty_core(again).
aty_core(always).
aty_core(never).
aty_core(people).
aty_core(person).
aty_core(thing).
aty_core(things).
