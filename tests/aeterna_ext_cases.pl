% Hand-written cases for aeterna_ext.pl (Lexi has no oracle for its wording).
expect(aeterna_rule_reply('Who are you?'), some('I\'m Aeterna. My rules are written in Prolog and Ada, and they answer you. So far I can talk about what you tell me, about animals, and about words.')).
expect(aeterna_rule_reply('What are you?'), some('I\'m Aeterna. My rules are written in Prolog and Ada, and they answer you. So far I can talk about what you tell me, about animals, and about words.')).
expect(aeterna_rule_reply('What are you up to?'), none).
% Found in a conversation: "Do you know what you are?" reached "I don't know".
expect(aeterna_rule_reply('Do you know what you are?'), some('I\'m Aeterna. My rules are written in Prolog and Ada, and they answer you. So far I can talk about what you tell me, about animals, and about words.')).
expect(aeterna_rule_reply('Do you know what you are doing?'), none).
expect(aeterna_rule_reply('Do you know where you are?'), some('I\'m a program running on this computer, so I can\'t see where I am.')).
expect(aeterna_rule_reply('Where are you?'), some('I\'m a program running on this computer, so I can\'t see where I am.')).
expect(aeterna_rule_reply('Where are you from?'), none).
expect(aeterna_rule_reply('Where are you going?'), none).
expect(aeterna_social_stock('How are you?'), some('I\'m doing well, thanks. How are you?')).
expect(aeterna_social_stock('Hey, what\'s up?'), some('Not much. I\'m here to talk. What\'s new with you?')).
expect(aeterna_social_stock('Can I ask you something?'), some('Of course. What would you like to talk about?')).
expect(aeterna_social_stock('What is a koala?'), none).
expect(t_identity_reading('What are you?'), some('I\'m Aeterna. My rules are written in Prolog and Ada, and they answer you; a language model, Intellectus, reads your questions. So far I can talk about what you tell me, about animals, and about words.')).
expect(aeterna_rule_reply('What can you do?'), some('So far I can talk with you about yourself: your name, how you are, what you like doing and your news. I can also work out arithmetic and dates, say what words mean, and tell you about animals: ask me what a gorilla is.')).
expect(aeterna_rule_reply('I love gorillas.'), none).
expect(aeterna_dont_know(1), some('I don\'t know that one. So far I can talk about what you tell me, arithmetic, words and animals.')).
expect(aeterna_dont_know(2), some('That one is beyond me, I\'m afraid.')).
expect(aeterna_dont_know(3), some('I\'m afraid I don\'t know.')).
expect(aeterna_knowledge_replies('What is an eagle?'), some(['I know of two kinds: the Bald Eagle and the Golden Eagle. Ask me about one of them.'])).
expect(aeterna_knowledge_replies('What is a unicorn?'), some(['A unicorn is a mythical horse with a single horn on its forehead.'])).
expect(aeterna_knowledge_replies('What is a dragonfruit tree?'), none).
expect(aeterna_knowledge_replies('Tell me about your day.'), none).
expect(aeterna_knowledge_replies('Do you know what an orca is?'), some(['An orca is a mammal of the order Cetacea and the family Delphinidae. It is found in all oceans and is a carnivore.', 'An orca is a carnivorous mammal found in all oceans. It belongs to the order Cetacea and the family Delphinidae.', 'An orca is a mammal found in all oceans. It is a carnivore, of the order Cetacea and the family Delphinidae.'])).
expect(aeterna_followup_replies('I know of two kinds: the Brown Bear and the Polar Bear. Ask me about one of them.', 'Brown bear.'), some(['A brown bear is a mammal of the order Carnivora and the family Ursidae. It is found in North America, Europe and Asia and is an omnivore.', 'A brown bear is an omnivorous mammal found in North America, Europe and Asia. It belongs to the order Carnivora and the family Ursidae.', 'A brown bear is a mammal found in North America, Europe and Asia. It is an omnivore, of the order Carnivora and the family Ursidae.'])).
expect(aeterna_followup_replies('Nice to meet you.', 'Brown bear.'), none).
% A sentence that ends in a kind but chooses nothing is no choice of one.
expect(aeterna_followup_replies('I know of two kinds: the Brown Bear and the Polar Bear. Ask me about one of them.', 'My neighbour has a polar bear.'), none).
expect(aeterna_followup_replies('I know of two kinds: the Brown Bear and the Polar Bear. Ask me about one of them.', 'I like the polar bear.'), none).
expect(aeterna_followup_replies('I know of two kinds: the Brown Bear and the Polar Bear. Ask me about one of them.', 'Are you a polar bear?'), none).
expect(t_first(aeterna_followup_replies('I know of two kinds: the Brown Bear and the Polar Bear. Ask me about one of them.', 'I\'d like to know about the polar bear first, please.')), some('A polar bear is a mammal of the order Carnivora and the family Ursidae. It is found in the Arctic and is a carnivore.')).
% The kind named at the end of a sentence: "Let's start with the golden eagle."
expect(t_first(aeterna_followup_replies('I know of two kinds: the Bald Eagle and the Golden Eagle. Ask me about one of them.', 'Let\'s start with the golden eagle.')),
       some('A golden eagle is a bird of the order Accipitriformes and the family Accipitridae. It is found in North America, Europe and Asia and is a carnivore.')).
