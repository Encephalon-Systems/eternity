% Intellectus corpus: generated families.
%
% ic_ex(Family, Phrasing, Context, Input, Reading): Context, Input and Reading
% are token lists (see render.pl); Context is [] when there is none. Phrasing
% is train or heldout: a held-out phrasing is a wording of the input that the
% training set never uses, so the held-out set tests consistency across
% phrasings. Readings follow the Intellectus voice: neutral, impersonal,
% concise, explicit about uncertainty. "I" in an input is the writer and is
% read as "you"; "you" in an input is the listener.

% ============================================================================
% 1. Prepositional-phrase attachment ("I saw the man with the telescope.")
% ============================================================================

% ic_seeing(Past, Base, Instruments, People): an instrument the verb can use,
% and people who could equally be holding it.
ic_seeing(saw, see, [telescope, spyglass, 'pair of binoculars', 'magnifying glass'],
          [man, woman, stranger, sailor, child, guard]).
ic_seeing(watched, watch, [telescope, 'pair of binoculars', spyglass],
          [man, woman, climber, sailor, fisherman]).
ic_seeing(hit, hit, [stick, umbrella, broom, cane, newspaper],
          [man, thief, stranger, burglar]).
ic_seeing(poked, poke, [stick, umbrella, pencil, cane],
          [boy, girl, man, woman, clown]).
ic_seeing(photographed, photograph, [camera, phone],
          [tourist, woman, man, guide, painter]).
ic_seeing(tapped, tap, [pencil, cane, umbrella, spoon],
          [man, woman, waiter, teacher]).
ic_seeing(recorded, record, [microphone, phone, camera],
          [singer, speaker, man, woman]).
ic_seeing(signalled, signal, [torch, flag, mirror],
          [driver, sailor, pilot, guard]).

% Things a person can have but cannot be used for the action.
ic_trait(['red hat']).
ic_trait([beard]).
ic_trait(['blue coat']).
ic_trait(['broken arm']).
ic_trait(['loud voice']).
ic_trait(['grey scarf']).
ic_trait(['green umbrella']).
ic_trait(['heavy suitcase']).
ic_trait(['white dog']).

% An instrument used on a thing that cannot hold it.
ic_tool(opened, open, [key, crowbar, knife], [door, gate, box, crate, tin]).
ic_tool(cut, cut, [knife, scissors, saw], [bread, rope, cake, ribbon, branch]).
ic_tool(wrote, write, [pen, pencil, 'fountain pen'], [letter, note, list, poem]).
ic_tool(ate, eat, [spoon, fork, chopsticks], [soup, rice, cake, salad]).
ic_tool(dug, dig, [spade, shovel, trowel], [hole, trench, ditch]).
ic_tool(painted, paint, [brush, roller, sponge], [fence, wall, door, shed]).
ic_tool(swept, sweep, [broom, brush], [floor, porch, yard, kitchen]).
ic_tool(fixed, fix, [hammer, screwdriver, wrench, glue], [chair, shelf, bike, clock]).
ic_tool(cleaned, clean, [cloth, sponge, brush], [window, table, mirror, sink]).
ic_tool(measured, measure, [ruler, tape], [table, room, window, plank]).

ic_ex(pp_attachment, train, [], In, Rd) :-
    ic_agent(A, R),
    ic_seeing(Past, Base, Insts, People),
    ic_member(I, Insts), ic_member(P, People),
    In = [A, Past, the, P, with, the, I, '.'],
    Rd = [the, sentence, has, two, possible, interpretations, '.',
          R, may, have, used, the, I, to, Base, the, P, ',', or, the, P,
          may, have, had, the, I, '.', the, intended, meaning, is, unclear, '.'].
ic_ex(pp_attachment, train, [], In, Rd) :-
    ic_agent(A, R),
    ic_seeing(Past, _, _, People), ic_member(P, People),
    ic_trait(T),
    ic_append_all([[A, Past, the, P, with, the], T, ['.']], In),
    ic_append_all([[R, Past, the, P, who, had, the], T, ['.']], Rd).
ic_ex(pp_attachment, train, [], In, Rd) :-
    ic_agent(A, R),
    ic_tool(Past, Base, Tools, Things),
    ic_member(T, Tools), ic_member(O, Things),
    In = [A, Past, the, O, with, the, T, '.'],
    Rd = [R, used, the, T, to, Base, the, O, '.'].
% Held-out wording: the instrument first removes the ambiguity.
ic_ex(pp_attachment, heldout, [], In, Rd) :-
    A = 'I', R = you,
    ic_seeing(Past, Base, Insts, People),
    ic_member(I, Insts), ic_member(P, People),
    In = [using, the, I, ',', A, Past, the, P, '.'],
    Rd = [R, used, the, I, to, Base, the, P, '.'].

