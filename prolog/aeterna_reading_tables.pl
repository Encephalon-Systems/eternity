% Aeterna's reading tables: idioms, figures of speech, words with two senses,
% control verbs and pronoun reference. aeterna_readings.pl reads with them.
%
% They began as the tables of Intellectus's corpus (intellectus/corpus,
% authored.pl and families.pl), which generated these five families for the
% model to learn; on 2026-12-28 the owner moved the five out of the model and
% into rules. The corpus keeps its own copies, which built the training rows;
% this file is where the tables grow from now on. A meaning given here is the
% ordinary sense of the expression in English, in this file's own words.
% Portable ISO Prolog.

% rd_idiom(Base, Past, MeaningBase, MeaningPast, Literal): Literal is yes
% when the words can also be meant literally.
rd_idiom([spill, the, beans], [spilled, the, beans],
         [reveal, a, secret], [revealed, a, secret], yes).
rd_idiom([break, the, ice], [broke, the, ice],
         [ease, the, tension, at, the, start], [eased, the, tension, at, the, start], yes).
rd_idiom([hit, the, sack], [hit, the, sack], [go, to, bed], [went, to, bed], no).
rd_idiom([bite, the, bullet], [bit, the, bullet],
         [face, something, unpleasant, without, more, delay],
         [faced, something, unpleasant, without, more, delay], no).
rd_idiom([call, it, a, day], [called, it, a, day],
         [stop, working, for, the, day], [stopped, working, for, the, day], no).
rd_idiom([cut, corners], [cut, corners],
         [do, the, work, cheaply, or, carelessly], [did, the, work, cheaply, or, carelessly], no).
rd_idiom([let, the, cat, out, of, the, bag], [let, the, cat, out, of, the, bag],
         [reveal, a, secret, by, mistake], [revealed, a, secret, by, mistake], no).
rd_idiom([hit, the, road], [hit, the, road], [leave], [left], no).
rd_idiom([get, cold, feet], [got, cold, feet],
         [become, too, nervous, to, go, ahead], [became, too, nervous, to, go, ahead], no).
rd_idiom([face, the, music], [faced, the, music],
         [accept, the, consequences], [accepted, the, consequences], no).
rd_idiom([burn, the, midnight, oil], [burned, the, midnight, oil],
         [work, late, into, the, night], [worked, late, into, the, night], no).
rd_idiom([sit, on, the, fence], [sat, on, the, fence],
         [avoid, taking, a, side], [avoided, taking, a, side], yes).
rd_idiom([throw, in, the, towel], [threw, in, the, towel], [give, up], [gave, up], no).
rd_idiom([play, it, by, ear], [played, it, by, ear],
         [decide, what, to, do, as, things, happen], [decided, what, to, do, as, things, happened], no).
rd_idiom([go, the, extra, mile], [went, the, extra, mile],
         [make, more, effort, than, expected], [made, more, effort, than, expected], no).
rd_idiom([jump, the, gun], [jumped, the, gun], [act, too, soon], [acted, too, soon], no).
rd_idiom([miss, the, boat], [missed, the, boat],
         [miss, an, opportunity], [missed, an, opportunity], yes).
rd_idiom([steal, the, show], [stole, the, show],
         [attract, the, most, attention], [attracted, the, most, attention], no).
rd_idiom([rock, the, boat], [rocked, the, boat],
         [disturb, a, settled, situation], [disturbed, a, settled, situation], yes).
rd_idiom([bury, the, hatchet], [buried, the, hatchet],
         [make, peace, after, a, quarrel], [made, peace, after, a, quarrel], no).
rd_idiom([drop, the, ball], [dropped, the, ball],
         [make, a, careless, mistake], [made, a, careless, mistake], yes).
rd_idiom([get, the, ball, rolling], [got, the, ball, rolling],
         [start, something], [started, something], no).
rd_idiom([turn, over, a, new, leaf], [turned, over, a, new, leaf],
         [start, behaving, better], [started, behaving, better], no).
rd_idiom([hit, the, nail, on, the, head], [hit, the, nail, on, the, head],
         [describe, the, matter, exactly], [described, the, matter, exactly], yes).
rd_idiom([beat, around, the, bush], [beat, around, the, bush],
         [avoid, saying, something, directly], [avoided, saying, something, directly], no).
