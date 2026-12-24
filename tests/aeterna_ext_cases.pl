% Hand-written cases for aeterna_ext.pl (Lexi has no oracle for her wording).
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
expect(aeterna_rule_reply('What can you do?'), some('So far I can talk with you about yourself: your name, how you are, what you like doing and your news. I can also work out arithmetic, say what words mean, and tell you about animals: ask me what a gorilla is.')).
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
% After one kind was described, another may be named (transcript, 2026-12-23).
expect(t_first(aeterna_followup_replies('A polar bear is a mammal of the order Carnivora and the family Ursidae. It is found in the Arctic and is a carnivore.', 'Brown bear.')), some('A brown bear is a mammal of the order Carnivora and the family Ursidae. It is found in North America, Europe and Asia and is an omnivore.')).
expect(aeterna_followup_replies('I\'m doing well, thanks. How are you?', 'Brown bear.'), none).
expect(aeterna_rule_reply('Do you understand me?'), some('In my way. Intellectus reads what you write, and my rules answer from what I know. I don\'t understand things the way a person does, so if I get something wrong, say so.')).
expect(aeterna_rule_reply('Do you understand fractions?'), none).
expect(aeterna_rule_reply('Can your language model talk to me directly?'), some('No. Intellectus only reads your questions; my rules write every reply.')).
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