expect(t_first(aeterna_followup_replies('I know of two kinds: the Bald Eagle and the Golden Eagle. Ask me about one of them.', 'The bald eagle first, please.')),
       some('A bald eagle is a bird of the order Accipitriformes and the family Accipitridae. It is found in North America and is a carnivore.')).
expect(aeterna_followup_replies('I know of two kinds: the Bald Eagle and the Golden Eagle. Ask me about one of them.', 'I like eagles.'), none).
% After one kind was described, another may be named (transcript, 2026-12-23).
expect(t_first(aeterna_followup_replies('A polar bear is a mammal of the order Carnivora and the family Ursidae. It is found in the Arctic and is a carnivore.', 'Brown bear.')), some('A brown bear is a mammal of the order Carnivora and the family Ursidae. It is found in North America, Europe and Asia and is an omnivore.')).
expect(aeterna_followup_replies('I\'m doing well, thanks. How are you?', 'Brown bear.'), none).
expect(aeterna_rule_reply('Do you understand me?'), some('In my way. Intellectus reads what you write, and my rules answer from what I know. I don\'t understand things the way a person does, so if I get something wrong, say so.')).
expect(aeterna_rule_reply('Do you understand fractions?'), none).
expect(aeterna_rule_reply('Do you understand a word I am saying?'), some('In my way. Intellectus reads what you write, and my rules answer from what I know. I don\'t understand things the way a person does, so if I get something wrong, say so.')).
expect(aeterna_rule_reply('Do you understand anything I say?'), some('In my way. Intellectus reads what you write, and my rules answer from what I know. I don\'t understand things the way a person does, so if I get something wrong, say so.')).
expect(aeterna_rule_reply('Can you understand a word I\'m saying?'), some('In my way. Intellectus reads what you write, and my rules answer from what I know. I don\'t understand things the way a person does, so if I get something wrong, say so.')).
expect(aeterna_rule_reply('Do you understand the word I said?'), some('In my way. Intellectus reads what you write, and my rules answer from what I know. I don\'t understand things the way a person does, so if I get something wrong, say so.')).
expect(aeterna_rule_reply('Do you understand fractions I mean?'), none).
expect(aeterna_rule_reply('Can your language model talk to me directly?'), some('A little. Intellectus reads your questions, and it may say what I looked up in its own words, but only when my rules have checked that it adds nothing the entry does not say. My rules work out every answer.')).
expect(aeterna_rule_reply('What is a language model?'), none).
expect(aeterna_opener_split('By the way, what is 8 times 7?'), some('what is 8 times 7?')).
expect(aeterna_opener_split('So, what is a koala?'), some('what is a koala?')).
expect(aeterna_opener_split('Rome, the capital, is old.'), none).
expect(aeterna_opener_split('Anyway, hi.'), none).
% Intellectus's own words, checked: faithful passes; a new fact, number,
% name or "I" does not.
expect(t_retelling_fits('A bear is a large heavy mammal with thick fur and a short tail.', 'What is a bear?', 'It\'s a large heavy mammal with thick fur and a short tail.'), some(yes)).
expect(t_retelling_fits('A bear is a large heavy mammal with thick fur and a short tail.', 'What is a bear?', 'Bears are large mammals that live in forests.'), none).
expect(t_retelling_fits('Creed was an American rock band formed in 1993 in Tallahassee, Florida.', 'Do you like Creed?', 'Creed was an American rock band formed in 1995.'), none).
expect(t_retelling_fits('Creed was an American rock band formed in 1993 in Tallahassee, Florida.', 'Do you like Creed?', 'Creed was an American rock band from Orlando.'), none).
expect(t_retelling_fits('Creed was an American rock band formed in 1993 in Tallahassee, Florida.', 'Do you like Creed?', 'I love Creed, an American rock band.'), none).
expect(t_retelling_fits('Known about the koala: class Mammalia (mammal), order Diprotodontia, family Phascolarctidae; continents: Australia; habitats: forests; diet: herbivore.', 'Where do koalas live?', 'The koala lives in Australia, in forests.'), some(yes)).
expect(t_retelling_fits('A boat is a small vessel for travel on water. Like all vehicles, it is mobile and man-made.', 'What is a boat?', 'It\'s a small vessel for travel on water. Every vehicle is mobile and man-made, and so is this one.'), some(yes)).
expect(t_retelling_fits('Known about the Nile crocodile: class Reptilia (reptile), order Crocodylia, family Crocodylidae; continents: Africa; habitats: river, lake, swamp; diet: carnivore.', 'Where do Nile crocodiles live?', 'The Nile crocodile lives in Africa, in rivers, lakes and swamps.'), some(yes)).
expect(t_retelling_fits('Known about the Nile crocodile: class Reptilia (reptile), order Crocodylia, family Crocodylidae; continents: Africa; habitats: river, lake, swamp; diet: carnivore.', 'Where do Nile crocodiles live?', 'The Nile crocodile eats plants.'), none).
% However a question is worded: the kinds of a thing, and any question or
% request naming something it knows; not "it", the user, or a taste.
expect(aeterna_kinds_reply('What types of bears are there?'), some('I know of two kinds: the Brown Bear and the Polar Bear. Ask me about one of them.')).
expect(aeterna_kinds_reply('How many kinds of eagles do you know?'), some('I know of two kinds: the Bald Eagle and the Golden Eagle. Ask me about one of them.')).
expect(aeterna_kinds_reply('What kind of animal is a koala?'), none).
% A word of a name is not a topic: not a definition of "king".
expect(aeterna_topic_reply('When was Martin Luther King born?'), none).
expect(aeterna_topic_reply('Tell me about Polar Bears.'), some('A polar bear is a mammal of the order Carnivora and the family Ursidae. It is found in the Arctic and is a carnivore.')).
expect(aeterna_topic_reply('Any info on bears?'), some('A bear is a large heavy mammal with thick fur and a short tail. Like all mammals, it is warm-blooded and live-bearing.')).
expect(aeterna_topic_reply('Can you tell me something about polar bears?'), some('A polar bear is a mammal of the order Carnivora and the family Ursidae. It is found in the Arctic and is a carnivore.')).
expect(aeterna_topic_reply('I\'d like to learn about giraffes.'), some('A giraffe is a tall African mammal with a very long neck and legs. It is a kind of ungulate. Like all mammals, it is warm-blooded and live-bearing.')).
expect(aeterna_topic_reply('Are bears dangerous?'), some('I can\'t answer that exactly, but here is what I know about bears: A bear is a large heavy mammal with thick fur and a short tail. Like all mammals, it is warm-blooded and live-bearing.')).
expect(aeterna_topic_reply('What day is it?'), none).
expect(aeterna_topic_reply('Do you like bears?'), none).
expect(aeterna_topic_reply('Is it a bear?'), none).
expect(aeterna_topic_reply('Tell me about my dog.'), none).
expect(aeterna_topic_reply('I saw a bear yesterday.'), none).
% Intellectus's retelling as Aeterna checks it: the entry's words only, the
% subject named, and a list never named in part.
expect(t_retelling_ok('Known about the polar bear: class Mammalia (mammal), order Carnivora, family Ursidae; continents: Arctic; habitats: arctic sea ice, coastal areas; diet: carnivore.', 'The polar bear lives in Arctic, in arctic sea ices and coastal areas.'), some(yes)).
% Two clauses run together are refused: "... in the bald eagle is a bird".
expect(t_retelling_ok('Known about the bald eagle: class Aves (bird), order Accipitriformes, family Accipitridae; continents: North America; habitats: coastal areas, lakes, rivers, forests; diet: carnivore.', 'It is a bird in the bald eagle is a bird.'), none).
expect(t_retelling_ok('Known about the bald eagle: class Aves (bird), order Accipitriformes, family Accipitridae; continents: North America; habitats: coastal areas, lakes, rivers, forests; diet: carnivore.', 'It is a bird that is found in North America.'), some(yes)).
% A retelling keeps the entry's words in its order, and says what the thing is.
expect(t_retelling_ok('A dolphin is a small intelligent whale with a long beak. Like all mammals, it is warm-blooded and live-bearing.', 'It\'s a small intelligent whale with a long beak. is a small intelligent is warm-blooded and live-bearing.'), none).
expect(t_retelling_ok('A dolphin is a small intelligent whale with a long beak. Like all mammals, it is warm-blooded and live-bearing.', 'It\'s a small intelligent whale with a long beak. Like all mammals, it is warm-blooded.'), some(yes)).
expect(t_retelling_ok('A whale is a marine mammal that breathes through a blowhole, often very large. It is a kind of cetacean. Like all mammals, it is warm-blooded and live-bearing.', 'It is a kind of cetacean.'), none).
expect(t_retelling_ok('A whale is a marine mammal that breathes through a blowhole, often very large. It is a kind of cetacean. Like all mammals, it is warm-blooded and live-bearing.', 'A whale is a marine mammal that breathes through a blowhole. It is a kind of cetacean.'), some(yes)).
expect(t_retelling_ok('Known about the polar bear: class Mammalia (mammal), order Carnivora, family Ursidae; continents: Arctic; habitats: arctic sea ice, coastal areas; diet: carnivore.', 'You find in arctic sea ices and coastal areas.'), none).
expect(t_retelling_ok('Known about the brown bear (also called the grizzly bear): class Mammalia (mammal), order Carnivora, family Ursidae; continents: North America, Europe, Asia; habitats: forests, mountains, tundra; diet: omnivore.', 'The brown bear is a mammal in North America and Europe, in forests, mountains and tundras.'), none).
expect(t_retelling_ok('Known about the brown bear (also called the grizzly bear): class Mammalia (mammal), order Carnivora, family Ursidae; continents: North America, Europe, Asia; habitats: forests, mountains, tundra; diet: omnivore.', 'It is a mammal of the family Ursidae.'), some(yes)).
expect(t_retelling_ok('A bear is a large heavy mammal with thick fur and a short tail. Like all mammals, it is warm-blooded and live-bearing.', 'Bears are dangerous.'), none).
expect(t_retelling_ok('A doctor is a person qualified to practice medicine. Like all humans, a doctor is intelligent and bipedal.', 'A doctor is a person qualified to practice medicine. Being a human, it is intelligent and bipedal.'), none).
expect(t_retelling_ok('A doctor is a person qualified to practice medicine. Like all humans, a doctor is intelligent and bipedal.', 'A doctor is a person qualified to practice medicine.'), some(yes)).
expect(t_retelling_ok('Your sister is called Lena.', 'Your sister is called Lena, and it is nice.'), none).
expect(t_retelling_ok('A bear is a large heavy mammal with thick fur and a short tail. Like all mammals, it is warm-blooded and live-bearing.', 'It\'s a large heavy mammal with thick fur and a short tail.'), some(yes)).
expect(t_conversation_fits('', 'I went hiking last weekend.', 'Where did you go hiking?'), some(yes)).
expect(t_conversation_fits('', 'I went hiking last weekend.', 'I love hiking. Where did you go?'), none).
expect(t_conversation_fits('', 'I went hiking last weekend.', 'Did you go with Maria?'), none).
expect(t_conversation_fits('', 'I went hiking last weekend.', 'You went hiking.'), none).
% "What do you know about X?" with nothing taught is a definition (transcript, 2026-12-23).
expect(t_first(aeterna_knowledge_replies('What do you know about gorillas?')), some('The gorilla is the largest living ape, native to African forests. Like all mammals, it is warm-blooded and live-bearing.')).
expect(aeterna_knowledge_replies('What is a gorilla?'), some(['The gorilla is the largest living ape, native to African forests. Like all mammals, it is warm-blooded and live-bearing.'])).
expect(aeterna_knowledge_replies('What are giraffes?'), some(['A giraffe is a tall African mammal with a very long neck and legs. It is a kind of ungulate. Like all mammals, it is warm-blooded and live-bearing.','A giraffe is a tall African mammal with a very long neck and legs. It is a kind of ungulate, and like all mammals it is warm-blooded and live-bearing.'])).
expect(aeterna_knowledge_replies('What about the polar bear?'), some(['A polar bear is a mammal of the order Carnivora and the family Ursidae. It is found in the Arctic and is a carnivore.', 'A polar bear is a carnivorous mammal found in the Arctic. It belongs to the order Carnivora and the family Ursidae.', 'A polar bear is a mammal found in the Arctic. It is a carnivore, of the order Carnivora and the family Ursidae.'])).
expect(aeterna_knowledge_replies('What about you?'), none).
expect(t_social_question('Hey, how are you doing today?'), some(yes)).
expect(t_social_question('Hey, can I talk to you for a second?'), some(yes)).
expect(t_social_question('How old are you?'), none).
expect(t_info_question('How old are you?'), some(yes)).
expect(t_info_question('Does Ada like rowing?'), some(yes)).
expect(t_info_question('Hi, can I get a caramel macchiato please?'), none).
expect(t_info_question('Do you need a ride?'), none).
expect(t_info_question('Hey, what\'s up?'), none).
expect(aeterna_isa_reply('Is a chimpanzee an ape?'), some('Yes — a chimpanzee is an ape.')).
expect(aeterna_isa_reply('Are whales fish?'), some('No — a whale is a mammal, and nothing is both a mammal and a fish.')).
expect(aeterna_isa_reply('Is a monkey an ape?'), some('I don\'t know either way.')).
expect(aeterna_isa_reply('Are you okay?'), none).
expect(aeterna_isa_reply('Is it raining?'), none).
% "It" for a pet, not for a person (a conversation with Aeterna, 2026-12-28).
expect(t_retelling_ok('Your dog is called Rex.', 'It\'s called Rex.'), some(yes)).
expect(t_retelling_ok('Your sister is called Lena.', 'It\'s called Lena.'), none).
expect(t_retelling_ok('Your sister is called Lena.', 'Your sister is called Lena.'), some(yes)).
expect(t_retelling_ok('Your sister is called Lena.', 'She\'s called Lena.'), some(yes)).
expect(t_retelling_ok('Your sister is called Lena.', 'He\'s called Lena.'), none).
expect(t_retelling_ok('Your brother is called Kwame.', 'He is called Kwame.'), some(yes)).
expect(t_retelling_ok('Your friend is called Omar.', 'He\'s called Omar.'), none).
expect(t_retelling_ok('Your dog is called Rex.', 'She\'s called Rex.'), none).
expect(aeterna_retelling_pronoun('Your sister is called Lena.', 'It\'s called Lena.'), some('She\'s called Lena.')).
expect(aeterna_retelling_pronoun('Your brother is called Kwame.', 'It is called Kwame.'), some('He is called Kwame.')).
expect(aeterna_retelling_pronoun('Your dog is called Rex.', 'It\'s called Rex.'), none).
expect(aeterna_retelling_pronoun('Your friend is called Omar.', 'It\'s called Omar.'), none).

% Yes/no rules, given the result argument the runner adds.
t_social_question(I, yes) :- aeterna_social_question(I).
t_info_question(I, yes) :- aeterna_info_question(I).

t_identity_reading(Input, Reply) :-
    aeterna_set_intellectus(on),
    (   aeterna_rule_reply(Input, Reply) -> aeterna_set_intellectus(off)
    ;   aeterna_set_intellectus(off), fail
    ).

t_first(Goal, First) :- call(Goal, [First|_]).
t_retelling_fits(E, Q, R, yes) :- aeterna_retelling_fits(E, Q, R).
t_conversation_fits(E, T, R, yes) :- aeterna_conversation_fits(E, T, R).
t_retelling_ok(E, R, yes) :- aeterna_retelling_ok(E, R).