rd_idiom([kick, the, bucket], [kicked, the, bucket], [die], [died], yes).
rd_idiom([hit, the, books], [hit, the, books], [study, hard], [studied, hard], no).
rd_idiom([take, a, rain, check], [took, a, rain, check],
         [decline, for, now, but, offer, to, accept, later],
         [declined, for, now, but, offered, to, accept, later], no).
rd_idiom([blow, off, steam], [blew, off, steam],
         [release, built, up, anger, or, energy], [released, built, up, anger, or, energy], no).
rd_idiom([wing, it], [winged, it], [improvise], [improvised], no).
rd_idiom([sleep, on, it], [slept, on, it],
         [wait, until, the, next, day, to, decide], [waited, until, the, next, day, to, decide], no).
rd_idiom([pull, out, all, the, stops], [pulled, out, all, the, stops],
         [make, every, possible, effort], [made, every, possible, effort], no).
rd_idiom([keep, a, low, profile], [kept, a, low, profile],
         [avoid, attention], [avoided, attention], no).
rd_idiom([lend, a, hand], [lent, a, hand], [help], [helped], no).
rd_idiom([take, the, plunge], [took, the, plunge],
         [commit, to, something, risky], [committed, to, something, risky], no).

% rd_thing_idiom(Idiom, Meaning, Things): idioms said of a thing, in the
% past; rd_present/2 gives their present.
rd_thing_idiom([cost, an, arm, and, a, leg], [was, very, expensive],
               [car, trip, repair, ticket, sofa]).
rd_thing_idiom([was, a, piece, of, cake], [was, very, easy],
               [exam, test, climb, interview, job]).
rd_thing_idiom([went, down, the, drain], [was, wasted],
               [money, effort, plan, investment]).
rd_thing_idiom([was, up, in, the, air], [was, still, undecided],
               [plan, trip, date, decision, wedding]).
rd_thing_idiom([rang, a, bell], [seemed, familiar],
               [name, address, song, face]).
rd_thing_idiom([was, the, last, straw], [was, the, final, problem, that, made, the,
                situation, too, much, to, bear], [delay, complaint, noise, mistake]).
rd_thing_idiom([went, like, clockwork], [went, smoothly, and, as, planned],
               [wedding, move, launch, plan, trip]).
rd_thing_idiom([went, down, like, a, lead, balloon], [was, received, very, badly],
               [joke, plan, speech, idea, announcement]).
rd_thing_idiom([was, a, blessing, in, disguise], [turned, out, to, be, good, ',',
                although, it, first, seemed, bad], [delay, cancellation, rain, mistake]).

% rd_simile(Adjective, Thing, Degree, Gloss): "as brave as a lion".
rd_simile(brave, lion, very, brave).
rd_simile(busy, bee, very, busy).
rd_simile(quiet, mouse, very, quiet).
rd_simile(stubborn, mule, very, stubborn).
rd_simile(strong, ox, very, strong).
rd_simile(gentle, lamb, very, gentle).
rd_simile(proud, peacock, very, proud).
rd_simile(sly, fox, very, sly).
rd_simile(cool, cucumber, very, calm).
rd_simile(light, feather, very, light).
rd_simile(happy, lark, very, happy).
rd_simile(fit, fiddle, very, healthy).

% rd_like(Verb, Comparison, Meaning): the verb (3rd singular) and what it
% means with the comparison: "runs like the wind" is "runs very fast".
rd_like(runs, [like, the, wind], [runs, very, fast]).
rd_like(sleeps, [like, a, log], [sleeps, very, deeply]).
rd_like(eats, [like, a, horse], [eats, a, great, deal]).
rd_like(works, [like, a, machine], [works, steadily, and, without, rest]).
rd_like(swims, [like, a, fish], [swims, very, well]).
rd_like(sings, [like, a, bird], [sings, beautifully]).
rd_like(drinks, [like, a, fish], [drinks, a, great, deal]).

% rd_hyper(Words, Meaning, Exaggeration).
rd_hyper([has, told, me, a, million, times],
         [has, told, you, many, times], [a, million, times]).
rd_hyper([has, a, mountain, of, work],
         [has, a, great, deal, of, work], [a, mountain, of, work]).
