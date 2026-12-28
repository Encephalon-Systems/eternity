% aeterna_memory.pl: what the user tells it, kept as facts by rule.
% Each case starts from no facts, hears what was told, then is asked.
expect(t_hear('My favourite colour is blue.'), some('I\'ll remember that your favourite colour is blue.')).
expect(t_hear('My dog is called Rex.'), some('I\'ll remember that your dog is called Rex.')).
expect(t_hear('Kwame is my brother.'), some('I\'ll remember that your brother is called Kwame.')).
expect(t_hear('I live in Accra.'), some('I\'ll remember that you live in Accra.')).
expect(t_hear('I\'m a teacher.'), some('I\'ll remember that you are a teacher.')).
expect(t_hear('I have a cat named Milo.'), some('I\'ll remember that you have a cat called Milo.')).
expect(t_hear('I don\'t like mushrooms.'), some('I\'ll remember that you don\'t like mushrooms.')).
expect(t_hear('I love jazz.'), some('')).
expect(t_hear('A quokka is a small wallaby.'), some('Thank you. I\'ll remember that a quokka is a small wallaby.')).
expect(aeterna_memory_late_ack('I love jazz.'), some('I\'ll remember that you like jazz.')).
% A name it does not know, and what follows about it in its words.
expect(t_hear('Intellectus is a language model. It enables you to understand English.'), some('Thank you. I\'ll remember that Intellectus is a language model, and that it enables me to understand English.')).
expect(t_after(['Intellectus is a language model. It enables you to understand English.'], 'What is Intellectus?'), some('You told me Intellectus is a language model. It enables me to understand English.')).
expect(t_after(['A quokka is a small wallaby. It lives in Australia.'], 'What is a quokka?'), some('You told me a quokka is a small wallaby. It lives in Australia.')).
expect(t_hear('My dog is called Rex. I live in Lisbon.'), some('I\'ll remember that your dog is called Rex. I\'ll remember that you live in Lisbon.')).
expect(t_forget(['Intellectus is a language model.'], 'Forget what I told you about Intellectus.', 'What is Intellectus?'),
       some(['Done. I\'ve forgotten what you told me about Intellectus.', none])).
expect(t_entry(['Intellectus is a language model. It enables you to understand English.'], 'You told me Intellectus is a language model. It enables me to understand English.'),
       some('Intellectus is a language model. It enables me to understand English.')).
% A name of several words, and longer descriptions.
expect(t_hear('George Washington is the first president of the United States.'), some('Thank you. I\'ll remember that George Washington is the first president of the United States.')).
expect(t_after(['George Washington is the first president of the United States.'], 'Who was George Washington?'), some('You told me George Washington is the first president of the United States.')).
expect(t_hear('The Eiffel Tower is a tower in Paris.'), some('Thank you. I\'ll remember that the Eiffel Tower is a tower in Paris.')).
expect(t_after(['The Eiffel Tower is a tower in Paris.'], 'Tell me about Eiffel Tower.'), some('You told me the Eiffel Tower is a tower in Paris.')).
expect(t_hear('It is a dog.'), none).
expect(t_hear('The cat is a mammal.'), none).
expect(t_hear('Brown Bear is a big animal.'), none).
expect(t_hear('You are a jackass.'), none).
expect(t_hear('You are a blorp.'), none).
expect(t_hear('They are blorps.'), none).
expect(t_hear('George Washington was the first president of the United States of America.'), some('Thank you. I\'ll remember that George Washington was the first president of the United States of America.')).
expect(t_after(['George Washington was the first president of the United States of America.'], 'Who was George Washington?'), some('You told me George Washington was the first president of the United States of America.')).
% A single note: every word counts.
% A conversation with Aeterna (28 December 2026), on a :read history:
% "escape" did not find "escaped", and "What did she do?" asked nothing a
% sentence could match.
expect(t_note(['Harriet Tubman was an American abolitionist. She was born in Maryland around 1822. Harriet Tubman escaped from slavery in 1849 and reached Philadelphia.'], 'What did she escape from?'), some('Harriet Tubman escaped from slavery in 1849 and reached Philadelphia.')).
expect(t_note(['Harriet Tubman was an American abolitionist. She was born in Maryland around 1822. Harriet Tubman escaped from slavery in 1849 and reached Philadelphia.'], 'What did she do?'), some('Harriet Tubman was an American abolitionist.')).
expect(t_note(['Harriet Tubman was an American abolitionist. She was born in Maryland around 1822.'], 'What did it do?'), none).
expect(t_note(['Ada Lovelace wrote the first published program for a machine.'], 'Who wrote the first program?'), some('Ada Lovelace wrote the first published program for a machine.')).
% A pronoun at the start of a note is about the note before it.
expect(t_note(['George Washington was the first president of the United States of America.', 'Not only was he the first president, he also fought in the revolutionary war.'], 'What war did George Washington fight in?'),
       some('Not only was he the first president, he also fought in the revolutionary war.')).
