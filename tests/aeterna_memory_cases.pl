% aeterna_memory.pl: what the user tells her, kept as facts by rule.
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
% A name she does not know, and what follows about it in her words.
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
expect(t_hear('George Washington was the first president of the United States of America.'), some('Thank you. I\'ll remember that George Washington was the first president of the United States of America.')).
expect(t_after(['George Washington was the first president of the United States of America.'], 'Who was George Washington?'), some('You told me George Washington was the first president of the United States of America.')).
% A single note: every word counts.
expect(t_note(['Ada Lovelace wrote the first published program for a machine.'], 'Who wrote the first program?'), some('Ada Lovelace wrote the first published program for a machine.')).
% A pronoun at the start of a note is about the note before it.
expect(t_note(['George Washington was the first president of the United States of America.', 'Not only was he the first president, he also fought in the revolutionary war.'], 'What war did George Washington fight in?'),
       some('Not only was he the first president, he also fought in the revolutionary war.')).
% Intellectus's answer from notes keeps to the passage's own runs of words.
expect(t_reading_ok('George Washington was the first president of the United States of America.', 'Not was a first president of America.'), none).
expect(t_reading_ok('The war ended in 1945. It was long.', 'The war ended in 1945.'), some(ok)).
expect(t_reading_ok('The war ended in 1945.', 'No. The passage says: "The war ended in 1945."'), some(ok)).
% A note about the subject that does not answer what is asked is said as
% all she was told.
expect(t_partial(['Martin Luther King fought for civil rights.'], 'When was Martin Luther King born?'),
       some('You only told me that Martin Luther King fought for civil rights.')).
expect(t_note(['Martin Luther King fought for civil rights.'], 'When was Martin Luther King born?'), none).
expect(t_note(['Martin Luther King fought for civil rights.'], 'What did Martin Luther King do?'),
       some('Martin Luther King fought for civil rights.')).
expect(t_note(['Martin Luther King fought for civil rights.'], 'What did Martin Luther King fight for?'),
       some('Martin Luther King fought for civil rights.')).
expect(t_partial(['The Treaty of Westphalia ended the war in 1648.'], 'Who signed the Treaty of Westphalia?'),
       some('You only told me that the Treaty of Westphalia ended the war in 1648.')).
expect(t_partial(['Martin Luther King fought for civil rights.'], 'Who was Martin Luther King?'), none).
% What Intellectus recalls closed-book is said only if she was told it.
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
% Not facts: a name (aeterna_user.pl's), a feeling, a question, a thing she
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
% Forgotten.
expect(t_forget(['My favourite colour is blue.'], 'Forget my favourite colour.', 'What is my favourite colour?'),
       some(['Done. I\'ve forgotten your favourite colour.', 'You haven\'t told me your favourite colour yet.'])).
% The entry a reply is retold from, and the save file's lines.
expect(t_entry(['My dog is called Rex.'], 'Your dog is called Rex.'), some('Your dog is called Rex.')).
expect(t_lines(['I live in Accra.']), some(['user\tlives_in\tAccra\tYou live in Accra.'])).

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
t_told([]).
t_told([T|Ts]) :- ( aeterna_memory_hear(T, _) -> true ; aeterna_memory_note(T, _) ), t_told(Ts).