rd_hyper([waited, forever, for, the, bus],
         [waited, a, long, time, for, the, bus], [forever]).
rd_hyper([is, so, hungry, that, they, could, eat, a, horse],
         [is, very, hungry], [could, eat, a, horse]).
rd_hyper([has, been, on, the, phone, for, ages],
         [has, been, on, the, phone, for, a, long, time], [for, ages]).
rd_hyper([carried, a, suitcase, that, weighed, a, ton],
         [carried, a, very, heavy, suitcase], [weighed, a, ton]).
rd_hyper([knows, everyone, in, the, city],
         [knows, a, great, many, people, in, the, city], [everyone]).
rd_hyper([is, dying, to, see, the, film],
         [is, very, eager, to, see, the, film], [dying]).
rd_hyper([laughed, their, head, off],
         [laughed, very, hard], [laughed, their, head, off]).

% Exaggerations that mean the same wherever they stand; after the corpus's
% own, which keep more of the sentence.
rd_hyper([a, million, times], [many, times], [a, million, times]).
rd_hyper([weighed, a, ton], [was, very, heavy], [weighed, a, ton]).
rd_hyper([weighs, a, ton], [is, very, heavy], [weighs, a, ton]).

% rd_metaphor(Words, Meaning): a place or thing said to be what it is not.
rd_metaphor([office, was, a, zoo], [office, was, chaotic, and, noisy]).
rd_metaphor([kitchen, was, a, battlefield], [kitchen, was, in, great, disorder]).
rd_metaphor([garden, is, a, jungle], [garden, is, overgrown]).
rd_metaphor([room, was, an, oven], [room, was, very, hot]).
rd_metaphor([desk, is, a, mountain, of, paper], [desk, is, covered, in, papers]).
rd_metaphor([plan, is, a, house, of, cards], [plan, could, easily, fail]).

% rd_person_metaphor(Words, Meaning): said of a person, in the present.
rd_person_metaphor([is, a, night, owl], [stays, up, late, at, night]).
rd_person_metaphor([is, a, couch, potato], [spends, a, lot, of, time, sitting, and, watching, television]).
rd_person_metaphor([has, a, heart, of, gold], [is, very, kind]).
rd_person_metaphor([is, an, early, bird], [gets, up, early]).
rd_person_metaphor([is, a, walking, encyclopedia], [knows, a, great, deal]).
rd_person_metaphor([has, a, green, thumb], [is, good, at, growing, plants]).
rd_person_metaphor([is, a, wet, blanket], [spoils, 'other people\'s', fun]).

% rd_sarcasm(BadContext, GoodContext, Remark, BadReading, GoodReading): x is
% a person's name.
rd_sarcasm([it, has, rained, all, week, '.'], [the, sun, is, out, and, it, is, warm, '.'],
           [what, lovely, weather, '!'],
           [the, weather, is, bad, ',', so, the, remark, is, probably, sarcastic, ':',
            it, most, likely, expresses, annoyance, at, the, rain, '.'],
           [the, remark, is, meant, literally, ':', the, weather, is, pleasant, '.']).
rd_sarcasm([the, train, is, late, again, '.'], [the, train, arrived, early, '.'],
           [great, ',', just, what, 'I', needed, '.'],
           [the, remark, is, probably, sarcastic, ':', it, most, likely, expresses,
            annoyance, that, the, train, is, late, '.'],
           [the, remark, is, probably, meant, literally, ':', you, are, pleased, that,
            the, train, arrived, early, '.']).
rd_sarcasm([x, dropped, the, cake, on, the, floor, '.'], [x, decorated, the, cake, beautifully, '.'],
           [nice, work, ',', x, '.'],
           [the, remark, is, probably, sarcastic, ':', it, most, likely, criticizes,
            x, for, dropping, the, cake, '.'],
           [the, remark, is, meant, literally, ':', it, praises, x, for, decorating,
            the, cake, '.']).
rd_sarcasm([x, arrived, two, hours, late, '.'], [x, arrived, an, hour, early, '.'],
           [thanks, for, being, so, punctual, ',', x, '.'],
           [the, remark, is, probably, sarcastic, ':', it, most, likely, criticizes,
            x, for, arriving, late, '.'],
           [the, remark, is, meant, literally, ':', it, thanks, x, for, arriving,
            early, '.']).