% ============================================================================
% 2. Pronoun reference settled by meaning (Winograd-style), or not settled.
% ============================================================================

% ic_ref(Head, Clause, Answer): Head mentions x and y; Clause contains p (the
% pronoun), be (its past of "be"), and its pronoun refers to x, y, likely(x),
% likely(y) or either.
ic_ref([x, thanked, y, because], [p, had, been, so, helpful], y).
ic_ref([x, apologized, to, y, because], [p, had, been, rude], x).
ic_ref([x, called, y, because], [p, needed, advice], x).
ic_ref([x, called, y, because], [p, be, an, expert, on, gardening], y).
ic_ref([x, asked, y, for, directions, because], [p, be, lost], x).
ic_ref([x, asked, y, for, directions, because], [p, knew, the, city, well], y).
ic_ref([x, waited, for, y, because], [p, be, late], y).
ic_ref([x, beat, y, at, chess, because], [p, played, carefully], x).
ic_ref([x, beat, y, at, chess, because], [p, made, a, careless, mistake], y).
ic_ref([x, congratulated, y, because], [p, had, won, the, race], y).
ic_ref([x, comforted, y, because], [p, be, upset], y).
ic_ref([x, envied, y, because], [p, owned, a, boat], y).
ic_ref([x, phoned, y, ',', but], [p, did, not, answer], y).
ic_ref([x, lent, y, an, umbrella, because], [p, had, forgotten, to, bring, one], y).
ic_ref([x, could, not, hear, y, because], [p, spoke, too, quietly], y).
ic_ref([x, gave, y, a, lift, because], [p, had, missed, the, bus], y).
ic_ref([x, followed, y, because], [p, knew, the, way], y).
ic_ref([x, followed, y, because], [p, did, not, know, the, way], x).
ic_ref([x, paid, y, because], [p, had, repaired, the, roof], y).
ic_ref([x, hired, y, because], [p, be, good, at, the, job], y).
ic_ref([x, hired, y, because], [p, needed, help, with, the, shop], x).
ic_ref([x, visited, y, in, hospital, because], [p, be, ill], y).
ic_ref([x, visited, y, in, hospital, because], [p, be, worried], x).
ic_ref([x, told, y, a, joke, ',', and], [p, laughed, loudly], likely(y)).
ic_ref([x, shouted, at, y, ',', and], [p, started, to, cry], likely(y)).
ic_ref([x, met, y, after], [p, finished, work], either).
ic_ref([x, told, y, that], [p, had, won, the, prize], either).
ic_ref([x, visited, y, while], [p, be, in, 'Lisbon'], either).
ic_ref([x, wrote, to, y, after], [p, moved, to, a, new, town], either).
ic_ref([x, argued, with, y, until], [p, left], either).
ic_ref([x, saw, y, just, before], [p, fell], either).

ic_subst([], _, _, _, _, []).
ic_subst([T|Ts], X, Y, P, Be, [U|Us]) :-
    (   T == x -> U = X
    ;   T == y -> U = Y
    ;   T == p -> U = P
    ;   T == be -> U = Be
    ;   U = T
    ),
    ic_subst(Ts, X, Y, P, Be, Us).

% The quoted pronoun, as it is mentioned in a reading.
ic_quote(W, Q) :- atom_concat('\'', W, Q0), atom_concat(Q0, '\'', Q).

ic_ex(pronoun_reference, train, [], In, Rd) :-
    ic_ref(Head, Clause, Ans),
    ic_pair(X, Y),
    ic_pronoun(P, _, Be),
    ic_subst(Head, X, Y, P, Be, H1),
    ic_subst(Clause, X, Y, P, Be, C1),
    ic_append_all([H1, C1, ['.']], In),
    ic_quote(P, Q),
    ic_ref_reading(Ans, Head, Clause, X, Y, Q, Rd).

ic_ref_reading(Ans, Head, Clause, X, Y, Q, Rd) :-
    ( Ans = x ; Ans = y ), !,
    ( Ans = x -> R = X ; R = Y ),
    ic_subst(Head, X, Y, R, was, H2),
    ic_subst(Clause, X, Y, R, was, C2),
    ic_append_all([[Q, refers, to, R, '.', the, sentence, means, that], H2, C2, ['.']], Rd).
ic_ref_reading(likely(A), Head, Clause, X, Y, Q, Rd) :- !,
    ( A = x -> R = X ; R = Y ),
    ic_subst(Head, X, Y, R, was, H2),
    ic_subst(Clause, X, Y, R, was, C2),
    ic_append_all([[Q, most, likely, refers, to, R, '.', the, sentence, probably, means, that],
                   H2, C2, ['.']], Rd).
ic_ref_reading(either, _, [_|Tail], X, Y, Q, Rd) :-
    ic_subst(Tail, X, Y, x, was, T2),
    ic_append_all([[Q, could, refer, to, either, X, or, Y, '.',
                    the, sentence, does, not, make, clear, who], T2, ['.']], Rd).

