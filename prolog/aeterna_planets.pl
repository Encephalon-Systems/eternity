% The solar system, from Encephalon's planetary science pack
% (aeterna_planets_facts.pl, flattened by tools/knowledge.sh): the Sun, the
% eight planets, the five dwarf planets and their major moons.
%
%   "What is Jupiter?"            Jupiter is a gas giant, a planet that orbits the Sun. ...
%   "What is the largest planet?" The largest planet is Jupiter, a gas giant. It is about ...
%   "How far is Mars from the Sun?" Mars is about 228 million km from the Sun on average, ...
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
ap_reply(Ws, Reply) :- ap_is_superlative(Ws, Reply).
ap_reply(Ws, Reply) :- ap_superlative(Ws, Reply).
ap_reply(Ws, Reply) :- ap_measure_asked(Ws, Reply).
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

% ------------------------------------------------------- measurements
%
% "What is the largest planet?", "Which planet is closest to the Sun?",
% "Is Jupiter the largest planet?", "How big is Mars?", "How far is
% Neptune from the Sun?", "How long is a year on Mars?"
%
% A superlative is EARNED: it is said only of a kind the pack lists in full
% (the eight planets, the five dwarf planets), and only when every member
% is measured; otherwise it is said of those measured, and the rest named.
% Moons are listed only in part, so only the largest moon is known, and
% only because no moon is larger than the body it orbits: an unmeasured
% largest moon is bounded by its primary. Every figure is computed here
% from the pack's whole numbers, so both Prologs say the same.

% ap_sup(?Words, ?Measure, ?Direction, ?Said)
ap_sup([largest], size, max, largest).
ap_sup([biggest], size, max, largest).
ap_sup([smallest], size, min, smallest).
ap_sup([tiniest], size, min, smallest).
ap_sup([heaviest], mass, max, 'most massive').
ap_sup([most, massive], mass, max, 'most massive').
ap_sup([lightest], mass, min, 'least massive').
ap_sup([least, massive], mass, min, 'least massive').
ap_sup([closest], distance, min, closest).
ap_sup([nearest], distance, min, closest).
ap_sup([farthest], distance, max, farthest).
ap_sup([furthest], distance, max, farthest).
ap_sup([most, distant], distance, max, farthest).

ap_measure(size, K, V) :- aeterna_sky(mean_radius_km, K, V).
ap_measure(mass, K, V) :- aeterna_sky(mass_1e18_kg, K, V).
ap_measure(distance, K, V) :- aeterna_sky(mean_distance_km, K, V).

ap_kind_noun([dwarf, planet], dwarf_planet).
ap_kind_noun([dwarf, planets], dwarf_planet).
ap_kind_noun([planet], planet).
ap_kind_noun([planets], planet).
ap_kind_noun([moon], moon).
ap_kind_noun([moons], moon).
ap_kind_noun([satellite], moon).

ap_kind_said(planet, planet, planets).
ap_kind_said(dwarf_planet, 'dwarf planet', 'dwarf planets').
ap_kind_said(moon, moon, moons).

ap_sup_filler(W) :-
    aeterna_memberchk(W, [what, which, is, are, the, in, our, solar, system, of, all, to, from, sun, one, body,
                          tell, me, do, you, know, please]).

% ap_sup_words(+Words, -Measure, -Direction, -Said, -Kind): the words are a
% superlative and a kind, the rest filler.
ap_sup_words(Ws, M, D, Said, Kind) :-
    aeterna_append(B, R, Ws), ap_sup(SupWs, M, D, Said), aeterna_append(SupWs, A, R), !,
    aeterna_append(B, A, Rest0),
    aeterna_append(B1, R1, Rest0), ap_kind_noun(KindWs, Kind), aeterna_append(KindWs, A1, R1), !,
    aeterna_append(B1, A1, Rest),
    ap_all_filler(Rest).

ap_all_filler([]).
ap_all_filler([W|Ws]) :- ap_sup_filler(W), ap_all_filler(Ws).

