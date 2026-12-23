% Intellectus corpus: hand-written families. Idioms, figures of speech,
% word senses, technical instructions, garden paths, time references, hints.
% Written for this corpus. A meaning given here is the ordinary sense of the
% expression in English, stated in this corpus's own words.

% ============================================================================
% 13. Idioms said of a person.
% ============================================================================

% ic_idiom(Base, Past, MeaningBase, MeaningPast, Literal) Literal is yes when
% the words can also be meant literally.
ic_idiom([spill, the, beans], [spilled, the, beans],
         [reveal, a, secret], [revealed, a, secret], yes).
ic_idiom([break, the, ice], [broke, the, ice],
         [ease, the, tension, at, the, start], [eased, the, tension, at, the, start], yes).
ic_idiom([hit, the, sack], [hit, the, sack], [go, to, bed], [went, to, bed], no).
ic_idiom([bite, the, bullet], [bit, the, bullet],
         [face, something, unpleasant, without, more, delay],
         [faced, something, unpleasant, without, more, delay], no).
ic_idiom([call, it, a, day], [called, it, a, day],
         [stop, working, for, the, day], [stopped, working, for, the, day], no).
ic_idiom([cut, corners], [cut, corners],
         [do, the, work, cheaply, or, carelessly], [did, the, work, cheaply, or, carelessly], no).
ic_idiom([let, the, cat, out, of, the, bag], [let, the, cat, out, of, the, bag],
         [reveal, a, secret, by, mistake], [revealed, a, secret, by, mistake], no).
ic_idiom([hit, the, road], [hit, the, road], [leave], [left], no).
ic_idiom([get, cold, feet], [got, cold, feet],
         [become, too, nervous, to, go, ahead], [became, too, nervous, to, go, ahead], no).
ic_idiom([face, the, music], [faced, the, music],
         [accept, the, consequences], [accepted, the, consequences], no).
ic_idiom([burn, the, midnight, oil], [burned, the, midnight, oil],
         [work, late, into, the, night], [worked, late, into, the, night], no).
ic_idiom([sit, on, the, fence], [sat, on, the, fence],
         [avoid, taking, a, side], [avoided, taking, a, side], yes).
ic_idiom([throw, in, the, towel], [threw, in, the, towel], [give, up], [gave, up], no).
ic_idiom([play, it, by, ear], [played, it, by, ear],
         [decide, what, to, do, as, things, happen], [decided, what, to, do, as, things, happened], no).
ic_idiom([go, the, extra, mile], [went, the, extra, mile],
         [make, more, effort, than, expected], [made, more, effort, than, expected], no).
ic_idiom([jump, the, gun], [jumped, the, gun], [act, too, soon], [acted, too, soon], no).
ic_idiom([miss, the, boat], [missed, the, boat],
         [miss, an, opportunity], [missed, an, opportunity], yes).
ic_idiom([steal, the, show], [stole, the, show],
         [attract, the, most, attention], [attracted, the, most, attention], no).
ic_idiom([rock, the, boat], [rocked, the, boat],
         [disturb, a, settled, situation], [disturbed, a, settled, situation], yes).
ic_idiom([bury, the, hatchet], [buried, the, hatchet],
         [make, peace, after, a, quarrel], [made, peace, after, a, quarrel], no).
ic_idiom([drop, the, ball], [dropped, the, ball],
         [make, a, careless, mistake], [made, a, careless, mistake], yes).
ic_idiom([get, the, ball, rolling], [got, the, ball, rolling],
         [start, something], [started, something], no).
ic_idiom([turn, over, a, new, leaf], [turned, over, a, new, leaf],
         [start, behaving, better], [started, behaving, better], no).
ic_idiom([hit, the, nail, on, the, head], [hit, the, nail, on, the, head],
         [describe, the, matter, exactly], [described, the, matter, exactly], yes).
ic_idiom([beat, around, the, bush], [beat, around, the, bush],
         [avoid, saying, something, directly], [avoided, saying, something, directly], no).
