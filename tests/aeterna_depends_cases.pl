% aeterna_depends.pl: what depends on what. Each case starts from no facts,
% takes the turns as the chat takes them (a reply, else a fact heard), and
% gives what is said to the last. No topic is special: restaurants,
% schools, shops, stations and farms go through the same rules.
expect(t_conv(['The restaurant serves chili.']), some('Thank you. I\'ll remember that the restaurant serves chili.')).
expect(t_conv(['The restaurant serves chili.','They also serve chili cheese fries.']), some('Thank you. I\'ll remember that the restaurant also serves chili cheese fries.')).
expect(t_conv(['The restaurant serves chili.','They also serve chili cheese fries.','One day, they stopped serving chili.']), some('Thank you. I\'ll remember that the restaurant no longer serves chili. The restaurant probably no longer serves chili cheese fries either, since they need chili, going by their name.')).
expect(t_conv(['The restaurant serves chili.','They also serve chili cheese fries.','One day, they stopped serving chili.','Does the restaurant serve chili cheese fries?']), some('Probably not. Chili cheese fries need chili, going by their name, and the restaurant no longer serves chili.')).
expect(t_conv(['The restaurant serves chili.','They also serve chili cheese fries.','One day, they stopped serving chili.','Does it make sense to serve chili cheese fries?']), some('Not really. Chili cheese fries need chili, going by their name, and the restaurant no longer serves chili, so it makes little sense to serve them.')).
expect(t_conv(['The restaurant serves chili.','They also serve chili cheese fries.','One day, they stopped serving chili.','Does the restaurant serve chili?']), some('No. You told me the restaurant stopped serving chili.')).
expect(t_conv(['The restaurant serves chili.','They also serve chili cheese fries.','One day, they stopped serving chili.','Why doesn\'t the restaurant serve chili cheese fries?']), some('Probably because chili cheese fries need chili, going by their name, and the restaurant no longer serves chili.')).
expect(t_conv(['The restaurant serves chili.','They also serve chili cheese fries.','One day, they stopped serving chili.','What does the restaurant serve?']), some('The restaurant no longer serves chili. The restaurant probably no longer serves chili cheese fries, since they need chili, going by their name.')).
expect(t_conv(['The restaurant serves chili.','They also serve chili cheese fries.','One day, they stopped serving chili.','Does the restaurant serve chili dogs?']), some('Probably not. Chili dogs need chili, going by their name, and the restaurant no longer serves chili.')).
expect(t_conv(['The restaurant serves chili.','They also serve chili cheese fries.','Does it make sense to serve chili cheese fries?']), some('Yes. Chili cheese fries need chili, going by their name, and the restaurant serves chili.')).
expect(t_conv(['The restaurant serves chili.','They also serve chili cheese fries.','If they stopped serving chili, would they still serve chili cheese fries?']), some('Probably not. Chili cheese fries need chili, going by their name, so without it the restaurant could not serve them.')).
expect(t_conv(['The restaurant serves chili.','They also serve chili cheese fries.','If chili is no longer served, does it make sense to serve chili cheese fries?']), some('Not really. Chili cheese fries need chili, going by their name, so without it, it would make little sense to serve them.')).
expect(t_conv(['The restaurant serves chili.','They also serve chili cheese fries.','If chili is no longer served, does it make sense to serve chili cheese fries?','Does the restaurant serve chili cheese fries?']), some('Yes. You told me the restaurant serves chili cheese fries.')).
expect(t_conv(['The restaurant serves chili.','They also serve chili cheese fries.','They stopped serving chili.','They serve chili again.']), some('Thank you. I\'ll remember that the restaurant serves chili. The restaurant probably serves chili cheese fries again.')).
expect(t_conv(['The restaurant serves chili.','They also serve chili cheese fries.','They stopped serving chili.','They serve chili again.','Does the restaurant serve chili cheese fries?']), some('Yes. You told me the restaurant serves chili cheese fries.')).
expect(t_conv(['The restaurant serves chili.','They also serve chili cheese fries.','They stopped serving chili.','They still serve chili cheese fries.']), some('Thank you. I\'ll remember that the restaurant still serves chili cheese fries.')).
expect(t_conv(['The restaurant serves chili.','They also serve chili cheese fries.','They stopped serving chili.','They still serve chili cheese fries.','Does it make sense to serve chili cheese fries?']), some('Perhaps not, but you told me the restaurant still serves chili cheese fries, though chili cheese fries need chili and the restaurant no longer serves chili.')).
expect(t_conv(['The restaurant serves chili.','They also serve chili cheese fries.','If they no longer serve chili, then they no longer serve chili cheese fries.']), some('Thank you. I\'ll remember that chili cheese fries need chili.')).
expect(t_conv(['The diner serves rice and beans.','The diner serves burritos.','Burritos need beans.','The diner doesn\'t serve beans anymore.']), some('Thank you. I\'ll remember that the diner no longer serves beans. The diner no longer serves burritos either, since they need beans.')).
expect(t_conv(['The diner serves rice and beans.','The diner serves burritos.','Burritos need beans.','The diner doesn\'t serve beans anymore.','Should the diner still serve burritos?']), some('No. Burritos need beans, and the diner no longer serves beans, so it makes no sense to serve them.')).
expect(t_conv(['The school teaches Latin and Latin poetry.','The school no longer teaches Latin.']), some('Thank you. I\'ll remember that the school no longer teaches Latin. The school probably no longer teaches Latin poetry either, since it needs Latin, going by its name.')).
expect(t_conv(['The school teaches Latin and Latin poetry.','The school no longer teaches Latin.','Should the school still teach Latin poetry?']), some('Not really. Latin poetry needs Latin, going by its name, and the school no longer teaches Latin, so it makes little sense to teach it.')).
expect(t_conv(['The school teaches Latin and Latin poetry.','The school no longer teaches Latin.','Latin poetry doesn\'t need Latin.']), some('Thank you. I\'ll remember that Latin poetry doesn\'t need Latin. The school probably teaches Latin poetry again.')).
expect(t_conv(['The school teaches Latin and Latin poetry.','The school no longer teaches Latin.','Latin poetry doesn\'t need Latin.','Does the school teach Latin poetry?']), some('Yes. You told me the school teaches Latin poetry.')).
expect(t_conv(['The shop sells sausages, buns and hot dogs.','Hot dogs need sausages.','Sausages are no longer sold.']), some('Thank you. I\'ll remember that the shop no longer sells sausages. The shop no longer sells hot dogs either, since they need sausages.')).
expect(t_conv(['The shop sells sausages, buns and hot dogs.','Hot dogs need sausages.','Sausages are no longer sold.','Does the shop sell hot dogs?']), some('No. Hot dogs need sausages, and the shop no longer sells sausages.')).
expect(t_conv(['The shop sells sausages, buns and hot dogs.','Hot dogs need sausages.','Sausages are no longer sold.','Does the shop sell buns?']), some('Yes. You told me the shop sells buns.')).
expect(t_conv(['The station offers wifi and wifi printing.','The station has stopped offering wifi.']), some('Thank you. I\'ll remember that the station no longer offers wifi. The station probably no longer offers wifi printing either, since it needs wifi, going by its name.')).
expect(t_conv(['The twins play chess and speed chess.','The twins quit playing chess.']), some('Thank you. I\'ll remember that the twins no longer play chess. The twins probably no longer play speed chess either, since it needs chess, going by its name.')).
expect(t_conv(['The farm grows wheat.','The farm grows apples.','The farm stopped growing wheat.','Does the farm grow apples?']), some('Yes. You told me the farm grows apples.')).
expect(t_conv(['The bakery sells bread and gluten-free bread.','The bakery stopped selling bread.']), some('Thank you. I\'ll remember that the bakery no longer sells bread. The bakery probably no longer sells gluten-free bread either, since it needs bread, going by its name.')).
expect(t_conv(['The bakery makes cakes.','Does the bakery make pies?']), some('I don\'t know. You haven\'t told me whether the bakery makes pies.')).
expect(t_conv(['Does the restaurant serve chili?']), none).
expect(t_conv(['The restaurant serves chili.','What did I tell you?']), some('You told me that the restaurant serves chili.')).
expect(t_conv(['Sally sells seashells.','What does Sally do?']), some('You told me Sally sells seashells.')).
expect(t_conv(['I live in Oslo.','Where do I live?']), some('You live in Oslo.')).
expect(t_conv(['Dogs need exercise.']), some('')).
% What it was told, with what has fallen since said in the past.
expect(t_conv(['The restaurant serves chili.', 'They also serve chili cheese fries.', 'They stopped serving chili.', 'What did I tell you?']),
       some('You told me that the restaurant served chili cheese fries and the restaurant no longer serves chili.')).