% ap_members(+Kind, -Bodies): a kind the pack lists in full.
ap_members(Kind, Ks) :-
    aeterna_memberchk(Kind, [planet, dwarf_planet]),
    findall(K, aeterna_sky(noun_kind, K, Kind), Ks).

% ap_ranked(+Measure, +Direction, +Bodies, -Ranked, -Unmeasured): the
% measured bodies, first the one asked for.
ap_ranked(M, D, Ks, Ranked, Missing) :-
    findall(V-K, ( aeterna_member(K, Ks), ap_measure(M, K, V) ), Ps),
    findall(K, ( aeterna_member(K, Ks), \+ ap_measure(M, K, _) ), Missing),
    ap_sort_pairs(Ps, Up),
    (   D == min -> Ranked0 = Up ; ap_rev(Up, [], Ranked0) ),
    ap_values_dropped(Ranked0, Ranked).

ap_sort_pairs([], []).
ap_sort_pairs([P|Ps], S) :- ap_sort_pairs(Ps, S0), ap_insert_pair(P, S0, S).
ap_insert_pair(P, [], [P]).
ap_insert_pair(V-K, [W-L|Ps], S) :-
    (   V =< W -> S = [V-K, W-L|Ps]
    ;   ap_insert_pair(V-K, Ps, S0), S = [W-L|S0]
    ).

ap_rev([], A, A).
ap_rev([X|Xs], A, R) :- ap_rev(Xs, [X|A], R).

ap_values_dropped([], []).
ap_values_dropped([_-K|Ps], [K|Ks]) :- ap_values_dropped(Ps, Ks).

% ap_largest_moon(-Moon, -Second): the largest moon of all, earned as above.
ap_largest_moon(W, Second) :-
    findall(M, aeterna_sky(largest_moon, _, M), Ms),
    ap_ranked(size, max, Ms, [W, Second|_], _),
    ap_measure(size, W, Vw),
    \+ ( ap_has_moons(P),
         \+ ( aeterna_sky(largest_moon, P, M), ap_measure(size, M, _) ),
         \+ ( ap_measure(size, P, Vp), Vp < Vw ) ).

ap_has_moons(P) :- aeterna_sky(has_moon, P, _).
ap_has_moons(P) :- aeterna_sky(moon_count, P, C), C > 0, \+ aeterna_sky(has_moon, P, _).

% "What is the largest planet?"
ap_superlative(Ws, Reply) :-
    ap_sup_words(Ws, M, D, Said, Kind),
    ap_kind_said(Kind, One, Many),
    (   Kind == moon
    ->  ap_moon_superlative(M, D, Reply)
    ;   ap_members(Kind, Ks), ap_ranked(M, D, Ks, Ranked, Missing),
        (   Ranked = [W|Rest]
        ->  ap_superlative_reply(M, D, Said, Kind, One, Many, W, Rest, Missing, Reply)
        ;   ap_measure_plural(M, Mp), atomic_list_concat_(['I don\'t know the ', Mp, ' of the ', Many, '.'], Reply)
        )
    ).

ap_moon_superlative(size, max, Reply) :- !,
    ap_largest_moon(W, Second),
    ap_called_capital(W, N),
    ap_orbits(W, P), ap_called(P, Pn),
    atomic_list_concat_(['The largest moon in the solar system is ', N, ', a moon of ', Pn, '.'], S0),
    ap_measure_sentence(size, W, 'It', S1),
    ap_measure(size, W, Vw),
    findall(Kn, ( aeterna_sky(noun_kind, K, planet), ap_measure(size, K, V), V < Vw, ap_called(K, Kn) ), Smaller),
    (   Smaller = [] -> S2 = ''
    ;   aeterna_join_list(Smaller, Sl), atomic_list_concat_([' It is larger than the planet ', Sl, '.'], S2)
    ),
    ap_next(size, Second, S3),
    atomic_list_concat_([S0, ' ', S1, S2, ' ', S3, '.'], Reply).