ic_idiom([kick, the, bucket], [kicked, the, bucket], [die], [died], yes).
ic_idiom([hit, the, books], [hit, the, books], [study, hard], [studied, hard], no).
ic_idiom([take, a, rain, check], [took, a, rain, check],
         [decline, for, now, but, offer, to, accept, later],
         [declined, for, now, but, offered, to, accept, later], no).
ic_idiom([blow, off, steam], [blew, off, steam],
         [release, built, up, anger, or, energy], [released, built, up, anger, or, energy], no).
ic_idiom([wing, it], [winged, it], [improvise], [improvised], no).
ic_idiom([sleep, on, it], [slept, on, it],
         [wait, until, the, next, day, to, decide], [waited, until, the, next, day, to, decide], no).
ic_idiom([pull, out, all, the, stops], [pulled, out, all, the, stops],
         [make, every, possible, effort], [made, every, possible, effort], no).
ic_idiom([keep, a, low, profile], [kept, a, low, profile],
         [avoid, attention], [avoided, attention], no).
ic_idiom([lend, a, hand], [lent, a, hand], [help], [helped], no).
ic_idiom([take, the, plunge], [took, the, plunge],
         [commit, to, something, risky], [committed, to, something, risky], no).

ic_idiom_quote(Words, Q) :-
    ic_render(Words, A0),
    atom_concat('\'', A0, A1), atom_concat(A1, '\'', Q).

ic_when([]).
ic_when([yesterday]).
ic_when([at, the, meeting]).
ic_when([last, week]).

ic_ex(idioms, train, [], In, Rd) :-
    ic_idiom(_, Past, _, MPast, Lit),
    ic_name(N), ic_when(W),
    ic_append_all([[N], Past, W, ['.']], In),
    ic_idiom_quote(Past, Q),
    (   Lit = yes
    ->  ic_append_all([[N, most, likely], MPast, W, ['.', Q, is, an, idiom, here, ',', though,
                       it, could, also, be, meant, literally, '.']], Rd)
    ;   ic_append_all([[N], MPast, W, ['.', Q, is, an, idiom, ';', it, is, not, meant,
                       literally, '.']], Rd)
    ).
ic_ex(idioms, train, [], In, Rd) :-
    ic_idiom(Base, _, MBase, _, _),
    ic_few_name(N),
    ic_member(Pre-RPre, [[will]-[will], [might]-[might], [wants, to]-[wants, to]]),
    ic_append_all([[N], Pre, Base, ['.']], In),
    ic_idiom_quote(Base, Q),
    ic_append_all([[N], RPre, MBase, ['.', Q, is, an, idiom, '.']], Rd).
% Held-out frame: the idiom inside a reported clause.
ic_ex(idioms, heldout, [], In, Rd) :-
    ic_idiom(_, Past, _, MPast, _),
    ic_few_name(N),
    ic_append_all([[everyone, knew, that, N], Past, ['.']], In),
    ic_idiom_quote(Past, Q),
    ic_append_all([[everyone, knew, that, N], MPast, ['.', Q, is, an, idiom, '.']], Rd).
% Literal uses: the rest of the sentence rules the idiom out.
ic_ex(idioms, train, [], In, Rd) :-
    ic_name(N),
    ic_member(In0-Rd0,
      [ [spilled, the, beans, all, over, the, kitchen, floor]-
            [spilled, some, beans, on, the, kitchen, floor, '.', the, words, are, meant, literally, here, ',', not, as, the, idiom, for, revealing, a, secret],
        [kicked, the, bucket, across, the, yard]-
            [kicked, a, bucket, across, the, yard, '.', the, words, are, meant, literally, here, ',', not, as, the, idiom, for, dying],
        [broke, the, ice, on, the, pond, with, a, stick]-
            [broke, the, frozen, surface, of, the, pond, '.', the, words, are, meant, literally, here, ',', not, as, the, idiom, for, easing, tension],
        [sat, on, the, fence, to, watch, the, horses]-
            [sat, on, a, real, fence, '.', the, words, are, meant, literally, here, ',', not, as, the, idiom, for, avoiding, a, side],
        [missed, the, boat, by, two, minutes, and, waited, for, the, next, one]-
            [arrived, too, late, for, a, real, boat, '.', the, words, are, meant, literally, here, ',', not, as, the, idiom, for, missing, an, opportunity]
      ]),
    ic_append_all([[N], In0, ['.']], In),
    ic_append_all([[N], Rd0, ['.']], Rd).