% Things, not people: the adjective decides.
ic_fit(trophy, suitcase). ic_fit(book, drawer). ic_fit(guitar, case).
ic_fit(cake, tin). ic_fit(lamp, box). ic_fit(coat, locker).
ic_fit(table, van). ic_fit(laptop, bag). ic_fit(painting, frame).
ic_fit(shoe, box). ic_fit(blanket, basket). ic_fit(map, envelope).

ic_through(sofa, doorway). ic_through(piano, door). ic_through(wardrobe, gate).
ic_through(bed, hallway). ic_through(fridge, door). ic_through(boat, canal).

ic_ex(pronoun_reference, train, [], In, Rd) :-
    ic_fit(A, B),
    ic_member(Adj-R, [big-A, large-A, small-B]),
    In = [the, A, did, not, fit, in, the, B, because, it, was, too, Adj, '.'],
    Rd = ['\'it\'', refers, to, the, R, '.', the, sentence, means, that, the, A,
          did, not, fit, in, the, B, because, the, R, was, too, Adj, '.'].
ic_ex(pronoun_reference, train, [], In, Rd) :-
    ic_through(A, B),
    ic_member(Adj-R, [wide-A, big-A, narrow-B]),
    In = [the, A, would, not, go, through, the, B, because, it, was, too, Adj, '.'],
    Rd = ['\'it\'', refers, to, the, R, '.', the, sentence, means, that, the, A,
          would, not, go, through, the, B, because, the, R, was, too, Adj, '.'].
ic_ex(pronoun_reference, train, [], In, Rd) :-
    ic_member(A-B, [stone-window, ball-vase, branch-greenhouse, hammer-mirror]),
    ic_member(Adj-R, [heavy-A, fragile-B, thin-B]),
    In = [the, A, broke, the, B, because, it, was, so, Adj, '.'],
    Rd = ['\'it\'', refers, to, the, R, '.', the, sentence, means, that, the, A,
          broke, the, B, because, the, R, was, so, Adj, '.'].
% A person and a thing: "it" cannot be the person.
ic_ex(pronoun_reference, train, [], In, Rd) :-
    ic_few_name(N),
    ic_member(T, [suitcase, box, crate, sack, trunk]),
    ic_member(Cl-RdCl,
              [[it, was, too, heavy]-[the, T, was, too, heavy],
               [P, was, too, tired]-[N, was, too, tired]]),
    ( Cl = [it|_] -> P = she, Q = '\'it\'', Ref = [the, T]
    ; ic_member(P, [she, he]), ic_quote(P, Q), Ref = [N] ),
    ic_append_all([[N, could, not, lift, the, T, because], Cl, ['.']], In),
    ic_append_all([[Q, refers, to], Ref, ['.', the, sentence, means, that, N,
                    could, not, lift, the, T, because], RdCl, ['.']], Rd).
% Held-out wording: the clause first.
ic_ex(pronoun_reference, heldout, [], In, Rd) :-
    ic_member(Head-Clause-Ans,
              [[x, thanked, y]-[p, had, been, so, helpful]-y,
               [x, asked, y, for, directions]-[p, be, lost]-x,
               [x, gave, y, a, lift]-[p, had, missed, the, bus]-y,
               [x, hired, y]-[p, needed, help, with, the, shop]-x]),
    ic_pair(X, Y),
    ic_pronoun(P, _, Be),
    ic_subst(Clause, X, Y, P, Be, C1),
    ic_subst(Head, X, Y, P, Be, H1),
    ic_append_all([[because], C1, [','], H1, ['.']], In),
    ic_quote(P, Q),
    ( Ans = x -> R = X ; R = Y ),
    ic_subst(Clause, X, Y, R, was, C2),
    ic_subst(Head, X, Y, R, was, H2),
    ic_append_all([[Q, refers, to, R, '.', the, sentence, means, that], H2,
                   [because], C2, ['.']], Rd).

% ============================================================================
% 3. Instructions: complete, incomplete, and completed by context.
% ============================================================================

% ic_instr(Verb, Ing, Object noun phrase role, Goal role, Goal phrase builder)
ic_movable(box). ic_movable(lamp). ic_movable(chair). ic_movable(crate).
ic_movable(plant). ic_movable(bicycle). ic_movable(table). ic_movable(ladder).
ic_movable(suitcase). ic_movable(mirror).

ic_place(garage, in). ic_place(kitchen, in). ic_place(attic, in).
ic_place(hall, in). ic_place(porch, on). ic_place(shelf, on).
ic_place(cellar, in). ic_place(balcony, on). ic_place(van, in).

ic_sendable(report). ic_sendable(letter). ic_sendable(parcel).
ic_sendable(invoice). ic_sendable(photos). ic_sendable(contract).

