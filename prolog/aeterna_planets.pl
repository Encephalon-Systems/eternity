% The solar system, from Encephalon's planetary science pack
% (aeterna_planets_facts.pl, flattened by tools/knowledge.sh): the Sun, the
% eight planets, the five dwarf planets and their major moons.
%
%   "What is Jupiter?"            Jupiter is a gas giant, a planet that orbits the Sun. ...
%   "What planets are there?"     There are eight planets: Mercury, Venus, ...
%   "Does Mars have moons?"       Yes. Mars has two moons: Phobos and Deimos. ...
%   "Is Pluto a planet?"          No, Pluto is a dwarf planet, not a planet.
%   "What does Titan orbit?"      Titan orbits Saturn.
%
% It says only what the pack holds. A count of moons is said only where
% the pack states it (the giants keep gaining small moons), and a list of
% moons is complete only where the count says so. A No is earned: the pack
% lists the eight planets and five dwarf planets in full (its own words),
% and a body is one kind (planet, dwarf planet, moon) and orbits one body.
%
% Requires aeterna.pl, aeterna_ext.pl and aeterna_planets_facts.pl.
% aeterna_planets_reply(+Input, -Reply) fails when the turn is not about
% the solar system, or asks what the pack does not hold.

aeterna_planets_reply(Input, Reply) :-
    aeterna_words(Input, Ws0),
    ap_unpossess(Ws0, Ws),
    ap_reply(Ws, Reply), !.

