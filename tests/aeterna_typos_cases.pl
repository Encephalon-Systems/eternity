% aeterna_typos.pl: slips read past, and words left alone.
expect(aeterna_typos_fix('What is a whlae?'), some('What is a whale?')).
expect(aeterna_typos_fix('Waht is a whale?'), some('What is a whale?')).
expect(aeterna_typos_fix('whta is a tiger'), some('what is a tiger')).
expect(aeterna_typos_fix('What is 2 puls 2?'), some('What is 2 plus 2?')).
expect(aeterna_typos_fix('What day is it todya?'), some('What day is it today?')).
expect(aeterna_typos_fix('What is my dog caled?'), some('What is my dog called?')).
expect(aeterna_typos_fix('Who are yuo?'), some('Who are you?')).
expect(aeterna_typos_fix('Helo!'), some('Hello!')).
expect(aeterna_typos_fix('Thnaks'), some('Thanks')).
expect(aeterna_typos_fix('Is a chimpanzee an aep?'), some('Is a chimpanzee an ape?')).
expect(aeterna_typos_fix('Is a chimpanze an ape?'), some('Is a chimpanzee an ape?')).
expect(aeterna_typos_fix('What do koalas eta?'), some('What do koalas eat?')).
expect(aeterna_typos_fix('What is the sqaure root of 144?'), some('What is the square root of 144?')).
expect(aeterna_typos_fix('Tell me about elefants.'), some('Tell me about elephants.')).
expect(aeterna_typos_fix('wat can u do?'), some('what can you do?')).
expect(aeterna_typos_fix('What is teh time?'), some('What is the time?')).
expect(aeterna_typos_fix('Waht is teh captial of France?'), some('What is the capital of France?')).
expect(aeterna_typos_fix('My dgo is called Rex.'), some('My dog is called Rex.')).
expect(aeterna_typos_fix('My dog is caled Rex.'), some('My dog is called Rex.')).
expect(aeterna_typos_fix('My naem is Joey.'), some('My name is Joey.')).
expect(aeterna_typos_fix('i liek music'), some('i like music')).
expect(aeterna_typos_fix('I love tigers adn whales.'), some('I love tigers and whales.')).
% Left as typed: real words, names, facts being told, no one best reading.
expect(aeterna_typos_fix('What is a whale?'), none).
expect(aeterna_typos_fix('What is a wale?'), none).
expect(aeterna_typos_fix('Tell me about polar bears.'), none).
expect(aeterna_typos_fix('What are giraffes?'), none).
expect(aeterna_typos_fix('What is a tuber?'), none).
expect(aeterna_typos_fix('What is a singer?'), none).
expect(aeterna_typos_fix('What is ibs?'), none).
expect(aeterna_typos_fix('whats a whale'), none).
expect(aeterna_typos_fix('My dog is called Rex.'), none).
expect(aeterna_typos_fix('What is a Glomar?'), none).
expect(aeterna_typos_fix('Who is Jorja Smith?'), none).
expect(aeterna_typos_fix('my cat is called jorja'), none).
expect(aeterna_typos_fix('my name is danyl'), none).
expect(aeterna_typos_fix('my dog is called dgo'), none).
expect(aeterna_typos_fix('My favourite band is mogwai.'), none).
expect(aeterna_typos_fix('I love kpop.'), none).
expect(aeterna_typos_fix('My favourite show is teh Wire2.'), some('My favourite show is the Wire2.')).
expect(aeterna_typos_fix('I bought a gizmoo.'), none).
expect(aeterna_typos_fix('Tell me about Whlae Rider.'), none).
expect(aeterna_typos_fix('What is qwrtzp?'), none).
expect(aeterna_typos_fix('How are you?'), none).
expect(aeterna_typos_fix('What is 2 + 2?'), none).
expect(aeterna_typos_fix(''), none).
expect(aeterna_typos_fix('What is the NHS?'), none).
expect(aeterna_typos_fix('Do you like kpop?'), none).
expect(aeterna_typos_fix('I live in bexly.'), none).
expect(aeterna_typos_fix('Who is Aeterna?'), none).
expect(aeterna_typos_fix('hwo are they'), none).
expect(aeterna_typos_fix('What is an xy?'), none).
expect(aeterna_typos_fix('What does déjà vu mean?'), none).
expect(aeterna_typos_fix('my hamster is called whale'), none).
expect(aeterna_typos_list('Waht is a whlae?'), some('"Waht" as "What", "whlae" as "whale"')).
% A word the user told it is a word it knows.
expect(aty_after_telling('My dog is called Whlae.', 'What does whlae eat?'), none).
expect(aty_after_telling('My dog is called Rex.', 'What does whlae eat?'), some('What does whale eat?')).
aty_after_telling(Told, Q, F) :-
    aeterna_memory_hear(Told, _), ( aeterna_typos_fix(Q, F0) -> R = some(F0) ; R = none ),
    aeterna_memory_clear(all), R = some(F).
