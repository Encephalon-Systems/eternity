% aeterna_intent.pl: what the user says they are going to do.
expect(t_intent('I am going to conduct a test.'), some('When are you going to conduct a test?')).
expect(t_intent('I\'m going to visit my sister.'), some('When are you going to visit your sister?')).
expect(t_intent('I am going to the market.'), some('When are you going to the market?')).
expect(t_intent('I\'m planning to paint my room'), some('When are you planning to paint your room?')).
expect(t_intent('I am going to teach you French.'), some('When are you going to teach me French?')).
expect(t_intent('I am going to bake a cake tomorrow.'), some('How do you feel about it?')).
expect(t_intent('I\'m going to sleep.'), some('Sleep well.')).
expect(t_intent('I\'m going to go to bed.'), some('Sleep well.')).
% Not asked about: a state, a misfortune, harm, a longer thought.
expect(t_intent('I am going to be late.'), none).
expect(t_intent('I am going to lose my job.'), none).
expect(t_intent('I am going to kill him.'), none).
expect(t_intent('I am going to hurt someone.'), none).
expect(t_intent('I am going to jump off a bridge.'), none).
expect(t_intent('I am going to visit my sister because she is ill.'), none).
expect(t_intent('I am going to visit Ana. She is ill.'), none).
expect(t_intent('I am not going to bake a cake.'), none).
expect(t_intent('Am I going to pass the test?'), none).
expect(t_intent('I am going to'), none).
expect(t_intent('My sister is going to bake a cake.'), none).
expect(t_intent('I am tired.'), none).

t_intent(I, R) :- aeterna_intent_reply(I, R).