ap_moon_superlative(size, min, 'I can\'t say which moon is the smallest: I know only the major moons, and the giant planets have many small ones.') :- !.
ap_moon_superlative(M, _, Reply) :-
    ap_measure_plural(M, Mp),
    atomic_list_concat_(['I don\'t know the ', Mp, ' of the moons.'], Reply).

ap_measure_plural(size, sizes).
ap_measure_plural(mass, masses).
ap_measure_plural(distance, 'distances from the Sun').
ap_measure_singular(size, size).
ap_measure_singular(mass, mass).
ap_measure_singular(distance, 'distance from the Sun').

ap_superlative_reply(M, D, Said, Kind, One, Many, W, Rest, Missing, Reply) :-
    ap_called_capital(W, N),
    ap_lead(M, Said, One, Many, Missing, N, Lead),
    ap_where(Kind, W, Where),
    atomic_list_concat_([Lead, Where, '.'], S0),
    ap_measure_sentence(M, W, 'It', S1),
    ap_extra(M, D, Kind, W, Missing, S2),
    (   Rest = [Second|_] -> ap_next(M, Second, S3n), ap_but(M, D, W, Second, But),
        atomic_list_concat_([' ', S3n, But, '.'], S3)
    ;   S3 = ''
    ),
    ap_missing(M, Missing, S4),
    (   M == size, D == max -> atomic_list_concat_([S0, ' ', S1, S2, S3, S4], Reply)
    ;   atomic_list_concat_([S0, ' ', S1, S3, S2, S4], Reply)
    ).

ap_lead(distance, Said, One, _, [], N, L) :- !,
    ( Said == closest -> To = ' to ' ; To = ' from ' ),
    atomic_list_concat_(['The ', One, ' ', Said, To, 'the Sun is ', N], L).
ap_lead(_, Said, One, _, [], N, L) :- !,
    atomic_list_concat_(['The ', Said, ' ', One, ' is ', N], L).
ap_lead(M, Said, _, Many, _, N, L) :-
    ap_measure_singular(M, Ms),
    atomic_list_concat_(['Of the ', Many, ' whose ', Ms, ' I know, the ', Said, ' is ', N], L).

ap_where(planet, K, W) :- aeterna_sky(planet_class, K, C), ap_class_phrase(C, P), !, atomic_list_concat_([', ', P], W).
ap_where(dwarf_planet, K, W) :- aeterna_sky(orbital_region, K, R), ap_called(R, Rn), !, atomic_list_concat_([', in ', Rn], W).
ap_where(_, _, '').

% ap_measure_sentence(+Measure, +Body, +Subject, -Sentence)
ap_measure_sentence(size, K, Subj, S) :-
    ap_measure(size, K, R), D is 2 * R, ap_grouped(D, Dw),
    (   K == earth -> atomic_list_concat_([Subj, ' is about ', Dw, ' km across.'], S)
    ;   aeterna_sky(mean_radius_km, earth, E), ap_ratio(R, E, wide, Rw),
        atomic_list_concat_([Subj, ' is about ', Dw, ' km across, ', Rw, '.'], S)
    ).
ap_measure_sentence(mass, K, Subj, S) :-
    ap_measure(mass, K, Mk),
    (   K == earth -> atomic_list_concat_([Subj, ' has a mass of about 5.97 trillion trillion kg.'], S)
    ;   aeterna_sky(mass_1e18_kg, earth, E), ap_ratio(Mk, E, massive, Rw),
        atomic_list_concat_([Subj, ' is ', Rw, '.'], S)
    ).
ap_measure_sentence(distance, K, Subj, S) :-
    ap_measure(distance, K, Km), ap_km(Km, Kw),
    (   K == earth -> Than = ''
    ;   aeterna_sky(mean_distance_km, earth, E), ap_ratio(Km, E, far, Rw), atomic_list_concat_([', ', Rw], Than)
    ),
    (   aeterna_sky(orbital_period_days, K, Days) -> ap_period(Days, Pw),
        atomic_list_concat_([' It goes around the Sun once in ', Pw, '.'], Year)
    ;   Year = ''
    ),
    atomic_list_concat_([Subj, ' is about ', Kw, ' from the Sun on average', Than, '.', Year], S).

