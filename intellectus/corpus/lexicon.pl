% Intellectus corpus: the words the generated families are built from.
%
% Every word here was chosen for this corpus; nothing is copied from a
% dataset. A word listed in ic_heldout_word/1 appears ONLY in held-out
% examples, so the held-out set measures understanding of unseen words, not
% recall of trained sentences.

% People. Readings never infer anything from a name: who a pronoun refers to
% is settled by what the sentence says, or reported as unclear.
ic_name('Ana').
ic_name('Tom').
ic_name('Maria').
ic_name('Ravi').
ic_name('Lena').
ic_name('Omar').
ic_name('Mei').
ic_name('Sam').
ic_name('Noor').
ic_name('Kofi').
ic_name('Elena').
ic_name('Jonas').
ic_name('Priya').
ic_name('Felix').
ic_name('Amara').
ic_name('Dmitri').
ic_name('Hana').
ic_name('Diego').
ic_name('Ines').
ic_name('Yusuf').
ic_name('Grace').
ic_name('Leo').
ic_name('Zara').
ic_name('Arjun').

ic_heldout_word('Priya').
ic_heldout_word('Felix').

% Two different people, in a bounded number of pairings: each trained name
% with the next three trained names, and each held-out name with the other
% held-out names, so a held-out name never shares an example with a trained
% one and the held-out set stays small.
ic_pair(A, B) :-
    (   ic_names(Ns)
    ;   ic_heldout_names(Ns)
    ),
    ic_pair_(Ns, A, B).
ic_names(['Ana','Tom','Maria','Ravi','Lena','Omar','Mei','Sam','Noor','Kofi',
          'Elena','Jonas','Amara','Dmitri','Hana','Diego','Ines','Yusuf','Grace',
          'Leo','Zara','Arjun']).
ic_heldout_names(['Priya','Felix']).
ic_pair_(Ns, A, B) :-
    ic_length(Ns, Len),
    ic_nth(I, Ns, A),
    ic_member(D, [1, 2, 3]),
    D < Len,
    J is (I + D - 1) mod Len + 1,
    ic_nth(J, Ns, B).

ic_nth(I, L, X) :- ic_nth_(L, 1, I, X).
ic_nth_([X|_], N, N, X).
ic_nth_([_|T], N0, N, X) :- N1 is N0 + 1, ic_nth_(T, N1, N, X).

% A subset of names for the largest families: four trained, one held out.
ic_few_name('Ana').
ic_few_name('Ravi').
ic_few_name('Noor').
ic_few_name('Jonas').
ic_few_name('Hana').
ic_few_name('Diego').
ic_few_name('Yusuf').
ic_few_name('Priya').

% Pronouns: subject, object, and the past of "be" that agrees with each.
ic_pronoun(she, her, was).
ic_pronoun(he, him, was).
ic_pronoun(they, them, were).

% The speaker. "I" in the input is the person who wrote it, and the reading
% addresses them as "you".
ic_agent('I', you).
ic_agent(N, N) :- ic_few_name(N).