% Idioms said of a thing.
ic_thing_idiom([cost, an, arm, and, a, leg], [was, very, expensive],
               [car, trip, repair, ticket, sofa]).
ic_thing_idiom([was, a, piece, of, cake], [was, very, easy],
               [exam, test, climb, interview, job]).
ic_thing_idiom([went, down, the, drain], [was, wasted],
               [money, effort, plan, investment]).
ic_thing_idiom([was, up, in, the, air], [was, still, undecided],
               [plan, trip, date, decision, wedding]).
ic_thing_idiom([rang, a, bell], [seemed, familiar],
               [name, address, song, face]).
ic_thing_idiom([was, the, last, straw], [was, the, final, problem, that, made, the,
                situation, too, much, to, bear], [delay, complaint, noise, mistake]).
ic_thing_idiom([went, like, clockwork], [went, smoothly, and, as, planned],
               [wedding, move, launch, plan, trip]).
ic_thing_idiom([was, a, blessing, in, disguise], [turned, out, to, be, good, ',',
                although, it, first, seemed, bad], [delay, cancellation, rain, mistake]).

ic_ex(idioms, train, [], In, Rd) :-
    ic_thing_idiom(I, M, Things), ic_member(T, Things),
    ic_append_all([[the, T], I, ['.']], In),
    ic_idiom_quote(I, Q),
    ic_append_all([[the, T], M, ['.', Q, is, an, idiom, ';', it, is, not, meant,
                    literally, '.']], Rd).

% ============================================================================
% 14. Figures of speech.
% ============================================================================

ic_simile(brave, lion, very, brave).
ic_simile(busy, bee, very, busy).
ic_simile(quiet, mouse, very, quiet).
ic_simile(stubborn, mule, very, stubborn).
ic_simile(strong, ox, very, strong).
ic_simile(gentle, lamb, very, gentle).
ic_simile(proud, peacock, very, proud).
ic_simile(sly, fox, very, sly).
ic_simile(cool, cucumber, very, calm).
ic_simile(light, feather, very, light).
ic_simile(happy, lark, very, happy).
ic_simile(fit, fiddle, very, healthy).

ic_ex(figurative, train, [], In, Rd) :-
    ic_simile(Adj, Thing, Deg, Gloss), ic_name(N),
    In = [N, is, as, Adj, as, a_n, Thing, '.'],
    Rd = [N, is, Deg, Gloss, '.', this, is, a, simile, ',', not, a, literal,
          description, '.'].

ic_like(runs, [like, the, wind], [runs, very, fast]).
ic_like(sleeps, [like, a, log], [sleeps, very, deeply]).
ic_like(eats, [like, a, horse], [eats, a, great, deal]).
ic_like(works, [like, a, machine], [works, steadily, and, without, rest]).
ic_like(swims, [like, a, fish], [swims, very, well]).
ic_like(sings, [like, a, bird], [sings, beautifully]).
ic_like(drinks, [like, a, fish], [drinks, a, great, deal]).

ic_ex(figurative, train, [], In, Rd) :-
    ic_like(V, L, M), ic_name(N),
    ic_append_all([[N, V], L, ['.']], In),
    ic_append_all([[N], M, ['.', this, is, a, comparison, ',', not, a, literal, description, '.']], Rd).

% Hyperbole: an exaggeration stands for "very" or "many".
ic_hyper([has, told, me, a, million, times],
         [has, told, you, many, times], [a, million, times]).