ic_giveable(book). ic_giveable(key). ic_giveable(note). ic_giveable(ticket).
ic_giveable(map). ic_giveable(receipt).

% Instruction or polite request, and how each wording frames the verb phrase.
ic_wording(train, instruction, [], '.').
ic_wording(train, instruction, [please], '.').
ic_wording(train, request, [could, you], '?').
ic_wording(train, request, [can, you], '?').
ic_wording(heldout, instruction, ['I', need, you, to], '.').
ic_wording(heldout, request, [would, you, be, able, to], '?').

ic_kind_open(instruction, [this, is, an, instruction, to]).
ic_kind_open(request, [this, is, a, polite, request, to]).
ic_kind_word(instruction, instruction).
ic_kind_word(request, request).

% ic_task(Verb, ObjRole, GoalRole, Object, GoalTokens, GoalKind): GoalKind is
% given, missing or deictic ("over there").
ic_task(move, [the, object, to, be, moved], [the, intended, destination], O, G, K) :-
    ic_movable(O),
    ic_member(K, [given, missing, deictic]),
    ( K = given -> ic_place(Pl, _), G = [to, the, Pl]
    ; K = missing -> G = []
    ; G = [over, there] ).
ic_task(put, [the, object, to, be, put, away], [the, place, where, it, should, go], O, G, K) :-
    ic_movable(O),
    ic_member(K, [given, missing, deictic]),
    ( K = given -> ic_place(Pl, Prep), G = [Prep, the, Pl]
    ; K = missing -> G = []
    ; G = [there] ).
ic_task(send, [the, item, to, be, sent], [the, recipient], O, G, K) :-
    ic_sendable(O),
    ic_member(K, [given, missing]),
    ( K = given -> ic_few_name(N), G = [to, N] ; G = [] ).
ic_task(give, [the, item, to, be, given], [the, recipient], O, G, K) :-
    ic_giveable(O),
    ic_member(K, [given, missing]),
    ( K = given -> ic_few_name(N), G = [to, N] ; G = [] ).

% Whether the goal is required (put, give) or optional (move, send).
ic_goal_required(put).
ic_goal_required(give).

ic_ex(instructions, Ph, [], In, Rd) :-
    ic_wording(Ph, Kind, Pre, End),
    ic_task(V, ObjRole, GoalRole, O, G, K),
    ic_member(ObjForm, [named, it]),
    ( ObjForm = named -> ObjTok = [the, O] ; ObjTok = [it] ),
    ic_append_all([Pre, [V], ObjTok, G, [End]], In),
    ic_instr_reading(Kind, V, ObjForm, ObjTok, ObjRole, G, K, GoalRole, Rd).

ic_instr_reading(Kind, V, named, ObjTok, _, G, given, _, Rd) :- !,
    ic_kind_open(Kind, Open),
    ic_append_all([Open, [V], ObjTok, G, ['.']], Rd).
ic_instr_reading(Kind, V, named, ObjTok, _, _, missing, GoalRole, Rd) :- !,
    ic_kind_open(Kind, Open),
    (   ic_goal_required(V)
    ->  ic_kind_word(Kind, W),
        ic_append_all([[the, W, is, incomplete, '.'], GoalRole, [has, not, been, identified, '.']], Rd)
    ;   ic_append_all([Open, [V], ObjTok, ['.'], GoalRole, [is, not, given, '.']], Rd)
    ).
ic_instr_reading(Kind, _, named, _, _, _, deictic, GoalRole, Rd) :- !,
    ic_kind_word(Kind, W),
    ic_append_all([[the, W, is, incomplete, '.'], GoalRole, [is, indicated, only, by,
                   '\'there\'', ',', which, has, not, been, identified, '.']], Rd).
ic_instr_reading(Kind, V, it, _, ObjRole, _, K, GoalRole, Rd) :-
    ic_kind_word(Kind, W),
    (   ( K = deictic ; K = missing, ic_goal_required(V) )
    ->  ic_append_all([[the, W, is, incomplete, '.'], ObjRole, [and], GoalRole,
                       [have, not, been, identified, '.']], Rd)
    ;   ic_append_all([[the, W, is, incomplete, '.'], ObjRole, [has, not, been, identified, '.']], Rd)
    ).

% Context completes the reference, or leaves two candidates.
ic_ex(instructions, train, Ctx, In, Rd) :-
    ic_few_name(N),
    ic_movable(O),
    ic_place(Pl, _), Pl \== hall,
    Ctx = [N, left, the, O, in, the, hall, '.'],
    In = [move, it, to, the, Pl, '.'],
    Rd = [this, is, an, instruction, to, move, the, O, to, the, Pl, '.',
          '\'it\'', refers, to, the, O, that, N, left, in, the, hall, '.'].
