% Hand-written cases for aeterna_readings.pl: idioms, figures of speech, word
% senses, control and pronoun reference read by rule (2026-12-28). Each reading
% is the one a person would give, in the corpus's wording; none means the rules
% must stay silent (the sentence holds none of the five, or is a question).
% Sentences the rules do not yet read (not in the tables) are left out: they
% are measured, not pinned.
% Written for these rules, outside the corpus's templates.
expect(aeterna_reading('', 'My brother finally bit the bullet and booked the surgery.'), some('My brother finally faced something unpleasant without more delay and booked the surgery. \'Bit the bullet\' is an idiom.')).
expect(aeterna_reading('', 'Sam spills the beans every single time.'), some('Sam most likely reveals a secret every single time. \'Spills the beans\' is an idiom here, though it could also be meant literally.')).
expect(aeterna_reading('', 'We should call it a day.'), some('We should stop working for the day. \'Call it a day\' is an idiom.')).
expect(aeterna_reading('', 'The new manager has cut corners again.'), some('The new manager has done the work cheaply or carelessly again. \'Cut corners\' is an idiom.')).
expect(aeterna_reading('', 'Grandpa kicked the bucket last spring.'), some('Grandpa most likely died last spring. \'Kicked the bucket\' is an idiom here, though it could also be meant literally.')).
expect(aeterna_reading('', 'Don\'t let the cat out of the bag.'), some('Don\'t reveal a secret by mistake. \'Let the cat out of the bag\' is an idiom.')).
expect(aeterna_reading('', 'Lena is burning the midnight oil before her exams.'), some('Lena is working late into the night before her exams. \'Burning the midnight oil\' is an idiom.')).
expect(aeterna_reading('', 'Our neighbours let the cat out of the bag at dinner.'), some('Our neighbours revealed a secret by mistake at dinner. \'Let the cat out of the bag\' is an idiom; it is not meant literally.')).
expect(aeterna_reading('', 'The tickets cost an arm and a leg.'), some('The tickets were very expensive. \'Cost an arm and a leg\' is an idiom; it is not meant literally.')).
expect(aeterna_reading('', 'That joke went down like a lead balloon.'), some('That joke was received very badly. \'Went down like a lead balloon\' is an idiom; it is not meant literally.')).
expect(aeterna_reading('', 'Priya pulled out all the stops for the party.'), some('Priya made every possible effort for the party. \'Pulled out all the stops\' is an idiom; it is not meant literally.')).
expect(aeterna_reading('', 'Mei never rocks the boat at work.'), some('Mei never disturbs a settled situation at work. \'Rocks the boat\' is an idiom.')).
expect(aeterna_reading('', 'His name rings a bell.'), some('His name seems familiar. \'Rings a bell\' is an idiom; it is not meant literally.')).
expect(aeterna_reading('', 'She broke the ice with a joke.'), some('She most likely eased the tension at the start with a joke. \'Broke the ice\' is an idiom here, though it could also be meant literally.')).
expect(aeterna_reading('', 'Everyone was beating around the bush.'), some('Everyone was avoiding saying something directly. \'Beating around the bush\' is an idiom.')).
expect(aeterna_reading('', 'Tom has hit the sack already.'), some('Tom has gone to bed already. \'Hit the sack\' is an idiom.')).
expect(aeterna_reading('', 'Ravi lent a hand with the move.'), some('Ravi helped with the move. \'Lent a hand\' is an idiom; it is not meant literally.')).
expect(aeterna_reading('', 'My grandmother is as busy as a bee.'), some('My grandmother is very busy. This is a simile, not a literal description.')).
expect(aeterna_reading('', 'The baby slept like a log.'), some('The baby slept very deeply. This is a comparison, not a literal description.')).
expect(aeterna_reading('', 'Omar runs like the wind.'), some('Omar runs very fast. This is a comparison, not a literal description.')).
expect(aeterna_reading('', 'Diego is a night owl.'), some('Diego stays up late at night. This is a figure of speech, not a literal description.')).
expect(aeterna_reading('', 'My uncle was a couch potato.'), some('My uncle spent a lot of time sitting and watching television. This is a figure of speech, not a literal description.')).
expect(aeterna_reading('', 'I have told you a million times.'), some('I have told you many times. \'A million times\' is an exaggeration, not meant literally.')).
expect(aeterna_reading('', 'She was as cool as a cucumber during the interview.'), some('She was very calm during the interview. This is a simile, not a literal description.')).
expect(aeterna_reading('', 'The suitcase weighed a ton.'), some('The suitcase was very heavy. \'Weighed a ton\' is an exaggeration, not meant literally.')).
expect(aeterna_reading('', 'Our garden is a jungle.'), some('Our garden is overgrown. This is a metaphor, not a literal description.')).
expect(aeterna_reading('', 'Hana has a heart of gold.'), some('Hana is very kind. This is a figure of speech, not a literal description.')).
expect(aeterna_reading('Sam arrived two hours late.', 'Thanks for being so punctual, Sam.'), some('The remark is probably sarcastic: it most likely criticizes Sam for arriving late.')).
expect(aeterna_reading('', 'The children were as quiet as mice.'), some('The children were very quiet. This is a simile, not a literal description.')).
expect(aeterna_reading('', 'He eats like a horse at every meal.'), some('He eats a great deal at every meal. This is a comparison, not a literal description.')).
expect(aeterna_reading('', 'We had a picnic on the bank of the river.'), some('Here, \'bank\' means the land beside a river.')).
expect(aeterna_reading('', 'She deposited her savings at the bank.'), some('Here, \'bank\' means a financial institution.')).
expect(aeterna_reading('', 'The bat flew out of the cave at dusk.'), some('Here, \'bat\' means a flying animal.')).
expect(aeterna_reading('', 'He swung the bat and hit the ball.'), some('Here, \'bat\' means a club used in sport.')).
expect(aeterna_reading('', 'The match was cancelled because of the rain.'), some('Here, \'match\' means a game or contest.')).
expect(aeterna_reading('', 'Light the candle with a match.'), some('Here, \'match\' means a small stick for lighting a fire.')).
expect(aeterna_reading('', 'The crane lifted the steel beams onto the roof.'), some('Here, \'crane\' means a machine for lifting heavy loads.')).
expect(aeterna_reading('', 'A crane was standing in the shallow water.'), some('Here, \'crane\' means a tall wading bird.')).
expect(aeterna_reading('', 'My mother needs new glasses.'), some('\'Glasses\' has two possible meanings here: either spectacles for seeing, or drinking vessels. The sentence does not make clear which.')).
expect(aeterna_reading('', 'Pour the juice into the glasses.'), some('Here, \'glasses\' means drinking vessels.')).
expect(aeterna_reading('', 'The plant closed after the workers went on strike.'), some('Here, \'plant\' means a factory.')).
expect(aeterna_reading('', 'Don\'t forget to water the plant.'), some('Here, \'plant\' means a living thing that grows in soil.')).
expect(aeterna_reading('', 'He put the spare tyre in the trunk.'), some('Here, \'trunk\' means the storage space of a car.')).
expect(aeterna_reading('', 'Grandma keeps old letters in a trunk in the attic.'), some('Here, \'trunk\' means a large storage box.')).
expect(aeterna_reading('', 'The seal on the bottle was broken.'), some('Here, \'seal\' means a closure that keeps something shut.')).
expect(aeterna_reading('', 'The doctor told my father to rest.'), some('My father is the one expected to rest.')).
expect(aeterna_reading('', 'Lena promised her brother to help with the dishes.'), some('Lena is the one committed to help with the dishes.')).
expect(aeterna_reading('', 'My boss asked me to stay late.'), some('You are the one expected to stay late.')).
expect(aeterna_reading('', 'The teacher allowed the students to leave early.'), some('The students are the ones permitted to leave early.')).
expect(aeterna_reading('', 'Mum reminds Tom to lock the door every night.'), some('Tom is the one expected to lock the door every night.')).
expect(aeterna_reading('', 'Ana begged Ravi to stay for dinner.'), some('Ravi is the one expected to stay for dinner.')).
expect(aeterna_reading('', 'The storm forced the pilot to land early.'), some('The pilot is the one made to land early.')).
expect(aeterna_reading('', 'Omar is eager to help.'), some('Omar is the one doing it. Omar wants to help others.')).
expect(aeterna_reading('', 'The puzzle was hard to solve.'), some('The puzzle was the one it was done to. It was hard to solve the puzzle.')).
expect(aeterna_reading('', 'Sam persuaded his sister to apply for the job.'), some('His sister is the one expected to apply for the job.')).
expect(aeterna_reading('', 'The guide warned the hiker to stay on the path.'), some('The hiker is the one expected to stay on the path.')).
expect(aeterna_reading('', 'Maria convinced Jonas to take the train.'), some('Jonas is the one expected to take the train.')).
expect(aeterna_reading('', 'Grace promised to call.'), some('Grace is the one committed to call.')).
expect(aeterna_reading('', 'The manager encouraged Yusuf to speak up.'), some('Yusuf is the one expected to speak up.')).
expect(aeterna_reading('', 'Ana thanked her neighbour because he had been so helpful.'), some('\'He\' refers to her neighbour. The sentence means that Ana thanked her neighbour because her neighbour had been so helpful.')).
expect(aeterna_reading('', 'The lamp did not fit in the box because it was too big.'), some('\'It\' refers to the lamp. The sentence means that the lamp did not fit in the box because the lamp was too big.')).
expect(aeterna_reading('', 'The ball broke the window because it was so fragile.'), some('\'It\' refers to the window. The sentence means that the ball broke the window because the window was so fragile.')).
expect(aeterna_reading('', 'Tom called Lena because she was an expert on gardening.'), some('\'She\' refers to Lena. The sentence means that Tom called Lena because Lena was an expert on gardening.')).
expect(aeterna_reading('', 'Because she was upset, Maria comforted Ana.'), some('\'She\' refers to Ana. The sentence means that Maria comforted Ana because Ana was upset.')).
expect(aeterna_reading('', 'The piano would not go through the door because it was too wide.'), some('\'It\' refers to the piano. The sentence means that the piano would not go through the door because the piano was too wide.')).
expect(aeterna_reading('', 'Sam could not carry the crate because it was too heavy.'), some('\'It\' refers to the crate. The sentence means that Sam could not carry the crate because the crate was too heavy.')).
expect(aeterna_reading('', 'Jonas beat Diego at chess because he made a careless mistake.'), some('\'He\' refers to Diego. The sentence means that Jonas beat Diego at chess because Diego made a careless mistake.')).
expect(aeterna_reading('', 'The rock broke the glass because it was so heavy.'), some('\'It\' refers to the rock. The sentence means that the rock broke the glass because the rock was so heavy.')).
expect(aeterna_reading('', 'My sister hired a plumber because she needed help with the shop.'), some('\'She\' refers to my sister. The sentence means that my sister hired a plumber because my sister needed help with the shop.')).
expect(aeterna_reading('', 'Tom waited for Ana because she was late.'), some('\'She\' refers to Ana. The sentence means that Tom waited for Ana because Ana was late.')).
expect(aeterna_reading('', 'The bike did not fit in the car because it was too small.'), some('\'It\' refers to the car. The sentence means that the bike did not fit in the car because the car was too small.')).
expect(aeterna_reading('', 'Diego shouted at Hana, and she started to cry.'), some('\'She\' most likely refers to Hana. The sentence probably means that Diego shouted at Hana, and Hana started to cry.')).
expect(aeterna_reading('', 'The cat sat on the mat.'), none).
expect(aeterna_reading('', 'Lena told Omar about the film.'), none).
expect(aeterna_reading('', 'I need you to water the plant.'), none).
expect(aeterna_reading('', 'Mei hit the ball over the fence.'), none).
expect(aeterna_reading('', 'Ravi broke the vase.'), none).
expect(aeterna_reading('', 'The road was icy, so we drove slowly.'), none).
expect(aeterna_reading('', 'Priya kicked the ball across the yard.'), none).
expect(aeterna_reading('', 'He sat on the bench.'), none).
expect(aeterna_reading('', 'The suitcase was heavy.'), none).
expect(aeterna_reading('', 'Our office is on the second floor.'), none).
expect(aeterna_reading('', 'Sam is as tall as his father.'), none).
expect(aeterna_reading('', 'Tom runs every morning.'), none).
expect(aeterna_reading('', 'The river bank was muddy after the storm.'), some('Here, \'bank\' means the land beside a river.')).
expect(aeterna_reading('', 'She called her mother.'), none).
expect(aeterna_reading('', 'The date of the exam is in May.'), some('Here, \'date\' means a day on the calendar.')).
expect(aeterna_reading('', 'Jonas asked about the trip.'), none).
expect(aeterna_reading('', 'The team played the match in the rain.'), some('Here, \'match\' means a game or contest.')).
expect(aeterna_reading('', 'My father is a doctor.'), none).
% Questions are not read.
expect(aeterna_reading('', 'Did Ana spill the beans?'), none).
expect(aeterna_reading('', 'Is Omar as busy as a bee?'), none).
expect(aeterna_reading('', 'Who did Tom ask to call?'), none).
% From Intellectus's held-out set (corpus templates, held-out names).
expect(aeterna_reading('', 'Everyone knew that Yusuf bit the bullet.'), some('Everyone knew that Yusuf faced something unpleasant without more delay. \'Bit the bullet\' is an idiom.')).
expect(aeterna_reading('', 'Everyone knew that Jonas faced the music.'), some('Everyone knew that Jonas accepted the consequences. \'Faced the music\' is an idiom.')).
expect(aeterna_reading('', 'Felix buried the hatchet.'), some('Felix made peace after a quarrel. \'Buried the hatchet\' is an idiom; it is not meant literally.')).
expect(aeterna_reading('', 'Priya kicked the bucket across the yard.'), some('Priya kicked a bucket across the yard. The words are meant literally here, not as the idiom for dying.')).
expect(aeterna_reading('', 'Everyone knew that Diego bit the bullet.'), some('Everyone knew that Diego faced something unpleasant without more delay. \'Bit the bullet\' is an idiom.')).
expect(aeterna_reading('', 'Everyone knew that Diego lent a hand.'), some('Everyone knew that Diego helped. \'Lent a hand\' is an idiom.')).
expect(aeterna_reading('', 'Priya sleeps like a log.'), some('Priya sleeps very deeply. This is a comparison, not a literal description.')).
expect(aeterna_reading('', 'Felix is an early bird.'), some('Felix gets up early. This is a figure of speech, not a literal description.')).
expect(aeterna_reading('', 'Priya is a night owl.'), some('Priya stays up late at night. This is a figure of speech, not a literal description.')).
expect(aeterna_reading('', 'Well done, Felix.'), some('Without context, the remark could be sincere or sarcastic. The intended meaning is unclear.')).
expect(aeterna_reading('', 'Felix has told me a million times.'), some('Felix has told you many times. \'A million times\' is an exaggeration, not meant literally.')).
expect(aeterna_reading('', 'Priya knows everyone in the city.'), some('Priya knows a great many people in the city. \'Everyone\' is an exaggeration, not meant literally.')).
expect(aeterna_reading('', 'Felix struck the match to light the candle.'), some('Here, \'match\' means a small stick for lighting a fire.')).
expect(aeterna_reading('', 'Felix found a bat in the shed.'), some('\'Bat\' has two possible meanings here: either a flying animal, or a club used in sport. The sentence does not make clear which.')).
expect(aeterna_reading('', 'Felix loves spring when the flowers return.'), some('Here, \'spring\' means the season after winter.')).
expect(aeterna_reading('', 'Priya opened the trunk in the attic.'), some('Here, \'trunk\' means a large storage box.')).
expect(aeterna_reading('', 'Priya needs the file with the contract in it.'), some('Here, \'file\' means a record or document.')).
expect(aeterna_reading('', 'Felix looked at the pitch.'), some('\'Pitch\' has two possible meanings here: either a sports field, or the highness or lowness of a sound. The sentence does not make clear which.')).
expect(aeterna_reading('', 'Felix is willing to convince.'), some('Felix is the one doing it. Felix is willing to convince others.')).
expect(aeterna_reading('', 'Diego encouraged Grace to lock the door.'), some('Grace is the one expected to lock the door.')).
expect(aeterna_reading('', 'Omar encouraged Mei to water the plants.'), some('Mei is the one expected to water the plants.')).
expect(aeterna_reading('', 'Lena encouraged Omar to leave early.'), some('Omar is the one expected to leave early.')).
expect(aeterna_reading('', 'Arjun encouraged Ana to carry the bags.'), some('Ana is the one expected to carry the bags.')).
expect(aeterna_reading('', 'Omar encouraged Sam to leave early.'), some('Sam is the one expected to leave early.')).
expect(aeterna_reading('', 'Because he needed help with the shop, Dmitri hired Ines.'), some('\'He\' refers to Dmitri. The sentence means that Dmitri hired Ines because Dmitri needed help with the shop.')).
expect(aeterna_reading('', 'Because she had been so helpful, Arjun thanked Tom.'), some('\'She\' refers to Tom. The sentence means that Arjun thanked Tom because Tom had been so helpful.')).
expect(aeterna_reading('', 'Because they were lost, Priya asked Felix for directions.'), some('\'They\' refers to Priya. The sentence means that Priya asked Felix for directions because Priya was lost.')).
expect(aeterna_reading('', 'Because they needed help with the shop, Tom hired Maria.'), some('\'They\' refers to Tom. The sentence means that Tom hired Maria because Tom needed help with the shop.')).
expect(aeterna_reading('', 'Because he had missed the bus, Amara gave Hana a lift.'), some('\'He\' refers to Hana. The sentence means that Amara gave Hana a lift because Hana had missed the bus.')).
expect(aeterna_reading('', 'Because they needed help with the shop, Omar hired Noor.'), some('\'They\' refers to Omar. The sentence means that Omar hired Noor because Omar needed help with the shop.')).
% Said to the user: their first person becomes "you".
expect(aeterna_reading_said('', 'My brother finally bit the bullet.'), some('Your brother finally faced something unpleasant without more delay. \'Bit the bullet\' is an idiom.')).
expect(aeterna_reading_said('', 'I was as busy as a bee.'), some('You were very busy. This is a simile, not a literal description.')).
expect(aeterna_reading_said('', 'Ana asked me to call.'), some('You are the one expected to call.')).
expect(aeterna_reading_said('', 'Ana asked Tom to call.'), some('Tom is the one expected to call.')).
expect(aeterna_reading_said('', 'Where did my brother bite the bullet?'), none).
% What an idiom means, asked after its reading or by name.
expect(aeterna_reading_meaning('Your boss finally gave up on the old project. \'Threw in the towel\' is an idiom.', 'What does that mean?'), some('To throw in the towel means to give up. It is an idiom; the words are not meant literally.')).
expect(aeterna_reading_meaning('', 'What does \'spill the beans\' mean?'), some('To spill the beans means to reveal a secret. It is an idiom; the words are not meant literally.')).
expect(aeterna_reading_meaning('', 'What does broke the ice mean?'), some('To break the ice means to ease the tension at the start. It is an idiom; the words are not meant literally.')).
expect(aeterna_reading_meaning('Hello!', 'What does that mean?'), none).
expect(aeterna_reading_meaning('', 'What does dog mean?'), none).