ic_hyper([has, a, mountain, of, work],
         [has, a, great, deal, of, work], [a, mountain, of, work]).
ic_hyper([waited, forever, for, the, bus],
         [waited, a, long, time, for, the, bus], [forever]).
ic_hyper([is, so, hungry, that, they, could, eat, a, horse],
         [is, very, hungry], [could, eat, a, horse]).
ic_hyper([has, been, on, the, phone, for, ages],
         [has, been, on, the, phone, for, a, long, time], [for, ages]).
ic_hyper([carried, a, suitcase, that, weighed, a, ton],
         [carried, a, very, heavy, suitcase], [weighed, a, ton]).
ic_hyper([knows, everyone, in, the, city],
         [knows, a, great, many, people, in, the, city], [everyone]).
ic_hyper([is, dying, to, see, the, film],
         [is, very, eager, to, see, the, film], [dying]).
ic_hyper([laughed, their, head, off],
         [laughed, very, hard], [laughed, their, head, off]).

ic_ex(figurative, train, [], In, Rd) :-
    ic_hyper(I, M, Ex), ic_name(N),
    ic_append_all([[N], I, ['.']], In),
    ic_idiom_quote(Ex, Q),
    ic_append_all([[N], M, ['.', Q, is, an, exaggeration, ',', not, meant, literally, '.']], Rd).

% Metaphor: a person or place is said to be something it is not.
ic_metaphor([office, was, a, zoo], [office, was, chaotic, and, noisy]).
ic_metaphor([kitchen, was, a, battlefield], [kitchen, was, in, great, disorder]).
ic_metaphor([garden, is, a, jungle], [garden, is, overgrown]).
ic_metaphor([room, was, an, oven], [room, was, very, hot]).
ic_metaphor([desk, is, a, mountain, of, paper], [desk, is, covered, in, papers]).
ic_metaphor([plan, is, a, house, of, cards], [plan, could, easily, fail]).

ic_poss(N, P) :- atom_concat(N, '\'s', P).

ic_ex(figurative, train, [], In, Rd) :-
    ic_metaphor(I, M), ic_name(N), ic_poss(N, P),
    ic_append_all([[P], I, ['.']], In),
    ic_append_all([[P], M, ['.', this, is, a, metaphor, ',', not, a, literal, description, '.']], Rd).

ic_person_metaphor([is, a, night, owl], [stays, up, late, at, night]).
ic_person_metaphor([is, a, couch, potato], [spends, a, lot, of, time, sitting, and, watching, television]).
ic_person_metaphor([has, a, heart, of, gold], [is, very, kind]).
ic_person_metaphor([is, an, early, bird], [gets, up, early]).
ic_person_metaphor([is, a, walking, encyclopedia], [knows, a, great, deal]).
ic_person_metaphor([has, a, green, thumb], [is, good, at, growing, plants]).
ic_person_metaphor([is, a, wet, blanket], [spoils, 'other people\'s', fun]).

ic_ex(figurative, train, [], In, Rd) :-
    ic_person_metaphor(I, M), ic_name(N),
    ic_append_all([[N], I, ['.']], In),
    ic_append_all([[N], M, ['.', this, is, a, figure, of, speech, ',', not, a, literal, description, '.']], Rd).

% Sarcasm: the context decides between the literal and the opposite meaning.
ic_sarcasm([it, has, rained, all, week, '.'], [the, sun, is, out, and, it, is, warm, '.'],
           [what, lovely, weather, '!'],
           [the, weather, is, bad, ',', so, the, remark, is, probably, sarcastic, ':',
            it, most, likely, expresses, annoyance, at, the, rain, '.'],
           [the, remark, is, meant, literally, ':', the, weather, is, pleasant, '.']).
ic_sarcasm([the, train, is, late, again, '.'], [the, train, arrived, early, '.'],
           [great, ',', just, what, 'I', needed, '.'],
           [the, remark, is, probably, sarcastic, ':', it, most, likely, expresses,
            annoyance, that, the, train, is, late, '.'],
           [the, remark, is, probably, meant, literally, ':', you, are, pleased, that,
            the, train, arrived, early, '.']).