% What else the pack shows of the one asked for.
ap_extra(size, max, planet, W, [], S) :-               % the largest is the heaviest too
    ap_members(planet, Ks), ap_ranked(mass, max, Ks, [W|_], []), !,
    ap_measure(mass, W, Mw),
    findall(V, ( aeterna_member(K, Ks), K \== W, ap_measure(mass, K, V) ), Vs), ap_sum(Vs, Others),
    aeterna_sky(mass_1e18_kg, earth, E), ap_ratio(Mw, E, massive, Rw),
    (   Mw > 2 * Others -> T = ', more than twice as massive as all the other planets together'
    ;   Mw > Others -> T = ', more massive than all the other planets together'
    ;   T = ''
    ),
    atomic_list_concat_([' It is also the most massive, ', Rw, T, '.'], S).
ap_extra(size, min, Kind, W, [], S) :-                 % moons larger than it
    Kind == planet,
    ap_measure(size, W, Vw),
    findall(N, ( aeterna_sky(has_moon, _, Mn), ap_measure(size, Mn, V), V > Vw, ap_called(Mn, N) ), Ns),
    Ns = [_|_], !,
    aeterna_length(Ns, C), aeterna_join_list(Ns, L), ap_called(W, Wn),
    (   C == 1 -> atomic_list_concat_([' One moon is larger than ', Wn, ': ', L, '.'], S)
    ;   aeterna_number_word(C, Cw), aeterna_capital(Cw, Cc),
        atomic_list_concat_([' ', Cc, ' moons are larger than ', Wn, ': ', L, '.'], S)
    ).
ap_extra(distance, max, planet, W, [], S) :-           % the dwarf planets beyond
    ap_measure(distance, W, Vw),
    findall(N, ( aeterna_sky(noun_kind, K, dwarf_planet), ap_measure(distance, K, V), V > Vw, ap_called(K, N) ), Ns),
    Ns = [_|_], !,
    aeterna_join_list(Ns, L),
    atomic_list_concat_([' The dwarf planets ', L, ' orbit farther out.'], S).
ap_extra(_, _, _, _, _, '').

ap_sum([], 0).
ap_sum([V|Vs], S) :- ap_sum(Vs, S0), S is S0 + V.

% "Saturn is next, at about 116,464 km across."
ap_next(M, K, S) :-
    ap_called_capital(K, N),
    ap_at(M, K, At),
    (   aeterna_sky(noun_kind, K, moon), ap_orbits(K, P), ap_called(P, Pn)
    ->  atomic_list_concat_([N, ', a moon of ', Pn, ', is next, at ', At], S)
    ;   atomic_list_concat_([N, ' is next, at ', At], S)
    ).

ap_at(size, K, At) :- ap_measure(size, K, R), D is 2 * R, ap_grouped(D, Dw), atomic_list_concat_(['about ', Dw, ' km across'], At).
ap_at(mass, K, At) :-
    ap_measure(mass, K, Mk), aeterna_sky(mass_1e18_kg, earth, E), ap_ratio_parts(Mk, E, Kind, Num),
    (   Kind == times -> atomic_list_concat_(['about ', Num, ' times Earth\'s mass'], At)
    ;   atomic_list_concat_(['about ', Num, ' of Earth\'s mass'], At)
    ).
ap_at(distance, K, At) :- ap_measure(distance, K, Km), ap_km(Km, Kw), atomic_list_concat_(['about ', Kw], At).

% "Eris is next ..., but it is more massive.": said only against the order.
ap_but(size, max, W, K, ', but it is more massive') :-
    ap_measure(mass, W, A), ap_measure(mass, K, B), B > A, !.
ap_but(size, min, W, K, ', but it is less massive') :-
    ap_measure(mass, W, A), ap_measure(mass, K, B), B < A, !.
ap_but(mass, max, W, K, ', but it is larger') :-
    ap_measure(size, W, A), ap_measure(size, K, B), B > A, !.