% "jupiter's" and "uranus'" as the name, the possessive kept as a mark.
ap_unpossess([], []).
ap_unpossess([W|Ws], [V|Vs]) :-
    atom_codes(W, Cs),
    (   aeterna_append(Bs, [0'\', 0's], Cs), Bs \= [] -> atom_codes(V, Bs)
    ;   aeterna_append(Bs, [0'\'], Cs), Bs \= [] -> atom_codes(V, Bs)
    ;   V = W
    ),
    ap_unpossess(Ws, Vs).

% ------------------------------------------------------------- names

% ap_name(?Body, -Words): the words that name a body. "the Sun" is also
% "sun"; "the Moon" only with its article (a bare "moon" is any moon).
ap_name(K, Ws) :-
    aeterna_sky(common_name, K, N),
    \+ ap_region(K),
    aeterna_words(N, Ws0),
    (   Ws = Ws0
    ;   Ws0 = [the|Ws], K \== moon
    ;   Ws0 \= [_, _|_], Ws = [K], Ws \= Ws0
    ).

% "the Earth", as often as "Earth".
ap_name(earth, [the, earth]).

ap_region(asteroid_belt).
ap_region(kuiper_belt).
ap_region(scattered_disc).

% ap_body(+Words, -Body): Words are exactly a body's name.
ap_body(Ws, K) :- ap_name(K, Ws), !.

% ap_mentions(+Words, -Body, -Before, -After): a body named in Words, not
% after an article ("a rhea" is the bird), and not a bare "moon".
ap_mentions(Ws, K, Before, After) :-
    aeterna_append(Before, Rest, Ws),
    ap_name(K, Name),
    aeterna_append(Name, After, Rest),
    \+ ( aeterna_append(_, [A], Before), aeterna_memberchk(A, [a, an]) ), !.

ap_called(K, N) :- aeterna_sky(common_name, K, N), !.
ap_called_capital(K, N) :- ap_called(K, N0), aeterna_capital(N0, N).

ap_kind(K, Kind) :- aeterna_sky(noun_kind, K, Kind), !.
ap_kind(K, moon) :- aeterna_sky(orbits, K, P), P \== sun, !.

ap_orbits(K, P) :- aeterna_sky(orbits, K, P), !.

% ------------------------------------------------------------ replies

ap_reply(Ws, Reply) :- ap_list(Ws, Reply).
ap_reply(Ws, Reply) :- ap_is(Ws, Reply).
ap_reply(Ws, Reply) :- ap_does_orbit(Ws, Reply).
ap_reply(Ws, Reply) :- ap_orbit(Ws, Reply).
ap_reply(Ws, Reply) :- ap_class(Ws, Reply).
ap_reply(Ws, Reply) :- ap_moons_asked(Ws, Reply).
ap_reply(Ws, Reply) :- ap_what(Ws, Reply).

% "What planets are there?", "How many planets are in the solar system?",
% "Name the dwarf planets." The question, less its filler, is "planets".
ap_list(Ws, Reply) :-
    aeterna_memberchk(planets, Ws),
    ap_filler_only(Ws, Rest),
    (   Rest == [planets] -> Kind = planet, Lead = 'There are '
    ;   Rest == [dwarf, planets] -> Kind = dwarf_planet, Lead = 'There are '
    ),
    findall(N, ( aeterna_sky(noun_kind, K, Kind), ap_called(K, N) ), Ns),
    aeterna_length(Ns, C), aeterna_number_word(C, CW),
    aeterna_join_list(Ns, L),
    ( Kind == planet -> What = ' planets: ' ; What = ' dwarf planets: ' ),
    atomic_list_concat_([Lead, CW, What, L, '.'], Reply).

ap_filler_only([], []).
ap_filler_only([W|Ws], Rest) :-
    (   aeterna_memberchk(W, [what, which, how, many, are, is, there, the, in, our, solar, system, name, list, tell,
                              me, all, of, can, you, do, know, please, eight, five])
    ->  ap_filler_only(Ws, Rest)
    ;   Rest = [W|Rest1], ap_filler_only(Ws, Rest1)
    ).

% "Is Pluto a planet?", "Is Titan a moon of Saturn?", "Is Jupiter a gas
% giant?", "Is the Sun a planet?"
ap_is([is|T], Reply) :-
    aeterna_append(Subject, [Art|Kind0], T), aeterna_memberchk(Art, [a, an]),
    ap_body(Subject, K),
    (   aeterna_append(KindWs, [of|Of], Kind0), ap_body(Of, P) -> true
    ;   KindWs = Kind0, P = none
    ),
    ap_kind_words(KindWs, Asked),
    ap_called(K, N),                           % after "Yes, " or "No, "
    ap_verdict(Asked, P, K, N, Reply).

ap_kind_words([planet], planet).
ap_kind_words([dwarf, planet], dwarf_planet).
ap_kind_words([moon], moon).
ap_kind_words([satellite], moon).
ap_kind_words([rocky, planet], class(rocky_planet)).
ap_kind_words([terrestrial, planet], class(rocky_planet)).
ap_kind_words([gas, giant], class(gas_giant)).
ap_kind_words([ice, giant], class(ice_giant)).

ap_verdict(planet, none, K, N, R) :-
    (   ap_kind(K, planet) -> atomic_list_concat_(['Yes, ', N, ' is a planet.'], R)
    ;   ap_kind(K, dwarf_planet) -> atomic_list_concat_(['No, ', N, ' is a dwarf planet, not a planet.'], R)
    ;   ap_kind(K, moon) -> ap_moon_of(K, N, S), atomic_list_concat_(['No, ', S, '.'], R)
    ;   K == sun -> R = 'No. The Sun is not one of the eight planets: they orbit it.'
    ).
ap_verdict(dwarf_planet, none, K, N, R) :-
    (   ap_kind(K, dwarf_planet) -> atomic_list_concat_(['Yes, ', N, ' is a dwarf planet.'], R)
    ;   ap_kind(K, planet) -> atomic_list_concat_(['No, ', N, ' is a planet.'], R)
    ;   ap_kind(K, moon) -> ap_moon_of(K, N, S), atomic_list_concat_(['No, ', S, '.'], R)
    ).
ap_verdict(moon, none, K, N, R) :-
    (   ap_kind(K, moon) -> ap_moon_of(K, N, S), atomic_list_concat_(['Yes, ', S, '.'], R)
    ;   ap_kind(K, planet) -> atomic_list_concat_(['No, ', N, ' is a planet.'], R)
    ;   ap_kind(K, dwarf_planet) -> atomic_list_concat_(['No, ', N, ' is a dwarf planet.'], R)
    ).
ap_verdict(moon, P, K, N, R) :-
    P \== none,
    (   ap_kind(K, moon), ap_orbits(K, P) -> ap_moon_of(K, N, S), atomic_list_concat_(['Yes, ', S, '.'], R)
    ;   ap_kind(K, moon) -> ap_moon_of(K, N, S), atomic_list_concat_(['No, ', S, '.'], R)
    ;   ap_kind(K, planet) -> atomic_list_concat_(['No, ', N, ' is a planet.'], R)
    ;   ap_kind(K, dwarf_planet) -> atomic_list_concat_(['No, ', N, ' is a dwarf planet.'], R)
    ).
ap_verdict(class(C), none, K, N, R) :-
    aeterna_sky(planet_class, K, C0), !,
    ap_class_phrase(C0, Phrase),
    (   C0 == C -> atomic_list_concat_(['Yes, ', N, ' is ', Phrase, '.'], R)
    ;   atomic_list_concat_(['No, ', N, ' is ', Phrase, '.'], R)
    ).

ap_class_phrase(rocky_planet, 'a rocky planet').
ap_class_phrase(gas_giant, 'a gas giant').
ap_class_phrase(ice_giant, 'an ice giant').
ap_class_phrase(dwarf_planet, 'a dwarf planet').

% "Titan is a moon of Saturn"
ap_moon_of(K, N, S) :-
    ap_orbits(K, P), ap_called(P, Pn),
    atomic_list_concat_([N, ' is a moon of ', Pn], S).

% "Does Titan orbit Saturn?"
ap_does_orbit([does|T], Reply) :-
    aeterna_append(Subject, [orbit|Of], T),
    ap_body(Subject, K), ap_body(Of, P),
    ap_orbits(K, P0),
    ap_called(K, N), ap_called(P0, P0n),
    (   P0 == P -> atomic_list_concat_(['Yes, ', N, ' orbits ', P0n, '.'], Reply)
    ;   atomic_list_concat_(['No, ', N, ' orbits ', P0n, '.'], Reply)
    ).

% "What does Mars orbit?", "What is Titan a moon of?", "Which planet does
% Io orbit?", "Whose moon is Triton?", "Where is Pluto?"
ap_orbit(Ws, Reply) :-
    (   Ws = [What|T0], aeterna_memberchk(What, [what, which]),
        ( T0 = [does|T] ; T0 = [planet, does|T] ; T0 = [body, does|T] ),
        aeterna_append(Subject, [orbit], T), Form = orbits
    ;   Ws = [What|T0], aeterna_memberchk(What, [what, which]),
        ( T0 = [is|T] ; T0 = [planet, is|T] ),
        aeterna_append(Subject, [Art, moon, of], T), aeterna_memberchk(Art, [a, the]), Form = moon
    ;   Ws = [whose, moon, is|Subject], Form = moon
    ;   Ws = [where, is|Subject], Form = where
    ),
    ap_body(Subject, K),
    ap_orbits(K, P),
    ap_called_capital(K, N), ap_called(P, Pn),
    (   Form == moon -> ap_kind(K, moon), atomic_list_concat_([N, ' is a moon of ', Pn, '.'], Reply)
    ;   Form == where, aeterna_sky(orbital_region, K, Region), ap_called(Region, Rn)
    ->  atomic_list_concat_([N, ' orbits ', Pn, ', in ', Rn, '.'], Reply)
    ;   atomic_list_concat_([N, ' orbits ', Pn, '.'], Reply)
    ).

% "What kind of planet is Jupiter?"
ap_class([what, Sort, of, planet, is|Subject], Reply) :-
    aeterna_memberchk(Sort, [kind, type, sort]),
    ap_body(Subject, K),
    ap_called_capital(K, N),
    (   aeterna_sky(planet_class, K, C) -> ap_class_phrase(C, P), atomic_list_concat_([N, ' is ', P, '.'], Reply)
    ;   ap_kind(K, moon) -> ap_moon_of(K, it, S), atomic_list_concat_([N, ' is not a planet; ', S, '.'], Reply)
    ).

% Questions about a body's moons: "Does Mars have moons?", "How many moons
% does Jupiter have?", "What are the moons of Uranus?", "What is Saturn's
% largest moon?"
ap_moons_asked(Ws, Reply) :-
    ( aeterna_memberchk(moons, Ws) ; aeterna_memberchk(moon, Ws) ; aeterna_memberchk(satellites, Ws) ),
    ap_mentions(Ws, K, _, _),
    ( aeterna_sky(moon_count, K, _) -> true ; aeterna_sky(has_moon, K, _) -> true ),
    ap_called_capital(K, N),
    (   ( aeterna_memberchk(largest, Ws) ; aeterna_memberchk(biggest, Ws) )
    ->  (   aeterna_sky(largest_moon, K, M) -> ap_called_capital(M, Mn),
            atomic_list_concat_([Mn, ' is ', N, '\'s largest moon.'], Reply)
        ;   aeterna_sky(moon_count, K, 0) -> atomic_list_concat_([N, ' has no moons.'], Reply)
        )
    ;   Ws = [how, many|_]
    ->  (   ap_moons_sentence(K, N, S) , aeterna_sky(moon_count, K, _) -> Reply = S
        ;   ap_major_moons(K, L)
        ->  atomic_list_concat_(['I don\'t know how many moons ', N, ' has in all. Its major moons are ', L, '.'],
                                Reply)
        )
    ;   ap_moons_sentence(K, N, S),
        (   Ws = [D|_], aeterna_memberchk(D, [does, do, has, have])
        ->  ( aeterna_sky(moon_count, K, 0) -> Yes = 'No. ' ; Yes = 'Yes. ' ),
            atomic_list_concat_([Yes, S], Reply)
        ;   Reply = S
        )
    ).

ap_major_moons(K, L) :-
    findall(Mn, ( aeterna_sky(has_moon, K, M), ap_called(M, Mn) ), Ms), Ms \= [],
    aeterna_join_list(Ms, L).

% ap_moons_sentence(+Body, +Name, -Sentence): what the pack says of a
% body's moons, the count only where it is stated.
ap_moons_sentence(K, N, S) :-
    findall(Mn, ( aeterna_sky(has_moon, K, M), ap_called(M, Mn) ), Ms),
    aeterna_length(Ms, Listed),
    (   aeterna_sky(largest_moon, K, Lg), Listed > 1 -> ap_called(Lg, Lgn),
        atomic_list_concat_([' The largest is ', Lgn, '.'], Largest)
    ;   Largest = ''
    ),
    (   aeterna_sky(moon_count, K, 0) -> atomic_list_concat_([N, ' has no moons.'], S)
    ;   aeterna_sky(moon_count, K, 1), Ms = [M1] -> atomic_list_concat_([N, ' has one moon, ', M1, '.'], S)
    ;   aeterna_sky(moon_count, K, 1) -> atomic_list_concat_([N, ' has one moon.'], S)
    ;   aeterna_sky(moon_count, K, C), C == Listed -> aeterna_number_word(C, CW), aeterna_join_list(Ms, L),
        atomic_list_concat_([N, ' has ', CW, ' moons: ', L, '.', Largest], S)
    ;   aeterna_sky(moon_count, K, C) -> aeterna_number_word(C, CW),
        atomic_list_concat_([N, ' has ', CW, ' moons.'], S)
    ;   Ms \= [] -> aeterna_join_list(Ms, L),
        atomic_list_concat_([N, '\'s major moons are ', L, '.', Largest], S)
    ).

% "What is Jupiter?", "Tell me about Pluto.", "What's Titan?": what the
% pack holds of it. A name the dictionary also has for something else (a
% rhea is a bird) is the dictionary's, unless its taxonomy files it among
% the celestial bodies.
ap_what(Ws, Reply) :-
    aeterna_asked_thing(Ws, Thing),            % its article dropped
    \+ ( aeterna_append(_, [A|Thing], Ws), aeterna_memberchk(A, [a, an]) ),
    ( ap_body(Thing, K) -> true ; ap_body([the|Thing], K) ),
    aeterna_sky(noun_kind, K, Kind),           % the Moon and the Sun are the dictionary's
    \+ ap_elsewhere(K),
    ap_called_capital(K, N),
    ap_describe(Kind, K, N, Reply).

ap_elsewhere(K) :-
    aeterna_definition(K, _),
    \+ ( aeterna_neighbours(K, Es), aeterna_memberchk(isa-'celestial body', Es) ).

ap_describe(planet, K, N, R) :-
    aeterna_sky(planet_class, K, C), ap_class_phrase(C, P),
    (   C == rocky_planet -> atomic_list_concat_([N, ' is ', P, ' that orbits the Sun.'], S0)
    ;   atomic_list_concat_([N, ' is ', P, ', a planet that orbits the Sun.'], S0)
    ),
    ap_and_moons(K, S0, R).
ap_describe(dwarf_planet, K, N, R) :-
    (   aeterna_sky(orbital_region, K, Region), ap_called(Region, Rn)
    ->  atomic_list_concat_([N, ' is a dwarf planet that orbits the Sun, in ', Rn, '.'], S0)
    ;   atomic_list_concat_([N, ' is a dwarf planet that orbits the Sun.'], S0)
    ),
    ap_and_moons(K, S0, R).
ap_describe(moon, K, N, R) :-
    ap_moon_of(K, N, S),
    ap_orbits(K, P),
    (   aeterna_sky(largest_moon, P, K), aeterna_sky(has_moon, P, Other), Other \== K
    ->  atomic_list_concat_([S, ', and the largest of its moons.'], R)
    ;   atomic_list_concat_([S, '.'], R)
    ).

ap_and_moons(K, S0, R) :-
    (   ap_moons_sentence(K, 'It', S1) -> atomic_list_concat_([S0, ' ', S1], S2), ap_its(S2, R)
    ;   R = S0
    ).

% "It's major moons" is "Its major moons".
ap_its(S0, S) :-
    atom_codes(S0, Cs0), atom_codes(' It\'s major', Bad), atom_codes(' Its major', Good),
    (   aeterna_append(A, B, Cs0), aeterna_append(Bad, Rest, B)
    ->  aeterna_append(Good, Rest, G), aeterna_append(A, G, Cs), atom_codes(S, Cs)
    ;   S = S0
    ).