ic_sarcasm([x, dropped, the, cake, on, the, floor, '.'], [x, decorated, the, cake, beautifully, '.'],
           [nice, work, ',', x, '.'],
           [the, remark, is, probably, sarcastic, ':', it, most, likely, criticizes,
            x, for, dropping, the, cake, '.'],
           [the, remark, is, meant, literally, ':', it, praises, x, for, decorating,
            the, cake, '.']).
ic_sarcasm([x, arrived, two, hours, late, '.'], [x, arrived, an, hour, early, '.'],
           [thanks, for, being, so, punctual, ',', x, '.'],
           [the, remark, is, probably, sarcastic, ':', it, most, likely, criticizes,
            x, for, arriving, late, '.'],
           [the, remark, is, meant, literally, ':', it, thanks, x, for, arriving,
            early, '.']).
ic_sarcasm([x, forgot, the, tickets, '.'], [x, remembered, the, tickets, '.'],
           [well, done, ',', x, '.'],
           [the, remark, is, probably, sarcastic, ':', it, most, likely, criticizes,
            x, for, forgetting, the, tickets, '.'],
           [the, remark, is, meant, literally, ':', it, praises, x, for, remembering,
            the, tickets, '.']).

ic_ex(figurative, train, Ctx, In, Rd) :-
    ic_sarcasm(CS, CL, I, RS, RL), ic_name(N),
    ic_member(C-R, [CS-RS, CL-RL, []-none]),
    ic_subst(C, N, N, N, was, Ctx),
    ic_subst(I, N, N, N, was, In),
    (   R == none
    ->  ic_append_all([[without, context, ',', the, remark, could, be, sincere, or,
                        sarcastic, '.', the, intended, meaning, is, unclear, '.']], Rd)
    ;   ic_subst(R, N, N, N, was, Rd)
    ).

% ============================================================================
% 15. Words with more than one sense.
% ============================================================================

% ic_sense(Word, AmbiguousTail, SenseA, SenseB, TailA, TailB): "N went to the
% bank" is ambiguous; a tail that settles it selects one sense.
ic_sense(bank, [went, to, the, bank],
         [a, financial, institution], [the, land, beside, a, river],
         [went, to, the, bank, to, pay, in, a, cheque], [sat, on, the, bank, and, fished, in, the, river]).
ic_sense(bat, [found, a, bat, in, the, shed],
         [a, flying, animal], [a, club, used, in, sport],
         [found, a, bat, hanging, asleep, in, the, shed], [found, a, bat, and, two, balls, in, the, shed]).
ic_sense(pitch, [looked, at, the, pitch],
         [a, sports, field], [the, highness, or, lowness, of, a, sound],
         [walked, onto, the, pitch, before, the, match], [adjusted, the, pitch, of, the, note]).
ic_sense(match, [lost, the, match],
         [a, game, or, contest], [a, small, stick, for, lighting, a, fire],
         [lost, the, match, by, two, goals], [struck, the, match, to, light, the, candle]).
ic_sense(seal, [watched, the, seal],
         [a, sea, animal], [a, closure, that, keeps, something, shut],
         [watched, the, seal, swim, near, the, rocks], [checked, the, seal, on, the, jar]).
ic_sense(trunk, [opened, the, trunk],
         [a, large, storage, box], [the, storage, space, of, a, car],
         [opened, the, trunk, in, the, attic], [opened, the, trunk, of, the, car]).
ic_sense(plant, [visited, the, plant],
         [a, factory], [a, living, thing, that, grows, in, soil],
         [visited, the, plant, where, the, engines, are, made], [watered, the, plant, on, the, windowsill]).
ic_sense(spring, [loves, spring],
         [the, season, after, winter], [a, coiled, piece, of, metal],
         [loves, spring, when, the, flowers, return], [replaced, the, broken, spring, in, the, clock]).