ap_but(mass, min, W, K, ', but it is smaller') :-
    ap_measure(size, W, A), ap_measure(size, K, B), B < A, !.
ap_but(_, _, _, _, '').

ap_missing(_, [], '') :- !.
ap_missing(M, Ks, S) :-
    findall(N, ( aeterna_member(K, Ks), ap_called(K, N) ), Ns), aeterna_join_list(Ns, L),
    ap_measure_singular(M, Ms),
    atomic_list_concat_([' I don\'t know the ', Ms, ' of ', L, '.'], S).

% "Is Jupiter the largest planet?"
ap_is_superlative([is|T], Reply) :-
    aeterna_append(Subj, [the|Q], T), ap_body(Subj, K),
    ap_sup_words(Q, M, D, Said, Kind),
    aeterna_memberchk(Kind, [planet, dwarf_planet]),
    ap_kind_said(Kind, One, _),
    ap_members(Kind, Ks), ap_ranked(M, D, Ks, Ranked, []),
    Ranked = [W|_],
    ap_called(K, N), ap_called_capital(W, Wn),
    ap_said_whole(M, Said, One, Whole),
    (   K == W
    ->  ap_measure_sentence(M, K, 'It', S1),
        atomic_list_concat_(['Yes, ', N, ' is ', Whole, '. ', S1], Reply)
    ;   \+ aeterna_memberchk(K, Ks)
    ->  ( ap_kind(K, K1) -> true ; K1 = none ),
        (   ap_kind_said(K1, One1, _) -> ap_article(One1, A1),
            atomic_list_concat_(['No, ', N, ' is ', A1, ' ', One1, ', not a ', One, '. '], S0)
        ;   atomic_list_concat_(['No, ', N, ' is not a ', One, '. '], S0)
        ),
        ap_said_whole(M, Said, One, Wh0), aeterna_capital(Wh0, Wh1),
        atomic_list_concat_([S0, Wh1, ' is ', Wn, '.'], Reply)
    ;   ap_rank(K, Ranked, 1, R), ap_ordinal(R, Ord), ap_rank_said(M, Said, One, Ord, Rs),
        ap_said_whole(M, Said, One, Wh),
        atomic_list_concat_(['No, ', Wn, ' is ', Wh, '. ', N, ' is ', Rs, '.'], Reply)
    ).

ap_said_whole(distance, Said, One, W) :- !,
    ( Said == closest -> To = ' to ' ; To = ' from ' ),
    atomic_list_concat_(['the ', One, ' ', Said, To, 'the Sun'], W).
ap_said_whole(_, Said, One, W) :- atomic_list_concat_(['the ', Said, ' ', One], W).

ap_rank(K, [K|_], R, R) :- !.
ap_rank(K, [_|Ks], R0, R) :- R1 is R0 + 1, ap_rank(K, Ks, R1, R).

ap_ordinal(2, second). ap_ordinal(3, third). ap_ordinal(4, fourth). ap_ordinal(5, fifth).
ap_ordinal(6, sixth). ap_ordinal(7, seventh). ap_ordinal(8, eighth).

ap_rank_said(distance, closest, One, Ord, S) :- !, atomic_list_concat_(['the ', Ord, ' ', One, ' from the Sun'], S).
ap_rank_said(distance, farthest, One, Ord, S) :- !, atomic_list_concat_(['the ', Ord, ' farthest ', One, ' from the Sun'], S).
ap_rank_said(_, Said, One, Ord, S) :- atomic_list_concat_(['the ', Ord, ' ', Said, ' ', One], S).

