% aeterna_grammar.pl: slips of grammar read past, and sentences left alone.
expect(agr_told('What a whale is?'), some('What is a whale?'-yes)).
expect(agr_told('what whale is'), some('What is whale?'-yes)).
expect(agr_told('What are a whale?'), some('What is a whale?'-yes)).
expect(agr_told('What is whales?'), some('What are whales?'-yes)).
expect(agr_told('what does koalas eat'), some('What do koalas eat?'-yes)).
expect(agr_told('What do a koala eat?'), some('What does a koala eat?'-yes)).
expect(agr_told('What does a koala eats?'), some('What does a koala eat?'-yes)).
expect(agr_told('what koalas eat?'), some('What do koalas eat?'-yes)).
expect(agr_told('Where koalas live?'), some('Where do koalas live?'-yes)).
expect(agr_told('where do koalas lives'), some('Where do koalas live?'-yes)).
expect(agr_told('Does a chimpanzee an ape?'), some('Is a chimpanzee an ape?'-yes)).
expect(agr_told('Are a chimpanzee an ape?'), some('Is a chimpanzee an ape?'-yes)).
expect(agr_told('who is you'), some('Who are you?'-yes)).
expect(agr_told('who you are'), some('Who are you?'-yes)).
expect(agr_told('how you are?'), some('How are you?'-yes)).
expect(agr_told('what you can do'), some('What can you do?'-yes)).
expect(agr_told('What your name is?'), some('What is your name?'-yes)).
expect(agr_told('what day it is'), some('What day is it?'-yes)).
expect(agr_told('What time it is?'), some('What time is it?'-yes)).
expect(agr_told('how many day until christmas'), some('How many days until christmas?'-yes)).
expect(agr_told('How much days until 5 March?'), some('How many days until 5 March?'-yes)).
expect(agr_told('what 17% of 340'), some('What is 17% of 340?'-yes)).
expect(agr_told('square root 144'), some('Square root of 144'-yes)).
expect(agr_told('My dog name is Rex.'), some('My dog is called Rex.'-yes)).
expect(agr_told('my dogs name is Rex'), some('My dog is called Rex'-yes)).
expect(agr_told('my dog is name Rex'), some('My dog is called Rex'-yes)).
expect(agr_told('my dog called Rex'), some('My dog is called Rex'-yes)).
expect(agr_told('My dog he is called Rex.'), some('My dog is called Rex.'-yes)).
expect(agr_told('what my dog called'), some('What is my dog called?'-yes)).
expect(agr_told('whats my dogs name'), some('What is my dog called?'-yes)).
expect(agr_told('What my dog is called?'), some('What is my dog called?'-yes)).
expect(agr_told('I has a cat named Tom.'), some('I have a cat named Tom.'-yes)).
expect(agr_told('i have cat named Tom'), some('I have a cat named Tom'-yes)).
expect(agr_told('me name is Joey'), some('My name is Joey'-yes)).
expect(agr_told('My name Joey'), some('My name is Joey'-yes)).
expect(agr_told('what my name is'), some('What is my name?'-yes)).
expect(agr_told('I lives in Rome.'), some('I live in Rome.'-yes)).
expect(agr_told('where i live'), some('Where do I live?'-yes)).
expect(agr_told('where do i lives'), some('Where do I live?'-yes)).
expect(agr_told('My favorite colour are blue.'), some('My favorite colour is blue.'-yes)).
expect(agr_told('my favourite color blue'), some('My favourite colour is blue'-yes)).
expect(agr_told('what my favourite color'), some('What is my favourite colour?'-yes)).
expect(agr_told('i likes jazz'), some('I like jazz'-yes)).
expect(agr_told('tell about whales'), some('Tell me about whales'-yes)).
expect(agr_told('Tell me what a whale is'), some('What is a whale?'-yes)).
expect(agr_told('can you tells me about whales'), some('Can you tell me about whales?'-yes)).
expect(agr_told('what kinds bears there are'), some('What kinds of bears are there?'-yes)).
expect(agr_told('Hey, what my name is'), some('What is my name?'-yes)).
expect(agr_told('whales is mammals?'), some('Are whales mammals?'-yes)).
expect(agr_told('whale is mammal?'), some('Is whale mammal?'-yes)).
expect(agr_told('a whale is a mammal?'), some('Is a whale a mammal?'-yes)).
expect(agr_told('do whales are mammals'), some('Are whales mammals?'-yes)).
expect(agr_told('does dog is a mammal'), some('Is dog a mammal?'-yes)).
expect(agr_told('what is you name'), some('What is your name?'-yes)).
expect(agr_told('I am living in Paris'), some('I live in Paris'-yes)).
expect(agr_told('I am like pizza'), some('I like pizza'-yes)).
expect(agr_told('where I am living'), some('Where do I live?'-yes)).
expect(agr_told('how old you are'), some('How old are you?'-yes)).
expect(agr_told('what day tomorrow is'), some('What day is tomorrow?'-yes)).
expect(agr_told('how many days there are until christmas'), some('How many days until christmas?'-yes)).
expect(agr_told('how many weeks it is until 5 March'), some('How many weeks until 5 March?'-yes)).
expect(agr_told('what ephemeral means'), some('What does ephemeral mean?'-yes)).
expect(agr_told('what mean ephemeral'), some('What does ephemeral mean?'-yes)).
expect(agr_told('what does means ephemeral'), some('What does ephemeral mean?'-yes)).
expect(agr_told('do you can sing'), some('Can you sing?'-yes)).
expect(agr_told('what is the 20% from 50'), some('What is 20% of 50?'-yes)).
expect(agr_told('how much is 5 and 6'), some('How much is 5 plus 6?'-yes)).
expect(agr_told('i want to knows about tigers'), some('I want to know about tigers'-yes)).
expect(agr_told('give me information of tigers'), some('Tell me about tigers'-yes)).
expect(agr_told('my sister she is called Ann'), some('My sister is called Ann'-yes)).
expect(agr_told('is whales fish'), some('Are whales fish?'-yes)).
% Too small to mention.
expect(agr_told('whats a whale'), some('What is a whale?'-no)).
expect(agr_told('whatis a whale'), some('What is a whale?'-no)).
expect(agr_told('What is my name'), some('What is my name?'-no)).
expect(agr_told('whats my name?'), some('What is my name?'-no)).
expect(agr_told('im Joey'), some('I\'m Joey'-no)).
expect(agr_told('what do koalas eat'), some('What do koalas eat?'-no)).
expect(agr_told('whats my favorite color'), some('What is my favorite colour?'-no)).
% Left as typed.
expect(agr_told('what the dog saw'), none).
expect(agr_told('what the hell'), none).
expect(agr_told('what 3 people said'), none).
expect(agr_told('what my dog likes is chicken'), none).
expect(agr_told('my friend named John is here'), none).
expect(agr_told('my cat he'), none).
expect(agr_told('I am like my dad'), none).
expect(agr_told('where you live is nice'), none).
expect(agr_told('A whale is a mammal.'), none).
expect(agr_told('how it works'), none).
expect(agr_told('my dog died'), none).
expect(agr_told('what does it mean?'), none).
expect(agr_told('What is a whale?'), none).
expect(agr_told('What\'s a whale?'), none).
expect(agr_told('What\'s up?'), none).
expect(agr_told('whats up'), none).
expect(agr_told('What do fish eat?'), none).
expect(agr_told('What is physics?'), none).
expect(agr_told('My name is Joey.'), none).
expect(agr_told('My brother called Sam yesterday.'), none).
expect(agr_told('My brother called Sam'), none).
expect(agr_told('My mum called.'), none).
expect(agr_told('I like jazz.'), none).
expect(agr_told('Do it!'), none).
expect(agr_told('What a lovely day!'), none).
expect(agr_told('What a lovely day'), none).
expect(agr_told('What animals fly'), none).
expect(agr_told('I have fish.'), none).
expect(agr_told('Rome is nice. what you like'), none).
expect(agr_told('Hello!'), none).
expect(agr_told(''), none).
expect(agr_told('   '), none).
expect(agr_told('How interesting'), none).
expect(agr_told('My dog likes Rex.'), none).
expect(agr_told('My favourite animals are whales.'), none).
expect(agr_told('What does koalas mean?'), none).
expect(agr_told('That is what my dog likes'), none).
expect(agr_told('I live in Rome.'), none).
expect(aeterna_grammar_note('what my dog called'), some('that as "What is my dog called?"')).
agr_told(Q, F-N) :- aeterna_grammar_fix(Q, F), ( aeterna_grammar_note(Q, _) -> N = yes ; N = no ).