ic_sense(crane, [photographed, the, crane],
         [a, tall, wading, bird], [a, machine, for, lifting, heavy, loads],
         [photographed, the, crane, standing, in, the, marsh], [photographed, the, crane, lifting, steel, beams]).
ic_sense(glasses, [needs, new, glasses],
         [spectacles, for, seeing], [drinking, vessels],
         [needs, new, glasses, to, read, small, print], [needs, new, glasses, for, the, wine]).
ic_sense(date, [is, worried, about, the, date],
         [a, day, on, the, calendar], [a, romantic, meeting],
         [is, worried, about, the, date, of, the, deadline], [is, worried, about, the, date, with, the, new, neighbour]).
ic_sense(file, [needs, the, file],
         [a, record, or, document], [a, tool, for, smoothing, metal, or, wood],
         [needs, the, file, with, the, contract, in, it], [needs, the, file, to, smooth, the, rough, edge]).

ic_ex(word_senses, train, [], In, Rd) :-
    ic_sense(W, Amb, A, B, TA, TB), ic_name(N),
    ic_quote(W, Q),
    (   ic_append_all([[N], Amb, ['.']], In),
        ic_append_all([[Q, has, two, possible, meanings, here, ':', either], A, [',', or], B,
                       ['.', the, sentence, does, not, make, clear, which, '.']], Rd)
    ;   ic_append_all([[N], TA, ['.']], In),
        ic_append_all([[here, ',', Q, means], A, ['.']], Rd)
    ;   ic_append_all([[N], TB, ['.']], In),
        ic_append_all([[here, ',', Q, means], B, ['.']], Rd)
    ).

% ============================================================================
% 16. Technical instructions: order and conditions.
% ============================================================================

% ic_step(Base, Ing, Participle-phrase): the object stays with the step.
ic_step([back, up, the, database], [backing, up, the, database], [the, database, has, been, backed, up]).
ic_step([run, the, migration], [running, the, migration], [the, migration, has, run]).
ic_step([restart, the, server], [restarting, the, server], [the, server, has, been, restarted]).
ic_step([update, the, configuration, file], [updating, the, configuration, file], [the, configuration, file, has, been, updated]).
ic_step([run, the, tests], [running, the, tests], [the, tests, have, run]).
ic_step([merge, the, branch], [merging, the, branch], [the, branch, has, been, merged]).
ic_step([clear, the, cache], [clearing, the, cache], [the, cache, has, been, cleared]).
ic_step([deploy, the, release], [deploying, the, release], [the, release, has, been, deployed]).
ic_step([calibrate, the, sensor], [calibrating, the, sensor], [the, sensor, has, been, calibrated]).
ic_step([sterilize, the, equipment], [sterilizing, the, equipment], [the, equipment, has, been, sterilized]).
ic_step([label, the, samples], [labelling, the, samples], [the, samples, have, been, labelled]).
ic_step([unplug, the, printer], [unplugging, the, printer], [the, printer, has, been, unplugged]).
ic_step([save, your, work], [saving, your, work], [your, work, has, been, saved]).
ic_step([close, the, valve], [closing, the, valve], [the, valve, has, been, closed]).

ic_ex(technical, Ph, [], In, Rd) :-
    ic_step(A, AIng, _), ic_step(B, _, BDone), A \== B,
    (   Ph = train,
        ic_append_all([A, [before, you], B, ['.']], In),
        ic_append_all([[this, is, an, instruction, to], A, [first, ',', and, then], B, ['.']], Rd)
    ;   Ph = train,
        ic_append_all([B, [after, you], A, ['.']], In),
        ic_append_all([[this, is, an, instruction, to], A, [first, ',', and, then], B, ['.']], Rd)
    ;   Ph = train,
        ic_append_all([[do, not], A, [until], BDone, ['.']], In),
        ic_append_all([[this, instruction, forbids], AIng, [until], BDone, ['.']], Rd)
    ;   Ph = heldout,
        ic_append_all([[first], A, [',', then], B, ['.']], In),
        ic_append_all([[this, is, an, instruction, to], A, [first, ',', and, then], B, ['.']], Rd)
    ).