rd_sarcasm([x, forgot, the, tickets, '.'], [x, remembered, the, tickets, '.'],
           [well, done, ',', x, '.'],
           [the, remark, is, probably, sarcastic, ':', it, most, likely, criticizes,
            x, for, forgetting, the, tickets, '.'],
           [the, remark, is, meant, literally, ':', it, praises, x, for, remembering,
            the, tickets, '.']).

% rd_sense(Word, AmbiguousTail, SenseA, SenseB, TailA, TailB).
rd_sense(bank, [went, to, the, bank],
         [a, financial, institution], [the, land, beside, a, river],
         [went, to, the, bank, to, pay, in, a, cheque], [sat, on, the, bank, and, fished, in, the, river]).
rd_sense(bat, [found, a, bat, in, the, shed],
         [a, flying, animal], [a, club, used, in, sport],
         [found, a, bat, hanging, asleep, in, the, shed], [found, a, bat, and, two, balls, in, the, shed]).
rd_sense(pitch, [looked, at, the, pitch],
         [a, sports, field], [the, highness, or, lowness, of, a, sound],
         [walked, onto, the, pitch, before, the, match], [adjusted, the, pitch, of, the, note]).
rd_sense(match, [lost, the, match],
         [a, game, or, contest], [a, small, stick, for, lighting, a, fire],
         [lost, the, match, by, two, goals], [struck, the, match, to, light, the, candle]).
rd_sense(seal, [watched, the, seal],
         [a, sea, animal], [a, closure, that, keeps, something, shut],
         [watched, the, seal, swim, near, the, rocks], [checked, the, seal, on, the, jar]).
rd_sense(trunk, [opened, the, trunk],
         [a, large, storage, box], [the, storage, space, of, a, car],
         [opened, the, trunk, in, the, attic], [opened, the, trunk, of, the, car]).
rd_sense(plant, [visited, the, plant],
         [a, factory], [a, living, thing, that, grows, in, soil],
         [visited, the, plant, where, the, engines, are, made], [watered, the, plant, on, the, windowsill]).
rd_sense(spring, [loves, spring],
         [the, season, after, winter], [a, coiled, piece, of, metal],
         [loves, spring, when, the, flowers, return], [replaced, the, broken, spring, in, the, clock]).
rd_sense(crane, [photographed, the, crane],
         [a, tall, wading, bird], [a, machine, for, lifting, heavy, loads],
         [photographed, the, crane, standing, in, the, marsh], [photographed, the, crane, lifting, steel, beams]).
rd_sense(glasses, [needs, new, glasses],
         [spectacles, for, seeing], [drinking, vessels],
         [needs, new, glasses, to, read, small, print], [needs, new, glasses, for, the, wine]).
rd_sense(date, [is, worried, about, the, date],
         [a, day, on, the, calendar], [a, romantic, meeting],
         [is, worried, about, the, date, of, the, deadline], [is, worried, about, the, date, with, the, new, neighbour]).
rd_sense(file, [needs, the, file],
         [a, record, or, document], [a, tool, for, smoothing, metal, or, wood],
         [needs, the, file, with, the, contract, in, it], [needs, the, file, to, smooth, the, rough, edge]).

% rd_doer_adj(Adjective, Wording) and rd_target_adj(Adjective, Wording):
% "eager to please" (the subject pleases) and "easy to please" (the subject
% is pleased).
rd_doer_adj(eager, [wants, to]).
rd_doer_adj(keen, [wants, to]).
rd_doer_adj(willing, [is, willing, to]).
rd_doer_adj(anxious, [is, anxious, to]).
rd_target_adj(easy, [it, is, easy, to]).
rd_target_adj(hard, [it, is, hard, to]).
rd_target_adj(difficult, [it, is, difficult, to]).
rd_target_adj(impossible, [it, is, impossible, to]).