ic_ex(instructions, train, Ctx, In, Rd) :-
    ic_movable(O1), ic_movable(O2), O1 @< O2,
    ic_place(Pl, _), Pl \== hall, Pl \== garage,
    Ctx = [the, O1, and, the, O2, are, in, the, hall, '.'],
    In = [move, it, to, the, Pl, '.'],
    Rd = [the, instruction, is, unclear, '.', '\'it\'', could, refer, to, either, the,
          O1, or, the, O2, '.'].

% ============================================================================
% 4. Who does the action: control verbs, and eager/easy.
% ============================================================================

ic_control(asked, object, [expected, to]).
ic_control(told, object, [expected, to]).
ic_control(persuaded, object, [expected, to]).
ic_control(reminded, object, [expected, to]).
ic_control(encouraged, object, [expected, to]).
ic_control(allowed, object, [permitted, to]).
ic_control(forced, object, [made, to]).
ic_control(promised, subject, [committed, to]).

ic_task_vp([close, the, window]).
ic_task_vp([call, the, plumber]).
ic_task_vp([water, the, plants]).
ic_task_vp([lock, the, door]).
ic_task_vp([book, the, tickets]).
ic_task_vp([feed, the, cat]).
ic_task_vp([leave, early]).
ic_task_vp([check, the, map]).
ic_task_vp([carry, the, bags]).

ic_ex(control, train, [], In, Rd) :-
    ic_control(V, Who, Role),
    ic_pair(X, Y),
    ic_task_vp(VP),
    ( Who = object -> D = Y ; D = X ),
    ic_append_all([[X, V, Y, to], VP, ['.']], In),
    ic_append_all([[D, is, the, one], Role, VP, ['.']], Rd).

ic_doer_adj(eager, [wants, to]).
ic_doer_adj(keen, [wants, to]).
ic_doer_adj(willing, [is, willing, to]).
ic_doer_adj(anxious, [is, anxious, to]).
ic_target_adj(easy, [it, is, easy, to]).
ic_target_adj(hard, [it, is, hard, to]).
ic_target_adj(difficult, [it, is, difficult, to]).
ic_target_adj(impossible, [it, is, impossible, to]).

ic_ex(control, train, [], In, Rd) :-
    ic_name(N),
    ic_member(V, [please, help, teach, convince, understand, reach]),
    (   ic_doer_adj(Adj, G),
        ic_append_all([[N], G, [V, others, '.']], R0),
        ic_append_all([[N, is, the, one, doing, it, '.'], R0], Rd)
    ;   ic_target_adj(Adj, G),
        ic_append_all([G, [V, N, '.']], R0),
        ic_append_all([[N, is, the, one, it, is, done, to, '.'], R0], Rd)
    ),
    In = [N, is, Adj, to, V, '.'].

% ============================================================================
% 5. Passive voice.
% ============================================================================

% ic_passive(Past, Participle, Objects, CanBeState)
ic_passive(wrote, written, [letter, poem, report, song, speech], no).
ic_passive(painted, painted, [fence, portrait, wall, door], yes).
ic_passive(built, built, [shed, wall, bridge, boat], no).
ic_passive(baked, baked, [cake, bread, pie], no).
ic_passive(repaired, repaired, [roof, clock, bicycle, fence], yes).
ic_passive(cleaned, cleaned, [kitchen, car, carpet], yes).
ic_passive(sold, sold, [house, car, painting], no).
ic_passive(broke, broken, [window, vase, chair, lock], yes).
ic_passive(stole, stolen, [bicycle, painting, car, wallet], no).
ic_passive(designed, designed, [house, garden, poster, bridge], no).
ic_passive(locked, locked, [door, gate, safe], yes).
ic_passive(signed, signed, [contract, letter, form], yes).

ic_ex(passive, train, [], In, Rd) :-
    ic_passive(Past, PP, Objs, _), ic_member(O, Objs), ic_name(N),
    In = [the, O, was, PP, by, N, '.'],
    Rd = [N, Past, the, O, '.'].
ic_ex(passive, train, [], In, Rd) :-
    ic_passive(_, PP, Objs, _), ic_member(O, Objs), ic_name(N),
    In = [the, O, has, been, PP, by, N, '.'],
    Rd = [N, has, PP, the, O, '.'].
ic_ex(passive, train, [], In, Rd) :-
    ic_passive(Past, PP, Objs, State), ic_member(O, Objs),
    In = [the, O, was, PP, '.'],
    (   State = yes
    ->  Rd = [this, could, describe, an, event, ',', in, which, someone, Past, the, O, ',',
              or, the, condition, of, the, O, at, the, time, '.',
              the, sentence, does, not, say, who, Past, it, '.']
    ;   Rd = [someone, Past, the, O, '.', the, sentence, does, not, say, who, '.']
    ).