% ============================================================================
% 17. Garden paths: the first reading fails, a second one works.
% ============================================================================

ic_garden([the, old, man, the, boat, '.'],
          ['\'man\'', is, a, verb, here, '.', the, sentence, means, that, old, people,
           crew, the, boat, '.']).
ic_garden([the, horse, raced, past, the, barn, fell, '.'],
          [the, sentence, means, that, the, horse, that, was, raced, past, the, barn,
           fell, '.', '\'raced\'', introduces, a, description, of, the, horse, ',', not,
           the, main, verb, '.']).
ic_garden([the, complex, houses, married, and, single, soldiers, '.'],
          ['\'complex\'', is, a, noun, and, '\'houses\'', is, a, verb, here, '.', the,
           sentence, means, that, the, complex, provides, homes, for, married, and,
           single, soldiers, '.']).
ic_garden([the, cotton, shirts, are, made, from, grows, in, warm, places, '.'],
          [the, sentence, means, that, the, cotton, that, shirts, are, made, from,
           grows, in, warm, places, '.']).
ic_garden([while, the, chef, cooked, the, soup, boiled, over, '.'],
          [the, sentence, means, that, the, soup, boiled, over, while, the, chef, was,
           cooking, '.', the, soup, is, not, what, the, chef, cooked, '.']).
ic_garden([the, man, who, hunts, ducks, out, on, weekends, '.'],
          ['\'ducks\'', is, a, verb, here, '.', the, sentence, means, that, the, man,
           who, hunts, avoids, his, duties, on, weekends, '.']).

ic_ex(garden_paths, train, [], In, Rd) :- ic_garden(In, Rd).

% ============================================================================
% 18. Time references that the words do not settle.
% ============================================================================

ic_day('Monday'). ic_day('Tuesday'). ic_day('Wednesday'). ic_day('Thursday').
ic_day('Friday'). ic_day('Saturday'). ic_day('Sunday').

ic_ex(time_references, train, [], In, Rd) :-
    ic_day(D),
    ic_member(V-What, [['let\'s', meet]-[meeting], [the, report, is, due]-[deadline],
                       [we, leave]-[departure], [the, course, starts]-[start]]),
    ic_member(Form, [next, this, on]),
    ic_append_all([V, [Form, D, '.']], In),
    (   Form = next
    ->  atom_concat('next ', D, ND), ic_quote(ND, Q),
        ic_append_all([[Q, could, mean, the, coming, D, or, the, D, of, the, following,
                        week, '.', the, sentence, does, not, make, clear, which, '.']], Rd)
    ;   Form = this
    ->  ic_append_all([[the], What, [is, on, the, D, of, this, week, '.']], Rd)
    ;   ic_append_all([[the], What, [is, most, likely, on, the, coming, D, '.']], Rd)
    ).

% ============================================================================
% 19. References with and without the context that identifies them.
% ============================================================================

ic_job(writing, [the, report], finish).
ic_job(painting, [the, fence], finish).
ic_job(reading, [the, book], finish).
ic_job(fixing, [the, car], finish).
ic_job(cleaning, [the, garage], finish).
ic_job(sorting, [the, photos], finish).

ic_ex(missing_reference, train, Ctx, In, Rd) :-
    ic_job(Ing, O, V), ic_name(N),
    ic_member(WithCtx, [yes, no]),
    In = [did, N, V, it, '?'],
    (   WithCtx = yes
    ->  ic_append_all([[N, was, Ing], O, ['.']], Ctx),
        ic_append_all([[the, question, asks, whether, N, finished], O, ['.',
                       '\'it\'', refers, to], O, ['.']], Rd)
    ;   Ctx = [],
        Rd = [the, question, asks, whether, N, finished, something, '.', '\'it\'',
              has, not, been, identified, '.']
    ).