% Intellectus's answer from notes keeps to the passage's own runs of words.
expect(t_reading_ok('George Washington was the first president of the United States of America.', 'Not was a first president of America.'), none).
expect(t_reading_ok('The war ended in 1945. It was long.', 'The war ended in 1945.'), some(ok)).
expect(t_reading_ok('The war ended in 1945.', 'No. The passage says: "The war ended in 1945."'), some(ok)).
% A note about the subject that does not answer what is asked is said as
% all it was told.
expect(t_partial(['Martin Luther King fought for civil rights.'], 'When was Martin Luther King born?'),
       some('You only told me that Martin Luther King fought for civil rights.')).
expect(t_note(['Martin Luther King fought for civil rights.'], 'When was Martin Luther King born?'), none).
% "What is a racist?" asks what the word means: a note that only uses the
% word does not say, and one that defines it does.
expect(t_note(['Martin Luther King was in jail for disobeying racist laws.'], 'What is a racist?'), none).
expect(t_partial(['Martin Luther King was in jail for disobeying racist laws.'], 'What is a racist?'),
       some('You only told me that Martin Luther King was in jail for disobeying racist laws.')).
expect(t_note(['Martin Luther King was in jail for disobeying racist laws.', 'A racist is a person who hates someone for being a different race.'], 'What is a racist?'),
       some('A racist is a person who hates someone for being a different race.')).
expect(t_note(['A racist is a person who hates someone for being a different race.'], 'What does racist mean?'),
       some('A racist is a person who hates someone for being a different race.')).
expect(t_note(['Martin Luther King was in jail for disobeying racist laws.'], 'Why was Martin Luther King in jail?'),
       some('Martin Luther King was in jail for disobeying racist laws.')).
% Lessons ask about the whole name, the thing defined, or the subject.
expect(t_lesson(['Martin Luther King fought for civil rights.'], 'Entry: Martin Luther King fought for civil rights.\tTell me about Martin Luther King.\tMartin Luther King fought for civil rights.'), some(ok)).
expect(t_lesson(['A racist is a person who hates.'], 'Entry: A racist is a person who hates.\tWhat is a racist?\tA racist is a person who hates.'), some(ok)).
expect(t_lesson(['Penguins are birds that cannot fly.'], '\tWhat does penguins mean?\tPenguins are birds that cannot fly.'), some(ok)).
expect(t_lesson(['Penguins are birds that cannot fly.'], 'Entry: Penguins are birds that cannot fly.\tWhat are penguins?\tPenguins are birds that cannot fly.'), some(ok)).
expect(t_lesson(['The war ended in 1648.'], '\tTell me about the war.\tThe war ended in 1648.'), some(ok)).
expect(t_note(['Martin Luther King fought for civil rights.'], 'What did Martin Luther King do?'),
       some('Martin Luther King fought for civil rights.')).
expect(t_note(['Martin Luther King fought for civil rights.'], 'What did Martin Luther King fight for?'),
       some('Martin Luther King fought for civil rights.')).
expect(t_partial(['The Treaty of Westphalia ended the war in 1648.'], 'Who signed the Treaty of Westphalia?'),
       some('You only told me that the Treaty of Westphalia ended the war in 1648.')).