% Held-out wording: "got" passive.
ic_ex(passive, heldout, [], In, Rd) :-
    ic_member(Past-PP-O, [stole-stolen-bicycle, broke-broken-window, sold-sold-car,
                           repaired-repaired-roof, painted-painted-fence]),
    ic_name(N),
    In = [the, O, got, PP, by, N, '.'],
    Rd = [N, Past, the, O, '.'].

% ============================================================================
% 6. Relative clauses and embedding.
% ============================================================================

ic_animal(dog). ic_animal(cat). ic_animal(fox). ic_animal(goat).
ic_animal(horse). ic_animal(rabbit). ic_animal(hen). ic_animal(goose).

ic_chase(chased). ic_chase(followed). ic_chase(frightened).
ic_chase(watched). ic_chase(ignored). ic_chase(bit).

ic_end([ran, away]). ic_end([hid]). ic_end([fell, asleep]).
ic_end([came, back]). ic_end([made, a, noise]).

ic_ex(relative_clauses, Ph, [], In, Rd) :-
    ic_animal(A1), ic_animal(A2), A1 \== A2,
    ic_chase(V), ic_end(E),
    (   Ph = train, Rel = that, Shape = subject
    ;   Ph = train, Rel = that, Shape = object
    ;   Ph = train, Rel = none, Shape = object
    ;   Ph = heldout, Rel = which, Shape = object, ( A1 == goose ; A2 == goose )
    ),
    ( Rel = none -> RelT = [] ; RelT = [Rel] ),
    (   Shape = subject
    ->  ic_append_all([[the, A1], RelT, [V, the, A2], E, ['.']], In),
        ic_append_all([[the, A1, V, the, A2, ',', and, the, A1], E, ['.']], Rd)
    ;   ic_append_all([[the, A1], RelT, [the, A2, V], E, ['.']], In),
        ic_append_all([[the, A2, V, the, A1, ',', and, the, A1], E, ['.']], Rd)
    ).

% ============================================================================
% 7. Ellipsis and comparatives.
% ============================================================================

ic_skill([swim]). ic_skill([drive]). ic_skill([cook]). ic_skill([ski]).
ic_skill([sing]). ic_skill([knit]). ic_skill([juggle]). ic_skill([play, chess]).
ic_skill([speak, 'French']). ic_skill([read, music]). ic_skill([ride, a, horse]).
ic_skill([fix, a, car]).

ic_ex(ellipsis, train, [], In, Rd) :-
    ic_pair(X, Y), ic_skill(S),
    ic_member(F, [so, neither, but, but_not]),
    (   F = so
    ->  ic_append_all([[X, can], S, [',', and, so, can, Y, '.']], In),
        ic_append_all([[both, X, and, Y, can], S, ['.']], Rd)
    ;   F = neither
    ->  ic_append_all([[X, cannot], S, [',', and, neither, can, Y, '.']], In),
        ic_append_all([[neither, X, nor, Y, can], S, ['.']], Rd)
    ;   F = but
    ->  ic_append_all([[X, can], S, [',', but, Y, cannot, '.']], In),
        ic_append_all([[X, can], S, ['.', Y, cannot], S, ['.']], Rd)
    ;   ic_append_all([[X, cannot], S, [',', but, Y, can, '.']], In),
        ic_append_all([[X, cannot], S, ['.', Y, can], S, ['.']], Rd)
    ).

ic_feeling(trusts, trust). ic_feeling(likes, like). ic_feeling(admires, admire).
ic_feeling(misses, miss). ic_feeling(believes, believe). ic_feeling(respects, respect).

ic_ex(comparatives, train, [], In, Rd) :-
    ic_pair(X, Y), ic_few_name(Z), Z \== X, Z \== Y,
    ic_feeling(V3, V),
    ic_member(F, [bare, does]),
    (   F = bare
    ->  In = [X, V3, Z, more, than, Y, '.'],
        Rd = [the, sentence, has, two, possible, interpretations, '.',
              X, may, V, Z, more, than, Y, does, ',', or, X, may, V, Z, more,
              than, X, V3, Y, '.', the, intended, meaning, is, unclear, '.']
    ;   In = [X, V3, Z, more, than, Y, does, '.'],
        Rd = [X, and, Y, both, V, Z, ',', and, X, V3, Z, more, than, Y, does, '.']
    ).

% ============================================================================
% 8. What a question asks, and what it assumes.
% ============================================================================

% ic_event(Past, Base, Object, Wh-words allowed)
ic_event(left, leave, [the, office], [when, why, how]).
ic_event(fixed, fix, [the, bike], [when, where, why, how]).
ic_event(painted, paint, [the, fence], [when, why, how]).
ic_event(called, call, [the, doctor], [when, why]).
ic_event(sold, sell, [the, car], [when, where, why]).
ic_event(cancelled, cancel, [the, meeting], [when, why]).
ic_event(bought, buy, [the, flowers], [when, where, why]).
ic_event(lost, lose, [the, keys], [when, where, how]).
ic_event(found, find, [the, keys], [when, where, how]).
ic_event(met, meet, [the, new, neighbours], [when, where]).
ic_event(planted, plant, [the, tulips], [when, where, why]).
ic_event(finished, finish, [the, report], [when, where, how]).