% rd_ref(Head, Clause, Answer): Head mentions x and y; Clause contains p (the
% pronoun) and be (its past of "be"); the pronoun refers to x, y, likely(x),
% likely(y) or either.
rd_ref([x, thanked, y, because], [p, had, been, so, helpful], y).
rd_ref([x, apologized, to, y, because], [p, had, been, rude], x).
rd_ref([x, called, y, because], [p, needed, advice], x).
rd_ref([x, called, y, because], [p, be, an, expert, on, gardening], y).
rd_ref([x, asked, y, for, directions, because], [p, be, lost], x).
rd_ref([x, asked, y, for, directions, because], [p, knew, the, city, well], y).
rd_ref([x, waited, for, y, because], [p, be, late], y).
rd_ref([x, beat, y, at, chess, because], [p, played, carefully], x).
rd_ref([x, beat, y, at, chess, because], [p, made, a, careless, mistake], y).
rd_ref([x, congratulated, y, because], [p, had, won, the, race], y).
rd_ref([x, comforted, y, because], [p, be, upset], y).
rd_ref([x, envied, y, because], [p, owned, a, boat], y).
rd_ref([x, phoned, y, ',', but], [p, did, not, answer], y).
rd_ref([x, lent, y, an, umbrella, because], [p, had, forgotten, to, bring, one], y).
rd_ref([x, could, not, hear, y, because], [p, spoke, too, quietly], y).
rd_ref([x, gave, y, a, lift, because], [p, had, missed, the, bus], y).
rd_ref([x, followed, y, because], [p, knew, the, way], y).
rd_ref([x, followed, y, because], [p, did, not, know, the, way], x).
rd_ref([x, paid, y, because], [p, had, repaired, the, roof], y).
rd_ref([x, hired, y, because], [p, be, good, at, the, job], y).
rd_ref([x, hired, y, because], [p, needed, help, with, the, shop], x).
rd_ref([x, visited, y, in, hospital, because], [p, be, ill], y).
rd_ref([x, visited, y, in, hospital, because], [p, be, worried], x).
rd_ref([x, told, y, a, joke, ',', and], [p, laughed, loudly], likely(y)).
rd_ref([x, shouted, at, y, ',', and], [p, started, to, cry], likely(y)).
rd_ref([x, met, y, after], [p, finished, work], either).
rd_ref([x, told, y, that], [p, had, won, the, prize], either).
rd_ref([x, visited, y, while], [p, be, in, 'Lisbon'], either).
rd_ref([x, wrote, to, y, after], [p, moved, to, a, new, town], either).
rd_ref([x, argued, with, y, until], [p, left], either).
rd_ref([x, saw, y, just, before], [p, fell], either).

% ----------------------------------------------------------------------------
% Written for the rules (2026-12-28), beyond what the corpus had.
% ----------------------------------------------------------------------------