ic_ex(missing_reference, train, [], In, Rd) :-
    ic_member(In-Rd,
      [ [did, he, finish, it, '?']-
            [the, question, asks, whether, someone, referred, to, as, '\'he\'', finished,
             something, '.', neither, the, person, nor, the, task, has, been, identified, '.'],
        [did, she, finish, it, '?']-
            [the, question, asks, whether, someone, referred, to, as, '\'she\'', finished,
             something, '.', neither, the, person, nor, the, task, has, been, identified, '.'],
        [is, it, ready, yet, '?']-
            [the, question, asks, whether, something, is, ready, '.', what, '\'it\'',
             refers, to, has, not, been, identified, '.'],
        [put, that, over, there, '.']-
            [the, instruction, is, incomplete, '.', the, object, and, the, destination,
             have, not, been, identified, '.'],
        [give, it, to, them, '.']-
            [the, instruction, is, incomplete, '.', the, item, and, the, recipients,
             have, not, been, identified, '.'],
        [do, it, again, '.']-
            [the, instruction, is, incomplete, '.', the, action, to, be, repeated, has,
             not, been, identified, '.'],
        [tell, him, what, happened, '.']-
            [the, instruction, is, incomplete, '.', the, person, referred, to, as,
             '\'him\'', and, the, event, have, not, been, identified, '.']
      ]).

% ============================================================================
% 20. Hints and beliefs: what is meant beyond what is said.
% ============================================================================

ic_ex(intent, train, [], In, Rd) :-
    ic_member(In-Rd,
      [ ['it\'s', cold, in, here, '.']-
            [this, states, that, the, room, is, cold, '.', it, may, also, be, an,
             indirect, request, to, make, the, room, warmer, ',', but, the, sentence,
             alone, does, not, settle, that, '.'],
        [the, bin, is, full, '.']-
            [this, states, that, the, bin, is, full, '.', it, may, also, be, an,
             indirect, request, to, empty, it, ',', but, the, sentence, alone, does,
             not, settle, that, '.'],
        ['I\'m', thirsty, '.']-
            [this, states, that, you, are, thirsty, '.', it, may, also, be, an, indirect,
             request, for, a, drink, ',', but, the, sentence, alone, does, not, settle,
             that, '.'],
        [the, door, is, open, '.']-
            [this, states, that, the, door, is, open, '.', it, may, also, be, an,
             indirect, request, to, close, it, ',', but, the, sentence, alone, does,
             not, settle, that, '.'],
        [we, are, out, of, milk, '.']-
            [this, states, that, there, is, no, milk, left, '.', it, may, also, be, an,
             indirect, request, to, buy, more, ',', but, the, sentence, alone, does,
             not, settle, that, '.'],
        [it, is, getting, late, '.']-
            [this, states, that, it, is, getting, late, '.', it, may, also, suggest,
             leaving, or, ending, an, activity, ',', but, the, sentence, alone, does,
             not, settle, that, '.']
      ]).
ic_ex(intent, train, [], In, Rd) :-
    ic_name(N),
    ic_member(P-PNeg, [[is, coming]-[is, not, coming], [is, ready]-[is, not, ready],
                       [is, at, home]-[is, not, at, home], [will, win]-[will, not, win],
                       [knows, the, answer]-[does, not, know, the, answer],
                       [likes, the, plan]-[does, not, like, the, plan]]),
    ic_member(F, [dont_think, doubt, sure]),
    (   F = dont_think
    ->  ic_append_all([['I', do, not, think, N], P, ['.']], In),
        ic_append_all([[you, believe, that, N], PNeg, ['.']], Rd)
    ;   F = doubt
    ->  ic_append_all([['I', doubt, that, N], P, ['.']], In),
        ic_append_all([[you, think, that, N, probably], PNeg, ['.']], Rd)
    ;   ic_append_all([['I', am, sure, that, N], P, ['.']], In),
        ic_append_all([[you, are, confident, that, N], P, ['.']], Rd)
    ).