% --- variety for training ---------------------------------------------------
% The families use few names (ic_names, ic_few_name) and few animals, so a
% model trained on them memorises those words and cannot copy a new one:
% Intellectus v2 read "The cat that bit the goose came back." as "The cat bit
% the goose' is a noise." In each TRAINING example build.pl replaces every
% trained name by one from this pool, and in relative_clauses every trained
% animal by one from the animal pool, shifting by a hash of the example so
% different words stay different. Held-out examples are never changed, and
% neither pool holds a held-out word. No name here is an English word.
ic_name_pool([
    'Abel', 'Adaeze', 'Aditi', 'Afua', 'Agnes', 'Aiko', 'Aisha', 'Akira', 'Alba', 'Aleksander', 'Alima', 'Alma',
    'Amir', 'Anouk', 'Anton', 'Aoife', 'Arash', 'Asha', 'Astrid', 'Ayaan', 'Aziz', 'Babajide', 'Beatriz', 'Bilal',
    'Bjorn', 'Bongani', 'Bruno', 'Camila', 'Carmen', 'Cecilia', 'Chidi', 'Chiara', 'Chloe', 'Cyrus', 'Dalia', 'Damir',
    'Daniela', 'Dara', 'Darius', 'Deepa', 'Dilnoza', 'Dina', 'Dorota', 'Duc', 'Edgar', 'Efua', 'Eitan', 'Elif',
    'Emeka', 'Emil', 'Esther', 'Ewa', 'Farah', 'Fatima', 'Femi', 'Fernando', 'Freya', 'Gabriel', 'Giulia', 'Goran',
    'Gustavo', 'Hamid', 'Hassan', 'Helga', 'Hiroshi', 'Hugo', 'Ida', 'Ifeoma', 'Igor', 'Ilse', 'Imani', 'Ingrid',
    'Isaac', 'Ivana', 'Jamal', 'Jasmin', 'Javier', 'Jelena', 'Jin', 'Joaquin', 'Jorge', 'Julia', 'Kai', 'Kamal',
    'Karin', 'Kasia', 'Katya', 'Kenji', 'Khalid', 'Kiran', 'Klaus', 'Lars', 'Laila', 'Leila', 'Liam', 'Lin',
    'Lucia', 'Luis', 'Luka', 'Mads', 'Mahmoud', 'Malia', 'Malik', 'Marek', 'Marisol', 'Marta', 'Mateo', 'Mehmet',
    'Mila', 'Minh', 'Mira', 'Moana', 'Musa', 'Nadia', 'Naledi', 'Naveen', 'Nia', 'Nikolai', 'Nils', 'Nkechi',
    'Oksana', 'Olga', 'Olu', 'Oscar', 'Paolo', 'Pavel', 'Petra', 'Quentin', 'Rafael', 'Rahel', 'Rania', 'Reza',
    'Rohan', 'Rosa', 'Ruth', 'Saanvi', 'Salma', 'Samir', 'Sanjay', 'Sara', 'Selin', 'Sergio', 'Shira', 'Simone',
    'Sina', 'Siobhan', 'Soren', 'Sven', 'Tamar', 'Tariq', 'Teodor', 'Thabo', 'Tomas', 'Ulla', 'Uma', 'Valentina',
    'Vera', 'Viktor', 'Wanjiru', 'Wei', 'Xavier', 'Yara', 'Yasmin', 'Yuki', 'Yuri', 'Zainab', 'Zeynep', 'Zoltan'
]).
ic_animal_pool([
    'dog', 'cat', 'fox', 'goat', 'horse', 'rabbit', 'hen', 'cow', 'pig', 'duck', 'mouse', 'owl',
    'deer', 'wolf', 'bear', 'lion', 'tiger', 'monkey', 'donkey', 'camel', 'otter', 'badger', 'beaver', 'squirrel',
    'hedgehog', 'turkey', 'parrot', 'crow', 'swan', 'frog', 'toad', 'lizard', 'snake', 'mole', 'rat', 'ferret',
    'llama', 'zebra', 'giraffe', 'kitten', 'puppy', 'lamb', 'pony', 'mule', 'hare', 'raven', 'eagle', 'hawk',
    'seal', 'penguin'
]).
ic_trained_animals([dog, cat, fox, goat, horse, rabbit, hen]).

% --- held-out nouns, verbs and phrases --------------------------------------
ic_heldout_word(spyglass).
ic_heldout_word(sailor).
ic_heldout_word(guitar).
ic_heldout_word(wardrobe).
ic_heldout_word(invoice).
ic_heldout_word(goose).
ic_heldout_word(juggle).
ic_heldout_word(stapler).
ic_heldout_word(cancelled).
ic_heldout_word(encouraged).
ic_heldout_word(tulips).