% rd_literal_use(Past, Continuation, Reading): the rest of the sentence rules
% the idiom out (the corpus's own five).
rd_literal_use([spilled, the, beans], [all, over, the, kitchen, floor],
    [spilled, some, beans, on, the, kitchen, floor, '.', the, words, are, meant, literally, here, ',', not, as, the, idiom, for, revealing, a, secret]).
rd_literal_use([kicked, the, bucket], [across, the, yard],
    [kicked, a, bucket, across, the, yard, '.', the, words, are, meant, literally, here, ',', not, as, the, idiom, for, dying]).
rd_literal_use([broke, the, ice], [on, the, pond, with, a, stick],
    [broke, the, frozen, surface, of, the, pond, '.', the, words, are, meant, literally, here, ',', not, as, the, idiom, for, easing, tension]).
rd_literal_use([sat, on, the, fence], [to, watch, the, horses],
    [sat, on, a, real, fence, '.', the, words, are, meant, literally, here, ',', not, as, the, idiom, for, avoiding, a, side]).
rd_literal_use([missed, the, boat], [by, two, minutes, and, waited, for, the, next, one],
    [arrived, too, late, for, a, real, boat, '.', the, words, are, meant, literally, here, ',', not, as, the, idiom, for, missing, an, opportunity]).

% rd_literal_cue(IdiomBase, Word): an idiom that can be literal, followed by
% Word, is meant literally ("spilled the beans on the floor").
rd_literal_cue([spill, the, beans], W) :- rd_member(W, [all, on, onto, over, across, everywhere]).
rd_literal_cue([kick, the, bucket], W) :- rd_member(W, [across, over, into, down, away, along]).
rd_literal_cue([break, the, ice], W) :- rd_member(W, [on, of]).
rd_literal_cue([sit, on, the, fence], W) :- rd_member(W, [to, and, by, behind, beside, near]).
rd_literal_cue([miss, the, boat], W) :- rd_member(W, [by, to, that]).

% rd_present(Past, Present): for the idioms said of a thing.
rd_present(cost, costs). rd_present(was, is). rd_present(went, goes).
rd_present(rang, rings). rd_present(seemed, seems). rd_present(turned, turns).

% rd_irregular(Base, Past, Participle).
rd_irregular(be, was, been).        rd_irregular(have, had, had).
rd_irregular(do, did, done).        rd_irregular(go, went, gone).
rd_irregular(break, broke, broken). rd_irregular(bite, bit, bitten).
rd_irregular(hit, hit, hit).        rd_irregular(cut, cut, cut).
rd_irregular(let, let, let).        rd_irregular(get, got, got).
rd_irregular(sit, sat, sat).        rd_irregular(throw, threw, thrown).
rd_irregular(steal, stole, stolen). rd_irregular(beat, beat, beaten).
rd_irregular(take, took, taken).    rd_irregular(blow, blew, blown).
rd_irregular(sleep, slept, slept).  rd_irregular(keep, kept, kept).
rd_irregular(lend, lent, lent).     rd_irregular(make, made, made).
rd_irregular(leave, left, left).    rd_irregular(give, gave, given).
rd_irregular(become, became, become). rd_irregular(come, came, come).
rd_irregular(tell, told, told).     rd_irregular(say, said, said).
rd_irregular(know, knew, known).    rd_irregular(find, found, found).
rd_irregular(run, ran, run).        rd_irregular(eat, ate, eaten).
rd_irregular(drink, drank, drunk).  rd_irregular(swim, swam, swum).
rd_irregular(sing, sang, sung).     rd_irregular(win, won, won).
rd_irregular(lose, lost, lost).     rd_irregular(see, saw, seen).
rd_irregular(put, put, put).        rd_irregular(set, set, set).
rd_irregular(feel, felt, felt).     rd_irregular(think, thought, thought).
rd_irregular(spend, spent, spent).  rd_irregular(bring, brought, brought).
rd_irregular(buy, bought, bought).  rd_irregular(teach, taught, taught).
rd_irregular(forbid, forbade, forbidden). rd_irregular(bid, bid, bid).
rd_irregular(read, read, read).     rd_irregular(meet, met, met).

% Two-syllable verbs that double their last letter (commit, committed).
rd_doubles(commit). rd_doubles(forbid). rd_doubles(permit). rd_doubles(compel).
rd_doubles(admit). rd_doubles(regret). rd_doubles(prefer).

% rd_control_verb(Base, Who, Role): "X asked Y to go": Y is expected to go;
% "X promised Y to go": X is committed to it.
rd_control_verb(ask, object, [expected, to]).
rd_control_verb(tell, object, [expected, to]).
rd_control_verb(persuade, object, [expected, to]).
rd_control_verb(remind, object, [expected, to]).
rd_control_verb(encourage, object, [expected, to]).
rd_control_verb(convince, object, [expected, to]).
rd_control_verb(urge, object, [expected, to]).
rd_control_verb(beg, object, [expected, to]).
rd_control_verb(order, object, [expected, to]).
rd_control_verb(advise, object, [expected, to]).
rd_control_verb(invite, object, [expected, to]).
rd_control_verb(instruct, object, [expected, to]).
rd_control_verb(warn, object, [expected, to]).
rd_control_verb(allow, object, [permitted, to]).
rd_control_verb(permit, object, [permitted, to]).
rd_control_verb(force, object, [made, to]).
rd_control_verb(compel, object, [made, to]).
rd_control_verb(promise, subject, [committed, to]).
rd_control_verb(vow, subject, [committed, to]).
rd_control_verb(pledge, subject, [committed, to]).

% rd_sense_cue(Word, Sense, Cue): a word in the sentence that settles which
% sense is meant (a is rd_sense's SenseA, b its SenseB).
rd_sense_cue(bank, a, C) :- rd_member(C, [pay, cheque, check, money, account, cash, loan, deposit, withdraw, savings, mortgage]).
rd_sense_cue(bank, b, C) :- rd_member(C, [river, fished, fishing, stream, muddy, grassy, canal, swam, flooded]).
rd_sense_cue(bat, a, C) :- rd_member(C, [hanging, asleep, wings, flew, flying, cave, roost]).
rd_sense_cue(bat, b, C) :- rd_member(C, [balls, ball, cricket, baseball, swung, swing, wooden]).
rd_sense_cue(pitch, a, C) :- rd_member(C, [onto, players, football, rugby, grass, muddy, referee]).
rd_sense_cue(pitch, b, C) :- rd_member(C, [note, notes, sing, singing, voice, tune, song, piano]).
rd_sense_cue(match, a, C) :- rd_member(C, [goals, goal, points, team, score, referee, final, tournament, cancelled, postponed]).
rd_sense_cue(match, b, C) :- rd_member(C, [struck, strike, light, lit, candle, fire, matchbox]).
rd_sense_cue(seal, a, C) :- rd_member(C, [swim, swam, swimming, rocks, sea, beach, fish, pup, ocean]).
rd_sense_cue(seal, b, C) :- rd_member(C, [jar, bottle, envelope, lid, airtight, broken, leaking]).
rd_sense_cue(trunk, a, C) :- rd_member(C, [attic, clothes, packed, blankets, wooden, old]).
rd_sense_cue(trunk, b, C) :- rd_member(C, [car, boot, luggage, spare]).
rd_sense_cue(plant, a, C) :- rd_member(C, [engines, made, workers, factory, power, assembly, built, shift]).
rd_sense_cue(plant, b, C) :- rd_member(C, [watered, water, windowsill, leaves, pot, grow, flowers, soil, garden]).
rd_sense_cue(spring, a, C) :- rd_member(C, [flowers, return, winter, summer, warm, blossom, season, lambs]).
rd_sense_cue(spring, b, C) :- rd_member(C, [broken, clock, mattress, coiled, replaced, metal, watch, pen]).
rd_sense_cue(crane, a, C) :- rd_member(C, [standing, marsh, wings, flew, nest, lake, wading, bird]).
rd_sense_cue(crane, b, C) :- rd_member(C, [lifting, lifted, steel, beams, construction, site, operator, loads]).
rd_sense_cue(glasses, a, C) :- rd_member(C, [read, reading, print, see, eyes, optician, eyesight]).
rd_sense_cue(glasses, b, C) :- rd_member(C, [wine, water, juice, drink, drinks, champagne, party]).
rd_sense_cue(date, a, C) :- rd_member(C, [deadline, calendar, birthday, wedding, exam, appointment]).
rd_sense_cue(date, b, C) :- rd_member(C, [neighbour, neighbor, dinner, romantic, restaurant, girlfriend, boyfriend]).
rd_sense_cue(file, a, C) :- rd_member(C, [contract, document, documents, papers, folder, records, computer, saved]).
rd_sense_cue(file, b, C) :- rd_member(C, [smooth, rough, edge, edges, metal, wood, nails, sharpen]).

% Things, not people: the adjective decides what "it" is. rd_size(Adj, Who):
% "The A did not fit in the B because it was too Adj"; first is A.
rd_size(Adj, first) :- rd_member(Adj, [big, large, wide, tall, long, bulky, heavy, thick, fat]).
rd_size(Adj, second) :- rd_member(Adj, [small, narrow, tiny, short, low, tight, full, shallow]).
% "The A broke the B because it was so Adj".
rd_breaks(Adj, first) :- rd_member(Adj, [heavy, hard, strong, fast, solid, sharp]).
rd_breaks(Adj, second) :- rd_member(Adj, [fragile, thin, delicate, weak, brittle, old, cheap]).
% "N could not lift the T because it was too Adj" / "because she was too Adj".
rd_lifts(Adj, thing) :- rd_member(Adj, [heavy, big, large, bulky, awkward]).
rd_lifts(Adj, person) :- rd_member(Adj, [tired, weak, ill, sick, small, young, old, sore]).
rd_lift_verb(V) :- rd_member(V, [lift, carry, move, push, shift, raise]).

rd_member(X, [X|_]).
rd_member(X, [_|T]) :- rd_member(X, T).