expect(t_partial(['Martin Luther King fought for civil rights.'], 'Who was Martin Luther King?'), none).
% What Intellectus recalls closed-book is said only if it was told it.
expect(t_recall(['My dog is called Rex.'], 'Your dog is called Rex.'), some(ok)).
expect(t_recall(['My dog is called Rex.'], 'Your dog is called Max.'), none).
expect(t_recall(['A quokka is a small wallaby.'], 'A quokka is a small wallaby.'), some(ok)).
expect(t_recall(['Martin Luther King fought for civil rights.'], 'Martin Luther King fought for civil rights.'), some(ok)).
expect(t_recall(['Martin Luther King fought for civil rights.'], 'Martin Luther King was born in 1929.'), none).
expect(t_recall(['My dog is called Rex.'], 'The question asks what my dog is called.'), none).
% A request asks what its question asks.
expect(t_after(['My dog is called Rex.'], 'Tell me my dog\'s name.'), some('Your dog is called Rex.')).
expect(t_after(['My dog is called Rex.'], 'Tell me what my dog is called.'), some('Your dog is called Rex.')).
expect(t_after(['I live in Lisbon.'], 'Remind me where I live.'), some('You live in Lisbon.')).
% Not facts: a name (aeterna_user.pl's), a feeling, a question, a thing it
% already knows.
expect(t_hear('My name is Joey.'), none).
expect(t_hear('I\'m Joey.'), none).
expect(t_hear('I am happy.'), none).
expect(t_hear('What is my dog called?'), none).
expect(t_hear('A bear is a fish.'), none).
% Asked.
expect(t_after(['My favourite colour is blue.'], 'What is my favourite colour?'), some('Your favourite colour is blue.')).
expect(t_after([], 'What is my favourite colour?'), some('You haven\'t told me your favourite colour yet.')).
expect(t_after(['My dog is called Rex.'], 'What\'s my dog\'s name?'), some('Your dog is called Rex.')).
expect(t_after(['Kwame is my brother.'], 'Who is my brother?'), some('Your brother is called Kwame.')).
expect(t_after(['My birthday is in May.'], 'When is my birthday?'), some('Your birthday is in May.')).
expect(t_after(['I live in Accra.'], 'Where do I live?'), some('You live in Accra.')).
expect(t_after(['I\'m a teacher.'], 'What do I do?'), some('You are a teacher.')).
expect(t_after(['I love jazz.', 'I don\'t like mushrooms.'], 'Do I like mushrooms?'), some('No, you told me you don\'t like mushrooms.')).
expect(t_after(['I love jazz.'], 'Do I like jazz?'), some('Yes, you told me you like jazz.')).
expect(t_after(['I love jazz.'], 'Do I like tea?'), some('You haven\'t told me whether you like tea.')).
expect(t_after(['I hate jazz.', 'I love jazz.'], 'Do I like jazz?'), some('Yes, you told me you like jazz.')).
expect(t_after(['My dog is called Rex.', 'My dog is called Max.'], 'What is my dog called?'), some('Your dog is called Max.')).
expect(t_after(['A quokka is a small wallaby.'], 'What is a quokka?'), some('You told me a quokka is a small wallaby.')).
expect(t_after(['Zorbles are tiny blue birds.'], 'Tell me about zorbles.'), some('You told me zorbles are tiny blue birds.')).
expect(t_after(['I live in Accra.', 'I love jazz.'], 'What do you know about me?'), some('You told me that you live in Accra and you like jazz.')).
expect(t_after([], 'What do you know about me?'), some('You haven\'t told me anything about yourself yet.')).
expect(t_after([], 'What is the capital of France?'), none).
% "What did I tell you?" and "What are you learning about?" went unanswered
% (transcript, 26 December 2026): the things and the
% notes count, not only what is about the user.
expect(t_after(['I live in Accra.'], 'What did I tell you?'), some('You told me that you live in Accra.')).
expect(t_after(['Intellectus is a language model.', 'I love jazz.'], 'What did I tell you?'), some('You told me that you like jazz and Intellectus is a language model.')).
expect(t_after(['A quokka is a small wallaby.'], 'What have I told you?'), some('You told me that a quokka is a small wallaby.')).
expect(t_after([], 'What did I tell you?'), some('You haven\'t told me anything yet.')).
expect(t_after([], 'What are you learning about?'), some('I learn from what you tell me, and you haven\'t told me anything yet.')).
expect(t_after(['A quokka is a small wallaby.'], 'What are you learning about?'), some('I learn from what you tell me. You told me that a quokka is a small wallaby.')).
expect(t_after(['I live in Accra.'], 'What did I tell you about myself?'), some('You told me that you live in Accra.')).
expect(t_after(['A quokka is a small wallaby.'], 'What do you know about me?'), some('You haven\'t told me anything about yourself yet.')).
expect(t_all(['Martin Luther King fought for civil rights.'], 'What did I tell you?'), some('I keep one sentence from your notes: Martin Luther King fought for civil rights.')).
expect(t_all(['My dog is called Rex.', 'Martin Luther King fought for civil rights.', 'The war ended in 1648.'], 'What did I tell you?'),
       some('You told me that your dog is called Rex. I also keep 2 sentences from your notes, the last of them: The war ended in 1648.')).
expect(t_after(['A quokka is a small wallaby.', 'Zed is a town.', 'Yom is a river.', 'Xul is a lake.', 'Wim is a hill.', 'Vex is a road.'], 'What did I tell you?'),
       some('You told me that a quokka is a small wallaby, Zed is a town, Yom is a river, Xul is a lake and 2 more things.')).
expect(t_after([], 'What are you?'), none).
% Replay covers every kind of reading: 62 lessons with no reply, besides the
% animals' entries and the closed-book questions.
expect(t_read_replays, some(60)).
expect(t_after([], 'What did I tell you to do?'), none).
% Forgotten.
expect(t_forget(['My favourite colour is blue.'], 'Forget my favourite colour.', 'What is my favourite colour?'),
       some(['Done. I\'ve forgotten your favourite colour.', 'You haven\'t told me your favourite colour yet.'])).
% The entry a reply is retold from, and the save file's lines.
expect(t_entry(['My dog is called Rex.'], 'Your dog is called Rex.'), some('Your dog is called Rex.')).
expect(t_lines(['I live in Accra.']), some(['user\tlives_in\tAccra\tYou live in Accra.'])).
% ------------------------------------------------------------ from a review
% (25 December 2026): sentences kept wrongly, and answers that were not true.
% A passing state is not what the user is, has or does.
expect(t_hear('I am a bit tired today.'), none).
expect(t_hear('I\'m a mess.'), none).
expect(t_hear('I have a headache.'), none).
expect(t_hear('My dog is sick.'), none).
expect(t_hear('My birthday is today.'), none).
expect(t_after(['I am a bit tired today.'], 'What do I do?'), some('You haven\'t told me what you do.')).
% A clause is not a value.
expect(t_hear('I love my wife but I hate mornings.'), none).
expect(t_hear('I hate it when you do that.'), none).
expect(t_hear('My dog is called Rex and he is old.'), none).
expect(t_hear('My favourite film is The Man Who Knew Too Much.'), some('I\'ll remember that your favourite film is The Man Who Knew Too Much.')).
expect(t_hear('My favourite film is Lost.'), some('I\'ll remember that your favourite film is Lost.')).
% The user's words, said back as Aeterna's.
expect(t_hear('I live in Paris with my wife.'), some('I\'ll remember that you live in Paris with your wife.')).
expect(t_after(['I love my wife.'], 'What do I like?'), some('You told me you like your wife.')).
expect(t_after(['I love my wife.'], 'Do I like my wife?'), some('Yes, you told me you like your wife.')).
% Moving, and taking back.
expect(t_after(['I live in Paris.', 'I moved to Rome.'], 'Where do I live?'), some('You live in Rome.')).
expect(t_after(['I live in Paris.', 'I\'ve just moved to New York last week.'], 'Where do I live?'), some('You live in New York.')).
expect(t_after(['I live in Rome now.'], 'Where do I live?'), some('You live in Rome.')).
expect(t_hear('I moved to Rome and then to Oslo.'), none).
expect(t_hear('I moved to a new house.'), none).
expect(t_after(['I live in Oslo.', 'I don\'t live in Oslo any more.'], 'Where do I live?'), some('You haven\'t told me where you live.')).
expect(t_hear('I don\'t live in Oslo.'), none).
expect(t_after(['I\'m a teacher.', 'I\'m not a teacher any more.'], 'What do I do?'), some('You haven\'t told me what you do.')).
expect(t_after(['I have a dog.', 'I no longer have a dog.'], 'Do I have a dog?'), some('You haven\'t told me whether you have a dog.')).
% Several things.
expect(t_hear('I have a cat and a dog.'), some('I\'ll remember that you have a cat and a dog.')).
expect(t_after(['I have a cat, a dog and a small parrot.'], 'Do I have a dog?'), some('Yes, you told me you have a dog.')).
expect(t_after(['I\'m a teacher.', 'I\'m a vegetarian.'], 'What do I do?'), some('You are a teacher and a vegetarian.')).
expect(t_after(['I\'m a vegetarian.', 'My job is nursing.'], 'What do I do?'), some('Your job is nursing.')).
expect(t_forget(['I\'m a teacher.', 'My job is nursing.'], 'Forget my job.', 'What is my job?'),
       some(['Done. I\'ve forgotten your job, and that you are a teacher.', 'You haven\'t told me your job yet.'])).
expect(t_hear('I have a dog called Milo and a cat.'), none).
% What someone is called, and what they are.
expect(t_after(['My dog is a poodle.'], 'What is my dog called?'), some('You haven\'t told me what your dog is called.')).
expect(t_after(['My brother is Kwame.'], 'What is my brother called?'), some('Your brother is Kwame.')).
expect(t_hear('My sister Ana is a doctor in Oslo.'), some('I\'ll remember that your sister is called Ana, and that she is a doctor in Oslo.')).
expect(t_after(['My sister Ana is a doctor in Oslo.'], 'Who is my sister?'), some('Your sister is called Ana.')).

% ------------------------------------------- questions about what was told
% (26 December 2026): "Where does Rex live?" was not known after being told.
expect(t_turns(['Rex is a brown dog. He lives in Ohio.'], 'Where does Rex live?'), some('You told me Rex lives in Ohio.')).
expect(t_turns(['Rex is a brown dog. He lives in Ohio.'], 'Do you know where Rex lives?'), some('You told me Rex lives in Ohio.')).
expect(t_turns(['Rex is a brown dog. He lives in Ohio.'], 'What colour is Rex?'), some('You told me Rex is a brown dog.')).
expect(t_turns(['Rex is a brown dog. He lives in Ohio.'], 'Is Rex a dog?'), some('Yes, you told me Rex is a brown dog.')).
expect(t_turns(['Rex is a brown dog. He lives in Ohio.'], 'Who lives in Ohio?'), some('You told me Rex lives in Ohio.')).
expect(t_turns(['Rex lives in Ohio.'], 'Where does Rex live?'), some('You told me Rex lives in Ohio.')).
% A conversation with Aeterna (28 December 2026): Sally was told of, and
% neither question about her was answered.
expect(t_turns(['Sally sells seashells by the sea shore.'], 'What does Sally do?'), some('You told me Sally sells seashells by the sea shore.')).
expect(t_turns(['Sally sells seashells by the sea shore.'], 'Where does Sally sell seashells at?'), some('You told me Sally sells seashells by the sea shore.')).
expect(t_turns(['Sally sells seashells by the sea shore.'], 'Where does Sally sell seashells?'), some('You told me Sally sells seashells by the sea shore.')).
expect(t_turns(['Sally likes cats.'], 'What does Sally do?'), none).   % the host says it was not told
expect(t_turns(['My dog is called Rex. He lives in Ohio.'], 'Where does my dog live?'), some('You told me Rex lives in Ohio.')).
expect(t_turns(['My brother is a doctor.', 'He lives in Oslo.'], 'Where is my brother?'), some('You told me your brother lives in Oslo.')).
expect(t_turns(['Alex is a teacher. They live in Paris.'], 'Where does Alex live?'), some('You told me that they live in Paris.')).
expect(t_turns(['Rex is a brown dog. He lives in Ohio.', 'Rex lives in Texas.'], 'Where does Rex live?'), some('You told me Rex lives in Texas.')).
% What it was not told is not made up, and a sentence is not stretched.
expect(t_turns(['Rex is a brown dog. He lives in Ohio.'], 'What does Rex eat?'), none).
expect(t_turns(['Rex is a brown dog. He lives in Ohio.'], 'Is Rex a cat?'), none).
expect(t_turns(['Rex is a brown dog. He lives in Ohio.'], 'Does Rex live in Texas?'), none).
expect(t_untold(['Rex is a brown dog. He lives in Ohio.'], 'What does Rex eat?'), some('You haven\'t told me that. You told me Rex is a brown dog and Rex lives in Ohio.')).
expect(t_untold([], 'What does Rex eat?'), none).
expect(t_turns(['Rex likes dogs and hates cats.'], 'Does Rex like cats?'), none).
expect(t_turns(['My neighbour lives with a man who likes cats.'], 'Does my neighbour like cats?'), none).
expect(t_turns(['Rex eats bones and he does not like cats.'], 'Does Rex like cats?'), some('No, you told me Rex eats bones and he does not like cats.')).
expect(t_turns(['Rex eats bones and he does not like cats.'], 'Does Rex eat bones?'), some('You told me Rex eats bones and he does not like cats.')).
expect(t_turns(['Rex is a brown dog.', 'He might like cats.'], 'Does Rex like cats?'), some('You told me Rex might like cats.')).
% "He" is whoever was spoken of last, and no one once the talk has moved on.
expect(t_turns(['Rex is a brown dog.', 'Who is Kwame?', 'He likes jazz.'], 'Does Rex like jazz?'), none).
expect(t_turns(['Rex is a brown dog.', 'Hello there.', 'He likes jazz.'], 'Does Rex like jazz?'), none).
% Not facts for a list.
expect(t_hear('My dog died.'), none).
expect(t_hear('My dad hates me.'), none).
expect(t_hear('My grandmother has dementia.'), none).
expect(t_hear('Everybody likes cats.'), none).
expect(t_forget(['Rex is a brown dog. He lives in Ohio.'], 'Forget what I told you about Rex.', 'Where does Rex live?'), some(['Done. I\'ve forgotten what you told me about Rex.', none])).

% A name beside "my sister" is a fact of its own (a conversation, 2026-12-28).
expect(t_hear('My sister Lena lives in Toronto. She is a teacher.'), some('I\'ll remember that your sister is called Lena, and that she lives in Toronto and she is a teacher.')).
expect(t_after(['My sister Lena lives in Toronto.'], 'Where does Lena live?'), some('You told me Lena lives in Toronto.')).
expect(t_after(['My sister Lena lives in Toronto.'], 'What is my sister called?'), some('Your sister is called Lena.')).
expect(t_after(['My friend Omar has a boat.'], 'What does Omar have?'), some('You told me Omar has a boat.')).
% "What is Lena's job?" asks what "What does Lena do?" asks.
expect(t_after(['My sister Lena lives in Toronto. She is a teacher.'], 'What is Lena\'s job?'), some('You told me Lena is a teacher.')).
expect(t_after(['Mira is a nurse.'], 'What is Mira\'s occupation?'), some('You told me Mira is a nurse.')).

t_hear(I, A) :- aeterna_memory_forget, aeterna_user_forget, aeterna_memory_hear(I, A).
t_after(Told, Q, R) :- aeterna_memory_forget, aeterna_user_forget, t_tell(Told), aeterna_memory_reply(Q, R).
t_forget(Told, F, Q, [A, R]) :- aeterna_memory_forget, t_tell(Told), aeterna_memory_forget_reply(F, A),
    ( aeterna_memory_reply(Q, R0) -> R = R0 ; R = none ).
t_entry(Told, Reply, E) :- aeterna_memory_forget, t_tell(Told), aeterna_memory_entry(Reply, E).
t_lines(Told, L) :- aeterna_memory_forget, t_tell(Told), aeterna_memory_lines(L).
t_tell([]).
t_tell([T|Ts]) :- ( aeterna_memory_hear(T, _) -> true ; true ), t_tell(Ts).
t_note(Texts, Q, Best) :- aeterna_memory_forget, t_notes(Texts), aeterna_memory_note_best_text(Q, Best).
t_notes([]).
t_notes([T|Ts]) :- aeterna_memory_note(T, _), t_notes(Ts).
t_reading_ok(P, R, ok) :- aeterna_memory_reading_ok(P, R).
t_partial(Texts, Q, R) :- aeterna_memory_forget, t_notes(Texts), aeterna_memory_note_partial(Q, R).
t_recall(Told, Recalled, ok) :- aeterna_memory_forget, aeterna_user_forget, t_told(Told), aeterna_memory_recall_ok(Recalled).
t_all(Told, Q, R) :- aeterna_memory_forget, aeterna_user_forget, t_told(Told), aeterna_memory_reply(Q, R).
t_read_replays(N) :- findall(L, amem_read_replay(L), Ls), aeterna_length(Ls, N).
t_told([]).
t_told([T|Ts]) :- ( aeterna_memory_hear(T, _) -> true ; aeterna_memory_note(T, _) ), t_told(Ts).
t_lesson(Texts, Line, ok) :- aeterna_memory_forget, t_notes(Texts), aeterna_memory_lessons(Ls), aeterna_memberchk(Line, Ls).
% Turn by turn, as the chat takes them: a reply, else a fact heard.
t_turns(Told, Q, R) :- aeterna_memory_forget, aeterna_user_forget, t_turn(Told), aeterna_memory_reply(Q, R).
t_untold(Told, Q, R) :- aeterna_memory_forget, aeterna_user_forget, t_turn(Told), \+ aeterna_memory_reply(Q, _), aeterna_memory_untold(Q, R).
t_turn([]).
t_turn([T|Ts]) :- ( aeterna_memory_reply(T, _) -> true ; aeterna_memory_hear(T, _) -> true ; true ), t_turn(Ts).