ic_wh_noun(when, [the, time, when]).
ic_wh_noun(where, [the, place, where]).
ic_wh_noun(why, [the, reason]).
ic_wh_noun(how, [the, way]).

ic_ex(questions, Ph, [], In, Rd) :-
    ic_few_name(N),
    ic_event(Past, Base, O, Whs),
    ic_member(W, Whs),
    ic_wh_noun(W, WN),
    ic_append_all([WN, [N, Past], O], Asked),
    ic_append_all([[it, assumes, that, N, Past], O, ['.']], Assume),
    (   Ph = train,
        ic_append_all([[W, did, N, Base], O, ['?']], In),
        ic_append_all([[the, question, asks, for], Asked, ['.'], Assume], Rd)
    ;   Ph = train,
        ic_append_all([[do, you, know, W, N, Past], O, ['?']], In),
        ic_append_all([[although, it, is, worded, as, a, 'yes-or-no', question, ',', it, asks, for],
                       Asked, ['.'], Assume], Rd)
    ;   Ph = train,
        ic_append_all([[can, you, tell, me, W, N, Past], O, ['?']], In),
        ic_append_all([[this, is, a, polite, request, for], Asked, ['.'], Assume], Rd)
    ;   Ph = heldout,
        ic_append_all([['I', wonder, W, N, Past], O, ['.']], In),
        ic_append_all([[although, it, is, a, statement, ',', it, indirectly, asks, for],
                       Asked, ['.'], Assume], Rd)
    ).
ic_ex(questions, train, [], In, Rd) :-
    ic_few_name(N),
    ic_event(Past, Base, O, _),
    ic_append_all([[did, N, Base], O, ['?']], In),
    ic_append_all([[the, question, asks, whether, N, Past], O, ['.'],
                   [it, expects, a, yes, or, a, no, '.']], Rd).
ic_ex(questions, train, [], In, Rd) :-
    ic_event(Past, _, O, _),
    ic_append_all([[who, Past], O, ['?']], In),
    ic_append_all([[the, question, asks, for, the, person, who, Past], O, ['.'],
                   [it, assumes, that, someone, Past], O, ['.']], Rd).

% ============================================================================
% 9. Requests worded as questions, and real questions about ability.
% ============================================================================

ic_passable(salt). ic_passable(pepper). ic_passable(bread). ic_passable(butter).
ic_passable(remote). ic_passable(newspaper). ic_passable(stapler). ic_passable(jug).
ic_passable(towel). ic_passable(scissors).

ic_ex(indirect_requests, Ph, [], In, Rd) :-
    ic_passable(X),
    ( ic_member(Pre, [[can, you], [could, you], [would, you]]), Ph = train
    ; Pre = [do, you, think, you, could], Ph = heldout ),
    ic_member(V, [pass, hand]),
    ic_append_all([Pre, [V, me, the, X, '?']], In),
    Rd = [this, is, a, polite, request, for, the, listener, to, V, the, X, to, you, '.',
          it, is, not, a, question, about, whether, the, listener, is, able, to, '.'].
ic_ex(indirect_requests, train, [], In, Rd) :-
    ic_skill(S),
    ic_append_all([[can, you], S, ['?']], In),
    ic_append_all([[the, question, asks, whether, the, listener, is, able, to], S, ['.']], Rd).
ic_ex(indirect_requests, train, [], In, Rd) :-
    ic_skill(S), ic_few_name(N),
    ic_append_all([[can, N], S, ['?']], In),
    ic_append_all([[the, question, asks, whether, N, is, able, to], S, ['.']], Rd).

% ============================================================================
% 10. Contradictions.
% ============================================================================

ic_city('Lisbon'). ic_city('Oslo'). ic_city('Cairo'). ic_city('Lima').
ic_city('Hanoi'). ic_city('Dublin').

ic_ex(contradictions, train, [], In, Rd) :-
    ic_few_name(N), ic_city(C1), ic_city(C2),
    In = [N, has, never, been, to, C1, '.', N, visited, C2, last, year, '.'],
    (   C1 == C2
    ->  Rd = [the, statements, contradict, each, other, '.', the, first, says, that, N,
              has, never, been, to, C1, ',', but, the, second, says, that, N, visited, it,
              last, year, '.']
    ;   Rd = [the, statements, do, not, contradict, each, other, '.', N, has, never,
              been, to, C1, ',', and, N, visited, C2, last, year, '.']
    ).
