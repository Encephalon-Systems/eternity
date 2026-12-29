% Cases for aeterna_think.pl: what thinking looks up, reads and answers.
% Each expect(Goal, Result): Goal is called with one more argument.

% Every word looked up once, in its base form.
expect(ath_name(whales), some(whale)).
expect(ath_name(saw), some(see)).
expect(ath_name(moved), some(move)).
expect(ath_name(breathes), some(breathe)).
% Facts read from a definition: kinds and qualities, not "a kind"
% ("It is a kind of cetacean") and not a vague word ("a particular place").
expect(ath_isa_of(whale), some(mammal)).
expect(ath_place_of(whale), some(sea)).
expect(ath_has_fact(fact(whale, isa, kind, whale)), none).
expect(ath_has_fact(fact(place, quality, particular, place)), none).
expect(ath_has_fact(fact(mammal, quality, warm, mammal)), none).
% A verb's broader verb is not a kind of thing.
expect(ath_entry_reads(see, fact(see, isa, perceive, see)), none).
% Answers: Yes earned by a chain; where, as "probably"; never No.
expect(aeterna_think_reply('Is an abalone a mollusk?'), some('Yes. An abalone is a mollusk.')).
expect(aeterna_think_reply('Is an abalone an animal?'), some('Yes. An abalone is a mollusk, and a mollusk is an animal.')).
expect(aeterna_think_reply('Where does the whale live?'), some('Probably in the sea. A whale is marine, and marine means relating to the sea.')).
expect(aeterna_think_reply('Is an abalone a bird?'), none).
expect(aeterna_think_reply('I saw a quokka at the zoo today.'), none).
% What the taxonomy knows both words of is left to the reasoner.
expect(aeterna_think_reply('Are whales mammals?'), none).
% The thinking shows what was not found.
expect(ath_mentions('I saw a quokka at the zoo today.', 'Found nothing for "quokka".'), some(yes)).

% A comma ends a noun phrase ("a female deer, rabbit, or hare" is a deer);
% "a" or "an" by the sound.
expect(ath_isa_of(doe), some(deer)).
expect(ath_has_fact(fact(doe, isa, rabbit, doe)), none).
expect(aeterna_think_reply('Is a spatula a tool?'), some('Yes. A spatula is a utensil, and a utensil is a tool.')).

% An -ing word before a noun describes it; a stem takes its e back.
expect(ath_isa_of(heron), some(bird)).
expect(ath_name(wading), some(wade)).
expect(ath_name(making), some(make)).
expect(ath_name(walking), some(walk)).
% Curiosity: a word nothing names is asked about, once; a known word, a
% name, a goodbye never.
expect(aeterna_think_curious('I saw a quokka at the zoo today.'), some('What is a quokka? I don\'t know that word.')).
expect(aeterna_think_curious('I saw a quokka at the zoo today.'), none).
expect(aeterna_think_curious('An orange is a substance.'), none).
expect(aeterna_think_curious('I had lunch with Mirabel.'), none).
expect(aeterna_think_curious('Goodbye, I saw a numbat.'), none).
expect(aeterna_think_curious('Blah blah blah.'), none).
expect(aeterna_think_curious('It is a plant part that grows underground.'), none).
expect(aeterna_think_curious('My sister has some tiny numbats.'), some('What are numbats? I don\'t know that word.')).
% Its answer, read as a fact in the user's own words.
expect(aeterna_think_answer('By the way, what is a quokka? I don\'t know that word.', 'It\'s a small wallaby from Australia.'), some('A quokka is a small wallaby from Australia.')).
expect(aeterna_think_answer('What are numbats? I don\'t know that word.', 'They are small marsupials.'), some('Numbats are small marsupials.')).
expect(aeterna_think_answer('How was the zoo?', 'It was fun.'), none).
% Doubts: only on a contradiction the reasoner earns, directly or through
% the definition; a true claim, a question, a mere "broader term" never.
expect(aeterna_think_doubt('A whale is a fish.'), some('I don\'t think so: a whale is a mammal, and nothing is both a mammal and a fish.')).
expect(aeterna_think_doubt('An abalone is a bird.'), some('I don\'t think so: an abalone is a mollusk by its definition, and a mollusk is an invertebrate, and nothing is both an invertebrate and a vertebrate (a bird is a vertebrate).')).
expect(aeterna_think_doubt('Whales are mammals.'), none).
expect(aeterna_think_doubt('A whale is a mammal.'), none).
expect(aeterna_think_doubt('A heron is an animal.'), none).
expect(aeterna_think_doubt('Is a whale a fish?'), none).

% Test helpers over a turn's thoughts.
ath_place_of(S, P) :- ath_place(S, P, _, _).
ath_has_fact(F, yes) :- aeterna_think('Where does the whale live? I saw a place. I see a doe.', Ts),
    ( aeterna_memberchk(F, Ts) ; F = fact(W, _, _, _), ath_word_facts(W, Fs), aeterna_memberchk(F, Fs) ), !.
ath_mentions(Input, Line, yes) :- aeterna_think_lines(Input, Ls), aeterna_memberchk(Line, Ls).
ath_entry_reads(W, F, yes) :- aeterna_entry(W, E), ath_read(W, entry, E, F), !.