ap_article(W, A) :- atom_codes(W, [C|_]), ( aeterna_memberchk(C, [0'a, 0'e, 0'i, 0'o, 0'u]) -> A = an ; A = a ).

% "How big is Mars?", "How far is Neptune from the Sun?", "How long is a
% year on Mars?", "How heavy is Jupiter?"
ap_measure_asked(Ws, Reply) :-
    ap_measure_question(Ws, M, Subj),
    ap_body(Subj, K),
    ap_measure_answer(M, K, Reply).

ap_measure_question([how, Adj, is|S], size, S) :- aeterna_memberchk(Adj, [big, large, wide]).
ap_measure_question([how, Adj, is|S], mass, S) :- aeterna_memberchk(Adj, [heavy, massive]).
ap_measure_question([how, much, does|T], mass, S) :- aeterna_append(S, [weigh], T).
ap_measure_question([what, is, the, Noun, of|S], size, S) :- aeterna_memberchk(Noun, [size, radius, diameter, width]).
ap_measure_question([what, is, the, mass, of|S], mass, S).
ap_measure_question([what, the|T], M, S) :- ap_measure_question([what, is, the|T], M, S).
ap_measure_question([how, far, is|T], distance, S) :-
    (   aeterna_append(S, [from, the, sun], T) -> true
    ;   aeterna_append(S, [away, from, the, sun], T) -> true
    ;   aeterna_append(S, [away], T) -> true
    ;   S = T
    ).
ap_measure_question([how, far, away, is|T], distance, S) :-
    (   aeterna_append(S, [from, the, sun], T) -> true ; S = T ).
ap_measure_question([how, far, from, the, sun, is|S], distance, S).
ap_measure_question([what, is, the, distance, from, the, sun, to|S], distance, S).
ap_measure_question([how, long, is, a, year, on|S], year, S).
ap_measure_question([how, long, is|T], year, S) :- aeterna_append(S, [year], T).
ap_measure_question([how, long, does, it, take|T], year, S) :-
    aeterna_append(S, [to|Rest], T), ap_round_the_sun(Rest).
ap_measure_question([how, long, does|T], year, S) :-
    aeterna_append(S, [take, to|Rest], T), ap_round_the_sun(Rest).

ap_round_the_sun([orbit, the, sun]).
ap_round_the_sun([go, around, the, sun]).
ap_round_the_sun([go, round, the, sun]).
ap_round_the_sun([circle, the, sun]).

ap_measure_answer(year, K, Reply) :- !,
    aeterna_sky(orbital_period_days, K, Days), ap_period(Days, Pw),
    ap_called_capital(K, N),
    (   K == earth -> atomic_list_concat_([N, ' goes around the Sun once in about 365 days: that is its year.'], Reply)
    ;   Days < 730, Days > 365 -> Y10 is (Days * 100 + 1826) // 3652,
        ap_tenths(Y10, Yw),
        atomic_list_concat_(['A year on ', N, ' is ', Pw, ', about ', Yw, ' Earth years: it goes around the Sun once in that time.'], Reply)
    ;   Days >= 730 -> ap_earth_years(Pw, Ew),
        atomic_list_concat_(['A year on ', N, ' is ', Ew, ': it goes around the Sun once in that time.'], Reply)
    ;   atomic_list_concat_(['A year on ', N, ' is ', Pw, ': it goes around the Sun once in that time.'], Reply)
    ).

ap_measure_answer(M, K, Reply) :-
    ap_measure(M, K, _),
    ap_called_capital(K, N),
    ap_measure_sentence(M, K, N, S0),
    ap_rank_note(M, K, Note),
    atomic_list_concat_([S0, Note], Reply).

% 'about 12 years' as 'about 12 Earth years'.
ap_earth_years(Pw, Ew) :-
    atom_codes(Pw, Cs), atom_codes(' years', Ys),
    aeterna_append(Front, Ys, Cs), !,
    atom_codes(F, Front), atomic_list_concat_([F, ' Earth years'], Ew).

% " It is the largest planet." when it is, and it is known.
ap_rank_note(M, K, Note) :-
    ap_kind(K, Kind), ap_members(Kind, Ks), ap_kind_said(Kind, One, _),
    ap_ranked(M, max, Ks, [Top|_], []), ap_ranked(M, min, Ks, [Bottom|_], []),
    (   K == Top -> ap_sup(_, M, max, Said)
    ;   K == Bottom -> ap_sup(_, M, min, Said)
    ), !,
    ap_said_whole(M, Said, One, W),
    atomic_list_concat_([' It is ', W, '.'], Note).
ap_rank_note(size, K, ' It is the largest moon in the solar system.') :-
    ap_largest_moon(K, _), !.
ap_rank_note(_, _, '').

% ----------------------------------------------------------- numbers

% ap_grouped(+N, -Atom): 69911 as '69,911'.
ap_grouped(N, A) :-
    number_codes(N, Cs), ap_rev(Cs, [], R), ap_group3(R, G), ap_rev(G, [], Out), atom_codes(A, Out).
ap_group3([A, B, C, D|T], [A, B, C, 44|G]) :- !, ap_group3([D|T], G).
ap_group3(Cs, Cs).

% ap_tenths(+T, -Atom): 579 as '57.9'; 2280 as '228'.
ap_tenths(T, A) :-
    I is T // 10, F is T mod 10, ap_grouped(I, Iw),
    (   F =:= 0 -> A = Iw ; number_codes(F, Fc), atom_codes(Fw, Fc), atomic_list_concat_([Iw, '.', Fw], A) ).

% ap_km(+Km, -Atom): '57.9 million km', '4.5 billion km'.
ap_km(Km, A) :-
    (   Km >= 1000000000 -> T is (Km + 50000000) // 100000000, ap_tenths(T, Tw), atomic_list_concat_([Tw, ' billion km'], A)
    ;   Km >= 1000000 -> T is (Km + 50000) // 100000, ap_tenths(T, Tw), atomic_list_concat_([Tw, ' million km'], A)
    ;   ap_grouped(Km, Kw), atomic_list_concat_([Kw, ' km'], A)
    ).

% ap_period(+Days, -Atom): 'about 88 days', 'about 165 years'.
ap_period(Days, A) :-
    (   Days < 730 -> ap_grouped(Days, Dw), atomic_list_concat_(['about ', Dw, ' days'], A)
    ;   Y10 is (Days * 100 + 1826) // 3652,
        (   Y10 < 100 -> ap_tenths(Y10, Yw) ; Y is (Y10 + 5) // 10, ap_grouped(Y, Yw) ),
        atomic_list_concat_(['about ', Yw, ' years'], A)
    ).

% ap_ratio_parts(+A, +B, -Kind, -Number): A/B as times ('11', '9.1') or a
% percent ('38%', '0.2%', 'less than 0.1%').
ap_ratio_parts(A, B, Kind, Num) :-
    R10 is (A * 10 + B // 2) // B,
    (   R10 >= 100 -> Kind = times, R is (A + B // 2) // B, ap_grouped(R, Num)
    ;   R10 >= 10 -> Kind = times, ap_tenths(R10, Num)
    ;   Q is (A * 1000 + B // 2) // B, Kind = percent,
        (   Q >= 100 -> P is (Q + 5) // 10, ap_grouped(P, Pw), atomic_list_concat_([Pw, '%'], Num)
        ;   Q >= 1 -> ap_tenths(Q, Qw), atomic_list_concat_([Qw, '%'], Num)
        ;   Num = 'less than 0.1%'
        )
    ).

% ap_ratio(+A, +B, +Adjective, -Phrase): 'about 11 times as wide as Earth'.
ap_ratio(A, B, Adj, P) :-
    ap_ratio_parts(A, B, Kind, Num),
    (   Kind == times, Num == '1' -> atomic_list_concat_(['about as ', Adj, ' as Earth'], P)
    ;   Kind == times -> atomic_list_concat_(['about ', Num, ' times as ', Adj, ' as Earth'], P)
    ;   Num == 'less than 0.1%' -> atomic_list_concat_(['less than 0.1% as ', Adj, ' as Earth'], P)
    ;   atomic_list_concat_(['about ', Num, ' as ', Adj, ' as Earth'], P)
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

ap_and_moons(K, S, R) :-
    ap_rank_note(size, K, Note),               % " It is the largest planet."
    atomic_list_concat_([S, Note], S0),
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