ic_ex(contradictions, train, [], In, Rd) :-
    ic_member(Kind-Parts, [window-[kitchen, bedroom, bathroom], door-[front, back, garage]]),
    ic_member(P, Parts),
    ic_member(Said, [Kind, other]),
    ( Said = Kind -> Other = Kind ; ( Kind = window -> Other = door ; Other = window ) ),
    In = [every, Kind, was, closed, '.', the, P, Other, was, open, '.'],
    (   Other == Kind
    ->  Rd = [the, statements, contradict, each, other, '.', if, every, Kind, was,
              closed, ',', the, P, Kind, could, not, have, been, open, '.']
    ;   Rd = [the, statements, do, not, contradict, each, other, '.', the, first, is,
              about, the, Kind, ',', the, second, about, a, Other, '.']
    ).
ic_ex(contradictions, train, [], In, Rd) :-
    ic_pair(X, Y),
    ic_member(R, [taller, older, faster, stronger]),
    ic_member(Order, [chain, reversed]),
    (   Order = reversed
    ->  In = [X, is, R, than, Y, ',', and, Y, is, R, than, X, '.'],
        Rd = [the, statement, contradicts, itself, '.', X, cannot, be, R, than, Y,
              while, Y, is, R, than, X, '.']
    ;   ic_few_name(Z), Z \== X, Z \== Y,
        In = [X, is, R, than, Y, ',', and, Y, is, R, than, Z, '.'],
        Rd = [the, statement, does, not, contradict, itself, '.', X, is, R, than, Y,
              ',', and, Y, is, R, than, Z, '.']
    ).
ic_ex(contradictions, train, [], In, Rd) :-
    ic_few_name(N),
    ic_member(D-Base-Past, [coffee-drinks-drank, tea-drinks-drank, meat-eats-ate, fish-eats-ate]),
    ic_member(D2-Base, [coffee-drinks, tea-drinks, meat-eats, fish-eats]),
    In = [N, never, Base, D, '.', N, Past, some, D2, this, morning, '.'],
    (   D == D2
    ->  Rd = [the, statements, contradict, each, other, ',', unless, '\'never\'', is,
              meant, loosely, '.', the, first, says, that, N, never, Base, D, ',', but,
              the, second, says, that, N, Past, some, this, morning, '.']
    ;   Rd = [the, statements, do, not, contradict, each, other, '.', N, never, Base,
              D, ',', and, N, Past, some, D2, this, morning, '.']
    ).

% ============================================================================
% 11. Scope of "all ... not", "every ... a".
% ============================================================================

ic_group(guests, [leave, early], [left, early]).
ic_group(students, [pass, the, test], [passed, the, test]).
ic_group(trains, [arrive, on, time], [arrived, on, time]).
ic_group(players, [finish, the, race], [finished, the, race]).
ic_group(tickets, [sell, out], [sold, out]).

ic_ex(scope, train, [], In, Rd) :-
    ic_group(G, Base, Past),
    ic_append_all([[all, the, G, did, not], Base, ['.']], In),
    ic_append_all([[the, sentence, has, two, possible, interpretations, '.',
                    either, none, of, the, G], Past, [',', or, not, all, of, them, did, '.',
                    the, intended, meaning, is, unclear, '.']], Rd).
ic_ex(scope, train, [], In, Rd) :-
    ic_group(G, Base, Past),
    ic_append_all([[not, all, the, G], Past, ['.']], In),
    ic_append_all([[some, of, the, G], Past, [',', but, not, all, of, them, '.',
                    the, sentence, does, not, say, how, many, '.']], Rd),
    Base = Base.
ic_ex(scope, train, [], In, Rd) :-
    ic_group(G, _, Past),
    ic_append_all([[none, of, the, G], Past, ['.']], In),
    ic_append_all([[no, member, of, the, group, of, G], Past, ['.']], Rd).

% ============================================================================
% 12. Coordination: what an adjective covers.
% ============================================================================

ic_ex(coordination, train, [], In, Rd) :-
    ic_few_name(N),
    ic_member(Adj, [young, old, tired, local, new]),
    ic_member(A-B, [doctors-nurses, teachers-students, men-women, farmers-builders,
                    singers-dancers]),
    ic_member(Shape, [shared, separate]),
    (   Shape = shared
    ->  In = [N, met, the, Adj, A, and, B, '.'],
        Rd = [the, sentence, has, two, possible, interpretations, '.', either, both, the,
              A, and, the, B, were, Adj, ',', or, only, the, A, were, '.',
              the, intended, meaning, is, unclear, '.']
    ;   In = [N, met, the, B, and, the, Adj, A, '.'],
        Rd = [N, met, two, groups, ':', the, B, ',', and, the, A, ',', who, were, Adj, '.',
              only, the, A, are, described, as, Adj, '.']
    ).
