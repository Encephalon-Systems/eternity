% Hand-written cases for aeterna_intellectus_rules.pl: turning Intellectus's
% reading into a query, and answering it in the rules' own words.
expect(aeterna_intellectus_query('The question asks what a koala eats.', 'What do koalas eat?'), some(diet(koala))).
expect(aeterna_intellectus_query('This is a request to say where a red fox lives.', 'Tell me where red foxes live.'), some(where('red fox'))).
expect(aeterna_intellectus_query('The question asks what kind of animal an African elephant is.', 'What kind of animal is an African elephant?'), some(kind('african elephant'))).
expect(aeterna_intellectus_query('The question asks whether a chimpanzee is an ape.', 'Are chimpanzees apes?'), some(isa(chimpanzee, ape))).
expect(aeterna_intellectus_query('The question asks what a mouse is.', 'What are mice?'), some(what(mouse))).
expect(aeterna_intellectus_query('The question asks what a gorilla eats.', 'What do koalas eat?'), none).
expect(aeterna_intellectus_query('The sentence has two possible interpretations.', 'What do koalas eat?'), none).
expect(aeterna_intellectus_reply('The question asks what a koala eats.', 'What do koalas eat?'), some('The koala is a herbivore, so it eats plants.')).
expect(aeterna_intellectus_reply('The question asks where a koala lives.', 'Where do koalas live?'), some('The koala lives in Australia, in eucalyptus forest and woodland.')).
expect(aeterna_intellectus_reply('The question asks where a killer whale lives.', 'Where do killer whales live?'), some('The orca lives in all oceans, in open ocean, coastal waters, polar waters, temperate waters and tropical waters.')).
expect(aeterna_intellectus_reply('The question asks what kind of animal an African elephant is.', 'What kind of animal is an African elephant?'), some('The African elephant is a mammal of the order Proboscidea and the family Elephantidae.')).
expect(aeterna_intellectus_reply('The question asks what a unicorn eats.', 'What do unicorns eat?'), none).
expect(aeterna_intellectus_reply('The question asks whether a chimpanzee is an ape.', 'Is a chimpanzee an ape?'), none).
expect(aeterna_intellectus_reply('The question asks what a gorilla eats.', 'What do koalas eat?'), none).
expect(t_worth('What do koalas eat?'), some(yes)).
expect(t_worth('Tell me about owls.'), some(yes)).
expect(t_worth('I had a long day.'), none).
% The entry a fetched reply came from, for Intellectus to retell.
expect(aeterna_retelling_entry('What is a bear?', 'A bear is a large heavy mammal with thick fur and a short tail. Like all mammals, it is warm-blooded and live-bearing.'), some('A bear is a large heavy mammal with thick fur and a short tail. Like all mammals, it is warm-blooded and live-bearing.')).
expect(aeterna_retelling_entry('Tell me about polar bears.', 'A polar bear is a mammal of the order Carnivora and the family Ursidae. It is found in the Arctic and is a carnivore.'), some('Known about the polar bear: class Mammalia (mammal), order Carnivora, family Ursidae; continents: Arctic; habitats: arctic sea ice, coastal areas; diet: carnivore.')).
expect(aeterna_retelling_entry('What types of bears are there?', 'I know of two kinds: the Brown Bear and the Polar Bear. Ask me about one of them.'), none).

t_worth(I, yes) :- aeterna_intellectus_worth_reading(I).