% A place is not a thing done: left to the other rules.
expect(t_conv(['The sun rises in the east.']), none).
% Kept in the save file: told, saved, forgotten, restored, then asked.
expect(t_saved(['The restaurant serves chili.', 'They also serve chili cheese fries.', 'They stopped serving chili.'],
               'Does the restaurant serve chili cheese fries?'),
       some('Probably not. Chili cheese fries need chili, going by their name, and the restaurant no longer serves chili.')).
% A hypothetical changes nothing: asked, then asked plainly.
expect(t_conv(['The shop sells sausages and hot dogs.', 'Hot dogs need sausages.',
               'If the shop stopped selling sausages, would it still sell hot dogs?', 'Does the shop sell hot dogs?']),
       some('Yes. You told me the shop sells hot dogs.')).
expect(t_conv(['The shop sells sausages and hot dogs.', 'Hot dogs need sausages.',
               'If the shop stopped selling sausages, would it still sell hot dogs?']),
       some('No. Hot dogs need sausages, so without it the shop could not sell them.')).

t_say(T, R) :- ( aeterna_memory_reply(T, R0) -> R = R0 ; aeterna_memory_hear(T, R0) -> R = R0 ; fail ).
t_conv(Turns, R) :-
    aeterna_memory_forget, aeterna_user_forget, aeterna_append(Front, [Last], Turns),
    t_say_all(Front), t_say(Last, R).
t_say_all([]).
t_say_all([T|Ts]) :- ( t_say(T, _) -> true ; true ), t_say_all(Ts).
t_saved(Turns, Q, R) :-
    aeterna_memory_forget, aeterna_user_forget, t_say_all(Turns),
    findall(f(S, Rl, V, Said), aeterna_memory_fact(S, Rl, V, Said), Fs),
    aeterna_memory_forget, t_restore(Fs), aeterna_memory_reply(Q, R).
t_restore([]).
t_restore([f(S, R, V, Said)|Fs]) :- aeterna_memory_restore(S, R, V, Said), t_restore(Fs).
